# Pluent UI — Complete API Documentation (v2.1.0)

Complete, source-verified API reference for **Pluent v2.1.0** (also exposed as `getgenv().Fluent`, `getgenv().Pluent`, and `getgenv().Tluent`). Built on a pure matte opaque tonal surface ladder (20 WCAG ≥ 4.5:1 audited themes + 10 live accent presets), closed-form analytical damped springs (`src/Motion.lua`, zero `TweenService`, zero idle CPU, zero `CanvasGroup` white-flash artifacts), rolling odometer digits (`NumberRoller`), matte accordion sections, two-zone modal dialogs, pill-bar action toasts, two-phase reverse-morph unload animation, `Ctrl+K` Global Quick Search with pinning and inline live toggles, responsive `CardGrid`, native matte `AddTable`, drag-and-drop `AddOrderList`, `AddSegmented`, `AddCode`, and an embedded offline MIT Lucide icon atlas.

---

## Table of Contents

1. [Installation & Re-execution Safety](#1-installation--re-execution-safety)
2. [Library Globals, Properties & Methods (`Pluent`)](#2-library-globals-properties--methods)
3. [Creating & Controlling a Window (`CreateWindow`)](#3-creating--controlling-a-window)
4. [Themes, Accents, Color Formats & Design Tokens](#4-themes-accents-color-formats--design-tokens)
5. [Icons System (`Pluent.Icons`)](#5-icons-system)
6. [Tabs, Badges & SubTabs](#6-tabs-badges--subtabs)
7. [Sections, Multi-Column Rows & Dividers](#7-sections-multi-column-rows--dividers)
8. [Dynamic Positional Insertion & Reordering](#8-dynamic-positional-insertion--reordering)
9. [Elements (Complete Reference)](#9-elements-complete-reference)
   - [Paragraph (`AddParagraph`)](#paragraph-addparagraph)
   - [StatRow (`AddStatRow`)](#statrow-addstatrow)
   - [ProgressBar (`AddProgressBar`)](#progressbar-addprogressbar)
   - [Button (`AddButton`)](#button-addbutton)
   - [Toggle (`AddToggle`)](#toggle-addtoggle)
   - [Slider (`AddSlider`)](#slider-addslider)
   - [Dropdown (`AddDropdown`)](#dropdown-adddropdown)
   - [Segmented (`AddSegmented`)](#segmented-addsegmented)
   - [CardGrid (`AddCardGrid`)](#cardgrid-addcardgrid)
   - [Code (`AddCode`)](#code-addcode)
   - [Table (`AddTable`)](#table-addtable)
   - [OrderList (`AddOrderList`)](#orderlist-addorderlist)
   - [Input (`AddInput`)](#input-addinput)
   - [Keybind (`AddKeybind`)](#keybind-addkeybind)
   - [Colorpicker (`AddColorpicker`)](#colorpicker-addcolorpicker)
   - [Divider (`AddDivider`)](#divider-adddivider)
10. [Notifications (`Pluent:Notify`)](#10-notifications-pluentnotify)
11. [Modal Dialogs (`Window:Dialog`)](#11-modal-dialogs-windowdialog)
12. [TitleBar Tags (`Window:Tag`)](#12-titlebar-tags-windowtag)
13. [Custom Text, Icon & Surface Colors Summary](#13-custom-text-icon--surface-colors-summary)
14. [Global Quick Search (`Ctrl+K` / `Window:OpenSearch`)](#14-global-quick-search-ctrlk--windowopensearch)
15. [Addons (`SaveManager` & `InterfaceManager`)](#15-addons-savemanager--interfacemanager)
16. [Core Engine Modules (`Motion`, `Overlay`, `Creator`)](#16-core-engine-modules-motion-overlay-creator)

---

## 1. Installation & Re-execution Safety

```lua
local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()
```

### Re-execution & Globals
On load, Pluent automatically invokes `getgenv().Pluent_Cleanup()` if a previous instance is running, preventing duplicate `ScreenGui` instances. It registers:
- `getgenv().Pluent = Library`
- `getgenv().Fluent = Library`
- `getgenv().Tluent = Library`
- `getgenv().Pluent_Cleanup = Library._CleanupHook`

GUI parent resolution order:
1. Studio: `LocalPlayer.PlayerGui`
2. Executor: `gethui()` (if available and returns an `Instance`)
3. Fallback: `CoreGui`
4. Final fallback: `LocalPlayer.PlayerGui`

`ScreenGui` properties: `Name = "PluentUI"`, `DisplayOrder = 100`, `IgnoreGuiInset = true`, `ResetOnSpawn = false`, `ZIndexBehavior = Enum.ZIndexBehavior.Sibling`, `ScreenInsets = Enum.ScreenInsets.None` (wrapped in `pcall`). Protected via `protectgui` / `syn.protect_gui` when available.

---

## 2. Library Globals, Properties & Methods

### Properties

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Pluent.Version` | `string` | `"2.1.0"` | Library version string. |
| `Pluent.Options` | `table` | `{}` | Registry of all keyed controls (`Idx`) created via `AddToggle`, `AddSlider`, `AddDropdown`, `AddSegmented`, `AddOrderList`, `AddTable`, `AddInput`, `AddKeybind`, `AddColorpicker`, `AddProgressBar`, `AddStatRow`, `AddCardGrid`. |
| `Pluent.Themes` | `string[]` | 20 names | Ordered array of all built-in theme names. |
| `Pluent.Accents` | `string[]` | 10 names | Ordered array of all built-in accent preset names. |
| `Pluent.Window` | `table?` | `nil` | Active window reference (only one window allowed per instance). |
| `Pluent.Unloaded` | `boolean` | `false` | Set `true` after `Destroy()`. |
| `Pluent.Theme` | `string` | `"Baseplate"` | Active theme name. |
| `Pluent.Accent` | `string \| Color3` | `"Theme"` | Active accent preset name, hex string, or `Color3`. |
| `Pluent.Scale` | `number` | `1` | User UI scale factor (clamped `0.65–1.5` in `SetScale`, auto-fitted to viewport in `_UpdateStageScale` with effective range `0.45–1.8`). |
| `Pluent.DialogOpen` | `boolean` | `false` | `true` while any `Dialog` or `CardGrid` Action Sheet is open. |
| `Pluent.UseAcrylic` | `boolean` | `false` | `true` if window was created with `Acrylic = true`. |
| `Pluent.Acrylic` | `boolean` | `false` | Current acrylic enabled state. |
| `Pluent.Transparency` | `boolean` | `false` | Current outer-shell translucency state. |
| `Pluent.ReducedMotion` | `boolean` | `false` | When `true`, skips spring motion and snaps immediately. |
| `Pluent.MinimizeKey` | `Enum.KeyCode` | `Enum.KeyCode.LeftControl` | Default minimize/toggle key. |
| `Pluent.MinimizeKeybind` | `Keybind?` | `nil` | Optional `Keybind` option object overriding `MinimizeKey` (set automatically by `InterfaceManager`). |
| `Pluent.OpenFrames` | `Instance[]` | `{}` | Tracked open overlay frames (dropdown panels/dismissers). |
| `Pluent.GUI` | `ScreenGui` | — | Root `ScreenGui`. |
| `Pluent.Stage` | `Frame` | — | Scaled root stage frame containing the window, overlays, and toasts. |
| `Pluent.StageScale` | `UIScale` | — | Single root `UIScale` applied to `Stage`. |
| `Pluent.Icons` | `table` | — | Initialized icon module (`src/Icons.lua`). |
| `Pluent.Motion` | `table` | — | Analytical spring engine (`src/Motion.lua`). |
| `Pluent.Overlay` | `table` | — | Popover/modal layer manager (`src/Overlay.lua`). |
| `Pluent.Creator` | `table` | — | Core UI factory, theme binder, and layout primitives (`src/Creator.lua`). |
| `Pluent.Elements` | `table` | — | Metatable holding all `Add<ElementType>` constructors. |

### Methods

| Method | Signature | Description |
| :--- | :--- | :--- |
| `CreateWindow` | `Pluent:CreateWindow(Config) -> Window` | Creates the single root window shell. Asserts `Config.Title`. Warns and returns existing window if already created. |
| `SetTheme` | `Pluent:SetTheme(name: string, instant?: boolean)` | Switches theme across all registered UI elements (animates visible elements via spring; snaps hidden tabs immediately). |
| `SetAccent` | `Pluent:SetAccent(accent: string \| Color3 \| nil, instant?: boolean)` | Overrides accent color with a preset name, hex string, `Color3`, or `"Theme"`/`nil` to follow active theme. |
| `SetScale` | `Pluent:SetScale(scale: number)` | Sets global UI scale (clamped `0.65` to `1.5`), rescales stage and updates theme immediately. |
| `SetReducedMotion` | `Pluent:SetReducedMotion(enabled: boolean)` | Enables/disables spring animations (`Motion.reduced`). |
| `ToggleAcrylic` | `Pluent:ToggleAcrylic(enabled: boolean)` | Enables/disables acrylic blur (only works when window was created with `Acrylic = true`; requires Roblox graphics 8+). |
| `ToggleTransparency` | `Pluent:ToggleTransparency(enabled: boolean)` | Springs `Window.Body` (`0.22`) and `Window.ContentSheet` (`0.16`) translucency on/off. |
| `Notify` | `Pluent:Notify(Config) -> Toast \| nil` | Displays a matte toast notification. See [Section 10](#10-notifications-pluentnotify). |
| `Destroy` | `Pluent:Destroy(instant?: boolean)` | Runs two-phase reverse-morph unload animation (or instant teardown when `instant = true` or reduced motion), clears overlays & toasts, disconnects all signals, destroys `GUI` and acrylic model. |
| `AuditTheme` | `Pluent:AuditTheme() -> string[]` | Audits WCAG ≥ 4.5:1 text contrast across all 20 themes. Returns `{}` when all pass. |
| `GetIcon` | `Pluent:GetIcon(name: string \| number) -> string?` | Shorthand for `Pluent.Icons.GetIcon(name)`. |
| `SafeCallback` | `Pluent:SafeCallback(fn, ...)` | Runs `fn(...)` inside `pcall`; on error, displays a `bad` tone `"Interface Error"` toast for 5s. |
| `Round` | `Pluent:Round(number, factor) -> number` | Rounds `number` to `factor` decimal places (`0` = integer). |

---

## 3. Creating & Controlling a Window

### `Pluent:CreateWindow(Config)`

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Window brand title (`RichText = true`). Also displayed on the docked Floating Pill. |
| `TitleColor` | `Color` | Theme `Text` | Custom color for the window title. |
| `SubTitle` | `string` | `nil` | Optional subtitle next to the title (`RichText = true`). Auto-hides in narrow Left sidebar if insufficient width. |
| `SubTitleColor` | `Color` | Theme `SubText` | Custom color for the subtitle. |
| `SubTitlePosition` | `string` | `"Side"` | Accepted and forwarded to `TitleBar` (current `TitleBar` renders inline beside title). |
| `Icon` | `string \| number` | `nil` | Optional Lucide/pack icon or asset ID displayed inside an `AccentSoft` rounded brand box instead of `Logo` / game icon. |
| `Logo` | `string` | `nil` | `nil` = auto game icon (`GameMark`), `"brick"` = 2×2 micro-studs emblem, or direct image asset string. |
| `UseGameIcon` | `boolean` | `true` | Set `false` to force the 2×2 micro-studs emblem instead of the Roblox game icon. |
| `Size` | `UDim2` | `UDim2.fromOffset(660, 500)` | Initial window size (minimum enforced: `480 × 360`). |
| `TabPosition` | `"Left" \| "Top"` | `"Left"` | `"Left"` = full-height sidebar + floating right Canvas Sheet with 50px header; `"Top"` = horizontal scrolling tab bar with gliding pill and full-width canvas. |
| `TabStyle` | `"Tabs" \| "Icons"` | `"Tabs"` | In `"Left"` mode, `"Icons"` starts as a narrow icon-only dock (`58px` rail, `44px` tab width) and disables collapsing. |
| `TabWidth` | `number` | `176` (`44` for `"Icons"`) | Expanded sidebar width in `"Left"` mode (minimum enforced: `152`). |
| `SidebarCollapsible` | `boolean` | `true` | Adds sidebar collapse/expand button in `"Left"` mode (disabled when `TabStyle = "Icons"`). |
| `SidebarCollapsed` | `boolean` | `false` | Starts the left sidebar collapsed in the `58px` icon-only rail. |
| `ColoredTabIcons` | `boolean` | `false` | Keeps all tab & subtab icons tinted with accent/custom color even when unselected. |
| `Search` | `boolean` | `true` | Enables integrated `Ctrl+K` Global Quick Search pill (Left mode) or search icon button (Top mode). Set `false` to disable. |
| `Acrylic` | `boolean` | `false` | Initializes world-space acrylic blur module. |
| `Transparency` | `boolean` | `false` | Initial outer-shell translucency state. |
| `Scale` | `number` | `1` | Initial UI scale. |
| `ReducedMotion` | `boolean` | `false` | Starts with reduced motion enabled. |
| `Theme` | `string` | `"Baseplate"` | Initial theme name (falls back to `"Baseplate"` if invalid). |
| `Accent` | `string \| Color3` | `"Theme"` | Initial accent override. |
| `MinimizeKey` | `Enum.KeyCode` | `Enum.KeyCode.LeftControl` | Keybind that toggles window dock/hide/restore. |
| `MinimizeButton` | `boolean` | `true` | `true` = minimize morphs window into draggable top Floating Pill (`Dock`); `false` = minimize hides window (`Hide`). |
| `MinimizeButtonImage` | `string` | `nil` | Custom `24×24` rounded image asset displayed on the docked Floating Pill instead of `Logo` / game icon. |
| `MinimizeButtonSize` | `any` | `nil` | Forwarded to `Window` config (reserved; dock pill currently renders a fixed `24×24` icon and `46px` height). |

### Window Behavior Notes
- **Entrance animation:** Opens from a `70×70` bouncing 2×2 studs logo brick that morphs into the full window (skipped under reduced motion).
- **Modal mouse unlocker:** Includes a hidden `Modal = true` `TextButton` while open so first-person games unlock the cursor automatically.
- **Drag handles:** Both the `SheetHeader` and `SidebarBrand` drag the window with viewport clamping.
- **Resize grip:** 45-degree corner grip in the bottom-right resizes smoothly within `[480×360, viewport - margin]`.
- **Dock Pill:** Draggable (`threshold = 6px`); tap/click restores the window. Shows a one-time notice toast on first dock naming the active minimize key.
- **Close button (`X`):** Opens a confirmation `Dialog` (`"Unload interface?"` → `"Unload"` / `"Cancel"`).

### Window Methods

| Method | Signature | Description |
| :--- | :--- | :--- |
| `AddTab` | `Window:AddTab(TabConfig) -> Tab` | Adds a navigation tab (and optional `Badge`). See [Section 6](#6-tabs-badges--subtabs). |
| `SelectTab` | `Window:SelectTab(indexOrNameOrTab, instant?)` | Selects a tab by 1-based index, title string, or `Tab` object. |
| `SetSidebarCollapsed` | `Window:SetSidebarCollapsed(collapsed: boolean, instant?)` | Collapses or expands the left sidebar (`"Left"` mode only). |
| `ToggleSidebar` | `Window:ToggleSidebar()` | Toggles left sidebar collapsed state. |
| `OpenSearch` | `Window:OpenSearch()` | Opens/toggles the `Ctrl+K` Global Quick Search palette. |
| `Dock` | `Window:Dock()` | Morphs the window into the draggable Floating Pill. |
| `Restore` | `Window:Restore()` | Restores the window from `"docked"` or `"hidden"` state. |
| `Hide` | `Window:Hide()` | Fades out and hides the window without docking to a pill. |
| `Minimize` | `Window:Minimize()` | Calls `Dock()` (if `MinimizeButton ~= false`) or `Hide()` when open; otherwise `Restore()`. |
| `Toggle` | `Window:Toggle()` | Alias for `Window:Minimize()`. |
| `Maximize` | `Window.Maximize(value, noPos?, instant?)` | Maximizes to viewport (`area - 24px`) or restores previous size (note: defined with dot syntax `Window.Maximize(...)`, not colon). |
| `Tag` | `Window:Tag(TagConfig) -> Tag` | Adds a pill tag to the Sheet Header / TitleBar. See [Section 12](#12-titlebar-tags-windowtag). |
| `Dialog` | `Window:Dialog(DialogConfig) -> Dialog` | Opens a two-zone matte modal dialog. See [Section 11](#11-modal-dialogs-windowdialog). |
| `SetTitle` | `Window:SetTitle(text: string)` | Updates window title, docked pill title, and recalculates pill width. |
| `SetSubtitle` | `Window:SetSubtitle(text: string)` | Updates window subtitle (`""` hides it). |
| `SetTitleColor` | `Window:SetTitleColor(color: Color)` | Sets custom title color. |
| `SetSubtitleColor` | `Window:SetSubtitleColor(color: Color)` | Sets custom subtitle color. |
| `Destroy` | `Window:Destroy(instant?: boolean)` | Delegates to `Pluent:Destroy(instant)`. |

---

## 4. Themes, Accents, Color Formats & Design Tokens

### Accepted Color Format (`Color`)
Every color parameter across Pluent uses `Creator.ResolveColor(val)`, which accepts:
- `Color3` — e.g. `Color3.fromRGB(56, 152, 255)`
- 6-digit hex string (with or without `#`) — e.g. `"#8ccfff"` or `"8ccfff"`
- RGB array table — e.g. `{ 56, 152, 255 }`

### 20 Built-in WCAG-Audited Themes (`Pluent.Themes`)

| Dark Themes (16) | Light Themes (4) |
| :--- | :--- |
| `Baseplate` (default), `Dark`, `Midnight`, `Forest`, `Glacier`, `Darker`, `Nord`, `Dracula`, `Aqua`, `Amethyst`, `Rose`, `Synthwave`, `MidnightGold`, `Brasil`, `Emerald`, `Cosmic` | `Daylight`, `Light`, `Sakura`, `Aero` |

*Easter egg:* In the `Brasil` theme, Slider knobs without a custom `SectionAccent` render as a rotating soccer ball image (`rbxassetid://4642432897`).

### 10 Accent Presets (`Pluent.Accents`)
`Theme` (follows active theme default), `Azure`, `Amber`, `Iris`, `Glacier`, `Emerald`, `Orange`, `Coral`, `Rose`, `Mono` — or pass any `Color3` / hex string / `{ r, g, b }` directly to `Pluent:SetAccent(...)`.

### Core Theme Surface & Semantic Tokens
Every theme defines:
- **Surfaces:** `Canvas`, `Panel`, `Raised`, `Hover`, `Recessed`, `Elevated`
- **Borders:** `Line`, `Strong`
- **Typography:** `Text`, `SubText`, `Faint`
- **Accent:** `Accent`, `AccentInk`, `AccentText`, `AccentHigh`, `AccentDeep`, `AccentSoft`
- **Semantics:** `Success`, `Warning`, `Danger`, `Info`, `Shadow`
- **Flags:** `Dark` (`boolean`), `Name` (`string`)

Legacy Fluent/Pluent token aliases (`AcrylicMain`, `Element`, `Dialog`, `Input`, `ToggleSlider`, `TooltipBackground`, etc.) are also mapped on every theme.

```lua
Pluent:SetTheme("Midnight")
Pluent:SetAccent("Emerald")
Pluent:SetAccent("#ff7eb6")
Pluent:SetScale(1.0)
Pluent:SetReducedMotion(false)
local failures = Pluent:AuditTheme() -- {} when all 20 themes pass WCAG >= 4.5:1
```

---

## 5. Icons System (`Pluent.Icons`)

Pluent embeds a pre-verified offline MIT Lucide icon atlas (~190+ icons in `src/Icons.lua`) for instant zero-HTTP rendering, plus remote pack fallback and custom icon registration.

### Supported Icon Input Formats
1. **Built-in offline Lucide key:** e.g. `"crosshair"`, `"flame"`, `"shield"`, `"sparkles"`, `"check-circle-2"`, `"alert-triangle"`, `"x-circle"`, `"refresh-cw"`, `"trash-2"`, `"copy"`, etc. (Instant, zero HTTP.)
2. **Prefixed icon packs:** `lucide:<name>`, `solar:<name>`, `craft:<name>`, `geist:<name>`, `sfsymbols:<name>`, `gravity:<name>` (fetched from GitHub `Footagesus/Icons` on demand if not built-in; falls back to built-in alias if offline).
3. **Numeric asset ID:** e.g. `10709752035` → converted to `"rbxassetid://10709752035"`.
4. **Direct asset URI:** `"rbxassetid://..."`, `"rbxasset://..."` (including `getcustomasset(...)` local paths), `"rbxthumb://..."` (e.g. player avatars or game thumbnails).
5. **HTTP/HTTPS URLs:** `"http://..."` / `"https://..."`
   - In **`CardGrid`**: automatically downloaded, disk-cached in `TluentCache/`, and loaded via `getcustomasset` (requires executor `getcustomasset` + `writefile` + `isfile`).
   - In **`Icons.lua` (Notifications, Tabs, Buttons, etc.)**: passed through as the raw URL string; Roblox `ImageLabel.Image` does **not** render raw `https://` URLs directly — use `rbxassetid://`, `rbxthumb://`, or download to disk and pass `getcustomasset(path)` (`rbxasset://...`).
6. **Table format:** `{ "rbxassetid://...", { ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero } }`.

### Icon Module Methods (`Pluent.Icons`)

| Method | Description |
| :--- | :--- |
| `Icons.AddIcons(packName, iconsData)` | Registers custom icons (numeric ID, `"rbxassetid://..."`, or `{ Image, ImageRectSize, ImageRectPosition, Parts }`) under `packName` so they can be used as `"packName:iconName"`. |
| `Icons.SetIconsType(iconType)` | Changes default icon pack (default `"lucide"`). |
| `Icons.Icon(icon, type?, defaultFormat?)` | Resolves icon to asset table or string. |
| `Icons.GetIcon(icon, type?)` | Returns resolved asset string or table (`DefaultFormat = false`). |
| `Icons.Icon2(icon, type?)` | Returns `{ asset, meta }` format (`DefaultFormat = true`). |
| `Icons.Apply(imageLabel, iconName, iconType?) -> boolean` | Applies icon directly onto an `ImageLabel` (clears image and returns `false` if unresolved). |
| `Icons.Image(config) -> { IconFrame, ... }` | Creates an `ImageLabel` with `{ Icon, Type, Colors, Size }` (supports multi-part icons). |
| `Icons.GetIconPack(packName)` | Fetches/returns cached pack table. |
| `Icons.Verify() -> string[]` | Calls `ContentProvider:PreloadAsync` on all built-in Lucide IDs and returns any failed asset URLs. |

```lua
-- Register custom images/icons once and use anywhere (Tabs, Buttons, Notify, etc.)
Pluent.Icons.AddIcons("myhub", {
    logo = 1234567890,
    sword = "rbxassetid://9876543210",
})
Pluent:Notify({ Title = "Drop!", Icon = "myhub:sword", Tone = "success" })
```

### Notable Built-in Offline Lucide Keys
`activity`, `alert-circle`, `alert-triangle`, `arrow-down`, `arrow-down-wide-narrow`, `arrow-left`, `arrow-right`, `arrow-up`, `arrow-up-right`, `at-sign`, `backpack`, `bell`, `binary`, `bookmark`, `bot`, `box`, `boxes`, `bug`, `camera`, `check`, `check-check`, `check-circle`, `check-circle-2`, `chevron-down`, `chevron-left`, `chevron-right`, `chevron-up`, `chevrons-up`, `circle`, `circle-dot`, `clipboard`, `clipboard-list`, `clock`, `cloud`, `code`, `code-2`, `command`, `compass`, `component`, `copy`, `corner-down-left`, `corner-down-right`, `cpu`, `crosshair`, `crown`, `database`, `download`, `edit`, `edit-2`, `edit-3`, `eraser`, `expand`, `external-link`, `eye`, `eye-off`, `file`, `file-code`, `file-plus`, `file-search`, `file-text`, `filter`, `flag`, `flame`, `flask-conical`, `folder`, `folder-open`, `folder-tree`, `function-square`, `gamepad-2`, `gem`, `git-branch`, `git-commit`, `globe`, `hammer`, `hand`, `hard-drive`, `hash`, `help-circle`, `history`, `home`, `image`, `info`, `key`, `keyboard`, `layers`, `layout-dashboard`, `layout-grid`, `layout-list`, `layout-template`, `leaf`, `link`, `list`, `list-checks`, `loader`, `loader-2`, `locate`, `lock`, `log-in`, `log-out`, `map-pin`, `maximize`, `maximize-2`, `message-square`, `minimize`, `minimize-2`, `minus`, `monitor`, `moon`, `more-horizontal`, `more-vertical`, `mouse-pointer`, `mouse-pointer-2`, `mouse-pointer-click`, `move`, `navigation`, `network`, `package`, `palette`, `panel-left`, `panel-left-close`, `panel-left-open`, `panel-right`, `paperclip`, `pause`, `pencil`, `play`, `plus`, `power`, `puzzle`, `radio`, `redo`, `refresh-ccw`, `refresh-cw`, `repeat`, `rocket`, `rotate-ccw`, `rotate-cw`, `ruler`, `save`, `scan`, `scan-line`, `scroll`, `search`, `send`, `server`, `settings`, `settings-2`, `share`, `share-2`, `shield`, `shield-check`, `shuffle`, `sidebar`, `sidebar-close`, `sidebar-open`, `sliders`, `sliders-horizontal`, `snowflake`, `sparkles`, `sprout`, `square`, `star`, `stop-circle`, `sun`, `sword`, `swords`, `table`, `tag`, `target`, `terminal`, `terminal-square`, `text-cursor-input`, `thumbs-up`, `timer`, `toggle-left`, `trash`, `trash-2`, `trash-bin`, `trees`, `type`, `undo`, `undo-2`, `unlock`, `upload`, `user`, `users`, `view`, `wand`, `wand-2`, `wifi`, `wrench`, `x`, `x-circle`, `zap`, `zoom-in`.

---

## 6. Tabs, Badges & SubTabs

### `Window:AddTab(TabConfig)`

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | — | Tab label (`RichText = true`). |
| `Icon` | `string \| number` | `nil` | Optional icon. When sidebar is collapsed without an icon, renders the uppercase first character of `Title`. |
| `TitleColor` | `Color` | Theme `Text`/`SubText` | Exact color when selected; vibrancy boosted on hover, slightly dimmed when idle. |
| `IconColor` | `Color \| false` | Inherits `TitleColor` | Custom icon color. Set `false` to keep icon neutral instead of inheriting `TitleColor`. |
| `InactiveIconColor` | `Color` | `nil` | Specific icon color while unselected (no fade dimming). |
| `ActiveIconColor` | `Color` | `nil` | Specific icon color while selected. |
| `AlwaysColorIcon` | `boolean` | `Window.ColoredTabIcons` | Keeps the tab icon accent-colored even when unselected. |
| `HeaderColor` | `Color` | `TitleColor` | Color for the rolling Sheet Header title when this tab is active. |
| `Badge` | `table` | `nil` | Calls `Tab:AddBadge(config)` immediately. |

*Micro-interaction:* Hovering `settings`/`settings-2` icons rotates them smoothly (+55°); `wrench`/`swords`/`hammer` tilt (-14°).

### Tab Methods
- `Tab:AddSection(titleOrConfig) -> Section`
- `Tab:AddRow(rowConfig?) -> Row`
- `Tab:AddSubTab(titleOrConfig) -> SubTab`
- `Tab:AddSubTabBar(barConfig) -> { [name] = SubTab }`
- `Tab:SelectSubTab(indexOrNameOrSubTab, instant?)`
- `Tab:AddBadge(badgeConfig) -> Badge`
- `Tab:SetTitleColor(color)`
- `Tab:SetIconColor(color)`
- `Tab:SetHeaderColor(color)`
- Plus all `Add*` element constructors (`AddToggle`, `AddButton`, `AddSlider`, `AddDropdown`, `AddSegmented`, `AddCardGrid`, `AddStatRow`, `AddProgressBar`, `AddCode`, `AddInput`, `AddKeybind`, `AddColorpicker`, `AddParagraph`, `AddDivider`).

### Tab Badge (`Tab:AddBadge(BadgeConfig)`)

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `""` | Badge text. |
| `Color` | `Color \| ColorSequence` | `nil` | Colors the status dot, chip stroke mix, and text (or fills the chip with a gradient if `ColorSequence`). |
| `TextColor` | `Color` | Auto contrast | Custom text color (used with `ColorSequence` or icons). |
| `Icon` | `string \| number` | `nil` | Replaces the default 5px status dot with a 10×10 icon. |
| `Rotation` | `number` | `0` | Gradient rotation when `Color` is a `ColorSequence`. |
| `BackgroundTransparency` | `number` | `0` | Background transparency when using a `ColorSequence`. |

Badge methods: `badge:SetTitle(text)`, `badge:SetColor(colorOrTable)`, `badge:Destroy()`, `badge.Frame`.

### SubTabs (`Tab:AddSubTab` / `Tab:AddSubTabBar`)
First `AddSubTab` call automatically creates the recessed horizontal segmented bar with a gliding tactile pill and hides the tab's direct scrolling container. The first SubTab is auto-selected.

`SubConfig` options:
| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `"SubTab N"` | SubTab label (`RichText = true`; also accepts bare string shorthand). |
| `Icon` | `string \| number` | `nil` | Optional `14×14` icon. |
| `TitleColor` | `Color` | Theme default | Custom label color. |
| `IconColor` | `Color \| false` | Inherits `TitleColor` | Custom icon color (`false` keeps neutral). |
| `InactiveIconColor` | `Color` | `nil` | Icon color while unselected. |
| `ActiveIconColor` | `Color` | `nil` | Icon color while selected. |
| `AlwaysColorIcon` | `boolean` | `Window.ColoredTabIcons` | Keep icon colored when idle. |
| `PillColor` / `BackgroundColor` / `Color` | `Color` | Theme default | Custom active gliding pill background color. |
| `Accent` / `AccentColor` | `Color` | `nil` | Default accent color inherited by child sections/rows/controls. |

`AddSubTabBar({ SubTabs = { ... }, Default = "TabName" })` creates multiple SubTabs at once (or pass a raw array of entries) and returns a `{ [Name] = SubTab }` lookup map.

SubTab methods: `SetTitle(text)`, `SetTitleColor(c)`, `SetIconColor(c)`, `SetPillColor(c)`, `AddSection(cfg)`, `AddRow(cfg)`, plus all `Add*` element constructors.

---

## 7. Sections, Multi-Column Rows & Dividers

### `Tab:AddSection(TitleOrConfig)` / `SubTab:AddSection(TitleOrConfig)`
Accepts a plain string `"Section Title"` or a config table:

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `""` | Section header title (`RichText = true`). |
| `Description` / `Subtitle` | `string` | `nil` | Optional subtitle rendered inside collapsible accordion headers. |
| `Icon` | `string \| number` | `nil` | Optional icon (`14×14` standard, `16×16` accordion). |
| `Justify` | `"Left" \| "Center" \| "Right"` | `"Left"` | Horizontal title alignment. |
| `Accent` / `AccentColor` / `ThemeColor` / `Color` | `Color` | `nil` | Soft matte tint when collapsed (relaxes to `$Panel` when open) + inherited by all child controls inside the section. |
| `TitleColor` | `Color` | Theme `Text`/`SubText` | Colors ONLY the section title text without tinting the card or child controls. |
| `Collapsible` | `boolean` | `false` | Renders an integrated single-card matte accordion with rotating spring chevron. |
| `DefaultOpen` | `boolean` | `true` | Initial open state when `Collapsible = true`. |
| `Before` / `After` / `Index` / `LayoutOrder` | — | — | Positional ordering inside the parent container. |

Section methods: `SetTitle(text)`, `SetTitleColor(color)`, `SetAccent(color)`, `SetOpen(open, instant?)`, `AddRow(rowConfig?)`, `Destroy()`, order methods (`MoveBefore`, `MoveAfter`, `SetOrder`, `GetOrder`, `SetVisible`), plus all `Add*` element constructors.

*Automatic dividers:* Flat rows placed inside a `SectionCard` automatically receive 1px inset `$Line` dividers between siblings (suppressed cleanly around button rows).

### `Tab:AddRow(Config)` / `SubTab:AddRow(Config)` / `Section:AddRow(Config)`
Horizontal multi-column container that automatically divides width and **equalizes sibling heights**.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Gap` | `number` | `8` | Horizontal gap between columns in pixels. |
| `Weights` | `number[]` | Equal split | Proportional column weights (e.g. `{ 2, 1 }` gives first item 2/3 width, second 1/3). |
| `Accent` / `AccentColor` / `Color` | `Color` | Inherited | Accent passed to child controls in this row. |
| `Before` / `After` / `Index` / `LayoutOrder` | — | — | Positional ordering. |

Row methods: `Reflow()`, `Destroy()`, order methods, plus all `Add*` element constructors.

---

## 8. Dynamic Positional Insertion & Reordering

Every `Add*` element, `Section`, and `Row` passes its `Config` through `Creator.ApplyOrder` and attaches runtime reordering methods:

| Config Field | Description |
| :--- | :--- |
| `Before = obj` | Inserts immediately before the target element, section, row, or GuiObject. |
| `After = obj` | Inserts immediately after the target element, section, row, or GuiObject. |
| `Index = n` | 1-based position inside the container (`Index = 1` = top). |
| `LayoutOrder = n` | Explicit numeric `LayoutOrder`. |

### Attached Runtime Methods
- `obj:MoveBefore(target) -> obj`
- `obj:MoveAfter(target) -> obj`
- `obj:SetOrder(orderOrIndex, isIndex?) -> obj` (pass `true` as second arg to treat first arg as 1-based index)
- `obj:GetOrder() -> number`
- `obj:SetVisible(visible: boolean) -> obj`

---

## 9. Elements (Complete Reference)

Note the constructor signatures:
- **No `Idx` (config only):** `AddButton(Config)`, `AddParagraph(Config)`, `AddCode(Config)`, `AddDivider(Config?)`
- **`Idx` required:** `AddToggle(Idx, Config)`, `AddSlider(Idx, Config)`, `AddDropdown(Idx, Config)`, `AddSegmented(Idx, Config)`, `AddInput(Idx, Config)`, `AddKeybind(Idx, Config)`, `AddColorpicker(Idx, Config)`
- **`Idx` optional (both `(Idx, Config)` and `(Config)` work):** `AddStatRow`, `AddProgressBar`, `AddCardGrid`

Every element built on `Components.Element` (Toggle, Slider, Dropdown, Segmented, Input, Keybind, Colorpicker, Paragraph) supports `RichText = true` on titles/descriptions, `TitleColor`, `DescriptionColor`, `Accent`/`AccentColor`, positional ordering fields, and methods `SetTitle(t)`, `SetDesc(d)`, `SetTitleColor(c)`, `SetDescColor(c)`, `Destroy()`, plus order methods.

---

### Paragraph (`AddParagraph`)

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

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Header text (`RichText = true`). |
| `Content` | `string` | `""` | Body text (`RichText = true`). |
| `TitleColor` | `Color` | Theme `Text` | Custom title color. |
| `ContentColor` / `DescriptionColor` | `Color` | Theme `SubText` | Custom body color. |
| `BackgroundColor` | `Color` | `nil` | Forces a standalone card with custom background color (even inside a Section). |
| `BackgroundTransparency` | `number` | `0` | Background transparency when using a standalone card. |
| `Justify` | `"Left" \| "Center" \| "Right"` | `"Left"` | Horizontal alignment for title and content. |
| `Accent` / `AccentColor` | `Color` | Inherited | Optional accent color. |

Methods: `SetTitle(t)`, `SetDesc(d)`, `SetTitleColor(c)`, `SetContentColor(c)` (alias of `SetDescColor`), `Destroy()`.

---

### StatRow (`AddStatRow`)

Matte KPI tiles with direct inline icons, automatic `+` (Success) / `-<digit>` (Danger) subtitle coloring, and per-character vertical rolling digit animation (`NumberRoller`).

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Items` | `table[]` | `{}` | Array of tile configs (below). |
| `Gap` | `number` | `8` | Horizontal gap between tiles. |
| `Accent` / `AccentColor` | `Color` | Inherited | Default tile icon/value tint. |

Each item in `Items`:
| Field | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Id` / `Key` | `any` | `Label` or index | Lookup key for `Set`/`Get`. |
| `Label` / `Title` | `string` | `""` | Top metric label (`RichText = true`). |
| `Value` | `string \| number` | `"--"` | Large rolling value (`21px Bold`). |
| `Sub` | `string` | `nil` | Optional subtitle (`+...` auto-tints Success; `-<digit>...` auto-tints Danger). |
| `Icon` | `string \| number` | `nil` | Optional `14×14` icon inline with label. |
| `Color` / `Accent` | `Color` | `SectionAccent` | Tints the icon (and the value if `ColorValue = true`), auto-adjusted for ≥ 4.5:1 contrast. |
| `ColorValue` | `boolean` | `false` | If `true`, also colors the main value digits with `Color`. |

Methods:
- `Stats:Set(idOrIndex, value?, sub?, color?, direction?, instant?)`
- `Stats:SetValues({ [id] = valueOrTable })` where table form is `{ Value, Sub, Color, Direction, Instant }`
- `Stats:Get(idOrIndex) -> any`
- `Stats:Destroy()`

---

### ProgressBar (`AddProgressBar`)

Spring-animated progress track with rolling `14px SemiBold` digits and a smoothly width-animated readout pill.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Row title (`RichText = true`). |
| `Description` | `string` | `nil` | Optional description (`RichText = true`). |
| `Value` | `number` | `0` | Initial value (clamped `0..Max`). |
| `Max` | `number` | `100` | Maximum value (min `1e-6`). |
| `Color` / `Accent` / `AccentColor` | `Color` | Inherited / Theme `Accent` | Fill bar color. |
| `ShowPercent` | `boolean` | `true` | Displays percentage (`94%`, `98.5%`). Set `false` for `value / max` with `Suffix`. |
| `Suffix` | `string` | `""` | Unit appended when `ShowPercent = false`. |
| `Format` | `function(val, max, pct) -> string` | `nil` | Custom readout formatter. |
| `TitleColor` | `Color` | Theme `Text` | Custom title color. |
| `DescriptionColor` | `Color` | Theme `SubText` | Custom description color. |

Methods: `SetValue(value, maxVal?, instant?)`, `SetProgress(pct0to1, instant?)`, `SetTitle(t)`, `SetDesc(d)`, `SetColor(color)`, `Destroy()`.

---

### Button (`AddButton`)

Tactile button with cursor-following `UIGradient` sheen, optional 3px physical brick depth (`Solid = true`), two-click `Confirm`, and spin-swap `Flash`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Button text (`RichText = true`). |
| `Description` | `string` | `nil` | Optional subtitle (`RichText = true`). Inside a `Row` without description, button renders compact & centered. |
| `Callback` | `function()` | `function() end` | Click handler. |
| `Variant` | `"Primary" \| "Accent" \| "Success" \| "Danger" \| "Warning"` | `nil` | Semantic style tone. |
| `Color` / `BackgroundColor` | `Color` | `nil` | Custom color tone (overrides `Variant` surface/hover tint). |
| `Accent` / `AccentColor` | `Color` | Inherited | Subtle icon tint when no `Variant`/`Color` is set. |
| `Solid` | `boolean` | `false` | `true` = high-emphasis solid fill with 3px brick ledge depth. |
| `Icon` | `string \| number \| false` | `"refresh-cw"` if title contains `"refresh"`, else `"chevron-right"` | Set `false` to hide the icon. |
| `IconPosition` | `"start" \| "end"` | `"start"` in compact row, else `"end"` | Icon placement. |
| `Confirm` | `boolean \| table` | `false` | Two-click confirmation. Table options: `{ Text = "Click again to confirm", Duration = 3.0, Icon = "alert-triangle" }`. |
| `TitleColor` | `Color` | Auto | Custom title color. |
| `DescriptionColor` | `Color` | Auto | Custom description color. |
| `IconColor` | `Color` | Auto | Custom icon color. |

Methods: `SetTitle(t)`, `SetDesc(d)`, `SetTitleColor(c)`, `SetDescColor(c)`, `SetIconColor(c)`, `SetColor(c)`, `Flash(tempTitle?, tempIcon?, seconds?)` (defaults: icon `"check"`, `1.4s`), `Destroy()`.

---

### Toggle (`AddToggle`)

Squash-and-stretch spring switch with hover knob anticipation. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Toggle title. |
| `Description` | `string` | `nil` | Optional description. |
| `Default` | `boolean` | `false` | Initial state. |
| `Accent` / `AccentColor` | `Color` | Inherited | Custom active track color. |
| `Callback` | `function(value: boolean)` | `function() end` | Fires on init and every `SetValue`. |

Methods: `SetValue(bool, instant?)`, `OnChanged(fn)` (immediately invokes `fn(Value)`), `Destroy()`.

---

### Slider (`AddSlider`)

Includes Ghost Hover Preview (forward & backward), floating Grab Readout Bubble, editable value pill, and drag scroll-locking. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Slider title. |
| `Description` | `string` | `nil` | Optional description. |
| `Default` | `number` | **Required** | Initial value. |
| `Min` | `number` | **Required** | Minimum value. |
| `Max` | `number` | **Required** | Maximum value. |
| `Rounding` | `number` | **Required** | Decimal places passed to `Pluent:Round` (`0` = integer). |
| `Suffix` | `string` | `""` | Unit string appended to readout pill and bubble (e.g. `"%"`, `"m"`, `"s"`). |
| `StepButtons` | `boolean` | `false` | Adds inline `-` and `+` stepper buttons next to the editable value pill. |
| `Step` | `number` | Auto (`10^-Rounding` or `1`) | Increment/decrement step amount when `StepButtons = true`. |
| `Format` | `function(val) -> string` | `nil` | Custom value display formatter. |
| `Accent` / `AccentColor` | `Color` | Inherited | Custom fill/knob/ghost tint. |
| `Callback` | `function(value: number)` | `function() end` | Fires on init and every value change. |

Methods: `SetValue(val, direct?)`, `OnChanged(fn)`, `Destroy()`.

---

### Dropdown (`AddDropdown`)

Overlay-mounted unfolding popover with single-clock roll animation, keyboard navigation (`Up`/`Down`/`Enter`/`Esc`), search bar with clear button, optional `Select all`/`Clear` pills, option icons & colors, and auto-close when scrolled offscreen. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | — | Dropdown title. |
| `Description` | `string` | `nil` | Optional description. |
| `Values` | `array` | `{}` | Strings/numbers, or tables `{ Value (or Id/Name/Label/Title), Label (or Title/Text), Icon, Color (or TextColor), IconColor }`. |
| `ValueColors` | `{ [val] = Color }` | `nil` | Color map for primitive `Values` entries. |
| `ValueIcons` | `{ [val] = Icon }` | `nil` | Icon map for primitive `Values` entries. |
| `ValueIconColors` | `{ [val] = Color }` | `nil` | Icon color map for primitive `Values` entries. |
| `Default` | `any \| table` | `nil` | Initial value (single: value or 1-based index; multi: array `{ "A", "B" }` or map `{ A = true }`). |
| `Multi` | `boolean` | `false` | Enables multi-select (`Value` is a `{ [val] = true }` dictionary). |
| `Search` | `boolean` | `false` | Adds inline search filter bar with clear (`x`) button. |
| `AutoFocusSearch` | `boolean` | `false` | Auto-focuses search box when opened on keyboard devices. |
| `AllowSelectAll` | `boolean` | `true` (when `Multi`) | Shows pinned `Select all` / `Clear` pills (set `false` to hide). |
| `AllowNull` | `boolean` | `false` | Allows deselecting the last item in single-select mode. |
| `CloseOnSelect` | `boolean` | `true` (single) | Closes after picking an item in single mode (if searching and `CloseOnSelect == nil`, keeps open until explicit `true`). |
| `CompactMulti` | `boolean` | `true` | Summarizes 4+ selected multi items as `"A, B +N"` (full list shown on hover tooltip). |
| `Width` | `number` | `172` (`116` in Row) | Trigger pill width. |
| `MaxWidth` | `number` | `min(340, area.X - 24)` | Maximum popover width. |
| `MaxHeight` | `number` | `min(264, area.Y * 0.42)` | Maximum scrollable list height. |
| `Accent` / `AccentColor` | `Color` | Inherited | Highlight tone for selected rows and focus ring. |
| `Callback` | `function(value)` | `function() end` | Fires on change (returns scalar in single mode, `{ [val] = true }` map in multi mode). |

Methods: `Open()`, `Close(instant?)`, `SetValue(val)`, `SetValues(newValues)`, `SelectAll(respectFilter?)`, `DeselectAll(respectFilter?)`, `GetActiveValues()` (returns array in multi mode, `1`/`0` in single mode), `Display()`, `BuildDropdownList()`, `ApplySearch(skipReposition?)`, `OnChanged(fn)`, `Destroy()`.

---

### Segmented (`AddSegmented`)

Recessed horizontal switcher with a sliding soft-tinted tactile pill. Registered in `Pluent.Options[Idx]` and supported by `SaveManager`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Row title. |
| `Description` | `string` | `nil` | Optional description. |
| `Values` | `array` | **Required** | Strings/values, or `{ Value (or Id/Label/Title), Label (or Title), Icon, Color (or TextColor), IconColor }`. |
| `ValueColors` | `{ [val] = Color \| Token }` | `nil` | Color map (accepts hex/`Color3`/`{r,g,b}` or semantic tokens: `"Success"`, `"Warning"`, `"Danger"`, `"Info"`, `"Accent"`, `"Primary"`). |
| `ValueIcons` | `{ [val] = Icon }` | `nil` | Icon map for primitive `Values` entries. |
| `ValueIconColors` | `{ [val] = Color \| Token }` | `nil` | Icon color map. |
| `Default` | `any` | `Values[1]` | Initially selected value. |
| `TintInactive` | `boolean` | `false` | Subtly tints unselected option labels/icons with their assigned color. |
| `Accent` / `AccentColor` | `Color` | Inherited | Fallback active icon tint. |
| `Callback` | `function(value)` | `function() end` | Fires on init and every selection. |

Methods: `SetValue(val, instant?)`, `OnChanged(fn)`, `Destroy()`.

---

### CardGrid (`AddCardGrid`)

Responsive grid with automatic column recalculation, live search, sliding filter pills, remote `https://` image disk caching (`TluentCache/` via `getcustomasset`), Lucide icons, rarity borders, and a matte Action Sheet modal (supporting both Button and Toggle action rows).

#### Grid Config

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Cards` / `Items` | `table[]` | `{}` | Initial card configs (see below). |
| `MinCardWidth` | `number` | `116` (136 for icon-only grids) | Auto-column target minimum width (min `76`). |
| `MinColumns` / `MaxColumns` | `number` | `1` / `8` | Auto-column clamp bounds. |
| `Columns` | `number` | `nil` | Forces a fixed column count. |
| `Gap` | `number` | `8` | Spacing between cards. |
| `CardHeight` | `number` | Auto | Explicit card height (min `52`). |
| `MediaAspect` | `number` | `0.62` | Media well height ratio relative to card width (clamped `54–146px`). |
| `ShowMediaWell` | `boolean?` | Auto | Auto-shown if any card has `Image`/`Icon`; set `false` for compact text-only cards or `true` to force wells. |
| `ShowSelectedCheck` | `boolean?` | Auto | Shown on media cards, hidden on compact text-only cards unless explicitly `true`. |
| `Search` | `boolean` | `false` | Adds live search bar above the grid. |
| `SearchPlaceholder` | `string` | `"Search..."` | Search input placeholder. |
| `Filters` | `array` | `nil` | Strings or `{ Value (or Label/Title), Label (or Title), Color }`. |
| `DefaultFilter` | `any` | `"All"` | Initial active filter value. |
| `MatchFilter` | `function(card, filterVal) -> boolean` | Auto | Custom filter matcher (default checks `card.Filter`/`Category`/`Rarity`/`Tag`, `Subtitle`, and `Badge.Text`). |
| `FilterFn` | `function(card) -> boolean` | `nil` | Extra predicate run alongside search & filter pills. |
| `Sort` | `function(a, b) -> boolean` | `nil` | Comparator passed to `table.sort`. |
| `EmptyText` | `string` | `"No items"` | Message shown when zero cards match. |
| `Actions` | `table[] \| function(card, data) -> table[]` | `nil` | Default Action Sheet rows for all cards. |
| `OnCardClick` | `function(card, data)` | `nil` | Fallback click handler when no actions exist (or `OpenActionsOnClick = false`). |
| `OnAction` | `function(action, card, data, toggleState?)` | `nil` | Global hook fired after any Action Sheet button or toggle activates. |
| `Accent` / `AccentColor` | `Color` | Inherited | Fallback accent color. |

#### Card Config

| Field | Type | Description |
| :--- | :--- | :--- |
| `Id` | `any` | Unique key (auto-generated if omitted). Re-adding an existing `Id` replaces the old card. |
| `Title` | `string` | Card title (default `"Item"`). |
| `Subtitle` | `string` | Secondary line. |
| `Description` | `string` | Shown inside the Action Sheet (`RichText = true`). |
| `Image` / `Icon` | `string \| number` | `rbxassetid://`, `rbxthumb://`, numeric ID, `https://` (cached via `getcustomasset`), or Lucide/pack icon. |
| `ImageColor` | `Color` | Optional image/icon tint. |
| `Color` / `RarityColor` / `Accent` | `Color` | Rarity/accent border, well tint, selected ring, and badge tint. |
| `TitleColor` / `SubtitleColor` | `Color` | Override text colors. |
| `Badge` / `BadgeColor` | `string \| { Text/Title/Label, Color, TextColor }` | Top-right status chip. |
| `Selected` | `boolean` | Highlights border & shows checkmark badge. |
| `Locked` | `boolean` | Displays lock badge. |
| `Meta` | `array` | Shown as tiles inside Action Sheet: strings or `{ Label/Key, Value, Color }`. |
| `Filter` / `Category` / `Rarity` / `Tag` | `any` | Matched by filter pills. |
| `Data` | `any` | Arbitrary user payload passed to callbacks. |
| `Actions` | `table[] \| function` | Per-card override of `Grid.Actions`. |
| `Callback` | `function(card, data)` | Per-card click handler (when no actions or `OpenActionsOnClick = false`). |
| `OpenActionsOnClick` | `boolean` | Set `false` to fire click handler on left-click and open Action Sheet on right-click. |
| `LayoutOrder` | `number` | Manual sort order when no `Sort` function is set. |

#### Action Sheet Entry Config
- **Button row (default):** `{ Title, Description?, Icon?, Variant?, Color?, Solid?, Disabled?, TitleColor?, IconColor?, CloseOnClick? = true, Callback = function(card, data, closeFn) end }`
- **Toggle row (`Type = "Toggle"`):** `{ Type = "Toggle", Title, Description?, Value/Default?, Icon?, Variant?, Color?, Disabled?, TitleColor?, IconColor?, Callback = function(state, card, data, closeFn) end }`

#### Grid & Card Methods
- **Grid:** `AddCard(cfg)`, `AddCards(list)`, `SetCards(list)` (alias `SetItems`), `RemoveCard(idOrCard)`, `GetCard(id)`, `GetCards()`, `Clear()`, `SetSearch(text)`, `SetFilter(value)`, `SetFilterFn(fn)`, `SetSort(fn)`, `SetMinCardWidth(w)`, `SetColumns(cols)`, `SetGap(gap)`, `GetColumns()`, `OpenCardActions(idOrCard)`, `CloseActions(instant?)`, `Refresh(slideDir?)`, `Destroy()`.
- **Card:** `SetTitle(t)`, `SetSubtitle(s)`, `SetDescription(d)`, `SetImage(img, imageColor?)`, `SetColor(c)`, `SetBadge(badge, color?)`, `SetSelected(bool)`, `SetLocked(bool)`, `SetMeta(meta)`, `SetActions(actionsOrFn)`, `AddAction(actionCfg)`, `Update(patchTable)`, `OpenActions()`, `Destroy(skipRefresh?)`.

---

### Code (`AddCode`)

Syntax-highlighted Luau code block with spin-swap clipboard copy button (`Creator.TryCopy`). Shows a warning toast if the executor does not expose `setclipboard` / `toclipboard`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `Language` | Header label (monospace). |
| `Language` | `string` | `"luau"` | `"lua"` / `"luau"` enables keyword/string/comment/number highlighting; other values render plain escaped text. |
| `Code` / `Content` | `string` | `""` | Source text. |

Methods: `SetCode(newCode)`, `Destroy()`, order methods.

---

### Table (`AddTable`)

Native matte data table with an integrated optional header bar & row-count pill, tactile click-to-sort column headers (custom tier `SortOrder` / `SortRank`, `SortKey`, `SortValue`, `SortCompare`, and smart numeric/suffix/natural auto-sorting with a rotating Lucide chevron), soft inset hairlines, rounded hover highlight plates, optional soft tinted `Badge` pills, status `Dot` indicators, `Mono` tabular numeric columns, pooled row reuse, and dirty-fingerprint skipping for zero-GC 1 Hz live updates.

```lua
local tbl = Section:AddTable("GachaInfo", {
    Title = "Gacha Info",
    Columns = {
        { Key = "item", Title = "Item", Width = 0.34 },
        {
            Key = "rarity",
            Title = "Rarity",
            Width = 0.25,
            Badge = true,
            -- Lowest -> Highest (first click sorts Desc: Secret -> Common; or pass { Common = 1, Secret = 6 })
            SortOrder = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" },
        },
        { Key = "chance", Title = "Chance", Width = 0.23, Align = "Right", Mono = true },
        { Key = "owned", Title = "Owned", Width = 0.18, Align = "Right", Dot = true },
    },
    Rows = {
        { item = "Six Paths Eye", rarity = { Text = "Secret", Color = "#ec4899" }, chance = "0.005%", owned = { Text = "No", Color = "#94a3b8" } },
    },
    DefaultSort = { Key = "rarity", Direction = "desc" },
    MaxHeight = 270,
    EmptyText = "No data yet",
})
```

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `nil` | Optional integrated header bar title (`RichText = true`). |
| `TitleColor` | `Color` | Theme `Text` | Custom header title color. |
| `Description` | `string` | `nil` | Optional caption displayed above the table shell. |
| `Columns` | `table[]` | `{ "Value" }` | Column specs: `{ Key, Title, Width (or Weight), Align ("Left" \| "Center" \| "Right"), Mono, Badge, Dot, Color, Sortable, SortOrder (array low->high or `{ Name = rank }` map), SortOrderHighFirst, SortKey, SortValue (fn), SortCompare (fn), SortType ("auto" \| "number" \| "string"), SortDir ("asc" \| "desc") }`. |
| `Rows` | `table[]` | `{}` | Row tables keyed by column `Key` (or index). Cell values can be primitives or `{ Text (or Value), Color, Bold, Mono, Badge, Dot, SortValue (or Sort / Rank) }`. |
| `Sortable` | `boolean` | `true` | Enables click-to-sort column headers (`desc`/`asc` toggle + clear on 3rd click; live `SetRows` preserves active sort). |
| `DefaultSort` | `table \| string` | `nil` | Initial sort state: `{ Key = "rarity", Direction = "desc" }` or `"rarity"`. |
| `AllowClearSort` | `boolean` | `true` | When `true`, clicking an active column a 3rd time restores original row order. |
| `OnSort` | `function` | `nil` | Callback `(colKey, direction)` fired whenever sort changes (`nil, nil` when cleared). |
| `RowHeight` | `number` | `32` | Height per row in pixels (min `28`). |
| `MaxHeight` | `number` | `224` | Max scrollable body height (`0` = unlimited). |
| `MaxRows` | `number` | `0` | Maximum retained rows (`0` = unlimited). |
| `Striped` | `boolean` | `false` | Optional subtle alternating tonal tint (off by default for a clean unified surface). |
| `ShowHeader` | `boolean` | `true` | Shows/hides the column label row. |
| `ShowCount` | `boolean` | `true` | Shows/hides the row count pill inside the integrated `Title` bar. |
| `EmptyText` | `string` | `"No data yet"` | Centered empty-state label. |

Methods: `SetRows(rows)`, `SetColumns(cols)`, `AddRow(row, prepend?)`, `Sort(colKey, direction?)`, `ClearSort()`, `GetSort()`, `Clear()`, `SetEmptyText(text)`, `SetTitle(text)`, `Destroy()`.

---

### OrderList (`AddOrderList`)

Tactile drag-and-drop reorderable priority list with a crisp vector 6-dot drag grip, press-and-hold drag reordering (PC Mouse + Mobile Touch with ancestor scroll locking), lifted floating ghost card + `2px $Accent` drop indicator in `Overlay.Root`, inline `^` / `v` move buttons, and a `...` quick action popover (`Move to Top` / `Move to Bottom`). Registered in `Pluent.Options[Idx]` with `Type = "OrderList"` and full `SaveManager` persistence.

```lua
local prio = Section:AddOrderList("FeaturePriority", {
    Title = "Feature Priority",
    Values = {
        { Value = "Gamemodes", Label = "Gamemodes", Icon = "castle", IconColor = "#ef4444" },
        { Value = "Quests", Label = "Quests", Icon = "scroll-text", IconColor = "#22c55e" },
        { Value = "Auto Farm", Label = "Auto Farm", Icon = "swords", IconColor = "#f97316" },
    },
    MaxHeight = 180,
    Callback = function(order)
        print(table.concat(order, " > "))
    end,
})
```

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `nil` | Optional list header label. |
| `Description` | `string` | `nil` | Optional helper description. |
| `Values` / `Default` | `array` | `{}` | Strings or `{ Value, Label (or Title), Icon, Color, IconColor, Tag, TagColor }`. |
| `RowHeight` | `number` | `34` | Height per row (min `30`). |
| `Gap` | `number` | `4` | Vertical gap between draggable cards. |
| `MaxHeight` | `number` | `232` | Max scrollable height before internal vertical scrolling activates. |
| `ShowArrows` | `boolean` | `true` | Shows inline up/down arrow buttons. |
| `ShowMenu` | `boolean` | `true` | Shows `...` quick menu (`Move to Top` / `Move to Bottom`). |
| `Accent` / `AccentColor` | `Color` | Inherited | Drop indicator & active drag ring color. |
| `Callback` | `function(order: string[])` | `nil` | Fires with ordered array of `Value` strings on reorder or `SetValue`. |

Methods: `GetValue() -> string[]`, `SetValue(order, skipCallback?)`, `SetValues(newItems, preserveOrder?)`, `MoveItem(fromIdx, toIdx)`, `OnChanged(fn)`, `Destroy()`.

---

### Input (`AddInput`)

Recessed text box with focus ring spring (`1 → 1.6px`), optional icon, and horizontal reject shake on invalid numeric input. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Row title. |
| `Description` | `string` | `nil` | Optional description. |
| `Default` | `string` | `""` | Initial text. |
| `Placeholder` | `string` | `""` | Placeholder text. |
| `Numeric` | `boolean` | `false` | Rejects non-numeric characters (allows `-`, `.`) with a shake + red ring. |
| `Finished` | `boolean` | `false` | Fires `Callback` only when pressing `Enter` (`FocusLost(true)`). |
| `Mono` | `boolean` | `false` | Uses monospace font (`RobotoMono`) for URLs/tokens/IDs. |
| `Icon` | `string \| number` | `nil` | Leading icon inside the textbox. |
| `MaxLength` | `number` | `nil` | Truncates input beyond this length. |
| `Width` | `number` | `172` (`106` in Row) | Textbox width in pixels. |
| `Accent` / `AccentColor` | `Color` | Inherited | Focus ring tint. |
| `Callback` | `function(text: string)` | `function() end` | Value change handler. |

Methods: `SetValue(text)`, `Reject()` (triggers error shake manually), `OnChanged(fn)`, `Destroy()`.

---

### Keybind (`AddKeybind`)

Monospace 3D keycap picker supporting keyboard and mouse buttons (`MouseLeft`, `MouseRight`). Press `Escape` while listening to cancel; `F13`–`F15` are blocked. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Row title. |
| `Description` | `string` | `nil` | Optional description. |
| `Default` | `string` | **Required** | Key name (e.g. `"F"`, `"LeftControl"`, `"MouseLeft"`, `"MouseRight"`). |
| `Mode` | `"Toggle" \| "Hold" \| "Always"` | `"Toggle"` | Activation behavior for `GetState()`. |
| `Callback` | `function(toggled: boolean)` | `function() end` | Fired on `Toggle` activation. |
| `ChangedCallback` | `function(keyOrInputType)` | `function() end` | Fired when the user rebinds the key. |
| `Accent` / `AccentColor` | `Color` | Inherited | Listening highlight color. |

Methods: `GetState() -> boolean`, `SetValue(key?, mode?)`, `OnClick(fn)`, `OnChanged(fn)`, `DoClick()`, `Destroy()`.

---

### Colorpicker (`AddColorpicker`)

Swatch button opening a native-sharp modal with Sat/Vib canvas, Hue bar, optional Alpha bar, Current vs. Previous previews, and monospace Hex/R/G/B/Alpha fields. Registered in `Pluent.Options[Idx]`.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | **Required** | Row & dialog title. |
| `Description` | `string` | `nil` | Optional description. |
| `Default` | `Color3` | **Required** | Initial color. |
| `Transparency` | `number` | `nil` (`0` stored) | Pass a number (e.g. `0`) to enable the Alpha bar and Alpha input field. |
| `Accent` / `AccentColor` | `Color` | Inherited | Inherited accent. |
| `Callback` | `function(color: Color3)` | `function() end` | Fires on init and whenever `"Apply"` is clicked or value is set. |

Methods: `SetValue({ h, s, v }, transparency?)`, `SetValueRGB(color3, transparency?)`, `SetHSVFromRGB(color3)`, `Display()`, `OnChanged(fn)`, `Destroy()`.

---

### Divider (`AddDivider`)

Quiet 1px horizontal `$Line` separator inside a `9px` tall container.

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Width` | `number \| UDim2` | Full width (`1`) | Number `<= 1` = scale width; number `> 1` = pixel width; or `UDim2`. |

Methods: `Destroy()`, order methods.

---

## 10. Notifications (`Pluent:Notify`)

Pure matte toast notifications rendered on `PluentToasts` (`ZIndex = 260`), stacked bottom-right with a fixed width of `332px` and max `4` simultaneous visible toasts (oldest auto-closes when exceeded). Tapping anywhere on a toast without action buttons dismisses it immediately.

```lua
local toast = Pluent:Notify({
    Title = "Update Ready",
    Tone = "Accent",
    Icon = "rocket", -- Lucide key, pack:name, numeric ID, rbxassetid://, rbxthumb://, or getcustomasset()
    Content = "Hover this toast to pause its countdown bar.",
    SubContent = "Build v2.0",
    Duration = 5,
    TitleColor = nil,      -- Also tints the left icon and countdown fill!
    ContentColor = nil,
    SubContentColor = nil,
    Actions = {
        { Title = "Reload", Icon = "refresh-cw", Variant = "Primary", Callback = function() end },
        { Title = "Keep Open", KeepOpen = true, Color = "#22c55e", Solid = true, Callback = function() end },
        { Title = "Later" },
    },
})

-- Manual dismissal:
-- toast:Close()
```

### `Config` Options

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `"Notice"` | Heading text (`RichText = true`). |
| `Content` | `string` | `""` | Body text (`RichText = true`; hidden when empty). |
| `SubContent` | `string` | `""` | Secondary caption (`RichText = true`; hidden when empty). |
| `Duration` | `number` | `nil` | Seconds before auto-close. `> 0` renders a 4px pill-rounded countdown bar that pauses on hover. `nil` or `<= 0` stays open until closed. |
| `Tone` | `string` | `"accent"` | Case-insensitive icon & color role preset (table below). |
| `Icon` | `string \| number` | From `Tone` | Custom icon or image asset (`lucide`, remote pack, custom pack via `Icons.AddIcons`, numeric ID, `rbxassetid://`, `rbxasset://`, `rbxthumb://`). *Note:* The icon image is tinted with `TitleColor` (if set) or the `Tone` color role; raw `https://` URLs are not rendered by Roblox `ImageLabel` without `getcustomasset`. |
| `TitleColor` | `Color` | Theme `Text` | Custom title color — **also overrides the left icon color and countdown bar fill color**. |
| `ContentColor` | `Color` | Theme `SubText` | Custom content text color. |
| `SubContentColor` | `Color` | Theme `SubText` | Custom sub-content text color. |
| `Action` | `table` | `nil` | Single action button shorthand (equivalent to `Actions = { Action }`). |
| `Actions` | `table[]` | `nil` | List of matte action buttons (below). |

### `Tone` Values & Aliases

| Tone Key(s) | Default Icon | Theme Color Role |
| :--- | :--- | :--- |
| `"info"` | `"info"` | `Info` |
| `"good"`, `"success"` | `"check-circle-2"` | `Success` |
| `"warn"`, `"warning"` | `"alert-triangle"` | `Warning` |
| `"bad"`, `"danger"`, `"error"` | `"x-circle"` | `Danger` |
| `"accent"` (default / fallback) | `"sparkles"` | `AccentText` |

### Action Button Entry Fields (`Action` / `Actions[i]`)

| Field | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `[1]` / `Title` / `Label` | `string` | `"Action"` | Button text. |
| `[2]` / `Callback` | `function()` | `nil` | Runs via `Pluent:SafeCallback`. |
| `Variant` | `"Primary" \| "Accent" \| "Success" \| "Danger" \| "Warning"` | `nil` | Semantic styling (`Primary`/`Accent` renders solid by default). |
| `Color` | `Color` | `nil` | Custom button color (implies solid fill). |
| `Solid` | `boolean` | `false` (`true` for `Primary`/`Accent` or `Color`) | Forces high-emphasis solid fill. |
| `Icon` | `string \| number` | `nil` | Optional `13×13` icon inside the button. |
| `KeepOpen` | `boolean` | `false` | If `true`, clicking does **not** close the toast. |

### Returned `Toast` Object
- `Toast.Root` (`Frame`), `Toast.Title` (`TextLabel`), `Toast.ContentLabel` (`TextLabel`), `Toast.SubContentLabel` (`TextLabel`), `Toast.Closed` (`boolean`)
- `Toast:Close()` — Slides out and restacks remaining toasts.

### Currently Hardcoded Toast Behaviors
- Screen position: always bottom-right (`UDim2.new(1, -18, 1, y)`).
- Width: fixed `332px`.
- Max visible count: fixed `4` (oldest closes automatically).
- Countdown bar always shown when `Duration > 0`.
- All toast images/icons are tinted with `TitleColor` or `Tone` role (no un-tinted full-color image mode yet).

---

## 11. Modal Dialogs (`Window:Dialog`)

Two-zone matte modal dialog (`$Elevated` body, close `X`, hairline divider, `$Panel` footer tray, uniform `36px` buttons). Auto-softens `Danger` buttons when paired alongside a `Primary` CTA (unless `Solid = true`).

```lua
local dlg = Window:Dialog({
    Title = "Unsaved Changes",
    Icon = "alert-triangle",
    Tone = "warning", -- "info" | "success"/"good" | "warning"/"warn" | "danger"/"bad" | "accent"
    Content = "Choose whether to save your edits before switching workspace profiles.",
    Buttons = {
        { Title = "Save", Icon = "save", Variant = "Primary", Callback = function() end },
        { Title = "Discard", Icon = "trash-2", Variant = "Danger", Callback = function() end },
        { Title = "Cancel" },
    },
})
```

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `"Dialog"` | Header text (`RichText = true`). |
| `Content` | `string` | `nil` | Optional body text (`RichText = true`). |
| `Tone` | `string` | Auto (`"danger"` if Danger without Primary) | Sets default icon & color role. |
| `Icon` | `string \| number` | From `Tone` | Custom `18×18` header icon. |
| `Color` / `Accent` | `Color` | From `Tone` | Custom icon tint color. |
| `Buttons` | `table[]` | `{}` | Each button: `{ Title, Callback, Variant, Icon, Color, Solid, Soft }`. First button defaults to `"Primary"` if `#Buttons > 1` and `Variant` is omitted. |

Clicking any button runs its callback via `SafeCallback` and closes the dialog. Clicking outside or the `X` button or pressing `Esc` closes the dialog.

Low-level Dialog methods on returned `Dialog`: `Open()`, `Close()`, `Button(title, callback, variant?, btnOptions?)`, `Root`, `Body`, `Title`, `ContentLabel`, `ButtonHolder`, `TintFrame`.

---

## 12. TitleBar Tags (`Window:Tag`)

```lua
local tag = Window:Tag({
    Title = "v2.0",
    Icon = "sparkles",
    Color = "#22c55e", -- Color3, hex, {r,g,b}, or ColorSequence
    Radius = 7,
})
tag:SetTitle("BETA")
tag:SetColor("#f59e0b")
-- tag:Destroy()
```

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `""` | Tag text. |
| `Color` | `Color \| ColorSequence` | `nil` (theme `Raised` + 6px accent dot) | Background color or gradient. |
| `Rotation` | `number` | `0` | Gradient rotation for `ColorSequence`. |
| `TextColor` | `Color` | Auto contrast | Custom text/icon color. |
| `Transparent` | `boolean` | `false` | Renders text-only transparent chip (alias: `BackgroundTransparency = 1`). |
| `BackgroundTransparency` | `number` | `0` | Custom background transparency. |
| `Radius` | `number` | `7` | Corner radius (clamped `0–12`). |
| `Icon` | `string \| number` | `nil` | `11×11` icon replacing default status dot. |
| `ShowIconOnTransparent` | `boolean` | `false` | Keeps icon visible when `Transparent = true`. |

Methods: `SetTitle(text)`, `SetColor(colorOrTable)`, `Destroy()`, `Frame`.

---

## 13. Custom Text, Icon & Surface Colors Summary

| Component | Config Fields | Runtime Setters |
| :--- | :--- | :--- |
| `Window` | `TitleColor`, `SubTitleColor` | `SetTitleColor(c)`, `SetSubtitleColor(c)` |
| `Tab` | `TitleColor`, `IconColor`, `InactiveIconColor`, `ActiveIconColor`, `AlwaysColorIcon`, `HeaderColor` | `SetTitleColor(c)`, `SetIconColor(c)`, `SetHeaderColor(c)` |
| `SubTab` | `TitleColor`, `IconColor`, `InactiveIconColor`, `ActiveIconColor`, `AlwaysColorIcon`, `PillColor`, `Accent` | `SetTitleColor(c)`, `SetIconColor(c)`, `SetPillColor(c)` |
| `Section` | `Accent`/`AccentColor`/`ThemeColor`/`Color`, `TitleColor` | `SetAccent(c)`, `SetTitleColor(c)` |
| `Paragraph` | `TitleColor`, `ContentColor`/`DescriptionColor`, `BackgroundColor`, `BackgroundTransparency` | `SetTitleColor(c)`, `SetContentColor(c)` |
| `StatRow` | `Accent`, item `Color`, `ColorValue` | `Set(id, val, sub, color)` |
| `ProgressBar` | `Color`/`Accent`, `TitleColor`, `DescriptionColor` | `SetColor(c)` |
| `Button` | `Variant`, `Color`/`BackgroundColor`, `Solid`, `Accent`, `TitleColor`, `DescriptionColor`, `IconColor` | `SetColor(c)`, `SetTitleColor(c)`, `SetDescColor(c)`, `SetIconColor(c)` |
| `Toggle` / `Slider` / `Input` / `Dropdown` / `Segmented` / `Keybind` / `Colorpicker` | `Accent`/`AccentColor`, `TitleColor`, `DescriptionColor` | `SetTitleColor(c)`, `SetDescColor(c)` |
| `CardGrid` | `Accent`, card `Color`/`TitleColor`/`SubtitleColor`/`ImageColor`/`BadgeColor` | `card:SetColor(c)`, `card:SetBadge(b, c)`, `card:Update(...)` |
| `Notify` | `Tone`, `Icon`, `TitleColor`, `ContentColor`, `SubContentColor`, action `Variant`/`Color`/`Solid` | — |
| `Dialog` | `Tone`, `Icon`, `Color`/`Accent`, button `Variant`/`Color`/`Solid`/`Soft` | — |
| `Tag` / `Badge` | `Color` (incl. `ColorSequence`), `TextColor`, `Rotation`, `Transparent` | `SetColor(c)` |

---

## 14. Global Quick Search (`Ctrl+K` / `Window:OpenSearch`)

Available whenever `Search ~= false` (default `true`). Triggered via **`Ctrl+K`** (or Right `Ctrl+K`), clicking the sidebar search pill (Left mode), clicking the search icon (Top mode), or calling `Window:OpenSearch()`.

Features:
- Indexes all Tabs, SubTabs, and Controls (`_ElementTitle`).
- **Up / Down** arrow navigation with gliding highlight glow; **Enter** jumps straight to the tab/subtab and smoothly scrolls the control into view.
- **Pin / Favorite (`★`):** Click the star button on any entry to pin it to the top of Quick Search for the session.
- **Inline live Toggle:** Toggle elements show a live mini switch right inside the palette (clickable, or press **Tab** while focused on a Toggle row).
- Displays up to 36 matches per query.

---

## 15. Addons (`SaveManager` & `InterfaceManager`)

```lua
SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "TemporaryFlag" })

InterfaceManager:SetFolder("MyHub")
SaveManager:SetFolder("MyHub/GameName")

InterfaceManager:BuildInterfaceSection(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)

Window:SelectTab(1)
SaveManager:AutoLoad()
```

### `SaveManager`
- **Default folder:** `"FluentSettings"` (config files stored at `<Folder>/settings/<name>.json`; metadata at `<Folder>/settings/options.json`).
- **Supported option types (`SaveManager.Parser`):** `Toggle`, `Slider`, `Dropdown` (single & multi), `Colorpicker` (incl. transparency), `Keybind` (key + mode), `Input`, `Segmented`, `OrderList`.
- **Auto-Save:** Enabled by default (`SaveManager.AutoSave = true`); debounced `0.5s` to `__autosave.json`. Automatically hooks `SetValue`, `Callback`, and `Changed` on non-ignored options.
- **Auto-Load flow (`AutoLoad()` / legacy `LoadAutoloadConfig()`):** Deferred 1 tick so UI renders first. If `options.autosave == false`, starts fresh; otherwise tries `options.autoload` first and falls back to `__autosave`.
- **Ignored indexes in `IgnoreThemeSettings()`:** `"InterfaceTheme"`, `"InterfaceAccent"`, `"InterfaceScale"`, `"AcrylicToggle"`, `"TransparentToggle"`, `"ReducedMotionToggle"`, `"MenuKeybind"`.
- **Methods:** `SetLibrary(lib)`, `SetFolder(folder)`, `BuildFolderTree()`, `SetIgnoreIndexes(list)`, `IgnoreThemeSettings()`, `Save(name) -> (ok, err?)`, `Load(name) -> (ok, err?)`, `RefreshConfigList() -> string[]`, `GetOptions()`, `SetOption(key, value)`, `AutoLoad()`, `LoadAutoloadConfig()`, `DoAutoSave()`, `SetupAutoSaveHooks()`, `BuildConfigSection(tab)`.
- **Built section controls:** `SaveManager_ConfigName` input, `SaveManager_ConfigList` dropdown, `Create config`, `Load config`, `Overwrite config`, `Refresh list`, `Delete config`, `Set as autoload`, `Clear autoload`, `SaveManager_AutoSave` toggle.

### `InterfaceManager`
- **Default folder:** `"FluentSettings"` (settings stored at `<Folder>/options.json`).
- **Default settings:** `{ Theme = "Baseplate", Accent = "Theme", Scale = 100, Acrylic = false, Transparency = false, ReducedMotion = false, MenuKeybind = "LeftControl" }`.
- **Safety:** Automatically resets blocked `MenuKeybind` values (`F13`/`F14`/`F15`) back to `"LeftControl"` and gracefully falls back if a saved theme no longer exists.
- **Methods:** `SetLibrary(lib)`, `SetFolder(folder)`, `BuildFolderTree()`, `SaveSettings()`, `LoadSettings()`, `BuildInterfaceSection(tab)`.
- **Built section controls:** `InterfaceTheme`, `InterfaceAccent`, `InterfaceScale` (`75–130%`), `AcrylicToggle` (only when `UseAcrylic = true`), `TransparentToggle`, `ReducedMotionToggle`, `MenuKeybind` (also assigns `Library.MinimizeKeybind`).

---

## 16. Core Engine Modules (`Motion`, `Overlay`, `Creator`)

Exposed directly on `Pluent` for custom extensions:

### `Pluent.Motion` (`src/Motion.lua`)
Closed-form analytical harmonic oscillator spring engine — single shared `RenderStepped` loop that disconnects completely when idle.
- **Presets (`Motion.Preset`):** `Snappy` (`7.2, 0.86`), `Smooth` (`5.2, 1.0`), `Bouncy` (`5.6, 0.72`), `Window` (`4.2, 0.86`), `Theme` (`3.8, 1.0`), `Chase` (`3.2, 1.0`).
- **Shorthand aliases:** `Motion.Fast` (`8.4, 1.0`), `Motion.Smooth`, `Motion.Snappy`, `Motion.Spring`, `Motion.Entrance` (`5.0, 0.90`), `Motion.Exit` (`7.8, 1.0`).
- **Functions:** `Motion.spring(inst, goals, speedOrPreset, dampingOrDone?, done?)`, `Motion.set(inst, goals)`, `Motion.cancel(inst)`, `Motion.value(initial, presetOrCb?, cb?)` (methods: `get`, `now`, `to`, `set`, `jump`, `stop`, `onStep`, `onRest`, `tie`), `Motion.loop(inst, cb) -> stopFn`, `Motion.enter(frame, opts)`, `Motion.leave(frame, opts)`, `Motion.unwrap(frame)`, `Motion.captureFade(root)`, `Motion.isReduced()`.
- **Supported animated types:** `number`, `UDim2`, `UDim`, `Vector2`, `Color3`.

### `Pluent.Overlay` (`src/Overlay.lua`)
Single top overlay layer (`ZIndex = 200`) handling `GuiInset`, `UIScale`, viewport clamping, `Escape`/`ButtonB` dismiss, and `GuiService.MenuOpened` dismiss.
- **Functions:** `Overlay.Mount(stage)`, `Overlay.SetScale(scale)`, `Overlay.IsPress(input)`, `Overlay.CursorPosition()`, `Overlay.LocalPoint(absPt)`, `Overlay.Extent(guiObj)`, `Overlay.Area()`, `Overlay.SafeTop()`, `Overlay.Place(anchor, w, h, align, preferAbove?)`, `Overlay.Push(closeFn) -> popFn`, `Overlay.DismissTop()`, `Overlay.DismissAll()`, `Overlay.OnDismissAll(fn)`, `Overlay.Cleanup()`.

### `Pluent.Creator` (`src/Creator.lua`)
- **Color & contrast:** `ResolveColor`, `ContrastInk`, `SolidTone`, `GetLuminance`, `IsLightTheme`, `MixColor`, `BoostColor`, `GetTheme`, `GetThemeProperty`, `Hex`.
- **Theme binding:** `AddThemeObject`, `OverrideTag`, `Paint`, `Watch`, `Watching`, `ApplyCustomColor`, `UpdateTheme`.
- **Layout & ordering:** `ApplyOrder`, `AttachOrderMethods`, `ResolveOrderTarget`, `GetOrderedChildren`, `ReindexContainer`, `Corner`, `Round`, `Pad`, `List`, `Stroke`.
- **UI primitives:** `New`, `Depth`, `Sheen`, `TactilePill`, `Roller`, `NumberRoller`, `Studs`, `GameMark`, `Expander`, `Hint`, `OverflowHint`, `HideHint`, `Drag`, `ConsumeLongPress`.
- **Utilities:** `Maid`, `TryCopy`, `Font`, `Mono`, `MonoFont`, `CanHover`, `Touch`, `Radius`, `AddSignal`, `Disconnect`, `Tween` (bridged to `Motion.spring`).
