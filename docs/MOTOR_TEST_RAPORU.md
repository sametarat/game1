# Motor içi harita testi raporu (G10l)

- **Tarih:** 2026-12-05 22:59
- **Test place sürümü:** 30
- **Görev durumu:** COMPLETE
- **Sonuç:** BAŞARILI

`scripts/engine-test.sh` üretir; elle düzenleme.

| Kontrol | Sonuç | Ayrıntı |
|---|---|---|
| Yol bulma: doğma noktasından 71 hedefe yol var ve ≤15 sn | ✅ | en uzak: yumurta Volcano #3 10.1 sn |
| Butik: ≤ 150 parça, ayna + 3 manken | ✅ | 57 parça, ayna var, 3 manken |
| Yol bulma: butik/ayna | ✅ | butik aynası önü 1.5 sn, butik içi (mankenler) 1.8 sn |
| Görüş: doğma noktasından kazan görünüyor | ✅ |  |
| Görüş: sinematik kameradan kazan üstündeki sonuç | ✅ |  |
| Görüş: sinematik kameradan billboard | ✅ |  |
| Görüş: doğma noktasından billboard (kış ağacı dahil) | ✅ |  |
| Kış: kar yığınları (12 adet) ≤ 30 parça | ✅ | 12 yığın, 24 parça |
| Kış: kar yığınları zeminde | ✅ |  |
| Kış: gizli Havuç/Kömür zeminde ve küçük (8 adet) | ✅ | 8 nokta, 40 parça  |
| Kış: ağaç parça bütçesi ≤ 60 | ✅ | 42 parça |
| Kış: kar dekoru parça bütçesi ≤ 45 | ✅ | 44 parça |
| Kış: Kar Dede parça bütçesi ≤ 20 | ✅ | 16 parça |
| Kış: 3 geyik yerde, geyik başına ≤ 25 parça | ✅ | 3 geyik  |
| Kış: kızak ≤ 30 parça, 4 koltuk | ✅ | 27 parça, 4 koltuk |
| Kış: ışık zinciri ve ağaç ışıkları yerinde | ✅ |  |
| Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var | ✅ |  |
| Sıkışma: hiçbir nokta bir objenin içinde değil | ✅ |  |
| Kış teaser: buz kubbe, 7 donmuş model, ≤ 60 parça | ✅ | 37 parça, 3 model |
| Kış teaser: kubbeye yürüyerek girilemiyor | ✅ |  |
| Kış teaser: başlayınca buz eriyor, tabela kalıyor | ✅ |  |
| Kış teaser: etkinlik bitince alan kaldırılıyor | ✅ |  |
| Denetim: toplam parça < 800 | ✅ | 728 parça (malzeme modelleri hariç; onlar oyunda World ile gelir) |
| Denetim: ışıklar Brightness ≤ 2 | ✅ |  |
| Denetim: parçacık LightEmission ≤ 0.5 | ✅ |  |
| Denetim: Neon parça sayısı (sadece küçük vurgular) | ✅ | 20 Neon parça |
| Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) | ✅ | Intensity 0.30 Threshold 2.00 Size 18 |
| Denetim: Atmosphere okunabilir (Density ≤ 0.4) | ✅ | Density 0.25 Haze 1.20 |
| Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 | ✅ | Brightness 2.20 Exposure -0.15 |
| Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) | ✅ |  |
| Ada sınırı: zıplayarak çit aşılamıyor | ✅ |  |
| Pet: sunucu sadece PetId niteliğini yazıyor | ✅ | PetId=PlushShark |
| Pet: modeli ≥ 3 stud | ✅ | en büyük kenar 3.2 |
| Pet hareketi (R15): kare arası sıçrama < 0,6 stud, zemine gömülmüyor | ✅ | en büyük sıçrama 0.53, ışınlanma 1, zeminden en az 0.90, sahibe en fazla 3.4 stud |
| Pet hareketi (R6): kare arası sıçrama < 0,6 stud, zemine gömülmüyor | ✅ | en büyük sıçrama 0.53, ışınlanma 1, zeminden en az 0.90, sahibe en fazla 3.4 stud |
| Billboard: sayfalar dönüyor, yazılar boş değil | ✅ | Page_discovery: 12 yazı → Page_mixes: 3 yazı |
| Kilit çitleri: 72 yönde yürüyerek ve zıplayarak geçilemiyor | ✅ |  |
| Kilit çitleri: dışarıdaki zeminden duvarın üstüne zıplanamıyor | ✅ |  |
| Kilit çitleri: tabela okunuyor ve meydandan görünüyor | ✅ |  |
| Kilit çitleri: parça bütçesi (3 bölge ≤ 120) | ✅ | 108 parça |
| Kilit çitleri: bölge açılınca çit kalkıyor | ✅ | 0 bölge çiti kaldı |

