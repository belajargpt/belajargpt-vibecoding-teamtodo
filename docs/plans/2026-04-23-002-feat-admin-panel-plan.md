---
title: Dedicated admin panel + admin-only gating for team ops
type: feat
status: active
date: 2026-04-23
---

# Dedicated admin panel + admin-only gating for team ops

## Overview

Konsolidasi semua admin/team ops yang sekarang tersebar di `/users` dan `/invitations` ke satu dedicated namespace `/admin`, dan ubah 4 action (invite, deactivate-others, restore task, audit log view) dari "terbuka semua member" jadi admin-only. Member biasa masih bisa self-deactivate, delete task sendiri, dan lihat team roster di sidebar — capability yang dipotong hanya yang "bikin rancu siapa pegang kendali tim".

Tambah 3 view baru khusus admin: dashboard (stats overview), audit log (view `task_activities`), deleted tasks (view soft-deleted tasks + admin-gated restore).

**Ini amend PRD §7.** Sebelum plan ini, PRD explicitly bilang admin cuma punya 1 extra power (hard-delete user). Setelah plan ini, admin punya 5 extra power. Tetap bukan RBAC (masih satu flag `role`), tapi identitas "siapa yang ngurus tim" jadi lebih jelas.

---

## Problem Frame

Saat ini capability admin vs member sangat tipis: admin cuma bisa hard-delete user, sisanya (invite teammate, deactivate teman, akses audit trail) terbuka untuk semua member. Akibatnya:

1. **Rancu governance** — member bisa invite orang tanpa sepengetahuan admin, atau deactivate rekan secara tidak sengaja. PRD memang niat simplicity, tapi di praktik: siapa yang join/leave tim = keputusan admin, bukan self-service member.
2. **Observability nol** — `task_activities` sudah direcord (audit trail append-only), tapi belum ada UI untuk lihat. Admin tidak bisa cek "siapa hapus task X kemarin" tanpa buka console.
3. **Deleted tasks invisible** — task yang di-soft-delete hilang sepenuhnya dari UI, padahal `deleted_at` column ada. Tidak ada jalan undo tanpa console.
4. **Surface admin scattered** — `/users` (team mgmt), `/invitations` (invites), tidak ada landing "admin home". Nav sidebar campur "Invite" (action) dan "Manage team" (page) tanpa cohesion.

---

## Requirements Trace

- R1. Dedicated `/admin` namespace dengan landing dashboard dan 4 sub-section (Team, Invitations, Audit log, Deleted tasks).
- R2. Gate action-action berikut ke admin-only dengan redirect+flash untuk member:
  - Invite teammate (generate link, revoke)
  - Deactivate user lain (self-deactivate tetap boleh)
  - Restore soft-deleted task
  - View audit log (`task_activities`)
  - Hard-delete user (tetap admin-only, no change from PRD §7)
- R3. Member tetap punya jalan self-deactivate (leave team) tanpa butuh admin.
- R4. Audit log view: list `task_activities` newest-first, filter by actor + action + date range.
- R5. Deleted tasks view: list task dengan `deleted_at IS NOT NULL`, admin bisa restore satu-satu.
- R6. Dashboard view: stats ringkas (team count active/deactivated, pending invites, open tasks, recent audit activity).
- R7. Update `docs/PRD.md` §7 dengan amendment yang explicit: daftar baru dari admin-only capabilities, tetap bukan RBAC.
- R8. Tidak break existing invitee flow: `/invitations/:token` (show + update) harus tetap public-accessible untuk orang yang terima invite link.
- R9. Existing guardrails tetap jalan: last active admin tidak boleh di-deactivate/remove, member tidak boleh hard-delete diri sendiri (harus deactivate).

---

## Scope Boundaries

- **Tidak menambah role baru.** Tetap hanya `admin | member`. Tidak ada "moderator", "owner", "viewer". Flag tetap satu kolom `users.role`.
- **Tidak bikin RBAC / permission matrix fleksibel.** Permission tetap hardcoded per-action via `before_action :require_admin`. Tidak ada UI "assign permission X to role Y".
- **Tidak bikin promote/demote admin UI.** Kalau user pertama perlu transfer admin ke orang lain, itu via `bin/rails console` — explicit out-of-scope untuk v1 dan plan ini.
- **Tidak bikin force-logout (session invalidation) di luar deactivate/destroy yang udah ada.** Deactivate masih mengakhiri session milik sendiri; admin deactivate user lain tetap cuma set `deactivated_at` (session user itu akan invalid via `User.active` check di auth concern kalau ada, kalau belum — catat deferred).
- **Tidak bikin export CSV / data dump.** Admin cukup via console kalau butuh backup.
- **Tidak bikin audit log untuk non-task events** (user created, invitation sent, user deactivated). Audit log view di v1 cuma render `task_activities` yang udah ada. Audit untuk user/invitation events bisa muncul di iterasi berikutnya kalau butuh.
- **Tidak refactor sidebar besar-besaran.** Cuma ganti: hide "Invite" untuk non-admin, rename/relink "Manage team" → "Admin" untuk admin.

