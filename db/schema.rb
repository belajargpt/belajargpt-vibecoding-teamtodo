# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_23_060542) do
  create_table "invitations", force: :cascade do |t|
    t.datetime "accepted_at"
    t.integer "accepted_by_id"
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.integer "invited_by_id"
    t.string "token", limit: 36, null: false
    t.datetime "updated_at", null: false
    t.index ["accepted_by_id"], name: "index_invitations_on_accepted_by_id"
    t.index ["expires_at"], name: "index_invitations_on_expires_at"
    t.index ["invited_by_id"], name: "index_invitations_on_invited_by_id"
    t.index ["token"], name: "index_invitations_on_token", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "task_activities", force: :cascade do |t|
    t.string "action", limit: 30, null: false
    t.integer "actor_id"
    t.json "changeset"
    t.datetime "created_at", null: false
    t.integer "task_id", null: false
    t.index ["actor_id"], name: "index_task_activities_on_actor_id"
    t.index ["task_id", "created_at"], name: "index_task_activities_on_task_id_and_created_at"
    t.index ["task_id"], name: "index_task_activities_on_task_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.integer "assignee_id"
    t.datetime "completed_at"
    t.integer "completed_by_id"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.datetime "deleted_at"
    t.date "due_on"
    t.text "notes"
    t.string "title", limit: 255, null: false
    t.datetime "updated_at", null: false
    t.index ["assignee_id"], name: "index_tasks_on_assignee_id"
    t.index ["completed_by_id"], name: "index_tasks_on_completed_by_id"
    t.index ["creator_id"], name: "index_tasks_on_creator_id"
    t.index ["deleted_at", "completed_at", "due_on"], name: "index_tasks_on_deleted_at_and_completed_at_and_due_on"
    t.index ["due_on"], name: "index_tasks_on_due_on"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "deactivated_at"
    t.string "email_address", null: false
    t.string "name", limit: 100, default: "", null: false
    t.string "password_digest", null: false
    t.string "role", limit: 10, default: "member", null: false
    t.datetime "updated_at", null: false
    t.index ["deactivated_at"], name: "index_users_on_deactivated_at"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "invitations", "users", column: "accepted_by_id"
  add_foreign_key "invitations", "users", column: "invited_by_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "task_activities", "tasks"
  add_foreign_key "task_activities", "users", column: "actor_id"
  add_foreign_key "tasks", "users", column: "assignee_id"
  add_foreign_key "tasks", "users", column: "completed_by_id"
  add_foreign_key "tasks", "users", column: "creator_id"
end
