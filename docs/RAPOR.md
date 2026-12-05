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

### M3 (Ö2) – "+1" uçuşu ve hedef çözümleme (FlyTarget) ✅
- **Hedef çözümleme:** Yeni saf `Shared.FlyTarget` modülü:
  - Malzeme ilk boş slota gider; çanta doluysa "sek".
  - Pet ve Gear Items'a gider; yeni keşif ayrıca Book'a da gider.
  - Wear Gardırop'a gider; Gardırop yoksa Items'a.
  - Ayrıca: 0,5 sn içinde aynı hedefe gelenler için "+2/+3" sayacı, ikon seçimi ve Bezier eğrisi.
- **HUD animasyonu:** İkon kavisle uçuyor, hedef buton zıplıyor, "+N" yükselip sönüyor. Items ve Book'ta kırmızı "yeni" noktası buton açılınca kayboluyor; slot kısa süre parlıyor.
- **Nerede çalışıyor:**
  - Yerden toplanan malzeme dünyadaki konumundan çantaya uçuyor.
  - Karıştırma ve yumurta sonucu sonuç kartından Items'a (ve yeni ise Book'a) uçuyor.
- **Dolu çanta:** İkon çantaya çarpıp geri sekiyor. Sunucu toplamayı reddettiği için malzeme yerinde kalıyor, yani **kaybolmuyor**.
  - Belgedeki "dünyaya düşer" isteğini bu şekilde karşıladım; ayrı bir düşürme sistemi eklemedim. Gerçekten yere düşmesini istersen sunucu tarafında yeni bir "düşen eşya" sistemi gerekir; ayrı görev olarak açılabilir.
- **Testler:** 7 yeni test, toplam 148 geçti, analiz hatasız, `rojo build` başarılı.
- **Elle kontrol gerekiyor:** Uçuşun telefonda doğru noktaya gittiğini Studio'da görmek gerekiyor. Motor testi 403 yüzünden çalışmadığı için bunu doğrulayamadım.
- **0.7 kontrol listesi:**
  - [x] Yeni isim/görsel 0.1'e uygun mu? Sadece mevcut emoji ikonlar, "+1" yazısı ve kırmızı nokta.
  - [x] Oyuncu metni filtreleniyor mu? Oyuncu metni yok.
  - [x] Para veya baskı içeren mekanik eklendi mi? Hayır. Kırmızı nokta sadece "yeni eşya var" der; sayaç ya da baskı yok.
  - [x] Flaş/ses 0.5'e uygun mu? Flaş yok. `ui.whoosh` kısık sesli (0.35), kısa ve 0,08 sn bekleme süreli.

### M4 (Ö3) – Sonuç kartı (büyüme, 3B model, isim, atlama) ✅
- **Zaman çizelgesi:** Yeni saf `Shared.Reveal` modülü kartın zamanlamasını belirliyor; 8 testi var.
  - Yeni keşifte ~2,2 sn, şu sırayla:
    1. Hafif sarsıntı (≤2 px).
    2. Kart 0 → 1,15 → 1 büyür.
    3. İsim harf harf yazılır.
    4. "YENİ!" ya da "SUNUCUDA İLK!" şeridi çıkar.
    5. Uçuş başlar.
  - Bilinen tarifte ~0,8 sn: kart, isim ve uçuş.
- **Kart:** Solda eşyanın dönen 3B modeli (ViewportFrame), sağda isim, nadirlik ve ödül, üstte şerit.
- **Atlama:** Ekrana dokununca kart doğrudan uçuşa geçiyor.
- **Davranış değişikliği:** Bilinen bir tarifte artık sinematik kamera ve siyah siluet **oynamıyor**; sonuç hemen açılıyor. Belge (2. bölüm, "Bilinen tarif") bunu istiyor. Yeni keşifte G10e/G10f gösterisi aynen duruyor.
- **Bilerek dışarıda bırakılanlar (sonraki görevler):**
  - Uçan malzeme ikonları ve "=" kutusu animasyonu.
  - Nadirlik tınısı merdiveni: M17 (Ö13).
  - "DÜNYADA İLK!" şeridi: M34 (Ö12). Metni hazır.
  - "Efektleri azalt" ayarı: M33 (Ö11). Parametre hazır.
- **Atlama sınırı:** Dokunarak atlama kart açıldıktan sonra çalışıyor. Yeni keşifteki kamera hareketi sırasında atlanamıyor; bunun için Cinematic'e durdurma eklemek gerekir. Küçük bir ek iş, istersen yaparım.
- **Testler:** 156 geçti, analiz hatasız, `rojo build` başarılı. Harita değişmediği için motor testi gerekmedi; zaten 403 yüzünden çalışmıyor.
- **Elle kontrol gerekiyor (Studio):** 3B modelin ViewportFrame'de iyi göründüğü (kamera mesafesi), kartın telefonda taşmadığı ve şeridin okunduğu kontrol edilmeli.
- **0.7 kontrol listesi:**
  - [x] Yeni isim/görsel 0.1'e uygun mu? Yeni metinler: "YENİ!", "SUNUCUDA İLK!", "DÜNYADA İLK!", "Geçmek için dokun" (TR ve EN). İçerik testi bunları da tarıyor.
  - [x] Oyuncu metni filtreleniyor mu? Kartta oyuncu metni yok.
  - [x] Para veya baskı içeren mekanik eklendi mi? Hayır.
  - [x] Flaş/ses 0.5'e uygun mu? Sarsıntı en fazla 2 px ve 0,15 sn, sadece yeni keşifte. Yeni flaş yok; mevcut yumuşak flaş aynı. Bilinen tarifte riser ve davul sesi artık çalmıyor, yani daha sakin.

## 5. Özet
- **Bitenler:**
  - 1. adım: yapılacak bir şey yoktu.
  - 2. adım: betik kuruldu, ama çalıştırma yayınlamada 403 ile durdu. API anahtarına yetki eklemen gerekiyor (yukarıda).
  - 3. adım: görevler kuyruğa eklendi.
  - 4. adım: ilk sprint (M1–M4) tamamlandı.
- **Commit'ler (push yok):**
  - `1ed96c2` görev kuyruğu
  - `2dacaec` M1
  - `3fd1805` M2
  - `7075d67` M3
  - M4: bu raporu içeren son commit
- **Not:** Takip edilmeyen `docs/fikirler.md` dosyan `git add -A` yüzünden M3 commit'ine yanlışlıkla girmişti. Push yapılmadan yerel geçmişten çıkardım. Dosya diskte aynen duruyor ve hâlâ takip edilmiyor.
- **Senin kararını bekleyenler:**
  1. API anahtarı izinleri (403).
  2. Gloop'ta malzemelerin geri verilmesi (belge 0.4).
  3. 6 kademeli nadirlik.
  4. Dolu çantada eşyanın gerçekten yere düşmesi.
  5. Kamera hareketi sırasında atlama.
- **Sıradaki:** Akış sprinti, M5 (Ö22) `NextStep`. Talimat ilk sprintle sınırlı olduğu için başlamadım.

