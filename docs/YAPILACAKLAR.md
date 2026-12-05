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

---
# İkinci tur (kullanıcı geri bildirimi, 5 Aralık)
Kullanıcı haritayı oynadı: konsept ve oyuncuların iç içe olması hoşuna gitti; harita biraz küçük, bazı yerler çok parlıyor. Aşağıdakileri sırayla, onay beklemeden uygula; her görevden sonra test, commit, push ve ILERLEME.md güncellemesi.

## G8 – Parlaklık düzeltmesi
- Bloom: Intensity 0.3, Threshold 2, Size 18. Gerekirse Lighting.ExposureCompensation hafif negatif.
- Neon materyali sadece küçük vurgularda (rün çizgileri, küçük kristaller) kalsın; büyük yüzeylerde SmoothPlastic/Glass/Ice gibi materyaller kullan.
- PointLight Brightness ≤ 2, Range makul; kazan ışığı da dahil.
- Büyük beyaz/sarı yüzeylerin rengini biraz koyulaştır (parlama yapmasın).

## G9 – Harita testi altyapısı
- `.claude/agents/harita-testci.md` alt ajanı repoda hazır; onu kullanacağız.
- Harita yerleşim verisini (bölge merkezleri, nokta konumları, yol genişlikleri, ada yarıçapı, doğma/kazan/dükkân konumları) saf bir modülde topla ki Lune ile test edilebilsin.
- `tests/map.spec.luau`: noktalar arası ≥15 stud, her şey ada sınırında, doğma–kazan mesafesi 25–45 stud, kazandan bölgelere 40–90 stud, objeler üst üste değil.

## G10 – Haritayı büyüt ama oyuncuları dağıtma
- Ada yarıçapını ~%30 büyüt; kazan meydanı kompakt kalsın (oyuncular merkezde buluşmaya devam etsin).
- Bölgeleri biraz dışa al, aralarına küçük dekor (ağaç, fener, kaya) koy; ada kenarına şelale ve uzakta süzülen küçük ada/bulutlarla büyüklük hissi ver (yürüme mesafesini aşırı artırmadan).
- Ada kenarlarına alçak çit/korkuluk.
- Sonra harita-testci alt ajanını çalıştır; SORUN çıkan maddeleri düzelt, tekrar çalıştır (en fazla 2 tur).

## G10b – Dev Keşif Billboard'u (G11'den önce yap)
Kullanıcı isteği: Keşif duyurusu sadece ekranda değil, haritanın sabit bir yerinde dev bir billboard'da da görünsün.
- **Yer:** Kazan meydanının kenarında, doğma noktasına bakan, uzaktan okunabilen dev bir ekran (stadyum/Times Square ekranı gibi). Mevcut "Keşif Panosu/kitap heykeli" fikrinin yerini alabilir ya da onunla birleşebilir; harita her yerinden görünsün.
- **Üst bölüm (son keşif, büyük):** Oyuncunun avatar fotoğrafı (Players:GetUserThumbnailAsync, HeadShot), adı (DisplayName), sonucun ikonu/adı ve nadirlik rengi. Yeni keşif gelince ekran parlayıp kısa bir animasyonla değişsin (konfeti çerçevesi, ses).
- **Alt bölüm:** Bu sunucudaki son 5 keşif listesi ve "En çok keşif" ilk 3 oyuncu (bu oturum).
- **Teknik:** Billboard bir Part üzerinde SurfaceGui; veriyi sunucu belirler ve istemcilere iletir (isimler Roblox'un görünen adları, ayrıca filtre gerekmez; serbest metin gösterilmez). Mobilde okunabilir yazı boyutu, parlaklık G8 kurallarına uygun (Neon yok).
- **Sonraki adım için not (şimdi yapma):** "World First" (tüm sunucularda ilk bulan) için MessagingService + DataStore planı ILERLEME.md'ye yazılsın.
- harita-testci kontrol listesine "billboard doğma noktasından ve kazandan okunabiliyor mu" maddesi eklensin.

## G11 → DUR
- ILERLEME.md'ye G8–G10 özeti ve harita raporunun kısa özetini yaz. DUR ve kullanıcıya özet ver.
- Not: Malzeme temalarının yenilenmesi (trend öğeler) ve para kazanma kararları kullanıcıdan gelecek; şimdilik dokunma.
