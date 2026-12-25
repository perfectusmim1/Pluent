--[[
    Pluent v1.0.0 — Full Interactive UI Craft Showcase
    Covers every component, layout, animation, modal, notification, dynamic API, and theme feature:
      - Sheet-on-Tray shell, Collapsible Sidebar (wide <-> 58px icon dock), Top-Tab layout option
      - Window <-> Draggable Floating Pill morph, 45-degree corner resize grip, Ctrl+K Command Palette
      - 20 WCAG-audited opaque tonal themes + 10 live Accent presets + UI Scale (75-130%) + Reduced Motion
      - Tactile 3D gliding keycap pills on SubTabs, Segmented Controls, and CardGrid Filters
      - Tactile 3px physical brick depth + cursor-reactive Sheen + jewel-tone white-ink solid buttons
      - Squash-and-stretch spring Toggles, Ghost-Hover + Grab-Bubble Sliders, Mechanical Keycap Keybinds
      - Unfolding Overlay Dropdowns (Single, Multi, Search, Icons/Colors, Select All / Clear, Up/Down/Enter/Esc)
      - Responsive CardGrid + Tactile 3D Cards + Sliding Filter Pills + Full Action Sheet (Stats, Toggles, CTAs)
      - Syntax-Highlighted Luau Code Blocks with spin-swap Copy button, Collapsible Sections, Weighted Rows
      - RichText Paragraphs, Dividers, Colorpickers (RGB & Alpha), Dialogs, Action Toasts, Dynamic Positioning
      - SaveManager & InterfaceManager full persistence integration
]]

local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/Addons/InterfaceManager.lua"))()

local Window = Pluent:CreateWindow({
	Title = "Pluent",
	SubTitle = "v2.0",
	TabPosition = "Left", -- Switch to "Top" for horizontal top tab bar
	SidebarCollapsible = true,
	SidebarCollapsed = false,
	TabWidth = 172,
	Size = UDim2.fromOffset(740, 540),
	Acrylic = false,
	Transparency = false,
	Theme = "Baseplate", -- Baseplate, Midnight, Forest, Daylight, Dark, Dracula, Nord, Synthwave, etc.
	Accent = "Theme",    -- Theme, Azure, Amber, Iris, Glacier, Emerald, Orange, Coral, Rose, Mono
	MinimizeKey = Enum.KeyCode.RightShift,
	MinimizeButton = true,
})

local VersionTag = Window:Tag({
	Title = "v2.0",
	Icon = "sparkles",
})

local Tabs = {
	Overview = Window:AddTab({ Title = "Overview", Icon = "crosshair" }),
	Inventory = Window:AddTab({ Title = "Inventory", Icon = "backpack" }),
	Components = Window:AddTab({ Title = "Components", Icon = "layers" }),
	Dungeons = Window:AddTab({ Title = "Dungeons", Icon = "swords", Badge = { Title = "4", Color = Color3.fromHex("#22c55e") } }),
	Dynamic = Window:AddTab({ Title = "Dynamic", Icon = "zap" }),
	Settings = Window:AddTab({ Title = "Settings", Icon = "settings" }),
}

----------------------------------------------------------------
-- TAB 1: Overview (Hero Showcase — Controls, Sliders, Buttons, Code, Expanders)
----------------------------------------------------------------
local StatusSec = Tabs.Overview:AddSection("Workspace Overview")

local LiveStatusPara = StatusSec:AddParagraph({
	Title = "Pluent v2.0 Engine",
	Content = 'Status: <font color="#5CCB8F"><b>Ready</b></font>  •  Motion: <font color="#74B4F0"><b>Analytical Springs</b></font>  •  Press <b>Ctrl+K</b> to jump anywhere.',
})

local currentStage = 1307
local currentShards = 4200
local LiveStats = StatusSec:AddStatRow("LiveStats", {
	Items = {
		{ Id = "stage", Label = "Stage", Value = "1,307", Sub = "Normal", Icon = "flag", Color = "#38bdf8" },
		{ Id = "dps", Label = "Team DPS", Value = "2.3k", Sub = "+12% buff", Icon = "swords", Color = "#ef4444" },
		{ Id = "shards", Label = "Shards", Value = "4.2k", Sub = "Session", Icon = "sparkles", Color = "#c084fc" },
	},
})

local function formatComma(n)
	local s = tostring(math.floor(n))
	while true do
		local nextS, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = nextS
		if k == 0 then
			break
		end
	end
	return s
end

local GoalBar = StatusSec:AddProgressBar("SoulGoal", {
	Title = "Soul Goal Progress",
	Description = "765m / 1b collected — springs smoothly on live updates.",
	Value = 765,
	Max = 1000,
	Color = "#38bdf8",
})

