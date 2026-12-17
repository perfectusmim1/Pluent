return {
	Name = "Glacier",
	Accent = Color3.fromRGB(140, 207, 255), -- Perfectus Glacier sky blue (#8ccfff)

	AcrylicMain = Color3.fromRGB(12, 12, 13), -- #0c0c0c canvas
	AcrylicBorder = Color3.fromRGB(45, 45, 50), -- #2d2d2d strong hairline
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(16, 16, 19), Color3.fromRGB(11, 11, 13)),
	AcrylicNoise = 0.98,

	TitleBarLine = Color3.fromRGB(31, 31, 35), -- #1f1f1f
	Tab = Color3.fromRGB(244, 244, 244),

	Element = Color3.fromRGB(255, 255, 255),
	ElementBorder = Color3.fromRGB(42, 42, 48),
	InElementBorder = Color3.fromRGB(56, 56, 64),
	ElementTransparency = 0.945,

	ToggleSlider = Color3.fromRGB(185, 185, 198),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(54, 54, 62),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(27, 27, 29), -- #1b1b1b
	DropdownBorder = Color3.fromRGB(48, 48, 56),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(20, 20, 24),
	InputIndicator = Color3.fromRGB(140, 207, 255),

	Dialog = Color3.fromRGB(27, 27, 29),
	DialogHolder = Color3.fromRGB(17, 17, 19),
	DialogHolderLine = Color3.fromRGB(36, 36, 42),
	DialogButton = Color3.fromRGB(36, 36, 40), -- #242424
	DialogButtonBorder = Color3.fromRGB(56, 56, 64),
	DialogBorder = Color3.fromRGB(48, 48, 56),
	DialogInput = Color3.fromRGB(17, 17, 19),
	DialogInputLine = Color3.fromRGB(140, 207, 255),

	Text = Color3.fromRGB(244, 244, 244), -- #f4f4f4
	SubText = Color3.fromRGB(167, 167, 167), -- #a7a7a7
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.035,

	SidebarBackground = Color3.fromRGB(13, 13, 15),
	ContentBackground = Color3.fromRGB(19, 19, 21), -- #131313

	SubTabBackground = Color3.fromRGB(13, 13, 15),
	SubTabActive = Color3.fromRGB(36, 36, 40),
	SubTabBorder = Color3.fromRGB(42, 42, 48),

	Success = Color3.fromRGB(52, 211, 153),
	Danger = Color3.fromRGB(248, 113, 113),
	Warning = Color3.fromRGB(245, 184, 61),

	SecondaryContainer = Color3.fromRGB(24, 34, 46),
	OnSecondaryContainer = Color3.fromRGB(244, 244, 244),
}
