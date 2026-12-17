return {
	Name = "Dracula",
	Accent = Color3.fromRGB(189, 147, 249), -- Luminous Dracula purple (#bd93f9)

	AcrylicMain = Color3.fromRGB(40, 42, 54), -- Soft deep vampire violet base (#282a36)
	AcrylicBorder = Color3.fromRGB(98, 114, 164), -- Comment blue-slate border (#6272a4)
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(40, 42, 54), Color3.fromRGB(24, 25, 33)), -- Deep vampire gradient
	AcrylicNoise = 0.96, -- Clean frosted velvet grain

	TitleBarLine = Color3.fromRGB(68, 71, 90), -- Selection grey divider (#44475a)
	Tab = Color3.fromRGB(248, 248, 242), -- Dracula white (#f8f8f2)

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(68, 71, 90),
	InElementBorder = Color3.fromRGB(98, 114, 164),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(255, 121, 198), -- Luminous Dracula pink (#ff79c6)
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(68, 71, 90),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(30, 31, 41),
	DropdownBorder = Color3.fromRGB(68, 71, 90),
	DropdownOption = Color3.fromRGB(248, 248, 242),

	Keybind = Color3.fromRGB(248, 248, 242),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(30, 31, 41),
	InputIndicator = Color3.fromRGB(255, 121, 198),

	Dialog = Color3.fromRGB(40, 42, 54),
	DialogHolder = Color3.fromRGB(30, 31, 41),
	DialogHolderLine = Color3.fromRGB(68, 71, 90),
	DialogButton = Color3.fromRGB(68, 71, 90),
	DialogButtonBorder = Color3.fromRGB(98, 114, 164),
	DialogBorder = Color3.fromRGB(68, 71, 90),
	DialogInput = Color3.fromRGB(30, 31, 41),
	DialogInputLine = Color3.fromRGB(255, 121, 198),

	Text = Color3.fromRGB(248, 248, 242), -- High visibility Dracula white (#f8f8f2)
	SubText = Color3.fromRGB(162, 174, 212), -- Soft slate-violet subtext (#a2aed4)
	Hover = Color3.fromRGB(248, 248, 242),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(40, 42, 54), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(48, 50, 65), -- Slightly lighter
}
