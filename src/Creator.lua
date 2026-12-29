-- Core UI engine: Theme binding & animated transitions, tactile primitives (Sheen, Depth, Roller,
-- Expander, Hint, Drag, Maid), typography, and dynamic positional ordering. Zero TweenService.

local UserInputService = game:GetService("UserInputService")

local _getThreadId = typeof(getthreadidentity) == "function" and getthreadidentity or nil
local _setThreadId = typeof(setthreadidentity) == "function" and setthreadidentity or nil
local _execIdentity = (function()
	if _getThreadId then
		local ok, id = pcall(_getThreadId)
		if ok and type(id) == "number" and id >= 2 then
			return id
		end
	end
	return 8
end)()

local function restoreIdentity()
	if _setThreadId then
		pcall(_setThreadId, _execIdentity)
	end
end

local Root = script.Parent
local Themes = require(Root.Themes)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local Creator = {
	Registry = {},
	Watchers = {},
	Signals = {},
	TransparencyMotors = {},
	Scale = 1,
	Motion = Motion,
	Overlay = Overlay,
}

Creator.TruncateMode = (pcall(function()
	return Enum.TextTruncate.SplitWord
end) and Enum.TextTruncate.SplitWord) or Enum.TextTruncate.AtEnd

-- Touch & hover detection (cached once via PreferredInput listener — zero per-hover pcall closures!)
local okPref, prefInput = pcall(function()
	return UserInputService.PreferredInput
end)
local isTouchPreferred = if okPref
	then prefInput == Enum.PreferredInput.Touch
	else (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
Creator.Touch = isTouchPreferred

if okPref then
	pcall(function()
		local conn = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			local ok, p = pcall(function()
				return UserInputService.PreferredInput
			end)
			if ok then
				isTouchPreferred = (p == Enum.PreferredInput.Touch)
				Creator.Touch = isTouchPreferred
			end
		end)
		table.insert(Creator.Signals, conn)
	end)
end

function Creator.CanHover()
	if isTouchPreferred then
		return false
	end
	return UserInputService.MouseEnabled
end

local function setObjectProp(obj, prop, val)
	obj[prop] = val
end

-- Typography: sharp BuilderSans across clear weights + RobotoMono for numbers, keybinds, and code.
Creator.FontFamily = "rbxasset://fonts/families/BuilderSans.json"

local FontCache = {}
function Creator.Font(Weight, Style)
	Weight = Weight or Enum.FontWeight.Regular
	Style = Style or Enum.FontStyle.Normal
	local key = tostring(Weight) .. "_" .. tostring(Style)
	if not FontCache[key] then
		local ok, f = pcall(Font.new, Creator.FontFamily, Weight, Style)
		FontCache[key] = ok and f or Font.fromEnum(Enum.Font.SourceSans)
	end
	return FontCache[key]
end

local okMono, monoFont = pcall(Font.fromEnum, Enum.Font.RobotoMono)
if not okMono then
	local okInc, incFont = pcall(Font.new, "rbxasset://fonts/families/Inconsolata.json", Enum.FontWeight.Regular)
	monoFont = okInc and incFont or Font.fromEnum(Enum.Font.Code)
end
Creator.MonoFont = monoFont

local MonoFontCache = {}
function Creator.Mono(Weight)
	Weight = Weight or Enum.FontWeight.Regular
	if Weight == Enum.FontWeight.Regular then
		return Creator.MonoFont
	end
	local key = tostring(Weight)
	if not MonoFontCache[key] then
		local ok, f = pcall(Font.new, "rbxasset://fonts/families/RobotoMono.json", Weight)
		if not ok then
			ok, f = pcall(Font.new, "rbxasset://fonts/families/Inconsolata.json", Weight)
		end
		MonoFontCache[key] = ok and f or Creator.MonoFont
	end
	return MonoFontCache[key]
end

Creator.Radius = {
	Window = 16,
	Sheet = 12,
	Card = 11,
	Control = 9,
	Inner = 7,
	Pill = 999,
}

Creator.DefaultProperties = {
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
		BackgroundTransparency = 1,
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		CanvasSize = UDim2.new(),
	},
	TextLabel = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		TextSize = 15,
	},
	TextButton = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 15,
	},
	TextBox = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 14,
	},
	ImageLabel = {
		BackgroundTransparency = 1,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	},
	ImageButton = {
		BackgroundTransparency = 1,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		AutoButtonColor = false,
	},
	CanvasGroup = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	},
}

-- Maid ------------------------------------------------------------------------

local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _jobs = {} }, Maid)
end

function Maid.tie(instance)
	local m = Maid.new()
	if instance and typeof(instance) == "Instance" then
		instance.Destroying:Once(function()
			m:clean()
		end)
	end
	return m
end

function Maid:give(job)
	if job ~= nil then
		table.insert(self._jobs, job)
	end
	return job
end

function Maid:clean()
	local jobs = self._jobs
	self._jobs = {}
	for i = #jobs, 1, -1 do
		local job = jobs[i]
		local kind = typeof(job)
		if kind == "RBXScriptConnection" then
			pcall(function()
				job:Disconnect()
			end)
		elseif kind == "Instance" then
			pcall(function()
				job:Destroy()
			end)
		elseif type(job) == "function" then
			pcall(job)
		elseif type(job) == "table" and type(job.Destroy) == "function" then
			pcall(job.Destroy, job)
		end
	end
end

Creator.Maid = Maid

-- Motion compatibility bridge (routes any legacy Creator.Tween straight through analytical springs)

Creator.MotionPresets = {
	Fast = { speed = 8.0, damping = 1.0 },
	Smooth = { speed = 5.4, damping = 1.0 },
	Snappy = { speed = 7.2, damping = 0.86 },
	Spring = { speed = 5.2, damping = 0.82 },
	Entrance = { speed = 4.8, damping = 0.90 },
	Exit = { speed = 7.6, damping = 1.0 },
}

function Creator.IsReducedMotion()
	local ok, lib = pcall(require, Root)
	if ok and type(lib) == "table" and lib.ReducedMotion == true then
		return true
	end
	return Motion.isReduced()
end

function Creator.Tween(Object, Properties, InfoOrSpeed, Damping, Done)
	if not Object or not Properties then
		return nil
	end
	local speed, damping = 5.8, 1.0
	if type(InfoOrSpeed) == "table" and InfoOrSpeed.speed then
		speed = InfoOrSpeed.speed
		damping = InfoOrSpeed.damping or 1.0
	elseif typeof(InfoOrSpeed) == "TweenInfo" then
		local dur = math.max(0.06, InfoOrSpeed.Time)
		speed = math.clamp(1.2 / dur, 3.2, 12)
		damping = 1.0
	elseif type(InfoOrSpeed) == "number" then
		if InfoOrSpeed <= 0.6 then
			speed = math.clamp(1.2 / math.max(0.06, InfoOrSpeed), 3.2, 12)
		else
			speed = InfoOrSpeed
		end
		damping = type(Damping) == "number" and Damping or 1.0
	end
	local finished = false
	local callbacks = {}
	local handle = {
		Cancel = function()
			Motion.cancel(Object)
		end,
		Completed = {
			Connect = function(_, fn)
				if finished then
					task.spawn(fn)
				else
					table.insert(callbacks, fn)
				end
				return { Disconnect = function() end }
			end,
		},
	}
	Motion.spring(Object, Properties, speed, damping, function()
		finished = true
		if type(Done) == "function" then
			task.spawn(Done)
		end
		for _, fn in ipairs(callbacks) do
			task.spawn(fn)
		end
	end)
	return handle
end

-- Colour utilities ------------------------------------------------------------

function Creator.GetLuminance(Color)
	if typeof(Color) ~= "Color3" then
		return 0
	end
	local function ch(c)
		return c <= 0.04045 and (c / 12.92) or (((c + 0.055) / 1.055) ^ 2.4)
	end
	return 0.2126 * ch(Color.R) + 0.7152 * ch(Color.G) + 0.0722 * ch(Color.B)
end

function Creator.IsLightTheme()
	local dark = Creator.GetThemeProperty("Dark")
	if dark ~= nil then
		return not dark
	end
	return Creator.GetLuminance(Creator.GetThemeProperty("Canvas")) > 0.45
