# İlk görev

1. CLAUDE.md ve docs/TASARIM.md dosyalarını oku.
2. src/server/init.server.luau'daki bekleyen yerel değişikliği (bağlantı testi print satırı) commit et ve push'la.
3. Sonra MVP'yi aşağıdaki sırayla yap. Her adımın sonunda dur, bana kısa bir Türkçe özet ver ve onayımı bekle:
   1) Altyapı: gerekirse `rokit add --global UpliftGames/wally` ile Wally'yi kur; selene.toml, Lune test klasörü ve test komutu, Wally ile ProfileStore.
   2) Recipes modülü (10 malzeme, 30 tarif) ve testleri.
   3) Sunucu: malzeme noktaları, envanter, kazan mantığı, veri kaydı (sunucu otoritesi, istemciye güvenme).
   4) İstemci: mobil uyumlu basit arayüz (envanter, kazan, Keşif Defteri) ve sunucu duyurusu.
   Görselleri şimdilik basit Part'larla yap.

---

# Mix efektleri görev kuyruğu (kaynak: docs/mix-efektleri-tasarim.md, 2026-12-05)

- **Numaralandırma:** M1–M34, belgedeki sprint sırasına göre. Parantez içinde belgedeki Ö numarası var.
- **Kurallar:**
  - Her görevde Lune testleri ve `scripts/analyze.sh` geçmeli.
  - Görev sonunda belgenin 0.7 kontrol listesi doldurulur.
  - Her görev ayrı commit edilir.
- **İlke:** Belgenin 0. bölümü (çocuk ve ebeveyn ilkesi) her görevin üstündedir.

## İlk sprint
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M1 (Ö0) | İçerik güvenliği testi + oyuncu metni filtresi | Yasaklı isim eklenince test kırmızı; filtrelenmemiş oyuncu metni hiçbir yerde gösterilmiyor | yapıldı |
| M2 (Ö1) | `CraftResult` yükü ve sunucu tarafı (yeni / sunucuda ilk / Book %) | Sunucu doğru bayrakları gönderiyor; testler var | yapıldı |
| M3 (Ö2) | "+1" uçuşu ve hedef çözümleme (`FlyTarget`) | Ingredient → slot, Pet/Gear → hedefi, Wear → Gardırop, yeni → ayrıca Book; dolu envanterde eşya dünyaya düşüyor | yapıldı |
| M4 (Ö3) | Sonuç kartı (büyüme, 3B model, isim, atlama) | Bilinen tarifte ~0.8 sn, yeni keşifte ~2.2 sn; dokununca atlanıyor | yapıldı |

## Akış sprinti (omurga)
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M5 (Ö22) | `NextStep` + görev çubuğu (7.3) | Her durumda tek hedef; öncelik testleri geçiyor | bekliyor |
| M6 (Ö23) | Kademeli açılış (`Unlocks`) + Fokur tanıtımları | İlk dakikada en fazla 3 buton; her özellik bir kez tanıtılıyor | bekliyor |
| M7 (Ö25) | Takılma önleyiciler | Oyuncu hiçbir durumda hedefsiz kalmıyor | bekliyor |
| M8 (Ö24) | Pet ve Gear'ı ana döngüye bağlama | Pet seviyesiyle yarıçap büyüyor; Wear güç vermiyor | bekliyor |

## Karakter sprinti
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M9 (Ö17) | Wear kategorisi + ilk 7 kıyafet | Üretilebiliyor, doğru noktadan takılıyor, R6 ve R15'te çalışıyor | bekliyor |
| M10 (Ö18) | Gardırop ekranı: 3B önizleme, giy/çıkar, "Hemen giy" | Önizleme anında değişiyor; diğer oyuncular görüyor; yeniden doğunca kalıyor | bekliyor |
| M11 (Ö20) | Simyacı unvanları + unvan ödülleri | Book %'sine göre unvan; ad altında etiket; ödül kıyafeti Gardırop'a | bekliyor |
| M12 (Ö21) | Rehber Fokur (NPC) | Görev metinleri Fokur'dan; keşifte tepki; metinler 0.1'e uygun | bekliyor |
| M13 (Ö19) | Kayıtlı kombinler (3) + "Oyun kıyafetlerimi gizle" | Tek dokunuşla kombin; gizle açıkken avatar sade | bekliyor |

