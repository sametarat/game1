# İlerleme

## 3. adım – Sunucu (2026-12-05)

**Yapılanlar**
- **Saf modüller** (`src/shared`, Lune testli):
  - `Config`: ayarlar ve remote adları.
  - `Inventory`: 10 slot.
  - `RateLimiter`: spam koruması.
  - `Spawns`: nokta sayısı ve yerleşimi.
  - `PlayerData`: toplama, satın alma, pişirme, satış, kuşanma ve veri onarımı.
- **Sunucu** (`src/server`):
  - `World`: kazan, dükkân, doğma noktası ve malzeme noktaları. Nokta sayısı oyuncu başına 2, en az 10.
  - `DataService`: ProfileStore, Studio'da mock.
  - `GameService`: remote'lar, hız sınırı ve mesafe kontrolü.
  - `EquipVisuals`: kuşanılan sonucun görseli.
- **Pişirme oyuncu başına:** Aynı kazanı birden fazla kişi aynı anda kullanabilir.
- **Pişirme kaybolmaz:** Oyuncu çıkarsa veya sunucu kapanırsa sonuç anında verilip kaydediliyor. Sunucu çökerse bir sonraki girişte tamamlanıyor.
- `src/server/init.server.luau` içindeki eski "Hello world" ve bağlantı testi satırları kaldırıldı; dosya artık sunucuyu başlatıyor.
- **Testler:** 44 test geçiyor.
- **Lint:** Selene hâlâ devre dışı (bkz. CLAUDE.md).

**Studio'da elle test** (`wally install`, ardından `rojo serve`; 4. adımdaki arayüz olmadan sadece sunucu davranışı)
1. Play'e bas. Output'ta "Studio: using the MOCK DataStore" görünmeli; kırmızı hata olmamalı.
2. Workspace → `MixWorld`: kazan, dükkân, `PlayerSpawn` ve 10 adet `Spawn_N` topu olmalı. Toplar renkli olmalı ve üstlerinde malzeme adı yazmalı.
3. Test → Clients and Servers → 6 oyuncu ile başlat. Nokta sayısı 12 olmalı, oyuncular çıkınca tekrar 10'a inmeli.
4. Script Analysis penceresinde tip uyarısı var mı kontrol et (VPS'te tip denetleyicisi yok).
5. Toplama, pişirme ve kayıt akışı 4. adımdaki arayüzle test edilecek (bkz. aşağıdaki 4. adım listesi).

## 4. adım – İstemci arayüzü (2026-12-05)

**Yapılanlar**
- `src/client/Ui.luau`: arayüz yardımcıları ve ekran boyutuna göre ölçekleme (`UIScale`).
- `src/client/Hud.luau`:
  - Coin göstergesi.
  - 10 slotluk çanta (dokunarak 2 malzeme seçilir) ve "Mix!" butonu.
  - Pişirme ilerleme çubuğu.
  - Dükkân, Items (kuşan/çıkar, iki dokunuşla sat) ve Keşif Defteri ("???" kutuları ve yüzde).
  - Sonuç penceresi, sunucu duyurusu ve kısa uyarılar.
- `src/client/Prompts.luau`: malzeme noktası, kazan ve dükkân için ProximityPrompt'lar.
- Yeni saf yardımcılar ve testleri: `Recipes.getBookEntries` (bulunmayanlar hiçbir şey göstermez) ve `Selection`.
- **Testler:** 48 test geçiyor.
- **Lint:** Selene hâlâ devre dışı.

**Studio'da elle test** (`wally install`, ardından `rojo serve`, sonra Play)
1. **Açılış:**
   - Output'ta kırmızı hata olmamalı.
   - Script Analysis'te tip uyarılarına bak (VPS'te tip denetleyicisi yok).
   - Sol üstte "🪙 20" görünmeli.
2. **Toplama:**
   - Renkli bir topa yürü ve "Pick up" prompt'una bas. Malzeme çantaya girmeli, top kaybolup 5 sn sonra başka bir malzemeyle geri gelmeli.
   - 10 malzeme toplayınca "Your bag is full!" uyarısı çıkmalı.
3. **Karıştırma:**
   - Çantadan iki malzemeye dokun; seçilenlerin sarı çerçevesi olmalı. Durum yazısında "Cat + Rocket = ???" görünmeli.
   - Kazandan uzaktayken "Mix!": "Walk to the cauldron to mix!" uyarısı.
   - Kazanın yanında "Mix!": malzemeler düşmeli, ilerleme çubuğu 5 sn dolmalı, kazanda alev görünmeli.
   - Sonuç penceresi çıkmalı. Yeni keşifte "NEW DISCOVERY +X" ve üst bantta "⭐ ... discovered ..." görünmeli, coin artmalı.
   - Banana + Volcano gibi tarif olmayan bir çift Gloop vermeli.
4. **Aynı anda kullanım:** Test → Clients and Servers ile 2 oyuncu başlat. İkisi aynı anda kazanı kullanabilmeli. 6 oyuncuda nokta sayısı 12 olmalı.
5. **Items:** Equip ile karakterin yanında renkli bir top (Pet) ya da blok (Gear) görünmeli. Sell'e bir kez basınca "Tap to confirm" yazmalı, ikinci basışta satmalı (fiyat malzeme maliyetinin yarısı). Son tane satılınca görsel kaybolmalı.
6. **Keşif Defteri:** 30 kutu olmalı, bulunanlar adı ve malzemeleriyle, diğerleri "???" görünmeli. Yüzde, Book butonundakiyle aynı olmalı.
7. **Dükkân:** "Open" prompt'una bas, fiyatlar görünmeli. Parası yetmeyen satır gri olmalı; satın alınca coin düşmeli. Uzaklaşınca panel kapanmalı.
8. **Pişirme sırasında çıkış:**
   - Sahte (mock) mod veriyi oturumlar arasında saklamaz. Bu yüzden bu testi gerçek DataStore ile yap: oyunu yayınla, "Enable Studio Access to API Services" ayarını aç, `ServerScriptService`'e `UseRealDataStore = true` niteliğini ekle.
   - Pişirme başlatıp 5 sn dolmadan Stop'a bas. Tekrar Play: sonuç Items'ta ve (yeniyse) Keşif Defteri'nde olmalı.
9. **Mobil:** Device Emulator'da bir telefon (yatay) ve bir tablet seç. Çanta, joystick ve zıplama butonuyla çakışmamalı; butonlara rahat dokunulabilmeli; paneller ekrana sığmalı.
10. **Spam koruması (isteğe bağlı):** Komut çubuğundan `game.ReplicatedStorage.Remotes.Brew:FireServer(1,2)` komutunu döngüyle çok hızlı gönder. Output'ta en fazla 10 sn'de bir "[RateLimit]" uyarısı görünmeli ve oyun bozulmamalı.

