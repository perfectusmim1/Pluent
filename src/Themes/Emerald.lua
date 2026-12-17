return {
	Name = "Emerald",
	Accent = Color3.fromRGB(0, 220, 110), -- Glowing mint/emerald green

	AcrylicMain = Color3.fromRGB(10, 22, 15), -- Deep pine forest charcoal base
	AcrylicBorder = Color3.fromRGB(30, 65, 45), -- Translucent jade steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(20, 45, 30), Color3.fromRGB(8, 16, 12)), -- Pine-to-spruce gradient
	AcrylicNoise = 0.96, -- Clean sleek frosted grain

	TitleBarLine = Color3.fromRGB(24, 50, 34), -- Soft forest divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(20, 40, 28),
	InElementBorder = Color3.fromRGB(50, 100, 70),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(145, 175, 155),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(30, 60, 42),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(12, 26, 18),
	DropdownBorder = Color3.fromRGB(25, 52, 36),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(8, 16, 12),
	InputIndicator = Color3.fromRGB(145, 175, 155),

	Dialog = Color3.fromRGB(18, 38, 26),
	DialogHolder = Color3.fromRGB(12, 26, 18),
	DialogHolderLine = Color3.fromRGB(24, 50, 34),
	DialogButton = Color3.fromRGB(24, 50, 34),
	DialogButtonBorder = Color3.fromRGB(42, 90, 60),
	DialogBorder = Color3.fromRGB(34, 72, 48),
	DialogInput = Color3.fromRGB(14, 30, 20),
	DialogInputLine = Color3.fromRGB(145, 175, 155),

	Text = Color3.fromRGB(255, 255, 255), -- High contrast crisp white
	SubText = Color3.fromRGB(145, 175, 155), -- Soft mint-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(10, 22, 15), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(18, 38, 26), -- Deep forest dark
}
