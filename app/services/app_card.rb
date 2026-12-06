# The link preview for snowway.app/app (texts, group chats, social), 1200x630. Left: what the app does, in a fun voice.
# Right: a phone showing this week's live powder ranking, so the preview always has a real number in it.
#   AppCard.new.to_png
class AppCard < SocialCard
  ICE = [ 186, 230, 253 ].freeze # sky-200, for the big flakes
  W, H = 1200, 630
  PHONE_BG = [ 2, 6, 23 ].freeze     # slate-950
  ROW_BG = [ 30, 41, 59 ].freeze     # slate-800
  EDGE = [ 71, 85, 105 ].freeze      # slate-600

  def initialize(rows: nil)
    @w, @h = W, H
    @rows = rows || PowderReport.build_data["top"].first(3)
  end

  def to_png
    @img = background
    [ [ 60, 70, 40 ], [ 640, 560, 34 ] ].each { |x, y, r| flake(x, y, r) }
    draw_pitch
    draw_phone
    @img.write_to_buffer(".png", compression: 9)
  end

  private

  def story? = false

  def draw_pitch
    x = 70
    icon = Vips::Image.new_from_file(Rails.root.join("public/icons/icon-192.png").to_s).thumbnail_image(84)
    icon = icon.bandjoin(255) if icon.bands == 3
    @img = @img.composite2(icon.cast(:uchar).copy(interpretation: :srgb), :over, x: x, y: 70).flatten
    snow = render("SNOW", 46, "ExtraBold")
    paste(snow, x + 104, 88, WHITE)
    paste(render("WAY", 46, "ExtraBold"), x + 104 + snow.width, 88, CYAN)

    text("FREE IPHONE APP", 196, size: 26, weight: "ExtraBold", color: AMBER, x: x, spacing: 5)
    text("Know where the\npowder is. Ski it\nwith your crew.", 230, size: 52, weight: "ExtraBold", color: WHITE, x: x)
    text("Powder alerts, crews with friends,\nwidgets and Apple Watch.", 452, size: 25, weight: "SemiBold", color: MUTED, x: x)
    badge("Get it free on the App Store", x, 536)
  end

  # A white rounded button, like a store badge but in our own words.
  def badge(str, x, y)
    t = render(ERB::Util.h(str), 26, "ExtraBold")
    h = 60
    w = t.width + 64
    rounded(x, y, w, h, h / 2, WHITE)
    paste(t, x + 32, y + (h - t.height) / 2, BOTTOM)
  end

  def draw_phone
    px, py, pw = 760, 40, 370
    ph = 640 # runs off the bottom edge, like a phone held up in the frame
    rounded(px - 8, py - 8, pw + 16, ph + 16, 62, EDGE)
    rounded(px, py, pw, ph, 54, PHONE_BG)
    rounded(px + pw / 2 - 55, py + 18, 110, 30, 15, [ 0, 0, 0 ])

    ix = px + 28
    text("THIS WEEK", py + 76, size: 20, weight: "ExtraBold", color: AMBER, x: ix, spacing: 4)
    text("Where's the powder", py + 104, size: 32, weight: "ExtraBold", color: WHITE, x: ix)
    y = py + 168
    if @rows.blank? || @rows.first["inches"].to_f <= 0
      text("Quiet week.\nWe'll ping you\nwhen it dumps.", y + 20, size: 30, weight: "Bold", color: MUTED, x: ix)
      return
    end
    @rows.each_with_index do |r, i|
      rounded(ix - 8, y, pw - 40, 96, 22, ROW_BG)
      text("#{i + 1}", y + 26, size: 34, weight: "ExtraBold", color: CYAN, x: ix + 14)
      text(fit(r["name"].sub(/\s*\(.*\)\z/, ""), 26, "Bold", pw - 190), y + 18, size: 26, weight: "Bold", color: WHITE, x: ix + 54)
      text(fit(r["region"].to_s, 19, "Medium", pw - 190), y + 54, size: 19, weight: "Medium", color: MUTED, x: ix + 54)
      text("#{r["inches"].round}\"", y + 24, size: 38, weight: "ExtraBold", color: CYAN, x: px + pw - 40, align: :right)
      y += 110
    end
    pill_y = y + 14
    t = render("Powder alert on", 22, "ExtraBold")
    rounded(ix - 8, pill_y, t.width + 48, 48, 24, AMBER)
    paste(t, ix + 16, pill_y + (48 - t.height) / 2, BOTTOM)
  end

  # A six-armed snowflake drawn as lines, so no emoji font is needed.
  def flake(cx, cy, r)
    color = ICE.each_with_index.map { |c, i| (c * 0.35 + BOTTOM[i] * 0.65).round }
    6.times do |i|
      a = Math::PI / 3 * i
      thick(cx, cy, (cx + r * Math.cos(a)).round, (cy + r * Math.sin(a)).round, color)
      bx, by = cx + r * 0.6 * Math.cos(a), cy + r * 0.6 * Math.sin(a)
      [ -0.6, 0.6 ].each do |turn|
        thick(bx.round, by.round, (bx + r * 0.3 * Math.cos(a + turn)).round, (by + r * 0.3 * Math.sin(a + turn)).round, color)
      end
    end
  end

  def thick(x1, y1, x2, y2, color)
    [ [ 0, 0 ], [ 1, 0 ], [ 0, 1 ], [ 1, 1 ] ].each { |dx, dy| @img = @img.draw_line(color, x1 + dx, y1 + dy, x2 + dx, y2 + dy) }
  end

  def rounded(x, y, w, h, r, color)
    @img = @img.draw_rect(color, x + r, y, w - 2 * r, h, fill: true)
    @img = @img.draw_rect(color, x, y + r, w, h - 2 * r, fill: true)
    [ [ x + r, y + r ], [ x + w - r - 1, y + r ], [ x + r, y + h - r - 1 ], [ x + w - r - 1, y + h - r - 1 ] ].each do |cx, cy|
      @img = @img.draw_circle(color, cx, cy, r, fill: true)
    end
  end
end
