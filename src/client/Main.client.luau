-- MOW A MILLION :: client entry point
local State = require(script.Parent.State)
local HUD = require(script.Parent.HUD)
local Panels = require(script.Parent.Panels)
local Mowing = require(script.Parent.Mowing)
local WorldClient = require(script.Parent.WorldClient)
local AutoMow = require(script.Parent.AutoMow)

Panels.Init(HUD.Gui)
Mowing.Start()
WorldClient.Start()
AutoMow.Start()

-- Ask for the first snapshot (retry until the server has loaded our data).
task.spawn(function()
	while not State.Snapshot do
		State.Request("Hello")
		task.wait(1)
	end
end)

if not State.Snapshot then
	State.Changed:Wait()
end
HUD.Start()
