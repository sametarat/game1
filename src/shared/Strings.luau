--!strict
-- Every player-facing text, by key, in English (default) and Turkish. Pure, tested with Lune.
-- Texts are whole sentences with {name} parameters (never glued together from pieces), so
-- Roblox automatic translation can still handle other languages.
-- The ingredient set is the same for every language and region.

local Strings = {}

Strings.DEFAULT = "en"

local en: { [string]: string } = {
	-- Ingredients
	["ingredient.Kitten"] = "Kitten",
	["ingredient.Plushie"] = "Plushie",
	["ingredient.BubbleTea"] = "Bubble Tea",
	["ingredient.Slime"] = "Slime",
	["ingredient.Squishy"] = "Squishy",
	["ingredient.Glitter"] = "Glitter",
	["ingredient.Shark"] = "Shark",
	["ingredient.Rainbow"] = "Rainbow",
	["ingredient.DinoEgg"] = "Dino Egg",
	["ingredient.Rocket"] = "Rocket",
	-- Results
	["result.GalaxySlime"] = "Galaxy Slime",
	["result.PlushDino"] = "Plush Dino",
	["result.JetShark"] = "Jet Shark",
	["result.BobaSquishy"] = "Boba Squishy",
	["result.RainbowKitty"] = "Rainbow Kitty",
	["result.GooKitty"] = "Goo Kitty",
	["result.PlushKitty"] = "Plush Kitty",
	["result.SharkCat"] = "Shark Cat",
	["result.AstroKitty"] = "Astro Kitty",
	["result.DinoKitty"] = "Dino Kitty",
	["result.BobaCat"] = "Boba Cat",
	["result.RocketRex"] = "Rocket Rex",
	["result.RainbowRaptor"] = "Rainbow Raptor",
	["result.Megalodon"] = "Megalodon",
	["result.CrystalDragon"] = "Crystal Dragon",
	["result.DinoSquishy"] = "Dino Squishy",
	["result.SlimeShark"] = "Slime Shark",
	["result.PlushShark"] = "Plush Shark",
	["result.RainbowShark"] = "Rainbow Shark",
	["result.RainbowSlime"] = "Rainbow Slime",
	["result.SquishBall"] = "Squish Ball",
	["result.SlimeBoba"] = "Slime Boba",
	["result.Unicorn"] = "Unicorn",
	["result.SparkleBear"] = "Sparkle Bear",
	["result.Firework"] = "Firework",
	["result.GlitterBoba"] = "Glitter Boba",
	["result.RainbowJet"] = "Rainbow Jet",
	["result.RainbowBoba"] = "Rainbow Boba",
	["result.MochiBun"] = "Mochi Bun",
	["result.Teddynaut"] = "Teddynaut",
	["result.Gloop"] = "Gloop",
	-- Zones, rarities, kinds
	["zone.Volcano"] = "Volcano",
	["zone.Ocean"] = "Ocean & Rainbow",
	["zone.ToyMarket"] = "Toy Market",
	["zone.SlimeLab"] = "Slime Lab",
	["rarity.Common"] = "Common",
	["rarity.Rare"] = "Rare",
	["rarity.Epic"] = "Epic",
	["kind.Pet"] = "Pet",
	["kind.Gear"] = "Gear",
	-- HUD
	["hud.items"] = "🎒 Items",
	["hud.book"] = "📖 Book {percent}%",
	["hud.loading"] = "Loading...",
	["status.collect"] = "Collect ingredients around the map!",
	["status.pick"] = "Tap two ingredients, then mix at the computer.",
	["status.pair"] = "{a} + {b} = ???",
	["status.brewing"] = "Brewing... {seconds}s",
	["status.almostDone"] = "Almost done...",
	["mix.button"] = "🧪 MIX!",
	["mix.needTwo"] = "Grab 2 ingredients first",
	["mix.tapTwo"] = "Tap 2 ingredients below",
	["shop.title"] = "🛒 Ingredient Market",
	["shop.buy"] = "Buy  {price} 🪙",
	["items.title"] = "🎒 Your Items",
	["items.empty"] = "Nothing yet. Mix two ingredients at the cauldron!",
	["items.count"] = "{name}  x{count}",
	["items.meta"] = "{rarity} · {kind}",
	["items.equip"] = "Equip",
	["items.unequip"] = "Unequip",
	["items.sell"] = "Sell +{value} 🪙",
	["items.confirmSell"] = "Tap to confirm",
	["book.title"] = "📖 Discovery Book  {found}/{total} ({percent}%)",
	["book.hidden"] = "???",
	["book.pair"] = "{a} + {b}",
	["book.hiddenPair"] = "? + ?",
	["result.title"] = "{name}!",
	["result.gloopTitle"] = "Splat! Gloop!",
	["result.newDiscovery"] = "⭐ NEW DISCOVERY!  +{reward} 🪙",
	["result.beginnersLuck"] = "🍀 Beginner's luck! New discovery!  +{reward} 🪙",
	["result.notRecipe"] = "Not a recipe... try another pair!",
	["result.added"] = "Added to your items",
	["announce.discovery"] = "⭐ {player} discovered {result} for the first time!",
	-- Notices (codes sent by the server)
	["notice.TooFar"] = "Get closer first!",
	["notice.InventoryFull"] = "Your bag is full! Mix something first.",
	["notice.NotEnoughCoins"] = "Not enough coins.",
	["notice.AlreadyBrewing"] = "Your potion is still brewing!",
	["notice.InvalidSlot"] = "Pick two different ingredients.",
	["notice.InvalidIngredient"] = "That is not an ingredient.",
	["notice.InvalidResult"] = "You can't do that with this item.",
	["notice.NotOwned"] = "You don't have that item.",
	["notice.SlowDown"] = "Slow down a little!",
	["notice.selectTwo"] = "Tap two ingredients in your bag first.",
	["notice.walkToComputer"] = "Walk to the mix computer to mix!",
	-- Guide
	["guide.step1"] = "1/3  Grab 2 ingredients",
	["guide.step2"] = "2/3  Go to the mix computer",
	["guide.step3"] = "3/3  Mix!",
	-- World
	["prompt.pickUp"] = "Pick up",
	["prompt.open"] = "Open",
	["prompt.shop"] = "Shop",
	["world.cauldron"] = "🧪 CAULDRON",
	["world.shop"] = "🧪 Ingredient Market",
	["world.shopkeeper"] = "Shopkeeper",
	["settings.title"] = "⚙️ Settings",
	["settings.Music"] = "🎵 Music",
	["settings.SFX"] = "💥 Effects",
	["settings.UI"] = "👆 Buttons",
	["settings.Ambience"] = "🌊 Ambience",
	["world.computer"] = "Mix Computer",
	["prompt.mix"] = "Mix",
	["prompt.buy"] = "Buy",
	["billboard.waiting"] = "Be the first to discover something!",
	["billboard.discovered"] = "{icon} discovered {result}!",
	["billboard.hunt"] = "??? discovered... {player} is searching!",
	["billboard.recentTitle"] = "Latest discoveries",
	["billboard.recentLine"] = "⭐ {player}: {result}",
	["billboard.recentHunt"] = "🥚 {player}: ???",
	["billboard.topTitle"] = "Top discoverers",
	["billboard.topLine"] = "{rank}. {player} – {count}",
	-- Server kick messages (localized with Player.LocaleId)
	["kick.loadFailed"] = "Could not load your data. Please rejoin in a moment.",
	["kick.otherServer"] = "Your data was opened on another server. Please rejoin.",
}

