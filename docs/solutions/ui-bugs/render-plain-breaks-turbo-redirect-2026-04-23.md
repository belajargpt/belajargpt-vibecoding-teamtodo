---
title: Turbo Drive silently drops text/plain responses after form submit
date: 2026-04-23
category: docs/solutions/ui-bugs/
module: turbo_redirect_handling
problem_type: ui_bug
component: hotwire_turbo
symptoms:
  - "Form submit appears to hang; no navigation, no error, no flash"
  - "Server log shows 303 See Other then 200 OK on the redirect target"
  - "Backend transaction persisted (user saved, session cookie set)"
  - "Manually reloading the page shows the user is actually signed in"
  - "DevTools Network tab shows redirect target response with Content-Type: text/plain"
root_cause: wrong_api
resolution_type: code_fix
severity: medium
related_components:
  - rails_controller
  - rails_view
rails_version: 8.1.3
tags:
  - rails-8
  - turbo-drive
  - hotwire
  - render-plain
  - redirect
  - placeholder-view
  - form-submission
  - silent-failure
---

# Turbo Drive silently drops text/plain responses after form submit

## Problem

A Rails 8 form submit appeared to "hang" — no visible redirect, no error, no flash — even though the backend transaction committed and the response was 200 OK. The redirect target controller used `render plain: "..."` as a placeholder, producing a `text/plain` response body that Turbo Drive cannot swap into an HTML document, so it silently refused to navigate.

## Symptoms

- User submits an invitation-acceptance form in incognito; page appears frozen.
- No client-side error, no flash, no visible redirect — "nothing happened."
- Server logs show the happy path: `PATCH /invitations/:token` → `303 See Other`, followed by `GET /` → `200 OK`.
- Database shows the `User` row was persisted inside the transaction.
- DevTools Network tab shows the GET `/` response with `Content-Type: text/plain; charset=utf-8`.

## What Didn't Work

- Verified `Set-Cookie` header was present on the 303 — session was valid.
- Checked DB — the `User` was persisted inside the `Invitation#accept!` transaction.
- Scanned Rails logs — entirely clean (303 → 200), no exceptions, no hint of the mismatch.
- (session history) Integration tests passed because they assert Rack-level responses; the silent failure only surfaced during manual browser QA.

## Solution

Replace the `render plain:` placeholder with a real HTML view. The controller falls through to the default template, and a proper `.html.erb` view is added.

**Before (broken):**

```ruby
# app/controllers/home_controller.rb
class HomeController < ApplicationController
  def index
    render plain: "TeamTodo — signed in as #{Current.user.email_address} (placeholder)"
  end
end
```

**After (working):**

```ruby
# app/controllers/home_controller.rb
class HomeController < ApplicationController
  def index
    # Empty; Rails renders app/views/home/index.html.erb by convention
  end
end
```

```erb
<%# app/views/home/index.html.erb %>
<h1>Welcome, <%= Current.user.name %></h1>
```

## Why This Works

Rails 8 ships with Turbo Drive enabled. When a form submit results in a 3xx redirect, Turbo follows it with `fetch()` and expects an HTML document so it can diff and swap the page `<body>`. When it saw `Content-Type: text/plain`, it bailed out of the visit — no error, no navigation, no log line. From the user's perspective the form "did nothing"; from the server's perspective everything was 200 OK.

Switching to a default `.html.erb` template makes Rails respond with `Content-Type: text/html`, which Turbo parses and swaps normally.

## Prevention

**Rule:** Any controller action reachable as a Turbo navigation target (form submit destination, redirect target, link click) must respond with `text/html`. `render plain:` and `render json:` silently break the navigation.

For placeholders, leave the action empty and provide a minimal `.erb` file — it's the simplest Rails-idiomatic path and avoids the XSS foot-gun of hand-rolling `render html: "...".html_safe`.

**Integration test to catch regressions:**

```ruby
# test/integration/turbo_redirect_targets_test.rb
require "test_helper"

class TurboRedirectTargetsTest < ActionDispatch::IntegrationTest
  test "root path responds with text/html for Turbo navigations" do
    sign_in_as users(:admin)
    get root_path
    assert_equal "text/html", response.media_type
  end
end
```

Extend the test with other redirect targets (post-signup, post-accept, post-delete destinations) as the app grows — the single `root_path` assertion only guards that one action.

## Related Issues

- Memory note: `.claude/projects/<project>/memory/feedback_rails_placeholder_views.md` captures the same rule for future sessions.
- Turbo Drive reference: https://turbo.hotwired.dev/handbook/drive — "Redirecting After a Form Submission"
