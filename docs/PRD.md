---
date: 2026-04-23
project: teamtodo
status: draft-v1
---

# TeamTodo — PRD

Internal task tool untuk tim startup kecil. Rails + Tailwind. Radical simplicity, Things 3 aesthetic.

---

## 1. Problem

Tim startup 3-10 orang punya kerjaan yang mengalir terus — tugas kecil lintas fungsi (dev, marketing, ops, design). Tools yang ada (Asana, ClickUp, Notion, Trello, Linear) terlalu kompleks: butuh setup project, custom fields, labels, priorities, workflows. Untuk tim sekecil ini, kompleksitas itu jadi beban, bukan bantuan. Orang berhenti pakai, task pindah ke Slack/WhatsApp, visibility hilang.

Yang dibutuhkan: satu tempat buat lihat "siapa ngerjain apa hari ini" tanpa harus ngisi form panjang. Ringan kayak Things 3, tapi shared.

---

## 2. Solusi singkat

Aplikasi todolist web yang dibuat khusus untuk satu tim kecil — satu shared workspace, task cuma punya judul + assignee + tanggal, diorganisir by date saja (Today / Upcoming / Someday / Logbook).

---

## 3. Target user

**Tim kerja internal di startup/kantor kecil (3-10 orang).** Kerjaan lintas fungsi (engineering, marketing, ops, design). Kenal tools digital, tapi capek dengan overhead Asana/ClickUp. Ingin sesuatu yang dibuka tiap hari untuk cek "tugas gue hari ini apa" dan "tim ngerjain apa".

Bukan untuk: perusahaan besar, tim client-facing yang butuh reporting, atau user individu yang cari personal todo (pakai Things 3 aja).

---

## 4. User journey

1. **Onboarding** — founder self-register di instance fresh (otomatis jadi admin). Invite anggota = klik "Invite" → isi email → copy URL yang muncul → paste manual ke Slack/WA. Anggota buka link, isi nama + password, masuk ke shared workspace.
2. **Capture** — dari halaman mana pun, user ketik judul task baru, pilih assignee (default: diri sendiri), set tanggal (opsional). Task masuk ke Today (kalau ada tanggal hari ini), Upcoming, atau Someday (no date).
3. **Daily use** — buka app → landing di **Today** view — lihat task yang assigned ke kamu hari ini + overdue. Selesaikan task dengan klik checkbox.
4. **Team visibility** — toggle "Assigned to me ↔ Everyone" di setiap view buat lihat tugas tim.
5. **Review** — buka **Logbook** buat lihat apa yang tim selesaikan minggu ini (grouped by date).

---

## 5. Must-have features (v1)

- **Auth sederhana** — email + password, invite anggota via **copy-link manual** (admin generate URL, paste ke Slack/WA; tidak ada email sama sekali di v1)
- **Shared workspace tunggal** — semua user dalam satu workspace, tidak ada konsep multi-workspace
- **Task fields minimal** — judul (wajib), notes/deskripsi (opsional, multi-line), assignee (wajib, default: diri sendiri), due date (opsional), status (pending/done)
- **4 views** — Today, Upcoming, Someday, Logbook
- **Filter "Assigned to me" vs "Everyone"** di Today, Upcoming, Someday
- **Quick-add task** — input box di atas setiap view, tekan Enter buat create
- **Mark done / undone** — checkbox di setiap task, `completed_at` tersimpan untuk Logbook
- **Edit task inline** — klik task buat expand, edit judul/notes/assignee/date tanpa pindah halaman
- **Logbook grouping by date** — task selesai digrup per hari (Today, Yesterday, tanggal lebih lama)
- **Responsive design** — dipakai di desktop (primary) dan mobile (secondary), Tailwind utility-first
- **Aesthetic Things 3** — whitespace generous, typography calm, animasi halus saat mark done, warna minimal (2-3 accent maksimum)

---

## 6. Nice-to-have (v2)