end

function Creator.MixColor(A, B, Alpha)
	if typeof(A) ~= "Color3" then
		return B
	end
	if typeof(B) ~= "Color3" then
		return A
	end
	return A:Lerp(B, math.clamp(Alpha or 0.5, 0, 1))
end

function Creator.BoostColor(Color, SatMult, ValMult)
	if typeof(Color) ~= "Color3" then
		return Color
	end
	local h, s, v = Color3.toHSV(Color)
	return Color3.fromHSV(h, math.clamp(s * (SatMult or 1), 0, 1), math.clamp(v * (ValMult or 1), 0, 1))
end

function Creator.ContrastInk(Fill)
	if typeof(Fill) ~= "Color3" then
		return Creator.GetThemeProperty("Text")
	end
	local darkInk = Color3.fromHex("#111216")
	local lightInk = Color3.fromHex("#FFFFFF")
	return Themes.Contrast(darkInk, Fill) >= Themes.Contrast(lightInk, Fill) and darkInk or lightInk
end

-- Computes a rich jewel-toned solid fill paired with crisp high-contrast ink (>= 4.6:1 contrast).
-- Preserves luminous yellow/amber/gold hues (h in [0.085, 0.205]) with crisp dark ink instead of
-- crushing them into muddy brown, while deepening cool/crimson/emerald/violet hues for pure WHITE ink.
function Creator.SolidTone(color, preserveBrightYellow)
	local white = Color3.new(1, 1, 1)
	if typeof(color) ~= "Color3" then
		return Creator.GetThemeProperty("Accent"), white
	end
	local h, s, v = Color3.toHSV(color)
	local isNearWhite = (s <= 0.12 and v > 0.78)
	local isGoldOrAmber = (h >= 0.082 and h <= 0.205 and s > 0.35 and v > 0.68)
	if (preserveBrightYellow and isNearWhite) or isGoldOrAmber then
		-- Keep yellow/amber luminous and crisp instead of muddy ochre-brown
		local cleanFill = color
		if Themes.Contrast(Color3.fromHex("#111216"), cleanFill) < 4.8 then
			cleanFill = Color3.fromHSV(h, math.clamp(s, 0.45, 0.92), math.max(v, 0.84))
		end
		return cleanFill, Creator.ContrastInk(cleanFill)
	end
	if Themes.Contrast(white, color) >= 4.55 then
		return color, white
	end
	local sat = s > 0.14 and math.min(math.max(s * 1.15, 0.72), math.max(s, 0.92)) or s
	for step = 1, 18 do
		local nextV = math.max(0.18, v * (1 - step * 0.042))
		local cand = Color3.fromHSV(h, sat, nextV)
		if Themes.Contrast(white, cand) >= 4.65 then
			return cand, white
		end
	end
	return Color3.fromHSV(h, sat, 0.34), white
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

-- Clipboard helper (never reports success unless setclipboard/toclipboard actually succeeded)
function Creator.TryCopy(text)
	local fn = (typeof(setclipboard) == "function" and setclipboard)
		or (typeof(toclipboard) == "function" and toclipboard)
	if fn then
		local ok = pcall(fn, tostring(text or ""))
		if ok then
			return true
		end
	end
	return false
end

-- Theme registry & live spring-animated switching -----------------------------

local ActiveThemeCache = nil
local CachedThemeKey = ""

local function GetActiveTheme()
	local ok, lib = pcall(require, Root)
	local themeName = (ok and type(lib) == "table" and lib.Theme) or "Dark"
	local accentName = (ok and type(lib) == "table" and lib.Accent) or "Theme"
	local key = tostring(themeName) .. "|" .. tostring(accentName)
	if ActiveThemeCache and CachedThemeKey == key then
		return ActiveThemeCache
	end
	CachedThemeKey = key
	ActiveThemeCache = Themes.Resolve(themeName, accentName)
	return ActiveThemeCache
end

function Creator.GetTheme()
	return GetActiveTheme()
end

function Creator.GetThemeProperty(Property)
	local t = GetActiveTheme()
	if t[Property] ~= nil then
		return t[Property]
	end
	return Themes.Dark[Property]
end

function Creator.Hex(Property)
	local c = Creator.GetThemeProperty(Property)
	if typeof(c) == "Color3" then
		return "#" .. c:ToHex()
	end
	return "#F0F1F4"
end

function Creator.AddThemeObject(Object, Properties)
	if not Object or not Properties then
		return Object
	end
	local existing = Creator.Registry[Object]
	if not existing then
		existing = { Object = Object, Properties = {} }
		Creator.Registry[Object] = existing
		if typeof(Object) == "Instance" then
			Object.Destroying:Once(function()
				Creator.Registry[Object] = nil
			end)
		end
	end
	for Property, ColorIdx in next, Properties do
		existing.Properties[Property] = ColorIdx
		if type(ColorIdx) == "function" then
			pcall(ColorIdx, Creator.GetThemeProperty)
		else
			pcall(setObjectProp, Object, Property, Creator.GetThemeProperty(ColorIdx))
		end
	end
	return Object
end

function Creator.OverrideTag(Object, Properties)
	if not Object then
		return
	end
	local existing = Creator.Registry[Object]
	if not existing then
		existing = { Object = Object, Properties = {} }
		Creator.Registry[Object] = existing
		if typeof(Object) == "Instance" then
			Object.Destroying:Once(function()
				Creator.Registry[Object] = nil
			end)
		end
	end
	for Property, ColorIdx in next, Properties do
		existing.Properties[Property] = ColorIdx
		if type(ColorIdx) == "function" then
			pcall(ColorIdx, Creator.GetThemeProperty)
		elseif ColorIdx ~= nil then
			pcall(setObjectProp, Object, Property, Creator.GetThemeProperty(ColorIdx))
		end
	end
end

-- Script Creator's Theme.paint: switches a bound property to a new theme token or Color3 with a smooth spring.
function Creator.Paint(Object, Property, TokenOrColor, Speed, Instant)
	if not Object then
		return
	end
	local targetColor
	if typeof(TokenOrColor) == "Color3" then
		targetColor = TokenOrColor
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
	elseif type(TokenOrColor) == "string" then
		local existing = Creator.Registry[Object]
		if existing and existing.Properties and existing.Properties[Property] == TokenOrColor then
			-- Still verify visual matches if not animating
			targetColor = Creator.GetThemeProperty(TokenOrColor)
		else
			if not existing then
				existing = { Object = Object, Properties = {} }
				Creator.Registry[Object] = existing
				if typeof(Object) == "Instance" then
					Object.Destroying:Once(function()
						Creator.Registry[Object] = nil
					end)
				end
			end
			existing.Properties[Property] = TokenOrColor
			targetColor = Creator.GetThemeProperty(TokenOrColor)
		end
	end

	if targetColor ~= nil then
		if Instant or Creator.IsReducedMotion() then
			Motion.set(Object, { [Property] = targetColor })
		else
			Motion.spring(Object, { [Property] = targetColor }, Speed or 7.0, 1.0)
		end
	end
end

-- Runs `callback(theme)` immediately and on every theme/accent/scale change until `instance` is destroyed.
function Creator.Watch(instance, callback)
	if not instance or type(callback) ~= "function" then
		return
	end
	local list = Creator.Watchers[instance]
	if not list then
		list = {}
		Creator.Watchers[instance] = list
		if typeof(instance) == "Instance" then
			instance.Destroying:Once(function()
				Creator.Watchers[instance] = nil
			end)
		end
	end
	table.insert(list, callback)
	pcall(callback, GetActiveTheme())
end

function Creator.Watching()
	local count = 0
	for _ in next, Creator.Registry do
		count += 1
	end
	for _ in next, Creator.Watchers do
		count += 1
	end
	return count
end

