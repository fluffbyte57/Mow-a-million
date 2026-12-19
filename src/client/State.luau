-- MOW A MILLION :: client state (latest server snapshot + helpers)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Root = ReplicatedStorage:WaitForChild("MowAMillion")
local Remotes = Root:WaitForChild("Remotes")

local State = {}
State.Snapshot = nil :: any
State.Remotes = Remotes
State.Root = Root
State.TimeOffset = 0 -- serverTime - os.time()

local changed = Instance.new("BindableEvent")
State.Changed = changed.Event

local toast = Instance.new("BindableEvent")
State.Toast = toast.Event

function State.ServerNow(): number
	return os.time() + State.TimeOffset
end

function State.ShowToast(text: string, color: Color3?)
	if text and text ~= "" then
		toast:Fire(text, color)
	end
end

-- Calls a server action; shows the server's message as a toast.
function State.Request(action: string, a: any?, b: any?): (boolean, string)
	local ok, success, msg = pcall(function()
		return Remotes.Request:InvokeServer(action, a, b)
	end)
	if not ok then
		return false, "Connection problem"
	end
	if msg and msg ~= "" then
		State.ShowToast(msg, success and Color3.fromRGB(90, 200, 90) or Color3.fromRGB(235, 90, 90))
	end
	return success, msg
end

Remotes:WaitForChild("Sync").OnClientEvent:Connect(function(snap)
	State.Snapshot = snap
	State.TimeOffset = snap.serverTime - os.time()
	changed:Fire(snap)
end)

return State
