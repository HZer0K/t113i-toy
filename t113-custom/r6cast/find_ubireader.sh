#!/bin/bash
python3 - <<'EOF'
import ubireader, os
p = os.path.dirname(ubireader.__file__)
print("pkg:", p)
for root, dirs, files in os.walk(p):
    for f in files:
        if 'extract' in f or 'inode' in f:
            print(os.path.join(root, f))
EOF
echo "=== grep mode in ubireader ==="
grep -rn "chmod\|st_mode\|mode" /usr/lib/python3*/dist-packages/ubireader/ubifs/*.py /usr/local/lib/python3*/dist-packages/ubireader/ubifs/*.py 2>/dev/null | head -20
echo "=== where installed ==="
python3 -c "import ubireader,os;print(os.path.dirname(ubireader.__file__))"
pip3 show ubi_reader 2>/dev/null | head -5
