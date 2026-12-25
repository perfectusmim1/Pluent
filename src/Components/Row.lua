-- Multi-column responsive horizontal Row container with equalized sibling heights,
-- seamless SectionCard integration (padded slot + 1px divider), dynamic weights & ordering.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, ScrollFrame, Config, InheritedAccent)
	Config = Config or {}
	local Gap = Config.Gap or 8
	local Weights = Config.Weights
	local RowAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.Color) or InheritedAccent
	local InSection = (Parent ~= nil and Parent.Name == "SectionCard")

	local RowLayout = Creator.List("x", Gap, Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left)

	local InnerRow = New("Frame", {
		Name = "RowInner",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		RowLayout,
	})

	local RootFrame
	if InSection then
		local Divider = New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local PadWrap = New("Frame", {
			Name = "PadWrap",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(12, 16, 12, 16),
			InnerRow,
		})

		RootFrame = New("Frame", {
			Name = "Row",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Divider,
			PadWrap,
		})
	else
		InnerRow.Name = "Row"
		InnerRow.LayoutOrder = 0
		InnerRow.Parent = Parent
		RootFrame = InnerRow
	end

	Creator.ApplyOrder(Parent, RootFrame, Config)

	local syncingHeights = false
	local watched = setmetatable({}, { __mode = "k" })

	local function measureNaturalHeight(child, scale)
		local label = child:FindFirstChild("LabelHolder")
		if label and label:IsA("GuiObject") and label.AbsoluteSize.Y > 0 then
			return math.ceil(label.AbsoluteSize.Y / scale)
		end
		local face = child:FindFirstChild("Face")
		if face and face:IsA("GuiObject") and face.AbsoluteSize.Y > 0 then
			local pad = child:FindFirstChildOfClass("UIPadding")
			local extra = pad and pad.PaddingBottom.Offset or 0
			return math.ceil(face.AbsoluteSize.Y / scale) + extra
		end
		return math.ceil(child.AbsoluteSize.Y / scale)
	end

	local function SyncHeights()
		if syncingHeights then
			return
		end
		local Items = Creator.GetOrderedChildren(InnerRow)
		if #Items <= 1 then
			return
		end
		syncingHeights = true
		local scale = math.max(Creator.Scale, 0.25)
		local naturalMax = 0
		for _, child in ipairs(Items) do
			local h = measureNaturalHeight(child, scale)
			if h > naturalMax then
				naturalMax = h
			end
		end
		if naturalMax > 0 then
			for _, child in ipairs(Items) do
				local c = child:FindFirstChild("_RowHeightSync")
				if not c then
					c = New("UISizeConstraint", { Name = "_RowHeightSync", Parent = child })
				end
				c.MinSize = Vector2.new(0, naturalMax)
			end
		end
		syncingHeights = false
	end

	local heightQueued = false
	local function ScheduleHeightSync()
		if not heightQueued then
			heightQueued = true
			task.defer(function()
				heightQueued = false
				if InnerRow and InnerRow.Parent then
					SyncHeights()
				end
			end)
		end
	end

	local function Reflow()
		local Items = Creator.GetOrderedChildren(InnerRow)
		local Count = #Items
		if Count == 0 then
			return
		end

		local TotalGap = (Count - 1) * Gap
		local WeightSum = 0
		if type(Weights) == "table" and #Weights >= Count then
			for i = 1, Count do
				WeightSum += (tonumber(Weights[i]) or 1)
			end
		end

		for i, Child in ipairs(Items) do
			local Ratio = WeightSum > 0 and ((tonumber(Weights[i]) or 1) / WeightSum) or (1 / Count)
			local OffsetAdjust = -math.floor(TotalGap * Ratio + 0.5)
			Child.Size = UDim2.new(Ratio, OffsetAdjust, 0, 0)
			if not watched[Child] then
				watched[Child] = true
				Child:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				local lbl = Child:FindFirstChild("LabelHolder")
				if lbl and lbl:IsA("GuiObject") then
					lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				end
				local face = Child:FindFirstChild("Face")
				if face and face:IsA("GuiObject") then
					face:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				end
			end
		end
		ScheduleHeightSync()
	end

	InnerRow.ChildAdded:Connect(function()
		task.defer(Reflow)
	end)
	InnerRow.ChildRemoved:Connect(function()
		task.defer(Reflow)
	end)

	local Row = {
		Type = "Row",
		Root = RootFrame,
		Container = InnerRow,
		ScrollFrame = ScrollFrame,
		AccentColor = RowAccent,
		Reflow = Reflow,
	}

	function Row:Destroy()
		RootFrame:Destroy()
	end

	Creator.AttachOrderMethods(Row, RootFrame)
	return Row
end
