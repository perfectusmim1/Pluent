-- Native Matte Data Table element (`AddTable`, Pluent v2.1):
--   - Seamless Pluent surface harmony (single unified tonal ground, zero harsh zebra stripes).
--   - Integrated optional title header bar with subtle item-count pill.
--   - Quiet column labels with tactile click-to-sort headers (custom `SortOrder`, `SortKey`, `SortValue`,
--     `SortCompare`, and smart numeric/suffix/natural auto-sorting with rotating Lucide chevron).
--   - Optional cell `Badge = true` (soft tinted pill) and `Dot = true` (status indicator dot).
--   - Optional `Mono = true` columns for crisp tabular numeric alignment (`Creator.Mono`).
--   - Pooled row reuse + dirty-fingerprint skip so 1 Hz live updates allocate zero GC churn.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)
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

local H_ALIGN_MAP = {
	[Enum.TextXAlignment.Left] = Enum.HorizontalAlignment.Left,
	[Enum.TextXAlignment.Center] = Enum.HorizontalAlignment.Center,
	[Enum.TextXAlignment.Right] = Enum.HorizontalAlignment.Right,
}

local ANCHOR_X_MAP = {
	[Enum.TextXAlignment.Left] = 0,
	[Enum.TextXAlignment.Center] = 0.5,
	[Enum.TextXAlignment.Right] = 1,
}

local SUFFIX_MULT = {
	[""] = 1,
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
	oc = 1e27,
	no = 1e30,
	dc = 1e33,
	ud = 1e36,
	dd = 1e39,
	td = 1e42,
}

local function trimStr(s)
	return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripRichText(s)
	return trimStr((tostring(s or ""):gsub("<[^>]+>", "")))
end

local function isEmptySortText(s)
	if s == "" or s == "-" or s == "—" or s == "–" then
		return true
	end
	local low = string.lower(s)
	return low == "none" or low == "n/a" or low == "nil"
end

local function parseSmartNumber(txt)
	local s = stripRichText(txt)
	if isEmptySortText(s) then
		return nil
	end
	local clean = s:gsub(",", "")
	-- Handle "1 in 250K" / "1/250K" odds format
	local denom = clean:match("^1%s*[iI][nN]%s*(.+)$") or clean:match("^1%s*/%s*(.+)$")
	if denom then
		clean = trimStr(denom)
	end
	-- Strip leading currency / star / hash / tilde symbols
	clean = clean:gsub("^[%$€£¥★☆~]+%s*", "")
	-- Strip trailing "/s", "/m", "/h", "%", "x"
	clean = clean:gsub("%s*/[sSmMhH]$", "")
	clean = clean:gsub("[%%xX]$", "")
	clean = trimStr(clean)

	local numPart, sufPart = clean:match("^([%+%-]?%d+%.?%d*)%s*([A-Za-z]*)$")
	if not numPart then
		numPart, sufPart = clean:match("^([%+%-]?%.%d+)%s*([A-Za-z]*)$")
	end
	if not numPart then
		return nil
	end
	local n = tonumber(numPart)
	if not n then
		return nil
	end
	local mult = SUFFIX_MULT[string.lower(sufPart or "")]
	if not mult then
		return nil
	end
	return n * mult
end

local function naturalLower(txt)
	local s = string.lower(stripRichText(txt))
	return (s:gsub("%d+", function(d)
		if #d <= 12 then
			return string.format("%012d", tonumber(d) or 0)
		end
		return d
	end))
end

local function buildSortRankMap(rawOrder, highFirst)
	if type(rawOrder) ~= "table" then
		return nil
	end
	local map = {}
	local count = 0
	local n = #rawOrder
	if n > 0 and rawOrder[1] ~= nil then
		for i = 1, n do
			local item = rawOrder[i]
			if item ~= nil then
				local key = trimStr(item)
				local rank = highFirst and (n - i + 1) or i
				map[key] = rank
				map[string.lower(key)] = rank
				count += 1
			end
		end
	else
		for k, v in pairs(rawOrder) do
			local num = tonumber(v)
			if num ~= nil then
				local key = trimStr(k)
				map[key] = num
				map[string.lower(key)] = num
				count += 1
			end
		end
	end
	return count > 0 and map or nil
