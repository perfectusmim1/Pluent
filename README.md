# Pluent v2.1

Tactile, desktop-grade Roblox Luau UI library by **Perfectus** — engineered around a pure matte opaque tonal surface system (zero glassmorphism), a unified closed-form analytical spring engine (zero `TweenService`, zero `CanvasGroup` white-flash bugs, zero idle CPU), rolling odometer telemetry digits, a sheet-on-tray shell architecture, and verified offline MIT Lucide icons.

---

## Highlights

- **Pure Matte Sheet-on-Tray Architecture:** Full-height collapsible Left Sidebar directly on `$Panel` (game icon or 2×2 micro-studs brand mark, integrated `Ctrl+K` Search pill, gliding `$Raised` active card) paired with a floating inset `$Canvas` Content Sheet and `50px` Sheet Header (plus `TabPosition = "Top"` mode).
- **Zero-`CanvasGroup` Analytical Spring Engine (`src/Motion.lua`):** Closed-form damped harmonic springs on a single auto-sleeping `RenderStepped` loop (`Motion.awake() == 0` at rest), **native zero-`CanvasGroup` descendant transitions** (zero Roblox VRAM white-page flashes, zero text blur even mid-transition), logo-brick opening morph, two-phase reverse-morph unload animation (`Window:Destroy()` / `Pluent:Destroy()`), and one-shape Window ↔ Draggable Floating Pill minimize (`Window:Dock()` / `Window:Restore()`).
- **20 WCAG-Audited Tonal Themes + 10 Live Accent Presets:** Flagship `Baseplate`, `Midnight`, `Forest`, and `Daylight` palettes plus 16 curated themes — every surface/text pair audited to WCAG ≥ 4.5:1 (`Pluent:AuditTheme()`), with visible-only spring color blending on `Pluent:SetTheme()`, `Pluent:SetAccent()`, and `Pluent:SetScale()`.
- **Integrated Matte Accordion Sections:** Seamless `$Panel` cards with automatic dynamic `1px $Line` inset row dividers, optional `Icon` + `Accent` theming, subtle matte accent tint when collapsed (`Collapsible = true`) that relaxes cleanly to `$Panel` when expanded, and zero-snap spring height animation.
- **Rolling Telemetry & Tactile Controls:**
  - **KPI Stat Row (`AddStatRow`) & Progress Bar (`AddProgressBar`):** Elevated matte tiles and progress bars powered by `Creator.NumberRoller` (per-character vertical rolling digits — sliding up on increase, down on decrease) and smoothly spring-resized readout pills.
  - **Segmented Control (`AddSegmented`):** Recessed track with bouncing soft-tinted sliding pill (`TactilePill`).
  - **Code Block (`AddCode`):** Live Luau syntax highlighting with verified clipboard Copy button.
  - **Buttons:** Smooth hover `Sheen`, 3px physical brick depth on `Solid = true`, jewel-tone contrast fills (including luminous amber/yellow without muddiness), `Confirm = true` two-click safety, and `Button:Flash()`.
  - **Toggles:** Squash-and-stretch spring switches with hover anticipation.
  - **Sliders:** Ghost hover preview + floating Grab Readout Bubble + crisp `BuilderSans SemiBold` `14px` editable value pill + `Suffix` + optional inline `-` / `+` stepper buttons (`StepButtons = true`, `Step`).
  - **Data Table (`AddTable`):** Seamless matte tonal card with integrated header & item-count pill, box-free click-to-sort column headers (`SortOrder` custom tier order, `SortKey`, `SortValue`, `SortCompare`, smart numeric/suffix/natural auto-sort, rotating Lucide chevron), soft inset hairlines, rounded hover highlight plates, soft tinted `Badge` pills, status `Dot` indicators, `Mono` tabular numeric columns, pooled row reuse, and dirty-fingerprint skip for zero-GC 1 Hz live updates.
  - **Reorderable Order List (`AddOrderList`):** Press-and-hold drag-and-drop priority list (PC Mouse + Mobile Touch with scroll-locking, lifted ghost card & `$Accent` drop indicator), inline `^`/`v` buttons, `...` quick action menu (`Move to Top` / `Move to Bottom`), custom icons/colors/tags, and full `SaveManager` persistence.
  - **Dropdowns:** Single-overlay unfolding popovers (`Overlay.Root`), keyboard navigation (`Up`/`Down`/`Enter`/`Esc`), search bar, pinned `Select All`/`Clear`, option icons & colors.
  - **CardGrid:** Responsive architectural cards with framed icon badges, optional status `Badge`, `ShowSelectedCheck` control (hidden by default on compact text-only grids), sliding filter pills, and a clean matte Action Sheet.
  - **Notifications & Two-Zone Modal Dialogs:** Pure matte toasts with 4px pill-rounded hover-pause countdown bars and `Actions`, plus two-zone modal dialogs with optional `Icon`/`Tone`, `$Panel` footer tray, and uniform `36px` buttons.
  - **Global Quick Search (`Ctrl+K` / `Window:OpenSearch()`):** Instant fuzzy jump to any tab or control.
- **100% Backward Compatible Addons:** Updated `SaveManager` (including `Segmented` and `OrderList` support) and `InterfaceManager` (Theme, Accent, UI Scale, Transparency, Reduced Motion, Keybind).

---

## Quick Start

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v2.0",
    TabPosition = "Left",
    SidebarCollapsible = true,
    TabWidth = 172,
    Size = UDim2.fromOffset(740, 540),
    Theme = "Baseplate", -- "Baseplate" | "Midnight" | "Forest" | "Daylight" | "Dark" | ...
    Accent = "Theme",    -- "Theme" | "Azure" | "Amber" | "Iris" | "Emerald" | "Orange" | "Rose" | ...
    MinimizeKey = Enum.KeyCode.RightShift,
    MinimizeButton = true,
})

local MainTab = Window:AddTab({ Title = "Overview", Icon = "crosshair" })
local Sec = MainTab:AddSection({ Title = "Automation", Icon = "zap", Accent = "#22c55e", Collapsible = true })

local Stats = Sec:AddStatRow("LiveStats", {
    Items = {
        { Id = "stage", Label = "Stage", Value = "1,307", Sub = "Normal", Icon = "flag", Color = "#38bdf8" },
        { Id = "dps", Label = "Team DPS", Value = "2.3k", Sub = "+12% buff", Icon = "swords", Color = "#ef4444" },
    },
})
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
