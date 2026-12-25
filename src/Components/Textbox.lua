-- Recessed text input with a refined analytical focus rim (Line -> Strong tinted toward accent, 1 -> 1.25px)
-- and Script Creator horizontal shake + red flash on Reject().

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Parent, _Acrylic, Options)
	Options = Options or {}
	local Textbox = {}

	local iconImg = nil
	if Options.Icon then
		local io = Icons.Image({
			Icon = Options.Icon,
			Size = UDim2.fromOffset(14, 14),
			Colors = { "Faint" },
		})
		iconImg = io.IconFrame
		iconImg.AnchorPoint = Vector2.new(0, 0.5)
		iconImg.Position = UDim2.new(0, 10, 0.5, 0)
		iconImg.ZIndex = 5
	end

	local leftInset = iconImg and 30 or 10

	Textbox.Input = New("TextBox", {
		FontFace = Options.Mono and Creator.MonoFont or Creator.Font(Enum.FontWeight.Medium),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, -(leftInset + 10), 1, 0),
		Position = UDim2.fromOffset(leftInset, 0),
		ZIndex = 5,
		ThemeTag = {
			TextColor3 = "Text",
			PlaceholderColor3 = "Faint",
		},
	})

	Textbox.Stroke = Creator.Stroke("Line", 0, 1, "inner")

	local frameChildren = {
		Creator.Corner(8),
		Textbox.Stroke,
		Textbox.Input,
	}
	if iconImg then
		table.insert(frameChildren, iconImg)
	end

	Textbox.Frame = New("Frame", {
		Size = UDim2.fromOffset(160, 32),
		BackgroundTransparency = 0,
		Parent = Parent,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, frameChildren)

	local focusColor = Options.AccentColor

	-- Soft cohesive focus rim (never a razor-thin electric accent outline)
	local function focusRim()
		local t = Creator.GetTheme()
		return t.Strong:Lerp(focusColor or t.Accent, 0.38)
	end

	Textbox.Input.Focused:Connect(function()
		Creator.Paint(Textbox.Stroke, "Color", focusRim(), 8.5)
		Motion.spring(Textbox.Stroke, { Thickness = math.max(1.25, 1.25 / math.max(Creator.Scale, 0.5)) }, 8.5, 1)
		if iconImg then
			Creator.Paint(iconImg, "ImageColor3", focusColor or "AccentText", 8.5)
		end
	end)

	Textbox.Input.FocusLost:Connect(function()
		Creator.Paint(Textbox.Stroke, "Color", "Line", 6.5)
		Motion.spring(Textbox.Stroke, { Thickness = math.max(1, 1 / math.max(Creator.Scale, 0.5)) }, 6.5, 1)
		if iconImg then
			Creator.Paint(iconImg, "ImageColor3", "Faint", 6.5)
		end
	end)

	-- Script Creator tactile reject feedback: horizontal shake + brief Danger border flash
	function Textbox:Reject()
		Creator.Paint(Textbox.Stroke, "Color", "Danger", 12)
		task.spawn(function()
			local rest = UDim2.fromOffset(leftInset, 0)
			for _, shift in ipairs({ 6, -5, 4, -2, 0 }) do
				if not Textbox.Input or not Textbox.Input.Parent then
					return
				end
				Motion.spring(Textbox.Input, { Position = rest + UDim2.fromOffset(shift, 0) }, 15, 1)
				task.wait(0.045)
			end
			task.wait(0.45)
			if Textbox.Input and Textbox.Input.Parent then
				if Textbox.Input:IsFocused() then
					Creator.Paint(Textbox.Stroke, "Color", focusRim(), 7)
				else
					Creator.Paint(Textbox.Stroke, "Color", "Line", 7)
				end
			end
		end)
	end

	return Textbox
end
