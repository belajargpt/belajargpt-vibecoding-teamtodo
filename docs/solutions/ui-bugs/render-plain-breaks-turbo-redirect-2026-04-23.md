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

- **Suspected session cookie not set.** Verified the `Set-Cookie` header was present on the 303 response and that `Current.user` resolved on the following GET — ruled out.
- **Suspected form validation failure.** Checked the DB — the `User` record was persisted inside the `Invitation#accept!` transaction — ruled out.
- **Scanned Rails logs for exceptions.** Logs were entirely clean: 303 redirect, 200 on `/`, no errors. The logs gave no hint of a Turbo/content-type mismatch because from Rails' perspective nothing was wrong.
- **Integration tests didn't catch it.** (session history) Tests asserted redirect status + response body through Rack, not through a Turbo-aware client, so the silent failure only surfaced during manual browser QA after Phase 1 shipped.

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
    # Falls through to app/views/home/index.html.erb
  end
end
```

```erb
<%# app/views/home/index.html.erb %>
<div class="py-16 text-center">
  <h1 class="font-semibold text-3xl text-stone-900">Welcome, <%= Current.user.name %> 👋</h1>
  <p class="mt-3 text-stone-500">
    You're signed in as <strong><%= Current.user.role %></strong>.
  </p>
</div>
```

## Why This Works

Rails 8 ships with Turbo Drive enabled by default. When a form submit results in a 3xx redirect, Turbo follows the redirect with `fetch()` and expects the response to be an HTML document so it can diff and swap the `<body>` (and update `<head>`) of the current page.

When the redirect target returned `Content-Type: text/plain`, Turbo's response handler saw a non-HTML MIME type, bailed out of the visit, and left the page in its pre-submit state — no error, no navigation, no log line. From the user's perspective the form "did nothing"; from the server's perspective everything was 200 OK.

Switching to a default `.html.erb` template makes Rails respond with `Content-Type: text/html`, which Turbo can parse, snapshot, and swap. The visit completes normally.

## Prevention

**Rule:** Any controller action that can be the target of a Turbo form submit, redirect, or link click must respond with `text/html`. Non-HTML responses (`text/plain`, `application/json`) silently break Turbo navigation.

**Acceptable alternatives when you don't want a full template file:**

```ruby
# Good — default conventional template (preferred)
def index
  # falls through to app/views/home/index.html.erb
end

# Good — render inline HTML string
def index
  render html: "<h1>Welcome, #{Current.user.name}</h1>".html_safe
end

# Good — render inline ERB with the app layout
def index
  render inline: "<h1>Welcome, <%= Current.user.name %></h1>", layout: true
end
```

**Avoid for any page a browser will land on via Turbo:**

```ruby
# Bad — text/plain, Turbo silently drops the visit
render plain: "hello"

# Bad — application/json, same failure mode when reached via redirect
render json: { ok: true }
```

The `render json:` case is the same class of bug: if a form posts to a controller and you `redirect_to some_path`, and `some_path` responds with JSON, Turbo will refuse to swap it. JSON endpoints should only be reached by `fetch`/XHR, not by Turbo navigations.

**Opt-out escape hatch** (use sparingly, e.g. for file downloads or legacy pages): add `data: { turbo: false }` on the originating form/link, or set `Turbo.session.drive = false` for that page.

**Integration test to catch regressions:**

```ruby
# test/integration/turbo_redirect_targets_test.rb
require "test_helper"

class TurboRedirectTargetsTest < ActionDispatch::IntegrationTest
  test "root path responds with text/html (Turbo-compatible)" do
    sign_in_as users(:admin)
    get root_path
    assert_match %r{\Atext/html}, response.media_type,
      "Turbo redirect targets must respond with text/html, got #{response.media_type}"
  end
end
```

A broader guard, if you have many redirect targets, is a controller test helper that asserts `response.media_type == "text/html"` on every action reachable from a non-XHR form submit.

## Related Issues

- Memory note: `.claude/projects/<project>/memory/feedback_rails_placeholder_views.md` captures the same rule as a reusable feedback entry for future sessions.
- Turbo Drive reference: https://turbo.hotwired.dev/handbook/drive — see "Redirecting After a Form Submission"
- (session history) This placeholder was originally added during Phase 1 auth scaffolding to satisfy a test suite requiring `root_url` to exist. The bug only surfaced during manual browser QA after Phase 1 completed — integration tests passed because they asserted Rack-level responses, not Turbo's handling.
