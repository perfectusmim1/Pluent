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

	local ParagraphObj = require(Components.Element)(Config.Title, Config.Content, self.Container, false, {
		TitleColor = Config.TitleColor,
		ContentColor = Config.ContentColor or Config.DescriptionColor,
	})
	ParagraphObj.Frame.BackgroundTransparency = Config.BackgroundTransparency or 0.945
	ParagraphObj.Border.Transparency = 0.5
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
