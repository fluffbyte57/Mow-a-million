-- MOW A MILLION :: NukeService
-- The LAWN NUKE developer product: broadcast to every server with
-- MessagingService. Each server shows the explosion, announces the buyer
-- and starts a timed cash frenzy for everyone. Nobody loses anything.
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Monetization = require(Root.Config.Monetization)

local NUKE = Monetization.Nuke

local Nuke = {}
local G
local seen: { [string]: boolean } = {}
local subscribed = false

function Nuke.Init(g)
	G = g
end

local function detonate(payload)
	if typeof(payload) ~= "table" or typeof(payload.nonce) ~= "string" then return end
	if seen[payload.nonce] then return end -- a message can arrive twice
	seen[payload.nonce] = true
	local name = typeof(payload.name) == "string" and payload.name:sub(1, 40) or "Someone"
	G.Retention.StartFrenzy(NUKE.cashMult, NUKE.seconds, "☢️ NUKE FRENZY")
	G.Remotes.Effect:FireAllClients("Nuke", name, NUKE.cashMult, NUKE.seconds)
end

-- Called once per purchase (from ProcessReceipt).
function Nuke.Launch(player: Player)
	local payload = { nonce = HttpService:GenerateGUID(false), name = player.DisplayName, userId = player.UserId }
	local ok = false
	if subscribed then
		ok = pcall(function()
			MessagingService:PublishAsync(NUKE.topic, payload)
		end)
	end
	-- Always detonate here right away; the broadcast reaches the other servers
	-- (and is ignored here thanks to the nonce).
	detonate(payload)
	if not ok then
		warn("[MowAMillion] Nuke broadcast failed; only this server was nuked")
	end
end

function Nuke.Start()
	task.spawn(function()
		local ok, err = pcall(function()
			MessagingService:SubscribeAsync(NUKE.topic, function(message)
				detonate(message.Data)
			end)
		end)
		subscribed = ok
		if not ok then
			warn("[MowAMillion] Nuke: could not subscribe to MessagingService:", err)
		end
	end)
end

return Nuke
