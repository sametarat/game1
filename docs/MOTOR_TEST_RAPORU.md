# Motor içi harita testi raporu (G10l)

- **Tarih:** 2026-12-05 17:35
- **Test place sürümü:** 5
- **Görev durumu:** COMPLETE
- **Sonuç:** BAŞARILI

`scripts/engine-test.sh` üretir; elle düzenleme.

| Kontrol | Sonuç | Ayrıntı |
|---|---|---|
| Yol bulma: doğma noktasından 47 hedefe yol var ve ≤15 sn | ✅ | en uzak: yumurta Volcano #3 9.8 sn |
| Yol bulma: butik/ayna | ✅ | haritada butik/ayna yok (henüz yapılmadı), atlandı |
| Görüş: doğma noktasından kazan görünüyor | ✅ |  |
| Görüş: sinematik kameradan kazan üstündeki sonuç | ✅ |  |
| Görüş: sinematik kameradan billboard | ✅ |  |
| Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var | ✅ |  |
| Sıkışma: hiçbir nokta bir objenin içinde değil | ✅ |  |
| Denetim: toplam parça < 800 | ✅ | 403 parça (malzeme modelleri hariç; onlar oyunda World ile gelir) |
| Denetim: ışıklar Brightness ≤ 2 | ✅ |  |
| Denetim: parçacık LightEmission ≤ 0.5 | ✅ |  |
| Denetim: Neon parça sayısı (sadece küçük vurgular) | ✅ | 19 Neon parça |
| Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) | ✅ | Intensity 0.30 Threshold 2.00 Size 18 |
| Denetim: Atmosphere okunabilir (Density ≤ 0.4) | ✅ | Density 0.25 Haze 1.20 |
| Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 | ✅ | Brightness 2.20 Exposure -0.15 |
| Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) | ✅ |  |
| Ada sınırı: zıplayarak çit aşılamıyor | ✅ |  |

## Log

```
[OK] Yol bulma: doğma noktasından 47 hedefe yol var ve ≤15 sn en uzak: yumurta Volcano #3 9.8 sn
[OK] Yol bulma: butik/ayna haritada butik/ayna yok (henüz yapılmadı), atlandı
[OK] Görüş: doğma noktasından kazan görünüyor 
[OK] Görüş: sinematik kameradan kazan üstündeki sonuç 
[OK] Görüş: sinematik kameradan billboard 
[OK] Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var 
[OK] Sıkışma: hiçbir nokta bir objenin içinde değil 
[OK] Denetim: toplam parça < 800 403 parça (malzeme modelleri hariç; onlar oyunda World ile gelir)
[OK] Denetim: ışıklar Brightness ≤ 2 
[OK] Denetim: parçacık LightEmission ≤ 0.5 
[OK] Denetim: Neon parça sayısı (sadece küçük vurgular) 19 Neon parça
[OK] Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) Intensity 0.30 Threshold 2.00 Size 18
[OK] Denetim: Atmosphere okunabilir (Density ≤ 0.4) Density 0.25 Haze 1.20
[OK] Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 Brightness 2.20 Exposure -0.15
[OK] Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) 
[OK] Ada sınırı: zıplayarak çit aşılamıyor 
```
