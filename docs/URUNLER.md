# Creator Dashboard'da oluşturulacak ürünler (G12)

Bu ürünleri Creator Dashboard'da oluştur:
- Developer Products: Monetization → Developer Products
- Game Pass: Monetization → Passes

Her ürünün ID'sini bana ver; `src/shared/Config.luau` dosyasındaki `Config.ProductIds` ve `Config.GamePassIds` tablolarına yazacağım. ID'si 0 olan ürünün düğmesi oyunda "Yakında" görünür ve satın alma denenmez.

Hepsi kalıcı sahiplik verir ve şansa dayalı değildir. Tek istisna Malzeme Paketi: tekrar alınabilir ama içeriği yine sabittir.

## Developer Products (19)

| Config anahtarı | Ad (EN / TR) | Fiyat (R$) | Açıklama (EN / TR) |
|---|---|---|---|
| GalaxyHat | Galaxy Wizard Hat / Galaksi Büyücü Şapkası | 29 | A starry wizard hat for your Hat slot. Yours forever. / Şapka yuvan için yıldızlı büyücü şapkası. Kalıcı. |
| GalaxyCape | Galaxy Cape / Galaksi Pelerini | 49 | A deep-space cape for your Back slot. Yours forever. / Sırt yuvan için uzay pelerini. Kalıcı. |
| GalaxyAura | Galaxy Star Aura / Galaksi Yıldız Aurası | 69 | Tiny stars float around you. Yours forever. / Etrafında minik yıldızlar süzülür. Kalıcı. |
| GalaxyTrail | Galaxy Star Trail / Galaksi Yıldız İzi | 39 | A trail of stars behind you. Yours forever. / Arkanda yıldız izi. Kalıcı. |
| GalaxyMix | Galaxy Mix Effect / Galaksi Mix Efekti | 79 | Your cauldron bursts into stars. Yours forever. / Kazanın yıldızlarla patlar. Kalıcı. |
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
| GalaxySet | Galaxy Set / Galaksi Seti | 179 | All 5 Galaxy pieces (hat, cape, aura, trail, mix effect). 179 instead of 265. Only offered if you own none of them. / 5 Galaksi parçasının hepsi (şapka, pelerin, aura, iz, mix efekti). 265 yerine 179. Sadece hiçbir parçası olmayana sunulur. |
| RainbowSet | Rainbow Set / Gökkuşağı Seti | 179 | All 5 Rainbow pieces. 179 instead of 265. Only offered if you own none of them. / 5 Gökkuşağı parçasının hepsi. 265 yerine 179. Sadece hiçbir parçası olmayana sunulur. |
| SlimeSet | Slime Set / Slime Seti | 179 | All 5 Slime pieces. 179 instead of 265. Only offered if you own none of them. / 5 Slime parçasının hepsi. 265 yerine 179. Sadece hiçbir parçası olmayana sunulur. |
| IngredientPack | Ingredient Pack / Malzeme Paketi | 25 | 1 of each of the 10 shop ingredients. Anything that does not fit in your bag arrives when there is room. Can be bought again. / 10 dükkân malzemesinin her birinden 1 tane. Çantaya sığmayanlar yer açılınca gelir. Tekrar alınabilir. |

## Game Pass (1)

| Config anahtarı | Ad (EN / TR) | Fiyat (R$) | Açıklama (EN / TR) |
|---|---|---|---|
| QuickBrew | Quick Cauldron / Hızlı Kazan | 99 | Every mix brews twice as fast. Yours forever. / Her karışım iki kat hızlı pişer. Kalıcı. |

## Notlar
- **Ürün sayısı:** Görev metni "15 ürün" diyordu. Tam set de ayrı bir ürün olarak satıldığı için 3 set ürünü daha eklendi; Developer Product sayısı Malzeme Paketi'yle birlikte 19.
- **Satılmayanlar:** Başarı ödülleri (Kâşif Tacı, Epic Aurası, Yumurta Avcısı İzi) ve coin ürünleri Robux ile satılmaz; Dashboard'da oluşturulmaları gerekmez.
