#!/usr/bin/env python3
"""Read-only comparison against the R6 SDK component commit manifest."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import xml.etree.ElementTree as ET


def check(sdk, manifest):
    mismatches = 0
    dirty = 0
    projects = ET.parse(manifest).getroot().findall('project')
    if not projects:
        print('FAIL manifest: no components')
        return 1
    for project in projects:
        relative = project.get('path')
        expected = project.get('revision', '')
        if not relative or not re.fullmatch(r'[0-9a-f]{40}', expected):
            print('FAIL manifest: a component has no fixed revision')
            mismatches += 1
            continue
        target = (sdk / relative).resolve()
        try:
            target.relative_to(sdk)
        except ValueError:
            print('FAIL manifest: component path leaves SDK')
            mismatches += 1
            continue
        actual = subprocess.run(['git', '-C', str(target), 'rev-parse', 'HEAD', '--show-toplevel'], capture_output=True, text=True)
        values = actual.stdout.splitlines()
        if actual.returncode or len(values) != 2 or values[0].strip() != expected or Path(values[1]).resolve() != target:
            print(f'FAIL {relative}: missing or mismatched revision')
            mismatches += 1
            continue
        status = subprocess.run(['git', '-C', str(target), 'status', '--porcelain', '--untracked-files=no'], capture_output=True, text=True)
        if status.returncode:
            print(f'FAIL {relative}: cannot inspect working tree')
            mismatches += 1
        elif status.stdout.strip():
            print(f'WARN {relative}: tracked local changes; review before overlay')
            dirty += 1
        else:
            print(f'PASS {relative}')
    print(f'{len(projects)} components, {mismatches} revision/check failures, {dirty} modified worktrees')
    return int(bool(mismatches))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sdk', type=Path)
    parser.add_argument('--manifest', type=Path, default=Path(__file__).resolve().parents[1] / 'meta/source-manifest.xml')
    args = parser.parse_args()
    if not args.sdk.is_dir():
        parser.error('SDK directory does not exist')
    sys.exit(check(args.sdk.resolve(), args.manifest))
