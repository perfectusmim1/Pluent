return {
	Name = "Amethyst",
	Accent = Color3.fromRGB(180, 110, 255), -- Glowing neon royal violet

	AcrylicMain = Color3.fromRGB(18, 12, 28), -- Velvet space purple base
	AcrylicBorder = Color3.fromRGB(56, 36, 85), -- Elegant dark amethyst steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(32, 20, 50), Color3.fromRGB(14, 8, 22)), -- Smooth majestic purple gradient
	AcrylicNoise = 0.96, -- Less visible grain for cleaner frosted glass

	TitleBarLine = Color3.fromRGB(45, 30, 70),
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(30, 20, 45),
	InElementBorder = Color3.fromRGB(75, 50, 110),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(165, 150, 180),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(48, 32, 72),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(22, 14, 34),
	DropdownBorder = Color3.fromRGB(36, 24, 56),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(14, 8, 22),
	InputIndicator = Color3.fromRGB(165, 150, 180),

	Dialog = Color3.fromRGB(26, 18, 40),
	DialogHolder = Color3.fromRGB(18, 12, 28),
	DialogHolderLine = Color3.fromRGB(34, 22, 52),
	DialogButton = Color3.fromRGB(34, 22, 52),
	DialogButtonBorder = Color3.fromRGB(60, 40, 92),
	DialogBorder = Color3.fromRGB(50, 32, 76),
	DialogInput = Color3.fromRGB(22, 14, 34),
	DialogInputLine = Color3.fromRGB(165, 150, 180),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(165, 150, 180), -- Soft lavender-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(18, 12, 28), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(26, 18, 40), -- Slightly lighter velvet
}
