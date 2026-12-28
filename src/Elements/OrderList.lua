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
local function createGripDots(parent, zIndex, dotColor)
	local z = zIndex or 6
	local grip = New("Frame", {
		Name = "Grip",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(10, 14),
		BackgroundTransparency = 1,
		ZIndex = z,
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
				BackgroundColor3 = dotColor or Color3.new(1, 1, 1),
				ZIndex = z,
				Parent = grip,
				ThemeTag = not dotColor and { BackgroundColor3 = "Faint" } or nil,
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

	local PAD = 5
	local Stride = RowHeight + RowGap

	local function slotY(index)
		return PAD + (index - 1) * Stride
	end

	local ListScroll = New("ScrollingFrame", {
		Name = "OrderScroll",
		Size = UDim2.new(1, 0, 0, 44),
		CanvasSize = UDim2.fromOffset(0, 36),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.35,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ScrollingEnabled = false,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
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
	local activeDrag = nil

	local function closeMenu()
		if activeMenuClose then
			local fn = activeMenuClose
			activeMenuClose = nil
			pcall(fn)
		end
	end

	local function restoreScrollLock(st)
		if not st or st.scrollRestored then
			return
		end
		st.scrollRestored = true
		if ListScroll and ListScroll.Parent and st.prevInnerScroll ~= nil then
			ListScroll.ScrollingEnabled = st.prevInnerScroll
		end
		if st.outerScroll and st.outerScroll.Parent and st.prevOuterScroll ~= nil then
			st.outerScroll.ScrollingEnabled = st.prevOuterScroll
		end
	end

	local function cleanupDragVisuals(st)
		if not st then
			return
		end
		if st.autoScrollStop then
			local stopFn = st.autoScrollStop
			st.autoScrollStop = nil
			pcall(stopFn)
		end
		if st.shield and st.shield.Parent then
			st.shield:Destroy()
		end
		st.shield = nil
		if st.ghost and st.ghost.Parent then
			st.ghost:Destroy()
		end
		st.ghost = nil
		if st.indicator and st.indicator.Parent then
			st.indicator:Destroy()
		end
		st.indicator = nil
		restoreScrollLock(st)
		if st.nodeInfo then
			st.nodeInfo._Dragging = false
			if st.nodeInfo.Frame and st.nodeInfo.Frame.Parent and st.nodeInfo.Paint then
				st.nodeInfo.Paint(nil, true)
			end
		end
	end

	local syncRowSlots -- forward declaration

	local function restoreNodesToItemsOrder()
		local byItem = {}
		for _, node in ipairs(rowNodes) do
			if node and node.Item then
				byItem[node.Item] = node
			end
		end
		local restored = {}
		for _, item in ipairs(Items) do
			local node = byItem[item]
			if node then
				table.insert(restored, node)
			end
		end
		if #restored == #rowNodes then
			rowNodes = restored
		end
	end

	local function cancelActiveDrag()
		local st = activeDrag
		if not st then
			return
		end
		activeDrag = nil
		local shouldRestoreOrder = st.liveMoved == true
		if st.cancelHandle then
			local fn = st.cancelHandle
			st.cancelHandle = nil
			pcall(fn)
		end
		cleanupDragVisuals(st)
		if shouldRestoreOrder then
			restoreNodesToItemsOrder()
			if syncRowSlots then
				syncRowSlots(false)
			end
		end
	end

	local unhookOverlayDismiss = Overlay.OnDismissAll(cancelActiveDrag)
	RootFrame.Destroying:Once(function()
		cancelActiveDrag()
		closeMenu()
		if unhookOverlayDismiss then
			unhookOverlayDismiss()
			unhookOverlayDismiss = nil
		end
	end)

	local function fireChanged()
		OrderList.Value = buildValueCopy()
		Library:SafeCallback(OrderList.Callback, OrderList.Value)
		Library:SafeCallback(OrderList.Changed, OrderList.Value)
	end

	local rebuildRows -- forward declaration

	syncRowSlots = function(animate)
		local total = #rowNodes
		for i, node in ipairs(rowNodes) do
			if node and node.Frame and node.Frame.Parent then
				node.Index = i
				if node.RankLabel then
					node.RankLabel.Text = tostring(i)
				end
				if node.SetUpEnabled then
					node.SetUpEnabled(i > 1)
				end
				if node.SetDownEnabled then
					node.SetDownEnabled(i < total)
				end
				local targetPos = UDim2.new(0, PAD, 0, slotY(i))
				if animate and not Creator.IsReducedMotion() then
					Motion.spring(node.Frame, { Position = targetPos }, 10.5, 0.92)
				else
					Motion.set(node.Frame, { Position = targetPos })
				end
			end
		end
	end

	local function moveItem(fromIdx, toIdx, silent)
		local n = #Items
		if fromIdx < 1 or fromIdx > n or toIdx < 1 or toIdx > n or fromIdx == toIdx then
			return false
		end
		local moved = table.remove(Items, fromIdx)
		table.insert(Items, toIdx, moved)
		if #rowNodes == n then
			local movedNode = table.remove(rowNodes, fromIdx)
			table.insert(rowNodes, toIdx, movedNode)
			syncRowSlots(true)
		else
			rebuildRows()
		end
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

	local function makeIconBtn(parent, iconName, posXOffset, initialEnabled, onActivate)
		local isEnabled = initialEnabled == true
		local isHovering = false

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
			if not isEnabled then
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

		local function setEnabled(nextEnabled)
			nextEnabled = nextEnabled == true
			if isEnabled == nextEnabled then
				return
			end
			isEnabled = nextEnabled
			if not isEnabled then
				isHovering = false
				Motion.set(btn, { BackgroundTransparency = 1 })
			end
			paintIcon(nil, isHovering)
		end

		btn.MouseEnter:Connect(function()
			if not isEnabled or not Creator.CanHover() then
				return
			end
			isHovering = true
			Motion.spring(btn, { BackgroundTransparency = 0 }, 9, 1)
			paintIcon(nil, true)
		end)
		btn.MouseLeave:Connect(function()
			isHovering = false
			Motion.spring(btn, { BackgroundTransparency = 1 }, 7, 1)
			paintIcon(nil, false)
		end)
		btn.Activated:Connect(function()
			if not isEnabled then
				return
			end
			onActivate(btn)
		end)

		return btn, paintIcon, setEnabled
	end

	rebuildRows = function()
		cancelActiveDrag()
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

		local naturalH = (count == 0) and 36 or (count * RowHeight + math.max(0, count - 1) * RowGap + PAD * 2)
		local needScroll = (MaxHeight > 0 and naturalH > MaxHeight)
		local viewH = needScroll and MaxHeight or naturalH
		local widthTrim = needScroll and (PAD * 2 + 4) or (PAD * 2)

		ListScroll.Size = UDim2.new(1, 0, 0, viewH)
		ListScroll.CanvasSize = UDim2.fromOffset(0, naturalH)
		ListScroll.ScrollingEnabled = needScroll
		ListScroll.ScrollBarThickness = needScroll and 3 or 0

		for idx, item in ipairs(Items) do
			local rowStroke = Creator.Stroke("Line", 0, 1, "inner")
			local rowFrame = New("Frame", {
				Name = "Item_" .. idx,
				Position = UDim2.new(0, PAD, 0, slotY(idx)),
				Size = UDim2.new(1, -widthTrim, 0, RowHeight),
				BackgroundColor3 = t.Panel,
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = ListScroll,
			}, {
				Creator.Corner(7),
				rowStroke,
			})

			local gripFrame, gripDots = createGripDots(rowFrame)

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
					or string.sub(item.Icon, 1, 11) == "rbxthumb://"
					or string.sub(item.Icon, 1, 11) == "rbxasset://"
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

			local nodeInfo -- forward reference for dynamic Index lookups

			local rightInset = 8
			local actionPainters = {}
			local actionButtons = {}
			local setUpEnabled, setDownEnabled = nil, nil

			if ShowArrows then
				local btnDown, pDown, setDown = makeIconBtn(rowFrame, "chevron-down", -rightInset, idx < count, function()
					if nodeInfo then
						moveItem(nodeInfo.Index, nodeInfo.Index + 1)
					end
				end)
				setDownEnabled = setDown
				table.insert(actionPainters, pDown)
				table.insert(actionButtons, btnDown)
				rightInset += 24

				local btnUp, pUp, setUp = makeIconBtn(rowFrame, "chevron-up", -rightInset, idx > 1, function()
					if nodeInfo then
						moveItem(nodeInfo.Index, nodeInfo.Index - 1)
					end
				end)
				setUpEnabled = setUp
				table.insert(actionPainters, pUp)
				table.insert(actionButtons, btnUp)
				rightInset += 24
			end
			if ShowMenu and count > 2 then
				local btnMore, pMore = makeIconBtn(rowFrame, "more-horizontal", -rightInset, true, function(btn)
					if nodeInfo then
						openRowMenu(btn, nodeInfo.Index)
					end
				end)
				table.insert(actionPainters, pMore)
				table.insert(actionButtons, btnMore)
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
			Creator.OverflowHint(rowFrame, labelLbl, { LongPress = false })

			-- Left grip handle (0..46px): instant drag on BOTH PC Mouse and Mobile Touch.
			-- Row body handle (46px..right): instant drag on PC Mouse; 200ms press-and-hold on Mobile
			-- so quick swipes scroll the list natively while press-and-hold lifts smoothly into live drag!
			local gripHandle = New("TextButton", {
				Name = "GripHit",
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(0, 46, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 7,
				Parent = rowFrame,
			})

			local dragHandle = New("TextButton", {
				Name = "DragHit",
				Position = UDim2.fromOffset(46, 0),
				Size = UDim2.new(1, -(46 + rightInset + 4), 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 6,
				Parent = rowFrame,
			})

			nodeInfo = {
				Index = idx,
				Item = item,
				Frame = rowFrame,
				Stroke = rowStroke,
				RankLabel = rankLbl,
				Label = labelLbl,
				Icon = itemIconImg,
				GripFrame = gripFrame,
				GripDots = gripDots,
				ActionPainters = actionPainters,
				ActionButtons = actionButtons,
				SetUpEnabled = setUpEnabled,
				SetDownEnabled = setDownEnabled,
				_Hovering = false,
				_Dragging = false,
			}

			local function paintRow(theme, animate)
				theme = theme or Creator.GetTheme()
				local dragging = nodeInfo._Dragging
				local bg = dragging and theme.Recessed or (nodeInfo._Hovering and theme.Hover or theme.Panel)
				local bgTrans = dragging and 0.28 or 0
				local rim = dragging and theme.Line or (nodeInfo._Hovering and theme.Strong or theme.Line)
				local rimTrans = dragging and 0.35 or 0
				if animate and not Creator.IsReducedMotion() then
					Motion.spring(rowFrame, { BackgroundColor3 = bg, BackgroundTransparency = bgTrans }, 10, 1)
					Motion.spring(rowStroke, { Color = rim, Transparency = rimTrans }, 10, 1)
				else
					Motion.set(rowFrame, { BackgroundColor3 = bg, BackgroundTransparency = bgTrans })
					Motion.set(rowStroke, { Color = rim, Transparency = rimTrans })
				end
				-- While dragged, the real row turns into a calm recessed pocket gliding to the live target slot!
				local showContent = not dragging
				labelLbl.Visible = showContent
				rankLbl.Visible = showContent
				gripFrame.Visible = showContent
				if itemIconImg then
					itemIconImg.Visible = showContent
				end
				for _, ab in ipairs(actionButtons) do
					ab.Visible = showContent
				end
				if showContent then
					labelLbl.TextColor3 = item.Color and readableTint(item.Color, bg, theme.Dark) or theme.Text
					for _, d in ipairs(gripDots) do
						d.BackgroundColor3 = nodeInfo._Hovering and theme.SubText or theme.Faint
					end
					for _, pfn in ipairs(actionPainters) do
						pfn(theme, false)
					end
				end
			end
			nodeInfo.Paint = paintRow

			local hoverCount = 0
			local function onHoverEnter()
				if not Creator.CanHover() or nodeInfo._Dragging then
					return
				end
				hoverCount += 1
				if not nodeInfo._Hovering then
					nodeInfo._Hovering = true
					paintRow(nil, true)
				end
			end
			local function onHoverLeave()
				hoverCount = math.max(0, hoverCount - 1)
				if nodeInfo._Dragging or hoverCount > 0 then
					return
				end
				if nodeInfo._Hovering then
					nodeInfo._Hovering = false
					paintRow(nil, true)
				end
			end
			gripHandle.MouseEnter:Connect(onHoverEnter)
			gripHandle.MouseLeave:Connect(onHoverLeave)
			dragHandle.MouseEnter:Connect(onHoverEnter)
			dragHandle.MouseLeave:Connect(onHoverLeave)

			local function getScrollScale()
				local rawCanvas = ListScroll.CanvasSize.Y.Offset
				local absCanvas = ListScroll.AbsoluteCanvasSize.Y
				if rawCanvas > 0 and absCanvas > 0 then
					return absCanvas / rawCanvas
				end
				return math.max(Creator.Scale, 0.25)
			end

			local function updateLiveSlot(st)
				if not st or not st.ghost or not st.ghost.Parent or not ListScroll or not ListScroll.Parent then
					return
				end
				local listTop = Overlay.LocalPoint(ListScroll.AbsolutePosition).Y
				local scrollLocalY = ListScroll.CanvasPosition.Y / getScrollScale()
				local relCenterY = (st.lastGhostY + RowHeight * 0.5) - listTop + scrollLocalY
				local total = #rowNodes
				local curSlot = st.currentSlot or nodeInfo.Index
				local newSlot = math.clamp(math.floor((relCenterY - PAD) / Stride) + 1, 1, math.max(1, total))
				-- 4px boundary hysteresis prevents touch jitter when hovering on a row edge
				if newSlot > curSlot and relCenterY < (PAD + curSlot * Stride + 4) then
					newSlot = curSlot
				elseif newSlot < curSlot and relCenterY > (PAD + (curSlot - 1) * Stride - 4) then
					newSlot = curSlot
				end
				if newSlot ~= curSlot then
					local curPos = table.find(rowNodes, nodeInfo)
					if curPos then
						table.remove(rowNodes, curPos)
						table.insert(rowNodes, newSlot, nodeInfo)
					end
					st.currentSlot = newSlot
					st.liveMoved = true
					if st.ghostRankLbl and st.ghostRankLbl.Parent then
						st.ghostRankLbl.Text = tostring(newSlot)
					end
					syncRowSlots(true)
				end
			end

			-- Live spring-animated drag reordering (PC: whole row; Mobile: grip instant + row body 200ms hold)
			local function bindRowDrag(targetHandle, holdSec, lockOnTouchPress)
				local localState = nil
				local cancelFn = nil

				cancelFn = Creator.Drag(targetHandle, {
					threshold = 4,
					touchHoldDelay = holdSec,
					holdSlop = 9,
					canStart = function()
						return activeDrag == nil
					end,
					press = function(_, inputObj)
						if lockOnTouchPress and #rowNodes > 1 and activeDrag == nil and inputObj and inputObj.UserInputType == Enum.UserInputType.Touch then
							local outerScroll = RootFrame:FindFirstAncestorOfClass("ScrollingFrame")
							localState = {
								nodeInfo = nodeInfo,
								cancelHandle = cancelFn,
								outerScroll = outerScroll,
								prevInnerScroll = ListScroll.ScrollingEnabled,
								prevOuterScroll = outerScroll and outerScroll.ScrollingEnabled or nil,
								scrollRestored = false,
							}
							ListScroll.ScrollingEnabled = false
							if outerScroll then
								outerScroll.ScrollingEnabled = false
							end
							activeDrag = localState
						end
					end,
					begin = function()
						closeMenu()
						if #rowNodes <= 1 or not Overlay.Root or not rowFrame.Parent then
							return nil
						end
						if activeDrag and activeDrag ~= localState then
							return nil
						end

						local startIdx = nodeInfo.Index
						local theme = Creator.GetTheme()
						accentCol = SectionAccent or theme.Accent
						nodeInfo._Dragging = true
						paintRow(theme, false)

						local st = localState
						if not st then
							local outerScroll = RootFrame:FindFirstAncestorOfClass("ScrollingFrame")
							st = {
								nodeInfo = nodeInfo,
								cancelHandle = cancelFn,
								outerScroll = outerScroll,
								prevInnerScroll = ListScroll.ScrollingEnabled,
								prevOuterScroll = outerScroll and outerScroll.ScrollingEnabled or nil,
								scrollRestored = false,
							}
							ListScroll.ScrollingEnabled = false
							if outerScroll then
								outerScroll.ScrollingEnabled = false
							end
							localState = st
						end
						activeDrag = st

						local rowPos = Overlay.LocalPoint(rowFrame.AbsolutePosition)
						local rowSz = Overlay.Extent(rowFrame)

						local ghostStroke = Creator.Stroke(nil, 0, 1.5, "inner")
						ghostStroke.Color = accentCol

						local ghostRankLbl = New("TextLabel", {
							Text = tostring(startIdx),
							FontFace = Creator.Mono(Enum.FontWeight.SemiBold),
							TextSize = 13,
							TextXAlignment = Enum.TextXAlignment.Center,
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(0, 26, 0.5, 0),
							Size = UDim2.fromOffset(18, 20),
							BackgroundTransparency = 1,
							TextColor3 = accentCol,
							ZIndex = 236,
						})

						local ghostChildren = {
							Creator.Corner(7),
							ghostStroke,
							ghostRankLbl,
							New("TextLabel", {
								Text = item.Label,
								RichText = true,
								FontFace = Creator.Font(Enum.FontWeight.SemiBold),
								TextSize = 14,
								TextXAlignment = Enum.TextXAlignment.Left,
								TextTruncate = Creator.TruncateMode,
								Position = UDim2.fromOffset(leftX, 0),
								Size = UDim2.new(1, -(leftX + 12), 1, 0),
								BackgroundTransparency = 1,
								TextColor3 = item.Color and readableTint(item.Color, theme.Raised, theme.Dark) or theme.Text,
								ZIndex = 236,
							}),
						}
						if itemIconImg and itemIconImg.Image ~= "" then
							table.insert(ghostChildren, New("ImageLabel", {
								Image = itemIconImg.Image,
								ImageColor3 = itemIconImg.ImageColor3,
								ImageRectOffset = itemIconImg.ImageRectOffset,
								ImageRectSize = itemIconImg.ImageRectSize,
								ScaleType = Enum.ScaleType.Fit,
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, 48, 0.5, 0),
								Size = itemIconImg.Size,
								BackgroundTransparency = 1,
								ZIndex = 236,
							}))
						end

						local shield = New("TextButton", {
							Name = "OrderDragShield",
							Size = UDim2.fromScale(1, 1),
							BackgroundTransparency = 1,
							Text = "",
							AutoButtonColor = false,
							Active = true,
							ZIndex = 234,
							Parent = Overlay.Root,
						})

						local ghost = New("Frame", {
							Name = "OrderDragGhost",
							Position = UDim2.fromOffset(rowPos.X, rowPos.Y),
							Size = UDim2.fromOffset(rowSz.X, rowSz.Y),
							BackgroundColor3 = theme.Raised,
							Active = true,
							ZIndex = 235,
							Parent = Overlay.Root,
						}, ghostChildren)
						createGripDots(ghost, 236, accentCol)

						st.originX = rowPos.X
						st.originY = rowPos.Y
						st.lastGhostY = rowPos.Y
						st.lastDeltaY = 0
						st.rowW = rowSz.X
						st.startIdx = startIdx
						st.currentSlot = startIdx
						st.liveMoved = false
						st.shield = shield
						st.ghost = ghost
						st.ghostRankLbl = ghostRankLbl

						-- Edge auto-scroll while dragging inside a scrollable OrderList (only when actively pushed toward edge)
						if st.prevInnerScroll then
							st.autoScrollStop = Motion.loop(ListScroll, function(dt)
								if activeDrag ~= st or not st.ghost or not st.ghost.Parent or not ListScroll.Parent then
									return
								end
								local lTop = Overlay.LocalPoint(ListScroll.AbsolutePosition).Y
								local lH = Overlay.Extent(ListScroll).Y
								local maxScrollY = math.max(0, ListScroll.AbsoluteCanvasSize.Y - ListScroll.AbsoluteWindowSize.Y)
								if maxScrollY <= 0 then
									return
								end
								local edgeZone = 18
								local vel = 0
								if (st.lastDeltaY or 0) < -6 and st.lastGhostY < lTop + edgeZone then
									local ratio = math.clamp((lTop + edgeZone - st.lastGhostY) / edgeZone, 0.25, 1.4)
									vel = -200 * ratio
								elseif (st.lastDeltaY or 0) > 6 and (st.lastGhostY + RowHeight) > (lTop + lH - edgeZone) then
									local ratio = math.clamp(((st.lastGhostY + RowHeight) - (lTop + lH - edgeZone)) / edgeZone, 0.25, 1.4)
									vel = 200 * ratio
								end
								if vel ~= 0 then
									local sc = getScrollScale()
									local curY = ListScroll.CanvasPosition.Y
									local nextY = math.clamp(curY + vel * sc * dt, 0, maxScrollY)
									if math.abs(nextY - curY) > 0.1 then
										ListScroll.CanvasPosition = Vector2.new(0, nextY)
										updateLiveSlot(st)
									end
								end
							end)
						end

						return st
					end,
					move = function(st, delta)
						if not st or not st.ghost or not st.ghost.Parent then
							return
						end
						st.lastDeltaY = delta.Y
						local newY = st.originY + delta.Y
						if ListScroll and ListScroll.Parent then
							local lTop = Overlay.LocalPoint(ListScroll.AbsolutePosition).Y
							local lH = Overlay.Extent(ListScroll).Y
							newY = math.clamp(newY, lTop - 12, lTop + lH - RowHeight + 12)
						end
						st.lastGhostY = newY
						st.ghost.Position = UDim2.fromOffset(st.originX, newY)
						updateLiveSlot(st)
					end,
					finish = function(_, started, cancelled)
						local st = localState
						localState = nil
						if activeDrag == st then
							activeDrag = nil
						end
						local finalGhostY = st and st.lastGhostY or nil
						local startIdx = st and st.startIdx or nil
						local finalSlot = st and st.currentSlot or nil
						local liveMoved = st and st.liveMoved == true
						local didCommit = started and not cancelled and startIdx and finalSlot and finalSlot ~= startIdx

						if cancelled and liveMoved then
							restoreNodesToItemsOrder()
						elseif didCommit then
							local nextItems = {}
							for i, n in ipairs(rowNodes) do
								nextItems[i] = n.Item
							end
							Items = nextItems
						end

						cleanupDragVisuals(st)

						-- Seamless zero-leak spring landing: real row starts at the ghost's exact pixel
						-- and glides smoothly into its final slot while the Overlay ghost is already gone!
						if started and not cancelled and finalGhostY and ListScroll and ListScroll.Parent and rowFrame and rowFrame.Parent then
							local scrollLocalY = ListScroll.CanvasPosition.Y / getScrollScale()
							local dropCanvasY = finalGhostY - Overlay.LocalPoint(ListScroll.AbsolutePosition).Y + scrollLocalY
							Motion.set(rowFrame, { Position = UDim2.new(0, PAD, 0, math.round(dropCanvasY)) })
							syncRowSlots(true)
						elseif started or liveMoved then
							syncRowSlots(not cancelled)
						end

						if didCommit then
							fireChanged()
						end
					end,
				})
			end

			bindRowDrag(gripHandle, 0, true)
			bindRowDrag(dragHandle, 0.20, false)

			rowNodes[idx] = nodeInfo
		end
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
		cancelActiveDrag()
		closeMenu()
		if unhookOverlayDismiss then
			unhookOverlayDismiss()
			unhookOverlayDismiss = nil
		end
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
