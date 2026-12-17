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
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -70, 0, 0)
	ToggleFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor

	-- Crisp, constant-size 16x16 thumb inside a smooth 44x24 pill track
	local ToggleCircle = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 4, 0.5, 0),
		BackgroundColor3 = Color3.fromRGB(220, 220, 230),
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
		Transparency = 0.3,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		ThemeTag = {
			Color = "InElementBorder",
		},
	})

	local ToggleSlider = New("Frame", {
		Size = UDim2.fromOffset(44, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Parent = ToggleFrame.Frame,
		BackgroundTransparency = 0,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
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

		local targetBg = Creator.GetThemeProperty(Toggle.Value and "Accent" or "SliderRail")
		local targetBorder = Creator.GetThemeProperty(Toggle.Value and "Accent" or "InElementBorder")
		local targetCircle = Creator.GetThemeProperty(Toggle.Value and "ToggleToggled" or "ToggleSlider")

		Creator.Registry[ToggleSlider].Properties.BackgroundColor3 = Toggle.Value and "Accent" or "SliderRail"
		Creator.Registry[ToggleBorder].Properties.Color = Toggle.Value and "Accent" or "InElementBorder"
		Creator.Registry[ToggleCircle].Properties.BackgroundColor3 = Toggle.Value and "ToggleToggled" or "ToggleSlider"

		local circlePos = Toggle.Value and 24 or 4
		local ease = TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		TweenService:Create(ToggleCircle, ease, {
			Position = UDim2.new(0, circlePos, 0.5, 0),
			BackgroundColor3 = targetCircle,
		}):Play()
		TweenService:Create(ToggleSlider, ease, {
			BackgroundColor3 = targetBg,
		}):Play()
		TweenService:Create(ToggleBorder, ease, {
			Color = targetBorder,
			Transparency = Toggle.Value and 0.45 or 0.25,
		}):Play()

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
