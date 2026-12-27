-- Tactile Drag-and-Drop Reorderable Priority List (`AddOrderList`, Pluent v2.1):
--   - Press & hold anywhere on a row (or its 6-dot drag grip) and drag up/down to reorder live!
--   - Works seamlessly on PC Mouse and Mobile Touch (locks ancestor scroll during drag).
--   - Floating lifted ghost card + crisp 2px $Accent drop indicator line in Overlay layer.
--   - Inline `^` / `v` move buttons + `...` quick action popover (Move to Top / Move to Bottom).
--   - Full SaveManager (`Type = "OrderList"`) + dynamic `SetValues(items, preserveOrder)` support.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)
local Themes = require(Root.Themes)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "OrderList"

local function normalizeItems(rawValues)
	local out = {}
	local byKey = {}
	for _, raw in ipairs(rawValues or {}) do
		local entry
		if type(raw) == "table" then
			local val = raw.Value ~= nil and tostring(raw.Value) or tostring(raw.Label or raw.Title or "")
			if val ~= "" and not byKey[val] then
				entry = {
					Value = val,
					Label = tostring(raw.Label or raw.Title or val),
					Color = Creator.ResolveColor(raw.Color or raw.TextColor),
					Icon = raw.Icon,
					IconColor = Creator.ResolveColor(raw.IconColor) or Creator.ResolveColor(raw.Color or raw.TextColor),
					Tag = raw.Tag and tostring(raw.Tag) or nil,
					TagColor = Creator.ResolveColor(raw.TagColor),
				}
			end
		else
			local val = tostring(raw or "")
			if val ~= "" and not byKey[val] then
				entry = {
					Value = val,
					Label = val,
				}
			end
		end
		if entry then
			byKey[entry.Value] = entry
			table.insert(out, entry)
		end
	end
	return out, byKey
end

local function readableTint(col, ground, isDark)
	if not col then
		return nil
	end
	if Themes.Contrast(col, ground) >= 4.2 then
		return col
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = col:Lerp(target, step / 12)
		if Themes.Contrast(cand, ground) >= 4.3 then
			return cand
		end
	end
	return col:Lerp(target, 0.5)
end

-- Crisp 2x3 vector 6-dot drag grip (razor-sharp at any DPI/scale, zero external asset IDs)
local function createGripDots(parent)
	local grip = New("Frame", {
		Name = "Grip",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(10, 14),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = parent,
	})
	local dots = {}
	for r = 0, 2 do
		for c = 0, 1 do
			local dot = New("Frame", {
				Name = "D" .. r .. c,
				Position = UDim2.fromOffset(c * 5 + 1, r * 5 + 1),
				Size = UDim2.fromOffset(2, 2),
				BorderSizePixel = 0,
				ZIndex = 6,
				Parent = grip,
				ThemeTag = { BackgroundColor3 = "Faint" },
			}, { Creator.Round() })
			table.insert(dots, dot)
		end
	end
	return grip, dots
end

