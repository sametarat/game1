# Motor içi harita testi raporu (G10l)

- **Tarih:** 2026-12-05 18:37
- **Test place sürümü:** 15
- **Görev durumu:** COMPLETE
- **Sonuç:** BAŞARILI

`scripts/engine-test.sh` üretir; elle düzenleme.

| Kontrol | Sonuç | Ayrıntı |
|---|---|---|
| Yol bulma: doğma noktasından 47 hedefe yol var ve ≤15 sn | ✅ | en uzak: yumurta Volcano #3 9.8 sn |
| Butik: ≤ 150 parça, ayna + 3 manken | ✅ | 57 parça, ayna var, 3 manken |
| Yol bulma: butik/ayna | ✅ | butik aynası önü 1.5 sn, butik içi (mankenler) 1.8 sn |
| Görüş: doğma noktasından kazan görünüyor | ✅ |  |
| Görüş: sinematik kameradan kazan üstündeki sonuç | ✅ |  |
| Görüş: sinematik kameradan billboard | ✅ |  |
| Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var | ✅ |  |
| Sıkışma: hiçbir nokta bir objenin içinde değil | ✅ |  |
| Denetim: toplam parça < 800 | ✅ | 460 parça (malzeme modelleri hariç; onlar oyunda World ile gelir) |
| Denetim: ışıklar Brightness ≤ 2 | ✅ |  |
| Denetim: parçacık LightEmission ≤ 0.5 | ✅ |  |
| Denetim: Neon parça sayısı (sadece küçük vurgular) | ✅ | 19 Neon parça |
| Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) | ✅ | Intensity 0.30 Threshold 2.00 Size 18 |
| Denetim: Atmosphere okunabilir (Density ≤ 0.4) | ✅ | Density 0.25 Haze 1.20 |
| Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 | ✅ | Brightness 2.20 Exposure -0.15 |
| Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) | ✅ |  |
| Ada sınırı: zıplayarak çit aşılamıyor | ✅ |  |
| Pet: PlushShark R15 test karakterinin yanında görünür, ≥3 stud, ≤5 stud uzakta ve takibe hazır | ✅ | 15 parça, 15 görünür, boyut 3.2, 3.4 stud, Pet |
| Pet: PlushShark R6 test karakterinin yanında görünür, ≥3 stud, ≤5 stud uzakta ve takibe hazır | ✅ | 15 parça, 15 görünür, boyut 3.2, 3.4 stud, Pet |
| Billboard: sayfalar dönüyor, yazılar boş değil | ✅ | Page_discovery: 12 yazı → Page_mixes: 3 yazı |

## Log

```
[OK] Yol bulma: doğma noktasından 47 hedefe yol var ve ≤15 sn en uzak: yumurta Volcano #3 9.8 sn
[OK] Butik: ≤ 150 parça, ayna + 3 manken 57 parça, ayna var, 3 manken
[OK] Yol bulma: butik/ayna butik aynası önü 1.5 sn, butik içi (mankenler) 1.8 sn
[OK] Görüş: doğma noktasından kazan görünüyor 
[OK] Görüş: sinematik kameradan kazan üstündeki sonuç 
[OK] Görüş: sinematik kameradan billboard 
[OK] Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var 
[OK] Sıkışma: hiçbir nokta bir objenin içinde değil 
[OK] Denetim: toplam parça < 800 460 parça (malzeme modelleri hariç; onlar oyunda World ile gelir)
[OK] Denetim: ışıklar Brightness ≤ 2 
[OK] Denetim: parçacık LightEmission ≤ 0.5 
[OK] Denetim: Neon parça sayısı (sadece küçük vurgular) 19 Neon parça
[OK] Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2) Intensity 0.30 Threshold 2.00 Size 18
[OK] Denetim: Atmosphere okunabilir (Density ≤ 0.4) Density 0.25 Haze 1.20
[OK] Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0 Brightness 2.20 Exposure -0.15
[OK] Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön) 
[OK] Ada sınırı: zıplayarak çit aşılamıyor 
[PetEquip] user 0 equipped PlushShark: model created (placeholder), parent Workspace.PetDummy, at 3.200000762939453, 5.499999523162842, 54, 15 parts, meshes: none
[OK] Pet: PlushShark R15 test karakterinin yanında görünür, ≥3 stud, ≤5 stud uzakta ve takibe hazır 15 parça, 15 görünür, boyut 3.2, 3.4 stud, Pet
[PetEquip] user 0 equipped PlushShark: model created (placeholder), parent Workspace.PetDummy, at 3.200000047683716, 4, 54, 15 parts, meshes: none
[OK] Pet: PlushShark R6 test karakterinin yanında görünür, ≥3 stud, ≤5 stud uzakta ve takibe hazır 15 parça, 15 görünür, boyut 3.2, 3.4 stud, Pet
[PetEquip] user 0 PlushShark follow check: model gone (unequipped or respawned)
[PetEquip] user 0 PlushShark follow check: model gone (unequipped or respawned)
[OK] Billboard: sayfalar dönüyor, yazılar boş değil Page_discovery: 12 yazı → Page_mixes: 3 yazı
```
