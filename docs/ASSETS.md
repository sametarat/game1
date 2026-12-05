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

## Mesh'ler neden yüklenmiyor? (G12d)
- **Sahip raporu:** Sunucu açılınca her mesh/doku ID'si için Output'a şu satır yazılıyor:
  ```
  [AssetOwners] <id>: owner <ad> (User/Group), public domain <true/false>, type <tür>
  ```
- **Bu oturumda kesin cevap verilemedi:** Mesh'ler repoda değil; sadece senin place dosyandaki `Assets.Models` içinde. Motor testi ise Rojo derlemesini yayınladığı için o modelleri görmüyor. Başlangıç yerine dokunmama kuralı yüzünden oradan okumadım.
- **İki olası neden:**
  1. **Ağ:** 7430071xxx serisi bu ağda (proxy/VPN) `NetFail` veriyor. Başka bir ağda, örneğin telefon hotspot'unda, Studio'yu açınca yükleniyorsa sebep ağdır. Oyuncular etkilenmez.
  2. **Sahiplik:** `owner` senin hesabın (ColdHolly0050) ya da grubun değilse ve `public domain false` ise, mesh o oyunda yüklenmeyebilir.
- **Yapılacaklar, adım adım:**
  1. Studio'da Play'e bas. Output'ta `[AssetOwners]` satırlarını bul ve bu tabloya kopyala (ya da bana gönder).
  2. `owner` ColdHolly0050 değilse ve `public domain false` ise: modeli Creator Store'daki ücretsiz bir sürümle değiştir. Ya da kendi dosyan varsa onu 3D Importer ile kendi hesabına yükle (Asset Manager'da "Owned by me" altında görünmeli).
  3. `owner` sensen: Creator Dashboard → Creations → Development Items → Meshes içinde mesh'in "Moderation: Approved" olduğuna bak. Onaylı değilse yüklenmez.
  4. Sahip ve onay doğruysa sebep ağdır: başka bir ağda dene.

## Mesh yüklenemezse
- **Pet'ler:** `Client.Pets`, kuşanılan her pet'in mesh ve doku ID'lerini istemcide yüklemeyi deniyor. Biri yüklenemezse (NetFail ya da başka bir hata) veya pet'in hiçbir parçası görünmüyorsa, şunlar oluyor:
  - o oyuncunun ekranında mesh'li model hiç gösterilmiyor
  - yerine pet'in kodla kurulan yer tutucusu (iki malzemenin şekli, pet boyutunda) kuruluyor
  - Studio'da her pet için bir kez uyarı çıkıyor (hangi model, hangi ID'ler)
  Sunucuda pet modeli yok (G14); her istemci petleri kendi çiziyor. Studio Output'unda bir kez şu uyarı çıkıyor: `[PetEquip] Assets.Models.<id> could not load its meshes ...`
- **Diğer modeller:** Ortadaki bölge parçaları, vitrin modelleri gibi diğer modellerde şimdilik yedek görünüm yok.
