# Pluent UI Documentation (v0.3)

Complete API reference for **Pluent**, a modern, lightweight Roblox Luau UI library by **Perfectus** featuring high-contrast carbon surfaces, **Left & Top tab navigation**, a **collapsible sidebar with hover tooltips**, **SubTabs**, **Section-level color theming**, **Slider ghost hover preview**, **Toggle hover anticipation**, **dynamic positional ordering (`Before` / `After` / `Index`)**, **Multi-Column Rows**, overflow-safe **Dropdowns**, and fluid zero-jitter Exponential/Quint animations.

---

## Table of Contents

1. [Installation](#1-installation)
2. [Creating a Window (Left & Top Tabs, Collapsible Sidebar)](#2-creating-a-window)
3. [Themes & Reduced Motion](#3-themes--reduced-motion)
4. [Tabs & SubTabs](#4-tabs--subtabs)
5. [Sections (Color Theming), Rows & Dividers](#5-sections-rows--dividers)
6. [Dynamic Positional Insertion & Reordering](#6-dynamic-positional-insertion--reordering)
7. [Elements](#7-elements)
   - [Paragraph](#paragraph)
   - [Button (Variants, Custom Color, Solid)](#button)
   - [Toggle (Hover Motion & Section Accent)](#toggle)
   - [Slider (Ghost Hover Preview)](#slider)
   - [Dropdown (Single, Multi, Icons, Colors, Select All)](#dropdown)
   - [Input](#input)
   - [Keybind](#keybind)
   - [Colorpicker](#colorpicker)
8. [Custom Text & Icon Colors](#8-custom-text--icon-colors)
9. [Notifications, Dialogs & TitleBar Tags](#9-notifications-dialogs--titlebar-tags)
10. [Addons (`SaveManager` & `InterfaceManager`)](#10-addons-savemanager--interfacemanager)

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
    TitleColor = Color3.fromRGB(246, 246, 250), -- Optional Color3 or "#RRGGBB"
    SubTitle = "v0.3",
    SubTitleColor = "#8ccfff",                  -- Optional Color3 or "#RRGGBB"
    SubTitlePosition = "Side",                  -- "Side" (default) or "Below"
    TabPosition = "Left",                       -- "Left" (sidebar) or "Top" (horizontal top bar)
    TabStyle = "Tabs",                          -- "Tabs" (default) or "Icons" (Left mode)
    TabWidth = 144,                             -- Expanded sidebar width (Left mode)
    SidebarCollapsible = true,                  -- Adds collapse toggle in TitleBar (Left mode)
    SidebarCollapsed = false,                   -- Start collapsed in icon-only mode (Left mode)
    ColoredTabIcons = false,                    -- Set true to keep ALL tab icons colored even when unselected
    Size = UDim2.fromOffset(600, 460),
    Acrylic = false,
    Transparency = false,
    ReducedMotion = false,                      -- Instant transitions without animation
    Theme = "Dark",                             -- "Dark", "Glacier", etc.
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,                      -- Draggable on-screen toggle button
})
```

### Top Tabs Mode (`TabPosition = "Top"`)
Setting `TabPosition = "Top"` moves navigation to a sleek horizontal scrolling tab bar directly below the TitleBar with an animated sliding pill + accent underline, expanding the content canvas to 100% width (ideal for compact or mobile screens).

### Collapsible Left Sidebar (`SidebarCollapsible = true`)
In `"Left"` mode, a toggle button in the top-left of the TitleBar smoothly collapses the sidebar to a `44px` icon-only rail (tabs without an icon display a clean centered first-letter initial). Hovering over any collapsed tab icon displays a floating tooltip with the tab's title.

### Window Methods
- `Window:SelectTab(indexOrName, instant?)` — Switches to a tab by index, title string, or tab reference.
- `Window:SetSidebarCollapsed(bool, instant?)` — Collapses or expands the left sidebar programmatically.
- `Window:ToggleSidebar()` — Toggles left sidebar collapse state.
- `Window:Minimize()` — Toggles window visibility with fluid veil cross-fade animation.
- `Window:Destroy()` — Unloads the UI, disconnects all signals, and destroys all GUIs/tooltips.
- `Window:SetTitle(text)` / `Window:SetSubtitle(text)`
- `Window:SetTitleColor(color)` / `Window:SetSubtitleColor(color)`
- `Window:Tag(config)` — Adds a pill tag to the TitleBar.
- `Window:Dialog(config)` — Opens a modal confirmation dialog.

---

## 3. Themes & Reduced Motion

All 16 themes are tuned for high-contrast dark/light legibility with adaptive hover feedback: **`Dark`**, **`Glacier`**, `Darker`, `Light`, `Aqua`, `Amethyst`, `Rose`, `Synthwave`, `Sakura`, `MidnightGold`, `Brasil`, `Emerald`, `Aero`, `Cosmic`, `Nord`, `Dracula`.

```lua
Pluent:SetTheme("Glacier")
Pluent:SetReducedMotion(true) -- Disables animations for instant transitions
```

---

## 4. Tabs & SubTabs

### Standard Tab

```lua
local MainTab = Window:AddTab({
    Title = "Main",
    Icon = "crosshair",          -- Lucide, solar:, geist:, gravity:, or rbxassetid://
    TitleColor = "#f4f4f6",      -- Optional (renders at exact original color when selected; boosts vibrancy on hover)
    IconColor = "#8ccfff",       -- Optional (inherits TitleColor if omitted; set false to keep neutral)
    InactiveIconColor = nil,     -- Optional specific icon color while tab is unselected
    ActiveIconColor = nil,       -- Optional specific icon color while tab is selected
    AlwaysColorIcon = false,     -- Optional: keep this tab's icon accent-colored even when unselected
    HeaderColor = "#8ccfff",     -- Optional header inside tab page
    Badge = {                    -- Optional pill badge (or call MainTab:AddBadge(config) later)
        Title = "NEW",
        Color = Color3.fromHex("#8ccfff"),
        TextColor = nil,         -- Optional auto-contrast
        Icon = nil,
    },
})

-- Runtime Badge updates:
local badge = MainTab:AddBadge({ Title = "HOT", Color = Color3.fromHex("#f87171") })
badge:SetTitle("v0.3")
badge:SetColor(Color3.fromHex("#3898ff"))
-- badge:Destroy()
```

### SubTabs (Segmented Pill Bar Inside a Tab)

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

-- Option B: Add SubTabs one by one at any time (full parity with Tab coloring + custom active PillColor & Accent)
local ExtraSub = MainTab:AddSubTab({
    Title = "Extra",
    Icon = "zap",
    TitleColor = "#34d399",        -- Exact color when selected; boosts vibrancy on hover
    IconColor = "#34d399",         -- Optional (inherits TitleColor if omitted; false for neutral)
    InactiveIconColor = nil,       -- Optional specific icon color while unselected
    ActiveIconColor = nil,         -- Optional specific icon color while selected
    AlwaysColorIcon = false,       -- Optional: keep icon accent-colored even when unselected
    PillColor = nil,               -- Optional custom active pill background color (alias: Color / BackgroundColor)
    Accent = nil,                  -- Optional default accent color inherited by elements inside this SubTab
})
ExtraSub:SetTitleColor("#34d399")
ExtraSub:SetIconColor("#34d399")
ExtraSub:SetPillColor("#1e3a2f")

MainTab:SelectSubTab("Rarities")
```

---

## 5. Sections, Rows & Dividers

### Section-Level Color Theming (`Accent` / `Color` / `ThemeColor`)
Assign an `Accent` (or `Color` / `ThemeColor`) to a Section and **every child element** inside that section (including nested Rows, Toggles, Sliders, Dropdowns, Buttons, Inputs, Keybinds, Colorpickers, and Paragraphs) automatically inherits that visual theme — ideal for grouping tiers like Easy (green), Medium (orange), and Hard (red):

```lua
local EasySec = MainTab:AddSection({
    Title = "Easy Dungeon",
    Accent = "#22c55e", -- Green: colors header pill + all child elements!
})
EasySec:AddToggle("EasyAuto", { Title = "Auto Easy", Default = true })
EasySec:AddSlider("EasySpeed", { Title = "Clear Speed", Default = 25, Min = 0, Max = 50, Rounding = 0 })

local MediumSec = MainTab:AddSection({
    Title = "Medium Dungeon",
    Accent = "#f59e0b", -- Orange
})
MediumSec:AddToggle("MedAuto", { Title = "Auto Medium", Default = false })

local HardSec = MainTab:AddSection({
    Title = "Hard Dungeon",
    Accent = "#ef4444", -- Red
})
HardSec:AddToggle("HardAuto", { Title = "Auto Hard", Default = false })
```

> Tip: If you only want to color the section title text without theming child elements, use `TitleColor` instead of `Accent`/`Color`.

### Multi-Column Rows (`AddRow`) & Dividers
```lua
local ToggleRow = EasySec:AddRow({ Gap = 6 }) -- optional Weights = { 0.6, 0.4 }
ToggleRow:AddToggle("AutoFarm", { Title = "Auto Farm", Default = false })
ToggleRow:AddToggle("AutoCollect", { Title = "Auto Collect", Default = true })

EasySec:AddDivider({ Width = 1 })
```

---

## 6. Dynamic Positional Insertion & Reordering

Every `Add*` method (`AddToggle`, `AddButton`, `AddSlider`, `AddDropdown`, `AddInput`, `AddKeybind`, `AddColorpicker`, `AddParagraph`, `AddDivider`, `AddRow`, `AddSection`) supports inserting directly at any position — not just at the bottom:

| Config Field | Description |
|---|---|
| `Before = elementOrSection` | Inserts immediately **above / before** the given element, section, or row. |
| `After = elementOrSection` | Inserts immediately **below / after** the given element, section, or row. |
| `Index = number` | 1-based position inside that container (`Index = 1` places at the very top). |
| `LayoutOrder = number` | Explicit numeric `LayoutOrder`. |

### Runtime Reordering Methods
Every returned Element, Section, and Row also exposes:
- `el:MoveBefore(target)` — Moves `el` immediately before `target`.
- `el:MoveAfter(target)` — Moves `el` immediately after `target`.
- `el:SetOrder(orderOrIndex, isIndex?)` — Updates order directly (pass `true` as 2nd arg for 1-based index).
- `el:GetOrder()` — Returns current `LayoutOrder`.
- `el:SetVisible(bool)` — Toggles visibility cleanly.
- `el:Destroy()` — Removes the element cleanly.

```lua
local First = EasySec:AddToggle("T1", { Title = "First", Default = false })
local Third = EasySec:AddToggle("T3", { Title = "Third", Default = false })

-- Insert dynamically right between First and Third:
local Second = EasySec:AddToggle("T2", { Title = "Second (Inserted)", Default = true, After = First })

-- Or move an existing element to the top:
Third:MoveBefore(First)
```

---

## 7. Elements

### Paragraph

```lua
local Status = Sec:AddParagraph({
    Title = "Status",
    TitleColor = "#8ccfff",
    Content = "Idle — Waiting for target",
    ContentColor = "#a7a7a7",
    Justify = "Left",
})
Status:SetDesc("Running")
Status:SetContentColor("#34d399")
```

### Button

Supports semantic variants (`"Primary"`, `"Success"`, `"Danger"`, `"Warning"`), per-button custom `Color` (e.g., red Delete button), optional `Solid = true` high-emphasis fill, adaptive hover contrast, and sliding icons:

```lua
-- Tinted red Delete button:
Sec:AddButton({
    Title = "Delete Profile",
    Description = "Permanently removes saved data",
    Color = "#ef4444",   -- Or Variant = "Danger"
    Icon = "trash-2",
    Callback = function() end,
})

-- Solid high-contrast custom button:
Sec:AddButton({
    Title = "Confirm Purchase",
    Color = "#22c55e",
    Solid = true,
    Icon = "check",
    Callback = function() end,
})
```

### Toggle

Features tactile pill-glide + thumb anticipation on hover/focus and inherits Section `Accent`:

```lua
local Toggle = Sec:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Description = "Smooth spring toggle with hover feel",
    Default = false,
    Accent = nil, -- Optional per-element accent override
    Callback = function(Value) end,
})
Toggle:SetValue(true)
```

### Slider

Includes **Ghost Hover Preview**: hovering your mouse over the unfilled region of the track (e.g., hovering at `40` while the slider is at `20/50`) renders a translucent ghost bar extension, ghost dot, and live value preview before clicking:

```lua
local Slider = Sec:AddSlider("WalkSpeed", {
    Title = "Walk Speed",
    Description = "Hover over the track to preview target value",
    Default = 20,
    Min = 0,
    Max = 50,
    Rounding = 0,
    Callback = function(Value) end,
})
```

### Dropdown

- Selected option's icon & color render inside the collapsed trigger box.
- Multi-select `Select All` / `Deselect All` pinned top pills (`AllowSelectAll = true`), plus `Dropdown:SelectAll()` and `Dropdown:DeselectAll()`.
- Symmetrical top/bottom spacing, zero scrollbar flash on short lists, zero leftover closing line, strict `ClipsDescendants` + viewport clamping + upward flip.
- Inline option tables (`{ Value, Label, Icon, Color, IconColor }`) or `ValueIcons` / `ValueColors` / `ValueIconColors` maps, plus `Search = true`, `AllowNull = true`, `CloseOnSelect = false`.

```lua
local RarityDrop = Sec:AddDropdown("KeepRarities", {
    Title = "Auto Keep Rarities",
    Multi = true,
    Search = true,
    AllowSelectAll = true,
    MaxHeight = 240,
    MaxWidth = 300,
    Values = {
        { Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
        { Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
        { Value = "Legendary", Label = "Legendary", Icon = "crown", Color = "#ffc48f" },
        { Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
    },
    Default = { "Legendary", "Mythic" },
})

RarityDrop:SelectAll()
RarityDrop:DeselectAll()
RarityDrop:SetValues({ "Rare", "Mythic" }) -- Replace values dynamically

local WorldDrop = Sec:AddDropdown("TargetWorld", {
    Title = "Target World",
    Values = { "1. Forest", "2. Glacier", "3. Inferno" },
    ValueIcons = { ["1. Forest"] = "trees", ["2. Glacier"] = "snowflake", ["3. Inferno"] = "flame" },
    ValueColors = { ["1. Forest"] = "#34d399", ["2. Glacier"] = "#8ccfff", ["3. Inferno"] = "#f87171" },
    ValueIconColors = { ["1. Forest"] = "#34d399" },
    Multi = false,
    AllowNull = false,
    CloseOnSelect = true,
    Default = "1. Forest",
})
```

### Input

```lua
Sec:AddInput("MinChance", {
    Title = "Min Chance",
    Placeholder = "e.g. 100k, 1.5m",
    Default = "100k",
    Numeric = false,
    MaxLength = 64,
    Callback = function(Text) end,
})
```

### Keybind

```lua
Sec:AddKeybind("ToggleFarmKey", {
    Title = "Farm Keybind",
    Mode = "Toggle", -- "Toggle" | "Hold" | "Always"
    Default = "F",
    Callback = function(State) end,
})
```

### Colorpicker

```lua
Sec:AddColorpicker("HighlightColor", {
    Title = "ESP Color",
    Default = Color3.fromRGB(56, 152, 255),
    Transparency = 0,
    Callback = function(Color) end,
})
```

---

## 8. Custom Text & Icon Colors

Every major component accepts either a `Color3` or a hex string (`"#RRGGBB"`), and `RichText = true` is enabled on labels:

| Component | Config Fields | Runtime Setters |
|---|---|---|
| `Window` | `TitleColor`, `SubTitleColor` | `Window:SetTitleColor(c)`, `Window:SetSubtitleColor(c)` |
| `Tab` | `TitleColor`, `IconColor`, `HeaderColor` | `Tab:SetTitleColor(c)`, `Tab:SetIconColor(c)`, `Tab:SetHeaderColor(c)` |
| `SubTab` | `TitleColor`, `IconColor` | `SubTab:SetTitleColor(c)`, `SubTab:SetIconColor(c)` |
| `Section` | `Accent` / `Color` / `ThemeColor`, `TitleColor` | `Section:SetAccent(c)`, `Section:SetTitleColor(c)` |
| `Paragraph` | `TitleColor`, `ContentColor`, `BackgroundColor` | `Para:SetTitleColor(c)`, `Para:SetContentColor(c)` |
| `Button` | `Variant`, `Color`, `Solid`, `TitleColor`, `DescriptionColor`, `IconColor` | `:SetColor(c)`, `:SetTitleColor(c)`, `:SetDescColor(c)`, `:SetIconColor(c)` |
| `Toggle` / `Slider` / `Input` / `Dropdown` / `Keybind` / `Colorpicker` | `Accent`, `TitleColor`, `DescriptionColor` | `:SetTitleColor(c)`, `:SetDescColor(c)` |
| `Notify` | `TitleColor`, `ContentColor`, `SubContentColor` | — |

---

## 9. Notifications, Dialogs & TitleBar Tags

```lua
Pluent:Notify({
    Title = "Saved",
    TitleColor = "#34d399",
    Content = "Configuration saved successfully.",
    SubContent = "Profile: Default",
    Duration = 4,
})

Window:Tag({
    Title = "v0.3",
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

## 10. Addons (`SaveManager` & `InterfaceManager`)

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
