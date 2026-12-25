-- Tactile spring-animated ProgressBar element (`AddProgressBar`, v2) with smoothly width-animated
-- readout pill, rolling tabular RobotoMono digits, semantic/section tint, and live updates.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "ProgressBar"

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}
	assert(Config.Title, "ProgressBar - Missing Title")

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local SectionAccent = Creator.ResolveColor(Config.Color or Config.Accent or Config.AccentColor) or self.AccentColor
	local FormatFn = type(Config.Format) == "function" and Config.Format or nil
	local Suffix = Config.Suffix and tostring(Config.Suffix) or ""
	local ShowPercent = Config.ShowPercent ~= false

	local Bar = {
		Value = tonumber(Config.Value) or 0,
		Max = math.max(1e-6, tonumber(Config.Max) or 100),
		Type = "ProgressBar",
	}

	local padX = InSection and 16 or 12
	local padY = InSection and 13 or 10

	local TitleLabel = New("TextLabel", {
		Name = "_ElementTitle",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = tostring(Config.Title or ""),
		RichText = true,
		TextSize = 15,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, -76, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})

	local readoutFont = Creator.Font(Enum.FontWeight.SemiBold)

	-- Invisible fixed-width measure label reads exact TextBounds.X reliably (no AutomaticSize lag!)
	-- so ReadoutPill glides smoothly wider/narrower to the left via analytical spring.
	local MeasureLabel = New("TextLabel", {
		Name = "_ReadoutMeasure",
		FontFace = readoutFont,
		Text = "0%",
		TextSize = 14,
		TextWrapped = false,
		TextTransparency = 1,
		Size = UDim2.fromOffset(300, 22),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})

	local ReadoutRoller = Creator.NumberRoller({
		Name = "ReadoutRoller",
		Text = "0%",
		TextSize = 14,
		Height = 22,
		FontFace = readoutFont,
		Align = Enum.TextXAlignment.Center,
		ColorRole = "Text",
		AutoWidth = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -6, 0, 22),
		ZIndex = 5,
	})

	local ReadoutPill = New("Frame", {
		Name = "ReadoutPill",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(46, 26),
		ClipsDescendants = true,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
		Creator.Stroke("Line", 0, 1, "inner"),
		ReadoutRoller.Root,
	})

	local HeaderRow = New("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
	}, {
		MeasureLabel,
		TitleLabel,
		ReadoutPill,
	})

	local pillWidthReady = false
	local pendingInstantWidth = true
	local lastTargetPillW = 46

	local function syncPillWidth(instant)
		local tb = MeasureLabel.TextBounds.X
		local scale = math.max(Creator.Scale, 0.25)
		local rawW = tb > 0 and (tb / scale) or (#tostring(MeasureLabel.Text or "") * 8.2)
		if rawW <= 0 then
			return
		end
		local targetW = math.max(44, math.ceil(rawW) + 20)
		local snap = instant == true or (not pillWidthReady) or Creator.IsReducedMotion()
		pillWidthReady = true
		if targetW == lastTargetPillW and not snap then
			return
		end
		lastTargetPillW = targetW
		TitleLabel.Size = UDim2.new(1, -(targetW + 14), 0, 20)
		if snap then
			Motion.set(ReadoutPill, { Size = UDim2.fromOffset(targetW, 26) })
		else
			Motion.spring(ReadoutPill, { Size = UDim2.fromOffset(targetW, 26) }, 4.2, 1.0)
		end
	end

	MeasureLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
		syncPillWidth(pendingInstantWidth)
		pendingInstantWidth = false
	end)
	task.defer(function()
		syncPillWidth(true)
		pendingInstantWidth = false
	end)
	Creator.OverflowHint(HeaderRow, TitleLabel)

	local HasDesc = (Config.Description ~= nil and Config.Description ~= "")
	local DescLabel = New("TextLabel", {
		Name = "_ElementDesc",
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		Text = HasDesc and tostring(Config.Description) or "",
		RichText = true,
		TextSize = 14,
		LineHeight = 1.18,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = HasDesc,
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local Fill = New("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 5,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, {
		Creator.Round(),
	})

	local Track = New("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 8),
		ClipsDescendants = true,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Round(),
		Creator.Stroke("Line", 0.15, 1, "inner"),
		Fill,
	})

	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, {
		Creator.Pad(padY, padX, padY, padX),
		Creator.List("y", 7),
		HeaderRow,
		DescLabel,
		Track,
	})

	local Children = { Body }
	if InSection then
		table.insert(Children, New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		}))
	else
		table.insert(Children, Creator.Corner(Creator.Radius.Control))
		table.insert(Children, Creator.Stroke("Line", 0, 1, "inner"))
	end

	local RootFrame = New("Frame", {
		Name = "ProgressBar_" .. tostring(Config.Title),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = InSection and 1 or 0,
		LayoutOrder = 0,
		Parent = self.Container,
		ThemeTag = not InSection and { BackgroundColor3 = "Raised" } or nil,
	}, Children)

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	if Config.TitleColor then
		Creator.ApplyCustomColor(TitleLabel, "TextColor3", Config.TitleColor, "Text")
	end
	if Config.DescriptionColor then
		Creator.ApplyCustomColor(DescLabel, "TextColor3", Config.DescriptionColor, "SubText")
	end

	local function formatReadout(val, maxVal, pct)
		if FormatFn then
			local ok, str = pcall(FormatFn, val, maxVal, pct)
			if ok and str ~= nil then
				return tostring(str)
			end
		end
		if ShowPercent then
			local pctNum = pct * 100
			if math.abs(pctNum - math.floor(pctNum + 0.5)) < 0.05 then
				return string.format("%d%%", math.floor(pctNum + 0.5))
			end
			return string.format("%.1f%%", pctNum)
		end
		return tostring(val) .. Suffix .. " / " .. tostring(maxVal) .. Suffix
	end

	function Bar:SetValue(value, maxVal, instant)
		if maxVal ~= nil then
			Bar.Max = math.max(1e-6, tonumber(maxVal) or Bar.Max)
		end
		Bar.Value = math.clamp(tonumber(value) or 0, 0, Bar.Max)
		local pct = math.clamp(Bar.Value / Bar.Max, 0, 1)
		local nextStr = formatReadout(Bar.Value, Bar.Max, pct)
		pendingInstantWidth = (instant == true)
		MeasureLabel.Text = nextStr
		-- Defer 1 tick if TextBounds hasn't refreshed yet so we measure the NEW text, not the old one
		task.defer(function()
			if MeasureLabel and MeasureLabel.Parent then
				syncPillWidth(pendingInstantWidth)
				pendingInstantWidth = false
			end
		end)
		ReadoutRoller.Set(nextStr, nil, nil, instant)
		if instant or Creator.IsReducedMotion() then
			Motion.set(Fill, { Size = UDim2.fromScale(pct, 1) })
		else
			Motion.spring(Fill, { Size = UDim2.fromScale(pct, 1) }, Motion.Preset.Smooth)
		end
	end

	function Bar:SetProgress(pct, instant)
		pct = math.clamp(tonumber(pct) or 0, 0, 1)
		Bar:SetValue(pct * Bar.Max, Bar.Max, instant)
	end

	function Bar:SetTitle(text)
		TitleLabel.Text = tostring(text or "")
	end

	function Bar:SetDesc(text)
		local str = text ~= nil and tostring(text) or ""
		DescLabel.Text = str
		DescLabel.Visible = str ~= ""
	end

	function Bar:SetColor(color)
		local resolved = Creator.ResolveColor(color)
		SectionAccent = resolved
		if resolved then
			Creator.ApplyCustomColor(Fill, "BackgroundColor3", resolved, "Accent", true)
		else
			Creator.Paint(Fill, "BackgroundColor3", "Accent", 7)
		end
	end

	function Bar:Destroy()
		if RootFrame and RootFrame.Parent then
			RootFrame:Destroy()
		end
		if Idx and self.Library and self.Library.Options then
			self.Library.Options[Idx] = nil
		end
	end

	Bar.Frame = RootFrame
	Creator.AttachOrderMethods(Bar, RootFrame)
	Bar:SetValue(Bar.Value, Bar.Max, true)

	if Idx and self.Library and self.Library.Options then
		self.Library.Options[Idx] = Bar
	end
	return Bar
end

return Element
