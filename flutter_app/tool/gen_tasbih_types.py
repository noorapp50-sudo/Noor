#!/usr/bin/env python3
"""Regenerate assets/data/tasbih_types.json from lib/tasbih_types.dart.

The Dart list is the single source of truth for the tasbih dhikr set; the
home-screen widget reads the JSON asset. Run this after editing the list:

    python3 tool/gen_tasbih_types.py

test/tasbih_types_asset_test.dart fails if the asset drifts from the list.
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'lib', 'tasbih_types.dart')
OUT = os.path.join(ROOT, 'assets', 'data', 'tasbih_types.json')


def main():
    src = open(SRC, encoding='utf-8').read()
    body = src[src.index('const kTasbihTypes'):]
    rows = re.findall(r"TasbihType\(\s*'([^']*)',\s*'([^']*)',\s*'([^']*)',\s*(\d+)\)", body, re.S)
    if not rows:
        raise SystemExit('no entries parsed from %s' % SRC)
    data = [{'id': i, 'label': l, 'text': t, 'limit': int(n)} for i, l, t, n in rows]
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print('wrote %d types -> %s' % (len(data), OUT))


if __name__ == '__main__':
    main()
