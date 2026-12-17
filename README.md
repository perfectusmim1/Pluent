# Pluent

Modern, lightweight Roblox Luau UI library by **Perfectus** featuring high-contrast carbon surfaces (`Dark` & `Glacier`), **Left & Top tab navigation**, a **collapsible icon-only sidebar with hover tooltips**, **SubTabs**, **Section-level color theming**, **Slider ghost hover preview**, **dynamic positional insertion (`Before` / `After` / `Index`)**, **Multi-Column Rows**, overflow-safe **Dropdowns** with **Select All / Deselect All** + icons/colors, adaptive hover feedback, and zero-jitter Exponential/Quint animations.

---

## Features

- **Left Sidebar & Top Tab Bar Modes (`TabPosition = "Left" | "Top"`):** Switch seamlessly between a collapsible left rail (minimizes to icon-only buttons with floating hover tooltips) and a horizontal scrolling top tab bar with sliding accent indicator.
- **Fluid, Zero-Jitter Animations + `ReducedMotion`:** Smooth veil cross-fade minimize/restore and directional tab transitions with automatic stuck-page recovery — zero `UIScale` text jitter, zero `CanvasGroup` mobile blur.
- **Section-Level Color Theming (`Accent` / `Color`):** Theme an entire Section (e.g. Easy = green, Medium = orange, Hard = red) so its header pill, card accent bars, toggles, sliders, dropdowns, buttons, and rows inherit that palette automatically.
- **Tactile Controls:**
  - **Toggles:** Smooth pill-glide & thumb anticipation on hover/focus.
  - **Sliders:** Translucent **ghost preview fill & value readout** when hovering over the unfilled track before clicking.
  - **Buttons:** Semantic variants (`"Primary"`, `"Success"`, `"Danger"`, `"Warning"`), custom `Color`, optional `Solid = true`, adaptive hover/press contrast, and sliding icons.
  - **Dropdowns:** Pinned `Select All` / `Deselect All`, selected-option icon inside the trigger box, inline option icons/colors, live search, symmetrical padding, no scrollbar flash, and clean fade-close.
- **Dynamic Positional Insertion & Reordering:** Insert any element, section, or row anywhere at runtime using `Index`, `Before`, `After`, or `LayoutOrder`, plus `:MoveBefore()`, `:MoveAfter()`, `:SetOrder()`, and `:SetVisible()`.
- **SubTabs & Multi-Column Rows (`AddSubTabBar` / `AddSubTab` / `AddRow`):** Segmented pill bar inside any tab plus side-by-side multi-column grouping.
- **Addons Included:** `SaveManager` (with auto-save) and `InterfaceManager`.

---

## Quick Start

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v0.3",
    SubTitleColor = "#8ccfff",
    TabPosition = "Left",        -- "Left" (collapsible sidebar) or "Top" (top tab bar)
    SidebarCollapsible = true,   -- Collapse button in TitleBar -> icon-only mode + hover tooltip
    TabWidth = 144,
    Size = UDim2.fromOffset(600, 460),
    Theme = "Dark",              -- "Dark" | "Glacier" | ...
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

local MainTab = Window:AddTab({ Title = "Dungeons", Icon = "swords" })

-- Section-level color theming (all child elements inherit the section's color!)
local EasySec = MainTab:AddSection({ Title = "Easy Dungeon", Accent = "#22c55e" })
local AutoEasy = EasySec:AddToggle("EasyAuto", { Title = "Auto Easy", Default = true })
EasySec:AddSlider("EasyDelay", { Title = "Action Delay", Default = 20, Min = 0, Max = 50, Rounding = 0 })

local HardSec = MainTab:AddSection({ Title = "Hard Dungeon", Accent = "#ef4444" })
HardSec:AddToggle("HardAuto", { Title = "Auto Hard", Default = false })
HardSec:AddButton({ Title = "Delete Config", Color = "#ef4444", Icon = "trash-2", Callback = function() end })

-- Insert dynamically right above an existing element:
EasySec:AddToggle("EasyPriority", { Title = "Priority Boss", Default = false, Before = AutoEasy })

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