### Deferred to Follow-Up Work

- Audit log untuk user events (user.created, user.deactivated, invitation.sent/accepted) — akan ditangani di plan berikutnya kalau kebutuhan muncul, butuh model baru `UserActivity` atau polymorphic `Activity`.
- Force-logout action (destroy all sessions for user) — kalau session invalidation di deactivate ternyata tidak cukup cepat, ditangani di plan debugging/fix, bukan di plan ini.

---

## Context & Research

### Relevant Code and Patterns

- `app/controllers/users_controller.rb` — existing home untuk team management (`index`, `deactivate`, `reactivate`, `destroy`). Sudah punya `require_admin` + `last_active_admin?` check — pola ini dipindah ke base controller di namespace.
- `app/controllers/invitations_controller.rb` — existing. Action `index`, `create`, `destroy` = admin-only setelah plan ini. Action `show`, `update` = public (invitee flow), harus tetap di controller non-namespaced.
- `app/controllers/tasks_controller.rb#destroy` — existing soft-delete. Tetap terbuka untuk semua member.
- `app/controllers/concerns/authentication.rb` — pola `require_authentication` yang di-include di `ApplicationController`. Pola yang sama untuk `require_admin`.
- `app/models/task.rb` — `default_scope { where(deleted_at: nil) }` + method `restore!`. Untuk admin deleted tasks view, butuh bypass default scope (`Task.unscoped.where.not(deleted_at: nil)` atau `scope :deleted, -> { unscope(where: :deleted_at).where.not(deleted_at: nil) }`).
- `app/models/task_activity.rb` — append-only (`raise_readonly` on update). Sudah ada `ACTIONS` constant, scope `chronological` dan `newest_first`. Audit log view konsumsi model ini as-is.
- `app/models/user.rb` — `admin?`, `deactivate!`, `reactivate!`, scope `active` / `deactivated` / `admins`. Sudah lengkap untuk dashboard stats.
- `app/views/shared/_sidebar.html.erb` — lokasi perubahan nav. Sekarang render "Invite" link (line 28) dan "Manage team" link (line 40) untuk semua user.
- `app/models/concerns/activity_recorder.rb` — existing concern yang nge-record activity saat task berubah. Tidak disentuh di plan ini.
- Test pattern: `test/integration/user_removal_test.rb`, `test/integration/invitation_flow_test.rb` — template untuk integration test admin permission gate.

### Institutional Learnings

- `docs/solutions/` belum ada entri relevan (dir belum ada/kosong). Tidak ada prior art internal yang perlu di-respect.
- Memory entry `feedback_rails_placeholder_views.md`: jangan pakai `render plain:` sebagai Turbo redirect target — selalu render HTML. Berlaku kalau ada flash-redirect di admin flow.

### External References

Tidak perlu external research — namespace pattern di Rails sudah vanilla, tidak butuh framework docs lookup. DHH/37signals style di `/dhh-vibecoding:rails-conventions` sudah jadi konvensi lokal (memory entry).

---

## Key Technical Decisions

- **Namespace dengan `Admin::BaseController`.** Semua admin controller inherit dari `Admin::BaseController < ApplicationController` yang punya `before_action :require_admin`. Tidak pakai module concern saja supaya ada satu choke point untuk authorization, layout admin-specific (kalau nanti butuh), dan shared helpers.
- **Split InvitationsController jadi dua.** `Admin::InvitationsController` untuk admin management (index/create/destroy). `InvitationsController` yang existing di-slim ke `show/update` only (invitee accept flow). Route `/invitations/:token` tetap ada untuk link yang udah di-generate dan share.
- **`/users` index tetap ada sebagai public team roster** (all members bisa lihat nama anggota), tapi tombol-tombol action (Deactivate, Remove, Reactivate) disembunyikan di UI untuk non-admin dan di-gate di controller. Alternatif yang ditolak: pindah `/users` jadi `/admin/users` sepenuhnya — ditolak karena member wajar butuh lihat daftar tim (sidebar sudah render, tapi full page enak untuk mobile dan onboarding). **Update:** sebetulnya sidebar sudah render team roster — `/users` bisa dihapus dari member view dan di-alias/redirect ke `/admin/users` untuk admin. Pilih opsi ini: `/users` → redirect ke `/admin/users` untuk admin, ke `/` untuk member. Sederhanakan mental model.
- **Self-deactivate jalan via existing route, admin-gated untuk others.** `UsersController#deactivate` (non-admin route) di-keep untuk handle case `params[:id] == Current.user.id` saja; di luar itu redirect ke `/admin/users`. Action `reactivate` + `destroy` pindah sepenuhnya ke `Admin::UsersController`. Alternative yang ditolak: bikin route baru `DELETE /account` untuk self-deactivate — ditolak karena existing `PATCH /users/:id/deactivate` sudah bekerja dan member hanya bisa target ID-nya sendiri.
- **Deleted tasks query pakai `Task.unscope(where: :deleted_at).where.not(deleted_at: nil)`** bukan nambah scope baru yang ganggu `default_scope` compilation. Alternatif scope `:deleted` ditolak karena Rails scope chaining dengan `default_scope` gampang confusing.
- **Audit log view stateless (no filter persistence).** Filter (actor, action, date) via query params, tidak simpan session/preference. Simple: admin pilih filter → URL berubah → render filtered list.
- **Dashboard stats di-compute inline di controller, tidak di-cache.** Team 10 orang, task count small — query cukup cepat. Kalau nanti jadi bottleneck, Solid Cache bisa ditambah tanpa ubah plan.
- **`require_admin` di `Admin::BaseController`** redirect ke `root_path` (bukan `/users`), flash alert "Admin only." — konsisten dengan pola authentication concern.
- **PRD amendment ditulis sebagai "Addendum §7.1"** di bawah section 7 existing, bukan rewrite §7. Original text dipertahankan + addendum list 4 capability baru + justification satu paragraf. Lebih jujur ke history daripada silent edit.

