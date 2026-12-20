-- MOW A MILLION :: RetentionService
-- Daily login streak, daily quests, repeatable objective, session playtime rewards,
-- server-wide Lawn Party milestones and limited-time events.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Retention = require(Root.Config.Retention)
local Format = require(Root.Shared.Format)

local R = {}
local G

local serverGrass = 0
local nextParty = Retention.ServerMilestone.grassPerParty
local partyEnd = 0
-- Frenzy: a timed server-wide cash multiplier started by a Lawn Nuke.
local frenzyEnd, frenzyMult, frenzyLabel = 0, 1, ""

local function today(): number
	return os.time() // 86400
end

function R.Init(g)
	G = g
end

------------------------------------------------------------------ events
local eventCache = { t = 0, cash = 1, luck = 1, list = {} }

local function utc(t)
	-- os.time interprets a table as local time; correct by the server's UTC offset.
	local localTime = os.time({ year = t.year, month = t.month, day = t.day, hour = t.hour or 0, min = 0, sec = 0 })
	local now = os.time()
	local offset = os.time(os.date("*t", now) :: any) - os.time(os.date("!*t", now) :: any)
	return localTime + offset
end

local function refreshEvents()
	if os.clock() - eventCache.t < 10 and eventCache.t > 0 then return end
	eventCache.t = os.clock()
	local now = os.time()
	local wday = (os.date("!*t", now) :: any).wday
	local cash, luck, list = 1, 1, {}
	for _, e in Retention.Events do
		local active = false
		local ends = 0
		if e.weekdays then
			active = table.find(e.weekdays, wday) ~= nil
			ends = (now // 86400 + 1) * 86400
		elseif e.startUtc and e.endUtc then
			local s, f = utc(e.startUtc), utc(e.endUtc)
			active = now >= s and now < f
			ends = f
		end
		if active then
			cash *= e.cashMult or 1
			luck *= e.luckMult or 1
			table.insert(list, { name = e.name, icon = e.icon, cashMult = e.cashMult, luckMult = e.luckMult, ends = ends })
		end
	end
	eventCache.cash, eventCache.luck, eventCache.list = cash, luck, list
end

function R.EventMults(): (number, number)
	refreshEvents()
	return eventCache.cash, eventCache.luck
end

function R.PartyMult(): number
	local now = os.time()
	local m = if now < partyEnd then Retention.ServerMilestone.partyMult else 1
	if now < frenzyEnd then m *= frenzyMult end
	return m
end

-- Start (or extend) a frenzy for everyone in this server.
function R.StartFrenzy(mult: number, seconds: number, label: string)
	local now = os.time()
	frenzyEnd = math.max(frenzyEnd, now) + seconds
	frenzyMult = mult
	frenzyLabel = label
	for _, p in Players:GetPlayers() do
		G.Economy.MarkDirty(p)
	end
end

function R.AddServerGrass(amount: number)
	serverGrass += amount
	if serverGrass >= nextParty then
		nextParty = serverGrass + Retention.ServerMilestone.grassPerParty
		partyEnd = os.time() + Retention.ServerMilestone.partySeconds
		G.Remotes.Effect:FireAllClients("Party", Retention.ServerMilestone.partySeconds)
		for _, p in Players:GetPlayers() do
			G.Economy.MarkDirty(p)
		end
	end
end

------------------------------------------------------------------ quests
local function niceRound(n: number): number
	if n < 10 then return math.max(1, math.floor(n)) end
	local mag = 10 ^ math.floor(math.log10(n) - 1)
	return math.floor(n / mag + 0.5) * mag
end

local function tierScale(data): number
	return 1 + 0.5 * (data.highestMower - 1)
end

local function ensureQuests(player: Player)
	local data = G.Data.Get(player)
	if not data then return end
	local q = data.quests
	local d = today()
	if q.day == d and #q.list > 0 then return end
	q.day = d
	q.areas = {}
	q.list = {}
	local rng = Random.new(d * 7919 + player.UserId % 100000)
	local pool = table.clone(Retention.QuestPool)
	for _ = 1, math.min(Retention.QuestsPerDay, #pool) do
		local def = table.remove(pool, rng:NextInteger(1, #pool))
		local target
		if def.fixed then
			target = def.base
		elseif def.stat == "cash" then
			target = niceRound(math.max(500, G.Economy.RatePerMinute(player) * def.base))
		else
			target = niceRound(def.base * tierScale(data))
		end
		table.insert(q.list, { id = def.id, stat = def.stat, target = target, progress = 0, claimed = false, rewardMinutes = def.rewardMinutes })
	end
end

local function repeatableTarget(data): number
	return niceRound(Retention.Repeatable.base * tierScale(data))
end

function R.Progress(player: Player, stat: string, amount: number)
	local data = G.Data.Get(player)
	if not data then return end
	for _, quest in data.quests.list do
		if quest.stat == stat and not quest.claimed then
			quest.progress = math.min(quest.target, quest.progress + amount)
		end
	end
	if stat == Retention.Repeatable.stat then
		data.repeatable.progress = math.min(repeatableTarget(data), data.repeatable.progress + amount)
	end
end

function R.VisitArea(player: Player, areaId: number)
	local data = G.Data.Get(player)
	if not data then return end
	if not table.find(data.quests.areas, areaId) then
		table.insert(data.quests.areas, areaId)
		R.Progress(player, "areas", 1)
	end
end

------------------------------------------------------------------ daily
local function dailyState(data)
	local d = today()
	local canClaim = data.daily.lastClaimDay < d
	local streak = data.daily.streak
	local nextStreak = if data.daily.lastClaimDay == d - 1 then streak + 1 elseif canClaim then 1 else streak
	local dayIndex = ((math.max(nextStreak, 1) - 1) % #Retention.Daily) + 1
	return canClaim, nextStreak, dayIndex, (d + 1) * 86400 - os.time()
end

------------------------------------------------------------------ snapshot
function R.Snapshot(player: Player)
	local data = G.Data.Get(player)
	local profile = G.Data.GetProfile(player)
	if not data or not profile then return nil end
	ensureQuests(player)
	refreshEvents()

	local canClaim, nextStreak, dayIndex, untilNext = dailyState(data)

	local quests = {}
	for i, quest in data.quests.list do
		local def
		for _, d in Retention.QuestPool do
			if d.id == quest.id then def = d end
		end
		local targetText = if quest.stat == "cash" then Format.Cash(quest.target) else Format.Number(quest.target)
		table.insert(quests, {
			index = i,
			text = string.format(def and def.text or "%s", targetText),
			progress = quest.progress,
			target = quest.target,
			claimed = quest.claimed,
			reward = Format.Cash(math.max(100, G.Economy.RatePerMinute(player) * quest.rewardMinutes)),
		})
	end

	local sessionSeconds = os.clock() - (profile.joinClock or profile.sessionStart)
	local playtime = {}
	for i, tier in Retention.Playtime do
		table.insert(playtime, {
			index = i,
			minutes = tier.minutes,
			label = tier.label,
			claimed = profile.playtimeClaimed[i] == true,
			ready = sessionSeconds >= tier.minutes * 60,
		})
	end

	local rTarget = repeatableTarget(data)
	return {
		daily = { canClaim = canClaim, streak = data.daily.streak, nextStreak = nextStreak, dayIndex = dayIndex, untilNext = untilNext },
		quests = quests,
		questsClaimedTotal = data.quests.claimedTotal,
		repeatable = {
			text = string.format(Retention.Repeatable.text, Format.Number(rTarget)),
			progress = data.repeatable.progress,
			target = rTarget,
			reward = Format.Cash(math.max(100, G.Economy.RatePerMinute(player) * Retention.Repeatable.rewardMinutes)),
		},
		playtime = playtime,
		sessionSeconds = sessionSeconds,
		server = {
			progress = Retention.ServerMilestone.grassPerParty - (nextParty - serverGrass),
			goal = Retention.ServerMilestone.grassPerParty,
			partyEnd = partyEnd,
			partyMult = Retention.ServerMilestone.partyMult,
			frenzyEnd = frenzyEnd,
			frenzyMult = frenzyMult,
			frenzyLabel = frenzyLabel,
		},
		events = eventCache.list,
	}
end

------------------------------------------------------------------ handlers
local handlers = {}

function handlers.ClaimDaily(player, data)
	local canClaim, nextStreak, dayIndex = dailyState(data)
	if not canClaim then return false, "Come back tomorrow!" end
	data.daily.lastClaimDay = today()
	data.daily.streak = nextStreak
	local label = G.Economy.GiveReward(player, Retention.Daily[dayIndex].reward)
	G.Remotes.Effect:FireClient(player, "Reward", "Day " .. dayIndex .. ": " .. label)
	return true, label
end

function handlers.ClaimQuest(player, data, index)
	ensureQuests(player)
	local quest = typeof(index) == "number" and data.quests.list[index]
	if not quest then return false, "Invalid" end
	if quest.claimed then return false, "Already claimed" end
	if quest.progress < quest.target then return false, "Not finished yet" end
	quest.claimed = true
	data.quests.claimedTotal += 1
	local label = G.Economy.GiveReward(player, { kind = "cash", minutes = quest.rewardMinutes, min = 100 })
	G.Remotes.Effect:FireClient(player, "Reward", "Quest complete: " .. label)
	return true, label
end

function handlers.ClaimRepeatable(player, data)
	if data.repeatable.progress < repeatableTarget(data) then return false, "Not finished yet" end
	data.repeatable.progress = 0
	local label = G.Economy.GiveReward(player, { kind = "cash", minutes = Retention.Repeatable.rewardMinutes, min = 100 })
	G.Remotes.Effect:FireClient(player, "Reward", label)
	return true, label
end

function handlers.ClaimPlaytime(player, data, index)
	local profile = G.Data.GetProfile(player)
	local tier = typeof(index) == "number" and Retention.Playtime[index]
	if not tier or not profile then return false, "Invalid" end
	if profile.playtimeClaimed[index] then return false, "Already claimed" end
	if os.clock() - (profile.joinClock or profile.sessionStart) < tier.minutes * 60 then return false, "Keep playing!" end
	profile.playtimeClaimed[index] = true
	local label = G.Economy.GiveReward(player, tier.reward)
	G.Remotes.Effect:FireClient(player, "Reward", label)
	return true, label
end

R.Handlers = handlers

function R.OnLoaded(player: Player)
	local profile = G.Data.GetProfile(player)
	if profile then
		profile.joinClock = os.clock()
	end
	ensureQuests(player)
end

function R.Start()
	-- Refresh playtime readiness once a minute (cheap; snapshots are throttled).
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in Players:GetPlayers() do
				G.Economy.MarkDirty(p)
			end
		end
	end)
end

return R
