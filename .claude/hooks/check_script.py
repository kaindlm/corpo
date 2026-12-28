"""After an edit to a GDScript file, returns gdlint and gdformat problems to Claude."""

import json
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
path = Path(json.load(sys.stdin).get("tool_input", {}).get("file_path", ""))
tools = root / ".venv/bin"

if path.suffix != ".gd" or "addons" in path.parts or not (tools / "gdlint").exists():
    sys.exit(0)

output = ""
for command in (["gdlint"], ["gdformat", "--check"]):
    result = subprocess.run(
        [str(tools / command[0]), *command[1:], str(path)], capture_output=True, text=True
    )
    if result.returncode:
        output += result.stdout + result.stderr

if output:
    print(output, file=sys.stderr)
    sys.exit(2)
