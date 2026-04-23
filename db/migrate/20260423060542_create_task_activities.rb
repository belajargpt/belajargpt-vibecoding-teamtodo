class CreateTaskActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :task_activities do |t|
      t.references :task,   null: false, foreign_key: true
      t.references :actor,                foreign_key: { to_table: :users }
      t.string     :action, null: false, limit: 30
      t.json       :changeset

      t.datetime :created_at, null: false
    end

    add_index :task_activities, [ :task_id, :created_at ]
  end
end
