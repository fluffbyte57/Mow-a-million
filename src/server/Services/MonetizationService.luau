-- MOW A MILLION :: MonetizationService
-- Game pass ownership + the single ProcessReceipt handler for developer products.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Monetization = require(Root.Config.Monetization)

local M = {}
local G
local owned: { [Player]: { [string]: boolean } } = {}

function M.Init(g)
	G = g
end

function M.HasPass(player: Player, key: string): boolean
	local t = owned[player]
	return t ~= nil and t[key] == true
end

local function refreshPlayer(player: Player)
	G.Mower.Refresh(player)
	G.Economy.MarkDirty(player)
end

function M.LoadPasses(player: Player)
	local t = owned[player] or {}
	owned[player] = t
	for key, pass in Monetization.Passes do
		if pass.id ~= 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok and has then
				t[key] = true
			end
		end
	end
end

-- Applies a developer product's effect. Returns true if granted.
local function grantProduct(player: Player, key: string): boolean
	local product = Monetization.Products[key]
	local data = G.Data.Get(player)
	if not product or not data then return false end
	if product.kind == "boost" then
		G.Economy.GiveReward(player, { kind = "boost", boost = product.boost, minutes = product.minutes })
	elseif product.kind == "cash" then
		G.Economy.GiveReward(player, { kind = "cash", minutes = product.minutesOfEarnings, min = product.minCash })
	elseif product.kind == "paint" then
		data.paints[product.paint] = true
	elseif product.kind == "starter" then
		-- The 5x and luck are one-time; a repeat purchase (shouldn't happen, the
		-- offer hides once owned) still gets the cash so nobody pays for nothing.
		local first = not data.starterPack
		data.starterPack = true
		G.Economy.AddCash(player, product.cash)
		if first then
			G.Economy.GiveReward(player, { kind = "boost", boost = "luck", minutes = product.luckMinutes })
		end
	elseif product.kind == "fixedcash" then
		G.Economy.AddCash(player, product.amount)
	elseif product.kind == "donation" then
		data.donated = (data.donated or 0) + product.robux
		G.Remotes.Effect:FireClient(player, "Thanks", product.robux)
	elseif product.kind == "nuke" then
		data.nukes = (data.nukes or 0) + 1
		G.Nuke.Launch(player)
	else
		return false
	end
	G.Achievements.Check(player)
	G.Remotes.Effect:FireClient(player, "Purchase", product.name)
	refreshPlayer(player)
	return true
end

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = G.Data.Get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receiptInfo.PurchaseId)

	-- Already granted earlier (e.g. retry after a failed save): just make sure it's saved.
	if G.Data.HasReceipt(player, purchaseId) then
		if G.Data.Save(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local key = Monetization.FindProductById(receiptInfo.ProductId)
	if not key then
		warn("[MowAMillion] Unknown product id", receiptInfo.ProductId, "- add it to Config.Monetization")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, granted = pcall(grantProduct, player, key)
	if not ok or not granted then
		warn("[MowAMillion] Grant failed", key, granted)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	G.Data.AddReceipt(player, purchaseId)
	G.Analytics.Purchase(player, key, receiptInfo.CurrencySpent)

	if G.Data.Save(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Studio-only: run any product's effect without a purchase (for testing).
function M.DebugGrant(player: Player, key: any): (boolean, string)
	if not RunService:IsStudio() or typeof(key) ~= "string" or not Monetization.Products[key] then
		return false, "Not available"
	end
	return grantProduct(player, key), "[Studio] " .. key
end

-- Studio-only: test an unconfigured (id = 0) pass/product without buying it.
function M.TestGrant(player: Player, kind: any, key: any): (boolean, string)
	if not (RunService:IsStudio() and Monetization.STUDIO_TEST_GRANTS) then
		return false, "Not available"
	end
	if kind == "pass" and typeof(key) == "string" and Monetization.Passes[key] and Monetization.Passes[key].id == 0 then
		owned[player] = owned[player] or {}
		owned[player][key] = true
		refreshPlayer(player)
		return true, "[Studio test] " .. Monetization.Passes[key].name .. " granted for this session"
	elseif kind == "product" and typeof(key) == "string" and Monetization.Products[key] and Monetization.Products[key].id == 0 then
		grantProduct(player, key)
		return true, "[Studio test] " .. Monetization.Products[key].name
	end
	return false, "Not available"
end

function M.Start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then return end
		local key = Monetization.FindPassById(passId)
		if key then
			owned[player] = owned[player] or {}
			owned[player][key] = true
			G.Remotes.Effect:FireClient(player, "Purchase", Monetization.Passes[key].name)
			refreshPlayer(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(p)
		owned[p] = nil
	end)
end

return M
