--[[
    Pluent v0.3.0 — Complete Feature Showcase
    Demonstrates:
      - Left Collapsible Sidebar (icon-only mode + floating hover tooltips) OR Top Tab Bar (TabPosition = "Top")
      - Fluid zero-jitter Minimize & directional Tab transitions + ReducedMotion
      - Section-level Color Theming (Easy = Green, Medium = Orange, Hard = Red)
      - Slider Ghost Hover Preview (hover empty track to preview target value)
      - Toggle hover micro-motion + Adaptive Hover on Dark/Light/Custom buttons
      - Custom per-button colors (Red Delete button, Solid confirm button, Variants)
      - Dynamic positional insertion (Before / After / Index) & runtime reordering
      - SubTabs, Multi-Column Rows, Rich Dropdowns (short + long), SaveManager & InterfaceManager
]]

local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Options = Pluent.Options

local Window = Pluent:CreateWindow({
	Title = "Pluent",
	TitleColor = Color3.fromRGB(246, 246, 250),
	SubTitle = "v0.3",
	SubTitleColor = "#3898ff",
	TabPosition = "Left",        -- Change to "Top" for horizontal top tab navigation!
	SidebarCollapsible = true,   -- Collapse button in TitleBar -> icon-only mode + hover tooltips
	SidebarCollapsed = false,
	TabWidth = 148,
	Size = UDim2.fromOffset(620, 480),
	Acrylic = false,
	Transparency = false,
	Theme = "Dark",
	MinimizeKey = Enum.KeyCode.RightShift,
	MinimizeButton = true,
})

Window:Tag({
	Title = "v0.3.0",
	Icon = "sparkles",
	Color = Color3.fromHex("#3898ff"),
})

local Tabs = {
	Main = Window:AddTab({ Title = "Main", Icon = "crosshair" }),
	Dungeons = Window:AddTab({ Title = "Dungeons", Icon = "swords", Badge = { Title = "COLORED", Color = Color3.fromHex("#22c55e") } }),
	SubTabs = Window:AddTab({ Title = "SubTabs", Icon = "layers", TitleColor = "#8ccfff" }),
	Dynamic = Window:AddTab({ Title = "Dynamic", Icon = "zap", TitleColor = "#34d399" }),
	Settings = Window:AddTab({ Title = "Settings", Icon = "settings" }),
}

----------------------------------------------------------------
-- TAB 1: Main Controls (Toggle Hover, Slider Ghost Preview, Short & Long Dropdowns)
----------------------------------------------------------------
local MainSec = Tabs.Main:AddSection("Automation Controls")

local QuickRow = MainSec:AddRow({ Gap = 6 })
QuickRow:AddToggle("AutoFarm", {
	Title = "Auto Farm",
	Description = "Hover for tactile pill glide",
	Default = true,
})
QuickRow:AddToggle("AutoCollect", {
	Title = "Auto Collect",
	Description = "Instant pickup loop",
	Default = false,
})

MainSec:AddSlider("FarmRange", {
	Title = "Farm Range (Ghost Preview)",
	Description = "Hover anywhere on the unfilled track to preview target value before clicking.",
	Default = 20,
	Min = 0,
	Max = 50,
	Rounding = 0,
})

MainSec:AddDropdown("ShortMode", {
	Title = "Target Mode (Short Dropdown)",
	Description = "Symmetrical padding, zero scrollbar flash, clean close.",
	Values = { "Manual Input", "Auto: Strongest Hero", "Auto: Weakest Team Slot" },
	Default = "Manual Input",
})

local ActionRow = MainSec:AddRow({ Gap = 6 })
ActionRow:AddButton({
	Title = "Toggle Sidebar",
	Variant = "Primary",
	Icon = "panel-left",
	Callback = function()
		Window:ToggleSidebar()
	end,
})
ActionRow:AddButton({
	Title = "Delete Config",
	Color = "#ef4444", -- Custom red button!
	Icon = "trash-2",
	Callback = function()
		Window:Dialog({
			Title = "Delete Config",
			Content = "Are you sure you want to delete the active profile?",
			Buttons = {
				{ Title = "Delete", Callback = function()
					Pluent:Notify({ Title = "Deleted", TitleColor = "#ef4444", Content = "Profile deleted.", Duration = 3 })
				end },
				{ Title = "Cancel" },
			},
		})
	end,
})

