# Mix Anything! – Görsel Tasarım

## 1. Sanat yönü
- **Tarz:** Parlak, tok, yuvarlak hatlı çizgi film tarzı ("chunky cartoon"). Keskin köşe yok, abartılı oranlar, sevimli yüzler.
- **Renk paleti:** Doygun ama yumuşak renkler. Zemin: çimen yeşili (#7BD66B) ve krem taş (#F2E3C6). Vurgu: sihirli yeşil (#4CFF8A), mor (#9B5CFF), altın (#FFC83D). Gölgeler mor tonlu, siyah değil.
- **Işık (kodla):** Lighting.Technology = Future, sabah güneşi (ClockTime 14), Atmosphere (hafif mor-mavi pus), Bloom (Intensity 0.6, Threshold 1.5), ColorCorrection (Saturation 0.15, Contrast 0.05), SunRays (hafif). Yumuşak, pastel bir gökyüzü (Sky).
- **Okunabilirlik:** Her önemli nesne uzaktan siluetiyle tanınmalı. Etkileşimli her şey hafifçe parlar ya da zıplar.

## 2. Harita: "Büyücü Çayırı" (yüzen ada)
Gökyüzünde yüzen, yuvarlak bir ada. Kenarlardan aşağıya şelaleler akar, çevrede küçük bulut adacıkları süzülür.

- **Merkez – Kazan Meydanı:** Yükseltilmiş, yuvarlak taş platform, zeminde parlayan mor rünler. Ortada dev yeşil kazan (sahnenin yıldızı). Etrafında 4 meşale ve oturma taşları.
- **Dört bölge (malzeme noktaları bölgelerine göre dağılır):**
  - **Lav Köşesi (kuzey):** Kızıl kayalar, küçük lav havuzu, kıvılcımlar → Volcano, Lightning.
  - **Buz Köşesi (doğu):** Kar, buz kristalleri, mavi ışık → Ice, Ghost.
  - **Pazar Köşesi (güney):** Renkli tenteler, kasalar, sepetler → Pizza, Banana, Cat.
  - **Mucit Atölyesi (batı):** Dişliler, borular, fıçılar → Rocket, Skateboard, Slime.
- **Dükkân:** Pazar Köşesi'nde, mor çizgili tenteli sevimli bir büyücü tezgâhı.
- **Keşif Panosu:** Meydanın kenarında dev, açık bir büyü kitabı heykeli. Sayfalarında sunucudaki son keşifler yazar (sosyal vitrin).
- **Yollar:** Meydandan dört bölgeye kıvrılan, taş döşeli yollar; kenarlarda fener direkleri ve mantar lambalar.
- **Doğma noktası:** Güney yolunun başı; oyuncu doğduğunda kazanı karşısında görsün.

## 3. Model üretim listesi (Studio Assistant / MCP `generate_mesh`)
Her istemin sonuna şu stil eki eklenir:
`, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset`

Modeller `ReplicatedStorage.Assets.Models` klasörüne, aşağıdaki **kimlik (ID)** adıyla kaydedilir. Beğenilmeyen bir model 2–3 kez yeniden üretilir, en iyisi seçilir.

### Malzemeler (10)
| ID | İstem |
|---|---|
| Cat | a small orange tabby cat sitting, big round eyes |
| Rocket | a small red and white toy rocket with fins |
| Pizza | a single slice of pepperoni pizza with melting cheese |
| Volcano | a tiny volcano with glowing orange lava on top |
| Ghost | a friendly little white ghost with a smile |
| Skateboard | a skateboard with colorful stickers and green wheels |
| Ice | a shiny blue ice crystal cube |
| Lightning | a yellow lightning bolt shape, glowing |
| Slime | a wobbly green slime blob with two eyes |
| Banana | a single ripe yellow banana |

### Sonuçlar (31)
| ID | İstem |
|---|---|
| AstroCat | a cat wearing a white astronaut helmet and suit |
| PizzaCat | an orange cat made of pizza, pepperoni spots |
| GhostKitty | a translucent white ghost cat floating |
| SnowLeopard | a cute white snow leopard cub with blue spots |
| ZapCat | a yellow electric cat with lightning bolt tail |
| GooCat | a green slime cat dripping goo |
| BananaCat | a cat wearing a banana peel as a hood |
| SkaterCat | a cat with a backwards cap riding a skateboard |
| LavaLion | a lion cub with a mane of flowing lava and fire |
| MegaCat | a giant fluffy orange cat with a crown |
| DeliveryRocket | a rocket carrying a pizza box |
| RocketBoard | a skateboard with a red rocket booster on the back |
| PhantomJet | a ghostly translucent white jet plane |
| ThunderRocket | a yellow rocket crackling with lightning |
| BananaRocket | a rocket shaped like a banana |
| SteamCloud | a puffy gray cloud with a happy face and steam |
| LavaPizza | a pizza slice with bubbling lava cheese |
| HauntedPizza | a pizza slice with a spooky ghost face |
| FrozenPizza | a pizza slice frozen inside a block of ice |
| BananaPizza | a pizza slice topped with banana slices |
| BananaPeelBoard | a skateboard made from a banana peel |
| BananaBlob | a yellow slime blob shaped like a banana |
| EctoBlob | a glowing translucent green ghost slime |
| Slushie | a colorful slushie cup with a straw |
| ElectroJelly | a yellow jelly blob with sparks |
| ThunderDragon | a small blue dragon with lightning wings |
| FrostSpirit | a floating ice spirit with crystal crown |
| IceSkates | a pair of light blue ice skates |
| HoverBoard | a futuristic glowing yellow hoverboard |
| MagmaSlug | an orange slug made of magma with glowing cracks |
| Gloop | a funny brown mud blob with silly eyes |

### Harita objeleri
| ID | İstem |
|---|---|
| Cauldron | a giant black iron witch cauldron with green bubbling potion |
| ShopStall | a cute wizard market stall with purple striped awning |
| BookStatue | a giant open magic spell book on a stone pedestal |
| Lantern | a cartoon street lantern with warm light |
| MushroomLamp | a glowing purple mushroom lamp |
| RuneStone | a round stone with glowing purple rune |
| LavaRock | a red rock with glowing lava cracks |
| IceCrystal | a large blue ice crystal cluster |
| MarketCrate | a wooden crate full of fruit |
| GearPipe | a brass pipe with gears and valves |
| Tree | a round fluffy cartoon tree |
| FloatingIslandRock | a floating rock island bottom with hanging roots |

## 4. Teknik kurallar
- Studio'da üretilen modeller ve harita objeleri Git'e değil, oyun dosyasına kaydedilir: düzenli olarak **Dosya → Roblox'a Kaydet**.
- Rojo, `Workspace` ve `ReplicatedStorage.Assets` altındaki Studio içeriğini silmemeli (`$ignoreUnknownInstances: true`).
- Kod, sonucun görselini `ReplicatedStorage.Assets.Models[ID]` içinde arar; bulamazsa eski basit Part görseline döner. Böylece modeller tek tek eklenebilir.
- Mobil performans: Her model mümkün olduğunca az parça; haritada toplam parça sayısı düşük tutulur, tekrar eden objeler aynı modelin kopyasıdır.

## 5. Parlaklık kuralları (G8)
- Bloom: Intensity 0.3, Threshold 2, Size 18. Lighting.ExposureCompensation −0.15.
- Neon sadece küçük vurgular için: rün çizgileri, fener başları, küçük kristaller. Büyük yüzeylerde SmoothPlastic, Glass, Ice veya Slate kullanılır. Kazan sıvısı da Glass.
- PointLight Brightness ≤ 2 (kazan ışığı dahil, pişirme sırasında da); Range ≤ 22.
- Parçacıkların LightEmission değeri ≤ 0.5.
- Büyük beyaz, krem ve sarı yüzeyler bir ton koyu tutulur: meydan, yollar, buz ve pazar zeminleri, bulutlar.
