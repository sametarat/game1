# Creator Dashboard ürünleri

Yeni setler oyuncu verisine göre güncelleme olarak açılır (G12e). İlk yayında sadece aşağıdaki 8 ürün oluşturulur.

## İlk yayında oluşturulacak 8 ürün

Bunları `scripts/urunleri-olustur.py` oluşturur (adlar, fiyatlar ve açıklamalar betikteki ile aynı); ID'ler `~/oyunlar/urun-idleri.json` dosyasına yazılır. Elle oluşturmak istersen: Developer Products için Monetization → Developer Products, Game Pass için Monetization → Passes. Simgeler `assets/urunler/` içinde.

| Dashboard adı | Fiyat (R$) | Açıklama | Tür | Kod anahtarı |
|---|---|---|---|---|
| Galaxy Hat | 29 | A starry wizard hat. Cosmetic only, yours forever. | Developer Product | GalaxyHat |
| Galaxy Trail | 39 | Leave a sparkling galaxy trail when you run. Cosmetic only, yours forever. | Developer Product | GalaxyTrail |
| Galaxy Cape | 49 | A flowing cape full of stars. Cosmetic only, yours forever. | Developer Product | GalaxyCape |
| Galaxy Aura | 69 | Glowing galaxy rings around you. Cosmetic only, yours forever. | Developer Product | GalaxyAura |
| Galaxy Mix Effect | 79 | Your cauldron bursts in a purple galaxy when you mix. Cosmetic only, yours forever. | Developer Product | GalaxyMix |
| Galaxy Full Set | 179 | All 5 Galaxy items: hat, cape, aura, trail and mix effect (265 if bought one by one). | Developer Product | GalaxySet |
| Ingredient Pack | 25 | Get 1 of each of the 10 ingredients right away. | Developer Product (tekrar alınabilir) | IngredientPack |
| Fast Cauldron | 99 | Your mixes brew much faster. Forever. | Game Pass | QuickBrew |

