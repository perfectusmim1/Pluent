-- Tactile Script Creator Button element:
--   - Cursor-following UIGradient sheen + press ripple on every button face
--   - 3px physical brick depth on Solid / Primary CTAs
--   - Context-aware: inside SectionCard with Description -> flat settings action row with compact right button;
--     inside SectionCard without Description -> cleanly padded section slot with hairline divider;
--     inside multi-column Row -> direct compact Sheen button!

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "Button"

function Element:New(Config)
	assert(Config.Title, "Button - Missing Title")
	Config.Callback = Config.Callback or function() end

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local InRow = (self.Type == "Row")

	local Variant = Config.Variant
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local CustomColor = Creator.ResolveColor(Config.Color or Config.BackgroundColor)

	local SemanticKey = nil
	if Variant == "Primary" or Variant == "Accent" then
		SemanticKey = "Accent"
	elseif Variant == "Success" then
		SemanticKey = "Success"
	elseif Variant == "Danger" then
		SemanticKey = "Danger"
	elseif Variant == "Warning" then
		SemanticKey = "Warning"
	end

	local IsSolid = Config.Solid == true
	local HasSpecialTone = (CustomColor ~= nil) or (SemanticKey ~= nil)
	local Depth = IsSolid and 3 or (InRow and 0 or 2)
	-- Preserve bright theme Accent (like Baseplate yellow) with its audited ink,
	-- while deepening Danger/Success/Warning/custom solid fills to rich jewel tones with crisp WHITE ink!
	local AllowDarkSolidInk = (SemanticKey == "Accent" and CustomColor == nil)

	local ConfirmEnabled = Config.Confirm == true or type(Config.Confirm) == "table"
	local ConfirmText = (type(Config.Confirm) == "table" and Config.Confirm.Text) or "Click again to confirm"
	local ConfirmDuration = (type(Config.Confirm) == "table" and tonumber(Config.Confirm.Duration)) or 3.0
	local ConfirmIcon = (type(Config.Confirm) == "table" and Config.Confirm.Icon) or "alert-triangle"
	local confirming = false
	local confirmToken = 0

	local function resolveSolid(t)
		local base = CustomColor or (SemanticKey and t[SemanticKey]) or t.Accent
		return Creator.SolidTone(base, AllowDarkSolidInk)
	end

	local function resolveSurface(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill
		end
		return t.Raised
	end

	local function resolveHigh(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill:Lerp(Color3.new(1, 1, 1), 0.18)
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill:Lerp(Color3.new(1, 1, 1), 0.24)
		end
		-- On hover/focus, softly wash the button background with its variant/accent tone (matches Toggle hover row!)
		local base = CustomColor or (SemanticKey and t[SemanticKey]) or nil
		if base then
			return t.Raised:Lerp(base, t.Dark and 0.16 or 0.11)
		end
		return t.Hover
	end

	local function resolveDeep(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill:Lerp(Color3.new(0, 0, 0), 0.40)
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill:Lerp(Color3.new(0, 0, 0), 0.40)
		end
		return t.Dark and t.Recessed:Lerp(Color3.new(0, 0, 0), 0.46) or t.Line
	end

	-- Outer wrapper when placed directly inside a seamless SectionCard so hairline dividers & padding stay crisp
	local OuterSlot = nil
	local ButtonParent = self.Container
	if InSection then
		local Divider = New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local PadWrap = New("Frame", {
			Name = "BtnPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(10, 16, 10, 16),
		})

		OuterSlot = New("Frame", {
			Name = "ButtonRow_" .. tostring(Config.Title),
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, {
			Divider,
			PadWrap,
		})
		Creator.ApplyOrder(self.Container, OuterSlot, Config)
		ButtonParent = PadWrap
	end

	local Holder = New("TextButton", {
		Name = "Button_" .. tostring(Config.Title),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = "",
		LayoutOrder = 0,
		Parent = ButtonParent,
	})
	if not InSection then
		Creator.ApplyOrder(self.Container, Holder, Config)
	end

	local SideBrick = nil
	if Depth > 0 then
		SideBrick = New("Frame", {
			Name = "BrickSide",
			Position = UDim2.fromOffset(0, Depth),
			Size = UDim2.new(1, 0, 1, -Depth),
			ZIndex = 1,
			Parent = Holder,
		}, { Creator.Corner(Creator.Radius.Control) })
		Creator.Watch(SideBrick, function(t)
			SideBrick.BackgroundColor3 = resolveDeep(t)
		end)
	end

	local FaceStroke = (not IsSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil

	local Face = New("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(),
		ZIndex = 2,
		Parent = Holder,
	}, {
		Creator.Corner(Creator.Radius.Control),
	})
	if FaceStroke then
		FaceStroke.Parent = Face
	end

	if Depth > 0 then
		New("UIPadding", { PaddingBottom = UDim.new(0, Depth), Parent = Holder })
	end

	local Sheen = Creator.Sheen(Face, resolveSurface, resolveHigh)

	local CustomTitleColor = Creator.ResolveColor(Config.TitleColor)
	local CustomDescColor = Creator.ResolveColor(Config.DescriptionColor)
	local CustomIconColor = Creator.ResolveColor(Config.IconColor)
	local HasDesc = (Config.Description ~= nil and Config.Description ~= "")
	local CompactCentered = InRow and not HasDesc

	local DefaultIcon = Config.Title:lower():find("refresh") and "refresh-cw" or "chevron-right"
	local IconValue = Config.Icon ~= false and (Config.Icon or DefaultIcon) or nil
	local IconFrame = nil
	local BaseIconPos = nil
	local IconPosition = Config.IconPosition or (CompactCentered and "start" or "end")

	-- IMPORTANT: pass Colors = {} so Creator.Registry never fights paintTextAndIcon() on theme updates!
	if IconValue then
		local io = Icons.Image({
			Icon = IconValue,
			Size = UDim2.fromOffset(15, 15),
			Colors = {},
		})
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			IconFrame = io.IconFrame
			IconFrame.ZIndex = 4
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	local TitleLabel, DescLabel, LabelHolder

	if CompactCentered then
		-- Sleek Script Creator centered compact button (icon + title centered cleanly!)
		TitleLabel = New("TextLabel", {
			Name = "_ElementTitle",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			Text = Config.Title,
			RichText = true,
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(0, 0, 0, 19),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
		})
		DescLabel = New("TextLabel", {
			Name = "_ElementDesc",
			Visible = false,
			BackgroundTransparency = 1,
			Text = "",
			Size = UDim2.new(),
		})
		local CenterChildren = {
			Creator.Pad(10, 12, 10, 12),
			Creator.List("x", 7, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			TitleLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(CenterChildren, IconFrame)
		end
		LabelHolder = New("Frame", {
			Name = "LabelHolder",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 4,
			Parent = Face,
		}, CenterChildren)
	else
		TitleLabel = New("TextLabel", {
			Name = "_ElementTitle",
			FontFace = Creator.Font(IsSolid and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
			Text = Config.Title,
			RichText = true,
			TextSize = 15,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 19),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
		})

		DescLabel = New("TextLabel", {
			Name = "_ElementDesc",
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			Text = Config.Description or "",
			RichText = true,
			TextSize = 13,
			LineHeight = 1.15,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			BackgroundTransparency = 1,
			Visible = HasDesc,
			LayoutOrder = 2,
			ZIndex = 4,
		})

		LabelHolder = New("Frame", {
			Name = "LabelHolder",
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(13, 0),
			Size = UDim2.new(1, -26, 0, 0),
			ZIndex = 4,
			Parent = Face,
		}, {
			Creator.List("y", 2),
			Creator.Pad(9, 0, 9, 0),
			TitleLabel,
			DescLabel,
		})

		if IconFrame then
			if IconPosition == "start" then
				IconFrame.AnchorPoint = Vector2.new(0, 0.5)
				BaseIconPos = UDim2.new(0, 14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				LabelHolder.Position = UDim2.fromOffset(38, 0)
				LabelHolder.Size = UDim2.new(1, -50, 0, 0)
			else
				IconFrame.AnchorPoint = Vector2.new(1, 0.5)
				BaseIconPos = UDim2.new(1, -14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				LabelHolder.Size = UDim2.new(1, -46, 0, 0)
			end
			IconFrame.Parent = Face
		end
	end

	local hovering = false
	local function paintTextAndIcon(t)
		t = t or Creator.GetTheme()
		local surf, solidInk
		if IsSolid then
			surf, solidInk = resolveSolid(t)
		else
			surf = resolveSurface(t)
			solidInk = Color3.new(1, 1, 1)
		end
		local accentTone = CustomColor or (SemanticKey and t[SemanticKey]) or SectionAccent

		local white = Color3.new(1, 1, 1)
		if confirming then
			TitleLabel.TextColor3 = white
			DescLabel.TextColor3 = white:Lerp(surf, 0.22)
		else
			if CustomTitleColor then
				TitleLabel.TextColor3 = CustomTitleColor
			elseif IsSolid then
				TitleLabel.TextColor3 = solidInk
			else
				TitleLabel.TextColor3 = t.Text
			end

			if CustomDescColor then
				DescLabel.TextColor3 = CustomDescColor
			elseif IsSolid then
				DescLabel.TextColor3 = solidInk:Lerp(surf, 0.22)
			else
				DescLabel.TextColor3 = t.SubText
			end
		end

		if FaceStroke then
			local base = CustomColor or (SemanticKey and t[SemanticKey]) or nil
			local targetStroke = confirming and Creator.SolidTone(t.Danger, false):Lerp(white, 0.22)
				or (hovering and (base and t.Line:Lerp(base, 0.35) or t.Strong) or t.Line)
			if Creator.IsReducedMotion() then
				Motion.set(FaceStroke, { Color = targetStroke, Transparency = 0 })
			else
				Motion.spring(FaceStroke, { Color = targetStroke, Transparency = 0 }, 8, 1)
			end
		end

		if IconFrame then
			if confirming then
				IconFrame.ImageColor3 = white
			elseif CustomIconColor then
				IconFrame.ImageColor3 = CustomIconColor
			elseif IsSolid then
				IconFrame.ImageColor3 = solidInk
			elseif accentTone then
				IconFrame.ImageColor3 = hovering and accentTone or accentTone:Lerp(t.SubText, 0.15)
			else
				IconFrame.ImageColor3 = hovering and t.Text or t.SubText
			end
		end
	end
	Creator.Watch(Face, paintTextAndIcon)

	Holder.MouseEnter:Connect(function(x)
		if not Creator.CanHover() then
			return
		end
		hovering = true
		Sheen.move(x)
		Sheen.hover(true)
		if IconFrame and BaseIconPos then
			local shiftX = IconPosition == "start" and 0 or 2
			Motion.spring(IconFrame, {
				Position = UDim2.new(BaseIconPos.X.Scale, BaseIconPos.X.Offset + shiftX, BaseIconPos.Y.Scale, BaseIconPos.Y.Offset),
			}, 7, 0.78)
		end
		paintTextAndIcon()
	end)

	Holder.MouseMoved:Connect(function(x)
		if Creator.CanHover() then
			Sheen.move(x)
		end
	end)

	Holder.MouseLeave:Connect(function()
		hovering = false
		Sheen.hover(false)
		Motion.spring(Face, { Position = UDim2.new() }, 6.5, 0.65)
		if IconFrame and BaseIconPos then
			Motion.spring(IconFrame, { Position = BaseIconPos }, 6.5, 0.8)
		end
		paintTextAndIcon()
	end)

	Holder.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			Sheen.press(input.Position.X)
			Motion.spring(Face, { Position = UDim2.fromOffset(0, IsSolid and 2 or 1) }, 14, 1)
		end
	end)

	Holder.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(Face, { Position = UDim2.new() }, 6.5, 0.58)
		end
	end)

	local savedConfirmTitle = Config.Title
	local function setConfirmState(on)
		confirmToken += 1
		local myToken = confirmToken
		if on then
			confirming = true
			savedConfirmTitle = TitleLabel.Text
			TitleLabel.Text = ConfirmText
			if IconFrame and ConfirmIcon then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent and myToken == confirmToken then
						Icons.Apply(IconFrame, ConfirmIcon)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			Sheen.draw()
			if SideBrick then
				Motion.spring(SideBrick, { BackgroundColor3 = resolveDeep(Creator.GetTheme()) }, 8, 1)
			end
			paintTextAndIcon()
			task.delay(ConfirmDuration, function()
				if myToken == confirmToken and confirming and Holder and Holder.Parent then
					setConfirmState(false)
				end
			end)
		else
			if not confirming then
				return
			end
			confirming = false
			TitleLabel.Text = savedConfirmTitle
			if IconFrame and IconValue then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent and myToken == confirmToken then
						Icons.Apply(IconFrame, IconValue)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			Sheen.draw()
			if SideBrick then
				Motion.spring(SideBrick, { BackgroundColor3 = resolveDeep(Creator.GetTheme()) }, 8, 1)
			end
			paintTextAndIcon()
		end
	end

	Creator.OverflowHint(Holder, TitleLabel)

	Holder.Activated:Connect(function()
		if Creator.ConsumeLongPress(Holder) then
			return
		end
		if ConfirmEnabled then
			if not confirming then
				setConfirmState(true)
				return
			end
			setConfirmState(false)
		end
		self.Library:SafeCallback(Config.Callback)
	end)

	local OrderTarget = OuterSlot or Holder
	local ButtonObj = {
		Frame = OrderTarget,
		Face = Face,
		TitleLabel = TitleLabel,
		DescLabel = DescLabel,
		LabelHolder = LabelHolder,
		Border = FaceStroke,
	}

	function ButtonObj:SetTitle(Set)
		TitleLabel.Text = tostring(Set or "")
	end

	function ButtonObj:SetDesc(Set)
		local s = Set ~= nil and tostring(Set) or ""
		DescLabel.Visible = s ~= ""
		DescLabel.Text = s
	end

	function ButtonObj:SetTitleColor(Color)
		CustomTitleColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetDescColor(Color)
		CustomDescColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetIconColor(Color)
		CustomIconColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetColor(Color)
		CustomColor = Creator.ResolveColor(Color)
		HasSpecialTone = (CustomColor ~= nil) or (SemanticKey ~= nil)
		Sheen.draw()
		if SideBrick then
			SideBrick.BackgroundColor3 = resolveDeep(Creator.GetTheme())
		end
		paintTextAndIcon()
	end

	function ButtonObj:Flash(tempTitle, tempIcon, seconds)
		local origTitle = TitleLabel.Text
		local origIcon = IconValue
		local function swapTo(nextTitle, nextIcon)
			if IconFrame and nextIcon then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent then
						Icons.Apply(IconFrame, nextIcon)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			if nextTitle and TitleLabel.Text ~= nextTitle then
				Motion.spring(TitleLabel, { TextTransparency = 1 }, 14, 1, function()
					if TitleLabel and TitleLabel.Parent then
						TitleLabel.Text = nextTitle
						Motion.spring(TitleLabel, { TextTransparency = 0 }, 8, 1)
					end
				end)
			end
		end
		swapTo(tempTitle, tempIcon or "check")
		task.delay(seconds or 1.4, function()
			if Holder and Holder.Parent then
				swapTo(origTitle, origIcon)
			end
		end)
	end

	function ButtonObj:Destroy()
		OrderTarget:Destroy()
	end

	Creator.AttachOrderMethods(ButtonObj, OrderTarget)
	return ButtonObj
end

return Element
