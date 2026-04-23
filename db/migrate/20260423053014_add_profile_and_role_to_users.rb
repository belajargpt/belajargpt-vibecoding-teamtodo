class AddProfileAndRoleToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name,           :string,   null: false, limit: 100, default: ""
    add_column :users, :role,           :string,   null: false, limit: 10,  default: "member"
    add_column :users, :deactivated_at, :datetime

    add_index :users, :deactivated_at
  end
end
