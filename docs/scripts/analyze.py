import sys, re
sys.stdout.reconfigure(encoding='utf-8')
with open('docs/Sanad_Presentation.html', 'r', encoding='utf-8') as f:
    html = f.read()

sections = re.findall(r'<section.*?>(.*?)</section>', html, re.DOTALL)

print('Analyzing slides with grid-layout and images...')
for i, sec in enumerate(sections, 1):
    if 'grid-layout' in sec and 'img' in sec:
        bullets = len(re.findall(r'<li>', sec))
        words = len(re.sub(r'<[^>]+>', ' ', sec).split())
        img_match = re.search(r'src="([^"]+)"', sec)
        img_name = img_match.group(1) if img_match else 'unknown'
        print(f'Slide {i}: {img_name} - {bullets} bullets, ~{words} words')
