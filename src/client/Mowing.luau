-- MOW A MILLION :: client grass rendering + mowing detection
-- Each player sees their own lawn. Cells are plain anchored parts with no
-- collision/query/touch/shadows; cuts are batched to the server ~8x a second.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local State = require(script.Parent.State)
local Sound = require(script.Parent.Sound)
local Effects = require(script.Parent.Effects)

local Root = State.Root
local Areas = require(Root.Config.Areas)
local Grid = require(Root.Shared.Grid)

local player = Players.LocalPlayer
local GROUND_TOP = 0.55
local CUT_HEIGHT = 0.22
local FLUSH_INTERVAL = 0.12
local DETECT_INTERVAL = 1 / 30

local Mowing = {}
Mowing.CellsCutThisSession = 0
Mowing.CurrentArea = nil :: number?

type AreaState = { parts: { Part }, cutAt: { [number]: number }, queue: { { idx: number, t: number } }, qHead: number, built: boolean }
local areaStates: { [number]: AreaState } = {}

local folder = Instance.new("Folder")
folder.Name = "LocalGrass"
folder.Parent = workspace

local regrowInfo = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local cutInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLOWER_CHANCE = 0.035
local FLOWER_COLORS = {
	Color3.fromRGB(255, 95, 130), Color3.fromRGB(255, 225, 70), Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(185, 130, 255), Color3.fromRGB(255, 160, 70), Color3.fromRGB(110, 190, 255),
}

-- Stable per-cell pseudo random in [0, 1).
local function hash(areaId: number, idx: number, salt: number?): number
	local v = math.sin(idx * 12.9898 + areaId * 78.233 + (salt or 0) * 37.719) * 43758.5453
	return v - math.floor(v)
end

-- Lawn stripes follow the direction you mow, like a real striped lawn.
local currentShade = 0

local function uncutMaterial(areaId: number): Enum.Material
	return if areaId == 5 then Enum.Material.Glass else Enum.Material.Grass
end

local function grassHeight(areaId: number, idx: number): number
	local a = Areas[areaId]
	local x, z = Grid.CellCenter(areaId, idx)
	return a.grassHeight * (0.85 + 0.3 * (math.noise(x * 0.31, z * 0.27, areaId) + 0.5))
end

local function uncutColor(areaId: number, idx: number): Color3
	local a = Areas[areaId]
	local x, z = Grid.CellCenter(areaId, idx)
	local n = math.clamp(math.noise(x * 0.045, z * 0.045, areaId * 3.1) + 0.5, 0, 1)
	local base = a.grassA:Lerp(a.grassB, n)
	-- small per-cell jitter so neighbouring tufts read as separate clumps
	local j = (hash(areaId, idx) - 0.5) * 0.14
	return if j > 0 then base:Lerp(Color3.new(1, 1, 0.85), j) else base:Lerp(Color3.new(0, 0.08, 0), -j)
end

local function cutColor(areaId: number, idx: number, shade: number): Color3
	local a = Areas[areaId]
	local base = if shade == 0 then a.cutA else a.cutB
	local j = (hash(areaId, idx, 2) - 0.5) * 0.05
	return if j > 0 then base:Lerp(Color3.new(1, 1, 1), j) else base:Lerp(Color3.new(0, 0, 0), -j)
end

local function flowerOffset(areaId: number, idx: number, h: number): CFrame
	local x, z = Grid.CellCenter(areaId, idx)
	local g = Grid.Info(areaId)
	local ox = (hash(areaId, idx, 5) - 0.5) * g.cell * 0.5
	local oz = (hash(areaId, idx, 6) - 0.5) * g.cell * 0.5
	return CFrame.new(x + ox, GROUND_TOP + h + 0.2, z + oz)
end

local function uncutCFrame(areaId: number, idx: number, h: number): CFrame
	local x, z = Grid.CellCenter(areaId, idx)
	return CFrame.new(x, GROUND_TOP + h / 2, z)
end