## 5. adım – Oyun Hissi (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Oyun Hissi")
- Büyük, yeşil, kaynayan ve parlayan kazan. Üstünde her yerden görünen "🧪 CAULDRON" yazısı.
- Karıştırma gösterisi: kazan paneli `[ikon] + [ikon] = ❓`, malzemelerin uçması, çalkalanma ve renk değişimi, 3-2-1, patlama, dönen sonuç, kamera yakınlaşması, nadirlik bandı, altın NEW DISCOVERY ve coin'lerin sayaca uçması. Her aşamanın sesi var.
- İlk 30 saniye: üstte adım rehberi ve yerde parlayan iz. İlk karışım tarif değilse "Beginner's luck" ile gerçek bir tarife dönüşüyor (sunucuda).
- Netlik: malzeme noktalarında emoji ikonları; isimler sadece yakında. Coin sayacı üst ortada.
- Yeni modüller:
  - Saf: `Tutorial` (rehber adımı, iz hedefi, önerilen çift), `Sounds` (ses ID'leri), `Recipes.getPartners` ve `Recipes.getBeginnerRecipe`.
  - İstemci: `Effects`, `Guide`, `Sfx`.
- Sunucu: kazana `Active` niteliği eklendi ve yeni `BrewStarted` olayı gönderiliyor (sadece gösteri için; sonucu yine pişirme sonunda sunucu belirliyor).
- **Testler:** 58 test geçiyor.
- **Lint:** Selene hâlâ devre dışı.

**Studio'da elle test** (`rojo serve`, sonra Play; yeni bir oyuncu gibi denemek için mock mod yeterli)
1. **Açılış:**
   - Output'ta kırmızı hata olmamalı.
   - Sarı uyarılara bak: bazı yer tutucu `rbxasset` sesleri bulunamazsa "Failed to load sound" uyarısı çıkabilir. Bu oyunu bozmaz; o sesi bana söyle ya da Creator Store ID'si ver.
   - Script Analysis penceresine de bak.
2. **Kazan:** Harita ortasında büyük yeşil kazan olmalı. Kabarcık ve buhar çıkmalı, etrafı yeşil ışıkla parlamalı. "🧪 CAULDRON" yazısı haritanın her yerinden okunmalı.
3. **Rehber:**
   - Üst ortada "1/3 Grab 2 ingredients" yazmalı ve yerde en yakın malzemeye giden altın bir iz olmalı.
   - 1 malzeme alınca iz, onunla tarif oluşturan malzemeye dönmeli.
   - 2 malzemeyle "2/3 Go to the cauldron" yazmalı ve iz kazana gitmeli.
   - Kazanın yanında "3/3 Mix!" yazmalı.
4. **Kazan paneli:** Kazana yaklaşınca `[ikon] + [ikon] = ❓` paneli açılmalı ve iki malzeme önceden seçili olmalı. Paneldeki ikona dokununca o seçim kalkmalı. Uzaklaşınca panel kapanmalı.
5. **Gösteri:** MIX!'e bas. Sırayla şunlar olmalı:
   - Malzemeler kazana uçmalı.
   - Kazan sallanıp renk değiştirmeli.
   - 3-2-1 görünmeli.
   - Konfeti patlamalı.
   - Sonuç kazandan fırlayıp dönerek büyümeli, sonra sana uçmalı.
   - Kamera kısa süre yakınlaşmalı.
   - Kartta isim, nadirlik bandı ve (yeniyse) altın NEW DISCOVERY görünmeli.
   - Coin'ler sayaca uçmalı ve sayaç artarak dolmalı.
6. **Beginner's luck:** Yeni bir oyuncuyla (mock modda her Play yeni oyuncudur) ilk karışımda bilerek tarif olmayan bir çift seç, örneğin Banana + Volcano. Sonuç Gloop olmamalı, kartta "🍀 Beginner's luck!" yazmalı. İkinci karışımda aynı çift Gloop vermeli.
7. **Netlik:** Topların üstünde büyük emoji ikonları uzaktan görünmeli. İsimler sadece yaklaşınca (yaklaşık 20 stud) görünmeli ve üst üste binmemeli. Çantadaki slotlarda emoji ve isim olmalı.
8. **Mobil:** Device Emulator'da telefon (yatay) seç.
   - Kazan paneli çantanın üstünde ekrana sığmalı ve MIX!'e rahat basılabilmeli.
   - Coin sayacı ve rehber yazısı Roblox menü butonlarıyla çakışmamalı.
   - Gösteri sırasında FPS düşüşü olmamalı.
9. **İki oyuncu:** İki oyuncu aynı anda karıştırırken her biri sadece kendi gösterisini görmeli; kazan ikisi için de hızlı kaynamalı.
10. **Bitmeyen gösteri:** Gösterinin ortasında karakter ölürse ya da reset atılırsa sonuç yine gelmeli ve coin sayacı donup kalmamalı.

**Sıradaki adım (onay bekliyor):** Tarifleri sunucuya taşımak (bkz. özet mesajı).

## G1 – Oyun Hissi
Tamamlandı; ayrıntılar ve Studio kontrol listesi yukarıdaki "5. adım – Oyun Hissi" bölümünde (`46f42ed`).

## G2 – İnceleme düzeltmeleri (2026-12-05)

**Yapılanlar**
- Kullanılmayan `src/shared/Hello.luau` silindi; smoke testi artık `Config` modülünü yüklüyor.
- **Işınlanma/hız kontrolü (`src/server/MovementCheck.luau`, saf ve testli):**
  - Sunucu her etkileşimli eylemde (toplama, satın alma, pişirme) oyuncunun yatay konumunu ve zamanını kaydeder.
  - İki eylem arasında `3 x WalkSpeed x süre + 12 stud`'dan fazla yer değiştirme varsa eylem reddedilir ve `[MovementCheck]` uyarısı loglanır.
  - Düşme ve zıplama sayılmaz (sadece yatay mesafe ölçülür).
  - Karakter yeniden doğunca kayıt sıfırlanır; respawn meşru bir ışınlanmadır.
  - Kayıt her denetimde ilerler, böylece tek bir şüpheli sıçrama sadece o eylemi engeller.
- **Testler:** 63 test geçiyor.

**Studio'da elle test**
1. Normal oynanışta (koşarak toplama, kazana gidip karıştırma) Output'ta hiç `[MovementCheck]` uyarısı çıkmamalı.
2. Server görünümünde komut çubuğundan karakteri uzağa ışınla, örneğin `game.Players:GetPlayers()[1].Character:PivotTo(CFrame.new(0, 10, 0))`, ve hemen kazanda karıştırmayı dene. Eylem reddedilmeli ve uyarı loglanmalı. Birkaç saniye sonra tekrar denenince çalışmalı.
3. Karakteri reset'le (öl ve yeniden doğ), ardından hemen bir malzeme topla. Reddedilmemeli.

## G3 – Tarifleri sunucuya taşı (2026-12-05)

**Yapılanlar**
- `src/shared/Recipes.luau` ikiye bölündü:
  - `src/shared/Catalog.luau` (istemci de görür): isim, ikon, renk, nadirlik, fiyat, görsel ve keşif ödülleri.
  - `src/server/RecipeBook.luau` (sadece sunucu): tarif tablosu, satış fiyatları, tarif ortakları, Beginner's luck tarifi ve tamamlanma yüzdesi.
- `PlayerData` sunucuya taşındı (`src/server/PlayerData.luau`). İstemci durum tipi `src/shared/ClientState.luau` dosyasında.
- İstemciye giden durum artık sadece şunları içeriyor:
  - Oyuncunun keşifleri (anahtar → sonuç).
  - Sahip olduğu sonuçların satış fiyatları.
  - Toplam tarif sayısı.
  - İlk karışımdan önce rehber ipucu (`guidePartners`).
- Keşif Defteri bulunanları sıralı gösteriyor, kalan kutular "???". Önceden sabit 30 kutu vardı.
- Derlenen place dosyasında tarif tablosunun yalnızca `ServerScriptService.Server.RecipeBook` içinde olduğu doğrulandı.
- Yeni test `tests/secrecy.spec.luau`:
  - Catalog'da tarif arama fonksiyonu yok.
  - İstemci veya shared kodunda "malzeme, malzeme, sonuç" üçlüsü geçmiyor.
  - İstemci durumu sadece kendi keşiflerini içeriyor.
- **Testler:** 70 test geçiyor.

**Studio'da elle test**
1. Play'de Explorer → ReplicatedStorage.Shared içinde `Recipes` ya da `PlayerData` olmamalı; `Catalog`, `ClientState`, `Tutorial` vb. olmalı.
2. Keşif Defteri ilk açılışta 30 adet "???" göstermeli. Bir tarif bulunca o tarif başa gelmeli (isim ve malzemelerle), yüzde artmalı.
3. Items panelinde "Sell +X" fiyatı görünmeli ve satınca coin tam o kadar artmalı.
4. Rehberin izi, ilk malzemeden sonra yine onunla tarif oluşturan malzemeye gitmeli.
5. 5. adım listesindeki karıştırma gösterisi aynen çalışmalı.

## G4 – Görsel altyapı (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Harita ve görsel altyapı")
- **Işık:** Future, Atmosphere, Bloom, ColorCorrection, SunRays ve Sky `default.project.json` içinde, değerler GORSEL.md'den.
- **Rojo:** Workspace, ReplicatedStorage ve `ReplicatedStorage.Assets.Models` için `$ignoreUnknownInstances: true`. Baseplate projeden çıkarıldı; oyun başlarken de kaldırılıyor.
- **Model kaydı (`Shared.Models`):** Malzeme noktaları, kuşanılan sonuç, sonuç gösterisi ve harita objeleri (Cauldron, ShopStall, BookStatue, Lantern, MushroomLamp, RuneStone, LavaRock, IceCrystal, MarketCrate, GearPipe, Tree, FloatingIslandRock) önce `Assets.Models[ID]`'ye bakıyor, yoksa basit Part'a dönüyor.
- **Harita (`MapBuilder` + saf `MapLayout`):** Yüzen ada, yükseltilmiş meydan ve rünler, 4 bölge, yollar, fenerler, mantar lambalar, dükkân, keşif panosu (son 6 keşif, SurfaceGui) ve doğma noktası. Malzemeler kendi bölgelerinde doğuyor.
- **Testler:** Yeni `MapLayout` ve `Fit` testleri; 74 test geçiyor.
- **Bilinen sınırlar:**
  - Pastel skybox dokusu yok; varsayılan gökyüzü Atmosphere ile renkleniyor.
  - Şelaleler ve bulutlar statik.

**Studio'da elle test** (`rojo serve`, sonra Play)
1. **Atmosfer:** Gökyüzü hafif mor-mavi pus içinde olmalı, parlak yerlerde bloom görünmeli, renkler canlı olmalı. Edit modunda Lighting altında Atmosphere, Bloom, ColorCorrection, SunRays ve Sky olmalı.
2. **Ada:**
   - Yüzen yuvarlak ada, ortada yükseltilmiş meydan, mor rünler, 4 meşale ve büyük kazan görünmeli.
   - Dört bölgenin farklı zeminleri olmalı: Lav (kırmızı, lav havuzu), Buz (beyaz, kristaller), Pazar (krem, kasalar), Atölye (ahşap, borular).
   - Yollar, fenerler ve mantar lambalar görünmeli.
3. **Bölgeler:** Malzemeler doğru bölgede doğmalı. Örneğin Volcano ve Lightning sadece kuzeyde (Lav), Pizza, Banana ve Cat sadece güneyde (Pazar).
4. **Doğma:** Güney yolunun başında, kazana bakarak doğmalısın. Adadan düşersen yeniden doğmalısın.
5. **Dükkân ve pano:**
   - Pazar bölgesindeki dükkânda "Open" çalışmalı.
   - Yeni bir keşif yapınca meydandaki "📖 Latest Discoveries" panosunda adın ve sonuç görünmeli.
6. **Model kaydı:**
   - Edit modunda `ReplicatedStorage.Assets.Models` içine `Cat` adlı bir Model koy (herhangi bir model) ve Play'e bas. Cat noktalarında top yerine o model, doğru boyutta ve zemine oturmuş görünmeli.
   - Aynısını bir sonuç (ör. `AstroCat`) ve `Cauldron` için dene.
   - Rojo bağlıyken eklediğin modeller silinmemeli. Bu modeller git'e girmez; **Dosya → Roblox'a Kaydet** ile saklanmalı.
7. **Performans:** Device Emulator'da telefon seç. FPS rahat olmalı. View → Stats içinde parça sayısını kontrol et; yaklaşık 110 statik parça ve malzeme noktaları olmalı.
8. **Baseplate:** Edit modunda eski Baseplate hâlâ duruyorsa elle silebilirsin. Oyunda zaten kaldırılıyor.

## G5 – Ölçüm (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Ölçüm")
- **`src/server/Funnel.luau` (saf, testli):** Onboarding hunisi. Adımlar sırayla loglanıyor; atlanan adımlar doldurulup girişten itibaren saniye hesaplanıyor.
- **`src/server/Analytics.luau`:** AnalyticsService sarmalayıcısı.
  - Huni sadece yeni oyuncular için çalışıyor. "Kazana ulaşma" adımı sunucudaki mesafe kontrolüyle tespit ediliyor.
  - Özel olaylar: `Mix`, `Discovery`, `Sell`, `ShopBuy`, `SessionSeconds` ve `OnboardingStepSeconds`.
  - Studio'da çağrılar atlanıyor; canlıda her çağrı pcall içinde.
- **Testler:** 78 test geçiyor.

**Studio'da elle test**
1. Normal Play'de Output'ta Analytics kaynaklı hata ya da uyarı olmamalı.
2. `ServerScriptService`'e `AnalyticsDebug` (boolean, true) niteliği ekle ve Play'e bas. Output'ta sırayla `[Analytics] funnel 1 Joined 0s`, malzeme alınca `funnel 2 FirstIngredient`, kazana yaklaşınca `funnel 3 ReachedCauldron`, karıştırınca `Mix ...`, `funnel 4 FirstMix`, `Discovery ...`, `funnel 5 FirstDiscovery` ve ikinci karışımda `funnel 6 SecondMix` görünmeli. Satış ve dükkân alımında `Sell` ve `ShopBuy` yazmalı.
3. Canlı oyunda (yayınlandıktan sonra) Creator Hub → Analytics → Funnels/Custom Events panolarında olayların birkaç saat içinde görünmesi gerekir.

## G6 – Lint (2026-12-05) – ENGELLENDİ, hazırlık yapıldı

**Durum**
- `luau-lsp` kurulamadı. `rokit add --global JohnnyMorganz/luau-lsp` komutu Claude'un izin sistemi tarafından reddedildi. Kural gereği bu aşılmaya çalışılmadı.
- Selene hâlâ kapalı (CPU sorunu).

**Hazırlık**
- `scripts/analyze.sh` eklendi. Betik sırasıyla:
  1. Roblox tip tanımlarını (`globalTypes.d.luau`, luau-lsp projesinden) indirir ve `.luau-lsp/` altında önbelleğe alır.
  2. `rojo sourcemap` ile require yollarını çözümler.
  3. `luau-lsp analyze` ile `src` klasörünü kontrol eder (ServerPackages hariç).
- Araç yoksa betik anlaşılır bir mesajla çıkıyor (çıkış kodu 2).
- CLAUDE.md'deki lint adımına bu betik not olarak eklendi.

**Senin yapman gereken**
1. VPS'te `rokit add --global JohnnyMorganz/luau-lsp` komutunu çalıştır. Terminalde `! ` önekiyle de çalıştırabilirsin.
2. Sonra `scripts/analyze.sh` komutunu çalıştır.
   - Çalışırsa çıkan uyarıları düzeltirim ve CLAUDE.md'deki lint adımını kesin olarak bu betiğe çeviririm.
   - luau-lsp de bu CPU'da `SIGILL` ile çökerse aynı not geçerli: lint'i başka bir makinede ya da CI'da çalıştırmak gerekir.

## G7 – Para kazanma planı (2026-12-05) – KOD YOK, ONAY BEKLİYOR

Kapsam TASARIM.md'deki iki ürün: **"Fast Cauldron"** Game Pass ve **"Ingredient Pack"** Developer Product. İkisi de şansa dayalı değil; sadece hız ve kolaylık sağlıyor. Para harcamayan oyuncu her tarifi bulabilir.

### 1. Ürünler
- **Fast Cauldron (Game Pass):** Pişirme 5 sn yerine 2,5 sn sürer (`PlayerData.getBrewDuration(2)`; bu yer zaten hazır). Gösteri de 2,5 sn'ye sığacak şekilde kısalır.
- **Ingredient Pack (Developer Product):**
  - Önerilen sabit içerik: **10 malzemenin her birinden 1 adet**. İçerik satın almadan önce listelenir.
  - Çanta 10 slot olduğu için paket doğrudan çantaya girmez. Yeni bir **kiler (pantry)** alanına gider (profilde, üst sınır 100). Oyuncu dükkânda kilerden ücretsiz "Take" ile çantasına alır.
  - Paketi alan oyuncu hız kazanır ama keşif ödülünü yine karıştırarak kazanır.

### 2. Sunucu mimarisi
- **`src/server/Purchases.luau` (saf, Lune testli):**
  - `grantProduct(data, productKey, purchaseId)`: ödülü verir ve `purchaseId`'yi `data.purchaseIds` listesine aynı adımda (bekleme olmadan) ekler. Liste son 100 ID ile sınırlı.
  - Aynı `purchaseId` ikinci kez gelirse hiçbir şey vermez ve "already granted" döner.
  - Testler: aynı ID iki kez gelince tek ödül, liste sınırı, kiler üst sınırı, bilinmeyen ürün.
- **`src/server/Monetization.luau`:**
  - **`MarketplaceService.ProcessReceipt`:** Sunucuda tek bir yerde atanır ve ProfileStore'un "PurchaseId önbelleği" yöntemiyle çalışır:
    1. `receiptInfo.PlayerId` ile oyuncu ve profil bulunur. Profil yoksa ya da aktif değilse `NotProcessedYet` döner; Roblox daha sonra yeniden dener.
    2. `ProductId` → ürün anahtarı tablosu (`Config.Products`, ID'leri Creator Dashboard'dan sen vereceksin). Bilinmeyen ürün → `NotProcessedYet` ve uyarı.
    3. `Purchases.grantProduct` çağrılır (idempotent).
    4. `profile:Save()` çağrılır, sonra `profile.LastSavedData.purchaseIds` içinde bu ID görünene kadar beklenir (`OnAfterSave`).
    5. **`PurchaseGranted` sadece ID kayıtta görününce döner.** Oturum biterse ya da zaman aşımı olursa `NotProcessedYet` döner. Tekrar denemede idempotentlik çift ödülü önler.
  - **Game Pass:**
    - Sahiplik girişte `UserOwnsGamePassAsync` ile kontrol edilir (pcall, 3 deneme). Sonuç oturum boyunca önbellekte tutulur; kaynak Roblox'tur, profile yazılmaz.
    - `PromptGamePassPurchaseFinished` gelince olaya güvenilmez, sahiplik yeniden sorgulanır.
    - Pişirme süresi sunucuda bu önbellekten belirlenir.
  - Satın alma isteği istemciden sadece bir ürün anahtarı olarak gelir ve hız sınırına tabidir. Promptu sunucu açar. Ürün ID'leri ve fiyatlar istemciden kabul edilmez.
- **Ölçüm:** Satın almada `Purchase` özel olayı (ürün anahtarı). Robux gelirini Roblox zaten kendisi raporluyor.

### 3. Satın alma arayüzü kuralları (CLAUDE.md'ye göre)
- **Fiyat:** Robux fiyatı `GetProductInfo` ile (pcall) alınır ve butonun üstünde yazar, örneğin "⚡ Fast Cauldron – R$ 99". Fiyat alınamazsa buton "Unavailable" olur ve devre dışı kalır. Gizli fiyat yok.
- **İçerik:** Ne alınacağı açıkça yazar: "Brews 2x faster, forever" ve "1 of each ingredient (10), stored in your pantry".
- **Sahte baskı yok:** Sahte geri sayım, "son fırsat" ya da "limited" baskısı yok.
- **Otomatik prompt yok:** Giriş, rehber (ilk karışımdan önce) ya da sonuç gösterisi sırasında satın alma penceresi açılmaz. Prompt sadece oyuncu bilerek dokununca açılır.
- **Yerleşim:** Satın alma butonları sadece dükkân panelinde, ayrı bir "⭐ Extras" bölümünde, MIX/kapat/sat butonlarından uzakta durur. Yanlışlıkla dokunmayı önlemek için butonlar en az 8 tasarım pikseli aralıklı olur.
- **Sahip olunan Game Pass:** "Owned ✓" görünür, tekrar satın alma butonu çıkmaz.
- Şansa dayalı ürün yok; olasılık tablosu gerekmez. İleride eklenirse CLAUDE.md kuralı (yüzdeler ve toplam %100) uygulanır.

### 4. Studio'da test yöntemi
1. Ürünler için oyunun yayınlanmış olması gerekir. Creator Dashboard'da Game Pass ve Developer Product oluşturulur; ID'ler `Config.Products`'a yazılır.
2. Studio Play'de satın almalar **test satın alması**dır; Robux düşmez. `ProcessReceipt` gerçekten çalışır.
3. Kayıt doğrulaması için gerçek DataStore modu gerekir: `UseRealDataStore = true` ve API erişimi açık. Mock modda `LastSavedData` bekleme mantığı farklı davranabilir; bu ilk denemede kontrol edilecek.
4. **Game Pass:** Studio'da test satın alma sahipliği kalıcı yapmaz. Bu yüzden `PromptGamePassPurchaseFinished(true)` sadece Studio'da o oturum için sahiplik sayılır (canlıda hep yeniden sorgulanır).
5. **İdempotentlik:** Pure testler aynı `PurchaseId`'nin iki kez geldiği durumu kapsar. Studio'da paket satın alınıp hemen Stop'a basılır; tekrar Play'de ödül bir kez gelmeli ve yarım kalmamalı.
6. **Son kontrol:** Yayınlanmış oyunda özel sunucuda (private server) kendi hesabınla gerçek satın alma.

### 5. Onayına ihtiyaç duyan kararlar
1. Fiyatlar: Fast Cauldron ve Ingredient Pack kaç Robux olacak?
2. Paket içeriği "10 malzemeden birer adet" olsun mu? Kiler (pantry) yaklaşımı uygun mu?
3. Satın alma butonları sadece dükkân panelinde mi olsun, yoksa ana ekranda da küçük bir "⭐ Extras" butonu olsun mu?
4. Bu plan veri kaydına (`purchaseIds`, `pantry`) yeni alanlar ekliyor. CLAUDE.md gereği uygulamadan önce onay gerekiyor.

## G8 – Parlaklık düzeltmesi (2026-12-05)

**Yapılanlar** (kurallar `docs/GORSEL.md` → "Parlaklık kuralları")
- **Lighting:** Bloom 0.3 / 2 / 18, ExposureCompensation −0.15, Brightness 2.2. ColorCorrection'daki ek parlaklık sıfırlandı.
- **Neon kaldırılan büyük yüzeyler:** şelaleler (Glass), kazan sıvısı (Glass), mantar şapkaları, lav havuzu, doğma noktası ve uçan malzeme küreleri.
- **Işıklar:** Kazan ışığı en fazla 2 (pişirmede de), sonuç açılışındaki 10'luk ışık patlaması kaldırıldı. Meşale, fener, mantar ve lav ışıkları 1–1,5 arasında.
- **Parçacıklar:** LightEmission değerleri düşürüldü (kabarcık 0.3, konfeti 0.2, flaş 0.4) ve rehber ışını 0.4 oldu.
- **Renkler:** Meydan, yollar, buz ve pazar zeminleri, bulutlar ve pano bir ton koyulaştırıldı.

**Studio'da elle test**
1. Gündüz meydanına bak: beyaz parlama ya da "yanmış" yüzey olmamalı, kazan yeşili seçilebilmeli.
2. Bir karışım yap: patlama anında ekran beyaza boğulmamalı.
3. Lav bölgesine ve şelalelere yaklaş: yüzeyler parlamamalı.

## G9 + G10 – Harita testi altyapısı ve büyütülmüş harita (2026-12-05)

**Yapılanlar**
- **Yerleşim verisi:** `src/shared/MapLayout.luau` saf veriye çevrildi:
  - ada, çit, meydan, bölgeler ve yol genişliği
  - sabit malzeme yuvaları
  - dekor listesi ve engel izdüşümleri
  - doğma noktası, kazan, dükkân, billboard ve bilgisayar konumları
  - sinematik kamera
- **Geometri testleri** (`tests/map.spec.luau`, 13 test):
  - Noktalar arası ≥15 stud; her şey çitin içinde; objeler üst üste değil; yollar açık.
  - Doğma–kazan 34 stud (25–45 aralığında), kazan–bölge 78 stud (40–90 aralığında).
  - Doğma noktasından billboard görünüyor.
  - Sinematik kadraj kazanı ve billboard'u içine alıyor.
- **Ada:**
  - Yarıçap 100'den 130'a çıktı (%30). Meydan aynı (22).
  - Bölgeler 62'den 78 stud'a, yarıçapları 22'den 28'e çıktı.
  - Bölgeler arasında koru dekoru var (ağaç, kaya, fener, mantar lamba). Kenarda 40 parçalık alçak çit, 4 şelale, uzakta 4 küçük ada ve 4 bulut.
- **Malzeme noktası sınırı:** En fazla 23 nokta (yuva sayısı), yani 11 oyuncuya kadar oyuncu başına 2.
- **harita-testci, Tur 1:** Rapor `docs/HARITA_RAPORU.md` dosyasında.
  - Alt ajan bu oturumda kayıtlı değildi. Aynı talimat dosyası (`.claude/agents/harita-testci.md`) genel amaçlı bir ajana verilerek çalıştırıldı.
  - 2 SORUN çıktı ve düzeltildi:
    - Tabela yüksekliği 9 → 12, isim etiketi ofseti 5.6 → 6.4.
    - Oyuncak Pazarı zemini yollardan ayrışacak şekilde pembe Pavement yapıldı.
  - 2. tur, G10b–G10k bitince toplu olarak çalıştırılacak.

## G10g + G10h – Trend malzeme seti ve dil desteği (2026-12-05)

**Sıra notu:** Bu iki görev G10b'den önce yapıldı. Böylece G10c'deki şekiller, G10d'deki vitrin ve yeni arayüz metinleri eski setle bir kez yazılıp sonra yeniden yazılmadı.

**Yapılanlar**
- **Malzemeler:** 10 yeni malzeme ve eski fiyat kademeleri.
- **Tarifler:** 30 tarif onaylı tabloyla birebir. 45 çift = 30 tarif + 15 Gloop; aynı malzeme çiftleri de Gloop.
- **Sonuçlar:** Her sonucun iki malzemeli ara görsel tanımı var (`visual.base` + `visual.extra`).
- **Bölgeler:** Volkan, Okyanus ve Gökkuşağı, Oyuncak Pazarı, Slime Laboratuvarı. Dekorlar yeniden temalandı: lav kayası, mercan, oyuncak blokları, slime fıçısı.
- **Veri:** Store adı `PlayerData_v2`. Eski ID'leri sessizce atan `sanitize` testi eklendi. Eski ID'ler kodda kalmadı (grep ile doğrulandı).
- **Dil:**
  - `src/shared/Strings.luau` (en + tr) ve istemcide `L` modülü eklendi.
  - Sunucu bildirimleri ve duyuruları kod olarak gönderiliyor.
  - Dünya etiketleri `TextKey` niteliğiyle her istemcide yerelleşiyor.
  - Kick mesajları oyuncunun dilinde.
- **Testler:** Strings testleri: anahtar eşitliği, geri düşme, parametreler, koddaki anahtarlar, istemcide sabit cümle yok. Toplam 94 test geçiyor.
- **Dokümanlar:** GORSEL.md'deki mesh istem listesi yeni sete göre yazıldı. TASARIM.md güncellendi.

**Studio'da elle test**
1. Haritada dört bölge yeni adlarıyla görünmeli: Volcano, Ocean & Rainbow, Toy Market, Slime Lab. Malzemeler doğru bölgede doğmalı; örneğin Shark ve Rainbow sadece doğuda.
2. Adanın kenarında çit olmalı; çite yürüyünce düşmemelisin. Uzakta küçük adalar ve 4 şelale görünmeli.
3. Studio'nun dilini Türkçe yap (File → Studio Settings → Language, ya da Play'den önce Test → Player Emulator → Locale "tr-tr"). Arayüz, tabelalar, malzeme adları ve bildirimler Türkçe olmalı. Başka bir dil seçilince İngilizce olmalı.
4. Store adı değiştiği için eski kayıt görünmez. İlk girişte 20 coin ile başlamalısın.

