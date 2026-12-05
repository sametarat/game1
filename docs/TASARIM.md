# Mix Anything! – Tasarım (MVP)

## Özet
İki malzemeyi kazana at, sürpriz bir sonuç çıksın. Arayüz İngilizce (global kitle) ve Türkçe (bkz. Dil desteği).

## Çekirdek döngü (ilk 10 saniyede başlar)
1. Haritada ücretsiz malzeme noktaları var (birkaç saniyede bir yenilenir). Oyuncu malzeme toplar (envanter: 10 slot).
2. Kazana 2 malzeme koyar → 5 saniyelik pişme animasyonu → sonuç çıkar.
3. Yeni bir karışımsa: Keşif Defteri'ne eklenir + sunucuya duyuru: "⭐ <isim> discovered <sonuç> for the first time!"
4. Sonuç, oyuncunun peşinden gelen bir evcil hayvan ya da kuşanılabilir eşya olur; istenirse coin karşılığı satılır.
5. Coin ile dükkândan malzeme alınır → yeni karışımlar.

## MVP içeriği
- 10 trend malzeme (G10g): Kitten, Plushie, BubbleTea, Slime, Squishy, Glitter, Shark, Rainbow, DinoEgg, Rocket. Fiyatlar eski kademelerde: 5, 8, 8, 8, 10, 10, 15, 15, 20, 20.
- 30 temel tarif (14 Common, 10 Rare, 6 Epic); gizli elementlerle 40, kış etkinliğiyle 44 (aşağıda Etkinlikler). Tablo `src/server/RecipeBook.luau` içinde, onaylı hali `tests/recipes.spec.luau` içinde birebir test edilir. Anahtar sıralanmış malzeme çiftidir ("Kitten+Rocket"). 45 farklı çiftin geri kalan 15'i ve aynı malzeme çiftleri komik "Gloop" sonucunu verir.
- Malzeme seti bölgeye veya dile göre değişmez; herkes aynı 10 malzemeyi ve 30 tarifi görür.
- Veri: Oyun yayınlanmadığı için store adı `PlayerData_v2` oldu. `sanitize` eski ya da bilinmeyen ID'leri sessizce atar.
- **Tarifler gizli, sadece sunucuda:**
  - `src/shared/Catalog.luau` (istemci de görür): malzeme ve sonuçların görünüm bilgileri (ikon, renk, nadirlik, dükkân fiyatı, iki malzemeli ara görsel; isimler `Strings`'te) ve keşif ödülleri.
  - `src/server/RecipeBook.luau` (sadece `ServerScriptService`): hangi çiftin hangi sonucu verdiği, satış fiyatları ve tarif kuralları. Oyuncu verisi kuralları da (`src/server/PlayerData.luau`) sunucuda.
  - İstemci sadece şunları alır: oyuncunun kendi keşifleri (anahtar → sonuç), sahip olduğu sonuçların satış fiyatları ve toplam tarif sayısı. Keşfedilmeyenler "???" kalır.
  - Bilinçli küçük sızıntılar: sonuç isimleri ve görsellerin temel malzemesi (ör. "Rainbow Jet") ipucu verir. İlk karışımdan önce rehber için yalnızca çantadaki ilk malzemenin tarif ortakları gönderilir (`guidePartners`).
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
- **Malzeme noktaları:** Sayı oyuncu sayısına göre ölçeklenir: oyuncu başına 2, en az 10, en fazla haritadaki yuva sayısı (23). Noktalar dört bölgeye sırayla dağıtılır ve her bölgede yalnızca o bölgenin malzemeleri doğar (bkz. Harita). Toplanan nokta 5 saniye sonra bölgesinden rastgele bir malzemeyle yenilenir.
- **Kazan:** Pişirme durumu oyuncu başınadır. Aynı kazanı birden fazla oyuncu aynı anda kullanabilir, ama her oyuncunun aynı anda tek bir pişirmesi olabilir. Pişme 5 saniye sürer. En az bir oyuncu pişirirken kazan daha hızlı kaynar (bkz. Oyun Hissi).
- **Dükkân (Ingredient Market):** Malzemeler coin ile alınır. Yeni oyuncu 20 coin ile başlar.
  - **Bina:** Oyuncak Pazarı'nda, kapısı meydana bakan küçük büyücü marketi: taş duvarlar, mor sivri çatı, çizgili tente, iki büyük vitrin, açık kapı ve kapı üstünde uzaktan okunan tabela.
  - **Vitrin:** Kapının iki yanındaki tezgâhlarda her malzemenin modeli ve fiyat etiketi (ikon + coin) duruyor. Yaklaşınca "Buy" istemi çıkar ve dükkân paneli o malzeme seçili açılır. Satın alma yine panelden yapılır ve sunucuda doğrulanır.
  - **Atmosfer ve satıcı:** fıçılar, çiçek saksıları, iki fener, sallanan küçük tabela ve içeride raflarla sıcak ışık (≤ 2). Tezgâhın arkasında büyücü şapkalı R15 satıcı ("Shopkeeper") arada el sallar. Ana etkileşim noktası tezgâhtır.
  - **Model:** Bina yaklaşık 110 parça (10 vitrin modeli ve satıcı dahil). `ShopStall` Studio modeli gelirse binanın yerini alır; tezgâh, vitrin ve satıcı kalır.
- **Etkileşim mesafesi:** İstemcide 12 stud. Sunucu gecikme payıyla 18 stud'a kadar kabul eder ve konumu her zaman kendi `HumanoidRootPart` kaydından okur.
- **Sonuçlar:** Pet ve Gear'lar 10 slotluk malzeme envanterinden ayrı bir koleksiyonda adet olarak tutulur. Bir tanesi kuşanılabilir: Pet omzun yanında süzülür, Gear önde tutulur (karakter başına tek Part).

## Harita ve görsel altyapı
Sanat yönü ve model listesi `docs/GORSEL.md` dosyasında.
- **Ada:** "Büyücü Çayırı" yüzen adası kodla kurulur (`src/server/MapBuilder.luau`). Tüm yerleşim verisi saf `src/shared/MapLayout.luau` modülündedir ve `tests/map.spec.luau` ile test edilir.
  - **Ölçüler:** Yarıçap 130 stud; kenarda 126 stud'da alçak ahşap çit; altında kaya; dört şelale; uzakta süzülen küçük adalar ve bulutlar.
  - **Meydan:** Kompakt (yarıçap 22). Yükseltilmiş taş meydan, mor rünler, 4 meşale ve kazan; oyuncular merkezde buluşur.
  - **Bölgeler:** Merkezden 78 stud uzakta, yarıçap 28.
    - Volkan (kuzey): DinoEgg, Rocket
    - Okyanus ve Gökkuşağı (doğu): Shark, Rainbow
    - Oyuncak Pazarı (güney): Plushie, BubbleTea, Kitten
    - Slime Laboratuvarı (batı): Slime, Squishy, Glitter
  - **Yollar ve dekor:** Meydandan her bölgeye 8 stud genişliğinde taş yol, her yolda iki fener. Bölgeler arasında mantar lamba, ağaç, kaya ve fenerden oluşan küçük korular var.
  - **Malzeme yuvaları:** Sabit yuvalar (bölge başına 6, Oyuncak Pazarı'nda 5) birbirinden en az 15 stud uzakta. Yollara ve objelere değmezler.
  - **Doğma noktası:** Güney yolunda, kazana 34 stud uzaklıkta; oyuncu kazana bakarak doğar.
  - **Test edilen kurallar:** doğma–kazan 25–45 stud, kazan–bölge 40–90 stud, her şey çitin içinde, objeler üst üste değil, yollar açık, doğma noktasından billboard görünür.
  - **Parça sayısı:** Statik yaklaşık 170 parça. Şablondaki Baseplate oyun başlarken kaldırılır.
- **Model kaydı (`src/shared/Models.luau`):**
  - **Ara görseller:** Malzeme ve sonuçlar için Studio modeli yoksa bile top gösterilmez.
    - Her malzemenin `src/shared/Shapes.luau` içinde en fazla 8 parçalık tanınabilir bir şekli var (testli). Örnekler: kedi (gövde, baş, kulak, kuyruk, göz), köpekbalığı (gövde, yüzgeç, kuyruk), gökkuşağı (3 bant ve bulutlar).
    - Sonuçlar iki malzemenin şeklini birleştirir. Pet'te ikinci malzeme küçültülüp tepeye konur, Gear'da yana. Gloop kahverengi bir slime'dır.
  - **Boyut normalizasyonu:** Malzeme 2,5, Pet 2, Gear 1,5 stud (`Models.SIZE`). Pivot bounding box'ın ortasıdır; noktalarda Anchored ve CanCollide kapalı, kuşanılınca kaynaklı.
  - **Kullanıldığı yerler:** malzeme noktaları, kazana uçan malzeme, sonuç gösterisi, kuşanılan eşya.
  - **Canlılık:** Noktalardaki malzemeler istemcide süzülür ve döner (`Client.IngredientBob`). Altlarında malzeme renginde yarı saydam bir halka var.
  - Malzeme, sonuç ve harita objesi görselleri önce `ReplicatedStorage.Assets.Models[ID]` içinde aranır; yoksa basit Part görseline dönülür.
  - Modeller en büyük kenarı hedef boyuta gelecek şekilde ölçeklenir (`Fit`, testli) ve tabanı zemine oturtulur.
  - Kazan, dükkân ve pano modeli gelirse, eski Part görünmez hale gelir ama etkileşim ve mesafe kontrolü için yerinde kalır.
- **Işık (`default.project.json`):** Future, ClockTime 14, Atmosphere (mor-mavi pus), Bloom (0.3 / 2; parlaklık kuralları GORSEL.md §5), ColorCorrection (Saturation 0.15, Contrast 0.05), SunRays (hafif), Sky. Lighting'i kod yönetir: Studio'da eklenen Lighting çocuklarını Rojo siler. Pastel gökyüzü dokusu için Sky'a sonradan bir skybox atanabilir.
- **Rojo:** `Workspace`, `ReplicatedStorage` ve `ReplicatedStorage.Assets(.Models)` için `$ignoreUnknownInstances: true`; Studio'da eklenen modeller silinmez.

## Dil desteği
- Oyuncuya görünen tüm metinler `src/shared/Strings.luau` içinde anahtarlarla durur: varsayılan `en`, ek olarak `tr`. Malzeme, sonuç ve bölge adları da buradadır (`ingredient.<id>`, `result.<id>`, `zone.<id>`).
- İstemci dili `LocalizationService.RobloxLocaleId` ile seçer (`src/client/L.luau`). Desteklenmeyen dil `en`'e düşer; eksik çeviri de `en`'e düşer.
- Sunucu metin değil kod gönderir: bildirim kodları, `{kind, player, resultId}` duyuruları. Dünya etiketlerine `TextKey` niteliği koyar; her istemci kendi dilinde doldurur. Kick mesajları `Player.LocaleId` ile seçilir.
- Metinler tam cümledir; parçalar birleştirilmez, böylece Roblox otomatik çevirisi diğer dillerde çalışabilir.
- Testler (`tests/strings.spec.luau`):
  - Her anahtar `en` ve `tr`'de var.
  - Dil seçimi ve geri düşme çalışıyor; parametreler doğru doluyor.
  - Koddaki her anahtar tanımlı.
  - İstemci kodunda sabit cümle yok.

## Arayüz (istemci)
- **Ölçekleme:** Tasarım 800x450 "tasarım pikseli" üzerine yapıldı. `UIScale` ekran boyutuna göre 0.7–1.6 arasında ölçekler. Butonlar en az 40 tasarım pikseli yüksekliğinde (dokunmatik).
- **Ekran yerleşimi:**
  - Coin sayacı sol kenarda, ekran yüksekliğinin ~%38’inde. Ekranın üst ~%20’si boş tutulur (`BILLBOARD_CLEAR`): başlangıç noktasından ve kazandan bakınca keşif panosu orada görünür. İlk dakika rehberi ve duyurular panonun hemen altında, ortada.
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
- **Sesler (G10j):** Tam ses haritası `docs/SES.md` dosyasında; kod tarafı `src/shared/SoundCatalog.luau` (saf, testli) ve `src/client/Sfx.luau`.
  - **İmza sesleri:** Her malzemenin kendi imza sesi var; toplarken, kazana düşerken ve açılışta çalar. Nadirlik vuruşları kademeli: Common çan, Rare arpej, Epic fanfar ve "vaaay". Gloop komik bir "blorp".
  - **Gruplar:** Music, SFX, UI ve Ambience. Her grubun ses seviyesi ⚙️ Ayarlar panelinden değiştirilir ve oyuncu verisinde saklanır. Master grupta compressor var.
  - **Tekrar yorgunluğu:** Her çalışta perde ±%5 değişir, varyasyonlar rastgele seçilir ve her anahtarın bekleme süresi var.
  - **Bölge ambiyansı:** Gökyüzü ağırlıklarıyla birlikte geçiş yapar. Meydan müziği sinematik sırasında kısılır.
  - **Başka oyuncular:** Başkalarının karıştırmaları kazandan 3D duyulur; bir Epic fanfarı haritanın her yerinden kısık duyulur.
  - **Titreşim:** Rare ve Epic açılışında, destekleniyorsa titreşim olur.
  - **ID'ler:** Boş ID sessizce atlanır. "(geçici)" olanlar yerleşik test sesleridir; ID'leri kullanıcı seçecek.
- **İlk 30 saniye:**
  - **Rehber:** Üstte `1/3 Grab 2 ingredients → 2/3 Go to the cauldron → 3/3 Mix!` yazar. İlk karışım başlayınca kaybolur.
  - **Parlayan iz (Beam):** 1. adımda en yakın malzemeye gider. Çantada tek malzeme varsa, sunucunun gönderdiği ipucuna (`guidePartners`) göre onunla tarif oluşturan en yakın malzemeyi tercih eder. 2. adımda kazana gider.
  - **Beginner's luck:** Oyuncunun ilk karışımı tarif değilse (Gloop olacaksa), sunucu onu ilk malzemeyi içeren gerçek bir tarife çevirir. Keşif Defteri o tarifin gerçek malzemelerini kaydeder; ekranda "🍀 Beginner's luck!" yazar. Bu sadece bir kez olur.
- **Netlik:**
  - Malzeme noktalarının üstünde büyük emoji ikonları var (🐱🚀🍕🌋👻🛹🧊⚡🟢🍌, `IngredientInfo.icon`); uzaktan görünür.
  - İsim etiketi sadece 22 stud içinde ve ikonun üstünde görünür. Noktalar en az 5 stud aralıklıdır; isimler yalnızca yakında göründüğü için etiketler üst üste binmez.

## Sonuç açılışı (G10e)
- **Merak anı:** Patlamadan sonra sonuç kazanın üstündeki ışıklı küçük kaidede önce 0,6 sn siyah siluet ve büyük "?" olarak görünür. Siluetin kenarındaki hafif hale nadirlik rengindedir.
- **Açılış:** Sonra renkli haline geçer: ölçek zıplaması ve sonuç kartında harf harf yazılan isim.
- **Gösterim:** Yaklaşık 3 sn yavaşça döner, sonra oyuncunun yanına (Pet) ya da eline (Gear) uçar.
- **Keşif Kitabı:** Keşfedilmemiş sonuçlar siyah siluet olarak görünür; adları "???" kalır. Bulunanlar renkli küçük 3D resimle görünür. Sonuçların görünüşü zaten paylaşılan katalogda; gizli olan, hangi çiftin hangi sonucu verdiği.
- **Parlaklık:**
  - Konfeti renkli ve az: 30 parçacık, LightEmission 0,2. Flaş tek parçacıklı.
  - Kazan ışığı en fazla 2.
  - Ekran flaşı yerel bir ColorCorrection ile en fazla +0,08 parlaklık ve 0,2 sn.

## Mix Bilgisayarı ve sinematik kamera (G10f)
- **Mix Bilgisayarı:** Kazanın önünde, doğma noktasına bakan sevimli bir konsol: "MIX" ekranı, yanıp sönen üç buton ve bir anten. Kazana iki boruyla bağlı.
  - Karıştırma artık burada yapılır. "Karıştır / Mix" istemi (E veya dokunma) paneli açar; bilgisayara 10 stud'dan yakınken panel kendiliğinden de açılır. Sunucu mesafeyi bilgisayara göre doğrular.
  - `[ikon] + [ikon] = ❓ MIX!` paneli değişmedi, sadece yeri değişti.
- **Akış:** Mix'e basınca ekran yanıp söner, iki malzeme borulardan kazana akar, kazan kaynar ve geri sayım başlar.
- **Sinematik kamera:**
  - Sonuç gelince kamera `MapLayout.CINEMATIC_CAMERA` açısına süzülür: önde kazan ve kaidedeki sonuç, arkada dev billboard. Yeni keşifte billboard'da oyuncunun avatarı ve adı görünür.
  - Açı: kamera yüksekten bakar, `{10, 24, 26}` → `{0, 13, −14}`. Böylece sonuç billboard'un altında kalır, avatarı örtmez.
  - Süre: ilk 3 karıştırmada yaklaşık 3 sn, sonrasında 1,5 sn (ayrıca 0,6 sn siluet).
  - Dokunma, tıklama veya tuşla atlanır.
  - Sadece o oyuncunun kamerasıdır. Kadraj ve görüş çizgisi Lune ile test ediliyor.

## Bölge gökyüzleri (G10i)
- **Temalar:** Her bölgenin kendi gökyüzü teması var; değerler `src/shared/ZoneSky.luau` içinde.
  - Meydan: nötr öğleden sonra.
  - Volkan: turuncu-pembe gün batımı ve pus.
  - Okyanus: berrak mavi, kabarık bulutlar.
  - Slime Lab: mor-yeşil alacakaranlık (saat 17,8, güneş henüz batmamış; koyu zemin okunur kalır).
  - Oyuncak Pazarı: pamuk şeker pembe-şeftali.
- **Geçiş:** İstemci her 0,25 sn'de oyuncunun konumuna göre ağırlıkları hesaplar. Bölge yarıçapının dışında 14 stud boyunca iki tema karışır. Atmosphere, ColorCorrection, Clouds ve ClockTime 1,5 sn'de yumuşakça geçer. Ağırlık 0,08'den az değişirse yeni geçiş başlamaz (histerezis).
- **Sınırlar:**
  - Sadece renk, pus ve gün saati değişir. Lighting.Brightness ve Bloom hiç değişmez (G8).
  - Testlerdeki sınırlar: Density ≤ 0,4, Saturation ≤ 0,25, saat 12–18,5.
- **Sinematik:** Sinematik kamera sırasında meydan teması kullanılır.
- **Gökyüzü işaretleri:** Toplam yaklaşık 46 parça ve hiçbiri çarpışmaz:
  - Okyanus: denizde dev gökkuşağı kemeri.
  - Volkan: lav havuzunun üstünde yavaş duman sütunu ve saniyede 3 kıvılcım.
  - Slime Lab: dalgalanan yeşil-mor aurora şeritleri.
  - Oyuncak Pazarı: inip çıkan çizgili sıcak hava balonu.

## Gizemli Yumurta avı (G10k)
- **Kapsam:** Sadece ilk kez keşfedilen Rare ve Epic sonuçlar, oyuncunun ilk karıştırması hariç (öğretici akış bozulmasın).
- **Uçuş:** Patlamadan sonra yumurta, nadirlik renginde (Rare mavi, Epic mor) ışık iziyle uçar. Malzemelerinden birinin bölgesindeki 5 saklanma noktasından birine iner.
  - Billboard'da "??? keşfedildi… [oyuncu] arıyor!" yazar.
  - Ekranda "Yumurtan X bölgesine uçtu!" yazar.
- **İpuçları (sadece sahibine):**
  - Uzaktan görünen yarı saydam ışık sütunu.
  - Yaklaştıkça sıklaşan ve tizleşen "bip" sesi; çok yakında hafif titreşim.
  - Yumurta ekran dışındayken ekran kenarında ok.
  - 60 sn sonra daha belirgin bir sütun ve oyuncudan yumurtaya bir iz.
- **Kırma:**
  - "Kır!" istemi (E veya dokunma); 3 vuruşta kırılır. Her vuruşta çatlak büyür, yumurta sallanır ve ses çıkar.
  - Kırılınca açılış yumurtanın yerinde olur: siluet, renk, isim. Ardından billboard, duyuru ve "Hemen giy!" butonlu sonuç kartı gelir.
- **Başka oyuncular:** Yumurtayı "[isim] adlı oyuncunun Epic yumurtası" etiketiyle görür ama kıramaz.
- **Sunucu otoritesi:**
  - Konumu ve içeriği sunucu belirler; istemci sadece konumu ve nadirliği alır, içerik kırılınca gönderilir.
  - Kırma isteğinde sahiplik, mesafe ve hız sınırı (BreakEgg 3/sn) kontrol edilir.
- **Kalıcılık:**
  - Bekleyen yumurta (sonuç, tarif, bölge, nokta, zaman) profilde saklanır.
  - Tekrar girişte yumurta yeniden düşer (nokta doluysa aynı bölgede boş bir noktaya); 10 dakikadan eskiyse kendiliğinden açılır.
  - 10 dakika içinde bulunmazsa oturum sırasında da kendiliğinden açılır; kimse karıştıramadan takılı kalmaz.
  - İki oyuncunun yumurtası boş nokta varken aynı noktaya düşmez.
  - Ödül ve keşif sadece kırılınca verilir (çift ödül yok, testli).
- **Sınır:** Aynı anda en fazla 1 yumurta olur; o sırada karıştırma paneli "Önce yumurtanı kır!" der.

## Veri (ProfileStore)
- **Alanlar:** coins, inventory (malzeme listesi), collection (sonuç → adet), equipped, discovered (tarif anahtarı → true), stats (totalMixes, discoveries, gloops, coinsEarned), pendingBrew.
- **Pişirme kaybolmaz:** Pişirme başlarken malzemeler düşülür ve `pendingBrew` kaydedilir; ikisi aynı adımda olur. Oyuncu pişirme sırasında çıkarsa ya da sunucu kapanırsa, sonuç son kayıttan hemen önce (`OnLastSave`) anında verilir ve kaydedilir. Sunucu çökerse yarım pişirme bir sonraki girişte tamamlanır.
- **Yükleme:** Yüklenen veri `PlayerData.sanitize` ile onarılır (geçersiz malzeme, negatif coin vb. düzeltilir).
- **Studio:** Varsayılan olarak sahte (mock) DataStore kullanılır. Gerçek DataStore için `ServerScriptService`'e `UseRealDataStore = true` niteliği eklenir ve "Enable Studio Access to API Services" açılır.

## Güvenlik (sunucu)
- **Hız sınırı:** Her RemoteEvent'in oyuncu başına bir sınırı var (token bucket, değerler `Config.RateLimits` içinde). Sınırı aşan istekler atılır, uyarı en fazla 10 saniyede bir loglanır.
- **Doğrulama:** Tüm girdiler tür ve aralık kontrolünden geçer. Oyun kuralları saf `PlayerData` modülündedir ve Lune ile test edilir.

## Butik ve satışlar (G12, 2026-12-05)
Kurallar: CLAUDE.md, "Para kazanma kuralları" ve "Satın almalar". Hiçbir ürün şansa dayalı değil; her ürünün ne verdiği önceden ve tam olarak yazılı.

**Yuvalar (`Shared.Slots`)**

| Yuva | Simge | Nereden gelir |
|---|---|---|
| Şapka (Hat) | 🎩 | Butik: Robux, coin ya da başarı |
| Sırt (Back, pelerin) | 🦸 | Butik: Robux, coin ya da başarı |
| Aura | ✨ | Butik: Robux, coin ya da başarı |
| İz (Trail) | 💨 | Butik: Robux, coin ya da başarı |
| Mix Efekti (MixEffect) | 💥 | Butik: Robux, coin ya da başarı |
| Takipçi (Follower) | 🐾 | Sadece mix ile bulunan Pet'ler; parayla alınamaz |
| El (Hand) | 🤚 | Sadece mix ile bulunan Gear'lar; parayla alınamaz |

- Kayıtta `wearing[yuva] = eşya` tutuluyor. Eski tek `equipped` alanı yüklenirken Takipçi ya da El yuvasına taşınıyor.
- Sunucu giydirirken iki şeyi doğruluyor: eşyanın oyuncuya ait olması ve yuvaya uyması.

**Ürünler (`Shared.Products`: tek tablo, saf veri)**
- **Robux setleri:** Galaksi, Gökkuşağı ve Slime. Her sette 5 parça: Şapka 29, İz 39, Pelerin 49, Aura 69, Mix Efekti 79 Robux.
  - Tek tek toplam 265 Robux; tam set 179 Robux. Ekranda "265 yerine 179" diye açıkça yazılıyor.
  - Tam set sadece setten hiçbir parçası olmayan oyuncuya satılıyor. Böylece kimse sahip olduğu parçaya yeniden para vermiyor. Bir parçası olan oyuncuya "kalan parçaları tek tek al" deniyor.
  - Setin 5 parçasını birden giyen oyuncuda parçalar uyumlu parlıyor (sadece görsel).
- **Coin ürünleri (ücretsiz oyuncu için):** 9 sade ürün, 500–3000 coin. Düz renkli, efektsiz; her yuvadan en az bir tane.
- **Başarı ödülleri (parayla alınamaz):** Butikte kilitli görünüyor ve nasıl kazanılacağı yazıyor.
  - Kâşif Tacı: bütün tarifler. Sayı katalogdan geliyor, şu an 40.
  - Epic Aurası: bütün Epic sonuçlar, şu an 8.
  - Yumurta Avcısı İzi: 10 yumurta kırmak.
- **Hızlı Kazan:** Game Pass, 99 Robux. Mix süresi yarıya iniyor.
- **Malzeme Paketi:** Developer Product, 25 Robux, tekrar alınabilir. Her dükkân malzemesinden 1 adet (10 adet).
  - Çantaya sığmayanlar `stash` listesine giriyor ve çantada yer açıldıkça sırayla geliyor. Panelde bu açıkça yazılı.
- **Robux ürün ID'leri:** `Config.ProductIds` ve `Config.GamePassIds` içinde. ID boşken (0) düğme "Yakında" görünüyor ve satın alma denenmiyor. Oluşturulacak ürünlerin listesi `docs/URUNLER.md`'de.

**Satın alma (sunucu)**
- **Developer Product (`ProcessReceipt`):**
  - İşlenen `PurchaseId`'ler profilde son 50 kayıtlık bir listede tutuluyor.
  - Aynı makbuz ikinci kez gelirse ödül tekrar verilmiyor.
  - `PurchaseGranted` sadece profil, o `PurchaseId` ile birlikte DataStore'a kaydedildikten sonra dönüyor.
  - Oyuncu sunucuda değilse ya da verisi yüklü değilse `NotProcessedYet` dönüyor.
- **Game Pass:** `PromptGamePassPurchaseFinished` ile o oturumda anında açılıyor. Profildeki bayrak yalnızca `UserOwnsGamePassAsync` (pcall) cevabına göre yazılıyor ve siliniyor; iade edilen pass kalıcı kalmıyor.
- **Bayat ekrana karşı:** Satın alma penceresi açıkken bütün Robux düğmeleri kilitli. Hiçbir şey vermeyen ödeme (sahip olunan parça) loglanıyor.
- **Satılmış ID'ler:** Bir Robux ürününün ID'si (Products anahtarı) asla silinmez ya da yeniden adlandırılmaz; yoksa sanitize, parası ödenmiş eşyayı siler.
- **Coin ile alma:** Sadece sunucuda; bakiye, fiyat türü ve "zaten sahip mi" kontrolleriyle.
- **Butik paneli:**
  - Satın alma düğmeleri sadece butik panelinde. Oyun sırasında açılır pencereyle satış teklifi yok.
  - Sahte indirim, geri sayım, "son 2 tane" ya da dönen günlük dükkân yok.
  - "Dene" ve "Satın Al" düğmeleri yan yana durmuyor.
  - Coin ile almadan önce onay soruluyor.

**Görünüm**
- **Mix Efekti:** Kazan patlamasına eşyanın renkleriyle ek bir parçacık patlaması ekliyor (`Effects.mixBurst`). Karıştıranın kendisi ve diğer oyuncular görüyor (`BrewResult` ve `MixNearby` içinde `mixEffect`). Kazandan 60 stud uzaktaysan daha az parçacık. G8 sınırında: LightEmission ≤ 0,5, beyaz flaş yok.
- **Kozmetiklerin yapımı:** `Shared.CosmeticLooks` (saf, testli) her eşyanın görünüşünü veri olarak tutuyor; `Shared.Cosmetics` bunu karaktere kuruyor. Mesh yok, sadece basit parçalar, parçacık ve iz: yüklenemeyen bir şey olmuyor. Parçalar ağırlıksız, çarpışmasız ve kaynaklı; karakterin hareketini değiştirmiyor. Gerçek kozmetikleri sunucu kuruyor (herkes görüyor).
- **Mobil hafiflik (`Client.CosmeticLod`, saniyede bir):**
  - 60 stud'dan uzaktaki oyuncuların aura parçacıkları dörtte birine iniyor, izleri kapanıyor.
  - Ayarlardaki "Efektleri azalt" (kayıtlı) bütün auraları (kendininki dahil) kısıyor, başka oyuncuların izlerini kapatıyor ve Mix Efekti patlamasını küçültüyor. Tanıtım turu da bu ayarla oynuyor.
- **Karakter ekranı (`Client.BoutiqueView`, sol ortadaki "🧍 Ben" düğmesi):**
  - Ortada dönen bir 3D önizleme var, çevresinde 7 yuva, altta eşya şeridi. Önizleme bir ViewportFrame olduğu için parçacık ve izler orada görünmüyor; eşyanın renkleri görünüyor.
  - Şerit: sahip olunan butik eşyaları, sonra Pet'ler, sonra Gear'lar (Gloop yok). Kural `Shared.BoutiqueCards`'ta, testli.
  - Dolu bir yuvaya dokununca "Çıkar" düğmesi çıkıyor.
  - Bir kart sürüklenince uyan yuvalar parlıyor, uymayanlar soluklaşıyor. Kart yuvaya yaklaşınca mıknatıs gibi çekiliyor; bırakınca "pop" sesi ve parıltı var. Yanlış yuvaya bırakılan kart sallanıp geri dönüyor.
  - Dokunmatik ekranda ikinci yol: karta dokun, uyan yuvalar parlasın, sonra yuvaya dokun.
- **Deneme:** Butikteki her kartın üstünde "Dene" düğmesi var. Ürün 20 saniye boyunca oyuncunun kendi karakterinde görünüyor (sadece onun ekranında; "TryOn" klasörü). Üstte "Deneniyor: satın alınmadı" yazısı ve "Denemeyi bitir" düğmesi var. Karakter ekranı açıksa önizleme de denenen eşyayla gösteriliyor. Mix Efekti denenince kazanda o patlama bir kez oynuyor. Ürün satın alınınca deneme kendiliğinden bitiyor.
- **Fiziksel butik (`MapBuilder.buildBoutique`, yeri `MapLayout.getBoutique`):** Pazar yolunun yanında, oyuncu doğma noktasının solunda, önü yola dönük açık bir stand. 62 parça (sınır 150), Neon yok.
  - Arka duvar önünde 3 manken, her biri bir Robux setini giyiyor; üstünde set adı, önünde yeşil "179 R$" etiketi.
  - İki yanda reyon: coin eşyaları, altın renkli coin etiketleri. Coin ve Robux etiketlerinin renkleri farklı.
  - Ön sol köşede ayna: "Dene" ProximityPrompt'u butik panelini açıyor. Mankenler de paneli (Ekstralar sekmesi, setler) açıyor. Haritada hiçbir şey tek tuşla satmıyor.
  - Tente, çatı ve tabela çarpışmasız (zıplama erişiminin üstünde): katıyken motor testi içeride yol bulamadı ve kamera içeri itiliyordu. Açı 26°: daha azı bir yumurta noktasıyla çakışıyor.
  - Manken set etiketleri dürüst: ürün yokken "Yakında", sonra her oyuncuya kendi durumu (fiyat / Sahipsin / Parça parça).
  - Motor testi butiğin parça sayısını, aynayı, 3 mankeni ve aynaya ve içeriye yolu kontrol ediyor.
- **Butik paneli (`Client.BoutiqueView`):** Her satılan yuva için bir sekme ve "Ekstralar" (Hızlı Kazan, Malzeme Paketi, 3 set).
  - Kart: renk, ad, fiyat (coin altın, Robux yeşil), durum. Sahip olunan eşyada "✔ Sahipsin" ve "Giy"/"Çıkar". Başarı eşyasında kilit, nasıl kazanılacağı ve ilerleme ("12/40"). ID'si olmayan Robux üründe soluk "Yakında" düğmesi.
  - "Dene" kartın sağ üst köşesinde, "Satın Al" kartın en altında.
  - Coin alımı onay penceresiyle: "Evet, al" sol altta, "Şimdi değil" sağ altta.
  - Set kartı: hiç parçası yoksa "Tam set: 265 R$ yerine 179 R$" (gerçek toplam), bir kısmı varsa "kalanları tek tek al", hepsi varsa "Setin tamamı sende!".

## Para kazanma: ilk plan (MVP; yerini yukarıdaki "Butik ve satışlar" aldı)
- Game Pass: "Fast Cauldron" (2x hızlı pişme). Artık "Hızlı Kazan".
- Developer Product: "Ingredient Pack" (içeriği sabit ve önceden belli, şansa dayalı değil). Artık "Malzeme Paketi".
- Ücretsiz oyuncu her tarifi keşfedebilir; para sadece hızlandırır.

## Müzik ve ortam (G16a)
- **Ana tema:** Do pentatonik, 112 BPM, 16 ölçü; her bölgenin kendi enstrümanlı versiyonu var (Okyanus meydanınkini çalar). Bölge değişince bir sonraki ölçü başında, aynı konumdan 1,5 sn çapraz geçiş yapılır; melodi kopmaz (`SoundCatalog.MUSIC`, `Sfx.setMusicZone`).
- Ayarlarda üç kaydırıcı var: Müzik (varsayılan %60), Ortam ve Efektler. Gösteri sırasında müzik ve ortam kısılır.
- **Ortamlar:** Kütüphaneden gerçek kayıtlar: meydanda kuşlar, kazanın üstünde 3B fokurtu, Slime Lab'da jöle, Volkan'da yumuşak lav, Oyuncak Pazarı'nda uzaktan çocuk sesi. Hepsi müzikten en az 6 dB kısık (test). Kimlikler `docs/SES.md` dosyasında.
- Müzik dosyaları yüklenene kadar müzik sessiz; boş anahtar hata vermez.

## İlerleme (G16)
Amaç: Oyuncu her an "sıradaki ne?" sorusunun cevabını görsün, ilk dakikalarda bunalmasın, geri gelmek için sebebi olsun. Kurallar saf `Shared.Progression` (bölgeler, XP, seviye, geliştirmeler) ve sunucuya özel `Server.Goals` (hedefler; tarifleri bildiği için sunucuda) modüllerinde, testli.

**Bölge kilitleri**
- Başlangıçta Oyuncak Pazarı (Kitten, Plushie, BubbleTea) ve meydan açık.
- **İki yol (G16b akış ayarı):** Bölge "X keşif **veya** Mixer Seviyesi Y" ile açılıyor, hangisi önce gelirse: Slime Lab 2 keşif / Seviye 2, Okyanus 4 / Seviye 4, Volkan 9 / Seviye 6. Tarif bulamayan çocuk da her mix'ten XP alıp sonunda kapıyı açar. Kilitler Robux ile açılmaz (test).
- **Süreye göre eşik:** Yeni oyuncu simülasyonunda (`tests/ProgressSim.luau`, 100 oyuncu) ilk oturumun medyanı: Slime Lab 1,3 dk, Okyanus 6,0 dk, Volkan 18,0 dk. Hedefler 1–2 / 6–8 / 15–20 dk; Okyanus için tam sayı eşiklerde 4 keşif ~6 dk, 5 keşif ~8,6 dk veriyor, 4 seçildi. Test aralıkları denetliyor.
- Her eşik, o ana kadar açık malzemelerle bulunabilen tarif sayısından küçük ya da eşit (test). İlk kilit, yeni oyuncu simülasyonunda 3 dakikadan önce açılıyor (varsayımlar testte).
- **İlk kilit yardımı:** Oyuncak Pazarı'nda normal malzemelerle sadece 2 tarif var. Bu yüzden Slime Lab açılana kadar bir Gloop ya da zaten bilinen bir sonuç, açık malzemelerle yapılan yeni bir tarife dönüşüyor ("başlangıç şansı"nın devamı). İlk kilit en geç ikinci karışımda açılıyor.
- Kilit kişiye özel. Kilitli bölgenin çevresinde istemcide çizilen bir halka var (`Shared.ZoneGates`): 16 parça, alçak ahşap çit ve 22 stud yüksekliğinde yarı saydam ForceField duvar. Yol ağzında tabelalı bir kapı var. Kapı kanatları yarı saydam cam; bölge, ışıkları ve malzemeleri ardından görünüyor.
- **Tabela (3 satır):** "🔒 Okyanus: 2/4 🔍 · ya da Seviye 4", "Seviye 3/4" ve ipucu: "İpucu: Kitten ile bir şey dene!". İpucu sunucudan gelir (`PlayerData.discoveryHint`): açık malzemelerle yapılabilen, henüz bulunmamış kalıcı bir tarifin tek malzemesi. Tarifin çifti asla söylenmez.
- **Misafir girişi:** Kilidi açık bir Roblox arkadaşının ya da sunucuya peşinden geldiğin oyuncunun (`FollowUserId`) 30 stud yakınındaysan o bölgenin kapısı sana da açılır (`Shared.GuestEntry`, `Server.GuestService`, yarım saniyede bir, oyuncu niteliği `GuestZones`). Misafirlik arkadaş 45 stud uzaklaşınca biter; içerideysen kapı seni dışarı bırakır. Misafir gezer ama toplayamaz, alamaz, mix yapamaz: sunucunun malzeme kontrolleri aynen geçerli, toplamaya çalışınca "Burada misafirsin: kendi kilidini açınca toplayıp mix yapabilirsin!" der. Roblox'ta oyun içi "takip" listesi olmadığı için takip, sunucuya o oyuncunun peşinden girmek demek.
- Motor testi 72 yönde yürüyerek ve zıplayarak geçilemediğini, dışarıdaki zeminden duvarın üstüne zıplanamadığını ve tabelanın meydandan göründüğünü doğruluyor.
- Asıl kural sunucuda: kilitli bölgeden malzeme ve gizli element toplanamaz, kilitli malzeme dükkândan alınamaz. Mystery Egg sadece açık bölgelere düşer. Kilitli bölgede kalmış eski bir yumurta girişte kendiliğinden açılır.
- Malzeme Paketi (Robux) açıklamasında yazdığı gibi her malzemeden 1 tane vermeye devam ediyor; kilitli bölgelerin malzemeleri de buna dahil. Paketteki kilitli malzemelerle yapılan keşifler eşiğe sayılır; yani paket bölge açılışını hızlandırabilir ama tek başına bölge açmaz. Bu sadece hız kazandırır, kurallara uygundur.
- Açılış anı: kamera kapıya döner, kapı açılır, konfeti ve ton setinden yükselen akor. Billboard'da "X, Volkan'ı açtı!".
- Eski oyuncular: Kayıt yüklenince keşif sayısının yettiği bütün bölgeler sessizce açılıyor; kimse bir şey kaybetmiyor.

**Mixer Seviyesi (1–30)**
- XP: karıştırma 5, yeni keşif 40, yumurta kırma 25, hedef tamamlama 30.
- Eğri: seviye L için gereken toplam XP ≈ 150·(L−1)^1,4. Testteki oyuncu modeline göre seviye 5 medyanda 14,8 dakikada, seviye 10 ise 59,8 dakikada geliyor. Seviye 30 uzun vadeli.
- Ekranın üstünde ince XP çubuğu ve seviye var. Karakterin başında küçük seviye rozeti.
- Seviye ödülleri: her seviyede coin (20 × seviye). Bazı coin kozmetikleri seviyeyle açılıyor. Unvanlar: Çırak Büyücü (1), Kazan Ustası (10), Usta Simyacı (20), Efsane Karıştırıcı (30).
- Seviye atlama anı: kısa parıltı ve ton setinden ses.
- Sesler ton setinin mevcut anahtarlarından: kilit açılışı `rarity.Rare` + `discovery.reward`, seviye `rarity.Rare`, hedef `coin.small`. Yeni ses kimliği gerekmedi.
- Bazı coin kozmetikleri seviyeyle açılıyor: StrawHat 3, SkyCape 4, PinkTrail 5, SoftAura 6, BubbleMix 8, StarHat 10. Butikte fiyat görünüyor, düğmede "🔒 Seviye N" yazıyor.

**Hedef paneli**
- Ekranın kenarında her zaman 3 kısa hedef (ikon, kısa metin, ilerleme). Biri bitince ödül (coin + 30 XP) ve yerine yenisi geliyor.
- Hedef coin'leri hedefe göre 5–50 arası. Malzeme satın alarak tamamlanabilen hedefler (karıştır, sat, Rare/Epic bul), satın alıp satmanın kaybettirdiğinden az öder. Bir al-karıştır-sat turu aynı anda karıştır, sat ve nadirlik hedeflerini ilerlettiği için bu üçünün tur başına ödülleri TOPLAMI kayıptan az olmalı (G16b: mix3 6, sell2 4, rare1 4, epic1 8). Böylece coin döngüsü oluşmaz (ekonomi testi). Süresi dolup kendiliğinden açılan yumurta da yumurta hedefini sayar (bilinçli: yumurta zaten oyuncunun).
- Hedefler oyuncunun durumuna göre seçiliyor ve her zaman yapılabilir: kilitli malzeme gerektiren hedef verilmiyor. Yeni oyuncuya ilk adımlar, kilide yakın olana bölge açma öneriliyor.
- Mobilde katlanabilir; ilk 10 dakika açık.

**Kazan geliştirmeleri (coin)**
- Hızlı Karıştırma, 3 kademe: süre ×0,9 / ×0,8 / ×0,7. Hızlı Kazan pass'i olan oyuncu bunu alamaz (pass zaten en kısa süreyi veriyor, sunucu da reddeder; panelde "zaten en hızlı" yazar).
- Büyük Çanta, 2 kademe: +2 / +4 yuva (10 → 14).
- Hızlı Kazan Game Pass'iyle birlikte süre en fazla yarıya iniyor.
- Fiyatlar ekonomi testinde; sonsuz coin döngüsü yok.

**Oyun sonu: Shiny**
- Bütün tarifleri bulan oyuncu, bilinen bir tarifi karıştırınca %10 ihtimalle o sonucun Shiny'sini buluyor: parlak renk ve küçük parıltı.
- Keşif Defteri'nde ayrı "Shiny" sekmesi var.
- Şans sadece ücretsiz oyun içi karıştırmada; Robux ile şans satılmıyor.

**Veri ve ölçüm**
- Profil: `progress = { xp, level, unlockedZones, goals, upgrades, shinyFound }`. Sanitize ve göç testli.
- Onboarding hunisine eklenen adımlar: "ilk kilit açıldı", "seviye 5", "seviye 10".

## Ses kimliği (G14d)
- Bütün tonlu sesler tek aileden ve tek tondan: Do majör pentatonik. Perdeleri hiç değişmiyor. Yumurta kırma 3 adım (yükselen notalar).
- SFX ve UI aynı reverb + EQ zincirinden geçiyor; ortam geçmiyor. Ayrıntı `docs/SES.md` → "Ses kimliği".

## Ses dengesi (G14c)
- Kurallar `Shared.SoundMixer`'da (saf, testli); ayrıntı `docs/SES.md` → "Ses dengesi".
- **Öncelik ve sınır:** Aynı anda en fazla 12 ses. Sıra: nadirlik > mix/ödül > ekipman > malzeme > UI > ortam. Sınır dolunca en önemsiz ses kesilir.
- **Kazanç:** Her ses anahtarının ölçüme dayalı bir `gain` çarpanı var. Studio'daki ölçüm aracı (`workspace:SetAttribute("MeasureSounds", true)`) bu çarpanı öneriyor; `docs/SES_SEVIYELERI.md`.
- **Ortam:** Tek bölge ortamı, 2B, 1,5 sn çapraz geçiş. Döngü rastgele noktadan başlıyor, melodili ortam yarım seviyede.
- **Ekipman:** Sadece oyuncunun kendi eylemi ses çıkarıyor. Aura ve pelerin sessiz; iz koşmaya başlarken kısık bir "vınn" (en az 3 sn arayla). Mix Efekti patlama sesinin yerini alıyor. Satın almada tek "ka-ching".

## Dönen billboard (G12f)
- **Sayfalar:** Pano kayarak sayfa değiştiriyor. Süreler okunabilsin diye sayfaya göre değişiyor: mixler 10 sn, keşif / en çok keşfeden / sayaç 7 sn, slogan 5 sn. Boş sayfa atlanıyor; slogan her zaman var.
  1. Son ilk keşif (G10b görünümü ve son keşifler listesi).
  2. Son 3 mix: "Ayşe: Kitten + Rocket = Astro Kitty".
     - Gloop komik bir yüzle gösteriliyor ("Hay aksi!").
     - İlk keşif ⭐ ve "YENİ!" ile işaretleniyor.
     - Okunurluk için sayfada 2 mix, her biri iki satır ("A + B" / "= Sonuç"). Uzun adlar 12 karakterde "…" ile kısalıyor.
     - Diğer sonuçlar kendi simgesiyle gösteriliyor.
  3. "MIX ANYTHING!" ve sırayla değişen çağrılar ("30 gizli tarif seni bekliyor", "Kazana iki şey at!", "İlk bulan sen ol!").
  4. Bu sunucudaki en çok keşfeden 3 kişi.
  5. Sayaç: "Bu sunucuda bugüne kadar {n} mix, {k}/30 tarif bulundu".
     - k, bu sunucuda herhangi birinin bulduğu farklı tariflerin sayısı.
- **Öncelikli olaylar:** Yeni ilk keşif ve yumurta avı ("??? keşfedildi… arıyor!") döngüyü hemen kesiyor.
  - Böylece bulan oyuncunun sinematiği (G10f) sırasında panoda görünüyorlar.
  - Her olay en az 4 sn kalıyor. Kuyrukta en fazla 5 olay tutuluyor (eskiler düşüyor). Sonra döngü sürüyor.
- **Veri ve dil:** Sunucu sadece olay verisi gönderiyor (ad, id, sayılar). Yazıları her istemci kendi dilinde kuruyor (`Shared.BillboardPages`).
  - Oyuncu adları `DisplayName`, TextFilter'dan geçmiş hâliyle.
  - Mix güncellemeleri saniyede en fazla 2 kez gidiyor; aradakiler birleşiyor.

## İlk yayın vitrini (G12e)
- Robux ile sadece 8 ürün satılıyor: Galaxy'nin 5 parçası, Galaxy tam seti, Hızlı Kazan (Game Pass) ve Malzeme Paketi.
- Her ürünün `active` alanı var. Rainbow ve Slime setleri `active = false`: butikte, mankenlerde ve karakter ekranında hiç görünmüyorlar ("yakında" yazısı da yok).
- Coin ürünleri ve başarı ödülleri her zaman aktif.
- Sunucu, aktif olmayan ürünün coin ile alınmasını reddediyor. Önceden sahip olan yine giyebiliyor. `ProcessReceipt` aktif olmayan ürünü de veriyor (ödeme yapılmışsa).
- Butikte 3 manken var: ortada Galaxy seti, iki yanda coin kombinleri (`MapLayout.BOUTIQUE_OUTFITS`). Coin mankeninde "Coin kombini" ve en ucuz parçanın fiyatı yazıyor; dokununca butik Şapka sekmesinde açılıyor.
- **Yeni setler oyuncu verisine göre güncelleme olarak açılır.** Açmak için `Products.ACTIVE_SETS`'e eklemek yeterli.

## Pet belirginliği (G12d)
- **Boyut:** 3,2 stud. Epic pet `visual.scale` ile en fazla 4 stud.
- **Konum:** Karakterin sağ-önünde, 3,2 stud yanda, omzun biraz altında. Kameranın arkada durduğu normal bakışta gövdenin arkasında kalmıyor.
- **Hareket (G14, istemcide):**
  - Sunucu sadece veri tutuyor: oyuncunun `PetId` niteliği ("" = yok). Sunucuda pet modeli, fizik, AlignPosition veya ağ sahipliği yok.
  - Her istemci sunucudaki **bütün** oyuncuların petlerini kendi çiziyor (`Client.Pets`): sabit (Anchored), çarpışmasız, istemciye ait `ClientPets` klasöründe.
  - Tek bir `RenderStepped` döngüsü, saf `Shared.PetMotion` ile kare hızından bağımsız hareket ettiriyor:
    - Konum `1 - exp(-10·dt)` ile yumuşuyor; en fazla 32 stud/sn (kesin çözüm, FPS'ten bağımsız).
    - Yükseklik: aşağı raycast'le zemin bulunuyor, petin altı zeminin 1,75 stud üstünde. Zemin yükselince (merdiven) daha hızlı çıkıyor; zeminin 0,8 stud altına asla inmiyor. Zıplamada zemin değişmediği için pet zıplamıyor.
    - Süzülme `sin(t·2,2)·0,25` stud, pet başına faz farkı.
    - Dönüş sadece Y'de: yürürken yürüme yönüne, dururken sahibine (15° ölü bölge, titremesin).
    - 25 stud'dan uzaktaysa (ışınlanma, yeniden doğma) doğrudan yerine geçiyor.
  - Başkalarının petleri 150 stud'dan uzakta gizli, 60 stud'dan uzakta 3 karede bir güncelleniyor.
  - Studio'da her 2 sn: `[PetMotion] dist=.. jump=..` (kendi petinin hedefe uzaklığı ve son 2 sn'deki en büyük kare arası sıçrama).
- **Okunurluk:**
  - İnce beyaz kontur sadece kendi petinde (Highlight, kendi ekranında).
  - Rare/Epic pette nadirlik renginde yarı saydam zemin halkası (herkes görüyor, Neon yok).
  - Petin üstünde adı, oyuncunun kendi dilinde; 40 stud'dan uzakta gizli.
- **Yedek görünüm:** Mesh yüklenemezse `Client.Pets` aynı yerde modelin yerine petin kodla kurulan yer tutucusunu kuruyor; ikisi asla aynı anda görünmüyor. Ayrıntı `docs/ASSETS.md`'de.

## Bildirimler (G12c)
- Bildirimler kendi ScreenGui'sinde (`MixNotices`, DisplayOrder 20): HUD panelleri, butik ve karakter ekranı dahil her şeyin üstünde.
- Panel açıkken üst kenarda, kapalıyken çantanın hemen üstünde. Koyu zemin ve kırmızı kenarla okunur; uzun mesajlar biraz daha uzun kalır (2,5–5 sn).
- **Yetersiz coin:** "Yeterli coin yok: {fiyat} lazım, sende {coin} var. Haritadan ücretsiz malzeme topla!" Sunucu fiyatı bildirimle birlikte gönderir.
- Parası yetmeyen malzemenin ve coin ürününün düğmesi gri ve "🔒 {fark} coin eksik" yazar. Tıklanınca aynı mesaj çıkar; sunucuya istek gitmez.
- `ui.boop` sesi: ton setinden (G14d).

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
- **Butik hunisi (G12):** `LogFunnelStepEvent`, huni adı "Boutique", her butik açılışı yeni bir oturum. Adımlar: BoutiqueOpened → ItemTried → PurchaseStarted → PurchaseCompleted.
  - İlk üç adımı istemci bildiriyor (`BoutiqueEvent` remote'u, sadece analitik, hız sınırlı). "PurchaseCompleted"i sadece sunucu logluyor.
  - Ayrıca her tamamlanan satın alma için `Purchase` özel olayı: değer = fiyat (Robux ya da coin), alan = ürün anahtarı.

## MVP'de olmayacaklar
Takas, iki kişilik tarifler, reklamlar, şansa dayalı ürünler, tüm sunuculara duyuru.

## Teknik notlar (G10 incelemeleri sonrası)
- **Elips şekiller:** Roblox'ta Ball parçası her zaman tam küredir. Yumurta, bulut, balon ve malzeme gövdeleri gibi elips şekiller `Shared.Shapes3D.makeRound` ile Sphere `SpecialMesh` kullanan Block'tur.
- **Ada sınırı:** Alçak çitin üstünde görünmez bir `FenceGuard` duvarı var (2,5–14,5 stud). Zıplayarak adadan düşülemez.
- **Billboard:** En son 3 keşif ve ilk 3 kâşif gösterilir; yazılar doğma noktasından okunacak büyüklüktedir.
- **Streaming:** `Workspace.StreamingEnabled` kapalı. Harita küçük ve yumurta gibi uzaktaki nesneler her zaman istemcide olmalı.
- **Test place:** `IsTestPlace` işaretli derleme ayrı bir DataStore (`PlayerData_test`) kullanır.

## İçerik güvenliği (M1 / Ö0)
- **Yasaklı kelimeler:** `Shared.ContentPolicy` İngilizce ve Türkçe yasaklı kelime listesini tutar: şiddet, korku, alkol/tütün/uyuşturucu, kumar, yetişkin içerik, hakaret.
  - `tests/content.spec.luau` bütün oyun metinlerini (her dilde) ve eşya ID'lerini bu listeye karşı tarar. Yasaklı bir isim eklenince test kırmızı olur.
  - Kelimeler bütün olarak eşleşir: "Glass" ya da "Kanatlı" yanlışlıkla takılmaz.
- **Oyuncu metni:** Başka oyunculara gösterilen her oyuncu metni `TextFilter` üzerinden geçer (TextService `FilterStringAsync` → `GetNonChatStringForBroadcastAsync`). Bugün bu sadece görünen ad: duyuru, billboard, yumurta etiketi.
  - Filtre çalışmazsa güvenli tarafta kalır: süzülmemiş metin yerine "Alchemist" gösterilir.
  - Bir test, sunucuda `TextFilter` dışında `DisplayName` ya da `player.Name` okunmadığını kontrol eder.

## Sonuç yükü: CraftResult (M2 / Ö1)
- **Kaynak:** Karıştırma sonucunda (`BrewResult`) ve kırılan yumurtada (`EggBroken`) sunucu, `src/server/CraftResult.luau` (saf, testli) ile hazırlanan yükü gönderir.
- **Alanlar:**
  - `itemId`, `rarity`, `category`
  - `isNewForPlayer`, `isFirstInServer`
  - `bookPercent`, `reward`, `isGloop`
  - Eski alanlar: `resultId`, `recipeKey`, `isNewDiscovery`, `beginnersLuck`
- **Sunucuda ilk:** Bilgi sunucu örneği başına tutulur ve bir tarif için sadece bir kez doğru döner. Gloop hiçbir zaman "ilk" sayılmaz.
- **Güven:** Bayrakların hepsini sunucu hesaplar; istemci bunlarla sadece efekt oynatır.
- **Sonraya kalanlar:** "Dünyada ilk" (DataStore, Ö12) ve seri (`streak`, Ö9) kendi görevlerinde eklenecek.

## "+1" uçuşu: FlyTarget (M3 / Ö2)
- **Hedefi kim seçer:** Saf `Shared.FlyTarget` (testli) yeni eşyanın uçacağı yeri seçer:
  - **Malzeme:** çantadaki ilk boş slot.
  - **Pet ve Gear:** Items butonu. Bu oyunda ikisi de Items'ta tutuluyor.
  - **Wear:** Gardırop varsa oraya, yoksa Items'a gider.
  - **Yeni keşif:** Ayrıca Book'a da gider.
- **Uçuş:** İkon 3 noktalı kavisle 0,5 sn'de (EaseIn) uçar. Hedef buton zıplar (1 → 1,2 → 1), üstünden "+1" yükselip söner (0,6 sn). Aynı hedefe 0,5 sn içinde gelenler "+2", "+3" gösterir.
- **"Yeni" noktası:** Items ve Book'ta kırmızı nokta belirir, buton açılınca kaybolur. Malzeme slotu kısa süre parlar.
- **Dolu çanta:** İkon çantaya çarpıp geri seker. Sunucu toplamayı reddettiği için malzeme yerinde kalır; kaybolmaz, sonra toplanabilir. "Envanter dolu" uyarısı sunucudan gelir.
  - Belgedeki "dünyaya düşer" ile aynı sonucu verir: eşya dünyada kalır. Ayrı bir yere düşürme sistemi eklenmedi.
- **Ne zaman çalışır:**
  - Toplamada: sunucu onaylayınca (StateUpdate), malzemenin dünyadaki konumundan başlar.
  - Karıştırma ve yumurta sonucunda: sonuç kartından başlar.
- **Ses:** Yumuşak `ui.whoosh`.

## Sonuç kartı: Reveal (M4 / Ö3)
- **Zaman çizelgesi:** Saf `Shared.Reveal.timeline(isNew, rarity, reduceEffects)` (testli) adımları ve sürelerini verir. Hud bu adımları oynatır. Süre, sonuç açıldığı andan ikonun yerine kondüğü ana kadar ölçülür.
  - **Yeni keşif (~2,2 sn):**
    1. Hafif sarsıntı (≤2 px, 0,15 sn).
    2. Kart büyür (0 → ~1,15 → 1, Back easing, 0,35 sn).
    3. İsim harf harf yazılır.
    4. "YENİ!" ya da "SUNUCUDA İLK!" şeridi çıkar.
    5. 1,7 sn'de kart küçülür ve "+1" uçuşu başlar.
  - **Bilinen tarif (~0,8 sn):** Kart, isim ve uçuş. Şerit ve sarsıntı yok.
- **İçerik:** Kartın solunda eşyanın 3B modeli ViewportFrame içinde yavaşça döner. Kart ekranın üst yarısında durur.
- **Atlama:** Ekrana dokunmak (bir butona değil) doğrudan uçuşa geçer. Atlanınca coin ödülü de hemen uçar.
  - **Açılmadan önce de atlanır:** Yeni keşifte kamera hareketi ya da siyah siluet sırasında yapılan dokunuş kamerayı hemen geri verir (`Cinematic.stop`) ve siluet anında açılır (`Effects.reveal`'in döndürdüğü fonksiyon). Ardından kart hiç beklemeden "+1" uçuşuna geçer (`hud.skipCard`).
- **Giriş:** Kamera hareketi (G10e) ve siyah siluet sadece yeni keşifte oynar (`Reveal.intro`). Bilinen tarif doğrudan açılır.
- **Yumurta sonucu:** "Hemen giy" butonu için kart 6 sn daha ekranda kalır.
- **Efektleri azalt:** Bu seçenek (Ö11) sarsıntıyı kaldırır ve süreleri %60'a indirir. Ayar henüz yok, parametre hazır.
- **Dünyada ilk şeridi:** Metni hazır; Ö12 ile bağlanacak.

## Varlık denetimi (AssetAudit)
- **Kural listesi:** `Shared.AssetRules` (saf, testli) yanlış kullanılan asset ID'lerinin listesini tutar.
  - Örnek: 203785492 bir **ses** ("Pop Close Sound"). Bir resim ya da doku alanına yazılınca Roblox "Asset type does not match requested type" hatası verir.
- **Ne yapar:** Sunucu açılırken, dünya kurulmadan ve modeller klonlanmadan önce, `Server.AssetAudit` bu ID'leri temizler. Kodla kurulmayan nesnelere bakar:
  - Studio modelleri (`ReplicatedStorage.Assets.Models`).
  - Place dosyasına elle konanlar: Workspace, StarterGui, Lighting vb.
- **Uyarı:** Temizlediği her yeri tam yoluyla `warn` eder; nesne Studio'da kalıcı olarak düzeltilmeli.
- **Ses alanı:** `SoundId` alanında bu ID'ye dokunulmaz.
- **Kod koruması:** Bir test, `src` altındaki kodda bu ID'lerin geçmediğini kontrol eder.

## Açılış spawn'ı ve merak turu (2026-12-05)
- **Spawn:** Güney taş yolunun başında, (0, 55); Pazar bölgesinin kenarı.
  - Yüzü kazana ve panoya dönük. Mix Bilgisayarı'ndan 43 stud uzakta (test: ≥ 30).
  - Doğulan yerden Okyanus ve Slime Lab bölgeleri ekranda ve önleri açık (test: harita görüş hattı).
  - Birlikte gelen oyuncular 10×10'luk zemin üzerinde 7 noktaya dağıtılır (`Shared.SpawnSpread`, `Server.SpawnService`).
  - Spawn artık Pazar'ın gökyüzü temasının içinde (ZoneSky); meydan nötr kalır.
- **Merak turu:** `Shared.IntroTour` durak listesi + `Client.IntroTourView`.
  - **Ne zaman oynar:** Sadece ilk ziyarette: `introSeen` kayıtta yok **ve** oyuncu hiç karışım yapmamış. Turdan önce oynamış eski oyuncular turu görmez.
  - **Akış:** 5 durak: genel görünüm → Okyanus → Slime Lab → pano ve kazan → oyuncunun arkası. Toplam 7,8 sn; kamera Sine easing ile kayar; her durakta büyük bir yazı çıkar (EN/TR).
  - **Tur sırasında:** Arayüz ve rehber izi gizlidir, karakter hareket etmez (PlayerModule kontrolleri kapalı).
  - **Atlama:** Sağ altta "Atla ▶" butonu var; dokunma ya da herhangi bir tuş da atlatır. İlk 0,5 sn'deki tuşlar sayılmaz, yükleme sırasında basılı kalan tuş turu hemen bitirmesin diye.
  - **Bitince:** Kontrol hemen oyuncuya geçer, "1/3" çubuğu ve ışıltılı iz belirir. İstemci `IntroSeen` remote'unu gönderir; sunucu bayrağı sadece açar (hız sınırlı).
  - **Tekrar izleme:** Ayarlarda "Turu tekrar izle" butonu var.
  - **Kısa sürüm:** "Efektleri azalt" açıkken aynı duraklar 4 sn'de oynar (`IntroTour.timeline(true)`). Ayarın kendisi M33 (Ö11) ile gelecek.
  - **Yeni durak eklemek:** `IntroTour.STOPS` listesine son duraktan önce bir satır yazmak yeterli (portal, bölüm 8).

## Gizli Keşif Noktaları (2026-12-05)
Kontrollü rastgelelik. Kurallar `Shared.SecretSpots`'ta, yerleşim `Server.SecretService`'te, görünüm `Client.SecretSpotsView`'da.

**Özel elementler**
- Her bölgenin kendi özel elementi var. Bu elementler sadece gizli noktalardan çıkar: dükkânda satılmaz, malzeme noktalarında doğmaz.

  | Bölge | Element | Katalizör |
  |---|---|---|
  | Okyanus ve Gökkuşağı | İnci (Pearl) | Su |
  | Okyanus ve Gökkuşağı | Gökkuşağı Tozu (RainbowDust) | Işık |
  | Volkan | Lav Kristali (LavaCrystal) | Ateş |
  | Slime Lab | Slime Çekirdeği (SlimeCore) | Doğa |
  | Oyuncak Pazarı | Bulut Pofu (CloudPuff) | Buz |

  - Volkan'daki kristal sıcak ve parlak görünür ama güvenlidir; lav havuzuna en az 8 stud uzaktadır.
  - Bulut Pofu, Pazar'daki Bulut Basamakları'nda durur.
- Elementler çantaya normal malzeme gibi girer ve kazanda karıştırılır.
  - Her elementin 2 tarifi var, toplam 10 yeni sonuç; tarif sayısı 40 oldu.
  - Kataloğa katalizör işareti (`catalyst`) eklendi. Dönüşüm (4.8) geldiğinde bu işaret kullanılacak.

**Aday noktalar ve rotasyon**
- Her element için elle seçilmiş 6–8 aday nokta var.
- Testler adayları doğrular:
  - Bölgenin içindeler, yolda değiller.
  - Dekora, malzeme noktalarına ve yumurta yerlerine uzaklar.
  - Aynı bölgedeki adaylar arasında en az 6 stud var.
- Sunucu her elementi rastgele bir adaya koyar ve 15 dakikada bir başka bir adaya taşır; aynı aday art arda gelmez.
  - Tohum sunucuya özgüdür (GUID), bu yüzden her sunucuda yerler farklıdır.
  - Testler sabit tohumla deterministik çalışır.

**Bulut Basamakları**
- Pazar'daki dükkânın arkasında 9 yüzen bulut platformu var. İki uçtan başlayıp ortadaki büyük buluta yükselirler.
- Ölçüler:
  - Yükseklik en fazla 12 stud.
  - Basamaklar arası yükselme 2,5 stud, boşluk en fazla ~4 stud.
  - Düşen oyuncu çimene iner.
- Bulut Pofu adayları uçlardaki iki alçak basamak hariç 7 basamağın üstündedir.

**Toplama**
- Toplama kişiseldir: biri alınca başkası için kaybolmaz.
- Her oyuncu her (element, aday) yerinden bir kez toplayabilir. Günlük sınır yok.
- Kayıtta `secretSpots["Pearl:3"] = true` olarak tutulur.
- Sunucu toplarken şunları doğrular:
  - Element hangi adaydaysa onu sunucu kendisi bilir; istemciden gelmez.
  - Mesafe ve hareket kontrolü yapılır.
  - Hız sınırı uygulanır.
  - Çantada yer olmalıdır.

**İpuçları**
- Noktada hafif renkli bir ışıltı ve küçük bir ışık var; nokta tamamen görünmez değil.
- 28 stud içindeyken 4 sn'de bir hafif 3B "ışıltı" sesi çalar.
- Toplanmış nokta soluk görünür ve "Topla" düğmesi çıkmaz.

**Kutlama:** Her toplamada element çantaya +1 uçar. Bir element türü ilk kez bulununca ayrıca "Gizli element bulundu!" altın şeridi ve zafer sesi çıkar.

**Book → Harita sayfası**
- Book'taki sekme düğmesiyle açılır.
- Bölge başına bulunan element **türlerini** gösterir, konumlarını değil; bulunmayanlar "?" görünür.
- Bölgenin tüm türleri bulunduysa "✅ Hepsi bulundu!" yazar.

**Olaylar ve kancalar**
- `ServerStorage.SecretEvents.ZoneSecretsComplete` (BindableEvent): Bir bölgenin tüm türleri bulunduğunda bir kez `(player, zoneId)` ile ateşlenir. İleride portal rünü için kullanılacak.
- Pet kancası: `SecretSpotsView.NearestChanged` ve `SecretSpotsView.nearest()`. Pet büyümesi geldiğinde Yavru aşamasından itibaren pet en yakın elemente bakıp zıplayacak; o kısım henüz yok.

**Yeni bölge eklemek:** `SecretSpots.Elements`'e bölge kimliğiyle bir blok eklenir. 8. madde (bölge veri dosyası) gelince bu blok bölgenin kendi dosyasına taşınacak.

## Yükleme ekranı ve akıcılık (2026-12-05)
- **Yükleme ekranı:** `src/first` (ReplicatedFirst) içinde. Kazan, "Karıştırılıyor… / Mixing…" yazısı ve ilerleme çubuğu var.
  - Sırayla bekliyor: oyun yüklensin, sunucu `MixWorld`'ü kurup `Ready` işaretini koysun, `PreloadAsync` bitsin.
  - En fazla 12 sn kalıyor. Kalkınca oyuncuya `LoadingDone` işareti konuyor.
- **Merak turu:** `LoadingDone` gelince başlıyor (en geç 15 sn sonra).
- **Streaming:** StreamingEnabled açılırsa tur, her durağın çevresini önceden ister (`RequestStreamAroundAsync`).
- **MixWorld:** `ModelStreamingMode = Persistent` olan bir Model.
- **Parça ayarları:** `Shared.PartRules` kurallarıyla belirleniyor. Yeni harita parçası ekleyen buna bakmalı.
- **Her karede çalışan döngüler:** Kalıcı olarak sadece yumurta oku çalışıyor. Hareketler TweenService ile yapılıyor. `tests/quality.spec.luau` dosya başına bütçeyi sayar.
- **Grafik kalitesi:** Kalite düşükken (1–3) parçacıklar %40'a iner, eski tip efektler kapanır, ışıklar kısılır (`Shared.Quality`).

## Bölge dosyaları (2026-12-05)
- **Yer:** Her bölge `src/shared/Zones/<Bölge>.luau` dosyasında tek başına tanımlı.
- **İçerik:**
  - Adı (EN/TR)
  - Yönü
  - Malzemeleri
  - Zemin rengi ve malzemesi
  - Gökyüzü teması
  - Ortam sesi (id'ler ve hız)
  - Gizli nokta elementleri ve aday noktaları
  - Studio model adı (`Zone_<Bölge>`)
- **Okuyanlar:** `MapLayout`, `ZoneSky`, `SoundCatalog` (`ambience.<Bölge>`), `SecretSpots` ve `Strings` (`zone.<Bölge>`) bu dosyalardan okur. Başka hiçbir yerde bölge listesi elle yazılmaz (test kontrol eder).
- **Yeni bölge = yeni dosya:**
  - `order` bir sonraki sayı olmalı. Mevcut sıralar asla değişmez, çünkü kayıtlı Gizemli Yumurtalar bölgeyi sırasıyla tutar.
  - Dosya adı ve `id` aynı olmalı.
  - Gizli nokta elementi `Catalog`'da `secret = true` olmalı.
  - Kodla yazılmış süs parçaları yoksa, Studio modeli gelene kadar bölgenin ortasında basit bir işaret taşı durur.
  - Ada ve halka şu an 4 bölgeye göre ölçülü. 5. bölge eklenirken harita ölçüleri (yön, uzaklık, köprü) ayrıca ele alınmalı.

## Stüdyo ses kayıtları (G16c)
- Arayüz ve ödül seslerinin 24'ü sentez ton seti yerine gerçek stüdyo kayıtları (PSE/APM, `SoundCatalog.STUDIO`). 1. aday çalar.
- Uzun kayıtlar bölgeyle kesilir ve 80 ms'de kısılır. Perdeleri sabit; sadece tıklama, pop ve kabuk sesleri ±%4 oynar.
- Reverb gerçek kayıtlar için −20 dB. Seçim Studio'daki F8 dinleme panelinde yapılır; panel yayında hiç yüklenmez.
- Coin yetmeyince yumuşak `ui.boop` çalar.

## Arayüz kiti (G17a)
- Bütün ekranlar `docs/ARAYUZ.md` dilinde ("tıknaz şeker"). Ortak parçalar `Client.UiKit` içinde (kontur, sert gölge, basma animasyonu, hap, çubuk, ikon kutusu, kurdele, panel açılışı). `Client.Ui` bunlara yönlendiriyor.
- Kurallar ve sayılar saf modülde, `Shared.UiLayout` (testli):
  - Palet ve kontrast ≥ 4,5.
  - Dokunmatikte ölçek düğmeyi 44 px'in altına indirmiyor.
  - Güvenli bölgeler ve HUD yerleşimi (coin + seviye üst ortada, hedefler solda, menü sağda, tek sıra çanta altta).
- Üstünde beyaz yazı olan mor yüzeyler `#7B3FE0` (kitteki `#9B5CFF` beyazla 3,9'da kalıyor). Denetim: `docs/ARAYUZ_RAPORU.md`.

## Mağaza görselleri: Fotoğraf Stüdyosu (G17b)
- Mağaza görselleri oyunun kendi modelleri ve ışığıyla çekiliyor; çizim ya da yapay zekâ görseli kullanılmıyor.
- `Client.PhotoStudio` sadece Studio'da yükleniyor (`RunService:IsStudio()`), canlı sunucuda hiç çalışmıyor. Sahne yalnızca test edenin istemcisinde ve adanın altında kuruluyor (`PhotoShots.ORIGIN`):
  - mor-pembe kavisli fon
  - hafif yansıyan zemin
  - üç nokta ışık (ana, dolgu, kontur)
  - ürün renginde arka parıltı
  - Atmosphere, Bloom, DepthOfField ve ColorCorrection efektleri
- Çekim listesi saf modülde, `Shared.PhotoShots` (testli). Satıştaki her ürünün 512×512 ikonu, oyun ikonu ve 1920×1080 boyutunda 3 kapak var.
  - Kapaklar gerçek haritada çekiliyor. Kapak 3 için önce Kış Mix'i `ForceEvent` ile aç.
- **F9** sıradaki çekime geçer; sonuncudan sonra oyuna döner. **F10** bütün arayüzü ve köşe etiketini gizler.

## Etkinlikler (G18)
- **Altyapı (`Shared.Events`, saf ve testli):** Bir etkinlik `{id, startUtc, endUtc}` olarak tanımlanır. Açık olup olmadığına sunucu kendi UTC saatiyle karar verir ve bunu `workspace` niteliği olarak yayınlar; istemci sadece çizer. Studio'da `Config.ForceEvent` niteliği bir etkinliği tarihten bağımsız açar.
- **Kod:** `Server.EventService` her başlangıç/bitişte (en geç dakikada bir) `Event_<id>` ve `EventEnds_<id>` niteliklerini yazar ve `MixWorld.Events.<id>` klasörünü kurar ya da siler. İstemcide `Client.EventsClient.watch(id, fn)` var. Tarihler `Config.EventDates`'te. `ForceEvent` (Config ya da workspace niteliği) sadece Studio'da işler; test, yayında boş kaldığını doğrular.
- **Kapanış:** Etkinlik bitince ona özel her şey kendiliğinden kalkar: kar, ağaç, Kar Dede, kar yığınları, ödül yolu. Kazanılan keşifler, ödüller ve kozmetikler kalır. Şu an oyunda geri sayım ya da bitiş tarihi gösterilmiyor (`Events.countdown` hazır ama bağlı değil). Gösterilirse gerçek bitişi oyuncunun yerel saatiyle göstermeli (bitiş 7 Ocak 00:00 UTC = TR 03:00); sahte aciliyet yok.
  - **Frost seti satışı:** Sadece istemci arayüzü kapanıyor. Etkinlik bitişine yakın açılmış bir satın alma penceresinden gelen makbuz yine veriliyor (para kaybolmasın, bilinçli).
  - **Herkese verilen etkinlik hediyeleri (G18h):** Kar Dede'nin boy hediyeleri ve ağaç yıldızı her sunucuda yeniden başlıyor. Sunucu atlayarak tekrar alınmasın diye profilde `eventGifts` tutuluyor (`Shared.EventGifts`): her biri oyuncu başına UTC gününde bir kez. Bedava paketler stash'i en fazla 30'a doldurabiliyor; stash'in kesin tavanı 300.
- **Kış Mix:** 2026-12-19 00:00 UTC ile 2027-01-07 00:00 UTC arası.
  - **Görünüm (G18b):** Sayılar `Shared.WinterLook` içinde, testli.
    - **Sunucu (`Server.WinterDecor`, etkinlik klasörüne):** Ada ve adacıkların çimi kara döner; etkinlik bitince geri gelir. Market ve butik çatılarına, kenar ağaçlarına kar kapağı. Kazanın çaprazlarında, dışa (gelen oyuncuya) bakan 3 küçük kardan adam (yollardan ve diğer nesnelerden uzak). Tentelerde ışık zinciri: tek Beam, parça değil.
    - **İstemci (`Client.WinterView`):** Kameranın üstünde hafif kar yağıyor. Masaüstünde 60, telefonda 40, "Efektleri azalt" açıkken 12 tanecik/sn. Yükseklerde soluk kutup ışığı şeritleri var.
    - **Gökyüzü:** Meydan teması pembe-mor kış akşamına dönüyor (`ZoneSky.WinterPlaza`, saat 17.2, G8 sınırları içinde). Bölge temaları değişmiyor.
    - **Bütçe:** en fazla 45 parça; neon parça yok.
  - **Dev Yılbaşı Ağacı (G18c):** Kod `Shared.CommunityTree` (saf, testli), `Server.WinterTree` (model) ve `Server.TreeService` (sayaç).
    - **Yer ve boyut:** (35, −19), doğma noktasından bakınca kazanın sağ arkasında. 62 stud boyunda, 6 katman, 42 parça. İlk dal katı 8 stud'da başlıyor, katlar birbirine değiyor, yıldız tepeye oturuyor.
    - **Neden meydanın dışında:** Meydan (r=22) dev bir ağaç için dar. Bu nokta bütün yollardan, bölgelerden, dekordan, kardan adamlardan ve görüş hatlarından (doğma→kazan, doğma→billboard, sinematik kamera, bilgisayar→kazan) uzak. Lune testi ve motor testi bunu doğruluyor.
    - **Katılık:** Sadece gövde ve hediye kutuları katı; dallara tırmanılamıyor.
    - **Topluluk hedefi:** Aşamalar süssüz → ışıklar → süsler → girlanda → yıldız; %0/25/50/75/100'de açılıyor.
      - Hedef, bu turda görülen en fazla oyuncu sayısına göre hesaplanıyor: 30 + 30×oyuncu kar tanesi, en az 60, en fazla 450. Oyuncu gelince hedef büyüyor ama ulaşılan aşama geri gitmiyor.
      - Sayaç sadece sunucu kodundan artıyor: her kar yığını alımı 1 kar tanesi sayar (G18e). Doğrudan remote yok. Sunucu belleğinde tutuluyor; yeni sunucu süssüz başlıyor.
    - **Kutlama:** Her aşamada bildirim, çan sesi ve billboard'da "Hep birlikte: …" (oyuncu adı yok). Yıldızda havai fişek ve o an sunucudaki herkese +100 coin, +40 XP (`GameService.giveGift`).
    - **HUD kartı:** Sağda, menünün solunda (KisHUD.png): "Ağaç: Süsler", çubuk, "Sıradaki: girlanda · 140/240 kar tanesi". Yer `UiLayout.hud` içindeki `eventCard1`.
  - **Meydan:** dev Yılbaşı Ağacı (topluluk hedefi: kar taneleri süs olur) ve Kar Dede (günlük hediye, hediye ver şovu; kartopları onu büyütür).
  - **İçerik:** Kar Tanesi malzemesi ve 4 kış tarifi. Gizli Havuç + Kömür = Kardan Kanka.
  - **Kar Tanesi ve kış tarifleri (G18e):**
    - `Snowflake` bir etkinlik malzemesi (`Catalog.EventIngredients`, `event = "WinterMix"`): dükkânda satılmaz, Malzeme Paketi'nden çıkmaz.
    - Tarifler: Kitten+Snowflake=SnowKitty (Common), BubbleTea+Snowflake=HotCocoa (Common), Shark+Snowflake=IceShark (Rare), DinoEgg+Snowflake=FrostDragon (Epic). Kitten/BubbleTea/Shark/DinoEgg kendi bölgesi açılınca toplanabildiği için kilit kuralı kendiliğinden geçerli.
    - Toplam tarif 40 → 44 (30 temel + 10 element + 4 kış). Defter ve billboard 44'ü gösterir.
    - **Karar:** Kış tarifleri bonus. "Bütün tarifler" isteyen hedefler (Shiny, Kâşif Tacı, Tüm Epikler) sadece 40 kalıcı tarifi ister (`RecipeBook.isEventKey`, `getPermanentCount`). Böylece etkinlikten sonra başlayan oyuncu bunlara yine ulaşır. Bölge eşikleri de kış tariflerini saymadan erişilebilir kalır (testli).
    - **Kar yığınları:** Her bölgede 3, toplam 12 (`WinterLook.SNOW_PILES`, yerel s,f). Yollardan, doğma, yumurta ve gizli noktalardan ve dekordan en az 5 stud uzakta (testli). Her biri 2 parça, katı değil.
      - Alınca oyuncuya 1 Kar Tanesi verilir; çanta doluysa zula'ya gider (en fazla 30). Ağaca 1 sayılır, `data.snowflakes` artar (G18f ödül yolu bunu sayar). Ayrıca 5 kartopu verilir.
      - Bekleme her oyuncu için yığın başına 45 sn. O sürede yığın sadece o oyuncuya dağılmış görünür. Kilitli bölgedeki yığından alınamaz.
    - **Kartopu:** hasarsız, itmez. Sunucu sırasıyla şunları kontrol eder: hız sınırı (1,5/sn), cephane (sunucu belleğinde, `Snowballs` niteliği), yön (sonlu, sıfır değil) ve menzil (60 stud). Ardından ışın atar, isabet edeni bulur ve herkese uçuşu bildirir. İstemci yay, "puf" ve 3 sn karlı yüz çizer.
      - Ayarlar → "Bana kartopu atılmasın" (`data.noSnowballs`, kayıtlı): top içinden geçip arkaya düşer.
      - Atma düğmesi `UiLayout.hud` içindeki `snowball` (64 px, çantanın üstünde, zıplama düğmesinin solunda) ve sadece kartopu varken görünür.
  - **Ödül yolu:** ücretsiz; en iyi ödüller de ücretsiz. Robux ile Kış Seti satılır: sadece etkinlik boyunca, fiyatı açık, şans yok.
  - **Kartopu yuvarlama (G18j):** Kartopu taşıyan oyuncu yürüdükçe ayağının önündeki top büyüyor.
    - Boylar: küçük (1,2 stud), orta (40 stud yürüyünce, 2,4) ve dev (120 stud, 4,2).
    - Sunucu (`SnowService`) mesafeyi 0,5 sn'de bir ölçüyor. Her adım yürüme hızının 1,25 katıyla sınırlı, havadayken sayılmıyor (`WinterLook.rollStep`, testli). Boy `RollSize` niteliğiyle yayınlanıyor.
    - Dev top oyuncuyu yavaşlatıyor (WalkSpeed 16 → 11).
    - Atılan ya da verilen top bir kartopu harcıyor ve sonraki küçük başlıyor. Büyük top büyük "puf" yapıyor. İstemci her oyuncunun topunu yerel bir parça olarak çiziyor (katı değil).
  - **Gizli Havuç ve Kömür (G18j):** Etkinlik malzemeleri, dükkânda yok.
    - Her bölgede kenara yakın 2 gizli nokta var: biri Havuç, biri Kömür; toplam 8 (`WinterLook.WINTER_SECRETS`). Yollardan, doğma, yumurta ve gizli element noktalarından, dekordan ve kar yığınlarından uzak (testli).
    - Model küçük (yer tutucu %60).
    - 14 stud'dan yakında parıltı çıkıyor. 26 stud'a ilk girişte yumurta avındaki kısa "sıcak" sesi (`egg.hint`) çalıyor.
    - "Al" istemi var. Aynı nokta aynı oyuncuya 10 dakikada bir veriyor. Çanta doluysa alınmıyor ve hak yanmıyor.
  - **Gizli tarif: Havuç + Kömür = Kardan Kanka (`SnowBuddy`, Epic pet, G18j):**
    - Defter'de siluet yerine buz mavisi, kilitli bir "Gizli Kış Keşfi ❄️" kartı duruyor. Tek ipucu: "Kar Dede'nin yüzünde ne var?" (`Catalog.SECRET_CARD`, `BookEntry.secretCard`).
    - Toplam tarif 45. Kış tarifi olduğu için "bütün tarifler" hedeflerine sayılmıyor.
    - Yumurtası herhangi bir açık bölgeye düşebiliyor (iki malzemenin de bölgesi yok).
    - Görseli kendi şekli (`Shapes.Specials.SnowBuddy`): 3 kar topu, havuç burun, kömür gözler ve düğmeler.
    - Sunucuda ilk bulan, normal keşif akışıyla billboard'a büyük çıkıyor.
  - **Kış sesleri (G18l):** Gerçek kayıtlar (docs/SES.md "Gerçek kayıtlar") yeni `Winter` SoundGroup'ta çalıyor: Efektler kaydırıcısı, SFX'in reverb+EQ yapıştırıcısı ve ek olarak alçak kesme (LowGain −6). Ortam grubunda da alçak kesme var.
    - Kartopu yere düşünce ve yığından alınca `kis.snowPuff`, oyuncuya çarpınca `kis.snowballHit`, dev top düşünce `kis.stomp`.
    - Kendi yuvarladığın topta `kis.roll` döngüsü: perde boya göre 1,1 → 0,8, ses yürüme hızına göre. Kar materyalinde adım sesi `kis.step`.
    - Kızakta 3B `kis.sleigh` (20–120 stud, durakta kısık). Binince `kis.bellShake`.
    - Kar Dede büyürken `kis.stomp` + `egg.crack1/2/3` yükselen notalar. Hediye kutusu `kis.giftOpen` → `discovery.reward`. Dev olunca `kis.bellShake` + `rarity.Epic`; havai fişek sesi yok.
    - `kis.laugh/sneeze/shiver` anlarına bağlı ama boş: kullanıcının kendi kaydı gelene kadar sessiz.
    - Slime Lab'da jölenin altında `ambience.SlimeLab.layer` baloncukları. Bütün ortam sesleri müzikten en az 6 dB kısık (testli).
  - **Kar Dede'nin yeri (kullanıcı kararı "C", 2026-12-05):** (21, −30), ağacın billboard tarafı. Geyiklerden biri onun eski yerine (21, −11) geçti.
    - `tests/KarDedeSight.luau` bu yeri her boyda (0,5–1) üç şartla ölçüyor:
      - billboard izleyicilerinden (0, 6, −15) ve (10,6, 6, −10,6) Ocean kapısı tamamen görünüyor,
      - kazan önünden ağacın alt 3 katı açık,
      - merkez meydan kenarına en fazla 15 stud uzakta.
    - Adaylar tarandı. Üç şartı sağlayıp ağacın yanında kalan tek nokta bu. Meydanın güneyindeki diğer adaylar Ocean kapısını başka meydan köşelerinden kapatıyordu.
    - Bedeli: billboard'un sağ kenarına 3,7 stud yakın. Billboard görüş çizgileri yine de açık.
    - G18s (harita büyütme) sonrası test yeni ölçülerle aynı şartları yeniden denetler.
  - **Geyikler ve uçan kızak (G18k):** `Shared.Sleigh` saf ve testli (rota, döngü, binme kuralı, parça tarifleri). Sunucuda `Server.SleighService`, istemcide `Client.SleighView`.
    - **Geyikler:** Ağacın meydana bakan yanında 3 tıknaz geyik (21,−30), (16,−19), (34,−37). Renkli atkılar, büyük yuvarlak gözler, kahverengi burun (kırmızı burun yok). Geyik başına 23 parça.
      - İstemcide CFrame/Weld tween'iyle canlanıyorlar, fizik yok: kafa sallama, kulak oynatma, ara sıra zıplama. 18 stud yakındaki oyuncuya dönüp bakıyorlar.
      - Sen 80 stud'dan uzaktayken animasyon durur. Dokununca sevinç zıplaması + `kis.bellShake`.
    - **Kızak:** Kırmızı-altın kızak, küçük kardan adam sürücü, önde iki sade geyik. 27 parça, 4 koltuk.
      - **Kızak Durağı** meydanın dışında, Slime Lab ile Oyuncak Pazarı arasındaki çimende (−30, 22,5; harita incelemesinde fenerden uzaklaştırıldı, iniş Slime Lab duvarının üstünden, kalkış Oyuncak Pazarı kenarının üstünden geçiyor). Meydandan bakan tabela: "🛷 Kızak Durağı", gerçek kalkış ve sonraki kızak süresi.
      - Sabit döngü: 70 sn ada üstünde tur (boş), 20 sn durakta bekleme, 40 sn manzaralı tur (4 bölgenin üstünden, kilitliler dahil), sonra durağa dönüş.
      - Sunucu kızağı AlignPosition/AlignOrientation ile uçuruyor; ağ sahibi sunucu, oyuncular koltuğa kaynaklanıyor. Arkada kar parıltısı izi (Trail, LightEmission 0,4).
      - Telefonda 150 stud'dan uzakta küçük parçalar gizleniyor.
    - **Binme:** Bekleme sırasında "Kızağa bin" (en fazla 4, 14 stud). Tur sırasında binilemez.
      - "🛷 İn" düğmesi (`sleighLeave` rect) her an çalışıyor. Havadayken inen ya da atlayan durağın yanına konuyor.
      - Tur bitince herkes (AFK olanlar dahil) durakta indiriliyor. Hız sınırı: BoardSleigh/LeaveSleigh 2 jeton, 0,5/sn.
    - Rota testleri: meydanın, bölgelerin (≥ 20 stud), ağacın ve Kar Dede'nin üstünden alçaktan geçmiyor. Sinematik kamera ve billboard görüş çizgilerine 10–12 stud'dan fazla yaklaşmıyor. Hiç zemin altına inmiyor.
    - **Kar Dede çıngırağı:** 12–20 sn'de bir `kis.jingle`, Kar Dede'nin üstünde 3B (rollOff 15–90). Kendi mix gösterin sırasında çalmıyor. `kis.motif` yok (G18l'de siliniyor).
  - **Kardan Kanka büyür (G18j):** `Shared.SnowBuddy` saf ve testli. Kayıtta `data.buddyPoints` tutuluyor, kalıcı.
    - Kanka seni takip ederken (Follower yuvası) ve kartopun varken atma düğmesinin solunda "⛄ Ver" düğmesi çıkıyor.
    - Her kartopu topun boyuna göre puan veriyor: küçük 1, orta 2, dev 4.
    - Seviye eşikleri 0/3/8/16/30 puan. Boy 3,2 stud'dan 4,2'ye çıkıyor; aksesuarlarla en fazla 5 stud (testli).
    - Seviye 2 atkı, 3 eldiven, 4 silindir şapka, 5 süpürge. 5. seviyede 10 sn'de bir dönüp zıplıyor.
    - Sunucu `BuddyLevel` niteliğini yazıyor. Her istemci aksesuarları yerel pet modeline ekliyor (G14 hareket kuralları aynı).
  - **Kar Dede büyür (G18j, topluluk hedefi):** `Shared.KarDedeGrowth` saf ve testli. Sunucuda `Server.KarDedeGrowthService`.
    - Her sunucuda Kar Dede küçük başlıyor (ölçek 0,5, ~12 stud). 5 boyda büyüyor: ölçekler 0,5 / 0,62 / 0,75 / 0,88 / 1 (25 stud).
    - **Nasıl:** Hediye şeridinin ilk kartı "⛄ Büyüt onu!" (kartopun varsa). İki dokunuşla kartopu veriliyor.
      - Puan topun boyuna göre: 1, 2 ya da 4.
      - Günlük 15 hediye sınırına sayılmıyor.
      - Boy başına hedef 8 + 4×(en çok oyuncu), en az 12, en fazla 60 puan. Oyuncu gelince hedef büyüyor, ama geri küçülmüyor.
    - **Hediyeler** sabit ve önceden görünüyor (HUD kartı `eventCard2`: "⛄ Kar Dede: 3/5 boy", çubuk, "Sıradaki boyda: …"):
      - 2. boy 50 coin, 3. boy 5 ❄️ + 40 XP, 4. boy Malzeme Paketi (sığmayan zula'ya).
      - 5. boy: herkese bedava **Kar Dede'nin Atkısı** (Back yuvası, başarı ürünü) + 100 coin ve havai fişek. Atkı zaten varsa 150 coin daha.
    - **Kim alır:** O an sunucuda olan herkes, katkı yapmamış olsa bile. Her boyun hediyesi oyuncu başına bir kez (`KarDedeGrowth.claim`, testli).
      - Son 10 dakikada kartopu verenlere ek olarak "Yardımcı" bonusu +15 XP.
    - **Şov:** Sunucu Kar Dede'yi yeni ölçekte yeniden kuruyor. İstemcide "Brrr... büyüyorum!" balonu, etrafa kar ve meydana renkli kutular yağıyor; biri oyuncunun önüne düşüp açılıyor.
      - Billboard'a "Kar Dede büyüdü: 3/5!" yazılıyor (`snowman` türü, oyuncu adı yok).
      - Kar taneleri ağacı süslemeye, kartopları Kar Dede'yi büyütmeye gidiyor; iki ayrı hedef.
  - **Kar Dede'ye hediye (G18i):** `Shared.KarDedeGift` saf ve testli. Sunucuda `GameService.onGiveKarDede`, istemcide `Client.KarDedeGiftView`.
    - **Nasıl:** Kışta Kar Dede'nin yanına gelince çantanın üstünde "Verebileceklerin" şeridi açılıyor (KarDedeHediye.png).
      - Kartlar: çantadaki malzemeler (Kar Tanesi hariç) ve koleksiyondaki yaratık/eşyalar, önce nadirler.
      - Karta bir dokunuş seçiyor, ikinci dokunuş veriyor. Yanlışlıkla hediye olmuyor.
      - Son kopya ve giyili eşya soluk görünüyor ve nedeni yazıyor ("Son kopyan", "Giyiyorsun").
      - "?" düğmesi "Ne olur?" notunu açıyor.
    - **Ödül:** malzeme 1❄️ +5 XP, Gloop 1❄️ +10 XP, Common 2❄️ +15 XP, Rare 3❄️ +30 XP, Epic 5❄️ +60 XP. Kar taneleri çantaya ya da zula'ya gidiyor ve ödül yoluna sayılıyor.
      - Ağaca da aynı sayıda adım ekleniyor (malzeme 1 … Epic 5).
      - Günde 15 hediye (UTC günü, kayıtta `data.karGifts`). Sınır dolunca "Yarın yine gel!".
    - **Şov (herkes görür):** Her hediye önce verenden Kar Dede'ye uçuyor ve konuşma balonu çıkıyor.
      - Malzeme: "Hmm! 😋" ve küçük parıltı.
      - Common: kalpler ve pembe yanaklar, yaratık ağaca uçuyor.
      - Rare: "Yaşasın!", şapka havaya uçup dönüyor, ağacın ışıkları dalgalanıyor.
      - Epic: yaratık meydanın üstüne fırlıyor, havai fişek ve kar yağmuru. Sunucudaki herkes +1 ❄️ alıyor. Billboard'da "Ayşe, Kar Dede'ye Frost Dragon verdi!" (süzgeçten geçmiş ad).
      - Gloop: hapşırık, etrafa kar ve burun-havuç düşüp geri takılıyor.
    - **İsimli süsler:** Common, Rare ve Epic yaratıklar ağaçta süs oluyor (Common alt katlarda 1,3, Rare ortada 1,9, Epic tepede 3 stud).
      - En fazla 40; fazlası en eskinin yerine geçiyor.
      - Sunucu listeyi ağacın `Ornaments` niteliğinde tutuyor. Adlar `TextFilter.playerName` ile süzülüyor. İstemci süsleri çiziyor, ad 40 stud'dan yakında okunuyor.
      - Sunucu kapanınca liste gidiyor.
    - **Kurallar:** Sunucu şunları kontrol ediyor: kış açık mı, Kar Dede'ye mesafe, sahiplik ve kopya sayısı, giyili mi, günlük sınır, hız sınırı (2 kapasite, 0,5/sn).
  - **Kış ödül yolu (G18f):** `Products.WINTER_PATH`. Toplanan kar taneleri `data.snowflakes` içinde sayılır, kalıcıdır.
    - 10 → Kar İzi (`SnowTrail`), 25 → Kar Şapkası (`SnowHat`, yeni "beanie" şapka), 50 → "Kış Büyücüsü" unvanı, 100 → Kış Pelerini (`WinterCape`).
    - Eşyalar başarım ödülü olarak açılıyor (`Snow10/25/100`). Robux ile satılmazlar, butikte ilerlemeleriyle görünürler.
    - Unvan kayıtta tutulmuyor, sayıdan hesaplanıyor (`Products.titleFor`). Sunucu bunu `Title` niteliğine sabit bir kimlik olarak yazıyor. İstemci seviye rozetinde "⭐ 7 ❄️ Kış Büyücüsü" gösteriyor. Oyuncunun yazdığı hiçbir metin yok.
    - Panel: ağaç kartına dokununca açılıyor. Dört basamak, "Kar tanelerin: n" ve "Hepsi ücretsiz!" yazısı var.
  - **Kış Seti (G18f, Robux):** `Frost` seti; parçalar FrostHat, FrostCape, FrostAura, FrostTrail ve FrostMix. Fiyatlar diğer setlerle aynı: 29/49/69/39/79, tam set 179.
    - `Products.EVENT_SETS = { Frost = "WinterMix" }`. Sunucu (`EventService.onChanged`) ve istemci (`EventsClient.watch`), `Products.setEventActive` ile seti yalnızca etkinlik açıkken satışa alıyor.
    - Sahip olan etkinlikten sonra da giyebilir. Ödenmiş makbuz her zaman verilir. ID'ler 0 olduğu için Dashboard'da oluşturulana kadar "Yakında" görünür (liste: URUNLER.md).
  - **Geyikler ve kızak:** geyikler ve uçan kızak turu var.
- **Kurallar:** Ücretli şans yok. Topluluk ödülleri o anda sunucuda olan herkese gider. Her sayaç sunucuda tutulur ve hız sınırlıdır.

### Kış teaser alanı (etkinlikten önce)
- Meydanın kenarında, Slime Lab ve Volkan yollarının arasında (−32, −17) buzdan bir kubbe var. Kubbenin yarıçapı 7 stud, malzemesi yarı saydam cam. İçinde kış modelleri donmuş hâlde duruyor: WinterTree, KarDede, SnowBuddy, Reindeer, Sleigh, FrostDragon, SnowKitty. Oyuncu kubbeye giremiyor ama içini görüyor (motor testi 12 yönden ışın atıyor).
- Önünde, meydana bakan bir tabela var: "WINTER MIX · 19 Aralık'ta açılıyor · X gün kaldı". Tarih `Config.EventDates`'ten geliyor. Gün sayısı sunucu saatinden hesaplanıyor ve yukarı yuvarlanıyor, son gün "Yarın açılıyor!" yazıyor. Sahte geri sayım yok; tarih değişirse tabela da değişir.
- Kubbe en fazla 30 gün önceden görünüyor.
- **Başlangıç:** Etkinlik açıldığı anda buz üç çatlama sesiyle kırılıyor, parçalar saçılıyor ve 4 saniyede eriyip gidiyor. Geriye karlı zemin ve "Başladı! Ağacı, Kar Dede'yi ve kızağı bul · Bitmesine X gün var" tabelası kalıyor.
- **Bitiş:** Etkinlik bitince alan tamamen kaldırılıyor.
- Yer ve davranış saf `Shared.WinterTeaser` modülünde, testleri `tests/winterteaser.spec.luau`'da: yolların, nesnelerin ve görüş hatlarının dışında. Kurulumu `Server.WinterTeaserService`, tabela ve erime gösterisi `Client.WinterTeaserView` yapıyor. Studio'da `ForceEvent = "WinterMix"` verince erimiş hâli görünüyor.

## Büyüme (G18g)
- **Günlük hediye (G18d, kod):** `Shared.DailyGift` saf ve testli; kayıtta `data.daily = {last, streak, weeks}`. Gün, sunucu saatine göre UTC.
  - **Ödüller:** 1. gün 50 coin, 2. gün 80 coin, 3. gün her malzemeden 1 (Malzeme Paketi gibi; sığmayan stash'e gider), 4. gün 120 coin, 5. gün 60 XP, 6. gün 150 coin, 7. gün Sıcak Bere. Bere zaten varsa 250 coin.
  - **Bere:** Butikte başarı ürünü olarak görünüyor ("Günlük hediyeyi 7 gün üst üste al").
  - **Alış:** `ClaimDaily` remote'u. Sunucu mesafeyi (kutu ya da Kar Dede) ve günü kontrol ediyor, hız sınırı var.
  - **Panel:** 7 gün baştan görünüyor. Sonraki hediyeye kalan gerçek süre yazıyor. Açılış gösterisinde kutu sallanıyor, kapak uçuyor, ödül yükseliyor.
  - **Kim veriyor:** Meydandaki hediye kutusu (7.8, −7.8). Kışta kutu kalkıyor ve hediyeyi Kar Dede veriyor (21, −11): 25 stud, el sallıyor, 16 parça.
- **Günlük hediye:** Art arda giriş günleri 1–7, içerikleri sabit ve önceden görünür. Gün kaçırılırsa seri başa döner ama hiçbir şey kaybedilmez. Kışta hediyeyi Kar Dede verir, etkinlik dışında meydandaki hediye kutusu.
- **Arkadaş daveti (G18g, kod):** `Client.InviteView`. Pembe 👋 "Davet et" düğmesi seviye hapının sağında duruyor (`UiLayout.hud` içindeki `invite`, 48 px).
  - Düğme `SocialService:PromptGameInvite` açıyor.
  - Sadece `CanSendGameInviteAsync` true döner ve politika sosyal özelliklere izin verirse görünüyor. Herhangi bir çağrı başarısız olursa gizli kalıyor.
- **Arkadaşla oynama bonusu (G18g):** `Shared.FriendBonus` saf ve testli; sunucuda `Server.FriendService`.
  - Sunucu 30 sn'de bir aynı sunucudaki Roblox arkadaşlarını buluyor (`IsFriendsWithAsync`, çift başına önbellek; hata "arkadaş değil" sayılıyor).
  - Bir arkadaş 5 dakikadır buradaysa ikisi de +25 XP alıyor ("Arkadaşınla oynuyorsun").
  - En fazla saatte bir. Son bonus zamanı kayıtta (`data.friendBonusAt`), çıkıp girmek sıfırlamıyor.
- **Politika kontrolü (G18g):** `Shared.Policy.fromInfo` saf ve testli. `PolicyService` okunamazsa ya da alan eksikse oyuncu kısıtlı sayılıyor (güvenli taraf).
  - Sosyal: davet düğmesi ve sosyal bağlantılar sadece `AllowedExternalLinkReferences` varsa, Çin politikası yoksa ve içerik paylaşımı kapalı değilse görünüyor.
  - Satış: oyun ücretli şans ürünü satmıyor. `paidRandom` kuralı ileride böyle bir ürün olursa diye var. Diğer Robux satışları (kozmetik, şanssız) kısıtlı oyuncuda da görünüyor.
- **Dashboard adımları (planlayıcı yapar):** sunucu boyutu 14, özel sunucu, Kış Seti ürünleri.
