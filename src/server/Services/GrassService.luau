-- MOW A MILLION :: GrassService
-- Grass is rendered per-player on the client (everyone gets their own lawn).
-- The client reports cut cell indices; the server validates position, regrow
-- timers and cut rate before paying out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Areas = require(Root.Config.Areas)
local Mowers = require(Root.Config.Mowers)
local Progression = require(Root.Config.Progression)
local Grid = require(Root.Shared.Grid)

local MAX_BATCH = 400
local REGEN_SLACK = 0.75

local GrassService = {}
local G

type State = { cut: { [number]: { [number]: number } }, tokens: number, last: number }
local states: { [Player]: State } = {}

local rng = Random.new()
local lastFullNotice: { [Player]: number } = {}

local function notifyFull(player: Player)
	local now = os.clock()
	if now - (lastFullNotice[player] or 0) > 4 then
		lastFullNotice[player] = now
		G.Remotes.Effect:FireClient(player, "BagFull")
	end
end

function GrassService.Init(g)
	G = g
end

local function getState(player: Player): State
	local s = states[player]
	if not s then
		s = { cut = {}, tokens = 50, last = os.clock() }
		states[player] = s
	end
	return s
end

function GrassService.ResetPlayer(player: Player)
	states[player] = nil
end

local function onCut(player: Player, areaId: any, indices: any)
	if typeof(areaId) ~= "number" or typeof(indices) ~= "table" then return end
	areaId = math.floor(areaId)
	local area = Areas[areaId]
	if not area then return end
	local data = G.Data.Get(player)
	if not data or areaId > data.unlockedArea then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local capacity = Progression.BagCapacity(data.upgrades.bag or 0)
	local remaining = capacity - data.bag.count
	if remaining <= 0 then
		notifyFull(player)
		return
	end

	local stats = G.Economy.ComputeStats(player)
	local grid = Grid.Info(areaId)
	local state = getState(player)

	-- Token bucket: refills at a generous multiple of the theoretical cut rate.
	local now = os.clock()
	local cs = grid.cell
	local capacity = math.pi * stats.radius * stats.radius / (cs * cs) * 2 + 30
	local refill = (2 * stats.radius * stats.speed) / (cs * cs) * 2 + 10
	state.tokens = math.min(capacity, state.tokens + (now - state.last) * refill)
	state.last = now

	local mower = Mowers[data.equippedMower] or Mowers[1]
	local pos = root.Position
	local tolerance = stats.radius + cs * 0.75 + 4 * mower.scale + 3 + stats.speed * 0.4
	local tol2 = tolerance * tolerance

	local cutTimes = state.cut[areaId]
	if not cutTimes then
		cutTimes = {}
		state.cut[areaId] = cutTimes
	end

	local accepted = 0
	local golden = {}
	local count = 0
	for _, idx in indices do
		count += 1
		if count > MAX_BATCH or state.tokens < 1 or accepted >= remaining then break end
		if typeof(idx) == "number" and idx == math.floor(idx) and idx >= 0 and idx < grid.count then
			local last = cutTimes[idx]
			if not last or now - last >= area.regen - REGEN_SLACK then
				local cx, cz = Grid.CellCenter(areaId, idx)
				local dx, dz = cx - pos.X, cz - pos.Z
				if dx * dx + dz * dz <= tol2 then
					cutTimes[idx] = now
					state.tokens -= 1
					accepted += 1
					if rng:NextNumber() < stats.luck then
						table.insert(golden, idx)
					end
				end
			end
		end
	end
	if accepted == 0 then return end

	local perCell = area.value * stats.cashMult
	local earned = perCell * (accepted + #golden * (Progression.Golden.mult - 1))
	local grass = accepted * stats.grassPerCell

	data.grass += grass
	data.goldenTotal += #golden
	-- Mowed grass goes into the bag; it becomes cash at a sell pad.
	data.bag.count += accepted
	data.bag.value += earned
	G.Economy.UpdateLeaderstats(player)
	G.Economy.MarkDirty(player)
	if data.bag.count >= capacity then
		notifyFull(player)
	end
	G.Retention.Progress(player, "grass", grass)
	if #golden > 0 then
		G.Retention.Progress(player, "golden", #golden)
	end
	G.Retention.VisitArea(player, areaId)
	G.Retention.AddServerGrass(grass)

	G.Remotes.CutResult:FireClient(player, areaId, earned, golden, perCell)
end

function GrassService.Start()
	G.Remotes.Cut.OnServerEvent:Connect(onCut)
	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
		lastFullNotice[p] = nil
	end)
end

return GrassService
