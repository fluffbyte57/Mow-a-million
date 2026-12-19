-- MOW A MILLION :: PlazaService
-- Physical shops at spawn: the Mower Dealership (display mowers you buy/equip
-- with prompts), the Farmer's Market (upgrade crates) and Farmer Fern.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Mowers = require(Root.Config.Mowers)
local Upgrades = require(Root.Config.Upgrades)
local MowerModel = require(Root.Shared.MowerModel)
local Format = require(Root.Shared.Format)

local Plaza = {}
local G

local STYLE_COLORS = {
	push = Color3.fromRGB(120, 200, 110),
	riding = Color3.fromRGB(80, 160, 255),
	future = Color3.fromRGB(190, 110, 255),
}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- studsWide: when given, the label is sized in studs (shrinks with distance so
-- neighbouring labels never overlap); otherwise it is a fixed pixel size.
local function billboard(adornee: BasePart, offsetY: number, lines: { { name: string, size: number, color: Color3 } }, studsWide: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Info"
	local total = 0
	for _, l in lines do total += l.size + 6 end
	if studsWide then
		bb.Size = UDim2.fromScale(studsWide, studsWide * total / 220)
	else
		bb.Size = UDim2.fromOffset(220, total + 10)
	end
	bb.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	bb.MaxDistance = 32
	bb.LightInfluence = 0
	bb.Adornee = adornee
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bb
	for i, l in lines do
		local t = Instance.new("TextLabel")
		t.Name = l.name
		t.LayoutOrder = i
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		if studsWide then
			t.Size = UDim2.fromScale(1, (l.size + 6) / total)
			t.TextScaled = true
		else
			t.Size = UDim2.new(1, 0, 0, l.size + 6)
			t.TextSize = l.size
		end
		t.TextColor3 = l.color
		t.TextStrokeTransparency = 0.2
		t.Text = ""
		t.Parent = bb
	end
	bb.Parent = adornee
	return bb
end

local function prompt(parent: Instance, name: string, object: string, action: string, dist: number?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ObjectText = object
	pp.ActionText = action
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = dist or 9
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end

local function report(player: Player, ok: boolean, msg: string?)
	if msg and msg ~= "" then
		G.Remotes.Effect:FireClient(player, "Toast", msg, ok)
	end
	G.Economy.MarkDirty(player)
end

--------------------------------------------------------------------- dealership
local function buildDealership(dealer: Model)
	local displays = Instance.new("Folder")
	displays.Name = "Displays"
	for i, cfg in Mowers do
		local spot = dealer:FindFirstChild("Spot" .. i) :: BasePart?
		if not spot then
			warn("[MowAMillion] No dealership spot for mower", i, "- add more Spot parts")
			continue
		end
		local holder = Instance.new("Model")
		holder.Name = "Display" .. i
		holder:SetAttribute("MowerId", i)
		local color = STYLE_COLORS[cfg.style] or Color3.new(1, 1, 1)
		local podiumCf = CFrame.new(spot.Position + Vector3.new(0, -0.1, 0))
		local podium = part(holder, "Podium", Vector3.new(1, 8, 8), podiumCf * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 250, 252), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part(holder, "Ring", Vector3.new(1.05, 8.3, 8.3), podiumCf * CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, Enum.PartType.Cylinder)

		local scale = math.min(cfg.scale, 1.25)
		local top = spot.Position.Y + 0.4
		local facing = spot.CFrame - spot.Position
		local center = CFrame.new(spot.Position.X, top, spot.Position.Z) * facing
		local operator = center * CFrame.new(0, 0, MowerModel.ForwardOffset(i, scale))
		local m = MowerModel.Build(i, "stock", operator, 0, scale)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		m.Name = "MowerDisplay"
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		holder.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m:SetAttribute("Pivot", center.Position)
		m.Parent = holder

		local anchorPart = part(holder, "Anchor", Vector3.new(1, 1, 1), CFrame.new(spot.Position + Vector3.new(0, 2, 0)), Color3.new(1, 1, 1))
		anchorPart.Transparency = 1
		anchorPart.CanCollide = false
		anchorPart.CanQuery = false
		local bb = billboard(anchorPart, 4 + 1.5 * scale, {
			{ name = "Title", size = 22, color = Color3.new(1, 1, 1) },
			{ name = "Stats", size = 15, color = Color3.fromRGB(220, 235, 255) },
			{ name = "Status", size = 20, color = Color3.fromRGB(140, 255, 140) },
		})
		-- Fixed pixel size (never giant up close); only show for nearby podiums.
		bb.MaxDistance = 24
		bb.Title.Text = cfg.name
		bb.Stats.Text = string.format("📏 %.1f  ⚡ %d  💰 x%s", cfg.radius, cfg.speed, if cfg.mult < 10 then (string.format("%.1f", cfg.mult):gsub("%.0$", "")) else Format.Number(cfg.mult))
		bb.Status.Text = Format.Cash(cfg.price)

		local pp = prompt(anchorPart, "MowerPrompt", cfg.name, "Buy " .. Format.Cash(cfg.price), 10)
		pp.Triggered:Connect(function(player)
			local data = G.Data.Get(player)
			if not data then return end
			local handler = if i <= data.highestMower then G.Shop.Handlers.EquipMower else G.Shop.Handlers.BuyMower
			local ok, success, msg = pcall(handler, player, data, i)
			report(player, ok and success, if ok then msg else "Something went wrong")
		end)
		holder.Parent = displays
	end
	displays.Parent = dealer
end

--------------------------------------------------------------------- market
local function buildMarket(market: Model)
	local crates = Instance.new("Folder")
	crates.Name = "Crates"
	for i, u in Upgrades.List do
		local spot = market:FindFirstChild("CrateSpot" .. i) :: BasePart?
		if not spot then continue end
		local holder = Instance.new("Model")
		holder.Name = "Crate_" .. u.id
		holder:SetAttribute("UpgradeId", u.id)
		local base = CFrame.new(spot.Position + Vector3.new(0, 1.1, 0)) * (spot.CFrame - spot.Position)
		local crate = part(holder, "Crate", Vector3.new(3.4, 3, 3.4), base, Color3.fromRGB(190, 135, 80), Enum.Material.WoodPlanks)
		for _, dy in { -1.1, 1.1 } do
			part(holder, "Band", Vector3.new(3.5, 0.3, 3.5), base * CFrame.new(0, dy, 0), Color3.fromRGB(120, 80, 45), Enum.Material.Wood)
		end
		local icon = Instance.new("SurfaceGui")
		icon.Face = Enum.NormalId.Front
		icon.LightInfluence = 0
		icon.CanvasSize = Vector2.new(100, 100)
		local il = Instance.new("TextLabel")
		il.Size = UDim2.fromScale(1, 1)
		il.BackgroundTransparency = 1
		il.TextScaled = true
		il.Text = u.icon
		il.Parent = icon
		icon.Parent = crate
		local bb = billboard(crate, 3.6, {
			{ name = "Title", size = 22, color = Color3.new(1, 1, 1) },
			{ name = "Stats", size = 15, color = Color3.fromRGB(255, 240, 200) },
			{ name = "Status", size = 20, color = Color3.fromRGB(140, 255, 140) },
		})
		bb.MaxDistance = 22
		bb.Title.Text = u.icon .. " " .. u.name
		bb.Stats.Text = u.description
		local pp = prompt(crate, "UpgradePrompt", u.name, "Upgrade", 9)
		pp.Triggered:Connect(function(player)
			local data = G.Data.Get(player)
			if not data then return end
			local ok, success, msg = pcall(G.Shop.Handlers.BuyUpgrade, player, data, u.id)
			report(player, ok and success, if ok then msg else "Something went wrong")
		end)
		holder.Parent = crates
	end
	crates.Parent = market
end

local function buildFarmer(market: Model)
	local spot = market:FindFirstChild("FarmerSpot") :: BasePart?
	if not spot then return end
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(234, 184, 146)
	desc.HeadColor = skin
	desc.LeftArmColor = Color3.fromRGB(200, 60, 55) -- red flannel sleeves
	desc.RightArmColor = Color3.fromRGB(200, 60, 55)
	desc.TorsoColor = Color3.fromRGB(70, 110, 190) -- denim overalls
	desc.LeftLegColor = Color3.fromRGB(70, 110, 190)
	desc.RightLegColor = Color3.fromRGB(70, 110, 190)
	local ok, farmer = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not farmer then
		warn("[MowAMillion] Could not create farmer:", farmer)
		return
	end
	farmer.Name = "Farmer Fern"
	farmer.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local hum = farmer:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = farmer:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	root.Anchored = true
	local head = farmer:FindFirstChild("Head") :: BasePart
	-- straw hat built from parts
	local straw = Color3.fromRGB(235, 205, 120)
	local function hatPart(size, offset, shape, color)
		local p = Instance.new("Part")
		p.Size = size
		p.Shape = shape
		p.Color = color or straw
		p.Material = Enum.Material.Fabric
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = head.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = p
		w.Parent = p
		p.Parent = farmer
	end
	hatPart(Vector3.new(0.15, 3.2, 3.2), CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	hatPart(Vector3.new(0.9, 1.5, 1.5), CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	hatPart(Vector3.new(0.2, 1.55, 1.55), CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, Color3.fromRGB(200, 60, 55))

	farmer:PivotTo(spot.CFrame * CFrame.new(0, hum.HipHeight + root.Size.Y / 2 - 0.5, 0))
	local pp = prompt(root, "FarmerPrompt", "Farmer Fern", "Shop Upgrades", 14)
	pp.KeyboardKeyCode = Enum.KeyCode.E
	local bb = billboard(head, 2.4, {
		{ name = "Title", size = 22, color = Color3.fromRGB(255, 230, 120) },
		{ name = "Stats", size = 15, color = Color3.new(1, 1, 1) },
	})
	bb.Title.Text = "🧑‍🌾 Farmer Fern"
	bb.Stats.Text = "Upgrades for your mower!"
	farmer.Parent = market

	-- Farmer turns to face the nearest player.
	local baseCf = farmer:GetPivot()
	task.spawn(function()
		while farmer.Parent do
			task.wait(0.4)
			local best, bestD = nil, 30
			for _, p in Players:GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (r.Position - baseCf.Position).Magnitude
					if d < bestD then best, bestD = r, d end
				end
			end
			local target = if best then Vector3.new(best.Position.X, baseCf.Position.Y, best.Position.Z) else baseCf.Position + baseCf.LookVector
			farmer:PivotTo(CFrame.lookAt(baseCf.Position, target))
		end
	end)
end

function Plaza.Init(g)
	G = g
end

function Plaza.Start()
	local plaza = workspace:WaitForChild("World"):WaitForChild("Plaza")
	buildDealership(plaza:WaitForChild("Dealership"))
	local market = plaza:WaitForChild("Market")
	buildMarket(market)
	task.spawn(buildFarmer, market)
end

return Plaza
