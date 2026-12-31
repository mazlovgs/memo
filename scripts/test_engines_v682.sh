#!/usr/bin/env bash
# Real upstream JVM regression engines. No POI/veraPDF desktop libraries are shipped in Android.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cache="${TOSPIK_V682_DEPS:-$work/deps}"
mkdir -p "$cache" "$work/classes" "$work/android"
fetch() {
  local url="$1" file="$2" hash="$3"
  if [[ ! -f "$cache/$file" ]] || ! printf '%s  %s\n' "$hash" "$cache/$file" | sha256sum --check --status; then
    curl -fsSL --retry 3 "$url" -o "$cache/$file.part"
    printf '%s  %s\n' "$hash" "$cache/$file.part" | sha256sum --check
    mv "$cache/$file.part" "$cache/$file"
  fi
}
fetch 'https://repo.maven.apache.org/maven2/org/apache/pdfbox/pdfbox/2.0.35/pdfbox-2.0.35.jar' 'pdfbox-2.0.35.jar' '76c38618da608ef947538c60e0214f5adbf8b047973d6e32da23fcb82cbab11b'
fetch 'https://repo.maven.apache.org/maven2/org/apache/pdfbox/fontbox/2.0.35/fontbox-2.0.35.jar' 'fontbox-2.0.35.jar' '4d4acdba1aab77bebe3105b47168c2d54a1dc0df85b76c5ee0ada1ad9863a47f'
fetch 'https://repo.maven.apache.org/maven2/commons-logging/commons-logging/1.3.5/commons-logging-1.3.5.jar' 'commons-logging-1.3.5.jar' '6d7a744e4027649fbb50895df9497d109f98c766a637062fe8d2eabbb3140ba4'
fetch 'https://repo.maven.apache.org/maven2/org/bouncycastle/bcprov-jdk15to18/1.83/bcprov-jdk15to18-1.83.jar' 'bcprov-jdk15to18-1.83.jar' '048f19e51557d7c08ae9de683cf5ce2b32fda49304afa968ec3737850e228c54'
fetch 'https://repo.maven.apache.org/maven2/org/bouncycastle/bcpkix-jdk15to18/1.83/bcpkix-jdk15to18-1.83.jar' 'bcpkix-jdk15to18-1.83.jar' '2d0b476e7c2fd8e75a622f287bf2e386b793720e4172eecc4274cf0b84e95197'
fetch 'https://repo.maven.apache.org/maven2/org/bouncycastle/bcutil-jdk15to18/1.83/bcutil-jdk15to18-1.83.jar' 'bcutil-jdk15to18-1.83.jar' 'e3463d037577f1639a618c5140e021965fb5b1be5a57091571a519647b5c2d92'
fetch 'https://repo.maven.apache.org/maven2/org/apache/poi/poi/5.5.1/poi-5.5.1.jar' 'poi-5.5.1.jar' '6c52e876ca75775a11b56e4b36a7541f682827f56406725fcd87560b792ee3d8'
fetch 'https://repo.maven.apache.org/maven2/commons-io/commons-io/2.21.0/commons-io-2.21.0.jar' 'commons-io-2.21.0.jar' '7d643a2afea8b058b762aa6fb90e5b256f6c729739f8b3784c3370ddc609e88d'
fetch 'https://repo.maven.apache.org/maven2/commons-codec/commons-codec/1.20.0/commons-codec-1.20.0.jar' 'commons-codec-1.20.0.jar' '6af66595f9f6a7bb58ce66518d6888d40b547c366d2262f06676eee19528ff66'
fetch 'https://repo.maven.apache.org/maven2/org/apache/commons/commons-collections4/4.5.0/commons-collections4-4.5.0.jar' 'commons-collections4-4.5.0.jar' '00f93263c267be201b8ae521b44a7137271b16688435340bf629db1bac0a5845'
fetch 'https://repo.maven.apache.org/maven2/org/apache/commons/commons-math3/3.6.1/commons-math3-3.6.1.jar' 'commons-math3-3.6.1.jar' '1e56d7b058d28b65abd256b8458e3885b674c1d588fa43cd7d1cbb9c7ef2b308'
fetch 'https://repo.maven.apache.org/maven2/com/zaxxer/SparseBitSet/1.3/SparseBitSet-1.3.jar' 'SparseBitSet-1.3.jar' 'f76b85adb0c00721ae267b7cfde4da7f71d3121cc2160c9fc00c0c89f8c53c8a'
fetch 'https://repo.maven.apache.org/maven2/org/apache/logging/log4j/log4j-api/2.24.3/log4j-api-2.24.3.jar' 'log4j-api-2.24.3.jar' '5b4a0a0cd0e751ded431c162442bdbdd53328d1f8bb2bae5fc1bbeee0f66d80f'
fetch 'https://repo.maven.apache.org/maven2/org/verapdf/apps/cli/1.30.4/cli-1.30.4.jar' 'vera-maven.jar' 'f00c4d2a18dd3af7e9450bc9ac6688726fc4acf1a9d97d52e3e992021e84f93e'
fetch 'https://repo.maven.apache.org/maven2/com/tom-roush/pdfbox-android/2.0.27.0/pdfbox-android-2.0.27.0.aar' 'pdfbox-android-2.0.27.0.aar' '30277f879cfd571db2a137582c95516a0d4ea6778e945519bc58ca93d57d88c7'

