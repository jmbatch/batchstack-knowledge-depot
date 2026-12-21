#!/usr/bin/env python3
"""Check that every relative link in the repo's Markdown files points to an existing file or folder.

Usage: python3 scripts/check_links.py [ROOT]
Exit code 0 = all links resolve, 1 = broken links found.

External links (http/https/mailto) and in-page anchors (#section) are skipped.
Links inside fenced code blocks and inline code are ignored.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote

LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
INLINE_CODE_RE = re.compile(r"`[^`]*`")
SKIP_DIRS = {".git", "node_modules", ".venv"}


def iter_markdown(root: Path):
    for path in sorted(root.rglob("*.md")):
        if not any(part in SKIP_DIRS for part in path.parts):
            yield path


def links_in(path: Path):
    in_fence = False
    for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        for match in LINK_RE.finditer(INLINE_CODE_RE.sub("", line)):
            yield lineno, match.group(1)


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
    broken = []
    checked = 0
    for md in iter_markdown(root):
        for lineno, target in links_in(md):
            if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I) or target.startswith("#"):
                continue
            checked += 1
            rel = unquote(target.split("#", 1)[0])
            if not (md.parent / rel).exists():
                broken.append(f"{md.relative_to(root)}:{lineno}: {target}")
    if broken:
        print(f"Broken links ({len(broken)}):")
        print("\n".join(f"  {b}" for b in broken))
        return 1
    print(f"OK: {checked} relative links checked, none broken.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
