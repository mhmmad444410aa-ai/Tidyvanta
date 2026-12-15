import os, subprocess, sys, zipfile
from pathlib import Path
apk=sys.argv[1]
bt=Path(os.environ["ANDROID_HOME"])/"build-tools/36.0.0"
manifest=subprocess.check_output([str(bt/"aapt"),"dump","xmltree",apk,"AndroidManifest.xml"],text=True)
for word in ("org.godotengine.plugin.v2.TidyvantaAds","com.mhmmad.tidyvanta.ads.TidyvantaAds","android.permission.INTERNET"):
    assert word in manifest, word
with zipfile.ZipFile(apk) as z:
    dex=b"".join(z.read(n) for n in z.namelist() if n.startswith("classes") and n.endswith(".dex"))
    for word in (b"g7q84pmqjd",b"b7q8wktp6q",b"testw6vs28auh3",b"testb4znbuh3n2",b"Lcom/huawei/hms/ads/banner/BannerView;",b"Lcom/huawei/hms/ads/InterstitialAd;"):
        assert word in dex, word
print("Verified native bridge registration, both production/test placements, and Petal Ads classes in exact APK")
