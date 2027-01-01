#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
classes=${1:?compiled CI Java classes directory required}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
kotlinc -cp "$classes" "$repo/native/OfficeOcrV679.kt" "$repo/native/OperationProgressV64.kt" "$repo/tests/jvm_v699/Log.kt" "$repo/tests/jvm_v699/SystemClock.kt" "$repo"/tests/jvm_v713/*.kt -include-runtime -d "$work/rescue.jar"
java -Xmx512m -cp "$work/rescue.jar:$classes" RescueTestKt