## G10b – Dev Keşif Billboard'u (2026-12-05)

**Yapılanlar**
- **Konum ve yapı:** Kuzey yolunun üstünde, iki ayak üzerinde 26×14 stud'luk bir ekran duruyor. Alt kenarı 12 stud yükseklikte. Ekran doğma noktasına (64 stud) ve kazana (32 stud) bakıyor. Eski keşif panosu kaldırıldı.
- **Görüş hattı:** Kazan etiketi alçaltıldı ve artık AlwaysOnTop değil, böylece billboard'u örtmüyor. Görüş hattı `tests/map.spec.luau` içinde test ediliyor.
- **Veri:**
  - Saf ve testli `Shared.DiscoveryFeed` modülü: son 5 kayıt, oturumun en çok keşif yapan ilk 3 oyuncusu ve sıra numaraları.
  - Sunucudaki `Billboard` modülü bu veriyi ekran parçasının `Feed` niteliğine JSON olarak yazıyor. Sonradan giren oyuncular veriyi otomatik alıyor.
  - Gösterilen isimler Roblox görünen adları; serbest metin yok.
- **Çizim:** İstemcideki `BillboardView`, ekranı SurfaceGui ile oyuncunun kendi dilinde çiziyor.
  - **Üst bölüm:** HeadShot avatar, ad, sonuç ve nadirlik rengi.
  - **Alt bölüm:** Son 5 keşif ve en çok keşif yapan ilk 3 oyuncu.
  - **Yeni keşif animasyonu:** Kısa renk geçişi, zıplama, konfeti emojileri ve ses. Neon ya da ışık kullanılmıyor.
  - **Aynı anda birden fazla keşif:** Her biri en az 3 sn olmak üzere sırayla gösteriliyor.
- **Yumurta avı için hazır:** "hunt" kayıt türü şimdiden var (G10k). Ekranda "??? keşfedildi… [oyuncu] arıyor!" yazar.
- **Alt ajan:** harita-testci kontrol listesine billboard okunabilirlik maddesi eklendi.
- **Testler:** 98 test geçiyor.

### Sonraki adım planı: "World First" (tüm sunucularda ilk bulan) – KOD YOK
1. **Kalıcı kayıt:** Her sonuç için `WorldFirst_v1` adlı bir DataStore kullanılır; anahtar sonuç ID'si. Yeni keşifte sunucu `UpdateAsync` ile anahtarı sadece boşsa `{userId, name, time}` olarak yazar. UpdateAsync atomik olduğu için iki sunucu aynı anda yazsa bile tek kazanan olur. Çağrı pcall ile sarılır ve 3 kez denenir.
2. **Duyuru:** Yazan sunucu `MessagingService:PublishAsync("WorldFirst", {resultId, userId, name})` gönderir. Tüm sunucular abone olur ve billboard'a altın çerçeveli "🌍 WORLD FIRST" kaydı ekler. Mesajlar en fazla 1 KB ve dakika başına sınırlı; 30 sonuç için yeterli.
3. **Önbellek:** Sunucu açılışında 30 anahtar bir kez okunur. "Henüz kimse bulmadı" listesi bellekte tutulur; zaten bulunmuş sonuçlar için DataStore'a yazılmaz.
4. **Test:**
   - Saf bir "kazanan seçimi" fonksiyonu (boşsa yaz, doluysa dokunma) Lune ile test edilir.
   - Studio'da iki sunuculu test için Test → Clients and Servers kullanılır. MessagingService, Studio'da sadece aynı oturum içinde çalışır.
