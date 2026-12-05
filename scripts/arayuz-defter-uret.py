# Builds the Discovery Book board from the game's real catalogue data (names, pairs, rarity, colours).
R = {"Common": ("#D9D3EA", "#140B33"), "Rare": ("#4CC3FF", "#140B33"), "Epic": ("#9B5CFF", "#FFFFFF")}
found = [  # id, TR name, ingredient icons, rarity, colour (Catalog.luau), shiny
    ("GalaxySlime", "Galaksi Slime", "🟢", "✨", "Rare", (120, 90, 220), False),
    ("JetShark", "Jet Köpekbalığı", "🦈", "🚀", "Epic", (120, 150, 210), True),
    ("RainbowKitty", "Gökkuşağı Kedicik", "🐱", "🌈", "Rare", (255, 150, 190), False),
    ("GooKitty", "Yapışkan Kedicik", "🐱", "🟢", "Common", (120, 220, 100), False),
    ("PlushDino", "Peluş Dino", "🧸", "🥚", "Common", (150, 210, 120), False),
    ("SlimeShark", "Slime Köpekbalığı", "🦈", "🟢", "Rare", (100, 200, 130), False),
    ("MochiBun", "Mochi Çörek", "🍡", "🧸", "Common", (255, 220, 230), False),
]
hidden = 3

def card_found(name, a, b, rar, col, shiny):
    bg, fg = R[rar]
    r, g, bl = col
    border = "#FFC83D" if shiny else "#140B33"
    badge = ('<span style="position: absolute; top: -13px; right: -8px; background: #FFC83D; border: 3px solid #140B33; '
             'border-radius: 10px; padding: 0 7px; font-size: 13px; font-weight: 700">✨ Shiny</span>') if shiny else ""
    ring = "box-shadow: 0 0 0 4px #140B33;" if shiny else "box-shadow: 0 4px 0 #140B33;"
    return f'''<article style="position: relative; background: #FFFFFF; border: 4px solid {border}; border-radius: 18px; {ring} padding: 10px 6px 8px; display: flex; flex-direction: column; align-items: center; gap: 4px">{badge}
<div style="position: relative; width: 84px; height: 84px; border-radius: 50%; background: radial-gradient(circle at 35% 30%, rgba(255,255,255,0.75), rgb({r},{g},{bl}) 62%); border: 4px solid #140B33">
<span style="position: absolute; left: 6px; top: 12px; font-size: 36px; line-height: 1">{a}</span><span style="position: absolute; right: 4px; bottom: 8px; font-size: 30px; line-height: 1">{b}</span></div>
<span style="text-align: center; line-height: 1.15; font-size: 15px; font-weight: 700; min-height: 35px; display: flex; align-items: center">{name}</span>
<span style="margin-top: auto; background: {bg}; color: {fg}; border-radius: 8px; padding: 1px 10px; font-size: 12px; font-weight: 700">{rar}</span></article>'''

def card_hidden():
    return '''<article style="background: #E7D7B4; border: 4px solid #140B33; border-radius: 18px; box-shadow: 0 4px 0 #140B33; padding: 10px 6px 8px; display: flex; flex-direction: column; align-items: center; gap: 4px">
<div style="width: 84px; height: 84px; box-sizing: border-box; border-radius: 50%; background: #D6C49C; border: 4px dashed #8C7A55; display: flex; align-items: center; justify-content: center; font-size: 40px; font-weight: 700; color: #8C7A55">?</div>
<span style="text-align: center; font-size: 15px; font-weight: 700; color: #6B5A3A; min-height: 35px; display: flex; align-items: center">???</span>
<span style="margin-top: auto; font-size: 13px; font-weight: 700; color: #6B5A3A">? + ?</span></article>'''

