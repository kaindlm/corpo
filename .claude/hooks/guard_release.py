"""Asks for confirmation before Claude edits files that control builds and releases."""

import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
path = Path(json.load(sys.stdin).get("tool_input", {}).get("file_path", ""))
guarded = path == root / "export_presets.cfg" or root / ".github" in path.parents

if guarded:
    decision = {
        "hookEventName": "PreToolUse",
        "permissionDecision": "ask",
        "permissionDecisionReason": f"{path.name} controls builds and releases.",
    }
    print(json.dumps({"hookSpecificOutput": decision}))
