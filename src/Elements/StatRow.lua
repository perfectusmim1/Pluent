-- Live metric summary card row (`AddStatRow`): 2-4 crisp equal-width KPI tiles with tabular
-- RobotoMono readouts, optional Lucide icons, semantic tints, and zero-flicker live `:Set` updates.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "StatRow"

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local Gap = Config.Gap or 8
	local Items = Config.Items or {}

	local Inner = New("Frame", {
		Name = "StatRowInner",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		Creator.List("x", Gap, Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left),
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
			Name = "StatPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(12, 16, 12, 16),
			Inner,
		})
		RootFrame = New("Frame", {
			Name = "StatRow",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, {
			Divider,
			PadWrap,
		})
	else
		Inner.Name = "StatRow"
		Inner.LayoutOrder = 0
		Inner.Parent = self.Container
		RootFrame = Inner
	end

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	local StatRow = {
		Type = "StatRow",
		Frame = RootFrame,
		Items = {},
		ById = {},
	}

	local count = math.max(1, #Items)
	local totalGap = (count - 1) * Gap
	local tileBgRole = InSection and "Recessed" or "Raised"

	for i, itemCfg in ipairs(Items) do
		local id = itemCfg.Id or itemCfg.Key or itemCfg.Label or i
		local customColor = Creator.ResolveColor(itemCfg.Color or itemCfg.Accent) or SectionAccent
		local hasSub = (itemCfg.Sub ~= nil and itemCfg.Sub ~= "")

		local tileStroke = Creator.Stroke(nil, 0, 1, "inner")

		local icoFrame = nil
		if itemCfg.Icon then
			local io = Icons.Image({
				Icon = itemCfg.Icon,
				Size = UDim2.fromOffset(13, 13),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				icoFrame = io.IconFrame
				icoFrame.LayoutOrder = 1
				icoFrame.ZIndex = 5
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		local labelLbl = New("TextLabel", {
			Name = "StatLabel",
			Text = tostring(itemCfg.Label or itemCfg.Title or ""),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, icoFrame and -18 or 0, 0, 14),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 5,
			ThemeTag = { TextColor3 = "SubText" },
		})

		local headerChildren = {
			Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left),
			labelLbl,
		}
		if icoFrame then
			table.insert(headerChildren, icoFrame)
		end

		local headerRow = New("Frame", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 15),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 5,
		}, headerChildren)

		local valueLbl = New("TextLabel", {
			Name = "StatValue",
			Text = tostring(itemCfg.Value ~= nil and itemCfg.Value or "--"),
			RichText = true,
			FontFace = Creator.MonoFont,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 5,
			ThemeTag = { TextColor3 = "Text" },
		})

		local subLbl = New("TextLabel", {
			Name = "StatSub",
			Text = hasSub and tostring(itemCfg.Sub) or "",
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundTransparency = 1,
			Visible = hasSub,
			LayoutOrder = 3,
			ZIndex = 5,
			ThemeTag = { TextColor3 = "Faint" },
		})

		local ratio = 1 / count
		local offsetAdjust = -math.floor(totalGap * ratio + 0.5)

		local tile = New("Frame", {
			Name = "StatTile_" .. tostring(id),
			Size = UDim2.new(ratio, offsetAdjust, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			ZIndex = 4,
			Parent = Inner,
			ThemeTag = { BackgroundColor3 = tileBgRole },
		}, {
			Creator.Corner(9),
			tileStroke,
			Creator.Pad(9, 11, 9, 11),
			Creator.List("y", 3),
			headerRow,
			valueLbl,
			subLbl,
		})

		local entry = {
			Id = id,
			Tile = tile,
			Label = labelLbl,
			ValueLabel = valueLbl,
			SubLabel = subLbl,
			IconFrame = icoFrame,
			Stroke = tileStroke,
			Color = customColor,
			Value = itemCfg.Value,
			Sub = itemCfg.Sub,
		}

		local function paintTile(t)
			t = t or Creator.GetTheme()
			if entry.Color then
				tileStroke.Color = t.Line:Lerp(entry.Color, t.Dark and 0.34 or 0.28)
				tileStroke.Transparency = 0
				if icoFrame then
					icoFrame.ImageColor3 = entry.Color
				end
				if itemCfg.ColorValue == true then
					valueLbl.TextColor3 = entry.Color
				end
			else
				tileStroke.Color = t.Line
				tileStroke.Transparency = 0
				if icoFrame then
					icoFrame.ImageColor3 = t.SubText
				end
			end
		end
		entry._Paint = paintTile
		Creator.Watch(tile, paintTile)

		StatRow.Items[i] = entry
		StatRow.ById[id] = entry
	end

	function StatRow:Set(idOrIndex, value, sub, color)
		local entry = StatRow.ById[idOrIndex] or StatRow.Items[idOrIndex]
		if not entry then
			return
		end
		if value ~= nil then
			entry.Value = value
			entry.ValueLabel.Text = tostring(value)
		end
		if sub ~= nil then
			entry.Sub = sub
			local str = tostring(sub)
			entry.SubLabel.Text = str
			entry.SubLabel.Visible = str ~= ""
		end
		if color ~= nil then
			entry.Color = Creator.ResolveColor(color)
			entry._Paint()
		end
	end

	function StatRow:SetValues(map)
		if type(map) ~= "table" then
			return
		end
		for k, v in next, map do
			if type(v) == "table" then
				StatRow:Set(k, v.Value, v.Sub, v.Color)
			else
				StatRow:Set(k, v)
			end
		end
	end

	function StatRow:Get(idOrIndex)
		local entry = StatRow.ById[idOrIndex] or StatRow.Items[idOrIndex]
		return entry and entry.Value or nil
	end

	function StatRow:Destroy()
		if RootFrame and RootFrame.Parent then
			RootFrame:Destroy()
		end
		if Idx and self.Library and self.Library.Options then
			self.Library.Options[Idx] = nil
		end
	end

	Creator.AttachOrderMethods(StatRow, RootFrame)
	if Idx and self.Library and self.Library.Options then
		self.Library.Options[Idx] = StatRow
	end
	return StatRow
end

return Element