- Keyboard shortcuts (cmd+N quick add, cmd+K command palette, J/K navigation)
- Email notifications (digest harian "tugas kamu hari ini", notif saat di-assign)
- Recurring tasks (daily/weekly/monthly)
- Team member page dengan workload indicator (jumlah task aktif per orang)
- Dark mode
- Task search
- Bulk actions (select multiple → reassign / delete / reschedule)
- Slack integration (post task baru ke channel)
- iOS/Android native app

---

## 7. Out-of-scope (v1) — bukan sekadar ditunda, ini DI LUAR identitas produk

Fitur di bawah ini sengaja ditolak. Kalau dibutuhkan serius, pilih tools lain (Asana/Linear/Notion).

- **Projects / lists / boards** — tidak ada grouping structural, hanya by date
- **Tags / labels / priorities** — task cuma punya date, itu satu-satunya sumbu organisasi
- **Subtasks / nested task** — kalau butuh breakdown, bikin beberapa task flat
- **Comments / diskusi per task** — diskusi terjadi di Slack/meeting, bukan di tool ini
- **Custom fields** — field task fixed, tidak bisa ditambah
- **Multi-workspace / multi-tenant** — satu instance = satu tim
- **Reporting / analytics / charts** — tidak ada dashboard, burndown, velocity
- **Client-facing views / public sharing** — internal only
- **Email / mailer apapun** — v1 zero-SMTP. Invite via copy-link manual. Password reset via `bin/rails console`. Tidak ada `ActionMailer`, tidak ada `PasswordsMailer`/`InvitationsMailer`. Email notifications masuk v2.
- **Integrations eksternal** — tidak ada Zapier, API publik, webhook di v1
- **Time tracking / estimates** — bukan untuk billable hours
- **Role/permission granular** — **satu-satunya distinction**: user pertama yang self-register jadi `admin`. Admin cuma punya SATU kemampuan ekstra: **hard-delete user** (purge row dari DB). Semua kemampuan lain (invite, edit task manapun, soft-deactivate user) terbuka untuk semua member. Bukan RBAC — cuma satu flag.
- **File attachments** — kalau butuh attach, pakai link ke Drive/Notion di notes

---

## §7.1 Admin capability addendum (2026-04-23)

PRD §7 aslinya lock admin ke satu extra capability (hard-delete user). Setelah plan `docs/plans/2026-04-23-002-feat-admin-panel-plan.md` + follow-up delete-gate tweak, admin punya 6 extra capability. **Ini tidak bikin RBAC baru** — `users.role` tetap satu kolom dengan dua nilai (`admin | member`). Yang berubah: daftar action yang di-gate oleh `admin?`.

**Admin-only capabilities (setelah plan ini):**

1. **Hard-delete user** — purge row dari DB (existing, tidak berubah).
2. **Invite management** — generate invite link + revoke. Sebelumnya terbuka untuk semua member.
3. **Deactivate user lain** — soft-deactivate anggota tim lain. **Self-deactivate tetap terbuka untuk semua member** (member bisa leave team sendiri tanpa minta admin).
4. **Reactivate user** — kembalikan `deactivated_at` ke nil.
5. **Soft-delete task** — menghapus task (set `deleted_at`). Sebelumnya terbuka untuk semua member, sekarang admin-only. Rasional: delete di Logbook / Today bikin riwayat tim hilang dari view normal; keputusan hapus = tanggung jawab admin. Member yang butuh undo = minta admin restore.
6. **Restore soft-deleted task** — undo `deleted_at`.
7. **View audit log** — akses UI untuk `task_activities` (new page `/admin/audit_logs`).

**Tidak berubah:**

- Semua member tetap bisa: create task, edit task manapun (title, notes, assignee, due_on), complete/reopen task, self-deactivate.
- Tidak ada promote/demote admin via UI — transfer admin flag via `bin/rails console` saja.
- First-user-self-register-as-admin bootstrap tetap berlaku (`RegistrationsController`).

