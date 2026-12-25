-- Script Creator sliding-pill Segmented control element (`AddSegmented`).
-- Supports optional per-option soft semantic tonal tints (`Color` / `ValueColors` / `ValueIcons`)
-- and works standalone or inside Sections/Rows with SaveManager support.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)
local Themes = require(Root.Themes)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Segmented"

local SEMANTIC_TOKENS = {
	Success = "Success",
	Warning = "Warning",
	Danger = "Danger",
	Info = "Info",
	Accent = "Accent",
	Primary = "Accent",
}

local function parseColorSpec(rawColor)
	if rawColor == nil then
		return nil, nil
	end
	if type(rawColor) == "string" then
		local tok = SEMANTIC_TOKENS[rawColor]
		if tok then
			return nil, tok
		end
	end
	return Creator.ResolveColor(rawColor), nil
end

local function resolveColorSpec(color, token, t)
	if color then
		return color
	end
	if token and t then
		return t[token]
	end
	return nil
end

local function readableToneText(tone, t)
	if not tone then
		return t.Text
	end
	local baseSurf = t.Dark and t.Panel or t.Raised
	local pillFill = baseSurf:Lerp(tone, t.Dark and 0.24 or 0.16)
	if Themes.Contrast(tone, pillFill) >= 4.5 then
		return tone
	end
	local target = t.Dark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = tone:Lerp(target, step / 12)
		if Themes.Contrast(cand, pillFill) >= 4.6 then
			return cand
		end
	end
	return tone:Lerp(target, 0.5)
