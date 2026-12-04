# İlk görev

1. CLAUDE.md ve docs/TASARIM.md dosyalarını oku.
2. src/server/init.server.luau'daki bekleyen yerel değişikliği (bağlantı testi print satırı) commit et ve push'la.
3. Sonra MVP'yi aşağıdaki sırayla yap. Her adımın sonunda dur, bana kısa bir Türkçe özet ver ve onayımı bekle:
   1) Altyapı: gerekirse `rokit add --global UpliftGames/wally` ile Wally'yi kur; selene.toml, Lune test klasörü ve test komutu, Wally ile ProfileStore.
   2) Recipes modülü (10 malzeme, 30 tarif) ve testleri.
   3) Sunucu: malzeme noktaları, envanter, kazan mantığı, veri kaydı (sunucu otoritesi, istemciye güvenme).
   4) İstemci: mobil uyumlu basit arayüz (envanter, kazan, Keşif Defteri) ve sunucu duyurusu.
   Görselleri şimdilik basit Part'larla yap.
