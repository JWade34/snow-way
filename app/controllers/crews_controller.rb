# Ski crews: one link for the group chat. Friends add their pass and see where they can all ski, ranked by snow.
# No accounts. Each member is remembered by a signed cookie on their own device.
class CrewsController < ApplicationController
  rate_limit to: 20, within: 1.hour, only: [ :create, :join, :rsvp ], with: -> { head :too_many_requests }
  before_action :find_crew, only: [ :show, :join, :leave, :rename, :rsvp, :home, :claim ]
  before_action :resort_names, only: [ :new, :show ]

  # The app's Crew tab: every crew you're in on this device, newest first. None yet: start one.
  def index
    @crews = my_crews
    return unless @crews.empty?
    flash.keep(:find_alert)
    redirect_to new_crew_path
  end

  # "Got a crew invite?": a pasted crew link (or its 8-letter code) opens that crew, with "tap your name" first,
  # so someone who joined in Safari or on another phone links this device to the same spot.
  def find
    token = params[:link].to_s[%r{crew/([a-z0-9]{8})}i, 1] || params[:link].to_s.strip[/\A[a-z0-9]{8}\z/i]
    crew = token && Crew.find_by(token: token.downcase)
    return redirect_to crew_page_path(crew.token, find: 1) if crew
    flash[:find_alert] = "That doesn't look like a crew link. It looks like snowway.app/crew/ and 8 letters."
    redirect_to my_crews_path
  end

  # From a resort page (?resort=telluride) the crew starts as that mountain's crew, name prefilled.
  def new
    @resort = Resort.find_by(slug: params[:resort])
  end

  def create
    home = chosen_resort
    crew = Crew.new(name: params[:name].to_s.strip.truncate(40, omission: "").presence || home&.name || "Ski", home_resort: home)
    member = crew.members.build(member_token: SecureRandom.hex(16), name: clean_name, pass: clean_pass)
    if crew.save
      remember(crew, member)
      redirect_to crew_page_path(crew.token, created: 1)
    else
      redirect_to new_crew_path, alert: "Give your crew a name."
    end
  end

  def show
    @me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    @ranking = @crew.ranking
    @lead = @crew.lead
    @top = @lead&.first
    @inviter = @crew.members.find_by(id: params[:from]) unless @me # invite links carry ?from=<member id>
  end

  # Joining from a second device or browser (the app and Safari keep separate cookies) shouldn't add you twice:
  # tapping your name, or typing a name already in the crew, links this device to that spot instead.
  def join
    @me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    existing = @crew.members.find_by(id: params[:member_id]) ||
               (clean_name && @crew.members.where("LOWER(name) = ?", clean_name.downcase).first)
    if @me
      @me.update(name: clean_name || @me.name, pass: clean_pass || @me.pass)
    elsif existing
      existing.update(pass: clean_pass) if clean_pass
      remember(@crew, existing)
    elsif @crew.members.count < Crew::MAX_MEMBERS
      @me = @crew.members.create(member_token: SecureRandom.hex(16), name: clean_name, pass: clean_pass,
                                 invited_by: @crew.members.find_by(id: params[:from]))
      remember(@crew, @me)
    end
    redirect_to crew_page_path(@crew.token)
  end

  # "Open in the SnowWay app" from Safari: a signed, short-lived key for your own spot, so the app (opened by the
  # universal link) remembers you exactly, creator powers included. Expired or wrong keys just open the crew page.
  def claim
    id = Rails.application.message_verifier(:crew_claim).verified(params[:key].to_s, purpose: @crew.token)
    member = id && @crew.members.find_by(id: id)
    remember(@crew, member) if member
    redirect_to crew_page_path(@crew.token)
  end

  # Removes you from the crew on this device (for a duplicate spot, or to drop out).
  def leave
    @crew.members.find_by(member_token: cookies.signed[cookie_key])&.destroy
    cookies.delete(cookie_key)
    redirect_to crew_page_path(@crew.token)
  end

  # "Who's in?" for the crew's snowiest resort this week. Members answer only for themselves.
  def rsvp
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    resort = Resort.find_by(id: params[:resort_id])
    answer = params[:rsvp].presence_in(CrewMember::RSVPS.keys)
    me.update(rsvp: answer, rsvp_resort_id: resort.id, rsvp_at: Time.current) if me && resort && answer
    redirect_to crew_page_path(@crew.token, anchor: "whos-in")
  end

  def rename
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    name = params[:name].to_s.strip.gsub(/[<>]/, "").truncate(40, omission: "")
    @crew.update(name: name) if me && me == @crew.creator && name.present?
    redirect_to crew_page_path(@crew.token)
  end

  # The crew's creator picks, changes or removes the home mountain.
  def home
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    if me && me == @crew.creator
      typed = params[:resort_name].to_s.strip
      resort = chosen_resort
      if params[:remove].blank? && resort.nil? && typed.present?
        return redirect_to crew_page_path(@crew.token, settings: 1), alert: "We couldn't find \"#{typed.truncate(40)}\". Pick a resort from the list as you type."
      end
      @crew.update(home_resort: params[:remove].present? ? nil : resort || @crew.home_resort)
      return redirect_to crew_page_path(@crew.token), notice: @crew.home_resort ? "#{@crew.home_resort.name} is your crew's mountain." : "No home mountain. Your crew follows the best snow."
    end
    redirect_to crew_page_path(@crew.token)
  end

  private

  # A resort picked by slug (a link from a resort page) or by its name typed into the picker.
  def chosen_resort
    Resort.find_by(slug: params[:resort_slug].presence) ||
      Resort.match_name(params[:resort_name])
  end

  def resort_names = @resort_names = Resort.order(:name).pluck(:name)

  # Crews this device still belongs to (the :crews cookie also remembers crews you've left).
  def my_crews
    tokens = cookies.signed[:crews].to_s.split(",")
    Crew.where(token: tokens).includes(:members).select { |c| c.members.any? { |m| m.member_token == cookies.signed["crew_#{c.token}"] } }
        .sort_by { |c| -tokens.index(c.token).to_i }
  end

  def find_crew
    @crew = Crew.find_by!(token: params[:token])
  end

  def cookie_key = "crew_#{(@crew || Crew.new).token}"

  def remember(crew, member)
    cookies.signed.permanent["crew_#{crew.token}"] = { value: member.member_token, httponly: true, same_site: :lax }
    known = (cookies.signed[:crews].to_s.split(",") + [ crew.token ]).uniq.last(10)
    cookies.signed.permanent[:crews] = { value: known.join(","), httponly: true, same_site: :lax }
  end

  def clean_name = params[:member_name].to_s.strip.gsub(/[<>]/, "").truncate(30, omission: "").presence
  def clean_pass = params[:pass].presence_in(Resort::PICKABLE_PASSES.keys + [ "none" ])
end
