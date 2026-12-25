-- Native-sharp modal Dialog opened in Overlay (zero permanent CanvasGroup blur,
-- temporary CanvasGroup fade + lift on open/close, Escape & outside click dismiss).

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New

local Dialog = {
	Window = nil,
}

function Dialog:Init(Window)
	Dialog.Window = Window
	return Dialog
end

function Dialog:Create()
	local Library = require(Root)
	local NewDialog = {
		Buttons = 0,
		_Closed = false,
	}

	local parentLayer = Overlay.Root or (Dialog.Window and Dialog.Window.Root) or Library.Stage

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

	NewDialog.Title = New("TextLabel", {
		Name = "Title",
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Dialog",
		RichText = true,
		TextSize = 18,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 243,
		ThemeTag = { TextColor3 = "Text" },
	})

	NewDialog.ButtonHolder = New("Frame", {
		Name = "Buttons",
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		LayoutOrder = 10,
		ZIndex = 243,
	}, {
		Creator.List("x", 8, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right),
	})

	NewDialog.Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 242,
	}, {
		Creator.Pad(20, 20, 18, 20),
		Creator.List("y", 12),
		NewDialog.Title,
		NewDialog.ButtonHolder,
	})

	-- Native Frame (never permanently inside CanvasGroup -> razor-sharp glyphs on all graphics levels!)
	NewDialog.Root = New("Frame", {
		Name = "DialogCard",
		Size = UDim2.fromOffset(390, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		ZIndex = 241,
		Parent = NewDialog.TintFrame,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(14),
		NewDialog.Body,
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

	function NewDialog:Button(Title, Callback, Variant)
		NewDialog.Buttons += 1
		Title = Title or "Button"
		Callback = Callback or function() end

		local Button = require(Root.Components.Button)(NewDialog.ButtonHolder, true, Variant)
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
			btn.Size = UDim2.new(1 / count, -math.floor(totalGap / count + 0.5), 0, btn.Size.Y.Offset)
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
