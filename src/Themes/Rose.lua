return {
	Name = "Rose",
	Accent = Color3.fromRGB(255, 65, 110), -- Glowing neon rose/pink

	AcrylicMain = Color3.fromRGB(24, 14, 18), -- Luxurious dark burgundy charcoal base
	AcrylicBorder = Color3.fromRGB(80, 36, 54), -- Dark rose gold / ruby steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(45, 20, 32), Color3.fromRGB(18, 8, 12)), -- Elegant deep burgundy gradient
	AcrylicNoise = 0.96, -- Less visible grain for cleaner frosted glass

	TitleBarLine = Color3.fromRGB(60, 28, 42),
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(42, 20, 28),
	InElementBorder = Color3.fromRGB(105, 48, 72),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(180, 150, 160),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(68, 30, 46),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(30, 12, 20),
	DropdownBorder = Color3.fromRGB(50, 22, 34),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(18, 8, 12),
	InputIndicator = Color3.fromRGB(180, 150, 160),

	Dialog = Color3.fromRGB(36, 18, 26),
	DialogHolder = Color3.fromRGB(24, 12, 18),
	DialogHolderLine = Color3.fromRGB(48, 24, 34),
	DialogButton = Color3.fromRGB(48, 24, 34),
	DialogButtonBorder = Color3.fromRGB(88, 42, 62),
	DialogBorder = Color3.fromRGB(72, 34, 50),
	DialogInput = Color3.fromRGB(30, 14, 22),
	DialogInputLine = Color3.fromRGB(180, 150, 160),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(180, 150, 160), -- Soft rose-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(24, 14, 18), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(34, 18, 26), -- Dark burgundy charcoal
}
