---
title: TeamTodo — Phased Implementation Plan
type: feat
status: active
date: 2026-04-23
origin: docs/PRD.md
---

# TeamTodo — Phased Implementation Plan

## Overview

Greenfield Rails 8 + Tailwind app. Internal shared todolist untuk tim kecil (max 10 orang) dengan filosofi radical simplicity + Things 3 aesthetic. 5 fase, 22 unit implementasi, dari `rails new` sampai production deploy di Biznet VPS via Kamal.

Fase 1 prioritas: **authentication lengkap** (generator + admin bootstrap + invite flow + soft deactivate). Fitur task baru dibangun di atas fondasi auth yang sudah solid.

---

## Problem Frame

Tim startup 3-10 orang butuh satu tempat untuk lihat "siapa ngerjain apa hari ini" tanpa overhead tool kompleks (Asana/ClickUp/Notion). Tools yang ada terlalu banyak fitur — orang berhenti pakai, task pindah ke Slack, visibility hilang.

TeamTodo solusinya: shared workspace tunggal, task flat by-date (Today/Upcoming/Someday/Logbook), Things 3-style calm UI, DHH vanilla Rails stack. (see origin: `docs/PRD.md`)

---

## Requirements Trace

**Authentication & team membership**
- R1. First user (self-register) otomatis jadi `role: "admin"`; signup public ditutup setelahnya
- R2. Admin/member bisa invite via email; invite link expire 7 hari; re-invite same email = expire invite lama lalu create baru
- R3. Soft deactivate via `deactivated_at` tersedia untuk semua user; hard delete cuma admin
- R4. Session management via Rails 8 generator (`Session` model, `Current.user`, multi-device aware)

**Task domain**
- R5. CRUD task dengan fields: title, notes, assignee_id, due_on, completed_at, deleted_at
- R6. Task diorganisir SOLELY by date — no projects/lists/tags/priorities (hard constraint per PRD section 7)
- R7. Shared visibility: semua user lihat semua task; filter toggle "Assigned to me ↔ Everyone"
- R8. Soft delete task (`deleted_at`) untuk jaga audit trail integrity

**Views**
- R9. Today: overdue + due hari ini
- R10. Upcoming: due_on > hari ini
- R11. Someday: due_on IS NULL
- R12. Logbook: completed, grouped by date

**Audit log**
- R13. TaskActivity append-only: mencatat created/edited/completed/reopened/reassigned/deleted/restored dengan actor + timestamp + changeset JSON
- R14. Activity log tampil di expanded task view

**Aesthetic & UX**
- R15. Things 3-style calm UI: generous whitespace, minimal color, smooth micro-animations
- R16. Responsive — desktop primary, mobile secondary
- R17. Time-to-create-task < 5 detik; first paint < 1 detik

**Deployment**
- R18. Deploy ke Biznet VPS via Kamal 2; SQLite file-based; Let's Encrypt SSL

---

## Scope Boundaries

### Deferred for later

Carried from `docs/PRD.md` section 6 (v2 nice-to-have):
- Keyboard shortcuts (cmd+N quick add, cmd+K palette)
- Email notifications (digest harian / assignment)
- Recurring tasks
- Team member workload page
- Dark mode, search, bulk actions
- Slack integration, native mobile apps

### Outside this product's identity

Carried from `docs/PRD.md` section 7 — **tidak akan dibangun meskipun diminta**:
- Projects / lists / boards / grouping structural apapun
- Tags / labels / priorities
- Subtasks / nested tasks
- Comments per task
- Custom fields
- Multi-workspace / multi-tenant
- Reporting / dashboards / charts
- Client-facing / public sharing
- Integrations publik (API, Zapier, webhook)
- Time tracking
- RBAC granular (cuma satu admin distinction: hard-delete user)

### Deferred to Follow-Up Work

- Unit tests untuk Phase 4 polish (animations, responsive) — visual inspection dulu, automated test di PR lanjutan kalau ada regresi
- Load testing / performance profiling — tim 10 users, gak perlu di v1

---

## Context & Research

### Relevant Code and Patterns

Repo kosong (greenfield). Pattern references diambil dari:
- **Rails 8 built-in auth generator** — `bin/rails generate authentication` menghasilkan `Authentication` concern, `SessionsController`, `PasswordsController`, `User`, `Session`, `Current` models. (Ref: dhh-vibecoding:auth-setup skill)
- **DHH 37signals conventions** — fat models, skinny controllers, REST purity, partials (bukan ViewComponent), Minitest+fixtures, Solid Queue/Cache/Cable.
- **Things 3 UI reference** — navigation sidebar kiri, main panel grouped by date, inline expand, checkbox animations, calm typography.

### Institutional Learnings

- PRD: `docs/PRD.md` — source of truth untuk scope + schema + aesthetic
- Schema locked di section "Schema" pada PRD (5 tabel)

### External References

- Rails 8 security guide: https://guides.rubyonrails.org/security.html
- Kamal 2 docs: https://kamal-deploy.org
- Tailwind CSS 4: https://tailwindcss.com
- Things 3 (aesthetic reference): https://culturedcode.com/things

---

## Key Technical Decisions

- **Column `email_address` (bukan `email`)**: pakai default Rails 8 auth generator. Update PRD section Schema untuk konsistensi. Rationale: rename column = migration tambahan + kode divergen dari default Rails docs.
- **First user = admin**: stick dengan keputusan PRD. Simple untuk internal tool 10 users. Lihat "Alternative Approaches Considered" di bawah.
- **Signup policy**: `RegistrationsController#create` cek `User.count == 0`. Kalau 0 → buat admin. Kalau ≥1 → return 404 (signup closed). Semua user baru pasca-bootstrap lewat invitation.
- **Invitation = self-contained model**: token via `SecureRandom.uuid`, bukan signed token. Disimpan di DB. Re-invite email yang sama = UPDATE pending ke `expires_at: Time.current`, lalu create baru.
- **Soft deactivate default, hard-delete admin-only**: `deactivated_at` timestamp. Hard-delete memanggil `dependent: :nullify` untuk tasks/activities/invitations, `dependent: :destroy` untuk sessions.
- **TaskActivity recorded via Active Record callbacks**: `after_create`, `after_update`, `after_destroy` di model Task. Concern `Activity::Recorder` untuk shared logic.
- **Task soft delete**: `default_scope { where(deleted_at: nil) }` + scope `.with_deleted`. Alternatif `acts_as_paranoid` gem ditolak (build-before-gem principle).
- **NO MAILER AT ALL di v1**: tidak ada `InvitationsMailer`, tidak ada `PasswordsMailer`. Rails 8 generator output untuk PasswordsController + PasswordsMailer + passwords views + routes di-strip setelah generator run (U2). Password reset = admin manual via `bin/rails console` (documented di `docs/operations.md`). Rasional: internal tool 10 orang, email infrastructure adalah overhead yang gak sebanding dengan nilainya di v1.
- **Invitation via copy-link, bukan email**: admin/member klik "Invite", isi email address, submit → sistem generate Invitation record + token, tampilkan URL invite di layar. User manual copy-paste link ke Slack/WA. Recipient visit link → acceptance form → account dibuat. Zero SMTP dependency.
- **Tailwind via `tailwindcss-rails` gem**: bundled standalone binary, no Node required. Default dari `rails new --css=tailwind`.

---

## Alternative Approaches Considered

- **Admin bootstrap via `config/admins.yml`** (per dhh-vibecoding:auth-setup skill recommendation): lebih aman (tidak bisa di-race), explicit. **Rejected**: butuh admin tahu email mereka sebelum deploy, nambah file config, nyusahin internal tool 10 orang. Risiko race-condition pada `User.count == 0` di production sangat rendah (traffic internal). Kalau kedepannya ada concern, tinggal migrasi ke yaml-based.
- **Devise untuk auth**: **Rejected** — PRD explicit "no Devise", dan Rails 8 built-in cukup.
- **acts_as_paranoid gem untuk soft delete**: **Rejected** — build-before-gem, `default_scope` + manual scope cukup untuk 2 tabel.
- **Store activity changes sebagai separate columns vs JSON**: **Rejected** — separate columns pecah per action type; JSON lebih fleksibel dan SQLite native support.
- **Stimulus controller untuk inline edit vs Turbo Frame**: pakai **Turbo Frame** — less JavaScript, native Rails 8 pattern, match DHH style. Stimulus dipakai hanya untuk micro-interactions (checkbox animation, filter toggle).