# Only package imports change between Android PDFBox and upstream desktop PDFBox.
for source in CertificateSignV682 PdfArchiveV682; do
  sed 's/com\.tom_roush\.pdfbox/org.apache.pdfbox/g' "$repo/native/$source.java" > "$work/$source.java"
done
cp="$(printf '%s:' "$cache"/pdfbox-2.0.35.jar "$cache"/fontbox-2.0.35.jar "$cache"/commons-logging-1.3.5.jar "$cache"/bc*-1.83.jar)"
if command -v javac >/dev/null; then compile=(javac); else compile=(java -m jdk.compiler/com.sun.tools.javac.Main); fi
"${compile[@]}" -cp "$cp" -d "$work/classes" "$work/CertificateSignV682.java" "$work/PdfArchiveV682.java" "$repo/tests/V682SignatureTest.java" "$repo/tests/V682ArchiveTest.java"
java -cp "$work/classes:$cp" V682SignatureTest
java -cp "$work/classes:$cp" V682ArchiveTest "$work/fixtures" "$repo/native/srgb.icc" "$repo/native/srgb-v2.icc"
cat > "$work/verapdf" <<EOF
#!/bin/sh
exec java -jar "$cache/vera-maven.jar" "\$@"
EOF
chmod +x "$work/verapdf"
for p in 1b 2b 3b; do
  VERAPDF_CLI="$work/verapdf" python3 "$repo/scripts/validate_pdfa_v673.py" "$p" "$work/fixtures/$p.pdf"
done
if VERAPDF_CLI="$work/verapdf" python3 "$repo/scripts/validate_pdfa_v673.py" 1b "$work/fixtures/ordinary.pdf" > "$work/negative.log" 2>&1; then
  echo 'ERROR: ordinary PDF was incorrectly reported as PDF/A'; exit 1
fi
grep -q 'isCompliant="false"' "$work/negative.log"
echo 'veraPDF independent positive and negative PDF/A checks PASS'
# POI desktop research: verifies a genuinely different legacy .xls format.
poicp="$(printf '%s:' "$cache"/poi-5.5.1.jar "$cache"/commons-{io-2.21.0,codec-1.20.0,collections4-4.5.0,math3-3.6.1}.jar "$cache"/SparseBitSet-1.3.jar "$cache"/log4j-api-2.24.3.jar)"
"${compile[@]}" -cp "$poicp" -d "$work/classes" "$repo/native/OfficeDocuments.java" "$repo/native/FormFieldsV698.java" "$repo/native/TableGridV674.java" "$repo/native/SmartRulesV669.java" "$repo/native/ProRulesV65.java" "$repo/native/TospikDocumentV688.java" "$repo/native/OfficeVisualXlsxV690.java" "$repo/tests/engine_v682/PoiLegacyV682.java" "$repo/tests/engine_v682/V682PoiTest.java"
java -cp "$work/classes:$poicp" V682PoiTest
# Against genuine Android stubs, verify exact production imports, not desktop stubs.
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
android="${TOSPIK_V682_ANDROID_JAR:-$sdk/platforms/android-36/android.jar}"
if [[ -f "$android" ]]; then
  unzip -p "$cache/pdfbox-android-2.0.27.0.aar" classes.jar > "$work/android-pdfbox.jar"
  bccp="$(printf '%s:' "$cache"/bc*-1.83.jar)"
  "${compile[@]}" -cp "$android:$work/android-pdfbox.jar:$bccp" -d "$work/android" "$repo/native/CertificateSignV682.java" "$repo/native/PdfArchiveV682.java" "$repo/native/PdfiumSearchV682.java"
  echo 'Production Java Android API 36 compile PASS'
else
  echo 'Android API 36 stubs not present before Gradle; full Gradle build will compile production code.'
fi
