# Ses haritası (G10j)

Hedef: Gözü kapalı oynayan bir çocuk bile ne olduğunu sesten anlasın ve heyecanlansın.

- **Kaynak:** Sesler Roblox Creator Store'daki ücretsiz lisanslı kütüphaneden seçilir. Telifli müzik veya izni belirsiz ses kullanılmaz.
- **ID'leri kullanıcı seçer:** Ajan sesleri dinleyemez. Seçilen ID'yi bu tablonun son sütununa ve `src/shared/SoundCatalog.luau` içindeki aynı anahtarın `ids` listesine yaz. Varyasyon için 2–3 ID olabilir.
- **Boş ID:** Ses sessizce atlanır. Studio'da tek bir uyarıda listelenir.
- **İlk seçim (2026-12-05):** ID'ler Creator Store aramasından isim ve süreye bakılarak seçildi; dinlenmedi. Pro Sound Effects, APM ve Roblox kütüphaneleri tercih edildi. Kulağa kötü gelen sesi kullanıcı söyleyince aynı aramadan bir sonrakiyle değiştir. Boş kalanlar (uygun sonuç yoktu): `crowd.wow`, `ui.boop`, `music.plaza`, `pet.idle`. `ingredient.BubbleTea` 6 sn; uzun gelirse kısa bir slurp ile değiştir.
- **Ses seviyesi:** 0–1 arası taban değerdir. Oyuncunun grup ayarıyla (Music / SFX / UI / Ambience) çarpılır, ana grupta compressor vardır.
- **Senkron:** Mix anı sırası G10f ile senkron: beep → pipe → bubble → tick ×3 → explode → riser (sinematik) → drumroll (siluet) → iki malzeme imzası üst üste → nadirlik vuruşu (Epic'te + crowd.wow).

| anahtar | an | istenen his | süre | grup | ses seviyesi | Creator Store'da aranacak kelimeler | asset ID |
|---|---|---|---|---|---|---|---|
| `ingredient.Kitten` | Kitten toplanır / kazana düşer | sevimli, kısa miyav | 0,5 sn | SFX | 0.7 | cute kitten meow short | 134699420140804 |
| `ingredient.Shark` | Shark toplanır / kazana düşer | komik ısırık "çomp" | 0,4 sn | SFX | 0.7 | cartoon chomp bite | 115878657073501 |
| `ingredient.Slime` | Slime toplanır / kazana düşer | vıcık "squish" | 0,4 sn | SFX | 0.7 | slime squish wet | 123010080760049, 136245657785120 |
| `ingredient.BubbleTea` | BubbleTea toplanır / kazana düşer | pipetten "slurp" | 0,6 sn | SFX | 0.7 | straw slurp drink | 140468384563217 |
| `ingredient.Rocket` | Rocket toplanır / kazana düşer | "fşşşuu" kalkış | 0,7 sn | SFX | 0.6 | cartoon rocket whoosh | 9126010351, 9126009951 |
| `ingredient.DinoEgg` | DinoEgg toplanır / kazana düşer | yumurta çatlaması | 0,5 sn | SFX | 0.7 | egg crack cartoon | 9113959343, 9113959332 |
| `ingredient.Glitter` | Glitter toplanır / kazana düşer | parıltı ışıltısı | 0,6 sn | SFX | 0.6 | magic sparkle twinkle | 117011707307950 |
| `ingredient.Rainbow` | Rainbow toplanır / kazana düşer | tatlı arp glissando | 0,8 sn | SFX | 0.6 | harp glissando short magic | 9116394545 |
| `ingredient.Plushie` | Plushie toplanır / kazana düşer | oyuncak "squeak" | 0,4 sn | SFX | 0.7 | squeaky toy squeak | 9125994570, 9125994553 |
| `ingredient.Squishy` | Squishy toplanır / kazana düşer | yumuşak sıkma | 0,5 sn | SFX | 0.7 | squishy toy squeeze soft | 87295773843957, 128710847750782 |
| `mix.beep` | Mix'e basılır, bilgisayar | neşeli bilgisayar bipleri | 0,6 sn | SFX | 0.6 | retro computer beeps cute | 9113880475 |
| `mix.pipe` | Malzeme borudan akar | boruda kayma + fokurtu | 0,8 sn | SFX | 0.6 | pipe whoosh bubbles tube | 9113604979 |
| `mix.bubble` | Kazan kaynar | kalın fokurtu | 2–4 sn | SFX | 0.6 | cauldron bubbling potion | 9120308662 |
| `mix.tick` | 3-2-1 geri sayım | tik-tak, giderek tizleşen | 0,2 sn | SFX | 0.6 | clock tick single cartoon | 134410911353980 |
| `mix.riser` | Sinematik kamera başlar | yükselen gerilim | 1,5–3 sn | SFX | 0.5 | cartoon riser tension build up short | 101937236820642 |
| `mix.drumroll` | Siluet görünür | davul trampeti | 0,6 sn | SFX | 0.6 | drum roll short snare | 4718483268 |
| `mix.explode` | Kazan patlar | yumuşak "puf" + konfeti | 0,8 sn | SFX | 0.25 | magic poof puff confetti pop | 9116406610, 9116405618 |
| `rarity.Common` | Common açılış | kısa tatlı çan | 0,6 sn | SFX | 0.7 | single bell ding cute | 9116395089 |
| `rarity.Rare` | Rare açılış | parıltılı arpej | 1,2 sn | SFX | 0.75 | sparkle arpeggio magic win | 1840076509 |
| `rarity.Epic` | Epic açılış (başkalarına da kısık duyulur) | büyük fanfar | 2,5 sn | SFX | 0.8 | fanfare short orchestral win kids | 1844584698 |
| `crowd.wow` | Epic açılışa ek | kalabalık "vaaay" | 1,5 sn | SFX | 0.5 | crowd wow amazed kids |  |
| `gloop` | Gloop çıkar | komik "blorp" + boing (ceza gibi değil) | 1 sn | SFX | 0.7 | cartoon blorp boing funny | 2772396665 |
| `mix.other` | Başka oyuncu karıştırır (3D, kazandan) | uzaktan fokurtu | 1 sn | SFX | 0.4 | cauldron bubble short | 9120308662 |
| `coin.small` | Az coin gelir | tek şıngırtı | 0,2 sn | SFX | 0.5 | coin pickup single cartoon | 135483737426662 |
| `coin.big` | Çok coin gelir | dolu şıngırtı yağmuru | 0,8 sn | SFX | 0.6 | coins shower jackpot short | 133570405319995 |
| `purchase` | Dükkândan alım | "ka-ching" kasa | 0,6 sn | SFX | 0.6 | cash register ka ching | 134810204798705 |
| `discovery.reward` | İlk keşif ödülü | küçük zafer jingle'ı | 1,5 sn | SFX | 0.7 | achievement unlocked jingle kids | 105193542038988 |
| `billboard.drop` | Billboard'a isim düşer | "tıng" + konfeti | 0,6 sn | SFX | 0.5 | notification pop chime | 17669542615 |
| `ui.click` | Buton tıklama | yumuşak tık | 0,1 sn | UI | 0.5 | ui click soft bubble | 15675059323 |
| `ui.open` | Panel açılır | "vuup" yukarı | 0,25 sn | UI | 0.5 | ui pop open whoosh soft | 15674975792 |
| `ui.close` | Panel kapanır | "vuup" aşağı | 0,25 sn | UI | 0.4 | ui close swoosh soft | 15675012262 |
| `ui.pop` | Malzeme yuvaya oturur | tatlı "pop" | 0,15 sn | UI | 0.6 | bubble pop cute ui | 132948338000932 |
| `ui.boop` | Yanlış/eksik seçim | yumuşak "boop" (asla sert hata değil) | 0,2 sn | UI | 0.5 | soft boop ui negative cute |  |
| `ambience.Plaza` | Meydan | kazan fokurtusu | döngü | Ambience | 0.35 | cauldron bubbling loop ambience | 9120308662 |
| `ambience.Volcano` | Volkan | derin uğultu, çıtırtı | döngü | Ambience | 0.4 | volcano rumble lava crackle loop | 9112823197 |
| `ambience.Ocean` | Okyanus | dalga, martı | döngü | Ambience | 0.4 | ocean waves seagulls loop | 93281700241946 |
| `ambience.SlimeLab` | Slime Lab | fokurtu, laboratuvar uğultusu | döngü | Ambience | 0.4 | lab bubbling hum loop sci fi | 9120559256 |
| `ambience.ToyMarket` | Oyuncak Pazarı | müzik kutusu, hafif kalabalık | döngü | Ambience | 0.4 | music box loop market crowd light | 9043210085 |
| `music.plaza` | Arka plan müziği (sinematikte kısılır) | sakin, neşeli | döngü | Music | 0.4 | happy calm kids loop music whimsical |  |
| `pet.idle` | Takipçi pet arada bir | çok kısık mini ses (pet'in malzemesine göre) | 0,3 sn | SFX | 0.15 | (malzeme imzaları kısık çalınır, ayrı ID gerekmez) |  |
| `egg.fly` | Gizemli yumurta haritaya uçar | "vuuuş" uzaklaşan | 1,2 sn | SFX | 0.6 | magic whoosh fly away sparkle | 15675024286 |
| `egg.land` | Yumurta yere iner | yumuşak "tok" | 0,3 sn | SFX | 0.5 | soft thud cartoon land | 9120903990 |
| `egg.hint` | Sıcak-soğuk ipucu (yaklaştıkça sıklaşır) | "bip" sonar | 0,15 sn | SFX | 0.45 | sonar ping soft cute | 6011559008 |
| `egg.crack` | Yumurtaya vuruş (3 kez) | çatlama, giderek büyük | 0,3 sn | SFX | 0.7 | egg crack hit cartoon | 9113959071, 9113958797 |
| `egg.break` | Yumurta kırılır | patlama + konfeti | 0,8 sn | SFX | 0.7 | egg shatter magic pop | 9125640290 |
