import json, os, shutil, math
def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{body}</svg>'
CYAN="#22D3EE"; INK="#06090F"
def flake_lines(color, w):
    s=[]
    for k in range(6):
        a=math.radians(90+60*k); c,sn=math.cos(a),math.sin(a)
        s.append(f'<line x1="{512-310*c:.1f}" y1="{512+310*sn:.1f}" x2="{512+310*c:.1f}" y2="{512-310*sn:.1f}"/>' if k<3 else "")
        tx,ty=512+250*c,512-250*sn
        for da in (-50,50):
            b=math.radians(90+60*k+da+180)
            s.append(f'<line x1="{tx:.1f}" y1="{ty:.1f}" x2="{tx+70*math.cos(b):.1f}" y2="{ty-70*math.sin(b):.1f}"/>')
    return f'<g stroke="{color}" stroke-width="{w}" stroke-linecap="square" fill="none">{"".join(s)}</g>'
designs = {
  # Bars that are also a mountain: the snow chart as a peak. Data first.
  "bars": ("srgb:0.02353,0.03529,0.05882,1.00000", [
      svg(f'<g fill="{CYAN}"><rect x="232" y="560" width="150" height="250" rx="18"/><rect x="437" y="250" width="150" height="560" rx="18"/><rect x="642" y="420" width="150" height="390" rx="18"/></g>'),
      svg('<rect x="437" y="250" width="150" height="110" rx="18" fill="#fff"/>')]),
  # One sharp peak, like a chart's high point, with one data point: the Robinhood move.
  "caret": ("srgb:0.13333,0.82745,0.93333,1.00000", [
      svg(f'<path d="M180 760 L512 300 L844 760" fill="none" stroke="{INK}" stroke-width="120" stroke-linejoin="miter" stroke-miterlimit="10"/>'),
      svg(f'<circle cx="512" cy="168" r="62" fill="{INK}"/>')]),
  # Topographic contours of a peak: the map-and-data look of serious outdoor tools.
  "contour": ("srgb:0.03529,0.08627,0.18824,1.00000", [
      svg('<g fill="none" stroke="#fff" stroke-width="56" stroke-linejoin="round"><path d="M150 800 L512 230 L874 800"/><path d="M300 800 L512 470 L724 800"/></g>'),
      svg(f'<path d="M430 800 L512 680 L594 800" fill="{CYAN}"/>')]),
  # A precise, technical snowflake: an instrument mark, not a cartoon.
  "flake": ("srgb:0.02353,0.03529,0.05882,1.00000", [svg(flake_lines(CYAN, 58))]),
  # A switchback trail down a mountain that is also an S: route, data, and the name.
  "switchback": ("srgb:0.13333,0.82745,0.93333,1.00000", [
      svg(f'<path d="M300 220 L724 360 L300 510 L724 660 L300 804" fill="none" stroke="{INK}" stroke-width="96" stroke-linejoin="miter" stroke-miterlimit="10" stroke-linecap="square"/>')]),
}
for name,(fill,layers) in designs.items():
    root=f"{name}/AppIcon.icon"; shutil.rmtree(name, ignore_errors=True); os.makedirs(root+"/Assets")
    groups=[]
    for i,body in enumerate(layers):
        fn=f"layer{i}.svg"; open(f"{root}/Assets/{fn}","w").write(body)
        groups.append({"layers":[{"image-name":fn,"name":f"layer{i}"}],"shadow":{"kind":"neutral","opacity":0.25},"translucency":{"enabled":False,"value":0}})
    groups.reverse()
    json.dump({"fill":{"solid":fill},"groups":groups,"supported-platforms":{"circles":["watchOS"],"squares":"shared"}}, open(root+"/icon.json","w"), indent=2)
print("ok")
