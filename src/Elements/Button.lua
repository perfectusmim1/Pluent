local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Button"

function Element:New(Config)
	assert(Config.Title, "Button - Missing Title")
	Config.Callback = Config.Callback or function() end
	Config.IconPosition = Config.IconPosition or "end"

	local ButtonFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		PressScale = 0.975,
	})

	-- Softer pill-inspired surface & corner radius for buttons
	local Corner = ButtonFrame.Frame:FindFirstChildOfClass("UICorner")
	if Corner then
		Corner.CornerRadius = UDim.new(0, 12)
	end

	-- Optional accent/semantic variants or custom surface color
	local Variant = Config.Variant
	local CustomBg = Creator.ResolveColor(Config.Color)
	if Variant == "Primary" or Variant == "Accent" then
		Creator.OverrideTag(ButtonFrame.Frame, { BackgroundColor3 = "Accent" })
		ButtonFrame.Frame.BackgroundTransparency = 0.84
		Creator.OverrideTag(ButtonFrame.Border, { Color = "Accent" })
		ButtonFrame.Border.Transparency = 0.45
		if not Config.TitleColor then
			Creator.OverrideTag(ButtonFrame.TitleLabel, { TextColor3 = "Accent" })
		end
	elseif Variant == "Success" then
		Creator.OverrideTag(ButtonFrame.Frame, { BackgroundColor3 = "Success" })
		ButtonFrame.Frame.BackgroundTransparency = 0.86
		Creator.OverrideTag(ButtonFrame.Border, { Color = "Success" })
		ButtonFrame.Border.Transparency = 0.5
		if not Config.TitleColor then
			Creator.OverrideTag(ButtonFrame.TitleLabel, { TextColor3 = "Success" })
		end
	elseif Variant == "Danger" then
		Creator.OverrideTag(ButtonFrame.Frame, { BackgroundColor3 = "Danger" })
		ButtonFrame.Frame.BackgroundTransparency = 0.86
		Creator.OverrideTag(ButtonFrame.Border, { Color = "Danger" })
		ButtonFrame.Border.Transparency = 0.5
		if not Config.TitleColor then
			Creator.OverrideTag(ButtonFrame.TitleLabel, { TextColor3 = "Danger" })
		end
	elseif CustomBg then
		if Creator.Registry[ButtonFrame.Frame] then
			Creator.Registry[ButtonFrame.Frame].Properties.BackgroundColor3 = nil
		end
		ButtonFrame.Frame.BackgroundColor3 = CustomBg
		ButtonFrame.Frame.BackgroundTransparency = Config.BackgroundTransparency or 0.82
		if Creator.Registry[ButtonFrame.Border] then
			Creator.Registry[ButtonFrame.Border].Properties.Color = nil
		end
		ButtonFrame.Border.Color = CustomBg
		ButtonFrame.Border.Transparency = 0.45
	end

	-- Right/left subtle icon pill with PasteBlox-style micro motion on hover & press
	local DefaultIcon = Config.Title:lower():find("refresh") and "refresh-cw" or "chevron-right"
	local IconValue = Config.Icon ~= false and (Config.Icon or DefaultIcon) or nil
	local IconFrame = nil
	local IconPill = nil
	local BaseIconPos = nil

	if IconValue then
		local IconColor = Creator.ResolveColor(Config.IconColor)
			or (Variant == "Primary" or Variant == "Accent") and "Accent"
			or (Variant == "Success") and "Success"
			or (Variant == "Danger") and "Danger"
			or "SubText"

		local IconObject = Icons.Image({
			Icon = IconValue,
			Size = UDim2.fromOffset(15, 15),
			Colors = { IconColor },
		})
		IconFrame = IconObject.IconFrame
		IconFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		IconFrame.Position = UDim2.fromScale(0.5, 0.5)

		IconPill = New("Frame", {
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 0.92,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 9),
			}),
			IconFrame,
		})

		if Config.IconPosition == "start" then
			IconPill.AnchorPoint = Vector2.new(0, 0.5)
			BaseIconPos = UDim2.new(0, 12, 0.5, 0)
			IconPill.Position = BaseIconPos
			ButtonFrame.LabelHolder.Position = UDim2.fromOffset(50, 0)
			ButtonFrame.LabelHolder.Size = UDim2.new(1, -64, 0, 0)
		else
			IconPill.AnchorPoint = Vector2.new(1, 0.5)
			BaseIconPos = UDim2.new(1, -12, 0.5, 0)
			IconPill.Position = BaseIconPos
			ButtonFrame.LabelHolder.Size = UDim2.new(1, -56, 0, 0)
		end

		IconPill.Parent = ButtonFrame.Frame

		local IconScale = Instance.new("UIScale")
		IconScale.Scale = 1
		IconScale.Parent = IconFrame

		Creator.AddSignal(ButtonFrame.Frame.MouseEnter, function()
			local shiftX = Config.IconPosition == "start" and 0 or 2
			Creator.Tween(IconPill, {
				Position = UDim2.new(BaseIconPos.X.Scale, BaseIconPos.X.Offset + shiftX, BaseIconPos.Y.Scale, BaseIconPos.Y.Offset),
				BackgroundTransparency = 0.84,
			}, Creator.Motion.Smooth)
			Creator.Tween(IconScale, { Scale = 1.08 }, Creator.Motion.Spring)
			if not Creator.ResolveColor(Config.IconColor) and not Variant then
				Creator.OverrideTag(IconFrame, { ImageColor3 = "Text" })
			end
		end)

		Creator.AddSignal(ButtonFrame.Frame.MouseLeave, function()
			Creator.Tween(IconPill, {
				Position = BaseIconPos,
				BackgroundTransparency = 0.92,
			}, Creator.Motion.Smooth)
			Creator.Tween(IconScale, { Scale = 1 }, Creator.Motion.Smooth)
			if not Creator.ResolveColor(Config.IconColor) and not Variant then
				Creator.OverrideTag(IconFrame, { ImageColor3 = "SubText" })
			end
		end)

		Creator.AddSignal(ButtonFrame.Frame.MouseButton1Down, function()
			Creator.Tween(IconScale, { Scale = 0.88 }, Creator.Motion.Fast)
		end)

		Creator.AddSignal(ButtonFrame.Frame.MouseButton1Up, function()
			Creator.Tween(IconScale, { Scale = 1.08 }, Creator.Motion.Spring)
		end)
	end

	function ButtonFrame:SetIconColor(Color)
		if IconFrame then
			Creator.ApplyCustomColor(IconFrame, "ImageColor3", Color, "SubText")
		end
	end

	Creator.AddSignal(ButtonFrame.Frame.MouseButton1Click, function()
		self.Library:SafeCallback(Config.Callback)
	end)

	return ButtonFrame
end

return Element