function Creator.ApplyCustomColor(Object, Property, CustomColor, FallbackThemeTag, Animate)
	if not Object then
		return
	end
	local Resolved = Creator.ResolveColor(CustomColor)
	if Resolved then
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
		if Animate then
			Motion.spring(Object, { [Property] = Resolved }, 7.0, 1.0)
		else
			Motion.set(Object, { [Property] = Resolved })
		end
	elseif FallbackThemeTag then
		if Animate then
			Creator.Paint(Object, Property, FallbackThemeTag, 7.0)
		else
			Creator.OverrideTag(Object, { [Property] = FallbackThemeTag })
		end
	end
end

-- Smoothly animates visible registered UI elements to the new theme/accent via analytical Color3 springs,
-- while snapping off-screen / hidden-tab descendants instantly (cuts ~75% of theme-switch springs!).
function Creator.UpdateTheme(Instant)
	ActiveThemeCache = nil
	CachedThemeKey = ""
	local t = GetActiveTheme()
	local reduced = Instant == true or Creator.IsReducedMotion()

	local visCache = {}
	local function isVisibleInTree(obj)
		local cached = visCache[obj]
		if cached ~= nil then
			return cached
		end
		local cur = obj
		local chain = {}
		local vis = true
		while cur do
			local c = visCache[cur]
			if c ~= nil then
				vis = c
				break
			end
			table.insert(chain, cur)
			if cur:IsA("GuiObject") and not cur.Visible then
				vis = false
				break
			elseif cur:IsA("LayerCollector") then
				vis = cur.Enabled
				break
			end
			cur = cur.Parent
		end
		for _, node in ipairs(chain) do
			visCache[node] = vis
		end
		return vis
	end

	for inst, data in next, Creator.Registry do
		if typeof(inst) == "Instance" and inst.Parent ~= nil then
			local shouldAnimate = (not reduced) and isVisibleInTree(inst)
			for prop, token in next, data.Properties do
				if type(token) == "function" then
					pcall(token, Creator.GetThemeProperty, t)
				elseif token ~= nil then
					local val = t[token]
					if val == nil then
						val = Themes.Dark[token]
					end
					if val ~= nil then
						if shouldAnimate and typeof(val) == "Color3" then
							Motion.spring(inst, { [prop] = val }, Motion.Preset.Theme)
						else
							pcall(setObjectProp, inst, prop, val)
						end
					end
				end
			end
		elseif typeof(inst) == "Instance" and inst.Parent == nil then
			-- Wait for Destroying or clean only dead orphans safely
		end
	end

	-- Snapshot watchers so callbacks may safely mount/destroy instances
	local queue = {}
	for inst, list in next, Creator.Watchers do
		if typeof(inst) ~= "Instance" or inst.Parent ~= nil then
			for _, fn in ipairs(list) do
				table.insert(queue, fn)
			end
		end
	end
	for _, fn in ipairs(queue) do
		task.spawn(fn, t)
	end

	for _, Motor in ipairs(Creator.TransparencyMotors) do
		if Motor and Motor.jump then
			Motor:jump(t.ElementTransparency or 0)
		end
	end
end

-- Signals ---------------------------------------------------------------------

function Creator.AddSignal(Signal, Function)
	local Conn = Signal:Connect(Function)
	table.insert(Creator.Signals, Conn)
	return Conn
end

function Creator.Disconnect()
	for i = #Creator.Signals, 1, -1 do
		local conn = table.remove(Creator.Signals, i)
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(Creator.TransparencyMotors)
	table.clear(Creator.Registry)
	table.clear(Creator.Watchers)
	Motion.stopAll()
	Overlay.Cleanup()
end

-- Dynamic container ordering (Before / After / Index / LayoutOrder) -----------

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
		if Child:IsA("GuiObject") and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" and not string.match(Child.Name, "^_") then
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

	if type(Config.LayoutOrder) == "number" and Config.Before == nil and Config.After == nil and Config.Index == nil then
		GuiObject.LayoutOrder = Config.LayoutOrder
		local currentMax = Creator._ContainerOrders[Container] or 0
		if Config.LayoutOrder > currentMax then
			Creator._ContainerOrders[Container] = Config.LayoutOrder
		end
		return
	end

	local Siblings = {}
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child ~= GuiObject and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" and not string.match(Child.Name, "^_") then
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

-- Instance factory & primitives -----------------------------------------------

function Creator.New(ClassName, Properties, Children)
	local Object = Instance.new(ClassName)

	for prop, val in next, Creator.DefaultProperties[ClassName] or {} do
		Object[prop] = val
	end

	if ClassName == "TextLabel" or ClassName == "TextButton" or ClassName == "TextBox" then
		Object.FontFace = Creator.Font(Enum.FontWeight.Regular)
	elseif ClassName == "ScrollingFrame" then
		Creator.AddThemeObject(Object, { ScrollBarImageColor3 = "Strong" })
	end

	local parent = nil
	local themeTag = nil
	for prop, val in next, Properties or {} do
		if prop == "Parent" then
			parent = val
		elseif prop == "ThemeTag" then
			themeTag = val
		else
			Object[prop] = val
		end
	end

	for _, child in next, Children or {} do
		child.Parent = Object
	end

	if themeTag then
		Creator.AddThemeObject(Object, themeTag)
	end

	if parent then
		Object.Parent = parent
	end

	return Object
end

function Creator.Corner(radius)
	return Creator.New("UICorner", { CornerRadius = UDim.new(0, radius or Creator.Radius.Control) })
end

function Creator.Round()
	return Creator.New("UICorner", { CornerRadius = UDim.new(1, 0) })
end

function Creator.Pad(top, right, bottom, left)
	right = right or top
	bottom = bottom or top
	left = left or right
	return Creator.New("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
	})
end

function Creator.List(axis, gap, cross, main)
	local horiz = axis == "x"
	return Creator.New("UIListLayout", {
		FillDirection = horiz and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = horiz and (cross or Enum.VerticalAlignment.Center) or (main or Enum.VerticalAlignment.Top),
		HorizontalAlignment = horiz and (main or Enum.HorizontalAlignment.Left) or (cross or Enum.HorizontalAlignment.Left),
	})
end

local HAS_STROKE_POS, STROKE_POS = pcall(function()
	return Enum.BorderStrokePosition
end)

-- Inner-positioned UIStroke by default so clipping containers NEVER slice left/right/top/bottom focus rings.
function Creator.Stroke(role, transparency, thickness, position)
	local baseThick = thickness or 1
	local stroke = Creator.New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = transparency ~= nil and transparency or 0,
		Thickness = math.max(1, baseThick / math.max(Creator.Scale, 0.5)),
	})
	if HAS_STROKE_POS and STROKE_POS then
		pcall(function()
			stroke.BorderStrokePosition = position == "outer" and STROKE_POS.Outer
				or position == "center" and STROKE_POS.Center
				or STROKE_POS.Inner
		end)
	end
	if role then
		Creator.AddThemeObject(stroke, { Color = role })
	end
	return stroke
end

