-- MOW A MILLION :: AchievementService
-- Awards the Roblox badges in Config.Badges when their condition is met.
-- Badges with id = 0 (not created yet) are skipped.
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Badges = require(Root.Config.Badges)

local A = {}
local G
local lastTry: { [Player]: { [string]: number } } = {}

function A.Init(g)
	G = g
end

local function met(data, b): boolean
	if b.kind == "firstcut" then return data.grass >= b.value end
	if b.kind == "mower" then return data.highestMower >= b.value end
	if b.kind == "area" then return data.unlockedArea >= b.value end
	if b.kind == "earned" then return data.lifetimeCash >= b.value end
	if b.kind == "rebirth" then return data.rebirths >= b.value end
	if b.kind == "donated" then return (data.donated or 0) >= b.value end
	if b.kind == "nuke" then return (data.nukes or 0) >= b.value end
	return false
end

function A.Check(player: Player)
	local data = G.Data.Get(player)
	if not data then return end
	data.badges = data.badges or {}
	local tries = lastTry[player] or {}
	lastTry[player] = tries
	for _, b in Badges do
		if b.id ~= 0 and not data.badges[b.key] and met(data, b) and os.clock() - (tries[b.key] or 0) > 60 then
			tries[b.key] = os.clock()
			task.spawn(function()
				local ok, err = pcall(function()
					return BadgeService:AwardBadge(player.UserId, b.id)
				end)
				if ok then
					data.badges[b.key] = true
					G.Remotes.Effect:FireClient(player, "Badge", b.name)
				else
					warn("[MowAMillion] Badge award failed", b.key, err)
				end
			end)
		end
	end
end

function A.Start()
	task.spawn(function()
		while true do
			task.wait(3)
			for _, p in Players:GetPlayers() do
				A.Check(p)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastTry[p] = nil
	end)
end

return A
