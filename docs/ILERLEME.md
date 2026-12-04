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

## 4. adım – İstemci arayüzü (2026-12-05)

**Yapılanlar**
- `src/client/Ui.luau`: arayüz yardımcıları ve ekran boyutuna göre ölçekleme (`UIScale`).
- `src/client/Hud.luau`:
  - Coin göstergesi.
  - 10 slotluk çanta (dokunarak 2 malzeme seçilir) ve "Mix!" butonu.
  - Pişirme ilerleme çubuğu.
  - Dükkân, Items (kuşan/çıkar, iki dokunuşla sat) ve Keşif Defteri ("???" kutuları ve yüzde).
  - Sonuç penceresi, sunucu duyurusu ve kısa uyarılar.
- `src/client/Prompts.luau`: malzeme noktası, kazan ve dükkân için ProximityPrompt'lar.
- Yeni saf yardımcılar ve testleri: `Recipes.getBookEntries` (bulunmayanlar hiçbir şey göstermez) ve `Selection`.
- **Testler:** 48 test geçiyor.
- **Lint:** Selene hâlâ devre dışı.

**Studio'da elle test** (`wally install`, ardından `rojo serve`, sonra Play)
1. **Açılış:**
   - Output'ta kırmızı hata olmamalı.
   - Script Analysis'te tip uyarılarına bak (VPS'te tip denetleyicisi yok).
   - Sol üstte "🪙 20" görünmeli.
2. **Toplama:**
   - Renkli bir topa yürü ve "Pick up" prompt'una bas. Malzeme çantaya girmeli, top kaybolup 5 sn sonra başka bir malzemeyle geri gelmeli.
   - 10 malzeme toplayınca "Your bag is full!" uyarısı çıkmalı.
3. **Karıştırma:**
   - Çantadan iki malzemeye dokun; seçilenlerin sarı çerçevesi olmalı. Durum yazısında "Cat + Rocket = ???" görünmeli.
   - Kazandan uzaktayken "Mix!": "Walk to the cauldron to mix!" uyarısı.
   - Kazanın yanında "Mix!": malzemeler düşmeli, ilerleme çubuğu 5 sn dolmalı, kazanda alev görünmeli.
   - Sonuç penceresi çıkmalı. Yeni keşifte "NEW DISCOVERY +X" ve üst bantta "⭐ ... discovered ..." görünmeli, coin artmalı.
   - Banana + Volcano gibi tarif olmayan bir çift Gloop vermeli.
4. **Aynı anda kullanım:** Test → Clients and Servers ile 2 oyuncu başlat. İkisi aynı anda kazanı kullanabilmeli. 6 oyuncuda nokta sayısı 12 olmalı.
5. **Items:** Equip ile karakterin yanında renkli bir top (Pet) ya da blok (Gear) görünmeli. Sell'e bir kez basınca "Tap to confirm" yazmalı, ikinci basışta satmalı (fiyat malzeme maliyetinin yarısı). Son tane satılınca görsel kaybolmalı.
6. **Keşif Defteri:** 30 kutu olmalı, bulunanlar adı ve malzemeleriyle, diğerleri "???" görünmeli. Yüzde, Book butonundakiyle aynı olmalı.
7. **Dükkân:** "Open" prompt'una bas, fiyatlar görünmeli. Parası yetmeyen satır gri olmalı; satın alınca coin düşmeli. Uzaklaşınca panel kapanmalı.
8. **Pişirme sırasında çıkış:**
   - Sahte (mock) mod veriyi oturumlar arasında saklamaz. Bu yüzden bu testi gerçek DataStore ile yap: oyunu yayınla, "Enable Studio Access to API Services" ayarını aç, `ServerScriptService`'e `UseRealDataStore = true` niteliğini ekle.
   - Pişirme başlatıp 5 sn dolmadan Stop'a bas. Tekrar Play: sonuç Items'ta ve (yeniyse) Keşif Defteri'nde olmalı.
9. **Mobil:** Device Emulator'da bir telefon (yatay) ve bir tablet seç. Çanta, joystick ve zıplama butonuyla çakışmamalı; butonlara rahat dokunulabilmeli; paneller ekrana sığmalı.
10. **Spam koruması (isteğe bağlı):** Komut çubuğundan `game.ReplicatedStorage.Remotes.Brew:FireServer(1,2)` komutunu döngüyle çok hızlı gönder. Output'ta en fazla 10 sn'de bir "[RateLimit]" uyarısı görünmeli ve oyun bozulmamalı.
