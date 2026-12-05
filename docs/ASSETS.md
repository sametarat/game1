# Modeller ve mesh'ler

## Durum (2026-12-05)
- **Repoda mesh yok:** Repodaki kodda hiçbir MeshId yok. 7430071xxx serisinden bir ID de yok.
- **Kodla kurulan modeller:** Malzeme ve sonuç modelleri, Studio modeli yoksa `Shared.Shapes`'teki şekillerden kuruluyor. Bunlar sadece düz Part'lardan oluşuyor; mesh kullanmıyor ve ağ sorunundan etkilenmiyor.
- **Studio modelleri:** Mesh kullanan her model, place dosyasındaki `ReplicatedStorage.Assets.Models` klasöründen geliyor. Bu klasör Rojo'da `$ignoreUnknownInstances` olduğu için repoda değil. Hangi modelin hangi mesh'i kullandığını oyunun kendisi yazıyor (aşağıda).

## Hangi model hangi mesh'i kullanıyor
- **Rapor:** Sunucu açılırken her Studio modeli için Output'a bir satır yazılıyor:
  ```
  [AssetMeshes] <ModelAdı>: rbxassetid://..., rbxassetid://... (blocked here?)
  ```
- **İşaret:** `(blocked here?)`, ID'nin bu ağda NetFail veren 7430071xxx serisinden olduğunu gösteriyor (`AssetRules.BLOCKED_PREFIXES`).
- **Tabloyu doldurmak:** Studio'da Play'e basıp bu satırları aşağıdaki tabloya kopyala.

| Model (Assets.Models) | Tür | Mesh / doku ID'leri | 7430071xxx? |
|---|---|---|---|
| _(Studio'daki [AssetMeshes] çıktısından doldurulacak)_ | | | |

## Mesh yüklenemezse
- **Pet'ler:** `Client.PetFallback`, kuşanılan her pet'in mesh ve doku ID'lerini istemcide yüklemeyi deniyor. Biri yüklenemezse (NetFail ya da başka bir hata) veya pet'in hiçbir parçası görünmüyorsa, şunlar oluyor:
  - pet'in parçaları sadece o oyuncunun ekranında gizleniyor
  - yerine pet'in renginde bir küre ve adını yazan bir etiket konuyor
  Takip yine sunucudaki pet modeliyle çalışıyor. Output'ta şu satır görünüyor: `[PetEquip] client: <id> shows the backup look ...`
- **Diğer modeller:** Ortadaki bölge parçaları, vitrin modelleri gibi diğer modellerde şimdilik yedek görünüm yok.
