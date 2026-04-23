class HomeController < ApplicationController
  def index
    render plain: "TeamTodo — signed in as #{Current.user.email_address} (placeholder, replaced in U10)"
  end
end
