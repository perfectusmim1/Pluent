local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "Pluent",
    TitleColor = Color3.fromRGB(244, 244, 246),
    SubTitle = "v0.2",
    SubTitleColor = "#8ccfff",
    SubTitlePosition = "Side",
    TabStyle = "Tabs",
    TabWidth = 142,
    Size = UDim2.fromOffset(580, 440),
    Acrylic = false,
    Transparency = false,
    Theme = "Dark", -- "Dark" or "Glacier" (PasteBlox-inspired), plus 14+ built-in themes
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

Window:Tag({
    Title = "v" .. Pluent.Version,
    Icon = "sparkles",
    Color = Color3.fromHex("#8ccfff"),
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
    Settings = Window:AddTab({
        Title = "Settings",
        Icon = "settings",
    }),
}

local Options = Pluent.Options

-- 1) SubTabs inside a Tab (sliding segmented pill bar)
local SubTabs = Tabs.Showcase:AddSubTabBar({
    SubTabs = {
        { Title = "Dropdowns", Icon = "list-checks" },
        { Title = "Buttons", Icon = "mouse-pointer-click", TitleColor = "#8ccfff" },
        { Title = "Colors", Icon = "palette", TitleColor = "#ffc48f" },
    },
    Default = "Dropdowns",
})

-- 2) Rich Multi-Dropdown with Select All / Deselect All, Icons & Custom Colors
local RaritySection = SubTabs.Dropdowns:AddSection({
    Title = "Rich Multi-Select",
    TitleColor = "#8ccfff",
})

local RarityDropdown = RaritySection:AddDropdown("RarityFilter", {
    Title = "Keep Rarities",
    Description = "Includes Select All / Deselect All, search, icons & custom text colors.",
    Multi = true,
    Search = true,
    MaxHeight = 230,
    Values = {
        { Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
        { Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
        { Value = "Epic", Label = "Epic", Icon = "sparkles", Color = "#b69cff" },
        { Value = "Legendary", Label = "Legendary", Icon = "crown", Color = Color3.fromRGB(255, 196, 143) },
        { Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
    },
    Default = { "Legendary", "Mythic" },
    Callback = function(Selected)
        local list = {}
        for k, v in pairs(Selected) do
            if v then table.insert(list, k) end
        end
        print("Selected rarities:", table.concat(list, ", "))
    end,
})

RaritySection:AddDropdown("WorldSelect", {
    Title = "Target World",
    Description = "Flat values with ValueIcons and ValueColors maps.",
    Values = { "1. Forest", "2. Glacier", "3. Inferno" },
    ValueIcons = {
        ["1. Forest"] = "trees",
        ["2. Glacier"] = "snowflake",
        ["3. Inferno"] = "flame",
    },
    ValueColors = {
        ["1. Forest"] = "#34d399",
        ["2. Glacier"] = "#8ccfff",
        ["3. Inferno"] = "#f87171",
    },
    Multi = false,
    Default = "2. Glacier",
})

-- 3) Soft Pill Button Variants
local BtnSection = SubTabs.Buttons:AddSection("Button Variants")

BtnSection:AddButton({
    Title = "Primary Action",
    Description = "Soft accent surface with pressable spring feel",
    Variant = "Primary",
    Icon = "sparkles",
    Callback = function()
        Pluent:Notify({
            Title = "Pluent",
            TitleColor = "#8ccfff",
            Content = "Primary action executed!",
            Duration = 3,
        })
    end,
})

BtnSection:AddButton({
    Title = "Success Action",
    Description = "Emerald semantic variant",
    Variant = "Success",
    Icon = "check",
    Callback = function()
        RarityDropdown:SelectAll()
    end,
})

BtnSection:AddButton({
    Title = "Danger Action",
    Description = "Coral semantic variant",
    Variant = "Danger",
    Icon = "trash-2",
    Callback = function()
        Window:Dialog({
            Title = "Confirm",
            Content = "Clear all selected rarities?",
            Buttons = {
                {
                    Title = "Yes",
                    Callback = function()
                        RarityDropdown:DeselectAll()
                    end,
                },
                { Title = "No" },
            },
        })
    end,
})

-- 4) Custom Colored Sections & Paragraphs
local ColorSection = SubTabs.Colors:AddSection({
    Title = "Custom Styled Section",
    TitleColor = "#34d399",
})

local StatusPara = ColorSection:AddParagraph({
    Title = "Live Status",
    TitleColor = "#ffc48f",
    Content = "Supports <font color=\"#8ccfff\">RichText</font>, TitleColor, and ContentColor.",
    ContentColor = "#d4d4d8",
})

-- 5) Standard Controls on Main Tab
local FarmSection = Tabs.Main:AddSection("Automation")

FarmSection:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Description = "Smooth spring toggle",
    Default = false,
    Callback = function(Value)
        StatusPara:SetDesc(Value and "Running Auto Farm" or "Idle")
        StatusPara:SetContentColor(Value and "#34d399" or "#a7a7a7")
    end,
})

FarmSection:AddSlider("FarmDelay", {
    Title = "Action Delay (s)",
    Default = 0.5,
    Min = 0.1,
    Max = 5,
    Rounding = 1,
})

FarmSection:AddInput("MinThreshold", {
    Title = "Min Chance",
    Placeholder = "e.g. 100k, 1.5m",
    Default = "100k",
    Numeric = false,
})

FarmSection:AddKeybind("QuickToggle", {
    Title = "Quick Toggle Key",
    Mode = "Toggle",
    Default = "F",
    Callback = function(State)
        print("Keybind:", State)
    end,
})

FarmSection:AddColorpicker("AccentPicker", {
    Title = "ESP Color",
    Default = Color3.fromRGB(140, 207, 255),
})

-- 6) Addons Setup
SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})
InterfaceManager:SetFolder("PluentHub")
SaveManager:SetFolder("PluentHub/Example")

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

Window:SelectTab(1)
SaveManager:AutoLoad()
