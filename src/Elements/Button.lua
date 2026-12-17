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
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local CustomColor = Creator.ResolveColor(Config.Color or Config.BackgroundColor)

	-- Resolve semantic / custom button color cleanly (e.g. Danger = red Delete button, Success = green, Primary = Accent, or custom Color)
	local SemanticColorKey = nil
	if Variant == "Primary" or Variant == "Accent" then
		SemanticColorKey = "Accent"
	elseif Variant == "Success" then
		SemanticColorKey = "Success"
	elseif Variant == "Danger" then
		SemanticColorKey = "Danger"
	elseif Variant == "Warning" then
		SemanticColorKey = "Warning"
	end

	local ResolvedSurfaceColor = CustomColor or (SemanticColorKey and Creator.GetThemeProperty(SemanticColorKey)) or nil
	local IsSolid = Config.Solid == true

	local CustomBaseAlpha = nil
	if ResolvedSurfaceColor then
		if Config.BackgroundTransparency ~= nil then
			CustomBaseAlpha = Config.BackgroundTransparency
		elseif IsSolid then
			CustomBaseAlpha = 0.08
		else
			-- Rich, distinct tinted surface (consistent with dark theme, never washed-out gray!)
			CustomBaseAlpha = 0.80
		end
	end

	-- Compute auto-contrasting TitleColor when Solid = true and no explicit TitleColor was passed
	local ResolvedTitleColor = Config.TitleColor
	if not ResolvedTitleColor and IsSolid and ResolvedSurfaceColor then
		ResolvedTitleColor = Creator.GetLuminance(ResolvedSurfaceColor) > 0.58
			and Color3.fromRGB(18, 18, 22)
			or Color3.fromRGB(255, 255, 255)
	end

	local ButtonFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = ResolvedTitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = (not ResolvedSurfaceColor) and SectionAccent or nil,
		SurfaceColor = ResolvedSurfaceColor,
		HoverTintColor = ResolvedSurfaceColor and (IsSolid and Color3.fromRGB(255, 255, 255) or Creator.MixColor(ResolvedSurfaceColor, Color3.fromRGB(255, 255, 255), 0.35)) or nil,
		BaseTransparency = CustomBaseAlpha,
		BaseStrokeTransparency = ResolvedSurfaceColor and (IsSolid and 0.35 or 0.48) or (SectionAccent and 0.56 or 0.62),
		HoverStrokeTransparency = ResolvedSurfaceColor and 0.08 or (SectionAccent and 0.10 or 0.16),
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	-- Keep semantic variant colors live on theme switches
	if SemanticColorKey and not CustomColor then
		Creator.AddThemeObject(ButtonFrame.Frame, {
			BackgroundColor3 = SemanticColorKey,
		})
		Creator.AddThemeObject(ButtonFrame.Border, {
			Color = SemanticColorKey,
		})
	elseif CustomColor then
		ButtonFrame.Frame.BackgroundColor3 = CustomColor
		ButtonFrame.Border.Color = CustomColor
		if Creator.Registry[ButtonFrame.Border] then
			Creator.Registry[ButtonFrame.Border].Properties.Color = nil
		end
	end

	-- Clean, boxless icon (never renders an empty box if icon asset isn't found)
	local DefaultIcon = Config.Title:lower():find("refresh") and "refresh-cw" or "chevron-right"
	local IconValue = Config.Icon ~= false and (Config.Icon or DefaultIcon) or nil
	local IconFrame = nil
	local BaseIconPos = nil
	local HasExplicitIconColor = Creator.ResolveColor(Config.IconColor) ~= nil

	if IconValue then
		local IconColor = Creator.ResolveColor(Config.IconColor)
			or (IsSolid and ResolvedTitleColor)
			or CustomColor
			or SemanticColorKey
			or SectionAccent
			or "SubText"

		local IconObject = Icons.Image({
			Icon = IconValue,
			Size = UDim2.fromOffset(16, 16),
			Colors = { IconColor },
		})

		if IconObject and IconObject.IconFrame and IconObject.IconFrame.Image ~= "" then
			IconFrame = IconObject.IconFrame
			IconFrame.ZIndex = 4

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
				local shiftX = Config.IconPosition == "start" and 0 or 3
				Creator.Tween(IconFrame, {
					Position = UDim2.new(BaseIconPos.X.Scale, BaseIconPos.X.Offset + shiftX, BaseIconPos.Y.Scale, BaseIconPos.Y.Offset),
				}, Creator.Motion.Smooth)
				if not HasExplicitIconColor and not SemanticColorKey and not CustomColor and not SectionAccent then
					Creator.OverrideTag(IconFrame, { ImageColor3 = "Text" })
				end
			end)

			Creator.AddSignal(ButtonFrame.Frame.MouseLeave, function()
				Creator.Tween(IconFrame, {
					Position = BaseIconPos,
				}, Creator.Motion.Smooth)
				if not HasExplicitIconColor and not SemanticColorKey and not CustomColor and not SectionAccent then
					Creator.OverrideTag(IconFrame, { ImageColor3 = "SubText" })
				end
			end)
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

	function ButtonFrame:SetIconColor(Color)
		HasExplicitIconColor = Creator.ResolveColor(Color) ~= nil
		if IconFrame then
			Creator.ApplyCustomColor(IconFrame, "ImageColor3", Color, "SubText")
		end
	end

	function ButtonFrame:SetColor(Color)
		local resolved = Creator.ResolveColor(Color)
		if resolved then
			if Creator.Registry[ButtonFrame.Frame] then
				Creator.Registry[ButtonFrame.Frame].Properties.BackgroundColor3 = nil
			end
			if Creator.Registry[ButtonFrame.Border] then
				Creator.Registry[ButtonFrame.Border].Properties.Color = nil
			end
			ButtonFrame.Frame.BackgroundColor3 = resolved
			ButtonFrame.Border.Color = resolved
			if IconFrame and not HasExplicitIconColor then
				IconFrame.ImageColor3 = resolved
			end
		end
	end

	Creator.AddSignal(ButtonFrame.Frame.MouseButton1Click, function()
		self.Library:SafeCallback(Config.Callback)
	end)

	return ButtonFrame
end

return Element
