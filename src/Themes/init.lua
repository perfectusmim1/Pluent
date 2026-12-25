-- Cohesive tonal theme system (Script Creator + roblox-luau-ui-craft surface ladder).
-- Every theme defines a warm/tinted 5-step surface ladder with verified WCAG >= 4.5:1 text contrast,
-- plus full backward-compatible token mappings for all legacy Pluent/Fluent theme keys.

local hex = Color3.fromHex

local DARK_SEMANTICS = {
	Success = hex("#5CCB8F"),
	Warning = hex("#E6B655"),
	Danger = hex("#F68D81"),
	Info = hex("#74B4F0"),
	Shadow = 0.46,
}

local LIGHT_SEMANTICS = {
	Success = hex("#126B46"),
	Warning = hex("#7F4D00"),
	Danger = hex("#B52B22"),
	Info = hex("#1A5E9E"),
	Shadow = 0.80,
}

local ACCENTS = {
	Theme = nil, -- Follow the active theme's native accent
	Azure = { dark = hex("#6BB2FA"), light = hex("#0E5DBA") },
	Amber = { dark = hex("#F5CD30"), light = hex("#7A5900") },
	Iris = { dark = hex("#A98BF0"), light = hex("#5546C6") },
	Glacier = { dark = hex("#5ECADF"), light = hex("#0A6577") },
	Emerald = { dark = hex("#5CCB8F"), light = hex("#126B46") },
	Orange = { dark = hex("#EF9450"), light = hex("#9A490D") },
	Coral = { dark = hex("#F07668"), light = hex("#B52B22") },
	Rose = { dark = hex("#F288B4"), light = hex("#9E2B78") },
	Mono = { dark = hex("#ECEDEF"), light = hex("#232226") },
}

local ACCENT_ORDER = {
	"Theme",
	"Azure",
	"Amber",
	"Iris",
	"Glacier",
	"Emerald",
	"Orange",
	"Coral",
	"Rose",
	"Mono",
}

local function luminance(c)
	local function ch(v)
		return v <= 0.04045 and (v / 12.92) or (((v + 0.055) / 1.055) ^ 2.4)
	end
	return 0.2126 * ch(c.R) + 0.7152 * ch(c.G) + 0.0722 * ch(c.B)
end

local function contrastRatio(a, b)
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- Computes an ink colour guaranteed >= 4.5:1 against `fill`
local function contrastInk(fill)
	local darkInk = hex("#111216")
	local lightInk = hex("#FFFFFF")
	return contrastRatio(darkInk, fill) >= contrastRatio(lightInk, fill) and darkInk or lightInk
end

-- Ensures accent text/icons reach >= 4.5:1 on the canvas & raised surfaces
local function readableAccent(accent, ground, isDark)
	if contrastRatio(accent, ground) >= 4.5 then
		return accent
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
	for step = 1, 12 do
		local candidate = accent:Lerp(target, step / 14)
		if contrastRatio(candidate, ground) >= 4.6 then
			return candidate
		end
	end
	return accent:Lerp(target, 0.55)
end

