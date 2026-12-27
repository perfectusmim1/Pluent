-- Compact matte Data Table element (`AddTable`, Pluent v2.1):
--   - Clean multi-column header + striped/hairline rows inside a solid $Recessed matte frame.
--   - Zero mid-word wrapping (TextTruncate.AtEnd + OverflowHint tooltip on truncated cells).
--   - Pooled row reuse + dirty-fingerprint skip so 1 Hz live HUD updates allocate zero GC churn.
--   - Automatic vertical scrolling when `MaxHeight` is reached; clean centered `EmptyText` state.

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

local function readableCellColor(col, ground, isDark)
	if not col then
		return nil
	end
	if Themes.Contrast(col, ground) >= 4.2 then
		return col
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = col:Lerp(target, step / 12)
		if Themes.Contrast(cand, ground) >= 4.3 then
			return cand
		end
	end
	return col:Lerp(target, 0.5)
end

local function normalizeColumns(rawCols)
	local cols = {}
	if type(rawCols) ~= "table" or #rawCols == 0 then
		return { { Key = 1, Title = "Value", Weight = 1, Align = Enum.TextXAlignment.Left, Mono = false } }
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
		return tostring(raw.Text ~= nil and raw.Text or (raw.Value ~= nil and raw.Value or "")),
			Creator.ResolveColor(raw.Color or raw.TextColor) or col.Color,
			raw.Bold == true,
			raw.Mono == true or col.Mono
	end
	if raw == nil then
		return "-", col.Color, false, col.Mono
	end
	return tostring(raw), col.Color, false, col.Mono
end

