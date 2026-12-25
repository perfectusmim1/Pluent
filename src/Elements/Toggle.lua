-- Tactile squash-and-stretch spring Toggle (Script Creator feel) with hover anticipation,
-- Section Accent inheritance, and instant snap during SaveManager config loads.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Toggle"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Toggle - Missing Title")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Toggle = {
		Value = Config.Default == true,
		Callback = Config.Callback or function() end,
		Type = "Toggle",
	}

	local ToggleFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -(ToggleFrame.InSection and 88 or 78), 0, 0)

	Toggle.Frame = ToggleFrame.Frame
	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor
	Creator.AttachOrderMethods(Toggle, ToggleFrame.Frame)

	local TrackStroke = Creator.Stroke("Strong", 0.3, 1, "inner")

	local Knob = New("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 3, 0.5, 0),
		ZIndex = 6,
		ThemeTag = { BackgroundColor3 = "ToggleSlider" },
	}, {
		Creator.Round(),
	})

	local Track = New("Frame", {
		Name = "Track",
		Size = UDim2.fromOffset(42, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, ToggleFrame.InSection and -16 or -12, 0.5, 0),
		ZIndex = 5,
		Parent = ToggleFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Round(),
		TrackStroke,
		Knob,
	})

	local hovering = false
	local toggleToken = 0

	local function resolveOnPalette(t)
		t = t or Creator.GetTheme()
		if SectionAccent then
			return Creator.SolidTone(SectionAccent, false)
		end
		return Creator.SolidTone(t.Accent, true)
	end

	local function applyColors(instant)
		local on = Toggle.Value
		if on then
			local trackCol, knobCol = resolveOnPalette()
			Creator.Paint(Track, "BackgroundColor3", trackCol, 6.8, instant)
			Creator.Paint(TrackStroke, "Color", trackCol, 6.8, instant)
			Creator.Paint(Knob, "BackgroundColor3", knobCol, 6.8, instant)
		else
			Creator.Paint(Track, "BackgroundColor3", "Hover", 6.8, instant)
			Creator.Paint(TrackStroke, "Color", "Strong", 6.8, instant)
			Creator.Paint(Knob, "BackgroundColor3", "ToggleSlider", 6.8, instant)
		end
	end

	Creator.Watch(Track, function()
		if Toggle.Value then
			local trackCol, knobCol = resolveOnPalette()
			Motion.spring(Track, { BackgroundColor3 = trackCol }, Motion.Preset.Theme)
			Motion.spring(TrackStroke, { Color = trackCol }, Motion.Preset.Theme)
			Motion.spring(Knob, { BackgroundColor3 = knobCol }, Motion.Preset.Theme)
		end
	end)

	local function restKnobPos(on, w)
		w = w or 16
		return on and UDim2.new(1, -(w + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
	end

	local function animateState(instant)
		toggleToken += 1
		local myToken = toggleToken
		local on = Toggle.Value
		applyColors(instant)

		local targetW = hovering and 19 or 16
		if instant or Library._LoadingConfig or Creator.IsReducedMotion() then
			Motion.set(Knob, {
				Size = UDim2.fromOffset(targetW, 16),
				Position = restKnobPos(on, targetW),
			})
			return
		end

		-- Script Creator squash-and-stretch travel + bouncy landing!
		local stretchPos = on and UDim2.new(1, -25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		Motion.spring(Knob, { Position = stretchPos }, 7.5, 0.82)
		Motion.spring(Knob, { Size = UDim2.fromOffset(22, 14) }, 12.5, 1, function()
			if myToken ~= toggleToken or not Knob.Parent then
				return
			end
			local endW = hovering and 19 or 16
			Motion.spring(Knob, { Size = UDim2.fromOffset(endW, 16) }, 6.2, 0.62)
			Motion.spring(Knob, { Position = restKnobPos(Toggle.Value, endW) }, 6.5, 0.72)
		end)
	end

	ToggleFrame.Frame.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		hovering = true
		local w = 19
		Motion.spring(Knob, {
			Size = UDim2.fromOffset(w, 16),
			Position = restKnobPos(Toggle.Value, w),
		}, 7.5, 0.78)
	end)

	ToggleFrame.Frame.MouseLeave:Connect(function()
		hovering = false
		Motion.spring(Knob, {
			Size = UDim2.fromOffset(16, 16),
			Position = restKnobPos(Toggle.Value, 16),
		}, 6.5, 0.82)
	end)

	function Toggle:OnChanged(Func)
		Toggle.Changed = Func
		Func(Toggle.Value)
	end

	function Toggle:SetValue(Value, Instant)
		Value = not not Value
		local changed = (Toggle.Value ~= Value)
		Toggle.Value = Value
		animateState(Instant or (not changed))
		Library:SafeCallback(Toggle.Callback, Toggle.Value)
		Library:SafeCallback(Toggle.Changed, Toggle.Value)
	end

	function Toggle:Destroy()
		toggleToken += 1
		ToggleFrame:Destroy()
		Library.Options[Idx] = nil
	end

	ToggleFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(ToggleFrame.Frame) then
			return
		end
		Toggle:SetValue(not Toggle.Value)
	end)

	animateState(true)
	Library:SafeCallback(Toggle.Callback, Toggle.Value)
	Library:SafeCallback(Toggle.Changed, Toggle.Value)

	Library.Options[Idx] = Toggle
	return Toggle
end

return Element
