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
- 30 tarif. Tarifler `src/shared/Recipes.luau` içinde saf veri olsun (anahtar = sıralanmış malzeme çifti). Bilinmeyen çiftler komik bir "Gloop" sonucu verir.
- Tarif modülü (`src/shared/Recipes.luau`): 30 tarif = 29 farklı çift + 1 aynı malzeme çifti (Cat+Cat → Mega Cat). Toplam 55 olası çiftin geri kalanı Gloop verir.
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
- **Malzeme noktaları:** Sayı oyuncu sayısına göre ölçeklenir: oyuncu başına 2, en az 10. Noktalar merkez çevresinde halkalar halinde dizilir. Toplanan nokta 5 saniye sonra rastgele bir malzemeyle yenilenir.
- **Kazan:** Pişirme durumu oyuncu başınadır. Aynı kazanı birden fazla oyuncu aynı anda kullanabilir, ama her oyuncunun aynı anda tek bir pişirmesi olabilir. Pişme 5 saniye sürer. En az bir oyuncu pişirirken kazanda alev efekti görünür.
- **Dükkân:** Malzemeler coin ile alınır. Yeni oyuncu 20 coin ile başlar.
- **Etkileşim mesafesi:** İstemcide 12 stud. Sunucu gecikme payıyla 18 stud'a kadar kabul eder ve konumu her zaman kendi `HumanoidRootPart` kaydından okur.
- **Sonuçlar:** Pet ve Gear'lar 10 slotluk malzeme envanterinden ayrı bir koleksiyonda adet olarak tutulur. Bir tanesi kuşanılabilir: Pet omzun yanında süzülür, Gear önde tutulur (karakter başına tek Part).

## Arayüz (istemci)
- **Ölçekleme:** Tasarım 800x450 "tasarım pikseli" üzerine yapıldı. `UIScale` ekran boyutuna göre 0.7–1.6 arasında ölçekler. Butonlar en az 40 tasarım pikseli yüksekliğinde (dokunmatik).
- **Ekran yerleşimi:**
  - Sol üstte coin.
  - Sağ üstte "Items" ve "Book %" butonları.
  - Alt ortada 2x5 malzeme çantası, "Mix!" butonu ve pişirme ilerleme çubuğu. Mobilde joystick ve zıplama butonunun arasına sığacak şekilde.
- **Etkileşim:** ProximityPrompt kullanılır (dokunmatik, klavye ve gamepad). Noktada "Pick up", kazanda "Mix", dükkânda "Open". Dükkân paneli oyuncu uzaklaşınca kapanır.
- **Karıştırma:** Çantadan iki malzemeye dokunulur, kazanın yanında "Mix!" butonuna ya da kazan prompt'una basılır.
- **Satış:** Satış iki dokunuşla onaylanır ("Tap to confirm"), yanlışlıkla satış olmasın. Dükkân fiyatları her zaman görünür.
- **Keşif Defteri:** 30 kutu. Bulunanlar adı ve malzemeleriyle görünür, bulunmayanlar "???" olarak kalır. Üstte tamamlanma yüzdesi var.
- **Bildirimler:**
  - Sonuç penceresi (yeni keşifte ödül miktarıyla).
  - Sunucu duyurusu bandı (sıralı, 4 sn).
  - Kısa uyarılar ("Get closer!").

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
first_brew, discovery, purchase olayları; oturum süresi, ertesi gün geri dönüş oranı.

## MVP'de olmayacaklar
Takas, iki kişilik tarifler, reklamlar, şansa dayalı ürünler, tüm sunuculara duyuru.
