#!/usr/bin/env python3
"""What's new in Claude Code, for the Main page's box: the installed version,
the newest version in Claude Code's own cached changelog
(~/.claude/cache/changelog.md, which Claude Code keeps up to date itself; no
network here), and the first changes of the newest release that says more
than "bug fixes". Prints one JSON object."""
import json, os, re, subprocess, time
from pathlib import Path

home = Path.home()
log = home / ".claude/cache/changelog.md"
out = {"installed": "", "latest": "", "version": "", "notes": [], "date": ""}
try:
    v = subprocess.run(["claude", "--version"], capture_output=True, text=True, timeout=10).stdout
    m = re.search(r"\d+\.\d+\.\d+", v)
    out["installed"] = m.group(0) if m else ""
except Exception:
    pass
if log.exists():
    out["date"] = time.strftime("%m-%d", time.localtime(log.stat().st_mtime))
    sections, cur = [], None
    for line in log.read_text(errors="replace").splitlines()[:4000]:
        h = re.match(r"^##\s+(\d+\.\d+\.\d+)", line)
        if h:
            cur = [h.group(1), []]; sections.append(cur)
        elif cur and line.startswith("- "):
            cur[1].append(line[2:].strip())
        if len(sections) > 40:
            break
    if sections:
        out["latest"] = sections[0][0]
    boring = re.compile(r"^bug fixes( and (reliability|performance) improvements)?\.?$", re.I)
    for ver, notes in sections:
        real = [n for n in notes if not boring.match(n)]
        if real:
            def clean(t):
                t = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", t)     # links to their text
                t = re.sub(r"`([^`]*)`", r"\1", t)                 # code spans
                t = re.sub(r"\s*\(anthropics/claude-code#\d+\)", "", t)
                t = re.sub(r"[.,;]?\s*(See|share feedback)\b.*https?://\S+.*$", "", t)   # trailing links
                t = re.sub(r"https?://\S+", "", t).strip()
                return t
            out["version"], out["notes"] = ver, [clean(n) for n in real[:3]]
            break
print(json.dumps(out))
