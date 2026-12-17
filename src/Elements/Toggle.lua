local TweenService = game:GetService("TweenService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Toggle"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Toggle - Missing Title")

	local Toggle = {
		Value = Config.Default or false,
		Callback = Config.Callback or function(Value) end,
		Type = "Toggle",
	}

	local ToggleFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
	})
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -72, 0, 0)
	ToggleFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor

	local ToggleCircle = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 4, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		ThemeTag = {
			BackgroundColor3 = "ToggleSlider",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local ToggleBorder = New("UIStroke", {
		Transparency = 0,
		Thickness = 1.8,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		ThemeTag = {
			Color = "ToggleSlider",
		},
	})

	local ToggleSlider = New("Frame", {
		Size = UDim2.fromOffset(44, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Parent = ToggleFrame.Frame,
		BackgroundTransparency = 0.92,
		ThemeTag = {
			BackgroundColor3 = "ToggleSlider",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		ToggleBorder,
		ToggleCircle,
	})

	function Toggle:OnChanged(Func)
		Toggle.Changed = Func
		Func(Toggle.Value)
	end

	function Toggle:SetValue(Value)
		Value = not not Value
		Toggle.Value = Value

		Creator.OverrideTag(ToggleSlider, { BackgroundColor3 = Toggle.Value and "Accent" or "ToggleSlider" })
		Creator.OverrideTag(ToggleBorder, { Color = "ToggleSlider" })
		Creator.OverrideTag(ToggleCircle, { BackgroundColor3 = Toggle.Value and "ToggleToggled" or "ToggleSlider" })

		local circlePos = Toggle.Value and 23 or 4
		local circleSize = Toggle.Value and 17 or 16
		TweenService:Create(
			ToggleCircle,
			TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0, circlePos, 0.5, 0), Size = UDim2.fromOffset(circleSize, circleSize) }
		):Play()
		TweenService:Create(
			ToggleSlider,
			TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ BackgroundTransparency = Toggle.Value and 0 or 0.92 }
		):Play()
		TweenService:Create(
			ToggleBorder,
			TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ Transparency = 0 }
		):Play()

		Library:SafeCallback(Toggle.Callback, Toggle.Value)
		Library:SafeCallback(Toggle.Changed, Toggle.Value)
	end

	function Toggle:Destroy()
		ToggleFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Creator.AddSignal(ToggleFrame.Frame.MouseButton1Click, function()
		Toggle:SetValue(not Toggle.Value)
	end)

	Toggle:SetValue(Toggle.Value)

	Library.Options[Idx] = Toggle
	return Toggle
end

return Element
