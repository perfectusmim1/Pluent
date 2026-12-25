# Pluent UI Documentation (v1.0)

Complete API reference for **Pluent v1.0**, rebuilt with a warm opaque tonal surface system (20 audited themes + 10 live accent presets), unified closed-form analytical springs (`src/Motion.lua`, zero `TweenService`, zero idle CPU), a sheet-on-tray shell (full-height collapsible left sidebar + floating right canvas sheet + `TabPosition = "Top"`), logo-brick opening morph, Window ↔ Floating Pill minimize, Ctrl+K Global Quick Search, collapsible grouped flat-row sections, `AddSegmented`, `AddCode`, redesigned `CardGrid`, and verified offline MIT Lucide icons.

### What's New in v1.0

| API / Option | Description |
| :--- | :--- |
| `Pluent:SetTheme(name)` | Switches among 20 WCAG-audited themes (`Baseplate`, `Midnight`, `Forest`, `Daylight`, `Dark`, `Glacier`, `Nord`, `Dracula`, …) with live spring color blending. |
| `Pluent:SetAccent(name)` | Overrides the active accent (`Theme`, `Azure`, `Amber`, `Iris`, `Glacier`, `Emerald`, `Orange`, `Coral`, `Rose`, `Mono`) without affecting surface contrast. |
| `Pluent:SetScale(scale)` | Scales the entire UI stage cleanly (`0.75` – `1.30`) with viewport auto-clamping. |
| `Pluent:AuditTheme()` | Audits every theme surface/text contrast pair against WCAG ≥ 4.5:1. |
| `Window:OpenSearch()` | Opens the `Ctrl+K` Global Quick-Search command palette across all tabs & controls. |
| `Window:Dock()` / `Window:Restore()` | One-shape morph between full Window and draggable top-center Floating Pill. |
| `Tab:AddSection({ Collapsible = true, DefaultOpen = true })` | Zero-snap spring collapsible grouped flat-row section card. |
| `Section:AddSegmented(idx, { Title, Values, ValueColors, Default, Callback })` | Recessed track segmented control with bouncing soft-tinted sliding pill, optional per-option `Color`/`ValueColors`/`Icon`, and `SaveManager` support. |
| `Section:AddCode({ Title, Language, Code })` | Syntax-highlighted Luau code block with verified clipboard Copy button. |
| `Slider({ Suffix = "m" })` | Appends a unit suffix to the tabular `RobotoMono` readout pill and floating Grab Readout Bubble. |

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
   - [CardGrid (Responsive Inventory Cards & Action Sheet)](#cardgrid)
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

### Live Summary Cards (`AddStatRow`)

```lua
local Stats = Sec:AddStatRow("CombatStats", {
    Items = {
        { Id = "stage", Label = "Stage", Value = "1,307", Sub = "Normal", Icon = "flag", Color = "#38bdf8" },
        { Id = "dps", Label = "Team DPS", Value = "2.3k", Sub = "+12%", Icon = "swords", Color = "#ef4444" },
        { Id = "shards", Label = "Shards", Value = "4.2k", Icon = "sparkles", Color = "#c084fc" },
    },
})
Stats:Set("stage", "1,308", "Boss Wave")
Stats:SetValues({ dps = "2.9k", shards = { Value = "4.5k", Sub = "+300" } })
```

### Spring Progress Bar (`AddProgressBar`)

```lua
local Goal = Sec:AddProgressBar("SoulGoal", {
    Title = "Soul Goal",
    Description = "765m / 1b collected",
    Value = 765,
    Max = 1000,
    Color = "#38bdf8",
    ShowPercent = true, -- or pass Format = function(val, max, pct) ... end
})
Goal:SetValue(820, 1000)
Goal:SetProgress(0.95)
```

### Confirmable Buttons (`Confirm = true`)

```lua
Sec:AddButton({
    Title = "Unload Script",
    Variant = "Danger",
    Confirm = { Text = "Click again to confirm", Duration = 3 }, -- or Confirm = true
    Callback = function()
        Window:Destroy()
    end,
})
```

### Toast Action Buttons & Hover-Pause Progress (`Notify`)

```lua
Pluent:Notify({
    Title = "Session Reset",
    Content = "Temporary counters cleared.",
    Tone = "Danger",
    Duration = 5,
    Actions = {
        { Title = "Undo", Variant = "Primary", Callback = function() end },
        { Title = "Dismiss" },
    },
})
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
- Selected option rows render with a persistent tinted surface, soft inner rim, and filled high-contrast `18×18` check badge (or multi-select checkboxes), while unselected rows gently dim until hovered or focused for instant at-a-glance readability in multi-colored lists.
- Multi-select `Select All` / `Deselect All` pinned top pills (`AllowSelectAll = true`), plus `Dropdown:SelectAll()` and `Dropdown:DeselectAll()`.
- Symmetrical top/bottom spacing, zero scrollbar flash on short lists, zero leftover closing line, strict `ClipsDescendants` + viewport clamping + upward flip.
- Inline option tables (`{ Value, Label, Icon, Color, IconColor }`) or `ValueIcons` / `ValueColors` / `ValueIconColors` maps, plus `Search = true`, `AllowNull = true`, `CloseOnSelect = false`.
- Searchable dropdowns stay open while actively filtering (`SearchFilter ~= ""`) unless `CloseOnSelect = true` is explicitly set, include a clear (`x`) button, preserve search text on `SetValues()`, and use a full-screen dismiss overlay so clicking options never mis-closes.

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

### Segmented

Recessed track segmented switcher with a bouncing soft-tinted sliding `TactilePill`. Supports plain string options or inline tables (`{ Value, Label, Icon, Color, IconColor }`), `ValueColors` / `ValueIconColors` / `ValueIcons` maps, semantic tokens (`"Success"`, `"Warning"`, `"Danger"`, `"Info"`, `"Accent"`), and optional `TintInactive = true`.

```lua
Sec:AddSegmented("ESPDensity", {
    Title = "ESP Density",
    Description = "4-option color-coded switcher",
    Values = { "Off", "Low", "High", "Ultra" },
    ValueColors = {
        Low = "#5CCB8F",   -- or "Success"
        High = "#E6B655",  -- or "Warning"
        Ultra = "#F68D81", -- or "Danger"
    },
    Default = "Low",
    Callback = function(v) end,
})
```

### CardGrid

Responsive card grid that automatically recalculates column count and card widths from the available UI width (e.g., when resizing the window, collapsing the sidebar, or switching between PC and mobile). Supports real images (`rbxassetid://`, numeric asset ID, `rbxthumb://`, `https://` async cached via `getcustomasset`), icon-pack glyphs, monogram fallbacks, custom rarity/accent colors, optional badges, selected & locked states, optional search bar and filter pills, and a compact script-bound Action Sheet popup when clicking a card.

```lua
local PetGrid = Sec:AddCardGrid("PetInventory", {
    MinCardWidth = 116,         -- Responsive auto-columns (or pass fixed Columns = 3)
    MinColumns = 1,
    MaxColumns = 8,
    Gap = 8,
    MediaAspect = 0.62,         -- Or explicit CardHeight = 148
    ShowMediaWell = nil,        -- Auto when any card has Image/Icon
    Search = true,              -- Optional search bar (with clear button)
    SearchPlaceholder = "Search pets...",
    Filters = {                 -- Optional filter pills
        { Value = "All", Label = "All" },
        { Value = "Mythic", Label = "Mythic", Color = "#ff7eb6" },
        { Value = "Legendary", Label = "Legendary", Color = "#ffc48f" },
    },
    EmptyText = "No matching pets",
    -- Shared Actions (table OR dynamic function returning actions per card!)
    Actions = function(card, data)
        return {
            {
                Title = card.Selected and "Unequip" or "Equip",
                Description = "Toggle active slot",
                Icon = card.Selected and "x" or "check",
                Variant = card.Selected and "Warning" or "Success",
                Callback = function(c)
                    c:SetSelected(not c.Selected)
                end,
            },
            {
                Title = "Auto-Equip Mode",
                Type = "Toggle",
                Value = data.InAutoMode == true,
                Default = false,
                Icon = "zap",
                Color = "#3898ff",
                Callback = function(state, c)
                    c.Data.InAutoMode = state
                end,
            },
            {
                Title = "Delete",
                Icon = "trash-2",
                Variant = "Danger",
                Callback = function(c)
                    c:Destroy()
                end,
            },
        }
    end,
    Cards = {
        {
            Id = "pet_1",
            Title = "Celestial Dragon",
            Subtitle = "Mythic • 4.2M",
            Description = "Top DPS boss companion.",
            Image = "flame",            -- Icon name, rbxassetid://, numeric ID, or https:// URL
            Color = "#ff7eb6",          -- Custom rarity tint
            Badge = "EQUIPPED",         -- String or { Text, Color, TextColor }
            BadgeColor = "#34d399",
            Selected = true,
            Locked = false,
            Rarity = "Mythic",          -- Matched by Filters (or Filter / Category / Tag)
            Meta = {
                { Label = "Power", Value = "4.25M", Color = "#ffc48f" },
                { Label = "Owned", Value = "x2" },
            },
            Data = { InAutoMode = true },
        },
    },
})

-- Grid methods:
-- PetGrid:AddCard(cardCfg) / PetGrid:AddCards(list) / PetGrid:SetCards(list)
-- PetGrid:RemoveCard(idOrCard) / PetGrid:GetCard(id) / PetGrid:GetCards() / PetGrid:Clear()
-- PetGrid:SetSearch(text) / PetGrid:SetFilter(val) / PetGrid:SetFilterFn(fn) / PetGrid:SetSort(fn)
-- PetGrid:SetMinCardWidth(w) / PetGrid:SetColumns(cols) / PetGrid:SetGap(gap) / PetGrid:GetColumns()
-- PetGrid:OpenCardActions(idOrCard) / PetGrid:CloseActions() / PetGrid:Refresh() / PetGrid:Destroy()

-- Card methods:
-- card:SetTitle(t) / SetSubtitle(s) / SetDescription(d) / SetImage(img, color?)
-- card:SetColor(c | false) / SetBadge(b, color?) / SetSelected(bool) / SetLocked(bool)
-- card:SetMeta(meta) / SetActions(actionsOrFn) / AddAction(cfg) / Update(patch)
-- card:OpenActions() / Destroy()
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
