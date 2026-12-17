# Pluent UI Documentation (v0.2)

Complete API reference for **Pluent**, a lightweight, modernized Roblox Luau UI library by **Perfectus** featuring deep carbon surfaces, smooth Exponential/Quint animations, **SubTabs**, **AddRow** multi-column grouping, **Select All / Deselect All** overflow-safe **Dropdowns** with icon & color support, soft pill **Buttons**, and full **custom text/icon color** customization.

---

## Table of Contents

1. [Installation](#1-installation)
2. [Creating a Window](#2-creating-a-window)
3. [Themes](#3-themes)
4. [Tabs & SubTabs](#4-tabs--subtabs)
5. [Sections & Dividers](#5-sections--dividers)
6. [Elements](#6-elements)
   - [Paragraph](#paragraph)
   - [Button](#button)
   - [Toggle](#toggle)
   - [Slider](#slider)
   - [Dropdown (Single, Multi, Icons, Colors, Select All)](#dropdown)
   - [Input](#input)
   - [Keybind](#keybind)
   - [Colorpicker](#colorpicker)
7. [Custom Text & Icon Colors](#7-custom-text--icon-colors)
8. [Notifications, Dialogs & TitleBar Tags](#8-notifications-dialogs--titlebar-tags)
9. [Addons (`SaveManager` & `InterfaceManager`)](#9-addons-savemanager--interfacemanager)

---

## 1. Installation

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()
```

---

## 2. Creating a Window

```lua
local Window = Pluent:CreateWindow({
    Title = "My Hub",
    TitleColor = Color3.fromRGB(244, 244, 246), -- Optional Color3 or "#RRGGBB"
    SubTitle = "v0.2",
    SubTitleColor = "#8ccfff",                 -- Optional Color3 or "#RRGGBB"
    SubTitlePosition = "Side",                 -- "Side" (default) or "Below"
    TabStyle = "Tabs",                         -- "Tabs" (default) or "Icons"
    TabWidth = 140,                            -- 120 default for Tabs, 36 for Icons
    Size = UDim2.fromOffset(580, 440),
    Acrylic = false,
    Transparency = false,
    Theme = "Dark",                            -- "Dark", "Glacier", etc.
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,                     -- Draggable on-screen toggle button
})
```

### Window Methods
- `Window:SelectTab(index)` — Switches to a tab by numeric index.
- `Window:Minimize()` — Toggles window visibility with smooth scale animation.
- `Window:Destroy()` — Unloads the UI, disconnects signals, and destroys all GUIs.
- `Window:SetTitle(text)` / `Window:SetSubtitle(text)`
- `Window:SetTitleColor(color)` / `Window:SetSubtitleColor(color)`
- `Window:Tag(config)` — Adds a pill tag to the TitleBar.
- `Window:Dialog(config)` — Opens a modal confirmation dialog.

---

## 3. Themes

Default themes include Perfectus-crafted **`Dark`** and **`Glacier`**, plus `Darker`, `Light`, `Aqua`, `Amethyst`, `Rose`, `Synthwave`, `Sakura`, `MidnightGold`, `Brasil`, `Emerald`, `Aero`, `Cosmic`, `Nord`, `Dracula`.

```lua
Pluent:SetTheme("Glacier")
```

---

## 4. Tabs & SubTabs

### Standard Tab

```lua
local MainTab = Window:AddTab({
    Title = "Main",
    Icon = "crosshair",          -- Lucide, solar:, geist:, gravity:, or rbxassetid://
    TitleColor = "#f4f4f6",      -- Optional
    IconColor = "#8ccfff",       -- Optional
    HeaderColor = "#8ccfff",     -- Optional header inside tab page
    Badge = {                    -- Optional pill badge
        Title = "NEW",
        Color = Color3.fromHex("#8ccfff"),
    },
})
```

### SubTabs (Segmented Pill Bar Inside a Tab)

Add multiple sub-tabs inside any `Tab` with an animated sliding pill indicator:

```lua
-- Option A: Create a bar of SubTabs at once
local SubTabs = MainTab:AddSubTabBar({
    SubTabs = {
        { Title = "Farm", Icon = "sprout" },
        { Title = "Rarities", Icon = "gem", TitleColor = "#ffc48f" },
        { Title = "Misc", Icon = "wrench" },
    },
    Default = "Farm",
})

-- Option B: Add SubTabs one by one
local ExtraSub = MainTab:AddSubTab({
    Title = "Extra",
    Icon = "zap",
    TitleColor = "#34d399",
    IconColor = "#34d399",
})

-- Switch programmatically
MainTab:SelectSubTab("Rarities")
```

Both `Tab` and `SubTab` expose `:AddSection(...)` and all element methods (`:AddToggle`, `:AddButton`, `:AddDropdown`, `:AddSlider`, `:AddInput`, `:AddParagraph`, `:AddKeybind`, `:AddColorpicker`, `:AddDivider`).

---

## 5. Sections, Rows (Multi-Column) & Dividers

```lua
local Sec = SubTabs.Farm:AddSection({
    Title = "Auto Farm",
    TitleColor = "#8ccfff", -- Optional custom color
    Justify = "Left",       -- "Left" | "Center" | "Right"
})
Sec:SetTitle("Updated Section")
Sec:SetTitleColor("#34d399")

-- Place 2 or 3 elements side-by-side in a horizontal row (available on Tab, SubTab, and Section):
local ToggleRow = Sec:AddRow({ Gap = 6 }) -- optional Weights = { 0.6, 0.4 }
ToggleRow:AddToggle("AutoFarm", { Title = "Auto Farm", Default = false })
ToggleRow:AddToggle("AutoCollect", { Title = "Auto Collect", Default = true })

local ActionRow = Sec:AddRow({ Gap = 6 })
ActionRow:AddButton({ Title = "Rejoin", Variant = "Primary", Icon = "rotate-cw", Callback = function() end })
ActionRow:AddButton({ Title = "Server Hop", Icon = "shuffle", Callback = function() end })

Sec:AddDivider({ Width = 1 }) -- 0..1 scale or pixel width
```

---

## 6. Elements

### Paragraph

```lua
local Status = Sec:AddParagraph({
    Title = "Status",
    TitleColor = "#8ccfff",
    Content = "Idle — Waiting for target",
    ContentColor = "#a7a7a7",
    Justify = "Left",
})

Status:SetTitle("Status")
Status:SetDesc("Running")
Status:SetTitleColor("#34d399")
Status:SetContentColor("#f4f4f4")
```

### Button

```lua
local Btn = Sec:AddButton({
    Title = "Start Farming",
    Description = "Begins the main loop",
    Variant = "Primary", -- Optional: "Primary" | "Success" | "Danger"
    Icon = "play",       -- Lucide icon name, asset id, or false to hide
    IconPosition = "end",-- "end" (default) or "start"
    TitleColor = nil,    -- Optional Color3 / "#RRGGBB"
    IconColor = nil,     -- Optional Color3 / "#RRGGBB"
    Color = nil,         -- Optional custom surface Color3 / "#RRGGBB"
    Callback = function()
        print("Clicked!")
    end,
})
```

### Toggle

```lua
local Toggle = Sec:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    TitleColor = "#f4f4f6",
    Description = "Automatically farm nearest target",
    DescriptionColor = "#a7a7a7",
    Default = false,
    Callback = function(Value)
        print("AutoFarm:", Value)
    end,
})
Toggle:SetValue(true)
```

### Slider

```lua
local Slider = Sec:AddSlider("WalkSpeed", {
    Title = "Walk Speed",
    Description = "Adjust movement speed",
    Default = 16,
    Min = 16,
    Max = 120,
    Rounding = 0,
    Callback = function(Value)
        print("Speed:", Value)
    end,
})
```

### Dropdown

Dropdowns support:
- **Selected-Option Icon in Trigger Box:** Automatically renders the active option's icon and color inside the collapsed dropdown trigger (supports both single and multi-select).
- **Multi-select `Select All` / `Deselect All`** pinned top pills (`AllowSelectAll = true` by default).
- **Overflow-safe clipped panels** (`MaxWidth`, `MaxHeight`, viewport clamping, automatic upward flip when near bottom) with zero text-jitter height-expand animation.
- **Icon & Custom Color Options** either inline as tables or via `ValueIcons` / `ValueColors` maps.
- **Search** (`Search = true`).

```lua
-- Rich Multi-Select Dropdown with Icons, Custom Colors & Select All / Deselect All
local RarityDrop = SubTabs.Rarities:AddDropdown("KeepRarities", {
    Title = "Auto Keep Rarities",
    TitleColor = "#ffc48f",
    Description = "Selected items will be kept",
    Multi = true,
    Search = true,
    AllowSelectAll = true, -- Default true for Multi = true
    MaxHeight = 240,
    MaxWidth = 300,
    Values = {
        { Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
        { Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
        { Value = "Epic", Label = "Epic", Icon = "sparkles", Color = "#b69cff" },
        { Value = "Legendary", Label = "Legendary", Icon = "crown", Color = Color3.fromRGB(255, 196, 143) },
        { Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
    },
    Default = { "Legendary", "Mythic" },
    Callback = function(SelectedMap)
        -- SelectedMap is { ["Legendary"] = true, ["Mythic"] = true }
    end,
})

-- Programmatic helpers:
RarityDrop:SelectAll()
RarityDrop:DeselectAll()
RarityDrop:SetValue({ "Rare", "Mythic" }) -- Accepts array or set table

-- Flat list with ValueIcons / ValueColors maps:
local WorldDrop = Sec:AddDropdown("TargetWorld", {
    Title = "Target World",
    Values = { "1. Forest", "2. Glacier", "3. Inferno" },
    ValueIcons = { ["1. Forest"] = "trees", ["2. Glacier"] = "snowflake", ["3. Inferno"] = "flame" },
    ValueColors = { ["1. Forest"] = "#34d399", ["2. Glacier"] = "#8ccfff", ["3. Inferno"] = "#f87171" },
    Multi = false,
    Default = "1. Forest",
})
```

### Input

```lua
local Input = Sec:AddInput("MinChance", {
    Title = "Min Chance",
    Placeholder = "e.g. 100k, 1.5m",
    Default = "100k",
    Numeric = false,
    Finished = false,
    MaxLength = 64,
    Callback = function(Text)
        print("Input:", Text)
    end,
})
```

### Keybind

```lua
local Keybind = Sec:AddKeybind("ToggleFarmKey", {
    Title = "Farm Keybind",
    Mode = "Toggle", -- "Toggle" | "Hold" | "Always"
    Default = "F",
    Callback = function(State)
        print("Keybind state:", State)
    end,
})
```

### Colorpicker

```lua
local Picker = Sec:AddColorpicker("HighlightColor", {
    Title = "ESP Color",
    Default = Color3.fromRGB(140, 207, 255),
    Transparency = 0,
    Callback = function(Color)
        print("Picked:", Color)
    end,
})
```

---

## 7. Custom Text & Icon Colors

Every major component accepts either a `Color3` or a hex string (`"#RRGGBB"`), plus `RichText = true` is enabled on labels:

| Component | Config Fields | Runtime Setters |
|---|---|---|
| `Window` | `TitleColor`, `SubTitleColor` | `Window:SetTitleColor(c)`, `Window:SetSubtitleColor(c)` |
| `Tab` | `TitleColor`, `IconColor`, `HeaderColor` | `Tab:SetTitleColor(c)`, `Tab:SetIconColor(c)`, `Tab:SetHeaderColor(c)` |
| `SubTab` | `TitleColor`, `IconColor` | `SubTab:SetTitleColor(c)`, `SubTab:SetIconColor(c)` |
| `Section` | `TitleColor` | `Section:SetTitleColor(c)` |
| `Paragraph` | `TitleColor`, `ContentColor` | `Para:SetTitleColor(c)`, `Para:SetContentColor(c)` |
| `Button` / `Toggle` / `Slider` / `Input` / `Dropdown` / `Keybind` / `Colorpicker` | `TitleColor`, `DescriptionColor` | `:SetTitleColor(c)`, `:SetDescColor(c)` |
| `Notify` | `TitleColor`, `ContentColor`, `SubContentColor` | — |

---

## 8. Notifications, Dialogs & TitleBar Tags

```lua
Pluent:Notify({
    Title = "Saved",
    TitleColor = "#34d399",
    Content = "Configuration saved successfully.",
    SubContent = "Profile: Default",
    Duration = 4,
})

Window:Tag({
    Title = "PRO",
    Icon = "sparkles",
    Color = Color3.fromHex("#8ccfff"),
})

Window:Dialog({
    Title = "Confirm Reset",
    Content = "Reset all settings to default?",
    Buttons = {
        { Title = "Confirm", Callback = function() end },
        { Title = "Cancel" },
    },
})
```

---

## 9. Addons (`SaveManager` & `InterfaceManager`)

```lua
SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})

InterfaceManager:SetFolder("MyHub")
SaveManager:SetFolder("MyHub/GameName")

InterfaceManager:BuildInterfaceSection(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)

Window:SelectTab(1)
SaveManager:AutoLoad()
```
