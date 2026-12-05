# Arayüz denetimi – G17a (2026-12-05)

Kapsam: `docs/ARAYUZ.md` kiti ve `docs/arayuz/*.png` referanslarına göre yeniden kurulan arayüz. Denetlenenler: kontrast, dokunma hedefleri ve güvenli bölgeler.

Yöntem: Bu makinede Studio cihaz emülatörü yok. Bu yüzden ekran görüntüsü alınmadı. Yerleşim, kodun kullandığı saf fonksiyonla (`Shared.UiLayout`) ölçüldü ve test edildi (`tests/uilayout.spec.luau`). Görsel kontrol Studio'da yapılmalı (en altta liste var).

## Özet
| Kontrol | Sonuç |
|---|---|
| Metin/zemin kontrastı ≥ 4,5:1 (19 eşleşme) | ✅ hepsi geçti (en düşük 4,70) |
| Dokunma hedefi ≥ 44 px (4 cihaz) | ✅ küçük telefonda en küçük hedef tam 44 px |
| Etkileşimli öğe güvenli bölgede değil | ✅ Roblox menüsü, joystick ve zıplama alanları boş |
| İstemci kodundaki her sabit boyutlu düğme ≥ 48 tasarım pikseli | ✅ statik tarama, 22 düğme büyütüldü |
| HUD öğeleri birbirinin üstüne binmiyor, ekrandan taşmıyor | ✅ |

## Ölçek kuralı
- Arayüz 800×450 tasarım pikseline göre çizilip tek bir UIScale ile ölçekleniyor.
- Dokunmatik ekranlarda ölçek 44/48'in (0,917) altına inmiyor. Böylece en küçük düğme (48 tasarım pikseli) ekranda en az 44 px kalıyor.
- Ölçek bu sınıra takılınca tuval genişliyor. HUD kenarlara bağlı olduğu için genişleyen tuvale sığıyor.

| Cihaz (mantıksal px) | Ölçek | Tuval (tasarım px) | Çanta sütunu | En küçük hedef | Menü altı / zıplama üstü | Çanta solu / joystick sağı |
|---|---|---|---|---|---|---|
| Küçük telefon 667×375 | 0,917 | 728×409 | 7 | 44 px | 282 / 284 | 200 / 182 |
| Büyük telefon 926×428 | 0,951 | 974×450 | 10 | 46 px | 304 / 312 | 252 / 243 |
| Tablet 1024×768 | 1,280 | 800×600 | 8 | 61 px | 336 / 417 | 212 / 200 |
| Masaüstü 1920×1080 | 1,600 | 1200×675 | 12 | 77 px | 336 / 469 | 320 / 300 |

**Dar marjlar:** Küçük telefonda menü sütunu zıplama alanının sadece 2 tasarım pikseli üstünde bitiyor. Bir düğme daha eklenirse test kırılır; o zaman Ayarlar sol üstteki hedeflerin yanına taşınmalı. Çanta tek sıra; sığmayan yuvalar yatay kayıyor (Büyük Çanta ile 14 yuva).

## Kontrast (WCAG oranı)
| Metin | Zemin | Oran | Nerede |
|---|---|---|---|
| Mürekkep #140B33 | Beyaz | 18,66 | kartlar, düğmeler, çanta yuvaları |
| Mürekkep | Panel zemini #F7F2FF | 16,97 | paneller |
| Mürekkep | Sarı #FFC83D | 12,07 | duyuru, sat/coin düğmeleri, kurdele |
| Mürekkep | Yeşil #4CFF8A | 14,20 | MIX!, al |
| Mürekkep | Pembe #FF8FC7 | 8,89 | Butik |
| Mürekkep | Mor #9B5CFF | 4,77 | Eşyalar ve varsayılan mor düğmeler |
| Mürekkep | Kırmızı #FF6B6B | 6,72 | kapatma X |
| Mürekkep | Epic #9B5CFF / Rare #4C8DFF / Common #9AA0B5 | 4,77 / 5,83 / 7,17 | nadirlik bandı |
| İkincil #4A3F73 | Beyaz / panel zemini | 9,33 / 8,49 | ipuçları |
| Beyaz | Mürekkep | 18,66 | hedef başlığı, istem tuşu |
| #CFC4F2 | Mürekkep | 11,40 | "1/3" sayacı |
| Beyaz | Koyu mor #7B3FE0 | 5,79 | rehber şeridi, seviye dairesi, panel kurdelesi |
| Beyaz | Koyu Rare #2F6FE0 | 4,70 | (Rare üstünde beyaz yazı gerekirse) |

