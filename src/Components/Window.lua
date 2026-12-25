-- True Script Creator Sheet-on-Tray Window Shell:
--   - Full-height Left Sidebar directly on $Panel (Brand + Ctrl+K Search Pill + Gliding Active Card Tabs)
--   - Floating Full-Height Right Canvas Sheet ($Canvas, 13px radius, 1px $Line border) with integrated 50px Header
--   - Signature Logo Brick -> Window spring entrance animation
--   - Interruptible one-shape Window <-> Floating Draggable Pill morph
--   - 45-degree corner resize grip + Ctrl+K Command Palette

local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)
local Acrylic = require(Root.Acrylic)
local Components = script.Parent

local New = Creator.New

local TOP_HEADER_H = 46
local TOP_TAB_H = 40
local SHEET_HEADER_H = 50
local SHEET_INSET = 8
local MIN_W, MIN_H = 480, 360
local PILL_MIN_W, PILL_MAX_W, PILL_H = 148, 268, 46
local NARROW_RAIL_W = 58
local BRICK_SIZE = 70

return function(Config)
	local Library = require(Root)

	local TabPosition = (Config.TabPosition == "Top") and "Top" or "Left"
	local IsTopTabs = (TabPosition == "Top")
	local TabStyle = Config.TabStyle or "Tabs"

	local ExpandedTabWidth = math.max(152, Config.TabWidth or (TabStyle == "Icons" and 44 or 176))
	local CollapsedTabWidth = 40
	local SidebarCollapsible = (not IsTopTabs) and (Config.SidebarCollapsible ~= false) and (TabStyle ~= "Icons")
	local SidebarCollapsed = (not IsTopTabs) and ((Config.SidebarCollapsed == true) or (TabStyle == "Icons"))
	local CurrentTabWidth = IsTopTabs and 0 or (SidebarCollapsed and CollapsedTabWidth or ExpandedTabWidth)

	local function railWidthFor(tabW, collapsed)
		if collapsed then
			return NARROW_RAIL_W
		end
		return tabW + 24
	end

	local initSize = Vector2.new(
		math.max(MIN_W, Config.Size and Config.Size.X.Offset or 700),
		math.max(MIN_H, Config.Size and Config.Size.Y.Offset or 520)
	)

	local Window = {
		State = "open", -- "open" | "docked" | "hidden"
		Minimized = false,
		Maximized = false,
		BaseSize = UDim2.fromOffset(initSize.X, initSize.Y),
		Size = UDim2.fromOffset(initSize.X, initSize.Y),
		TabWidth = CurrentTabWidth,
		ExpandedTabWidth = ExpandedTabWidth,
		CollapsedTabWidth = CollapsedTabWidth,
		TabStyle = TabStyle,
		TabPosition = TabPosition,
		SidebarCollapsible = SidebarCollapsible,
		SidebarCollapsed = SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons == true,
		UseDockPill = Config.MinimizeButton ~= false,
		_SearchIndex = {},
		_PinnedControls = {},
	}

	local currentSize = initSize
	local savedRestoreSize = initSize
	local savedHomePos = UDim2.fromScale(0.5, 0.5)
	local dockPos = UDim2.new(0.5, 0, 0, 36)
	local minimizeNotifShown = false
	local pillW = PILL_MIN_W
	local pillMeasureToken = 0
	local Holder
	local entranceActive = false
	local finishEntrance = nil

	local function computePillWidth(titleStr, updateLive)
		local plain = tostring(titleStr or ""):gsub("<[^>]->", "")
		local est = math.clamp(math.round(#plain * 7.6 + 88), PILL_MIN_W, PILL_MAX_W)
		pillW = est
		if updateLive and Window.State == "docked" and Holder and Holder.Parent then
			Motion.spring(Holder, { Size = UDim2.fromOffset(pillW, PILL_H) }, Motion.Preset.Smooth)
		end
		pillMeasureToken += 1
		local myToken = pillMeasureToken
		task.spawn(function()
			local ok, bounds = pcall(function()
				local params = Instance.new("GetTextBoundsParams")
				params.Text = plain
				params.Font = Creator.Font(Enum.FontWeight.SemiBold)
				params.Size = 14
				params.Width = 400
				return TextService:GetTextBoundsAsync(params)
			end)
			if ok and bounds and bounds.X > 0 and myToken == pillMeasureToken then
				pillW = math.clamp(math.ceil(bounds.X) + 88, PILL_MIN_W, PILL_MAX_W)
				if Window.State == "docked" and Holder and Holder.Parent then
					Motion.spring(Holder, { Size = UDim2.fromOffset(pillW, PILL_H) }, Motion.Preset.Smooth)
				end
			end
		end)
	end
	computePillWidth(Config.Title, false)

	Window.AcrylicPaint = Acrylic.AcrylicPaint()

	-- Outer floating shell holder (unclipped so ambient shadows & lit top rim breathe)
	Holder = New("Frame", {
		Name = "PluentWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = savedHomePos,
		Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
		BackgroundTransparency = 1,
		ZIndex = 10,
		Parent = Config.Parent,
	})

	local BodyCorner = Creator.Corner(Creator.Radius.Window)
	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		Active = true,
		ZIndex = 2,
		Parent = Holder,
		ThemeTag = { BackgroundColor3 = "Panel" },
	}, {
		BodyCorner,
	})

	-- Modal mouse unlocker for first-person games while window is open
	local ModalUnlock = New("TextButton", {
		Name = "_ModalUnlock",
		Size = UDim2.fromOffset(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Modal = true,
		Active = false,
		ZIndex = 0,
		Parent = Body,
	})

	local fadeDepth = Creator.Depth(Body, { shadowParent = Holder })
	Window.Root = Holder
	Window.Body = Body
	Window.FadeDepth = fadeDepth

	if Library.UseAcrylic and Window.AcrylicPaint.AddParent then
		Window.AcrylicPaint.Frame.Parent = Body
		Window.AcrylicPaint.AddParent(Holder)
	end

	-- Fixed-size Content inside clipped Body: text NEVER re-wraps or shimmers during Window <-> Pill morph!
	local Content = New("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = Body,
	})
	Window.InnerFrame = Content

	local function clampCenter(place, extent)
		local area = Overlay.Area()
		local x = area.X * place.X.Scale + place.X.Offset
		local y = area.Y * place.Y.Scale + place.Y.Offset
		local halfX = extent.X * 0.5
		local halfY = extent.Y * 0.5
		local minX = math.min(halfX + 8, area.X * 0.5)
		local maxX = math.max(area.X - halfX - 8, area.X * 0.5)
		local minY = math.min(halfY + 8, area.Y * 0.5)
		local maxY = math.max(area.Y - halfY - 8, area.Y * 0.5)
		if extent.X > area.X - 16 then
			minX, maxX = area.X * 0.5, area.X * 0.5
		end
		if extent.Y > area.Y - 16 then
			minY, maxY = area.Y * 0.5, area.Y * 0.5
		end
		local cx = math.clamp(x, minX, maxX)
		local cy = math.clamp(y, minY, maxY)
		return UDim2.new(place.X.Scale, math.round(cx - area.X * place.X.Scale), place.Y.Scale, math.round(cy - area.Y * place.Y.Scale))
	end

	-- Full-height Left Sidebar OR Top Pill Bar
	local InitRailW = IsTopTabs and 0 or railWidthFor(CurrentTabWidth, SidebarCollapsed)
	local SidebarWideHeader = nil
	local SidebarNarrowHeader = nil
	local SidebarSearchWrap = nil
	local TabScrollTopExpanded = (Config.Search ~= false) and 98 or 54
	local TabScrollTopCollapsed = SidebarCollapsible and 88 or 52

	local TabFrame
	if IsTopTabs then
		Window.TopTabListLayout = Creator.List("x", 4)

		Window.TopTabButtonHolder = New("Frame", {
			Name = "TopTabButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 4, 0, 4),
			Window.TopTabListLayout,
		})

		Window.TabHolder = New("ScrollingFrame", {
			Name = "TopTabScroll",
			Size = UDim2.fromScale(1, 1),
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			Window.TopTabButtonHolder,
		})

		Window.TopTabPill = Creator.TactilePill(Window.TabHolder, {
			Name = "TopTabActivePill",
			Radius = 8,
			Ledge = 2,
			ZIndex = 2,
		})

		TabFrame = New("Frame", {
			Name = "TopTabFrame",
			Size = UDim2.new(1, -16, 0, TOP_TAB_H),
			Position = UDim2.fromOffset(8, TOP_HEADER_H),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 4,
			Parent = Content,
		}, {
			Window.TabHolder,
		})
	else
		-- TRUE SCRIPT CREATOR FULL-HEIGHT LEFT SIDEBAR!
		TabFrame = New("Frame", {
			Name = "SidebarFrame",
			Size = UDim2.new(0, InitRailW, 1, 0),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 4,
			Parent = Content,
		})

		SidebarWideHeader = New("Frame", {
			Name = "SidebarWideHeader",
			Size = UDim2.new(1, 0, 0, TabScrollTopExpanded),
			BackgroundTransparency = 1,
			Visible = not SidebarCollapsed,
			ZIndex = 5,
			Parent = TabFrame,
		})

		-- Interactive Search Trigger Pill right inside the Sidebar (Raycast / Linear / Script Creator!)
		if Config.Search ~= false then
			local searchStroke = Creator.Stroke("Line", 0, 1, "inner")
			local searchIcon = Icons.Image({ Icon = "search", Size = UDim2.fromOffset(14, 14), Colors = { "Faint" } }).IconFrame
			searchIcon.AnchorPoint = Vector2.new(0, 0.5)
			searchIcon.Position = UDim2.new(0, 10, 0.5, 0)
			searchIcon.ZIndex = 6

			local showKbd = UserInputService.KeyboardEnabled and not Creator.Touch

			local searchPlaceholder = New("TextLabel", {
				Text = "Search...",
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 30, 0.5, 0),
				Size = UDim2.new(1, showKbd and -76 or -38, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "Faint" },
			})

			local kbdBadge = New("TextLabel", {
				Text = "Ctrl K",
				FontFace = Creator.Mono(Enum.FontWeight.Medium),
				TextSize = 11,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -7, 0.5, 0),
				Size = UDim2.fromOffset(0, 19),
				AutomaticSize = Enum.AutomaticSize.X,
				Visible = showKbd,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "SubText", BackgroundColor3 = "Panel" },
			}, {
				Creator.Corner(5),
				Creator.Stroke("Line", 0, 1, "inner"),
				Creator.Pad(0, 6, 0, 6),
			})

			SidebarSearchWrap = New("TextButton", {
				Name = "SidebarSearchPill",
				Position = UDim2.fromOffset(12, 52),
				Size = UDim2.new(1, -20, 0, 34),
				Text = "",
				ZIndex = 5,
				Parent = SidebarWideHeader,
				ThemeTag = { BackgroundColor3 = "Recessed" },
			}, {
				Creator.Corner(9),
				searchStroke,
				searchIcon,
				searchPlaceholder,
				kbdBadge,
			})

			SidebarSearchWrap.MouseEnter:Connect(function()
				if Creator.CanHover() then
					Creator.Paint(searchStroke, "Color", "Strong", 8)
					Creator.Paint(searchPlaceholder, "TextColor3", "SubText", 8)
					Creator.Paint(searchIcon, "ImageColor3", "SubText", 8)
				end
			end)
			SidebarSearchWrap.MouseLeave:Connect(function()
				Creator.Paint(searchStroke, "Color", "Line", 6.5)
				Creator.Paint(searchPlaceholder, "TextColor3", "Faint", 6.5)
				Creator.Paint(searchIcon, "ImageColor3", "Faint", 6.5)
			end)
			SidebarSearchWrap.Activated:Connect(function()
				Window:OpenSearch()
			end)
		end

		-- Collapsed Narrow Sidebar Header (centered studs + expand button + search button)
		SidebarNarrowHeader = New("Frame", {
			Name = "SidebarNarrowHeader",
			Size = UDim2.new(1, 0, 0, TabScrollTopCollapsed),
			BackgroundTransparency = 1,
			Visible = SidebarCollapsed,
			ZIndex = 5,
			Parent = TabFrame,
		}, {
			Creator.List("y", 7, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
			Creator.Pad(14, 0, 4, 0),
		})

		local markOpts = {
			Image = (type(Config.Logo) == "string" and Config.Logo ~= "brick" and Config.Logo ~= "game") and Config.Logo or nil,
			ForceBrick = (Config.Logo == "brick" or Config.UseGameIcon == false),
			LayoutOrder = 1,
			ZIndex = 6,
			Parent = SidebarNarrowHeader,
		}
		Creator.GameMark(24, markOpts)

		-- Gliding active card pill (pure Script Creator $Raised + $Line — no heavy vertical bar!)
		Window.SidebarActivePill = New("Frame", {
			Name = "SidebarActivePill",
			Size = UDim2.new(1, 0, 0, 36),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 1,
			ThemeTag = { BackgroundColor3 = "Raised" },
		}, {
			Creator.Corner(9),
			Creator.Stroke("Line", 0, 1, "inner"),
		})

		Window.TabListFrame = New("Frame", {
			Name = "TabList",
			Size = SidebarCollapsed and UDim2.fromScale(1, 0) or UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Creator.List("y", 3),
		})

		-- Expanded mode keeps SidebarActivePill flush against the right ContentSheet edge (folder-tab look)
		-- while TabListFrame stays cleanly within the rail so badges/text never clip; collapsed mode centers cleanly.
		local SidebarContent = New("Frame", {
			Name = "SidebarContent",
			Position = UDim2.fromOffset(SidebarCollapsed and 10 or 12, 2),
			Size = UDim2.new(1, SidebarCollapsed and -20 or 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Window.SidebarActivePill,
			Window.TabListFrame,
		})
		Window.SidebarContent = SidebarContent

		local initTopY = SidebarCollapsed and TabScrollTopCollapsed or TabScrollTopExpanded
		Window.TabHolder = New("ScrollingFrame", {
			Name = "SidebarScroll",
			Position = UDim2.fromOffset(0, initTopY),
			Size = UDim2.new(1, 0, 1, -initTopY),
			ScrollBarThickness = 2,
			ScrollBarImageTransparency = 0.65,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			Parent = TabFrame,
		}, {
			Creator.Pad(0, 0, 14, 0),
			SidebarContent,
		})
	end
	Window.TabFrame = TabFrame

	-- Signature Floating Full-Height Canvas Sheet ($Canvas inset cleanly inside $Panel tray!)
	local sheetPos = IsTopTabs
		and UDim2.fromOffset(SHEET_INSET, TOP_HEADER_H + TOP_TAB_H + 2)
		or UDim2.fromOffset(InitRailW, SHEET_INSET)
	local sheetSize = IsTopTabs
		and UDim2.new(1, -SHEET_INSET * 2, 1, -(TOP_HEADER_H + TOP_TAB_H + SHEET_INSET + 2))
		or UDim2.new(1, -(InitRailW + SHEET_INSET), 1, -(SHEET_INSET * 2))

	Window.ContainerHolder = New("Frame", {
		Name = "Pages",
		Size = IsTopTabs and UDim2.new(1, -2, 1, -2) or UDim2.new(1, -2, 1, -(SHEET_HEADER_H + 1)),
		Position = IsTopTabs and UDim2.fromOffset(1, 1) or UDim2.fromOffset(1, SHEET_HEADER_H),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 3,
	})

	local ContentSheet = New("Frame", {
		Name = "ContentSheet",
		Position = sheetPos,
		Size = sheetSize,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = Content,
		ThemeTag = { BackgroundColor3 = "Canvas" },
	}, {
		Creator.Corner(Creator.Radius.Sheet),
		Creator.Stroke("Line", 0, 1, "inner"),
		Window.ContainerHolder,
	})
	Window.ContentSheet = ContentSheet
	Window.ContentBackground = ContentSheet
	Window.ContainerCanvas = Window.ContainerHolder

	-- TitleBar (builds Sidebar Brand + Sheet Header in Left mode, or single top bar in Top mode)
	Window.TitleBar = require(Components.TitleBar)({
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Icon = Config.Icon,
		Logo = Config.Logo,
		UseGameIcon = Config.UseGameIcon,
		Search = Config.Search,
		Parent = Content,
		SidebarWideParent = SidebarWideHeader,
		SheetParent = ContentSheet,
		Window = Window,
	})
	Window.TabRoller = Window.TitleBar.TabRoller

	-- Populate Narrow Sidebar icon buttons (no search button in collapsed rail for a clean icon dock)
	if not IsTopTabs and SidebarNarrowHeader and SidebarCollapsible then
		Window.TitleBar.MakeChromeButton({
			Name = "SidebarExpandBtn",
			Icon = "sidebar-open",
			IconSize = 15,
			Size = 32,
			Order = 2,
			Hint = "Expand sidebar",
			HintSide = "right",
			Parent = SidebarNarrowHeader,
			Callback = function()
				Window:ToggleSidebar()
			end,
		})
	end

	-- Floating Dock Pill face (shown inside the exact same morphing shell when minimized!)
	local Dock = New("TextButton", {
		Name = "DockPill",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Visible = false,
		Active = true,
		ZIndex = 10,
		Parent = Body,
	})

	if Config.MinimizeButtonImage then
		New("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			Image = Config.MinimizeButtonImage,
			ScaleType = Enum.ScaleType.Crop,
			BackgroundTransparency = 1,
			ZIndex = 11,
			Parent = Dock,
		}, { Creator.Corner(7) })
	else
		Creator.GameMark(24, {
			Image = (type(Config.Logo) == "string" and Config.Logo ~= "brick" and Config.Logo ~= "game") and Config.Logo or nil,
			ForceBrick = (Config.Logo == "brick" or Config.UseGameIcon == false),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			ZIndex = 11,
			Parent = Dock,
		})
	end

	local DockTitle = New("TextLabel", {
		Text = Config.Title,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Creator.TruncateMode,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 46, 0.5, 0),
		Size = UDim2.new(1, -82, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = 11,
		Parent = Dock,
		ThemeTag = { TextColor3 = "Text" },
	})

	local DockExpandIcon = Icons.Image({
		Icon = "maximize-2",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	DockExpandIcon.AnchorPoint = Vector2.new(1, 0.5)
	DockExpandIcon.Position = UDim2.new(1, -16, 0.5, 0)
	DockExpandIcon.ZIndex = 11
	DockExpandIcon.Parent = Dock

	Dock.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Creator.Paint(DockExpandIcon, "ImageColor3", "AccentText", 8)
		end
	end)
	Dock.MouseLeave:Connect(function()
		Creator.Paint(DockExpandIcon, "ImageColor3", "SubText", 6)
	end)

	local dockDragging = false
	local dockTargetPos = nil
	local suppressDockActivateUntil = 0

	-- Morph / State transitions (100% interruptible analytical springs!)
	function Window:Dock()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "docked" then
			Motion.unwrap(Holder)
			Holder.Visible = true
			Dock.Visible = true
			return
		end
		local wasHidden = Window.State == "hidden"
		if Window.State == "open" then
			savedHomePos = Holder.Position
		end
		Window.State = "docked"
		Window.Minimized = true
		ModalUnlock.Modal = false
		Overlay.DismissAll()
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end

		if wasHidden then
			Motion.unwrap(Holder)
			Motion.unwrap(Content)
			Content.Visible = false
		end

		Creator.Paint(DockExpandIcon, "ImageColor3", "SubText", 8, true)
		Holder.Visible = true
		if not wasHidden then
			Motion.leave(Content, { shift = Vector2.new(0, -12), speed = 8.2 })
		end
		Motion.spring(Holder, {
			Size = UDim2.fromOffset(pillW, PILL_H),
			Position = clampCenter(dockPos, Vector2.new(pillW, PILL_H)),
		}, Motion.Preset.Window)
		Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, PILL_H / 2) }, 5.5, 1)
		Motion.enter(Dock, { shift = Vector2.new(0, 10), delay = wasHidden and 0 or 0.12, speed = 6.0 })

		if not minimizeNotifShown then
			minimizeNotifShown = true
			local keyName = (Library.MinimizeKeybind and Library.MinimizeKeybind.Value) or Library.MinimizeKey.Name
			Library:Notify({
				Title = Config.Title,
				Content = "Minimized to pill. Click the pill or press " .. tostring(keyName) .. " to restore.",
				Duration = 4,
			})
		end
	end

	function Window:Restore()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "open" then
			return
		end
		local wasDocked = Window.State == "docked"
		if wasDocked then
			dockPos = Holder.Position
		end
		Window.State = "open"
		Window.Minimized = false
		ModalUnlock.Modal = true

		Holder.Visible = true
		Content.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)

		if wasDocked then
			Motion.leave(Dock, { shift = Vector2.new(0, 8), speed = 9.0 })
			Motion.spring(Holder, {
				Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
				Position = clampCenter(savedHomePos, currentSize),
			}, Motion.Preset.Window)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, Creator.Radius.Window) }, 5.5, 1)
			Motion.enter(Content, { shift = Vector2.new(0, 14), delay = 0.08, speed = 5.4 })
		else
			Motion.unwrap(Dock)
			Motion.unwrap(Content)
			Dock.Visible = false
			Content.Visible = true
			BodyCorner.CornerRadius = UDim.new(0, Creator.Radius.Window)
			Holder.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
			Holder.Position = clampCenter(savedHomePos, currentSize)
			Motion.enter(Holder, { shift = Vector2.new(0, 18), speed = 5.6 })
		end
	end

	function Window:Hide()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "hidden" then
			return
		end
		if Window.State == "open" then
			savedHomePos = Holder.Position
		elseif Window.State == "docked" then
			dockPos = Holder.Position
		end
		Window.State = "hidden"
		Window.Minimized = true
		ModalUnlock.Modal = false
		Overlay.DismissAll()
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end
		Motion.unwrap(Dock)
		Motion.unwrap(Content)
		Motion.leave(Holder, { shift = Vector2.new(0, 18), speed = 7.2 })
	end

	function Window:Minimize()
		if Window.State == "open" then
			if Window.UseDockPill then
				Window:Dock()
			else
				Window:Hide()
			end
		else
			Window:Restore()
		end
	end

	function Window:Toggle()
		Window:Minimize()
	end

	Window.Maximize = function(Value, NoPos, Instant)
		if Window.State ~= "open" then
			Window:Restore()
		end
		Value = not not Value
		Window.Maximized = Value
		if Window.TitleBar and Window.TitleBar.MaxButton then
			Window.TitleBar.MaxButton.SetIcon(Value and "minimize-2" or "maximize-2")
		end

		local area = Overlay.Area()
		if Value then
			savedRestoreSize = currentSize
			savedHomePos = Holder.Position
			currentSize = Vector2.new(math.max(MIN_W, area.X - 24), math.max(MIN_H, area.Y - 24))
		else
			currentSize = savedRestoreSize
		end

		Window.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
		local goalSize = UDim2.fromOffset(currentSize.X, currentSize.Y)
		local goalPos = Value and UDim2.fromScale(0.5, 0.5) or clampCenter(savedHomePos, currentSize)

		if Instant or Creator.IsReducedMotion() then
			Motion.set(Content, { Size = goalSize })
			Motion.set(Holder, NoPos and { Size = goalSize } or { Size = goalSize, Position = goalPos })
		else
			Motion.spring(Content, { Size = goalSize }, Motion.Preset.Smooth)
			Motion.spring(Holder, NoPos and { Size = goalSize } or { Size = goalSize, Position = goalPos }, Motion.Preset.Smooth)
		end
	end

	-- Smooth drag on BOTH Sheet Header and Sidebar Brand!
	local function bindDrag(handle)
		if not handle then
			return
		end
		Creator.Drag(handle, {
			threshold = 3,
			begin = function()
				if Window.Maximized then
					Window.Maximize(false, true, true)
				end
				return Holder.Position
			end,
			move = function(origin, delta)
				local nextPos = clampCenter(origin + UDim2.fromOffset(delta.X, delta.Y), currentSize)
				Motion.spring(Holder, { Position = nextPos }, 11, 1)
			end,
			finish = function()
				savedHomePos = Holder.Position
			end,
		})
	end
	bindDrag(Window.TitleBar.SheetHeader)
	bindDrag(Window.TitleBar.SidebarBrand)

	Creator.Drag(Dock, {
		threshold = 6,
		press = function()
			dockDragging = false
			dockTargetPos = nil
			suppressDockActivateUntil = 0
		end,
		begin = function()
			dockDragging = true
			dockTargetPos = Holder.Position
			return Holder.Position
		end,
		move = function(origin, delta)
			local nextPos = clampCenter(origin + UDim2.fromOffset(delta.X, delta.Y), Vector2.new(pillW, PILL_H))
			dockTargetPos = nextPos
			Motion.spring(Holder, { Position = nextPos }, 11, 1)
		end,
		finish = function(dist, dragged, cancelled)
			local wasDragging = dockDragging or dragged == true
			dockDragging = false
			if wasDragging then
				dockPos = dockTargetPos or Holder.Position
				dockTargetPos = nil
				suppressDockActivateUntil = os.clock() + 0.2
				return
			end
			dockTargetPos = nil
			if cancelled then
				suppressDockActivateUntil = os.clock() + 0.2
				return
			end
			if Window.State == "docked" and (dist or 0) < 6 then
				suppressDockActivateUntil = os.clock() + 0.2
				Window:Restore()
			end
		end,
	})

	Dock.Activated:Connect(function()
		if Window.State ~= "docked" or dockDragging or os.clock() < suppressDockActivateUntil then
			return
		end
		Window:Restore()
	end)

	-- Script Creator's iconic 45-degree corner resize grip
	local ResizeGrip = New("TextButton", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 20,
		Parent = Content,
	})

	local gripLines = {}
	for i, len in ipairs({ 11, 6 }) do
		gripLines[i] = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -5 - i * 2, 1, -5 - i * 2),
			Rotation = -45,
			Size = UDim2.fromOffset(len, 1.5),
			ZIndex = 21,
			Parent = ResizeGrip,
			ThemeTag = { BackgroundColor3 = "Strong" },
		}, { Creator.Round() })
	end

	ResizeGrip.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		for _, ln in ipairs(gripLines) do
			Creator.Paint(ln, "BackgroundColor3", "Accent", 8)
		end
	end)
	ResizeGrip.MouseLeave:Connect(function()
		for _, ln in ipairs(gripLines) do
			Creator.Paint(ln, "BackgroundColor3", "Strong", 6)
		end
	end)

	Creator.Drag(ResizeGrip, {
		threshold = 0,
		begin = function()
			Window.Maximized = false
			return { size = currentSize, pos = Holder.Position }
		end,
		move = function(origin, delta)
			local area = Overlay.Area()
			local maxW = math.max(MIN_W, area.X - 20)
			local maxH = math.max(MIN_H, area.Y - 24)
			local newW = math.clamp(math.round(origin.size.X + delta.X), math.min(MIN_W, maxW), maxW)
			local newH = math.clamp(math.round(origin.size.Y + delta.Y), math.min(MIN_H, maxH), maxH)
			currentSize = Vector2.new(newW, newH)
			Window.Size = UDim2.fromOffset(newW, newH)
			Window.BaseSize = Window.Size
			local nextPos = origin.pos + UDim2.fromOffset((newW - origin.size.X) * 0.5, (newH - origin.size.Y) * 0.5)
			Motion.set(Content, { Size = Window.Size })
			Motion.set(Holder, { Size = Window.Size, Position = nextPos })
		end,
		finish = function()
			savedHomePos = Holder.Position
		end,
	})

	function Window:_OnScaleChanged()
		local area = Overlay.Area()
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		if Window.State == "open" then
			local fitW = math.min(currentSize.X, math.max(320, area.X - 16))
			local fitH = math.min(currentSize.Y, math.max(260, area.Y - 20))
			if math.abs(fitW - currentSize.X) > 1 or math.abs(fitH - currentSize.Y) > 1 then
				currentSize = Vector2.new(math.round(fitW), math.round(fitH))
				Window.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
				Motion.set(Content, { Size = Window.Size })
				Motion.set(Holder, { Size = Window.Size })
			end
			Holder.Position = clampCenter(Holder.Position, currentSize)
		elseif Window.State == "docked" then
			Holder.Position = clampCenter(Holder.Position, Vector2.new(pillW, PILL_H))
		end
	end

	Creator.AddSignal(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end

		if
			Config.Search ~= false
			and Window.State == "open"
			and input.KeyCode == Enum.KeyCode.K
			and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl))
		then
			Window:OpenSearch()
			return
		end

		if processed then
			return
		end

		if type(Library.MinimizeKeybind) == "table" and Library.MinimizeKeybind.Type == "Keybind" then
			if input.KeyCode.Name == Library.MinimizeKeybind.Value then
				Window:Minimize()
			end
		elseif input.KeyCode == Library.MinimizeKey then
			Window:Minimize()
		end
	end)

	local DialogModule = require(Components.Dialog):Init(Window)
	function Window:Dialog(DialogConfig)
		DialogConfig = DialogConfig or {}
		local buttonsCfg = DialogConfig.Buttons or {}

		-- Detect whether this dialog has a Primary CTA so secondary Danger buttons stay soft & balanced
		local hasPrimary = false
		local hasDanger = false
		for idx, cfg in ipairs(buttonsCfg) do
			local v = cfg.Variant
			if not v and idx == 1 and #buttonsCfg > 1 then
				v = "Primary"
			end
			if v == "Primary" or v == "Accent" then
				hasPrimary = true
			elseif v == "Danger" then
				hasDanger = true
			end
		end

		local inferredTone = DialogConfig.Tone
		if not inferredTone and not DialogConfig.Icon then
			if hasDanger and not hasPrimary then
				inferredTone = "danger"
			end
		end

		local Dialog = DialogModule:Create({
			Icon = DialogConfig.Icon,
			Tone = inferredTone,
			Color = DialogConfig.Color,
			Accent = DialogConfig.Accent,
		})
		Dialog.Title.Text = DialogConfig.Title or "Dialog"

		if DialogConfig.Content and DialogConfig.Content ~= "" then
			local ContentLabel = New("TextLabel", {
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				Text = DialogConfig.Content or "",
				RichText = true,
				TextSize = 14,
				LineHeight = 1.28,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				ZIndex = 243,
				Parent = Dialog.Body,
				ThemeTag = { TextColor3 = "SubText" },
			})
			Dialog.ContentLabel = ContentLabel
		end

		for idx, ButtonCfg in ipairs(buttonsCfg) do
			local variant = ButtonCfg.Variant
			if not variant and idx == 1 and #buttonsCfg > 1 then
				variant = "Primary"
			end
			local softDanger = (variant == "Danger" and hasPrimary and ButtonCfg.Solid ~= true)
			Dialog:Button(ButtonCfg.Title, ButtonCfg.Callback, variant, {
				Icon = ButtonCfg.Icon,
				Color = ButtonCfg.Color,
				Solid = ButtonCfg.Solid,
				Soft = ButtonCfg.Soft == true or softDanger,
			})
		end

		Dialog:Open()
		return Dialog
	end

	function Window:Tag(TagConfig)
		return self.TitleBar:AddTag(TagConfig)
	end

	function Window:SetTitle(Text)
		self.TitleBar:SetTitle(Text)
		local str = tostring(Text or "")
		DockTitle.Text = str
		computePillWidth(str, true)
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

	function Window:SetSidebarCollapsed(Collapsed, InstantMove)
		if IsTopTabs then
			return
		end
		Collapsed = not not Collapsed
		Window.SidebarCollapsed = Collapsed
		Window.TabWidth = Collapsed and Window.CollapsedTabWidth or Window.ExpandedTabWidth
		Creator.HideHint()

		local railW = railWidthFor(Window.TabWidth, Collapsed)
		local tabSize = UDim2.new(0, railW, 1, 0)
		local nextSheetPos = UDim2.fromOffset(railW, SHEET_INSET)
		local nextSheetSize = UDim2.new(1, -(railW + SHEET_INSET), 1, -(SHEET_INSET * 2))
		local nextTopY = Collapsed and TabScrollTopCollapsed or TabScrollTopExpanded

		if SidebarWideHeader and SidebarNarrowHeader then
			if InstantMove or Creator.IsReducedMotion() then
				SidebarWideHeader.Visible = not Collapsed
				SidebarNarrowHeader.Visible = Collapsed
			elseif Collapsed then
				Motion.leave(SidebarWideHeader, { shift = Vector2.new(-20, 0), speed = 7.5 })
				Motion.enter(SidebarNarrowHeader, { shift = Vector2.new(-10, 0), delay = 0.08, speed = 6 })
			else
				Motion.leave(SidebarNarrowHeader, { shift = Vector2.new(-10, 0), speed = 8 })
				Motion.enter(SidebarWideHeader, { shift = Vector2.new(-20, 0), delay = 0.06, speed = 5.5 })
			end
		end

		if Window.SidebarContent then
			Window.SidebarContent.Position = UDim2.fromOffset(Collapsed and 10 or 12, 2)
			Window.SidebarContent.Size = UDim2.new(1, Collapsed and -20 or 0, 0, 0)
		end
		if Window.TabListFrame then
			Window.TabListFrame.Size = Collapsed and UDim2.fromScale(1, 0) or UDim2.new(1, -12, 0, 0)
		end

		if InstantMove or Creator.IsReducedMotion() then
			Motion.set(TabFrame, { Size = tabSize })
			Motion.set(ContentSheet, { Position = nextSheetPos, Size = nextSheetSize })
			Motion.set(Window.TabHolder, { Position = UDim2.fromOffset(0, nextTopY), Size = UDim2.new(1, 0, 1, -nextTopY) })
		else
			Motion.spring(TabFrame, { Size = tabSize }, 4.6, 0.9)
			Motion.spring(ContentSheet, { Position = nextSheetPos, Size = nextSheetSize }, 4.6, 0.9)
			Motion.spring(Window.TabHolder, { Position = UDim2.fromOffset(0, nextTopY), Size = UDim2.new(1, 0, 1, -nextTopY) }, 4.8, 0.92)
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
		local parentContainer = IsTopTabs and Window.TopTabButtonHolder or Window.TabListFrame
		local Tab = TabModule:New(TabConfig.Title, TabConfig.Icon, parentContainer, TabConfig)
		if TabConfig.Badge then
			Tab:AddBadge(TabConfig.Badge)
		end
		return Tab
	end

	function Window:SelectTab(Tab, InstantSelect)
		TabModule:SelectTab(Tab, InstantSelect)
	end

	-- Global Quick Search Palette (Ctrl+K or Sidebar Search pill)
	local activeSearchClose = nil
	function Window:OpenSearch()
		if activeSearchClose then
			activeSearchClose()
			return
		end
		if not Overlay.Root then
			return
		end
		Overlay.DismissAll()

		local shade = New("TextButton", {
			Name = "SearchShade",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 230,
			Parent = Overlay.Root,
		})

		local card = New("Frame", {
			Name = "SearchPalette",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.16, 0),
			Size = UDim2.fromOffset(440, 320),
			ClipsDescendants = true,
			Active = true,
			ZIndex = 231,
			Parent = Overlay.Root,
			ThemeTag = { BackgroundColor3 = "Elevated" },
		}, {
			Creator.Corner(14),
		})
		Creator.Depth(card, { useUIShadow = true })

		local searchIcon = Icons.Image({ Icon = "search", Size = UDim2.fromOffset(16, 16), Colors = { "AccentText" } }).IconFrame
		searchIcon.AnchorPoint = Vector2.new(0, 0.5)
		searchIcon.Position = UDim2.new(0, 14, 0.5, 0)
		searchIcon.ZIndex = 233

		local box = New("TextBox", {
			PlaceholderText = "Jump to any tab or control...",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -54, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 233,
			ThemeTag = { TextColor3 = "Text", PlaceholderColor3 = "Faint" },
		})

		New("Frame", {
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundTransparency = 1,
			ZIndex = 232,
			Parent = card,
		}, { searchIcon, box })

		New("Frame", {
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 0, 1),
			ZIndex = 232,
			Parent = card,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local listHolder = New("Frame", {
			Name = "SearchList",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 234,
		}, {
			Creator.List("y", 2),
		})

		local hoverGlow = New("Frame", {
			Name = "SearchGlow",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			ZIndex = 233,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, { Creator.Corner(8) })

		-- Inner content wrapper inside ScrollingFrame so rows & hoverGlow keep generous clearance from the scrollbar
		-- (Roblox ScrollingFrame UIPadding does not shrink Scale=1 children reliably when AutomaticCanvasSize=Y).
		local searchContent = New("Frame", {
			Name = "SearchContent",
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.new(1, -22, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 233,
		}, {
			hoverGlow,
			listHolder,
		})

		local scroll = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 47),
			Size = UDim2.new(1, -4, 1, -47),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.45,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ZIndex = 232,
			Parent = card,
		}, {
			Creator.Pad(0, 0, 8, 0),
			searchContent,
		})

		local emptyLbl = New("TextLabel", {
			Text = "No matching controls",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			Size = UDim2.new(1, 0, 0, 56),
			Position = UDim2.fromOffset(0, 47),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 235,
			Parent = card,
			ThemeTag = { TextColor3 = "Faint" },
		})

		-- Index live Toggle objects by Frame so Quick Search can toggle them directly in-place!
		local toggleByFrame = {}
		for _, opt in next, Library.Options or {} do
			if type(opt) == "table" and opt.Type == "Toggle" and opt.Frame then
				toggleByFrame[opt.Frame] = opt
			end
		end

		local entries = {}
		for _, tab in ipairs(TabModule.Tabs) do
			table.insert(entries, {
				Title = tab.Name,
				Sub = "Tab",
				Icon = tab.IconName or "layers",
				IsTab = true,
				PinKey = "tab::" .. tab.Name,
				Jump = function()
					TabModule:SelectTab(tab.Index)
				end,
			})
			local function scanContainer(container, subTabObj)
				if not container then
					return
				end
				for _, desc in ipairs(container:GetDescendants()) do
					if desc:IsA("TextLabel") and desc.Name == "_ElementTitle" and desc.Text ~= "" then
						local rowBtn = desc:FindFirstAncestorOfClass("TextButton") or desc.Parent
						local cleanTitle = desc.Text:gsub("<[^>]->", "")
						local subLabel = subTabObj and (tab.Name .. " › " .. subTabObj.Name) or tab.Name
						local toggleOpt = toggleByFrame[rowBtn]
						table.insert(entries, {
							Title = cleanTitle,
							Sub = subLabel,
							Icon = toggleOpt and "toggle-right" or "sliders-horizontal",
							ToggleOpt = toggleOpt,
							PinKey = subLabel .. "::" .. cleanTitle,
							Jump = function()
								TabModule:SelectTab(tab.Index)
								if subTabObj then
									tab:SelectSubTab(subTabObj)
								end
								task.delay(0.12, function()
									if rowBtn and rowBtn.Parent then
										local scroller = subTabObj and subTabObj.ContainerFrame or tab.ContainerFrame
										if scroller and scroller:IsA("ScrollingFrame") then
											local relY = (rowBtn.AbsolutePosition.Y - scroller.AbsolutePosition.Y) / math.max(Creator.Scale, 0.25) + scroller.CanvasPosition.Y - 40
											Motion.spring(scroller, { CanvasPosition = Vector2.new(0, math.max(0, relY)) }, Motion.Preset.Smooth)
										end
									end
								end)
							end,
						})
					end
				end
			end
			if tab.HasSubTabs then
				for _, sub in ipairs(tab.SubTabOrder) do
					scanContainer(sub.ContainerFrame, sub)
				end
			else
				scanContainer(tab.ContainerFrame, nil)
			end
		end

		local closed = false
		local popOverlay
		local searchKeyConn = nil
		local function closeSearch()
			if closed then
				return
			end
			closed = true
			activeSearchClose = nil
			if searchKeyConn then
				searchKeyConn:Disconnect()
				searchKeyConn = nil
			end
			if popOverlay then
				popOverlay()
			end
			Motion.spring(shade, { BackgroundTransparency = 1 }, 7, 1, function()
				if shade and shade.Parent then
					shade:Destroy()
				end
			end)
			Motion.leave(card, {
				shift = Vector2.new(0, -10),
				speed = 8,
				done = function()
					if card and card.Parent then
						card:Destroy()
					end
				end,
			})
		end
		activeSearchClose = closeSearch
		popOverlay = Overlay.Push(closeSearch)
		shade.Activated:Connect(closeSearch)

		local rowButtons = {}
		local matchedItems = {}
		local focusIdx = 1

		local function moveSearchGlow(idx, instant)
			if #rowButtons == 0 then
				Motion.spring(hoverGlow, { BackgroundTransparency = 1 }, 8, 1)
				return
			end
			focusIdx = math.clamp(idx, 1, #rowButtons)
			local y = (focusIdx - 1) * 38
			local goal = { Position = UDim2.fromOffset(0, y), BackgroundTransparency = 0 }
			if instant then
				Motion.set(hoverGlow, goal)
			else
				Motion.spring(hoverGlow, goal, 7.8, 0.88)
			end
			local viewH = scroll.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
			if viewH > 0 then
				if y < scroll.CanvasPosition.Y then
					Motion.spring(scroll, { CanvasPosition = Vector2.new(0, y) }, 7, 1)
				elseif y + 36 > scroll.CanvasPosition.Y + viewH - 12 then
					Motion.spring(scroll, { CanvasPosition = Vector2.new(0, y + 48 - viewH) }, 7, 1)
				end
			end
		end

		local function rebuild(query, instantSize)
			for _, b in ipairs(rowButtons) do
				b:Destroy()
			end
			table.clear(rowButtons)
			table.clear(matchedItems)
			scroll.CanvasPosition = Vector2.zero
			local q = string.lower((query or ""):match("^%s*(.-)%s*$") or "")

			-- Float pinned/favorited controls to the top of Quick Search!
			local ordered = {}
			for _, item in ipairs(entries) do
				if Window._PinnedControls[item.PinKey] then
					table.insert(ordered, item)
				end
			end
			for _, item in ipairs(entries) do
				if not Window._PinnedControls[item.PinKey] then
					table.insert(ordered, item)
				end
			end

			local shown = 0
			for _, item in ipairs(ordered) do
				local hay = string.lower(item.Title .. " " .. item.Sub)
				if q == "" or string.find(hay, q, 1, true) then
					shown += 1
					if shown <= 36 then
						local rowIndex = shown
						local isPinned = Window._PinnedControls[item.PinKey] == true
						local hasToggle = item.ToggleOpt ~= nil

						local rBtn = New("TextButton", {
							Size = UDim2.new(1, 0, 0, 36),
							BackgroundTransparency = 1,
							LayoutOrder = rowIndex,
							ZIndex = 235,
							Parent = listHolder,
						}, {
							Creator.Pad(0, 10, 0, 12),
						})
						local ico = Icons.Image({ Icon = item.Icon, Size = UDim2.fromOffset(15, 15), Colors = { "SubText" } }).IconFrame
						ico.AnchorPoint = Vector2.new(0, 0.5)
						ico.Position = UDim2.new(0, 0, 0.5, 0)
						ico.ZIndex = 236
						ico.Parent = rBtn

						local rightUsed = 28 -- Star pin button width + gap
						if hasToggle then
							rightUsed += 40 -- Mini inline toggle pill + gap
						end

						-- Pin / Favorite Star button (floats control to top of Ctrl+K Quick Search!)
						local starIcon = Icons.Image({
							Icon = "star",
							Size = UDim2.fromOffset(13, 13),
							Colors = { isPinned and "Warning" or "Faint" },
						}).IconFrame
						starIcon.AnchorPoint = Vector2.new(0.5, 0.5)
						starIcon.Position = UDim2.fromScale(0.5, 0.5)
						starIcon.ImageTransparency = isPinned and 0 or 0.35
						starIcon.ZIndex = 238

						local starBtn = New("TextButton", {
							Name = "PinBtn",
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, 0, 0.5, 0),
							Size = UDim2.fromOffset(22, 22),
							BackgroundTransparency = 1,
							Text = "",
							ZIndex = 237,
							Parent = rBtn,
							ThemeTag = { BackgroundColor3 = "Raised" },
						}, {
							Creator.Corner(6),
							starIcon,
						})
						starBtn.MouseEnter:Connect(function()
							if Creator.CanHover() then
								Motion.spring(starBtn, { BackgroundTransparency = 0.2 }, 8, 1)
								Motion.spring(starIcon, { ImageTransparency = 0 }, 8, 1)
							end
						end)
						starBtn.MouseLeave:Connect(function()
							Motion.spring(starBtn, { BackgroundTransparency = 1 }, 6.5, 1)
							if not Window._PinnedControls[item.PinKey] then
								Motion.spring(starIcon, { ImageTransparency = 0.35 }, 6.5, 1)
							end
						end)
						starBtn.Activated:Connect(function()
							if Window._PinnedControls[item.PinKey] then
								Window._PinnedControls[item.PinKey] = nil
							else
								Window._PinnedControls[item.PinKey] = true
							end
							rebuild(box.Text, false)
						end)

						-- Inline mini live Toggle pill (toggle right inside Ctrl+K without closing!)
						local miniSync = nil
						if hasToggle then
							local tOpt = item.ToggleOpt
							local miniKnob = New("Frame", {
								AnchorPoint = Vector2.new(0, 0.5),
								Size = UDim2.fromOffset(12, 12),
								Position = UDim2.new(0, 3, 0.5, 0),
								ZIndex = 239,
								ThemeTag = { BackgroundColor3 = "ToggleSlider" },
							}, { Creator.Round() })

							local miniTrack = New("TextButton", {
								Name = "InlineToggle",
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -28, 0.5, 0),
								Size = UDim2.fromOffset(32, 18),
								Text = "",
								ZIndex = 238,
								Parent = rBtn,
								ThemeTag = { BackgroundColor3 = "Hover" },
							}, {
								Creator.Round(),
								Creator.Stroke("Strong", 0.35, 1, "inner"),
								miniKnob,
							})

							local function syncMini(instant)
								local on = tOpt.Value == true
								local t = Creator.GetTheme()
								local trackCol, knobCol
								if on then
									trackCol, knobCol = Creator.SolidTone(t.Accent, true)
								else
									trackCol, knobCol = t.Hover, t.ToggleSlider
								end
								local kPos = on and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
								if instant or Creator.IsReducedMotion() then
									Motion.set(miniTrack, { BackgroundColor3 = trackCol })
									Motion.set(miniKnob, { BackgroundColor3 = knobCol, Position = kPos })
								else
									Motion.spring(miniTrack, { BackgroundColor3 = trackCol }, 8, 1)
									Motion.spring(miniKnob, { BackgroundColor3 = knobCol, Position = kPos }, 7.5, 0.78)
								end
							end
							syncMini(true)
							miniSync = syncMini

							miniTrack.Activated:Connect(function()
								tOpt:SetValue(not tOpt.Value)
								syncMini(false)
							end)
						end
						item._SyncMini = miniSync

						local subW = hasToggle and 68 or 96
						New("TextLabel", {
							Text = item.Title,
							FontFace = Creator.Font(Enum.FontWeight.Medium),
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Creator.TruncateMode,
							Position = UDim2.fromOffset(24, 0),
							Size = UDim2.new(1, -(24 + rightUsed + subW + 8), 1, 0),
							BackgroundTransparency = 1,
							ZIndex = 236,
							Parent = rBtn,
							ThemeTag = { TextColor3 = "Text" },
						})

						New("TextLabel", {
							Text = isPinned and ("★ " .. item.Sub) or item.Sub,
							FontFace = Creator.Font(Enum.FontWeight.Medium),
							TextSize = 12,
							TextXAlignment = Enum.TextXAlignment.Right,
							TextTruncate = Creator.TruncateMode,
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, -(rightUsed + 4), 0.5, 0),
							Size = UDim2.fromOffset(subW, 17),
							BackgroundTransparency = 1,
							ZIndex = 236,
							Parent = rBtn,
							ThemeTag = { TextColor3 = isPinned and "Warning" or "SubText" },
						})

						rBtn.MouseEnter:Connect(function()
							if Creator.CanHover() then
								moveSearchGlow(rowIndex, false)
							end
						end)
						rBtn.Activated:Connect(function()
							closeSearch()
							item.Jump()
						end)
						table.insert(rowButtons, rBtn)
						table.insert(matchedItems, item)
					end
				end
			end
			emptyLbl.Visible = shown == 0
			moveSearchGlow(1, true)
			local desiredH = math.clamp(58 + math.max(1, math.min(shown, 7)) * 38, 112, 326)
			if instantSize then
				Motion.set(card, { Size = UDim2.fromOffset(440, desiredH) })
			else
				Motion.spring(card, { Size = UDim2.fromOffset(440, desiredH) }, Motion.Preset.Smooth)
			end
		end

		searchKeyConn = UserInputService.InputBegan:Connect(function(input)
			if closed or #matchedItems == 0 then
				return
			end
			if input.KeyCode == Enum.KeyCode.Down then
				moveSearchGlow(focusIdx + 1, false)
			elseif input.KeyCode == Enum.KeyCode.Up then
				moveSearchGlow(focusIdx - 1, false)
			elseif input.KeyCode == Enum.KeyCode.Tab and not UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				local item = matchedItems[focusIdx]
				if item and item.ToggleOpt then
					item.ToggleOpt:SetValue(not item.ToggleOpt.Value)
					if item._SyncMini then
						item._SyncMini(false)
					end
				end
			end
		end)

		box:GetPropertyChangedSignal("Text"):Connect(function()
			rebuild(box.Text)
		end)
		box.FocusLost:Connect(function(entered)
			if entered and matchedItems[focusIdx] then
				local target = matchedItems[focusIdx]
				closeSearch()
				target.Jump()
			end
		end)

		rebuild("", true)
		Motion.spring(shade, { BackgroundTransparency = 0.45 }, 6, 1)
		Motion.enter(card, {
			shift = Vector2.new(0, -14),
			speed = 6.2,
			done = function()
				if not closed and UserInputService.KeyboardEnabled then
					pcall(box.CaptureFocus, box)
				end
			end,
		})
	end

	function Window:PlayUnload(onDone)
		if finishEntrance then
			finishEntrance(true)
			finishEntrance = nil
		end
		local doneCalled = false
		local function finish()
			if doneCalled then
				return
			end
			doneCalled = true
			if type(onDone) == "function" then
				pcall(onDone)
			end
		end

		if Creator.IsReducedMotion() or not Holder or not Holder.Parent or not Holder.Visible then
			finish()
			return
		end

		-- Stop any active drag/resize/content springs and lock input immediately
		ModalUnlock.Modal = false
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end

		local isDocked = (Window.State == "docked")
		local activeFace = isDocked and Dock or Content
		local hiddenFace = isDocked and Content or Dock
		Motion.unwrap(hiddenFace)
		hiddenFace.Visible = false

		-- Phase 1 (0–110ms): Fade text & controls cleanly INSIDE the opaque matte Body
		-- so zero bright text ever lingers as a ghost over the game world!
		Motion.leave(activeFace, {
			shift = Vector2.new(0, 10),
			speed = 11.5,
			done = function()
				if activeFace and activeFace.Parent then
					activeFace.Visible = false
				end
			end,
		})

		-- Phase 2 (55ms+): Smoothly fold the solid matte shell inward (inverse of opening morph)
		-- while rim & shadow melt away, then fade the empty rounded capsule cleanly to 0.
		local depthFade = Motion.value(1, function(v)
			fadeDepth(v)
		end):tie(Holder)

		task.delay(0.055, function()
			if doneCalled or not Holder or not Holder.Parent then
				return
			end
			local curPos = Holder.Position
			local shrinkSize = isDocked and UDim2.fromOffset(36, 36) or UDim2.fromOffset(56, 56)
			local shrinkRadius = isDocked and 18 or 20
			depthFade:to(0, 7.5, 1)
			Motion.spring(Holder, {
				Size = shrinkSize,
				Position = UDim2.new(curPos.X.Scale, curPos.X.Offset, curPos.Y.Scale, curPos.Y.Offset + 12),
			}, 4.8, 1)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, shrinkRadius) }, 5.5, 1)
		end)

		task.delay(0.13, function()
			if doneCalled or not Body or not Body.Parent then
				return
			end
			if activeFace and activeFace.Parent then
				Motion.unwrap(activeFace)
				activeFace.Visible = false
			end
			Motion.spring(Body, { BackgroundTransparency = 1 }, 7.8, 1, finish)
		end)

		-- Failsafe guarantee so teardown always completes cleanly
		task.delay(0.45, finish)
	end

	function Window:Destroy(Instant)
		Library:Destroy(Instant)
	end

	-- Signature Script Creator Logo Brick -> Window morph entrance!
	if not Creator.IsReducedMotion() then
		entranceActive = true
		Content.Visible = false
		Holder.Size = UDim2.fromOffset(BRICK_SIZE, BRICK_SIZE)
		BodyCorner.CornerRadius = UDim.new(0, 18)
		Body.BackgroundTransparency = 1
		fadeDepth(0)

		local brick = Creator.Studs(BRICK_SIZE, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -54),
			ZIndex = 12,
			Parent = Holder,
		})
		local brickStuds = {}
		for _, child in ipairs(brick.Root:GetChildren()) do
			if child:IsA("Frame") then
				table.insert(brickStuds, { child, child.Size })
				child.Size = UDim2.new()
			end
		end
		brick.Root.BackgroundTransparency = 1
		brick.Root.Rotation = -10

		Motion.spring(brick.Root, { Position = UDim2.fromScale(0.5, 0.5), Rotation = 0 }, 4.2, 0.62)
		Motion.spring(brick.Root, { BackgroundTransparency = 0 }, 8, 1)
		for idx, entry in ipairs(brickStuds) do
			task.delay(0.08 + idx * 0.035, function()
				if entranceActive and entry[1] and entry[1].Parent then
					Motion.spring(entry[1], { Size = entry[2] }, 6.0, 0.52)
				end
			end)
		end

		finishEntrance = function(snapOnly)
			if not entranceActive then
				return
			end
			entranceActive = false
			if not Holder or not Holder.Parent then
				return
			end
			Body.BackgroundTransparency = 0
			for _, entry in ipairs(brickStuds) do
				if entry[1] and entry[1].Parent then
					if snapOnly then
						entry[1].BackgroundTransparency = 1
					else
						Motion.spring(entry[1], {
							BackgroundTransparency = 1,
							Size = UDim2.fromOffset(entry[2].X.Offset * 1.6, entry[2].Y.Offset * 1.6),
						}, 6.5, 1)
					end
				end
			end
			if snapOnly then
				if brick.Root and brick.Root.Parent then
					brick.Root:Destroy()
				end
				Motion.set(Body, { BackgroundColor3 = Creator.GetThemeProperty("Panel") })
				fadeDepth(1)
				return
			end
			Motion.set(Body, { BackgroundColor3 = Creator.GetThemeProperty("Accent") })
			Motion.spring(brick.Root, { BackgroundTransparency = 1 }, 8, 1, function()
				if brick.Root and brick.Root.Parent then
					brick.Root:Destroy()
				end
			end)
			Motion.spring(Body, { BackgroundColor3 = Creator.GetThemeProperty("Panel") }, 4.2, 1)
			fadeDepth(1)
			if Window.State ~= "open" then
				return
			end
			Motion.spring(Holder, { Size = UDim2.fromOffset(currentSize.X, currentSize.Y) }, 3.4, 0.85)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, Creator.Radius.Window) }, 4.5, 1)
			Motion.enter(Content, { shift = Vector2.new(0, 20), delay = 0.12, speed = 4.2 })
		end

		task.delay(0.36, function()
			if finishEntrance then
				finishEntrance(false)
			end
		end)
	end

	return Window
end