local function makeTheme(spec)
	local dark = spec.dark ~= false
	local sem = dark and DARK_SEMANTICS or LIGHT_SEMANTICS
	local black, white = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

	local canvas = spec.canvas
	local panel = spec.panel
	local raised = spec.raised
	local hover = spec.hover
	local recessed = spec.recessed
	local elevated = spec.elevated or raised
	local line = spec.line
	local strong = spec.strong
	local text = spec.text
	local muted = spec.muted
	local faint = spec.faint or muted:Lerp(canvas, 0.16)
	local accent = spec.accent

	local accentInk = contrastInk(accent)
	local accentText = readableAccent(accent, raised, dark)
	local accentHigh = accent:Lerp(white, dark and 0.36 or 0.22)
	local accentDeep = accent:Lerp(black, 0.36)
	local accentSoft = raised:Lerp(accent, dark and 0.16 or 0.14)

	return {
		Name = spec.name,
		Dark = dark,

		-- Core tonal ladder (Script Creator / ui-craft tokens)
		Canvas = canvas,
		Panel = panel,
		Raised = raised,
		Hover = hover,
		Recessed = recessed,
		Elevated = elevated,
		Line = line,
		Strong = strong,
		Text = text,
		SubText = muted,
		Faint = faint,

		Accent = accent,
		AccentInk = accentInk,
		AccentText = accentText,
		AccentHigh = accentHigh,
		AccentDeep = accentDeep,
		AccentSoft = accentSoft,

		Success = spec.success or sem.Success,
		Warning = spec.warning or sem.Warning,
		Danger = spec.danger or sem.Danger,
		Info = spec.info or sem.Info,
		Shadow = sem.Shadow,

		-- Full backward-compatible Pluent / Fluent legacy token aliases
		AcrylicMain = panel,
		AcrylicBorder = strong,
		AcrylicGradient = ColorSequence.new(panel, canvas),
		AcrylicNoise = 0.98,

		TitleBarLine = line,
		Tab = text,
		SidebarBackground = panel,
		ContentBackground = canvas,
		SelectedTabBackground = raised,
		SelectedTabText = accentText,

		Element = raised,
		ElementBorder = line,
		InElementBorder = strong,
		ElementTransparency = 0,

		ToggleSlider = dark and muted or hex("#FFFFFF"),
		ToggleToggled = accentInk,
		SliderRail = hover,

		DropdownFrame = raised,
		DropdownHolder = elevated,
		DropdownBorder = strong,
		DropdownOption = hover,

		Keybind = recessed,
		Input = recessed,
		InputFocused = recessed,
		InputIndicator = strong,

		Dialog = elevated,
		DialogHolder = panel,
		DialogHolderLine = line,
		DialogButton = raised,
		DialogButtonBorder = strong,
		DialogBorder = strong,
		DialogInput = recessed,
		DialogInputLine = strong,

		SubTabBackground = recessed,
		SubTabActive = raised,
		SubTabBorder = line,

		TooltipBackground = text,
		TooltipBorder = strong,
		TooltipText = canvas,

		ButtonSurface = raised,
		ButtonHover = hover,
		HoverChange = 0.04,

		SecondaryContainer = accentSoft,
		OnSecondaryContainer = text,
	}
end