---

## Open Questions

### Resolved During Planning

- **Do we need a standalone "leave team" page for members?** Tidak. Existing `PATCH /users/:id/deactivate` dengan `@user == Current.user` branch sudah cukup. UI: member lihat "Deactivate account" tombol di `/users` (their own row saja) atau di profile dropdown kalau ada. Resolusi: re-use existing row action, gate by `id == current`.
- **Do member still see /users page?** Ya — `/users` redirect ke `/admin/users` untuk admin, untuk member tetap render read-only team list tanpa tombol action (kecuali self-deactivate). Simpan mental model "team roster" terpisah dari "admin team mgmt".
- **Does deactivating a user invalidate their active sessions?** Di codebase saat ini, `User.deactivate!` hanya set `deactivated_at`. `Authentication#resume_session` tidak cek `deactivated_at` di user model — artinya session user yang di-deactivate tetap valid sampai cookie expire. Ini bug existing, tapi OUT-OF-SCOPE plan ini. Catat di deferred.

### Deferred to Implementation

- **Dashboard stats exact set.** Mana yang benar-benar informatif vs noise baru ketauan saat build. Mulai dengan: active members, deactivated members, pending invitations, open tasks, completed today, overdue tasks, recent audit entries (last 7 days). Adjust di implementasi kalau sempit/terlalu banyak.
- **Audit log pagination.** Kalau activity < 500 entries, tidak perlu paginate v1. Re-evaluate pas ada data real. Fallback: cap `limit(200)` di awal.
- **Session invalidation fix untuk deactivated users.** Tidak masuk plan ini — ditangani sebagai bug fix terpisah kalau critical, atau defer ke v2 kalau acceptable risk.

---

## High-Level Technical Design

> *This illustrates the intended approach and is directional guidance for review, not implementation specification. The implementing agent should treat it as context, not code to reproduce.*

**Permission matrix (before vs after):**

| Action | Route | Before (PRD §7) | After (this plan) |
|---|---|---|---|
| View team roster | `GET /users` | all members | all members (read-only for member, redirect to `/admin/users` for admin) |
| Deactivate self | `PATCH /users/:id/deactivate` (self id) | all members | all members (unchanged) |
| Deactivate other | `PATCH /users/:id/deactivate` (other id) | all members | **admin-only** |
| Reactivate user | `PATCH /users/:id/reactivate` | all members | **admin-only** |
| Hard-delete user | `DELETE /users/:id` | admin-only | admin-only (unchanged, route moves to `/admin/users/:id`) |
| Generate invite | `POST /invitations` | all members | **admin-only** |
| Revoke invite | `DELETE /invitations/:token` | all members | **admin-only** |
| Accept invite | `GET/PATCH /invitations/:token` | public (unauthenticated) | public (unchanged) |
| Create task | `POST /tasks` | all members | all members (unchanged) |
| Edit task | `PATCH /tasks/:id` | all members | all members (unchanged) |
| Soft-delete task | `DELETE /tasks/:id` | all members | all members (unchanged) |
| Restore task | `POST /admin/deleted_tasks/:id/restore` (new) | n/a (no UI) | **admin-only** |
| View audit log | `GET /admin/audit_logs` (new) | n/a (no UI) | **admin-only** |
| View admin dashboard | `GET /admin` (new) | n/a | **admin-only** |

**Route shape after:**

```
# Public (unchanged)
GET, PATCH /invitations/:token           # invitee accept flow

# Member + admin
GET      /users                          # team roster (read-only for member, redirect admin)
PATCH    /users/:id/deactivate           # self-only if not admin
GET, POST /tasks, etc                    # unchanged

# Admin-only (new namespace)
GET      /admin                          # dashboard
GET      /admin/users                    # full team mgmt
PATCH    /admin/users/:id/deactivate     # any user
PATCH    /admin/users/:id/reactivate
DELETE   /admin/users/:id                # hard delete
GET      /admin/invitations              # pending + history
POST     /admin/invitations              # generate new
DELETE   /admin/invitations/:token       # revoke
GET      /admin/audit_logs               # task_activities list + filters
GET      /admin/deleted_tasks            # soft-deleted tasks
POST     /admin/deleted_tasks/:id/restore
```

