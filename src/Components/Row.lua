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

	local function getNaturalContentNode(child)
		local face = child:FindFirstChild("Face")
		if face and face:IsA("GuiObject") then
			local faceLabel = face:FindFirstChild("LabelHolder")
			if faceLabel and faceLabel:IsA("GuiObject") then
				return faceLabel, face
			end
			return face, face
		end
		local label = child:FindFirstChild("LabelHolder")
		if label and label:IsA("GuiObject") then
			return label, nil
		end
		local body = child:FindFirstChild("Body")
		if body and body:IsA("GuiObject") then
			return body, nil
		end
		return nil, nil
	end

	local function getExtraDepth(child, face)
		if not face then
			return 0
		end
		local pad = child:FindFirstChildOfClass("UIPadding")
		return (pad and pad.PaddingBottom.Offset) or 0
	end

	local function setMinHeight(inst, minH)
		local c = inst:FindFirstChild("_RowHeightSync")
		if minH <= 0 then
			if c then
				c:Destroy()
			end
			return
		end
		if not c then
			c = New("UISizeConstraint", { Name = "_RowHeightSync", Parent = inst })
		end
		if c.MinSize.Y ~= minH then
			c.MinSize = Vector2.new(0, minH)
		end
	end

	local function setVerticalOffset(node, offsetY)
		if not node then
			return
		end
		local pos = node.Position
		if pos.Y.Scale ~= 0 or pos.Y.Offset ~= offsetY then
			node.Position = UDim2.new(pos.X.Scale, pos.X.Offset, 0, offsetY)
		end
	end

	local function measureNaturalHeight(child, scale)
		local contentNode, face = getNaturalContentNode(child)
		local extra = getExtraDepth(child, face)
		if contentNode and contentNode.AbsoluteSize.Y > 0 then
			local contentH = math.round(contentNode.AbsoluteSize.Y / scale)
			return contentH + extra, contentH, contentNode, face, extra
		end
		local raw = math.round(child.AbsoluteSize.Y / scale)
		return raw, math.max(0, raw - extra), contentNode, face, extra
	end

	local function SyncHeights()
		if syncingHeights then
			return
		end
		local Items = Creator.GetOrderedChildren(InnerRow)
		if #Items == 0 then
			return
		end
		syncingHeights = true
		if #Items == 1 then
			local only = Items[1]
			local contentNode, face = getNaturalContentNode(only)
			setMinHeight(only, 0)
			if face then
				setMinHeight(face, 0)
			end
			if contentNode and contentNode ~= face then
				setVerticalOffset(contentNode, 0)
			end
			syncingHeights = false
			return
		end

		local scale = math.max(Creator.Scale, 0.25)
		local measured = {}
		local naturalMax = 0
		for i, child in ipairs(Items) do
			local totalH, contentH, contentNode, face, extra = measureNaturalHeight(child, scale)
			measured[i] = {
				child = child,
				totalH = totalH,
				contentH = contentH,
				contentNode = contentNode,
				face = face,
				extra = extra,
			}
			if totalH > naturalMax then
				naturalMax = totalH
			end
		end

		if naturalMax > 0 then
			for _, info in ipairs(measured) do
				setMinHeight(info.child, naturalMax)
				if info.face then
					local faceTarget = math.max(0, naturalMax - info.extra)
					setMinHeight(info.face, faceTarget)
					if info.contentNode and info.contentNode ~= info.face then
						local offsetY = math.max(0, math.floor((faceTarget - info.contentH) * 0.5))
						setVerticalOffset(info.contentNode, offsetY)
					end
				elseif info.contentNode then
					local offsetY = math.max(0, math.floor((naturalMax - info.contentH) * 0.5))
					setVerticalOffset(info.contentNode, offsetY)
				end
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
				local contentNode, face = getNaturalContentNode(Child)
				if face and face ~= Child then
					face:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				end
				if contentNode and contentNode ~= Child and contentNode ~= face then
					contentNode:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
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
