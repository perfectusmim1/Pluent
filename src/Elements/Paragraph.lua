-- Clean RichText Paragraph card element with auto-height & custom color support.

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
	local Justify = JustifyMap[Config.Justify] or Enum.TextXAlignment.Left
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local ParagraphObj = require(Components.Element)(Config.Title, Config.Content, self.Container, false, {
		TitleColor = Config.TitleColor,
		ContentColor = Config.ContentColor or Config.DescriptionColor,
		AccentColor = SectionAccent,
		SurfaceColor = Config.BackgroundColor,
		BaseTransparency = Config.BackgroundTransparency,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	ParagraphObj.TitleLabel.TextXAlignment = Justify
	ParagraphObj.DescLabel.TextXAlignment = Justify
	ParagraphObj.SetContentColor = ParagraphObj.SetDescColor

	return ParagraphObj
end

return Paragraph
