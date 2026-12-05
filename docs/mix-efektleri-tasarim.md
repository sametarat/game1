# Mix Anything — Oyun Akışı, Üretim Anı, Yükseltme, Karakter, Etkinlik, Portal, Pet ve Avatar Gelişimi Tasarımı

> Önce **7. bölümü** oku: tüm sistemlerin nasıl birbirine bağlandığını anlatan omurga orada.
> Durum: Öneri (fikir). Kod yazımı yalnızca üretim oturumunda yapılır.
> Bu belgedeki görevler GOREV.md kuyruğuna üretim oturumu tarafından, sırası ve numarası verilerek eklenir.
> Varsayım: mevcut arayüzde Items butonu, Book (%) butonu, "? + ? = ?" birleştirme paneli, kazan (Cauldron), 10 slotlu alt envanter çubuğu ve dünyada "Latest discoveries / Top discoverers" panosu var. Eşya kategorileri: Ingredient, Pet, Gear (Fit.luau ölçekleri buna göre); bu belge dördüncü kategori olarak Wear (kıyafet) ekler.

---

## 0. Temel ilke: Çocuğun kalbine dokunsun, ebeveyn içi rahat etsin

Bu bölüm diğer tüm bölümlerin üstündedir. Bir görev bu ilkeyle çelişiyorsa ilke kazanır.

### 0.1 Ortaya çıkan sonuçlar (eşyalar, isimler, görseller)
- **Hayret, sevimlilik ve mizah** hedeflenir: "Ateş + Kedi = Ejder Yavrusu", "Bulut + Dondurma = Kar Tanesi Külahı". Sonuç, çocuğun "vay!" ya da gülümseyerek "haha" demesini sağlamalı.
- **Asla üretilmeyecekler:** şiddet ve kan, gerçekçi silahlar, korku/ürkütücü yaratıklar, alkol-sigara-ilaç, kumar çağrışımı, romantik/yetişkin içerik, aşağılayıcı ya da bir grubu hedef alan şakalar, gerçek markalar ve ünlüler, tuvalet mizahının ötesine geçen kabalık.
- **Gear kategorisi** savaş aracı değil, oyuncak ve araçtır: sihirli değnek, kanat, kaykay, balon, fener. "Kılıç" gerekiyorsa köpükten / oyuncak / ışıklı versiyon olur, kimseye zarar veren animasyon olmaz.
- **Pet'ler** her zaman sevimli ve dosttur; "kötü" ya da "ölü" yaratık yok.
- **İsimler** kısa, olumlu ve okunması kolay olur (8 yaş okuma seviyesi). Türkçe ve İngilizce isimler ayrı ayrı gözden geçirilir; bir dilde masum olan isim diğerinde kötü anlam taşımamalı.

### 0.2 Sonuçlar nasıl üretiliyor? (güvence mekanizması)
- **Tercih edilen yol: elle hazırlanmış (küratörlü) tarif tablosu.** Her eşya bir insan tarafından onaylanmış bir listede durur. Oyunda sadece bu listedekiler çıkabilir.
- Eğer ileride sonuçlar otomatik/yapay zekâ ile üretilirse: üretim **oyun sırasında değil, önceden** yapılır; çıktılar izin listesi ve yasaklı kelime filtresinden geçer, **insan onayı olmadan oyuna girmez**.
- **Test:** `tests/` altında tüm tarif tablosunu tarayan bir lune testi olsun: yasaklı kelime listesine takılan isim varsa test kırmızı olur. Yeni tarif eklenince bu test otomatik koruma sağlar.

### 0.3 Ekranda görünen oyuncu metinleri
- Duyurularda ve panolarda görünen **oyuncu adları ve oyuncunun yazdığı her metin** (ör. ileride özel isim verme) Roblox `TextService:FilterStringAsync` ile filtrelenir. Filtrelenmemiş metin hiçbir zaman başka oyuncuya gösterilmez.
- Kişisel bilgi (yaş, konum vb.) hiçbir yerde istenmez ya da gösterilmez.

### 0.4 Ebeveynin "yanlış" bulacağı mekanikler — yapılmayacaklar
- **Robux ile rastgele ödül yok** (kutu açma, şans çarkı). Nadirlik oyun içinde **çabayla** kazanılır, satın alınmaz.
- İpuçları yalnızca **oyunda kazanılan coin** ile alınır, gerçek para ile değil.
- **Kaybetme korkusu yok:** seri (streak) bitince ceza veya "kaybettin!" mesajı yok; seriler sadece ek sevinç verir. Günlük giriş zorunluluğu ve "şimdi gelmezsen kaçırırsın" baskısı yok.
- Başarısız karışımda alay yok: "Hmm… bir de şunu dene!" gibi cesaretlendirici bir dil kullanılır ve malzemeler geri verilir.
- Rekabet nazik olur: panolarda "en çok keşfeden" gösterilir, "en kötü" ya da sıralamada geride kalanları utandıran bir şey gösterilmez.