end

local function normalizeSortDir(dir)
	if type(dir) ~= "string" then
		return nil
	end
	local d = string.lower(dir)
	if d == "asc" or d == "ascending" or d == "up" then
		return "asc"
	elseif d == "desc" or d == "descending" or d == "down" then
		return "desc"
	end
	return nil
end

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

local function normalizeColumns(rawCols, defaultSortable)
	local cols = {}
	local canSortDefault = (defaultSortable ~= false)
	if type(rawCols) ~= "table" or #rawCols == 0 then
		return { {
			Key = 1,
			Index = 1,
			Title = "Value",
			Weight = 1,
			Scale = 1,
			Align = Enum.TextXAlignment.Left,
			Mono = false,
			Badge = false,
			Dot = false,
			Sortable = canSortDefault,
			SortType = "auto",
		} }
	end
	local totalW = 0
	for i, c in ipairs(rawCols) do
		if type(c) == "table" then
			local w = tonumber(c.Width or c.Weight) or 1
			if w <= 0 then
				w = 1
			end
			totalW += w
			local rankMap = buildSortRankMap(c.SortOrder or c.SortRank, c.SortOrderHighFirst == true or c.HighestFirst == true)
			local sortValueFn = type(c.SortValue) == "function" and c.SortValue or (type(c.SortBy) == "function" and c.SortBy or nil)
			local sortKey = c.SortKey
			if sortKey == nil and type(c.SortBy) == "string" then
				sortKey = c.SortBy
			end
			local sortCompare = type(c.SortCompare) == "function" and c.SortCompare or nil
			local hasExplicitSortCfg = (rankMap ~= nil) or (sortValueFn ~= nil) or (sortKey ~= nil) or (sortCompare ~= nil) or (c.SortDir ~= nil) or (c.DefaultDir ~= nil)
			local colSortable
			if c.Sortable ~= nil then
				colSortable = c.Sortable == true
			elseif hasExplicitSortCfg then
				colSortable = true
			else
				colSortable = canSortDefault
			end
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
				Sortable = colSortable,
				SortRankMap = rankMap,
				SortKey = sortKey,
				SortValue = sortValueFn,
				SortCompare = sortCompare,
				SortType = type(c.SortType) == "string" and string.lower(c.SortType) or "auto",
				DefaultDir = normalizeSortDir(c.SortDir or c.DefaultDir),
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
				Sortable = canSortDefault,
				SortType = "auto",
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
			isDot,
			raw
	end
	if raw == nil then
		return "—", col.Color, false, col.Mono, col.Badge == true, col.Dot == true, nil
	end
	return tostring(raw), col.Color, false, col.Mono, col.Badge == true, col.Dot == true, raw
end

