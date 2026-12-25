-- Native-sharp two-zone pure-matte modal Dialog opened in Overlay (v2):
-- Solid opaque $Elevated surface, direct crisp header icon (zero frosted badge), close X,
-- clean 1px $Line divider, solid $Panel footer tray, and uniform 36px matte buttons.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local TONE_MAP = {
	info = { "info", "Info" },
	success = { "check-circle-2", "Success" },
	good = { "check-circle-2", "Success" },
	warning = { "alert-triangle", "Warning" },
	warn = { "alert-triangle", "Warning" },
	danger = { "alert-triangle", "Danger" },
	bad = { "x-circle", "Danger" },
	accent = { "sparkles", "AccentText" },
}

local Dialog = {
	Window = nil,
}

function Dialog:Init(Window)
	Dialog.Window = Window
	return Dialog
end

function Dialog:Create(Options)
	Options = Options or {}
	local Library = require(Root)
	local NewDialog = {
		Buttons = 0,
		_Closed = false,
	}

	local parentLayer = Overlay.Root or (Dialog.Window and Dialog.Window.Root) or Library.Stage
	local toneKey = Options.Tone and string.lower(tostring(Options.Tone)) or nil
	local toneSpec = toneKey and TONE_MAP[toneKey] or nil
	local iconName = Options.Icon or (toneSpec and toneSpec[1]) or nil
	local toneRole = (toneSpec and toneSpec[2]) or "AccentText"
	local customToneColor = Creator.ResolveColor(Options.Color or Options.Accent)

	NewDialog.TintFrame = New("TextButton", {
		Name = "DialogShade",
		Text = "",
		Active = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 240,
		Parent = parentLayer,
	})

	local HeaderRow = New("Frame", {
		Name = "DialogHeader",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 243,
	})

	local titleOffsetX = 0
	if iconName then
		local io = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(18, 18), Colors = { customToneColor or toneRole } })
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			io.IconFrame.Position = UDim2.fromOffset(0, 2)
			io.IconFrame.ZIndex = 244
			io.IconFrame.Parent = HeaderRow
			titleOffsetX = 26
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	local CloseIcon = Icons.Image({
		Icon = "x",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	CloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	CloseIcon.Position = UDim2.fromScale(0.5, 0.5)
	CloseIcon.ZIndex = 245

	local CloseBtn = New("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 2, 0, -3),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 244,
		Parent = HeaderRow,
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

	NewDialog.Title = New("TextLabel", {
		Name = "Title",
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Dialog",
		RichText = true,
		TextSize = 17,
		LineHeight = 1.15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(titleOffsetX, 0),
		Size = UDim2.new(1, -(titleOffsetX + 32), 0, 22),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 244,
		Parent = HeaderRow,
		ThemeTag = { TextColor3 = "Text" },
	})

	NewDialog.Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 243,
	}, {
		Creator.Pad(20, 22, 18, 22),
		Creator.List("y", 10),
		HeaderRow,
	})

	local FooterDividerLine = New("Frame", {
		Name = "Line",
		Position = UDim2.fromOffset(1, 0),
		Size = UDim2.new(1, -2, 0, 1),
		BorderSizePixel = 0,
		ZIndex = 243,
		ThemeTag = { BackgroundColor3 = "Line" },
	})

	local FooterDivider = New("Frame", {
		Name = "FooterDivider",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 243,
	}, { FooterDividerLine })

	NewDialog.ButtonHolder = New("Frame", {
		Name = "Buttons",
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		ZIndex = 244,
	}, {
		Creator.List("x", 8, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right),
	})

	-- Concentric bottom-only rounded $Panel tray: top 12px clipped flat under FooterDivider,
	-- bottom corners match parent 12px UICorner seamlessly (11px inset 1px inside the outer rim!).
	local FooterBg = New("Frame", {
		Name = "FooterBg",
		Position = UDim2.fromOffset(1, -12),
		Size = UDim2.new(1, -2, 0, 73),
		ZIndex = 242,
		ThemeTag = { BackgroundColor3 = "Panel" },
	}, {
		Creator.Corner(11),
	})

	local FooterInner = New("Frame", {
		Name = "FooterInner",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 243,
	}, {
		Creator.Pad(13, 18, 13, 18),
		NewDialog.ButtonHolder,
	})

	local FooterTray = New("Frame", {
		Name = "FooterTray",
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = 3,
		ZIndex = 242,
	}, {
		FooterBg,
		FooterInner,
	})

	NewDialog.Root = New("Frame", {
		Name = "DialogCard",
		Size = UDim2.fromOffset(408, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		ZIndex = 241,
		Parent = NewDialog.TintFrame,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
		Creator.List("y", 0),
		NewDialog.Body,
		FooterDivider,
		FooterTray,
	})
	Creator.Depth(NewDialog.Root, { useUIShadow = true })

	local IsOpen = false
	local popOverlay = nil

	function NewDialog:Close()
		if NewDialog._Closed then
			return
		end
		NewDialog._Closed = true
		if popOverlay then
			popOverlay()
			popOverlay = nil
		end
		if IsOpen then
			IsOpen = false
			Library._ModalCount = math.max(0, (Library._ModalCount or 1) - 1)
			Library.DialogOpen = Library._ModalCount > 0
		end
		Motion.spring(NewDialog.TintFrame, { BackgroundTransparency = 1 }, 7, 1, function()
			if NewDialog.TintFrame and NewDialog.TintFrame.Parent then
				NewDialog.TintFrame:Destroy()
			end
		end)
		Motion.leave(NewDialog.Root, {
			shift = Vector2.new(0, 14),
			speed = 7.8,
			done = function()
				if NewDialog.TintFrame and NewDialog.TintFrame.Parent then
					NewDialog.TintFrame:Destroy()
				end
			end,
		})
	end

	function NewDialog:Open()
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end
		if not IsOpen then
			IsOpen = true
			Library._ModalCount = (Library._ModalCount or 0) + 1
			Library.DialogOpen = true
		end
		popOverlay = Overlay.Push(function()
			NewDialog:Close()
		end)
		Motion.spring(NewDialog.TintFrame, { BackgroundTransparency = 0.48 }, 5.5, 1)
		Motion.enter(NewDialog.Root, { shift = Vector2.new(0, 22), speed = 5.0 })
	end

	NewDialog.TintFrame.Activated:Connect(function()
		NewDialog:Close()
	end)
	CloseBtn.Activated:Connect(function()
		NewDialog:Close()
	end)

	function NewDialog:Button(Title, Callback, Variant, BtnOptions)
		NewDialog.Buttons += 1
		Title = Title or "Button"
		Callback = Callback or function() end

		local Button = require(Root.Components.Button)(NewDialog.ButtonHolder, true, Variant, BtnOptions)
		Button.Title.Text = Title
		Button.Frame.LayoutOrder = NewDialog.Buttons

		local btnList = {}
		for _, child in ipairs(NewDialog.ButtonHolder:GetChildren()) do
			if child:IsA("TextButton") then
				table.insert(btnList, child)
			end
		end
		local count = math.max(1, #btnList)
		local totalGap = (count - 1) * 8
		for _, btn in ipairs(btnList) do
			btn.Size = UDim2.new(1 / count, -math.floor(totalGap / count + 0.5), 0, 36)
		end

		Button.Frame.Activated:Connect(function()
			Library:SafeCallback(Callback)
			pcall(function()
				NewDialog:Close()
			end)
		end)

		return Button
	end

	return NewDialog
end

return Dialog
