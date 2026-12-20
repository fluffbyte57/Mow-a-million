-- MOW A MILLION :: HUD (cash, menu buttons, next goal, status chips, toasts, celebrations)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent.State)
local Sound = require(script.Parent.Sound)
local K = require(script.Parent.UIKit)
local Panels = require(script.Parent.Panels)
local AutoMow = require(script.Parent.AutoMow)

local Root = State.Root
local Format = require(Root.Shared.Format)
local Mowers = require(Root.Config.Mowers)
local Areas = require(Root.Config.Areas)
local Upgrades = require(Root.Config.Upgrades)
local Progression = require(Root.Config.Progression)
local Monetization = require(Root.Config.Monetization)
local MarketplaceService = game:GetService("MarketplaceService")

local C = K.Colors
local player = Players.LocalPlayer

local HUD = {}

local gui = K.new("ScreenGui", {
	Name = "MowAMillionHUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
local uiScale = K.new("UIScale", { Parent = gui })
HUD.Gui = gui

local function rescale()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local v = cam.ViewportSize
	uiScale.Scale = math.clamp(math.min(v.X / 1150, v.Y / 640), 0.5, 1.3)
end

--------------------------------------------------------------------- cash pill
local cashPill = K.new("Frame", {
	Name = "Cash",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(230, 48),
	BackgroundColor3 = C.Green,
	Parent = gui,
}, { K.corner(24), K.stroke(C.GreenDark, 3) })
local cashScale = K.new("UIScale", { Parent = cashPill })
K.label({ Text = "💵", TextSize = 28, Size = UDim2.fromOffset(44, 48), Position = UDim2.fromOffset(6, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = cashPill })
local cashLabel = K.label({
	Text = "$0", TextSize = 31, TextColor3 = C.White, TextStrokeTransparency = 0.2, TextStrokeColor3 = C.GreenDark,
	Size = UDim2.new(1, -56, 1, 0), Position = UDim2.fromOffset(50, 0), Parent = cashPill,
})
-- Grass bag meter (fills while mowing, empties at a sell pad)
local bagFrame = K.new("Frame", {
	Name = "Bag", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62),
	Size = UDim2.fromOffset(230, 28), BackgroundColor3 = C.White, Parent = gui,
}, { K.corner(14), K.stroke(C.Ink, 2) })
local bagStroke = bagFrame:FindFirstChildOfClass("UIStroke")
K.label({ Text = "🎒", TextSize = 18, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(3, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = bagFrame })
local bagBar, setBagBar, bagFill = K.bar({ Position = UDim2.fromOffset(31, 6), Size = UDim2.new(1, -39, 0, 16), Parent = bagFrame })
local bagText = K.label({ Text = "", TextSize = 13, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = bagBar })
local bagFull = false

local shownCash = 0
local lastCash = 0

--------------------------------------------------------------------- menu
-- Menu buttons are split: travel & progress on the left, money & extras on the right.
local function menuColumn(name: string, right: boolean)
	return K.new("Frame", {
		Name = name, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(if right then 1 else 0, 0.5), Position = UDim2.new(if right then 1 else 0, if right then -10 else 10, 0.5, 20),
		Size = UDim2.fromOffset(124, 400), Parent = gui,
	}, { K.new("UIListLayout", {
		Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = if right then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left,
	}) })
end
local menu = menuColumn("Menu", false)
local menuRight = menuColumn("MenuRight", true)

local badges = {}
local menuDefs = {
	{ id = "Mowers", icon = "🚜", label = "Mowers", color = C.Orange, goto = "Dealership" },
	{ id = "Market", icon = "🧑‍🌾", label = "Market", color = C.Green, goto = "Market" },
	{ id = "Areas", icon = "🗺️", label = "Areas", color = C.Blue },
	{ id = "Quests", icon = "📜", label = "Quests", color = C.Purple },
	{ id = "Daily", icon = "🎁", label = "Daily", color = C.Pink },
	{ id = "Starter", icon = "⭐", label = "Starter", color = Color3.fromRGB(255, 110, 60), right = true, offer = true },
	{ id = "Store", icon = "💎", label = "Store", color = C.Gold, right = true },
	{ id = "Rebirth", icon = "🔄", label = "Rebirth", color = C.Red, right = true },
	{ id = "Paints", icon = "🎨", label = "Paints", color = C.Teal, right = true },
}
local menuButtons = {}
local openStarterOffer: () -> () -- defined further down
for i, def in menuDefs do
	local b = K.button({ Name = def.id, Size = UDim2.fromOffset(120, 48), Color = def.color, Text = "", LayoutOrder = i, Parent = if def.right then menuRight else menu }, function()
		if def.offer then
			openStarterOffer()
		elseif def.goto then
			Panels.Close()
			State.Request("GoTo", def.goto)
		else
			Panels.Toggle(def.id)
		end
	end)
	menuButtons[def.id] = b
	-- Wide button: icon on the left, label next to it.
	K.label({ Text = def.icon, TextSize = 24, Size = UDim2.fromOffset(40, 48), Position = UDim2.fromOffset(6, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = b })
	K.label({ Text = def.label, TextSize = 18, TextColor3 = C.White, TextStrokeTransparency = 0.4, Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -52, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = b })
	local badge = K.new("Frame", {
		Name = "Badge", Size = UDim2.fromOffset(18, 18), Position = if def.right then UDim2.new(0, -6, 0, -6) else UDim2.new(1, -12, 0, -6),
		BackgroundColor3 = C.Red, Visible = false, ZIndex = 3, Parent = b,
	}, { K.corner(11), K.stroke(C.White, 2) })
	K.label({ Text = "!", TextSize = 13, TextColor3 = C.White, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4, Parent = badge })
	badges[def.id] = badge
end

--------------------------------------------------------------------- next goal
local goal = K.button({
	Name = "Goal", Size = UDim2.fromOffset(380, 50), AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10), Color = C.White, Text = "", Parent = gui,
})
local goalStroke = goal:FindFirstChildOfClass("UIStroke")
goalStroke.Color = C.Ink
local goalTitle = K.label({ Text = "", TextSize = 16, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = goal })
local goalBarFrame, setGoalBar, goalFill = K.bar({ Position = UDim2.new(0, 12, 0, 27), Size = UDim2.new(1, -24, 0, 15), Parent = goal })
local goalAmount = K.label({ Text = "", TextSize = 12, TextColor3 = C.Ink, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = goalBarFrame })
local goalAction: (() -> ())? = nil
local goalPulse = 0
goal.Activated:Connect(function()
	Sound.Play("Click", 0.4)
	if goalAction then goalAction() end
end)

local function computeGoal(s)
	local options = {}
	local nextMower = Mowers[s.highestMower + 1]
	if nextMower and s.rebirths >= nextMower.rebirths then
		table.insert(options, { title = "🚜 " .. nextMower.name, cost = nextMower.price, buy = function() State.Request("GoTo", "Dealership") end, go = "Dealership", readyText = "READY! TAP TO GO TO THE DEALERSHIP" })
	end
	local nextArea = Areas[s.unlockedArea + 1]
	if nextArea and s.rebirths >= nextArea.rebirths then
		table.insert(options, { title = "🗺️ " .. nextArea.name, cost = nextArea.price, buy = function() State.Request("UnlockArea", nextArea.id) end, panel = "Areas", readyText = "READY! TAP TO UNLOCK IT" })
	end
	-- Very first goal: a cheap upgrade for an instant win.
	if s.lifetimeCash < 120 and s.upgrades.width == 0 then
		local u = Upgrades.ById.width
		return { title = u.icon .. " " .. u.name .. " at the Market", cost = Upgrades.Cost(u, 0), buy = function() State.Request("GoTo", "Market") end, go = "Market", readyText = "READY! TAP TO GO TO THE MARKET" }
	end
	table.sort(options, function(a, b) return a.cost < b.cost end)
	if options[1] then return options[1] end
	local cost = Progression.RebirthCost(s.rebirths)
	return { title = "🔄 Rebirth " .. (s.rebirths + 1), cost = cost, buy = function() Panels.Open("Rebirth") end, panel = "Rebirth", readyText = "READY! TAP TO REBIRTH" }
end

--------------------------------------------------------------------- status chips (right side)
local status = K.new("Frame", {
	Name = "Status", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(200, 220), Parent = gui,
}, { K.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }) })

local function chip(order: number, color: Color3)
	local f = K.new("Frame", { Size = UDim2.fromOffset(200, 26), BackgroundColor3 = color, LayoutOrder = order, Visible = false, Parent = status }, { K.corner(13), K.stroke(K.darken(color, 0.35), 2) })
	local t = K.label({ Text = "", TextSize = 13, TextColor3 = C.White, TextStrokeTransparency = 0.4, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	return f, t
end
local cashChip, cashChipText = chip(1, C.Green)
local luckChip, luckChipText = chip(2, C.Gold)
local partyChip, partyChipText = chip(3, C.Pink)
local frenzyChip, frenzyChipText = chip(3, C.Red)
local eventChips = {}
for i = 1, 2 do
	local f, t = chip(3 + i, C.Purple)
	eventChips[i] = { f = f, t = t }
end
-- Lawn party progress
local partyProgress = K.new("Frame", { Size = UDim2.fromOffset(200, 32), BackgroundColor3 = C.White, LayoutOrder = 10, Parent = status }, { K.corner(10), K.stroke(C.Ink, 2) })
K.label({ Text = "🎉 Server Lawn Party", TextSize = 12, Position = UDim2.fromOffset(8, 1), Size = UDim2.new(1, -16, 0, 15), Parent = partyProgress })
local _, setPartyBar = K.bar({ Position = UDim2.new(0, 8, 0, 18), Size = UDim2.new(1, -16, 0, 8), Color = C.Pink, Parent = partyProgress })

-- Auto-mow toggle
local autoBtn = K.button({
	Name = "AutoMow", Size = UDim2.fromOffset(124, 40), AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -10, 1, -10), Color = C.Gray, Text = "🤖 Auto: OFF", TextSize = 16, Parent = gui,
}, function()
	local s = State.Snapshot
	if s and s.passes.AutoMow then
		AutoMow.Toggle()
	else
		-- One-time game pass purchase (Roblox shows its own confirmation).
		MarketplaceService:PromptGamePassPurchase(player, Monetization.Passes.AutoMow.id)
	end
end)
autoBtn.Visible = false

--------------------------------------------------------------------- toasts
local toastHolder = K.new("Frame", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 98),
	Size = UDim2.fromOffset(400, 120), Parent = gui,
}, { K.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
local toastOrder = 0
local function showToast(text: string, color: Color3?)
	toastOrder += 1
	local kids = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("Frame") then table.insert(kids, c) end
	end
	if #kids >= 3 then kids[1]:Destroy() end
	local f = K.new("Frame", {
		Size = UDim2.fromOffset(380, 30), BackgroundColor3 = color or C.Ink, LayoutOrder = toastOrder, Parent = toastHolder,
	}, { K.corner(15) })
	local t = K.label({ Text = text, TextSize = 15, TextColor3 = C.White, TextStrokeTransparency = 0.5, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Parent = f })
	task.delay(2.4, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.32)
			f:Destroy()
		end
	end)
end
State.Toast:Connect(showToast)

--------------------------------------------------------------------- new player hint
local hint = K.new("Frame", {
	Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70),
	Size = UDim2.fromOffset(360, 40), BackgroundColor3 = C.Ink, Visible = false, Parent = gui,
}, { K.corner(20), K.stroke(C.White, 2) })
local hintLabel = K.label({ Text = "👉 Walk over the tall grass to mow it!", TextSize = 17, TextColor3 = C.White, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = hint })

