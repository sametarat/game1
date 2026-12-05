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
