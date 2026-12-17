local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local TabModule = {
	Window = nil,
	Tabs = {},
	Containers = {},
	PageTweens = {},
	SelectedTab = 0,
	TabCount = 0,
	SwitchToken = 0,
}

local function InitialOf(Name)
	if type(Name) ~= "string" or Name == "" then
		return "?"
	end
	local ok, afterFirst = pcall(utf8.offset, Name, 2)
	local first = (ok and afterFirst) and string.sub(Name, 1, afterFirst - 1) or string.sub(Name, 1, 1)
	return string.upper(first)
end

-- Preserves exact original hue when selected, boosts vibrancy in its own color on hover (never washes out to white!),
-- and supports always-colored or custom inactive/active tab icons.
local function ApplyLabelGlow(Label, IconFrame, InitialLabel, CustomTitleColor, CustomIconColor, State, Instant, Options)
	Options = Options or {}
	local AlwaysColorIcon = Options.AlwaysColorIcon == true
	local InactiveIconColor = Options.InactiveIconColor
	local ActiveIconColor = Options.ActiveIconColor
	local info = Creator.Motion.Fast

	if Label then
		if CustomTitleColor then
			local targetColor
			local targetTrans
			if State == "selected" then
				-- Exact original color at full opacity!
				targetColor = CustomTitleColor
				targetTrans = 0
			elseif State == "hover" then
				-- Brighter & slightly more vivid in its OWN hue (no white wash-out!)
				targetColor = Creator.BoostColor(CustomTitleColor, 1.12, 1.16)
				targetTrans = 0
			else
				-- Slightly calmer version of its own hue when unselected
				targetColor = Creator.BoostColor(CustomTitleColor, 0.92, 0.80)
				targetTrans = 0.16
			end
			if Instant then
				Label.TextColor3 = targetColor
				Label.TextTransparency = targetTrans
			else
				Creator.Tween(Label, { TextColor3 = targetColor, TextTransparency = targetTrans }, info)
			end
		else
			local tag = (State == "selected" or State == "hover") and "Text" or "SubText"
			if Creator.Registry[Label] then
				Creator.Registry[Label].Properties.TextColor3 = tag
			end
			local targetColor = Creator.GetThemeProperty(tag)
			if Instant then
				Label.TextColor3 = targetColor
				Label.TextTransparency = 0
			else
				Creator.Tween(Label, { TextColor3 = targetColor, TextTransparency = 0 }, info)
			end
		end
	end

	if InitialLabel then
		if CustomTitleColor then
			local targetColor = State == "selected" and CustomTitleColor
				or (State == "hover" and Creator.BoostColor(CustomTitleColor, 1.12, 1.16) or Creator.BoostColor(CustomTitleColor, 0.92, 0.80))
			InitialLabel.TextColor3 = targetColor
			InitialLabel.TextTransparency = State == "idle" and 0.16 or 0
		else
			local tag = State == "selected" and "Accent" or (State == "hover" and "Text" or "SubText")
			Creator.OverrideTag(InitialLabel, { TextColor3 = tag })
		end
	end

	if IconFrame then
		local resolvedIcon = CustomIconColor
		if State == "selected" and ActiveIconColor then
			resolvedIcon = ActiveIconColor
		elseif State == "idle" and InactiveIconColor then
			resolvedIcon = InactiveIconColor
		end

		if resolvedIcon then
			local targetColor
			local targetTrans
			if State == "selected" then
				targetColor = resolvedIcon
				targetTrans = 0
			elseif State == "hover" then
				targetColor = Creator.BoostColor(resolvedIcon, 1.12, 1.16)
				targetTrans = 0
			else
				targetColor = InactiveIconColor and resolvedIcon or Creator.BoostColor(resolvedIcon, 0.92, 0.82)
				targetTrans = InactiveIconColor and 0 or 0.18
			end
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = nil
			end
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = targetTrans
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, info)
			end
		elseif AlwaysColorIcon then
			-- Window-wide or per-tab colored icons even when unselected (uses theme Accent!)
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = "Accent"
			end
			local accent = Creator.GetThemeProperty("Accent")
			local targetColor = State == "selected" and accent
				or (State == "hover" and Creator.BoostColor(accent, 1.10, 1.15) or Creator.BoostColor(accent, 0.92, 0.84))
			local targetTrans = State == "idle" and 0.22 or 0
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = targetTrans
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, info)
			end
		else
			local tag = State == "selected" and "Accent" or (State == "hover" and "Text" or "SubText")
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = tag
			end
			local targetColor = Creator.GetThemeProperty(tag)
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = 0
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = 0 }, info)
			end
		end
	end
end

function TabModule:Init(Window)
	TabModule.Window = Window
	TabModule.Tabs = {}
	TabModule.Containers = {}
	TabModule.PageTweens = {}
	TabModule.SelectedTab = 0
	TabModule.TabCount = 0
	TabModule.SwitchToken = 0

	if Window.TabPosition == "Top" and Window.TopTabListLayout then
		Creator.AddSignal(Window.TopTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			TabModule:_UpdateTopTabPill(true)
		end)
		Creator.AddSignal(Window.TabHolder:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateTopTabPill(true)
		end)
	end

	return TabModule
end

function TabModule:_CancelPageTween(Page)
	local tw = TabModule.PageTweens[Page]
	if tw then
		pcall(function() tw:Cancel() end)
		TabModule.PageTweens[Page] = nil
	end