local worldHint: BillboardGui? = nil
local function ensureWorldHint()
	if worldHint then return end
	local a = Areas[1]
	local att = Instance.new("Attachment")
	att.WorldPosition = a.center + Vector3.new(0, 9, 0)
	att.Parent = workspace.Terrain
	local bb = K.new("BillboardGui", { Size = UDim2.fromOffset(260, 90), AlwaysOnTop = true, Adornee = att, LightInfluence = 0, Parent = att })
	K.label({ Text = "MOW HERE!", TextSize = 42, TextColor3 = C.White, TextStrokeTransparency = 0, TextStrokeColor3 = C.GreenDark, Size = UDim2.new(1, 0, 0, 50), TextXAlignment = Enum.TextXAlignment.Center, Parent = bb })
	K.label({ Text = "⬇", TextSize = 40, TextColor3 = C.Gold, TextStrokeTransparency = 0, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, Parent = bb })
	worldHint = bb
end

--------------------------------------------------------------------- celebrations
local banner = K.new("Frame", {
	Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36),
	Size = UDim2.fromOffset(560, 120), BackgroundTransparency = 1, Visible = false, ZIndex = 20, Parent = gui,
})
local bannerScale = K.new("UIScale", { Parent = banner })
local bannerTitle = K.label({ Text = "", TextSize = 56, TextColor3 = C.Gold, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(120, 70, 0), Size = UDim2.new(1, 0, 0, 64), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21, Parent = banner })
local bannerSub = K.label({ Text = "", TextSize = 30, TextColor3 = C.White, TextStrokeTransparency = 0, Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21, Parent = banner })
local bannerToken = 0