---

## Implementation Units

- [ ] U1. **Admin namespace foundation + base controller**

**Goal:** Bikin `Admin::BaseController` dengan `require_admin` gate, route namespace, dan landing dashboard stub yang minimal render. Semua unit berikut build di atas foundation ini.

**Requirements:** R1, R2 (foundation gate)

**Dependencies:** none

**Files:**
- Create: `app/controllers/admin/base_controller.rb`
- Create: `app/controllers/admin/dashboards_controller.rb`
- Create: `app/views/admin/dashboards/show.html.erb`
- Modify: `config/routes.rb` (add `namespace :admin`)
- Create: `test/controllers/admin/dashboards_controller_test.rb`

**Approach:**
- `Admin::BaseController < ApplicationController`, before_action `require_admin` (redirect_to root_path, flash "Admin only." kalau bukan admin).
- `Admin::DashboardsController#show` render `/admin` dengan placeholder stats (fill di U7).
- Route: `namespace :admin do; resource :dashboard, only: :show; root to: "dashboards#show"; end`.
- Flash alert copy sama dengan existing `UsersController#require_admin` ("Admin only.") untuk konsistensi.

**Patterns to follow:**
- `app/controllers/users_controller.rb:53-55` untuk pola `require_admin`.
- `app/controllers/concerns/authentication.rb` untuk pola concern + before_action di `ApplicationController`.

**Test scenarios:**
- Happy path: admin GET `/admin` → 200, render dashboard shell.
- Permission: member GET `/admin` → redirect to `/`, flash "Admin only."
- Permission: unauthenticated GET `/admin` → redirect to sign-in (existing auth before_action runs first).

**Verification:**
- Admin bisa akses `/admin` dan lihat halaman minimal (heading "Admin"). Member tidak bisa.

---

- [ ] U2. **Migrate team management to admin namespace**

**Goal:** Pindah action admin-level user ops (`index` full, `reactivate`, `destroy`, `deactivate` untuk user lain) ke `Admin::UsersController`. Existing `UsersController` di-slim ke team roster read-only + self-deactivate only. Preserve `last_active_admin?` guardrail.

**Requirements:** R2 (deactivate-others, reactivate, hard-delete all admin-only), R3 (self-deactivate masih jalan), R9 (guardrails preserved)

**Dependencies:** U1

**Files:**
- Create: `app/controllers/admin/users_controller.rb`
- Create: `app/views/admin/users/index.html.erb`
- Modify: `app/controllers/users_controller.rb` (slim to index + self-deactivate)
- Modify: `app/views/users/index.html.erb` (read-only for member, redirect/link for admin)
- Modify: `config/routes.rb`
- Modify: `test/integration/user_removal_test.rb` (update paths)
- Create: `test/controllers/admin/users_controller_test.rb`

**Approach:**
- `Admin::UsersController` inherits `Admin::BaseController`. Action: `index`, `deactivate`, `reactivate`, `destroy`. Carry `last_active_admin?` helper — paling bersih pindah ke `User` model sebagai class method `User.last_active_admin?(user)` atau instance method, supaya admin dan non-admin deactivate logic share source of truth. Decision: pindah ke `User#last_active_admin?` instance method.
- `UsersController#index` → admin redirect ke `/admin/users`; member render `/users` read-only (nama + badge admin, tanpa tombol action except self-deactivate untuk self row).
- `UsersController#deactivate` → guard: kalau `@user != Current.user`, redirect ke `/admin/users` dengan flash "Admin only." (atau `/` kalau non-admin). Kalau `@user == Current.user`, jalan seperti sekarang.
- `UsersController#reactivate` dan `#destroy` dihapus dari non-admin controller.
- Route: pertahankan `resources :users, only: %i[ index ] do; member do; patch :deactivate; end; end` untuk member self-flow. Namespaced: `resources :users, only: %i[ index destroy ] do; member do; patch :deactivate; patch :reactivate; end; end`.
- Delete `app/views/users/index.html.erb` action buttons; rewrite sebagai read-only list + self-deactivate button hanya di baris sendiri. Admin view full-featured pindah ke `app/views/admin/users/index.html.erb`.

**Patterns to follow:**
- Existing `app/views/users/index.html.erb` button structure — reuse sebagai baseline admin view, strip untuk member view.
- `last_active_admin?` logic dari `app/controllers/users_controller.rb:57-59` — pindah ke model.

**Test scenarios:**
- Happy path (admin): GET `/admin/users` → lihat active + deactivated list, action buttons visible. Deactivate another member → success. Reactivate → success. Hard-delete → success.
- Happy path (member self): GET `/users` → lihat roster tanpa action buttons (kecuali self row). PATCH `/users/:self_id/deactivate` → success, sign-out.
- Permission: member PATCH `/users/:other_id/deactivate` → redirect + flash, tidak terjadi deactivate.
- Permission: member GET `/admin/users` → redirect ke `/` + flash.
- Permission: member PATCH `/admin/users/:any/reactivate` → redirect + flash.
- Edge: admin try deactivate last active admin → blocked dengan flash "Can't deactivate the last active admin." (preserved).
- Edge: admin try destroy self → blocked dengan flash "Deactivate yourself instead" (preserved).
- Integration: setelah self-deactivate, session terminated, redirect ke sign-in, login gagal (existing behavior).