end

function TabModule:_UpdateTopTabPill(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition ~= "Top" then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.TopTabButtonHolder or not Window.TopTabPill then
		return
	end

	local btn = SelectedTab.Frame
	local relX = btn.AbsolutePosition.X - Window.TopTabButtonHolder.AbsolutePosition.X
	local width = btn.AbsoluteSize.X
	if width <= 0 then
		return
	end

	local pillProps = {
		Position = UDim2.fromOffset(relX, 6),
		Size = UDim2.fromOffset(width, 32),
		BackgroundTransparency = 0,
	}

	if Instant or Creator.IsReducedMotion() then
		Window.TopTabPill.Position = pillProps.Position
		Window.TopTabPill.Size = pillProps.Size
		Window.TopTabPill.BackgroundTransparency = 0
	else
		Creator.Tween(Window.TopTabPill, pillProps, TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
	end
end

function TabModule:_UpdateSidebarIndicator(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" or not Window.SidebarIndicator then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.InnerFrame then
		return
	end

	local tabFrame = SelectedTab.Frame
	local relY = tabFrame.AbsolutePosition.Y - Window.InnerFrame.AbsolutePosition.Y + tabFrame.AbsoluteSize.Y / 2
	local targetX = Window.SidebarCollapsed and 10 or 15
	local targetColor = SelectedTab.CustomIconColor or SelectedTab.CustomTitleColor or Creator.GetThemeProperty("Accent")

	if Creator.Registry[Window.SidebarIndicator] then
		Creator.Registry[Window.SidebarIndicator].Properties.BackgroundColor3 = (SelectedTab.CustomIconColor or SelectedTab.CustomTitleColor) and nil or "Accent"
	end

	local props = {
		Position = UDim2.fromOffset(targetX, relY),
		BackgroundTransparency = 0,
		BackgroundColor3 = targetColor,
	}

	if Instant or Creator.IsReducedMotion() then
		Window.SidebarIndicator.Position = props.Position
		Window.SidebarIndicator.BackgroundTransparency = 0
		Window.SidebarIndicator.BackgroundColor3 = targetColor
	else
		Creator.Tween(Window.SidebarIndicator, props, TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
	end
end

function TabModule:SetSidebarCollapsed(Collapsed)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" then
		return
	end

	for _, Tab in ipairs(TabModule.Tabs) do
		if Tab._ApplyCollapsedState then
			Tab:_ApplyCollapsedState(Collapsed)
		end
	end

	task.defer(function()
		TabModule:_UpdateSidebarIndicator(false)
	end)
end

function TabModule:New(Title, Icon, Parent, TabConfig)
	TabConfig = TabConfig or {}
	local Library = require(Root)
	local Window = TabModule.Window
	local Elements = Library.Elements

	TabModule.TabCount = TabModule.TabCount + 1
	local TabIndex = TabModule.TabCount

	local IsTopMode = Window.TabPosition == "Top"
	local IsIconOnly = (not IsTopMode) and (Window.SidebarCollapsed or Window.TabStyle == "Icons")

	local ResolvedTitleColor = Creator.ResolveColor(TabConfig.TitleColor)
	-- If TitleColor is set and IconColor isn't explicitly false, inherit TitleColor so icon matches the tab color!
	local ResolvedIconColor = Creator.ResolveColor(TabConfig.IconColor)
		or (TabConfig.IconColor ~= false and ResolvedTitleColor or nil)

	local Tab = {
		Selected = false,
		Index = TabIndex,
		Name = Title,
		Type = "Tab",
		CustomTitleColor = ResolvedTitleColor,
		CustomIconColor = ResolvedIconColor,
		InactiveIconColor = Creator.ResolveColor(TabConfig.InactiveIconColor),
		ActiveIconColor = Creator.ResolveColor(TabConfig.ActiveIconColor),
		AlwaysColorIcon = (TabConfig.AlwaysColorIcon ~= nil) and (TabConfig.AlwaysColorIcon == true) or (Window.ColoredTabIcons == true),
		CustomHeaderColor = Creator.ResolveColor(TabConfig.HeaderColor or TabConfig.TitleColor),
		SubTabs = {},
		SubTabOrder = {},
		SelectedSubTab = nil,
		HasSubTabs = false,
	}

	local function GetTabGlowOpts(tabObj)
		return {
			AlwaysColorIcon = tabObj.AlwaysColorIcon,
			InactiveIconColor = tabObj.InactiveIconColor,
			ActiveIconColor = tabObj.ActiveIconColor,
		}
	end

	local IconFrame = nil
	if Icon then
		local IconObject = Icons.Image({
			Icon = Icon,
			Size = UDim2.fromOffset(IsTopMode and 15 or 16, IsTopMode and 15 or 16),
			Colors = { Tab.CustomIconColor or "SubText" },
		})
		if IconObject and IconObject.IconFrame and IconObject.IconFrame.Image ~= "" then
			IconFrame = IconObject.IconFrame
			IconFrame.Name = "IconFrame"
			IconFrame.ZIndex = 3
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

	-- Fallback 1-letter initial when sidebar is collapsed and a tab has no icon
	local InitialLabel = (not IsTopMode and not IconFrame) and New("TextLabel", {
		Name = "InitialLabel",
		Text = InitialOf(Title),
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 14,
		Size = UDim2.fromOffset(22, 22),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = IsIconOnly,
		ZIndex = 3,
		ThemeTag = not Tab.CustomTitleColor and {
			TextColor3 = "SubText",
		} or nil,
		TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
	}) or nil

	local LabelOffset = IconFrame and 38 or 14
	local LabelRightPadding = 10
	local TextLabel

	if IsTopMode then
		TextLabel = New("TextLabel", {
			Text = Title,
			RichText = true,
			TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
			TextTransparency = Tab.CustomTitleColor and 0.28 or 0,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 3,
			ThemeTag = not Tab.CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local TopBtnChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			TextLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(TopBtnChildren, IconFrame)
		end

		Tab.Frame = New("TextButton", {
			Name = "TopTab_" .. tostring(Title),
			Size = UDim2.new(0, 0, 0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, TopBtnChildren)
	else
		if IconFrame then
			IconFrame.AnchorPoint = IsIconOnly and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = IsIconOnly and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 14, 0.5, 0)
		end

		TextLabel = New("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, LabelOffset, 0.5, 0),
			Text = Title,
			RichText = true,
			TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
			TextTransparency = Tab.CustomTitleColor and 0.28 or 0,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 15,
			TextXAlignment = "Left",
			TextYAlignment = "Center",
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0),
			BackgroundTransparency = 1,
			Visible = not IsIconOnly,
			ZIndex = 3,
			ThemeTag = not Tab.CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local LeftChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			TextLabel,
		}
		if IconFrame then table.insert(LeftChildren, IconFrame) end
		if InitialLabel then table.insert(LeftChildren, InitialLabel) end

		Tab.Frame = New("TextButton", {
			Name = "Tab_" .. tostring(Title),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			Parent = Parent,
			ThemeTag = {
				BackgroundColor3 = "SelectedTabBackground",
			},
		}, LeftChildren)
	end

	Tab.TextLabel = TextLabel
	Tab.IconFrame = IconFrame
	Tab.InitialLabel = InitialLabel
	Tab.Hovered = false

	local function UpdateTextLabelSize()
		if IsTopMode or not TextLabel then return end
		if Tab.Badge and Tab.Badge.Frame and Tab.Badge.Frame.Visible then
			local BadgeWidth = Tab.Badge.Frame.AbsoluteSize.X
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding - BadgeWidth - 6, 1, 0)
		else
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0)
		end
	end

	function Tab:_ApplyCollapsedState(Collapsed)
		if IsTopMode then return end
		if TextLabel then
			TextLabel.Visible = not Collapsed
		end
		if Tab.Badge and Tab.Badge.Frame then
			Tab.Badge.Frame.Visible = not Collapsed
		end
		if IconFrame then
			IconFrame.AnchorPoint = Collapsed and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = Collapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 14, 0.5, 0)
		end
		if InitialLabel then
			InitialLabel.Visible = Collapsed
		end
		UpdateTextLabelSize()
	end

	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ClipsDescendants = true,
		Parent = Window.ContainerHolder,
	})

	local ContainerLayout = New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local TabTitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 22,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		LayoutOrder = -10000,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})
	if Tab.CustomHeaderColor then
		Creator.ApplyCustomColor(TabTitleLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
	end
	Tab.HeaderLabel = TabTitleLabel

	Tab.ContainerFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -16),
		Position = UDim2.fromOffset(0, 8),
		BackgroundTransparency = 1,
		Parent = Tab.PageFrame,
		Visible = true,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 0.85,
		ScrollBarThickness = 3,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		ContainerLayout,
		TabTitleLabel,
		New("UIPadding", {
			PaddingRight = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 2),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 12),
		}),
	})

	Creator.AddSignal(ContainerLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Tab.ContainerFrame.CanvasSize = UDim2.new(0, 0, 0, ContainerLayout.AbsoluteContentSize.Y + 24)
	end)

	Tab.Motor, Tab.SetTransparency = Creator.SpringMotor(1, Tab.Frame, "BackgroundTransparency")

	Creator.AddSignal(Tab.Frame.MouseEnter, function()
		Tab.Hovered = true
		if not Tab.Selected then
			Tab.SetTransparency(0.93)
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "hover", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and (Window.SidebarCollapsed or Window.TabStyle == "Icons") then
			Window:ShowTabTooltip(Tab.Frame, Title)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseLeave, function()
		Tab.Hovered = false
		if not Tab.Selected then
			Tab.SetTransparency(1)
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode then
			Window:HideTabTooltip()
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Down, function()
		if not Tab.Selected then
			Tab.SetTransparency(0.88)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Up, function()
		if not Tab.Selected then
			Tab.SetTransparency(Tab.Hovered and 0.93 or 1)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Click, function()
		TabModule:SelectTab(TabIndex)
	end)

	if IsTopMode then
		Creator.AddSignal(Tab.Frame:GetPropertyChangedSignal("AbsoluteSize"), function()
			if Tab.Selected then
				TabModule:_UpdateTopTabPill(true)
			end
		end)
	end

	TabModule.Containers[TabIndex] = Tab.PageFrame
	TabModule.Tabs[TabIndex] = Tab

	Tab.Container = Tab.ContainerFrame
	Tab.ScrollFrame = Tab.Container

	function Tab:SetTitleColor(Color)
		Tab.CustomTitleColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

	function Tab:SetHeaderColor(Color)
		Tab.CustomHeaderColor = Creator.ResolveColor(Color)
		if Tab.HeaderLabel then
			Creator.ApplyCustomColor(Tab.HeaderLabel, "TextColor3", Color, "Text")
		end
		if Tab.SubTabHeaderLabel then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Color, "Text")
		end
	end

	function Tab:SetIconColor(Color)
		Tab.CustomIconColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

	-- Apply initial idle visual state cleanly (so colored/always-colored icons render immediately before any click!)
	ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", true, GetTabGlowOpts(Tab))

	function Tab:AddRow(Config)
		local Row = require(Components.Row)(Tab.Container, Tab.ScrollFrame, Config, Tab.AccentColor)
		setmetatable(Row, Elements)
		return Row
	end

	function Tab:AddSection(Config)
		if type(Config) == "string" then
			Config = { Title = Config }
		end

		local SectionFrame = require(Components.Section)(Config.Title, Tab.Container, Config.Justify, Config)
		local Section = {
			Type = "Section",
			Container = SectionFrame.Container,
			ScrollFrame = Tab.Container,
			Root = SectionFrame.Root,
			TitleLabel = SectionFrame.TitleLabel,
			AccentColor = SectionFrame.AccentColor,
			SetTitle = SectionFrame.SetTitle,
			SetTitleColor = SectionFrame.SetTitleColor,
			SetAccent = SectionFrame.SetAccent,
			Destroy = SectionFrame.Destroy,
		}
		Creator.AttachOrderMethods(Section, SectionFrame.Root)

		function Section:AddRow(RowConfig)
			local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig, Section.AccentColor)
			setmetatable(Row, Elements)
			return Row
		end

		setmetatable(Section, Elements)
		return Section
	end

	----------------------------------------------------------------
	-- SUBTABS (Borderless Segmented Pill Bar — Non-Overlapping Horizontal Push!)
	----------------------------------------------------------------
	local SubTabTweens = {}
	local function CancelSubTween(Frame)
		local tw = SubTabTweens[Frame]
		if tw then
			pcall(function() tw:Cancel() end)
			SubTabTweens[Frame] = nil
		end
	end

	local function EnsureSubTabShell()
		if Tab.HasSubTabs then
			return
		end
		Tab.HasSubTabs = true
		Tab.ContainerFrame.Visible = false

		Tab.SubTabHeaderLabel = New("TextLabel", {
			Name = "TabFixedHeader",
			RichText = true,
			Text = Title,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 21,
			TextXAlignment = "Left",
			TextYAlignment = "Center",
			Size = UDim2.new(1, -10, 0, 26),
			Position = UDim2.fromOffset(2, 10),
			BackgroundTransparency = 1,
			Parent = Tab.PageFrame,
			ThemeTag = {
				TextColor3 = "Text",
			},
		})
		if Tab.CustomHeaderColor then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
		end

		Tab.SubTabPill = New("Frame", {
			Name = "ActivePill",
			Size = UDim2.fromOffset(0, 30),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 0,
			ZIndex = 1,
			ThemeTag = {
				BackgroundColor3 = "SubTabActive",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})

		Tab.SubTabListLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		})

		Tab.SubTabButtonHolder = New("Frame", {
			Name = "Buttons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
			}),
			Tab.SubTabListLayout,
		})

		Tab.SubTabScroll = New("ScrollingFrame", {
			Name = "SubTabScroll",
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.fromOffset(3, 3),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ClipsDescendants = true,
		}, {
			Tab.SubTabPill,
			Tab.SubTabButtonHolder,
		})

		Tab.SubTabBarFrame = New("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, -10, 0, 40),
			Position = UDim2.fromOffset(2, 42),
			BackgroundTransparency = 0.04,
			ClipsDescendants = false,
			Parent = Tab.PageFrame,
			ThemeTag = {
				BackgroundColor3 = "SubTabBackground",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 11) }),
			Tab.SubTabScroll,
		})

		Creator.AddSignal(Tab.SubTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)
		Creator.AddSignal(Tab.SubTabBarFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)

		Tab.SubTabContentHolder = New("Frame", {
			Name = "SubTabContentHolder",
			Size = UDim2.new(1, 0, 1, -92),
			Position = UDim2.fromOffset(0, 90),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = Tab.PageFrame,
		})
	end

	function Tab:_UpdateSubTabPill(Instant)
		local Active = Tab.SelectedSubTab
		if not Active or not Tab.SubTabPill or not Active.Button then
			return
		end
		local btn = Active.Button
		local relX = btn.AbsolutePosition.X - Tab.SubTabButtonHolder.AbsolutePosition.X
		local width = btn.AbsoluteSize.X
		if width <= 0 then
			return
		end

		local pillTargetColor = Active.PillColor or Creator.GetThemeProperty("SubTabActive")
		if Creator.Registry[Tab.SubTabPill] then
			Creator.Registry[Tab.SubTabPill].Properties.BackgroundColor3 = Active.PillColor and nil or "SubTabActive"
		end

		if Instant or Creator.IsReducedMotion() then
			Tab.SubTabPill.Position = UDim2.fromOffset(relX, 2)
			Tab.SubTabPill.Size = UDim2.fromOffset(width, 30)
			Tab.SubTabPill.BackgroundColor3 = pillTargetColor
		else
			Creator.Tween(Tab.SubTabPill, {
				Position = UDim2.fromOffset(relX, 2),
				Size = UDim2.fromOffset(width, 30),
				BackgroundColor3 = pillTargetColor,
			}, TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
		end
	end

	local SubTabSwitchToken = 0
	function Tab:SelectSubTab(Target, Instant)
		if not Tab.HasSubTabs then
			return
		end

		local SubTabObj = nil
		if type(Target) == "number" then
			SubTabObj = Tab.SubTabOrder[Target]
		elseif type(Target) == "string" then
			SubTabObj = Tab.SubTabs[Target]
		elseif type(Target) == "table" then
			SubTabObj = Target
		end

		if not SubTabObj then
			return
		end
		if Tab.SelectedSubTab == SubTabObj and not Instant then
			return
		end

		SubTabSwitchToken = SubTabSwitchToken + 1
		local myToken = SubTabSwitchToken

		local prevSub = Tab.SelectedSubTab
		local prevIndex = prevSub and prevSub.Index or 0
		Tab.SelectedSubTab = SubTabObj

		local dir = (SubTabObj.Index >= prevIndex) and 1 or -1
		local reduced = Instant or Creator.IsReducedMotion() or prevIndex == 0 or not prevSub
		local slideInfo = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			if other.Button then
				other.Button.BackgroundTransparency = 1
			end
			if other.Label then
				other.Label.FontFace = Creator.Font(isActive and Enum.FontWeight.Bold or Enum.FontWeight.SemiBold)
			end
			ApplyLabelGlow(other.Label, other.IconFrame, nil, other.CustomTitleColor, other.CustomIconColor, isActive and "selected" or "idle", Instant, {
				AlwaysColorIcon = other.AlwaysColorIcon,
				InactiveIconColor = other.InactiveIconColor,
				ActiveIconColor = other.ActiveIconColor,
			})

			CancelSubTween(other.ContainerFrame)
			if isActive then
				other.ContainerFrame.Visible = true
				if not reduced then
					-- Edge-to-edge non-overlapping horizontal push: [1*dir -> 0]
					other.ContainerFrame.Position = UDim2.fromScale(dir, 0)
					SubTabTweens[other.ContainerFrame] = Creator.Tween(other.ContainerFrame, {
						Position = UDim2.fromScale(0, 0),
					}, slideInfo)
				else
					other.ContainerFrame.Position = UDim2.fromScale(0, 0)
				end
			elseif other == prevSub and not reduced then
				-- Old page slides completely out edge-to-edge: [0 -> -1*dir]
				other.ContainerFrame.Position = UDim2.fromScale(0, 0)
				local exitTw = Creator.Tween(other.ContainerFrame, {
					Position = UDim2.fromScale(-dir, 0),
				}, slideInfo)
				SubTabTweens[other.ContainerFrame] = exitTw
				if exitTw then
					exitTw.Completed:Connect(function()
						if Tab.SelectedSubTab ~= other then
							other.ContainerFrame.Visible = false
							other.ContainerFrame.Position = UDim2.fromScale(0, 0)
						end
					end)
				end
			else
				other.ContainerFrame.Visible = false
				other.ContainerFrame.Position = UDim2.fromScale(0, 0)
			end
		end

		task.delay(0.38, function()
			if myToken == SubTabSwitchToken then
				for _, other in ipairs(Tab.SubTabOrder) do
					other.ContainerFrame.Visible = (other == Tab.SelectedSubTab)
					if other == Tab.SelectedSubTab then
						other.ContainerFrame.Position = UDim2.fromScale(0, 0)
					end
				end
			end
		end)

		task.defer(function()
			Tab:_UpdateSubTabPill(Instant)
		end)
	end

	function Tab:AddSubTab(SubConfig)
		if type(SubConfig) == "string" then
			SubConfig = { Title = SubConfig }
		end
		SubConfig = SubConfig or {}
		local SubTitle = SubConfig.Title or ("SubTab " .. tostring(#Tab.SubTabOrder + 1))

		EnsureSubTabShell()

		local SubIndex = #Tab.SubTabOrder + 1
		local CustomTitleColor = Creator.ResolveColor(SubConfig.TitleColor)
		local CustomIconColor = Creator.ResolveColor(SubConfig.IconColor)
			or (SubConfig.IconColor ~= false and CustomTitleColor or nil)
		local InactiveIconColor = Creator.ResolveColor(SubConfig.InactiveIconColor)
		local ActiveIconColor = Creator.ResolveColor(SubConfig.ActiveIconColor)
		local AlwaysColorIcon = (SubConfig.AlwaysColorIcon ~= nil) and (SubConfig.AlwaysColorIcon == true) or (Window.ColoredTabIcons == true)
		local SubAccent = Creator.ResolveColor(SubConfig.Accent or SubConfig.AccentColor)
		local PillColor = Creator.ResolveColor(SubConfig.PillColor or SubConfig.BackgroundColor or SubConfig.Color)

		local SubIconFrame = nil
		if SubConfig.Icon then
			local SubIconObj = Icons.Image({
				Icon = SubConfig.Icon,
				Size = UDim2.fromOffset(14, 14),
				Colors = { CustomIconColor or "SubText" },
			})
			SubIconFrame = SubIconObj.IconFrame
			SubIconFrame.LayoutOrder = 1
		end

		local SubLabel = New("TextLabel", {
			RichText = true,
			Text = SubTitle,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextColor3 = CustomTitleColor or Color3.fromRGB(174, 174, 184),
			TextTransparency = CustomTitleColor and 0.28 or 0,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ThemeTag = not CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local ButtonChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			SubLabel,
		}
		if SubIconFrame then
			table.insert(ButtonChildren, SubIconFrame)
		end

		local SubButton = New("TextButton", {
			Name = "SubTab_" .. SubTitle,
			Size = UDim2.new(0, 0, 0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = SubIndex,
			ZIndex = 3,
			Parent = Tab.SubTabButtonHolder,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, ButtonChildren)

		local SubLayout = New("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})

		local SubContainerFrame = New("ScrollingFrame", {
			Name = "SubTabContent_" .. SubTitle,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
			BackgroundTransparency = 1,
			Parent = Tab.SubTabContentHolder,
			Visible = false,
			BottomImage = "rbxassetid://6889812791",
			MidImage = "rbxassetid://6889812721",
			TopImage = "rbxassetid://6276641225",
			ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
			ScrollBarImageTransparency = 0.85,
			ScrollBarThickness = 3,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, {
			SubLayout,
			New("UIPadding", {
				PaddingRight = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 2),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 12),
			}),
		})

		Creator.AddSignal(SubLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			SubContainerFrame.CanvasSize = UDim2.new(0, 0, 0, SubLayout.AbsoluteContentSize.Y + 20)
		end)

		local SubTab = {
			Name = SubTitle,
			Index = SubIndex,
			Type = "SubTab",
			Selected = false,
			Hovered = false,
			Button = SubButton,
			Label = SubLabel,
			IconFrame = SubIconFrame,
			CustomTitleColor = CustomTitleColor,
			CustomIconColor = CustomIconColor,
			InactiveIconColor = InactiveIconColor,
			ActiveIconColor = ActiveIconColor,
			AlwaysColorIcon = AlwaysColorIcon,
			AccentColor = SubAccent,
			PillColor = PillColor,
			ContainerFrame = SubContainerFrame,
			Container = SubContainerFrame,
			ScrollFrame = SubContainerFrame,
		}

		local function GetSubGlowOpts()
			return {
				AlwaysColorIcon = SubTab.AlwaysColorIcon,
				InactiveIconColor = SubTab.InactiveIconColor,
				ActiveIconColor = SubTab.ActiveIconColor,
			}
		end

		function SubTab:SetTitle(NewText)
			SubTab.Name = NewText
			SubLabel.Text = NewText
			task.defer(function()
				if SubTab.Selected then
					Tab:_UpdateSubTabPill(false)
				end
			end)
		end

		function SubTab:SetTitleColor(Color)
			SubTab.CustomTitleColor = Creator.ResolveColor(Color)
			ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, SubTab.Selected and "selected" or (SubTab.Hovered and "hover" or "idle"), true, GetSubGlowOpts())
		end

		function SubTab:SetIconColor(Color)
			SubTab.CustomIconColor = Creator.ResolveColor(Color)
			ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, SubTab.Selected and "selected" or (SubTab.Hovered and "hover" or "idle"), true, GetSubGlowOpts())
		end

		function SubTab:SetPillColor(Color)
			SubTab.PillColor = Creator.ResolveColor(Color)
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(false)
			end
		end

		function SubTab:AddRow(RowConfig)
			local Row = require(Components.Row)(SubTab.Container, SubTab.ScrollFrame, RowConfig, SubTab.AccentColor)
			setmetatable(Row, Elements)
			return Row
		end

		function SubTab:AddSection(Config)
			if type(Config) == "string" then
				Config = { Title = Config }
			end

			local SectionFrame = require(Components.Section)(Config.Title, SubTab.Container, Config.Justify, Config)
			local Section = {
				Type = "Section",
				Container = SectionFrame.Container,
				ScrollFrame = SubTab.Container,
				Root = SectionFrame.Root,
				TitleLabel = SectionFrame.TitleLabel,
				AccentColor = SectionFrame.AccentColor,
				SetTitle = SectionFrame.SetTitle,
				SetTitleColor = SectionFrame.SetTitleColor,
				SetAccent = SectionFrame.SetAccent,
				Destroy = SectionFrame.Destroy,
			}
			Creator.AttachOrderMethods(Section, SectionFrame.Root)

			function Section:AddRow(RowConfig)
				local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig, Section.AccentColor)
				setmetatable(Row, Elements)
				return Row
			end

			setmetatable(Section, Elements)
			return Section
		end

		Creator.AddSignal(SubButton.MouseEnter, function()
			SubTab.Hovered = true
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "hover", false, GetSubGlowOpts())
			end
		end)

		Creator.AddSignal(SubButton.MouseLeave, function()
			SubTab.Hovered = false
			SubButton.BackgroundTransparency = 1
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", false, GetSubGlowOpts())
			end
		end)

		ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", true, GetSubGlowOpts())

		Creator.AddSignal(SubButton.MouseButton1Click, function()
			SubButton.BackgroundTransparency = 1
			Tab:SelectSubTab(SubTab)
		end)

		Creator.AddSignal(SubButton:GetPropertyChangedSignal("AbsoluteSize"), function()
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(true)
			end
		end)

		setmetatable(SubTab, Elements)
		Tab.SubTabs[SubTitle] = SubTab
		table.insert(Tab.SubTabOrder, SubTab)

		if SubIndex == 1 then
			Tab:SelectSubTab(SubTab, true)
		end

		return SubTab
	end

	function Tab:AddSubTabBar(BarConfig)
		BarConfig = BarConfig or {}
		local List = BarConfig.SubTabs or BarConfig
		local Map = {}

		for _, Entry in ipairs(List) do
			local SubObj = Tab:AddSubTab(Entry)
			Map[SubObj.Name] = SubObj
		end

		if BarConfig.Default and Map[BarConfig.Default] then
			Tab:SelectSubTab(Map[BarConfig.Default], true)
		elseif #Tab.SubTabOrder > 0 then
			Tab:SelectSubTab(1, true)
		end

		return Map
	end

	function Tab:AddBadge(Config)
		if self.Badge then
			self.Badge:Destroy()
		end

		Config = Config or {}

		local BgColor = Config.Color
		local TextColor = Config.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"

		if not UseTheme and not TextColor then
			if IsGradient then
				local Total = 0
				local Keypoints = BgColor.Keypoints
				for _, Keypoint in ipairs(Keypoints) do
					local C = Keypoint.Value
					Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
				end
				TextColor = (Total / #Keypoints) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
			else
				TextColor = Creator.GetLuminance(BgColor) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
			end
		end

		local Children = {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
			}),
			New("UIListLayout", {
				Padding = UDim.new(0, 3),
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		}

		if IsGradient then
			table.insert(Children, New("UIGradient", {
				Color = BgColor,
				Rotation = Config.Rotation or 0,
			}))
		end

		if Config.Icon then
			local IconObject = Icons.Image({
				Icon = Config.Icon,
				Size = UDim2.fromOffset(10, 10),
				Colors = { TextColor or (UseTheme and "Accent") or Color3.fromRGB(255, 255, 255) },
			})
			table.insert(Children, IconObject.IconFrame)
		end

		local LabelColor, LabelThemeTag
		if TextColor then
			LabelColor = TextColor
			LabelThemeTag = nil
		elseif UseTheme then
			LabelColor = Creator.GetThemeProperty("Accent")
			LabelThemeTag = { TextColor3 = "Accent" }
		else
			LabelColor = Color3.fromRGB(255, 255, 255)
			LabelThemeTag = nil
		end

		table.insert(Children, New("TextLabel", {
			Text = Config.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 11,
			TextColor3 = LabelColor,
			ThemeTag = LabelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
		}))

		local TagProps = {
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			Parent = self.Frame,
			Visible = not IsIconOnly,
		}
		if IsTopMode then
			TagProps.LayoutOrder = 3
		else
			TagProps.AnchorPoint = Vector2.new(1, 0.5)
			TagProps.Position = UDim2.new(1, -8, 0.5, 0)
		end

		if UseTheme then
			TagProps.BackgroundColor3 = Creator.GetThemeProperty("Accent")
			TagProps.BackgroundTransparency = 0.85
			TagProps.ThemeTag = { BackgroundColor3 = "Accent" }
		else
			TagProps.BackgroundColor3 = IsGradient and Color3.fromRGB(255, 255, 255) or BgColor
			TagProps.BackgroundTransparency = Config.BackgroundTransparency or 0
		end

		local TagFrame = New("Frame", TagProps, Children)
		local Tag = { Frame = TagFrame }

		function Tag:Destroy()
			TagFrame:Destroy()
			if Tab.Badge == Tag then
				Tab.Badge = nil
			end
			UpdateTextLabelSize()
		end

		function Tag:SetTitle(Text)
			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.Text = Text
			end
		end

		function Tag:SetColor(ColorData)
			local TargetColor = typeof(ColorData) == "table" and ColorData.Color or ColorData
			if not TargetColor then return end
			local IsColorSequence = typeof(TargetColor) == "ColorSequence"
			local Gradient = TagFrame:FindFirstChildOfClass("UIGradient")
			local ComputedTextColor = Color3.fromRGB(255, 255, 255)

			if IsColorSequence then
				local Total = 0
				for _, kp in ipairs(TargetColor.Keypoints) do
					Total = Total + Creator.GetLuminance(kp.Value)
				end
				ComputedTextColor = (Total / #TargetColor.Keypoints) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
				if not Gradient then Gradient = New("UIGradient", { Parent = TagFrame }) end
				Gradient.Enabled = true
				Gradient.Color = TargetColor
				Gradient.Rotation = (typeof(ColorData) == "table" and ColorData.Rotation) or 0
				TagFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			else
				if Gradient then Gradient.Enabled = false end
				ComputedTextColor = Creator.GetLuminance(TargetColor) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
				TagFrame.BackgroundColor3 = TargetColor
			end
			TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.TextColor3 = ComputedTextColor
				if Creator.Registry[BadgeLabel] then Creator.Registry[BadgeLabel].Properties.TextColor3 = nil end
			end
			if Creator.Registry[TagFrame] then Creator.Registry[TagFrame].Properties.BackgroundColor3 = nil end
		end

		self.Badge = Tag
		Creator.AddSignal(TagFrame:GetPropertyChangedSignal("AbsoluteSize"), UpdateTextLabelSize)
		UpdateTextLabelSize()
		return Tag
	end

	setmetatable(Tab, Elements)
	return Tab
end

function TabModule:SelectTab(Tab, Instant)
	local Window = TabModule.Window

	local TargetIndex = Tab
	if type(Tab) == "string" then
		for idx, t in ipairs(TabModule.Tabs) do
			if t.Name == Tab then
				TargetIndex = idx
				break
			end
		end
	elseif type(Tab) == "table" and Tab.Index then
		TargetIndex = Tab.Index
	end

	if not TabModule.Tabs[TargetIndex] then
		return
	end
	if TabModule.SelectedTab == TargetIndex and not Instant then
		return
	end

	local PrevIndex = TabModule.SelectedTab
	local PrevPage = PrevIndex > 0 and TabModule.Containers[PrevIndex] or nil
	TabModule.SelectedTab = TargetIndex
	TabModule.SwitchToken = TabModule.SwitchToken + 1
	local myToken = TabModule.SwitchToken

	local IsTopMode = Window.TabPosition == "Top"
	local Reduced = Instant or Creator.IsReducedMotion() or PrevIndex == 0

	for _, TabObject in next, TabModule.Tabs do
		TabObject.SetTransparency(1)
		TabObject.Selected = false
		if not IsTopMode then
			Creator.OverrideTag(TabObject.Frame, { BackgroundColor3 = "SelectedTabBackground" })
		end
		if TabObject.TextLabel then
			TabObject.TextLabel.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
		end
		ApplyLabelGlow(TabObject.TextLabel, TabObject.IconFrame, TabObject.InitialLabel, TabObject.CustomTitleColor, TabObject.CustomIconColor, "idle", Instant, {
			AlwaysColorIcon = TabObject.AlwaysColorIcon,
			InactiveIconColor = TabObject.InactiveIconColor,
			ActiveIconColor = TabObject.ActiveIconColor,
		})
	end

	local SelectedTab = TabModule.Tabs[TargetIndex]
	SelectedTab.Selected = true

	if not IsTopMode then
		Creator.OverrideTag(SelectedTab.Frame, { BackgroundColor3 = "Hover" })
		SelectedTab.SetTransparency(0.90)
	else
		SelectedTab.SetTransparency(1)
	end

	if SelectedTab.TextLabel then
		SelectedTab.TextLabel.FontFace = Creator.Font(Enum.FontWeight.Bold)
	end
	ApplyLabelGlow(SelectedTab.TextLabel, SelectedTab.IconFrame, SelectedTab.InitialLabel, SelectedTab.CustomTitleColor, SelectedTab.CustomIconColor, "selected", Instant, {
		AlwaysColorIcon = SelectedTab.AlwaysColorIcon,
		InactiveIconColor = SelectedTab.InactiveIconColor,
		ActiveIconColor = SelectedTab.ActiveIconColor,
	})

	if IsTopMode then
		task.defer(function()
			TabModule:_UpdateTopTabPill(Reduced)
		end)
	else
		task.defer(function()
			TabModule:_UpdateSidebarIndicator(Reduced)
		end)
	end

	-- Edge-to-edge NON-OVERLAPPING directional slide (0.34s Exponential Out):
	-- PrevPage slides [0 -> -1*Dir], ActivePage slides [+1*Dir -> 0]. Physically impossible to overlap!
	local ActivePage = TabModule.Containers[TargetIndex]
	local Dir = (TargetIndex >= PrevIndex) and 1 or -1
	local slideInfo = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

	for idx, Container in next, TabModule.Containers do
		TabModule:_CancelPageTween(Container)
		if idx ~= TargetIndex and Container ~= PrevPage then
			Container.Visible = false
			Container.Position = UDim2.fromScale(0, 0)
		end
	end

	if Reduced or not PrevPage or PrevPage == ActivePage then
		if PrevPage and PrevPage ~= ActivePage then
			PrevPage.Visible = false
			PrevPage.Position = UDim2.fromScale(0, 0)
		end
		ActivePage.Position = UDim2.fromScale(0, 0)
		ActivePage.Visible = true
	else
		local enterStart = IsTopMode and UDim2.fromScale(Dir, 0) or UDim2.fromScale(0, Dir)
		local exitTarget = IsTopMode and UDim2.fromScale(-Dir, 0) or UDim2.fromScale(0, -Dir)

		PrevPage.Position = UDim2.fromScale(0, 0)
		PrevPage.Visible = true
		local exitTw = Creator.Tween(PrevPage, { Position = exitTarget }, slideInfo)
		TabModule.PageTweens[PrevPage] = exitTw
		if exitTw then
			exitTw.Completed:Connect(function()
				if TabModule.SelectedTab ~= PrevIndex and PrevPage then
					PrevPage.Visible = false
					PrevPage.Position = UDim2.fromScale(0, 0)
				end
			end)
		end

		ActivePage.Position = enterStart
		ActivePage.Visible = true
		TabModule.PageTweens[ActivePage] = Creator.Tween(ActivePage, { Position = UDim2.fromScale(0, 0) }, slideInfo)

		-- Automatic stuck-page recovery safety net
		task.delay(0.38, function()
			if myToken == TabModule.SwitchToken then
				for idx, Container in next, TabModule.Containers do
					Container.Visible = (idx == TabModule.SelectedTab)
					if idx == TabModule.SelectedTab then
						Container.Position = UDim2.fromScale(0, 0)
					end
				end
			end
		end)
	end

	if SelectedTab.HasSubTabs then
		task.defer(function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
		task.delay(0.05, function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
	end
end

return TabModule
