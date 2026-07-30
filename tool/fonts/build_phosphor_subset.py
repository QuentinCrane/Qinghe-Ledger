#!/usr/bin/env python3
"""Rebuild Qinghe's embedded Phosphor font subset from an upstream ZIP.

Usage:
    python tool/fonts/build_phosphor_subset.py /path/to/phosphor-icons.zip

The runtime Flutter build does not invoke this script. It is a maintainer tool
for adding/removing QingheIcons glyphs without shipping the complete upstream
font family.
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ICON_FILE = ROOT / 'lib/core/qinghe_icons.dart'
OUT_DIR = ROOT / 'assets/fonts'
LICENSE_DIR = ROOT / 'licenses'

FONT_PATHS = {
    'regular': 'Fonts/regular/Phosphor.ttf',
    'bold': 'Fonts/bold/Phosphor-Bold.ttf',
    'fill': 'Fonts/fill/Phosphor-Fill.ttf',
}
OUT_NAMES = {
    'regular': 'QinghePhosphor-Regular-subset.ttf',
    'bold': 'QinghePhosphor-Bold-subset.ttf',
    'fill': 'QinghePhosphor-Fill-subset.ttf',
}


def parse_registry() -> dict[str, list[dict[str, object]]]:
    text = ICON_FILE.read_text(encoding='utf-8')
    pattern = re.compile(
        r"/// Phosphor `([^`]+)` \((regular|bold|fill)\)\.\s*"
        r"static const IconData (\w+) = IconData\(0x([0-9a-fA-F]+),",
        re.S,
    )
    families: dict[str, list[dict[str, object]]] = {
        'regular': [],
        'bold': [],
        'fill': [],
    }
    seen: set[tuple[str, int]] = set()
    for name, weight, constant, raw_code in pattern.findall(text):
        code = int(raw_code, 16)
        marker = (weight, code)
        if marker in seen:
            continue
        seen.add(marker)
        families[weight].append(
            {'name': name, 'constant': constant, 'codepoint': code},
        )
    if not all(families.values()):
        raise RuntimeError('Could not discover all three icon families')
    return families


def subset_font(source: Path, output: Path, codepoints: list[int]) -> None:
    unicode_arg = ','.join(f'U+{code:04X}' for code in sorted(codepoints))
    subprocess.run(
        [
            'pyftsubset',
            str(source),
            f'--output-file={output}',
            f'--unicodes={unicode_arg}',
            '--glyph-names',
            '--symbol-cmap',
            '--legacy-cmap',
            '--notdef-glyph',
            '--notdef-outline',
            '--recommended-glyphs',
            '--name-IDs=*',
            '--name-legacy',
            '--name-languages=*',
            '--layout-features=*',
            '--no-hinting',
        ],
        check=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('archive', type=Path)
    args = parser.parse_args()
    if not args.archive.is_file():
        parser.error(f'archive does not exist: {args.archive}')

    families = parse_registry()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    LICENSE_DIR.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix='qinghe-phosphor-') as raw_tmp:
        tmp = Path(raw_tmp)
        with zipfile.ZipFile(args.archive) as archive:
            for path in FONT_PATHS.values():
                archive.extract(path, tmp)
            archive.extract('LICENSE', tmp)
        for weight, source_name in FONT_PATHS.items():
            subset_font(
                tmp / source_name,
                OUT_DIR / OUT_NAMES[weight],
                [int(item['codepoint']) for item in families[weight]],
            )
        shutil.copy2(tmp / 'LICENSE', LICENSE_DIR / 'PHOSPHOR_ICONS_LICENSE.txt')

    existing = json.loads((OUT_DIR / 'ICON_SUBSET_MANIFEST.json').read_text(encoding='utf-8'))
    manifest = {
        'sourceArchive': args.archive.name,
        'upstream': 'https://phosphoricons.com',
        'upstreamVersion': '2.1 (from archive metadata)',
        'license': 'MIT',
        'families': {},
        'categoryPickerKeys': existing.get('categoryPickerKeys', []),
    }
    for weight, items in families.items():
        glyphs = sorted(
            (
                {
                    'name': str(item['name']),
                    'codepoint': f"U+{int(item['codepoint']):04X}",
                }
                for item in items
            ),
            key=lambda item: item['name'],
        )
        manifest['families'][weight] = {
            'font': OUT_NAMES[weight],
            'glyphCount': len(glyphs),
            'glyphs': glyphs,
        }
    (OUT_DIR / 'ICON_SUBSET_MANIFEST.json').write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print('Rebuilt embedded Phosphor fonts:')
    for weight, data in manifest['families'].items():
        print(f"  {weight}: {data['glyphCount']} glyphs")
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