local function resolveSortValue(row, col)
	local txt, _, _, _, _, _, raw = extractCell(row, col)
	local plain = stripRichText(txt)

	-- 1. Custom SortValue / SortBy extractor function
	if col.SortValue then
		local ok, v = pcall(col.SortValue, row, raw, plain)
		if ok then
			if type(v) == "number" then
				return v, true
			elseif type(v) == "string" and not isEmptySortText(v) then
				return naturalLower(v), false
			end
			return nil, false
		end
	end

	-- 2. Row-level SortKey field
	if col.SortKey ~= nil and type(row) == "table" and row[col.SortKey] ~= nil then
		local v = row[col.SortKey]
		if type(v) == "number" then
			return v, true
		elseif type(v) == "boolean" then
			return v and 1 or 0, true
		elseif type(v) == "string" and not isEmptySortText(v) then
			return naturalLower(v), false
		end
		return nil, false
	end

	-- 3. Cell-level explicit SortValue / Sort / Rank
	if type(raw) == "table" then
		local sv = raw.SortValue
		if sv == nil then sv = raw.Sort end
		if sv == nil then sv = raw.Rank end
		if sv ~= nil then
			if type(sv) == "number" then
				return sv, true
			elseif type(sv) == "boolean" then
				return sv and 1 or 0, true
			elseif type(sv) == "string" and not isEmptySortText(sv) then
				return naturalLower(sv), false
			end
			return nil, false
		end
	end

	-- 4. Column custom SortOrder / SortRank lookup
	if col.SortRankMap then
		if isEmptySortText(plain) then
			return nil, false
		end
		local rank = col.SortRankMap[plain]
		if rank == nil then
			rank = col.SortRankMap[string.lower(plain)]
		end
		if rank ~= nil then
			return rank, true
		end
		return nil, false
	end

	-- 5. Type-specific / Auto smart parsing
	if col.SortType == "number" then
		if type(raw) == "number" then
			return raw, true
		end
		local n = parseSmartNumber(plain)
		if n ~= nil then
			return n, true
		end
		return nil, false
	elseif col.SortType == "string" then
		if isEmptySortText(plain) then
			return nil, false
		end
		return naturalLower(plain), false
	end

	if type(raw) == "number" then
		return raw, true
	end
	if isEmptySortText(plain) then
		return nil, false
	end
	local smartNum = parseSmartNumber(plain)
	if smartNum ~= nil then
		return smartNum, true
	end
	return naturalLower(plain), false
end

