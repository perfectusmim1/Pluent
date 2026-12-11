return {
	Name = "Dark",
	Accent = Color3.fromRGB(140, 207, 255), -- PasteBlox Glacier sky blue accent

	AcrylicMain = Color3.fromRGB(14, 14, 16), -- Deep carbon surface-0/1
	AcrylicBorder = Color3.fromRGB(44, 44, 52), -- Subtle hairline outer border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(18, 18, 21), Color3.fromRGB(12, 12, 14)),
	AcrylicNoise = 0.97,

	TitleBarLine = Color3.fromRGB(33, 33, 39), -- Hairline separator (#1f1f1f / #212127)
	Tab = Color3.fromRGB(238, 238, 242),

	Element = Color3.fromRGB(255, 255, 255), -- Tonal surface stepping over carbon canvas
	ElementBorder = Color3.fromRGB(45, 45, 53), -- Soft hairline card stroke
	InElementBorder = Color3.fromRGB(58, 58, 68),
	ElementTransparency = 0.94, -- Crisp dark card stepping (#1a1a1d over #121215)

	ToggleSlider = Color3.fromRGB(145, 145, 158),
	ToggleToggled = Color3.fromRGB(12, 14, 18),

	SliderRail = Color3.fromRGB(42, 42, 50),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(25, 25, 29), -- PasteBlox raised surface-2 (#1b1b1b)
	DropdownBorder = Color3.fromRGB(50, 50, 60),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(22, 22, 26),
	InputIndicator = Color3.fromRGB(120, 120, 134),

	Dialog = Color3.fromRGB(26, 26, 30), -- Raised modal surface-2
	DialogHolder = Color3.fromRGB(18, 18, 21),
	DialogHolderLine = Color3.fromRGB(38, 38, 45),
	DialogButton = Color3.fromRGB(36, 36, 42), -- Surface-3 pill button
	DialogButtonBorder = Color3.fromRGB(58, 58, 68),
	DialogBorder = Color3.fromRGB(52, 52, 62),
	DialogInput = Color3.fromRGB(20, 20, 24),
	DialogInputLine = Color3.fromRGB(120, 120, 134),

	Text = Color3.fromRGB(244, 244, 246), -- PasteBlox --pb-fg (#f4f4f4)
	SubText = Color3.fromRGB(161, 161, 170), -- PasteBlox --pb-fg-muted (#a7a7a7)
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.035,

	SidebarBackground = Color3.fromRGB(15, 15, 17), -- Surface-1 sidebar (#0f0f11)
	ContentBackground = Color3.fromRGB(19, 19, 22), -- Surface-1.5 content (#131316)

	SubTabBackground = Color3.fromRGB(14, 14, 16), -- Inset pill container
	SubTabActive = Color3.fromRGB(42, 42, 50), -- High-contrast active pill
	SubTabBorder = Color3.fromRGB(48, 48, 58),

	Success = Color3.fromRGB(52, 211, 153), -- PasteBlox --pb-ok (#34d399)
	Danger = Color3.fromRGB(248, 113, 113), -- PasteBlox --pb-danger (#f87171)
	Warning = Color3.fromRGB(245, 184, 61), -- PasteBlox --pb-warn (#f5b83d)

	SecondaryContainer = Color3.fromRGB(28, 30, 38),
	OnSecondaryContainer = Color3.fromRGB(244, 244, 246),
}
