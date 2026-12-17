local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Camera = game:GetService("Workspace").CurrentCamera

local Root = script.Parent.Parent
local Flipper = require(Root.Packages.Flipper)
local Creator = require(Root.Creator)
local Acrylic = require(Root.Acrylic)
local Components = script.Parent

local Spring = Flipper.Spring.new
local Instant = Flipper.Instant.new
local New = Creator.New

return function(Config)
	local Library = require(Root)

	local TabPosition = (Config.TabPosition == "Top") and "Top" or "Left"
	local IsTopTabs = (TabPosition == "Top")
	local TopTabBarHeight = IsTopTabs and 44 or 0
	local BarOffset = TopTabBarHeight

	local TabStyle = Config.TabStyle or "Tabs"
	local ExpandedTabWidth = Config.TabWidth or (TabStyle == "Icons" and 44 or 144)
	local CollapsedTabWidth = 44
	local SidebarCollapsible = (not IsTopTabs) and (Config.SidebarCollapsible ~= false) and (TabStyle ~= "Icons")
	local SidebarCollapsed = (not IsTopTabs) and ((Config.SidebarCollapsed == true) or (TabStyle == "Icons"))
	local CurrentTabWidth = IsTopTabs and 0 or (SidebarCollapsed and CollapsedTabWidth or ExpandedTabWidth)

	local Window = {
		Minimized = false,
		Maximized = false,
		Size = Config.Size,
		CurrentPos = 0,
		TabWidth = CurrentTabWidth,
		ExpandedTabWidth = ExpandedTabWidth,
		CollapsedTabWidth = CollapsedTabWidth,
		TabStyle = TabStyle,
		TabPosition = TabPosition,
		SidebarCollapsible = SidebarCollapsible,
		SidebarCollapsed = SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons == true,

		Position = UDim2.fromOffset(
			Camera.ViewportSize.X / 2 - Config.Size.X.Offset / 2,
			Camera.ViewportSize.Y / 2 - Config.Size.Y.Offset / 2
		),
	}

	local Dragging, DragInput, MousePos, StartPos = false
	local Resizing, ResizePos = false
	local MinimizeNotif = false

	Window.AcrylicPaint = Acrylic.AcrylicPaint()

	local ResizeStartFrame = New("Frame", {
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -20, 1, -20),
		ZIndex = 12,
	})

	-- TabHolder (Horizontal pill bar for Top mode — pure borderless pill, no horizontal underline; Vertical rail for Left mode)
	if IsTopTabs then
		Window.TopTabPill = New("Frame", {
			Name = "TopTabActivePill",
			Size = UDim2.fromOffset(0, 32),
			Position = UDim2.fromOffset(10, 6),
			BackgroundTransparency = 1,
			ZIndex = 1,
			ThemeTag = {
				BackgroundColor3 = "SubTabActive",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
		})

		Window.TopTabListLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		})

		Window.TopTabButtonHolder = New("Frame", {
			Name = "TopTabButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
			Window.TopTabListLayout,
		})

		Window.TabHolder = New("ScrollingFrame", {
			Name = "TopTabScroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			BorderSizePixel = 0,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
		}, {
			Window.TopTabPill,
			Window.TopTabButtonHolder,
		})
	else
		Window.TabHolder = New("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, {
			New("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 1),
				PaddingRight = UDim.new(0, 1),
				PaddingTop = UDim.new(0, 1),
				PaddingBottom = UDim.new(0, 1),
			}),
		})
	end

	local TabFrame = New("Frame", {
		Name = IsTopTabs and "TopTabFrame" or "SidebarTabFrame",
		Size = IsTopTabs
			and UDim2.new(1, 0, 0, TopTabBarHeight)
			or UDim2.new(0, Window.TabWidth, 1, -64),
		Position = IsTopTabs
			and UDim2.new(0, 0, 0, 40)
			or UDim2.new(0, SidebarCollapsed and 8 or 12, 0, 52),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, {
		Window.TabHolder,
	})
	Window.TabFrame = TabFrame

	Window.ContainerHolder = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})

	local function GetSidebarTotalWidth(tabW, collapsed)
		return tabW + (collapsed and 16 or 24)
	end

	local InitRailWidth = IsTopTabs and 0 or GetSidebarTotalWidth(Window.TabWidth, SidebarCollapsed)

	Window.ContainerCanvas = New("Frame", {
		Size = IsTopTabs
			and UDim2.new(1, -24, 1, -(42 + BarOffset))
			or UDim2.new(1, -(InitRailWidth + 24), 1, -40),
		Position = IsTopTabs
			and UDim2.fromOffset(12, 41 + BarOffset)
			or UDim2.fromOffset(InitRailWidth + 12, 40),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		Window.ContainerHolder,
	})

	-- Horizontal Divider under the Titlebar
	local TitleBarDivider = New("Frame", {
		Name = "TitleBarDivider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	})

	local TopTabDivider = IsTopTabs and New("Frame", {
		Name = "TopTabDivider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 0, 40 + TopTabBarHeight),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	}) or nil

	-- Vertical Divider between Sidebar and Content (Left mode only)
	local SidebarDivider = not IsTopTabs and New("Frame", {
		Name = "SidebarDivider",
		Size = UDim2.new(0, 1, 1, -40),
		Position = UDim2.new(0, InitRailWidth, 0, 40),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	}) or nil

	local TopTabBackground = IsTopTabs and New("Frame", {
		Name = "TopTabBackground",
		Size = UDim2.new(1, 0, 0, TopTabBarHeight),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "SidebarBackground",
		},
	}) or nil
	Window.TopTabBackground = TopTabBackground

	local SidebarBackground = not IsTopTabs and New("Frame", {
		Name = "SidebarBackground",
		Size = UDim2.new(0, InitRailWidth, 1, -40),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "SidebarBackground",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("Frame", {
			Name = "SidebarBackgroundCoverTopLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
		New("Frame", {
			Name = "SidebarBackgroundCoverTopRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
		New("Frame", {
			Name = "SidebarBackgroundCoverBottomRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 1, -14),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
	}) or nil
	Window.SidebarBackground = SidebarBackground

	local ContentCoverChildren = {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("Frame", {
			Name = "ContentBackgroundCoverTopLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}),
		New("Frame", {
			Name = "ContentBackgroundCoverTopRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}),
	}
	if not IsTopTabs then
		table.insert(ContentCoverChildren, New("Frame", {
			Name = "ContentBackgroundCoverBottomLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 0, 1, -14),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}))
	end

	local ContentBackground = New("Frame", {
		Name = "ContentBackground",
		Size = IsTopTabs
			and UDim2.new(1, 0, 1, -(41 + TopTabBarHeight))
			or UDim2.new(1, -(InitRailWidth + 1), 1, -40),
		Position = IsTopTabs
			and UDim2.new(0, 0, 0, 41 + TopTabBarHeight)
			or UDim2.new(0, InitRailWidth + 1, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "ContentBackground",
		},
	}, ContentCoverChildren)
	Window.ContentBackground = ContentBackground

	Window.SidebarIndicator = not IsTopTabs and New("Frame", {
		Name = "SidebarIndicator",
		Size = UDim2.fromOffset(3, 16),
		Position = UDim2.fromOffset(SidebarCollapsed and 10 or 15, 52),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	}) or nil

	-- Fixed-size InnerFrame inside a ClipsDescendants BodyClip:
	-- When Window.Root smoothly unrolls/collapses its height during Minimize & Restore,
	-- InnerFrame keeps exact full size so ZERO text wraps, squishes, or jitters!
	local InnerChildren = {
		ContentBackground,
		TitleBarDivider,
		Window.ContainerCanvas,
		TabFrame,
		ResizeStartFrame,
	}
	if SidebarBackground then table.insert(InnerChildren, SidebarBackground) end
	if TopTabBackground then table.insert(InnerChildren, TopTabBackground) end
	if SidebarDivider then table.insert(InnerChildren, SidebarDivider) end
	if TopTabDivider then table.insert(InnerChildren, TopTabDivider) end
	if Window.SidebarIndicator then table.insert(InnerChildren, Window.SidebarIndicator) end

	local InnerFrame = New("Frame", {
		Name = "InnerFrame",
		Size = Window.Size,
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	}, InnerChildren)
	Window.InnerFrame = InnerFrame

	local BodyClip = New("Frame", {
		Name = "BodyClip",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		InnerFrame,
	})
	Window.BodyClip = BodyClip

	Window.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(Window.Size.X.Offset, 0),
		Position = UDim2.fromOffset(Window.Position.X.Offset, Window.Position.Y.Offset + 32),
		Parent = Config.Parent,
	}, {
		Window.AcrylicPaint.Frame,
		BodyClip,
	})

	-- Floating Hover Tooltip for Minimized/Icon-only Left Sidebar tabs
	local TooltipStroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1,
		Transparency = 1,
		ThemeTag = {
			Color = "TooltipBorder",
		},
	})

	local TooltipLabel = New("TextLabel", {
		Text = "",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 13,
		BackgroundTransparency = 1,
		TextTransparency = 1,
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		ZIndex = 66,
		ThemeTag = {
			TextColor3 = "TooltipText",
		},
	})

	local TabTooltip = New("Frame", {
		Name = "PluentTabTooltip",
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 65,
		Parent = Config.Parent,
		ThemeTag = {
			BackgroundColor3 = "TooltipBackground",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		TooltipStroke,
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
		}),
		TooltipLabel,
	})
	Window.TabTooltip = TabTooltip

	local TooltipToken = 0
	function Window:ShowTabTooltip(TargetFrame, Text)
		if not TargetFrame or not Text or Text == "" or Window.Minimized then
			return
		end
		TooltipToken = TooltipToken + 1
		TooltipLabel.Text = Text
		local absPos = TargetFrame.AbsolutePosition
		local absSize = TargetFrame.AbsoluteSize
		local startX = absPos.X + absSize.X + 6
		local targetX = absPos.X + absSize.X + 11
		local centerY = absPos.Y + absSize.Y / 2

		TabTooltip.Position = UDim2.fromOffset(startX, centerY)
		TabTooltip.Visible = true
		Creator.Tween(TabTooltip, {
			Position = UDim2.fromOffset(targetX, centerY),
			BackgroundTransparency = 0.04,
		}, Creator.Motion.Fast)
		Creator.Tween(TooltipLabel, { TextTransparency = 0 }, Creator.Motion.Fast)
		Creator.Tween(TooltipStroke, { Transparency = 0.45 }, Creator.Motion.Fast)
	end

	function Window:HideTabTooltip()
		TooltipToken = TooltipToken + 1
		local myToken = TooltipToken
		if not TabTooltip.Visible then
			return
		end
		Creator.Tween(TabTooltip, { BackgroundTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		Creator.Tween(TooltipLabel, { TextTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		Creator.Tween(TooltipStroke, { Transparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		task.delay(0.11, function()
			if myToken == TooltipToken then
				TabTooltip.Visible = false
			end
		end)
	end

	Window.TitleBar = require(script.Parent.TitleBar)({
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Parent = InnerFrame,
		Window = Window,
	})

	if require(Root).UseAcrylic then
		Window.AcrylicPaint.AddParent(Window.Root)
	end

	local SizeMotor = Flipper.GroupMotor.new({
		X = Window.Size.X.Offset,
		Y = Window.Size.Y.Offset,
	})

	local PosMotor = Flipper.GroupMotor.new({
		X = Window.Position.X.Offset,
		Y = Window.Position.Y.Offset,
	})

	local IsMinimizeAnimating = false

	SizeMotor:onStep(function(values)
		if IsMinimizeAnimating then return end
		local sz = UDim2.new(0, values.X, 0, values.Y)
		Window.Root.Size = sz
		InnerFrame.Size = sz
	end)

	PosMotor:onStep(function(values)
		if IsMinimizeAnimating then return end
		Window.Root.Position = UDim2.new(0, values.X, 0, values.Y)
	end)

	local ActiveRootTween = nil
	local function CancelRootTween()
		if ActiveRootTween then
			pcall(function() ActiveRootTween:Cancel() end)
			ActiveRootTween = nil
		end
	end

	local function GetAcrylicVisuals()
		local f = Window.AcrylicPaint and Window.AcrylicPaint.Frame
		if not f then return nil, nil, nil end
		return f:FindFirstChild("Shadow"), f:FindFirstChild("Background"), f:FindFirstChild("Border")
	end

	-- Silky curtain-unroll entrance animation (0.42s Exponential Out, zero text jitter!)
	do
		local shadow, bg, border = GetAcrylicVisuals()
		if Creator.IsReducedMotion() then
			Window.Root.Size = Window.Size
			Window.Root.Position = Window.Position
			InnerFrame.Size = Window.Size
		else
			IsMinimizeAnimating = true
			if shadow then shadow.ImageTransparency = 1 end
			local info = TweenInfo.new(0.42, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
			ActiveRootTween = TweenService:Create(Window.Root, info, {
				Size = Window.Size,
				Position = Window.Position,
			})
			ActiveRootTween:Play()
			if shadow then
				TweenService:Create(shadow, info, { ImageTransparency = 0.5 }):Play()
			end
			ActiveRootTween.Completed:Connect(function()
				IsMinimizeAnimating = false
			end)
		end
	end

	local OldSizeX
	local OldSizeY
	Window.Maximize = function(Value, NoPos, Instant)
		CancelRootTween()
		IsMinimizeAnimating = false
		Window.Maximized = Value
		Window.TitleBar.MaxButton.SetIcon(Value and "lucide:copy" or "lucide:square")

		if Value then
			OldSizeX = Window.Size.X.Offset
			OldSizeY = Window.Size.Y.Offset
		end
		local SizeX = Value and Camera.ViewportSize.X or OldSizeX
		local SizeY = Value and Camera.ViewportSize.Y or OldSizeY
		SizeMotor:setGoal({
			X = Flipper[Instant and "Instant" or "Spring"].new(SizeX, { frequency = 6 }),
			Y = Flipper[Instant and "Instant" or "Spring"].new(SizeY, { frequency = 6 }),
		})
		Window.Size = UDim2.fromOffset(SizeX, SizeY)

		if not NoPos then
			PosMotor:setGoal({
				X = Spring(Value and 0 or Window.Position.X.Offset, { frequency = 6 }),
				Y = Spring(Value and 0 or Window.Position.Y.Offset, { frequency = 6 }),
			})
		end
	end

	Creator.AddSignal(Window.TitleBar.Frame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			CancelRootTween()
			IsMinimizeAnimating = false
			Dragging = true
			MousePos = Input.Position
			StartPos = Window.Root.Position

			if Window.Maximized then
				StartPos = UDim2.fromOffset(
					Mouse.X - (Mouse.X * ((OldSizeX - 100) / Window.Root.AbsoluteSize.X)),
					Mouse.Y - (Mouse.Y * (OldSizeY / Window.Root.AbsoluteSize.Y))
				)
			end

			local DragConnection
			DragConnection = Input.Changed:Connect(function()
				if Input.UserInputState == Enum.UserInputState.End then
					Dragging = false
					if DragConnection then
						DragConnection:Disconnect()
					end
				end
			end)
		end
	end)

	Creator.AddSignal(Window.TitleBar.Frame.InputChanged, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseMovement
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			DragInput = Input
		end
	end)

	Creator.AddSignal(ResizeStartFrame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			CancelRootTween()
			IsMinimizeAnimating = false
			Resizing = true
			ResizePos = Input.Position
		end
	end)

	Creator.AddSignal(UserInputService.InputChanged, function(Input)
		if Input == DragInput and Dragging then
			local Delta = Input.Position - MousePos
			Window.Position = UDim2.fromOffset(StartPos.X.Offset + Delta.X, StartPos.Y.Offset + Delta.Y)
			PosMotor:setGoal({
				X = Instant(Window.Position.X.Offset),
				Y = Instant(Window.Position.Y.Offset),
			})

			if Window.Maximized then
				Window.Maximize(false, true, true)
			end
		end

		if
			(Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch)
			and Resizing
		then
			local Delta = Input.Position - ResizePos
			local StartSize = Window.Size

			local TargetSize = Vector3.new(StartSize.X.Offset, StartSize.Y.Offset, 0) + Vector3.new(1, 1, 0) * Delta
			local TargetSizeClamped =
				Vector2.new(math.clamp(TargetSize.X, 420, 2048), math.clamp(TargetSize.Y, 340, 2048))

			SizeMotor:setGoal({
				X = Flipper.Instant.new(TargetSizeClamped.X),
				Y = Flipper.Instant.new(TargetSizeClamped.Y),
			})
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(Input)
		if Resizing == true or Input.UserInputType == Enum.UserInputType.Touch then
			if Resizing then
				Resizing = false
				Window.Size = UDim2.fromOffset(SizeMotor:getValue().X, SizeMotor:getValue().Y)
				InnerFrame.Size = Window.Size
			end
		end
	end)

	if not IsTopTabs then
		Creator.AddSignal(Window.TabHolder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Window.TabHolder.CanvasSize = UDim2.new(0, 0, 0, Window.TabHolder.UIListLayout.AbsoluteContentSize.Y)
		end)
	end

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if Input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if UserInputService:GetFocusedTextBox() then return end

		if
			type(Library.MinimizeKeybind) == "table"
			and Library.MinimizeKeybind.Type == "Keybind"
		then
			if Input.KeyCode.Name == Library.MinimizeKeybind.Value then
				Window:Minimize()
			end
		elseif Input.KeyCode == Library.MinimizeKey then
			Window:Minimize()
		end
	end)

	-- Buttery-smooth curtain-unroll Minimize & Restore (fixed InnerFrame = ZERO text jitter, ZERO stutter!)
	local MinimizeToken = 0
	function Window:Minimize()
		Window.Minimized = not Window.Minimized
		MinimizeToken = MinimizeToken + 1
		local myToken = MinimizeToken

		Window:HideTabTooltip()
		CancelRootTween()

		local targetX = Window.Maximized and 0 or Window.Position.X.Offset
		local targetY = Window.Maximized and 0 or Window.Position.Y.Offset
		local targetW = Window.Size.X.Offset
		local targetH = Window.Size.Y.Offset
		local reduced = Creator.IsReducedMotion()
		local shadow, bg, border = GetAcrylicVisuals()
		local borderStroke = border and border:FindFirstChildOfClass("UIStroke")

		InnerFrame.Size = UDim2.fromOffset(targetW, targetH)

		if Window.Minimized then
			for _, drop in next, Library._OpenDropdowns or {} do
				if drop and drop.Opened and drop.Close then
					drop:Close()
				end
			end
			for _, frame in next, Library.OpenFrames do
				if frame and frame.Parent then
					frame.Visible = false
				end
			end

			if reduced then
				IsMinimizeAnimating = false
				Window.Root.Visible = false
			else
				IsMinimizeAnimating = true
				local closeInfo = TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
				local fadeInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

				ActiveRootTween = TweenService:Create(Window.Root, closeInfo, {
					Size = UDim2.fromOffset(targetW, 0),
					Position = UDim2.fromOffset(targetX, targetY + 34),
				})
				ActiveRootTween:Play()

				if shadow then TweenService:Create(shadow, fadeInfo, { ImageTransparency = 1 }):Play() end
				if borderStroke then TweenService:Create(borderStroke, fadeInfo, { Transparency = 1 }):Play() end

				ActiveRootTween.Completed:Connect(function()
					if myToken == MinimizeToken and Window.Minimized then
						Window.Root.Visible = false
						IsMinimizeAnimating = false
					end
				end)
			end
		else
			if reduced then
				IsMinimizeAnimating = false
				Window.Root.Position = UDim2.fromOffset(targetX, targetY)
				Window.Root.Size = UDim2.fromOffset(targetW, targetH)
				if shadow then shadow.ImageTransparency = 0.5 end
				if borderStroke then borderStroke.Transparency = 0.45 end
				Window.Root.Visible = true
			else
				IsMinimizeAnimating = true
				if not Window.Root.Visible then
					Window.Root.Position = UDim2.fromOffset(targetX, targetY + 34)
					Window.Root.Size = UDim2.fromOffset(targetW, 0)
					if shadow then shadow.ImageTransparency = 1 end
					if borderStroke then borderStroke.Transparency = 1 end
				end
				Window.Root.Visible = true

				local openInfo = TweenInfo.new(0.40, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
				local fadeInfo = TweenInfo.new(0.30, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

				ActiveRootTween = TweenService:Create(Window.Root, openInfo, {
					Size = UDim2.fromOffset(targetW, targetH),
					Position = UDim2.fromOffset(targetX, targetY),
				})
				ActiveRootTween:Play()

				if shadow then TweenService:Create(shadow, fadeInfo, { ImageTransparency = 0.5 }):Play() end
				if borderStroke then TweenService:Create(borderStroke, fadeInfo, { Transparency = 0.45 }):Play() end

				ActiveRootTween.Completed:Connect(function()
					if myToken == MinimizeToken and not Window.Minimized then
						IsMinimizeAnimating = false
						PosMotor:setGoal({ X = Instant(targetX), Y = Instant(targetY) })
						SizeMotor:setGoal({ X = Instant(targetW), Y = Instant(targetH) })
					end
				end)
			end
		end

		if not MinimizeNotif then
			MinimizeNotif = true
			local Key = Library.MinimizeKeybind and Library.MinimizeKeybind.Value or Library.MinimizeKey.Name
			Library:Notify({
				Title = "Interface",
				Content = "Press " .. Key .. " to toggle the interface.",
				Duration = 6,
			})
		end
	end

	function Window:Destroy()
		Library.Unloaded = true
		CancelRootTween()
		if require(Root).UseAcrylic and Window.AcrylicPaint and Window.AcrylicPaint.Model then
			pcall(function() Window.AcrylicPaint.Model:Destroy() end)
		end
		for _, frame in next, Library.OpenFrames do
			if frame and frame.Parent then
				pcall(function() frame:Destroy() end)
			end
		end
		table.clear(Library.OpenFrames)
		if Window.TabTooltip and Window.TabTooltip.Parent then
			pcall(function() Window.TabTooltip:Destroy() end)
		end
		if Window.Root then
			pcall(function() Window.Root:Destroy() end)
		end
		if Window.MinimizeGui then
			pcall(function() Window.MinimizeGui:Destroy() end)
		end
		Creator.Disconnect()
		if Library.GUI and Library.GUI.Parent then
			pcall(function() Library.GUI:Destroy() end)
		end
		Library.Window = nil
	end

	----------------------------------------------------------------
	-- MINIMIZE BUTTON
	----------------------------------------------------------------
	if Config.MinimizeButton then
		local RunService = game:GetService("RunService")
		local LocalPlayer = game:GetService("Players").LocalPlayer

		local COREGUI = nil
		if not RunService:IsStudio() then
			local ok, cg = pcall(game.GetService, game, "CoreGui")
			if ok and cg then
				COREGUI = cg
			end
		end

		local guiParent = COREGUI or LocalPlayer:WaitForChild("PlayerGui")

		local MINIMIZE_GUI_NAME = "zM_GUI"
		local MINIMIZE_BUTTON_NAME = "zM_BTN"

		local MinButtonImage = Config.MinimizeButtonImage or "rbxassetid://72031513619068"
		local MinButtonSize = Config.MinimizeButtonSize or 50

		local screenGui = guiParent:FindFirstChild(MINIMIZE_GUI_NAME)
		if not screenGui then
			screenGui = Instance.new("ScreenGui")
			screenGui.Name = MINIMIZE_GUI_NAME
			screenGui.ResetOnSpawn = false
			screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			screenGui.DisplayOrder = 999
			screenGui.Parent = guiParent
		elseif screenGui.Parent ~= guiParent then
			screenGui.Parent = guiParent
		end

		local frame = screenGui:FindFirstChild(MINIMIZE_BUTTON_NAME)
		if not frame then
			frame = Instance.new("ImageButton")
			frame.Name = MINIMIZE_BUTTON_NAME
			frame.Size = UDim2.new(0, MinButtonSize, 0, MinButtonSize)
			frame.Image = MinButtonImage
			frame.ScaleType = Enum.ScaleType.Stretch
			frame.BackgroundTransparency = 1
			frame.Parent = screenGui

			local uiCorner = Instance.new("UICorner")
			uiCorner.CornerRadius = UDim.new(0, 8)
			uiCorner.Parent = frame

			local uiStroke = Instance.new("UIStroke")
			uiStroke.Thickness = 1.8
			uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			uiStroke.Parent = frame
		end

		local framePosition = UDim2.new(0, 100, 0, 100)
		if getgenv and getgenv().MFP then
			framePosition = getgenv().MFP
		end
		frame.Position = framePosition

		if getgenv then
			getgenv().MG = screenGui
		end

		Window.MinimizeGui = screenGui

		local cachedStroke = frame:FindFirstChildOfClass("UIStroke")
		local function getAccentColor()
			return Creator.GetThemeProperty("Accent")
		end

		local function brighten(color, factor)
			local r = math.clamp(color.R + factor, 0, 1)
			local g = math.clamp(color.G + factor, 0, 1)
			local b = math.clamp(color.B + factor, 0, 1)
			return Color3.new(r, g, b)
		end

		local function setBorderColor(color)
			if cachedStroke then
				cachedStroke.Color = color
			end
		end

		setBorderColor(getAccentColor())

		Creator.AddThemeObject(cachedStroke, {
			Color = function(GetTheme)
				if not Window._minBtnHovering and not Window._minBtnDragging then
					cachedStroke.Color = GetTheme("Accent")
				end
			end,
		})

		local dragging = false
		local isHovering = false
		local dragStart = nil
		local startPos = nil
		local totalDragDistance = 0
		local DRAG_THRESHOLD = 5
		local LERP_SPEED = 0.5
		local targetPosition = frame.Position

		Window._minBtnHovering = false
		Window._minBtnDragging = false

		Creator.AddSignal(frame.MouseEnter, function()
			isHovering = true
			Window._minBtnHovering = true
			setBorderColor(brighten(getAccentColor(), 0.2))
		end)

		Creator.AddSignal(frame.MouseLeave, function()
			isHovering = false
			Window._minBtnHovering = false
			if not dragging then
				setBorderColor(getAccentColor())
			end
		end)

		Creator.AddSignal(frame.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				Window._minBtnDragging = true
				dragStart = Vector2.new(input.Position.X, input.Position.Y)
				startPos = frame.Position
				totalDragDistance = 0
				setBorderColor(brighten(getAccentColor(), 0.35))
			end
		end)

		Creator.AddSignal(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local currentPos = Vector2.new(input.Position.X, input.Position.Y)
				local delta = currentPos - dragStart
				totalDragDistance = delta.Magnitude

				targetPosition = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end)

		Creator.AddSignal(UserInputService.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging then
					dragging = false
					Window._minBtnDragging = false
					if totalDragDistance < DRAG_THRESHOLD then
						Window:Minimize()
					end

					local vpSize = Camera.ViewportSize
					local clampedX = math.clamp(targetPosition.X.Offset, 0, vpSize.X - MinButtonSize)
					local clampedY = math.clamp(targetPosition.Y.Offset, 0, vpSize.Y - MinButtonSize)
					framePosition = UDim2.new(0, clampedX, 0, clampedY)

					if getgenv then
						getgenv().MFP = framePosition
					end
					frame.Position = framePosition
					setBorderColor(isHovering and brighten(getAccentColor(), 0.2) or getAccentColor())
				end
			end
		end)

		Creator.AddSignal(RunService.RenderStepped, function()
			if dragging then
				local currentPos = frame.Position
				local newX = currentPos.X.Offset + (targetPosition.X.Offset - currentPos.X.Offset) * LERP_SPEED
				local newY = currentPos.Y.Offset + (targetPosition.Y.Offset - currentPos.Y.Offset) * LERP_SPEED

				frame.Position = UDim2.new(
					targetPosition.X.Scale,
					newX,
					targetPosition.Y.Scale,
					newY
				)
			end
		end)

		Creator.AddSignal(frame.AncestryChanged, function()
			if not frame:IsDescendantOf(game) then
				Window.MinimizeGui = nil
			end
		end)
	end

	local DialogModule = require(Components.Dialog):Init(Window)
	function Window:Dialog(Config)
		local Dialog = DialogModule:Create()
		Dialog.Title.Text = Config.Title

		local Content = New("TextLabel", {
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			Text = Config.Content,
			RichText = true,
			TextColor3 = Color3.fromRGB(240, 240, 240),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -48, 1, 0),
			Position = UDim2.fromOffset(24, 64),
			BackgroundTransparency = 1,
			Parent = Dialog.Root,
			ClipsDescendants = false,
			ThemeTag = {
				TextColor3 = "SubText",
			},
		})

		New("UISizeConstraint", {
			MinSize = Vector2.new(300, 165),
			MaxSize = Vector2.new(620, math.huge),
			Parent = Dialog.Root,
		})

		local dialogWidth = math.clamp(Content.TextBounds.X + 48, 300, math.max(300, Window.Size.X.Offset - 120))
		Content.Size = UDim2.new(0, dialogWidth - 48, 0, 0)
		Content.TextWrapped = true

		local dialogHeight = math.max(165, Content.TextBounds.Y + 150)
		Dialog.Root.Size = UDim2.fromOffset(dialogWidth, dialogHeight)
		Content.Size = UDim2.new(1, -48, 0, Content.TextBounds.Y)

		for _, Button in next, Config.Buttons do
			Dialog:Button(Button.Title, Button.Callback)
		end

		Dialog:Open()
	end

	function Window:Tag(Config)
		return self.TitleBar:AddTag(Config)
	end

	function Window:SetTitle(Text)
		self.TitleBar:SetTitle(Text)
	end

	function Window:SetSubtitle(Text)
		self.TitleBar:SetSubtitle(Text)
	end

	function Window:SetTitleColor(Color)
		self.TitleBar:SetTitleColor(Color)
	end

	function Window:SetSubtitleColor(Color)
		self.TitleBar:SetSubtitleColor(Color)
	end

	local TabModule = require(Components.Tab):Init(Window)

	-- Collapsible Left Sidebar API (icon-only mode with hover tooltips)
	function Window:SetSidebarCollapsed(Collapsed, InstantMove)
		if IsTopTabs then
			return
		end
		Collapsed = not not Collapsed
		Window.SidebarCollapsed = Collapsed
		Window.TabWidth = Collapsed and Window.CollapsedTabWidth or Window.ExpandedTabWidth
		Window:HideTabTooltip()

		local railW = GetSidebarTotalWidth(Window.TabWidth, Collapsed)
		local tabFramePos = UDim2.new(0, Collapsed and 8 or 12, 0, 52)
		local tabFrameSize = UDim2.new(0, Window.TabWidth, 1, -64)
		local railSize = UDim2.new(0, railW, 1, -40)
		local dividerPos = UDim2.new(0, railW, 0, 40)
		local contentSize = UDim2.new(1, -(railW + 1), 1, -40)
		local contentPos = UDim2.new(0, railW + 1, 0, 40)
		local canvasSize = UDim2.new(1, -(railW + 24), 1, -40)
		local canvasPos = UDim2.fromOffset(railW + 12, 40)

		if InstantMove or Creator.IsReducedMotion() then
			TabFrame.Position = tabFramePos
			TabFrame.Size = tabFrameSize
			if SidebarBackground then SidebarBackground.Size = railSize end
			if SidebarDivider then SidebarDivider.Position = dividerPos end
			ContentBackground.Size = contentSize
			ContentBackground.Position = contentPos
			Window.ContainerCanvas.Size = canvasSize
			Window.ContainerCanvas.Position = canvasPos
		else
			local ease = Creator.Motion.Smooth
			Creator.Tween(TabFrame, { Position = tabFramePos, Size = tabFrameSize }, ease)
			if SidebarBackground then Creator.Tween(SidebarBackground, { Size = railSize }, ease) end
			if SidebarDivider then Creator.Tween(SidebarDivider, { Position = dividerPos }, ease) end
			Creator.Tween(ContentBackground, { Size = contentSize, Position = contentPos }, ease)
			Creator.Tween(Window.ContainerCanvas, { Size = canvasSize, Position = canvasPos }, ease)
		end

		if Window.TitleBar and Window.TitleBar.UpdateSidebarToggleIcon then
			Window.TitleBar:UpdateSidebarToggleIcon(Collapsed)
		end

		TabModule:SetSidebarCollapsed(Collapsed)
	end

	function Window:ToggleSidebar()
		Window:SetSidebarCollapsed(not Window.SidebarCollapsed)
	end

	function Window:AddTab(TabConfig)
		local parentContainer = IsTopTabs and Window.TopTabButtonHolder or Window.TabHolder
		local Tab = TabModule:New(TabConfig.Title, TabConfig.Icon, parentContainer, TabConfig)
		if TabConfig.Badge then
			Tab:AddBadge(TabConfig.Badge)
		end
		return Tab
	end

	function Window:SelectTab(Tab, InstantSelect)
		TabModule:SelectTab(Tab, InstantSelect)
	end

	return Window
end
