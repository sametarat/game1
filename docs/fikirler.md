# Fikirler: Okyanus Kıyısı, ilk kıyafetler, Fokur ve haftalık temalar

> Durum: **Fikir taslağı.** Kod yok. `docs/mix-efektleri-tasarim.md` belgesinin üzerine kurulur. Bölüm numaraları (0.1, 4.10, 7.4, 8.3…) o belgeye aittir.
> Bu belgedeki her içerik o belgenin **0. bölümüne** (çocuğun kalbine dokunsun, ebeveyn içi rahat etsin) göre yazıldı. Her bölümün sonunda 0.7 kontrol listesi var.
> Kimlikler (ID) koddaki kalıba uyar: İngilizce, boşluksuz, PascalCase. Türkçe ve İngilizce adlar `Strings.luau` için hazır.

---

## A. Önce iki tutarsızlık (üretim oturumu için not)

1. **Başlangıç malzemeleri farklı.** Tasarım belgesindeki 8.3 tablosu başlangıç bölgesinde Su, Ateş, Toprak ve Çiçek yazıyor. Oyundaki gerçek set ise G10g'deki trend set: Kitten, Plushie, BubbleTea, Slime, Squishy, Glitter, Shark, Rainbow, DinoEgg, Rocket. Bu belgedeki bütün tarifler **gerçek seti** kullanır.
2. **"Okyanus" adı iki yerde geçiyor.** Haritanın doğusunda zaten bir "Ocean & Rainbow" bölgesi var (Shark, Rainbow). Portalın ötesindeki yeni bölge de "Okyanus Kıyısı". Çocuk ikisini karıştırabilir. İki öneri var, karar kullanıcının:
   - (a) Doğudaki bölgenin adını "Gökkuşağı Koyu / Rainbow Bay" yap; "Okyanus" adı portal bölgesine kalsın.
   - (b) Portal bölgesinin adını "İnci Kıyısı / Pearl Shore" yap.
   Bu belgede kısalık için "Okyanus Kıyısı" kullanılıyor.
3. **Nadirlik kademeleri.** Oyunda şu an 3 kademe var (Common, Rare, Epic). Tasarım belgesindeki 2.1 tablosu ise 6 kademe öneriyor. Bu belge 6 kademeyi kullanır. Uncommon, Legendary ve Mythic ancak Ö5 yapılınca anlam kazanır.

---

## B. Okyanus Kıyısı: 20 tarif

### B.1 Bölgenin malzemeleri
Bu 4 malzeme tasarım belgesindeki 8.3 tablosundan geliyor. Haritada sadece bu bölgede doğarlar. Portaldan kaçan malzeme (8.2) de bunlardan biri olur.

| ID | Türkçe | İngilizce | Görünüm (kısa) |
|---|---|---|---|
| Seashell | Deniz Kabuğu | Seashell | Pembe-krem, yelpaze şeklinde kabuk |
| Wave | Dalga | Wave | Kıvrılan küçük mavi dalga, tepesinde köpük |
| Coral | Mercan | Coral | Turuncu-pembe, yuvarlak dallı mercan |
| Sand | Kum | Sand | Küçük kum tepeciği, üstünde minik bir deniz yıldızı izi |

Ara malzeme olarak **Pearl (İnci / Pearl)** var. Tarifle üretilir, haritada doğmaz ve tekrar karıştırılabilir. Zincir kuralına (7.2) göre "Ingredient → tekrar KARIŞTIR" halkasını besler.
Su katalizörü (8.3) tarif değildir; sadece dönüşümde (4.8) kullanılır.

### B.2 Tarif tablosu
Kural: Her tarifte **en az bir okyanus malzemesi** var. Böylece mevcut 30 tarifle çakışma olmaz. Aynı iki malzeme her zaman aynı sonucu verir (4.6 güvencesi).

