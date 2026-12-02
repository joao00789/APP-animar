import shutil
import xml.etree.ElementTree as ET
from pathlib import Path


manifest = Path("android/app/src/main/AndroidManifest.xml")
logo = Path("assets/logo.jpeg")
icon = Path("android/app/src/main/res/mipmap/studio_anim_icon.jpg")

if not manifest.is_file():
    raise FileNotFoundError(f"Android manifest not found: {manifest}")
if not logo.is_file():
    raise FileNotFoundError(f"App logo not found: {logo}")

icon.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(logo, icon)

android_ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", android_ns)
tree = ET.parse(manifest)
application = tree.getroot().find("application")
if application is None:
    raise ValueError(f"Android application element missing: {manifest}")

application.set(f"{{{android_ns}}}icon", "@mipmap/studio_anim_icon")
application.set(f"{{{android_ns}}}roundIcon", "@mipmap/studio_anim_icon")
application.set(f"{{{android_ns}}}label", "Studio Anim")
tree.write(manifest, encoding="utf-8", xml_declaration=True)
