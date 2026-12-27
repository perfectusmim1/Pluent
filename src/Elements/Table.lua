-- Native Matte Data Table element (`AddTable`, Pluent v2.1):
--   - Seamless Pluent surface harmony (single unified tonal ground, zero harsh zebra stripes).
--   - Integrated optional title header bar with subtle item-count pill.
--   - Quiet column labels, soft inset hairline dividers, and rounded hover row highlights.
--   - Optional cell `Badge = true` (soft tinted pill) and `Dot = true` (status indicator dot).
--   - Optional `Mono = true` columns for crisp tabular numeric alignment (`Creator.Mono`).
--   - Pooled row reuse + dirty-fingerprint skip so 1 Hz live updates allocate zero GC churn.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Themes = require(Root.Themes)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "Table"

local ALIGN_MAP = {
	Left = Enum.TextXAlignment.Left,
	Center = Enum.TextXAlignment.Center,
	Right = Enum.TextXAlignment.Right,
}

local ANCHOR_X_MAP = {
	[Enum.TextXAlignment.Left] = 0,
	[Enum.TextXAlignment.Center] = 0.5,
	[Enum.TextXAlignment.Right] = 1,
}

local function readableColor(col, ground, isDark, minRatio)
	if not col then
		return nil
	end
	local req = minRatio or 4.3
	if Themes.Contrast(col, ground) >= req then
		return col
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 12 do
		local cand = col:Lerp(target, step / 13)
		if Themes.Contrast(cand, ground) >= req + 0.1 then
			return cand
		end
	end
	return col:Lerp(target, 0.58)
end

local function normalizeColumns(rawCols)
	local cols = {}
	if type(rawCols) ~= "table" or #rawCols == 0 then
		return { { Key = 1, Title = "Value", Weight = 1, Scale = 1, Align = Enum.TextXAlignment.Left, Mono = false, Badge = false, Dot = false } }
	end
	local totalW = 0
	for i, c in ipairs(rawCols) do
		if type(c) == "table" then
			local w = tonumber(c.Width or c.Weight) or 1
			if w <= 0 then
				w = 1
			end
			totalW += w
			table.insert(cols, {
				Key = c.Key ~= nil and c.Key or i,
				Index = i,
				Title = tostring(c.Title or c.Label or c.Key or ("Col " .. i)),
				Weight = w,
				Align = ALIGN_MAP[c.Align] or Enum.TextXAlignment.Left,
				Mono = c.Mono == true,
				Badge = c.Badge == true,
				Dot = c.Dot == true,
				Color = Creator.ResolveColor(c.Color),
			})
		else
			totalW += 1
			table.insert(cols, {
				Key = i,
				Index = i,
				Title = tostring(c),
				Weight = 1,
				Align = Enum.TextXAlignment.Left,
				Mono = false,
				Badge = false,
				Dot = false,
			})
		end
	end
	if totalW <= 0 then
		totalW = #cols
	end
	for _, col in ipairs(cols) do
		col.Scale = col.Weight / totalW
	end
	return cols
end

local function extractCell(row, col)
	local raw = nil
	if type(row) == "table" then
		raw = row[col.Key]
		if raw == nil and col.Index ~= nil then
			raw = row[col.Index]
		end
	end
	if type(raw) == "table" then
		local isBadge = (raw.Badge == true) or (raw.Badge == nil and col.Badge == true)
		local isDot = (raw.Dot == true) or (raw.Dot == nil and col.Dot == true)
		return tostring(raw.Text ~= nil and raw.Text or (raw.Value ~= nil and raw.Value or "")),
			Creator.ResolveColor(raw.Color or raw.TextColor) or col.Color,
			raw.Bold == true,
			raw.Mono == true or col.Mono,
			isBadge,
			isDot
	end
	if raw == nil then
		return "—", col.Color, false, col.Mono, col.Badge == true, col.Dot == true
	end
	return tostring(raw), col.Color, false, col.Mono, col.Badge == true, col.Dot == true