local confettiColors = { C.Gold, C.Pink, C.Blue, C.Green, C.Orange, C.Purple }
local function confetti(n: number)
	local vp = Workspace.CurrentCamera.ViewportSize / uiScale.Scale
	for _ = 1, n do
		local f = K.new("Frame", {
			Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
			Position = UDim2.fromOffset(math.random(0, math.floor(vp.X)), -30),
			BackgroundColor3 = confettiColors[math.random(1, #confettiColors)],
			Rotation = math.random(0, 360), ZIndex = 19, BorderSizePixel = 0, Parent = gui,
		})
		local dur = math.random(14, 24) / 10
		TweenService:Create(f, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromOffset(f.Position.X.Offset + math.random(-120, 120), vp.Y + 40),
			Rotation = f.Rotation + math.random(-400, 400),
		}):Play()
		task.delay(dur, function() f:Destroy() end)
	end
end

function HUD.Celebrate(title: string, sub: string, big: boolean?)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text = title
	bannerSub.Text = sub
	banner.Visible = true
	bannerScale.Scale = 0.3
	TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	Sound.Play("LevelUp", 0.6)
	confetti(big and 70 or 35)
	task.delay(2.2, function()
		if token == bannerToken then
			TweenService:Create(bannerScale, TweenInfo.new(0.2), { Scale = 0 }):Play()
			task.wait(0.21)
			if token == bannerToken then banner.Visible = false end
		end
	end)
end

--------------------------------------------------------------------- starter pack offer
local offer = K.new("Frame", {
	Name = "StarterOffer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(360, 270), BackgroundColor3 = C.Panel, Visible = false, ZIndex = 40, Parent = gui,
}, { K.corner(20), K.stroke(Color3.fromRGB(255, 110, 60), 4) })
local offerScale = K.new("UIScale", { Parent = offer })
local offerHead = K.new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(255, 110, 60), ZIndex = 40, Parent = offer }, { K.corner(20) })
K.new("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = Color3.fromRGB(255, 110, 60), BorderSizePixel = 0, ZIndex = 40, Parent = offerHead })
K.label({ Text = "⭐ STARTER PACK ⭐", TextSize = 26, TextColor3 = C.White, TextStrokeTransparency = 0.3, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 41, Parent = offerHead })
local starter = Monetization.Products.StarterPack
local perks = {
	"💵  " .. Format.Cash(starter.cash) .. " cash right away",
	"🚀  PERMANENT " .. Monetization.Perks.StarterPackCashMult .. "x money, forever",
	"🍀  " .. starter.luckMinutes .. " min of Golden Luck",
}
for i, line in perks do
	K.label({ Text = line, TextSize = 18, Position = UDim2.fromOffset(24, 60 + (i - 1) * 30), Size = UDim2.new(1, -48, 0, 28), ZIndex = 41, Parent = offer })
end
K.label({ Text = "One-time offer", TextSize = 13, TextColor3 = Color3.fromRGB(120, 126, 150), Position = UDim2.fromOffset(0, 152), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 41, Parent = offer })
local offerBuy = K.button({ Size = UDim2.fromOffset(220, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 174), Text = "R$ " .. starter.robux, TextSize = 24, Color = C.Green, ZIndex = 41, Parent = offer }, function()
	MarketplaceService:PromptProductPurchase(player, starter.id)
	offer.Visible = false
end)
local offerClose = K.label({ Text = "No thanks", TextSize = 14, TextColor3 = Color3.fromRGB(120, 126, 150), Position = UDim2.fromOffset(0, 232), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 41, Parent = offer })
local closeBtn = K.new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 42, Parent = offerClose })
closeBtn.Activated:Connect(function()
	offer.Visible = false
end)

