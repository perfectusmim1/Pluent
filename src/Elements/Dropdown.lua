-- Unfolding spring Dropdown via Overlay with gliding hover glow, keyboard navigation (Up/Down/Enter/Esc),
-- rotating chevron, focus-ring search bar, pinned Select All / Deselect All, icons/colors, and zero-blur fades.

local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

local ROW_H = 34

local function NormalizeOption(RawItem, Config)
	if type(RawItem) == "table" then
		local val = RawItem.Value
		if val == nil then
			val = RawItem.Id or RawItem.Name or RawItem.Label or RawItem.Title or tostring(RawItem)
		end
		local label = RawItem.Label or RawItem.Title or RawItem.Text or tostring(val)
		local textColor = Creator.ResolveColor(RawItem.Color or RawItem.TextColor)
		local iconColor = Creator.ResolveColor(RawItem.IconColor) or textColor
		return {
			Value = val,
			Label = tostring(label),
			Icon = RawItem.Icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	else
		local val = RawItem
		local textColor = Config.ValueColors and Creator.ResolveColor(Config.ValueColors[val]) or nil
		local icon = Config.ValueIcons and Config.ValueIcons[val] or nil
		local iconColor = (Config.ValueIconColors and Creator.ResolveColor(Config.ValueIconColors[val])) or textColor
		return {
			Value = val,
			Label = tostring(val),
			Icon = icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	end
end

function Element:New(Idx, Config)
	local Library = self.Library
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Dropdown = {
		Values = Config.Values or {},
		NormalizedValues = {},
		OptionByValue = {},
		Value = Config.Multi and {} or Config.Default,
		Multi = Config.Multi == true,
		Buttons = {},
		Opened = false,
		SearchFilter = "",
		Type = "Dropdown",
		Callback = Config.Callback or function() end,
	}

	local maid = Creator.Maid.new()
	local SearchEnabled = Config.Search == true
	local ShowSelectActions = Dropdown.Multi and (Config.AllowSelectAll ~= false)
	local IsInRow = (self.Type == "Row")
	local TriggerWidth = Config.Width or (IsInRow and 116 or 172)

	local DropdownFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	DropdownFrame.LabelHolder.Size = UDim2.new(1, -(TriggerWidth + (DropdownFrame.InSection and 46 or 38)), 0, 0)

	Dropdown.Frame = DropdownFrame.Frame
	Dropdown.SetTitle = DropdownFrame.SetTitle
	Dropdown.SetDesc = DropdownFrame.SetDesc
	Dropdown.SetTitleColor = DropdownFrame.SetTitleColor
	Dropdown.SetDescColor = DropdownFrame.SetDescColor
	Creator.AttachOrderMethods(Dropdown, DropdownFrame.Frame)

	-- Trigger pill inside the element row
	local DisplayIcon = New("ImageLabel", {
		Name = "DisplayIcon",
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 6,
		ThemeTag = { ImageColor3 = "SubText" },
	})

	local DisplayLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = "--",
		RichText = true,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Creator.TruncateMode,
		Size = UDim2.new(1, -34, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text" },
	})

	local Chevron = Icons.Image({
		Icon = "chevron-down",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	Chevron.AnchorPoint = Vector2.new(0.5, 0.5)
	Chevron.Position = UDim2.fromScale(0.5, 0.5)
	Chevron.ZIndex = 6

	local ChevronSocket = New("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, { Chevron })

	local TriggerStroke = Creator.Stroke("Line", 0, 1, "inner")
	local TriggerBaseTag = DropdownFrame.InSection and "Raised" or "Recessed"

	local Trigger = New("TextButton", {
		Name = "DropdownTrigger",
		Size = UDim2.fromOffset(TriggerWidth, 32),
		Position = UDim2.new(1, DropdownFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Text = "",
		ZIndex = 5,
		Parent = DropdownFrame.Frame,
		ThemeTag = { BackgroundColor3 = TriggerBaseTag },
	}, {
		Creator.Corner(8),
		TriggerStroke,
		DisplayIcon,
		DisplayLabel,
		ChevronSocket,
	})

	Trigger.MouseEnter:Connect(function()
		if Creator.CanHover() and not Dropdown.Opened then
			Creator.Paint(TriggerStroke, "Color", "Strong", 8)
		end
	end)
	Trigger.MouseLeave:Connect(function()
		if not Dropdown.Opened then
			Creator.Paint(TriggerStroke, "Color", "Line", 6.5)
		end
	end)

	-- Floating Popover Panel on Overlay.Root
	local overlayParent = Overlay.Root or Library.Stage
	local DismissBtn = New("TextButton", {
		Name = "DropdownDismiss",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Visible = false,
		Active = true,
		ZIndex = 215,
		Parent = overlayParent,
	})

	local Panel = New("Frame", {
		Name = "DropdownPopover",
		Size = UDim2.fromOffset(200, 100),
		Visible = false,
		ClipsDescendants = true,
		Active = true,
		ZIndex = 216,
		Parent = overlayParent,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
	})
	local fadePanelDepth = Creator.Depth(Panel, { useUIShadow = true })
	fadePanelDepth(0)
	local panelDepthSpring = Motion.value(0, function(v)
		fadePanelDepth(v)
	end):tie(Panel)

	local Inner = New("Frame", {
		Name = "Inner",
		Size = UDim2.fromOffset(200, 200),
		BackgroundTransparency = 1,
		ZIndex = 217,
		Parent = Panel,
	})

	table.insert(Library.OpenFrames, Panel)
	table.insert(Library.OpenFrames, DismissBtn)
	Library._OpenDropdowns = Library._OpenDropdowns or {}
	table.insert(Library._OpenDropdowns, Dropdown)

	local topY = 8
	local SearchBox = nil
	local SearchTb = nil
	local SearchClearBtn = nil

	if SearchEnabled then
		SearchTb = require(Components.Textbox)(Inner, true, {
			Icon = "search",
			AccentColor = SectionAccent,
		})
		SearchTb.Frame.Position = UDim2.fromOffset(8, topY)
		SearchTb.Frame.Size = UDim2.new(1, -16, 0, 32)
		SearchTb.Frame.ZIndex = 218
		SearchTb.Input.PlaceholderText = "Search..."
		SearchBox = SearchTb.Input

		local clrImg = Icons.Image({ Icon = "x", Size = UDim2.fromOffset(13, 13), Colors = { "SubText" } }).IconFrame
		clrImg.AnchorPoint = Vector2.new(0.5, 0.5)
		clrImg.Position = UDim2.fromScale(0.5, 0.5)
		clrImg.ZIndex = 220

		SearchClearBtn = New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundTransparency = 1,
			Text = "",
			Visible = false,
			ZIndex = 219,
			Parent = SearchTb.Frame,
		}, { clrImg })

		SearchClearBtn.Activated:Connect(function()
			SearchBox.Text = ""
			if Dropdown.Opened and UserInputService.KeyboardEnabled then
				pcall(SearchBox.CaptureFocus, SearchBox)
			end
		end)

		topY += 38
	end

	local actionPillResetters = {}

	if ShowSelectActions then
		local ActionsHolder = New("Frame", {
			Name = "SelectActions",
			Size = UDim2.new(1, -16, 0, 30),
			Position = UDim2.fromOffset(8, topY),
			BackgroundTransparency = 1,
			ZIndex = 218,
			Parent = Inner,
		})

		local function makeActionPill(labelText, iconName, role, posScale, posOff, onClick)
			local io = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(13, 13), Colors = { role } }).IconFrame
			io.ZIndex = 221
			local lbl = New("TextLabel", {
				Text = labelText,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				Size = UDim2.new(),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				ZIndex = 221,
				ThemeTag = { TextColor3 = "Text" },
			})
			local pillStroke = Creator.Stroke(nil, 0, 1, "inner")
			local face = New("Frame", {
				Name = "Face",
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.new(),
				ZIndex = 220,
			}, {
				Creator.Corner(7),
				pillStroke,
				Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
				io,
				lbl,
			})
			local btn = New("TextButton", {
				Size = UDim2.new(0.5, -3, 1, 0),
				Position = UDim2.new(posScale, posOff, 0, 0),
				BackgroundTransparency = 1,
				Text = "",
				ZIndex = 219,
				Parent = ActionsHolder,
			}, {
				face,
			})

			local hoveringPill = false
			local function paintPill(instant)
				local t = Creator.GetTheme()
				local roleTone = t[role]
				local targetBg = hoveringPill and (roleTone and t.Raised:Lerp(roleTone, t.Dark and 0.18 or 0.12) or t.Hover) or t.Raised
				local targetRim = hoveringPill and (roleTone and t.Line:Lerp(roleTone, t.Dark and 0.44 or 0.38) or t.Strong) or t.Line
				if instant or Creator.IsReducedMotion() then
					Motion.set(face, { BackgroundColor3 = targetBg })
					Motion.set(pillStroke, { Color = targetRim, Transparency = 0 })
				else
					Motion.spring(face, { BackgroundColor3 = targetBg }, 8.5, 1)
					Motion.spring(pillStroke, { Color = targetRim, Transparency = 0 }, 8.5, 1)
				end
			end
			Creator.Watch(face, function()
				paintPill(true)
			end)
			table.insert(actionPillResetters, function()
				hoveringPill = false
				paintPill(true)
				Motion.set(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) })
			end)

			btn.MouseEnter:Connect(function()
				if not Dropdown.Opened or not Creator.CanHover() then
					return
				end
				hoveringPill = true
				paintPill(false)
			end)
			btn.MouseLeave:Connect(function()
				if not Dropdown.Opened then
					return
				end
				hoveringPill = false
				paintPill(false)
				Motion.spring(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) }, 7.0, 0.72)
			end)
			btn.InputBegan:Connect(function(input)
				if not Dropdown.Opened then
					return
				end
				if Overlay.IsPress(input) then
					Motion.spring(face, { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2) }, 14, 1)
				end
			end)
			btn.InputEnded:Connect(function(input)
				if not Dropdown.Opened then
					return
				end
				if Overlay.IsPress(input) then
					Motion.spring(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) }, 7.0, 0.72)
				end
			end)
			btn.Activated:Connect(function()
				if not Dropdown.Opened then
					return
				end
				onClick()
			end)
		end

		makeActionPill("Select all", "check-check", "Success", 0, 0, function()
			Dropdown:SelectAll(true)
		end)
		makeActionPill("Clear", "x", "Danger", 0.5, 3, function()
			Dropdown:DeselectAll(true)
		end)
		New("Frame", {
			Name = "ActionsDivider",
			Position = UDim2.fromOffset(8, topY + 35),
			Size = UDim2.new(1, -16, 0, 1),
			BorderSizePixel = 0,
			ZIndex = 218,
			Parent = Inner,
			ThemeTag = { BackgroundColor3 = "Line" },
		})
		topY += 42
	end

	-- Gliding selection glow behind hovered / keyboard-focused option row (Script Creator popover!)
	local HoverGlow = New("Frame", {
		Name = "HoverGlow",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundTransparency = 1,
		ZIndex = 218,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, { Creator.Corner(8) })

	local ListFrame = New("Frame", {
		Name = "OptionList",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 219,
	}, {
		Creator.List("y", 2),
	})

	local OptionsContent = New("Frame", {
		Name = "OptionsContent",
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 219,
	}, {
		HoverGlow,
		ListFrame,
	})

	local Scroll = New("ScrollingFrame", {
		Name = "OptionsScroll",
		Position = UDim2.fromOffset(4, topY),
		Size = UDim2.new(1, -8, 1, -(topY + 6)),
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.50,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 218,
		Parent = Inner,
	}, {
		Creator.Pad(0, 0, 2, 0),
		OptionsContent,
	})

	local EmptyLabel = New("TextLabel", {
		Text = "No matches",
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 14,
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, topY),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 219,
		Parent = Inner,
		ThemeTag = { TextColor3 = "Faint" },
	})

	local listWidth = 200
	local visibleRows = {}
	local focusIdx = nil
	local focusedRow = nil
	local openedAbove = false
	local currentTargetW = 200
	local currentTargetH = 120
	local currentTargetX = 0
	local currentTargetY = 0
	local suppressSearchReset = false
	local popOverlay = nil
	local keyConn = nil
	local openToken = 0
	local stopMenuAnim = nil
	local activeFade = nil
	local animProgress = 0 -- 0 = closed, 1 = open

	local OPEN_DUR = 0.22
	local CLOSE_DUR = 0.20

	local function cancelMenuAnim(restoreFade)
		if stopMenuAnim then
			stopMenuAnim()
			stopMenuAnim = nil
		end
		if restoreFade and activeFade then
			activeFade.restore()
			activeFade = nil
		end
	end

	local function applyRollFrame(p)
		-- Single unified bottom<->top solid matte roll (zero bleed-through, zero naked text, zero double-vision).
		local c = math.clamp(p, 0, 1)
		local h = math.round(currentTargetH * c)
		local innerAlpha = math.clamp((c - 0.14) / 0.14, 0, 1)
		local panelAlpha = math.clamp(c / 0.14, 0, 1)
		Panel.Size = UDim2.fromOffset(currentTargetW, h)
		Panel.Position = UDim2.fromOffset(currentTargetX, currentTargetY)
		Panel.BackgroundTransparency = 1 - panelAlpha
		fadePanelDepth(panelAlpha)
		Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
		Inner.Visible = innerAlpha > 0.004
		if activeFade then
			activeFade.apply(innerAlpha)
		end
	end

	local function hasAnySelection()
		if Dropdown.Multi then
			for _, state in next, Dropdown.Value do
				if state then
					return true
				end
			end
			return false
		end
		return Dropdown.Value ~= nil
	end

	local function clearFocusHighlight(instant)
		local prev = focusedRow
		focusedRow = nil
		focusIdx = nil
		if prev then
			prev.Focused = false
			prev:UpdateButton(instant)
		end
		if instant then
			Motion.set(HoverGlow, { BackgroundTransparency = 1 })
		else
			Motion.spring(HoverGlow, { BackgroundTransparency = 1 }, 8.5, 1)
		end
	end

	local function moveGlowTo(idx, instant)
		local row = visibleRows[idx]
		if not row or not row.Button or not row.Button.Visible then
			clearFocusHighlight(instant)
			return
		end
		local prev = focusedRow
		focusIdx = idx
		focusedRow = row
		if prev and prev ~= row then
			prev.Focused = false
			prev:UpdateButton(instant)
		end
		row.Focused = true
		row:UpdateButton(instant)

		local relY = (row.Button.AbsolutePosition.Y - ListFrame.AbsolutePosition.Y) / math.max(Creator.Scale, 0.25)
		local goal = {
			Position = UDim2.fromOffset(0, math.round(relY)),
			BackgroundTransparency = row.Selected and 1 or 0,
		}
		if instant then
			Motion.set(HoverGlow, goal)
		else
			Motion.spring(HoverGlow, goal, 7.5, 0.88)
		end
	end

	OptionsContent.MouseLeave:Connect(function()
		if Dropdown.Opened then
			clearFocusHighlight(false)
		end
	end)

	Creator.Watch(Panel, function()
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton(true)
		end
	end)

	local function computeMenuDimensions()
		local area = Overlay.Area()
		local minW = math.max(ShowSelectActions and 220 or 184, Overlay.Extent(Trigger).X)
		local maxW = Config.MaxWidth or math.min(340, math.max(minW, area.X - 24))
		local w = math.clamp(math.round(listWidth), math.round(minW), math.round(maxW))

		local maxListH = Config.MaxHeight or math.min(264, math.max(132, math.floor(area.Y * 0.42)))
		local count = #visibleRows
		local rawH = count > 0 and (count * ROW_H + math.max(0, count - 1) * 2) or 48
		local listH = math.min(rawH, maxListH)
		local totalH = topY + listH + 8
		return w, totalH, rawH
	end

	local function applyScrollClearance(rawH, clampedH)
		local actualListH = math.max(36, clampedH - topY - 6)
		local needsScroll = rawH > (actualListH + 1)
		Scroll.ScrollingEnabled = needsScroll
		Scroll.ScrollBarThickness = needsScroll and 3 or 0
		OptionsContent.Size = UDim2.new(1, needsScroll and -16 or -8, 0, 0)
	end

	local function reposition(animateResize)
		local w, desiredH, rawH = computeMenuDimensions()
		local x, y, up, clampedH = Overlay.Place(Trigger, w, desiredH, "right", nil)
		applyScrollClearance(rawH, clampedH)
		openedAbove = up
		currentTargetW = w
		currentTargetH = clampedH
		currentTargetX = math.round(x)
		currentTargetY = math.round(y)

		Panel.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Motion.unwrap(Inner)
		Inner.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Inner.Position = UDim2.fromScale(0, up and 1 or 0)
		Inner.Size = UDim2.fromOffset(w, clampedH)

		if animateResize and Dropdown.Opened then
			Motion.set(Panel, { Position = UDim2.fromOffset(currentTargetX, currentTargetY) })
			Motion.spring(Panel, { Size = UDim2.fromOffset(w, clampedH) }, Motion.Preset.Smooth)
		else
			Motion.set(Panel, {
				Position = UDim2.fromOffset(currentTargetX, currentTargetY),
				Size = UDim2.fromOffset(w, clampedH),
			})
		end
	end

	-- True when the trigger has scrolled out of its ancestor ScrollingFrame's visible vertical bounds
	local function triggerScrolledOut()
		local scroller = Trigger.Parent
		while scroller and not scroller:IsA("ScrollingFrame") do
			scroller = scroller.Parent
		end
		if not scroller then
			return false
		end
		local scrollerTop = scroller.AbsolutePosition.Y
		local scrollerBottom = scrollerTop + scroller.AbsoluteSize.Y
		local centerY = Trigger.AbsolutePosition.Y + Trigger.AbsoluteSize.Y * 0.5
		return centerY < scrollerTop or centerY > scrollerBottom
	end

	local function openStrokeColor()
		local t = Creator.GetTheme()
		if SectionAccent then
			return t.Strong:Lerp(SectionAccent, 0.30)
		end
		return "Strong"
	end

	local function baseStrokeThickness()
		return math.max(1, 1 / math.max(Creator.Scale, 0.5))
	end

	local FullDisplayText = ""
	local IsDisplayCompacted = false

	function Dropdown:Display()
		local IconOpt = nil
		FullDisplayText = ""
		IsDisplayCompacted = false
		if Dropdown.Multi then
			local labels, selectedOpts = {}, {}
			for _, opt in ipairs(Dropdown.NormalizedValues) do
				if Dropdown.Value[opt.Value] then
					table.insert(labels, opt.Label)
					table.insert(selectedOpts, opt)
					if not IconOpt and opt.Icon then
						IconOpt = opt
					end
				end
			end
			local fullStr = table.concat(labels, ", ")
			FullDisplayText = fullStr
			local str
			local compactMulti = (Config.CompactMulti ~= false)
			if compactMulti and #labels >= 4 then
				str = labels[1] .. ", " .. labels[2] .. " +" .. tostring(#labels - 2)
				IsDisplayCompacted = true
			else
				str = fullStr
			end
			DisplayLabel.Text = str ~= "" and str or "--"
			DisplayLabel.TextTransparency = 0
			if #selectedOpts == 1 and selectedOpts[1].Color then
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", selectedOpts[1].Color, "Text")
			else
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", nil, str ~= "" and "Text" or "Faint")
			end
		else
			local opt = Dropdown.Value ~= nil and Dropdown.OptionByValue[Dropdown.Value] or nil
			if opt then
				DisplayLabel.Text = opt.Label
				FullDisplayText = opt.Label
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", opt.Color, "Text")
				if opt.Icon then
					IconOpt = opt
				end
			else
				local str = Dropdown.Value ~= nil and tostring(Dropdown.Value) or ""
				DisplayLabel.Text = str ~= "" and str or "--"
				FullDisplayText = str
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", nil, str ~= "" and "Text" or "Faint")
			end
		end

		local hasIcon = IconOpt and Icons.Apply(DisplayIcon, IconOpt.Icon) or false
		if hasIcon then
			DisplayIcon.Visible = true
			Creator.ApplyCustomColor(DisplayIcon, "ImageColor3", IconOpt.IconColor or IconOpt.Color or SectionAccent, "AccentText")
			DisplayLabel.Position = UDim2.fromOffset(29, 0)
			DisplayLabel.Size = UDim2.new(1, -54, 1, 0)
		else
			DisplayIcon.Visible = false
			DisplayLabel.Position = UDim2.fromOffset(10, 0)
			DisplayLabel.Size = UDim2.new(1, -34, 1, 0)
		end
	end

	function Dropdown:GetActiveValues()
		if Dropdown.Multi then
			local out = {}
			for val, state in next, Dropdown.Value do
				if state then
					table.insert(out, val)
				end
			end
			return out
		end
		return Dropdown.Value ~= nil and 1 or 0
	end

	function Dropdown:SelectAll(RespectFilter)
		if not Dropdown.Multi then
			return
		end
		for btn, row in next, Dropdown.Buttons do
			if not RespectFilter or btn.Visible then
				Dropdown.Value[row.Value] = true
			end
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:DeselectAll(RespectFilter)
		if not Dropdown.Multi then
			return
		end
		if RespectFilter and SearchEnabled and Dropdown.SearchFilter ~= "" then
			for btn, row in next, Dropdown.Buttons do
				if btn.Visible then
					Dropdown.Value[row.Value] = nil
				end
			end
		else
			Dropdown.Value = {}
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	local function pickRow(row)
		local val = row.Value
		local nextSel = not row.Selected
		if not Dropdown.Multi and Dropdown:GetActiveValues() == 1 and not nextSel and not Config.AllowNull then
			return
		end
		if Dropdown.Multi then
			row.Selected = nextSel
			Dropdown.Value[val] = nextSel and true or nil
		else
			row.Selected = nextSel
			Dropdown.Value = nextSel and val or nil
		end

		local willClose = false
		if not Dropdown.Multi and Config.CloseOnSelect ~= false then
			local keepOpenForSearch = SearchEnabled and Dropdown.SearchFilter ~= "" and Config.CloseOnSelect ~= true
			willClose = not keepOpenForSearch
		end

		for _, other in next, Dropdown.Buttons do
			other:UpdateButton(willClose)
		end
		if not willClose and focusedRow == row then
			Motion.spring(HoverGlow, { BackgroundTransparency = row.Selected and 1 or 0 }, 8.5, 1)
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

		if willClose then
			Dropdown:Close()
		end
	end

	function Dropdown:ApplySearch(skipReposition)
		local filterText = SearchEnabled and Dropdown.SearchFilter ~= "" and string.lower(Dropdown.SearchFilter) or nil
		table.clear(visibleRows)
		Scroll.CanvasPosition = Vector2.zero

		for _, opt in ipairs(Dropdown.NormalizedValues) do
			local row = opt._Row
			if row and row.Button then
				local matches = true
				if filterText then
					local plain = string.lower((row.Label or ""):gsub("<[^>]->", ""))
					if not string.find(plain, filterText, 1, true) and not string.find(string.lower(tostring(row.Value)), filterText, 1, true) then
						matches = false
					end
				end
				row.Button.Visible = matches
				if matches then
					table.insert(visibleRows, row)
					row._VisIdx = #visibleRows
				else
					row._VisIdx = nil
				end
			end
		end

		EmptyLabel.Visible = (#visibleRows == 0)
		Scroll.Visible = (#visibleRows > 0)
		clearFocusHighlight(true)

		if Dropdown.Opened and not skipReposition then
			reposition(true)
		end
	end

	function Dropdown:BuildDropdownList()
		for _, child in ipairs(ListFrame:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		Dropdown.Buttons = {}
		Dropdown.NormalizedValues = {}
		Dropdown.OptionByValue = {}
		focusedRow = nil
		focusIdx = nil

		local maxLabelW = 0
		local anyIcon = false

		for idx, raw in ipairs(Dropdown.Values) do
			local opt = NormalizeOption(raw, Config)
			table.insert(Dropdown.NormalizedValues, opt)
			Dropdown.OptionByValue[opt.Value] = opt
			if opt.Icon then
				anyIcon = true
			end

			local checkImg = Icons.Image({
				Icon = "check",
				Size = UDim2.fromOffset(11, 11),
			}).IconFrame
			checkImg.AnchorPoint = Vector2.new(0.5, 0.5)
			checkImg.Position = UDim2.fromScale(0.5, 0.5)
			checkImg.ImageTransparency = 1
			checkImg.ZIndex = 222

			local checkStroke = Creator.Stroke(nil, 1, 1, "inner")
			local checkBadge = New("Frame", {
				Name = "CheckBadge",
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				BackgroundTransparency = 1,
				ZIndex = 221,
			}, {
				Creator.Corner(6),
				checkStroke,
				checkImg,
			})

			local optIcon = New("ImageLabel", {
				Size = UDim2.fromOffset(15, 15),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				BackgroundTransparency = 1,
				Visible = false,
				ZIndex = 221,
			})
			local hasIcon = opt.Icon and Icons.Apply(optIcon, opt.Icon) or false
			optIcon.Visible = hasIcon

			local labelLeft = hasIcon and 32 or 11
			local lbl = New("TextLabel", {
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				Text = opt.Label,
				RichText = true,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromOffset(labelLeft, 0),
				Size = UDim2.new(1, -(labelLeft + 36), 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 221,
			})

			local rowStroke = Creator.Stroke(nil, 1, 1, "inner")
			local btn = New("TextButton", {
				Name = "Opt_" .. tostring(idx),
				Size = UDim2.new(1, 0, 0, ROW_H),
				BackgroundTransparency = 1,
				Text = "",
				LayoutOrder = idx,
				ZIndex = 220,
				Parent = ListFrame,
			}, {
				Creator.Corner(8),
				rowStroke,
				optIcon,
				lbl,
				checkBadge,
			})

			local row = {
				Value = opt.Value,
				Label = opt.Label,
				Option = opt,
				Selected = false,
				Hovered = false,
				Focused = false,
				Button = btn,
			}
			opt._Row = row

			function row:UpdateButton(instant)
				if Dropdown.Multi then
					row.Selected = Dropdown.Value[row.Value] == true
				else
					row.Selected = (Dropdown.Value == row.Value)
				end

				local t = Creator.GetTheme()
				local tone = opt.Color or SectionAccent or t.Accent
				local anySel = hasAnySelection()
				local emphasized = row.Selected or row.Hovered or row.Focused
				local dimTrans = (anySel and not emphasized) and 0.52 or 0

				local textCol = opt.Color or (row.Selected and (SectionAccent or t.AccentText) or t.Text)
				lbl.FontFace = Creator.Font(row.Selected and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium)

				local iconCol = opt.IconColor or (row.Selected and (SectionAccent or t.AccentText) or t.SubText)

				local rowBg, rowBgTrans, rowRim, rowRimTrans
				if row.Selected then
					local fillAlpha = (row.Hovered or row.Focused) and (t.Dark and 0.20 or 0.16) or (t.Dark and 0.15 or 0.11)
					rowBg = t.Elevated:Lerp(tone, fillAlpha)
					rowBgTrans = 0
					rowRim = t.Elevated:Lerp(tone, t.Dark and 0.36 or 0.32)
					rowRimTrans = 0
				else
					rowBg = t.Elevated
					rowBgTrans = 1
					rowRim = t.Line
					rowRimTrans = 1
				end

				local checkInk = Creator.ContrastInk(tone)
				local badgeBg, badgeTrans, badgeRimCol, badgeRimTrans, checkTrans
				if Dropdown.Multi then
					if row.Selected then
						badgeBg = tone
						badgeTrans = 0
						badgeRimCol = tone
						badgeRimTrans = 0
						checkTrans = 0
					else
						badgeBg = t.Recessed
						badgeTrans = 0.45
						badgeRimCol = t.Strong
						badgeRimTrans = (anySel and not emphasized) and 0.32 or 0
						checkTrans = 1
					end
				else
					if row.Selected then
						badgeBg = tone
						badgeTrans = 0
						badgeRimCol = tone
						badgeRimTrans = 1
						checkTrans = 0
					else
						badgeBg = tone
						badgeTrans = 1
						badgeRimCol = t.Line
						badgeRimTrans = 1
						checkTrans = 1
					end
				end

				local snap = instant == true or Creator.IsReducedMotion()
				if snap then
					Motion.set(btn, { BackgroundColor3 = rowBg, BackgroundTransparency = rowBgTrans })
					Motion.set(rowStroke, { Color = rowRim, Transparency = rowRimTrans })
					Motion.set(lbl, { TextColor3 = textCol, TextTransparency = dimTrans })
					if hasIcon then
						Motion.set(optIcon, { ImageColor3 = iconCol, ImageTransparency = dimTrans })
					end
					Motion.set(checkBadge, { BackgroundColor3 = badgeBg, BackgroundTransparency = badgeTrans })
					Motion.set(checkStroke, { Color = badgeRimCol, Transparency = badgeRimTrans })
					Motion.set(checkImg, { ImageColor3 = checkInk, ImageTransparency = checkTrans })
				else
					Motion.spring(btn, { BackgroundColor3 = rowBg, BackgroundTransparency = rowBgTrans }, 9.0, 1)
					Motion.spring(rowStroke, { Color = rowRim, Transparency = rowRimTrans }, 9.0, 1)
					Motion.spring(lbl, { TextColor3 = textCol, TextTransparency = dimTrans }, 9.0, 1)
					if hasIcon then
						Motion.spring(optIcon, { ImageColor3 = iconCol, ImageTransparency = dimTrans }, 9.0, 1)
					end
					Motion.spring(checkBadge, { BackgroundColor3 = badgeBg, BackgroundTransparency = badgeTrans }, 9.5, 1)
					Motion.spring(checkStroke, { Color = badgeRimCol, Transparency = badgeRimTrans }, 9.5, 1)
					Motion.spring(checkImg, { ImageColor3 = checkInk, ImageTransparency = checkTrans }, 9.5, 1)
				end
			end

			btn.MouseEnter:Connect(function()
				if not Dropdown.Opened or not Creator.CanHover() then
					return
				end
				row.Hovered = true
				local visIdx = row._VisIdx
				if visIdx then
					moveGlowTo(visIdx, false)
				else
					row:UpdateButton(false)
				end
			end)

			btn.MouseLeave:Connect(function()
				if not Dropdown.Opened then
					return
				end
				row.Hovered = false
				if focusedRow == row then
					row.Focused = false
					focusedRow = nil
					focusIdx = nil
				end
				row:UpdateButton(false)
			end)

			btn.Activated:Connect(function()
				if not Dropdown.Opened or Creator.ConsumeLongPress(btn) then
					return
				end
				pickRow(row)
			end)

			Creator.OverflowHint(btn, lbl)

			local estW = #opt.Label * 7.8
			if estW > maxLabelW then
				maxLabelW = estW
			end

			row:UpdateButton(true)
			Dropdown.Buttons[btn] = row
		end

		listWidth = maxLabelW + (anyIcon and 82 or 62)
		Dropdown:Display()
		Dropdown:ApplySearch()
	end

	function Dropdown:Open()
		if Dropdown.Opened then
			return
		end
		openToken += 1
		local myToken = openToken

		for _, other in next, Library._OpenDropdowns or {} do
			if other and other ~= Dropdown and other.Opened then
				other:Close(true)
			end
		end

		-- Cancel any in-flight open/close animation and restore clean base transparencies
		local resumeFrom = Panel.Visible and math.clamp(animProgress, 0, 1) or 0
		cancelMenuAnim(true)
		Motion.cancel(Panel)
		Motion.unwrap(Inner)
		panelDepthSpring:stop()

		-- Ensure search textbox starts calm (no lingering focus stroke flash)
		if SearchTb and SearchTb.Stroke then
			Motion.cancel(SearchTb.Stroke)
			Creator.OverrideTag(SearchTb.Stroke, { Color = "Line" })
			SearchTb.Stroke.Thickness = math.max(1, 1 / math.max(Creator.Scale, 0.5))
		end

		Dropdown.Opened = true
		DismissBtn.Visible = true
		Scroll.CanvasPosition = Vector2.zero

		-- Populate visibleRows WITHOUT triggering an animated reposition from (0, 0)!
		Dropdown:ApplySearch(true)
		local w, desiredH, rawH = computeMenuDimensions()
		local x, y, up, clampedH = Overlay.Place(Trigger, w, desiredH, "right", nil)
		applyScrollClearance(rawH, clampedH)
		openedAbove = up
		currentTargetW = w
		currentTargetH = clampedH
		currentTargetX = math.round(x)
		currentTargetY = math.round(y)

		Panel.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Motion.unwrap(Inner)
		Inner.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Inner.Size = UDim2.fromOffset(w, clampedH)
		Inner.Position = UDim2.fromScale(0, up and 1 or 0)
		Inner.Visible = true
		Panel.Visible = true

		-- Snap ALL rows/pills/glow to current true selection state BEFORE captureFade
		-- so stale deselected highlights can never resurrect on reopen.
		for _, row in next, Dropdown.Buttons do
			row.Hovered = false
			row.Focused = false
			row:UpdateButton(true)
		end
		for _, resetPill in ipairs(actionPillResetters) do
			resetPill()
		end
		focusedRow = nil
		focusIdx = nil
		Motion.set(HoverGlow, { BackgroundTransparency = 1 })

		Creator.Paint(Trigger, "BackgroundColor3", "Hover", 6.5)
		Creator.Paint(TriggerStroke, "Color", openStrokeColor(), 6.5)
		Motion.spring(TriggerStroke, { Thickness = baseStrokeThickness() }, 6.5, 1)
		Motion.spring(Chevron, { Rotation = 180 }, 5.6, 0.84)

		local function maybeFocusSearch()
			if Config.AutoFocusSearch == true and SearchEnabled and SearchBox and UserInputService.KeyboardEnabled then
				if myToken == openToken and Dropdown.Opened then
					pcall(SearchBox.CaptureFocus, SearchBox)
				end
			end
		end

		if Creator.IsReducedMotion() then
			animProgress = 1
			applyRollFrame(1)
			maybeFocusSearch()
		else
			activeFade = Motion.captureFade(Inner)
			local u = 1 - (1 - resumeFrom) ^ (1 / 3)
			local startP = 1 - (1 - u) ^ 3
			animProgress = startP
			applyRollFrame(startP)

			stopMenuAnim = Motion.loop(Panel, function(dt)
				if myToken ~= openToken or not Dropdown.Opened then
					cancelMenuAnim(false)
					return
				end
				u = math.min(1, u + dt / OPEN_DUR)
				local p = 1 - (1 - u) ^ 3
				animProgress = p
				applyRollFrame(p)
				if u >= 1 then
					cancelMenuAnim(true)
					animProgress = 1
					Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
					Inner.Visible = true
					maybeFocusSearch()
				end
			end)
		end

		popOverlay = Overlay.Push(function()
			Dropdown:Close()
		end)

		if keyConn then
			keyConn:Disconnect()
		end
		keyConn = UserInputService.InputBegan:Connect(function(input)
			if not Dropdown.Opened or #visibleRows == 0 then
				return
			end
			if input.KeyCode == Enum.KeyCode.Down then
				local nextIdx = focusIdx and math.min(#visibleRows, focusIdx + 1) or 1
				moveGlowTo(nextIdx, false)
			elseif input.KeyCode == Enum.KeyCode.Up then
				local nextIdx = focusIdx and math.max(1, focusIdx - 1) or #visibleRows
				moveGlowTo(nextIdx, false)
			elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
				local row = visibleRows[focusIdx or 1]
				if row then
					pickRow(row)
				end
			end
		end)
	end

	function Dropdown:Close(Instant)
		if not Dropdown.Opened then
			return
		end
		openToken += 1
		local myToken = openToken
		Dropdown.Opened = false
		DismissBtn.Visible = false

		if popOverlay then
			popOverlay()
			popOverlay = nil
		end
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end

		-- Release search box focus cleanly before closing
		if SearchBox and SearchBox:IsFocused() then
			pcall(SearchBox.ReleaseFocus, SearchBox)
		end

		-- Cancel any in-flight open animation and snap ALL row/pill springs cleanly so
		-- captureFade reads every active selection highlight and zero child springs fight the close fade.
		local resumeFrom = math.clamp(animProgress, 0, 1)
		cancelMenuAnim(true)
		Motion.cancel(Panel)
		Motion.unwrap(Inner)
		panelDepthSpring:stop()
		for _, row in next, Dropdown.Buttons do
			row.Hovered = false
			row.Focused = false
			row:UpdateButton(true)
		end
		for _, resetPill in ipairs(actionPillResetters) do
			resetPill()
		end
		focusedRow = nil
		focusIdx = nil
		Motion.set(HoverGlow, { BackgroundTransparency = 1 })

		Creator.Paint(Trigger, "BackgroundColor3", TriggerBaseTag, 5.6)
		Creator.Paint(TriggerStroke, "Color", "Line", 5.6)
		Motion.spring(TriggerStroke, { Thickness = baseStrokeThickness() }, 5.6, 1)
		Motion.spring(Chevron, { Rotation = 0 }, 5.2, 0.86)

		local function resetSearch()
			if SearchEnabled and SearchBox and SearchBox.Text ~= "" then
				suppressSearchReset = true
				SearchBox.Text = ""
				Dropdown.SearchFilter = ""
				if SearchClearBtn then
					SearchClearBtn.Visible = false
				end
				suppressSearchReset = false
				Dropdown:ApplySearch(true)
			end
		end

		if Instant or Creator.IsReducedMotion() then
			animProgress = 0
			Panel.Visible = false
			Inner.Visible = true
			Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
			Panel.BackgroundTransparency = 0
			fadePanelDepth(0)
			resetSearch()
			return
		end

		-- Single-clock unified bottom->top matte roll (200ms, easeInOutQuad):
		-- Panel stays 100% solid opaque while rolling back up into the trigger as one piece.
		activeFade = Motion.captureFade(Inner)
		local inv = 1 - resumeFrom
		local u = (inv < 0.5) and math.sqrt(inv * 0.5) or (1 - math.sqrt((1 - inv) * 0.5))
		local initP = 1 - ((u < 0.5) and (2 * u * u) or (1 - ((-2 * u + 2) ^ 2) * 0.5))
		animProgress = initP
		applyRollFrame(initP)

		stopMenuAnim = Motion.loop(Panel, function(dt)
			if myToken ~= openToken or Dropdown.Opened then
				cancelMenuAnim(false)
				return
			end
			u = math.min(1, u + dt / CLOSE_DUR)
			local e = (u < 0.5) and (2 * u * u) or (1 - ((-2 * u + 2) ^ 2) * 0.5)
			local p = 1 - e
			animProgress = p
			applyRollFrame(p)
			if u >= 1 then
				cancelMenuAnim(true)
				animProgress = 0
				Panel.Visible = false
				Inner.Visible = true
				Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
				Panel.BackgroundTransparency = 0
				fadePanelDepth(0)
				resetSearch()
			end
		end)
	end

	Creator.OverflowHint(Trigger, DisplayLabel, {
		GetText = function(lbl)
			if Dropdown.Opened or FullDisplayText == "" then
				return ""
			end
			if IsDisplayCompacted or (lbl.AbsoluteSize.X > 0 and not lbl.TextFits) then
				return FullDisplayText:gsub("<[^>]->", "")
			end
			return ""
		end,
	})

	Trigger.Activated:Connect(function()
		if Creator.ConsumeLongPress(Trigger) then
			return
		end
		if Dropdown.Opened then
			Dropdown:Close()
		else
			Dropdown:Open()
		end
	end)

	DismissBtn.Activated:Connect(function()
		Dropdown:Close()
	end)

	Trigger:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if Dropdown.Opened then
			if triggerScrolledOut() then
				Dropdown:Close()
			else
				reposition(false)
			end
		end
	end)

	if SearchEnabled and SearchBox then
		SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
			local hasText = SearchBox.Text ~= ""
			if SearchClearBtn then
				SearchClearBtn.Visible = hasText
			end
			if suppressSearchReset then
				return
			end
			Dropdown.SearchFilter = SearchBox.Text
			Dropdown:ApplySearch()
		end)
	end

	function Dropdown:SetValues(NewValues)
		if NewValues then
			Dropdown.Values = NewValues
		end
		Dropdown:BuildDropdownList()
	end

	function Dropdown:OnChanged(Func)
		Dropdown.Changed = Func
		Func(Dropdown.Value)
	end

	function Dropdown:SetValue(Val)
		if Dropdown.Multi then
			local nTable = {}
			if type(Val) == "table" then
				for Key, State in next, Val do
					if type(Key) == "number" and State ~= nil and Dropdown.OptionByValue[State] then
						nTable[State] = true
					elseif State == true and Dropdown.OptionByValue[Key] then
						nTable[Key] = true
					end
				end
			end
			Dropdown.Value = nTable
		else
			if Val == nil then
				Dropdown.Value = nil
			elseif Dropdown.OptionByValue[Val] then
				Dropdown.Value = Val
			end
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		cancelMenuAnim(true)
		if Dropdown.Opened then
			Dropdown:Close(true)
		end
		maid:clean()
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end
		for i = #Library._OpenDropdowns, 1, -1 do
			if Library._OpenDropdowns[i] == Dropdown then
				table.remove(Library._OpenDropdowns, i)
			end
		end
		for i = #Library.OpenFrames, 1, -1 do
			if Library.OpenFrames[i] == Panel or Library.OpenFrames[i] == DismissBtn then
				table.remove(Library.OpenFrames, i)
			end
		end
		DropdownFrame:Destroy()
		if DismissBtn and DismissBtn.Parent then
			DismissBtn:Destroy()
		end
		if Panel and Panel.Parent then
			Panel:Destroy()
		end
		Library.Options[Idx] = nil
	end

	Dropdown:BuildDropdownList()

	-- Apply initial Default cleanly
	if Config.Default ~= nil then
		if Dropdown.Multi then
			Dropdown:SetValue(Config.Default)
		else
			if type(Config.Default) == "number" and not Dropdown.OptionByValue[Config.Default] and Dropdown.NormalizedValues[Config.Default] then
				Dropdown:SetValue(Dropdown.NormalizedValues[Config.Default].Value)
			else
				Dropdown:SetValue(Config.Default)
			end
		end
	end

	Library.Options[Idx] = Dropdown
	return Dropdown
end

return Element
