# Mix Anything! – Tasarım (MVP)

## Özet
İki malzemeyi kazana at, sürpriz bir sonuç çıksın. Arayüz İngilizce (global kitle), Türkçe çeviri sonra.

## Çekirdek döngü (ilk 10 saniyede başlar)
1. Haritada ücretsiz malzeme noktaları var (birkaç saniyede bir yenilenir). Oyuncu malzeme toplar (envanter: 10 slot).
2. Kazana 2 malzeme koyar → 5 saniyelik pişme animasyonu → sonuç çıkar.
3. Yeni bir karışımsa: Keşif Defteri'ne eklenir + sunucuya duyuru: "⭐ <isim> discovered <sonuç> for the first time!"
4. Sonuç, oyuncunun peşinden gelen bir evcil hayvan ya da kuşanılabilir eşya olur; istenirse coin karşılığı satılır.
5. Coin ile dükkândan malzeme alınır → yeni karışımlar.

## MVP içeriği
- 10 temel malzeme: Cat, Rocket, Pizza, Volcano, Ghost, Skateboard, Ice, Lightning, Slime, Banana.
- 30 tarif = 29 farklı çift + 1 aynı malzeme çifti (Cat+Cat → Mega Cat). Anahtar sıralanmış malzeme çiftidir ("Cat+Rocket"). Toplam 55 olası çiftin geri kalanı komik bir "Gloop" sonucu verir.
- **Tarifler gizli, sadece sunucuda:**
  - `src/shared/Catalog.luau` (istemci de görür): malzeme ve sonuçların görünüm bilgileri (isim, ikon, renk, nadirlik, dükkân fiyatı, görsel) ve keşif ödülleri.
  - `src/server/RecipeBook.luau` (sadece `ServerScriptService`): hangi çiftin hangi sonucu verdiği, satış fiyatları ve tarif kuralları. Oyuncu verisi kuralları da (`src/server/PlayerData.luau`) sunucuda.
  - İstemci sadece şunları alır: oyuncunun kendi keşifleri (anahtar → sonuç), sahip olduğu sonuçların satış fiyatları ve toplam tarif sayısı. Keşfedilmeyenler "???" kalır.
  - Bilinçli küçük sızıntılar: sonuç isimleri ve görsellerin temel malzemesi (ör. "Banana Rocket") ipucu verir. İlk karışımdan önce rehber için yalnızca çantadaki ilk malzemenin tarif ortakları gönderilir (`guidePartners`).
  - `tests/secrecy.spec.luau`, istemcinin görebildiği kodda tarif tablosu olmadığını test eder.
- Sonuçlar Pet ya da Gear olur. Her sonucun bir nadirliği vardır (Common / Rare / Epic).
- Gloop, Keşif Defteri'ne sayılmaz ve keşif ödülü vermez.

## Ekonomi kuralları
- **Sonsuz coin döngüsü yok:** Bir sonucu satmak, iki malzemenin dükkân fiyatı toplamının yarısını (aşağı yuvarlanır, en az 1) verir. Malzeme alıp karıştırıp satmak her zaman zarar ettirir. Gloop 1 coin eder.
- **Asıl kazanç ilk keşif:** Bir tarifi ilk kez bulmak tek seferlik ödül verir: Common 50, Rare 100, Epic 200 coin. Ödül her zaman o tarifin malzeme maliyetinden yüksektir.
- Haritadaki ücretsiz malzemeler zamanla sınırlı (yenilenme süresi) olduğundan satıştan küçük bir gelir sağlar, ama bu döngü yavaştır.
- Bu kurallar `tests/economy.spec.luau` içinde test edilir; fiyat değişikliği testleri bozarsa fiyatı düzelt.
- Malzeme fiyatları dükkânda 5–20 coin arası.
- Keşif Defteri arayüzü: bulunanlar + "???" kutuları + tamamlanma yüzdesi.
- Görseller: Sonuçlar temel modele parça/renk/boyut/parçacık efekti eklenerek üretilsin. Önce basit Part'larla yer tutucu, sonra Creator Store modelleri.

