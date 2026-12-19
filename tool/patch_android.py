"""flutter create sonrası Android ayarları: izinler, uygulama adı, minSdk, R8 kuralları."""
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
man = root / "android/app/src/main/AndroidManifest.xml"
t = man.read_text(encoding="utf-8")
perms = [
    "INTERNET", "RECORD_AUDIO", "MODIFY_AUDIO_SETTINGS", "BLUETOOTH", "BLUETOOTH_CONNECT",
    "ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION", "ACCESS_NETWORK_STATE",
    "CHANGE_NETWORK_STATE", "WAKE_LOCK",
]
add = "".join(
    f'    <uses-permission android:name="android.permission.{p}"/>\n'
    for p in perms if f"android.permission.{p}\"" not in t
)
if add:
    t = t.replace("<application", add + "    <application", 1)
t = re.sub(r'android:label="[^"]*"', 'android:label="MotoCall"', t, count=1)
# Bazı radyo yayınları güvenli adresten güvensiz (http) adrese yönleniyor.
if "usesCleartextTraffic" not in t:
    t = t.replace('android:label="MotoCall"', 'android:label="MotoCall"\n        android:usesCleartextTraffic="true"', 1)
man.write_text(t, encoding="utf-8")

for name in ("build.gradle.kts", "build.gradle"):
    g = root / "android/app" / name
    if not g.exists():
        continue
    s = g.read_text(encoding="utf-8")
    s = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", s)
    s = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 24", s)
    g.write_text(s, encoding="utf-8")
    print("gradle:", name, "minSdk 24" if "24" in s else "minSdk BULUNAMADI")

(root / "android/app/proguard-rules.pro").write_text(
    "-keep class org.webrtc.** { *; }\n-dontwarn org.webrtc.**\n"
    "-keep class com.cloudwebrtc.webrtc.** { *; }\n",
    encoding="utf-8",
)
print("AndroidManifest izinleri eklendi")
