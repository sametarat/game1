# Harita Test Raporu

## Tur 1 – G10

**Tarih:** 2026-12-05
**İncelenen:** `src/shared/MapLayout.luau`, `src/shared/Spawns.luau`, `src/server/MapBuilder.luau`, `src/server/World.luau`, `src/client/Effects.luau` (kazan ışığı/parçacıklar), `default.project.json` (Lighting), `docs/GORSEL.md`, `docs/TASARIM.md`. Çalışma ağacındaki commit'lenmemiş G10 değişiklikleri dahil.
**Testler:** `lune run tests/run` → **85 geçti, 0 kaldı**. `Map layout` grubundaki 13 testin hepsi geçti.
**Varsayım:** `ReplicatedStorage.Assets.Models` boş, yani her yerde yedek Part'lar kullanılıyor.

### Özet

| # | Kontrol | Sonuç |
|---|---|---|
| 1 | Doğma noktasından kazan görünüyor, mesafe 25–45 | GEÇTİ |
| 2 | Kazandan bölgelere yürüme mesafesi | GEÇTİ |
| 3 | Malzeme noktaları ≥ 15 stud, yol/obje içinde değil | GEÇTİ |
| 4 | Her şey ada içinde, kenarda çit var | GEÇTİ |
| 5 | Etiketler/ikonlar üst üste binmiyor | **SORUN** |
| 6 | Parlaklık (Neon, Bloom, PointLight, büyük açık yüzeyler) | GEÇTİ |
| 7 | Performans (parça, parçacık, şeffaf parça) | GEÇTİ |
| 8 | Bölgeler rengi ve silueti ile ayırt ediliyor | **SORUN** |

### Ölçümler

1. **Doğma noktası → kazan:** Doğma noktası (0, 34), kazan (0, 0), aralarında 34 stud var. SpawnLocation kazana bakıyor. Aradaki tek obje Pazar yolunun fenerleri; (±6, 36) noktalarında, görüş hattının dışında kalıyorlar. Kazan etiketi `AlwaysOnTop`.
2. **Yürüme:** Bölge merkezleri 78 stud uzakta. Oyuncu kazanın yanında (~8 stud) durduğu için yürüme ~70 stud, yani ~4,4 sn. En uzak malzeme noktası merkezden 94,5 stud: yürüme ~86 stud, ~5,4 sn. Dükkân tezgâhı 102 stud: yürüme ~92 stud, ~5,8 sn. Hepsi ≤ 6 sn.
3. **Malzeme noktaları:** 23 yuva var. En yakın iki nokta arası 16,1 stud. Bir noktanın herhangi bir engel kenarına en kısa uzaklığı 7,5 stud. Hiçbiri yolda değil (test). MapBuilder'daki yedek parçaların gerçek yarıçapı, footprint değerlerini aşmıyor. Rock yedeğinin köşegeni 3,0 / footprint 2,5 ama hiçbir noktaya yakın değil.
4. **Sınırlar:** Tüm engeller, noktalar ve bölgeler `FENCE_RADIUS − 1` içinde (test). Kenar ağaçları en fazla 114 stud'a, dükkân footprint'i 112,8 stud'a uzanıyor. Çit 40 parçadan oluşuyor ve boşluksuz; parçalar 20,1 stud, kiriş 19,8 stud. Not: çit 2,5 stud yüksekliğinde, zıplayarak aşılabiliyor. Bunun arkasında 4 stud'luk kenar var. Düşen oyuncu varsayılan FallenPartsDestroyHeight ile ölüp doğma noktasına dönüyor. Kaza ile yürüyerek düşmek engelleniyor, bu yüzden kabul edilebilir.
6. **Parlaklık:** Bloom Intensity 0,3 ve Threshold 2, kurala uygun. PointLight'lar: fener 1,2, mantar 1,0, lav havuzu 1,5, meşale 1,2. Kazan ışığı (istemci) en fazla 2 ve Range 22. Hepsi ≤ 2. Neon yalnızca küçük vurgularda kullanılıyor: fener başı (1,6 stud top) ve 8 rün diski (r = 1,4). Parçacık LightEmission değerleri ≤ 0,4. En açık renkli büyük yüzey Buz zemini (185, 210, 232, Snow, r = 28). Studio'da parlama görülürse bir ton koyulaştırılmalı, örneğin {165, 195, 222}.
7. **Performans (model yokken):**
   - Ada: üst 1 + kaya 2 + şelale 4 + adacık 8 + bulut 4 + çit 40 = 59
   - Meydan: zemin 1 + rün 8 + meşale 8 + kazan 2 = 19
   - Bölgeler: zemin 4 + etiket taşıyıcı 4 (görünmez) + yol 4 = 12
   - Dekor: bölge objeleri 14 + fener 12×2 + mantar 4×2 + ağaç 12×2 + kaya 4 = 74
   - Dükkân 5, geçici pano 2, SpawnLocation 1
   - **Statik toplam 172.** Malzeme topları en fazla 23 olunca **toplam 195** (hedef < 800).
   - Parçacık/efekt: sunucuda Fire ×4 ve Sparkles ×1; istemcide kazanda 4 ParticleEmitter (bubbles, steam, confetti, flash).
   - Yarı saydam parçalar: şelale 4 + buz kristali 4 + bulut 4 + SpawnLocation 1 = 13.