openStarterOffer = function()
	local s = State.Snapshot
	if s and s.starterPack then return end
	Panels.Close()
	offer.Visible = true
	offerScale.Scale = 0.6
	TweenService:Create(offerScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Offer it once per session, after the player has had a minute to play.
task.delay(60, function()
	local s = State.Snapshot
	if s and not s.starterPack and s.grass >= 30 and Panels.Current() == nil then
		openStarterOffer()
	end
end)

--------------------------------------------------------------------- lawn nuke
local flash = K.new("Frame", {
	Name = "NukeFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 250, 230),
	BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30, Visible = false, Parent = gui,
})

local function mushroomCloud()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local base = Vector3.new(cam.CFrame.Position.X, 0, cam.CFrame.Position.Z) + flat * 260
	local model = Instance.new("Model")
	model.Name = "NukeCloud"
	local function piece(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Shape = shape
		p.Color = color
		p.Size = size * 0.05
		p.CFrame = cf
		p.Parent = model
		TweenService:Create(p, TweenInfo.new(3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = size }):Play()
		task.delay(2.5, function()
			TweenService:Create(p, TweenInfo.new(6), { Color = Color3.fromRGB(120, 110, 105), Transparency = 0.15 }):Play()
		end)
		task.delay(10, function()
			TweenService:Create(p, TweenInfo.new(4), { Transparency = 1 }):Play()
		end)
		return p
	end
	local orange, yellow = Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 230, 120)
	piece(Vector3.new(120, 30, 30), CFrame.new(base + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)), orange, Enum.PartType.Cylinder)
	piece(Vector3.new(100, 100, 100), CFrame.new(base + Vector3.new(0, 130, 0)), yellow, Enum.PartType.Ball)
	piece(Vector3.new(14, 160, 160), CFrame.new(base + Vector3.new(0, 105, 0)) * CFrame.Angles(0, 0, math.rad(90)), orange, Enum.PartType.Cylinder)
	piece(Vector3.new(6, 220, 220), CFrame.new(base + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 200, 120), Enum.PartType.Cylinder)
	model.Parent = workspace
	task.delay(15, function() model:Destroy() end)
