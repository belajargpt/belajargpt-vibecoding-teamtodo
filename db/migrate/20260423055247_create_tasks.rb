class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.references :creator,      foreign_key: { to_table: :users }
      t.references :assignee,     foreign_key: { to_table: :users }
      t.references :completed_by, foreign_key: { to_table: :users }
      t.string     :title,        null: false, limit: 255
      t.text       :notes
      t.date       :due_on
      t.datetime   :completed_at
      t.datetime   :deleted_at

      t.timestamps
    end

    add_index :tasks, :due_on
    add_index :tasks, [ :deleted_at, :completed_at, :due_on ]
  end
end
