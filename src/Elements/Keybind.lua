-- Tactile monospace Keycap Keybind element with listening focus highlight & Escape cancel.

local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New
local Components = Root.Components

local BLOCKED_KEYS = {
	[Enum.KeyCode.F13] = true,
	[Enum.KeyCode.F14] = true,
	[Enum.KeyCode.F15] = true,
}

local Element = {}
Element.__index = Element
Element.__type = "Keybind"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "KeyBind - Missing Title")
	assert(Config.Default, "KeyBind - Missing default value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Keybind = {
		Value = Config.Default,
		Toggled = false,
		Mode = Config.Mode or "Toggle",
		Type = "Keybind",
		Callback = Config.Callback or function() end,
		ChangedCallback = Config.ChangedCallback or function() end,
	}

	local Picking = false
	local maid = Creator.Maid.new()

	local KeybindFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	KeybindFrame.LabelHolder.Size = UDim2.new(1, -(KeybindFrame.InSection and 128 or 118), 0, 0)

	Keybind.Frame = KeybindFrame.Frame
	Keybind.SetTitle = KeybindFrame.SetTitle
	Keybind.SetDesc = KeybindFrame.SetDesc
	Keybind.SetTitleColor = KeybindFrame.SetTitleColor
	Keybind.SetDescColor = KeybindFrame.SetDescColor
	Creator.AttachOrderMethods(Keybind, KeybindFrame.Frame)

	local KeycapLabel = New("TextLabel", {
		FontFace = Creator.MonoFont,
		Text = Config.Default,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(0, 16),
		Position = UDim2.fromScale(0, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text" },
	})

	local KeycapStroke = Creator.Stroke("Strong", 0.35, 1, "inner")

	local KeycapLedge = New("Frame", {
		Name = "KeycapLedge",
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.new(1, 0, 1, -2),
		ZIndex = 5,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
	})

	local KeycapFace = New("Frame", {
		Name = "KeycapFace",
		Position = UDim2.new(),
		Size = UDim2.new(0, 0, 1, -2),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 6,
		ThemeTag = { BackgroundColor3 = "Raised" },
	}, {
		Creator.Corner(7),
		Creator.Pad(0, 10, 0, 10),
		KeycapStroke,
		KeycapLabel,
	})

	local KeycapFrame = New("TextButton", {
		Name = "Keycap",
		Size = UDim2.fromOffset(0, 30),
		Position = UDim2.new(1, KeybindFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		Parent = KeybindFrame.Frame,
	}, {
		KeycapLedge,
		KeycapFace,
	})

	local function fitLabels()
		local kw = math.ceil(KeycapFrame.AbsoluteSize.X / math.max(Creator.Scale, 0.25))
		if kw > 0 then
			KeybindFrame.LabelHolder.Size = UDim2.new(1, -(kw + (KeybindFrame.InSection and 46 or 38)), 0, 0)
		end
	end
	KeycapFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitLabels)
	task.defer(fitLabels)

	KeycapFrame.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(KeycapFace, { Position = UDim2.fromOffset(0, 1.5) }, 14, 1)
		end
	end)
	KeycapFrame.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(KeycapFace, { Position = UDim2.new() }, 6.5, 0.58)
		end
	end)

	local function setListeningVisual(on)
		if on then
			Creator.Paint(KeycapFace, "BackgroundColor3", "AccentSoft", 8)
			Creator.Paint(KeycapStroke, "Color", SectionAccent or "Accent", 8)
			Motion.spring(KeycapStroke, { Thickness = 1.5, Transparency = 0 }, 8, 0.75)
			Creator.Paint(KeycapLabel, "TextColor3", SectionAccent or "AccentText", 8)
		else
			Creator.Paint(KeycapFace, "BackgroundColor3", "Raised", 6.5)
			Creator.Paint(KeycapStroke, "Color", "Strong", 6.5)
			Motion.spring(KeycapStroke, { Thickness = 1, Transparency = 0.35 }, 6.5, 1)
			Creator.Paint(KeycapLabel, "TextColor3", "Text", 6.5)
		end
	end

	function Keybind:GetState()
		if UserInputService:GetFocusedTextBox() and Keybind.Mode ~= "Always" then
			return false
		end
		if Keybind.Mode == "Always" then
			return true
		elseif Keybind.Mode == "Hold" then
			if Keybind.Value == "None" then
				return false
			end
			local Key = Keybind.Value
			if Key == "MouseLeft" or Key == "MouseRight" then
				return (Key == "MouseLeft" and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
					or (Key == "MouseRight" and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2))
			else
				local ok, down = pcall(UserInputService.IsKeyDown, UserInputService, Enum.KeyCode[Key])
				return ok and down or false
			end
		else
			return Keybind.Toggled
		end
	end

	function Keybind:SetValue(Key, Mode)
		Key = Key or Keybind.Value
		Mode = Mode or Keybind.Mode
		KeycapLabel.Text = Key
		Keybind.Value = Key
		Keybind.Mode = Mode
	end

	function Keybind:OnClick(Callback)
		Keybind.Clicked = Callback
	end

	function Keybind:OnChanged(Callback)
		Keybind.Changed = Callback
		Callback(Keybind.Value)
	end

	function Keybind:DoClick()
		Library:SafeCallback(Keybind.Callback, Keybind.Toggled)
		Library:SafeCallback(Keybind.Clicked, Keybind.Toggled)
	end

	function Keybind:Destroy()
		maid:clean()
		KeybindFrame:Destroy()
		Library.Options[Idx] = nil
	end

	local function startPick()
		if Picking then
			return
		end
		Picking = true
		KeycapLabel.Text = "Press key..."
		setListeningVisual(true)

		task.delay(0.15, function()
			if not Picking then
				return
			end
			local conn
			conn = UserInputService.InputBegan:Connect(function(input)
				local Key = nil
				if input.UserInputType == Enum.UserInputType.Keyboard then
					if BLOCKED_KEYS[input.KeyCode] then
						return
					end
					if input.KeyCode == Enum.KeyCode.Escape then
						conn:Disconnect()
						Picking = false
						KeycapLabel.Text = Keybind.Value
						setListeningVisual(false)
						return
					end
					Key = input.KeyCode.Name
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
					Key = "MouseLeft"
				elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
					Key = "MouseRight"
				end

				if not Key then
					return
				end

				conn:Disconnect()
				Picking = false
				KeycapLabel.Text = Key
				Keybind.Value = Key
				setListeningVisual(false)

				Library:SafeCallback(Keybind.ChangedCallback, input.KeyCode or input.UserInputType)
				Library:SafeCallback(Keybind.Changed, input.KeyCode or input.UserInputType)
			end)
			maid:give(conn)
		end)
	end

	KeycapFrame.Activated:Connect(function()
		if Creator.ConsumeLongPress(KeybindFrame.Frame) or Creator.ConsumeLongPress(KeycapFrame) then
			return
		end
		startPick()
	end)
	KeybindFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(KeybindFrame.Frame) then
			return
		end
		startPick()
	end)

	maid:give(UserInputService.InputBegan:Connect(function(input)
		if Picking or UserInputService:GetFocusedTextBox() then
			return
		end
		if Keybind.Mode == "Toggle" then
			local Key = Keybind.Value
			if Key == "MouseLeft" and input.UserInputType == Enum.UserInputType.MouseButton1 then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			elseif Key == "MouseRight" and input.UserInputType == Enum.UserInputType.MouseButton2 then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			elseif input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == Key then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			end
		end
	end))

	Library.Options[Idx] = Keybind
	return Keybind
end

return Element
