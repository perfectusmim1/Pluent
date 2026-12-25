-- Tactile Colorpicker element with native-sharp modal (zero permanent CanvasGroup blur),
-- event-driven Creator.Drag (zero RenderStepped:Wait busy loops), and monospace Hex/RGB/Alpha inputs.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Colorpicker"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Colorpicker - Missing Title")
	assert(Config.Default, "AddColorPicker: Missing default value.")

	local Colorpicker = {
		Value = Config.Default,
		Transparency = Config.Transparency or 0,
		Type = "Colorpicker",
		Title = type(Config.Title) == "string" and Config.Title or "Colorpicker",
		Callback = Config.Callback or function() end,
	}

	function Colorpicker:SetHSVFromRGB(Color)
		local H, S, V = Color3.toHSV(Color)
		Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib = H, S, V
	end
	Colorpicker:SetHSVFromRGB(Colorpicker.Value)

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local ColorpickerFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ColorpickerFrame.LabelHolder.Size = UDim2.new(1, -(ColorpickerFrame.InSection and 76 or 66), 0, 0)

	Colorpicker.Frame = ColorpickerFrame.Frame
	Colorpicker.SetTitle = ColorpickerFrame.SetTitle
	Colorpicker.SetDesc = ColorpickerFrame.SetDesc
	Colorpicker.SetTitleColor = ColorpickerFrame.SetTitleColor
	Colorpicker.SetDescColor = ColorpickerFrame.SetDescColor
	Creator.AttachOrderMethods(Colorpicker, ColorpickerFrame.Frame)

	local SwatchColor = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Colorpicker.Value,
		ZIndex = 6,
	}, { Creator.Corner(7) })

	local Swatch = New("ImageLabel", {
		Size = UDim2.fromOffset(30, 22),
		Position = UDim2.new(1, ColorpickerFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = ColorpickerFrame.Frame,
		Image = "rbxassetid://14204231522",
		ImageTransparency = 0.45,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(20, 20),
		ZIndex = 5,
	}, {
		Creator.Corner(7),
		Creator.Stroke("Strong", 0.35, 1, "inner"),
		SwatchColor,
	})

	local function CreateColorDialog()
		local Dialog = require(Components.Dialog):Create()
		Dialog.Title.Text = Colorpicker.Title
		Dialog.Root.Size = UDim2.fromOffset(420, 0)

		local Hue, Sat, Vib = Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib
		local Alpha = Colorpicker.Transparency

		local PickerArea = New("Frame", {
			Size = UDim2.new(1, 0, 0, 206),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			Parent = Dialog.Body,
		})

		local SatCursor = New("Frame", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 248,
		}, {
			Creator.Round(),
			New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }),
		})

		local SatVibMap = New("ImageLabel", {
			Size = UDim2.fromOffset(184, 168),
			Position = UDim2.fromOffset(0, 0),
			Image = "rbxassetid://4155801252",
			BackgroundColor3 = Color3.fromHSV(Hue, 1, 1),
			BackgroundTransparency = 0,
			Active = true,
			ZIndex = 244,
			Parent = PickerArea,
		}, {
			Creator.Corner(9),
			Creator.Stroke("Line", 0, 1, "inner"),
			SatCursor,
		})

		-- Current vs Previous preview swatches
		local NewPreviewFill = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Colorpicker.Value,
			ZIndex = 246,
		}, { Creator.Corner(7) })
		New("ImageLabel", {
			Image = "rbxassetid://14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(0, 176),
			Size = UDim2.fromOffset(88, 24),
			ZIndex = 245,
			Parent = PickerArea,
		}, { Creator.Corner(7), Creator.Stroke("Line", 0, 1, "inner"), NewPreviewFill })

		local OldPreviewFill = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Colorpicker.Value,
			BackgroundTransparency = Colorpicker.Transparency,
			ZIndex = 246,
		}, { Creator.Corner(7) })
		New("ImageLabel", {
			Image = "rbxassetid://14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(96, 176),
			Size = UDim2.fromOffset(88, 24),
			ZIndex = 245,
			Parent = PickerArea,
		}, { Creator.Corner(7), Creator.Stroke("Line", 0, 1, "inner"), OldPreviewFill })

		-- Hue bar
		local seq = {}
		for i = 0, 10 do
			local p = i / 10
			table.insert(seq, ColorSequenceKeypoint.new(p, Color3.fromHSV(p, 1, 1)))
		end

		local HueKnob = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(18, 8),
			Position = UDim2.fromScale(0.5, Hue),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 247,
		}, {
			Creator.Round(),
			New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35 }),
		})

		local HueBar = New("Frame", {
			Size = UDim2.fromOffset(14, 200),
			Position = UDim2.fromOffset(196, 0),
			Active = true,
			ZIndex = 244,
			Parent = PickerArea,
		}, {
			Creator.Round(),
			New("UIGradient", { Color = ColorSequence.new(seq), Rotation = 90 }),
			HueKnob,
		})

		-- Optional Alpha bar
		local AlphaBar, AlphaKnob, AlphaFill
		if Config.Transparency then
			AlphaKnob = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(18, 8),
				Position = UDim2.fromScale(0.5, 1 - Alpha),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 247,
			}, {
				Creator.Round(),
				New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35 }),
			})
			AlphaFill = New("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Colorpicker.Value,
				ZIndex = 245,
			}, {
				Creator.Round(),
				New("UIGradient", {
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
					Rotation = 270,
				}),
			})
			AlphaBar = New("ImageLabel", {
				Image = "rbxassetid://14204231522",
				ImageTransparency = 0.45,
				ScaleType = Enum.ScaleType.Tile,
				TileSize = UDim2.fromOffset(16, 16),
				Size = UDim2.fromOffset(14, 200),
				Position = UDim2.fromOffset(218, 0),
				Active = true,
				ZIndex = 244,
				Parent = PickerArea,
			}, { Creator.Round(), AlphaFill, AlphaKnob })
		end

		-- Monospace Hex / R / G / B / Alpha fields
		local fieldsX = Config.Transparency and 244 or 224
		local fieldsCol = New("Frame", {
			Position = UDim2.fromOffset(fieldsX, 0),
			Size = UDim2.new(1, -fieldsX, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 244,
			Parent = PickerArea,
		}, { Creator.List("y", 7) })

		local function makeField(labelText)
			local row = New("Frame", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Parent = fieldsCol,
			})
			New("TextLabel", {
				Text = labelText,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(0, 38, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 245,
				Parent = row,
				ThemeTag = { TextColor3 = "SubText" },
			})
			local tb = require(Components.Textbox)(row, true, { Mono = true })
			tb.Frame.Position = UDim2.fromOffset(42, 0)
			tb.Frame.Size = UDim2.new(1, -42, 1, 0)
			tb.Frame.ZIndex = 245
			return tb
		end

		local HexBox = makeField("Hex")
		local RedBox = makeField("R")
		local GreenBox = makeField("G")
		local BlueBox = makeField("B")
		local AlphaBox = Config.Transparency and makeField("Alpha") or nil

		local function getRGB()
			local c = Color3.fromHSV(Hue, Sat, Vib)
			return math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)
		end

		local function redraw()
			local c = Color3.fromHSV(Hue, Sat, Vib)
			SatVibMap.BackgroundColor3 = Color3.fromHSV(Hue, 1, 1)
			SatCursor.Position = UDim2.fromScale(Sat, 1 - Vib)
			HueKnob.Position = UDim2.fromScale(0.5, Hue)
			NewPreviewFill.BackgroundColor3 = c
			NewPreviewFill.BackgroundTransparency = Alpha

			local r, g, b = getRGB()
			HexBox.Input.Text = "#" .. string.upper(c:ToHex())
			RedBox.Input.Text = tostring(r)
			GreenBox.Input.Text = tostring(g)
			BlueBox.Input.Text = tostring(b)

			if Config.Transparency and AlphaFill and AlphaKnob and AlphaBox then
				AlphaFill.BackgroundColor3 = c
				AlphaKnob.Position = UDim2.fromScale(0.5, 1 - Alpha)
				AlphaBox.Input.Text = tostring(math.round((1 - Alpha) * 100)) .. "%"
			end
		end

		-- Clean event-driven Creator.Drag (ZERO busy-wait while loops!)
		local function pickSatVib(pos)
			if SatVibMap.AbsoluteSize.X <= 0 or SatVibMap.AbsoluteSize.Y <= 0 then
				return
			end
			Sat = math.clamp((pos.X - SatVibMap.AbsolutePosition.X) / SatVibMap.AbsoluteSize.X, 0, 1)
			Vib = 1 - math.clamp((pos.Y - SatVibMap.AbsolutePosition.Y) / SatVibMap.AbsoluteSize.Y, 0, 1)
			redraw()
		end
		Creator.Drag(SatVibMap, {
			begin = function(pos)
				pickSatVib(pos)
				return true
			end,
			move = function(_, _, pos)
				pickSatVib(pos)
			end,
		})

		local function pickHue(pos)
			if HueBar.AbsoluteSize.Y <= 0 then
				return
			end
			Hue = math.clamp((pos.Y - HueBar.AbsolutePosition.Y) / HueBar.AbsoluteSize.Y, 0, 1)
			redraw()
		end
		Creator.Drag(HueBar, {
			begin = function(pos)
				pickHue(pos)
				return true
			end,
			move = function(_, _, pos)
				pickHue(pos)
			end,
		})

		if AlphaBar then
			local function pickAlpha(pos)
				if AlphaBar.AbsoluteSize.Y <= 0 then
					return
				end
				Alpha = 1 - math.clamp((pos.Y - AlphaBar.AbsolutePosition.Y) / AlphaBar.AbsoluteSize.Y, 0, 1)
				redraw()
			end
			Creator.Drag(AlphaBar, {
				begin = function(pos)
					pickAlpha(pos)
					return true
				end,
				move = function(_, _, pos)
					pickAlpha(pos)
				end,
			})
		end

		HexBox.Input.FocusLost:Connect(function()
			local parsed = Creator.ResolveColor(HexBox.Input.Text)
			if parsed then
				Hue, Sat, Vib = Color3.toHSV(parsed)
			else
				HexBox:Reject()
			end
			redraw()
		end)

		local function bindChannel(tb, channel)
			tb.Input.FocusLost:Connect(function()
				local n = tonumber(tb.Input.Text)
				if n and n >= 0 and n <= 255 then
					local r, g, b = getRGB()
					if channel == "R" then r = n elseif channel == "G" then g = n else b = n end
					Hue, Sat, Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
				else
					tb:Reject()
				end
				redraw()
			end)
		end
		bindChannel(RedBox, "R")
		bindChannel(GreenBox, "G")
		bindChannel(BlueBox, "B")

		if AlphaBox then
			AlphaBox.Input.FocusLost:Connect(function()
				local num = tonumber((AlphaBox.Input.Text:gsub("%%", "")))
				if num and num >= 0 and num <= 100 then
					Alpha = 1 - num * 0.01
				else
					AlphaBox:Reject()
				end
				redraw()
			end)
		end

		redraw()
		Dialog:Button("Apply", function()
			Colorpicker:SetValue({ Hue, Sat, Vib }, Alpha)
		end, "Primary")
		Dialog:Button("Cancel")
		Dialog:Open()
	end

	function Colorpicker:Display()
		Colorpicker.Value = Color3.fromHSV(Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib)
		SwatchColor.BackgroundColor3 = Colorpicker.Value
		SwatchColor.BackgroundTransparency = Colorpicker.Transparency
		Library:SafeCallback(Colorpicker.Callback, Colorpicker.Value)
		Library:SafeCallback(Colorpicker.Changed, Colorpicker.Value)
	end

	function Colorpicker:SetValue(HSV, Transparency)
		Colorpicker.Transparency = Transparency or 0
		Colorpicker:SetHSVFromRGB(Color3.fromHSV(HSV[1], HSV[2], HSV[3]))
		Colorpicker:Display()
	end

	function Colorpicker:SetValueRGB(Color, Transparency)
		Colorpicker.Transparency = Transparency or 0
		Colorpicker:SetHSVFromRGB(Color)
		Colorpicker:Display()
	end

	function Colorpicker:OnChanged(Func)
		Colorpicker.Changed = Func
		Func(Colorpicker.Value)
	end

	function Colorpicker:Destroy()
		ColorpickerFrame:Destroy()
		Library.Options[Idx] = nil
	end

	ColorpickerFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(ColorpickerFrame.Frame) then
			return
		end
		CreateColorDialog()
	end)
	Colorpicker:Display()

	Library.Options[Idx] = Colorpicker
	return Colorpicker
end

return Element
