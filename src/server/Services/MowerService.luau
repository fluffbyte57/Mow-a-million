-- MOW A MILLION :: MowerService
-- Builds the equipped mower from parts, welds it in front of the character,
-- and applies walk speed + VIP tag.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Mowers = require(Root.Config.Mowers)
local Cosmetics = require(Root.Config.Cosmetics)

local MowerService = {}
local G

function MowerService.Init(g)
	G = g
end

local function makePart(model: Model, name: string, size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function rod(model: Model, a: Vector3, b: Vector3, thickness: number, color: Color3, base: CFrame)
	local len = (b - a).Magnitude
	local p = makePart(model, "Rod", Vector3.new(thickness, thickness, len), color, Enum.Material.Metal)
	local wa, wb = base:PointToWorldSpace(a), base:PointToWorldSpace(b)
	p.CFrame = CFrame.lookAt((wa + wb) / 2, wb)
	return p
end

local function wheel(model: Model, base: CFrame, offset: Vector3, radius: number, width: number)
	local w = makePart(model, "Wheel", Vector3.new(width, radius * 2, radius * 2), Color3.fromRGB(35, 35, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	w.CFrame = base * CFrame.new(offset)
	local hub = makePart(model, "Hub", Vector3.new(width + 0.05, radius, radius), Color3.fromRGB(230, 230, 230), Enum.Material.Metal, Enum.PartType.Cylinder)
	hub.CFrame = w.CFrame
	return w
end

function MowerService.Build(character: Model, mowerId: number, paintId: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local old = character:FindFirstChild("Mower")
	if old then old:Destroy() end

	local cfg = Mowers[mowerId] or Mowers[1]
	local paint = Cosmetics.ById[paintId] or Cosmetics.ById.stock
	local color = paint.color or cfg.color
	local accent = paint.accent or cfg.accent
	local mat = paint.material or Enum.Material.SmoothPlastic
	local s = cfg.scale

	local groundY = if hum.RigType == Enum.HumanoidRigType.R15 then -(hum.HipHeight + root.Size.Y / 2) else -3
	local model = Instance.new("Model")
	model.Name = "Mower"
	model:SetAttribute("Tier", cfg.id)

	local base = root.CFrame
	local deck: Part

	if cfg.style == "push" then
		local fwd = -(1.6 + 1.5 * s)
		local wr = 0.45 * s
		local deckH = 0.7 * s
		deck = makePart(model, "Deck", Vector3.new(2.8, deckH, 2.6) * Vector3.new(s, 1, s), color, mat)
		deck.CFrame = base * CFrame.new(0, groundY + wr + deckH / 2 - 0.1, fwd)
		local skirt = makePart(model, "Skirt", Vector3.new(3.0 * s, 0.25 * s, 2.8 * s), accent, Enum.Material.Metal)
		skirt.CFrame = deck.CFrame * CFrame.new(0, -deckH / 2, 0)
		local engine = makePart(model, "Engine", Vector3.new(0.9 * s, 1.3 * s, 1.3 * s), accent, Enum.Material.Metal, Enum.PartType.Cylinder)
		engine.CFrame = deck.CFrame * CFrame.new(0, deckH / 2 + 0.4 * s, 0.1) * CFrame.Angles(0, 0, math.rad(90))
		local cap = makePart(model, "Cap", Vector3.new(0.25 * s, 0.7 * s, 0.7 * s), color, mat, Enum.PartType.Cylinder)
		cap.CFrame = engine.CFrame * CFrame.new(0.55 * s, 0, 0)
		local hx, hz = 1.1 * s, 1.2 * s
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				wheel(model, deck.CFrame, Vector3.new(sx * hx * 1.25, -deckH / 2 + 0.05, sz * hz), wr, 0.35 * s)
			end
		end
		-- Handle from the back of the deck up to the hands.
		local deckLocal = CFrame.new(0, groundY + wr + deckH / 2 - 0.1, fwd)
		local backL = (deckLocal * CFrame.new(-1.0 * s, 0, 1.2 * s)).Position
		local backR = (deckLocal * CFrame.new(1.0 * s, 0, 1.2 * s)).Position
		local handL = Vector3.new(-0.9, -0.35, -1.3)
		local handR = Vector3.new(0.9, -0.35, -1.3)
		rod(model, backL, handL, 0.18, Color3.fromRGB(60, 60, 65), base)
		rod(model, backR, handR, 0.18, Color3.fromRGB(60, 60, 65), base)
		local grip = rod(model, handL + Vector3.new(-0.1, 0, 0), handR + Vector3.new(0.1, 0, 0), 0.26, accent, base)
		grip.Name = "Grip"
	elseif cfg.style == "riding" then
		local fwd = -(2 + 2 * s)
		local wr = 0.7 * s
		local deckH = 0.9 * s
		deck = makePart(model, "Deck", Vector3.new(3.6 * s, deckH, 4.4 * s), color, mat)
		deck.CFrame = base * CFrame.new(0, groundY + wr + deckH / 2 - 0.15, fwd)
		local hood = makePart(model, "Hood", Vector3.new(2.6 * s, 1.1 * s, 1.8 * s), color, mat)
		hood.CFrame = deck.CFrame * CFrame.new(0, deckH / 2 + 0.55 * s, -1.1 * s)
		local grill = makePart(model, "Grill", Vector3.new(2.2 * s, 0.7 * s, 0.15), accent, Enum.Material.Metal)
		grill.CFrame = hood.CFrame * CFrame.new(0, -0.05, -0.92 * s)
		local seat = makePart(model, "Seat", Vector3.new(1.8 * s, 0.4 * s, 1.4 * s), Color3.fromRGB(40, 40, 45))
		seat.CFrame = deck.CFrame * CFrame.new(0, deckH / 2 + 0.3 * s, 1.1 * s)
		local back = makePart(model, "SeatBack", Vector3.new(1.8 * s, 1.3 * s, 0.3 * s), Color3.fromRGB(40, 40, 45))
		back.CFrame = seat.CFrame * CFrame.new(0, 0.7 * s, 0.6 * s)
		local deckLocal = CFrame.new(0, groundY + wr + deckH / 2 - 0.15, fwd)
		local colBase = (deckLocal * CFrame.new(0, deckH / 2 + 1.1 * s, -0.2 * s)).Position
		rod(model, colBase, colBase + Vector3.new(0, 0.9 * s, 0.4 * s), 0.2 * s, Color3.fromRGB(50, 50, 55), base)
		local wheelTop = makePart(model, "SteeringWheel", Vector3.new(0.15 * s, 1.2 * s, 1.2 * s), Color3.fromRGB(30, 30, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		wheelTop.CFrame = base * CFrame.new(colBase + Vector3.new(0, 0.9 * s, 0.4 * s)) * CFrame.Angles(math.rad(60), math.rad(90), 0)
		wheel(model, deck.CFrame, Vector3.new(-1.9 * s, -deckH / 2 + 0.1, 1.4 * s), wr * 1.15, 0.6 * s)
		wheel(model, deck.CFrame, Vector3.new(1.9 * s, -deckH / 2 + 0.1, 1.4 * s), wr * 1.15, 0.6 * s)
		wheel(model, deck.CFrame, Vector3.new(-1.7 * s, -deckH / 2 + 0.0, -1.5 * s), wr * 0.8, 0.45 * s)
		wheel(model, deck.CFrame, Vector3.new(1.7 * s, -deckH / 2 + 0.0, -1.5 * s), wr * 0.8, 0.45 * s)
		local stripe = makePart(model, "Stripe", Vector3.new(0.5 * s, 0.05, 4.42 * s), accent, Enum.Material.SmoothPlastic)
		stripe.CFrame = deck.CFrame * CFrame.new(0, deckH / 2 + 0.02, 0)
	else -- future
		local fwd = -(2 + 2 * s)
		local deckH = 0.8 * s
		deck = makePart(model, "Deck", Vector3.new(3.8 * s, deckH, 4 * s), color, mat)
		deck.CFrame = base * CFrame.new(0, groundY + 0.9 * s, fwd)
		local ring = makePart(model, "HoverRing", Vector3.new(0.3, 4.6 * s, 4.6 * s), accent, Enum.Material.Neon, Enum.PartType.Cylinder)
		ring.CFrame = deck.CFrame * CFrame.new(0, -deckH / 2 - 0.15, 0) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.25
		local dome = makePart(model, "Dome", Vector3.new(2.2 * s, 2.2 * s, 2.2 * s), accent, Enum.Material.Glass, Enum.PartType.Ball)
		dome.Transparency = 0.35
		dome.CFrame = deck.CFrame * CFrame.new(0, deckH / 2, 0.2 * s)
		for _, sx in { -1, 1 } do
			local fin = makePart(model, "Fin", Vector3.new(0.25 * s, 0.9 * s, 2.4 * s), color, mat, Enum.PartType.Block)
			fin.CFrame = deck.CFrame * CFrame.new(sx * 1.95 * s, 0.3 * s, 0.4 * s) * CFrame.Angles(0, 0, math.rad(-sx * 15))
			local glow = makePart(model, "Thruster", Vector3.new(0.6 * s, 0.6 * s, 0.6 * s), accent, Enum.Material.Neon, Enum.PartType.Ball)
			glow.CFrame = deck.CFrame * CFrame.new(sx * 1.3 * s, 0, 2.1 * s)
		end
		local light = Instance.new("PointLight")
		light.Color = accent
		light.Range = 10 * s
		light.Brightness = 1.5
		light.Parent = ring
	end

	deck:SetAttribute("Scale", s)
	model.PrimaryPart = deck
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = p
			weld.Parent = p
		end
	end
	model.Parent = character
end

function MowerService.ApplySpeed(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local stats = G.Economy.ComputeStats(player)
	if hum and stats then
		hum.WalkSpeed = stats.speed
	end
end

local function applyTag(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	local existing = head:FindFirstChild("VipTag")
	local isVip = G.Monetization.HasPass(player, "VIP")
	if not isVip then
		if existing then existing:Destroy() end
		return
	end
	if existing then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "VipTag"
	bb.Size = UDim2.fromOffset(120, 30)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 80
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "👑 VIP"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 215, 60)
	t.TextStrokeTransparency = 0.3
	t.Parent = bb
	bb.Parent = head
end

-- Rebuild mower, speed and tag for a player's current character.
function MowerService.Refresh(player: Player)
	local data = G.Data.Get(player)
	local char = player.Character
	if not data or not char then return end
	local current = char:FindFirstChild("Mower")
	local key = data.equippedMower .. ":" .. data.paint
	if not current or current:GetAttribute("Key") ~= key then
		MowerService.Build(char, data.equippedMower, data.paint)
		local m = char:FindFirstChild("Mower")
		if m then m:SetAttribute("Key", key) end
	end
	MowerService.ApplySpeed(player)
	applyTag(player)
end

function MowerService.OnCharacter(player: Player, char: Model)
	char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("Humanoid", 10)
	task.wait(0.1)
	if player.Character == char then
		MowerService.Refresh(player)
	end
end

function MowerService.Start() end

return MowerService
