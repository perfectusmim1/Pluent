local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "Pluent",
    TitleColor = Color3.fromRGB(244, 244, 246),
    SubTitle = "Showcase",
    SubTitleColor = "#8ccfff",
    SubTitlePosition = "Side", -- "Side" or "Below"
    TabStyle = "Tabs",         -- "Tabs" or "Icons"
    TabWidth = 148,
    Size = UDim2.fromOffset(600, 460),
    Acrylic = false,
    Transparency = false,
    Theme = "Dark",            -- "Dark" or "Glacier" (PasteBlox-inspired), plus 14+ themes
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

local VersionTag = Window:Tag({
    Title = "v" .. Pluent.Version,
    Icon = "sparkles",
    Color = Color3.fromHex("#8ccfff"),
})

local StatusTag = Window:Tag({
    Title = "Idle",
    Icon = "activity",
    Color = Color3.fromHex("#34d399"),
})

local Tabs = {
    Main = Window:AddTab({
        Title = "Main",
        Icon = "crosshair",
        TitleColor = "#f4f4f6",
    }),
    Showcase = Window:AddTab({
        Title = "SubTabs",
        Icon = "layers",
        TitleColor = "#8ccfff",
        Badge = { Title = "NEW", Color = Color3.fromHex("#8ccfff") },
    }),
    Themes = Window:AddTab({
        Title = "Themes",
        Icon = "palette",
    }),
    Settings = Window:AddTab({
        Title = "Settings",
        Icon = "settings",
    }),
}

local Options = Pluent.Options

----------------------------------------------------------------
-- TAB 1: MAIN (Standard Controls, Live Status, Notifications)
----------------------------------------------------------------
local OverviewSec = Tabs.Main:AddSection({
    Title = "Live Overview",
    TitleColor = "#8ccfff",
})

local LiveStatus = OverviewSec:AddParagraph({
    Title = "Hub Status",
    TitleColor = "#f4f4f6",
    Content = "State: <font color=\"#a7a7a7\">Idle</font>  |  Delay: <b>0.5s</b>  |  Target: <b>2. Glacier</b>",
    ContentColor = "#c8c8d0",
})

local FarmSec = Tabs.Main:AddSection("Automation Controls")

-- Side-by-side 2-Column Toggles (AddRow)
local ToggleRow = FarmSec:AddRow({ Gap = 6 })
local AutoFarmToggle = ToggleRow:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Default = false,
    Callback = function(Value)
        StatusTag:SetTitle(Value and "Active" or "Idle")
        StatusTag:SetColor(Value and Color3.fromHex("#34d399") or Color3.fromHex("#a7a7a7"))
        LiveStatus:SetDesc(
            string.format(
                "State: <font color=\"%s\">%s</font>  |  Delay: <b>%ss</b>",
                Value and "#34d399" or "#a7a7a7",
                Value and "Farming" or "Idle",
                tostring(Options.FarmDelay and Options.FarmDelay.Value or 0.5)
            )
        )
    end,
})
ToggleRow:AddToggle("AutoCollect", {
    Title = "Auto Collect",
    Default = true,
})

FarmSec:AddSlider("FarmDelay", {
    Title = "Action Delay (s)",
    Description = "Refined slim rail with smooth thumb expansion while dragging",
    Default = 0.5,
    Min = 0.1,
    Max = 5,
    Rounding = 1,
    Callback = function(Value)
        if AutoFarmToggle and AutoFarmToggle.Value then
            LiveStatus:SetDesc(string.format("State: <font color=\"#34d399\">Farming</font>  |  Delay: <b>%ss</b>", tostring(Value)))
        end
    end,
})

FarmSec:AddInput("MinThreshold", {
    Title = "Min Chance (1 in X)",
    Description = "Supports shorthand text like 100k, 1.5m, 10b",
    Placeholder = "e.g. 100k, 1.5m",
    Default = "100k",
    Numeric = false,
    Callback = function(Text)
        print("Threshold:", Text)
    end,
})

FarmSec:AddKeybind("QuickToggle", {
    Title = "Toggle Auto Farm Key",
    Description = "Press key to toggle Auto Farm on/off",
    Mode = "Toggle",
    Default = "F",
    Callback = function()
        AutoFarmToggle:SetValue(not AutoFarmToggle.Value)
    end,
})

