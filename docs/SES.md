# Ses haritası (G10j)

Hedef: Gözü kapalı oynayan bir çocuk bile ne olduğunu sesten anlasın ve heyecanlansın.

- **Kaynak:** Sesler Roblox Creator Store'daki ücretsiz lisanslı kütüphaneden seçilir. Telifli müzik veya izni belirsiz ses kullanılmaz.
- **ID'leri kullanıcı seçer:** Ajan sesleri dinleyemez. Seçilen ID'yi bu tablonun son sütununa ve `src/shared/SoundCatalog.luau` içindeki aynı anahtarın `ids` listesine yaz. Varyasyon için 2–3 ID olabilir.
- **Boş ID:** Ses sessizce atlanır. Studio'da tek bir uyarıda listelenir.
- **Geçici sesler:** "(geçici)" yazanlar Roblox'un yerleşik test sesleridir; gerçek seçimle değiştirilmeli.
- **Ses seviyesi:** 0–1 arası taban değerdir. Oyuncunun grup ayarıyla (Music / SFX / UI / Ambience) çarpılır, ana grupta compressor vardır.
- **Senkron:** Mix anı sırası G10f ile senkron: beep → pipe → bubble → tick ×3 → explode → riser (sinematik) → drumroll (siluet) → iki malzeme imzası üst üste → nadirlik vuruşu (Epic'te + crowd.wow).

| anahtar | an | istenen his | süre | grup | ses seviyesi | ölçülen seviye | Creator Store'da aranacak kelimeler | asset ID |
|---|---|---|---|---|---|---|---|---|
| `ingredient.Kitten` | Kitten toplanır / kazana düşer | sevimli, kısa miyav | 0,5 sn | SFX | 0.7 | ölçülmedi | cute kitten meow short | 134699420140804 |
| `ingredient.Shark` | Shark toplanır / kazana düşer | komik ısırık "çomp" | 0,4 sn | SFX | 0.7 | ölçülmedi | cartoon chomp bite | 115878657073501 |
| `ingredient.Slime` | Slime toplanır / kazana düşer | vıcık "squish" | 0,4 sn | SFX | 0.7 | ölçülmedi | slime squish wet | 123010080760049, 136245657785120 |
| `ingredient.BubbleTea` | BubbleTea toplanır / kazana düşer | pipetten "slurp" | 0,6 sn | SFX | 0.7 | ölçülmedi | straw slurp drink | 140468384563217 |
| `ingredient.Rocket` | Rocket toplanır / kazana düşer | "fşşşuu" kalkış | 0,7 sn | SFX | 0.4 | ölçülmedi | cartoon rocket whoosh | 9126010351, 9126009951 |
| `ingredient.Pearl` | İnci toplanır / kazana düşer | parlak "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | magic pickup sparkle | (geçici) |
| `ingredient.RainbowDust` | Gökkuşağı Tozu toplanır / kazana düşer | parlak "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | magic pickup sparkle | (geçici) |
| `ingredient.LavaCrystal` | Lav Kristali toplanır / kazana düşer | parlak "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | crystal pickup chime | (geçici) |
| `ingredient.SlimeCore` | Slime Çekirdeği toplanır / kazana düşer | parlak "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | gooey magic pickup | (geçici) |
| `ingredient.CloudPuff` | Bulut Pofu toplanır / kazana düşer | parlak "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | soft fluffy pickup | (geçici) |
| `ingredient.Snowflake` | Kar Tanesi toplanır / kazana düşer (G18e) | ince buz "çın" | 0,5 sn | SFX | 0.6 | ölçülmedi | icy crystal tinkle | (geçici) |
| `ingredient.Carrot` | Havuç bulunur / kazana düşer (G18j) | gevrek "kırt" | 0,4 sn | SFX | 0.6 | ölçülmedi | crunchy carrot snap | (geçici) |
| `ingredient.Coal` | Kömür bulunur / kazana düşer (G18j) | tok "tak" | 0,4 sn | SFX | 0.6 | ölçülmedi | dull stone clack | (geçici) |
| `secret.hint` | Gizli elementin yanında (3B, 2 sn arayla) | hafif ışıltı | 0,5 sn | SFX | 0.25 | ölçülmedi | soft magic twinkle | (geçici) |
| `secret.found` | Bir element türü ilk kez bulununca | kısa zafer | 1,5 sn | SFX | 0.45 | ölçülmedi | secret found jingle kids | (geçici) |
| `ingredient.DinoEgg` | DinoEgg toplanır / kazana düşer | yumurta çatlaması | 0,5 sn | SFX | 0.45 | ölçülmedi | egg crack cartoon | 9113959343, 9113959332 |
| `ingredient.Glitter` | Glitter toplanır / kazana düşer | parıltı ışıltısı | 0,6 sn | SFX | 0.6 | ölçülmedi | magic sparkle twinkle | 117011707307950 |
| `ingredient.Rainbow` | Rainbow toplanır / kazana düşer | tatlı arp glissando | 0,8 sn | SFX | 0.6 | ölçülmedi | harp glissando short magic | 9116394545 |
| `ingredient.Plushie` | Plushie toplanır / kazana düşer | oyuncak "squeak" | 0,4 sn | SFX | 0.7 | ölçülmedi | squeaky toy squeak | 9125994570, 9125994553 |
| `ingredient.Squishy` | Squishy toplanır / kazana düşer | yumuşak sıkma | 0,5 sn | SFX | 0.7 | ölçülmedi | squishy toy squeeze soft | 87295773843957, 128710847750782 |
| `mix.beep` | Mix'e basılır, bilgisayar | neşeli bilgisayar bipleri | 0,6 sn | SFX | 0.25 | dosya tepe 0.5 | retro computer beeps cute | 9120917604 (stüdyo kaydı, G16c) |
| `mix.pipe` | Malzeme borudan akar | boruda kayma + fokurtu | 0,8 sn | SFX | 0.6 | ölçülmedi | pipe whoosh bubbles tube | 9113604979 |
| `mix.bubble` | Kazan kaynar | kalın fokurtu | 2–4 sn | SFX | 0.6 | ölçülmedi | cauldron bubbling potion | 9120308662 |
| `mix.tick` | 3-2-1 geri sayım | tik-tak, giderek tizleşen | 0,2 sn | SFX | 0.5 | dosya tepe 0.5 | clock tick single cartoon | 9120917978 (stüdyo kaydı, G16c) |
| `mix.riser` | Sinematik kamera başlar | yükselen gerilim | 1,5–3 sn | SFX | 0.45 | ölçülmedi | cartoon riser tension build up short | 132381858621446 |
| `mix.drumroll` | Siluet görünür | davul trampeti | 0,6 sn | SFX | 0.45 | ölçülmedi | drum roll short snare | 1840444182 (8,3 sn; sonuç açılınca durdurulur) |
| `mix.explode` | Kazan patlar | yumuşak "puf" + konfeti | 0,8 sn | SFX | 0.25 | ölçülmedi | magic poof puff confetti pop | 9116406610, 9116405618 |
| `rarity.Common` | Common açılış | kısa tatlı çan | 0,6 sn | SFX | 0.8 | dosya tepe 0.65 | single bell ding cute | 1841210107 (stüdyo kaydı, G16c) |
| `rarity.Rare` | Rare açılış | parıltılı arpej | 1,2 sn | SFX | 0.75 | dosya tepe 0.8 | sparkle arpeggio magic win | 1840525338 (stüdyo kaydı, G16c) |
| `rarity.Epic` | Epic açılış (başkalarına da kısık duyulur) | büyük fanfar | 2,5 sn | SFX | 0.8 | dosya tepe 0.8 | fanfare short orchestral win kids | 1836860398 (stüdyo kaydı, G16c) |
| `crowd.wow` | Epic açılışa ek | kalabalık "vaaay" | 1,5 sn | SFX | 0.45 | ölçülmedi | crowd wow amazed kids | 126615573673174 |
| `gloop` | Gloop çıkar | komik "blorp" + boing (ceza gibi değil) | 1 sn | SFX | 0.7 | dosya tepe 0.42 | cartoon blorp boing funny | 9114519462 (stüdyo kaydı, G16c) |
| `mix.other` | Başka oyuncu karıştırır (3D, kazandan) | uzaktan fokurtu | 1 sn | SFX | 0.4 | ölçülmedi | cauldron bubble short | 9120308662 |
| `coin.small` | Az coin gelir | tek şıngırtı | 0,2 sn | SFX | 0.6 | dosya tepe 0.55 | coin pickup single cartoon | 9117885276 (stüdyo kaydı, G16c) |
| `coin.big` | Çok coin gelir | dolu şıngırtı yağmuru | 0,8 sn | SFX | 0.6 | dosya tepe 0.55 | coins shower jackpot short | 9113728625 (stüdyo kaydı, G16c) |
| `purchase` | Dükkândan alım | "ka-ching" kasa | 0,6 sn | SFX | 0.6 | dosya tepe 0.6 | cash register ka ching | 9113728049 (stüdyo kaydı, G16c) |
| `discovery.reward` | İlk keşif ödülü | küçük zafer jingle'ı | 1,5 sn | SFX | 0.65 | dosya tepe 0.7 | achievement unlocked jingle kids | 1842312835 (stüdyo kaydı, G16c) |
| `billboard.drop` | Billboard'a isim düşer | "tıng" + konfeti | 0,6 sn | SFX | 0.5 | dosya tepe 0.5 | notification pop chime | 9119377942 (stüdyo kaydı, G16c) |
| `ui.click` | Buton tıklama | yumuşak tık | 0,1 sn | UI | 0.4 | dosya tepe 0.45 | ui click soft bubble | 9120917861 (stüdyo kaydı, G16c) |
| `ui.open` | Panel açılır | "vuup" yukarı | 0,25 sn | UI | 0.25 | dosya tepe 0.45 | ui pop open whoosh soft | 9119377608 (stüdyo kaydı, G16c) |
| `ui.close` | Panel kapanır | "vuup" aşağı | 0,25 sn | UI | 0.25 | dosya tepe 0.45 | ui close swoosh soft | 9119377637 (stüdyo kaydı, G16c) |
| `ui.pop` | Malzeme yuvaya oturur | tatlı "pop" | 0,15 sn | UI | 0.4 | dosya tepe 0.45 | bubble pop cute ui | 9112872239 (stüdyo kaydı, G16c) |
| `ui.boop` | Yanlış/eksik seçim | yumuşak "boop" (asla sert hata değil) | 0,2 sn | UI | 0.25 | dosya tepe 0.45 | soft boop ui negative cute | 9120917438 (stüdyo kaydı, G16c) |
| `ui.whoosh` | "+1" uçuşu: eşya ikonu hedef butona uçar | yumuşak, kısa "vuş" | 0,3 sn | UI | 0.35 | ölçülmedi | soft whoosh swish ui cute | (geçici) |
| `ambience.Plaza` | Meydan | kuşlar + hafif rüzgâr | döngü | Ambience | 0.08 | ölçülmedi | cauldron bubbling loop ambience | (bilerek boş, uyarı yok) |
| `ambience.Volcano` | Volkan | kabarcık/fokurdama, daha pes (hız 0.85) | döngü | Ambience | 0.08 | ölçülmedi | volcano rumble lava crackle loop | 318794788 |
| `ambience.Ocean` | Okyanus | dalgalar | döngü | Ambience | 0.08 | ölçülmedi | ocean waves seagulls loop | 137826155053556 |
| `ambience.SlimeLab` | Slime Lab | kabarcık/fokurdama | döngü | Ambience | 0.08 | ölçülmedi | lab bubbling hum loop sci fi | 318794788 |
| `ambience.ToyMarket` | Oyuncak Pazarı | rüzgâr çanları (melodili: yarım seviye) | döngü | Ambience | 0.04 | ölçülmedi | music box loop market crowd light | (bilerek boş, uyarı yok) |
| `jingle.discover` | Yeni keşif anı (crowd.wow ve keşif fanfarıyla birlikte) | kısa, neşeli müzik parçası | 1–2 sn | Music | 0.45 | ölçülmedi | happy short jingle kids success | (boş, kullanıcı seçecek) |
| `music.event` | Saat başı etkinlik süresince (ileride) | neşeli etkinlik müziği | döngü | Music | 0.3 | ölçülmedi | upbeat happy kids event loop | (boş, kullanıcı seçecek) |
| `pet.idle` | Takipçi pet arada bir | çok kısık mini ses (pet'in malzemesine göre) | 0,3 sn | SFX | 0.15 | ölçülmedi | (malzeme imzaları kısık çalınır, ayrı ID gerekmez) | (bilerek boş, uyarı yok) |
| `egg.fly` | Gizemli yumurta haritaya uçar | "vuuuş" uzaklaşan | 1,2 sn | SFX | 0.6 | ölçülmedi | magic whoosh fly away sparkle | 15675024286 |
| `egg.land` | Yumurta yere iner | yumuşak "tok" | 0,3 sn | SFX | 0.5 | ölçülmedi | soft thud cartoon land | 17208204604 (132948338000932 bir ses değil: "Asset type does not match", kaldırıldı) |
| `egg.hint` | Sıcak-soğuk ipucu: yalnızca 60 stud içinde, en sık 0,7 sn, ses %25–60, menü açıkken ve 45 sn sonra susar (`Shared.EggHint`) | "bip" sonar | 0,15 sn | SFX | 0.6 | dosya tepe 0.38 | sonar ping soft cute | 1842312856 (stüdyo kaydı, G16c) |
| `egg.crack1` | Yumurtaya 1. vuruş | kısa çatlama, ton setinden D5 | 0,3 sn | SFX | 0.5 | dosya tepe 0.55 | (ton seti) | 9113959343 (stüdyo kaydı, G16c) |
| `egg.crack2` | Yumurtaya 2. vuruş | biraz daha büyük, E5 | 0,3 sn | SFX | 0.5 | dosya tepe 0.55 | (ton seti) | 9113959071 (stüdyo kaydı, G16c) |
| `egg.crack3` | Yumurtaya 3. vuruş | en büyük, G5 | 0,3 sn | SFX | 0.5 | dosya tepe 0.55 | (ton seti) | 9113958649 (stüdyo kaydı, G16c) |
| `egg.break` | Yumurta kırılır | patlama + konfeti | 0,8 sn | SFX | 0.7 | ölçülmedi | egg shatter magic pop | 9125640290 |
| `mix.effect` | Mix Efekti giyiliyken kazan patlar (mix.explode'un yerine) | parıltılı "puf" | 0,8 sn | SFX | 0.25 | ölçülmedi | magic sparkle poof | 9116405618 |
| `equip.on` | Oyuncu kendisi bir şey giyer | kısa, yumuşak "pop" | 0,2 sn | SFX | 0.4 | dosya tepe 0.5 | soft equip pop cute | 9113842305 (stüdyo kaydı, G16c) |
| `equip.off` | Oyuncu kendisi bir şey çıkarır | kısa, yumuşak, aşağı | 0,2 sn | SFX | 0.35 | dosya tepe 0.5 | soft unequip pop | 9113842150 (stüdyo kaydı, G16c) |
| `equip.trail` | İzle koşmaya başlayınca (en az 3 sn arayla) | kısık "vınn" | 0,3 sn | SFX | 0.15 | ölçülmedi | soft whoosh short | (geçici) |

## Aday ses ID'leri (2026-12-05) – Studio'da dinleyip seçilecek
Bu sesler Roblox'un açık Toolbox API'si ile bulundu. Her birinde şunlar API'den doğrulandı:
- Asset türü **Audio** (typeId 3).
- Yükleyen **Roblox** (creator id 1) ya da Roblox'un lisanslı ses kütüphanesi **APMOfficial** (id 7462718749). İkisi de herkese açık ve her deneyimde kullanılabilir.
- Süre (saniye).

**Seslerin hiçbiri dinlenmedi.** Toolbox → Audio'da dinleyip uygun olanı `SoundCatalog.luau`'ya `rbxassetid://<id>` olarak yazın. Ses ilkesi (0.5): yumuşak, kısa, ani ve yüksek değil. Yükleyeni Roblox ya da APMOfficial olmayan bir ses seçilirse, sahibi kullanım izni vermemişse oyunda çalmaz.

| Anahtar | Aday (ID – ad – süre) | Not |
|---|---|---|
| `mix.beep` | 16480579431 – Roblox_Pinball_8Bit_Blip_05 – 1 sn<br>16480580213 – Roblox_Pinball_8Bit_Blip_01 – 1 sn<br>16480579910 – Roblox_Pinball_8Bit_Blip_03 – <1 sn | 139269642352374 (ton seti) |
| `mix.drumroll` | 1842251033 – Snare Drum Roll – 9 sn<br>1840444182 – Drum Rolls (A) – 8 sn<br>1846419126 – Drum Roll Off B – 8 sn | APM. Hepsi uzun; kod bunları silüet süresi kadar çalıp kesmeli (ya da `TimePosition` ile kısaltılmalı). |
| `mix.riser` | 16480578169 – Roblox_Pinball_8Bit_Riser_01 – 2 sn<br>16480578036 – Roblox_Pinball_8Bit_Riser_02 – 3 sn<br>16480577565 – Roblox_Pinball_8Bit_Riser_04 – 3 sn | Yükleyen Roblox. Kamera hareketine uygun süre. |
| `ui.open` | 15675055424 – Roblox_UI_Cute_Pop – 3 sn | 129480761868929 (ton seti) |
| `ui.close` | 16480568821 – Roblox_Pinball_Bumper_Soft_Click_01 – 1 sn<br>16480568432 – Roblox_Pinball_Bumper_Soft_Click_03 – 1 sn | 122079322691370 (ton seti) |
| `ui.boop` | **Uygun aday bulunamadı.** | 86065787319739 (ton seti) |
| `crowd.wow` | **Uygun aday bulunamadı.** | En yakın sonuçlar: 1836848522 – Let's Celebrate – 5 sn (kutlama jingle'ı, kalabalık sesi değil) ve 1844574679 – Jubelnde Menge – 37 sn (tezahürat yapan kalabalık; uzun, kesilmesi gerekir). Toolbox'ta "crowd ooh" / "audience wow" ile elle aranmalı. |

**ID'si olmayan diğer sesler** (bu listede yok): `ambience.Plaza`, `ambience.Volcano`, `ambience.Ocean`, `ambience.SlimeLab`, `ambience.ToyMarket`, `pet.idle`, `egg.land`.

### Seçilen ID'ler (kullanıcı seçti, 2026-12-05)
- Tablodaki "asset ID" sütununa ve `SoundCatalog.luau`'ya işlendi. Hepsinin **Audio** türünde olduğu API'den doğrulandı.
- **Yükleyenler:**
  - Roblox: `ui.boop`.
  - APMOfficial: `mix.drumroll`.
  - Diğerleri Creator Store'da yayında olan kullanıcı sesleri.
- **Özel davranışlar:**
  - `mix.drumroll`: 8,3 sn'lik dosya; sonuç açıldığı anda kısa bir sönmeyle durdurulur (`Sfx.stop`).
  - `egg.land`: Eski ID'si (132948338000932) ses değildi ("Asset type does not match"). Yedek ID `17208204604` doğrudan ana ID oldu. `SoundCatalog.FALLBACK` şimdilik boş; mekanizma duruyor.
  - `ambience.Volcano` ile `ambience.SlimeLab` aynı lav fokurtusu döngüsünü kullanır.
- **Bilerek boş bırakılanlar:** `ambience.Plaza`, `ambience.ToyMarket` ve `pet.idle` (`SoundCatalog.OPTIONAL`). Studio uyarısında listelenmezler.

### Ses yaklaşımı değişti (2026-12-05)
- **Sürekli müzik kaldırıldı:** `music.plaza` silindi. Daha önce seçilen ID (129430937148103) artık kullanılmıyor. Müzik sadece anlık çalar:
  - `jingle.discover`: Yeni keşifte.
  - `music.event`: Saat başı etkinliklerde (ileride).
  - İkisinin de ID'si boş; kullanıcı seçecek.
- **Ortam sesleri:** Her bölgenin kendi doğal sesi var.
  - En fazla 0.08.
  - Bölgenin merkezinde 3B çalar (InverseTapered: 15 stud'a kadar tam, 60 stud'da sıfır).
  - Bölgeler arası geçişte 1,5 sn'de kayarak değişir.
  - Volcano ile Slime Lab aynı fokurdamayı kullanır; Volcano'nunki 0.85 hızla daha pes çalar.
- **Ducking:** Karıştırma ve sonuç gösterisi boyunca ortam sesleri 0,4 sn'de %40'a iner, bitince 1 sn'de geri gelir.
- **Ayarlar:** İki kaydırıcı var: **Ortam** (varsayılan 60) ve **Efektler** (varsayılan 100; SFX, UI ve anlık müzik).
- **Tek yerden ayar:** Bütün seviyeler `SoundCatalog.luau`'da: ses başına `entry(...)` satırı, ayrıca `DEFAULT_SETTINGS`, `DUCK`, `AMBIENCE`, `LOOP_SPEED` tabloları.


## Ses dengesi (G14c, 2026-12-05)
Hedef: Ses dengeli ve yorucu değil, her an ne olduğunu anlatıyor; hiçbir ses diğerini bastırmıyor. Kurallar saf `Shared.SoundMixer` modülünde (testli), uygulayan `Client.Sfx`.

**Ölçüm**
- **Araç:** Studio'da Play'e bas ve komut satırına `workspace:SetAttribute("MeasureSounds", true)` yaz.
  - Her ses sırayla, tek başına ve oyundaki seviyesinde çalar (ayar kaydırıcıları hariç).
  - Çalarken `PlaybackLoudness` örneklenir.
  - Output'a her ses için `[SoundLevel] key avg peak gain şimdi -> önerilen` satırı yazılır. Sonunda `docs/SES_SEVIYELERI.md` için bir tablo ve `SoundCatalog.GAINS` satırları basılır.
- **Hedef seviyeler** (ortalama PlaybackLoudness, `SoundMixer.TARGET`), yüksekten kısığa: nadirlik 220 > ödül/coin 190 > mix 160 > malzeme 140 > ekipman 120 > UI 90 > ortam 40.
- **Kazanç:** Her anahtarın bir `gain` çarpanı var (0,25–3). Ölçülene kadar 1. Ajan sesleri dinleyemediği ve ölçemediği için kütüphane seslerinin `gain`'leri Studio ölçümünden sonra yazılacak; tablodaki "ölçülen seviye" sütunu o zaman dolar.

**Ortam**
- Aynı anda tek bölge ortamı duyulur: gökyüzü ağırlığı en büyük olan bölge (`SoundMixer.ambienceLevels`).
- Ortam sesleri artık 2B; 3B döngülerin üst üste binmesi kalktı.
- Bölge değişince 1,5 sn'de, gökyüzü geçişiyle aynı anda kayarak değişir.
- Döngü rastgele bir noktadan başlar; ek yeri herkeste aynı anda duyulmaz.
- Melodili ortamlar (`SoundCatalog.MUSICAL_AMBIENCE`, şimdilik Oyuncak Pazarı'nın çanları) ortam seviyesinin yarısında çalar.
- Karıştırma ve sonuç gösterisinde ortam kısılır (ducking), sonra yavaşça geri gelir.

**Ekipman**
- Giy/çıkar: tek, kısa, yumuşak ses (`equip.on` / `equip.off`). Sadece oyuncunun kendi eylemi ses çıkarır; girişte, yeniden doğuşta ya da kayıt yüklenince kendiliğinden giyilenler sessizdir.
- Aura ve pelerin sessiz. İz: koşmaya başlarken kısık bir "vınn" (`equip.trail`), en az 3 sn arayla.
- Mix Efekti kazandaki patlama sesinin **yerine** çalar (`mix.effect`); iki patlama üst üste çalmaz.
- Başka oyuncuların ekipman sesleri sadece 20 stud içinde ve %50 kısık duyulur (`Sfx.play(..., { otherDistance = d })`).
- Satın alma: sunucu onaylayınca tek bir "ka-ching" (`purchase`). Coin onay düğmesinde tık sesi çalmaz. Ürünü giyince `equip.on` gelir.

**Genel**
- Aynı anda en fazla 12 ses. Sınır dolunca en düşük öncelikli (eşitse en eski) ses kesilir; yeni ses hepsinden önemsizse çalmaz.
- Öncelik: nadirlik > mix (ödül, coin, satın alma dahil) > ekipman > malzeme > UI > ortam.
- Her tek seferlik sesin bekleme süresi var (spam önleme; test kontrol ediyor).


## Ses kimliği: tek ton (G14d, 2026-12-05)
- **Karar:** Bütün tonlu sesler tek aileden ve tek tondan: **Do majör pentatonik (C D E G A)**. Set `scripts/ses-seti/uret.py` ile üretildi (`assets/sesler/*.ogg`, 22 ses) ve kullanıcı tarafından yüklendi; ID'ler `~/oyunlar/ses-idleri.json`.
- **Bağlama:** `scripts/ses-idlerini-bagla.py` her anahtara tek ID yazar ve o anahtardaki eski kütüphane seslerini kaldırır; bu tabloda "asset ID" sütunu "(ton seti)" olarak güncellenir. Yeniden yükleme olursa betik tekrar çalıştırılır.
- **Yumurta kırma 3 adım:** `egg.crack1/2/3` (D5, E5, G5): 1., 2. ve 3. vuruş, yükselen notalar.
- **Perde kuralı:** Ton setindeki seslerin perdesi hiç değişmez (`SoundCatalog.KIT_PEAK` → `tonal`): rastgele ±%5 yok, kodla perde oynatma yok (`Sfx` yok sayar, test kod içinde arar). Geri sayım, coin yağmuru ve seçim "pop"u artık hep aynı notada. Rastgele perde sadece tonsuz seslerde.
- **Ortak yapıştırıcı:** SFX ve UI grupları aynı zincirden geçer: hafif küçük oda reverb'ü (WetLevel −16 dB, 0,6 sn) + tizleri 4 dB kısan EQ; üstte Master compressor. Ortam grubunda reverb yok (`SoundCatalog.GLUE`).
- **Seviye sırası:** Ton setinde dosya tepe değeri × ses seviyesi, kategori ortalamasıyla: nadirlik > ödül/coin > mix > ekipman > UI (test). Bu yüzden şu seviyeler değişti: `rarity.Common` 0.8, `discovery.reward` 0.65, `coin.small` 0.6, `mix.tick` 0.5, `egg.hint` 0.6, `ui.click` 0.4, `ui.pop` 0.4. Kütüphane sesleri için kesin denge Studio ölçümüyle (`docs/SES_SEVIYELERI.md`).
- **Tonsuz sesler:** Malzeme imzaları, kazan fokurtusu, patlama ve ortamlar kütüphaneden kaldı. Sert olanlar kısıldı: `ingredient.Rocket` 0.6 → 0.4, `ingredient.DinoEgg` 0.7 → 0.45. Daha yumuşak, çizgi film tarzı karşılıklarını Studio'da dinleyip seçmek kullanıcıya kaldı (ajan sesleri dinleyemiyor). Ortamlarda melodi yok; melodili olan (Oyuncak Pazarı çanları, henüz boş) yarım seviyede çalar.


## Ana tema müziği (G16a)
Planlayıcının bestesi: Do pentatonik, C–Am–F–G, 112 BPM, 16 ölçü (34,3 sn), ek yeri olmadan döner. Her bölgenin aynı melodiyi başka enstrümanlarla çalan bir versiyonu var. Bölge değişince bir sonraki ölçü başında (2,14 sn), aynı konumdan 1,5 sn çapraz geçiş yapılır. Okyanus Plaza versiyonunu kullanır. Music grubunda çalar, "Müzik" kaydırıcısıyla ayarlanır (varsayılan %60) ve gösteride kısılır. Ortamlar müzikten en az 6 dB kısık (test). ID'ler kullanıcı `assets/sesler/music.*.ogg` dosyalarını yükleyince `~/oyunlar/ses-idleri.json`'dan bağlanır; o zamana kadar müzik sessizdir.

| Anahtar | Dosya | Kullanım | Seviye |
|---|---|---|---|
| `music.Plaza` | assets/sesler/music.Plaza.ogg | Meydan ve Okyanus | 0.3 |
| `music.ToyMarket` | assets/sesler/music.ToyMarket.ogg | Oyuncak Pazarı | 0.3 |
| `music.SlimeLab` | assets/sesler/music.SlimeLab.ogg | Slime Lab | 0.3 |
| `music.Volcano` | assets/sesler/music.Volcano.ogg | Volkan | 0.3 |

## Gerçek kayıtlar: kış ve bölge ortamları (planlayıcı, 2026-12-05)
Kullanıcı sentezlenmiş ortam ve kış seslerini reddetti ("kışı ve kardan adamı çağrıştırsın"). Bunların yerine kütüphaneden tanınabilir **gerçek kayıtlar** kullanılacak. Kaynaklar sadece lisanslı kütüphaneler (ProSoundEffects, APM). Telif riski olan karakter ve anime sesleri, DistroKid şarkıları ve kumarhane ortamları (çocuk oyunu) bilerek seçilmedi.

| Anahtar | Asset ID | Kayıt | Kullanım ve seviye |
|---|---|---|---|
| `ambience.Plaza` | 9116970137 (+ 9112831284 yedek) | Morning Birds 4 / 1 (PSE) | Meydan: sabah kuşları, döngü, 0.08 |
| `ambience.Plaza.cauldron` | 9125410132 | Bubbles Suds Slushy Gurgly (PSE) | Kazanın üstünde 3B döngü, rollOff 8–40, 0.15 |
| `ambience.SlimeLab` | 9114887802 | Jellyfish Movement Large Mass Of Jiggle (PSE) | Vıcık jöle, döngü, 0.10 (lav döngüsü buradan kalkar) |
| `ambience.SlimeLab.layer` | 9112752575 | Bubbles Dribble Small Bloops 3 (PSE) | Hafif baloncuk, 0.06 |
| `ambience.Volcano` | 318794788 (mevcut) | Lava Bubbling Boiling Loop | Kalır; hız 0.85, seviye 0.08 (korkutucu değil) |
| `ambience.ToyMarket` | 9116180838 | Kids Game Distant Children Playing 2 (PSE) | Uzaktan çocuk sesi, kısık 0.08; melodisiz → `MUSICAL_AMBIENCE`'tan çıkar |
| `ambience.children.bed` | 9116180838 | Aynı kayıt | Her yerde 2D arka plan, 0.025; Okyanus, Volkan ve Slime Lab içinde yarıya iner (`SoundMixer.childrenBed`). Ambience kaydırıcısına bağlı |
| `ambience.Ocean` | 137826155053556 (mevcut) | — | Kalır |
| `kis.jingle` | 9114826043 | Horse Bells Sleigh Shaking Movement 2 (PSE, 5 sn) | Kar Dede ve geyik çıngırağı, 3B, rollOff 15–90, 12–20 sn arayla |
| `kis.sleigh` | 9114826222 | Horse Bells Sleigh Shaking Movement 3 (PSE, 17 sn) | Uçan kızak üstünde 3B döngü, rollOff 20–120 |
| `kis.bellShake` | 1836360485 | Short Shake (APM, 3 sn) | Geyiğe dokununca, kızağa binince; 0.5 |
| `kis.snowPuff` | 9119310905, 9119310356, 9119310917, 9119310649 | Snowball Hits Lands Semi-Deep Snow (PSE) | Kartopu yere düşer, kar yığınından kartopu alma; rastgele biri, perde ±%5 serbest (tonsuz) |
| `kis.snowballHit` | 9119311802, 9119312087 | Snowballs Hit Coat Back 1 / 4 (PSE) | Kartopu oyuncuya çarpar; 0.5 |
| `kis.stomp` | 9125965296 | Snow Impact Big Hits Semi-Deep Stomping (PSE) | Kar Dede büyür / dev kartopu düşer; 0.6 |
| `kis.giftOpen` | 9113722325 (+ 9114054547 kısa) | Cardboard Carton 4 / Department Store Box 6 (PSE) | Hediye kutusu açılır; hemen ardından ton setinden `discovery.reward` |

**Tonlu sesler ton setinden kalır:** Kar Dede'nin büyüme anı = `kis.stomp` + `egg.crack1/2/3` yükselen notaları (D5–E5–G5). Ağaç süsleme = `coin.small`. `kis.motif` iptal: Kar Dede'nin üstünde sadece gerçek çıngırak çalar.

**Uyum (gerçek kayıtlar karışık seviyeli gelir):**
- Bütün kış ve ortam kayıtları için ortak bir zincir kullanılır: `Winter` SoundGroup = SFX grubunun reverb + EQ zinciri, ve ek olarak 120 Hz altını kesen `EqualizerSoundEffect` (LowGain −6). Böylece kayıtlar ton setiyle aynı odada duyulur.
- Ortam grubu müzikten en az 6 dB kısık. Kış döngüleri (çıngırak, kızak) 3B ve uzakta kaybolur; meydanda üst üste binmez (aynı anda tek çıngırak).
- Yukarıdaki seviyeler başlangıç değerleri; kesin denge Studio'da dinlenerek `docs/SES_SEVIYELERI.md`'ye yazılır.

**İkinci arama sonucu (2026-12-05):**
| Anahtar | Asset ID | Kayıt | Kullanım ve seviye |
|---|---|---|---|
| `kis.roll` | 9120077708 (+ 9120077922 uzun) | Tire Snow Downhill Roll 1 / 2 (PSE) | Kartopu yuvarlarken döngü; hız = kartopu boyuna göre 1.1 → 0.8 (büyüdükçe kalınlaşır), seviye yürüme hızıyla 0 → 0.35 |
| `kis.laugh` | (boş) | Kar Dede'nin kahkahası, kullanıcı kaydı bekleniyor | Epic hediye anı; boşken sessiz |
| `kis.sneeze` | (boş) | Kar Dede'nin hapşırığı, kullanıcı kaydı bekleniyor | Gloop hediye anı; boşken sessiz |
| `kis.shiver` | (boş) | Kar Dede'nin "brrr" titremesi, kullanıcı kaydı bekleniyor | Büyüme anı (`kis.stomp` + ton seti zaten çalar); boşken sessiz |
| `kis.step` (aday) | 128551000876862, 104023118530628, 123155171379155 | Snow Footstep 2 / 3 / 5 (kullanıcı yüklemesi) | Karlı zeminde adım, rastgele biri, 0.25. Lisanslı kütüphane karşılığı yok; Studio'da dinleyip onayla, kötüyse boş bırak |

**Kullanılmayanlar ve nedeni:**
- Rüzgâr: lisanslı hafif rüzgâr yok ("Snowstorm" çocuklar için sert). Kar yağışı sessiz kalır; kış hissini çıngırak, kar ve kuşlar verir.
- Havai fişek: sadece kaynağı belirsiz kullanıcı yüklemeleri var. Kar Dede 5. boy kutlamasında havai fişek yerine `kis.bellShake` + ton setinden `rarity.Legendary` çalar.
- Parıltı / buz: ton setindeki `rarity.*` ve `egg.hint` çanları zaten bu işi görüyor ve aynı tonda.
- **Kar Dede'nin sesi** (kahkaha "ho ho", hapşırık, "brrr" titreme): Bulunan sesler ya başka karakterlerden alınmış ya da kaynağı belirsiz. Plan: kullanıcı telefonla kendi sesini kaydeder, planlayıcı perde, reverb ve seviye işleyip yükler. Böylece ses özgün olur ve telif riski kalmaz. Anahtarlar `kis.laugh`, `kis.sneeze`, `kis.shiver`; dosyalar gelene kadar boş kalır.


## Stüdyo kayıtlarına geçiş: arayüz ve ödül sesleri (planlayıcı, 2026-12-05)
Kullanıcı ton setindeki sentez sesleri reddetti: "uyarı sesleri kulak tırmalıyor, yapay zekâ çıktısı olduğu belli". Bu 22 sesin hepsi **sadece ProSoundEffects (PSE) ve APM kayıtlarıyla** değiştirilecek. Bu kütüphaneler gerçek stüdyo kayıtları ve Roblox'ta kullanım izinleri var.

**Ses karakteri:** Ahşap, cam, zil ve arp gibi sıcak, akustik ve yumuşak tınılar. Metalik bip, kare dalga ya da tiz ve keskin ses yok.

Her anahtar için 1. aday varsayılan olarak çalar; 2. ve 3. adaylar Studio'daki dinleme panelinde seçilebilir.

| Anahtar | 1. aday | 2. ve 3. aday | Not |
|---|---|---|---|
| `ui.click` | 9120917861 Temple Block soft (PSE) | 9120917794, 9119719019 Switch click | Ahşap "tok" |
| `ui.boop` (uyarı) | 9120917438 Temple Block soft (PSE) | 9120917605, 9114428166 Finger snap | Yumuşak uyarı; bip yok |
| `ui.pop` | 9112872239 Small Bubbles Pop (PSE) | 9112872244, 9112872058 | |
| `ui.open` | 9119377608 Soft Whoosh 1 (PSE) | 9113842150 Cloth Whoosh | Bölge: ilk 0,6 sn |
| `ui.close` | 9119377637 Soft Whoosh 2 (PSE) | 9113842305 Cloth Whoosh 4 | Bölge: ilk 0,5 sn |
| `coin.small` | 9117885276 Power Up Sweetener 14 (PSE) | 9113728756 Cash Register 5 | |
| `coin.big` | 9113728625 Cash Register 1 (PSE) | 9113728756 | |
| `purchase` | 9113728049 Cash Register 2 (PSE) | 9113728042 | "Ka-ching" |
| `mix.tick` | 9120917978 Temple Block (PSE) | 9120917609 | Geri sayım |
| `mix.beep` | 9120917604 Temple Block (PSE) | 9120917813 | |
| `gloop` | 9114519462 Food Glop Wet 8 (PSE) | 9112872437 Bubbles | |
| `billboard.drop` | 9119377942 Soft Suck Whoosh 4 (PSE) | 9045190324 Soft Whoosh Hit (APM) | |
| `rarity.Common` | 1841210107 Marimba Chimes (APM) | 1842312835 Glockenspiel (a) | Bölge: ilk 1,5 sn |
| `rarity.Rare` | 1840525338 Harp Glissando B (APM) | 1840525342 Harp Gliss A | Bölge: ilk 2,5 sn |
| `rarity.Epic` | 1836860398 Winning Spirit (APM) | 9047103106 All It Takes Sting 2, 1848016523 Global Success Sting | Kısa müzik sting'i |
| `discovery.reward` | 1842312835 Glockenspiel Sounds a (APM) | 1842312856 (b) | Bölge: ilk 1,5 sn |
| `egg.hint` | 1842312856 Glockenspiel Sounds b (APM) | 9117885276 | Bölge: ilk 0,8 sn |
| `egg.crack1/2/3` | 9113959343 / 9113959071 / 9113958649 Crack Egg Crunchy (PSE) | 9120490790 Walnut shell crack | Gerçek kabuk çatlaması |
| `equip.on` | 9113842305 Cloth Whoosh 4 (PSE) | 9119377608 | |
| `equip.off` | 9113842150 Cloth Whoosh 1 (PSE) | 9119377637 | Bölge: ilk 0,5 sn |
| `unlock` (bölge kilidi açılır) | 9116324156 Lock Unlock Door 10 (PSE) + `rarity.Rare` | 9116323566 | |
| `level.up` | 9047103106 All It Takes Sting 2 (APM) | 1848016523 | |

**Kurallar:**
- Uzun kayıtlar `PlaybackRegionsEnabled` ve `PlaybackRegion` ile kesilir (tablodaki "Bölge" sütunu), sonunda 80 ms'lik bir yumuşak kısma yapılır.
- Ton setindeki "perde hiç değişmez" kuralı bu sesler için de geçerli. Yalnız tıklama, pop ve kabuk sesleri ±%4 rastgele perde alabilir; aynı ses arka arkaya çalınca makineli tüfek gibi duyulmasın diye.
- Ortak reverb ve EQ zinciri kalır, ama gerçek kayıtlarda reverb −20 dB'ye iner.
- Sentez ton setinin `.ogg` dosyaları ve `uret.py` silinmez; arşivde kalır, oyunda kullanılmaz.
- Kesin seçim kullanıcıda: Studio'daki dinleme panelinde (G16c) her anahtarın adaylarını dinleyip seçer.
- **Bağlandı (G16c):** Hepsi 1. adayla `SoundCatalog.STUDIO`'da. Panel: Studio'da Play → F8, ▶ ile dinle, "Seç", sonra "Seçimleri yazdır". Çıktıdaki `anahtar = id` satırlarını planlayıcıya gönder. `unlock` kilit açılışında `rarity.Rare` ile, `level.up` seviye atlayınca çalar.


## Stüdyo kayıtları, 3. tur: gösteri, keşif ve yumurta (planlayıcı, 2026-12-05)
| Anahtar | 1. aday | 2. aday | Not |
|---|---|---|---|
| `jingle.discover` | 1837765739 New Discovery sting (APM, 4 sn) | 9040172806 Small Discoveries sting b (APM) | Yeni tarif ilk kez bulununca |
| `secret.hint` | 9116394545 Magic Glows Soft Chiming Hit (PSE, 1 sn) | 9116394876 (PSE) | Gizli noktaya yaklaşınca, kısık 0.3 |
| `secret.found` | 9116395085 Magic Glows Soft Chiming Hit (PSE, 4 sn) | 9116395424 (PSE) | |
| `ingredient.Glitter` | 9119447936 Sparkle Bell Tree Wind Chimes (PSE) | 9116394756 (PSE) | Bölge: ilk 1,2 sn |
| `equip.trail` | 9125635426 Magical Exit Sparkling Pass By (PSE) | — | Bölge: ilk 1 sn, 0.25 |
| `egg.fly` | 9119377637 Soft Whoosh 2 (PSE) | 9113842305 Cloth Whoosh | |
| `egg.land` | 9119319842 Soccer Ball Bounce On Grass 4 (PSE, 1 sn) | 9119319826 (PSE) | Yumuşak "pof" |
| `ui.whoosh` | 9119377608 Soft Whoosh 1 (PSE) | — | Bölge: ilk 0,6 sn |
| `mix.riser` | 1840525370 Harp Glissando C (APM) | 1843084040 Speed Rise (APM) | Geri sayıma göre kırpılır |
| `crowd.wow` | 1841221347 "Yeah" (APM, 3 sn) — **dinleyip onayla** | — | Çocuk "vaaay"ı bulunamadı. Kötüyse boş kalır; Rare/Epic'te sessiz olması sorun değil |

Bilerek seçilmeyenler: "crowd ooh" sonuçları hayal kırıklığı/güreş seyircisi; "riser" sonuçları korku riser'ları; metal varil davul ruloları sert. Çocuk oyununa uymuyorlar.
