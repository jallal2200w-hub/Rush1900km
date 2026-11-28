"""Points the Godot editor settings at the Android SDK and JDK of the build machine."""
import os
import pathlib
import re

files = sorted(pathlib.Path.home().glob(".config/godot/editor_settings-*.tres"))
if not files:
    raise SystemExit("No Godot editor settings file was created")
values = {
    "export/android/android_sdk_path": os.environ["ANDROID_HOME"],
    "export/android/java_sdk_path": os.environ["JAVA_HOME"],
}
for path in files:
    text = path.read_text()
    for key, value in values.items():
        text = re.sub(rf"^{re.escape(key)} = .*\n", "", text, flags=re.M)
        text = text.replace("[resource]\n", f'[resource]\n{key} = "{value}"\n')
    path.write_text(text)
    print("configured", path)
