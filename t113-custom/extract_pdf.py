from pypdf import PdfReader
import re

r = PdfReader("/mnt/d/Coding/Agent/Linux/t113-tools/test-plus-v11.pdf")
for i, p in enumerate(r.pages):
    t = p.extract_text() or ""
    hits = [l.strip() for l in t.splitlines()
            if re.search(r"UART|PB0|PB1|PB6|PB7|PB8|PB9|扩展|排针|DEBUG|J[0-9]+\b|H[0-9]+\b|CON|P[0-9]+\b", l)]
    print("=== page", i + 1, "hits", len(hits))
    for h in hits[:100]:
        print("  ", h)