- Hepsi şansa dayalı değil. Malzeme Paketi dışındakiler kalıcı sahiplik verir; paket tekrar alınabilir ama içeriği sabittir.
- **ID'ler bağlandı (G12g, 2026-12-05):** `scripts/urun-idlerini-bagla.py`, `~/oyunlar/urun-idleri.json`'daki 8 ID'yi fiyatları kontrol ederek `Config.luau`'ya yazdı (Hızlı Kazan Game Pass 2108396252; Developer Product'lar 37401800xx). Fiyatı tutmayan ürün bağlanmaz; `tests/productids.spec` betikteki fiyatları oyundakilerle karşılaştırır.
- **Simgeler:** `assets/urunler/*.png` (512×512) Dashboard'da ürün simgesi olarak kullanıldı. Oyunun içinde göstermek için Studio'ya (Asset Manager → Images) yüklenmeleri gerekiyor; o zamana kadar butik kodla çizilen önizlemeleri kullanıyor.
- ID'si 0 olan ürün oyunda satılmaz ("Yakında" görünür, satın alma denenmez).
- Başarı ödülleri ve coin ürünleri Robux ile satılmaz; Dashboard'da oluşturulmaz.

## Sonraki güncellemeler (şimdilik oluşturma)

Bunlar kodda `active = false`: butikte, mankenlerde ve karakter ekranında görünmez, satılmaz. Daha önce sahip olan giyebilir; ödenmiş bir makbuz yine verilir. Açmak için `Products.ACTIVE_SETS` içine set adını ekle.

| Config anahtarı | Ad (EN / TR) | Fiyat (R$) | Açıklama (EN / TR) |
|---|---|---|---|
| RainbowHat | Rainbow Crown / Gökkuşağı Tacı | 29 | A rainbow crown for your Hat slot. Yours forever. / Şapka yuvan için gökkuşağı tacı. Kalıcı. |
| RainbowCape | Rainbow Cape / Gökkuşağı Pelerini | 49 | A rainbow cape for your Back slot. Yours forever. / Sırt yuvan için gökkuşağı pelerini. Kalıcı. |
| RainbowAura | Rainbow Glow Aura / Gökkuşağı Işıltı Aurası | 69 | A soft rainbow glow around you. Yours forever. / Etrafında yumuşak gökkuşağı ışıltısı. Kalıcı. |
| RainbowTrail | Rainbow Trail / Gökkuşağı İzi | 39 | A rainbow trail behind you. Yours forever. / Arkanda gökkuşağı izi. Kalıcı. |
| RainbowMix | Rainbow Confetti Mix / Gökkuşağı Konfeti Mix | 79 | Your cauldron bursts into rainbow confetti. Yours forever. / Kazanın gökkuşağı konfetiyle patlar. Kalıcı. |
| SlimeHat | Slime Blob Hat / Slime Damla Şapka | 29 | A wobbly slime hat for your Hat slot. Yours forever. / Şapka yuvan için jöle gibi slime şapka. Kalıcı. |
| SlimeCape | Slime Cape / Slime Pelerini | 49 | A gooey green cape for your Back slot. Yours forever. / Sırt yuvan için yeşil slime pelerini. Kalıcı. |
| SlimeAura | Slime Bubble Aura / Slime Baloncuk Aurası | 69 | Slime bubbles float around you. Yours forever. / Etrafında slime baloncukları süzülür. Kalıcı. |
| SlimeTrail | Slime Drip Trail / Slime Damla İzi | 39 | A trail of slime drips behind you. Yours forever. / Arkanda slime damlası izi. Kalıcı. |
| SlimeMix | Slime Bubble Mix / Slime Baloncuk Mix | 79 | Your cauldron bursts into slime bubbles. Yours forever. / Kazanın slime baloncuklarıyla patlar. Kalıcı. |
| RainbowSet | Rainbow Set / Gökkuşağı Seti | 179 | All 5 Rainbow pieces. 179 instead of 265. Only offered if you own none of them. / 5 Gökkuşağı parçasının hepsi. 265 yerine 179. Sadece hiçbir parçası olmayana sunulur. |
| SlimeSet | Slime Set / Slime Seti | 179 | All 5 Slime pieces. 179 instead of 265. Only offered if you own none of them. / 5 Slime parçasının hepsi. 265 yerine 179. Sadece hiçbir parçası olmayana sunulur. |

## Kış Mix – Kış Seti (G18f, planlayıcı oluşturacak)

Sadece Kış Mix boyunca (2026-12-19 – 2027-01-07 UTC) satışta. Kod: `Products.EVENT_SETS`. Config'de ID'ler 0; oluşturulunca `~/oyunlar/urun-idleri.json`'a eklenip `scripts/urun-idlerini-bagla.py` ile bağlanır. Şans yok, kalıcı sahiplik.

| Config anahtarı | Dashboard adı (EN) | TR adı | Fiyat (R$) | Açıklama (EN) | Tür |
|---|---|---|---|---|---|
| FrostHat | Frost Beanie | Ayaz Beresi | 29 | A cozy icy-blue winter beanie with a pompom. Cosmetic only, yours forever. | Developer Product |
| FrostTrail | Frost Trail | Ayaz İzi | 39 | Leave a sparkling frosty trail when you run. Cosmetic only, yours forever. | Developer Product |
| FrostCape | Frost Cape | Ayaz Pelerini | 49 | A flowing icy-blue winter cape. Cosmetic only, yours forever. | Developer Product |
| FrostAura | Snowflake Aura | Kar Tanesi Aurası | 69 | Snowflake sparkles drift around you. Cosmetic only, yours forever. | Developer Product |
| FrostMix | Snowstorm Mix | Kar Fırtınası Mix | 79 | Your cauldron bursts in a snowy blue storm when you mix. Cosmetic only, yours forever. | Developer Product |
| FrostSet | Frost Full Set | Kış Seti | 179 | All 5 Frost items: beanie, cape, aura, trail and mix effect (265 if bought one by one). | Developer Product |

- Ücretsiz kış ödülleri (Kar İzi, Kar Şapkası, Kış Pelerini, "Kış Büyücüsü" unvanı) Robux ile satılmaz; Dashboard'da oluşturulmaz.

