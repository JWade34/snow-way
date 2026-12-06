require "vips"

# Drawing helpers for share images in the app's look: a sky that matches the snow, frosted glass cards, white pills,
# big numbers that fade white to ice to cyan, and the week as bars. Plain libvips calls only (no SVG), so the images
# render the same on a Mac and on the server.
module AppLook
  FONT_FAMILY = "Plus Jakarta Sans, DejaVu Sans, sans-serif".freeze
  INK = [ 15, 23, 42 ].freeze
  SNOW = [ 34, 211, 238 ].freeze
  ICE = [ 165, 243, 252 ].freeze
  WHITE = [ 255, 255, 255 ].freeze
  LABEL = [ 168, 180, 199 ].freeze # white at about 62% over the sky
  # The top of the sky for each mood (the same colors as the app's SkyMood).
  SKY = { storm: [ 74, 88, 110 ], snowing: [ 34, 66, 100 ], bluebird: [ 22, 96, 176 ], cloudy: [ 58, 66, 80 ] }.freeze

  # The app's rule: the next 3 days decide it, then the week.
  def self.mood(week:, three:, today: 0)
    return :storm if three >= 8 || week >= 18
    return :snowing if three >= 1 || today >= 0.5
    week.positive? ? :snowing : :bluebird
  end

  class Canvas
    attr_reader :image, :width, :height

    def initialize(width, height, mood: :snowing, flakes: nil, flake_size: 1.5..4.0)
      @flake_size = flake_size
      @width, @height = width, height
      # Dark like the website (easy to read on a phone): the mood is only a tint at the top.
      top = SKY.fetch(mood, SKY[:snowing]).each_with_index.map { |v, i| (v * 0.55 + INK[i] * 0.45).round }
      @image = sky(top)
      count = flakes || { storm: 70, snowing: 30 }.fetch(mood, 0)
      sprinkle(count) if count.positive?
    end

    # Text at x, y (top left, or top right with align: :right, or centered on x with :center). gradient: true fades
    # the glyphs white to ice to cyan from top to bottom, like the app's big numbers. Returns the text's size.
    def text(str, x, y, size:, weight: "Bold", color: WHITE, width: nil, align: :left, gradient: false, opacity: 1.0)
      gradient = [ WHITE, ICE, SNOW ] if gradient == true
      t = glyphs(str, size, weight, width: width)
      alpha = t.extract_band(3)
      alpha = (alpha * opacity).cast(:uchar) if opacity < 1
      fill = gradient ? fade(t.width, t.height, gradient) : solid(t.width, t.height, color)
      x -= t.width if align == :right
      x -= t.width / 2 if align == :center
      paste(fill.bandjoin(alpha), x, y)
      [ t.width, t.height ]
    end

    def text_width(str, size, weight = "Bold") = glyphs(str, size, weight).width

    # A mountain range across the bottom. points: [x as a share of the width, height in px from the bottom], peaks and
    # saddles in order; straight slopes between them with a little smoothed roughness. snow: how deep the white caps are
    # (0 for none), and only the high ground gets it, so a bigger storm reads as more snow on the peaks.
    def mountains(points, color:, snow: 0, seed: 1, snow_color: WHITE)
      rng = Random.new(seed)
      pts = points.map { |px, h| [ px * @width, h.to_f ] }
      pts = [ [ -10.0, pts.first[1] ] ] + pts + [ [ @width + 10.0, pts.last[1] ] ]
      knots = (0..(@width / 10 + 2)).map { rng.rand(-4.0..4.0) } # roughness every 10px, joined smoothly
      heights = (0...@width).map do |x|
        a, b = pts.each_cons(2).find { |(x1, _), (x2, _)| x >= x1 && x <= x2 }
        t = (x - a[0]) / (b[0] - a[0])
        k = x / 10.0
        noise = knots[k.floor] + (knots[k.floor + 1] - knots[k.floor]) * (k - k.floor)
        a[1] + (b[1] - a[1]) * t + noise
      end
      top = heights.map { |h| @height - h } # the ridge's y at each x
      y = Vips::Image.xyz(@width, @height)[1]
      ridge = Vips::Image.new_from_array([ top ]).cast(:float).replicate(1, @height)
      paste(solid(@width, @height, color).bandjoin((y >= ridge).ifthenelse(255, 0).cast(:uchar)), 0, 0)
      return unless snow.positive?

      # Caps on the top part of each slope: deepest at the summit, thinning to nothing at the snow line.
      high, low = top.min, top.max
      line = high + (low - high) * 0.55
      ragged = (0..(@width / 14 + 2)).map { rng.rand(-1.0..1.0) }
      bottom = top.each_with_index.map do |ty, x|
        next ty if ty >= line
        k = x / 14.0
        edge = ragged[k.floor] + (ragged[k.floor + 1] - ragged[k.floor]) * (k - k.floor)
        ty + snow * ((line - ty) / (line - high)) ** 0.6 + edge * snow * 0.22
      end
      under = Vips::Image.new_from_array([ bottom ]).cast(:float).replicate(1, @height)
      cap = ((y >= ridge) & (y < under)).ifthenelse(255, 0).cast(:uchar)
      paste(solid(@width, @height, snow_color).bandjoin((cap * 0.94).cast(:uchar)), 0, 0)
    end

    # Big soft flakes up front (blurred), for depth. More for a bigger storm.
    def big_flakes(count, seed: 7)
      return unless count.positive?
      rng = Random.new(seed)
      dots = Vips::Image.black(@width, @height)
      count.times { dots = dots.draw_circle(rng.rand(120..200), rng.rand(@width), rng.rand(@height), rng.rand(6..11), fill: true) }
      paste(solid(@width, @height, WHITE).bandjoin(dots.gaussblur(2.2).cast(:uchar)), 0, 0)
    end

    # A soft glow (a radial fade of one color), e.g. a moon or the light behind a storm.
    def glow(cx, cy, radius, color, strength: 0.35)
      xy = Vips::Image.xyz(@width, @height)
      d = (((xy[0] - cx) ** 2 + (xy[1] - cy) ** 2) ** 0.5) / radius.to_f
      alpha = (clamp(d * -1 + 1) ** 2 * (255 * strength)).cast(:uchar)
      paste(solid(@width, @height, color).bandjoin(alpha), 0, 0)
    end

    # The SnowWay wordmark: SNOW in white, WAY in cyan.
    def wordmark(x, y, size: 34, align: :left)
      x -= text_width("SNOWWAY", size, "ExtraBold") / 2 if align == :center
      w = text("SNOW", x, y, size: size, weight: "ExtraBold").first
      text("WAY", x + w, y, size: size, weight: "ExtraBold", color: SNOW)
    end

    # A frosted glass card: white at 8% with a faint white edge, like the app's glassCard.
    def glass(x, y, w, h, radius: 32, fill: 0.08, edge: 0.18)
      outer = mask(w, h, radius)
      inner = mask(w - 4, h - 4, radius - 2).embed(2, 2, w, h)
      alpha = (inner * fill + (outer - inner) * edge).cast(:uchar)
      paste(solid(w, h, WHITE).bandjoin(alpha), x, y)
    end

    # A white capsule with ink text (the app's "40 days to go" pill). Returns its width.
    def pill(str, x, y, size: 26, align: :left, fill: WHITE, ink: INK)
      tw, th = glyphs(str, size, "ExtraBold").then { |t| [ t.width, t.height ] }
      pad = (size * 0.75).round
      w, h = tw + pad * 2, th + (size * 0.55).round * 2
      x -= w if align == :right
      x -= w / 2 if align == :center
      paste(rounded(w, h, h / 2, fill, 1.0), x, y)
      text(str, x + pad, y + (h - th) / 2, size: size, weight: "ExtraBold", color: ink)
      w
    end

    # The week as bars: one per day, cyan where it snows, a stub where it doesn't, day letters under.
    def bars(values, labels, x, y, w, h, label_size: 22)
      n = values.size
      return if n.zero?
      top = [ values.max.to_f, 8.0 ].max # a little snow stays a little bar
      gap = (w / n * 0.28).round
      bw = (w - gap * (n - 1)) / n
      chart_h = h - label_size - 16
      values.each_with_index do |v, i|
        bx = x + i * (bw + gap)
        bh = v.to_f >= 0.5 ? [ (v / top * chart_h).round, 14 ].max : 8
        color = v.to_f >= 0.5 ? SNOW : WHITE
        paste(rounded(bw, bh, [ bw / 2, 12 ].min, color, v.to_f >= 0.5 ? 1.0 : 0.22), bx, y + chart_h - bh)
        if v.to_f >= 0.5 && bh >= label_size * 2 + 10 && bw >= label_size * 1.6
          text(v.round.to_s, bx + bw / 2, y + chart_h - bh + 8, size: label_size, weight: "ExtraBold", color: INK, align: :center)
        end
        text(labels[i].to_s, bx + bw / 2, y + chart_h + 12, size: label_size, weight: "Bold", color: LABEL, align: :center)
      end
    end

    def to_png = @image.cast(:uchar).copy(interpretation: :srgb).write_to_buffer(".png", compression: 9)

    private

    # The sky: the mood's color at the top, fading to the app's ink by the bottom, with a soft glow up top.
    def sky(top)
      ramp = Vips::Image.xyz(@width, @height)[1] / (@height - 1).to_f # 0 at the top, 1 at the bottom
      eased = ramp ** 0.8
      bands = top.each_with_index.map { |c, i| eased * (INK[i] - c) + c }
      bands[0].bandjoin(bands[1..]).copy(interpretation: :srgb).cast(:uchar)
    end

    def sprinkle(count)
      rng = Random.new(42)
      dots = Vips::Image.black(@width, @height)
      count.times do
        r = rng.rand(@flake_size)
        dots = dots.draw_circle(rng.rand(40..110), rng.rand(@width), rng.rand(@height), r.round, fill: true)
      end
      paste(solid(@width, @height, WHITE).bandjoin(dots.cast(:uchar)), 0, 0)
    end

    def glyphs(str, size, weight, width: nil)
      opts = { font: "#{FONT_FAMILY} #{weight} #{size}", rgba: true, dpi: 72 }
      opts[:width] = width if width
      Vips::Image.text(str, **opts)
    end

    def solid(w, h, color) = Vips::Image.black(w, h, bands: 3).new_from_image(color).copy(interpretation: :srgb).cast(:uchar)

    # A vertical fade through the given colors.
    def fade(w, h, colors)
      t = Vips::Image.xyz(w, h)[1] / [ h - 1, 1 ].max.to_f
      half = clamp(t * 2)
      second = clamp((t - 0.5) * 2)
      a, b, c = colors
      bands = 3.times.map { |i| (half * (b[i] - a[i]) + a[i]) + second * (c[i] - b[i]) }
      bands[0].bandjoin(bands[1..]).copy(interpretation: :srgb).cast(:uchar)
    end

    def clamp(img) = (img > 1).ifthenelse(1.0, (img < 0).ifthenelse(0.0, img))

    # A rounded rectangle of one color at the given opacity, as RGBA.
    def rounded(w, h, r, color, opacity)
      solid(w, h, color).bandjoin((mask(w, h, r) * opacity).cast(:uchar))
    end

    # 255 inside a rounded rectangle, 0 outside.
    def mask(w, h, r)
      r = [ r, w / 2, h / 2 ].min
      m = Vips::Image.black(w, h)
      m = m.draw_rect(255, r, 0, w - 2 * r, h, fill: true).draw_rect(255, 0, r, w, h - 2 * r, fill: true)
      [ [ r, r ], [ w - r - 1, r ], [ r, h - r - 1 ], [ w - r - 1, h - r - 1 ] ].each { |cx, cy| m = m.draw_circle(255, cx, cy, r, fill: true) }
      m
    end

    def paste(rgba, x, y)
      over = rgba.cast(:uchar).copy(interpretation: :srgb)
      @image = @image.composite2(over, :over, x: x.round, y: y.round, compositing_space: :srgb).flatten.cast(:uchar).copy(interpretation: :srgb)
    end
  end
end
