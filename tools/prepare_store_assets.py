"""Prepare honest store assets from CI screenshots, not fabricated gameplay."""
from pathlib import Path
from PIL import Image, ImageOps, ImageDraw
import shutil, json, subprocess

out = Path("build/store")
out.mkdir(parents=True, exist_ok=True)
root = Path("build/screenshots")
names = ["home", "levels", "play_drag_checked", "room_4_complete", "room_8_complete", "settings", "win"]
images = []
for name in names:
    source = root / (name + ".png")
    if not source.is_file():
        raise FileNotFoundError(source)
    im = Image.open(source).convert("RGB")
    # Keep complete real gameplay image; pad to 9:16 rather than crop controls.
    fit = ImageOps.contain(im, (1080, 1920), Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", (1080, 1920), "#244334")
    canvas.paste(fit, ((1080-fit.width)//2, (1920-fit.height)//2))
    target = out / (name + ".jpg")
    canvas.save(target, quality=93, optimize=True)
    images.append(target)
    assert target.stat().st_size < 5_000_000
# Existing approved launcher, resampled for the store (not a new illustration).
icon = Image.open("assets/premium/launcher192.png").convert("RGBA").resize((512,512),Image.Resampling.LANCZOS)
icon.save(out/"icon-512.png", optimize=True)
assert (out/"icon-512.png").stat().st_size <= 1_024_000
# Feature graphic contains only three authentic full-screen captures.
feature = Image.new("RGB",(1024,500),"#244334")
draw = ImageDraw.Draw(feature)
draw.rounded_rectangle((18,18,1006,482),radius=22,outline="#d9b56a",width=3)
for i, name in enumerate(["play_drag_checked","room_4_complete","room_8_complete"]):
    im = Image.open(root/(name+".png")).convert("RGB")
    im = ImageOps.contain(im,(296,452),Image.Resampling.LANCZOS)
    feature.paste(im,(170+i*342-im.width//2,250-im.height//2))
feature.save(out/"feature-1024x500.png",optimize=True)
# Silent slideshow, explicitly not a recorded gameplay video.
if shutil.which("ffmpeg") is None:
    raise RuntimeError("ffmpeg required for silent promo")
frames = out/"promo-frames"
frames.mkdir(exist_ok=True)
for i, path in enumerate(images):
    im = Image.open(path).resize((720,1280),Image.Resampling.LANCZOS)
    im.save(frames/f"{i:02d}.jpg",quality=90)
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-framerate","1/3","-i",str(frames/"%02d.jpg"),"-vf","fps=30,format=yuv420p","-c:v","libx264","-preset","fast","-crf","21","-an","-movflags","+faststart",str(out/"silent-screenshot-promo.mp4")],check=True)
shutil.rmtree(frames)
shutil.copyfile("docs/store-listing.json",out/"store-listing.json")
shutil.copyfile("docs/privacy.html",out/"privacy.html")
shutil.copyfile("docs/RELEASE_CHECKLIST.md",out/"RELEASE_CHECKLIST.md")
shutil.copyfile("THIRD_PARTY_ASSETS.md",out/"THIRD_PARTY_ASSETS.md")
print("Store kit created from seven real rendered screens; no audio; metadata in five languages.")
