import re

# Read both files
with open('docs/Sanad_Book.md', 'r', encoding='utf-8') as f:
    md = f.read()

with open('docs/Sanad_Book.html', 'r', encoding='utf-8') as f:
    html = f.read()

# Extract the base64 string from the md file
b64_match = re.search(r'data:image/png;base64,([^"]+)', md)
if not b64_match:
    print("ERROR: base64 not found in Sanad_Book.md")
    exit(1)

b64 = b64_match.group(1)
print(f"Found base64 string: {len(b64)} chars")

# Build the new figure+img html
figure_html = f'<figure style="margin: 0 auto 15px auto; padding: 0; display: inline-flex; justify-content: center; width: 100%; page-break-inside: avoid; page-break-before: avoid; page-break-after: avoid; break-before: avoid; break-after: avoid; border: none; box-shadow: none;"><img src="data:image/png;base64,{b64}" alt="Delta University Logo" style="width: 140px; height: auto; display: inline; box-shadow: none; border-radius: 0; border: none; margin: 0; padding: 0;"></figure>'

figure_html_ar = f'<figure style="margin: 0 auto 15px auto; padding: 0; display: inline-flex; justify-content: center; width: 100%; page-break-inside: avoid; page-break-before: avoid; page-break-after: avoid; break-before: avoid; break-after: avoid; border: none; box-shadow: none;"><img src="data:image/png;base64,{b64}" alt="شعار جامعة الدلتا" style="width: 140px; height: auto; display: inline; box-shadow: none; border-radius: 0; border: none; margin: 0; padding: 0;"></figure>'

# Replace old img tags
old_en = '<img src="images/logohead.png" alt="Delta University Logo" style="width: 180px; height: auto; margin-bottom: 20px; box-shadow: none; border-radius: 0; background: transparent;">'
old_ar = '<img src="images/logohead.png" alt="شعار جامعة الدلتا" style="width: 180px; height: auto; margin-bottom: 20px; box-shadow: none; border-radius: 0; background: transparent;">'

if old_en not in html:
    print("ERROR: English img tag not found in HTML")
    exit(1)
if old_ar not in html:
    print("ERROR: Arabic img tag not found in HTML")
    exit(1)

html = html.replace(old_en, figure_html)
html = html.replace(old_ar, figure_html_ar)

with open('docs/Sanad_Book.html', 'w', encoding='utf-8') as f:
    f.write(html)

print("Done! Both img tags replaced with base64 figures.")
