"""Publish real compiler diagnostics in public GitHub job annotations.

Only the original compiler output is used, never a speculative error message.
Avoid copying credentials or multiline workflow commands into annotations.
"""
import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    raise SystemExit("usage: report_build_errors.py <build.log>")

lines = Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace").splitlines()
ansi = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
primary = re.compile(r"^\s*(?:e:\s|error\s*[•:]|Error:\s|ERROR:\s|\S+\.(?:dart|kt|java):\d+:\d+:\s*(?:Error|error):)", re.I)
secondary = re.compile(r"^\s*(?:FAILURE:|\* What went wrong:|Execution failed for task|Could not (?:resolve|find|download)|Missing class\s|No matching variant)", re.I)

def clean(line):
    return ansi.sub("", line).replace("\x00", "").strip()

def escape(message):
    return message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")

candidates = []
for pattern in (primary, secondary):
    for line in lines:
        msg = clean(line)
        if pattern.search(msg) and msg not in candidates:
            # Skip obviously credential-like log lines.
            if re.search(r"(?i)(authorization:|bearer\s+|(?:token|secret|password|api[_-]?key)\s*=)", msg):
                continue
            candidates.append(msg)
            if len(candidates) >= 8:
                break
    if len(candidates) >= 8:
        break
if not candidates:
    # Keep an honest summary; the full raw build output remains in Actions.
    candidates = ["Derleme başarısız oldu; tam ayrıntılar build logunda ve tospik-build-errors artifact'ında."]
for msg in candidates:
    print("::error::" + escape(msg[:1200]))