function Element:New(Idx, Config)
	local Library = self.Library
	assert(type(Idx) == "string" and Idx ~= "", "OrderList - Missing Idx")
	Config = Config or {}

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local ExplicitTitleColor = Creator.ResolveColor(Config.TitleColor)
	local TitleText = Config.Title
	local DescText = Config.Description
	local RowHeight = math.max(30, tonumber(Config.RowHeight) or 34)
	local RowGap = tonumber(Config.Gap) or 4
	local MaxHeight = tonumber(Config.MaxHeight) or 232
	local ShowArrows = Config.ShowArrows ~= false
	local ShowMenu = Config.ShowMenu ~= false

	local Items, ItemsByKey = normalizeItems(Config.Values or Config.Default or {})

	local OrderList = {
		Value = {},
		Callback = Config.Callback or function() end,
		Changed = nil,
		Type = "OrderList",
	}

	local function buildValueCopy()
		local arr = {}
		for i, item in ipairs(Items) do
			arr[i] = item.Value
		end
		return arr
	end

	-- Apply initial Default order if provided
	if type(Config.Default) == "table" and #Config.Default > 0 then
		local reordered = {}
		local seen = {}
		for _, v in ipairs(Config.Default) do
			local k = type(v) == "table" and tostring(v.Value or v.Label or "") or tostring(v or "")
			if ItemsByKey[k] and not seen[k] then
				seen[k] = true
				table.insert(reordered, ItemsByKey[k])
			end
		end
		for _, item in ipairs(Items) do
			if not seen[item.Value] then
				seen[item.Value] = true
				table.insert(reordered, item)
			end
		end
		Items = reordered
	end
	OrderList.Value = buildValueCopy()

	local TitleLbl = nil
	if TitleText and TitleText ~= "" then
		TitleLbl = New("TextLabel", {
			Name = "OrderListTitle",
			Text = tostring(TitleText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(TitleLbl, "TextColor3", ExplicitTitleColor, "Text")
		end
	end

	local DescLbl = nil
	if DescText and DescText ~= "" then
		DescLbl = New("TextLabel", {
			Name = "OrderListDesc",
			Text = tostring(DescText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			TextSize = 13,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = { TextColor3 = "SubText" },
		})
	end

	local ListScroll = New("ScrollingFrame", {
		Name = "OrderScroll",
		Size = UDim2.new(1, 0, 0, 44),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.35,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ScrollingEnabled = false,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
	}, {
		Creator.Pad(5, 5, 5, 5),
		Creator.List("y", RowGap),
	})

	local ShellStroke = Creator.Stroke("Line", 0, 1, "inner")
	local Shell = New("Frame", {
		Name = "OrderShell",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = false,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(Creator.Radius.Control),
		ShellStroke,
		ListScroll,
	})

	local StackChildren = {
		Creator.List("y", 6),
	}
	if TitleLbl then
		table.insert(StackChildren, TitleLbl)
	end
	if DescLbl then
		table.insert(StackChildren, DescLbl)
	end
	table.insert(StackChildren, Shell)

	local RootFrame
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
			Name = "OrderPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(10, 16, 12, 16),
			New("Frame", {
				Name = "Stack",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, StackChildren),
		})
		RootFrame = New("Frame", {
			Name = "OrderList_" .. Idx,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, {
			Divider,
			PadWrap,
		})
	else
		RootFrame = New("Frame", {
			Name = "OrderList_" .. Idx,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, StackChildren)
	end

	Creator.ApplyOrder(self.Container, RootFrame, Config)
	OrderList.Frame = RootFrame

	local rowNodes = {}
	local activeMenuClose = nil

	local function closeMenu()
		if activeMenuClose then
			local fn = activeMenuClose
			activeMenuClose = nil
			pcall(fn)
		end
	end

	local function fireChanged()
		OrderList.Value = buildValueCopy()
		Library:SafeCallback(OrderList.Callback, OrderList.Value)
		Library:SafeCallback(OrderList.Changed, OrderList.Value)
	end

	local rebuildRows -- forward declaration

	local function moveItem(fromIdx, toIdx, silent)
		local n = #Items
		if fromIdx < 1 or fromIdx > n or toIdx < 1 or toIdx > n or fromIdx == toIdx then
			return false
		end
		local moved = table.remove(Items, fromIdx)
		table.insert(Items, toIdx, moved)
		rebuildRows()
		if not silent then
			fireChanged()
		else
			OrderList.Value = buildValueCopy()
		end
		return true
	end

	local function openRowMenu(anchorBtn, idx)
		closeMenu()
		if not Overlay.Root then
			return
		end
		local t = Creator.GetTheme()
		local menuW = 136
		local menuH = 68
		local x, y, openedUp = Overlay.Place(anchorBtn, menuW, menuH, "right", nil)

		local backdrop = New("TextButton", {
			Name = "OrderMenuBackdrop",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 240,
			Parent = Overlay.Root,
		})

		local menuFrame = New("Frame", {
			Name = "OrderQuickMenu",
			AnchorPoint = Vector2.new(0, openedUp and 1 or 0),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(menuW, menuH),
			BackgroundColor3 = t.Raised,
			ZIndex = 245,
			Parent = Overlay.Root,
		}, {
			Creator.Corner(8),
			Creator.Stroke("Strong", 0, 1, "inner"),
			Creator.Pad(4, 4, 4, 4),
			Creator.List("y", 2),
		})

		local closed = false
		local popOverlay = nil
		local function doClose()
			if closed then
				return
			end
			closed = true
			if activeMenuClose == doClose then
				activeMenuClose = nil
			end
			if popOverlay then
				popOverlay()
				popOverlay = nil
			end
			if backdrop and backdrop.Parent then
				backdrop:Destroy()
			end
			if menuFrame and menuFrame.Parent then
				menuFrame:Destroy()
			end
		end
		activeMenuClose = doClose
		popOverlay = Overlay.Push(doClose)

		backdrop.Activated:Connect(doClose)

		local function addMenuItem(label, iconName, enabled, onClick)
			local ico = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(13, 13), Colors = {} }).IconFrame
			ico.AnchorPoint = Vector2.new(0, 0.5)
			ico.Position = UDim2.new(0, 8, 0.5, 0)
			ico.ImageColor3 = enabled and t.SubText or t.Faint
			ico.ZIndex = 248

			local lbl = New("TextLabel", {
				Text = label,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(28, 0),
				Size = UDim2.new(1, -34, 1, 0),
				BackgroundTransparency = 1,
				TextColor3 = enabled and t.Text or t.Faint,
				ZIndex = 248,
			})

			local btn = New("TextButton", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = t.Hover,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 247,
				Parent = menuFrame,
			}, {
				Creator.Corner(6),
				ico,
				lbl,
			})

			if enabled then
				btn.MouseEnter:Connect(function()
					if Creator.CanHover() then
						Motion.spring(btn, { BackgroundTransparency = 0 }, 9, 1)
					end
				end)
				btn.MouseLeave:Connect(function()
					Motion.spring(btn, { BackgroundTransparency = 1 }, 7, 1)
				end)
				btn.Activated:Connect(function()
					doClose()
					onClick()
				end)
			end
		end

		addMenuItem("Move to Top", "arrow-up", idx > 1, function()
			moveItem(idx, 1)
		end)
		addMenuItem("Move to Bottom", "arrow-down", idx < #Items, function()
			moveItem(idx, #Items)
		end)
	end

	local function makeIconBtn(parent, iconName, posXOffset, enabled, onActivate)
		local ico = Icons.Image({
			Icon = iconName,
			Size = UDim2.fromOffset(13, 13),
			Colors = {},
		}).IconFrame
		ico.AnchorPoint = Vector2.new(0.5, 0.5)
		ico.Position = UDim2.fromScale(0.5, 0.5)
		ico.ZIndex = 7

		local btn = New("TextButton", {
			Name = "Act_" .. iconName,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, posXOffset, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 7,
			Parent = parent,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, {
			Creator.Corner(5),
			ico,
		})

		local function paintIcon(t, hov)
			t = t or Creator.GetTheme()
			if not enabled then
				ico.ImageColor3 = t.Faint
				ico.ImageTransparency = 0.45
			elseif hov then
				ico.ImageColor3 = t.Text
				ico.ImageTransparency = 0
			else
				ico.ImageColor3 = t.SubText
				ico.ImageTransparency = 0.08
			end
		end
		paintIcon(nil, false)

		if enabled then
			btn.MouseEnter:Connect(function()
				if Creator.CanHover() then
					Motion.spring(btn, { BackgroundTransparency = 0 }, 9, 1)
					paintIcon(nil, true)
				end
			end)
			btn.MouseLeave:Connect(function()
				Motion.spring(btn, { BackgroundTransparency = 1 }, 7, 1)
				paintIcon(nil, false)
			end)
			btn.Activated:Connect(function()
				onActivate(btn)
			end)
		end

		return btn, paintIcon
	end

	rebuildRows = function()
		closeMenu()
		for _, node in ipairs(rowNodes) do
			if node and node.Frame then
				node.Frame:Destroy()
			end
		end
		table.clear(rowNodes)

		local t = Creator.GetTheme()
		local count = #Items
		local accentCol = SectionAccent or t.Accent

		for idx, item in ipairs(Items) do
			local rowStroke = Creator.Stroke("Line", 0, 1, "inner")
			local rowFrame = New("Frame", {
				Name = "Item_" .. idx,
				Size = UDim2.new(1, 0, 0, RowHeight),
				BackgroundColor3 = t.Panel,
				BorderSizePixel = 0,
				LayoutOrder = idx,
				ZIndex = 5,
				Parent = ListScroll,
			}, {
				Creator.Corner(7),
				rowStroke,
			})

			local _, gripDots = createGripDots(rowFrame)

			local rankLbl = New("TextLabel", {
				Name = "Rank",
				Text = tostring(idx),
				FontFace = Creator.Mono(Enum.FontWeight.SemiBold),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Center,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 26, 0.5, 0),
				Size = UDim2.fromOffset(18, 20),
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = rowFrame,
				ThemeTag = { TextColor3 = "SubText" },
			})

			local leftX = 48
			local itemIconImg = nil
			if item.Icon and item.Icon ~= "" then
				local isRaw = string.sub(item.Icon, 1, 13) == "rbxassetid://"
				if isRaw then
					itemIconImg = New("ImageLabel", {
						Name = "ItemIcon",
						Image = item.Icon,
						ImageColor3 = item.IconColor or Color3.new(1, 1, 1),
						ScaleType = Enum.ScaleType.Fit,
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, leftX, 0.5, 0),
						Size = UDim2.fromOffset(16, 16),
						BackgroundTransparency = 1,
						ZIndex = 6,
						Parent = rowFrame,
					})
					leftX += 22
				else
					local io = Icons.Image({ Icon = item.Icon, Size = UDim2.fromOffset(14, 14), Colors = {} })
					if io and io.IconFrame and io.IconFrame.Image ~= "" then
						itemIconImg = io.IconFrame
						itemIconImg.AnchorPoint = Vector2.new(0, 0.5)
						itemIconImg.Position = UDim2.new(0, leftX, 0.5, 0)
						itemIconImg.ImageColor3 = item.IconColor and readableTint(item.IconColor, t.Panel, t.Dark) or t.SubText
						itemIconImg.ZIndex = 6
						itemIconImg.Parent = rowFrame
						leftX += 20
					elseif io and io.IconFrame then
						io.IconFrame:Destroy()
					end
				end
			end

			local rightInset = 8
			local actionPainters = {}
			if ShowArrows then
				local _, pDown = makeIconBtn(rowFrame, "chevron-down", -rightInset, idx < count, function()
					moveItem(idx, idx + 1)
				end)
				table.insert(actionPainters, pDown)
				rightInset += 24

				local _, pUp = makeIconBtn(rowFrame, "chevron-up", -rightInset, idx > 1, function()
					moveItem(idx, idx - 1)
				end)
				table.insert(actionPainters, pUp)
				rightInset += 24
			end
			if ShowMenu and count > 2 then
				local _, pMore = makeIconBtn(rowFrame, "more-horizontal", -rightInset, true, function(btn)
					openRowMenu(btn, idx)
				end)
				table.insert(actionPainters, pMore)
				rightInset += 24
			end

			local labelColor = item.Color and readableTint(item.Color, t.Panel, t.Dark) or t.Text
			local labelLbl = New("TextLabel", {
				Name = "Label",
				Text = item.Label,
				RichText = true,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromOffset(leftX, 0),
				Size = UDim2.new(1, -(leftX + rightInset + 6), 1, 0),
				BackgroundTransparency = 1,
				TextColor3 = labelColor,
				ZIndex = 6,
				Parent = rowFrame,
			})
			Creator.OverflowHint(rowFrame, labelLbl)

			-- Drag hitbox covers left + label area (leaving right arrow/menu buttons cleanly clickable!)
			local dragHandle = New("TextButton", {
				Name = "DragHit",
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, -(rightInset + 4), 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 6,
				Parent = rowFrame,
			})

			local nodeInfo = {
				Index = idx,
				Item = item,
				Frame = rowFrame,
				Stroke = rowStroke,
				Label = labelLbl,
				GripDots = gripDots,
				ActionPainters = actionPainters,
				_Hovering = false,
				_Dragging = false,
			}

			local function paintRow(theme, animate)
				theme = theme or Creator.GetTheme()
				local bg = nodeInfo._Dragging and theme.Recessed or (nodeInfo._Hovering and theme.Hover or theme.Panel)
				local rim = nodeInfo._Dragging and (SectionAccent or theme.Accent) or (nodeInfo._Hovering and theme.Strong or theme.Line)
				if animate and not Creator.IsReducedMotion() then
					Motion.spring(rowFrame, { BackgroundColor3 = bg }, 9, 1)
					Motion.spring(rowStroke, { Color = rim }, 9, 1)
				else
					Motion.set(rowFrame, { BackgroundColor3 = bg })
					Motion.set(rowStroke, { Color = rim })
				end
				labelLbl.TextColor3 = item.Color and readableTint(item.Color, bg, theme.Dark) or theme.Text
				labelLbl.TextTransparency = nodeInfo._Dragging and 0.45 or 0
				rankLbl.TextTransparency = nodeInfo._Dragging and 0.45 or 0
				for _, d in ipairs(gripDots) do
					d.BackgroundColor3 = (nodeInfo._Hovering or nodeInfo._Dragging) and theme.SubText or theme.Faint
				end
				for _, pfn in ipairs(actionPainters) do
					pfn(theme, false)
				end
			end
			nodeInfo.Paint = paintRow

			dragHandle.MouseEnter:Connect(function()
				if not Creator.CanHover() or nodeInfo._Dragging then
					return
				end
				nodeInfo._Hovering = true
				paintRow(nil, true)
			end)
			dragHandle.MouseLeave:Connect(function()
				if nodeInfo._Dragging then
					return
				end
				nodeInfo._Hovering = false
				paintRow(nil, true)
			end)

			-- Press-and-hold drag reordering (PC Mouse + Mobile Touch)
			local dragState = nil
			Creator.Drag(dragHandle, {
				threshold = 4,
				begin = function(startPos)
					closeMenu()
					if count <= 1 or not Overlay.Root then
						return nil
					end
					local theme = Creator.GetTheme()
					accentCol = SectionAccent or theme.Accent
					nodeInfo._Dragging = true
					paintRow(theme, true)

					-- Lock both inner scroll and outer tab scroll during drag
					local outerScroll = RootFrame:FindFirstAncestorOfClass("ScrollingFrame")
					local prevInnerScroll = ListScroll.ScrollingEnabled
					local prevOuterScroll = outerScroll and outerScroll.ScrollingEnabled or nil
					ListScroll.ScrollingEnabled = false
					if outerScroll then
						outerScroll.ScrollingEnabled = false
					end

					local rowPos = Overlay.LocalPoint(rowFrame.AbsolutePosition)
					local rowSz = Overlay.Extent(rowFrame)

					local ghostStroke = Creator.Stroke(nil, 0, 1.5, "inner")
					ghostStroke.Color = accentCol

					local ghost = New("Frame", {
						Name = "OrderDragGhost",
						Position = UDim2.fromOffset(rowPos.X, rowPos.Y),
						Size = UDim2.fromOffset(rowSz.X, rowSz.Y),
						BackgroundColor3 = theme.Raised,
						ZIndex = 235,
						Parent = Overlay.Root,
					}, {
						Creator.Corner(7),
						ghostStroke,
						New("TextLabel", {
							Text = tostring(idx),
							FontFace = Creator.Mono(Enum.FontWeight.SemiBold),
							TextSize = 13,
							TextXAlignment = Enum.TextXAlignment.Center,
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(0, 26, 0.5, 0),
							Size = UDim2.fromOffset(18, 20),
							BackgroundTransparency = 1,
							TextColor3 = accentCol,
							ZIndex = 236,
						}),
						New("TextLabel", {
							Text = item.Label,
							RichText = true,
							FontFace = Creator.Font(Enum.FontWeight.SemiBold),
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Creator.TruncateMode,
							Position = UDim2.fromOffset(48, 0),
							Size = UDim2.new(1, -56, 1, 0),
							BackgroundTransparency = 1,
							TextColor3 = theme.Text,
							ZIndex = 236,
						}),
					})
					createGripDots(ghost)

					local indicator = New("Frame", {
						Name = "OrderDropIndicator",
						Position = UDim2.fromOffset(rowPos.X + 4, rowPos.Y - 2),
						Size = UDim2.fromOffset(math.max(20, rowSz.X - 8), 2),
						BackgroundColor3 = accentCol,
						BorderSizePixel = 0,
						ZIndex = 234,
						Parent = Overlay.Root,
					}, { Creator.Round() })

					dragState = {
						originX = rowPos.X,
						originY = rowPos.Y,
						rowW = rowSz.X,
						targetIdx = idx,
						ghost = ghost,
						indicator = indicator,
						outerScroll = outerScroll,
						prevInnerScroll = prevInnerScroll,
						prevOuterScroll = prevOuterScroll,
					}
					return dragState
				end,
				move = function(st, delta)
					if not st or not st.ghost then
						return
					end
					local newY = st.originY + delta.Y
					st.ghost.Position = UDim2.fromOffset(st.originX, newY)

					local centerY = newY + RowHeight * 0.5
					local insertSlot = count + 1
					local indY = st.originY
					for i, n in ipairs(rowNodes) do
						local np = Overlay.LocalPoint(n.Frame.AbsolutePosition)
						local ns = Overlay.Extent(n.Frame)
						if centerY < (np.Y + ns.Y * 0.5) then
							insertSlot = i
							indY = np.Y - 2
							break
						end
					end
					if insertSlot > count then
						local lastNode = rowNodes[count]
						if lastNode and lastNode.Frame then
							local lp = Overlay.LocalPoint(lastNode.Frame.AbsolutePosition)
							local ls = Overlay.Extent(lastNode.Frame)
							indY = lp.Y + ls.Y + 1
						end
					end
					local target = (insertSlot > idx) and (insertSlot - 1) or insertSlot
					st.targetIdx = math.clamp(target, 1, count)
					if st.indicator then
						Motion.spring(st.indicator, { Position = UDim2.fromOffset(st.originX + 4, indY) }, 16, 1)
					end
				end,
				finish = function(_, started, cancelled)
					local st = dragState
					dragState = nil
					nodeInfo._Dragging = false
					if st then
						if st.ghost and st.ghost.Parent then
							st.ghost:Destroy()
						end
						if st.indicator and st.indicator.Parent then
							st.indicator:Destroy()
						end
						if ListScroll and ListScroll.Parent then
							ListScroll.ScrollingEnabled = st.prevInnerScroll
						end
						if st.outerScroll and st.outerScroll.Parent and st.prevOuterScroll ~= nil then
							st.outerScroll.ScrollingEnabled = st.prevOuterScroll
						end
						if started and not cancelled and st.targetIdx and st.targetIdx ~= idx then
							moveItem(idx, st.targetIdx)
							return
						end
					end
					if rowFrame and rowFrame.Parent then
						paintRow(nil, true)
					end
				end,
			})

			rowNodes[idx] = nodeInfo
		end

		local naturalH = (count == 0) and 36 or (count * RowHeight + math.max(0, count - 1) * RowGap + 10)
		local needScroll = (MaxHeight > 0 and naturalH > MaxHeight)
		ListScroll.Size = UDim2.new(1, 0, 0, needScroll and MaxHeight or naturalH)
		ListScroll.ScrollingEnabled = needScroll
		ListScroll.ScrollBarThickness = needScroll and 3 or 0
	end

	Creator.Watch(Shell, function(t)
		for _, node in ipairs(rowNodes) do
			if node and node.Paint then
				node.Paint(t, false)
			end
		end
	end)

	function OrderList:GetValue()
		return buildValueCopy()
	end

	function OrderList:SetValue(newOrder, silent)
		if type(newOrder) ~= "table" then
			return
		end
		local reordered = {}
		local seen = {}
		for _, v in ipairs(newOrder) do
			local k = type(v) == "table" and tostring(v.Value or v.Label or "") or tostring(v or "")
			if ItemsByKey[k] and not seen[k] then
				seen[k] = true
				table.insert(reordered, ItemsByKey[k])
			end
		end
		for _, item in ipairs(Items) do
			if not seen[item.Value] then
				seen[item.Value] = true
				table.insert(reordered, item)
			end
		end
		Items = reordered
		rebuildRows()
		if not silent then
			fireChanged()
		else
			OrderList.Value = buildValueCopy()
		end
	end

	function OrderList:SetValues(newRawValues, preserveOrder)
		local prevOrder = (preserveOrder ~= false) and buildValueCopy() or nil
		local nextItems, nextMap = normalizeItems(newRawValues)
		Items = nextItems
		ItemsByKey = nextMap
		if prevOrder and #prevOrder > 0 then
			local reordered = {}
			local seen = {}
			for _, k in ipairs(prevOrder) do
				if ItemsByKey[k] and not seen[k] then
					seen[k] = true
					table.insert(reordered, ItemsByKey[k])
				end
			end
			for _, item in ipairs(Items) do
				if not seen[item.Value] then
					seen[item.Value] = true
					table.insert(reordered, item)
				end
			end
			Items = reordered
		end
		OrderList.Value = buildValueCopy()
		rebuildRows()
	end

	function OrderList:MoveItem(fromIdx, toIdx)
		return moveItem(fromIdx, toIdx, false)
	end

	function OrderList:OnChanged(fn)
		OrderList.Changed = fn
		if type(fn) == "function" then
			fn(OrderList.Value)
		end
	end

	function OrderList:SetTitle(text)
		if TitleLbl then
			TitleLbl.Text = tostring(text or "")
		end
	end

	function OrderList:Destroy()
		closeMenu()
		if RootFrame then
			RootFrame:Destroy()
		end
		Library.Options[Idx] = nil
	end

	Creator.AttachOrderMethods(OrderList, RootFrame)
	rebuildRows()

	Library.Options[Idx] = OrderList
	return OrderList
end

return Element
