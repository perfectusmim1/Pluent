local Root = script.Parent.Parent
local Flipper = require(Root.Packages.Flipper)
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)
local TweenService = game:GetService("TweenService")

local New = Creator.New
local Components = Root.Components

local TabModule = {
	Window = nil,
	Tabs = {},
	Containers = {},
	SelectedTab = 0,
	TabCount = 0,
}

function TabModule:Init(Window)
	TabModule.Window = Window
	TabModule.Tabs = {}
	TabModule.Containers = {}
	TabModule.SelectedTab = 0
	TabModule.TabCount = 0
	return TabModule
end

function TabModule:GetCurrentTabPos()
	local TabHolderPos = TabModule.Window.TabHolder.AbsolutePosition.Y
	local TabPos = TabModule.Tabs[TabModule.SelectedTab].Frame.AbsolutePosition.Y

	return TabPos - TabHolderPos
end

function TabModule:New(Title, Icon, Parent, TabConfig)
	TabConfig = TabConfig or {}
	local Library = require(Root)
	local Window = TabModule.Window
	local Elements = Library.Elements

	TabModule.TabCount = TabModule.TabCount + 1
	local TabIndex = TabModule.TabCount

	local Tab = {
		Selected = false,
		Name = Title,
		Type = "Tab",
		CustomTitleColor = Creator.ResolveColor(TabConfig.TitleColor),
		CustomIconColor = Creator.ResolveColor(TabConfig.IconColor),
		CustomHeaderColor = Creator.ResolveColor(TabConfig.HeaderColor or TabConfig.TitleColor),
		SubTabs = {},
		SubTabOrder = {},
		SelectedSubTab = nil,
		HasSubTabs = false,
	}

	local IsIconMode = Window.TabStyle == "Icons"

	local IconObject = Icons.Image({
		Icon = Icon,
		Size = UDim2.fromOffset(16, 16),
		Colors = { Tab.CustomIconColor or "Tab" },
	})
	local IconFrame = IconObject.IconFrame
	IconFrame.Name = "IconFrame"
	IconFrame.AnchorPoint = IsIconMode and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
	IconFrame.Position = IsIconMode and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0, 12, 0.5, 0)

	local LabelOffset = Icon and 36 or 12
	local LabelRightPadding = 10
	local TextLabel = not IsIconMode and New("TextLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, LabelOffset, 0.5, 0),
		Text = Title,
		RichText = true,
		TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(244, 244, 246),
		TextTransparency = 0,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 15,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0),
		BackgroundTransparency = 1,
		ThemeTag = not Tab.CustomTitleColor and {
			TextColor3 = "Tab",
		} or nil,
	}) or nil

	local TabStroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1,
		Transparency = 1,
		ThemeTag = {
			Color = "ElementBorder",
		},
	})

	Tab.TextLabel = TextLabel
	Tab.IconFrame = IconFrame
	Tab.Stroke = TabStroke

	Tab.Frame = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Parent = Parent,
		ThemeTag = {
			BackgroundColor3 = "SelectedTabBackground",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		TabStroke,
		TextLabel,
		IconFrame,
	})

	Tab.Hovered = false

	local function UpdateTextLabelSize()
		if not TextLabel then return end
		if Tab.Badge and Tab.Badge.Frame then
			local BadgeWidth = Tab.Badge.Frame.AbsoluteSize.X
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding - BadgeWidth - 6, 1, 0)
		else
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0)
		end
	end

	-- Outer wrapper for this Tab's page so normal tabs AND SubTab-enabled tabs animate cleanly
	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ClipsDescendants = true,
		Parent = Window.ContainerHolder,
	})

	local ContainerLayout = New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local TabTitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 22,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		LayoutOrder = -1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})
	if Tab.CustomHeaderColor then
		Creator.ApplyCustomColor(TabTitleLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
	end
	Tab.HeaderLabel = TabTitleLabel

	Tab.ContainerFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -16),
		Position = UDim2.fromOffset(0, 8),
		BackgroundTransparency = 1,
		Parent = Tab.PageFrame,
		Visible = true,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 0.88,
		ScrollBarThickness = 3,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		ContainerLayout,
		TabTitleLabel,
		New("UIPadding", {
			PaddingRight = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 2),
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 12),
		}),
	})

	Creator.AddSignal(ContainerLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Tab.ContainerFrame.CanvasSize = UDim2.new(0, 0, 0, ContainerLayout.AbsoluteContentSize.Y + 24)
	end)

	Tab.Motor, Tab.SetTransparency = Creator.SpringMotor(1, Tab.Frame, "BackgroundTransparency")

	Creator.CreateRipple(Tab.Frame)

	Creator.AddSignal(Tab.Frame.MouseEnter, function()
		Tab.Hovered = true
		if not Tab.Selected then
			Tab.SetTransparency(0.93)
			Creator.Tween(TabStroke, { Transparency = 0.72 }, Creator.Motion.Smooth)
		end
	end)
	Creator.AddSignal(Tab.Frame.MouseLeave, function()
		Tab.Hovered = false
		if not Tab.Selected then
			Tab.SetTransparency(1)
			Creator.Tween(TabStroke, { Transparency = 1 }, Creator.Motion.Smooth)
		end
	end)
	Creator.AddSignal(Tab.Frame.MouseButton1Down, function()
		if not Tab.Selected then
			Tab.SetTransparency(0.87)
		end
	end)
	Creator.AddSignal(Tab.Frame.MouseButton1Up, function()
		if not Tab.Selected then
			Tab.SetTransparency(Tab.Hovered and 0.93 or 1)
		end
	end)
	Creator.AddSignal(Tab.Frame.MouseButton1Click, function()
		TabModule:SelectTab(TabIndex)
	end)

	TabModule.Containers[TabIndex] = Tab.PageFrame
	TabModule.Tabs[TabIndex] = Tab

	Tab.Container = Tab.ContainerFrame
	Tab.ScrollFrame = Tab.Container

	function Tab:SetTitleColor(Color)
		Tab.CustomTitleColor = Creator.ResolveColor(Color)
		if TextLabel then
			Creator.ApplyCustomColor(TextLabel, "TextColor3", Color, "Tab")
		end
	end

	function Tab:SetHeaderColor(Color)
		Tab.CustomHeaderColor = Creator.ResolveColor(Color)
		if Tab.HeaderLabel then
			Creator.ApplyCustomColor(Tab.HeaderLabel, "TextColor3", Color, "Text")
		end
		if Tab.SubTabHeaderLabel then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Color, "Text")
		end
	end

	function Tab:SetIconColor(Color)
		Tab.CustomIconColor = Creator.ResolveColor(Color)
		if IconFrame then
			Creator.ApplyCustomColor(IconFrame, "ImageColor3", Color, Tab.Selected and "Accent" or "Tab")
		end
	end

	function Tab:AddRow(Config)
		local Row = require(Components.Row)(Tab.Container, Tab.ScrollFrame, Config)
		setmetatable(Row, Elements)
		return Row
	end

	function Tab:AddSection(Config)
		if type(Config) == "string" then
			Config = { Title = Config }
		end

		local SectionFrame = require(Components.Section)(Config.Title, Tab.Container, Config.Justify, Config)
		local Section = { Type = "Section" }
		Section.Container = SectionFrame.Container
		Section.ScrollFrame = Tab.Container
		Section.Root = SectionFrame.Root
		Section.TitleLabel = SectionFrame.TitleLabel
		Section.SetTitle = SectionFrame.SetTitle
		Section.SetTitleColor = SectionFrame.SetTitleColor

		function Section:AddRow(RowConfig)
			local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig)
			setmetatable(Row, Elements)
			return Row
		end

		setmetatable(Section, Elements)
		return Section
	end

	----------------------------------------------------------------
	-- SUBTABS (Segmented Pill Bar inside a Tab — PasteBlox+ Style)
	----------------------------------------------------------------
	local function EnsureSubTabShell()
		if Tab.HasSubTabs then
			return
		end
		Tab.HasSubTabs = true
		Tab.ContainerFrame.Visible = false

		-- Fixed header title above SubTabBar
		Tab.SubTabHeaderLabel = New("TextLabel", {
			Name = "TabFixedHeader",
			RichText = true,
			Text = Title,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 21,
			TextXAlignment = "Left",
			TextYAlignment = "Center",
			Size = UDim2.new(1, -10, 0, 26),
			Position = UDim2.fromOffset(2, 12),
			BackgroundTransparency = 1,
			Parent = Tab.PageFrame,
			ThemeTag = {
				TextColor3 = "Text",
			},
		})
		if Tab.CustomHeaderColor then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
		end

		-- Animated sliding active pill behind the selected SubTab button (pure tonal pill, zero clipped accent border)
		Tab.SubTabPill = New("Frame", {
			Name = "ActivePill",
			Size = UDim2.fromOffset(0, 30),
			Position = UDim2.fromOffset(2, 1),
			BackgroundTransparency = 0,
			ZIndex = 1,
			ThemeTag = {
				BackgroundColor3 = "SubTabActive",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			New("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = 1,
				Transparency = 0.65,
				ThemeTag = {
					Color = "InElementBorder",
				},
			}),
		})

		Tab.SubTabListLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		})

		Tab.SubTabButtonHolder = New("Frame", {
			Name = "Buttons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
			}),
			Tab.SubTabListLayout,
		})

		Tab.SubTabScroll = New("ScrollingFrame", {
			Name = "SubTabScroll",
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.fromOffset(3, 3),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ClipsDescendants = true,
		}, {
			Tab.SubTabPill,
			Tab.SubTabButtonHolder,
		})

		Tab.SubTabBarFrame = New("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, -10, 0, 40),
			Position = UDim2.fromOffset(2, 44),
			BackgroundTransparency = 0.04,
			ClipsDescendants = false,
			Parent = Tab.PageFrame,
			ThemeTag = {
				BackgroundColor3 = "SubTabBackground",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 11),
			}),
			New("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = 1,
				Transparency = 0.5,
				ThemeTag = {
					Color = "SubTabBorder",
				},
			}),
			Tab.SubTabScroll,
		})

		Creator.AddSignal(Tab.SubTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)
		Creator.AddSignal(Tab.SubTabBarFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)

		Tab.SubTabContentHolder = New("Frame", {
			Name = "SubTabContentHolder",
			Size = UDim2.new(1, 0, 1, -94),
			Position = UDim2.fromOffset(0, 92),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = Tab.PageFrame,
		})
	end

	function Tab:_UpdateSubTabPill(Instant)
		local Active = Tab.SelectedSubTab
		if not Active or not Tab.SubTabPill or not Active.Button then
			return
		end
		local btn = Active.Button
		local relX = btn.AbsolutePosition.X - Tab.SubTabButtonHolder.AbsolutePosition.X
		local width = btn.AbsoluteSize.X
		if width <= 0 then
			return
		end

		if Instant then
			Tab.SubTabPill.Position = UDim2.fromOffset(relX, 2)
			Tab.SubTabPill.Size = UDim2.fromOffset(width, 30)
		else
			Creator.Tween(Tab.SubTabPill, {
				Position = UDim2.fromOffset(relX, 2),
				Size = UDim2.fromOffset(width, 30),
			}, Creator.Motion.Smooth)
		end
	end

	function Tab:SelectSubTab(Target, Instant)
		if not Tab.HasSubTabs then
			return
		end

		local SubTabObj = nil
		if type(Target) == "number" then
			SubTabObj = Tab.SubTabOrder[Target]
		elseif type(Target) == "string" then
			SubTabObj = Tab.SubTabs[Target]
		elseif type(Target) == "table" then
			SubTabObj = Target
		end

		if not SubTabObj then
			return
		end
		if Tab.SelectedSubTab == SubTabObj and not Instant then
			return
		end

		local prevIndex = Tab.SelectedSubTab and Tab.SelectedSubTab.Index or 0
		Tab.SelectedSubTab = SubTabObj

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			if other.Label then
				other.Label.FontFace = Creator.Font(isActive and Enum.FontWeight.Bold or Enum.FontWeight.SemiBold)
				if other.CustomTitleColor then
					other.Label.TextColor3 = other.CustomTitleColor
					other.Label.TextTransparency = isActive and 0 or 0.25
				else
					other.Label.TextTransparency = 0
					Creator.OverrideTag(other.Label, { TextColor3 = isActive and "Text" or "SubText" })
				end
			end
			if other.IconFrame then
				if other.CustomIconColor then
					other.IconFrame.ImageColor3 = other.CustomIconColor
					other.IconFrame.ImageTransparency = isActive and 0 or 0.35
				else
					other.IconFrame.ImageTransparency = 0
					Creator.OverrideTag(other.IconFrame, { ImageColor3 = isActive and "Accent" or "SubText" })
				end
			end

			if isActive then
				other.ContainerFrame.Visible = true
				if not Instant and prevIndex > 0 then
					local dir = (other.Index >= prevIndex) and 10 or -10
					other.ContainerFrame.Position = UDim2.fromOffset(dir, 0)
					Creator.Tween(other.ContainerFrame, {
						Position = UDim2.fromOffset(0, 0),
					}, Creator.Motion.Smooth)
				else
					other.ContainerFrame.Position = UDim2.fromOffset(0, 0)
				end
			else
				other.ContainerFrame.Visible = false
			end
		end

		task.defer(function()
			Tab:_UpdateSubTabPill(Instant)
		end)
	end

	function Tab:AddSubTab(SubConfig)
		if type(SubConfig) == "string" then
			SubConfig = { Title = SubConfig }
		end
		SubConfig = SubConfig or {}
		local SubTitle = SubConfig.Title or ("SubTab " .. tostring(#Tab.SubTabOrder + 1))

		EnsureSubTabShell()

		local SubIndex = #Tab.SubTabOrder + 1
		local CustomTitleColor = Creator.ResolveColor(SubConfig.TitleColor)
		local CustomIconColor = Creator.ResolveColor(SubConfig.IconColor)

		local SubIconFrame = nil
		if SubConfig.Icon then
			local SubIconObj = Icons.Image({
				Icon = SubConfig.Icon,
				Size = UDim2.fromOffset(14, 14),
				Colors = { CustomIconColor or "SubText" },
			})
			SubIconFrame = SubIconObj.IconFrame
			SubIconFrame.LayoutOrder = 1
		end

		local SubLabel = New("TextLabel", {
			RichText = true,
			Text = SubTitle,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextColor3 = CustomTitleColor or Color3.fromRGB(174, 174, 184),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ThemeTag = not CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local ButtonChildren = {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			SubLabel,
		}
		if SubIconFrame then
			table.insert(ButtonChildren, SubIconFrame)
		end

		local SubButton = New("TextButton", {
			Name = "SubTab_" .. SubTitle,
			Size = UDim2.new(0, 0, 0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = SubIndex,
			ZIndex = 3,
			Parent = Tab.SubTabButtonHolder,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, ButtonChildren)

		local SubLayout = New("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})

		local SubContainerFrame = New("ScrollingFrame", {
			Name = "SubTabContent_" .. SubTitle,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Parent = Tab.SubTabContentHolder,
			Visible = false,
			BottomImage = "rbxassetid://6889812791",
			MidImage = "rbxassetid://6889812721",
			TopImage = "rbxassetid://6276641225",
			ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
			ScrollBarImageTransparency = 0.88,
			ScrollBarThickness = 3,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, {
			SubLayout,
			New("UIPadding", {
				PaddingRight = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 2),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 12),
			}),
		})

		Creator.AddSignal(SubLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			SubContainerFrame.CanvasSize = UDim2.new(0, 0, 0, SubLayout.AbsoluteContentSize.Y + 20)
		end)

		local SubTab = {
			Name = SubTitle,
			Index = SubIndex,
			Type = "SubTab",
			Selected = false,
			Button = SubButton,
			Label = SubLabel,
			IconFrame = SubIconFrame,
			CustomTitleColor = CustomTitleColor,
			CustomIconColor = CustomIconColor,
			ContainerFrame = SubContainerFrame,
			Container = SubContainerFrame,
			ScrollFrame = SubContainerFrame,
		}

		function SubTab:SetTitle(NewText)
			SubTab.Name = NewText
			SubLabel.Text = NewText
			task.defer(function()
				if SubTab.Selected then
					Tab:_UpdateSubTabPill(false)
				end
			end)
		end

		function SubTab:SetTitleColor(Color)
			SubTab.CustomTitleColor = Creator.ResolveColor(Color)
			Creator.ApplyCustomColor(SubLabel, "TextColor3", Color, SubTab.Selected and "Text" or "SubText")
			SubLabel.TextTransparency = (SubTab.CustomTitleColor and not SubTab.Selected) and 0.32 or 0
		end

		function SubTab:SetIconColor(Color)
			SubTab.CustomIconColor = Creator.ResolveColor(Color)
			if SubIconFrame then
				Creator.ApplyCustomColor(SubIconFrame, "ImageColor3", Color, SubTab.Selected and "Accent" or "SubText")
				SubIconFrame.ImageTransparency = (SubTab.CustomIconColor and not SubTab.Selected) and 0.35 or 0
			end
		end

		function SubTab:AddRow(RowConfig)
			local Row = require(Components.Row)(SubTab.Container, SubTab.ScrollFrame, RowConfig)
			setmetatable(Row, Elements)
			return Row
		end

		function SubTab:AddSection(Config)
			if type(Config) == "string" then
				Config = { Title = Config }
			end

			local SectionFrame = require(Components.Section)(Config.Title, SubTab.Container, Config.Justify, Config)
			local Section = { Type = "Section" }
			Section.Container = SectionFrame.Container
			Section.ScrollFrame = SubTab.Container
			Section.Root = SectionFrame.Root
			Section.TitleLabel = SectionFrame.TitleLabel
			Section.SetTitle = SectionFrame.SetTitle
			Section.SetTitleColor = SectionFrame.SetTitleColor

			function Section:AddRow(RowConfig)
				local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig)
				setmetatable(Row, Elements)
				return Row
			end

			setmetatable(Section, Elements)
			return Section
		end

		Creator.AddSignal(SubButton.MouseEnter, function()
			if not SubTab.Selected then
				Creator.Tween(SubButton, { BackgroundTransparency = 0.93 }, Creator.Motion.Fast)
				if not SubTab.CustomTitleColor then
					Creator.OverrideTag(SubLabel, { TextColor3 = "Text" })
				else
					SubLabel.TextTransparency = 0.12
				end
			end
		end)

		Creator.AddSignal(SubButton.MouseLeave, function()
			if not SubTab.Selected then
				Creator.Tween(SubButton, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
				if not SubTab.CustomTitleColor then
					Creator.OverrideTag(SubLabel, { TextColor3 = "SubText" })
				else
					SubLabel.TextTransparency = 0.32
				end
			end
		end)

		Creator.AddSignal(SubButton.MouseButton1Click, function()
			SubButton.BackgroundTransparency = 1
			Tab:SelectSubTab(SubTab)
		end)

		Creator.AddSignal(SubButton:GetPropertyChangedSignal("AbsoluteSize"), function()
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(true)
			end
		end)

		setmetatable(SubTab, Elements)
		Tab.SubTabs[SubTitle] = SubTab
		table.insert(Tab.SubTabOrder, SubTab)

		if SubIndex == 1 then
			Tab:SelectSubTab(SubTab, true)
		end

		return SubTab
	end

	function Tab:AddSubTabBar(BarConfig)
		BarConfig = BarConfig or {}
		local List = BarConfig.SubTabs or BarConfig
		local Map = {}

		for _, Entry in ipairs(List) do
			local SubObj = Tab:AddSubTab(Entry)
			Map[SubObj.Name] = SubObj
		end

		if BarConfig.Default and Map[BarConfig.Default] then
			Tab:SelectSubTab(Map[BarConfig.Default], true)
		elseif #Tab.SubTabOrder > 0 then
			Tab:SelectSubTab(1, true)
		end

		return Map
	end

	function Tab:AddBadge(Config)
		if self.Badge then
			self.Badge:Destroy()
		end

		Config = Config or {}

		local BgColor = Config.Color
		local TextColor = Config.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"

		if not UseTheme and not TextColor then
			if IsGradient then
				local Total = 0
				local Keypoints = BgColor.Keypoints
				for _, Keypoint in ipairs(Keypoints) do
					local C = Keypoint.Value
					Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
				end
				local AvgLuminance = Total / #Keypoints
				if AvgLuminance > 0.55 then
					TextColor = Color3.fromRGB(30, 30, 30)
				else
					TextColor = Color3.fromRGB(255, 255, 255)
				end
			else
				local r, g, b = BgColor.R, BgColor.G, BgColor.B
				local luminance = 0.299 * r + 0.587 * g + 0.114 * b
				if luminance > 0.55 then
					TextColor = Color3.fromRGB(30, 30, 30)
				else
					TextColor = Color3.fromRGB(255, 255, 255)
				end
			end
		end

		local Children = {
			New("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
			}),
			New("UIListLayout", {
				Padding = UDim.new(0, 3),
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		}

		if IsGradient then
			table.insert(Children, New("UIGradient", {
				Color = BgColor,
				Rotation = Config.Rotation or 0,
			}))
		end

		if Config.Icon then
			local IconObject = Icons.Image({
				Icon = Config.Icon,
				Size = UDim2.fromOffset(10, 10),
				Colors = { TextColor or (UseTheme and "Accent") or Color3.fromRGB(255, 255, 255) },
			})
			table.insert(Children, IconObject.IconFrame)
		end

		local LabelColor, LabelThemeTag
		if TextColor then
			LabelColor = TextColor
			LabelThemeTag = nil
		elseif UseTheme then
			LabelColor = Creator.GetThemeProperty("Accent")
			LabelThemeTag = { TextColor3 = "Accent" }
		else
			LabelColor = Color3.fromRGB(255, 255, 255)
			LabelThemeTag = nil
		end

		table.insert(Children, New("TextLabel", {
			Text = Config.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 11,
			TextColor3 = LabelColor,
			ThemeTag = LabelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
		}))

		local TargetPosition
		local TargetAnchorPoint
		if IsIconMode then
			TargetAnchorPoint = Vector2.new(1, 0)
			TargetPosition = UDim2.new(1, -4, 0, 4)
		else
			TargetAnchorPoint = Vector2.new(1, 0.5)
			TargetPosition = UDim2.new(1, -8, 0.5, 0)
		end

		local TagFrame
		if UseTheme then
			TagFrame = New("Frame", {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = Creator.GetThemeProperty("Accent"),
				BackgroundTransparency = 0.88,
				ThemeTag = {
					BackgroundColor3 = "Accent",
				},
				AnchorPoint = TargetAnchorPoint,
				Position = TargetPosition,
				Parent = self.Frame,
			}, Children)
		else
			TagFrame = New("Frame", {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = IsGradient and Color3.fromRGB(255, 255, 255) or BgColor,
				BackgroundTransparency = Config.BackgroundTransparency or 0,
				AnchorPoint = TargetAnchorPoint,
				Position = TargetPosition,
				Parent = self.Frame,
			}, Children)
		end

		local Tag = {
			Frame = TagFrame,
		}

		function Tag:Destroy()
			TagFrame:Destroy()
			if Tab.Badge == Tag then
				Tab.Badge = nil
			end
			UpdateTextLabelSize()
		end

		function Tag:SetTitle(Text)
			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.Text = Text
			end
		end

		function Tag:SetColor(ColorData)
			local TargetColor
			local Rotation = 0
			local IsColorSequence = false

			if typeof(ColorData) == "Color3" then
				TargetColor = ColorData
			elseif typeof(ColorData) == "ColorSequence" then
				TargetColor = ColorData
				IsColorSequence = true
			elseif typeof(ColorData) == "table" then
				TargetColor = ColorData.Color
				Rotation = ColorData.Rotation or 0
				IsColorSequence = typeof(TargetColor) == "ColorSequence"
			end

			if not TargetColor then return end

			local Gradient = TagFrame:FindFirstChildOfClass("UIGradient")
			local ComputedTextColor

			if IsColorSequence then
				local Total = 0
				local Keypoints = TargetColor.Keypoints
				for _, Keypoint in ipairs(Keypoints) do
					local C = Keypoint.Value
					Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
				end
				local AvgLuminance = Total / #Keypoints
				ComputedTextColor = AvgLuminance > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)

				if not Gradient then
					Gradient = New("UIGradient", { Parent = TagFrame })
				end
				Gradient.Enabled = true
				Gradient.Color = TargetColor
				Gradient.Rotation = Rotation
				TagFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
			else
				if Gradient then
					Gradient.Enabled = false
				end

				local luminance = 0.299 * TargetColor.R + 0.587 * TargetColor.G + 0.114 * TargetColor.B
				ComputedTextColor = luminance > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)

				TagFrame.BackgroundColor3 = TargetColor
				TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
			end

			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.TextColor3 = ComputedTextColor
				if Creator.Registry[BadgeLabel] then
					Creator.Registry[BadgeLabel].Properties.TextColor3 = nil
				end
			end

			local ImageLabel = TagFrame:FindFirstChildOfClass("ImageLabel")
			if ImageLabel then
				ImageLabel.ImageColor3 = ComputedTextColor
				if Creator.Registry[ImageLabel] then
					Creator.Registry[ImageLabel].Properties.ImageColor3 = nil
				end
			end

			if Creator.Registry[TagFrame] then
				Creator.Registry[TagFrame].Properties.BackgroundColor3 = nil
			end
		end

		self.Badge = Tag

		Creator.AddSignal(TagFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			UpdateTextLabelSize()
		end)

		UpdateTextLabelSize()

		return Tag
	end

	setmetatable(Tab, Elements)
	return Tab
end

function TabModule:SelectTab(Tab)
	local Window = TabModule.Window

	if not TabModule.Tabs[Tab] then
		return
	end
	if TabModule.SelectedTab == Tab then
		return
	end

	TabModule.SelectedTab = Tab

	for _, TabObject in next, TabModule.Tabs do
		TabObject.SetTransparency(1)
		TabObject.Selected = false
		Creator.OverrideTag(TabObject.Frame, { BackgroundColor3 = "SelectedTabBackground" })
		if TabObject.Stroke then
			Creator.Tween(TabObject.Stroke, { Transparency = 1 }, Creator.Motion.Smooth)
		end

		if TabObject.TextLabel then
			TabObject.TextLabel.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
			if TabObject.CustomTitleColor then
				TabObject.TextLabel.TextColor3 = TabObject.CustomTitleColor
			else
				Creator.OverrideTag(TabObject.TextLabel, { TextColor3 = "SubText" })
			end
		end
		if TabObject.IconFrame then
			if TabObject.CustomIconColor then
				TabObject.IconFrame.ImageColor3 = TabObject.CustomIconColor
			else
				Creator.OverrideTag(TabObject.IconFrame, { ImageColor3 = "SubText" })
			end
		end
	end

	local SelectedTab = TabModule.Tabs[Tab]
	Creator.OverrideTag(SelectedTab.Frame, { BackgroundColor3 = "Hover" })
	SelectedTab.SetTransparency(0.92)
	SelectedTab.Selected = true
	if SelectedTab.Stroke then
		Creator.OverrideTag(SelectedTab.Stroke, { Color = "InElementBorder" })
		Creator.Tween(SelectedTab.Stroke, { Transparency = 0.68 }, Creator.Motion.Smooth)
	end

	if SelectedTab.TextLabel then
		SelectedTab.TextLabel.FontFace = Creator.Font(Enum.FontWeight.Bold)
		if SelectedTab.CustomTitleColor then
			SelectedTab.TextLabel.TextColor3 = SelectedTab.CustomTitleColor
		else
			Creator.OverrideTag(SelectedTab.TextLabel, { TextColor3 = "Text" })
		end
	end
	if SelectedTab.IconFrame then
		if SelectedTab.CustomIconColor then
			SelectedTab.IconFrame.ImageColor3 = SelectedTab.CustomIconColor
		else
			Creator.OverrideTag(SelectedTab.IconFrame, { ImageColor3 = "Accent" })
		end
	end

	-- Animate shared sidebar indicator smoothly (PasteBlox cubic-bezier / Quint feel)
	if Window.SidebarIndicator then
		task.defer(function()
			local tabFrame = SelectedTab.Frame
			if not tabFrame or not Window.Root then return end
			local tabAbsY = tabFrame.AbsolutePosition.Y
			local windowAbsY = Window.Root.AbsolutePosition.Y
			local relY = tabAbsY - windowAbsY + tabFrame.AbsoluteSize.Y / 2
			TweenService:Create(
				Window.SidebarIndicator,
				TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(0, relY), BackgroundTransparency = 0 }
			):Play()
		end)
	end

	for _, Container in next, TabModule.Containers do
		Container.Visible = false
	end

	local ActivePage = TabModule.Containers[Tab]
	ActivePage.Visible = true
	ActivePage.Position = UDim2.fromOffset(0, 8)
	Creator.Tween(ActivePage, { Position = UDim2.fromOffset(0, 0) }, Creator.Motion.Smooth)

	if SelectedTab.HasSubTabs then
		task.defer(function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
		task.delay(0.05, function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
	end
end

return TabModule
