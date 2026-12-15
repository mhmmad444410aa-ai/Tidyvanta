from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

root = Path("android/build")
gradle = root / "build.gradle"
assert gradle.is_file(), "Missing Godot app Gradle template"
s = gradle.read_text()
assert "com.android.application" in s
s += '''
// Tidyvanta native advertising bridge; official Petal Ads Maven dependency.
allprojects { repositories { maven { url "https://developer.huawei.com/repo/" } } }
dependencies { implementation "com.huawei.hms:ads-prime:3.4.91.300" }
android { sourceSets { main.java.srcDir "tidyvanta_ads_src" } }
'''
gradle.write_text(s)
target = root / "tidyvanta_ads_src/com/mhmmad/tidyvanta/ads/TidyvantaAds.java"
target.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile("native_ads/TidyvantaAds.java",target)
# Use build-type overlay manifests so Godot's generated main manifest cannot erase registration.
ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android",ns)
for kind in ("debug","release"):
    p = root / "src" / kind / "AndroidManifest.xml"
    p.parent.mkdir(parents=True,exist_ok=True)
    manifest = ET.parse(p).getroot() if p.exists() else ET.Element("manifest")
    app = manifest.find("application")
    if app is None: app = ET.SubElement(manifest,"application")
    key = "{" + ns + "}name"
    assert not any(e.get(key) == "org.godotengine.plugin.v2.TidyvantaAds" for e in app.findall("meta-data"))
    ET.SubElement(app,"meta-data",{key:"org.godotengine.plugin.v2.TidyvantaAds","{"+ns+"}value":"com.mhmmad.tidyvanta.ads.TidyvantaAds"})
    for permission in ("android.permission.INTERNET","android.permission.ACCESS_NETWORK_STATE"):
        if not any(e.get(key)==permission for e in manifest.findall("uses-permission")):
            ET.SubElement(manifest,"uses-permission",{key:permission})
    ET.ElementTree(manifest).write(p,encoding="utf-8",xml_declaration=True)
print("Native Petal Ads bridge configured")
