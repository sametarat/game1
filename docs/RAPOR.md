# Rapor – bu oturumda yapılanlar (2026-12-05)

Sen yokken yapılanlar burada. Her görevin altında tasarım belgesinin **0.7 kontrol listesi** var. Push yapılmadı; commit'ler sadece yerelde.

## 1. Shapes testi ("shapes stand on the ground")
- **Düzeltilecek hata yoktu.** `lune run tests/run` 130 testin hepsini geçiyordu, bu test de PASS.
- O hata, önceki oturumda başka bir Claude oturumunun `Shapes.luau` dosyasının üzerine yazmasından çıkmıştı ve `20118d1` ile düzeltilmişti.
- Bu yüzden bu adım için commit yok.

## 2. Motor içi otomatik test: yayınlama adımında 403 ile durdu
- **Betik:** `scripts/engine-test.sh` (G10l'de kuruldu, sonra güçlendirildi).
- **Akış:**
  1. `rojo build` ile place'i üretir.
  2. `games.roblox.com` üzerinden deneyimin başlangıç place'ini ("Mix Anything") okur; test place o ise yayınlamadan durur.
  3. **Sadece** 84011711729475 numaralı test place'ine yayınlar.
  4. Testi `luau-execution-session-tasks` ile çalıştırır, sonucu ve logları yazdırır.
- **Çalıştırma (bu oturumda bir kez):**
  - `[1/3]` Başlangıç place kontrolü: geçti; test place canlı place değil.
  - `[2/3]` Yayınlama: **HTTP 403 PERMISSION_DENIED**. Roblox'un mesajı: *"Publishing place … requires the universe:publish scope for experience …. Add universe:publish for this experience to your API key"*.
  - `[3/3]` Luau Execution: bu adıma gelinmedi.
- **Kodda değişiklik yapmadım;** sorun API anahtarının yetkisinde. Yapman gereken:
  1. create.roblox.com'da Open Cloud → API Keys bölümünde anahtarı aç.
  2. Access Permissions'a 10781370723 deneyimini ekle ve şu izinleri ver:
     - `universe-places`: **write** (yayınlama, yani `universe:publish`).
     - `universe.place.luau-execution-session`: **read** ve **write** (3. adım için).
- Anahtar dosyasının içeriği hiçbir yerde yazdırılmadı. `bash -x` ile çalıştırıldığında bile çıktıda anahtar olmadığı kontrol edildi.

## 3. Tasarım belgesi ve görev kuyruğu
- `docs/mix-efektleri-tasarim.md` okundu (önce 0. ve 7. bölüm).
- Bölüm 6'daki 34 görev, belgedeki sprint sırasıyla `GOREV.md` dosyasına **M1–M34** olarak eklendi (parantez içinde Ö numarası).
- **Belge ile mevcut oyun arasındaki çelişkiler** (karar senin, ben şimdilik dokunmadım):
  - **Nadirlik:** Belgede 6 kademe var (Common…Mythic); oyunda 3 kademe var (Common, Rare, Epic). Bu M14 (Ö5) görevinde ele alınacak.
  - **Başarısız karışım:** Belge 0.4'e göre malzemeler geri verilmeli ve "Hmm… bir de şunu dene!" denmeli. Oyunda şu an "Gloop" çıkıyor ve malzemeler harcanıyor. Ekonomiyi değiştireceği için onayını bekliyorum.
  - **StreamingEnabled:** Ö31 açık olmasını istiyor. G10 incelemesinde, uzaktaki Gizemli Yumurta'nın yüklü kalması için kapatmıştım. Ö31'de yumurtayı `ModelStreamingMode = Persistent` yaparak tekrar açılabilir.
  - **Sonuç açılışı:** Belge bilinen tarifte açılışın yaklaşık 0,8 sn, yeni keşifte yaklaşık 2,2 sn sürmesini istiyor. G10e/G10f'deki siluet ve sinematik kamera daha uzundu; M4'te (Ö3) belgeye uyduruldu (aşağıda).

## 4. İlk sprint (M1 → M4)

### M1 (Ö0) – İçerik güvenliği testi ve oyuncu metni filtresi ✅
- **İçerik testi:** `Shared.ContentPolicy` İngilizce ve Türkçe yasaklı kelime listesini tutuyor. `tests/content.spec.luau` oyundaki bütün metinleri ve eşya ID'lerini bu listeye karşı tarıyor.
  - Test, listeye "Vodka Dragon" eklendiğinde kırmızı oluyor.
  - Kelimeler bütün olarak eşleşiyor: "Glass" ya da "Kanatlı" yanlışlıkla takılmıyor.
- **Oyuncu metni filtresi:** Yeni `TextFilter` (sunucu) modülü, görünen adları TextService ile süzüp oturum boyunca önbelleğe alıyor. Filtre çalışmazsa "Alchemist" gösteriliyor. Duyuru, billboard ve yumurta etiketi artık bu adı kullanıyor.
  - Test, sunucuda `TextFilter` dışında `DisplayName` ya da `player.Name` okunmadığını doğruluyor.
  - Not: Roblox görünen adları zaten moderasyondan geçiriyor; belge istediği için ek bir filtre katmanı eklendi.
- **Testler:** 136 geçti, analiz hatasız.
- **0.7 kontrol listesi:**
  - [x] Yeni isim/görsel 0.1'e uygun mu? Yeni isim yok; mevcut bütün isimler artık otomatik taranıyor.
  - [x] Oyuncu metni filtreleniyor mu? Evet; başkalarına gösterilen tek oyuncu metni olan görünen ad filtreden geçiyor.
  - [x] Para veya baskı içeren mekanik eklendi mi? Hayır.
  - [x] Flaş/ses 0.5'e uygun mu? Görsel ya da ses değişikliği yok.

### M2 (Ö1) – CraftResult yükü ve sunucu tarafı ✅
- **Modül:** Yeni `src/server/CraftResult.luau` (saf). Karıştırma ve yumurta sonucunda giden yük şu alanları içeriyor:
  - `itemId`, `rarity`, `category`
  - `isNewForPlayer`, `isFirstInServer`
  - `bookPercent`, `reward`, `isGloop`
  - İstemcinin kullandığı eski alanlar da korunuyor.
- **Sunucuda ilk:** Bir tarif için sunucu başına sadece bir kez doğru dönüyor; Gloop asla "ilk" sayılmıyor.
- **Testler:** 5 yeni test (`tests/craftresult.spec.luau`):
  - Yeni keşif.
  - İkinci oyuncuda "yeni ama sunucuda ilk değil".
  - Bilinen tarif.
  - Gloop.
  - Yumurtadan çıkan sonuç.
  - Toplam 141 test geçti, analiz hatasız.
- **Sonraya kalanlar:** "Dünyada ilk" (DataStore) M34 (Ö12), `streak` M31 (Ö9) görevinde eklenecek.
- **0.7 kontrol listesi:**
  - [x] Yeni isim/görsel 0.1'e uygun mu? Yeni isim yok.
  - [x] Oyuncu metni filtreleniyor mu? Yükte oyuncu metni yok.
  - [x] Para veya baskı içeren mekanik eklendi mi? Hayır.
  - [x] Flaş/ses 0.5'e uygun mu? Görsel ya da ses değişikliği yok.