### Bulunan sorunlar (önem sırasına göre)

1. **[Orta] Pazar bölgesinde etiketler çakışıyor (kontrol 5).**
   - Pazar'ın merkez yuvası `MARKET_SPAWN_SLOTS {0, 2}` bölge tabelasının sadece 2 stud önünde. Tabela y = 9'da, 7,5–10,5 aralığını kaplıyor. Malzemenin NameTag'i y ≈ 7,3'te ve 30 px yüksekliğinde; telefonda 22 stud'dan bakınca ~2,4 stud tutuyor (6,1–8,5). Bu yüzden isim tabelaya biniyor.
   - Meydandan güneye bakınca "Market Corner" tabelası (z = 78, açısal 0,036–0,079 rad) "🛒 SHOP" etiketinin üst kısmını kapatıyor (z = 102, 0,021–0,048 rad).
   - Küçük ek: Her noktada NameTag ile ikon arasında telefonda 22 stud'dan bakınca ~0,5 stud bindirme var. İkonun üstü 6,65, NameTag'in altı ~6,1.
2. **[Orta] Pazar zemini yollar ve meydanla aynı görünüyor (kontrol 8).** Pazar zemini (210, 192, 160) Cobblestone. Yollar (196, 180, 155) Cobblestone, meydan (205, 190, 165). Renk farkı < 15 ve doku aynı, bu yüzden Pazar bölgesi yoldan ayırt edilemiyor. Diğer üç bölge farklı: Lav koyu kırmızı Basalt, Buz açık mavi Snow, Atölye kahverengi WoodPlanks. Siluetler de farklı: alçak lav kayası, uzun kristal, kasa, dikey boru. Pazar'ın asıl siluet farkı dükkân binası olacak (G10d, bekliyor).
3. **[Düşük, belge] Belgeler kodla uyuşmuyor.**
   - `docs/TASARIM.md` "Harita" bölümü hâlâ eski değerleri yazıyor: yarıçap 100, bölgeler 62 stud, iki şelale, pano kuzeybatıda, ~110 parça, Bloom 0,6 / 1,5.
   - `docs/GORSEL.md` §1'de Bloom 0,6 / 1,5 yazıyor; §5 ve kod 0,3 / 2 kullanıyor.
   - `MapBuilder.luau` başlık yorumunda "about 110 static parts" yazıyor, gerçek sayı 172.

### Önerilen düzeltmeler

| Sorun | Dosya | Değişiklik |
|---|---|---|
| 1 | `src/server/MapBuilder.luau`, `buildZonesAndPaths` | Bölge tabelası `Position = Vector3.new(cx, 9, cz)` → `Vector3.new(cx, 12, cz)`. Tabela 10,5–13,5 aralığına çıkar. NameTag'den ve SHOP etiketinden ayrılır (meydandan 0,079–0,121 rad); kazan etiketiyle de çakışmaz. |
| 1 (ek) | `src/server/World.luau`, `createSpawn` | NameTag `StudsOffset` 5,6 → 6,4 (`makeBillboard(part, "NameTag", …, 6.4, 22)`). |
| 2 | `src/shared/MapLayout.luau`, `Zones[3]` (Market) | `floorColor = { 210, 192, 160 }` → `{ 222, 150, 112 }` (sıcak kiremit), `floorMaterial = "Cobblestone"` → `"Pavement"`. Değişince `docs/TASARIM.md` güncellenmeli. |
| 3 | `docs/TASARIM.md` (Harita ve Işık satırları), `docs/GORSEL.md` §1, `MapBuilder.luau` başlık yorumu | Değerler 130 / 126 / 22 / 78 / 28, 4 şelale, ~170 statik parça ve Bloom 0,3 / 2 olarak güncellenmeli. |

### Bekliyor (sorun sayılmadı)

- **G10b – Dev keşif billboard'u:** Yeri (0, −32) olarak ayrıldı, testleri geçiyor.
  - Henüz kurulmadı; geçici `DiscoveryBoard` (−14, −14) noktasında duruyor.
  - Geçici pano, güneybatı meşalesiyle (−13,4, −13,4) iç içe; arada 0,8 stud var. G10b panoyu kaldırınca bu çakışma kendiliğinden çözülür.
  - G10b için not: Kazanın `AlwaysOnTop` etiketi y 10–14'te. Doğma noktasından bakınca 0,147–0,265 rad aralığını kaplıyor. Billboard ekranı 0,106–0,318 rad aralığında olacak, yani etiket ekranın alt yarısını örter. G10b yapılırken kazan etiketi alçaltılmalı ya da `AlwaysOnTop` yalnızca uzaktayken açık olmalı.