**Verification:**
- Non-admin tidak lagi bisa deactivate/remove user lain via route manapun. Self-deactivate tetap jalan. Admin lewat `/admin/users` dapat full tooling.

---

- [ ] U3. **Migrate invitations to admin namespace + add history tab**

**Goal:** Pindah invitation management (index/create/destroy) ke `Admin::InvitationsController`. Non-namespaced `InvitationsController` di-slim ke `show` + `update` saja (invitee accept flow). Tambah tab history (accepted + expired + revoked) di admin view.

**Requirements:** R2 (invite admin-only), R8 (invitee flow tetap public)

**Dependencies:** U1

**Files:**
- Create: `app/controllers/admin/invitations_controller.rb`
- Create: `app/views/admin/invitations/index.html.erb`
- Modify: `app/controllers/invitations_controller.rb` (slim to show + update)
- Modify: `config/routes.rb`
- Modify: `app/models/invitation.rb` (add scope `:accepted`, `:expired` if not present — audit and confirm during impl)
- Modify: `test/integration/invitation_flow_test.rb` (update paths for create/index, keep show/update paths)
- Create: `test/controllers/admin/invitations_controller_test.rb`

**Approach:**
- `Admin::InvitationsController` inherits `Admin::BaseController`. Action: `index`, `create`, `destroy`. Logic sama dengan existing controller tapi pake `Admin::BaseController` gate.
- Non-namespaced `InvitationsController`: hapus `index`, `create`, `destroy`. Keep `show`, `update` dengan existing `allow_unauthenticated_access` + `redirect_if_authenticated` + `set_invitation_by_token`.
- Route: `resources :invitations, param: :token, only: %i[ show update ]` untuk public. Namespace admin: `resources :invitations, param: :token, only: %i[ index create destroy ]`.
- View `/admin/invitations`: render pending (existing) + collapsible/tab "History" dengan accepted + expired + revoked invites (limit 50, newest first). History row tampilkan: who generated, who accepted (kalau ada), status (accepted / expired / revoked), tanggal.
- Move view: `app/views/invitations/index.html.erb` → `app/views/admin/invitations/index.html.erb`. Public controller tidak butuh index view.
- Audit `Invitation` model untuk scope yang dibutuhkan (accepted → `accepted_at: not_nil`, expired → `expires_at: ..Time.current, accepted_at: nil`). Tambah scope kalau belum ada.

**Patterns to follow:**
- Existing `app/views/invitations/index.html.erb` untuk section structure + copy-link stimulus controller.
- Existing `Invitation#invite!` factory method (dipanggil dari `create` action) tetap dipakai.

**Test scenarios:**
- Happy path (admin): POST `/admin/invitations` → invitation created, flash with token, render on `/admin/invitations`. Revoke via DELETE → success.
- Happy path (invitee, public): GET `/invitations/:token` → render accept form. PATCH `/invitations/:token` dengan valid params → user created, session started, redirect ke root.
- Permission: member POST `/admin/invitations` → redirect + flash.
- Permission: member DELETE `/admin/invitations/:token` → redirect + flash.
- Permission: member GET `/admin/invitations` → redirect + flash.
- History tab: GET `/admin/invitations` → history list shows accepted invites with accepter name, expired invites marked, revoked marked.
- Edge: admin re-invite email yang pending → behavior existing (expire old, create new) preserved.
- Integration (unchanged): accept link → user created → redirected ke root → landed on Today.

**Verification:**
- Non-admin tidak punya jalan generate atau revoke invite. Invitee link tetap berfungsi (public route). History tab menampilkan minimal 3 kategori (accepted/expired/revoked) dengan data benar.

---

- [ ] U4. **Audit log view (read-only, admin-only)**

**Goal:** Render `task_activities` di `/admin/audit_logs` dengan filter actor + action + date range. No pagination v1 (cap limit 200).

**Requirements:** R2 (view audit admin-only), R4 (filter by actor/action/date)

**Dependencies:** U1

**Files:**
- Create: `app/controllers/admin/audit_logs_controller.rb`
- Create: `app/views/admin/audit_logs/index.html.erb`
- Create: `app/views/admin/audit_logs/_activity.html.erb`
- Modify: `config/routes.rb`
- Create: `test/controllers/admin/audit_logs_controller_test.rb`