-- Three quiet native depth cues for floating surfaces (window, menus, modals, pill):
-- 1) Top-lit 1px inner rim gradient (Strong -> Line); inner so CanvasGroup fades never clip it
-- 2) Tight contact shadow (UIShadow or soft 9-slice fallback)
-- 3) Soft ambient shadow
-- Returns fade(alpha) where alpha in [0, 1].
function Creator.Depth(surface, options)
	options = options or {}
	local rim = Creator.Stroke(nil, 0, 1, "inner")
	local rimGrad = Creator.New("UIGradient", { Rotation = 90, Parent = rim })

	local useUIShadow = options.useUIShadow ~= false
	local okShadow, contact, ambient = false, nil, nil
	if useUIShadow then
		okShadow, contact = pcall(function()
			return Creator.New("UIShadow", {
				Name = "_ContactShadow",
				BlurRadius = UDim.new(0, 8),
				Offset = UDim2.fromOffset(0, 2),
				ZIndex = -1,
			})
		end)
		if okShadow and contact then
			local okAmb, amb = pcall(function()
				return Creator.New("UIShadow", {
					Name = "_AmbientShadow",
					BlurRadius = UDim.new(0, 38),
					Offset = UDim2.fromOffset(0, 14),
					ZIndex = -2,
				})
			end)
			if okAmb and amb then
				ambient = amb
			else
				okShadow = false
				pcall(function()
					contact:Destroy()
				end)
			end
		end
	end

	local sliceShadow = nil
	if not okShadow then
		sliceShadow = Creator.New("ImageLabel", {
			Name = "_DropShadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(1, 86, 1, 86),
			Image = "rbxassetid://6014261993",
			ImageColor3 = Color3.new(0, 0, 0),
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(49, 49, 450, 450),
			ZIndex = 0,
		})
	end

	local alpha = 1
	local function paint(t)
		t = t or GetActiveTheme()
		rim.Color = Color3.new(1, 1, 1)
		rim.Transparency = 1 - alpha
		rimGrad.Color = ColorSequence.new(t.Strong, t.Line)
		if okShadow and contact and ambient then
			contact.Color = Color3.new(0, 0, 0)
			ambient.Color = Color3.new(0, 0, 0)
			contact.Transparency = 1 - alpha * (1 - t.Shadow) * 0.72
			ambient.Transparency = 1 - alpha * (1 - t.Shadow)
		elseif sliceShadow then
			sliceShadow.ImageTransparency = 1 - alpha * (1 - t.Shadow)
		end
	end

	rim.Parent = surface
	if okShadow and contact and ambient then
		contact.Parent = surface
		ambient.Parent = surface
	elseif sliceShadow then
		sliceShadow.Parent = options.shadowParent or surface
	end

	Creator.Watch(surface, paint)
	return function(val)
		alpha = math.clamp(val, 0, 1)
		paint()
	end, rim
end

-- Clean uniform hover/press color transition directly on a button face (respects UICorner cleanly!).
-- Keeps the exact Sheen API (`move`, `hover`, `press`, `repaint`, `draw`) with zero moving spotlight beam.
function Creator.Sheen(surface, restResolver, highResolver)
	local function resolveColor(spec, t)
		if type(spec) == "function" then
			return spec(t)
		elseif typeof(spec) == "Color3" then
			return spec
		elseif type(spec) == "string" then
			return t[spec] or Themes.Dark[spec] or t.Raised
		end
		return t.Raised
	end

	local restSpec, highSpec = restResolver, highResolver
	local strength = 0

	local function draw(t)
		t = t or GetActiveTheme()
		local from = resolveColor(restSpec, t)
		local to = resolveColor(highSpec, t)
		if strength <= 0.005 then
			surface.BackgroundColor3 = from
		else
			surface.BackgroundColor3 = from:Lerp(to, math.clamp(strength, 0, 1))
		end
	end

	Creator.Watch(surface, draw)

	local lightSpring = Motion.value(0, function(v)
		strength = v
		draw()
	end):tie(surface)

	return {
		move = function(_)
			-- Intentionally no-op: uniform hover fill without a moving cursor light beam.
		end,
		hover = function(on)
			lightSpring:to(on and 0.65 or 0, 6.5, 1)
		end,
		press = function(_)
			lightSpring:jump(1)
			lightSpring:to(Creator.CanHover() and 0.65 or 0, 4.5, 1)
		end,
		repaint = function(newRest, newHigh)
			if newRest ~= nil then
				restSpec = newRest
			end
			if newHigh ~= nil then
				highSpec = newHigh
			end
			draw()
		end,
		draw = draw,
	}
end

-- Reusable Tactile Gliding Keycap Pill (100% symmetric sculpted face with multi-stop vertical bevel
-- + top-lit 1px inner rim + bouncy horizontal spring glide + centered micro-inset press feedback).
-- Powers CardGrid filters, SubTabs, TopTabs, and Segmented controls with unified craft.
function Creator.TactilePill(parent, options)
	options = options or {}
	local radius = options.Radius or 7
	local z = options.ZIndex or 1

	local root = Creator.New("Frame", {
		Name = options.Name or "TactilePill",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(40, 26),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = z,
		Parent = parent,
	})

	local stroke = Creator.Stroke(nil, 0, 1, "inner")
	Creator.New("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(234, 234, 240)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 210, 220)),
		}),
		Parent = stroke,
	})

	local faceGrad = Creator.New("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.18, Color3.fromRGB(246, 246, 250)),
			ColorSequenceKeypoint.new(0.84, Color3.fromRGB(232, 232, 238)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 214, 222)),
		}),
	})

	local face = Creator.New("Frame", {
		Name = "Face",
		Position = UDim2.new(),
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
		Parent = root,
	}, {
		Creator.Corner(radius),
		stroke,
		faceGrad,
	})

	local currentTone = nil
	local useAccentTone = options.UseAccent == true
	local softTone = options.SoftTone == true

	local function resolveColors(t)
		t = t or GetActiveTheme()
		if currentTone then
			if softTone then
				local baseSurf = t.Dark and t.Panel or t.Raised
				local fill = baseSurf:Lerp(currentTone, t.Dark and 0.24 or 0.16)
				local rim = t.Line:Lerp(currentTone, t.Dark and 0.58 or 0.48)
				return fill, rim, t.Dark and 0.08 or 0.12, true
			end
			local fill = Creator.SolidTone(currentTone, false)
			local rim = fill:Lerp(Color3.new(1, 1, 1), 0.26)
			return fill, rim, 0.20, true
		elseif useAccentTone then
			local fill = Creator.SolidTone(t.Accent, t.Dark and Themes.Contrast(Color3.new(1, 1, 1), t.Accent) < 2.4)
			local rim = fill:Lerp(Color3.new(1, 1, 1), 0.24)
			return fill, rim, 0.30, true
		else
			local fill = t.Dark and t.Hover:Lerp(t.Text, 0.04) or t.Raised
			local rim = t.Dark and t.Strong:Lerp(t.Text, 0.06) or t.Strong:Lerp(t.Line, 0.35)
			return fill, rim, t.Dark and 0.24 or 0.14, false
		end
	end

	local function applyColors(instant)
		local t = GetActiveTheme()
		local fill, rim, rimTrans, colored = resolveColors(t)
		if colored and not softTone then
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(248, 248, 252)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(228, 228, 236)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 212)),
			})
		elseif t.Dark then
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(246, 246, 250)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(232, 232, 238)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 214, 222)),
			})
		else
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(252, 252, 254)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(244, 244, 248)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 238)),
			})
		end
		if instant or Creator.IsReducedMotion() then
			Motion.set(face, { BackgroundColor3 = fill })
			Motion.set(stroke, { Color = rim, Transparency = rimTrans })
		else
			Motion.spring(face, { BackgroundColor3 = fill }, 7.5, 1)
			Motion.spring(stroke, { Color = rim, Transparency = rimTrans }, 7.5, 1)
		end
	end

	Creator.Watch(root, function()
		applyColors(true)
	end)

	local pill = {
		Root = root,
		Face = face,
		Stroke = stroke,
	}
	local glidingUntil = 0

	function pill:SetTone(colorOrNil, instant)
		currentTone = Creator.ResolveColor(colorOrNil)
		local snap = instant and (os.clock() >= glidingUntil)
		applyColors(snap)
	end

	function pill:MoveTo(x, y, w, h, instant)
		if w <= 0 or h <= 0 then
			return
		end
		local wasHidden = not root.Visible
		root.Visible = true
		local goal = {
			Position = UDim2.fromOffset(math.round(x), math.round(y)),
			Size = UDim2.fromOffset(math.round(w), math.round(h)),
		}
		if Creator.IsReducedMotion() or wasHidden then
			Motion.set(root, goal)
			return
		end
		if instant then
			-- Never cancel an active horizontal glide when a layout/reflow signal fires mid-flight!
			if os.clock() < glidingUntil then
				Motion.spring(root, goal, 5.2, 0.78)
			else
				Motion.set(root, goal)
			end
		else
			glidingUntil = os.clock() + 0.55
			Motion.spring(root, goal, 5.2, 0.78)
		end
	end

	function pill:Press(down)
		restoreIdentity()
		if Creator.IsReducedMotion() then
			pcall(setObjectProp, face, "Position", UDim2.new())
			pcall(setObjectProp, face, "Size", UDim2.fromScale(1, 1))
			return
		end
		if down then
			Motion.spring(face, {
				Position = UDim2.fromOffset(1, 1),
				Size = UDim2.new(1, -2, 1, -2),
			}, 14, 1)
		else
			Motion.spring(face, {
				Position = UDim2.new(),
				Size = UDim2.fromScale(1, 1),
			}, 7.0, 0.72)
		end
	end

	function pill:Hide()
		root.Visible = false
	end

	return pill
