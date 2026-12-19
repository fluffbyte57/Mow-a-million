--!strict
-- MOW A MILLION :: Mower paints (cosmetic only)
-- unlock.kind: "default" | "rebirth" (value = rebirths) | "daily" (value = streak day reached)
--              | "quests" (value = total quests claimed) | "pass" (value = pass key in Monetization)
--              | "product" (value = product key in Monetization)
-- color = nil keeps the mower's own colors.

export type Paint = {
	id: string,
	name: string,
	color: Color3?,
	accent: Color3?,
	material: Enum.Material?,
	unlock: { kind: string, value: any },
}

local Paints: { Paint } = {
	{ id = "stock", name = "Factory Stock", unlock = { kind = "default", value = 0 } },
	{ id = "mint", name = "Mint Fresh", color = Color3.fromRGB(150, 240, 200), accent = Color3.fromRGB(255, 255, 255), unlock = { kind = "quests", value = 10 } },
	{ id = "gold", name = "Sunday Gold", color = Color3.fromRGB(255, 200, 40), accent = Color3.fromRGB(255, 240, 160), material = Enum.Material.Metal, unlock = { kind = "daily", value = 7 } },
	{ id = "ruby", name = "Ruby Reborn", color = Color3.fromRGB(200, 20, 60), accent = Color3.fromRGB(255, 120, 150), material = Enum.Material.Glass, unlock = { kind = "rebirth", value = 1 } },
	{ id = "midnight", name = "Midnight", color = Color3.fromRGB(25, 25, 50), accent = Color3.fromRGB(120, 140, 255), unlock = { kind = "rebirth", value = 3 } },
	{ id = "aurora", name = "Aurora", color = Color3.fromRGB(80, 255, 200), accent = Color3.fromRGB(200, 120, 255), material = Enum.Material.Neon, unlock = { kind = "rebirth", value = 10 } },
	{ id = "vip", name = "VIP Diamond", color = Color3.fromRGB(180, 240, 255), accent = Color3.fromRGB(255, 215, 0), material = Enum.Material.Glass, unlock = { kind = "pass", value = "VIP" } },
	{ id = "lava", name = "Lava Rush", color = Color3.fromRGB(255, 80, 20), accent = Color3.fromRGB(255, 220, 60), material = Enum.Material.Neon, unlock = { kind = "pass", value = "SkinPack" } },
	{ id = "galaxy", name = "Galaxy", color = Color3.fromRGB(60, 30, 140), accent = Color3.fromRGB(255, 120, 255), material = Enum.Material.Neon, unlock = { kind = "pass", value = "SkinPack" } },
	{ id = "candy", name = "Candy Pop", color = Color3.fromRGB(255, 150, 210), accent = Color3.fromRGB(130, 230, 255), unlock = { kind = "product", value = "CosmeticBundle" } },
}

local byId: { [string]: Paint } = {}
for _, p in Paints do
	byId[p.id] = p
end

return { List = Paints, ById = byId }
