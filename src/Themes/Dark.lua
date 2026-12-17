return {
	Name = "Dark",
	Accent = Color3.fromRGB(56, 152, 255), -- Crisp modern blue with strong contrast

	AcrylicMain = Color3.fromRGB(18, 18, 22), -- Deep carbon base
	AcrylicBorder = Color3.fromRGB(52, 52, 62), -- Subtle hairline outer border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(22, 22, 27), Color3.fromRGB(15, 15, 19)),
	AcrylicNoise = 0.97,

	TitleBarLine = Color3.fromRGB(40, 40, 48), -- Clean hairline separator
	Tab = Color3.fromRGB(238, 238, 244),

	Element = Color3.fromRGB(255, 255, 255), -- Tonal surface stepping over carbon canvas
	ElementBorder = Color3.fromRGB(56, 56, 66), -- Clean card border
	InElementBorder = Color3.fromRGB(68, 68, 80),
	ElementTransparency = 0.945, -- Crisp card contrast over ContentBackground

	ToggleSlider = Color3.fromRGB(210, 210, 220),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(56, 56, 66), -- Clearly distinct from card surface (~37)

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(28, 28, 34), -- Raised menu surface
	DropdownBorder = Color3.fromRGB(58, 58, 68),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(26, 26, 32),
	InputIndicator = Color3.fromRGB(130, 130, 146),

	Dialog = Color3.fromRGB(28, 28, 34), -- Raised modal surface
	DialogHolder = Color3.fromRGB(20, 20, 25),
	DialogHolderLine = Color3.fromRGB(44, 44, 52),
	DialogButton = Color3.fromRGB(44, 44, 52),
	DialogButtonBorder = Color3.fromRGB(66, 66, 78),
	DialogBorder = Color3.fromRGB(58, 58, 68),
	DialogInput = Color3.fromRGB(22, 22, 27),
	DialogInputLine = Color3.fromRGB(130, 130, 146),

	Text = Color3.fromRGB(244, 244, 248), -- Perfectus primary foreground text
	SubText = Color3.fromRGB(165, 165, 176), -- Perfectus muted text
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.04,

	SidebarBackground = Color3.fromRGB(18, 18, 22), -- Matches TitleBar tone
	ContentBackground = Color3.fromRGB(24, 24, 29), -- Distinctly elevated content canvas

	SubTabBackground = Color3.fromRGB(16, 16, 20), -- Inset pill container
	SubTabActive = Color3.fromRGB(46, 46, 56), -- High-contrast active pill
	SubTabBorder = Color3.fromRGB(52, 52, 62),

	Success = Color3.fromRGB(52, 211, 153), -- Perfectus emerald
	Danger = Color3.fromRGB(248, 113, 113), -- Perfectus coral
	Warning = Color3.fromRGB(245, 184, 61), -- Perfectus amber

	SecondaryContainer = Color3.fromRGB(28, 32, 42),
	OnSecondaryContainer = Color3.fromRGB(244, 244, 248),
}
