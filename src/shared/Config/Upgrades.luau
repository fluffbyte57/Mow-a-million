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
	{ id = "width", name = "Wider Blades", icon = "📏", description = "+0.4 cutting radius", baseCost = 25, growth = 1.55, maxLevel = 25, perLevel = 0.4 },
	{ id = "engine", name = "Turbo Engine", icon = "⚡", description = "+0.6 mowing speed", baseCost = 40, growth = 1.65, maxLevel = 20, perLevel = 0.6 },
	{ id = "value", name = "Golden Clippings", icon = "💰", description = "+10% cash per grass", baseCost = 60, growth = 1.5, maxLevel = 50, perLevel = 0.10 },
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
