-- MOW A MILLION :: EconomyService
-- Derived stats, cash, rewards and state sync to the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Mowers = require(Root.Config.Mowers)
local Areas = require(Root.Config.Areas)
local Upgrades = require(Root.Config.Upgrades)
local Monetization = require(Root.Config.Monetization)
local Progression = require(Root.Config.Progression)
local Format = require(Root.Shared.Format)

local Perks = Monetization.Perks

local Economy = {}
local G
local dirty: { [Player]: boolean } = {}

function Economy.Init(g)
	G = g
end

local function boostActive(data, name: string): boolean
	return (data.boosts[name] or 0) > os.time()
end
Economy.BoostActive = boostActive

-- Permanent cash multiplier (no temporary boosts/events) - used to scale rewards.
function Economy.PermanentCashMult(player: Player, data): number
	local mower = Mowers[data.equippedMower] or Mowers[1]
	local m = mower.mult
	m *= 1 + data.upgrades.value * Upgrades.ById.value.perLevel
	m *= 1 + data.rebirths * Progression.Rebirth.cashBonusPer
	if data.starterPack then m *= Perks.StarterPackCashMult end
	if G.Monetization.HasPass(player, "VIP") then m *= Perks.VipCashMult end
	if G.Monetization.HasPass(player, "DoubleCash") then m *= Perks.DoubleCashMult end
	if player.MembershipType == Enum.MembershipType.Premium then m *= Perks.PremiumCashMult end
	return m
end

function Economy.ComputeStats(player: Player)
	local data = G.Data.Get(player)
	if not data then return nil end
	local mower = Mowers[data.equippedMower] or Mowers[1]
	local doubleCut = G.Monetization.HasPass(player, "DoubleCutting")

	local radius = mower.radius + data.upgrades.width * Upgrades.ById.width.perLevel
	if doubleCut then radius *= Perks.DoubleCuttingWidth end

	local speed = math.min(Progression.MaxSpeed, mower.speed + data.upgrades.engine * Upgrades.ById.engine.perLevel)

	local eventCash, eventLuck = G.Retention.EventMults()
	local cashMult = Economy.PermanentCashMult(player, data)
	if boostActive(data, "cash") then cashMult *= Perks.BoostCashMult end
	cashMult *= eventCash * G.Retention.PartyMult()

	local luck = Progression.Golden.chance * eventLuck
	if boostActive(data, "luck") then luck *= Perks.BoostLuckMult end

	return {
		radius = radius,
		speed = speed,
		cashMult = cashMult,
		grassPerCell = doubleCut and Perks.DoubleCuttingGrass or 1,
		luck = math.min(luck, 0.5),
	}
end

-- Rough cash-per-minute in the best unlocked area with permanent multipliers.
function Economy.RatePerMinute(player: Player): number
	local data = G.Data.Get(player)
	if not data then return 0 end
	local stats = Economy.ComputeStats(player)
	local area = Areas[math.clamp(data.unlockedArea, 1, #Areas)]
	local cellsPerSecond = (2 * stats.radius * stats.speed) / (area.cellSize * area.cellSize) * 0.45
	return cellsPerSecond * 60 * area.value * Economy.PermanentCashMult(player, data)
end

function Economy.AddCash(player: Player, amount: number)
	local data = G.Data.Get(player)
	if not data or amount <= 0 then return end
	data.cash += amount
	data.lifetimeCash += amount
	G.Retention.Progress(player, "cash", amount)
	Economy.UpdateLeaderstats(player)
	Economy.MarkDirty(player)
end

function Economy.Spend(player: Player, amount: number): boolean
	local data = G.Data.Get(player)
	if not data or data.cash < amount then return false end
	data.cash -= amount
	Economy.UpdateLeaderstats(player)
	Economy.MarkDirty(player)
	return true
end

-- Grants a reward table (see Config.Retention). Returns a short label.
function Economy.GiveReward(player: Player, reward): string
	local data = G.Data.Get(player)
	if not data then return "" end
	local label = ""
	if reward.kind == "cash" then
		local amount = math.max(reward.min or 0, math.floor(Economy.RatePerMinute(player) * reward.minutes))
		Economy.AddCash(player, amount)
		label = Format.Cash(amount)
	elseif reward.kind == "boost" then
		local now = os.time()
		data.boosts[reward.boost] = math.max(data.boosts[reward.boost] or 0, now) + reward.minutes * 60
		label = (reward.boost == "cash" and "2x Cash" or "Golden Luck") .. " for " .. reward.minutes .. " min"
	elseif reward.kind == "paint" then
		data.paints[reward.paint] = true
		label = "New paint unlocked!"
		if reward.bonusMinutes then
			local amount = math.max(1000, math.floor(Economy.RatePerMinute(player) * reward.bonusMinutes))
			Economy.AddCash(player, amount)
			label ..= " + " .. Format.Cash(amount)
		end
	end
	G.Mower.Refresh(player)
	Economy.MarkDirty(player)
	return label
end

function Economy.UpdateLeaderstats(player: Player)
	local data = G.Data.Get(player)
	local ls = player:FindFirstChild("leaderstats")
	if not data or not ls then return end
	ls.Cash.Value = Format.Cash(data.cash)
	ls.Grass.Value = Format.Number(data.grass)
	ls.Rebirths.Value = data.rebirths
end

function Economy.SetupLeaderstats(player: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local grass = Instance.new("StringValue")
	grass.Name = "Grass"
	grass.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Rebirths"
	reb.Parent = ls
	ls.Parent = player
	Economy.UpdateLeaderstats(player)
end

function Economy.MarkDirty(player: Player)
	dirty[player] = true
end

function Economy.BuildSnapshot(player: Player)
	local data = G.Data.Get(player)
	local profile = G.Data.GetProfile(player)
	if not data or not profile then return nil end
	local passes = {}
	for k in Monetization.Passes do
		passes[k] = G.Monetization.HasPass(player, k)
	end
	return {
		cash = data.cash,
		lifetimeCash = data.lifetimeCash,
		grass = data.grass,
		highestMower = data.highestMower,
		equippedMower = data.equippedMower,
		upgrades = data.upgrades,
		unlockedArea = data.unlockedArea,
		rebirths = data.rebirths,
		paint = data.paint,
		paints = G.Shop.OwnedPaints(player),
		boosts = data.boosts,
		goldenTotal = data.goldenTotal,
		bag = { count = data.bag.count, value = data.bag.value, capacity = Progression.BagCapacity(data.upgrades.bag or 0) },
		stats = Economy.ComputeStats(player),
		ratePerMinute = Economy.RatePerMinute(player),
		passes = passes,
		premium = player.MembershipType == Enum.MembershipType.Premium,
		starterPack = data.starterPack == true,
		serverTime = os.time(),
		retention = G.Retention.Snapshot(player),
	}
end

function Economy.Start()
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player in dirty do
				dirty[player] = nil
				if player.Parent then
					local snap = Economy.BuildSnapshot(player)
					if snap then
						G.Remotes.Sync:FireClient(player, snap)
					end
				end
			end
		end
	end)
	-- Periodic refresh so timers/boost expiry/speed stay correct.
	task.spawn(function()
		while true do
			task.wait(5)
			for _, p in Players:GetPlayers() do
				if G.Data.Get(p) then
					G.Mower.ApplySpeed(p)
					Economy.MarkDirty(p)
				end
			end
		end
	end)
end

return Economy
