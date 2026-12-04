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
- Sonuçlar Pet ya da Gear olur, nadirliğe göre satılır: Common 15, Rare 30, Epic 60 coin. Gloop 2 coin eder, Keşif Defteri'ne sayılmaz.
- Malzeme fiyatları dükkânda 5–20 coin arası.
- Keşif Defteri arayüzü: bulunanlar + "???" kutuları + tamamlanma yüzdesi.
- Görseller: Sonuçlar temel modele parça/renk/boyut/parçacık efekti eklenerek üretilsin. Önce basit Part'larla yer tutucu, sonra Creator Store modelleri.

## Veri (ProfileStore)
coins, envanter, keşfedilen tarifler, istatistikler (toplam karışım vb.).

## Para kazanma (MVP'de sadece iki ürün)
- Game Pass: "Fast Cauldron" (2x hızlı pişme).
- Developer Product: "Ingredient Pack" (içeriği sabit ve önceden belli, şansa dayalı değil).
- Ücretsiz oyuncu her tarifi keşfedebilir; para sadece hızlandırır.

## Ölçüm (AnalyticsService)
first_brew, discovery, purchase olayları; oturum süresi, ertesi gün geri dönüş oranı.

## MVP'de olmayacaklar
Takas, iki kişilik tarifler, reklamlar, şansa dayalı ürünler, tüm sunuculara duyuru.