end

function HUD.Nuke(name: string, mult: number, seconds: number)
	Sound.Play("Explosion", 1)
	flash.Visible = true
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	task.delay(1.7, function() flash.Visible = false end)
	mushroomCloud()
	-- camera shake
	local t0 = os.clock()
	RunService:BindToRenderStep("MowNukeShake", Enum.RenderPriority.Camera.Value + 1, function()
		local e = os.clock() - t0
		if e > 2.5 then
			RunService:UnbindFromRenderStep("MowNukeShake")
			return
		end
		local k = (1 - e / 2.5) * 0.04
		local cam = Workspace.CurrentCamera
		cam.CFrame *= CFrame.Angles((math.random() - 0.5) * k, (math.random() - 0.5) * k, (math.random() - 0.5) * k)
	end)
	HUD.Celebrate("☢️ LAWN NUKE!", string.format("%s nuked every server! %dx cash for %d min", name, mult, math.floor(seconds / 60)), true)
end

--------------------------------------------------------------------- update
local function boostLeft(s, name: string): number
	return (s.boosts[name] or 0) - State.ServerNow()
end

local function refreshBadges(s)
	local r = s.retention
	if not r then return end
	local questReady = false
	for _, q in r.quests do
		if not q.claimed and q.progress >= q.target then questReady = true end
	end
	if r.repeatable.progress >= r.repeatable.target then questReady = true end
	for _, p in r.playtime do
		if p.ready and not p.claimed then questReady = true end
	end
	badges.Quests.Visible = questReady
	badges.Daily.Visible = r.daily.canClaim
	local nm = Mowers[s.highestMower + 1]
	badges.Mowers.Visible = nm ~= nil and s.cash >= nm.price and s.rebirths >= nm.rebirths
	local upgradeReady = false
	for _, u in Upgrades.List do
		local lvl = s.upgrades[u.id] or 0
		if lvl < u.maxLevel and s.cash >= Upgrades.Cost(u, lvl) then upgradeReady = true end
	end
	badges.Market.Visible = upgradeReady
	local na = Areas[s.unlockedArea + 1]
	badges.Areas.Visible = na ~= nil and s.cash >= na.price
	badges.Rebirth.Visible = s.cash >= Progression.RebirthCost(s.rebirths)
	badges.Store.Visible = false
	badges.Paints.Visible = false
