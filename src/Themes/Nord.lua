return {
	Name = "Nord",
	Accent = Color3.fromRGB(136, 192, 208), -- Frost ice blue (nord8)

	AcrylicMain = Color3.fromRGB(46, 52, 64), -- polar night dark slate base (nord0)
	AcrylicBorder = Color3.fromRGB(76, 86, 106), -- cool grey border (nord3)
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(46, 52, 64), Color3.fromRGB(36, 41, 51)), -- Polar night gradient
	AcrylicNoise = 0.96, -- Clean arctic frosted grain

	TitleBarLine = Color3.fromRGB(59, 66, 82), -- nord1 divider
	Tab = Color3.fromRGB(236, 239, 244), -- snow storm white (nord6)

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(59, 66, 82),
	InElementBorder = Color3.fromRGB(76, 86, 106),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(129, 161, 193), -- nord9 frost blue
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(59, 66, 82),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(46, 52, 64),
	DropdownBorder = Color3.fromRGB(59, 66, 82),
	DropdownOption = Color3.fromRGB(236, 239, 244),

	Keybind = Color3.fromRGB(236, 239, 244),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(40, 44, 52),
	InputIndicator = Color3.fromRGB(129, 161, 193),

	Dialog = Color3.fromRGB(46, 52, 64),
	DialogHolder = Color3.fromRGB(36, 41, 51),
	DialogHolderLine = Color3.fromRGB(59, 66, 82),
	DialogButton = Color3.fromRGB(59, 66, 82),
	DialogButtonBorder = Color3.fromRGB(76, 86, 106),
	DialogBorder = Color3.fromRGB(59, 66, 82),
	DialogInput = Color3.fromRGB(40, 44, 52),
	DialogInputLine = Color3.fromRGB(129, 161, 193),

	Text = Color3.fromRGB(236, 239, 244), -- Crisp snow storm white (nord6)
	SubText = Color3.fromRGB(163, 172, 188), -- Dimmed cool grey-silver subtext
	Hover = Color3.fromRGB(236, 239, 244),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(46, 52, 64), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(54, 60, 74), -- Slightly lighter polar night
}
