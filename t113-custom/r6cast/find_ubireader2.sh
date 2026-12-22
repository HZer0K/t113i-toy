#!/bin/bash
P=/home/hxk/.local/lib/python3.12/site-packages/ubireader
grep -n "def \|open(\|makedirs\|chmod\|inode\|mode" "$P/scripts/ubireader_extract_files.py" | head -50
echo "==== ubifs dir ===="
ls "$P/ubifs/"
grep -rn "mode" "$P/ubifs/"*.py | head -30
echo "==== block extract func ===="
grep -rn "def " "$P/ubifs/block.py" "$P/ubifs/ubifs.py" 2>/dev/null | head -30