5. **Güvenlik:** Sadece sunucu yazar. İsim olarak DisplayName gösterilir; serbest metin yok.

**Studio'da elle test**
1. Doğma noktasında kazana bakınca kazanın arkasında, yolun üstünde dev ekran görünmeli ve "Be the first to discover something!" yazmalı.
2. Yeni bir tarif bul. Ekranda avatarın, adın ve sonucun nadirlik rengiyle belirmeli; ekran kısa bir parlayıp zıplamalı, konfeti çıkmalı. Alt listede satır eklenmeli ve "Top discoverers" listesinde adın olmalı.
3. Test → Clients and Servers ile 2 oyuncu aç. İkisi aynı anda keşif yaparsa ekran ikisini sırayla göstermeli.
4. Telefon emülatöründe doğma noktasından yazılar okunabilmeli.

## G10c – Malzemeler gerçek şekilleriyle (2026-12-05)

**Yapılanlar**
- **Şekiller:** `src/shared/Shapes.luau` eklendi. Saf veri: 10 malzemenin her biri 5–8 parçadan oluşuyor (Ball, Block, Cylinder, Wedge). Gözler ve detaylar renk tonlamasından etkilenmiyor.
  - Testler: parça sayısı ≤ 8, zemine oturma, boyut 1,5–3,5 stud ve her sonucun iki malzeme şekli olması.
- **Model kaydı:** `Shared.Models.make` önce Studio modelini (`Assets.Models[ID]`) arıyor, yoksa şekilden model kuruyor.
  - Sonuçlarda iki malzemenin şekli birleşiyor: Pet'te tepede, Gear'da yanda.
  - Boyut normalizasyonu: malzeme 2,5, Pet 2, Gear 1,5 stud. Pivot ortalanıyor. Anchored ve CanCollide ayarları kullanım yerine göre yapılıyor.
- **Her yerde kullanılıyor:**
  - Malzeme noktaları (top kalktı, görünmez çapa ve renkli halka var)
  - Kazana uçan malzeme
  - Sonuç gösterisi
  - Kuşanılan eşya
- **Canlılık:** `Client.IngredientBob` malzemeleri istemcide hafifçe süzdürüp döndürüyor.
- **Testler:** 101 test geçiyor.

**Studio'da elle test**
1. Noktalarda top olmamalı. Kedi, peluş ayı, bubble tea, slime, squishy, simli kavanoz, köpekbalığı, gökkuşağı, dino yumurtası ve roket tanınmalı. Hepsi yukarı-aşağı süzülüp dönmeli, altlarında renkli halka olmalı.
2. Malzeme topla: halka kaybolmalı, 5 sn sonra yeni malzeme belirmeli.
3. Karıştır: çantadaki malzemelerin küçük modelleri kazana uçmalı.
4. Bir sonucu giy: iki malzemenin birleşimi görünmeli (ör. AstroKitty: tepesinde küçük roket olan kedi).
5. `ReplicatedStorage.Assets.Models` içine `Kitten` adlı bir model koy. Noktalarda o modeli yaklaşık 2,5 stud boyunda görmelisin. Çok büyük ya da küçük bir model de aynı boyuta gelmeli.

## G10d – Dükkân gerçek bir market gibi (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → Dünya ve kazan → Dükkân)
- **Bina:** Oyuncak Pazarı'nda, kapısı meydana bakan büyücü marketi. Taş duvarlar, mor sivri çatı ve altın mahya, 6 şeritli tente, iki cam vitrin, açık kapı ve kapı üstünde yerelleştirilen "🧪 Ingredient Market" tabelası.
- **Vitrin:**
  - Kapının iki yanında tezgâh var. Her malzemenin modeli (G10c şekli ya da Studio modeli) üstünde duruyor; fiyat etiketinde ikon ve fiyat yazıyor.
  - "Buy" istemi dükkân panelini o malzeme seçili ve vurgulu açıyor. Satın alma yine panelden yapılıyor ve sunucuda doğrulanıyor.
- **Atmosfer:** Fıçılar, çiçek saksıları, kapıda iki fener, sallanan küçük tabela, içeride raflar ve sıcak ışık (Brightness 1,5).
- **Satıcı:** Tezgâhın arkasında büyücü şapkalı R15 satıcı var; üstünde "Shopkeeper" yazıyor ve 6 sn'de bir el sallıyor (Roblox'un R15 Wave animasyonu).
  - Ana etkileşim noktası hâlâ tezgâh ("Shop" parçası).
- **Parça sayısı:** Yaklaşık 110 (vitrin modelleri ve satıcı dahil).
- **Lint:** luau-lsp artık kurulu. İlk çalıştırmada çıkan hataların hepsi ayrı bir commit'te düzeltildi; `scripts/analyze.sh` hatasız geçiyor.
- **Testler:** 101 test geçiyor.