| # | Tarif | Sonuç ID | Türkçe ad | İngilizce ad | Kategori | Nadirlik | Ne yapar / neden sevimli |
|---|---|---|---|---|---|---|---|
| 1 | Seashell + Wave | SongShell | Şarkı Kabuğu | Song Shell | Gear | Common | Kulağa tutunca yumuşak dalga sesi gelir, dokununca 3 notalık bir melodi çalar |
| 2 | Seashell + Coral | Pearl | İnci | Pearl | Ingredient | Uncommon | Parlak, yuvarlak inci. Yeni tariflerin kapısı |
| 3 | Seashell + Sand | ShellCrab | Kabuk Yengeç | Shell Crab | Pet | Common | Sırtında kabuk taşıyan minik yengeç; mutlu olunca iki kıskacını sallar |
| 4 | Wave + Coral | ReefFish | Mercan Balığı | Reef Fish | Pet | Common | Havada yüzer gibi süzülen turuncu-beyaz balık |
| 5 | Wave + Sand | Surfboard | Sörf Tahtası | Surfboard | Gear | Uncommon | Kumda daha hızlı yürütür (Kaykay gibi), arkada küçük köpük izi bırakır |
| 6 | Coral + Sand | Sandcastle | Kum Kalesi | Sandcastle | Gear | Common | Yere konan oyuncak kale; tepesindeki bayrak rüzgârda sallanır |
| 7 | Kitten + Wave | SurfKitty | Sörfçü Kedi | Surf Kitty | Pet | Rare | Minik sörf tahtası üstünde dengede duran kedi; ara sıra "miyav-vuu" der |
| 8 | Shark + Coral | CoralShark | Mercan Köpekbalığı | Coral Shark | Pet | Rare | Sırtında küçük mercanlar olan gülümseyen köpekbalığı; dişleri yuvarlak |
| 9 | Plushie + Seashell | PlushTurtle | Pelüş Kaplumbağa | Plush Turtle | Pet | Common | Kabuğu dikişli pelüş kaplumbağa; yavaş ama hep yanında |
| 10 | BubbleTea + Wave | OceanBoba | Okyanus Bobası | Ocean Boba | Gear | Common | Mavi çay, incileri minik baloncuk gibi; yudumlayınca başın üstünde baloncuk halkası çıkar |
| 11 | Slime + Wave | BubbleJelly | Baloncuk Denizanası | Bubble Jelly | Pet | Uncommon | Yumuşak, şeffaf denizanası. Sokmaz; dokununca "boing" diye zıplar |
| 12 | Squishy + Coral | SquishyStar | Yumuş Denizyıldızı | Squishy Star | Pet | Common | Sıkılabilir pembe denizyıldızı; yürürken kollarını sallar |
| 13 | Glitter + Wave | SparkleWaveSteps | Işıltılı Dalga İzi | Sparkle Wave Steps | Wear (Ayak izi) | Rare | Her adımda yerde minik bir parlak dalga belirip söner |
| 14 | Rainbow + Coral | RainbowFishAura | Gökkuşağı Balıkları | Rainbow Fish Aura | Wear (Aura) | Epic | Oyuncunun etrafında yavaşça dönen 5 minik renkli balık |
| 15 | DinoEgg + Wave | SeaDino | Deniz Dinozoru | Sea Dino | Pet | Epic | Uzun boyunlu, kocaman gözlü, dost canlısı mavi dinozor |
| 16 | Rocket + Wave | RocketSurf | Roket Sörf | Rocket Surf | Gear | Rare | Arkasında köpük fıskiyesi olan sörf tahtası; Sörf Tahtası'ndan biraz daha hızlı |
| 17 | Rainbow + Wave | RainbowWhale | Gökkuşağı Balina | Rainbow Whale | Pet | Legendary | Havada süzülen yavru balina; fıskiyesinden küçük bir gökkuşağı çıkar |
| 18 | Sand + Glitter | SparkleBucket | Işıltı Kovası | Sparkle Bucket | Gear | Common | Kova ve kürek; dokununca yere parlayan minik bir kum tepesi bırakır (5 sn sonra kaybolur) |
| 19 | Pearl + Glitter | PearlShades | İnci Gözlük | Pearl Shades | Wear (Yüz) | Rare | Çerçevesi küçük incilerle süslü, hafifçe parlayan gözlük |
| 20 | RainbowWhale + Pearl | StarWhale | Yıldız Balina | Star Whale | Pet | Mythic | Lacivert, üstü yıldızlı balina; geceleri yıldızları hafifçe parlar. **İki adımlı zincir:** önce balina, sonra inci |

