#!/bin/bash
python3 -m ubireader.scripts.ubireader_extract_files --help 2>&1 | head -40
echo ====
sed -n 30,80p /home/hxk/.local/lib/python3.12/site-packages/ubireader/ubifs/output.py