**Studio'da elle test**
1. Meydandan güneye bak. Pembe zeminli bölgede mor çatılı market ve tabelası okunmalı.
2. Kapının iki yanındaki tezgâhlarda 10 malzeme ve fiyat etiketleri olmalı. Bir malzemeye yaklaşınca "Buy" çıkmalı; dükkân paneli o malzeme sarı çerçeveyle seçili açılmalı.
3. İçeri gir: tezgâhın arkasında şapkalı satıcı el sallamalı. Tezgâhta "Open" ile dükkân açılmalı, uzaklaşınca kapanmalı.
4. Satıcı animasyonu oynamazsa (animasyon ID'si yüklenemezse) Output'ta hata olmamalı; satıcı sadece durmalı.
5. View → Stats ile toplam parça sayısına bak; harita ve dükkânla birlikte yaklaşık 300 parça olmalı.

## G10e – Merak uyandıran sonuç açılışı (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Sonuç açılışı")
- **Gerçek görünüm:** Sonuç modeli `Models` registry'den geliyor. Studio modeli yoksa iki malzemenin şekli birleşiyor (G10c); örneğin AstroKitty, tepesinde küçük roket olan bir kedi.
- **Siluetten açılışa:**
  - Sonuç kazanın üstündeki kaidede 0,6 sn siyah siluet ve "?" olarak görünüyor. Kenarında nadirlik renginde hafif bir hale var.
  - Sonra renkleniyor ve ölçek zıplaması yapıyor; sonuç kartında isim harf harf yazılıyor.
  - Yaklaşık 3 sn dönerek gösteriliyor, ardından Pet omuza, Gear ele uçuyor.
- **Keşif Kitabı:** Bulunmayanlar siyah siluetli 3D resimle, bulunanlar renkli resimle görünüyor. Siluetlerin hiçbir zaman bulunmuş bir sonucu göstermediği test ediliyor.
- **Patlama parlaklığı:**
  - Konfeti 80 → 30 parçacık, renkli; flaş 1 parçacık.
  - Işık 10'a fırlamıyor, en fazla 2.
  - Ekran flaşı en fazla +0,08 ve 0,2 sn.
- **Alt ajan:** harita-testci kontrol listesine "patlama/açılış sırasında aşırı parlama" maddesi eklendi.
- **Testler:** 101 test geçiyor, lint hatasız.

**Studio'da elle test**
1. **Açılış:** Karıştır. Patlamadan sonra kazanın üstündeki kaidede siyah bir şekil ve "?" görünmeli. Rare sonuçta mavi, Epic sonuçta mor kenar ışığı olmalı.
2. **Renklenme:** Yaklaşık yarım saniye sonra şekil renklenip zıplamalı ve kart açılmalı; isim harf harf yazılmalı. Şekil 3 sn dönüp sana uçmalı.
3. **Parlaklık:** Patlama anında ekran beyaza boğulmamalı, sadece çok kısa ve hafif bir aydınlanma olmalı.
4. **Kitap:** Keşfedilmemiş kutularda siyah siluetler, bulunanlarda renkli küçük modeller görünmeli.

## G10f – Mix Bilgisayarı ve sinematik kamera (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Mix Bilgisayarı ve sinematik kamera")
- **Mix Bilgisayarı:**
  - Kazanın önünde: ekranında "MIX" yazıyor, yanıp sönen butonları ve anteni var. Kazana iki pirinç boruyla bağlı.
  - "Mix" istemi var; yakına gelince panel kendiliğinden de açılıyor.
  - Sunucu artık karıştırma mesafesini bilgisayara göre kontrol ediyor.
- **Akış:** Ekran yanıp sönüyor, malzemeler borulardan akıp kazana zıplıyor.
- **Sinematik kamera:**
  - Önde sonuç, arkada billboard: ilk 3 karıştırmada 3 sn, sonra 1,5 sn.
  - Dokununca atlanıyor ve sadece o oyuncuda oynuyor.
  - Eski FOV zoom'u kaldırıldı.
- **harita-testci:** Kontrol listesine "sinematik kadraj net mi?" maddesi eklendi.
- **Testler:** 101 test geçiyor, lint hatasız.

**Studio'da elle test**
1. **Bilgisayar ve panel:** Doğduğunda kazanın önünde bilgisayar görünmeli. Yaklaşınca "Mix" istemi çıkmalı ve panel açılmalı; uzaklaşınca kapanmalı. Kazanın arka tarafında panel açılmamalı.
2. **Borular:** İki malzeme seçip MIX'e bas. Ekran yeşil yanıp sönmeli, malzemeler borulardan kazana akmalı.
3. **Kamera:** Sonuç gelince kamera kazana ve billboard'a dönmeli. Ekrana dokununca hemen sana geri dönmeli. 4. karıştırmadan sonra sinematik kısalmalı.
4. **Mobil:** Sinematikten sonra kamera kontrolü normal olmalı; joystick ve kamera kaydırma çalışmalı.

## G10i – Her bölgenin kendi gökyüzü (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Bölge gökyüzleri")
- **Saf modül:** `Shared.ZoneSky` bölge temalarını, konuma göre karışım ağırlıklarını, karıştırmayı ve histerezisi içeriyor. 7 Lune testiyle kontrol ediliyor:
  - Her bölge merkezi kendi temasını veriyor; meydan ve doğma noktası nötr.
  - Ağırlıkların toplamı her yerde 1, sınırda sıçrama yok.
  - Okunabilirlik sınırları korunuyor.
- **İstemci:** `SkyController` temaları yumuşakça geçiriyor; sinematik kamera sırasında meydan teması kullanılıyor.
- **Gökyüzü işaretleri:** Gökkuşağı kemeri, volkan dumanı ve kıvılcımlar, slime aurorası, sıcak hava balonu (yaklaşık 46 parça).
- **harita-testci:** Kontrol listesine tema okunabilirliği ve parlaklık maddesi eklendi.
- **Testler:** 108 test geçiyor, lint hatasız.

**Studio'da elle test**
1. **Görünürlük:** Meydandan dört yöne bak. Doğuda gökkuşağı, kuzeyde duman, batıda yeşil aurora, güneyde balon görünmeli.
2. **Geçişler:** Her bölgeye yürü; gökyüzü 1,5 sn içinde yumuşakça değişmeli. Volkan turuncu, Slime Lab mor ve yıldızlı olmalı.
3. **Sınırda titreme:** Bölge sınırında ileri geri yürü; gökyüzü titrememeli.
4. **Okunabilirlik:** Her bölgede isim etiketleri ve billboard okunmalı; Slime Lab fazla karanlık olmamalı.
5. **Sinematik:** Bir bölgedeyken karıştırma yapılırsa sinematik sırasında meydan teması görünmeli.

## G10j – Ses tasarımı (2026-12-05)

**Yapılanlar**
- **Ses haritası (`docs/SES.md`):** 46 anahtarlık tek tablo: an, his, süre, grup, ses seviyesi, Creator Store arama kelimeleri ve boş asset ID sütunu. İçerik:
  - 10 malzeme imzası.
  - Mix anının tamamı: beep, pipe, bubble, tick, explode, riser, drumroll, nadirlik vuruşları, crowd.wow, gloop.
  - Ekonomi ve arayüz sesleri.
  - 5 bölge ambiyansı ve meydan müziği.
  - Pet sesleri ve G10k yumurta sesleri.
- **Kod:**
  - `Shared.SoundCatalog` saf veri ve seçim mantığı içeriyor. `Sfx` istemci modülü şunları sağlıyor:
    - Gruplar ve compressor.
    - 3D çalma, döngüler, ambiyans geçişi, müzik kısma, titreşim.
  - Eski `Sounds.luau` silindi; artık katalog dışında hiç ses ID'si yok (testli).
- **Ayarlar:** ⚙️ butonu 4 grup için −/+ ses ayarı açıyor. Sunucu değeri doğrulayıp oyuncu verisinde saklıyor; `SetVolume` remote'unda hız sınırı var.
- **Başka oyuncular:** Yeni `MixNearby` remote'u sadece aşamayı ve nadirliği gönderiyor; malzeme ve sonuç sırrı açığa çıkmıyor.
- **Testler:** 120 test geçiyor (12 yeni ses ve ayar testi), lint hatasız.
  - Varyasyon seçimi, ±%5 perde, bekleme süresi ve boş ID'nin atlanması test ediliyor.
  - SES.md ile katalog aynı anahtarları içeriyor; koddaki her `Sfx.play` çağrısının katalogda karşılığı var.

**Kullanıcıdan beklenen:** `docs/SES.md` tablosundaki arama kelimeleriyle Creator Store'dan ücretsiz sesler seç. ID'leri `SoundCatalog.luau` içinde ilgili anahtarın `ids` listesine yaz (istersen 2–3 varyasyon).

**Studio'da elle test**
1. **Eksik sesler:** Play'e bas. Output'ta "N sounds have no asset id yet" uyarısı bir kez görünmeli; başka ses hatası olmamalı.
2. **Mix sesleri:** Malzeme topla, tık sesi gelmeli. Karıştırınca bip, boru, fokurtu, tik-tak ve patlama sırayla duyulmalı; açılışta çan veya fanfar gelmeli.
3. **Ayarlar:** ⚙️ panelinde Müzik'i 0'a indir, oyundan çık ve yeniden gir; ayar kalıcı olmalı.
4. **3D sesler:** İki oyunculu testte (Test → Players 2) birinin karıştırması diğerinde kazandan duyulmalı.

## G10k – Gizemli Yumurta avı (2026-12-05)

**Yapılanlar** (ayrıntılar `docs/TASARIM.md` → "Gizemli Yumurta avı")
- **Saf mantık:** `src/server/EggHunt.luau` uygunluk, bölge ve nokta seçimi, süre aşımı ve doğrulama içeriyor. `PlayerData` şu durum geçişlerini yönetiyor:
  - `finishBrew` yumurta oluşturuyor ve hiçbir şey vermiyor.
  - `breakEgg` ödülü bir kez veriyor.
  - Yumurta beklerken `startBrew` "EggPending" ile reddediliyor.
  - `sanitize` bozuk ya da zaten keşfedilmiş yumurtayı siliyor.
- **Harita:** Her bölgede 5 saklanma noktası var (`MapLayout.getEggSpot`).
- **Sunucu:** `EggService` yumurtayı haritaya koyuyor ve vuruşları sayıyor. `GameService` vuruşu sahiplik, mesafe ve hız sınırıyla doğruluyor; tekrar girişte yumurtayı geri koyuyor veya açıyor.
- **İstemci:**
  - `EggHunt.luau`: etiketler, ışık sütunu, sıcak-soğuk ses ve titreşim, ekran kenarı oku, 60 sn sonra iz, "Kır!" istemi, çatlak ve sallanma.
  - Uçuş efekti ve yumurta yerinde açılış.
  - Sonuç kartında "Hemen giy!" butonu.
- **Testler:** 128 test geçiyor (8 yeni yumurta testi), lint hatasız.
  - Her Rare/Epic tarifin bölgesi kendi malzemelerinden birinin bölgesi.
  - Saklanma noktaları zeminde, objelerden ve doğma noktalarından uzak, birbirinden ≥ 10 stud uzak.
  - Durum geçişlerinde çift ödül yok.

**Studio'da elle test**
1. **Yumurta uçuşu:** Daha önce karıştırmış bir oyuncuyla yeni bir Rare tarif dene, ör. Kitten + Rocket. Yumurta mavi izle uçmalı; billboard'da "??? ... arıyor!" görünmeli.
2. **İpuçları:** Işık sütunu ve ekran kenarındaki ok yumurtayı göstermeli. Yaklaştıkça bip sıklaşmalı; 1 dk bekleyince iz çıkmalı.
3. **Bekleyen yumurta:** Yumurta beklerken MIX butonu "Önce yumurtanı kır!" demeli.
4. **Kırma:** Yumurtada "Kır!" ile 3 vuruş yap. Çatlaklar büyümeli; sonunda sonuç yumurtanın yerinde açılmalı ve "Hemen giy!" butonu çalışmalı. Coin ödülü gelmeli.
5. **Kalıcılık:** Yumurtayı kırmadan çık ve gir; yumurta aynı yerde olmalı. 10 dk sonra girersen kendiliğinden açılmalı.
6. **İki oyuncu:** İkinci oyuncu yumurtayı etiketiyle görmeli ama "Kır!" istemi çıkmamalı.

## G10l – Motor içi otomatik harita testi (2026-12-05)

**Yapılanlar**
- **`scripts/engine-test.sh`:** Anahtarı ortam değişkeninden ya da `~/.config/oyun1/roblox.env` dosyasından okur, sonra:
  1. `rojo build` yapar.
  2. Place'i **sadece Test place'ine**, yayınlamadan **Saved** sürüm olarak yükler (`POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Saved`, kapsam `universe-places:write`). Dönen sürüm numarası 3. adımda kullanılır (`.../versions/{version}/luau-execution-session-tasks`).
  3. `tests/engine/map_test.luau` dosyasını Open Cloud Luau Execution ile çalıştırır (kapsam `universe.place.luau-execution-session:write`).
  4. Görevi ve logları yoklar, `docs/MOTOR_TEST_RAPORU.md` dosyasını yazar.
  - Çıkış kodu: başarısız kontrolde 1, API hatasında 3. Anahtar ya da ID yoksa "atlandı" deyip 0.
  - API uç noktaları ve kapsamlar resmi dokümandan doğrulandı (2026-12-05).
- **Motor testi (`tests/engine/map_test.luau`):** Haritayı kendisi kurup şunları kontrol ediyor:
  - PathfindingService ile yol ve yürüme süresi.
  - Raycast ile görüş çizgileri.
  - Düşme ve sıkışma.
  - Parça, ışık, Neon, Bloom ve Atmosphere denetimi.
  - Ada sınırında 72 yönde yürüme ve zıplama.
- **Dokümanlar:** README'ye kurulum adımları, CLAUDE.md "Her adımın sonunda" listesine motor testi adımı eklendi.
- **Durum:** Test **çalıştırılamadı**. Anahtar dosyası var ama universe ve test place ID'leri henüz yer tutucu (sayı değil), bu yüzden hiçbir şey yayınlanmadı.

**Kullanıcıdan beklenen:** `~/.config/oyun1/roblox.env` içindeki `ROBLOX_UNIVERSE_ID` ve `ROBLOX_TEST_PLACE_ID` değerlerine gerçek sayısal ID'leri yaz, sonra `scripts/engine-test.sh` çalıştır.

## G10 inceleme düzeltmeleri (harita-testci Tur 2 + G10m kıdemli inceleme) (2026-12-05)
- **harita-testci Tur 2:** 8 SORUN'un hepsi düzeltildi (ayrıntılar `docs/HARITA_RAPORU.md` → "Tur 2 düzeltmeleri"):
  - Billboard yazıları okunur hale getirildi.
  - Sinematik açı yükseltildi; test artık çakışmayı yakalıyor.
  - Gökkuşağının yönü düzeltildi; yumurtalar çakışmıyor.
  - Slime Lab saati 17,8 oldu, etiket çakışmaları giderildi.
  - Elips şekiller gerçekten elips; konfeti yumurtanın yerinde.
- **Kıdemli inceleme (`docs/INCELEME_RAPORU.md`):**
  - KRİTİK yok.
  - 8 ÖNEMLİ bulgunun 7'si düzeltildi. 8.'si (yayınlama uç noktası) resmi dokümanla doğrulandı, değişiklik gerekmedi.
  - 16 KÜÇÜK bulgunun 13'ü düzeltildi; 3'ü G11 özetinde.
- **Çit:** Görünmez `FenceGuard` ile zıplayarak adadan düşme engellendi.
- **Testler:** 130 test geçiyor, lint hatasız. Motor testi atlandı (ID'ler yer tutucu).

**Studio'da elle test**
1. **Billboard:** Doğma noktasından billboard'daki isim ve son 3 keşif okunabilmeli.
2. **Sinematik:** Sinematik sırasında sonuç billboard'un altında görünmeli. Patlamadan hemen sonra ekrana dokun: görüş açısı normale dönmeli, dar kalmamalı.
3. **Çit:** Ada kenarına koşup zıpla; düşmemelisin.
4. **Şekiller:** Yumurta ve bulutlar yuvarlak değil, uzun ve yassı görünmeli.
5. **Yumurta süresi:** Yumurtayı 10 dk bulmazsan oturum içinde kendiliğinden açılmalı.

---

## G11 – G8–G10 özeti (2026-12-05)

**Yapılanlar**
- **G8 Parlaklık:** Bloom 0,3/2/18, Exposure −0,15, ışıklar ≤ 2, Neon sadece küçük vurgularda, parçacıklar ≤ 0,5.
- **G9 Harita testi altyapısı:** Saf `MapLayout`, geometri testleri, `harita-testci` alt ajanı.
- **G10 Büyük harita:**
  - Ada yarıçapı 130; 4 bölge 78 stud uzakta. Doğma noktası kazanın yanında.
  - Malzeme noktaları bölgelere dağıtılmış, en fazla 23.
- **G10b Billboard:** Dev keşif billboard'u ve keşif akışı (saf `DiscoveryFeed`).
- **G10c Malzeme şekilleri:** Malzemeler top değil, kendine benzeyen yer tutucu şekiller. Sonuçlar iki malzemeyi birleştiriyor.
- **G10d Dükkân:** Büyücü marketi, vitrinler ("Buy" ile seçili açılan panel) ve el sallayan satıcı.
- **G10e Açılış:** Siluetten renge açılış, harf harf isim, kitapta siluetler, yumuşak patlama.
- **G10f Mix Bilgisayarı:** Borular ve atlanabilen sinematik kamera.
- **G10g Malzemeler:** Trend malzeme seti ve 30 tarif.
- **G10h Dil desteği:** EN/TR altyapısı (`Strings`, `L`).
- **G10i Gökyüzleri:** Bölge temaları (saf `ZoneSky`) ve gökyüzü işaretleri.
- **G10j Ses:** Ses haritası (`docs/SES.md`), `SoundCatalog`, kayıtlı grup ses seviyeleri, 3D ve titreşim.
- **G10k Yumurta avı:** Gizemli Yumurta avı; sunucu otoritesi, kalıcılık, testler.
- **G10l Motor testi:** Motor içi harita testi altyapısı (Open Cloud).
- **G10m İnceleme:** Kıdemli inceleme ve düzeltmeler.
- **Durum:** 130 Lune testi geçiyor, luau-lsp hatasız.

**Harita raporunun kısa özeti** (`docs/HARITA_RAPORU.md`)
- **Tur 1:** Bölge tabelaları, isim etiketleri, Pazar zemini, kazan etiketi ve çit sorunları bulundu, düzeltildi.
- **Tur 2:** 13 kontrolün 8'i geçti, 5'inde toplam 8 SORUN çıktı ve hepsi düzeltildi.
  - Geçenler: mesafeler, yürüme süreleri, malzeme ve yumurta noktaları, ada sınırı, parlaklık, performans.
  - Parça sayısı: yaklaşık 405 statik, malzemelerle yaklaşık 600; sınır 800.

**Açık kalanlar**
- ~~Motor testi hiç çalışmadı~~ → 2026-12-05: ID'ler dolu, motor testi çalışıyor (18/18).
- **Ses ID'leri:** `docs/SES.md` → `SoundCatalog` içinde kullanıcının seçmesi gerekiyor. Şimdilik bazı yerleşik test sesleri var, çoğu sessiz.
- **İncelemede ertelenenler:**
  - Kopya `PendingEgg` tipi (luau-lsp sınırı).
  - Yumurta sunucu akışının Lune testi.
  - Gerçek parça sayısının motorda ölçülmesi.
- **Henüz yapılmayanlar:** Butik/ayna; G10l yol testi bunu atlıyor.
- **Kullanıcı kararı bekleyenler:** Malzeme temalarının yenilenmesi ve para kazanma kararları; bunlara dokunulmadı.

## Üçüncü tur (2026-12-05)

### G12a – Pet gelmiyor
**Kök neden (tek cümle):** Kodla kurulan pet gerçek motorda R15 ve R6 karakterde oluşuyor, görünüyor ve takip için doğru kuruluyor (motor testi: 15/15 parça görünür, karaktere 3,1 stud); Studio'da görünmemesinin nedeni, place dosyasındaki `Assets.Models` şablonlarının kullanıcının ağında NetFail ile yüklenemeyen mesh'leri (7430071xxx) kullanması.

- **Zincirin geri kalanı da sağlam:** Kart butonu `Equip` remote'unu çağırıyor; ilk pet kendiliğinden kuşanılıyor; yeniden doğunca tekrar takılıyor. PlushShark Common olduğu için yumurtaya girmiyor.
- **Düzeltmeler:**
  - Mesh yüklenemezse renkli küre ve isim etiketi çıkıyor (`Client.PetFallback`).
  - Takip ve fizik kontrolü loglanıyor (`[PetEquip] ... follow check`).
  - Rare veya Epic bir keşif yumurtaya girdiğinde mesaj artık "keşfin (pet bile olsa) içinde" diyor.
- **Motor testi:** "Pet: PlushShark R15/R6 ... görünür ve takibe hazır" kontrolleri eklendi.
- **Hâlâ açık:** Fizik bu testte adım atmadığı için takibin kendisi ancak Studio'daki `follow check` satırıyla kanıtlanabilir.

### G12 – Butik ve satışlar
- **Tasarım:** `docs/TASARIM.md` "Butik ve satışlar". Oluşturulacak ürünler: `docs/URUNLER.md` (19 Developer Product ve 1 Game Pass).
- **Yuvalar ve sahiplik:**
  - 7 yuva: Şapka, Sırt, Aura, İz, Mix Efekti, Takipçi, El. Takipçi ve El sadece mix sonuçlarıyla doluyor.
  - Kayıtta `wearing`, `owned`, `purchases`, `quickBrew`, `stash`, `reduceEffects` ve `eggsBroken` alanları var. Eski `equipped` alanı yükleme sırasında yuvasına taşınıyor.
  - Takipçi yuvası boşken yeni pet kendiliğinden giyiliyor (G12a).
- **Satın almalar:**
  - `Server.Receipts` saf ve testli; makbuz idempotent işleniyor.
  - `Server.Monetization`: `PurchaseGranted` sadece PurchaseId'yi içeren kayıt tamamlanınca dönüyor (`DataService.saveAndWait`, 15 sn).
  - Hızlı Kazan Game Pass'i mix süresini yarıya indiriyor.
  - Coin alımı sadece sunucuda ve bakiye kontrolüyle yapılıyor.
  - Başarı ödülleri hiçbir yoldan satın alınamıyor; oyuncu girişte de kontrol ediliyor.
- **Görünüm:**
  - `Shared.CosmeticLooks` (saf) ve `Shared.Cosmetics` şapka, pelerin, aura ve iz kuruyor; mesh yok. 5 parçalık tam sette parıltı var.
  - Mix Efekti kazan patlamasını boyuyor ve herkes görüyor.
  - Uzaktaki efektler kısılıyor (`Client.CosmeticLod`). "Efektleri azalt" ayarı kaydediliyor.
- **Arayüz (`Client.BoutiqueView`):**
  - Karakter ekranında 3D önizleme, 7 yuva ve eşya şeridi var. Sürükle-bırak (parlama, mıknatıs, pop, sallanma) ve dokun-dokun çalışıyor.
  - Butik panelinde her yuva için bir sekme ve Ekstralar var. "Dene" kartın üstünde, "Satın Al" altında. Coin alımı onay istiyor; ID'si olmayan ürün "Yakında" gösteriyor.
  - "Dene" 20 sn boyunca ürünü sadece oyuncunun kendisinde gösteriyor.
- **Harita:** Fiziksel butik pazar yolunun yanında: 62 parça, 3 manken, 2 reyon ve ayna.
  - Motor testi 20/20 geçti. Butiğe ve aynaya yol var.
  - Tente katıyken çatının altında yol bulunamıyordu; tente çarpışmasız yapıldı.
- **Analitik:**
  - `Boutique` hunisi: açıldı → denendi → satın alma başladı → tamamlandı.
  - Ayrıca `Purchase` özel olayı.
- **Testler:** 273 test geçiyor. Yeni test dosyaları: `purchases`, `cosmetics` ve `boutiquecards`; `playerdata` ve `petequip` güncellendi.

### G12b – İnceleme
- Raporlar `docs/INCELEME_RAPORU.md` dosyasında: kıdemli inceleme ve harita incelemesi.
- KRİTİK bulgu yok.
- Düzeltilen ÖNEMLİ bulgular:
  - Game Pass doğrulaması.
  - Bayat ekranda iki kez ödeme kilidi.
  - Testli makbuz kararı.
  - Dürüst manken etiketleri.
  - Okunaklı fiyat etiketleri.
  - İçeride yol ve kamera sorunu.
- Testler: 274 geçti, analiz temiz, motor testi 20/20.

### G12c – Bildirimler görünmüyordu
- Bildirimler kendi katmanında (DisplayOrder 20); her panelin üstünde, panel açıkken üst kenarda.
- Coin yetmeyince: "Yeterli coin yok: {fiyat} lazım, sende {coin} var. Haritadan ücretsiz malzeme topla!"
- Parası yetmeyen düğme gri, "🔒 X coin eksik"; basınca sunucuya istek gitmiyor.

### G12d – Pet belirgin değildi
- 3,2 stud (Epic en fazla 4), karakterin sağ-önünde; süzülme, gecikmeli takip, dururken oyuncuya dönüş.
- Beyaz kontur, Rare/Epic zemin halkası, isim etiketi (40 stud'a kadar).
- Mesh yüklenemezse kodla kurulan yer tutucu; Studio'da pet başına bir uyarı. `[AssetOwners]` satırları mesh sahiplerini yazıyor.
- Motor testi: pet 3,2 stud, karaktere 3,4 stud.

### G12e – İlk yayın vitrini
- Robux ile 8 ürün; Rainbow ve Slime gizli (`active = false`), sahip olan yine giyebiliyor, makbuz yine veriliyor.
- Butikte 3 manken: Galaxy ve iki coin kombini. `URUNLER.md` 8 ürünlük tabloyla yenilendi.

### G12f – Dönen billboard
- 5 sayfa (son keşif, son mixler, slogan, en çok keşfedenler, sunucu sayacı); boş sayfa atlanıyor.
- Yeni keşif ve yumurta avı döngüyü hemen kesiyor. Mix güncellemeleri saniyede en fazla 2.
- harita-testci okunurluk bulguları (1 kritik, 3 önemli, 2 küçük) düzeltildi.

### G12g – Ürün ID'leri
- `~/oyunlar/urun-idleri.json` bulundu; `scripts/urun-idlerini-bagla.py` 8 ID'yi fiyatları doğrulayarak bağladı.

## G13 – Üçüncü tur özeti (2026-12-05, G12c–G12g sonrası güncellendi) – DURDUM
**Yapılanlar:** G12a, G12, G12b, G12c, G12d, G12e, G12f, G12g. Hepsi push edildi. Testler 292/292, analyze temiz, motor testi 0 hata.

**Pet kök nedeni:**
- Kodla kurulan pet gerçek motorda R15 ve R6'da kuruluyor, görünüyor ve takibe hazır.
- Studio'da görünmemesinin nedeni place'teki `Assets.Models` şablonlarının mesh'lerinin (7430071xxx) yüklenememesi (NetFail).
- Artık o durumda petin kodla kurulan yer tutucusu çıkıyor; ayrıca pet büyük ve belirgin (G12d).
- Mesh'lerin sahibini bu oturumda göremedim: mesh'ler sadece senin place dosyanda ve oraya dokunmadım. İki olasılık:
  1. Ağ: bu ağ (proxy/VPN) 7430071xxx serisini engelliyor. Başka ağda yükleniyorsa sebep bu; oyuncular etkilenmez.
  2. Sahiplik: mesh senin hesabın (ColdHolly0050) değilse ve herkese açık değilse yüklenmez.
- **Senin adımların:** Studio'da Play → Output'taki `[AssetOwners]` satırlarına bak (sahip, public domain). Ne yapacağın `docs/ASSETS.md`'de adım adım yazıyor.

**Studio'da elle test listesi (Play, mümkünse telefon emülatörüyle de):**
1. **Pet:** İlk peti bul. Kendiliğinden yanına gelmeli; sağ-önünde, büyük, süzülüyor, beyaz konturlu, üstünde adı var. Output'ta `[PetEquip] ... following` olmalı. Koşunca biraz gecikmeyle gelmeli. Mesh yüklenemiyorsa yer tutucu görünmeli ve Output'ta bir uyarı çıkmalı.
2. **Bildirimler:** Butik veya bir panel açıkken parası yetmeyen bir şeye bas: mesaj panelin üstünde, okunur olmalı ve sunucuya istek gitmemeli. Dükkânda parası yetmeyen malzemede "🔒 X coin eksik" yazmalı.
3. **Karakter ekranı (sol ortada "🧍 Ben"):** Kartı sürükle, uyan yuva parlamalı; dokunmatikte karta sonra yuvaya dokun; dolu yuvada "Çıkar".
4. **Butik paneli:** Sadece Galaxy ve coin ürünleri görünmeli (Rainbow/Slime hiç yok). Coin ürünü onay sormalı. Başarı ödüllerinde ilerleme görünmeli.
5. **"Dene":** Şapka, pelerin, aura, iz 20 sn karakterinde; Mix Efekti önünde patlamalı.
6. **Harita / butik:** 3 manken: ortada Galaxy, yanlarda coin kombini ("Coin kombini", "X 🪙'den"). Coin mankeni butiği Şapka sekmesinde açmalı. Kamera sıçramamalı.
7. **Billboard:** Sayfalar kayarak değişmeli; doğma noktasından başlık ve slogan, kazandan mix satırları okunmalı. Bir ilk keşif yapınca pano hemen keşif sayfasına geçmeli (sinematik sırasında görünmeli).
8. **Giyilen eşyalar ve efektleri azalt:** İkinci test oyuncusu görmeli; ayar yeniden girişte kalmalı.
9. **Robux (ID'ler bağlı):** 8 ürünü Studio test satın almasıyla dene. Ürün gelmeli; sahip olunan parça tekrar alınamamalı; Galaxy setinin tamamı alınınca 5 parça gelmeli; Malzeme Paketi'nde fazlası sonra gelmeli; Hızlı Kazan'da süre yarıya inmeli.

**Oluşturulacak ürünler:** `docs/URUNLER.md` üstündeki 8 ürün (Galaxy Hat 29, Galaxy Trail 39, Galaxy Cape 49, Galaxy Aura 69, Galaxy Mix Effect 79, Galaxy Full Set 179, Ingredient Pack 25, Fast Cauldron 99 Game Pass). Bunlar oluşturulmuş ve ID'leri bağlandı.

**Ürün görselleri:** `assets/urunler/*.png` Dashboard'da simge olarak kullanıldı. Oyunun içinde göstermek için Studio'ya yüklenmeleri gerekiyor; şimdilik butik kodla çizilen önizlemeleri kullanıyor.

## Dördüncü tur (2026-12-05)
### G14 – Pet hareketi istemcide
- Sunucu sadece `PetId` niteliğini yazıyor. Sunucuda pet modeli, fizik, AlignPosition ve ağ sahipliği yok.
- Her istemci bütün petleri kendisi çiziyor (`Client.Pets`): sabit, çarpışmasız, tek bir kare döngüsü.
- Hareketi saf `Shared.PetMotion` hesaplıyor: kare hızından bağımsız, zemin üstünde süzülme, dururken titremesiz dönüş, 25 stud'dan uzaktaysa ışınlanma.
- Testler: 30 ve 144 FPS aynı sonucu veriyor, açı titremiyor, ışınlanma, zemine gömülmeme, süzülme genliği.
- Motor testinde gerçek haritada en büyük kare arası sıçrama 0,53 stud.

### G14c – Ses dengesi
- `Shared.SoundMixer`: en fazla 12 ses ve öncelik sırası, kategori hedef seviyeleri, ses başına `gain`, tek bölge ortamı, başka oyuncu kuralı, iz "vınn"u.
- Giyme sesi sadece oyuncunun kendi eyleminde çalıyor. Satın almada tek "ka-ching"; Mix Efekti patlama sesinin yerine çalıyor.
- Studio ölçüm aracı eklendi: `workspace:SetAttribute("MeasureSounds", true)`.

### G14d – Ses kimliği
- 22 tonlu ses (Do majör pentatonik) `ses-idleri.json`'dan bağlandı. Eski kütüphane sesleri o anahtarlardan kalktı.
- Bu seslerin perdesi hiç değişmiyor. Yumurta kırma 3 yükselen nota.
- SFX ve UI ortak reverb + EQ zincirinden geçiyor. Seviye sırası testle korunuyor.
- Sert kütüphane sesleri (roket, dino yumurtası) kısıldı.

### G14b – İnceleme
- Kritik bulgu yok. 3 önemli ve 6 küçük bulgu düzeltildi (`docs/INCELEME_RAPORU.md`): hayalet ses kaydı, sessizce çalan ortam döngüleri, petin başka oyuncunun başına çıkabilmesi.

## G15 – Dördüncü tur özeti (2026-12-05) – DURDUM
**Durum:** G14, G14c, G14d ve G14b push edildi. Testler 311/311, analyze temiz, motor testi başarılı.

**Studio'da kontrol listesi (Play; pet testleri için Test → 2 oyuncu):**
1. **Kendi petin:**
   - Yürürken, koşarken, zıplarken, dönerken, yeniden doğarken ve merdivende titriyor mu?
   - Zıplayınca pet zıplamamalı. Merdivende zemine gömülmemeli. Yeniden doğunca uzaktan uçarak gelmemeli, hemen yanında belirmeli.
   - Output'taki `[PetMotion] dist=.. jump=..` satırında `jump` 0,6'nın altında mı? (Her 2 sn'de bir; motor testinde 0,53.)
2. **İkinci test oyuncusunun peti:** Aynı hareketlerde onun ekranında da senin ekranında da akıcı mı? 150 stud'dan uzakta kayboluyor mu?
3. **Pet değiştirme:** Hızlıca birkaç pet giyip çıkar. Tek pet görünmeli; mesh yüklenmezse yer tutucu çıkmalı, ikisi birden asla.
4. **Sesler:**
   - Bölge değişince ortam sesi 1,5 sn'de değişmeli; iki bölge sesi üst üste duyulmamalı.
   - Giy/çıkar sesi sadece senin dokunuşunda çalmalı; girişte ve yeniden doğuşta çalmamalı. İzle koşmaya başlayınca kısık "vınn" (en az 3 sn arayla).
   - Coin ürünü alınca tek "ka-ching".
   - Yumurta kırarken 3 yükselen nota; geri sayım ve coin sesleri hep aynı tonda.
5. **Ses ölçümü:** `workspace:SetAttribute("MeasureSounds", true)` yaz. Output'taki tabloyu ve `SoundCatalog.GAINS` satırlarını bana gönder; kütüphane seslerinin `gain`'lerini yazacağım (`docs/SES_SEVIYELERI.md`).

**Senin seçmen gerekenler:**
- Sert tonsuz sesler (roket, dino yumurtası) sadece kısıldı. Daha yumuşak, çizgi film tarzı karşılıklarını Studio'da dinleyip seçmen gerekiyor.
- Geçici sesleri de seçmen gerekiyor: `docs/SES.md`'de "(geçici)" yazanlar.

## Beşinci tur (2026-12-05)

### G16 – İlerleme sistemi
- **Bölge kilitleri:** Oyuncak Pazarı baştan açık. Slime Lab 2 keşifte, Okyanus 6'da, Volkan 12'de açılıyor. Kilitli bölgenin etrafında tabelalı kapısı olan bir çit var ve sunucu kilidi her yerde zorluyor: toplama, gizli element, dükkân, yumurta. İlk kilit açılmadan önceki karışımlar hep yeni bir tarife yardım ediyor.
- **Karıştırıcı Seviyesi (1–30):** XP veren eylemler karıştırmak, keşfetmek, yumurta kırmak ve hedef tamamlamak. Her seviye coin veriyor. Unvanlar ve seviyeyle açılan coin eşyaları var; oyuncuların başında ⭐ rozeti görünüyor. Simülasyonda medyan oyuncu seviye 5'e 14,8 dk'da, seviye 10'a 59,8 dk'da ulaşıyor.
- **Hedefler:** Ekranda her zaman 3 kısa hedef var. **Geliştirmeler** coin'le alınıyor: Hızlı Karıştırma ve Büyük Çanta. Bütün tarifleri bulan oyuncu %10 şansla Shiny sonuç alabiliyor (Robux ile satılmıyor).

### G16a – Müzik ve ortam
- **Ana tema:** Her bölgenin kendi enstrümanlarıyla çalan bir versiyonu var. Bölge değişince bir sonraki ölçüde, aynı konumdan çapraz geçiş yapılıyor.
- **Müzik kaydırıcısı:** Ayarlarda ayrı bir Müzik kaydırıcısı var, varsayılan %60.
- **Ortam sesleri:** Gerçek kayıtlar kullanılıyor. Kazanın üstünde 3B fokurtu var. Ortamlar müzikten en az 6 dB kısık.
- **Kış kayıtları:** Kış seslerinin anahtarları (`kis.*`) katalogda hazır.

### G16b – İnceleme
- Kritik bulgu yok. Altı önemli bulgu düzeltildi:
  1. Shiny hiç çıkmıyordu; zar artık üretim çağrılarında da geçiriliyor.
  2. Hedefler birlikte küçük bir coin döngüsü açıyordu. Ödüller düşürüldü; test artık bir turun ilerletebildiği bütün hedeflerin toplamına bakıyor.
  3. Hızlı Kazan pass'i olan oyuncu Hızlı Karıştırma alamıyor; zaten işe yaramıyordu.
  4. Hedef listesi açık panellerin "Al" düğmelerini kapatıyordu.
  5. İlk ziyaret turu kilitli bölgeleri gösteriyordu; artık "keşfettikçe açılır" diyor.
  6. Kilit açılış sinematiği hata korumasız çalışıyordu; artık bir hata olursa kamera ve çit geri geliyor.
- Küçük bulgular da düzeltildi: çıkarken biten karışımın XP'si artık kaybolmuyor, aynı türden iki hedef aynı anda verilmiyor.
- XP çubuğunun billboard alanıyla çakışması ve küçük dokunma hedefleri G17a'da (arayüz kiti) çözülecek.

## G17 – Beşinci tur özeti (2026-12-05) – kullanıcı isteğiyle durmadan altıncı tura geçildi
**Durum:** G16, G16a ve G16b push edildi. Testler 338/338, analyze temiz, motor testi başarılı (çitler 72 yönde tutuyor).

**Studio kontrol listesi: yeni bir hesapla ilk 10 dakika.**
Önce `DataStore` verisini sıfırla ya da Studio'da test hesabıyla gir. Saat tut ve şunları not et:
1. **İlk kilit:** Slime Lab kaçıncı dakikada açıldı? Hedef 5 dakikanın altı (simülasyonda medyan 2–3 dk).
   - Açılış anı: kamera kapıya dönüyor mu, kapılar açılıp duvar dalga gibi iniyor mu, sonra kontrol sana geri geliyor mu?
2. **Hedefler:** Üç hedef her an anlaşılır mıydı? İkon ve kısa metin yeterli mi?
   - Hiç "yapılamaz" bir hedef çıktı mı? Örneğin kilitli bölgeden bir şey isteyen.
   - Telefonda liste 10 dakika sonra katlanıyor mu?
3. **Seviye:** 10. dakikada kaçıncı seviyedesin? Hedef 3–4.
   - Seviye atlama bandı sonuç kartının üstüne binmeden geliyor mu?
4. **Kilitli bölge:** Çite yürü. "🔒 N keşifle açılır" bildirimi çıkıyor mu? Zıplayarak ya da süslere tırmanarak içeri girebiliyor musun? Girememelisin.
5. **Müzik:** Bölgeler arasında yürü. Melodi kopmadan başka enstrümanlara geçiyor mu? Müzik kaydırıcısı çalışıyor mu?
   - Not: Müzik dosyalarını (`assets/sesler/music.*.ogg`) yükleyip ID'leri `ses-idleri.json`'a ekleyene kadar müzik sessiz.
6. **Geliştirmeler:** Seviye panelinden Büyük Çanta al; çantada 2 yuva daha görünmeli. Hızlı Kazan pass'in varsa Hızlı Karıştırma "zaten en hızlı" yazmalı.

## Altıncı tur (2026-12-05)

### G17a ek – Dört ekran tasarımı
- Ayarlar, Keşif Kitabı, Butik ve Ben ekranları `docs/arayuz/*.png` tasarımlarına göre yeniden kuruldu. Ayrıntılar ve sapmalar `docs/ARAYUZ_RAPORU.md` içinde.

### G17b – Fotoğraf Stüdyosu (sahne hazır, çekim modeller gelince)
- Sahne, ışık ve kamera ön ayarları hazır: `Client.PhotoStudio`, `Shared.PhotoShots`. Çekim sırası 8 ürün, oyun ikonu ve 3 kapak, toplam 12.
- **Çekim, modeller gelince yapılacak.** Şu an yer tutucu modellerle çalışıyor.
- **Çekim adımları:**
  1. Studio'da Lighting → Technology = **Future** yap. Betik bunu değiştiremiyor; değilse etiket "(Lighting: Future!)" diye uyarır.
  2. Play'e bas, **F9** ile çekimler arasında ilerle.
  3. Her çekimde önce **F10** ile arayüzü gizle, sonra ekran görüntüsünü al.
  4. Görüntüyü etikette yazan adla `assets/magaza/ham/` klasörüne kaydet (ör. `urun_GalaxyHat.png`).
  5. Kapak 3 için önce `ForceEvent = "WinterMix"` niteliğini ver.
- Studio penceresini çekim boyutuna yakın tut: ikonlar için kare, kapaklar için 16:9. Logo, yazı ve konturu planlayıcı ekleyecek.

### G18a – Etkinlik altyapısı
- `Shared.Events`, `Server.EventService` ve `Client.EventsClient` hazır. Kış Mix tarihleri: 19 Aralık 2026 – 7 Ocak 2027 (UTC).

### G18b – Kış görünümü
- Karlı zemin, kar kapakları, 3 kardan adam ve ışık zincirleri sunucuda; kar yağışı, kutup ışığı ve kış gökyüzü istemcide. Hepsi sadece etkinlik açıkken var.
- **Studio'da dene:** workspace'e `ForceEvent = "WinterMix"` niteliğini ekle. Kontrol et:
  - Kar, telefonda göz yormuyor mu?
  - Işık zincirleri tentelerin dış kenarında mı?
  - Ağaç kapakları ağaçların tepesine oturuyor mu? Studio ağaç modelleri gelince yeniden bak.

### G18c – Dev Yılbaşı Ağacı ve topluluk ağacı
- Ağaç (64 stud, 42 parça), aşamalar, kutlama, herkese hediye ve HUD kartı hazır. Kar tanesi katkısı G18e'de bağlanacak (`TreeService.contribute`).
- **Motor testi:** Kış içeriği her zaman kurularak test ediliyor. 0 hata. Ağacın önüne yol var, doğma noktasından billboard görünüyor.
- **Düzeltmeler:**
  - Işık zincirlerinin LightEmission değeri 1'den 0,5'e indi.
  - Yıldızda sadece merkez Neon; toplam Neon 20 sınırında.
- **harita-testci bulguları ve düzeltmeler:**
  - **KRİTİK:** Attachment'lar ebeveynsiz yerleştiği için ışık zincirleri ve ağaç ışıkları yanlış yerde çıkıyordu (adanın dışında, billboard'un arkasında). Düzeltildi. Motor testine "ışıklar yerinde" kontrolü eklendi.
  - Kar rengi bir ton koyulaştı (parlama).
  - Ağaçta ilk dal katı 8 stud'a çıktı, katlar birbirine değiyor, yıldız tepeye oturuyor. Süsler 2 stud'a büyüdü. Yıldız ışığının Range değeri 22.
  - Kardan adamlar dışa bakıyor ve gözleri var.
  - Dükkân ışık zinciri tentenin dış kenarına taşındı.
  - Kutup ışığı dalgalı. Kar telefonda biraz daha yoğun.
  - Havai fişekler, varsayılan kameradan görünsün diye ağacın üçte iki yüksekliğinde patlıyor.
- **Açık kalanlar:**
  - Yıldız, meydandan varsayılan kamerayla görünmüyor. Yıldız takılınca ağaca kısa bir kamera geçişi düşünülebilir.
  - Meydandan ağaca kar yolu yok.
  - Kar, binaların içine de yağıyor.

### G18d – Kar Dede ve günlük hediye
- Günlük hediye kalıcı bir altyapı. 7 gün sabit ödül var, şans yok; bir gün kaçırınca seri başa dönüyor, hiçbir şey kaybedilmiyor. 7. günün ödülü Sıcak Bere.
- Meydanda hediye kutusu duruyor. Kışta yerini Kar Dede alıyor (25 stud, el sallıyor, "Hediyeni al").
- Motor testinde hediye kutusuna ve Kar Dede'ye yol var. Kar Dede 16 parça. 0 hata.


### G18e – Kar yığınları ve kartopu
- Her bölgede 3 kar yığını var. Bir yığından kar tanesi (ağaca katkı) ve kartopu alınıyor; çantada en fazla 5 kartopu taşınabiliyor.
- Kartopu düğmesi atma düğmesinin yanında. Vurulan oyuncunun yüzü karlanıyor.
- Ayarlarda "Bana kartopu atılmasın" anahtarı var; açıkken top içinden geçiyor.
- Kış tarifleri bonus: SnowKitty, HotCocoa, IceShark ve FrostDragon. Kitabın "hepsini bul" hedefleri sadece kalıcı 40 tarifi sayıyor.

### G18f – Kış ödül yolu ve Frost seti
- Bedava ödül yolu: 10 kar tanesi Kar İzi, 25 kar tanesi Kar Beresi, 50 kar tanesi "Kış Büyücüsü" unvanı, 100 kar tanesi Kış Pelerini.
- Frost seti (Robux, kozmetik) sadece etkinlik sırasında satışta. Alan oyuncular etkinlikten sonra da giymeye devam ediyor.

### G18g – Arkadaşla oyna
- Arkadaşınla 5 dakika aynı sunucuda kalırsan +25 XP alırsın; bonus saatte bir veriliyor.
- "Davet et" düğmesi sadece politika izin veriyorsa görünüyor.

### G18i – Kar Dede'ye hediye
- Çantandaki ya da sonuç listendeki bir şeyi Kar Dede'ye verebilirsin; günde en fazla 15 hediye.
- Karşılığında kar tanesi, XP ve ağaca katkı geliyor. Verdiğin yaratık ağaca süs olarak asılıyor.
- Epic hediye billboard'a çıkıyor ve sunucudaki herkese bir kar tanesi veriyor.

### G18j – Kartopu yuvarlama, gizli Havuç/Kömür, Kardan Kanka, büyüyen Kar Dede
- Kartopunu yürüyerek yuvarladıkça büyüyor: küçük 1 puan, orta 2 puan, dev 4 puan. Dev topla oyuncu yavaşlıyor.
- Her bölgede bir gizli Havuç ve bir gizli Kömür var. İkisini birleştirince gizli tarif Kardan Kanka (Epic pet) çıkıyor.
- Kardan Kanka'ya kartopu verince büyüyor; 5 seviyesi var: atkı, eldiven, silindir şapka, süpürge ve dans.
- Kar Dede küçük başlıyor (~12 stud) ve herkesin kartoplarıyla 5 boyda büyüyor.
  - Her boyda o an sunucuda olan herkes sabit, önceden görünen bir hediye alıyor: coin; kar tanesi ve XP; malzeme paketi; son boyda bedava "Kar Dede'nin Atkısı".
  - Her boyun hediyesi oyuncu başına bir kez veriliyor.

### G18k – Geyikler, uçan kızak ve çıngırak
- Ağacın yanında 3 tıknaz geyik var: kafa sallıyor, kulak oynatıyor, oyuncuya bakıyor, dokununca zıplıyor.
- Uçan kızağın sabit bir döngüsü var:
  - 70 sn adanın üstünde tur.
  - 20 sn Kızak Durağı'nda (−30, 22,5) bekleme.
  - 4 kişiyle 40 sn'lik manzaralı tur (bütün bölgeler, kilitliler de).
- "İn" düğmesi her an çalışıyor. Tur bitince herkes durakta iniyor.
- Kar Dede 12–20 sn'de bir 3B çıngırak çalıyor; senin mix gösterin sırasında susuyor.
- **Motor testi:** 0 hata. Geyikler yerde, kızak 27 parça, durağa yol var, toplam parça 728/800.

### G18l – Gerçek kış sesleri
- `Winter` ses grubu: Efektler kaydırıcısına bağlı, yapıştırıcı (reverb ve EQ) ve alçak kesme filtresi var.
- Sesi olan anlar:
  - Kartopu düşmesi, kartopu çarpması ve dev topun yere düşmesi.
  - Yuvarlama döngüsü; perdesi topun boyuna, ses düzeyi yürüme hızına bağlı.
  - Karda adım.
  - Kızak çanları.
  - Kar Dede'nin büyümesi.
  - Hediye kutusunun açılması.
- Kar Dede'nin kendi sesleri (kahkaha, hapşırık, titreme) boş; senin kaydın gelene kadar sessiz kalıyor.

### G18h – İnceleme
- **kidemli-inceleyici** (1 KRİTİK, 6 ÖNEMLİ, 11 küçük bulgu):
  - **KRİTİK, düzeltildi:** Kar Dede'nin boy hediyeleri ve ağaç yıldızı hediyesi sunucu başınaydı. Sunucu atlayarak tekrar tekrar coin, XP ve bedava malzeme paketi alınabiliyordu. Artık her biri oyuncu başına UTC gününde bir kez veriliyor ve profilde tutuluyor (`Shared.EventGifts`, testli).
  - **ÖNEMLİ, düzeltildi:**
    - Bedava paketler stash'i en fazla 30'a doldurabiliyor; yüklemede kesin tavan 300.
    - Kar Dede şov efektleri üst üste binince model bozulmuyor.
    - Kar yığını ve gizli Havuç/Kömür'de ışınlanma kontrolü var.
    - Kızaktan inince karakterin ağ sahipliği oyuncuya dönüyor; Studio'da 2 oyuncuyla doğrula.
    - Başarısız oturmada koltuk boşalıyor.
    - Geri sayım dokümanı gerçeğe göre düzeltildi.
  - **Küçük, düzeltildi:**
    - Dev Kar Dede kartopunu almıyor.
    - Saat geri giderse günlük hediye ikinci kez alınamıyor.
    - Politika artık sadece açık izni kabul ediyor.
    - Yanlış yerdeki yorumlar düzeltildi.
  - **Küçük, bilinçli bırakıldı:**
    - Çanta doluyken bile kar tanesi ağaca katkı sayılıyor.
    - Frost makbuzu etkinlik bittikten sonra gelse de veriliyor (para kaybolmasın).
    - Studio'da etkinlik kapatılıp açılınca Kar Dede eski boyda kuruluyor.
    - Ölü kod silinmedi.
- **harita-testci** (rapor `docs/HARITA_RAPORU.md`, Tur 3):
  - **Düzeltildi:**
    - Kızak Durağı fenerden uzaklaştırıldı (−30, 22,5).
    - İniş Slime Lab duvarının, kalkış Oyuncak Pazarı kenarının üstünden geçiyor (testli).
    - Durak etiketi ve Kar Dede'nin konuşma balonu doğma noktasından Slime Lab tabelasını ve billboard'u kapatmıyor.
    - Oyuncak Pazarı'ndaki gizli Havuç doğma noktasından uzağa taşındı.
    - Kar Dede saf beyaz değil, kar renginde.
    - İnen biniciler yan yana konuyor.
    - Gizli nokta parıltısının LightEmission değeri 0,8'den 0,5'e indi.
  - **Senin kararın:** Kar Dede (21, −11) iki şeyi kapatıyor:
    - Billboard izleyicilerinin bulunduğu yerden Ocean kapısını.
    - Kazandan ağacın alt katlarını (dev boyda %51).
    - Seçenek **A:** Kar Dede'yi (34, −38) noktasına taşı, geyikleri yeniden yerleştir. Görüş tamamen açılır ama Kar Dede meydana ~29 stud uzak kalır.
    - Seçenek **B:** Olduğu gibi kalsın.
- **Motor testi:** 0 hata. 728 parça, Neon 20/20. Durağa yol var, geyikler yerde.
- **Testler:** 406 geçti, 0 hata. Analiz temiz.

### G16b ek – Akış ayarı (2026-12-05, G18m'den önce)
- **Eşikler süreye göre ayarlandı** (100 simüle yeni oyuncu, ilk oturum medyanı):

  | Bölge | Eski eşik | Yeni eşik | Medyan açılış | Hedef |
  |---|---|---|---|---|
  | Slime Lab | 2 keşif | 2 keşif ya da Seviye 2 | 1,3 dk | 1–2 dk |
  | Okyanus | 6 keşif (11,7 dk) | 4 keşif ya da Seviye 4 | 6,0 dk | 6–8 dk |
  | Volkan | 12 keşif (26,4 dk) | 9 keşif ya da Seviye 6 | 18,0 dk | 15–20 dk |

  Okyanus'ta 5 keşif 8,6 dk veriyordu (aralığın dışında); 4 seçildi.
- **İki yol:** Keşif veya Mixer Seviyesi, hangisi önce gelirse. Kayıt yüklenirken de seviyeye bakılıyor; eski oyuncular hiçbir şey kaybetmiyor.
- **Görünen kapı:** Cam kapı kanatları; tabelada "🔒 Okyanus: 2/4 🔍 · ya da Seviye 4", seviye satırı ve sunucudan gelen ipucu (tek malzeme). Tabela 3 satır için 7 stud'a büyütüldü (motor testi harf boyunu ölçüyor).
- **Misafir girişi:** Arkadaşın 30 stud yakınındaysan kapı açılır; gezersin ama toplayamazsın ve mix yapamazsın (sunucu). Testli (`tests/guestentry.spec.luau`).
- **Testler:** 415 geçti, 0 hata. Analiz temiz. Motor testi: 0 hata.
- **Studio'da kontrol:** 2 oyunculu testte (Test → Clients and Servers) arkadaşlık olmadığı için misafir girişi kendiliğinden çalışmaz; denemek için iki gerçek arkadaş hesabıyla yayın sürümünde dene.

## G19 – Altıncı tur özeti (2026-12-05) – DURDUM

**Studio kontrol listesi** (`rojo serve`, ardından workspace'e `ForceEvent = "WinterMix"` niteliği ya da `Config.ForceEvent = "WinterMix"`):
1. **Kar:** Karlı zemin, kardan adamlar, ışık zincirleri, kar yağışı ve kutup ışığı görünüyor mu? Telefon görünümünde (844×390) kar göz yoruyor mu?
2. **Ağaç:** Kar yığınından kar tanesi al ve ağaca katkının sayaca gittiğini gör. Aşamaları hızlı görmek için Command Bar'dan `TreeService.contribute` kullan. Her aşamada kutlama ve herkese hediye geliyor mu?
3. **Kar Dede:**
   - Günlük hediyeyi al.
   - Hediye şeridinden bir malzeme ver, sonra bir Epic ver (billboard'a çıkıyor mu, herkese kar tanesi geliyor mu?).
   - "⛄ Büyüt onu!" ile kartopu ver ve HUD kartında "Kar Dede: n/5" değerinin arttığını gör.
   - Büyüme anında kutuların yağdığını ve ses çaldığını kontrol et.
4. **Kartopu:**
   - 2 oyunculu testte (Test → Clients and Servers) atış ve vurulan oyuncunun karlı yüzü çalışıyor mu?
   - "Bana kartopu atılmasın" anahtarı çalışıyor mu?
   - Yürüyerek yuvarla: top büyüyor ve sesi kalınlaşıyor mu?
5. **Kış tarifleri:** SnowKitty, HotCocoa, IceShark ve FrostDragon. Gizli Havuç ve Kömür'ü bulup Kardan Kanka'yı yap, kartopuyla 5. seviyeye kadar büyüt.
6. **Ödül yolu:** Ağaç kartındaki yol paneli; 10/25/50/100 kar tanesi ödülleri ve "Kış Büyücüsü" unvanı.
7. **Geyikler ve kızak:**
   - Geyiğe dokununca zıplıyor mu?
   - Kızak durağa inince "Kızağa bin" çıkıyor mu?
   - Turda kamera rahat mı?
   - Havada "İn" deyince durağa iniyor musun?
   - Tur bitince herkes iniyor mu?
8. **Sesler:** Kar Dede çıngırağı uzaklaştıkça kısılıyor mu? Kızak çanları ve kış sesleri ton setiyle uyumlu mu? Gerekirse seviyeleri `docs/SES_SEVIYELERI.md`'ye yaz.

**Dashboard adımları (senin yapman gerekenler):**
- Sunucu boyutu: 14.
- Özel sunucu: aç (ücretsiz ya da düşük fiyat; çocuklar arkadaşlarıyla oynasın).
- Frost seti Developer Product'ları:
  - FrostHat 29
  - FrostTrail 39
  - FrostCape 49
  - FrostAura 69
  - FrostMix 79
  - FrostSet 179 R$
  - Metinler `docs/URUNLER.md`'de. ID'leri `Config` içindeki Frost* alanlarına yaz; şu an 0 ve ürünler "yakında" görünüyor.

**Açık kalanlar:**
- Kar Dede'nin yeri (yukarıda A/B kararı).
- Yeni oyuncunun ekranındaki gerçek parça sayısı (kilit çitleri, isimli süsler ve malzeme modelleriyle birlikte) 800'ü aşabilir; G18r modelleri bağlanınca ölç.
- Ağacın yıldızı meydandan varsayılan kamerayla görünmüyor.
- Meydandan ağaca kar yolu yok.
- Kar binaların içine de yağıyor.
- Neon bütçesi dolu (20/20).
- Kar Dede'nin sesleri senin kaydını bekliyor.
- `kis.step` adayları Studio'da dinlenip onaylanmalı.
- Kuyrukta bekleyen işler: G18m, G18n, G18o, G18q, G18r (senin eklediğin).