local HeroRow = StatusSec:AddRow({ Gap = 8 })
HeroRow:AddButton({
	Title = "Next Wave",
	Variant = "Primary",
	Solid = true,
	Icon = "arrow-up",
	Callback = function()
		currentStage += 1
		currentShards += 300
		LiveStats:Set("stage", formatComma(currentStage), "+1 cleared")
		LiveStats:Set("shards", string.format("%.1fk", currentShards / 1000), "+300 gained")
		local nextGoal = math.min(1000, GoalBar.Value + 45)
		GoalBar:SetValue(nextGoal, 1000)
	end,
})
HeroRow:AddButton({
	Title = "Quick Search",
	Icon = "search",
	Callback = function()
		Window:OpenSearch()
	end,
})
HeroRow:AddButton({
	Title = "Reset Session",
	Variant = "Danger",
	Solid = true,
	Icon = "trash-2",
	Confirm = { Text = "Click to confirm", Duration = 3 },
	Callback = function()
		local prevStage, prevShards = currentStage, currentShards
		currentStage = 1300
		currentShards = 0
		GoalBar:SetValue(0, 1000)
		LiveStats:Set("stage", "1,300", "Reset")
		LiveStats:Set("shards", "0", "Reset")
		Pluent:Notify({
			Title = "Session Reset",
			Tone = "Danger",
			Content = "Temporary counters cleared.",
			Duration = 5,
			Actions = {
				{
					Title = "Undo",
					Icon = "undo-2",
					Variant = "Primary",
					Callback = function()
						currentStage = prevStage
						currentShards = prevShards
						GoalBar:SetValue(765, 1000)
						LiveStats:Set("stage", formatComma(currentStage), "Restored")
						LiveStats:Set("shards", string.format("%.1fk", currentShards / 1000), "Restored")
					end,
				},
				{ Title = "Dismiss" },
			},
		})
	end,
})

local MainSec = Tabs.Overview:AddSection("Automation Controls")

MainSec:AddSegmented("CombatProfile", {
	Title = "Combat Profile",
	Description = "Soft tonal colored pill gliding across modes.",
	Values = {
		{ Value = "Legit", Label = "Legit", Icon = "shield", Color = "#5CCB8F" },
		{ Value = "Balanced", Label = "Balanced", Icon = "sliders", Color = "#74B4F0" },
		{ Value = "Rage", Label = "Rage", Icon = "flame", Color = "#F68D81" },
	},
	Default = "Balanced",
	Callback = function(mode)
		LiveStatusPara:SetDesc(string.format(
			'Profile: <font color="#5CCB8F"><b>%s</b></font>  •  Motion: <font color="#74B4F0"><b>Analytical Springs</b></font>  •  Press <b>Ctrl+K</b> to search.',
			tostring(mode)
		))
		local dpsMap = { Legit = "1.4k", Balanced = "2.3k", Rage = "4.8k" }
		local goalMap = { Legit = 520, Balanced = 765, Rage = 940 }
		LiveStats:Set("dps", dpsMap[mode] or "2.3k", tostring(mode) .. " mode")
		GoalBar:SetValue(goalMap[mode] or 765, 1000)
	end,
})

local QuickRow = MainSec:AddRow({ Gap = 8 })
QuickRow:AddToggle("AutoFarm", {
	Title = "Auto Farm",
	Description = "Squash-and-stretch spring switch",
	Default = true,
})
QuickRow:AddToggle("AutoCollect", {
	Title = "Auto Collect",
	Description = "Instant orb & drop collector",
	Default = false,
})

MainSec:AddSlider("FarmRange", {
	Title = "Farm Range",
	Description = "Hover track for ghost preview; drag for floating readout bubble.",
	Default = 24,
	Min = 0,
	Max = 80,
	Rounding = 0,
	Suffix = "m",
})

MainSec:AddSlider("AttackSpeed", {
	Title = "Attack Multiplier",
	Description = "Precision float slider with 2-decimal rounding.",
	Default = 1.25,
	Min = 0.5,
	Max = 3.0,
	Rounding = 2,
	Suffix = "x",
})

MainSec:AddDropdown("TargetMode", {
	Title = "Target Mode",
	Description = "Unfolding overlay popover with Up/Down/Enter/Esc keyboard support.",
	Values = {
		{ Value = "Manual", Label = "Manual Input", Icon = "mouse-pointer" },
		{ Value = "Strongest", Label = "Auto: Strongest Boss", Icon = "crown", Color = "#ffc48f" },
		{ Value = "Weakest", Label = "Auto: Weakest Target", Icon = "crosshair", Color = "#8ccfff" },
		{ Value = "Nearest", Label = "Auto: Nearest Mob", Icon = "locate", Color = "#5CCB8F" },
	},
	Default = "Manual",
})

local CodeSec = Tabs.Overview:AddSection({
	Title = "Quick Start Code",
	Icon = "code-2",
	Collapsible = true,
	DefaultOpen = true,
})

CodeSec:AddCode({
	Title = "bootstrap.luau",
	Language = "luau",
	Code = [[local Pluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/perfectusmim1/Pluent/main/dist/main.lua"))()
local Window = Pluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v1.0",
    Theme = "Baseplate",
    SidebarCollapsible = true,
})
-- Press Ctrl+K anytime to jump directly to any tab or control!]],
})

local AdvCollapsible = Tabs.Overview:AddSection({
	Title = "Advanced Safety Tuning",
	Icon = "shield-check",
	Collapsible = true,
	DefaultOpen = false,
})

AdvCollapsible:AddToggle("AntiAFK", {
	Title = "Anti-AFK Guard",
	Description = "Prevents idle disconnect during overnight runs.",
	Default = true,
})
AdvCollapsible:AddSlider("ActionDelay", {
	Title = "Packet Cadence",
	Description = "Minimum delay between remote calls.",
	Default = 120,
	Min = 20,
	Max = 500,
	Rounding = 0,
	Suffix = "ms",
})
AdvCollapsible:AddToggle("AutoHopEmpty", {
	Title = "Server Hop on Low Players",
	Description = "Automatically switches servers when player count drops.",
	Default = false,
})

----------------------------------------------------------------
-- TAB 2: Responsive CardGrid Inventory + Sliding 3D Filters + Action Sheet
----------------------------------------------------------------
local InvSec = Tabs.Inventory:AddSection("Pets & Companions")
local AutoEquipSet = { pet_1 = true, pet_3 = true }
local ExtraPetCount = 0

