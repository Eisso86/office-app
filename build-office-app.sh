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

# ---------- الإعدادات (غيّرها إذا بدك) ----------
APP_NAME="${APP_NAME:-My Office}"          # اسم التطبيق اللي بيطلع على الموبايل
ABI="${ABI:-arm64-v8a}"
WORK_DIR="${WORK_DIR:-$HOME/office-build}"
ANDROID_SDK="${ANDROID_SDK:-$HOME/Android/Sdk}"
NDK_VERSION="${NDK_VERSION:-29.0.14206865}"
JOBS="${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu)}"
# -------------------------------------------------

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
if [[ ! -d collabora-office ]]; then
  git clone --depth 1 --branch main https://gerrit.collaboraoffice.com/online collabora-office
fi
cd collabora-office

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
./configure --enable-androidapp --with-android-abi="$ABI" \
            --with-app-name="$APP_NAME" --disable-branding
make -j"$JOBS"

echo "==> 6) بناء الـ APK"
cd android
./gradlew assembleDebug

echo
echo "==> خلصنا. ملفات الـ APK:"
find . -name "*.apk" -path "*outputs*" -print
echo
echo "نزّلها على الموبايل:  adb install -r <مسار-الـAPK>"
