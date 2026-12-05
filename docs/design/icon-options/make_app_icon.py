import json, os, shutil, math
def chevron(lx, top, rx, base=800, t=56):
    # a '^' made as a filled shape (Icon Composer colors a layer's filled area)
    a=math.atan((rx-512)/(base-top))
    dy=t/math.sin(a); dx=t/math.cos(a)
    pts=[(lx,base),(512,top),(rx,base),(rx-dx,base),(512,top+dy),(lx+dx,base)]
    return "M"+" L".join(f"{x:.1f},{y:.1f}" for x,y in pts)+" Z"
def svg(b): return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{b}</svg>'
CYAN="srgb:0.13333,0.82745,0.93333,1.00000"; MID="srgb:0.03529,0.08627,0.18824,1.00000"
INK="srgb:0.02353,0.03529,0.05882,1.00000"; WHITE="srgb:1.00000,1.00000,1.00000,1.00000"
def spec(light, dark): return [{"value": {"solid": light}}, {"appearance": "dark", "value": {"solid": dark}}]
import sys
root=sys.argv[1] if len(sys.argv)>1 else "AppIcon.icon"
MIDNIGHT=len(sys.argv)>2; shutil.rmtree(root, ignore_errors=True); os.makedirs(root+"/Assets")
layers = [  # front to back: summit, inner contour, outer contour (each its own pane of glass)
  ("summit.svg", svg('<path d="M432 800 L512 684 L592 800 Z" fill="#fff"/>'), spec(CYAN, CYAN) if MIDNIGHT else spec(INK, CYAN)),
  ("inner.svg",  svg(f'<path d="{chevron(300,490,724)}" fill="#fff"/>'), spec(WHITE, WHITE) if MIDNIGHT else spec(INK, WHITE)),
  ("outer.svg",  svg(f'<path d="{chevron(150,270,874)}" fill="#fff"/>'), spec(WHITE, WHITE) if MIDNIGHT else spec(INK, WHITE)),
]
groups=[]
for fn, body, fills in layers:
    open(f"{root}/Assets/{fn}","w").write(body)
    groups.append({"layers":[{"image-name":fn,"name":fn[:-4],"fill-specializations":fills}],
                   "shadow":{"kind":"layer-color","opacity":0.45},
                   "translucency":{"enabled":True,"value":0.25},
                   "specular": True})
icon={"fill-specializations": spec(MID, MID) if MIDNIGHT else spec(CYAN, MID), "groups": groups,
      "supported-platforms":{"circles":["watchOS"],"squares":"shared"}}
json.dump(icon, open(root+"/icon.json","w"), indent=2)
print("ok")