end

-- Script Creator's single-line rolling text label (rolls cleanly upward/downward when text changes).
function Creator.Roller(options)
	options = options or {}
	local holder = Creator.New("Frame", {
		Name = options.Name or "Roller",
		Size = options.Size or UDim2.new(1, 0, 0, 24),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = options.ZIndex or 2,
		Parent = options.Parent,
	})

	local current = nil
	local shown = nil
	local currentColor = options.Color

	local function set(text, customColor, direction, instant)
		text = tostring(text or "")
		local colorChanged = customColor ~= currentColor
		if text == shown and not colorChanged then
			return
		end
		shown = text
		currentColor = customColor
		local dir = direction or 1

		local fresh = Creator.New("TextLabel", {
			Text = text,
			RichText = options.RichText ~= false,
			FontFace = Creator.Font(options.Weight or Enum.FontWeight.Bold),
			TextSize = options.TextSize or 18,
			TextXAlignment = options.Align or Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = (options.ZIndex or 2) + 1,
			Parent = holder,
			ThemeTag = not customColor and { TextColor3 = options.ColorRole or "Text" } or nil,
		})
		if customColor then
			fresh.TextColor3 = customColor
		end

		if current and not instant and not Creator.IsReducedMotion() then
			local old = current
			fresh.Position = UDim2.fromScale(0, 0.75 * dir)
			fresh.TextTransparency = 1
			Motion.spring(old, { Position = UDim2.fromScale(0, -0.75 * dir), TextTransparency = 1 }, 6.0, 1, function()
				if old and old.Parent then
					old:Destroy()
				end
			end)
			Motion.spring(fresh, { Position = UDim2.new(), TextTransparency = 0 }, 5.8, 1)
		elseif current then
			current:Destroy()
		end
		current = fresh
	end

	if options.Text then
		set(options.Text, options.Color, 1, true)
	end

	return {
		Root = holder,
		Set = set,
		Label = function()
			return current
		end,
	}
end

-- Per-character vertical rolling / odometer number display (digits slide smoothly upward on increase,
-- downward on decrease; unchanged characters remain rock-steady with zero flicker & zero CanvasGroup blur).
local function parseNumericMagnitude(str)
	if type(str) == "number" then
		return str
	end
	local cleaned = tostring(str or ""):gsub(",", ""):gsub("^%s+", ""):gsub("%s+$", "")
	local numStr, suffix = string.match(cleaned, "([%+%-]?%d+%.?%d*)%s*([kKmMbBtT%%]?)")
	local n = tonumber(numStr)
	if not n then
		return nil
	end
	local lo = string.lower(suffix or "")
	local mult = 1
	if lo == "k" then
		mult = 1e3
	elseif lo == "m" then
		mult = 1e6
	elseif lo == "b" then
		mult = 1e9
	elseif lo == "t" then
		mult = 1e12
	end
	return n * mult
end

local function splitChars(str)
	local chars = {}
	local s = tostring(str or "")
	local i = 1
	local len = #s
	while i <= len do
		local ok, nextPos = pcall(utf8.offset, s, 2, i)
		if ok and nextPos and nextPos > i then
			table.insert(chars, string.sub(s, i, nextPos - 1))
			i = nextPos
		else
			table.insert(chars, string.sub(s, i, i))
			i += 1
		end
	end
	return chars
end

function Creator.NumberRoller(options)
	options = options or {}
	local textSize = options.TextSize or 20
	local lineHeight = options.Height or math.max(textSize + 6, 26)
	local fontFace = options.FontFace or Creator.Mono(options.Weight or Enum.FontWeight.Bold)
	local align = options.Align or Enum.TextXAlignment.Left
	local horizAlign = align == Enum.TextXAlignment.Center and Enum.HorizontalAlignment.Center
		or (align == Enum.TextXAlignment.Right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	local zBase = options.ZIndex or 5
	local colorRole = options.ColorRole or "Text"
	local currentColor = options.Color
	local autoWidth = options.AutoWidth == true

	local holder = Creator.New("Frame", {
		Name = options.Name or "NumberRoller",
		Size = autoWidth and UDim2.fromOffset(0, lineHeight) or (options.Size or UDim2.new(1, 0, 0, lineHeight)),
		AutomaticSize = autoWidth and Enum.AutomaticSize.X or Enum.AutomaticSize.None,
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = zBase,
		Parent = options.Parent,
	})

	local activeRow = nil
	local activeSlots = {}
	local activeChars = {}
	local shownText = nil
	local shownMag = nil
	local outgoingRows = {}

	local function makeGlyphLabel(ch, parent, color)
		local lbl = Creator.New("TextLabel", {
			Text = ch,
			FontFace = fontFace,
			TextSize = textSize,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = zBase + 2,
			Parent = parent,
			ThemeTag = not color and { TextColor3 = colorRole } or nil,
		})
		if color then
			lbl.TextColor3 = color
		end
		return lbl
	end

	local function buildCharRow(chars, color, enterDir, animateIn)
		local row = Creator.New("Frame", {
			Name = "DigitRow",
			Size = autoWidth and UDim2.fromOffset(0, lineHeight) or UDim2.fromScale(1, 1),
			AutomaticSize = autoWidth and Enum.AutomaticSize.X or Enum.AutomaticSize.None,
			BackgroundTransparency = 1,
			ZIndex = zBase + 1,
			Parent = holder,
		}, {
			Creator.List("x", 0, Enum.VerticalAlignment.Center, horizAlign),
		})

		local slots = {}
		for idx, ch in ipairs(chars) do
			local slot = Creator.New("Frame", {
				Name = "Char_" .. tostring(idx),
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				LayoutOrder = idx,
				ZIndex = zBase + 1,
				Parent = row,
			})
			local sizer = Creator.New("TextLabel", {
				Name = "_Sizer",
				Text = ch,
				FontFace = fontFace,
				TextSize = textSize,
				TextTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ZIndex = zBase + 1,
				Parent = slot,
			})
			local lbl = makeGlyphLabel(ch, slot, color)
			if animateIn and not Creator.IsReducedMotion() then
				lbl.Position = UDim2.fromScale(0, 0.9 * enterDir)
				lbl.TextTransparency = 1
				local speed = math.clamp(6.0 - (idx - 1) * 0.35, 4.2, 6.2)
				Motion.spring(lbl, { Position = UDim2.new(), TextTransparency = 0 }, speed, 0.84)
			end
			slots[idx] = { Slot = slot, Sizer = sizer, Label = lbl, Char = ch }
		end
		return row, slots
	end

	local function applyColorToActive(color)
		currentColor = color
		for _, slot in ipairs(activeSlots) do
			if slot.Label and slot.Label.Parent then
				if color then
					if Creator.Registry[slot.Label] and Creator.Registry[slot.Label].Properties then
						Creator.Registry[slot.Label].Properties.TextColor3 = nil
					end
					Motion.spring(slot.Label, { TextColor3 = color }, 7.0, 1.0)
				else
					Creator.Paint(slot.Label, "TextColor3", colorRole, 7.0)
				end
			end
		end
	end

	local function set(nextText, customColor, direction, instant)
		nextText = tostring(nextText ~= nil and nextText or "--")
		local effectiveColor = customColor ~= nil and customColor or currentColor
		local textSame = (nextText == shownText)
		if textSame then
			if effectiveColor ~= currentColor then
				applyColorToActive(effectiveColor)
			end
			return
		end

		local nextMag = parseNumericMagnitude(nextText)
		local dir = direction
		if dir == nil then
			if nextMag ~= nil and shownMag ~= nil and nextMag ~= shownMag then
				dir = nextMag > shownMag and 1 or -1
			else
				dir = 1
			end
		end

		local nextChars = splitChars(nextText)
		local snap = instant == true or Creator.IsReducedMotion() or activeRow == nil
		shownText = nextText
		shownMag = nextMag
		currentColor = effectiveColor

		-- Fast path: same character count -> animate ONLY changed digit columns with smooth wave!
		if not snap and #nextChars == #activeChars and #activeSlots == #nextChars then
			local changedCount = 0
			for idx, ch in ipairs(nextChars) do
				local slotInfo = activeSlots[idx]
				if slotInfo.Char ~= ch then
					changedCount += 1
					local oldLbl = slotInfo.Label
					slotInfo.Char = ch
					slotInfo.Sizer.Text = ch

					local fresh = makeGlyphLabel(ch, slotInfo.Slot, effectiveColor)
					fresh.Position = UDim2.fromScale(0, 0.9 * dir)
					fresh.TextTransparency = 1
					slotInfo.Label = fresh

					local speed = math.clamp(6.0 - (changedCount - 1) * 0.42, 4.1, 6.2)
					if oldLbl and oldLbl.Parent then
						Motion.spring(oldLbl, {
							Position = UDim2.fromScale(0, -0.9 * dir),
							TextTransparency = 1,
						}, 6.6, 1.0, function()
							if oldLbl and oldLbl.Parent then
								oldLbl:Destroy()
							end
						end)
					end
					Motion.spring(fresh, {
						Position = UDim2.new(),
						TextTransparency = 0,
					}, speed, 0.82)
				elseif effectiveColor ~= nil and slotInfo.Label and slotInfo.Label.Parent then
					slotInfo.Label.TextColor3 = effectiveColor
				end
			end
			activeChars = nextChars
			return
		end

		-- Length changed (or initial mount): cleanly roll previous row out and roll new row in!
		if activeRow and activeRow.Parent then
			if snap then
				activeRow:Destroy()
			else
				local oldRow = activeRow
				table.insert(outgoingRows, oldRow)
				if #outgoingRows > 2 then
					local stale = table.remove(outgoingRows, 1)
					if stale and stale.Parent then
						stale:Destroy()
					end
				end
				for _, s in ipairs(activeSlots) do
					if s.Label and s.Label.Parent then
						Motion.spring(s.Label, {
							Position = UDim2.fromScale(0, -0.9 * dir),
							TextTransparency = 1,
						}, 6.8, 1.0)
					end
				end
				Motion.spring(oldRow, { Position = UDim2.fromOffset(0, -math.round(lineHeight * 0.35 * dir)) }, 6.8, 1.0, function()
					local pos = table.find(outgoingRows, oldRow)
					if pos then
						table.remove(outgoingRows, pos)
					end
					if oldRow and oldRow.Parent then
						oldRow:Destroy()
					end
				end)
			end
		end

		activeRow, activeSlots = buildCharRow(nextChars, effectiveColor, dir, not snap)
		activeChars = nextChars
	end

	if options.Text ~= nil then
		set(options.Text, options.Color, 1, true)
	end

	return {
		Root = holder,
		Set = set,
		SetColor = applyColorToActive,
		GetText = function()
			return shownText or ""
		end,
	}
end

-- Signature 2x2 micro-brick emblem (accent square with 3 round studs + 1 cursor stud).
function Creator.Studs(size, options)
	options = options or {}
	local unit = size / 22
	local root = Creator.New("Frame", {
		Name = "BrandMark",
		Size = UDim2.fromOffset(size, size),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = options.ZIndex or 3,
		Parent = options.Parent,
		ThemeTag = { BackgroundColor3 = "Accent" },
	}, {
		Creator.Corner(math.max(4, math.round(6 * unit))),
	})

	local studs = {}
	for i, pt in ipairs({ { 6.6, 6.6 }, { 15.4, 6.6 }, { 6.6, 15.4 }, { 15.4, 15.4 } }) do
		local caret = i == 4
		local w = math.max(2, math.round((caret and 2.6 or 5.6) * unit))
		local h = math.max(2, math.round((caret and 7.2 or 5.6) * unit))
		studs[i] = Creator.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(math.round(pt[1] * unit), math.round(pt[2] * unit)),
			Size = UDim2.fromOffset(w, h),
			ZIndex = (options.ZIndex or 3) + 1,
			Parent = root,
			ThemeTag = { BackgroundColor3 = "AccentInk" },
		}, {
			caret and Creator.Corner(1) or Creator.Round(),
		})
	end

	return { Root = root, Studs = studs }
