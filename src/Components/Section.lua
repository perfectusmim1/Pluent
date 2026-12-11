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

	Section.TitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		TextTransparency = 0,
		FontFace = Font.new("rbxassetid://12187372629", Enum.FontWeight.Bold, Enum.FontStyle.Normal),
		TextSize = 15,
		TextXAlignment = Justify,
		TextYAlignment = "Center",
		Size = UDim2.new(1, -12, 0, 20),
		Position = UDim2.fromOffset(2, 3),
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local CustomTitleColor = Config.TitleColor or Config.Color
	if CustomTitleColor then
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", CustomTitleColor, "Text")
	end

	Section.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 7,
		Parent = Parent,
	}, {
		Section.TitleLabel,
		Section.Container,
	})

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = NewTitle
	end

	function Section:SetTitleColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", Color, "Text")
	end

	Creator.AddSignal(Section.Layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Section.Container.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y)
		Section.Root.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y + 32)
	end)
	return Section
end
