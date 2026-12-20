--!strict
-- MOW A MILLION :: Badges
-- id = 0 means the badge doesn't exist on Roblox yet: it is skipped until you
-- create it (Creator Hub > Engagement > Badges, 5 free per day) and paste the ID.
-- kind / value:
--   "firstcut"            mow your first grass
--   "mower"   = tier      own that mower tier (Config.Mowers id)
--   "area"    = area id   unlock that area
--   "earned"  = cash      lifetime cash earned
--   "rebirth" = count     rebirths
--   "donated" = robux     total Robux donated through the Tip Jar
--   "nuke"                launch a Lawn Nuke

export type Badge = { key: string, id: number, name: string, kind: string, value: number }

local Badges: { Badge } = {
	-- created 2026-12-20 (the day's 5 free badges)
	{ key = "FirstCut", id = 2042840904438143, name = "First Cut", kind = "firstcut", value = 1 },
	{ key = "RidingMower", id = 2404512144023585, name = "Riding in Style", kind = "mower", value = 5 },
	{ key = "Millionaire", id = 2165746284664269, name = "Millionaire", kind = "earned", value = 1000000 },
	{ key = "Reborn", id = 3938224217806089, name = "Born Again", kind = "rebirth", value = 1 },
	{ key = "Supporter", id = 2557815081744828, name = "Supporter", kind = "donated", value = 1 },
	-- not created yet (id = 0): create them in Creator Hub, then paste the IDs
	{ key = "PocketMoney", id = 0, name = "Pocket Money", kind = "earned", value = 10000 },
	{ key = "GasPower", id = 0, name = "Gas Power", kind = "mower", value = 4 },
	{ key = "MowerOfTomorrow", id = 0, name = "Mower of Tomorrow", kind = "mower", value = 10 },
	{ key = "UltimateMower", id = 0, name = "Ultimate Mower", kind = "mower", value = 11 },
	{ key = "Neighborhood", id = 0, name = "Moving On Up", kind = "area", value = 2 },
	{ key = "Countryside", id = 0, name = "Country Roads", kind = "area", value = 3 },
	{ key = "Island", id = 0, name = "Island Life", kind = "area", value = 4 },
	{ key = "Future", id = 0, name = "Year 3000", kind = "area", value = 5 },
	{ key = "Tycoon", id = 0, name = "Lawn Tycoon", kind = "earned", value = 100000000 },
	{ key = "Billionaire", id = 0, name = "Billionaire", kind = "earned", value = 1000000000 },
	{ key = "BigSupporter", id = 0, name = "Big Supporter", kind = "donated", value = 500 },
	{ key = "NuclearOption", id = 0, name = "Nuclear Option", kind = "nuke", value = 1 },
}

return Badges
