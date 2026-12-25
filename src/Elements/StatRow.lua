-- Live KPI metric summary row (`AddStatRow`, pure matte Pluent v2):
-- Solid opaque matte $Raised tiles with calm neutral $Line hairlines (zero glassmorphism,
-- zero gradient gloss, zero neon wireframes), crisp direct icons, and per-character vertical
-- rolling digit animation (`Creator.NumberRoller`).

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)
local Themes = require(Root.Themes)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "StatRow"

local function readableTint(color, ground, isDark)
	if not color then
		return nil
	end
	if Themes.Contrast(color, ground) >= 4.5 then
		return color
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = color:Lerp(target, step / 12)
		if Themes.Contrast(cand, ground) >= 4.6 then
			return cand
		end
	end
	return color:Lerp(target, 0.5)
end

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

	for i, itemCfg in ipairs(Items) do
		local id = itemCfg.Id or itemCfg.Key or itemCfg.Label or i
		local customColor = Creator.ResolveColor(itemCfg.Color or itemCfg.Accent) or SectionAccent
		local hasSub = (itemCfg.Sub ~= nil and itemCfg.Sub ~= "")

		local tileStroke = Creator.Stroke("Line", 0, 1, "inner")

		-- Direct crisp icon inline with label (no frosted box!)
		local icoFrame = nil
		if itemCfg.Icon then
			local io = Icons.Image({
				Icon = itemCfg.Icon,
				Size = UDim2.fromOffset(14, 14),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				icoFrame = io.IconFrame
				icoFrame.LayoutOrder = 1
				icoFrame.ZIndex = 6
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		local labelLbl = New("TextLabel", {
			Name = "StatLabel",
			Text = tostring(itemCfg.Label or itemCfg.Title or ""),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, icoFrame and -20 or 0, 1, 0),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 6,
			ThemeTag = { TextColor3 = "SubText" },
		})

		local headerChildren = {
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left),
			labelLbl,
		}
		if icoFrame then
			table.insert(headerChildren, icoFrame)
		end

		local headerRow = New("Frame", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 6,
		}, headerChildren)

		-- Per-character vertical rolling number display (digits roll up on increase, down on decrease!)
		local valueRoller = Creator.NumberRoller({
			Name = "StatValueRoller",
			Text = tostring(itemCfg.Value ~= nil and itemCfg.Value or "--"),
			TextSize = 21,
			Height = 26,
			Weight = Enum.FontWeight.Bold,
			Align = Enum.TextXAlignment.Left,
			ColorRole = "Text",
			LayoutOrder = 2,
			ZIndex = 6,
		})

		local subRoller = Creator.Roller({
			Name = "StatSubRoller",
			Text = hasSub and tostring(itemCfg.Sub) or "",
			TextSize = 13,
			Weight = Enum.FontWeight.Regular,
			Align = Enum.TextXAlignment.Left,
			ColorRole = "SubText",
			Size = UDim2.new(1, 0, 0, 17),
			LayoutOrder = 3,
			ZIndex = 6,
		})
		subRoller.Root.Visible = hasSub

		local ratio = 1 / count
		local offsetAdjust = -math.floor(totalGap * ratio + 0.5)

		local tile = New("Frame", {
			Name = "StatTile_" .. tostring(id),
			Size = UDim2.new(ratio, offsetAdjust, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			ZIndex = 4,
			Parent = Inner,
		}, {
			Creator.Corner(9),
			tileStroke,
			Creator.Pad(11, 13, 11, 13),
			Creator.List("y", 4),
			headerRow,
			valueRoller.Root,
			subRoller.Root,
		})

		local entry = {
			Id = id,
			Tile = tile,
			Label = labelLbl,
			ValueRoller = valueRoller,
			SubRoller = subRoller,
			IconFrame = icoFrame,
			Stroke = tileStroke,
			Color = customColor,
			Value = itemCfg.Value,
			Sub = itemCfg.Sub,
			_Hovering = false,
		}

		local function resolveSubTone(subStr, t)
			if type(subStr) == "string" then
				if string.sub(subStr, 1, 1) == "+" then
					return t.Success
				elseif string.sub(subStr, 1, 1) == "-" and string.match(subStr, "^%-%d") then
					return t.Danger
				end
			end
			return nil
		end

		local function paintTile(t, animate)
			t = t or Creator.GetTheme()
			local targetBg = entry._Hovering and t.Hover or t.Raised
			local targetRim = entry._Hovering and t.Strong or t.Line

			if animate and not Creator.IsReducedMotion() then
				Motion.spring(tile, { BackgroundColor3 = targetBg }, 8, 1)
				Motion.spring(tileStroke, { Color = targetRim, Transparency = 0 }, 8, 1)
			else
				Motion.set(tile, { BackgroundColor3 = targetBg })
				Motion.set(tileStroke, { Color = targetRim, Transparency = 0 })
			end

			if icoFrame then
				local icoCol = entry.Color and readableTint(entry.Color, targetBg, t.Dark) or t.SubText
				if animate and not Creator.IsReducedMotion() then
					Motion.spring(icoFrame, { ImageColor3 = icoCol }, 7.5, 1)
				else
					icoFrame.ImageColor3 = icoCol
				end
			end

			local subTone = resolveSubTone(entry.Sub, t)
			local subLbl = subRoller.Label and subRoller.Label()
			if subLbl and subLbl.Parent then
				subLbl.TextColor3 = subTone or t.SubText
			end

			if itemCfg.ColorValue == true and entry.Color then
				valueRoller.SetColor(readableTint(entry.Color, targetBg, t.Dark))
			end
		end

		entry._Paint = paintTile
		Creator.Watch(tile, function(t)
			paintTile(t, false)
		end)

		tile.MouseEnter:Connect(function()
			if Creator.CanHover() then
				entry._Hovering = true
				paintTile(nil, true)
			end
		end)
		tile.MouseLeave:Connect(function()
			if entry._Hovering then
				entry._Hovering = false
				paintTile(nil, true)
			end
		end)

		if hasSub then
			local t = Creator.GetTheme()
			local subTone = resolveSubTone(itemCfg.Sub, t)
			if subTone then
				subRoller.Set(tostring(itemCfg.Sub), subTone, 1, true)
			end
		end

		StatRow.Items[i] = entry
		StatRow.ById[id] = entry
	end

	function StatRow:Set(idOrIndex, value, sub, color, direction, instant)
		local entry = StatRow.ById[idOrIndex] or StatRow.Items[idOrIndex]
		if not entry then
			return
		end
		if value ~= nil then
			entry.Value = value
			entry.ValueRoller.Set(tostring(value), nil, direction, instant)
		end
		if sub ~= nil then
			entry.Sub = sub
			local str = tostring(sub)
			entry.SubRoller.Root.Visible = str ~= ""
			if str ~= "" then
				local t = Creator.GetTheme()
				local subTone = nil
				if string.sub(str, 1, 1) == "+" then
					subTone = t.Success
				elseif string.sub(str, 1, 1) == "-" and string.match(str, "^%-%d") then
					subTone = t.Danger
				end
				entry.SubRoller.Set(str, subTone, direction or 1, instant)
			end
		end
		if color ~= nil then
			entry.Color = Creator.ResolveColor(color)
			entry._Paint(nil, true)
		elseif sub ~= nil then
			entry._Paint(nil, true)
		end
	end

	function StatRow:SetValues(map)
		if type(map) ~= "table" then
			return
		end
		for k, v in next, map do
			if type(v) == "table" then
				StatRow:Set(k, v.Value, v.Sub, v.Color, v.Direction, v.Instant)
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
