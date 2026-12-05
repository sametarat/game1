# Yayın paketi – Mix Anything!

Bu dosya yayın günü Creator Dashboard'a girilecek metinleri ve kontrol listesini içerir. Metinler kopyala-yapıştır için hazır.

## 1. Mağaza sayfası

**Ad:** `Mix Anything! 🧪`

**Tür:** Simülasyon (Simulation). Alt tür seçeneği varsa: Collecting / Discovery.

**Açıklama (İngilizce, ana dil):**
```
🧪 Throw ANY two things into the magic cauldron… what comes out?

🐱 + 🚀 = ??? Mix kittens, sharks, slime, bubble tea, dino eggs, rockets and more to discover 30 secret creations, from Plush Dino to the legendary Crystal Dragon!

⭐ Be the FIRST in your server to discover a recipe and your name goes up on the Giant Discovery Board for everyone to see!
🥚 Found something Rare or Epic? A Mystery Egg flies across the island. Hunt it down and crack it open!
🐾 Wear your discoveries: pets follow you, gear goes in your hand.
📖 Fill your Discovery Book. Can you find all 30?

Play with friends: mix together, race to discover, show off your collection!
```

**Açıklama (Türkçe çeviri, Dashboard'da çeviri olarak eklenir):**
```
🧪 Sihirli kazana HERHANGİ iki şeyi at… ne çıkacak?

🐱 + 🚀 = ??? Kedi, köpekbalığı, slime, bubble tea, dinozor yumurtası, roket ve daha fazlasını karıştır; Peluş Dino'dan efsanevi Kristal Ejderha'ya kadar 30 gizli yaratığı keşfet!

⭐ Bir tarifi sunucuda İLK sen bulursan adın herkesin göreceği Dev Keşif Panosu'na yazılır!
🥚 Nadir ya da Epik bir şey mi buldun? Gizemli Yumurta adanın öbür ucuna uçar. Bul ve kır!
🐾 Keşiflerini giy: petler peşinden gelir, eşyalar elinde durur.
📖 Keşif Defteri'ni doldur. 30'unu da bulabilir misin?

Arkadaşlarınla oyna: birlikte karıştırın, keşif yarışına girin, koleksiyonunuzu gösterin!
```

Not: Butik ve satışlar yayına girdiyse açıklamaya ekle: `✨ Customize your look with capes, hats, auras and trails in the Boutique.` Satın alma vaadi ya da "ücretsiz Robux" gibi ifadeler kullanılmaz.

## 2. Olgunluk ve Uyumluluk anketi – cevap taslağı
Anketin soruları zamanla değişebilir. Dashboard'da gördüğün soruyu bu tabloyla karşılaştır; tabloda olmayan ya da emin olmadığın bir soru çıkarsa ekran görüntüsünü at.

| Konu | Cevap | Gerekçe |
|---|---|---|
| Şiddet | Yok | Dövüş, silah, hasar yok. Yumurta "kırma" bir oyuncak animasyonu. |
| Kan / vahşet | Yok | |
| Korku | Yok | Karanlık ya da korkutucu sahne yok. |
| Kaba mizah | Hafif değil, yok | Gloop "boing" sesi çıkaran komik bir balçık; tuvalet/vücut mizahı yok. |
| Romantizm | Yok | |
| Küfür / argo | Yok | Oyuncular arası sohbet Roblox'un kendi filtresinde. |
| Alkol, tütün, uyuşturucu | Yok | Bubble tea bir içecek; alkol yok. |
| Kumar | Yok | Şansa dayalı ücretli ürün yok. Yumurta ücretsiz, içeriği belirli tariften gelir. |
| Ücretli rastgele ürünler (loot box) | Yok | Satışlar kozmetik ve kolaylık, içerikleri satın almadan önce görünür. |
| Gerçek dünya parası / takas | Yok | |
| Sosyal etkileşim | Roblox'un standart sohbeti | Oyunun kendine ait sohbet ya da özel mesajlaşma sistemi yok. |
| Kullanıcı yapımı içerik (serbest çizim, yazı) | Yok | Oyuncular metin ya da çizim girmiyor; sadece Roblox ismi billboard'da görünüyor. |
| Siyasi / dini içerik | Yok | |

Beklenen sonuç: en geniş yaş grubu ("Minimal" ya da en düşük seviye).

## 3. İkon ve kapak görselleri
Studio'da oyunu çalıştır (Play), ekran görüntüsünü ekran alıntısı aracıyla al. Arayüzü gizlemek için oyunda ayarlardan HUD'u kapat (yoksa ajan geçici bir "fotoğraf modu" ekleyebilir).

**İkon (kare, 512×512):** Tek, büyük ve net bir an.
- Kazandan fırlayan parlak bir **Crystal Dragon** ya da **Unicorn**, yanında şaşkın bir karakter.
- Arka planda mor-yeşil kazan ışığı. Yazı olmasın ya da tek kelime: "MIX!".

**Kapak görselleri (yatay, 1920×1080), 3–5 adet:**
1. **Mix anı:** Sinematik kameradan kazan patlaması, arkada billboard'da bir isim.
2. **Formül:** `🐱 + 🚀 = ?` paneli ve kazanın üstünde siluet ("?").
3. **Yumurta avı:** Gökyüzünde mor ışık sütunu, oyuncu yumurtaya koşuyor.
4. **Koleksiyon:** Birkaç oyuncu, yanlarında farklı petler (Plush Dino, Jet Shark, Rainbow Kitty).
5. **Ada:** Yukarıdan geniş açı, dört bölgenin gökyüzü renkleri.

Her kapağa en fazla 3–4 kelimelik büyük yazı: "30 SECRET MIXES", "BE THE FIRST!", "HUNT THE EGG!".

## 4. Yayın kontrol listesi
- [ ] Publishing permissions → Account status yeşil (hesap en az 2 günlük olmalı).
- [ ] oyun1 kuyruğu durmuş ve son sürüm Studio'da test edilmiş (bkz. `docs/STUDIO_TEST.md`).
- [ ] İlk 16 model üretilmiş (bkz. `docs/GORSEL.md` → "İlk yayın sırası").
- [ ] Satış ürünleri Dashboard'da oluşturulmuş ve ID'leri `Config`'e girilmiş (bkz. `docs/URUNLER.md`). Yoksa butik düğmeleri "yakında" görünür, oyun yine çalışır.
- [ ] Ad, açıklama (EN + TR çeviri), ikon ve kapaklar yüklenmiş.
- [ ] Olgunluk anketi doldurulmuş.
- [ ] Studio'dan **File → Publish to Roblox** (ana place).
- [ ] Erişim: önce **16+ / arkadaşlar** ile aç; 3–5 kişiyle oyna.
- [ ] 2–3 gün sonra Analytics: ertesi gün geri gelen oyuncu oranı (D1) ve ortalama oyun süresi. Sonuçlara göre bir sonraki tur belirlenir.
- [ ] 16 yaş altına açılmak için o günkü şartlara bakılır (değerlendirme süreci; ücret ya da Roblox Plus/Premium).
