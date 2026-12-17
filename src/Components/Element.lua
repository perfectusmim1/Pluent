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

	local HasAccentBar = AccentColor ~= nil and StyleConfig.ShowAccentBar ~= false
	local LabelLeftPad = HasAccentBar and 17 or 14

	Element.LabelHolder = New("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(LabelLeftPad, 0),
		Size = UDim2.new(1, -(LabelLeftPad + 18), 0, 0),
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

	local BaseStrokeTrans = StyleConfig.BaseStrokeTransparency or (AccentColor and 0.56 or 0.62)
	local HoverStrokeTrans = StyleConfig.HoverStrokeTransparency or (AccentColor and 0.10 or 0.16)

	Element.Border = New("UIStroke", {
		Transparency = BaseStrokeTrans,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = AccentColor or Color3.fromRGB(255, 255, 255),
		ThemeTag = not AccentColor and {
			Color = "ElementBorder",
		} or nil,
	})

	local Children = {
		New("UICorner", {
			CornerRadius = UDim.new(0, 11),
		}),
		Element.Border,
		Element.LabelHolder,
	}

	-- Subtle vertical accent bar when inheriting a Section color theme (e.g. Easy/Medium/Hard)
	if HasAccentBar then
		Element.AccentBar = New("Frame", {
			Name = "SectionAccentBar",
			Size = UDim2.new(0, 3, 0.54, 0),
			Position = UDim2.new(0, 5, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = AccentColor,
			BackgroundTransparency = 0.12,
			ZIndex = 4,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		table.insert(Children, Element.AccentBar)
	end

	-- Optional subtle ambient surface tint when Section Accent is active without custom button SurfaceColor
	if AccentColor and not SurfaceColor then
		Element.AccentTint = New("Frame", {
			Name = "SectionAccentTint",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = AccentColor,
			BackgroundTransparency = 0.935,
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

	-- Adaptive hover & press response (computes unmistakable contrast for default, light, dark, semantic & custom surfaces!)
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
				-- If surface is bright, darken slightly on hover; if dark/saturated, brighten cleanly
				if Creator.GetLuminance(SurfaceColor) > 0.62 then
					return Color3.fromRGB(20, 20, 26)
				end
				return Color3.fromRGB(255, 255, 255)
			end
			if AccentColor then
				return Creator.MixColor(AccentColor, Color3.fromRGB(255, 255, 255), 0.35)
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
		Element.Border.Transparency = BaseStrokeTrans

		local function getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return CustomBaseAlpha
			end
			return Creator.GetThemeProperty("ElementTransparency")
		end

		local function getHoverAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				-- For tinted cards (e.g. 0.80), make deeper/richer; for solid cards (0.05), keep crisp
				return math.max(0, base - 0.10)
			end
			local delta = Creator.GetThemeProperty("HoverChange") or 0.055
			return math.clamp(base - delta, 0, 1)
		end

		local function getPressAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, base - 0.16)
			end
			return math.clamp(base - 0.02, 0, 1)
		end

		local function getHoverOverlayAlpha()
			if SurfaceColor then
				return 0.86
			elseif AccentColor then
				return 0.88
			end
			return Creator.IsLightTheme() and 0.91 or 0.90
		end

		local function getPressOverlayAlpha()
			if SurfaceColor then
				return 0.80
			elseif AccentColor then
				return 0.82
			end
			return Creator.IsLightTheme() and 0.86 or 0.85
		end

		local function getHoverBorderColor()
			if AccentColor then
				return Creator.MixColor(AccentColor, Color3.fromRGB(255, 255, 255), 0.22)
			elseif SurfaceColor then
				return Creator.MixColor(SurfaceColor, Color3.fromRGB(255, 255, 255), 0.25)
			end
			local borderCol = Creator.GetThemeProperty("ElementBorder")
			local accentCol = Creator.GetThemeProperty("Accent")
			return Creator.MixColor(borderCol, accentCol, 0.32)
		end

		local function getBaseBorderColor()
			if AccentColor then
				return AccentColor
			elseif SurfaceColor then
				return SurfaceColor
			end
			return Creator.GetThemeProperty("ElementBorder")
		end

		Creator.AddSignal(Element.Frame.MouseEnter, function()
			Hovering = true
			SetTransparency(getHoverAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getHoverOverlayAlpha() }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, {
				Transparency = HoverStrokeTrans,
				Color = getHoverBorderColor(),
			}, Creator.Motion.Fast)
			if Element.AccentBar then
				Creator.Tween(Element.AccentBar, {
					Size = UDim2.new(0, 3, 0.72, 0),
					BackgroundTransparency = 0,
				}, Creator.Motion.Smooth)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseLeave, function()
			Hovering = false
			SetTransparency(getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, {
				Transparency = BaseStrokeTrans,
				Color = getBaseBorderColor(),
			}, Creator.Motion.Smooth)
			if Element.AccentBar then
				Creator.Tween(Element.AccentBar, {
					Size = UDim2.new(0, 3, 0.54, 0),
					BackgroundTransparency = 0.12,
				}, Creator.Motion.Smooth)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Down, function()
			SetTransparency(getPressAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getPressOverlayAlpha() }, Creator.Motion.Fast)
			Creator.Tween(Element.Border, { Transparency = math.max(0, HoverStrokeTrans - 0.06) }, Creator.Motion.Fast)
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Up, function()
			SetTransparency(Hovering and getHoverAlpha() or getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = Hovering and getHoverOverlayAlpha() or 1 }, Creator.Motion.Smooth)
			Creator.Tween(Element.Border, {
				Transparency = Hovering and HoverStrokeTrans or BaseStrokeTrans,
				Color = Hovering and getHoverBorderColor() or getBaseBorderColor(),
			}, Creator.Motion.Smooth)
		end)
	end

	return Element
end