**Dağılım:**
- Kategori: 10 Pet, 6 Gear, 3 Wear, 1 Ingredient.
- Nadirlik: 8 Common, 3 Uncommon, 5 Rare, 2 Epic, 1 Legendary, 1 Mythic.
- Kolaydan zora: İlk 15–20 dakikada çocuk büyük ihtimalle 1, 3, 4, 6 ve 9'u bulur. Mythic için bir Legendary eşyayı tekrar kazana koymak gerekir; bu da "Bununla karıştır" butonunu (4.2) öğretir.

### B.3 Bölgeye özel ödül ve dönüşümler
- **Açılış ödülü (8.3):** Deniz Kabuğu Taç / Seashell Crown (Wear, Baş). Bu bir tarif değil, portal töreninin hediyesidir. Tarif tablosunu şişirmez.
- **Su katalizörü ile dönüşüm (4.8) örnekleri:** Mercan Köpekbalığı → Köpüklü Mercan Köpekbalığı; Gökkuşağı Balina → Şelale Balina. Geri alma her zaman ücretsiz.
- **Tadımlık (8.2):** Portaldan kaçan malzeme sadece Seashell ya da Sand olur. Bunlar tek başına mevcut setle karıştırılınca sadece 3 ve 9 numaralı tarifleri açar. Böylece tadımlık merak uyandırır ama bölgenin sürprizini harcamaz.

### B.4 İsim ve içerik kontrolü
- Kaçınılan isimler: "Deniz Kedisi" gerçek bir balık türüdür, çocuğun kafasını karıştırır; bunun yerine "Sörfçü Kedi" kullanıldı. "Keşiş yengeci" yerine okunması kolay "Kabuk Yengeç" kullanıldı. "Kum köpekbalığı" gerçek bir türdür ve kullanılmadı.
- Köpekbalığı ve dinozorların dişleri yuvarlak ve gülümseyen. Isırma animasyonu yok.
- Denizanası sokmaz ve "acıtır" mesajı yok.
- Gerçek marka yok. "Boba" genel bir içecek adıdır, marka değildir.

**0.7 kontrol listesi**
- [x] Yeni isimler ve görseller 0.1'e uygun (sevimli, şiddetsiz, korkusuz).
- [x] Oyuncu metni yok.
- [x] Para veya baskı mekaniği yok. Bölge sadece rünlerle açılır (8.5).
- [x] Flaş ve ses 0.5'e uygun (dalga ve fıskiye sesleri yumuşak; Mythic parıltısı yanıp sönmeden süzülür).

---

## C. İlk 7 kıyafet (Wear) – tarif ve görünüm tarifi

### C.1 Tarifler nereden geliyor?
Mevcut 10 malzemenin 45 çiftinden 30'u tarif, **15'i şu an Gloop**. İlk 7 kıyafeti bu Gloop çiftlerinden 7'sine atamayı öneriyorum:
- Mevcut 30 tarif hiç değişmez.
- Kıyafetler portaldan önce, başlangıç bölgesinde bulunabilir (karakter sprinti erken gelebilir).
- Geriye 8 Gloop çifti kalır. Gloop komik bir an olarak oyunda kalmaya devam eder.
- **Not:** Testlerdeki "15 Gloop" ve "30 tarif" sayıları bu değişiklikle 8 ve 37 olur. Bunu üretim oturumu günceller.

Gloop olarak kalan 8 çift: Plushie+Slime, Plushie+Rainbow, BubbleTea+Shark, BubbleTea+DinoEgg, Slime+Rocket, Squishy+Glitter, Glitter+Shark, BubbleTea+Rocket.

### C.2 Kıyafet tablosu

| # | Slot | Tarif | ID | Türkçe | İngilizce | Nadirlik |
|---|---|---|---|---|---|---|
| 1 | Baş | Shark + Squishy | SharkHat | Köpekbalığı Şapka | Shark Hat | Rare |
| 2 | Yüz | Kitten + Glitter | CatSparkleGlasses | Kedi Gözlük | Cat Sparkle Glasses | Common |
| 3 | Sırt | Rocket + Squishy | PuffyJetpack | Pofuduk Jetpack | Puffy Jetpack | Epic |
| 4 | Sırt | Rainbow + Squishy | RainbowCape | Gökkuşağı Pelerin | Rainbow Cape | Rare |
| 5 | Bel/Omuz | BubbleTea + Plushie | BobaBearBag | Boba Ayıcık Çanta | Boba Bear Bag | Uncommon |
| 6 | Ayak izi | Slime + DinoEgg | DinoSteps | Dino İzleri | Dino Steps | Uncommon |
| 7 | Aura | Kitten + Squishy | PurrHearts | Mırmır Kalpler | Purr Hearts | Rare |

