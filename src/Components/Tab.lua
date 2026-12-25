-- Navigation Tabs & SubTabs with gliding spring active pills, hover label nudge, collapsible
-- icon dock + floating tooltips, Script Creator segmented SubTabs, rolling Canvas header,
-- anti-blur temporary-CanvasGroup page transitions, and 4px safety padding on every ScrollingFrame.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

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

-- Preserves exact custom colors when selected, boosts vibrancy on hover without white wash-out,
-- and animates smoothly via Creator.Paint springs.
local function ApplyLabelGlow(Label, IconFrame, InitialLabel, CustomTitleColor, CustomIconColor, State, Instant, Options)
	Options = Options or {}
	local AlwaysColorIcon = Options.AlwaysColorIcon == true
	local InactiveIconColor = Options.InactiveIconColor
	local ActiveIconColor = Options.ActiveIconColor

	if Label then
		if CustomTitleColor then
			local targetColor, targetTrans
			if State == "selected" then
				targetColor, targetTrans = CustomTitleColor, 0
			elseif State == "hover" then
				targetColor, targetTrans = Creator.BoostColor(CustomTitleColor, 1.10, 1.14), 0
			else
				targetColor, targetTrans = Creator.BoostColor(CustomTitleColor, 0.90, 0.80), 0.16
			end
			if Creator.Registry[Label] then
				Creator.Registry[Label].Properties.TextColor3 = nil
			end
			if Instant or Creator.IsReducedMotion() then
				Motion.set(Label, { TextColor3 = targetColor, TextTransparency = targetTrans })
			else
				Motion.spring(Label, { TextColor3 = targetColor, TextTransparency = targetTrans }, 7.5, 1)
			end
		else
			local tag = (State == "selected" or State == "hover") and "Text" or "SubText"
			Creator.Paint(Label, "TextColor3", tag, 7.5, Instant)
			if Instant then
				Label.TextTransparency = 0
			else
				Motion.spring(Label, { TextTransparency = 0 }, 7.5, 1)
			end
		end
	end

	if InitialLabel then
		if CustomTitleColor then
			local targetColor = State == "selected" and CustomTitleColor
				or (State == "hover" and Creator.BoostColor(CustomTitleColor, 1.10, 1.14) or Creator.BoostColor(CustomTitleColor, 0.90, 0.80))
			if Creator.Registry[InitialLabel] then
				Creator.Registry[InitialLabel].Properties.TextColor3 = nil
			end
			Motion.spring(InitialLabel, { TextColor3 = targetColor, TextTransparency = State == "idle" and 0.16 or 0 }, 7.5, 1)
		else
			local tag = State == "selected" and "AccentText" or (State == "hover" and "Text" or "SubText")
			Creator.Paint(InitialLabel, "TextColor3", tag, 7.5, Instant)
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
			local targetColor, targetTrans
			if State == "selected" then
				targetColor, targetTrans = resolvedIcon, 0
			elseif State == "hover" then
				targetColor, targetTrans = Creator.BoostColor(resolvedIcon, 1.10, 1.14), 0
			else
				targetColor = InactiveIconColor and resolvedIcon or Creator.BoostColor(resolvedIcon, 0.90, 0.82)
				targetTrans = InactiveIconColor and 0 or 0.18
			end
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = nil
			end
			if Instant or Creator.IsReducedMotion() then
				Motion.set(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans })
			else
				Motion.spring(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, 7.5, 1)
			end
		elseif AlwaysColorIcon then
			local accent = Creator.GetThemeProperty("AccentText")
			local targetColor = State == "selected" and accent
				or (State == "hover" and Creator.BoostColor(accent, 1.08, 1.14) or Creator.BoostColor(accent, 0.90, 0.84))
			local targetTrans = State == "idle" and 0.22 or 0
			Creator.OverrideTag(IconFrame, { ImageColor3 = "AccentText" })
			if Instant or Creator.IsReducedMotion() then
				Motion.set(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans })
			else
				Motion.spring(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, 7.5, 1)
			end
		else
			local tag = State == "selected" and "AccentText" or (State == "hover" and "Text" or "SubText")
			Creator.Paint(IconFrame, "ImageColor3", tag, 7.5, Instant)
			if Instant then
				IconFrame.ImageTransparency = 0
			else
				Motion.spring(IconFrame, { ImageTransparency = 0 }, 7.5, 1)
			end
		end
	end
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
			TabModule:_UpdateTopTabPill(true)
		end)
		Creator.AddSignal(Window.TabHolder:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateTopTabPill(true)
		end)
	elseif Window.TabListFrame then
		Creator.AddSignal(Window.TabListFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateSidebarPill(true)
		end)
	end

	return TabModule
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
	local scale = math.max(Creator.Scale, 0.25)
	local relX = (btn.AbsolutePosition.X - Window.TopTabButtonHolder.AbsolutePosition.X) / scale
	local width = btn.AbsoluteSize.X / scale
	if width <= 0 then
		return
	end

	Window.TopTabPill:MoveTo(relX, 4, width, 32, Instant)