## Dünya ve kazan
- **Malzeme noktaları:** Sayı oyuncu sayısına göre ölçeklenir: oyuncu başına 2, en az 10. Noktalar dört bölgeye sırayla dağıtılır ve her bölgede yalnızca o bölgenin malzemeleri doğar (bkz. Harita). Toplanan nokta 5 saniye sonra bölgesinden rastgele bir malzemeyle yenilenir.
- **Kazan:** Pişirme durumu oyuncu başınadır. Aynı kazanı birden fazla oyuncu aynı anda kullanabilir, ama her oyuncunun aynı anda tek bir pişirmesi olabilir. Pişme 5 saniye sürer. En az bir oyuncu pişirirken kazan daha hızlı kaynar (bkz. Oyun Hissi).
- **Dükkân:** Malzemeler coin ile alınır. Yeni oyuncu 20 coin ile başlar.
- **Etkileşim mesafesi:** İstemcide 12 stud. Sunucu gecikme payıyla 18 stud'a kadar kabul eder ve konumu her zaman kendi `HumanoidRootPart` kaydından okur.
- **Sonuçlar:** Pet ve Gear'lar 10 slotluk malzeme envanterinden ayrı bir koleksiyonda adet olarak tutulur. Bir tanesi kuşanılabilir: Pet omzun yanında süzülür, Gear önde tutulur (karakter başına tek Part).

## Harita ve görsel altyapı
Sanat yönü ve model listesi `docs/GORSEL.md` dosyasında.
- **Ada:** "Büyücü Çayırı" yüzen adası kodla kurulur (`src/server/MapBuilder.luau`). Yerleşim verisi saf `src/shared/MapLayout.luau` modülünde ve testli.
  - Yarıçapı 100 stud, altında kaya, kenarlardan iki şelale, çevrede bulut adacıkları, kenarda ağaçlar.
  - Ortada yükseltilmiş taş meydan, mor rünler, 4 meşale ve kazan.
  - Dört bölge (merkezden 62 stud): Lav (kuzey: Volcano, Lightning), Buz (doğu: Ice, Ghost), Pazar (güney: Pizza, Banana, Cat), Mucit Atölyesi (batı: Rocket, Skateboard, Slime).
  - Meydandan her bölgeye taş yol; her yolda iki fener, yolların arasında mantar lambalar.
  - Dükkân Pazar bölgesinde. Keşif panosu meydanın kuzeybatısında ve bu sunucudaki son 6 keşfi gösterir.
  - Doğma noktası güney yolunun başında; oyuncu kazana bakarak doğar.
  - Statik parça sayısı yaklaşık 110 (mobil için). Şablondaki Baseplate oyun başlarken kaldırılır.
- **Model kaydı (`src/shared/Models.luau`):**
  - Malzeme, sonuç ve harita objesi görselleri önce `ReplicatedStorage.Assets.Models[ID]` içinde aranır; yoksa basit Part görseline dönülür.
  - Modeller en büyük kenarı hedef boyuta gelecek şekilde ölçeklenir (`Fit`, testli) ve tabanı zemine oturtulur.
  - Kazan, dükkân ve pano modeli gelirse, eski Part görünmez hale gelir ama etkileşim ve mesafe kontrolü için yerinde kalır.
- **Işık (`default.project.json`):** Future, ClockTime 14, Atmosphere (mor-mavi pus), Bloom (0.6 / 1.5), ColorCorrection (Saturation 0.15, Contrast 0.05), SunRays (hafif), Sky. Lighting'i kod yönetir: Studio'da eklenen Lighting çocuklarını Rojo siler. Pastel gökyüzü dokusu için Sky'a sonradan bir skybox atanabilir.
- **Rojo:** `Workspace`, `ReplicatedStorage` ve `ReplicatedStorage.Assets(.Models)` için `$ignoreUnknownInstances: true`; Studio'da eklenen modeller silinmez.

## Arayüz (istemci)
- **Ölçekleme:** Tasarım 800x450 "tasarım pikseli" üzerine yapıldı. `UIScale` ekran boyutuna göre 0.7–1.6 arasında ölçekler. Butonlar en az 40 tasarım pikseli yüksekliğinde (dokunmatik).
- **Ekran yerleşimi:**
  - Üst ortada coin sayacı, altında ilk dakika rehberi.
  - Sağ üstte "Items" ve "Book %" butonları.
  - Alt ortada 2x5 malzeme çantası (emoji ikonu ve isim) ve pişirme ilerleme çubuğu. Mobilde joystick ve zıplama butonunun arasına sığacak şekilde.
