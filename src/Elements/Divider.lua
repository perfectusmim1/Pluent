-- Quiet 1px hairline Divider with optional custom width & positional ordering.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

local Divider = {}
Divider.__index = Divider
Divider.__type = "Divider"

function Divider:New(Config)
	Config = Config or {}

	local LineWidth = UDim2.new(1, 0, 0, 1)
	if Config.Width then
		if typeof(Config.Width) == "UDim2" then
			LineWidth = UDim2.new(Config.Width.X.Scale, Config.Width.X.Offset, 0, 1)
		elseif type(Config.Width) == "number" then
			LineWidth = Config.Width > 1 and UDim2.new(0, Config.Width, 0, 1) or UDim2.new(Config.Width, 0, 0, 1)
		end
	end

	local DividerFrame = New("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 9),
		BackgroundTransparency = 1,
		Parent = self.Container,
		LayoutOrder = 0,
	}, {
		New("Frame", {
			Size = LineWidth,
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ThemeTag = { BackgroundColor3 = "Line" },
		}),
	})

	Creator.ApplyOrder(self.Container, DividerFrame, Config)

	local DividerObj = {
		Frame = DividerFrame,
		Type = "Divider",
	}

	function DividerObj:Destroy()
		DividerFrame:Destroy()
	end

	Creator.AttachOrderMethods(DividerObj, DividerFrame)
	return DividerObj
end

return Divider
