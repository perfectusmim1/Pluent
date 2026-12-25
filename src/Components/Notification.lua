-- Script Creator style spring-stacking toasts with semantic tone icon, hover-pause countdown bar,
-- optional action button, click-to-dismiss, and native sharp Depth cues.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local TONES = {
	info = { "info", "Info" },
	good = { "check-circle-2", "Success" },
	success = { "check-circle-2", "Success" },
	warn = { "alert-triangle", "Warning" },
	warning = { "alert-triangle", "Warning" },
	bad = { "x-circle", "Danger" },
	danger = { "x-circle", "Danger" },
	error = { "x-circle", "Danger" },
	accent = { "sparkles", "AccentText" },
}

local Notification = {
	Layer = nil,
	Toasts = {},
}

function Notification:Init(Stage)
	Notification.Layer = New("Frame", {
		Name = "PluentToasts",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 260,
		Parent = Stage,
	})
end

function Notification:_Restack()
	local y = -18
	for i = #Notification.Toasts, 1, -1 do
		local item = Notification.Toasts[i]
		if item and item.Root and item.Root.Parent then
			Motion.spring(item.Root, { Position = UDim2.new(1, -18, 1, y) }, 4.8, 0.85)
			local h = item.Root.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
			y -= math.max(54, math.ceil(h)) + 10
		end
	end
end

function Notification:ClearAll()
	for i = #Notification.Toasts, 1, -1 do
		local item = table.remove(Notification.Toasts, i)
		if item and item.Root and item.Root.Parent then
			pcall(function()
				item.Root:Destroy()
			end)
		end
	end
end

