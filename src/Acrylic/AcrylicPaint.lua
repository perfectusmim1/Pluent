-- Clean window backing surface (only mounts heavy AcrylicBlur when Config.Acrylic == true).
-- Avoids noisy default tiled grain and integrates seamlessly with the sheet-on-tray shell.

local Creator = require(script.Parent.Parent.Creator)
local AcrylicBlur = require(script.Parent.AcrylicBlur)

local New = Creator.New

return function()
	local AcrylicPaint = {}

	local Background = New("Frame", {
		Name = "Background",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		ThemeTag = {
			BackgroundColor3 = "Panel",
		},
	}, {
		Creator.Corner(Creator.Radius.Window),
	})

	AcrylicPaint.Frame = New("Frame", {
		Name = "SurfaceBacking",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, {
		Background,
	})

	AcrylicPaint.Background = Background

	if require(script.Parent.Parent).UseAcrylic then
		local Blur = AcrylicBlur()
		Blur.Frame.Parent = AcrylicPaint.Frame
		AcrylicPaint.Model = Blur.Model
		AcrylicPaint.AddParent = Blur.AddParent
		AcrylicPaint.SetVisibility = Blur.SetVisibility
	end

	return AcrylicPaint
end
