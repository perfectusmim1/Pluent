local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	local AccentColor = Creator.ResolveColor(StyleConfig.AccentColor)
	local SurfaceColor = Creator.ResolveColor(StyleConfig.SurfaceColor)

	Element.TitleLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Title,
		RichText = true,
		TextColor3 = Color3.fromRGB(246, 246, 250),
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 3,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Element.DescLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = Desc,
		RichText = true,
		TextColor3 = Color3.fromRGB(172, 172, 186),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 15),
		ZIndex = 3,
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
		ZIndex = 3,
	}, {
		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 2),
		}),
		New("UIPadding", {
			PaddingBottom = UDim.new(0, 11),
			PaddingTop = UDim.new(0, 11),
		}),
		Element.TitleLabel,
		Element.DescLabel,
	})

	-- Keep an invisible border reference for backward compatibility without rendering noisy thin outlines
	Element.Border = New("UIStroke", {
		Transparency = 1,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		ThemeTag = {
			Color = "ElementBorder",
		},
	})

	local Children = {
		New("UICorner", {
			CornerRadius = UDim.new(0, 11),
		}),
		Element.Border,
		Element.LabelHolder,
	}

	-- Soft ambient tonal tint when Section Accent is active (borderless, no vertical bars!)
	if AccentColor and not SurfaceColor then
		Element.AccentTint = New("Frame", {
			Name = "SectionAccentTint",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = AccentColor,
			BackgroundTransparency = 0.90,
			ZIndex = 1,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 11) }),
		})
		table.insert(Children, Element.AccentTint)
	end

	Element.Frame = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = StyleConfig.BaseTransparency or 0.905,
		BackgroundColor3 = SurfaceColor or Color3.fromRGB(255, 255, 255),
		Parent = Parent,
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		Text = "",
		LayoutOrder = 0,
		ThemeTag = not SurfaceColor and {
			BackgroundColor3 = "Element",
			BackgroundTransparency = StyleConfig.BaseTransparency == nil and "ElementTransparency" or nil,
		} or nil,
	}, Children)

	-- Dynamic positional ordering (Before / After / Index / LayoutOrder)
	Creator.ApplyOrder(Parent, Element.Frame, StyleConfig)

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

	Creator.AttachOrderMethods(Element, Element.Frame)

	Element:SetTitle(Title)
	Element:SetDesc(Desc)

	if StyleConfig.TitleColor then
		Element:SetTitleColor(StyleConfig.TitleColor)
	end
	if StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor then
		Element:SetDescColor(StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor)
	end

	-- Pure tonal adaptive hover & press feedback (zero thin outline borders, crisp luminance-aware surface lift!)
	if Hover then
		local CustomBaseAlpha = StyleConfig.BaseTransparency
		local InitAlpha = CustomBaseAlpha ~= nil and CustomBaseAlpha or Creator.GetThemeProperty("ElementTransparency")
		local Motor, SetTransparency = Creator.SpringMotor(
			InitAlpha,
			Element.Frame,
			"BackgroundTransparency",
			false,
			CustomBaseAlpha == nil,
			{ frequency = 11, dampingRatio = 0.92 }
		)
		Element._SetTransparency = SetTransparency

		local function ResolveAdaptiveHoverColor()
			if StyleConfig.HoverTintColor then
				return StyleConfig.HoverTintColor
			end
			if SurfaceColor then
				if Creator.GetLuminance(SurfaceColor) > 0.62 then
					return Color3.fromRGB(16, 16, 20)
				end
				return Color3.fromRGB(255, 255, 255)
			end
			if AccentColor then
				return Creator.MixColor(AccentColor, Color3.fromRGB(255, 255, 255), 0.45)
			end
			return Creator.GetThemeProperty("Hover")
		end

		local HoverOverlay = New("Frame", {
			Name = "HoverOverlay",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BackgroundColor3 = ResolveAdaptiveHoverColor(),
			ZIndex = 2,
			Parent = Element.Frame,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 11),
			}),
		})
		Element.HoverOverlay = HoverOverlay

		Creator.AddThemeObject(HoverOverlay, {
			BackgroundColor3 = function()
				HoverOverlay.BackgroundColor3 = ResolveAdaptiveHoverColor()
			end,
		})

		local Hovering = false

		local function getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return CustomBaseAlpha
			end
			return Creator.GetThemeProperty("ElementTransparency")
		end

		local function getHoverAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, base - 0.11)
			end
			local delta = Creator.GetThemeProperty("HoverChange") or 0.055
			return math.clamp(base - delta, 0, 1)
		end

		local function getPressAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, base - 0.17)
			end
			return math.clamp(base - 0.02, 0, 1)
		end

		local function getHoverOverlayAlpha()
			if SurfaceColor then
				return 0.85
			elseif AccentColor then
				return 0.86
			end
			return Creator.IsLightTheme() and 0.90 or 0.89
		end

		local function getPressOverlayAlpha()
			if SurfaceColor then
				return 0.78
			elseif AccentColor then
				return 0.80
			end
			return Creator.IsLightTheme() and 0.84 or 0.83
		end

		Creator.AddSignal(Element.Frame.MouseEnter, function()
			Hovering = true
			SetTransparency(getHoverAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getHoverOverlayAlpha() }, Creator.Motion.Fast)
			if Element.AccentTint then
				Creator.Tween(Element.AccentTint, { BackgroundTransparency = 0.84 }, Creator.Motion.Fast)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseLeave, function()
			Hovering = false
			SetTransparency(getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			if Element.AccentTint then
				Creator.Tween(Element.AccentTint, { BackgroundTransparency = 0.90 }, Creator.Motion.Smooth)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Down, function()
			SetTransparency(getPressAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getPressOverlayAlpha() }, Creator.Motion.Fast)
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Up, function()
			SetTransparency(Hovering and getHoverAlpha() or getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = Hovering and getHoverOverlayAlpha() or 1 }, Creator.Motion.Smooth)
		end)
	end

	return Element
end