FarmSec:AddColorpicker("HighlightColor", {
    Title = "Highlight Color",
    Description = "Colorpicker with optional transparency",
    Default = Color3.fromRGB(140, 207, 255),
    Transparency = 0,
    Callback = function(Color)
        VersionTag:SetColor(Color)
    end,
})

Tabs.Main:AddDivider({ Width = 1 })

local NotifSec = Tabs.Main:AddSection("Notifications & Dialogs")

NotifSec:AddButton({
    Title = "Success Notification",
    Description = "Triggers a custom-colored toast notification",
    Variant = "Success",
    Icon = "circle-check",
    Callback = function()
        Pluent:Notify({
            Title = "Drop Collected",
            TitleColor = "#34d399",
            Content = "Found <font color=\"#ff7eb6\"><b>Mythic Crystal</b></font> (1 in 250k)",
            SubContent = "Auto-locked in inventory",
            Duration = 4,
        })
    end,
})

NotifSec:AddButton({
    Title = "Open Confirm Dialog",
    Description = "Zero text-jitter drift + fade modal dialog",
    Variant = "Primary",
    Icon = "message-square",
    Callback = function()
        Window:Dialog({
            Title = "Reset Session",
            Content = "Are you sure you want to reset all session counters? This action cannot be undone.",
            Buttons = {
                {
                    Title = "Confirm",
                    Callback = function()
                        Pluent:Notify({ Title = "Reset", TitleColor = "#8ccfff", Content = "Counters cleared.", Duration = 3 })
                    end,
                },
                { Title = "Cancel" },
            },
        })
    end,
})

----------------------------------------------------------------
-- TAB 2: SUBTABS (Dropdowns, Buttons, Colors, Dynamic APIs)
----------------------------------------------------------------
local SubTabs = Tabs.Showcase:AddSubTabBar({
    SubTabs = {
        { Title = "Dropdowns", Icon = "list-checks" },
        { Title = "Buttons", Icon = "mouse-pointer-click", TitleColor = "#8ccfff" },
        { Title = "Colors", Icon = "sparkles", TitleColor = "#ffc48f" },
        { Title = "Dynamic", Icon = "zap", TitleColor = "#34d399" },
    },
    Default = "Dropdowns",
})

-- SubTab 2.1: Dropdowns
local DropSec = SubTabs.Dropdowns:AddSection({
    Title = "Rich Dropdowns (Selected Icon + Select All + Overflow Safe)",
    TitleColor = "#8ccfff",
})