- **Etkileşim:** ProximityPrompt kullanılır (dokunmatik, klavye ve gamepad): noktada "Pick up", dükkânda "Open". Dükkân paneli oyuncu uzaklaşınca kapanır. Kazanda prompt yok; onun yerine büyük karıştırma paneli açılır.
- **Karıştırma:** Kazana yaklaşınca panel açılır. Çantadan iki malzemeye dokunulur ve "MIX!"e basılır (bkz. Oyun Hissi).
- **Satış:** Satış iki dokunuşla onaylanır ("Tap to confirm"), yanlışlıkla satış olmasın. Dükkân fiyatları her zaman görünür.
- **Keşif Defteri:** 30 kutu. Bulunanlar adı ve malzemeleriyle görünür, bulunmayanlar "???" olarak kalır. Üstte tamamlanma yüzdesi var.
- **Bildirimler:**
  - Sonuç kartı (bkz. Oyun Hissi).
  - Sunucu duyurusu bandı (sıralı, 4 sn).
  - Kısa uyarılar ("Get closer!").

## Oyun Hissi
İlk testte iki sorun çıktı: oyuncu ne yapacağını anlamıyordu, sonuç da heyecan vermiyordu. Görsel efektler, sesler ve kamera istemci tarafındadır. Sonucu, ödülü ve keşfi yine sunucu belirler; istemci sunucunun gönderdiğini sadece sahneler.

- **Kazan:**
  - Harita merkezinde büyük kazan (gövde ve neon yeşil sıvı, sadece 2 Part). Üstünde her yerden görünen "🧪 CAULDRON" yazısı var.
  - İstemci yeşil bir PointLight, kabarcık ve buhar parçacıkları ekler. Biri pişirirken kaynama hızlanır (sunucudaki `Active` niteliği).
- **Karıştırma anı:** Sunucudaki pişirme süresi 5 sn olarak kalır. İstemci bu süreyi şöyle doldurur:
  1. **Panel:** Kazana 16 stud yaklaşınca `[ikon] + [ikon] = ❓` paneli ve büyük MIX! butonu açılır. Hiç seçim yoksa ilk karışımda ipucuna göre bir tarif çifti, sonrasında ilk iki slot önceden seçilir.
  2. **Uçuş:** Malzemeler kazana uçar.
  3. **Çalkalanma:** Kazan sallanır, sıvının rengi iki malzemenin rengi arasında gidip gelir.
  4. **Geri sayım:** Ekranda büyük harflerle 3-2-1.
  5. **Patlama:** Konfeti ve ışık parçacıkları.
  6. **Sonuç gösterimi:** Sonuç kazandan fırlar, büyür, döner ve sonra oyuncuya uçar.
  7. **Kamera:** 1,5 sn yakınlaşır (sadece FOV; kontrol oyuncudadır).
- **Sonuç kartı:**
  - Nadirlik bandı: COMMON gri, RARE mavi, EPIC mor.
  - Yeni keşifte altın renkli "⭐ NEW DISCOVERY! +X 🪙". Coin'ler karttan uçarak sayaca gider ve sayaç artarak dolar.
- **Sesler:** Her aşamanın bir sesi var. Tüm ses ID'leri `src/shared/Sounds.luau` içinde; şimdilik yerleşik `rbxasset://sounds/...` yer tutucuları kullanılıyor. Creator Store ID'leri gelince değiştirilecek. Boş ID sessiz geçer.
- **İlk 30 saniye:**
  - **Rehber:** Üstte `1/3 Grab 2 ingredients → 2/3 Go to the cauldron → 3/3 Mix!` yazar. İlk karışım başlayınca kaybolur.
  - **Parlayan iz (Beam):** 1. adımda en yakın malzemeye gider. Çantada tek malzeme varsa, sunucunun gönderdiği ipucuna (`guidePartners`) göre onunla tarif oluşturan en yakın malzemeyi tercih eder. 2. adımda kazana gider.
  - **Beginner's luck:** Oyuncunun ilk karışımı tarif değilse (Gloop olacaksa), sunucu onu ilk malzemeyi içeren gerçek bir tarife çevirir. Keşif Defteri o tarifin gerçek malzemelerini kaydeder; ekranda "🍀 Beginner's luck!" yazar. Bu sadece bir kez olur.
