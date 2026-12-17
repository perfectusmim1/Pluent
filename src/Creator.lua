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

Creator.FontFamily = "rbxasset://fonts/families/BuilderSans.json"

function Creator.Font(Weight, Style)
	return Font.new(
		Creator.FontFamily,
		Weight or Enum.FontWeight.SemiBold,
		Style or Enum.FontStyle.Normal
	)
end

Creator.Typography = {
	Display = { Font = Enum.Font.BuilderSansBold, Size = 36 },
	Headline = { Font = Enum.Font.BuilderSansBold, Size = 24 },
	Title = { Font = Enum.Font.BuilderSansBold, Size = 16, Weight = Enum.FontWeight.SemiBold },
	Label = { Font = Enum.Font.BuilderSansMedium, Size = 14, Weight = Enum.FontWeight.SemiBold },
	Body = { Font = Enum.Font.BuilderSans, Size = 14 },
}

-- Perfectus animation curves (zero text-jitter Exponential/Quint Out)
Creator.Motion = {
	Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Snappy = TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Spring = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Entrance = TweenInfo.new(0.30, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Exit = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

function Creator.IsReducedMotion()
	local ok, lib = pcall(require, Root)
	return ok and type(lib) == "table" and lib.ReducedMotion == true
end

function Creator.Tween(Object, Properties, InfoOrDuration, Style, Direction)
	if not Object then
		return nil
	end
	if Creator.IsReducedMotion() then
		for prop, val in next, Properties do
			pcall(function()
				Object[prop] = val
			end)
		end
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

function Creator.GetLuminance(Color)
	if typeof(Color) ~= "Color3" then
		return 0
	end
	return 0.299 * Color.R + 0.587 * Color.G + 0.114 * Color.B
end

function Creator.IsLightTheme()
	local bg = Creator.GetThemeProperty("ContentBackground")
	return Creator.GetLuminance(bg) > 0.55
end

function Creator.MixColor(A, B, Alpha)
	if typeof(A) ~= "Color3" then return B end
	if typeof(B) ~= "Color3" then return A end
	Alpha = math.clamp(Alpha or 0.5, 0, 1)
	return Color3.new(
		A.R + (B.R - A.R) * Alpha,
		A.G + (B.G - A.G) * Alpha,
		A.B + (B.B - A.B) * Alpha
	)
end

-- HSV-preserving vibrancy/brightness adjustment (brightens a color in its own hue without washing it out to white!)
function Creator.BoostColor(Color, SatMult, ValMult)
	if typeof(Color) ~= "Color3" then
		return Color
	end
	local h, s, v = Color3.toHSV(Color)
	s = math.clamp(s * (SatMult or 1), 0, 1)
	v = math.clamp(v * (ValMult or 1), 0, 1)
	return Color3.fromHSV(h, s, v)
end

-- Dynamic container ordering (supports Before, After, Index, LayoutOrder, MoveBefore, MoveAfter, SetOrder)
Creator.OrderStep = 100
Creator._ContainerOrders = setmetatable({}, { __mode = "k" })

function Creator.ResolveOrderTarget(Target)
	if typeof(Target) == "Instance" then
		return Target
	elseif type(Target) == "table" then
		return Target.Root or Target.Frame or Target._OrderFrame
	end
	return nil
end

function Creator.GetOrderedChildren(Container)
	local List = {}
	if not Container then
		return List
	end
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" then
			table.insert(List, Child)
		end
	end
	table.sort(List, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return tostring(a) < tostring(b)
	end)
	return List
end

function Creator.ReindexContainer(Container, OrderedList)
	local List = OrderedList or Creator.GetOrderedChildren(Container)
	for i, Child in ipairs(List) do
		Child.LayoutOrder = i * Creator.OrderStep
	end
	Creator._ContainerOrders[Container] = #List * Creator.OrderStep
	return List
end

function Creator.ApplyOrder(Container, GuiObject, Config)
	if not Container or not GuiObject then
		return
	end
	Config = type(Config) == "table" and Config or {}

	-- Explicit numeric LayoutOrder takes priority if no relational placement was requested
	if type(Config.LayoutOrder) == "number" and Config.Before == nil and Config.After == nil and Config.Index == nil then
		GuiObject.LayoutOrder = Config.LayoutOrder
		local currentMax = Creator._ContainerOrders[Container] or 0
		if Config.LayoutOrder > currentMax then
			Creator._ContainerOrders[Container] = Config.LayoutOrder
		end
		return
	end

	-- Collect existing ordered siblings excluding GuiObject
	local Siblings = {}
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child ~= GuiObject and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" then
			table.insert(Siblings, Child)
		end
	end
	table.sort(Siblings, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return tostring(a) < tostring(b)
	end)

	local InsertPos = #Siblings + 1

	if Config.Before ~= nil then
		local TargetGui = Creator.ResolveOrderTarget(Config.Before)
		if TargetGui then
			for i, Sib in ipairs(Siblings) do
				if Sib == TargetGui then
					InsertPos = i
					break
				end
			end
		end
	elseif Config.After ~= nil then
		local TargetGui = Creator.ResolveOrderTarget(Config.After)
		if TargetGui then
			for i, Sib in ipairs(Siblings) do
				if Sib == TargetGui then
					InsertPos = i + 1
					break
				end
			end
		end
	elseif type(Config.Index) == "number" then
		InsertPos = math.clamp(math.floor(Config.Index), 1, #Siblings + 1)
	end

	table.insert(Siblings, InsertPos, GuiObject)
	Creator.ReindexContainer(Container, Siblings)
end

function Creator.AttachOrderMethods(Obj, GuiObject)
	if type(Obj) ~= "table" or not GuiObject then
		return Obj
	end
	Obj._OrderFrame = GuiObject

	if not Obj.MoveBefore then
		function Obj:MoveBefore(Target)
			if GuiObject and GuiObject.Parent then
				Creator.ApplyOrder(GuiObject.Parent, GuiObject, { Before = Target })
			end
			return Obj
		end
	end
	if not Obj.MoveAfter then
		function Obj:MoveAfter(Target)
			if GuiObject and GuiObject.Parent then
				Creator.ApplyOrder(GuiObject.Parent, GuiObject, { After = Target })
			end
			return Obj
		end
	end
	if not Obj.SetOrder then
		function Obj:SetOrder(OrderOrIndex, IsIndex)
			if GuiObject and GuiObject.Parent then
				if IsIndex then
					Creator.ApplyOrder(GuiObject.Parent, GuiObject, { Index = OrderOrIndex })
				else
					GuiObject.LayoutOrder = OrderOrIndex
				end
			end
			return Obj
		end
	end
	if not Obj.GetOrder then
		function Obj:GetOrder()
			return GuiObject and GuiObject.LayoutOrder or 0
		end
	end
	if not Obj.SetVisible then
		function Obj:SetVisible(Visible)
			if GuiObject then
				GuiObject.Visible = not not Visible
			end
			return Obj
		end
	end
	return Obj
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

-- Zero-jitter tactile press feedback (no UIScale on text-bearing controls!)
function Creator.AttachPressable(Button, Options)
	Options = Options or {}
	local Stroke = Options.Stroke or Button:FindFirstChildOfClass("UIStroke")
	local BaseStrokeTrans = Options.BaseStrokeTransparency or (Stroke and Stroke.Transparency) or 0.45
	local HoverStrokeTrans = Options.HoverStrokeTransparency or math.max(0.15, BaseStrokeTrans - 0.25)

	local parentCorner = Button:FindFirstChildOfClass("UICorner")
	local cornerRadius = parentCorner and parentCorner.CornerRadius or UDim.new(0, 10)

	local PressOverlay = Button:FindFirstChild("_PressOverlay")
	if not PressOverlay then
		PressOverlay = Creator.New("Frame", {
			Name = "_PressOverlay",
			Parent = Button,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 90,
		}, {
			Creator.New("UICorner", { CornerRadius = cornerRadius }),
		})
		Creator.AddThemeObject(PressOverlay, { BackgroundColor3 = "Hover" })
	end

	local Hovering = false

	Creator.AddSignal(Button.MouseEnter, function()
		Hovering = true
		Creator.Tween(PressOverlay, { BackgroundTransparency = 0.96 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = HoverStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(Button.MouseLeave, function()
		Hovering = false
		Creator.Tween(PressOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = BaseStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(Button.MouseButton1Down, function()
		Creator.Tween(PressOverlay, { BackgroundTransparency = 0.90 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = 0.78 }, Creator.Motion.Fast)
		end
	end)

	Creator.AddSignal(Button.MouseButton1Up, function()
		Creator.Tween(PressOverlay, { BackgroundTransparency = Hovering and 0.96 or 1 }, Creator.Motion.Smooth)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = Hovering and HoverStrokeTrans or BaseStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	return PressOverlay
end

-- Disabled white click flash so controls use clean tonal press depth instead
function Creator.CreateRipple(Button)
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

	-- Fallbacks for structural & Perfectus surface tokens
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
	elseif Property == "TooltipBackground" then
		return ThemeTable.DropdownHolder or ThemeTable.Dialog or Color3.fromRGB(26, 26, 33)
	elseif Property == "TooltipBorder" then
		return ThemeTable.DropdownBorder or ThemeTable.ElementBorder or Color3.fromRGB(70, 70, 84)
	elseif Property == "TooltipText" then
		return ThemeTable.Text or Color3.fromRGB(246, 246, 250)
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
