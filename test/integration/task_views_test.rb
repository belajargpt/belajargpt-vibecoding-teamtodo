require "test_helper"

class TaskViewsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:admin)
  end

  test "today view shows overdue and due-today tasks assigned to current user by default" do
    get today_path
    assert_response :success
    assert_select "h1", "Today"
    assert_select "body", text: /Review onboarding copy/
  end

  test "today view with filter=everyone shows all overdue/today tasks" do
    get today_path, params: { filter: "everyone" }
    assert_response :success
    assert_select "body", text: /Ship landing page fixes/  # assigned to member
  end

  test "today view default filter (me) excludes tasks assigned to others" do
    get today_path
    assert_response :success
    assert_no_match(/Ship landing page fixes/, response.body)
  end

  test "upcoming view groups tasks by due date" do
    get upcoming_path, params: { filter: "everyone" }
    assert_response :success
    assert_select "h1", "Upcoming"
    assert_select "body", text: /Plan Q3 roadmap/
  end

  test "someday view shows tasks without due_on" do
    get someday_path, params: { filter: "everyone" }
    assert_response :success
    assert_select "h1", "Someday"
    assert_select "body", text: /Investigate search engine/
  end

  test "logbook view shows completed tasks grouped by date" do
    get logbook_path, params: { filter: "everyone" }
    assert_response :success
    assert_select "h1", "Logbook"
    assert_select "body", text: /Write weekly update/
    assert_select "body", text: /Schema review/
  end

  test "logbook shows Today and Yesterday labels" do
    get logbook_path, params: { filter: "everyone" }
    assert_response :success
    assert_match(/Today/,     response.body)
    assert_match(/Yesterday/, response.body)
  end

  test "root redirects to today show (as authenticated user)" do
    get root_path
    assert_response :success
    assert_select "h1", "Today"
  end

  test "filter toggle links preserve filter across views" do
    get today_path, params: { filter: "everyone" }
    assert_response :success
    assert_match(/filter=me/,       response.body)
    assert_match(/filter=everyone/, response.body)
  end

  test "assignee dropdown excludes deactivated users" do
    task = tasks(:due_today)

    get edit_task_path(task)
    assert_response :success
    assert_match users(:admin).name,  response.body
    assert_match users(:member).name, response.body
    assert_no_match users(:deactivated).name, response.body
  end

  test "task with deactivated assignee still displays (edge case)" do
    task = Task.create!(title: "Zombie task", creator: users(:admin), assignee: users(:deactivated), due_on: Date.current)

    get today_path, params: { filter: "everyone" }
    assert_response :success
    assert_match "Zombie task", response.body
  end

  test "inline edit returns form inside task's turbo frame" do
    task = tasks(:due_today)

    get edit_task_path(task), headers: { "Turbo-Frame" => dom_id(task) }
    assert_response :success
    assert_match dom_id(task), response.body
    assert_select "form"
  end

  test "inline update via turbo_stream replaces task frame" do
    task = tasks(:due_today)

    patch task_path(task),
      params: { task: { title: "Edited title" } },
      headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match "Edited title", response.body
  end

  test "quick-add appears on today/upcoming/someday but not logbook" do
    get today_path
    assert_match(/Add a task/, response.body)

    get logbook_path
    assert_no_match(/Add a task/, response.body)
  end
end
