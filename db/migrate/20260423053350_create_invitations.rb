class CreateInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :invitations do |t|
      t.string     :email,      null: false, limit: 255
      t.string     :token,      null: false, limit: 36
      t.references :invited_by, foreign_key: { to_table: :users }
      t.references :accepted_by, foreign_key: { to_table: :users }
      t.datetime   :expires_at, null: false
      t.datetime   :accepted_at

      t.timestamps
    end

    add_index :invitations, :token, unique: true
    add_index :invitations, :email
    add_index :invitations, :expires_at
  end
end