---

## Open Questions

### Resolved During Planning

- **Email column name**: `email_address` (generator default), update PRD
- **Password reset flow**: dihapus di v1. Admin manual reset via `bin/rails console`. PasswordsController + Mailer + views + routes + tests di-strip di U2.
- **Admin bootstrap**: first user self-register (per PRD, bukan yaml-based)
- **Invitation delivery**: copy-link manual (no mailer). URL ditampilkan di UI, admin paste ke Slack/WA.
- **Zero mailer policy v1**: tidak ada `ActionMailer` sama sekali di v1. Git: `bin/rails destroy mailer Passwords` setelah generator run.

### Deferred to Implementation

- **Activity UI — expanded inline atau separate panel?**: putuskan saat implement U14-U15; screenshot Things 3 reference dulu.
- **Exact Tailwind color palette**: match Things 3 — warna utama off-white/soft-gray, accent subtle blue. Nail down di Phase 4 polish.
- **Hard delete UI flow — admin panel atau per-user action di team list?**: putuskan saat implement U7.
- **Copy-to-clipboard fallback**: `navigator.clipboard` modern, tapi ada edge case di HTTP (bukan HTTPS) development. Fallback: `document.execCommand('copy')` atau manual select. Decide saat U5 test di dev.

---

## Output Structure

```
teamtodo/
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb            (modified — include Authentication)
│   │   ├── concerns/
│   │   │   └── authentication.rb                (generated)
│   │   ├── sessions_controller.rb               (generated)
│   │   ├── registrations_controller.rb          (new — admin bootstrap)
│   │   ├── invitations_controller.rb            (new)
│   │   ├── users_controller.rb                  (new — deactivate/reactivate/remove)
│   │   ├── tasks_controller.rb                  (new)
│   │   ├── todays_controller.rb                 (new)
│   │   ├── upcomings_controller.rb              (new)
│   │   ├── somedays_controller.rb               (new)
│   │   └── logbooks_controller.rb               (new)
│   ├── models/
│   │   ├── user.rb                              (generated + extended)
│   │   ├── session.rb                           (generated)
│   │   ├── current.rb                           (generated)
│   │   ├── task.rb                              (new)
│   │   ├── task_activity.rb                     (new)
│   │   ├── invitation.rb                        (new)
│   │   └── concerns/
│   │       └── activity_recorder.rb             (new)
│   ├── views/
│   │   ├── layouts/
│   │   │   └── application.html.erb             (modified — sidebar + Tailwind shell)
│   │   ├── sessions/                            (generated + styled)
│   │   ├── registrations/                       (new)
│   │   ├── invitations/                         (new)
│   │   ├── tasks/                               (new — partials for row/form/activity)
│   │   ├── todays/
│   │   ├── upcomings/
│   │   ├── somedays/
│   │   └── logbooks/
│   └── javascript/
│       └── controllers/
│           ├── filter_toggle_controller.js      (new — Stimulus)
│           ├── checkbox_controller.js           (new — Stimulus)
│           ├── copy_link_controller.js          (new — Stimulus, invite URL copy)
│           └── sidebar_controller.js            (new — Stimulus, mobile toggle)
├── config/
│   ├── routes.rb                                (modified heavily)
│   ├── deploy.yml                               (new — Kamal)
│   └── database.yml                             (default SQLite)
├── db/
│   ├── migrate/
│   │   ├── NNN_create_users.rb                  (generated)
│   │   ├── NNN_create_sessions.rb               (generated)
│   │   ├── NNN_add_profile_and_role_to_users.rb (new)
│   │   ├── NNN_create_invitations.rb            (new)
│   │   ├── NNN_create_tasks.rb                  (new)
│   │   └── NNN_create_task_activities.rb        (new)
│   └── schema.rb
├── test/
│   ├── fixtures/
│   │   ├── users.yml
│   │   ├── sessions.yml
│   │   ├── tasks.yml
│   │   ├── task_activities.yml
│   │   └── invitations.yml
│   ├── models/
│   ├── controllers/
│   ├── integration/
│   │   ├── authentication_flow_test.rb
│   │   ├── invitation_flow_test.rb
│   │   └── task_lifecycle_test.rb
│   └── system/
│       ├── today_view_test.rb
│       └── logbook_view_test.rb
└── docs/
    ├── PRD.md                                   (existing)
    └── plans/                                   (this file)
```

---

## Phased Delivery

### Phase 1 — Foundation + Authentication (U1–U7)

**Goal:** Tim bisa sign up (admin bootstrap), login, invite anggota via copy-link, deactivate/reactivate, admin bisa hard-delete. Shell UI siap dengan Tailwind + sidebar layout. **Zero mailer di v1.**

**Exit criteria:** Admin bootstrap works; invite via copy-link → accept flow works end-to-end tanpa SMTP; soft deactivate + admin hard-delete works; auth tests hijau; PasswordsController + Mailer fully stripped dari codebase.

### Phase 2 — Task Domain (U8–U12)

**Goal:** CRUD task + 4 views (Today/Upcoming/Someday/Logbook) functional. Inline edit via Turbo Frame. Filter toggle "Me/Everyone".

**Exit criteria:** User bisa create/edit/complete/delete task; semua view menampilkan filter data yang benar; integration test `task_lifecycle_test` hijau.

### Phase 3 — Audit Log (U13–U15)

**Goal:** TaskActivity mencatat semua state changes. Activity timeline tampil di expanded task.

**Exit criteria:** Setiap aksi task tercatat ke `task_activities` dengan actor + changes; UI menampilkan timeline di urutan kronologis.

### Phase 4 — Polish Things 3 Aesthetic (U16–U19)

**Goal:** Typography calm, whitespace generous, animasi checkbox halus, responsive mobile.

**Exit criteria:** Desktop + mobile viewport smooth; time-to-create < 5 detik; empty states informatif tapi minimal.

### Phase 5 — Production Deployment (U20–U22)

**Goal:** Live di Biznet VPS via Kamal 2. Admin pertama bootstrap di production.

**Exit criteria:** `https://teamtodo.<domain>` accessible, SSL valid, admin + 1 member bisa login dari production.

---

## Implementation Units

### Phase 1 — Foundation + Authentication

- [ ] U1. **Rails scaffold + Tailwind**

**Goal:** Initialize Rails 8 app di folder existing, config Tailwind, commit initial state.

**Requirements:** R4 (baseline untuk auth generator)

**Dependencies:** None (first unit)

**Files:**
- Create: entire Rails app skeleton via `rails new . --css=tailwind`
- Modify: `docs/PRD.md` (update section Schema `email` → `email_address`)
- Commit: `.gitignore` default, `Gemfile`, `config/*`, `bin/*`

**Approach:**
- Run `rails new .` dengan flag `--css=tailwind`. Default stack: SQLite, Solid Queue/Cache/Cable, Kamal, Turbo+Stimulus, Propshaft. Tidak ada flag skip — terima defaults.
- Verifikasi `bin/rails server` jalan dan menampilkan Rails default page.
- Run `bin/rails db:create db:migrate` (no migrations yet — sanity check).

**Patterns to follow:** Rails 8 new-app defaults; no custom gems di-add yet (build-before-gem principle).

**Test scenarios:**
- Happy path: `bin/rails server` start tanpa error; `http://localhost:3000` render default Rails welcome
- Integration: `bin/rails test` run (0 tests but no crash)

**Verification:**
- Folder terisi Rails 8.1 app structure
- `Gemfile.lock` resolve successfully
- `bin/rails about` menampilkan Rails 8.1.x

---

- [ ] U2. **Run authentication generator**

**Goal:** Generate Rails 8 built-in auth (User, Session, Current, controllers, Authentication concern).

