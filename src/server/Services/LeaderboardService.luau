-- MOW A MILLION :: LeaderboardService
-- Server board (richest players in this server) and a global board of the
-- most money earned of all time (lifetime cash, so spending or rebirthing
-- never drops you), with avatar statues of the top 3.
-- Global scores live in OrderedDataStore "MowAMillion_Money", keyed by
-- tostring(UserId), so it can also be registered as Roblox's built-in
-- Global leaderboard in Creator Hub.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Format = require(Root.Shared.Format)

local STORE_NAME = "MowAMillion_Money"
local ROWS = 10
local SERVER_REFRESH = 3
local GLOBAL_REFRESH = 120

local LB = {}
local G
local store: OrderedDataStore? = nil
local names: { [number]: string } = {}

-- Roblox's default R15 "/e dance" animations (owned by Roblox), one per podium.
local DANCES = { "rbxassetid://507771019", "rbxassetid://507776043", "rbxassetid://507777268" }
local statues: { [number]: { userId: number, model: Model? } } = {}

function LB.Init(g)
	G = g
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(STORE_NAME)
	end)
	if ok then store = result end
end

local function boardRows(boardName: string)
	local lb = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Plaza") and workspace.World.Plaza:FindFirstChild("Leaderboards")
	local board = lb and lb:FindFirstChild(boardName)
	local list = board and board:FindFirstChild("Gui") and board.Gui:FindFirstChildWhichIsA("Frame") and board.Gui:FindFirstChildWhichIsA("Frame"):FindFirstChild("List")
	if not list then return nil end
	local rows = {}
	for i = 1, ROWS do
		local row = list:FindFirstChild("Row" .. i)
		if not row then
			row = Instance.new("TextLabel")
			row.Name = "Row" .. i
			row.LayoutOrder = i
			row.Size = UDim2.new(1, 0, 0, 28)
			row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(44, 50, 74) else Color3.fromRGB(38, 43, 64)
			row.Font = Enum.Font.FredokaOne
			row.TextSize = 20
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 70) elseif i == 2 then Color3.fromRGB(215, 220, 235) elseif i == 3 then Color3.fromRGB(230, 160, 100) else Color3.new(1, 1, 1)
			row.TextTruncate = Enum.TextTruncate.AtEnd
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = row
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 8)
			pad.Parent = row
			row.Parent = list
		end
		rows[i] = row
	end
	return rows
end

local function setRows(boardName: string, entries: { { name: string, value: string } }, emptyText: string?)
	local rows = boardRows(boardName)
	if not rows then return end
	for i, row in rows do
		local e = entries[i]
		if e then
			row.Text = string.format("%d. %s  —  %s", i, e.name, e.value)
			row.Visible = true
		elseif i == 1 and emptyText then
			row.Text = emptyText
			row.Visible = true
		else
			row.Visible = false
		end
	end
end

local function nameFor(userId: number): string
	if names[userId] then return names[userId] end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok and n then n else ("Player " .. userId)
	return names[userId]
end

--------------------------------------------------------------------- statues
local function standPart(i: number): BasePart?
	local lb = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Plaza") and workspace.World.Plaza:FindFirstChild("Leaderboards")
	return lb and lb:FindFirstChild("Stand" .. i) :: BasePart?
end

