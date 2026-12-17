local Root = script.Parent.Parent
local Components = Root.Components
local Creator = require(Root.Creator)

local Paragraph = {}
Paragraph.__index = Paragraph
Paragraph.__type = "Paragraph"

function Paragraph:New(Config)
	assert(Config.Title, "Paragraph - Missing Title")
	Config.Content = Config.Content or ""

	local JustifyMap = {
		Left = Enum.TextXAlignment.Left,
		Center = Enum.TextXAlignment.Center,
		Right = Enum.TextXAlignment.Right,
	}

	local Justify = JustifyMap[Config.Justify] or JustifyMap.Left

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local ParagraphObj = require(Components.Element)(Config.Title, Config.Content, self.Container, false, {
		TitleColor = Config.TitleColor,
		ContentColor = Config.ContentColor or Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ParagraphObj.Frame.BackgroundTransparency = Config.BackgroundTransparency or Creator.GetThemeProperty("ElementTransparency") or 0.905
	ParagraphObj.Border.Transparency = SectionAccent and 0.52 or 0.56
	ParagraphObj.TitleLabel.TextXAlignment = Justify
	ParagraphObj.DescLabel.TextXAlignment = Justify

	local CustomBg = Creator.ResolveColor(Config.BackgroundColor)
	if CustomBg then
		if Creator.Registry[ParagraphObj.Frame] then
			Creator.Registry[ParagraphObj.Frame].Properties.BackgroundColor3 = nil
		end
		ParagraphObj.Frame.BackgroundColor3 = CustomBg
	end

	ParagraphObj.SetContentColor = ParagraphObj.SetDescColor

	return ParagraphObj
end

return Paragraph
