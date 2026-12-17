local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Camera = game:GetService("Workspace").CurrentCamera

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

-- Normalize flat values ("Forest") or rich option tables ({ Value, Label, Icon, Color, TextColor, IconColor })
local function NormalizeOption(RawItem, Config)
	if type(RawItem) == "table" then
		local val = RawItem.Value
		if val == nil then
			val = RawItem.Id or RawItem.Name or RawItem.Label or RawItem.Title or tostring(RawItem)
		end
		local label = RawItem.Label or RawItem.Title or RawItem.Text or tostring(val)
		local textColor = Creator.ResolveColor(RawItem.Color or RawItem.TextColor)
		local iconColor = Creator.ResolveColor(RawItem.IconColor) or textColor
		return {
			Value = val,
			Label = tostring(label),
			Icon = RawItem.Icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	else
		local val = RawItem
		local textColor = Config.ValueColors and Creator.ResolveColor(Config.ValueColors[val]) or nil
		local icon = Config.ValueIcons and Config.ValueIcons[val] or nil
		local iconColor = (Config.ValueIconColors and Creator.ResolveColor(Config.ValueIconColors[val])) or textColor
		return {
			Value = val,
			Label = tostring(val),
			Icon = icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	end
end

local function ApplyIconToImageLabel(ImgLabel, IconName)
	if not ImgLabel then return false end
	if not IconName or IconName == "" then
		ImgLabel.Image = ""
		ImgLabel.Visible = false
		return false
	end

	local IconLabel = Icons.Icon2(IconName)
	if IconLabel then
		local isAsset = typeof(IconLabel) == "string" and string.find(IconLabel, "rbxassetid://")
		if isAsset then
			ImgLabel.Image = IconLabel
			ImgLabel.ImageRectSize = Vector2.new(0, 0)
			ImgLabel.ImageRectOffset = Vector2.new(0, 0)
		else
			ImgLabel.Image = IconLabel[1] or ""
			if IconLabel[2] then
				ImgLabel.ImageRectSize = IconLabel[2].ImageRectSize or Vector2.new(0, 0)
				ImgLabel.ImageRectOffset = IconLabel[2].ImageRectPosition or Vector2.new(0, 0)
			else
				ImgLabel.ImageRectSize = Vector2.new(0, 0)
				ImgLabel.ImageRectOffset = Vector2.new(0, 0)
			end
		end
		ImgLabel.Visible = ImgLabel.Image ~= ""
		return ImgLabel.Visible
	end

	ImgLabel.Image = ""
	ImgLabel.Visible = false
	return false
end

function Element:New(Idx, Config)
	local Library = self.Library
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Dropdown = {
		Values = Config.Values or {},
		NormalizedValues = {},
		OptionByValue = {},
		Value = Config.Multi and {} or Config.Default,
		Multi = Config.Multi == true,
		Buttons = {},
		Opened = false,
		SearchFilter = "",
		Type = "Dropdown",
		Callback = Config.Callback or function() end,
	}

	local SearchEnabled = Config.Search == true
	local ShowSelectActions = Dropdown.Multi and (Config.AllowSelectAll ~= false)

	local IsInRow = (self.Type == "Row")
	local TriggerWidth = Config.Width or (IsInRow and 112 or 164)

	local DropdownFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	DropdownFrame.LabelHolder.Size = UDim2.new(1, -(TriggerWidth + 32), 0, 0)
	DropdownFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Dropdown.Frame = DropdownFrame.Frame
	Dropdown.SetTitle = DropdownFrame.SetTitle
	Dropdown.SetDesc = DropdownFrame.SetDesc
	Dropdown.SetTitleColor = DropdownFrame.SetTitleColor
	Dropdown.SetDescColor = DropdownFrame.SetDescColor
	Creator.AttachOrderMethods(Dropdown, DropdownFrame.Frame)

	local DropdownDisplayIcon = New("ImageLabel", {
		Name = "DropdownDisplayIcon",
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
		ThemeTag = {
			ImageColor3 = "SubText",
		},
	})

	local DropdownDisplay = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "--",
		RichText = true,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -32, 0, 16),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local DropdownIco = New("ImageLabel", {
		Image = "rbxassetid://10709790948",
		Size = UDim2.fromOffset(15, 15),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = {
			ImageColor3 = "SubText",
		},
	})

	local DropdownInnerStroke = New("UIStroke", {
		Transparency = 0.56,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = SectionAccent or Color3.fromRGB(255, 255, 255),
		ThemeTag = not SectionAccent and {
			Color = "InElementBorder",
		} or nil,
	})

	local DropdownInner = New("TextButton", {
		Size = UDim2.fromOffset(TriggerWidth, 32),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.88,
		Parent = DropdownFrame.Frame,
		Text = "",
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "DropdownFrame",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		DropdownInnerStroke,
		DropdownIco,
		DropdownDisplayIcon,
		DropdownDisplay,
	})

	Creator.AddSignal(DropdownInner.MouseEnter, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.81 }, Creator.Motion.Fast)
		Creator.Tween(DropdownInnerStroke, { Transparency = 0.25 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(DropdownInner.MouseLeave, function()
		if not Dropdown.Opened then
			Creator.Tween(DropdownInner, { BackgroundTransparency = 0.88 }, Creator.Motion.Fast)
			Creator.Tween(DropdownInnerStroke, { Transparency = 0.56 }, Creator.Motion.Fast)
		end
	end)
	Creator.AddSignal(DropdownInner.MouseButton1Down, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.77 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(DropdownInner.MouseButton1Up, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.82 }, Creator.Motion.Fast)
	end)

	local DropdownListLayout = New("UIListLayout", {
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	-- Zero top/bottom internal padding so outer 6px top & 6px bottom margins stay 100% symmetrical!
	local DropdownScrollPadding = New("UIPadding", {
		PaddingRight = UDim.new(0, 0),
		PaddingTop = UDim.new(0, 0),
		PaddingBottom = UDim.new(0, 0),
	})

	local DropdownScrollFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 1, -- Hidden until actually scrollable & fully open (zero scrollbar flash!)
		ScrollBarThickness = 0,
		ScrollingEnabled = false,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 22,
	}, {
		DropdownListLayout,
		DropdownScrollPadding,
	})

	local DropdownHolderStroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1,
		Transparency = 0.42,
		Color = SectionAccent or Color3.fromRGB(255, 255, 255),
		ThemeTag = not SectionAccent and {
			Color = "DropdownBorder",
		} or nil,
	})

	-- Clipped content card (prevents ANY item/hover/focus overflow outside bounds!)
	local DropdownHolderFrame = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		ZIndex = 21,
		ThemeTag = {
			BackgroundColor3 = "DropdownHolder",
		},
	}, {
		DropdownScrollFrame,
		New("UICorner", {
			CornerRadius = UDim.new(0, 12),
		}),
		DropdownHolderStroke,
	})

	-- Soft drop shadow kept OUTSIDE the clipped content card so shadow stays visible while content stays strictly clipped
	local DropdownShadow = New("ImageLabel", {
		BackgroundTransparency = 1,
		Image = "http://www.roblox.com/asset/?id=5554236805",
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(23, 23, 277, 277),
		Size = UDim2.fromScale(1, 1) + UDim2.fromOffset(32, 32),
		Position = UDim2.fromOffset(-16, -16),
		ImageColor3 = Color3.fromRGB(0, 0, 0),
		ImageTransparency = 1,
		ZIndex = 20,
	})

	local DropdownHolderCanvas = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(190, 200),
		Parent = self.Library.GUI,
		Visible = false,
		ZIndex = 20,
	}, {
		DropdownShadow,
		DropdownHolderFrame,
	})
	table.insert(Library.OpenFrames, DropdownHolderCanvas)
	Library._OpenDropdowns = Library._OpenDropdowns or {}
	table.insert(Library._OpenDropdowns, Dropdown)

	local TopContentY = 6
	local SearchBox
	local TopHeaderFrames = {}

	if SearchEnabled then
		local SearchIcon = New("ImageLabel", {
			Image = "rbxassetid://10734943674",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 24,
			ThemeTag = {
				ImageColor3 = "SubText",
			},
		})

		SearchBox = New("TextBox", {
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			Text = "",
			PlaceholderText = "Search...",
			TextColor3 = Color3.fromRGB(240, 240, 240),
			PlaceholderColor3 = Color3.fromRGB(145, 145, 155),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -34, 1, 0),
			Position = UDim2.fromOffset(30, 0),
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			ZIndex = 24,
			ThemeTag = {
				TextColor3 = "Text",
				PlaceholderColor3 = "SubText",
			},
		})

		local SearchStroke = New("UIStroke", {
			Transparency = 0.65,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "InElementBorder",
			},
		})

		local SearchFrame = New("Frame", {
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, TopContentY),
			BackgroundTransparency = 0.90,
			ClipsDescendants = true,
			ZIndex = 23,
			Parent = DropdownHolderFrame,
			ThemeTag = {
				BackgroundColor3 = "DropdownFrame",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			SearchStroke,
			SearchIcon,
			SearchBox,
		})
		table.insert(TopHeaderFrames, SearchFrame)

		Creator.AddSignal(SearchBox.Focused, function()
			if SectionAccent then
				SearchStroke.Color = SectionAccent
			else
				Creator.OverrideTag(SearchStroke, { Color = "Accent" })
			end
			Creator.Tween(SearchStroke, { Transparency = 0.25 }, Creator.Motion.Fast)
		end)
		Creator.AddSignal(SearchBox.FocusLost, function()
			Creator.OverrideTag(SearchStroke, { Color = "InElementBorder" })
			Creator.Tween(SearchStroke, { Transparency = 0.65 }, Creator.Motion.Fast)
		end)

		TopContentY = TopContentY + 36
	end

	-- Select All / Deselect All Action Bar (borderless soft tonal pills, pinned at top of Multi dropdowns)
	if ShowSelectActions then
		local ActionsHolder = New("Frame", {
			Name = "SelectActionsBar",
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, TopContentY),
			BackgroundTransparency = 1,
			ZIndex = 23,
			Parent = DropdownHolderFrame,
		})
		table.insert(TopHeaderFrames, ActionsHolder)

		local function MakeActionPill(Name, LabelText, IconName, ThemeColorKey, PosXScale, PosXOffset, OnClick)
			local IconObj = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(13, 13),
				Colors = { ThemeColorKey },
			})
			IconObj.IconFrame.ZIndex = 25

			local PillLabel = New("TextLabel", {
				Text = LabelText,
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 13,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				ZIndex = 25,
				ThemeTag = {
					TextColor3 = ThemeColorKey,
				},
			})

			local PillBtn = New("TextButton", {
				Name = Name,
				Size = UDim2.new(0.5, -3, 1, 0),
				Position = UDim2.new(PosXScale, PosXOffset, 0, 0),
				BackgroundTransparency = 0.84,
				Text = "",
				ZIndex = 24,
				Parent = ActionsHolder,
				ThemeTag = {
					BackgroundColor3 = ThemeColorKey,
				},
			}, {
				New("UICorner", {
					CornerRadius = UDim.new(0, 8),
				}),
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				}),
				IconObj.IconFrame,
				PillLabel,
			})

			Creator.AddSignal(PillBtn.MouseEnter, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.72 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseLeave, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.84 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Down, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.62 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Up, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.72 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Click, OnClick)

			return PillBtn
		end

		MakeActionPill("SelectAllBtn", "Select All", "check-check", "Success", 0, 0, function()
			Dropdown:SelectAll(true)
		end)
		MakeActionPill("DeselectAllBtn", "Deselect All", "x", "Danger", 0.5, 3, function()
			Dropdown:DeselectAll(true)
		end)

		TopContentY = TopContentY + 36
	end

	DropdownScrollFrame.Position = UDim2.fromOffset(6, TopContentY)
	DropdownScrollFrame.Size = UDim2.new(1, -12, 1, -(TopContentY + 6))

	local ListSizeX = 190
	local VisibleCount = 0
	local NeedsScroll = false
	local IsAnimatingOpenClose = false

	local function GetViewportSize()
		local cam = workspace.CurrentCamera or Camera
		return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	end

	local OpenedAbove = false

	local function SyncScrollBarState()
		if NeedsScroll and Dropdown.Opened and not IsAnimatingOpenClose then
			DropdownScrollFrame.ScrollingEnabled = true
			DropdownScrollFrame.ScrollBarThickness = 3
			DropdownScrollPadding.PaddingRight = UDim.new(0, 6)
			Creator.Tween(DropdownScrollFrame, { ScrollBarImageTransparency = 0.78 }, Creator.Motion.Fast)
		else
			DropdownScrollFrame.ScrollingEnabled = false
			DropdownScrollFrame.ScrollBarThickness = 0
			DropdownScrollFrame.ScrollBarImageTransparency = 1
			DropdownScrollPadding.PaddingRight = UDim.new(0, 0)
		end
	end

	local function RecalculateListPosition()
		local vp = GetViewportSize()
		local innerPos = DropdownInner.AbsolutePosition
		local innerSize = DropdownInner.AbsoluteSize
		local menuW = DropdownHolderCanvas.Size.X.Offset
		local menuH = DropdownHolderCanvas.Size.Y.Offset

		local targetX = innerPos.X + innerSize.X - menuW
		targetX = math.clamp(targetX, 8, math.max(8, vp.X - menuW - 8))

		local belowY = innerPos.Y + innerSize.Y + 6
		local aboveY = innerPos.Y - menuH - 6
		local targetY = belowY
		OpenedAbove = false
		if belowY + menuH > vp.Y - 8 then
			if aboveY >= 8 then
				targetY = aboveY
				OpenedAbove = true
			else
				targetY = math.clamp(vp.Y - menuH - 8, 8, math.max(8, vp.Y - menuH - 8))
			end
		end

		DropdownHolderCanvas.Position = UDim2.fromOffset(targetX, targetY)
	end

	local function RecalculateListSize()
		local vp = GetViewportSize()
		local minW = math.max(ShowSelectActions and 206 or 176, DropdownInner.AbsoluteSize.X)
		local maxW = Config.MaxWidth or math.min(340, math.max(minW, vp.X - 24))
		local clampedW = math.clamp(ListSizeX, minW, maxW)

		local maxListHeight = Config.MaxHeight or math.min(264, math.max(132, math.floor(vp.Y * 0.44)))
		-- Exact item stack height (no inflated extra bottom gap!)
		local rawContentH = math.max(32, DropdownListLayout.AbsoluteContentSize.Y)
		local listAreaH = math.min(rawContentH, maxListHeight)
		local totalH = TopContentY + listAreaH + 6
		local maxAllowedH = math.max(120, vp.Y - 24)
		if totalH > maxAllowedH then
			totalH = maxAllowedH
			listAreaH = math.max(32, totalH - TopContentY - 6)
		end

		NeedsScroll = rawContentH > (listAreaH + 1)
		DropdownScrollFrame.CanvasSize = UDim2.fromOffset(0, NeedsScroll and rawContentH or 0)
		DropdownHolderCanvas.Size = UDim2.fromOffset(clampedW, totalH)

		if not IsAnimatingOpenClose then
			SyncScrollBarState()
		end
		RecalculateListPosition()
	end

	local function RecalculateCanvasSize()
		local rawContentH = math.max(0, DropdownListLayout.AbsoluteContentSize.Y)
		DropdownScrollFrame.CanvasSize = UDim2.fromOffset(0, NeedsScroll and rawContentH or 0)
	end

	RecalculateListSize()

	Creator.AddSignal(DropdownInner:GetPropertyChangedSignal("AbsolutePosition"), function()
		if Dropdown.Opened then
			RecalculateListPosition()
		end
	end)
	Creator.AddSignal(DropdownListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		RecalculateListSize()
		RecalculateCanvasSize()
	end)

	Creator.AddSignal(DropdownInner.MouseButton1Click, function()
		if Dropdown.Opened then
			Dropdown:Close()
		else
			Dropdown:Open()
		end
	end)

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if not Dropdown.Opened then return end
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			local pos = Input.Position
			local clickX, clickY = pos.X, pos.Y
			local mPos, mSize = DropdownHolderFrame.AbsolutePosition, DropdownHolderFrame.AbsoluteSize
			local tPos, tSize = DropdownInner.AbsolutePosition, DropdownInner.AbsoluteSize

			local inMenu = clickX >= mPos.X and clickX <= mPos.X + mSize.X and clickY >= mPos.Y and clickY <= mPos.Y + mSize.Y
			local inTrigger = clickX >= tPos.X and clickX <= tPos.X + tSize.X and clickY >= tPos.Y and clickY <= tPos.Y + tSize.Y

			if not inMenu and not inTrigger then
				Dropdown:Close()
			end
		end
	end)

	if SearchEnabled then
		Creator.AddSignal(SearchBox:GetPropertyChangedSignal("Text"), function()
			Dropdown.SearchFilter = SearchBox.Text
			Dropdown:ApplySearch()
		end)
	end

	local ScrollFrame = self.ScrollFrame
	local OpenToken = 0

	function Dropdown:Open()
		OpenToken = OpenToken + 1
		local myToken = OpenToken

		for _, otherDrop in next, Library._OpenDropdowns or {} do
			if otherDrop and otherDrop ~= Dropdown and otherDrop.Opened then
				otherDrop:Close()
			end
		end

		Dropdown.Opened = true
		IsAnimatingOpenClose = true

		if ScrollFrame then
			ScrollFrame.ScrollingEnabled = false
		end

		-- Guarantee scrollbar is completely hidden while opening so it NEVER flashes on short dropdowns
		DropdownScrollFrame.ScrollingEnabled = false
		DropdownScrollFrame.ScrollBarThickness = 0
		DropdownScrollFrame.ScrollBarImageTransparency = 1
		DropdownScrollFrame.Visible = true
		for _, hdr in ipairs(TopHeaderFrames) do
			hdr.Visible = true
		end

		RecalculateListSize()
		DropdownScrollFrame.CanvasPosition = Vector2.new(0, 0)

		-- Zero-jitter height expand from trigger edge with clean fade-in (no UIScale, no border flash)
		DropdownHolderFrame.AnchorPoint = OpenedAbove and Vector2.new(0, 1) or Vector2.new(0, 0)
		DropdownHolderFrame.Position = OpenedAbove and UDim2.fromScale(0, 1) or UDim2.fromScale(0, 0)
		DropdownHolderFrame.Size = UDim2.new(1, 0, 0, 10)
		DropdownHolderFrame.BackgroundTransparency = 0.25
		DropdownHolderStroke.Transparency = 1
		DropdownShadow.ImageTransparency = 1
		DropdownHolderCanvas.Visible = true

		local openTween = Creator.Tween(DropdownHolderFrame, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
		}, Creator.Motion.Snappy)
		Creator.Tween(DropdownHolderStroke, { Transparency = 0.42 }, Creator.Motion.Fast)
		Creator.Tween(DropdownShadow, { ImageTransparency = 0.28 }, Creator.Motion.Smooth)
		Creator.Tween(DropdownIco, { Rotation = 180 }, Creator.Motion.Smooth)
		if SectionAccent then
			DropdownInnerStroke.Color = SectionAccent
		else
			Creator.OverrideTag(DropdownInnerStroke, { Color = "Accent" })
		end
		Creator.Tween(DropdownInnerStroke, { Transparency = 0.12 }, Creator.Motion.Fast)

		local function finishOpen()
			if myToken == OpenToken and Dropdown.Opened then
				IsAnimatingOpenClose = false
				SyncScrollBarState()
			end
		end

		if openTween then
			openTween.Completed:Connect(finishOpen)
		else
			finishOpen()
		end
	end

	function Dropdown:Close()
		if not Dropdown.Opened then return end
		OpenToken = OpenToken + 1
		local myToken = OpenToken

		Dropdown.Opened = false
		IsAnimatingOpenClose = true

		if ScrollFrame then
			ScrollFrame.ScrollingEnabled = true
		end

		-- Hide scrollbar IMMEDIATELY before shrinking height so it never flashes during close
		DropdownScrollFrame.ScrollingEnabled = false
		DropdownScrollFrame.ScrollBarThickness = 0
		DropdownScrollFrame.ScrollBarImageTransparency = 1

		Creator.Tween(DropdownIco, { Rotation = 0 }, Creator.Motion.Smooth)
		if SectionAccent then
			DropdownInnerStroke.Color = SectionAccent
		else
			Creator.OverrideTag(DropdownInnerStroke, { Color = "InElementBorder" })
		end
		Creator.Tween(DropdownInnerStroke, { Transparency = 0.56 }, Creator.Motion.Fast)
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.88 }, Creator.Motion.Fast)
		Creator.Tween(DropdownShadow, { ImageTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))

		-- Fade stroke & background out BEFORE height hits 0 so ZERO leftover horizontal line ever renders!
		Creator.Tween(DropdownHolderStroke, { Transparency = 1 }, TweenInfo.new(0.08, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		local closeTween = Creator.Tween(DropdownHolderFrame, {
			Size = UDim2.new(1, 0, 0, 6),
			BackgroundTransparency = 1,
		}, TweenInfo.new(0.13, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))

		task.delay(0.05, function()
			if myToken == OpenToken and not Dropdown.Opened then
				DropdownScrollFrame.Visible = false
				for _, hdr in ipairs(TopHeaderFrames) do
					hdr.Visible = false
				end
			end
		end)

		local function finishClose()
			if myToken == OpenToken and not Dropdown.Opened then
				IsAnimatingOpenClose = false
				DropdownHolderCanvas.Visible = false
				DropdownHolderFrame.Size = UDim2.fromScale(1, 1)
				DropdownHolderFrame.BackgroundTransparency = 0
				DropdownHolderStroke.Transparency = 0.42
				DropdownScrollFrame.Visible = true
				for _, hdr in ipairs(TopHeaderFrames) do
					hdr.Visible = true
				end
			end
		end

		if closeTween then
			closeTween.Completed:Connect(finishClose)
		else
			finishClose()
		end

		if SearchEnabled and SearchBox then
			SearchBox.Text = ""
			Dropdown.SearchFilter = ""
			Dropdown:ApplySearch()
		end
	end

	function Dropdown:Display()
		local Str = ""
		local IconOption = nil

		if Dropdown.Multi then
			local Labels = {}
			local SelectedOptions = {}
			for _, Option in ipairs(Dropdown.NormalizedValues) do
				if Dropdown.Value[Option.Value] then
					table.insert(Labels, Option.Label)
					table.insert(SelectedOptions, Option)
					if not IconOption and Option.Icon then
						IconOption = Option
					end
				end
			end
			Str = table.concat(Labels, ", ")
			DropdownDisplay.Text = (Str == "" and "--" or Str)
			if #SelectedOptions == 1 and SelectedOptions[1].Color then
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", SelectedOptions[1].Color, "Text")
			else
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", nil, "Text")
			end
		else
			local SelectedOption = Dropdown.Value ~= nil and Dropdown.OptionByValue[Dropdown.Value] or nil
			if SelectedOption then
				DropdownDisplay.Text = SelectedOption.Label
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", SelectedOption.Color, "Text")
				if SelectedOption.Icon then
					IconOption = SelectedOption
				end
			else
				Str = Dropdown.Value ~= nil and tostring(Dropdown.Value) or ""
				DropdownDisplay.Text = (Str == "" and "--" or Str)
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", nil, "Text")
			end
		end

		local HasDisplayIcon = IconOption and ApplyIconToImageLabel(DropdownDisplayIcon, IconOption.Icon) or false
		if HasDisplayIcon then
			DropdownDisplayIcon.Visible = true
			Creator.ApplyCustomColor(DropdownDisplayIcon, "ImageColor3", IconOption.IconColor or IconOption.Color or SectionAccent, "Accent")
			DropdownDisplay.Position = UDim2.new(0, 29, 0.5, 0)
			DropdownDisplay.Size = UDim2.new(1, -50, 0, 16)
		else
			DropdownDisplayIcon.Visible = false
			DropdownDisplay.Position = UDim2.new(0, 10, 0.5, 0)
			DropdownDisplay.Size = UDim2.new(1, -32, 0, 16)
		end
	end

	function Dropdown:GetActiveValues()
		if Dropdown.Multi then
			local T = {}
			for Value, Bool in next, Dropdown.Value do
				if Bool then
					table.insert(T, Value)
				end
			end
			return T
		else
			return Dropdown.Value ~= nil and 1 or 0
		end
	end

	function Dropdown:SelectAll(RespectFilter)
		if not Dropdown.Multi then return end
		for Button, Table in next, Dropdown.Buttons do
			if not RespectFilter or Button.Visible then
				Dropdown.Value[Table.Value] = true
			end
		end
		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:DeselectAll(RespectFilter)
		if not Dropdown.Multi then return end
		if RespectFilter and SearchEnabled and Dropdown.SearchFilter ~= "" then
			for Button, Table in next, Dropdown.Buttons do
				if Button.Visible then
					Dropdown.Value[Table.Value] = nil
				end
			end
		else
			Dropdown.Value = {}
		end
		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:BuildDropdownList()
		if not Dropdown.ButtonPool then
			Dropdown.ButtonPool = {}
		end

		Dropdown.Buttons = {}
		Dropdown.NormalizedValues = {}
		Dropdown.OptionByValue = {}

		if Dropdown.NoResultsLabel then
			Dropdown.NoResultsLabel:Destroy()
			Dropdown.NoResultsLabel = nil
		end

		local Count = 0
		local MaxLabelWidth = 0
		local AnyHasIcon = false

		for IdxKey, RawItem in ipairs(Dropdown.Values) do
			local Option = NormalizeOption(RawItem, Config)
			table.insert(Dropdown.NormalizedValues, Option)
			Dropdown.OptionByValue[Option.Value] = Option
			if Option.Icon then
				AnyHasIcon = true
			end

			local Table = {
				Value = Option.Value,
				Label = Option.Label,
				Option = Option,
				Selected = false,
			}

			Count = Count + 1
			local CurrentCount = Count

			local Button, ButtonLabel, ButtonSelector, OptionIcon
			local Cache

			if CurrentCount <= #Dropdown.ButtonPool then
				Cache = Dropdown.ButtonPool[CurrentCount]
				Button = Cache.Button
				ButtonLabel = Cache.Label
				ButtonSelector = Cache.Selector
				OptionIcon = Cache.OptionIcon

				Button.Visible = true
				Button.LayoutOrder = CurrentCount
				ButtonLabel.Text = Option.Label
			else
				local CheckIcon = Icons.Image({
					Icon = "check",
					Size = UDim2.fromOffset(13, 13),
					Colors = { SectionAccent or "Accent" },
				})
				ButtonSelector = CheckIcon.IconFrame
				ButtonSelector.Name = "ButtonSelector"
				ButtonSelector.Position = UDim2.new(0, 9, 0.5, 0)
				ButtonSelector.AnchorPoint = Vector2.new(0, 0.5)
				ButtonSelector.ZIndex = 24

				OptionIcon = New("ImageLabel", {
					Name = "OptionIcon",
					Size = UDim2.fromOffset(15, 15),
					Position = UDim2.new(0, 28, 0.5, 0),
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 1,
					Visible = false,
					ZIndex = 24,
					ThemeTag = {
						ImageColor3 = "SubText",
					},
				})

				ButtonLabel = New("TextLabel", {
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					Text = Option.Label,
					RichText = true,
					TextColor3 = Color3.fromRGB(235, 235, 240),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -38, 1, 0),
					Position = UDim2.fromOffset(30, 0),
					Name = "ButtonLabel",
					ZIndex = 24,
					ThemeTag = { TextColor3 = "Text" },
				})

				Button = New("TextButton", {
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					LayoutOrder = CurrentCount,
					ZIndex = 23,
					Text = "",
					Parent = DropdownScrollFrame,
					ThemeTag = { BackgroundColor3 = "DropdownOption" },
				}, {
					ButtonSelector,
					OptionIcon,
					ButtonLabel,
					New("UICorner", { CornerRadius = UDim.new(0, 8) }),
				})

				local BackMotor, SetBackTransparency = Creator.SpringMotor(1, Button, "BackgroundTransparency", true)
				local SelMotor, SetSelTransparency = Creator.SpringMotor(1, ButtonSelector, "ImageTransparency", true)

				Creator.AddSignal(Button.MouseEnter, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.84 or 0.89)
				end)
				Creator.AddSignal(Button.MouseLeave, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.89 or 1)
				end)
				Creator.AddSignal(Button.MouseButton1Down, function()
					SetBackTransparency(0.80)
				end)
				Creator.AddSignal(Button.MouseButton1Up, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.84 or 0.89)
				end)

				Creator.AddSignal(Button.MouseButton1Click, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					local CurrentValue = CurrentTable.Value
					local Try = not CurrentTable.Selected

					if not Dropdown.Multi and Dropdown:GetActiveValues() == 1 and not Try and not Config.AllowNull then
						return
					end

					if Dropdown.Multi then
						CurrentTable.Selected = Try
						Dropdown.Value[CurrentValue] = CurrentTable.Selected and true or nil
					else
						CurrentTable.Selected = Try
						Dropdown.Value = CurrentTable.Selected and CurrentValue or nil

						for _, OtherButton in next, Dropdown.Buttons do
							OtherButton:UpdateButton()
						end
					end

					CurrentTable:UpdateButton()
					Dropdown:Display()

					Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
					Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

					if not Dropdown.Multi and Config.CloseOnSelect ~= false then
						Dropdown:Close()
					end
				end)

				Cache = {
					Button = Button,
					Label = ButtonLabel,
					Selector = ButtonSelector,
					OptionIcon = OptionIcon,
					SetBackTransparency = SetBackTransparency,
					SetSelTransparency = SetSelTransparency,
				}
				Dropdown.ButtonPool[CurrentCount] = Cache
			end

			local HasItemIcon = ApplyIconToImageLabel(OptionIcon, Option.Icon)
			if HasItemIcon then
				ButtonLabel.Position = UDim2.fromOffset(50, 0)
				ButtonLabel.Size = UDim2.new(1, -58, 1, 0)
			else
				ButtonLabel.Position = UDim2.fromOffset(30, 0)
				ButtonLabel.Size = UDim2.new(1, -38, 1, 0)
			end

			Cache.Table = Table

			local estWidth = math.max(ButtonLabel.TextBounds.X, #Option.Label * 7.5)
			if estWidth > MaxLabelWidth then
				MaxLabelWidth = estWidth
			end

			function Table:UpdateButton()
				local CurrentValue = Table.Value
				if Dropdown.Multi then
					Table.Selected = Dropdown.Value[CurrentValue] == true
					Cache.SetBackTransparency(Table.Selected and 0.89 or 1)
				else
					Table.Selected = (Dropdown.Value == CurrentValue)
					Cache.SetBackTransparency(Table.Selected and 0.89 or 1)
				end

				if Table.Option.Color then
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", Table.Option.Color, "Text")
				elseif Table.Selected and SectionAccent then
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", SectionAccent, "Accent")
				else
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", nil, Table.Selected and "Accent" or "Text")
				end

				if Cache.OptionIcon and Cache.OptionIcon.Visible then
					if Table.Option.IconColor then
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", Table.Option.IconColor, "SubText")
					elseif Table.Selected and SectionAccent then
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", SectionAccent, "Accent")
					else
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", nil, Table.Selected and "Accent" or "SubText")
					end
				end

				Cache.SetSelTransparency(Table.Selected and 0 or 1)
			end

			Table:UpdateButton()
			Dropdown.Buttons[Button] = Table
		end

		if Dropdown.ButtonPool then
			for i = Count + 1, #Dropdown.ButtonPool do
				Dropdown.ButtonPool[i].Button.Visible = false
			end
		end

		VisibleCount = Count

		if Count > 0 then
			local extraPad = AnyHasIcon and 72 or 52
			ListSizeX = MaxLabelWidth + extraPad
		end

		Dropdown:Display()
		RecalculateListSize()
		RecalculateCanvasSize()
	end

	function Dropdown:ApplySearch()
		local filterText = SearchEnabled and Dropdown.SearchFilter ~= "" and string.lower(Dropdown.SearchFilter) or nil
		local Count = 0

		DropdownScrollFrame.CanvasPosition = Vector2.new(0, 0)

		for Button, Table in next, Dropdown.Buttons do
			local matches = true
			if filterText then
				local labelMatch = string.find(string.lower(Table.Label), filterText, 1, true)
				local valueMatch = string.find(string.lower(tostring(Table.Value)), filterText, 1, true)
				if not labelMatch and not valueMatch then
					matches = false
				end
			end

			Button.Visible = matches
			if matches then
				Count = Count + 1
			end
		end

		VisibleCount = Count

		if Count == 0 and SearchEnabled and Dropdown.SearchFilter ~= "" then
			if not Dropdown.NoResultsLabel then
				Dropdown.NoResultsLabel = New("TextLabel", {
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					Text = "No results found",
					TextColor3 = Color3.fromRGB(160, 160, 170),
					TextSize = 14,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -5, 0, 32),
					ZIndex = 24,
					ThemeTag = {
						TextColor3 = "SubText",
					},
				})
			end
			Dropdown.NoResultsLabel.Parent = DropdownScrollFrame
			Dropdown.NoResultsLabel.Visible = true
		else
			if Dropdown.NoResultsLabel then
				Dropdown.NoResultsLabel.Visible = false
			end
		end

		RecalculateListSize()
		RecalculateCanvasSize()
	end

	function Dropdown:SetValues(NewValues)
		if NewValues then
			Dropdown.Values = NewValues
		end

		Dropdown:BuildDropdownList()
	end

	function Dropdown:OnChanged(Func)
		Dropdown.Changed = Func
		Func(Dropdown.Value)
	end

	function Dropdown:SetValue(Val)
		if Dropdown.Multi then
			local nTable = {}

			if type(Val) == "table" then
				for Key, State in next, Val do
					if type(Key) == "number" and State ~= nil then
						if Dropdown.OptionByValue[State] then
							nTable[State] = true
						end
					elseif State == true then
						if Dropdown.OptionByValue[Key] then
							nTable[Key] = true
						end
					end
				end
			end

			Dropdown.Value = nTable
		else
			if Val == nil then
				Dropdown.Value = nil
			elseif Dropdown.OptionByValue[Val] then
				Dropdown.Value = Val
			end
		end

		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()

		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		DropdownFrame:Destroy()
		if DropdownHolderCanvas and DropdownHolderCanvas.Parent then
			DropdownHolderCanvas:Destroy()
		end
		Library.Options[Idx] = nil
	end

	Dropdown:BuildDropdownList()

	local Defaults = {}

	if type(Config.Default) == "string" then
		if Dropdown.OptionByValue[Config.Default] then
			table.insert(Defaults, Config.Default)
		end
	elseif type(Config.Default) == "table" then
		for k, v in next, Config.Default do
			if type(k) == "number" and Dropdown.OptionByValue[v] then
				table.insert(Defaults, v)
			elseif v == true and Dropdown.OptionByValue[k] then
				table.insert(Defaults, k)
			end
		end
	elseif type(Config.Default) == "number" and Dropdown.NormalizedValues[Config.Default] ~= nil then
		table.insert(Defaults, Dropdown.NormalizedValues[Config.Default].Value)
	end

	if #Defaults > 0 then
		if Dropdown.Multi then
			Dropdown.Value = {}
			for _, val in ipairs(Defaults) do
				Dropdown.Value[val] = true
			end
		else
			Dropdown.Value = Defaults[1]
		end

		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
	else
		Dropdown:Display()
	end

	Library.Options[Idx] = Dropdown
	return Dropdown
end

return Element