**Rationale:** governance kepemilikan tim (siapa join / leave / di-remove) dan life-cycle task (hapus + undo) + observability (audit log) lebih tepat di-gate ke admin supaya member tidak sengaja mengganggu org state. PRD §7 asli dibuat sebelum ada observability layer (audit log UI, deleted tasks view) — penambahan observability itu sendiri secara alami admin-oriented, jadi di-gate ke admin tidak violate filosofi radical simplicity. Note: PRD §7 asli menyebut "edit task manapun terbuka untuk semua member" — itu tetap berlaku (edit title/notes/assignee/date), tapi **delete dikeluarkan dari semantic "edit"** dan jadi admin-only karena implikasinya berbeda (hilangin task dari view tim, bukan sekadar ubah konten).

---

## 8. Success criteria

**Adopsi internal (tim sendiri yang pakai):**
- 100% anggota tim aktif (daily login) dalam 2 minggu pertama setelah deploy
- Rata-rata ≥3 task baru per orang per minggu selama 4 minggu pertama
- Pada akhir minggu 4, tim tidak kembali ke tool sebelumnya (Trello/Asana/Notion) untuk task tracking

**Kualitas produk:**
- Time to create task < 5 detik (dari klik input → task muncul di list)
- First paint < 1 detik di koneksi broadband
- Zero bugs yang bikin task hilang (data loss = blocker ship)
- Mobile Lighthouse score > 85

**Scope discipline:**
- PRD v1 dihabiskan tanpa nambah fitur dari section 6 (nice-to-have). Kalau ada yang creep, dokumen ini diupdate dulu sebelum implementasi.

---

## 9. Mockup / flow sketch

**Navigation (sidebar kiri, sticky):**

```
┌─────────────────┐
│  TeamTodo       │
│                 │
│  ● Today     12 │
│  ○ Upcoming   5 │
│  ○ Someday    8 │
│  ─────────────  │
│  ○ Logbook      │
│                 │
│  Team (3/7)     │
│  ● William      │
│  ○ Rina         │
│  ○ Andi         │
│                 │
│  + Invite       │
└─────────────────┘
```

**Today view (main panel):**

```
┌─────────────────────────────────────────────────┐
│  Today                     [Me] [Everyone]      │
│                                                 │
│  + Add a task...                                │
│                                                 │
│  Overdue                                        │
│  ☐ Review onboarding copy       @William  Apr 21│
│                                                 │
│  Wednesday, Apr 23                              │
│  ☐ Deploy v1.2 to staging        @Rina          │
│  ☐ Follow up with customer X     @William       │
│  ☑ Write weekly update           @Andi          │
│                                                 │
└─────────────────────────────────────────────────┘
```

**Task expanded (inline edit, klik task):**

```
┌─────────────────────────────────────────────────┐
│  ☐ Deploy v1.2 to staging                       │
│     ├─ Notes: checklist sebelum deploy,         │
│     │          jangan lupa run migration        │
│     ├─ Assignee: @Rina                          │
│     ├─ Due: Apr 23, 2026                        │
│     └─ [Delete]        [Done ✓]                 │
└─────────────────────────────────────────────────┘
```

**Logbook view:**

```
┌─────────────────────────────────────────────────┐
│  Logbook                   [Me] [Everyone]      │
│                                                 │
│  Today                                          │
│  ☑ Write weekly update          @Andi    09:42  │
│                                                 │
│  Yesterday — Apr 22                             │
│  ☑ Ship landing page fixes      @William        │
│  ☑ Schema review                @Rina           │
│                                                 │
│  Monday, Apr 21                                 │
│  ☑ Kickoff meeting notes        @Andi           │
└─────────────────────────────────────────────────┘
```

**End-to-end flow:**

```
Invite link → Sign up → Today view
                          ↓
                    + Add task
                          ↓
                    Task muncul di Today
                          ↓
                    Checkbox klik
                          ↓
                    Pindah ke Logbook (hari ini)
```

---

## Key decisions (final, locked untuk v1)

**Product**
- **Brand**: `TeamTodo` — final untuk v1. Domain & copy UI pakai nama ini.
- **Team size cap**: maksimum **10 anggota** per instance. Di atas itu = di luar identitas produk (pakai Asana/Linear). UI tidak perlu pagination di team list; satu halaman flat cukup. Query Today view tidak butuh partitioning di level ini.

