# İlerleme

## 3. adım – Sunucu (2026-12-05)

**Yapılanlar**
- **Saf modüller** (`src/shared`, Lune testli):
  - `Config`: ayarlar ve remote adları.
  - `Inventory`: 10 slot.
  - `RateLimiter`: spam koruması.
  - `Spawns`: nokta sayısı ve yerleşimi.
  - `PlayerData`: toplama, satın alma, pişirme, satış, kuşanma ve veri onarımı.
- **Sunucu** (`src/server`):
  - `World`: kazan, dükkân, doğma noktası ve malzeme noktaları. Nokta sayısı oyuncu başına 2, en az 10.
  - `DataService`: ProfileStore, Studio'da mock.
  - `GameService`: remote'lar, hız sınırı ve mesafe kontrolü.
  - `EquipVisuals`: kuşanılan sonucun görseli.
- **Pişirme oyuncu başına:** Aynı kazanı birden fazla kişi aynı anda kullanabilir.
- **Pişirme kaybolmaz:** Oyuncu çıkarsa veya sunucu kapanırsa sonuç anında verilip kaydediliyor. Sunucu çökerse bir sonraki girişte tamamlanıyor.
- `src/server/init.server.luau` içindeki eski "Hello world" ve bağlantı testi satırları kaldırıldı; dosya artık sunucuyu başlatıyor.
- **Testler:** 44 test geçiyor.
- **Lint:** Selene hâlâ devre dışı (bkz. CLAUDE.md).

**Studio'da elle test** (`wally install`, ardından `rojo serve`; 4. adımdaki arayüz olmadan sadece sunucu davranışı)
1. Play'e bas. Output'ta "Studio: using the MOCK DataStore" görünmeli; kırmızı hata olmamalı.
2. Workspace → `MixWorld`: kazan, dükkân, `PlayerSpawn` ve 10 adet `Spawn_N` topu olmalı. Toplar renkli olmalı ve üstlerinde malzeme adı yazmalı.
3. Test → Clients and Servers → 6 oyuncu ile başlat. Nokta sayısı 12 olmalı, oyuncular çıkınca tekrar 10'a inmeli.
4. Script Analysis penceresinde tip uyarısı var mı kontrol et (VPS'te tip denetleyicisi yok).
5. Toplama, pişirme ve kayıt akışı 4. adımdaki arayüzle test edilecek (bkz. aşağıdaki 4. adım listesi).