end

-- Displays the current Roblox game's icon (rbxthumb GameIcon) with crisp rounded crop & 1px inner rim,
-- falling back cleanly to Creator.Studs when GameId == 0 (e.g. unpublished Studio place) or options.ForceBrick is true.
function Creator.GameMark(size, options)
	options = options or {}
	local imageUrl = nil
	if options.ForceBrick ~= true then
		if type(options.Image) == "string" and options.Image ~= "" then
			imageUrl = options.Image
		else
			local ok, gid = pcall(function()
				return game.GameId
			end)
			if ok and type(gid) == "number" and gid > 0 then
				imageUrl = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", math.floor(gid))
			end
		end
	end
	if not imageUrl then
		return Creator.Studs(size, options)
	end

	local unit = size / 22
	local radius = math.max(5, math.round(6 * unit))
	local root = Creator.New("Frame", {
		Name = "GameMark",
		Size = UDim2.fromOffset(size, size),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		LayoutOrder = options.LayoutOrder or 0,
		ClipsDescendants = true,
		ZIndex = options.ZIndex or 3,
		Parent = options.Parent,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(radius),
		Creator.Stroke("Line", 0.25, 1, "inner"),
	})

	Creator.New("ImageLabel", {
		Name = "GameIcon",
		Size = UDim2.fromScale(1, 1),
		Image = imageUrl,
		ScaleType = Enum.ScaleType.Crop,
		BackgroundTransparency = 1,
		ZIndex = (options.ZIndex or 3) + 1,
		Parent = root,
	}, {
		Creator.Corner(radius),
	})

	return { Root = root, Image = imageUrl }
end

-- Zero-snap animated height expander (hides on exact frame rounded height reaches 0).
function Creator.Expander(options)
	options = options or {}
	local clip = Creator.New("Frame", {
		Name = "ExpanderClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = options.LayoutOrder or 0,
		Visible = false,
		Parent = options.Parent,
	})

	local bodyChildren = {
		Creator.List("y", options.Gap or 6),
	}
	if options.Pad then
		local p = options.Pad
		if type(p) == "number" then
			table.insert(bodyChildren, Creator.Pad(p, p, p, p))
		elseif type(p) == "table" then
			table.insert(bodyChildren, Creator.Pad(p[1] or 0, p[2] or 0, p[3] or 0, p[4] or 0))
		end
	end

	local body = Creator.New("Frame", {
		Name = "ExpanderBody",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = clip,
	}, bodyChildren)

	local control = { Root = clip, Body = body, Open = false }
	local currentH = 0

	local function naturalHeight()
		return body.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
	end

	local heightSpring = Motion.value(0, function(v)
		currentH = math.max(0, v)
		local px = math.round(currentH)
		clip.Size = UDim2.new(1, 0, 0, px)
		clip.Visible = px > 0 or control.Open
		if not control.Open and px <= 0 then
			clip.Visible = false
		end
	end):tie(clip)

	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if control.Open then
			local h = naturalHeight()
			if h > 0 then
				heightSpring:to(h, Motion.Preset.Smooth)
			end
		end
	end)

	function control:SetOpen(open, instant)
		open = not not open
		if open == control.Open and not instant then
			return
		end
		control.Open = open
		if open then
			clip.Visible = true
		end
		local target = open and naturalHeight() or 0
		if instant or Creator.IsReducedMotion() then
			heightSpring:jump(target)
			Motion.set(body, { Position = UDim2.new() })
			clip.Visible = open
			return
		end
		if open and currentH <= 0 then
			body.Position = UDim2.fromOffset(0, -6)
		end
		Motion.spring(body, { Position = UDim2.fromOffset(0, open and 0 or -6) }, 5.6, 1)
		heightSpring:to(target, Motion.Preset.Smooth, function()
			if not control.Open then
				clip.Size = UDim2.new(1, 0, 0, 0)
				clip.Visible = false
			end
		end)
	end

	return control
