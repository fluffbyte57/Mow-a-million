-- MOW A MILLION :: SellService
-- Walk onto a sell pad (Workspace.World.SellStations) to turn the grass in
-- your bag into cash.
local Players = game:GetService("Players")

local Sell = {}
local G
local lastSell: { [Player]: number } = {}

function Sell.Init(g)
	G = g
end

function Sell.SellBag(player: Player): number
	local data = G.Data.Get(player)
	if not data or data.bag.count <= 0 then return 0 end
	local amount = math.floor(data.bag.value)
	local count = data.bag.count
	data.bag.count = 0
	data.bag.value = 0
	G.Economy.AddCash(player, amount)
	G.Remotes.Effect:FireClient(player, "Sold", amount, count)
	G.Analytics.Economy(player, "Source", amount, "Gameplay", "SellGrass")
	return amount
end

-- A physical sign on a post next to the pad (readable from both sides).
local function addSign(pad: BasePart)
	local station = pad.Parent
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = station
		return p
	end
	local base = pad.CFrame * CFrame.new(0, 0, 4.2)
	for _, dx in { -3.6, 3.6 } do
		part("SignPost", Vector3.new(0.5, 8.5, 0.5), base * CFrame.new(dx, 4.25, 0), Color3.fromRGB(120, 85, 55), Enum.Material.Wood)
	end
	local board = part("SignBoard", Vector3.new(8, 2.6, 0.4), base * CFrame.new(0, 8, 0), Color3.fromRGB(255, 205, 60), Enum.Material.SmoothPlastic)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Name = "SellSign"
		sg.Face = face
		sg.LightInfluence = 0
		sg.CanvasSize = Vector2.new(400, 150)
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(60, 160, 80)
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.3
		label.Text = "💰 SELL GRASS"
		label.Parent = sg
		sg.Parent = board
	end
end

local function hookPad(pad: BasePart)
	addSign(pad)
	pad.Touched:Connect(function(hit)
		local char = hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then return end
		local now = os.clock()
		if now - (lastSell[player] or 0) < 0.75 then return end
		lastSell[player] = now
		Sell.SellBag(player)
	end)
end

function Sell.Start()
	local stations = workspace:WaitForChild("World"):WaitForChild("SellStations")
	for _, d in stations:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("SellPad") then
			hookPad(d)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		lastSell[p] = nil
	end)
end

return Sell