- **Netlik:**
  - Malzeme noktalarının üstünde büyük emoji ikonları var (🐱🚀🍕🌋👻🛹🧊⚡🟢🍌, `IngredientInfo.icon`); uzaktan görünür.
  - İsim etiketi sadece 22 stud içinde ve ikonun üstünde görünür. Noktalar en az 5 stud aralıklıdır; isimler yalnızca yakında göründüğü için etiketler üst üste binmez.

## Veri (ProfileStore)
- **Alanlar:** coins, inventory (malzeme listesi), collection (sonuç → adet), equipped, discovered (tarif anahtarı → true), stats (totalMixes, discoveries, gloops, coinsEarned), pendingBrew.
- **Pişirme kaybolmaz:** Pişirme başlarken malzemeler düşülür ve `pendingBrew` kaydedilir; ikisi aynı adımda olur. Oyuncu pişirme sırasında çıkarsa ya da sunucu kapanırsa, sonuç son kayıttan hemen önce (`OnLastSave`) anında verilir ve kaydedilir. Sunucu çökerse yarım pişirme bir sonraki girişte tamamlanır.
- **Yükleme:** Yüklenen veri `PlayerData.sanitize` ile onarılır (geçersiz malzeme, negatif coin vb. düzeltilir).
- **Studio:** Varsayılan olarak sahte (mock) DataStore kullanılır. Gerçek DataStore için `ServerScriptService`'e `UseRealDataStore = true` niteliği eklenir ve "Enable Studio Access to API Services" açılır.

## Güvenlik (sunucu)
- **Hız sınırı:** Her RemoteEvent'in oyuncu başına bir sınırı var (token bucket, değerler `Config.RateLimits` içinde). Sınırı aşan istekler atılır, uyarı en fazla 10 saniyede bir loglanır.
- **Doğrulama:** Tüm girdiler tür ve aralık kontrolünden geçer. Oyun kuralları saf `PlayerData` modülündedir ve Lune ile test edilir.

## Para kazanma (MVP'de sadece iki ürün)
- Game Pass: "Fast Cauldron" (2x hızlı pişme).
- Developer Product: "Ingredient Pack" (içeriği sabit ve önceden belli, şansa dayalı değil).
- Ücretsiz oyuncu her tarifi keşfedebilir; para sadece hızlandırır.

## Ölçüm (AnalyticsService)
- **Onboarding hunisi** (sadece hiç karışım yapmamış yeni oyuncular):
  - Adımlar: Joined → FirstIngredient → ReachedCauldron → FirstMix → FirstDiscovery → SecondMix.
  - Her adım için girişten itibaren geçen saniye ayrıca `OnboardingStepSeconds` özel olayı olarak loglanır.
  - Adımlar sırayla loglanır. Sonraki bir adım önce gelirse atlananlar aynı anda tamamlanır (saf `Funnel` modülü, testli).
  - "ReachedCauldron" adımı, sunucunun saniyede bir yaptığı mesafe kontrolüyle (16 stud) tespit edilir.
- **Özel olaylar:**
  - `Mix`: nadirlik ya da "Gloop", sonuç, Recipe/Gloop.
  - `Discovery`: değer = ödül.
  - `Sell`: değer = coin.
  - `ShopBuy`: değer = fiyat.
  - `SessionSeconds`: oyuncu çıkarken loglanır.
- **Studio:** Çağrılar atlanır. `ServerScriptService`'e `AnalyticsDebug = true` niteliği eklenirse Output'a yazılır. Canlı oyunda her çağrı pcall içindedir.
- Ertesi gün geri dönüş oranı Roblox'un hazır panolarından (Retention) okunur; ek kod gerekmez.
- Satın alma olayları para kazanma ürünleriyle birlikte eklenecek (G7 planı).

## MVP'de olmayacaklar
Takas, iki kişilik tarifler, reklamlar, şansa dayalı ürünler, tüm sunuculara duyuru.
