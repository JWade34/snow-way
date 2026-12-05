# Crew membership lives in a signed cookie per crew (no accounts). Shared by crews and trips, since joining a trip
# from its link joins its crew.
module CrewCookies
  extend ActiveSupport::Concern

  private

  # Crews this device still belongs to (the :crews cookie also remembers crews you've left), newest first.
  def my_crews
    tokens = cookies.signed[:crews].to_s.split(",")
    Crew.where(token: tokens).includes(:members).select { |c| c.members.any? { |m| m.member_token == cookies.signed["crew_#{c.token}"] } }
        .sort_by { |c| -tokens.index(c.token).to_i }
  end

  def crew_member_for(crew) = crew.members.find_by(member_token: cookies.signed["crew_#{crew.token}"])

  def remember(crew, member)
    cookies.signed.permanent["crew_#{crew.token}"] = { value: member.member_token, httponly: true, same_site: :lax }
    known = (cookies.signed[:crews].to_s.split(",") + [ crew.token ]).uniq.last(10)
    cookies.signed.permanent[:crews] = { value: known.join(","), httponly: true, same_site: :lax }
  end

  def clean_name = params[:member_name].to_s.strip.gsub(/[<>]/, "").truncate(30, omission: "").presence
  def clean_pass = params[:pass].presence_in(Resort::PICKABLE_PASSES.keys + [ "none" ])

  # This device's spot in the crew, linking or creating one the way crews#join does: a spot already on this device,
  # a tapped name (member_id), a typed name already in the crew, or a new member. nil when the crew is full.
  def join_crew(crew, from: nil)
    me = crew_member_for(crew)
    existing = crew.members.find_by(id: params[:member_id]) ||
               (clean_name && crew.members.where("LOWER(name) = ?", clean_name.downcase).first)
    if me && existing && existing != me && me.guest? && me != crew.creator
      # Joined automatically from the invite, then tapped (or typed) a name already in the crew: that's them on
      # another phone. Drop the empty spot and link this device to their real one.
      me.destroy
      existing.update(pass: clean_pass) if clean_pass
      remember(crew, me = existing)
    elsif me
      me.update(name: clean_name || me.name, pass: clean_pass || me.pass)
    elsif existing
      existing.update(pass: clean_pass) if clean_pass
      remember(crew, me = existing)
    elsif crew.members.count < Crew::MAX_MEMBERS
      me = crew.members.create(member_token: SecureRandom.hex(16), name: clean_name, pass: clean_pass, invited_by: from, platform: client_platform)
      remember(crew, me)
      track_crew("crew_joined", crew, me, auto: params[:auto].present?) if me.persisted?
    end
    me
  end

  # Server-side PostHog event for crews (no names or emails): counted even with ad blockers, tagged by platform.
  def track_crew(event, crew, member, auto: false)
    PosthogCaptureJob.perform_later(event, PosthogCaptureJob.distinct_id_from(cookies) || "crew-member-#{member.id}",
      { "crew_id" => crew.id, "crew_size" => crew.members.count, "pass" => member.pass, "platform" => client_platform,
        "invited" => member.invited_by_id.present?, "auto" => auto, "home_resort" => crew.home_resort&.slug })
  end
end