end

local function refresh()
	local s = State.Snapshot
	if not s then return end
	-- cash pulse on gain
	if s.cash > lastCash then
		cashScale.Scale = 1.08
		TweenService:Create(cashScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	lastCash = s.cash
	local bag = s.bag
	if bag then
		bagFull = bag.count >= bag.capacity
		setBagBar(bag.count / math.max(1, bag.capacity))
		bagFill.BackgroundColor3 = if bagFull then C.Red elseif bag.count / bag.capacity > 0.75 then C.Orange else C.Green
		bagText.Text = if bagFull then "BAG FULL! SELL AT 💰" else string.format("%s / %s  (%s)", Format.Number(bag.count), Format.Number(bag.capacity), Format.Cash(bag.value))
	end

	local g = computeGoal(s)
	goalTitle.Text = "NEXT: " .. g.title
	local f = if g.cost > 0 then s.cash / g.cost else 1
	setGoalBar(f)
	if f >= 1 then
		goalAmount.Text = g.readyText or "READY! TAP TO GET IT"
		goalFill.BackgroundColor3 = C.Gold
		goalAction = g.buy
	else
		goalAmount.Text = Format.Cash(s.cash) .. " / " .. Format.Cash(g.cost)
		goalFill.BackgroundColor3 = C.Green
		goalAction = function()
			if g.go then
				State.Request("GoTo", g.go)
			else
				Panels.Open(g.panel)
			end
		end
	end
	goalPulse = if f >= 1 then 1 else 0

	-- chips
	local cl = boostLeft(s, "cash")
	cashChip.Visible = cl > 0
	cashChipText.Text = "⏱️ 2x Cash  " .. Format.Time(cl)
	local ll = boostLeft(s, "luck")
	luckChip.Visible = ll > 0
	luckChipText.Text = "🍀 Golden Luck  " .. Format.Time(ll)
	local r = s.retention
	if r then
		local pl = r.server.partyEnd - State.ServerNow()
		partyChip.Visible = pl > 0
		partyChipText.Text = "🎉 LAWN PARTY " .. r.server.partyMult .. "x  " .. Format.Time(pl)
		partyProgress.Visible = pl <= 0
		local fl = (r.server.frenzyEnd or 0) - State.ServerNow()
		frenzyChip.Visible = fl > 0
		frenzyChipText.Text = (r.server.frenzyLabel or "FRENZY") .. " " .. tostring(r.server.frenzyMult or 1) .. "x  " .. Format.Time(fl)
		setPartyBar(r.server.progress / r.server.goal)
		for i, chipRef in eventChips do
			local e = r.events[i]
			chipRef.f.Visible = e ~= nil
			if e then
				chipRef.t.Text = e.icon .. " " .. e.name .. " x" .. e.cashMult
			end
		end
	end

	autoBtn.Visible = true
	menuButtons.Starter.Visible = not s.starterPack
	if s.passes.AutoMow then
		autoBtn.Size = UDim2.fromOffset(124, 40)
		autoBtn.Text = AutoMow.Enabled and "🤖 Auto: ON" or "🤖 Auto: OFF"
		K.setButtonColor(autoBtn, AutoMow.Enabled and C.Green or C.Gray)
	else
		autoBtn.Size = UDim2.fromOffset(136, 46)
		autoBtn.Text = "🤖 Auto-Mow\nonly R$" .. Monetization.Passes.AutoMow.robux
		K.setButtonColor(autoBtn, C.Gold)
	end

	local newbie = s.grass < 30
	hint.Visible = newbie or bagFull
	local bagTip = if (s.upgrades.bag or 0) < 3 then " (bigger bags at the Market)" else ""
	hintLabel.Text = if bagFull then ("🎒 Bag full! Walk onto a 💰 SELL pad" .. bagTip) else "👉 Walk over the tall grass to mow it!"
	hint.Size = if bagFull and bagTip ~= "" then UDim2.fromOffset(470, 40) else UDim2.fromOffset(360, 40)
	hint.BackgroundColor3 = if bagFull then C.Red else C.Ink
	if newbie then
		ensureWorldHint()
	end
	if worldHint then
		worldHint.Enabled = newbie
	end
	refreshBadges(s)
end

function HUD.Start()
	rescale()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	State.Changed:Connect(refresh)
	refresh()

	-- smooth cash counter + goal pulse + hint bob
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local s = State.Snapshot
		if s then
			local target = s.cash
			if math.abs(target - shownCash) < 1 then
				shownCash = target
			else
				shownCash += (target - shownCash) * math.min(1, dt * 10)
			end
			cashLabel.Text = Format.Cash(shownCash)
		end
		if goalPulse > 0 then
			goalStroke.Color = C.Gold:Lerp(C.Orange, (math.sin(t * 6) + 1) / 2)
			goalStroke.Thickness = 4
		else
			goalStroke.Color = C.Ink
			goalStroke.Thickness = 3
		end
		hint.Position = UDim2.new(0.5, 0, 1, -70 + math.sin(t * 4) * 3)
		if bagFull then
			bagStroke.Color = C.Red:Lerp(C.Gold, (math.sin(t * 8) + 1) / 2)
		else
			bagStroke.Color = C.Ink
		end
	end)

	-- 1 Hz refresh for timers
	task.spawn(function()
		while true do
			task.wait(1)
			refresh()
		end
	end)

	State.Remotes.Effect.OnClientEvent:Connect(function(kind, arg, arg2, arg3)
		if kind == "LevelUp" then
			HUD.Celebrate("NEW MOWER!", tostring(arg), true)
		elseif kind == "AreaUnlocked" then
			HUD.Celebrate("NEW AREA!", tostring(arg), true)
		elseif kind == "Rebirth" then
			HUD.Celebrate("REBIRTH " .. tostring(arg) .. "!", "Permanent cash bonus increased", true)
		elseif kind == "Party" then
			HUD.Celebrate("🎉 LAWN PARTY!", "2x cash for everyone in the server!", true)
		elseif kind == "Reward" then
			showToast("🎁 " .. tostring(arg), C.Purple)
			Sound.Play("LevelUp", 0.35, 1.2)
		elseif kind == "Nuke" then
			HUD.Nuke(tostring(arg), tonumber(arg2) or 3, tonumber(arg3) or 600)
		elseif kind == "Badge" then
			showToast("🏅 Badge unlocked: " .. tostring(arg) .. "!", C.Purple)
			Sound.Play("LevelUp", 0.4, 1.3)
		elseif kind == "Thanks" then
			showToast("💚 Thank you for donating R$" .. tostring(arg) .. "!", C.Green)
		elseif kind == "Sold" then
			showToast(string.format("💰 Sold %s grass for %s!", Format.Number(arg2 or 0), Format.Cash(arg or 0)), C.Gold)
			Sound.Play("Coin", 0.6, 1.1)
			confetti(12)
		elseif kind == "BagFull" then
			-- No toast: toasts outlive the moment (they stayed up after selling).
			-- The bag meter and the red hint banner show the live state instead.
		elseif kind == "Toast" then
			showToast(tostring(arg), if arg2 then C.Green else C.Red)
		elseif kind == "Purchase" then
			HUD.Celebrate("THANK YOU!", tostring(arg))
		end
	end)
end

return HUD
