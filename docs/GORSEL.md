# Mix Anything! – Görsel Tasarım

## 1. Sanat yönü
- **Tarz:** Parlak, tok, yuvarlak hatlı çizgi film tarzı ("chunky cartoon"). Keskin köşe yok, abartılı oranlar, sevimli yüzler.
- **Renk paleti:** Doygun ama yumuşak renkler. Zemin: çimen yeşili (#7BD66B) ve krem taş (#F2E3C6). Vurgu: sihirli yeşil (#4CFF8A), mor (#9B5CFF), altın (#FFC83D). Gölgeler mor tonlu, siyah değil.
- **Işık (kodla):** Lighting.Technology = Future, sabah güneşi (ClockTime 14), Atmosphere (hafif mor-mavi pus), Bloom (Intensity 0.3, Threshold 2; bkz. §5), ColorCorrection (Saturation 0.15, Contrast 0.05), SunRays (hafif). Yumuşak, pastel bir gökyüzü (Sky).
- **Okunabilirlik:** Her önemli nesne uzaktan siluetiyle tanınmalı. Etkileşimli her şey hafifçe parlar ya da zıplar.

## 2. Harita: "Büyücü Çayırı" (yüzen ada)
Gökyüzünde yüzen, yuvarlak bir ada. Kenarlardan aşağıya şelaleler akar, çevrede küçük bulut adacıkları süzülür.

- **Merkez – Kazan Meydanı:** Yükseltilmiş, yuvarlak taş platform, zeminde parlayan mor rünler. Ortada dev yeşil kazan (sahnenin yıldızı). Etrafında 4 meşale ve oturma taşları.
- **Dört bölge (malzeme noktaları bölgelerine göre dağılır; ölçüler `MapLayout`'ta):**
  - **Volkan (kuzey):** Kızıl kayalar, küçük lav havuzu, kıvılcımlar → DinoEgg, Rocket.
  - **Okyanus ve Gökkuşağı (doğu):** Kum zemin, mercanlar → Shark, Rainbow.
  - **Oyuncak Pazarı (güney):** Pembe zemin, renkli oyuncak blokları, market binası → Plushie, BubbleTea, Kitten.
  - **Slime Laboratuvarı (batı):** Mor taş zemin, slime fıçıları → Slime, Squishy, Glitter.
- **Dükkân:** Oyuncak Pazarı'nda, kapısı meydana bakan küçük büyücü marketi (G10d).
- **Dev Keşif Billboard'u:** Kuzey yolunun üstünde kapı gibi duran dev ekran; doğma noktasından ve kazandan okunur (G10b).
- **Mix Bilgisayarı:** Kazanın önünde, kazana borularla bağlı konsol (G10f).
- **Kenarlar:** Alçak ahşap çit; dört şelale; uzakta süzülen küçük adalar ve bulutlar.
- **Yollar:** Meydandan dört bölgeye kıvrılan, taş döşeli yollar; kenarlarda fener direkleri ve mantar lambalar.
- **Doğma noktası:** Güney yolunun başı; oyuncu doğduğunda kazanı karşısında görsün.

## 3. Model üretim listesi (Studio Assistant / MCP `generate_mesh`)
Her istemin sonuna şu stil eki eklenir:
`, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset`

Modeller `ReplicatedStorage.Assets.Models` klasörüne, aşağıdaki **kimlik (ID)** adıyla kaydedilir. Beğenilmeyen bir model 2–3 kez yeniden üretilir, en iyisi seçilir.

### Gerçekçi stil v2 (kullanıcı: "emoji kafasından çık, gerçek boyutlarda ve gerçeğe yakın") – ÖNCE BUNU KULLAN
Stil: **stilize gerçekçi.** Gerçek oranlar, gerçek malzemeler (kürk, kumaş, cam, plastik, pul), ama sevimli ve dost canlısı. Fotogerçekçi değil, çünkü Roblox avatarlarının yanında fotoğraf gibi bir nesne yabancı duruyor. Emojiden türeme kavramlar yok: gökkuşağı "kavanozda minik gökkuşağı", simli "cam kavanozda sim" olur.

**Studio'da:** `/generate_mesh` + aşağıdaki satır. Parça planını olduğu gibi kabul et, üçgen sayısını yaklaşık 6000 yap. Modelin adı ID ile birebir aynı olsun, `ReplicatedStorage → Assets → Models` içine koy. Her modeli 2–3 kez üret, yüzü bozuk çıkanı kullanma.

Boy (stud, en uzun kenar): gerçek boyutun Roblox ölçeğine çevrilmiş hâli (1 stud ≈ 28 cm), en küçük 1,2 stud (telefonda görünsün diye). Boyu oyun ayarlıyor; G16e.

| # | ID | Boy | Yapıştırılacak satır |
|---|---|---|---|
| 1 | Kitten | 1.3 | `a real orange tabby kitten sitting, soft fluffy fur, natural big eyes, friendly expression, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 2 | Plushie | 1.3 | `a real brown teddy bear plush toy, soft fabric texture with visible stitching, button eyes, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 3 | BubbleTea | 1.2 | `a real plastic cup of brown sugar milk bubble tea with a wide straw and tapioca pearls at the bottom, sealed lid, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 4 | Slime | 1.2 | `a glossy translucent green toy slime blob, slightly melting, wet shiny surface, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 5 | Squishy | 1.2 | `a soft pink foam squishy toy shaped like a dumpling with a small printed smile, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 6 | Glitter | 1.2 | `a small glass jar with a cork lid filled with sparkling purple and pink glitter, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 7 | Shark | 4.3 | `a young blue shark, realistic body and fins, friendly gentle expression, mouth closed, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 8 | Rainbow | 1.2 | `a small glass jar with a cork lid holding a tiny glowing rainbow and a little cloud inside, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 9 | DinoEgg | 1.2 | `a large speckled green dinosaur egg with a thin crack, stone-like matte shell, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 10 | Rocket | 2.2 | `a red and white model rocket toy with fins and a pointed nose cone, painted metal, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 11 | CrystalDragon | 3.0 | `a small dragon made of glowing purple crystal, faceted translucent body, friendly face, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 12 | Unicorn | 3.0 | `a white pony unicorn with a pastel rainbow mane and a pearly horn, friendly eyes, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 13 | JetShark | 3.5 | `a young blue shark wearing a small jet pack and flight goggles, realistic body, friendly, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 14 | RocketRex | 3.5 | `a young T-rex dinosaur riding a red model rocket, scaly skin, friendly expression, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 15 | RainbowRaptor | 3.0 | `a small raptor dinosaur with soft rainbow-colored feathers, friendly expression, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |
| 16 | Megalodon | 4.0 | `a giant prehistoric megalodon shark, realistic body, friendly gentle expression, mouth closed, stylized realistic 3D model, realistic proportions and materials, appealing and friendly, high quality game asset, single object, no base, no text` |

Aşağıdaki eski "İlk yayın sırası" (tıknaz çizgi film stili) artık kullanılmıyor; sadece kayıt için duruyor.

### İlk yayın sırası (16 model, kopyala-yapıştır)
İlk yayın için sadece bunlar yeter: 10 malzeme (her oyuncu her an görüyor) ve 6 Epic (oyunun en büyük "vay" anları). Kalan 25 sonuç ileride.

**Studio'da her biri için:**
1. Assistant'ı aç ve `/generate_mesh` yaz, ardından aşağıdaki satırı yapıştır.
2. Beğenmezsen aynı satırla 1–2 kez daha üret, en iyisini seç.
3. Çıkan modeli Explorer'da `ReplicatedStorage → Assets → Models` klasörüne taşı (klasörler Rojo ile zaten var).
4. Modelin adını soldaki **ID** ile birebir aynı yap (büyük/küçük harf dahil).
5. Hepsi bitince **File → Save to Roblox**. Rojo modelleri silmez (`$ignoreUnknownInstances`).

Boyut, konum ve yüzme hareketini oyun kendisi ayarlıyor; modeli büyütüp küçültmene gerek yok.

| # | ID | Yapıştırılacak satır |
|---|---|---|
| 1 | Kitten | `a tiny fluffy orange kitten sitting, huge sparkly eyes, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 2 | Plushie | `a soft brown teddy bear plush toy with stitched details, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 3 | BubbleTea | `a cup of bubble tea with a big straw and tapioca pearls, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 4 | Slime | `a wobbly green slime blob with two eyes, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 5 | Squishy | `a soft pink squishy toy shaped like a dumpling with a cute face, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 6 | Glitter | `a small jar overflowing with purple and pink glitter sparkles, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 7 | Shark | `a cute chubby blue cartoon shark smiling, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 8 | Rainbow | `a small puffy rainbow arch with two little clouds at the ends, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 9 | DinoEgg | `a speckled green dinosaur egg with a small crack, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 10 | Rocket | `a small red and white toy rocket with fins, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 11 | CrystalDragon | `a small dragon made of shiny purple crystals, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 12 | Unicorn | `a cute white unicorn with a rainbow mane and sparkles, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 13 | JetShark | `a blue shark with a jet engine on its back and goggles, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 14 | RocketRex | `a little T-rex riding a red rocket, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 15 | RainbowRaptor | `a raptor dinosaur with rainbow feathers, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |
| 16 | Megalodon | `a huge friendly prehistoric shark with big teeth, cute chunky cartoon style, bright saturated colors, rounded shapes, clean simple shapes, game asset` |

### Malzemeler (10)
| ID | İstem |
|---|---|
| Kitten | a tiny fluffy orange kitten sitting, huge sparkly eyes |
| Plushie | a soft brown teddy bear plush toy with stitched details |
| BubbleTea | a cup of bubble tea with a big straw and tapioca pearls |
| Slime | a wobbly green slime blob with two eyes |
| Squishy | a soft pink squishy toy shaped like a dumpling with a cute face |
| Glitter | a small jar overflowing with purple and pink glitter sparkles |
| Shark | a cute chubby blue cartoon shark smiling |
| Rainbow | a small puffy rainbow arch with two little clouds at the ends |
| DinoEgg | a speckled green dinosaur egg with a small crack |
| Rocket | a small red and white toy rocket with fins |

### Sonuçlar (31)
| ID | İstem |
|---|---|
| GalaxySlime | a purple slime blob with stars and galaxy swirls inside |
| PlushDino | a soft green plush dinosaur toy |
| JetShark | a blue shark with a jet engine on its back and goggles |
| BobaSquishy | a squishy toy shaped like a bubble tea cup with a face |
| RainbowKitty | a kitten with rainbow striped fur |
| GooKitty | a green slime kitten dripping goo |
| PlushKitty | a soft plush toy kitten with button eyes |
| SharkCat | a kitten wearing a shark hoodie |
| AstroKitty | a kitten in a white astronaut suit and helmet |
| DinoKitty | a kitten wearing a dinosaur costume with spikes |
| BobaCat | a cat sitting inside a bubble tea cup |
| RocketRex | a little T-rex riding a red rocket |
| RainbowRaptor | a raptor dinosaur with rainbow feathers |
| Megalodon | a huge friendly prehistoric shark with big teeth |
| CrystalDragon | a small dragon made of shiny purple crystals |
| DinoSquishy | a squishy toy shaped like a baby dinosaur |
| SlimeShark | a green slime shark dripping goo |
| PlushShark | a soft blue plush shark toy |
| RainbowShark | a shark with rainbow stripes |
| RainbowSlime | a slime ball with rainbow layers |
| SquishBall | a squishy stress ball with a happy face |
| SlimeBoba | a bubble tea cup filled with green slime |
| Unicorn | a cute white unicorn with a rainbow mane and sparkles |
| SparkleBear | a teddy bear covered in glitter sparkles |
| Firework | a colorful firework rocket with sparkles |
| GlitterBoba | a bubble tea cup full of glitter |
| RainbowJet | a small jet plane leaving a rainbow trail |
| RainbowBoba | a bubble tea with rainbow colored layers |
| MochiBun | a round soft mochi bun shaped like a teddy bear face |
| Teddynaut | a teddy bear wearing an astronaut helmet |
| Gloop | a funny brown mud blob with silly eyes |

### Kış Mix (G18e) – etkinlik malzemesi ve 4 kış sonucu
Şu an yer tutucu: `Shared.Shapes.Snowflake`, sonuçlar iki şekli birleştiriyor. Mesh gelince `ReplicatedStorage.Assets.Models[ID]` olarak ekle.
| ID | İstem |
|---|---|
| Snowflake | a chunky six-armed icy blue snowflake standing upright with a tiny smiling face, soft frosted edges |
| SnowKitty | a fluffy white kitten with snowflake patterns in its fur and a little blue scarf |
| HotCocoa | a cozy mug of hot cocoa with whipped cream and tiny marshmallows, a candy cane on the side |
| IceShark | a cute chubby shark made of light blue ice with frosty fins and sparkles |
| FrostDragon | a small friendly dragon with icy blue scales, frosty crystal wings and snowflake spikes |
| SnowPile (harita) | a soft round snow mound with a smaller lump on top, smooth and bright white |
| Carrot (G18j) | a small fresh orange carrot with a leafy green top and a tiny happy face |
| Coal (G18j) | a small shiny lump of black coal with two little white eyes, cute |
| SnowBuddy (G18j) | a small chubby snowman made of three snowballs, carrot nose, coal eyes and coal buttons, friendly smile |
| Reindeer (G18k) | a chubby, round cartoon reindeer with big round eyes, a soft brown nose, small antlers and a knitted scarf, standing, toy-like, friendly |
| Flying sleigh (G18k) | a red and gold cartoon sleigh with curled runners and four velvet seats, a small snowman driver at the front |
| SnowBuddy aksesuarları (G18j, ayrı parçalar) | a red knitted scarf; a pair of blue mittens; a small black top hat; a little straw broom (each as a separate small accessory for the snowman pet) |

### Harita objeleri
| ID | İstem |
|---|---|
| Cauldron | a giant black iron witch cauldron with green bubbling potion |
| ShopStall | a small cute wizard shop building with pointed colorful roof, striped awning and big windows |
| MixComputer | a cute wizard science computer console with a screen, glowing buttons and a small antenna |
| Lantern | a cartoon street lantern with warm light |
| MushroomLamp | a glowing purple mushroom lamp |
| RuneStone | a round stone with glowing purple rune |
| LavaRock | a red rock with glowing lava cracks |
| Coral | a pink and orange coral cluster |
| ToyBlocks | a stack of big colorful toy blocks |
| SlimeVat | a glass vat full of green slime with a metal lid |
| Rock | a smooth gray boulder |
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
