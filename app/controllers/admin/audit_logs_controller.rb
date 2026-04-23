class Admin::AuditLogsController < Admin::BaseController
  MAX_RESULTS = 200

  def index
    @actors  = User.order(:name)
    @actions = TaskActivity::ACTIONS

    scope = TaskActivity.newest_first.includes(:task, :actor).limit(MAX_RESULTS)
    scope = scope.where(actor_id: params[:actor_id])   if params[:actor_id].present?
    scope = scope.where(action: params[:action_name])  if params[:action_name].present? && @actions.include?(params[:action_name])
    scope = scope.where(created_at: date_range)        if date_range

    @activities = scope.to_a
  end

  private
    def date_range
      from = parse_date(params[:from])
      to   = parse_date(params[:to])
      return nil unless from || to

      Range.new(from&.beginning_of_day, to&.end_of_day)
    end

    def parse_date(value)
      return nil if value.blank?
      Date.parse(value)
    rescue ArgumentError
      nil
    end
end