## İkinci sprint
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M14 (Ö13) | Gizem: "?" sonuç kartı, flip ve ses merdiveni | Karıştırmadan önce nadirlik görünmüyor; merdiven doğru notada; tarifler deterministik (test) | bekliyor |
| M15 (Ö15) | Yükseltme sekmesi: 2 aynı → +1 (en fazla +5) | Asla başarısız olmuyor; ★ gösterimi; `Upgrade` testleri | bekliyor |
| M16 (Ö5) | Nadirlik katmanları (veri yoksa `fromRecipeDepth`) | 6 katman, renk ve efekt büyüklüğü farklı | bekliyor |
| M17 (Ö16) | Dönüşüm: Rare+ eşya + katalizör → yeni form, geri alınabilir | Seviye/nadirlik korunuyor; geri alma ücretsiz; yeni form Book'ta ayrı kayıt | bekliyor |
| M18 (Ö14) | Book: "?" silüet, nadirlik ve ses + ses koleksiyonu | Keşfedilmemişte üçü de "?"; keşfedilince ses Book'tan çalınabiliyor | bekliyor |

## Portal sprinti
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M19 (Ö29) | Portal + 5 rün + yumuşak geri itme + portal sesi | Rünler eşiklerle yanıyor; kilitliyken nazik mesaj; `Portal.runes/canEnter` testleri | bekliyor |
| M20 (Ö30) | Merak ipuçları (kaçan malzeme, Book "Portalın Ötesi", sisli silüetler, "Yakında") | Kaçan malzeme ~5 dk'da bir, sadece açılmamış bölgeden | bekliyor |
| M21 (Ö31) | İlk bölge: Okyanus Kıyısı | 15–20 dk oyunla açılıyor; tören; bölge Wear ödülü | bekliyor |

## Etkinlik sprinti
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M22 (Ö26) | Etkinlik zamanlayıcı (`Events.current`) + duyuru | Tüm sunucularda aynı anda; saat sınırı testleri | bekliyor |
| M23 (Ö27) | 4 ana + 3 mini etkinlik | Her biri 7.4'teki halkayı besliyor; Gizemli Tarif'te herkes ödül; Kombin Pisti'nde puan yok | bekliyor |
| M24 (Ö28) | Haftalık tema altyapısı + ilk tema (Okyanus) | Pazartesi otomatik geçiş; tema eşyaları sonra da üretilebiliyor | bekliyor |
| M25 (Ö32) | Misafir ziyareti (10 dk) | Süre bitince nazikçe başlangıca dönüş; kalıcı ödül yok | bekliyor |

## Daha sonra
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M26 (Ö33) | Sonraki bölgeler: Kristal Vadisi, Bulut Adaları, Yıldız Bahçesi | Her biri Ö31 kalıbıyla | bekliyor |

## Sonra
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M27 (Ö4) | Dünya efektleri (kazan patlaması, yükselen model, isim) | Diğer oyuncular da görüyor | bekliyor |
| M28 (Ö6) | Keşif duyurusu + "Latest discoveries" animasyonu | Sunucuda ilk keşifte herkese bildirim | bekliyor |
| M29 (Ö7) | Hızlı yeniden karıştırma butonları | "Bununla karıştır" eşyayı 1. slota koyuyor | bekliyor |
| M30 (Ö8) | Book silüetleri + tarif görüntüleme | Keşfedilmemişler silüet, keşfedilmişte tarif görünüyor | bekliyor |
| M31 (Ö9) | Seri (streak) | 60 sn kuralı (cezasız), 3+ yıldız, 5/10/20 ödül | bekliyor |
| M32 (Ö10) | Kilometre taşları + kazan seviyesi | %10/25/50/75/100 kutlaması | bekliyor |
| M33 (Ö11) | "Efektleri azalt" ayarı | Sarsıntı/flaş kapanıyor, süreler kısalıyor | bekliyor |
| M34 (Ö12) | Dünyada ilk keşif (DataStore) + "İlk keşfeden" | İki sunucu aynı anda ilk diyemiyor | bekliyor |

