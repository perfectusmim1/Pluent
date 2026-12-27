-- Tactile spring Slider with Ghost Hover Preview (forward & backward), Script Creator floating
-- grab readout bubble, RobotoMono tabular value input, scroll-lock on drag, and Section Accent.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Slider"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Slider - Missing Title.")
	assert(Config.Default ~= nil, "Slider - Missing default value.")
	assert(Config.Min ~= nil, "Slider - Missing minimum value.")
	assert(Config.Max ~= nil, "Slider - Missing maximum value.")
	assert(Config.Rounding ~= nil, "Slider - Missing rounding value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local FormatFn = type(Config.Format) == "function" and Config.Format or nil
	local Suffix = Config.Suffix and tostring(Config.Suffix) or ""
	local UseStepButtons = Config.StepButtons == true
	local StepDelta = tonumber(Config.Step) or (10 ^ -(tonumber(Config.Rounding) or 0))
	if StepDelta <= 0 then
		StepDelta = 1
	end

	local Slider = {
		Value = nil,
		Min = Config.Min,
		Max = Config.Max,
		Rounding = Config.Rounding,
		Callback = Config.Callback or function() end,
		Type = "Slider",
	}

	local IsInRow = (self.Type == "Row")
	local RailMaxWidth = IsInRow and (UseStepButtons and 72 or 92) or (UseStepButtons and 136 or 162)
	local ExtraStepperW = UseStepButtons and 52 or 0

	local SliderFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	SliderFrame.Frame.ClipsDescendants = false -- Allows grab readout bubble to float cleanly above track!
	SliderFrame.LabelHolder.Size = UDim2.new(1, -(RailMaxWidth + ExtraStepperW + (SliderFrame.InSection and 108 or 98)), 0, 0)

	Slider.Frame = SliderFrame.Frame
	Slider.SetTitle = SliderFrame.SetTitle
	Slider.SetDesc = SliderFrame.SetDesc
	Slider.SetTitleColor = SliderFrame.SetTitleColor
	Slider.SetDescColor = SliderFrame.SetDescColor
	Creator.AttachOrderMethods(Slider, SliderFrame.Frame)

	local function formatVal(v)
		if FormatFn then
			local ok, s = pcall(FormatFn, v)
			if ok and s ~= nil then
				return tostring(s)
			end
		end
		return tostring(v) .. Suffix
	end

	local SoccerBallLabel = New("ImageLabel", {
		Image = "rbxassetid://4642432897",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 9,
	})

	-- Floating grab readout bubble (BuilderSans SemiBold matching the UI language!)
	local BubbleLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "",
		TextSize = 14,
		TextTransparency = 1,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 16,
		ThemeTag = { TextColor3 = "Canvas" },
	})

	local Bubble = New("Frame", {
		Name = "GrabBubble",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -4),
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 15,
		ThemeTag = { BackgroundColor3 = "Text" },
	}, {
		Creator.Corner(6),
		Creator.Pad(3, 7, 3, 7),
		BubbleLabel,
	})

	local KnobStroke = Creator.Stroke(SliderFrame.InSection and "Panel" or "Raised", 0, 2.5, "outer")
	local SliderDot = New("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(15, 15),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 8,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Text" } or nil,
	}, {
		Creator.Round(),
		KnobStroke,
		SoccerBallLabel,
		Bubble,
	})

	Creator.Watch(SliderDot, function(t)
		local isBrasil = (Library.Theme == "Brasil") and (SectionAccent == nil)
		SoccerBallLabel.Visible = isBrasil
		SliderDot.BackgroundTransparency = isBrasil and 1 or 0
		if isBrasil then
			SliderDot.Size = UDim2.fromOffset(22, 22)
		end
		if SectionAccent then
			SliderDot.BackgroundColor3 = SectionAccent
		else
			SliderDot.BackgroundColor3 = t.Text
		end
	end)

	-- Ghost hover preview (forward translucent accent extension + backward dim overlay)
	local SliderGhostFill = New("Frame", {
		Name = "GhostFill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	local SliderGhostDim = New("Frame", {
		Name = "GhostDim",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 7,
	}, { Creator.Round() })

	local SliderGhostDot = New("Frame", {
		Name = "GhostDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ZIndex = 8,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	local SliderHitbox = New("TextButton", {
		Name = "Hitbox",
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, 16, 1, 26),
		Position = UDim2.fromOffset(-8, -13),
		ZIndex = 10,
	})

	local SliderRail = New("Frame", {
		Name = "Rail",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
		ZIndex = 7,
	}, {
		SliderGhostDot,
		SliderDot,
		SliderHitbox,
	})

	local SliderFill = New("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 6,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	-- Editable readout pill (crisp BuilderSans SemiBold 14px matching the rest of Pluent)
	local SliderDisplay = New("TextBox", {
		Name = "ValueDisplay",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "0",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(UseStepButtons and 48 or 58, 26),
		Position = UDim2.new(0, UseStepButtons and -36 or -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		ClearTextOnFocus = false,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text", BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
		Creator.Stroke("Line", 0, 1, "inner"),
	})

	local trackChildren = {
		Creator.Round(),
		New("UISizeConstraint", { MaxSize = Vector2.new(RailMaxWidth, math.huge) }),
		SliderDisplay,
		SliderGhostFill,
		SliderFill,
		SliderGhostDim,
		SliderRail,
	}

	if UseStepButtons then
		local function makeStepBtn(name, iconName, offsetX, delta)
			local ico = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(12, 12), Colors = { "SubText" } }).IconFrame
			ico.AnchorPoint = Vector2.new(0.5, 0.5)
			ico.Position = UDim2.fromScale(0.5, 0.5)
			ico.ZIndex = 7

			local btn = New("TextButton", {
				Name = name,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(0, offsetX, 0.5, 0),
				Size = UDim2.fromOffset(22, 26),
				Text = "",
				AutoButtonColor = false,
				ZIndex = 6,
				ThemeTag = { BackgroundColor3 = "Recessed" },
			}, {
				Creator.Corner(6),
				Creator.Stroke("Line", 0, 1, "inner"),
				ico,
			})

			btn.MouseEnter:Connect(function()
				if Creator.CanHover() then
					Creator.Paint(btn, "BackgroundColor3", "Hover", 9)
					Creator.Paint(ico, "ImageColor3", "Text", 9)
				end
			end)
			btn.MouseLeave:Connect(function()
				Creator.Paint(btn, "BackgroundColor3", "Recessed", 7)
				Creator.Paint(ico, "ImageColor3", "SubText", 7)
			end)
			btn.Activated:Connect(function()
				if Slider.Value ~= nil then
					Slider:SetValue(Slider.Value + delta, false)
				end
			end)
			return btn
		end
		table.insert(trackChildren, makeStepBtn("StepMinus", "minus", -88, -StepDelta))
		table.insert(trackChildren, makeStepBtn("StepPlus", "plus", -10, StepDelta))
	end

	local SliderInner = New("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 4),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, SliderFrame.InSection and -16 or -14, 0.5, 0),
		ZIndex = 5,
		Parent = SliderFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, trackChildren)

	local dragging = false
	local hoveringTrack = false

	local function hideGhost()
		hoveringTrack = false
		Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
		Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
		Motion.spring(SliderGhostDot, { BackgroundTransparency = 1 }, 9, 1)
		if not dragging and Slider.Value ~= nil then
			SliderDisplay.Text = formatVal(Slider.Value)
			Motion.spring(SliderDisplay, { TextTransparency = 0 }, 9, 1)
		end
	end

	local function updateGhost(mouseX)
		if dragging or not Creator.CanHover() or SliderRail.AbsoluteSize.X <= 0 or Slider.Value == nil then
			return
		end
		local rawScale = math.clamp((mouseX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		local range = Slider.Max - Slider.Min
		if range == 0 then
			return
		end
		local hoverVal = Library:Round(Slider.Min + range * rawScale, Slider.Rounding)
		local hoverScale = math.clamp((hoverVal - Slider.Min) / range, 0, 1)
		local curScale = math.clamp((Slider.Value - Slider.Min) / range, 0, 1)

		if hoverScale > curScale + 0.005 then
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
			SliderGhostFill.Position = UDim2.fromScale(curScale, 0)
			SliderGhostFill.Size = UDim2.fromScale(hoverScale - curScale, 1)
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 0.55 }, 9, 1)
			SliderGhostDot.Position = UDim2.fromScale(hoverScale, 0.5)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 0.45 }, 9, 1)
			SliderDisplay.Text = formatVal(hoverVal)
			SliderDisplay.TextTransparency = 0.35
		elseif hoverScale < curScale - 0.005 then
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
			SliderGhostDim.Position = UDim2.fromScale(hoverScale, 0)
			SliderGhostDim.Size = UDim2.fromScale(curScale - hoverScale, 1)
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 0.45 }, 9, 1)
			SliderGhostDot.Position = UDim2.fromScale(hoverScale, 0.5)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 0.38 }, 9, 1)
			SliderDisplay.Text = formatVal(hoverVal)
			SliderDisplay.TextTransparency = 0.35
		else
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 1 }, 9, 1)
			SliderDisplay.Text = formatVal(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	local function setGrabVisual(on)
		dragging = on
		if Library.Theme ~= "Brasil" or SectionAccent then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(on and 19 or (hoveringTrack and 17 or 15), on and 19 or (hoveringTrack and 17 or 15)) }, 7.5, 0.65)
		end
		Motion.spring(Bubble, {
			BackgroundTransparency = on and 0 or 1,
			Position = UDim2.new(0.5, 0, 0, on and -8 or -3),
		}, 8.5, 0.82)
		Motion.spring(BubbleLabel, { TextTransparency = on and 0 or 1 }, 8.5, 1)
		if on then
			Creator.Paint(SliderDisplay, "TextColor3", "Text", 8)
		else
			Creator.Paint(SliderDisplay, "TextColor3", "Text", 6)
		end
	end

	SliderHitbox.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		hoveringTrack = true
		if not dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(17, 17) }, 8, 0.72)
		end
	end)

	SliderHitbox.MouseMoved:Connect(function(x)
		hoveringTrack = true
		updateGhost(x)
	end)

	SliderHitbox.MouseLeave:Connect(function()
		hideGhost()
		if not dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(15, 15) }, 7, 0.82)
		end
	end)

	local parentScroller = nil
	local function aimAtX(absX, direct)
		if SliderRail.AbsoluteSize.X <= 0 then
			return
		end
		local pct = math.clamp((absX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		Slider:SetValue(Slider.Min + (Slider.Max - Slider.Min) * pct, direct)
	end

	Creator.Drag(SliderHitbox, {
		threshold = 0,
		begin = function(startPos)
			hideGhost()
			setGrabVisual(true)
			parentScroller = SliderFrame.Frame:FindFirstAncestorOfClass("ScrollingFrame")
			if parentScroller then
				parentScroller.ScrollingEnabled = false
			end
			aimAtX(startPos.X, false)
			return true
		end,
		move = function(_, _, curPos)
			aimAtX(curPos.X, true)
		end,
		finish = function()
			setGrabVisual(false)
			if parentScroller and parentScroller.Parent then
				parentScroller.ScrollingEnabled = true
			end
			parentScroller = nil
		end,
	})

	SliderDisplay.FocusLost:Connect(function()
		local num = tonumber(SliderDisplay.Text)
		if num then
			Slider:SetValue(num)
		else
			SliderDisplay.Text = formatVal(Slider.Value)
		end
	end)

	function Slider:OnChanged(Func)
		Slider.Changed = Func
		Func(Slider.Value)
	end

	function Slider:SetValue(Value, Direct)
		local rounded = Library:Round(math.clamp(Value, Slider.Min, Slider.Max), Slider.Rounding)
		self.Value = rounded

		local range = Slider.Max - Slider.Min
		local pct = (range ~= 0) and math.clamp((rounded - Slider.Min) / range, 0, 1) or 0
		local formatted = formatVal(rounded)
		SliderDisplay.Text = formatted
		SliderDisplay.TextTransparency = 0
		BubbleLabel.Text = formatted

		if Direct or Library._LoadingConfig or Creator.IsReducedMotion() then
			Motion.set(SliderFill, { Size = UDim2.fromScale(pct, 1) })
			Motion.set(SliderDot, { Position = UDim2.fromScale(pct, 0.5) })
		else
			Motion.spring(SliderFill, { Size = UDim2.fromScale(pct, 1) }, 11, 1)
			Motion.spring(SliderDot, { Position = UDim2.fromScale(pct, 0.5) }, 11, 0.82)
		end

		SoccerBallLabel.Rotation = pct * 360 * 3

		Library:SafeCallback(Slider.Callback, self.Value)
		Library:SafeCallback(Slider.Changed, self.Value)
	end

	function Slider:Destroy()
		SliderFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Slider:SetValue(Config.Default, true)

	Library.Options[Idx] = Slider
	return Slider
end

return Element