local function BuildPetActions(card)
	return {
		{
			Title = card.Selected and "Unequip Pet" or "Equip Pet",
			Description = card.Selected and "Remove from active companion slot" or "Equip into active squad slot now",
			Icon = card.Selected and "x" or "check",
			Variant = card.Selected and "Warning" or "Success",
			Callback = function(c)
				c:SetSelected(not c.Selected)
				Pluent:Notify({
					Title = c.Selected and "Pet Equipped" or "Pet Unequipped",
					Tone = c.Selected and "Success" or "Warning",
					Content = c.Title,
					Duration = 2.5,
				})
			end,
		},
		{
			Title = "Auto-Equip Rotation",
			Description = "Include this pet in smart power rotation",
			Type = "Toggle",
			Value = AutoEquipSet[card.Id] == true,
			Icon = "zap",
			Variant = "Primary",
			Callback = function(state, c)
				AutoEquipSet[c.Id] = state or nil
			end,
		},
		{
			Title = "Lock Protection",
			Description = "Block accidental fusion, trade, or deletion",
			Type = "Toggle",
			Value = card.Locked,
			Icon = "lock",
			Color = "#f5b83d",
			Callback = function(state, c)
				c:SetLocked(state)
			end,
		},
		{
			Title = "Boost Pet",
			Description = "Apply 2x temporary damage buff (keeps sheet open)",
			Icon = "sparkles",
			Color = "#22c55e",
			Solid = true,
			CloseOnClick = false,
			Callback = function(c)
				Pluent:Notify({
					Title = "Boost Applied",
					Tone = "Success",
					Content = c.Title .. " power boosted by +25%!",
					Duration = 2.5,
				})
			end,
		},
		{
			Title = "Remove Pet",
			Description = "Permanently release from inventory",
			Icon = "trash-2",
			Variant = "Danger",
			Callback = function(c)
				if c.Locked then
					Pluent:Notify({
						Title = "Pet is Locked",
						Tone = "Warning",
						Content = "Unlock " .. c.Title .. " before removing.",
						Duration = 3,
					})
					return
				end
				c:Destroy()
				Pluent:Notify({
					Title = "Removed",
					Tone = "Danger",
					Content = c.Title .. " removed from grid.",
					Duration = 2.5,
				})
			end,
		},
	}
end

local PetGrid = InvSec:AddCardGrid("PetInventory", {
	MinCardWidth = 136,
	Gap = 8,
	Search = true,
	SearchPlaceholder = "Search pets by name, rarity, or power...",
	Filters = {
		{ Value = "All", Label = "All" },
		{ Value = "Mythic", Label = "Mythic", Color = "#ff7eb6" },
		{ Value = "Legendary", Label = "Legendary", Color = "#ffc48f" },
		{ Value = "Epic", Label = "Epic", Color = "#b69cff" },
		{ Value = "Rare", Label = "Rare", Color = "#8ccfff" },
	},
	EmptyText = "No matching pets found",
	Actions = BuildPetActions,
	Cards = {
		{
			Id = "pet_1",
			Title = "Celestial Dragon",
			Subtitle = "Mythic • 4.25M",
			Description = "Top DPS boss companion with bonus raid luck and molten aura.",
			Icon = "flame",
			Color = "#ff7eb6",
			Badge = "x2",
			Selected = true,
			Rarity = "Mythic",
			Meta = {
				{ Label = "Power", Value = "4.25M", Color = "#ffc48f" },
				{ Label = "Rarity", Value = "Mythic", Color = "#ff7eb6" },
				{ Label = "Owned", Value = "x2" },
			},
			Data = { Qty = "x2", Power = 4250000 },
		},
		{
			Id = "pet_2",
			Title = "Sunburst Phoenix",
			Subtitle = "Mythic • 3.80M",
			Description = "Revives your squad and increases team crit rate by 18%.",
			Icon = "sparkles",
			Color = "#f472b6",
			Badge = "x1",
			Locked = true,
			Rarity = "Mythic",
			Meta = {
				{ Label = "Power", Value = "3.80M", Color = "#ffc48f" },
				{ Label = "Rarity", Value = "Mythic", Color = "#f472b6" },
				{ Label = "Owned", Value = "x1" },
			},
			Data = { Qty = "x1", Power = 3800000 },
		},
		{
			Id = "pet_3",
			Title = "Solar Gryphon",
			Subtitle = "Legendary • 1.92M",
			Description = "High-speed coin & gem farmer for mid-tier worlds.",
			Icon = "crown",
			Color = "#ffc48f",
			Badge = "x4",
			Rarity = "Legendary",
			Meta = {
				{ Label = "Power", Value = "1.92M", Color = "#ffc48f" },
				{ Label = "Rarity", Value = "Legendary", Color = "#ffc48f" },
				{ Label = "Owned", Value = "x4" },
			},
			Data = { Qty = "x4", Power = 1920000 },
		},
		{
			Id = "pet_4",
			Title = "Radiant Lion",
			Subtitle = "Legendary • 1.65M",
			Description = "Grants +15% drop multiplier in dungeon boss rooms.",
			Icon = "sun",
			Color = "#f5b83d",
			Badge = "x2",
			Rarity = "Legendary",
			Meta = {
				{ Label = "Power", Value = "1.65M", Color = "#ffc48f" },
				{ Label = "Rarity", Value = "Legendary", Color = "#f5b83d" },
				{ Label = "Owned", Value = "x2" },
			},
			Data = { Qty = "x2", Power = 1650000 },
		},
		{
			Id = "pet_5",
			Title = "Void Kitsune",
			Subtitle = "Epic • 780K",
			Description = "Shadow multiplier passive with stealth dash bonus.",
			Icon = "moon",
			Color = "#b69cff",
			Badge = "x7",
			Rarity = "Epic",
			Meta = {
				{ Label = "Power", Value = "780K", Color = "#b69cff" },
				{ Label = "Rarity", Value = "Epic", Color = "#b69cff" },
				{ Label = "Owned", Value = "x7" },
			},
			Data = { Qty = "x7", Power = 780000 },
		},
		{
			Id = "pet_6",
			Title = "Arcane Golem",
			Subtitle = "Epic • 640K",
			Description = "Boosts defense and chest break damage across raids.",
			Icon = "gem",
			Color = "#a855f7",
			Badge = "x5",
			Rarity = "Epic",
			Meta = {
				{ Label = "Power", Value = "640K", Color = "#b69cff" },
				{ Label = "Rarity", Value = "Epic", Color = "#a855f7" },
				{ Label = "Owned", Value = "x5" },
			},
			Data = { Qty = "x5", Power = 640000 },
		},
		{
			Id = "pet_7",
			Title = "Frost Wolf",
			Subtitle = "Rare • 240K",
			Description = "Applies chill slow to nearby dungeon waves.",
			Icon = "snowflake",
			Color = "#8ccfff",
			Locked = true,
			Rarity = "Rare",
			Meta = {
				{ Label = "Power", Value = "240K", Color = "#8ccfff" },
				{ Label = "Rarity", Value = "Rare", Color = "#8ccfff" },
				{ Label = "Owned", Value = "x3" },
			},
			Data = { Qty = "x3", Power = 240000 },
		},
		{
			Id = "pet_8",
			Title = "Emerald Slime",
			Subtitle = "Rare • 110K",
			Description = "Starter healing slime with fast pickup radius.",
			Icon = "shield",
			Color = "#34d399",
			Rarity = "Rare",
			Meta = {
				{ Label = "Power", Value = "110K", Color = "#34d399" },
				{ Label = "Rarity", Value = "Rare", Color = "#34d399" },
				{ Label = "Owned", Value = "x12" },
			},
			Data = { Qty = "x12", Power = 110000 },
		},
		{
			Id = "pet_9",
			Title = "Tempest Owl",
			Subtitle = "Rare • 185K",
			Description = "Scouts hidden chests and boosts walk speed.",
			Icon = "compass",
			Color = "#5ecadf",
			Badge = "x6",
			Rarity = "Rare",
			Meta = {
				{ Label = "Power", Value = "185K", Color = "#5ecadf" },
				{ Label = "Rarity", Value = "Rare", Color = "#5ecadf" },
				{ Label = "Owned", Value = "x6" },
			},
			Data = { Qty = "x6", Power = 185000 },
		},
	},
})

