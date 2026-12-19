-- MOW A MILLION :: ShopService
-- Mowers, upgrades, area unlocks, teleports, rebirth and paints.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Mowers = require(Root.Config.Mowers)
local Areas = require(Root.Config.Areas)
local Upgrades = require(Root.Config.Upgrades)
local Cosmetics = require(Root.Config.Cosmetics)
local Progression = require(Root.Config.Progression)
local Format = require(Root.Shared.Format)

local Shop = {}
local G

function Shop.Init(g)
	G = g
end

function Shop.PaintOwned(player: Player, paintId: string): boolean
	local data = G.Data.Get(player)
	local paint = Cosmetics.ById[paintId]
	if not data or not paint then return false end
	local u = paint.unlock
	if u.kind == "default" then return true end
	if data.paints[paintId] then return true end
	if u.kind == "rebirth" then return data.rebirths >= u.value end
	if u.kind == "quests" then return data.quests.claimedTotal >= u.value end
	if u.kind == "pass" then return G.Monetization.HasPass(player, u.value) end
	return false
end

function Shop.OwnedPaints(player: Player)
	local owned = {}
	for _, p in Cosmetics.List do
		owned[p.id] = Shop.PaintOwned(player, p.id)
	end
	return owned
end

function Shop.AreaSpawn(areaId: number): CFrame
	local a = Areas[areaId]
	local pos = a.center + Vector3.new(0, 4, a.size.Y / 2 + 7)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
end

function Shop.Teleport(player: Player, areaId: number)
	local char = player.Character
	if char and char.PrimaryPart then
		char:PivotTo(Shop.AreaSpawn(areaId))
	end
end

-- Physical shops: purchases only work near the building that sells them.
local SHOP_RANGE = 45
local function shopAnchor(which: string): BasePart?
	local plaza = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Plaza")
	local building = plaza and plaza:FindFirstChild(which)
	return building and building:FindFirstChild("Anchor") :: BasePart?
end

function Shop.Near(player: Player, which: string): boolean
	local anchor = shopAnchor(which)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not anchor then return true end -- no building in this place: don't block purchases
	return root ~= nil and (root.Position - anchor.Position).Magnitude <= SHOP_RANGE
end

local SHOP_SPOTS = {
	Market = { offset = Vector3.new(14, 2, 0) },
	Dealership = { offset = Vector3.new(-26, 2, 0) },
}

local handlers = {}

function handlers.GoTo(player, data, which)
	local spot = typeof(which) == "string" and SHOP_SPOTS[which]
	local anchor = spot and shopAnchor(which)
	local char = player.Character
	if not anchor or not char then return false, "Can't go there right now" end
	local pos = anchor.Position + spot.offset
	char:PivotTo(CFrame.lookAt(pos, Vector3.new(anchor.Position.X, pos.Y, anchor.Position.Z)))
	return true, ""
end

function handlers.BuyMower(player, data, id)
	if typeof(id) ~= "number" then return false, "Invalid" end
	local cfg = Mowers[id]
	if not cfg then return false, "Invalid" end
	if id <= data.highestMower then return false, "Already owned" end
	if id ~= data.highestMower + 1 then return false, "Buy the previous mower first" end
	if data.rebirths < cfg.rebirths then return false, "Requires " .. cfg.rebirths .. " rebirth(s)" end
	if not Shop.Near(player, "Dealership") then return false, "Visit the Mower Dealership to buy mowers" end
	if not G.Economy.Spend(player, cfg.price) then return false, "Not enough cash" end
	data.highestMower = id
	data.equippedMower = id
	G.Retention.Progress(player, "mowers", 1)
	G.Mower.Refresh(player)
	G.Remotes.Effect:FireClient(player, "LevelUp", cfg.name)
	G.Analytics.Economy(player, "Sink", cfg.price, "Mower", cfg.name)
	return true, "Unlocked " .. cfg.name .. "!"
end

function handlers.EquipMower(player, data, id)
	if typeof(id) ~= "number" or not Mowers[id] or id > data.highestMower then return false, "Not owned" end
	data.equippedMower = id
	G.Mower.Refresh(player)
	return true, "Equipped " .. Mowers[id].name
end

function handlers.BuyUpgrade(player, data, id)
	local u = typeof(id) == "string" and Upgrades.ById[id]
	if not u then return false, "Invalid" end
	local level = data.upgrades[id] or 0
	if level >= u.maxLevel then return false, "Maxed out!" end
	local cost = Upgrades.Cost(u, level)
	if not Shop.Near(player, "Market") then return false, "Visit the Farmer's Market to upgrade" end
	if not G.Economy.Spend(player, cost) then return false, "Not enough cash" end
	data.upgrades[id] = level + 1
	G.Retention.Progress(player, "upgrades", 1)
	G.Mower.ApplySpeed(player)
	G.Analytics.Economy(player, "Sink", cost, "Upgrade", u.name)
	return true, u.name .. " Lv " .. (level + 1)
end

function handlers.UnlockArea(player, data, id)
	if typeof(id) ~= "number" then return false, "Invalid" end
	local a = Areas[id]
	if not a then return false, "Invalid" end
	if id <= data.unlockedArea then return false, "Already unlocked" end
	if id ~= data.unlockedArea + 1 then return false, "Unlock the previous area first" end
	if data.rebirths < a.rebirths then return false, "Requires " .. a.rebirths .. " rebirth(s)" end
	if not G.Economy.Spend(player, a.price) then return false, "Not enough cash" end
	data.unlockedArea = id
	G.Remotes.Effect:FireClient(player, "AreaUnlocked", a.name)
	G.Analytics.Economy(player, "Sink", a.price, "Area", a.name)
	Shop.Teleport(player, id)
	return true, "Welcome to " .. a.name .. "!"
end

function handlers.Teleport(player, data, id)
	if typeof(id) ~= "number" or not Areas[id] or id > data.unlockedArea then return false, "Locked" end
	Shop.Teleport(player, id)
	return true, ""
end

function handlers.Rebirth(player, data)
	local cost = Progression.RebirthCost(data.rebirths)
	if data.cash < cost then return false, "Need " .. Format.Cash(cost) end
	data.rebirths += 1
	data.cash = Progression.Rebirth.startCashPer * data.rebirths
	data.highestMower = 1
	data.equippedMower = 1
	data.upgrades = { width = 0, engine = 0, value = 0, bag = 0 }
	data.bag = { count = 0, value = 0 }
	data.unlockedArea = 1
	G.Grass.ResetPlayer(player)
	G.Mower.Refresh(player)
	G.Economy.UpdateLeaderstats(player)
	Shop.Teleport(player, 1)
	G.Remotes.Effect:FireClient(player, "Rebirth", data.rebirths)
	G.Analytics.Progression(player, "Rebirth", data.rebirths)
	return true, "Rebirth " .. data.rebirths .. "! Permanent +" .. math.floor(data.rebirths * Progression.Rebirth.cashBonusPer * 100) .. "% cash"
end

function handlers.EquipPaint(player, data, id)
	if typeof(id) ~= "string" or not Shop.PaintOwned(player, id) then return false, "Locked" end
	data.paint = id
	G.Mower.Refresh(player)
	return true, "Paint equipped"
end

Shop.Handlers = handlers

function Shop.Start() end

return Shop
