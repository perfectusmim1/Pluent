local Root = script.Parent
local Themes = require(Root.Themes)
local Flipper = require(Root.Packages.Flipper)
local TweenService = game:GetService("TweenService")

local Creator = {
	Registry = {},
	Signals = {},
	TransparencyMotors = {},
	DefaultProperties = {
		ScreenGui = {
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		},
		Frame = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
		ScrollingFrame = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ScrollBarImageColor3 = Color3.new(0, 0, 0),
		},
		TextLabel = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			TextSize = 16,
		},
		TextButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 16,
		},
		TextBox = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ClearTextOnFocus = false,
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 16,
		},
		ImageLabel = {
			BackgroundTransparency = 1,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
		ImageButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
		},
		CanvasGroup = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
	},
}

Creator.Typography = {
	Display = { Font = Enum.Font.Roboto, Size = 36 },
	Headline = { Font = Enum.Font.Roboto, Size = 24 },
	Title = { Font = Enum.Font.Roboto, Size = 16, Weight = Enum.FontWeight.Medium },
	Label = { Font = Enum.Font.Roboto, Size = 14, Weight = Enum.FontWeight.Medium },
	Body = { Font = Enum.Font.Roboto, Size = 14 },
}

-- Web-inspired animation curves (PasteBlox cubic-bezier(.22, 1, .36, 1) & spring feel)
Creator.Motion = {
	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Snappy = TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Spring = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Entrance = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Exit = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
}

function Creator.Tween(Object, Properties, InfoOrDuration, Style, Direction)
	if not Object then
		return nil
	end
	local Info
	if typeof(InfoOrDuration) == "TweenInfo" then
		Info = InfoOrDuration
	elseif type(InfoOrDuration) == "number" then
		Info = TweenInfo.new(
			InfoOrDuration,
			Style or Enum.EasingStyle.Quint,
			Direction or Enum.EasingDirection.Out
		)
	else
		Info = Creator.Motion.Smooth
	end
	local Tween = TweenService:Create(Object, Info, Properties)
	Tween:Play()
	return Tween
end

function Creator.ResolveColor(Color)
	if typeof(Color) == "Color3" then
		return Color
	elseif type(Color) == "string" then
		local cleaned = Color:gsub("^#", "")
		if #cleaned == 6 then
			local ok, parsed = pcall(Color3.fromHex, cleaned)
			if ok and typeof(parsed) == "Color3" then
				return parsed
			end
		end
	elseif type(Color) == "table" and Color[1] and Color[2] and Color[3] then
		return Color3.fromRGB(Color[1], Color[2], Color[3])
	end
	return nil
end

function Creator.ApplyCustomColor(Object, Property, CustomColor, FallbackThemeTag)
	if not Object then
		return
	end
	local Resolved = Creator.ResolveColor(CustomColor)
	if Resolved then
		Object[Property] = Resolved
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
	elseif FallbackThemeTag then
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = FallbackThemeTag
			Object[Property] = Creator.GetThemeProperty(FallbackThemeTag)
		else
			Creator.AddThemeObject(Object, { [Property] = FallbackThemeTag })
		end
	end
end

function Creator.AttachPressable(Button, Options)
	Options = Options or {}
	local PressScale = Options.PressScale or 0.975
	local HoverScale = Options.HoverScale or 1
	local ScaleObj = Button:FindFirstChildOfClass("UIScale")
	if not ScaleObj then
		ScaleObj = Instance.new("UIScale")
		ScaleObj.Scale = 1
		ScaleObj.Parent = Button
	end

	local Hovering = false
	local Pressing = false

	Creator.AddSignal(Button.MouseEnter, function()
		Hovering = true
		if not Pressing and HoverScale ~= 1 then
			Creator.Tween(ScaleObj, { Scale = HoverScale }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(Button.MouseLeave, function()
		Hovering = false
		Pressing = false
		Creator.Tween(ScaleObj, { Scale = 1 }, Creator.Motion.Smooth)
	end)

	Creator.AddSignal(Button.MouseButton1Down, function()
		Pressing = true
		Creator.Tween(ScaleObj, { Scale = PressScale }, Creator.Motion.Fast)
	end)

	Creator.AddSignal(Button.MouseButton1Up, function()
		Pressing = false
		Creator.Tween(ScaleObj, { Scale = Hovering and HoverScale or 1 }, Creator.Motion.Spring)
	end)

	return ScaleObj
end

function Creator.CreateRipple(Button)
	Creator.AddSignal(Button.MouseButton1Down, function()
		local parentCorner = Button:FindFirstChildOfClass("UICorner")
		local cornerRadius = parentCorner and parentCorner.CornerRadius or UDim.new(0, 10)

		local Overlay = Creator.New("Frame", {
			Name = "ClickIndicator",
			Parent = Button,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.96, 0.92),
			BackgroundTransparency = 0.86,
			ZIndex = 100,
		})
		Creator.New("UICorner", { CornerRadius = cornerRadius, Parent = Overlay })
		Creator.AddThemeObject(Overlay, { BackgroundColor3 = "Hover" })

		local Tween = TweenService:Create(
			Overlay,
			TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
			}
		)
		Tween:Play()

		Tween.Completed:Connect(function()
			Creator.Registry[Overlay] = nil
			Overlay:Destroy()
		end)
	end)
end

local function ApplyCustomProps(Object, Props)
	if Props and Props.ThemeTag then
		Creator.AddThemeObject(Object, Props.ThemeTag)
	end
end

