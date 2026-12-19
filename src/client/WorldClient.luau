-- MOW A MILLION :: per-player gates + ambient world animation
local RunService = game:GetService("RunService")

local State = require(script.Parent.State)
local Areas = require(State.Root.Config.Areas)
local Mowers = require(State.Root.Config.Mowers)
local Upgrades = require(State.Root.Config.Upgrades)
local Format = require(State.Root.Shared.Format)
local Panels = require(script.Parent.Panels)

local ProximityPromptService = game:GetService("ProximityPromptService")

local WorldClient = {}

local GREEN = Color3.fromRGB(120, 255, 130)
local GOLD = Color3.fromRGB(255, 215, 70)
local RED = Color3.fromRGB(255, 120, 110)
local GRAY = Color3.fromRGB(200, 205, 215)

local function plazaPart(...: string): Instance?
	local node: Instance? = workspace:FindFirstChild("World")
	for _, name in { "Plaza", ... } do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- Per-player labels and prompts on the dealership podiums and market crates.
local function updatePlaza(snap)
	if not snap then return end
	local displays = plazaPart("Dealership", "Displays")
	if displays then
		for _, holder in displays:GetChildren() do
			local id = holder:GetAttribute("MowerId")
			local cfg = id and Mowers[id]
			local anchor = holder:FindFirstChild("Anchor")
			local info = anchor and anchor:FindFirstChild("Info")
			local prompt = anchor and anchor:FindFirstChild("MowerPrompt") :: ProximityPrompt?
			if cfg and info and prompt then
				local status = info:FindFirstChild("Status") :: TextLabel
				if id == snap.equippedMower then
					status.Text, status.TextColor3 = "✅ EQUIPPED", GREEN
					prompt.Enabled = false
				elseif id <= snap.highestMower then
					status.Text, status.TextColor3 = "OWNED", GRAY
					prompt.ActionText, prompt.Enabled = "Equip", true
				elseif id == snap.highestMower + 1 then
					if snap.rebirths < cfg.rebirths then
						status.Text, status.TextColor3 = "🔒 Needs Rebirth " .. cfg.rebirths, RED
						prompt.Enabled = false
					else
						local afford = snap.cash >= cfg.price
						status.Text = Format.Cash(cfg.price) .. (if afford then "  ⭐ BUY NOW" else "")
						status.TextColor3 = if afford then GOLD else Color3.new(1, 1, 1)
						prompt.ActionText, prompt.Enabled = "Buy " .. Format.Cash(cfg.price), true
					end
				else
					status.Text, status.TextColor3 = "🔒 " .. Format.Cash(cfg.price), GRAY
					prompt.Enabled = false
				end
			end
		end
	end
	-- Sell pads shout louder when the bag is full.
	local stations = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("SellStations")
	if stations and snap.bag then
		local full = snap.bag.count >= snap.bag.capacity
		for _, st in stations:GetChildren() do
			local board = st:FindFirstChild("SignBoard")
			if board then
				for _, sg in board:GetChildren() do
					local label = sg:FindFirstChild("Label") :: TextLabel?
					if label then
						label.Text = if full then "💰 SELL HERE!" else "💰 SELL GRASS"
						label.BackgroundColor3 = if full then Color3.fromRGB(235, 70, 70) else Color3.fromRGB(60, 160, 80)
					end
				end
			end
			local rim = st:FindFirstChild("PadRim") :: BasePart?
			if rim then
				rim.Color = if full then Color3.fromRGB(255, 70, 70) else Color3.fromRGB(60, 170, 80)
			end
		end
	end

	local crates = plazaPart("Market", "Crates")
	if crates then
		for _, holder in crates:GetChildren() do
			local u = Upgrades.ById[holder:GetAttribute("UpgradeId") or ""]
			local crate = holder:FindFirstChild("Crate")
			local info = crate and crate:FindFirstChild("Info")
			local prompt = crate and crate:FindFirstChild("UpgradePrompt") :: ProximityPrompt?
			if u and info and prompt then
				local lvl = snap.upgrades[u.id] or 0
				;(info:FindFirstChild("Stats") :: TextLabel).Text = "Lv " .. lvl .. "/" .. u.maxLevel .. "  •  " .. u.description
				local status = info:FindFirstChild("Status") :: TextLabel
				if lvl >= u.maxLevel then
					status.Text, status.TextColor3 = "MAXED ✔", GREEN
					prompt.Enabled = false
				else
					local cost = Upgrades.Cost(u, lvl)
					local afford = snap.cash >= cost
					status.Text = Format.Cash(cost) .. (if afford then "  ⭐" else "")
					status.TextColor3 = if afford then GOLD else Color3.new(1, 1, 1)
					prompt.ActionText, prompt.Enabled = "Upgrade " .. Format.Cash(cost), true
				end
			end
		end
	end
