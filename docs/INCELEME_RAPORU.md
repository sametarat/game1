# Kıdemli İnceleme Raporu (G10m)

- **Tarih:** 2026-12-05
- **İncelenen aralık:** `e37773b^..acffd19`, yani G8–G10l arasındaki 17 commit, ve commit'lenmemiş `FenceGuard` değişikliği. `fabrika/` kapsam dışı.
- **İnceleyen:** kidemli-inceleyici alt ajanı. Kod değiştirmedi; aşağıdaki bulgular onun raporundan.
- **Düzeltmeler:** Ana ajan tarafından yapıldı (en sondaki "Yapılanlar" bölümü).

## KRİTİK
**Temiz.** Hile, veri veya para kaybı ya da satın alma hatası bulunmadı. Kontrol edilenler:
- **Yumurta akışı:**
  - `breakEgg` `pendingEgg`'i ödülden önce siliyor.
  - `EggPending`, aynı tarifin ikinci kez keşfedilmesini engelliyor.
  - `sanitize` keşfedilmiş ya da tutarsız yumurtayı siliyor.
  - `EggService.get` sadece oyuncunun kendi yumurtasını döndürüyor; yumurta parçası içeriği sızdırmıyor.
- **Satın alma:** Kod yok; ücretli şans da yok.
- **Ekonomi:** Al-sat döngüsü para kaybettiriyor (SELL_RATIO 0,5).
- **Sırlar:** Repoda anahtar, `.env` veya ID yok.

## ÖNEMLİ
1. **Sinematik atlanınca FOV 60'ta kalıyordu** (`Cinematic.luau`). Tween iptal edilmiyordu ve `oldFov` yanlış kaydediliyordu.
2. **`bash -x` ile API anahtarı ekrana basılabiliyordu** (`engine-test.sh`).
3. **"Sadece Test place" garantisi** kullanıcının doğru ID girmesine bağlıydı.
4. **Test place aynı DataStore'u kullanabiliyordu** (doğrulanmadı).
5. **Yayınlama uç noktası doğrulanmadı:** İnceleyici `POST /universes/v1/.../versions` uç noktasını önerdi.
6. **Bekleyen yumurta oturum boyunca karıştırmayı engelliyordu:** Süre aşımı sadece tekrar girişte kontrol ediliyordu.
7. **IngredientBob her karede 23 modeli taşıyordu.**
8. **Uzaktaki yumurta istemciye gelmeyebiliyordu:** StreamingEnabled açıkça belirtilmemişti (doğrulanmadı).

## KÜÇÜK
1. `FenceGuard`'da gereksiz `CanQuery`; dokümanlar güncellenmemiş.
2. Müzik kısma, ses ayarı değişikliğini eziyordu.
3. Üst üste binen sinematikte `skipConn` sızıntısı.
4. Yumurta izi yeniden doğduktan sonra kayboluyordu.
5. `HINT_AFTER_SECONDS` iki yerde tanımlıydı.
6. `PendingEgg` tipi kopya.
7. BreakEgg'de hareket kontrolü yoktu.
8. Yumurtalar üst üste gelebiliyordu.
9. MixNearby her olayı herkese gönderiyordu.
10. Billboard kuyruğu sınırsızdı.
11. Remote yorumları yanlış bölümdeydi.
12. Motor testi raporuna ID'ler sızabiliyordu.
13. Ortam dosyası izni sadece uyarı veriyordu.
14. Yönlendirmede anahtar başlığı başka sunucuya taşınabiliyordu (doğrulanmadı).
15. Yumurta akışının sunucu tarafı Lune'da test edilmiyor.
16. Toplam parça sayısı ölçülmedi.

## Test ve analiz (inceleme anında)
- **`lune run tests/run`:** 128 geçti, 0 başarısız.
- **`scripts/analyze.sh`:** Hatasız.
- **Motor testi:** Hiç çalışmadı; ID'ler yer tutucu.

---

## Yapılanlar (ana ajan, 2026-12-05)

**ÖNEMLİ**
1. **Düzeltildi.**
   - Tween saklanıyor ve `finish()` içinde iptal ediliyor.
   - Normal FOV bir kez okunuyor.
   - Yeni sinematik eskisini temiz kapatıyor; `skipConn` her durumda kesiliyor. KÜÇÜK 3 de bununla kapandı.