Her slottan en az bir kıyafet var (Ö17 kabul kriteri). Sırt slotunda iki kıyafet var; böylece kombin seçimi (Ö19) ilk günden anlamlı olur.

### C.3 Görünüm tarifleri
Ortak kurallar (tasarım belgesindeki 5. bölüm ve 4.10):
- Sert aksesuar yöntemi kullanılır: Accessory + Handle, avatarın hazır attachment noktasına bağlanır. R6 ve R15'te çalışır.
- Kıyafet avatarın vücut şeklini değiştirmez, sadece ekleme yapar. "Oyun kıyafetlerimi gizle" ayarı hepsini kapatır.
- Model yoksa `Shapes` kalıbıyla en fazla 8 parçalık bir yer tutucu kurulur (G10c'deki malzeme şekilleri gibi).
- Parlaklık G8 kurallarına uyar: Neon sadece küçük vurgularda, `LightEmission` ≤ 0.5, yanıp sönme yok (0.5).
- Wear güç vermez (7.2). Jetpack uçurmaz, iz hız vermez.
- `generate_mesh` istemlerinin sonuna GORSEL.md'deki stil eki eklenir.

**1. Köpekbalığı Şapka (Baş · HatAttachment)**
- **Görünüm:** Başı saran yumuşak, mavi pelüş bir köpekbalığı. Oyuncunun yüzü köpekbalığının açık ağzından görünür. Ağzın kenarında keçe gibi yuvarlak, beyaz, zararsız "dişler"; tepede küçük bir yüzgeç.
- **Hareket:** Yürürken yüzgeç hafifçe sallanır.
- **Yer tutucu:** Mavi elips gövde, beyaz elips karın şeridi, kama yüzgeç ve 2 göz (5 parça).
- **Seviye (4.7):** +3'te yüzgeçte küçük bir yıldız rozeti, +5'te kenarda altın dikiş.
- **Mesh istemi:** `a soft blue plush shark hat worn on the head, the face shows through the open smiling mouth, round felt teeth, small fin on top`

**2. Kedi Gözlük (Yüz · FaceFrontAttachment)**
- **Görünüm:** Köşeleri minik kedi kulağı şeklinde yukarı kalkan pembe çerçeve. Camlar şeffaf, gözler görünür. Kulak uçlarında küçük ışıltılar var.
- **Hareket:** 6–8 saniyede bir tek kulak "seğirir" (0.2 sn).
- **Yer tutucu:** 2 çerçeve halkası, köprü ve 2 kama kulak (5 parça). Parıltı küçük bir `Sparkles` parçacığıdır.
- **Mesh istemi:** `pink glasses with tiny cat ear corners and little sparkles, clear lenses`

**3. Pofuduk Jetpack (Sırt · BodyBackAttachment)**
- **Görünüm:** Sırtta, marshmallow gibi pofuduk iki beyaz-kırmızı tüp. Altlarından minik pamuk bulutları çıkar. Ateş yok.
- **Hareket:** Zıplayınca bulut puflaması artar (görsel; uçurmaz).
- **Yer tutucu:** 2 dik silindir, 2 elips uç kapak, 1 bağlantı bloğu (5 parça) ve `ParticleEmitter` bulut (yumuşak, beyaz, düşük oranlı).
- **Mesh istemi:** `a puffy soft toy jetpack made of two marshmallow-like red and white tubes, small cloud puffs at the bottom`

**4. Gökkuşağı Pelerin (Sırt · BodyBackAttachment)**
- **Görünüm:** Omuzlardan dizlere inen 6 renkli şerit pelerin. Kenarı yumuşak dalgalı.
- **Hareket:** Koşarken hafifçe arkaya savrulur (Bone ya da 3 parçalı menteşe animasyonu; ilk sürümde sabit eğim).
- **Yer tutucu:** Yan yana 6 ince, renkli blok (6 parça).
- **Not:** Renkler pastel. Doygun kırmızı geniş alanda kullanılmaz (0.5: büyük kırmızı alan yok).
- **Mesh istemi:** `a short soft cape with six pastel rainbow stripes and a wavy bottom edge`

**5. Boba Ayıcık Çanta (Bel/Omuz · WaistBackAttachment)**
- **Görünüm:** Boba bardağı şeklinde küçük çapraz çanta. Kapağında ayıcık kulakları ve yüzü, içinde görünen kahverengi inciler, pembe pipet.
- **Hareket:** Yürürken hafif sallanır; içindeki incilerin dokusu yavaşça kayar.
- **Yer tutucu:** G10c'deki BubbleTea şekli %60 boyutta, üstüne 2 küçük top kulak eklenir (8 parça).
- **Mesh istemi:** `a small crossbody bag shaped like a bubble tea cup with teddy bear ears and a cute face on the lid`

**6. Dino İzleri (Ayak izi · Left/RightFootAttachment)**
- **Görünüm:** Her adımda yerde 3 parmaklı, yeşil, yuvarlak hatlı bir dino ayak izi belirir. 1.5 saniyede içinden minik bir çiçek açar ve iz yavaşça söner.
- **Teknik:** Yerde sınırlı sayıda decal ya da ince parça. Bir oyuncunun aynı anda en fazla 6 izi olur (performans). Mobilde 4.
- **Mesh istemi:** Gerekmez; decal (3 parmaklı iz) ve küçük bir çiçek modeli yeterli.

**7. Mırmır Kalpler (Aura · HumanoidRootPart çevresi)**
- **Görünüm:** Oyuncunun bel hizasında yavaşça dönen 4 minik pembe kalp. Her kalbin tepesinde iki küçük kedi kulağı var.
- **Hareket:** Tur başına 6 saniye. Oyuncu durunca kalpler hafifçe aşağı yukarı süzülür.
- **Teknik:** Saydam ve hafif bir `ParticleEmitter` değil; 4 küçük parçanın istemcide döndürülmesi. Böylece yanıp sönme olmaz. "Efektleri azalt" açıkken kalpler durur.
- **Mesh istemi:** `a tiny pink heart with two small cat ears, cute and soft`

### C.4 0.7 kontrol listesi
- [x] Hepsi aksesuar ve efekt. Üniforma, maske, silah kılıfı ya da açık giysi yok. Vücut şekli değişmiyor.
- [x] Oyuncu metni yok.
- [x] Güç ya da satış yok. Wear sadece görünüş; Robux ile satılmıyor.
- [x] Flaş yok. Parçacıklar yumuşak, büyük kırmızı alan yok.

---

## D. Fokur'un 30 kısa repliği

İlkeler: En fazla ~8 kelime, 8 yaş okuma seviyesi. Alay, baskı ve "acele et" yok. Başarısızlıkta cesaretlendirme var. İngilizce cümle Türkçe'nin birebir çevirisi değil; aynı sıcaklıkta yazıldı. Süslü parantezler `Strings.luau` parametreleridir.

| # | Anahtar | An | Türkçe | English |
|---|---|---|---|---|
| 1 | fokur.hello | İlk giriş | Merhaba! Ben Fokur. Hadi bir şeyler karıştıralım! | Hi! I'm Fokur. Let's mix something! |
| 2 | fokur.welcomeBack | Geri dönüş | Seni yine görmek ne güzel! | So happy to see you again! |
| 3 | fokur.collectHint | Malzeme yok | Etrafta parlayan şeyler var, bir bak! | Shiny things are all around. Take a look! |
| 4 | fokur.collectOne | İlk malzeme | Harika! Bir tane daha bul. | Great! Find one more. |
| 5 | fokur.readyToMix | 2 malzeme var | Hadi bir şey deneyelim! | Let's try something! |
| 6 | fokur.mixing | Karışım sırasında | Fokur fokur… ne çıkacak acaba? | Bubble bubble… what will it be? |
| 7 | fokur.newFind | Yeni keşif | Vay! Bunu ilk kez görüyorum! | Wow! I've never seen that before! |
| 8 | fokur.firstInServer | Sunucuda ilk | Bunu burada ilk sen buldun! | You found it first here! |
| 9 | fokur.knownRecipe | Bilinen tarif | Bir tane daha! Çok güzel oldu. | Another one! Looks great. |
| 10 | fokur.gloop | Gloop | Hihi, Gloop oldu! Bir de şunu dene. | Hehe, Gloop! Try another pair. |
| 11 | fokur.gloopAgain | Üst üste Gloop | Her deneme bir ipucu. Devam! | Every try is a clue. Keep going! |
| 12 | fokur.rare | Rare çıktı | Ooo, bu çok nadir bir şey! | Ooh, this one is rare! |
| 13 | fokur.mythic | Mythic çıktı | Ben dans ediyorum! İnanılmaz! | I'm dancing! That's amazing! |
| 14 | fokur.wearNew | Yeni kıyafet | Bunu giysene, çok yakışır! | Try it on. It suits you! |
| 15 | fokur.wearOn | Kıyafet giyildi | Çok havalı oldun! | You look so cool! |
| 16 | fokur.upgradeHint | 2 aynı eşya | İkisini birleştirebiliriz! | We can join these two! |
| 17 | fokur.upgradeDone | Yükseltme | Daha da güzelleşti! +1! | Even better now! +1! |
| 18 | fokur.transformHint | İlk Rare | Bunu dönüştürmeyi denedin mi? | Want to try changing its form? |
| 19 | fokur.transformBack | Geri dönüştürme | Eski hali de çok tatlı! | The old look is cute too! |
| 20 | fokur.freeHint | 2 dk keşif yok | Psst… {ingredient} ile bir şey dene. | Psst… try something with {ingredient}. |
| 21 | fokur.bagFull | Envanter dolu | Çantan doldu. Yükseltelim mi? | Your bag is full. Want to upgrade? |
| 22 | fokur.bookOpen | Book açıldı | Bulduklarını bu kitap hatırlar! | This book remembers what you find! |
| 23 | fokur.titleUp | Yeni unvan | Artık sen bir {title} oldun! | You're a {title} now! |
| 24 | fokur.titleClose | Unvana az kaldı | {title} olmana {count} keşif kaldı! | {count} finds until {title}! |
| 25 | fokur.portalWonder | Portala bakarken | O portal… ötesinde ne var acaba? | That portal… what's on the other side? |
| 26 | fokur.runeLit | Rün yandı | Bir rün daha yandı! Yaşasın! | Another rune is glowing! Hooray! |
| 27 | fokur.portalLocked | Kilitli portal | Çok az kaldı, {count} rün daha! | Almost there, just {count} more runes! |
| 28 | fokur.eventStart | Etkinlik başladı | Etkinlik başladı! Gel, birlikte oynayalım! | An event started! Come play together! |
| 29 | fokur.friendHere | Arkadaş geldi | Arkadaşın geldi! Birlikte karıştırın! | Your friend is here! Mix together! |
| 30 | fokur.bye | Uzun süre oynayınca (60 dk) | Bugün çok şey buldun. Mola da güzel! | You found so much today. Breaks are nice too! |

**Notlar**
- Replik 30 bir "mola dostu" cümledir. Oyunda tutma baskısının tersi olarak ebeveyne güven verir. Oyunu kesmez, sadece tek seferlik bir balon olarak çıkar.
- Replik 27'deki `{count}` her zaman "az kaldı" çerçevesiyle gösterilir. "Yetersiz" veya "olmaz" gibi kelimeler kullanılmaz (8.5).
- 13'teki dans animasyonu yanıp sönmeden yapılır. Konfeti yumuşaktır (0.5).
- Aynı replik 5 dakika içinde tekrar edilmez. 3, 5, 20 gibi sık anlarda 2–3 varyasyon eklenebilir (ses yorgunluğu kuralı gibi).
- `{title}` unvan adları da `Strings` içinde iki dilde durur (Çırak, Karıştırıcı, Mucit, Usta Simyacı, Efsane Simyacı).

**0.7 kontrol listesi**
- [x] Hiçbir replik alay etmiyor, korkutmuyor, baskı yapmıyor. "Kaçırırsın", "acele et", "son şans" yok.
- [x] Oyuncu metni yok. Parametreler sadece oyunun kendi verisi (malzeme adı, unvan, sayı).
- [x] Para çağrısı yok. Fokur hiçbir zaman satın almadan söz etmez.
- [x] Ses: Fokur'un "konuşma" sesi kısa, yumuşak mırıltı (anlamsız heceler), yüksek değil.

---

## E. Haftalık temalar: 4 taslak

Ortak kurallar (7.4, 7.5, 8.4):
- Pazartesi 00:00 UTC'de başlar, 7 gün sürer. Her tema bir portal bölgesiyle eşleşir; tema süresince o bölge herkese **misafir** olarak açıktır (10 dk'lık ziyaretler, 8.4).
- Her temada **5 tema tarifi** var. Tema bitince bu tarifler **kalıcı olarak üretilebilir** kalır; sadece tema malzemesi haritada daha seyrek doğar (7.5: hiçbir şey sonsuza kadar kaçmaz).
- Tema malzemesi Robux ile satılmaz. Tema geri sayımı yok; sadece "Bu hafta: …" yazan sakin bir tabela var.
- Başlangıç haritası hafifçe süslenir (en fazla ~40 ek parça, G10i'deki gökyüzü kurallarıyla).
- Fokur tema kıyafeti giyer. Bu sadece süstür.

### E.1 Okyanus Haftası / Ocean Week
- **Eşleşen bölge:** Okyanus Kıyısı (B bölümü).
- **Süs:** Meydanda havada süzülen baloncuklar, kazanın kenarında deniz kabukları. Renk Saati (7.4) paleti mavi, turkuaz ve mercan.
- **Tema malzemesi:** Seashell (başlangıç haritasında haftaya özel doğar).
- **5 tema tarifi:**
  1. Seashell + Kitten = Midye Kedi / Clam Kitty (Pet, Common): yarım kabuğun içinde uyuyan kedi.
  2. Seashell + Rocket = Kabuk Denizaltı / Shell Sub (Gear, Rare): elde taşınan oyuncak denizaltı, periskopu döner.
  3. Seashell + Glitter = İnci Işıltısı / Pearl Glow (Wear, Aura, Rare): etrafta süzülen 3 küçük inci.
  4. Seashell + Slime = Salyangoz Dostu / Snail Buddy (Pet, Common): sırtı kabuk olan sevimli slime salyangoz.
  5. Seashell + DinoEgg = Ammonit / Ammonite Pal (Pet, Epic): kıvrımlı kabuklu, büyük gözlü tarih öncesi dost.
- **Fokur kıyafeti:** Deniz kabuğu şapka.
- **Mini etkinlik:** "Altın Malzeme" yerine "Altın İnci" (3 inci saklanır, bulan herkes coin alır).

### E.2 Kristal Haftası / Crystal Week
- **Eşleşen bölge:** Kristal Vadisi.
- **Süs:** Yol kenarlarında küçük kristal kümeleri; kazan buharında yavaşça dönen prizma ışıkları (yanıp sönmez). Palet lila, buz mavisi ve şeftali.
- **Tema malzemesi:** Crystal (Kristal).
- **5 tema tarifi:**
  1. Crystal + Kitten = Kristal Kedi / Crystal Kitty (Pet, Rare): yarı saydam, kulakları prizma.
  2. Crystal + BubbleTea = Kristal Boba / Gem Boba (Gear, Common): incileri renkli taş gibi parlayan bardak.
  3. Crystal + Squishy = Jöle Elmas / Jelly Gem (Pet, Common): sıkılabilir, elmas şeklinde küçük dost.
  4. Crystal + Rainbow = Prizma Taç / Prism Crown (Wear, Baş, Epic): ışığı kırıp yere yumuşak renkler düşüren taç.
  5. Crystal + Plushie = Kristal Ayıcık / Gem Bear (Pet, Uncommon): göğsünde kalp şeklinde kristal olan ayıcık.
- **Fokur kıyafeti:** Kristal gözlük.
- **Not:** Prizma ışıkları büyük alanda ve hızlı olmaz. Renk geçişi en az 2 saniye sürer (0.5).

### E.3 Bulut Haftası / Cloud Week
- **Eşleşen bölge:** Bulut Adaları.
- **Süs:** Meydanın üstünde yavaş geçen pamuk bulutlar, yollarda rüzgârla dönen fırıldaklar. Palet beyaz, gök mavisi ve pembe.
- **Tema malzemesi:** Cloud (Bulut).
- **5 tema tarifi:**
  1. Cloud + Kitten = Bulut Kedi / Cloud Kitty (Pet, Common): pamuk gibi beyaz, havada uyuyarak süzülen kedi.
  2. Cloud + Rocket = Uçurtma / Sky Kite (Gear, Uncommon): elde tutulan renkli uçurtma.
  3. Cloud + Rainbow = Bulut Şapka / Cloud Hat (Wear, Baş, Rare): başın üstünde süzülen küçük bulut; ara sıra minik gökkuşağı (tasarım belgesindeki 4.10 fikrinin trend setle uyarlanmışı).
  4. Cloud + Plushie = Uykucu Kuzu / Sleepy Lamb (Pet, Common): bulut yünlü pelüş kuzu.
  5. Cloud + DinoEgg = Bulut Ejder / Cloud Dragon (Pet, Legendary): uzun, yumuşak, bulutlardan yapılmış gülümseyen ejder.
- **Fokur kıyafeti:** Pilot gözlüğü ve atkı.
- **Pet Gezintisi (mini etkinlik):** Pet'ler havada küçük takla atar.

### E.4 Yıldız Haftası / Star Week
- **Eşleşen bölge:** Yıldız Bahçesi (uzay).
- **Süs:** Gündüz bile görünen soluk yıldızlar (G10i'deki Slime Lab gökyüzüne benzer, daha sakin) ve meydanda küçük bir oyuncak teleskop. Palet lacivert, altın ve lila.
- **Tema malzemesi:** Stardust (Yıldız Tozu).
- **5 tema tarifi:**
  1. Stardust + Kitten = Ay Kedisi / Moon Kitty (Pet, Rare): başında hilal şeklinde minik bir taç olan kedi.
  2. Stardust + Shark = Uzay Köpekbalığı / Space Shark (Pet, Epic): kasklı, yıldızlı mavi köpekbalığı.
  3. Stardust + Slime = Galaksi Jöle / Galaxy Jelly (Gear, Common): içinde yıldızlar dönen sıkma topu.
  4. Stardust + Glitter = Kuyruklu Yıldız İzi / Comet Steps (Wear, Ayak izi, Rare): her adımda kısa, yumuşak bir yıldız kuyruğu.
  5. Stardust + Squishy = Yumuş Gezegen / Squishy Planet (Pet, Uncommon): halkalı, gülümseyen küçük gezegen.
- **Fokur kıyafeti:** Küçük astronot kaskı.
- **Not:** Mevcut AstroKitty ve Teddynaut tarifleriyle isim çakışması yok. Ay Kedisi farklı bir görünüm.

### E.5 Haftalık temalar için 0.7 kontrol listesi
- [x] Hiçbir tema eşyası sonsuza kadar kaybolmaz. Geri sayım, "son gün" mesajı ya da bildirim yok.
- [x] Tema malzemesi ve misafir ziyareti ücretsiz. Robux yok.
- [x] Bütün yaratıklar dost ve sevimli. Uzay teması korkutucu karanlık değil, sakin bir gece.
- [x] Flaş yok. Prizma ve yıldız efektleri yavaş, renk geçişleri ≥ 2 sn.
- [ ] **Üretim oturumu için:** Her tema eklenirken 0.2'deki yasaklı kelime testi yeni isimlerle tekrar çalıştırılmalı.

---

## F. Kullanıcının karar vermesi gerekenler
1. Okyanus adı çakışması: doğu bölgesini mi yeniden adlandıralım (Gökkuşağı Koyu), yoksa portal bölgesini mi (İnci Kıyısı)?
2. İlk 7 kıyafet mevcut Gloop çiftlerinden mi gelsin (önerilen), yoksa yeni malzemeler mi beklensin?
3. 6 nadirlik kademesine (Ö5) geçilsin mi? Bu belgedeki Uncommon, Legendary ve Mythic eşyalar buna bağlı.
4. İki adımlı zincir (Yıldız Balina = Gökkuşağı Balina + İnci) için pet'lerin de kazana konabilmesi gerekir. Bu, envanter ve tarif tablosunda küçük ama önemli bir değişiklik.
