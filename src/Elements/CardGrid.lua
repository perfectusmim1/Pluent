local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)
local Overlay = require(Root.Overlay)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "CardGrid"

local RemoteImageCache = {}
local RemoteImageFailed = {}
local RemoteImageInFlight = {}

local function DisconnectAll(list)
	if not list then
		return
	end
	for i = #list, 1, -1 do
		local conn = table.remove(list, i)
		pcall(function()
			conn:Disconnect()
		end)
	end
end

local function ConnectInto(list, signal, fn)
	local conn = signal:Connect(fn)
	table.insert(list, conn)
	return conn
end

local function GetInitial(text)
	if type(text) ~= "string" or text == "" then
		return "?"
	end
	local trimmed = text:gsub("^%s+", "")
	if trimmed == "" then
		return "?"
	end
	local firstChar = string.sub(trimmed, 1, 1)
	if utf8 and utf8.offset then
		local nextOffset = utf8.offset(trimmed, 2)
		if nextOffset then
			firstChar = string.sub(trimmed, 1, nextOffset - 1)
		end
	end
	return string.upper(firstChar)
end

local function HashUrl(url)
	local h1 = 5381
	local h2 = 2166136261
	for i = 1, #url do
		local b = string.byte(url, i)
		h1 = ((h1 * 33) + b) % 4294967296
		h2 = (bit32 and bit32.bxor(h2, b) or (h2 + b))
		h2 = (h2 * 16777619) % 4294967296
	end
	return string.format("%08x%08x", h1, h2)
end

local function GetUrlExtension(url)
	local clean = url:gsub("[?#].*$", "")
	local ext = clean:match("%.([%a%d]+)$")
	if ext then
		ext = string.lower(ext)
		if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp" then
			return "." .. ext
		end
	end
	return ".png"
end

local function HttpGetRaw(url)
	if game and game.HttpGet then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			return body
		end
	end
	local ok, body = pcall(function()
		return HttpService:GetAsync(url)
	end)
	if ok and type(body) == "string" and #body > 0 then
		return body
	end
	return nil
end

local function LoadRemoteImageAsync(url, callback)
	if RemoteImageCache[url] then
		callback(RemoteImageCache[url])
		return
	end
	if RemoteImageFailed[url] then
		callback(nil)
		return
	end
	if RemoteImageInFlight[url] then
		table.insert(RemoteImageInFlight[url], callback)
		return
	end
	RemoteImageInFlight[url] = { callback }

	task.spawn(function()
		local assetId = nil
		if getcustomasset and writefile and isfile then
			local ok, result = pcall(function()
				local folder = "TluentCache"
				if makefolder and isfolder and not isfolder(folder) then
					makefolder(folder)
				end
				local filePath = folder .. "/" .. HashUrl(url) .. GetUrlExtension(url)
				if not isfile(filePath) then
					local bytes = HttpGetRaw(url)
					if not bytes then
						return nil
					end
					writefile(filePath, bytes)
				end
				return getcustomasset(filePath)
			end)
			if ok and type(result) == "string" and result ~= "" then
				assetId = result
			end
		end

		if assetId then
			RemoteImageCache[url] = assetId
		else
			RemoteImageFailed[url] = true
		end
		local waiters = RemoteImageInFlight[url]
		RemoteImageInFlight[url] = nil
		if waiters then
			for _, fn in ipairs(waiters) do
				pcall(fn, assetId)
			end
		end
	end)
end

local function GetContrastText(bgColor)
	return Creator.ContrastInk(bgColor)
end

local function GetReadableTextColor(color)
	if not color then
		return Creator.GetThemeProperty("SubText")
	end
	if Creator.IsLightTheme() and Creator.GetLuminance(color) > 0.56 then
		return Creator.BoostColor(color, 1.32, 0.50)
	end
	return color
end

local function ClassifyMedia(rawMedia)
	if rawMedia == nil or rawMedia == "" then
		return false, nil, nil, nil, false
	end
	if type(rawMedia) == "number" then
		return false, "rbxassetid://" .. tostring(rawMedia), Vector2.new(0, 0), Vector2.new(0, 0), false
	end
	if type(rawMedia) ~= "string" then
		return false, nil, nil, nil, false
	end
	if rawMedia:match("^%d+$") then
		return false, "rbxassetid://" .. rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), false
	end
	if rawMedia:match("^https?://") then
		return false, rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), true
	end
	if rawMedia:match("^rbx%w*://") then
		return false, rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), false
	end

	local ok, iconData = pcall(Icons.Icon2, rawMedia)
	if ok and iconData then
		if type(iconData) == "string" and iconData ~= "" then
			return true, iconData, Vector2.new(0, 0), Vector2.new(0, 0), false
		elseif type(iconData) == "table" and iconData[1] and iconData[1] ~= "" then
			local meta = iconData[2]
			local rSize = (meta and meta.ImageRectSize) or Vector2.new(0, 0)
			local rPos = (meta and meta.ImageRectPosition) or Vector2.new(0, 0)
			return true, iconData[1], rSize, rPos, false
		end
	end

	return false, nil, nil, nil, false
end

local function ApplyMedia(imgLabel, fallbackLabel, rawMedia, titleText, tintColor, fallbackIconColor, isAliveFn, iconPx)
	local isIcon, source, rSize, rPos, isRemote = ClassifyMedia(rawMedia)

	local function showFallback()
		imgLabel.Visible = false
		imgLabel.Image = ""
		if fallbackLabel then
			fallbackLabel.Text = GetInitial(titleText)
			fallbackLabel.TextColor3 = GetReadableTextColor(fallbackIconColor)
			fallbackLabel.Visible = true
		end
	end

	local function applyResolvedImage(assetId)
		imgLabel.Size = UDim2.new(1, -10, 1, -10)
		imgLabel.Image = assetId
		imgLabel.ImageRectSize = Vector2.new(0, 0)
		imgLabel.ImageRectOffset = Vector2.new(0, 0)
		imgLabel.ImageColor3 = tintColor or Color3.fromRGB(255, 255, 255)
		imgLabel.ScaleType = Enum.ScaleType.Fit
		imgLabel.Visible = true
		if fallbackLabel then
			fallbackLabel.Visible = false
		end
	end

	if not source then
		showFallback()
		return false
	end

	if isRemote then
		-- Synchronous cache hit check prevents fallback flash on theme switches
		if RemoteImageCache[source] then
			applyResolvedImage(RemoteImageCache[source])
			return false
		end
		if RemoteImageFailed[source] then
			showFallback()
			return false
		end
		showFallback()
		LoadRemoteImageAsync(source, function(assetId)
			if isAliveFn and not isAliveFn() then
				return
			end
			if not imgLabel or not imgLabel.Parent then
				return
			end
			if assetId then
				applyResolvedImage(assetId)
			end
		end)
		return false
	end

	imgLabel.Image = source
	imgLabel.ImageRectSize = rSize or Vector2.new(0, 0)
	imgLabel.ImageRectOffset = rPos or Vector2.new(0, 0)
	imgLabel.ScaleType = Enum.ScaleType.Fit
	if isIcon then
		local px = iconPx or 38
		imgLabel.Size = UDim2.fromOffset(px, px)
		imgLabel.ImageColor3 = tintColor or GetReadableTextColor(fallbackIconColor)
	else
		imgLabel.Size = UDim2.new(1, -10, 1, -10)
		imgLabel.ImageColor3 = tintColor or Color3.fromRGB(255, 255, 255)
	end
	imgLabel.Visible = true
	if fallbackLabel then
		fallbackLabel.Visible = false
	end
	return isIcon
end

local function ApplyIconSmall(imgLabel, iconName, color, isAliveFn)
	if not iconName or iconName == "" then
		imgLabel.Visible = false
		return false
	end
	local isIcon, source, rSize, rPos, isRemote = ClassifyMedia(iconName)
	if not source then
		imgLabel.Visible = false
		return false
	end
	if isRemote then
		if RemoteImageCache[source] then
			imgLabel.Image = RemoteImageCache[source]
			imgLabel.ImageRectSize = Vector2.new(0, 0)
			imgLabel.ImageRectOffset = Vector2.new(0, 0)
			imgLabel.ScaleType = Enum.ScaleType.Fit
			imgLabel.ImageColor3 = color or Color3.fromRGB(255, 255, 255)
			imgLabel.Visible = true
			return true
		end
		imgLabel.Visible = false
		if not RemoteImageFailed[source] then
			LoadRemoteImageAsync(source, function(assetId)
				if assetId and (not isAliveFn or isAliveFn()) and imgLabel and imgLabel.Parent then
					imgLabel.Image = assetId
					imgLabel.ImageRectSize = Vector2.new(0, 0)
					imgLabel.ImageRectOffset = Vector2.new(0, 0)
					imgLabel.ScaleType = Enum.ScaleType.Fit
					imgLabel.ImageColor3 = color or Color3.fromRGB(255, 255, 255)
					imgLabel.Visible = true
				end
			end)
		end
		return true
	end
	imgLabel.Image = source
	imgLabel.ImageRectSize = rSize or Vector2.new(0, 0)
	imgLabel.ImageRectOffset = rPos or Vector2.new(0, 0)
	imgLabel.ScaleType = Enum.ScaleType.Fit
	imgLabel.ImageColor3 = isIcon and (color or Creator.GetThemeProperty("Text")) or (color or Color3.fromRGB(255, 255, 255))
	imgLabel.Visible = true
	return true
end

local function NormalizeBadge(rawBadge, overrideColor)
	if rawBadge == nil or rawBadge == false or rawBadge == "" then
		return nil
	end
	if type(rawBadge) == "table" then
		local txt = rawBadge.Text or rawBadge.Title or rawBadge.Label
		if not txt or tostring(txt) == "" then
			return nil
		end
		return {
			Text = tostring(txt),
			Color = Creator.ResolveColor(rawBadge.Color or overrideColor),
			TextColor = Creator.ResolveColor(rawBadge.TextColor),
		}
	end
	return {
		Text = tostring(rawBadge),
		Color = Creator.ResolveColor(overrideColor),
		TextColor = nil,
	}
end

local function StripRichText(str)
	return (str or ""):gsub("<[^>]->", "")
