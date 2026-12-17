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
			CustomBaseAlpha = 0.06
		else
			-- Clean borderless tonal tint surface (zero thin neon outlines!)
			CustomBaseAlpha = 0.80
		end
	end

	-- Auto-contrasting TitleColor AND DescriptionColor on Solid colored buttons so descriptions are always crystal clear!
	local ResolvedTitleColor = Config.TitleColor
	local ResolvedDescColor = Config.DescriptionColor
	if IsSolid and ResolvedSurfaceColor then
		local isBright = Creator.GetLuminance(ResolvedSurfaceColor) > 0.62
		if not ResolvedTitleColor then
			ResolvedTitleColor = isBright and Color3.fromRGB(16, 16, 20) or Color3.fromRGB(255, 255, 255)
		end
		if not ResolvedDescColor then
			ResolvedDescColor = isBright and Color3.fromRGB(36, 36, 44) or Color3.fromRGB(238, 244, 242)
		end
	end

	local ButtonFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = ResolvedTitleColor,
		DescriptionColor = ResolvedDescColor,
		AccentColor = (not ResolvedSurfaceColor) and SectionAccent or nil,
		SurfaceColor = ResolvedSurfaceColor,
		HoverTintColor = ResolvedSurfaceColor and (IsSolid and (Creator.GetLuminance(ResolvedSurfaceColor) > 0.62 and Color3.fromRGB(16, 16, 20) or Color3.fromRGB(255, 255, 255)) or Creator.MixColor(ResolvedSurfaceColor, Color3.fromRGB(255, 255, 255), 0.45)) or nil,
		BaseTransparency = CustomBaseAlpha,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	-- Keep semantic variant surface colors live on theme switches (border stays completely transparent/hidden)
	if SemanticColorKey and not CustomColor then
		Creator.AddThemeObject(ButtonFrame.Frame, {
			BackgroundColor3 = SemanticColorKey,
		})
	elseif CustomColor then
		ButtonFrame.Frame.BackgroundColor3 = CustomColor
	end

	-- Clean, boxless icon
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
			ButtonFrame.Frame.BackgroundColor3 = resolved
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