local function buildFingerprint(cols, rows)
	local parts = { tostring(#cols), ":", tostring(#rows) }
	for _, r in ipairs(rows) do
		table.insert(parts, "\n")
		for _, c in ipairs(cols) do
			local txt, col, bold = extractCell(r, c)
			table.insert(parts, txt)
			table.insert(parts, "|")
			if col then
				table.insert(parts, col:ToHex())
			end
			if bold then
				table.insert(parts, "B")
			end
			table.insert(parts, ";")
		end
	end
	return table.concat(parts)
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
	local RowHeight = math.max(24, tonumber(Config.RowHeight) or 28)
	local MaxHeight = tonumber(Config.MaxHeight) or 196
	local Striped = Config.Striped ~= false
	local ShowHeader = Config.ShowHeader ~= false
	local MaxRows = tonumber(Config.MaxRows) or 0

	local Columns = normalizeColumns(Config.Columns)
	local Rows = {}
	local lastFingerprint = nil

	local HeaderTitleLbl = nil
	if TitleText and TitleText ~= "" then
		HeaderTitleLbl = New("TextLabel", {
			Name = "TableTitle",
			Text = tostring(TitleText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(HeaderTitleLbl, "TextColor3", ExplicitTitleColor, "Text")
		end
	end

	local DescLbl = nil
	if DescText and DescText ~= "" then
		DescLbl = New("TextLabel", {
			Name = "TableDesc",
			Text = tostring(DescText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			TextSize = 13,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = { TextColor3 = "SubText" },
		})
	end

	local HeaderRow = New("Frame", {
		Name = "HeaderRow",
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 0,
		Visible = ShowHeader,
		LayoutOrder = 1,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Raised" },
	}, {
		Creator.Pad(0, 10, 0, 10),
	})

	local HeaderDivider = New("Frame", {
		Name = "HeaderDivider",
		Size = UDim2.new(1, 0, 0, 1),
		BorderSizePixel = 0,
		Visible = ShowHeader,
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Line" },
	})

	local EmptyLbl = New("TextLabel", {
		Name = "EmptyState",
		Text = EmptyText,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Visible = true,
		LayoutOrder = 1,
		ZIndex = 5,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local BodyList = Creator.List("y", 0)
	local BodyScroll = New("ScrollingFrame", {
		Name = "TableBody",
		Size = UDim2.new(1, 0, 0, 34),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.35,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ScrollingEnabled = false,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
	}, {
		BodyList,
		EmptyLbl,
	})

	local ShellStroke = Creator.Stroke("Line", 0, 1, "inner")
	local TableShell = New("Frame", {
		Name = "TableShell",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(Creator.Radius.Control),
		ShellStroke,
		Creator.List("y", 0),
		HeaderRow,
		HeaderDivider,
		BodyScroll,
	})

	local StackChildren = {
		Creator.List("y", 6),
	}
	if HeaderTitleLbl then
		table.insert(StackChildren, HeaderTitleLbl)
	end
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
	local cellStyleMeta = {} -- [rowIdx][colIdx] = { color = Color3?, bold = bool }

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
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 13,
				TextXAlignment = col.Align,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromScale(xScale, 0),
				Size = UDim2.new(col.Scale, -padRight, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 5,
				Parent = HeaderRow,
				ThemeTag = { TextColor3 = "SubText" },
			})
			Creator.OverflowHint(hLbl, hLbl)
			xScale += col.Scale
		end
	end

	local function paintRowEntry(entry, idx, t)
		t = t or Creator.GetTheme()
		local baseBg = (Striped and (idx % 2 == 0)) and t.Panel or t.Recessed
		entry.Frame.BackgroundColor3 = entry._Hovering and t.Hover or baseBg
		entry.Frame.BackgroundTransparency = 0
		if entry.Line then
			entry.Line.BackgroundColor3 = t.Line
			entry.Line.Visible = idx > 1
		end
		local rowMeta = cellStyleMeta[idx]
		for cIdx, lbl in ipairs(entry.Cells) do
			local meta = rowMeta and rowMeta[cIdx]
			if meta and meta.color then
				lbl.TextColor3 = readableCellColor(meta.color, entry.Frame.BackgroundColor3, t.Dark)
			else
				lbl.TextColor3 = t.Text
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
			Size = UDim2.new(1, 0, 0, 1),
			BorderSizePixel = 0,
			Visible = idx > 1,
			ZIndex = 5,
		})

		local cellHolder = New("Frame", {
			Name = "Cells",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 5,
		}, {
			Creator.Pad(0, 10, 0, 10),
		})

		local cells = {}
		local xScale = 0
		for cIdx, col in ipairs(Columns) do
			local padRight = (cIdx < #Columns) and 6 or 0
			local cLbl = New("TextLabel", {
				Name = "C_" .. cIdx,
				Text = "",
				RichText = true,
				FontFace = col.Mono and Creator.Mono(Enum.FontWeight.Regular) or Creator.Font(Enum.FontWeight.Regular),
				TextSize = 13,
				TextXAlignment = col.Align,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromScale(xScale, 0),
				Size = UDim2.new(col.Scale, -padRight, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = cellHolder,
			})
			Creator.OverflowHint(cLbl, cLbl)
			cells[cIdx] = cLbl
			xScale += col.Scale
		end

		local rowFrame = New("Frame", {
			Name = "Row_" .. idx,
			Size = UDim2.new(1, 0, 0, RowHeight),
			BorderSizePixel = 0,
			LayoutOrder = idx,
			Visible = false,
			ZIndex = 4,
			Parent = BodyScroll,
		}, {
			line,
			cellHolder,
		})

		entry = {
			Frame = rowFrame,
			Line = line,
			Cells = cells,
			_Hovering = false,
		}

		rowFrame.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			entry._Hovering = true
			local t = Creator.GetTheme()
			Motion.spring(rowFrame, { BackgroundColor3 = t.Hover }, 9, 1)
		end)
		rowFrame.MouseLeave:Connect(function()
			entry._Hovering = false
			local t = Creator.GetTheme()
			local baseBg = (Striped and (idx % 2 == 0)) and t.Panel or t.Recessed
			Motion.spring(rowFrame, { BackgroundColor3 = baseBg }, 7, 1)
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

		table.clear(cellStyleMeta)
		for idx = 1, count do
			local row = Rows[idx]
			local entry = ensureRowEntry(idx)
			entry.Frame.Visible = true
			entry.Frame.LayoutOrder = idx
			local rMeta = {}
			cellStyleMeta[idx] = rMeta
			for cIdx, col in ipairs(Columns) do
				local txt, customCol, isBold, isMono = extractCell(row, col)
				local lbl = entry.Cells[cIdx]
				lbl.Text = txt
				if isMono then
					lbl.FontFace = Creator.Mono(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				else
					lbl.FontFace = Creator.Font(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				end
				rMeta[cIdx] = { color = customCol, bold = isBold }
			end
			paintRowEntry(entry, idx, t)
		end

		for idx = count + 1, #rowPool do
			if rowPool[idx] and rowPool[idx].Frame then
				rowPool[idx].Frame.Visible = false
			end
		end

		local naturalH = (count == 0) and 34 or (count * RowHeight)
		local needScroll = (MaxHeight > 0 and naturalH > MaxHeight)
		BodyScroll.Size = UDim2.new(1, 0, 0, needScroll and MaxHeight or naturalH)
		BodyScroll.ScrollingEnabled = needScroll
		BodyScroll.ScrollBarThickness = needScroll and 3 or 0
	end

	Creator.Watch(TableShell, function(t)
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

	buildHeaderCells()
	TableObj:SetRows(Config.Rows or {})

	if Idx and Library and Library.Options then
		Library.Options[Idx] = TableObj
	end

	return TableObj
end

return Element
