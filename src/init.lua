local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Root = script
local Themes = require(Root.Themes)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Creator = require(Root.Creator)
local ElementsTable = require(Root.Elements)
local Acrylic = require(Root.Acrylic)
local Components = Root.Components
local NotificationModule = require(Components.Notification)

local New = Creator.New

-- Cleanly tear down any previous Pluent instance on re-execution (prevents duplicate ScreenGuis)
if getgenv then
	local prevCleanup = getgenv().Pluent_Cleanup
	if type(prevCleanup) == "function" then
		pcall(prevCleanup)
	end
end

local function ResolveGuiParent()
	if RunService:IsStudio() then
		return Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		return coreGui
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GUI = New("ScreenGui", {
	Name = "PluentUI",
	DisplayOrder = 100,
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = ResolveGuiParent(),
})
pcall(function()
	GUI.ScreenInsets = Enum.ScreenInsets.None
end)
ProtectGui(GUI)

-- Stage layer with single root UIScale so the whole UI & overlays scale cleanly together
local Stage = New("Frame", {
	Name = "Stage",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = GUI,
})
local StageScale = New("UIScale", {
	Scale = 1,
	Parent = Stage,
})
Overlay.Mount(Stage)
NotificationModule:Init(Stage)

local Library = {
	Version = "2.0.0",

	OpenFrames = {},
	Options = {},
	Themes = Themes.Names,
	Accents = Themes.Accents,

	Window = nil,
	Unloaded = false,

	Theme = "Baseplate",
	Accent = "Theme",
	Scale = 1,
	DialogOpen = false,
	UseAcrylic = false,
	Acrylic = false,
	Transparency = false,
	ReducedMotion = false,
	MinimizeKeybind = nil,
	MinimizeKey = Enum.KeyCode.LeftControl,

	GUI = GUI,
	Stage = Stage,
	StageScale = StageScale,
	Motion = Motion,
	Overlay = Overlay,
	Creator = Creator,
}

function Library:SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		local errMsg = tostring(Event)
		local _, i = errMsg:find(":%d+: ")
		return Library:Notify({
			Title = "Interface Error",
			Content = i and errMsg:sub(i + 1) or errMsg,
			Tone = "bad",
			Duration = 5,
		})
	end
end

function Library:Round(Number, Factor)
	if Factor == 0 then
		return math.floor(Number + 0.5)
	end
	local mult = 10 ^ Factor
	return math.floor(Number * mult + 0.5) / mult
end

local Icons = require(Root.Icons).Init(Creator.New, "Text")
Library.Icons = Icons

function Library:GetIcon(Name)
	return Icons.GetIcon(Name)
end

local Elements = {}
Elements.__index = Elements
Elements.__namecall = function(_, Key, ...)
	return Elements[Key](...)
end

for _, ElementComponent in ipairs(ElementsTable) do
	Elements["Add" .. ElementComponent.__type] = function(self, Idx, Config)
		ElementComponent.Container = self.Container
		ElementComponent.Type = self.Type
		ElementComponent.ScrollFrame = self.ScrollFrame
		ElementComponent.AccentColor = self.AccentColor
		ElementComponent.Library = Library

		return ElementComponent:New(Idx, Config)
	end
end

Library.Elements = Elements

function Library:_UpdateStageScale()
	local area = GUI.AbsoluteSize
	local userScale = math.clamp(Library.Scale or 1, 0.55, 1.6)
	local fit = 1
	if area.X > 0 and area.Y > 0 and Library.Window and Library.Window.BaseSize then
		local w = Library.Window.BaseSize.X.Offset
		local h = Library.Window.BaseSize.Y.Offset
		if area.X < w + 24 or area.Y < h + 32 then
			fit = math.clamp(math.min((area.X - 20) / math.max(w, 320), (area.Y - 28) / math.max(h, 260)), 0.55, 1)
		end
	end
	local effective = math.clamp(fit * userScale, 0.45, 1.8)
	Creator.Scale = effective
	Overlay.SetScale(effective)
	StageScale.Scale = effective
	Stage.Size = UDim2.fromScale(1 / effective, 1 / effective)
	if Library.Window and Library.Window._OnScaleChanged then
		Library.Window:_OnScaleChanged(effective)
	end
end

Creator.AddSignal(GUI:GetPropertyChangedSignal("AbsoluteSize"), function()
	Library:_UpdateStageScale()
end)