end

-- Floating spring tooltip on Overlay layer (auto-clamped, PC hover + mobile long-press, auto-dismissed).
local ActiveHint = nil
local LongPressConsumed = setmetatable({}, { __mode = "k" })

function Creator.ConsumeLongPress(target)
	if not target then
		return false
	end
	local untilT = LongPressConsumed[target]
	if untilT and os.clock() <= untilT then
		LongPressConsumed[target] = nil
		return true
	end
	return false
end

function Creator.HideHint()
	if ActiveHint then
		local old = ActiveHint
		ActiveHint = nil
		old.cancelled = true
		if old.cleanup then
			pcall(old.cleanup)
			old.cleanup = nil
		end
		if old.frame and old.frame.Parent then
			Motion.leave(old.frame, {
				speed = 9.0,
				shift = Vector2.new(0, 3),
				done = function()
					if old.frame and old.frame.Parent then
						old.frame:Destroy()
					end
				end,
			})
		end
	end
end

Overlay.OnDismissAll(Creator.HideHint)

local function showHintFrame(mine, target, label, side, fromTouch)
	if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
		return
	end
	local areaNow = Overlay.Area()
	local maxW = math.min(300, math.max(180, math.floor(areaNow.X - 24)))
	local frame = Creator.New("Frame", {
		Name = "_Hint",
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = false,
		ZIndex = 280,
		Parent = Overlay.Root,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(8),
		Creator.Stroke("Strong", 0.12, 1, "inner"),
		Creator.Pad(6, 10, 6, 10),
		Creator.New("TextLabel", {
			Text = label,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			LineHeight = 1.18,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(),
			BackgroundTransparency = 1,
			ZIndex = 281,
			ThemeTag = { TextColor3 = "Text" },
		}, {
			Creator.New("UISizeConstraint", {
				MaxSize = Vector2.new(maxW, 140),
			}),
		}),
	})
	mine.frame = frame
	task.defer(function()
		if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root or not frame.Parent then
			if frame and frame.Parent then
				frame:Destroy()
			end
			return
		end
		local at = Overlay.LocalPoint(target.AbsolutePosition)
		local sz = Overlay.Extent(target)
		local area = Overlay.Area()
		local own = Overlay.Extent(frame)
		local gap = fromTouch and 12 or 7
		local x, y, shift
		if side == "right" and not fromTouch then
			x = math.clamp(at.X + sz.X + 10, 8, math.max(8, area.X - own.X - 8))
			y = math.clamp(at.Y + sz.Y / 2 - own.Y / 2, 8, math.max(8, area.Y - own.Y - 8))
			shift = Vector2.new(-5, 0)
		else
			x = math.clamp(at.X + sz.X / 2 - own.X / 2, 8, math.max(8, area.X - own.X - 8))
			y = at.Y - own.Y - gap
			shift = Vector2.new(0, 4)
			if y < 8 or (side == "bottom" and not fromTouch) then
				y = at.Y + sz.Y + gap
				shift = Vector2.new(0, -4)
			end
			y = math.clamp(y, 8, math.max(8, area.Y - own.Y - 8))
		end
		frame.Position = UDim2.fromOffset(math.round(x), math.round(y))
		frame.Visible = true
		Motion.enter(frame, { speed = 8.5, shift = shift })
	end)
end

function Creator.Hint(target, text, options)
	options = options or {}
	local side = options.Side or "auto" -- "auto" | "right" | "top" | "bottom"
	local delaySec = options.Delay ~= nil and options.Delay or 0.42
	local longPressEnabled = options.LongPress == true
	local longPressSec = options.LongPressDelay ~= nil and options.LongPressDelay or 0.40

	local function resolveLabel()
		local label = type(text) == "function" and text() or text
		if type(label) ~= "string" or label == "" then
			return nil
		end
		return label
	end

	target.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		local labelNow = resolveLabel()
		if not labelNow then
			return
		end
		Creator.HideHint()
		local mine = { cancelled = false }
		ActiveHint = mine
		task.delay(delaySec, function()
			if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
				return
			end
			local label = resolveLabel()
			if not label then
				return
			end
			showHintFrame(mine, target, label, side, false)
		end)
	end)

	target.MouseLeave:Connect(Creator.HideHint)
	target.InputBegan:Connect(function(input)
		if longPressEnabled and input.UserInputType == Enum.UserInputType.Touch then
			if not resolveLabel() then
				return
			end
			Creator.HideHint()
			local mine = { cancelled = false, shown = false }
			ActiveHint = mine
			local startPos = input.Position
			local moveConn, stateConn, dismissConn
			local function cleanupTouch()
				if moveConn then
					moveConn:Disconnect()
					moveConn = nil
				end
				if stateConn then
					stateConn:Disconnect()
					stateConn = nil
				end
			end
			mine.cleanup = function()
				cleanupTouch()
				if dismissConn then
					dismissConn:Disconnect()
					dismissConn = nil
				end
			end

			moveConn = UserInputService.InputChanged:Connect(function(changed)
				if changed ~= input then
					return
				end
				if (changed.Position - startPos).Magnitude > 10 then
					mine.cancelled = true
					cleanupTouch()
					if mine.shown and ActiveHint == mine then
						Creator.HideHint()
					end
				end
			end)

			stateConn = input.Changed:Connect(function()
				local st = input.UserInputState
				if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
					cleanupTouch()
					if not mine.shown then
						mine.cancelled = true
						if ActiveHint == mine then
							ActiveHint = nil
						end
					else
						LongPressConsumed[target] = os.clock() + 0.35
						dismissConn = UserInputService.InputBegan:Connect(function()
							if dismissConn then
								dismissConn:Disconnect()
								dismissConn = nil
							end
							if ActiveHint == mine then
								Creator.HideHint()
							end
						end)
						task.delay(1.8, function()
							if dismissConn then
								dismissConn:Disconnect()
								dismissConn = nil
							end
							if ActiveHint == mine then
								Creator.HideHint()
							end
						end)
					end
				end
			end)

			task.delay(longPressSec, function()
				if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
					cleanupTouch()
					return
				end
				local label = resolveLabel()
				if not label then
					cleanupTouch()
					return
				end
				mine.shown = true
				LongPressConsumed[target] = os.clock() + 0.55
				showHintFrame(mine, target, label, side, true)
			end)
		elseif Overlay.IsPress(input) then
			Creator.HideHint()
		end
	end)
	target.Destroying:Once(Creator.HideHint)
end

-- Auto overflow tooltip: appears ONLY when `textLabel` is truncated (`not textLabel.TextFits`),
-- triggered via hover on desktop (~0.36s) and touch long-press on mobile (~0.40s, non-activating).
function Creator.OverflowHint(target, textLabel, options)
	if not target or not textLabel then
		return
	end
	options = options or {}
	local customGet = options.GetText
	local function getOverflowText()
		if not textLabel or not textLabel.Parent or not textLabel.Visible then
			return ""
		end
		if customGet then
			local res = customGet(textLabel)
			return (type(res) == "string") and res or ""
		end
		if textLabel.AbsoluteSize.X <= 0 or textLabel.TextFits then
			return ""
		end
		local txt = textLabel.ContentText
		if not txt or txt == "" then
			txt = tostring(textLabel.Text or ""):gsub("<[^>]->", "")
		end
		return txt
	end
	Creator.Hint(target, getOverflowText, {
		Side = options.Side or "auto",
		Delay = options.Delay ~= nil and options.Delay or 0.36,
		LongPress = options.LongPress ~= false,
		LongPressDelay = options.LongPressDelay ~= nil and options.LongPressDelay or 0.40,
	})
end