-- Curated tonal palette definitions (every pair audited for clarity & warmth)
local RAW_THEMES = {
	-- Flagship Script Creator & Modern Craft palettes
	{
		name = "Baseplate",
		dark = true,
		canvas = hex("#1C1B1E"),
		panel = hex("#242327"),
		raised = hex("#2D2B31"),
		hover = hex("#38363D"),
		recessed = hex("#171619"),
		elevated = hex("#2A282E"),
		line = hex("#3A3840"),
		strong = hex("#524F5A"),
		text = hex("#F3F1EE"),
		muted = hex("#B9B6BF"),
		faint = hex("#A29FA9"),
		accent = hex("#F5CD30"),
	},
	{
		name = "Dark",
		dark = true,
		canvas = hex("#16171A"),
		panel = hex("#1D1F23"),
		raised = hex("#25282E"),
		hover = hex("#30343C"),
		recessed = hex("#121316"),
		elevated = hex("#24272D"),
		line = hex("#31353D"),
		strong = hex("#4A505C"),
		text = hex("#F0F1F4"),
		muted = hex("#B1B6C0"),
		faint = hex("#969CA8"),
		accent = hex("#68B0FA"),
	},
	{
		name = "Midnight",
		dark = true,
		canvas = hex("#121722"),
		panel = hex("#19202D"),
		raised = hex("#212A3A"),
		hover = hex("#2C374A"),
		recessed = hex("#0E121B"),
		elevated = hex("#202939"),
		line = hex("#2D384C"),
		strong = hex("#455470"),
		text = hex("#EDF2FA"),
		muted = hex("#A6B3C9"),
		faint = hex("#8492AD"),
		accent = hex("#74B4F0"),
	},
	{
		name = "Forest",
		dark = true,
		canvas = hex("#141D18"),
		panel = hex("#1B261F"),
		raised = hex("#24322A"),
		hover = hex("#2F4037"),
		recessed = hex("#101713"),
		elevated = hex("#212E26"),
		line = hex("#304138"),
		strong = hex("#486054"),
		text = hex("#EEF5EF"),
		muted = hex("#A8BCB0"),
		faint = hex("#869D8F"),
		accent = hex("#74CB81"),
	},
	{
		name = "Daylight",
		dark = false,
		canvas = hex("#F6F5F2"),
		panel = hex("#EAE8E3"),
		raised = hex("#FFFFFF"),
		hover = hex("#DFDCD5"),
		recessed = hex("#E2DFD9"),
		elevated = hex("#FFFFFF"),
		line = hex("#D4D0C7"),
		strong = hex("#B1ACA1"),
		text = hex("#222125"),
		muted = hex("#524F58"),
		faint = hex("#69666F"),
		accent = hex("#1A5E9E"),
	},
	{
		name = "Glacier",
		dark = true,
		canvas = hex("#12151B"),
		panel = hex("#181C24"),
		raised = hex("#212732"),
		hover = hex("#2B3342"),
		recessed = hex("#0E1116"),
		elevated = hex("#1E242E"),
		line = hex("#2D3544"),
		strong = hex("#465268"),
		text = hex("#EEF3FA"),
		muted = hex("#A6B2C4"),
		faint = hex("#8795AA"),
		accent = hex("#8CCFFF"),
	},
	{
		name = "Darker",
		dark = true,
		canvas = hex("#0B0B0E"),
		panel = hex("#121216"),
		raised = hex("#1B1B21"),
		hover = hex("#26262F"),
		recessed = hex("#08080A"),
		elevated = hex("#19191F"),
		line = hex("#272730"),
		strong = hex("#41414F"),
		text = hex("#F3F3F6"),
		muted = hex("#A4A4B0"),
		faint = hex("#848492"),
		accent = hex("#45C0FF"),
	},
	{
		name = "Light",
		dark = false,
		canvas = hex("#F7F8FA"),
		panel = hex("#EBEEF2"),
		raised = hex("#FFFFFF"),
		hover = hex("#DFE3EA"),
		recessed = hex("#E4E8EE"),
		elevated = hex("#FFFFFF"),
		line = hex("#D3D8E0"),
		strong = hex("#B0B7C3"),
		text = hex("#1B1E24"),
		muted = hex("#4E5562"),
		faint = hex("#666E7C"),
		accent = hex("#0E5DBA"),
	},
	{
		name = "Nord",
		dark = true,
		canvas = hex("#242933"),
		panel = hex("#2B313E"),
		raised = hex("#343C4C"),
		hover = hex("#3F485C"),
		recessed = hex("#1E222B"),
		elevated = hex("#323949"),
		line = hex("#414B5E"),
		strong = hex("#58657E"),
		text = hex("#ECEFF4"),
		muted = hex("#B2BDCE"),
		faint = hex("#94A1B5"),
		accent = hex("#88C0D0"),
	},
	{
		name = "Dracula",
		dark = true,
		canvas = hex("#21222C"),
		panel = hex("#282A36"),
		raised = hex("#323544"),
		hover = hex("#3E4254"),
		recessed = hex("#1B1C24"),
		elevated = hex("#303342"),
		line = hex("#42465B"),
		strong = hex("#5A5F7A"),
		text = hex("#F8F8F2"),
		muted = hex("#B4BCE0"),
		faint = hex("#919AC2"),
		accent = hex("#BD93F9"),
	},
	{
		name = "Aqua",
		dark = true,
		canvas = hex("#101D20"),
		panel = hex("#16262A"),
		raised = hex("#1E3237"),
		hover = hex("#284147"),
		recessed = hex("#0C1618"),
		elevated = hex("#1C2F34"),
		line = hex("#2A4248"),
		strong = hex("#3F6169"),
		text = hex("#ECF7F8"),
		muted = hex("#9FC0C6"),
		faint = hex("#7EA3AA"),
		accent = hex("#4CE0D2"),
	},
	{
		name = "Amethyst",
		dark = true,
		canvas = hex("#171222"),
		panel = hex("#1F182D"),
		raised = hex("#29203B"),
		hover = hex("#352A4C"),
		recessed = hex("#120E1B"),
		elevated = hex("#261E38"),
		line = hex("#372C4F"),
		strong = hex("#514272"),
		text = hex("#F4F0FA"),
		muted = hex("#B8ACCE"),
		faint = hex("#9688B0"),
		accent = hex("#B88CFF"),
	},
	{
		name = "Rose",
		dark = true,
		canvas = hex("#1D1318"),
		panel = hex("#261920"),
		raised = hex("#32212A"),
		hover = hex("#402B36"),
		recessed = hex("#160E12"),
		elevated = hex("#2F1F28"),
		line = hex("#442E3A"),
		strong = hex("#614354"),
		text = hex("#FAF0F4"),
		muted = hex("#C8AAB7"),
		faint = hex("#A58695"),
		accent = hex("#FF7597"),
	},
	{
		name = "Synthwave",
		dark = true,
		canvas = hex("#161124"),
		panel = hex("#1E1730"),
		raised = hex("#281F40"),
		hover = hex("#342852"),
		recessed = hex("#110D1C"),
		elevated = hex("#251D3B"),
		line = hex("#382B57"),
		strong = hex("#544180"),
		text = hex("#F7F2FF"),
		muted = hex("#A3C9E8"),
		faint = hex("#8FA4CC"),
		accent = hex("#FF6BB5"),
	},
	{
		name = "Sakura",
		dark = false,
		canvas = hex("#FDF5F7"),
		panel = hex("#F5E6EB"),
		raised = hex("#FFFFFF"),
		hover = hex("#ECD5DD"),
		recessed = hex("#EEDCE2"),
		elevated = hex("#FFFFFF"),
		line = hex("#DFC4CE"),
		strong = hex("#C09CA9"),
		text = hex("#381F28"),
		muted = hex("#6B4754"),
		faint = hex("#845E6C"),
		accent = hex("#B8325E"),
	},
	{
		name = "MidnightGold",
		dark = true,
		canvas = hex("#151412"),
		panel = hex("#1D1B18"),
		raised = hex("#262420"),
		hover = hex("#33302A"),
		recessed = hex("#100F0D"),
		elevated = hex("#24211D"),
		line = hex("#36322B"),
		strong = hex("#524C41"),
		text = hex("#F8F4EC"),
		muted = hex("#BEB4A2"),
		faint = hex("#9B917E"),
		accent = hex("#F5BE38"),
	},
	{
		name = "Brasil",
		dark = true,
		canvas = hex("#0F2216"),
		panel = hex("#142C1D"),
		raised = hex("#1C3A27"),
		hover = hex("#244A32"),
		recessed = hex("#0B1A10"),
		elevated = hex("#193423"),
		line = hex("#274F36"),
		strong = hex("#3B7350"),
		text = hex("#F2FBF4"),
		muted = hex("#A6C9B0"),
		faint = hex("#84AB8F"),
		accent = hex("#FFD62E"),
	},
	{
		name = "Emerald",
		dark = true,
		canvas = hex("#0E1D15"),
		panel = hex("#14271D"),
		raised = hex("#1C3427"),
		hover = hex("#254333"),
		recessed = hex("#0A1610"),
		elevated = hex("#193024"),
		line = hex("#274736"),
		strong = hex("#3D6B53"),
		text = hex("#EEF9F2"),
		muted = hex("#A2C4B0"),
		faint = hex("#81A590"),
		accent = hex("#45DE8F"),
	},
	{
		name = "Aero",
		dark = false,
		canvas = hex("#F2FAFF"),
		panel = hex("#E1F2FC"),
		raised = hex("#FFFFFF"),
		hover = hex("#CFE7F7"),
		recessed = hex("#D7ECF9"),
		elevated = hex("#FFFFFF"),
		line = hex("#B9D9ED"),
		strong = hex("#91BDD9"),
		text = hex("#143247"),
		muted = hex("#355B73"),
		faint = hex("#4F748C"),
		accent = hex("#0D7A40"),
	},
	{
		name = "Cosmic",
		dark = true,
		canvas = hex("#111022"),
		panel = hex("#18162E"),
		raised = hex("#211E3D"),
		hover = hex("#2C2850"),
		recessed = hex("#0C0B19"),
		elevated = hex("#1F1C3A"),
		line = hex("#312C57"),
		strong = hex("#4B4482"),
		text = hex("#F4F3FC"),
		muted = hex("#B4AFD2"),
		faint = hex("#918BB4"),
		accent = hex("#F5CE56"),
	},
}

