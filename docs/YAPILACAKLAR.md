# Yapılacaklar kuyruğu (otomatik çalışma)

Bu listeyi sırayla uygula. Adımlar arasında onay bekleme. Her görevden sonra: format, test, commit, push ve docs/ILERLEME.md'ye kısa Türkçe özet + Studio'da elle kontrol edilecekler. Bir görev engellenirse (erişim, araç sorunu vb.) notunu ILERLEME.md'ye yaz ve sıradakine geç. "DUR" yazan yerde dur ve kullanıcıya genel özet ver.

## G1 – Oyun Hissi (devam eden iş)
Onaylanan "Oyun Hissi" planını bitir.

## G2 – İnceleme düzeltmeleri
- Kullanılmayan `src/shared/Hello.luau` dosyasını sil.
- Basit ışınlanma/hız kontrolü: Sunucu, oyuncunun etkileşimli eylemleri (toplama, satın alma, pişirme) arasındaki konum ve zamanı kaydetsin. İki eylem arasında makul hızın (ör. 3x WalkSpeed + pay) çok üstünde yer değiştirme varsa eylemi reddetsin ve uyarı loglasın. Mantık saf bir modülde ve Lune testli olsun.

## G3 – Tarifleri sunucuya taşı
- Malzeme ve sonuçların görünüm bilgileri (isim, ikon, renk, nadirlik, fiyat) paylaşılan modülde kalsın.
- Hangi çiftin hangi sonucu verdiği (tarif tablosu) sadece sunucuda olsun (`ServerScriptService`).
- İstemci Keşif Defteri'nde sadece oyuncunun keşfettiği tarifleri sunucudan alsın; keşfedilmeyenler "???" kalsın.
- Toplam tarif sayısı (yüzde için) istemciye sayı olarak gönderilebilir.
- Testleri buna göre güncelle.

## G4 – Görsel altyapı (docs/GORSEL.md'ye göre)
- Işık ve atmosfer: Lighting (Future), Atmosphere, Bloom, ColorCorrection, SunRays, pastel Sky; değerler GORSEL.md'de.
- Rojo: `default.project.json`'da Workspace ve `ReplicatedStorage.Assets` için `$ignoreUnknownInstances: true`; Studio'da eklenen modeller silinmesin.
- Model kaydı: Sonuç, malzeme ve harita objesi görselleri önce `ReplicatedStorage.Assets.Models[ID]` içinde aransın; yoksa mevcut basit Part görseline dönülsün.
- Harita yerleşimi (MapBuilder): GORSEL.md'deki "Büyücü Çayırı" düzenini kodla kur: yuvarlak ada, yükseltilmiş kazan meydanı ve rünler, dört bölge (Lav, Buz, Pazar, Mucit Atölyesi), yollar, fenerler, dükkân, keşif panosu (son keşifleri gösteren SurfaceGui), doğma noktası. Malzeme noktaları kendi bölgelerinde doğsun. Şimdilik basit ama renkli Part'lar ve materyaller; ileride Assets.Models'taki modeller aynı noktalara otomatik yerleşsin. Mobil için parça sayısını düşük tut.

## G5 – Ölçüm (AnalyticsService)
- Huni olayları: oyuna giriş → ilk malzeme → kazana ulaşma → ilk karışım → ilk keşif → 2. karışım. Her adımın girişten itibaren saniyesi.
- Özel olaylar: karışım (sonuç, nadirlik, Gloop mu), keşif, satış, dükkân alımı, oturum süresi.
- Studio'da AnalyticsService çağrıları hata vermeden atlanabilsin.

## G6 – Lint
- Selene CPU sorunu yüzünden kapalı. `luau-lsp analyze` (Roblox tip tanımlarıyla) ile tip/lint kontrolü kurmayı dene. Çalışırsa CLAUDE.md'deki adımı buna göre güncelle; çalışmazsa notunu yaz ve geç.

