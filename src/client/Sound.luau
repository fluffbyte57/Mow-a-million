-- MOW A MILLION :: 2D UI/game sounds via the Audio API (AudioPlayer -> Wire -> AudioDeviceOutput)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Progression = require(ReplicatedStorage:WaitForChild("MowAMillion").Config.Progression)

local Sound = {}

local folder = Instance.new("Folder")
folder.Name = "MowAMillionAudio"
folder.Parent = SoundService

local output = Instance.new("AudioDeviceOutput")
output.Parent = folder

local pools: { [string]: { players: { AudioPlayer }, i: number } } = {}

local function newPlayer(asset: string): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = asset
	p.Parent = folder
	local w = Instance.new("Wire")
	w.SourceInstance = p
	w.TargetInstance = output
	w.Parent = p
	return p
end

function Sound.Play(name: string, volume: number?, speed: number?)
	local asset = Progression.Sounds[name]
	if not asset or asset == "" then return end
	local pool = pools[name]
	if not pool then
		pool = { players = {}, i = 0 }
		for _ = 1, 4 do
			table.insert(pool.players, newPlayer(asset))
		end
		pools[name] = pool
	end
	pool.i = pool.i % #pool.players + 1
	local p = pool.players[pool.i]
	p.Volume = volume or 0.5
	p.PlaybackSpeed = speed or 1
	p.TimePosition = 0
	p:Play()
end

-- Looping engine sound; returns the player so callers can adjust volume/speed.
function Sound.Loop(name: string): AudioPlayer?
	local asset = Progression.Sounds[name]
	if not asset or asset == "" then return nil end
	local p = newPlayer(asset)
	p.Looping = true
	p.Volume = 0
	p:Play()
	return p
end

return Sound
