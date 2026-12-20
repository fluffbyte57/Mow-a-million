--!strict
-- MOW A MILLION :: Rebirth, golden clippings, sounds and misc tuning

local M = {}

M.Rebirth = {
	baseCost = 50000000, -- cash needed for the first rebirth (~1-1.5h into a first run)
	costGrowth = 4, -- each rebirth costs this much more
	cashBonusPer = 0.5, -- +50% cash per rebirth (additive)
	startCashPer = 250, -- start each run with a little cash per rebirth
}

function M.RebirthCost(rebirths: number): number
	return math.floor(M.Rebirth.baseCost * M.Rebirth.costGrowth ^ rebirths)
end

-- Grass bag: mowing fills the bag (1 per grass tile cut); walk onto a sell pad to cash it in.
-- capacity(level) = base * growth ^ level, where level is the "bag" upgrade.
M.Bag = {
	base = 100,
	growth = 1.3,
}

function M.BagCapacity(level: number): number
	return math.floor(M.Bag.base * M.Bag.growth ^ (level or 0))
end

M.Golden = {
	chance = 0.02, -- chance a cut cell is a golden clipping
	mult = 10, -- golden clipping value multiplier
}

M.MaxSpeed = 44
M.StartingCash = 0

-- Free Creator Store audio (Roblox / Pro Sound Effects and community uploads).
-- Replace with your own uploads any time. Empty string = silent.
M.Sounds = {
	Engine = "rbxassetid://4946047659",
	Coin = "rbxassetid://1169806635",
	LevelUp = "rbxassetid://112485797063762",
	Click = "rbxassetid://15675059323",
	Explosion = "rbxassetid://9126102254", -- Pro Sound Effects "Big Explosion Blast"
}

return M