## Ek (2026-12-05): Motor testi Saved sürümle
- **Değişiklik:** Betik artık yayınlamıyor. Place'i test place'ine **Saved** sürüm olarak yüklüyor (`versionType=Saved`) ve testi dönen sürüm numarasıyla `/versions/{v}/luau-execution-session-tasks` üzerinde çalıştırıyor. Başlangıç place'i kontrolü aynen duruyor.
- **Çalıştırma:** `[2/3]` kaydetme adımında **HTTP 403 "Scope not authorized."** hatası alındı. Bu uç nokta (Place Publishing API) `universe-places` sisteminde **write** yetkisi istiyor; `universe:publish` bunu karşılamıyor. Talimat gereği burada durdum.
- **Tekrar çalıştırma (kullanıcı isteğiyle):** Sonuç aynı. `[2/3]` Saved sürüm yüklemesi **403 "Scope not authorized."** verdi. Gereken yetki: Mix Anything için **universe-places → Write** (benim bilgime göre; Roblox'un mesajı adını vermiyor). Ardından 3. adım için **luau-execution-session → Read ve Write** gerekecek. Burada durdum.

## Ek: Kamera hareketi sırasında atlama
- Yeni keşifte, sonuç açılmadan önce (kamera hareketi ve siyah siluet sırasında) ekrana dokunulursa:
  - Kamera hemen oyuncuya döner.
  - Siluet anında açılır.
  - Sonuç kartı beklemeden "+1" uçuşuna geçer.
- Kart açıldıktan sonra dokunma eskisi gibi çalışıyor.
- **0.7 kontrol listesi:**
  - [x] Yeni isim/görsel 0.1'e uygun mu? Yeni isim ya da görsel yok.
  - [x] Oyuncu metni filtreleniyor mu? Oyuncu metni yok.
  - [x] Para veya baskı içeren mekanik eklendi mi? Hayır.
  - [x] Flaş/ses 0.5'e uygun mu? Yeni flaş ya da ses yok; atlamak efekti sadece kısaltıyor.

## Yayın hazırlığı (2026-12-05)
Kodu okuyarak yaptığım denetim. Motor testi 403 yüzünden çalışmadığı için Roblox motorunda doğrulanmış bir şey yok. Bölüm sonunda dört **Riskli** madde var.

| # | Madde | Durum | Not |
|---|---|---|---|
| 1 | Kayıt: DataStore, retry, oturum kilidi | **Tamam** | ProfileStore oturum kilitli `StartSessionAsync` kullanıyor. Yeniden deneme ve otomatik kayıt ProfileStore'un içinde. Yükleme başarısız olursa oyuncu nazik bir mesajla atılıyor; veri bozulmuyor. GDPR için `AddUserId` çağrılıyor. Test place ayrı bir store kullanıyor (`PlayerData_test`). |
| 2 | Kayıt: çıkışta ve kapanışta kaydetme (BindToClose) | **Tamam** | Çıkışta `EndSession` çağrılıyor. Yarım kalan karışım `OnLastSave` içinde tamamlanıp kaydediliyor. Kapanışta ProfileStore kendisi kaydediyor; `BindToClose` ek olarak yarım karışımları bitiriyor. |
| 3 | Satın alma (ProcessReceipt) | **Tamam (yok)** | Oyunda Robux satışı yok, bu yüzden `ProcessReceipt` gerekmiyor. Satış eklenirse CLAUDE.md'deki idempotent kural uygulanmalı. |
| 4 | Sunucu yetkisi | **Tamam** | Para, envanter, karışım, satış, kuşanma ve yumurta sadece sunucuda değişiyor. Her remote parametresi doğrulanıyor: ID'ler Catalog'dan, slotlar `Inventory.isValidSlot` ile. Toplama, satın alma, karışım ve yumurtada mesafe ve hareket (ışınlanma/hız) kontrolü var. Tarif tablosu sunucuda; istemci sadece kendi keşfettiklerini biliyor. "Yeni / sunucuda ilk" bayraklarını sunucu hesaplıyor. |
| 5 | Hız sınırı | **Tamam** | 8 istemci→sunucu remote'unun hepsi `bind()` üzerinden token-bucket sınırından geçiyor. Veri yüklenmeden istek işlenmiyor. Oyuncu çıkınca sınırlayıcılar, hareket kayıtları ve uyarı zamanları temizleniyor. |
| 6 | Oyuncu metni filtresi | **Tamam (düzeltildi)** | Görünen adlar `TextFilter` ile süzülüyor. **Küçük düzeltme:** Ad artık oyuncu girer girmez arka planda süzülüyor. Önceden ilk duyuru ya da yumurta etiketi filtre yanıtını bekleyebiliyordu. |
| 7 | Mobil ölçekleme | **Riskli** | Arayüz 800×450 tabana göre `UIScale` ile ölçekleniyor (0,7–1,6). En küçük telefonlarda (yaklaşık 568×320) ölçek 0,71'e düşüyor. Alttaki 10 slotlu çanta (~340 px genişlik) ekranın ortasında; sol alttaki joystick ve sağ alttaki zıplama butonuyla çakışıp çakışmadığı **cihazda görülmedi**. Studio'da "iPhone SE" ve küçük Android emülatöründe bakılmalı. |
| 8 | Buton boyutu | **Riskli** | Ana butonlar (kapat, ayarlar, yuvalar) 44–58 px. 0,7–0,8 ölçekte gerçek boyut 31–40 pt'ye iniyor; dokunma için önerilen 44 pt'nin altında. Çözüm `MIN_SCALE`'i yükseltmek değil, çünkü o zaman küçük ekranda arayüz taşar. Küçük ekranda butonları ayrıca büyütmek gerekir. Görsel değişiklik olduğu için cihazda bakmadan yapmadım. |
| 9 | Dokunmatik kontroller | **Tamam** | Bütün etkileşimler `Activated` ve ProximityPrompt ile çalışıyor (dokunma, fare, gamepad). Sonuç kartını atlama dokunuşu, butonlara ve joystick'e gelen dokunuşları (`gameProcessed`) yok sayıyor. |
| 10 | StreamingEnabled | **Tamam (bilinçli kapalı)** | Kapalı. Harita küçük ve uzaktaki Gizemli Yumurta istemcide her zaman bulunmalı (TASARIM.md). Bölgeler eklenince (M21 / Ö31) açılmalı; yumurtaya `ModelStreamingMode = Persistent` verilmeli. |
| 11 | Parça sayısı ve ışık bütçesi | **Riskli** | Sınırlar (<800 parça, ≤2 ışık, Neon ≤20) sadece motor testinde ölçülüyor ve bu test 403 yüzünden hiç çalışmadı. Lune testleri sadece eşya modellerini kontrol ediyor (her biri ≤8 parça). Harita Studio'da bir kez sayılmalı ya da yetki düzelince motor testi çalıştırılmalı. |
| 12 | Döngüler | **Tamam** | Kare başı çalışan işler hafif ve sınırlı: bob/dönüş sadece yakındaki malzemelerde (`ACTIVE_DISTANCE`). Efekt döngüleri bitince bağlantılarını koparıyor. Uzun döngüler 0,2–12 sn aralıkla çalışıyor (kazan yakınlığı, rehber, gökyüzü). Sunucuda kare başı döngü yok. Not: Hud'daki Heartbeat her karede birkaç özellik atıyor; zararsız, ama ileride sadece değişince atanabilir. |
| 13 | Yeni oyuncu "1/3" akışı | **Tamam** | `Tutorial.getStep` adımları: 1 → 2 malzeme topla, 2 → kazana git, 3 → karıştır; testleri var. Rehber izi, tarifte eşi olan malzemeyi gösteriyor (sunucu `guidePartners` gönderiyor). Kazanda doğru çift otomatik seçiliyor. **İlk karışım hiç Gloop olmuyor** ("Başlangıç şansı"). Haritada en az 10 malzeme noktası var. Not: Bilinen tariflerde kamera hareketi kaldırıldı, ama ilk karışım her zaman yeni olduğu için ilk deneyim değişmedi. |
| 14 | Motor içi otomatik test | **Eksik** | Saved sürüm yüklemesi 403 veriyor ("Scope not authorized."). Anahtara Mix Anything için şu yetkiler gerekiyor: **universe-places → Write** ve **luau-execution-session → Read ve Write**. |

**Yayından önce önerdiğim sıra:**
1. API yetkisini düzelt ve motor testini çalıştır. Parça ve ışık bütçesi böylece ölçülür (madde 11 ve 14).
2. Studio'da telefon emülatörlerinde (iPhone SE, küçük Android) arayüze bak: çanta joystick ile çakışıyor mu, butonlar rahat basılıyor mu (madde 7 ve 8).
3. Creator Dashboard'da olgunluk anketini doldur; hedef "Minimal" (tasarım belgesi 0.6).

## Yayın öncesi son düzeltmeler (2026-12-05)
Her madde ayrı commit edildi. Push yapılmadı.

### 1. Eksik sesler: aday ID listesi (`25c5be5`)
- **Neden ses yok:** `SoundCatalog`'da 15 sesin ID'si boş; uyarı bunlardan geliyor. 8 ses için aday ID'ler `docs/SES.md` sonundaki "Aday ses ID'leri" tablosunda.
- **Nasıl doğrulandı:** Adaylar Roblox'un açık Toolbox API'siyle bulundu. Her biri için şunlar API'den kontrol edildi:
  - Türü **Audio**.
  - Yükleyeni **Roblox** ya da Roblox'un lisanslı kütüphanesi **APMOfficial**.
  - Süresi.
- **Doğrulanmayan:** **Sesler dinlenmedi.** Bu yüzden ID'leri kataloğa koymadım; Studio'da Toolbox'tan dinleyip sen seçmelisin.
- **İyi adaylar:**
  - `ui.open`: Roblox_UI_Cute_Pop.
  - `mix.beep`: Roblox 8Bit Blip.
  - `mix.riser`: Roblox 8Bit Riser.
  - `ui.close`: Roblox Soft Click.
  - `mix.drumroll`: APM davul sesleri. Uzunlar (8–9 sn), kesilmeleri gerekir.
  - `music.plaza`: APM Happy Ukulele.
- **Bulunamayanlar:** `ui.boop` ve `crowd.wow` için uygun aday yok; Toolbox'ta elle aranmalı.
- **Liste dışında kalanlar:** 5 ortam sesi (`ambience.*`), `pet.idle` ve `egg.land`.

### 2. "rbxassetid://203785492 … Asset type does not match requested type" — **bulunamadı, düzeltilmedi**
- **Ne olduğu:** Roblox API'sine göre 203785492 bir **ses** dosyası: "Pop Close Sound", bir kullanıcı yüklemiş. Bir şey onu ses dışında bir tür olarak (resim, mesh ya da doku) yüklemeye çalışıyor.
- **Nerede aranıp bulunamadığı:**
  - Repodaki bütün dosyalar: kaynak, paketler, `fabrika/`, ikili dosyalar dahil.
  - `rojo build` ile derlenen place.
  - Git geçmişi.
- **Olası kaynak:** Rojo'nun yönetmediği bir nesne. Ya Studio'daki place dosyasında elle ya da Toolbox'tan eklenmiş bir nesne (ör. bir Decal/ImageLabel'ın Image alanına ses ID'si yazılmış), ya da bir Studio eklentisi.
- **Studio'da bulmak için** Command Bar'a yapıştır:
  ```lua
  for _, d in game:GetDescendants() do
  	for _, p in { "Image", "Texture", "TextureID", "MeshId", "SoundId", "AnimationId", "SkyboxBk", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SkyboxDn" } do
  		local ok, v = pcall(function() return (d :: any)[p] end)
  		if ok and type(v) == "string" and v:find("203785492") then print(d:GetFullName(), p) end
  	end
  end
  ```
- **Sonuç ne gösterirse:**
  - Çıktı bir nesne gösterirse o nesneyi sil ya da doğru ID'yi koy.
  - Hiçbir şey çıkmazsa kaynak bir eklentidir. Eklentileri kapatıp Play ile dene.
- **Durum:** Uydurma bir düzeltme yapmadım.

### 3. Pano ile sayacın çakışması (`95bbf77`)
- **Sorun:** Başlangıç noktasından ve kazandan bakınca keşif panosu ekranın üst ortasına denk geliyor. Coin sayacı tam orada olduğu için "Be the first to discover something!" yazısını kapatıyordu.
- **Çözüm:** Panoyu değil sayacı taşıdım.
  - Panoyu taşımak haritayı değiştirir; bu da motor testini gerektirir (şu an 403) ve sinematik kamera açısını bozar.
  - Coin sayacı artık **sol kenarda, ortanın biraz üstünde**: sohbet penceresinin altında, joystick'in üstünde. Coin'ler yine karttan sayaca uçuyor.
  - İlk dakika rehber çubuğu, sayacın eski yerine, en üste çıktı. Sadece ilk adımlarda görünüyor.
- **Riskler, Studio'da bakılmalı:**
  - Rehber çubuğu ilk dakikada panonun üst kenarına hâlâ değebilir.
  - Mağaza paneli açıkken sayacın sağ ucu panelin altında kalabilir.
- **Testler:** 156 geçti, analiz hatasız.

### Ek: Seçilen sesler, 203785492 hatası ve pano çakışması (2026-12-05)
Her biri ayrı commit edildi. Push yapılmadı. Testler 160/160, analiz hatasız, `rojo build` başarılı.

**1. Ses ID'leri işlendi (`f33cbe9`)**
- **Kataloğa işlenenler:** Seçtiğin 12 ID `SoundCatalog.luau`'ya ve `docs/SES.md` tablosuna işlendi. Hepsinin **Audio** türünde olduğu Roblox API'sinden doğrulandı.
- **`mix.drumroll`:** Sonuç açıldığı anda 0,12 sn'lik sönmeyle durduruluyor (yeni `Sfx.stop`).
- **`music.plaza`:** Döngüde çalıyor, taban ses seviyesi 0.3.
- **`egg.land`:** Oyun başında ID'si önceden yükleniyor. Yükleme başarısız olursa yerine `17208204604` çalıyor (`SoundCatalog.FALLBACK`).
- **Boş kalanlar:** `ambience.Plaza`, `ambience.ToyMarket` ve `pet.idle` boş; Studio uyarısında artık listelenmiyorlar (`SoundCatalog.OPTIONAL`). Bir test, bunlar dışında boş ses kalmadığını kontrol ediyor.
- **Not:** Bazı sesleri Roblox değil Creator Store kullanıcıları yüklemiş. Yayında oldukları için çalmaları beklenir; çalmayan olursa Output'ta "failed to load" görünür.

**2. "rbxassetid://203785492 … Asset type does not match" (`0a9aa4c`)**
- **Sebep:** 203785492 bir **ses** dosyası ("Pop Close Sound"). Kodda hiçbir yerde geçmiyor. Rojo'nun yönetmediği bir nesne onu resim ya da doku olarak kullanıyor. En olası yer, Studio'da `ReplicatedStorage.Assets.Models` içine konmuş bir Toolbox modeli; oyun bu modelleri klonluyor.
- **Düzeltme:**
  - Yeni `Server.AssetAudit` sunucu açılırken, dünya kurulmadan ve modeller klonlanmadan önce, place içindeki bütün resim/doku/mesh alanlarını tarıyor ve bu ID'yi temizliyor.
  - Temizlediği yeri tam yoluyla Output'a yazıyor (`[AssetAudit] ...`).
  - Ses alanında bu ID'ye dokunmuyor.
  - Yanlış ID listesi saf `Shared.AssetRules` modülünde; testleri var.
- **Senin yapacağın:** Studio'da Play'e basınca Output'ta `[AssetAudit]` satırı çıkacak. O nesneyi Studio'da kalıcı olarak düzelt (ya da sil); bu düzeltme sadece çalışma anında temizliyor.
  - Satır çıkmaz ama hata sürerse kaynak bir **Studio eklentisidir**; oyun kodu ona erişemez. Eklentileri kapatıp dene.
- **Doğrulanmadı:** Studio'da denenmedi; hatanın gerçekten kaybolduğu Play ile görülmeli.

**3. Pano ile sayaç çakışması (`95bbf77` + `5a0f3c2`)**
- **İlk düzeltme:** Coin sayacı sol kenara taşınmıştı (`95bbf77`). Ama "1/3" rehber çubuğu sayacın eski yerine geçmişti ve panonun "Be the first to discover something!" yazısını hâlâ kapatabiliyordu.
- **Hesap:** Kamera açısına göre kabaca hesapladım: başlangıç noktasından ve kazandan bakınca pano ekranın üstten ~%3–19'luk şeridine denk geliyor.
- **Şimdi:** Üst %20 boş tutuluyor (`BILLBOARD_CLEAR`). Rehber çubuğu ve duyuru yazısı panonun hemen altında.
- **Doğrulanmadı:** Hesap varsayılan kamera mesafesine dayanıyor. Studio'da başlangıç noktasında ve kazanın önünde bir kez bakılmalı; gerekirse `BILLBOARD_CLEAR` değeri (Hud.luau) ayarlanabilir.

## Açılış spawn'ı ve merak turu (2026-12-05)
Tek commit'te. Push yapılmadı. Testler 172/172 (14 yeni), analiz hatasız, `rojo build` başarılı.

**Spawn**
- **Konum:** (0, 55), güney taş yolunun başı. Yüzü kazana ve panoya dönük; Mix Bilgisayarı'ndan 43 stud uzakta.
- **Görüş:** Bir harita testi, doğulan yerden Okyanus ve Slime Lab bölgelerinin görüş açısında (16:9 ekranda ±48°) olduğunu ve önlerinde uzun bir nesne bulunmadığını doğruluyor. Kazan ve panonun görüşü zaten testliydi.
- **Kalabalık giriş:** Aynı anda girenler 10×10'luk spawn zemininde 7 farklı noktaya dağıtılıyor; aralarında en az 3 stud var (test). Sunucu, karakteri doğduğu anda boş noktaya taşıyor.

**Merak turu**
- **Ne zaman oynar:** Sadece ilk girişte. Kayıtta `introSeen` var. Turdan önce oynamış (karışım yapmış) oyuncular turu görmez.
- **Akış:** 5 durak, toplam 7,8 sn, verdiğin kamera noktaları ve yazılarla (EN/TR, oyuncunun diline göre).
- **Tur sırasında:** Arayüz gizli, karakter hareket edemiyor.
- **Atlama:** "Atla ▶" butonu, dokunma ya da herhangi bir tuş.
- **Bitince:** Kontrol hemen geri geliyor, "1/3" çubuğu ve ışıltılı iz çıkıyor.
- **Tekrar izleme:** Ayarlarda "🎬 Turu tekrar izle".
- **Yeni durak:** Durak listesi veri olarak tutuluyor; portal için tek satır eklemek yetiyor (test bunu da deniyor).

**Bilmen gerekenler**
- **"Efektleri azalt" ayarı henüz yok.** M33 (Ö11) görevinde gelecek. Turun 4 sn'lik sürümü hazır ve testli; ayar gelince bağlanacak.
- **Gökyüzü teması:** (0, 55) Pazar bölgesinin içinde kalıyor (bölge kenarı z = 50). Bu yüzden oyuncu doğunca gökyüzü ve renkler Pazar temasında, nötr meydan temasında değil.
  - Nötr başlamasını istersen spawn'ı z ≈ 40'a çekmek yeterli; Bilgisayar'a 28 stud kalır, 30 kuralı için biraz daha ayarlamak gerekir.
  - Şimdilik verdiğin konumu korudum. ZoneSky testi "meydan nötr" olarak güncellendi.
- **Motor içi test:** Harita değiştiği için çalıştırdım; yine 2. adımda 403 "Scope not authorized." verdi. Görüş ve dağılım sadece Lune testleriyle doğrulandı.
- **Studio'da bakılmalı:**
  1. Tur kamerasının duraklarda gerçekten güzel kare verdiği.
  2. Bölgelerin spawn'dan telefonda da göründüğü.
  3. Turdan sonra kameranın oyuncunun arkasına yumuşak geçtiği.

## Ses dengesi: arka plan müziği yok, bölge ortam sesleri (2026-12-05)
Tek commit'te. Push yapılmadı. Testler 175/175, analiz hatasız, `rojo build` başarılı.

İlk ses-dengesi isteği (müzik 0.12, 20–40 sn ara, üç kaydırıcı) üzerinde çalışırken yeni yaklaşım geldi; sonuçta **sadece ikinci istek** uygulandı.

- **Sürekli müzik kaldırıldı:** `music.plaza` silindi.
  - Yerine `jingle.discover` geldi (0.45); yeni keşifte ve yumurtadan sonuç çıkınca crowd.wow ve keşif fanfarıyla birlikte çalar.
  - `music.event` (0.3, döngü) saat başı etkinlik için hazır, şimdilik hiçbir yerden çağrılmıyor.
  - İkisinin de ID'si boş; seçince `SoundCatalog.luau`'da tek satır.
- **Bölge ortam sesleri (hepsi 0.08):**
  - Her ses bölgenin merkezinde 3B çalar: InverseTapered, 15 stud'a kadar tam, 60 stud'da sıfır.
  - Bölgeler arası geçiş 1,5 sn'de kayarak olur.
  - Seslerin dağılımı:

    | Bölge | Ses | ID |
    |---|---|---|
    | Meydan | kuşlar + rüzgâr | boş |
    | Ocean | dalgalar | 137826155053556 |
    | Slime Lab | fokurdama | 318794788 |
    | Volcano | aynı fokurdama, 0.85 hızla daha pes | 318794788 |
    | Toy Market | rüzgâr çanları | boş |

- **Seviyeler:**
  - mix.drumroll, mix.riser ve crowd.wow 0.45.
  - ui.boop, ui.open, ui.close ve mix.beep 0.25.
- **Ducking:**
  - Karıştırma gösterisi, sinematik, sonuç kartı ve yumurta açılışı boyunca ortam sesleri 0,4 sn'de %40'a iner, bitince 1 sn'de geri gelir.
  - Üst üste gelen gösteriler süreyi uzatır, kısaltmaz.
  - Efektler kısılmaz.
- **Ayarlar:** İki kaydırıcı var: Ortam (varsayılan 60) ve Efektler (varsayılan 100; SFX, UI ve anlık müzik).
  - Parmakla sürüklenir.
  - Değer, parmak kalkınca sunucuya gider ve %1 adımlarla kaydedilir.
  - Eski dört gruplu kayıtlar yeni varsayılanlardan başlar.
- **Tek tablo:** Seviyeler `SoundCatalog.luau`'da: ses başına `entry(...)` satırı ve `DEFAULT_SETTINGS`, `DUCK`, `AMBIENCE`, `LOOP_SPEED`.
- **Testler:** Seviye sınırları, arka plan müziği olmaması, kaydırıcı-grup eşlemesi, ducking (%40 ve süre uzatma), kayıt doğrulama.

**Studio'da bakılmalı**
- Ortam seslerinin bölgede duyulup 60 stud'da sönmesi.
- Kaydırıcının telefonda rahat sürüklenmesi.
- Volcano fokurdamasının pes ve hoş durması.
- Meydan ve Pazar sessiz kalıyor; ID'ler seçilince doluyor.

## Gizli Keşif Noktaları (2026-12-05)
Tek commit'te. Push yapılmadı. Testler 190/190 (15 yeni gizli nokta testi ve tarif ile element testleri), analiz hatasız, `rojo build` başarılı.

**Kararlarına göre**
- Rainbow Dust, Okyanus bölgesinde, kendi aday listesiyle duruyor.
- Bulut Pofu için Pazar'daki dükkânın arkasına küçük bir parkur eklendi: 9 bulut basamağı, en fazla 12 stud yükseklik, toplam 18 parça.
- Elementler çantaya giriyor.

**Neler var**
- **Elementler:** 5 özel element, 34 aday nokta ve 10 yeni tarif (2'şer). Her elementin katalizör işareti var. Elementler dükkânda satılmıyor; test bunu doğruluyor.
- **Sunucu:**
  - Her elementi rastgele bir adaya koyuyor ve 15 dk'da bir başka adaya taşıyor; aynı aday art arda gelmiyor.
  - Her sunucunun kendi tohumu var.
  - Toplama kişisel, her yerden bir kez, günlük sınır yok. Mesafe, hareket ve hız sınırı kontrolleri yapılıyor.
- **İstemci:**
  - Noktada hafif ışıltı ve ışık var; yakındayken ışıltı sesi çalıyor. Toplanan nokta soluk görünüyor.
  - Her toplamada +1 uçuşu var; tür ilk kez bulununca "Gizli element bulundu!" şeridi çıkıyor.
- **Book → Harita sekmesi:** Bölge başına bulunan türleri gösteriyor; bulunmayanlar "?".
- **Olay ve kanca:**
  - `zoneSecretsComplete` olayı `ServerStorage.SecretEvents.ZoneSecretsComplete` altında.
  - Pet için `SecretSpotsView.NearestChanged` kancası hazır.

**Testler**
- Aday seçimi: sabit tohumla 400 adım, aynı aday art arda hiç gelmiyor ve her aday en az bir kez seçiliyor.
- Aynı tohum aynı yerleri, farklı tohum farklı yerleri veriyor.
- 15 dk rotasyon: 899. saniyede taşınmıyor, 900'de hepsi taşınıyor; uzun bir duraklamada tek kez taşınıyor.
- Kişisel toplama: Alice'in toplaması Bob'unkini etkilemiyor; aynı yer ikinci kez toplanmıyor; 34 yerin hepsi art arda toplanabiliyor.
- Hatalı girdi, dolu çanta, kayıt temizleme.
- Harita sayımı: aynı türden iki yer bir tür sayılıyor.
- `zoneSecretsComplete` bir kez ateşleniyor.
- Aday güvenliği ve bulut basamaklarının zıplanabilirliği.

**Bilmen gerekenler**
- **Sesler geçici:** Element sesleri, ışıltı ipucu ve "bulundu" sesi Roblox'un yerleşik geçici sesleri. Yeni anahtarlar SES.md'de; ID seçimini sana bırakıyorum.
- **Motor içi test:** Harita değiştiği için çalıştırdım; yine 2. adımda 403 "Scope not authorized" verdi. Ölçüler ve görüş sadece Lune testleriyle doğrulandı.
- **Studio'da bakılmalı:**
  - Bulut basamaklarının telefonda rahat zıplanması.
  - Işıltının "fark edilir ama bağırmayan" kıvamda olması.
  - Harita sekmesinin küçük ekranda sığması.
  - Lav Kristali'nin tehlikeli değil, sıcak ve parlak görünmesi.
- **Henüz yok:**
  - Düşük grafik kalitesinde parçacıkları azaltma: 7d maddesinde gelecek.
  - Pet'in elemente bakıp zıplaması: kanca hazır, pet büyümesi gelince bağlanacak.

## Yayın öncesi 7 madde (2026-12-05)
Her madde ayrı commit'te. Push yapılmadı.

### 1. Mix paneli sonuç gösterisini kapatmıyor
- **Sorun:** Karıştırma bitince oyuncu hâlâ Mix Bilgisayarı'nın yanında duruyor. Panel hemen yeniden açılıp sonuç kartını ve "… ilk kez keşfetti!" duyurusunu kapatıyordu.
- **Çözüm:** `Shared.PanelGate`.
  - Gösteri sürerken panel kapalı kalıyor: karıştırma, açılış, sonuç kartı, duyuru ve yumurta uçuşu.
  - Gösteri, kart ve duyuru ekrandan 0,5 sn boyunca kalkınca bitmiş sayılıyor. Takılı kalırsa en geç 30 sn sonra kendiliğinden bitiyor.
  - Gösteriden sonra panel kendiliğinden açılmıyor. Oyuncu "Karıştır" prompt'una basınca ya da uzaklaşıp yeniden gelince açılıyor.
  - Gösteri sırasında prompt'a basmak paneli açmıyor.
- **Testler:** 5 yeni test (`tests/panelgate.spec.luau`).

### 2. Bubble Tea ikonu boştu
- **Sebep:** 🧋 emojisi Unicode Emoji 13 sürümüyle gelmiş; Roblox'un emoji fontu bunu çizmiyor, boş kutu çıkıyor.
- **Çözüm:** 🥤 yaptım.
- **Yeni test (`tests/icons.spec.luau`):**
  - Tüm malzemelerin, özel elementlerin ve 40 sonucun (çanta, panel ve uçuşta temel malzemenin ikonunu kullanıyorlar) ikonu var mı?
  - İkonlarda Emoji 13 ve sonrası bir karakter var mı? Varsa test kırmızı yanıyor.
- **Not:** Slime'ın 🟢 ve İnci'nin 🦪 ikonları Emoji 12. 🟢 sorunsuz göründüğü için Emoji 12'yi destekli saydım. Studio'da 🦪 boş görünürse 🐚 yapılır.

### 3. Şablondan kalan SpawnLocation
- **Çözüm:** Yeni `Server.SpawnAudit`, sunucu açılışında harita kurulduktan hemen sonra çalışıyor.
  - `Workspace.MixWorld.PlayerSpawn` dışındaki bütün SpawnLocation'ları `Enabled = false` yapıyor.
  - Kapattığı her birini Output'a `[SpawnAudit] disabled stray SpawnLocation …` diye, sonunda da toplam sayıyı yazıyor.
  - Sonradan eklenen SpawnLocation'lar da kapatılıyor.
  - Bunlar `print` ile yazılıyor, uyarı (`warn`) değil.
- **Testler:** İzin verilen yol, harita kurulduktan sonra çalışması, harita spawn'ının adı ve yeri.

### 4. Tur kamerası duraklar arasında yüksekten kavis çiziyor
- **Önceki:** Kamera iki durak arasında düz bir çizgide kayıyordu; Okyanus → Slime geçişi alçaktan, Mix Bilgisayarı'nın yanından geçiyordu.
- **Şimdi:** Kamera her geçişte 25 stud yükseklikteki bir ara noktadan kavis çiziyor (`IntroTour.arcPoint`). Okyanus → Slime geçişi meydanın üstünden geçiyor.
  - Zaten yüksekten başlayan geçiş (genel görünüm → Okyanus) düz kalıyor.
  - Sine yumuşaklığı korunuyor. İlerlemeyi bir `NumberValue` tween'i taşıyor, yani her karede çalışan yeni bir döngü yok.
- **Test:**
  - Kavisin ortası en az 25 stud yüksekte.
  - Hiçbir geçiş uçlarından daha alçağa inmiyor.
  - Kamera Mix Bilgisayarı'na 12 stud'dan fazla yaklaşmıyor; tek istisna, durağın kendisi daha yakın olan pano çekimi.

### 5. Pet görünmüyordu
- **Sebep:** Pet sadece kuşanınca görünüyordu ve hiçbir şey otomatik kuşanmıyordu. Plush Shark çantada duruyordu ama kuşanılmamıştı.
- **İlk pet:** Oyuncunun ilk gerçek pet'i (Gloop sayılmaz) keşfedilince kendiliğinden kuşanılıyor. Yumurtadan çıkan pet de buna dahil. Kartın altında "🐾 {ad} artık seninle!" notu çıkıyor.
- **Sonraki pet'ler:** Sonuç kartında "🐾 Yanıma al / Equip" butonu var. Kart bu buton için 6 sn bekliyor. Pet zaten kuşanılıysa buton çıkmıyor. Yumurtadan çıkan eşyalarda eski "Hemen giy!" butonu kaldı.
- **Items paneli:** "🐾 Pet'ler" ve "🎒 Eşyalar" sekmeleri var. Pet'ler önce geliyor. Pet satırındaki buton "Yanıma al".
- **Takip:** Pet artık karaktere yapıştırılmış değil. Omzun yanında, biraz arkada süzülüp oyuncuyu takip ediyor, koşunca ya da dönünce hafifçe geride kalıyor. Bunu her karede çalışan bir betik değil, fizik kısıtları (AlignPosition ve AlignOrientation) yapıyor. Pet'in fiziğini oyuncunun kendi cihazı hesaplıyor.
- **Kayıt:** Kuşanılan pet kayıtta tutuluyor ve yeniden doğunca geri geliyor (`data.equipped`, karakter eklenince yeniden takılıyor).
- **Testler:** 5 yeni test (`tests/petequip.spec.luau`).
- **Studio'da bakılmalı:** Pet'in takip mesafesi ve hızı; telefonda karakter zıplarken titreme olup olmadığı.

### 6. 203785492 uyarısı: kod değişmedi, not
- **Kaynak:** Bu ID projenin hiçbir yerinde kullanılmıyor. Sadece `AssetRules` (yasaklı listesi) ve testlerinde geçiyor.
- **Neden düzeltmiyorum:** `AssetAudit`, sunucu açılırken oyunun kendi nesnelerinde bu ID'yi yanlış alana yazılmış bulursa temizliyor. Ama Studio eklentilerinin kendi arayüzüne (CoreGui ve eklenti nesneleri) erişemiyor; erişmemesi de gerekiyor.
- **Sonuç:** Uyarı yayınlanmış oyunda çıkmıyor, sadece Studio'da çıkıyorsa bir Studio eklentisinden geliyordur. Bu durumda dokunmuyorum.
- **Kontrol için:** Studio'da eklentileri kapatıp (Plugins → Manage Plugins) oyunu yeniden çalıştırınca uyarının kaybolması bunu doğrular.

### 7. Kontrol
- **Lune testleri:** 206/206 geçiyor. Bu turda 26 yeni test eklendi: panel, ikon, SpawnAudit, tur kavisi ve pet.
- **Analiz ve build:** `scripts/analyze.sh` hatasız (çıkış 0); `rojo build` başarılı.
- **Output'ta yeni uyarı:**
  - Bu 5 düzeltme hiç yeni `warn` eklemedi. Koddaki 7 `warn` çağrısının hepsi önceden vardı ve sadece gerçek bir hata ya da hile şüphesinde yazıyor.
  - SpawnAudit `print` ile yazıyor.
  - Yeni ses anahtarlarının ID'si ya dolu ya da "boş kalabilir" listesinde, yani eksik ses uyarısı çıkmayacak.
- **Motor içi test:** Yine 2. adımda 403 verdi (Saved yükleme izni yok). Bu yüzden Output'u ben göremiyorum; Studio'da bir kez açıp bakman gerekiyor.

## Akıcılık ve yükleme (7a–7f)

### 7c. Harita parça ayarları ve birleştirme
Harita kodla kurulmaya devam ediyor (hazır model yok).
- **`Shared.PartRules`:** MapBuilder kurduğu her sabit parçaya bu kuralları uyguluyor. Dükkâncı karakterine dokunulmuyor.
  - **Anchored:** Hepsi.
  - **CanTouch:** Hiçbiri. Haritada `Touched` kullanan parça yok.
  - **CastShadow:** Sadece ada üstündeki büyük ve dolu parçalar. 3 stud'dan küçük süsler, yarı saydam parçalar, zemin ve yollar ile uzak manzara (gökyüzü simgeleri, adacıklar, şelaleler, bulutlar, balon) gölge düşürmüyor.
  - **CanCollide ve CanQuery:** Uzak manzarada kapalı. Yürünen her şey (çit, görünmez çit koruması, bulut basamakları) aynen kalıyor.
- **Birleştirme:** Çitin görünmez koruma parçaları 40'tan 20'ye indi (iki çit parçasına bir düz duvar).
- **Ölçüm:** `lune run scripts/count_parts`, haritayı Studio olmadan, Lune'un Roblox kütüphanesiyle kuruyor ve sayıyor.

| | Öncesi | Sonrası |
|---|---|---|
| Harita parçası | 404 | 384 |
| CastShadow açık | 306 | 212* |
| CanCollide açık | 209 | 189 |
| CanQuery açık | 275 | 189 |
| CanTouch açık | 279 | 0 |
| Anchored olmayan | 0 | 0 |

\* Lune'da vitrin eşyaları gerçek boyutlarında kurulamıyor (77 parça varsayılan 4 stud boyutunda sayılıyor). Oyunda bunlar 1,4 stud'dan küçük, yani gölge düşürmüyor. Gerçek sayı yaklaşık 212 − 77 = **~135**.

Bu sayılara malzeme noktaları (oyuncu sayısına göre 10–23 nokta, her biri 3–9 parça), gizli noktalar (5 nokta, her biri 3–5 parça) ve oyuncuların pet'leri dahil değil.

- **Test:** `tests/partrules.spec.luau`. Görünmez çit korumasının oyuncuyu hâlâ durdurduğunu da kontrol ediyor.
- **Motor içi test:** Harita değişti; yine 2. adımda 403 verdi.

### 7d. Her karede çalışan döngüler, parçacıklar, kalite seviyesi
**Her karede çalışan bağlantılar (RenderStepped, Heartbeat, Stepped, BindToRenderStep)**

| Yer | Öncesi | Sonrası |
|---|---|---|
| `IngredientBob`: malzemelerin süzülüp dönmesi | Sürekli RenderStepped (23 model) | **Yok**: her model kendi ana parçasına yerel olarak kaynaklı, sonsuz Sine tween ile süzülüp sallanıyor |
| `Hud`: demleme çubuğu, panel kapısı, geri sayım yazısı | Sürekli Heartbeat | **Yok**: çubuk tween ile doluyor; kapı ve yazı saniyede 10 kez kontrol ediliyor |
| `EggHunt`: ekran dışındaki yumurtayı gösteren ok | RenderStepped, sadece yumurta varken | Aynı (ok kamerayla birlikte dönmeli) |
| `Effects`: malzeme düşüşü, yumurta uçuşu, boru akışı, kazan sarsıntısı, açılış | 5 adet, kısa süreli; iş bitince kendini kapatıyor | Aynı |
| `Hud`: sonuç kartındaki modelin dönmesi | Kısa süreli; kart açıkken | Aynı |
| `IntroTourView`: tur | Tur boyunca bekleme döngüsü | Aynı. Kamera kavisi tween ile |

**Özet:** Sürekli çalışan döngü sayısı 3'ten 1'e indi (sadece yumurta varken çalışan ok kaldı). Kısa süreli 7 döngü aynı kaldı. `tests/quality.spec.luau` bu bütçeyi dosya dosya sayıyor; yeni bir kalıcı döngü eklenirse test kırmızı yanar.

**Parçacık sınırı ve grafik kalitesi (`Shared.Quality`, `Client.QualityView`)**
- **Sınır:** Her parçacık yayıcısı saniyede en fazla 20 parçacık, tek seferde en fazla 30 parçacık üretebiliyor.
- **Düşük kalitede:** Oyuncunun grafik kalitesi 1–3 ise (`UserGameSettings.SavedQualityLevel`) şunlar oluyor:
  - Parçacıklar %40'a iniyor.
  - Eski tip efektler (Sparkles, Fire, Smoke) kapanıyor.
  - Işıklar yarı parlaklığa iniyor ve gölge düşürmüyor.
- **"Otomatik" kalite:** Normal sayılıyor, çünkü Roblox orada ayrıntıyı zaten kendisi düşürüyor.
- **Ayar değişince:** Oyuncu oyun sırasında kaliteyi değiştirirse hemen yeniden uygulanıyor.
- **Kendi hızını ayarlayan efektler:** Kazan kabarcıkları, buhar, konfeti, parlama ve gizli nokta ışıltısı hızlarını aynı bütçeden alıyor.

### 7e. Işık ve malzemeler
Çoğu zaten yerindeydi; iki değer istediğin seviyeye çekildi.
- **Lighting.Technology:** Future. Değişmedi.
- **Atmosphere Density:** 0.28'den 0.25'e indi (hafif sis). Meydan gökyüzü teması da 0.25 oldu; böylece oyun başlarken ilk geçişte sis zıplamıyor.
- **Bloom:** Intensity 0.3, Threshold 2 ve Size 18 ile zaten hafif.
- **ColorCorrection:** Saturation 0.15 kaldı, Contrast 0.05'ten 0.08'e çıktı.
- **Zemin malzemeleri:**

  | Yer | Malzeme |
  |---|---|
  | Ada | Grass |
  | Meydan | Slate |
  | Yollar | Cobblestone |
  | Okyanus | Sand |
  | Volkan | Basalt |
  | Pazar | Pavement |
  | Slime Lab | Slate |

- **Test:** `tests/lighting.spec.luau`, `default.project.json` dosyasını ve meydan temasını birlikte kontrol ediyor.

### 7a. Yükleme ekranı
- **Ne var:** `src/first` klasörü ReplicatedFirst/Loading'e bağlı. `LoadingScreen.client.luau` en başta çalışıyor ve Roblox'un varsayılan yükleme ekranını kaldırıyor.
  - Mor arka planda koyu bir kazan, yeşil sıvı ve yukarı süzülen üç kabarcık (tween) var.
  - Altında "Karıştırılıyor… / Mixing…" yazısı (oyuncunun diline göre) ve altın renkli bir ilerleme çubuğu var.
  - Ekran her boyutta aynı oranda ölçekleniyor.
- **Ne kadar kalıyor:** Üç aşama bitene kadar:
  1. Oyun yüklenmesi (%20).
  2. Haritanın kurulması (%30). Sunucu, harita ve gizli noktalar kurulunca `MixWorld`'e `Ready` işareti koyuyor.
  3. `ContentProvider:PreloadAsync` (%50). Haritanın tamamı (kazan, pano, bölge parçaları), varsa Studio modelleri ve bölge ortam sesleri önceden yükleniyor. Çubuk her yüklenen varlıkta ilerliyor.
- **Bitince:** Ekran 0,6 sn'de kayboluyor. En fazla 12 sn bekliyor; aşarsa yine açılıyor.
- **İkonlar:** Emoji oldukları için yüklenecek dosyaları yok.
- **Kurallar:** `LoadingRules` saf ve testli.

### 7b. Tur yüklemeden sonra başlıyor; Persistent harita
- **Tur:** Yükleme ekranı kalkınca başlıyor (oyuncuda `LoadingDone` işareti). En geç 15 sn sonra yine de başlıyor.
- **StreamingEnabled açılırsa:** Tur başlarken her durağın baktığı nokta ve kamera noktası için `RequestStreamAroundAsync` çağrılıyor. İlk durak için en fazla 1 sn bekleniyor; kalanlar tur sürerken yükleniyor. Şu an StreamingEnabled kapalı, yani bu kısım devrede değil ama hazır.
- **Persistent:** `MixWorld` artık Folder değil, `ModelStreamingMode = Persistent` olan bir Model. Kazan, pano, bölge tabelaları ve geri kalan bütün harita tur sırasında hiç boş ya da parça parça görünmüyor. Harita küçük (~384 parça) olduğu için tamamının kalıcı olması sorun değil.
- **Testler:** `tests/loading.spec.luau`, 5 test.
- **Studio'da bakılmalı:** Yükleme ekranının telefonda nasıl göründüğü ve ilk görüntüye kadar geçen süre.

### 7f. Kod tarafı öncesi/sonrası (kare hızı ve bellek Studio'da senin ölçümün)
| | Öncesi | Sonrası |
|---|---|---|
| Harita parçası | 404 | 384 |
| Gölge düşüren parça | 306 | ~135 (Lune'da sayılan: 212, nedeni 7c'de) |
| CanTouch açık | 279 | 0 |
| CanQuery açık | 275 | 189 |
| Sürekli her karede çalışan döngü | 3 | 1 (sadece yumurta varken) |
| Kısa süreli her karede döngü | 7 | 7 |
| Parçacık hızı sınırı | yok | 20/sn (düşük kalitede ×0,4) |

## 8. Bölge dosyaları
- **Yer:** `src/shared/Zones/` altında `Volcano.luau`, `Ocean.luau`, `ToyMarket.luau`, `SlimeLab.luau` ve onları yükleyen `init.luau`.
- **Her dosyada:** ad (EN/TR), yön, malzemeler, zemin rengi ve malzemesi, gökyüzü teması, ortam sesi (id ve hız), gizli nokta elementleri ve adayları, Studio model adı.
- **Bu dosyalardan okuyanlar:**
  - `MapLayout.Zones` ve `MARKET_ZONE` (`market = true` olan bölge)
  - `ZoneSky.Themes`
  - `SoundCatalog` (`ambience.*` ve `LOOP_SPEED`)
  - `SecretSpots.Elements`
  - `Strings` (`zone.*`)
- **Eski listeler:** Kaldırıldı.
- **Davranış:** Değişmedi.
  - Harita yine 384 parça.
  - Bütün eski testler aynı sonuçla geçiyor (sıra, adaylar, temalar, sesler).
- **Yeni bölge = yeni dosya:** Yeni bölge eklenmedi.
  - Kodla yazılmış süsü olmayan bir bölgenin ortasına basit bir işaret taşı konur.
  - `ReplicatedStorage.Assets.Models.Zone_<Bölge>` diye bir Studio modeli varsa, kodla kurulan orta parçanın yerine o kullanılır.
- **Testler:** `tests/zones.spec.luau`, 4 test:
  - her dosya yükleniyor ve sıra sabit
  - her dosyada gerekli alanlar var
  - beş tüketici de dosyalardan okuyor
  - başka bir yerde elle yazılmış bölge listesi kalmadı
- **Motor içi test:** Yine 2. adımda (kaydetme) 403 verdi: "Scope not authorized". Anahtarın Place kaydetme yetkisi yok.
- **Sonuç:** Testler 224/224, `scripts/analyze.sh` hatasız geçiyor, `rojo build` sorunsuz.

## ACİL: avatar görünmüyor / toplama yok / kamera yere bakıyor (2026-12-05)

### 1. Tur ve yükleme bitişi: tek "restore"
**Bulunan zayıflıklar**
- Turun hareket döngüsünde bir hata çıkarsa `finish()` hiç çağrılmıyordu. Kamera `Scriptable` modunda, oyuncu kontrolleri kapalı ve HUD gizli kalıyordu. Bu, "kamera yere bakıyor, yürüyemiyorum" belirtisiyle tam örtüşüyor.
- Tur bitişinde `CameraSubject` geri verilmiyordu. Tur sırasında karakter yeniden doğarsa kamera eski (silinmiş) karakterde kalabiliyordu.
- Kamera, son tur karesinden (aşağı bakan bir açı) normal kameraya geçiyordu.

**Yapılan**
- **`Client.ControlRestore.restore`:** Tek fonksiyon, beş adım. Her adım kendi pcall'ı içinde çalışıyor; biri hata verse de diğerleri yine yapılıyor.
  1. Tur/yükleme arayüzünü kaldırır.
  2. Karakterin bütün parçalarında `LocalTransparencyModifier = 0` yapar.
  3. `Controls:Enable()` çağırır.
  4. Kamerayı karakterin arkasına koyar, `CameraType = Custom` yapar, `CameraSubject = Humanoid` verir.
  5. HUD'u gösterir.
- **Turdan çıkış yolları:** Hepsi aynı `finish()` fonksiyonuna, oradan da restore'a gidiyor:
  - normal bitiş
  - Atla butonu veya herhangi bir tuş/dokunuş
  - turda hata (`xpcall`)
  - zaman aşımı (tur süresi + 4 sn güvenlik ağı)
  - tur sırasında yeniden doğma ya da ölme
  - tur başlarken hata
- **Yükleme ekranı:** Yükleme hata verse de ekran mutlaka kapanıyor ve `LoadingDone` mutlaka konuyor (pcall + `close()` + 13 sn güvenlik ağı).
- **Testler:** `tests/controlrestore.spec.luau`, 5 test.
  - Sahte kamera, karakter, kontrol ve arayüz nesneleriyle her adımın sonucunu kontrol ediyor.
  - Bir adım hata verdiğinde diğerlerinin yine yapıldığını kontrol ediyor.
  - Bütün çıkış yollarının restore'a gittiğini kontrol ediyor.

### 2. PartRules sadece süse uygulanıyor
- **Sorun:** 7c'deki kural haritadaki her parçaya uygulanıyordu ve CanTouch'ı hepsinde kapatıyordu. Dükkân, Mix Bilgisayarı, kazan, PlayerSpawn ve vitrin "Satın al" noktaları da buna dahildi.
- **Yeni kural:** `PartRules.isDecor` sadece düz süs parçaları için true veriyor. Şunlar hiç değişmeden kalıyor:
  - SpawnLocation
  - içinde ProximityPrompt, ClickDetector veya TouchTransmitter olan parçalar
  - oyun özelliği (attribute) taşıyan parçalar
  - adıyla: Shop, MixComputer, Cauldron, CauldronLiquid, PlayerSpawn, DisplayAnchor, DisplayTable
  - klasörüyle: IngredientSpawns, SecretSpots, ShopDisplays
- **Prompt taşıyan parçalarda CanTouch ve CanQuery artık açık:**
  - malzeme noktaları ("Al")
  - gizli noktalar ("Topla")
  - vitrin noktaları ("Satın al")
  Bu parçalar CanCollide kapalı olduğu için oyuncuyu engellemiyor.
- **Sayılar:** Haritada CanTouch açık parça 0'dan 20'ye çıktı, CanQuery açık parça 189'dan 203'e çıktı. Parça sayısı yine 384.
- **Testler (`tests/partrules.spec.luau`):**
  - Hangi parçanın süs sayıldığını kontrol eden saf kural testleri eklendi.
  - Ayrıca harita Lune'da gerçekten kuruluyor (`lune run scripts/count_parts flags`). Shop, MixComputer, Cauldron, PlayerSpawn ve DisplayAnchor'da CanTouch ve CanQuery'nin açık kaldığı kontrol ediliyor.
  - Toplama ve gizli nokta toplama testleri bu ayarlarla geçiyor (233/233).
- **Motor içi test:** Yine 2. adımda (kaydetme) 403 verdi: "Scope not authorized".

### 3. Yükleme ekranı sadece harita ve karakteri bekliyor; tur hemen başlıyor
- **Yükleme ekranı sadece iki şeyi bekliyor:**
  1. Haritanın kurulduğu bayrak (`MixWorld` üzerindeki `Ready`).
  2. Karakter (`CharacterAdded` ve `HumanoidRootPart`).
- **Artık beklenmeyenler:** `game:IsLoaded`, sesler, animasyonlar, uzak modeller ve PreloadAsync.
- **Ekran kapanışı:** Bu ikisi hazır olur olmaz ekran 0,35 sn'de yumuşakça kapanıyor ve `LoadingDone` konuyor.
  - İlk girişte tur hemen başlıyor.
  - Turu daha önce görmüş oyuncu aynı kurallarla direkt oyuna geçiyor.
  - Üst sınır yine 12 sn.
- **PreloadAsync:** Ekran kapandıktan sonra arka planda çalışıyor (harita, Studio modelleri, bölge ortam sesleri). Tur bu sırada oynuyor; hiçbir şeyi bekletmiyor.
- **Tur:** Karakteri, HumanoidRootPart'ı ve Humanoid'i bekliyor. Hiçbiri yoksa restore yapıp çıkıyor.
- **Testler:** `tests/loading.spec.luau`, 7 test.
  - `load()` gövdesinde PreloadAsync, IsLoaded, Sound veya Animation bekleyen bir satır olamaz.
  - Arka plan yüklemesi `LoadingDone`'dan sonra başlamalı.
  - Bütün ölçüm işaretleri yerinde olmalı.

**[LoadTiming] ölçümü (Studio çıktısında)**
- Her satır, yükleme ekranı betiğinin başlangıcından (istemcide ilk çalışan kod) geçen süreyi yazar. Yanında istemcinin oyun saati de var: `time()`.

  | Satır | Ne zaman yazılıyor |
  |---|---|
  | `[LoadTiming] mapReady` | Harita kuruldu bayrağı geldi |
  | `[LoadTiming] characterReady` | Karakter ve HumanoidRootPart geldi |
  | `[LoadTiming] screenClosed` | Yükleme ekranı kapandı |
  | `[LoadTiming] firstState (tour plays)` veya `(tour seen, straight into the game)` | Sunucudan ilk oyuncu verisi geldi |
  | `[LoadTiming] tourFirstFrame` | Turun ilk karesi |
  | `[LoadTiming] preloadDone` | Arka plan yüklemesi bitti |

- **Hedef:** `tourFirstFrame` ≤ 3 sn. Bu VPS'te Studio olmadığı için ölçemedim; değerleri Studio'da Play ile senin okuman gerekiyor.
- **Hedef aşılırsa:** Önce `firstState` satırına bak. Tur, oyuncu verisi (ProfileStore) yüklenince başlıyor, çünkü "turu gördü mü" bilgisi kayıtta. Gecikme oradaysa çözüm veri yükleme tarafında aranmalı.

### 4. Studio Play elle kontrol listesi
Her kontrolü hem ilk giriş hem tekrar giriş durumunda yap. İlk giriş için Play'den önce Studio'da kaydı sıfırla (`introSeen = false`); tekrar giriş için sıfırlama yapma. Her maddeyi ✅ veya ❌ ile işaretleyip bana geri yazman yeterli.

**A. Yükleme ve tur**
- [ ] 1. Play'e basınca kazanlı, "Mixing…" yazılı yükleme ekranı görünüyor ve en fazla birkaç saniyede kapanıyor.
- [ ] 2. Çıktıda `[LoadTiming]` satırları var. `tourFirstFrame` en fazla 3 sn (sayıları yaz).
- [ ] 3. İlk girişte tur hemen başlıyor. Tekrar girişte tur yok ve doğrudan oyun açılıyor.
- [ ] 4. Turu sonuna kadar izle. Bitince:
  - avatar görünüyor
  - kamera karakterin arkasında (yere bakmıyor)
  - HUD geri gelmiş
- [ ] 5. Yeni bir Play'de turu "Atla" butonuyla geç; 4. maddedeki üç şeyi tekrar kontrol et.
- [ ] 6. Yeni bir Play'de turu bir tuşla/tıklamayla geç; 4. maddedeki üç şeyi tekrar kontrol et.

**B. Avatar ve hareket**
- [ ] 7. Avatar görünüyor (gövde, kafa, aksesuarlar) ve doğru yerde, meydandaki PlayerSpawn'da doğuyor.
- [ ] 8. WASD/joystick ile yürüyebiliyor, Space ile zıplayabiliyorsun.
- [ ] 9. Fare/sağ tık ile kamerayı döndürebiliyor, tekerlekle yakınlaşabiliyorsun. Kamera karakteri takip ediyor.
- [ ] 10. Çıktıda `[IntroTour] restore steps failed` ya da `[LoadingScreen]` uyarısı yok.

**C. Etkileşimler**
- [ ] 11. Bir malzemeye yaklaş: "Pick up / Al" çıkıyor, **E** ile toplanıyor, çantaya giriyor.
- [ ] 12. Dükkâna yaklaş: E ile panel açılıyor, uzaklaşınca kapanıyor.
- [ ] 13. Pazardaki vitrin masasında "Buy / Satın al" çıkıyor.
- [ ] 14. Mix Bilgisayarı'nda E ile karıştırma paneli açılıyor.
- [ ] 15. Bir gizli noktada (ışıltı) "Topla" çıkıyor ve E ile toplanıyor.

**D. Yeniden doğma ve pet**
- [ ] 16. Karakteri öldür/sıfırla (Esc → Reset). Yeniden doğunca:
  - görünüyorsun
  - yürüyebiliyorsun
  - kamera arkanda
  - kuşanılmış pet yanında
- [ ] 17. İlk pet kuşanılıyken yürü: pet seni takip ediyor, karakteri itmiyor ya da fırlatmıyor.

**E. Telefon emülatörü**
- [ ] 18. Telefon görünümünde dokunmatik joystick çalışıyor, Atla butonu ve prompt'lar dokunmayla çalışıyor.

## Studio sonuçlarından sonra (2026-12-05)

### 1. Tur gecikmesi: screenClosed 2,16 sn → tourFirstFrame 7,27 sn
- **Neden:** Tur ilk kareden önce oyuncu kontrollerini almak için `PlayerScripts:WaitForChild("PlayerModule", 5)` çağırıyordu. Arada geçen ~5,1 sn bu 5 sn'lik zaman aşımıyla birebir örtüşüyor. Modül zamanında bulunamamış ve kod sonuna kadar beklemiş.
  - Veri beklemesi neden olamaz: Studio'da mock DataStore kullanılıyor ve oyuncu verisi zaten yükleme sırasında geliyor.
- **Kaldırılan beklemeler:**
  - **Kontroller:** Artık arka planda aranıyor. Bulunduğunda tur hâlâ sürüyorsa kapatılıyor, tur bitmişse dokunulmuyor. Restore, bulunduysa yine açıyor.
  - **`LoadingDone`:** 0,1 sn aralıkla sorgulanmıyor; özellik değişince gelen sinyalle anında başlıyor.
  - **Streaming:** İlk durak için 1 sn bekleme kaldırıldı. `RequestStreamAroundAsync` sadece arka planda çalışıyor (harita zaten Persistent).
  - **PlayerGui:** `WaitForChild` yerine önce `FindFirstChildOfClass` deneniyor.
- **Şimdi:** İlk kareden önce kalan tek beklemeler `LoadingDone` sinyali ve karakter. Karakteri yükleme ekranı zaten beklediği için ikisi de anında dönüyor.
  - Hedef: `screenClosed` ile `tourFirstFrame` arası ≤ 0,3 sn.
  - Yeni ölçüm satırı: `[LoadTiming] tourRequested`. Arada hâlâ boşluk kalırsa nerede kaldığı görülsün diye eklendi.
- **Test:** `tests/loading.spec.luau`. `play()` içinde ilk kareden önce şunlar olamaz:
  - `task.wait`
  - kontrolleri bekleyen çağrı
  - streaming beklemesi
  Ayrıca bekleme noktası sayısının tam 2 olduğu kontrol ediliyor.

### 2. Pet gelmiyor: loglar ve yedek görünüm
- **Bu makineden görülemeyenler:** Pet'in Studio'da neden görünmediği buradan görülemiyor. Repoda 7430071xxx ID'si de yok, çünkü Studio modelleri (`Assets.Models`) sadece place dosyasında. Bu yüzden üç durumu (a, b, c) Output'tan ayırt edecek loglar eklendi; ağ sorunu olsa bile bunlar yazılıyor. Oyuncular loglarda adla değil UserId ile geçiyor (içerik kuralı).
- **(a) Kuşanma sunucuda oluyor mu:** `[PetEquip] user <id> equipped <PetId>: model created (<Studio model|placeholder>), parent <yol>, at <konum>, <n> parts, meshes: <ID'ler|none>`
  - Model yapılamazsa: `NO model could be made`.
  - Karakter ya da HumanoidRootPart yoksa: `skipped` veya `no character yet`.
  - **Bu satır hiç çıkmıyorsa** kuşanma sunucuya ulaşmıyor.
- **(c) Takip ve fizik:** Kuşanmadan 3 sn sonra şu satır yazılıyor:
  `[PetEquip] ... follow check: distance <d> studs -> following|lagging|lost; owner <user|server>; physics ok ...`
  - Pet'in hiçbir parçası CanCollide değilse, ana parça dışındakiler Massless'sa ve hiçbiri sabitlenmiş (Anchored) değilse "ok" yazıyor. Değilse sorunlu parça adıyla yazılıyor.
  - `lost`, pet'in geride kaldığını, fırlatıldığını ya da düştüğünü gösterir.
  - AlignPosition ve AlignOrientation sadece pet'i çekiyor; karaktere karşı kuvvet uygulamıyor (ReactionForce kapalı, test kontrol ediyor).
- **(b) Mesh'ler:** Sunucu açılırken her Studio modeli için `[AssetMeshes] <Model>: <mesh ID'leri>` yazılıyor. 7430071xxx serisi `(blocked here?)` diye işaretli. Nasıl okunacağı `docs/ASSETS.md`'de.
- **(b) Yedek görünüm:** `Client.PetFallback`, her pet'in mesh ve doku ID'lerini istemcide yüklemeyi deniyor. Biri yüklenemezse ya da pet'in hiçbir parçası görünmüyorsa:
  - pet'in parçaları sadece o oyuncunun ekranında gizleniyor
  - pet'in renginde bir küre ve adını yazan bir etiket ekleniyor
  - Output'a `[PetEquip] client: <id> shows the backup look (... failed: <ID>=Failure)` yazılıyor
  Kodla kurulan pet'lerde mesh olmadığı için bu kontrol onları etkilemiyor.
- **Testler:** `tests/petvisual.spec.luau`, 6 test: takip bandı, fizik sorunları, yedek görünüm kararı, ID listesi, seri işareti, pet fiziğinin korunması.

### 3. egg.land: bozuk ID kaldırıldı
- **Sorun:** `132948338000932` bir ses değil; Studio "Asset type does not match" veriyordu.
- **Yapılan:** `egg.land` artık doğrudan `17208204604` kullanıyor. Eski ID `src` altında hiçbir yerde yok; bunu bir test kontrol ediyor.
- **Yedek mekanizması:** `SoundCatalog.FALLBACK` şimdilik boş ama mekanizma duruyor.
- **Belge:** `docs/SES.md` güncellendi.

## Özellik dondurma: yayına hazır (2026-12-05)
- **Yayına kadar yapılanlar:** Sadece üç düzeltme:
  - tur gecikmesi (`d5a2bbe`)
  - pet görünürlüğü: loglar ve yedek görünüm (`9329bd9`)
  - egg.land sesi (`d2b4126`)
- **Yayından sonraya kalanlar:** Ekonomi değişikliği (karıştırma 5 coin, ücretsiz karıştırma) ve malzeme yeniden doğma. Bunlar için hiçbir kod yazılmadı.
- **Son durum:**
  - `lune run tests/run`: 243 geçti, 0 kaldı
  - `scripts/analyze.sh`: hatasız
  - `rojo build`: sorunsuz
- **Studio'da kontrol edilecek:**
  - `[LoadTiming] screenClosed` ile `tourFirstFrame` arası ≤ 0,3 sn olmalı.
  - `[PetEquip]` satırları: model oluşturuldu mu, `follow check` ne diyor, yedek görünüm devreye girdi mi.
  - `[AssetMeshes]` satırlarını `docs/ASSETS.md`'deki tabloya kopyala.
  - Yukarıdaki 18 maddelik elle kontrol listesi.
- **Motor içi test:** Yine 2. adımda (kaydetme) 403 veriyor: "Scope not authorized". Anahtarın place kaydetme yetkisi yok.
- **Push:** Yapılmadı.

## Motor içi test ilk kez çalıştı (2026-12-05)
- **Önce:** `git pull --rebase` yapıldı. Uzakta 2 commit vardı:
  - YAPILACAKLAR.md'ye G12a–G13 görev metni eklenmişti.
  - Karıştırma patlama sesi 0.6'dan 0.25'e indirilmişti.
  39 yerel commit bunların üstüne taşındı. Tek çakışma SoundCatalog ve SES.md'deki ses satırlarıydı. Çözümde bizim ses ID'lerimiz kaldı, `mix.explode` uzaktaki gibi 0.25 oldu.
- **Anahtar:** ID'ler doldurulunca `scripts/engine-test.sh` kaydetme adımını geçti (test place sürüm 3–5). İlk çalıştırmada 16 kontrolün 3'ü başarısızdı.

| Kontrol | Neden | Düzeltme |
|---|---|---|
| Yol bulma: dükkân tezgâhı (NoPath) | Dükkân kapısı 5 stud genişliğindeydi; Roblox'un yol bulma ızgarası 4 stud'luk hücrelerle çalıştığı için 2 yarıçaplı ajan geçemiyordu. Tezgâh ile ön duvar arası da sadece 2,5 stud'du. | Kapı 7 stud'a genişledi (`MapLayout.SHOP_DOOR_WIDTH`). Tezgâh ve dükkâncı 2 stud geri alındı; tezgâhın önünde 4,5 stud boşluk var. Tezgâh kapıdan 6,5 stud içeride, prompt menzili 12 stud. Teste kapının önü ve kapının içi diye iki ara hedef eklendi; yol koparsa nerede koptuğu görünecek. |
| Neon parça sayısı 27 (sınır 20) | Fener başları 14, rün diskleri 8, dükkân lambası 1, Mix düğmeleri 3, anten ucu 1 | Plazadaki 8 rün diski Neon yerine parlak mor SmoothPlastic oldu. Toplam 19. |
| Bloom: Intensity 0.30 sınırda kaldı | Testin kendi hatası: özellik float32 olduğu için 0.3 geri okununca 0.30000001 oluyor. | Testte 1e-4 tolerans. Değerin kendisi değişmedi. |

- **Sonuç:** Motor içi test **16/16** geçti. 47 hedefe yol var; en uzağı yumurta Volcano #3, 9,8 sn.
- **Yeni Lune testleri:**
  - haritada en fazla 20 Neon parça (`count_parts` sayıyor)
  - tezgâhın önünde 2 yarıçaplı ajanın sığacağı boşluk
  - kapı en az 6 stud
- **Diğer kontroller:** Testler 245/245, analiz hatasız, build sorunsuz.