MainSec:AddButton({
	Title = "Solid Green Confirm Button",
	Description = "High-emphasis solid custom color button with adaptive hover",
	Color = "#22c55e",
	Solid = true,
	Icon = "check",
	Callback = function()
		Pluent:Notify({ Title = "Confirmed", TitleColor = "#22c55e", Content = "Action executed!", Duration = 3 })
	end,
})

----------------------------------------------------------------
-- TAB 2: Section-Level Color Theming (Easy / Medium / Hard)
----------------------------------------------------------------
local EasySec = Tabs.Dungeons:AddSection({
	Title = "Easy Dungeon",
	Accent = "#22c55e", -- Green theme inherited by ALL child controls!
})
EasySec:AddToggle("EasyAuto", { Title = "Auto Easy Dungeon", Description = "All controls here inherit Green", Default = true })
EasySec:AddSlider("EasyDelay", { Title = "Easy Clear Speed", Default = 15, Min = 0, Max = 50, Rounding = 0 })
EasySec:AddDropdown("EasyBoss", {
	Title = "Easy Boss Filter",
	Values = { "Slime King", "Goblin Chief", "Forest Golem" },
	Default = "Slime King",
})

local MediumSec = Tabs.Dungeons:AddSection({
	Title = "Medium Dungeon",
	Accent = "#f59e0b", -- Orange/Amber theme!
})
MediumSec:AddToggle("MedAuto", { Title = "Auto Medium Dungeon", Description = "All controls here inherit Orange", Default = true })
MediumSec:AddSlider("MedDelay", { Title = "Medium Clear Speed", Default = 30, Min = 0, Max = 50, Rounding = 0 })

local HardSec = Tabs.Dungeons:AddSection({
	Title = "Hard Dungeon",
	Accent = "#ef4444", -- Red theme!
})
HardSec:AddToggle("HardAuto", { Title = "Auto Hard Dungeon", Description = "All controls here inherit Red", Default = true })
HardSec:AddSlider("HardDelay", { Title = "Hard Clear Speed", Default = 45, Min = 0, Max = 50, Rounding = 0 })
HardSec:AddButton({ Title = "Force Leave Hard Dungeon", Icon = "log-out", Callback = function() end })

----------------------------------------------------------------
-- TAB 3: SubTabs + Rich Multi-Dropdowns
----------------------------------------------------------------
local Sub = Tabs.SubTabs:AddSubTabBar({
	SubTabs = {
		{ Title = "Dropdowns", Icon = "list-checks" },
		{ Title = "Buttons", Icon = "mouse-pointer-click", TitleColor = "#8ccfff" },
		{ Title = "Colors", Icon = "sparkles", TitleColor = "#ffc48f" },
	},
	Default = "Dropdowns",
})