end

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local Library = self.Library
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Grid = {
		Type = "CardGrid",
		Cards = {},
		CardById = {},
		Columns = 1,
		SearchFilter = "",
		ActiveFilter = Config.DefaultFilter or "All",
		SortFn = Config.Sort or nil,
		FilterFn = Config.FilterFn or nil,
		MinCardWidth = math.max(76, tonumber(Config.MinCardWidth) or 116),
		MinColumns = math.max(1, tonumber(Config.MinColumns) or 1),
		MaxColumns = math.max(1, tonumber(Config.MaxColumns) or 8),
		FixedColumns = type(Config.Columns) == "number" and Config.Columns >= 1 and math.floor(Config.Columns) or nil,
		Gap = math.max(0, tonumber(Config.Gap) or 8),
		CardHeightOverride = type(Config.CardHeight) == "number" and math.max(52, math.floor(Config.CardHeight)) or nil,
		MediaAspect = tonumber(Config.MediaAspect) or 0.62,
		EmptyText = Config.EmptyText or "No items",
		DefaultActions = Config.Actions,
		OnCardClick = Config.OnCardClick,
		OnAction = Config.OnAction,
		MatchFilter = Config.MatchFilter,
		ShowMediaWell = Config.ShowMediaWell,
	}

	local GridConns = {}
	local NextAutoId = 0
	local Destroyed = false
	local ActiveSheet = nil
	local LastLayoutW = 0
	local CurrentMediaH = 80
	local ReflowPending = false

	local SearchEnabled = Config.Search == true
	local RawFilters = type(Config.Filters) == "table" and #Config.Filters > 0 and Config.Filters or nil

	local HeaderLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})

	local HeaderFrame = New("Frame", {
		Name = "CardGridHeader",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Visible = SearchEnabled or RawFilters ~= nil,
		LayoutOrder = 1,
	}, {
		HeaderLayout,
	})

	local SearchFrame = nil
	local SearchBox = nil
	local SearchIcon = nil
	local SearchStroke = nil
	local SearchClearBtn = nil
	local SearchClearIcon = nil
	local SearchFocused = false

	local function UpdateSearchTheme()
		if not SearchFrame then
			return
		end
		SearchFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
		SearchFrame.BackgroundTransparency = 0
		SearchIcon.ImageColor3 = Creator.GetThemeProperty("SubText")
		SearchBox.TextColor3 = Creator.GetThemeProperty("Text")
		SearchBox.PlaceholderColor3 = Creator.GetThemeProperty("Muted") or Creator.GetThemeProperty("SubText")
		SearchClearIcon.ImageColor3 = Creator.GetThemeProperty("SubText")
		if SearchFocused then
			SearchStroke.Color = SectionAccent or Creator.GetThemeProperty("Accent")
			SearchStroke.Transparency = 0
			SearchStroke.Thickness = 1.5
		else
			SearchStroke.Color = Creator.GetThemeProperty("Line")
			SearchStroke.Transparency = 0
			SearchStroke.Thickness = 1
		end
	end

	if SearchEnabled then
		SearchStroke = Creator.Stroke(nil, 0, 1, "inner")

		SearchIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 4,
		})
		ApplyIconSmall(SearchIcon, "search", Creator.GetThemeProperty("SubText"))

		SearchBox = New("TextBox", {
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			Text = "",
			PlaceholderText = Config.SearchPlaceholder or "Search...",
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(1, -38, 1, 0),
			Position = UDim2.fromOffset(30, 0),
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			ZIndex = 4,
		})

		SearchClearIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(13, 13),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 5,
		})
		ApplyIconSmall(SearchClearIcon, "x", Creator.GetThemeProperty("SubText"))

		SearchClearBtn = New("TextButton", {
			Name = "CardGridSearchClear",
			Size = UDim2.fromOffset(24, 24),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Visible = false,
			ZIndex = 4,
		}, {
			SearchClearIcon,
		})

		SearchFrame = New("Frame", {
			Name = "CardGridSearch",
			Size = UDim2.new(1, 0, 0, 32),
			LayoutOrder = 1,
			Parent = HeaderFrame,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
			SearchStroke,
			SearchIcon,
			SearchBox,
			SearchClearBtn,
		})

		UpdateSearchTheme()

		ConnectInto(GridConns, SearchBox.Focused, function()
			SearchFocused = true
			Creator.Tween(SearchStroke, {
				Color = SectionAccent or Creator.GetThemeProperty("Accent"),
				Transparency = 0,
				Thickness = 1.5,
			}, Creator.Motion.Fast)
		end)
		ConnectInto(GridConns, SearchBox.FocusLost, function()
			SearchFocused = false
			Creator.Tween(SearchStroke, {
				Color = Creator.GetThemeProperty("Line"),
				Transparency = 0,
				Thickness = 1,
			}, Creator.Motion.Fast)
		end)
		ConnectInto(GridConns, SearchBox:GetPropertyChangedSignal("Text"), function()
			Grid.SearchFilter = SearchBox.Text
			local hasText = SearchBox.Text ~= ""
			SearchClearBtn.Visible = hasText
			SearchBox.Size = UDim2.new(1, hasText and -62 or -38, 1, 0)
			Grid:Refresh()
		end)
		ConnectInto(GridConns, SearchClearBtn.Activated, function()
			SearchBox.Text = ""
			pcall(function()
				SearchBox:CaptureFocus()
			end)
		end)
	end

	local FilterButtons = {}
	local FilterPill = nil
	local FilterButtonHolder = nil
	local FilterScroll = nil
	local FilterBar = nil

	local function PlaceFilterPill(instant)
		if not FilterPill or not FilterButtonHolder then
			return
		end
		local activeEntry = nil
		for _, entry in ipairs(FilterButtons) do
			if entry.Value == Grid.ActiveFilter then
				activeEntry = entry
				break
			end
		end
		if not activeEntry or not activeEntry.Button or activeEntry.Button.AbsoluteSize.X <= 0 then
			FilterPill:Hide()
			return
		end
		local scale = math.max(Creator.Scale, 0.25)
		local relX = (activeEntry.Button.AbsolutePosition.X - FilterButtonHolder.AbsolutePosition.X) / scale
		local width = activeEntry.Button.AbsoluteSize.X / scale
		FilterPill:SetTone(activeEntry.Color, instant)
		FilterPill:MoveTo(relX, 3, width, 28, instant)
	end

	local function UpdateFilterPillVisuals(instant)
		local textCol = Creator.GetThemeProperty("Text")
		local subCol = Creator.GetThemeProperty("SubText")
		local white = Color3.new(1, 1, 1)
		for _, entry in ipairs(FilterButtons) do
			local active = (entry.Value == Grid.ActiveFilter)
			local targetText
			if active then
				targetText = entry.Color and white or textCol
			else
				targetText = entry._Hovering and textCol or subCol
			end
			if instant or Creator.IsReducedMotion() then
				Motion.set(entry.Label, { TextColor3 = targetText })
			else
				Motion.spring(entry.Label, { TextColor3 = targetText }, 8, 1)
			end
			if entry.Dot then
				local targetDot = (active and entry.Color) and Color3.fromRGB(255, 255, 255) or (entry.Color or SectionAccent or Creator.GetThemeProperty("Accent"))
				local targetDotAlpha = (active and entry.Color) and 0.12 or 0
				if instant or Creator.IsReducedMotion() then
					Motion.set(entry.Dot, { BackgroundColor3 = targetDot, BackgroundTransparency = targetDotAlpha })
				else
					Motion.spring(entry.Dot, { BackgroundColor3 = targetDot, BackgroundTransparency = targetDotAlpha }, 8, 1)
				end
			end
		end
		PlaceFilterPill(instant)
	end

	local function GetFilterIndex(val)
		for i, entry in ipairs(FilterButtons) do
			if entry.Value == val then
				return i
			end
		end
		return 1
	end

	if RawFilters then
		local FilterLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 3),
		})

		FilterButtonHolder = New("Frame", {
			Name = "FilterButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 3, 0, 3),
			FilterLayout,
		})

		FilterScroll = New("ScrollingFrame", {
			Name = "CardGridFilterScroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			FilterButtonHolder,
		})

		FilterPill = Creator.TactilePill(FilterScroll, {
			Name = "FilterActivePill",
			Radius = 7,
			Ledge = 2,
			ZIndex = 2,
		})

		FilterBar = New("Frame", {
			Name = "CardGridFilters",
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = 2,
			Parent = HeaderFrame,
			ThemeTag = { BackgroundColor3 = "Recessed" },
		}, {
			Creator.Corner(10),
			Creator.Stroke("Line", 0, 1, "inner"),
			FilterScroll,
		})

		for idx, raw in ipairs(RawFilters) do
			local fValue, fLabel, fColor
			if type(raw) == "table" then
				fValue = raw.Value ~= nil and raw.Value or (raw.Label or raw.Title)
				fLabel = tostring(raw.Label or raw.Title or fValue)
				fColor = Creator.ResolveColor(raw.Color)
			else
				fValue = raw
				fLabel = tostring(raw)
				fColor = nil
			end

			local PillDot = nil
			local PillChildren = {
				New("UIPadding", {
					PaddingLeft = UDim.new(0, fColor and 10 or 12),
					PaddingRight = UDim.new(0, 12),
				}),
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
			}
			if fColor then
				PillDot = New("Frame", {
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = fColor,
					LayoutOrder = 1,
					ZIndex = 5,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})
				table.insert(PillChildren, PillDot)
			end

			local PillLabel = New("TextLabel", {
				Text = fLabel,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 12,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				TextYAlignment = Enum.TextYAlignment.Center,
				LayoutOrder = 2,
				ZIndex = 5,
			})
			table.insert(PillChildren, PillLabel)

			local PillBtn = New("TextButton", {
				Size = UDim2.fromOffset(0, 28),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = idx,
				ZIndex = 4,
				Parent = FilterButtonHolder,
			}, PillChildren)

			local entry = {
				Value = fValue,
				Color = fColor,
				Button = PillBtn,
				Label = PillLabel,
				Dot = PillDot,
				_Hovering = false,
			}
			table.insert(FilterButtons, entry)

			ConnectInto(GridConns, PillBtn.MouseEnter, function()
				entry._Hovering = true
				if Grid.ActiveFilter ~= fValue then
					Motion.spring(entry.Label, { TextColor3 = Creator.GetThemeProperty("Text") }, 8, 1)
				end
			end)
			ConnectInto(GridConns, PillBtn.MouseLeave, function()
				entry._Hovering = false
				if Grid.ActiveFilter ~= fValue then
					Motion.spring(entry.Label, { TextColor3 = Creator.GetThemeProperty("SubText") }, 6.5, 1)
				end
			end)
			ConnectInto(GridConns, PillBtn.InputBegan, function(input)
				if Overlay.IsPress(input) and FilterPill then
					FilterPill:Press(true)
				end
			end)
			ConnectInto(GridConns, PillBtn.InputEnded, function(input)
				if Overlay.IsPress(input) and FilterPill then
					FilterPill:Press(false)
				end
			end)
			ConnectInto(GridConns, PillBtn.Activated, function()
				if Grid.ActiveFilter == fValue then
					return
				end
				local prevIdx = GetFilterIndex(Grid.ActiveFilter)
				local nextIdx = GetFilterIndex(fValue)
				local slideDir = (nextIdx >= prevIdx) and 1 or -1
				Grid.ActiveFilter = fValue
				UpdateFilterPillVisuals(false)
				Grid:Refresh(slideDir)
			end)
		end

		ConnectInto(GridConns, FilterLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			PlaceFilterPill(true)
		end)
		ConnectInto(GridConns, FilterBar:GetPropertyChangedSignal("AbsoluteSize"), function()
			PlaceFilterPill(true)
		end)
		ConnectInto(GridConns, FilterBar:GetPropertyChangedSignal("AbsolutePosition"), function()
			if FilterPill and not FilterPill.Root.Visible then
				PlaceFilterPill(true)
			end
		end)

		UpdateFilterPillVisuals(true)
		task.defer(function()
			if not Destroyed then
				PlaceFilterPill(true)
			end
		end)
	end

	local GridLayout = New("UIGridLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		CellPadding = UDim2.fromOffset(Grid.Gap, Grid.Gap),
		CellSize = UDim2.fromOffset(124, 140),
		FillDirectionMaxCells = 3,
	})

	local GridFrame = New("Frame", {
		Name = "CardGridCells",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
	}, {
		GridLayout,
	})

	local GridClip = New("Frame", {
		Name = "CardGridClip",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = 2,
	}, {
		GridFrame,
	})

	local EmptyLabel = New("TextLabel", {
		Name = "CardGridEmpty",
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 13,
		Text = Grid.EmptyText,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		LayoutOrder = 3,
	})

	local RootLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	})

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local OuterSlot = nil
	local RootParent = self.Container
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
			Name = "GridPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(14, 16, 16, 16),
		})
		OuterSlot = New("Frame", {
			Name = "CardGridSlot",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, { Divider, PadWrap })
		Creator.ApplyOrder(self.Container, OuterSlot, Config)
		RootParent = PadWrap
	end

	local RootFrame = New("Frame", {
		Name = "CardGrid",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Parent = RootParent,
	}, {
		RootLayout,
		HeaderFrame,
		GridClip,
		EmptyLabel,
	})

	if not InSection then
		Creator.ApplyOrder(self.Container, RootFrame, Config)
	end
	Grid.Frame = OuterSlot or RootFrame
	Creator.AttachOrderMethods(Grid, OuterSlot or RootFrame)

	EmptyLabel.TextColor3 = Creator.GetThemeProperty("SubText")

	local function UpdateOuterHeight(smooth)
		if Destroyed then
			return
		end
		local hHeader = 0
		if HeaderFrame.Visible then
			hHeader = HeaderLayout.AbsoluteContentSize.Y
			HeaderFrame.Size = UDim2.new(1, 0, 0, hHeader)
		end
		local gridContentH = GridClip.Visible and math.max(0, GridLayout.AbsoluteContentSize.Y) or 0
		GridFrame.Size = UDim2.new(1, 0, 0, gridContentH)
		if GridFrame.Parent and GridFrame.Parent.Name == "_PluentFade" then
			local fadePad = GridFrame.Parent:FindFirstChildOfClass("UIPadding")
			local padX = fadePad and (fadePad.PaddingLeft.Offset + fadePad.PaddingRight.Offset) or 0
			local padY = fadePad and (fadePad.PaddingTop.Offset + fadePad.PaddingBottom.Offset) or 0
			GridFrame.Parent.Size = UDim2.new(1, padX, 0, gridContentH + padY)
		end

		local total = 0
		local parts = 0
		if HeaderFrame.Visible and hHeader > 0 then
			total = total + hHeader
			parts = parts + 1
		end
		if GridClip.Visible and gridContentH > 0 then
			total = total + gridContentH
			parts = parts + 1
		end
		if EmptyLabel.Visible then
			total = total + 48
			parts = parts + 1
		end
		if parts > 1 then
			total = total + (parts - 1) * 8
		end
		if smooth and not Creator.IsReducedMotion() then
			Motion.spring(GridClip, { Size = UDim2.new(1, 0, 0, gridContentH) }, Motion.Preset.Smooth)
			Motion.spring(RootFrame, { Size = UDim2.new(1, 0, 0, total) }, Motion.Preset.Smooth)
		else
			Motion.set(GridClip, { Size = UDim2.new(1, 0, 0, gridContentH) })
			Motion.set(RootFrame, { Size = UDim2.new(1, 0, 0, total) })
		end
	end

	local function GetCardSurfacePalette(card)
		local isLight = Creator.IsLightTheme()
		local raised = Creator.GetThemeProperty("Raised") or Color3.fromRGB(42, 41, 46)
		local hover = Creator.GetThemeProperty("Hover") or Color3.fromRGB(52, 50, 56)
		local recessed = Creator.GetThemeProperty("Recessed") or Color3.fromRGB(22, 21, 25)
		local cardColor = card.Color

		local restBg = (card.Selected and cardColor)
			and Creator.MixColor(raised, cardColor, isLight and 0.08 or 0.09)
			or raised
		local highBg = cardColor
			and Creator.MixColor(hover, cardColor, isLight and 0.14 or 0.16)
			or hover
		local ledgeBg = isLight
			and Creator.MixColor(recessed, Color3.new(0, 0, 0), 0.10)
			or Creator.MixColor(recessed, Color3.new(0, 0, 0), 0.45)
		if card.Selected and cardColor then
			local jewel = Creator.SolidTone(cardColor, false)
			ledgeBg = Creator.MixColor(ledgeBg, jewel, 0.48)
		end
		local wellBg = cardColor
			and Creator.MixColor(recessed, cardColor, isLight and 0.18 or 0.24)
			or recessed
		return restBg, highBg, ledgeBg, wellBg
	end

	local function ApplyCardVisuals(card, animate)
		if card._Destroyed or not card.Frame then
			return
		end
		local restBg, highBg, ledgeBg, wellBg = GetCardSurfacePalette(card)
		if card._Sheen then
			card._Sheen.repaint(restBg, highBg)
		elseif card._Face then
			card._Face.BackgroundColor3 = restBg
		end

		if card._Ledge then
			if animate then
				Motion.spring(card._Ledge, { BackgroundColor3 = ledgeBg }, 8, 1)
			else
				card._Ledge.BackgroundColor3 = ledgeBg
			end
		end

		if card._MediaWell then
			if animate then
				Motion.spring(card._MediaWell, { BackgroundColor3 = wellBg }, 8, 1)
			else
				card._MediaWell.BackgroundColor3 = wellBg
				card._MediaWell.BackgroundTransparency = 0
			end
		end

		if card._WellStroke then
			local line = Creator.GetThemeProperty("Line")
			local targetWellRim = card.Color and Creator.MixColor(line, card.Color, card._Hovering and 0.55 or 0.35) or line
			if animate then
				Motion.spring(card._WellStroke, { Color = targetWellRim }, 8, 1)
			else
				card._WellStroke.Color = targetWellRim
				card._WellStroke.Transparency = 0
			end
		end

		-- Clean 1px $Line rest border -> refined tinted hover -> crisp 1.6px rarity/accent selected ring
		if card._SelectedStroke then
			local accent = card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
			local line = Creator.GetThemeProperty("Line")
			local strong = Creator.GetThemeProperty("Strong")
			local targetColor = card.Selected and (Creator.IsLightTheme() and GetReadableTextColor(accent) or accent)
				or (card._Hovering and (card.Color and Creator.MixColor(strong, card.Color, 0.48) or strong) or line)
			local targetThick = card.Selected and 1.6 or 1
			if animate then
				Motion.spring(card._SelectedStroke, { Color = targetColor, Transparency = 0, Thickness = targetThick }, 8, 1)
			else
				card._SelectedStroke.Color = targetColor
				card._SelectedStroke.Transparency = 0
				card._SelectedStroke.Thickness = targetThick
			end
		end

		if card._TitleLabel then
			card._TitleLabel.Text = card.Title
			card._TitleLabel.TextColor3 = card.TitleColor or Creator.GetThemeProperty("Text")
		end
		if card._SubLabel then
			local hasSub = card.Subtitle ~= nil and card.Subtitle ~= ""
			card._SubLabel.Visible = hasSub
			card._SubLabel.Text = hasSub and card.Subtitle or ""
			card._SubLabel.TextColor3 = card.SubtitleColor and GetReadableTextColor(card.SubtitleColor)
				or (card.Color and GetReadableTextColor(card.Color) or Creator.GetThemeProperty("SubText"))
		end
		if card._MediaFallback and card._MediaFallback.Visible then
			card._MediaFallback.Text = GetInitial(card.Title)
			card._MediaFallback.TextColor3 = GetReadableTextColor(card.Color)
		end

		-- Recessed status chip (6px colored dot + crisp readable text; zero black text!)
		if card._BadgeFrame and card._BadgeLabel then
			local b = card.Badge
			if b and b.Text and b.Text ~= "" then
				local bColor = b.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
				card._BadgeFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
				card._BadgeFrame.BackgroundTransparency = 0
				if card._BadgeStroke then
					card._BadgeStroke.Color = b.Color and Creator.MixColor(Creator.GetThemeProperty("Line"), bColor, 0.4) or Creator.GetThemeProperty("Line")
				end
				if card._BadgeDot then
					card._BadgeDot.BackgroundColor3 = bColor
				end
				card._BadgeLabel.Text = b.Text
				card._BadgeLabel.TextColor3 = b.Color and GetReadableTextColor(bColor) or Creator.GetThemeProperty("SubText")
				card._BadgeFrame.Visible = true
			else
				card._BadgeFrame.Visible = false
			end
		end

		if card._LockFrame then
			card._LockFrame.Visible = card.Locked == true
			card._LockFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
			card._LockFrame.BackgroundTransparency = 0
			if card._LockStroke then
				card._LockStroke.Color = Creator.GetThemeProperty("Line")
			end
			if card._LockIcon then
				ApplyIconSmall(card._LockIcon, "lock", Creator.GetThemeProperty("Warning") or Color3.fromRGB(230, 182, 85))
			end
		end

		-- Deepened jewel checkmark badge with PURE WHITE checkmark (never ugly black ink!) + bouncy spring pop!
		if card._SelectedBadge then
			local accent = card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
			local jewelFill = Creator.SolidTone(accent, false)
			card._SelectedBadge.BackgroundColor3 = jewelFill
			if card._SelectedBadgeStroke then
				card._SelectedBadgeStroke.Color = Creator.GetThemeProperty("Raised")
			end
			if card._SelectedCheckIcon then
				ApplyIconSmall(card._SelectedCheckIcon, "check", Color3.new(1, 1, 1))
			end
			if card.Selected then
				if animate and not card._SelectedBadge.Visible and not Creator.IsReducedMotion() then
					card._SelectedBadge.Size = UDim2.fromOffset(0, 0)
					card._SelectedBadge.Visible = true
					Motion.spring(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) }, 6.4, 0.56)
				else
					card._SelectedBadge.Visible = true
					Motion.set(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) })
				end
			else
				if animate and card._SelectedBadge.Visible and not Creator.IsReducedMotion() then
					Motion.spring(card._SelectedBadge, { Size = UDim2.fromOffset(0, 0) }, 10, 1, function()
						if not card.Selected and card._SelectedBadge and card._SelectedBadge.Parent then
							card._SelectedBadge.Visible = false
						end
					end)
				else
					card._SelectedBadge.Visible = false
					Motion.set(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) })
				end
			end
		end
	end

	local function ApplyCardLayout(card, cardW, mediaH, hasMedia, isCompactIconGrid)
		if card._Destroyed or not card.Frame then
			return
		end
		if hasMedia and isCompactIconGrid then
			-- Clean structured icon card: 40x40 framed medallion top-left, chips top-right, crisp text below
			card._MediaWell.Visible = true
			card._MediaWell.Size = UDim2.fromOffset(40, 40)
			card._MediaWell.Position = UDim2.fromOffset(11, 11)
			if card._MediaImg then
				card._MediaImg.Size = UDim2.fromOffset(card._Hovering and 22 or 20, card._Hovering and 22 or 20)
			end
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -11, 0, 12)
				if card._BadgeConstraint then
					card._BadgeConstraint.MaxSize = Vector2.new(math.max(36, cardW - 66), 21)
				end
			end
			if card._LockFrame then
				card._LockFrame.AnchorPoint = Vector2.new(1, 0)
				card._LockFrame.Position = UDim2.new(1, -11, 0, (card._BadgeFrame and card._BadgeFrame.Visible) and 36 or 12)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.fromOffset(47, 47)
			end
			card._TextHolder.Position = UDim2.fromOffset(11, 60)
			card._TextHolder.Size = UDim2.new(1, -22, 1, -70)
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			end
		elseif hasMedia then
			local wellInset = 9
			local wellW = math.max(36, cardW - wellInset * 2)
			card._MediaWell.Visible = true
			card._MediaWell.Size = UDim2.new(1, -(wellInset * 2), 0, mediaH)
			card._MediaWell.Position = UDim2.fromOffset(wellInset, wellInset)
			if card._IsIcon and card._MediaImg then
				local iconPx = math.clamp(math.floor(mediaH * 0.44), 24, 34)
				card._MediaImg.Size = UDim2.fromOffset(iconPx, iconPx)
			end
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -(wellInset + 5), 0, wellInset + 5)
				if card._BadgeConstraint then
					card._BadgeConstraint.MaxSize = Vector2.new(math.max(28, wellW - 28), 21)
				end
			end
			if card._LockFrame then
				card._LockFrame.AnchorPoint = Vector2.new(0, 0)
				card._LockFrame.Position = UDim2.fromOffset(wellInset + 5, wellInset + 5)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.fromOffset(wellInset + 13, card.Locked and (wellInset + 36) or (wellInset + 13))
			end
			card._TextHolder.Position = UDim2.fromOffset(11, wellInset + mediaH + 8)
			card._TextHolder.Size = UDim2.new(1, -22, 1, -(wellInset + mediaH + 16))
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			end
		else
			card._MediaWell.Visible = false
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -11, 0, 10)
			end
			if card._LockFrame then
				card._LockFrame.Visible = card.Locked == true
				card._LockFrame.Position = UDim2.new(1, -11, 1, -28)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.new(1, -14, 1, -14)
			end
			card._TextHolder.Position = UDim2.fromOffset(12, 10)
			card._TextHolder.Size = UDim2.new(1, -24, 1, -20)
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			end
		end
	end

	local function GetFallbackWidth()
		local win = Library.Window
		if win and win.Size then
			local w = win.Size.X.Offset or 620
			local tabW = win.TabWidth or 0
			return math.max(180, w - tabW - 56)
		end
		return 400
	end

	local function ReflowLayout()
		if Destroyed then
			return
		end
		local rawW = math.floor(RootFrame.AbsoluteSize.X)
		local availW = rawW > 20 and rawW or GetFallbackWidth()
		LastLayoutW = availW

		local hasMedia = Grid.ShowMediaWell == true
		local hasRealImage = false
		local hasAnySubtitle = false
		local visibleCount = 0
		for _, card in ipairs(Grid.Cards) do
			if card._Matches then
				visibleCount = visibleCount + 1
			end
			if card.Image ~= nil and card.Image ~= "" then
				hasMedia = true
				if not card._IsIcon then
					hasRealImage = true
				end
			end
			if card.Subtitle ~= nil and card.Subtitle ~= "" then
				hasAnySubtitle = true
			end
		end
		if Grid.ShowMediaWell == false then
			hasMedia = false
		end
		local isCompactIconGrid = hasMedia and (not hasRealImage) and (Grid.ShowMediaWell ~= true)

		local cols
		if Grid.FixedColumns then
			cols = Grid.FixedColumns
		else
			local minW = isCompactIconGrid and math.max(Grid.MinCardWidth, 136) or Grid.MinCardWidth
			cols = math.floor((availW + Grid.Gap) / (minW + Grid.Gap))
			cols = math.clamp(cols, Grid.MinColumns, Grid.MaxColumns)
		end
		Grid.Columns = cols

		local totalGap = (cols - 1) * Grid.Gap
		local cardW = math.max(72, math.floor((availW - totalGap) / cols))
		local rowExactW = cols * cardW + totalGap
		local rightTrim = math.max(0, availW - rowExactW)

		if SearchFrame then
			SearchFrame.Size = UDim2.new(1, -rightTrim, 0, 34)
		end
		if FilterBar then
			FilterBar.Size = UDim2.new(1, -rightTrim, 0, 34)
		end

		local mediaH = 0
		local cardH
		if Grid.CardHeightOverride then
			cardH = Grid.CardHeightOverride
			if hasMedia then
				local textReserve = hasAnySubtitle and 40 or 24
				mediaH = math.max(32, cardH - textReserve - 16)
			end
		elseif isCompactIconGrid then
			mediaH = 40
			cardH = hasAnySubtitle and 108 or 88
		elseif hasMedia then
			mediaH = math.clamp(math.floor(cardW * Grid.MediaAspect), 54, 146)
			local textH = hasAnySubtitle and 38 or 22
			cardH = 9 + mediaH + 8 + textH + 12
		else
			cardH = hasAnySubtitle and 68 or 48
		end

		CurrentMediaH = mediaH

		GridLayout.FillDirectionMaxCells = cols
		GridLayout.CellPadding = UDim2.fromOffset(Grid.Gap, Grid.Gap)
		GridLayout.CellSize = UDim2.fromOffset(cardW, cardH)

		for _, card in ipairs(Grid.Cards) do
			ApplyCardLayout(card, cardW, mediaH, hasMedia, isCompactIconGrid)
		end

		local hasItems = visibleCount > 0
		GridClip.Visible = hasItems
		GridFrame.Visible = hasItems
		EmptyLabel.Visible = not hasItems

		if RawFilters then
			PlaceFilterPill(true)
		end
		UpdateOuterHeight(false)
	end

	local function ScheduleReflow()
		if ReflowPending or Destroyed then
			return
		end
		ReflowPending = true
		task.defer(function()
			ReflowPending = false
			if not Destroyed then
				ReflowLayout()
			end
		end)
	end

	ConnectInto(GridConns, RootFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
		local w = math.floor(RootFrame.AbsoluteSize.X)
		if w > 20 and w ~= LastLayoutW then
			ReflowLayout()
		end
	end)
	ConnectInto(GridConns, GridLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		UpdateOuterHeight()
	end)
	ConnectInto(GridConns, HeaderLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		UpdateOuterHeight()
	end)

	-- Single Registry entry for the whole grid + active Action Sheet (zero per-card Registry leaks)
	Creator.AddThemeObject(RootFrame, {
		BackgroundColor3 = function()
			UpdateSearchTheme()
			EmptyLabel.TextColor3 = Creator.GetThemeProperty("SubText")
			if RawFilters then
				UpdateFilterPillVisuals(true)
			end
			local iconPx = (CurrentMediaH <= 42) and 20 or math.clamp(math.floor(CurrentMediaH * 0.44), 22, 34)
			for _, card in ipairs(Grid.Cards) do
				ApplyCardVisuals(card, false)
				if card._MediaImg then
					card._IsIcon = ApplyMedia(card._MediaImg, card._MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
						return not card._Destroyed and not Destroyed
					end, iconPx)
				end
			end
			if ActiveSheet and ActiveSheet._RefreshTheme then
				ActiveSheet._RefreshTheme()
			end
		end,
	})

	local function ResolveActionsForCard(card)
		local raw = card.Actions
		if raw == nil then
			raw = Grid.DefaultActions
		end
		if type(raw) == "function" then
			local ok, result = pcall(raw, card, card.Data)
			if not ok then
				Library:SafeCallback(function()
					error(result, 0)
				end)
				return {}
			end
			if type(result) == "table" then
				return result
			end
			return {}
		elseif type(raw) == "table" then
			return raw
		end
		return {}
	end

	local function CloseActiveSheet(instant)
		if ActiveSheet then
			local s = ActiveSheet
			ActiveSheet = nil
			s:Close(instant)
		end
	end
	function Grid:CloseActions(instant)
		CloseActiveSheet(instant)
	end

	local function OpenCardSheet(card)
		if Destroyed or not card or card._Destroyed then
			return
		end
		local window = Library.Window
		if not window or not window.Root then
			return
		end

		local actions = ResolveActionsForCard(card)
		if #actions == 0 then
			if card.Callback then
				Library:SafeCallback(card.Callback, card, card.Data)
			elseif Grid.OnCardClick then
				Library:SafeCallback(Grid.OnCardClick, card, card.Data)
			end
			return
		end

		-- Close open dropdowns so modals inside Window.Root are never trapped behind DropdownDismiss (ZIndex 19)
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end

		CloseActiveSheet(true)
		if Library._ActiveCardSheet then
			pcall(function()
				Library._ActiveCardSheet:Close(true)
			end)
		end

		local sheetConns = {}
		local sheetClosed = false
		local modalReleased = false
		local sheetAlive = function()
			return not sheetClosed and not Destroyed
		end

		local winAbs = window.Root.AbsoluteSize
		local winW = winAbs.X > 100 and winAbs.X or (window.Size and window.Size.X.Offset or 620)
		local winH = winAbs.Y > 100 and winAbs.Y or (window.Size and window.Size.Y.Offset or 480)
		local sheetW = math.clamp(math.floor(winW * 0.58), 264, 360)
		local innerPad = 14
		local innerW = sheetW - innerPad * 2

		local TintFrame = New("TextButton", {
			Name = "CardActionTint",
			Text = "",
			AutoButtonColor = false,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			ZIndex = 50,
			Parent = window.Root,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		})

		-- Native Frame (zero CanvasGroup text blur & zero offscreen render target VRAM cost!)
		local SheetContainer = New("Frame", {
			Name = "CardActionContainer",
			Size = UDim2.fromOffset(sheetW, 200),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 12),
			BackgroundTransparency = 1,
			ZIndex = 51,
			Parent = TintFrame,
		})

		-- Soft radial drop shadow (proven 9-slice asset)
		local SheetShadow = New("ImageLabel", {
			Name = "CardActionShadow",
			BackgroundTransparency = 1,
			Image = "rbxassetid://6014261993",
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(49, 49, 450, 450),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(1, 52, 1, 52),
			Position = UDim2.new(0.5, 0, 0.5, 4),
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = 1,
			ZIndex = 51,
			Parent = SheetContainer,
		})

		local SheetRoot = New("Frame", {
			Name = "CardActionSheet",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
			Active = true,
			ZIndex = 52,
			Parent = SheetContainer,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		})

		local SheetStroke = Creator.Stroke(nil, 0, 1, "inner")
		SheetStroke.Parent = SheetRoot

		local SheetContentLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		})

		local SheetContent = New("Frame", {
			Name = "SheetContent",
			Size = UDim2.new(1, -innerPad * 2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(innerPad, innerPad),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = SheetRoot,
		}, {
			SheetContentLayout,
		})

		local SheetObj = { Card = card }
		local ThemeUpdaters = {}
		local ActiveFadeGroup = nil
		local AnimToken = 0

		local function AttachFadeGroup(initialAlpha)
			if ActiveFadeGroup and ActiveFadeGroup.Parent then
				ActiveFadeGroup.GroupTransparency = initialAlpha
				return ActiveFadeGroup
			end
			local curSize = SheetContainer.Size
			local w = curSize.X.Offset > 0 and curSize.X.Offset or sheetW
			local h = curSize.Y.Offset > 0 and curSize.Y.Offset or 200
			local fg = New("CanvasGroup", {
				Name = "CardActionFadeGroup",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(w + 6, h + 6),
				BackgroundTransparency = 1,
				GroupTransparency = initialAlpha,
				ZIndex = 52,
				Parent = SheetContainer,
			})
			SheetRoot.AnchorPoint = Vector2.new(0.5, 0.5)
			SheetRoot.Position = UDim2.fromScale(0.5, 0.5)
			SheetRoot.Size = UDim2.fromOffset(w, h)
			SheetRoot.Parent = fg
			ActiveFadeGroup = fg
			return fg
		end

		local function DetachFadeGroup()
			if ActiveFadeGroup then
				local fg = ActiveFadeGroup
				ActiveFadeGroup = nil
				if SheetRoot and SheetRoot.Parent == fg then
					SheetRoot.Parent = SheetContainer
					SheetRoot.AnchorPoint = Vector2.new(0.5, 0.5)
					SheetRoot.Position = UDim2.fromScale(0.5, 0.5)
					SheetRoot.Size = UDim2.fromScale(1, 1)
				end
				if fg.Parent then
					fg:Destroy()
				end
			end
		end

		function SheetObj._RefreshTheme()
			if sheetClosed then
				return
			end
			for _, fn in ipairs(ThemeUpdaters) do
				fn()
			end
		end

		local overlayPop = nil
		function SheetObj:Close(instant)
			if sheetClosed then
				return
			end
			sheetClosed = true
			AnimToken = AnimToken + 1
			if overlayPop then
				local pop = overlayPop
				overlayPop = nil
				pcall(pop)
			end
			if not modalReleased then
				modalReleased = true
				Library._ModalCount = math.max(0, (Library._ModalCount or 1) - 1)
				Library.DialogOpen = Library._ModalCount > 0
			end
			if Library._ActiveCardSheet == SheetObj then
				Library._ActiveCardSheet = nil
			end
			if ActiveSheet == SheetObj then
				ActiveSheet = nil
			end
			DisconnectAll(sheetConns)
			if instant or Creator.IsReducedMotion() then
				DetachFadeGroup()
				if TintFrame and TintFrame.Parent then
					TintFrame:Destroy()
				end
				return
			end
			-- Unified atomic fade: fill, stroke, thumbnail, text, meta & buttons fade as ONE layer!
			local curAlpha = ActiveFadeGroup and ActiveFadeGroup.GroupTransparency or 0
			local fg = AttachFadeGroup(curAlpha)
			local closeTween = Creator.Tween(fg, { GroupTransparency = 1 }, Creator.Motion.Exit)
			Creator.Tween(TintFrame, { BackgroundTransparency = 1 }, Creator.Motion.Exit)
			Creator.Tween(SheetShadow, { ImageTransparency = 1 }, Creator.Motion.Exit)
			Creator.Tween(SheetContainer, {
				Position = UDim2.new(0.5, 0, 0.5, 8),
			}, Creator.Motion.Exit)
			local destroyed = false
			local function cleanup()
				if not destroyed then
					destroyed = true
					if TintFrame and TintFrame.Parent then
						TintFrame:Destroy()
					end
				end
			end
			if closeTween then
				closeTween.Completed:Connect(cleanup)
			end
			task.delay(0.22, cleanup)
		end

		ActiveSheet = SheetObj
		Library._ActiveCardSheet = SheetObj
		Library._ModalCount = (Library._ModalCount or 0) + 1
		Library.DialogOpen = true

		local function ApplySheetShellTheme()
			local isLight = Creator.IsLightTheme()
			local dialogBg = Creator.GetThemeProperty("Elevated") or Creator.GetThemeProperty("Dialog") or Color3.fromRGB(32, 32, 36)
			local borderCol = Creator.GetThemeProperty("Line") or Color3.fromRGB(66, 66, 80)
			SheetRoot.BackgroundColor3 = dialogBg
			SheetStroke.Color = card.Color and Creator.MixColor(borderCol, card.Color, isLight and 0.35 or 0.42) or borderCol
			SheetStroke.Transparency = 0
		end
		table.insert(ThemeUpdaters, ApplySheetShellTheme)

		-- Header
		local Header = New("Frame", {
			Size = UDim2.new(1, 0, 0, 52),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 53,
			Parent = SheetContent,
		})

		local ThumbWell = New("Frame", {
			Size = UDim2.fromOffset(52, 52),
			Position = UDim2.fromOffset(0, 0),
			ZIndex = 53,
			Parent = Header,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
		})

		local ThumbImg = New("ImageLabel", {
			Size = UDim2.new(1, -10, 1, -10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 54,
			Parent = ThumbWell,
		})
		local ThumbFallback = New("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 20,
			ZIndex = 54,
			Parent = ThumbWell,
		})

		local CloseBtn = New("TextButton", {
			Size = UDim2.fromOffset(28, 28),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 54,
			Parent = Header,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})
		local CloseIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 55,
			Parent = CloseBtn,
		})

		local closeHover = false
		local function ApplyHeaderTheme()
			local isLight = Creator.IsLightTheme()
			local recessed = Creator.GetThemeProperty("Recessed")
			local wellBg = card.Color
				and Creator.MixColor(recessed, card.Color, isLight and 0.24 or 0.26)
				or recessed
			ThumbWell.BackgroundColor3 = wellBg
			ThumbWell.BackgroundTransparency = 0
			ApplyMedia(ThumbImg, ThumbFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), sheetAlive, 28)
			CloseBtn.BackgroundColor3 = closeHover and Creator.GetThemeProperty("Hover") or Creator.GetThemeProperty("Raised")
			CloseBtn.BackgroundTransparency = 0
			ApplyIconSmall(CloseIcon, "x", Creator.GetThemeProperty("SubText"))
		end
		table.insert(ThemeUpdaters, ApplyHeaderTheme)

		ConnectInto(sheetConns, CloseBtn.MouseEnter, function()
			closeHover = true
			Creator.Tween(CloseBtn, { BackgroundColor3 = Creator.GetThemeProperty("Hover") }, Creator.Motion.Fast)
		end)
		ConnectInto(sheetConns, CloseBtn.MouseLeave, function()
			closeHover = false
			Creator.Tween(CloseBtn, { BackgroundColor3 = Creator.GetThemeProperty("Raised") }, Creator.Motion.Fast)
		end)
		ConnectInto(sheetConns, CloseBtn.Activated, function()
			SheetObj:Close()
		end)

		local MetaTextHolder = New("Frame", {
			Position = UDim2.fromOffset(62, 1),
			Size = UDim2.new(1, -98, 0, 50),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = Header,
		}, {
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 3),
			}),
		})

		local SheetTitleLbl = New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Text = card.Title,
			LayoutOrder = 1,
			ZIndex = 54,
			Parent = MetaTextHolder,
		})
		table.insert(ThemeUpdaters, function()
			SheetTitleLbl.TextColor3 = card.TitleColor or Creator.GetThemeProperty("Text")
		end)

		if (card.Subtitle and card.Subtitle ~= "") or (card.Badge and card.Badge.Text) then
			local subRow = New("Frame", {
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				LayoutOrder = 2,
				ZIndex = 53,
				Parent = MetaTextHolder,
			})

			local badgeFrameRef = nil
			local subLblRef = nil

			if card.Badge and card.Badge.Text then
				local bCol = card.Badge.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
				local bStroke = Creator.Stroke("Line", 0, 1, "inner")
				local bDot = New("Frame", {
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = bCol,
					LayoutOrder = 1,
					ZIndex = 55,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})
				local bLbl = New("TextLabel", {
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					TextSize = 10,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					Text = card.Badge.Text,
					LayoutOrder = 2,
					ZIndex = 55,
				})
				badgeFrameRef = New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 0, 0.5, 0),
					Size = UDim2.fromOffset(0, 19),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 0,
					ZIndex = 54,
					Parent = subRow,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 6) }),
					bStroke,
					New("UIPadding", {
						PaddingLeft = UDim.new(0, 6),
						PaddingRight = UDim.new(0, 7),
					}),
					New("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
					}),
					New("UISizeConstraint", { MaxSize = Vector2.new(124, 19) }),
					bDot,
					bLbl,
				})
				table.insert(ThemeUpdaters, function()
					local col = card.Badge.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
					badgeFrameRef.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
					bStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), col, 0.42)
					bDot.BackgroundColor3 = col
					bLbl.TextColor3 = card.Badge.TextColor or GetReadableTextColor(col)
				end)
			end

			if card.Subtitle and card.Subtitle ~= "" then
				subLblRef = New("TextLabel", {
					Size = UDim2.new(1, 0, 1, 0),
					Position = UDim2.fromOffset(0, 0),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					Text = card.Subtitle,
					ZIndex = 54,
					Parent = subRow,
				})
				local function syncSubBounds()
					if not subLblRef or not subLblRef.Parent then
						return
					end
					if badgeFrameRef then
						local bw = math.ceil(badgeFrameRef.AbsoluteSize.X)
						if bw > 0 then
							subLblRef.Position = UDim2.fromOffset(bw + 6, 0)
							subLblRef.Size = UDim2.new(1, -(bw + 6), 1, 0)
						end
					end
				end
				if badgeFrameRef then
					ConnectInto(sheetConns, badgeFrameRef:GetPropertyChangedSignal("AbsoluteSize"), syncSubBounds)
					task.defer(syncSubBounds)
				end
				table.insert(ThemeUpdaters, function()
					subLblRef.TextColor3 = GetReadableTextColor(card.SubtitleColor or card.Color)
				end)
			end
		end

		-- Non-yielding wrapped description via AutomaticSize.Y inside SheetContent UIListLayout
		if card.Description and card.Description ~= "" then
			local descLbl = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				TextWrapped = true,
				RichText = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Text = card.Description,
				LayoutOrder = 2,
				ZIndex = 53,
				Parent = SheetContent,
			})
			table.insert(ThemeUpdaters, function()
				descLbl.TextColor3 = Creator.GetThemeProperty("SubText")
			end)
		end

		-- Optional Meta tiles
		if type(card.Meta) == "table" and #card.Meta > 0 then
			local metaCols = (#card.Meta == 1) and 1 or (#card.Meta == 3 and 3 or 2)
			local metaGap = 6
			local tileW = math.floor((innerW - (metaCols - 1) * metaGap) / metaCols)
			local tileH = 42
			local rows = math.ceil(#card.Meta / metaCols)

			local MetaGrid = New("Frame", {
				Size = UDim2.new(1, 0, 0, rows * tileH + (rows - 1) * metaGap),
				BackgroundTransparency = 1,
				LayoutOrder = 3,
				ZIndex = 53,
				Parent = SheetContent,
			}, {
				New("UIGridLayout", {
					CellSize = UDim2.fromOffset(tileW, tileH),
					CellPadding = UDim2.fromOffset(metaGap, metaGap),
					FillDirectionMaxCells = metaCols,
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})

			for i, entry in ipairs(card.Meta) do
				local mLabel = type(entry) == "table" and tostring(entry.Label or entry.Key or "") or ""
				local mVal = type(entry) == "table" and tostring(entry.Value or "") or tostring(entry)
				local mCol = type(entry) == "table" and Creator.ResolveColor(entry.Color) or nil

				local tileStroke = Creator.Stroke("Line", 0, 1, "inner")
				local tile = New("Frame", {
					LayoutOrder = i,
					ZIndex = 53,
					Parent = MetaGrid,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 9) }),
					tileStroke,
					New("UIPadding", {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 5),
						PaddingBottom = UDim.new(0, 5),
					}),
					New("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 1),
					}),
				})

				local mLabelObj = nil
				if mLabel ~= "" then
					mLabelObj = New("TextLabel", {
						Size = UDim2.new(1, 0, 0, 12),
						BackgroundTransparency = 1,
						FontFace = Creator.Font(Enum.FontWeight.Medium),
						TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Creator.TruncateMode,
						Text = mLabel,
						ZIndex = 54,
						Parent = tile,
					})
				end
				local mValObj = New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.Bold),
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Creator.TruncateMode,
					Text = mVal,
					ZIndex = 54,
					Parent = tile,
				})
				table.insert(ThemeUpdaters, function()
					tile.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
					tile.BackgroundTransparency = 0
					tileStroke.Color = Creator.GetThemeProperty("Line")
					if mLabelObj then
						mLabelObj.TextColor3 = Creator.GetThemeProperty("SubText")
					end
					mValObj.TextColor3 = mCol and GetReadableTextColor(mCol) or Creator.GetThemeProperty("Text")
				end)
			end
		end

		-- Action buttons stack (tactile Sheen + 3px physical brick depth on solid CTAs + pure WHITE text!)
		local actionGap = 7
		local rawActionsH = 0
		for i, act in ipairs(actions) do
			local hasDesc = act.Description ~= nil and act.Description ~= ""
			local isSolidRow = act.Solid == true and (Creator.ResolveColor(act.Color) ~= nil or act.Variant ~= nil)
			rawActionsH = rawActionsH + (hasDesc and 50 or 40) + (isSolidRow and 3 or 0)
			if i > 1 then
				rawActionsH = rawActionsH + actionGap
			end
		end

		local ActionScroll = New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, rawActionsH),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollingEnabled = false,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			LayoutOrder = 4,
			ZIndex = 53,
			Parent = SheetContent,
		}, {
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, actionGap),
			}),
			New("UIPadding", {
				Name = "ScrollPad",
				PaddingRight = UDim.new(0, 0),
			}),
		})
		local ActionScrollPad = ActionScroll:FindFirstChild("ScrollPad")

		local function ReflowSheetHeight()
			if sheetClosed then
				return
			end
			local curWinAbs = window.Root.AbsoluteSize
			local curH = curWinAbs.Y > 100 and curWinAbs.Y or winH
			local curMaxSheetH = math.max(180, math.floor(curH - 36))
			local topUsed = innerPad + innerPad
			for _, child in ipairs(SheetContent:GetChildren()) do
				if child:IsA("GuiObject") and child ~= ActionScroll then
					topUsed = topUsed + child.AbsoluteSize.Y + 10
				end
			end
			local maxListH = math.max(44, curMaxSheetH - topUsed)
			local listH = math.min(rawActionsH, maxListH)
			local needsScroll = rawActionsH > (listH + 1)

			ActionScroll.Size = UDim2.new(1, 0, 0, listH)
			ActionScroll.ScrollingEnabled = needsScroll
			ActionScroll.ScrollBarThickness = needsScroll and 3 or 0
			ActionScroll.ScrollBarImageTransparency = needsScroll and 0.72 or 1
			ActionScroll.ScrollBarImageColor3 = Creator.IsLightTheme() and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
			ActionScroll.CanvasSize = UDim2.fromOffset(0, needsScroll and rawActionsH or 0)
			if ActionScrollPad then
				ActionScrollPad.PaddingRight = UDim.new(0, needsScroll and 6 or 0)
			end

			local totalSheetH = math.min(curMaxSheetH, topUsed + listH)
			SheetContainer.Size = UDim2.fromOffset(sheetW, totalSheetH)
		end

		for i, act in ipairs(actions) do
			local actType = act.Type == "Toggle" and "Toggle" or "Button"
			local actDisabled = act.Disabled == true
			local hasDesc = act.Description ~= nil and act.Description ~= ""
			local rowH = hasDesc and 48 or 38
			local variant = act.Variant
			local semanticKey = nil
			if variant == "Primary" or variant == "Accent" then
				semanticKey = "Accent"
			elseif variant == "Success" then
				semanticKey = "Success"
			elseif variant == "Danger" then
				semanticKey = "Danger"
			elseif variant == "Warning" then
				semanticKey = "Warning"
			end
			local customCol = Creator.ResolveColor(act.Color)
			local isSolid = act.Solid == true and (customCol ~= nil or semanticKey ~= nil)
			local depth = isSolid and 3 or 0
			local rowH = (hasDesc and 50 or 40) + depth
			local emphasisTinted = (semanticKey == "Danger" or semanticKey == "Warning" or semanticKey == "Accent") or (customCol ~= nil and actType == "Button")

			local ActBtn = New("TextButton", {
				Size = UDim2.new(1, 0, 0, rowH),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = i,
				ZIndex = 53,
				Parent = ActionScroll,
			})

			local ActLedge = nil
			if isSolid then
				ActLedge = New("Frame", {
					Name = "BrickSide",
					Position = UDim2.fromOffset(0, depth),
					Size = UDim2.new(1, 0, 1, -depth),
					ZIndex = 53,
					Parent = ActBtn,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 10) }),
				})
			end

			local ActStroke = (not isSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil
			local ActFace = New("Frame", {
				Name = "Face",
				Position = UDim2.new(),
				Size = UDim2.new(1, 0, 1, -depth),
				BackgroundTransparency = actDisabled and 0.45 or 0,
				ZIndex = 54,
				Parent = ActBtn,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			})
			if ActStroke then
				ActStroke.Parent = ActFace
			end

			local function resolveActSurfaces(t)
				t = t or Creator.GetTheme()
				local raised = t.Raised
				local hover = t.Hover
				local surfCol = customCol or (semanticKey and t[semanticKey]) or nil
				if isSolid and surfCol then
					local fill, ink = Creator.SolidTone(surfCol, false)
					local high = fill:Lerp(Color3.new(1, 1, 1), 0.28)
					local deep = fill:Lerp(Color3.new(0, 0, 0), 0.42)
					local subInk = Color3.new(1, 1, 1):Lerp(fill, 0.20)
					return fill, high, deep, ink, subInk, ink, fill
				elseif surfCol and emphasisTinted then
					local rest = Creator.MixColor(raised, surfCol, t.Dark and 0.14 or 0.12)
					local high = Creator.MixColor(hover, surfCol, t.Dark and 0.24 or 0.20)
					return rest, high, nil, t.Text, t.SubText, GetReadableTextColor(surfCol), surfCol
				else
					local iconTint = surfCol and GetReadableTextColor(surfCol) or t.SubText
					return raised, hover, nil, t.Text, t.SubText, iconTint, surfCol
				end
			end

			local ActSheen = Creator.Sheen(ActFace, function(t)
				local rest = resolveActSurfaces(t)
				return rest
			end, function(t)
				local _, high = resolveActSurfaces(t)
				return high
			end)

			local textOffsetX = 13
			local rightReserve = actType == "Toggle" and 64 or 32
			local ActIcon = nil
			if act.Icon then
				ActIcon = New("ImageLabel", {
					Size = UDim2.fromOffset(16, 16),
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 13, 0.5, 0),
					BackgroundTransparency = 1,
					ImageTransparency = actDisabled and 0.5 or 0,
					ZIndex = 56,
					Parent = ActFace,
				})
				if ApplyIconSmall(ActIcon, act.Icon, Creator.GetThemeProperty("SubText"), sheetAlive) then
					textOffsetX = 38
				else
					ActIcon:Destroy()
					ActIcon = nil
				end
			end

			local labelStack = New("Frame", {
				Position = UDim2.fromOffset(textOffsetX, 0),
				Size = UDim2.new(1, -(textOffsetX + rightReserve), 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 56,
				Parent = ActFace,
			}, {
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Vertical,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 1),
				}),
			})

			local actTitleLbl = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundTransparency = 1,
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Creator.TruncateMode,
				Text = tostring(act.Title or "Action"),
				TextTransparency = actDisabled and 0.45 or 0,
				ZIndex = 56,
				Parent = labelStack,
			})

			local actDescLbl = nil
			if hasDesc then
				actDescLbl = New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 14),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.Medium),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Creator.TruncateMode,
					Text = tostring(act.Description),
					TextTransparency = actDisabled and 0.45 or 0,
					ZIndex = 56,
					Parent = labelStack,
				})
			end

			if actType == "Toggle" then
				local rawVal = act.Value
				if rawVal == nil then
					rawVal = act.Default
				end
				local state = rawVal == true
				local hovering = false
				local toggleToken = 0

				local Thumb = New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.fromOffset(16, 16),
					Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					ZIndex = 57,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local TrackStroke = Creator.Stroke("Strong", 0.3, 1, "inner")
				local Track = New("Frame", {
					Size = UDim2.fromOffset(42, 22),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					ZIndex = 56,
					Parent = ActFace,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
					TrackStroke,
					Thumb,
				})

				local function applyToggleVisual(smooth, bouncy)
					local _, _, deep, tCol, dCol, iCol, surfCol = resolveActSurfaces()
					local rawActive = surfCol or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
					local activeCol, thumbOn = Creator.SolidTone(rawActive, surfCol == nil and card.Color == nil)
					if ActLedge and deep then
						ActLedge.BackgroundColor3 = deep
					end
					if ActStroke then
						ActStroke.Color = hovering and Creator.GetThemeProperty("Strong") or Creator.GetThemeProperty("Line")
					end
					actTitleLbl.TextColor3 = Creator.ResolveColor(act.TitleColor) or tCol
					if actDescLbl then actDescLbl.TextColor3 = dCol end
					if ActIcon then ActIcon.ImageColor3 = Creator.ResolveColor(act.IconColor) or iCol end
					local targetW = (hovering and not actDisabled) and 19 or 16
					local targetPos = state and UDim2.new(1, -(targetW + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
					local thumbCol = state and thumbOn or Creator.GetThemeProperty("ToggleSlider")
					local trackCol = state and activeCol or Creator.GetThemeProperty("Hover")
					local strokeCol = state and activeCol or Creator.GetThemeProperty("Strong")
					ActSheen.draw()
					if smooth and bouncy and not Creator.IsReducedMotion() then
						toggleToken += 1
						local myTok = toggleToken
						Motion.spring(Track, { BackgroundColor3 = trackCol }, 6.8, 1)
						Motion.spring(TrackStroke, { Color = strokeCol }, 6.8, 1)
						Motion.spring(Thumb, { BackgroundColor3 = thumbCol }, 6.8, 1)
						local stretchPos = state and UDim2.new(1, -25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
						Motion.spring(Thumb, { Position = stretchPos }, 7.5, 0.82)
						Motion.spring(Thumb, { Size = UDim2.fromOffset(22, 14) }, 12.5, 1, function()
							if myTok ~= toggleToken or not Thumb.Parent then
								return
							end
							local endW = (hovering and not actDisabled) and 19 or 16
							Motion.spring(Thumb, { Size = UDim2.fromOffset(endW, 16) }, 6.2, 0.62)
							Motion.spring(Thumb, { Position = state and UDim2.new(1, -(endW + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 6.5, 0.72)
						end)
					elseif smooth then
						Motion.spring(Track, { BackgroundColor3 = trackCol }, 7, 1)
						Motion.spring(TrackStroke, { Color = strokeCol }, 7, 1)
						Motion.spring(Thumb, { Position = targetPos, Size = UDim2.fromOffset(targetW, 16), BackgroundColor3 = thumbCol }, 7.5, 0.78)
					else
						Track.BackgroundColor3 = trackCol
						TrackStroke.Color = strokeCol
						Thumb.Position = targetPos
						Thumb.Size = UDim2.fromOffset(targetW, 16)
						Thumb.BackgroundColor3 = thumbCol
					end
				end

				table.insert(ThemeUpdaters, function()
					applyToggleVisual(false, false)
				end)

				if not actDisabled then
					ConnectInto(sheetConns, ActBtn.MouseEnter, function(x)
						hovering = true
						ActSheen.move(x)
						ActSheen.hover(true)
						applyToggleVisual(true, false)
					end)
					ConnectInto(sheetConns, ActBtn.MouseMoved, function(x)
						ActSheen.move(x)
					end)
					ConnectInto(sheetConns, ActBtn.MouseLeave, function()
						hovering = false
						ActSheen.hover(false)
						Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.65)
						applyToggleVisual(true, false)
					end)
					ConnectInto(sheetConns, ActBtn.InputBegan, function(input)
						if Overlay.IsPress(input) then
							ActSheen.press(input.Position.X)
							Motion.spring(ActFace, { Position = UDim2.fromOffset(0, 1) }, 14, 1)
						end
					end)
					ConnectInto(sheetConns, ActBtn.InputEnded, function(input)
						if Overlay.IsPress(input) then
							Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.58)
						end
					end)
					ConnectInto(sheetConns, ActBtn.Activated, function()
						state = not state
						act.Value = state
						applyToggleVisual(true, true)
						if act.Callback then
							Library:SafeCallback(act.Callback, state, card, card.Data, function()
								SheetObj:Close()
							end)
						end
						if Grid.OnAction then
							Library:SafeCallback(Grid.OnAction, act, card, card.Data, state)
						end
					end)
				end
			else
				local RightArrow = New("ImageLabel", {
					Size = UDim2.fromOffset(14, 14),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					BackgroundTransparency = 1,
					ImageTransparency = actDisabled and 0.65 or 0.12,
					ZIndex = 56,
					Parent = ActFace,
				})
				ApplyIconSmall(RightArrow, "chevron-right", Creator.GetThemeProperty("SubText"), sheetAlive)

				local hovering = false
				local function applyBtnVisual()
					local _, _, deep, tCol, dCol, iCol, surfCol = resolveActSurfaces()
					if ActLedge and deep then
						ActLedge.BackgroundColor3 = deep
					end
					if ActStroke then
						ActStroke.Color = hovering and Creator.GetThemeProperty("Strong") or Creator.GetThemeProperty("Line")
					end
					actTitleLbl.TextColor3 = Creator.ResolveColor(act.TitleColor) or tCol
					if actDescLbl then actDescLbl.TextColor3 = dCol end
					if ActIcon then ActIcon.ImageColor3 = Creator.ResolveColor(act.IconColor) or iCol end
					RightArrow.ImageColor3 = isSolid and tCol or (surfCol and GetReadableTextColor(surfCol) or Creator.GetThemeProperty("SubText"))
					ActSheen.draw()
				end

				table.insert(ThemeUpdaters, applyBtnVisual)

				if not actDisabled then
					ConnectInto(sheetConns, ActBtn.MouseEnter, function(x)
						hovering = true
						ActSheen.move(x)
						ActSheen.hover(true)
						applyBtnVisual()
						Motion.spring(RightArrow, { Position = UDim2.new(1, -9, 0.5, 0) }, 7, 0.78)
					end)
					ConnectInto(sheetConns, ActBtn.MouseMoved, function(x)
						ActSheen.move(x)
					end)
					ConnectInto(sheetConns, ActBtn.MouseLeave, function()
						hovering = false
						ActSheen.hover(false)
						applyBtnVisual()
						Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.65)
						Motion.spring(RightArrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 6.5, 0.82)
					end)
					ConnectInto(sheetConns, ActBtn.InputBegan, function(input)
						if Overlay.IsPress(input) then
							ActSheen.press(input.Position.X)
							Motion.spring(ActFace, { Position = UDim2.fromOffset(0, isSolid and 2 or 1) }, 14, 1)
						end
					end)
					ConnectInto(sheetConns, ActBtn.InputEnded, function(input)
						if Overlay.IsPress(input) then
							Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.58)
						end
					end)
					ConnectInto(sheetConns, ActBtn.Activated, function()
						local closeFn = function()
							SheetObj:Close()
						end
						if act.Callback then
							Library:SafeCallback(act.Callback, card, card.Data, closeFn)
						end
						if Grid.OnAction then
							Library:SafeCallback(Grid.OnAction, act, card, card.Data)
						end
						if act.CloseOnClick ~= false then
							SheetObj:Close()
						end
					end)
				end
			end
		end

		SheetObj._RefreshTheme()
		ReflowSheetHeight()
		ConnectInto(sheetConns, SheetContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"), ReflowSheetHeight)
		ConnectInto(sheetConns, window.Root:GetPropertyChangedSignal("AbsoluteSize"), ReflowSheetHeight)

		overlayPop = Overlay.Push(function()
			SheetObj:Close()
		end)

		ConnectInto(sheetConns, TintFrame.Activated, function()
			SheetObj:Close()
		end)

		if Creator.IsReducedMotion() then
			TintFrame.BackgroundTransparency = 0.54
			SheetShadow.ImageTransparency = 0.56
			SheetContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
		else
			-- Transient CanvasGroup for atomic fade-in; detaches immediately on completion for razor-sharp native Frame text!
			AnimToken = AnimToken + 1
			local myOpenToken = AnimToken
			local fg = AttachFadeGroup(1)
			local openTween = Creator.Tween(fg, { GroupTransparency = 0 }, Creator.Motion.Entrance)
			Creator.Tween(TintFrame, { BackgroundTransparency = 0.54 }, Creator.Motion.Entrance)
			Creator.Tween(SheetShadow, { ImageTransparency = 0.56 }, Creator.Motion.Entrance)
			Creator.Tween(SheetContainer, {
				Position = UDim2.new(0.5, 0, 0.5, 0),
			}, Creator.Motion.Entrance)
			local function finishOpen()
				if myOpenToken == AnimToken and not sheetClosed then
					DetachFadeGroup()
				end
			end
			if openTween then
				openTween.Completed:Connect(finishOpen)
			end
			task.delay(0.32, finishOpen)
		end
	end

	local function MatchesCriteria(card)
		if Grid.SearchFilter ~= "" then
			local needle = string.lower(Grid.SearchFilter)
			local hay = string.lower(
				(card.Title or "")
				.. "\n" .. (card.Subtitle or "")
				.. "\n" .. StripRichText(card.Description)
				.. "\n" .. (card.Badge and card.Badge.Text or "")
			)
			if not string.find(hay, needle, 1, true) then
				return false
			end
		end

		if RawFilters and Grid.ActiveFilter ~= nil and Grid.ActiveFilter ~= "All" then
			if Grid.MatchFilter then
				local ok, matched = pcall(Grid.MatchFilter, card, Grid.ActiveFilter)
				if not ok then
					Library:SafeCallback(function() error(matched, 0) end)
				elseif not matched then
					return false
				end
			else
				local target = string.lower(tostring(Grid.ActiveFilter))
				local candidate = card.Filter or card.Category or card.Rarity or card.Tag
				local found = false
				if candidate ~= nil and string.lower(tostring(candidate)) == target then
					found = true
				end
				if not found and card.Subtitle and string.find(string.lower(card.Subtitle), target, 1, true) then
					found = true
				end
				if not found and card.Badge and card.Badge.Text and string.find(string.lower(card.Badge.Text), target, 1, true) then
					found = true
				end
				if not found then
					return false
				end
			end
		end

		if Grid.FilterFn then
			local ok, matched = pcall(Grid.FilterFn, card)
			if not ok then
				Library:SafeCallback(function() error(matched, 0) end)
			elseif not matched then
				return false
			end
		end

		return true
	end

	local function ApplyOrderAndFilter()
		local ordered = {}
		for i, card in ipairs(Grid.Cards) do
			ordered[i] = card
		end
		local hasSort = type(Grid.SortFn) == "function"
		if hasSort then
			table.sort(ordered, Grid.SortFn)
		end
		for i, card in ipairs(ordered) do
			card._Matches = MatchesCriteria(card)
			if card.Frame then
				card.Frame.LayoutOrder = hasSort and i or (card.LayoutOrder ~= nil and card.LayoutOrder or i)
				card.Frame.Visible = card._Matches
			end
		end
	end

	function Grid:Refresh(slideDir)
		if Destroyed then
			return
		end
		ApplyOrderAndFilter()
		ReflowLayout()
		if type(slideDir) == "number" and slideDir ~= 0 and GridClip.Visible and not Creator.IsReducedMotion() then
			Motion.unwrap(GridFrame)
			Motion.enter(GridFrame, { shift = Vector2.new(slideDir * 34, 0), speed = 5.8, bleed = 0 })
		end
	end

	local function CreateCardInternal(cardConfig, deferRefresh)
		cardConfig = cardConfig or {}
		NextAutoId = NextAutoId + 1
		local id = cardConfig.Id ~= nil and cardConfig.Id or ("card_" .. tostring(NextAutoId))

		if Grid.CardById[id] then
			local oldCard = Grid.CardById[id]
			if ActiveSheet and ActiveSheet.Card == oldCard then
				CloseActiveSheet(true)
			end
			for i = #Grid.Cards, 1, -1 do
				if Grid.Cards[i] == oldCard then
					table.remove(Grid.Cards, i)
					break
				end
			end
			oldCard:Destroy(true)
		end

		local cardConns = {}
		local card = {
			Id = id,
			Title = tostring(cardConfig.Title or "Item"),
			Subtitle = cardConfig.Subtitle ~= nil and tostring(cardConfig.Subtitle) or nil,
			Description = cardConfig.Description ~= nil and tostring(cardConfig.Description) or nil,
			Image = cardConfig.Image or cardConfig.Icon,
			ImageColor = Creator.ResolveColor(cardConfig.ImageColor),
			Color = Creator.ResolveColor(cardConfig.Color or cardConfig.RarityColor or cardConfig.Accent),
			TitleColor = Creator.ResolveColor(cardConfig.TitleColor),
			SubtitleColor = Creator.ResolveColor(cardConfig.SubtitleColor),
			Badge = NormalizeBadge(cardConfig.Badge, cardConfig.BadgeColor),
			Selected = cardConfig.Selected == true,
			Locked = cardConfig.Locked == true,
			Meta = cardConfig.Meta,
			Filter = cardConfig.Filter or cardConfig.Category or cardConfig.Rarity or cardConfig.Tag,
			Category = cardConfig.Category,
			Rarity = cardConfig.Rarity,
			Tag = cardConfig.Tag,
			Data = cardConfig.Data,
			Callback = cardConfig.Callback,
			Actions = cardConfig.Actions,
			OpenActionsOnClick = cardConfig.OpenActionsOnClick,
			LayoutOrder = cardConfig.LayoutOrder,
			_Matches = true,
			_Hovering = false,
			_Pressing = false,
			_Destroyed = false,
			_LastStrokeAlpha = nil,
		}

		local SelectedStroke = Creator.Stroke(nil, 0, 1, "inner")

		local MediaImg = New("ImageLabel", {
			Name = "CardMediaImage",
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		})

		local MediaFallback = New("TextLabel", {
			Name = "CardMediaFallback",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 18,
			TextColor3 = GetReadableTextColor(card.Color),
			ZIndex = 4,
		})

		local BadgeConstraint = New("UISizeConstraint", {
			MaxSize = Vector2.new(96, 21),
		})

		local BadgeDot = New("Frame", {
			Size = UDim2.fromOffset(6, 6),
			LayoutOrder = 1,
			ZIndex = 7,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local BadgeLabel = New("TextLabel", {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 10,
			Text = "",
			LayoutOrder = 2,
			ZIndex = 7,
		})

		local BadgeStroke = Creator.Stroke(nil, 0, 1, "inner")
		local BadgeFrame = New("Frame", {
			Name = "CardBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -11, 0, 12),
			Size = UDim2.fromOffset(0, 21),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0,
			ClipsDescendants = true,
			Visible = false,
			ZIndex = 6,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 6) }),
			BadgeStroke,
			BadgeConstraint,
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 6),
				PaddingRight = UDim.new(0, 7),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			BadgeDot,
			BadgeLabel,
		})

		local LockIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 7,
		})

		local LockStroke = Creator.Stroke(nil, 0, 1, "inner")
		local LockFrame = New("Frame", {
			Name = "CardLock",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -11, 0, 36),
			Size = UDim2.fromOffset(21, 21),
			BackgroundTransparency = 0,
			Visible = false,
			ZIndex = 6,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 6) }),
			LockStroke,
			LockIcon,
		})

		local SelectedBadgeStroke = Creator.Stroke(nil, 0, 1.5, "outer")
		SelectedBadgeStroke.Color = Color3.fromRGB(32, 31, 36)

		local SelectedCheckIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 8,
		})

		local SelectedBadge = New("Frame", {
			Name = "CardSelectedCheck",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(47, 47),
			Size = UDim2.fromOffset(16, 16),
			Visible = false,
			ZIndex = 7,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			SelectedBadgeStroke,
			SelectedCheckIcon,
		})

		local WellStroke = Creator.Stroke(nil, 0, 1, "inner")
		local MediaWell = New("Frame", {
			Name = "CardMediaWell",
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.fromOffset(11, 11),
			ZIndex = 3,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			WellStroke,
			MediaImg,
			MediaFallback,
		})

		local TitleLabel = New("TextLabel", {
			Name = "CardTitle",
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			LayoutOrder = 1,
			ZIndex = 4,
		})

		local SubLabel = New("TextLabel", {
			Name = "CardSubtitle",
			Size = UDim2.new(1, 0, 0, 15),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			LayoutOrder = 2,
			ZIndex = 4,
		})

		local TextLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		})

		local TextHolder = New("Frame", {
			Name = "CardText",
			Position = UDim2.fromOffset(11, 60),
			Size = UDim2.new(1, -22, 1, -70),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			TextLayout,
			TitleLabel,
			SubLabel,
		})

		local CardLedge = New("Frame", {
			Name = "CardLedge",
			Position = UDim2.fromOffset(0, 2),
			Size = UDim2.new(1, 0, 1, -2),
			ZIndex = 1,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 12) }),
		})

		local CardFace = New("Frame", {
			Name = "CardFace",
			Position = UDim2.new(),
			Size = UDim2.new(1, 0, 1, -2),
			ZIndex = 2,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 12) }),
			SelectedStroke,
			MediaWell,
			BadgeFrame,
			LockFrame,
			SelectedBadge,
			TextHolder,
		})

		local CardSheen = Creator.Sheen(CardFace, function()
			local restBg = GetCardSurfacePalette(card)
			return restBg
		end, function()
			local _, highBg = GetCardSurfacePalette(card)
			return highBg
		end)

		local CardBtn = New("TextButton", {
			Name = "Card_" .. tostring(id),
			Size = GridLayout.CellSize,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 1,
			Parent = GridFrame,
		}, {
			CardLedge,
			CardFace,
		})

		card.Frame = CardBtn
		card._Ledge = CardLedge
		card._Face = CardFace
		card._Sheen = CardSheen
		card._SelectedStroke = SelectedStroke
		card._MediaWell = MediaWell
		card._WellStroke = WellStroke
		card._MediaImg = MediaImg
		card._MediaFallback = MediaFallback
		card._BadgeFrame = BadgeFrame
		card._BadgeStroke = BadgeStroke
		card._BadgeDot = BadgeDot
		card._BadgeLabel = BadgeLabel
		card._BadgeConstraint = BadgeConstraint
		card._LockFrame = LockFrame
		card._LockStroke = LockStroke
		card._LockIcon = LockIcon
		card._SelectedBadge = SelectedBadge
		card._SelectedBadgeStroke = SelectedBadgeStroke
		card._SelectedCheckIcon = SelectedCheckIcon
		card._TextHolder = TextHolder
		card._TextLayout = TextLayout
		card._TitleLabel = TitleLabel
		card._SubLabel = SubLabel

		local iconPx = (CurrentMediaH <= 44) and 20 or math.clamp(math.floor(CurrentMediaH * 0.44), 22, 34)
		card._IsIcon = ApplyMedia(MediaImg, MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
			return not card._Destroyed and not Destroyed
		end, iconPx)
		ApplyCardVisuals(card, false)

		ConnectInto(cardConns, CardBtn.MouseEnter, function(x)
			if not Creator.CanHover() then
				return
			end
			card._Hovering = true
			CardSheen.move(x)
			CardSheen.hover(true)
			ApplyCardVisuals(card, true)
			if card._IsIcon and MediaImg and CurrentMediaH <= 44 then
				Motion.spring(MediaImg, { Size = UDim2.fromOffset(22, 22) }, 7, 0.65)
			end
		end)
		ConnectInto(cardConns, CardBtn.MouseMoved, function(x)
			if Creator.CanHover() then
				CardSheen.move(x)
			end
		end)
		ConnectInto(cardConns, CardBtn.MouseLeave, function()
			card._Hovering = false
			card._Pressing = false
			CardSheen.hover(false)
			Motion.spring(CardFace, { Position = UDim2.new() }, 6.5, 0.62)
			ApplyCardVisuals(card, true)
			if card._IsIcon and MediaImg and CurrentMediaH <= 44 then
				Motion.spring(MediaImg, { Size = UDim2.fromOffset(20, 20) }, 6.5, 0.8)
			end
		end)
		ConnectInto(cardConns, CardBtn.InputBegan, function(input)
			if Overlay.IsPress(input) then
				card._Pressing = true
				CardSheen.press(input.Position.X)
				Motion.spring(CardFace, { Position = UDim2.fromOffset(0, 2) }, 14, 1)
			end
		end)
		ConnectInto(cardConns, CardBtn.InputEnded, function(input)
			if Overlay.IsPress(input) then
				card._Pressing = false
				Motion.spring(CardFace, { Position = UDim2.new() }, 6.5, 0.58)
			end
		end)
		ConnectInto(cardConns, CardBtn.Activated, function()
			card._Pressing = false
			if card.OpenActionsOnClick == false then
				if card.Callback then
					Library:SafeCallback(card.Callback, card, card.Data)
				elseif Grid.OnCardClick then
					Library:SafeCallback(Grid.OnCardClick, card, card.Data)
				end
				return
			end
			OpenCardSheet(card)
		end)
		ConnectInto(cardConns, CardBtn.MouseButton2Click, function()
			if card.OpenActionsOnClick == false then
				OpenCardSheet(card)
			end
		end)

		local function refreshCardMedia()
			local px = math.clamp(math.floor(CurrentMediaH * 0.48), 28, 42)
			card._IsIcon = ApplyMedia(MediaImg, MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
				return not card._Destroyed and not Destroyed
			end, px)
		end

		function card:SetTitle(text)
			card.Title = tostring(text or "")
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetSubtitle(text)
			card.Subtitle = text ~= nil and tostring(text) or nil
			ApplyCardVisuals(card, false)
			ScheduleReflow()
			return card
		end

		function card:SetDescription(text)
			card.Description = text ~= nil and tostring(text) or nil
			return card
		end

		function card:SetImage(imageOrIcon, imageColor)
			card.Image = imageOrIcon
			if imageColor == false then
				card.ImageColor = nil
			elseif imageColor ~= nil then
				card.ImageColor = Creator.ResolveColor(imageColor)
			end
			refreshCardMedia()
			ScheduleReflow()
			return card
		end

		function card:SetColor(color)
			if color == false or color == nil then
				card.Color = nil
			else
				card.Color = Creator.ResolveColor(color)
			end
			refreshCardMedia()
			ApplyCardVisuals(card, true)
			return card
		end

		function card:SetBadge(badgeOrText, color)
			card.Badge = NormalizeBadge(badgeOrText, color)
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetSelected(selected)
			card.Selected = selected == true
			ApplyCardVisuals(card, true)
			return card
		end

		function card:SetLocked(locked)
			card.Locked = locked == true
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetMeta(meta)
			card.Meta = meta
			return card
		end

		function card:SetActions(actionsOrFn)
			card.Actions = actionsOrFn
			return card
		end

		function card:AddAction(actionConfig)
			if type(card.Actions) ~= "table" then
				card.Actions = {}
			end
			table.insert(card.Actions, actionConfig)
			return card
		end

		function card:Update(patch)
			if type(patch) ~= "table" then
				return card
			end
			if patch.Title ~= nil then card.Title = tostring(patch.Title) end
			if patch.Subtitle == false then
				card.Subtitle = nil
			elseif patch.Subtitle ~= nil then
				card.Subtitle = tostring(patch.Subtitle)
			end
			if patch.Description == false then
				card.Description = nil
			elseif patch.Description ~= nil then
				card.Description = tostring(patch.Description)
			end
			if patch.Color == false then
				card.Color = nil
			elseif patch.Color ~= nil then
				card.Color = Creator.ResolveColor(patch.Color)
			end
			if patch.TitleColor == false then
				card.TitleColor = nil
			elseif patch.TitleColor ~= nil then
				card.TitleColor = Creator.ResolveColor(patch.TitleColor)
			end
			if patch.SubtitleColor == false then
				card.SubtitleColor = nil
			elseif patch.SubtitleColor ~= nil then
				card.SubtitleColor = Creator.ResolveColor(patch.SubtitleColor)
			end
			if patch.ImageColor == false then
				card.ImageColor = nil
			elseif patch.ImageColor ~= nil then
				card.ImageColor = Creator.ResolveColor(patch.ImageColor)
			end
			if patch.Badge ~= nil then card.Badge = NormalizeBadge(patch.Badge, patch.BadgeColor) end
			if patch.Selected ~= nil then card.Selected = patch.Selected == true end
			if patch.Locked ~= nil then card.Locked = patch.Locked == true end
			if patch.Meta ~= nil then card.Meta = patch.Meta end
			if patch.Data ~= nil then card.Data = patch.Data end
			if patch.Actions ~= nil then card.Actions = patch.Actions end
			if patch.Image ~= nil or patch.Icon ~= nil then
				local nextImg = patch.Image ~= nil and patch.Image or patch.Icon
				if nextImg == false then
					card.Image = nil
				else
					card.Image = nextImg
				end
				refreshCardMedia()
			elseif patch.Color ~= nil then
				refreshCardMedia()
			end
			ApplyCardVisuals(card, true)
			ScheduleReflow()
			return card
		end

		function card:OpenActions()
			OpenCardSheet(card)
			return card
		end

		function card:Destroy(skipRefresh)
			if card._Destroyed then
				return
			end
			card._Destroyed = true
			if ActiveSheet and ActiveSheet.Card == card then
				CloseActiveSheet(true)
			end
			DisconnectAll(cardConns)
			if Grid.CardById[card.Id] == card then
				Grid.CardById[card.Id] = nil
			end
			if not skipRefresh then
				for i = #Grid.Cards, 1, -1 do
					if Grid.Cards[i] == card then
						table.remove(Grid.Cards, i)
						break
					end
				end
			end
			if card.Frame and card.Frame.Parent then
				card.Frame:Destroy()
			end
			if not skipRefresh and not Destroyed then
				Grid:Refresh()
			end
		end

		table.insert(Grid.Cards, card)
		Grid.CardById[id] = card

		if not deferRefresh then
			Grid:Refresh()
		end
		return card
	end

	local function ClearCardsInternal()
		CloseActiveSheet(true)
		-- O(n) teardown without repeated table.remove shifts
		for i = 1, #Grid.Cards do
			Grid.Cards[i]:Destroy(true)
		end
		table.clear(Grid.Cards)
		table.clear(Grid.CardById)
	end

	function Grid:AddCard(cardConfig)
		return CreateCardInternal(cardConfig, false)
	end

	function Grid:AddCards(list)
		if type(list) ~= "table" then
			return {}
		end
		local added = {}
		for _, cfg in ipairs(list) do
			table.insert(added, CreateCardInternal(cfg, true))
		end
		Grid:Refresh()
		return added
	end

	function Grid:Clear()
		ClearCardsInternal()
		Grid:Refresh()
	end

	function Grid:SetCards(list)
		ClearCardsInternal()
		if type(list) == "table" then
			for _, cfg in ipairs(list) do
				CreateCardInternal(cfg, true)
			end
		end
		Grid:Refresh()
	end
	Grid.SetItems = Grid.SetCards

	function Grid:RemoveCard(idOrCard)
		local target = type(idOrCard) == "table" and idOrCard or Grid.CardById[idOrCard]
		if target and target.Destroy then
			target:Destroy(false)
		end
	end

	function Grid:GetCard(id)
		return Grid.CardById[id]
	end

	function Grid:GetCards()
		local copy = {}
		for i, c in ipairs(Grid.Cards) do
			copy[i] = c
		end
		return copy
	end

	function Grid:SetSearch(text)
		text = tostring(text or "")
		Grid.SearchFilter = text
		if SearchBox then
			SearchBox.Text = text
		else
			Grid:Refresh()
		end
	end

	function Grid:SetFilter(value)
		local prevIdx = RawFilters and GetFilterIndex(Grid.ActiveFilter) or 1
		local nextIdx = RawFilters and GetFilterIndex(value) or 1
		local dir = (nextIdx >= prevIdx) and 1 or -1
		local changed = (Grid.ActiveFilter ~= value)
		Grid.ActiveFilter = value
		if RawFilters then
			UpdateFilterPillVisuals(false)
		end
		Grid:Refresh(changed and dir or 0)
	end

	function Grid:SetFilterFn(fn)
		Grid.FilterFn = fn
		Grid:Refresh()
	end

	function Grid:SetSort(fn)
		Grid.SortFn = fn
		Grid:Refresh()
	end

	function Grid:GetColumns()
		return Grid.Columns
	end

	function Grid:SetMinCardWidth(w)
		Grid.MinCardWidth = math.max(76, tonumber(w) or 116)
		Grid:Refresh()
	end

	function Grid:SetColumns(cols)
		Grid.FixedColumns = (type(cols) == "number" and cols >= 1) and math.floor(cols) or nil
		Grid:Refresh()
	end

	function Grid:SetGap(gap)
		Grid.Gap = math.max(0, tonumber(gap) or 8)
		Grid:Refresh()
	end

	function Grid:OpenCardActions(idOrCard)
		local target = type(idOrCard) == "table" and idOrCard or Grid.CardById[idOrCard]
		if target then
			OpenCardSheet(target)
		end
	end

	function Grid:Destroy()
		if Destroyed then
			return
		end
		Destroyed = true
		DisconnectAll(GridConns)
		ClearCardsInternal()
		Creator.Registry[RootFrame] = nil
		local destroyTarget = OuterSlot or RootFrame
		if destroyTarget and destroyTarget.Parent then
			destroyTarget:Destroy()
		end
		if Idx ~= nil then
			Library.Options[Idx] = nil
		end
	end

	local initialCards = Config.Cards or Config.Items
	if type(initialCards) == "table" and #initialCards > 0 then
		for _, cfg in ipairs(initialCards) do
			CreateCardInternal(cfg, true)
		end
	end
	Grid:Refresh()

	if Idx ~= nil then
		Library.Options[Idx] = Grid
	end
	return Grid
end

return Element
