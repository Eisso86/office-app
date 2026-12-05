#!/usr/bin/env bash
# بناء تطبيق أوفيس لأندرويد بدون دعايات، مبني على Collabora Office (محرك LibreOffice)
# الرخصة: MPL 2.0 — مسموح تعدّل وتبني وتوزّع، بشرط تنشر الكود المعدَّل.
#
# المتطلبات:
#   - Ubuntu/Debian (أو WSL2 Ubuntu على ويندوز — مش مدعوم رسمياً بس عادةً بيمشي) أو macOS
#   - Android Studio مركّب (فيه Android SDK)
#   - مساحة فاضية ~60 GB ورام 16 GB أو أكتر. أول بناء بياخد ساعات.
#
# الاستعمال:
#   chmod +x build-office-app.sh
#   ./build-office-app.sh                 # arm64 (معظم الموبايلات)
#   ABI=armeabi-v7a ./build-office-app.sh # موبايلات قديمة
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# ---------- الإعدادات (غيّرها إذا بدك) ----------
APP_NAME="${APP_NAME:-My Office}"          # اسم التطبيق اللي بيطلع على الموبايل
BUILD_FORMAT="${BUILD_FORMAT:-apk}"         # apk أو aab
PLAY_PACKAGE="${PLAY_PACKAGE:-com.eisso.office}"
PLAY_VERSION_CODE="${PLAY_VERSION_CODE:-1}"
COLLABORA_REVISION="${COLLABORA_REVISION:-4293cb6f7926977a33e7a2130111c2c03422fccc}"
ABI="${ABI:-arm64-v8a}"
WORK_DIR="${WORK_DIR:-$HOME/office-build}"
ANDROID_SDK="${ANDROID_SDK:-$HOME/Android/Sdk}"
NDK_VERSION="${NDK_VERSION:-29.0.14206865}"
JOBS="${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu)}"
# -------------------------------------------------

case "$BUILD_FORMAT" in
  apk) ;;
  aab)
    [[ "$ABI" == arm64-v8a ]] || { echo "Use arm64-v8a for this Play build" >&2; exit 1; }
    [[ "$PLAY_PACKAGE" =~ ^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$ ]] || { echo "Invalid Android application ID" >&2; exit 1; }
    [[ "$PLAY_VERSION_CODE" =~ ^[1-9][0-9]{0,8}$ ]] || { echo "Invalid Play version code" >&2; exit 1; }
    [[ "$COLLABORA_REVISION" =~ ^[a-f0-9]{40}$ ]] || { echo "Specify a pinned Collabora commit" >&2; exit 1; }
    ;;
  *) echo "Unsupported BUILD_FORMAT" >&2; exit 1 ;;
esac

case "$ABI" in
  arm64-v8a)   DISTRO=CPAndroidAarch64 ;;
  armeabi-v7a) DISTRO=CPAndroid ;;
  x86_64)      DISTRO=CPAndroidX86_64 ;;
  x86)         DISTRO=CPAndroidX86 ;;
  *) echo "ABI غلط: $ABI"; exit 1 ;;
esac

ANDROID_NDK="$ANDROID_SDK/ndk/$NDK_VERSION"

echo "==> 1) تركيب أدوات البناء"
if command -v apt-get >/dev/null; then
  sudo apt-get update
  sudo apt-get install -y git build-essential autoconf automake libtool pkg-config \
    gperf flex bison nasm zip unzip ccache python3 python3-dev openjdk-17-jdk ant \
    libxml2-utils xsltproc libkrb5-dev libnss3-dev libcups2-dev libfontconfig1-dev \
    libx11-dev libxext-dev libxrender-dev libxrandr-dev libxinerama-dev \
    libcap-dev libpam0g-dev libssl-dev libpng-dev libzstd-dev \
    python3-polib python3-lxml libcppunit-dev
  # باقي اعتماديات LibreOffice (بدها deb-src مفعّلة بمصادر apt)
  sudo apt-get build-dep -y libreoffice || \
    echo "!! build-dep فشل — فعّل deb-src بـ /etc/apt/sources.list وعيد، أو كمّل وشوف شو ناقص"
elif [[ "$(uname)" == "Darwin" ]]; then
  brew install autoconf automake libtool pkg-config gperf flex bison nasm make ccache openjdk@17
else
  echo "!! نظام مش معروف. لازم Linux أو macOS."; exit 1
fi

echo "==> 2) التأكد من Android NDK $NDK_VERSION"
if [[ ! -d "$ANDROID_NDK" ]]; then
  SDKMANAGER="$(ls "$ANDROID_SDK"/cmdline-tools/*/bin/sdkmanager 2>/dev/null | head -1 || true)"
  if [[ -n "$SDKMANAGER" ]]; then
    yes | "$SDKMANAGER" --sdk_root="$ANDROID_SDK" "ndk;$NDK_VERSION"
  else
    echo "!! ما لقيت sdkmanager. من Android Studio: SDK Manager > SDK Tools > NDK ($NDK_VERSION)، وعيد."
    exit 1
  fi
fi

