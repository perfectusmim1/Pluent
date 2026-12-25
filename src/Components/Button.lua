-- Clean uniform-height pure-matte modal/dialog button (v2):
-- Exact 36px height across ALL variants, zero gloss gradients, zero frosted tints,
-- smooth spring Sheen hover, subtle 1px press settle, and optional Lucide icon.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Parent, DialogCheck, Variant, Options)
	Options = Options or {}
	local Button = {}

	local isPrimary = (Variant == "Primary" or Variant == "Accent")
	local isSolidDanger = (Variant == "Danger" and Options.Soft ~= true)
	local isSoftDanger = (Variant == "SoftDanger") or (Variant == "Danger" and Options.Soft == true)
	local isSuccess = (Variant == "Success")
	local isWarning = (Variant == "Warning")
	local customColor = Creator.ResolveColor(Options.Color)
	local isSolid = isPrimary or isSolidDanger or (isSuccess and Options.Solid == true) or (isWarning and Options.Solid == true) or (customColor ~= nil and Options.Soft ~= true)
	local isTextAccent = isSoftDanger or (isSuccess and not isSolid) or (isWarning and not isSolid) or (customColor ~= nil and Options.Soft == true)

	local function resolvePalette(t)
		t = t or Creator.GetTheme()
		if isPrimary then
			local fill, ink = Creator.SolidTone(t.Accent, true)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isSolidDanger then
			local fill, ink = Creator.SolidTone(t.Danger, false)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isSolid then
			local base = customColor or (isSuccess and t.Success) or (isWarning and t.Warning) or t.Accent
			local fill, ink = Creator.SolidTone(base, isWarning)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isTextAccent then
			local ink = customColor or (isSoftDanger and t.Danger) or (isSuccess and t.Success) or (isWarning and t.Warning) or t.AccentText
			return t.Raised, t.Hover, ink, ink
		else
			return t.Raised, t.Hover, t.Text, nil
		end
	end

	local iconFrame = nil
	if Options.Icon then
		local io = Icons.Image({ Icon = Options.Icon, Size = UDim2.fromOffset(14, 14), Colors = {} })
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			iconFrame = io.IconFrame
			iconFrame.LayoutOrder = 1
			iconFrame.ZIndex = 247
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	Button.Title = New("TextLabel", {
		FontFace = Creator.Font((isSolid or isTextAccent) and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
		RichText = true,
		TextSize = 14,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		ZIndex = 247,
	})

	local stroke = (not isSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil

	local faceChildren = {
		Creator.Corner(8),
		Creator.Pad(0, 12, 0, 12),
		Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		Button.Title,
	}
	if stroke then
		table.insert(faceChildren, stroke)
	end
	if iconFrame then
		table.insert(faceChildren, iconFrame)
	end

	local face = New("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(),
		ZIndex = 245,
	}, faceChildren)

	local sheen = Creator.Sheen(face, function(t)
		local fill = resolvePalette(t)
		return fill
	end, function(t)
		local _, high = resolvePalette(t)
		return high
	end)

	local hovering = false
	local function paintChrome(t, animate)
		t = t or Creator.GetTheme()
		local _, _, ink, hoverAccentRim = resolvePalette(t)
		Button.Title.TextColor3 = ink
		if iconFrame then
			iconFrame.ImageColor3 = ink
		end
		if stroke then
			local targetRim = hovering and (hoverAccentRim or t.Strong) or t.Line
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(stroke, { Color = targetRim }, 8, 1)
			else
				stroke.Color = targetRim
			end
		end
	end

	Creator.Watch(face, function(t)
		paintChrome(t, false)
	end)

	Button.Frame = New("TextButton", {
		Name = "ModalButton",
		Size = UDim2.fromOffset(0, 36),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 244,
		Parent = Parent,
	}, { face })
	Button.Face = face
	Button.Stroke = stroke

	Button.Frame.MouseEnter:Connect(function(x)
		if not Creator.CanHover() then
			return
		end
		hovering = true
		sheen.move(x)
		sheen.hover(true)
		paintChrome(nil, true)
	end)

	Button.Frame.MouseMoved:Connect(function(x)
		if Creator.CanHover() then
			sheen.move(x)
		end
	end)

	Button.Frame.MouseLeave:Connect(function()
		hovering = false
		sheen.hover(false)
		Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.72)
		paintChrome(nil, true)
	end)

	Button.Frame.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			sheen.press(input.Position.X)
			Motion.spring(face, { Position = UDim2.fromOffset(0, 1) }, 14, 1)
		end
	end)

	Button.Frame.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.68)
		end
	end)

	return Button
end