local function buildArea(areaId: number)
	local st = areaStates[areaId]
	if st and st.built then return end
	st = { parts = {}, flowers = {}, cutAt = {}, queue = {}, qHead = 1, built = false }
	areaStates[areaId] = st
	local g = Grid.Info(areaId)
	local sub = Instance.new("Folder")
	sub.Name = "Area" .. areaId
	local chunk = Instance.new("Folder")
	for idx = 0, g.count - 1 do
		local h = grassHeight(areaId, idx)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = uncutMaterial(areaId)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(g.cell, h, g.cell)
		p.CFrame = uncutCFrame(areaId, idx, h)
		p.Color = uncutColor(areaId, idx)
		p.Parent = chunk
		st.parts[idx] = p
		if hash(areaId, idx, 9) < FLOWER_CHANCE then
			local f = Instance.new("Part")
			f.Shape = Enum.PartType.Ball
			f.Anchored = true
			f.CanCollide = false
			f.CanQuery = false
			f.CanTouch = false
			f.CastShadow = false
			f.Material = if areaId == 5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			f.Size = Vector3.new(0.8, 0.8, 0.8)
			f.Color = FLOWER_COLORS[1 + math.floor(hash(areaId, idx, 3) * #FLOWER_COLORS)]
			f.CFrame = flowerOffset(areaId, idx, h)
			f.Parent = chunk
			st.flowers[idx] = f
		end
		if idx % 250 == 249 then
			for _, c in chunk:GetChildren() do c.Parent = sub end
			if not sub.Parent then sub.Parent = folder end
			task.wait()
		end
	end
	for _, c in chunk:GetChildren() do c.Parent = sub end
	sub.Parent = folder
	st.built = true
end

local pending: { [number]: { number } } = {}
local emitThisFrame = 0
-- Cells cut since the last server snapshot, so a full bag stops mowing right away.
local cutSinceSync = 0
State.Changed:Connect(function()
	cutSinceSync = 0
end)

local function cutCell(areaId: number, idx: number)
	local st = areaStates[areaId]
	local p = st.parts[idx]
	if not p then return end
	local now = os.clock()
	st.cutAt[idx] = now
	local g = Grid.Info(areaId)
	local x, z = Grid.CellCenter(areaId, idx)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = cutColor(areaId, idx, currentShade)
	TweenService:Create(p, cutInfo, { Size = Vector3.new(g.cell, CUT_HEIGHT, g.cell), CFrame = CFrame.new(x, GROUND_TOP + CUT_HEIGHT / 2, z) }):Play()
	local flower = st.flowers[idx]
	if flower then
		flower.Transparency = 1
	end
	table.insert(st.queue, { idx = idx, t = now + Areas[areaId].regen + 0.3 })
	local list = pending[areaId]
	if not list then
		list = {}
		pending[areaId] = list
	end
	table.insert(list, idx)
	emitThisFrame += 1
	cutSinceSync += 1
	Mowing.CellsCutThisSession += 1
end

local function regrow(areaId: number, idx: number)
	local st = areaStates[areaId]
	local p = st.parts[idx]
	st.cutAt[idx] = nil
	if not p then return end
	local g = Grid.Info(areaId)
	local h = grassHeight(areaId, idx)
	p.Color = uncutColor(areaId, idx)
	p.Material = uncutMaterial(areaId)
	TweenService:Create(p, regrowInfo, { Size = Vector3.new(g.cell, h, g.cell), CFrame = uncutCFrame(areaId, idx, h) }):Play()
	local flower = st.flowers[idx]
	if flower then
		task.delay(0.35, function()
			if not st.cutAt[idx] then flower.Transparency = 0 end
		end)
	end
end

-- Visuals that follow the mower
local ring = Instance.new("Part")
ring.Name = "CutRadius"
ring.Shape = Enum.PartType.Cylinder
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.CastShadow = false
ring.Material = Enum.Material.SmoothPlastic
ring.Color = Color3.fromRGB(255, 255, 255)
ring.Transparency = 0.78
ring.Size = Vector3.new(0.05, 6, 6)
ring.Parent = workspace

local emitterPart = Instance.new("Part")
emitterPart.Name = "ClippingEmitter"
emitterPart.Anchored = true
emitterPart.CanCollide = false
emitterPart.CanQuery = false
emitterPart.CanTouch = false
emitterPart.Transparency = 1
emitterPart.Size = Vector3.new(2, 0.2, 2)
emitterPart.Parent = workspace

local clippings = Instance.new("ParticleEmitter")
clippings.Rate = 0
clippings.Lifetime = NumberRange.new(0.35, 0.75)
clippings.Speed = NumberRange.new(10, 18)
clippings.SpreadAngle = Vector2.new(55, 55)
clippings.Acceleration = Vector3.new(0, -45, 0)
clippings.Drag = 2
clippings.RotSpeed = NumberRange.new(-300, 300)
clippings.Rotation = NumberRange.new(0, 360)
clippings.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.15) })
clippings.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
clippings.Color = ColorSequence.new(Color3.fromRGB(110, 210, 80), Color3.fromRGB(60, 160, 50))
clippings.LightEmission = 0.1
clippings.EmissionDirection = Enum.NormalId.Top
clippings.Parent = emitterPart

