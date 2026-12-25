# Pluent UI Documentation (v2.0)

Complete API reference for **Pluent v2.0** — built on a pure matte opaque tonal surface system (20 WCAG-audited themes + 10 live accent presets), unified closed-form analytical springs (`src/Motion.lua`, zero `TweenService`, zero idle CPU, **zero `CanvasGroup`** white-flash glitches), rolling odometer telemetry (`AddStatRow`, `AddProgressBar`), integrated matte accordion sections, two-zone modal dialogs, pill-bar action toasts, two-phase reverse-morph unload animation, `Ctrl+K` Global Quick Search, responsive `CardGrid`, `AddSegmented`, `AddCode`, and verified offline MIT Lucide icons.

### What's New in v2.0

| API / Feature | Description |
| :--- | :--- |
| **Zero-`CanvasGroup` Native Transitions** | `Motion.enter` / `Motion.leave` and `CardGrid` Action Sheets fade visible descendants natively without allocating GPU `CanvasGroup` render targets — eliminating Roblox's ~0.2s solid white-page VRAM flash and mid-animation text blur. |
| **Matte Accordion Sections** | `Collapsible = true` sections render as integrated single-card `$Panel` accordions with optional `Icon` + `Description`, subtle solid-matte `Accent` tint while collapsed (relaxing smoothly to `$Panel` when opened), and spring chevron rotation. |
| **Rolling Telemetry Digits (`NumberRoller`)** | `AddStatRow` values and `AddProgressBar` readouts animate per-character vertically (sliding up on increase, down on decrease), and `ProgressBar`'s readout pill width glides smoothly via spring instead of snapping. |
| **Two-Phase Unload Animation** | `Window:Destroy()` / `Pluent:Destroy()` fades content inside the opaque body first (zero lingering ghost text), then folds the matte shell smoothly inward and tears down all signals & GUIs. Pass `Destroy(true)` for instant teardown. |
| **Two-Zone Matte Dialogs & Toasts** | `Window:Dialog({ Icon, Tone, ... })` features an optional tone icon, close `X`, hairline divider, `$Panel` footer tray, and uniform `36px` buttons (auto-softening `Danger` when paired with `Primary`). `Pluent:Notify` features a 4px pill-rounded hover-pause countdown bar and sculpted `Actions`. |
| **Crisp Typography & `SolidTone`** | Upgraded small readouts (`Slider`, `ProgressBar`, badges, descriptions) to sharp `BuilderSans` weights (`13–15px`), preserved vibrant amber/yellow solid tones, and added `ShowSelectedCheck` control on `CardGrid` (auto-hidden on compact `ShowMediaWell = false` cards). |
| **Visible-Only Theme Springs** | `Pluent:SetTheme()` animates visible UI elements smoothly while snapping hidden tabs immediately to cut unnecessary spring count by ~75%. |

---

## Table of Contents

