local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local Root = script
local Creator = require(Root.Creator)
local ElementsTable = require(Root.Elements)
local Acrylic = require(Root.Acrylic)
local Components = Root.Components
local NotificationModule = require(Components.Notification)

local New = Creator.New

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GUI = New("ScreenGui", {
	Parent = RunService:IsStudio() and LocalPlayer.PlayerGui or game:GetService("CoreGui"),
})
ProtectGui(GUI)
NotificationModule:Init(GUI)

local Library = {
	Version = "0.3.0",

	OpenFrames = {},
	Options = {},
	Themes = require(Root.Themes).Names,

	Window = nil,
	Unloaded = false,

	Theme = "Dark",
	DialogOpen = false,
	UseAcrylic = false,
	Acrylic = false,
	Transparency = false,
	ReducedMotion = false,
	MinimizeKeybind = nil,
	MinimizeKey = Enum.KeyCode.LeftControl,

	GUI = GUI,
}

function Library:SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		local _, i = Event:find(":%d+: ")

		if not i then
			return Library:Notify({
				Title = "Interface",
				Content = "Callback error",
				SubContent = Event,
				Duration = 5,
			})
		end

		return Library:Notify({
			Title = "Interface",
			Content = "Callback error",
			SubContent = Event:sub(i + 1),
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
Elements.__namecall = function(Table, Key, ...)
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

function Library:CreateWindow(Config)
	assert(Config.Title, "Window - Missing Title")

	if Library.Window then
		print("You cannot create more than one window.")
		return
	end

	Library.MinimizeKey = Config.MinimizeKey or Enum.KeyCode.LeftControl
	Library.UseAcrylic = Config.Acrylic or false
	Library.Acrylic = Config.Acrylic or false
	Library.Theme = Config.Theme or "Dark"
	Library.ReducedMotion = Config.ReducedMotion or false
	Library.Transparency = Config.Transparency or false

	if Config.Acrylic then
		Acrylic.init()
	end

	local Window = require(Components.Window)({
		Parent = GUI,
		Size = Config.Size,
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		TabWidth = Config.TabWidth,
		TabStyle = Config.TabStyle,
		TabPosition = Config.TabPosition,
		SidebarCollapsible = Config.SidebarCollapsible,
		SidebarCollapsed = Config.SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons,
		MinimizeButton = Config.MinimizeButton or false,
		MinimizeButtonImage = Config.MinimizeButtonImage,
		MinimizeButtonSize = Config.MinimizeButtonSize,
	})

	Library.Window = Window
	Library:SetTheme(Library.Theme)
	Library:ToggleTransparency(Library.Transparency)

	return Window
end

function Library:SetTheme(Value)
	if Library.Window and table.find(Library.Themes, Value) then
		Library.Theme = Value
		Creator.UpdateTheme()
	end
end

function Library:SetReducedMotion(Value)
	Library.ReducedMotion = not not Value
end

function Library:Destroy()
	if Library.Window then
		Library.Unloaded = true
		if Library.UseAcrylic and Library.Window.AcrylicPaint and Library.Window.AcrylicPaint.Model then
			pcall(function() Library.Window.AcrylicPaint.Model:Destroy() end)
		end
		if Library.Window.MinimizeGui then
			pcall(function() Library.Window.MinimizeGui:Destroy() end)
		end
		if Library.Window.TabTooltip then
			pcall(function() Library.Window.TabTooltip:Destroy() end)
		end
		Creator.Disconnect()
		if Library.GUI and Library.GUI.Parent then
			pcall(function() Library.GUI:Destroy() end)
		end
		Library.Window = nil
	end
end

function Library:ToggleAcrylic(Value)
	if Library.Window then
		if Library.UseAcrylic then
			Library.Acrylic = Value
			Library.Window.AcrylicPaint.Model.Transparency = Value and 0.98 or 1
			if Value then
				Acrylic.Enable()
			else
				Acrylic.Disable()
			end
		end
	end
end

function Library:ToggleTransparency(Value)
	Library.Transparency = not not Value
	if Library.Window then
		Library.Window.AcrylicPaint.Frame.Background.BackgroundTransparency = Value and 0.35 or 0

		local sidebarTrans = Value and 1 or 0
		local contentTrans = Value and 0.7 or 0

		local function updateTrans(frame, trans)
			if frame then
				frame.BackgroundTransparency = trans
				for _, child in ipairs(frame:GetChildren()) do
					if child:IsA("Frame") and string.find(child.Name, "Cover") then
						child.BackgroundTransparency = trans
					end
				end
			end
		end

		updateTrans(Library.Window.SidebarBackground, sidebarTrans)
		updateTrans(Library.Window.TopTabBackground, sidebarTrans)
		updateTrans(Library.Window.ContentBackground, contentTrans)
	end
end

function Library:Notify(Config)
	return NotificationModule:New(Config)
end

if getgenv then
	getgenv().Fluent = Library
end

return Library
