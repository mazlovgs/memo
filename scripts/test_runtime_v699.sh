#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
command -v kotlinc >/dev/null || { echo 'Kotlin JVM compiler unavailable (runtime test not run)'; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
kotlinc "$repo/native/OperationProgressV64.kt" "$repo/native/OcrRetryV678.kt" "$repo"/tests/jvm_v699/*.kt -include-runtime -d "$work/runtime.jar"
java -jar "$work/runtime.jar"