**Approach:**
- Controller action `index` saja. Query: `TaskActivity.newest_first.includes(:task, :actor).limit(200)`, chain `.where(actor_id: params[:actor_id])`, `.where(action: params[:action])`, `.where(created_at: date_range)` kalau param hadir.
- View: filter form (select actor dari `User.all`, select action dari `TaskActivity::ACTIONS`, date pickers "from" and "to") + list activities.
- Activity row: timestamp (relative + hover absolute), actor name, action ("completed", "edited", etc), task title dengan link ke `/tasks/:id`, optional change summary dari `changes` JSON column.
- Kalau task sudah di-soft-delete: tampilkan task title strikethrough, tanpa link (atau link ke `/admin/deleted_tasks/:id`).
- Empty state: "No activity yet" atau "No activity matches your filters."
- `TaskActivity.includes(:task, :actor)` penting untuk hindari N+1 — tapi `Task.default_scope` akan hide deleted tasks dari `.includes`. Pakai `.includes(task: :deleted?)` — actually, `belongs_to :task` akan load dengan default_scope applied dan task bisa jadi nil. Handle: di view cek `activity.task.present?`, kalau nil render fallback ("task deleted"). Atau gunakan `belongs_to :task, -> { unscope(where: :deleted_at) }` khusus di TaskActivity — audit saat implementasi.

**Patterns to follow:**
- Existing views di `app/views/task_activities/` (kalau ada) untuk activity rendering style.
- Tailwind + Things 3 aesthetic konsisten dengan PRD §9 mockup (stone palette, calm typography).

**Test scenarios:**
- Happy path: admin GET `/admin/audit_logs` → 200, render 200 newest activities.
- Filter actor: GET `/admin/audit_logs?actor_id=N` → only activities by user N.
- Filter action: GET `/admin/audit_logs?action=completed` → only "completed" activities.
- Filter date range: GET `/admin/audit_logs?from=2026-04-01&to=2026-04-23` → only activities in range.
- Combined filters: actor + action + date together → intersection.
- Permission: member GET `/admin/audit_logs` → redirect + flash.
- Edge: activity untuk task yang sudah soft-deleted → render activity dengan fallback "task deleted" bukan crash.
- Edge: activity untuk user yang sudah dihapus (actor_id nullified) → render "unknown user" atau "deactivated user" bukan crash.
- Empty state: no activities → render "No activity yet."

**Verification:**
- Admin bisa lihat kronologi aktivitas task + filter. Tidak crash untuk task/actor yang hilang. Member tidak bisa akses.

---

- [ ] U5. **Deleted tasks view + admin-gated restore**

**Goal:** Render task dengan `deleted_at IS NOT NULL` di `/admin/deleted_tasks`, admin bisa restore satu-satu. Restore action admin-only. Delete action (existing `TasksController#destroy`) tetap terbuka untuk semua member.

**Requirements:** R2 (restore admin-only), R5 (list + restore soft-deleted)

**Dependencies:** U1

**Files:**
- Create: `app/controllers/admin/deleted_tasks_controller.rb`
- Create: `app/views/admin/deleted_tasks/index.html.erb`
- Modify: `app/models/task.rb` (add class method `Task.deleted` yang unscope + filter)
- Modify: `config/routes.rb`
- Create: `test/controllers/admin/deleted_tasks_controller_test.rb`
- Create: `test/integration/deleted_task_restore_test.rb`

**Approach:**
- `Task.deleted` → `unscope(where: :deleted_at).where.not(deleted_at: nil).order(deleted_at: :desc)`. Hindari nambah scope `:deleted` biasa karena `default_scope { where(deleted_at: nil) }` akan conflict.
- Controller action `index` + `create` (semantik: create = restore). Route: `resources :deleted_tasks, only: :index do; member do; post :restore; end; end`.
- Restore action: fetch via `Task.unscoped.find(params[:id])`, call `task.restore!` (sudah ada), record `TaskActivity` dengan `action: "restored"` (sudah ada di `ACTIONS` constant, konfirmasi saat impl apakah `ActivityRecorder` auto-handle atau manual).
- View: list deleted tasks with: title, assignee, due date, deleted_at timestamp, "Restore" button. Empty state: "Nothing to restore."

**Patterns to follow:**
- `app/models/task.rb#restore!` method sudah ada.
- `TaskActivity::ACTIONS` includes `"restored"`.
- `ActivityRecorder` concern (cek apakah handle restore otomatis; kalau tidak, record manual di controller).

**Test scenarios:**
- Happy path: admin GET `/admin/deleted_tasks` → list of soft-deleted tasks, newest-deleted first.
- Happy path: admin POST `/admin/deleted_tasks/:id/restore` → task `deleted_at = nil`, task muncul lagi di Today/Upcoming/Someday sesuai due_on, flash "Task restored."
- Activity recorded: setelah restore, `TaskActivity.where(action: "restored")` bertambah.
- Permission: member GET `/admin/deleted_tasks` → redirect + flash.
- Permission: member POST `/admin/deleted_tasks/:id/restore` → redirect + flash, task tetap deleted.
- Edge: restore task yang sudah restore (race) → idempotent, tidak crash.
- Edge: restore task yang di-hard-delete (not soft) → `ActiveRecord::RecordNotFound` handled → 404 atau redirect with flash "Task not found."
- Integration: member delete task → task hilang dari Today → admin view `/admin/deleted_tasks` → restore → task muncul di Today lagi. Activity log mencatat "deleted" then "restored" dengan actor benar.