local RarityDropdown = DropSec:AddDropdown("RarityFilter", {
    Title = "Auto Keep Rarities",
    Description = "Pinned Select All / Deselect All, live search, icons & custom text colors.",
    Multi = true,
    Search = true,
    MaxHeight = 230,
    MaxWidth = 300,
    Values = {
        { Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
        { Value = "Uncommon", Label = "Uncommon", Icon = "leaf", Color = "#34d399" },
        { Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
        { Value = "Epic", Label = "Epic", Icon = "sparkles", Color = "#b69cff" },
        { Value = "Legendary", Label = "Legendary", Icon = "crown", Color = Color3.fromRGB(255, 196, 143) },
        { Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
        { Value = "Secret", Label = "Secret Ultra Rare Celestial Tier (Clamped Width Test)", Icon = "star", Color = "#f87171" },
    },
    Default = { "Legendary", "Mythic" },
    Callback = function(Selected)
        local items = {}
        for k, v in pairs(Selected) do
            if v then table.insert(items, k) end
        end
        print("Selected rarities:", table.concat(items, ", "))
    end,
})

local WorldDropdown = DropSec:AddDropdown("TargetWorld", {
    Title = "Target World",
    Description = "Shows selected option's icon & color directly inside the trigger box.",
    Values = { "1. Forest", "2. Glacier", "3. Inferno", "4. Void Citadel", "5. Astral Peak" },
    ValueIcons = {
        ["1. Forest"] = "trees",
        ["2. Glacier"] = "snowflake",
        ["3. Inferno"] = "flame",
        ["4. Void Citadel"] = "moon",
        ["5. Astral Peak"] = "sparkles",
    },
    ValueColors = {
        ["1. Forest"] = "#34d399",
        ["2. Glacier"] = "#8ccfff",
        ["3. Inferno"] = "#f87171",
        ["4. Void Citadel"] = "#b69cff",
        ["5. Astral Peak"] = "#ffc48f",
    },
    Multi = false,
    Default = "2. Glacier",
})

local QuickActionsRow = DropSec:AddRow({ Gap = 6 })
QuickActionsRow:AddButton({
    Title = "Select All",
    Variant = "Success",
    Icon = "check-check",
    Callback = function()
        RarityDropdown:SelectAll()
    end,
})
QuickActionsRow:AddButton({
    Title = "Deselect All",
    Variant = "Danger",
    Icon = "x",
    Callback = function()
        RarityDropdown:DeselectAll()
    end,
})

-- SubTab 2.2: Buttons & Multi-Column Rows
local BtnSec = SubTabs.Buttons:AddSection("Button Variants & Multi-Column Rows")

local TripleRow = BtnSec:AddRow({ Gap = 6 })
TripleRow:AddButton({
    Title = "Primary",
    Variant = "Primary",
    Icon = "sparkles",
    Callback = function()
        Pluent:Notify({ Title = "Primary", TitleColor = "#8ccfff", Content = "Primary row button clicked!", Duration = 2 })
    end,
})
TripleRow:AddButton({
    Title = "Success",
    Variant = "Success",
    Icon = "check",
    Callback = function()
        Pluent:Notify({ Title = "Success", TitleColor = "#34d399", Content = "Success row button clicked!", Duration = 2 })
    end,
})
TripleRow:AddButton({
    Title = "Danger",
    Variant = "Danger",
    Icon = "trash-2",
    Callback = function()
        Window:Dialog({
            Title = "Delete Preset?",
            Content = "This demonstrates a Danger row button paired with a zero-jitter Confirm dialog.",
            Buttons = {
                { Title = "Delete", Callback = function() end },
                { Title = "Keep" },
            },
        })
    end,
})

BtnSec:AddButton({
    Title = "Default Soft Surface Button",
    Description = "Clean carbon surface with subtle border & icon slide on hover",
    Icon = "arrow-right",
    Callback = function()
        Pluent:Notify({ Title = "Button", Content = "Default button clicked.", Duration = 2 })
    end,
})

BtnSec:AddButton({
    Title = "Primary Accent Button",
    Description = "Soft accent surface with crisp hover border highlight",
    Variant = "Primary",
    Icon = "sparkles",
    Callback = function()
        Pluent:Notify({ Title = "Primary", TitleColor = "#8ccfff", Content = "Primary action executed!", Duration = 2 })
    end,
})

BtnSec:AddButton({
    Title = "Success Variant Button",
    Description = "Emerald semantic tint for positive confirmations",
    Variant = "Success",
    Icon = "check",
    Callback = function()
        Pluent:Notify({ Title = "Success", TitleColor = "#34d399", Content = "Operation succeeded!", Duration = 2 })
    end,
})

BtnSec:AddButton({
    Title = "Danger Variant Button",
    Description = "Coral semantic tint for destructive actions",
    Variant = "Danger",
    Icon = "trash-2",
    Callback = function()
        Window:Dialog({
            Title = "Delete Preset?",
            Content = "This demonstrates a Danger button paired with a Confirm dialog.",
            Buttons = {
                { Title = "Delete", Callback = function() end },
                { Title = "Keep" },
            },
        })
    end,
})

BtnSec:AddButton({
    Title = "Custom Color & Leading Icon",
    Description = "IconPosition = \"start\" with custom Lavender color",
    Color = "#b69cff",
    TitleColor = "#d8ccff",
    IconColor = "#d8ccff",
    Icon = "wand-2",
    IconPosition = "start",
    Callback = function() end,
})

BtnSec:AddButton({
    Title = "Minimal Text-Only Button (Icon = false)",
    Icon = false,
    Callback = function() end,
})

-- SubTab 2.3: Custom Typography & Colors
local ColorSec = SubTabs.Colors:AddSection({
    Title = "Custom Text & Icon Colors",
    TitleColor = "#ffc48f",
})

local DemoPara = ColorSec:AddParagraph({
    Title = "RichText & Custom Color Card",
    TitleColor = "#8ccfff",
    Content = "Mix <font color=\"#34d399\"><b>Emerald</b></font>, <font color=\"#ff7eb6\"><b>Bubblegum</b></font>, and <font color=\"#ffc48f\"><b>Peach</b></font> inline, or update colors live via setters.",
    ContentColor = "#d4d4d8",
})

ColorSec:AddButton({
    Title = "Tint Window & Section Colors (Peach / Pink)",
    Icon = "paintbrush",
    Callback = function()
        Window:SetTitleColor("#ffc48f")
        Window:SetSubtitleColor("#ff7eb6")
        ColorSec:SetTitleColor("#ff7eb6")
        DemoPara:SetTitleColor("#34d399")
        DemoPara:SetContentColor("#f4f4f6")
    end,
})

ColorSec:AddButton({
    Title = "Reset Colors to Theme Defaults",
    Icon = "rotate-ccw",
    Callback = function()
        Window:SetTitleColor(nil)
        Window:SetSubtitleColor("#8ccfff")
        ColorSec:SetTitleColor("#ffc48f")
        DemoPara:SetTitleColor("#8ccfff")
        DemoPara:SetContentColor("#d4d4d8")
    end,
})

-- SubTab 2.4: Dynamic Runtime Updates
local DynSec = SubTabs.Dynamic:AddSection({
    Title = "Dynamic Runtime Controls",
    TitleColor = "#34d399",
})

local addedExtraSub = false
DynSec:AddButton({
    Title = "Add a New SubTab Dynamically",
    Description = "Calls Tabs.Showcase:AddSubTab(...) at runtime",
    Variant = "Primary",
    Icon = "plus",
    Callback = function()
        if addedExtraSub then
            Tabs.Showcase:SelectSubTab("Bonus")
            return
        end
        addedExtraSub = true
        local BonusSub = Tabs.Showcase:AddSubTab({
            Title = "Bonus",
            Icon = "gift",
            TitleColor = "#ff7eb6",
        })
        BonusSub:AddParagraph({
            Title = "Dynamically Created SubTab",
            TitleColor = "#ff7eb6",
            Content = "This SubTab was appended live and the sliding pill indicator automatically adapts.",
        })
        Tabs.Showcase:SelectSubTab("Bonus")
    end,
})

DynSec:AddButton({
    Title = "Add Event World to Dropdown",
    Description = "Appends a new colored + icon option via SetValues()",
    Icon = "sparkles",
    Callback = function()
        WorldDropdown:SetValues({
            { Value = "1. Forest", Label = "1. Forest", Icon = "trees", Color = "#34d399" },
            { Value = "2. Glacier", Label = "2. Glacier", Icon = "snowflake", Color = "#8ccfff" },
            { Value = "3. Inferno", Label = "3. Inferno", Icon = "flame", Color = "#f87171" },
            { Value = "6. Eclipse Event", Label = "6. Eclipse Event", Icon = "eclipse", Color = "#ff7eb6" },
        })
        WorldDropdown:SetValue("6. Eclipse Event")
    end,
})

----------------------------------------------------------------
-- TAB 3: THEMES (Quick Theme Switcher)
----------------------------------------------------------------
local ThemeSec = Tabs.Themes:AddSection({
    Title = "Theme Presets",
    TitleColor = "#8ccfff",
})

ThemeSec:AddParagraph({
    Title = "PasteBlox-Inspired Dark & Glacier",
    Content = "Switch themes live to preview carbon stepping, borders, and accent contrast.",
})

for _, themeName in ipairs({ "Dark", "Glacier", "Darker", "Dracula", "Nord", "Rose", "Amethyst", "Light" }) do
    ThemeSec:AddButton({
        Title = "Apply " .. themeName .. " Theme",
        Icon = "swatch-book",
        Callback = function()
            Pluent:SetTheme(themeName)
        end,
    })
end

----------------------------------------------------------------
-- TAB 4: SETTINGS (InterfaceManager & SaveManager)
----------------------------------------------------------------
SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})
InterfaceManager:SetFolder("PluentHub")
SaveManager:SetFolder("PluentHub/Showcase")

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

Window:SelectTab(1)
SaveManager:AutoLoad()
