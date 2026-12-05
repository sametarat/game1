# oyun1 – Roblox oyunu

## İletişim
- Kullanıcıyla Türkçe konuş. Kod ve kod yorumları İngilizce olsun.
- Büyük değişikliklerden (mimari, veri kaydı, satın alma sistemi) önce kısa bir plan sun ve onay al.

## Proje yapısı (Rojo)
- `src/server` → ServerScriptService, `src/client` → StarterPlayerScripts, `src/shared` → ReplicatedStorage.
- Oyun mantığını (ekonomi, ödüller, tarifler) Roblox API'si kullanmadan `src/shared` altında saf modüller olarak yaz; böylece Lune ile test edilebilsin.
- `fabrika/` klasörü bu oyunun parçası değil (ayrı üretim hatlarının araçları); ona dokunma, formatlama/lint/test kapsamına alma.
- Tasarım kararları `docs/TASARIM.md` dosyasında. Bir özellik eklemeden önce oku, değiştirince güncelle.

## Her adımın sonunda
1. `stylua src` ile formatla.
2. `selene src` ile lint et (`selene.toml` içinde `std = "roblox"`).
   - **GEÇİCİ OLARAK DEVRE DIŞI (2026-12-05):** Bu VPS'in sanal CPU'sunda `avx`/`pclmulqdq` yok; selene 0.33 Roblox std'yi indirirken `SIGILL` ile çöküyor (ağ erişimi sorunsuz). Çözüm: başka bir makinede `selene generate-roblox-std` ile üretilen `roblox.yml`'ı proje köküne eklemek veya VPS'te "host CPU" modunu açmak. Çözülünce bu notu sil ve lint'i yeniden çalıştır.
   - **Yerine (hazır, araç bekliyor):** `scripts/analyze.sh`, `luau-lsp analyze` ile Roblox tip tanımları ve Rojo sourcemap kullanarak tip/lint kontrolü yapar. `luau-lsp` 1.70.1 kullanıcı tarafından global olarak kuruldu (2026-12-05). Bu adım artık `scripts/analyze.sh`: her adımda çalıştır, hata vermeden geçmeli. İlk çalıştırmada çıkan mevcut hataları tek bir commit'te düzelt.
3. `tests/` altındaki Lune testlerini çalıştır. Yeni mantık = yeni test.
   - Harita değiştiyse motor içi testi de çalıştır: `scripts/engine-test.sh` (Test place'e yayınlar, `docs/MOTOR_TEST_RAPORU.md` yazar). Anahtar/ID yoksa "atlandı" deyip 0 ile çıkar; bu durumda adım atlanmış sayılır.
4. Anlamlı bir mesajla `git commit`, ardından `git push`.

## Güvenlik ve sağlamlık
- Sunucu otoritesi: para, eşya, satın alma ve ilerleme sadece sunucuda değişir. İstemciden gelen her RemoteEvent/RemoteFunction verisini doğrula; istemciye asla güvenme.
- Veri kaydı: DataStore çağrılarını pcall ile sar, yeniden dene, oturum kilidi kullan (ProfileStore). Oyuncu çıkarken ve sunucu kapanırken kaydet.
- Satın almalar: `MarketplaceService.ProcessReceipt` idempotent olmalı. `PurchaseGranted` sadece veri başarıyla kaydedildikten sonra dönsün.
- API anahtarları ve şifreler asla repoya girmez. `ROBLOX_API_KEY` ortam değişkeninden okunur; `.env` dosyaları `.gitignore`'da.

## Para kazanma kuralları (oyuncuların çoğu çocuk)
- Robux ile alınan şansa dayalı her şeyde (yumurta, çark, sandık, şans artırıcı) satın almadan önce tüm olasılıkları yüzde olarak göster; toplamları %100 olsun.
- Yanıltıcı arayüz yok: sahte geri sayım, gizli fiyat, yanlışlıkla satın aldıran buton yok.
- Para harcamayan oyuncu da oyunu keyifle oynayabilmeli; satışlar hız, kozmetik ve kolaylık sağlasın.

## Performans
- Oyuncuların çoğu mobilde: arayüz her ekran boyutunda ölçeklensin, dokunmatik kontroller çalışsın, parça sayısı düşük tutulsun.