local function inferDefaultDir(col, rows)
	if col.DefaultDir then
		return col.DefaultDir
	end
	if col.SortRankMap or col.Mono or col.SortType == "number" then
		return "desc"
	end
	if type(rows) == "table" and #rows > 0 then
		local numCount, strCount = 0, 0
		local lim = math.min(#rows, 24)
		for i = 1, lim do
			local v, isNum = resolveSortValue(rows[i], col)
			if v ~= nil then
				if isNum then
					numCount += 1
				else
					strCount += 1
				end
			end
		end
		if numCount > 0 and numCount >= strCount then
			return "desc"
		end
	end
	return "asc"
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

local function sortRows(rawRows, col, dir)
	local n = #rawRows
	if n <= 1 or not col or not dir then
		local copy = table.create(n)
		for i = 1, n do
			copy[i] = rawRows[i]
		end
		return copy
	end
	local isDesc = (dir == "desc")
	local items = table.create(n)
	if col.SortCompare then
		for i = 1, n do
			items[i] = { row = rawRows[i], idx = i }
		end
		table.sort(items, function(a, b)
			local okAB, ab = pcall(col.SortCompare, a.row, b.row)
			local okBA, ba = pcall(col.SortCompare, b.row, a.row)
			if not okAB or not okBA then
				return a.idx < b.idx
			end
			if ab == ba then
				return a.idx < b.idx
			end
			return isDesc and ba or ab
		end)
	else
		for i = 1, n do
			local r = rawRows[i]
			local val, isNum = resolveSortValue(r, col)
			items[i] = { row = r, val = val, isNum = isNum, idx = i }
		end
		table.sort(items, function(a, b)
			local va, vb = a.val, b.val
			if va == nil and vb == nil then
				return a.idx < b.idx
			elseif va == nil then
				return false
			elseif vb == nil then
				return true
			end
			if a.isNum ~= b.isNum then
				return a.isNum
			end
			if va == vb then
				return a.idx < b.idx
			end
			if isDesc then
				return va > vb
			end
			return va < vb
		end)
	end
	local out = table.create(n)
	for i = 1, n do
		out[i] = items[i].row
	end
	return out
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
	local DefaultSortable = Config.Sortable ~= false
	local AllowClearSort = Config.AllowClearSort ~= false
	local OnSortCallback = type(Config.OnSort) == "function" and Config.OnSort or nil

	local Columns = normalizeColumns(Config.Columns, DefaultSortable)
	local RawRows = {}
	local Rows = {}
	local sortColKey = nil
	local sortDir = nil
	local lastFingerprint = nil

	if type(Config.DefaultSort) == "table" then
		sortColKey = Config.DefaultSort.Key or Config.DefaultSort.Column or Config.DefaultSort[1]
		sortDir = normalizeSortDir(Config.DefaultSort.Direction or Config.DefaultSort.Dir or Config.DefaultSort[2])
	elseif type(Config.DefaultSort) == "string" and Config.DefaultSort ~= "" then
		sortColKey = Config.DefaultSort
	end

	local HeaderTitleLbl = nil
	local CountPill = nil
	local CountLbl = nil
	local TitleBar = nil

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
			Size = UDim2.new(1, -46, 1, 0),
			Position = UDim2.fromOffset(8, 0),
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
				Position = UDim2.new(1, -6, 0.5, 0),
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
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 1,
			ZIndex = 4,
		}, {
			HeaderTitleLbl,
			CountPill,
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

	-- Concentric inner corner radius: Shell(10px) - Pad(4px) = 6px
	local HeaderRow = New("Frame", {
		Name = "HeaderRow",
		Size = UDim2.new(1, 0, 0, 28),
		BorderSizePixel = 0,
		Visible = ShowHeader,
		LayoutOrder = 2,
		ZIndex = 4,
	}, {
		Creator.Corner(6),
		Creator.Pad(0, 10, 0, 10),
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
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
	}, {
		BodyList,
		Creator.Pad(2, 0, 2, 0),
		EmptyLbl,
	})

	local ShellStroke = Creator.Stroke("Line", 0.28, 1, "inner")
	local innerChildren = {
		Creator.List("y", 3),
	}
	if TitleBar then
		table.insert(innerChildren, TitleBar)
	end
	table.insert(innerChildren, HeaderRow)
	table.insert(innerChildren, BodyScroll)

	local InnerContent = New("Frame", {
		Name = "InnerContent",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, innerChildren)

	local TableShell = New("Frame", {
		Name = "TableShell",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		ZIndex = 4,
	}, {
		Creator.Corner(10),
		ShellStroke,
		Creator.Pad(4, 4, 4, 4),
		InnerContent,
	})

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
	local headerEntries = {}
	local cellStyleMeta = {} -- [rowIdx][colIdx] = { color, bold, badge, dot }

	local function findColumn(keyOrIdx)
		if keyOrIdx == nil then
			return nil
		end
		for _, col in ipairs(Columns) do
			if col.Key == keyOrIdx or col.Index == keyOrIdx then
				return col
			end
		end
		return nil
	end

	local function paintShell(t)
		t = t or Creator.GetTheme()
		local shellBg, headBg = computePalette(t, InSection)
		TableShell.BackgroundColor3 = shellBg
		HeaderRow.BackgroundColor3 = headBg
		HeaderRow.BackgroundTransparency = 0
	end

	local function paintHeaderEntry(entry, t, animate)
		t = t or Creator.GetTheme()
		local col = entry.Col
		local isActive = (sortColKey ~= nil and col.Key == sortColKey and sortDir ~= nil)
		local isHover = entry._Hovering == true

		if entry.Label then
			local targetColor
			if isActive then
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
				targetColor = isHover and t.AccentText:Lerp(t.Text, 0.28) or t.AccentText
			elseif isHover then
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.Medium)
				targetColor = t.Text
			else
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.Medium)
				targetColor = t.Faint
			end
			if animate then
				Motion.spring(entry.Label, { TextColor3 = targetColor }, 10, 1)
			else
				entry.Label.TextColor3 = targetColor
			end
		end

		if entry.IconSocket and entry.Chevron then
			if isActive then
				entry.IconSocket.Visible = true
				local iconColor = isHover and t.AccentText:Lerp(t.Text, 0.28) or t.AccentText
				local targetRot = (sortDir == "asc") and 180 or 0
				if animate then
					Motion.spring(entry.Chevron, { ImageColor3 = iconColor, Rotation = targetRot, ImageTransparency = 0 }, 7, 0.86)
				else
					entry.Chevron.ImageColor3 = iconColor
					entry.Chevron.Rotation = targetRot
					entry.Chevron.ImageTransparency = 0
				end
			elseif isHover then
				entry.IconSocket.Visible = true
				local previewDir = inferDefaultDir(col, RawRows)
				local targetRot = (previewDir == "asc") and 180 or 0
				if animate then
					Motion.spring(entry.Chevron, { ImageColor3 = t.SubText, Rotation = targetRot, ImageTransparency = 0.32 }, 9, 1)
				else
					entry.Chevron.ImageColor3 = t.SubText
					entry.Chevron.Rotation = targetRot
					entry.Chevron.ImageTransparency = 0.32
				end
			else
				entry.IconSocket.Visible = false
				entry.Chevron.ImageTransparency = 1
			end
		end
	end

	local function paintAllHeaders(t, animate)
		t = t or Creator.GetTheme()
		for _, entry in ipairs(headerEntries) do
			paintHeaderEntry(entry, t, animate)
		end
	end

	local renderRows
	local rebuildDisplayRows

	local function cycleSortColumn(col)
		if not col or not col.Sortable then
			return
		end
		local defDir = inferDefaultDir(col, RawRows)
		local oppDir = (defDir == "desc") and "asc" or "desc"
		if sortColKey ~= col.Key or sortDir == nil then
			sortColKey = col.Key
			sortDir = defDir
		elseif sortDir == defDir then
			sortDir = oppDir
		elseif AllowClearSort then
			sortColKey = nil
			sortDir = nil
		else
			sortDir = defDir
		end
		paintAllHeaders(Creator.GetTheme(), true)
		rebuildDisplayRows()
		renderRows(true)
		BodyScroll.CanvasPosition = Vector2.new(0, 0)
		if OnSortCallback then
			pcall(OnSortCallback, sortColKey, sortDir)
		end
	end

	local function buildHeaderCells()
		for _, ch in ipairs(HeaderRow:GetChildren()) do
			if ch:IsA("TextLabel") or ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		table.clear(headerEntries)
		local xScale = 0
		local t = Creator.GetTheme()
		for i, col in ipairs(Columns) do
			local padRight = (i < #Columns) and 6 or 0
			if col.Sortable then
				local hBtn = New("TextButton", {
					Name = "ColH_" .. i,
					Text = "",
					AutoButtonColor = false,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					Position = UDim2.fromScale(xScale, 0),
					Size = UDim2.new(col.Scale, -padRight, 1, 0),
					ZIndex = 5,
					Parent = HeaderRow,
				})

				local hLbl = New("TextLabel", {
					Name = "Title",
					Text = col.Title,
					FontFace = Creator.Font(Enum.FontWeight.Medium),
					TextSize = 11,
					TextXAlignment = col.Align,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					BackgroundTransparency = 1,
					LayoutOrder = 1,
					ZIndex = 7,
				})
				pcall(function()
					local fx = Instance.new("UIFlexItem")
					fx.FlexMode = Enum.UIFlexMode.Shrink
					fx.Parent = hLbl
				end)
				Creator.OverflowHint(hLbl, hBtn)

				local chevron = Icons.Image({
					Icon = "chevron-down",
					Size = UDim2.fromOffset(11, 11),
				}).IconFrame
				chevron.AnchorPoint = Vector2.new(0.5, 0.5)
				chevron.Position = UDim2.fromScale(0.5, 0.5)
				chevron.ImageTransparency = 1
				chevron.ZIndex = 8

				local iconSocket = New("Frame", {
					Name = "SortIconSocket",
					Size = UDim2.fromOffset(11, 11),
					BackgroundTransparency = 1,
					Visible = false,
					LayoutOrder = (col.Align == Enum.TextXAlignment.Right) and 0 or 2,
					ZIndex = 7,
				}, {
					chevron,
				})

				local innerLayout = New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = H_ALIGN_MAP[col.Align] or Enum.HorizontalAlignment.Left,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 3),
				})

				New("Frame", {
					Name = "Content",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 6,
					Parent = hBtn,
				}, {
					innerLayout,
					hLbl,
					iconSocket,
				})

				local entry = {
					Col = col,
					Button = hBtn,
					Label = hLbl,
					IconSocket = iconSocket,
					Chevron = chevron,
					_Hovering = false,
				}

				hBtn.MouseEnter:Connect(function()
					if not Creator.CanHover() then
						return
					end
					entry._Hovering = true
					paintHeaderEntry(entry, Creator.GetTheme(), true)
				end)
				hBtn.MouseLeave:Connect(function()
					entry._Hovering = false
					paintHeaderEntry(entry, Creator.GetTheme(), true)
				end)
				hBtn.MouseButton1Click:Connect(function()
					cycleSortColumn(col)
				end)

				table.insert(headerEntries, entry)
				paintHeaderEntry(entry, t, false)
			else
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
				table.insert(headerEntries, { Col = col, Label = hLbl })
			end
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
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundTransparency = 0.65,
			BorderSizePixel = 0,
			Visible = idx > 1,
			ZIndex = 5,
		})

		-- Rounded concentric highlight plate for hover (6px radius matches HeaderRow)
		local hoverBg = New("Frame", {
			Name = "RowPlate",
			Position = UDim2.fromOffset(0, 1),
			Size = UDim2.new(1, 0, 1, -2),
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
			Creator.Pad(0, 10, 0, 10),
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

	renderRows = function(force)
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
		paintAllHeaders(t, false)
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

	rebuildDisplayRows = function()
		local col = findColumn(sortColKey)
		if col and col.Sortable then
			if sortDir == nil then
				sortDir = inferDefaultDir(col, RawRows)
			end
			Rows = sortRows(RawRows, col, sortDir)
		else
			sortColKey = nil
			sortDir = nil
			Rows = sortRows(RawRows, nil, nil)
		end
		TableObj.Rows = Rows
	end

	function TableObj:Sort(colKey, direction)
		if colKey == nil then
			sortColKey = nil
			sortDir = nil
		else
			local col = findColumn(colKey)
			if not col or not col.Sortable then
				return
			end
			sortColKey = col.Key
			sortDir = normalizeSortDir(direction) or inferDefaultDir(col, RawRows)
		end
		paintAllHeaders(Creator.GetTheme(), true)
		rebuildDisplayRows()
		renderRows(true)
		BodyScroll.CanvasPosition = Vector2.new(0, 0)
		if OnSortCallback then
			pcall(OnSortCallback, sortColKey, sortDir)
		end
	end

	function TableObj:ClearSort()
		TableObj:Sort(nil, nil)
	end

	function TableObj:GetSort()
		return sortColKey, sortDir
	end

	function TableObj:SetColumns(newCols)
		Columns = normalizeColumns(newCols, DefaultSortable)
		TableObj.Columns = Columns
		if sortColKey ~= nil then
			local col = findColumn(sortColKey)
			if not col or not col.Sortable then
				sortColKey = nil
				sortDir = nil
			end
		end
		for _, entry in ipairs(rowPool) do
			if entry and entry.Frame then
				entry.Frame:Destroy()
			end
		end
		table.clear(rowPool)
		buildHeaderCells()
		rebuildDisplayRows()
		renderRows(true)
	end

	function TableObj:SetRows(newRows)
		RawRows = {}
		if type(newRows) == "table" then
			local limit = (MaxRows > 0) and math.min(#newRows, MaxRows) or #newRows
			for i = 1, limit do
				RawRows[i] = newRows[i]
			end
		end
		rebuildDisplayRows()
		paintAllHeaders(Creator.GetTheme(), false)
		renderRows(false)
	end

	function TableObj:AddRow(row, prepend)
		if type(row) ~= "table" then
			return
		end
		if prepend then
			table.insert(RawRows, 1, row)
			if MaxRows > 0 and #RawRows > MaxRows then
				table.remove(RawRows)
			end
		else
			table.insert(RawRows, row)
			if MaxRows > 0 and #RawRows > MaxRows then
				table.remove(RawRows, 1)
			end
		end
		rebuildDisplayRows()
		renderRows(true)
	end

	function TableObj:Clear()
		table.clear(RawRows)
		table.clear(Rows)
		TableObj.Rows = Rows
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
