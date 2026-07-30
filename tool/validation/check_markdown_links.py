#!/usr/bin/env python3
"""Check relative Markdown links inside the delivery without network access."""
from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)]+)\)")
errors: list[str] = []
checked = 0

for document in sorted(ROOT.rglob('*.md')):
    text = document.read_text(encoding='utf-8')
    for raw in LINK.findall(text):
        target = raw.strip().split()[0].strip('<>')
        if not target or target.startswith(('#', 'http://', 'https://', 'mailto:')):
            continue
        target = unquote(target.split('#', 1)[0])
        if not target:
            continue
        checked += 1
        resolved = (document.parent / target).resolve()
        try:
            resolved.relative_to(ROOT.resolve())
        except ValueError:
            errors.append(f'{document.relative_to(ROOT)} -> outside root: {target}')
            continue
        if not resolved.exists():
            errors.append(f'{document.relative_to(ROOT)} -> missing: {target}')

print(f'checked_links={checked}')
if errors:
    for item in errors:
        print(f'[FAIL] {item}')
    print(f'failures={len(errors)}')
    sys.exit(1)
print('failures=0')