function Creator.AddSignal(Signal, Function)
	local Conn = Signal:Connect(Function)
	table.insert(Creator.Signals, Conn)
	return Conn
end

function Creator.Disconnect()
	for Idx = #Creator.Signals, 1, -1 do
		local Connection = table.remove(Creator.Signals, Idx)
		pcall(function()
			Connection:Disconnect()
		end)
	end

	for Idx = #Creator.TransparencyMotors, 1, -1 do
		table.remove(Creator.TransparencyMotors, Idx)
	end
end

function Creator.GetThemeProperty(Property)
	local ThemeTable = Themes[require(Root).Theme] or Themes["Dark"]
	if ThemeTable[Property] ~= nil then
		return ThemeTable[Property]
	end

	-- Fallbacks for structural & PasteBlox-inspired surface tokens
	if Property == "SidebarBackground" then
		return ThemeTable.DialogHolder or ThemeTable.AcrylicMain
	elseif Property == "ContentBackground" then
		return ThemeTable.AcrylicMain or ThemeTable.Dialog
	elseif Property == "SelectedTabBackground" then
		return ThemeTable.Dialog
	elseif Property == "SelectedTabText" then
		return ThemeTable.Accent or ThemeTable.Text
	elseif Property == "SubTabBackground" then
		return ThemeTable.SidebarBackground or ThemeTable.DialogHolder or ThemeTable.AcrylicMain
	elseif Property == "SubTabActive" then
		return ThemeTable.DialogButton or ThemeTable.Dialog or ThemeTable.Accent
	elseif Property == "SubTabBorder" then
		return ThemeTable.ElementBorder or ThemeTable.TitleBarLine
	elseif Property == "ButtonSurface" then
		return ThemeTable.DialogButton or ThemeTable.Element
	elseif Property == "ButtonHover" then
		return ThemeTable.Hover or Color3.fromRGB(255, 255, 255)
	elseif Property == "Success" then
		return Color3.fromRGB(52, 211, 153)
	elseif Property == "Danger" then
		return Color3.fromRGB(248, 113, 113)
	elseif Property == "Warning" then
		return Color3.fromRGB(245, 184, 61)
	end

	return Themes["Dark"][Property]
end

function Creator.UpdateTheme()
	for Instance, Object in next, Creator.Registry do
		if Instance and Instance.Parent ~= nil then
			for Property, ColorIdx in next, Object.Properties do
				if type(ColorIdx) == "function" then
					pcall(ColorIdx, Creator.GetThemeProperty)
				else
					pcall(function()
						Instance[Property] = Creator.GetThemeProperty(ColorIdx)
					end)
				end
			end
		end
	end

	for _, Motor in next, Creator.TransparencyMotors do
		Motor:setGoal(Flipper.Instant.new(Creator.GetThemeProperty("ElementTransparency")))
	end
end

local function ApplyThemeToObject(Object, Properties)
	for Property, ColorIdx in next, Properties do
		if type(ColorIdx) == "function" then
			ColorIdx(Creator.GetThemeProperty)
		else
			Object[Property] = Creator.GetThemeProperty(ColorIdx)
		end
	end
end

function Creator.AddThemeObject(Object, Properties)
	local Data = {
		Object = Object,
		Properties = Properties,
	}

	Creator.Registry[Object] = Data
	ApplyThemeToObject(Object, Properties)
	return Object
end

function Creator.OverrideTag(Object, Properties)
	if not Creator.Registry[Object] then
		Creator.Registry[Object] = { Object = Object, Properties = {} }
	end
	Creator.Registry[Object].Properties = Properties
	for Property, ColorIdx in next, Properties do
		if type(ColorIdx) == "function" then
			ColorIdx(Creator.GetThemeProperty)
		else
			Object[Property] = Creator.GetThemeProperty(ColorIdx)
		end
	end
end

function Creator.New(Name, Properties, Children)
	local Object = Instance.new(Name)

	-- Default properties
	for PropName, Value in next, Creator.DefaultProperties[Name] or {} do
		Object[PropName] = Value
	end

	-- Properties
	for PropName, Value in next, Properties or {} do
		if PropName ~= "ThemeTag" then
			Object[PropName] = Value
		end
	end

	-- Children
	for _, Child in next, Children or {} do
		Child.Parent = Object
	end

	ApplyCustomProps(Object, Properties)
	return Object
end

function Creator.SpringMotor(Initial, Instance, Prop, IgnoreDialogCheck, ResetOnThemeChange, SpringOptions)
	IgnoreDialogCheck = IgnoreDialogCheck or false
	ResetOnThemeChange = ResetOnThemeChange or false
	SpringOptions = SpringOptions or { frequency = 9, dampingRatio = 0.88 }
	local Motor = Flipper.SingleMotor.new(Initial)
	Motor:onStep(function(value)
		Instance[Prop] = value
	end)

	if ResetOnThemeChange then
		table.insert(Creator.TransparencyMotors, Motor)
		Instance.Destroying:Connect(function()
			for i = #Creator.TransparencyMotors, 1, -1 do
				if Creator.TransparencyMotors[i] == Motor then
					table.remove(Creator.TransparencyMotors, i)
					break
				end
			end
		end)
	end

	local function SetValue(Value, Ignore)
		Ignore = Ignore or false
		if not IgnoreDialogCheck then
			if not Ignore then
				if Prop == "BackgroundTransparency" and require(Root).DialogOpen then
					return
				end
			end
		end
		Motor:setGoal(Flipper.Spring.new(Value, SpringOptions))
	end

	return Motor, SetValue
end

return Creator
