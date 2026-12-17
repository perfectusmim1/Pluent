local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Button"

function Element:New(Config)
	assert(Config.Title, "Button - Missing Title")
	Config.Callback = Config.Callback or function() end
	Config.IconPosition = Config.IconPosition or "end"

	local Variant = Config.Variant
	local CustomBg = Creator.ResolveColor(Config.Color)
	local IsPrimary = (Variant == "Primary" or Variant == "Accent")
	local IsSemantic = (Variant == "Success" or Variant == "Danger")
	local IsElevated = IsPrimary or IsSemantic

	local CustomBaseAlpha = nil
	if IsPrimary then
		CustomBaseAlpha = 0.08
	elseif IsSemantic then
		CustomBaseAlpha = 0.22
	elseif CustomBg then
		CustomBaseAlpha = Config.BackgroundTransparency or 0.85
	end

	-- Clean tonal cards with responsive hover color & border feedback
	local ButtonFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		BaseTransparency = CustomBaseAlpha,
		BaseStrokeTransparency = (IsElevated or CustomBg) and 0.72 or 0.72,
		HoverStrokeTransparency = (IsElevated or CustomBg) and 0.32 or 0.36,
	})

	local Corner = ButtonFrame.Frame:FindFirstChildOfClass("UICorner")
	if Corner then
		Corner.CornerRadius = UDim.new(0, 11)
	end
	if ButtonFrame.HoverOverlay then
		local overlayCorner = ButtonFrame.HoverOverlay:FindFirstChildOfClass("UICorner")
		if overlayCorner then
			overlayCorner.CornerRadius = UDim.new(0, 11)
		end
	end

	-- PasteBlox-style clean tonal surfaces (neutral dark card + crisp white text + semantic icon accent)
	if IsElevated then
		Creator.OverrideTag(ButtonFrame.Frame, { BackgroundColor3 = "SubTabActive" })
		ButtonFrame.Frame.BackgroundTransparency = CustomBaseAlpha
	elseif CustomBg then
		if Creator.Registry[ButtonFrame.Frame] then
			Creator.Registry[ButtonFrame.Frame].Properties.BackgroundColor3 = nil
		end
		ButtonFrame.Frame.BackgroundColor3 = CustomBg
		ButtonFrame.Frame.BackgroundTransparency = CustomBaseAlpha
	end

	-- Clean, boxless icon (never renders an empty box if icon asset isn't found)
	local DefaultIcon = Config.Title:lower():find("refresh") and "refresh-cw" or "chevron-right"
	local IconValue = Config.Icon ~= false and (Config.Icon or DefaultIcon) or nil
	local IconFrame = nil
	local BaseIconPos = nil

	if IconValue then
		local IconColor = Creator.ResolveColor(Config.IconColor)
			or ((Variant == "Primary" or Variant == "Accent") and "Accent")
			or (Variant == "Success" and "Success")
			or (Variant == "Danger" and "Danger")
			or "SubText"

		local IconObject = Icons.Image({
			Icon = IconValue,
			Size = UDim2.fromOffset(16, 16),
			Colors = { IconColor },
		})

		-- Only attach if icon actually resolved to a real image asset
		if IconObject and IconObject.IconFrame and IconObject.IconFrame.Image ~= "" then
			IconFrame = IconObject.IconFrame

			if Config.IconPosition == "start" then
				IconFrame.AnchorPoint = Vector2.new(0, 0.5)
				BaseIconPos = UDim2.new(0, 14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				ButtonFrame.LabelHolder.Position = UDim2.fromOffset(40, 0)
				ButtonFrame.LabelHolder.Size = UDim2.new(1, -54, 0, 0)
			else
				IconFrame.AnchorPoint = Vector2.new(1, 0.5)
				BaseIconPos = UDim2.new(1, -14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				ButtonFrame.LabelHolder.Size = UDim2.new(1, -46, 0, 0)
			end

			IconFrame.Parent = ButtonFrame.Frame

			Creator.AddSignal(ButtonFrame.Frame.MouseEnter, function()
				local shiftX = Config.IconPosition == "start" and 0 or 2
				Creator.Tween(IconFrame, {
					Position = UDim2.new(BaseIconPos.X.Scale, BaseIconPos.X.Offset + shiftX, BaseIconPos.Y.Scale, BaseIconPos.Y.Offset),
				}, Creator.Motion.Smooth)
				if not Creator.ResolveColor(Config.IconColor) and not Variant then
					Creator.OverrideTag(IconFrame, { ImageColor3 = "Text" })
				end
			end)

			Creator.AddSignal(ButtonFrame.Frame.MouseLeave, function()
				Creator.Tween(IconFrame, {
					Position = BaseIconPos,
				}, Creator.Motion.Smooth)
				if not Creator.ResolveColor(Config.IconColor) and not Variant then
					Creator.OverrideTag(IconFrame, { ImageColor3 = "SubText" })
				end
			end)
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

	function ButtonFrame:SetIconColor(Color)
		if IconFrame then
			Creator.ApplyCustomColor(IconFrame, "ImageColor3", Color, "SubText")
		end
	end

	Creator.AddSignal(ButtonFrame.Frame.MouseButton1Click, function()
		self.Library:SafeCallback(Config.Callback)
	end)

	return ButtonFrame
end

return Element
