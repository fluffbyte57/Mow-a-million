-- MOW A MILLION :: world-space feedback (cash popups, golden bursts)
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Format = require(State.Root.Shared.Format)

local Effects = {}

local POPUP_WINDOW = 0.28
local acc = 0
local accPos: Vector3? = nil
local windowOpen = false
local lastCoin = 0

local function popup(text: string, pos: Vector3, color: Color3, size: number, rise: number)
	local att = Instance.new("Attachment")
	att.WorldPosition = pos
	att.Parent = workspace.Terrain
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 60)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	bb.Adornee = att
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.TextColor3 = color
	t.TextSize = size
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(30, 60, 20)
	t.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = t
	bb.Parent = att
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(bb, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 3 + rise, 0) }):Play()
	task.delay(0.5, function()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(att, 1)
end

function Effects.CashPopup(amount: number, pos: Vector3?)
	acc += amount
	accPos = pos or accPos
	if windowOpen then return end
	windowOpen = true
	task.delay(POPUP_WINDOW, function()
		windowOpen = false
		if accPos and acc > 0 then
			local jitter = Vector3.new(math.random(-15, 15) / 10, 0, math.random(-15, 15) / 10)
			popup("🎒 +" .. Format.Cash(acc), accPos + jitter, Color3.fromRGB(140, 255, 120), 30, 3.5)
		end
		acc = 0
		if os.clock() - lastCoin > 0.18 then
			lastCoin = os.clock()
			Sound.Play("Coin", 0.22, 0.95 + math.random() * 0.2)
		end
	end)
end

function Effects.Golden(pos: Vector3, amount: number)
	popup("✨ GOLDEN +" .. Format.Cash(amount), pos, Color3.fromRGB(255, 215, 60), 34, 5)
	Sound.Play("Coin", 0.45, 1.35)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Color = ColorSequence.new(Color3.fromRGB(255, 230, 80), Color3.fromRGB(255, 170, 30))
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Acceleration = Vector3.new(0, -20, 0)
	e.Parent = p
	e:Emit(25)
	Debris:AddItem(p, 1.5)
end

return Effects
