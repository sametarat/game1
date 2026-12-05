# Mix Çarşısı – Mix Anything'in dükkân güncellemesi (konsept)

**Tek cümle:** Karıştırarak bulduğun yaratıkları kendi tezgâhında sergile, bulmaca siparişleri karıştırarak hazırla, sokağın en iyi dükkânı ol.

## Neden ayrı oyun değil, güncelleme
- Karıştırma, keşif, billboard, butik, yumurta ve ses sistemi hazır. Dükkân bunların üstüne oturuyor.
- Mevcut oyuncu kitlesine yeni bir hedef veriyor; algoritma güncellemeyle geri gelen oyuncuyu ödüllendiriyor.
- Sıfırdan bir restoran oyunu kalabalık bir türe kopya gibi girer. Bu ise "karıştırarak işletme" olduğu için kendi türünde tek.

## Döngü
1. **Keşfet (var):** Malzeme topla, kazanda karıştır, yeni yaratık ve eşya bul.
2. **Tezgâhını aç:** Adaya yeni bir bölge gelir: **Mix Çarşısı**, yan yana dizili tezgâhlardan oluşan renkli bir sokak. Oyuncu girince boş bir tezgâh onundur (oturum boyunca; kira yok, coin masrafı yok). Bulduğu yaratıklar vitrinde sergilenir; tezgâh aynı zamanda koleksiyonunun vitrinidir.
3. **Bulmaca siparişler (oyunun kalbi):** Sokakta NPC çocuk müşteriler dolaşır. Baloncukta tarif değil **ipucu** yazar:
   - "Uçabilen sevimli bir şey!" → Astro Kitty, Jet Shark…
   - "Hem tatlı hem parlak" → Glitter Boba, Rainbow Boba…
   - "Henüz kimsenin görmediği bir şey!" → bulunmamış bir tarif.
   Oyuncu tezgâhındaki küçük kazanda karıştırıp siparişi verir: coin, bahşiş ve yıldız kazanır. İpuçları bulunmamış tarifleri işaret ettiği için sipariş çözmek yeni keşiflere götürür; merak döngüsü dükkânla birleşir.
4. **Gerçek oyuncular müşteri:** Başka oyuncular tezgâhına gelip sergilenen bir yaratığın **kopyasını coin ile sipariş edebilir**; sen hazırlarsın, onlar alır, sen coin kazanırsın. Fiyatlar sistem tarafından belirlenir (nadirliğe göre sabit), oyuncular arası pazarlık, takas ve Robux yoktur.
5. **Büyüt:**
   - Coin ile tezgâh dekoru: tente, tabela, ışıklar, masa, vitrin ayakları.
   - Daha büyük kazan: aynı anda 2 sipariş.
   - **Çırak:** Sen adada malzeme toplarken bildiğin tariflerle basit NPC siparişlerini kendisi hazırlar; geri döndüğünde kasada coin birikmiş olur.
6. **Şöhret:** Yıldızlar birikir. Billboard'da "Sokağın En İyi Dükkânı" sayfası, haftanın tezgâhı ve en çok sipariş çözen oyuncu görünür.

## Geri dönüş kancaları
- **Günün özel siparişi:** Her gün değişen, ödülü yüksek bir bulmaca.
- **Düzenli müşteriler:** Aynı NPC'ler geri gelir, isimleri ve sevdiği şeyler vardır ("Mia yine pembe bir şey istiyor").
- **Haftalık çarşı teması:** Uzay haftası, okyanus haftası. Temaya uyan siparişler iki kat yıldız verir.
- Çırak sayesinde oyuncu ayrılıp dönünce bir şey birikmiş olur.

## Para kazanma (CLAUDE.md kurallarına uygun)
- Kozmetik: tezgâh temaları (Galaksi Tezgâh, Şeker Tezgâh), tabela efektleri, kasa sesi.
- Kolaylık: Çırak hızı (sınırlı), ikinci kazan yuvası. Coin ile de ulaşılabilir, sadece daha yavaş.
- Şans kutusu yok. Oyuncular arası Robux ya da eşya takası yok (dolandırıcılık riski).

## Görsel kurgu
- Çarşı adanın kıyısında, meydandan görünen, şeker renkli bir sokak: tenteler, fenerler, uçuşan bayraklar.
- Tezgâh modüler: 1 taban + 6–8 değiştirilebilir parça (tente, tabela, raf, kazan, ışık). Model yükü düşük; dekor çeşitliliği renk ve parça kombinasyonundan gelir.
- NPC müşteriler: tek bir sevimli, tıknaz çocuk karakteri; renk, şapka ve aksesuarla çeşitlenir. Baloncuklarda ipucu ve küçük ikonlar.
- Sipariş tamamlanınca müşteri zıplar ve yıldız fırlar; kasa "ka-ching" sesi tek tonlu ses setinden gelir.

## Mobil
- Ayrı bir pişirme mini oyunu yok; karıştırma zaten mini oyun. Dokun, sürükle, karıştır.

## Kaba puan
| Ölçüt | Puan |
|---|---|
| 5 saniyede anlaşılır | 13/15 |
| Merak | 14/15 |
| Arkadaş çeker | 13/15 |
| Geri döndürür | 13/15 |
| Mobil uyumlu | 9/10 |
| Ajanla üretilebilir | 8/10 |
| Dürüst para | 9/10 |
| Özgün | 8/10 |
| **Toplam** | **~87/100** |

## Zamanlama
oyun1 yayınlanıp ilk 1–2 haftanın verisi (geri dönüş, oyun süresi) geldikten sonra. İlk sürüm (MVP) yaklaşık 5–7 günlük ajan işi: çarşı bölgesi, tezgâh, NPC sipariş sistemi, gerçek oyuncu siparişi, dekor ve çırak.
