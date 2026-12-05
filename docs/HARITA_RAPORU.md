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
