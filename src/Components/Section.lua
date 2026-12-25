-- Script Creator grouped Section card: crisp muted heading above a single seamless $Panel
-- container (zero double-boxing!) with automatic dynamic 1px $Line inset dividers between rows
-- and optional zero-snap Collapsible expander.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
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
	local CustomTitleColor = Creator.ResolveColor(Config.TitleColor) or AccentColor
	local IsCollapsible = Config.Collapsible == true
	local StartOpen = Config.DefaultOpen ~= false

	Section.AccentColor = AccentColor

	local TitleRow = New("Frame", {
		Name = "SectionHeader",
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
	})

	local AccentDot = nil
	if AccentColor then
		AccentDot = New("Frame", {
			Name = "AccentDot",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = AccentColor,
			ZIndex = 3,
			Parent = TitleRow,
		}, {
			Creator.Round(),
		})
	end

	local titleInset = AccentColor and 15 or 2
	Section.TitleLabel = New("TextLabel", {
		Name = "Title",
		RichText = true,
		Text = Title or "",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 13,
		TextXAlignment = Justify,
		TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(titleInset, 0),
		Size = UDim2.new(1, -titleInset - (IsCollapsible and 26 or 4), 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = TitleRow,
		ThemeTag = not CustomTitleColor and { TextColor3 = "SubText" } or nil,
	})
	if CustomTitleColor then
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", CustomTitleColor, "SubText")
	end

	-- Single seamless $Panel card with zero outer gap; rows separate cleanly with 1px $Line dividers!
	local CardLayout = Creator.List("y", 0)
	local CardStroke = Creator.Stroke(AccentColor and nil or "Line", AccentColor and 0.45 or 0, 1, "inner")
	if AccentColor then
		CardStroke.Color = AccentColor
	end

	local CardFrame = New("Frame", {
		Name = "SectionCard",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = false,
		LayoutOrder = 2,
		ThemeTag = { BackgroundColor3 = "Panel" },
	}, {
		Creator.Corner(Creator.Radius.Card),
		CardStroke,
		CardLayout,
	})

	local RootPad = Creator.Pad(4, 0, 2, 0)
	local RootList = Creator.List("y", IsCollapsible and 0 or 7)
	local EmptyDivider = (not IsCollapsible) and New("Frame", {
		Name = "_EmptyDivider",
		Size = UDim2.new(1, 0, 0, 1),
		BorderSizePixel = 0,
		Visible = false,
		LayoutOrder = 2,
		ZIndex = 3,
		ThemeTag = { BackgroundColor3 = "Line" },
	}) or nil

	-- Keep top 1px hairline dividers strictly on non-first flat rows, and collapse redundant
	-- dividers & excessive padding around consecutive boxed Button rows / button-only Rows.
	-- When a non-collapsible Section has no children (legacy Fluent header style), hide the
	-- empty CardFrame and render a clean balanced 1px hairline under the title instead.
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
		if not IsCollapsible then
			local isEmpty = (total == 0)
			CardFrame.Visible = not isEmpty
			if EmptyDivider then
				EmptyDivider.Visible = isEmpty
			end
			TitleRow.Size = UDim2.new(1, 0, 0, isEmpty and 18 or 22)
			RootList.Padding = UDim.new(0, isEmpty and 5 or 7)
			RootPad.PaddingBottom = UDim.new(0, isEmpty and 0 or 2)
		end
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

	local RootChildren = {
		RootPad,
		RootList,
		TitleRow,
	}
	if EmptyDivider then
		table.insert(RootChildren, EmptyDivider)
	end

	local Expander = nil
	if IsCollapsible then
		local chevronImg = Icons.Image({
			Icon = "chevron-down",
			Size = UDim2.fromOffset(14, 14),
			Colors = { "SubText" },
		}).IconFrame
		chevronImg.AnchorPoint = Vector2.new(0.5, 0.5)
		chevronImg.Position = UDim2.fromScale(0.5, 0.5)

		local socket = New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -2, 0.5, 0),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Parent = TitleRow,
		}, { chevronImg })

		local hitBtn = New("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 4,
			Parent = TitleRow,
		})

		Expander = Creator.Expander({
			LayoutOrder = 2,
			Gap = 0,
			Pad = { 7, 0, 2, 0 },
		})
		CardFrame.Parent = Expander.Body
		table.insert(RootChildren, Expander.Root)

		local function syncOpen(open, instant)
			Expander:SetOpen(open, instant)
			if instant or Creator.IsReducedMotion() then
				chevronImg.Rotation = open and 0 or -90
			else
				Motion.spring(chevronImg, { Rotation = open and 0 or -90 }, 6.5, 0.78)
			end
		end

		hitBtn.MouseEnter:Connect(function()
			if Creator.CanHover() then
				if not CustomTitleColor then
					Creator.Paint(Section.TitleLabel, "TextColor3", "Text", 8)
				end
				Creator.Paint(chevronImg, "ImageColor3", "Text", 8)
			end
		end)
		hitBtn.MouseLeave:Connect(function()
			if not CustomTitleColor then
				Creator.Paint(Section.TitleLabel, "TextColor3", "SubText", 6)
			end
			Creator.Paint(chevronImg, "ImageColor3", "SubText", 6)
		end)
		hitBtn.Activated:Connect(function()
			syncOpen(not Expander.Open, false)
		end)

		function Section:SetOpen(open, instant)
			syncOpen(open, instant)
		end

		task.defer(function()
			syncOpen(StartOpen, true)
		end)
	else
		table.insert(RootChildren, CardFrame)
		function Section:SetOpen()
		end
	end

	Section.Root = New("Frame", {
		Name = "Section_" .. tostring(Title or "Group"),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 0,
		Parent = Parent,
	}, RootChildren)

	Creator.ApplyOrder(Parent, Section.Root, Config)
	scheduleSync()

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = tostring(NewTitle or "")
	end

	function Section:SetTitleColor(Color)
		CustomTitleColor = Creator.ResolveColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", CustomTitleColor, "SubText")
	end

	function Section:SetAccent(Color)
		local resolved = Creator.ResolveColor(Color)
		Section.AccentColor = resolved
		if resolved then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", resolved, "SubText")
			CardStroke.Color = resolved
			CardStroke.Transparency = 0.45
			if AccentDot then
				AccentDot.BackgroundColor3 = resolved
			end
		else
			Creator.OverrideTag(CardStroke, { Color = "Line" })
			CardStroke.Transparency = 0
		end
	end

	function Section:Destroy()
		if Section.Root then
			Section.Root:Destroy()
		end
	end

	Creator.AttachOrderMethods(Section, Section.Root)
	return Section
end
