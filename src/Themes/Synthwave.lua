return {
	Name = "Synthwave",
	Accent = Color3.fromRGB(255, 0, 127), -- Radiant hot neon magenta/pink

	AcrylicMain = Color3.fromRGB(15, 10, 25), -- Deep retrowave outrun violet
	AcrylicBorder = Color3.fromRGB(0, 240, 255), -- Glowing neon cyan/blue border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(32, 12, 54), Color3.fromRGB(12, 6, 20)), -- Retro violet-to-indigo gradient
	AcrylicNoise = 0.95, -- Soft retro frosted grain

	TitleBarLine = Color3.fromRGB(80, 20, 120), -- Retro purple divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(50, 15, 90),
	InElementBorder = Color3.fromRGB(120, 0, 180),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(0, 240, 255), -- Neon cyan active elements
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(60, 20, 100),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(18, 12, 32),
	DropdownBorder = Color3.fromRGB(60, 20, 110),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(12, 6, 20),
	InputIndicator = Color3.fromRGB(0, 240, 255),

	Dialog = Color3.fromRGB(24, 16, 40),
	DialogHolder = Color3.fromRGB(15, 10, 25),
	DialogHolderLine = Color3.fromRGB(40, 15, 70),
	DialogButton = Color3.fromRGB(40, 15, 70),
	DialogButtonBorder = Color3.fromRGB(80, 20, 130),
	DialogBorder = Color3.fromRGB(0, 240, 255),
	DialogInput = Color3.fromRGB(18, 12, 32),
	DialogInputLine = Color3.fromRGB(0, 240, 255),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(100, 220, 255), -- Radiant electric cyan subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(15, 10, 25), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(22, 14, 38), -- Deep retrowave purple
}