## G7 – Para kazanma planı → DUR
- "Fast Cauldron" Game Pass ve "Ingredient Pack" Developer Product için uygulama planını yaz (ProcessReceipt idempotent, PurchaseGranted sadece kayıttan sonra, MarketplaceService, Studio'da test yöntemi, satın alma arayüzü kuralları).
- Kodu yazma; planı ILERLEME.md'ye ekle. DUR ve kullanıcıya G1–G7'nin genel özetini ver.

---
# İkinci tur (kullanıcı geri bildirimi, 5 Aralık)
Kullanıcı haritayı oynadı: konsept ve oyuncuların iç içe olması hoşuna gitti; harita biraz küçük, bazı yerler çok parlıyor. Aşağıdakileri sırayla, onay beklemeden uygula; her görevden sonra test, commit, push ve ILERLEME.md güncellemesi.

## G8 – Parlaklık düzeltmesi
- Bloom: Intensity 0.3, Threshold 2, Size 18. Gerekirse Lighting.ExposureCompensation hafif negatif.
- Neon materyali sadece küçük vurgularda (rün çizgileri, küçük kristaller) kalsın; büyük yüzeylerde SmoothPlastic/Glass/Ice gibi materyaller kullan.
- PointLight Brightness ≤ 2, Range makul; kazan ışığı da dahil.
- Büyük beyaz/sarı yüzeylerin rengini biraz koyulaştır (parlama yapmasın).

## G9 – Harita testi altyapısı
- `.claude/agents/harita-testci.md` alt ajanı repoda hazır; onu kullanacağız.
- Harita yerleşim verisini (bölge merkezleri, nokta konumları, yol genişlikleri, ada yarıçapı, doğma/kazan/dükkân konumları) saf bir modülde topla ki Lune ile test edilebilsin.
- `tests/map.spec.luau`: noktalar arası ≥15 stud, her şey ada sınırında, doğma–kazan mesafesi 25–45 stud, kazandan bölgelere 40–90 stud, objeler üst üste değil.

## G10 – Haritayı büyüt ama oyuncuları dağıtma
- Ada yarıçapını ~%30 büyüt; kazan meydanı kompakt kalsın (oyuncular merkezde buluşmaya devam etsin).
- Bölgeleri biraz dışa al, aralarına küçük dekor (ağaç, fener, kaya) koy; ada kenarına şelale ve uzakta süzülen küçük ada/bulutlarla büyüklük hissi ver (yürüme mesafesini aşırı artırmadan).
- Ada kenarlarına alçak çit/korkuluk.
- Sonra harita-testci alt ajanını çalıştır; SORUN çıkan maddeleri düzelt, tekrar çalıştır (en fazla 2 tur).

## G10b – Dev Keşif Billboard'u (G11'den önce yap)
Kullanıcı isteği: Keşif duyurusu sadece ekranda değil, haritanın sabit bir yerinde dev bir billboard'da da görünsün.
- **Yer:** Kazan meydanının kenarında, doğma noktasına bakan, uzaktan okunabilen dev bir ekran (stadyum/Times Square ekranı gibi). Mevcut "Keşif Panosu/kitap heykeli" fikrinin yerini alabilir ya da onunla birleşebilir; harita her yerinden görünsün.
- **Üst bölüm (son keşif, büyük):** Oyuncunun avatar fotoğrafı (Players:GetUserThumbnailAsync, HeadShot), adı (DisplayName), sonucun ikonu/adı ve nadirlik rengi. Yeni keşif gelince ekran parlayıp kısa bir animasyonla değişsin (konfeti çerçevesi, ses).
- **Alt bölüm:** Bu sunucudaki son 5 keşif listesi ve "En çok keşif" ilk 3 oyuncu (bu oturum).
- **Teknik:** Billboard bir Part üzerinde SurfaceGui; veriyi sunucu belirler ve istemcilere iletir (isimler Roblox'un görünen adları, ayrıca filtre gerekmez; serbest metin gösterilmez). Mobilde okunabilir yazı boyutu, parlaklık G8 kurallarına uygun (Neon yok).
- **Sonraki adım için not (şimdi yapma):** "World First" (tüm sunucularda ilk bulan) için MessagingService + DataStore planı ILERLEME.md'ye yazılsın.
- harita-testci kontrol listesine "billboard doğma noktasından ve kazandan okunabiliyor mu" maddesi eklensin.

## G10c – Malzemeler top olmasın, gerçekten benzesin (G11'den önce yap)
Kullanıcı isteği: Malzeme noktalarındaki yuvarlak toplar kalksın; her malzeme gerçekten neye benziyorsa öyle görünsün.
- **Asıl çözüm (kullanıcı yapacak):** Studio Assistant'ın `/generate_mesh` komutuyla üretilen modeller `ReplicatedStorage.Assets.Models[ID]` içine konacak. Kod bunları malzeme noktalarında, kazan gösterisinde, sonuçta ve kuşanılan eşyada otomatik kullanmalı. Bunun her yerde çalıştığını kontrol et.
- **Boyut normalizasyonu:** AI modelleri farklı boyutlarda gelir. Model yerleştirilirken bounding box'ına göre hedef boyuta ölçeklensin (malzeme ~2.5 stud, pet ~2 stud, gear ~1.5 stud), pivot ortalansın, Anchored/CanCollide doğru ayarlansın.
- **Ara çözüm (model gelene kadar):** Top yerine her malzeme için birkaç Part'tan tanınabilir bir şekil kur: Pizza = üçgen dilim (WedgePart) + kenar + pepperoni diskleri; Banana = kavisli silindir zinciri; Rocket = silindir gövde + koni uç + kanatlar; Cat = gövde + baş + kulaklar; Volcano = koni + turuncu tepe; Ghost = damla gövde + gözler; Skateboard = tahta + 4 tekerlek; Ice = kristal küp; Lightning = zikzak parçalar; Slime = yassı blob + gözler. Her biri en fazla ~8 parça.
- **Canlılık:** Malzemeler yerinde hafifçe dönsün ve yukarı-aşağı süzülsün (istemci tarafında Tween); altında küçük renkli gölge/halka olsun.
- harita-testci ile kontrol et.

## G10d – Dükkân gerçek bir market gibi olsun (G11'den önce yap)
Kullanıcı isteği: Dükkân çok düz görünüyor; gerçek bir market gibi olsun, kapı önünde malzeme modelleri sergilensin.
- **Bina:** Küçük, sevimli bir büyücü marketi: taş/ahşap duvarlar, sivri ya da kubbeli renkli çatı, çizgili tente, büyük vitrin pencereleri, açık kapı, kapının üstünde uzaktan okunan tabela "🧪 Ingredient Market". Pazar Köşesi'nde, kapısı kazan meydanına baksın.
- **Kapı önü sergi:** Kapının iki yanında ahşap tezgâh/raflar; her malzemenin modeli (Models registry; yoksa G10c'deki şekiller) kendi yerinde dursun, üstünde küçük fiyat etiketi (BillboardGui, ikon + coin fiyatı). Sergideki bir malzemeye yaklaşınca ProximityPrompt "Buy" çıksın ve dükkân paneli o malzeme seçili açılsın (satın alma yine sunucuda doğrulanır).
- **Atmosfer:** Kasalar, fıçılar, çiçek saksıları, iki fener, kapının yanında sallanan küçük bir tabela; içeride raflar ve sıcak ışık (Brightness ≤ 2, G8 kuralları).
- **Satıcı:** Tezgâhın arkasında büyücü şapkalı basit bir NPC (R15 rig, hafif el sallama animasyonu), üstünde "Shopkeeper" yazısı. Ana etkileşim noktası tezgâh olsun.
- **Performans:** Toplam ~150 parçayı geçme; tekrar eden objeler aynı modelin kopyası.
- harita-testci ile kontrol et (okunabilirlik, parça sayısı, sergi ile yol çakışması).

## G10e – Sonuç gerçek ve merak uyandırıcı olsun, patlama göz almasın (G11'den önce yap)
Kullanıcı isteği: Karışımdan çıkan şey daha belirgin ve gerçek görünsün; sonuçlar merak uyandırsın. Patlama efekti beğenildi ama parlaklık "patlıyor".
- **Gerçek görünüm:** Sonuçlar da Models registry'den gelsin (`ReplicatedStorage.Assets.Models[sonuçID]`, AI ile üretilecek; istemler GORSEL.md'de). Model yokken top/tek parça yerine, iki malzemenin G10c şekillerini birleştiren tanınabilir bir ara görsel kullan (ör. Astro Cat = kedi şekli + şeffaf kask; Lava Pizza = pizza dilimi + turuncu akıntı; Rocket Board = kaykay + arkada roket).
- **Merak anı (siluet → açılış):** Patlamadan sonra sonuç önce 0.6 sn simsiyah siluet + büyük "?" olarak görünsün, sonra renkli haline "açılsın" (ölçek zıplaması + isim harf harf yazılsın). Nadirlik rengi siluetin kenarında hafif bir halo olarak ipucu versin.
- **Sahne:** Sonuç kazanın üstünde, ışıklı küçük bir kaide üzerinde, yavaşça dönerek ~3 sn büyük gösterilsin; sonra oyuncunun yanına (pet) / eline (gear) uçsun.
- **Keşif Defteri merakı:** Keşfedilmemiş sonuçlar "???" kutusu yerine sonucun siyah silueti olarak görünsün (adı gizli). Oyuncu neyi aradığını görsün ama ne olduğunu bilmesin.
- **Parlaklık düzeltmesi (patlama):** Patlama parçacıklarında LightEmission ≤ 0.5, Brightness ≤ 2, parçacık sayısı ve süresi azaltılsın; beyaz yerine renkli konfeti ağırlıklı. Ekran flaşı varsa (ColorCorrection/Bloom anlık artışı) çok kısa ve yumuşak olsun (Brightness artışı ≤ 0.1, 0.2 sn). G8 değerleri patlama sırasında da aşılmasın.
- harita-testci kontrol listesine "patlama/açılış sırasında aşırı parlama" maddesi eklensin; sonucu raporda belirt.

## G10f – Mix Bilgisayarı + sinematik sonuç kamerası (G11'den önce yap)
Kullanıcı isteği: Karıştırma oyun içindeki bir bilgisayardan yapılsın; oyuncu E'ye basıp karıştırsın, sonuç farklı bir açıdan sunulsun ve aynı kadrajda billboard da görünsün.
- **Mix Bilgisayarı:** Kazanın önünde, ona kablolarla/borularla bağlı sevimli bir "büyücü-bilim" konsolu (ekranlı masa, yanıp sönen düğmeler, küçük anten). Üstünde "MIX" yazısı. ProximityPrompt: "Mix" (klavyede E, mobilde dokunma düğmesi). Kazan sahnenin yıldızı olarak kalır; bilgisayar onu "çalıştırır".
- **Akış:** E → bilgisayar ekranında/arayüzde büyük panel: [ikon] + [ikon] = ❓ ve MIX! butonu (mevcut kazan paneli buraya taşınır). Mix'e basınca: bilgisayar ekranı yanıp söner, borulardan kazana ışık/renk akar, kazan gösterisi (G1/G10e) başlar.
- **Sinematik kamera:** Sonuç açılırken kamera ~2.5–3 sn boyunca önceden tanımlı bir açıya geçsin (Camera.CameraType = Scriptable, Tween ile yumuşak geçiş): kadrajda ön planda kazandan fırlayan sonuç (siluet → açılış), arka planda dev Keşif Billboard'u (G10b) birlikte görünsün. Yeni keşifte billboard'da oyuncunun avatarı/adı tam bu sırada belirsin. Sonra kamera oyuncuya geri dönsün.
  - Dokunarak/tıklayarak atlanabilsin; ilk 3 karışımdan sonra kısa versiyon (1.5 sn) oynasın.
  - Kamera sadece o oyuncunun istemcisinde değişir; diğer oyuncular etkilenmez. Aynı anda birden fazla keşif olursa billboard sırayla göstersin.
- **Yerleşim kuralı:** Bilgisayar, kazan ve billboard'u kamera açısı tek kadraja alacak şekilde konumlandır; arada görüşü kapatan obje olmasın. Kamera konumu/hedefi yerleşim modülünde (G9) saf veri olsun ve testlensin (kazan ve billboard kamera görüş konisinin içinde).
- harita-testci: "sinematik kadrajda sonuç ve billboard birlikte görünüyor mu, görüş açık mı" maddesini kontrol etsin.

## G10g – Yeni trend malzeme seti (kullanıcı onayladı, G11'den önce yap)
Kullanıcı kararı: Malzemeler çocuklar arasında hit olan şeyler olsun. Eski 10 malzeme ve 30 tarif tamamen bu setle değişir. TASARIM.md ve GORSEL.md'yi (mesh prompt listesi dahil) buna göre güncelle.

**10 malzeme (ID → bölge):**
- Slime Lab (eski Mucit Atölyesi, batı): `Slime`, `Squishy`, `Glitter`
- Oyuncak Pazarı (güney, dükkân burada): `Plushie`, `BubbleTea`, `Kitten`
- Okyanus & Gökkuşağı (eski Buz, doğu): `Shark`, `Rainbow`
- Volkan (kuzey): `DinoEgg`, `Rocket`
Bölge görsellerini sadece gerektiği kadar yeniden temala (isim tabelası, birkaç dekor); harita düzenini bozma. Malzeme fiyatları eski setteki fiyat kademeleriyle aynı dağılımda olsun; ekonomi kuralları (keşif ödülü > malzeme maliyeti, satış = maliyetin yarısı) korunur ve testlerle doğrulanır.

**30 tarif (sıra önemsiz; geri kalan 15 çift → Gloop):**
| Çift | Sonuç ID | Tür | Nadirlik |
|---|---|---|---|
| Slime + Glitter | GalaxySlime | Pet | Rare |
| Plushie + DinoEgg | PlushDino | Pet | Common |
| Shark + Rocket | JetShark | Pet | Epic |
| BubbleTea + Squishy | BobaSquishy | Pet | Common |
| Rainbow + Kitten | RainbowKitty | Pet | Rare |
| Kitten + Slime | GooKitty | Pet | Common |
| Kitten + Plushie | PlushKitty | Pet | Common |
| Kitten + Shark | SharkCat | Pet | Rare |
| Kitten + Rocket | AstroKitty | Pet | Rare |
| Kitten + DinoEgg | DinoKitty | Pet | Common |
| Kitten + BubbleTea | BobaCat | Pet | Common |
| DinoEgg + Rocket | RocketRex | Pet | Epic |
| DinoEgg + Rainbow | RainbowRaptor | Pet | Epic |
| DinoEgg + Shark | Megalodon | Pet | Epic |
| DinoEgg + Glitter | CrystalDragon | Pet | Epic |
| DinoEgg + Squishy | DinoSquishy | Pet | Common |
| Shark + Slime | SlimeShark | Pet | Rare |
| Shark + Plushie | PlushShark | Pet | Common |
| Shark + Rainbow | RainbowShark | Pet | Rare |
| Slime + Rainbow | RainbowSlime | Gear | Common |
| Slime + Squishy | SquishBall | Gear | Common |
| Slime + BubbleTea | SlimeBoba | Gear | Common |
| Glitter + Rainbow | Unicorn | Pet | Epic |
| Glitter + Plushie | SparkleBear | Pet | Rare |
| Glitter + Rocket | Firework | Gear | Rare |
| Glitter + BubbleTea | GlitterBoba | Gear | Common |
| Rainbow + Rocket | RainbowJet | Gear | Rare |
| Rainbow + BubbleTea | RainbowBoba | Gear | Common |
| Squishy + Plushie | MochiBun | Pet | Common |
| Rocket + Plushie | Teddynaut | Pet | Rare |
(14 Common, 10 Rare, 6 Epic.)

- Recipes, Models kayıtları, ara (çok parçalı) görseller, Keşif Kitabı siluetleri, dükkân vitrini, ses eşlemeleri ve analitik olay adları yeni ID'lere geçsin. Eski ID'ler hiçbir yerde kalmasın (grep ile doğrula).
- Veri: Oyun henüz yayınlanmadı. `sanitize` bilinmeyen malzeme/sonuç ID'lerini sessizce atsın ve bunun testi olsun; gerekirse store adını `PlayerData_v2` yap.
- Testler: 45 çiftin hepsi tanımlı (30 tarif + 15 Gloop), çift sırası fark etmez, nadirlik sayıları 14/10/6, her ID'nin Models kaydı ve ara görseli var.

## G10h – Dil desteği altyapısı (G11'den önce yap)
- Oyuncuya görünen tüm metinler `src/shared/Strings.luau` içinde anahtarlarla dursun (varsayılan `en`, ek olarak `tr`). Kod içinde sabit metin kalmasın; malzeme ve sonuç adları da buradan gelsin.
- İstemci dili `LocalizationService` ile seçilsin; desteklenmeyen dilde `en`'e düşsün. Saf seçim fonksiyonu (`Strings.get(locale, key, params)`) Lune ile testli olsun: her anahtar `en` ve `tr`'de var, eksik çeviri `en`'e düşer, `{name}` gibi parametreler doğru dolar.
- Roblox'un otomatik çevirisi diğer diller için açık kalabilsin diye metinleri tam cümle olarak tut, parça parça birleştirme yapma.
- Malzeme seti bölgeye/dile göre DEĞİŞMEZ: herkes aynı 10 malzeme ve 30 tarifi görür (keşif billboard'u ve arkadaşlarla paylaşım ortak kalsın). Bölgeye özel içerik ileride sınırlı süreli etkinlik olarak düşünülecek; şimdi kodlama.

## G10i – Her bölgenin kendi gökyüzü (G11'den önce yap)
Kullanıcı isteği: Dört bölgenin her biri gökyüzüyle birlikte ortak bir temaya sahip olsun. Bölge sayısı 4 kalır (oyuncular yakın kalsın).
- Gökyüzü/ışık ayarları istemcide yerel olarak değişir: oyuncu bir bölgeye girdikçe Atmosphere (Color, Decay, Density, Haze), ColorCorrection (TintColor, Saturation), Clouds (Cover, Color) ve gerekiyorsa ClockTime yumuşakça (≈1.5 sn Tween) o bölgenin ayarına geçer. Sert geçiş yok: bölge sınırına yakın yerlerde iki ayar mesafeye göre karışsın, sınırda titreme olmasın (histerezis).
- Temalar:
  - Meydan: nötr, açık gündüz (mevcut ayar).
  - Volkan (kuzey): turuncu-pembe gün batımı, hafif pus, havada yavaş süzülen kıvılcımlar.
  - Okyanus & Gökkuşağı (doğu): berrak parlak mavi, gökyüzünde uzaktan görünen dev gökkuşağı kemeri, beyaz kabarık bulutlar.
  - Slime Lab (batı): mor-yeşil alacakaranlık, yıldızlar, yavaş dalgalanan yeşil "slime aurora" şeritleri.
  - Oyuncak Pazarı (güney): pamuk şeker pembe-şeftali pastel gökyüzü, yuvarlak bulutlar.
- Bölge, gökyüzünde uzaktan tanınacak bir işaret de taşısın (gökkuşağı kemeri, volkan dumanı, aurora, sıcak hava balonu gibi), böylece meydandan bakan çocuk nereye gideceğini görsün.
- G8 parlaklık sınırları geçerli; hiçbir tema ekranı patlatmasın, yazılar ve billboard her temada okunsun. Gökyüzü dekorları toplam ≤60 parça; parçacıklar mobilde düşük oranlı.
- Konumdan bölge ve karışım ağırlığını hesaplayan fonksiyon ve tema değerleri `src/shared` altında saf veri olsun; Lune testi: her bölgenin merkezi kendi temasını verir, meydan nötr, sınırda ağırlıklar toplamı 1.
- Sinematik kamera (G10f) sırasında meydan teması kullanılır.
- harita-testci her temada okunabilirliği ve parlaklığı kontrol etsin.

## G10j – Ses tasarımı: oyunun en önemli işi (G11'den önce yap)
Kullanıcı kararı: Sesler bu oyunun en önemli parçası. Hedef: Gözü kapalı oynayan bir çocuk bile ne olduğunu sesten anlasın ve heyecanlansın.

**1. Ses haritası – `docs/SES.md`:** Oyundaki her an için tek bir tablo yaz. Sütunlar: anahtar, an, istenen his, süre, ses grubu, ses seviyesi, Creator Store'da aranacak İngilizce kelimeler, asset ID (kullanıcı dolduracak). Asgari içerik:
- **Malzeme imzaları (en önemlisi):** Her malzemenin kendi kısa sesi var. Toplarken ve kazana atarken çalar:
  - Kitten: miyav
  - Shark: ısırık "çomp"
  - Slime: vıcık "squish"
  - BubbleTea: pipet "slurp"
  - Rocket: "fşşşuu"
  - DinoEgg: yumurta çatlaması
  - Glitter: parıltı
  - Rainbow: tatlı arp
  - Plushie: oyuncak "squeak"
  - Squishy: sıkma
- **Mix anı (G10f ile senkron):**
  - Bilgisayar bipleri, ardından boru/fokurtu.
  - Sinematik süre boyunca yükselen gerilim (riser) ve siluet sırasında davul trampeti/tik-tak.
  - Açılış: iki malzemenin imza sesleri üst üste ve ardından nadirlik vuruşu.
  - Nadirlik vuruşları kademeli olsun ki çocuk sesten tanısın: Common kısa çan, Rare parıltılı arpej, Epic büyük fanfar + kalabalık "vaaay".
  - Gloop komik olsun, ceza gibi değil: "blorp" + boing.
- **Ödül ve ekonomi:** coin şıngırtısı (miktar büyükse daha dolu), satın alma "ka-ching", ilk keşif ödülü, billboard'a isim düşmesi.
- **Arayüz:** tık, panel açılma/kapanma, sürükle-bırak yuvaya oturma "pop", yanlış yuva yumuşak "boop" (asla sert hata sesi yok).
- **Bölge ambiyansı (G10i gökyüzüyle birlikte yumuşak geçiş):**
  - Volkan: derin uğultu, çıtırtı
  - Okyanus: dalga, martı
  - Slime Lab: fokurtu, laboratuvar uğultusu
  - Oyuncak Pazarı: müzik kutusu, hafif kalabalık
  - Meydan: kazan fokurtusu
- **Müzik:** Meydan için sakin, neşeli bir döngü. Sinematik açılış sırasında müzik kısılır (ducking), sonra geri gelir.
- **Pet sesleri:** Takipçi pet arada bir, çok kısık, kendi sesini çıkarır.

**2. Ses sistemi (kod):**
- `src/shared/SoundCatalog.luau` saf veri olsun: anahtar → asset ID listesi (varyasyonlar), grup, ses seviyesi, perde aralığı, 3D mi değil mi, bekleme süresi. ID boşsa ses sessizce atlanır (oyun bozulmaz) ve Studio'da bir kez uyarı yazılır.
- Gruplar: Music, SFX, UI, Ambience. Her grubun ses seviyesi ayarlar panelinden ayrı ayrı değiştirilebilir ve oyuncu verisinde saklanır. Ana grupta sert ses patlamalarına karşı compressor bulunur.
- Tekrar yorgunluğu olmasın: her çalışta perde ±%5 rastgele; mümkünse 2–3 varyasyon; aynı sesin üst üste spam'i bekleme süresiyle sınırlı.
- 3D: Başka oyuncuların mix sesleri uzaktan kısık duyulsun. Birinin Epic fanfarı haritanın her yerinden hafifçe duyulsun ki merak edip kazana koşsunlar.
- Mobilde Epic ve Rare açılışında kısa titreşim (HapticService, destekleniyorsa).
- Saf seçim mantığı (varyasyon seçimi, perde, bekleme süresi, ID boşsa atla) Lune ile testli olsun. Test ayrıca SES.md'deki her anahtarın katalogda bulunduğunu ve koddaki her `play("...")` çağrısının katalogda karşılığı olduğunu doğrulasın.
- Mevcut ses kodu (Sounds.luau vb.) bu sisteme taşınsın; dağınık `rbxassetid` kalmasın.

**3. Kaynak kuralı:** Sesler Roblox Creator Store'daki ücretsiz lisanslı kütüphaneden seçilecek. Ajan sesleri dinleyemediği için ID seçimini kullanıcı yapar; ajan sadece SES.md'deki arama kelimelerini olabildiğince isabetli yazar. Telifli müzik veya izni belirsiz ses kullanılmaz.

## G10k – Gizemli Yumurta avı: sonucu haritada bul ve kır (G11'den önce yap)
Kullanıcı isteği: Oyuncu mixlediği şeyin haritadaki yerini arayıp bulsun ve patlatarak/çatlatarak ortaya çıkarsın. Kapsam kararı: **Sadece ilk kez keşfedilen Rare ve Epic sonuçlar** ava dönüşür. Common, Gloop ve tekrar yapılan tarifler G10f'deki gibi anında açılır (her mix'te yürümek sıkar).
- **Akış:**
  1. Mix → G10f sinematiği başlar ama sonuç açılmaz. Kazandan siluetli, parlayan bir **Gizemli Yumurta** fırlar ve gökyüzünde renkli bir ışık iziyle (Rare mavi, Epic mor) bir bölgeye uçar. Billboard'da "??? keşfedildi… [oyuncu] arıyor!" yazar (merak + sosyal çekim).
  2. Yumurta, sonucun temasına uygun bölgeye düşer: içindeki malzemelerden birinin bölgesi, örneğin Megalodon → Okyanus, RocketRex → Volkan. Çocuk haritayı öğrenir. Yer, o bölgedeki önceden tanımlı saklanma noktalarından biridir.
  3. **İpuçları (kolay bulunsun):**
     - Düştüğü yerden gökyüzüne yükselen ince ışık sütunu.
     - Yaklaştıkça hızlanan "sıcak-soğuk" sesi (G10j) ve mobilde artan titreşim.
     - Ekranın kenarında yön oku.
     - 60 sn içinde bulunamazsa yumurta daha güçlü parlar ve yol üstünde iz belirir. Hiç kimse takılıp kalmaz.
  4. **Kırma:** Yumurtaya gelince "Kır!" (E / dokun). 3 vuruş; her vuruşta çatlak büyür, ses yükselir, yumurta sallanır. Son vuruşta patlama (G10e parlaklık sınırlarıyla), konfeti ve siluet → renkli açılış. Hemen ardından isim billboard'a düşer ve sonuç kartı "Hemen giy!" ile çıkar.
- **Diğer oyuncular:** Yumurtayı görür, üstünde "[isim]'in Epic yumurtası" yazar ama kıramaz ve alamaz (çalma yok). Merak edip bakmaya gelirler.
- **Sunucu otoritesi:** Yumurtanın yeri ve içeriği sunucuda belirlenir; istemciye sadece konum gider, içerik kırılınca gider. Kırma isteğinde mesafe ve sahiplik doğrulanır, rate limit uygulanır.
- **Veri güvenliği:** Bekleyen yumurta profilde saklanır (sonuç ID'si + bölge). Oyuncu çıkarsa ödül kaybolmaz: geri girince yumurta tekrar düşer, ya da 10 dk geçmişse anında açılır. Keşif ödülü yumurta kırılınca verilir. Aynı anda en fazla 1 bekleyen yumurta olabilir; mix paneli bunu açıkça söyler ("Önce yumurtanı kır!").
- **Saf ve testli:** Sonuç → bölge eşlemesi (30 tarifin her Rare/Epic'i için tanımlı), saklanma noktaları (adada, yürünebilir, objelerin içinde değil, spawn'dan erişilebilir, birbirine ≥10 stud), bekleyen yumurta durum geçişleri (oluştu → kırıldı / zaman aşımı → açıldı, iki kez ödül yok).
- harita-testci saklanma noktalarının görünür/erişilebilir olduğunu kontrol etsin.

## G10l – Motor içi otomatik harita testi (G11'den önce yap)
Amaç: Haritayı gerçek Roblox motorunda, sen hiçbir şeye dokunmadan test etmek. Open Cloud **Luau Execution** API'si ile (`POST /cloud/v2/universes/{universe_id}/places/{place_id}/luau-execution-session-tasks`, kapsam `universe.place.luau-execution-session:write`) bir **Test place**'inde test script'i çalıştırılır. Ayrıntıları resmi dokümandan doğrula (create.roblox.com/docs/cloud → Luau Execution).
- **Gizli bilgiler:** API anahtarı sadece `ROBLOX_API_KEY` ortam değişkeninden okunur; universe ve test place ID'leri `ROBLOX_UNIVERSE_ID`, `ROBLOX_TEST_PLACE_ID` ortam değişkenlerinden. Hiçbiri repoya, log'a veya commit mesajına yazılmaz. Değişkenler ortamda yoksa script önce `~/.config/oyun1/roblox.env` dosyasını (kullanıcı oluşturur, izni 600, içinde `export` satırları) okusun; dosya da yoksa "atlandı: anahtar yok" deyip 0 ile çıksın (hiçbir şey bozulmaz). Script anahtarı asla ekrana yazmasın.
- **Akış (`scripts/engine-test.sh`):**
  1. `rojo build` ile place dosyasını üret.
  2. Bunu **sadece Test place**'ine yayınla (asıl oyun place'ine asla). Yayınlama API'sinin gerektirdiği kapsamı dokümandan doğrula ve README'ye yaz.
  3. `tests/engine/` altındaki test script'ini Luau Execution görevi olarak gönder, durumunu yokla, logları/sonucu al.
  4. Sonucu `docs/MOTOR_TEST_RAPORU.md` dosyasına yaz. Başarısız test varsa çıkış kodu ≠ 0.
- **Testler (`tests/engine/`, motor içinde çalışır):**
  - **Yol bulma (PathfindingService):** Spawn'dan her malzeme noktasına, her yumurta saklanma noktasına (G10k), dükkâna, butik/aynaya ve Mix Bilgisayarı'na yol var mı? Yürüme hızıyla süre ≤15 sn mi?
  - **Görüş (raycast):** Spawn'dan kazan görünüyor mu? G10f sinematik kamera konumundan kazana ve billboard'a giden ışınlar engelsiz mi?
  - **Düşme/sıkışma:** Her malzeme noktası ve saklanma noktasının altında 10 stud içinde zemin var mı, noktanın kendisi bir objenin içinde mi?
  - **Denetim:** Toplam parça sayısı (<800), PointLight/SpotLight Brightness ≤2, Neon parça sayısı ve Bloom/Atmosphere değerleri G8 sınırlarında mı?
  - **Ada sınırı:** Oyuncunun erişebildiği her noktada çit/sınır var mı (kenara yürüyen bot düşüyor mu)?
- Her yeni harita görevinden sonra bu test de çalıştırılsın (CLAUDE.md "Her adımın sonunda" listesine, anahtar yoksa atlanır notuyla ekle).
- README'ye kullanıcı için kısa kurulum yaz: deneyimi gizli yayınlama, Test place ekleme, sadece bu deneyim için yetkili API anahtarı oluşturma ve VPS'te ortam değişkenlerini ayarlama (anahtar `~/.bashrc` yerine izinleri 600 olan ayrı bir dosyada).

## G10m – Kıdemli inceleme (G11'den hemen önce yap)
- `.claude/agents/kidemli-inceleyici.md` alt ajanını G8–G10l arasındaki tüm commit'ler için çalıştır.
- Döndürdüğü raporu `docs/INCELEME_RAPORU.md` dosyasına yaz.
- **KRİTİK** bulguların hepsini düzelt (her biri için test ekle). **ÖNEMLİ** olanları düzelt ya da neden ertelendiğini rapora yaz. **KÜÇÜK** olanları G11 özetine liste olarak koy.
- Düzeltmelerden sonra testleri, `scripts/analyze.sh`'ı ve (anahtar varsa) motor testini yeniden çalıştır.

## G11 → DUR
- ILERLEME.md'ye G8–G10 özeti ve harita raporunun kısa özetini yaz. DUR ve kullanıcıya özet ver.
- Not: Malzeme temalarının yenilenmesi (trend öğeler) ve para kazanma kararları kullanıcıdan gelecek; şimdilik dokunma.


---

# Üçüncü tur (kullanıcı onayladı, 2026-12-05) – sırayla, onay beklemeden yap; G13'te dur

## G12a – Pet gelmiyor (kullanıcı playtest'te bildirdi, önce bunu yap)
Kullanıcı: "pet hâlâ gelmiyor". Mix'ten sonra pet karakterin yanında görünmüyor/takip etmiyor.
- Kök nedeni bul; tahminle düzeltme yapma. İncelenecekler: `GameService.onEquip` → `EquipVisuals.apply` → `Models.attach` zinciri; Studio'dan gelen `Assets.Models` şablonlarında (AI mesh) PrimaryPart/Anchored/WeldConstraint durumu; `ScaleTo` sonrası ofset; karakter yeniden doğunca (`CharacterAdded`) yeniden takma; R6/R15 farkı; istemcinin yanlış remote'a ateşlemesi; sonuç kartındaki "Hemen giy" düğmesinin gerçekten Equip remote'unu çağırması; Rare/Epic ilk keşifte sonucun yumurta kırılana kadar gelmemesi (bu beklenen davranış, ama oyuncuya açıkça söylenmeli).
- **Otomatik giyme:** Oyuncu bir Pet kazandığında ve takipçi yuvası boşsa pet otomatik giyilsin (ilk petin her zaman hemen görünmesi için). Bunu PlayerData'da saf mantık + test olarak yaz.
- Pet omuzda sabit kaynak yerine karakteri yumuşakça takip etsin: istemci tarafında hafif süzülme/gecikmeli takip (AlignPosition/AlignOrientation ya da RenderStepped lerp), yere gömülmesin, duvardan geçerken titremesin. Diğer oyuncular da görsün (sunucuda tek model, ağ sahipliği oyuncuda).
- Motor testine ekle: bir test karakteri (Dummy) oluştur, `EquipVisuals.apply` çağır, modelin karakterin 6 stud içinde ve görünür (Transparency < 1, parça sayısı > 0) olduğunu doğrula.
- `docs/ILERLEME.md`'ye kök nedeni bir cümleyle yaz.

## G12 – Butik ve satışlar (kullanıcı onayladı)
Kurallar CLAUDE.md "Para kazanma kuralları" ve "Satın almalar" bölümleri. Önce TASARIM.md'ye "Butik ve satışlar" bölümü ekle.

**Yuvalar (karakter ekranı, sürükle-bırak):** 🎩 Şapka, 🦸 Sırt (pelerin), ✨ Aura, 💨 İz, 💥 Mix Efekti, 🐾 Takipçi (pet), 🤚 El (gear).
- Takipçi ve El yuvaları **sadece mix ile bulunan** sonuçlara açık; parayla alınamaz.
- Şapka, Sırt, Aura, İz ve Mix Efekti butikten gelir.
- Karakter ekranı: ortada döndürülebilir 3D karakter önizlemesi (ViewportFrame), etrafında yuvarlak yuvalar, altta envanter şeridi. Kart sürüklenince uyan yuvalar parlar, uymayanlar soluklaşır; yuvaya yaklaşınca mıknatıs hissi; bırakınca "pop" sesi ve parıltı; yanlış yuvada kart sallanıp geri döner. Mobilde ikinci yol: karta dokun → uyan yuvalar parlar → yuvaya dokun.
- Mix sonrası sonuç kartında uyan yuva yanında parlar: "Hemen giy!".
- Hangi eşyanın hangi yuvaya girdiği saf bir tabloda (`Slots.luau`) ve testli. Sunucu giydirirken sahipliği ve yuva uyumunu doğrular.

**Butik ürünleri – 3 set × 5 parça = 15 Robux ürünü:**
- Setler: **Galaksi**, **Gökkuşağı**, **Slime**. Her sette Şapka, Pelerin, Aura, İz, Mix Efekti.
- Fiyatlar (Robux, kalıcı sahiplik): Şapka 29, İz 39, Pelerin 49, Aura 69, Mix Efekti 79. **Tam set 179** (tek tek 265; indirim gerçek ve açıkça yazılı: "265 yerine 179").
- Setin 5 parçasını birden giyen oyuncuda parçalar uyumlu parlar (sadece görsel).
- **Coin ile alınanlar (ücretsiz oyuncu):** Her yuvadan düz renkli, efektsiz sade versiyonlar, 500–3000 coin. En az 8 ürün.
- **Başarı ödülleri (parayla alınamaz):** Kâşif Tacı (30 tarifin hepsi), Epic Aurası (6 Epic'in hepsi), Yumurta Avcısı İzi (10 yumurta kırma). Butikte kilitli görünür ve nasıl kazanılacağı yazar.
- Mix Efekti: kazandaki patlamanın renk/şeklini değiştirir. Herkes görür. G8 parlaklık sınırlarına uyar.
- Efektler mobilde hafif: uzaktaki (>60 stud) oyuncuların aura/iz parçacıkları azaltılır; ayarlara "Efektleri azalt" seçeneği.

**Diğer satışlar:**
- **Hızlı Kazan** (Game Pass, 99 R$): mix bekleme süresi kısalır (mevcut `getBrewDuration` mantığı).
- **Malzeme Paketi** (Developer Product, 25 R$, tekrar alınabilir): her malzemeden 1 adet (10 malzeme). Paneldeki açıklama tam olarak ne verildiğini yazar.

**Fiziksel butik (haritada):** Malzeme marketinin yanında "✨ Butik" binası. Kapı önünde 3 mankende 3 set (meydandan görünür). İçeride reyonlar: pelerin askıları, şapka rafları, aura kürsüleri; her ürün standında fiyat etiketi (coin ve Robux simgeleri ve renkleri farklı). **Deneme aynası:** ProximityPrompt "Dene" → karakter ekranı deneme modunda açılır; oyuncu ürünleri satın almadan üzerinde görür, 360° döndürür. ≤150 parça. harita-testci ve motor testi butiği de kontrol etsin.

**Satış ekranı:** Sekmeler yuvalara göre. Kartta fiyat, "Sahipsin" etiketi. "Dene" ve "Satın Al" ayrı ve yan yana değil (yanlış dokunma olmasın). Sahte indirim, sahte geri sayım, "son 2 tane", dönen günlük dükkân YOK. Satın alma düğmeleri sadece butik panelinde; oyun sırasında açılır pencere ile satış teklifi yok.

**Teknik:**
- Ürün tanımları tek yerde (`Products.luau`, saf veri): id, yuva, set, fiyat türü (coin/robux/başarı), Roblox ürün ID'si. Robux ürün ID'leri `Config` içinde boş başlar; boşken düğme "yakında" görünür ve satın alma denenmez.
- `ProcessReceipt` idempotent: işlenen `PurchaseId`'ler profilde saklanır (sınırlı liste), `PurchaseGranted` sadece profil kaydı başarılı olduktan sonra döner. Oyuncu sunucuda değilse `NotProcessedYet`.
- Game Pass sahipliği `UserOwnsGamePassAsync` (pcall + önbellek) ve `PromptGamePassPurchaseFinished` ile; kalıcı ürünler profilde de işaretlenir.
- Coin satın alma sadece sunucuda, bakiye kontrolüyle; testli.
- Analitik: butik açıldı, ürün denendi, satın alma başlatıldı/tamamlandı (Funnel'a ekle).
- Testler: fiyat tablosu (set fiyatı < parça toplamı, başarı ürünleri satın alınamaz, coin ürünleri doğru fiyatlı), yuva uyumu, sahiplik/giyme, idempotent makbuz durumu (aynı PurchaseId iki kez → bir kez ödül).
- **Kullanıcı için liste:** `docs/URUNLER.md` dosyasına Creator Dashboard'da oluşturulacak 15 Developer Product/Game Pass + Hızlı Kazan + Malzeme Paketi'ni isim, fiyat ve açıklamalarıyla tablo olarak yaz. Kullanıcı oluşturup ID'leri verince `Config`'e girilecek.

## G12b – Kıdemli inceleme (satın alma odaklı)
- `kidemli-inceleyici`'yi G12a–G12 commit'leri için çalıştır; özellikle satın alma, makbuz idempotentliği, coin harcama yarışları ve çocuk güvenliği kurallarına baksın. Raporu `docs/INCELEME_RAPORU.md`'ye yeni bölüm olarak ekle, KRİTİK'leri düzelt.

## G12c – Bildirimler görünmüyor (kullanıcı playtest'te bildirdi, G13'ten önce yap)
Kullanıcı: "Satın alınca bakiye bitince sadece ses var." Sebep: `Hud.noticeLabel` ZIndex'i varsayılan (1); dükkân paneli (ZIndex 4–5) ekranın ortasını kapladığı için uyarı panelin altında kalıyor. Ayrıca `ui.boop` sesi boş.
- Bildirim etiketi her panelin üstünde görünsün (ZIndex ≥ 20 ya da ayrı, DisplayOrder'ı yüksek bir ScreenGui) ve panel açıkken panelin hemen altında/üstünde okunur bir yerde dursun. Mobilde de görünür olsun.
- **Yetersiz coin mesajı yol göstersin:** `Yeterli coin yok: {price} lazım, sende {coins} var. Haritadan ücretsiz malzeme topla!` (EN/TR, Strings'e). Sunucu `NotEnoughCoins` ile birlikte fiyatı da göndersin ya da istemci kendi state'inden doldursun.
- Alınamayan malzemenin "Satın Al" düğmesi gri ve üstünde küçük bir kilit/“{fark} coin eksik” yazısı olsun; tıklanınca aynı mesaj çıksın (sunucuya boş istek gitmesin).
- Diğer bildirim kodları da (TooFar, AlreadyBrewing, EggPending vb.) panel açıkken görünür olmalı; hepsini Studio'da dene.
- `ui.boop` için yumuşak bir ses seç: `docs/SES.md`'deki arama kelimesiyle bulamazsan `ui.pop` sesini daha düşük perdeyle (0.8) kullan.

## G12d – Pet belirgin değil (kullanıcı playtest'te bildirdi, G13'ten önce yap)
Kullanıcı: "Pet hiç belirgin değil." Pet ekranda fark edilmiyor. Hedef: Çocuk petini her an, uzaktan bile görsün ve "benim petim" desin.
- **Boyut:** Pet hedef boyutu 2 stud'dan **3,2 stud**'a çıksın (Epic'ler `visual.scale` ile 4'e kadar). Karakterin yanında, omuz hizasının biraz altında, 3–3,5 stud yanda dursun; kameradan bakınca karakterin arkasında kalmasın (kameranın baktığı yöne göre değil, karakterin sağ-önünde).
- **Hareket:** Hafif yukarı-aşağı süzülme (0,4 stud, ~1,5 sn) ve yürürken kısa gecikmeli takip; dururken yavaşça oyuncuya dönsün.
- **Okunurluk:** İnce beyaz kontur (Highlight, OutlineTransparency 0,3, FillTransparency 1) sadece sahibinin ekranında ya da yakın mesafede; nadirlik renginde küçük bir zemin halkası (Rare mavi, Epic mor). Parlaklık G8 sınırlarında.
- **İsim etiketi:** Petin üstünde küçük, okunur ad (dil desteğiyle), 40 stud'dan uzakta gizlensin.
- **Yedek görünüm:** Mesh yüklenemediğinde çıkan "renkli top" yerine petin Shapes yer tutucusu (iki malzemenin birleşimi) kullanılsın; top en son çare olsun. Mesh yüklenmesini `ContentProvider:PreloadAsync` ile dene, başarısızsa yer tutucuya geç ve Studio'da bir kez uyar (hangi model ID'si yüklenemedi).
- `Assets.Models` içindeki mesh'lerin neden yüklenemediğini raporla: MeshId'ler hangi hesaba ait, yayınlanmış mı, place sahibinin erişimi var mı? (Kullanıcının hesabı ColdHolly0050.) Sonucu G13 özetine yaz; kullanıcının yapması gereken bir şey varsa adım adım yaz.
- Motor testine ekle: pet modelinin en büyük kenarı ≥ 3 stud ve karakterin 5 stud içinde.

## G12e – İlk yayında küçük vitrin (kullanıcı onayladı, G13'ten önce yap)
Karar: Kod kalsın, vitrin küçülsün. İlk yayında Robux ile satılan sadece 8 ürün görünür.
- `Products.luau`'daki her ürüne `active: boolean` alanı ekle. İlk yayında aktif olanlar:
  - **Galaksi seti:** Şapka, Pelerin, Aura, İz, Mix Efekti ve Tam Set (6 ürün).
  - **Hızlı Kazan** (Game Pass).
  - **Malzeme Paketi** (Developer Product).
- Gökkuşağı ve Slime setlerinin Robux ürünleri `active = false`. Butikte, mankenlerde ve karakter ekranında **hiç görünmezler** ("yakında" etiketi de yok). Coin ürünleri ve başarı ödülleri aktif kalır (ücretsiz oyuncu için).
- Haritadaki butikte 3 manken kalsın: biri Galaksi seti, ikisi coin ile alınan sade setler (ücretsiz oyuncunun da hedefi görünsün).
- Sunucu, aktif olmayan bir ürün için gelen satın alma ya da giyme isteğini reddetsin. Yalnız daha önce satın alınmış bir ürün sonradan pasif olursa sahibi onu giymeye devam edebilsin.
- `ProcessReceipt` pasif ürünün makbuzunu da işlesin (ödeme alındıysa ürün her zaman verilir).
- Testler: aktif ürün listesi tam olarak bu 8 Robux ürünü; pasif ürün satın alınamaz ama sahibi giyebilir; makbuz pasif üründe de ödül verir.
- `docs/URUNLER.md`: en üste "İlk yayında oluşturulacak 8 ürün" tablosunu koy (Dashboard'a girilecek ad, fiyat, açıklama, tür). Diğer ürünleri "Sonraki güncellemeler" başlığı altına taşı.
- TASARIM.md'ye kararı yaz: "Yeni setler oyuncu verisine göre güncelleme olarak açılır."

## G12f – Billboard dönen içerik (kullanıcı isteği, G13'ten önce yap)
Kullanıcı: "Billboard'da bir şeyler dönsün: mix, son mix yapan, slogan gibi." Billboard boş durmasın, sürekli canlı görünsün ve oyuncuyu kazana çeksin.
- **Dönen sayfalar** (her biri ~6 sn, yumuşak kayma/solma geçişi):
  1. **Son keşif:** Avatar + "X, Crystal Dragon'u İLK buldu!" (mevcut G10b görünümü).
  2. **Az önce:** Son 3 mix canlı akış: "Ayşe: Kitten + Rocket = Astro Kitty", Gloop'lar da komik bir dille ("Ali Gloop yaptı 🤢" yerine ikon). Sonuç ilk keşif değilse siluet değil gerçek ikonu.
  3. **Slogan:** Büyük, oyunun logosu tarzında: "MIX ANYTHING!" ve altında dönen kısa çağrılar: "30 gizli tarif seni bekliyor", "Kazana iki şey at!", "İlk bulan sen ol!" (EN/TR, Strings'e).
  4. **Liderler:** Bu sunucuda en çok keşif yapan ilk 3.
  5. **Sunucu sayacı:** "Bu sunucuda bugüne kadar {n} mix, {k}/30 tarif bulundu".
- **Öncelik:** Yeni bir ilk keşif ya da yumurta avı ("??? keşfedildi… arıyor!") olduğunda döngü kesilir, o sayfa hemen ve büyük gösterilir (G10f sinematiğiyle senkron), sonra döngü kaldığı yerden devam eder.
- Sayfa sırası ve süreleri saf veri (`BillboardPages` modülü) ve testli: boş veriyle (hiç mix yokken) sayfa atlanır, slogan her zaman var; öncelikli olay kuyruğu en fazla 5.
- Sunucu sadece olay verisi gönderir (kim, ne yaptı), metinleri istemci kendi dilinde kurar; oyuncu adları `DisplayName`. Ağ yükü: mix olayları en fazla saniyede 2 kez yayınlansın (fazlası birleşsin).
- Billboard okunurluğu: harita-testci doğma noktasından ve sinematik açıdan okunduğunu kontrol etsin; motor testi sayfaların çizildiğini (SurfaceGui içinde boş olmayan TextLabel) doğrulasın.

## G12g – Ürün ID'lerini bağla (G13'ten önce yap)
- Kullanıcı Open Cloud ile ilk yayının 8 ürününü oluşturuyor (`scripts/urunleri-olustur.py`). ID'ler `~/oyunlar/urun-idleri.json` dosyasına yazılıyor (repo dışında; anahtar değil, gizli değil).
- Dosya varsa: her ürünün ID'sini `Config`/`Products.luau`'da ilgili ürüne bağla (anahtarlar: FastCauldron=Game Pass, IngredientPack ve Galaxy* = Developer Product; Galaxy* adları sırasıyla Şapka/İz/Pelerin/Aura/Mix Efekti/Tam Set). Fiyatlar dosyadaki fiyatlarla aynı olmalı; farklıysa testi kırmızıya düşür. Dosya henüz yoksa bu adımı "kullanıcı bekleniyor" diye geç.
- Ürün görselleri `assets/urunler/*.png` içinde (512×512); oyun içi butik kartlarında da bunları kullanmak istersen Studio'ya yüklenmesi gerektiğini G13 özetine yaz, şimdilik kodla çizilen önizlemeler kalsın.

## G13 → DUR
- ILERLEME.md'ye özet yaz, kullanıcıya: pet sorununun kök nedeni, Studio'da elle test listesi ve URUNLER.md'deki oluşturulacak ürünler.


---

# Dördüncü tur – sırayla, onay beklemeden yap; G15'te dur

## G14 – Pet hareketini istemciye taşı (kullanıcı: "pet görünüşü hâlâ stabil değil")
**Teşhis:** Pet şu an sunucuda fizikle sürülüyor (`EquipVisuals.follow`: kaynaklı parçalar + AlignPosition/AlignOrientation + `SetNetworkOwner`). Bu yapı Roblox'ta titremeye açık: ağ sahipliği el değiştirince (doğma, yeniden doğma, ilk saniyeler) pet zıplar; AlignPosition hedefi aşıp salınır; diğer oyuncuların ekranında fizik replikasyonu yüzünden kekeler. Üstüne `PetFallback` istemcide ayrı parçalar kaynakladığı için iki görünüm üst üste binebiliyor.

**Çözüm, sektörün standart yöntemi: pet tamamen istemcide çizilir ve hareket ettirilir.**
- **Sunucu sadece veri tutar:** Giyilen pet `player:SetAttribute("PetId", resultId)` (boşsa ""). Sunucuda pet modeli, AlignPosition, ağ sahipliği, kaynak YOK. `EquipVisuals`'tan pet kısmı kalkar (El/Gear eşyası aynı kalabilir).
- **Her istemci, sunucudaki TÜM oyuncuların petlerini kendisi çizer** (`src/client/Pets.luau`): `PetId` niteliği ve karakter değişimini dinler; model `Models.make` ile kurulur, tüm parçalar `Anchored = true`, `CanCollide/CanQuery/CanTouch = false`, workspace'te istemciye ait bir klasörde durur. Fizik yok.
- **Hareket, tek bir `RenderStepped` döngüsünde ve kare hızından bağımsız:**
  - Hedef: karakterin sağ-önü (HumanoidRootPart'a göre mevcut PET_OFFSET).
  - Yumuşatma: üstel `alpha = 1 - math.exp(-k * dt)` (k ≈ 10 konum, ≈ 8 dönüş). Sabit lerp (dt'siz) kullanma; FPS'e göre farklı davranır.
  - Yükseklik: aşağı doğru raycast ile zemini bul, pet zeminin 1,5–2 stud üstünde süzülsün; raycast karakteri ve tüm petleri yok saysın. Merdiven/zıplamada yükseklik de yumuşatılsın; ani yer değiştirmede pet zemine gömülmesin.
  - Süzülme: `sin(t * 2.2) * 0.25` stud, pet başına faz farkı (aynı anda hepsi aynı ritimde zıplamasın).
  - Dönüş: sadece Y ekseninde; yürürken hareket yönüne, dururken sahibine dönsün. Yön, hız 0,5 stud/sn altındayken değişmesin (titreme önleme).
  - Işınlanma/yeniden doğma: hedefe uzaklık > 25 stud ise pet doğrudan hedefe yerleşsin (uzaktan uçarak gelmesin).
- **Diğer oyuncuların petleri:** Aynı kod; ekstra olarak sahibinden > 150 stud uzaktaki petler gizlensin, > 60 stud'da güncelleme her 3 karede bir yapılsın (mobil performans).
- **Yedek görünüm (NetFail):** `PetFallback` bu yeni modülün içine alınsın: mesh yüklenemezse aynı model yerine yer tutucu şekil kurulur; iki görünüm asla aynı anda olmaz. Ayrı kaynaklar kalkar.
- **Kontur, nadirlik halkası, isim etiketi:** Aynı kalır ama hepsi istemcideki modelin parçası (Highlight sadece sahibin ekranında, halka herkes için).
- **Saf ve testli (`src/shared/PetMotion.luau`):** `step(state, targetCFrame, groundY, dt, t) -> newState`. Lune testleri:
  - 30 FPS ve 144 FPS'te aynı sürede hedefe aynı mesafede yaklaşıyor (±%5).
  - Dururken açı titremiyor.
  - > 25 stud farkta ışınlanıyor.
  - Pet hiçbir zaman zeminin 1 stud altına inmiyor.
  - Salınım genliği ≤ 0,3 stud.
- **Motor testi:** Studio'da fizik/istemci olmadığı için `PetMotion` bir test karakteri CFrame dizisiyle (yürüme, dönüş, ışınlanma, zıplama) simüle edilsin; maksimum kare-arası sıçrama < 0,6 stud olsun.
- **Eski kodu temizle:** Sunucudaki pet fizik kodu, `PetTarget`/`PetAttachment` ekleri ve kullanılmayan `PetVisual` sabitleri kaldırılsın; testler güncellensin. Eski kayıtlardaki giyili pet aynen `PetId`'ye taşınsın.
- **Studio kontrol satırı:** İstemci, kendi petinin her 2 sn'de bir hedefe mesafesini ve son 2 sn'deki en büyük kare-arası sıçramayı `[PetMotion] dist=.. jump=..` diye yazsın (sadece Studio'da). Kullanıcı Studio'da bu satırla titremeyi sayıyla görebilsin.

## G14c – Ortam ve ekipman seslerini optimize et (kullanıcı isteği)
Kullanıcı: "Ortam sesleri ve alınan ekipman seslerinin optimize edilmesine ihtiyaç var." Hedef: Ses dengeli, yorucu değil, her an ne olduğunu anlatıyor; hiçbir ses diğerini bastırmıyor.

**1. Ölçüm (önce sayı, sonra ayar):**
- Studio'ya özel bir ses ölçüm aracı ekle (`scripts/` ya da sadece Studio'da çalışan bir istemci modülü): Katalogdaki her sesi sırayla çalar, `Sound.PlaybackLoudness` ortalamasını ve tepe değerini ölçer, `[SoundLevel] key avg peak önerilen_kazanç` diye yazar ve sonucu `docs/SES_SEVIYELERI.md`'ye kopyalanabilir tablo olarak basar.
- Kütüphane sesleri farklı yükseklikte kaydedilmiş; her anahtara ölçüme dayalı bir `gain` (normalleştirme çarpanı) ekle. Hedef seviyeler: UI en kısık, SFX orta, nadirlik vuruşları en belirgin, ortam en arkada.

**2. Ortam sesleri:**
- Aynı anda en fazla 1 bölge ortamı + kazan fokurtusu duyulsun. Bölgeler arası geçişte 1,5 sn çapraz geçiş (G10i gökyüzü geçişiyle aynı anda); 3D ortamların üst üste binmesi kalksın.
- Kısa (15 sn'den kısa) döngülerde ek yeri duyuluyorsa: rastgele başlangıç noktası, sonda yumuşak çıkış/girişle döngü, gerekirse iki kopyayı farklı fazda çal. Döngü ek yerinde tık sesi olmasın.
- Ortamın konuşma gibi ya da melodili olanları (müzik kutusu gibi) yüksek gelmesin; müzik niteliğindeki ortamlar ortam grubunun yarısı seviyesinde olsun.
- Mix/açılış sırasında ortam kısılsın (mevcut ducking), sonra yavaşça geri gelsin.

**3. Ekipman (butik ve mix ürünleri) sesleri:**
- Giy/çıkar: tek, kısa, yumuşak ses. Oyuna girerken, yeniden doğarken ya da kayıt yüklenirken kendiliğinden giyilen eşyalar SES ÇIKARMASIN (sadece oyuncunun kendi eylemi ses çıkarsın).
- Aura, iz, pelerin gibi kalıcı efektlerde sürekli döngü sesi OLMASIN. İz için en fazla koşmaya başlarken kısa, kısık bir "vınn" (en az 3 sn arayla). Aura sessiz.
- Mix Efekti: kazandaki patlama sesinin yerini alsın, üstüne eklenmesin (iki patlama sesi üst üste çalmasın).
- Başka oyuncuların ekipman sesleri sadece 20 stud içinde ve kendi seslerinden %50 kısık duyulsun.
- Satın alma: tek bir "ka-ching" ve ardından ürünün giyilme "pop"u; düğme tık sesiyle çakışmasın (satın alma onayında tık sesi çalmasın).

**4. Genel kurallar:**
- Aynı anda çalan ses sayısına üst sınır (ör. 12); sınır dolunca en düşük öncelikli ses kesilsin. Öncelik sırası: nadirlik vuruşu > mix > ekipman > malzeme > UI > ortam.
- Aynı anahtar için bekleme süresi (spam önleme) bütün seslerde tanımlı olsun.
- Saf mantık (gain hesabı, öncelik ve sınır, bekleme süresi, çapraz geçiş eğrisi) `SoundCatalog`/`SoundMixer` içinde ve Lune ile testli.
- `docs/SES.md`'yi yeni seviyeler ve kurallarla güncelle. Kulağa hâlâ kötü gelen sesleri değiştirme yetkisi kullanıcıda; `docs/SES.md`'de her anahtarın yanına "ölçülen seviye" sütunu ekle ki kullanıcı neyin neden kısıldığını görsün.

## G14d – Ses kimliği: ton ve uyum (kullanıcı: "ton ve uyum", "ses düzeyi dengeli değil")
Sorun: Sesler farklı kütüphanelerden, farklı tarzda ve farklı tonlarda; üst üste çalınca birbirine uymuyor ve seviyeleri dengesiz.
**Karar:** Oyunun bütün tonlu (melodili) sesleri tek bir aileden ve tek bir tondan gelir: **Do majör pentatonik (C D E G A)**. Bu seti planlayıcı üretti: `scripts/ses-seti/uret.py` → `assets/sesler/*.ogg` (22 ses: arayüz, coin, satın alma, mix bip/tik, Common/Rare/Epic, ödül, billboard, Gloop, yumurta ipucu ve 3 kırılma adımı, giy/çıkar). Kullanıcı bunları Open Cloud ile yüklüyor (`scripts/ses-seti/yukle.py`); ID'ler `~/oyunlar/ses-idleri.json` dosyasına yazılıyor.
- **Bağla:** Dosya varsa her anahtarın ID'sini `SoundCatalog`'a yaz (`rbxassetid://`), aynı anahtardaki eski kütüphane seslerini kaldır. `egg.crack` artık 3 adım: 1., 2. ve 3. vuruşta sırasıyla `egg.crack1/2/3` (yükselen notalar). `equip.on`/`equip.off` giy/çıkar için (G14c kuralları geçerli: otomatik giyilenler ses çıkarmaz). Dosya yoksa bu adımı "kullanıcı bekleniyor" diye geç.
- **Tonsuz sesler kalır ama yumuşatılır:** Malzeme imzaları (miyav, ısırık, vıcık…), kazan fokurtusu, patlama "puf"u ve ortamlar kütüphaneden kalır. Ama gerçekçi/sert olanlar (ör. "Rocket shot", "Crack Egg Crunchy", lav uğultusu) daha yumuşak, çizgi film tarzı karşılıklarıyla değiştirilsin ya da kısılsın; ortamlarda melodi (müzik kutusu gibi) olmasın, varsa kaldır ya da en kısık seviyeye çek (ton çatışması yapar).
- **Ortak "yapıştırıcı":** Bütün SFX ve UI sesleri aynı SoundGroup zincirinden geçsin: hafif bir ReverbSoundEffect (küçük oda, düşük karışım), sert tizleri kısan bir EqualizerSoundEffect ve mevcut compressor. Ortam grubuna reverb uygulanmasın.
- **Seviye dengesi:** G14c'deki ölçüm aracıyla bütün seslerin seviyesi ölçülsün; hedef sıralama (yüksekten kısığa): nadirlik vuruşları > ödül/coin > mix > malzeme > ekipman > UI > ortam. Ölçüme göre her anahtara `gain` yaz, `docs/SES_SEVIYELERI.md`'ye tabloyu koy.
- **Perde kuralı:** Rastgele perde (±%5) sadece TONSUZ seslere uygulansın; tonlu setteki seslere perde oynaması uygulanmasın (yoksa ton bozulur). Tekrar eden tonlu seslerde (coin, tık) çeşitlilik için aynı gamdan farklı nota versiyonu gerekirse planlayıcıdan iste.

## G14b – İnceleme
- `kidemli-inceleyici` G14 commit'lerine baksın: istemciye taşınan petin sunucu otoritesini bozmadığını (sahiplik/giyme yine sunucuda), bellek sızıntısı (oyuncu çıkınca model ve bağlantıların temizlenmesi) ve mobil performansı kontrol etsin. KRİTİK'leri düzelt.

## G15 → DUR
- ILERLEME.md'ye özet ve Studio'da kontrol listesi: kendi petin ve ikinci test oyuncusunun peti yürürken, koşarken, zıplarken, dönerken, yeniden doğarken, merdivende titriyor mu? `[PetMotion]` satırındaki `jump` değeri 0,6'nın altında mı?


---

# Beşinci tur – İlerleme sistemi (kullanıcı onayladı, 2026-12-05) – G15'ten sonra, sırayla, onay beklemeden; G17'de dur

Amaç: Oyuncu her an "sıradaki ne?" sorusunun cevabını görsün, ilk dakikalarda bunalmasın, geri gelmek için sebebi olsun. İlk yayından ÖNCE bitmeli (algoritma ilk günlerin geri dönüşüne bakıyor). Önce TASARIM.md'ye "İlerleme" bölümünü yaz.

## G16 – İlerleme
**1. Bölge kilitleri**
- Başlangıç: **Oyuncak Pazarı** açık (Kitten, Plushie, BubbleTea) ve meydan. Diğer bölgeler kilitli; kapı eşikleri keşif sayısına göre, önerilen sıra:
  1. Slime Lab (Slime, Squishy, Glitter): 2 keşif
  2. Okyanus & Gökkuşağı (Shark, Rainbow): 6 keşif
  3. Volkan (DinoEgg, Rocket): 12 keşif
- **Kural (testli):** Her eşik, o ana kadar açık malzemelerle bulunabilen tarif sayısıyla ulaşılabilir olmalı (eşik ≤ açık malzemelerle mümkün tarif sayısı). Eşikleri buna göre ayarla ve testle kanıtla. Yeni oyuncu simülasyonunda ilk kilit **3 dakikadan önce** açılabilmeli (pişme süresi, malzeme yenilenme süresi ve yürüme dahil kaba hesap; testte varsayımları yaz).
- Kapılar: Bölge yolunun girişinde sevimli, temaya uygun bir kapı (çit + tabela), üstünde "🔒 {n} keşif" ve ilerleme ("2/6"). Kapının ardındaki gökyüzü işareti ve bölge uzaktan görünür. Kilit kişiye özeldir: kapı istemcide çizilir; sunucu kilitli bölgedeki malzeme toplama, yumurta kırma ve dükkân alımını reddeder. Dükkânda sadece açık malzemeler satılır, kilitliler "🔒" ile görünür.
- Açılış anı: Kısa sinematik (kamera kapıya döner, kapı açılır, konfeti, tek tonlu ses setinden yükselen bir akor), billboard'da "X, Volkan'ı açtı!".
- Eski oyuncular: Mevcut kayıtlarda keşif sayısına göre bölgeler otomatik açılır (kimse bir şey kaybetmez).

**2. Mixer Seviyesi (1–30)**
- XP kaynakları: karıştırma (az), yeni keşif (çok), yumurta kırma (orta), sipariş/hedef tamamlama (orta). Değerler saf modülde (`Progression.luau`), eğri testli: seviye 5 ilk ~15 dakikada, seviye 10 ~1 saatte, 30 ise uzun vadeli.
- Ekranın üstünde ince, dolan bir XP çubuğu ve seviye; karakterin başında küçük seviye rozeti (BillboardGui, ad etiketinin yanında).
- Seviye ödülleri: coin, coin ile alınan kozmetiklerin kilidinin açılması, unvanlar ("Çırak Büyücü" → "Kazan Ustası" → "Efsane Karıştırıcı"). Seviye atlama anı: kısa parıltı ve tek tonlu setten ses.

**3. Hedef paneli**
- Ekranın kenarında her zaman 3 kısa hedef (ikon + kısa metin + ilerleme), ör. "Bir Rare bul", "2 yumurta kır", "Slime Lab'i aç", "3 kez karıştır". Biri bitince ödül (coin + XP) ve yenisi gelir.
- Hedefler oyuncunun durumuna göre seçilir (kilitli bölgeye yakınsa onu açmayı önerir; yeni oyuncuya ilk adımları). Saf mantık + test: hedefler her zaman yapılabilir olmalı (kilitli malzeme gerektiren hedef verilmez).
- Mobilde katlanabilir; ilk 10 dakika açık durur.

**4. Kazan geliştirmeleri (coin ile)**
- 3 kademe "Hızlı Karıştırma" (pişme süresini kısaltır; Hızlı Kazan Game Pass'i ile çarpımsal değil, ayrı sınırla: ikisi birlikte en fazla süreyi yarıya indirir) ve 2 kademe "Büyük Çanta" (slot sayısı). Fiyatlar ekonomi testlerine eklensin (sonsuz coin döngüsü yok kuralı korunur).

**5. Oyun sonu: Shiny**
- 30 tarifin hepsini bulan oyuncu için her sonucun nadir "Shiny" versiyonu (aynı tarif, %10 şans, parlak renk ve küçük parıltı). Keşif Defteri'nde ayrı "Shiny" sekmesi. Şans burada sadece ücretsiz oyun içi karıştırmada; Robux ile şans satılmaz.

**Genel**
- Veri: Profile `progress = {xp, level, unlockedZones, goals, upgrades, shinyFound}` eklensin; sanitize ve göç testli.
- Analitik: Funnel'a "ilk kilit açıldı", "seviye 5", "seviye 10" adımları eklensin (ilk yayında ölçeceğiz).
- harita-testci: kapıların görünürlüğü ve kilitli bölgeye kaçış yolu olmadığını kontrol etsin; motor testi kapı bariyerlerinin aşılamadığını doğrulasın.

## G16a – Müzik ve bölge ortam sesleri (kullanıcı: "mantıklı, uyumlu ve tutucu sesler olsun")
**1. Ana tema müziği (yeni):** Planlayıcı oyunun tonunda (Do pentatonik, C–Am–F–G), 112 BPM, 16 ölçülük orijinal bir ana tema besteledi; her bölge için aynı melodinin farklı enstrümanlı versiyonu var: `assets/sesler/music.Plaza|ToyMarket|SlimeLab|Volcano.ogg` (hepsi 34,3 sn, ek yeri olmadan döner, aynı ses seviyesinde). Kullanıcı yükleyince ID'ler `~/oyunlar/ses-idleri.json`'a `music.<Bölge>` anahtarıyla gelir.
- Music grubunda çal. Bölge değişince bir sonraki **ölçü başında** (ölçü = 4 vuruş = 2,14 sn) 1,5 sn çapraz geçişle diğer versiyona geç; iki versiyon aynı anda aynı konumda (TimePosition senkron) çalsın ki melodi kopmasın. Okyanus bölgesinin kendi versiyonu yok: Plaza versiyonu kullanılsın.
- Sinematik açılışta müzik kısılır (mevcut ducking), sonra geri gelir. Ayarlarda "Müzik" kaydırıcısı ayrı olsun (varsayılan %60).
**2. Ortam sesleri:** Planlayıcının sentezlediği ortam döngüleri kullanıcıya doğal gelmedi ve kaldırıldı. Ortamlar kütüphaneden **tanınabilir gerçek kayıtlar** olacak, müziğin altında kısık. Planlayıcı uygun ID'leri `docs/SES.md`'ye yazacak; geldiğinde bağla (Meydan: kuş + hafif rüzgâr + kazan fokurtusu; Volkan: yumuşak lav fokurtusu, korkutucu değil; Slime Lab: vıcık baloncuklar; Oyuncak Pazarı: uzaktan çocuk/çarşı uğultusu, çok kısık; Okyanus: mevcut). Ortam grubunun seviyesi müzikten belirgin şekilde düşük olsun.

## G16c – Arayüz seslerini stüdyo kayıtlarına geçir + Studio dinleme paneli (kullanıcı: "kulak tırmalıyor, yapay olduğu belli")
- `docs/SES.md` → "Stüdyo kayıtlarına geçiş" tablosu: 22 anahtarın hepsine 1. adayı bağla. Ton setinin ID'leri artık kullanılmayacak. `KIT_PEAK`/tonal kuralını bu sesler için kaldır ya da yeniden yaz; testleri güncelle.
- Tablodaki "Bölge" değerleri için `PlaybackRegion` kullan; sona 80 ms'lik yumuşak kısma ekle. Tıklama, pop ve kabuk seslerine ±%4 rastgele perde ver. Gerçek kayıtlarda reverb −20 dB olsun.
- Yeni anahtarlar: `unlock` (bölge kilidi açılınca) ve `level.up` (G16'da bu anlar için ses varsa onlara bağla).
- **Ses Dinleme paneli (sadece Studio'da; `RunService:IsStudio()`, yayında hiç yüklenmez):** Her anahtar bir satır; her aday için ▶ düğmesi ve "Seç" düğmesi. Altında "Seçimleri yazdır" düğmesi; çıktıya `anahtar = id` satırları basar. Kullanıcı bu satırları planlayıcıya yapıştıracak. Panel klavyede F8 ile açılsın.
- Kontrol listesi: coin yetmediğinde çıkan uyarı `ui.boop` olsun; sert ya da tiz bir ses olmasın.

**G16c ek (kullanıcı: "Mix PC'de item çıkınca gelen sesler yapay kalmış, cilalayalım"):** Tablodaki 22 anahtarın dışında, sonuç gösterisi zincirinde hâlâ stüdyo kaydı olmayan sesler var:
- `mix.riser`: kullanıcı yüklemesi bir "magic sparkle". Aday: 1841313956 Reverse Cave Tinkler Whoosh (APM), 1840525370 Harp Glissando C (APM).
- `crowd.wow`, `ingredient.Glitter`, `egg.fly`, `egg.land`, `jingle.discover`, `secret.hint`, `secret.found`, `equip.trail`, `ui.whoosh`: adaylar `docs/SES.md` → "Stüdyo kayıtları, 3. tur" tablosunda; bağla ve dinleme paneline ekle. Malzeme toplama sesleri ve müzik için adaylar sonra gelecek.

Gösteri zincirini tek bir "sahne" gibi kur. Her ses bir öncekinin bittiği yerde başlasın, üst üste binmesin:
1. Malzemeler kazana düşer: `mix.pipe` + `mix.bubble`.
2. Geri sayım: `mix.tick`. Son tik **yükselen** gerilimle `mix.riser`'a bağlansın; riser'ın sonu patlama anına denk gelsin. Riser'ı geri sayım süresine göre kırp (PlaybackRegion).
3. Patlama: `mix.explode`, kısık. Müzik ve ortam bu anda −10 dB'ye iner.
4. Nadirlik sting'i: `rarity.*`. Patlamadan 150 ms sonra başlar.
5. Ödül: `discovery.reward` ve coin. Sting bitince gelir.
6. Seyirci: `crowd.wow`, sadece Rare ve Epic'te.
7. Müzik 2 sn içinde yavaşça geri gelir.

Zincirin zamanlaması saf modülde olsun ve testle doğrulansın (hangi ses kaçıncı ms'de başlıyor, hiçbir an 3'ten fazla ses üst üste binmiyor). Dinleme paneline "Gösteriyi çal: Common / Rare / Epic" düğmeleri ekle; kullanıcı zinciri baştan sona dinleyebilsin.

## G16d – Kullanıcının Studio ekran görüntülerindeki hatalar (2026-12-05, G16b'den önce)
Kullanıcı oyunu Studio'da açtı, iki ekran görüntüsü gönderdi. Görülen hatalar:
**Tanıtım turu (sinematik):**
1. Tur yazısı ("A world where you can MIX ANYTHING...") ile bir bildirim ("Quick Cauldron is on: mixes brew twice as fast") **üst üste biniyor**, ikisi de okunmuyor. Kural: sinematik ve tur sırasında bütün bildirimler (Notices, toast, satın alma hatırlatıcıları) bekletilir ve tur bitince sırayla gösterilir. Test: tur açıkken `Notices.show` kuyruğa alır, ekrana basmaz.
2. Meydanın sağında, yolun kenarında havada ya da yerde duran mor-gri bir küp var. Ne olduğunu bul: sabitlenmemiş bir parça, yer tutucu ya da düşmüş malzeme olabilir. Kaldır ya da yerine koy. harita-testci'ye "sahipsiz/serbest parça" kontrolü ekle.
**Butik:**
3. Ürün kartlarında **ürünün görseli yok**, sadece düz bir renk bloğu var. Üstelik "Try on" düğmesi bu alanın çoğunu kaplıyor. Kartın üst yarısı ürünün kendisini göstermeli: ViewportFrame içinde kozmetiğin gerçek 3D önizlemesi, yavaşça dönen. "Dene" düğmesi kartın altında, satın al düğmesinin yanında küçük bir ikincil düğme olsun.
4. Kartlar ızgaraya sığmıyor: ikinci satır kesik görünüyor ve kartların alt kenarları kırpılıyor. Izgara ekran boyuna göre sütun sayısı ve kart boyu hesaplasın (UIGridLayout + UIAspectRatioConstraint); kaydırma alanının iç boşluğu kartları kesmesin.
5. Seviye rozeti ("1 Apprentice Wizard") panelin üst kenarına yapışık ve başlığın üstüne biniyor. Başlık çubuğunun içinde, sağa yaslı ve hizalı dursun.
6. Kapat düğmesi çok büyük, panelin köşesinden taşıyor ve sağdaki menüye yaklaşıyor. Kitteki ölçüye göre (56 px, panelin içine 14 px girintili) ayarla.
7. Coin fiyatlarında coin simgesi yok ("500"); her fiyat `boutique.coins` biçiminde, "500 🪙" olsun.
8. Sağ menünün en üstteki "Boutique" düğmesi Roblox'un sağ üst bildirimleriyle (arkadaş/katılma toast'ları) çakışıyor. Sağ menü dikeyde ortalansın ve üst 120 px'e girmesin.
**Mix Bilgisayarı (üçüncü ekran görüntüsü):**
9. Hedef çubuğu ("1/3 Grab 2 ingredients") ile "MIX COMPUTER" başlığı üst üste biniyor. Coin ve seviye çipleri de aynı orta üst alana sıkışmış. Kural: üst orta sadece coin + seviye (tek satır). Hedef kartı sol tarafta, Roblox menüsünün altında. Panel başlıkları panelin içinde kalsın. Açık panel varken hedef kartı küçülsün ya da gizlensin.
10. Elde malzeme yokken Mix Bilgisayarı'na yaklaşınca dev panel açılıyor ve tek yazdığı "Grab 2 ingredients first" (düğme gibi görünüyor ama basılamıyor). Panel hiç açılmasın; bilgisayarın üstünde küçük bir balon "Önce 2 malzeme topla" çıksın ve en yakın malzemeye yerde parlayan bir ok/iz göstersin.
11. Mix paneli alttaki 10 yuvalı çantanın üstüne biniyor, ikisi birbirine yapışık. Panel açıkken çantayla arasında en az 16 px boşluk olsun. Telefonda (844×390) panel ekranın %60'ından yüksek olmasın, kazanın kendisi görünmeye devam etsin.
12. Kazanın üstündeki "CAULDRON" yazısı geometrinin içine giriyor ("ULDRON" görünüyor). Yazıyı tabelaya taşı ya da kazanın önünde bir BillboardGui yap.
13. Coin çipindeki simge halka gibi görünüyor; kitteki coin ikonunu kullan (sarı, ortası yıldızlı).
- Bunların hepsi G17a'daki yeni tasarımda da kabul ölçütü. 1, 2, 3, 7, 9, 10 ve 12'yi şimdi düzelt; diğerleri G17a'da kitle birlikte yapılabilir, ama G17a bitince hiçbiri kalmamalı.
- Her düzeltmeden sonra aynı ekranların görüntüsünü al: telefon 844×390, tablet 1180×820, masaüstü 1920×1080 (Studio Device Emulator). Önce/sonra görüntüleri `docs/ekran/` altına koy.

## G16e – Gerçek boyutlu modeller (kullanıcı: "emoji kafasından çıkıp objeleri gerçek boyutlarında ve gerçeğe yakın modelleyelim")
- Modeller artık **stilize gerçekçi** stilde ve gerçek boyutlarda (`docs/GORSEL.md` → "Gerçekçi stil v2"). `Models.SIZE` (tür başına tek boy) yerine **ID başına boy tablosu** gelsin: saf modül `Shared/RealSize.luau`, değerler GORSEL.md tablosundaki "Boy" sütunu. Tabloda olmayan sonuçlar için kural: iki malzemesinin boylarının büyüğü × 1,2. Sınırlar:
  - **Malzemeler:** en az 1,2 stud; yerde süzülürken altında yumuşak bir parıltı halkası ve yakından ince bir dış çizgi (Highlight) olsun, küçük nesneler telefonda kaybolmasın. Toplama mesafesi boydan bağımsız aynı kalır.
  - **Petler:** gerçek boyuna yakın, ama `PetVisual` sınırları geçerli (Epic ≤ 4 stud). Kedicik 1,3 stud, dino petler 3 stud civarı, Megalodon sınırda 4 stud.
  - Kazana atılınca ve sonuç gösterisinde nesneler kendi gerçek boylarıyla görünür; gösteri kamerası boya göre uzaklaşsın (Megalodon kadrajdan taşmasın).
  - Testler: her ID için boy tablodaki değer, alt ve üst sınırlar.
- Yer tutucular (Shapes) da bu boyları kullansın; model gelene kadar oranlar doğru dursun.
- Kullanıcı modelleri ürettikçe harita-testci ile kontrol et: her modelin parça sayısı, üçgen sayısı ≤ 8000, pivotu tabanında ve ön yüzü −Z'ye bakıyor. Yanlış dönük olanı kodda ID başına bir döndürme tablosuyla düzelt.

## G16b – İnceleme
- kidemli-inceleyici G16 commit'lerine baksın: kilitlerin sunucuda zorlanması (istemci kapıyı silse bile kilitli bölgeden toplayamaz), veri göçü, XP/coin sömürüsü (aynı eylemi tekrar ederek sınırsız XP), mobil arayüz. KRİTİK'leri düzelt.

**Akış ayarı (kullanıcı onayladı: "mantıklı süre işi hoşuma gitti"):** Kilitler duvar değil, merak kapısı olsun.
- **Süreye göre eşik:** Simülasyonla (G16'daki XP simülasyonunun aynısı) ilk oturumda medyan oyuncunun Slime Lab'ı 1–2. dakikada, Okyanus'u 6–8. dakikada, Volkan'ı 15–20. dakikada açmasını sağla. Eşikleri buna göre değiştir ve sonuçları ILERLEME'ye yaz. Bu hedefler testli olsun: simülasyon medyanı bu aralıklarda.
- **İki yol:** Kilit "X keşif **veya** Mixer Seviyesi Y" ile açılsın, hangisi önce gelirse. Tarif bulamayan çocuk da her mix'ten XP alıp sonunda kapıyı açar.
- **Görünen kapı:** Kapı şeffaf olsun; içerideki ışık, müzik ve malzemeler görünsün. Kapının üstünde "Okyanus: 4/6 🔍 · ya da Seviye 6" yazsın, yanında en yakın keşfin ipucu olsun.
- **Misafir girişi:** Kilidi açık bir arkadaşının (Roblox arkadaşı ya da aynı sunucuda takip ettiği oyuncu) 30 stud yakınındaysan o bölgeye misafir olarak girebilirsin. Gezebilirsin ama orada mix yapamazsın; kazan "Kendi kilidini açınca mix yapabilirsin" der. Sunucu kontrolünde, testli.
- Kilitler Robux ile açılmaz (kural).

## G17 → DUR
- ILERLEME.md'ye özet ve Studio kontrol listesi: yeni bir hesapla ilk 10 dakikayı oyna (ilk kilit kaç dakikada açıldı, hedefler hep anlaşılır mıydı, seviye 3–4'e ulaşıldı mı).


---

# Altıncı tur – Kış Mix etkinliği ve büyüme özellikleri – G17'den sonra, sırayla, onay beklemeden; G19'da dur
Hedef: ~20 Aralık civarı yayında ve etkinlik açık. Önce TASARIM.md'ye "Etkinlikler" ve "Büyüme" bölümlerini yaz.

## G17a – Arayüzü tasarım kitine göre yenile (altıncı turun ilk işi)
- `docs/ARAYUZ.md` kurallarını ve `docs/arayuz/*.png` referans görüntülerini oku. Mevcut arayüzü (HUD, hedefler, menü, çanta, mix paneli, keşif kartı, bildirimler, dünya içi istemler) bu görüntülere birebir benzeyecek şekilde yeniden kur. Ortak parçaları tek bir modülde topla (`src/client/UiKit.luau`: kart, düğme + basılabilir gölge + basma animasyonu, hap gösterge, ilerleme çubuğu, ikon kutusu, panel açılış animasyonu); bütün ekranlar bunu kullansın.
- Tasarımı olan kış ekranlarını (KisHUD, KarDedeHediye, KardanKanka) G18 görevlerinde yine bu kite göre yap.
- Tasarımı olmayan ekranları (butik, karakter, defter, ayarlar, kilit, seviye atlama, günlük hediye) aynı dille güncelle.
- Telefon kontrolü: Studio'da 3 cihaz görünümünde (küçük telefon, büyük telefon, tablet) ekran görüntüsü alınamıyorsa en azından yerleşim mantığını saf fonksiyonla test et: güvenli bölgelerde etkileşimli öğe yok, hiçbir düğme 44 px'ten küçük değil (ölçeklenmiş hâlde).
- Bitince harita-testci yerine ayrıca bir "arayüz denetimi" yap: kontrast (metin/zemin ≥4.5:1, renkler ARAYUZ.md'den), dokunma hedefleri, güvenli bölgeler. Sonucu `docs/ARAYUZ_RAPORU.md`'ye yaz.

## G17b – Fotoğraf Stüdyosu: mağaza görselleri oyunun kendisinden (kullanıcı: "önce kendimiz en iyisini deneyelim")
Hedef: Roblox mağazası için oyun ikonu (512×512), 3 kapak görseli (1920×1080) ve 9 ürün ikonu (512×512), **oyunun gerçek modelleri ve gerçek ışığıyla**. Çizim ya da yapay zekâ görseli kullanılmayacak.
- **Sadece Studio'da çalışan bir sahne** (`RunService:IsStudio()`): oyun dünyasından ayrı, ada altında bir "foto stüdyosu". Future ışıklandırma, Atmosphere, Bloom, DepthOfField, ColorCorrection. Mor-pembe stüdyo arka planı, 3 nokta ışık (ana, dolgu, arka kontur ışığı), zemin yansıması.
- **Kamera ön ayarları:** F9 ile sıradaki çekime geç, F10 ile arayüzü gizle. Kullanıcı her ön ayarda Studio'nun ekran görüntüsü aracıyla çeker. Her çekim için ekranın köşesinde küçük bir etiket olsun ("ikon_galaksi_sapka 1/13"); çekimde görünmesin, F10 bunu da gizlesin.
- **Çekimler:**
  - Ürünler: her kozmetik, avatar üstünde ya da tek başına, 3/4 açıyla; arka planda ürünün renginde parıltı.
  - Oyun ikonu: kazandan fırlayan sonuç, şaşkın ve mutlu iki avatar.
  - Kapak 1: kazan mix anı, patlama ve renkler.
  - Kapak 2: Keşif Defteri ve "DÜNYA İLKİ" billboard'u.
  - Kapak 3: kış meydanı; dev ağaç, Kar Dede, geyikler.
- **Avatar pozları:** Stüdyo avatarı (R15) ve hazır animasyonlarla (zıplama, şaşırma, alkış) sabitlenmiş kare. Yüz ifadesi abartılı mutlu olsun.
- Planlayıcı çekimlere logo, yazı ve kontur ekleyip son hâline getirecek. Çekimler `assets/magaza/ham/` altına konur.
- Bu görev modeller üretildikten sonra en iyi sonucu verir. Modeller henüz yoksa sahneyi ve ön ayarları kur, çekimi "modeller gelince" diye ILERLEME'ye not et.

## G18a – Etkinlik altyapısı
- `src/shared/Events.luau` (saf, testli): etkinlik tanımı `{id, startUtc, endUtc, ...}`; sunucu saatine göre aktif mi? Kış Mix: 2026-12-19 00:00 UTC – 2027-01-07 00:00 UTC (Config'den değişebilir). Studio'da test için `Config.ForceEvent` niteliği.
- Etkinlik kapanınca etkinliğe özel her şey (kar, ağaç, kar tanesi, kartopu, ödül yolu) kendiliğinden kalkar; keşifler ve kazanılan ödüller kalır. Geri sayım GERÇEK bitiş tarihini gösterir.

## G18b – Kış görünümü
- **Kar yağışı:** İstemci tarafı ParticleEmitter, kameranın etrafında hafif kar; mobilde düşük oran, "Efektleri azalt" ile daha az. Parlaklık G8 sınırlarında.
- **Karlı ada:** Çim renkleri beyaz-mavi tona geçer, çatı ve ağaçlara kar kapakları (az parça), kazanın çevresine 3 küçük kardan adam, market/butik tentelerine ışık zinciri (Beam ile, Neon parça sayısı G8 sınırında kalsın).
- **Kış gökyüzü:** ZoneSky'a "Kış" teması: meydanda pembe-mor kış akşamı, hafif kutup ışığı şeritleri.

## G18c – Dev Yılbaşı Ağacı (meydanın yeni simgesi, kullanıcı isteği)
- Meydanda, her yerden görünen **çok büyük bir yılbaşı ağacı** (~60–70 stud). Kazanın, Mix Bilgisayarı'nın ve billboard'un görüşünü KAPATMAYACAK konumda (sinematik kadraj ve doğma noktası görüşü korunur; harita-testci ve motor testi doğrulasın). Katmanlı koniler, tepede dev yıldız. Parça bütçesi ≤ 60.
- **Topluluk ağacı (sosyal kanca):** Sunucudaki herkesin topladığı kar taneleri ağaca "süs" olarak işler. Aşamalar: çıplak → ışıklar → süsler → girlanda → tepede yıldız. Her aşama açıldığında kısa bir kutlama (ışıklar yanar, tek tonlu setten çıngırak akoru, billboard'da "Ağaç ışıklandı!"). %100 olunca havai fişek ve o sunucudaki herkese küçük bir hediye (coin + XP). Hedef sayı sunucudaki oyuncu sayısına göre ölçeklenir (saf, testli). Sunucu yeniden başlayınca sıfırlanır.
- Ağacın etrafında oyuncuların koleksiyon yaratıklarını bırakabileceği değil, sadece dekoratif hediye kutuları (sabit).

## G18d – Dev Kar Dede ve günlük hediye
- Ağacın yanında **dev, sevimli bir kardan adam: "Kar Dede"** (~25 stud; havuç burun, atkı, şapka, el sallama animasyonu). Yanına yaklaşınca ProximityPrompt "Hediyeni al".
- **Günlük hediye (günlük ödül sistemi, etkinlikten bağımsız kalıcı altyapı):** Art arda giriş günleri 1–7: içerikleri SABİT ve önceden görünür (ör. 1. gün 50 coin, 3. gün 1 Malzeme Paketi eşdeğeri, 7. gün kozmetik). Şans yok. Bir gün kaçırınca seri 1'e döner ama hiçbir şey kaybedilmez. Etkinlik dışındayken hediyeyi meydandaki normal bir hediye kutusu verir (Kar Dede sadece kışta).
- Hediye kutusu açılışı: kutu sallanır, kapak uçar, ödül ikonu yükselir (yumurta açılışı tarzında, kısa).

## G18e – Kar tanesi, kış tarifleri, kartopu
- **Kar Tanesi** (etkinlik malzemesi): Her bölgede kar yığınları; dokununca dağılır ve kar tanesi düşer (oyuncu başına bekleme süresi). Dükkânda satılmaz.
- **4 kış tarifi:** Kitten + Snowflake = SnowKitty (Common), BubbleTea + Snowflake = HotCocoa (Common), Shark + Snowflake = IceShark (Rare), DinoEgg + Snowflake = FrostDragon (Epic). Kilitli bölgelerin malzemeleriyle yapılanlar o bölge açılınca yapılabilir. Yer tutucu görseller Shapes ile; mesh prompt'larını GORSEL.md'ye ekle. Keşif sayıları (30 → 34) her yerde güncellensin, ilerleme eşiklerine etkisini test et.
- **Kartopu:** Kar yığınından kartopu al, at: çarpınca sadece "puf" ve karlı yüz efekti, hasar yok, oyuncuyu itmez. Ayarlardan "Bana kartopu atılmasın" seçeneği (kapalıysa sana çarpmaz). Hız sınırı (spam yok), sunucu doğrular.

## G18f – Kış ödül yolu ve Kış Seti
- Ücretsiz ödül çubuğu: 10 / 25 / 50 / 100 kar tanesi → kar izi efekti, Kar Şapkası, "Kış Büyücüsü" unvanı, Kış Pelerini. En iyi ödüller ücretsiz.
- Butikte satın alınabilir **Kış Seti** (sadece etkinlik süresince satışta, fiyat açık, şans yok): ürünleri `Products.luau`'ya `active` etkinliğe bağlı olarak ekle; Robux ürünlerini Dashboard'da planlayıcı oluşturacak (kullanıcıya liste ver, ID'ler `~/oyunlar/urun-idleri.json`'a eklenecek).

## G18g – Büyüme özellikleri (etkinlikten bağımsız)
- **Arkadaş daveti:** HUD'da "Davet et" düğmesi (`SocialService:PromptGameInvite`, desteklenmiyorsa gizli). Arkadaşla aynı sunucuda oynayınca ikisine de küçük XP bonusu (saatte bir sınırlı, testli).
- **Sunucu boyutu:** 14 oyuncu önerisi; değiştirme adımı Dashboard'da yapılır, kullanıcıya G19 özetinde adım olarak yaz.
- **Özel sunucu:** Fiyatı ve açılması Dashboard'da; G19 özetine adım olarak yaz.
- **Politika kontrolü:** `PolicyService:GetPolicyInfoForPlayerAsync` ile bölge/yaş kısıtlamalarını oku; kısıtlı oyuncuda ilgili satış düğmeleri ve sosyal bağlantılar gizlensin (pcall, varsayılan güvenli taraf: kısıtlı say).

## G18i – Kar Dede'ye hediye ver: şov (kullanıcı isteği)
Amaç: "Bir daha vereyim, arkadaşım da görsün" dedirten bir gösteri. Hediye karşılığı oyuncu da kazanır, kimse pişman olmaz.
- **Nasıl:** Kar Dede'ye yaklaşınca çanta açık hale gelir; bir kartı Kar Dede'nin üstüne sürükle (mobilde dokun-dokun). Verilebilenler: malzemeler ve elinde **birden fazla kopyası** olan yaratıklar. Tek kopya olan yaratık verilemez (kart soluk, "son kopyan" yazar), böylece kimse koleksiyonunu kaybetmez.
- **Şov, nadirliğe göre büyür:**
  - **Malzeme:** Kar Dede yakalar, koklar, mutlu "hmm" yapar; küçük kar parıltısı. Ağaca 1 süs puanı.
  - **Common yaratık:** Kar Dede kucaklar, yanaklarında pembe kızarıklık ve kalpler; yaratık zıplayıp ağaca uçar ve **oyuncunun adının yazdığı küçük bir süs** olarak dalda asılı kalır (o sunucu açık kaldıkça).
  - **Rare:** Kar Dede dans eder, şapkası havaya uçup döner; ağacın bütün ışıkları bir dalga halinde yanıp söner; süs daha büyük ve parlak.
  - **Epic:** Kar Dede yaratığı havaya atar, yaratık meydanın üstünde patlayıp **herkesin üstüne kar taneleri yağdırır**; sunucudaki herkes 1 kar tanesi kazanır (cömertlik herkese görünür). Billboard: "Ayşe, Kar Dede'ye Frost Dragon verdi!". Ağacın tepesine yakın dev, ismi yazılı bir süs.
  - **Gloop (komik):** Kar Dede hapşırır, meydana kar fırtınası olur, havucu düşer ve geri takar. Çocuklar bunu bile bile yapacak; ödülü küçük ama gülme garantili.
- **Kazanç:** Her hediye kar tanesi ve XP verir (nadirlik arttıkça daha çok); topluluk ağacının ilerlemesine eklenir. Günlük sınırlı (oyuncu başına ör. 15 hediye), sınır dolunca Kar Dede "Yarın yine gel!" der.
- **Ağaç süsleri:** Asılı süsler istemcide çizilir, en fazla 40 (fazlası en eskiyi değiştirir); yakından bakınca isim okunur. Sadece DisplayName gösterilir.
- **Kurallar:** Sunucu sahipliği ve kopya sayısını doğrular; hız sınırı; giyili eşya önce çıkarılmadan verilemez. Saf mantık (verilebilir mi, ödül tablosu, günlük sınır) testli. Bütün sesler tek tonlu setten (gerekirse planlayıcıdan "Kar Dede" seslerini iste: kıkırdama, hapşırık, dans ritmi).

## G18j – Gizli kış keşfi: Havuç + Kömür, kartopu yuvarlama ve büyüyen kardan adamlar (kullanıcı isteği)
- **Kartopu yuvarlama:** Kar yığınından kartopu alan oyuncu karlı zeminde yürüdükçe kartopu ayağının önünde büyür (görsel istemcide; sunucu boyutu yürünen mesafeye göre sınırlı hesaplar). 3 boy: küçük, orta, dev. Dev kartopu yavaşlatır (komik). İstersen fırlatabilirsin (G18e kartopu kuralları).
- **Gizli malzemeler: Havuç 🥕 ve Kömür:** Etkinlik malzemesi, dükkânda yok. Her bölgede 2–3 gizli noktada çıkar (kovuk, çatı, şelale arkası); yakındayken hafif parıltı ve yumurta avındaki sıcak-soğuk sesinin kısa versiyonu. Yenilenme süresi uzun.
- **Gizli tarif:** **Havuç + Kömür = Kardan Kanka** (Epic, takipçi pet). Keşif Defteri'nde normal tarifler gibi siluetle değil, kilitli bir "Gizli Kış Keşfi ❄️" kartı olarak durur; tek ipucu: "Kar Dede'nin yüzünde ne var?". Sunucuda ilk bulan billboard'da büyük gösterilir ("DÜNYA İLKİ" kalıbıyla aynı).
- **Kardan Kanka büyür:** Kartopu ver (sürükle-bırak ya da yanındayken "Kartopu ver"), küçükten deve 5 seviye. Her seviyede biraz büyür ve yeni aksesuar alır: atkı → eldiven → silindir şapka → süpürge → seviye 5'te arada bir dans eder. Kartopu boyutuna göre daha çok ilerler. Pet hareket kuralları G14 ile aynı (istemcide, titremesiz); en büyük boyu yine pet sınırları içinde kalsın (Epic ≤ 4 stud, seviye 5'te en fazla 5 stud). Seviye kalıcı, profilde saklanır.
- **Kar Dede de büyür (topluluk hedefi):** Meydandaki Kar Dede her sunucuda başlangıçta normal boyda (~12 stud) başlar; oyuncuların ona verdiği kartopları onu adım adım büyütür (~25 stud'a kadar, G18d'deki dev boy). Her büyüme adımında Kar Dede "üşüyerek" titrer, büyür, ve kar parçacıkları saçar. Kar taneleri ağacı süslemeye, kartopları Kar Dede'yi büyütmeye gider (iki ayrı ve net topluluk hedefi). Billboard sayfası: "Kar Dede: 3/5 boy".
- **Kar Dede herkese hediye dağıtır (kullanıcı isteği):** Kar Dede her yeni boya ulaştığında sunucudaki HERKESE hediye verir. Sırtındaki dev hediye çuvalını açar, meydana renkli kutular yağar, her oyuncunun önüne bir kutu düşer; kutuyu açınca ödül çıkar (yumurta/kutu açılışı tarzında). İçerikler boya göre SABİT ve önceden görünür (HUD'da "Sıradaki boyda: 50 coin + 5 kar tanesi" gibi), şans yok:
  - 2. boy: coin, 3. boy: kar tanesi + XP, 4. boy: Malzeme Paketi eşdeğeri malzemeler, 5. boy (dev): herkese ücretsiz özel kozmetik **"Kar Dede'nin Atkısı"** ve havai fişek.
  - O sırada sunucuda olan herkes alır (son 10 dakikada katkı yapmamış olsa bile; küçük çocuklar dışlanmasın). Katkı yapanlara ek olarak küçük bir "Yardımcı" rozeti/XP.
  - Kutular oyuncuya özel istemcide çizilir; ödül sunucuda verilir ve aynı boy için iki kez alınamaz (testli).
- **Kurallar:** Kartopu boyu sunucuda hesaplanır (istemci "dev kartopum var" diyemez); hız sınırı; Kardan Kanka seviyesi ve gizli malzeme sayıları saf modülde testli. Sesler tek tonlu setten (büyüme için yükselen notalar; planlayıcıdan iste).
- GORSEL.md'ye Havuç, Kömür, Kardan Kanka (5 seviye aksesuarlarıyla) mesh prompt'larını ekle.

## G18k – Çıngırak, geyikler ve uçan kızak (kullanıcı isteği: "her şey kardan adam ve geyikler")
- **Kar Dede çıngırağı (3D):** Kar Dede'nin üstünde mesafeye göre duyulan bir çıngırak sesi: yakında net, uzaklaştıkça kısılır ve kaybolur (rollOff 15–90 stud). Belirli aralıklarla (12–20 sn) kısa bir çıngırak + tek tonlu setten 3–4 notalık küçük bir motif. Sesleri planlayıcı üretecek (`kis.jingle`, `kis.motif`, ses-idleri.json'dan bağla). Oyuncu kazana mix yaparken çıngırak çalmasın (mix sesleri öncelikli).
- **Geyikler:** Meydanın kenarında, ağacın yakınında 3 sevimli, tıknaz geyik (kırmızı burunlu olmasın; özgün tasarım: renkli atkılar, büyük yuvarlak gözler). Boşta dururken kafa sallama, kulak oynatma, ara sıra zıplama animasyonu (istemcide, CFrame ile, fizik yok). Yaklaşınca dönüp oyuncuya bakar; dokununca küçük bir sevinç zıplaması ve çıngırak.
- **Uçan kızak (araç):** Geyiklerin çektiği, küçük bir kardan adamın sürdüğü kızak, adanın üstünde belirli bir rotada döner (60–90 sn'lik tur, istemcide çizilen yumuşak eğri). Arkasında kar parıltısı izi. Belirli aralıklarla meydandaki **Kızak Durağı**'na iner.
- **Kızak turu (sosyal):** Durakta 20 sn bekler, ProximityPrompt "Kızağa bin" ile en fazla 4 oyuncu oturur. Sonra 40 sn'lik manzaralı bir tur atar (bütün bölgelerin üstünden, kilitli bölgeler de görünür → merak), sonra durağa döner. Oyuncular koltuğa kaynaklanır (sunucu kontrolünde), tur yolu sabit ve sunucu tarafından yürütülür; istemci kamerası yumuşak takip eder. Tur sırasında inmek için "İn" düğmesi; inince durağa ışınlanır. Hız sınırı, tur başına tek binme, AFK oyuncu turdan sonra otomatik indirilir.
- Parça bütçesi: geyik başına ≤ 25, kızak ≤ 30; mobilde uzaktaki kızak basitleştirilmiş çizilsin. harita-testci: kızak rotası billboard/sinematik kadrajı kapatmıyor; motor testi: durağa yol var.

## G18l – Gerçek kış ve ortam seslerini bağla (planlayıcı, 2026-12-05)
- `docs/SES.md` → "Gerçek kayıtlar: kış ve bölge ortamları" tablosundaki ID'leri bağla: bölge dosyalarında `ambience.ids` (Slime Lab'dan lav döngüsünü çıkar, Oyuncak Pazarı'nı `MUSICAL_AMBIENCE`'tan çıkar), meydan kuşları + kazan üstünde 3B fokurtu, `kis.*` anahtarları.
- Ortak `Winter` SoundGroup kur (SFX zinciri + alçak kesme EQ). Ortam grubu müzikten ≥ 6 dB kısık.
- İkinci tablo: `kis.roll` (kartopu yuvarlama döngüsü, hız/seviye boya ve yürüme hızına bağlı), `kis.step` (karlı zeminde adım, sadece kar materyalinde; aday ID'ler, boş bırakılabilir). `kis.laugh/sneeze/shiver` şimdilik boş; Kar Dede titreme ve büyüme anları sessiz değil, `kis.stomp` + ton seti ile çalışsın.
- `kis.motif` ve synth kış sesleriyle ilgili ne kaldıysa sil. Tabloda "henüz bulunamayanlar" listesindeki anahtarlar boş kalsın (boş anahtar sessiz, hata yok; test).
- Test: her `kis.*` ve `ambience.*` anahtarının ID'si sayısal, bekleme süresi var, ortam seviyesi < müzik seviyesi.

## G18m – Atlanan eklemeler (planlayıcı, 2026-12-05): bunlar sen ilerledikten sonra kuyruğun gerisine eklendi
Aşağıdaki maddeler, sen o görevleri bitirdikten sonra eklendi. Hepsi kuyrukta yerinde duruyor; G18h'den önce sırayla yap:
1. **G16d:** Kullanıcının Studio ekran görüntülerindeki 13 hata (tur ve bildirim çakışması, butik kartları, Mix Bilgisayarı paneli, "CAULDRON" yazısı, coin simgesi). G17a'da yeni kitle bazıları zaten düzelmiş olabilir; her maddeyi tek tek kontrol et ve önce/sonra görüntüleri `docs/ekran/`'a koy.
2. **G16e:** Gerçek boyutlu modeller. `RealSize` tablosu, 1,2 stud alt sınır, parıltı halkası, kamera mesafesi. Kullanıcı modelleri şu an Studio'da üretiyor: `Kitten` hazır, kalan 15'i yolda.
3. **G16b ek: Akış ayarı.** Süreye göre kilit eşikleri, iki yol (keşif veya seviye), şeffaf kapı, misafir girişi.
4. **G16c ek:** Gösteri zincirinin tek sahne olarak zamanlanması ve "Gösteriyi çal" düğmeleri; `docs/SES.md` → "Stüdyo kayıtları, 3. tur" tablosundaki 10 anahtar.
5. **Ses hatası:** Studio Output'ta `rbxassetid://9113722325`, `203785492`, `9116970137` için "Asset type does not match requested type" hatası var. Bu ID'leri ses dışı bir yerde mi kullanıyoruz (ör. ContentProvider ile resim gibi önyükleme)? Kontrol et ve düzelt.

## G18n – 3D ikonlar (kullanıcı: "tasarımlar tırt gibi", emoji ikonlar kalkıyor)
- Planlayıcı Studio'da 3D ikon modelleri üretti: `ReplicatedStorage.Assets.Icons` → `coin`, `level`, `book`, `bag`, `gift`, `gear`. Place'e kaydedildi (sürüm 9). Diğer ikonlar sonra eklenecek: lock, snowflake, boutique, me, cauldron, egg, trophy, shiny, music, sound, ambience, goal, map, bell.
- **`Icon3D` bileşeni (istemci):** ViewportFrame içinde ikon modelini gösterir. Kendi kamerası olsun (3/4 açı, hafif yukarıdan), `Ambient` ve `LightColor` sıcak ve parlak, `LightDirection` sol üstten. Model kutu boyuna göre ölçeklenip ortalanır. Basınca ve üstüne gelince hafif zıplama ve 10° dönme. Ödül anlarında (coin, seviye) kısa bir parıltı dönüşü.
- HUD ve panellerdeki **bütün emoji ikonlarını** `Icon3D` ile değiştir. İkon modeli yoksa (henüz üretilmemiş) eski emoji yedek olarak kalsın; hata yok.
- **Performans:** Aynı anda en fazla 12 ViewportFrame. Liste ve ızgaralarda (Keşif Kitabı, butik) ekran dışındakiler çizilmesin. "Efektleri azalt" açıkken ikonlar dönmesin. Telefonda (844×390) FPS düşüşü ölç ve ILERLEME'ye yaz.
- `star` (level) ikonunda yıldızın arkasında fazladan bir disk var. Modelde iki parça varsa diski gizle; yoksa planlayıcıya bildir, yeniden üretilecek.
- Studio Output'ta önce/sonra ekran görüntüsü: `docs/ekran/ikonlar-once.png`, `ikonlar-sonra.png`.

## G18o – Arayüz v2: derinlik, 3D kartlar ve hareket (kullanıcı: "arayüzleri 3D ve iyi kalitede yapıyoruz")
Paneller 2D kalır; "pahalı" his dört katmandan gelir. Hepsi `UiKit`'e yerleşik olsun ki her ekran otomatik alsın.

**1. Derinlik (her panel ve düğme)**
- Panel: arka plana dikey `UIGradient` (üst #FBF8FF → alt #EDE4FF). Üst kenarda içeride 6 px yüksekliğinde beyaz parlama şeridi (Transparency 0.55, köşeleri yuvarlak). Kenar `UIStroke` 4 px #140B33. Altında 8 px sert gölge (ayrı Frame, #140B33, %0 saydam, panelin 8 px altında).
- Düğme: renginin kendi tonlarıyla dikey gradyan (üst %12 açık, alt %12 koyu). Üst yarıda beyaz parlama (Transparency 0.7). Alt sert gölge 4 px. Basılıyken gölge 1 px olur ve düğme 3 px aşağı iner ("pressable").
- Nadirlik çerçeveleri: Common yok; Rare'de mavi `UIStroke` + yavaş dönen `UIGradient` parıltısı; Epic'te mor-pembe dönen parıltı ve 1,5 sn'de bir küçük ışıltı parçacığı (UI içinde ImageLabel). "Efektleri azalt" açıkken dönme yok.
- Arka plan karartması: panel açıkken ekran %45 karartılır ve kenarlara hafif vinyet eklenir.

**2. 3D kartlar (ViewportFrame)**
- Butik kartları, Keşif Kitabı kartları, Yeni keşif kartı, Mix panelindeki iki malzeme yuvası ve sonuç yuvası, Kardan Kanka kartı: modelin kendisi yavaşça dönerek (8 sn'de tam tur) gösterilir. Model `Assets.Models` / `Assets.Icons`'tan gelir; yoksa yer tutucu (Shapes).
- Kilitli tarif: aynı model, siyah siluet (bütün parçalar #2A2147, Material SmoothPlastic) ve dönmez. Siluet, sonucu ele vermesin diye sadece **daha önce bir malzemesi denenmiş** tariflerde gösterilir; diğerleri "?" küre.
- Işık her ViewportFrame'de aynı: Ambient (140,130,170), LightColor (255,245,230), LightDirection (-1,-1.5,-1). Kamera 3/4 açı, FOV 30.
- Performans: aynı anda en fazla 12 dönen ViewportFrame; kaydırma listesinde ekran dışındakilerin modeli `Parent = nil`. Telefonda FPS ölçümü ILERLEME'ye.

**3. Hareket (TweenService; süre ve eğriler sabit, `UiMotion` modülünde)**
- Panel açılış: ölçek 0.85 → 1.04 → 1.0 (0,18 sn Back Out + 0,08 sn Quad Out), saydamlık 1 → 0. Kapanış: 1.0 → 0.9, 0,12 sn Quad In.
- Düğme: basınca ölçek 0,94 (0,06 sn), bırakınca 1,0 (0,14 sn Back Out). Üstüne gelince (masaüstü) 1,04.
- Coin/XP sayacı: sayı 0,6 sn'de akarak artar (Quad Out); her artışta ikon 1,15'e zıplar. Coin kazanınca 3–6 küçük coin ikonu kazanılan yerden sayaca uçar (0,5 sn, eğri yol).
- Yeni keşif kartı: kart 0,25 sn'de alttan zıplayarak gelir; ışık ışınları arkada yavaşça döner; nadirliğe göre konfeti (Common 12, Rare 24, Epic 40 parça; "Efektleri azalt" açıkken 8).
- Bildirim (toast): üstten kayarak gelir, 2,5 sn durur, yukarı kayarak gider. Aynı anda en fazla 2, sıraya girer.
- Seviye atlama: ekran ortasında büyük yıldız ikonu (Icon3D) dönerek büyür, "SEVİYE 8!" yazısı harf harf zıplar, 1,6 sn.
- Hiçbir animasyon 0,4 sn'yi geçmez (gösteri anları hariç), oyuncuyu bekletmez; animasyon sürerken düğmeler basılabilir kalır.

**4. Kabul**
- Bütün ekranların önce/sonra görüntüleri 3 boyutta (844×390, 1180×820, 1920×1080): `docs/ekran/v2/`.
- kidemli-inceleyici performans ve "Efektleri azalt" uyumunu kontrol etsin.

## G18p – Dükkân sahibi ve şarkı söyleyen iki çocuk (kullanıcı isteği)
Malzeme dükkânına (Oyuncak Pazarı / büyücü pazarı) canlılık: bir **dükkân sahibi** ve tezgâhın yanında **şarkı söyler gibi** iki çocuk NPC.
- **Karakterler:** `generate_avatar` Studio'yu kilitliyor (3 deneme, zaman aşımı); bu yüzden NPC'leri **kodla** kur: `HumanoidDescription` + hareketli yüzlü (FaceControls'lü) ücretsiz Roblox kafası, renkli gövde ve kıyafet renkleri. `Assets.Models.Shopkeeper/ShopKid1/ShopKid2` ileride gelirse onları kullan (klonla, Humanoid'i NPC olarak ayarla, çarpışma kapalı); yoksa `CreateHumanoidModelFromDescription` yedeği. Hepsi özgün, marka ya da tanınan karakter yok.
  - Dükkân sahibi: tıknaz, güler yüzlü; mor önlük, küçük sivri şapka ve gözlük. Tezgâhın arkasında durur.
  - Çocuk 1 ve 2: farklı ten ve saç renkleri, renkli kıyafetler (biri sarı, biri yeşil ağırlıklı). Tezgâhın önünde, birbirine dönük yarım daire duruşta; dükkâna gelen oyuncuya bakar gibi.
  - İsim etiketi yok; dükkân sahibine yaklaşınca küçük bir konuşma balonu: "Hoş geldin! Bugün ne karıştırıyoruz?" (Strings, TR/EN), 20 sn'de bir değişen 4 cümle.
- **"Şarkı söylüyor gibi":**
  - Bölge müziğinin temposuna bağlı (müzik bilgisi `SoundCatalog`'dan BPM; bilinmiyorsa 112). Her vuruşta baş hafifçe sallanır, ölçü başında gövde iki yana salınır; çocuklar sırayla kollarını kaldırıp indirir (Motor6D'ye istemcide tween, fizik yok).
  - Ağız: `FaceControls` varsa `JawDrop` / `Pucker` / `MouthStretch` değerleri vuruşla 0 ↔ 0,6 arasında yumuşak geçer ("la-la" ağzı), arada gözler kısılıp gülümser (`LeftLipCornerPuller`/`RightLipCornerPuller`). FaceControls yoksa iki dokulu ağız Decal'ı yedeği.
  - Başlarının üstünden 1–2 sn'de bir renkli **nota parçacıkları** (♪ ♫) çıkıp yukarı süzülür.
  - Dükkân sahibi şarkıya katılmaz; ritimle hafifçe başını sallar ve arada çocuklara bakıp gülümser.
  - Oyuncu 40 stud'dan uzaktaysa animasyon durur (performans). Müzik kapalıysa (Ayarlar'da 0) sallanma devam eder ama notalar çıkmaz.
- **Ses:** Çocuklar gerçekten şarkı sözü söylemez (ses kaydı yok); "söylüyor gibi" görsel. Müzik zaten bölge müziği. İleride kullanıcı isterse sözsüz "la-la" vokal kaydı eklenebilir.
- **Etkileşim:** Çocuklara dokununca kısa bir dans hareketi ve bir nota patlaması; 10 sn bekleme.
- Parça bütçesi: NPC başına R15 standart; notalar parçacık, ekstra parça yok. harita-testci: NPC'ler yolu ve tezgâhı kapatmıyor, mobil kadrajda tezgâh görünüyor.

## G18s – Haritayı büyüt (kullanıcı onayladı: "büyüt") — G18q ve G18r'den ÖNCE yap
Yeni modeller (Mega Mikser, dev yılbaşı ağacı, Kar Dede, kızak durağı, billboard, şarkı söyleyen çocuklar) şu anki meydana sığmıyor.
- `MapLayout`: `ISLAND_RADIUS` 130 → **180**, `FENCE_RADIUS` 126 → 176, `PLAZA_RADIUS` 22 → **32**, `ZONE_RADIUS` 28 → **38**, `ZONE_DISTANCE` 78 → **110**. `BOUTIQUE_DISTANCE` ve diğer uzaklıkları oranla yeniden ayarla. Billboard, hediye kutusu, Mix Bilgisayarı, kızak durağı, ağaç ve Kar Dede'nin meydandaki yerlerini yeni yarıçapa göre yeniden dağıt; meydanın ortası Mega Mikser.
- **Hedef yürüme süreleri** (WalkSpeed 16): merkezden bir bölgeye yaklaşık 5 sn, adanın bir ucundan öbür ucuna ≤ 24 sn. Testle sabitle.
- **Boşluk hissi olmasın:** Büyüyen alanı doldur. Meydandan bölgelere kıvrımlı patikalar, patika kenarlarında fener ve bank (`Lantern`, `Bench`), bölgelerde temaya göre süsler (`CoralTree`, `SlimeMushroom`, `LavaRock`, `FlowerPot`, `Barrel`). Her bölgeye 1–2 küçük "keşif köşesi" ekle (yeni gizli nokta adayı, yumurta avına uygun).
- Spawn noktaları, gizli noktalar, yumurta saklanma yerleri, kızak rotası, sinematik kamera kadrajları, tanıtım turu kamera noktaları ve motor testindeki geçiş testleri yeni ölçülere göre güncellensin.
- **Performans:** sahnedeki toplam üçgen ≤ 250k, parça sayısı ≤ önceki + %30; uzaktaki süsler `StreamingEnabled` ve `ModelStreamingMode` ile (yoksa basit LOD). Telefonda FPS ölçümü ILERLEME'ye.
- harita-testci: tam tur; mobil kadrajda billboard görünürlüğü, kilitli kapıların bölge içinden görünmesi, patikaların hiçbir modelin içinden geçmemesi.

## G18q – Mega Mikser: kazanın yerine (kullanıcı onayladı: "A")
- Meydanın ortasındaki cadı kazanı yerine **Mega Mikser** geliyor: `ReplicatedStorage.Assets.Models.MegaMixer` (planlayıcı üretti ve yeniledi, place sürüm 12). Gerçek bir mutfak blender'ı: 7 parça `motor base_geom`, `glass jar_geom`, `jar handle_geom`, `blades_geom`, `lid_geom`, `buttons_geom`, `speed knob_geom`. Yaklaşık 8,7 × 16 × 7,7 stud; meydanda ölçeği yaklaşık 1,6 kat büyüt (dev mikser).
- **Görünüm:** Hazne (`glass jar_geom`) Glass, Transparency 0.5. Hazne içine istemcide bir **sıvı** silindiri ekle (yarı saydam, rengi karıştırılan iki malzemenin Catalog renklerinin karışımı; boşken yok). Düğmeler hafif parlar (PointLight ≤ 1).
- **Gösteri (sinematik akış aynı, sadece görsel değişir):** malzemeler haznenin üstünden içeri düşer → kapak kapanır → bıçak döner (istemcide CFrame, hızlanarak), haznedeki sıvı girdap gibi döner ve rengi iki malzeme renginden sonuç rengine geçer → hız düğmesi (`speed knob_geom`) döner, düğmeler sırayla yanar (geri sayım tikleriyle eş zamanlı) → kapak fırlar, sonuç haznenin içinden yukarı fırlayıp kameraya doğru gelir. Sesler aynı zincir; `mix.bubble` yerine stüdyo kaydı bir "blender whirr" adayı planlayıcıdan gelecek.
- Mix Bilgisayarı'nın boruları mikserin tabanına bağlansın. Kazan modeli ve kazan parçaları kaldırılır; yer tutucu olarak eski kazan kalmasın (model yoksa basit parçalı bir mikser yer tutucusu).
- **Metinler:** "Kazan" geçen bütün oyuncu metinleri "Mikser" olur (TR), "Cauldron" → "Mixer" (EN). Kazan geliştirmeleri → "Mikser geliştirmeleri". İkon `Assets.Icons.cauldron` şimdilik kalır; planlayıcı mikser ikonu üretecek.
- Çarpışma: model çarpışması kapalı, etrafında görünmez silindir çarpışma (yarıçap 5). harita-testci: mikser kadrajı, billboard görünürlüğü, sinematik kamera.

## G18r – Harita nesnelerinin modelleri (planlayıcı üretiyor)
Planlayıcı Studio'da şu modelleri `Assets.Models`'e koyuyor. **Listedeki modellerin hepsi hazır (place sürüm 17):** kış modelleri, `MegaMixer`, `ShopStall`, `MixComputer`, `BoutiqueShop`, `BillboardFrame`, üç bölge kapısı, `GiftBoxBig`, `SleighStop` ve 7 süs. Model boyları birbirinden farklı geliyor (ör. `GateVolcano` 5,9 stud, `GateOcean` 10,9 stud); hepsini `Fit` ile hedef ölçüye sığdır. Modellerin ön yüzü genelde +Z'ye bakıyor; ID başına döndürme tablosunda düzelt. Henüz model olmayan bir şey kalırsa parçalı binaların yerine geçir, gelmeyenler için eski parçalar kalsın:
`ShopStall` (dükkân binası), `MixComputer`, `BoutiqueShop`, `BillboardFrame`, `GateSlimeLab`, `GateOcean`, `GateVolcano`, `GiftBoxBig`, `SleighStop`, `WinterTree`, `KarDede`, `Reindeer`, `Sleigh`, `KardanKanka`, süsler: `Lantern`, `Barrel`, `Bench`, `FlowerPot`, `CoralTree`, `SlimeMushroom`, `LavaRock`.
- Her model için: pivot tabanda, ön yüz −Z; ölçek MapLayout ölçüsüne göre (model kendi boyuyla gelir, `Fit` ile sığdır). Görünmez kutu çarpışmaları; model parçalarında CanCollide/CanQuery kapalı, CastShadow sadece büyük olanlarda.
- Parça ve üçgen bütçesini harita-testci ile ölç; telefon için toplam üçgen ≤ 250k sahnede.

## G18h – İnceleme
- kidemli-inceleyici: etkinlik tarih mantığı (saat dilimi, bitişte temizlik), topluluk ağacı sayacının sömürüsü, kartopu spam/taciz önleme, günlük ödül tekrar alma açığı, politika kontrolü. harita-testci: ağaç ve Kar Dede görüşü kapatıyor mu, kar yığınlarına yol var mı. Motor testi 0 hata.

## G19 → DUR
- ILERLEME.md'ye özet, Studio kontrol listesi (Config.ForceEvent ile kışı aç: kar, ağacın aşamaları, Kar Dede hediyesi, kartopu, kış tarifleri, ödül yolu) ve kullanıcının Dashboard adımları (sunucu boyutu, özel sunucu, Kış Seti ürünleri).