echo "==> 3) تنزيل الكود"
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"
if [[ "$BUILD_FORMAT" == aab && ! -d collabora-office ]]; then
  git init -q collabora-office
  git -C collabora-office remote add origin https://gerrit.collaboraoffice.com/online
  git -C collabora-office fetch --depth 1 origin "$COLLABORA_REVISION"
  git -C collabora-office checkout --detach FETCH_HEAD
elif [[ ! -d collabora-office ]]; then
  git clone --depth 1 --branch main https://gerrit.collaboraoffice.com/online collabora-office
fi
cd collabora-office
if [[ "$BUILD_FORMAT" == aab ]]; then
  [[ "$(git rev-parse HEAD)" == "$COLLABORA_REVISION" ]] || { echo "Unexpected Collabora revision" >&2; exit 1; }
  git rev-parse HEAD

  # Play release: use the Android document picker rather than requesting
  # broad storage access for the optional "save beside the original" fallback.
  python3 - <<'PY'
from pathlib import Path
import re
import xml.etree.ElementTree as ET

manifest = Path("android/app/src/main/AndroidManifest.xml")
activity = Path("android/lib/src/main/java/org/libreoffice/androidlib/LOActivity.java")
permission = "android.permission.MANAGE_EXTERNAL_STORAGE"
source = manifest.read_text(encoding="utf-8")
patched_manifest, count = re.subn(
    r'(?m)^    <uses-permission android:name="android\.permission\.MANAGE_EXTERNAL_STORAGE" />\n',
    "", source,
)
if count != 1 or permission in patched_manifest:
    raise SystemExit("Unexpected all-files access declaration in pinned manifest")
ET.fromstring(patched_manifest)

source = activity.read_text(encoding="utf-8")
old = "                        if (canAllFilesAccessHelp())\n                            askForAllFilesAccess();\n"
new = "                        // Play builds do not offer broad storage access.\n"
if source.count(old) != 1 or source.count("askForAllFilesAccess();") != 1:
    raise SystemExit("Unexpected all-files prompt in pinned upstream activity")
manifest.write_text(patched_manifest, encoding="utf-8")
activity.write_text(source.replace(old, new), encoding="utf-8")
PY
  if [[ "${EISSO_PDF_SHARE:-0}" == 1 ]]; then
    python3 "$SCRIPT_DIR/patches/android_pdf_share.py"
  fi
  if [[ "${EISSO_RELEASE_BRAND:-0}" == 1 ]]; then
    python3 "$SCRIPT_DIR/patches/android_release_branding.py"
  fi
fi

echo "==> 4) بناء المحرك (LibreOffice) — هون أطول خطوة"
cd engine
{
  echo "--with-android-ndk=$ANDROID_NDK"
  echo "--with-android-sdk=$ANDROID_SDK"
  echo "--with-distro=$DISTRO"
  echo "--enable-sal-log"
  if [[ "$(uname)" == "Darwin" ]]; then
    echo "GNUMAKE=gmake"
    echo "PKG_CONFIG=/opt/homebrew/bin/pkg-config"
    echo "PKG_CONFIG_FOR_BUILD=/opt/homebrew/bin/pkg-config"
  fi
} > autogen.input
./autogen.sh
make -j"$JOBS"
cd ..

echo "==> 5) بناء طبقة التطبيق باسم: $APP_NAME"
./autogen.sh
if [[ "$BUILD_FORMAT" == aab ]]; then
  ./configure --enable-androidapp --with-android-abi="$ABI" \
              --with-app-name="$APP_NAME" --with-vendor="Hasan Eisso" --with-app-package-name="$PLAY_PACKAGE" --disable-branding
else
  ./configure --enable-androidapp --with-android-abi="$ABI" --with-app-name="$APP_NAME" --disable-branding
fi
make -j"$JOBS"

echo "==> 6) Android package"
cd android
if [[ "$BUILD_FORMAT" == aab ]]; then
  grep -Eq '^[[:space:]]*versionCode [0-9]+' app/appSettings.gradle
  sed -i -E "s/^([[:space:]]*versionCode )[0-9]+/\1$PLAY_VERSION_CODE/" app/appSettings.gradle
  grep -Eq "^[[:space:]]*versionCode $PLAY_VERSION_CODE$" app/appSettings.gradle
  # App bundles disable upstream APK ABI splits. Limit both modules to the
  # architecture for which the LibreOffice native engine was built.
  for gradle_file in app/build.gradle lib/build.gradle; do
    test "$(grep -Ec '^[[:space:]]*defaultConfig[[:space:]]*\{' "$gradle_file")" -eq 1
    sed -i '/^[[:space:]]*defaultConfig[[:space:]]*{/a\        ndk { abiFilters "arm64-v8a" }' "$gradle_file"
    grep -F 'ndk { abiFilters "arm64-v8a" }' "$gradle_file"
  done
  ./gradlew --no-daemon :app:bundleRelease
  exit
fi
./gradlew assembleDebug

echo
echo "==> خلصنا. ملفات الـ APK:"
find . -name "*.apk" -path "*outputs*" -print
echo
echo "نزّلها على الموبايل:  adb install -r <مسار-الـAPK>"