**Kitten bilinçli sapmalar:**
- Kitte mor `#9B5CFF` üstünde beyaz yazı var; bu 3,91 ile sınırın altında kalıyor. Üstünde beyaz yazı olan mor yüzeylerde `#7B3FE0` kullanıldı (`Palette.purpleText`). Mor vurgular ve düğmeler kitteki renkte kaldı.
- Kırmızı kapatma düğmesinde beyaz X 2,78'de kalıyordu; X mürekkep renginde.
- Eski arayüzün açık panellerdeki altın yazıları okunmuyordu; bunlar koyu mor (`purpleText`) yapıldı. Değişenler: sonuç kartının "Yeni keşif" satırı, seviye paneli başlığı, butik fiyatları.

Dünya üstündeki yazılar beyaz ve mürekkep konturlu (`UiKit.worldText`); gökyüzü, çimen ve gece zemininde okunuyor. Bunlar: durum satırı, geri sayım, "+1" uçuşları.

## Dokunma hedefleri
- Statik tarama `Ui.button`, `UiKit.button` ve `Ui.make("TextButton"/"ImageButton")` çağrılarının hepsini sabit boyutlarıyla buldu. 22 düğme 48 tasarım pikselinin altındaydı ve büyütüldü:
  - Panel kapatma düğmeleri 44 → 48.
  - XP çubuğu 26 → seviye hapı 48.
  - Hedef başlığı 32 → 48 (görünen şerit 34, dokunma alanı 48).
  - Satır düğmeleri (al, sat, giy) 40 → 48.
  - Butik sekmeleri 38 → 48 ve "Dene" 28 → 48. Butik kartları 170 → 186 boyunda.
- Dünya içi istemler (Kit kartı) ekranda 52 px yüksek. Dokunmatikte kartın tamamı düğme.
- Ölçeğe bağlı (yüzdeli) düğmeler taramaya girmiyor. Bunların hepsi 48 tasarım pikselinden yüksek satırların içinde.

## Güvenli bölgeler
Kitteki alanlar tuvale oranlanarak kullanıldı:
- Sol üst 140×80: Roblox menüsü.
- Sol alt 320×240: joystick.
- Sağ alt 220×220: zıplama.

Etkileşimli HUD öğelerinin hiçbiri bu alanlara girmiyor (test):
- Seviye hapı, hedef başlığı, 5 menü düğmesi ve çanta yuvaları.
- Hedefler, Roblox menüsünün altından başlıyor.
- Çanta, joystick ile zıplama alanının arasındaki boşluğa ortalanıyor.

## Uygulanan kit parçaları (`src/client/UiKit.luau`)
- **Ortak parçalar:**
  - Mürekkep kontur.
  - Sert gölge: düğmenin alt 4 pikseli mürekkep renginde çiziliyor (UIGradient). Roblox'ta alt öğe hep üste çizildiği için gölge ayrı bir çerçeve olamıyor.
  - Basma animasyonu: düğme 0,08 sn'de gölgeye iniyor.
  - Hap gösterge, ilerleme çubuğu, ikon kutusu, panel kurdelesi.
  - Panel açılışı: 0,9 → 1, 0,18 sn, Back easing.
- **Ekranlar:**
  - Ana ekran: coin ve seviye hapı, mor rehber şeridi, sol hedef kartları, sağ menü (Butik, Defter, Ben, Eşyalar, Ayarlar), mürekkep zeminli tek sıra çanta.
  - Mix Bilgisayarı paneli: kurdele, A + B = ?, ipucu satırı ("Bu ikili henüz denenmedi"), büyük yeşil MIX!.
  - Keşif kartı: beyaz kart, yuvarlak model penceresi, nadirlik hapı, sarı "YENİ KEŞİF!" kurdelesi.
  - Dünya içi istemler: beyaz kart ve "E" tuş kutusu (`Client.PromptView`).
