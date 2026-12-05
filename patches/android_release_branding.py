#!/usr/bin/env python3
"""Android release branding and attribution. Do not edit upstream license assets."""
from pathlib import Path
import os
import re
import xml.etree.ElementTree as ET

ref = os.environ.get("GITHUB_SHA", "")
if ref and not re.fullmatch(r"[a-f0-9]{40}", ref):
    raise SystemExit("Unexpected build revision")
url = "https://github.com/Eisso86/office-app"
url += "/tree/" + ref if ref else "/tree/eisso-play-release"
changed = {}
for path, anchor, replacement, expected in [
    ("android/app/src/main/java/org/libreoffice/androidapp/AboutDialogFragment.java", "        textView.setText(getResources().getString(R.string.info_url));", "        textView.setText(getString(R.string.eisso_source_attribution)\n                + \"\\n\\n\" + getString(R.string.eisso_source_build) + \"\\n\" + EISSO_BUILD_SOURCE\n                + \"\\n\\n\" + getString(R.string.eisso_source_upstream) + \"\\n\"\n                + \"https://github.com/CollaboraOnline/online.mirror/commit/4293cb6f7926977a33e7a2130111c2c03422fccc\");", 1),
    ("android/app/src/main/java/org/libreoffice/androidapp/AboutDialogFragment.java", "    private static final String DEFAULT_DOC_PATH", "    private static final String EISSO_BUILD_SOURCE = \"__EISSO_BUILD_SRC__\";\n    private static final String DEFAULT_DOC_PATH", 1),
    ("android/app/src/main/java/org/libreoffice/androidapp/AboutDialogFragment.java", "https://github.com/CollaboraOnline/online/commits/", "https://github.com/CollaboraOnline/online.mirror/commit/", 1),
    ("browser/html/cool.html.m4", "<h1 id=\"product-name\">Collabora Office</h1>", "<h1 id=\"product-name\">Eisso Office</h1>", 1),
    ("browser/src/app/Util.ts", "public static getProductName(): string {", "public static getProductName(): string {\n\t\tconst mobileOS = document.getElementById('init-mobile-app-os-type') as HTMLInputElement | null;\n\t\tif (mobileOS?.value === 'ANDROID') {\n\t\t\tconst mobileName = document.getElementById('initial-variables')?.dataset.mobileAppName;\n\t\t\tif (mobileName)\n\t\t\t\treturn mobileName;\n\t\t}\n", 1),
    ("android/lib/src/main/java/org/libreoffice/androidlib/LOActivity.java", "File.createTempFile(\"CollaboraOffice\",", "File.createTempFile(\"EissoOffice\",", 2),
]:
    p = Path(path)
    source = changed.get(p)
    if source is None:
        source = p.read_text(encoding="utf-8")
    if source.count(anchor) != expected:
        raise SystemExit(f"Unexpected source for branding: {path}: {anchor[:70]}")
    changed[p] = source.replace(anchor, replacement.replace("__EISSO_BUILD_SRC__", url))
for path, resource, *_ in [
    ("android/app/src/main/res/values/eisso_launcher.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <color name=\"eisso_launcher_background\">#142842</color>\n</resources>\n", 0),
    ("android/app/src/main/res/drawable/ic_launcher_foreground.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<vector xmlns:android=\"http://schemas.android.com/apk/res/android\"\n    android:width=\"108dp\" android:height=\"108dp\"\n    android:viewportWidth=\"108\" android:viewportHeight=\"108\">\n    <path android:fillColor=\"#142842\" android:pathData=\"M0,0H108V108H0Z\"/>\n    <path android:fillColor=\"#FFFFFF\" android:pathData=\"M35,29H63L74,40V79H35Z\"/>\n    <path android:fillColor=\"#8DDAD3\" android:pathData=\"M63,29L74,40H63Z\"/>\n    <path android:fillColor=\"#0E6969\" android:pathData=\"M42,48H63V53H47V59H60V64H47V70H63V75H42Z\"/>\n</vector>\n", 0, 1),
    ("android/app/src/main/res/drawable/drawer_header.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<vector xmlns:android=\"http://schemas.android.com/apk/res/android\"\n    android:width=\"320dp\" android:height=\"144dp\"\n    android:viewportWidth=\"320\" android:viewportHeight=\"144\">\n    <path android:fillColor=\"#142842\" android:pathData=\"M0,0H320V144H0Z\"/>\n    <path android:fillColor=\"#1B3855\" android:pathData=\"M203,0H320V144H263Z\"/>\n    <path android:fillColor=\"#239688\" android:pathData=\"M0,140H320V144H0Z\"/>\n    <path android:fillColor=\"#FFFFFF\" android:pathData=\"M131,30H173L189,46V110H131Z\"/>\n    <path android:fillColor=\"#8DDAD3\" android:pathData=\"M173,30L189,46H173Z\"/>\n    <path android:fillColor=\"#0E6969\" android:pathData=\"M143,56H173V63H151V70H169V77H151V85H173V92H143Z\"/>\n</vector>\n", 0, 1),
    ("android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<adaptive-icon xmlns:android=\"http://schemas.android.com/apk/res/android\">\n    <background android:drawable=\"@color/eisso_launcher_background\" />\n    <foreground android:drawable=\"@drawable/ic_launcher_foreground\" />\n</adaptive-icon>\n", 0, 1),
    ("android/app/src/main/res/values/eisso_about.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <string name=\"eisso_source_attribution\">An independent build based on the Collabora Online and LibreOffice open-source projects.</string>\n    <string name=\"eisso_source_build\">Build scripts and modifications</string>\n    <string name=\"eisso_source_upstream\">Original upstream source</string>\n</resources>\n", 0, 1),
    ("android/app/src/main/res/values-de/eisso_about.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <string name=\"eisso_source_attribution\">Eigenständige Version auf Basis der Open-Source-Projekte Collabora Online und LibreOffice.</string>\n    <string name=\"eisso_source_build\">Build-Skripte und Änderungen</string>\n    <string name=\"eisso_source_upstream\">Originaler Quellcode</string>\n</resources>\n", 0, 1),
    ("android/app/src/main/res/values-ar/eisso_about.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <string name=\"eisso_source_attribution\">نسخة مستقلة مبنية على مشروعي Collabora Online وLibreOffice مفتوحي المصدر.</string>\n    <string name=\"eisso_source_build\">ملفات البناء والتعديلات</string>\n    <string name=\"eisso_source_upstream\">الكود المصدري الأصلي</string>\n</resources>\n", 0, 1),
    ("android/app/src/main/res/values-tr/eisso_about.xml", "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <string name=\"eisso_source_attribution\">Collabora Online ve LibreOffice açık kaynak projelerine dayanan bağımsız bir sürüm.</string>\n    <string name=\"eisso_source_build\">Derleme betikleri ve değişiklikler</string>\n    <string name=\"eisso_source_upstream\">Özgün kaynak kodu</string>\n</resources>\n", 0, 1),
]:
    ET.fromstring(resource)
    changed[Path(path)] = resource

marks = ["android/app/src/main/res/drawable/drawer_header.png","android/app/src/main/res/mipmap-mdpi/ic_launcher.png","android/app/src/main/res/mipmap-hdpi/ic_launcher.png","android/app/src/main/res/mipmap-xhdpi/ic_launcher.png","android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png","android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"]
if not all(Path(path).is_file() for path in marks):
    raise SystemExit("Unexpected upstream launcher/header assets")
for path, source in changed.items():
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(source, encoding="utf-8")
for mark in marks:
    Path(mark).unlink()
