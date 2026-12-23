#!/usr/bin/env python3
"""Keeps ~/.claude in step with the dotfiles after APM rewrites it.

settings.json stays a real file: APM rewrites its hooks, plugins and marketplaces on every install
and update, and Claude Code writes to it too. So this runs as an APM lifecycle script (see
`lifecycle:` in apm.yml) and does three things:

1. Merges ~/.claude/settings.common.json (tracked in the dotfiles) over it. Objects merge key by
   key and the common file wins; any other value, lists included, is replaced whole.
2. Repairs the hooks APM writes:
   - ponytail: APM parks it for Claude (it ships userConfig), so it isn't a native plugin and only
     its loose hooks remain. The hook commands
     read `process.env.CLAUDE_PLUGIN_ROOT` inside `node -e`, which APM can't rewrite and Claude
     Code only sets for native plugins. Point them at apm_modules.
   - Removed or replaced packages: APM deletes their hook scripts but leaves the hooks, and a
     missing script fails every call (python exits 2, which blocks the tool). Drop hooks whose
     script file is gone, and exact duplicates.
3. Links ponytail's skills into ~/.claude/skills: a parked plugin gets none there, only in
   ~/.agents/skills. Remove this once APM installs ponytail as a native plugin.

Every path comes from $HOME, so `HOME=/tmp/x sync-claude-settings.py` tries it on copies.
"""
import glob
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


def link_skills(source, target):
    """Links each ponytail skill in source into target; real files there are left alone.

    >>> import tempfile
    >>> tmp = tempfile.mkdtemp(); src, dst = tmp + "/src", tmp + "/dst"
    >>> os.makedirs(src + "/ponytail"); os.makedirs(src + "/other"); os.makedirs(dst + "/ponytail-own")
    >>> os.makedirs(src + "/ponytail-own"); os.symlink(src + "/gone", dst + "/ponytail-gone")
    >>> link_skills(src, dst)
    unlinked missing skill ponytail-gone
    linked skill ponytail
    >>> link_skills(src, dst)
    >>> sorted(os.listdir(dst)), os.path.islink(dst + "/ponytail-own")
    (['ponytail', 'ponytail-own'], False)
    """
    os.makedirs(target, exist_ok=True)
    for link in sorted(glob.glob(f"{target}/ponytail*")):
        if os.path.islink(link) and not os.path.exists(link):
            os.unlink(link)
            print(f"unlinked missing skill {os.path.basename(link)}")
    for skill in sorted(glob.glob(f"{source}/ponytail*")):
        link = os.path.join(target, os.path.basename(skill))
        if not os.path.lexists(link):
            os.symlink(skill, link)
            print(f"linked skill {os.path.basename(skill)}")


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
    link_skills(os.path.expanduser("~/.agents/skills"), os.path.expanduser("~/.claude/skills"))


if __name__ == "__main__":
    main()
