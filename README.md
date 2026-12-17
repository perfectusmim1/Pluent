# Pluent

Modern, lightweight Roblox Luau UI library by **Perfectus** featuring deep carbon surfaces, smooth **Exponential & Quint animations**, **SubTabs**, **Multi-Column Rows**, **Select All / Deselect All** overflow-safe **Dropdowns** with icon & custom color support, soft pill **Buttons**, and full **custom text/icon color** customization.

---

## Features

- **Perfectus Carbon Aesthetics:** Deep carbon surface stepping (`Dark` & `Glacier` themes), subtle hairline strokes, rounded `14px` windows, and clean `BuilderSans` typographic hierarchy.
- **Web-Grade Animations:** Smooth `UIScale` pressable micro-interactions, Quint/spring tab & dialog transitions, and animated sliding indicators.
- **SubTabs & Multi-Column Rows (`AddSubTabBar` / `AddSubTab` / `AddRow`):** Segmented pill bar inside any tab with an animated sliding active indicator, plus horizontal `AddRow` grouping for placing buttons, toggles, or inputs side-by-side.
- **Enhanced Dropdowns:**
  - Built-in **Select All** / **Deselect All** pinned top pills on multi-select dropdowns.
  - Strict `ClipsDescendants` + viewport clamping (`MaxHeight`, `MaxWidth`, automatic upward flip) so items never overflow bounds.
  - Inline **icons & custom colors** per option (`{ Value, Label, Icon, Color, IconColor }` or `ValueIcons` / `ValueColors`).
  - Live search filtering.
- **Soft Pill Buttons & Custom Colors:** `Variant = "Primary" | "Success" | "Danger"` or custom surface colors, plus `TitleColor`, `DescriptionColor`, `ContentColor`, `IconColor` (`Color3` or `"#RRGGBB"` hex), and `RichText` across Windows, Tabs, SubTabs, Sections, Paragraphs, and Elements.
- **Addons Included:** `SaveManager` (with auto-save) and `InterfaceManager`.

---

## Quick Start

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v0.2",
    SubTitleColor = "#8ccfff",
    TabWidth = 140,
    Size = UDim2.fromOffset(580, 440),
    Theme = "Dark", -- "Dark" | "Glacier" | ...
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

local MainTab = Window:AddTab({ Title = "Main", Icon = "crosshair" })
local SubTabs = MainTab:AddSubTabBar({
    SubTabs = {
        { Title = "Farm", Icon = "sprout" },
        { Title = "Filters", Icon = "filter", TitleColor = "#ffc48f" },
    },
    Default = "Farm",
})

local Sec = SubTabs.Farm:AddSection({ Title = "Controls", TitleColor = "#8ccfff" })
Sec:AddToggle("AutoFarm", { Title = "Auto Farm", Default = false })
Sec:AddButton({ Title = "Run Once", Variant = "Primary", Icon = "play", Callback = function() end })

SubTabs.Filters:AddDropdown("Rarities", {
    Title = "Keep Rarities",
    Multi = true,
    Search = true,
    Values = {
        { Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
        { Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
    },
    Default = { "Mythic" },
})

Window:SelectTab(1)
```

---

## Documentation & Example

- **Full API Documentation:** [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md)
- **Complete Working Example:** [Example.lua](Example.lua)

---

## Building from Source

Requires Node.js (zero external npm dependencies):

```bash
npm run build
```

This bundles `src/` into `dist/main.lua`.

---

## License

MIT — See [LICENSE](LICENSE).