### 0.5 Duyusal güvenlik
- Flaşlar yumuşak ve kısa olur (saniyede 3'ten fazla yanıp sönme yok, büyük alanda kırmızı flaş yok). Hassas çocuklar için önemlidir.
- Sesler ani ve yüksek değil; fanfar bile sıcak ve kısa.
- "Efektleri azalt" ayarı (4.9) varsayılan olarak kapalı ama kolay bulunur.

### 0.6 Roblox tarafı
- Creator Dashboard'daki **deneyim olgunluk anketi** (Maturity & Compliance) dürüstçe doldurulur; hedef "Minimal" seviye.
- Roblox Topluluk Standartları'na ve Deneyim Kuralları'na uyum her yeni içerik turunda kontrol edilir.

### 0.7 Her görevde kontrol listesi
Üretim oturumu her görevi bitirirken şunu da yazar:
- [ ] Yeni eklenen her isim/görsel 0.1'e uygun mu?
- [ ] Oyuncu metni varsa filtreleniyor mu?
- [ ] Para veya baskı içeren bir mekanik eklendi mi? (Eklenmemeli)
- [ ] Flaş/ses 0.5'e uygun mu?

---

## 1. Sorun

1. Bir şey üretildiğinde oyuncu **ne ürettiğini yeterince görmüyor**: sonuç küçük bir kutuda beliriyor ve kayboluyor.
2. Üretilen eşyanın **nereye gittiği belli değil**: oyuncu Items'a, envantere ya da Book'a bakması gerektiğini bilmiyor.
3. "İlk keşif" gibi oyunun en heyecanlı anı sıradan bir anla aynı görünüyor.

Hedef: Her üretim **küçük bir ödül anı**, yeni bir keşif ise **büyük bir kutlama** olmalı; sonunda eşya ekranda **uçarak ait olduğu yere gitmeli** ve orada "+1" ile karşılanmalı.

---

## 2. Üretim anı (Reveal) — adım adım

Toplam süre: yeni keşifte ~2.2 sn, bilinen tarifte ~0.8 sn. Oyuncu ekrana dokunarak her an atlayabilir (atlayınca doğrudan 3. bölüme, "+1" uçuşuna geçilir).

| Zaman | Ekranda (oyuncu) | Dünyada (herkes görür) | Ses |
|---|---|---|---|
| 0.00 sn | İki malzeme ikonu slotlarından "=" kutusuna doğru kavis çizerek uçar, ortada döner ve birleşir | Kazan köpürmesi hızlanır, buhar artar | Fokurdama yükselir |
| 0.40 sn | Beyaz parlama, çok hafif ekran sarsıntısı (≤ 2 px, 0.15 sn) | Kazandan nadirlik rengine göre parçacık patlaması | "Pop" |
| 0.45 sn | **Sonuç kartı** büyür: 0 → 1.15 → 1.0 (Back easing, 0.35 sn). Kartın içinde eşyanın 3B modeli ViewportFrame'de yavaşça döner | Eşyanın modeli kazandan yükselir ve 1.5 sn havada döner | Nadirlik tınısı |
| 0.60 sn | Eşya adı harf harf yazılır; altında nadirlik etiketi | Model üstünde oyuncunun adı + eşya adı (BillboardGui) | — |
| 0.80 sn | Yeni keşifse şerit: **"YENİ!"** / sunucuda ilkse **"İLK KEŞİF!"** / dünyada ilkse **"DÜNYADA İLK!"** | İlk keşifse konfeti + ışık sütunu | Fanfar (sadece ilk keşifte) |
| 1.80 sn | Kart küçülür, ikon "+1" uçuşuna başlar (bkz. 3. bölüm) | Model küçülerek oyuncuya doğru uçar ve kaybolur | "Whoosh" |

**Bilinen tarif** (oyuncu bunu daha önce üretti): parlama + kart (0.35 sn) + doğrudan uçuş. Şerit, fanfar, ekran sarsıntısı yok.

**Başarısız ya da anlamsız karışım** (oyunda varsa): kazandan gri duman, kart yerine kısa bir "Hmm… olmadı" sallanması, malzemeler geri iade edilir.

### 2.1 Nadirlik katmanları

Efektin büyüklüğü nadirlikle artar. Böylece oyuncu, ismini okumadan önce bile değerini hisseder.

| Nadirlik | Renk | Kart kenarı | Parçacık | Ekstra |
|---|---|---|---|---|
| Common | Gri `#B8BCC6` | Düz | Az | — |
| Uncommon | Yeşil `#5BE37D` | Düz | Orta | — |
| Rare | Mavi `#4FA3FF` | Parlayan | Orta + ışıltı | — |
| Epic | Mor `#B36BFF` | Parlayan + dönen ışın | Çok | Hafif yavaş çekim (0.2 sn) |
| Legendary | Altın `#FFC93C` | Altın, dönen ışınlar | Çok + yıldız | Sunucu duyurusu |
| Mythic | Gökkuşağı gradyanı | Akan gradyan | Maksimum | Sunucu duyurusu + dünyada ışık sütunu |

> Not: Nadirlik verisi henüz yoksa ilk sürümde nadirlik = "tarifin derinliği" (kaç adımda ulaşıldığı) gibi basit bir kuralla hesaplanabilir; ayrı bir görev olarak ele alınmalı.

---

## 3. "+1" akışı — eşya ait olduğu yere uçar

Sonuç kartından eşyanın ikonu, **kategorisine göre hedef butona** kavisli (Bezier) bir yolla uçar (0.5 sn, EaseIn). Hedefe vardığında:

1. Hedef buton "zıplar": ölçek 1 → 1.2 → 1 (0.2 sn).
2. Butonun üstünden **"+1"** yazısı yükselip söner (0.6 sn).
3. Butonda kırmızı **"yeni" noktası** belirir; oyuncu orayı açana kadar kalır.

| Kategori | Hedef | Ek davranış |
|---|---|---|
| Ingredient | Alt envanter çubuğunda boş ilk slot (yoksa Items butonu) | Slot kısa süre parlar |
| Pet | Items butonu (Pet sekmesi) | Pet yanında doğar ve oyuncuyu takip etmeye başlar |
| Gear | Alt envanter çubuğu | Slot parlar; "Kuşanmak için tıkla" ipucu (ilk 3 seferde) |
| Wear (Kıyafet) | Gardırop butonu | Sonuç kartında "Hemen giy" butonu (4.10) |
| Her yeni keşif | **Ayrıca** Book butonu | Book yüzdesi sayarak artar (ör. %12 → %13), "+1" Book üstünde de görünür |

**Art arda üretimlerde:** Uçuşlar sıraya girer. Aynı hedefe 0.5 sn içinde birden fazla eşya gelirse "+1" yerine "+2", "+3" gösterilir.

**Envanter doluysa:** İkon hedefe çarpıp geri seker, eşya oyuncunun önüne dünyaya düşer ve "Envanter dolu" uyarısı çıkar. Eşya kaybolmaz.

### 3.1 Dünyadan yönlendirme (haritada)

- Haritada yerden toplanan malzemeler de aynı uçuşu kullanır: modelden ekran konumuna dönüştürülüp (WorldToViewportPoint) hedef slota uçar. Böylece toplama ve üretim aynı dili konuşur.
- İlk görevler sırasında ("1/3 Grab 2 ingredients"), bir sonraki adımın hedefine (kazan, Items, Book) **yerde kısa bir ok/iz** gösterilir ve hedef buton nabız gibi atar.

---

## 4. Senin fikirlerinin üzerine eklenen yeni fikirler

### 4.1 Keşif duyurusu ve isim bırakma
- Bir eşyayı **sunucuda ilk keşfeden** oyuncu için tüm oyunculara üstte bir bildirim çıkar: "🔥 ColdHolly0050 ilk kez **Ejderha** keşfetti!"
- **Dünyada ilk keşfeden** oyuncunun adı eşyaya kalıcı olarak yazılır: Book'ta eşya kartında "İlk keşfeden: …". Bu, mevcut "Top discoverers" panosunu besler.
- Mevcut "Latest discoveries" panosuna yeni satır **aşağıdan kayarak** eklenir; en üstteki satır kısa süre parlar.

### 4.2 Hızlı yeniden karıştırma
Sonuç kartında iki küçük buton:
- **"Bununla karıştır"**: üretilen eşyayı doğrudan 1. slota koyar. Oyuncunun yapacağı en doğal sonraki hamleyi tek tıklamaya indirir.
- **"Tekrar yap"**: aynı tarifi tekrarlar (malzemeler envanterde varsa).

### 4.3 Keşif serisi (streak)
- Art arda üretilen her **yeni** keşif seriyi 1 artırır; bilinen bir tarif seriyi bozmaz ama artırmaz da. 60 sn hiç yeni keşif olmazsa seri **sessizce** biter: ceza yok, "kaybettin" mesajı yok, geri sayım sayacı gösterilmez (bkz. 0.4).
- Seri sayacı Book butonunun yanında küçük bir yıldız/kıvılcımla görünür (3+ seride).
- 5, 10, 20 seride küçük bir ödül: oyunda kazanılan coin ya da ipucu.

### 4.4 Book'ta silüetler ve ipucu
- Book'ta keşfedilmemiş eşyalar **siyah silüet** olarak görünür. Oyuncu neyin eksik olduğunu sezer ama göremez.
- Silüete tıklayınca **oyunda kazanılan coin** karşılığı ipucu: önce "malzemelerden biri X", sonra tam tarif. Robux ile ipucu satılmaz (bkz. 0.4).
- Keşfedilmiş eşyaya tıklayınca tarifi gösterilir ve "Yeniden üret" butonu çıkar.

### 4.5 Koleksiyon kilometre taşları
- Book %10, %25, %50, %75, %100: her birinde büyük bir kutlama ve kalıcı bir ödül (kazan görünümü, iz efekti, unvan).
- Kazan, ilerledikçe görsel olarak seviye atlar (renk, parıltı, büyüklük). Oyuncunun ilerlemesi dünyada da görünür.

### 4.6 Gizem: "?" ile gösterilen nadirlik ve sesler
- Karıştırmadan önce sonuç kutusunda yalnızca **"?"** durur. Kutunun rengi nötrdür, nadirlik hakkında hiçbir ipucu vermez.
- Üretim anında "?" kartı **döner (flip)**. Dönerken bir **"ses merdiveni"** çalar: her nadirlik kademesi bir notadır (Common → Mythic, 6 nota yükselen). Merdiven, eşyanın nadirliğinde durur ve kart o renkte açılır. Böylece çocuk sonucu görmeden önce sesle "yükseliyor… yükseliyor…" heyecanını yaşar.
- **Book'ta** keşfedilmemiş eşyaların hem silüeti hem nadirliği **"?"** olarak görünür. Eşyanın **sesi** de "?"tir: keşfedilince eşyanın kendine özgü sesi açılır ve Book'tan dinlenebilir (ör. Ejder Yavrusu'nun küçük kükremesi). Bu, Book'u bir **ses koleksiyonuna** da dönüştürür.
- **Ebeveyn güvencesi (bkz. 0.4):** Bu bir **sürpriz, şans oyunu değil.** Her tarifin sonucu ve nadirliği sabittir; aynı iki malzeme her zaman aynı sonucu verir. Rastgelelik yok, para ile satın alınan bir şey yok. "?" sadece keşfetme heyecanı içindir.

### 4.7 Yükseltme: 2 aynı eşya = +1
- Birleştirme panelinde iki sekme bulunur: **Karıştır** | **Yükselt**. (A + A'nın kendi tarifi olabileceği için iki işlem ayrı tutulur. Örneğin Su + Su = Göl ise o Karıştır'da kalır.)
- **Yükselt** sekmesinde **aynı seviyedeki iki aynı eşya** konur ve sonuç aynı eşyanın **bir üst seviyesi** olur: Ejder Yavrusu → **Ejder Yavrusu +1**. İki tane +1 de **+2** yapar, ve böyle devam eder.
- En yüksek seviye **+5**. İkonda seviye kadar küçük ★ gösterilir; +5'te ikon altın çerçeve alır.
- Her seviyede gözle görülür bir fark olur: biraz daha büyük, daha parlak, yeni bir parıltı. Pet'lerde küçük bir yetenek gelişir (ör. daha hızlı takip, sevimli yeni bir hareket), Gear'da efektin süresi ya da boyutu artar.
- **Yükseltme asla başarısız olmaz** ve eşya kaybolmaz (2 eşya → 1 üst seviye eşya, her zaman). Rastgele "patlama/kırılma" yok (bkz. 0.4).
- Yükseltme anı kısadır (~1 sn): iki ikon birbirine çarpar, parlar ve "+1" rozeti zıplayarak eşyanın köşesine oturur. Üstüne kendine özgü bir "seviye atlama" sesi çalar.
- "+1" uçuşu (bölüm 3) yükseltmede de çalışır. Hedef, eşyanın bulunduğu slottur.

### 4.8 Dönüşüm: nadir eşyalar başka formlara geçebilir
- **Rare ve üstü** eşyaların 1–3 **formu** vardır. Örnek: Ejder Yavrusu → Buz Ejder Yavrusu / Işık Ejder Yavrusu.
- Dönüşüm kazanda yapılır: nadir eşya + bir **element katalizörü** (Ateş, Su, Buz, Işık, Doğa) konur. Katalizörler haritada toplanan malzemelerdir, satın alınmaz.
- Dönüşüm **nadirliği ve seviyeyi korur** (Ejder Yavrusu +2 → Buz Ejder Yavrusu +2), yeni bir görünüm, ses ve Book kaydı açar.
- **Geri alınabilir ve ücretsizdir:** "Eski formuna döndür" butonu her zaman vardır. Çocuk pişman olursa üzülmez.
- Her yeni form Book'ta ayrı bir kayıttır ve "?" olarak başlar (4.6). Böylece koleksiyonu tamamlamak için yeni hedefler oluşur.
- Dönüşüm anı: eşya kazanın üstünde döner, katalizörün renginde bir spiral sarar ve yeni form açılır. Kısa versiyonu ~1.2 sn sürer.

### 4.9 Erişilebilirlik ve ayarlar
- Ayarlarda **"Efektleri azalt"**: sarsıntı ve flaş kapanır, parçacıklar azalır, süreler kısalır.
- Ekrana dokununca animasyon atlanır (2. bölüm).
- Mobil: sonuç kartı ekranın üst yarısında kalsın, parmak altında kalmasın; "+1" yazıları en az 18 pt.

### 4.10 Karakter ve kıyafetler (yeni kategori: Wear)

Şu an üretilen eşyalar oyuncunun **üzerinde görünmüyor**. Oysa çocuk için en güçlü ödül, ürettiği şeyi **giyip arkadaşına göstermektir**. Bu yüzden dördüncü bir kategori ekleniyor: **Wear (Kıyafet)**.

**Ne üretilebilir (örnekler):**
| Slot | Örnek tarif | Görünüm |
|---|---|---|
| Baş | Bulut + Şapka = Bulut Şapka | Başın üstünde süzülen küçük bulut, ara sıra ışıltı |
| Yüz | Yıldız + Gözlük = Yıldız Gözlük | Parlayan yıldız çerçeveli gözlük |
| Sırt | Kuş + Rüzgâr = Tüy Kanatlar | Yürürken hafifçe çırpan kanatlar |
| Sırt | Gece + Kumaş = Yıldızlı Pelerin | Rüzgârda dalgalanan pelerin |
| Bel / Omuz | Kazan + Çanta = Mini Kazan Çanta | Omuzda fokurdayan minik kazan |
| Ayak izi | Gökkuşağı + Ayakkabı = Gökkuşağı İzi | Yürürken arkada renkli iz |
| Aura | Işık + Kalp = Sevgi Aurası | Etrafında yavaşça dönen kalpler |

**Kurallar:**
- Kıyafetler oyuncunun **kendi avatarının üstüne eklenir**, avatarını değiştirmez ya da silmez. Roblox'tan aldığı eşyalara dokunulmaz. Ayarlarda "Oyun kıyafetlerimi gizle" seçeneği vardır.
- Her slotta aynı anda bir eşya giyilir. Toplam 6 slot var: Baş, Yüz, Sırt, Bel/Omuz, Ayak izi, Aura.
- Giyilen kıyafeti **herkes görür**. Pet ile birlikte oyuncunun "tarzı" oluşur.
- Kıyafetler de "?" gizemi (4.6), +1 yükseltme (4.7) ve dönüşüm (4.8) sistemine dahildir. Örneğin Yıldızlı Pelerin +3 daha çok parlar, Buz formunda kar taneleri döker.
- **İçerik ilkesi (0.1):** kıyafetler sevimli, renkli ve fantastiktir. Gerçekçi üniforma, silah kılıfı, korku maskesi, açık-saçık ya da yaşa uygun olmayan giysi yoktur. Vücut şeklini değiştiren bir şey yoktur, sadece aksesuar ve efekt eklenir.

**Gardırop (Wardrobe) ekranı:**
- Items'ın yanında yeni bir **Gardırop** butonu bulunur. Kıyafetler "+1" uçuşunda buraya gider (bölüm 3).
- Solda oyuncunun **kendi karakteri** 3B olarak, ViewportFrame içinde döndürülebilir şekilde durur. Sağda slotlar ve sahip olunan kıyafetler vardır. Bir kıyafete dokunmak önizlemeyi anında değiştirir, "Giy" butonu ise onaylar.
- **3 kayıtlı kombin:** "Kombin 1/2/3" ile tek dokunuşta tüm kıyafetler değişir.
- Yeni bir kıyafet üretildiğinde sonuç kartında **"Hemen giy"** butonu çıkar. Çocuğun ilk isteği budur.

### 4.11 Karakter yapısı: Simyacı kimliği ve rehber

**Oyuncu karakteri: Simyacı yolu**
- Her oyuncu bir **Simyacı**dır ve keşif yaptıkça **unvan** kazanır: Çırak → Karıştırıcı → Mucit → Usta Simyacı → Efsane Simyacı. Eşikler Book yüzdesine bağlıdır.
- Unvan, oyuncunun başının üstünde adının altında küçük bir etiket olarak görünür. Unvanlar sadece olumlu ve övücüdür, "acemi" gibi küçümseyici bir kelime kullanılmaz.
- Her unvanda kalıcı ve görünür bir ödül gelir: Çırak şapkası, Mucit gözlüğü, Usta pelerini, Efsane aurası. Bunlar da Wear eşyası olarak Gardırop'a düşer.
- Karakterin kazanı da unvanla birlikte büyür ve süslenir (4.5 ile bağlantılı).

**Rehber karakter (NPC): Fokur**
- Kazanın yanında yaşayan, sevimli ve konuşan küçük bir kazan maskotu: **Fokur**. İlk görevleri o anlatır ("1/3 Grab 2 ingredients"), oyuncu takıldığında ipucu verir.
- Konuşmaları kısa, sıcak ve cesaretlendiricidir, alay etmez (0.4). Konuşma balonları 8 yaş okuma seviyesindedir ve Türkçe/İngilizce olarak hazırlanır.
- Fokur, oyuncu yeni bir şey keşfedince sevinir (zıplar, buhar çıkarır), Mythic keşifte dans eder. Böylece oyunun "kalbi" bir karakterde somutlaşır.

---

## 5. Teknik notlar (üretim oturumu için)

- **Sunucu karar verir, istemci gösterir.** Sonucu, nadirliği ve ilk keşif durumunu sunucu hesaplar. İstemci sadece efekti oynatır; istemciden gelen hiçbir "yeni keşif" bilgisine güvenilmez.
- Önerilen RemoteEvent yükü (`CraftResult`):
  ```lua
  {
    itemId = "dragon",
    rarity = "Legendary",
    category = "Pet",            -- Ingredient | Pet | Gear | Wear
    isNewForPlayer = true,
    isFirstInServer = true,
    isFirstGlobal = false,
    bookPercent = 13,            -- yeni değer
    streak = 4,
  }
  ```
- "Dünyada ilk" için kalıcı kayıt: DataStore (eşya başına ilk keşfeden). Aynı anda iki sunucunun "ilk" demesini önlemek için `UpdateAsync` ile koşullu yazma.
- Animasyonlar: TweenService; model gösterimi: ViewportFrame; dünya efektleri: ParticleEmitter + Attachment; uçuş yolu: 3 noktalı Bezier (başlangıç, yukarıda kontrol noktası, hedef).
- **Test edilebilirlik** (lune testleri için): şu kısımlar saf fonksiyon olarak `src/shared` altında olsun ve testleri yazılsın:
  - `Reveal.timeline(isNewForPlayer, rarity, reduceEffects) -> { adımlar ve süreler }`
  - `FlyTarget.resolve(category, inventoryState, isNewForPlayer) -> { hedefler }`
  - `Streak.update(state, isNew, now) -> state`
  - `Rarity.fromRecipeDepth(depth) -> rarity` (nadirlik verisi yoksa)
- **Eşya örneği veri modeli** (yükseltme ve dönüşüm için): envanterdeki her eşya `{ itemId, level = 0..5, form = "base" | "ice" | ... }` olarak tutulur. Book kaydı `itemId + form` başına açılır; seviye Book'u etkilemez.
- Ek saf fonksiyonlar (lune testleri ile):
  - `Upgrade.canMerge(a, b) -> boolean` (aynı itemId, aynı form, aynı seviye, seviye < 5)
  - `Upgrade.merge(a, b) -> item` (level + 1; asla nil dönmez)
  - `Transform.options(item) -> { form }` (Rare altı için boş liste)
  - `Transform.apply(item, catalyst) -> item` (level ve rarity korunur) ve `Transform.revert(item) -> item`
  - `Reveal.soundLadder(rarity) -> { notalar }` (Common = 1 nota … Mythic = 6 nota)
- **Kıyafetler (Wear):** İlk sürümde katmanlı giysi (layered clothing) yerine **sert aksesuarlar** kullanılır: Accessory + Handle, avatarın hazır attachment noktalarına bağlanır (HatAttachment, FaceFrontAttachment, BodyBackAttachment, WaistBackAttachment, Left/RightFootAttachment). Bu yöntem R6 ve R15'te çalışır ve oyuncunun kendi avatarını bozmaz. Ayak izi ve aura, Trail ile ParticleEmitter'dır. `Fit.luau` ölçek tablosuna `Wear` eklenir.
- Giyilen kıyafetleri **sunucu takar** (istemci değil); kayıt DataStore'da `{ slots = { Head = itemRef, ... }, outfits = { [1..3] = ... } }` olarak tutulur. Oyuncu yeniden doğduğunda (CharacterAdded) yeniden takılır.
- Ek saf fonksiyonlar: `Wardrobe.equip(state, slot, item) -> state` (slot-kategori uyumu kontrolü), `Wardrobe.applyOutfit(state, n)`, `Title.fromBookPercent(p) -> unvan`.
- Tarif tablosu deterministik olmalı: `Recipes.result(a, b)` aynı girdiye her zaman aynı sonucu verir. Bunu doğrulayan bir test de olsun (4.6 güvencesi).
- Spam önlemi: sunucuda oyuncu başına üretim hızı sınırı (ör. 0.3 sn). Uçuşlar sıraya girdiği için arayüz taşmaz.

---

## 6. Önerilen görevler (sıra önerisi)

Numaraları üretim oturumu GOREV.md'ye göre verir. Her görev bitince lune testleri geçmeli; görsel olanlar Studio'da elle de kontrol edilir.

| # | Görev | Kabul kriteri |
|---|---|---|
| Ö0 | İçerik güvenliği testi: tarif tablosundaki tüm isimleri yasaklı kelime listesine karşı tarayan lune testi + oyuncu metinleri için `TextService` filtresi | Test, listeye bir yasaklı isim eklenince kırmızı oluyor; filtrelenmemiş oyuncu metni hiçbir yerde gösterilmiyor |
| Ö1 | `CraftResult` yükü ve sunucu tarafı (yeni / sunucuda ilk / Book % ) | Sunucu doğru bayrakları gönderiyor; testler var |
| Ö2 | "+1" uçuşu ve hedef çözümleme (`FlyTarget`) | Ingredient → slot, Pet/Gear → hedefi, Wear → Gardırop, yeni → ayrıca Book; dolu envanterde eşya dünyaya düşüyor |
| Ö3 | Sonuç kartı (büyüme, 3B model, isim, atlama) | Bilinen tarifte ~0.8 sn, yeni keşifte ~2.2 sn; dokununca atlanıyor |
| Ö4 | Dünya efektleri (kazan patlaması, yükselen model, isim) | Diğer oyuncular da görüyor |
| Ö5 | Nadirlik katmanları (veri yoksa `fromRecipeDepth`) | 6 katman, renk ve efekt büyüklüğü farklı |
| Ö6 | Keşif duyurusu + "Latest discoveries" animasyonu | Sunucuda ilk keşifte herkese bildirim |
| Ö7 | Hızlı yeniden karıştırma butonları | "Bununla karıştır" eşyayı 1. slota koyuyor |
| Ö8 | Book silüetleri + tarif görüntüleme | Keşfedilmemişler silüet, keşfedilmişte tarif görünüyor |
| Ö9 | Seri (streak) | 60 sn kuralı (cezasız), 3+ yıldız, 5/10/20 ödül |
| Ö10 | Kilometre taşları + kazan seviyesi | %10/25/50/75/100 kutlaması |
| Ö11 | "Efektleri azalt" ayarı | Sarsıntı/flaş kapanıyor, süreler kısalıyor |
| Ö12 | Dünyada ilk keşif (DataStore) + "İlk keşfeden" | İki sunucu aynı anda ilk diyemiyor |
| Ö13 | Gizem: "?" sonuç kartı, flip ve ses merdiveni | Karıştırmadan önce nadirlik görünmüyor; merdiven doğru notada duruyor; tarifler deterministik (test) |
| Ö14 | Book: "?" silüet, nadirlik ve ses + ses koleksiyonu | Keşfedilmemişte üçü de "?"; keşfedilince ses Book'tan çalınabiliyor |
| Ö15 | Yükseltme sekmesi: 2 aynı → +1 (en fazla +5) | Asla başarısız olmuyor; ★ gösterimi; `Upgrade` testleri |
| Ö16 | Dönüşüm: Rare+ eşya + katalizör → yeni form, geri alınabilir | Seviye/nadirlik korunuyor; geri alma ücretsiz; yeni form Book'ta ayrı kayıt |
| Ö17 | Wear kategorisi + ilk 7 kıyafet (her slottan en az bir) | Kıyafet üretilebiliyor, avatara doğru noktadan takılıyor, R6 ve R15'te çalışıyor |
| Ö18 | Gardırop ekranı: 3B önizleme, giy/çıkar, "Hemen giy" | Önizleme anında değişiyor; giyilen kıyafeti diğer oyuncular görüyor; yeniden doğunca kalıyor |
| Ö19 | Kayıtlı kombinler (3 adet) + "Oyun kıyafetlerimi gizle" ayarı | Tek dokunuşla kombin değişiyor; gizle açıkken kendi avatarı sade görünüyor |
| Ö20 | Simyacı unvanları + unvan ödülleri | Book %'sine göre unvan; adın altında etiket; ödül kıyafeti Gardırop'a düşüyor |
| Ö21 | Rehber Fokur (NPC): ilk görevler, ipuçları, sevinç animasyonları | Görev metinleri Fokur'dan geliyor; keşifte tepki veriyor; metinler 0.1'e uygun |
| Ö22 | `NextStep` + görev çubuğu bağlantısı (7.3 tablosu) | Her durumda tek hedef görünüyor; öncelik testleri geçiyor |
| Ö23 | Kademeli açılış (`Unlocks`) + Fokur tanıtımları | İlk dakikada en fazla 3 buton; her özellik ilk lazım olduğunda bir kez tanıtılıyor |
| Ö24 | Pet ve Gear'ı ana döngüye bağlama (malzeme getirme, hız, fener) | Pet seviyesiyle yarıçap büyüyor; Wear güç vermiyor |
| Ö25 | Takılma önleyiciler (yeniden doğan malzeme, dolu envanter → Yükselt, 2 dk ücretsiz ipucu) | Oyuncu hiçbir durumda hedefsiz kalmıyor |
| Ö26 | Etkinlik zamanlayıcı (`Events.current`) + duyuru + görev çubuğu geçişi | Tüm sunucularda aynı anda başlıyor; testler saat sınırlarını kapsıyor |
| Ö27 | 4 ana etkinlik + 3 mini etkinlik | Her biri 7.4'teki halkayı besliyor; Gizemli Tarif'te herkes ödül alıyor; Kombin Pisti'nde puan yok |
| Ö28 | Haftalık tema altyapısı + ilk tema (Okyanus) | Pazartesi otomatik geçiyor; tema eşyaları sonra da üretilebiliyor |
| Ö29 | Portal + 5 rün + yumuşak geri itme + portal sesi | Rünler eşiklerle yanıyor; kilitliyken nazik mesaj; `Portal.runes/canEnter` testleri |
| Ö30 | Merak ipuçları: kaçan malzeme, Book "Portalın Ötesi", Fokur repliği, sisli silüetler, "Yakında" tabelaları | Kaçan malzeme ~5 dk'da bir, sadece açılmamış bölgeden; Book sayfası "?" ile dolu |
| Ö31 | İlk bölge: Okyanus Kıyısı (yeni malzemeler, katalizör, simge yapı, açılış töreni, dönüş portalı) | 15–20 dk oyunla açılıyor; tören oynuyor; bölge Wear ödülü veriliyor; StreamingEnabled açık |
| Ö32 | Misafir ziyareti (haftalık tema + arkadaş daveti, 10 dk) | Süre bitince nazikçe başlangıca dönülüyor; kalıcı ödül yok, sadece gezinti |
| Ö33 | Sonraki bölgeler: Kristal Vadisi, Bulut Adaları, Yıldız Bahçesi | Her biri Ö31 kalıbıyla; her yeni bölge bir sonraki rün halkasını başlatıyor |

**İlk sprint önerisi:** Ö0 → Ö1 → Ö2 → Ö3. Ö0 küçük bir görev ama sonraki her içerik eklemesini otomatik olarak korur, bu yüzden en başta. Ö1–Ö3, istenen iki şeyi (eşyanın nereye gittiğinin görünmesi ve sonucun gösterişli olması) doğrudan çözer.
**Akış sprinti (omurga):** Ö22 → Ö23 → Ö25 → Ö24. Sonraki her özellik bu omurgaya takılır; bu yüzden ilk sprintten hemen sonra gelir.
**Karakter sprinti:** Ö17 → Ö18 → Ö20 → Ö21 → Ö19. Kıyafeti giyip göstermek çocuk için en güçlü ödül olduğundan ikinci sprintten önce gelebilir; sırayı oyun sahibi seçer.
**İkinci sprint:** Ö13 (gizem, Ö3'ün üstüne kurulur) → Ö15 (yükseltme) → Ö5 (nadirlik) → Ö16 (dönüşüm) → Ö14.
**Portal sprinti:** Ö29 → Ö30 → Ö31. Portal en baştan **görünür** olmalı (açılması sonra gelse bile); bu yüzden Ö29 ve Ö30, Akış sprintinin hemen ardından yapılabilir.
**Etkinlik sprinti:** Ö26 → Ö27 → Ö28 → Ö32.
**Daha sonra:** Ö33.
**Sonra:** Ö4, Ö6–Ö12.

---

## 7. Oyun akışı: zincirler birbirine bağlı, oyun basit hissettiriyor

Bu bölüm tüm sistemlerin **omurgasıdır**. Kural: **her sistemin çıktısı başka bir sistemin girdisidir.** Hiçbir eşya, hiçbir an "boşa" gitmez ve oyuncu hiçbir zaman "şimdi ne yapacağım?" diye kalmaz.

### 7.1 Üç döngü

| Döngü | Süre | Akış |
|---|---|---|
| **Ana döngü** | ~30 sn | **Topla → Karıştır → "?" açılır → +1 uçar → Giy / Kullan** → tekrar Topla |
| **Orta döngü** | ~10 dk | Book % artar → **unvan** → ödül kıyafeti → Gardırop; fazla eşyalar → **Yükselt**; nadir eşya → **Dönüştür** |
| **Uzun döngü** | günler | Koleksiyonu tamamlamak, kombinler, "Dünyada ilk" adı, kazanın seviyesi, saat başı etkinlikler |

### 7.2 Zincir haritası (her ok bir bağlantı)

```
                 ┌──────────── Pet (yakındaki malzemeleri sana getirir) ───────────┐
                 │            Gear (daha hızlı / gizli malzemeleri gösterir)       │
                 ▼                                                                 │
  [Harita] → TOPLA → KARIŞTIR → "?" → YENİ EŞYA ──┬── Ingredient → tekrar KARIŞTIR │
     ▲                                           ├── Pet  ─────────────────────────┤
     │                                           ├── Gear ─────────────────────────┘
     │                                           ├── Wear → GARDIROP → herkes görür
     │                                           └── Book % ↑ → UNVAN → ödül Wear
     │
     ├── aynı eşyadan 2 tane → YÜKSELT (+1) → daha güçlü Pet/Gear, daha parlak Wear
     ├── Rare+ eşya → DÖNÜŞTÜR ← katalizör (haritadan) ─┐
     └──────────────────────────────────────────────────┘
  Coin ← ilk keşif, seri, etkinlik → İPUCU → yeni KARIŞTIR
  SAAT BAŞI ETKİNLİK → her biri zincirin bir halkasını besler (7.4)
  RÜNLER → PORTAL → YENİ BÖLGE → yeni malzeme ve katalizör (bölüm 8)
```

**Bağlantı kuralları:**
- **Fazla eşya asla işe yaramaz değildir:** iki aynı eşya → Yükselt. Envanter dolarsa Fokur "Bunları yükseltebilirsin!" der.
- **Pet ve Gear ana döngüyü hızlandırır:** Pet yakındaki malzemeleri oyuncuya getirir (yarıçapı seviyeyle büyür), Kaykay daha hızlı yürütür, Fener gece gizli malzemeleri gösterir. Böylece üretmek toplamayı kolaylaştırır, toplamak da yeni üretimi.
- **Wear sadece görünüştür ve güç vermez.** Böylece "daha iyi kıyafeti olan kazanır" duygusu oluşmaz ve kıyafet saf bir ifade aracı olarak kalır.
- **Dönüşüm tekrar haritaya gönderir:** katalizör toplamak için.
- **Coin yalnızca oynayarak kazanılır** ve yalnızca ipucu ile kozmetik süslere harcanır.

### 7.3 Basit algılansın: "tek sonraki adım" ve kademeli açılış

**Tek sonraki adım:** Ekranın üstündeki sarı görev çubuğu (şu an "1/3 Grab 2 ingredients") **her zaman tek bir hedef** gösterir. Bu hedef `NextStep` fonksiyonundan gelir ve oyuncunun durumuna göre en anlamlı adımı seçer:

| Durum | Görev çubuğu | Fokur |
|---|---|---|
| Elinde < 2 malzeme | "Malzeme topla (1/2)" + haritada ışıltılı iz | "Etrafta parlayan şeyler var!" |
| 2+ malzeme var | "Kazanda karıştır" + kazan nabız atar | "Hadi bir şey deneyelim!" |
| Yeni Wear eşyası var | "Yeni kıyafetini giy" + Gardırop nabız atar | "Bunu giysene, çok yakışır!" |
| Aynı eşyadan 2 tane var | "Yükselt: Ejder Yavrusu → +1" | "İkisini birleştirebiliriz!" |
| 2 dk yeni keşif yok | "İpucu: Su ile bir şey dene" (ücretsiz küçük ipucu) | "Psst… suyu denedin mi?" |
| Etkinlik başladı | Etkinlik hedefi (7.4) | Etkinliği tek cümleyle duyurur |

**Kademeli açılış:** Oyun ilk dakikada sadece **Topla + Karıştır** gösterir. Diğer özellikler **ilk kez lazım olduğu anda** açılır. Fokur her açılışı tek cümle ve kısa bir parlama ile tanıtır:

| Açılan özellik | Ne zaman açılır |
|---|---|
| Karıştır | Başlangıç |
| Book | 3. keşifte |
| Gardırop | İlk Wear eşyası üretilince |
| Yükselt sekmesi | Envanterde ilk kez 2 aynı eşya olunca |
| Dönüştür | İlk Rare eşyada |
| Etkinlikler | 10 dk oynayınca ya da "Karıştırıcı" unvanında |
| Kombinler | 5 Wear eşyası olunca |

İlk ekranda **en fazla 3 buton** görünür. Detay çok olsa bile oyuncu her an sadece ihtiyacı olanı görür.

**Takılma önleyiciler (akışta kopukluk olmasın):**
- Haritada malzeme azaldıysa oyuncunun yakınında yeniden doğar.
- Envanter doluysa önce **Yükselt** önerilir, sonra fazlalar Book'a "hatıra" olarak kaydedilip kaldırılabilir.
- Oyuncu 2 dk boyunca yeni bir şey bulamazsa Fokur **ücretsiz** küçük bir ipucu verir.
- Bir sonraki unvana çok az kaldıysa görev çubuğu bunu söyler ("Usta Simyacı'ya 2 keşif kaldı!").

### 7.4 Etkinlikler: her zaman aktif bir şey olsun

**Takvim:** Sunucu saatine (UTC, `os.time()`) göre belirlenir. Böylece **bütün sunucularda aynı anda** başlar. Saat başında 10 dakikalık ana etkinlik, buçukta 5 dakikalık mini etkinlik var. Ana etkinlikler sırayla döner:

| Saat (mod 4) | Ana etkinlik (:00, 10 dk) | Beslediği halka |
|---|---|---|
| 0 | **Yıldız Yağmuru**: gökten yıldız malzemeleri ve katalizörler düşer | Topla + Dönüştür |
| 1 | **Renk Saati**: o saatin rengindeki eşyaları karıştırınca 2× coin ve özel parıltı | Karıştır |
| 2 | **Gizemli Tarif**: tüm sunucu birlikte gizli bir tarifi arar, 2 dakikada bir ipucu açılır. Biri bulduğunda **herkes** ödül alır | Book (birlikte keşif) |
| 3 | **Fokur'un Partisi**: kazanın başında dans ve konfeti, herkese ücretsiz ipucu, "Kombin Pisti"nde oyuncular kıyafetlerini gösterir | Gardırop (sosyal) |

**Mini etkinlik (:30, 5 dk)** sırayla döner: Altın Malzeme (haritada 3 altın malzeme saklanır), Çift Yükseltme (yükseltmede ekstra parıltı) veya Pet Gezintisi (pet'ler dans eder ve malzeme getirme yarıçapı artar).

**Haftalık tema:** Her pazartesi yeni bir tema başlar (Okyanus, Uzay, Orman…). Temayla birlikte 5–10 yeni malzeme ve tarif gelir. Böylece Book hep büyür ve geri dönmek için olumlu bir sebep oluşur.

**Etkinlik duyurusu:** Başlamadan 2 dk önce görev çubuğunun yanında küçük bir ikon ve sakin bir geri sayım belirir. Başlarken Fokur tek cümleyle duyurur ve görev çubuğu etkinlik hedefine geçer. Etkinlik bitince çubuk normal akışa döner. Kopukluk olmaz.

### 7.5 Etkinlikler ve ebeveyn ilkesi (bkz. 0.4)
- **Hiçbir şey sonsuza kadar kaçmaz.** Her etkinlik en geç 4 saatte bir tekrar eder. Haftalık tema eşyaları tema bittikten sonra da tarifle üretilebilir, sadece daha zor bulunur.
- "Şimdi gelmezsen kaybedersin" mesajı yok. Bildirimle oyuncuyu oyuna çağırma yok.
- Etkinlikler **birlikte oynama** üzerine kuruludur (Gizemli Tarif'te herkes kazanır). Kimse geride kalmaz.
- **Kombin Pisti'nde puanlama ya da sıralama yok.** Sadece olumlu emoji tepkileri var (❤️ ⭐ 😮). Görünüşe not vermek çocukları üzebilir.
- Etkinliğe giriş ücretsizdir, Robux istenmez.

### 7.6 Teknik notlar
- `Events.current(nowUtc) -> { id, endsAt, nextId, nextStartsAt }`: saf fonksiyon olmalı ve lune ile test edilmeli (saat sınırları, mod 4 dönüşü, :30 mini etkinlik).
- `NextStep.choose(playerState, eventState) -> { text, target, fokurLine }`: 7.3'teki tablonun önceliğini test et (etkinlik > yükseltme > yeni Wear > karıştır > topla > ipucu).
- `Unlocks.check(playerState) -> { yeni açılanlar }`: açılış bir kez gösterilir, DataStore'a kaydedilir.
- Etkinlik efektleri sunucuda başlatılır; istemciye `EventChanged` RemoteEvent'i gider.
- Haftalık tema verisi tarif tablosundadır ve 0.2'deki içerik testinden geçer.

---

## 8. Portal ve büyüyen harita: "Ötesinde ne var?"

Amaç: Oyuncu daha ilk dakikada **haritanın büyüyeceğini hissetsin** ve aklında hep aynı soru dolaşsın: *"O portalın ötesinde ne var?"* Bu merak, en güçlü ve en masum geri dönme sebebidir.

### 8.1 Portal: hep görünür, yavaş yavaş açılır
- Portal başlangıç alanından **her yerden görünen** bir tepenin üstündedir: büyük, taş bir halka. İçinde renkler döner ve gelecekteki bölgelerin **silüetleri** belli belirsiz geçer (dev bir ağaç, yüzen bir balina gölgesi, uçan adalar).
- Halkanın etrafında **5 rün** vardır. Oyuncu ilerledikçe rünler tek tek yanar. Bu, dünyanın içinde duran bir ilerleme çubuğudur.
  - Rünler keşif sayısına ve unvana bağlıdır (ör. 5, 10, 20 keşif, "Karıştırıcı" unvanı, ilk Rare eşya).
- Portala yaklaşınca **ötesinin sesi** duyulur: dalga sesi, martılar. Merak sesle de beslenir.
- Rünler tamamlanmadan dokunulursa yumuşak bir ışık seni nazikçe geri iter ve şu yazı çıkar: "Rünler yanınca açılacak: 2 rün kaldı ✨". Ceza ya da sert duvar yok.

### 8.2 Merakı canlı tutan küçük ipuçları ("kafasına girsin")
- **Portaldan kaçan malzeme:** Ara sıra (oyuncu başına yaklaşık 5 dk'da bir) portaldan parlayan, tanımadık bir malzeme fırlar ve yakına düşer. Toplanınca "Portalın ötesinden geldi!" yazar. Bu, yeni bölgenin malzemelerinden bir **tadımlıktır** ve karıştırılabilir. Böylece oyuncu ötesinin tadını önceden alır.
- **Book'ta "Portalın Ötesi" sayfası:** "?" ile dolu bir sayfa. Portaldan kaçan malzemelerle buradaki ilk kayıtlar açılır.
- **Fokur:** Ara sıra portala bakıp iç çeker: "O portal… bir gün açılacak. Ötesinde ne var acaba?" Bir rün yanınca heyecanla zıplar.
- **Haritanın kenarları:** Sisin içinde gelecekteki adaların silüetleri görünür. Kıyıda "Yakında" yazan, sevimli ahşap tabelalar durur.
- **Görev çubuğu (`NextStep`):** Bir rün yakındaysa bunu da söyler: "Portala 1 rün kaldı: 2 keşif daha!"

### 8.3 Harita nasıl büyüyor: bölgeler
Her bölge yeni malzemeler, bir katalizör, kendine özgü bir manzara ve bir "simge yapı" getirir. Hepsi aydınlık, renkli ve güvenlidir (0.1). Korkutucu mağara ya da karanlık orman yok.

| Sıra | Bölge | Yeni malzemeler (örnek) | Katalizör | Simge yapı |
|---|---|---|---|---|
| 0 | **Başlangıç Bahçesi** (şu anki harita) | Su, Ateş, Toprak, Çiçek… | — | Fokur'un kazanı |
| 1 | **Okyanus Kıyısı** | Deniz kabuğu, Dalga, Mercan, Kum | Su katalizörü | Batık değil, **yüzen** bir gemi evi |
| 2 | **Kristal Vadisi** | Kristal, Işık, Yankı | Işık katalizörü | Gökkuşağı yansıtan kristal ağaç |
| 3 | **Bulut Adaları** | Bulut, Rüzgâr, Tüy, Gökkuşağı | Rüzgâr katalizörü | Bulutlar arasında asılı köprüler |
| 4 | **Yıldız Bahçesi** (uzay) | Yıldız, Ay tozu, Kuyruklu yıldız | Yıldız katalizörü | Dev teleskop, yakın gezegenler |

- Bir bölge açıldığında portal ilk kez **büyük bir törenle** açılır: rünler sırayla parlar, halka dönmeye başlar, konfeti çıkar, Fokur dans eder. Ödül olarak o bölgeye özel bir Wear eşyası verilir (ör. Okyanus'ta "Deniz Kabuğu Taç").
- Her yeni bölge yeni bir rün halkası başlatır. Yani hep **bir sonraki** bölge görünür kalır. Merak hiç bitmez.
- **Geri dönüş:** Her bölgede başlangıca dönen küçük bir portal vardır. Bölgeler birbirine bağlı kalır. Eski bölgenin malzemeleri yeni tariflerde de kullanılır, böylece hiçbir bölge "eskimez".

### 8.4 Zincire bağlantı (7.2'nin devamı)
```
Keşif / Unvan / Rare → RÜN yanar → PORTAL açılır → YENİ BÖLGE
YENİ BÖLGE → yeni malzeme + yeni katalizör → yeni tarifler (Book büyür) + yeni dönüşümler
Portaldan kaçan malzeme → tadımlık tarif → merak → daha çok keşif → RÜN
Haftalık tema (7.4) → o haftanın teması bir bölgeyle eşleşir; etkinlik süresince o bölgenin portalı herkese "misafir" olarak açılır
```
- **Misafir ziyareti:** Portalı henüz açmamış bir oyuncu da haftalık temada ya da bir arkadaşı onu davet ettiğinde bölgeyi 10 dakikalığına gezebilir. "Gördüm, şimdi gerçekten açmak istiyorum" duygusu oluşur. Arkadaşlık da ödüllendirilir.

### 8.5 Ebeveyn ilkesi (0.4) ile uyum
- Portal ve bölgeler **asla Robux ile açılmaz**. Sadece oynayarak açılır.
- Rün eşikleri kısa tutulur. İlk bölge yaklaşık 15–20 dk oyunda açılır, sonrakiler kademeli uzar. Çocuk "hiç açılmayacak" diye hayal kırıklığına uğramaz.
- Kilitli portal **nazikçe** iter. Hiçbir zaman "yetersizsin" demez. Hep "çok az kaldı" der.
- Sesler ve ışık efektleri 0.5'e uyar (yumuşak, yanıp sönmeyen).

### 8.6 Teknik notlar
- **İlk sürüm:** Bölgeler aynı place içinde, haritadan uzakta duran ayrı alanlar olarak (Workspace/Zones/Ocean…) tutulur. Portal, kontrollü bir ışınlanmadır (karakteri bölgenin giriş noktasına taşır). Bu, Universe'teki diğer place'lere TeleportService ile geçmekten çok daha basittir ve veri kaybı riski taşımaz. **StreamingEnabled** açık olmalıdır ki uzak bölgeler performansı düşürmesin.
- **Erişim kontrolünü sunucu yapar:** Portal geçişi bir RemoteEvent isteğidir. Sunucu `Portal.canEnter(playerState, zoneId)` ile kontrol eder. İstemci "açıldı" diyemez.
- Saf fonksiyonlar (lune testleri):
  - `Portal.runes(playerState, zoneId) -> { yanmış rünler, sonraki eşik }`
  - `Portal.canEnter(playerState, zoneId, guestPass) -> boolean`
  - `Portal.escapedIngredient(playerState, now) -> itemId | nil` (sıklık sınırı ve henüz açılmamış bölgeden seçim)
- Sonraki aşama (isteğe bağlı): Bölgeler büyüyünce, Universe'teki ayrı place'lere taşınabilir. Bu, mevcut "12052026_2/_3" yerlerinden **farklı** olmalı. 84011711729475 test yeri olarak kalır.

---

## 9. Pet büyümesi: beslenir, büyür, hiç cezalandırmaz

Amaç: Pet, oyuncunun **oyundaki en iyi arkadaşı** olsun. Oyuncu onunla zaman geçirdikçe ve onu besledikçe pet büyür, yeni hareketler öğrenir ve ana döngüye (bölüm 7) daha çok katkı verir.

### 9.1 Temel kural (0.4 ile uyumlu): Sevgi var, ceza yok
- Pet **asla** ölmez, hastalanmaz, kaçmaz, küçülmez, "üzgün" ya da "aç" diye ağlamaz.
- Oyuncu oyunda değilken pet **hiçbir şey kaybetmez**. Geri dönünce sevinçle karşılar ("Seni özledim!" zıplaması), suçlama yok.
- "Acıkma" ölçeği yok. Onun yerine yalnızca dolan bir **Mutluluk** ölçeği var. Ölçek boşalmaz. Dolunca pet büyür, ölçek sıfırlanıp bir sonraki büyüme için tekrar dolar.

### 9.2 Büyüme aşamaları
| Aşama | Görünüm | Yeni yetenek |
|---|---|---|
| 🥚 Yumurta | Hafifçe sallanan yumurta | Oyuncuyu takip eder |
| 🐣 Bebek | Küçük, büyük gözlü | Yakındaki 1 malzemeyi parlatır (göstermek için) |
| 🐾 Yavru | Orta boy | Yakındaki malzemeleri oyuncuya getirir (küçük yarıçap) |
| ⭐ Genç | Normal boy, parıltı | Getirme yarıçapı büyür; kazanın yanında "yardım" animasyonu |
| 👑 Efsane | Büyük, aura | En büyük yarıçap; özel dans; kendine ait Book kaydı ("Efsane Jet Shark") |

- Büyüme **kalıcıdır**. Geri gitmez.
- Bu sistem 4.7'deki +1 yükseltmeyle birlikte çalışır: Aşama büyüklüğü ve yaşı belirler, +1 seviyesi parlaklığı ve küçük bonusları. İki ayrı ilerleme yolu oyuncuya hep bir hedef verir.

### 9.3 Mutluluk nasıl dolar?
| Kaynak | Mutluluk | Not |
|---|---|---|
| **Birlikte oynamak** (pet yanındayken oyunda geçen süre) | Dakikada +1 | Sadece **oyundayken** sayar; çevrimdışı zaman saymaz |
| **Beslemek** (karıştırılarak üretilen yiyecekler) | +5 … +25 | Yiyecek tarifleri: Elma + Bal = Tatlı Elma, Balık + Ateş = Izgara Balık vb. Pet'e göre "en sevdiği yemek" ×2 |
| **Sevmek** (pet'e tıklayınca sevme animasyonu) | +1 (dakikada en fazla 3) | Küçük kalpler çıkar |
| **Birlikte keşif** (pet yanındayken yeni keşif) | +10 | Pet keşfe sevinir |

- Her pet'in **en sevdiği yemek** Book'ta "?" olarak başlar ve bulunca açılır. Bu, karıştırmaya yeni bir sebep verir (bölüm 7.2'ye bağlanır).
- Eşikler kısa tutulur: Yumurta → Bebek yaklaşık 5 dk, Bebek → Yavru ~15 dk, Yavru → Genç ~45 dk, Genç → Efsane ~2 saat oyun. Çocuk ilk büyümeyi ilk oturumunda mutlaka görür.

### 9.4 Büyüme hızlandırıcı
- **Büyüme İksiri**: Kazanda üretilir (ör. Yıldız + Su = Büyüme İksiri). İçilince **10 dakika boyunca** mutluluk kazanımı ×2 olur. Pet'in üstünde küçük bir ışıltı ve kalan süre görünür.
- Saat başı etkinliklerde (7.4) ve seri ödüllerinde (4.3) ödül olarak da verilir.
- **Robux ile satılmaz** (0.4). İleride monetizasyon düşünülürse yalnızca kozmetik ürünler (pet şapkası, renk) olmalı. Büyüme satın alınmamalı, çünkü bu "parası olan çocuğun pet'i büyür" duygusu yaratır.
- Hızlandırıcılar üst üste binmez (en fazla ×2). Böylece denge bozulmaz.

### 9.5 Büyüme anı (gösteri)
- Mutluluk dolunca pet parlar, bir ışık topuna dönüşür, döner ve yeni aşamada belirir (~2 sn). Sonuç kartına benzer bir kart çıkar: "Jet Shark büyüdü! Artık **Yavru** 🐾 — yakındaki malzemeleri sana getirebilir!"
- Fokur (4.11) varsa sevinç repliği söyler. Sunucuda Efsane aşamasına ilk ulaşan oyuncu için duyuru yapılır (4.1).
- "+1" uçuşu dilinde: Mutluluk ölçeği dolarken pet ikonunun yanında kalpler yükselir.

### 9.6 Arayüz
- Items → Pet sekmesinde her pet'in kartında: aşama ikonu, Mutluluk çubuğu (sadece dolar), en sevdiği yemek ("?"), "Besle" butonu.
- Pet oyuncunun yanındayken başının üstünde ince bir Mutluluk çubuğu. Ayarlardan kapatılabilir.

### 9.7 Teknik notlar
- Veri: `pet = { itemId, stage = 0..4, happiness = 0..N, level = 0..5, boostEndsAt }`. Hepsini sunucu hesaplar.
- Oyunda geçen süre sunucuda `Heartbeat` biriktirerek değil, oyuncu başına dakikalık zamanlayıcıyla eklenir. Çevrimdışı süre hesaba katılmaz (ceza da ödül de yok).
- Saf fonksiyonlar (lune testleri):
  - `PetGrowth.addHappiness(pet, source, now) -> pet` (hız sınırları, en sevdiği yemek ×2, hızlandırıcı ×2, üst sınır)
  - `PetGrowth.stageFor(totalHappiness) -> stage`
  - `PetGrowth.thresholds()`; ilk büyümenin ≤ 5 dk olduğunu doğrulayan test
  - `PetGrowth.applyBoost(pet, now) -> pet` (üst üste binmeme testi)
  - Ceza olmadığını doğrulayan test: zaman ilerletildiğinde `happiness` ve `stage` asla azalmaz.

### 9.8 Görevler
| # | Görev | Kabul kriteri |
|---|---|---|
| Ö34 | `PetGrowth` modülü + veri + kayıt | Testler: eşikler, azalmama, hızlandırıcı ×2 sınırı |
| Ö35 | Mutluluk kaynakları: birlikte oynama, sevme, birlikte keşif | Dakika sınırları çalışıyor; çevrimdışı süre saymıyor |
| Ö36 | Pet yiyecekleri + "en sevdiği yemek" + Besle butonu | Yiyecekler 0.1'e uygun; en sevdiği "?" ile başlıyor |
| Ö37 | 5 aşamanın görünümü + büyüme gösterisi + kart | Yumurta → Bebek ilk oturumda görülüyor |
| Ö38 | Aşamaya göre yetenekler (parlatma, malzeme getirme, yarıçap) | Ö24 ile birleşik; Wear gibi güç dengesi bozulmuyor |
| Ö39 | Büyüme İksiri (tarif + etkinlik ödülü), Robux yok | 10 dk ×2, üst üste binmiyor, kalan süre görünüyor |

**Öneri:** Yayından sonraki **ilk güncelleme** olarak Ö34 → Ö35 → Ö37 → Ö36 → Ö38 → Ö39. Pet büyümesi oyuncuların geri dönmesi için en güçlü olumlu sebep olur ve 16+ değerlendirme döneminde aktif oynanma sağlar.

### 9.9 Avatar gelişimi: "daha iyisine sahip olma"
Pet ile aynı ilke avatar için de geçerlidir: Oyuncu **bir şey kaybetmez, hep bir şey kazanır.** Avatarın gelişimi görünür, kalıcı ve tamamen oyun içi çabayla olur.

**Avatar seviyeleri (Simyacı yolu, 4.11'in görsel karşılığı):**
| Unvan | Avatarda kalıcı olarak açılan | Seçilebilir mi? |
|---|---|---|
| Çırak | Basit simyacı şapkası | Evet, istenirse kapatılır |
| Karıştırıcı | Ayak izinde küçük kabarcıklar (Trail) | Evet |
| Mucit | Omuzda dönen minik kazan + gözlük | Evet |
| Usta Simyacı | Pelerin; pelerinin rengi en çok keşfedilen kategoriye göre (Pet → yeşil, Gear → mavi, Wear → mor) | Evet |
| Efsane Simyacı | Hafif aura + adın yanında taç ikonu | Evet |

- Her yeni unvanda bir **"Daha iyisi açıldı!"** kartı çıkar ve Gardırop'ta önizleme açılır. Oyuncu eskisini seçmeye devam edebilir. Hiçbir şey zorla değiştirilmez.

**Kıyafet yükseltme (4.7 ile aynı dil):**
- Wear eşyaları +1…+5 yükselir: +1 hafif parıltı, +3 renk geçişi, +5 kendi küçük efekti (ör. Yıldızlı Pelerin +5 arkasında yıldız tozu bırakır).
- Yükseltme asla başarısız olmaz ve eşya kaybolmaz.

**Set uyumu (pet + avatar):**
- Aynı temadan pet ve kıyafet birlikte kullanılınca (ör. Okyanus: Jet Shark + Deniz Kabuğu Taç) ikisi de aynı renkte hafifçe parlar ve oyuncunun adının yanında küçük bir set ikonu çıkar. Sadece görünüş, güç yok.
- Book'ta "Setler" sayfası: hangi setin hangi parçalarının bulunduğu "?" ile gösterilir (4.6).

**Gösterme ve paylaşma (olumlu sosyal):**
- Kombin Pisti (7.4) ve Gardırop'ta "Arkadaşına göster" butonu: Yakındaki arkadaşa avatarın 3B önizlemesi gider. Tepki olarak yalnızca olumlu emojiler kullanılabilir (❤️ ⭐ 😮). Puanlama ya da sıralama yok.

**Kurallar (0.4):**
- Avatar gelişimi Robux ile satın alınmaz. İleride kozmetik satış düşünülürse ayrı ve açıkça etiketli olmalı. Unvan ve seviye ödülleri asla satılmaz.
- Oyuncunun Roblox avatarı silinmez veya değiştirilmez. Tüm eklemeler aksesuar ve efekttir, tek dokunuşla gizlenebilir (4.10).
- "Senin avatarın diğerlerinden kötü" hissi verecek karşılaştırma yok. Unvanlar sadece övücüdür.

**Ek görevler:**
| # | Görev | Kabul kriteri |
|---|---|---|
| Ö40 | Unvana bağlı kalıcı avatar ödülleri + "Daha iyisi açıldı!" kartı | Her ödül gizlenebiliyor; eskisi seçilebiliyor |
| Ö41 | Wear +1…+5 görsel kademeleri | +1, +3 ve +5 farkı gözle görülüyor; testler |
| Ö42 | Pet + kıyafet set uyumu + Book "Setler" sayfası | Set parlaması sadece görsel; "?" ile başlıyor |
| Ö43 | "Arkadaşına göster" (sadece olumlu emoji) | Puan/sıralama yok; metin girişi yok |

**Güncelleme sırası önerisi:** 1. güncelleme: Pet büyümesi (Ö34–Ö39). 2. güncelleme: Karakter sprinti (Ö17–Ö21) + avatar gelişimi (Ö40–Ö43). İkisi birlikte "daha iyisine sahip olma" hissini hem pet'te hem avatarda kurar.