end

local function buildFingerprint(cols, rows)
	local parts = { tostring(#cols), ":", tostring(#rows) }
	for _, r in ipairs(rows) do
		table.insert(parts, "\n")
		for _, c in ipairs(cols) do
			local txt, col, bold, mono, badge, dot = extractCell(r, c)
			table.insert(parts, txt)
			table.insert(parts, "|")
			if col then
				table.insert(parts, col:ToHex())
			end
			if bold then table.insert(parts, "B") end
			if mono then table.insert(parts, "M") end
			if badge then table.insert(parts, "P") end
			if dot then table.insert(parts, "D") end
			table.insert(parts, ";")
		end
	end
	return table.concat(parts)
end

local function computePalette(t, inSection)
	local shellBg = inSection and t.Canvas or t.Panel
	local headBg = shellBg:Lerp(t.Raised, t.Dark and 0.48 or 0.55)
	local stripeBg = shellBg:Lerp(t.Raised, t.Dark and 0.24 or 0.30)
	local hoverBg = t.Hover
	return shellBg, headBg, stripeBg, hoverBg
end

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local Library = self.Library
	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local ExplicitTitleColor = Creator.ResolveColor(Config.TitleColor)
	local TitleText = Config.Title
	local DescText = Config.Description
	local EmptyText = tostring(Config.EmptyText or "No data yet")
	local RowHeight = math.max(28, tonumber(Config.RowHeight) or 32)
	local MaxHeight = tonumber(Config.MaxHeight) or 224
	local Striped = Config.Striped == true -- Default false: pure seamless modern matte table
	local ShowHeader = Config.ShowHeader ~= false
	local ShowCount = Config.ShowCount ~= false
	local MaxRows = tonumber(Config.MaxRows) or 0

	local Columns = normalizeColumns(Config.Columns)
	local Rows = {}
	local lastFingerprint = nil

	local HeaderTitleLbl = nil
	local CountPill = nil
	local CountLbl = nil
	local TitleBar = nil
	local TitleDivider = nil

	if TitleText and TitleText ~= "" then
		HeaderTitleLbl = New("TextLabel", {
			Name = "TableTitle",
			Text = tostring(TitleText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, -48, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			ZIndex = 5,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(HeaderTitleLbl, "TextColor3", ExplicitTitleColor, "Text")
		end

		if ShowCount then
			CountLbl = New("TextLabel", {
				Name = "Count",
				Text = "0",
				FontFace = Creator.Mono(Enum.FontWeight.SemiBold),
				TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "SubText" },
			})
			CountPill = New("Frame", {
				Name = "CountPill",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 18),
				BorderSizePixel = 0,
				ZIndex = 5,
				ThemeTag = { BackgroundColor3 = "Raised" },
			}, {
				Creator.Round(),
				Creator.Pad(0, 7, 0, 7),
				CountLbl,
			})
		end

		TitleBar = New("Frame", {
			Name = "TitleBar",
			Size = UDim2.new(1, 0, 0, 32),
			BorderSizePixel = 0,
			LayoutOrder = 1,
			ZIndex = 4,
		}, {
			HeaderTitleLbl,
			CountPill,
		})

		TitleDivider = New("Frame", {
			Name = "TitleDivider",
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = { BackgroundColor3 = "Line" },
		})
	end

	local DescLbl = nil
	if DescText and DescText ~= "" then
		DescLbl = New("TextLabel", {
			Name = "TableDesc",
			Text = tostring(DescText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
			ThemeTag = { TextColor3 = "SubText" },
		})
	end

	local HeaderRow = New("Frame", {
		Name = "HeaderRow",
		Size = UDim2.new(1, 0, 0, 26),
		BorderSizePixel = 0,
		Visible = ShowHeader,
		LayoutOrder = 3,
		ZIndex = 4,
	}, {
		Creator.Pad(0, 12, 0, 12),
	})

	local HeaderDivider = New("Frame", {
		Name = "HeaderDivider",
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Visible = ShowHeader,
		LayoutOrder = 4,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Line" },
	})

	local HeaderDividerWrap = New("Frame", {
		Name = "HeaderDividerWrap",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 1,
		Visible = ShowHeader,
		LayoutOrder = 4,
		ZIndex = 4,
	}, {
		HeaderDivider,
	})

	local EmptyLbl = New("TextLabel", {
		Name = "EmptyState",
		Text = EmptyText,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
		Visible = true,
		LayoutOrder = 1,
		ZIndex = 5,
		ThemeTag = { TextColor3 = "Faint" },
	})

	local BodyList = Creator.List("y", 0)
	local BodyScroll = New("ScrollingFrame", {
		Name = "TableBody",
		Size = UDim2.new(1, 0, 0, 42),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.45,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ScrollingEnabled = false,
		LayoutOrder = 5,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
	}, {
		BodyList,
		Creator.Pad(3, 0, 4, 0),
		EmptyLbl,
	})

	local ShellStroke = Creator.Stroke("Line", 0.35, 1, "inner")
	local shellChildren = {
		Creator.Corner(Creator.Radius.Control),
		ShellStroke,
		Creator.List("y", 0),
	}
	if TitleBar then
		table.insert(shellChildren, TitleBar)
		table.insert(shellChildren, TitleDivider)
	end
	table.insert(shellChildren, HeaderRow)
	table.insert(shellChildren, HeaderDividerWrap)
	table.insert(shellChildren, BodyScroll)

	local TableShell = New("Frame", {
		Name = "TableShell",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		LayoutOrder = 2,
		ZIndex = 4,
	}, shellChildren)

	local StackChildren = {
		Creator.List("y", 6),
	}
	if DescLbl then
		table.insert(StackChildren, DescLbl)
	end
	table.insert(StackChildren, TableShell)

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
			Name = "TablePad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(10, 16, 12, 16),
			New("Frame", {
				Name = "Stack",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, StackChildren),
		})
		RootFrame = New("Frame", {
			Name = "Table_" .. tostring(Idx or TitleText or "Data"),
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
		RootFrame = New("Frame", {
			Name = "Table_" .. tostring(Idx or TitleText or "Data"),
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, StackChildren)
	end

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	local rowPool = {}
	local cellStyleMeta = {} -- [rowIdx][colIdx] = { color, bold, badge, dot }

	local function paintShell(t)
		t = t or Creator.GetTheme()
		local shellBg, headBg = computePalette(t, InSection)
		TableShell.BackgroundColor3 = shellBg
		HeaderRow.BackgroundColor3 = headBg
		HeaderRow.BackgroundTransparency = TitleBar and 0.45 or 0
		if TitleBar then
			TitleBar.BackgroundColor3 = headBg
			TitleBar.BackgroundTransparency = 0
		end
	end

	local function buildHeaderCells()
		for _, ch in ipairs(HeaderRow:GetChildren()) do
			if ch:IsA("TextLabel") then
				ch:Destroy()
			end
		end
		local xScale = 0
		for i, col in ipairs(Columns) do
			local padRight = (i < #Columns) and 6 or 0
			local hLbl = New("TextLabel", {
				Name = "ColH_" .. i,
				Text = col.Title,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 11,
				TextXAlignment = col.Align,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromScale(xScale, 0),
				Size = UDim2.new(col.Scale, -padRight, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 5,
				Parent = HeaderRow,
				ThemeTag = { TextColor3 = "Faint" },
			})
			Creator.OverflowHint(hLbl, hLbl)
			xScale += col.Scale
		end
	end

	local function paintRowEntry(entry, idx, t)
		t = t or Creator.GetTheme()
		local shellBg, _, stripeBg, hoverBg = computePalette(t, InSection)
		local isStriped = Striped and (idx % 2 == 0)
		local ground = entry._Hovering and hoverBg or (isStriped and stripeBg or shellBg)

		if entry.HoverBg then
			if entry._Hovering then
				entry.HoverBg.BackgroundColor3 = hoverBg
				entry.HoverBg.BackgroundTransparency = 0.35
			elseif isStriped then
				entry.HoverBg.BackgroundColor3 = stripeBg
				entry.HoverBg.BackgroundTransparency = 0
			else
				entry.HoverBg.BackgroundTransparency = 1
			end
		end

		if entry.Line then
			entry.Line.BackgroundColor3 = t.Line
			entry.Line.BackgroundTransparency = 0.65
			entry.Line.Visible = (idx > 1) and (not entry._Hovering)
		end

		local rowMeta = cellStyleMeta[idx]
		for cIdx, cell in ipairs(entry.Cells) do
			local meta = rowMeta and rowMeta[cIdx]
			local rawCol = meta and meta.color or nil
			if meta and meta.badge and cell.Badge then
				local pillCol = rawCol or t.SubText
				local txtCol = readableColor(pillCol, ground:Lerp(pillCol, 0.16), t.Dark, 4.5)
				cell.Label.Visible = false
				if cell.Dot then cell.Dot.Visible = false end
				cell.Badge.Visible = true
				cell.Badge.BackgroundColor3 = pillCol
				cell.Badge.BackgroundTransparency = t.Dark and 0.86 or 0.88
				if cell.BadgeStroke then
					cell.BadgeStroke.Color = pillCol
					cell.BadgeStroke.Transparency = t.Dark and 0.72 or 0.74
				end
				cell.BadgeLabel.TextColor3 = txtCol
			elseif meta and meta.dot and cell.Dot then
				local dotCol = rawCol or t.SubText
				if cell.Badge then cell.Badge.Visible = false end
				cell.Dot.Visible = true
				cell.Dot.BackgroundColor3 = dotCol
				cell.Label.Visible = true
				cell.Label.TextColor3 = rawCol and readableColor(rawCol, ground, t.Dark, 4.3) or t.Text
			else
				if cell.Badge then cell.Badge.Visible = false end
				if cell.Dot then cell.Dot.Visible = false end
				cell.Label.Visible = true
				if rawCol then
					cell.Label.TextColor3 = readableColor(rawCol, ground, t.Dark, 4.3)
				else
					cell.Label.TextColor3 = (cIdx == 1) and t.Text or t.SubText:Lerp(t.Text, 0.45)
				end
			end
		end
	end

	local function ensureRowEntry(idx)
		local entry = rowPool[idx]
		if entry and #entry.Cells == #Columns then
			return entry
		end
		if entry and entry.Frame then
			entry.Frame:Destroy()
		end

		local line = New("Frame", {
			Name = "Sep",
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -24, 0, 1),
			BackgroundTransparency = 0.65,
			BorderSizePixel = 0,
			Visible = idx > 1,
			ZIndex = 5,
		})

		-- Rounded inset highlight plate for hover (and subtle optional stripe)
		local hoverBg = New("Frame", {
			Name = "RowPlate",
			Position = UDim2.fromOffset(6, 2),
			Size = UDim2.new(1, -12, 1, -4),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, {
			Creator.Corner(6),
		})

		local cellHolder = New("Frame", {
			Name = "Cells",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, {
			Creator.Pad(0, 12, 0, 12),
		})

		local cells = {}
		local xScale = 0
		for cIdx, col in ipairs(Columns) do
			local padRight = (cIdx < #Columns) and 6 or 0
			local slot = New("Frame", {
				Name = "S_" .. cIdx,
				Position = UDim2.fromScale(xScale, 0),
				Size = UDim2.new(col.Scale, -padRight, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = cellHolder,
			})

			local cLbl = New("TextLabel", {
				Name = "Lbl",
				Text = "",
				RichText = true,
				FontFace = col.Mono and Creator.Mono(Enum.FontWeight.Regular) or Creator.Font(Enum.FontWeight.Regular),
				TextSize = 12,
				TextXAlignment = col.Align,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 7,
				Parent = slot,
			})
			Creator.OverflowHint(cLbl, cLbl)

			local anchorX = ANCHOR_X_MAP[col.Align] or 0
			local badgeLbl = New("TextLabel", {
				Name = "Txt",
				Text = "",
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				TextYAlignment = Enum.TextYAlignment.Center,
				BackgroundTransparency = 1,
				ZIndex = 8,
			})
			local badgeStroke = Creator.Stroke(nil, 0.72, 1, "inner")
			local badge = New("Frame", {
				Name = "Pill",
				AnchorPoint = Vector2.new(anchorX, 0.5),
				Position = UDim2.new(anchorX, 0, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 20),
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 7,
				Parent = slot,
			}, {
				Creator.Round(),
				badgeStroke,
				Creator.Pad(0, 8, 0, 8),
				badgeLbl,
			})

			local dot = New("Frame", {
				Name = "Dot",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 0, 0.5, 0),
				Size = UDim2.fromOffset(6, 6),
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 7,
				Parent = slot,
			}, {
				Creator.Round(),
			})

			cells[cIdx] = {
				Slot = slot,
				Label = cLbl,
				Badge = badge,
				BadgeLabel = badgeLbl,
				BadgeStroke = badgeStroke,
				Dot = dot,
				Align = col.Align,
			}
			xScale += col.Scale
		end

		local rowFrame = New("Frame", {
			Name = "Row_" .. idx,
			Size = UDim2.new(1, 0, 0, RowHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = idx,
			Visible = false,
			ZIndex = 4,
			Parent = BodyScroll,
		}, {
			line,
			hoverBg,
			cellHolder,
		})

		entry = {
			Frame = rowFrame,
			Line = line,
			HoverBg = hoverBg,
			Cells = cells,
			_Hovering = false,
		}

		rowFrame.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			entry._Hovering = true
			local t = Creator.GetTheme()
			if entry.Line then
				entry.Line.Visible = false
			end
			Motion.spring(hoverBg, { BackgroundColor3 = t.Hover, BackgroundTransparency = 0.35 }, 9, 1)
		end)
		rowFrame.MouseLeave:Connect(function()
			entry._Hovering = false
			local t = Creator.GetTheme()
			local _, _, stripeBg = computePalette(t, InSection)
			if entry.Line and idx > 1 then
				entry.Line.Visible = true
			end
			if Striped and (idx % 2 == 0) then
				Motion.spring(hoverBg, { BackgroundColor3 = stripeBg, BackgroundTransparency = 0 }, 7, 1)
			else
				Motion.spring(hoverBg, { BackgroundTransparency = 1 }, 7, 1)
			end
		end)

		rowPool[idx] = entry
		return entry
	end

	local function renderRows(force)
		local fp = buildFingerprint(Columns, Rows)
		if not force and fp == lastFingerprint then
			return
		end
		lastFingerprint = fp

		local t = Creator.GetTheme()
		local count = #Rows
		EmptyLbl.Visible = (count == 0)
		if CountLbl then
			CountLbl.Text = tostring(count)
		end

		table.clear(cellStyleMeta)
		for idx = 1, count do
			local row = Rows[idx]
			local entry = ensureRowEntry(idx)
			entry.Frame.Visible = true
			entry.Frame.LayoutOrder = idx
			local rMeta = {}
			cellStyleMeta[idx] = rMeta
			for cIdx, col in ipairs(Columns) do
				local txt, customCol, isBold, isMono, isBadge, isDot = extractCell(row, col)
				local cell = entry.Cells[cIdx]
				cell.Label.Text = txt
				cell.BadgeLabel.Text = txt
				if isDot and not isBadge then
					local align = cell.Align
					if align == Enum.TextXAlignment.Right then
						local tw = math.max(12, math.ceil(#txt * 6.5))
						cell.Dot.AnchorPoint = Vector2.new(1, 0.5)
						cell.Dot.Position = UDim2.new(1, -(tw + 5), 0.5, 0)
						cell.Label.Position = UDim2.fromOffset(0, 0)
						cell.Label.Size = UDim2.fromScale(1, 1)
					else
						cell.Dot.AnchorPoint = Vector2.new(0, 0.5)
						cell.Dot.Position = UDim2.new(0, 0, 0.5, 0)
						cell.Label.Position = UDim2.fromOffset(12, 0)
						cell.Label.Size = UDim2.new(1, -12, 1, 0)
					end
				else
					cell.Label.Position = UDim2.fromOffset(0, 0)
					cell.Label.Size = UDim2.fromScale(1, 1)
				end

				if isMono then
					cell.Label.FontFace = Creator.Mono(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				else
					cell.Label.FontFace = Creator.Font(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				end
				rMeta[cIdx] = { color = customCol, bold = isBold, badge = isBadge, dot = isDot }
			end
			paintRowEntry(entry, idx, t)
		end

		for idx = count + 1, #rowPool do
			if rowPool[idx] and rowPool[idx].Frame then
				rowPool[idx].Frame.Visible = false
			end
		end

		local naturalH = ((count == 0) and 42 or (count * RowHeight)) + 7
		local needScroll = (MaxHeight > 0 and naturalH > MaxHeight)
		BodyScroll.Size = UDim2.new(1, 0, 0, needScroll and MaxHeight or naturalH)
		BodyScroll.ScrollingEnabled = needScroll
		BodyScroll.ScrollBarThickness = needScroll and 3 or 0
	end

	Creator.Watch(TableShell, function(t)
		paintShell(t)
		for idx = 1, #Rows do
			local entry = rowPool[idx]
			if entry and entry.Frame and entry.Frame.Visible then
				paintRowEntry(entry, idx, t)
			end
		end
	end)

	local TableObj = {
		Type = "Table",
		Frame = RootFrame,
		Columns = Columns,
		Rows = Rows,
	}

	function TableObj:SetColumns(newCols)
		Columns = normalizeColumns(newCols)
		TableObj.Columns = Columns
		for _, entry in ipairs(rowPool) do
			if entry and entry.Frame then
				entry.Frame:Destroy()
			end
		end
		table.clear(rowPool)
		buildHeaderCells()
		renderRows(true)
	end

	function TableObj:SetRows(newRows)
		Rows = {}
		if type(newRows) == "table" then
			local limit = (MaxRows > 0) and math.min(#newRows, MaxRows) or #newRows
			for i = 1, limit do
				Rows[i] = newRows[i]
			end
		end
		TableObj.Rows = Rows
		renderRows(false)
	end

	function TableObj:AddRow(row, prepend)
		if type(row) ~= "table" then
			return
		end
		if prepend then
			table.insert(Rows, 1, row)
			if MaxRows > 0 and #Rows > MaxRows then
				table.remove(Rows)
			end
		else
			table.insert(Rows, row)
			if MaxRows > 0 and #Rows > MaxRows then
				table.remove(Rows, 1)
			end
		end
		TableObj.Rows = Rows
		renderRows(true)
	end

	function TableObj:Clear()
		table.clear(Rows)
		renderRows(true)
	end

	function TableObj:SetEmptyText(text)
		EmptyText = tostring(text or "No data yet")
		EmptyLbl.Text = EmptyText
	end

	function TableObj:SetTitle(text)
		if HeaderTitleLbl then
			HeaderTitleLbl.Text = tostring(text or "")
		end
	end

	function TableObj:Destroy()
		if RootFrame then
			RootFrame:Destroy()
		end
		if Idx and Library and Library.Options then
			Library.Options[Idx] = nil
		end
	end

	Creator.AttachOrderMethods(TableObj, RootFrame)

	paintShell(Creator.GetTheme())
	buildHeaderCells()
	TableObj:SetRows(Config.Rows or {})

	if Idx and Library and Library.Options then
		Library.Options[Idx] = TableObj
	end

	return TableObj
end

return Element