end

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Segmented - Missing Title")
	assert(type(Config.Values) == "table" and #Config.Values > 0, "Segmented - Missing Values")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local TintInactive = Config.TintInactive == true

	local normalized = {}
	for _, raw in ipairs(Config.Values) do
		if type(raw) == "table" then
			local id = raw.Value ~= nil and raw.Value or (raw.Id or raw.Label or raw.Title)
			local rawCol = raw.Color or raw.TextColor or (Config.ValueColors and Config.ValueColors[id])
			local rawIconCol = raw.IconColor or (Config.ValueIconColors and Config.ValueIconColors[id]) or rawCol
			local col, colTok = parseColorSpec(rawCol)
			local iCol, iTok = parseColorSpec(rawIconCol)
			table.insert(normalized, {
				Value = id,
				Label = tostring(raw.Label or raw.Title or id),
				Icon = raw.Icon or (Config.ValueIcons and Config.ValueIcons[id]),
				Color = col,
				ColorToken = colTok,
				IconColor = iCol,
				IconColorToken = iTok,
			})
		else
			local rawCol = Config.ValueColors and Config.ValueColors[raw] or nil
			local rawIconCol = (Config.ValueIconColors and Config.ValueIconColors[raw]) or rawCol
			local col, colTok = parseColorSpec(rawCol)
			local iCol, iTok = parseColorSpec(rawIconCol)
			table.insert(normalized, {
				Value = raw,
				Label = tostring(raw),
				Icon = Config.ValueIcons and Config.ValueIcons[raw] or nil,
				Color = col,
				ColorToken = colTok,
				IconColor = iCol,
				IconColorToken = iTok,
			})
		end
	end

	local Segmented = {
		Value = Config.Default ~= nil and Config.Default or normalized[1].Value,
		Values = normalized,
		Callback = Config.Callback or function() end,
		Type = "Segmented",
	}

	local RowFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	Segmented.Frame = RowFrame.Frame
	Segmented.SetTitle = RowFrame.SetTitle
	Segmented.SetDesc = RowFrame.SetDesc
	Segmented.SetTitleColor = RowFrame.SetTitleColor
	Segmented.SetDescColor = RowFrame.SetDescColor
	Creator.AttachOrderMethods(Segmented, RowFrame.Frame)

	local pad = 3
	local height = 32
	local pillH = height - pad * 2

	local BtnRow = New("Frame", {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 8,
	}, {
		Creator.Pad(pad, pad, pad, pad),
		Creator.List("x", 0),
	})

	local Track = New("Frame", {
		Name = "SegmentedTrack",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, RowFrame.InSection and -16 or -12, 0.5, 0),
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 5,
		Parent = RowFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(9),
		Creator.Stroke("Line", 0, 1, "inner"),
		BtnRow,
	})

	local Pill = Creator.TactilePill(Track, {
		Name = "ActivePill",
		Radius = 6,
		Ledge = 2,
		SoftTone = true,
		ZIndex = 6,
	})

	local buttons = {}

	local function paintItem(item, instant)
		local t = Creator.GetTheme()
		local opt = item.Option
		local active = (Segmented.Value == opt.Value)
		local optTone = resolveColorSpec(opt.Color, opt.ColorToken, t)
		local optIconTone = resolveColorSpec(opt.IconColor, opt.IconColorToken, t) or optTone

		local textCol, textTrans
		if active then
			textCol = optTone and readableToneText(optTone, t) or t.Text
			textTrans = 0
		elseif item.Hovered then
			textCol = optTone and readableToneText(optTone, t) or t.Text
			textTrans = 0
		elseif TintInactive and optTone then
			textCol = readableToneText(optTone, t)
			textTrans = 0.36
		else
			textCol = t.SubText
			textTrans = 0
		end

		item.Label.FontFace = Creator.Font(active and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium)

		local iconCol, iconTrans
		if item.Icon then
			if active then
				iconCol = optIconTone and readableToneText(optIconTone, t) or (SectionAccent or t.AccentText)
				iconTrans = 0
			elseif item.Hovered then
				iconCol = optIconTone and readableToneText(optIconTone, t) or t.Text
				iconTrans = 0
			elseif TintInactive and optIconTone then
				iconCol = readableToneText(optIconTone, t)
				iconTrans = 0.36
			else
				iconCol = t.Faint
				iconTrans = 0
			end
		end

		local snap = instant == true or Creator.IsReducedMotion()
		if snap then
			Motion.set(item.Label, { TextColor3 = textCol, TextTransparency = textTrans })
			if item.Icon then
				Motion.set(item.Icon, { ImageColor3 = iconCol, ImageTransparency = iconTrans })
			end
		else
			Motion.spring(item.Label, { TextColor3 = textCol, TextTransparency = textTrans }, 8.0, 1)
			if item.Icon then
				Motion.spring(item.Icon, { ImageColor3 = iconCol, ImageTransparency = iconTrans }, 8.0, 1)
			end
		end
	end

	local function syncVisuals(instant)
		local t = Creator.GetTheme()
		local activeItem = buttons[Segmented.Value]
		local activeTone = activeItem and resolveColorSpec(activeItem.Option.Color, activeItem.Option.ColorToken, t) or nil
		Pill:SetTone(activeTone, instant)
		for _, item in next, buttons do
			paintItem(item, instant)
		end
	end

	local function placePill(instant)
		local item = buttons[Segmented.Value]
		if not item or item.Button.AbsoluteSize.X <= 0 then
			return
		end
		local scale = math.max(Creator.Scale, 0.25)
		local x = (item.Button.AbsolutePosition.X - Track.AbsolutePosition.X) / scale
		local w = item.Button.AbsoluteSize.X / scale
		Pill:MoveTo(x, pad, w, pillH, instant)
	end

	local function fitLabels()
		local tw = math.ceil(Track.AbsoluteSize.X / math.max(Creator.Scale, 0.25))
		RowFrame.LabelHolder.Size = UDim2.new(1, -(tw + (RowFrame.InSection and 46 or 38)), 0, 0)
	end
	Track:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitLabels()
		placePill(true)
	end)
	Track:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		placePill(true)
	end)

	for idx, opt in ipairs(normalized) do
		local img = nil
		if opt.Icon then
			img = Icons.Image({ Icon = opt.Icon, Size = UDim2.fromOffset(13, 13) }).IconFrame
			img.LayoutOrder = 1
			img.ZIndex = 8
		end

		local lbl = New("TextLabel", {
			Text = opt.Label,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 8,
		})

		local ch = {
			Creator.Pad(0, 11, 0, 11),
			Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			lbl,
		}
		if img then
			table.insert(ch, img)
		end

		local btn = New("TextButton", {
			Name = "Seg_" .. tostring(idx),
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = idx,
			ZIndex = 8,
			Parent = BtnRow,
		}, ch)

		local item = { Button = btn, Label = lbl, Icon = img, Option = opt, Hovered = false }
		buttons[opt.Value] = item

		btn.MouseEnter:Connect(function()
			if Creator.CanHover() and Segmented.Value ~= opt.Value then
				item.Hovered = true
				paintItem(item, false)
			end
		end)
		btn.MouseLeave:Connect(function()
			if item.Hovered then
				item.Hovered = false
				paintItem(item, false)
			end
		end)
		btn.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Pill:Press(true)
			end
		end)
		btn.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				Pill:Press(false)
			end
		end)
		btn.Activated:Connect(function()
			Segmented:SetValue(opt.Value)
		end)
	end

	Creator.Watch(Track, function()
		syncVisuals(true)
	end)

	function Segmented:SetValue(val, instant)
		if not buttons[val] then
			return
		end
		Segmented.Value = val
		syncVisuals(instant)
		placePill(instant)
		Library:SafeCallback(Segmented.Callback, Segmented.Value)
		Library:SafeCallback(Segmented.Changed, Segmented.Value)
	end

	function Segmented:OnChanged(Func)
		Segmented.Changed = Func
		Func(Segmented.Value)
	end

	function Segmented:Destroy()
		RowFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Segmented:SetValue(Segmented.Value, true)
	task.defer(function()
		fitLabels()
		placePill(true)
	end)

	Library.Options[Idx] = Segmented
	return Segmented
end

return Element
