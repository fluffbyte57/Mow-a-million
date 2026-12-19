--!strict
-- MOW A MILLION :: Upgrade tracks (permanent until rebirth)
-- cost(level) = baseCost * growth ^ level

export type Upgrade = {
	id: string,
	name: string,
	icon: string,
	description: string,
	baseCost: number,
	growth: number,
	maxLevel: number,
	perLevel: number,
}

local Upgrades: { Upgrade } = {
	{ id = "width", name = "Wider Blades", icon = "📏", description = "+0.3 cutting radius", baseCost = 25, growth = 1.55, maxLevel = 20, perLevel = 0.3 },
	{ id = "engine", name = "Turbo Engine", icon = "⚡", description = "+0.5 mowing speed", baseCost = 40, growth = 1.65, maxLevel = 16, perLevel = 0.5 },
	{ id = "value", name = "Golden Clippings", icon = "💰", description = "+5% cash per grass", baseCost = 75, growth = 1.5, maxLevel = 40, perLevel = 0.05 },
	-- Bag capacity itself is defined in Config.Progression.Bag
	{ id = "bag", name = "Bigger Grass Bag", icon = "🎒", description = "+30% bag capacity", baseCost = 50, growth = 1.9, maxLevel = 15, perLevel = 0.3 },
}

local byId: { [string]: Upgrade } = {}
for _, u in Upgrades do
	byId[u.id] = u
end

local M = {
	List = Upgrades,
	ById = byId,
}

function M.Cost(u: Upgrade, level: number): number
	return math.floor(u.baseCost * u.growth ^ level)
end

return M