local tr: { [string]: string } = {
	["ingredient.Kitten"] = "Kedicik",
	["ingredient.Plushie"] = "Peluş",
	["ingredient.BubbleTea"] = "Bubble Tea",
	["ingredient.Slime"] = "Slime",
	["ingredient.Squishy"] = "Squishy",
	["ingredient.Glitter"] = "Simli",
	["ingredient.Shark"] = "Köpekbalığı",
	["ingredient.Rainbow"] = "Gökkuşağı",
	["ingredient.DinoEgg"] = "Dino Yumurtası",
	["ingredient.Rocket"] = "Roket",
	["result.GalaxySlime"] = "Galaksi Slime",
	["result.PlushDino"] = "Peluş Dino",
	["result.JetShark"] = "Jet Köpekbalığı",
	["result.BobaSquishy"] = "Boba Squishy",
	["result.RainbowKitty"] = "Gökkuşağı Kedicik",
	["result.GooKitty"] = "Yapışkan Kedicik",
	["result.PlushKitty"] = "Peluş Kedicik",
	["result.SharkCat"] = "Köpekbalığı Kedi",
	["result.AstroKitty"] = "Astronot Kedicik",
	["result.DinoKitty"] = "Dino Kedicik",
	["result.BobaCat"] = "Boba Kedi",
	["result.RocketRex"] = "Roket Rex",
	["result.RainbowRaptor"] = "Gökkuşağı Raptor",
	["result.Megalodon"] = "Megalodon",
	["result.CrystalDragon"] = "Kristal Ejderha",
	["result.DinoSquishy"] = "Dino Squishy",
	["result.SlimeShark"] = "Slime Köpekbalığı",
	["result.PlushShark"] = "Peluş Köpekbalığı",
	["result.RainbowShark"] = "Gökkuşağı Köpekbalığı",
	["result.RainbowSlime"] = "Gökkuşağı Slime",
	["result.SquishBall"] = "Sıkma Topu",
	["result.SlimeBoba"] = "Slime Boba",
	["result.Unicorn"] = "Unicorn",
	["result.SparkleBear"] = "Pırıltılı Ayı",
	["result.Firework"] = "Havai Fişek",
	["result.GlitterBoba"] = "Simli Boba",
	["result.RainbowJet"] = "Gökkuşağı Jet",
	["result.RainbowBoba"] = "Gökkuşağı Boba",
	["result.MochiBun"] = "Mochi Çörek",
	["result.Teddynaut"] = "Ayıcık Astronot",
	["result.Gloop"] = "Gloop",
	["zone.Volcano"] = "Volkan",
	["zone.Ocean"] = "Okyanus ve Gökkuşağı",
	["zone.ToyMarket"] = "Oyuncak Pazarı",
	["zone.SlimeLab"] = "Slime Laboratuvarı",
	["rarity.Common"] = "Sıradan",
	["rarity.Rare"] = "Nadir",
	["rarity.Epic"] = "Destansı",
	["kind.Pet"] = "Evcil hayvan",
	["kind.Gear"] = "Eşya",
	["hud.items"] = "🎒 Eşyalar",
	["hud.book"] = "📖 Kitap %{percent}",
	["hud.loading"] = "Yükleniyor...",
	["status.collect"] = "Haritadaki malzemeleri topla!",
	["status.pick"] = "İki malzemeye dokun, sonra bilgisayarda karıştır.",
	["status.pair"] = "{a} + {b} = ???",
	["status.brewing"] = "Pişiyor... {seconds} sn",
	["status.almostDone"] = "Neredeyse hazır...",
	["mix.button"] = "🧪 KARIŞTIR!",
	["mix.needTwo"] = "Önce 2 malzeme topla",
	["mix.tapTwo"] = "Aşağıdan 2 malzemeye dokun",
	["shop.title"] = "🛒 Malzeme Marketi",
	["shop.buy"] = "Al  {price} 🪙",
	["items.title"] = "🎒 Eşyaların",
	["items.empty"] = "Henüz bir şey yok. Kazanda iki malzeme karıştır!",
	["items.count"] = "{name}  x{count}",
	["items.meta"] = "{rarity} · {kind}",
	["items.equip"] = "Giy",
	["items.unequip"] = "Çıkar",
	["items.sell"] = "Sat +{value} 🪙",
	["items.confirmSell"] = "Onaylamak için dokun",
	["book.title"] = "📖 Keşif Kitabı  {found}/{total} (%{percent})",
	["book.hidden"] = "???",
	["book.pair"] = "{a} + {b}",
	["book.hiddenPair"] = "? + ?",
	["result.title"] = "{name}!",
	["result.gloopTitle"] = "Şlap! Gloop!",
	["result.newDiscovery"] = "⭐ YENİ KEŞİF!  +{reward} 🪙",
	["result.beginnersLuck"] = "🍀 Acemi şansı! Yeni keşif!  +{reward} 🪙",
	["result.notRecipe"] = "Bu bir tarif değil... başka bir çift dene!",
	["result.added"] = "Eşyalarına eklendi",
	["announce.discovery"] = "⭐ {player} ilk kez {result} keşfetti!",
	["notice.TooFar"] = "Önce biraz yaklaş!",
	["notice.InventoryFull"] = "Çantan dolu! Önce bir şey karıştır.",
	["notice.NotEnoughCoins"] = "Yeterli altının yok.",
	["notice.AlreadyBrewing"] = "İksirin hâlâ pişiyor!",
	["notice.InvalidSlot"] = "İki farklı malzeme seç.",
	["notice.InvalidIngredient"] = "Bu bir malzeme değil.",
	["notice.InvalidResult"] = "Bu eşyayla bunu yapamazsın.",
	["notice.NotOwned"] = "Bu eşya sende yok.",
	["notice.SlowDown"] = "Biraz yavaşla!",
	["notice.selectTwo"] = "Önce çantandan iki malzemeye dokun.",
	["notice.walkToComputer"] = "Karıştırmak için mix bilgisayarına git!",
	["guide.step1"] = "1/3  2 malzeme topla",
	["guide.step2"] = "2/3  Mix bilgisayarına git",
	["guide.step3"] = "3/3  Karıştır!",
	["prompt.pickUp"] = "Al",
	["prompt.open"] = "Aç",
	["prompt.shop"] = "Market",
	["world.cauldron"] = "🧪 KAZAN",
	["world.shop"] = "🧪 Malzeme Marketi",
	["world.shopkeeper"] = "Satıcı",
	["settings.title"] = "⚙️ Ayarlar",
	["settings.Music"] = "🎵 Müzik",
	["settings.SFX"] = "💥 Efektler",
	["settings.UI"] = "👆 Butonlar",
	["settings.Ambience"] = "🌊 Ortam",
	["world.computer"] = "Mix Bilgisayarı",
	["prompt.mix"] = "Karıştır",
	["prompt.buy"] = "Satın al",
	["billboard.waiting"] = "İlk keşfi sen yap!",
	["billboard.discovered"] = "{icon} {result} keşfetti!",
	["billboard.hunt"] = "??? keşfedildi... {player} arıyor!",
	["billboard.recentTitle"] = "Son keşifler",
	["billboard.recentLine"] = "⭐ {player}: {result}",
	["billboard.recentHunt"] = "🥚 {player}: ???",
	["billboard.topTitle"] = "En çok keşfedenler",
	["billboard.topLine"] = "{rank}. {player} – {count}",
	["kick.loadFailed"] = "Verilerin yüklenemedi. Lütfen birazdan tekrar gir.",
	["kick.otherServer"] = "Verilerin başka bir sunucuda açıldı. Lütfen tekrar gir.",
}