**Tech stack & style**
- **Rails 8 + Tailwind**, vanilla Rails **DHH/37signals style** (sesuai `/dhh-vibecoding:rails-conventions`):
  - Rails 8 built-in **authentication generator** — tidak pakai Devise
  - **Minitest + fixtures** — tidak pakai RSpec/FactoryBot
  - **Solid Queue / Solid Cache / Solid Cable** — tidak pakai Redis/Sidekiq
  - **Partials** untuk komponen view — tidak pakai ViewComponent
  - **Turbo + Stimulus** untuk interaktivitas — tidak ada SPA / React / GraphQL
  - **REST purity**: resource-based routes, custom actions = reconsider as new resource
  - **Fat models, skinny controllers**
  - **Concerns** untuk shared behavior — bukan service object
  - **Build before gem**: tahan dulu sebelum reach gem baru

**Deployment**
- **VPS Biznet Gio** (Indonesia), deploy via **Kamal 2**
- Zero-downtime deploy, Let's Encrypt SSL otomatis via Kamal Proxy
- Database: **SQLite** — default Rails 8, file tunggal, cukup untuk 10 users, zero ops. Backup = copy file.

---

## Schema (locked — belum di-generate karena Rails belum diinstall)

5 tabel: `users`, `sessions`, `tasks`, `task_activities`, `invitations`. Tidak ada `Workspace`/`Account`/`Project`/`List`/`Tag` — seluruh database = satu shared workspace.

### `users`

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | bigint PK | — | — | |
| `email_address` | string(255) | NOT NULL | — | unique (Rails 8 auth generator default) |
| `password_digest` | string | NOT NULL | — | Rails `has_secure_password` |
| `name` | string(100) | NOT NULL | — | |
| `role` | string | NOT NULL | `"member"` | values: `admin` \| `member` |
| `deactivated_at` | datetime | nullable | — | soft deactivate (hybrid removal) |
| `created_at`, `updated_at` | datetime | NOT NULL | — | |

**Indexes:** `email` unique, `deactivated_at`.

**Associations:**
- `has_many :created_tasks,  class_name: "Task", foreign_key: :creator_id,  dependent: :nullify`
- `has_many :assigned_tasks, class_name: "Task", foreign_key: :assignee_id, dependent: :nullify`
- `has_many :invitations_sent, class_name: "Invitation", foreign_key: :invited_by_id, dependent: :nullify`
- `has_many :sessions, dependent: :destroy`
- `has_many :task_activities, foreign_key: :actor_id, dependent: :nullify`

**Rules (app-level, bukan DB):**
- User pertama yang self-register → `role: "admin"` otomatis. Signup form public ditutup setelah ada ≥1 user (invite-only).
- "Deactivate" = soft (set `deactivated_at`). "Remove" = hard delete (admin only).
- Hard delete cascade: sessions destroy, tasks/activities/invitations nullify.

### `sessions` (Rails 8 auth generator)

| Kolom | Tipe | Null | Catatan |
|---|---|---|---|
| `id` | bigint PK | — | |
| `user_id` | references users | NOT NULL | cascade destroy |
| `user_agent` | string | nullable | |
| `ip_address` | string(45) | nullable | IPv6 safe |
| `created_at`, `updated_at` | datetime | NOT NULL | |

### `tasks`

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | bigint PK | — | — | |
| `creator_id` | references users | nullable | — | `to_table: :users` |
| `assignee_id` | references users | nullable | — | `to_table: :users` |
| `completed_by_id` | references users | nullable | — | `to_table: :users` |
| `title` | string(255) | NOT NULL | — | |
| `notes` | text | nullable | — | |
| `due_on` | **date** | nullable | — | full-day, bukan datetime |
| `completed_at` | datetime | nullable | — | timestamp > boolean (DHH pattern) |
| `deleted_at` | datetime | nullable | — | soft delete (jaga audit trail) |
| `created_at`, `updated_at` | datetime | NOT NULL | — | |

**Indexes:** `assignee_id`, `creator_id`, `due_on`, composite `[deleted_at, completed_at, due_on]`.