function Library:CreateWindow(Config)
	assert(Config.Title, "Window - Missing Title")

	if Library.Window then
		warn("[Pluent] You cannot create more than one window.")
		return Library.Window
	end

	Library.MinimizeKey = Config.MinimizeKey or Enum.KeyCode.LeftControl
	Library.UseAcrylic = Config.Acrylic == true
	Library.Acrylic = Config.Acrylic == true
	Library.Theme = (Config.Theme and Themes[Config.Theme]) and Config.Theme or "Baseplate"
	Library.Accent = Config.Accent or "Theme"
	Library.Scale = Config.Scale or 1
	Library.ReducedMotion = Config.ReducedMotion == true
	Motion.reduced = Library.ReducedMotion
	Library.Transparency = Config.Transparency == true

	if Config.Acrylic then
		Acrylic.init()
	end

	local Window = require(Components.Window)({
		Parent = Stage,
		Size = Config.Size or UDim2.fromOffset(660, 500),
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Icon = Config.Icon,
		Logo = Config.Logo,
		UseGameIcon = Config.UseGameIcon,
		TabWidth = Config.TabWidth,
		TabStyle = Config.TabStyle,
		TabPosition = Config.TabPosition,
		SidebarCollapsible = Config.SidebarCollapsible,
		SidebarCollapsed = Config.SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons,
		MinimizeButton = Config.MinimizeButton,
		MinimizeButtonImage = Config.MinimizeButtonImage,
		MinimizeButtonSize = Config.MinimizeButtonSize,
		Search = Config.Search,
	})

	Library.Window = Window
	Library:_UpdateStageScale()
	Creator.UpdateTheme(true)
	Library:ToggleTransparency(Library.Transparency)

	return Window
end

function Library:SetTheme(Value, Instant)
	if Value and Themes[Value] then
		Library.Theme = Value
		Creator.UpdateTheme(Instant)
	end
end

function Library:SetAccent(Value, Instant)
	Library.Accent = Value or "Theme"
	Creator.UpdateTheme(Instant)
end

function Library:SetScale(Value)
	if type(Value) == "number" then
		Library.Scale = math.clamp(Value, 0.65, 1.5)
		Library:_UpdateStageScale()
		Creator.UpdateTheme(true)
	end
end

function Library:SetReducedMotion(Value)
	Library.ReducedMotion = not not Value
	Motion.reduced = Library.ReducedMotion
end

function Library:AuditTheme()
	return Themes.Audit()
end

function Library:Destroy(Instant)
	if Library.Unloaded then
		return
	end
	Library.Unloaded = true
	if getgenv and getgenv().Pluent_Cleanup == Library._CleanupHook then
		getgenv().Pluent_Cleanup = nil
	end

	local win = Library.Window
	Library.Window = nil

	local function finalize()
		Overlay.DismissAll()
		NotificationModule:ClearAll()
		if win then
			if Library.UseAcrylic and win.AcrylicPaint and win.AcrylicPaint.Model then
				pcall(function()
					win.AcrylicPaint.Model:Destroy()
				end)
			end
			if win.MinimizeGui then
				pcall(function()
					win.MinimizeGui:Destroy()
				end)
			end
		end
		Creator.Disconnect()
		if GUI and GUI.Parent then
			pcall(function()
				GUI:Destroy()
			end)
		end
	end

	if Instant == true or Creator.IsReducedMotion() or not win or not win.PlayUnload then
		finalize()
		return
	end

	-- Dismiss overlays & glide toasts out cleanly alongside the window's smooth exit animation
	Overlay.DismissAll()
	for i = #NotificationModule.Toasts, 1, -1 do
		local t = NotificationModule.Toasts[i]
		if t and t.Close then
			pcall(t.Close, t)
		end
	end
	win:PlayUnload(finalize)
end

function Library:ToggleAcrylic(Value)
	if Library.Window and Library.UseAcrylic then
		Library.Acrylic = not not Value
		if Library.Window.AcrylicPaint and Library.Window.AcrylicPaint.Model then
			Library.Window.AcrylicPaint.Model.Transparency = Value and 0.98 or 1
		end
		if Value then
			Acrylic.Enable()
		else
			Acrylic.Disable()
		end
	end
end

function Library:ToggleTransparency(Value)
	Library.Transparency = not not Value
	if Library.Window then
		local panelAlpha = Value and 0.22 or 0
		local canvasAlpha = Value and 0.16 or 0
		if Library.Window.Body then
			Motion.spring(Library.Window.Body, { BackgroundTransparency = panelAlpha }, 6, 1)
		end
		if Library.Window.ContentSheet then
			Motion.spring(Library.Window.ContentSheet, { BackgroundTransparency = canvasAlpha }, 6, 1)
		end
	end
end

function Library:Notify(Config)
	return NotificationModule:New(Config)
end

Library._CleanupHook = function()
	pcall(function()
		Library:Destroy(true)
	end)
end

if getgenv then
	getgenv().Fluent = Library
	getgenv().Pluent = Library
	getgenv().Tluent = Library
	getgenv().Pluent_Cleanup = Library._CleanupHook
end

return Library
