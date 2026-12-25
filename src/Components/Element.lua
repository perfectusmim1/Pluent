-- Context-aware Element row primitive:
--   - Inside a SectionCard: flat transparent Script Creator row separated by 1px $Line inset dividers
--     (zero double-boxing!) with soft inset hover wash.
--   - Inside a multi-column Row or direct Tab: crisp standalone $Raised + $Line card.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	local InSection = (Parent ~= nil and Parent.Name == "SectionCard")
	local AccentColor = Creator.ResolveColor(StyleConfig.AccentColor)
	local SurfaceColor = Creator.ResolveColor(StyleConfig.SurfaceColor)

	Element.InSection = InSection

	Element.TitleLabel = New("TextLabel", {
		Name = "_ElementTitle",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Title or "",
		RichText = true,
		TextSize = 15,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})

	Element.DescLabel = New("TextLabel", {
		Name = "_ElementDesc",
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		Text = Desc or "",
		RichText = true,
		TextSize = 14,
		LineHeight = 1.2,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local padX = InSection and 16 or 12
	local padY = InSection and 13 or 10

	Element.LabelHolder = New("Frame", {
		Name = "LabelHolder",
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(padX, 0),
		Size = UDim2.new(1, -(padX * 2), 0, 0),
		ZIndex = 4,
	}, {
		Creator.List("y", 2),
		Creator.Pad(padY, 0, padY, 0),
		Element.TitleLabel,
		Element.DescLabel,
	})

	local Children = {
		Element.LabelHolder,
	}

	local baseRole = nil
	local baseAlpha = 1

	if InSection and not SurfaceColor then
		-- Flat Script Creator row inside SectionCard: 1px inset hairline at top (toggled by Section)
		Element.Divider = New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})
		table.insert(Children, Element.Divider)

		Element.Border = Creator.Stroke("Line", 1, 1, "inner")
		table.insert(Children, Element.Border)
	else
		-- Standalone card (inside multi-column Row or direct Tab)
		baseRole = SurfaceColor == nil and "Raised" or nil
		baseAlpha = StyleConfig.BaseTransparency ~= nil and StyleConfig.BaseTransparency or 0
		Element.Border = Creator.Stroke("Line", 0, 1, "inner")
		table.insert(Children, Creator.Corner(Creator.Radius.Control))
		table.insert(Children, Element.Border)
	end

	Element.Frame = New("TextButton", {
		Name = "Element_" .. tostring(Title or "Item"),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = baseAlpha,
		BackgroundColor3 = SurfaceColor or Color3.new(1, 1, 1),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = false,
		Text = "",
		LayoutOrder = 0,
		Parent = Parent,
		ThemeTag = baseRole and { BackgroundColor3 = baseRole } or nil,
	}, Children)

	Creator.ApplyOrder(Parent, Element.Frame, StyleConfig)
	Creator.OverflowHint(Element.Frame, Element.TitleLabel)

	function Element:SetTitle(Set)
		Element.TitleLabel.Text = tostring(Set or "")
	end

	function Element:SetDesc(Set)
		local str = Set ~= nil and tostring(Set) or ""
		Element.DescLabel.Visible = str ~= ""
		Element.DescLabel.Text = str
	end

	function Element:SetTitleColor(Color)
		Creator.ApplyCustomColor(Element.TitleLabel, "TextColor3", Color, "Text")
	end

	function Element:SetDescColor(Color)
		Creator.ApplyCustomColor(Element.DescLabel, "TextColor3", Color, "SubText")
	end

	function Element:Destroy()
		if Element.Frame then
			Element.Frame:Destroy()
		end
	end

	Creator.AttachOrderMethods(Element, Element.Frame)

	Element:SetTitle(Title)
	Element:SetDesc(Desc)

	if StyleConfig.TitleColor then
		Element:SetTitleColor(StyleConfig.TitleColor)
	end
	if StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor then
		Element:SetDescColor(StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor)
	end

	-- Tactile hover & press response (calm inset wash inside SectionCard; subtle lift on standalone card)
	if Hover and not StyleConfig.UseSheen then
		local hoverColor = StyleConfig.HoverTintColor or AccentColor
		local HoverOverlay = New("Frame", {
			Name = "_HoverOverlay",
			Position = InSection and UDim2.fromOffset(5, 3) or UDim2.new(),
			Size = InSection and UDim2.new(1, -10, 1, -6) or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BackgroundColor3 = hoverColor or Color3.new(1, 1, 1),
			ZIndex = 2,
			Parent = Element.Frame,
			ThemeTag = not hoverColor and { BackgroundColor3 = "Hover" } or nil,
		}, {
			Creator.Corner(InSection and 8 or Creator.Radius.Control),
		})
		Element.HoverOverlay = HoverOverlay

		local hoverAlpha = hoverColor and 0.90 or (InSection and 0.42 or 0.35)
		local pressAlpha = hoverColor and 0.82 or (InSection and 0.22 or 0.16)
		local hovering = false

		Element.Frame.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			hovering = true
			Motion.spring(HoverOverlay, { BackgroundTransparency = hoverAlpha }, 8.5, 1)
			if not InSection then
				Creator.Paint(Element.Border, "Color", "Strong", 8)
			end
		end)

		Element.Frame.MouseLeave:Connect(function()
			hovering = false
			Motion.spring(HoverOverlay, { BackgroundTransparency = 1 }, 6.5, 1)
			if not InSection then
				Creator.Paint(Element.Border, "Color", "Line", 6.5)
			end
		end)

		Element.Frame.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HoverOverlay, { BackgroundTransparency = pressAlpha }, 11, 1)
			end
		end)

		Element.Frame.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HoverOverlay, { BackgroundTransparency = hovering and hoverAlpha or 1 }, 7, 1)
			end
		end)
	end

	return Element
end
