#!/usr/bin/env bash
# Build the additional offline codecs from pinned, verified upstream releases.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app="${1:?generated Android app main directory required}"
work="${RUNNER_TEMP:-/tmp}/tospik-engines-v681"
mkdir -p "$work" "$app/assets/models_v681" "$app/assets/licenses_v681"
cd "$work"
fetch() {
  local url="$1" file="$2" hash="$3" candidate
  shift 3
  if [[ -f "$file" ]] && printf '%s  %s\n' "$hash" "$file" | sha256sum --check --status; then
    return 0
  fi
  rm -f "$file" "$file.part"
  for candidate in "$url" "$@"; do
    echo "Downloading $file from $candidate"
    if curl --fail --location --connect-timeout 15 --max-time 180 --retry 2 "$candidate" -o "$file.part" &&
       printf '%s  %s\n' "$hash" "$file.part" | sha256sum --check; then
      mv "$file.part" "$file"
      return 0
    fi
    rm -f "$file.part"
    echo "Download or checksum failed; trying next source: $candidate" >&2
  done
  echo "No verified download available for $file" >&2
  return 1
}
fetch 'https://huggingface.co/Xenova/table-transformer-structure-recognition/resolve/33739be22555362a0f36339ffe5899d0c3d53646/onnx/model_quantized.onnx' table_structure.onnx c11f4033da75e9c4d41c403ef356e89caa0a37a7d111b55461e7d5ba856bb6b6
fetch 'https://download.osgeo.org/libtiff/tiff-4.7.2.tar.xz' tiff-4.7.2.tar.xz 4996f0c4f93094719b1ca5c6279b20e588773ba8a247533e486416fb662ddb88 \
  'https://download-cache.osgeo.org/libtiff/tiff-4.7.2.tar.xz' \
  'https://mirrors.kernel.org/slackware/slackware64-current/source/l/libtiff/tiff-4.7.2.tar.xz'
fetch 'https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/3.1.3/libjpeg-turbo-3.1.3.tar.gz' libjpeg-turbo-3.1.3.tar.gz 075920b826834ac4ddf97661cc73491047855859affd671d52079c6867c1c6c0
tar xf tiff-4.7.2.tar.xz
tar xf libjpeg-turbo-3.1.3.tar.gz
cp table_structure.onnx "$app/assets/models_v681/"
cp tiff-4.7.2/LICENSE.md "$app/assets/licenses_v681/libtiff-LICENSE.md"
cp libjpeg-turbo-3.1.3/LICENSE.md "$app/assets/licenses_v681/libjpeg-turbo-LICENSE.md"
cp libjpeg-turbo-3.1.3/README.ijg "$app/assets/licenses_v681/libjpeg-turbo-README.ijg"
cp "$repo/native/tiff_v681/MODEL-LICENSE.txt" "$app/assets/licenses_v681/"
cp "$repo/native/tiff_v681/MODEL-SOURCES.txt" "$app/assets/licenses_v681/"
cp "$repo/native/tiff_v681/ORT-LICENSE.txt" "$app/assets/licenses_v681/"
cp "$repo/native/tiff_v681/ORT-ThirdPartyNotices.txt" "$app/assets/licenses_v681/"
# Run real model inference and reconstruct/export its detected grid via production Java.
python3 -m venv "$work/venv"
"$work/venv/bin/pip" install --disable-pip-version-check onnxruntime==1.23.2 numpy==2.4.0 pillow==12.0.0 python-pptx==1.0.2 python-docx==1.2.0 openpyxl==3.1.5
"$work/venv/bin/python" "$repo/tests/check_v681_model.py" "$work/table_structure.onnx" "$work/detections.tsv"
java -cp /tmp/tospik-detector-test V681RegressionTest "$work/detections.tsv" "$work/borderless.xlsx" "$work/borderless.pptx" "$work/borderless.docx"
"$work/venv/bin/python" "$repo/tests/check_v681_office.py" "$work/borderless.pptx" "$work/borderless.docx" "$work/borderless.xlsx"
# The same core is compiled for the host and the Android ABIs.
build_codec() {
  local target="$1"
  shift
  local root="$work/$target"
  cmake -S "$work/libjpeg-turbo-3.1.3" -B "$root/jpeg" \
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$root/install" -DCMAKE_INSTALL_LIBDIR=lib \
      -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DENABLE_SHARED=OFF -DENABLE_STATIC=ON -DWITH_SIMD=OFF -DWITH_TURBOJPEG=OFF -DWITH_TESTS=OFF "$@"
  cmake --build "$root/jpeg" --parallel 2
  cmake --install "$root/jpeg"
  cmake -S "$repo/native/tiff_v681" -B "$root/tiff" -DCMAKE_BUILD_TYPE=Release \
      -DTIFF_SOURCE="$work/tiff-4.7.2" -Djpeg-prefer-standard=ON \
      -DJPEG_LIBRARY="$root/install/lib/libjpeg.a" -DJPEG_INCLUDE_DIR="$root/install/include" "$@"
  cmake --build "$root/tiff" --parallel 2
}
build_codec host
"$work/host/tiff/tiff_regression" "$work/multipage.tiff"
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:?Android SDK missing}}"
ndk="$sdk/ndk/28.2.13676358"
if [[ ! -f "$ndk/build/cmake/android.toolchain.cmake" ]]; then
    "$sdk/cmdline-tools/latest/bin/sdkmanager" --install 'ndk;28.2.13676358'
fi
# Derive JNI class from the generated project's package, not the app title.
main="$(find "$app" -name MainActivity.kt -print -quit)"
pkg="$(sed -n 's/^package \([A-Za-z0-9_.]*\)$/\1/p' "$main" | head -1)"
test -n "$pkg"
klass="${pkg//./\/}/TiffEngineV681"
# These are native libraries inside the existing universal APK, NOT split APKs.
for abi in arm64-v8a armeabi-v7a x86_64; do
    build_codec "$abi" -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
        -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-23 -DANDROID_STL=c++_static \
        -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DTOSPIK_TIFF_CLASS="$klass"
    mkdir -p "$app/jniLibs/$abi"
    cp "$work/$abi/tiff/libtospik_tiff.so" "$app/jniLibs/$abi/"
    # Android 15+ uses 16 KiB page sizes on some 64-bit devices.
    if [[ "$abi" != armeabi-v7a ]]; then
        python3 - "$app/jniLibs/$abi/libtospik_tiff.so" <<'PYALIGN'
import subprocess,sys
lines=subprocess.check_output(["readelf","-lW",sys.argv[1]],text=True).splitlines()
loads=[int(line.split()[-1],16) for line in lines if line.lstrip().startswith("LOAD ")]
assert loads and min(loads)>=16384, loads
PYALIGN
    fi
done