**Verification:**
- Admin bisa undo soft-delete end-to-end. Member tidak bisa. Activity trail intact.

---

- [ ] U6. **Sidebar nav + admin landing link**

**Goal:** Update `app/views/shared/_sidebar.html.erb`: admin lihat "Admin" section (link ke `/admin`); member tidak lihat link "Invite" lagi; rename "Manage team" jadi "Team" untuk member (linkless atau link ke `/users` read-only) dan "Admin" untuk admin.

**Requirements:** R1 (surface admin entry), R2 (hide admin-only action dari member nav)

**Dependencies:** U1, U2, U3

**Files:**
- Modify: `app/views/shared/_sidebar.html.erb`
- Create: `test/integration/sidebar_visibility_test.rb`

**Approach:**
- Wrap "Invite" link di `<% if Current.user.admin? %>`. Kalau member, section "Team" cuma tampilkan roster + link "Team" ke `/users` read-only.
- Admin: section bawah tambah link "Admin" ke `/admin` dengan icon/weight yang konsisten, hapus link "Manage team" (digantikan oleh "Admin" yang lebih luas).
- Keep user info + sign-out di mt-auto.
- Mobile: sidebar hidden md:flex — tidak perubahan struktur responsive.

**Patterns to follow:**
- Existing sidebar styling (stone palette, text-sm, rounded-md, hover states).
- `current_page?(path)` helper untuk active state pada link Admin.

**Test scenarios:**
- Happy path (admin): GET `/` → sidebar render "Admin" link, "Invite" link tidak ada di member-level, atau sudah dipindah ke dalam /admin area.
- Happy path (member): GET `/` → sidebar tidak render "Invite" link maupun "Admin" link. Tim roster tetap visible.
- Visual: member + admin sama-sama lihat team roster list di sidebar (existing behavior preserved).
- Active state: admin GET `/admin/users` → "Admin" link active state (or at least not-broken styling).

**Verification:**
- Buka app sebagai member: tidak ada pintu masuk action admin dari nav. Buka sebagai admin: satu pintu masuk konsolidasi di "Admin".

---

- [ ] U7. **Dashboard stats + PRD §7.1 addendum**

**Goal:** Isi `/admin` dashboard dengan stats yang berarti. Tulis PRD §7.1 addendum yang dokumen ekspansi admin capability dari 1 jadi 5.

**Requirements:** R6 (dashboard stats), R7 (PRD amendment)

**Dependencies:** U1, U2, U3, U4, U5

**Files:**
- Modify: `app/controllers/admin/dashboards_controller.rb`
- Modify: `app/views/admin/dashboards/show.html.erb`
- Modify: `docs/PRD.md` (add §7.1 addendum after §7)
- Modify: `test/controllers/admin/dashboards_controller_test.rb`

**Approach:**
- Dashboard stats (initial set, tune saat build):
  - Team: `User.active.count` / `User.deactivated.count`
  - Invites: `Invitation.pending.count`
  - Tasks: `Task.open.count`, `Task.completed.where(completed_at: Date.current.all_day).count`, `Task.open.where(due_on: ..Date.current.yesterday).count` (overdue)
  - Activity: `TaskActivity.where(created_at: 7.days.ago..).count` (last 7 days)
- View: grid 2-3 kolom, tiap stat = card dengan angka besar + label + link ke section relevan (e.g., stat "Pending invites: 3" link ke `/admin/invitations`).
- Empty state kalau `TaskActivity.count == 0`: render kalimat "No activity yet — activity will appear here as your team uses TeamTodo."
- PRD §7.1: addendum block di bawah §7 existing. Konten:
  - Judul: "§7.1 Admin capability addendum (2026-04-23)"
  - Paragraf: "PRD §7 originally locked admin ke satu extra capability (hard-delete user). Setelah plan `2026-04-23-002-feat-admin-panel`, admin punya 5 extra capability berikut. Ini tidak bikin RBAC baru — `users.role` tetap satu kolom dengan dua nilai. Yang berubah: daftar action yang di-gate oleh `admin?`."
  - Enum 5 capabilities: invite management, deactivate others, reactivate, restore deleted task, view audit log. Plus hard-delete user (existing).
  - Reasoning singkat: "Rationale: governance kepemilikan tim (siapa join/leave) dan observability (audit log, undo delete) lebih tepat di-gate supaya member tidak sengaja mengganggu org state."

**Patterns to follow:**
- `docs/PRD.md` existing formatting (YAML frontmatter, H2 `---` separators, bullet lists for locked decisions).
- Tailwind card styling dari existing views (`rounded-lg border border-gray-200 p-4` dsb).

**Test scenarios:**
- Happy path: admin GET `/admin` → lihat semua stat cards dengan angka correct against fixtures.
- Counts accurate: bikin 2 active + 1 deactivated user di fixture, dashboard render "2 active / 1 deactivated."
- Empty state: dengan fixture zeroed, render zero counts tanpa crash. Activity empty → copy "No activity yet."
- Permission: member GET `/admin` → redirect + flash (covered di U1 test, re-assert di integration).
- Doc: `docs/PRD.md` contains string "§7.1 Admin capability addendum" after §7.

