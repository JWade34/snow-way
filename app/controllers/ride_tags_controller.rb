# "Rode with" a friend who isn't on SnowWay yet (RideTag). The app makes the tag and texts the link; the friend's
# page shows the day; the friend's app accepts it (joining a small crew with the inviter and adding the day).
class RideTagsController < ApplicationController
  include CrewCookies
  # Only the iPhone app makes and accepts tags (no page or form token): it sends its crew cookies.
  skip_forgery_protection only: [ :create, :accept ], if: -> { request.headers["X-SnowWay-Native"] == "1" }
  before_action :require_native, only: [ :create, :accept, :status ]
  before_action :find_tag, only: [ :show, :accept, :get_app ]

  # The app's "Add who you rode with": a first name and the day's totals. Answers with the link and the text to send.
  def create
    name = params[:name].to_s.strip.gsub(/[<>]/, "").truncate(30, omission: "")
    return render(json: { error: "Add their first name." }, status: :unprocessable_entity) if name.blank?
    my_name = clean_name || params[:my_name].to_s.strip.gsub(/[<>]/, "").truncate(30, omission: "").presence
    crew, me = buddy_crew(name)
    new_crew = crew.nil?
    if new_crew
      crew = Crew.new(name: (my_name ? "#{my_name} & #{name}" : "Riding with #{name}").truncate(40, omission: ""))
      me = crew.members.build(member_token: SecureRandom.hex(16), name: my_name, platform: client_platform)
      return render(json: { error: "That didn't work. Try again." }, status: :unprocessable_entity) unless crew.save
      remember(crew, me)
    elsif my_name && me.name.blank?
      me.update(name: my_name)
    end
    day = params[:day_id].present? ? CrewSkiDay.record(me, params) : nil
    day = nil unless day&.persisted? && day.errors.empty?
    tag = crew.ride_tags.where(inviter: me, crew_ski_day: day).where("LOWER(name) = ?", name.downcase).first ||
          crew.ride_tags.create!(inviter: me, crew_ski_day: day, name: name)
    if tag.previously_new_record?
      PosthogCaptureJob.perform_later("ride_tag_created", PosthogCaptureJob.distinct_id_from(cookies) || "crew-member-#{me.id}",
        { "crew_id" => crew.id, "new_crew" => new_crew, "platform" => client_platform })
    end
    render json: { token: tag.token, url: tag.url, text: tag.invite_text, name: tag.name, crew_token: crew.token, crew_name: crew.name,
                   claim_path: new_crew ? claim_path_for(crew, me) : nil }
  end

  # The link's page (and its JSON for the app's "Justin tagged you" screen).
  def show
    @crew, @inviter, @day = @tag.crew, @tag.inviter, @tag.crew_ski_day
    @me = crew_member_for(@crew)
    return render(json: tag_json) if request.format.json?
    if !@me && !bot_request?
      @tag.increment!(:opens)
      PosthogCaptureJob.perform_later("ride_tag_opened", PosthogCaptureJob.distinct_id_from(cookies) || "ride-tag-#{@tag.id}-visitor",
        { "crew_id" => @crew.id, "platform" => client_platform })
    end
  end

  # "Get SnowWay" on the link's page: counted, then the App Store. The button copies the link first, so the app
  # finds it after it installs (the welcome screen's Paste button).
  def get_app
    PosthogCaptureJob.perform_later("ride_tag_get_app", PosthogCaptureJob.distinct_id_from(cookies) || "ride-tag-#{@tag.id}-visitor",
      { "crew_id" => @tag.crew_id, "platform" => client_platform }) unless bot_request?
    redirect_to (AppLinks.app_store_url("web-ride-tag", page: :crews) || get_app_url), allow_other_host: true
  end

  # The friend's app accepts: joins the crew as a new member (never someone else's spot, even with a matching name:
  # a forwarded link mustn't hand over the friend's identity) and gets the day's totals. The day also counts for the
  # friend in this crew only, so "rode with" and the crew's season show it, and no other crew sees the inviter's numbers.
  def accept
    crew = @tag.crew
    me = crew_member_for(crew)
    return render(json: { error: "That's your own tag. Send the link to your friend." }, status: :unprocessable_entity) if me && me == @tag.inviter
    unless me
      return render(json: { error: "This crew is full." }, status: :unprocessable_entity) if crew.members.count >= Crew::MAX_MEMBERS
      me = crew.members.create!(member_token: SecureRandom.hex(16), name: clean_name || @tag.name, invited_by: @tag.inviter, platform: client_platform)
      remember(crew, me)
      track_crew("crew_joined", crew, me)
    end
    first = RideTag.where(id: @tag.id, claimed_by_id: nil).update_all(claimed_by_id: me.id, claimed_at: Time.current) == 1
    if first
      @tag.reload
      copy_day_for(me)
      PosthogCaptureJob.perform_later("ride_tag_accepted", PosthogCaptureJob.distinct_id_from(cookies) || "crew-member-#{me.id}",
        { "crew_id" => crew.id, "platform" => client_platform })
    end
    render json: tag_json.merge(claim_path: claim_path_for(crew, me), me_name: me.display_name)
  end

  # The tagger's app: which of its tags the friends have opened in the app (only tags this phone sent).
  def status
    tokens = params[:tokens].to_s.split(",").map(&:strip).grep(/\A[a-z0-9]{8}\z/).first(50)
    tags = RideTag.where(token: tokens).includes(:crew, :claimed_by, :inviter)
    mine = tags.select { |t| crew_member_for(t.crew) == t.inviter }
    render json: { tags: mine.map { |t| { token: t.token, name: t.name, joined: t.claimed?, joined_name: t.claimed_by&.display_name } } }
  end

  private

  # The tagged day, as the friend's day in this crew (same times and totals as the inviter's).
  def copy_day_for(member)
    d = @tag.crew_ski_day or return
    member.ski_days.find_or_create_by!(day_id: "tag-#{@tag.token}") do |copy|
      copy.assign_attributes(resort: d.resort, skied_on: d.skied_on, started_at: d.started_at, ended_at: d.ended_at,
                             sport: d.sport, vertical_m: d.vertical_m, runs: d.runs, top_speed_ms: d.top_speed_ms)
    end
  end

  def tag_json
    { token: @tag.token, url: @tag.url, name: @tag.name, inviter: @tag.inviter.display_name, crew_token: @tag.crew.token,
      crew_name: @tag.crew.name, joined: @tag.claimed?, day: @tag.day_json }
  end

  # The ride crew this phone already made for that friend (an earlier tag of the same name), so every tag of Sam
  # lands in the same small crew. Group crews are never reused: another "Sam" there may be someone else.
  def buddy_crew(name)
    key = name.downcase
    my_crews.filter_map { |c| (me = crew_member_for(c)) && [ c, me ] }
      .select { |c, me| c.ride_tags.where(inviter: me).where("LOWER(name) = ?", key).exists? }
      .min_by { |c, _| c.members.size } || [ nil, nil ]
  end

  def claim_path_for(crew, member)
    crew_claim_path(crew.token, key: Rails.application.message_verifier(:crew_claim).generate(member.id, purpose: crew.token, expires_in: 2.days))
  end

  def require_native
    head :not_found unless request.headers["X-SnowWay-Native"] == "1"
  end

  def find_tag
    @tag = RideTag.find_by!(token: params[:token])
  end

  def bot_request? = request.user_agent.blank? || request.user_agent.match?(DailyTally::BOT)
end
