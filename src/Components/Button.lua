-- Tactile modal/action button with cursor-following UIGradient sheen and optional 3px physical brick depth.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New

return function(Parent, DialogCheck, Variant)
	local Button = {}
	local isPrimary = (Variant == "Primary" or Variant == "Accent")
	local isDanger = (Variant == "Danger")
	local isRaised = isPrimary or isDanger
	local depth = isRaised and 3 or 0

	local function resolveSurface(t)
		if isPrimary then
			local fill, ink = Creator.SolidTone(t.Accent, true)
			return fill, ink
		elseif isDanger then
			local fill, ink = Creator.SolidTone(t.Danger, false)
			return fill, ink
		end
		return t.Raised, t.Text
	end

	local restRole = function(t)
		local fill = resolveSurface(t)
		return fill
	end
	local highRole = isRaised
		and function(t)
			local fill = resolveSurface(t)
			return fill:Lerp(Color3.new(1, 1, 1), 0.28)
		end
		or "Hover"

	local sideFrame = nil
	if isRaised then
		sideFrame = New("Frame", {
			Name = "Side",
			Position = UDim2.fromOffset(0, depth),
			Size = UDim2.new(1, 0, 1, -depth),
			ZIndex = 2,
		}, {
			Creator.Corner(Creator.Radius.Control),
		})
		Creator.Watch(sideFrame, function(t)
			local fill = resolveSurface(t)
			sideFrame.BackgroundColor3 = fill:Lerp(Color3.new(0, 0, 0), 0.40)
		end)
	end

	Button.Title = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		RichText = true,
		TextSize = 14,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
	})
	Creator.Watch(Button.Title, function(t)
		local _, ink = resolveSurface(t)
		Button.Title.TextColor3 = ink
	end)

	local stroke = (not isRaised) and Creator.Stroke("Strong", 0.35, 1, "inner") or nil

	local faceChildren = {
		Creator.Corner(Creator.Radius.Control),
		Button.Title,
	}
	if stroke then
		table.insert(faceChildren, stroke)
	end

	local face = New("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -depth),
		Position = UDim2.new(),
		ZIndex = 3,
	}, faceChildren)

	local sheen = Creator.Sheen(face, restRole, highRole)

	local rootChildren = { face }
	if sideFrame then
		table.insert(rootChildren, 1, sideFrame)
	end

	Button.Frame = New("TextButton", {
		Name = "ModalButton",
		Size = UDim2.fromOffset(0, 34 + depth),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 2,
		Parent = Parent,
	}, rootChildren)
	Button.Face = face
	Button.Stroke = stroke

	Button.Frame.MouseEnter:Connect(function(x)
		if not Creator.CanHover() then
			return
		end
		sheen.move(x)
		sheen.hover(true)
		if stroke then
			Motion.spring(stroke, { Transparency = 0 }, 8, 1)
		end
	end)

	Button.Frame.MouseMoved:Connect(function(x)
		if Creator.CanHover() then
			sheen.move(x)
		end
	end)

	Button.Frame.MouseLeave:Connect(function()
		sheen.hover(false)
		Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.65)
		if stroke then
			Motion.spring(stroke, { Transparency = 0.35 }, 6.5, 1)
		end
	end)

	Button.Frame.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			sheen.press(input.Position.X)
			Motion.spring(face, { Position = UDim2.fromOffset(0, math.max(depth - 1, 1)) }, 13, 1)
		end
	end)

	Button.Frame.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.58)
		end
	end)

	return Button
end