- **Tasarımı olmayan ekranlar:** Butik, karakter, defter, ayarlar, seviye paneli, bildirimler. Aynı palete, kontura, gölgeye ve açılış animasyonuna geçti; yerleşimleri değişmedi.

## Sonradan gelen tasarımlar (Butik, Karakter, Defter, Ayarlar)
- **Ayarlar (Ayarlar.png):** "Ses" bölümünde Müzik/Ortam/Efektler satırları var; her satırda 48 px'lik −/+ düğmeleri (%5 adım), renkli çubuk ve topuz, değer. "Oyun" bölümünde efekt azaltma anahtarı var; kartın tamamı düğme. Altta sarı "Turu tekrar izle" ve bilgi amaçlı "Dil: Türkçe (otomatik)" (dil Roblox'tan geliyor, seçilemiyor).
- **Defter (Defter.png):** Krem sayfa, sarı kurdele, üç sekme (Tarifler, Harita, Shiny), sağda "12 / 41 tarif (%29)" ve çubuk. Tarif kartlarında yuvarlak resim (model, siluet ya da kesik "?"), ad ve nadirlik hapı; bilinmeyenlerde "???" ve "? + ?". Shiny'si bulunan kartın üst kenarında sarı "✨ Shiny" etiketi var.
  - Gizli kış kartı G18j'de eklenecek.
- **Butik (Butik.png):** Pembe kurdele, solda dikey sekmeler (açık olan mor, Ekstralar sarı), sağda kart ızgarası, altta "sadece görünüş" notu.
  - Ekstralar kartları tek sütunda; 304 px'lik iç tasarımları korundu.
- **Ben (Karakter.png):** Koyu sahnede dönen avatar ve çevresinde yuvalar. Sağ üstte Mixer Seviyesi kartı (sarı seviye dairesi, unvan, XP çubuğu, sonraki seviye). Ortada seçili eşyanın bilgisi ve düğmeleri. Altta üç kutucuk: keşif, açık bölge, çanta yuvası.
  - **Sapma:** Hedef listesi bu ekranda yok; HUD'da zaten görünüyor ve hedefler kendiliğinden ödeniyor. Tasarımdaki "Al: +50" düğmesi bu yüzden gerekmedi.

## Açık kalanlar
1. **İkonlar:** Kit "emoji yok, PNG ya da şekil" diyor. Coin ikonu şekillerle çizildi. Menü, hedef ve malzeme ikonları hâlâ emoji, çünkü yüklenmiş ikon görseli yok. Kitteki SVG'lerden PNG üretilip yüklenince `UiKit.iconBox` ve menü düğmeleri görsele geçirilebilir.
2. **Keşif kartı yerleşimi:** Kitteki kart dikey (Sonuc.png). Bizdeki yatay kaldı (model solda); renkler, kurdele ve hap kite uyuyor. Ödül çipleri (+coin, +XP, n/30) ve "Hemen giy / Tamam" düğme çifti ileride eklenebilir.
3. **Mix paneli ve çanta:** Kitte çanta panelin içinde. Bizde panel HUD çantasının hemen üstünde açılıyor ve malzemeler o çantadan seçiliyor; aynı iş, ikinci bir çanta yok.
4. **XP hapı ile billboard:** Kit hapları üst ortaya koyuyor; eski bir kararla billboard için üst %3–19 boş bırakılmıştı. Kite uyuldu: haplar ekranın en üst ~%12'sinde ve küçük. Studio'da billboard başlığını kapatıyor mu, bakılmalı.

## Studio'da kontrol (Device emulator)
1. iPhone SE (küçük), iPhone 14 Pro Max (büyük), iPad (tablet) görünümlerinde:
   - Menü sütunu zıplama düğmesine değmemeli.
   - Çanta joystick'e değmemeli.
   - Hedefler sol üstteki Roblox menüsünün altında başlamalı.
2. Düğmeye basınca gölgeye inip geri çıkıyor mu? Panel açılırken küçük bir "zıplama" var mı?
3. Kazanın yanında beyaz "E Karıştır" kartı görünüyor mu? Telefonda karta dokununca çalışıyor mu?
4. Seviye hapına dokununca seviye paneli açılıyor mu? Hedef başlığına dokununca liste katlanıyor mu?
