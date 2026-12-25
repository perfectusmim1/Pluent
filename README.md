# Pluent v1.0

Tactile, desktop-grade Roblox Luau UI library by **Perfectus** — completely rebuilt around a warm opaque tonal surface system, a unified closed-form analytical spring engine (zero `TweenService`, zero idle CPU), a sheet-on-tray shell architecture, and verified offline MIT Lucide icons.

---

## Highlights

- **Sheet-on-Tray Shell Architecture:** Full-height collapsible Left Sidebar directly on `$Panel` (2×2 micro-studs brand mark, integrated `Ctrl+K` Search pill, gliding `$Raised` active card) paired with a floating inset `$Canvas` Content Sheet and integrated `50px` Sheet Header (plus `TabPosition = "Top"` mode).
- **Unified Analytical Spring Engine (`src/Motion.lua`):** Closed-form damped harmonic springs on a single auto-sleeping `RenderStepped` loop (`Motion.awake() == 0` at rest), temporary anti-blur `CanvasGroup` transitions (`Motion.enter` / `Motion.leave`), logo-brick opening morph, and one-shape Window ↔ Draggable Floating Pill minimize (`Window:Dock()` / `Window:Restore()`).
- **20 Calibrated Tonal Themes + 10 Live Accent Presets:** Flagship `Baseplate`, `Midnight`, `Forest`, and `Daylight` palettes plus 16 curated themes — every surface/text pair audited to WCAG ≥ 4.5:1 (`Pluent:AuditTheme()`). Live spring-blended theme & accent switching (`Pluent:SetTheme()`, `Pluent:SetAccent()`, `Pluent:SetScale()`).
- **Grouped Flat-Row Sections & Collapsible Expanders:** Seamless `$Panel` cards with automatic dynamic `1px $Line` inset row dividers, optional Section Accent theming, and zero-snap spring `Collapsible = true` sections.
- **Tactile Controls & New Elements:**
  - **Segmented Control (`AddSegmented`):** Recessed track with bouncing spring pill.
  - **Code Block (`AddCode`):** Live Luau syntax highlighting with verified clipboard Copy button.
  - **Buttons:** Cursor-following `UIGradient` Sheen + press ripple, 3px physical brick depth on `Solid = true`, and `Button:Flash()`.
  - **Toggles:** Squash-and-stretch spring switches with hover anticipation.
  - **Sliders:** Ghost hover preview + floating Grab Readout Bubble + tabular `RobotoMono` value pill + `Suffix`.
  - **Dropdowns:** Single-overlay unfolding popovers (`Overlay.Root`), keyboard navigation (`Up`/`Down`/`Enter`/`Esc`), search bar, pinned `Select All`/`Clear`, option icons & colors.
  - **CardGrid:** Structured architectural cards with framed icon badges, rarity hairline strips, status chips, filter chips, and an interactive Action Sheet.
  - **Global Quick Search (`Ctrl+K` / `Window:OpenSearch()`):** Instant fuzzy jump to any tab or control.
- **100% Backward Compatible Addons:** Updated `SaveManager` (including `Segmented` support) and `InterfaceManager` (Theme, Accent, UI Scale, Transparency, Reduced Motion, Keybind).

---

## Quick Start

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v1.0",
    TabPosition = "Left",
    SidebarCollapsible = true,
    TabWidth = 168,
    Size = UDim2.fromOffset(720, 520),
    Theme = "Baseplate", -- "Baseplate" | "Midnight" | "Forest" | "Daylight" | "Dark" | ...
    Accent = "Theme",    -- "Theme" | "Azure" | "Amber" | "Iris" | "Emerald" | "Orange" | "Rose" | ...
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

local MainTab = Window:AddTab({ Title = "Overview", Icon = "crosshair" })
local Sec = MainTab:AddSection({ Title = "Automation", Collapsible = true })

Sec:AddSegmented("Mode", { Title = "Profile", Values = { "Legit", "Balanced", "Rage" }, Default = "Balanced" })
Sec:AddToggle("AutoFarm", { Title = "Auto Farm", Description = "Squash-and-stretch switch", Default = true })
Sec:AddSlider("Range", { Title = "Range", Default = 24, Min = 0, Max = 60, Rounding = 0, Suffix = "m" })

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
