-- MOW A MILLION :: menu panels (one open at a time)
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local State = require(script.Parent.State)
local K = require(script.Parent.UIKit)

local Root = State.Root
local Format = require(Root.Shared.Format)
local Mowers = require(Root.Config.Mowers)
local Areas = require(Root.Config.Areas)
local Upgrades = require(Root.Config.Upgrades)
local Cosmetics = require(Root.Config.Cosmetics)
local Monetization = require(Root.Config.Monetization)
local Progression = require(Root.Config.Progression)
local Retention = require(Root.Config.Retention)

local C = K.Colors
local player = Players.LocalPlayer

local Panels = {}
local frame, titleLabel, titleBar, tabsRow, content, frameScale
local current: string? = nil
local currentUpdate: ((any) -> ())? = nil
local currentTab: { [string]: string } = {}

--------------------------------------------------------------------- helpers
local function clear()
	for _, c in content:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
	end
	for _, c in tabsRow:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
end

local function section(text: string, order: number)
	return K.label({ Text = text, TextSize = 22, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order, Parent = content })
end

-- A list row: icon, title, subtitle, right button. Returns refs.
local function row(order: number, icon: string, iconColor: Color3?, onClick: (() -> ())?)
	local f = K.new("Frame", { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = C.Row, LayoutOrder = order, Parent = content }, { K.corner(14) })
	local ic = K.new("Frame", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(9, 9), BackgroundColor3 = iconColor or C.White, Parent = f }, { K.corner(12), K.stroke(K.darken(iconColor or C.White, 0.3), 2) })
	local icLabel = K.label({ Text = icon, TextSize = 30, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = ic })
	local title = K.label({ Text = "", TextSize = 21, Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -230, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	local sub = K.label({ Text = "", TextSize = 15, TextColor3 = Color3.fromRGB(100, 106, 130), Position = UDim2.fromOffset(76, 36), Size = UDim2.new(1, -230, 0, 32), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = f })
	local btn = K.button({ Size = UDim2.fromOffset(136, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Text = "", TextSize = 20, Parent = f }, onClick)
	return { frame = f, icon = ic, iconLabel = icLabel, title = title, sub = sub, button = btn }
end

local function setBtn(btn: TextButton, text: string, color: Color3)
	btn.Text = text
	K.setButtonColor(btn, color)
end

local function tabs(panel: string, list: { string }, onChange: () -> ())
	currentTab[panel] = currentTab[panel] or list[1]
	for i, name in list do
		local b = K.button({ Size = UDim2.fromOffset(150, 40), Text = name, TextSize = 19, LayoutOrder = i, Color = if currentTab[panel] == name then C.Blue else C.Gray, Parent = tabsRow }, function()
			currentTab[panel] = name
			onChange()
		end)
		b.Name = name
	end
	tabsRow.Visible = true
end

local function canAfford(s, cost: number) return s.cash >= cost end

--------------------------------------------------------------------- panel builders
local builders = {}

builders.Market = { title = "🧑‍🌾 Farmer's Market", color = C.Green, build = function()
	local rows = {}
	for i, u in Upgrades.List do
		local r = row(i, u.icon, C.Gold, function()
			State.Request("BuyUpgrade", u.id)
		end)
		rows[i] = r
	end
	K.label({ Text = "Upgrades reset on rebirth. Mower upgrades stack with every mower!", TextSize = 15, TextColor3 = Color3.fromRGB(110, 116, 140), Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 99, Parent = content })
	return function(s)
		for i, u in Upgrades.List do
			local r = rows[i]
			local lvl = s.upgrades[u.id] or 0
			r.title.Text = u.name .. "  Lv " .. lvl .. "/" .. u.maxLevel
			r.sub.Text = u.description
			if lvl >= u.maxLevel then
				setBtn(r.button, "MAX", C.Gray)
			else
				local cost = Upgrades.Cost(u, lvl)
				setBtn(r.button, Format.Cash(cost), if canAfford(s, cost) then C.Green else C.Gray)
			end
		end
	end
end }

builders.Areas = { title = "🗺️ Areas", color = C.Blue, build = function()
	local rows = {}
	local icons = { "🏡", "🏘️", "🌾", "🏝️", "🛸" }
	for i, a in Areas do
		local r = row(i, icons[i] or "🌿", a.grassA, function()
			local s = State.Snapshot
			if i <= s.unlockedArea then
				State.Request("Teleport", i)
				Panels.Close()
			else
				local ok = State.Request("UnlockArea", i)
				if ok then Panels.Close() end
			end
		end)
		r.title.Text = a.name
		r.sub.Text = Format.Cash(a.value) .. " per grass • " .. a.description
		rows[i] = r
	end
	return function(s)
		for i, r in rows do
			local a = Areas[i]
			if i <= s.unlockedArea then
				setBtn(r.button, "GO ➜", C.Blue)
			elseif i == s.unlockedArea + 1 then
				setBtn(r.button, Format.Cash(a.price), if canAfford(s, a.price) then C.Green else C.Gray)
			else
				setBtn(r.button, "🔒 " .. Format.Cash(a.price), C.Gray)
			end
		end
	end
end }

builders.Quests = { title = "📜 Quests", color = C.Purple, build = function()
	local header = section("Daily Quests", 1)
	local qRows = {}
	for i = 1, Retention.QuestsPerDay do
		local r = row(1 + i, "⭐", C.Purple, function()
			State.Request("ClaimQuest", i)
		 end)
		local bar, set = K.bar({ Position = UDim2.new(0, 76, 1, -18), Size = UDim2.new(1, -230, 0, 10), Color = C.Purple, Parent = r.frame })
		r.sub.Size = UDim2.new(1, -230, 0, 20)
		r.setBar = set
		qRows[i] = r
	end
	section("Repeatable", 10)
	local rep = row(11, "🔁", C.Teal, function()
		State.Request("ClaimRepeatable")
	end)
	local _, setRep = K.bar({ Position = UDim2.new(0, 76, 1, -18), Size = UDim2.new(1, -230, 0, 10), Color = C.Teal, Parent = rep.frame })
	rep.sub.Size = UDim2.new(1, -230, 0, 20)
	section("Playtime Rewards (this session)", 20)
	local pRows = {}
	for i, tier in Retention.Playtime do
		local r = row(20 + i, "⏰", C.Orange, function()
			State.Request("ClaimPlaytime", i)
		end)
		r.title.Text = tier.minutes .. " minutes"
		r.sub.Text = tier.label
		pRows[i] = r
	end
	return function(s)
		local r = s.retention
		if not r then return end
		local reset = (os.time() // 86400 + 1) * 86400 - os.time()
		header.Text = "Daily Quests  •  new in " .. Format.Time(reset)
		for i, row_ in qRows do
			local q = r.quests[i]
			row_.frame.Visible = q ~= nil
			if q then
				row_.title.Text = q.text
				row_.sub.Text = Format.Number(q.progress) .. " / " .. Format.Number(q.target) .. "   •   Reward " .. q.reward
				row_.setBar(q.progress / q.target)
				if q.claimed then
					setBtn(row_.button, "✔ DONE", C.Gray)
				elseif q.progress >= q.target then
					setBtn(row_.button, "CLAIM!", C.Green)
				else
					setBtn(row_.button, math.floor(q.progress / q.target * 100) .. "%", C.Gray)
				end
			end
		end
		rep.title.Text = r.repeatable.text
		rep.sub.Text = Format.Number(r.repeatable.progress) .. " / " .. Format.Number(r.repeatable.target) .. "   •   Reward " .. r.repeatable.reward
		setRep(r.repeatable.progress / r.repeatable.target)
		setBtn(rep.button, if r.repeatable.progress >= r.repeatable.target then "CLAIM!" else math.floor(r.repeatable.progress / r.repeatable.target * 100) .. "%", if r.repeatable.progress >= r.repeatable.target then C.Green else C.Gray)
		local elapsed = r.sessionSeconds + (os.clock() - (Panels._syncClock or os.clock()))
		for i, row_ in pRows do
			local p = r.playtime[i]
			if p.claimed then
				setBtn(row_.button, "✔", C.Gray)
			elseif p.ready or elapsed >= p.minutes * 60 then
				setBtn(row_.button, "CLAIM!", C.Green)
			else
				setBtn(row_.button, Format.Time(p.minutes * 60 - elapsed), C.Gray)
			end
		end
	end
end }

builders.Daily = { title = "🎁 Daily Rewards", color = C.Pink, build = function()
	local info = K.label({ Text = "", TextSize = 19, Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, Parent = content })
	local grid = K.new("Frame", { Size = UDim2.new(1, 0, 0, 230), BackgroundTransparency = 1, LayoutOrder = 2, Parent = content }, {
		K.new("UIGridLayout", { CellSize = UDim2.fromOffset(122, 108), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local tiles = {}
	for i, d in Retention.Daily do
		local t = K.new("Frame", { BackgroundColor3 = C.Row, LayoutOrder = i, Parent = grid }, { K.corner(14), K.stroke(C.Gray, 3) })
		K.label({ Text = "Day " .. d.day, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 6), TextXAlignment = Enum.TextXAlignment.Center, Parent = t })
		K.label({ Text = if d.reward.kind == "paint" then "🎨" elseif d.reward.kind == "boost" then "⏱️" else "💵", TextSize = 30, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 32), TextXAlignment = Enum.TextXAlignment.Center, Parent = t })
		K.label({ Text = d.label, TextSize = 14, Size = UDim2.new(1, -8, 0, 30), Position = UDim2.fromOffset(4, 70), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = t })
		local check = K.label({ Text = "✔", TextSize = 40, TextColor3 = C.Green, TextStrokeTransparency = 0, TextStrokeColor3 = C.White, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 3, Parent = t })
		tiles[i] = { frame = t, check = check }
	end
	local claim = K.button({ Size = UDim2.fromOffset(260, 56), Text = "CLAIM", TextSize = 26, LayoutOrder = 3, Parent = content }, function()
		State.Request("ClaimDaily")
	end)
	return function(s)
		local d = s.retention and s.retention.daily
		if not d then return end
		info.Text = if d.canClaim then ("Streak: " .. d.streak .. " days  •  Today's reward is ready!") else ("Streak: " .. d.streak .. " days  •  Come back tomorrow for Day " .. (d.dayIndex % 7 + 1))
		local claimedUpTo = if d.canClaim then d.dayIndex - 1 else d.dayIndex
		for i, t in tiles do
			local isToday = i == d.dayIndex
			t.check.Visible = i <= claimedUpTo
			local st = t.frame:FindFirstChildOfClass("UIStroke")
			st.Color = if isToday and d.canClaim then C.Gold else C.Gray
			t.frame.BackgroundColor3 = if isToday and d.canClaim then Color3.fromRGB(255, 246, 210) else C.Row
		end
		if d.canClaim then
			setBtn(claim, "CLAIM DAY " .. d.dayIndex .. "!", C.Green)
		else
			setBtn(claim, "Next in " .. Format.Time(d.untilNext - (os.clock() - (Panels._syncClock or os.clock()))), C.Gray)
		end
	end
end }

builders.Rebirth = { title = "🔄 Rebirth", color = C.Red, build = function()
	local big = K.label({ Text = "", TextSize = 26, Size = UDim2.new(1, 0, 0, 34), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, Parent = content })
	local desc = K.label({ Text = "", TextSize = 18, Size = UDim2.new(1, 0, 0, 100), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, Parent = content })
	local _, setBar = K.bar({ Size = UDim2.new(1, -40, 0, 22), Color = C.Red, LayoutOrder = 3, Parent = content })
	local amount = K.label({ Text = "", TextSize = 17, Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 4, Parent = content })
	local confirmUntil = 0
	local btn
	btn = K.button({ Size = UDim2.fromOffset(280, 60), Text = "REBIRTH", TextSize = 28, Color = C.Red, LayoutOrder = 5, Parent = content }, function()
		local s = State.Snapshot
		if s.cash < Progression.RebirthCost(s.rebirths) then
			State.ShowToast("Keep mowing! You need " .. Format.Cash(Progression.RebirthCost(s.rebirths)), C.Red)
			return
		end
		if os.clock() < confirmUntil then
			confirmUntil = 0
			local ok = State.Request("Rebirth")
			if ok then Panels.Close() end
		else
			confirmUntil = os.clock() + 4
			btn.Text = "TAP AGAIN TO CONFIRM"
		end
	end)
	return function(s)
		local cost = Progression.RebirthCost(s.rebirths)
		local per = Progression.Rebirth.cashBonusPer
		big.Text = "Rebirths: " .. s.rebirths .. "   •   Bonus: +" .. math.floor(s.rebirths * per * 100) .. "% cash"
		local unlocks = {}
		for _, p in Cosmetics.List do
			if p.unlock.kind == "rebirth" and p.unlock.value == s.rebirths + 1 then table.insert(unlocks, p.name .. " paint") end
		end
		for _, m in Mowers do
			if m.rebirths == s.rebirths + 1 then table.insert(unlocks, m.name) end
		end
		desc.Text = "Rebirth to gain a PERMANENT +" .. math.floor(per * 100) .. "% cash bonus"
			.. (if #unlocks > 0 then " and unlock: " .. table.concat(unlocks, ", ") else "") .. ".\nResets cash, mowers, upgrades and areas. You keep paints, passes and all rebirth bonuses."
		setBar(s.cash / cost)
		amount.Text = Format.Cash(s.cash) .. " / " .. Format.Cash(cost)
		if os.clock() >= confirmUntil then
			setBtn(btn, "REBIRTH", if s.cash >= cost then C.Red else C.Gray)
		end
	end
end }

builders.Paints = { title = "🎨 Mower Paints", color = C.Teal, build = function()
	local grid = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = content }, {
		K.new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 150), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local tiles = {}
	for i, p in Cosmetics.List do
		local t = K.new("Frame", { BackgroundColor3 = C.Row, LayoutOrder = i, Parent = grid }, { K.corner(14) })
		local sw = K.new("Frame", { Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = p.color or Mowers[1].color, Parent = t }, { K.corner(26), K.stroke(p.accent or C.Ink, 4) })
		K.label({ Text = p.name, TextSize = 16, Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 22), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Parent = t })
		local b = K.button({ Size = UDim2.new(1, -16, 0, 50), Position = UDim2.new(0, 8, 1, -56), Text = "", TextSize = 15, Parent = t }, function()
			State.Request("EquipPaint", p.id)
		end)
		tiles[i] = { button = b, swatch = sw }
	end
	local function reqText(p)
		local u = p.unlock
		if u.kind == "rebirth" then return "🔒 Rebirth " .. u.value end
		if u.kind == "daily" then return "🔒 Daily day " .. u.value end
		if u.kind == "quests" then return "🔒 " .. u.value .. " quests" end
		if u.kind == "pass" then return "🔒 " .. Monetization.Passes[u.value].name end
		if u.kind == "product" then return "🔒 Store" end
		return "🔒"
	end
	return function(s)
		for i, p in Cosmetics.List do
			local t = tiles[i]
			if s.paint == p.id then
				setBtn(t.button, "EQUIPPED", C.Gray)
			elseif s.paints[p.id] then
				setBtn(t.button, "EQUIP", C.Blue)
			else
				setBtn(t.button, reqText(p), C.Gray)
			end
		end
	end
end }

local function buy(kind: string, key: string)
	local cfg = if kind == "pass" then Monetization.Passes[key] else Monetization.Products[key]
	if cfg.id ~= 0 then
		if kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, cfg.id)
		else
			MarketplaceService:PromptProductPurchase(player, cfg.id)
		end
	elseif RunService:IsStudio() and Monetization.STUDIO_TEST_GRANTS then
		State.Request("TestGrant", kind, key)
	else
		State.ShowToast("Coming soon!", C.Ink)
	end
end

builders.Store = { title = "💎 Store", color = C.Gold, build = function()
	-- LAWN NUKE banner
	local nuke = Monetization.Products.Nuke
	local nukeFrame = K.new("Frame", { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.fromRGB(40, 20, 20), LayoutOrder = 1, Parent = content }, { K.corner(16), K.stroke(C.Red, 3) })
	K.label({ Text = "☢️ LAWN NUKE", TextSize = 28, TextColor3 = Color3.fromRGB(255, 220, 80), Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -200, 0, 32), Parent = nukeFrame })
	K.label({ Text = nuke.description, TextSize = 14, TextWrapped = true, TextColor3 = C.White, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -200, 0, 48), Parent = nukeFrame })
	K.button({ Size = UDim2.fromOffset(160, 64), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Text = "R$ " .. nuke.robux, TextSize = 24, Color = C.Red, Parent = nukeFrame }, function()
		buy("product", "Nuke")
	end)

	local function productRows(header: string, order: number, keys: { string }, color: Color3)
		section(header, order)
		local rows = {}
		for i, key in keys do
			local p = Monetization.Products[key]
			if p and not p.hidden then
				local r = row(order + i, p.icon, color, function()
					buy("product", key)
				end)
				r.title.Text = p.name
				r.sub.Text = p.description
				rows[key] = r
			end
		end
		return rows
	end

	local starterRows = productRows("⭐ Starter Pack (one-time)", 4, { "StarterPack" }, Color3.fromRGB(255, 110, 60))
	local cashRows = productRows("💵 Cash Packs", 10, { "Cash100K", "Cash500K", "Cash1M", "Cash5M", "Cash10M" }, C.Green)
	local boostRows = productRows("⏱️ Boosts & Paint", 20, { "CashBoost15", "LuckBoost15", "CosmeticBundle" }, C.Blue)

	section("🎟️ Game Passes (forever)", 30)
	local passOrder = { "AutoMow", "DoubleCash", "VIP", "DoubleCutting", "SkinPack" }
	local passRows = {}
	for i, key in passOrder do
		local p = Monetization.Passes[key]
		local r = row(30 + i, p.icon, C.Gold, function()
			if State.Snapshot.passes[key] then return end
			buy("pass", key)
		end)
		r.title.Text = p.name
		r.sub.Text = p.description
		passRows[key] = r
	end

	local tipRows = productRows("💚 Tip Jar (donations)", 40, { "Tip25", "Tip100", "Tip500", "Tip1000" }, C.Pink)
	K.label({ Text = "Everything in Mow A Million can be earned for free. Purchases are optional and help support the game!", TextSize = 14, TextWrapped = true, TextColor3 = Color3.fromRGB(110, 116, 140), Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 99, Parent = content })

	return function(s)
		local studio = RunService:IsStudio() and Monetization.STUDIO_TEST_GRANTS
		for key, r in passRows do
			local p = Monetization.Passes[key]
			if s.passes[key] then
				setBtn(r.button, "OWNED ✔", C.Gray)
			elseif p.id == 0 then
				setBtn(r.button, if studio then "TEST (Studio)" else "Soon", C.Gray)
			else
				setBtn(r.button, "R$ " .. p.robux, C.Green)
			end
		end
		for _, group in { starterRows, cashRows, boostRows, tipRows } do
			for key, r in group do
				local p = Monetization.Products[key]
				if (p.kind == "paint" and s.paints[p.paint]) or (p.kind == "starter" and s.starterPack) then
					setBtn(r.button, "OWNED ✔", C.Gray)
				elseif p.id == 0 then
					setBtn(r.button, if studio then "TEST (Studio)" else "Soon", C.Gray)
				else
					setBtn(r.button, "R$ " .. p.robux, C.Green)
				end
			end
		end
	end
end }

--------------------------------------------------------------------- open / close
function Panels.Open(name: string, keepScroll: boolean?)
	local def = builders[name]
	if not def or not State.Snapshot then return end
	local scroll = content.CanvasPosition
	clear()
	tabsRow.Visible = false
	titleLabel.Text = def.title
	titleBar.BackgroundColor3 = def.color
	titleBar.Cover.BackgroundColor3 = def.color
	current = name
	currentUpdate = def.build()
	content.Position = if tabsRow.Visible then UDim2.new(0, 14, 0, 118) else UDim2.new(0, 14, 0, 70)
	content.Size = if tabsRow.Visible then UDim2.new(1, -28, 1, -130) else UDim2.new(1, -28, 1, -82)
	if currentUpdate then currentUpdate(State.Snapshot) end
	if not frame.Visible then
		frame.Visible = true
		frameScale.Scale = 0.6
		TweenService:Create(frameScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		content.CanvasPosition = Vector2.zero
	elseif keepScroll then
		content.CanvasPosition = scroll
	else
		content.CanvasPosition = Vector2.zero
	end
end

function Panels.Close()
	frame.Visible = false
	current = nil
	currentUpdate = nil
end

function Panels.Toggle(name: string)
	if current == name then
		Panels.Close()
	else
		Panels.Open(name)
	end
end

function Panels.Current(): string?
	return current
end

function Panels.Init(gui: ScreenGui)
	frame = K.new("Frame", {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(560, 420), BackgroundColor3 = C.Panel, Visible = false, ZIndex = 5, Parent = gui,
	}, { K.corner(22), K.stroke(C.Ink, 4) })
	frameScale = K.new("UIScale", { Parent = frame })
	titleBar = K.new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.Orange, Parent = frame }, { K.corner(22) })
	K.new("Frame", { Name = "Cover", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -22), BackgroundColor3 = C.Orange, BorderSizePixel = 0, Parent = titleBar })
	titleLabel = K.label({ Text = "", TextSize = 30, TextColor3 = C.White, TextStrokeTransparency = 0.3, Position = UDim2.fromOffset(20, 4), Size = UDim2.new(1, -90, 0, 40), Parent = titleBar })
	K.button({ Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Text = "X", TextSize = 26, Color = C.Red, Parent = frame }, function()
		Panels.Close()
	end)
	tabsRow = K.new("Frame", { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.fromOffset(14, 66), BackgroundTransparency = 1, Visible = false, Parent = frame }, {
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	content = K.new("ScrollingFrame", {
		Name = "Content", Position = UDim2.new(0, 14, 0, 70), Size = UDim2.new(1, -28, 1, -82),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Gray,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = frame,
	}, {
		K.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		K.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }),
	})

	State.Changed:Connect(function(s)
		Panels._syncClock = os.clock()
		if currentUpdate then currentUpdate(s) end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if currentUpdate and State.Snapshot and (current == "Quests" or current == "Daily") then
				currentUpdate(State.Snapshot)
			end
			-- The market panel belongs to the market stall: close it when you walk away.
			if current == "Market" then
				local anchor = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Plaza")
					and workspace.World.Plaza:FindFirstChild("Market") and workspace.World.Plaza.Market:FindFirstChild("Anchor")
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if anchor and root and (root.Position - anchor.Position).Magnitude > 35 then
					Panels.Close()
				end
			end
		end
	end)
end

return Panels
