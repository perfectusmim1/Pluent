local UserInputService = game:GetService("UserInputService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Slider"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Slider - Missing Title.")
	assert(Config.Default, "Slider - Missing default value.")
	assert(Config.Min, "Slider - Missing minimum value.")
	assert(Config.Max, "Slider - Missing maximum value.")
	assert(Config.Rounding, "Slider - Missing rounding value.")

	local Slider = {
		Value = nil,
		Min = Config.Min,
		Max = Config.Max,
		Rounding = Config.Rounding,
		Callback = Config.Callback or function(Value) end,
		Type = "Slider",
	}

	local Dragging = false

	local IsInRow = (self.Type == "Row")
	local RailMaxWidth = IsInRow and 90 or 150

	local SliderFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
	})
	SliderFrame.LabelHolder.Size = UDim2.new(1, -(RailMaxWidth + 46), 0, 0)
	SliderFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Slider.SetTitle = SliderFrame.SetTitle
	Slider.SetDesc = SliderFrame.SetDesc
	Slider.SetTitleColor = SliderFrame.SetTitleColor
	Slider.SetDescColor = SliderFrame.SetDescColor

	local SoccerBallLabel = New("ImageLabel", {
		Image = "rbxassetid://4642432897",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
	})

	local SliderDot = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		New("UIStroke", {
			Thickness = 2,
			Transparency = 0.55,
			ThemeTag = { Color = "ContentBackground" },
		}),
		SoccerBallLabel,
	})

	Creator.AddThemeObject(SliderDot, {
		BackgroundColor3 = function(GetTheme)
			local isBrasil = (Library.Theme == "Brasil")
			SoccerBallLabel.Visible = isBrasil
			SliderDot.BackgroundTransparency = isBrasil and 1 or 0
			SliderDot.Size = isBrasil and UDim2.fromOffset(22, 22) or UDim2.fromOffset(14, 14)
			SliderDot.BackgroundColor3 = GetTheme("Accent")
		end,
	})

	local SliderHitbox = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, 0, 1, 20),
		Position = UDim2.fromOffset(0, -10),
		AutoButtonColor = false,
	})

	local SliderRail = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
	}, {
		SliderDot,
		SliderHitbox,
	})

	local SliderFill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local SliderDisplay = New("TextBox", {
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Value",
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 100, 0, 14),
		Position = UDim2.new(0, -4, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		ClearTextOnFocus = false,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	local SliderInner = New("Frame", {
		Size = UDim2.new(1, 0, 0, 4),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundTransparency = 0,
		Parent = SliderFrame.Frame,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		New("UISizeConstraint", {
			MaxSize = Vector2.new(RailMaxWidth, math.huge),
		}),
		SliderDisplay,
		SliderFill,
		SliderRail,
	})

	Creator.AddSignal(SliderHitbox.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			if Library.Theme ~= "Brasil" then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
			local SizeScale =
				math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
			Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
		end
	end)

	Creator.AddSignal(SliderDot.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			if Library.Theme ~= "Brasil" then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			if Dragging then
				Dragging = false
				if Library.Theme ~= "Brasil" then
					Creator.Tween(SliderDot, { Size = UDim2.fromOffset(14, 14) }, Creator.Motion.Smooth)
				end
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputChanged, function(Input)
		if
			Dragging
			and (
				Input.UserInputType == Enum.UserInputType.MouseMovement
				or Input.UserInputType == Enum.UserInputType.Touch
			)
		then
			local SizeScale =
				math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
			Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
		end
	end)

	Creator.AddSignal(SliderDisplay.FocusLost, function(Enter)
		local Number = tonumber(SliderDisplay.Text)
		if Number then
			Slider:SetValue(Number)
		else
			Slider:SetValue(Slider.Value)
		end
	end)

	function Slider:OnChanged(Func)
		Slider.Changed = Func
		Func(Slider.Value)
	end

	function Slider:SetValue(Value)
		self.Value = Library:Round(math.clamp(Value, Slider.Min, Slider.Max), Slider.Rounding)
		
		local percent = (Slider.Max ~= Slider.Min) and ((self.Value - Slider.Min) / (Slider.Max - Slider.Min)) or 0
		Creator.Tween(SliderDot, {
			Position = UDim2.new(percent, 0, 0.5, 0),
		}, Creator.Motion.Fast)
		Creator.Tween(SliderFill, {
			Size = UDim2.fromScale(percent, 1),
		}, Creator.Motion.Fast)
		SliderDisplay.Text = tostring(self.Value)

		SoccerBallLabel.Rotation = percent * 360 * 3

		Library:SafeCallback(Slider.Callback, self.Value)
		Library:SafeCallback(Slider.Changed, self.Value)
	end

	function Slider:Destroy()
		SliderFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Slider:SetValue(Config.Default)

	Library.Options[Idx] = Slider
	return Slider
end

return Element
