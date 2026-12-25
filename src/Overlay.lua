-- Single top overlay layer for popovers, dropdowns, hints/tooltips, modals, and toasts.
-- Handles GuiInset, UIScale coordinate conversion, viewport clamping, Esc/MenuOpened/outside dismiss.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Overlay = {
	Root = nil,
	Scale = 1,
	Stack = {},
	_Conns = {},
	_DismissCallbacks = {},
}

function Overlay.Mount(stageFrame)
	Overlay.Cleanup()
	local layer = Instance.new("Frame")
	layer.Name = "PluentOverlay"
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 200
	layer.Parent = stageFrame
	Overlay.Root = layer

	table.insert(Overlay._Conns, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			Overlay.DismissTop()
		end
	end))

	pcall(function()
		table.insert(Overlay._Conns, GuiService.MenuOpened:Connect(function()
			Overlay.DismissAll()
		end))
	end)

	return layer
end

function Overlay.SetScale(scale)
	Overlay.Scale = math.max(0.25, scale or 1)
end

function Overlay.IsPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

function Overlay.CursorPosition()
	local mouse = UserInputService:GetMouseLocation()
	local rootGui = Overlay.Root and Overlay.Root:FindFirstAncestorOfClass("ScreenGui")
	if rootGui and rootGui.IgnoreGuiInset then
		return Vector2.new(mouse.X, mouse.Y)
	end
	local ok, inset = pcall(GuiService.GetGuiInset, GuiService)
	if ok and inset then
		return Vector2.new(mouse.X - inset.X, mouse.Y - inset.Y)
	end
	return Vector2.new(mouse.X, mouse.Y)
end

function Overlay.LocalPoint(absPoint)
	if not Overlay.Root then
		return Vector2.new(absPoint.X, absPoint.Y)
	end
	return (Vector2.new(absPoint.X, absPoint.Y) - Overlay.Root.AbsolutePosition) / Overlay.Scale
end

function Overlay.Extent(guiObject)
	if not guiObject then
		return Vector2.zero
	end
	return guiObject.AbsoluteSize / Overlay.Scale
end

function Overlay.Area()
	if not Overlay.Root then
		return Vector2.new(1280, 720)
	end
	return Overlay.Root.AbsoluteSize / Overlay.Scale
end

function Overlay.SafeTop()
	local rootGui = Overlay.Root and Overlay.Root:FindFirstAncestorOfClass("ScreenGui")
	if rootGui and not rootGui.IgnoreGuiInset then
		return 8
	end
	local ok, inset = pcall(GuiService.GetGuiInset, GuiService)
	local insetY = (ok and inset and inset.Y) or 44
	return math.max(12, insetY / Overlay.Scale + 6)
end

-- Computes a clamped (x, y, openedAbove) for a popover anchored to `anchor` in overlay local coordinates.
function Overlay.Place(anchor, width, height, align, preferAbove)
	local area = Overlay.Area()
	local topSafe = Overlay.SafeTop()
	local at = Overlay.LocalPoint(anchor.AbsolutePosition)
	local sz = Overlay.Extent(anchor)

	local below = area.Y - (at.Y + sz.Y) - 12
	local above = at.Y - topSafe - 8
	local up
	if preferAbove ~= nil then
		up = preferAbove
	else
		up = below < height and above > below
	end

	local clampedH = math.max(72, math.min(height, up and above or below))
	local x = (align == "right") and (at.X + sz.X - width) or at.X
	x = math.clamp(x, 8, math.max(8, area.X - width - 8))

	local y
	if up then
		y = math.max(topSafe + clampedH, at.Y - 6)
	else
		y = math.min(math.max(topSafe, area.Y - clampedH - 8), at.Y + sz.Y + 6)
	end

	return x, y, up, clampedH
end

function Overlay.Push(closeFn)
	local entry = { close = closeFn }
	table.insert(Overlay.Stack, entry)
	return function()
		local idx = table.find(Overlay.Stack, entry)
		if idx then
			table.remove(Overlay.Stack, idx)
		end
	end
end

function Overlay.DismissTop()
	local top = Overlay.Stack[#Overlay.Stack]
	if top and top.close then
		pcall(top.close)
		return true
	end
	return false
end

function Overlay.DismissAll()
	while #Overlay.Stack > 0 do
		local entry = table.remove(Overlay.Stack)
		if entry and entry.close then
			pcall(entry.close)
		end
	end
	for _, fn in ipairs(Overlay._DismissCallbacks) do
		pcall(fn)
	end
end

function Overlay.OnDismissAll(fn)
	table.insert(Overlay._DismissCallbacks, fn)
	return function()
		local idx = table.find(Overlay._DismissCallbacks, fn)
		if idx then
			table.remove(Overlay._DismissCallbacks, idx)
		end
	end
end

function Overlay.Cleanup()
	Overlay.DismissAll()
	for i = #Overlay._Conns, 1, -1 do
		local c = table.remove(Overlay._Conns, i)
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(Overlay._DismissCallbacks)
	if Overlay.Root and Overlay.Root.Parent then
		pcall(function()
			Overlay.Root:Destroy()
		end)
	end
	Overlay.Root = nil
end

return Overlay
