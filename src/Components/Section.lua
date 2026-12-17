local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New

return function(Title, Parent, Justify, Config)
	Config = Config or {}
	local Section = {}

	local JustifyMap = {
		Left = "Left",
		Center = "Center",
		Right = "Right",
	}

	Justify = JustifyMap[Justify] or JustifyMap.Left

	-- Section-level accent color (themes the header AND every child element inside this section!)
	local AccentColor = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.ThemeColor or Config.Color)
	local CustomTitleColor = Creator.ResolveColor(Config.TitleColor) or AccentColor

	Section.AccentColor = AccentColor

	Section.Layout = New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	Section.Container = New("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 1,
	}, {
		Section.Layout,
	})

	local HeaderChildren = {}
	local TitleXOffset = 2

	if AccentColor then
		Section.AccentPill = New("Frame", {
			Name = "SectionAccentPill",
			Size = UDim2.fromOffset(4, 15),
			Position = UDim2.new(0, 2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = AccentColor,
			BackgroundTransparency = 0,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		table.insert(HeaderChildren, Section.AccentPill)
		TitleXOffset = 12
	end

	Section.TitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		TextTransparency = 0,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 16,
		TextXAlignment = Justify,
		TextYAlignment = "Center",
		Size = UDim2.new(1, -(TitleXOffset + 10), 0, 22),
		Position = UDim2.fromOffset(TitleXOffset, 0),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})
	table.insert(HeaderChildren, Section.TitleLabel)

	if CustomTitleColor then
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", CustomTitleColor, "Text")
	end

	local HeaderFrame = New("Frame", {
		Name = "SectionHeader",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 2),
	}, HeaderChildren)

	Section.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 0,
		Parent = Parent,
	}, {
		HeaderFrame,
		Section.Container,
	})

	Creator.ApplyOrder(Parent, Section.Root, Config)

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = NewTitle
	end

	function Section:SetTitleColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", Color, "Text")
	end

	function Section:SetAccent(Color)
		local resolved = Creator.ResolveColor(Color)
		Section.AccentColor = resolved
		if Section.AccentPill and resolved then
			Section.AccentPill.BackgroundColor3 = resolved
		end
		if resolved then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", resolved, "Text")
		end
	end

	function Section:Destroy()
		if Section.Root then
			Section.Root:Destroy()
		end
	end

	Creator.AttachOrderMethods(Section, Section.Root)

	Creator.AddSignal(Section.Layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Section.Container.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y)
		Section.Root.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y + 32)
	end)
	return Section
end