end

local function updateGates(snap)
	local gates = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Gates")
	if not gates then return end
	for _, gate in gates:GetChildren() do
		local id = gate:GetAttribute("AreaId")
		local area = Areas[id]
		if area then
			local unlocked = id <= snap.unlockedArea
			local barrier = gate:FindFirstChild("Barrier")
			if barrier then
				barrier.CanCollide = not unlocked
				barrier.Transparency = unlocked and 1 or 0.2
			end
			local promptPart = gate:FindFirstChild("PromptPart")
			local prompt = promptPart and promptPart:FindFirstChild("UnlockPrompt")
			if prompt then
				prompt.Enabled = not unlocked and id == snap.unlockedArea + 1
				prompt.ObjectText = area.name
				prompt.ActionText = "Unlock for " .. Format.Cash(area.price)
			end
			local sign = gate:FindFirstChild("Sign")
			if sign then
				for _, sg in sign:GetChildren() do
					local label = sg:FindFirstChild("Label")
					if label then
						label.Text = if unlocked then area.name else ("🔒 " .. area.name .. "  " .. Format.Cash(area.price))
					end
				end
			end
		end
	end
end

function WorldClient.Start()
	State.Changed:Connect(updateGates)
	if State.Snapshot then updateGates(State.Snapshot) end
	State.Changed:Connect(updatePlaza)
	task.spawn(function()
		while true do
			updatePlaza(State.Snapshot)
			task.wait(2)
		end
	end)

	-- Talking to Farmer Fern opens the market panel.
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "FarmerPrompt" then
			Panels.Open("Market")
		end
	end)

	local gates = workspace:WaitForChild("World"):WaitForChild("Gates")
	for _, gate in gates:GetChildren() do
		local prompt = gate:FindFirstChild("UnlockPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function()
				State.Request("UnlockArea", gate:GetAttribute("AreaId"))
			end)
		end
	end

	-- Ambient animation: windmill blades + floating holo cubes.
	local decor = workspace.World:WaitForChild("Decor")
	local spinners = {}
	local windmill = decor:FindFirstChild("Windmill", true)
	local hub = windmill and windmill:FindFirstChild("BladeHub")
	if hub then
		for _, b in windmill:GetChildren() do
			if b.Name == "Blade" then
				table.insert(spinners, { part = b, pivot = hub.CFrame, offset = hub.CFrame:ToObjectSpace(b.CFrame), axis = "windmill" })
			end
		end
	end
	local cubes = {}
	for _, d in decor:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Spin") then
			table.insert(cubes, { part = d, base = d.CFrame, phase = math.random() * 6 })
		end
	end
	-- Dealership turntables: display mowers slowly spin on their podiums.
	local turntables: { { model: Model, base: CFrame, pivot: Vector3 } } = {}
	local function collectTurntables()
		local displays = plazaPart("Dealership", "Displays")
		if not displays then return end
		for _, holder in displays:GetChildren() do
			local m = holder:FindFirstChild("MowerDisplay")
			-- Only once the whole model has streamed in (PrimaryPart present), or the pivot is wrong.
			if m and m:IsA("Model") and m.PrimaryPart and not m:GetAttribute("Collected") and m:GetAttribute("Pivot") then
				m:SetAttribute("Collected", true)
				table.insert(turntables, { model = m, base = m:GetPivot(), pivot = m:GetAttribute("Pivot") })
			end
		end
	end
	task.spawn(function()
		for _ = 1, 30 do
			collectTurntables()
			task.wait(2)
		end
	end)

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local cam = workspace.CurrentCamera
		for i, tt in turntables do
			if tt.model.Parent and tt.model.PrimaryPart and cam and (cam.CFrame.Position - tt.pivot).Magnitude < 140 then
				local spin = CFrame.new(tt.pivot) * CFrame.Angles(0, t * 0.5 + i, 0) * CFrame.new(-tt.pivot)
				tt.model:PivotTo(spin * tt.base)
			end
		end
		for _, s in spinners do
			s.part.CFrame = s.pivot * CFrame.Angles(t * 0.8, 0, 0) * s.offset
		end
		for _, c in cubes do
			c.part.CFrame = c.base * CFrame.new(0, math.sin(t + c.phase) * 1.5, 0) * CFrame.Angles(t * 0.6, t * 0.9, 0)
		end
	end)
end

return WorldClient
