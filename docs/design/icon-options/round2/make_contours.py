import json, os, shutil
def svg(b): return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{b}</svg>'
designs={
 # three contours, the summit marked in cyan: a peak and a data point
 "contour3": ("srgb:0.03529,0.08627,0.18824,1.00000", [
   svg('<g fill="none" stroke="#fff" stroke-width="46" stroke-linejoin="miter" stroke-miterlimit="10"><path d="M130 810 L512 250 L894 810"/><path d="M260 810 L512 440 L764 810"/><path d="M390 810 L512 630 L634 810"/></g>'),
   svg('<circle cx="512" cy="170" r="44" fill="#22D3EE"/>')]),
 # inverse: ink contours on electric cyan, the signature-color move
 "contour_cyan": ("srgb:0.13333,0.82745,0.93333,1.00000", [
   svg('<g fill="none" stroke="#06090F" stroke-width="56" stroke-linejoin="miter" stroke-miterlimit="10"><path d="M150 800 L512 270 L874 800"/><path d="M300 800 L512 490 L724 800"/></g>'),
   svg('<path d="M432 800 L512 684 L592 800" fill="#06090F"/>')]),
 # black, with a cyan snowline cutting across the peak: where the snow is
 "contour_line": ("srgb:0.02353,0.03529,0.05882,1.00000", [
   svg('<g fill="none" stroke="#fff" stroke-width="56" stroke-linejoin="miter" stroke-miterlimit="10"><path d="M150 800 L512 250 L874 800"/><path d="M300 800 L512 480 L724 800"/></g>'),
   svg('<rect x="96" y="560" width="832" height="40" rx="20" fill="#22D3EE"/>')]),
}
for name,(fill,layers) in designs.items():
    root=f"{name}/AppIcon.icon"; shutil.rmtree(name, ignore_errors=True); os.makedirs(root+"/Assets")
    groups=[]
    for i,b in enumerate(layers):
        fn=f"layer{i}.svg"; open(f"{root}/Assets/{fn}","w").write(b)
        groups.append({"layers":[{"image-name":fn,"name":f"layer{i}"}],"shadow":{"kind":"neutral","opacity":0.25},"translucency":{"enabled":False,"value":0}})
    groups.reverse()
    json.dump({"fill":{"solid":fill},"groups":groups,"supported-platforms":{"circles":["watchOS"],"squares":"shared"}}, open(root+"/icon.json","w"), indent=2)
