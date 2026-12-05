# Ses seviyeleri (G14c)

Bu tablo Studio'daki ölçüm aracından gelir. Ajan sesleri dinleyemiyor ve ölçemiyor; ölçüm Studio'da yapılır.

## Nasıl ölçülür
1. Studio'da Play'e bas.
2. Komut satırına yaz: `workspace:SetAttribute("MeasureSounds", true)`
3. Her ses sırayla çalar (yaklaşık 1–2 dakika). Output'ta her ses için bir `[SoundLevel]` satırı çıkar.
4. Sonunda iki blok basılır:
   - Aşağıdaki tablonun yerine yapıştırılacak tablo.
   - `src/shared/SoundCatalog.luau` içindeki `SoundCatalog.GAINS = { ... }` için satırlar.
5. İkisini bana gönder ya da kendin yapıştır; testler kazancın 0,25–3 aralığında olduğunu kontrol eder.

**Hedefler** (ortalama PlaybackLoudness, `Shared.SoundMixer.TARGET`): nadirlik 220, ödül/coin 190, mix 160, malzeme 140, ekipman 120, UI 90, ortam 40.

## Ölçüm sonuçları
_Henüz ölçülmedi._

| Anahtar | Kategori | Ort. | Tepe | Kazanç (şimdi → önerilen) |
|---|---|---|---|---|

## Ton seti (G14d): dosya seviyeleri
Ton setinin seviyesi üretim sırasında role göre ayarlandı (`scripts/ses-seti/uret.py`, PEAK). Oyundaki etkin seviye yaklaşık olarak dosya tepe değeri × ses seviyesi. Kategori ortalamalarının sırası testle korunuyor: nadirlik > ödül/coin > mix > ekipman > UI.

| Anahtar | Dosya tepe | Ses seviyesi | Etkin |
|---|---|---|---|
| billboard.drop | 0.5 | 0.5 | 0.250 |
| coin.big | 0.55 | 0.6 | 0.330 |
| coin.small | 0.55 | 0.6 | 0.330 |
| discovery.reward | 0.7 | 0.65 | 0.455 |
| egg.crack1 | 0.55 | 0.5 | 0.275 |
| egg.crack2 | 0.55 | 0.5 | 0.275 |
| egg.crack3 | 0.55 | 0.5 | 0.275 |
| egg.hint | 0.38 | 0.6 | 0.228 |
| equip.off | 0.5 | 0.35 | 0.175 |
| equip.on | 0.5 | 0.4 | 0.200 |
| gloop | 0.42 | 0.7 | 0.294 |
| mix.beep | 0.5 | 0.25 | 0.125 |
| mix.tick | 0.5 | 0.5 | 0.250 |
| purchase | 0.6 | 0.6 | 0.360 |
| rarity.Common | 0.65 | 0.8 | 0.520 |
| rarity.Epic | 0.8 | 0.8 | 0.640 |
| rarity.Rare | 0.8 | 0.75 | 0.600 |
| ui.boop | 0.45 | 0.25 | 0.113 |
| ui.click | 0.45 | 0.4 | 0.180 |
| ui.close | 0.45 | 0.25 | 0.113 |
| ui.open | 0.45 | 0.25 | 0.113 |
| ui.pop | 0.45 | 0.4 | 0.180 |
