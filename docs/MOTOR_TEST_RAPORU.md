# Motor içi harita testi raporu (G10l)

- **Tarih:** 2026-12-05
- **Sonuç:** **ATLANDI.** `~/.config/oyun1/roblox.env` dosyası var ve API anahtarı dolu. Ancak `ROBLOX_UNIVERSE_ID` ve `ROBLOX_TEST_PLACE_ID` henüz sayı değil, yer tutucu metin. Script bu durumda hiçbir şey yayınlamadan 0 ile çıkıyor.

ID'ler doldurulunca `scripts/engine-test.sh` bu dosyanın üzerine gerçek sonuçları yazacak (kurulum: README → "Motor içi harita testi").

## Çalışacak kontroller (`tests/engine/map_test.luau`)
- **Yol bulma:**
  - Doğma noktasından 23 malzeme noktasına, 20 yumurta saklanma noktasına, dükkân tezgâhına ve Mix Bilgisayarı'na yol var mı?
  - Yürüme süresi ≤ 15 sn mi?
  - Butik/ayna henüz yok, bu hedef atlanıyor.
- **Görüş:** Doğma noktası → kazan; sinematik kamera → kazan üstündeki sonuç; sinematik kamera → billboard.
- **Düşme/sıkışma:** Malzeme ve saklanma noktalarının altında 10 stud içinde zemin var mı, noktada çarpışan bir obje var mı?
- **Denetim:**
  - Toplam parça < 800, ışıklar ≤ 2, parçacık LightEmission ≤ 0,5, Neon parça ≤ 20.
  - Bloom, Atmosphere ve Lighting G8 sınırlarında mı?
- **Ada sınırı:** 72 yönde kenara yürüyen bot çite takılıyor mu, zıplayarak çit aşılabiliyor mu?
