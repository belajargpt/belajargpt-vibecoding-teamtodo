class Admin::InvitationsController < Admin::BaseController
  def index
    @pending    = Invitation.pending.order(created_at: :desc)
    @history    = Invitation.where.not(id: @pending).order(created_at: :desc).limit(50)
    @new_invite = flash[:invitation_token]&.then { |t| Invitation.find_by(token: t) }
  end

  def create
    invitation = Invitation.invite!(invited_by: Current.user)
    redirect_to admin_invitations_path, flash: { invitation_token: invitation.token }
  end

  def destroy
    invitation = Invitation.find_by(token: params[:token])
    invitation&.update(expires_at: Time.current)
    redirect_to admin_invitations_path, notice: "Invite link revoked."
  end
end