function Notification:New(Config)
	if not Notification.Layer then
		return nil
	end
	Config = Config or {}
	local titleText = Config.Title or "Notice"
	local contentText = Config.Content or ""
	local subText = Config.SubContent or ""
	local duration = Config.Duration
	local toneKey = string.lower(tostring(Config.Tone or "accent"))
	local tone = TONES[toneKey] or TONES.accent
	local iconName = Config.Icon or tone[1]
	local toneRole = tone[2]

	local Toast = { Closed = false }

	local RootFrame = New("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 350, 1, -18),
		Size = UDim2.fromOffset(324, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Active = true,
		ZIndex = 261,
		Parent = Notification.Layer,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
	})
	Creator.Depth(RootFrame, { useUIShadow = true })
	Toast.Root = RootFrame

	local ToneIcon = Icons.Image({
		Icon = iconName,
		Size = UDim2.fromOffset(18, 18),
		Colors = { Config.TitleColor and Creator.ResolveColor(Config.TitleColor) or toneRole },
	}).IconFrame
	ToneIcon.Position = UDim2.fromOffset(14, 14)
	ToneIcon.ZIndex = 263
	ToneIcon.Parent = RootFrame

	local CloseIcon = Icons.Image({
		Icon = "x",
		Size = UDim2.fromOffset(13, 13),
		Colors = { "SubText" },
	}).IconFrame
	CloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	CloseIcon.Position = UDim2.fromScale(0.5, 0.5)
	CloseIcon.ZIndex = 264

	local CloseBtn = New("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 263,
		Parent = RootFrame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Corner(6),
		CloseIcon,
	})
	CloseBtn.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Motion.spring(CloseBtn, { BackgroundTransparency = 0 }, 8, 1)
			Creator.Paint(CloseIcon, "ImageColor3", "Text", 8)
		end
	end)
	CloseBtn.MouseLeave:Connect(function()
		Motion.spring(CloseBtn, { BackgroundTransparency = 1 }, 6, 1)
		Creator.Paint(CloseIcon, "ImageColor3", "SubText", 6)
	end)

	Toast.Title = New("TextLabel", {
		Text = titleText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "Text" },
	})

	Toast.ContentLabel = New("TextLabel", {
		Text = contentText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 14,
		LineHeight = 1.15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = contentText ~= "",
		LayoutOrder = 2,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "SubText" },
	})

	Toast.SubContentLabel = New("TextLabel", {
		Text = subText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 13,
		LineHeight = 1.15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = subText ~= "",
		LayoutOrder = 3,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "Faint" },
	})

	if Config.TitleColor then
		Creator.ApplyCustomColor(Toast.Title, "TextColor3", Config.TitleColor, "Text")
	end
	if Config.ContentColor then
		Creator.ApplyCustomColor(Toast.ContentLabel, "TextColor3", Config.ContentColor, "SubText")
	end
	if Config.SubContentColor then
		Creator.ApplyCustomColor(Toast.SubContentLabel, "TextColor3", Config.SubContentColor, "Faint")
	end

	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 262,
		Parent = RootFrame,
	}, {
		Creator.Pad(12, 34, duration and 16 or 13, 42),
		Creator.List("y", 3),
		Toast.Title,
		Toast.ContentLabel,
		Toast.SubContentLabel,
	})

	function Toast:Close()
		if Toast.Closed then
			return
		end
		Toast.Closed = true
		local idx = table.find(Notification.Toasts, Toast)
		if idx then
			table.remove(Notification.Toasts, idx)
		end
		Motion.spring(RootFrame, { Position = UDim2.new(1, 360, 1, RootFrame.Position.Y.Offset) }, 5.8, 1, function()
			if RootFrame and RootFrame.Parent then
				RootFrame:Destroy()
			end
		end)
		Notification:_Restack()
	end

	-- Optional action button(s): supports `Action = { Title, Callback, Variant }` or `Actions = { ... }`
	local actionList = {}
	if type(Config.Actions) == "table" and #Config.Actions > 0 then
		actionList = Config.Actions
	elseif Config.Action then
		actionList = { Config.Action }
	end

	if #actionList > 0 then
		local actRow = New("Frame", {
			Name = "ToastActions",
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			LayoutOrder = 4,
			ZIndex = 263,
			Parent = Body,
		}, {
			Creator.Pad(4, 0, 0, 0),
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left),
		})

		for idx, actCfg in ipairs(actionList) do
			local actLabel = actCfg[1] or actCfg.Title or actCfg.Label or "Action"
			local actFn = actCfg[2] or actCfg.Callback
			local actVariant = actCfg.Variant
			local customCol = Creator.ResolveColor(actCfg.Color)
			local semRole = (actVariant == "Primary" or actVariant == "Accent") and "Accent"
				or (actVariant == "Success" and "Success")
				or (actVariant == "Danger" and "Danger")
				or (actVariant == "Warning" and "Warning")
				or nil
			local isTinted = (customCol ~= nil) or (semRole ~= nil)

			local actStroke = (not isTinted) and Creator.Stroke("Line", 0, 1, "inner") or nil
			local lbl = New("TextLabel", {
				Text = tostring(actLabel),
				FontFace = Creator.Font(isTinted and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
				TextSize = 12,
				Size = UDim2.new(),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				ZIndex = 265,
				ThemeTag = not isTinted and { TextColor3 = "Text" } or nil,
			})

			local children = {
				Creator.Corner(7),
				Creator.Pad(0, 10, 0, 10),
				Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
				lbl,
			}
			if actStroke then
				table.insert(children, actStroke)
			end

			local actBtn = New("TextButton", {
				Name = "ToastAct_" .. tostring(idx),
				Size = UDim2.fromOffset(0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				LayoutOrder = idx,
				ZIndex = 264,
				Parent = actRow,
				ThemeTag = not isTinted and { BackgroundColor3 = "Raised" } or nil,
			}, children)

			local function paintAct(t, hoveringAct)
				t = t or Creator.GetTheme()
				if isTinted then
					local base = customCol or (semRole and t[semRole]) or t.Accent
					local fill, ink = Creator.SolidTone(base, semRole == "Accent" and customCol == nil)
					actBtn.BackgroundColor3 = hoveringAct and fill:Lerp(Color3.new(1, 1, 1), 0.14) or fill
					lbl.TextColor3 = ink
				else
					actBtn.BackgroundColor3 = hoveringAct and t.Hover or t.Raised
					if actStroke then
						actStroke.Color = hoveringAct and t.Strong or t.Line
					end
				end
			end
			Creator.Watch(actBtn, function(t)
				paintAct(t, false)
			end)

			actBtn.MouseEnter:Connect(function()
				if Creator.CanHover() then
					paintAct(nil, true)
				end
			end)
			actBtn.MouseLeave:Connect(function()
				paintAct(nil, false)
			end)
			actBtn.Activated:Connect(function()
				if actCfg.KeepOpen ~= true then
					Toast:Close()
				end
				if actFn then
					require(Root):SafeCallback(actFn)
				end
			end)
		end
	end

	CloseBtn.Activated:Connect(function()
		Toast:Close()
	end)

	-- Hover-paused bottom countdown bar (Script Creator pattern)
	if duration and duration > 0 then
		local barColor = Config.TitleColor and Creator.ResolveColor(Config.TitleColor) or nil
		local rail = New("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 14, 1, -6),
			Size = UDim2.new(1, -28, 0, 2),
			BackgroundTransparency = 0.6,
			ZIndex = 262,
			Parent = RootFrame,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, { Creator.Round() })

		local fill = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = barColor or Color3.new(1, 1, 1),
			BackgroundTransparency = 0.15,
			ZIndex = 263,
			Parent = rail,
			ThemeTag = not barColor and { BackgroundColor3 = toneRole } or nil,
		}, { Creator.Round() })

		local hovering = false
		local remaining = duration
		RootFrame.MouseEnter:Connect(function()
			hovering = true
		end)
		RootFrame.MouseLeave:Connect(function()
			hovering = false
		end)

		local stopLoop
		stopLoop = Motion.loop(RootFrame, function(dt)
			if Toast.Closed then
				if stopLoop then
					stopLoop()
				end
				return
			end
			if hovering then
				return
			end
			remaining -= dt
			fill.Size = UDim2.fromScale(math.clamp(remaining / duration, 0, 1), 1)
			if remaining <= 0 then
				if stopLoop then
					stopLoop()
				end
				Toast:Close()
			end
		end)
	end

	-- Tap anywhere on toast (when no action buttons) to dismiss quickly
	if #actionList == 0 then
		RootFrame.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Toast:Close()
			end
		end)
	end

	table.insert(Notification.Toasts, Toast)
	RootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Notification:_Restack()
	end)

	-- Keep at most 4 stacked toasts
	if #Notification.Toasts > 4 then
		local oldest = Notification.Toasts[1]
		if oldest then
			oldest:Close()
		end
	end

	task.defer(function()
		Notification:_Restack()
	end)

	return Toast
end

return Notification
