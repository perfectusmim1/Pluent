local TextService = game:GetService("TextService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, Acrylic)
	Acrylic = Acrylic or false
	local Textbox = {}

	Textbox.Input = New("TextBox", {
		FontFace = Font.new("rbxassetid://12187372629", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
		TextColor3 = Color3.fromRGB(200, 200, 200),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(10, 0),
		ThemeTag = {
			TextColor3 = "Text",
			PlaceholderColor3 = "SubText",
		},
	})

	Textbox.Container = New("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -16, 1, 0),
	}, {
		Textbox.Input,
	})

	Textbox.Indicator = New("Frame", {
		Size = UDim2.new(1, -20, 0, 1),
		Position = UDim2.new(0.5, 0, 1, -1),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = Acrylic and 0.85 or 0.45,
		ThemeTag = {
			BackgroundColor3 = Acrylic and "InputIndicator" or "DialogInputLine",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	Textbox.Stroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = Acrylic and 0.45 or 0.55,
		ThemeTag = {
			Color = Acrylic and "InElementBorder" or "DialogButtonBorder",
		},
	})

	Textbox.Frame = New("Frame", {
		Size = UDim2.new(0, 0, 0, 32),
		BackgroundTransparency = Acrylic and 0.92 or 0,
		Parent = Parent,
		ThemeTag = {
			BackgroundColor3 = Acrylic and "Input" or "DialogInput",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		Textbox.Stroke,
		Textbox.Indicator,
		Textbox.Container,
	})

	local function MeasureTextWidth(subtext)
		local fontEnum = Textbox.Input.Font
		if fontEnum == Enum.Font.Unknown then
			fontEnum = Enum.Font.GothamMedium
		end
		local ok, size = pcall(function()
			return TextService:GetTextSize(
				subtext,
				Textbox.Input.TextSize,
				fontEnum,
				Vector2.new(math.huge, math.huge)
			)
		end)
		if ok and size then
			return size.X
		end
		return #subtext * (Textbox.Input.TextSize * 0.52)
	end

	local updatePending = false
	local function Update()
		updatePending = false
		local PADDING = 2
		local Reveal = Textbox.Container.AbsoluteSize.X

		if not Textbox.Input:IsFocused() or Textbox.Input.TextBounds.X <= Reveal - 2 * PADDING then
			Textbox.Input.Position = UDim2.new(0, PADDING, 0, 0)
		else
			local Cursor = Textbox.Input.CursorPosition
			if Cursor ~= -1 then
				local subtext = string.sub(Textbox.Input.Text, 1, Cursor - 1)
				local width = MeasureTextWidth(subtext)

				local CurrentCursorPos = Textbox.Input.Position.X.Offset + width
				if CurrentCursorPos < PADDING then
					Textbox.Input.Position = UDim2.fromOffset(PADDING - width, 0)
				elseif CurrentCursorPos > Reveal - PADDING - 1 then
					Textbox.Input.Position = UDim2.fromOffset(Reveal - width - PADDING - 1, 0)
				end
			end
		end
	end

	local function ScheduleUpdate()
		if not updatePending then
			updatePending = true
			task.defer(Update)
		end
	end

	task.spawn(Update)

	Creator.AddSignal(Textbox.Input:GetPropertyChangedSignal("Text"), ScheduleUpdate)
	Creator.AddSignal(Textbox.Input:GetPropertyChangedSignal("CursorPosition"), ScheduleUpdate)

	Creator.AddSignal(Textbox.Input.Focused, function()
		Update()
		Creator.Tween(Textbox.Indicator, {
			Size = UDim2.new(1, -14, 0, 2),
			BackgroundTransparency = 0,
		}, Creator.Motion.Smooth)
		Creator.Tween(Textbox.Stroke, { Transparency = 0.15 }, Creator.Motion.Smooth)
		Creator.OverrideTag(Textbox.Frame, { BackgroundColor3 = Acrylic and "InputFocused" or "DialogHolder" })
		Creator.OverrideTag(Textbox.Indicator, { BackgroundColor3 = "Accent" })
		Creator.OverrideTag(Textbox.Stroke, { Color = "Accent" })
	end)

	Creator.AddSignal(Textbox.Input.FocusLost, function()
		Update()
		Creator.Tween(Textbox.Indicator, {
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundTransparency = Acrylic and 0.85 or 0.45,
		}, Creator.Motion.Smooth)
		Creator.Tween(Textbox.Stroke, { Transparency = Acrylic and 0.45 or 0.55 }, Creator.Motion.Smooth)
		Creator.OverrideTag(Textbox.Frame, { BackgroundColor3 = Acrylic and "Input" or "DialogInput" })
		Creator.OverrideTag(Textbox.Indicator, { BackgroundColor3 = Acrylic and "InputIndicator" or "DialogInputLine" })
		Creator.OverrideTag(Textbox.Stroke, { Color = Acrylic and "InElementBorder" or "DialogButtonBorder" })
	end)

	return Textbox
end