local DropSec = Sub.Dropdowns:AddSection({ Title = "Rich Multi-Dropdown", TitleColor = "#8ccfff" })
DropSec:AddDropdown("KeepRarities", {
	Title = "Auto Keep Rarities",
	Description = "Pinned Select All / Deselect All, live search, icons & colors.",
	Multi = true,
	Search = true,
	MaxHeight = 230,
	Values = {
		{ Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
		{ Value = "Uncommon", Label = "Uncommon", Icon = "leaf", Color = "#34d399" },
		{ Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
		{ Value = "Epic", Label = "Epic", Icon = "sparkles", Color = "#b69cff" },
		{ Value = "Legendary", Label = "Legendary", Icon = "crown", Color = "#ffc48f" },
		{ Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
		{ Value = "Secret", Label = "Secret Ultra Celestial Tier", Icon = "star", Color = "#f87171" },
	},
	Default = { "Legendary", "Mythic" },
})

DropSec:AddDropdown("TargetWorld", {
	Title = "Target World",
	Description = "Selected option icon & color appear right in the trigger.",
	Values = { "1. Forest", "2. Glacier", "3. Inferno" },
	ValueIcons = { ["1. Forest"] = "trees", ["2. Glacier"] = "snowflake", ["3. Inferno"] = "flame" },
	ValueColors = { ["1. Forest"] = "#34d399", ["2. Glacier"] = "#8ccfff", ["3. Inferno"] = "#f87171" },
	Multi = false,
	Default = "2. Glacier",
})

local BtnSec = Sub.Buttons:AddSection("Variants & Custom Colors")
local VarRow = BtnSec:AddRow({ Gap = 6 })
VarRow:AddButton({ Title = "Primary", Variant = "Primary", Icon = "sparkles", Callback = function() end })
VarRow:AddButton({ Title = "Success", Variant = "Success", Icon = "check", Callback = function() end })
VarRow:AddButton({ Title = "Danger", Variant = "Danger", Icon = "trash-2", Callback = function() end })
VarRow:AddButton({ Title = "Warning", Variant = "Warning", Icon = "alert-triangle", Callback = function() end })

local ColSec = Sub.Colors:AddSection({ Title = "Custom Colors & RichText", TitleColor = "#ffc48f" })
ColSec:AddParagraph({
	Title = "Live Status",
	TitleColor = "#8ccfff",
	Content = 'Status: <font color="#34d399"><b>Active</b></font>  •  Mode: <font color="#ffc48f"><b>Perfectus v0.3</b></font>',
	ContentColor = "#c4c4d0",
})
ColSec:AddInput("MinChance", { Title = "Min Chance", Placeholder = "e.g. 100k, 1.5m", Default = "100k" })
ColSec:AddKeybind("QuickKey", { Title = "Quick Toggle Key", Mode = "Toggle", Default = "F" })
ColSec:AddColorpicker("ESPColor", { Title = "ESP Color", Default = Color3.fromRGB(56, 152, 255) })

----------------------------------------------------------------
-- TAB 4: Dynamic Positional Insertion (Before / After / Index)
----------------------------------------------------------------
local DynSec = Tabs.Dynamic:AddSection({ Title = "Dynamic Positioning Sandbox", Accent = "#3898ff" })
local AnchorToggle = DynSec:AddToggle("AnchorToggle", {
	Title = "Anchor Toggle (Reference Element)",
	Description = "Use the buttons below to insert new toggles ABOVE, BELOW, or at Index 1!",
	Default = true,
})

local insertCounter = 0
local DynBtnRow = DynSec:AddRow({ Gap = 6 })
DynBtnRow:AddButton({
	Title = "Insert Above Anchor",
	Variant = "Success",
	Icon = "arrow-up",
	Callback = function()
		insertCounter = insertCounter + 1
		DynSec:AddToggle("DynAbove_" .. insertCounter, {
			Title = "Inserted Above #" .. insertCounter,
			Default = true,
			Before = AnchorToggle,
		})
	end,
})
DynBtnRow:AddButton({
	Title = "Insert Below Anchor",
	Variant = "Primary",
	Icon = "arrow-down",
	Callback = function()
		insertCounter = insertCounter + 1
		DynSec:AddToggle("DynBelow_" .. insertCounter, {
			Title = "Inserted Below #" .. insertCounter,
			Default = false,
			After = AnchorToggle,
		})
	end,
})
DynBtnRow:AddButton({
	Title = "Insert at Top (Index 1)",
	Variant = "Warning",
	Icon = "chevrons-up",
	Callback = function()
		insertCounter = insertCounter + 1
		DynSec:AddToggle("DynTop_" .. insertCounter, {
			Title = "Pinned Top #" .. insertCounter,
			Default = true,
			Index = 1,
		})
	end,
})

----------------------------------------------------------------
-- TAB 5: Settings (InterfaceManager + SaveManager)
----------------------------------------------------------------
SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})

InterfaceManager:SetFolder("PluentExample")
SaveManager:SetFolder("PluentExample/Game")

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

Window:SelectTab(1)
SaveManager:AutoLoad()

Pluent:Notify({
	Title = "Pluent v0.3 Loaded",
	TitleColor = "#3898ff",
	Content = "Try collapsing the sidebar, hovering sliders for ghost preview, or checking the Dungeons tab!",
	Duration = 5,
})
