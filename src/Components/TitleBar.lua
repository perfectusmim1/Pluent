-- Split Script Creator Chrome:
--   - Left Sidebar Mode: Brand row (2x2 studs + title + subtitle + collapse toggle) at top of full-height
--     sidebar tray, PLUS an integrated 50px Sheet Header at the top of the floating right Canvas sheet
--     (active tab icon badge + rolling title + tags + minimalist window controls).
--   - Top Tabs Mode: Compact single-row top tray bar with brand, tags, and window controls.

local TextService = game:GetService("TextService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Config)
	local Library = require(Root)
	local TitleBar = {}

	local Window = Config.Window
	local IsTopMode = Window and Window.TabPosition == "Top"
	local ShowSidebarToggle = (not IsTopMode) and Window and Window.SidebarCollapsible == true

	local function makeChromeButton(opts)
		local iconObj = Icons.Image({
			Icon = opts.Icon,
			Size = UDim2.fromOffset(opts.IconSize or 15, opts.IconSize or 15),
			Colors = {},
		})
		local iconImg = iconObj.IconFrame
		iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
		iconImg.Position = UDim2.fromScale(0.5, 0.5)
		iconImg.ZIndex = 4

		local face = New("Frame", {
			Name = "Face",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 3,
			ThemeTag = {
				BackgroundColor3 = opts.Danger and "Danger" or "Hover",
			},
		}, {
			Creator.Corner(8),
			iconImg,
		})

		local sz = opts.Size or 30
		local btn = New("TextButton", {
			Name = opts.Name or "ChromeBtn",
			Size = UDim2.fromOffset(sz, sz),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = opts.Order or 0,
			ZIndex = 3,
			Parent = opts.Parent,
		}, {
			face,
		})

		local hovered = false
		local function paintIcon(t)
			t = t or Creator.GetTheme()
			if hovered then
				iconImg.ImageColor3 = opts.Danger and Creator.ContrastInk(t.Danger) or t.Text
			else
				iconImg.ImageColor3 = t.SubText
			end
		end
		Creator.Watch(face, paintIcon)

		btn.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			hovered = true
			Motion.spring(face, { BackgroundTransparency = opts.Danger and 0.08 or 0 }, 8.5, 1)
			local t = Creator.GetTheme()
			Motion.spring(iconImg, { ImageColor3 = opts.Danger and Creator.ContrastInk(t.Danger) or t.Text }, 8.5, 1)
		end)
		btn.MouseLeave:Connect(function()
			hovered = false
			Motion.spring(face, { BackgroundTransparency = 1, Position = UDim2.new() }, 6.5, 1)
			Creator.Paint(iconImg, "ImageColor3", "SubText", 6.5)
		end)
		btn.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(face, { Position = UDim2.fromOffset(0, 1) }, 12, 1)
			end
		end)
		btn.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(face, { Position = UDim2.new() }, 7, 0.7)
			end
		end)
		btn.Activated:Connect(function()
			Creator.HideHint()
			if opts.Callback then
				opts.Callback()
			end
		end)

		if opts.Hint then
			Creator.Hint(btn, opts.Hint, { Side = opts.HintSide or "bottom" })
		end

		return {
			Frame = btn,
			Face = face,
			Icon = iconImg,
			SetIcon = function(newIcon)
				Icons.Apply(iconImg, newIcon)
			end,
		}
	end

	TitleBar.MakeChromeButton = makeChromeButton

	-- Brand Mark helper (custom Icon, current game icon thumbnail, or 2x2 micro-brick studs fallback)
	local function createBrandMark(size, parent, order)
		if Config.Icon then
			local box = New("Frame", {
				Name = "BrandIcon",
				Size = UDim2.fromOffset(size, size),
				LayoutOrder = order or 1,
				ZIndex = 4,
				Parent = parent,
				ThemeTag = { BackgroundColor3 = "AccentSoft" },
			}, { Creator.Corner(7) })
			local bIcon = Icons.Image({
				Icon = Config.Icon,
				Size = UDim2.fromOffset(math.round(size * 0.6), math.round(size * 0.6)),
				Colors = { "AccentText" },
			}).IconFrame
			bIcon.AnchorPoint = Vector2.new(0.5, 0.5)
			bIcon.Position = UDim2.fromScale(0.5, 0.5)
			bIcon.ZIndex = 5
			bIcon.Parent = box
			return box
		else
			local forceBrick = (Config.Logo == "brick" or Config.UseGameIcon == false)
			local customLogo = (type(Config.Logo) == "string" and Config.Logo ~= "brick" and Config.Logo ~= "game") and Config.Logo or nil
			local s = Creator.GameMark(size, {
				Image = customLogo,
				ForceBrick = forceBrick,
				LayoutOrder = order or 1,
				ZIndex = 4,
				Parent = parent,
			})
			return s.Root
		end
	end

	-- Shared Title + SubTitle labels
	TitleBar.TitleLabel = New("TextLabel", {
		Name = "Title",
		RichText = true,
		Text = Config.Title or "Pluent",
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = Config.TitleSize or 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})
	if Config.TitleColor then
		Creator.ApplyCustomColor(TitleBar.TitleLabel, "TextColor3", Config.TitleColor, "Text")
	end

	TitleBar.SubTitleLabel = New("TextLabel", {
		Name = "SubTitle",
		RichText = true,
		Text = Config.SubTitle or "",
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Visible = (Config.SubTitle ~= nil and Config.SubTitle ~= ""),
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "SubText" },
	})
	if Config.SubTitleColor then
		Creator.ApplyCustomColor(TitleBar.SubTitleLabel, "TextColor3", Config.SubTitleColor, "SubText")
	end

	TitleBar.TagsFrame = New("Frame", {
		Name = "Tags",
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		LayoutOrder = 3,
		ZIndex = 4,
	}, {
		Creator.List("x", 6),
	})

	-- Right window controls cluster (shared between Sheet Header in Left mode and Top bar in Top mode)
	local RightCluster = New("Frame", {
		Name = "WindowControls",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, {
		Creator.List("x", 3),
	})

	if IsTopMode and Config.Search ~= false then
		TitleBar.SearchButton = makeChromeButton({
			Name = "SearchBtn",
			Icon = "search",
			IconSize = 15,
			Order = 1,
			Hint = "Search (Ctrl+K)",
			Parent = RightCluster,
			Callback = function()
				if Window and Window.OpenSearch then
					Window:OpenSearch()
				end
			end,
		})
	end

	TitleBar.MinButton = makeChromeButton({
		Name = "MinimizeBtn",
		Icon = "minus",
		IconSize = 15,
		Order = 2,
		Hint = "Dock to pill",
		Parent = RightCluster,
		Callback = function()
			if Window and Window.Dock then
				Window:Dock()
			else
				Library.Window:Minimize()
			end
		end,
	})

	TitleBar.MaxButton = makeChromeButton({
		Name = "MaximizeBtn",
		Icon = "maximize-2",
		IconSize = 14,
		Order = 3,
		Hint = "Maximize",
		Parent = RightCluster,
		Callback = function()
			Window.Maximize(not Window.Maximized)
		end,
	})

	TitleBar.CloseButton = makeChromeButton({
		Name = "CloseBtn",
		Icon = "x",
		IconSize = 15,
		Order = 4,
		Danger = true,
		Hint = "Close",
		Parent = RightCluster,
		Callback = function()
			Library.Window:Dialog({
				Title = "Unload interface?",
				Content = "This closes the window and disconnects all interface bindings.",
				Buttons = {
					{
						Title = "Unload",
						Variant = "Danger",
						Callback = function()
							Library:Destroy()
						end,
					},
					{ Title = "Cancel" },
				},
			})
		end,
	})

	if IsTopMode then
		-- Top Tabs Mode: clean single 46px chrome bar across top of outer Panel tray
		local LeftCluster = New("Frame", {
			Name = "LeftCluster",
			Size = UDim2.new(1, -150, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 4,
		}, {
			Creator.List("x", 8),
		})
		createBrandMark(22, LeftCluster, 1)
		local TitleStack = New("Frame", {
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			Parent = LeftCluster,
		}, {
			Creator.List("x", 6),
			TitleBar.TitleLabel,
			TitleBar.SubTitleLabel,
		})
		TitleBar.TagsFrame.Parent = LeftCluster

		TitleBar.Frame = New("Frame", {
			Name = "TitleBar",
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundTransparency = 1,
			Active = true,
			ZIndex = 5,
			Parent = Config.Parent,
		}, {
			LeftCluster,
			RightCluster,
		})
		TitleBar.SheetHeader = TitleBar.Frame
	else
		-- LEFT SIDEBAR MODE (True Script Creator Architecture):
		-- 1) Sidebar Brand Row sits at the very top of the full-height left Sidebar tray!
		local SidebarBrand = New("Frame", {
			Name = "SidebarBrand",
			Position = UDim2.fromOffset(12, 13),
			Size = UDim2.new(1, -18, 0, 28),
			BackgroundTransparency = 1,
			Active = true,
			ZIndex = 5,
			Parent = Config.SidebarWideParent,
		})

		local BrandLeft = New("Frame", {
			Size = UDim2.new(1, ShowSidebarToggle and -30 or 0, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = SidebarBrand,
		})

		local mark = createBrandMark(24, BrandLeft, 1)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		mark.Position = UDim2.new(0, 0, 0.5, 0)

		TitleBar.TitleLabel.TextSize = Config.TitleSize or 15
		TitleBar.TitleLabel.TextTruncate = Creator.TruncateMode

		local BrandTextWrap = New("Frame", {
			Position = UDim2.fromOffset(31, 0),
			Size = UDim2.new(1, -31, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = BrandLeft,
		})

		local function layoutBrandText()
			local availW = BrandTextWrap.AbsoluteSize.X / math.max(Creator.Scale, 0.25)
			local titlePlain = tostring(TitleBar.TitleLabel.Text or ""):gsub("<[^>]->", "")
			local subPlain = tostring(TitleBar.SubTitleLabel.Text or ""):gsub("<[^>]->", "")
			local estTitleW = #titlePlain * (TitleBar.TitleLabel.TextSize * 0.55)
			local estSubW = #subPlain * 7.2
			local showSub = (subPlain ~= "") and (availW <= 0 or (estTitleW + estSubW + 8 <= availW))

			TitleBar.SubTitleLabel.Visible = showSub
			if showSub then
				TitleBar.TitleLabel.AutomaticSize = Enum.AutomaticSize.X
				TitleBar.TitleLabel.Size = UDim2.fromScale(0, 1)
				TitleBar.TitleLabel.Position = UDim2.new()
				TitleBar.SubTitleLabel.AutomaticSize = Enum.AutomaticSize.X
				TitleBar.SubTitleLabel.Size = UDim2.fromScale(0, 1)
				TitleBar.SubTitleLabel.Position = UDim2.fromOffset(math.ceil(estTitleW) + 6, 1)
			else
				TitleBar.TitleLabel.AutomaticSize = Enum.AutomaticSize.None
				TitleBar.TitleLabel.Size = UDim2.fromScale(1, 1)
				TitleBar.TitleLabel.Position = UDim2.new()
			end
		end

		TitleBar.TitleLabel.Parent = BrandTextWrap
		TitleBar.SubTitleLabel.Parent = BrandTextWrap
		Creator.OverflowHint(BrandTextWrap, TitleBar.TitleLabel, { Side = "bottom" })
		TitleBar._LayoutBrandText = layoutBrandText
		BrandTextWrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutBrandText)
		task.defer(layoutBrandText)

		if ShowSidebarToggle then
			local foldBtn = makeChromeButton({
				Name = "SidebarCollapseBtn",
				Icon = "sidebar-close",
				IconSize = 15,
				Size = 28,
				Hint = "Collapse sidebar",
				HintSide = "bottom",
				Parent = SidebarBrand,
				Callback = function()
					if Window and Window.ToggleSidebar then
						Window:ToggleSidebar()
					end
				end,
			})
			foldBtn.Frame.AnchorPoint = Vector2.new(1, 0.5)
			foldBtn.Frame.Position = UDim2.fromScale(1, 0.5)
			TitleBar.SidebarToggleHandle = foldBtn
			TitleBar.SidebarToggleButton = foldBtn.Frame
		end

		TitleBar.SidebarBrand = SidebarBrand

		-- 2) Integrated 50px Sheet Header inside the top of the floating right Canvas sheet!
		local ActiveIconImg = New("ImageLabel", {
			Name = "ActiveTabIcon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			BackgroundTransparency = 1,
			ZIndex = 6,
			ThemeTag = { ImageColor3 = "AccentText" },
		})

		local ActiveIconBadge = New("Frame", {
			Name = "ActiveIconBadge",
			Size = UDim2.fromOffset(26, 26),
			Visible = false,
			LayoutOrder = 1,
			ZIndex = 5,
			ThemeTag = { BackgroundColor3 = "AccentSoft" },
		}, {
			Creator.Corner(7),
			ActiveIconImg,
		})

		local TabRoller = Creator.Roller({
			Name = "ActiveTabTitle",
			Text = "",
			TextSize = 16,
			Weight = Enum.FontWeight.SemiBold,
			Size = UDim2.fromOffset(160, 22),
			LayoutOrder = 2,
			ZIndex = 5,
		})
		TitleBar.TabRoller = TabRoller

		local SheetLeft = New("Frame", {
			Name = "SheetHeaderLeft",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -136, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 5,
		}, {
			Creator.List("x", 9),
			ActiveIconBadge,
			TabRoller.Root,
			TitleBar.TagsFrame,
		})

		local SheetHeader = New("Frame", {
			Name = "SheetHeader",
			Size = UDim2.new(1, 0, 0, 50),
			BackgroundTransparency = 1,
			Active = true,
			ZIndex = 6,
			Parent = Config.SheetParent,
		}, {
			SheetLeft,
			RightCluster,
			New("Frame", {
				Name = "HeaderDivider",
				Position = UDim2.new(0, 0, 1, -1),
				Size = UDim2.new(1, 0, 0, 1),
				BorderSizePixel = 0,
				ZIndex = 6,
				ThemeTag = { BackgroundColor3 = "Line" },
			}),
		})

		TitleBar.SheetHeader = SheetHeader
		TitleBar.Frame = SheetHeader

		-- Smoothly updates active tab icon badge & rolling title inside Sheet Header (cached text width)
		local tabWidthCache = {}
		local currentBadgeIconColor = nil

		Creator.Watch(ActiveIconBadge, function(t)
			if currentBadgeIconColor then
				ActiveIconBadge.BackgroundColor3 = t.Panel:Lerp(currentBadgeIconColor, t.Dark and 0.22 or 0.16)
			else
				ActiveIconBadge.BackgroundColor3 = t.AccentSoft
			end
		end)

		local activeTabPlain = ""
		function TitleBar:SetActiveTab(titleText, iconName, customColor, dir, instant, iconColor)
			local clean = tostring(titleText or "")
			local plain = clean:gsub("<[^>]->", "")
			activeTabPlain = plain
			local measuredW = tabWidthCache[plain]
			if measuredW then
				TabRoller.Root.Size = UDim2.fromOffset(math.clamp(measuredW, 32, 240), 22)
			else
				local estW = math.clamp(#plain * 8 + 10, 32, 240)
				TabRoller.Root.Size = UDim2.fromOffset(estW, 22)
				task.spawn(function()
					local ok, bounds = pcall(function()
						local params = Instance.new("GetTextBoundsParams")
						params.Text = plain
						params.Font = Creator.Font(Enum.FontWeight.SemiBold)
						params.Size = 16
						params.Width = 400
						return TextService:GetTextBoundsAsync(params)
					end)
					if ok and bounds and bounds.X > 0 then
						local exact = math.ceil(bounds.X) + 4
						tabWidthCache[plain] = exact
						if activeTabPlain == plain and TabRoller.Root and TabRoller.Root.Parent then
							TabRoller.Root.Size = UDim2.fromOffset(math.clamp(exact, 32, 240), 22)
						end
					end
				end)
			end
			TabRoller.Set(clean, customColor, dir, instant)

			local badgeTone = iconColor or customColor
			currentBadgeIconColor = badgeTone
			if iconName and iconName ~= "" then
				Icons.Apply(ActiveIconImg, iconName)
				ActiveIconBadge.Visible = ActiveIconImg.Image ~= ""
				if badgeTone then
					Creator.ApplyCustomColor(ActiveIconImg, "ImageColor3", badgeTone, "AccentText")
					local t = Creator.GetTheme()
					ActiveIconBadge.BackgroundColor3 = t.Panel:Lerp(badgeTone, t.Dark and 0.22 or 0.16)
				else
					Creator.OverrideTag(ActiveIconImg, { ImageColor3 = "AccentText" })
					Creator.OverrideTag(ActiveIconBadge, { BackgroundColor3 = "AccentSoft" })
				end
			else
				ActiveIconBadge.Visible = false
			end
		end
	end

	-- Tag API (Script Creator dot/icon chip style, 100% compatible with Window:Tag)
	function TitleBar:AddTag(TagConfig)
		TagConfig = TagConfig or {}
		local BgColor = TagConfig.Color
		local TextColor = TagConfig.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"
		local IsTransparent = TagConfig.Transparent or TagConfig.BackgroundTransparency == 1
		local ResolvedBg = (not IsGradient) and Creator.ResolveColor(BgColor) or nil

		if not UseTheme and not TextColor and not IsTransparent then
			if IsGradient then
				local total = 0
				for _, kp in ipairs(BgColor.Keypoints) do
					total += Creator.GetLuminance(kp.Value)
				end
				TextColor = (total / #BgColor.Keypoints) > 0.45 and Color3.fromHex("#111216") or Color3.new(1, 1, 1)
			elseif ResolvedBg then
				TextColor = Creator.ContrastInk(ResolvedBg)
			end
		end

		local Radius = math.clamp(TagConfig.Radius or 7, 0, 12)
		local Children = {
			Creator.Corner(Radius),
			Creator.Pad(3, 8, 3, 7),
			Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		}
		if UseTheme and not IsTransparent then
			table.insert(Children, Creator.Stroke("Line", 0, 1, "inner"))
		end
		if IsGradient and not IsTransparent then
			table.insert(Children, New("UIGradient", { Color = BgColor, Rotation = TagConfig.Rotation or 0 }))
		end

		local TagIconImg = nil
		if TagConfig.Icon and (not IsTransparent or TagConfig.ShowIconOnTransparent) then
			local IconObj = Icons.Image({
				Icon = TagConfig.Icon,
				Size = UDim2.fromOffset(11, 11),
				Colors = { TextColor or (UseTheme and "AccentText") or Color3.new(1, 1, 1) },
			})
			TagIconImg = IconObj.IconFrame
			TagIconImg.ZIndex = 5
			table.insert(Children, TagIconImg)
		elseif UseTheme and not IsTransparent then
			-- Signature Script Creator 6px status dot when no icon specified
			table.insert(Children, New("Frame", {
				Size = UDim2.fromOffset(6, 6),
				ZIndex = 5,
				ThemeTag = { BackgroundColor3 = "Accent" },
			}, { Creator.Round() }))
		end

		local LabelColor, LabelThemeTag
		local TextChildren = {}
		if IsTransparent then
			if IsGradient then
				LabelColor = Color3.new(1, 1, 1)
				table.insert(TextChildren, New("UIGradient", { Color = BgColor, Rotation = TagConfig.Rotation or 0 }))
			else
				LabelColor = ResolvedBg or Creator.GetThemeProperty("AccentText")
				LabelThemeTag = (ResolvedBg == nil) and { TextColor3 = "AccentText" } or nil
			end
		elseif TextColor then
			LabelColor = TextColor
		elseif UseTheme then
			LabelThemeTag = { TextColor3 = "SubText" }
		else
			LabelColor = Color3.new(1, 1, 1)
		end

		local TagText = New("TextLabel", {
			Text = TagConfig.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 13,
			TextColor3 = LabelColor or Color3.new(1, 1, 1),
			ThemeTag = LabelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			ZIndex = 5,
		}, TextChildren)
		table.insert(Children, TagText)

		local TagProps = {
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			ZIndex = 4,
			Parent = self.TagsFrame,
		}
		if IsTransparent then
			TagProps.BackgroundTransparency = 1
		elseif UseTheme then
			TagProps.BackgroundTransparency = 0
			TagProps.ThemeTag = { BackgroundColor3 = "Raised" }
		else
			TagProps.BackgroundColor3 = IsGradient and Color3.new(1, 1, 1) or (ResolvedBg or Color3.new(1, 1, 1))
			TagProps.BackgroundTransparency = TagConfig.BackgroundTransparency or 0
		end

		local TagFrame = New("Frame", TagProps, Children)
		local Tag = { Frame = TagFrame }

		function Tag:Destroy()
			TagFrame:Destroy()
		end
		function Tag:SetTitle(Text)
			TagText.Text = tostring(Text or "")
		end
		function Tag:SetColor(ColorData)
			local Target = typeof(ColorData) == "table" and ColorData.Color or ColorData
			local resolved = Creator.ResolveColor(Target)
			if resolved then
				if Creator.Registry[TagFrame] then
					Creator.Registry[TagFrame].Properties.BackgroundColor3 = nil
				end
				TagFrame.BackgroundColor3 = resolved
				local ink = Creator.ContrastInk(resolved)
				if Creator.Registry[TagText] then
					Creator.Registry[TagText].Properties.TextColor3 = nil
				end
				TagText.TextColor3 = ink
				if TagIconImg then
					if Creator.Registry[TagIconImg] then
						Creator.Registry[TagIconImg].Properties.ImageColor3 = nil
					end
					TagIconImg.ImageColor3 = ink
				end
			end
		end

		return Tag
	end

	function TitleBar:SetTitle(Text)
		if self.TitleLabel then
			self.TitleLabel.Text = tostring(Text or "")
			if self._LayoutBrandText then
				self._LayoutBrandText()
			end
		end
	end

	function TitleBar:SetSubtitle(Text)
		if self.SubTitleLabel then
			local str = tostring(Text or "")
			self.SubTitleLabel.Text = str
			self.SubTitleLabel.Visible = str ~= ""
			if self._LayoutBrandText then
				self._LayoutBrandText()
			end
		end
	end

	function TitleBar:SetTitleColor(Color)
		Creator.ApplyCustomColor(self.TitleLabel, "TextColor3", Color, "Text")
	end

	function TitleBar:SetSubtitleColor(Color)
		Creator.ApplyCustomColor(self.SubTitleLabel, "TextColor3", Color, "Faint")
	end

	function TitleBar:UpdateSidebarToggleIcon(Collapsed)
		if self.SidebarToggleHandle then
			self.SidebarToggleHandle.SetIcon(Collapsed and "sidebar-open" or "sidebar-close")
		end
	end

	return TitleBar
end
