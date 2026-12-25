-- Grouped Section card (pure matte Pluent v2):
--   - Non-collapsible: crisp SemiBold heading above a solid opaque $Panel container.
--   - Collapsible: clean single-card matte accordion (no vertical bar), subtle solid-matte accent
--     tint when collapsed that smoothly relaxes to calm $Panel when expanded, direct icon, and spring chevron.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Title, Parent, Justify, Config)
	Config = Config or {}
	local Section = {}

	local JustifyMap = {
		Left = Enum.TextXAlignment.Left,
		Center = Enum.TextXAlignment.Center,
		Right = Enum.TextXAlignment.Right,
	}
	Justify = JustifyMap[Justify] or Enum.TextXAlignment.Left

	local AccentColor = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.ThemeColor or Config.Color)
	local ExplicitTitleColor = Creator.ResolveColor(Config.TitleColor)
	local IconName = Config.Icon
	local SubtitleText = Config.Description or Config.Subtitle
	local IsCollapsible = Config.Collapsible == true
	local StartOpen = Config.DefaultOpen ~= false

	Section.AccentColor = AccentColor

	-- Keep Name = "SectionCard" so every child Element detects InSection!
	local CardLayout = Creator.List("y", 0)
	local CardStroke = Creator.Stroke("Line", 0, 1, "inner")

	local CardFrame = New("Frame", {
		Name = "SectionCard",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = IsCollapsible and 1 or 0,
		ClipsDescendants = false,
		LayoutOrder = IsCollapsible and 1 or 2,
		ThemeTag = (not IsCollapsible) and { BackgroundColor3 = "Panel" } or nil,
	}, IsCollapsible and {
		CardLayout,
	} or {
		Creator.Corner(Creator.Radius.Card),
		CardStroke,
		CardLayout,
	})

	-- Automatic hairline dividers between flat rows inside SectionCard
	local syncQueued = false
	local watchedChildren = setmetatable({}, { __mode = "k" })

	local function isButtonRow(child)
		if string.sub(child.Name, 1, 10) == "ButtonRow_" then
			return true
		end
		if child.Name == "Row" then
			local padWrap = child:FindFirstChild("PadWrap")
			local inner = padWrap and padWrap:FindFirstChild("RowInner")
			if inner then
				local count = 0
				for _, item in ipairs(inner:GetChildren()) do
					if item:IsA("GuiObject") and item.Visible then
						count += 1
						if string.sub(item.Name, 1, 7) ~= "Button_" then
							return false
						end
					end
				end
				return count > 0
			end
		end
		return false
	end

	local function syncDividers()
		syncQueued = false
		if not CardFrame or not CardFrame.Parent then
			return
		end
		local visibleRows = {}
		local boxedFlags = {}
		for _, child in ipairs(CardFrame:GetChildren()) do
			if child:IsA("GuiObject") and child.Visible and child.LayoutOrder >= 0 and not string.match(child.Name, "^_") then
				table.insert(visibleRows, child)
			end
		end
		table.sort(visibleRows, function(a, b)
			if a.LayoutOrder ~= b.LayoutOrder then
				return a.LayoutOrder < b.LayoutOrder
			end
			return a.Name < b.Name
		end)
		for idx, child in ipairs(visibleRows) do
			boxedFlags[idx] = isButtonRow(child)
		end
		local total = #visibleRows
		for idx, child in ipairs(visibleRows) do
			local boxed = boxedFlags[idx]
			local prevBoxed = idx > 1 and boxedFlags[idx - 1] or false
			local nextBoxed = idx < total and boxedFlags[idx + 1] or false

			local div = child:FindFirstChild("_RowDivider")
			if div then
				div.Visible = (idx > 1) and (not boxed) and (not prevBoxed)
			end

			if boxed then
				local padWrap = child:FindFirstChild("BtnPad") or child:FindFirstChild("PadWrap")
				local pad = padWrap and padWrap:FindFirstChildOfClass("UIPadding")
				if pad then
					pad.PaddingTop = UDim.new(0, prevBoxed and 4 or (idx == 1 and 12 or 10))
					pad.PaddingBottom = UDim.new(0, nextBoxed and 4 or (idx == total and 12 or 10))
				end
			end
		end
	end

	local function scheduleSync()
		if not syncQueued then
			syncQueued = true
			task.defer(syncDividers)
		end
	end

	local function watchChild(child)
		if not child:IsA("GuiObject") or watchedChildren[child] then
			return
		end
		watchedChildren[child] = true
		child:GetPropertyChangedSignal("LayoutOrder"):Connect(scheduleSync)
		child:GetPropertyChangedSignal("Visible"):Connect(scheduleSync)
		if child.Name == "Row" then
			local pw = child:FindFirstChild("PadWrap")
			local inner = pw and pw:FindFirstChild("RowInner")
			if inner then
				inner.ChildAdded:Connect(scheduleSync)
				inner.ChildRemoved:Connect(scheduleSync)
			end
		end
		scheduleSync()
	end

	CardFrame.ChildAdded:Connect(watchChild)
	CardFrame.ChildRemoved:Connect(scheduleSync)

	Section.Layout = CardLayout
	Section.Container = CardFrame

	local AccordionShell = nil
	local HeaderIconImg = nil
	local ChevronImg = nil
	local HeaderHover = nil
	local hoveringHeader = false
	local isOpenState = StartOpen

	local function paintSectionChrome(t, animate)
		t = t or Creator.GetTheme()
		local strokeTarget
		if IsCollapsible and AccentColor then
			if not isOpenState then
				local mix = hoveringHeader and (t.Dark and 0.44 or 0.36) or (t.Dark and 0.30 or 0.24)
				strokeTarget = t.Line:Lerp(AccentColor, mix)
			else
				local mix = hoveringHeader and (t.Dark and 0.32 or 0.26) or (t.Dark and 0.16 or 0.14)
				strokeTarget = t.Line:Lerp(AccentColor, mix)
			end
		else
			strokeTarget = hoveringHeader and t.Strong or t.Line
		end

		if animate and not Creator.IsReducedMotion() then
			Motion.spring(CardStroke, { Color = strokeTarget, Transparency = 0 }, 7.5, 1)
		else
			Motion.set(CardStroke, { Color = strokeTarget, Transparency = 0 })
		end

		-- Subtle uniform solid-matte accent tint when collapsed; relaxes cleanly to $Panel when open!
		if AccordionShell then
			local bgTarget = t.Panel
			if AccentColor then
				if not isOpenState then
					bgTarget = t.Panel:Lerp(AccentColor, hoveringHeader and (t.Dark and 0.17 or 0.13) or (t.Dark and 0.11 or 0.08))
				else
					bgTarget = t.Panel
				end
			end
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(AccordionShell, { BackgroundColor3 = bgTarget }, 6.5, 1)
			else
				Motion.set(AccordionShell, { BackgroundColor3 = bgTarget })
			end
		end

		if HeaderIconImg then
			local iconCol = AccentColor or (hoveringHeader and t.Text or t.SubText)
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(HeaderIconImg, { ImageColor3 = iconCol }, 8, 1)
			else
				HeaderIconImg.ImageColor3 = iconCol
			end
		end

		if ChevronImg then
			local chevCol
			if hoveringHeader then
				chevCol = t.Text
			elseif AccentColor and not isOpenState then
				chevCol = t.SubText:Lerp(AccentColor, t.Dark and 0.45 or 0.35)
			else
				chevCol = t.SubText
			end
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(ChevronImg, { ImageColor3 = chevCol }, 8, 1)
			else
				ChevronImg.ImageColor3 = chevCol
			end
		end
	end

	if IsCollapsible then
		local hasSub = (SubtitleText ~= nil and SubtitleText ~= "")
		local headerH = hasSub and 52 or 42

		local HeaderWrap = New("Frame", {
			Name = "AccordionHeader",
			Size = UDim2.new(1, 0, 0, headerH),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 3,
		})

		HeaderHover = New("Frame", {
			Name = "HeaderHover",
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = HeaderWrap,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, {
			Creator.Corner(8),
		})

		local leftInset = 15
		if IconName then
			local io = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(16, 16),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				HeaderIconImg = io.IconFrame
				HeaderIconImg.AnchorPoint = Vector2.new(0, 0.5)
				HeaderIconImg.Position = UDim2.new(0, 14, 0.5, 0)
				HeaderIconImg.ZIndex = 5
				HeaderIconImg.Parent = HeaderWrap
				leftInset = 38
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		Section.TitleLabel = New("TextLabel", {
			Name = "Title",
			RichText = true,
			Text = Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Justify,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 5,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, "Text")
		end

		local textStackChildren = {
			Creator.List("y", 1, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
			Section.TitleLabel,
		}
		if hasSub then
			Section.SubLabel = New("TextLabel", {
				Name = "Subtitle",
				RichText = true,
				Text = tostring(SubtitleText),
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				TextSize = 13,
				TextTruncate = Creator.TruncateMode,
				TextXAlignment = Justify,
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				ZIndex = 5,
				ThemeTag = { TextColor3 = "SubText" },
			})
			table.insert(textStackChildren, Section.SubLabel)
		end

		New("Frame", {
			Name = "TitleStack",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, leftInset, 0.5, 0),
			Size = UDim2.new(1, -(leftInset + 40), 1, -8),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = HeaderWrap,
		}, textStackChildren)

		ChevronImg = Icons.Image({
			Icon = "chevron-down",
			Size = UDim2.fromOffset(15, 15),
			Colors = {},
		}).IconFrame
		ChevronImg.AnchorPoint = Vector2.new(0.5, 0.5)
		ChevronImg.Position = UDim2.fromScale(0.5, 0.5)
		ChevronImg.ZIndex = 6

		-- Plain rotation socket (never rotate directly inside a UIListLayout)
		New("Frame", {
			Name = "ChevronSocket",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = HeaderWrap,
		}, { ChevronImg })

		local hitBtn = New("TextButton", {
			Name = "HeaderHit",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 7,
			Parent = HeaderWrap,
		})

		local HeaderDividerLine = New("Frame", {
			Name = "Line",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			BackgroundTransparency = StartOpen and 0 or 1,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local HeaderDividerSlot = New("Frame", {
			Name = "_HeaderDivider",
			Size = UDim2.new(1, 0, 0, StartOpen and 1 or 0),
			BackgroundTransparency = 1,
			Visible = StartOpen,
			LayoutOrder = 2,
			ZIndex = 3,
		}, { HeaderDividerLine })

		local Expander = Creator.Expander({
			LayoutOrder = 3,
			Gap = 0,
			Pad = { 0, 0, 2, 0 },
		})
		CardFrame.Parent = Expander.Body

		AccordionShell = New("Frame", {
			Name = "AccordionCard",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ClipsDescendants = false,
			LayoutOrder = 1,
		}, {
			Creator.Corner(Creator.Radius.Card),
			CardStroke,
			Creator.List("y", 0),
			HeaderWrap,
			HeaderDividerSlot,
			Expander.Root,
		})

		local function syncOpen(open, instant)
			isOpenState = not not open
			Expander:SetOpen(isOpenState, instant)
			if isOpenState then
				HeaderDividerSlot.Visible = true
				HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 1)
			end
			if instant or Creator.IsReducedMotion() then
				ChevronImg.Rotation = isOpenState and 0 or -90
				HeaderDividerLine.BackgroundTransparency = isOpenState and 0 or 1
				if not isOpenState then
					HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 0)
					HeaderDividerSlot.Visible = false
				end
			else
				Motion.spring(ChevronImg, { Rotation = isOpenState and 0 or -90 }, 6.5, 0.78)
				Motion.spring(HeaderDividerLine, { BackgroundTransparency = isOpenState and 0 or 1 }, 8, 1, function()
					if not isOpenState and HeaderDividerSlot and HeaderDividerSlot.Parent then
						HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 0)
						HeaderDividerSlot.Visible = false
					end
				end)
			end
			paintSectionChrome(nil, not instant)
		end

		hitBtn.MouseEnter:Connect(function()
			if Creator.CanHover() then
				hoveringHeader = true
				if isOpenState or not AccentColor then
					Motion.spring(HeaderHover, { BackgroundTransparency = 0.52 }, 8.5, 1)
				end
				paintSectionChrome(nil, true)
			end
		end)
		hitBtn.MouseLeave:Connect(function()
			hoveringHeader = false
			Motion.spring(HeaderHover, { BackgroundTransparency = 1 }, 6.5, 1)
			paintSectionChrome(nil, true)
		end)
		hitBtn.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HeaderHover, { BackgroundTransparency = 0.30 }, 12, 1)
			end
		end)
		hitBtn.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				local hoverAlpha = (hoveringHeader and (isOpenState or not AccentColor)) and 0.52 or 1
				Motion.spring(HeaderHover, { BackgroundTransparency = hoverAlpha }, 7, 1)
			end
		end)
		hitBtn.Activated:Connect(function()
			syncOpen(not Expander.Open, false)
		end)

		function Section:SetOpen(open, instant)
			syncOpen(open, instant)
		end

		Section.Root = New("Frame", {
			Name = "Section_" .. tostring(Title or "Group"),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Creator.Pad(3, 0, 2, 0),
			Creator.List("y", 0),
			AccordionShell,
		})

		Creator.Watch(AccordionShell, function(t)
			paintSectionChrome(t, false)
		end)

		task.defer(function()
			syncOpen(StartOpen, true)
		end)
	else
		local TitleRow = New("Frame", {
			Name = "SectionHeader",
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
		})

		local titleInset = 3
		if IconName then
			local io = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(14, 14),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				HeaderIconImg = io.IconFrame
				HeaderIconImg.AnchorPoint = Vector2.new(0, 0.5)
				HeaderIconImg.Position = UDim2.new(0, 3, 0.5, 0)
				HeaderIconImg.ZIndex = 3
				HeaderIconImg.Parent = TitleRow
				titleInset = 22
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		Section.TitleLabel = New("TextLabel", {
			Name = "Title",
			RichText = true,
			Text = Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Justify,
			TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(titleInset, 0),
			Size = UDim2.new(1, -titleInset - 4, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = TitleRow,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "SubText" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, "SubText")
		end

		Section.Root = New("Frame", {
			Name = "Section_" .. tostring(Title or "Group"),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Creator.Pad(4, 0, 2, 0),
			Creator.List("y", 8),
			TitleRow,
			CardFrame,
		})

		Creator.Watch(CardFrame, function(t)
			paintSectionChrome(t, false)
		end)

		function Section:SetOpen()
		end
	end

	Creator.ApplyOrder(Parent, Section.Root, Config)

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = tostring(NewTitle or "")
	end

	function Section:SetTitleColor(Color)
		ExplicitTitleColor = Creator.ResolveColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, IsCollapsible and "Text" or "SubText")
	end

	function Section:SetAccent(Color)
		AccentColor = Creator.ResolveColor(Color)
		Section.AccentColor = AccentColor
		paintSectionChrome(nil, true)
	end

	function Section:Destroy()
		if Section.Root then
			Section.Root:Destroy()
		end
	end

	Creator.AttachOrderMethods(Section, Section.Root)
	return Section
end
