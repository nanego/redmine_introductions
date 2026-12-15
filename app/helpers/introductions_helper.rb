module IntroductionsHelper

  def link_to_add_fields(name, f, association)
    new_object = f.object.send(association).klass.new
    id = new_object.object_id
    fields = f.fields_for(association, new_object, child_index: id) do |builder|
      render "step_fields", f: builder
    end
    link_to(sprite_icon('add', name), '#', class: "add_fields icon", data: {id: id, fields: fields.gsub("\n", "")})
  end

  def link_to_intro_test(introduction)
    "#{request.protocol}#{request.host_with_port}#{introduction.test_url}?intro_id=#{introduction.id}"
  end

  # first_url ends up in location.href: only local paths are allowed
  def introduction_first_url
    validate_back_url(params[:first_url]) || nil
  end

  def bottom_buttons(intro, step, params)
    first_url = introduction_first_url
    previous_step_url = nil
    if step.url.present?
      previous_steps = IntroductionStep.where("introduction_id = ? AND step < ?", step.introduction_id, step.step).order("step")
      if previous_steps.present?
        previous_step_number = previous_steps.last_introduction_step.first.step
        previous_steps.to_a.reverse!
        previous_steps.each do |s|
          if s.url.present?
            previous_step_url = s.url if previous_step_url.blank?
            break
          end
        end
      end
    end
    previous_page_url = "#{previous_step_url.presence || first_url}?multipage=true&intro_id=#{intro.id}&intro_step=#{previous_step_number}&first_url=#{first_url}"
    "<div>
      <div class='skipbutton_container_left'>
        #{ form_for :update_last_view_date, url: introduction_update_last_view_date_path(intro), method: :post, :remote => true do |f|
            f.submit l("replay_later"), class: 'introjs-button introjs-quit', id: "introjs-quitButton", title: l('quit_tooltip')
          end }
        #{ form_for :do_not_show_again, url: introduction_do_not_show_again_path(intro), method: :post, :remote => true do |f|
            f.submit l(:button_confirm_do_not_show_intro), class: 'introjs-alwaysSkipButton alwaysSkip'
          end }
      </div>
      <div class='replay_button_container'>
        #{link_to('←', '#', :onclick=> "location.href=#{previous_page_url.to_json};", class: 'introjs-button introjs-prevPage introjs-disabled') if step.url.present? && step.url.length>0 }
        #{link_to(l('replay'), '#', :onclick=> (first_url ? "location.href=#{first_url.to_json};" : 'location.reload();'), class: 'introjs-button introjs-replay') if intro.introduction_steps.size > 1 && step == intro.introduction_steps.last_introduction_step }
      </div>
    </div>"
  end

end