local engine = nil :: AudioPlayer?

function Mowing.GetMowerPosition(): Vector3?
	local char = player.Character
	if not char then return nil end
	local mower = char:FindFirstChild("Mower")
	local deck = mower and mower.PrimaryPart
	if deck then return deck.Position end
	local root = char:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

function Mowing.IsCut(areaId: number, idx: number): boolean
	local st = areaStates[areaId]
	return st ~= nil and st.cutAt[idx] ~= nil
end

function Mowing.Start()
	-- Build starter backyard first, then the rest in the background.
	task.spawn(function()
		for id in Areas do
			buildArea(id)
		end
	end)

	engine = Sound.Loop("Engine")

	local detectAcc, flushAcc = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		-- regrow queues
		for areaId, st in areaStates do
			local q = st.queue
			while st.qHead <= #q and q[st.qHead].t <= now do
				local e = q[st.qHead]
				q[st.qHead] = nil :: any
				st.qHead += 1
				if st.cutAt[e.idx] and now - st.cutAt[e.idx] >= Areas[areaId].regen then
					regrow(areaId, e.idx)
				end
			end
			if st.qHead > 2000 then
				-- compact
				local nq = {}
				for i = st.qHead, #q do table.insert(nq, q[i]) end
				st.queue = nq
				st.qHead = 1
			end
		end

		local snap = State.Snapshot
		local pos = Mowing.GetMowerPosition()
		if not snap or not pos then
			ring.Transparency = 1
			return
		end
		local radius = snap.stats.radius

		detectAcc += dt
		if detectAcc >= DETECT_INTERVAL then
			detectAcc = 0
			emitThisFrame = 0
			-- stripe shade from the dominant direction of travel
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				local v = hrp.AssemblyLinearVelocity
				if math.abs(v.X) > 2 or math.abs(v.Z) > 2 then
					if math.abs(v.Z) >= math.abs(v.X) then
						currentShade = if v.Z > 0 then 0 else 1
					else
						currentShade = if v.X > 0 then 0 else 1
					end
				end
			end
			local areaId = Grid.AreaAt(pos.X, pos.Z, radius)
			Mowing.CurrentArea = areaId
			if areaId and areaId <= snap.unlockedArea then
				local st = areaStates[areaId]
				if st and st.built then
					local bag = snap.bag
					local room = if bag then bag.capacity - bag.count - cutSinceSync else math.huge
					Grid.ForEachInRadius(areaId, pos.X, pos.Z, radius, function(idx)
						if room > 0 and not st.cutAt[idx] then
							room -= 1
							cutCell(areaId, idx)
						end
					end)
				end
			end
			if emitThisFrame > 0 then
				emitterPart.CFrame = CFrame.new(pos.X, GROUND_TOP + 0.3, pos.Z)
				clippings.Color = ColorSequence.new(Areas[areaId].grassA, Areas[areaId].grassB)
				clippings:Emit(math.min(14, 2 + emitThisFrame * 2))
			end
		end

		flushAcc += dt
		if flushAcc >= FLUSH_INTERVAL then
			flushAcc = 0
			for areaId, list in pending do
				if #list > 0 then
					State.Remotes.Cut:FireServer(areaId, list)
				end
			end
			table.clear(pending)
		end

		-- radius ring + engine
		ring.Transparency = 0.8
		ring.Size = Vector3.new(0.05, radius * 2, radius * 2)
		ring.CFrame = CFrame.new(pos.X, GROUND_TOP + 0.05, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
		if engine then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local moving = root and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 2
			local targetVol = moving and 0.18 or 0.06
			engine.Volume += (targetVol - engine.Volume) * math.min(1, dt * 4)
			engine.PlaybackSpeed = 0.9 + (snap.equippedMower - 1) * 0.04 + (moving and 0.15 or 0)
		end
	end)

	State.Remotes.CutResult.OnClientEvent:Connect(function(areaId, earned, golden, perCell)
		local pos = Mowing.GetMowerPosition()
		Effects.CashPopup(earned, pos)
		if golden and #golden > 0 then
			for _, idx in golden do
				local x, z = Grid.CellCenter(areaId, idx)
				Effects.Golden(Vector3.new(x, GROUND_TOP + 1, z), perCell * 10)
			end
		end
	end)
end

return Mowing