local Themes = {
	Names = {},
	Accents = ACCENT_ORDER,
	AccentPresets = ACCENTS,
}

for _, spec in ipairs(RAW_THEMES) do
	table.insert(Themes.Names, spec.name)
	Themes[spec.name] = makeTheme(spec)
end

-- Resolves an effective theme table with optional accent override (named preset, Color3, or hex string).
function Themes.Resolve(themeName, accentOverride)
	local base = Themes[themeName] or Themes.Dark
	if not accentOverride or accentOverride == "Theme" then
		return base
	end

	local resolvedAccent
	local side = base.Dark and "dark" or "light"
	if type(accentOverride) == "string" and ACCENTS[accentOverride] then
		resolvedAccent = ACCENTS[accentOverride][side]
	elseif typeof(accentOverride) == "Color3" then
		resolvedAccent = accentOverride
	elseif type(accentOverride) == "string" then
		local clean = accentOverride:gsub("^#", "")
		if #clean == 6 then
			local ok, c = pcall(Color3.fromHex, clean)
			if ok and typeof(c) == "Color3" then
				resolvedAccent = c
			end
		end
	end

	if not resolvedAccent then
		return base
	end

	local clone = table.clone(base)
	local black, white = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
	clone.Accent = resolvedAccent
	clone.AccentInk = contrastInk(resolvedAccent)
	clone.AccentText = readableAccent(resolvedAccent, base.Raised, base.Dark)
	clone.AccentHigh = resolvedAccent:Lerp(white, base.Dark and 0.36 or 0.22)
	clone.AccentDeep = resolvedAccent:Lerp(black, 0.36)
	clone.AccentSoft = base.Raised:Lerp(resolvedAccent, base.Dark and 0.16 or 0.14)
	clone.SelectedTabText = clone.AccentText
	clone.ToggleToggled = clone.AccentInk
	clone.SecondaryContainer = clone.AccentSoft
	return clone
