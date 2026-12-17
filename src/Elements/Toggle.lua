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

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Toggle = {
		Value = Config.Default or false,
		Callback = Config.Callback or function(Value) end,
		Type = "Toggle",
	}

	local ToggleFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -72, 0, 0)
	ToggleFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Toggle.Frame = ToggleFrame.Frame
	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor
	Creator.AttachOrderMethods(Toggle, ToggleFrame.Frame)

	local Hovering = false

	-- Crisp 16x16 thumb inside a clean, borderless 44x24 pill track (stationary pill, subtle in-place thumb plump on hover)
	local ToggleCircle = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 4, 0.5, 0),
		BackgroundColor3 = Color3.fromRGB(220, 220, 232),
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "ToggleSlider",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local ToggleSlider = New("Frame", {
		Size = UDim2.fromOffset(44, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Parent = ToggleFrame.Frame,
		BackgroundTransparency = 0,
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		ToggleCircle,
	})

	local function GetActiveAccent()
		return SectionAccent or Creator.GetThemeProperty("Accent")
	end

	-- Keep ToggleSlider 100% stationary; only plump the thumb in-place (anchored to its active edge) on hover!
	local function UpdateThumbVisual(UseSmooth)
		local targetW = Hovering and 19 or 16
		local targetX = Toggle.Value and (40 - targetW) or 4
		local ease = UseSmooth and Creator.Motion.Smooth or Creator.Motion.Fast

		Creator.Tween(ToggleCircle, {
			Position = UDim2.new(0, targetX, 0.5, 0),
			Size = UDim2.fromOffset(targetW, 16),
		}, ease)
	end

	Creator.AddSignal(ToggleFrame.Frame.MouseEnter, function()
		Hovering = true
		UpdateThumbVisual(false)
	end)

	Creator.AddSignal(ToggleFrame.Frame.MouseLeave, function()
		Hovering = false
		UpdateThumbVisual(true)
	end)

	function Toggle:OnChanged(Func)
		Toggle.Changed = Func
		Func(Toggle.Value)
	end

	function Toggle:SetValue(Value)
		Value = not not Value
		Toggle.Value = Value

		local activeAccent = GetActiveAccent()
		local targetBg = Toggle.Value and activeAccent or Creator.GetThemeProperty("SliderRail")
		local targetCircle = Creator.GetThemeProperty(Toggle.Value and "ToggleToggled" or "ToggleSlider")

		if SectionAccent and Toggle.Value then
			if Creator.Registry[ToggleSlider] then Creator.Registry[ToggleSlider].Properties.BackgroundColor3 = nil end
		else
			if Creator.Registry[ToggleSlider] then
				Creator.Registry[ToggleSlider].Properties.BackgroundColor3 = Toggle.Value and "Accent" or "SliderRail"
			end
		end
		if Creator.Registry[ToggleCircle] then
			Creator.Registry[ToggleCircle].Properties.BackgroundColor3 = Toggle.Value and "ToggleToggled" or "ToggleSlider"
		end

		local targetW = Hovering and 19 or 16
		local targetX = Toggle.Value and (40 - targetW) or 4
		local ease = TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		Creator.Tween(ToggleCircle, {
			Position = UDim2.new(0, targetX, 0.5, 0),
			Size = UDim2.fromOffset(targetW, 16),
			BackgroundColor3 = targetCircle,
		}, ease)
		Creator.Tween(ToggleSlider, {
			BackgroundColor3 = targetBg,
		}, ease)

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