local function setStatue(rank: number, userId: number?, label: string?)
	local current = statues[rank]
	if current and current.userId == userId then
		if current.model and label then
			local tag = current.model:FindFirstChild("Head") and current.model.Head:FindFirstChild("Info")
			if tag then tag.Score.Text = label end
		end
		return
	end
	if current and current.model then current.model:Destroy() end
	statues[rank] = { userId = userId or 0, model = nil }
	local stand = standPart(rank)
	if not userId or not stand then return end
	-- Build from the player's full avatar outfit, always as an R15 rig.
	local ok, model = pcall(function()
		local desc = Players:GetHumanoidDescriptionFromUserIdAsync(userId)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[MowAMillion] Statue build failed:", model)
		return
	end
	if statues[rank].userId ~= userId then
		model:Destroy()
		return
	end
	model.Name = "Statue" .. rank
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		model:Destroy()
		return
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- Stream the statue as one piece so accessories never pop in/out separately.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Only the root is anchored so the body can still animate.
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
		end
	end
	root.Anchored = true
	local height = if hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight + root.Size.Y / 2 else 3
	model:PivotTo(stand.CFrame * CFrame.new(0, height, 0))
	local head = model:FindFirstChild("Head")
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "Info"
		bb.Size = UDim2.fromOffset(200, 54)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local n = Instance.new("TextLabel")
		n.Name = "PlayerName"
		n.Size = UDim2.new(1, 0, 0, 28)
		n.BackgroundTransparency = 1
		n.Font = Enum.Font.FredokaOne
		n.TextSize = 24
		n.TextColor3 = if rank == 1 then Color3.fromRGB(255, 215, 70) elseif rank == 2 then Color3.fromRGB(215, 220, 235) else Color3.fromRGB(230, 160, 100)
		n.TextStrokeTransparency = 0
		n.Text = "#" .. rank .. " " .. nameFor(userId)
		n.Parent = bb
		local s = Instance.new("TextLabel")
		s.Name = "Score"
		s.Position = UDim2.fromOffset(0, 28)
		s.Size = UDim2.new(1, 0, 0, 22)
		s.BackgroundTransparency = 1
		s.Font = Enum.Font.FredokaOne
		s.TextSize = 18
		s.TextColor3 = Color3.new(1, 1, 1)
		s.TextStrokeTransparency = 0.2
		s.Text = label or ""
		s.Parent = bb
		bb.Parent = head
	end
	model.Parent = stand.Parent
	statues[rank].model = model

	-- Loop a default dance (played on the server, so every client sees it).
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local anim = Instance.new("Animation")
	anim.AnimationId = DANCES[rank] or DANCES[1]
	local okAnim, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if okAnim and track then
		track.Looped = true
		track:Play()
	end
end

--------------------------------------------------------------------- refresh
local function refreshServer()
	local entries = {}
	for _, p in Players:GetPlayers() do
		local data = G.Data.Get(p)
		if data then
			table.insert(entries, { name = p.DisplayName, cash = data.cash })
		end
	end
	table.sort(entries, function(a, b) return a.cash > b.cash end)
	local rows = {}
	for i, e in entries do
		if i > ROWS then break end
		rows[i] = { name = e.name, value = Format.Cash(e.cash) }
	end
	setRows("ServerBoard", rows, "Mow some grass to get on the board!")
end

function LB.WriteScore(player: Player)
	local data = G.Data.Get(player)
	if not store or not data or data.lifetimeCash <= 0 then return end
	pcall(function()
		-- OrderedDataStore SetAsync takes no userIds argument.
		store:SetAsync(tostring(player.UserId), math.floor(data.lifetimeCash))
	end)
end

local function refreshGlobal()
	for _, p in Players:GetPlayers() do
		LB.WriteScore(p)
	end
	local top: { { userId: number, value: number } } = {}
	local live = false
	if store then
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, ROWS):GetCurrentPage()
		end)
		if ok and page then
			live = true
			for _, entry in page do
				local id = tonumber(entry.key)
				if id then table.insert(top, { userId = id, value = entry.value }) end
			end
		end
	end
	-- Fill gaps (new game, or data stores unavailable in Studio) with players in this
	-- server, so the board and statues are never empty.
	if #top < ROWS then
		local seen = {}
		for _, e in top do seen[e.userId] = true end
		for _, p in Players:GetPlayers() do
			local data = G.Data.Get(p)
			if data and data.lifetimeCash > 0 and not seen[p.UserId] then
				table.insert(top, { userId = p.UserId, value = data.lifetimeCash })
			end
		end
		table.sort(top, function(a, b) return a.value > b.value end)
	end
	local rows = {}
	for i, e in top do
		if i > ROWS then break end
		rows[i] = { name = nameFor(e.userId), value = Format.Cash(e.value) .. " earned" }
	end
	setRows("GlobalBoard", rows, if live then "Be the first on the board!" else "Loading...")
	for rank = 1, 3 do
		local e = top[rank]
		task.spawn(setStatue, rank, e and e.userId, e and (Format.Cash(e.value) .. " earned"))
	end
end

function LB.Start()
	task.spawn(function()
		while true do
			pcall(refreshServer)
			task.wait(SERVER_REFRESH)
		end
	end)
	task.spawn(function()
		task.wait(5)
		local n = 0
		while true do
			local ok, err = pcall(refreshGlobal)
			if not ok then warn("[MowAMillion] Global leaderboard:", err) end
			n += 1
			-- refresh quickly at first so a fresh server shows statues soon
			task.wait(if n < 4 then 20 else GLOBAL_REFRESH)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		LB.WriteScore(p)
	end)
end

return LB
