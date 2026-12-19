-- MOW A MILLION :: Auto-Mow (game pass). Walks the character across the
-- current field in a back-and-forth pattern. Moving yourself turns it off.
local Players = game:GetService("Players")

local State = require(script.Parent.State)
local Grid = require(State.Root.Shared.Grid)

local player = Players.LocalPlayer

local AutoMow = {}
AutoMow.Enabled = false
local runId = 0

local function currentArea(): number?
	local s = State.Snapshot
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not s or not root then return nil end
	local id = Grid.AreaAt(root.Position.X, root.Position.Z, 12)
	if id and id <= s.unlockedArea then return id end
	return s.unlockedArea
end

local function bagFull(): boolean
	local s = State.Snapshot
	return s ~= nil and s.bag ~= nil and s.bag.count >= s.bag.capacity
end

-- Walk to this area's sell pad, wait for the sale, then come back.
local function sellTrip(hum: Humanoid, root: BasePart, areaId: number, myId: number)
	local stations = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("SellStations")
	local station = stations and stations:FindFirstChild("Station" .. areaId)
	local pad = station and station:FindFirstChild("Pad") :: BasePart?
	if not pad then return end
	local back = root.Position
	local t0 = os.clock()
	hum:MoveTo(pad.Position)
	while AutoMow.Enabled and runId == myId and os.clock() - t0 < 25 do
		if not bagFull() then break end
		if os.clock() - t0 > 0.5 and root.AssemblyLinearVelocity.Magnitude < 0.5 then
			hum:MoveTo(pad.Position)
		end
		task.wait(0.2)
	end
	if AutoMow.Enabled and runId == myId then
		hum:MoveTo(back)
		hum.MoveToFinished:Wait()
	end
end

local function run(myId: number)
	while AutoMow.Enabled and runId == myId do
		local s = State.Snapshot
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local areaId = currentArea()
		if not s or not hum or not root or not areaId or hum.Health <= 0 then
			task.wait(0.5)
			continue
		end
		local g = Grid.Info(areaId)
		local step = math.max(3, s.stats.radius * 1.5)
		local margin = math.min(s.stats.radius * 0.6, 4)
		local x0, x1 = g.minX + margin, g.minX + g.cols * g.cell - margin
		local z0, z1 = g.minZ + margin, g.minZ + g.rows * g.cell - margin
		local leftToRight = true
		local z = z1
		while z >= z0 and AutoMow.Enabled and runId == myId do
			local tx = leftToRight and x1 or x0
			local sx = leftToRight and x0 or x1
			for _, target in { Vector3.new(sx, root.Position.Y, z), Vector3.new(tx, root.Position.Y, z) } do
				if not (AutoMow.Enabled and runId == myId) then break end
				if bagFull() then
					sellTrip(hum, root, areaId, myId)
				end
				hum:MoveTo(target)
				local t0 = os.clock()
				while AutoMow.Enabled and runId == myId and os.clock() - t0 < 20 do
					local p = root.Position
					if Vector3.new(p.X - target.X, 0, p.Z - target.Z).Magnitude < 2 then break end
					if bagFull() then
						sellTrip(hum, root, areaId, myId)
						hum:MoveTo(target)
					end
					if os.clock() - t0 > 0.5 and root.AssemblyLinearVelocity.Magnitude < 0.5 then
						hum:MoveTo(target) -- MoveTo times out after 8s; nudge it
					end
					task.wait(0.1)
				end
			end
			leftToRight = not leftToRight
			z -= step
		end
	end
end

function AutoMow.SetEnabled(on: boolean)
	local s = State.Snapshot
	if on and not (s and s.passes.AutoMow) then
		State.ShowToast("Auto-Mow is a game pass in the 💎 Store", Color3.fromRGB(60, 60, 80))
		return
	end
	AutoMow.Enabled = on
	runId += 1
	if on then
		task.spawn(run, runId)
	else
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root then hum:MoveTo(root.Position) end
	end
	State.ShowToast(on and "🤖 Auto-Mow ON" or "🤖 Auto-Mow OFF", Color3.fromRGB(60, 60, 80))
end

function AutoMow.Toggle()
	AutoMow.SetEnabled(not AutoMow.Enabled)
end

function AutoMow.Start()
	player.CharacterAdded:Connect(function()
		if AutoMow.Enabled then
			runId += 1
			task.delay(1, function()
				if AutoMow.Enabled then task.spawn(run, runId) end
			end)
		end
	end)
end

return AutoMow