## Log

```
[OK] Yol bulma: doğma noktasından 71 hedefe yol var ve ≤15 sn en uzak: yumurta Volcano #3 10.1 sn
[OK] Butik: ≤ 150 parça, ayna + 3 manken 57 parça, ayna var, 3 manken
[OK] Yol bulma: butik/ayna butik aynası önü 1.5 sn, butik içi (mankenler) 1.8 sn
[OK] Görüş: doğma noktasından kazan görünüyor 
[OK] Görüş: sinematik kameradan kazan üstündeki sonuç 
[OK] Görüş: sinematik kameradan billboard 
[OK] Görüş: doğma noktasından billboard (kış ağacı dahil) 
[OK] Kış: kar yığınları (12 adet) ≤ 30 parça 12 yığın, 24 parça
[OK] Kış: kar yığınları zeminde 
[OK] Kış: gizli Havuç/Kömür zeminde ve küçük (8 adet) 8 nokta, 40 parça 
[OK] Kış: ağaç parça bütçesi ≤ 60 42 parça
[OK] Kış: kar dekoru parça bütçesi ≤ 45 44 parça
[OK] Kış: Kar Dede parça bütçesi ≤ 20 16 parça
[OK] Kış: 3 geyik yerde, geyik başına ≤ 25 parça 3 geyik 
[OK] Kış: kızak ≤ 30 parça, 4 koltuk 27 parça, 4 koltuk
[OK] Kış: ışık zinciri ve ağaç ışıkları yerinde 
[OK] Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var 
[OK] Sıkışma: hiçbir nokta bir objenin içinde değil 
[OK] Kış teaser: buz kubbe, 7 donmuş model, ≤ 60 parça 37 parça, 3 model
[OK] Kış teaser: kubbeye yürüyerek girilemiyor 
[OK] Kış teaser: başlayınca buz eriyor, tabela kalıyor 
[OK] Kış teaser: etkinlik bitince alan kaldırılıyor 
[OK] Denetim: toplam parça < 800 728 parça (malzeme modelleri hariç; onlar oyunda World ile gelir)
[OK] Denetim: ışıklar Brightness ≤ 2 
[OK] Denetim: parçacık LightEmission ≤ 0.5 
[OK] Denetim: Neon parça sayısı (sadece küçük vurgular) 20 Neon parça
[OK] Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) Intensity 0.30 Threshold 2.00 Size 18
[OK] Denetim: Atmosphere okunabilir (Density ≤ 0.4) Density 0.25 Haze 1.20
[OK] Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 Brightness 2.20 Exposure -0.15
[OK] Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) 
[OK] Ada sınırı: zıplayarak çit aşılamıyor 
[PetEquip] user 0 pet PlushShark (drawn by each client)
[OK] Pet: sunucu sadece PetId niteliğini yazıyor PetId=PlushShark
[OK] Pet: modeli ≥ 3 stud en büyük kenar 3.2
[OK] Pet hareketi (R15): kare arası sıçrama < 0,6 stud, zemine gömülmüyor en büyük sıçrama 0.53, ışınlanma 1, zeminden en az 0.90, sahibe en fazla 3.4 stud
[OK] Pet hareketi (R6): kare arası sıçrama < 0,6 stud, zemine gömülmüyor en büyük sıçrama 0.53, ışınlanma 1, zeminden en az 0.90, sahibe en fazla 3.4 stud
[OK] Billboard: sayfalar dönüyor, yazılar boş değil Page_discovery: 12 yazı → Page_mixes: 3 yazı
[OK] Kilit çitleri: 72 yönde yürüyerek ve zıplayarak geçilemiyor 
[OK] Kilit çitleri: dışarıdaki zeminden duvarın üstüne zıplanamıyor 
[OK] Kilit çitleri: tabela okunuyor ve meydandan görünüyor 
[OK] Kilit çitleri: parça bütçesi (3 bölge ≤ 120) 108 parça
[OK] Kilit çitleri: bölge açılınca çit kalkıyor 0 bölge çiti kaldı
```
