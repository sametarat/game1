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