# Pet büyümesi ve avatar gelişimi (kaynak: docs/mix-efektleri-tasarim.md bölüm 9, 2026-12-05)
- **Numaralandırma:** M35–M44, kullanıcının verdiği sırayla.
- **Kurallar:** Yukarıdaki kurallar ve belgenin 0. bölümü burada da geçerli.
- **9.1 kuralı:** Ceza yok. Mutluluk ve aşama hiçbir zaman azalmaz.
- **9.4 ve 9.9 kuralı:** Robux ile satış yok.

## 1. güncelleme: Pet büyümesi
| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M35 (Ö34) | `PetGrowth` modülü + veri + kayıt | Testler: eşikler, azalmama, hızlandırıcı ×2 sınırı | bekliyor |
| M36 (Ö35) | Mutluluk kaynakları: birlikte oynama, sevme, birlikte keşif | Dakika sınırları çalışıyor; çevrimdışı süre saymıyor | bekliyor |
| M37 (Ö37) | 5 aşamanın görünümü + büyüme gösterisi + kart | Yumurta → Bebek ilk oturumda görülüyor | bekliyor |
| M38 (Ö36) | Pet yiyecekleri + "en sevdiği yemek" + Besle butonu | Yiyecekler 0.1'e uygun; en sevdiği "?" ile başlıyor | bekliyor |
| M39 (Ö38) | Aşamaya göre yetenekler (parlatma, malzeme getirme, yarıçap) | M8 (Ö24) ile birleşik; Wear gibi güç dengesi bozulmuyor | bekliyor |
| M40 (Ö39) | Büyüme İksiri (tarif + etkinlik ödülü), Robux yok | 10 dk ×2, üst üste binmiyor, kalan süre görünüyor | bekliyor |

## 2. güncelleme: Karakter sprinti + avatar gelişimi
Önce yukarıda kuyrukta olan **Karakter sprinti** yapılır: M9 (Ö17) → M10 (Ö18) → M11 (Ö20) → M12 (Ö21) → M13 (Ö19). Ardından:

| # | Görev | Kabul kriteri | Durum |
|---|---|---|---|
| M41 (Ö40) | Unvana bağlı kalıcı avatar ödülleri + "Daha iyisi açıldı!" kartı | Her ödül gizlenebiliyor; eskisi seçilebiliyor | bekliyor |
| M42 (Ö41) | Wear +1…+5 görsel kademeleri | +1, +3 ve +5 farkı gözle görülüyor; testler | bekliyor |
| M43 (Ö42) | Pet + kıyafet set uyumu + Book "Setler" sayfası | Set parlaması sadece görsel; "?" ile başlıyor | bekliyor |
| M44 (Ö43) | "Arkadaşına göster" (sadece olumlu emoji) | Puan/sıralama yok; metin girişi yok | bekliyor |

**Bağımlılık notları:**
- **M39:** Malzeme getirme M8 (Ö24) ile aynı sistem. M8 önce yapılmadıysa M39 onu da kapsar.
- **M40:** Etkinlik ödülü kısmı M23 (Ö27) gerektirir. O hazır değilse iksir şimdilik sadece tarifle gelir.
- **M41:** M11 (Ö20, unvanlar) ve M10 (Ö18, Gardırop) gerektirir.
- **M42:** M9 (Ö17, Wear) ve M15 (Ö15, yükseltme) gerektirir.
- **M43:** Okyanus gibi temalar için M21 (Ö31) ya da M24 (Ö28) gerekir. Önce mevcut eşyalarla bir set yapılabilir.
