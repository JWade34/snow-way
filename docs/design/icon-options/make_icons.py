import math, json, os, shutil
def bez(p0,p1,p2,p3,t):
    u=1-t
    return (u**3*p0[0]+3*u*u*t*p1[0]+3*u*t*t*p2[0]+t**3*p3[0], u**3*p0[1]+3*u*u*t*p1[1]+3*u*t*t*p2[1]+t**3*p3[1])
def carve_path():
    # an S-turn: two cubic segments
    segs=[((720,190),(470,150),(300,300),(470,470)), ((470,470),(640,640),(560,860),(300,830))]
    pts=[]
    for si,s in enumerate(segs):
        for i in range(0,61):
            if si==1 and i==0: continue
            pts.append(bez(*s,i/60))
    n=len(pts); L=[];R=[]
    for i,(x,y) in enumerate(pts):
        a=pts[max(i-1,0)]; b=pts[min(i+1,n-1)]
        dx,dy=b[0]-a[0],b[1]-a[1]; d=math.hypot(dx,dy) or 1
        nx,ny=-dy/d,dx/d
        t=i/(n-1)
        w=18+150*(math.sin(math.pi*t)**0.7)
        L.append((x+nx*w/2,y+ny*w/2)); R.append((x-nx*w/2,y-ny*w/2))
    poly=L+R[::-1]
    return "M"+" L".join(f"{x:.1f},{y:.1f}" for x,y in poly)+" Z"
def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{body}</svg>'
def flake():
    arms=[]
    for k in range(6):
        a=math.radians(90+60*k); c,s=math.cos(a),math.sin(a)
        x2,y2=512+300*c,512-300*s
        arms.append(f'<line x1="512" y1="512" x2="{x2:.1f}" y2="{y2:.1f}"/>')
        for r,bl in [(170,95),(250,70)]:
            bx,by=512+r*c,512-r*s
            for da in (-55,55):
                b=math.radians(90+60*k+da)
                arms.append(f'<line x1="{bx:.1f}" y1="{by:.1f}" x2="{bx+bl*math.cos(b):.1f}" y2="{by-bl*math.sin(b):.1f}"/>')
    return svg(f'<g stroke="#fff" stroke-width="64" stroke-linecap="round" fill="none">{"".join(arms)}</g>')
designs={
 "carve": {"fill":"srgb:0.04314,0.20784,0.42353,1.00000",
           "layers":[("spray.svg", svg('<g fill="#fff" opacity="0.9"><circle cx="300" cy="300" r="34"/><circle cx="252" cy="372" r="22"/><circle cx="276" cy="440" r="14"/><circle cx="700" cy="660" r="30"/><circle cx="752" cy="726" r="20"/><circle cx="724" cy="792" r="12"/></g>')),
                     ("carve.svg", svg(f'<path d="{carve_path()}" fill="#fff"/>'))]},
 "flake": {"fill":"srgb:0.03137,0.43137,0.66667,1.00000",
           "layers":[("flake.svg", flake())]},
 "peak":  {"fill":"srgb:0.04314,0.16078,0.34510,1.00000",
           "layers":[("mountain.svg", svg('<path d="M512 210 L840 800 Q850 820 828 820 L196 820 Q174 820 184 800 Z" fill="#67E8F9"/>')),
                     ("cap.svg", svg('<path d="M512 210 L636 432 L578 404 L512 462 L446 404 L388 432 Z" fill="#fff"/>'))]},
}
for name,d in designs.items():
    root=f"{name}/AppIcon.icon"; shutil.rmtree(name, ignore_errors=True); os.makedirs(root+"/Assets")
    groups=[]
    for fn,body in d["layers"]:
        open(f"{root}/Assets/{fn}","w").write(body)
        groups.append({"layers":[{"image-name":fn,"name":fn[:-4]}],"shadow":{"kind":"neutral","opacity":0.5},"translucency":{"enabled":True,"value":0.4}})
    groups.reverse()  # first group is the top layer
    json.dump({"fill":{"automatic-gradient":d["fill"]},"groups":groups,"supported-platforms":{"circles":["watchOS"],"squares":"shared"}}, open(root+"/icon.json","w"), indent=2)
print("ok")
