"""Draw a 1024x1024 iOS app icon (shield + keyhole) with Pillow. No AI needed."""
import math, os
try:
    from PIL import Image, ImageDraw
except ImportError:
    raise SystemExit("pip install pillow")

S = 1024
img = Image.new("RGB", (S, S), (10, 25, 47))
d = ImageDraw.Draw(img, "RGBA")
# diagonal gradient navy -> teal
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=(int(10 + 6*t), int(25 + 90*t), int(47 + 90*t)))

# orbit ring
cx, cy, r = S/2, S/2, 330
for a in range(0, 360):
    t = math.radians(a)
    x, y = cx + r*math.cos(t), cy + r*0.62*math.sin(t)
    d.ellipse([x-10, y-10, x+10, y+10], fill=(45, 230, 200, 220))

# shield outline (pointed bottom)
shield = [(cx-230, 230), (cx+230, 230), (cx+230, 470),
          (cx+120, 680), (cx, 800), (cx-120, 680),
          (cx-230, 470)]
d.polygon(shield, fill=(255, 255, 255, 255))
inner = [(cx-185, 270), (cx+185, 270), (cx+185, 455),
         (cx+95, 635), (cx, 735), (cx-95, 635), (cx-185, 455)]
d.polygon(inner, fill=(13, 148, 136, 255))

# keyhole
d.ellipse([cx-55, 380, cx+55, 490], fill=(255, 255, 255, 255))
d.polygon([(cx-28, 470), (cx+28, 470), (cx+45, 610), (cx-45, 610)], fill=(255, 255, 255, 255))

out = "ios/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out)
print("saved", out)
