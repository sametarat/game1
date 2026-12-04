# Yapılacaklar kuyruğu (otomatik çalışma)

Bu listeyi sırayla uygula. Adımlar arasında onay bekleme. Her görevden sonra: format, test, commit, push ve docs/ILERLEME.md'ye kısa Türkçe özet + Studio'da elle kontrol edilecekler. Bir görev engellenirse (erişim, araç sorunu vb.) notunu ILERLEME.md'ye yaz ve sıradakine geç. "DUR" yazan yerde dur ve kullanıcıya genel özet ver.

## G1 – Oyun Hissi (devam eden iş)
Onaylanan "Oyun Hissi" planını bitir.

## G2 – İnceleme düzeltmeleri
- Kullanılmayan `src/shared/Hello.luau` dosyasını sil.
- Basit ışınlanma/hız kontrolü: Sunucu, oyuncunun etkileşimli eylemleri (toplama, satın alma, pişirme) arasındaki konum ve zamanı kaydetsin. İki eylem arasında makul hızın (ör. 3x WalkSpeed + pay) çok üstünde yer değiştirme varsa eylemi reddetsin ve uyarı loglasın. Mantık saf bir modülde ve Lune testli olsun.

## G3 – Tarifleri sunucuya taşı
- Malzeme ve sonuçların görünüm bilgileri (isim, ikon, renk, nadirlik, fiyat) paylaşılan modülde kalsın.
- Hangi çiftin hangi sonucu verdiği (tarif tablosu) sadece sunucuda olsun (`ServerScriptService`).
- İstemci Keşif Defteri'nde sadece oyuncunun keşfettiği tarifleri sunucudan alsın; keşfedilmeyenler "???" kalsın.
- Toplam tarif sayısı (yüzde için) istemciye sayı olarak gönderilebilir.
- Testleri buna göre güncelle.

## G4 – Görsel altyapı (docs/GORSEL.md'ye göre)
- Işık ve atmosfer: Lighting (Future), Atmosphere, Bloom, ColorCorrection, SunRays, pastel Sky; değerler GORSEL.md'de.
- Rojo: `default.project.json`'da Workspace ve `ReplicatedStorage.Assets` için `$ignoreUnknownInstances: true`; Studio'da eklenen modeller silinmesin.
- Model kaydı: Sonuç, malzeme ve harita objesi görselleri önce `ReplicatedStorage.Assets.Models[ID]` içinde aransın; yoksa mevcut basit Part görseline dönülsün.
- Harita yerleşimi (MapBuilder): GORSEL.md'deki "Büyücü Çayırı" düzenini kodla kur: yuvarlak ada, yükseltilmiş kazan meydanı ve rünler, dört bölge (Lav, Buz, Pazar, Mucit Atölyesi), yollar, fenerler, dükkân, keşif panosu (son keşifleri gösteren SurfaceGui), doğma noktası. Malzeme noktaları kendi bölgelerinde doğsun. Şimdilik basit ama renkli Part'lar ve materyaller; ileride Assets.Models'taki modeller aynı noktalara otomatik yerleşsin. Mobil için parça sayısını düşük tut.

## G5 – Ölçüm (AnalyticsService)
- Huni olayları: oyuna giriş → ilk malzeme → kazana ulaşma → ilk karışım → ilk keşif → 2. karışım. Her adımın girişten itibaren saniyesi.
- Özel olaylar: karışım (sonuç, nadirlik, Gloop mu), keşif, satış, dükkân alımı, oturum süresi.
- Studio'da AnalyticsService çağrıları hata vermeden atlanabilsin.

## G6 – Lint
- Selene CPU sorunu yüzünden kapalı. `luau-lsp analyze` (Roblox tip tanımlarıyla) ile tip/lint kontrolü kurmayı dene. Çalışırsa CLAUDE.md'deki adımı buna göre güncelle; çalışmazsa notunu yaz ve geç.

## G7 – Para kazanma planı → DUR
- "Fast Cauldron" Game Pass ve "Ingredient Pack" Developer Product için uygulama planını yaz (ProcessReceipt idempotent, PurchaseGranted sadece kayıttan sonra, MarketplaceService, Studio'da test yöntemi, satın alma arayüzü kuralları).
- Kodu yazma; planı ILERLEME.md'ye ekle. DUR ve kullanıcıya G1–G7'nin genel özetini ver.