Strings.Tables = { en = en, tr = tr } :: { [string]: { [string]: string } }

-- "tr-tr", "tr_TR" or "TR" -> "tr"; anything unsupported -> "en".
function Strings.resolveLocale(localeId: unknown): string
	if type(localeId) ~= "string" then
		return Strings.DEFAULT
	end
	local language = string.lower(string.match(localeId, "^(%a+)") or "")
	return if Strings.Tables[language] then language else Strings.DEFAULT
end

-- Text for `key` in `locale`, falling back to English, then to the key itself.
-- {name} placeholders are filled from params; unknown placeholders are left as they are.
function Strings.get(locale: string, key: string, params: { [string]: any }?): string
	local table_ = Strings.Tables[locale] or Strings.Tables[Strings.DEFAULT]
	local text = table_[key] or Strings.Tables[Strings.DEFAULT][key] or key
	if params then
		text = string.gsub(text, "{(%w+)}", function(name: string): string
			local value = params[name]
			return if value ~= nil then tostring(value) else "{" .. name .. "}"
		end)
	end
	return text
end

-- Keys of the default table, for tests.
function Strings.keys(): { string }
	local list = {}
	for key in Strings.Tables[Strings.DEFAULT] do
		table.insert(list, key)
	end
	table.sort(list)
	return list
end

return Strings
