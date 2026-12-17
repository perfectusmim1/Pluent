return {
	Name = "Dark",
	Accent = Color3.fromRGB(56, 152, 255), -- Crisp modern blue with strong contrast

	AcrylicMain = Color3.fromRGB(15, 15, 19), -- Deep carbon base
	AcrylicBorder = Color3.fromRGB(58, 58, 70), -- Clean outer border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(20, 20, 25), Color3.fromRGB(14, 14, 18)),
	AcrylicNoise = 0.97,

	TitleBarLine = Color3.fromRGB(42, 42, 52), -- Crisp structural hairline
	Tab = Color3.fromRGB(238, 238, 245),

	Element = Color3.fromRGB(255, 255, 255), -- Tonal surface stepping over carbon canvas
	ElementBorder = Color3.fromRGB(68, 68, 82), -- Clearly visible card edge
	InElementBorder = Color3.fromRGB(88, 88, 104), -- Distinct inset control edge
	ElementTransparency = 0.905, -- Crisp ~42 RGB card over 20 RGB canvas

	ToggleSlider = Color3.fromRGB(220, 220, 232),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(62, 62, 76), -- Unmistakably distinct from card surface

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(26, 26, 33), -- Raised menu surface
	DropdownBorder = Color3.fromRGB(74, 74, 90),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(24, 24, 31),
	InputIndicator = Color3.fromRGB(138, 138, 156),

	Dialog = Color3.fromRGB(27, 27, 34), -- Raised modal surface
	DialogHolder = Color3.fromRGB(18, 18, 23),
	DialogHolderLine = Color3.fromRGB(46, 46, 56),
	DialogButton = Color3.fromRGB(44, 44, 54),
	DialogButtonBorder = Color3.fromRGB(74, 74, 88),
	DialogBorder = Color3.fromRGB(66, 66, 80),
	DialogInput = Color3.fromRGB(20, 20, 26),
	DialogInputLine = Color3.fromRGB(138, 138, 156),

	Text = Color3.fromRGB(246, 246, 250), -- High-clarity foreground text
	SubText = Color3.fromRGB(172, 172, 186), -- Easy-to-read secondary text
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.055,

	SidebarBackground = Color3.fromRGB(15, 15, 19), -- Matches TitleBar tone
	ContentBackground = Color3.fromRGB(20, 20, 25), -- Distinctly elevated content canvas

	SubTabBackground = Color3.fromRGB(14, 14, 18), -- Inset pill container
	SubTabActive = Color3.fromRGB(42, 42, 52), -- Clean high-contrast active pill
	SubTabBorder = Color3.fromRGB(58, 58, 70),

	Success = Color3.fromRGB(52, 211, 153), -- Emerald
	Danger = Color3.fromRGB(248, 113, 113), -- Coral red
	Warning = Color3.fromRGB(245, 184, 61), -- Amber

	SecondaryContainer = Color3.fromRGB(28, 34, 46),
	OnSecondaryContainer = Color3.fromRGB(246, 246, 250),
}
