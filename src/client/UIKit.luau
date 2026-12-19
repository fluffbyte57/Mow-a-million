-- MOW A MILLION :: tiny UI toolkit (consistent look everywhere)
local TweenService = game:GetService("TweenService")

local Sound = require(script.Parent.Sound)

local K = {}

K.Font = Enum.Font.FredokaOne
K.Colors = {
	Ink = Color3.fromRGB(38, 42, 64),
	Panel = Color3.fromRGB(255, 255, 255),
	Row = Color3.fromRGB(242, 246, 250),
	Green = Color3.fromRGB(76, 200, 96),
	GreenDark = Color3.fromRGB(40, 140, 60),
	Blue = Color3.fromRGB(70, 160, 255),
	Orange = Color3.fromRGB(255, 160, 50),
	Purple = Color3.fromRGB(150, 100, 240),
	Pink = Color3.fromRGB(255, 100, 170),
	Red = Color3.fromRGB(240, 80, 80),
	Teal = Color3.fromRGB(40, 200, 190),
	Gold = Color3.fromRGB(255, 200, 50),
	Gray = Color3.fromRGB(170, 176, 190),
	White = Color3.fromRGB(255, 255, 255),
}

function K.new(class: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(class)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function K.corner(r: number?)
	return K.new("UICorner", { CornerRadius = UDim.new(0, r or 14) })
end

function K.stroke(color: Color3?, thickness: number?)
	return K.new("UIStroke", { Color = color or K.Colors.Ink, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function K.pad(p: number)
	return K.new("UIPadding", { PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p), PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p) })
end

function K.label(props)
	local base = {
		BackgroundTransparency = 1,
		Font = K.Font,
		TextColor3 = K.Colors.Ink,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in props do base[k] = v end
	return K.new("TextLabel", base)
end

local function darken(c: Color3, f: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), f)
end
K.darken = darken

-- Chunky button with press bounce + click sound. Returns the TextButton.
function K.button(props, onClick: (() -> ())?)
	local color = props.Color or K.Colors.Green
	local btn = K.new("TextButton", {
		Name = props.Name or "Button",
		Size = props.Size or UDim2.fromOffset(120, 44),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Font = K.Font,
		Text = props.Text or "",
		TextSize = props.TextSize or 22,
		TextColor3 = K.Colors.White,
		TextStrokeTransparency = 0.6,
		TextWrapped = true,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = props.ZIndex or 1,
		Parent = props.Parent,
	}, { K.corner(props.Corner or 12), K.stroke(darken(color, 0.35), 3) })
	local scale = K.new("UIScale", { Parent = btn })
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	local function release()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	btn.MouseButton1Up:Connect(release)
	btn.MouseLeave:Connect(release)
	if onClick then
		btn.Activated:Connect(function()
			Sound.Play("Click", 0.4)
			onClick()
		end)
	end
	return btn
end

function K.setButtonColor(btn: TextButton, color: Color3)
	if btn.BackgroundColor3 ~= color then
		btn.BackgroundColor3 = color
		local s = btn:FindFirstChildOfClass("UIStroke")
		if s then s.Color = darken(color, 0.35) end
	end
end

-- Progress bar: returns frame and a setter(fraction).
function K.bar(props)
	local frame = K.new("Frame", {
		Size = props.Size or UDim2.new(1, 0, 0, 14),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = Color3.fromRGB(215, 222, 232),
		LayoutOrder = props.LayoutOrder or 0,
		Parent = props.Parent,
	}, { K.corner(8) })
	local fill = K.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = props.Color or K.Colors.Green,
		Parent = frame,
	}, { K.corner(8) })
	local function set(f: number)
		f = math.clamp(f, 0, 1)
		fill.Visible = f > 0.001
		TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.max(f, 0.04), 1) }):Play()
	end
	return frame, set, fill
end

return K
