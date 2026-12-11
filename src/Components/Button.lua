local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, DialogCheck)
	DialogCheck = DialogCheck or false
	local Button = {}

	Button.Title = New("TextLabel", {
		FontFace = Font.new("rbxassetid://12187372629", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
		RichText = true,
		TextColor3 = Color3.fromRGB(244, 244, 246),
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Button.HoverFrame = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ThemeTag = {
			BackgroundColor3 = "Hover",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
	})

	Button.Stroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0.55,
		ThemeTag = {
			Color = "DialogButtonBorder",
		},
	})

	Button.Frame = New("TextButton", {
		Size = UDim2.new(0, 0, 0, 36),
		Parent = Parent,
		ThemeTag = {
			BackgroundColor3 = "DialogButton",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		Button.Stroke,
		Button.HoverFrame,
		Button.Title,
	})

	Creator.CreateRipple(Button.Frame)

	local Motor, SetTransparency = Creator.SpringMotor(1, Button.HoverFrame, "BackgroundTransparency", DialogCheck)
	local Hovering = false
	Creator.AddSignal(Button.Frame.MouseEnter, function()
		Hovering = true
		SetTransparency(0.92)
		Creator.Tween(Button.Stroke, { Transparency = 0.22 }, Creator.Motion.Smooth)
	end)
	Creator.AddSignal(Button.Frame.MouseLeave, function()
		Hovering = false
		SetTransparency(1)
		Creator.Tween(Button.Stroke, { Transparency = 0.55 }, Creator.Motion.Smooth)
	end)
	Creator.AddSignal(Button.Frame.MouseButton1Down, function()
		SetTransparency(0.86)
		Creator.Tween(Button.Stroke, { Transparency = 0.85 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(Button.Frame.MouseButton1Up, function()
		SetTransparency(Hovering and 0.92 or 1)
		Creator.Tween(Button.Stroke, { Transparency = Hovering and 0.22 or 0.55 }, Creator.Motion.Smooth)
	end)

	return Button
end