**Requirements:** R4

**Dependencies:** U1

**Files:**
- Create (via generator):
  - `app/models/user.rb`, `app/models/session.rb`, `app/models/current.rb`
  - `app/controllers/sessions_controller.rb`, `app/controllers/passwords_controller.rb`
  - `app/controllers/concerns/authentication.rb`
  - `app/views/sessions/new.html.erb`, `app/views/passwords/new.html.erb`, `app/views/passwords/edit.html.erb`
  - `app/mailers/passwords_mailer.rb`
  - `db/migrate/NNN_create_users.rb`, `db/migrate/NNN_create_sessions.rb`
- Modify: `Gemfile` (bcrypt added), `config/routes.rb`
- Test: `test/models/user_test.rb`, `test/controllers/sessions_controller_test.rb`, `test/fixtures/users.yml`, `test/fixtures/sessions.yml` (generator auto-creates)

**Approach:**
- `bin/rails generate authentication`
- Run migrations: `bin/rails db:migrate`
- Add `include Authentication` di `ApplicationController` (generator biasanya sudah nambahin, verifikasi)
- **Strip PasswordsController + PasswordsMailer** setelah generator:
  - Hapus `app/controllers/passwords_controller.rb`
  - Hapus `app/mailers/passwords_mailer.rb` + `app/views/passwords_mailer/`
  - Hapus `app/views/passwords/`
  - Hapus `test/controllers/passwords_controller_test.rb`, `test/mailers/passwords_mailer_test.rb`
  - Hapus routes `resources :passwords, param: :token` (dan `resource :password_reset` kalau ada) dari `config/routes.rb`
- Rationale: v1 zero-mailer policy. Password reset via `bin/rails console`.

**Patterns to follow:**
- Rails 8 auth skill guidance (dhh-vibecoding:auth-setup)
- `has_secure_password` dengan bcrypt
- Session model dengan IP + user_agent untuk multi-device awareness
- `Current.user` via `ActiveSupport::CurrentAttributes`

**Test scenarios:**
- Happy path: `User.create!(email_address: "a@b.com", password: "secret123")` sukses, `password_digest` terisi hash
- Happy path: `User.authenticate_by(email_address: "a@b.com", password: "secret123")` return user
- Error path: wrong password → `authenticate_by` return nil
- Integration: generated sessions_controller_test passes (login/logout flow)

**Verification:**
- `bin/rails db:migrate` sukses; `users` + `sessions` table exist
- `bin/rails test` — generator-created tests hijau
- `bin/rails c` → `User.new` tidak throw

---

- [ ] U3. **Extend User model (name, role, deactivated_at)**

**Goal:** Tambah kolom `name`, `role`, `deactivated_at` ke users table. Update model dengan validations + scopes.

**Requirements:** R1, R3

**Dependencies:** U2

**Files:**
- Create: `db/migrate/NNN_add_profile_and_role_to_users.rb`
- Modify: `app/models/user.rb`
- Test: `test/models/user_test.rb`, `test/fixtures/users.yml`

**Approach:**
- Migration:
  - `t.string :name, null: false, limit: 100`
  - `t.string :role, null: false, default: "member", limit: 10`
  - `t.datetime :deactivated_at` (nullable)
  - `add_index :users, :deactivated_at`
- Model:
  - `validates :name, presence: true, length: { maximum: 100 }`
  - `validates :role, inclusion: { in: %w[admin member] }`
  - `scope :active, -> { where(deactivated_at: nil) }`
  - `scope :deactivated, -> { where.not(deactivated_at: nil) }`
  - Method `admin?` → `role == "admin"`
  - Method `deactivate!` → `update!(deactivated_at: Time.current)`
  - Method `reactivate!` → `update!(deactivated_at: nil)`
- Fixtures: add `admin` and `member` user samples

**Patterns to follow:**
- DHH: string role (bukan boolean admin) — extendable
- Scopes untuk common queries
- Predicate method `admin?` untuk authorization checks

**Test scenarios:**
- Happy path: `user.admin?` true untuk role "admin", false untuk "member"
- Happy path: `User.active` exclude deactivated users
- Happy path: `user.deactivate!` set `deactivated_at`, user excluded dari `.active`
- Happy path: `user.reactivate!` clear `deactivated_at`
- Edge case: `role: "anything_else"` gagal validasi
- Edge case: `name: ""` gagal validasi presence
- Edge case: `name` length > 100 gagal validasi

**Verification:**
- Migration reversible (`db:rollback && db:migrate`)
- Fixture users load tanpa error
- `User.active.count` + `User.deactivated.count` = `User.count`

---

- [ ] U4. **Registrations controller (admin bootstrap)**

**Goal:** Self-register flow yang HANYA aktif saat `User.count == 0`. User pertama otomatis admin.

**Requirements:** R1

**Dependencies:** U3

**Files:**
- Create: `app/controllers/registrations_controller.rb`
- Create: `app/views/registrations/new.html.erb`
- Modify: `config/routes.rb` (tambah `resources :registrations, only: [:new, :create]`)
- Modify: `app/controllers/concerns/authentication.rb` kalau perlu `allow_unauthenticated_access` untuk Registrations
- Test: `test/controllers/registrations_controller_test.rb`, `test/integration/authentication_flow_test.rb`

**Approach:**
- `RegistrationsController#new`: kalau `User.any?` → redirect ke new_session_path dengan alert "Signup closed. Ask an admin to invite you."
- `RegistrationsController#new`: kalau `User.none?` → render form (email_address, name, password, password_confirmation)
- `RegistrationsController#create`: sama guard. Kalau lolos, create user dengan `role: "admin"`, sign in, redirect ke root.
- `allow_unauthenticated_access` di controller ini.
- View: form minimal Tailwind (logo "TeamTodo", 4 fields, submit button, heading "Create your admin account").

**Execution note:** Start with integration test `authentication_flow_test` yang cover: bootstrap admin → 2nd user self-register blocked → 2nd user via invite works. Test-first untuk guard logic.

**Patterns to follow:**
- DHH: REST purity — `RegistrationsController#new/create`, bukan custom action
- `Current.session = @session` setelah sign in (ikutin generator pattern)
- Thin controller, validation di model

**Test scenarios:**
- Happy path: `User.count == 0` → GET /registrations/new render form
- Happy path: POST /registrations with valid params → user created dengan role="admin", session dibuat, redirect ke root
- Happy path: setelah admin dibuat, GET /registrations/new → redirect ke /session/new with alert
- Error path: POST /registrations saat `User.any?` → redirect ke /session/new, no user created
- Error path: invalid params (password mismatch) → re-render form dengan error
- Integration: `authentication_flow_test` — full bootstrap → invite → login cycle

**Verification:**
- First visit ke fresh DB menampilkan signup form
- Setelah admin dibuat, `/registrations/new` redirect
- `User.first.admin?` returns true

---

- [ ] U5. **Invitation model + copy-link flow (no mailer)**

**Goal:** User existing bisa generate invite link untuk email baru. URL ditampilkan di layar untuk manual copy-paste ke Slack/WA. Recipient buka link → form set name + password → jadi user baru dengan role="member". **Zero email infrastructure.**

**Requirements:** R2

**Dependencies:** U4

**Files:**
- Create: `db/migrate/NNN_create_invitations.rb`
- Create: `app/models/invitation.rb`
- Create: `app/controllers/invitations_controller.rb`
- Create: `app/views/invitations/new.html.erb` (form untuk invite — email address only)
- Create: `app/views/invitations/create.html.erb` atau `_invitation_link.html.erb` partial — **tampilkan URL lengkap + tombol "Copy link"** setelah create sukses
- Create: `app/views/invitations/show.html.erb` (acceptance form dari invite link — name + password)
- Create: `app/views/invitations/index.html.erb` (daftar pending invites dengan copy-link per row)
- Create: `app/javascript/controllers/copy_link_controller.js` (Stimulus — clipboard copy + ✓ feedback)
- Modify: `config/routes.rb`, `app/models/user.rb` (has_many :invitations_sent, has_one :accepted_invitation)
- Test: `test/models/invitation_test.rb`, `test/controllers/invitations_controller_test.rb`, `test/integration/invitation_flow_test.rb`, `test/fixtures/invitations.yml`

