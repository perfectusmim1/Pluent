local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, ScrollFrame, Config, InheritedAccent)
	Config = Config or {}
	local Gap = Config.Gap or 6
	local Weights = Config.Weights -- optional e.g. { 0.65, 0.35 }
	local RowAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.Color) or InheritedAccent

	local RowLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, Gap),
	})

	local RowFrame = New("Frame", {
		Name = "Row",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Parent = Parent,
	}, {
		RowLayout,
	})

	Creator.ApplyOrder(Parent, RowFrame, Config)

	local function Reflow()
		local Items = Creator.GetOrderedChildren(RowFrame)
		local Count = #Items
		if Count == 0 then
			return
		end

		local TotalGap = (Count - 1) * Gap

		-- Compute normalized weights if provided, otherwise equal split
		local WeightSum = 0
		if type(Weights) == "table" and #Weights >= Count then
			for i = 1, Count do
				WeightSum = WeightSum + (tonumber(Weights[i]) or 1)
			end
		end

		for i, Child in ipairs(Items) do
			local Ratio
			if WeightSum > 0 then
				Ratio = (tonumber(Weights[i]) or 1) / WeightSum
			else
				Ratio = 1 / Count
			end
			local OffsetAdjust = -math.floor(TotalGap * Ratio + 0.5)
			Child.Size = UDim2.new(Ratio, OffsetAdjust, 0, 0)
		end
	end

	Creator.AddSignal(RowFrame.ChildAdded, function()
		task.defer(Reflow)
	end)
	Creator.AddSignal(RowFrame.ChildRemoved, function()
		task.defer(Reflow)
	end)

	local Row = {
		Type = "Row",
		Root = RowFrame,
		Container = RowFrame,
		ScrollFrame = ScrollFrame,
		AccentColor = RowAccent,
		Reflow = Reflow,
	}

	function Row:Destroy()
		RowFrame:Destroy()
	end

	Creator.AttachOrderMethods(Row, RowFrame)

	return Row
end