- **G10f – Mix bilgisayarı:** Yeri (0, 12) olarak ayrıldı, henüz kurulmadı.
- **G10d – Yeni dükkân binası:** `SHOP_LOCAL {0, 24}` ve `SHOP_SIZE 18×12` ayrıldı. Şimdilik 8 stud'luk tezgâh ve tente (5 parça) duruyor.

## Tur 2 – G10 (G10b–G10k sonrası)

**Tarih:** 2026-12-05
**İncelenen:** `src/shared/MapLayout.luau`, `src/shared/ZoneSky.luau`, `src/shared/Shapes.luau`, `src/server/MapBuilder.luau` (dükkân, bilgisayar, billboard, gökyüzü işaretleri), `src/server/World.luau`, `src/server/EggService.luau`, `src/server/EggHunt.luau`, `src/client/BillboardView.luau`, `src/client/Effects.luau`, `src/client/Cinematic.luau`, `src/client/SkyController.luau`, `src/client/EggHunt.luau`, `src/client/Ui.luau`, `default.project.json` (Lighting), `docs/GORSEL.md`, `docs/TASARIM.md`.
**Testler:** `lune run tests/run` → **128 geçti, 0 kaldı**. `Map layout` 13/13, `EggHunt` 8/8, `ZoneSky` 7/7 geçti.
**Yöntem:** Studio açılamadığı için statik inceleme yapıldı. Geometri Lune betikleriyle hesaplandı: görüş hattı, ekran izdüşümü (dikey FOV 70, telefon yatay 390 pt), mesafeler.
**Satır numaraları:** `HEAD` (8292c6b) sürümüne göre verildi. İnceleme sırasında çalışma ağacında `MapBuilder.luau`'ya commit'lenmemiş bir değişiklik geldi: `FenceGuard`, 40 görünmez parça, satır 318. Bu değişiklik 318'den sonraki satırları +9 kaydırıyor ve statik parça sayısını ≈405'e çıkarıyor; sayı hâlâ < 800.
**Varsayımlar:**
- Kamera, oyuncunun 12,5 stud arkasında ve yaklaşık 15° yukarıda duruyor.
- Doğma kamerası (0, 8,2, 46) noktasında.
- Meydan kamerası (0, 9–10, 20–32) aralığında.
- `Assets.Models` boş, yani her yerde yedek Part'lar kullanılıyor.

### Tur 1 sorunlarının durumu

| Tur 1 | Durum |
|---|---|
| 1 Pazar etiket çakışması | **TAMAM.** Bölge tabelası y = 12'de (`MapBuilder.luau:501`), NameTag ofseti 6,4 (`World.luau:122`). |
| 2 Pazar zemini yolla aynı | **TAMAM.** Pazar artık pembe Pavement Oyuncak Pazarı (`MapLayout.luau:47-48`) ve büyücü dükkânıyla belirgin bir siluete sahip. |
| 3 Belge uyumsuzluğu | **Kısmen.** Bloom değerleri düzeldi. Parça sayısı yine eskidi: `TASARIM.md:61` ve `MapBuilder.luau:5` "≈170" diyor, gerçek sayı ≈365 (aşağıda). |
| Bekleyen: kazan etiketi billboard'u örtüyor | **Kısmen.** `AlwaysOnTop` kaldırılmış ama etiket hâlâ billboard'un alt satırlarını örtüyor (Bulgu 6). |

### Özet

