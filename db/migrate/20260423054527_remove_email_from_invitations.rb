class RemoveEmailFromInvitations < ActiveRecord::Migration[8.1]
  def change
    remove_index  :invitations, :email
    remove_column :invitations, :email, :string, null: false, limit: 255
  end
end
