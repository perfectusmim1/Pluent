local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	Element.TitleLabel = New("TextLabel", {
		FontFace = Font.new("rbxassetid://12187372629", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
		Text = Title,
		RichText = true,
		TextColor3 = Color3.fromRGB(244, 244, 246),
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Element.DescLabel = New("TextLabel", {
		FontFace = Font.new("rbxassetid://12187372629", Enum.FontWeight.Medium, Enum.FontStyle.Normal),
		Text = Desc,
		RichText = true,
		TextColor3 = Color3.fromRGB(167, 167, 174),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 14),
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	Element.LabelHolder = New("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -32, 0, 0),
	}, {
		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 2),
		}),
		New("UIPadding", {
			PaddingBottom = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 12),
		}),
		Element.TitleLabel,
		Element.DescLabel,
	})

	Element.Border = New("UIStroke", {
		Transparency = 0.45,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.fromRGB(45, 45, 53),
		ThemeTag = {
			Color = "ElementBorder",
		},
	})

	Element.Frame = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 0.94,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Parent = Parent,
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		LayoutOrder = 7,
		ThemeTag = {
			BackgroundColor3 = "Element",
			BackgroundTransparency = "ElementTransparency",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 11),
		}),
		Element.Border,
		Element.LabelHolder,
	})

	function Element:SetTitle(Set)
		Element.TitleLabel.Text = Set
	end

	function Element:SetDesc(Set)
		if Set == nil then
			Set = ""
		end
		if Set == "" then
			Element.DescLabel.Visible = false
		else
			Element.DescLabel.Visible = true
		end
		Element.DescLabel.Text = Set
	end

	function Element:SetTitleColor(Color)
		Creator.ApplyCustomColor(Element.TitleLabel, "TextColor3", Color, "Text")
	end

	function Element:SetDescColor(Color)
		Creator.ApplyCustomColor(Element.DescLabel, "TextColor3", Color, "SubText")
	end

	function Element:Destroy()
		Element.Frame:Destroy()
	end

	Element:SetTitle(Title)
	Element:SetDesc(Desc)

	if StyleConfig.TitleColor then
		Element:SetTitleColor(StyleConfig.TitleColor)
	end
	if StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor then
		Element:SetDescColor(StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor)
	end

	if Hover then
		Creator.CreateRipple(Element.Frame)
		local Motor, SetTransparency = Creator.SpringMotor(
			Creator.GetThemeProperty("ElementTransparency"),
			Element.Frame,
			"BackgroundTransparency",
			false,
			true,
			{ frequency = 10, dampingRatio = 0.92 }
		)
		Element._SetTransparency = SetTransparency

		local Hovering = false
		local BaseStrokeTrans = StyleConfig.BaseStrokeTransparency or Element.Border.Transparency
		local HoverStrokeTrans = StyleConfig.HoverStrokeTransparency or 0.18

		Creator.AddSignal(Element.Frame.MouseEnter, function()
			Hovering = true
			local base = Creator.GetThemeProperty("ElementTransparency")
			local change = Creator.GetThemeProperty("HoverChange")
			SetTransparency(math.clamp(base - change * 1.15, 0, 1))
			Creator.Tween(Element.Border, { Transparency = HoverStrokeTrans }, Creator.Motion.Smooth)
		end)
		Creator.AddSignal(Element.Frame.MouseLeave, function()
			Hovering = false
			SetTransparency(Creator.GetThemeProperty("ElementTransparency"))
			Creator.Tween(Element.Border, { Transparency = BaseStrokeTrans }, Creator.Motion.Smooth)
		end)
		Creator.AddSignal(Element.Frame.MouseButton1Down, function()
			local base = Creator.GetThemeProperty("ElementTransparency")
			local change = Creator.GetThemeProperty("HoverChange")
			SetTransparency(math.clamp(base - change * 1.75, 0, 1))
			-- Rayfield-inspired subtle stroke dip on press (zero text jitter)
			Creator.Tween(Element.Border, { Transparency = 0.8 }, Creator.Motion.Fast)
		end)
		Creator.AddSignal(Element.Frame.MouseButton1Up, function()
			local base = Creator.GetThemeProperty("ElementTransparency")
			local change = Creator.GetThemeProperty("HoverChange")
			SetTransparency(Hovering and math.clamp(base - change * 1.15, 0, 1) or base)
			Creator.Tween(Element.Border, { Transparency = Hovering and HoverStrokeTrans or BaseStrokeTrans }, Creator.Motion.Smooth)
		end)
	end

	return Element
end