-- Event-driven pointer drag (service connections exist ONLY while dragging; cleans on destroy,
-- focus loss, tab switch, or mobile TouchEnded so drag overlays can never stay orphaned).
function Creator.Drag(handle, options)
	local dragMaid = Maid.tie(handle)
	local threshold = options.threshold or 0
	local mouseOnly = options.mouseOnly == true
	local touchHoldDelay = tonumber(options.touchHoldDelay) or 0
	local holdSlop = tonumber(options.holdSlop) or 9
	local activeEndDrag = nil

	local function cancelActive()
		if activeEndDrag then
			local fn = activeEndDrag
			activeEndDrag = nil
			fn(nil, true)
		end
	end

	handle.Destroying:Once(cancelActive)

	local function isGuiVisible(obj)
		local cur = obj
		while cur do
			if cur:IsA("GuiObject") and not cur.Visible then
				return false
			elseif cur:IsA("ScreenGui") then
				return cur.Enabled
			end
			cur = cur.Parent
		end
		return false
	end

	handle.InputBegan:Connect(function(input)
		if not Overlay.IsPress(input) then
			return
		end
		-- Reject sliding touches entering a sibling GuiObject (Roblox fires InputBegan with UserInputState.Change!)
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		local isTouchInput = (input.UserInputType == Enum.UserInputType.Touch)
		if mouseOnly and isTouchInput then
			return
		end
		if options.canStart and not options.canStart(input) then
			return
		end

		cancelActive()
		dragMaid:clean()

		local startPos = input.Position
		local anchorPos = startPos
		local lastPos3 = startPos
		local lastPos2 = Vector2.new(startPos.X, startPos.Y)
		local useHold = isTouchInput and touchHoldDelay > 0
		local holdReady = not useHold
		local holdCancelled = false
		local started = (not useHold) and (threshold <= 0)
		local origin = nil
		local maxDist = 0
		local finished = false

		local function endDrag(finalPos, cancelled)
			if finished then
				return
			end
			finished = true
			holdCancelled = true
			if activeEndDrag == endDrag then
				activeEndDrag = nil
			end
			dragMaid:clean()
			if options.finish then
				local dist = maxDist
				if finalPos and (finalPos.X ~= 0 or finalPos.Y ~= 0) then
					local d = finalPos - startPos
					dist = math.max(dist, Vector2.new(d.X, d.Y).Magnitude)
				end
				options.finish(dist, started, cancelled == true)
			end
		end
		activeEndDrag = endDrag

		if options.press then
			options.press(startPos, input)
		end

		if started and options.begin then
			origin = options.begin(startPos, input)
		end

		if useHold then
			task.delay(touchHoldDelay, function()
				if finished or holdCancelled or activeEndDrag ~= endDrag then
					return
				end
				if not handle or not handle.Parent or not isGuiVisible(handle) then
					endDrag(nil, true)
					return
				end
				local st = input.UserInputState
				if st == Enum.UserInputState.End then
					endDrag(input.Position, false)
					return
				elseif st == Enum.UserInputState.Cancel then
					endDrag(nil, true)
					return
				end
				holdReady = true
				started = true
				anchorPos = lastPos3
				if options.begin then
					origin = options.begin(lastPos3, input)
				end
			end)
		end

		dragMaid:give(UserInputService.InputChanged:Connect(function(changed)
			if finished then
				return
			end
			local curState = input.UserInputState
			if curState == Enum.UserInputState.End then
				endDrag(changed.Position, false)
				return
			elseif curState == Enum.UserInputState.Cancel then
				endDrag(nil, true)
				return
			end
			local match = (changed == input) or (not isTouchInput and changed.UserInputType == Enum.UserInputType.MouseMovement)
			if match then
				lastPos3 = changed.Position
				lastPos2 = Vector2.new(changed.Position.X, changed.Position.Y)
				local rawDelta3 = changed.Position - startPos
				local rawDelta2 = Vector2.new(rawDelta3.X, rawDelta3.Y)
				maxDist = math.max(maxDist, rawDelta2.Magnitude)

				if not holdReady then
					if rawDelta2.Magnitude > holdSlop then
						holdCancelled = true
						endDrag(nil, true)
					end
					return
				end

				local delta3 = changed.Position - anchorPos
				local delta2 = Vector2.new(delta3.X, delta3.Y)
				if not started then
					if delta2.Magnitude < threshold then
						return
					end
					started = true
					if options.begin then
						origin = options.begin(startPos, input)
					end
				end
				if not finished and options.move then
					options.move(origin, delta2 / math.max(Creator.Scale, 0.25), changed.Position)
				end
			end
		end))

		dragMaid:give(UserInputService.InputEnded:Connect(function(ended)
			if finished then
				return
			end
			if ended == input or (not isTouchInput and ended.UserInputType == Enum.UserInputType.MouseButton1) then
				endDrag(ended.Position, false)
			elseif isTouchInput and ended.UserInputType == Enum.UserInputType.Touch then
				local ep = Vector2.new(ended.Position.X, ended.Position.Y)
				local st = input.UserInputState
				if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or (ep - lastPos2).Magnitude < 72 then
					endDrag(ended.Position, false)
				end
			end
		end))

		if isTouchInput then
			dragMaid:give(UserInputService.TouchEnded:Connect(function(touch)
				if finished then
					return
				end
				local tp = Vector2.new(touch.Position.X, touch.Position.Y)
				local st = input.UserInputState
				if touch == input or st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or (tp - lastPos2).Magnitude < 72 then
					endDrag(touch.Position, false)
				end
			end))
		end

		dragMaid:give(input.Changed:Connect(function()
			if finished then
				return
			end
			local st = input.UserInputState
			if st == Enum.UserInputState.End then
				endDrag(input.Position, false)
			elseif st == Enum.UserInputState.Cancel then
				endDrag(nil, true)
			end
		end))

		dragMaid:give(UserInputService.WindowFocusReleased:Connect(function()
			endDrag(nil, true)
		end))

		-- Active-only watchdog: cleans up immediately if handle unmounts/hides (e.g. tab switch)
		-- or if a release event is swallowed on mobile / executor touch pipelines.
		local stopWatch = Motion.loop(handle, function()
			if finished then
				return
			end
			if not handle or not handle.Parent or not isGuiVisible(handle) then
				endDrag(nil, true)
				return
			end
			local st = input.UserInputState
			if st == Enum.UserInputState.End then
				endDrag(input.Position, false)
				return
			elseif st == Enum.UserInputState.Cancel then
				endDrag(nil, true)
				return
			end
			if not isTouchInput and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				endDrag(nil, false)
			end
		end)
		dragMaid:give(stopWatch)
	end)

	return cancelActive
end

-- Backward-compatible SpringMotor backed by unified Motion engine (zero Flipper dependency).
function Creator.SpringMotor(Initial, InstanceObj, Prop, IgnoreDialogCheck, ResetOnThemeChange, SpringOptions)
	IgnoreDialogCheck = IgnoreDialogCheck or false
	ResetOnThemeChange = ResetOnThemeChange or false
	local freq = (SpringOptions and SpringOptions.frequency) or 7.5
	local damp = (SpringOptions and SpringOptions.dampingRatio) or 0.92
	local speed = math.clamp(freq * 0.72, 3.0, 12.0)

	local val = Motion.value(Initial, { speed = speed, damping = damp }, function(v)
		if InstanceObj and InstanceObj.Parent then
			pcall(function()
				InstanceObj[Prop] = v
			end)
		end
	end):tie(InstanceObj)

	if ResetOnThemeChange then
		table.insert(Creator.TransparencyMotors, val)
		if typeof(InstanceObj) == "Instance" then
			InstanceObj.Destroying:Once(function()
				local idx = table.find(Creator.TransparencyMotors, val)
				if idx then
					table.remove(Creator.TransparencyMotors, idx)
				end
			end)
		end
	end

	local function SetValue(Target, Ignore)
		if not IgnoreDialogCheck and not Ignore and Prop == "BackgroundTransparency" then
			local ok, lib = pcall(require, Root)
			if ok and lib and lib.DialogOpen then
				return
			end
		end
		val:to(Target, speed, damp)
	end

	-- Minimal Flipper-compatible methods for any external caller
	val.destroy = function()
		val:stop()
	end
	val.getValue = function()
		return val:get()
	end
	val.setGoal = function(_, goal)
		if type(goal) == "table" and goal._targetValue ~= nil then
			val:to(goal._targetValue, speed, damp)
		elseif type(goal) == "number" then
			val:to(goal, speed, damp)
		end
	end

	return val, SetValue
end

function Creator.CreateRipple()
end

return Creator
