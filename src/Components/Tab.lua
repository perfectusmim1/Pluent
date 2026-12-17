local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)
local TweenService = game:GetService("TweenService")

local New = Creator.New
local Components = Root.Components

local TabModule = {
	Window = nil,
	Tabs = {},
	Containers = {},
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

function TabModule:Init(Window)
	TabModule.Window = Window
	TabModule.Tabs = {}
	TabModule.Containers = {}
	TabModule.SelectedTab = 0
	TabModule.TabCount = 0
	TabModule.SwitchToken = 0

	if Window.TabPosition == "Top" and Window.TopTabListLayout then
		Creator.AddSignal(Window.TopTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			TabModule:_UpdateTopTabIndicator(true)
		end)
		Creator.AddSignal(Window.TabHolder:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateTopTabIndicator(true)
		end)
	end

	return TabModule
end

function TabModule:_UpdateTopTabIndicator(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition ~= "Top" then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.TopTabButtonHolder then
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
	local barWidth = math.max(18, width - 20)
	local barProps = {
		Position = UDim2.fromOffset(relX + (width - barWidth) / 2, 42),
		Size = UDim2.fromOffset(barWidth, 2),
		BackgroundTransparency = 0,
	}

	if Instant or Creator.IsReducedMotion() then
		if Window.TopTabPill then
			Window.TopTabPill.Position = pillProps.Position
			Window.TopTabPill.Size = pillProps.Size
			Window.TopTabPill.BackgroundTransparency = 0
		end
		if Window.TopTabIndicator then
			Window.TopTabIndicator.Position = barProps.Position
			Window.TopTabIndicator.Size = barProps.Size
			Window.TopTabIndicator.BackgroundTransparency = 0
		end
	else
		if Window.TopTabPill then
			Creator.Tween(Window.TopTabPill, pillProps, Creator.Motion.Smooth)
		end
		if Window.TopTabIndicator then
			Creator.Tween(Window.TopTabIndicator, barProps, Creator.Motion.Smooth)
		end
	end
end

function TabModule:_UpdateSidebarIndicator(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" or not Window.SidebarIndicator then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.Root then
		return
	end

	local tabFrame = SelectedTab.Frame
	local relY = tabFrame.AbsolutePosition.Y - Window.Root.AbsolutePosition.Y + tabFrame.AbsoluteSize.Y / 2
	local targetX = Window.SidebarCollapsed and 10 or 15
	local props = { Position = UDim2.fromOffset(targetX, relY), BackgroundTransparency = 0 }

	if Instant or Creator.IsReducedMotion() then
		Window.SidebarIndicator.Position = props.Position
		Window.SidebarIndicator.BackgroundTransparency = 0
	else
		Creator.Tween(Window.SidebarIndicator, props, Creator.Motion.Smooth)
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

	local Tab = {
		Selected = false,
		Index = TabIndex,
		Name = Title,
		Type = "Tab",
		CustomTitleColor = Creator.ResolveColor(TabConfig.TitleColor),
		CustomIconColor = Creator.ResolveColor(TabConfig.IconColor),
		CustomHeaderColor = Creator.ResolveColor(TabConfig.HeaderColor or TabConfig.TitleColor),
		SubTabs = {},
		SubTabOrder = {},
		SelectedSubTab = nil,
		HasSubTabs = false,
	}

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
			TextTransparency = 0,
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
			TextTransparency = 0,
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

		local TabStroke = New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = 1,
			Transparency = 1,
			ThemeTag = {
				Color = "ElementBorder",
			},
		})
		Tab.Stroke = TabStroke

		local LeftChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			TabStroke,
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

	-- Outer wrapper for this Tab's page
	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 0),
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
		LayoutOrder = -10000, -- Always stays pinned above dynamically inserted elements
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
			Tab.SetTransparency(IsTopMode and 0.93 or 0.93)
			if not Tab.CustomTitleColor and TextLabel then
				Creator.OverrideTag(TextLabel, { TextColor3 = "Text" })
			end
		end
		-- Show floating hover tooltip when Left sidebar is collapsed or Icon-only
		if not IsTopMode and (Window.SidebarCollapsed or Window.TabStyle == "Icons") then
			Window:ShowTabTooltip(Tab.Frame, Title)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseLeave, function()
		Tab.Hovered = false
		if not Tab.Selected then
			Tab.SetTransparency(1)
			if not Tab.CustomTitleColor and TextLabel then
				Creator.OverrideTag(TextLabel, { TextColor3 = "SubText" })
			end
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
				TabModule:_UpdateTopTabIndicator(true)
			end
		end)
	end

	TabModule.Containers[TabIndex] = Tab.PageFrame
	TabModule.Tabs[TabIndex] = Tab

	Tab.Container = Tab.ContainerFrame
	Tab.ScrollFrame = Tab.Container

	function Tab:SetTitleColor(Color)
		Tab.CustomTitleColor = Creator.ResolveColor(Color)
		if TextLabel then
			Creator.ApplyCustomColor(TextLabel, "TextColor3", Color, Tab.Selected and "Text" or "SubText")
		end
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
		if IconFrame then
			Creator.ApplyCustomColor(IconFrame, "ImageColor3", Color, Tab.Selected and "Accent" or "SubText")
		end
	end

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
	-- SUBTABS (Segmented Pill Bar inside a Tab — Perfectus Style)
	----------------------------------------------------------------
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
			New("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = 1,
				Transparency = 0.65,
				ThemeTag = {
					Color = "SubTabBorder",
				},
			}),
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

		if Instant or Creator.IsReducedMotion() then
			Tab.SubTabPill.Position = UDim2.fromOffset(relX, 2)
			Tab.SubTabPill.Size = UDim2.fromOffset(width, 30)
		else
			Creator.Tween(Tab.SubTabPill, {
				Position = UDim2.fromOffset(relX, 2),
				Size = UDim2.fromOffset(width, 30),
			}, Creator.Motion.Smooth)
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
		local reduced = Instant or Creator.IsReducedMotion() or prevIndex == 0

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			if other.Button then
				other.Button.BackgroundTransparency = 1
			end
			if other.Label then
				other.Label.FontFace = Creator.Font(isActive and Enum.FontWeight.Bold or Enum.FontWeight.SemiBold)
				if other.CustomTitleColor then
					other.Label.TextColor3 = other.CustomTitleColor
					other.Label.TextTransparency = isActive and 0 or 0.25
				else
					other.Label.TextTransparency = 0
					Creator.OverrideTag(other.Label, { TextColor3 = isActive and "Text" or "SubText" })
				end
			end
			if other.IconFrame then
				if other.CustomIconColor then
					other.IconFrame.ImageColor3 = other.CustomIconColor
					other.IconFrame.ImageTransparency = isActive and 0 or 0.35
				else
					other.IconFrame.ImageTransparency = 0
					Creator.OverrideTag(other.IconFrame, { ImageColor3 = isActive and "Accent" or "SubText" })
				end
			end

			if isActive then
				other.ContainerFrame.Visible = true
				if not reduced then
					other.ContainerFrame.Position = UDim2.fromOffset(22 * dir, 0)
					Creator.Tween(other.ContainerFrame, {
						Position = UDim2.fromOffset(0, 0),
					}, Creator.Motion.Snappy)
				else
					other.ContainerFrame.Position = UDim2.fromOffset(0, 0)
				end
			elseif other == prevSub and not reduced then
				Creator.Tween(other.ContainerFrame, {
					Position = UDim2.fromOffset(-18 * dir, 0),
				}, TweenInfo.new(0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
				task.delay(0.12, function()
					if Tab.SelectedSubTab ~= other then
						other.ContainerFrame.Visible = false
						other.ContainerFrame.Position = UDim2.fromOffset(0, 0)
					end
				end)
			else
				other.ContainerFrame.Visible = false
				other.ContainerFrame.Position = UDim2.fromOffset(0, 0)
			end
		end

		-- Recovery guarantee: ensure only active subtab remains visible after transition
		task.delay(0.22, function()
			if myToken == SubTabSwitchToken then
				for _, other in ipairs(Tab.SubTabOrder) do
					other.ContainerFrame.Visible = (other == Tab.SelectedSubTab)
					if other == Tab.SelectedSubTab then
						other.ContainerFrame.Position = UDim2.fromOffset(0, 0)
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
			Position = UDim2.fromOffset(0, 0),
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
			Button = SubButton,
			Label = SubLabel,
			IconFrame = SubIconFrame,
			CustomTitleColor = CustomTitleColor,
			CustomIconColor = CustomIconColor,
			ContainerFrame = SubContainerFrame,
			Container = SubContainerFrame,
			ScrollFrame = SubContainerFrame,
		}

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
			Creator.ApplyCustomColor(SubLabel, "TextColor3", Color, SubTab.Selected and "Text" or "SubText")
			SubLabel.TextTransparency = (SubTab.CustomTitleColor and not SubTab.Selected) and 0.32 or 0
		end

		function SubTab:SetIconColor(Color)
			SubTab.CustomIconColor = Creator.ResolveColor(Color)
			if SubIconFrame then
				Creator.ApplyCustomColor(SubIconFrame, "ImageColor3", Color, SubTab.Selected and "Accent" or "SubText")
				SubIconFrame.ImageTransparency = (SubTab.CustomIconColor and not SubTab.Selected) and 0.35 or 0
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
			if not SubTab.Selected then
				if not SubTab.CustomTitleColor then
					Creator.OverrideTag(SubLabel, { TextColor3 = "Text" })
				else
					SubLabel.TextTransparency = 0.08
				end
			end
		end)

		Creator.AddSignal(SubButton.MouseLeave, function()
			SubButton.BackgroundTransparency = 1
			if not SubTab.Selected then
				if not SubTab.CustomTitleColor then
					Creator.OverrideTag(SubLabel, { TextColor3 = "SubText" })
				else
					SubLabel.TextTransparency = 0.25
				end
			end
		end)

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

	-- Support selecting by index, title string, or Tab table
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
		if TabObject.Stroke then
			Creator.Tween(TabObject.Stroke, { Transparency = 1 }, Creator.Motion.Fast)
		end

		if TabObject.TextLabel then
			TabObject.TextLabel.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
			if TabObject.CustomTitleColor then
				TabObject.TextLabel.TextColor3 = TabObject.CustomTitleColor
			else
				Creator.OverrideTag(TabObject.TextLabel, { TextColor3 = "SubText" })
			end
		end
		if TabObject.InitialLabel then
			if TabObject.CustomTitleColor then
				TabObject.InitialLabel.TextColor3 = TabObject.CustomTitleColor
			else
				Creator.OverrideTag(TabObject.InitialLabel, { TextColor3 = "SubText" })
			end
		end
		if TabObject.IconFrame then
			if TabObject.CustomIconColor then
				TabObject.IconFrame.ImageColor3 = TabObject.CustomIconColor
			else
				Creator.OverrideTag(TabObject.IconFrame, { ImageColor3 = "SubText" })
			end
		end
	end

	local SelectedTab = TabModule.Tabs[TargetIndex]
	SelectedTab.Selected = true

	if not IsTopMode then
		Creator.OverrideTag(SelectedTab.Frame, { BackgroundColor3 = "Hover" })
		SelectedTab.SetTransparency(0.90)
	else
		SelectedTab.SetTransparency(1)
	end

	if SelectedTab.Stroke then
		SelectedTab.Stroke.Transparency = 1
	end

	if SelectedTab.TextLabel then
		SelectedTab.TextLabel.FontFace = Creator.Font(Enum.FontWeight.Bold)
		if SelectedTab.CustomTitleColor then
			SelectedTab.TextLabel.TextColor3 = SelectedTab.CustomTitleColor
		else
			Creator.OverrideTag(SelectedTab.TextLabel, { TextColor3 = "Text" })
		end
	end
	if SelectedTab.InitialLabel then
		if SelectedTab.CustomTitleColor then
			SelectedTab.InitialLabel.TextColor3 = SelectedTab.CustomTitleColor
		else
			Creator.OverrideTag(SelectedTab.InitialLabel, { TextColor3 = "Accent" })
		end
	end
	if SelectedTab.IconFrame then
		if SelectedTab.CustomIconColor then
			SelectedTab.IconFrame.ImageColor3 = SelectedTab.CustomIconColor
		else
			Creator.OverrideTag(SelectedTab.IconFrame, { ImageColor3 = "Accent" })
		end
	end

	if IsTopMode then
		task.defer(function()
			TabModule:_UpdateTopTabIndicator(Reduced)
		end)
	else
		task.defer(function()
			TabModule:_UpdateSidebarIndicator(Reduced)
		end)
	end

	-- Fluid directional page transition + subtle ContentVeil cross-dissolve + anti-stuck recovery!
	local ActivePage = TabModule.Containers[TargetIndex]
	local Dir = (TargetIndex >= PrevIndex) and 1 or -1

	for idx, Container in next, TabModule.Containers do
		if idx ~= TargetIndex and Container ~= PrevPage then
			Container.Visible = false
			Container.Position = UDim2.fromOffset(0, 0)
		end
	end

	if Reduced or not PrevPage or PrevPage == ActivePage then
		if PrevPage and PrevPage ~= ActivePage then
			PrevPage.Visible = false
			PrevPage.Position = UDim2.fromOffset(0, 0)
		end
		ActivePage.Position = UDim2.fromOffset(0, 0)
		ActivePage.Visible = true
	else
		local enterOffset = IsTopMode and UDim2.fromOffset(26 * Dir, 0) or UDim2.fromOffset(0, 16 * Dir)
		local exitOffset = IsTopMode and UDim2.fromOffset(-18 * Dir, 0) or UDim2.fromOffset(0, -12 * Dir)

		if Window.ContentVeil then
			Window.ContentVeil.BackgroundTransparency = 0.58
			Window.ContentVeil.Visible = true
			Creator.Tween(Window.ContentVeil, { BackgroundTransparency = 1 }, TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
		end

		Creator.Tween(PrevPage, { Position = exitOffset }, TweenInfo.new(0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		task.delay(0.11, function()
			if TabModule.SelectedTab ~= PrevIndex and PrevPage then
				PrevPage.Visible = false
				PrevPage.Position = UDim2.fromOffset(0, 0)
			end
		end)

		ActivePage.Position = enterOffset
		ActivePage.Visible = true
		Creator.Tween(ActivePage, { Position = UDim2.fromOffset(0, 0) }, Creator.Motion.Snappy)

		-- Automatic stuck-page recovery guarantee (inspired by Rayfield Gen2 1.2.8)
		task.delay(0.24, function()
			if myToken == TabModule.SwitchToken then
				if Window.ContentVeil then
					Window.ContentVeil.Visible = false
					Window.ContentVeil.BackgroundTransparency = 1
				end
				for idx, Container in next, TabModule.Containers do
					Container.Visible = (idx == TabModule.SelectedTab)
					if idx == TabModule.SelectedTab then
						Container.Position = UDim2.fromOffset(0, 0)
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