2. **Düzeltildi.**
   - Betik `{ set +x; }` ile başlıyor.
   - Varlık kontrolleri değeri açmıyor (`${VAR:+x}`).
   - `bash -x` çıktısında anahtarın olmadığı doğrulandı.
3. **Düzeltildi.** Yayından önce `games.roblox.com/v1/games?universeIds=` ile deneyimin başlangıç (canlı) place'i okunuyor.
   - Test place canlı place ise yayınlamadan çıkış kodu 2 ile duruyor.
   - Başlangıç place'i okunamazsa da yayınlanmıyor.
4. **Düzeltildi.** Test derlemesi geçici bir proje dosyasıyla Workspace'e `IsTestPlace` işareti koyuyor. `DataService` bu işareti görünce `PlayerData_test` store'unu kullanıyor. README'de test place için doğrudan erişimin kapalı olması (deneyim gizli) öneriliyor.
5. **Değişiklik gerekmedi.** Resmi "Place publishing" rehberi (create.roblox.com/docs/cloud/guides/usage-place-publishing, 2026-12-05'te okundu) şunu belgeliyor:
   - `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}` (multipart `request` + `fileContent`, kapsam `universe:publish`).
   - İşlem durumu `GET /assets/v1/operations/{id}` ile yoklanıyor.
   - İnceleyicinin önerdiği `/universes/v1/.../versions` uç noktası o sayfada yok. Gerçek çalıştırma ID'ler girilince doğrulanacak.
6. **Düzeltildi.** Yumurta yerleşince `EggHunt.secondsLeft` kadar sonra, oturum içinde de kendiliğinden açılıyor (`expireLater`). Testli.
7. **Düzeltildi.** Sadece kameraya 80 stud'dan yakın modeller hareket ediyor.
8. **Düzeltildi.** `default.project.json` içinde `Workspace.StreamingEnabled = false` açıkça yazıldı; harita küçük (yaklaşık 600 parça).

**KÜÇÜK**
- **1:** `CanQuery` satırı kaldırıldı; TASARIM ve HARITA_RAPORU güncellendi.
- **2:** Müzik kısma artık oyuncunun ayarı üzerinde bir çarpan; üst üste kısmalar sayılıyor.
- **3:** Düzeltildi (ÖNEMLİ 1 ile birlikte).
- **4:** İz her döngüde kontrol ediliyor; yeni gövdeye yeniden bağlanıyor.
- **5:** Sabit `Config.EGG_HINT_AFTER_SECONDS`'a taşındı.
- **7:** `movedPlausibly(player, "BreakEgg")` eklendi.
- **8:** Düzeltildi (harita raporu SORUN 4 ile aynı).
- **9:** Epic olmayan olaylar sadece kazana 130 stud'dan yakın oyunculara gidiyor.
- **10:** Billboard kuyruğu 5 kayıtla sınırlı.
- **11:** Remote yorumları doğru bölüme taşındı.
- **12:** Rapora giden her metin `scrub()` ile anahtar ve ID'lerden temizleniyor; hata mesajlarında URL yok.
- **13:** Dosya kullanıcıya ait ve izni 600 değilse betik okumadan duruyor.
- **14:** Yönlendirmeler kapatıldı (`NoRedirect` opener).
- **Açık kalanlar (G11 özetinde listelendi):**
  - 6 (kopya tip): luau-lsp sınırı, yorumla belgelendi.
  - 15 (sunucu akışı testi).
  - 16 (parça sayısı motor testinde ölçülecek).

**Sonrası:** 130 test geçiyor, `scripts/analyze.sh` hatasız. Motor testi "atlandı" (ID'ler yer tutucu).

---

# G12b – G12a ve G12 incelemesi (2026-12-05)
**Aralık:** `f91067c..68de5cb`. İki inceleme yapıldı:
- `kidemli-inceleyici`: satın almalar, makbuz idempotensi, coin yarışları, çocuk güvenliği. ProfileStore 1.0.3 kaynağını da okudu.
- `harita-testci`: fiziksel butik.

## KRİTİK
**Yok (iki inceleme de).** Satın alma yolu izlenen her senaryoda doğru:
- **Oyuncu yok, veri yüklü değil ya da ürün bilinmiyor:** Cevap `NotProcessedYet`.
- **Verme ve kayıt:** Ürün aynı senkron adımda veriliyor ve PurchaseId kaydediliyor. Tekrar gelen makbuz ürünü ikinci kez vermiyor.
- **Ne zaman `PurchaseGranted`:** Sadece kayıtlı veride PurchaseId görülünce dönüyor. Oturum başka sunucuya geçerse cevap `NotProcessedYet` kalıyor; bu doğru.
- **Bekleme sırasında çıkış:** Oyuncu beklerken çıkarsa son kayıt PurchaseId'yi yazıyor ve tekrar girişte cevap `PurchaseGranted` oluyor.
- **Coin:** Harcama hiç yield etmiyor, bu yüzden çift harcama ya da negatif bakiye olamıyor.
- **Başarı ödülleri:** Hiçbir yoldan satın alınamıyor.
- **Çocuk güvenliği ve para kuralları:** Temiz. Şans yok; sahte indirim, geri sayım ya da açılır teklif yok. "Dene" ve "Satın Al" yan yana değil. ID 0 iken satın alma denenmiyor.
- **Veri göçü (`equipped` → `wearing`):** Temiz.

## ÖNEMLİ ve düzeltmeler (commit `bc6d768`)

| # | Bulgu | Durum |
|---|---|---|
| K1 | Hızlı Kazan bayrağı `PromptGamePassPurchaseFinished` ile doğrulanmadan profile kalıcı yazılıyordu. | Düzeltildi. Satın alma anında sadece bu oturumda açılıyor. Profil bayrağı `UserOwnsGamePassAsync` cevabına göre yazılıyor; Roblox "yok" derse siliniyor. |
| K2 | Testli `Receipts.decision` canlı kodda kullanılmıyordu. | Düzeltildi. Canlı kod testli `Receipts.isSaved` kullanıyor. |
| K3 | Bayat ekranla iki kez ödeme mümkündü (önce parça, sonra set). | Düzeltildi. Satın alma penceresi açıkken ve yeni durum gelene kadar bütün Robux düğmeleri kilitli (30 sn güvenlik sınırıyla). Hiçbir şey vermeyen ödeme `[Receipt] ... already owned` diye loglanıyor (`Receipts.givesNothingNew`, testli); elle iade için. |
| K4 | Panel açıkken her durum güncellemesi bütün kartları yeniden kuruyordu. | Düzeltildi. Sadece panelin gösterdiği şeyler değişince yeniden çiziliyor. |
| K5 | HUD paneli açılınca butik kapanmıyordu. | Düzeltildi (`onPanelOpened`). |
| H1 | Manken fiyat etiketi yerde ve gömülüydü. | Düzeltildi. Göğsün üstünde. |
| H2 | Satışta olmayan sete "179 R$" yazıyordu (yanıltıcı). | Düzeltildi. Ürün yokken "Yakında" yazıyor; sonra her oyuncuya kendi durumu gösteriliyor: fiyat, "Sahipsin" ya da "Parça parça". |
| H3 | Coin etiketleri üst üste biniyordu. | Düzeltildi. Etiketler daha dar ve 3 farklı yükseklikte. |
| H4 | Set adları çakışıyordu. | Düzeltildi. Mankenler 4,5 stud aralıklı, etiketler 4 stud genişliğinde. |
| H5 | Butik doğma noktasından ekranın kenarında kalıyordu. | Kısmen düzeltildi. Açı 28°'den 26°'ye indi; 25° ve altı bir yumurta noktasıyla çakışıyor. Studio'da telefonda bakılmalı. |

## KÜÇÜK

| Bulgu | Durum |
|---|---|
| "Efektleri azalt" ekranı sunucuyla ayrışabiliyordu. | Düzeltildi. Sunucu kaydettiği değeri hemen geri gönderiyor. |
| PurchaseId geçmişi 50 kayıttı. | 150'ye çıkarıldı. |
| CosmeticLod bütün karakter ağacını tarıyordu. | Düzeltildi. Sadece kozmetikleri tarıyor. |
| Mix Efekti denemesi kazanda oynuyordu. | Düzeltildi. Artık oyuncunun önünde oynuyor. |
| Tente ters eğimliydi. | Düzeltildi. |
| Engel dairesi küçüktü. | Düzeltildi (+0,5). |
| Çatı katı olunca kamera içeri itilebiliyordu. | Düzeltildi. Çatı zıplama erişiminin üstünde ve artık katı değil. Bu aynı zamanda motor testindeki "içeride yol yok" hatasını da çözdü. |
| Kaldırılan ürün ID'si, parası ödenmiş eşyayı siler. | Açık. Kural: satılmış bir ID asla silinmez ya da adı değiştirilmez. |
| Her makbuz ayrı `Save()` başlatıyor. | Açık. Kayıp yok, sadece onay gecikebilir. |
| Analitik oturumları şişirilebilir. | Açık. Zararı sadece verinin kirlenmesi. |
| Pelerin önden görünmüyor. | Açık. |
| Renk körleri için etiket ikonu yok. | Açık. |
| Askılıkta prompt yok. | Açık. |

## Test
- 274 Lune testi geçti.
- `scripts/analyze.sh` 0 ile çıktı.
- Motor içi test 20/20 geçti; butiğe, aynaya ve içeriye yol var.

## G12f – Billboard okunurluğu (harita-testci)
Ekran 26×14 stud (624×336 px). Doğma noktasından 87 stud, kazandan yaklaşık 35 stud uzakta.

| Bulgu | Önem | Durum |
|---|---|---|
| Uzun mix satırları 3 satıra bölünüp çok küçülüyordu | KRİTİK | Düzeltildi: sayfada 2 mix, her biri iki satır, kutu 0.34; adlar 12 karakterde "…" |
| Sayaç satırı tek kutuda küçülüyordu | ÖNEMLİ | Düzeltildi: başlık "Bu sunucuda bugüne kadar", altında iki satır, tek büyük kutu |
| Doğma noktasından son keşif satırları okunmuyordu | ÖNEMLİ | Düzeltildi: 2 satır, kutu 0.14, yazı en fazla 64 px |
| 6 sn mix sayfası için kısaydı | ÖNEMLİ | Düzeltildi: sayfaya göre süre (mix 10, slogan 5, diğerleri 7 sn) |
| Nadirlik rengindeki alt satırın kontrastı düşüktü | KÜÇÜK | Düzeltildi: yazı vurgu renginde, nadirlik rengi sadece çerçevede |
| Eskimiş yorum | KÜÇÜK | Düzeltildi |

Parlaklık G8 kurallarına uyuyor: LightInfluence 0, Brightness 1, ışık yok, yumuşak flaş.

## G14b – Dördüncü tur incelemesi (kidemli-inceleyici, G14 / G14c / G14d)
Kritik bulgu yok. Sunucu otoritesi sağlam: `PetId`'yi sadece sunucu yazıyor (`EquipVisuals.setPet`, sadece Pet türü), giymeyi `PlayerData.wear` doğruluyor; istemcinin kendi niteliğine yazdığı değer başkalarına gitmiyor. Eski kayıtlarda giyili pet `PetId`'ye taşınıyor.

| Bulgu | Önem | Durum |
|---|---|---|
| Taşıyıcısı yok olan ses (kırılan yumurta) ses listesinde hayalet kalıyordu; 12'ye ulaşınca UI/malzeme sesleri susardı | ÖNEMLİ | Düzeltildi: `Destroying` ve bayraklı temizlik; yumurta sesi konumdan çalıyor |
| Ziyaret edilen her bölgenin ortam döngüsü 0 seviyede çalmaya devam ediyordu | ÖNEMLİ | Düzeltildi: sönünce durdurulup siliniyor |
| Pet zemin ışını başka oyunculara/tetik parçalarına çarpabiliyordu | ÖNEMLİ | Düzeltildi: bütün karakterler ve petler dışlanıyor, `RespectCanCollide` |
| Önyükleme modeli dünyada bekliyordu | KÜÇÜK | Düzeltildi: dünya dışında bir klasörde |
| Ölen karakter filtrede kalıyordu | KÜÇÜK | Düzeltildi: `CharacterRemoving` ile güncelleniyor |
| `crossfade` kullanılmıyordu | KÜÇÜK | Kaldırıldı (geçiş tween'le) |
| `otherDistance` çağıranı yok | KÜÇÜK | Bilerek: şu an başka oyuncunun ekipman sesi yok; kural hazır |
| Hiç yüklenmeyen ortam sesinde bekleyen iş parçacığı | KÜÇÜK | Düzeltildi: 10 sn sınır |
| Ortam sesinde `gain` uygulanmıyordu | KÜÇÜK | Düzeltildi |
| `yaw` sarılmıyordu | KÜÇÜK | Düzeltildi, testli |
