-- MOW A MILLION :: server entry point
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Services = script.Parent:WaitForChild("Services")

-- Remotes ---------------------------------------------------------------
local remoteFolder = Root:FindFirstChild("Remotes") or Instance.new("Folder")
remoteFolder.Name = "Remotes"
local function remote(class: string, name: string)
	local r = remoteFolder:FindFirstChild(name) or Instance.new(class)
	r.Name = name
	r.Parent = remoteFolder
	return r
end
local Remotes = {
	Sync = remote("RemoteEvent", "Sync"), -- server -> client: full state snapshot
	Cut = remote("RemoteEvent", "Cut"), -- client -> server: cut cells
	CutResult = remote("RemoteEvent", "CutResult"), -- server -> client: payout
	Effect = remote("RemoteEvent", "Effect"), -- server -> client: celebrations
	Request = remote("RemoteFunction", "Request"), -- client -> server: actions
}
remoteFolder.Parent = Root

-- Services --------------------------------------------------------------
local G = {
	Remotes = Remotes,
	Data = require(Services.DataService),
	Economy = require(Services.EconomyService),
	Grass = require(Services.GrassService),
	Mower = require(Services.MowerService),
	Shop = require(Services.ShopService),
	Retention = require(Services.RetentionService),
	Monetization = require(Services.MonetizationService),
	Analytics = require(Services.AnalyticsService),
	Plaza = require(Services.PlazaService),
	Leaderboard = require(Services.LeaderboardService),
	Sell = require(Services.SellService),
	Nuke = require(Services.NukeService),
	Achievements = require(Services.AchievementService),
}
local order = { "Analytics", "Data", "Monetization", "Economy", "Retention", "Mower", "Grass", "Shop", "Plaza", "Leaderboard", "Sell", "Nuke", "Achievements" }
for _, name in order do
	G[name].Init(G)
end

-- Request dispatcher ------------------------------------------------------
local handlers = {}
for k, fn in G.Shop.Handlers do handlers[k] = fn end
for k, fn in G.Retention.Handlers do handlers[k] = fn end

local requestBudget: { [Player]: { tokens: number, last: number } } = {}

Remotes.Request.OnServerInvoke = function(player: Player, action: any, a: any, b: any)
	if typeof(action) ~= "string" then return false, "Invalid" end
	local budget = requestBudget[player]
	if not budget then
		budget = { tokens = 20, last = os.clock() }
		requestBudget[player] = budget
	end
	local now = os.clock()
	budget.tokens = math.min(20, budget.tokens + (now - budget.last) * 8)
	budget.last = now
	if budget.tokens < 1 then return false, "Slow down!" end
	budget.tokens -= 1

	local data = G.Data.Get(player)
	if not data then return false, "Loading..." end

	if action == "TestGrant" then
		local ok, msg = G.Monetization.TestGrant(player, a, b)
		G.Economy.MarkDirty(player)
		return ok, msg
	elseif action == "DebugCash" and game:GetService("RunService"):IsStudio() and typeof(a) == "number" then
		-- Studio-only testing helper; never works in a live server.
		G.Economy.AddCash(player, a)
		return true, "[Studio] +" .. a
	elseif action == "DebugProduct" and game:GetService("RunService"):IsStudio() then
		-- Studio-only testing helper; never works in a live server.
		local ok, msg = G.Monetization.DebugGrant(player, a)
		G.Economy.MarkDirty(player)
		return ok, msg
	elseif action == "Hello" then
		G.Economy.MarkDirty(player)
		return true, ""
	end

	local handler = handlers[action]
	if not handler then return false, "Unknown action" end
	local ok, success, msg = pcall(handler, player, data, a, b)
	G.Economy.MarkDirty(player)
	if not ok then
		warn("[MowAMillion] Request error", action, success)
		return false, "Something went wrong"
	end
	return success, msg
end

-- Player lifecycle ------------------------------------------------------
local function onLoaded(player: Player)
	G.Monetization.LoadPasses(player)
	G.Retention.OnLoaded(player)
	G.Economy.SetupLeaderstats(player)
	player.CharacterAdded:Connect(function(char)
		G.Mower.OnCharacter(player, char)
	end)
	if player.Character then
		task.spawn(G.Mower.OnCharacter, player, player.Character)
	end
	G.Economy.MarkDirty(player)
end
G.Data.Loaded.Event:Connect(onLoaded)

Players.PlayerRemoving:Connect(function(p)
	requestBudget[p] = nil
end)

for _, name in order do
	G[name].Start()
end

print("[MowAMillion] Server ready")
