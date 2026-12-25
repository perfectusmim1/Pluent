-- Text Input element with recessed well, analytical focus ring (1 -> 1.6px), optional icon,
-- and tactile horizontal reject shake on invalid numeric input or Input:Reject().

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Input"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Input - Missing Title")
	Config.Callback = Config.Callback or function() end

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Input = {
		Value = Config.Default or "",
		Numeric = Config.Numeric == true,
		Finished = Config.Finished == true,
		Callback = Config.Callback or function() end,
		Type = "Input",
	}

	local IsInRow = (self.Type == "Row")
	local BoxWidth = Config.Width or (IsInRow and 106 or 172)

	local InputFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	InputFrame.LabelHolder.Size = UDim2.new(1, -(BoxWidth + (InputFrame.InSection and 46 or 36)), 0, 0)

	Input.Frame = InputFrame.Frame
	Input.SetTitle = InputFrame.SetTitle
	Input.SetDesc = InputFrame.SetDesc
	Input.SetTitleColor = InputFrame.SetTitleColor
	Input.SetDescColor = InputFrame.SetDescColor
	Creator.AttachOrderMethods(Input, InputFrame.Frame)

	local Textbox = require(Components.Textbox)(InputFrame.Frame, true, {
		Icon = Config.Icon,
		Mono = Config.Mono,
		AccentColor = SectionAccent,
	})
	Textbox.Frame.Position = UDim2.new(1, InputFrame.InSection and -16 or -10, 0.5, 0)
	Textbox.Frame.AnchorPoint = Vector2.new(1, 0.5)
	Textbox.Frame.Size = UDim2.fromOffset(BoxWidth, 32)
	Textbox.Frame.ZIndex = 5
	Textbox.Input.Text = Config.Default or ""
	Textbox.Input.PlaceholderText = Config.Placeholder or ""

	local Box = Textbox.Input

	function Input:Reject()
		Textbox:Reject()
	end

	function Input:SetValue(Text)
		Text = tostring(Text or "")
		if Config.MaxLength and #Text > Config.MaxLength then
			Text = Text:sub(1, Config.MaxLength)
		end

		if Input.Numeric then
			if (not tonumber(Text)) and #Text > 0 and Text ~= "-" and Text ~= "." then
				Text = Input.Value
				Textbox:Reject()
			end
		end

		Input.Value = Text
		if Box.Text ~= Text then
			Box.Text = Text
		end

		Library:SafeCallback(Input.Callback, Input.Value)
		Library:SafeCallback(Input.Changed, Input.Value)
	end

	if Input.Finished then
		Box.FocusLost:Connect(function(enter)
			if not enter then
				return
			end
			Input:SetValue(Box.Text)
		end)
	else
		Box:GetPropertyChangedSignal("Text"):Connect(function()
			Input:SetValue(Box.Text)
		end)
	end

	function Input:OnChanged(Func)
		Input.Changed = Func
		Func(Input.Value)
	end

	function Input:Destroy()
		InputFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Library.Options[Idx] = Input
	return Input
end

return Element
