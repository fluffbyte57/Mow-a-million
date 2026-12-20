-- MOW A MILLION :: DataService
-- Loads/saves one key per player: "User_<UserId>" in data store "MowAMillion_v1".
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE_NAME = "MowAMillion_v1"
local AUTOSAVE_SECONDS = 90
local MAX_RECEIPTS = 60

local DataService = {}
DataService.Profiles = {} :: { [Player]: any }
DataService.Loaded = Instance.new("BindableEvent")

local store: DataStore? = nil
local storeAvailable = false
local G

local function defaultData()
	return {
		version = 1,
		cash = 0,
		lifetimeCash = 0,
		grass = 0,
		highestMower = 1,
		equippedMower = 1,
		upgrades = { width = 0, engine = 0, value = 0, bag = 0 },
		bag = { count = 0, value = 0 }, -- grass waiting to be sold
		badges = {}, -- badge keys already awarded
		donated = 0, -- Robux given through the Tip Jar
		nukes = 0, -- Lawn Nukes launched
		starterPack = false, -- bought the Starter Pack (permanent 5x money)
		unlockedArea = 1,
		rebirths = 0,
		paint = "stock",
		paints = { stock = true },
		daily = { lastClaimDay = 0, streak = 0 },
		quests = { day = 0, list = {}, claimedTotal = 0, areas = {} },
		repeatable = { progress = 0 },
		boosts = { cash = 0, luck = 0 },
		receipts = {},
		goldenTotal = 0,
		playtime = 0,
		firstJoin = os.time(),
	}
end
DataService.Default = defaultData

-- Fill in any fields added in later versions.
local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" and next(v) ~= nil and #v == 0 then
			reconcile(data[k], v)
		end
	end
	return data
end

local function key(player: Player)
	return "User_" .. player.UserId
end

function DataService.Init(g)
	G = g
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
		storeAvailable = true
	else
		warn("[MowAMillion] DataStore unavailable (" .. tostring(result) .. "). Progress will not save. In Studio enable Game Settings > Security > Studio Access to API Services.")
	end
end

function DataService.Get(player: Player)
	local p = DataService.Profiles[player]
	return p and p.data
end

function DataService.GetProfile(player: Player)
	return DataService.Profiles[player]
end

local function load(player: Player)
	local data = nil
	local canSave = storeAvailable
	if storeAvailable and store then
		local success, result
		for attempt = 1, 3 do
			success, result = pcall(function()
				return store:GetAsync(key(player))
			end)
			if success then break end
			task.wait(attempt)
		end
		if success then
			data = result
		else
			warn("[MowAMillion] Failed to load data for", player.Name, result)
			-- Don't overwrite their real save with a blank profile.
			canSave = false
		end
	end
	data = reconcile(type(data) == "table" and data or defaultData(), defaultData())
	return data, canSave
end

function DataService.Save(player: Player): boolean
	local profile = DataService.Profiles[player]
	if not profile then return false end
	if not storeAvailable or not store then
		-- No data store (Studio without API access): treat as saved so testing works.
		return RunService:IsStudio()
	end
	if not profile.canSave then
		-- Live servers: never overwrite a save we failed to load. Studio without API
		-- access: pretend it saved so test purchases and flows still work.
		return RunService:IsStudio()
	end
	local data = profile.data
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return data, { player.UserId }
		end)
	end)
	if not ok then
		warn("[MowAMillion] Save failed for", player.Name, err)
	end
	return ok
end

function DataService.HasReceipt(player: Player, purchaseId: string): boolean
	local data = DataService.Get(player)
	if not data then return false end
	return table.find(data.receipts, purchaseId) ~= nil
end

function DataService.AddReceipt(player: Player, purchaseId: string)
	local data = DataService.Get(player)
	table.insert(data.receipts, purchaseId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
end

local function onPlayerAdded(player: Player)
	local data, canSave = load(player)
	if not player.Parent then return end
	DataService.Profiles[player] = {
		data = data,
		canSave = canSave,
		sessionStart = os.clock(),
		playtimeClaimed = {},
	}
	DataService.Loaded:Fire(player)
end

local function onPlayerRemoving(player: Player)
	local profile = DataService.Profiles[player]
	if not profile then return end
	profile.data.playtime += os.clock() - profile.sessionStart
	profile.sessionStart = os.clock()
	DataService.Save(player)
	DataService.Profiles[player] = nil
end

function DataService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in DataService.Profiles do
				task.spawn(DataService.Save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in DataService.Profiles do
			pending += 1
			task.spawn(function()
				onPlayerRemoving(player)
				pending -= 1
			end)
		end
		local t = os.clock()
		while pending > 0 and os.clock() - t < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
