local UserInputService = game:GetService("UserInputService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Slider"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Slider - Missing Title.")
	assert(Config.Default, "Slider - Missing default value.")
	assert(Config.Min, "Slider - Missing minimum value.")
	assert(Config.Max, "Slider - Missing maximum value.")
	assert(Config.Rounding, "Slider - Missing rounding value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Slider = {
		Value = nil,
		Min = Config.Min,
		Max = Config.Max,
		Rounding = Config.Rounding,
		Callback = Config.Callback or function(Value) end,
		Type = "Slider",
	}

	local Dragging = false
	local HoveringTrack = false

	local IsInRow = (self.Type == "Row")
	local RailMaxWidth = IsInRow and 90 or 154

	local SliderFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	SliderFrame.LabelHolder.Size = UDim2.new(1, -(RailMaxWidth + 52), 0, 0)
	SliderFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Slider.Frame = SliderFrame.Frame
	Slider.SetTitle = SliderFrame.SetTitle
	Slider.SetDesc = SliderFrame.SetDesc
	Slider.SetTitleColor = SliderFrame.SetTitleColor
	Slider.SetDescColor = SliderFrame.SetDescColor
	Creator.AttachOrderMethods(Slider, SliderFrame.Frame)

	local SoccerBallLabel = New("ImageLabel", {
		Image = "rbxassetid://4642432897",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 8,
	})

	local SliderDot = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 7,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		New("UIStroke", {
			Thickness = 2,
			Transparency = 0.55,
			ThemeTag = { Color = "ContentBackground" },
		}),
		SoccerBallLabel,
	})

	Creator.AddThemeObject(SliderDot, {
		BackgroundColor3 = function(GetTheme)
			local isBrasil = (Library.Theme == "Brasil") and (SectionAccent == nil)
			SoccerBallLabel.Visible = isBrasil
			SliderDot.BackgroundTransparency = isBrasil and 1 or 0
			SliderDot.Size = isBrasil and UDim2.fromOffset(22, 22) or UDim2.fromOffset(14, 14)
			SliderDot.BackgroundColor3 = SectionAccent or GetTheme("Accent")
		end,
	})

	-- Translucent ghost hover preview:
	--   Forward hover (hover > value): translucent accent extension ahead of fill
	--   Backward hover (hover < value): darkened overlay over the segment that would be reduced!
	local SliderGhostFill = New("Frame", {
		Name = "GhostFill",
		Size = UDim2.fromScale(0, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderGhostDim = New("Frame", {
		Name = "GhostDim",
		Size = UDim2.fromScale(0, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = Color3.fromRGB(10, 10, 14),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderGhostDot = New("Frame", {
		Name = "GhostDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 7,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderHitbox = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, 14, 1, 24),
		Position = UDim2.fromOffset(-7, -12),
		AutoButtonColor = false,
		ZIndex = 9,
	})

	local SliderRail = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
		ZIndex = 6,
	}, {
		SliderGhostDot,
		SliderDot,
		SliderHitbox,
	})

	local SliderFill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		ZIndex = 5,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local SliderDisplay = New("TextBox", {
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Value",
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 100, 0, 14),
		Position = UDim2.new(0, -6, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		ClearTextOnFocus = false,
		ZIndex = 5,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	local SliderInner = New("Frame", {
		Size = UDim2.new(1, 0, 0, 5),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundTransparency = 0,
		Parent = SliderFrame.Frame,
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		New("UISizeConstraint", {
			MaxSize = Vector2.new(RailMaxWidth, math.huge),
		}),
		SliderDisplay,
		SliderGhostFill,
		SliderFill,
		SliderGhostDim,
		SliderRail,
	})

	local function HideGhostPreview()
		HoveringTrack = false
		Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		Creator.Tween(SliderGhostDot, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		if not Dragging and Slider.Value ~= nil then
			SliderDisplay.Text = tostring(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	local function UpdateGhostPreview(MouseX)
		if Dragging or SliderRail.AbsoluteSize.X <= 0 or Slider.Value == nil then
			return
		end
		local rawScale = math.clamp((MouseX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		local range = Slider.Max - Slider.Min
		if range == 0 then
			return
		end
		local hoverVal = Library:Round(Slider.Min + (range * rawScale), Slider.Rounding)
		local hoverScale = math.clamp((hoverVal - Slider.Min) / range, 0, 1)
		local curScale = math.clamp((Slider.Value - Slider.Min) / range, 0, 1)

		-- Forward preview: translucent accent extension from current value to hovered value
		if hoverScale > curScale + 0.005 then
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)

			SliderGhostFill.Position = UDim2.fromScale(curScale, 0)
			SliderGhostFill.Size = UDim2.fromScale(hoverScale - curScale, 1)
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 0.55 }, Creator.Motion.Fast)

			SliderGhostDot.Position = UDim2.new(hoverScale, 0, 0.5, 0)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 0.48 }, Creator.Motion.Fast)

			SliderDisplay.Text = tostring(hoverVal)
			SliderDisplay.TextTransparency = 0.32
		-- Backward preview: visibly darken the portion of the filled bar between hoverScale and curScale!
		elseif hoverScale < curScale - 0.005 then
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)

			SliderGhostDim.Position = UDim2.fromScale(hoverScale, 0)
			SliderGhostDim.Size = UDim2.fromScale(curScale - hoverScale, 1)
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 0.42 }, Creator.Motion.Fast)

			SliderGhostDot.Position = UDim2.new(hoverScale, 0, 0.5, 0)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 0.35 }, Creator.Motion.Fast)

			SliderDisplay.Text = tostring(hoverVal)
			SliderDisplay.TextTransparency = 0.32
		else
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			SliderDisplay.Text = tostring(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	Creator.AddSignal(SliderHitbox.MouseEnter, function()
		HoveringTrack = true
		if Library.Theme ~= "Brasil" or SectionAccent then
			Creator.Tween(SliderDot, { Size = UDim2.fromOffset(16, 16) }, Creator.Motion.Fast)
		end
	end)

	Creator.AddSignal(SliderHitbox.MouseMoved, function(x)
		HoveringTrack = true
		UpdateGhostPreview(x)
	end)

	Creator.AddSignal(SliderHitbox.MouseLeave, function()
		HideGhostPreview()
		if not Dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Creator.Tween(SliderDot, { Size = UDim2.fromOffset(14, 14) }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(SliderHitbox.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			HideGhostPreview()
			if Library.Theme ~= "Brasil" or SectionAccent then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
			if SliderRail.AbsoluteSize.X > 0 then
				local SizeScale =
					math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
				Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
			end
		end
	end)

	Creator.AddSignal(SliderDot.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			HideGhostPreview()
			if Library.Theme ~= "Brasil" or SectionAccent then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			if Dragging then
				Dragging = false
				if Library.Theme ~= "Brasil" or SectionAccent then
					Creator.Tween(SliderDot, { Size = UDim2.fromOffset(HoveringTrack and 16 or 14, HoveringTrack and 16 or 14) }, Creator.Motion.Smooth)
				end
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputChanged, function(Input)
		if
			Dragging
			and (
				Input.UserInputType == Enum.UserInputType.MouseMovement
				or Input.UserInputType == Enum.UserInputType.Touch
			)
		then
			if SliderRail.AbsoluteSize.X > 0 then
				local SizeScale =
					math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
				Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
			end
		end
	end)

	Creator.AddSignal(SliderDisplay.FocusLost, function()
		local Number = tonumber(SliderDisplay.Text)
		if Number then
			Slider:SetValue(Number)
		else
			Slider:SetValue(Slider.Value)
		end
	end)

	function Slider:OnChanged(Func)
		Slider.Changed = Func
		Func(Slider.Value)
	end

	function Slider:SetValue(Value)
		self.Value = Library:Round(math.clamp(Value, Slider.Min, Slider.Max), Slider.Rounding)

		local percent = (Slider.Max ~= Slider.Min) and ((self.Value - Slider.Min) / (Slider.Max - Slider.Min)) or 0
		Creator.Tween(SliderDot, {
			Position = UDim2.new(percent, 0, 0.5, 0),
		}, Creator.Motion.Fast)
		Creator.Tween(SliderFill, {
			Size = UDim2.fromScale(percent, 1),
		}, Creator.Motion.Fast)
		SliderDisplay.Text = tostring(self.Value)
		SliderDisplay.TextTransparency = 0

		SoccerBallLabel.Rotation = percent * 360 * 3

		Library:SafeCallback(Slider.Callback, self.Value)
		Library:SafeCallback(Slider.Changed, self.Value)
	end

	function Slider:Destroy()
		SliderFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Slider:SetValue(Config.Default)

	Library.Options[Idx] = Slider
	return Slider
end

return Element
