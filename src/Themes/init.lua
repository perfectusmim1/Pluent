local Themes = {
	Names = {
		"Dark",
		"Glacier",
		"Darker",
		"Light",
		"Aqua",
		"Amethyst",
		"Rose",
		"Synthwave",
		"Sakura",
		"MidnightGold",
		"Brasil",
		"Emerald",
		"Aero",
		"Cosmic",
		"Nord",
		"Dracula",
	},
}

for _, Theme in next, script:GetChildren() do
	local Required = require(Theme)
	Themes[Required.Name] = Required
end

return Themes
