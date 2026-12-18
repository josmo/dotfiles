#!/usr/bin/env python3
"""Keeps ~/.claude/settings.json in step with the dotfiles after APM rewrites it.

settings.json stays a real file: APM rewrites its hooks, plugins and marketplaces on every install
and update, and Claude Code writes to it too. So this runs as an APM lifecycle script (see
`lifecycle:` in apm.yml) and does two things:

1. Merges ~/.claude/settings.common.json (tracked in the dotfiles) over it. Objects merge key by
   key and the common file wins; any other value, lists included, is replaced whole.
2. Repairs the hooks APM writes:
   - ponytail: APM parks it (it ships userConfig), so it stays a loose install. Its hook commands
     read `process.env.CLAUDE_PLUGIN_ROOT` inside `node -e`, which APM can't rewrite and Claude
     Code only sets for native plugins. Point them at apm_modules.
   - Removed or replaced packages: APM deletes their hook scripts but leaves the hooks, and a
     missing script fails every call (python exits 2, which blocks the tool). Drop hooks whose
     script file is gone, and exact duplicates.

Every path comes from $HOME, so `HOME=/tmp/x sync-claude-settings.py` tries it on copies.
"""
import json
import os
import re

PONYTAIL_ROOT = os.path.expanduser("~/.apm/apm_modules/dietrichgebert/ponytail")
# A script path in a hook command, e.g. python3 "/Users/x/.claude/hooks/pkg/hooks/stop.py"
SCRIPT_PATH = re.compile(r'"(/[^"]+\.(?:py|mjs|js|cjs|sh|cmd))"')


def merge(base, over):
    """Deep-merges over into base; over wins.

    >>> merge({"a": {"x": 1, "y": 2}, "l": [1]}, {"a": {"y": 3}, "l": [2]})
    {'a': {'x': 1, 'y': 3}, 'l': [2]}
    """
    for key, value in over.items():
        if isinstance(value, dict) and isinstance(base.get(key), dict):
            merge(base[key], value)
        else:
            base[key] = value
    return base


def missing_script(command):
    match = SCRIPT_PATH.search(command)
    return match.group(1) if match and not os.path.exists(match.group(1)) else None


def repair_hooks(hooks):
    for event in list(hooks):
        kept, seen = [], set()
        for entry in hooks[event]:
            commands = [h.get("command", "") for h in entry.get("hooks", [])]
            key = json.dumps([entry.get("matcher"), commands])
            if key in seen:
                print(f"dropped duplicate {event} hook")
                continue
            seen.add(key)
            missing = [missing_script(c) for c in commands]
            if missing and all(missing):
                print(f"dropped {event} hook for missing {missing[0]}")
                continue
            for h in entry.get("hooks", []):
                command = h.get("command", "")
                if "ponytail" in command and "process.env.CLAUDE_PLUGIN_ROOT" in command:
                    h["command"] = command.replace("process.env.CLAUDE_PLUGIN_ROOT", repr(PONYTAIL_ROOT))
                    print(f"pointed {event} ponytail hook at {PONYTAIL_ROOT}")
            kept.append(entry)
        if kept:
            hooks[event] = kept
        else:
            del hooks[event]


def load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


def main():
    path = os.path.expanduser("~/.claude/settings.json")
    settings = load(path)
    before = json.dumps(settings)
    merge(settings, load(os.path.expanduser("~/.claude/settings.common.json")))
    repair_hooks(settings.get("hooks", {}))
    if json.dumps(settings) != before:
        with open(path, "w") as f:
            json.dump(settings, f, indent=2)
            f.write("\n")
        print(f"updated {path}")


if __name__ == "__main__":
    main()
