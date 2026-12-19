--!strict
-- MOW A MILLION :: Retention config (daily login, quests, playtime, milestones, events)
--
-- Reward table formats:
--   { kind = "cash", minutes = N, min = M } -> cash = N minutes of the player's current earning rate (at least M)
--   { kind = "boost", boost = "cash" | "luck", minutes = N }
--   { kind = "paint", paint = "<paint id>" }

local M = {}

-- 7-day login streak. Missing a day resets the streak to day 1. Day 7 repeats after the first cycle.
M.Daily = {
	{ day = 1, label = "Cash", reward = { kind = "cash", minutes = 3, min = 100 } },
	{ day = 2, label = "Cash", reward = { kind = "cash", minutes = 5, min = 250 } },
	{ day = 3, label = "2x Cash 10m", reward = { kind = "boost", boost = "cash", minutes = 10 } },
	{ day = 4, label = "Cash", reward = { kind = "cash", minutes = 8, min = 500 } },
	{ day = 5, label = "Luck 15m", reward = { kind = "boost", boost = "luck", minutes = 15 } },
	{ day = 6, label = "Big Cash", reward = { kind = "cash", minutes = 15, min = 1000 } },
	{ day = 7, label = "Gold Paint + Cash", reward = { kind = "paint", paint = "gold", bonusMinutes = 20 } },
}

-- Daily quests: 3 picked per day from this pool.
-- stat: grass | cash | upgrades | golden | areas | mowers
-- target = base * scale, where scale grows with the player's best mower tier (grass/golden)
-- or equals the player's earning rate per minute (cash).
M.QuestsPerDay = 3
M.QuestPool = {
	{ id = "grass_s", text = "Mow %s grass", stat = "grass", base = 400, rewardMinutes = 4 },
	{ id = "grass_l", text = "Mow %s grass", stat = "grass", base = 1500, rewardMinutes = 10 },
	{ id = "cash", text = "Earn %s", stat = "cash", base = 6, rewardMinutes = 5 }, -- base = minutes of earnings
	{ id = "upgrades", text = "Buy %s upgrades", stat = "upgrades", base = 3, rewardMinutes = 4, fixed = true },
	{ id = "golden", text = "Find %s golden clippings", stat = "golden", base = 10, rewardMinutes = 6, fixed = true },
	{ id = "areas", text = "Mow in %s different areas", stat = "areas", base = 2, rewardMinutes = 4, fixed = true },
}

-- Repeatable objective: always available, resets on claim.
M.Repeatable = { text = "Mow %s grass", stat = "grass", base = 800, rewardMinutes = 3 }

-- Session playtime rewards (minutes played this session).
M.Playtime = {
	{ minutes = 2, label = "Cash", reward = { kind = "cash", minutes = 2, min = 50 } },
	{ minutes = 5, label = "Cash", reward = { kind = "cash", minutes = 3, min = 150 } },
	{ minutes = 10, label = "2x Cash 5m", reward = { kind = "boost", boost = "cash", minutes = 5 } },
	{ minutes = 20, label = "Cash", reward = { kind = "cash", minutes = 8, min = 600 } },
	{ minutes = 30, label = "Luck 10m", reward = { kind = "boost", boost = "luck", minutes = 10 } },
	{ minutes = 45, label = "Big Cash", reward = { kind = "cash", minutes = 15, min = 2000 } },
	{ minutes = 60, label = "2x Cash 15m", reward = { kind = "boost", boost = "cash", minutes = 15 } },
}

-- Server-wide milestone: every `grassPerParty` grass cut by everyone in the server
-- starts a Lawn Party (cash multiplier for everyone).
M.ServerMilestone = {
	grassPerParty = 20000,
	partyMult = 2,
	partySeconds = 180,
}

-- Limited-time events. Times are UTC. Weekly events repeat on the given weekdays
-- (os.date("!*t").wday: 1 = Sunday ... 7 = Saturday).
M.Events = {
	{ id = "weekend", name = "Weekend Golden Hour", icon = "🌟", cashMult = 1.5, luckMult = 1.5, weekdays = { 1, 7 } },
	-- One-off example (edit dates to schedule):
	{ id = "winter", name = "Frosty Lawn Fest", icon = "❄️", cashMult = 1.25, luckMult = 1.25,
		startUtc = { year = 2026, month = 12, day = 18, hour = 0 }, endUtc = { year = 2027, month = 1, day = 4, hour = 0 } },
}

return M
