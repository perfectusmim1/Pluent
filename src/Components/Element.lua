local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	Element.TitleLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Title,
		RichText = true,
		TextColor3 = Color3.fromRGB(244, 244, 246),
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Element.DescLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = Desc,
		RichText = true,
		TextColor3 = Color3.fromRGB(174, 174, 184),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 15),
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
		Transparency = 0.78,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.fromRGB(255, 255, 255),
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
		ClipsDescendants = true,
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
		local CustomBaseAlpha = StyleConfig.BaseTransparency
		local InitAlpha = CustomBaseAlpha ~= nil and CustomBaseAlpha or Creator.GetThemeProperty("ElementTransparency")
		local Motor, SetTransparency = Creator.SpringMotor(
			InitAlpha,
			Element.Frame,
			"BackgroundTransparency",
			false,
			CustomBaseAlpha == nil,
			{ frequency = 10, dampingRatio = 0.92 }
		)
		Element._SetTransparency = SetTransparency

		-- Dedicated smooth hover tint overlay (clear color shift on hover even for solid/dark buttons, zero white click flash)
		local HoverOverlay = New("Frame", {
			Name = "HoverOverlay",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 1,
			Parent = Element.Frame,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 11),
			}),
		})
		Element.HoverOverlay = HoverOverlay

		local Hovering = false
		local BaseStrokeTrans = StyleConfig.BaseStrokeTransparency or 0.72
		local HoverStrokeTrans = StyleConfig.HoverStrokeTransparency or 0.36
		Element.Border.Transparency = BaseStrokeTrans

		local function getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return CustomBaseAlpha
			end
			return Creator.GetThemeProperty("ElementTransparency")
		end

		local function getHoverAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, CustomBaseAlpha - 0.08)
			end
			return math.clamp(getBaseAlpha() - 0.045, 0, 1)
		end

		local function getPressAlpha()
			if CustomBaseAlpha ~= nil then
				return math.min(1, CustomBaseAlpha + 0.05)
			end
			return math.clamp(getBaseAlpha() + 0.015, 0, 1)
		end

		Creator.AddSignal(Element.Frame.MouseEnter, function()
			Hovering = true
			SetTransparency(getHoverAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 0.945 }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, { Transparency = HoverStrokeTrans }, Creator.Motion.Smooth)
		end)
		Creator.AddSignal(Element.Frame.MouseLeave, function()
			Hovering = false
			SetTransparency(getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, { Transparency = BaseStrokeTrans }, Creator.Motion.Smooth)
		end)
		Creator.AddSignal(Element.Frame.MouseButton1Down, function()
			SetTransparency(getPressAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 0.985 }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, { Transparency = math.min(1, BaseStrokeTrans + 0.12) }, Creator.Motion.Fast)
		end)
		Creator.AddSignal(Element.Frame.MouseButton1Up, function()
			SetTransparency(Hovering and getHoverAlpha() or getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = Hovering and 0.945 or 1 }, Creator.Motion.Smooth)
			Creator.Tween(Element.Border, { Transparency = Hovering and HoverStrokeTrans or BaseStrokeTrans }, Creator.Motion.Smooth)
		end)
	end

	return Element
end