**Approach:**
- Migration sesuai PRD section Schema (email, token, invited_by_id, accepted_by_id, expires_at, accepted_at).
- Model `Invitation`:
  - `before_validation :generate_token, on: :create` → `self.token ||= SecureRandom.uuid`
  - `before_validation :set_expiration, on: :create` → `self.expires_at ||= 7.days.from_now`
  - `validates :email, presence: true, format: URI::MailTo::EMAIL_REGEXP`
  - `validates :token, presence: true, uniqueness: true`
  - Scope `pending` → `where(accepted_at: nil).where("expires_at > ?", Time.current)`
  - Scope `expired` → `where(accepted_at: nil).where("expires_at <= ?", Time.current)`
  - Class method `Invitation.invite!(email:, invited_by:)` → expire existing pending untuk email itu (`update_all(expires_at: Time.current)`), lalu create baru. **Tidak enqueue mailer.**
  - Method `accept_url(host:)` → build URL dari `Rails.application.routes.url_helpers.invitation_url(token, host: host)`
- Controller:
  - `#new` + `#create` — authenticated users bisa invite. Create via `Invitation.invite!(...)`. Response menampilkan invite URL + copy button.
  - `#index` — list pending invites (visible to all users for transparency). Setiap row punya URL + copy button + "Expires in N days".
  - `#show` (no auth) — find by token, render acceptance form. Invalid/expired/accepted → 404 + friendly message "Link no longer valid — ask to be reinvited".
  - `#update` (no auth) — finalize: create user dengan role="member", set `accepted_at`/`accepted_by_id`, sign in, redirect ke root.
  - `allow_unauthenticated_access only: [:show, :update]`.
- Stimulus `copy_link_controller`:
  - `#copy` → `navigator.clipboard.writeText(value)`, swap button text ke "✓ Copied" 2 detik.

**Execution note:** Test-first integration `invitation_flow_test` — cover full flow tanpa mailer. Assert response HTML contains invite URL token.

**Patterns to follow:**
- `Invitation.invite!` class method — 37signals pattern untuk orchestrated creation
- Guards via `before_action` di controller
- Stimulus minimal — cuma clipboard interaction

**Test scenarios:**
- Happy path: `Invitation.invite!(email: "new@x.com", invited_by: admin)` create invitation dengan token + expires_at = 7 days from now
- Happy path: POST /invitations (authenticated) → create invitation, response body contains `invitation_url(token)` visible
- Happy path: GET /invitations/<valid_token> (no auth) render acceptance form dengan name + password fields
- Happy path: POST /invitations/<token> dengan valid params → User dibuat role="member", invitation.accepted_at + accepted_by_id terisi, user signed in, redirect ke root
- Happy path: re-invite email yang sudah ada pending → invite lama `expires_at` → `Time.current` (expired), invite baru dibuat dengan token baru
- Happy path: GET /invitations (authenticated) → list pending invitations dengan URL masing-masing
- Edge case: token invalid (random string) → 404 with friendly message
- Edge case: token expired → 404 with "link no longer valid"
- Edge case: token sudah di-accept → 404
- Edge case: POST /invitations tanpa email → validation error, re-render form
- Edge case: POST /invitations dengan email yang sudah jadi User active → validation error "User already exists"
- Error path: POST /invitations/<token> dengan password mismatch → re-render acceptance form
- Error path: unauthenticated user POST /invitations → redirect ke login
- Integration: `invitation_flow_test` full cycle (invite → copy URL → visit → accept → signed in as new member)

**Verification:**
- Invite flow end-to-end works tanpa SMTP config
- `Invitation.pending.count` akurat setelah invite + re-invite scenarios
- Accepted invitation menghasilkan user baru dengan role="member" dan signed in
- Copy button visually feedback "Copied" setelah click

---

- [ ] U6. **User deactivation + admin hard-delete**

**Goal:** Semua user bisa soft-deactivate diri sendiri atau user lain. Admin bisa hard-delete (purge).

**Requirements:** R3

**Dependencies:** U5

**Files:**
- Create: `app/controllers/users_controller.rb`
- Create: `app/views/users/index.html.erb` (team list), `app/views/users/_user.html.erb` (partial)
- Modify: `config/routes.rb` (`resources :users, only: [:index, :destroy]` + `member { patch :deactivate, :reactivate }`)
- Test: `test/controllers/users_controller_test.rb`, `test/integration/user_removal_test.rb`

**Approach:**
- Controller:
  - `#index` — list semua users (active + deactivated di-group), dengan action buttons
  - `#deactivate` (PATCH) — `@user.deactivate!`, any authenticated user
  - `#reactivate` (PATCH) — `@user.reactivate!`, any authenticated user
  - `#destroy` (DELETE) — admin-only guard (`before_action :require_admin`), hard-delete via `@user.destroy` (cascade nullify ditangani oleh associations)
- Guard:
  - Self-deactivate: jika user deactivate dirinya sendiri, sign out + redirect ke login
  - Last admin protection: prevent hard-delete atau deactivate admin terakhir (check `User.active.admin.count > 1` sebelum destroy)
- View: team list dengan 3 section: "Admins", "Members", "Deactivated". Setiap row punya Deactivate/Reactivate/Remove buttons (Remove hanya untuk admin viewer).

**Execution note:** Test-first untuk last-admin protection — ini cara gampang bikin lockout.

**Patterns to follow:**
- REST: `resources :users` dengan member actions untuk state changes (deactivate/reactivate mungkin lebih tepat jadi `resource :deactivation` per DHH state-as-resource, tapi member action OK untuk v1)
- `require_admin` concern pattern dari authentication
- `dependent: :nullify` di `has_many` Task/Activity/Invitation

**Test scenarios:**
- Happy path: member deactivate member lain → `deactivated_at` terisi, user muncul di "Deactivated" section
- Happy path: admin hard-delete member → user row destroyed, associated tasks → `assignee_id: NULL`, sessions destroyed
- Happy path: user deactivate dirinya → sign out, redirect ke login
- Edge case: reactivate user yang sudah active → no-op (idempotent)
- Error path: non-admin coba DELETE → redirect dengan "Forbidden"
- Error path: destroy last active admin → refused dengan error
- Edge case: deactivate last active admin → refused
- Integration: `user_removal_test` — soft → reactivate → hard-delete full cycle

**Verification:**
- Team page menampilkan semua user dengan grouping correct
- Hard-delete user yang punya task → tasks jadi unassigned (assignee_id NULL), tidak destroyed
- Last admin tidak bisa di-lock-out

---

- [ ] U7. **Application layout + navigation shell**

**Goal:** Layout dasar dengan sidebar kiri (nav: Today/Upcoming/Someday/Logbook + Team + Invite button) dan main panel. Styled Tailwind calm.

**Requirements:** R15 (partial — shell dulu, polish di Phase 4)

**Dependencies:** U6

**Files:**
- Modify: `app/views/layouts/application.html.erb`
- Create: `app/views/shared/_sidebar.html.erb`
- Create: `app/views/shared/_flash.html.erb`
- Modify: `app/assets/stylesheets/application.tailwind.css` (base theme tokens)
- Style (restyle): generated `app/views/sessions/new.html.erb`

**Approach:**
- Layout: flex row, sidebar fixed left 240px, main panel flex-1.
- Sidebar sections: app title, nav links (4 views), Team section (show active users + invite button), footer (current user + sign out).
- Tailwind theme: off-white background, soft gray borders, single accent blue, system font stack.
- Nav link active state based on `current_page?` helper.
- Session/registration views restyle: centered card, minimal.
- Flash partial di atas main panel.

**Patterns to follow:**
- `_sidebar.html.erb` sebagai partial (bukan ViewComponent)
- Use built-in `current_page?` helper
- Tailwind utility classes langsung di ERB (no @apply for v1)

