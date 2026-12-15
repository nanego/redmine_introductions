require "spec_helper"

describe ProjectsController, type: :controller do
  fixtures :introductions, :introduction_steps, :users, :projects

  render_views

  it "shows an introduction without url" do
    Introduction.find(1).update!(url: nil)
    @request.session[:user_id] = 2

    get :index, params: {intro_id: 1}

    expect(response).to be_successful
    expect(response.body).to include("Build intro 1 step")
  end

  it "escapes the url of the next page in the script" do
    IntroductionStep.find(2).update!(url: "/issues\\")
    @request.session[:user_id] = 1

    get :index, params: {intro_id: 1}

    expect(response.body).to include('next_url = "/issues\\\\"')
  end

  it "ignores an active introduction whose url is not a valid regex" do
    Introduction.find(1).update!(url: "(?<a>x)\\k<b>", start_at: Date.yesterday, stop_at: Date.tomorrow)
    @request.session[:user_id] = 2

    get :index

    expect(response).to be_successful
    expect(response.body).to_not include("Build intro 1 step")
  end
end
