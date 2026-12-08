# The link preview for snowway.app/app (texts, group chats, social), 1200x630. Left: what the app does, in a fun voice.
# Right: a phone showing this week's live powder ranking (so the preview always has a real number in it), with a real
# ski day picture from the app tilted behind it. The 2.0 look: the app's sky, the cyan icon, white buttons.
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
    @img = sky
    [ [ 60, 590, 30 ], [ 540, 600, 24 ] ].each { |x, y, r| flake(x, y, r) }
    draw_day_card
    draw_phone
    draw_pitch
    @img.write_to_buffer(".png", compression: 9)
  end

  private

  def story? = false
  NAVY = [ 22, 60, 110 ].freeze # the app's sky, same as the share pictures
  INK = [ 8, 12, 24 ].freeze

  # The app's own sky: deep blue at the top fading to night.
  def sky
    t = Vips::Image.xyz(@w, @h).extract_band(1).cast(:float) / (@h - 1)
    bands = 3.times.map { |i| t * (INK[i] - NAVY[i]) + NAVY[i] }
    img = bands[0].bandjoin(bands[1..]).cast(:uchar).copy(interpretation: :srgb)
    rng = Random.new(7)
    (@w * @h / 7000).times do
      shade = 110 + rng.rand(90)
      img = img.draw_circle([ shade, shade + 8, shade + 20 ], rng.rand(@w), rng.rand(@h), rng.rand(1..2), fill: true)
    end
    img
  end

  def draw_pitch
    x = 64
    icon = Vips::Image.new_from_file(Rails.root.join("app/assets/images/og/icon-cyan.png").to_s).thumbnail_image(76)
    icon = icon.extract_band(0, n: 3) if icon.bands == 4
    mask = Vips::Image.black(76, 76)
    mask = mask.draw_rect(255, 17, 0, 42, 76, fill: true).draw_rect(255, 0, 17, 76, 42, fill: true)
    [ [ 17, 17 ], [ 58, 17 ], [ 17, 58 ], [ 58, 58 ] ].each { |cx, cy| mask = mask.draw_circle(255, cx, cy, 17, fill: true) }
    icon = icon.bandjoin(mask)
    @img = @img.composite2(icon.cast(:uchar).copy(interpretation: :srgb), :over, x: x, y: 64).flatten
    snow = render("SNOW", 42, "ExtraBold")
    paste(snow, x + 94, 80, WHITE)
    paste(render("WAY", 42, "ExtraBold"), x + 94 + snow.width, 80, CYAN)

    text("Find the powder.\nTrack every run.\nSki it with your crew.", 186, size: 50, weight: "ExtraBold", color: WHITE, x: x)
    text("Storm alerts, ski day tracking\nand crew trips on iPhone.", 402, size: 25, weight: "SemiBold", color: MUTED, x: x)
    badge("Get it on the App Store", x, 516)
  end

  # A white rounded button, like a store badge but in our own words.
  def badge(str, x, y)
    t = render(ERB::Util.h(str), 26, "ExtraBold")
    h = 60
    w = t.width + 64
    rounded(x, y, w, h, h / 2, WHITE)
    paste(t, x + 32, y + (h - t.height) / 2, INK)
  end

  # A real ski day picture from the app, tilted behind the phone, like it was just sent to the group chat.
  def draw_day_card
    card = Vips::Image.new_from_file(Rails.root.join("app/assets/images/og/ski-day-card.png").to_s).thumbnail_image(400)
    card = card.bandjoin(255) if card.bands == 3
    card = card.similarity(angle: -7, background: [ 0, 0, 0, 0 ])
    @img = @img.composite2(card.cast(:uchar).copy(interpretation: :srgb), :over, x: 585, y: 70).flatten
  end

  def draw_phone
    px, py, pw = 850, 48, 320
    ph = 620 # runs off the bottom edge, like a phone held up in the frame
    rounded(px - 8, py - 8, pw + 16, ph + 16, 58, EDGE)
    rounded(px, py, pw, ph, 50, INK)
    rounded(px + pw / 2 - 48, py + 16, 96, 28, 14, [ 0, 0, 0 ])

    ix = px + 24
    text("MOST SNOW THIS WEEK", py + 70, size: 16, weight: "ExtraBold", color: MUTED, x: ix, spacing: 3)
    text("Powder", py + 96, size: 34, weight: "ExtraBold", color: WHITE, x: ix)
    y = py + 160
    if @rows.blank? || @rows.first["inches"].to_f <= 0
      text("Quiet week.\nWe'll ping you\nwhen it dumps.", y + 20, size: 28, weight: "Bold", color: MUTED, x: ix)
      return
    end
    @rows.each_with_index do |r, i|
      rounded(ix - 8, y, pw - 32, 92, 22, ROW_BG)
      text("#{i + 1}", y + 26, size: 30, weight: "ExtraBold", color: i.zero? ? CYAN : MUTED, x: ix + 10)
      text(fit(r["name"].sub(/\s*\(.*\)\z/, ""), 23, "Bold", pw - 170), y + 18, size: 23, weight: "Bold", color: WHITE, x: ix + 44)
      text(fit(r["region"].to_s, 17, "Medium", pw - 170), y + 52, size: 17, weight: "Medium", color: MUTED, x: ix + 44)
      text("#{r["inches"].round}\"", y + 22, size: 36, weight: "ExtraBold", color: CYAN, x: px + pw - 32, align: :right)
      y += 104
    end
    pill_y = y + 12
    t = render("Powder alerts on", 20, "ExtraBold")
    rounded(ix - 8, pill_y, t.width + 44, 46, 23, WHITE)
    paste(t, ix + 14, pill_y + (46 - t.height) / 2, INK)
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
