from pypdf import PdfReader
r = PdfReader("/mnt/d/Coding/Agent/Linux/t113-tools/test-plus-v11.pdf")
for idx in (0, 3):
    print("########## PAGE", idx + 1)
    print(r.pages[idx].extract_text())
