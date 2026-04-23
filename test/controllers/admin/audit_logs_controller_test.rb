require "test_helper"

class Admin::AuditLogsControllerTest < ActionDispatch::IntegrationTest
  test "admin can view audit log" do
    sign_in_as users(:admin)

    get admin_audit_logs_path
    assert_response :success
    assert_select "h1", text: /Audit log/i
  end

  test "member cannot view audit log" do
    sign_in_as users(:member)

    get admin_audit_logs_path
    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
  end

  test "filter by actor" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { actor_id: users(:member).id }
    assert_response :success
    assert_match(/#{users(:member).name}/, response.body)
    assert_no_match(/#{users(:admin).name} edited/, response.body)
  end

  test "filter by action" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { action_name: "completed" }
    assert_response :success
    body = response.body
    assert_match(/completed/, body)
    assert_no_match(/> edited </, body)
  end

  test "filter by date range" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { from: Date.current.to_s, to: Date.current.to_s }
    assert_response :success
  end

  test "invalid date silently ignored" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { from: "not-a-date" }
    assert_response :success
  end

  test "invalid action silently ignored" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { action_name: "not-a-real-action" }
    assert_response :success
  end

  test "activity for soft-deleted task renders without crash" do
    task = tasks(:due_today)
    Current.session = users(:admin).sessions.create!
    task.soft_delete!

    sign_in_as users(:admin)
    get admin_audit_logs_path
    assert_response :success
    assert_match(/deleted/, response.body)
  end

  test "activity with nullified actor renders without crash" do
    TaskActivity.create!(task: tasks(:due_today), actor: nil, action: "edited")

    sign_in_as users(:admin)
    get admin_audit_logs_path
    assert_response :success
    assert_match(/deactivated user/, response.body)
  end

  test "empty state when no activities match filter" do
    sign_in_as users(:admin)

    get admin_audit_logs_path, params: { from: "1900-01-01", to: "1900-01-02" }
    assert_response :success
    assert_match(/No activity matches your filters/, response.body)
  end
end