| # | Kontrol | Sonuç |
|---|---|---|
| 1 | Doğma noktasından kazan görünüyor, 25–45 stud | GEÇTİ (34 stud) |
| 2 | Kazandan bölgelere yürüme | GEÇTİ (en uzak yumurta noktası 93 stud, ~5,4 sn) |
| 3 | Malzeme noktaları ≥ 15 stud, yol/obje içinde değil | GEÇTİ |
| 4 | Her şey ada içinde, kenarda çit var | GEÇTİ |
| 5 | Etiketler/ikonlar üst üste binmiyor | **SORUN** (fiyat etiketleri, kazan etiketi ↔ billboard) |
| 6 | Parlaklık (Neon, Bloom, PointLight) | GEÇTİ |
| 7 | Performans (< 800 parça) | GEÇTİ (≈365 statik, malzemelerle ≈560) |
| 8 | Bölgeler renk ve siluetle ayrılıyor | GEÇTİ |
| 9 | Dev billboard doğma noktasından ve kazandan okunuyor | **SORUN** (yazı en fazla 1,17 stud) |
| 10 | Patlama/açılışta aşırı parlama | **GEÇTİ** (ayrıntı aşağıda) |
| 11 | Sinematik kamera kadrajı | **SORUN** (sonuç billboard'daki avatarın tam önünde) |
| 12 | Bölge gökyüzleri: okunabilirlik ve parlaklık; gökyüzü işaretleri | **SORUN** (gökkuşağı bantları ince; Slime Lab güneş batmış saatte) + öneriler |
| 13 | Gizemli Yumurta saklanma noktaları | **SORUN** (iki oyuncunun yumurtası aynı noktaya düşebiliyor) + Ball şekli |

### Ölçümler

**9 – Billboard okunabilirliği**
- Ekranın kendisi yeterince büyük. 26×14 stud'luk ekran doğma kamerasından 79 stud uzakta ve yatay görüşün ~%18'ini kaplıyor. Önünü kapatan uzun obje yok (test de bunu doğruluyor).
- Asıl sorun yazılar. `BillboardView` bütün yazıları `Ui.label` ile kuruyor. `Ui.label` her etikete `UITextSizeConstraint MaxTextSize = 28` ekliyor (`Ui.luau:78`). SurfaceGui 24 px/stud olduğu için hiçbir yazı **1,17 stud**'dan yüksek olamıyor. Başlık kutusu 82 px (3,4 stud) olduğu hâlde yazı 28 px'te kalıyor.

| Konum | Uzaklık | Başlık/alt satır (1,17 stud) | Liste satırı (0,9 stud) | 10 pt için gereken |
|---|---|---|---|---|
| Doğma kamerası | 79 | 4,1 pt | 3,2 pt | 2,8 stud |
| Meydan (z = 20) | 65 | 5,0 pt | 3,9 pt | 2,3 stud |
| Kazan yanı | 54 | 6,1 pt | 4,7 pt | 1,9 stud |
| Sinematik (FOV 60) | 56–63 | ~6,6 pt | ~5 pt | – |

- Sonuç: Avatar resmi ve kartın rengi görünüyor ama **hiçbir konumdan yazı okunmuyor**. Alt satır ("🐱 discovered Astro Kitty!") genişliğe sığmak için ayrıca küçülüyor (~1,1 stud).

**10 – Patlama/açılış parlaklığı (ayrıca istendi): GEÇTİ**

| Değer | Kural | Durum |
|---|---|---|
| Parçacık LightEmission | ≤ 0,5 | Konfeti 0,2, flaş 0,4, kabarcık 0,3 (`Effects.luau:96,126,138`); yumurta izi 0,4, ışın 0,3 |
| Kazan ışığı | ≤ 2 | En fazla 2 (`MAX_LIGHT`) |
| Kaide ışığı | ≤ 2 | 1 (`Effects.luau:375`) |
| Yumurta ışığı | ≤ 2 | 1 |
| Ekran flaşı | ColorCorrection Brightness ≤ 0,1 ve ≤ 0,2 sn | +0,08, 0,2 sn'de sıfıra iner (`Effects.luau:309-323`) |

- Flaş yalnız yerel oyuncunun kendi sonucunda tetikleniyor; başkalarının karışımında çalışmıyor. Konfeti 30 parçacık; beyaz patlama yok.
- Küçük kusur: Yumurta kırılınca konfeti ve flaş yumurtada değil kazanda çıkıyor (Bulgu 8).

**11 – Sinematik kadraj**
- `CINEMATIC_CAMERA` konumu (10, 9, 26), baktığı nokta (0, 12, −14), FOV 60. 16:9 ekranda normalize koordinatlar:
  - Kaidedeki sonuç (0, 16,1, 0): x −0,12, y 0,31
  - Billboard: x −0,13…0,30, y −0,04…0,40
  - Mix Bilgisayarı: x −0,4…−0,5, y −0,2…−0,4. Sol altta kalıyor, ikisinin de önünü kesmiyor.
  - KD meşalesinin alevi billboard'un sağ alt köşesine ve sağ ayağına değiyor (x 0,33, y −0,03).
- Sonucun izdüşümü billboard düzleminde (−12,3, 24,8) noktasına düşüyor; bu, ekranın sol üst köşesi. Ölçek 2,23 olduğu için 3,2 stud'luk bir evcil hayvan billboard'da ~7 stud'luk alan kaplıyor. Spotlight avatarı da tam bu bölgede: merkezi x −0,06, y 0,23 ve ~6,9 stud. Yani yeni keşifte oyuncunun avatarı ve adının başı, kendi sonucunun arkasında kalıyor.
- `tests/map.spec.luau:186` sonucun tepesini `PLAZA_HEIGHT + 9 = 10,5` alıyor. Gerçek değer 14,5–17,7: sıvı 7,5 + kaide 6 + 2,6 (`Effects.luau:411-413`). Bu yüzden test bu çakışmayı göremiyor.

**12 – Gökyüzü**
- Hiçbir tema Brightness, Exposure veya Bloom değiştirmiyor. Tint ≤ 255, Saturation ≤ 0,2. **Parlaklık sınırı aşılmıyor.**
- Tabela, billboard ve etiketlerin hepsi `LightInfluence = 0`, beyaz yazı ve kontur kullanıyor. Her temada okunur kalıyorlar.
- Slime Lab ClockTime 18,3: Roblox'ta güneş 18:00'de batıyor, bu saatte ~4° ufkun altında. Doğrudan güneş ışığı kalmıyor, sahne ay ışığına geçiyor. Koyu mor Slate zeminde (105, 90, 135) malzemeler belirgin şekilde kararır (Bulgu 5). Volkan 17,4 (alçak güneş) kabul edilebilir.
- Gökyüzü işaretlerinin meydan kamerasından yükseklik açıları (varsayılan kamera eğimiyle ekranın üst kenarı ~+15…20°):

| İşaret | Açı | Görünürlük |
|---|---|---|
| Gökkuşağı tepesi | 10–13° | Görünür |
| Balon | 13–18,5° | Üst kenarda |
| Aurora | 18,8–22,3° | Çoğu zaman kadraj dışında |
| Duman | 14–31° | Görünür |

- Duman sütununun alt iki topu meydandan ve doğma noktasından tam billboard'un arkasına düşüyor (izdüşüm y 20–29, ekran 12–26). Bu yüzden duman billboard'dan çıkıyormuş gibi görünüyor.
- Okyanus gökkuşağı ve diğer işaretler hiçbir tabelanın önünü kapatmıyor. Okyanus tabelası, kemerin ayakları ile tepesi arasındaki boşlukta kalıyor.

**13 – Yumurta noktaları** (4 bölge × 5 = 20 nokta)
- Hepsi bölge zemininde: merkezden en fazla 25,5 stud. Zemin yarıçapı 28, yumurtanın kenarı ≤ 27.
- Hiçbiri yolda değil.
- En yakın engel kenarı ≥ 6,5 stud.
- Dükkân vitrinine ≥ 9,9 stud. Footprint'te olmayan fıçı, saksı ve kapı fenerlerine ≥ 12,5 stud.
- En yakın malzeme yuvası ≥ 8,1 stud.
- Noktalar arası ≥ 10 stud (test).
- Yumurtanın altı y 0,2, yani zeminde oturuyor. Üstünde obje yok. Volkan noktası 5 (0, −64), görünmez kıvılcım kaynağının (30×1×30, CanCollide/CanQuery kapalı) içinde kalıyor. Bunun oyuna etkisi yok.
- Uzaklık: Kazana 63–93 stud, yürüyerek en fazla ~5,4 sn.
- Uzaktan görünürlük: 3,8 stud'luk yumurta 60 stud'dan 17,6 pt, 90 stud'dan 11,8 pt. 90 stud'luk ışık sütunu 90 stud'dan ~6 pt genişliğinde görünüyor; 60 sn sonra iki katına çıkıyor. Yeterli.

**7 – Performans (model yokken)**

| Grup | Parça |
|---|---|
| Ada | 59 |
| Meydan | 19 |
| Bölge/yol | 12 |
| Dekor | 90 |
| Dükkân | 129 (bina 33 + tezgâh 1 + satıcı ~18 + 2 masa + 10 vitrin modeli 65 + 10 çapa) |
| Billboard | 4 |
| Bilgisayar | 9 |
| Gökyüzü | 41 |
| SpawnLocation | 1 |
| **Statik toplam** | **≈365** |

- 23 malzeme noktası × (çapa + gölge + ortalama 6,5 parça) ≈ 196. **Toplam ≈ 560 < 800.**
- Yarı saydam görünür parça 13'ten **≈50**'ye çıktı. Yeni olanlar: gökkuşağı 18, aurora 12, duman 5, slime fıçısı 4, vitrin camı 2. Mobilde overdraw'ın asıl kaynağı büyük aurora (14×23) ve duman topları.
- Parçacık kaynakları: Fire ×4, Sparkles ×1, volkan kıvılcımı ×1 (Rate 3), kazanda 4 yayıcı. Yumurta izi ve ışını yalnız sahibinde.
- Yeni Neon yüzeyler: dükkân lambası (1 stud), bilgisayar düğmeleri ve anten ucu (0,5 stud). Hepsi küçük vurgu.
- Yeni PointLight'lar: dükkân 1,5, kaide 1, yumurta 1. Hepsi ≤ 2.

### Bulunan sorunlar (önem sırasına göre)

1. **SORUN [Yüksek] – Dev billboard'un yazıları hiçbir yerden okunmuyor (kontrol 9).**
   - Yer: `src/client/BillboardView.luau:66-80` (başlık/alt satır) ve `:95-113` (listeler). Kaynağı `src/client/Ui.luau:78` (`MaxTextSize` varsayılanı 28).
   - Bütün yazılar ≤ 1,17 stud, telefonda 4–6 pt.
   - **Düzeltme:**
     - Başlık için `Ui.label({... MaxTextSize = 90 })` (3,4 stud).
     - Alt satır için `MaxTextSize = 80`. Alt satırı kısaltın: yalnız `"{icon} {result}"`. Ya da iki satıra bölün (`TextWrapped = true`, kutu yüksekliği 0,45).
     - Listeleri büyütün: `DiscoveryFeed.RECENT_COUNT` 5 → 3. Satır yüksekliği `0.064` → `0.11`, aralık `0.062` → `0.11`, `MaxTextSize = 48` (2 stud). Başlıklar için `MaxTextSize = 34`.
     - Bu değerlerle başlık doğma noktasından ~12 pt, liste meydandan ~8–9 pt ve kazan yanından ~10 pt olur.
2. **SORUN [Orta] – Sinematik karede sonuç, billboard'daki avatarın önünde (kontrol 11).**
   - Yer: `src/shared/MapLayout.luau:150`.
   - **Düzeltme:** `CINEMATIC_CAMERA = { position = { 10, 24, 26 }, lookAt = { 0, 13, -14 }, fov = 60 }`. Hesap sonuçları:
     - Sonuç (14,5–17,7) billboard düzleminde y 2,8–9,9'a, yani ekranın altına düşüyor.
     - Kazan merkezi eksenden 21°, billboard 17–18°. Testteki 25° sınırının içinde.
     - Meşale alevi billboard'un altında kalıyor (normalize y −0,13; billboard alt kenarı 0,08).
     - xz konumu aynı olduğu için engel testi değişmez.
   - Testi de düzeltin (`tests/map.spec.luau:186`): `resultTop = { 0, MapLayout.PLAZA_HEIGHT + 6 + 6 + 2.6 + 1.6, 0 }` olsun. Ayrıca "sonucun billboard düzlemindeki izdüşümü `BILLBOARD_BOTTOM`'un altında" diye bir kontrol eklensin.
   - Not: "?" işareti (`AlwaysOnTop`) yeni açıda 0,6 sn boyunca billboard'un alt kenarına değiyor; bu kabul edilebilir.
3. **SORUN [Orta] – Okyanus gökkuşağı bantları yan yatmış: 2 stud'luk ince çizgiler, aralarında 4 stud boşluk (kontrol 12).**
   - Yer: `src/server/MapBuilder.luau:1008-1009`.
   - `CFrame.lookAt(position, position + tangent, Vector3.new(dx, 0, dz))` parçanın Y eksenini (6 stud) bakış yönüne, yani derinliğe çeviriyor. Kemerin düzlemindeki radyal kalınlık X ekseninde kalıyor ve 2 stud. 212 stud'dan bu ~0,5°, yani ~3 pt'lik çizgiler demek.
   - **Düzeltme:** `Size = Vector3.new(6, 2, length)`: 6 stud radyal, 2 stud derinlik. Bantlar 60/66/72 yarıçaplarında boşluksuz birleşir. İstenirse `Transparency` 0,2 → 0 yapılabilir (yarı saydam parça sayısı 18 azalır).
4. **SORUN [Orta] – İki oyuncunun yumurtası aynı noktaya düşebiliyor (kontrol 13).**
   - Yer: `src/server/EggHunt.luau:53-61` (`pickSpot`), `src/server/PlayerData.luau:264` ve `src/server/EggService.luau:291-315`.
   - Nokta, doluluğa bakılmadan rastgele seçiliyor. Aynı malzeme bölgesine giden iki yumurtanın aynı noktaya düşme olasılığı 1/5. Sonuç: iki çarpışan top iç içe geçiyor, etiketler üst üste biniyor, "Kır!" istemleri karışıyor.
   - **Düzeltme:**
     - `EggHunt.pickSpot(recipeKey, rollZone, rollSpot, taken: { [string]: boolean }?)` dolu bir `"zone:spot"` gelirse sıradaki boş noktaya geçsin. Bölgede boş nokta yoksa diğer malzeme bölgesine geçsin.
     - `EggService` dolu noktaları versin. Tekrar girişte de `EggService.place` dolu noktayı en yakın boş noktaya kaydırsın.
     - `egg.spec`'e "iki yumurta aynı noktaya düşmez" testi eklensin.
5. **SORUN [Orta, Studio'da doğrulanmalı] – Slime Lab teması güneş battıktan sonraki saatte (kontrol 12).**
   - Yer: `src/shared/ZoneSky.luau:76`. ClockTime 18,3'te doğrudan güneş yok, mor-koyu zeminde malzemeler kararıyor.
   - **Düzeltme:** `clockTime = 17.8` yapılsın. Gökyüzü yine alacakaranlık rengi olur (Atmosphere ve tint aynı kalır), güneş ufkun hemen üstünde kalır. `tests/zonesky.spec.luau:89` sınırı `<= 18.5` → `<= 17.9` yapılsın. Yıldız istenirse Sky `StarCount` zaten 1500.
6. **SORUN [Orta] – Fiyat etiketleri ve kazan etiketi üst üste biniyor (kontrol 5).**
   - **a) Vitrin fiyat etiketleri** (`MapBuilder.luau:804` ve `:823`):
     - Ön sıradaki köşe noktaları (±1,3, −1,3) ile arka sıradakiler (±1,3, +1,3) önden bakınca aynı x'te ve aynı yükseklikte (y 4,4).
     - Arka etiket, öndekinin arkasında kalıyor.
     - Ortadaki etiket (2,4 stud) yanlardakilerle 1,1 stud çakışıyor.
     - **Düzeltme:** `tag.StudsOffset = Vector3.new(0, if s[2] > 0 then 3.3 elseif s[2] == 0 then 2.3 else 1.3, 0)`. Ön, orta ve arka sıra 1 stud arayla basamaklanır.
   - **b) Kazan etiketi** (`MapBuilder.luau:479`, boyut 14×3,5, y 7,75–11,25):
     - Doğma kamerasından billboard düzleminde y 13,4'e kadar örtüyor. Bu, son iki liste satırı demek (12–13,7). Göz yüksekliği 7–9,5 arasında bu değer 12,5–14,2.
     - **Düzeltme:** `billboard(body, "world.cauldron", UDim2.fromScale(10, 2.4), 3.6, 300)`. Etiket y 6,9–9,3 aralığına iner ve billboard düzleminde en fazla y 10,8'e ulaşır (< 12).
     - Not: Volkan bölge tabelası, doğma noktasından tam kazan etiketinin arkasında kalıyor. Meydana bir adım atınca billboard'un altında görünüyor. Kabul edilebilir.