1. [Installation](#1-installation)
2. [Creating a Window (Left & Top Tabs, Collapsible Sidebar)](#2-creating-a-window)
3. [Themes, Accents, Scale & Reduced Motion](#3-themes-accents-scale--reduced-motion)
4. [Tabs & SubTabs](#4-tabs--subtabs)
5. [Sections (Accordion & Accent Theming), Rows & Dividers](#5-sections-rows--dividers)
6. [Dynamic Positional Insertion & Reordering](#6-dynamic-positional-insertion--reordering)
7. [Elements](#7-elements)
   - [Paragraph](#paragraph)
   - [StatRow (Rolling KPI Cards)](#statrow)
   - [ProgressBar (Spring Bar & Rolling Pill)](#progressbar)
   - [Button (Variants, Custom Color, Solid, Confirm, Flash)](#button)
   - [Toggle (Squash-and-Stretch & Section Accent)](#toggle)
   - [Slider (Ghost Hover Preview & Grab Bubble)](#slider)
   - [Dropdown (Single, Multi, Icons, Colors, Select All)](#dropdown)
   - [Segmented (Sliding Tactile Switcher)](#segmented)
   - [CardGrid (Responsive Inventory Cards & Action Sheet)](#cardgrid)
   - [Code (Luau Syntax Highlighting & Copy)](#code)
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
    SubTitle = "v2.0",
    SubTitleColor = "#8ccfff",                  -- Optional Color3 or "#RRGGBB"
    SubTitlePosition = "Side",                  -- "Side" (default) or "Below"
    Logo = nil,                                 -- nil (game icon) | "brick" (2x2 studs) | custom image asset
    UseGameIcon = true,                         -- Set false to force 2x2 micro-studs emblem
    TabPosition = "Left",                       -- "Left" (sidebar) or "Top" (horizontal top bar)
    TabStyle = "Tabs",                          -- "Tabs" (default) or "Icons" (Left mode)
    TabWidth = 172,                             -- Expanded sidebar width (Left mode)
    SidebarCollapsible = true,                  -- Adds collapse toggle in Sidebar (Left mode)
    SidebarCollapsed = false,                   -- Start collapsed in 58px icon-only rail (Left mode)
    ColoredTabIcons = false,                    -- Set true to keep ALL tab icons colored even when unselected
    Search = true,                              -- Integrated Ctrl+K search pill / button
    Size = UDim2.fromOffset(740, 540),
    Acrylic = false,
    Transparency = false,
    Scale = 1,                                  -- UI scale (0.65 - 1.5, auto-clamped to viewport)
    ReducedMotion = false,                      -- Instant transitions without animation
    Theme = "Baseplate",                        -- 20 WCAG-audited themes
    Accent = "Theme",                           -- 10 live accent presets or custom hex/Color3
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,                      -- Morphs window <-> draggable top Floating Pill
})
```

### Top Tabs Mode (`TabPosition = "Top"`)
Setting `TabPosition = "Top"` moves navigation to a horizontal scrolling tab bar directly below the TitleBar with a gliding tactile pill, expanding the content canvas to 100% width.

### Collapsible Left Sidebar (`SidebarCollapsible = true`)
In `"Left"` mode, the sidebar toggle button smoothly collapses the rail into a `58px` icon-only dock (tabs without an icon render a clean centered initial). Hovering over collapsed icons shows a clamped floating tooltip.

### Window Methods
- `Window:SelectTab(indexOrName, instant?)` — Switches to a tab by index, title string, or tab reference.
- `Window:SetSidebarCollapsed(bool, instant?)` — Collapses or expands the left sidebar programmatically.
- `Window:ToggleSidebar()` — Toggles left sidebar collapse state.
- `Window:OpenSearch()` — Opens the `Ctrl+K` Global Quick Search palette.
- `Window:Dock()` / `Window:Restore()` — Morphs between full Window and draggable Floating Pill.
- `Window:Minimize()` / `Window:Toggle()` — Toggles docked/hidden state.
- `Window:Destroy(instant?)` — Plays the two-phase reverse-morph unload animation (or tears down immediately when `instant = true`), disconnects all signals, and destroys all GUIs.
- `Window:SetTitle(text)` / `Window:SetSubtitle(text)`
- `Window:SetTitleColor(color)` / `Window:SetSubtitleColor(color)`
- `Window:Tag(config)` — Adds a pill tag to the Sheet Header / TitleBar.
- `Window:Dialog(config)` — Opens a two-zone modal dialog.

---

## 3. Themes, Accents, Scale & Reduced Motion

All **20 themes** are audited to WCAG ≥ 4.5:1 text contrast (`Pluent:AuditTheme()` returns `{}`):
**`Baseplate`**, **`Dark`**, **`Midnight`**, **`Forest`**, **`Daylight`**, `Glacier`, `Darker`, `Light`, `Nord`, `Dracula`, `Aqua`, `Amethyst`, `Rose`, `Synthwave`, `Sakura`, `MidnightGold`, `Brasil`, `Emerald`, `Aero`, `Cosmic`.

**10 Accent Presets:** `Theme` (theme default), `Azure`, `Amber`, `Iris`, `Glacier`, `Emerald`, `Orange`, `Coral`, `Rose`, `Mono` (or any `Color3` / `"#RRGGBB"`).

```lua
Pluent:SetTheme("Midnight")
Pluent:SetAccent("Emerald")
Pluent:SetScale(1.0)
Pluent:SetReducedMotion(false)
local fails = Pluent:AuditTheme() -- {} when all 20 themes pass WCAG >= 4.5:1
```

---

## 4. Tabs & SubTabs

### Standard Tab

```lua
local MainTab = Window:AddTab({
    Title = "Main",
    Icon = "crosshair",          -- Verified offline Lucide key, solar:, geist:, gravity:, or rbxassetid://
    TitleColor = "#f4f4f6",      -- Optional (exact color when selected; boosts vibrancy on hover)
    IconColor = "#8ccfff",       -- Optional (inherits TitleColor if omitted; set false to keep neutral)
    InactiveIconColor = nil,     -- Optional specific icon color while unselected
    ActiveIconColor = nil,       -- Optional specific icon color while selected
    AlwaysColorIcon = false,     -- Keep this tab's icon accent-colored even when unselected
    HeaderColor = "#8ccfff",     -- Optional color for Sheet Header title
    Badge = {                    -- Optional pill badge (or call MainTab:AddBadge(config) later)
        Title = "4",
        Color = Color3.fromHex("#22c55e"),
        TextColor = nil,         -- Optional auto-contrast
        Icon = nil,
    },
})

-- Runtime Badge updates:
local badge = MainTab:AddBadge({ Title = "HOT", Color = Color3.fromHex("#f87171") })
badge:SetTitle("v2.0")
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

-- Option B: Add SubTabs one by one at any time
local ExtraSub = MainTab:AddSubTab({
    Title = "Extra",
    Icon = "zap",
    TitleColor = "#34d399",
    IconColor = "#34d399",
    InactiveIconColor = nil,
    ActiveIconColor = nil,
    AlwaysColorIcon = false,
    PillColor = nil,               -- Custom active pill background color
    Accent = nil,                  -- Default accent color inherited by child elements
})
ExtraSub:SetTitleColor("#34d399")
ExtraSub:SetIconColor("#34d399")
ExtraSub:SetPillColor("#1e3a2f")

MainTab:SelectSubTab("Rarities")
```

---

## 5. Sections, Rows & Dividers

### Collapsible Matte Accordions & Section Accent Theming
Assign `Collapsible = true` to render an integrated single-card accordion. Pairing it with `Accent` (or `Color` / `ThemeColor`) gives the collapsed card a subtle solid-matte tint of that color (relaxing smoothly to `$Panel` when expanded) and passes the accent down to every child Toggle, Slider, Dropdown, and ProgressBar inside:

```lua
local EasySec = MainTab:AddSection({
    Title = "Easy Dungeon",
    Description = nil,           -- Optional subtitle inside accordion header
    Icon = "shield",             -- Optional Lucide icon
    Accent = "#22c55e",          -- Soft closed tint + inherited by child controls
    Collapsible = true,          -- Integrated matte accordion card
    DefaultOpen = true,
})
EasySec:AddToggle("EasyAuto", { Title = "Auto Easy", Default = true })
EasySec:AddSlider("EasySpeed", { Title = "Clear Pace", Default = 18, Min = 0, Max = 50, Rounding = 0, Suffix = "s" })
EasySec:SetOpen(false)           -- Programmatically collapse or expand

local HardSec = MainTab:AddSection({
    Title = "Hard Dungeon",
    Icon = "flame",
    Accent = "#ef4444",
    Collapsible = true,
    DefaultOpen = false,
})
```

> Tip: If you only want to color the section title text without theming child controls or collapsed tint, use `TitleColor` instead of `Accent`.

### Multi-Column Rows (`AddRow`) & Dividers
```lua
local ToggleRow = EasySec:AddRow({ Gap = 8 }) -- optional Weights = { 2, 1 }
ToggleRow:AddToggle("AutoFarm", { Title = "Auto Farm", Default = false })
ToggleRow:AddToggle("AutoCollect", { Title = "Auto Collect", Default = true })

EasySec:AddDivider({ Width = 1 })
```

---

## 6. Dynamic Positional Insertion & Reordering

Every `Add*` method (`AddToggle`, `AddButton`, `AddSlider`, `AddDropdown`, `AddSegmented`, `AddStatRow`, `AddProgressBar`, `AddCode`, `AddCardGrid`, `AddInput`, `AddKeybind`, `AddColorpicker`, `AddParagraph`, `AddDivider`, `AddRow`, `AddSection`) supports dynamic positional insertion:

| Config Field | Description |
|---|---|
| `Before = elementOrSection` | Inserts immediately **above / before** the given element, section, or row. |
| `After = elementOrSection` | Inserts immediately **below / after** the given element, section, or row. |
| `Index = number` | 1-based position inside that container (`Index = 1` places at the very top). |
| `LayoutOrder = number` | Explicit numeric `LayoutOrder`. |

### Runtime Reordering Methods
Every returned Element, Section, and Row exposes:
- `el:MoveBefore(target)` / `el:MoveAfter(target)`
- `el:SetOrder(orderOrIndex, isIndex?)` / `el:GetOrder()`
- `el:SetVisible(bool)` / `el:Destroy()`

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

### StatRow

Pure matte elevated KPI tiles (`$Raised` + neutral `$Line`) with crisp direct icons, automatic `+`/`-` semantic subtitle coloring, and **per-character vertical rolling digit animations** (`Creator.NumberRoller` — digits slide up when increasing and down when decreasing):

```lua
local Stats = Sec:AddStatRow("CombatStats", {
    Items = {
        { Id = "stage", Label = "Stage", Value = "1,307", Sub = "Normal", Icon = "flag", Color = "#38bdf8" },
        { Id = "dps", Label = "Team DPS", Value = "2.3k", Sub = "+12% buff", Icon = "swords", Color = "#ef4444" },
        { Id = "shards", Label = "Shards", Value = "4.2k", Sub = "Session", Icon = "sparkles", Color = "#c084fc" },
    },
})
Stats:Set("stage", "1,308", "+1 cleared")
Stats:SetValues({ dps = "4.8k", shards = { Value = "4.5k", Sub = "+300 gained" } })
```

### ProgressBar

Spring-animated progress bar with rolling `BuilderSans SemiBold` `14px` digits and a **smoothly spring-resized readout pill** that expands/shrinks fluidly as digits change (e.g., `94%` ↔ `98.5%` ↔ `100%`):

```lua
local Goal = Sec:AddProgressBar("SoulGoal", {
    Title = "Soul Goal Progress",
    Description = "765m / 1b collected",
    Value = 765,
    Max = 1000,
    Color = "#38bdf8",
    ShowPercent = true, -- or pass Format = function(val, max, pct) ... end
})
Goal:SetValue(985, 1000)
Goal:SetProgress(0.95)
```

### Button

Supports semantic variants (`"Primary"`, `"Success"`, `"Danger"`, `"Warning"`), per-button custom `Color`, optional `Solid = true` high-emphasis 3px brick fill (preserving bright amber/yellow with audited dark ink and jewel-tone fills with pure white ink), two-click `Confirm`, and spin-swap `Button:Flash()`:

```lua
Sec:AddButton({
    Title = "Delete Profile",
    Description = "Permanently removes saved data",
    Variant = "Danger",  -- or Color = "#ef4444"
    Solid = true,
    Icon = "trash-2",
    Confirm = { Text = "Click to confirm", Duration = 3 },
    Callback = function() end,
})

local CopyBtn
CopyBtn = Sec:AddButton({
    Title = "Copy Token",
    Icon = "copy",
    IconPosition = "start",
    Callback = function()
        CopyBtn:Flash("Copied!", "check", 1.5)
    end,
})
```

### Toggle

Tactile squash-and-stretch spring switch with hover knob anticipation and automatic Section `Accent` inheritance:

```lua
local Toggle = Sec:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Description = "Squash-and-stretch spring switch",
    Default = false,
    Accent = nil, -- Optional per-element accent override
    Callback = function(Value) end,
})
Toggle:SetValue(true)
```

### Slider

Includes **Ghost Hover Preview**, floating **Grab Readout Bubble**, crisp editable `BuilderSans SemiBold` `14px` value pill, and optional unit `Suffix` / custom `Format`:

```lua
local Slider = Sec:AddSlider("WalkSpeed", {
    Title = "Walk Speed",
    Description = "Hover over the track to preview target value",
    Default = 20,
    Min = 0,
    Max = 50,
    Rounding = 0,
    Suffix = "m",
    Callback = function(Value) end,
})
```

### Dropdown

- Single-overlay unfolding popovers (`Overlay.Root`), keyboard navigation (`Up`/`Down`/`Enter`/`Esc`), search bar with clear (`x`) button, pinned `Select All` / `Clear` pills (`AllowSelectAll = true`), option icons & colors, `AllowNull = true`, and `CloseOnSelect`.
- Selected option's icon & color display inside the trigger; selected rows highlight cleanly with a filled check badge while unselected rows gently dim until hovered or focused.

```lua
local RarityDrop = Sec:AddDropdown("KeepRarities", {
    Title = "Auto Keep Rarities",
    Multi = true,
    Search = true,
    AllowSelectAll = true,
    MaxHeight = 240,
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
RarityDrop:SetValues({ "Rare", "Mythic" })
```

### Segmented

Recessed track segmented switcher with a bouncing soft-tinted sliding `TactilePill`. Supports string lists or `{ Value, Label, Icon, Color, IconColor }` tables, semantic tokens (`"Success"`, `"Warning"`, `"Danger"`, `"Info"`, `"Accent"`), and `SaveManager` persistence:

```lua
Sec:AddSegmented("ESPDensity", {
    Title = "ESP Density",
    Description = "4-option color-coded switcher",
    Values = { "Off", "Low", "High", "Ultra" },
    ValueColors = {
        Low = "#5CCB8F",
        High = "#E6B655",
        Ultra = "#F68D81",
    },
    Default = "Low",
    Callback = function(v) end,
})
```

### CardGrid

Responsive card grid that recalculates columns automatically across window sizes and sidebar collapse states. Supports `rbxassetid://`, `rbxthumb://`, `https://` (`getcustomasset` cached), Lucide icons, custom rarity colors, optional `Badge` pills, `ShowSelectedCheck` (automatically hidden on compact `ShowMediaWell = false` cards unless `ShowSelectedCheck = true`), live search & sliding filter pills, and a clean matte Action Sheet:

```lua
local PetGrid = Sec:AddCardGrid("PetInventory", {
    MinCardWidth = 136,         -- Auto-columns (or pass fixed Columns = 3)
    Gap = 8,
    ShowMediaWell = nil,        -- Auto when any card has Image/Icon; set false for compact cards
    ShowSelectedCheck = nil,    -- Auto: shown on media cards, hidden on compact text-only cards
    Search = true,
    SearchPlaceholder = "Search pets...",
    Filters = {
        { Value = "All", Label = "All" },
        { Value = "Mythic", Label = "Mythic", Color = "#ff7eb6" },
        { Value = "Legendary", Label = "Legendary", Color = "#ffc48f" },
    },
    EmptyText = "No matching pets",
    Actions = function(card, data)
        return {
            {
                Title = card.Selected and "Unequip" or "Equip",
                Icon = card.Selected and "x" or "check",
                Variant = card.Selected and "Warning" or "Success",
                Callback = function(c) c:SetSelected(not c.Selected) end,
            },
            {
                Title = "Auto-Equip Mode",
                Type = "Toggle",
                Value = data.InAutoMode == true,
                Icon = "zap",
                Variant = "Primary",
                Callback = function(state, c) c.Data.InAutoMode = state end,
            },
            {
                Title = "Delete",
                Icon = "trash-2",
                Variant = "Danger",
                Callback = function(c) c:Destroy() end,
            },
        }
    end,
    Cards = {
        {
            Id = "pet_1",
            Title = "Celestial Dragon",
            Subtitle = "Mythic • 4.25M",
            Description = "Top DPS boss companion.",
            Icon = "flame",
            Color = "#ff7eb6",
            Badge = "x2",               -- Optional string or { Text, Color, TextColor }
            Selected = true,
            Rarity = "Mythic",
            Meta = {
                { Label = "Power", Value = "4.25M", Color = "#ffc48f" },
                { Label = "Owned", Value = "x2" },
            },
            Data = { InAutoMode = true },
        },
    },
})

-- Grid methods: AddCard, AddCards, SetCards, RemoveCard, GetCard, GetCards, Clear,
-- SetSearch, SetFilter, SetFilterFn, SetSort, SetMinCardWidth, SetColumns, SetGap,
-- GetColumns, OpenCardActions, CloseActions, Refresh, Destroy
-- Card methods: SetTitle, SetSubtitle, SetDescription, SetImage, SetColor, SetBadge,
-- SetSelected, SetLocked, SetMeta, SetActions, AddAction, Update, OpenActions, Destroy
```

### Code

Syntax-highlighted Luau code block with spin-swap clipboard Copy confirmation:

```lua
Sec:AddCode({
    Title = "bootstrap.luau",
    Language = "luau",
    Code = 'local Pluent = loadstring(game:HttpGet("..."))()',
})
```

### Input

```lua
Sec:AddInput("MinChance", {
    Title = "Min Chance",
    Placeholder = "e.g. 100k, 1.5m",
    Default = "100k",
    Numeric = false,   -- Rejects letters with horizontal spring shake + red focus ring
    Finished = false,  -- Set true to fire Callback only on Enter
    Mono = false,      -- Monospace font for URLs / tokens
    Icon = "hash",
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
| `SubTab` | `TitleColor`, `IconColor`, `PillColor` | `SubTab:SetTitleColor(c)`, `SubTab:SetIconColor(c)`, `SubTab:SetPillColor(c)` |
| `Section` | `Accent` / `Color` / `ThemeColor`, `TitleColor` | `Section:SetAccent(c)`, `Section:SetTitleColor(c)` |
| `Paragraph` | `TitleColor`, `ContentColor`, `BackgroundColor` | `Para:SetTitleColor(c)`, `Para:SetContentColor(c)` |
| `Button` | `Variant`, `Color`, `Solid`, `TitleColor`, `DescriptionColor`, `IconColor` | `:SetColor(c)`, `:SetTitleColor(c)`, `:SetDescColor(c)`, `:SetIconColor(c)` |
| `Toggle` / `Slider` / `Input` / `Dropdown` / `Segmented` / `Keybind` / `Colorpicker` | `Accent`, `TitleColor`, `DescriptionColor` | `:SetTitleColor(c)`, `:SetDescColor(c)` |
| `Notify` | `Tone`, `Icon`, `TitleColor`, `ContentColor`, `SubContentColor` | — |

---

## 9. Notifications, Dialogs & TitleBar Tags

```lua
-- Pure matte toast with 4px pill-rounded hover-pause countdown bar & action buttons
Pluent:Notify({
    Title = "Update Ready",
    Tone = "Accent", -- "Accent" | "Info" | "Success" | "Warning" | "Danger"
    Content = "Hover this toast to pause its countdown bar.",
    SubContent = "Build v2.0",
    Duration = 5,
    Actions = {
        { Title = "Reload", Icon = "refresh-cw", Variant = "Primary", Callback = function() end },
        { Title = "Later" },
    },
})

-- Sheet Header / TitleBar tag
Window:Tag({
    Title = "v2.0",
    Icon = "sparkles",
})

-- Two-zone matte modal dialog (optional Icon, Tone, uniform 36px buttons)
Window:Dialog({
    Title = "Unsaved Changes",
    Icon = "alert-triangle",
    Tone = "warning",
    Content = "Choose whether to save your edits before switching workspace profiles.",
    Buttons = {
        { Title = "Save", Icon = "save", Variant = "Primary", Callback = function() end },
        { Title = "Discard", Icon = "trash-2", Variant = "Danger", Callback = function() end },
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