**Test scenarios:**
- Test expectation: none for pure layout/styling. Coverage via Phase 2+ system tests yang load layout.

**Verification:**
- Semua 4 nav links render (walau target controllers belum ada — placeholder routes)
- Sign in page styled Tailwind
- Screenshot vs Things 3 reference — "feels calm" check

---

### Phase 2 — Task Domain

- [ ] U8. **Task model + migration**

**Goal:** Buat `tasks` table + model dengan associations + scopes sesuai PRD Schema.

**Requirements:** R5, R8

**Dependencies:** U3 (users), U7 (layout)

**Files:**
- Create: `db/migrate/NNN_create_tasks.rb`
- Create: `app/models/task.rb`
- Modify: `app/models/user.rb` (add `has_many :created_tasks`, `:assigned_tasks` with dependent: :nullify)
- Test: `test/models/task_test.rb`, `test/fixtures/tasks.yml`

**Approach:**
- Migration mengikuti PRD Schema `tasks`: creator_id, assignee_id, completed_by_id (semua nullable, to_table :users), title (NOT NULL), notes (text), due_on (date), completed_at, deleted_at, timestamps. Indexes: assignee_id, creator_id, due_on, composite [deleted_at, completed_at, due_on].
- Model:
  - Associations `belongs_to :creator/:assignee/:completed_by, optional: true, class_name: "User"`
  - `has_many :activities, class_name: "TaskActivity", dependent: :destroy` (placeholder — U13 creates TaskActivity)
  - `default_scope { where(deleted_at: nil) }`
  - Scopes: `open`, `completed`, `today`, `upcoming`, `someday`
  - `validates :title, presence: true, length: { maximum: 255 }`
  - Method `complete!(by:)` → `update!(completed_at: Time.current, completed_by: by)`
  - Method `reopen!` → `update!(completed_at: nil, completed_by: nil)`
  - Method `soft_delete!` → `update!(deleted_at: Time.current)`
  - Method `restore!` → `update!(deleted_at: nil)` (bypass default_scope via `unscoped`)

**Patterns to follow:**
- PRD Schema section — authoritative source untuk kolom/index/association
- DHH: state methods di model (`complete!`, `reopen!`) bukan service object
- Timestamps over booleans (completed_at, deleted_at)

**Test scenarios:**
- Happy path: `Task.create!(title: "X", creator: user)` sukses
- Happy path: `task.complete!(by: user)` set completed_at + completed_by
- Happy path: `task.reopen!` clear completed_at + completed_by
- Happy path: `task.soft_delete!` → task tidak muncul di `Task.all` (default_scope)
- Happy path: `Task.today` return tasks dengan due_on <= today
- Happy path: `Task.someday` return tasks dengan due_on IS NULL
- Edge case: `title: ""` gagal validasi
- Edge case: `title` length > 255 gagal validasi
- Edge case: destroying user with assigned tasks → tasks.assignee_id jadi NULL (tidak destroy)
- Edge case: destroying user with created tasks → tasks.creator_id NULL

**Verification:**
- Migration reversible
- Fixture tasks load sukses
- `User.destroy` user yang punya task tidak cascade destroy task

---

- [ ] U9. **Tasks REST controller + inline create**

**Goal:** CRUD endpoint untuk task. Quick-add input di atas setiap view. Turbo Frame untuk inline form.

**Requirements:** R5, R17

**Dependencies:** U8

**Files:**
- Create: `app/controllers/tasks_controller.rb`
- Create: `app/views/tasks/_task.html.erb` (single row partial)
- Create: `app/views/tasks/_form.html.erb` (inline form partial)
- Create: `app/views/tasks/_quick_add.html.erb` (input di atas view)
- Modify: `config/routes.rb` (`resources :tasks`)
- Test: `test/controllers/tasks_controller_test.rb`

**Approach:**
- Controller REST: index (tidak dipakai — views punya controller sendiri), new, create, show, edit, update, destroy.
- `#create`: set `creator: Current.user`, `assignee: Current.user` (default — bisa diganti di form), respond dengan `turbo_stream.prepend` ke list kalau turbo_stream request.
- `#destroy`: `@task.soft_delete!` (bukan hard destroy) — admin-only untuk restore via admin panel nanti.
- `#update`: update attributes, handle reassignment edge case (assignee change).
- `params.require(:task).permit(:title, :notes, :due_on, :assignee_id)`.

**Execution note:** Test-first integration `task_lifecycle_test` — create → edit → complete → reopen → delete.

**Patterns to follow:**
- RESTful actions — no custom actions
- Turbo Stream response format untuk inline updates
- Partials untuk row + form

**Test scenarios:**
- Happy path: POST /tasks with valid params → task created, creator/assignee set correctly
- Happy path: PATCH /tasks/:id → attributes updated
- Happy path: DELETE /tasks/:id → soft delete (deleted_at set, not destroyed)
- Happy path: POST /tasks via turbo_stream → response is turbo stream prepend
- Edge case: POST with missing title → 422 with error partial
- Edge case: PATCH changing assignee_id to deactivated user → validation error (atau allow tapi flag)
- Error path: non-authenticated → redirect to login
- Integration: `task_lifecycle_test` full cycle

**Verification:**
- Quick-add works di all 4 views
- Inline edit via Turbo Frame berfungsi tanpa full reload
- Soft-deleted task tidak muncul lagi di views

---

- [ ] U10. **4 views: Today / Upcoming / Someday / Logbook**

**Goal:** Controller + view untuk 4 view utama, dengan filter toggle "Me/Everyone".

**Requirements:** R7, R9, R10, R11, R12

**Dependencies:** U9

**Files:**
- Create: `app/controllers/todays_controller.rb`, `upcomings_controller.rb`, `somedays_controller.rb`, `logbooks_controller.rb`
- Create: corresponding `app/views/{todays,upcomings,somedays,logbooks}/index.html.erb`
- Create: `app/views/shared/_filter_toggle.html.erb` (Me/Everyone)
- Create: `app/javascript/controllers/filter_toggle_controller.js` (Stimulus)
- Modify: `config/routes.rb` (root to `todays#index`, `resources :todays, :upcomings, :somedays, :logbooks, only: [:index]`)
- Test: `test/controllers/todays_controller_test.rb` (+ others), `test/system/today_view_test.rb`, `test/system/logbook_view_test.rb`

**Approach:**
- Common concern `FilterableByAssignee` di concerns/ — baca `params[:filter]` ("me" atau "everyone"), scope tasks accordingly, default "me".
- Today: `Task.open.today` → grouped by "Overdue" (due_on < today) vs "Today" (due_on == today) vs untitled (no date but manually in today — actually, "today" = due_on <= today AND due_on IS NOT NULL).

Wait — Today mendefinisikan: "tasks due today + overdue". Clarify: tasks dengan `due_on <= Date.current` AND `completed_at IS NULL` AND `deleted_at IS NULL`.

- Upcoming: `Task.open.upcoming` → `due_on > today`, grouped by date.
- Someday: `Task.open.where(due_on: nil)`.
- Logbook: `Task.completed` → group by `completed_at::date`, order desc.
- Filter toggle Stimulus: on change, navigate to `?filter=me` atau `?filter=everyone`, preserve scroll.

**Patterns to follow:**
- Concern untuk shared filtering logic
- Stimulus controller untuk filter toggle (minimal JS)
- View: ERB dengan `each_with_object` untuk group, `render` partial untuk setiap task

**Test scenarios:**
- Happy path: GET /todays → tampilkan tasks dengan due_on <= today, creator/assignee = current_user (default me)
- Happy path: GET /todays?filter=everyone → tampilkan semua tasks due_on <= today
- Happy path: GET /upcomings → tasks dengan due_on > today, grouped per tanggal
- Happy path: GET /somedays → tasks dengan due_on IS NULL
- Happy path: GET /logbooks → completed tasks, grouped by completion date
- Edge case: deactivated user's tasks muncul di "Everyone" tapi bukan assignable
- Edge case: overdue task (due_on < today, not completed) muncul di Today dengan "Overdue" label
- System test: today_view_test — create task, mark done, appears in logbook
- System test: logbook_view_test — group dates render correctly (Today, Yesterday, specific date)