local InvControlRow = InvSec:AddRow({ Gap = 8 })
InvControlRow:AddButton({
	Title = "Hatch Random Pet",
	Variant = "Primary",
	Solid = true,
	Icon = "plus",
	Callback = function()
		ExtraPetCount += 1
		local pool = {
			{ Name = "Mythic", Color = "#ff7eb6", Icon = "flame", Power = 4800000 + ExtraPetCount * 120000 },
			{ Name = "Legendary", Color = "#ffc48f", Icon = "crown", Power = 2150000 + ExtraPetCount * 65000 },
			{ Name = "Epic", Color = "#b69cff", Icon = "sparkles", Power = 880000 + ExtraPetCount * 25000 },
			{ Name = "Rare", Color = "#8ccfff", Icon = "snowflake", Power = 290000 + ExtraPetCount * 15000 },
		}
		local r = pool[((ExtraPetCount - 1) % #pool) + 1]
		local powerStr = r.Power >= 1000000 and string.format("%.2fM", r.Power / 1000000) or string.format("%dK", math.floor(r.Power / 1000))
		PetGrid:AddCard({
			Id = "pet_extra_" .. ExtraPetCount,
			Title = r.Name .. " Hatch #" .. ExtraPetCount,
			Subtitle = r.Name .. " • " .. powerStr,
			Description = "Freshly hatched companion added live to the grid.",
			Icon = r.Icon,
			Color = r.Color,
			Badge = "NEW",
			BadgeColor = r.Color,
			Rarity = r.Name,
			Meta = {
				{ Label = "Power", Value = powerStr, Color = r.Color },
				{ Label = "Rarity", Value = r.Name, Color = r.Color },
				{ Label = "Owned", Value = "x1" },
			},
			Data = { Qty = "x1", Power = r.Power },
		})
	end,
})
InvControlRow:AddButton({
	Title = "Sort by Power",
	Icon = "arrow-down-wide-narrow",
	Callback = function()
		PetGrid:SetSort(function(a, b)
			return (a.Data and a.Data.Power or 0) > (b.Data and b.Data.Power or 0)
		end)
		Pluent:Notify({ Title = "Sorted by Power", Tone = "Info", Content = "Highest power companions shown first.", Duration = 2.2 })
	end,
})
InvControlRow:AddButton({
	Title = "Sort A–Z",
	Icon = "list",
	Callback = function()
		PetGrid:SetSort(function(a, b)
			return tostring(a.Title) < tostring(b.Title)
		end)
		Pluent:Notify({ Title = "Sorted A–Z", Tone = "Info", Content = "Alphabetical order applied.", Duration = 2.2 })
	end,
})

-- Second compact text-only CardGrid demonstrating ShowMediaWell = false & toggle-on-click cards
local RelicSec = Tabs.Inventory:AddSection({
	Title = "Active Relics (Compact Click-Toggle Grid)",
	Collapsible = true,
	DefaultOpen = true,
})

RelicSec:AddCardGrid("RelicSlots", {
	ShowMediaWell = false,
	Columns = 3,
	Gap = 8,
	OnCardClick = function(card)
		card:SetSelected(not card.Selected)
		card:SetBadge(card.Selected and "ON" or "OFF", card.Selected and "#34d399" or "#8a909b")
	end,
	Cards = {
		{ Id = "rel_1", Title = "Coin Magnet", Subtitle = "+35% Range", Color = "#ffc48f", Badge = "ON", BadgeColor = "#34d399", Selected = true, OpenActionsOnClick = false },
		{ Id = "rel_2", Title = "Lucky Charm", Subtitle = "+2x Mythic", Color = "#ff7eb6", Badge = "ON", BadgeColor = "#34d399", Selected = true, OpenActionsOnClick = false },
		{ Id = "rel_3", Title = "Swift Boots", Subtitle = "+24% Speed", Color = "#8ccfff", Badge = "OFF", BadgeColor = "#8a909b", Selected = false, OpenActionsOnClick = false },
	},
})

----------------------------------------------------------------
-- TAB 3: Components Showcase (4 SubTabs covering EVERY element & variant!)
----------------------------------------------------------------
local Sub = Tabs.Components:AddSubTabBar({
	SubTabs = {
		{ Title = "Selectors", Icon = "list-checks" },
		{ Title = "Buttons & Modals", Icon = "mouse-pointer-click" },
		{ Title = "Inputs & Colors", Icon = "palette" },
		{ Title = "Layouts & Code", Icon = "layout-grid" },
	},
	Default = "Selectors",
})

-- SubTab 1: Selectors (Multi/Single/Searchable/Nullable Dropdowns + Segmented variants)
local DropSec = Sub.Selectors:AddSection("Overlay Dropdowns")

DropSec:AddDropdown("KeepRarities", {
	Title = "Auto Keep Rarities (Multi + Search)",
	Description = "Pinned Select All / Clear buttons, live search, icons, and custom tints.",
	Multi = true,
	Search = true,
	MaxHeight = 240,
	Values = {
		{ Value = "Common", Label = "Common", Icon = "circle", Color = "#a7a7a7" },
		{ Value = "Uncommon", Label = "Uncommon", Icon = "leaf", Color = "#34d399" },
		{ Value = "Rare", Label = "Rare", Icon = "shield", Color = "#8ccfff" },
		{ Value = "Epic", Label = "Epic", Icon = "sparkles", Color = "#b69cff" },
		{ Value = "Legendary", Label = "Legendary", Icon = "crown", Color = "#ffc48f" },
		{ Value = "Mythic", Label = "Mythic", Icon = "flame", Color = "#ff7eb6" },
		{ Value = "Secret", Label = "Secret Celestial Tier", Icon = "star", Color = "#f87171" },
	},
	Default = { "Legendary", "Mythic" },
})

DropSec:AddDropdown("TargetWorld", {
	Title = "Target World (Searchable Single)",
	Description = "Search across worlds or use arrow keys + Enter.",
	Values = {
		"1. Emerald Forest",
		"2. Frozen Glacier",
		"3. Obsidian Inferno",
		"4. Shadow Citadel",
		"5. Celestial Spire",
		"6. Astral Void",
	},
	ValueIcons = {
		["1. Emerald Forest"] = "trees",
		["2. Frozen Glacier"] = "snowflake",
		["3. Obsidian Inferno"] = "flame",
		["4. Shadow Citadel"] = "moon",
		["5. Celestial Spire"] = "sparkles",
		["6. Astral Void"] = "compass",
	},
	ValueColors = {
		["1. Emerald Forest"] = "#34d399",
		["2. Frozen Glacier"] = "#8ccfff",
		["3. Obsidian Inferno"] = "#f87171",
		["4. Shadow Citadel"] = "#b69cff",
		["5. Celestial Spire"] = "#ffc48f",
		["6. Astral Void"] = "#ff7eb6",
	},
	Multi = false,
	Search = true,
	Default = "2. Frozen Glacier",
})

DropSec:AddDropdown("NullableSort", {
	Title = "Optional Filter (AllowNull)",
	Description = "Click the selected option again to deselect back to '--'.",
	Values = { "Highest DPS", "Fastest Clear", "Lowest HP", "Boss Priority" },
	Default = "Boss Priority",
	AllowNull = true,
})

local SegSec = Sub.Selectors:AddSection("Sliding Tactile Segmented Controls")

SegSec:AddSegmented("PathMode", {
	Title = "Movement Engine",
	Description = "2-option switcher",
	Values = { "Tween", "Teleport" },
	Default = "Tween",
})

SegSec:AddSegmented("RenderQuality", {
	Title = "ESP Density",
	Description = "4-option color-coded tactile switcher",
	Values = { "Off", "Low", "High", "Ultra" },
	ValueColors = {
		Low = "#5CCB8F",
		High = "#E6B655",
		Ultra = "#F68D81",
	},
	Default = "Low",
})

-- SubTab 2: Buttons, Toasts, & Dialogs
local SolidBtnSec = Sub["Buttons & Modals"]:AddSection("3D Tactile Solid Buttons (White Ink on Jewel Tones)")

local SolidRow = SolidBtnSec:AddRow({ Gap = 8 })
SolidRow:AddButton({
	Title = "Primary",
	Variant = "Primary",
	Solid = true,
	Icon = "sparkles",
	Callback = function()
		Pluent:Notify({ Title = "Primary", Tone = "Accent", Content = "Primary solid CTA pressed.", Duration = 2 })
	end,
})
SolidRow:AddButton({
	Title = "Success",
	Variant = "Success",
	Solid = true,
	Icon = "check",
	Callback = function()
		Pluent:Notify({ Title = "Success", Tone = "Success", Content = "Deep emerald jewel fill with pure white ink!", Duration = 2 })
	end,
})
SolidRow:AddButton({
	Title = "Danger",
	Variant = "Danger",
	Solid = true,
	Icon = "trash-2",
	Callback = function()
		Pluent:Notify({ Title = "Danger", Tone = "Danger", Content = "Deep crimson fill with pure white ink!", Duration = 2 })
	end,
})
SolidRow:AddButton({
	Title = "Warning",
	Variant = "Warning",
	Solid = true,
	Icon = "alert-triangle",
	Callback = function()
		Pluent:Notify({ Title = "Warning", Tone = "Warning", Content = "Deep amber fill with pure white ink!", Duration = 2 })
	end,
})

local SoftBtnSec = Sub["Buttons & Modals"]:AddSection("Soft Tinted, Descriptive & Flash Buttons")

local SoftRow = SoftBtnSec:AddRow({ Gap = 8 })
SoftRow:AddButton({ Title = "Default", Icon = "play", Callback = function() end })
SoftRow:AddButton({ Title = "Soft Accent", Variant = "Primary", Icon = "zap", Callback = function() end })
SoftRow:AddButton({ Title = "Soft Danger", Variant = "Danger", Icon = "x-circle", Callback = function() end })
SoftRow:AddButton({ Title = "Custom Violet", Color = "#8b5cf6", Solid = true, Icon = "gem", Callback = function() end })

local FlashBtn
FlashBtn = SoftBtnSec:AddButton({
	Title = "Copy Diagnostics Token",
	Description = "Demonstrates Script Creator icon spin-swap + label flash confirmation.",
	Icon = "copy",
	IconPosition = "start",
	Callback = function()
		FlashBtn:Flash("Copied!", "check", 1.5)
	end,
})

local ModalSec = Sub["Buttons & Modals"]:AddSection("Notifications & Modal Dialogs")

local ToastRow = ModalSec:AddRow({ Gap = 8 })
ToastRow:AddButton({
	Title = "Info",
	Icon = "info",
	Callback = function()
		Pluent:Notify({ Title = "Server Synced", Tone = "Info", Content = "Connected to JobId #92A4F.", SubContent = "Ping: 42ms", Duration = 4 })
	end,
})
ToastRow:AddButton({
	Title = "Success",
	Variant = "Success",
	Icon = "check-circle-2",
	Callback = function()
		Pluent:Notify({ Title = "Config Saved", Tone = "Success", Content = "All 28 options written to disk.", Duration = 4 })
	end,
})
ToastRow:AddButton({
	Title = "Warning",
	Variant = "Warning",
	Icon = "alert-triangle",
	Callback = function()
		Pluent:Notify({ Title = "Rate Limit", Tone = "Warning", Content = "Slowing down requests automatically.", Duration = 4 })
	end,
})
ToastRow:AddButton({
	Title = "Action Toast",
	Variant = "Primary",
	Icon = "bell",
	Callback = function()
		Pluent:Notify({
			Title = "Update Ready",
			Tone = "Accent",
			Content = "Hover this toast to pause its countdown bar.",
			Duration = 6,
			Actions = {
				{
					Title = "Reload",
					Icon = "refresh-cw",
					Variant = "Primary",
					Callback = function()
						Pluent:Notify({ Title = "Reloaded", Tone = "Success", Content = "Action button triggered cleanly!", Duration = 2.5 })
					end,
				},
				{ Title = "Later" },
			},
		})
	end,
})

local DialogRow = ModalSec:AddRow({ Gap = 8 })
DialogRow:AddButton({
	Title = "Confirm Dialog",
	Icon = "message-square",
	Callback = function()
		Window:Dialog({
			Title = "Apply Recommended Preset?",
			Icon = "sliders",
			Tone = "accent",
			Content = "This tunes Farm Range to 32m, Attack Multiplier to 1.5x, and enables Anti-AFK.",
			Buttons = {
				{
					Title = "Apply Preset",
					Icon = "check",
					Variant = "Primary",
					Callback = function()
						if Pluent.Options.FarmRange then Pluent.Options.FarmRange:SetValue(32) end
						if Pluent.Options.AttackSpeed then Pluent.Options.AttackSpeed:SetValue(1.5) end
						Pluent:Notify({ Title = "Preset Applied", Tone = "Success", Content = "Optimal defaults loaded.", Duration = 3 })
					end,
				},
				{ Title = "Cancel" },
			},
		})
	end,
})
DialogRow:AddButton({
	Title = "3-Button Dialog",
	Icon = "layers",
	Callback = function()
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
	end,
})

-- SubTab 3: Inputs, Keybinds, Colorpickers, Paragraphs & Dividers
local InputSec = Sub["Inputs & Colors"]:AddSection("Text, Numeric & Monospace Inputs")

InputSec:AddInput("PlayerFilter", {
	Title = "Target Username",
	Description = "Live callback on every keystroke.",
	Default = "",
	Placeholder = "Search player...",
	Icon = "user",
})

InputSec:AddInput("NumericCap", {
	Title = "Max Coin Cap (Numeric Only)",
	Description = "Type a letter to trigger the horizontal reject shake + red ring!",
	Default = "250000",
	Placeholder = "Numbers only",
	Numeric = true,
	Icon = "hash",
})

InputSec:AddInput("WebhookInput", {
	Title = "Webhook Endpoint (Commit on Enter)",
	Description = "Monospace font; fires callback only when Enter is pressed.",
	Default = "https://discord.com/api/webhooks/...",
	Placeholder = "https://...",
	Finished = true,
	Mono = true,
	Icon = "link",
	Callback = function(val)
		Pluent:Notify({ Title = "Endpoint Updated", Tone = "Info", Content = val, Duration = 2.5 })
	end,
})

local BindSec = Sub["Inputs & Colors"]:AddSection("Mechanical 3D Keybinds & Colorpickers")

BindSec:AddKeybind("QuickToggleKey", {
	Title = "Quick Farm Toggle",
	Description = "Toggle mode — click keycap to rebind, Esc to cancel.",
	Mode = "Toggle",
	Default = "F",
	Callback = function(active)
		Pluent:Notify({ Title = "Keybind Triggered", Tone = "Accent", Content = "Quick Farm: " .. (active and "ON" or "OFF"), Duration = 2 })
	end,
})

BindSec:AddKeybind("SprintHoldKey", {
	Title = "Boost Hold Key",
	Description = "Hold mode — active while held down.",
	Mode = "Hold",
	Default = "LeftAlt",
})

BindSec:AddColorpicker("ESPBoxColor", {
	Title = "ESP Box Color",
	Description = "Full HSV map, hue bar, and Hex/RGB inputs.",
	Default = Color3.fromRGB(91, 156, 245),
})

BindSec:AddColorpicker("ChamsFillColor", {
	Title = "Chams Highlight (With Transparency)",
	Description = "Includes alpha channel slider & % readout.",
	Default = Color3.fromRGB(255, 117, 151),
	Transparency = 0.35,
})

local ParaSec = Sub["Inputs & Colors"]:AddSection("Typography & Dividers")

ParaSec:AddParagraph({
	Title = "Left-Aligned RichText",
	Content = 'Supports <b>bold</b>, <i>italic</i>, <font color="#F5CD30">inline colors</font>, and multi-line automatic height wrapping.',
	Justify = "Left",
})
ParaSec:AddDivider({ Width = 0.92 })
ParaSec:AddParagraph({
	Title = "Centered Announcement",
	Content = "Clean horizontal hierarchy with zero clutter or blurry CanvasGroup artifacts.",
	Justify = "Center",
})

-- SubTab 4: Weighted Rows, Collapsible Groups & Code
local LayoutSec = Sub["Layouts & Code"]:AddSection("Weighted & Multi-Column Rows")

local WeightedRow = LayoutSec:AddRow({ Gap = 8, Weights = { 2, 1 } })
WeightedRow:AddToggle("WideToggle", {
	Title = "Primary Stream (2x Width)",
	Description = "Weighted 2:1 row ratio keeps controls balanced.",
	Default = true,
})
WeightedRow:AddButton({
	Title = "Sync (1x)",
	Variant = "Primary",
	Solid = true,
	Icon = "refresh-cw",
	Callback = function() end,
})

local ThreeColRow = LayoutSec:AddRow({ Gap = 8 })
ThreeColRow:AddToggle("Col1", { Title = "ESP Box", Default = true })
ThreeColRow:AddToggle("Col2", { Title = "Tracers", Default = false })
ThreeColRow:AddToggle("Col3", { Title = "Health", Default = true })

local CodeShowcase = Sub["Layouts & Code"]:AddSection("Luau Syntax Highlighting")
CodeShowcase:AddCode({
	Title = "cardgrid_example.luau",
	Language = "luau",
	Code = [[local grid = Tab:AddCardGrid("Pets", {
    Search = true,
    Filters = {
        { Value = "All", Label = "All" },
        { Value = "Mythic", Label = "Mythic", Color = "#ff7eb6" },
    },
    Cards = {
        { Id = "dragon", Title = "Celestial Dragon", Icon = "flame", Color = "#ff7eb6" },
    },
})]],
})

----------------------------------------------------------------
-- TAB 4: Section-Level Accent Theming (4 Colored Collapsible Tiers)
----------------------------------------------------------------
local EasySec = Tabs.Dungeons:AddSection({
	Title = "Easy Dungeon",
	Icon = "shield",
	Accent = "#22c55e",
	Collapsible = true,
	DefaultOpen = true,
})
EasySec:AddToggle("EasyAuto", { Title = "Auto Easy Dungeon", Description = "Inherits emerald section accent with white toggle knob", Default = true })
EasySec:AddSlider("EasySpeed", { Title = "Easy Clear Pace", Default = 18, Min = 0, Max = 50, Rounding = 0, Suffix = "s" })
EasySec:AddDropdown("EasyBoss", {
	Title = "Easy Boss Filter",
	Values = { "Slime King", "Goblin Chief", "Forest Golem" },
	Default = "Slime King",
})

local MediumSec = Tabs.Dungeons:AddSection({
	Title = "Medium Dungeon",
	Icon = "swords",
	Accent = "#f59e0b",
	Collapsible = true,
	DefaultOpen = true,
})
MediumSec:AddToggle("MedAuto", { Title = "Auto Medium Dungeon", Description = "Inherits vibrant amber section accent", Default = true })
MediumSec:AddSlider("MedSpeed", { Title = "Medium Clear Pace", Default = 30, Min = 0, Max = 50, Rounding = 0, Suffix = "s" })

local HardSec = Tabs.Dungeons:AddSection({
	Title = "Hard Dungeon",
	Icon = "flame",
	Accent = "#ef4444",
	Collapsible = true,
	DefaultOpen = true,
})
HardSec:AddToggle("HardAuto", { Title = "Auto Hard Dungeon", Description = "Inherits crimson section accent", Default = true })
HardSec:AddSlider("HardSpeed", { Title = "Hard Clear Pace", Default = 45, Min = 0, Max = 50, Rounding = 0, Suffix = "s" })
HardSec:AddButton({ Title = "Force Leave Hard Dungeon", Variant = "Danger", Icon = "log-out", Callback = function() end })

local VoidSec = Tabs.Dungeons:AddSection({
	Title = "Void Raid",
	Icon = "sparkles",
	Accent = "#a855f7",
	Collapsible = true,
	DefaultOpen = false,
})
VoidSec:AddToggle("VoidAuto", { Title = "Auto Void Raid", Description = "High-tier purple raid automation", Default = false })
VoidSec:AddInput("VoidWaveStop", { Title = "Stop at Wave", Default = "150", Numeric = true, Icon = "flag" })

----------------------------------------------------------------
-- TAB 5: Dynamic Positional Insertion & Live Runtime Mutations
----------------------------------------------------------------
local DynSec = Tabs.Dynamic:AddSection({ Title = "Dynamic Positioning Sandbox", Accent = "#5B9CF5" })

local AnchorToggle = DynSec:AddToggle("AnchorToggle", {
	Title = "Anchor Toggle (Reference Element)",
	Description = "Insert elements before, after, or pinned at Index 1 — hairline dividers sync automatically!",
	Default = true,
})

local insertCounter = 0
local DynBtnRow = DynSec:AddRow({ Gap = 8 })
DynBtnRow:AddButton({
	Title = "Insert Above",
	Variant = "Success",
	Solid = true,
	Icon = "arrow-up",
	Callback = function()
		insertCounter += 1
		DynSec:AddToggle("DynAbove_" .. insertCounter, {
			Title = "Inserted Above #" .. insertCounter,
			Default = true,
			Before = AnchorToggle,
		})
	end,
})
DynBtnRow:AddButton({
	Title = "Insert Below",
	Variant = "Primary",
	Solid = true,
	Icon = "arrow-down",
	Callback = function()
		insertCounter += 1
		DynSec:AddToggle("DynBelow_" .. insertCounter, {
			Title = "Inserted Below #" .. insertCounter,
			Default = false,
			After = AnchorToggle,
		})
	end,
})
DynBtnRow:AddButton({
	Title = "Pin at Top",
	Variant = "Warning",
	Solid = true,
	Icon = "chevrons-up",
	Callback = function()
		insertCounter += 1
		DynSec:AddToggle("DynTop_" .. insertCounter, {
			Title = "Pinned Top #" .. insertCounter,
			Default = true,
			Index = 1,
		})
	end,
})

local LiveApiSec = Tabs.Dynamic:AddSection("Live Runtime API & Diagnostics")

local badgeNum = 4
local ApiRow = LiveApiSec:AddRow({ Gap = 8 })
ApiRow:AddButton({
	Title = "Cycle Header Tag",
	Icon = "tag",
	Callback = function()
		badgeNum += 1
		VersionTag:SetTitle("v1." .. badgeNum)
		if Tabs.Dungeons.Badge then
			Tabs.Dungeons.Badge:SetTitle(tostring(badgeNum))
		end
	end,
})
ApiRow:AddButton({
	Title = "Toggle Sidebar",
	Icon = "sidebar",
	Callback = function()
		Window:ToggleSidebar()
	end,
})
ApiRow:AddButton({
	Title = "Run Health Audit",
	Variant = "Success",
	Icon = "shield-check",
	Callback = function()
		local themeFails = Pluent:AuditTheme()
		local iconFails = Pluent.Icons.Verify()
		local awakeSprings = Pluent.Motion.awake()
		Pluent:Notify({
			Title = (#themeFails == 0 and #iconFails == 0) and "All Audits Passed" or "Audit Findings",
			Tone = (#themeFails == 0 and #iconFails == 0) and "Success" or "Warning",
			Content = string.format("WCAG fails: %d  •  Failed icons: %d  •  Active springs: %d", #themeFails, #iconFails, awakeSprings),
			Duration = 5,
		})
	end,
})

----------------------------------------------------------------
-- TAB 6: Settings (Quick Theme Strip + InterfaceManager + SaveManager)
----------------------------------------------------------------
local QuickThemeSec = Tabs.Settings:AddSection("One-Click Theme Preview")
local ThemePreviewRow = QuickThemeSec:AddRow({ Gap = 6 })
for _, tName in ipairs({ "Baseplate", "Midnight", "Forest", "Daylight", "Dracula" }) do
	ThemePreviewRow:AddButton({
		Title = tName,
		Icon = false,
		Callback = function()
			Pluent:SetTheme(tName)
		end,
	})
end

SaveManager:SetLibrary(Pluent)
InterfaceManager:SetLibrary(Pluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})

InterfaceManager:SetFolder("PluentExample")
SaveManager:SetFolder("PluentExample/Game")

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

Window:SelectTab(1)
SaveManager:AutoLoad()

Pluent:Notify({
	Title = "Pluent v2.0 Showcase Ready",
	Tone = "Accent",
	Content = "Press Ctrl+K to search, click Next Wave for rolling KPI digits, or test accordions & modals.",
	Duration = 5,
})
