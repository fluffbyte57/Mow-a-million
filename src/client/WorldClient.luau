-- MOW A MILLION :: per-player gates + ambient world animation
local RunService = game:GetService("RunService")

local State = require(script.Parent.State)
local Areas = require(State.Root.Config.Areas)
local Format = require(State.Root.Shared.Format)

local WorldClient = {}

local function updateGates(snap)
	local gates = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Gates")
	if not gates then return end
	for _, gate in gates:GetChildren() do
		local id = gate:GetAttribute("AreaId")
		local area = Areas[id]
		if area then
			local unlocked = id <= snap.unlockedArea
			local barrier = gate:FindFirstChild("Barrier")
			if barrier then
				barrier.CanCollide = not unlocked
				barrier.Transparency = unlocked and 1 or 0.2
			end
			local promptPart = gate:FindFirstChild("PromptPart")
			local prompt = promptPart and promptPart:FindFirstChild("UnlockPrompt")
			if prompt then
				prompt.Enabled = not unlocked and id == snap.unlockedArea + 1
				prompt.ObjectText = area.name
				prompt.ActionText = "Unlock for " .. Format.Cash(area.price)
			end
			local sign = gate:FindFirstChild("Sign")
			if sign then
				for _, sg in sign:GetChildren() do
					local label = sg:FindFirstChild("Label")
					if label then
						label.Text = if unlocked then area.name else ("🔒 " .. area.name .. "  " .. Format.Cash(area.price))
					end
				end
			end
		end
	end
end

function WorldClient.Start()
	State.Changed:Connect(updateGates)
	if State.Snapshot then updateGates(State.Snapshot) end

	local gates = workspace:WaitForChild("World"):WaitForChild("Gates")
	for _, gate in gates:GetChildren() do
		local prompt = gate:FindFirstChild("UnlockPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function()
				State.Request("UnlockArea", gate:GetAttribute("AreaId"))
			end)
		end
	end

	-- Ambient animation: windmill blades + floating holo cubes.
	local decor = workspace.World:WaitForChild("Decor")
	local spinners = {}
	local windmill = decor:FindFirstChild("Windmill", true)
	local hub = windmill and windmill:FindFirstChild("BladeHub")
	if hub then
		for _, b in windmill:GetChildren() do
			if b.Name == "Blade" then
				table.insert(spinners, { part = b, pivot = hub.CFrame, offset = hub.CFrame:ToObjectSpace(b.CFrame), axis = "windmill" })
			end
		end
	end
	local cubes = {}
	for _, d in decor:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Spin") then
			table.insert(cubes, { part = d, base = d.CFrame, phase = math.random() * 6 })
		end
	end
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		for _, s in spinners do
			s.part.CFrame = s.pivot * CFrame.Angles(t * 0.8, 0, 0) * s.offset
		end
		for _, c in cubes do
			c.part.CFrame = c.base * CFrame.new(0, math.sin(t + c.phase) * 1.5, 0) * CFrame.Angles(t * 0.6, t * 0.9, 0)
		end
	end)
end

return WorldClient