**Verification:**
- Root path redirects ke /todays
- Filter toggle works across all 4 views
- Task yang mark done di Today hilang dari Today, muncul di Logbook "Today" group

---

- [ ] U11. **Inline edit via Turbo Frame**

**Goal:** Klik task → expand inline dengan Turbo Frame, edit fields, save pakai Turbo Stream.

**Requirements:** R5, R17

**Dependencies:** U10

**Files:**
- Modify: `app/views/tasks/_task.html.erb` (wrap di turbo_frame_tag)
- Modify: `app/views/tasks/_form.html.erb` (rendered di dalam frame saat edit)
- Modify: `app/controllers/tasks_controller.rb` (#edit + #update format.turbo_stream)
- Create: `app/views/tasks/update.turbo_stream.erb`

**Approach:**
- `turbo_frame_tag dom_id(task)` wraps setiap task row.
- Klik task → GET /tasks/:id/edit → render form di dalam frame.
- Submit form → PATCH /tasks/:id → respond turbo_stream: replace frame dengan updated task partial, + turbo_stream append activity ke timeline (kalau timeline terbuka — handled di U15).
- Cancel button di form → link ke /tasks/:id (show action) yang render partial task biasa di frame.

**Patterns to follow:**
- Rails 8 Turbo Frame pattern
- `dom_id` helper
- Partials untuk row + form agar shared antara render modes

**Test scenarios:**
- Happy path: GET /tasks/:id/edit (turbo_frame) → return form partial
- Happy path: PATCH /tasks/:id → turbo_stream replace task DOM
- Happy path: cancel → GET /tasks/:id returns row partial
- System test: edit task title inline, verify no full page reload, updated title visible

**Verification:**
- Edit task inline tanpa full-page reload
- Multiple task rows independent (editing task A doesn't affect task B)
- Form fields: title, notes (textarea), assignee (select), due_on (date)

---

- [ ] U12. **Assignee selection + team filter polish**

**Goal:** Dropdown assignee di task form menampilkan hanya active users. Filter "Everyone" vs "Me" smooth.

**Requirements:** R7

**Dependencies:** U11

**Files:**
- Modify: `app/views/tasks/_form.html.erb` (assignee select)
- Modify: `app/javascript/controllers/filter_toggle_controller.js`

**Approach:**
- Assignee select: `collection_select :assignee_id, User.active, :id, :name`. Default: current_user saat create.
- Filter toggle: 2 button group, highlight aktif berdasar `params[:filter]`.
- Persist filter preference di session (optional — nice-to-have): `session[:task_filter] = params[:filter] if params[:filter].present?`.

**Test scenarios:**
- Happy path: dropdown assignee hanya menampilkan active users (not deactivated)
- Happy path: filter toggle click → URL berubah, list reload, toggle state update
- Edge case: task dengan assignee yang sudah deactivated → tetap tampil di list dengan nama struck-through atau italic

**Verification:**
- Deactivated user tidak di dropdown
- Filter state visual clear (aktif vs non-aktif)
- Existing task dengan deactivated assignee masih accessible

---

### Phase 3 — Audit Log

- [ ] U13. **TaskActivity model + migration**

**Goal:** Buat `task_activities` table + model append-only.

**Requirements:** R13

**Dependencies:** U8

**Files:**
- Create: `db/migrate/NNN_create_task_activities.rb`
- Create: `app/models/task_activity.rb`
- Modify: `app/models/user.rb` (has_many :task_activities, foreign_key: :actor_id, dependent: :nullify)
- Test: `test/models/task_activity_test.rb`, `test/fixtures/task_activities.yml`

**Approach:**
- Migration sesuai PRD Schema: task_id (NOT NULL), actor_id (nullable, to_table :users), action (string 30), changes (json), **no updated_at** (immutable).
- Model:
  - `belongs_to :task`
  - `belongs_to :actor, class_name: "User", optional: true`
  - `ACTIONS = %w[created edited completed reopened reassigned deleted restored].freeze`
  - `validates :action, inclusion: { in: ACTIONS }`
  - Freeze after create: `after_initialize -> { freeze if persisted? }` — prevent edits
  - Scope `recent` → `order(created_at: :desc)`
- Fixtures sample.

**Patterns to follow:**
- Immutable records — no updated_at, freeze on load
- JSON column (SQLite native)
- Inclusion validation pakai constant

**Test scenarios:**
- Happy path: create TaskActivity dengan action valid → sukses
- Happy path: `activity.changes["title"]` readable kalau di-set saat create
- Edge case: action invalid → validation error
- Edge case: update activity.action → raises FrozenError (kalau freeze di `after_initialize` tersetup)
- Edge case: actor destroyed → activity.actor_id NULL (nullify)
- Edge case: task destroyed → activity destroyed (cascade)

**Verification:**
- Migration reversible
- `task_activities` table tidak punya `updated_at` column
- Loaded activity tidak bisa di-modify

---

- [ ] U14. **Activity recording via callbacks (concern)**

**Goal:** Setiap state change di Task otomatis record ke task_activities.

**Requirements:** R13

**Dependencies:** U13

**Files:**
- Create: `app/models/concerns/activity_recorder.rb`
- Modify: `app/models/task.rb` (include ActivityRecorder)
- Modify: `app/controllers/application_controller.rb` (kalau perlu expose Current.user ke model — sudah ada via Current)
- Test: `test/models/task_activity_test.rb` (extend dengan callback coverage), `test/integration/task_lifecycle_test.rb`

**Approach:**
- Concern `ActivityRecorder`:
  - `after_create :record_created_activity`
  - `after_update :record_edited_activity` (guard: kalau bukan status change)
  - `after_save :record_status_activity` kalau `saved_change_to_completed_at?` (completed / reopened)
  - `after_save :record_reassigned` kalau `saved_change_to_assignee_id?`
  - `before_destroy` (soft delete via callback ya atau after_update saat deleted_at berubah — pakai pendekatan kedua karena destroy = soft)
  - Actor: `Current.user`
- Methods:
  - `record_created_activity` → `activities.create!(action: "created", actor: Current.user)`
  - `record_edited_activity` → capture `saved_changes.slice("title", "notes", "due_on")` ke JSON, action "edited"
  - `record_status_activity` → kalau completed_at baru: action "completed"; kalau null lagi: "reopened"
  - `record_reassigned` → action "reassigned", changes: `{"assignee_id" => saved_change_to_assignee_id}`
  - Via `update(deleted_at: ...)`: action "deleted" atau "restored"

**Execution note:** Test-first — callbacks susah debug kalau test belated. Integration test yang capture activity after each action.

**Patterns to follow:**
- Rails concern untuk cross-cutting behavior
- Active Record `saved_change_to_*` predicates
- `Current.user` accessible dari model via CurrentAttributes

**Test scenarios:**
- Happy path: create task → activity dengan action "created", actor = Current.user
- Happy path: update title only → activity "edited" dengan changes: {title: ["old","new"]}
- Happy path: complete! → activity "completed"
- Happy path: reopen! → activity "reopened"
- Happy path: change assignee_id → activity "reassigned" dengan old/new assignee
- Happy path: soft_delete! → activity "deleted"
- Happy path: restore! → activity "restored"
- Edge case: multi-field update (title + notes) → satu activity dengan changes mencakup dua field
- Edge case: no-op update (saved_changes empty) → no activity recorded
- Edge case: Current.user nil (background job context) → actor_id nil (not crash)
- Integration: `task_lifecycle_test` — create, edit, complete, reopen, reassign, delete → assert `task.activities.count == 6` dengan actions yang benar

**Verification:**
- Setelah task lifecycle full cycle, `task.activities.pluck(:action)` sesuai urutan
- `changes` JSON accurate
- Zero duplicate activities per action

---

- [ ] U15. **Activity timeline UI**

**Goal:** Timeline aktivitas tampil di expanded task view, kronologis, dengan actor name + human-readable action.

**Requirements:** R14

**Dependencies:** U14, U11

**Files:**
- Create: `app/views/task_activities/_activity.html.erb`
- Modify: `app/views/tasks/_form.html.erb` (tambah activity timeline di bawah form fields saat edit mode)
- Create: `app/helpers/task_activities_helper.rb` (format readable action)
- Test: `test/helpers/task_activities_helper_test.rb`, `test/system/task_activity_timeline_test.rb`

**Approach:**
- Helper: `describe_activity(activity)` → human string: "William created this task", "Rina completed it", "Andi edited title (was 'X', now 'Y')", "Anonymous edited notes" kalau actor nil.
- Partial: small gray text, date stamp relative ("2 hours ago" via `time_ago_in_words` helper), icon per action type (optional — keep minimal for v1).
- Order: chronological descending (newest first) atau ascending (oldest first, reading top-to-bottom). Default: **descending** (newest aksi paling atas).
- Show max 20 activities initially, "show all" link kalau lebih.

**Test scenarios:**
- Happy path: task dengan activities → timeline render dengan text correct per action type
- Happy path: activity dengan actor nil → "Anonymous" atau "Deactivated user" label
- Happy path: `describe_activity(edited_activity)` include changed fields
- System test: task dengan 5 aksi → timeline menampilkan 5 entries kronologis

**Verification:**
- Timeline readable, konsisten Things 3 calm style
- Actor name link ke team page (optional)
- Relative timestamps auto-update tidak perlu (reload sudah enough)

---

### Phase 4 — Polish Things 3 Aesthetic

- [ ] U16. **Typography + spacing + color tokens**

**Goal:** Match Things 3 calm aesthetic: serif-ish heading, generous line-height, off-white canvas, subtle borders.

**Requirements:** R15

**Dependencies:** U15 (after functional phases)

**Files:**
- Modify: `app/assets/stylesheets/application.tailwind.css`
- Modify: `app/views/layouts/application.html.erb` (body class)

**Approach:**
- Tailwind config: custom colors (`bg: #fafaf7` off-white, accent `#2563eb` single blue, muted `#6b7280`, border `#e5e7eb`).
- Font: system stack default, heading medium-weight (font-medium, bukan bold), body regular.
- Spacing: tracking-tight untuk heading, generous py-4 antar section.
- Checkbox custom: round, subtle border, check animation saat mark done.

**Test scenarios:**
- Test expectation: none. Visual inspection + screenshot comparison ke Things 3 reference.

**Verification:**
- Screenshot "feels calm" (side-by-side dengan Things 3)
- Accessible contrast (WCAG AA) — check dengan browser devtool
- No overwhelming color — single accent dominan

---

- [ ] U17. **Micro-animations (checkbox check, task removal)**

**Goal:** Checkbox centang → smooth strikethrough + fade; mark-done task → slide out ke Logbook.

**Requirements:** R15

**Dependencies:** U16

**Files:**
- Create: `app/javascript/controllers/checkbox_controller.js` (Stimulus)
- Modify: `app/views/tasks/_task.html.erb` (add data-controller, data-action)
- Modify: `app/assets/stylesheets/application.tailwind.css` (transition classes)

**Approach:**
- Stimulus `checkbox_controller`:
  - `#toggle(event)` → preventDefault, add "completing" class (CSS transition 300ms: strikethrough + opacity 0.5), tunggu transition end, submit form (Turbo akan handle response).
- CSS: `.completing { text-decoration: line-through; opacity: 0.5; transition: all 300ms ease; }`
- Post-complete: Turbo Stream remove dari list (karena task sekarang completed, tidak masuk `.open` scope).

**Test scenarios:**
- Happy path: click checkbox → visual strikethrough → disappear dari Today dalam < 500ms
- Edge case: rapid double-click → handle gracefully (disabled state)
- System test: click checkbox → verify task hilang dari Today, muncul di Logbook

**Verification:**
- Animation smooth, bukan janky
- Mobile tap juga works

---

- [ ] U18. **Responsive mobile layout**

**Goal:** Sidebar collapse ke hamburger di viewport < 768px. Touch targets ≥ 44px.

**Requirements:** R16

**Dependencies:** U16

**Files:**
- Modify: `app/views/layouts/application.html.erb`
- Modify: `app/views/shared/_sidebar.html.erb`
- Create: `app/javascript/controllers/sidebar_controller.js` (toggle open/close)

**Approach:**
- `md:flex` layout: sidebar visible on desktop, hidden on mobile.
- Top bar on mobile: hamburger button, app title.
- Sidebar mobile: slide-in overlay dari kiri, tap di luar untuk close.
- Touch targets: checkbox, task row, action buttons minimum 44px height.

**Test scenarios:**
- Happy path: viewport 375px → hamburger muncul, sidebar hidden
- Happy path: tap hamburger → sidebar slide in
- Happy path: tap task row on mobile → expand inline (same as desktop)
- Edge case: rotate portrait→landscape saat sidebar open → smooth transition

**Verification:**
- Lighthouse mobile score > 85
- Touch targets tidak cramped
- No horizontal scroll

---

- [ ] U19. **Empty states + micro-copy**

**Goal:** Empty state untuk tiap view tidak terasa "kosong sad" — match Things 3 delight.

**Requirements:** R15

**Dependencies:** U18

**Files:**
- Modify: `app/views/todays/index.html.erb`, `upcomings/index.html.erb`, `somedays/index.html.erb`, `logbooks/index.html.erb`
- Modify: `app/views/users/index.html.erb` (empty team state — only if single user)

**Approach:**
- Today empty: "Nothing due today. 🌿" (subtle illustration optional, skip for v1 simplicity).
- Upcoming empty: "Clear skies ahead."
- Someday empty: "No captured thoughts yet. Add one above ↑"
- Logbook empty: "No completed tasks yet. Check something off to see it here."
- Copy calm, specific, bukan generik "No tasks".

**Test scenarios:**
- Test expectation: none — visual/content review
- System test: `today_view_test` dengan zero tasks → empty state copy correct

**Verification:**
- Empty states readable, inviting
- No "ugly" empty pages

---

### Phase 5 — Production Deployment

- [ ] U20. **Provision Biznet VPS**

**Goal:** Fresh Ubuntu 24 VPS di Biznet Gio dengan SSH lockdown, UFW, Docker, fail2ban.

**Requirements:** R18

**Dependencies:** U19 (app ready untuk deploy) — sequencing tidak strict, bisa paralel.

**Files:**
- Create: `docs/deploy.md` (VPS setup notes)
- Modify: `config/deploy.yml` (server IP, domain)

**Approach:**
- Provision Biznet Gio VPS (Ubuntu 24 LTS, minimum 2 vCPU / 2GB RAM).
- Follow `/dhh-vibecoding:vps-basics` skill: create deploy user, SSH key auth, UFW (allow 22/80/443), swap 2GB, Docker install, fail2ban.
- Domain: point A record ke VPS IP.

**Patterns to follow:** vps-basics skill

**Test scenarios:**
- Verification via SSH: `ssh deploy@host` works, `docker --version` works, `ufw status` clean.

**Verification:**
- VPS hardened per vps-basics checklist
- Domain resolves to VPS IP

---

- [ ] U21. **Kamal deploy config + first deploy**

**Goal:** Kamal 2 config dengan Solid Queue sidecar, SQLite volume, Kamal Proxy SSL.

**Requirements:** R18

**Dependencies:** U20

**Files:**
- Modify: `config/deploy.yml` (default generated oleh `rails new`)
- Create: `.kamal/secrets`
- Modify: `Dockerfile` (default generated — review)

**Approach:**
- Follow `/dhh-vibecoding:kamal-deployment` skill.
- Configure: servers (Biznet IP), image, registry (Docker Hub personal atau GitHub Container Registry), ssl: true, host: teamtodo.<domain>.
- Volume mount untuk SQLite file: `/rails/storage` → persistent volume di VPS.
- Solid Queue sidecar role untuk background jobs (invitation mailer).
- `.kamal/secrets`: Rails master key, registry password.
- First deploy: `kamal setup` lalu `kamal deploy`.

**Patterns to follow:** kamal-deployment skill, Rails 8 default Dockerfile

**Test scenarios:**
- Happy path: `kamal deploy` success, app accessible via HTTPS
- Edge case: redeploy after code change → zero-downtime
- Edge case: rollback via `kamal rollback` works
- Edge case: SQLite data persists across redeploy (volume mount verified)

**Verification:**
- `https://teamtodo.<domain>` returns 200 dengan login page
- Let's Encrypt SSL valid
- Deploy logs clean

---

- [ ] U22. **Production bootstrap + smoke test**

**Goal:** Admin pertama sign up di production, invite 1 member, verify end-to-end.

**Requirements:** R1, R2, R18

**Dependencies:** U21

**Files:**
- Create: `docs/operations.md` (admin runbook — bootstrap, manual reset, backup)

**Approach:**
- Visit `https://teamtodo.<domain>/registrations/new` → create admin user.
- Verify signup form closed setelah admin dibuat.
- Admin invite 1 member → copy URL → open di browser private/incognito → accept → verify login.
- Create sample task, mark done, verify Logbook.
- Backup script: cron job copy SQLite file ke remote storage (S3-compatible Biznet).
- Document manual password reset procedure di `docs/operations.md`:
  ```
  ssh deploy@host
  kamal app exec -i bin/rails console
  user = User.find_by(email_address: "...")
  user.update!(password: "new_temp_pass")
  ```

**Test scenarios:**
- Happy path: admin bootstrap di production, signup closed setelahnya
- Happy path: invite → copy URL → accept di browser lain → signed in as new member
- Happy path: task lifecycle end-to-end di production

**Verification:**
- Admin + 1 member real di production
- Invite copy-link flow jalan di HTTPS production
- Daily SQLite backup scheduled
- Manual password reset procedure tested di staging (atau docs jelas)

---

## System-Wide Impact

- **Interaction graph:**
  - Task callbacks → TaskActivity (activity recorder concern)
  - User destroy → Task/TaskActivity/Invitation nullify, Session destroy
  - Invitation.invite! → DB write only; URL rendered inline di response
  - RegistrationsController guarded by `User.count`
  - **Zero background jobs di auth layer** — Solid Queue aktif untuk infra future (recurring tasks, etc.) tapi tidak ada job di-enqueue di Phase 1-5.
- **Error propagation:**
  - Failed login → rate-limited (Rails 8 built-in, 10 attempts / 3 menit)
  - Database unavailable → Rails standard 500; SQLite jarang down tapi backup crucial
  - Clipboard API denied (browser restriction) → Stimulus fallback: select text untuk manual copy
- **State lifecycle risks:**
  - Hard-delete user dengan active tasks: nullify OK, tapi activity log orphan tetap valid (actor_id nullable by design)
  - Concurrent mark-done by two users: last write wins, tidak ada conflict resolution (acceptable untuk 10-user team)
  - Task soft-deleted tapi completed_at tetap ada: pertimbangkan clearing completed_at saat soft delete? **Decision**: biarkan, karena restore bisa return ke state sebelum delete
- **API surface parity:** No public API. Internal Turbo Stream responses only.
- **Integration coverage:**
  - `authentication_flow_test` — full auth cycle
  - `invitation_flow_test` — invite → accept → login
  - `task_lifecycle_test` — create → edit → complete → reopen → reassign → delete → restore, verifikasi activities terbentuk
  - `user_removal_test` — deactivate → reactivate → admin hard delete, verifikasi cascade
- **Unchanged invariants:**
  - Rails 8 auth generator internals (Session cookie signing, CSRF, HTTPOnly flags) tidak di-override
  - Tailwind default utility classes — no custom `@apply` overhead

---

## Risks & Dependencies

| Risk | Mitigation |
|------|------------|
| Invite link bocor (forward ke orang salah via WhatsApp) | Token one-shot (accept sekali → invalid), expiration 7 hari. Trust model: internal tool, same vibe seperti share sheet Notion/Figma. |
| Admin lupa password dan tidak ada reset flow | Document `bin/rails console` procedure di `docs/operations.md`. Admin selalu bisa SSH ke VPS, atau cadangan: second admin akun. |
| Last-admin lockout saat deactivate/delete | Guard di `UsersController#destroy` dan `#deactivate`, integration test |
| Race condition di admin bootstrap (2 user self-register bersamaan) | Risiko sangat rendah (traffic internal). Kalau concern: tambah unique constraint via Rails lock atau `with_advisory_lock`. Alternative: yaml-based admin (tidak dipilih per Alternative Approaches) |
| Clipboard API tidak jalan di HTTP dev | Fallback pakai `document.execCommand('copy')` atau "select this text manually" helper. Decide saat U5 test. |
| SQLite file corruption | Daily backup (U22), test restore procedure |
| Kamal first-deploy friction (SSL, DNS, Docker registry) | Follow skill checklist, staging deploy dulu kalau punya resource; Kamal has good error messages |
| Turbo Frame quirks di mobile Safari | Manual test di real device sebelum v1 ship |
| Activity log membengkak untuk task lama | Not a real risk di 10-user team; revisit kalau > 10k activities per task |
| Soft-delete task + restore edge cases (restore task yang assignee-nya sudah deactivated) | Handle di `restore!`: kalau assignee deactivated, set assignee_id ke current_user atau nil |

---

## Documentation / Operational Notes

- **PRD** (`docs/PRD.md`) — update section Schema untuk `email_address` (bukan `email`); update section 7 untuk catatan admin definition
- **docs/operations.md** (U22) — admin runbook: bootstrap, manual password reset via `bin/rails console`, backup, restore, rollback deploy
- **README.md** (new di U1) — one-pager: dev setup, main commands, deployment pointer
- **Fixtures** — keep minimal but representative: 1 admin, 2 members (1 deactivated), 3-4 tasks (mix of states), 1 pending invitation, activities untuk task samples

---

## Sources & References

- **Origin document:** [docs/PRD.md](../PRD.md)
- **Auth pattern:** dhh-vibecoding:auth-setup skill (`~/.claude/plugins/cache/dhh-vibecoding-marketplace/dhh-vibecoding/0.5.0/skills/auth-setup/SKILL.md`)
- **Rails conventions:** dhh-vibecoding:rails-conventions skill
- **Schema design:** dhh-vibecoding:schema-design-flow skill
- **Deployment:** dhh-vibecoding:vps-basics + kamal-deployment skills
- **Things 3 aesthetic reference:** https://culturedcode.com/things
- **Rails 8 security guide:** https://guides.rubyonrails.org/security.html
- **Kamal 2 docs:** https://kamal-deploy.org

---

## Progress Tracker

**Phase 1 — Foundation + Authentication**
- [ ] U1. Rails scaffold + Tailwind
- [ ] U2. Run authentication generator
- [ ] U3. Extend User model (name, role, deactivated_at)
- [ ] U4. Registrations controller (admin bootstrap)
- [ ] U5. Invitation model + mailer + acceptance flow
- [ ] U6. User deactivation + admin hard-delete
- [ ] U7. Application layout + navigation shell

**Phase 2 — Task Domain**
- [ ] U8. Task model + migration
- [ ] U9. Tasks REST controller + inline create
- [ ] U10. 4 views: Today / Upcoming / Someday / Logbook
- [ ] U11. Inline edit via Turbo Frame
- [ ] U12. Assignee selection + team filter polish

**Phase 3 — Audit Log**
- [ ] U13. TaskActivity model + migration
- [ ] U14. Activity recording via callbacks (concern)
- [ ] U15. Activity timeline UI

**Phase 4 — Polish Things 3 Aesthetic**
- [ ] U16. Typography + spacing + color tokens
- [ ] U17. Micro-animations (checkbox check, task removal)
- [ ] U18. Responsive mobile layout
- [ ] U19. Empty states + micro-copy

**Phase 5 — Production Deployment**
- [ ] U20. Provision Biznet VPS
- [ ] U21. Kamal deploy config + first deploy
- [ ] U22. Production bootstrap + smoke test
