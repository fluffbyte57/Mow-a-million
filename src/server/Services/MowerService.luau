-- MOW A MILLION :: MowerService
-- Builds the equipped mower from parts, welds it in front of the character,
-- and applies walk speed + VIP tag.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local MowerModel = require(Root.Shared.MowerModel)

local MowerService = {}
local G

function MowerService.Init(g)
	G = g
end

function MowerService.Build(character: Model, mowerId: number, paintId: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local old = character:FindFirstChild("Mower")
	if old then old:Destroy() end
	local groundY = if hum.RigType == Enum.HumanoidRigType.R15 then -(hum.HipHeight + root.Size.Y / 2) else -3
	local model = MowerModel.Build(mowerId, paintId, root.CFrame, groundY)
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