7. **SORUN [Orta, Studio'da doğrulanmalı] – `PartType.Ball` parçaları tek tip boyuta zorlanıyor; elips olarak tasarlananlar küre oluyor.**
   - Roblox'ta Ball şeklinin X/Y/Z boyutu her zaman eşittir; elips için SpecialMesh (Sphere) gerekir. Etkilenenler:
     - Gizemli Yumurta 3×3,8×3 (`EggService.luau:295-296`) ve uçan yumurta 2,4×3×2,4 (`Effects.luau:194-195`). Yumurta yerine top görünür.
     - Bulutlar 34×12×24 (`MapBuilder.luau:384`). Çok küçülür ya da şişer.
     - Mantar şapkası 3×1,6×3 (`:149`), adacık kayaları (`:370`), duman topları (`:1024`), balon 16×18×16 (`:1094`), çiçekler (`:605`).
     - `Shapes.luau`'daki 40 Ball parçasının 37'si: yassı gözler, roket burnu vb. Bunlar G10c şekillerinin tanınırlığını bozar.
   - **Düzeltme:**
     - Bu parçalarda `Shape = Block` bırakılsın ve `SpecialMesh { MeshType = Sphere }` eklensin. Mesh parça boyutuna göre ölçeklenir.
     - `Models.buildParts` (`Models.luau:53-57`) için de `Ball` ve boyutlar eşit değilse aynısı yapılsın.
     - Yumurtanın çarpışma kutusu 3×3,8×3 blok olarak kalabilir.
8. **SORUN [Düşük] – Yumurta kırılınca konfeti ve flaş kazanda çıkıyor (kontrol 10).**
   - Yer: `src/client/Effects.luau:397-399`. `confetti`/`flash` kazanın `FxTop` eki üzerinde, oysa açılış `at` noktasında (yumurtada) oluyor. Kırma anında oyuncu yumurtanın yanında konfeti görmüyor.
   - **Düzeltme:** `at` verildiyse yumurta noktasında geçici bir `Attachment` oluşturulsun, `confetti:Clone()` ile 30 parçacık yayılsın, 2 sn sonra silinsin. Kazandaki `confetti:Emit` yalnız `at == nil` iken çalışsın.

### Öneriler

| # | Konu | Dosya:satır | Öneri |
|---|---|---|---|
| Ö1 | Aurora ve balon çoğu zaman kadrajın üstünde | `MapBuilder.luau:1063` (aurora `70 + ribbon * 6`), `:1088` (balon y 55) | Aurora `y = 48 + ribbon * 5` (meydandan ~13–15°), balon y 42 (~13°). |
| Ö2 | Duman sütunu billboard'un arkasından çıkıyor gibi görünüyor | `MapBuilder.luau:1025` | Meydandan bakınca billboard Volkan semasını yatayda ±14°, düşeyde 17°'ye kadar örtüyor. Sütunu yana alın (x = cx + 30, ilk top y 40) ya da bölge merkezine alçak bir volkan konisi ekleyip dumanı ondan başlatın. Sonra doğma ve meydan kamerasından tekrar ölçün. |
| Ö3 | Satıcı etiketi dışarıdan görünmüyor | `MapBuilder.luau:759` | Etiket y ~7,2–8,6'da, kapı lentosu (6–8) ve tabelanın (7,2–9,6) arkasında. Ofseti 3,2 → 1,0 yapın ya da etiketi kaldırın (dükkân tabelası zaten var). |
| Ö4 | Yumurta etiketi çok geniş | `src/client/EggHunt.luau:25` | 12×1,6 stud'luk etiket, 8,1 stud ötedeki malzeme ikonuna bazı açılardan biniyor. `UDim2.fromScale(8, 1.4)` yeterli. |
| Ö5 | Belgeler | `docs/TASARIM.md:61`, `MapBuilder.luau:5` | "Statik ≈170 parça" → "≈365 statik, malzemelerle ≈560". |
| Ö6 | Mobil overdraw | `MapBuilder.luau:1067-1071` | Aurora şerit sayısı 12 → 8 (`k = -1, 1`). Gökkuşağı opak yapılırsa (Sorun 3) yarı saydam parça ≈50 → ≈22 olur. |

### Geçenler (TAMAM)

- Doğma noktası–kazan 34 stud, aradaki yol açık.
- Bölgelere ve yumurtalara yürüme ≤ 6 sn.
- Malzeme yuvaları 16,1+ stud arayla.
- Dükkân, billboard ayakları, bilgisayar ve vitrinler çitin içinde ve yolların dışında.
- Patlama parlaklık sınırları (yukarıdaki tablo).
- Gökyüzü temaları hiçbir parlaklık değerini değiştirmiyor.
- Gökyüzü işaretleri çarpışmasız (`CanCollide/CanQuery/CanTouch = false`) ve hiçbir tabelanın önünü kapatmıyor.
- Yumurta noktaları zeminde, ulaşılabilir, objelerden ve yuvalardan uzak, birbirinden ≥ 10 stud.
- Parça sayısı hedefin altında.

### Tur 2 düzeltmeleri (ana ajan, 2026-12-05)
G10 kuralına göre en fazla 2 tur yapılacaktı; bu son tur. Bütün SORUN'lar düzeltildi:
1. **Billboard okunmuyordu:**
   - Yazı sınırları büyütüldü: başlık 90, alt satır 80, liste 48 px.
   - Son keşifler listesi 5'ten 3 satıra indi; satırlar 0,095 yüksekliğinde.
   - Kuyruk en fazla 5 kayıt tutuyor.
2. **Sinematik kadraj:** Kamera artık `{10, 24, 26}` noktasından `{0, 13, −14}` noktasına bakıyor. Test sonucun tepesini 17,7 alıyor ve sonucun billboard'un altında kaldığını açıkça kontrol ediyor.
3. **Gökkuşağı bantları:** `Size = (6, 2, length)`; geniş yüzü meydana bakıyor.
4. **Yumurta çakışması:** `EggHunt.pickSpot` dolu noktaları atlıyor; tekrar girişte `EggHunt.relocate` boş noktaya taşıyor. Testli.
5. **Slime Lab teması:** ClockTime 17,8; test sınırı ≤ 17,9.
6. **Etiket çakışmaları:**
   - Vitrin fiyat etiketleri sıraya göre 1,3 / 2,3 / 3,3 yükseklikte.
   - Kazan etiketi `(10, 2,4)` boyutunda, 3,6 yükseklikte.
7. **Elips şekiller:** Yeni `Shared.Shapes3D.makeRound` boyutları eşit olmayan topları Sphere `SpecialMesh` kullanan Block'a çeviriyor. Kullanıldığı yerler: MapBuilder `part()`, `Models.buildParts`, yumurta ve uçan yumurta.
8. **Yumurta konfetisi:** Konfeti artık yumurtanın yerinde patlıyor.

Ek düzeltme: Çitin üstüne görünmez `FenceGuard` eklendi (40 parça, 2,5–14,5 stud). Bu, Tur 1'deki "çit zıplayarak aşılabiliyor" bulgusunu kapatıyor; motor testi de bunu kontrol ediyor.