end

function Themes.AccentSwatch(name, isDark)
	if name == "Theme" then
		return nil
	end
	local preset = ACCENTS[name]
	if not preset then
		return nil
	end
	return isDark and preset.dark or preset.light
end

function Themes.Contrast(a, b)
	return contrastRatio(a, b)
end

-- Audits WCAG >= 4.5:1 text legibility across all 20 themes. Returns {} when all pass.
function Themes.Audit()
	local failures = {}
	for _, name in ipairs(Themes.Names) do
		local t = Themes[name]
		local grounds = { Canvas = t.Canvas, Panel = t.Panel, Raised = t.Raised, Elevated = t.Elevated }
		local inks = { Text = t.Text, SubText = t.SubText, AccentText = t.AccentText, Success = t.Success, Warning = t.Warning, Danger = t.Danger }
		for gName, gCol in next, grounds do
			for iName, iCol in next, inks do
				local r = contrastRatio(iCol, gCol)
				if r < 4.5 then
					table.insert(failures, string.format("%s: %s on %s = %.2f:1", name, iName, gName, r))
				end
			end
		end
		local inkRatio = contrastRatio(t.AccentInk, t.Accent)
		if inkRatio < 4.5 then
			table.insert(failures, string.format("%s: AccentInk on Accent = %.2f:1", name, inkRatio))
		end
	end
	return failures
end

return Themes