**Verification:**
- Dashboard = single glance status tim untuk admin. PRD membawa addendum yang honest tentang scope change.

---

## System-Wide Impact

- **Interaction graph:** Sidebar partial dirender di `app/views/layouts/application.html.erb` untuk authenticated users — satu lokasi update (U6) sudah cover semua halaman. `require_admin` di `Admin::BaseController` adalah satu choke point — tambahan action admin di masa depan tinggal inherit base controller.
- **Error propagation:** Controller action yang route tidak found (e.g., restore task yang hard-deleted) pakai `ActiveRecord::RecordNotFound` → rescue di `ApplicationController` (standar Rails 404). Redirect + flash untuk permission denial konsisten (`flash[:alert] = "Admin only."` + redirect).
- **State lifecycle risks:** Restore task yang sudah di-hard-delete (bukan soft) = `RecordNotFound`. Soft-delete yang sudah dires-store → idempotent via `update!(deleted_at: nil)` (no crash kalau sudah nil). Deactivate user yang sudah deactivated = harmless idempotent update (set `deactivated_at` ulang ke `Time.current` — mungkin perlu guard agar tidak reset timestamp, audit saat impl).
- **API surface parity:** Tidak ada API public. Cuma HTML routes. Perubahan route `/invitations` (create/index/destroy hilang) berarti bookmark lama admin akan 404 — acceptable karena app pre-launch.
- **Integration coverage:** Butuh integration test untuk: (a) member tidak bisa akses admin routes, (b) admin bisa menyelesaikan flow invite → accept → user created, (c) admin bisa delete task → restore → task muncul di Today lagi.
- **Unchanged invariants:**
  - Invitee accept flow di `/invitations/:token` (GET + PATCH) tetap public dan tidak terpengaruh.
  - Task create/edit/complete/reopen/delete tetap terbuka untuk semua member.
  - Task soft-delete (`TasksController#destroy` → `task.soft_delete!`) tetap terbuka untuk semua member.
  - Role model `admin | member` tetap satu kolom, dua nilai.
  - `last_active_admin?` guard di deactivate dan destroy tetap active.
  - `TaskActivity` tetap append-only (plan ini cuma baca, tidak modifikasi).
  - First-user-is-admin bootstrap di `RegistrationsController` tetap berlaku.

---

## Risks & Dependencies

| Risk | Mitigation |
|------|------------|
| Deactivated user sessions tetap valid (bug existing, bukan regresi plan) — admin deactivate member tapi member bisa tetap pakai app sampai cookie expire. | Catat sebagai deferred issue. Plan ini tidak memperparah. Fix terpisah kalau jadi insiden. |
| Route change `/invitations` (index/create/destroy) berpotensi break bookmark admin yang lama. | App pre-launch internal (Phase 3 selesai), bookmark admin baru sekitar 1 user. Acceptable. Tidak redirect — langsung 404 cukup. |
| Member yang ter-deactivate oleh admin saat lagi aktif tidak langsung tereject. | Sama dengan risk pertama — out of scope plan ini. |
| `Task.deleted` pakai `unscope(where: :deleted_at)` — fragile kalau `default_scope` berubah syntax. | Tulis test explicit `Task.deleted.count` di model test supaya regression ketangkep. |
| Filter audit log pakai date range tanpa timezone-aware handling bisa render jam tidak konsisten. | Pakai `Time.current` (Rails timezone-aware) bukan `Time.now`. Simpan filter as ISO date, interpret di server-tz. |
| PRD amendment tanpa re-brainstorm bisa bikin drift identity produk. | Addendum §7.1 ditulis explicit + justification. Kalau nanti request admin capability lagi, trigger `ce-brainstorm` bukan langsung plan. |

---

## Documentation / Operational Notes

- Update `docs/PRD.md` §7 dengan addendum §7.1 (bagian dari U7).
- Update memory `project_teamtodo.md` setelah plan ini di-implement: ganti kalimat "Admin cuma bisa satu hal extra" jadi versi aktual (5 capabilities), dengan link balik ke plan ini sebagai source.
- Tidak ada perubahan deployment / Kamal config / env vars.
- Tidak ada database migration — pakai kolom yang sudah ada (`deleted_at`, `deactivated_at`, `role`, `task_activities.*`).

---

## Sources & References

- PRD: `docs/PRD.md` (§7 yang di-amend, §4 User journey untuk konteks flow admin)
- Existing plan: `docs/plans/2026-04-23-001-feat-teamtodo-implementation-plan.md` (Phase 3 baseline — audit log sudah ada sebagai model, belum ada view)
- Memory: `project_teamtodo.md` (scope lock, tech stack, DHH style)
- Memory: `feedback_rails_placeholder_views.md` (avoid `render plain:` as Turbo redirect target)
- Code: `app/controllers/users_controller.rb`, `app/controllers/invitations_controller.rb`, `app/models/task.rb`, `app/models/task_activity.rb`, `app/views/shared/_sidebar.html.erb`