cards = "\n".join(card_found(n, a, b, r, c, s) for _, n, a, b, r, c, s in found) + "\n" + "\n".join(card_hidden() for _ in range(hidden))
winter = '''<article style="grid-column: span 2; background: #241A58; border: 4px solid #140B33; border-radius: 18px; box-shadow: 0 4px 0 #140B33; padding: 12px 16px; display: flex; align-items: center; gap: 14px; color: #FFFFFF">
<div style="width: 76px; height: 76px; flex: none; box-sizing: border-box; border-radius: 50%; background: #3B2F7A; border: 4px dashed #CFE9FF; display: flex; align-items: center; justify-content: center; font-size: 34px">❄️</div>
<div style="display: flex; flex-direction: column; gap: 4px"><span style="font-size: 18px; font-weight: 700">Gizli Kış Keşfi</span><span style="font-size: 14px; font-weight: 500; color: #CFE9FF">İpucu: Kar Dede'nin yüzünde ne var?</span></div></article>'''

tab = lambda label, on: (f'<button style="height: 52px; padding: 0 20px; background: {"#9B5CFF" if on else "#FFFFFF"}; color: {"#FFFFFF" if on else "#140B33"}; '
                         f'border: 4px solid #140B33; border-radius: 16px; box-shadow: 0 4px 0 #140B33; font-size: 18px; font-weight: 700">{label}</button>')

html = f'''<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>Keşif Kitabı</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
button{{font-family:inherit;cursor:pointer}}
</style>
</helmet>
<div style="width: 1280px; height: 720px; position: relative; overflow: hidden; font-family: Fredoka, sans-serif; color: #140B33; background: #8A6FB0">
<div style="position: absolute; inset: 0; background: rgba(20,11,51,0.55)"></div>
<section aria-label="Keşif Kitabı" style="position: absolute; left: 140px; top: 60px; width: 1000px; height: 600px; background: #F2E3C6; border: 6px solid #140B33; border-radius: 34px; box-shadow: 0 10px 0 #140B33; box-sizing: border-box; padding: 40px 26px 18px; display: flex; flex-direction: column; gap: 14px">
<div style="position: absolute; top: -30px; left: 50%; transform: translateX(-50%); background: #FFC83D; border: 5px solid #140B33; border-radius: 18px; padding: 6px 34px; box-shadow: 0 5px 0 #140B33; white-space: nowrap"><h1 style="margin: 0; font-size: 30px; font-weight: 700">📖 KEŞİF KİTABI</h1></div>
<button aria-label="Kapat" style="position: absolute; top: 14px; right: 14px; width: 50px; height: 50px; border-radius: 50%; background: #FF6B6B; border: 4px solid #140B33; box-shadow: 0 4px 0 #140B33; display: flex; align-items: center; justify-content: center"><svg width="22" height="22" viewBox="0 0 22 22" aria-hidden="true"><path d="M4 4 L18 18 M18 4 L4 18" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/></svg></button>
<div style="display: flex; align-items: center; gap: 10px">
{tab("📖 Tarifler", True)}
{tab("🗺️ Harita", False)}
{tab("✨ Shiny", False)}
<div style="margin-left: auto; margin-right: 58px; width: 260px; display: flex; flex-direction: column; gap: 4px">
<span style="font-size: 17px; font-weight: 700; text-align: right">12 / 41 tarif (%29)</span>
<div style="height: 18px; background: #FFFFFF; border: 3px solid #140B33; border-radius: 9px; overflow: hidden"><div style="width: 29%; height: 100%; background: #FFC83D"></div></div>
</div>
</div>
<div style="display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); grid-auto-rows: 196px; gap: 14px; align-content: start; flex: 1">
{cards}
{winter}
</div>
<p style="margin: 0; font-size: 14px; font-weight: 500; color: #6B5A3A">Her yeni keşif: coin + XP. Bir tarifi sunucuda ilk sen bulursan billboard'da adın görünür. Görseller model gelene kadar iki malzemenin ikonudur.</p>
</section>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1280,"height":720}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''
open("/home/claude/ui/project/Defter.dc.html", "w").write(html)
