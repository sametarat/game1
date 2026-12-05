# Arayüz tasarım kiti – Mix Anything

Kaynak: Design canvas "Mix Anything – Arayüz tasarımı". Her ekranın birebir HTML kaynağı ve referans görüntüsü `docs/arayuz/` içinde (`*.html` + `*.png`). Arayüzü Roblox'ta bu görüntülere **birebir** benzeyecek şekilde kur; bir ekranın tasarımı yoksa bu dosyadaki kurallarla aynı aileden tasarla.

## Tasarım dili ("tıknaz şeker")
- **Yazı tipi:** Fredoka → Roblox'ta `Enum.Font.FredokaOne` (ya da `Font.new("rbxasset://fonts/families/FredokaOne.json")`). Kalınlık ve boyut hiyerarşisi: başlık 28–40, düğme 18–24, gövde 14–18, küçük etiket 13 (tasarım pikseli, 1280×720 tabanlı; UIScale ile ölçeklenir).
- **Mürekkep:** Bütün kart, düğme ve ikonlarda koyu kontur `#140B33`, kalınlık 3–6 px (`UIStroke`, `ApplyStrokeMode = Border`).
- **"Basılabilir" gölge:** Düğme ve kartların altında 4–8 px aşağı kaydırılmış, köşeleri aynı, renk `#140B33` olan ikinci bir çerçeve (sert gölge, bulanık değil). Basılınca düğme gölgeye doğru 4 px iner (TweenService, 0,08 sn) ve geri çıkar.
- **Köşe yarıçapları:** Büyük panel 34, kart 16–22, düğme 20–26, hap şeklindeki göstergeler 999 (tam yuvarlak) → `UICorner`.
- **Palet:**
  - Mürekkep `#140B33` · Arka panel koyu `#140B33`
  - Mor (ana) `#9B5CFF` · Sarı (coin, vurgu) `#FFC83D` · Yeşil (onay, MIX!) `#4CFF8A` · Pembe (Butik) `#FF8FC7`
  - Krem `#F2E3C6` · Kart beyazı `#FFFFFF` · Panel zemini `#F7F2FF`
  - Nadirlik: Common gri `#9AA0B5`, Rare mavi `#4C8DFF` / koyu `#2F6FE0`, Epic mor `#9B5CFF`
  - Kış: kar mavisi `#4C8DFF`, zemin `#EEF4FF`, ağaç yeşili `#3FA86B`, kırmızı `#FF6B6B`
  - İkincil metin `#4A3F73` (beyaz zeminde ≥4.5:1)
- **İkonlar:** Kalın konturlu, düz dolgulu basit şekiller (tasarımdaki SVG'ler). Emoji kullanma; ikonları ImageLabel olarak yüklenecek PNG'lere çevir ya da basit Frame/UICorner kompozisyonlarıyla çiz. Malzeme ikonları ürün görselleriyle aynı stilde.
- **Hareket:** Panel açılışı: ölçek 0,9 → 1,0 + saydamlık, 0,18 sn, `Back` easing. Bildirim (toast): yukarıdan kayarak gelir, 2,5 sn kalır. Ödül sayıları sayarak artar.

## Ekran yerleşimi (1280×720 tasarım alanı)
- **Güvenli bölgeler (dokunma):** Sol üst ~ (0,0)–(140,80) Roblox menüsü; sol alt ~ (0,480)–(320,720) joystick; sağ alt ~ (1060,500)–(1280,720) zıplama. Bu alanlara etkileşimli öğe koyma. Mobilde `GuiService:GetGuiInset()` ve `TopbarInset`'e göre kaydır.
- **Üst orta:** Coin hapı + seviye hapı (seviye numarası mor daire, unvan, XP çubuğu). Altında bildirim şeridi.
- **Sol:** Hedefler (başlık şeridi + 3 kart, her kartta ikon, metin, ilerleme çubuğu, sayaç). Mobilde katlanabilir.
- **Sağ:** Dikey menü: Butik (pembe), Defter (sarı), Ben (yeşil), Ayarlar (yuvarlak beyaz). Her düğme ≥56 px; ikon + kısa etiket.
- **Alt orta:** Çanta şeridi (koyu zemin, beyaz yuvalar, boş yuva kesik çizgili).
- **Dünya içi istemler:** Beyaz kart + koyu "E" tuşu kutusu + eylem adı (ProximityPrompt'un özel stili: `Style = Custom`).

## Ekranlar ve kaynakları
| Ekran | Dosya |
|---|---|
| Ana ekran (HUD) | `docs/arayuz/Main.*` |
| Mix paneli | `docs/arayuz/MixPanel.*` |
| Yeni keşif kartı | `docs/arayuz/Sonuc.*` |
| Kış ana ekranı ve ödül yolu | `docs/arayuz/KisHUD.*` |
| Kar Dede'ye hediye ver | `docs/arayuz/KarDedeHediye.*` |
| Kardan Kanka seviye kartı | `docs/arayuz/KardanKanka.*` |
| Butik | `docs/arayuz/Butik.*` |
| Karakter ekranı (Ben): seviye, hedefler, giyilenler, pet | `docs/arayuz/Karakter.*` |
| Keşif Defteri: bölge sekmeleri, siluetler, ipuçları, gizli kış kartı | `docs/arayuz/Defter.*` |
| Ayarlar: büyük −/+ ses satırları, efekt azaltma, tur, dil | `docs/arayuz/Ayarlar.*` |

Tasarımı olmayan ekranlar (bölge kilidi, seviye atlama, günlük hediye): aynı dille yap; planlayıcı tasarımlarını sonra ekleyebilir.

**Veri kuralı (2026-12-05):** Tasarım dosyalarındaki bütün isimler, fiyatlar ve tarifler oyunun gerçek verisinden alınır (`Catalog.luau`, `Products.luau`, `Strings.luau`). Uydurma örnek kullanılmaz. Keşif Kitabı tahtası `scripts/arayuz-defter-uret.py` ile katalogdan üretilir. Kilitli kartta siluet ya da sonucu ele veren bir ikon gösterilmez: "???" ve "? + ?" yazar.
