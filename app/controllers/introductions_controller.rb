class IntroductionsController < ApplicationController

  before_action :require_admin, except: [:do_not_show_again, :update_last_view_date]
  before_action :find_introduction, only: [:do_not_show_again, :update_last_view_date]
  layout "admin"

  def index
    @introductions = Introduction.order("id asc").all
  end

  def new
    @introduction = Introduction.new
    @introduction.introduction_steps.build
    render :layout => 'base'
  end

  def create
    @introduction = Introduction.new
    @introduction.safe_attributes = params[:introduction]
    @introduction.introduction_steps.each do |s|
      s.step = 1 if s.step.blank?
    end

    respond_to do |format|
      if @introduction.save
        format.html { redirect_to introductions_url, notice: 'New introduction was successfully created.' }
        format.json { render json: @introduction, status: :created, location: @introduction }
      else
        format.html { render action: "new" }
        format.json { render json: @introduction.errors, status: :unprocessable_entity }
      end
    end
  end

  def edit
    @introduction = Introduction.find(params[:id])
    @intros_users = @introduction.introductions_users.where("last_view > ? OR blocked=#{Introduction.connection.quoted_true}", Time.now-1.day).order("last_view desc").all
    render :layout => 'base'
  end

  def update
    @introduction = Introduction.find(params[:id])

    respond_to do |format|
      @introduction.safe_attributes = params[:introduction]
      if @introduction.save
        format.html { redirect_to introductions_url, notice: 'Introduction was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @introduction.errors, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @introduction = Introduction.find(params[:id])
    @introduction.destroy

    respond_to do |format|
      format.html { redirect_to introductions_url }
      format.json { head :no_content }
    end
  end

  def do_not_show_again
    save_last_view(blocked: true)
  end

  def show_again
    @intro_user = IntroductionsUser.find_by_introduction_id_and_user_id(params[:introduction_id], params[:user_id])
    @intro_user.destroy if @intro_user

    @introduction = Introduction.find(params[:introduction_id])
    @intros_users = @introduction.introductions_users.where("last_view > ? OR blocked=#{Introduction.connection.quoted_true}", Time.now-1.day).order("last_view desc").all
  end

  def update_last_view_date
    save_last_view(blocked: false)
    render action: "do_not_show_again"
  end

  private

  def find_introduction
    @introduction = Introduction.find(params[:introduction_id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  # Anonymous visitors share a single user: one of them must not hide an introduction for all the others
  def save_last_view(blocked:)
    return if User.current.anonymous?

    @intro_user = IntroductionsUser.find_or_initialize_by(introduction: @introduction, user: User.current)
    @intro_user.update!(blocked: blocked, last_view: Time.now)
  end

end