**Associations:**
- `belongs_to :creator,      class_name: "User", optional: true`
- `belongs_to :assignee,     class_name: "User", optional: true`
- `belongs_to :completed_by, class_name: "User", optional: true`
- `has_many   :activities,   class_name: "TaskActivity", dependent: :destroy`

**Scopes:**
- `default_scope { where(deleted_at: nil) }`
- `scope :open,      -> { where(completed_at: nil) }`
- `scope :completed, -> { where.not(completed_at: nil) }`
- `scope :today,     -> { where("due_on <= ?", Date.current) }`

### `task_activities` (append-only audit log)

| Kolom | Tipe | Null | Catatan |
|---|---|---|---|
| `id` | bigint PK | — | |
| `task_id` | references tasks | NOT NULL | cascade destroy |
| `actor_id` | references users | nullable | `to_table: :users`, nullify saat user hard-deleted |
| `action` | string(30) | NOT NULL | `created`\|`edited`\|`completed`\|`reopened`\|`reassigned`\|`deleted`\|`restored` |
| `changes` | **json** | nullable | untuk `edited`: `{title: ["old","new"], notes: [...]}`  |
| `created_at` | datetime | NOT NULL | **no `updated_at`** — immutable |

**Indexes:** composite `[task_id, created_at]`, `actor_id`.

**Associations:**
- `belongs_to :task`
- `belongs_to :actor, class_name: "User", optional: true`

### `invitations`

| Kolom | Tipe | Null | Catatan |
|---|---|---|---|
| `id` | bigint PK | — | |
| `email` | string(255) | NOT NULL | invitation target (bukan `email_address`; invitation standalone) |
| `token` | string(36) | NOT NULL | unique, `SecureRandom.uuid` |
| `invited_by_id` | references users | nullable | `to_table: :users` |
| `accepted_by_id` | references users | nullable | `to_table: :users` |
| `expires_at` | datetime | NOT NULL | default `created_at + 7 hari` |
| `accepted_at` | datetime | nullable | |
| `created_at`, `updated_at` | datetime | NOT NULL | |

**Indexes:** `token` unique, `email`, `expires_at`.

**Associations:**
- `belongs_to :invited_by,  class_name: "User", optional: true`
- `belongs_to :accepted_by, class_name: "User", optional: true`

**Rules (app-level):**
- Re-invite email yang sama → expire semua pending invites untuk email itu (`expires_at = Time.current`), lalu create new.
- Accept invite → create User baru dengan `role: "member"`, set `accepted_at` + `accepted_by_id`.
- `Pending = accepted_at IS NULL AND expires_at > NOW`

### Migration order (saat Rails sudah terinstall)

```
1. bin/rails generate authentication              # creates users, sessions
2. Edit users migration: tambah role, deactivated_at, name field
3. bin/rails generate model Task ...              # sesuai spec di atas
4. bin/rails generate model TaskActivity ...
5. bin/rails generate model Invitation ...
6. bin/rails db:migrate
7. bin/rails db:rollback && bin/rails db:migrate  # sanity check reversibility
```

---

## Next steps

1. ✅ ~~Resolve brand/deployment/team size~~ — done.
2. ✅ ~~Schema design (5 tabel)~~ — done, locked di section "Schema" di atas.
3. `git init` + initial commit PRD ini sebagai source of truth.
4. **`rails new teamtodo --css=tailwind`** — install Rails 8 + Tailwind. Default SQLite.
5. Eksekusi migration order (lihat section Schema). Run sanity check `db:rollback && db:migrate`.
6. Jalankan **`/dhh-vibecoding:auth-setup`** — setup Rails 8 auth + invite flow + bootstrap admin.
7. Jalankan **`/ce-plan`** untuk breakdown implementasi feature (Today/Upcoming/Someday/Logbook views + inline edit + activity log UI).
8. Nanti saat mau deploy: **`/dhh-vibecoding:vps-basics`** untuk provisioning Biznet VPS, lalu **`/dhh-vibecoding:kamal-deployment`** untuk Kamal deploy.