end

function TabModule:_UpdateSidebarPill(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" or not Window.SidebarActivePill then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.TabListFrame then
		Window.SidebarActivePill.Visible = false
		return
	end

	local tabFrame = SelectedTab.Frame
	local scale = math.max(Creator.Scale, 0.25)
	local relY = (tabFrame.AbsolutePosition.Y - Window.TabListFrame.AbsolutePosition.Y) / scale
	local tabH = tabFrame.AbsoluteSize.Y / scale
	if tabH <= 0 then
		return
	end

	local wasHidden = not Window.SidebarActivePill.Visible
	Window.SidebarActivePill.Visible = true
	local goal = {
		Position = UDim2.fromOffset(0, math.round(relY)),
		Size = UDim2.new(1, 0, 0, math.round(tabH)),
		BackgroundTransparency = 0,
	}
	if Instant or wasHidden or Creator.IsReducedMotion() then
		Motion.set(Window.SidebarActivePill, goal)
	else
		Motion.spring(Window.SidebarActivePill, goal, 5.4, 0.84)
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
		TabModule:_UpdateSidebarPill(true)
	end)
end

function TabModule:New(Title, Icon, Parent, TabConfig)
	TabConfig = TabConfig or {}
	local Library = require(Root)
	local Window = TabModule.Window
	local Elements = Library.Elements

	TabModule.TabCount += 1
	local TabIndex = TabModule.TabCount

	local IsTopMode = Window.TabPosition == "Top"
	local IsIconOnly = (not IsTopMode) and (Window.SidebarCollapsed or Window.TabStyle == "Icons")

	local ResolvedTitleColor = Creator.ResolveColor(TabConfig.TitleColor)
	local ResolvedIconColor = Creator.ResolveColor(TabConfig.IconColor)
		or (TabConfig.IconColor ~= false and ResolvedTitleColor or nil)

	local Tab = {
		Selected = false,
		Index = TabIndex,
		Name = Title,
		IconName = Icon,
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
			IconFrame.ZIndex = 4
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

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
		ZIndex = 4,
		ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		TextColor3 = Tab.CustomTitleColor or Color3.new(1, 1, 1),
	}) or nil

	local LabelOffset = IconFrame and 36 or 14
	local LabelRightPadding = 10
	local TextLabel
	local HoverWash

	if IsTopMode then
		TextLabel = New("TextLabel", {
			Text = Title,
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local TopBtnChildren = {
			Creator.Corner(8),
			Creator.Pad(0, 12, 0, 12),
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			TextLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(TopBtnChildren, IconFrame)
		end

		Tab.Frame = New("TextButton", {
			Name = "TopTab_" .. tostring(Title),
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, TopBtnChildren)
	else
		if IconFrame then
			IconFrame.AnchorPoint = IsIconOnly and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = IsIconOnly and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 13, 0.5, 0)
		end

		HoverWash = New("Frame", {
			Name = "Wash",
			Size = IsIconOnly and UDim2.fromScale(1, 1) or UDim2.new(1, 12, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 2,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, {
			Creator.Corner(9),
		})

		TextLabel = New("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, LabelOffset, 0.5, 0),
			Text = Title,
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0),
			BackgroundTransparency = 1,
			Visible = not IsIconOnly,
			ZIndex = 4,
			ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local LeftChildren = {
			HoverWash,
			TextLabel,
		}
		if IconFrame then
			table.insert(LeftChildren, IconFrame)
		end
		if InitialLabel then
			table.insert(LeftChildren, InitialLabel)
		end

		Tab.Frame = New("TextButton", {
			Name = "Tab_" .. tostring(Title),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
		}, LeftChildren)

		-- Floating tooltip when sidebar is collapsed OR when expanded tab name is truncated
		Creator.Hint(Tab.Frame, function()
			if Window.SidebarCollapsed or Window.TabStyle == "Icons" then
				return Tab.Name
			end
			if TextLabel and TextLabel.Visible and TextLabel.AbsoluteSize.X > 0 and not TextLabel.TextFits then
				return Tab.Name
			end
			return ""
		end, { Side = "right", Delay = 0.28, LongPress = true })
	end

	Tab.TextLabel = TextLabel
	Tab.IconFrame = IconFrame
	Tab.InitialLabel = InitialLabel
	Tab.HoverWash = HoverWash
	Tab.Hovered = false

	local function UpdateTextLabelSize()
		if IsTopMode or not TextLabel then
			return
		end
		if Tab.Badge and Tab.Badge.Frame and Tab.Badge.Frame.Visible then
			local bw = Tab.Badge.Frame.AbsoluteSize.X / math.max(Creator.Scale, 0.25)
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding - math.ceil(bw) - 6, 1, 0)
		else
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0)
		end
	end

	function Tab:_ApplyCollapsedState(Collapsed)
		if IsTopMode then
			return
		end
		if TextLabel then
			TextLabel.Visible = not Collapsed
		end
		if Tab.Badge and Tab.Badge.Frame then
			Tab.Badge.Frame.Visible = not Collapsed
		end
		if IconFrame then
			IconFrame.AnchorPoint = Collapsed and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			Motion.spring(IconFrame, {
				Position = Collapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 13, 0.5, 0),
			}, Motion.Preset.Smooth)
		end
		if HoverWash then
			HoverWash.Size = Collapsed and UDim2.fromScale(1, 1) or UDim2.new(1, 12, 1, 0)
		end
		if InitialLabel then
			InitialLabel.Visible = Collapsed
		end
		UpdateTextLabelSize()
	end

	-- Tab Page Container (no redundant duplicate page title — Window.TabRoller displays it cleanly at top!)
	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ClipsDescendants = true,
		Parent = Window.ContainerHolder,
	})

	local ContainerLayout = Creator.List("y", 8)

	-- Generous Script Creator breathing room inside floating Canvas sheet
	Tab.ContainerFrame = New("ScrollingFrame", {
		Name = "PageScroll",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(),
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.55,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		Parent = Tab.PageFrame,
	}, {
		ContainerLayout,
		Creator.Pad(16, 18, 22, 18),
	})

	-- Hover micro-interactions (wash + 3px label nudge + Script Creator gear/wrench icon tilt!)
	local iconLower = type(Icon) == "string" and string.lower(Icon) or ""
	Tab.Frame.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		Tab.Hovered = true
		if not Tab.Selected then
			if HoverWash then
				Motion.spring(HoverWash, { BackgroundTransparency = 0.45 }, 8.5, 1)
			else
				Motion.spring(Tab.Frame, { BackgroundTransparency = 0.55 }, 8.5, 1)
			end
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "hover", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and TextLabel and TextLabel.Visible then
			Motion.spring(TextLabel, { Position = UDim2.new(0, LabelOffset + 3, 0.5, 0) }, 6.5, 0.78)
		end
		if IconFrame then
			if iconLower == "settings" or iconLower == "settings-2" then
				Motion.spring(IconFrame, { Rotation = 55 }, 3.4, 0.62)
			elseif iconLower == "wrench" or iconLower == "swords" or iconLower == "hammer" then
				Motion.spring(IconFrame, { Rotation = -14 }, 4.5, 0.45)
			end
		end
	end)

	Tab.Frame.MouseLeave:Connect(function()
		Tab.Hovered = false
		if HoverWash then
			Motion.spring(HoverWash, { BackgroundTransparency = 1 }, 6.5, 1)
		else
			Motion.spring(Tab.Frame, { BackgroundTransparency = 1 }, 6.5, 1)
		end
		if not Tab.Selected then
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and TextLabel then
			Motion.spring(TextLabel, { Position = UDim2.new(0, LabelOffset, 0.5, 0) }, 6.5, 0.85)
		end
		if IconFrame and (iconLower == "settings" or iconLower == "settings-2" or iconLower == "wrench" or iconLower == "swords" or iconLower == "hammer") then
			Motion.spring(IconFrame, { Rotation = 0 }, 3.5, 0.65)
		end
	end)

	Tab.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(Tab.Frame) then
			return
		end
		Creator.HideHint()
		TabModule:SelectTab(TabIndex)
	end)

	if IsTopMode then
		Tab.Frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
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
		if Tab.Selected and Window.TabRoller then
			Window.TabRoller.Set(Tab.Name, Tab.CustomHeaderColor, 1, true)
		end
	end

	function Tab:SetIconColor(Color)
		Tab.CustomIconColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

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
			SetOpen = SectionFrame.SetOpen,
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

	-- SUBTABS: Tactile 3D gliding keycap pill inside sleek recessed track + anti-blur page glide!
	local function EnsureSubTabShell()
		if Tab.HasSubTabs then
			return
		end
		Tab.HasSubTabs = true
		Tab.ContainerFrame.Visible = false

		Tab.SubTabListLayout = Creator.List("x", 3)

		Tab.SubTabButtonHolder = New("Frame", {
			Name = "Buttons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 3, 0, 3),
			Tab.SubTabListLayout,
		})

		Tab.SubTabScroll = New("ScrollingFrame", {
			Name = "SubTabScroll",
			Size = UDim2.fromScale(1, 1),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			Tab.SubTabButtonHolder,
		})

		Tab.SubTabPill = Creator.TactilePill(Tab.SubTabScroll, {
			Name = "SubTabActivePill",
			Radius = 7,
			Ledge = 2,
			ZIndex = 2,
		})

		Tab.SubTabBarFrame = New("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, -36, 0, 36),
			Position = UDim2.fromOffset(18, 14),
			ClipsDescendants = false,
			Parent = Tab.PageFrame,
			ThemeTag = { BackgroundColor3 = "Recessed" },
		}, {
			Creator.Corner(10),
			Creator.Stroke("Line", 0, 1, "inner"),
			Tab.SubTabScroll,
		})

		Tab.SubTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			Tab:_UpdateSubTabPill(true)
		end)
		Tab.SubTabBarFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			Tab:_UpdateSubTabPill(true)
		end)

		Tab.SubTabDivider = New("Frame", {
			Name = "SubTabDivider",
			Position = UDim2.fromOffset(18, 56),
			Size = UDim2.new(1, -36, 0, 1),
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = Tab.PageFrame,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		Tab.SubTabContentHolder = New("Frame", {
			Name = "SubTabContentHolder",
			Size = UDim2.new(1, 0, 1, -58),
			Position = UDim2.fromOffset(0, 58),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = Tab.PageFrame,
		})
	end

	function Tab:_UpdateSubTabPill(Instant)
		local Active = Tab.SelectedSubTab
		if not Active or not Tab.SubTabPill or not Active.Button or not Tab.SubTabButtonHolder then
			return
		end
		local btn = Active.Button
		local scale = math.max(Creator.Scale, 0.25)
		local relX = (btn.AbsolutePosition.X - Tab.SubTabButtonHolder.AbsolutePosition.X) / scale
		local width = btn.AbsoluteSize.X / scale
		if width <= 0 then
			return
		end

		Tab.SubTabPill:SetTone(Active.PillColor, Instant)
		Tab.SubTabPill:MoveTo(relX, 3, width, 30, Instant)
	end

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

		-- Close any open dropdown popovers so they never float orphaned over the new subtab
		local Library = require(Root)
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end

		local prevSub = Tab.SelectedSubTab
		local prevIndex = prevSub and prevSub.Index or 0
		Tab.SelectedSubTab = SubTabObj

		local dir = (SubTabObj.Index >= prevIndex) and 1 or -1
		local reduced = Instant or Creator.IsReducedMotion() or prevIndex == 0 or not prevSub

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			ApplyLabelGlow(other.Label, other.IconFrame, nil, other.CustomTitleColor, other.CustomIconColor, isActive and "selected" or "idle", Instant, {
				AlwaysColorIcon = other.AlwaysColorIcon,
				InactiveIconColor = other.InactiveIconColor,
				ActiveIconColor = other.ActiveIconColor,
			})

			if isActive then
				if reduced then
					Motion.unwrap(other.ContainerFrame)
					other.ContainerFrame.Position = UDim2.new()
					other.ContainerFrame.Visible = true
				else
					Motion.enter(other.ContainerFrame, { shift = Vector2.new(dir * 34, 0), speed = 5.4 })
				end
			elseif other == prevSub and not reduced then
				Motion.leave(other.ContainerFrame, { shift = Vector2.new(-dir * 26, 0), speed = 6.8 })
			else
				Motion.unwrap(other.ContainerFrame)
				other.ContainerFrame.Visible = false
			end
		end

		Tab:_UpdateSubTabPill(Instant)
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
			SubIconFrame.ZIndex = 4
		end

		local SubLabel = New("TextLabel", {
			RichText = true,
			Text = SubTitle,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			BackgroundTransparency = 1,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = not CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local ButtonChildren = {
			Creator.Corner(7),
			Creator.Pad(0, 13, 0, 13),
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			SubLabel,
		}
		if SubIconFrame then
			table.insert(ButtonChildren, SubIconFrame)
		end

		local SubButton = New("TextButton", {
			Name = "SubTab_" .. SubTitle,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = SubIndex,
			ZIndex = 4,
			Parent = Tab.SubTabButtonHolder,
		}, ButtonChildren)

		local SubLayout = Creator.List("y", 8)

		local SubContainerFrame = New("ScrollingFrame", {
			Name = "SubTabContent_" .. SubTitle,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.new(),
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.55,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			Visible = false,
			Parent = Tab.SubTabContentHolder,
		}, {
			SubLayout,
			Creator.Pad(10, 18, 22, 18),
		})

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
				SetOpen = SectionFrame.SetOpen,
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

		SubButton.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			SubTab.Hovered = true
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "hover", false, GetSubGlowOpts())
			end
		end)
		SubButton.MouseLeave:Connect(function()
			SubTab.Hovered = false
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", false, GetSubGlowOpts())
			end
		end)
		SubButton.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) and Tab.SubTabPill then
				Tab.SubTabPill:Press(true)
			end
		end)
		SubButton.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) and Tab.SubTabPill then
				Tab.SubTabPill:Press(false)
			end
		end)
		SubButton.Activated:Connect(function()
			Tab:SelectSubTab(SubTab)
		end)
		SubButton:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(true)
			end
		end)

		ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", true, GetSubGlowOpts())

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

	-- Tab Badge pill
	function Tab:AddBadge(BadgeConfig)
		if self.Badge then
			self.Badge:Destroy()
		end
		BadgeConfig = BadgeConfig or {}

		local BgColor = BadgeConfig.Color
		local TextColor = BadgeConfig.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"
		local ResolvedBg = (not IsGradient) and Creator.ResolveColor(BgColor) or nil

		if not UseTheme and not TextColor then
			if IsGradient then
				local total = 0
				for _, kp in ipairs(BgColor.Keypoints) do
					total += Creator.GetLuminance(kp.Value)
				end
				TextColor = (total / #BgColor.Keypoints) > 0.45 and Color3.fromHex("#111216") or Color3.new(1, 1, 1)
			elseif ResolvedBg then
				TextColor = Creator.ContrastInk(ResolvedBg)
			end
		end

		local Children = {
			Creator.Corner(6),
			Creator.Pad(2, 7, 2, 6),
			Creator.List("x", 4, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		}
		local chipStroke = nil
		if IsGradient then
			table.insert(Children, New("UIGradient", { Color = BgColor, Rotation = BadgeConfig.Rotation or 0 }))
		else
			chipStroke = Creator.Stroke("Line", 0, 1, "inner")
			if ResolvedBg then
				chipStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), ResolvedBg, 0.4)
			end
			table.insert(Children, chipStroke)
		end

		local BadgeIconImg = nil
		local BadgeDot = nil
		if BadgeConfig.Icon then
			local io = Icons.Image({
				Icon = BadgeConfig.Icon,
				Size = UDim2.fromOffset(10, 10),
				Colors = { TextColor or ResolvedBg or "AccentText" },
			})
			BadgeIconImg = io.IconFrame
			BadgeIconImg.ZIndex = 5
			table.insert(Children, BadgeIconImg)
		elseif not IsGradient then
			-- Refined Script Creator 6px status dot inside recessed chip
			local dotColor = ResolvedBg or Creator.GetThemeProperty("Accent")
			BadgeDot = New("Frame", {
				Size = UDim2.fromOffset(5, 5),
				BackgroundColor3 = dotColor,
				LayoutOrder = 1,
				ZIndex = 5,
				ThemeTag = not ResolvedBg and { BackgroundColor3 = "Accent" } or nil,
			}, { Creator.Round() })
			table.insert(Children, BadgeDot)
		end

		local labelColor = nil
		local labelThemeTag = nil
		if IsGradient then
			labelColor = TextColor or Color3.new(1, 1, 1)
		elseif ResolvedBg then
			labelColor = Creator.IsLightTheme() and Creator.BoostColor(ResolvedBg, 1.25, 0.55) or ResolvedBg
		else
			labelThemeTag = { TextColor3 = "SubText" }
		end

		local BadgeLabel = New("TextLabel", {
			Text = BadgeConfig.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 11,
			TextColor3 = labelColor or Color3.new(1, 1, 1),
			ThemeTag = labelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ZIndex = 5,
		})
		table.insert(Children, BadgeLabel)

		local TagProps = {
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			Visible = not IsIconOnly,
			ZIndex = 4,
			Parent = self.Frame,
		}
		if IsTopMode then
			TagProps.LayoutOrder = 3
		else
			TagProps.AnchorPoint = Vector2.new(1, 0.5)
			TagProps.Position = UDim2.new(1, -8, 0.5, 0)
		end
		if IsGradient then
			TagProps.BackgroundColor3 = Color3.new(1, 1, 1)
			TagProps.BackgroundTransparency = BadgeConfig.BackgroundTransparency or 0
		else
			TagProps.BackgroundTransparency = 0
			TagProps.ThemeTag = { BackgroundColor3 = "Recessed" }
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
			BadgeLabel.Text = tostring(Text or "")
		end

		function Tag:SetColor(ColorData)
			local target = typeof(ColorData) == "table" and ColorData.Color or ColorData
			local resolved = Creator.ResolveColor(target)
			if resolved then
				if chipStroke then
					chipStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), resolved, 0.45)
				end
				if BadgeDot then
					if Creator.Registry[BadgeDot] then
						Creator.Registry[BadgeDot].Properties.BackgroundColor3 = nil
					end
					BadgeDot.BackgroundColor3 = resolved
				end
				local readable = Creator.IsLightTheme() and Creator.BoostColor(resolved, 1.25, 0.55) or resolved
				if Creator.Registry[BadgeLabel] then
					Creator.Registry[BadgeLabel].Properties.TextColor3 = nil
				end
				BadgeLabel.TextColor3 = readable
				if BadgeIconImg then
					BadgeIconImg.ImageColor3 = readable
				end
			end
		end

		self.Badge = Tag
		TagFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateTextLabelSize)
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
	TabModule.SwitchToken += 1

	local IsTopMode = Window.TabPosition == "Top"
	local Reduced = Instant or Creator.IsReducedMotion() or PrevIndex == 0
	local Dir = (TargetIndex >= PrevIndex) and 1 or -1

	for _, TabObject in ipairs(TabModule.Tabs) do
		local isSelected = (TabObject.Index == TargetIndex)
		TabObject.Selected = isSelected
		if isSelected and TabObject.HoverWash then
			if Instant or Creator.IsReducedMotion() then
				Motion.set(TabObject.HoverWash, { BackgroundTransparency = 1 })
			else
				Motion.spring(TabObject.HoverWash, { BackgroundTransparency = 1 }, 10, 1)
			end
		end
		ApplyLabelGlow(
			TabObject.TextLabel,
			TabObject.IconFrame,
			TabObject.InitialLabel,
			TabObject.CustomTitleColor,
			TabObject.CustomIconColor,
			isSelected and "selected" or "idle",
			Instant,
			{
				AlwaysColorIcon = TabObject.AlwaysColorIcon,
				InactiveIconColor = TabObject.InactiveIconColor,
				ActiveIconColor = TabObject.ActiveIconColor,
			}
		)
	end

	local SelectedTab = TabModule.Tabs[TargetIndex]

	-- Roll the Sheet Header's active tab icon badge + title!
	if Window.TitleBar and Window.TitleBar.SetActiveTab then
		Window.TitleBar:SetActiveTab(SelectedTab.Name, SelectedTab.IconName, SelectedTab.CustomHeaderColor, Dir, Reduced, SelectedTab.CustomIconColor)
	elseif Window.TabRoller then
		Window.TabRoller.Set(SelectedTab.Name, SelectedTab.CustomHeaderColor, Dir, Reduced)
	end

	if IsTopMode then
		TabModule:_UpdateTopTabPill(Reduced)
	else
		TabModule:_UpdateSidebarPill(Reduced)
	end

	-- Smooth simultaneous anti-blur cross-glide (zero blank gap, horizontal for TopTabs, crisp subtle glide for Sidebar)
	local ActivePage = TabModule.Containers[TargetIndex]
	for idx, Container in ipairs(TabModule.Containers) do
		if idx ~= TargetIndex and Container ~= PrevPage then
			Motion.unwrap(Container)
			Container.Visible = false
		end
	end

	if Reduced or not PrevPage or PrevPage == ActivePage then
		if PrevPage and PrevPage ~= ActivePage then
			Motion.unwrap(PrevPage)
			PrevPage.Visible = false
		end
		Motion.unwrap(ActivePage)
		ActivePage.Position = UDim2.new()
		ActivePage.Visible = true
	else
		local exitShift = IsTopMode and Vector2.new(-Dir * 28, 0) or Vector2.new(-Dir * 22, 0)
		local enterShift = IsTopMode and Vector2.new(Dir * 34, 0) or Vector2.new(Dir * 28, 0)
		Motion.leave(PrevPage, { shift = exitShift, speed = 6.8 })
		Motion.enter(ActivePage, { shift = enterShift, speed = 5.4 })
	end

	if SelectedTab.HasSubTabs then
		task.defer(function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
		task.delay(0.06, function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
	end
end

return TabModule
