require "spec_helper"
require "active_support/testing/assertions"

describe IntroductionsController, type: :controller do
  include ActiveSupport::Testing::Assertions

  fixtures :introductions, :users

  let(:name) do
    put :update, params: {:id => Introduction.find(1).to_param, :introduction => {}}
  end

  before :each do
    @request.session[:user_id] = 1
  end

  it "should get index" do
    get :index
    expect(response).to be_successful
    refute_nil assigns(:introductions)
  end

  it "should get new" do
    get :new
    expect(response).to be_successful
  end

  it "should create introduction" do
    assert_difference('Introduction.count') do
      post :create, params: {introduction: {name: "intro-A"}}
    end
    expect(response).to redirect_to(introductions_path)
  end

  it "should get edit" do
    get :edit, params: {:id => Introduction.find(1).to_param}
    expect(response).to be_successful
  end

  it "should update introduction" do
    put :update, params: {:id => Introduction.find(1).to_param, :introduction => {}}
    expect(response).to redirect_to(introductions_path)
  end

  it "should destroy introduction" do
    assert_difference('Introduction.count', -1) do
      delete :destroy, params: {:id => Introduction.find(3).to_param}
    end
    expect(response).to redirect_to(introductions_path)
  end

  it "should update last view date" do
    @request.session[:user_id] = 2
    post :update_last_view_date, params: {:format => 'js', :introduction_id => 1}

    expect(response).to be_successful
    assert_template 'do_not_show_again'
    refute_nil assigns(:intro_user)

    record = IntroductionsUser.find_by_introduction_id_and_user_id(1, 2)
    refute_nil record
    assert !record.blocked?
    expect(record.last_view.to_date).to eq Date.today
  end

  it "should do not show again" do
    @request.session[:user_id] = 2
    post :do_not_show_again, params: {:format => 'js', :introduction_id => 1}

    expect(response).to be_successful
    assert_template 'do_not_show_again'
    refute_nil assigns(:intro_user)

    record = IntroductionsUser.find_by_introduction_id_and_user_id(1, 2)
    refute_nil record
    assert record.blocked?
    expect(record.last_view.to_date).to eq Date.today
  end

  it "does not record that an anonymous visitor hid an introduction" do
    @request.session[:user_id] = nil

    post :do_not_show_again, params: {format: "js", introduction_id: 1}
    post :update_last_view_date, params: {format: "js", introduction_id: 1}

    expect(response).to be_successful
    expect(IntroductionsUser.where(introduction_id: 1)).to be_empty
  end

  it "does not record a view of a missing introduction" do
    @request.session[:user_id] = 2

    post :do_not_show_again, params: {format: "js", introduction_id: 999}

    expect(response).to have_http_status(:not_found)
    expect(IntroductionsUser.where(introduction_id: 999)).to be_empty
  end

  it "should show again" do
    # setup
    IntroductionsUser.find_or_create_by(introduction_id: 1, user_id: 2)
    refute_nil IntroductionsUser.find_by_introduction_id_and_user_id(1, 2)

    post :show_again, params: {:format => 'js', :introduction_id => 1, user_id: 2}
    expect(response).to be_successful
    assert_template 'show_again'
    expect(IntroductionsUser.find_by_introduction_id_and_user_id(1, 2)).to be_nil
    expect(assigns(:intros_users)).to_not be_nil
  end

  it "does not let a non-admin show an introduction again" do
    IntroductionsUser.create!(introduction_id: 1, user_id: 3, blocked: true)
    @request.session[:user_id] = 2

    post :show_again, params: {format: "js", introduction_id: 1, user_id: 3}

    expect(response).to have_http_status(:forbidden)
    expect(IntroductionsUser.find_by(introduction_id: 1, user_id: 3)).to_not be_nil
  end

  context "with rendered views" do
    render_views

    fixtures :introduction_steps

    it "lists the users who have hidden the introduction" do
      IntroductionsUser.create!(introduction_id: 1, user_id: 2, blocked: true, last_view: Time.now)

      get :edit, params: {id: 1}

      expect(response).to be_successful
      expect(response.body).to include(User.find(2).name)
    end

    it "does not inject the intro_step parameter into the page script" do
      get :index, params: {intro_step: "alert(document.domain)"}

      expect(response).to be_successful
      expect(response.body).to_not include("alert(document.domain)")
    end

    it "keeps a local first_url" do
      get :index, params: {intro_id: 1, multipage: "true", intro_step: "1", first_url: "/projects"}

      expect(response.body).to include('Introductions.first_url = "/projects"')
    end

    ["javascript:alert(1)", "//example.com", "https://example.com/", "\";alert(1)//"].each do |url|
      it "ignores the unsafe first_url #{url}" do
        get :index, params: {intro_id: 1, multipage: "true", intro_step: "1", first_url: url}

        expect(response).to be_successful
        expect(response.body).to include("Introductions.first_url = null")
        expect(response.body).to_not include("example.com/?", "alert(1)")
      end
    end
  end

end
