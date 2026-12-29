--[[
    Pluent Interface Suite
    https://github.com/perfectusmim1/Pluent
    License: MIT
--]]
-- Will be used later for getting flattened globals
local ImportGlobals

-- Holds the actual DOM data
local ObjectTree = {{1,"ModuleScript",{"MainModule"},{{2,"ModuleScript",{"Acrylic"},{{3,"ModuleScript",{"AcrylicBlur"}},{4,"ModuleScript",{"AcrylicPaint"}},{5,"ModuleScript",{"CreateAcrylic"}},{6,"ModuleScript",{"Utils"}}}},{7,"Folder",{"Components"},{{8,"ModuleScript",{"Button"}},{9,"ModuleScript",{"Dialog"}},{10,"ModuleScript",{"Element"}},{11,"ModuleScript",{"Notification"}},{12,"ModuleScript",{"Row"}},{13,"ModuleScript",{"Section"}},{14,"ModuleScript",{"Tab"}},{15,"ModuleScript",{"Textbox"}},{16,"ModuleScript",{"TitleBar"}},{17,"ModuleScript",{"Window"}}}},{18,"ModuleScript",{"Creator"}},{19,"ModuleScript",{"Elements"},{{20,"ModuleScript",{"Button"}},{21,"ModuleScript",{"CardGrid"}},{22,"ModuleScript",{"Code"}},{23,"ModuleScript",{"Colorpicker"}},{24,"ModuleScript",{"Divider"}},{25,"ModuleScript",{"Dropdown"}},{26,"ModuleScript",{"Input"}},{27,"ModuleScript",{"Keybind"}},{28,"ModuleScript",{"OrderList"}},{29,"ModuleScript",{"Paragraph"}},{30,"ModuleScript",{"ProgressBar"}},{31,"ModuleScript",{"Segmented"}},{32,"ModuleScript",{"Slider"}},{33,"ModuleScript",{"StatRow"}},{34,"ModuleScript",{"Table"}},{35,"ModuleScript",{"Toggle"}}}},{36,"ModuleScript",{"Icons"}},{37,"ModuleScript",{"Motion"}},{38,"ModuleScript",{"Overlay"}},{39,"ModuleScript",{"Themes"}}}}}

-- Holds direct closure data
local ClosureBindings = {[1]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(1)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Root = script
local Themes = require(Root.Themes)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Creator = require(Root.Creator)
local ElementsTable = require(Root.Elements)
local Acrylic = require(Root.Acrylic)
local Components = Root.Components
local NotificationModule = require(Components.Notification)

local New = Creator.New

-- Cleanly tear down any previous Pluent instance on re-execution (prevents duplicate ScreenGuis)
if getgenv then
	local prevCleanup = getgenv().Pluent_Cleanup
	if type(prevCleanup) == "function" then
		pcall(prevCleanup)
	end
end

local function ResolveGuiParent()
	if RunService:IsStudio() then
		return Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		return coreGui
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GUI = New("ScreenGui", {
	Name = "PluentUI",
	DisplayOrder = 100,
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = ResolveGuiParent(),
})
pcall(function()
	GUI.ScreenInsets = Enum.ScreenInsets.None
end)
ProtectGui(GUI)

-- Stage layer with single root UIScale so the whole UI & overlays scale cleanly together
local Stage = New("Frame", {
	Name = "Stage",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = GUI,
})
local StageScale = New("UIScale", {
	Scale = 1,
	Parent = Stage,
})
Overlay.Mount(Stage)
NotificationModule:Init(Stage)

local Library = {
	Version = "2.1.0",

	OpenFrames = {},
	Options = {},
	Themes = Themes.Names,
	Accents = Themes.Accents,

	Window = nil,
	Unloaded = false,

	Theme = "Baseplate",
	Accent = "Theme",
	Scale = 1,
	DialogOpen = false,
	UseAcrylic = false,
	Acrylic = false,
	Transparency = false,
	ReducedMotion = false,
	MinimizeKeybind = nil,
	MinimizeKey = Enum.KeyCode.LeftControl,

	GUI = GUI,
	Stage = Stage,
	StageScale = StageScale,
	Motion = Motion,
	Overlay = Overlay,
	Creator = Creator,
}

function Library:SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		local errMsg = tostring(Event)
		local _, i = errMsg:find(":%d+: ")
		return Library:Notify({
			Title = "Interface Error",
			Content = i and errMsg:sub(i + 1) or errMsg,
			Tone = "bad",
			Duration = 5,
		})
	end
end

function Library:Round(Number, Factor)
	if Factor == 0 then
		return math.floor(Number + 0.5)
	end
	local mult = 10 ^ Factor
	return math.floor(Number * mult + 0.5) / mult
end

local Icons = require(Root.Icons).Init(Creator.New, "Text")
Library.Icons = Icons

function Library:GetIcon(Name)
	return Icons.GetIcon(Name)
end

local Elements = {}
Elements.__index = Elements
Elements.__namecall = function(_, Key, ...)
	return Elements[Key](...)
end

for _, ElementComponent in ipairs(ElementsTable) do
	Elements["Add" .. ElementComponent.__type] = function(self, Idx, Config)
		ElementComponent.Container = self.Container
		ElementComponent.Type = self.Type
		ElementComponent.ScrollFrame = self.ScrollFrame
		ElementComponent.AccentColor = self.AccentColor
		ElementComponent.Library = Library

		return ElementComponent:New(Idx, Config)
	end
end

Library.Elements = Elements

function Library:_UpdateStageScale()
	local area = GUI.AbsoluteSize
	local userScale = math.clamp(Library.Scale or 1, 0.55, 1.6)
	local fit = 1
	if area.X > 0 and area.Y > 0 and Library.Window and Library.Window.BaseSize then
		local w = Library.Window.BaseSize.X.Offset
		local h = Library.Window.BaseSize.Y.Offset
		if area.X < w + 24 or area.Y < h + 32 then
			fit = math.clamp(math.min((area.X - 20) / math.max(w, 320), (area.Y - 28) / math.max(h, 260)), 0.55, 1)
		end
	end
	local effective = math.clamp(fit * userScale, 0.45, 1.8)
	Creator.Scale = effective
	Overlay.SetScale(effective)
	StageScale.Scale = effective
	Stage.Size = UDim2.fromScale(1 / effective, 1 / effective)
	if Library.Window and Library.Window._OnScaleChanged then
		Library.Window:_OnScaleChanged(effective)
	end
end

Creator.AddSignal(GUI:GetPropertyChangedSignal("AbsoluteSize"), function()
	Library:_UpdateStageScale()
end)

function Library:CreateWindow(Config)
	assert(Config.Title, "Window - Missing Title")

	if Library.Window then
		warn("[Pluent] You cannot create more than one window.")
		return Library.Window
	end

	Library.MinimizeKey = Config.MinimizeKey or Enum.KeyCode.LeftControl
	Library.UseAcrylic = Config.Acrylic == true
	Library.Acrylic = Config.Acrylic == true
	Library.Theme = (Config.Theme and Themes[Config.Theme]) and Config.Theme or "Baseplate"
	Library.Accent = Config.Accent or "Theme"
	Library.Scale = Config.Scale or 1
	Library.ReducedMotion = Config.ReducedMotion == true
	Motion.reduced = Library.ReducedMotion
	Library.Transparency = Config.Transparency == true

	if Config.Acrylic then
		Acrylic.init()
	end

	local Window = require(Components.Window)({
		Parent = Stage,
		Size = Config.Size or UDim2.fromOffset(660, 500),
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Icon = Config.Icon,
		Logo = Config.Logo,
		UseGameIcon = Config.UseGameIcon,
		TabWidth = Config.TabWidth,
		TabStyle = Config.TabStyle,
		TabPosition = Config.TabPosition,
		SidebarCollapsible = Config.SidebarCollapsible,
		SidebarCollapsed = Config.SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons,
		MinimizeButton = Config.MinimizeButton,
		MinimizeButtonImage = Config.MinimizeButtonImage,
		MinimizeButtonSize = Config.MinimizeButtonSize,
		Search = Config.Search,
	})

	Library.Window = Window
	Library:_UpdateStageScale()
	Creator.UpdateTheme(true)
	Library:ToggleTransparency(Library.Transparency)

	return Window
end

function Library:SetTheme(Value, Instant)
	if Value and Themes[Value] then
		Library.Theme = Value
		Creator.UpdateTheme(Instant)
	end
end

function Library:SetAccent(Value, Instant)
	Library.Accent = Value or "Theme"
	Creator.UpdateTheme(Instant)
end

function Library:SetScale(Value)
	if type(Value) == "number" then
		Library.Scale = math.clamp(Value, 0.65, 1.5)
		Library:_UpdateStageScale()
		Creator.UpdateTheme(true)
	end
end

function Library:SetReducedMotion(Value)
	Library.ReducedMotion = not not Value
	Motion.reduced = Library.ReducedMotion
end

function Library:AuditTheme()
	return Themes.Audit()
end

function Library:Destroy(Instant)
	if Library.Unloaded then
		return
	end
	Library.Unloaded = true
	if getgenv and getgenv().Pluent_Cleanup == Library._CleanupHook then
		getgenv().Pluent_Cleanup = nil
	end

	local win = Library.Window
	Library.Window = nil

	local function finalize()
		Overlay.DismissAll()
		NotificationModule:ClearAll()
		if win then
			if Library.UseAcrylic and win.AcrylicPaint and win.AcrylicPaint.Model then
				pcall(function()
					win.AcrylicPaint.Model:Destroy()
				end)
			end
			if win.MinimizeGui then
				pcall(function()
					win.MinimizeGui:Destroy()
				end)
			end
		end
		Creator.Disconnect()
		if GUI and GUI.Parent then
			pcall(function()
				GUI:Destroy()
			end)
		end
	end

	if Instant == true or Creator.IsReducedMotion() or not win or not win.PlayUnload then
		finalize()
		return
	end

	-- Dismiss overlays & glide toasts out cleanly alongside the window's smooth exit animation
	Overlay.DismissAll()
	for i = #NotificationModule.Toasts, 1, -1 do
		local t = NotificationModule.Toasts[i]
		if t and t.Close then
			pcall(t.Close, t)
		end
	end
	win:PlayUnload(finalize)
end

function Library:ToggleAcrylic(Value)
	if Library.Window and Library.UseAcrylic then
		Library.Acrylic = not not Value
		if Library.Window.AcrylicPaint and Library.Window.AcrylicPaint.Model then
			Library.Window.AcrylicPaint.Model.Transparency = Value and 0.98 or 1
		end
		if Value then
			Acrylic.Enable()
		else
			Acrylic.Disable()
		end
	end
end

function Library:ToggleTransparency(Value)
	Library.Transparency = not not Value
	if Library.Window then
		local panelAlpha = Value and 0.22 or 0
		local canvasAlpha = Value and 0.16 or 0
		if Library.Window.Body then
			Motion.spring(Library.Window.Body, { BackgroundTransparency = panelAlpha }, 6, 1)
		end
		if Library.Window.ContentSheet then
			Motion.spring(Library.Window.ContentSheet, { BackgroundTransparency = canvasAlpha }, 6, 1)
		end
	end
end

function Library:Notify(Config)
	return NotificationModule:New(Config)
end

Library._CleanupHook = function()
	pcall(function()
		Library:Destroy(true)
	end)
end

if getgenv then
	getgenv().Fluent = Library
	getgenv().Pluent = Library
	getgenv().Tluent = Library
	getgenv().Pluent_Cleanup = Library._CleanupHook
end

return Library

end,[2]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(2)
local Acrylic = {
	AcrylicBlur = require(script.AcrylicBlur),
	CreateAcrylic = require(script.CreateAcrylic),
	AcrylicPaint = require(script.AcrylicPaint),
}

function Acrylic.init()
	local baseEffect = Instance.new("DepthOfFieldEffect")
	baseEffect.FarIntensity = 0
	baseEffect.InFocusRadius = 0.1
	baseEffect.NearIntensity = 1

	local depthOfFieldDefaults = {}

	function Acrylic.Enable()
		for _, effect in pairs(depthOfFieldDefaults) do
			effect.Enabled = false
		end
		baseEffect.Parent = game:GetService("Lighting")
	end

	function Acrylic.Disable()
		for _, effect in pairs(depthOfFieldDefaults) do
			effect.Enabled = effect.enabled
		end
		baseEffect.Parent = nil
	end

	local function registerDefaults()
		local function register(object)
			if object:IsA("DepthOfFieldEffect") then
				depthOfFieldDefaults[object] = { enabled = object.Enabled }
			end
		end

		for _, child in pairs(game:GetService("Lighting"):GetChildren()) do
			register(child)
		end

		if game:GetService("Workspace").CurrentCamera then
			for _, child in pairs(game:GetService("Workspace").CurrentCamera:GetChildren()) do
				register(child)
			end
		end
	end

	registerDefaults()
	Acrylic.Enable()
end

return Acrylic

end,[3]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(3)
local Creator = require(script.Parent.Parent.Creator)
local createAcrylic = require(script.Parent.CreateAcrylic)
local viewportPointToWorld, getOffset = unpack(require(script.Parent.Utils))
local RunService = game:GetService("RunService")

local BlurFolder = Instance.new("Folder", game:GetService("Workspace").CurrentCamera)

local function createAcrylicBlur(distance)
	local cleanups = {}

	distance = distance or 0.001
	local positions = {
		topLeft = Vector2.new(),
		topRight = Vector2.new(),
		bottomRight = Vector2.new(),
	}
	local model = createAcrylic()
	model.Parent = BlurFolder

	local function updatePositions(size, position)
		positions.topLeft = position
		positions.topRight = position + Vector2.new(size.X, 0)
		positions.bottomRight = position + size
	end

	local function render()
		local res = game:GetService("Workspace").CurrentCamera
		if res then
			res = res.CFrame
		end
		local cond = res
		if not cond then
			cond = CFrame.new()
		end

		local camera = cond
		local topLeft = positions.topLeft
		local topRight = positions.topRight
		local bottomRight = positions.bottomRight

		local topLeft3D = viewportPointToWorld(topLeft, distance)
		local topRight3D = viewportPointToWorld(topRight, distance)
		local bottomRight3D = viewportPointToWorld(bottomRight, distance)

		local width = (topRight3D - topLeft3D).Magnitude
		local height = (topRight3D - bottomRight3D).Magnitude

		model.CFrame =
			CFrame.fromMatrix((topLeft3D + bottomRight3D) / 2, camera.XVector, camera.YVector, camera.ZVector)
		model.Mesh.Scale = Vector3.new(width, height, 0)
	end

	local renderPending = false
	local function onChange(rbx)
		local offset = getOffset()
		local size = rbx.AbsoluteSize - Vector2.new(offset, offset)
		local position = rbx.AbsolutePosition + Vector2.new(offset / 2, offset / 2)

		updatePositions(size, position)
		if not renderPending then
			renderPending = true
			task.defer(function()
				renderPending = false
				render()
			end)
		end
	end

	local function renderOnChange()
		local camera = game:GetService("Workspace").CurrentCamera
		if not camera then
			return
		end

		local cameraDirty = false
		local function markCameraDirty()
			cameraDirty = true
		end

		table.insert(cleanups, camera:GetPropertyChangedSignal("CFrame"):Connect(markCameraDirty))
		table.insert(cleanups, camera:GetPropertyChangedSignal("ViewportSize"):Connect(markCameraDirty))
		table.insert(cleanups, camera:GetPropertyChangedSignal("FieldOfView"):Connect(markCameraDirty))

		local renderStepConn = RunService.RenderStepped:Connect(function()
			if cameraDirty then
				cameraDirty = false
				render()
			end
		end)
		table.insert(cleanups, renderStepConn)

		task.spawn(render)
	end

	model.Destroying:Connect(function()
		for _, item in cleanups do
			pcall(function()
				item:Disconnect()
			end)
		end
	end)

	renderOnChange()

	return onChange, model
end

return function(distance)
	local Blur = {}
	local onChange, model = createAcrylicBlur(distance)

	local comp = Creator.New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})

	Creator.AddSignal(comp:GetPropertyChangedSignal("AbsolutePosition"), function()
		onChange(comp)
	end)

	Creator.AddSignal(comp:GetPropertyChangedSignal("AbsoluteSize"), function()
		onChange(comp)
	end)

	Blur.AddParent = function(Parent)
		Creator.AddSignal(Parent:GetPropertyChangedSignal("Visible"), function()
			Blur.SetVisibility(Parent.Visible)
		end)
	end

	Blur.SetVisibility = function(Value)
		model.Transparency = Value and 0.98 or 1
	end

	Blur.Frame = comp
	Blur.Model = model

	return Blur
end

end,[4]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(4)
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

end,[5]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(5)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local function createAcrylic()
	local Part = Creator.New("Part", {
		Name = "Body",
		Color = Color3.new(0, 0, 0),
		Material = Enum.Material.Glass,
		Size = Vector3.new(1, 1, 0),
		Anchored = true,
		CanCollide = false,
		Locked = true,
		CastShadow = false,
		Transparency = 0.98,
	}, {
		Creator.New("SpecialMesh", {
			MeshType = Enum.MeshType.Brick,
			Offset = Vector3.new(0, 0, -0.000001),
		}),
	})

	return Part
end

return createAcrylic

end,[6]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(6)
local function map(value, inMin, inMax, outMin, outMax)
	return (value - inMin) * (outMax - outMin) / (inMax - inMin) + outMin
end

local function viewportPointToWorld(location, distance)
	local unitRay = game:GetService("Workspace").CurrentCamera:ScreenPointToRay(location.X, location.Y)
	return unitRay.Origin + unitRay.Direction * distance
end

local function getOffset()
	local viewportSizeY = game:GetService("Workspace").CurrentCamera.ViewportSize.Y
	return map(viewportSizeY, 0, 2560, 8, 56)
end

return { viewportPointToWorld, getOffset }

end,[8]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(8)
-- Clean uniform-height pure-matte modal/dialog button (v2):
-- Exact 36px height across ALL variants, zero gloss gradients, zero frosted tints,
-- smooth spring Sheen hover, subtle 1px press settle, and optional Lucide icon.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Parent, DialogCheck, Variant, Options)
	Options = Options or {}
	local Button = {}

	local isPrimary = (Variant == "Primary" or Variant == "Accent")
	local isSolidDanger = (Variant == "Danger" and Options.Soft ~= true)
	local isSoftDanger = (Variant == "SoftDanger") or (Variant == "Danger" and Options.Soft == true)
	local isSuccess = (Variant == "Success")
	local isWarning = (Variant == "Warning")
	local customColor = Creator.ResolveColor(Options.Color)
	local isSolid = isPrimary or isSolidDanger or (isSuccess and Options.Solid == true) or (isWarning and Options.Solid == true) or (customColor ~= nil and Options.Soft ~= true)
	local isTextAccent = isSoftDanger or (isSuccess and not isSolid) or (isWarning and not isSolid) or (customColor ~= nil and Options.Soft == true)

	local function resolvePalette(t)
		t = t or Creator.GetTheme()
		if isPrimary then
			local fill, ink = Creator.SolidTone(t.Accent, true)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isSolidDanger then
			local fill, ink = Creator.SolidTone(t.Danger, false)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isSolid then
			local base = customColor or (isSuccess and t.Success) or (isWarning and t.Warning) or t.Accent
			local fill, ink = Creator.SolidTone(base, isWarning)
			return fill, fill:Lerp(Color3.new(1, 1, 1), 0.14), ink, nil
		elseif isTextAccent then
			local ink = customColor or (isSoftDanger and t.Danger) or (isSuccess and t.Success) or (isWarning and t.Warning) or t.AccentText
			return t.Raised, t.Hover, ink, ink
		else
			return t.Raised, t.Hover, t.Text, nil
		end
	end

	local iconFrame = nil
	if Options.Icon then
		local io = Icons.Image({ Icon = Options.Icon, Size = UDim2.fromOffset(14, 14), Colors = {} })
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			iconFrame = io.IconFrame
			iconFrame.LayoutOrder = 1
			iconFrame.ZIndex = 247
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	Button.Title = New("TextLabel", {
		FontFace = Creator.Font((isSolid or isTextAccent) and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
		RichText = true,
		TextSize = 14,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		ZIndex = 247,
	})

	local stroke = (not isSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil

	local faceChildren = {
		Creator.Corner(8),
		Creator.Pad(0, 12, 0, 12),
		Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		Button.Title,
	}
	if stroke then
		table.insert(faceChildren, stroke)
	end
	if iconFrame then
		table.insert(faceChildren, iconFrame)
	end

	local face = New("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(),
		ZIndex = 245,
	}, faceChildren)

	local sheen = Creator.Sheen(face, function(t)
		local fill = resolvePalette(t)
		return fill
	end, function(t)
		local _, high = resolvePalette(t)
		return high
	end)

	local hovering = false
	local function paintChrome(t, animate)
		t = t or Creator.GetTheme()
		local _, _, ink, hoverAccentRim = resolvePalette(t)
		Button.Title.TextColor3 = ink
		if iconFrame then
			iconFrame.ImageColor3 = ink
		end
		if stroke then
			local targetRim = hovering and (hoverAccentRim or t.Strong) or t.Line
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(stroke, { Color = targetRim }, 8, 1)
			else
				stroke.Color = targetRim
			end
		end
	end

	Creator.Watch(face, function(t)
		paintChrome(t, false)
	end)

	Button.Frame = New("TextButton", {
		Name = "ModalButton",
		Size = UDim2.fromOffset(0, 36),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 244,
		Parent = Parent,
	}, { face })
	Button.Face = face
	Button.Stroke = stroke

	Button.Frame.MouseEnter:Connect(function(x)
		if not Creator.CanHover() then
			return
		end
		hovering = true
		sheen.move(x)
		sheen.hover(true)
		paintChrome(nil, true)
	end)

	Button.Frame.MouseMoved:Connect(function(x)
		if Creator.CanHover() then
			sheen.move(x)
		end
	end)

	Button.Frame.MouseLeave:Connect(function()
		hovering = false
		sheen.hover(false)
		Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.72)
		paintChrome(nil, true)
	end)

	Button.Frame.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			sheen.press(input.Position.X)
			Motion.spring(face, { Position = UDim2.fromOffset(0, 1) }, 14, 1)
		end
	end)

	Button.Frame.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(face, { Position = UDim2.new() }, 6.5, 0.68)
		end
	end)

	return Button
end

end,[9]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(9)
-- Native-sharp two-zone pure-matte modal Dialog opened in Overlay (v2):
-- Solid opaque $Elevated surface, direct crisp header icon (zero frosted badge), close X,
-- clean 1px $Line divider, solid $Panel footer tray, and uniform 36px matte buttons.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local TONE_MAP = {
	info = { "info", "Info" },
	success = { "check-circle-2", "Success" },
	good = { "check-circle-2", "Success" },
	warning = { "alert-triangle", "Warning" },
	warn = { "alert-triangle", "Warning" },
	danger = { "alert-triangle", "Danger" },
	bad = { "x-circle", "Danger" },
	accent = { "sparkles", "AccentText" },
}

local Dialog = {
	Window = nil,
}

function Dialog:Init(Window)
	Dialog.Window = Window
	return Dialog
end

function Dialog:Create(Options)
	Options = Options or {}
	local Library = require(Root)
	local NewDialog = {
		Buttons = 0,
		_Closed = false,
	}

	local parentLayer = Overlay.Root or (Dialog.Window and Dialog.Window.Root) or Library.Stage
	local toneKey = Options.Tone and string.lower(tostring(Options.Tone)) or nil
	local toneSpec = toneKey and TONE_MAP[toneKey] or nil
	local iconName = Options.Icon or (toneSpec and toneSpec[1]) or nil
	local toneRole = (toneSpec and toneSpec[2]) or "AccentText"
	local customToneColor = Creator.ResolveColor(Options.Color or Options.Accent)

	NewDialog.TintFrame = New("TextButton", {
		Name = "DialogShade",
		Text = "",
		Active = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 240,
		Parent = parentLayer,
	})

	local HeaderRow = New("Frame", {
		Name = "DialogHeader",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 243,
	})

	local titleOffsetX = 0
	if iconName then
		local io = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(18, 18), Colors = { customToneColor or toneRole } })
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			io.IconFrame.Position = UDim2.fromOffset(0, 2)
			io.IconFrame.ZIndex = 244
			io.IconFrame.Parent = HeaderRow
			titleOffsetX = 26
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	local CloseIcon = Icons.Image({
		Icon = "x",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	CloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	CloseIcon.Position = UDim2.fromScale(0.5, 0.5)
	CloseIcon.ZIndex = 245

	local CloseBtn = New("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 2, 0, -3),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 244,
		Parent = HeaderRow,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Corner(6),
		CloseIcon,
	})
	CloseBtn.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Motion.spring(CloseBtn, { BackgroundTransparency = 0 }, 8, 1)
			Creator.Paint(CloseIcon, "ImageColor3", "Text", 8)
		end
	end)
	CloseBtn.MouseLeave:Connect(function()
		Motion.spring(CloseBtn, { BackgroundTransparency = 1 }, 6, 1)
		Creator.Paint(CloseIcon, "ImageColor3", "SubText", 6)
	end)

	NewDialog.Title = New("TextLabel", {
		Name = "Title",
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Dialog",
		RichText = true,
		TextSize = 17,
		LineHeight = 1.15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(titleOffsetX, 0),
		Size = UDim2.new(1, -(titleOffsetX + 32), 0, 22),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 244,
		Parent = HeaderRow,
		ThemeTag = { TextColor3 = "Text" },
	})

	NewDialog.Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 243,
	}, {
		Creator.Pad(20, 22, 18, 22),
		Creator.List("y", 10),
		HeaderRow,
	})

	local FooterDividerLine = New("Frame", {
		Name = "Line",
		Position = UDim2.fromOffset(1, 0),
		Size = UDim2.new(1, -2, 0, 1),
		BorderSizePixel = 0,
		ZIndex = 243,
		ThemeTag = { BackgroundColor3 = "Line" },
	})

	local FooterDivider = New("Frame", {
		Name = "FooterDivider",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 243,
	}, { FooterDividerLine })

	NewDialog.ButtonHolder = New("Frame", {
		Name = "Buttons",
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		ZIndex = 244,
	}, {
		Creator.List("x", 8, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right),
	})

	-- Concentric bottom-only rounded $Panel tray: top 12px clipped flat under FooterDivider,
	-- bottom corners match parent 12px UICorner seamlessly (11px inset 1px inside the outer rim!).
	local FooterBg = New("Frame", {
		Name = "FooterBg",
		Position = UDim2.fromOffset(1, -12),
		Size = UDim2.new(1, -2, 0, 73),
		ZIndex = 242,
		ThemeTag = { BackgroundColor3 = "Panel" },
	}, {
		Creator.Corner(11),
	})

	local FooterInner = New("Frame", {
		Name = "FooterInner",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 243,
	}, {
		Creator.Pad(13, 18, 13, 18),
		NewDialog.ButtonHolder,
	})

	local FooterTray = New("Frame", {
		Name = "FooterTray",
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = 3,
		ZIndex = 242,
	}, {
		FooterBg,
		FooterInner,
	})

	NewDialog.Root = New("Frame", {
		Name = "DialogCard",
		Size = UDim2.fromOffset(408, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		ZIndex = 241,
		Parent = NewDialog.TintFrame,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
		Creator.List("y", 0),
		NewDialog.Body,
		FooterDivider,
		FooterTray,
	})
	Creator.Depth(NewDialog.Root, { useUIShadow = true })

	local IsOpen = false
	local popOverlay = nil

	function NewDialog:Close()
		if NewDialog._Closed then
			return
		end
		NewDialog._Closed = true
		if popOverlay then
			popOverlay()
			popOverlay = nil
		end
		if IsOpen then
			IsOpen = false
			Library._ModalCount = math.max(0, (Library._ModalCount or 1) - 1)
			Library.DialogOpen = Library._ModalCount > 0
		end
		Motion.spring(NewDialog.TintFrame, { BackgroundTransparency = 1 }, 7, 1, function()
			if NewDialog.TintFrame and NewDialog.TintFrame.Parent then
				NewDialog.TintFrame:Destroy()
			end
		end)
		Motion.leave(NewDialog.Root, {
			shift = Vector2.new(0, 14),
			speed = 7.8,
			done = function()
				if NewDialog.TintFrame and NewDialog.TintFrame.Parent then
					NewDialog.TintFrame:Destroy()
				end
			end,
		})
	end

	function NewDialog:Open()
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end
		if not IsOpen then
			IsOpen = true
			Library._ModalCount = (Library._ModalCount or 0) + 1
			Library.DialogOpen = true
		end
		popOverlay = Overlay.Push(function()
			NewDialog:Close()
		end)
		Motion.spring(NewDialog.TintFrame, { BackgroundTransparency = 0.48 }, 5.5, 1)
		Motion.enter(NewDialog.Root, { shift = Vector2.new(0, 22), speed = 5.0 })
	end

	NewDialog.TintFrame.Activated:Connect(function()
		NewDialog:Close()
	end)
	CloseBtn.Activated:Connect(function()
		NewDialog:Close()
	end)

	function NewDialog:Button(Title, Callback, Variant, BtnOptions)
		NewDialog.Buttons += 1
		Title = Title or "Button"
		Callback = Callback or function() end

		local Button = require(Root.Components.Button)(NewDialog.ButtonHolder, true, Variant, BtnOptions)
		Button.Title.Text = Title
		Button.Frame.LayoutOrder = NewDialog.Buttons

		local btnList = {}
		for _, child in ipairs(NewDialog.ButtonHolder:GetChildren()) do
			if child:IsA("TextButton") then
				table.insert(btnList, child)
			end
		end
		local count = math.max(1, #btnList)
		local totalGap = (count - 1) * 8
		for _, btn in ipairs(btnList) do
			btn.Size = UDim2.new(1 / count, -math.floor(totalGap / count + 0.5), 0, 36)
		end

		Button.Frame.Activated:Connect(function()
			Library:SafeCallback(Callback)
			pcall(function()
				NewDialog:Close()
			end)
		end)

		return Button
	end

	return NewDialog
end

return Dialog

end,[10]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(10)
-- Context-aware Element row primitive:
--   - Inside a SectionCard: flat transparent Script Creator row separated by 1px $Line inset dividers
--     (zero double-boxing!) with soft inset hover wash.
--   - Inside a multi-column Row or direct Tab: crisp standalone $Raised + $Line card.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	local InSection = (Parent ~= nil and Parent.Name == "SectionCard")
	local AccentColor = Creator.ResolveColor(StyleConfig.AccentColor)
	local SurfaceColor = Creator.ResolveColor(StyleConfig.SurfaceColor)

	Element.InSection = InSection

	Element.TitleLabel = New("TextLabel", {
		Name = "_ElementTitle",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Title or "",
		RichText = true,
		TextSize = 15,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})

	Element.DescLabel = New("TextLabel", {
		Name = "_ElementDesc",
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		Text = Desc or "",
		RichText = true,
		TextSize = 14,
		LineHeight = 1.2,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local padX = InSection and 16 or 12
	local padY = InSection and 13 or 10

	Element.LabelHolder = New("Frame", {
		Name = "LabelHolder",
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(padX, 0),
		Size = UDim2.new(1, -(padX * 2), 0, 0),
		ZIndex = 4,
	}, {
		Creator.List("y", 2),
		Creator.Pad(padY, 0, padY, 0),
		Element.TitleLabel,
		Element.DescLabel,
	})

	local Children = {
		Element.LabelHolder,
	}

	local baseRole = nil
	local baseAlpha = 1

	if InSection and not SurfaceColor then
		-- Flat Script Creator row inside SectionCard: 1px inset hairline at top (toggled by Section)
		Element.Divider = New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})
		table.insert(Children, Element.Divider)

		Element.Border = Creator.Stroke("Line", 1, 1, "inner")
		table.insert(Children, Element.Border)
	else
		-- Standalone card (inside multi-column Row or direct Tab)
		baseRole = SurfaceColor == nil and "Raised" or nil
		baseAlpha = StyleConfig.BaseTransparency ~= nil and StyleConfig.BaseTransparency or 0
		Element.Border = Creator.Stroke("Line", 0, 1, "inner")
		table.insert(Children, Creator.Corner(Creator.Radius.Control))
		table.insert(Children, Element.Border)
	end

	Element.Frame = New("TextButton", {
		Name = "Element_" .. tostring(Title or "Item"),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = baseAlpha,
		BackgroundColor3 = SurfaceColor or Color3.new(1, 1, 1),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = false,
		Text = "",
		LayoutOrder = 0,
		Parent = Parent,
		ThemeTag = baseRole and { BackgroundColor3 = baseRole } or nil,
	}, Children)

	Creator.ApplyOrder(Parent, Element.Frame, StyleConfig)
	Creator.OverflowHint(Element.Frame, Element.TitleLabel)

	function Element:SetTitle(Set)
		Element.TitleLabel.Text = tostring(Set or "")
	end

	function Element:SetDesc(Set)
		local str = Set ~= nil and tostring(Set) or ""
		Element.DescLabel.Visible = str ~= ""
		Element.DescLabel.Text = str
	end

	function Element:SetTitleColor(Color)
		Creator.ApplyCustomColor(Element.TitleLabel, "TextColor3", Color, "Text")
	end

	function Element:SetDescColor(Color)
		Creator.ApplyCustomColor(Element.DescLabel, "TextColor3", Color, "SubText")
	end

	function Element:Destroy()
		if Element.Frame then
			Element.Frame:Destroy()
		end
	end

	Creator.AttachOrderMethods(Element, Element.Frame)

	Element:SetTitle(Title)
	Element:SetDesc(Desc)

	if StyleConfig.TitleColor then
		Element:SetTitleColor(StyleConfig.TitleColor)
	end
	if StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor then
		Element:SetDescColor(StyleConfig.DescriptionColor or StyleConfig.DescColor or StyleConfig.ContentColor)
	end

	-- Tactile hover & press response (calm inset wash inside SectionCard; subtle lift on standalone card)
	if Hover and not StyleConfig.UseSheen then
		local hoverColor = StyleConfig.HoverTintColor or AccentColor
		local HoverOverlay = New("Frame", {
			Name = "_HoverOverlay",
			Position = InSection and UDim2.fromOffset(5, 3) or UDim2.new(),
			Size = InSection and UDim2.new(1, -10, 1, -6) or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BackgroundColor3 = hoverColor or Color3.new(1, 1, 1),
			ZIndex = 2,
			Parent = Element.Frame,
			ThemeTag = not hoverColor and { BackgroundColor3 = "Hover" } or nil,
		}, {
			Creator.Corner(InSection and 8 or Creator.Radius.Control),
		})
		Element.HoverOverlay = HoverOverlay

		local hoverAlpha = hoverColor and 0.90 or (InSection and 0.42 or 0.35)
		local pressAlpha = hoverColor and 0.82 or (InSection and 0.22 or 0.16)
		local hovering = false

		Element.Frame.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			hovering = true
			Motion.spring(HoverOverlay, { BackgroundTransparency = hoverAlpha }, 8.5, 1)
			if not InSection then
				Creator.Paint(Element.Border, "Color", "Strong", 8)
			end
		end)

		Element.Frame.MouseLeave:Connect(function()
			hovering = false
			Motion.spring(HoverOverlay, { BackgroundTransparency = 1 }, 6.5, 1)
			if not InSection then
				Creator.Paint(Element.Border, "Color", "Line", 6.5)
			end
		end)

		Element.Frame.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HoverOverlay, { BackgroundTransparency = pressAlpha }, 11, 1)
			end
		end)

		Element.Frame.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HoverOverlay, { BackgroundTransparency = hovering and hoverAlpha or 1 }, 7, 1)
			end
		end)
	end

	return Element
end

end,[11]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(11)
-- Simple, cohesive pure-matte Toast Notifications (v2):
-- Solid opaque $Elevated surface, neutral hairline border, direct semantic icon (zero glass washes
-- or frosted boxes), clean matte action buttons, and a smooth 4px pill-rounded countdown bar.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local TONES = {
	info = { "info", "Info" },
	good = { "check-circle-2", "Success" },
	success = { "check-circle-2", "Success" },
	warn = { "alert-triangle", "Warning" },
	warning = { "alert-triangle", "Warning" },
	bad = { "x-circle", "Danger" },
	danger = { "x-circle", "Danger" },
	error = { "x-circle", "Danger" },
	accent = { "sparkles", "AccentText" },
}

local Notification = {
	Layer = nil,
	Toasts = {},
}

function Notification:Init(Stage)
	Notification.Layer = New("Frame", {
		Name = "PluentToasts",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 260,
		Parent = Stage,
	})
end

function Notification:_Restack()
	local y = -18
	for i = #Notification.Toasts, 1, -1 do
		local item = Notification.Toasts[i]
		if item and item.Root and item.Root.Parent then
			Motion.spring(item.Root, { Position = UDim2.new(1, -18, 1, y) }, 4.8, 0.85)
			local h = item.Root.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
			y -= math.max(58, math.ceil(h)) + 10
		end
	end
end

function Notification:ClearAll()
	for i = #Notification.Toasts, 1, -1 do
		local item = table.remove(Notification.Toasts, i)
		if item and item.Root and item.Root.Parent then
			pcall(function()
				item.Root:Destroy()
			end)
		end
	end
end

function Notification:New(Config)
	if not Notification.Layer then
		return nil
	end
	Config = Config or {}
	local titleText = Config.Title or "Notice"
	local contentText = Config.Content or ""
	local subText = Config.SubContent or ""
	local duration = Config.Duration
	local toneKey = string.lower(tostring(Config.Tone or "accent"))
	local tone = TONES[toneKey] or TONES.accent
	local iconName = Config.Icon or tone[1]
	local toneRole = tone[2]
	local customToneColor = Config.TitleColor and Creator.ResolveColor(Config.TitleColor) or nil

	local Toast = { Closed = false }

	local RootFrame = New("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 360, 1, -18),
		Size = UDim2.fromOffset(332, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Active = true,
		ZIndex = 261,
		Parent = Notification.Layer,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
	})
	Creator.Depth(RootFrame, { useUIShadow = true })
	Toast.Root = RootFrame

	-- Crisp direct icon on left (zero frosted square box, zero colored glass smear!)
	local ToneIcon = Icons.Image({
		Icon = iconName,
		Size = UDim2.fromOffset(18, 18),
		Colors = { customToneColor or toneRole },
	}).IconFrame
	ToneIcon.Position = UDim2.fromOffset(15, 14)
	ToneIcon.ZIndex = 263
	ToneIcon.Parent = RootFrame

	local CloseIcon = Icons.Image({
		Icon = "x",
		Size = UDim2.fromOffset(13, 13),
		Colors = { "SubText" },
	}).IconFrame
	CloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	CloseIcon.Position = UDim2.fromScale(0.5, 0.5)
	CloseIcon.ZIndex = 264

	local CloseBtn = New("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 263,
		Parent = RootFrame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Corner(6),
		CloseIcon,
	})
	CloseBtn.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Motion.spring(CloseBtn, { BackgroundTransparency = 0 }, 8, 1)
			Creator.Paint(CloseIcon, "ImageColor3", "Text", 8)
		end
	end)
	CloseBtn.MouseLeave:Connect(function()
		Motion.spring(CloseBtn, { BackgroundTransparency = 1 }, 6, 1)
		Creator.Paint(CloseIcon, "ImageColor3", "SubText", 6)
	end)

	Toast.Title = New("TextLabel", {
		Text = titleText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "Text" },
	})

	Toast.ContentLabel = New("TextLabel", {
		Text = contentText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 14,
		LineHeight = 1.22,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = contentText ~= "",
		LayoutOrder = 2,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "SubText" },
	})

	Toast.SubContentLabel = New("TextLabel", {
		Text = subText,
		RichText = true,
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 13,
		LineHeight = 1.18,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = subText ~= "",
		LayoutOrder = 3,
		ZIndex = 263,
		ThemeTag = { TextColor3 = "SubText" },
	})

	if Config.TitleColor then
		Creator.ApplyCustomColor(Toast.Title, "TextColor3", Config.TitleColor, "Text")
	end
	if Config.ContentColor then
		Creator.ApplyCustomColor(Toast.ContentLabel, "TextColor3", Config.ContentColor, "SubText")
	end
	if Config.SubContentColor then
		Creator.ApplyCustomColor(Toast.SubContentLabel, "TextColor3", Config.SubContentColor, "SubText")
	end

	local hasDuration = (duration ~= nil and duration > 0)

	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 262,
		Parent = RootFrame,
	}, {
		Creator.Pad(13, 38, hasDuration and 21 or 14, 44),
		Creator.List("y", 3),
		Toast.Title,
		Toast.ContentLabel,
		Toast.SubContentLabel,
	})

	function Toast:Close()
		if Toast.Closed then
			return
		end
		Toast.Closed = true
		local idx = table.find(Notification.Toasts, Toast)
		if idx then
			table.remove(Notification.Toasts, idx)
		end
		Motion.spring(RootFrame, { Position = UDim2.new(1, 360, 1, RootFrame.Position.Y.Offset) }, 5.8, 1, function()
			if RootFrame and RootFrame.Parent then
				RootFrame:Destroy()
			end
		end)
		Notification:_Restack()
	end

	-- Optional clean matte action buttons
	local actionList = {}
	if type(Config.Actions) == "table" and #Config.Actions > 0 then
		actionList = Config.Actions
	elseif Config.Action then
		actionList = { Config.Action }
	end

	if #actionList > 0 then
		local actRow = New("Frame", {
			Name = "ToastActions",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 4,
			ZIndex = 263,
			Parent = Body,
		}, {
			Creator.Pad(7, 0, 0, 0),
			Creator.List("x", 7, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left),
		})

		for idx, actCfg in ipairs(actionList) do
			local actLabel = actCfg[1] or actCfg.Title or actCfg.Label or "Action"
			local actFn = actCfg[2] or actCfg.Callback
			local actVariant = actCfg.Variant
			local customCol = Creator.ResolveColor(actCfg.Color)
			local semRole = (actVariant == "Primary" or actVariant == "Accent") and "Accent"
				or (actVariant == "Success" and "Success")
				or (actVariant == "Danger" and "Danger")
				or (actVariant == "Warning" and "Warning")
				or nil
			local isSolid = actCfg.Solid == true or (semRole == "Accent") or (customCol ~= nil)

			local actStroke = (not isSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil
			local actIcon = nil
			if actCfg.Icon then
				local io = Icons.Image({ Icon = actCfg.Icon, Size = UDim2.fromOffset(13, 13), Colors = {} })
				if io and io.IconFrame and io.IconFrame.Image ~= "" then
					actIcon = io.IconFrame
					actIcon.LayoutOrder = 1
					actIcon.ZIndex = 266
				elseif io and io.IconFrame then
					io.IconFrame:Destroy()
				end
			end

			local lbl = New("TextLabel", {
				Text = tostring(actLabel),
				FontFace = Creator.Font(isSolid and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
				TextSize = 13,
				Size = UDim2.new(),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				ZIndex = 266,
			})

			local faceChildren = {
				Creator.Corner(7),
				Creator.Pad(0, 13, 0, 13),
				Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
				lbl,
			}
			if actStroke then
				table.insert(faceChildren, actStroke)
			end
			if actIcon then
				table.insert(faceChildren, actIcon)
			end

			local actFace = New("Frame", {
				Name = "Face",
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.new(),
				ZIndex = 264,
			}, faceChildren)

			local actBtn = New("TextButton", {
				Name = "ToastAct_" .. tostring(idx),
				Size = UDim2.fromOffset(0, 30),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = "",
				LayoutOrder = idx,
				ZIndex = 264,
				Parent = actRow,
			}, { actFace })

			local function resolveActColors(t)
				t = t or Creator.GetTheme()
				if isSolid then
					local base = customCol or (semRole and t[semRole]) or t.Accent
					local fill, ink = Creator.SolidTone(base, semRole == "Accent" and customCol == nil)
					local high = fill:Lerp(Color3.new(1, 1, 1), 0.14)
					return fill, high, ink
				elseif semRole then
					return t.Raised, t.Hover, t[semRole] or t.Text
				else
					return t.Raised, t.Hover, t.Text
				end
			end

			local actSheen = Creator.Sheen(actFace, function(t)
				local rest = resolveActColors(t)
				return rest
			end, function(t)
				local _, high = resolveActColors(t)
				return high
			end)

			local hoveringAct = false
			local function paintActChrome(t, animate)
				t = t or Creator.GetTheme()
				local _, _, ink = resolveActColors(t)
				lbl.TextColor3 = ink
				if actIcon then
					actIcon.ImageColor3 = ink
				end
				if actStroke then
					local targetRim = hoveringAct and t.Strong or t.Line
					if animate and not Creator.IsReducedMotion() then
						Motion.spring(actStroke, { Color = targetRim }, 8, 1)
					else
						actStroke.Color = targetRim
					end
				end
			end

			Creator.Watch(actBtn, function(t)
				paintActChrome(t, false)
			end)

			actBtn.MouseEnter:Connect(function()
				if Creator.CanHover() then
					hoveringAct = true
					actSheen.hover(true)
					paintActChrome(nil, true)
				end
			end)
			actBtn.MouseLeave:Connect(function()
				hoveringAct = false
				actSheen.hover(false)
				Motion.spring(actFace, { Position = UDim2.new() }, 6.5, 0.72)
				paintActChrome(nil, true)
			end)
			actBtn.InputBegan:Connect(function(input)
				if Overlay.IsPress(input) then
					actSheen.press(input.Position.X)
					Motion.spring(actFace, { Position = UDim2.fromOffset(0, 1) }, 14, 1)
				end
			end)
			actBtn.InputEnded:Connect(function(input)
				if Overlay.IsPress(input) then
					Motion.spring(actFace, { Position = UDim2.new() }, 6.5, 0.68)
				end
			end)
			actBtn.Activated:Connect(function()
				if actCfg.KeepOpen ~= true then
					Toast:Close()
				end
				if actFn then
					require(Root):SafeCallback(actFn)
				end
			end)
		end
	end

	CloseBtn.Activated:Connect(function()
		Toast:Close()
	end)

	-- Clean 4px solid matte pill-rounded countdown bar (zero sharp corners, zero gloss!)
	if hasDuration then
		local rail = New("Frame", {
			Name = "CountdownRail",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 14, 1, -10),
			Size = UDim2.new(1, -28, 0, 4),
			ClipsDescendants = true,
			ZIndex = 262,
			Parent = RootFrame,
			ThemeTag = { BackgroundColor3 = "Recessed" },
		}, {
			Creator.Round(),
		})

		local fill = New("Frame", {
			Name = "CountdownFill",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = customToneColor or Color3.new(1, 1, 1),
			BackgroundTransparency = 0,
			ZIndex = 263,
			Parent = rail,
			ThemeTag = not customToneColor and { BackgroundColor3 = toneRole } or nil,
		}, {
			Creator.Round(),
		})

		local hovering = false
		local remaining = duration
		RootFrame.MouseEnter:Connect(function()
			hovering = true
		end)
		RootFrame.MouseLeave:Connect(function()
			hovering = false
		end)

		local stopLoop
		stopLoop = Motion.loop(RootFrame, function(dt)
			if Toast.Closed then
				if stopLoop then
					stopLoop()
				end
				return
			end
			if hovering then
				return
			end
			remaining -= dt
			fill.Size = UDim2.fromScale(math.clamp(remaining / duration, 0, 1), 1)
			if remaining <= 0 then
				if stopLoop then
					stopLoop()
				end
				Toast:Close()
			end
		end)
	end

	-- Tap anywhere on toast (when no action buttons) to dismiss quickly
	if #actionList == 0 then
		RootFrame.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Toast:Close()
			end
		end)
	end

	table.insert(Notification.Toasts, Toast)
	RootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Notification:_Restack()
	end)

	if #Notification.Toasts > 4 then
		local oldest = Notification.Toasts[1]
		if oldest then
			oldest:Close()
		end
	end

	task.defer(function()
		Notification:_Restack()
	end)

	return Toast
end

return Notification

end,[12]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(12)
-- Multi-column responsive horizontal Row container with equalized sibling heights,
-- seamless SectionCard integration (padded slot + 1px divider), dynamic weights & ordering.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, ScrollFrame, Config, InheritedAccent)
	Config = Config or {}
	local Gap = Config.Gap or 8
	local Weights = Config.Weights
	local RowAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.Color) or InheritedAccent
	local InSection = (Parent ~= nil and Parent.Name == "SectionCard")

	local RowLayout = Creator.List("x", Gap, Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left)

	local InnerRow = New("Frame", {
		Name = "RowInner",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		RowLayout,
	})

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
			Name = "PadWrap",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(12, 16, 12, 16),
			InnerRow,
		})

		RootFrame = New("Frame", {
			Name = "Row",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Divider,
			PadWrap,
		})
	else
		InnerRow.Name = "Row"
		InnerRow.LayoutOrder = 0
		InnerRow.Parent = Parent
		RootFrame = InnerRow
	end

	Creator.ApplyOrder(Parent, RootFrame, Config)

	local syncingHeights = false
	local watched = setmetatable({}, { __mode = "k" })

	local function getNaturalContentNode(child)
		local face = child:FindFirstChild("Face")
		if face and face:IsA("GuiObject") then
			local faceLabel = face:FindFirstChild("LabelHolder")
			if faceLabel and faceLabel:IsA("GuiObject") then
				return faceLabel, face
			end
			return face, face
		end
		local label = child:FindFirstChild("LabelHolder")
		if label and label:IsA("GuiObject") then
			return label, nil
		end
		local body = child:FindFirstChild("Body")
		if body and body:IsA("GuiObject") then
			return body, nil
		end
		return nil, nil
	end

	local function getExtraDepth(child, face)
		if not face then
			return 0
		end
		local pad = child:FindFirstChildOfClass("UIPadding")
		return (pad and pad.PaddingBottom.Offset) or 0
	end

	local function setMinHeight(inst, minH)
		local c = inst:FindFirstChild("_RowHeightSync")
		if minH <= 0 then
			if c then
				c:Destroy()
			end
			return
		end
		if not c then
			c = New("UISizeConstraint", { Name = "_RowHeightSync", Parent = inst })
		end
		if c.MinSize.Y ~= minH then
			c.MinSize = Vector2.new(0, minH)
		end
	end

	local function setVerticalOffset(node, offsetY)
		if not node then
			return
		end
		local pos = node.Position
		if pos.Y.Scale ~= 0 or pos.Y.Offset ~= offsetY then
			node.Position = UDim2.new(pos.X.Scale, pos.X.Offset, 0, offsetY)
		end
	end

	local function measureNaturalHeight(child, scale)
		local contentNode, face = getNaturalContentNode(child)
		local extra = getExtraDepth(child, face)
		if contentNode and contentNode.AbsoluteSize.Y > 0 then
			local contentH = math.round(contentNode.AbsoluteSize.Y / scale)
			return contentH + extra, contentH, contentNode, face, extra
		end
		local raw = math.round(child.AbsoluteSize.Y / scale)
		return raw, math.max(0, raw - extra), contentNode, face, extra
	end

	local function SyncHeights()
		if syncingHeights then
			return
		end
		local Items = Creator.GetOrderedChildren(InnerRow)
		if #Items == 0 then
			return
		end
		syncingHeights = true
		if #Items == 1 then
			local only = Items[1]
			local contentNode, face = getNaturalContentNode(only)
			setMinHeight(only, 0)
			if face then
				setMinHeight(face, 0)
			end
			if contentNode and contentNode ~= face then
				setVerticalOffset(contentNode, 0)
			end
			syncingHeights = false
			return
		end

		local scale = math.max(Creator.Scale, 0.25)
		local measured = {}
		local naturalMax = 0
		for i, child in ipairs(Items) do
			local totalH, contentH, contentNode, face, extra = measureNaturalHeight(child, scale)
			measured[i] = {
				child = child,
				totalH = totalH,
				contentH = contentH,
				contentNode = contentNode,
				face = face,
				extra = extra,
			}
			if totalH > naturalMax then
				naturalMax = totalH
			end
		end

		if naturalMax > 0 then
			for _, info in ipairs(measured) do
				setMinHeight(info.child, naturalMax)
				if info.face then
					local faceTarget = math.max(0, naturalMax - info.extra)
					setMinHeight(info.face, faceTarget)
					if info.contentNode and info.contentNode ~= info.face then
						local offsetY = math.max(0, math.floor((faceTarget - info.contentH) * 0.5))
						setVerticalOffset(info.contentNode, offsetY)
					end
				elseif info.contentNode then
					local offsetY = math.max(0, math.floor((naturalMax - info.contentH) * 0.5))
					setVerticalOffset(info.contentNode, offsetY)
				end
			end
		end
		syncingHeights = false
	end

	local heightQueued = false
	local function ScheduleHeightSync()
		if not heightQueued then
			heightQueued = true
			task.defer(function()
				heightQueued = false
				if InnerRow and InnerRow.Parent then
					SyncHeights()
				end
			end)
		end
	end

	local function Reflow()
		local Items = Creator.GetOrderedChildren(InnerRow)
		local Count = #Items
		if Count == 0 then
			return
		end

		local TotalGap = (Count - 1) * Gap
		local WeightSum = 0
		if type(Weights) == "table" and #Weights >= Count then
			for i = 1, Count do
				WeightSum += (tonumber(Weights[i]) or 1)
			end
		end

		for i, Child in ipairs(Items) do
			local Ratio = WeightSum > 0 and ((tonumber(Weights[i]) or 1) / WeightSum) or (1 / Count)
			local OffsetAdjust = -math.floor(TotalGap * Ratio + 0.5)
			Child.Size = UDim2.new(Ratio, OffsetAdjust, 0, 0)
			if not watched[Child] then
				watched[Child] = true
				Child:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				local contentNode, face = getNaturalContentNode(Child)
				if face and face ~= Child then
					face:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				end
				if contentNode and contentNode ~= Child and contentNode ~= face then
					contentNode:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleHeightSync)
				end
			end
		end
		ScheduleHeightSync()
	end

	InnerRow.ChildAdded:Connect(function()
		task.defer(Reflow)
	end)
	InnerRow.ChildRemoved:Connect(function()
		task.defer(Reflow)
	end)

	local Row = {
		Type = "Row",
		Root = RootFrame,
		Container = InnerRow,
		ScrollFrame = ScrollFrame,
		AccentColor = RowAccent,
		Reflow = Reflow,
	}

	function Row:Destroy()
		RootFrame:Destroy()
	end

	Creator.AttachOrderMethods(Row, RootFrame)
	return Row
end

end,[13]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(13)
-- Grouped Section card (pure matte Pluent v2):
--   - Non-collapsible: crisp SemiBold heading above a solid opaque $Panel container.
--   - Collapsible: clean single-card matte accordion (no vertical bar), subtle solid-matte accent
--     tint when collapsed that smoothly relaxes to calm $Panel when expanded, direct icon, and spring chevron.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Title, Parent, Justify, Config)
	Config = Config or {}
	local Section = {}

	local JustifyMap = {
		Left = Enum.TextXAlignment.Left,
		Center = Enum.TextXAlignment.Center,
		Right = Enum.TextXAlignment.Right,
	}
	Justify = JustifyMap[Justify] or Enum.TextXAlignment.Left

	local AccentColor = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.ThemeColor or Config.Color)
	local ExplicitTitleColor = Creator.ResolveColor(Config.TitleColor)
	local IconName = Config.Icon
	local SubtitleText = Config.Description or Config.Subtitle
	local IsCollapsible = Config.Collapsible == true
	local StartOpen = Config.DefaultOpen ~= false

	Section.AccentColor = AccentColor

	-- Keep Name = "SectionCard" so every child Element detects InSection!
	local CardLayout = Creator.List("y", 0)
	local CardStroke = Creator.Stroke("Line", 0, 1, "inner")

	local CardFrame = New("Frame", {
		Name = "SectionCard",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = IsCollapsible and 1 or 0,
		ClipsDescendants = false,
		LayoutOrder = IsCollapsible and 1 or 2,
		ThemeTag = (not IsCollapsible) and { BackgroundColor3 = "Panel" } or nil,
	}, IsCollapsible and {
		CardLayout,
	} or {
		Creator.Corner(Creator.Radius.Card),
		CardStroke,
		CardLayout,
	})

	-- Automatic hairline dividers between flat rows inside SectionCard
	local syncQueued = false
	local watchedChildren = setmetatable({}, { __mode = "k" })

	local function isButtonRow(child)
		if string.sub(child.Name, 1, 10) == "ButtonRow_" then
			return true
		end
		if child.Name == "Row" then
			local padWrap = child:FindFirstChild("PadWrap")
			local inner = padWrap and padWrap:FindFirstChild("RowInner")
			if inner then
				local count = 0
				for _, item in ipairs(inner:GetChildren()) do
					if item:IsA("GuiObject") and item.Visible then
						count += 1
						if string.sub(item.Name, 1, 7) ~= "Button_" then
							return false
						end
					end
				end
				return count > 0
			end
		end
		return false
	end

	local function syncDividers()
		syncQueued = false
		if not CardFrame or not CardFrame.Parent then
			return
		end
		local visibleRows = {}
		local boxedFlags = {}
		for _, child in ipairs(CardFrame:GetChildren()) do
			if child:IsA("GuiObject") and child.Visible and child.LayoutOrder >= 0 and not string.match(child.Name, "^_") then
				table.insert(visibleRows, child)
			end
		end
		table.sort(visibleRows, function(a, b)
			if a.LayoutOrder ~= b.LayoutOrder then
				return a.LayoutOrder < b.LayoutOrder
			end
			return a.Name < b.Name
		end)
		for idx, child in ipairs(visibleRows) do
			boxedFlags[idx] = isButtonRow(child)
		end
		local total = #visibleRows
		for idx, child in ipairs(visibleRows) do
			local boxed = boxedFlags[idx]
			local prevBoxed = idx > 1 and boxedFlags[idx - 1] or false
			local nextBoxed = idx < total and boxedFlags[idx + 1] or false

			local div = child:FindFirstChild("_RowDivider")
			if div then
				div.Visible = (idx > 1) and (not boxed) and (not prevBoxed)
			end

			if boxed then
				local padWrap = child:FindFirstChild("BtnPad") or child:FindFirstChild("PadWrap")
				local pad = padWrap and padWrap:FindFirstChildOfClass("UIPadding")
				if pad then
					pad.PaddingTop = UDim.new(0, prevBoxed and 4 or (idx == 1 and 12 or 10))
					pad.PaddingBottom = UDim.new(0, nextBoxed and 4 or (idx == total and 12 or 10))
				end
			end
		end
	end

	local function scheduleSync()
		if not syncQueued then
			syncQueued = true
			task.defer(syncDividers)
		end
	end

	local function watchChild(child)
		if not child:IsA("GuiObject") or watchedChildren[child] then
			return
		end
		watchedChildren[child] = true
		child:GetPropertyChangedSignal("LayoutOrder"):Connect(scheduleSync)
		child:GetPropertyChangedSignal("Visible"):Connect(scheduleSync)
		if child.Name == "Row" then
			local pw = child:FindFirstChild("PadWrap")
			local inner = pw and pw:FindFirstChild("RowInner")
			if inner then
				inner.ChildAdded:Connect(scheduleSync)
				inner.ChildRemoved:Connect(scheduleSync)
			end
		end
		scheduleSync()
	end

	CardFrame.ChildAdded:Connect(watchChild)
	CardFrame.ChildRemoved:Connect(scheduleSync)

	Section.Layout = CardLayout
	Section.Container = CardFrame

	local AccordionShell = nil
	local HeaderIconImg = nil
	local ChevronImg = nil
	local HeaderHover = nil
	local hoveringHeader = false
	local isOpenState = StartOpen

	local function paintSectionChrome(t, animate)
		t = t or Creator.GetTheme()
		local strokeTarget
		if IsCollapsible and AccentColor then
			if not isOpenState then
				local mix = hoveringHeader and (t.Dark and 0.44 or 0.36) or (t.Dark and 0.30 or 0.24)
				strokeTarget = t.Line:Lerp(AccentColor, mix)
			else
				local mix = hoveringHeader and (t.Dark and 0.32 or 0.26) or (t.Dark and 0.16 or 0.14)
				strokeTarget = t.Line:Lerp(AccentColor, mix)
			end
		else
			strokeTarget = hoveringHeader and t.Strong or t.Line
		end

		if animate and not Creator.IsReducedMotion() then
			Motion.spring(CardStroke, { Color = strokeTarget, Transparency = 0 }, 7.5, 1)
		else
			Motion.set(CardStroke, { Color = strokeTarget, Transparency = 0 })
		end

		-- Subtle uniform solid-matte accent tint when collapsed; relaxes cleanly to $Panel when open!
		if AccordionShell then
			local bgTarget = t.Panel
			if AccentColor then
				if not isOpenState then
					bgTarget = t.Panel:Lerp(AccentColor, hoveringHeader and (t.Dark and 0.17 or 0.13) or (t.Dark and 0.11 or 0.08))
				else
					bgTarget = t.Panel
				end
			end
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(AccordionShell, { BackgroundColor3 = bgTarget }, 6.5, 1)
			else
				Motion.set(AccordionShell, { BackgroundColor3 = bgTarget })
			end
		end

		if HeaderIconImg then
			local iconCol = AccentColor or (hoveringHeader and t.Text or t.SubText)
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(HeaderIconImg, { ImageColor3 = iconCol }, 8, 1)
			else
				HeaderIconImg.ImageColor3 = iconCol
			end
		end

		if ChevronImg then
			local chevCol
			if hoveringHeader then
				chevCol = t.Text
			elseif AccentColor and not isOpenState then
				chevCol = t.SubText:Lerp(AccentColor, t.Dark and 0.45 or 0.35)
			else
				chevCol = t.SubText
			end
			if animate and not Creator.IsReducedMotion() then
				Motion.spring(ChevronImg, { ImageColor3 = chevCol }, 8, 1)
			else
				ChevronImg.ImageColor3 = chevCol
			end
		end
	end

	if IsCollapsible then
		local hasSub = (SubtitleText ~= nil and SubtitleText ~= "")
		local headerH = hasSub and 52 or 42

		local HeaderWrap = New("Frame", {
			Name = "AccordionHeader",
			Size = UDim2.new(1, 0, 0, headerH),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 3,
		})

		HeaderHover = New("Frame", {
			Name = "HeaderHover",
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = HeaderWrap,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, {
			Creator.Corner(8),
		})

		local leftInset = 15
		if IconName then
			local io = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(16, 16),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				HeaderIconImg = io.IconFrame
				HeaderIconImg.AnchorPoint = Vector2.new(0, 0.5)
				HeaderIconImg.Position = UDim2.new(0, 14, 0.5, 0)
				HeaderIconImg.ZIndex = 5
				HeaderIconImg.Parent = HeaderWrap
				leftInset = 38
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		Section.TitleLabel = New("TextLabel", {
			Name = "Title",
			RichText = true,
			Text = Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Justify,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 5,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, "Text")
		end

		local textStackChildren = {
			Creator.List("y", 1, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
			Section.TitleLabel,
		}
		if hasSub then
			Section.SubLabel = New("TextLabel", {
				Name = "Subtitle",
				RichText = true,
				Text = tostring(SubtitleText),
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				TextSize = 13,
				TextTruncate = Creator.TruncateMode,
				TextXAlignment = Justify,
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				ZIndex = 5,
				ThemeTag = { TextColor3 = "SubText" },
			})
			table.insert(textStackChildren, Section.SubLabel)
		end

		New("Frame", {
			Name = "TitleStack",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, leftInset, 0.5, 0),
			Size = UDim2.new(1, -(leftInset + 40), 1, -8),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = HeaderWrap,
		}, textStackChildren)

		ChevronImg = Icons.Image({
			Icon = "chevron-down",
			Size = UDim2.fromOffset(15, 15),
			Colors = {},
		}).IconFrame
		ChevronImg.AnchorPoint = Vector2.new(0.5, 0.5)
		ChevronImg.Position = UDim2.fromScale(0.5, 0.5)
		ChevronImg.ZIndex = 6

		-- Plain rotation socket (never rotate directly inside a UIListLayout)
		New("Frame", {
			Name = "ChevronSocket",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = HeaderWrap,
		}, { ChevronImg })

		local hitBtn = New("TextButton", {
			Name = "HeaderHit",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 7,
			Parent = HeaderWrap,
		})

		local HeaderDividerLine = New("Frame", {
			Name = "Line",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			BackgroundTransparency = StartOpen and 0 or 1,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local HeaderDividerSlot = New("Frame", {
			Name = "_HeaderDivider",
			Size = UDim2.new(1, 0, 0, StartOpen and 1 or 0),
			BackgroundTransparency = 1,
			Visible = StartOpen,
			LayoutOrder = 2,
			ZIndex = 3,
		}, { HeaderDividerLine })

		local Expander = Creator.Expander({
			LayoutOrder = 3,
			Gap = 0,
			Pad = { 0, 0, 2, 0 },
		})
		CardFrame.Parent = Expander.Body

		AccordionShell = New("Frame", {
			Name = "AccordionCard",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ClipsDescendants = false,
			LayoutOrder = 1,
		}, {
			Creator.Corner(Creator.Radius.Card),
			CardStroke,
			Creator.List("y", 0),
			HeaderWrap,
			HeaderDividerSlot,
			Expander.Root,
		})

		local function syncOpen(open, instant)
			isOpenState = not not open
			Expander:SetOpen(isOpenState, instant)
			if isOpenState then
				HeaderDividerSlot.Visible = true
				HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 1)
			end
			if instant or Creator.IsReducedMotion() then
				ChevronImg.Rotation = isOpenState and 0 or -90
				HeaderDividerLine.BackgroundTransparency = isOpenState and 0 or 1
				if not isOpenState then
					HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 0)
					HeaderDividerSlot.Visible = false
				end
			else
				Motion.spring(ChevronImg, { Rotation = isOpenState and 0 or -90 }, 6.5, 0.78)
				Motion.spring(HeaderDividerLine, { BackgroundTransparency = isOpenState and 0 or 1 }, 8, 1, function()
					if not isOpenState and HeaderDividerSlot and HeaderDividerSlot.Parent then
						HeaderDividerSlot.Size = UDim2.new(1, 0, 0, 0)
						HeaderDividerSlot.Visible = false
					end
				end)
			end
			paintSectionChrome(nil, not instant)
		end

		hitBtn.MouseEnter:Connect(function()
			if Creator.CanHover() then
				hoveringHeader = true
				if isOpenState or not AccentColor then
					Motion.spring(HeaderHover, { BackgroundTransparency = 0.52 }, 8.5, 1)
				end
				paintSectionChrome(nil, true)
			end
		end)
		hitBtn.MouseLeave:Connect(function()
			hoveringHeader = false
			Motion.spring(HeaderHover, { BackgroundTransparency = 1 }, 6.5, 1)
			paintSectionChrome(nil, true)
		end)
		hitBtn.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Motion.spring(HeaderHover, { BackgroundTransparency = 0.30 }, 12, 1)
			end
		end)
		hitBtn.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				local hoverAlpha = (hoveringHeader and (isOpenState or not AccentColor)) and 0.52 or 1
				Motion.spring(HeaderHover, { BackgroundTransparency = hoverAlpha }, 7, 1)
			end
		end)
		hitBtn.Activated:Connect(function()
			syncOpen(not Expander.Open, false)
		end)

		function Section:SetOpen(open, instant)
			syncOpen(open, instant)
		end

		Section.Root = New("Frame", {
			Name = "Section_" .. tostring(Title or "Group"),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Creator.Pad(3, 0, 2, 0),
			Creator.List("y", 0),
			AccordionShell,
		})

		Creator.Watch(AccordionShell, function(t)
			paintSectionChrome(t, false)
		end)

		task.defer(function()
			syncOpen(StartOpen, true)
		end)
	else
		local TitleRow = New("Frame", {
			Name = "SectionHeader",
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
		})

		local titleInset = 3
		if IconName then
			local io = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(14, 14),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				HeaderIconImg = io.IconFrame
				HeaderIconImg.AnchorPoint = Vector2.new(0, 0.5)
				HeaderIconImg.Position = UDim2.new(0, 3, 0.5, 0)
				HeaderIconImg.ZIndex = 3
				HeaderIconImg.Parent = TitleRow
				titleInset = 22
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		Section.TitleLabel = New("TextLabel", {
			Name = "Title",
			RichText = true,
			Text = Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Justify,
			TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(titleInset, 0),
			Size = UDim2.new(1, -titleInset - 4, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = TitleRow,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "SubText" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, "SubText")
		end

		Section.Root = New("Frame", {
			Name = "Section_" .. tostring(Title or "Group"),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 0,
			Parent = Parent,
		}, {
			Creator.Pad(4, 0, 2, 0),
			Creator.List("y", 8),
			TitleRow,
			CardFrame,
		})

		Creator.Watch(CardFrame, function(t)
			paintSectionChrome(t, false)
		end)

		function Section:SetOpen()
		end
	end

	Creator.ApplyOrder(Parent, Section.Root, Config)

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = tostring(NewTitle or "")
	end

	function Section:SetTitleColor(Color)
		ExplicitTitleColor = Creator.ResolveColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", ExplicitTitleColor, IsCollapsible and "Text" or "SubText")
	end

	function Section:SetAccent(Color)
		AccentColor = Creator.ResolveColor(Color)
		Section.AccentColor = AccentColor
		paintSectionChrome(nil, true)
	end

	function Section:Destroy()
		if Section.Root then
			Section.Root:Destroy()
		end
	end

	Creator.AttachOrderMethods(Section, Section.Root)
	return Section
end

end,[14]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(14)
-- Navigation Tabs & SubTabs with gliding spring active pills, hover label nudge, collapsible
-- icon dock + floating tooltips, Script Creator segmented SubTabs, rolling Canvas header,
-- anti-blur temporary-CanvasGroup page transitions, and 4px safety padding on every ScrollingFrame.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local TabModule = {
	Window = nil,
	Tabs = {},
	Containers = {},
	SelectedTab = 0,
	TabCount = 0,
	SwitchToken = 0,
}

local function InitialOf(Name)
	if type(Name) ~= "string" or Name == "" then
		return "?"
	end
	local ok, afterFirst = pcall(utf8.offset, Name, 2)
	local first = (ok and afterFirst) and string.sub(Name, 1, afterFirst - 1) or string.sub(Name, 1, 1)
	return string.upper(first)
end

-- Preserves exact custom colors when selected, boosts vibrancy on hover without white wash-out,
-- and animates smoothly via Creator.Paint springs.
local function ApplyLabelGlow(Label, IconFrame, InitialLabel, CustomTitleColor, CustomIconColor, State, Instant, Options)
	Options = Options or {}
	local AlwaysColorIcon = Options.AlwaysColorIcon == true
	local InactiveIconColor = Options.InactiveIconColor
	local ActiveIconColor = Options.ActiveIconColor

	if Label then
		if CustomTitleColor then
			local targetColor, targetTrans
			if State == "selected" then
				targetColor, targetTrans = CustomTitleColor, 0
			elseif State == "hover" then
				targetColor, targetTrans = Creator.BoostColor(CustomTitleColor, 1.10, 1.14), 0
			else
				targetColor, targetTrans = Creator.BoostColor(CustomTitleColor, 0.90, 0.80), 0.16
			end
			if Creator.Registry[Label] then
				Creator.Registry[Label].Properties.TextColor3 = nil
			end
			if Instant or Creator.IsReducedMotion() then
				Motion.set(Label, { TextColor3 = targetColor, TextTransparency = targetTrans })
			else
				Motion.spring(Label, { TextColor3 = targetColor, TextTransparency = targetTrans }, 7.5, 1)
			end
		else
			local tag = (State == "selected" or State == "hover") and "Text" or "SubText"
			Creator.Paint(Label, "TextColor3", tag, 7.5, Instant)
			if Instant then
				Label.TextTransparency = 0
			else
				Motion.spring(Label, { TextTransparency = 0 }, 7.5, 1)
			end
		end
	end

	if InitialLabel then
		if CustomTitleColor then
			local targetColor = State == "selected" and CustomTitleColor
				or (State == "hover" and Creator.BoostColor(CustomTitleColor, 1.10, 1.14) or Creator.BoostColor(CustomTitleColor, 0.90, 0.80))
			if Creator.Registry[InitialLabel] then
				Creator.Registry[InitialLabel].Properties.TextColor3 = nil
			end
			Motion.spring(InitialLabel, { TextColor3 = targetColor, TextTransparency = State == "idle" and 0.16 or 0 }, 7.5, 1)
		else
			local tag = State == "selected" and "AccentText" or (State == "hover" and "Text" or "SubText")
			Creator.Paint(InitialLabel, "TextColor3", tag, 7.5, Instant)
		end
	end

	if IconFrame then
		local resolvedIcon = CustomIconColor
		if State == "selected" and ActiveIconColor then
			resolvedIcon = ActiveIconColor
		elseif State == "idle" and InactiveIconColor then
			resolvedIcon = InactiveIconColor
		end

		if resolvedIcon then
			local targetColor, targetTrans
			if State == "selected" then
				targetColor, targetTrans = resolvedIcon, 0
			elseif State == "hover" then
				targetColor, targetTrans = Creator.BoostColor(resolvedIcon, 1.10, 1.14), 0
			else
				targetColor = InactiveIconColor and resolvedIcon or Creator.BoostColor(resolvedIcon, 0.90, 0.82)
				targetTrans = InactiveIconColor and 0 or 0.18
			end
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = nil
			end
			if Instant or Creator.IsReducedMotion() then
				Motion.set(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans })
			else
				Motion.spring(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, 7.5, 1)
			end
		elseif AlwaysColorIcon then
			local accent = Creator.GetThemeProperty("AccentText")
			local targetColor = State == "selected" and accent
				or (State == "hover" and Creator.BoostColor(accent, 1.08, 1.14) or Creator.BoostColor(accent, 0.90, 0.84))
			local targetTrans = State == "idle" and 0.22 or 0
			Creator.OverrideTag(IconFrame, { ImageColor3 = "AccentText" })
			if Instant or Creator.IsReducedMotion() then
				Motion.set(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans })
			else
				Motion.spring(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, 7.5, 1)
			end
		else
			local tag = State == "selected" and "AccentText" or (State == "hover" and "Text" or "SubText")
			Creator.Paint(IconFrame, "ImageColor3", tag, 7.5, Instant)
			if Instant then
				IconFrame.ImageTransparency = 0
			else
				Motion.spring(IconFrame, { ImageTransparency = 0 }, 7.5, 1)
			end
		end
	end
end

function TabModule:Init(Window)
	TabModule.Window = Window
	TabModule.Tabs = {}
	TabModule.Containers = {}
	TabModule.SelectedTab = 0
	TabModule.TabCount = 0
	TabModule.SwitchToken = 0

	if Window.TabPosition == "Top" and Window.TopTabListLayout then
		Creator.AddSignal(Window.TopTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			TabModule:_UpdateTopTabPill(true)
		end)
		Creator.AddSignal(Window.TabHolder:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateTopTabPill(true)
		end)
	elseif Window.TabListFrame then
		Creator.AddSignal(Window.TabListFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			TabModule:_UpdateSidebarPill(true)
		end)
	end

	return TabModule
end

function TabModule:_UpdateTopTabPill(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition ~= "Top" then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.TopTabButtonHolder or not Window.TopTabPill then
		return
	end

	local btn = SelectedTab.Frame
	local scale = math.max(Creator.Scale, 0.25)
	local relX = (btn.AbsolutePosition.X - Window.TopTabButtonHolder.AbsolutePosition.X) / scale
	local width = btn.AbsoluteSize.X / scale
	if width <= 0 then
		return
	end

	Window.TopTabPill:MoveTo(relX, 4, width, 32, Instant)
end

function TabModule:_UpdateSidebarPill(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" or not Window.SidebarActivePill then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.TabListFrame then
		Window.SidebarActivePill.Visible = false
		return
	end

	local tabFrame = SelectedTab.Frame
	local scale = math.max(Creator.Scale, 0.25)
	local relY = (tabFrame.AbsolutePosition.Y - Window.TabListFrame.AbsolutePosition.Y) / scale
	local tabH = tabFrame.AbsoluteSize.Y / scale
	if tabH <= 0 then
		return
	end

	local wasHidden = not Window.SidebarActivePill.Visible
	Window.SidebarActivePill.Visible = true
	local goal = {
		Position = UDim2.fromOffset(0, math.round(relY)),
		Size = UDim2.new(1, 0, 0, math.round(tabH)),
		BackgroundTransparency = 0,
	}
	if Instant or wasHidden or Creator.IsReducedMotion() then
		Motion.set(Window.SidebarActivePill, goal)
	else
		Motion.spring(Window.SidebarActivePill, goal, 5.4, 0.84)
	end
end

function TabModule:SetSidebarCollapsed(Collapsed)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" then
		return
	end
	for _, Tab in ipairs(TabModule.Tabs) do
		if Tab._ApplyCollapsedState then
			Tab:_ApplyCollapsedState(Collapsed)
		end
	end
	task.defer(function()
		TabModule:_UpdateSidebarPill(true)
	end)
end

function TabModule:New(Title, Icon, Parent, TabConfig)
	TabConfig = TabConfig or {}
	local Library = require(Root)
	local Window = TabModule.Window
	local Elements = Library.Elements

	TabModule.TabCount += 1
	local TabIndex = TabModule.TabCount

	local IsTopMode = Window.TabPosition == "Top"
	local IsIconOnly = (not IsTopMode) and (Window.SidebarCollapsed or Window.TabStyle == "Icons")

	local ResolvedTitleColor = Creator.ResolveColor(TabConfig.TitleColor)
	local ResolvedIconColor = Creator.ResolveColor(TabConfig.IconColor)
		or (TabConfig.IconColor ~= false and ResolvedTitleColor or nil)

	local Tab = {
		Selected = false,
		Index = TabIndex,
		Name = Title,
		IconName = Icon,
		Type = "Tab",
		CustomTitleColor = ResolvedTitleColor,
		CustomIconColor = ResolvedIconColor,
		InactiveIconColor = Creator.ResolveColor(TabConfig.InactiveIconColor),
		ActiveIconColor = Creator.ResolveColor(TabConfig.ActiveIconColor),
		AlwaysColorIcon = (TabConfig.AlwaysColorIcon ~= nil) and (TabConfig.AlwaysColorIcon == true) or (Window.ColoredTabIcons == true),
		CustomHeaderColor = Creator.ResolveColor(TabConfig.HeaderColor or TabConfig.TitleColor),
		SubTabs = {},
		SubTabOrder = {},
		SelectedSubTab = nil,
		HasSubTabs = false,
	}

	local function GetTabGlowOpts(tabObj)
		return {
			AlwaysColorIcon = tabObj.AlwaysColorIcon,
			InactiveIconColor = tabObj.InactiveIconColor,
			ActiveIconColor = tabObj.ActiveIconColor,
		}
	end

	local IconFrame = nil
	if Icon then
		local IconObject = Icons.Image({
			Icon = Icon,
			Size = UDim2.fromOffset(IsTopMode and 15 or 16, IsTopMode and 15 or 16),
			Colors = { Tab.CustomIconColor or "SubText" },
		})
		if IconObject and IconObject.IconFrame and IconObject.IconFrame.Image ~= "" then
			IconFrame = IconObject.IconFrame
			IconFrame.Name = "IconFrame"
			IconFrame.ZIndex = 4
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

	local InitialLabel = (not IsTopMode and not IconFrame) and New("TextLabel", {
		Name = "InitialLabel",
		Text = InitialOf(Title),
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 14,
		Size = UDim2.fromOffset(22, 22),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = IsIconOnly,
		ZIndex = 4,
		ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		TextColor3 = Tab.CustomTitleColor or Color3.new(1, 1, 1),
	}) or nil

	local LabelOffset = IconFrame and 36 or 14
	local LabelRightPadding = 10
	local TextLabel
	local HoverWash

	if IsTopMode then
		TextLabel = New("TextLabel", {
			Text = Title,
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local TopBtnChildren = {
			Creator.Corner(8),
			Creator.Pad(0, 12, 0, 12),
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			TextLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(TopBtnChildren, IconFrame)
		end

		Tab.Frame = New("TextButton", {
			Name = "TopTab_" .. tostring(Title),
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, TopBtnChildren)
	else
		if IconFrame then
			IconFrame.AnchorPoint = IsIconOnly and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = IsIconOnly and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 13, 0.5, 0)
		end

		HoverWash = New("Frame", {
			Name = "Wash",
			Size = IsIconOnly and UDim2.fromScale(1, 1) or UDim2.new(1, 12, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 2,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, {
			Creator.Corner(9),
		})

		TextLabel = New("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, LabelOffset, 0.5, 0),
			Text = Title,
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0),
			BackgroundTransparency = 1,
			Visible = not IsIconOnly,
			ZIndex = 4,
			ThemeTag = not Tab.CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local LeftChildren = {
			HoverWash,
			TextLabel,
		}
		if IconFrame then
			table.insert(LeftChildren, IconFrame)
		end
		if InitialLabel then
			table.insert(LeftChildren, InitialLabel)
		end

		Tab.Frame = New("TextButton", {
			Name = "Tab_" .. tostring(Title),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
		}, LeftChildren)

		-- Floating tooltip when sidebar is collapsed OR when expanded tab name is truncated
		Creator.Hint(Tab.Frame, function()
			if Window.SidebarCollapsed or Window.TabStyle == "Icons" then
				return Tab.Name
			end
			if TextLabel and TextLabel.Visible and TextLabel.AbsoluteSize.X > 0 and not TextLabel.TextFits then
				return Tab.Name
			end
			return ""
		end, { Side = "right", Delay = 0.28, LongPress = true })
	end

	Tab.TextLabel = TextLabel
	Tab.IconFrame = IconFrame
	Tab.InitialLabel = InitialLabel
	Tab.HoverWash = HoverWash
	Tab.Hovered = false

	local function UpdateTextLabelSize()
		if IsTopMode or not TextLabel then
			return
		end
		if Tab.Badge and Tab.Badge.Frame and Tab.Badge.Frame.Visible then
			local bw = Tab.Badge.Frame.AbsoluteSize.X / math.max(Creator.Scale, 0.25)
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding - math.ceil(bw) - 6, 1, 0)
		else
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0)
		end
	end

	function Tab:_ApplyCollapsedState(Collapsed)
		if IsTopMode then
			return
		end
		if TextLabel then
			TextLabel.Visible = not Collapsed
		end
		if Tab.Badge and Tab.Badge.Frame then
			Tab.Badge.Frame.Visible = not Collapsed
		end
		if IconFrame then
			IconFrame.AnchorPoint = Collapsed and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			Motion.spring(IconFrame, {
				Position = Collapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 13, 0.5, 0),
			}, Motion.Preset.Smooth)
		end
		if HoverWash then
			HoverWash.Size = Collapsed and UDim2.fromScale(1, 1) or UDim2.new(1, 12, 1, 0)
		end
		if InitialLabel then
			InitialLabel.Visible = Collapsed
		end
		UpdateTextLabelSize()
	end

	-- Tab Page Container (no redundant duplicate page title — Window.TabRoller displays it cleanly at top!)
	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ClipsDescendants = true,
		Parent = Window.ContainerHolder,
	})

	local ContainerLayout = Creator.List("y", 8)

	-- Generous Script Creator breathing room inside floating Canvas sheet
	Tab.ContainerFrame = New("ScrollingFrame", {
		Name = "PageScroll",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(),
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.55,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		Parent = Tab.PageFrame,
	}, {
		ContainerLayout,
		Creator.Pad(16, 18, 28, 18),
	})

	-- Hover micro-interactions (wash + 3px label nudge + Script Creator gear/wrench icon tilt!)
	local iconLower = type(Icon) == "string" and string.lower(Icon) or ""
	Tab.Frame.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		Tab.Hovered = true
		if not Tab.Selected then
			if HoverWash then
				Motion.spring(HoverWash, { BackgroundTransparency = 0.45 }, 8.5, 1)
			else
				Motion.spring(Tab.Frame, { BackgroundTransparency = 0.55 }, 8.5, 1)
			end
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "hover", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and TextLabel and TextLabel.Visible then
			Motion.spring(TextLabel, { Position = UDim2.new(0, LabelOffset + 3, 0.5, 0) }, 6.5, 0.78)
		end
		if IconFrame then
			if iconLower == "settings" or iconLower == "settings-2" then
				Motion.spring(IconFrame, { Rotation = 55 }, 3.4, 0.62)
			elseif iconLower == "wrench" or iconLower == "swords" or iconLower == "hammer" then
				Motion.spring(IconFrame, { Rotation = -14 }, 4.5, 0.45)
			end
		end
	end)

	Tab.Frame.MouseLeave:Connect(function()
		Tab.Hovered = false
		if HoverWash then
			Motion.spring(HoverWash, { BackgroundTransparency = 1 }, 6.5, 1)
		else
			Motion.spring(Tab.Frame, { BackgroundTransparency = 1 }, 6.5, 1)
		end
		if not Tab.Selected then
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and TextLabel then
			Motion.spring(TextLabel, { Position = UDim2.new(0, LabelOffset, 0.5, 0) }, 6.5, 0.85)
		end
		if IconFrame and (iconLower == "settings" or iconLower == "settings-2" or iconLower == "wrench" or iconLower == "swords" or iconLower == "hammer") then
			Motion.spring(IconFrame, { Rotation = 0 }, 3.5, 0.65)
		end
	end)

	Tab.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(Tab.Frame) then
			return
		end
		Creator.HideHint()
		TabModule:SelectTab(TabIndex)
	end)

	if IsTopMode then
		Tab.Frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if Tab.Selected then
				TabModule:_UpdateTopTabPill(true)
			end
		end)
	end

	TabModule.Containers[TabIndex] = Tab.PageFrame
	TabModule.Tabs[TabIndex] = Tab

	Tab.Container = Tab.ContainerFrame
	Tab.ScrollFrame = Tab.Container

	function Tab:SetTitleColor(Color)
		Tab.CustomTitleColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

	function Tab:SetHeaderColor(Color)
		Tab.CustomHeaderColor = Creator.ResolveColor(Color)
		if Tab.Selected and Window.TabRoller then
			Window.TabRoller.Set(Tab.Name, Tab.CustomHeaderColor, 1, true)
		end
	end

	function Tab:SetIconColor(Color)
		Tab.CustomIconColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

	ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", true, GetTabGlowOpts(Tab))

	function Tab:AddRow(Config)
		local Row = require(Components.Row)(Tab.Container, Tab.ScrollFrame, Config, Tab.AccentColor)
		setmetatable(Row, Elements)
		return Row
	end

	function Tab:AddSection(Config)
		if type(Config) == "string" then
			Config = { Title = Config }
		end
		local SectionFrame = require(Components.Section)(Config.Title, Tab.Container, Config.Justify, Config)
		local Section = {
			Type = "Section",
			Container = SectionFrame.Container,
			ScrollFrame = Tab.Container,
			Root = SectionFrame.Root,
			TitleLabel = SectionFrame.TitleLabel,
			AccentColor = SectionFrame.AccentColor,
			SetTitle = SectionFrame.SetTitle,
			SetTitleColor = SectionFrame.SetTitleColor,
			SetAccent = SectionFrame.SetAccent,
			SetOpen = SectionFrame.SetOpen,
			Destroy = SectionFrame.Destroy,
		}
		Creator.AttachOrderMethods(Section, SectionFrame.Root)

		function Section:AddRow(RowConfig)
			local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig, Section.AccentColor)
			setmetatable(Row, Elements)
			return Row
		end

		setmetatable(Section, Elements)
		return Section
	end

	-- SUBTABS: Tactile 3D gliding keycap pill inside sleek recessed track + anti-blur page glide!
	local function EnsureSubTabShell()
		if Tab.HasSubTabs then
			return
		end
		Tab.HasSubTabs = true
		Tab.ContainerFrame.Visible = false

		Tab.SubTabListLayout = Creator.List("x", 3)

		Tab.SubTabButtonHolder = New("Frame", {
			Name = "Buttons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 3, 0, 3),
			Tab.SubTabListLayout,
		})

		Tab.SubTabScroll = New("ScrollingFrame", {
			Name = "SubTabScroll",
			Size = UDim2.fromScale(1, 1),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			Tab.SubTabButtonHolder,
		})

		Tab.SubTabPill = Creator.TactilePill(Tab.SubTabScroll, {
			Name = "SubTabActivePill",
			Radius = 7,
			Ledge = 2,
			ZIndex = 2,
		})

		Tab.SubTabBarFrame = New("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, -36, 0, 36),
			Position = UDim2.fromOffset(18, 14),
			ClipsDescendants = false,
			Parent = Tab.PageFrame,
			ThemeTag = { BackgroundColor3 = "Recessed" },
		}, {
			Creator.Corner(10),
			Creator.Stroke("Line", 0, 1, "inner"),
			Tab.SubTabScroll,
		})

		Tab.SubTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			Tab:_UpdateSubTabPill(true)
		end)
		Tab.SubTabBarFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			Tab:_UpdateSubTabPill(true)
		end)

		Tab.SubTabContentHolder = New("Frame", {
			Name = "SubTabContentHolder",
			Size = UDim2.new(1, 0, 1, -54),
			Position = UDim2.fromOffset(0, 54),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = Tab.PageFrame,
		})
	end

	function Tab:_UpdateSubTabPill(Instant)
		local Active = Tab.SelectedSubTab
		if not Active or not Tab.SubTabPill or not Active.Button or not Tab.SubTabButtonHolder then
			return
		end
		local btn = Active.Button
		local scale = math.max(Creator.Scale, 0.25)
		local relX = (btn.AbsolutePosition.X - Tab.SubTabButtonHolder.AbsolutePosition.X) / scale
		local width = btn.AbsoluteSize.X / scale
		if width <= 0 then
			return
		end

		Tab.SubTabPill:SetTone(Active.PillColor, Instant)
		Tab.SubTabPill:MoveTo(relX, 3, width, 30, Instant)
	end

	function Tab:SelectSubTab(Target, Instant)
		if not Tab.HasSubTabs then
			return
		end

		local SubTabObj = nil
		if type(Target) == "number" then
			SubTabObj = Tab.SubTabOrder[Target]
		elseif type(Target) == "string" then
			SubTabObj = Tab.SubTabs[Target]
		elseif type(Target) == "table" then
			SubTabObj = Target
		end

		if not SubTabObj then
			return
		end
		if Tab.SelectedSubTab == SubTabObj and not Instant then
			return
		end

		-- Close any open dropdown popovers so they never float orphaned over the new subtab
		local Library = require(Root)
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end

		local prevSub = Tab.SelectedSubTab
		local prevIndex = prevSub and prevSub.Index or 0
		Tab.SelectedSubTab = SubTabObj

		local dir = (SubTabObj.Index >= prevIndex) and 1 or -1
		local reduced = Instant or Creator.IsReducedMotion() or prevIndex == 0 or not prevSub

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			ApplyLabelGlow(other.Label, other.IconFrame, nil, other.CustomTitleColor, other.CustomIconColor, isActive and "selected" or "idle", Instant, {
				AlwaysColorIcon = other.AlwaysColorIcon,
				InactiveIconColor = other.InactiveIconColor,
				ActiveIconColor = other.ActiveIconColor,
			})

			if isActive then
				if reduced then
					Motion.unwrap(other.ContainerFrame)
					other.ContainerFrame.Position = UDim2.new()
					other.ContainerFrame.Visible = true
				else
					Motion.enter(other.ContainerFrame, { shift = Vector2.new(dir * 26, 0), delay = 0.02, speed = 5.8 })
				end
			elseif other == prevSub and not reduced then
				Motion.leave(other.ContainerFrame, { shift = Vector2.new(-dir * 18, 0), speed = 9.5 })
			else
				Motion.unwrap(other.ContainerFrame)
				other.ContainerFrame.Visible = false
			end
		end

		Tab:_UpdateSubTabPill(Instant)
	end

	function Tab:AddSubTab(SubConfig)
		if type(SubConfig) == "string" then
			SubConfig = { Title = SubConfig }
		end
		SubConfig = SubConfig or {}
		local SubTitle = SubConfig.Title or ("SubTab " .. tostring(#Tab.SubTabOrder + 1))

		EnsureSubTabShell()

		local SubIndex = #Tab.SubTabOrder + 1
		local CustomTitleColor = Creator.ResolveColor(SubConfig.TitleColor)
		local CustomIconColor = Creator.ResolveColor(SubConfig.IconColor)
			or (SubConfig.IconColor ~= false and CustomTitleColor or nil)
		local InactiveIconColor = Creator.ResolveColor(SubConfig.InactiveIconColor)
		local ActiveIconColor = Creator.ResolveColor(SubConfig.ActiveIconColor)
		local AlwaysColorIcon = (SubConfig.AlwaysColorIcon ~= nil) and (SubConfig.AlwaysColorIcon == true) or (Window.ColoredTabIcons == true)
		local SubAccent = Creator.ResolveColor(SubConfig.Accent or SubConfig.AccentColor)
		local PillColor = Creator.ResolveColor(SubConfig.PillColor or SubConfig.BackgroundColor or SubConfig.Color)

		local SubIconFrame = nil
		if SubConfig.Icon then
			local SubIconObj = Icons.Image({
				Icon = SubConfig.Icon,
				Size = UDim2.fromOffset(14, 14),
				Colors = { CustomIconColor or "SubText" },
			})
			SubIconFrame = SubIconObj.IconFrame
			SubIconFrame.LayoutOrder = 1
			SubIconFrame.ZIndex = 4
		end

		local SubLabel = New("TextLabel", {
			RichText = true,
			Text = SubTitle,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			BackgroundTransparency = 1,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ZIndex = 4,
			ThemeTag = not CustomTitleColor and { TextColor3 = "SubText" } or nil,
		})

		local ButtonChildren = {
			Creator.Corner(7),
			Creator.Pad(0, 13, 0, 13),
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			SubLabel,
		}
		if SubIconFrame then
			table.insert(ButtonChildren, SubIconFrame)
		end

		local SubButton = New("TextButton", {
			Name = "SubTab_" .. SubTitle,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = SubIndex,
			ZIndex = 4,
			Parent = Tab.SubTabButtonHolder,
		}, ButtonChildren)

		local SubLayout = Creator.List("y", 8)

		local SubContainerFrame = New("ScrollingFrame", {
			Name = "SubTabContent_" .. SubTitle,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.new(),
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.55,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			Visible = false,
			Parent = Tab.SubTabContentHolder,
		}, {
			SubLayout,
			Creator.Pad(10, 18, 22, 18),
		})

		local SubTab = {
			Name = SubTitle,
			Index = SubIndex,
			Type = "SubTab",
			Selected = false,
			Hovered = false,
			Button = SubButton,
			Label = SubLabel,
			IconFrame = SubIconFrame,
			CustomTitleColor = CustomTitleColor,
			CustomIconColor = CustomIconColor,
			InactiveIconColor = InactiveIconColor,
			ActiveIconColor = ActiveIconColor,
			AlwaysColorIcon = AlwaysColorIcon,
			AccentColor = SubAccent,
			PillColor = PillColor,
			ContainerFrame = SubContainerFrame,
			Container = SubContainerFrame,
			ScrollFrame = SubContainerFrame,
		}

		local function GetSubGlowOpts()
			return {
				AlwaysColorIcon = SubTab.AlwaysColorIcon,
				InactiveIconColor = SubTab.InactiveIconColor,
				ActiveIconColor = SubTab.ActiveIconColor,
			}
		end

		function SubTab:SetTitle(NewText)
			SubTab.Name = NewText
			SubLabel.Text = NewText
			task.defer(function()
				if SubTab.Selected then
					Tab:_UpdateSubTabPill(false)
				end
			end)
		end

		function SubTab:SetTitleColor(Color)
			SubTab.CustomTitleColor = Creator.ResolveColor(Color)
			ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, SubTab.Selected and "selected" or (SubTab.Hovered and "hover" or "idle"), true, GetSubGlowOpts())
		end

		function SubTab:SetIconColor(Color)
			SubTab.CustomIconColor = Creator.ResolveColor(Color)
			ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, SubTab.Selected and "selected" or (SubTab.Hovered and "hover" or "idle"), true, GetSubGlowOpts())
		end

		function SubTab:SetPillColor(Color)
			SubTab.PillColor = Creator.ResolveColor(Color)
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(false)
			end
		end

		function SubTab:AddRow(RowConfig)
			local Row = require(Components.Row)(SubTab.Container, SubTab.ScrollFrame, RowConfig, SubTab.AccentColor)
			setmetatable(Row, Elements)
			return Row
		end

		function SubTab:AddSection(Config)
			if type(Config) == "string" then
				Config = { Title = Config }
			end
			local SectionFrame = require(Components.Section)(Config.Title, SubTab.Container, Config.Justify, Config)
			local Section = {
				Type = "Section",
				Container = SectionFrame.Container,
				ScrollFrame = SubTab.Container,
				Root = SectionFrame.Root,
				TitleLabel = SectionFrame.TitleLabel,
				AccentColor = SectionFrame.AccentColor,
				SetTitle = SectionFrame.SetTitle,
				SetTitleColor = SectionFrame.SetTitleColor,
				SetAccent = SectionFrame.SetAccent,
				SetOpen = SectionFrame.SetOpen,
				Destroy = SectionFrame.Destroy,
			}
			Creator.AttachOrderMethods(Section, SectionFrame.Root)
			function Section:AddRow(RowConfig)
				local Row = require(Components.Row)(Section.Container, Section.ScrollFrame, RowConfig, Section.AccentColor)
				setmetatable(Row, Elements)
				return Row
			end
			setmetatable(Section, Elements)
			return Section
		end

		SubButton.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			SubTab.Hovered = true
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "hover", false, GetSubGlowOpts())
			end
		end)
		SubButton.MouseLeave:Connect(function()
			SubTab.Hovered = false
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", false, GetSubGlowOpts())
			end
		end)
		SubButton.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) and Tab.SubTabPill then
				Tab.SubTabPill:Press(true)
			end
		end)
		SubButton.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) and Tab.SubTabPill then
				Tab.SubTabPill:Press(false)
			end
		end)
		SubButton.Activated:Connect(function()
			Tab:SelectSubTab(SubTab)
		end)
		SubButton:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(true)
			end
		end)

		ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", true, GetSubGlowOpts())

		setmetatable(SubTab, Elements)
		Tab.SubTabs[SubTitle] = SubTab
		table.insert(Tab.SubTabOrder, SubTab)

		if SubIndex == 1 then
			Tab:SelectSubTab(SubTab, true)
		end
		return SubTab
	end

	function Tab:AddSubTabBar(BarConfig)
		BarConfig = BarConfig or {}
		local List = BarConfig.SubTabs or BarConfig
		local Map = {}
		for _, Entry in ipairs(List) do
			local SubObj = Tab:AddSubTab(Entry)
			Map[SubObj.Name] = SubObj
		end
		if BarConfig.Default and Map[BarConfig.Default] then
			Tab:SelectSubTab(Map[BarConfig.Default], true)
		elseif #Tab.SubTabOrder > 0 then
			Tab:SelectSubTab(1, true)
		end
		return Map
	end

	-- Tab Badge pill
	function Tab:AddBadge(BadgeConfig)
		if self.Badge then
			self.Badge:Destroy()
		end
		BadgeConfig = BadgeConfig or {}

		local BgColor = BadgeConfig.Color
		local TextColor = BadgeConfig.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"
		local ResolvedBg = (not IsGradient) and Creator.ResolveColor(BgColor) or nil

		if not UseTheme and not TextColor then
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

		local Children = {
			Creator.Corner(6),
			Creator.Pad(2, 7, 2, 6),
			Creator.List("x", 4, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		}
		local chipStroke = nil
		if IsGradient then
			table.insert(Children, New("UIGradient", { Color = BgColor, Rotation = BadgeConfig.Rotation or 0 }))
		else
			chipStroke = Creator.Stroke("Line", 0, 1, "inner")
			if ResolvedBg then
				chipStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), ResolvedBg, 0.4)
			end
			table.insert(Children, chipStroke)
		end

		local BadgeIconImg = nil
		local BadgeDot = nil
		if BadgeConfig.Icon then
			local io = Icons.Image({
				Icon = BadgeConfig.Icon,
				Size = UDim2.fromOffset(10, 10),
				Colors = { TextColor or ResolvedBg or "AccentText" },
			})
			BadgeIconImg = io.IconFrame
			BadgeIconImg.ZIndex = 5
			table.insert(Children, BadgeIconImg)
		elseif not IsGradient then
			-- Refined Script Creator 6px status dot inside recessed chip
			local dotColor = ResolvedBg or Creator.GetThemeProperty("Accent")
			BadgeDot = New("Frame", {
				Size = UDim2.fromOffset(5, 5),
				BackgroundColor3 = dotColor,
				LayoutOrder = 1,
				ZIndex = 5,
				ThemeTag = not ResolvedBg and { BackgroundColor3 = "Accent" } or nil,
			}, { Creator.Round() })
			table.insert(Children, BadgeDot)
		end

		local labelColor = nil
		local labelThemeTag = nil
		if IsGradient then
			labelColor = TextColor or Color3.new(1, 1, 1)
		elseif ResolvedBg then
			labelColor = Creator.IsLightTheme() and Creator.BoostColor(ResolvedBg, 1.25, 0.55) or ResolvedBg
		else
			labelThemeTag = { TextColor3 = "SubText" }
		end

		local BadgeLabel = New("TextLabel", {
			Text = BadgeConfig.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 12,
			TextColor3 = labelColor or Color3.new(1, 1, 1),
			ThemeTag = labelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ZIndex = 5,
		})
		table.insert(Children, BadgeLabel)

		local TagProps = {
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			Visible = not IsIconOnly,
			ZIndex = 4,
			Parent = self.Frame,
		}
		if IsTopMode then
			TagProps.LayoutOrder = 3
		else
			TagProps.AnchorPoint = Vector2.new(1, 0.5)
			TagProps.Position = UDim2.new(1, -8, 0.5, 0)
		end
		if IsGradient then
			TagProps.BackgroundColor3 = Color3.new(1, 1, 1)
			TagProps.BackgroundTransparency = BadgeConfig.BackgroundTransparency or 0
		else
			TagProps.BackgroundTransparency = 0
			TagProps.ThemeTag = { BackgroundColor3 = "Recessed" }
		end

		local TagFrame = New("Frame", TagProps, Children)
		local Tag = { Frame = TagFrame }

		function Tag:Destroy()
			TagFrame:Destroy()
			if Tab.Badge == Tag then
				Tab.Badge = nil
			end
			UpdateTextLabelSize()
		end

		function Tag:SetTitle(Text)
			BadgeLabel.Text = tostring(Text or "")
		end

		function Tag:SetColor(ColorData)
			local target = typeof(ColorData) == "table" and ColorData.Color or ColorData
			local resolved = Creator.ResolveColor(target)
			if resolved then
				if chipStroke then
					chipStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), resolved, 0.45)
				end
				if BadgeDot then
					if Creator.Registry[BadgeDot] then
						Creator.Registry[BadgeDot].Properties.BackgroundColor3 = nil
					end
					BadgeDot.BackgroundColor3 = resolved
				end
				local readable = Creator.IsLightTheme() and Creator.BoostColor(resolved, 1.25, 0.55) or resolved
				if Creator.Registry[BadgeLabel] then
					Creator.Registry[BadgeLabel].Properties.TextColor3 = nil
				end
				BadgeLabel.TextColor3 = readable
				if BadgeIconImg then
					BadgeIconImg.ImageColor3 = readable
				end
			end
		end

		self.Badge = Tag
		TagFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateTextLabelSize)
		UpdateTextLabelSize()
		return Tag
	end

	setmetatable(Tab, Elements)
	return Tab
end

function TabModule:SelectTab(Tab, Instant)
	local Window = TabModule.Window
	local TargetIndex = Tab
	if type(Tab) == "string" then
		for idx, t in ipairs(TabModule.Tabs) do
			if t.Name == Tab then
				TargetIndex = idx
				break
			end
		end
	elseif type(Tab) == "table" and Tab.Index then
		TargetIndex = Tab.Index
	end

	if not TabModule.Tabs[TargetIndex] then
		return
	end
	if TabModule.SelectedTab == TargetIndex and not Instant then
		return
	end

	local PrevIndex = TabModule.SelectedTab
	local PrevPage = PrevIndex > 0 and TabModule.Containers[PrevIndex] or nil
	TabModule.SelectedTab = TargetIndex
	TabModule.SwitchToken += 1

	local IsTopMode = Window.TabPosition == "Top"
	local Reduced = Instant or Creator.IsReducedMotion() or PrevIndex == 0
	local Dir = (TargetIndex >= PrevIndex) and 1 or -1

	for _, TabObject in ipairs(TabModule.Tabs) do
		local isSelected = (TabObject.Index == TargetIndex)
		TabObject.Selected = isSelected
		if isSelected and TabObject.HoverWash then
			if Instant or Creator.IsReducedMotion() then
				Motion.set(TabObject.HoverWash, { BackgroundTransparency = 1 })
			else
				Motion.spring(TabObject.HoverWash, { BackgroundTransparency = 1 }, 10, 1)
			end
		end
		ApplyLabelGlow(
			TabObject.TextLabel,
			TabObject.IconFrame,
			TabObject.InitialLabel,
			TabObject.CustomTitleColor,
			TabObject.CustomIconColor,
			isSelected and "selected" or "idle",
			Instant,
			{
				AlwaysColorIcon = TabObject.AlwaysColorIcon,
				InactiveIconColor = TabObject.InactiveIconColor,
				ActiveIconColor = TabObject.ActiveIconColor,
			}
		)
	end

	local SelectedTab = TabModule.Tabs[TargetIndex]

	-- Roll the Sheet Header's active tab icon badge + title!
	if Window.TitleBar and Window.TitleBar.SetActiveTab then
		Window.TitleBar:SetActiveTab(SelectedTab.Name, SelectedTab.IconName, SelectedTab.CustomHeaderColor, Dir, Reduced, SelectedTab.CustomIconColor)
	elseif Window.TabRoller then
		Window.TabRoller.Set(SelectedTab.Name, SelectedTab.CustomHeaderColor, Dir, Reduced)
	end

	if IsTopMode then
		TabModule:_UpdateTopTabPill(Reduced)
	else
		TabModule:_UpdateSidebarPill(Reduced)
	end

	-- Smooth simultaneous anti-blur cross-glide (zero blank gap, horizontal for TopTabs, crisp subtle glide for Sidebar)
	local ActivePage = TabModule.Containers[TargetIndex]
	for idx, Container in ipairs(TabModule.Containers) do
		if idx ~= TargetIndex and Container ~= PrevPage then
			Motion.unwrap(Container)
			Container.Visible = false
		end
	end

	if Reduced or not PrevPage or PrevPage == ActivePage then
		if PrevPage and PrevPage ~= ActivePage then
			Motion.unwrap(PrevPage)
			PrevPage.Visible = false
		end
		Motion.unwrap(ActivePage)
		ActivePage.Position = UDim2.new()
		ActivePage.Visible = true
	else
		local exitShift = IsTopMode and Vector2.new(-Dir * 20, 0) or Vector2.new(-Dir * 16, 0)
		local enterShift = IsTopMode and Vector2.new(Dir * 28, 0) or Vector2.new(Dir * 22, 0)
		Motion.leave(PrevPage, { shift = exitShift, speed = 9.5 })
		Motion.enter(ActivePage, { shift = enterShift, delay = 0.02, speed = 5.8 })
	end

	if SelectedTab.HasSubTabs then
		task.defer(function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
		task.delay(0.06, function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
	end
end

return TabModule

end,[15]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(15)
-- Recessed text input with a refined analytical focus rim (Line -> Strong tinted toward accent, 1 -> 1.25px)
-- and Script Creator horizontal shake + red flash on Reject().

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)

local New = Creator.New

return function(Parent, _Acrylic, Options)
	Options = Options or {}
	local Textbox = {}

	local iconImg = nil
	if Options.Icon then
		local io = Icons.Image({
			Icon = Options.Icon,
			Size = UDim2.fromOffset(14, 14),
			Colors = { "Faint" },
		})
		iconImg = io.IconFrame
		iconImg.AnchorPoint = Vector2.new(0, 0.5)
		iconImg.Position = UDim2.new(0, 10, 0.5, 0)
		iconImg.ZIndex = 5
	end

	local leftInset = iconImg and 30 or 10

	Textbox.Input = New("TextBox", {
		FontFace = Options.Mono and Creator.MonoFont or Creator.Font(Enum.FontWeight.Medium),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, -(leftInset + 10), 1, 0),
		Position = UDim2.fromOffset(leftInset, 0),
		ZIndex = 5,
		ThemeTag = {
			TextColor3 = "Text",
			PlaceholderColor3 = "Faint",
		},
	})

	Textbox.Stroke = Creator.Stroke("Line", 0, 1, "inner")

	local frameChildren = {
		Creator.Corner(8),
		Textbox.Stroke,
		Textbox.Input,
	}
	if iconImg then
		table.insert(frameChildren, iconImg)
	end

	Textbox.Frame = New("Frame", {
		Size = UDim2.fromOffset(160, 32),
		BackgroundTransparency = 0,
		Parent = Parent,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, frameChildren)

	local focusColor = Options.AccentColor

	-- Soft cohesive focus rim (never a razor-thin electric accent outline)
	local function focusRim()
		local t = Creator.GetTheme()
		return t.Strong:Lerp(focusColor or t.Accent, 0.38)
	end

	Textbox.Input.Focused:Connect(function()
		Creator.Paint(Textbox.Stroke, "Color", focusRim(), 8.5)
		Motion.spring(Textbox.Stroke, { Thickness = math.max(1.25, 1.25 / math.max(Creator.Scale, 0.5)) }, 8.5, 1)
		if iconImg then
			Creator.Paint(iconImg, "ImageColor3", focusColor or "AccentText", 8.5)
		end
	end)

	Textbox.Input.FocusLost:Connect(function()
		Creator.Paint(Textbox.Stroke, "Color", "Line", 6.5)
		Motion.spring(Textbox.Stroke, { Thickness = math.max(1, 1 / math.max(Creator.Scale, 0.5)) }, 6.5, 1)
		if iconImg then
			Creator.Paint(iconImg, "ImageColor3", "Faint", 6.5)
		end
	end)

	-- Script Creator tactile reject feedback: horizontal shake + brief Danger border flash
	function Textbox:Reject()
		Creator.Paint(Textbox.Stroke, "Color", "Danger", 12)
		task.spawn(function()
			local rest = UDim2.fromOffset(leftInset, 0)
			for _, shift in ipairs({ 6, -5, 4, -2, 0 }) do
				if not Textbox.Input or not Textbox.Input.Parent then
					return
				end
				Motion.spring(Textbox.Input, { Position = rest + UDim2.fromOffset(shift, 0) }, 15, 1)
				task.wait(0.045)
			end
			task.wait(0.45)
			if Textbox.Input and Textbox.Input.Parent then
				if Textbox.Input:IsFocused() then
					Creator.Paint(Textbox.Stroke, "Color", focusRim(), 7)
				else
					Creator.Paint(Textbox.Stroke, "Color", "Line", 7)
				end
			end
		end)
	end

	return Textbox
end

end,[16]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(16)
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

end,[17]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(17)
-- True Script Creator Sheet-on-Tray Window Shell:
--   - Full-height Left Sidebar directly on $Panel (Brand + Ctrl+K Search Pill + Gliding Active Card Tabs)
--   - Floating Full-Height Right Canvas Sheet ($Canvas, 13px radius, 1px $Line border) with integrated 50px Header
--   - Signature Logo Brick -> Window spring entrance animation
--   - Interruptible one-shape Window <-> Floating Draggable Pill morph
--   - 45-degree corner resize grip + Ctrl+K Command Palette

local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)
local Acrylic = require(Root.Acrylic)
local Components = script.Parent

local New = Creator.New

local TOP_HEADER_H = 46
local TOP_TAB_H = 40
local SHEET_HEADER_H = 50
local SHEET_INSET = 8
local MIN_W, MIN_H = 480, 360
local PILL_MIN_W, PILL_MAX_W, PILL_H = 148, 268, 46
local NARROW_RAIL_W = 58
local BRICK_SIZE = 70

return function(Config)
	local Library = require(Root)

	local TabPosition = (Config.TabPosition == "Top") and "Top" or "Left"
	local IsTopTabs = (TabPosition == "Top")
	local TabStyle = Config.TabStyle or "Tabs"

	local ExpandedTabWidth = math.max(152, Config.TabWidth or (TabStyle == "Icons" and 44 or 176))
	local CollapsedTabWidth = 40
	local SidebarCollapsible = (not IsTopTabs) and (Config.SidebarCollapsible ~= false) and (TabStyle ~= "Icons")
	local SidebarCollapsed = (not IsTopTabs) and ((Config.SidebarCollapsed == true) or (TabStyle == "Icons"))
	local CurrentTabWidth = IsTopTabs and 0 or (SidebarCollapsed and CollapsedTabWidth or ExpandedTabWidth)

	local function railWidthFor(tabW, collapsed)
		if collapsed then
			return NARROW_RAIL_W
		end
		return tabW + 24
	end

	local initSize = Vector2.new(
		math.max(MIN_W, Config.Size and Config.Size.X.Offset or 700),
		math.max(MIN_H, Config.Size and Config.Size.Y.Offset or 520)
	)

	local Window = {
		State = "open", -- "open" | "docked" | "hidden"
		Minimized = false,
		Maximized = false,
		BaseSize = UDim2.fromOffset(initSize.X, initSize.Y),
		Size = UDim2.fromOffset(initSize.X, initSize.Y),
		TabWidth = CurrentTabWidth,
		ExpandedTabWidth = ExpandedTabWidth,
		CollapsedTabWidth = CollapsedTabWidth,
		TabStyle = TabStyle,
		TabPosition = TabPosition,
		SidebarCollapsible = SidebarCollapsible,
		SidebarCollapsed = SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons == true,
		UseDockPill = Config.MinimizeButton ~= false,
		_SearchIndex = {},
		_PinnedControls = {},
	}

	local currentSize = initSize
	local savedRestoreSize = initSize
	local savedHomePos = UDim2.fromScale(0.5, 0.5)
	local dockPos = UDim2.new(0.5, 0, 0, 36)
	local minimizeNotifShown = false
	local pillW = PILL_MIN_W
	local pillMeasureToken = 0
	local Holder
	local entranceActive = false
	local finishEntrance = nil

	local function computePillWidth(titleStr, updateLive)
		local plain = tostring(titleStr or ""):gsub("<[^>]->", "")
		local est = math.clamp(math.round(#plain * 7.6 + 88), PILL_MIN_W, PILL_MAX_W)
		pillW = est
		if updateLive and Window.State == "docked" and Holder and Holder.Parent then
			Motion.spring(Holder, { Size = UDim2.fromOffset(pillW, PILL_H) }, Motion.Preset.Smooth)
		end
		pillMeasureToken += 1
		local myToken = pillMeasureToken
		task.spawn(function()
			local ok, bounds = pcall(function()
				local params = Instance.new("GetTextBoundsParams")
				params.Text = plain
				params.Font = Creator.Font(Enum.FontWeight.SemiBold)
				params.Size = 14
				params.Width = 400
				return TextService:GetTextBoundsAsync(params)
			end)
			if ok and bounds and bounds.X > 0 and myToken == pillMeasureToken then
				pillW = math.clamp(math.ceil(bounds.X) + 88, PILL_MIN_W, PILL_MAX_W)
				if Window.State == "docked" and Holder and Holder.Parent then
					Motion.spring(Holder, { Size = UDim2.fromOffset(pillW, PILL_H) }, Motion.Preset.Smooth)
				end
			end
		end)
	end
	computePillWidth(Config.Title, false)

	Window.AcrylicPaint = Acrylic.AcrylicPaint()

	-- Outer floating shell holder (unclipped so ambient shadows & lit top rim breathe)
	Holder = New("Frame", {
		Name = "PluentWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = savedHomePos,
		Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
		BackgroundTransparency = 1,
		ZIndex = 10,
		Parent = Config.Parent,
	})

	local BodyCorner = Creator.Corner(Creator.Radius.Window)
	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		Active = true,
		ZIndex = 2,
		Parent = Holder,
		ThemeTag = { BackgroundColor3 = "Panel" },
	}, {
		BodyCorner,
	})

	-- Modal mouse unlocker for first-person games while window is open
	local ModalUnlock = New("TextButton", {
		Name = "_ModalUnlock",
		Size = UDim2.fromOffset(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Modal = true,
		Active = false,
		ZIndex = 0,
		Parent = Body,
	})

	local fadeDepth = Creator.Depth(Body, { shadowParent = Holder })
	Window.Root = Holder
	Window.Body = Body
	Window.FadeDepth = fadeDepth

	if Library.UseAcrylic and Window.AcrylicPaint.AddParent then
		Window.AcrylicPaint.Frame.Parent = Body
		Window.AcrylicPaint.AddParent(Holder)
	end

	-- Fixed-size Content inside clipped Body: text NEVER re-wraps or shimmers during Window <-> Pill morph!
	local Content = New("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = Body,
	})
	Window.InnerFrame = Content

	local function clampCenter(place, extent)
		local area = Overlay.Area()
		local x = area.X * place.X.Scale + place.X.Offset
		local y = area.Y * place.Y.Scale + place.Y.Offset
		local halfX = extent.X * 0.5
		local halfY = extent.Y * 0.5
		local minX = math.min(halfX + 8, area.X * 0.5)
		local maxX = math.max(area.X - halfX - 8, area.X * 0.5)
		local minY = math.min(halfY + 8, area.Y * 0.5)
		local maxY = math.max(area.Y - halfY - 8, area.Y * 0.5)
		if extent.X > area.X - 16 then
			minX, maxX = area.X * 0.5, area.X * 0.5
		end
		if extent.Y > area.Y - 16 then
			minY, maxY = area.Y * 0.5, area.Y * 0.5
		end
		local cx = math.clamp(x, minX, maxX)
		local cy = math.clamp(y, minY, maxY)
		return UDim2.new(place.X.Scale, math.round(cx - area.X * place.X.Scale), place.Y.Scale, math.round(cy - area.Y * place.Y.Scale))
	end

	-- Full-height Left Sidebar OR Top Pill Bar
	local InitRailW = IsTopTabs and 0 or railWidthFor(CurrentTabWidth, SidebarCollapsed)
	local SidebarWideHeader = nil
	local SidebarNarrowHeader = nil
	local SidebarSearchWrap = nil
	local TabScrollTopExpanded = (Config.Search ~= false) and 98 or 54
	local TabScrollTopCollapsed = SidebarCollapsible and 88 or 52

	local TabFrame
	if IsTopTabs then
		Window.TopTabListLayout = Creator.List("x", 4)

		Window.TopTabButtonHolder = New("Frame", {
			Name = "TopTabButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 4, 0, 4),
			Window.TopTabListLayout,
		})

		Window.TabHolder = New("ScrollingFrame", {
			Name = "TopTabScroll",
			Size = UDim2.fromScale(1, 1),
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			Window.TopTabButtonHolder,
		})

		Window.TopTabPill = Creator.TactilePill(Window.TabHolder, {
			Name = "TopTabActivePill",
			Radius = 8,
			Ledge = 2,
			ZIndex = 2,
		})

		TabFrame = New("Frame", {
			Name = "TopTabFrame",
			Size = UDim2.new(1, -16, 0, TOP_TAB_H),
			Position = UDim2.fromOffset(8, TOP_HEADER_H),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 4,
			Parent = Content,
		}, {
			Window.TabHolder,
		})
	else
		-- TRUE SCRIPT CREATOR FULL-HEIGHT LEFT SIDEBAR!
		TabFrame = New("Frame", {
			Name = "SidebarFrame",
			Size = UDim2.new(0, InitRailW, 1, 0),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 4,
			Parent = Content,
		})

		SidebarWideHeader = New("Frame", {
			Name = "SidebarWideHeader",
			Size = UDim2.new(1, 0, 0, TabScrollTopExpanded),
			BackgroundTransparency = 1,
			Visible = not SidebarCollapsed,
			ZIndex = 5,
			Parent = TabFrame,
		})

		-- Interactive Search Trigger Pill right inside the Sidebar (Raycast / Linear / Script Creator!)
		if Config.Search ~= false then
			local searchStroke = Creator.Stroke("Line", 0, 1, "inner")
			local searchIcon = Icons.Image({ Icon = "search", Size = UDim2.fromOffset(14, 14), Colors = { "Faint" } }).IconFrame
			searchIcon.AnchorPoint = Vector2.new(0, 0.5)
			searchIcon.Position = UDim2.new(0, 10, 0.5, 0)
			searchIcon.ZIndex = 6

			local showKbd = UserInputService.KeyboardEnabled and not Creator.Touch

			local searchPlaceholder = New("TextLabel", {
				Text = "Search...",
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 30, 0.5, 0),
				Size = UDim2.new(1, showKbd and -76 or -38, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "Faint" },
			})

			local kbdBadge = New("TextLabel", {
				Text = "Ctrl K",
				FontFace = Creator.Mono(Enum.FontWeight.Medium),
				TextSize = 11,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -7, 0.5, 0),
				Size = UDim2.fromOffset(0, 19),
				AutomaticSize = Enum.AutomaticSize.X,
				Visible = showKbd,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "SubText", BackgroundColor3 = "Panel" },
			}, {
				Creator.Corner(5),
				Creator.Stroke("Line", 0, 1, "inner"),
				Creator.Pad(0, 6, 0, 6),
			})

			SidebarSearchWrap = New("TextButton", {
				Name = "SidebarSearchPill",
				Position = UDim2.fromOffset(12, 52),
				Size = UDim2.new(1, -20, 0, 34),
				Text = "",
				ZIndex = 5,
				Parent = SidebarWideHeader,
				ThemeTag = { BackgroundColor3 = "Recessed" },
			}, {
				Creator.Corner(9),
				searchStroke,
				searchIcon,
				searchPlaceholder,
				kbdBadge,
			})

			SidebarSearchWrap.MouseEnter:Connect(function()
				if Creator.CanHover() then
					Creator.Paint(searchStroke, "Color", "Strong", 8)
					Creator.Paint(searchPlaceholder, "TextColor3", "SubText", 8)
					Creator.Paint(searchIcon, "ImageColor3", "SubText", 8)
				end
			end)
			SidebarSearchWrap.MouseLeave:Connect(function()
				Creator.Paint(searchStroke, "Color", "Line", 6.5)
				Creator.Paint(searchPlaceholder, "TextColor3", "Faint", 6.5)
				Creator.Paint(searchIcon, "ImageColor3", "Faint", 6.5)
			end)
			SidebarSearchWrap.Activated:Connect(function()
				Window:OpenSearch()
			end)
		end

		-- Collapsed Narrow Sidebar Header (centered studs + expand button + search button)
		SidebarNarrowHeader = New("Frame", {
			Name = "SidebarNarrowHeader",
			Size = UDim2.new(1, 0, 0, TabScrollTopCollapsed),
			BackgroundTransparency = 1,
			Visible = SidebarCollapsed,
			ZIndex = 5,
			Parent = TabFrame,
		}, {
			Creator.List("y", 7, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
			Creator.Pad(14, 0, 4, 0),
		})

		local markOpts = {
			Image = (type(Config.Logo) == "string" and Config.Logo ~= "brick" and Config.Logo ~= "game") and Config.Logo or nil,
			ForceBrick = (Config.Logo == "brick" or Config.UseGameIcon == false),
			LayoutOrder = 1,
			ZIndex = 6,
			Parent = SidebarNarrowHeader,
		}
		Creator.GameMark(24, markOpts)

		-- Gliding active card pill (pure Script Creator $Raised + $Line — no heavy vertical bar!)
		Window.SidebarActivePill = New("Frame", {
			Name = "SidebarActivePill",
			Size = UDim2.new(1, 0, 0, 36),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 1,
			ThemeTag = { BackgroundColor3 = "Raised" },
		}, {
			Creator.Corner(9),
			Creator.Stroke("Line", 0, 1, "inner"),
		})

		Window.TabListFrame = New("Frame", {
			Name = "TabList",
			Size = SidebarCollapsed and UDim2.fromScale(1, 0) or UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Creator.List("y", 3),
		})

		-- Expanded mode keeps SidebarActivePill flush against the right ContentSheet edge (folder-tab look)
		-- while TabListFrame stays cleanly within the rail so badges/text never clip; collapsed mode centers cleanly.
		local SidebarContent = New("Frame", {
			Name = "SidebarContent",
			Position = UDim2.fromOffset(SidebarCollapsed and 10 or 12, 2),
			Size = UDim2.new(1, SidebarCollapsed and -20 or 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Window.SidebarActivePill,
			Window.TabListFrame,
		})
		Window.SidebarContent = SidebarContent

		local initTopY = SidebarCollapsed and TabScrollTopCollapsed or TabScrollTopExpanded
		Window.TabHolder = New("ScrollingFrame", {
			Name = "SidebarScroll",
			Position = UDim2.fromOffset(0, initTopY),
			Size = UDim2.new(1, 0, 1, -initTopY),
			ScrollBarThickness = 2,
			ScrollBarImageTransparency = 0.65,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			Parent = TabFrame,
		}, {
			Creator.Pad(0, 0, 14, 0),
			SidebarContent,
		})
	end
	Window.TabFrame = TabFrame

	-- Signature Floating Full-Height Canvas Sheet ($Canvas inset cleanly inside $Panel tray!)
	local sheetPos = IsTopTabs
		and UDim2.fromOffset(SHEET_INSET, TOP_HEADER_H + TOP_TAB_H + 2)
		or UDim2.fromOffset(InitRailW, SHEET_INSET)
	local sheetSize = IsTopTabs
		and UDim2.new(1, -SHEET_INSET * 2, 1, -(TOP_HEADER_H + TOP_TAB_H + SHEET_INSET + 2))
		or UDim2.new(1, -(InitRailW + SHEET_INSET), 1, -(SHEET_INSET * 2))

	Window.ContainerHolder = New("Frame", {
		Name = "Pages",
		Size = IsTopTabs and UDim2.new(1, -2, 1, -2) or UDim2.new(1, -2, 1, -(SHEET_HEADER_H + 1)),
		Position = IsTopTabs and UDim2.fromOffset(1, 1) or UDim2.fromOffset(1, SHEET_HEADER_H),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 3,
	})

	local ContentSheet = New("Frame", {
		Name = "ContentSheet",
		Position = sheetPos,
		Size = sheetSize,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = Content,
		ThemeTag = { BackgroundColor3 = "Canvas" },
	}, {
		Creator.Corner(Creator.Radius.Sheet),
		Creator.Stroke("Line", 0, 1, "inner"),
		Window.ContainerHolder,
	})
	Window.ContentSheet = ContentSheet
	Window.ContentBackground = ContentSheet
	Window.ContainerCanvas = Window.ContainerHolder

	-- TitleBar (builds Sidebar Brand + Sheet Header in Left mode, or single top bar in Top mode)
	Window.TitleBar = require(Components.TitleBar)({
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Icon = Config.Icon,
		Logo = Config.Logo,
		UseGameIcon = Config.UseGameIcon,
		Search = Config.Search,
		Parent = Content,
		SidebarWideParent = SidebarWideHeader,
		SheetParent = ContentSheet,
		Window = Window,
	})
	Window.TabRoller = Window.TitleBar.TabRoller

	-- Populate Narrow Sidebar icon buttons (no search button in collapsed rail for a clean icon dock)
	if not IsTopTabs and SidebarNarrowHeader and SidebarCollapsible then
		Window.TitleBar.MakeChromeButton({
			Name = "SidebarExpandBtn",
			Icon = "sidebar-open",
			IconSize = 15,
			Size = 32,
			Order = 2,
			Hint = "Expand sidebar",
			HintSide = "right",
			Parent = SidebarNarrowHeader,
			Callback = function()
				Window:ToggleSidebar()
			end,
		})
	end

	-- Floating Dock Pill face (shown inside the exact same morphing shell when minimized!)
	local Dock = New("TextButton", {
		Name = "DockPill",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Visible = false,
		Active = true,
		ZIndex = 10,
		Parent = Body,
	})

	if Config.MinimizeButtonImage then
		New("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			Image = Config.MinimizeButtonImage,
			ScaleType = Enum.ScaleType.Crop,
			BackgroundTransparency = 1,
			ZIndex = 11,
			Parent = Dock,
		}, { Creator.Corner(7) })
	else
		Creator.GameMark(24, {
			Image = (type(Config.Logo) == "string" and Config.Logo ~= "brick" and Config.Logo ~= "game") and Config.Logo or nil,
			ForceBrick = (Config.Logo == "brick" or Config.UseGameIcon == false),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			ZIndex = 11,
			Parent = Dock,
		})
	end

	local DockTitle = New("TextLabel", {
		Text = Config.Title,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Creator.TruncateMode,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 46, 0.5, 0),
		Size = UDim2.new(1, -82, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = 11,
		Parent = Dock,
		ThemeTag = { TextColor3 = "Text" },
	})

	local DockExpandIcon = Icons.Image({
		Icon = "maximize-2",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	DockExpandIcon.AnchorPoint = Vector2.new(1, 0.5)
	DockExpandIcon.Position = UDim2.new(1, -16, 0.5, 0)
	DockExpandIcon.ZIndex = 11
	DockExpandIcon.Parent = Dock

	Dock.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Creator.Paint(DockExpandIcon, "ImageColor3", "AccentText", 8)
		end
	end)
	Dock.MouseLeave:Connect(function()
		Creator.Paint(DockExpandIcon, "ImageColor3", "SubText", 6)
	end)

	local dockDragging = false
	local dockTargetPos = nil
	local suppressDockActivateUntil = 0

	-- Morph / State transitions (100% interruptible analytical springs!)
	function Window:Dock()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "docked" then
			Motion.unwrap(Holder)
			Holder.Visible = true
			Dock.Visible = true
			return
		end
		local wasHidden = Window.State == "hidden"
		if Window.State == "open" then
			savedHomePos = Holder.Position
		end
		Window.State = "docked"
		Window.Minimized = true
		ModalUnlock.Modal = false
		Overlay.DismissAll()
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end

		if wasHidden then
			Motion.unwrap(Holder)
			Motion.unwrap(Content)
			Content.Visible = false
		end

		Creator.Paint(DockExpandIcon, "ImageColor3", "SubText", 8, true)
		Holder.Visible = true
		if not wasHidden then
			Motion.leave(Content, { shift = Vector2.new(0, -12), speed = 8.2 })
		end
		Motion.spring(Holder, {
			Size = UDim2.fromOffset(pillW, PILL_H),
			Position = clampCenter(dockPos, Vector2.new(pillW, PILL_H)),
		}, Motion.Preset.Window)
		Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, PILL_H / 2) }, 5.5, 1)
		Motion.enter(Dock, { shift = Vector2.new(0, 10), delay = wasHidden and 0 or 0.12, speed = 6.0 })

		if not minimizeNotifShown then
			minimizeNotifShown = true
			local keyName = (Library.MinimizeKeybind and Library.MinimizeKeybind.Value) or Library.MinimizeKey.Name
			Library:Notify({
				Title = Config.Title,
				Content = "Minimized to pill. Click the pill or press " .. tostring(keyName) .. " to restore.",
				Duration = 4,
			})
		end
	end

	function Window:Restore()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "open" then
			return
		end
		local wasDocked = Window.State == "docked"
		if wasDocked then
			dockPos = Holder.Position
		end
		Window.State = "open"
		Window.Minimized = false
		ModalUnlock.Modal = true

		Holder.Visible = true
		Content.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)

		if wasDocked then
			Motion.leave(Dock, { shift = Vector2.new(0, 8), speed = 9.0 })
			Motion.spring(Holder, {
				Size = UDim2.fromOffset(currentSize.X, currentSize.Y),
				Position = clampCenter(savedHomePos, currentSize),
			}, Motion.Preset.Window)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, Creator.Radius.Window) }, 5.5, 1)
			Motion.enter(Content, { shift = Vector2.new(0, 14), delay = 0.08, speed = 5.4 })
		else
			Motion.unwrap(Dock)
			Motion.unwrap(Content)
			Dock.Visible = false
			Content.Visible = true
			BodyCorner.CornerRadius = UDim.new(0, Creator.Radius.Window)
			Holder.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
			Holder.Position = clampCenter(savedHomePos, currentSize)
			Motion.enter(Holder, { shift = Vector2.new(0, 18), speed = 5.6 })
		end
	end

	function Window:Hide()
		if entranceActive and finishEntrance then
			finishEntrance(true)
		end
		dockDragging = false
		dockTargetPos = nil
		if Window.State == "hidden" then
			return
		end
		if Window.State == "open" then
			savedHomePos = Holder.Position
		elseif Window.State == "docked" then
			dockPos = Holder.Position
		end
		Window.State = "hidden"
		Window.Minimized = true
		ModalUnlock.Modal = false
		Overlay.DismissAll()
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end
		Motion.unwrap(Dock)
		Motion.unwrap(Content)
		Motion.leave(Holder, { shift = Vector2.new(0, 18), speed = 7.2 })
	end

	function Window:Minimize()
		if Window.State == "open" then
			if Window.UseDockPill then
				Window:Dock()
			else
				Window:Hide()
			end
		else
			Window:Restore()
		end
	end

	function Window:Toggle()
		Window:Minimize()
	end

	Window.Maximize = function(Value, NoPos, Instant)
		if Window.State ~= "open" then
			Window:Restore()
		end
		Value = not not Value
		Window.Maximized = Value
		if Window.TitleBar and Window.TitleBar.MaxButton then
			Window.TitleBar.MaxButton.SetIcon(Value and "minimize-2" or "maximize-2")
		end

		local area = Overlay.Area()
		if Value then
			savedRestoreSize = currentSize
			savedHomePos = Holder.Position
			currentSize = Vector2.new(math.max(MIN_W, area.X - 24), math.max(MIN_H, area.Y - 24))
		else
			currentSize = savedRestoreSize
		end

		Window.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
		local goalSize = UDim2.fromOffset(currentSize.X, currentSize.Y)
		local goalPos = Value and UDim2.fromScale(0.5, 0.5) or clampCenter(savedHomePos, currentSize)

		if Instant or Creator.IsReducedMotion() then
			Motion.set(Content, { Size = goalSize })
			Motion.set(Holder, NoPos and { Size = goalSize } or { Size = goalSize, Position = goalPos })
		else
			Motion.spring(Content, { Size = goalSize }, Motion.Preset.Smooth)
			Motion.spring(Holder, NoPos and { Size = goalSize } or { Size = goalSize, Position = goalPos }, Motion.Preset.Smooth)
		end
	end

	-- Smooth drag on BOTH Sheet Header and Sidebar Brand!
	local function bindDrag(handle)
		if not handle then
			return
		end
		Creator.Drag(handle, {
			threshold = 3,
			begin = function()
				if Window.Maximized then
					Window.Maximize(false, true, true)
				end
				return Holder.Position
			end,
			move = function(origin, delta)
				local nextPos = clampCenter(origin + UDim2.fromOffset(delta.X, delta.Y), currentSize)
				Motion.spring(Holder, { Position = nextPos }, 11, 1)
			end,
			finish = function()
				savedHomePos = Holder.Position
			end,
		})
	end
	bindDrag(Window.TitleBar.SheetHeader)
	bindDrag(Window.TitleBar.SidebarBrand)

	Creator.Drag(Dock, {
		threshold = 6,
		press = function()
			dockDragging = false
			dockTargetPos = nil
			suppressDockActivateUntil = 0
		end,
		begin = function()
			dockDragging = true
			dockTargetPos = Holder.Position
			return Holder.Position
		end,
		move = function(origin, delta)
			local nextPos = clampCenter(origin + UDim2.fromOffset(delta.X, delta.Y), Vector2.new(pillW, PILL_H))
			dockTargetPos = nextPos
			Motion.spring(Holder, { Position = nextPos }, 11, 1)
		end,
		finish = function(dist, dragged, cancelled)
			local wasDragging = dockDragging or dragged == true
			dockDragging = false
			if wasDragging then
				dockPos = dockTargetPos or Holder.Position
				dockTargetPos = nil
				suppressDockActivateUntil = os.clock() + 0.2
				return
			end
			dockTargetPos = nil
			if cancelled then
				suppressDockActivateUntil = os.clock() + 0.2
				return
			end
			if Window.State == "docked" and (dist or 0) < 6 then
				suppressDockActivateUntil = os.clock() + 0.2
				Window:Restore()
			end
		end,
	})

	Dock.Activated:Connect(function()
		if Window.State ~= "docked" or dockDragging or os.clock() < suppressDockActivateUntil then
			return
		end
		Window:Restore()
	end)

	-- Script Creator's iconic 45-degree corner resize grip
	local ResizeGrip = New("TextButton", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 20,
		Parent = Content,
	})

	local gripLines = {}
	for i, len in ipairs({ 11, 6 }) do
		gripLines[i] = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -5 - i * 2, 1, -5 - i * 2),
			Rotation = -45,
			Size = UDim2.fromOffset(len, 1.5),
			ZIndex = 21,
			Parent = ResizeGrip,
			ThemeTag = { BackgroundColor3 = "Strong" },
		}, { Creator.Round() })
	end

	ResizeGrip.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		for _, ln in ipairs(gripLines) do
			Creator.Paint(ln, "BackgroundColor3", "Accent", 8)
		end
	end)
	ResizeGrip.MouseLeave:Connect(function()
		for _, ln in ipairs(gripLines) do
			Creator.Paint(ln, "BackgroundColor3", "Strong", 6)
		end
	end)

	Creator.Drag(ResizeGrip, {
		threshold = 0,
		begin = function()
			Window.Maximized = false
			return { size = currentSize, pos = Holder.Position }
		end,
		move = function(origin, delta)
			local area = Overlay.Area()
			local maxW = math.max(MIN_W, area.X - 20)
			local maxH = math.max(MIN_H, area.Y - 24)
			local newW = math.clamp(math.round(origin.size.X + delta.X), math.min(MIN_W, maxW), maxW)
			local newH = math.clamp(math.round(origin.size.Y + delta.Y), math.min(MIN_H, maxH), maxH)
			currentSize = Vector2.new(newW, newH)
			Window.Size = UDim2.fromOffset(newW, newH)
			Window.BaseSize = Window.Size
			local nextPos = origin.pos + UDim2.fromOffset((newW - origin.size.X) * 0.5, (newH - origin.size.Y) * 0.5)
			Motion.set(Content, { Size = Window.Size })
			Motion.set(Holder, { Size = Window.Size, Position = nextPos })
		end,
		finish = function()
			savedHomePos = Holder.Position
		end,
	})

	function Window:_OnScaleChanged()
		local area = Overlay.Area()
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		if Window.State == "open" then
			local fitW = math.min(currentSize.X, math.max(320, area.X - 16))
			local fitH = math.min(currentSize.Y, math.max(260, area.Y - 20))
			if math.abs(fitW - currentSize.X) > 1 or math.abs(fitH - currentSize.Y) > 1 then
				currentSize = Vector2.new(math.round(fitW), math.round(fitH))
				Window.Size = UDim2.fromOffset(currentSize.X, currentSize.Y)
				Motion.set(Content, { Size = Window.Size })
				Motion.set(Holder, { Size = Window.Size })
			end
			Holder.Position = clampCenter(Holder.Position, currentSize)
		elseif Window.State == "docked" then
			Holder.Position = clampCenter(Holder.Position, Vector2.new(pillW, PILL_H))
		end
	end

	Creator.AddSignal(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end

		if
			Config.Search ~= false
			and Window.State == "open"
			and input.KeyCode == Enum.KeyCode.K
			and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl))
		then
			Window:OpenSearch()
			return
		end

		if processed then
			return
		end

		if type(Library.MinimizeKeybind) == "table" and Library.MinimizeKeybind.Type == "Keybind" then
			if input.KeyCode.Name == Library.MinimizeKeybind.Value then
				Window:Minimize()
			end
		elseif input.KeyCode == Library.MinimizeKey then
			Window:Minimize()
		end
	end)

	local DialogModule = require(Components.Dialog):Init(Window)
	function Window:Dialog(DialogConfig)
		DialogConfig = DialogConfig or {}
		local buttonsCfg = DialogConfig.Buttons or {}

		-- Detect whether this dialog has a Primary CTA so secondary Danger buttons stay soft & balanced
		local hasPrimary = false
		local hasDanger = false
		for idx, cfg in ipairs(buttonsCfg) do
			local v = cfg.Variant
			if not v and idx == 1 and #buttonsCfg > 1 then
				v = "Primary"
			end
			if v == "Primary" or v == "Accent" then
				hasPrimary = true
			elseif v == "Danger" then
				hasDanger = true
			end
		end

		local inferredTone = DialogConfig.Tone
		if not inferredTone and not DialogConfig.Icon then
			if hasDanger and not hasPrimary then
				inferredTone = "danger"
			end
		end

		local Dialog = DialogModule:Create({
			Icon = DialogConfig.Icon,
			Tone = inferredTone,
			Color = DialogConfig.Color,
			Accent = DialogConfig.Accent,
		})
		Dialog.Title.Text = DialogConfig.Title or "Dialog"

		if DialogConfig.Content and DialogConfig.Content ~= "" then
			local ContentLabel = New("TextLabel", {
				FontFace = Creator.Font(Enum.FontWeight.Regular),
				Text = DialogConfig.Content or "",
				RichText = true,
				TextSize = 14,
				LineHeight = 1.28,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				ZIndex = 243,
				Parent = Dialog.Body,
				ThemeTag = { TextColor3 = "SubText" },
			})
			Dialog.ContentLabel = ContentLabel
		end

		for idx, ButtonCfg in ipairs(buttonsCfg) do
			local variant = ButtonCfg.Variant
			if not variant and idx == 1 and #buttonsCfg > 1 then
				variant = "Primary"
			end
			local softDanger = (variant == "Danger" and hasPrimary and ButtonCfg.Solid ~= true)
			Dialog:Button(ButtonCfg.Title, ButtonCfg.Callback, variant, {
				Icon = ButtonCfg.Icon,
				Color = ButtonCfg.Color,
				Solid = ButtonCfg.Solid,
				Soft = ButtonCfg.Soft == true or softDanger,
			})
		end

		Dialog:Open()
		return Dialog
	end

	function Window:Tag(TagConfig)
		return self.TitleBar:AddTag(TagConfig)
	end

	function Window:SetTitle(Text)
		self.TitleBar:SetTitle(Text)
		local str = tostring(Text or "")
		DockTitle.Text = str
		computePillWidth(str, true)
	end

	function Window:SetSubtitle(Text)
		self.TitleBar:SetSubtitle(Text)
	end

	function Window:SetTitleColor(Color)
		self.TitleBar:SetTitleColor(Color)
	end

	function Window:SetSubtitleColor(Color)
		self.TitleBar:SetSubtitleColor(Color)
	end

	local TabModule = require(Components.Tab):Init(Window)

	function Window:SetSidebarCollapsed(Collapsed, InstantMove)
		if IsTopTabs then
			return
		end
		Collapsed = not not Collapsed
		Window.SidebarCollapsed = Collapsed
		Window.TabWidth = Collapsed and Window.CollapsedTabWidth or Window.ExpandedTabWidth
		Creator.HideHint()

		local railW = railWidthFor(Window.TabWidth, Collapsed)
		local tabSize = UDim2.new(0, railW, 1, 0)
		local nextSheetPos = UDim2.fromOffset(railW, SHEET_INSET)
		local nextSheetSize = UDim2.new(1, -(railW + SHEET_INSET), 1, -(SHEET_INSET * 2))
		local nextTopY = Collapsed and TabScrollTopCollapsed or TabScrollTopExpanded

		if SidebarWideHeader and SidebarNarrowHeader then
			if InstantMove or Creator.IsReducedMotion() then
				SidebarWideHeader.Visible = not Collapsed
				SidebarNarrowHeader.Visible = Collapsed
			elseif Collapsed then
				Motion.leave(SidebarWideHeader, { shift = Vector2.new(-20, 0), speed = 7.5 })
				Motion.enter(SidebarNarrowHeader, { shift = Vector2.new(-10, 0), delay = 0.08, speed = 6 })
			else
				Motion.leave(SidebarNarrowHeader, { shift = Vector2.new(-10, 0), speed = 8 })
				Motion.enter(SidebarWideHeader, { shift = Vector2.new(-20, 0), delay = 0.06, speed = 5.5 })
			end
		end

		if Window.SidebarContent then
			Window.SidebarContent.Position = UDim2.fromOffset(Collapsed and 10 or 12, 2)
			Window.SidebarContent.Size = UDim2.new(1, Collapsed and -20 or 0, 0, 0)
		end
		if Window.TabListFrame then
			Window.TabListFrame.Size = Collapsed and UDim2.fromScale(1, 0) or UDim2.new(1, -12, 0, 0)
		end

		if InstantMove or Creator.IsReducedMotion() then
			Motion.set(TabFrame, { Size = tabSize })
			Motion.set(ContentSheet, { Position = nextSheetPos, Size = nextSheetSize })
			Motion.set(Window.TabHolder, { Position = UDim2.fromOffset(0, nextTopY), Size = UDim2.new(1, 0, 1, -nextTopY) })
		else
			Motion.spring(TabFrame, { Size = tabSize }, 4.6, 0.9)
			Motion.spring(ContentSheet, { Position = nextSheetPos, Size = nextSheetSize }, 4.6, 0.9)
			Motion.spring(Window.TabHolder, { Position = UDim2.fromOffset(0, nextTopY), Size = UDim2.new(1, 0, 1, -nextTopY) }, 4.8, 0.92)
		end

		if Window.TitleBar and Window.TitleBar.UpdateSidebarToggleIcon then
			Window.TitleBar:UpdateSidebarToggleIcon(Collapsed)
		end
		TabModule:SetSidebarCollapsed(Collapsed)
	end

	function Window:ToggleSidebar()
		Window:SetSidebarCollapsed(not Window.SidebarCollapsed)
	end

	function Window:AddTab(TabConfig)
		local parentContainer = IsTopTabs and Window.TopTabButtonHolder or Window.TabListFrame
		local Tab = TabModule:New(TabConfig.Title, TabConfig.Icon, parentContainer, TabConfig)
		if TabConfig.Badge then
			Tab:AddBadge(TabConfig.Badge)
		end
		return Tab
	end

	function Window:SelectTab(Tab, InstantSelect)
		TabModule:SelectTab(Tab, InstantSelect)
	end

	-- Global Quick Search Palette (Ctrl+K or Sidebar Search pill)
	local activeSearchClose = nil
	function Window:OpenSearch()
		if activeSearchClose then
			activeSearchClose()
			return
		end
		if not Overlay.Root then
			return
		end
		Overlay.DismissAll()

		local shade = New("TextButton", {
			Name = "SearchShade",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 230,
			Parent = Overlay.Root,
		})

		local card = New("Frame", {
			Name = "SearchPalette",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.16, 0),
			Size = UDim2.fromOffset(440, 320),
			ClipsDescendants = true,
			Active = true,
			ZIndex = 231,
			Parent = Overlay.Root,
			ThemeTag = { BackgroundColor3 = "Elevated" },
		}, {
			Creator.Corner(14),
		})
		Creator.Depth(card, { useUIShadow = true })

		local searchIcon = Icons.Image({ Icon = "search", Size = UDim2.fromOffset(16, 16), Colors = { "AccentText" } }).IconFrame
		searchIcon.AnchorPoint = Vector2.new(0, 0.5)
		searchIcon.Position = UDim2.new(0, 14, 0.5, 0)
		searchIcon.ZIndex = 233

		local box = New("TextBox", {
			PlaceholderText = "Jump to any tab or control...",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -54, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 233,
			ThemeTag = { TextColor3 = "Text", PlaceholderColor3 = "Faint" },
		})

		New("Frame", {
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundTransparency = 1,
			ZIndex = 232,
			Parent = card,
		}, { searchIcon, box })

		New("Frame", {
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 0, 1),
			ZIndex = 232,
			Parent = card,
			ThemeTag = { BackgroundColor3 = "Line" },
		})

		local listHolder = New("Frame", {
			Name = "SearchList",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 234,
		}, {
			Creator.List("y", 2),
		})

		local hoverGlow = New("Frame", {
			Name = "SearchGlow",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			ZIndex = 233,
			ThemeTag = { BackgroundColor3 = "Hover" },
		}, { Creator.Corner(8) })

		-- Inner content wrapper inside ScrollingFrame so rows & hoverGlow keep generous clearance from the scrollbar
		-- (Roblox ScrollingFrame UIPadding does not shrink Scale=1 children reliably when AutomaticCanvasSize=Y).
		local searchContent = New("Frame", {
			Name = "SearchContent",
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.new(1, -22, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 233,
		}, {
			hoverGlow,
			listHolder,
		})

		local scroll = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 47),
			Size = UDim2.new(1, -4, 1, -47),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.45,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ZIndex = 232,
			Parent = card,
		}, {
			Creator.Pad(0, 0, 8, 0),
			searchContent,
		})

		local emptyLbl = New("TextLabel", {
			Text = "No matching controls",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 14,
			Size = UDim2.new(1, 0, 0, 56),
			Position = UDim2.fromOffset(0, 47),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 235,
			Parent = card,
			ThemeTag = { TextColor3 = "Faint" },
		})

		-- Index live Toggle objects by Frame so Quick Search can toggle them directly in-place!
		local toggleByFrame = {}
		for _, opt in next, Library.Options or {} do
			if type(opt) == "table" and opt.Type == "Toggle" and opt.Frame then
				toggleByFrame[opt.Frame] = opt
			end
		end

		local entries = {}
		for _, tab in ipairs(TabModule.Tabs) do
			table.insert(entries, {
				Title = tab.Name,
				Sub = "Tab",
				Icon = tab.IconName or "layers",
				IsTab = true,
				PinKey = "tab::" .. tab.Name,
				Jump = function()
					TabModule:SelectTab(tab.Index)
				end,
			})
			local function scanContainer(container, subTabObj)
				if not container then
					return
				end
				for _, desc in ipairs(container:GetDescendants()) do
					if desc:IsA("TextLabel") and desc.Name == "_ElementTitle" and desc.Text ~= "" then
						local rowBtn = desc:FindFirstAncestorOfClass("TextButton") or desc.Parent
						local cleanTitle = desc.Text:gsub("<[^>]->", "")
						local subLabel = subTabObj and (tab.Name .. " › " .. subTabObj.Name) or tab.Name
						local toggleOpt = toggleByFrame[rowBtn]
						table.insert(entries, {
							Title = cleanTitle,
							Sub = subLabel,
							Icon = toggleOpt and "toggle-right" or "sliders-horizontal",
							ToggleOpt = toggleOpt,
							PinKey = subLabel .. "::" .. cleanTitle,
							Jump = function()
								TabModule:SelectTab(tab.Index)
								if subTabObj then
									tab:SelectSubTab(subTabObj)
								end
								task.delay(0.12, function()
									if rowBtn and rowBtn.Parent then
										local scroller = subTabObj and subTabObj.ContainerFrame or tab.ContainerFrame
										if scroller and scroller:IsA("ScrollingFrame") then
											local relY = (rowBtn.AbsolutePosition.Y - scroller.AbsolutePosition.Y) / math.max(Creator.Scale, 0.25) + scroller.CanvasPosition.Y - 40
											Motion.spring(scroller, { CanvasPosition = Vector2.new(0, math.max(0, relY)) }, Motion.Preset.Smooth)
										end
									end
								end)
							end,
						})
					end
				end
			end
			if tab.HasSubTabs then
				for _, sub in ipairs(tab.SubTabOrder) do
					scanContainer(sub.ContainerFrame, sub)
				end
			else
				scanContainer(tab.ContainerFrame, nil)
			end
		end

		local closed = false
		local popOverlay
		local searchKeyConn = nil
		local function closeSearch()
			if closed then
				return
			end
			closed = true
			activeSearchClose = nil
			if searchKeyConn then
				searchKeyConn:Disconnect()
				searchKeyConn = nil
			end
			if popOverlay then
				popOverlay()
			end
			Motion.spring(shade, { BackgroundTransparency = 1 }, 7, 1, function()
				if shade and shade.Parent then
					shade:Destroy()
				end
			end)
			Motion.leave(card, {
				shift = Vector2.new(0, -10),
				speed = 8,
				done = function()
					if card and card.Parent then
						card:Destroy()
					end
				end,
			})
		end
		activeSearchClose = closeSearch
		popOverlay = Overlay.Push(closeSearch)
		shade.Activated:Connect(closeSearch)

		local rowButtons = {}
		local matchedItems = {}
		local focusIdx = 1

		local function moveSearchGlow(idx, instant)
			if #rowButtons == 0 then
				Motion.spring(hoverGlow, { BackgroundTransparency = 1 }, 8, 1)
				return
			end
			focusIdx = math.clamp(idx, 1, #rowButtons)
			local y = (focusIdx - 1) * 38
			local goal = { Position = UDim2.fromOffset(0, y), BackgroundTransparency = 0 }
			if instant then
				Motion.set(hoverGlow, goal)
			else
				Motion.spring(hoverGlow, goal, 7.8, 0.88)
			end
			local viewH = scroll.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
			if viewH > 0 then
				if y < scroll.CanvasPosition.Y then
					Motion.spring(scroll, { CanvasPosition = Vector2.new(0, y) }, 7, 1)
				elseif y + 36 > scroll.CanvasPosition.Y + viewH - 12 then
					Motion.spring(scroll, { CanvasPosition = Vector2.new(0, y + 48 - viewH) }, 7, 1)
				end
			end
		end

		local function rebuild(query, instantSize)
			for _, b in ipairs(rowButtons) do
				b:Destroy()
			end
			table.clear(rowButtons)
			table.clear(matchedItems)
			scroll.CanvasPosition = Vector2.zero
			local q = string.lower((query or ""):match("^%s*(.-)%s*$") or "")

			-- Float pinned/favorited controls to the top of Quick Search!
			local ordered = {}
			for _, item in ipairs(entries) do
				if Window._PinnedControls[item.PinKey] then
					table.insert(ordered, item)
				end
			end
			for _, item in ipairs(entries) do
				if not Window._PinnedControls[item.PinKey] then
					table.insert(ordered, item)
				end
			end

			local shown = 0
			for _, item in ipairs(ordered) do
				local hay = string.lower(item.Title .. " " .. item.Sub)
				if q == "" or string.find(hay, q, 1, true) then
					shown += 1
					if shown <= 36 then
						local rowIndex = shown
						local isPinned = Window._PinnedControls[item.PinKey] == true
						local hasToggle = item.ToggleOpt ~= nil

						local rBtn = New("TextButton", {
							Size = UDim2.new(1, 0, 0, 36),
							BackgroundTransparency = 1,
							LayoutOrder = rowIndex,
							ZIndex = 235,
							Parent = listHolder,
						}, {
							Creator.Pad(0, 10, 0, 12),
						})
						local ico = Icons.Image({ Icon = item.Icon, Size = UDim2.fromOffset(15, 15), Colors = { "SubText" } }).IconFrame
						ico.AnchorPoint = Vector2.new(0, 0.5)
						ico.Position = UDim2.new(0, 0, 0.5, 0)
						ico.ZIndex = 236
						ico.Parent = rBtn

						local rightUsed = 28 -- Star pin button width + gap
						if hasToggle then
							rightUsed += 40 -- Mini inline toggle pill + gap
						end

						-- Pin / Favorite Star button (floats control to top of Ctrl+K Quick Search!)
						local starIcon = Icons.Image({
							Icon = "star",
							Size = UDim2.fromOffset(13, 13),
							Colors = { isPinned and "Warning" or "Faint" },
						}).IconFrame
						starIcon.AnchorPoint = Vector2.new(0.5, 0.5)
						starIcon.Position = UDim2.fromScale(0.5, 0.5)
						starIcon.ImageTransparency = isPinned and 0 or 0.35
						starIcon.ZIndex = 238

						local starBtn = New("TextButton", {
							Name = "PinBtn",
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, 0, 0.5, 0),
							Size = UDim2.fromOffset(22, 22),
							BackgroundTransparency = 1,
							Text = "",
							ZIndex = 237,
							Parent = rBtn,
							ThemeTag = { BackgroundColor3 = "Raised" },
						}, {
							Creator.Corner(6),
							starIcon,
						})
						starBtn.MouseEnter:Connect(function()
							if Creator.CanHover() then
								Motion.spring(starBtn, { BackgroundTransparency = 0.2 }, 8, 1)
								Motion.spring(starIcon, { ImageTransparency = 0 }, 8, 1)
							end
						end)
						starBtn.MouseLeave:Connect(function()
							Motion.spring(starBtn, { BackgroundTransparency = 1 }, 6.5, 1)
							if not Window._PinnedControls[item.PinKey] then
								Motion.spring(starIcon, { ImageTransparency = 0.35 }, 6.5, 1)
							end
						end)
						starBtn.Activated:Connect(function()
							if Window._PinnedControls[item.PinKey] then
								Window._PinnedControls[item.PinKey] = nil
							else
								Window._PinnedControls[item.PinKey] = true
							end
							rebuild(box.Text, false)
						end)

						-- Inline mini live Toggle pill (toggle right inside Ctrl+K without closing!)
						local miniSync = nil
						if hasToggle then
							local tOpt = item.ToggleOpt
							local miniKnob = New("Frame", {
								AnchorPoint = Vector2.new(0, 0.5),
								Size = UDim2.fromOffset(12, 12),
								Position = UDim2.new(0, 3, 0.5, 0),
								ZIndex = 239,
								ThemeTag = { BackgroundColor3 = "ToggleSlider" },
							}, { Creator.Round() })

							local miniTrack = New("TextButton", {
								Name = "InlineToggle",
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -28, 0.5, 0),
								Size = UDim2.fromOffset(32, 18),
								Text = "",
								ZIndex = 238,
								Parent = rBtn,
								ThemeTag = { BackgroundColor3 = "Hover" },
							}, {
								Creator.Round(),
								Creator.Stroke("Strong", 0.35, 1, "inner"),
								miniKnob,
							})

							local function syncMini(instant)
								local on = tOpt.Value == true
								local t = Creator.GetTheme()
								local trackCol, knobCol
								if on then
									trackCol, knobCol = Creator.SolidTone(t.Accent, true)
								else
									trackCol, knobCol = t.Hover, t.ToggleSlider
								end
								local kPos = on and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
								if instant or Creator.IsReducedMotion() then
									Motion.set(miniTrack, { BackgroundColor3 = trackCol })
									Motion.set(miniKnob, { BackgroundColor3 = knobCol, Position = kPos })
								else
									Motion.spring(miniTrack, { BackgroundColor3 = trackCol }, 8, 1)
									Motion.spring(miniKnob, { BackgroundColor3 = knobCol, Position = kPos }, 7.5, 0.78)
								end
							end
							syncMini(true)
							miniSync = syncMini

							miniTrack.Activated:Connect(function()
								tOpt:SetValue(not tOpt.Value)
								syncMini(false)
							end)
						end
						item._SyncMini = miniSync

						local subW = hasToggle and 68 or 96
						New("TextLabel", {
							Text = item.Title,
							FontFace = Creator.Font(Enum.FontWeight.Medium),
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Creator.TruncateMode,
							Position = UDim2.fromOffset(24, 0),
							Size = UDim2.new(1, -(24 + rightUsed + subW + 8), 1, 0),
							BackgroundTransparency = 1,
							ZIndex = 236,
							Parent = rBtn,
							ThemeTag = { TextColor3 = "Text" },
						})

						New("TextLabel", {
							Text = isPinned and ("★ " .. item.Sub) or item.Sub,
							FontFace = Creator.Font(Enum.FontWeight.Medium),
							TextSize = 12,
							TextXAlignment = Enum.TextXAlignment.Right,
							TextTruncate = Creator.TruncateMode,
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, -(rightUsed + 4), 0.5, 0),
							Size = UDim2.fromOffset(subW, 17),
							BackgroundTransparency = 1,
							ZIndex = 236,
							Parent = rBtn,
							ThemeTag = { TextColor3 = isPinned and "Warning" or "SubText" },
						})

						rBtn.MouseEnter:Connect(function()
							if Creator.CanHover() then
								moveSearchGlow(rowIndex, false)
							end
						end)
						rBtn.Activated:Connect(function()
							closeSearch()
							item.Jump()
						end)
						table.insert(rowButtons, rBtn)
						table.insert(matchedItems, item)
					end
				end
			end
			emptyLbl.Visible = shown == 0
			moveSearchGlow(1, true)
			local desiredH = math.clamp(58 + math.max(1, math.min(shown, 7)) * 38, 112, 326)
			if instantSize then
				Motion.set(card, { Size = UDim2.fromOffset(440, desiredH) })
			else
				Motion.spring(card, { Size = UDim2.fromOffset(440, desiredH) }, Motion.Preset.Smooth)
			end
		end

		searchKeyConn = UserInputService.InputBegan:Connect(function(input)
			if closed or #matchedItems == 0 then
				return
			end
			if input.KeyCode == Enum.KeyCode.Down then
				moveSearchGlow(focusIdx + 1, false)
			elseif input.KeyCode == Enum.KeyCode.Up then
				moveSearchGlow(focusIdx - 1, false)
			elseif input.KeyCode == Enum.KeyCode.Tab and not UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				local item = matchedItems[focusIdx]
				if item and item.ToggleOpt then
					item.ToggleOpt:SetValue(not item.ToggleOpt.Value)
					if item._SyncMini then
						item._SyncMini(false)
					end
				end
			end
		end)

		box:GetPropertyChangedSignal("Text"):Connect(function()
			rebuild(box.Text)
		end)
		box.FocusLost:Connect(function(entered)
			if entered and matchedItems[focusIdx] then
				local target = matchedItems[focusIdx]
				closeSearch()
				target.Jump()
			end
		end)

		rebuild("", true)
		Motion.spring(shade, { BackgroundTransparency = 0.45 }, 6, 1)
		Motion.enter(card, {
			shift = Vector2.new(0, -14),
			speed = 6.2,
			done = function()
				if not closed and UserInputService.KeyboardEnabled then
					pcall(box.CaptureFocus, box)
				end
			end,
		})
	end

	function Window:PlayUnload(onDone)
		if finishEntrance then
			finishEntrance(true)
			finishEntrance = nil
		end
		local doneCalled = false
		local function finish()
			if doneCalled then
				return
			end
			doneCalled = true
			if type(onDone) == "function" then
				pcall(onDone)
			end
		end

		if Creator.IsReducedMotion() or not Holder or not Holder.Parent or not Holder.Visible then
			finish()
			return
		end

		-- Stop any active drag/resize/content springs and lock input immediately
		ModalUnlock.Modal = false
		local focused = UserInputService:GetFocusedTextBox()
		if focused then
			focused:ReleaseFocus()
		end

		local isDocked = (Window.State == "docked")
		local activeFace = isDocked and Dock or Content
		local hiddenFace = isDocked and Content or Dock
		Motion.unwrap(hiddenFace)
		hiddenFace.Visible = false

		-- Phase 1 (0–110ms): Fade text & controls cleanly INSIDE the opaque matte Body
		-- so zero bright text ever lingers as a ghost over the game world!
		Motion.leave(activeFace, {
			shift = Vector2.new(0, 10),
			speed = 11.5,
			done = function()
				if activeFace and activeFace.Parent then
					activeFace.Visible = false
				end
			end,
		})

		-- Phase 2 (55ms+): Smoothly fold the solid matte shell inward (inverse of opening morph)
		-- while rim & shadow melt away, then fade the empty rounded capsule cleanly to 0.
		local depthFade = Motion.value(1, function(v)
			fadeDepth(v)
		end):tie(Holder)

		task.delay(0.055, function()
			if doneCalled or not Holder or not Holder.Parent then
				return
			end
			local curPos = Holder.Position
			local shrinkSize = isDocked and UDim2.fromOffset(36, 36) or UDim2.fromOffset(56, 56)
			local shrinkRadius = isDocked and 18 or 20
			depthFade:to(0, 7.5, 1)
			Motion.spring(Holder, {
				Size = shrinkSize,
				Position = UDim2.new(curPos.X.Scale, curPos.X.Offset, curPos.Y.Scale, curPos.Y.Offset + 12),
			}, 4.8, 1)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, shrinkRadius) }, 5.5, 1)
		end)

		task.delay(0.13, function()
			if doneCalled or not Body or not Body.Parent then
				return
			end
			if activeFace and activeFace.Parent then
				Motion.unwrap(activeFace)
				activeFace.Visible = false
			end
			Motion.spring(Body, { BackgroundTransparency = 1 }, 7.8, 1, finish)
		end)

		-- Failsafe guarantee so teardown always completes cleanly
		task.delay(0.45, finish)
	end

	function Window:Destroy(Instant)
		Library:Destroy(Instant)
	end

	-- Signature Script Creator Logo Brick -> Window morph entrance!
	if not Creator.IsReducedMotion() then
		entranceActive = true
		Content.Visible = false
		Holder.Size = UDim2.fromOffset(BRICK_SIZE, BRICK_SIZE)
		BodyCorner.CornerRadius = UDim.new(0, 18)
		Body.BackgroundTransparency = 1
		fadeDepth(0)

		local brick = Creator.Studs(BRICK_SIZE, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -54),
			ZIndex = 12,
			Parent = Holder,
		})
		local brickStuds = {}
		for _, child in ipairs(brick.Root:GetChildren()) do
			if child:IsA("Frame") then
				table.insert(brickStuds, { child, child.Size })
				child.Size = UDim2.new()
			end
		end
		brick.Root.BackgroundTransparency = 1
		brick.Root.Rotation = -10

		Motion.spring(brick.Root, { Position = UDim2.fromScale(0.5, 0.5), Rotation = 0 }, 4.2, 0.62)
		Motion.spring(brick.Root, { BackgroundTransparency = 0 }, 8, 1)
		for idx, entry in ipairs(brickStuds) do
			task.delay(0.08 + idx * 0.035, function()
				if entranceActive and entry[1] and entry[1].Parent then
					Motion.spring(entry[1], { Size = entry[2] }, 6.0, 0.52)
				end
			end)
		end

		finishEntrance = function(snapOnly)
			if not entranceActive then
				return
			end
			entranceActive = false
			if not Holder or not Holder.Parent then
				return
			end
			Body.BackgroundTransparency = 0
			for _, entry in ipairs(brickStuds) do
				if entry[1] and entry[1].Parent then
					if snapOnly then
						entry[1].BackgroundTransparency = 1
					else
						Motion.spring(entry[1], {
							BackgroundTransparency = 1,
							Size = UDim2.fromOffset(entry[2].X.Offset * 1.6, entry[2].Y.Offset * 1.6),
						}, 6.5, 1)
					end
				end
			end
			if snapOnly then
				if brick.Root and brick.Root.Parent then
					brick.Root:Destroy()
				end
				Motion.set(Body, { BackgroundColor3 = Creator.GetThemeProperty("Panel") })
				fadeDepth(1)
				return
			end
			Motion.set(Body, { BackgroundColor3 = Creator.GetThemeProperty("Accent") })
			Motion.spring(brick.Root, { BackgroundTransparency = 1 }, 8, 1, function()
				if brick.Root and brick.Root.Parent then
					brick.Root:Destroy()
				end
			end)
			Motion.spring(Body, { BackgroundColor3 = Creator.GetThemeProperty("Panel") }, 4.2, 1)
			fadeDepth(1)
			if Window.State ~= "open" then
				return
			end
			Motion.spring(Holder, { Size = UDim2.fromOffset(currentSize.X, currentSize.Y) }, 3.4, 0.85)
			Motion.spring(BodyCorner, { CornerRadius = UDim.new(0, Creator.Radius.Window) }, 4.5, 1)
			Motion.enter(Content, { shift = Vector2.new(0, 20), delay = 0.12, speed = 4.2 })
		end

		task.delay(0.36, function()
			if finishEntrance then
				finishEntrance(false)
			end
		end)
	end

	return Window
end

end,[18]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(18)
-- Core UI engine: Theme binding & animated transitions, tactile primitives (Sheen, Depth, Roller,
-- Expander, Hint, Drag, Maid), typography, and dynamic positional ordering. Zero TweenService.

local UserInputService = game:GetService("UserInputService")

local _getThreadId = typeof(getthreadidentity) == "function" and getthreadidentity or nil
local _setThreadId = typeof(setthreadidentity) == "function" and setthreadidentity or nil
local _execIdentity = (function()
	if _getThreadId then
		local ok, id = pcall(_getThreadId)
		if ok and type(id) == "number" and id >= 2 then
			return id
		end
	end
	return 8
end)()

local function restoreIdentity()
	if _setThreadId then
		pcall(_setThreadId, _execIdentity)
	end
end

local Root = script.Parent
local Themes = require(Root.Themes)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local Creator = {
	Registry = {},
	Watchers = {},
	Signals = {},
	TransparencyMotors = {},
	Scale = 1,
	Motion = Motion,
	Overlay = Overlay,
}

Creator.TruncateMode = (pcall(function()
	return Enum.TextTruncate.SplitWord
end) and Enum.TextTruncate.SplitWord) or Enum.TextTruncate.AtEnd

-- Touch & hover detection (cached once via PreferredInput listener — zero per-hover pcall closures!)
local okPref, prefInput = pcall(function()
	return UserInputService.PreferredInput
end)
local isTouchPreferred = if okPref
	then prefInput == Enum.PreferredInput.Touch
	else (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
Creator.Touch = isTouchPreferred

if okPref then
	pcall(function()
		local conn = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			local ok, p = pcall(function()
				return UserInputService.PreferredInput
			end)
			if ok then
				isTouchPreferred = (p == Enum.PreferredInput.Touch)
				Creator.Touch = isTouchPreferred
			end
		end)
		table.insert(Creator.Signals, conn)
	end)
end

function Creator.CanHover()
	if isTouchPreferred then
		return false
	end
	return UserInputService.MouseEnabled
end

local function setObjectProp(obj, prop, val)
	obj[prop] = val
end

-- Typography: sharp BuilderSans across clear weights + RobotoMono for numbers, keybinds, and code.
Creator.FontFamily = "rbxasset://fonts/families/BuilderSans.json"

local FontCache = {}
function Creator.Font(Weight, Style)
	Weight = Weight or Enum.FontWeight.Regular
	Style = Style or Enum.FontStyle.Normal
	local key = tostring(Weight) .. "_" .. tostring(Style)
	if not FontCache[key] then
		local ok, f = pcall(Font.new, Creator.FontFamily, Weight, Style)
		FontCache[key] = ok and f or Font.fromEnum(Enum.Font.SourceSans)
	end
	return FontCache[key]
end

local okMono, monoFont = pcall(Font.fromEnum, Enum.Font.RobotoMono)
if not okMono then
	local okInc, incFont = pcall(Font.new, "rbxasset://fonts/families/Inconsolata.json", Enum.FontWeight.Regular)
	monoFont = okInc and incFont or Font.fromEnum(Enum.Font.Code)
end
Creator.MonoFont = monoFont

local MonoFontCache = {}
function Creator.Mono(Weight)
	Weight = Weight or Enum.FontWeight.Regular
	if Weight == Enum.FontWeight.Regular then
		return Creator.MonoFont
	end
	local key = tostring(Weight)
	if not MonoFontCache[key] then
		local ok, f = pcall(Font.new, "rbxasset://fonts/families/RobotoMono.json", Weight)
		if not ok then
			ok, f = pcall(Font.new, "rbxasset://fonts/families/Inconsolata.json", Weight)
		end
		MonoFontCache[key] = ok and f or Creator.MonoFont
	end
	return MonoFontCache[key]
end

Creator.Radius = {
	Window = 16,
	Sheet = 12,
	Card = 11,
	Control = 9,
	Inner = 7,
	Pill = 999,
}

Creator.DefaultProperties = {
	ScreenGui = {
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	},
	Frame = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	},
	ScrollingFrame = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		CanvasSize = UDim2.new(),
	},
	TextLabel = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		TextSize = 15,
	},
	TextButton = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 15,
	},
	TextBox = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 14,
	},
	ImageLabel = {
		BackgroundTransparency = 1,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	},
	ImageButton = {
		BackgroundTransparency = 1,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		AutoButtonColor = false,
	},
	CanvasGroup = {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	},
}

-- Maid ------------------------------------------------------------------------

local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _jobs = {} }, Maid)
end

function Maid.tie(instance)
	local m = Maid.new()
	if instance and typeof(instance) == "Instance" then
		instance.Destroying:Once(function()
			m:clean()
		end)
	end
	return m
end

function Maid:give(job)
	if job ~= nil then
		table.insert(self._jobs, job)
	end
	return job
end

function Maid:clean()
	local jobs = self._jobs
	self._jobs = {}
	for i = #jobs, 1, -1 do
		local job = jobs[i]
		local kind = typeof(job)
		if kind == "RBXScriptConnection" then
			pcall(function()
				job:Disconnect()
			end)
		elseif kind == "Instance" then
			pcall(function()
				job:Destroy()
			end)
		elseif type(job) == "function" then
			pcall(job)
		elseif type(job) == "table" and type(job.Destroy) == "function" then
			pcall(job.Destroy, job)
		end
	end
end

Creator.Maid = Maid

-- Motion compatibility bridge (routes any legacy Creator.Tween straight through analytical springs)

Creator.MotionPresets = {
	Fast = { speed = 8.0, damping = 1.0 },
	Smooth = { speed = 5.4, damping = 1.0 },
	Snappy = { speed = 7.2, damping = 0.86 },
	Spring = { speed = 5.2, damping = 0.82 },
	Entrance = { speed = 4.8, damping = 0.90 },
	Exit = { speed = 7.6, damping = 1.0 },
}

function Creator.IsReducedMotion()
	local ok, lib = pcall(require, Root)
	if ok and type(lib) == "table" and lib.ReducedMotion == true then
		return true
	end
	return Motion.isReduced()
end

function Creator.Tween(Object, Properties, InfoOrSpeed, Damping, Done)
	if not Object or not Properties then
		return nil
	end
	local speed, damping = 5.8, 1.0
	if type(InfoOrSpeed) == "table" and InfoOrSpeed.speed then
		speed = InfoOrSpeed.speed
		damping = InfoOrSpeed.damping or 1.0
	elseif typeof(InfoOrSpeed) == "TweenInfo" then
		local dur = math.max(0.06, InfoOrSpeed.Time)
		speed = math.clamp(1.2 / dur, 3.2, 12)
		damping = 1.0
	elseif type(InfoOrSpeed) == "number" then
		if InfoOrSpeed <= 0.6 then
			speed = math.clamp(1.2 / math.max(0.06, InfoOrSpeed), 3.2, 12)
		else
			speed = InfoOrSpeed
		end
		damping = type(Damping) == "number" and Damping or 1.0
	end
	local finished = false
	local callbacks = {}
	local handle = {
		Cancel = function()
			Motion.cancel(Object)
		end,
		Completed = {
			Connect = function(_, fn)
				if finished then
					task.spawn(fn)
				else
					table.insert(callbacks, fn)
				end
				return { Disconnect = function() end }
			end,
		},
	}
	Motion.spring(Object, Properties, speed, damping, function()
		finished = true
		if type(Done) == "function" then
			task.spawn(Done)
		end
		for _, fn in ipairs(callbacks) do
			task.spawn(fn)
		end
	end)
	return handle
end

-- Colour utilities ------------------------------------------------------------

function Creator.GetLuminance(Color)
	if typeof(Color) ~= "Color3" then
		return 0
	end
	local function ch(c)
		return c <= 0.04045 and (c / 12.92) or (((c + 0.055) / 1.055) ^ 2.4)
	end
	return 0.2126 * ch(Color.R) + 0.7152 * ch(Color.G) + 0.0722 * ch(Color.B)
end

function Creator.IsLightTheme()
	local dark = Creator.GetThemeProperty("Dark")
	if dark ~= nil then
		return not dark
	end
	return Creator.GetLuminance(Creator.GetThemeProperty("Canvas")) > 0.45
end

function Creator.MixColor(A, B, Alpha)
	if typeof(A) ~= "Color3" then
		return B
	end
	if typeof(B) ~= "Color3" then
		return A
	end
	return A:Lerp(B, math.clamp(Alpha or 0.5, 0, 1))
end

function Creator.BoostColor(Color, SatMult, ValMult)
	if typeof(Color) ~= "Color3" then
		return Color
	end
	local h, s, v = Color3.toHSV(Color)
	return Color3.fromHSV(h, math.clamp(s * (SatMult or 1), 0, 1), math.clamp(v * (ValMult or 1), 0, 1))
end

function Creator.ContrastInk(Fill)
	if typeof(Fill) ~= "Color3" then
		return Creator.GetThemeProperty("Text")
	end
	local darkInk = Color3.fromHex("#111216")
	local lightInk = Color3.fromHex("#FFFFFF")
	return Themes.Contrast(darkInk, Fill) >= Themes.Contrast(lightInk, Fill) and darkInk or lightInk
end

-- Computes a rich jewel-toned solid fill paired with crisp high-contrast ink (>= 4.6:1 contrast).
-- Preserves luminous yellow/amber/gold hues (h in [0.085, 0.205]) with crisp dark ink instead of
-- crushing them into muddy brown, while deepening cool/crimson/emerald/violet hues for pure WHITE ink.
function Creator.SolidTone(color, preserveBrightYellow)
	local white = Color3.new(1, 1, 1)
	if typeof(color) ~= "Color3" then
		return Creator.GetThemeProperty("Accent"), white
	end
	local h, s, v = Color3.toHSV(color)
	local isNearWhite = (s <= 0.12 and v > 0.78)
	local isGoldOrAmber = (h >= 0.082 and h <= 0.205 and s > 0.35 and v > 0.68)
	if (preserveBrightYellow and isNearWhite) or isGoldOrAmber then
		-- Keep yellow/amber luminous and crisp instead of muddy ochre-brown
		local cleanFill = color
		if Themes.Contrast(Color3.fromHex("#111216"), cleanFill) < 4.8 then
			cleanFill = Color3.fromHSV(h, math.clamp(s, 0.45, 0.92), math.max(v, 0.84))
		end
		return cleanFill, Creator.ContrastInk(cleanFill)
	end
	if Themes.Contrast(white, color) >= 4.55 then
		return color, white
	end
	local sat = s > 0.14 and math.min(math.max(s * 1.15, 0.72), math.max(s, 0.92)) or s
	for step = 1, 18 do
		local nextV = math.max(0.18, v * (1 - step * 0.042))
		local cand = Color3.fromHSV(h, sat, nextV)
		if Themes.Contrast(white, cand) >= 4.65 then
			return cand, white
		end
	end
	return Color3.fromHSV(h, sat, 0.34), white
end

function Creator.ResolveColor(Color)
	if typeof(Color) == "Color3" then
		return Color
	elseif type(Color) == "string" then
		local cleaned = Color:gsub("^#", "")
		if #cleaned == 6 then
			local ok, parsed = pcall(Color3.fromHex, cleaned)
			if ok and typeof(parsed) == "Color3" then
				return parsed
			end
		end
	elseif type(Color) == "table" and Color[1] and Color[2] and Color[3] then
		return Color3.fromRGB(Color[1], Color[2], Color[3])
	end
	return nil
end

-- Clipboard helper (never reports success unless setclipboard/toclipboard actually succeeded)
function Creator.TryCopy(text)
	local fn = (typeof(setclipboard) == "function" and setclipboard)
		or (typeof(toclipboard) == "function" and toclipboard)
	if fn then
		local ok = pcall(fn, tostring(text or ""))
		if ok then
			return true
		end
	end
	return false
end

-- Theme registry & live spring-animated switching -----------------------------

local ActiveThemeCache = nil
local CachedThemeKey = ""

local function GetActiveTheme()
	local ok, lib = pcall(require, Root)
	local themeName = (ok and type(lib) == "table" and lib.Theme) or "Dark"
	local accentName = (ok and type(lib) == "table" and lib.Accent) or "Theme"
	local key = tostring(themeName) .. "|" .. tostring(accentName)
	if ActiveThemeCache and CachedThemeKey == key then
		return ActiveThemeCache
	end
	CachedThemeKey = key
	ActiveThemeCache = Themes.Resolve(themeName, accentName)
	return ActiveThemeCache
end

function Creator.GetTheme()
	return GetActiveTheme()
end

function Creator.GetThemeProperty(Property)
	local t = GetActiveTheme()
	if t[Property] ~= nil then
		return t[Property]
	end
	return Themes.Dark[Property]
end

function Creator.Hex(Property)
	local c = Creator.GetThemeProperty(Property)
	if typeof(c) == "Color3" then
		return "#" .. c:ToHex()
	end
	return "#F0F1F4"
end

function Creator.AddThemeObject(Object, Properties)
	if not Object or not Properties then
		return Object
	end
	local existing = Creator.Registry[Object]
	if not existing then
		existing = { Object = Object, Properties = {} }
		Creator.Registry[Object] = existing
		if typeof(Object) == "Instance" then
			Object.Destroying:Once(function()
				Creator.Registry[Object] = nil
			end)
		end
	end
	for Property, ColorIdx in next, Properties do
		existing.Properties[Property] = ColorIdx
		if type(ColorIdx) == "function" then
			pcall(ColorIdx, Creator.GetThemeProperty)
		else
			pcall(setObjectProp, Object, Property, Creator.GetThemeProperty(ColorIdx))
		end
	end
	return Object
end

function Creator.OverrideTag(Object, Properties)
	if not Object then
		return
	end
	local existing = Creator.Registry[Object]
	if not existing then
		existing = { Object = Object, Properties = {} }
		Creator.Registry[Object] = existing
		if typeof(Object) == "Instance" then
			Object.Destroying:Once(function()
				Creator.Registry[Object] = nil
			end)
		end
	end
	for Property, ColorIdx in next, Properties do
		existing.Properties[Property] = ColorIdx
		if type(ColorIdx) == "function" then
			pcall(ColorIdx, Creator.GetThemeProperty)
		elseif ColorIdx ~= nil then
			pcall(setObjectProp, Object, Property, Creator.GetThemeProperty(ColorIdx))
		end
	end
end

-- Script Creator's Theme.paint: switches a bound property to a new theme token or Color3 with a smooth spring.
function Creator.Paint(Object, Property, TokenOrColor, Speed, Instant)
	if not Object then
		return
	end
	local targetColor
	if typeof(TokenOrColor) == "Color3" then
		targetColor = TokenOrColor
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
	elseif type(TokenOrColor) == "string" then
		local existing = Creator.Registry[Object]
		if existing and existing.Properties and existing.Properties[Property] == TokenOrColor then
			-- Still verify visual matches if not animating
			targetColor = Creator.GetThemeProperty(TokenOrColor)
		else
			if not existing then
				existing = { Object = Object, Properties = {} }
				Creator.Registry[Object] = existing
				if typeof(Object) == "Instance" then
					Object.Destroying:Once(function()
						Creator.Registry[Object] = nil
					end)
				end
			end
			existing.Properties[Property] = TokenOrColor
			targetColor = Creator.GetThemeProperty(TokenOrColor)
		end
	end

	if targetColor ~= nil then
		if Instant or Creator.IsReducedMotion() then
			Motion.set(Object, { [Property] = targetColor })
		else
			Motion.spring(Object, { [Property] = targetColor }, Speed or 7.0, 1.0)
		end
	end
end

-- Runs `callback(theme)` immediately and on every theme/accent/scale change until `instance` is destroyed.
function Creator.Watch(instance, callback)
	if not instance or type(callback) ~= "function" then
		return
	end
	local list = Creator.Watchers[instance]
	if not list then
		list = {}
		Creator.Watchers[instance] = list
		if typeof(instance) == "Instance" then
			instance.Destroying:Once(function()
				Creator.Watchers[instance] = nil
			end)
		end
	end
	table.insert(list, callback)
	pcall(callback, GetActiveTheme())
end

function Creator.Watching()
	local count = 0
	for _ in next, Creator.Registry do
		count += 1
	end
	for _ in next, Creator.Watchers do
		count += 1
	end
	return count
end

function Creator.ApplyCustomColor(Object, Property, CustomColor, FallbackThemeTag, Animate)
	if not Object then
		return
	end
	local Resolved = Creator.ResolveColor(CustomColor)
	if Resolved then
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
		if Animate then
			Motion.spring(Object, { [Property] = Resolved }, 7.0, 1.0)
		else
			Motion.set(Object, { [Property] = Resolved })
		end
	elseif FallbackThemeTag then
		if Animate then
			Creator.Paint(Object, Property, FallbackThemeTag, 7.0)
		else
			Creator.OverrideTag(Object, { [Property] = FallbackThemeTag })
		end
	end
end

-- Smoothly animates visible registered UI elements to the new theme/accent via analytical Color3 springs,
-- while snapping off-screen / hidden-tab descendants instantly (cuts ~75% of theme-switch springs!).
function Creator.UpdateTheme(Instant)
	ActiveThemeCache = nil
	CachedThemeKey = ""
	local t = GetActiveTheme()
	local reduced = Instant == true or Creator.IsReducedMotion()

	local visCache = {}
	local function isVisibleInTree(obj)
		local cached = visCache[obj]
		if cached ~= nil then
			return cached
		end
		local cur = obj
		local chain = {}
		local vis = true
		while cur do
			local c = visCache[cur]
			if c ~= nil then
				vis = c
				break
			end
			table.insert(chain, cur)
			if cur:IsA("GuiObject") and not cur.Visible then
				vis = false
				break
			elseif cur:IsA("LayerCollector") then
				vis = cur.Enabled
				break
			end
			cur = cur.Parent
		end
		for _, node in ipairs(chain) do
			visCache[node] = vis
		end
		return vis
	end

	for inst, data in next, Creator.Registry do
		if typeof(inst) == "Instance" and inst.Parent ~= nil then
			local shouldAnimate = (not reduced) and isVisibleInTree(inst)
			for prop, token in next, data.Properties do
				if type(token) == "function" then
					pcall(token, Creator.GetThemeProperty, t)
				elseif token ~= nil then
					local val = t[token]
					if val == nil then
						val = Themes.Dark[token]
					end
					if val ~= nil then
						if shouldAnimate and typeof(val) == "Color3" then
							Motion.spring(inst, { [prop] = val }, Motion.Preset.Theme)
						else
							pcall(setObjectProp, inst, prop, val)
						end
					end
				end
			end
		elseif typeof(inst) == "Instance" and inst.Parent == nil then
			-- Wait for Destroying or clean only dead orphans safely
		end
	end

	-- Snapshot watchers so callbacks may safely mount/destroy instances
	local queue = {}
	for inst, list in next, Creator.Watchers do
		if typeof(inst) ~= "Instance" or inst.Parent ~= nil then
			for _, fn in ipairs(list) do
				table.insert(queue, fn)
			end
		end
	end
	for _, fn in ipairs(queue) do
		task.spawn(fn, t)
	end

	for _, Motor in ipairs(Creator.TransparencyMotors) do
		if Motor and Motor.jump then
			Motor:jump(t.ElementTransparency or 0)
		end
	end
end

-- Signals ---------------------------------------------------------------------

function Creator.AddSignal(Signal, Function)
	local Conn = Signal:Connect(Function)
	table.insert(Creator.Signals, Conn)
	return Conn
end

function Creator.Disconnect()
	for i = #Creator.Signals, 1, -1 do
		local conn = table.remove(Creator.Signals, i)
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(Creator.TransparencyMotors)
	table.clear(Creator.Registry)
	table.clear(Creator.Watchers)
	Motion.stopAll()
	Overlay.Cleanup()
end

-- Dynamic container ordering (Before / After / Index / LayoutOrder) -----------

Creator.OrderStep = 100
Creator._ContainerOrders = setmetatable({}, { __mode = "k" })

function Creator.ResolveOrderTarget(Target)
	if typeof(Target) == "Instance" then
		return Target
	elseif type(Target) == "table" then
		return Target.Root or Target.Frame or Target._OrderFrame
	end
	return nil
end

function Creator.GetOrderedChildren(Container)
	local List = {}
	if not Container then
		return List
	end
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" and not string.match(Child.Name, "^_") then
			table.insert(List, Child)
		end
	end
	table.sort(List, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return tostring(a) < tostring(b)
	end)
	return List
end

function Creator.ReindexContainer(Container, OrderedList)
	local List = OrderedList or Creator.GetOrderedChildren(Container)
	for i, Child in ipairs(List) do
		Child.LayoutOrder = i * Creator.OrderStep
	end
	Creator._ContainerOrders[Container] = #List * Creator.OrderStep
	return List
end

function Creator.ApplyOrder(Container, GuiObject, Config)
	if not Container or not GuiObject then
		return
	end
	Config = type(Config) == "table" and Config or {}

	if type(Config.LayoutOrder) == "number" and Config.Before == nil and Config.After == nil and Config.Index == nil then
		GuiObject.LayoutOrder = Config.LayoutOrder
		local currentMax = Creator._ContainerOrders[Container] or 0
		if Config.LayoutOrder > currentMax then
			Creator._ContainerOrders[Container] = Config.LayoutOrder
		end
		return
	end

	local Siblings = {}
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child ~= GuiObject and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" and not string.match(Child.Name, "^_") then
			table.insert(Siblings, Child)
		end
	end
	table.sort(Siblings, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return tostring(a) < tostring(b)
	end)

	local InsertPos = #Siblings + 1
	if Config.Before ~= nil then
		local TargetGui = Creator.ResolveOrderTarget(Config.Before)
		if TargetGui then
			for i, Sib in ipairs(Siblings) do
				if Sib == TargetGui then
					InsertPos = i
					break
				end
			end
		end
	elseif Config.After ~= nil then
		local TargetGui = Creator.ResolveOrderTarget(Config.After)
		if TargetGui then
			for i, Sib in ipairs(Siblings) do
				if Sib == TargetGui then
					InsertPos = i + 1
					break
				end
			end
		end
	elseif type(Config.Index) == "number" then
		InsertPos = math.clamp(math.floor(Config.Index), 1, #Siblings + 1)
	end

	table.insert(Siblings, InsertPos, GuiObject)
	Creator.ReindexContainer(Container, Siblings)
end

function Creator.AttachOrderMethods(Obj, GuiObject)
	if type(Obj) ~= "table" or not GuiObject then
		return Obj
	end
	Obj._OrderFrame = GuiObject

	if not Obj.MoveBefore then
		function Obj:MoveBefore(Target)
			if GuiObject and GuiObject.Parent then
				Creator.ApplyOrder(GuiObject.Parent, GuiObject, { Before = Target })
			end
			return Obj
		end
	end
	if not Obj.MoveAfter then
		function Obj:MoveAfter(Target)
			if GuiObject and GuiObject.Parent then
				Creator.ApplyOrder(GuiObject.Parent, GuiObject, { After = Target })
			end
			return Obj
		end
	end
	if not Obj.SetOrder then
		function Obj:SetOrder(OrderOrIndex, IsIndex)
			if GuiObject and GuiObject.Parent then
				if IsIndex then
					Creator.ApplyOrder(GuiObject.Parent, GuiObject, { Index = OrderOrIndex })
				else
					GuiObject.LayoutOrder = OrderOrIndex
				end
			end
			return Obj
		end
	end
	if not Obj.GetOrder then
		function Obj:GetOrder()
			return GuiObject and GuiObject.LayoutOrder or 0
		end
	end
	if not Obj.SetVisible then
		function Obj:SetVisible(Visible)
			if GuiObject then
				GuiObject.Visible = not not Visible
			end
			return Obj
		end
	end
	return Obj
end

-- Instance factory & primitives -----------------------------------------------

function Creator.New(ClassName, Properties, Children)
	local Object = Instance.new(ClassName)

	for prop, val in next, Creator.DefaultProperties[ClassName] or {} do
		Object[prop] = val
	end

	if ClassName == "TextLabel" or ClassName == "TextButton" or ClassName == "TextBox" then
		Object.FontFace = Creator.Font(Enum.FontWeight.Regular)
	elseif ClassName == "ScrollingFrame" then
		Creator.AddThemeObject(Object, { ScrollBarImageColor3 = "Strong" })
	end

	local parent = nil
	local themeTag = nil
	for prop, val in next, Properties or {} do
		if prop == "Parent" then
			parent = val
		elseif prop == "ThemeTag" then
			themeTag = val
		else
			Object[prop] = val
		end
	end

	for _, child in next, Children or {} do
		child.Parent = Object
	end

	if themeTag then
		Creator.AddThemeObject(Object, themeTag)
	end

	if parent then
		Object.Parent = parent
	end

	return Object
end

function Creator.Corner(radius)
	return Creator.New("UICorner", { CornerRadius = UDim.new(0, radius or Creator.Radius.Control) })
end

function Creator.Round()
	return Creator.New("UICorner", { CornerRadius = UDim.new(1, 0) })
end

function Creator.Pad(top, right, bottom, left)
	right = right or top
	bottom = bottom or top
	left = left or right
	return Creator.New("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
	})
end

function Creator.List(axis, gap, cross, main)
	local horiz = axis == "x"
	return Creator.New("UIListLayout", {
		FillDirection = horiz and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = horiz and (cross or Enum.VerticalAlignment.Center) or (main or Enum.VerticalAlignment.Top),
		HorizontalAlignment = horiz and (main or Enum.HorizontalAlignment.Left) or (cross or Enum.HorizontalAlignment.Left),
	})
end

local HAS_STROKE_POS, STROKE_POS = pcall(function()
	return Enum.BorderStrokePosition
end)

-- Inner-positioned UIStroke by default so clipping containers NEVER slice left/right/top/bottom focus rings.
function Creator.Stroke(role, transparency, thickness, position)
	local baseThick = thickness or 1
	local stroke = Creator.New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = transparency ~= nil and transparency or 0,
		Thickness = math.max(1, baseThick / math.max(Creator.Scale, 0.5)),
	})
	if HAS_STROKE_POS and STROKE_POS then
		pcall(function()
			stroke.BorderStrokePosition = position == "outer" and STROKE_POS.Outer
				or position == "center" and STROKE_POS.Center
				or STROKE_POS.Inner
		end)
	end
	if role then
		Creator.AddThemeObject(stroke, { Color = role })
	end
	return stroke
end

-- Three quiet native depth cues for floating surfaces (window, menus, modals, pill):
-- 1) Top-lit 1px inner rim gradient (Strong -> Line); inner so CanvasGroup fades never clip it
-- 2) Tight contact shadow (UIShadow or soft 9-slice fallback)
-- 3) Soft ambient shadow
-- Returns fade(alpha) where alpha in [0, 1].
function Creator.Depth(surface, options)
	options = options or {}
	local rim = Creator.Stroke(nil, 0, 1, "inner")
	local rimGrad = Creator.New("UIGradient", { Rotation = 90, Parent = rim })

	local useUIShadow = options.useUIShadow ~= false
	local okShadow, contact, ambient = false, nil, nil
	if useUIShadow then
		okShadow, contact = pcall(function()
			return Creator.New("UIShadow", {
				Name = "_ContactShadow",
				BlurRadius = UDim.new(0, 8),
				Offset = UDim2.fromOffset(0, 2),
				ZIndex = -1,
			})
		end)
		if okShadow and contact then
			local okAmb, amb = pcall(function()
				return Creator.New("UIShadow", {
					Name = "_AmbientShadow",
					BlurRadius = UDim.new(0, 38),
					Offset = UDim2.fromOffset(0, 14),
					ZIndex = -2,
				})
			end)
			if okAmb and amb then
				ambient = amb
			else
				okShadow = false
				pcall(function()
					contact:Destroy()
				end)
			end
		end
	end

	local sliceShadow = nil
	if not okShadow then
		sliceShadow = Creator.New("ImageLabel", {
			Name = "_DropShadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(1, 86, 1, 86),
			Image = "rbxassetid://6014261993",
			ImageColor3 = Color3.new(0, 0, 0),
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(49, 49, 450, 450),
			ZIndex = 0,
		})
	end

	local alpha = 1
	local function paint(t)
		t = t or GetActiveTheme()
		rim.Color = Color3.new(1, 1, 1)
		rim.Transparency = 1 - alpha
		rimGrad.Color = ColorSequence.new(t.Strong, t.Line)
		if okShadow and contact and ambient then
			contact.Color = Color3.new(0, 0, 0)
			ambient.Color = Color3.new(0, 0, 0)
			contact.Transparency = 1 - alpha * (1 - t.Shadow) * 0.72
			ambient.Transparency = 1 - alpha * (1 - t.Shadow)
		elseif sliceShadow then
			sliceShadow.ImageTransparency = 1 - alpha * (1 - t.Shadow)
		end
	end

	rim.Parent = surface
	if okShadow and contact and ambient then
		contact.Parent = surface
		ambient.Parent = surface
	elseif sliceShadow then
		sliceShadow.Parent = options.shadowParent or surface
	end

	Creator.Watch(surface, paint)
	return function(val)
		alpha = math.clamp(val, 0, 1)
		paint()
	end, rim
end

-- Clean uniform hover/press color transition directly on a button face (respects UICorner cleanly!).
-- Keeps the exact Sheen API (`move`, `hover`, `press`, `repaint`, `draw`) with zero moving spotlight beam.
function Creator.Sheen(surface, restResolver, highResolver)
	local function resolveColor(spec, t)
		if type(spec) == "function" then
			return spec(t)
		elseif typeof(spec) == "Color3" then
			return spec
		elseif type(spec) == "string" then
			return t[spec] or Themes.Dark[spec] or t.Raised
		end
		return t.Raised
	end

	local restSpec, highSpec = restResolver, highResolver
	local strength = 0

	local function draw(t)
		t = t or GetActiveTheme()
		local from = resolveColor(restSpec, t)
		local to = resolveColor(highSpec, t)
		if strength <= 0.005 then
			surface.BackgroundColor3 = from
		else
			surface.BackgroundColor3 = from:Lerp(to, math.clamp(strength, 0, 1))
		end
	end

	Creator.Watch(surface, draw)

	local lightSpring = Motion.value(0, function(v)
		strength = v
		draw()
	end):tie(surface)

	return {
		move = function(_)
			-- Intentionally no-op: uniform hover fill without a moving cursor light beam.
		end,
		hover = function(on)
			lightSpring:to(on and 0.65 or 0, 6.5, 1)
		end,
		press = function(_)
			lightSpring:jump(1)
			lightSpring:to(Creator.CanHover() and 0.65 or 0, 4.5, 1)
		end,
		repaint = function(newRest, newHigh)
			if newRest ~= nil then
				restSpec = newRest
			end
			if newHigh ~= nil then
				highSpec = newHigh
			end
			draw()
		end,
		draw = draw,
	}
end

-- Reusable Tactile Gliding Keycap Pill (100% symmetric sculpted face with multi-stop vertical bevel
-- + top-lit 1px inner rim + bouncy horizontal spring glide + centered micro-inset press feedback).
-- Powers CardGrid filters, SubTabs, TopTabs, and Segmented controls with unified craft.
function Creator.TactilePill(parent, options)
	options = options or {}
	local radius = options.Radius or 7
	local z = options.ZIndex or 1

	local root = Creator.New("Frame", {
		Name = options.Name or "TactilePill",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(40, 26),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = z,
		Parent = parent,
	})

	local stroke = Creator.Stroke(nil, 0, 1, "inner")
	Creator.New("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(234, 234, 240)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 210, 220)),
		}),
		Parent = stroke,
	})

	local faceGrad = Creator.New("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.18, Color3.fromRGB(246, 246, 250)),
			ColorSequenceKeypoint.new(0.84, Color3.fromRGB(232, 232, 238)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 214, 222)),
		}),
	})

	local face = Creator.New("Frame", {
		Name = "Face",
		Position = UDim2.new(),
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
		Parent = root,
	}, {
		Creator.Corner(radius),
		stroke,
		faceGrad,
	})

	local currentTone = nil
	local useAccentTone = options.UseAccent == true
	local softTone = options.SoftTone == true

	local function resolveColors(t)
		t = t or GetActiveTheme()
		if currentTone then
			if softTone then
				local baseSurf = t.Dark and t.Panel or t.Raised
				local fill = baseSurf:Lerp(currentTone, t.Dark and 0.24 or 0.16)
				local rim = t.Line:Lerp(currentTone, t.Dark and 0.58 or 0.48)
				return fill, rim, t.Dark and 0.08 or 0.12, true
			end
			local fill = Creator.SolidTone(currentTone, false)
			local rim = fill:Lerp(Color3.new(1, 1, 1), 0.26)
			return fill, rim, 0.20, true
		elseif useAccentTone then
			local fill = Creator.SolidTone(t.Accent, t.Dark and Themes.Contrast(Color3.new(1, 1, 1), t.Accent) < 2.4)
			local rim = fill:Lerp(Color3.new(1, 1, 1), 0.24)
			return fill, rim, 0.30, true
		else
			local fill = t.Dark and t.Hover:Lerp(t.Text, 0.04) or t.Raised
			local rim = t.Dark and t.Strong:Lerp(t.Text, 0.06) or t.Strong:Lerp(t.Line, 0.35)
			return fill, rim, t.Dark and 0.24 or 0.14, false
		end
	end

	local function applyColors(instant)
		local t = GetActiveTheme()
		local fill, rim, rimTrans, colored = resolveColors(t)
		if colored and not softTone then
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(248, 248, 252)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(228, 228, 236)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 212)),
			})
		elseif t.Dark then
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(246, 246, 250)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(232, 232, 238)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 214, 222)),
			})
		else
			faceGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.18, Color3.fromRGB(252, 252, 254)),
				ColorSequenceKeypoint.new(0.84, Color3.fromRGB(244, 244, 248)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 238)),
			})
		end
		if instant or Creator.IsReducedMotion() then
			Motion.set(face, { BackgroundColor3 = fill })
			Motion.set(stroke, { Color = rim, Transparency = rimTrans })
		else
			Motion.spring(face, { BackgroundColor3 = fill }, 7.5, 1)
			Motion.spring(stroke, { Color = rim, Transparency = rimTrans }, 7.5, 1)
		end
	end

	Creator.Watch(root, function()
		applyColors(true)
	end)

	local pill = {
		Root = root,
		Face = face,
		Stroke = stroke,
	}
	local glidingUntil = 0

	function pill:SetTone(colorOrNil, instant)
		currentTone = Creator.ResolveColor(colorOrNil)
		local snap = instant and (os.clock() >= glidingUntil)
		applyColors(snap)
	end

	function pill:MoveTo(x, y, w, h, instant)
		if w <= 0 or h <= 0 then
			return
		end
		local wasHidden = not root.Visible
		root.Visible = true
		local goal = {
			Position = UDim2.fromOffset(math.round(x), math.round(y)),
			Size = UDim2.fromOffset(math.round(w), math.round(h)),
		}
		if Creator.IsReducedMotion() or wasHidden then
			Motion.set(root, goal)
			return
		end
		if instant then
			-- Never cancel an active horizontal glide when a layout/reflow signal fires mid-flight!
			if os.clock() < glidingUntil then
				Motion.spring(root, goal, 5.2, 0.78)
			else
				Motion.set(root, goal)
			end
		else
			glidingUntil = os.clock() + 0.55
			Motion.spring(root, goal, 5.2, 0.78)
		end
	end

	function pill:Press(down)
		restoreIdentity()
		if Creator.IsReducedMotion() then
			pcall(setObjectProp, face, "Position", UDim2.new())
			pcall(setObjectProp, face, "Size", UDim2.fromScale(1, 1))
			return
		end
		if down then
			Motion.spring(face, {
				Position = UDim2.fromOffset(1, 1),
				Size = UDim2.new(1, -2, 1, -2),
			}, 14, 1)
		else
			Motion.spring(face, {
				Position = UDim2.new(),
				Size = UDim2.fromScale(1, 1),
			}, 7.0, 0.72)
		end
	end

	function pill:Hide()
		root.Visible = false
	end

	return pill
end

-- Script Creator's single-line rolling text label (rolls cleanly upward/downward when text changes).
function Creator.Roller(options)
	options = options or {}
	local holder = Creator.New("Frame", {
		Name = options.Name or "Roller",
		Size = options.Size or UDim2.new(1, 0, 0, 24),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = options.ZIndex or 2,
		Parent = options.Parent,
	})

	local current = nil
	local shown = nil
	local currentColor = options.Color

	local function set(text, customColor, direction, instant)
		text = tostring(text or "")
		local colorChanged = customColor ~= currentColor
		if text == shown and not colorChanged then
			return
		end
		shown = text
		currentColor = customColor
		local dir = direction or 1

		local fresh = Creator.New("TextLabel", {
			Text = text,
			RichText = options.RichText ~= false,
			FontFace = Creator.Font(options.Weight or Enum.FontWeight.Bold),
			TextSize = options.TextSize or 18,
			TextXAlignment = options.Align or Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = (options.ZIndex or 2) + 1,
			Parent = holder,
			ThemeTag = not customColor and { TextColor3 = options.ColorRole or "Text" } or nil,
		})
		if customColor then
			fresh.TextColor3 = customColor
		end

		if current and not instant and not Creator.IsReducedMotion() then
			local old = current
			fresh.Position = UDim2.fromScale(0, 0.75 * dir)
			fresh.TextTransparency = 1
			Motion.spring(old, { Position = UDim2.fromScale(0, -0.75 * dir), TextTransparency = 1 }, 6.0, 1, function()
				if old and old.Parent then
					old:Destroy()
				end
			end)
			Motion.spring(fresh, { Position = UDim2.new(), TextTransparency = 0 }, 5.8, 1)
		elseif current then
			current:Destroy()
		end
		current = fresh
	end

	if options.Text then
		set(options.Text, options.Color, 1, true)
	end

	return {
		Root = holder,
		Set = set,
		Label = function()
			return current
		end,
	}
end

-- Per-character vertical rolling / odometer number display (digits slide smoothly upward on increase,
-- downward on decrease; unchanged characters remain rock-steady with zero flicker & zero CanvasGroup blur).
local function parseNumericMagnitude(str)
	if type(str) == "number" then
		return str
	end
	local cleaned = tostring(str or ""):gsub(",", ""):gsub("^%s+", ""):gsub("%s+$", "")
	local numStr, suffix = string.match(cleaned, "([%+%-]?%d+%.?%d*)%s*([kKmMbBtT%%]?)")
	local n = tonumber(numStr)
	if not n then
		return nil
	end
	local lo = string.lower(suffix or "")
	local mult = 1
	if lo == "k" then
		mult = 1e3
	elseif lo == "m" then
		mult = 1e6
	elseif lo == "b" then
		mult = 1e9
	elseif lo == "t" then
		mult = 1e12
	end
	return n * mult
end

local function splitChars(str)
	local chars = {}
	local s = tostring(str or "")
	local i = 1
	local len = #s
	while i <= len do
		local ok, nextPos = pcall(utf8.offset, s, 2, i)
		if ok and nextPos and nextPos > i then
			table.insert(chars, string.sub(s, i, nextPos - 1))
			i = nextPos
		else
			table.insert(chars, string.sub(s, i, i))
			i += 1
		end
	end
	return chars
end

function Creator.NumberRoller(options)
	options = options or {}
	local textSize = options.TextSize or 20
	local lineHeight = options.Height or math.max(textSize + 6, 26)
	local fontFace = options.FontFace or Creator.Mono(options.Weight or Enum.FontWeight.Bold)
	local align = options.Align or Enum.TextXAlignment.Left
	local horizAlign = align == Enum.TextXAlignment.Center and Enum.HorizontalAlignment.Center
		or (align == Enum.TextXAlignment.Right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	local zBase = options.ZIndex or 5
	local colorRole = options.ColorRole or "Text"
	local currentColor = options.Color
	local autoWidth = options.AutoWidth == true

	local holder = Creator.New("Frame", {
		Name = options.Name or "NumberRoller",
		Size = autoWidth and UDim2.fromOffset(0, lineHeight) or (options.Size or UDim2.new(1, 0, 0, lineHeight)),
		AutomaticSize = autoWidth and Enum.AutomaticSize.X or Enum.AutomaticSize.None,
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = zBase,
		Parent = options.Parent,
	})

	local activeRow = nil
	local activeSlots = {}
	local activeChars = {}
	local shownText = nil
	local shownMag = nil
	local outgoingRows = {}

	local function makeGlyphLabel(ch, parent, color)
		local lbl = Creator.New("TextLabel", {
			Text = ch,
			FontFace = fontFace,
			TextSize = textSize,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = zBase + 2,
			Parent = parent,
			ThemeTag = not color and { TextColor3 = colorRole } or nil,
		})
		if color then
			lbl.TextColor3 = color
		end
		return lbl
	end

	local function buildCharRow(chars, color, enterDir, animateIn)
		local row = Creator.New("Frame", {
			Name = "DigitRow",
			Size = autoWidth and UDim2.fromOffset(0, lineHeight) or UDim2.fromScale(1, 1),
			AutomaticSize = autoWidth and Enum.AutomaticSize.X or Enum.AutomaticSize.None,
			BackgroundTransparency = 1,
			ZIndex = zBase + 1,
			Parent = holder,
		}, {
			Creator.List("x", 0, Enum.VerticalAlignment.Center, horizAlign),
		})

		local slots = {}
		for idx, ch in ipairs(chars) do
			local slot = Creator.New("Frame", {
				Name = "Char_" .. tostring(idx),
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				LayoutOrder = idx,
				ZIndex = zBase + 1,
				Parent = row,
			})
			local sizer = Creator.New("TextLabel", {
				Name = "_Sizer",
				Text = ch,
				FontFace = fontFace,
				TextSize = textSize,
				TextTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ZIndex = zBase + 1,
				Parent = slot,
			})
			local lbl = makeGlyphLabel(ch, slot, color)
			if animateIn and not Creator.IsReducedMotion() then
				lbl.Position = UDim2.fromScale(0, 0.9 * enterDir)
				lbl.TextTransparency = 1
				local speed = math.clamp(6.0 - (idx - 1) * 0.35, 4.2, 6.2)
				Motion.spring(lbl, { Position = UDim2.new(), TextTransparency = 0 }, speed, 0.84)
			end
			slots[idx] = { Slot = slot, Sizer = sizer, Label = lbl, Char = ch }
		end
		return row, slots
	end

	local function applyColorToActive(color)
		currentColor = color
		for _, slot in ipairs(activeSlots) do
			if slot.Label and slot.Label.Parent then
				if color then
					if Creator.Registry[slot.Label] and Creator.Registry[slot.Label].Properties then
						Creator.Registry[slot.Label].Properties.TextColor3 = nil
					end
					Motion.spring(slot.Label, { TextColor3 = color }, 7.0, 1.0)
				else
					Creator.Paint(slot.Label, "TextColor3", colorRole, 7.0)
				end
			end
		end
	end

	local function set(nextText, customColor, direction, instant)
		nextText = tostring(nextText ~= nil and nextText or "--")
		local effectiveColor = customColor ~= nil and customColor or currentColor
		local textSame = (nextText == shownText)
		if textSame then
			if effectiveColor ~= currentColor then
				applyColorToActive(effectiveColor)
			end
			return
		end

		local nextMag = parseNumericMagnitude(nextText)
		local dir = direction
		if dir == nil then
			if nextMag ~= nil and shownMag ~= nil and nextMag ~= shownMag then
				dir = nextMag > shownMag and 1 or -1
			else
				dir = 1
			end
		end

		local nextChars = splitChars(nextText)
		local snap = instant == true or Creator.IsReducedMotion() or activeRow == nil
		shownText = nextText
		shownMag = nextMag
		currentColor = effectiveColor

		-- Fast path: same character count -> animate ONLY changed digit columns with smooth wave!
		if not snap and #nextChars == #activeChars and #activeSlots == #nextChars then
			local changedCount = 0
			for idx, ch in ipairs(nextChars) do
				local slotInfo = activeSlots[idx]
				if slotInfo.Char ~= ch then
					changedCount += 1
					local oldLbl = slotInfo.Label
					slotInfo.Char = ch
					slotInfo.Sizer.Text = ch

					local fresh = makeGlyphLabel(ch, slotInfo.Slot, effectiveColor)
					fresh.Position = UDim2.fromScale(0, 0.9 * dir)
					fresh.TextTransparency = 1
					slotInfo.Label = fresh

					local speed = math.clamp(6.0 - (changedCount - 1) * 0.42, 4.1, 6.2)
					if oldLbl and oldLbl.Parent then
						Motion.spring(oldLbl, {
							Position = UDim2.fromScale(0, -0.9 * dir),
							TextTransparency = 1,
						}, 6.6, 1.0, function()
							if oldLbl and oldLbl.Parent then
								oldLbl:Destroy()
							end
						end)
					end
					Motion.spring(fresh, {
						Position = UDim2.new(),
						TextTransparency = 0,
					}, speed, 0.82)
				elseif effectiveColor ~= nil and slotInfo.Label and slotInfo.Label.Parent then
					slotInfo.Label.TextColor3 = effectiveColor
				end
			end
			activeChars = nextChars
			return
		end

		-- Length changed (or initial mount): cleanly roll previous row out and roll new row in!
		if activeRow and activeRow.Parent then
			if snap then
				activeRow:Destroy()
			else
				local oldRow = activeRow
				table.insert(outgoingRows, oldRow)
				if #outgoingRows > 2 then
					local stale = table.remove(outgoingRows, 1)
					if stale and stale.Parent then
						stale:Destroy()
					end
				end
				for _, s in ipairs(activeSlots) do
					if s.Label and s.Label.Parent then
						Motion.spring(s.Label, {
							Position = UDim2.fromScale(0, -0.9 * dir),
							TextTransparency = 1,
						}, 6.8, 1.0)
					end
				end
				Motion.spring(oldRow, { Position = UDim2.fromOffset(0, -math.round(lineHeight * 0.35 * dir)) }, 6.8, 1.0, function()
					local pos = table.find(outgoingRows, oldRow)
					if pos then
						table.remove(outgoingRows, pos)
					end
					if oldRow and oldRow.Parent then
						oldRow:Destroy()
					end
				end)
			end
		end

		activeRow, activeSlots = buildCharRow(nextChars, effectiveColor, dir, not snap)
		activeChars = nextChars
	end

	if options.Text ~= nil then
		set(options.Text, options.Color, 1, true)
	end

	return {
		Root = holder,
		Set = set,
		SetColor = applyColorToActive,
		GetText = function()
			return shownText or ""
		end,
	}
end

-- Signature 2x2 micro-brick emblem (accent square with 3 round studs + 1 cursor stud).
function Creator.Studs(size, options)
	options = options or {}
	local unit = size / 22
	local root = Creator.New("Frame", {
		Name = "BrandMark",
		Size = UDim2.fromOffset(size, size),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		LayoutOrder = options.LayoutOrder or 0,
		ZIndex = options.ZIndex or 3,
		Parent = options.Parent,
		ThemeTag = { BackgroundColor3 = "Accent" },
	}, {
		Creator.Corner(math.max(4, math.round(6 * unit))),
	})

	local studs = {}
	for i, pt in ipairs({ { 6.6, 6.6 }, { 15.4, 6.6 }, { 6.6, 15.4 }, { 15.4, 15.4 } }) do
		local caret = i == 4
		local w = math.max(2, math.round((caret and 2.6 or 5.6) * unit))
		local h = math.max(2, math.round((caret and 7.2 or 5.6) * unit))
		studs[i] = Creator.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(math.round(pt[1] * unit), math.round(pt[2] * unit)),
			Size = UDim2.fromOffset(w, h),
			ZIndex = (options.ZIndex or 3) + 1,
			Parent = root,
			ThemeTag = { BackgroundColor3 = "AccentInk" },
		}, {
			caret and Creator.Corner(1) or Creator.Round(),
		})
	end

	return { Root = root, Studs = studs }
end

-- Displays the current Roblox game's icon (rbxthumb GameIcon) with crisp rounded crop & 1px inner rim,
-- falling back cleanly to Creator.Studs when GameId == 0 (e.g. unpublished Studio place) or options.ForceBrick is true.
function Creator.GameMark(size, options)
	options = options or {}
	local imageUrl = nil
	if options.ForceBrick ~= true then
		if type(options.Image) == "string" and options.Image ~= "" then
			imageUrl = options.Image
		else
			local ok, gid = pcall(function()
				return game.GameId
			end)
			if ok and type(gid) == "number" and gid > 0 then
				imageUrl = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", math.floor(gid))
			end
		end
	end
	if not imageUrl then
		return Creator.Studs(size, options)
	end

	local unit = size / 22
	local radius = math.max(5, math.round(6 * unit))
	local root = Creator.New("Frame", {
		Name = "GameMark",
		Size = UDim2.fromOffset(size, size),
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		LayoutOrder = options.LayoutOrder or 0,
		ClipsDescendants = true,
		ZIndex = options.ZIndex or 3,
		Parent = options.Parent,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(radius),
		Creator.Stroke("Line", 0.25, 1, "inner"),
	})

	Creator.New("ImageLabel", {
		Name = "GameIcon",
		Size = UDim2.fromScale(1, 1),
		Image = imageUrl,
		ScaleType = Enum.ScaleType.Crop,
		BackgroundTransparency = 1,
		ZIndex = (options.ZIndex or 3) + 1,
		Parent = root,
	}, {
		Creator.Corner(radius),
	})

	return { Root = root, Image = imageUrl }
end

-- Zero-snap animated height expander (hides on exact frame rounded height reaches 0).
function Creator.Expander(options)
	options = options or {}
	local clip = Creator.New("Frame", {
		Name = "ExpanderClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = options.LayoutOrder or 0,
		Visible = false,
		Parent = options.Parent,
	})

	local bodyChildren = {
		Creator.List("y", options.Gap or 6),
	}
	if options.Pad then
		local p = options.Pad
		if type(p) == "number" then
			table.insert(bodyChildren, Creator.Pad(p, p, p, p))
		elseif type(p) == "table" then
			table.insert(bodyChildren, Creator.Pad(p[1] or 0, p[2] or 0, p[3] or 0, p[4] or 0))
		end
	end

	local body = Creator.New("Frame", {
		Name = "ExpanderBody",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = clip,
	}, bodyChildren)

	local control = { Root = clip, Body = body, Open = false }
	local currentH = 0

	local function naturalHeight()
		return body.AbsoluteSize.Y / math.max(Creator.Scale, 0.25)
	end

	local heightSpring = Motion.value(0, function(v)
		currentH = math.max(0, v)
		local px = math.round(currentH)
		clip.Size = UDim2.new(1, 0, 0, px)
		clip.Visible = px > 0 or control.Open
		if not control.Open and px <= 0 then
			clip.Visible = false
		end
	end):tie(clip)

	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if control.Open then
			local h = naturalHeight()
			if h > 0 then
				heightSpring:to(h, Motion.Preset.Smooth)
			end
		end
	end)

	function control:SetOpen(open, instant)
		open = not not open
		if open == control.Open and not instant then
			return
		end
		control.Open = open
		if open then
			clip.Visible = true
		end
		local target = open and naturalHeight() or 0
		if instant or Creator.IsReducedMotion() then
			heightSpring:jump(target)
			Motion.set(body, { Position = UDim2.new() })
			clip.Visible = open
			return
		end
		if open and currentH <= 0 then
			body.Position = UDim2.fromOffset(0, -6)
		end
		Motion.spring(body, { Position = UDim2.fromOffset(0, open and 0 or -6) }, 5.6, 1)
		heightSpring:to(target, Motion.Preset.Smooth, function()
			if not control.Open then
				clip.Size = UDim2.new(1, 0, 0, 0)
				clip.Visible = false
			end
		end)
	end

	return control
end

-- Floating spring tooltip on Overlay layer (auto-clamped, PC hover + mobile long-press, auto-dismissed).
local ActiveHint = nil
local LongPressConsumed = setmetatable({}, { __mode = "k" })

function Creator.ConsumeLongPress(target)
	if not target then
		return false
	end
	local untilT = LongPressConsumed[target]
	if untilT and os.clock() <= untilT then
		LongPressConsumed[target] = nil
		return true
	end
	return false
end

function Creator.HideHint()
	if ActiveHint then
		local old = ActiveHint
		ActiveHint = nil
		old.cancelled = true
		if old.cleanup then
			pcall(old.cleanup)
			old.cleanup = nil
		end
		if old.frame and old.frame.Parent then
			Motion.leave(old.frame, {
				speed = 9.0,
				shift = Vector2.new(0, 3),
				done = function()
					if old.frame and old.frame.Parent then
						old.frame:Destroy()
					end
				end,
			})
		end
	end
end

Overlay.OnDismissAll(Creator.HideHint)

local function showHintFrame(mine, target, label, side, fromTouch)
	if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
		return
	end
	local areaNow = Overlay.Area()
	local maxW = math.min(300, math.max(180, math.floor(areaNow.X - 24)))
	local frame = Creator.New("Frame", {
		Name = "_Hint",
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = false,
		ZIndex = 280,
		Parent = Overlay.Root,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(8),
		Creator.Stroke("Strong", 0.12, 1, "inner"),
		Creator.Pad(6, 10, 6, 10),
		Creator.New("TextLabel", {
			Text = label,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			LineHeight = 1.18,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(),
			BackgroundTransparency = 1,
			ZIndex = 281,
			ThemeTag = { TextColor3 = "Text" },
		}, {
			Creator.New("UISizeConstraint", {
				MaxSize = Vector2.new(maxW, 140),
			}),
		}),
	})
	mine.frame = frame
	task.defer(function()
		if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root or not frame.Parent then
			if frame and frame.Parent then
				frame:Destroy()
			end
			return
		end
		local at = Overlay.LocalPoint(target.AbsolutePosition)
		local sz = Overlay.Extent(target)
		local area = Overlay.Area()
		local own = Overlay.Extent(frame)
		local gap = fromTouch and 12 or 7
		local x, y, shift
		if side == "right" and not fromTouch then
			x = math.clamp(at.X + sz.X + 10, 8, math.max(8, area.X - own.X - 8))
			y = math.clamp(at.Y + sz.Y / 2 - own.Y / 2, 8, math.max(8, area.Y - own.Y - 8))
			shift = Vector2.new(-5, 0)
		else
			x = math.clamp(at.X + sz.X / 2 - own.X / 2, 8, math.max(8, area.X - own.X - 8))
			y = at.Y - own.Y - gap
			shift = Vector2.new(0, 4)
			if y < 8 or (side == "bottom" and not fromTouch) then
				y = at.Y + sz.Y + gap
				shift = Vector2.new(0, -4)
			end
			y = math.clamp(y, 8, math.max(8, area.Y - own.Y - 8))
		end
		frame.Position = UDim2.fromOffset(math.round(x), math.round(y))
		frame.Visible = true
		Motion.enter(frame, { speed = 8.5, shift = shift })
	end)
end

function Creator.Hint(target, text, options)
	options = options or {}
	local side = options.Side or "auto" -- "auto" | "right" | "top" | "bottom"
	local delaySec = options.Delay ~= nil and options.Delay or 0.42
	local longPressEnabled = options.LongPress == true
	local longPressSec = options.LongPressDelay ~= nil and options.LongPressDelay or 0.40

	local function resolveLabel()
		local label = type(text) == "function" and text() or text
		if type(label) ~= "string" or label == "" then
			return nil
		end
		return label
	end

	target.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		local labelNow = resolveLabel()
		if not labelNow then
			return
		end
		Creator.HideHint()
		local mine = { cancelled = false }
		ActiveHint = mine
		task.delay(delaySec, function()
			if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
				return
			end
			local label = resolveLabel()
			if not label then
				return
			end
			showHintFrame(mine, target, label, side, false)
		end)
	end)

	target.MouseLeave:Connect(Creator.HideHint)
	target.InputBegan:Connect(function(input)
		if longPressEnabled and input.UserInputType == Enum.UserInputType.Touch then
			if not resolveLabel() then
				return
			end
			Creator.HideHint()
			local mine = { cancelled = false, shown = false }
			ActiveHint = mine
			local startPos = input.Position
			local moveConn, stateConn, dismissConn
			local function cleanupTouch()
				if moveConn then
					moveConn:Disconnect()
					moveConn = nil
				end
				if stateConn then
					stateConn:Disconnect()
					stateConn = nil
				end
			end
			mine.cleanup = function()
				cleanupTouch()
				if dismissConn then
					dismissConn:Disconnect()
					dismissConn = nil
				end
			end

			moveConn = UserInputService.InputChanged:Connect(function(changed)
				if changed ~= input then
					return
				end
				if (changed.Position - startPos).Magnitude > 10 then
					mine.cancelled = true
					cleanupTouch()
					if mine.shown and ActiveHint == mine then
						Creator.HideHint()
					end
				end
			end)

			stateConn = input.Changed:Connect(function()
				local st = input.UserInputState
				if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
					cleanupTouch()
					if not mine.shown then
						mine.cancelled = true
						if ActiveHint == mine then
							ActiveHint = nil
						end
					else
						LongPressConsumed[target] = os.clock() + 0.35
						dismissConn = UserInputService.InputBegan:Connect(function()
							if dismissConn then
								dismissConn:Disconnect()
								dismissConn = nil
							end
							if ActiveHint == mine then
								Creator.HideHint()
							end
						end)
						task.delay(1.8, function()
							if dismissConn then
								dismissConn:Disconnect()
								dismissConn = nil
							end
							if ActiveHint == mine then
								Creator.HideHint()
							end
						end)
					end
				end
			end)

			task.delay(longPressSec, function()
				if mine.cancelled or ActiveHint ~= mine or not target.Parent or not Overlay.Root then
					cleanupTouch()
					return
				end
				local label = resolveLabel()
				if not label then
					cleanupTouch()
					return
				end
				mine.shown = true
				LongPressConsumed[target] = os.clock() + 0.55
				showHintFrame(mine, target, label, side, true)
			end)
		elseif Overlay.IsPress(input) then
			Creator.HideHint()
		end
	end)
	target.Destroying:Once(Creator.HideHint)
end

-- Auto overflow tooltip: appears ONLY when `textLabel` is truncated (`not textLabel.TextFits`),
-- triggered via hover on desktop (~0.36s) and touch long-press on mobile (~0.40s, non-activating).
function Creator.OverflowHint(target, textLabel, options)
	if not target or not textLabel then
		return
	end
	options = options or {}
	local customGet = options.GetText
	local function getOverflowText()
		if not textLabel or not textLabel.Parent or not textLabel.Visible then
			return ""
		end
		if customGet then
			local res = customGet(textLabel)
			return (type(res) == "string") and res or ""
		end
		if textLabel.AbsoluteSize.X <= 0 or textLabel.TextFits then
			return ""
		end
		local txt = textLabel.ContentText
		if not txt or txt == "" then
			txt = tostring(textLabel.Text or ""):gsub("<[^>]->", "")
		end
		return txt
	end
	Creator.Hint(target, getOverflowText, {
		Side = options.Side or "auto",
		Delay = options.Delay ~= nil and options.Delay or 0.36,
		LongPress = options.LongPress ~= false,
		LongPressDelay = options.LongPressDelay ~= nil and options.LongPressDelay or 0.40,
	})
end

-- Event-driven pointer drag (service connections exist ONLY while dragging; cleans on destroy,
-- focus loss, tab switch, or mobile TouchEnded so drag overlays can never stay orphaned).
function Creator.Drag(handle, options)
	local dragMaid = Maid.tie(handle)
	local threshold = options.threshold or 0
	local mouseOnly = options.mouseOnly == true
	local touchHoldDelay = tonumber(options.touchHoldDelay) or 0
	local holdSlop = tonumber(options.holdSlop) or 9
	local activeEndDrag = nil

	local function cancelActive()
		if activeEndDrag then
			local fn = activeEndDrag
			activeEndDrag = nil
			fn(nil, true)
		end
	end

	handle.Destroying:Once(cancelActive)

	local function isGuiVisible(obj)
		local cur = obj
		while cur do
			if cur:IsA("GuiObject") and not cur.Visible then
				return false
			elseif cur:IsA("ScreenGui") then
				return cur.Enabled
			end
			cur = cur.Parent
		end
		return false
	end

	handle.InputBegan:Connect(function(input)
		if not Overlay.IsPress(input) then
			return
		end
		-- Reject sliding touches entering a sibling GuiObject (Roblox fires InputBegan with UserInputState.Change!)
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		local isTouchInput = (input.UserInputType == Enum.UserInputType.Touch)
		if mouseOnly and isTouchInput then
			return
		end
		if options.canStart and not options.canStart(input) then
			return
		end

		cancelActive()
		dragMaid:clean()

		local startPos = input.Position
		local anchorPos = startPos
		local lastPos3 = startPos
		local lastPos2 = Vector2.new(startPos.X, startPos.Y)
		local useHold = isTouchInput and touchHoldDelay > 0
		local holdReady = not useHold
		local holdCancelled = false
		local started = (not useHold) and (threshold <= 0)
		local origin = nil
		local maxDist = 0
		local finished = false

		local function endDrag(finalPos, cancelled)
			if finished then
				return
			end
			finished = true
			holdCancelled = true
			if activeEndDrag == endDrag then
				activeEndDrag = nil
			end
			dragMaid:clean()
			if options.finish then
				local dist = maxDist
				if finalPos and (finalPos.X ~= 0 or finalPos.Y ~= 0) then
					local d = finalPos - startPos
					dist = math.max(dist, Vector2.new(d.X, d.Y).Magnitude)
				end
				options.finish(dist, started, cancelled == true)
			end
		end
		activeEndDrag = endDrag

		if options.press then
			options.press(startPos, input)
		end

		if started and options.begin then
			origin = options.begin(startPos, input)
		end

		if useHold then
			task.delay(touchHoldDelay, function()
				if finished or holdCancelled or activeEndDrag ~= endDrag then
					return
				end
				if not handle or not handle.Parent or not isGuiVisible(handle) then
					endDrag(nil, true)
					return
				end
				local st = input.UserInputState
				if st == Enum.UserInputState.End then
					endDrag(input.Position, false)
					return
				elseif st == Enum.UserInputState.Cancel then
					endDrag(nil, true)
					return
				end
				holdReady = true
				started = true
				anchorPos = lastPos3
				if options.begin then
					origin = options.begin(lastPos3, input)
				end
			end)
		end

		dragMaid:give(UserInputService.InputChanged:Connect(function(changed)
			if finished then
				return
			end
			local curState = input.UserInputState
			if curState == Enum.UserInputState.End then
				endDrag(changed.Position, false)
				return
			elseif curState == Enum.UserInputState.Cancel then
				endDrag(nil, true)
				return
			end
			local match = (changed == input) or (not isTouchInput and changed.UserInputType == Enum.UserInputType.MouseMovement)
			if match then
				lastPos3 = changed.Position
				lastPos2 = Vector2.new(changed.Position.X, changed.Position.Y)
				local rawDelta3 = changed.Position - startPos
				local rawDelta2 = Vector2.new(rawDelta3.X, rawDelta3.Y)
				maxDist = math.max(maxDist, rawDelta2.Magnitude)

				if not holdReady then
					if rawDelta2.Magnitude > holdSlop then
						holdCancelled = true
						endDrag(nil, true)
					end
					return
				end

				local delta3 = changed.Position - anchorPos
				local delta2 = Vector2.new(delta3.X, delta3.Y)
				if not started then
					if delta2.Magnitude < threshold then
						return
					end
					started = true
					if options.begin then
						origin = options.begin(startPos, input)
					end
				end
				if not finished and options.move then
					options.move(origin, delta2 / math.max(Creator.Scale, 0.25), changed.Position)
				end
			end
		end))

		dragMaid:give(UserInputService.InputEnded:Connect(function(ended)
			if finished then
				return
			end
			if ended == input or (not isTouchInput and ended.UserInputType == Enum.UserInputType.MouseButton1) then
				endDrag(ended.Position, false)
			elseif isTouchInput and ended.UserInputType == Enum.UserInputType.Touch then
				local ep = Vector2.new(ended.Position.X, ended.Position.Y)
				local st = input.UserInputState
				if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or (ep - lastPos2).Magnitude < 72 then
					endDrag(ended.Position, false)
				end
			end
		end))

		if isTouchInput then
			dragMaid:give(UserInputService.TouchEnded:Connect(function(touch)
				if finished then
					return
				end
				local tp = Vector2.new(touch.Position.X, touch.Position.Y)
				local st = input.UserInputState
				if touch == input or st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or (tp - lastPos2).Magnitude < 72 then
					endDrag(touch.Position, false)
				end
			end))
		end

		dragMaid:give(input.Changed:Connect(function()
			if finished then
				return
			end
			local st = input.UserInputState
			if st == Enum.UserInputState.End then
				endDrag(input.Position, false)
			elseif st == Enum.UserInputState.Cancel then
				endDrag(nil, true)
			end
		end))

		dragMaid:give(UserInputService.WindowFocusReleased:Connect(function()
			endDrag(nil, true)
		end))

		-- Active-only watchdog: cleans up immediately if handle unmounts/hides (e.g. tab switch)
		-- or if a release event is swallowed on mobile / executor touch pipelines.
		local stopWatch = Motion.loop(handle, function()
			if finished then
				return
			end
			if not handle or not handle.Parent or not isGuiVisible(handle) then
				endDrag(nil, true)
				return
			end
			local st = input.UserInputState
			if st == Enum.UserInputState.End then
				endDrag(input.Position, false)
				return
			elseif st == Enum.UserInputState.Cancel then
				endDrag(nil, true)
				return
			end
			if not isTouchInput and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				endDrag(nil, false)
			end
		end)
		dragMaid:give(stopWatch)
	end)

	return cancelActive
end

-- Backward-compatible SpringMotor backed by unified Motion engine (zero Flipper dependency).
function Creator.SpringMotor(Initial, InstanceObj, Prop, IgnoreDialogCheck, ResetOnThemeChange, SpringOptions)
	IgnoreDialogCheck = IgnoreDialogCheck or false
	ResetOnThemeChange = ResetOnThemeChange or false
	local freq = (SpringOptions and SpringOptions.frequency) or 7.5
	local damp = (SpringOptions and SpringOptions.dampingRatio) or 0.92
	local speed = math.clamp(freq * 0.72, 3.0, 12.0)

	local val = Motion.value(Initial, { speed = speed, damping = damp }, function(v)
		if InstanceObj and InstanceObj.Parent then
			pcall(function()
				InstanceObj[Prop] = v
			end)
		end
	end):tie(InstanceObj)

	if ResetOnThemeChange then
		table.insert(Creator.TransparencyMotors, val)
		if typeof(InstanceObj) == "Instance" then
			InstanceObj.Destroying:Once(function()
				local idx = table.find(Creator.TransparencyMotors, val)
				if idx then
					table.remove(Creator.TransparencyMotors, idx)
				end
			end)
		end
	end

	local function SetValue(Target, Ignore)
		if not IgnoreDialogCheck and not Ignore and Prop == "BackgroundTransparency" then
			local ok, lib = pcall(require, Root)
			if ok and lib and lib.DialogOpen then
				return
			end
		end
		val:to(Target, speed, damp)
	end

	-- Minimal Flipper-compatible methods for any external caller
	val.destroy = function()
		val:stop()
	end
	val.getValue = function()
		return val:get()
	end
	val.setGoal = function(_, goal)
		if type(goal) == "table" and goal._targetValue ~= nil then
			val:to(goal._targetValue, speed, damp)
		elseif type(goal) == "number" then
			val:to(goal, speed, damp)
		end
	end

	return val, SetValue
end

function Creator.CreateRipple()
end

return Creator

end,[19]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(19)
local Elements = {}

for _, Theme in next, script:GetChildren() do
	table.insert(Elements, require(Theme))
end

return Elements

end,[20]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(20)
-- Tactile Script Creator Button element:
--   - Cursor-following UIGradient sheen + press ripple on every button face
--   - 3px physical brick depth on Solid / Primary CTAs
--   - Context-aware: inside SectionCard with Description -> flat settings action row with compact right button;
--     inside SectionCard without Description -> cleanly padded section slot with hairline divider;
--     inside multi-column Row -> direct compact Sheen button!

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "Button"

function Element:New(Config)
	assert(Config.Title, "Button - Missing Title")
	Config.Callback = Config.Callback or function() end

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local InRow = (self.Type == "Row")

	local Variant = Config.Variant
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local CustomColor = Creator.ResolveColor(Config.Color or Config.BackgroundColor)

	local SemanticKey = nil
	if Variant == "Primary" or Variant == "Accent" then
		SemanticKey = "Accent"
	elseif Variant == "Success" then
		SemanticKey = "Success"
	elseif Variant == "Danger" then
		SemanticKey = "Danger"
	elseif Variant == "Warning" then
		SemanticKey = "Warning"
	end

	local IsSolid = Config.Solid == true
	local HasSpecialTone = (CustomColor ~= nil) or (SemanticKey ~= nil)
	local Depth = IsSolid and 3 or 0
	-- Preserve bright theme Accent (like Baseplate yellow) with its audited ink,
	-- while deepening Danger/Success/Warning/custom solid fills to rich jewel tones with crisp WHITE ink!
	local AllowDarkSolidInk = (SemanticKey == "Accent" and CustomColor == nil)

	local ConfirmEnabled = Config.Confirm == true or type(Config.Confirm) == "table"
	local ConfirmText = (type(Config.Confirm) == "table" and Config.Confirm.Text) or "Click again to confirm"
	local ConfirmDuration = (type(Config.Confirm) == "table" and tonumber(Config.Confirm.Duration)) or 3.0
	local ConfirmIcon = (type(Config.Confirm) == "table" and Config.Confirm.Icon) or "alert-triangle"
	local confirming = false
	local confirmToken = 0

	local function resolveSolid(t)
		local base = CustomColor or (SemanticKey and t[SemanticKey]) or t.Accent
		return Creator.SolidTone(base, AllowDarkSolidInk)
	end

	local function resolveSurface(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill
		end
		return t.Raised
	end

	local function resolveHigh(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill:Lerp(Color3.new(1, 1, 1), 0.18)
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill:Lerp(Color3.new(1, 1, 1), 0.24)
		end
		-- On hover/focus, softly wash the button background with its variant/accent tone (matches Toggle hover row!)
		local base = CustomColor or (SemanticKey and t[SemanticKey]) or nil
		if base then
			return t.Raised:Lerp(base, t.Dark and 0.16 or 0.11)
		end
		return t.Hover
	end

	local function resolveDeep(t)
		if confirming then
			local fill = Creator.SolidTone(t.Danger, false)
			return fill:Lerp(Color3.new(0, 0, 0), 0.40)
		end
		if IsSolid then
			local fill = resolveSolid(t)
			return fill:Lerp(Color3.new(0, 0, 0), 0.40)
		end
		return t.Dark and t.Recessed:Lerp(Color3.new(0, 0, 0), 0.46) or t.Line
	end

	-- Outer wrapper when placed directly inside a seamless SectionCard so hairline dividers & padding stay crisp
	local OuterSlot = nil
	local ButtonParent = self.Container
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
			Name = "BtnPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(10, 16, 10, 16),
		})

		OuterSlot = New("Frame", {
			Name = "ButtonRow_" .. tostring(Config.Title),
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, {
			Divider,
			PadWrap,
		})
		Creator.ApplyOrder(self.Container, OuterSlot, Config)
		ButtonParent = PadWrap
	end

	local Holder = New("TextButton", {
		Name = "Button_" .. tostring(Config.Title),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = "",
		LayoutOrder = 0,
		Parent = ButtonParent,
	})
	if not InSection then
		Creator.ApplyOrder(self.Container, Holder, Config)
	end

	local SideBrick = nil
	if Depth > 0 then
		SideBrick = New("Frame", {
			Name = "BrickSide",
			Position = UDim2.fromOffset(0, Depth),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = Holder,
		}, { Creator.Corner(Creator.Radius.Control) })
		Creator.Watch(SideBrick, function(t)
			SideBrick.BackgroundColor3 = resolveDeep(t)
		end)
	end

	local FaceStroke = (not IsSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil

	local Face = New("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(),
		ZIndex = 2,
		Parent = Holder,
	}, {
		Creator.Corner(Creator.Radius.Control),
	})
	if FaceStroke then
		FaceStroke.Parent = Face
	end

	if Depth > 0 then
		New("UIPadding", { PaddingBottom = UDim.new(0, Depth), Parent = Holder })
	end

	local Sheen = Creator.Sheen(Face, resolveSurface, resolveHigh)

	local CustomTitleColor = Creator.ResolveColor(Config.TitleColor)
	local CustomDescColor = Creator.ResolveColor(Config.DescriptionColor)
	local CustomIconColor = Creator.ResolveColor(Config.IconColor)
	local HasDesc = (Config.Description ~= nil and Config.Description ~= "")
	local CompactCentered = InRow and not HasDesc

	local DefaultIcon = Config.Title:lower():find("refresh") and "refresh-cw" or "chevron-right"
	local IconValue = Config.Icon ~= false and (Config.Icon or DefaultIcon) or nil
	local IconFrame = nil
	local BaseIconPos = nil
	local IconPosition = Config.IconPosition or (CompactCentered and "start" or "end")

	-- IMPORTANT: pass Colors = {} so Creator.Registry never fights paintTextAndIcon() on theme updates!
	if IconValue then
		local io = Icons.Image({
			Icon = IconValue,
			Size = UDim2.fromOffset(15, 15),
			Colors = {},
		})
		if io and io.IconFrame and io.IconFrame.Image ~= "" then
			IconFrame = io.IconFrame
			IconFrame.ZIndex = 4
		elseif io and io.IconFrame then
			io.IconFrame:Destroy()
		end
	end

	local TitleLabel, DescLabel, LabelHolder

	if CompactCentered then
		-- Sleek Script Creator centered compact button (icon + title centered cleanly!)
		TitleLabel = New("TextLabel", {
			Name = "_ElementTitle",
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			Text = Config.Title,
			RichText = true,
			TextSize = 14,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(0, 0, 0, 19),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 4,
		})
		DescLabel = New("TextLabel", {
			Name = "_ElementDesc",
			Visible = false,
			BackgroundTransparency = 1,
			Text = "",
			Size = UDim2.new(),
		})
		local CenterChildren = {
			Creator.Pad(10, 12, 10, 12),
			Creator.List("x", 7, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			TitleLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(CenterChildren, IconFrame)
		end
		LabelHolder = New("Frame", {
			Name = "LabelHolder",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 4,
			Parent = Face,
		}, CenterChildren)
	else
		TitleLabel = New("TextLabel", {
			Name = "_ElementTitle",
			FontFace = Creator.Font(IsSolid and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium),
			Text = Config.Title,
			RichText = true,
			TextSize = 15,
			TextTruncate = Creator.TruncateMode,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 19),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
		})

		DescLabel = New("TextLabel", {
			Name = "_ElementDesc",
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			Text = Config.Description or "",
			RichText = true,
			TextSize = 13,
			LineHeight = 1.15,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			BackgroundTransparency = 1,
			Visible = HasDesc,
			LayoutOrder = 2,
			ZIndex = 4,
		})

		LabelHolder = New("Frame", {
			Name = "LabelHolder",
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(13, 0),
			Size = UDim2.new(1, -26, 0, 0),
			ZIndex = 4,
			Parent = Face,
		}, {
			Creator.List("y", 2),
			Creator.Pad(10, 0, 10, 0),
			TitleLabel,
			DescLabel,
		})

		if IconFrame then
			if IconPosition == "start" then
				IconFrame.AnchorPoint = Vector2.new(0, 0.5)
				BaseIconPos = UDim2.new(0, 14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				LabelHolder.Position = UDim2.fromOffset(38, 0)
				LabelHolder.Size = UDim2.new(1, -50, 0, 0)
			else
				IconFrame.AnchorPoint = Vector2.new(1, 0.5)
				BaseIconPos = UDim2.new(1, -14, 0.5, 0)
				IconFrame.Position = BaseIconPos
				LabelHolder.Size = UDim2.new(1, -46, 0, 0)
			end
			IconFrame.Parent = Face
		end
	end

	local hovering = false
	local function paintTextAndIcon(t)
		t = t or Creator.GetTheme()
		local surf, solidInk
		if IsSolid then
			surf, solidInk = resolveSolid(t)
		else
			surf = resolveSurface(t)
			solidInk = Color3.new(1, 1, 1)
		end
		local accentTone = CustomColor or (SemanticKey and t[SemanticKey]) or SectionAccent

		local white = Color3.new(1, 1, 1)
		if confirming then
			TitleLabel.TextColor3 = white
			DescLabel.TextColor3 = white:Lerp(surf, 0.22)
		else
			if CustomTitleColor then
				TitleLabel.TextColor3 = CustomTitleColor
			elseif IsSolid then
				TitleLabel.TextColor3 = solidInk
			else
				TitleLabel.TextColor3 = t.Text
			end

			if CustomDescColor then
				DescLabel.TextColor3 = CustomDescColor
			elseif IsSolid then
				DescLabel.TextColor3 = solidInk:Lerp(surf, 0.22)
			else
				DescLabel.TextColor3 = t.SubText
			end
		end

		if FaceStroke then
			local base = CustomColor or (SemanticKey and t[SemanticKey]) or nil
			local targetStroke = confirming and Creator.SolidTone(t.Danger, false):Lerp(white, 0.22)
				or (hovering and (base and t.Line:Lerp(base, 0.35) or t.Strong) or t.Line)
			if Creator.IsReducedMotion() then
				Motion.set(FaceStroke, { Color = targetStroke, Transparency = 0 })
			else
				Motion.spring(FaceStroke, { Color = targetStroke, Transparency = 0 }, 8, 1)
			end
		end

		if IconFrame then
			if confirming then
				IconFrame.ImageColor3 = white
			elseif CustomIconColor then
				IconFrame.ImageColor3 = CustomIconColor
			elseif IsSolid then
				IconFrame.ImageColor3 = solidInk
			elseif accentTone then
				IconFrame.ImageColor3 = hovering and accentTone or accentTone:Lerp(t.SubText, 0.15)
			else
				IconFrame.ImageColor3 = hovering and t.Text or t.SubText
			end
		end
	end
	Creator.Watch(Face, paintTextAndIcon)

	Holder.MouseEnter:Connect(function(x)
		if not Creator.CanHover() then
			return
		end
		hovering = true
		Sheen.move(x)
		Sheen.hover(true)
		if IconFrame and BaseIconPos then
			local shiftX = IconPosition == "start" and 0 or 2
			Motion.spring(IconFrame, {
				Position = UDim2.new(BaseIconPos.X.Scale, BaseIconPos.X.Offset + shiftX, BaseIconPos.Y.Scale, BaseIconPos.Y.Offset),
			}, 7, 0.78)
		end
		paintTextAndIcon()
	end)

	Holder.MouseMoved:Connect(function(x)
		if Creator.CanHover() then
			Sheen.move(x)
		end
	end)

	Holder.MouseLeave:Connect(function()
		hovering = false
		Sheen.hover(false)
		Motion.spring(Face, { Position = UDim2.new() }, 6.5, 0.65)
		if IconFrame and BaseIconPos then
			Motion.spring(IconFrame, { Position = BaseIconPos }, 6.5, 0.8)
		end
		paintTextAndIcon()
	end)

	Holder.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			Sheen.press(input.Position.X)
			Motion.spring(Face, { Position = UDim2.fromOffset(0, IsSolid and 2 or 1) }, 14, 1)
		end
	end)

	Holder.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(Face, { Position = UDim2.new() }, 6.5, 0.58)
		end
	end)

	local savedConfirmTitle = Config.Title
	local function setConfirmState(on)
		confirmToken += 1
		local myToken = confirmToken
		if on then
			confirming = true
			savedConfirmTitle = TitleLabel.Text
			TitleLabel.Text = ConfirmText
			if IconFrame and ConfirmIcon then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent and myToken == confirmToken then
						Icons.Apply(IconFrame, ConfirmIcon)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			Sheen.draw()
			if SideBrick then
				Motion.spring(SideBrick, { BackgroundColor3 = resolveDeep(Creator.GetTheme()) }, 8, 1)
			end
			paintTextAndIcon()
			task.delay(ConfirmDuration, function()
				if myToken == confirmToken and confirming and Holder and Holder.Parent then
					setConfirmState(false)
				end
			end)
		else
			if not confirming then
				return
			end
			confirming = false
			TitleLabel.Text = savedConfirmTitle
			if IconFrame and IconValue then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent and myToken == confirmToken then
						Icons.Apply(IconFrame, IconValue)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			Sheen.draw()
			if SideBrick then
				Motion.spring(SideBrick, { BackgroundColor3 = resolveDeep(Creator.GetTheme()) }, 8, 1)
			end
			paintTextAndIcon()
		end
	end

	Creator.OverflowHint(Holder, TitleLabel)

	Holder.Activated:Connect(function()
		if Creator.ConsumeLongPress(Holder) then
			return
		end
		if ConfirmEnabled then
			if not confirming then
				setConfirmState(true)
				return
			end
			setConfirmState(false)
		end
		self.Library:SafeCallback(Config.Callback)
	end)

	local OrderTarget = OuterSlot or Holder
	local ButtonObj = {
		Frame = OrderTarget,
		Face = Face,
		TitleLabel = TitleLabel,
		DescLabel = DescLabel,
		LabelHolder = LabelHolder,
		Border = FaceStroke,
	}

	function ButtonObj:SetTitle(Set)
		TitleLabel.Text = tostring(Set or "")
	end

	function ButtonObj:SetDesc(Set)
		local s = Set ~= nil and tostring(Set) or ""
		DescLabel.Visible = s ~= ""
		DescLabel.Text = s
	end

	function ButtonObj:SetTitleColor(Color)
		CustomTitleColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetDescColor(Color)
		CustomDescColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetIconColor(Color)
		CustomIconColor = Creator.ResolveColor(Color)
		paintTextAndIcon()
	end

	function ButtonObj:SetColor(Color)
		CustomColor = Creator.ResolveColor(Color)
		HasSpecialTone = (CustomColor ~= nil) or (SemanticKey ~= nil)
		Sheen.draw()
		if SideBrick then
			SideBrick.BackgroundColor3 = resolveDeep(Creator.GetTheme())
		end
		paintTextAndIcon()
	end

	function ButtonObj:Flash(tempTitle, tempIcon, seconds)
		local origTitle = TitleLabel.Text
		local origIcon = IconValue
		local function swapTo(nextTitle, nextIcon)
			if IconFrame and nextIcon then
				Motion.spring(IconFrame, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
					if IconFrame and IconFrame.Parent then
						Icons.Apply(IconFrame, nextIcon)
						IconFrame.Rotation = -45
						Motion.spring(IconFrame, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
					end
				end)
			end
			if nextTitle and TitleLabel.Text ~= nextTitle then
				Motion.spring(TitleLabel, { TextTransparency = 1 }, 14, 1, function()
					if TitleLabel and TitleLabel.Parent then
						TitleLabel.Text = nextTitle
						Motion.spring(TitleLabel, { TextTransparency = 0 }, 8, 1)
					end
				end)
			end
		end
		swapTo(tempTitle, tempIcon or "check")
		task.delay(seconds or 1.4, function()
			if Holder and Holder.Parent then
				swapTo(origTitle, origIcon)
			end
		end)
	end

	function ButtonObj:Destroy()
		OrderTarget:Destroy()
	end

	Creator.AttachOrderMethods(ButtonObj, OrderTarget)
	return ButtonObj
end

return Element

end,[21]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(21)
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)
local Overlay = require(Root.Overlay)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "CardGrid"

local RemoteImageCache = {}
local RemoteImageFailed = {}
local RemoteImageInFlight = {}

local function DisconnectAll(list)
	if not list then
		return
	end
	for i = #list, 1, -1 do
		local conn = table.remove(list, i)
		pcall(function()
			conn:Disconnect()
		end)
	end
end

local function ConnectInto(list, signal, fn)
	local conn = signal:Connect(fn)
	table.insert(list, conn)
	return conn
end

local function GetInitial(text)
	if type(text) ~= "string" or text == "" then
		return "?"
	end
	local trimmed = text:gsub("^%s+", "")
	if trimmed == "" then
		return "?"
	end
	local firstChar = string.sub(trimmed, 1, 1)
	if utf8 and utf8.offset then
		local nextOffset = utf8.offset(trimmed, 2)
		if nextOffset then
			firstChar = string.sub(trimmed, 1, nextOffset - 1)
		end
	end
	return string.upper(firstChar)
end

local function HashUrl(url)
	local h1 = 5381
	local h2 = 2166136261
	for i = 1, #url do
		local b = string.byte(url, i)
		h1 = ((h1 * 33) + b) % 4294967296
		h2 = (bit32 and bit32.bxor(h2, b) or (h2 + b))
		h2 = (h2 * 16777619) % 4294967296
	end
	return string.format("%08x%08x", h1, h2)
end

local function GetUrlExtension(url)
	local clean = url:gsub("[?#].*$", "")
	local ext = clean:match("%.([%a%d]+)$")
	if ext then
		ext = string.lower(ext)
		if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp" then
			return "." .. ext
		end
	end
	return ".png"
end

local function HttpGetRaw(url)
	if game and game.HttpGet then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			return body
		end
	end
	local ok, body = pcall(function()
		return HttpService:GetAsync(url)
	end)
	if ok and type(body) == "string" and #body > 0 then
		return body
	end
	return nil
end

local function LoadRemoteImageAsync(url, callback)
	if RemoteImageCache[url] then
		callback(RemoteImageCache[url])
		return
	end
	if RemoteImageFailed[url] then
		callback(nil)
		return
	end
	if RemoteImageInFlight[url] then
		table.insert(RemoteImageInFlight[url], callback)
		return
	end
	RemoteImageInFlight[url] = { callback }

	task.spawn(function()
		local assetId = nil
		if getcustomasset and writefile and isfile then
			local ok, result = pcall(function()
				local folder = "TluentCache"
				if makefolder and isfolder and not isfolder(folder) then
					makefolder(folder)
				end
				local filePath = folder .. "/" .. HashUrl(url) .. GetUrlExtension(url)
				if not isfile(filePath) then
					local bytes = HttpGetRaw(url)
					if not bytes then
						return nil
					end
					writefile(filePath, bytes)
				end
				return getcustomasset(filePath)
			end)
			if ok and type(result) == "string" and result ~= "" then
				assetId = result
			end
		end

		if assetId then
			RemoteImageCache[url] = assetId
		else
			RemoteImageFailed[url] = true
		end
		local waiters = RemoteImageInFlight[url]
		RemoteImageInFlight[url] = nil
		if waiters then
			for _, fn in ipairs(waiters) do
				pcall(fn, assetId)
			end
		end
	end)
end

local function GetContrastText(bgColor)
	return Creator.ContrastInk(bgColor)
end

local function GetReadableTextColor(color)
	if not color then
		return Creator.GetThemeProperty("SubText")
	end
	if Creator.IsLightTheme() and Creator.GetLuminance(color) > 0.56 then
		return Creator.BoostColor(color, 1.32, 0.50)
	end
	return color
end

local function ClassifyMedia(rawMedia)
	if rawMedia == nil or rawMedia == "" then
		return false, nil, nil, nil, false
	end
	if type(rawMedia) == "number" then
		return false, "rbxassetid://" .. tostring(rawMedia), Vector2.new(0, 0), Vector2.new(0, 0), false
	end
	if type(rawMedia) ~= "string" then
		return false, nil, nil, nil, false
	end
	if rawMedia:match("^%d+$") then
		return false, "rbxassetid://" .. rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), false
	end
	if rawMedia:match("^https?://") then
		return false, rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), true
	end
	if rawMedia:match("^rbx%w*://") then
		return false, rawMedia, Vector2.new(0, 0), Vector2.new(0, 0), false
	end

	local ok, iconData = pcall(Icons.Icon2, rawMedia)
	if ok and iconData then
		if type(iconData) == "string" and iconData ~= "" then
			return true, iconData, Vector2.new(0, 0), Vector2.new(0, 0), false
		elseif type(iconData) == "table" and iconData[1] and iconData[1] ~= "" then
			local meta = iconData[2]
			local rSize = (meta and meta.ImageRectSize) or Vector2.new(0, 0)
			local rPos = (meta and meta.ImageRectPosition) or Vector2.new(0, 0)
			return true, iconData[1], rSize, rPos, false
		end
	end

	return false, nil, nil, nil, false
end

local function ApplyMedia(imgLabel, fallbackLabel, rawMedia, titleText, tintColor, fallbackIconColor, isAliveFn, iconPx)
	local isIcon, source, rSize, rPos, isRemote = ClassifyMedia(rawMedia)

	local function showFallback()
		imgLabel.Visible = false
		imgLabel.Image = ""
		if fallbackLabel then
			fallbackLabel.Text = GetInitial(titleText)
			fallbackLabel.TextColor3 = GetReadableTextColor(fallbackIconColor)
			fallbackLabel.Visible = true
		end
	end

	local function applyResolvedImage(assetId)
		imgLabel.Size = UDim2.new(1, -10, 1, -10)
		imgLabel.Image = assetId
		imgLabel.ImageRectSize = Vector2.new(0, 0)
		imgLabel.ImageRectOffset = Vector2.new(0, 0)
		imgLabel.ImageColor3 = tintColor or Color3.fromRGB(255, 255, 255)
		imgLabel.ScaleType = Enum.ScaleType.Fit
		imgLabel.Visible = true
		if fallbackLabel then
			fallbackLabel.Visible = false
		end
	end

	if not source then
		showFallback()
		return false
	end

	if isRemote then
		-- Synchronous cache hit check prevents fallback flash on theme switches
		if RemoteImageCache[source] then
			applyResolvedImage(RemoteImageCache[source])
			return false
		end
		if RemoteImageFailed[source] then
			showFallback()
			return false
		end
		showFallback()
		LoadRemoteImageAsync(source, function(assetId)
			if isAliveFn and not isAliveFn() then
				return
			end
			if not imgLabel or not imgLabel.Parent then
				return
			end
			if assetId then
				applyResolvedImage(assetId)
			end
		end)
		return false
	end

	imgLabel.Image = source
	imgLabel.ImageRectSize = rSize or Vector2.new(0, 0)
	imgLabel.ImageRectOffset = rPos or Vector2.new(0, 0)
	imgLabel.ScaleType = Enum.ScaleType.Fit
	if isIcon then
		local px = iconPx or 38
		imgLabel.Size = UDim2.fromOffset(px, px)
		imgLabel.ImageColor3 = tintColor or GetReadableTextColor(fallbackIconColor)
	else
		imgLabel.Size = UDim2.new(1, -10, 1, -10)
		imgLabel.ImageColor3 = tintColor or Color3.fromRGB(255, 255, 255)
	end
	imgLabel.Visible = true
	if fallbackLabel then
		fallbackLabel.Visible = false
	end
	return isIcon
end

local function ApplyIconSmall(imgLabel, iconName, color, isAliveFn)
	if not iconName or iconName == "" then
		imgLabel.Visible = false
		return false
	end
	local isIcon, source, rSize, rPos, isRemote = ClassifyMedia(iconName)
	if not source then
		imgLabel.Visible = false
		return false
	end
	if isRemote then
		if RemoteImageCache[source] then
			imgLabel.Image = RemoteImageCache[source]
			imgLabel.ImageRectSize = Vector2.new(0, 0)
			imgLabel.ImageRectOffset = Vector2.new(0, 0)
			imgLabel.ScaleType = Enum.ScaleType.Fit
			imgLabel.ImageColor3 = color or Color3.fromRGB(255, 255, 255)
			imgLabel.Visible = true
			return true
		end
		imgLabel.Visible = false
		if not RemoteImageFailed[source] then
			LoadRemoteImageAsync(source, function(assetId)
				if assetId and (not isAliveFn or isAliveFn()) and imgLabel and imgLabel.Parent then
					imgLabel.Image = assetId
					imgLabel.ImageRectSize = Vector2.new(0, 0)
					imgLabel.ImageRectOffset = Vector2.new(0, 0)
					imgLabel.ScaleType = Enum.ScaleType.Fit
					imgLabel.ImageColor3 = color or Color3.fromRGB(255, 255, 255)
					imgLabel.Visible = true
				end
			end)
		end
		return true
	end
	imgLabel.Image = source
	imgLabel.ImageRectSize = rSize or Vector2.new(0, 0)
	imgLabel.ImageRectOffset = rPos or Vector2.new(0, 0)
	imgLabel.ScaleType = Enum.ScaleType.Fit
	imgLabel.ImageColor3 = isIcon and (color or Creator.GetThemeProperty("Text")) or (color or Color3.fromRGB(255, 255, 255))
	imgLabel.Visible = true
	return true
end

local function NormalizeBadge(rawBadge, overrideColor)
	if rawBadge == nil or rawBadge == false or rawBadge == "" then
		return nil
	end
	if type(rawBadge) == "table" then
		local txt = rawBadge.Text or rawBadge.Title or rawBadge.Label
		if not txt or tostring(txt) == "" then
			return nil
		end
		return {
			Text = tostring(txt),
			Color = Creator.ResolveColor(rawBadge.Color or overrideColor),
			TextColor = Creator.ResolveColor(rawBadge.TextColor),
		}
	end
	return {
		Text = tostring(rawBadge),
		Color = Creator.ResolveColor(overrideColor),
		TextColor = nil,
	}
end

local function StripRichText(str)
	return (str or ""):gsub("<[^>]->", "")
end

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local Library = self.Library
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Grid = {
		Type = "CardGrid",
		Cards = {},
		CardById = {},
		Columns = 1,
		SearchFilter = "",
		ActiveFilter = Config.DefaultFilter or "All",
		SortFn = Config.Sort or nil,
		FilterFn = Config.FilterFn or nil,
		MinCardWidth = math.max(76, tonumber(Config.MinCardWidth) or 116),
		MinColumns = math.max(1, tonumber(Config.MinColumns) or 1),
		MaxColumns = math.max(1, tonumber(Config.MaxColumns) or 8),
		FixedColumns = type(Config.Columns) == "number" and Config.Columns >= 1 and math.floor(Config.Columns) or nil,
		Gap = math.max(0, tonumber(Config.Gap) or 8),
		CardHeightOverride = type(Config.CardHeight) == "number" and math.max(52, math.floor(Config.CardHeight)) or nil,
		MediaAspect = tonumber(Config.MediaAspect) or 0.62,
		EmptyText = Config.EmptyText or "No items",
		DefaultActions = Config.Actions,
		OnCardClick = Config.OnCardClick,
		OnAction = Config.OnAction,
		MatchFilter = Config.MatchFilter,
		ShowMediaWell = Config.ShowMediaWell,
		ShowSelectedCheck = Config.ShowSelectedCheck,
	}

	local GridConns = {}
	local NextAutoId = 0
	local Destroyed = false
	local ActiveSheet = nil
	local LastLayoutW = 0
	local CurrentMediaH = 80
	local ReflowPending = false

	local SearchEnabled = Config.Search == true
	local RawFilters = type(Config.Filters) == "table" and #Config.Filters > 0 and Config.Filters or nil

	local HeaderLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})

	local HeaderFrame = New("Frame", {
		Name = "CardGridHeader",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Visible = SearchEnabled or RawFilters ~= nil,
		LayoutOrder = 1,
	}, {
		HeaderLayout,
	})

	local SearchFrame = nil
	local SearchBox = nil
	local SearchIcon = nil
	local SearchStroke = nil
	local SearchClearBtn = nil
	local SearchClearIcon = nil
	local SearchFocused = false

	local function UpdateSearchTheme()
		if not SearchFrame then
			return
		end
		SearchFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
		SearchFrame.BackgroundTransparency = 0
		SearchIcon.ImageColor3 = Creator.GetThemeProperty("SubText")
		SearchBox.TextColor3 = Creator.GetThemeProperty("Text")
		SearchBox.PlaceholderColor3 = Creator.GetThemeProperty("Muted") or Creator.GetThemeProperty("SubText")
		SearchClearIcon.ImageColor3 = Creator.GetThemeProperty("SubText")
		if SearchFocused then
			SearchStroke.Color = SectionAccent or Creator.GetThemeProperty("Accent")
			SearchStroke.Transparency = 0
			SearchStroke.Thickness = 1.5
		else
			SearchStroke.Color = Creator.GetThemeProperty("Line")
			SearchStroke.Transparency = 0
			SearchStroke.Thickness = 1
		end
	end

	if SearchEnabled then
		SearchStroke = Creator.Stroke(nil, 0, 1, "inner")

		SearchIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 4,
		})
		ApplyIconSmall(SearchIcon, "search", Creator.GetThemeProperty("SubText"))

		SearchBox = New("TextBox", {
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			Text = "",
			PlaceholderText = Config.SearchPlaceholder or "Search...",
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(1, -38, 1, 0),
			Position = UDim2.fromOffset(30, 0),
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			ZIndex = 4,
		})

		SearchClearIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(13, 13),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 5,
		})
		ApplyIconSmall(SearchClearIcon, "x", Creator.GetThemeProperty("SubText"))

		SearchClearBtn = New("TextButton", {
			Name = "CardGridSearchClear",
			Size = UDim2.fromOffset(24, 24),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Visible = false,
			ZIndex = 4,
		}, {
			SearchClearIcon,
		})

		SearchFrame = New("Frame", {
			Name = "CardGridSearch",
			Size = UDim2.new(1, 0, 0, 32),
			LayoutOrder = 1,
			Parent = HeaderFrame,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
			SearchStroke,
			SearchIcon,
			SearchBox,
			SearchClearBtn,
		})

		UpdateSearchTheme()

		ConnectInto(GridConns, SearchBox.Focused, function()
			SearchFocused = true
			Creator.Tween(SearchStroke, {
				Color = SectionAccent or Creator.GetThemeProperty("Accent"),
				Transparency = 0,
				Thickness = 1.5,
			}, Creator.Motion.Fast)
		end)
		ConnectInto(GridConns, SearchBox.FocusLost, function()
			SearchFocused = false
			Creator.Tween(SearchStroke, {
				Color = Creator.GetThemeProperty("Line"),
				Transparency = 0,
				Thickness = 1,
			}, Creator.Motion.Fast)
		end)
		ConnectInto(GridConns, SearchBox:GetPropertyChangedSignal("Text"), function()
			Grid.SearchFilter = SearchBox.Text
			local hasText = SearchBox.Text ~= ""
			SearchClearBtn.Visible = hasText
			SearchBox.Size = UDim2.new(1, hasText and -62 or -38, 1, 0)
			Grid:Refresh()
		end)
		ConnectInto(GridConns, SearchClearBtn.Activated, function()
			SearchBox.Text = ""
			pcall(function()
				SearchBox:CaptureFocus()
			end)
		end)
	end

	local FilterButtons = {}
	local FilterPill = nil
	local FilterButtonHolder = nil
	local FilterScroll = nil
	local FilterBar = nil

	local function PlaceFilterPill(instant)
		if not FilterPill or not FilterButtonHolder then
			return
		end
		local activeEntry = nil
		for _, entry in ipairs(FilterButtons) do
			if entry.Value == Grid.ActiveFilter then
				activeEntry = entry
				break
			end
		end
		if not activeEntry or not activeEntry.Button or activeEntry.Button.AbsoluteSize.X <= 0 then
			FilterPill:Hide()
			return
		end
		local scale = math.max(Creator.Scale, 0.25)
		local relX = (activeEntry.Button.AbsolutePosition.X - FilterButtonHolder.AbsolutePosition.X) / scale
		local width = activeEntry.Button.AbsoluteSize.X / scale
		FilterPill:SetTone(activeEntry.Color, instant)
		FilterPill:MoveTo(relX, 3, width, 28, instant)
	end

	local function UpdateFilterPillVisuals(instant)
		local textCol = Creator.GetThemeProperty("Text")
		local subCol = Creator.GetThemeProperty("SubText")
		local white = Color3.new(1, 1, 1)
		for _, entry in ipairs(FilterButtons) do
			local active = (entry.Value == Grid.ActiveFilter)
			local targetText
			if active then
				targetText = entry.Color and white or textCol
			else
				targetText = entry._Hovering and textCol or subCol
			end
			if instant or Creator.IsReducedMotion() then
				Motion.set(entry.Label, { TextColor3 = targetText })
			else
				Motion.spring(entry.Label, { TextColor3 = targetText }, 8, 1)
			end
			if entry.Dot then
				local targetDot = (active and entry.Color) and Color3.fromRGB(255, 255, 255) or (entry.Color or SectionAccent or Creator.GetThemeProperty("Accent"))
				local targetDotAlpha = (active and entry.Color) and 0.12 or 0
				if instant or Creator.IsReducedMotion() then
					Motion.set(entry.Dot, { BackgroundColor3 = targetDot, BackgroundTransparency = targetDotAlpha })
				else
					Motion.spring(entry.Dot, { BackgroundColor3 = targetDot, BackgroundTransparency = targetDotAlpha }, 8, 1)
				end
			end
		end
		PlaceFilterPill(instant)
	end

	local function GetFilterIndex(val)
		for i, entry in ipairs(FilterButtons) do
			if entry.Value == val then
				return i
			end
		end
		return 1
	end

	if RawFilters then
		local FilterLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 3),
		})

		FilterButtonHolder = New("Frame", {
			Name = "FilterButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Creator.Pad(0, 3, 0, 3),
			FilterLayout,
		})

		FilterScroll = New("ScrollingFrame", {
			Name = "CardGridFilterScroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			FilterButtonHolder,
		})

		FilterPill = Creator.TactilePill(FilterScroll, {
			Name = "FilterActivePill",
			Radius = 7,
			Ledge = 2,
			ZIndex = 2,
		})

		FilterBar = New("Frame", {
			Name = "CardGridFilters",
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = 2,
			Parent = HeaderFrame,
			ThemeTag = { BackgroundColor3 = "Recessed" },
		}, {
			Creator.Corner(10),
			Creator.Stroke("Line", 0, 1, "inner"),
			FilterScroll,
		})

		for idx, raw in ipairs(RawFilters) do
			local fValue, fLabel, fColor
			if type(raw) == "table" then
				fValue = raw.Value ~= nil and raw.Value or (raw.Label or raw.Title)
				fLabel = tostring(raw.Label or raw.Title or fValue)
				fColor = Creator.ResolveColor(raw.Color)
			else
				fValue = raw
				fLabel = tostring(raw)
				fColor = nil
			end

			local PillDot = nil
			local PillChildren = {
				New("UIPadding", {
					PaddingLeft = UDim.new(0, fColor and 10 or 12),
					PaddingRight = UDim.new(0, 12),
				}),
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
			}
			if fColor then
				PillDot = New("Frame", {
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = fColor,
					LayoutOrder = 1,
					ZIndex = 5,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})
				table.insert(PillChildren, PillDot)
			end

			local PillLabel = New("TextLabel", {
				Text = fLabel,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				TextYAlignment = Enum.TextYAlignment.Center,
				LayoutOrder = 2,
				ZIndex = 5,
			})
			table.insert(PillChildren, PillLabel)

			local PillBtn = New("TextButton", {
				Size = UDim2.fromOffset(0, 28),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = idx,
				ZIndex = 4,
				Parent = FilterButtonHolder,
			}, PillChildren)

			local entry = {
				Value = fValue,
				Color = fColor,
				Button = PillBtn,
				Label = PillLabel,
				Dot = PillDot,
				_Hovering = false,
			}
			table.insert(FilterButtons, entry)

			ConnectInto(GridConns, PillBtn.MouseEnter, function()
				entry._Hovering = true
				if Grid.ActiveFilter ~= fValue then
					Motion.spring(entry.Label, { TextColor3 = Creator.GetThemeProperty("Text") }, 8, 1)
				end
			end)
			ConnectInto(GridConns, PillBtn.MouseLeave, function()
				entry._Hovering = false
				if Grid.ActiveFilter ~= fValue then
					Motion.spring(entry.Label, { TextColor3 = Creator.GetThemeProperty("SubText") }, 6.5, 1)
				end
			end)
			ConnectInto(GridConns, PillBtn.InputBegan, function(input)
				if Overlay.IsPress(input) and FilterPill then
					FilterPill:Press(true)
				end
			end)
			ConnectInto(GridConns, PillBtn.InputEnded, function(input)
				if Overlay.IsPress(input) and FilterPill then
					FilterPill:Press(false)
				end
			end)
			ConnectInto(GridConns, PillBtn.Activated, function()
				if Grid.ActiveFilter == fValue then
					return
				end
				local prevIdx = GetFilterIndex(Grid.ActiveFilter)
				local nextIdx = GetFilterIndex(fValue)
				local slideDir = (nextIdx >= prevIdx) and 1 or -1
				Grid.ActiveFilter = fValue
				UpdateFilterPillVisuals(false)
				Grid:Refresh(slideDir)
			end)
		end

		ConnectInto(GridConns, FilterLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			PlaceFilterPill(true)
		end)
		ConnectInto(GridConns, FilterBar:GetPropertyChangedSignal("AbsoluteSize"), function()
			PlaceFilterPill(true)
		end)
		ConnectInto(GridConns, FilterBar:GetPropertyChangedSignal("AbsolutePosition"), function()
			if FilterPill and not FilterPill.Root.Visible then
				PlaceFilterPill(true)
			end
		end)

		UpdateFilterPillVisuals(true)
		task.defer(function()
			if not Destroyed then
				PlaceFilterPill(true)
			end
		end)
	end

	local GridLayout = New("UIGridLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		CellPadding = UDim2.fromOffset(Grid.Gap, Grid.Gap),
		CellSize = UDim2.fromOffset(124, 140),
		FillDirectionMaxCells = 3,
	})

	local GridFrame = New("Frame", {
		Name = "CardGridCells",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
	}, {
		GridLayout,
	})

	local GridClip = New("Frame", {
		Name = "CardGridClip",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = 2,
	}, {
		GridFrame,
	})

	local EmptyLabel = New("TextLabel", {
		Name = "CardGridEmpty",
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 13,
		Text = Grid.EmptyText,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		LayoutOrder = 3,
	})

	local RootLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	})

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local OuterSlot = nil
	local RootParent = self.Container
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
			Name = "GridPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(14, 16, 16, 16),
		})
		OuterSlot = New("Frame", {
			Name = "CardGridSlot",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, { Divider, PadWrap })
		Creator.ApplyOrder(self.Container, OuterSlot, Config)
		RootParent = PadWrap
	end

	local RootFrame = New("Frame", {
		Name = "CardGrid",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Parent = RootParent,
	}, {
		RootLayout,
		HeaderFrame,
		GridClip,
		EmptyLabel,
	})

	if not InSection then
		Creator.ApplyOrder(self.Container, RootFrame, Config)
	end
	Grid.Frame = OuterSlot or RootFrame
	Creator.AttachOrderMethods(Grid, OuterSlot or RootFrame)

	EmptyLabel.TextColor3 = Creator.GetThemeProperty("SubText")

	local function UpdateOuterHeight(smooth)
		if Destroyed then
			return
		end
		local hHeader = 0
		if HeaderFrame.Visible then
			hHeader = HeaderLayout.AbsoluteContentSize.Y
			HeaderFrame.Size = UDim2.new(1, 0, 0, hHeader)
		end
		local gridContentH = GridClip.Visible and math.max(0, GridLayout.AbsoluteContentSize.Y) or 0
		GridFrame.Size = UDim2.new(1, 0, 0, gridContentH)
		if GridFrame.Parent and GridFrame.Parent.Name == "_PluentFade" then
			local fadePad = GridFrame.Parent:FindFirstChildOfClass("UIPadding")
			local padX = fadePad and (fadePad.PaddingLeft.Offset + fadePad.PaddingRight.Offset) or 0
			local padY = fadePad and (fadePad.PaddingTop.Offset + fadePad.PaddingBottom.Offset) or 0
			GridFrame.Parent.Size = UDim2.new(1, padX, 0, gridContentH + padY)
		end

		local total = 0
		local parts = 0
		if HeaderFrame.Visible and hHeader > 0 then
			total = total + hHeader
			parts = parts + 1
		end
		if GridClip.Visible and gridContentH > 0 then
			total = total + gridContentH
			parts = parts + 1
		end
		if EmptyLabel.Visible then
			total = total + 48
			parts = parts + 1
		end
		if parts > 1 then
			total = total + (parts - 1) * 8
		end
		if smooth and not Creator.IsReducedMotion() then
			Motion.spring(GridClip, { Size = UDim2.new(1, 0, 0, gridContentH) }, Motion.Preset.Smooth)
			Motion.spring(RootFrame, { Size = UDim2.new(1, 0, 0, total) }, Motion.Preset.Smooth)
		else
			Motion.set(GridClip, { Size = UDim2.new(1, 0, 0, gridContentH) })
			Motion.set(RootFrame, { Size = UDim2.new(1, 0, 0, total) })
		end
	end

	local function GetCardSurfacePalette(card)
		local isLight = Creator.IsLightTheme()
		local raised = Creator.GetThemeProperty("Raised") or Color3.fromRGB(42, 41, 46)
		local hover = Creator.GetThemeProperty("Hover") or Color3.fromRGB(52, 50, 56)
		local recessed = Creator.GetThemeProperty("Recessed") or Color3.fromRGB(22, 21, 25)
		local cardColor = card.Color

		local restBg = (card.Selected and cardColor)
			and Creator.MixColor(raised, cardColor, isLight and 0.08 or 0.09)
			or raised
		local highBg = cardColor
			and Creator.MixColor(hover, cardColor, isLight and 0.14 or 0.16)
			or hover
		local ledgeBg = isLight
			and Creator.MixColor(recessed, Color3.new(0, 0, 0), 0.10)
			or Creator.MixColor(recessed, Color3.new(0, 0, 0), 0.45)
		if card.Selected and cardColor then
			local jewel = Creator.SolidTone(cardColor, false)
			ledgeBg = Creator.MixColor(ledgeBg, jewel, 0.48)
		end
		local wellBg = cardColor
			and Creator.MixColor(recessed, cardColor, isLight and 0.18 or 0.24)
			or recessed
		return restBg, highBg, ledgeBg, wellBg
	end

	local function ApplyCardVisuals(card, animate)
		if card._Destroyed or not card.Frame then
			return
		end
		local restBg, highBg, ledgeBg, wellBg = GetCardSurfacePalette(card)
		if card._Sheen then
			card._Sheen.repaint(restBg, highBg)
		elseif card._Face then
			card._Face.BackgroundColor3 = restBg
		end

		if card._Ledge then
			if animate then
				Motion.spring(card._Ledge, { BackgroundColor3 = ledgeBg }, 8, 1)
			else
				card._Ledge.BackgroundColor3 = ledgeBg
			end
		end

		if card._MediaWell then
			if animate then
				Motion.spring(card._MediaWell, { BackgroundColor3 = wellBg }, 8, 1)
			else
				card._MediaWell.BackgroundColor3 = wellBg
				card._MediaWell.BackgroundTransparency = 0
			end
		end

		if card._WellStroke then
			local line = Creator.GetThemeProperty("Line")
			local targetWellRim = card.Color and Creator.MixColor(line, card.Color, card._Hovering and 0.55 or 0.35) or line
			if animate then
				Motion.spring(card._WellStroke, { Color = targetWellRim }, 8, 1)
			else
				card._WellStroke.Color = targetWellRim
				card._WellStroke.Transparency = 0
			end
		end

		-- Clean 1px $Line rest border -> refined tinted hover -> crisp 1.6px rarity/accent selected ring
		if card._SelectedStroke then
			local accent = card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
			local line = Creator.GetThemeProperty("Line")
			local strong = Creator.GetThemeProperty("Strong")
			local targetColor = card.Selected and (Creator.IsLightTheme() and GetReadableTextColor(accent) or accent)
				or (card._Hovering and (card.Color and Creator.MixColor(strong, card.Color, 0.48) or strong) or line)
			local targetThick = card.Selected and 1.6 or 1
			if animate then
				Motion.spring(card._SelectedStroke, { Color = targetColor, Transparency = 0, Thickness = targetThick }, 8, 1)
			else
				card._SelectedStroke.Color = targetColor
				card._SelectedStroke.Transparency = 0
				card._SelectedStroke.Thickness = targetThick
			end
		end

		if card._TitleLabel then
			card._TitleLabel.Text = card.Title
			card._TitleLabel.TextColor3 = card.TitleColor or Creator.GetThemeProperty("Text")
		end
		if card._SubLabel then
			local hasSub = card.Subtitle ~= nil and card.Subtitle ~= ""
			card._SubLabel.Visible = hasSub
			card._SubLabel.Text = hasSub and card.Subtitle or ""
			card._SubLabel.TextColor3 = card.SubtitleColor and GetReadableTextColor(card.SubtitleColor)
				or (card.Color and GetReadableTextColor(card.Color) or Creator.GetThemeProperty("SubText"))
		end
		if card._MediaFallback and card._MediaFallback.Visible then
			card._MediaFallback.Text = GetInitial(card.Title)
			card._MediaFallback.TextColor3 = GetReadableTextColor(card.Color)
		end

		-- Recessed status chip (6px colored dot + crisp readable text; zero black text!)
		if card._BadgeFrame and card._BadgeLabel then
			local b = card.Badge
			if b and b.Text and b.Text ~= "" then
				local bColor = b.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
				card._BadgeFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
				card._BadgeFrame.BackgroundTransparency = 0
				if card._BadgeStroke then
					card._BadgeStroke.Color = b.Color and Creator.MixColor(Creator.GetThemeProperty("Line"), bColor, 0.4) or Creator.GetThemeProperty("Line")
				end
				if card._BadgeDot then
					card._BadgeDot.BackgroundColor3 = bColor
				end
				card._BadgeLabel.Text = b.Text
				card._BadgeLabel.TextColor3 = b.Color and GetReadableTextColor(bColor) or Creator.GetThemeProperty("SubText")
				card._BadgeFrame.Visible = true
			else
				card._BadgeFrame.Visible = false
			end
		end

		if card._LockFrame then
			card._LockFrame.Visible = card.Locked == true
			card._LockFrame.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
			card._LockFrame.BackgroundTransparency = 0
			if card._LockStroke then
				card._LockStroke.Color = Creator.GetThemeProperty("Line")
			end
			if card._LockIcon then
				ApplyIconSmall(card._LockIcon, "lock", Creator.GetThemeProperty("Warning") or Color3.fromRGB(230, 182, 85))
			end
		end

		-- Deepened jewel checkmark badge (hidden by default on compact text-only cards to avoid clutter;
		-- controllable via Grid config `ShowSelectedCheck = true | false`).
		if card._SelectedBadge then
			local hasMediaNow = (card._HasMedia ~= nil) and card._HasMedia or (Grid.ShowMediaWell ~= false)
			local allowCheck = (Grid.ShowSelectedCheck == true) or (Grid.ShowSelectedCheck == nil and hasMediaNow)
			local shouldShowCheck = allowCheck and card.Selected
			local accent = card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
			local jewelFill = Creator.SolidTone(accent, false)
			card._SelectedBadge.BackgroundColor3 = jewelFill
			if card._SelectedBadgeStroke then
				card._SelectedBadgeStroke.Color = Creator.GetThemeProperty("Raised")
			end
			if card._SelectedCheckIcon then
				ApplyIconSmall(card._SelectedCheckIcon, "check", Color3.new(1, 1, 1))
			end
			if shouldShowCheck then
				if animate and not card._SelectedBadge.Visible and not Creator.IsReducedMotion() then
					card._SelectedBadge.Size = UDim2.fromOffset(0, 0)
					card._SelectedBadge.Visible = true
					Motion.spring(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) }, 6.4, 0.56)
				else
					card._SelectedBadge.Visible = true
					Motion.set(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) })
				end
			else
				if animate and card._SelectedBadge.Visible and not Creator.IsReducedMotion() then
					Motion.spring(card._SelectedBadge, { Size = UDim2.fromOffset(0, 0) }, 10, 1, function()
						if (not card.Selected or not allowCheck) and card._SelectedBadge and card._SelectedBadge.Parent then
							card._SelectedBadge.Visible = false
						end
					end)
				else
					card._SelectedBadge.Visible = false
					Motion.set(card._SelectedBadge, { Size = UDim2.fromOffset(16, 16) })
				end
			end
		end
	end

	local function ApplyCardLayout(card, cardW, mediaH, hasMedia, isCompactIconGrid)
		if card._Destroyed or not card.Frame then
			return
		end
		card._HasMedia = hasMedia == true
		if hasMedia and isCompactIconGrid then
			-- Clean structured icon card: 40x40 framed medallion top-left, chips top-right, crisp text below
			card._MediaWell.Visible = true
			card._MediaWell.Size = UDim2.fromOffset(40, 40)
			card._MediaWell.Position = UDim2.fromOffset(11, 11)
			if card._MediaImg then
				card._MediaImg.Size = UDim2.fromOffset(card._Hovering and 22 or 20, card._Hovering and 22 or 20)
			end
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -11, 0, 12)
				if card._BadgeConstraint then
					card._BadgeConstraint.MaxSize = Vector2.new(math.max(36, cardW - 66), 21)
				end
			end
			if card._LockFrame then
				card._LockFrame.AnchorPoint = Vector2.new(1, 0)
				card._LockFrame.Position = UDim2.new(1, -11, 0, (card._BadgeFrame and card._BadgeFrame.Visible) and 36 or 12)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.fromOffset(47, 47)
			end
			card._TextHolder.Position = UDim2.fromOffset(11, 60)
			card._TextHolder.Size = UDim2.new(1, -22, 1, -70)
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			end
		elseif hasMedia then
			local wellInset = 9
			local wellW = math.max(36, cardW - wellInset * 2)
			card._MediaWell.Visible = true
			card._MediaWell.Size = UDim2.new(1, -(wellInset * 2), 0, mediaH)
			card._MediaWell.Position = UDim2.fromOffset(wellInset, wellInset)
			if card._IsIcon and card._MediaImg then
				local iconPx = math.clamp(math.floor(mediaH * 0.44), 24, 34)
				card._MediaImg.Size = UDim2.fromOffset(iconPx, iconPx)
			end
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -(wellInset + 5), 0, wellInset + 5)
				if card._BadgeConstraint then
					card._BadgeConstraint.MaxSize = Vector2.new(math.max(28, wellW - 28), 21)
				end
			end
			if card._LockFrame then
				card._LockFrame.AnchorPoint = Vector2.new(0, 0)
				card._LockFrame.Position = UDim2.fromOffset(wellInset + 5, wellInset + 5)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.fromOffset(wellInset + 13, card.Locked and (wellInset + 36) or (wellInset + 13))
			end
			card._TextHolder.Position = UDim2.fromOffset(11, wellInset + mediaH + 8)
			card._TextHolder.Size = UDim2.new(1, -22, 1, -(wellInset + mediaH + 16))
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			end
		else
			card._MediaWell.Visible = false
			if card._BadgeFrame then
				card._BadgeFrame.AnchorPoint = Vector2.new(1, 0)
				card._BadgeFrame.Position = UDim2.new(1, -11, 0, 10)
			end
			if card._LockFrame then
				card._LockFrame.Visible = card.Locked == true
				card._LockFrame.Position = UDim2.new(1, -11, 1, -28)
			end
			if card._SelectedBadge then
				card._SelectedBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				card._SelectedBadge.Position = UDim2.new(1, -14, 1, -14)
				if Grid.ShowSelectedCheck ~= true then
					card._SelectedBadge.Visible = false
				end
			end
			card._TextHolder.Position = UDim2.fromOffset(12, 10)
			card._TextHolder.Size = UDim2.new(1, -24, 1, -20)
			if card._TextLayout then
				card._TextLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			end
		end
	end

	local function GetFallbackWidth()
		local win = Library.Window
		if win and win.Size then
			local w = win.Size.X.Offset or 620
			local tabW = win.TabWidth or 0
			return math.max(180, w - tabW - 56)
		end
		return 400
	end

	local function ReflowLayout()
		if Destroyed then
			return
		end
		local rawW = math.floor(RootFrame.AbsoluteSize.X)
		local availW = rawW > 20 and rawW or GetFallbackWidth()
		LastLayoutW = availW

		local hasMedia = Grid.ShowMediaWell == true
		local hasRealImage = false
		local hasAnySubtitle = false
		local visibleCount = 0
		for _, card in ipairs(Grid.Cards) do
			if card._Matches then
				visibleCount = visibleCount + 1
			end
			if card.Image ~= nil and card.Image ~= "" then
				hasMedia = true
				if not card._IsIcon then
					hasRealImage = true
				end
			end
			if card.Subtitle ~= nil and card.Subtitle ~= "" then
				hasAnySubtitle = true
			end
		end
		if Grid.ShowMediaWell == false then
			hasMedia = false
		end
		local isCompactIconGrid = hasMedia and (not hasRealImage) and (Grid.ShowMediaWell ~= true)

		local cols
		if Grid.FixedColumns then
			cols = Grid.FixedColumns
		else
			local minW = isCompactIconGrid and math.max(Grid.MinCardWidth, 136) or Grid.MinCardWidth
			cols = math.floor((availW + Grid.Gap) / (minW + Grid.Gap))
			cols = math.clamp(cols, Grid.MinColumns, Grid.MaxColumns)
		end
		Grid.Columns = cols

		local totalGap = (cols - 1) * Grid.Gap
		local cardW = math.max(72, math.floor((availW - totalGap) / cols))
		local rowExactW = cols * cardW + totalGap
		local rightTrim = math.max(0, availW - rowExactW)

		if SearchFrame then
			SearchFrame.Size = UDim2.new(1, -rightTrim, 0, 34)
		end
		if FilterBar then
			FilterBar.Size = UDim2.new(1, -rightTrim, 0, 34)
		end

		local mediaH = 0
		local cardH
		if Grid.CardHeightOverride then
			cardH = Grid.CardHeightOverride
			if hasMedia then
				local textReserve = hasAnySubtitle and 40 or 24
				mediaH = math.max(32, cardH - textReserve - 16)
			end
		elseif isCompactIconGrid then
			mediaH = 40
			cardH = hasAnySubtitle and 108 or 88
		elseif hasMedia then
			mediaH = math.clamp(math.floor(cardW * Grid.MediaAspect), 54, 146)
			local textH = hasAnySubtitle and 38 or 22
			cardH = 9 + mediaH + 8 + textH + 12
		else
			cardH = hasAnySubtitle and 68 or 48
		end

		CurrentMediaH = mediaH

		GridLayout.FillDirectionMaxCells = cols
		GridLayout.CellPadding = UDim2.fromOffset(Grid.Gap, Grid.Gap)
		GridLayout.CellSize = UDim2.fromOffset(cardW, cardH)

		for _, card in ipairs(Grid.Cards) do
			ApplyCardLayout(card, cardW, mediaH, hasMedia, isCompactIconGrid)
		end

		local hasItems = visibleCount > 0
		GridClip.Visible = hasItems
		GridFrame.Visible = hasItems
		EmptyLabel.Visible = not hasItems

		if RawFilters then
			PlaceFilterPill(true)
		end
		UpdateOuterHeight(false)
	end

	local function ScheduleReflow()
		if ReflowPending or Destroyed then
			return
		end
		ReflowPending = true
		task.defer(function()
			ReflowPending = false
			if not Destroyed then
				ReflowLayout()
			end
		end)
	end

	ConnectInto(GridConns, RootFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
		local w = math.floor(RootFrame.AbsoluteSize.X)
		if w > 20 and w ~= LastLayoutW then
			ReflowLayout()
		end
	end)
	ConnectInto(GridConns, GridLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		UpdateOuterHeight()
	end)
	ConnectInto(GridConns, HeaderLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		UpdateOuterHeight()
	end)

	-- Single Registry entry for the whole grid + active Action Sheet (zero per-card Registry leaks)
	Creator.AddThemeObject(RootFrame, {
		BackgroundColor3 = function()
			UpdateSearchTheme()
			EmptyLabel.TextColor3 = Creator.GetThemeProperty("SubText")
			if RawFilters then
				UpdateFilterPillVisuals(true)
			end
			local iconPx = (CurrentMediaH <= 42) and 20 or math.clamp(math.floor(CurrentMediaH * 0.44), 22, 34)
			for _, card in ipairs(Grid.Cards) do
				ApplyCardVisuals(card, false)
				if card._MediaImg then
					card._IsIcon = ApplyMedia(card._MediaImg, card._MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
						return not card._Destroyed and not Destroyed
					end, iconPx)
				end
			end
			if ActiveSheet and ActiveSheet._RefreshTheme then
				ActiveSheet._RefreshTheme()
			end
		end,
	})

	local function ResolveActionsForCard(card)
		local raw = card.Actions
		if raw == nil then
			raw = Grid.DefaultActions
		end
		if type(raw) == "function" then
			local ok, result = pcall(raw, card, card.Data)
			if not ok then
				Library:SafeCallback(function()
					error(result, 0)
				end)
				return {}
			end
			if type(result) == "table" then
				return result
			end
			return {}
		elseif type(raw) == "table" then
			return raw
		end
		return {}
	end

	local function CloseActiveSheet(instant)
		if ActiveSheet then
			local s = ActiveSheet
			ActiveSheet = nil
			s:Close(instant)
		end
	end
	function Grid:CloseActions(instant)
		CloseActiveSheet(instant)
	end

	local function OpenCardSheet(card)
		if Destroyed or not card or card._Destroyed then
			return
		end
		local window = Library.Window
		if not window or not window.Root then
			return
		end

		local actions = ResolveActionsForCard(card)
		if #actions == 0 then
			if card.Callback then
				Library:SafeCallback(card.Callback, card, card.Data)
			elseif Grid.OnCardClick then
				Library:SafeCallback(Grid.OnCardClick, card, card.Data)
			end
			return
		end

		-- Close open dropdowns so modals inside Window.Root are never trapped behind DropdownDismiss (ZIndex 19)
		for _, drop in next, Library._OpenDropdowns or {} do
			if drop and drop.Opened and drop.Close then
				drop:Close(true)
			end
		end

		CloseActiveSheet(true)
		if Library._ActiveCardSheet then
			pcall(function()
				Library._ActiveCardSheet:Close(true)
			end)
		end

		local sheetConns = {}
		local sheetClosed = false
		local modalReleased = false
		local sheetAlive = function()
			return not sheetClosed and not Destroyed
		end

		local winAbs = window.Root.AbsoluteSize
		local winW = winAbs.X > 100 and winAbs.X or (window.Size and window.Size.X.Offset or 620)
		local winH = winAbs.Y > 100 and winAbs.Y or (window.Size and window.Size.Y.Offset or 480)
		local sheetW = math.clamp(math.floor(winW * 0.58), 264, 360)
		local innerPad = 14
		local innerW = sheetW - innerPad * 2

		local TintFrame = New("TextButton", {
			Name = "CardActionTint",
			Text = "",
			AutoButtonColor = false,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			ZIndex = 50,
			Parent = window.Root,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		})

		-- Native Frame (zero CanvasGroup text blur & zero offscreen render target VRAM cost!)
		local SheetContainer = New("Frame", {
			Name = "CardActionContainer",
			Size = UDim2.fromOffset(sheetW, 200),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 12),
			BackgroundTransparency = 1,
			ZIndex = 51,
			Parent = TintFrame,
		})

		-- Soft radial drop shadow (proven 9-slice asset)
		local SheetShadow = New("ImageLabel", {
			Name = "CardActionShadow",
			BackgroundTransparency = 1,
			Image = "rbxassetid://6014261993",
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(49, 49, 450, 450),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(1, 52, 1, 52),
			Position = UDim2.new(0.5, 0, 0.5, 4),
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = 1,
			ZIndex = 51,
			Parent = SheetContainer,
		})

		local SheetRoot = New("Frame", {
			Name = "CardActionSheet",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
			Active = true,
			ZIndex = 52,
			Parent = SheetContainer,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		})

		local SheetStroke = Creator.Stroke(nil, 0, 1, "inner")
		SheetStroke.Parent = SheetRoot

		local SheetContentLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		})

		local SheetContent = New("Frame", {
			Name = "SheetContent",
			Size = UDim2.new(1, -innerPad * 2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(innerPad, innerPad),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = SheetRoot,
		}, {
			SheetContentLayout,
		})

		local SheetObj = { Card = card }
		local ThemeUpdaters = {}

		function SheetObj._RefreshTheme()
			if sheetClosed then
				return
			end
			for _, fn in ipairs(ThemeUpdaters) do
				fn()
			end
		end

		local overlayPop = nil
		function SheetObj:Close(instant)
			if sheetClosed then
				return
			end
			sheetClosed = true
			if overlayPop then
				local pop = overlayPop
				overlayPop = nil
				pcall(pop)
			end
			if not modalReleased then
				modalReleased = true
				Library._ModalCount = math.max(0, (Library._ModalCount or 1) - 1)
				Library.DialogOpen = Library._ModalCount > 0
			end
			if Library._ActiveCardSheet == SheetObj then
				Library._ActiveCardSheet = nil
			end
			if ActiveSheet == SheetObj then
				ActiveSheet = nil
			end
			DisconnectAll(sheetConns)
			if instant or Creator.IsReducedMotion() then
				Motion.unwrap(SheetRoot)
				if TintFrame and TintFrame.Parent then
					TintFrame:Destroy()
				end
				return
			end
			-- Native zero-CanvasGroup fade + glide (zero Roblox white-flash VRAM bug!)
			Creator.Tween(TintFrame, { BackgroundTransparency = 1 }, Creator.Motion.Exit)
			Creator.Tween(SheetShadow, { ImageTransparency = 1 }, Creator.Motion.Exit)
			Creator.Tween(SheetContainer, {
				Position = UDim2.new(0.5, 0, 0.5, 8),
			}, Creator.Motion.Exit)
			local destroyed = false
			local function cleanup()
				if not destroyed then
					destroyed = true
					if TintFrame and TintFrame.Parent then
						TintFrame:Destroy()
					end
				end
			end
			Motion.leave(SheetRoot, {
				shift = Vector2.zero,
				speed = 8.2,
				done = cleanup,
			})
			task.delay(0.28, cleanup)
		end

		ActiveSheet = SheetObj
		Library._ActiveCardSheet = SheetObj
		Library._ModalCount = (Library._ModalCount or 0) + 1
		Library.DialogOpen = true

		local function ApplySheetShellTheme()
			local dialogBg = Creator.GetThemeProperty("Elevated") or Creator.GetThemeProperty("Dialog") or Color3.fromRGB(32, 32, 36)
			local baseLine = Creator.GetThemeProperty("Line") or Color3.fromRGB(66, 66, 80)
			SheetRoot.BackgroundColor3 = dialogBg
			SheetStroke.Color = baseLine
			SheetStroke.Transparency = 0
		end
		table.insert(ThemeUpdaters, ApplySheetShellTheme)

		-- Header
		local Header = New("Frame", {
			Size = UDim2.new(1, 0, 0, 52),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 53,
			Parent = SheetContent,
		})

		local ThumbWell = New("Frame", {
			Size = UDim2.fromOffset(52, 52),
			Position = UDim2.fromOffset(0, 0),
			ZIndex = 53,
			Parent = Header,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
		})

		local ThumbImg = New("ImageLabel", {
			Size = UDim2.new(1, -10, 1, -10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 54,
			Parent = ThumbWell,
		})
		local ThumbFallback = New("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 20,
			ZIndex = 54,
			Parent = ThumbWell,
		})

		local CloseBtn = New("TextButton", {
			Size = UDim2.fromOffset(28, 28),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 54,
			Parent = Header,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})
		local CloseIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 55,
			Parent = CloseBtn,
		})

		local closeHover = false
		local function ApplyHeaderTheme()
			local isLight = Creator.IsLightTheme()
			local recessed = Creator.GetThemeProperty("Recessed")
			local wellBg = card.Color
				and Creator.MixColor(recessed, card.Color, isLight and 0.24 or 0.26)
				or recessed
			ThumbWell.BackgroundColor3 = wellBg
			ThumbWell.BackgroundTransparency = 0
			ApplyMedia(ThumbImg, ThumbFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), sheetAlive, 28)
			CloseBtn.BackgroundColor3 = closeHover and Creator.GetThemeProperty("Hover") or Creator.GetThemeProperty("Raised")
			CloseBtn.BackgroundTransparency = 0
			ApplyIconSmall(CloseIcon, "x", Creator.GetThemeProperty("SubText"))
		end
		table.insert(ThemeUpdaters, ApplyHeaderTheme)

		ConnectInto(sheetConns, CloseBtn.MouseEnter, function()
			closeHover = true
			Creator.Tween(CloseBtn, { BackgroundColor3 = Creator.GetThemeProperty("Hover") }, Creator.Motion.Fast)
		end)
		ConnectInto(sheetConns, CloseBtn.MouseLeave, function()
			closeHover = false
			Creator.Tween(CloseBtn, { BackgroundColor3 = Creator.GetThemeProperty("Raised") }, Creator.Motion.Fast)
		end)
		ConnectInto(sheetConns, CloseBtn.Activated, function()
			SheetObj:Close()
		end)

		local MetaTextHolder = New("Frame", {
			Position = UDim2.fromOffset(62, 1),
			Size = UDim2.new(1, -98, 0, 50),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = Header,
		}, {
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 3),
			}),
		})

		local SheetTitleLbl = New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			Text = card.Title,
			LayoutOrder = 1,
			ZIndex = 54,
			Parent = MetaTextHolder,
		})
		table.insert(ThemeUpdaters, function()
			SheetTitleLbl.TextColor3 = card.TitleColor or Creator.GetThemeProperty("Text")
		end)

		if (card.Subtitle and card.Subtitle ~= "") or (card.Badge and card.Badge.Text) then
			local subRow = New("Frame", {
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				LayoutOrder = 2,
				ZIndex = 53,
				Parent = MetaTextHolder,
			})

			local badgeFrameRef = nil
			local subLblRef = nil

			if card.Badge and card.Badge.Text then
				local bCol = card.Badge.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
				local bStroke = Creator.Stroke("Line", 0, 1, "inner")
				local bDot = New("Frame", {
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = bCol,
					LayoutOrder = 1,
					ZIndex = 55,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})
				local bLbl = New("TextLabel", {
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					TextSize = 11,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					Text = card.Badge.Text,
					LayoutOrder = 2,
					ZIndex = 55,
				})
				badgeFrameRef = New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 0, 0.5, 0),
					Size = UDim2.fromOffset(0, 21),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 0,
					ZIndex = 54,
					Parent = subRow,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 6) }),
					bStroke,
					New("UIPadding", {
						PaddingLeft = UDim.new(0, 7),
						PaddingRight = UDim.new(0, 8),
					}),
					New("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
					}),
					New("UISizeConstraint", { MaxSize = Vector2.new(130, 21) }),
					bDot,
					bLbl,
				})
				table.insert(ThemeUpdaters, function()
					local col = card.Badge.Color or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
					badgeFrameRef.BackgroundColor3 = Creator.GetThemeProperty("Recessed")
					bStroke.Color = Creator.MixColor(Creator.GetThemeProperty("Line"), col, 0.42)
					bDot.BackgroundColor3 = col
					bLbl.TextColor3 = card.Badge.TextColor or GetReadableTextColor(col)
				end)
			end

			if card.Subtitle and card.Subtitle ~= "" then
				subLblRef = New("TextLabel", {
					Size = UDim2.new(1, 0, 1, 0),
					Position = UDim2.fromOffset(0, 0),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					Text = card.Subtitle,
					ZIndex = 54,
					Parent = subRow,
				})
				local function syncSubBounds()
					if not subLblRef or not subLblRef.Parent then
						return
					end
					if badgeFrameRef then
						local bw = math.ceil(badgeFrameRef.AbsoluteSize.X)
						if bw > 0 then
							subLblRef.Position = UDim2.fromOffset(bw + 6, 0)
							subLblRef.Size = UDim2.new(1, -(bw + 6), 1, 0)
						end
					end
				end
				if badgeFrameRef then
					ConnectInto(sheetConns, badgeFrameRef:GetPropertyChangedSignal("AbsoluteSize"), syncSubBounds)
					task.defer(syncSubBounds)
				end
				table.insert(ThemeUpdaters, function()
					subLblRef.TextColor3 = GetReadableTextColor(card.SubtitleColor or card.Color)
				end)
			end
		end

		-- Non-yielding wrapped description via AutomaticSize.Y inside SheetContent UIListLayout
		if card.Description and card.Description ~= "" then
			local descLbl = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				TextWrapped = true,
				RichText = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Text = card.Description,
				LayoutOrder = 2,
				ZIndex = 53,
				Parent = SheetContent,
			})
			table.insert(ThemeUpdaters, function()
				descLbl.TextColor3 = Creator.GetThemeProperty("SubText")
			end)
		end

		-- Optional Meta tiles (refined elevated look with crisp 12px/15px hierarchy)
		if type(card.Meta) == "table" and #card.Meta > 0 then
			local metaCols = (#card.Meta == 1) and 1 or (#card.Meta == 3 and 3 or 2)
			local metaGap = 7
			local tileW = math.floor((innerW - (metaCols - 1) * metaGap) / metaCols)
			local tileH = 48
			local rows = math.ceil(#card.Meta / metaCols)

			local MetaGrid = New("Frame", {
				Size = UDim2.new(1, 0, 0, rows * tileH + (rows - 1) * metaGap),
				BackgroundTransparency = 1,
				LayoutOrder = 3,
				ZIndex = 53,
				Parent = SheetContent,
			}, {
				New("UIGridLayout", {
					CellSize = UDim2.fromOffset(tileW, tileH),
					CellPadding = UDim2.fromOffset(metaGap, metaGap),
					FillDirectionMaxCells = metaCols,
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})

			for i, entry in ipairs(card.Meta) do
				local mLabel = type(entry) == "table" and tostring(entry.Label or entry.Key or "") or ""
				local mVal = type(entry) == "table" and tostring(entry.Value or "") or tostring(entry)
				local mCol = type(entry) == "table" and Creator.ResolveColor(entry.Color) or nil

				local tileStroke = Creator.Stroke("Line", 0, 1, "inner")
				local tile = New("Frame", {
					LayoutOrder = i,
					ZIndex = 53,
					Parent = MetaGrid,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 9) }),
					tileStroke,
					New("UIPadding", {
						PaddingLeft = UDim.new(0, 11),
						PaddingRight = UDim.new(0, 11),
						PaddingTop = UDim.new(0, 6),
						PaddingBottom = UDim.new(0, 6),
					}),
					New("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 2),
					}),
				})

				local mLabelObj = nil
				if mLabel ~= "" then
					mLabelObj = New("TextLabel", {
						Size = UDim2.new(1, 0, 0, 14),
						BackgroundTransparency = 1,
						FontFace = Creator.Font(Enum.FontWeight.Medium),
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Creator.TruncateMode,
						Text = mLabel,
						ZIndex = 54,
						Parent = tile,
					})
				end
				local mValObj = New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.Bold),
					TextSize = 15,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Creator.TruncateMode,
					Text = mVal,
					ZIndex = 54,
					Parent = tile,
				})
				table.insert(ThemeUpdaters, function()
					tile.BackgroundColor3 = Creator.GetThemeProperty("Panel")
					tile.BackgroundTransparency = 0
					tileStroke.Color = Creator.GetThemeProperty("Line")
					if mLabelObj then
						mLabelObj.TextColor3 = Creator.GetThemeProperty("SubText")
					end
					mValObj.TextColor3 = mCol and GetReadableTextColor(mCol) or Creator.GetThemeProperty("Text")
				end)
			end
		end

		-- Action buttons stack (cohesive sculpted rows, clean tinted icon cues, zero muddy tints!)
		local actionGap = 7
		local rawActionsH = 0
		for i, act in ipairs(actions) do
			local hasDesc = act.Description ~= nil and act.Description ~= ""
			rawActionsH = rawActionsH + (hasDesc and 52 or 42)
			if i > 1 then
				rawActionsH = rawActionsH + actionGap
			end
		end

		local ActionScroll = New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, rawActionsH),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollingEnabled = false,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			LayoutOrder = 4,
			ZIndex = 53,
			Parent = SheetContent,
		}, {
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, actionGap),
			}),
			New("UIPadding", {
				Name = "ScrollPad",
				PaddingRight = UDim.new(0, 0),
			}),
		})
		local ActionScrollPad = ActionScroll:FindFirstChild("ScrollPad")

		local function ReflowSheetHeight()
			if sheetClosed then
				return
			end
			local curWinAbs = window.Root.AbsoluteSize
			local curH = curWinAbs.Y > 100 and curWinAbs.Y or winH
			local curMaxSheetH = math.max(180, math.floor(curH - 36))
			local topUsed = innerPad + innerPad
			for _, child in ipairs(SheetContent:GetChildren()) do
				if child:IsA("GuiObject") and child ~= ActionScroll then
					topUsed = topUsed + child.AbsoluteSize.Y + 10
				end
			end
			local maxListH = math.max(44, curMaxSheetH - topUsed)
			local listH = math.min(rawActionsH, maxListH)
			local needsScroll = rawActionsH > (listH + 1)

			ActionScroll.Size = UDim2.new(1, 0, 0, listH)
			ActionScroll.ScrollingEnabled = needsScroll
			ActionScroll.ScrollBarThickness = needsScroll and 3 or 0
			ActionScroll.ScrollBarImageTransparency = needsScroll and 0.72 or 1
			ActionScroll.ScrollBarImageColor3 = Creator.IsLightTheme() and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
			ActionScroll.CanvasSize = UDim2.fromOffset(0, needsScroll and rawActionsH or 0)
			if ActionScrollPad then
				ActionScrollPad.PaddingRight = UDim.new(0, needsScroll and 6 or 0)
			end

			local totalSheetH = math.min(curMaxSheetH, topUsed + listH)
			SheetContainer.Size = UDim2.fromOffset(sheetW, totalSheetH)
		end

		for i, act in ipairs(actions) do
			local actType = act.Type == "Toggle" and "Toggle" or "Button"
			local actDisabled = act.Disabled == true
			local hasDesc = act.Description ~= nil and act.Description ~= ""
			local variant = act.Variant
			local semanticKey = nil
			if variant == "Primary" or variant == "Accent" then
				semanticKey = "Accent"
			elseif variant == "Success" then
				semanticKey = "Success"
			elseif variant == "Danger" then
				semanticKey = "Danger"
			elseif variant == "Warning" then
				semanticKey = "Warning"
			end
			local customCol = Creator.ResolveColor(act.Color)
			local isSolid = act.Solid == true and (customCol ~= nil or semanticKey ~= nil)
			local rowH = hasDesc and 52 or 42
			-- Only apply subtle danger tint on destructive button rows; keep Toggle & Accent rows clean on $Raised!
			local emphasisTinted = (actType == "Button" and semanticKey == "Danger")

			local ActBtn = New("TextButton", {
				Size = UDim2.new(1, 0, 0, rowH),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = i,
				ZIndex = 53,
				Parent = ActionScroll,
			})

			local ActLedge = nil
			local ActStroke = (not isSolid) and Creator.Stroke("Line", 0, 1, "inner") or nil
			local ActFace = New("Frame", {
				Name = "Face",
				Position = UDim2.new(),
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = actDisabled and 0.45 or 0,
				ZIndex = 54,
				Parent = ActBtn,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 9) }),
			})
			if ActStroke then
				ActStroke.Parent = ActFace
			end

			local function resolveActSurfaces(t)
				t = t or Creator.GetTheme()
				local raised = t.Raised
				local hover = t.Hover
				local surfCol = customCol or (semanticKey and t[semanticKey]) or nil
				if isSolid and surfCol then
					local fill, ink = Creator.SolidTone(surfCol, semanticKey == "Accent" and customCol == nil)
					local high = fill:Lerp(Color3.new(1, 1, 1), 0.14)
					local subInk = ink:Lerp(fill, 0.22)
					return fill, high, nil, ink, subInk, ink, fill
				elseif surfCol and emphasisTinted then
					local dangerInk = GetReadableTextColor(surfCol)
					return raised, hover, nil, dangerInk, t.SubText, dangerInk, surfCol
				else
					local iconTint = surfCol and GetReadableTextColor(surfCol) or t.SubText
					return raised, hover, nil, t.Text, t.SubText, iconTint, surfCol
				end
			end

			local ActSheen = Creator.Sheen(ActFace, function(t)
				local rest = resolveActSurfaces(t)
				return rest
			end, function(t)
				local _, high = resolveActSurfaces(t)
				return high
			end)

			local textOffsetX = 13
			local rightReserve = actType == "Toggle" and 64 or 32
			local ActIcon = nil
			if act.Icon then
				ActIcon = New("ImageLabel", {
					Size = UDim2.fromOffset(16, 16),
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 13, 0.5, 0),
					BackgroundTransparency = 1,
					ImageTransparency = actDisabled and 0.5 or 0,
					ZIndex = 56,
					Parent = ActFace,
				})
				if ApplyIconSmall(ActIcon, act.Icon, Creator.GetThemeProperty("SubText"), sheetAlive) then
					textOffsetX = 38
				else
					ActIcon:Destroy()
					ActIcon = nil
				end
			end

			local labelStack = New("Frame", {
				Position = UDim2.fromOffset(textOffsetX, 0),
				Size = UDim2.new(1, -(textOffsetX + rightReserve), 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 56,
				Parent = ActFace,
			}, {
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Vertical,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 1),
				}),
			})

			local actTitleLbl = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundTransparency = 1,
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Creator.TruncateMode,
				Text = tostring(act.Title or "Action"),
				TextTransparency = actDisabled and 0.45 or 0,
				ZIndex = 56,
				Parent = labelStack,
			})

			local actDescLbl = nil
			if hasDesc then
				actDescLbl = New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16),
					BackgroundTransparency = 1,
					FontFace = Creator.Font(Enum.FontWeight.Regular),
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Creator.TruncateMode,
					Text = tostring(act.Description),
					TextTransparency = actDisabled and 0.45 or 0,
					ZIndex = 56,
					Parent = labelStack,
				})
			end

			if actType == "Toggle" then
				local rawVal = act.Value
				if rawVal == nil then
					rawVal = act.Default
				end
				local state = rawVal == true
				local hovering = false
				local toggleToken = 0

				local Thumb = New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.fromOffset(16, 16),
					Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					ZIndex = 57,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local TrackStroke = Creator.Stroke("Strong", 0.3, 1, "inner")
				local Track = New("Frame", {
					Size = UDim2.fromOffset(42, 22),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					ZIndex = 56,
					Parent = ActFace,
				}, {
					New("UICorner", { CornerRadius = UDim.new(1, 0) }),
					TrackStroke,
					Thumb,
				})

				local function applyToggleVisual(smooth, bouncy)
					local _, _, deep, tCol, dCol, iCol, surfCol = resolveActSurfaces()
					local rawActive = surfCol or card.Color or SectionAccent or Creator.GetThemeProperty("Accent")
					local activeCol, thumbOn = Creator.SolidTone(rawActive, surfCol == nil and card.Color == nil)
					if ActLedge and deep then
						ActLedge.BackgroundColor3 = deep
					end
					if ActStroke then
						ActStroke.Color = hovering and Creator.GetThemeProperty("Strong") or Creator.GetThemeProperty("Line")
					end
					actTitleLbl.TextColor3 = Creator.ResolveColor(act.TitleColor) or tCol
					if actDescLbl then actDescLbl.TextColor3 = dCol end
					if ActIcon then ActIcon.ImageColor3 = Creator.ResolveColor(act.IconColor) or iCol end
					local targetW = (hovering and not actDisabled) and 19 or 16
					local targetPos = state and UDim2.new(1, -(targetW + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
					local thumbCol = state and thumbOn or Creator.GetThemeProperty("ToggleSlider")
					local trackCol = state and activeCol or Creator.GetThemeProperty("Hover")
					local strokeCol = state and activeCol or Creator.GetThemeProperty("Strong")
					ActSheen.draw()
					if smooth and bouncy and not Creator.IsReducedMotion() then
						toggleToken += 1
						local myTok = toggleToken
						Motion.spring(Track, { BackgroundColor3 = trackCol }, 6.8, 1)
						Motion.spring(TrackStroke, { Color = strokeCol }, 6.8, 1)
						Motion.spring(Thumb, { BackgroundColor3 = thumbCol }, 6.8, 1)
						local stretchPos = state and UDim2.new(1, -25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
						Motion.spring(Thumb, { Position = stretchPos }, 7.5, 0.82)
						Motion.spring(Thumb, { Size = UDim2.fromOffset(22, 14) }, 12.5, 1, function()
							if myTok ~= toggleToken or not Thumb.Parent then
								return
							end
							local endW = (hovering and not actDisabled) and 19 or 16
							Motion.spring(Thumb, { Size = UDim2.fromOffset(endW, 16) }, 6.2, 0.62)
							Motion.spring(Thumb, { Position = state and UDim2.new(1, -(endW + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 6.5, 0.72)
						end)
					elseif smooth then
						Motion.spring(Track, { BackgroundColor3 = trackCol }, 7, 1)
						Motion.spring(TrackStroke, { Color = strokeCol }, 7, 1)
						Motion.spring(Thumb, { Position = targetPos, Size = UDim2.fromOffset(targetW, 16), BackgroundColor3 = thumbCol }, 7.5, 0.78)
					else
						Track.BackgroundColor3 = trackCol
						TrackStroke.Color = strokeCol
						Thumb.Position = targetPos
						Thumb.Size = UDim2.fromOffset(targetW, 16)
						Thumb.BackgroundColor3 = thumbCol
					end
				end

				table.insert(ThemeUpdaters, function()
					applyToggleVisual(false, false)
				end)

				if not actDisabled then
					ConnectInto(sheetConns, ActBtn.MouseEnter, function(x)
						hovering = true
						ActSheen.move(x)
						ActSheen.hover(true)
						applyToggleVisual(true, false)
					end)
					ConnectInto(sheetConns, ActBtn.MouseMoved, function(x)
						ActSheen.move(x)
					end)
					ConnectInto(sheetConns, ActBtn.MouseLeave, function()
						hovering = false
						ActSheen.hover(false)
						Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.65)
						applyToggleVisual(true, false)
					end)
					ConnectInto(sheetConns, ActBtn.InputBegan, function(input)
						if Overlay.IsPress(input) then
							ActSheen.press(input.Position.X)
							Motion.spring(ActFace, { Position = UDim2.fromOffset(0, 1) }, 14, 1)
						end
					end)
					ConnectInto(sheetConns, ActBtn.InputEnded, function(input)
						if Overlay.IsPress(input) then
							Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.58)
						end
					end)
					ConnectInto(sheetConns, ActBtn.Activated, function()
						state = not state
						act.Value = state
						applyToggleVisual(true, true)
						if act.Callback then
							Library:SafeCallback(act.Callback, state, card, card.Data, function()
								SheetObj:Close()
							end)
						end
						if Grid.OnAction then
							Library:SafeCallback(Grid.OnAction, act, card, card.Data, state)
						end
					end)
				end
			else
				local RightArrow = New("ImageLabel", {
					Size = UDim2.fromOffset(14, 14),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					BackgroundTransparency = 1,
					ImageTransparency = actDisabled and 0.65 or 0.12,
					ZIndex = 56,
					Parent = ActFace,
				})
				ApplyIconSmall(RightArrow, "chevron-right", Creator.GetThemeProperty("SubText"), sheetAlive)

				local hovering = false
				local function applyBtnVisual()
					local _, _, deep, tCol, dCol, iCol, surfCol = resolveActSurfaces()
					if ActLedge and deep then
						ActLedge.BackgroundColor3 = deep
					end
					if ActStroke then
						ActStroke.Color = hovering and ((emphasisTinted and surfCol) or Creator.GetThemeProperty("Strong")) or Creator.GetThemeProperty("Line")
						ActStroke.Transparency = 0
					end
					actTitleLbl.TextColor3 = Creator.ResolveColor(act.TitleColor) or tCol
					if actDescLbl then actDescLbl.TextColor3 = dCol end
					if ActIcon then ActIcon.ImageColor3 = Creator.ResolveColor(act.IconColor) or iCol end
					RightArrow.ImageColor3 = isSolid and tCol or (surfCol and GetReadableTextColor(surfCol) or Creator.GetThemeProperty("SubText"))
					ActSheen.draw()
				end

				table.insert(ThemeUpdaters, applyBtnVisual)

				if not actDisabled then
					ConnectInto(sheetConns, ActBtn.MouseEnter, function(x)
						hovering = true
						ActSheen.move(x)
						ActSheen.hover(true)
						applyBtnVisual()
						Motion.spring(RightArrow, { Position = UDim2.new(1, -9, 0.5, 0) }, 7, 0.78)
					end)
					ConnectInto(sheetConns, ActBtn.MouseMoved, function(x)
						ActSheen.move(x)
					end)
					ConnectInto(sheetConns, ActBtn.MouseLeave, function()
						hovering = false
						ActSheen.hover(false)
						applyBtnVisual()
						Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.65)
						Motion.spring(RightArrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 6.5, 0.82)
					end)
					ConnectInto(sheetConns, ActBtn.InputBegan, function(input)
						if Overlay.IsPress(input) then
							ActSheen.press(input.Position.X)
							Motion.spring(ActFace, { Position = UDim2.fromOffset(0, isSolid and 2 or 1) }, 14, 1)
						end
					end)
					ConnectInto(sheetConns, ActBtn.InputEnded, function(input)
						if Overlay.IsPress(input) then
							Motion.spring(ActFace, { Position = UDim2.new() }, 6.5, 0.58)
						end
					end)
					ConnectInto(sheetConns, ActBtn.Activated, function()
						local closeFn = function()
							SheetObj:Close()
						end
						if act.Callback then
							Library:SafeCallback(act.Callback, card, card.Data, closeFn)
						end
						if Grid.OnAction then
							Library:SafeCallback(Grid.OnAction, act, card, card.Data)
						end
						if act.CloseOnClick ~= false then
							SheetObj:Close()
						end
					end)
				end
			end
		end

		SheetObj._RefreshTheme()
		ReflowSheetHeight()
		ConnectInto(sheetConns, SheetContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"), ReflowSheetHeight)
		ConnectInto(sheetConns, window.Root:GetPropertyChangedSignal("AbsoluteSize"), ReflowSheetHeight)

		overlayPop = Overlay.Push(function()
			SheetObj:Close()
		end)

		ConnectInto(sheetConns, TintFrame.Activated, function()
			SheetObj:Close()
		end)

		if Creator.IsReducedMotion() then
			TintFrame.BackgroundTransparency = 0.54
			SheetShadow.ImageTransparency = 0.56
			SheetContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
		else
			-- Native zero-CanvasGroup fade-in (zero white flash, razor-sharp glyphs on every frame!)
			Motion.enter(SheetRoot, { shift = Vector2.zero, speed = 5.4 })
			Creator.Tween(TintFrame, { BackgroundTransparency = 0.54 }, Creator.Motion.Entrance)
			Creator.Tween(SheetShadow, { ImageTransparency = 0.56 }, Creator.Motion.Entrance)
			Creator.Tween(SheetContainer, {
				Position = UDim2.new(0.5, 0, 0.5, 0),
			}, Creator.Motion.Entrance)
		end
	end

	local function MatchesCriteria(card)
		if Grid.SearchFilter ~= "" then
			local needle = string.lower(Grid.SearchFilter)
			local hay = string.lower(
				(card.Title or "")
				.. "\n" .. (card.Subtitle or "")
				.. "\n" .. StripRichText(card.Description)
				.. "\n" .. (card.Badge and card.Badge.Text or "")
			)
			if not string.find(hay, needle, 1, true) then
				return false
			end
		end

		if RawFilters and Grid.ActiveFilter ~= nil and Grid.ActiveFilter ~= "All" then
			if Grid.MatchFilter then
				local ok, matched = pcall(Grid.MatchFilter, card, Grid.ActiveFilter)
				if not ok then
					Library:SafeCallback(function() error(matched, 0) end)
				elseif not matched then
					return false
				end
			else
				local target = string.lower(tostring(Grid.ActiveFilter))
				local candidate = card.Filter or card.Category or card.Rarity or card.Tag
				local found = false
				if candidate ~= nil and string.lower(tostring(candidate)) == target then
					found = true
				end
				if not found and card.Subtitle and string.find(string.lower(card.Subtitle), target, 1, true) then
					found = true
				end
				if not found and card.Badge and card.Badge.Text and string.find(string.lower(card.Badge.Text), target, 1, true) then
					found = true
				end
				if not found then
					return false
				end
			end
		end

		if Grid.FilterFn then
			local ok, matched = pcall(Grid.FilterFn, card)
			if not ok then
				Library:SafeCallback(function() error(matched, 0) end)
			elseif not matched then
				return false
			end
		end

		return true
	end

	local function ApplyOrderAndFilter()
		local ordered = {}
		for i, card in ipairs(Grid.Cards) do
			ordered[i] = card
		end
		local hasSort = type(Grid.SortFn) == "function"
		if hasSort then
			table.sort(ordered, Grid.SortFn)
		end
		for i, card in ipairs(ordered) do
			card._Matches = MatchesCriteria(card)
			if card.Frame then
				card.Frame.LayoutOrder = hasSort and i or (card.LayoutOrder ~= nil and card.LayoutOrder or i)
				card.Frame.Visible = card._Matches
			end
		end
	end

	function Grid:Refresh(slideDir)
		if Destroyed then
			return
		end
		ApplyOrderAndFilter()
		ReflowLayout()
		if type(slideDir) == "number" and slideDir ~= 0 and GridClip.Visible and not Creator.IsReducedMotion() then
			Motion.unwrap(GridFrame)
			Motion.enter(GridFrame, { shift = Vector2.new(slideDir * 34, 0), speed = 5.8, bleed = 0 })
		end
	end

	local function CreateCardInternal(cardConfig, deferRefresh)
		cardConfig = cardConfig or {}
		NextAutoId = NextAutoId + 1
		local id = cardConfig.Id ~= nil and cardConfig.Id or ("card_" .. tostring(NextAutoId))

		if Grid.CardById[id] then
			local oldCard = Grid.CardById[id]
			if ActiveSheet and ActiveSheet.Card == oldCard then
				CloseActiveSheet(true)
			end
			for i = #Grid.Cards, 1, -1 do
				if Grid.Cards[i] == oldCard then
					table.remove(Grid.Cards, i)
					break
				end
			end
			oldCard:Destroy(true)
		end

		local cardConns = {}
		local card = {
			Id = id,
			Title = tostring(cardConfig.Title or "Item"),
			Subtitle = cardConfig.Subtitle ~= nil and tostring(cardConfig.Subtitle) or nil,
			Description = cardConfig.Description ~= nil and tostring(cardConfig.Description) or nil,
			Image = cardConfig.Image or cardConfig.Icon,
			ImageColor = Creator.ResolveColor(cardConfig.ImageColor),
			Color = Creator.ResolveColor(cardConfig.Color or cardConfig.RarityColor or cardConfig.Accent),
			TitleColor = Creator.ResolveColor(cardConfig.TitleColor),
			SubtitleColor = Creator.ResolveColor(cardConfig.SubtitleColor),
			Badge = NormalizeBadge(cardConfig.Badge, cardConfig.BadgeColor),
			Selected = cardConfig.Selected == true,
			Locked = cardConfig.Locked == true,
			Meta = cardConfig.Meta,
			Filter = cardConfig.Filter or cardConfig.Category or cardConfig.Rarity or cardConfig.Tag,
			Category = cardConfig.Category,
			Rarity = cardConfig.Rarity,
			Tag = cardConfig.Tag,
			Data = cardConfig.Data,
			Callback = cardConfig.Callback,
			Actions = cardConfig.Actions,
			OpenActionsOnClick = cardConfig.OpenActionsOnClick,
			LayoutOrder = cardConfig.LayoutOrder,
			_Matches = true,
			_Hovering = false,
			_Pressing = false,
			_Destroyed = false,
			_LastStrokeAlpha = nil,
		}

		local SelectedStroke = Creator.Stroke(nil, 0, 1, "inner")

		local MediaImg = New("ImageLabel", {
			Name = "CardMediaImage",
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		})

		local MediaFallback = New("TextLabel", {
			Name = "CardMediaFallback",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 18,
			TextColor3 = GetReadableTextColor(card.Color),
			ZIndex = 4,
		})

		local BadgeConstraint = New("UISizeConstraint", {
			MaxSize = Vector2.new(96, 21),
		})

		local BadgeDot = New("Frame", {
			Size = UDim2.fromOffset(6, 6),
			LayoutOrder = 1,
			ZIndex = 7,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local BadgeLabel = New("TextLabel", {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 11,
			Text = "",
			LayoutOrder = 2,
			ZIndex = 7,
		})

		local BadgeStroke = Creator.Stroke(nil, 0, 1, "inner")
		local BadgeFrame = New("Frame", {
			Name = "CardBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -11, 0, 12),
			Size = UDim2.fromOffset(0, 21),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0,
			ClipsDescendants = true,
			Visible = false,
			ZIndex = 6,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 6) }),
			BadgeStroke,
			BadgeConstraint,
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 6),
				PaddingRight = UDim.new(0, 7),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			BadgeDot,
			BadgeLabel,
		})

		local LockIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 7,
		})

		local LockStroke = Creator.Stroke(nil, 0, 1, "inner")
		local LockFrame = New("Frame", {
			Name = "CardLock",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -11, 0, 36),
			Size = UDim2.fromOffset(21, 21),
			BackgroundTransparency = 0,
			Visible = false,
			ZIndex = 6,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 6) }),
			LockStroke,
			LockIcon,
		})

		local SelectedBadgeStroke = Creator.Stroke(nil, 0, 1.5, "outer")
		SelectedBadgeStroke.Color = Color3.fromRGB(32, 31, 36)

		local SelectedCheckIcon = New("ImageLabel", {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 8,
		})

		local SelectedBadge = New("Frame", {
			Name = "CardSelectedCheck",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(47, 47),
			Size = UDim2.fromOffset(16, 16),
			Visible = false,
			ZIndex = 7,
		}, {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			SelectedBadgeStroke,
			SelectedCheckIcon,
		})

		local WellStroke = Creator.Stroke(nil, 0, 1, "inner")
		local MediaWell = New("Frame", {
			Name = "CardMediaWell",
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.fromOffset(11, 11),
			ZIndex = 3,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			WellStroke,
			MediaImg,
			MediaFallback,
		})

		local TitleLabel = New("TextLabel", {
			Name = "CardTitle",
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			LayoutOrder = 1,
			ZIndex = 4,
		})

		local SubLabel = New("TextLabel", {
			Name = "CardSubtitle",
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			LayoutOrder = 2,
			ZIndex = 4,
		})

		local TextLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		})

		local TextHolder = New("Frame", {
			Name = "CardText",
			Position = UDim2.fromOffset(11, 60),
			Size = UDim2.new(1, -22, 1, -70),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			TextLayout,
			TitleLabel,
			SubLabel,
		})

		local CardLedge = New("Frame", {
			Name = "CardLedge",
			Position = UDim2.fromOffset(0, 2),
			Size = UDim2.new(1, 0, 1, -2),
			ZIndex = 1,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 12) }),
		})

		local CardFace = New("Frame", {
			Name = "CardFace",
			Position = UDim2.new(),
			Size = UDim2.new(1, 0, 1, -2),
			ZIndex = 2,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 12) }),
			SelectedStroke,
			MediaWell,
			BadgeFrame,
			LockFrame,
			SelectedBadge,
			TextHolder,
		})

		local CardSheen = Creator.Sheen(CardFace, function()
			local restBg = GetCardSurfacePalette(card)
			return restBg
		end, function()
			local _, highBg = GetCardSurfacePalette(card)
			return highBg
		end)

		local CardBtn = New("TextButton", {
			Name = "Card_" .. tostring(id),
			Size = GridLayout.CellSize,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 1,
			Parent = GridFrame,
		}, {
			CardLedge,
			CardFace,
		})

		card.Frame = CardBtn
		card._Ledge = CardLedge
		card._Face = CardFace
		card._Sheen = CardSheen
		card._SelectedStroke = SelectedStroke
		card._MediaWell = MediaWell
		card._WellStroke = WellStroke
		card._MediaImg = MediaImg
		card._MediaFallback = MediaFallback
		card._BadgeFrame = BadgeFrame
		card._BadgeStroke = BadgeStroke
		card._BadgeDot = BadgeDot
		card._BadgeLabel = BadgeLabel
		card._BadgeConstraint = BadgeConstraint
		card._LockFrame = LockFrame
		card._LockStroke = LockStroke
		card._LockIcon = LockIcon
		card._SelectedBadge = SelectedBadge
		card._SelectedBadgeStroke = SelectedBadgeStroke
		card._SelectedCheckIcon = SelectedCheckIcon
		card._TextHolder = TextHolder
		card._TextLayout = TextLayout
		card._TitleLabel = TitleLabel
		card._SubLabel = SubLabel

		local iconPx = (CurrentMediaH <= 44) and 20 or math.clamp(math.floor(CurrentMediaH * 0.44), 22, 34)
		card._IsIcon = ApplyMedia(MediaImg, MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
			return not card._Destroyed and not Destroyed
		end, iconPx)
		ApplyCardVisuals(card, false)

		ConnectInto(cardConns, CardBtn.MouseEnter, function(x)
			if not Creator.CanHover() then
				return
			end
			card._Hovering = true
			CardSheen.move(x)
			CardSheen.hover(true)
			ApplyCardVisuals(card, true)
			if card._IsIcon and MediaImg and CurrentMediaH <= 44 then
				Motion.spring(MediaImg, { Size = UDim2.fromOffset(22, 22) }, 7, 0.65)
			end
		end)
		ConnectInto(cardConns, CardBtn.MouseMoved, function(x)
			if Creator.CanHover() then
				CardSheen.move(x)
			end
		end)
		ConnectInto(cardConns, CardBtn.MouseLeave, function()
			card._Hovering = false
			card._Pressing = false
			CardSheen.hover(false)
			Motion.spring(CardFace, { Position = UDim2.new() }, 6.5, 0.62)
			ApplyCardVisuals(card, true)
			if card._IsIcon and MediaImg and CurrentMediaH <= 44 then
				Motion.spring(MediaImg, { Size = UDim2.fromOffset(20, 20) }, 6.5, 0.8)
			end
		end)
		ConnectInto(cardConns, CardBtn.InputBegan, function(input)
			if Overlay.IsPress(input) then
				card._Pressing = true
				CardSheen.press(input.Position.X)
				Motion.spring(CardFace, { Position = UDim2.fromOffset(0, 2) }, 14, 1)
			end
		end)
		ConnectInto(cardConns, CardBtn.InputEnded, function(input)
			if Overlay.IsPress(input) then
				card._Pressing = false
				Motion.spring(CardFace, { Position = UDim2.new() }, 6.5, 0.58)
			end
		end)
		ConnectInto(cardConns, CardBtn.Activated, function()
			card._Pressing = false
			if card.OpenActionsOnClick == false then
				if card.Callback then
					Library:SafeCallback(card.Callback, card, card.Data)
				elseif Grid.OnCardClick then
					Library:SafeCallback(Grid.OnCardClick, card, card.Data)
				end
				return
			end
			OpenCardSheet(card)
		end)
		ConnectInto(cardConns, CardBtn.MouseButton2Click, function()
			if card.OpenActionsOnClick == false then
				OpenCardSheet(card)
			end
		end)

		local function refreshCardMedia()
			local px = math.clamp(math.floor(CurrentMediaH * 0.48), 28, 42)
			card._IsIcon = ApplyMedia(MediaImg, MediaFallback, card.Image, card.Title, card.ImageColor, card.Color or Creator.GetThemeProperty("SubText"), function()
				return not card._Destroyed and not Destroyed
			end, px)
		end

		function card:SetTitle(text)
			card.Title = tostring(text or "")
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetSubtitle(text)
			card.Subtitle = text ~= nil and tostring(text) or nil
			ApplyCardVisuals(card, false)
			ScheduleReflow()
			return card
		end

		function card:SetDescription(text)
			card.Description = text ~= nil and tostring(text) or nil
			return card
		end

		function card:SetImage(imageOrIcon, imageColor)
			card.Image = imageOrIcon
			if imageColor == false then
				card.ImageColor = nil
			elseif imageColor ~= nil then
				card.ImageColor = Creator.ResolveColor(imageColor)
			end
			refreshCardMedia()
			ScheduleReflow()
			return card
		end

		function card:SetColor(color)
			if color == false or color == nil then
				card.Color = nil
			else
				card.Color = Creator.ResolveColor(color)
			end
			refreshCardMedia()
			ApplyCardVisuals(card, true)
			return card
		end

		function card:SetBadge(badgeOrText, color)
			card.Badge = NormalizeBadge(badgeOrText, color)
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetSelected(selected)
			card.Selected = selected == true
			ApplyCardVisuals(card, true)
			return card
		end

		function card:SetLocked(locked)
			card.Locked = locked == true
			ApplyCardVisuals(card, false)
			return card
		end

		function card:SetMeta(meta)
			card.Meta = meta
			return card
		end

		function card:SetActions(actionsOrFn)
			card.Actions = actionsOrFn
			return card
		end

		function card:AddAction(actionConfig)
			if type(card.Actions) ~= "table" then
				card.Actions = {}
			end
			table.insert(card.Actions, actionConfig)
			return card
		end

		function card:Update(patch)
			if type(patch) ~= "table" then
				return card
			end
			if patch.Title ~= nil then card.Title = tostring(patch.Title) end
			if patch.Subtitle == false then
				card.Subtitle = nil
			elseif patch.Subtitle ~= nil then
				card.Subtitle = tostring(patch.Subtitle)
			end
			if patch.Description == false then
				card.Description = nil
			elseif patch.Description ~= nil then
				card.Description = tostring(patch.Description)
			end
			if patch.Color == false then
				card.Color = nil
			elseif patch.Color ~= nil then
				card.Color = Creator.ResolveColor(patch.Color)
			end
			if patch.TitleColor == false then
				card.TitleColor = nil
			elseif patch.TitleColor ~= nil then
				card.TitleColor = Creator.ResolveColor(patch.TitleColor)
			end
			if patch.SubtitleColor == false then
				card.SubtitleColor = nil
			elseif patch.SubtitleColor ~= nil then
				card.SubtitleColor = Creator.ResolveColor(patch.SubtitleColor)
			end
			if patch.ImageColor == false then
				card.ImageColor = nil
			elseif patch.ImageColor ~= nil then
				card.ImageColor = Creator.ResolveColor(patch.ImageColor)
			end
			if patch.Badge ~= nil then card.Badge = NormalizeBadge(patch.Badge, patch.BadgeColor) end
			if patch.Selected ~= nil then card.Selected = patch.Selected == true end
			if patch.Locked ~= nil then card.Locked = patch.Locked == true end
			if patch.Meta ~= nil then card.Meta = patch.Meta end
			if patch.Data ~= nil then card.Data = patch.Data end
			if patch.Actions ~= nil then card.Actions = patch.Actions end
			if patch.Image ~= nil or patch.Icon ~= nil then
				local nextImg = patch.Image ~= nil and patch.Image or patch.Icon
				if nextImg == false then
					card.Image = nil
				else
					card.Image = nextImg
				end
				refreshCardMedia()
			elseif patch.Color ~= nil then
				refreshCardMedia()
			end
			ApplyCardVisuals(card, true)
			ScheduleReflow()
			return card
		end

		function card:OpenActions()
			OpenCardSheet(card)
			return card
		end

		function card:Destroy(skipRefresh)
			if card._Destroyed then
				return
			end
			card._Destroyed = true
			if ActiveSheet and ActiveSheet.Card == card then
				CloseActiveSheet(true)
			end
			DisconnectAll(cardConns)
			if Grid.CardById[card.Id] == card then
				Grid.CardById[card.Id] = nil
			end
			if not skipRefresh then
				for i = #Grid.Cards, 1, -1 do
					if Grid.Cards[i] == card then
						table.remove(Grid.Cards, i)
						break
					end
				end
			end
			if card.Frame and card.Frame.Parent then
				card.Frame:Destroy()
			end
			if not skipRefresh and not Destroyed then
				Grid:Refresh()
			end
		end

		table.insert(Grid.Cards, card)
		Grid.CardById[id] = card

		if not deferRefresh then
			Grid:Refresh()
		end
		return card
	end

	local function ClearCardsInternal()
		CloseActiveSheet(true)
		-- O(n) teardown without repeated table.remove shifts
		for i = 1, #Grid.Cards do
			Grid.Cards[i]:Destroy(true)
		end
		table.clear(Grid.Cards)
		table.clear(Grid.CardById)
	end

	function Grid:AddCard(cardConfig)
		return CreateCardInternal(cardConfig, false)
	end

	function Grid:AddCards(list)
		if type(list) ~= "table" then
			return {}
		end
		local added = {}
		for _, cfg in ipairs(list) do
			table.insert(added, CreateCardInternal(cfg, true))
		end
		Grid:Refresh()
		return added
	end

	function Grid:Clear()
		ClearCardsInternal()
		Grid:Refresh()
	end

	function Grid:SetCards(list)
		ClearCardsInternal()
		if type(list) == "table" then
			for _, cfg in ipairs(list) do
				CreateCardInternal(cfg, true)
			end
		end
		Grid:Refresh()
	end
	Grid.SetItems = Grid.SetCards

	function Grid:RemoveCard(idOrCard)
		local target = type(idOrCard) == "table" and idOrCard or Grid.CardById[idOrCard]
		if target and target.Destroy then
			target:Destroy(false)
		end
	end

	function Grid:GetCard(id)
		return Grid.CardById[id]
	end

	function Grid:GetCards()
		local copy = {}
		for i, c in ipairs(Grid.Cards) do
			copy[i] = c
		end
		return copy
	end

	function Grid:SetSearch(text)
		text = tostring(text or "")
		Grid.SearchFilter = text
		if SearchBox then
			SearchBox.Text = text
		else
			Grid:Refresh()
		end
	end

	function Grid:SetFilter(value)
		local prevIdx = RawFilters and GetFilterIndex(Grid.ActiveFilter) or 1
		local nextIdx = RawFilters and GetFilterIndex(value) or 1
		local dir = (nextIdx >= prevIdx) and 1 or -1
		local changed = (Grid.ActiveFilter ~= value)
		Grid.ActiveFilter = value
		if RawFilters then
			UpdateFilterPillVisuals(false)
		end
		Grid:Refresh(changed and dir or 0)
	end

	function Grid:SetFilterFn(fn)
		Grid.FilterFn = fn
		Grid:Refresh()
	end

	function Grid:SetSort(fn)
		Grid.SortFn = fn
		Grid:Refresh()
	end

	function Grid:GetColumns()
		return Grid.Columns
	end

	function Grid:SetMinCardWidth(w)
		Grid.MinCardWidth = math.max(76, tonumber(w) or 116)
		Grid:Refresh()
	end

	function Grid:SetColumns(cols)
		Grid.FixedColumns = (type(cols) == "number" and cols >= 1) and math.floor(cols) or nil
		Grid:Refresh()
	end

	function Grid:SetGap(gap)
		Grid.Gap = math.max(0, tonumber(gap) or 8)
		Grid:Refresh()
	end

	function Grid:OpenCardActions(idOrCard)
		local target = type(idOrCard) == "table" and idOrCard or Grid.CardById[idOrCard]
		if target then
			OpenCardSheet(target)
		end
	end

	function Grid:Destroy()
		if Destroyed then
			return
		end
		Destroyed = true
		DisconnectAll(GridConns)
		ClearCardsInternal()
		Creator.Registry[RootFrame] = nil
		local destroyTarget = OuterSlot or RootFrame
		if destroyTarget and destroyTarget.Parent then
			destroyTarget:Destroy()
		end
		if Idx ~= nil then
			Library.Options[Idx] = nil
		end
	end

	local initialCards = Config.Cards or Config.Items
	if type(initialCards) == "table" and #initialCards > 0 then
		for _, cfg in ipairs(initialCards) do
			CreateCardInternal(cfg, true)
		end
	end
	Grid:Refresh()

	if Idx ~= nil then
		Library.Options[Idx] = Grid
	end
	return Grid
end

return Element

end,[22]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(22)
-- Syntax-highlighted Luau Code Block element (`AddCode`) with verified Copy button & Ctrl+C fallback.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)

local New = Creator.New

local ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
local KEYWORDS = {}
for word in ("and break continue do else elseif end export false for function if in local nil not or repeat return then true type until while"):gmatch("%a+") do
	KEYWORDS[word] = true
end

local function escape(s)
	return (s:gsub("[&<>\"']", ESCAPES))
end

local function scan(source, at)
	local char = source:sub(at, at)
	local comment = source:sub(at, at + 1) == "--"
	local level = source:match(comment and "^%-%-%[(=*)%[" or "^%[(=*)%[", at)
	if level then
		local _, stop = source:find("]" .. level .. "]", at, true)
		return stop or #source, comment and "Faint" or "Success"
	elseif comment then
		local stop = source:find("\n", at, true)
		return stop and (stop - 1) or #source, "Faint"
	elseif char == '"' or char == "'" or char == "`" then
		local stop = at + 1
		while stop < #source do
			local c = source:sub(stop, stop)
			if c == char or (c == "\n" and char ~= "`") then
				break
			end
			stop += (c == "\\" and 2 or 1)
		end
		return math.min(stop, #source), "Success"
	elseif char:match("%d") then
		local num = source:match("^0[xXbB][%x_]+", at)
			or source:match("^[%d_]+%.?%d*[eE][+-]?%d+", at)
			or source:match("^[%d_]+%.?%d*", at)
		return at + #num - 1, "Warning"
	end
	local word = source:match("^[%a_][%w_]*", at)
	if word then
		return at + #word - 1, KEYWORDS[word] and "AccentText" or nil
	end
	return at, nil
end

local function highlight(source, language, t)
	local parts = {}
	local function emit(text, role)
		if text == "" then
			return
		end
		local safe = escape(text)
		if role and t[role] then
			table.insert(parts, string.format('<font color="#%s">%s</font>', t[role]:ToHex(), safe))
		else
			table.insert(parts, safe)
		end
	end
	local at, plain = 1, 1
	local lang = string.lower(language or "luau")
	if lang == "lua" or lang == "luau" then
		while at <= #source do
			local stop, role = scan(source, at)
			if role then
				emit(source:sub(plain, at - 1))
				emit(source:sub(at, stop), role)
				plain = stop + 1
			end
			at = stop + 1
		end
	end
	emit(source:sub(plain))
	return table.concat(parts)
end

local Element = {}
Element.__index = Element
Element.__type = "Code"

function Element:New(Config)
	Config = Config or {}
	local Library = self.Library
	local source = tostring(Config.Code or Config.Content or "")
	local language = tostring(Config.Language or "luau")
	local title = Config.Title or language

	local CopyIcon = Icons.Image({ Icon = "copy", Size = UDim2.fromOffset(13, 13), Colors = { "SubText" } }).IconFrame
	CopyIcon.LayoutOrder = 1
	CopyIcon.ZIndex = 6

	local CopyLbl = New("TextLabel", {
		Text = "Copy",
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 13,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local CopyBtn = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Corner(6),
		Creator.Pad(0, 8, 0, 8),
		Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		CopyIcon,
		CopyLbl,
	})

	CopyBtn.MouseEnter:Connect(function()
		if Creator.CanHover() then
			Motion.spring(CopyBtn, { BackgroundTransparency = 0 }, 8, 1)
			Creator.Paint(CopyLbl, "TextColor3", "Text", 8)
			Creator.Paint(CopyIcon, "ImageColor3", "Text", 8)
		end
	end)
	CopyBtn.MouseLeave:Connect(function()
		Motion.spring(CopyBtn, { BackgroundTransparency = 1 }, 6.5, 1)
		Creator.Paint(CopyLbl, "TextColor3", "SubText", 6.5)
		Creator.Paint(CopyIcon, "ImageColor3", "SubText", 6.5)
	end)

	CopyBtn.Activated:Connect(function()
		if Creator.TryCopy(source) then
			Motion.spring(CopyIcon, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
				if CopyIcon and CopyIcon.Parent then
					Icons.Apply(CopyIcon, "check")
					CopyIcon.Rotation = -45
					Creator.Paint(CopyIcon, "ImageColor3", "Success", 8)
					Motion.spring(CopyIcon, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
				end
			end)
			Motion.spring(CopyLbl, { TextTransparency = 1 }, 14, 1, function()
				if CopyLbl and CopyLbl.Parent then
					CopyLbl.Text = "Copied"
					Motion.spring(CopyLbl, { TextTransparency = 0 }, 8, 1)
				end
			end)
			task.delay(1.4, function()
				if CopyLbl and CopyLbl.Parent then
					Motion.spring(CopyIcon, { ImageTransparency = 1, Rotation = 45 }, 12, 1, function()
						if CopyIcon and CopyIcon.Parent then
							Icons.Apply(CopyIcon, "copy")
							CopyIcon.Rotation = -45
							Creator.Paint(CopyIcon, "ImageColor3", "SubText", 6.5)
							Motion.spring(CopyIcon, { ImageTransparency = 0, Rotation = 0 }, 7, 0.7)
						end
					end)
					Motion.spring(CopyLbl, { TextTransparency = 1 }, 14, 1, function()
						if CopyLbl and CopyLbl.Parent then
							CopyLbl.Text = "Copy"
							Motion.spring(CopyLbl, { TextTransparency = 0 }, 8, 1)
						end
					end)
				end
			end)
		else
			Library:Notify({
				Title = "Clipboard unavailable",
				Content = "This executor does not expose setclipboard.",
				Tone = "warn",
				Duration = 4,
			})
		end
	end)

	local Header = New("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
	}, {
		New("TextLabel", {
			Text = title,
			FontFace = Creator.Mono(Enum.FontWeight.Medium),
			TextSize = 13,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.new(1, -90, 0, 17),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Creator.TruncateMode,
			BackgroundTransparency = 1,
			ZIndex = 5,
			ThemeTag = { TextColor3 = "SubText" },
		}),
		CopyBtn,
	})

	local CodeLabel = New("TextLabel", {
		FontFace = Creator.MonoFont,
		TextSize = 13,
		LineHeight = 1.2,
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local CodeParent = self.Container
	local OuterSlot = nil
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
			Name = "CodePad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(12, 16, 12, 16),
		})
		OuterSlot = New("Frame", {
			Name = "CodeSlot",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, { Divider, PadWrap })
		Creator.ApplyOrder(self.Container, OuterSlot, Config)
		CodeParent = PadWrap
	end

	local RootFrame = New("Frame", {
		Name = "CodeBlock",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = CodeParent,
		LayoutOrder = 0,
		ZIndex = 3,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(10),
		Creator.Stroke("Line", 0, 1, "inner"),
		Creator.List("y", 0),
		Header,
		New("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			LayoutOrder = 2,
			ThemeTag = { BackgroundColor3 = "Line" },
		}),
		New("Frame", {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 3,
		}, {
			Creator.Pad(10, 12, 12, 12),
			CodeLabel,
		}),
	})

	if not InSection then
		Creator.ApplyOrder(self.Container, RootFrame, Config)
	end

	local function paint(t)
		CodeLabel.Text = highlight(source, language, t or Creator.GetTheme())
	end
	Creator.Watch(RootFrame, paint)

	local OrderTarget = OuterSlot or RootFrame
	local CodeObj = { Frame = OrderTarget, Type = "Code" }
	function CodeObj:SetCode(newCode)
		source = tostring(newCode or "")
		paint()
	end
	function CodeObj:Destroy()
		OrderTarget:Destroy()
	end
	Creator.AttachOrderMethods(CodeObj, OrderTarget)
	return CodeObj
end

return Element

end,[23]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(23)
-- Tactile Colorpicker element with native-sharp modal (zero permanent CanvasGroup blur),
-- event-driven Creator.Drag (zero RenderStepped:Wait busy loops), and monospace Hex/RGB/Alpha inputs.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Colorpicker"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Colorpicker - Missing Title")
	assert(Config.Default, "AddColorPicker: Missing default value.")

	local Colorpicker = {
		Value = Config.Default,
		Transparency = Config.Transparency or 0,
		Type = "Colorpicker",
		Title = type(Config.Title) == "string" and Config.Title or "Colorpicker",
		Callback = Config.Callback or function() end,
	}

	function Colorpicker:SetHSVFromRGB(Color)
		local H, S, V = Color3.toHSV(Color)
		Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib = H, S, V
	end
	Colorpicker:SetHSVFromRGB(Colorpicker.Value)

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local ColorpickerFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ColorpickerFrame.LabelHolder.Size = UDim2.new(1, -(ColorpickerFrame.InSection and 76 or 66), 0, 0)

	Colorpicker.Frame = ColorpickerFrame.Frame
	Colorpicker.SetTitle = ColorpickerFrame.SetTitle
	Colorpicker.SetDesc = ColorpickerFrame.SetDesc
	Colorpicker.SetTitleColor = ColorpickerFrame.SetTitleColor
	Colorpicker.SetDescColor = ColorpickerFrame.SetDescColor
	Creator.AttachOrderMethods(Colorpicker, ColorpickerFrame.Frame)

	local SwatchColor = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Colorpicker.Value,
		ZIndex = 6,
	}, { Creator.Corner(7) })

	local Swatch = New("ImageLabel", {
		Size = UDim2.fromOffset(30, 22),
		Position = UDim2.new(1, ColorpickerFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = ColorpickerFrame.Frame,
		Image = "rbxassetid://14204231522",
		ImageTransparency = 0.45,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(20, 20),
		ZIndex = 5,
	}, {
		Creator.Corner(7),
		Creator.Stroke("Strong", 0.35, 1, "inner"),
		SwatchColor,
	})

	local function CreateColorDialog()
		local Dialog = require(Components.Dialog):Create()
		Dialog.Title.Text = Colorpicker.Title
		Dialog.Root.Size = UDim2.fromOffset(420, 0)

		local Hue, Sat, Vib = Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib
		local Alpha = Colorpicker.Transparency

		local PickerArea = New("Frame", {
			Size = UDim2.new(1, 0, 0, 206),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			Parent = Dialog.Body,
		})

		local SatCursor = New("Frame", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 248,
		}, {
			Creator.Round(),
			New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }),
		})

		local SatVibMap = New("ImageLabel", {
			Size = UDim2.fromOffset(184, 168),
			Position = UDim2.fromOffset(0, 0),
			Image = "rbxassetid://4155801252",
			BackgroundColor3 = Color3.fromHSV(Hue, 1, 1),
			BackgroundTransparency = 0,
			Active = true,
			ZIndex = 244,
			Parent = PickerArea,
		}, {
			Creator.Corner(9),
			Creator.Stroke("Line", 0, 1, "inner"),
			SatCursor,
		})

		-- Current vs Previous preview swatches
		local NewPreviewFill = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Colorpicker.Value,
			ZIndex = 246,
		}, { Creator.Corner(7) })
		New("ImageLabel", {
			Image = "rbxassetid://14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(0, 176),
			Size = UDim2.fromOffset(88, 24),
			ZIndex = 245,
			Parent = PickerArea,
		}, { Creator.Corner(7), Creator.Stroke("Line", 0, 1, "inner"), NewPreviewFill })

		local OldPreviewFill = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Colorpicker.Value,
			BackgroundTransparency = Colorpicker.Transparency,
			ZIndex = 246,
		}, { Creator.Corner(7) })
		New("ImageLabel", {
			Image = "rbxassetid://14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(96, 176),
			Size = UDim2.fromOffset(88, 24),
			ZIndex = 245,
			Parent = PickerArea,
		}, { Creator.Corner(7), Creator.Stroke("Line", 0, 1, "inner"), OldPreviewFill })

		-- Hue bar
		local seq = {}
		for i = 0, 10 do
			local p = i / 10
			table.insert(seq, ColorSequenceKeypoint.new(p, Color3.fromHSV(p, 1, 1)))
		end

		local HueKnob = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(18, 8),
			Position = UDim2.fromScale(0.5, Hue),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 247,
		}, {
			Creator.Round(),
			New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35 }),
		})

		local HueBar = New("Frame", {
			Size = UDim2.fromOffset(14, 200),
			Position = UDim2.fromOffset(196, 0),
			Active = true,
			ZIndex = 244,
			Parent = PickerArea,
		}, {
			Creator.Round(),
			New("UIGradient", { Color = ColorSequence.new(seq), Rotation = 90 }),
			HueKnob,
		})

		-- Optional Alpha bar
		local AlphaBar, AlphaKnob, AlphaFill
		if Config.Transparency then
			AlphaKnob = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(18, 8),
				Position = UDim2.fromScale(0.5, 1 - Alpha),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 247,
			}, {
				Creator.Round(),
				New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35 }),
			})
			AlphaFill = New("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Colorpicker.Value,
				ZIndex = 245,
			}, {
				Creator.Round(),
				New("UIGradient", {
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
					Rotation = 270,
				}),
			})
			AlphaBar = New("ImageLabel", {
				Image = "rbxassetid://14204231522",
				ImageTransparency = 0.45,
				ScaleType = Enum.ScaleType.Tile,
				TileSize = UDim2.fromOffset(16, 16),
				Size = UDim2.fromOffset(14, 200),
				Position = UDim2.fromOffset(218, 0),
				Active = true,
				ZIndex = 244,
				Parent = PickerArea,
			}, { Creator.Round(), AlphaFill, AlphaKnob })
		end

		-- Monospace Hex / R / G / B / Alpha fields
		local fieldsX = Config.Transparency and 244 or 224
		local fieldsCol = New("Frame", {
			Position = UDim2.fromOffset(fieldsX, 0),
			Size = UDim2.new(1, -fieldsX, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 244,
			Parent = PickerArea,
		}, { Creator.List("y", 7) })

		local function makeField(labelText)
			local row = New("Frame", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Parent = fieldsCol,
			})
			New("TextLabel", {
				Text = labelText,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(0, 38, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 245,
				Parent = row,
				ThemeTag = { TextColor3 = "SubText" },
			})
			local tb = require(Components.Textbox)(row, true, { Mono = true })
			tb.Frame.Position = UDim2.fromOffset(42, 0)
			tb.Frame.Size = UDim2.new(1, -42, 1, 0)
			tb.Frame.ZIndex = 245
			return tb
		end

		local HexBox = makeField("Hex")
		local RedBox = makeField("R")
		local GreenBox = makeField("G")
		local BlueBox = makeField("B")
		local AlphaBox = Config.Transparency and makeField("Alpha") or nil

		local function getRGB()
			local c = Color3.fromHSV(Hue, Sat, Vib)
			return math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)
		end

		local function redraw()
			local c = Color3.fromHSV(Hue, Sat, Vib)
			SatVibMap.BackgroundColor3 = Color3.fromHSV(Hue, 1, 1)
			SatCursor.Position = UDim2.fromScale(Sat, 1 - Vib)
			HueKnob.Position = UDim2.fromScale(0.5, Hue)
			NewPreviewFill.BackgroundColor3 = c
			NewPreviewFill.BackgroundTransparency = Alpha

			local r, g, b = getRGB()
			HexBox.Input.Text = "#" .. string.upper(c:ToHex())
			RedBox.Input.Text = tostring(r)
			GreenBox.Input.Text = tostring(g)
			BlueBox.Input.Text = tostring(b)

			if Config.Transparency and AlphaFill and AlphaKnob and AlphaBox then
				AlphaFill.BackgroundColor3 = c
				AlphaKnob.Position = UDim2.fromScale(0.5, 1 - Alpha)
				AlphaBox.Input.Text = tostring(math.round((1 - Alpha) * 100)) .. "%"
			end
		end

		-- Clean event-driven Creator.Drag (ZERO busy-wait while loops!)
		local function pickSatVib(pos)
			if SatVibMap.AbsoluteSize.X <= 0 or SatVibMap.AbsoluteSize.Y <= 0 then
				return
			end
			Sat = math.clamp((pos.X - SatVibMap.AbsolutePosition.X) / SatVibMap.AbsoluteSize.X, 0, 1)
			Vib = 1 - math.clamp((pos.Y - SatVibMap.AbsolutePosition.Y) / SatVibMap.AbsoluteSize.Y, 0, 1)
			redraw()
		end
		Creator.Drag(SatVibMap, {
			begin = function(pos)
				pickSatVib(pos)
				return true
			end,
			move = function(_, _, pos)
				pickSatVib(pos)
			end,
		})

		local function pickHue(pos)
			if HueBar.AbsoluteSize.Y <= 0 then
				return
			end
			Hue = math.clamp((pos.Y - HueBar.AbsolutePosition.Y) / HueBar.AbsoluteSize.Y, 0, 1)
			redraw()
		end
		Creator.Drag(HueBar, {
			begin = function(pos)
				pickHue(pos)
				return true
			end,
			move = function(_, _, pos)
				pickHue(pos)
			end,
		})

		if AlphaBar then
			local function pickAlpha(pos)
				if AlphaBar.AbsoluteSize.Y <= 0 then
					return
				end
				Alpha = 1 - math.clamp((pos.Y - AlphaBar.AbsolutePosition.Y) / AlphaBar.AbsoluteSize.Y, 0, 1)
				redraw()
			end
			Creator.Drag(AlphaBar, {
				begin = function(pos)
					pickAlpha(pos)
					return true
				end,
				move = function(_, _, pos)
					pickAlpha(pos)
				end,
			})
		end

		HexBox.Input.FocusLost:Connect(function()
			local parsed = Creator.ResolveColor(HexBox.Input.Text)
			if parsed then
				Hue, Sat, Vib = Color3.toHSV(parsed)
			else
				HexBox:Reject()
			end
			redraw()
		end)

		local function bindChannel(tb, channel)
			tb.Input.FocusLost:Connect(function()
				local n = tonumber(tb.Input.Text)
				if n and n >= 0 and n <= 255 then
					local r, g, b = getRGB()
					if channel == "R" then r = n elseif channel == "G" then g = n else b = n end
					Hue, Sat, Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
				else
					tb:Reject()
				end
				redraw()
			end)
		end
		bindChannel(RedBox, "R")
		bindChannel(GreenBox, "G")
		bindChannel(BlueBox, "B")

		if AlphaBox then
			AlphaBox.Input.FocusLost:Connect(function()
				local num = tonumber((AlphaBox.Input.Text:gsub("%%", "")))
				if num and num >= 0 and num <= 100 then
					Alpha = 1 - num * 0.01
				else
					AlphaBox:Reject()
				end
				redraw()
			end)
		end

		redraw()
		Dialog:Button("Apply", function()
			Colorpicker:SetValue({ Hue, Sat, Vib }, Alpha)
		end, "Primary")
		Dialog:Button("Cancel")
		Dialog:Open()
	end

	function Colorpicker:Display()
		Colorpicker.Value = Color3.fromHSV(Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib)
		SwatchColor.BackgroundColor3 = Colorpicker.Value
		SwatchColor.BackgroundTransparency = Colorpicker.Transparency
		Library:SafeCallback(Colorpicker.Callback, Colorpicker.Value)
		Library:SafeCallback(Colorpicker.Changed, Colorpicker.Value)
	end

	function Colorpicker:SetValue(HSV, Transparency)
		Colorpicker.Transparency = Transparency or 0
		Colorpicker:SetHSVFromRGB(Color3.fromHSV(HSV[1], HSV[2], HSV[3]))
		Colorpicker:Display()
	end

	function Colorpicker:SetValueRGB(Color, Transparency)
		Colorpicker.Transparency = Transparency or 0
		Colorpicker:SetHSVFromRGB(Color)
		Colorpicker:Display()
	end

	function Colorpicker:OnChanged(Func)
		Colorpicker.Changed = Func
		Func(Colorpicker.Value)
	end

	function Colorpicker:Destroy()
		ColorpickerFrame:Destroy()
		Library.Options[Idx] = nil
	end

	ColorpickerFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(ColorpickerFrame.Frame) then
			return
		end
		CreateColorDialog()
	end)
	Colorpicker:Display()

	Library.Options[Idx] = Colorpicker
	return Colorpicker
end

return Element

end,[24]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(24)
-- Quiet 1px hairline Divider with optional custom width & positional ordering.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

local Divider = {}
Divider.__index = Divider
Divider.__type = "Divider"

function Divider:New(Config)
	Config = Config or {}

	local LineWidth = UDim2.new(1, 0, 0, 1)
	if Config.Width then
		if typeof(Config.Width) == "UDim2" then
			LineWidth = UDim2.new(Config.Width.X.Scale, Config.Width.X.Offset, 0, 1)
		elseif type(Config.Width) == "number" then
			LineWidth = Config.Width > 1 and UDim2.new(0, Config.Width, 0, 1) or UDim2.new(Config.Width, 0, 0, 1)
		end
	end

	local DividerFrame = New("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 9),
		BackgroundTransparency = 1,
		Parent = self.Container,
		LayoutOrder = 0,
	}, {
		New("Frame", {
			Size = LineWidth,
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ThemeTag = { BackgroundColor3 = "Line" },
		}),
	})

	Creator.ApplyOrder(self.Container, DividerFrame, Config)

	local DividerObj = {
		Frame = DividerFrame,
		Type = "Divider",
	}

	function DividerObj:Destroy()
		DividerFrame:Destroy()
	end

	Creator.AttachOrderMethods(DividerObj, DividerFrame)
	return DividerObj
end

return Divider

end,[25]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(25)
-- Unfolding spring Dropdown via Overlay with gliding hover glow, keyboard navigation (Up/Down/Enter/Esc),
-- rotating chevron, focus-ring search bar, pinned Select All / Deselect All, icons/colors, and zero-blur fades.

local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

local ROW_H = 34

local function NormalizeOption(RawItem, Config)
	if type(RawItem) == "table" then
		local val = RawItem.Value
		if val == nil then
			val = RawItem.Id or RawItem.Name or RawItem.Label or RawItem.Title or tostring(RawItem)
		end
		local label = RawItem.Label or RawItem.Title or RawItem.Text or tostring(val)
		local textColor = Creator.ResolveColor(RawItem.Color or RawItem.TextColor)
		local iconColor = Creator.ResolveColor(RawItem.IconColor) or textColor
		return {
			Value = val,
			Label = tostring(label),
			Icon = RawItem.Icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	else
		local val = RawItem
		local textColor = Config.ValueColors and Creator.ResolveColor(Config.ValueColors[val]) or nil
		local icon = Config.ValueIcons and Config.ValueIcons[val] or nil
		local iconColor = (Config.ValueIconColors and Creator.ResolveColor(Config.ValueIconColors[val])) or textColor
		return {
			Value = val,
			Label = tostring(val),
			Icon = icon,
			Color = textColor,
			IconColor = iconColor,
			Raw = RawItem,
		}
	end
end

function Element:New(Idx, Config)
	local Library = self.Library
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Dropdown = {
		Values = Config.Values or {},
		NormalizedValues = {},
		OptionByValue = {},
		Value = Config.Multi and {} or Config.Default,
		Multi = Config.Multi == true,
		Buttons = {},
		Opened = false,
		SearchFilter = "",
		Type = "Dropdown",
		Callback = Config.Callback or function() end,
	}

	local maid = Creator.Maid.new()
	local SearchEnabled = Config.Search == true
	local ShowSelectActions = Dropdown.Multi and (Config.AllowSelectAll ~= false)
	local IsInRow = (self.Type == "Row")
	local TriggerWidth = Config.Width or (IsInRow and 116 or 172)

	local DropdownFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	DropdownFrame.LabelHolder.Size = UDim2.new(1, -(TriggerWidth + (DropdownFrame.InSection and 46 or 38)), 0, 0)

	Dropdown.Frame = DropdownFrame.Frame
	Dropdown.SetTitle = DropdownFrame.SetTitle
	Dropdown.SetDesc = DropdownFrame.SetDesc
	Dropdown.SetTitleColor = DropdownFrame.SetTitleColor
	Dropdown.SetDescColor = DropdownFrame.SetDescColor
	Creator.AttachOrderMethods(Dropdown, DropdownFrame.Frame)

	-- Trigger pill inside the element row
	local DisplayIcon = New("ImageLabel", {
		Name = "DisplayIcon",
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 6,
		ThemeTag = { ImageColor3 = "SubText" },
	})

	local DisplayLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = "--",
		RichText = true,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Creator.TruncateMode,
		Size = UDim2.new(1, -34, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text" },
	})

	local Chevron = Icons.Image({
		Icon = "chevron-down",
		Size = UDim2.fromOffset(14, 14),
		Colors = { "SubText" },
	}).IconFrame
	Chevron.AnchorPoint = Vector2.new(0.5, 0.5)
	Chevron.Position = UDim2.fromScale(0.5, 0.5)
	Chevron.ZIndex = 6

	local ChevronSocket = New("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, { Chevron })

	local TriggerStroke = Creator.Stroke("Line", 0, 1, "inner")
	local TriggerBaseTag = DropdownFrame.InSection and "Raised" or "Recessed"

	local Trigger = New("TextButton", {
		Name = "DropdownTrigger",
		Size = UDim2.fromOffset(TriggerWidth, 32),
		Position = UDim2.new(1, DropdownFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Text = "",
		ZIndex = 5,
		Parent = DropdownFrame.Frame,
		ThemeTag = { BackgroundColor3 = TriggerBaseTag },
	}, {
		Creator.Corner(8),
		TriggerStroke,
		DisplayIcon,
		DisplayLabel,
		ChevronSocket,
	})

	Trigger.MouseEnter:Connect(function()
		if Creator.CanHover() and not Dropdown.Opened then
			Creator.Paint(TriggerStroke, "Color", "Strong", 8)
		end
	end)
	Trigger.MouseLeave:Connect(function()
		if not Dropdown.Opened then
			Creator.Paint(TriggerStroke, "Color", "Line", 6.5)
		end
	end)

	-- Floating Popover Panel on Overlay.Root
	local overlayParent = Overlay.Root or Library.Stage
	local DismissBtn = New("TextButton", {
		Name = "DropdownDismiss",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Visible = false,
		Active = true,
		ZIndex = 215,
		Parent = overlayParent,
	})

	local Panel = New("Frame", {
		Name = "DropdownPopover",
		Size = UDim2.fromOffset(200, 100),
		Visible = false,
		ClipsDescendants = true,
		Active = true,
		ZIndex = 216,
		Parent = overlayParent,
		ThemeTag = { BackgroundColor3 = "Elevated" },
	}, {
		Creator.Corner(12),
	})
	local fadePanelDepth = Creator.Depth(Panel, { useUIShadow = true })
	fadePanelDepth(0)
	local panelDepthSpring = Motion.value(0, function(v)
		fadePanelDepth(v)
	end):tie(Panel)

	local Inner = New("Frame", {
		Name = "Inner",
		Size = UDim2.fromOffset(200, 200),
		BackgroundTransparency = 1,
		ZIndex = 217,
		Parent = Panel,
	})

	table.insert(Library.OpenFrames, Panel)
	table.insert(Library.OpenFrames, DismissBtn)
	Library._OpenDropdowns = Library._OpenDropdowns or {}
	table.insert(Library._OpenDropdowns, Dropdown)

	local topY = 8
	local SearchBox = nil
	local SearchTb = nil
	local SearchClearBtn = nil

	if SearchEnabled then
		SearchTb = require(Components.Textbox)(Inner, true, {
			Icon = "search",
			AccentColor = SectionAccent,
		})
		SearchTb.Frame.Position = UDim2.fromOffset(8, topY)
		SearchTb.Frame.Size = UDim2.new(1, -16, 0, 32)
		SearchTb.Frame.ZIndex = 218
		SearchTb.Input.PlaceholderText = "Search..."
		SearchBox = SearchTb.Input

		local clrImg = Icons.Image({ Icon = "x", Size = UDim2.fromOffset(13, 13), Colors = { "SubText" } }).IconFrame
		clrImg.AnchorPoint = Vector2.new(0.5, 0.5)
		clrImg.Position = UDim2.fromScale(0.5, 0.5)
		clrImg.ZIndex = 220

		SearchClearBtn = New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundTransparency = 1,
			Text = "",
			Visible = false,
			ZIndex = 219,
			Parent = SearchTb.Frame,
		}, { clrImg })

		SearchClearBtn.Activated:Connect(function()
			SearchBox.Text = ""
			if Dropdown.Opened and UserInputService.KeyboardEnabled then
				pcall(SearchBox.CaptureFocus, SearchBox)
			end
		end)

		topY += 38
	end

	local actionPillResetters = {}

	if ShowSelectActions then
		local ActionsHolder = New("Frame", {
			Name = "SelectActions",
			Size = UDim2.new(1, -16, 0, 30),
			Position = UDim2.fromOffset(8, topY),
			BackgroundTransparency = 1,
			ZIndex = 218,
			Parent = Inner,
		})

		local function makeActionPill(labelText, iconName, role, posScale, posOff, onClick)
			local io = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(13, 13), Colors = { role } }).IconFrame
			io.ZIndex = 221
			local lbl = New("TextLabel", {
				Text = labelText,
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				TextSize = 13,
				Size = UDim2.new(),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				ZIndex = 221,
				ThemeTag = { TextColor3 = "Text" },
			})
			local pillStroke = Creator.Stroke(nil, 0, 1, "inner")
			local face = New("Frame", {
				Name = "Face",
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.new(),
				ZIndex = 220,
			}, {
				Creator.Corner(7),
				pillStroke,
				Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
				io,
				lbl,
			})
			local btn = New("TextButton", {
				Size = UDim2.new(0.5, -3, 1, 0),
				Position = UDim2.new(posScale, posOff, 0, 0),
				BackgroundTransparency = 1,
				Text = "",
				ZIndex = 219,
				Parent = ActionsHolder,
			}, {
				face,
			})

			local hoveringPill = false
			local function paintPill(instant)
				local t = Creator.GetTheme()
				local roleTone = t[role]
				local targetBg = hoveringPill and (roleTone and t.Raised:Lerp(roleTone, t.Dark and 0.18 or 0.12) or t.Hover) or t.Raised
				local targetRim = hoveringPill and (roleTone and t.Line:Lerp(roleTone, t.Dark and 0.44 or 0.38) or t.Strong) or t.Line
				if instant or Creator.IsReducedMotion() then
					Motion.set(face, { BackgroundColor3 = targetBg })
					Motion.set(pillStroke, { Color = targetRim, Transparency = 0 })
				else
					Motion.spring(face, { BackgroundColor3 = targetBg }, 8.5, 1)
					Motion.spring(pillStroke, { Color = targetRim, Transparency = 0 }, 8.5, 1)
				end
			end
			Creator.Watch(face, function()
				paintPill(true)
			end)
			table.insert(actionPillResetters, function()
				hoveringPill = false
				paintPill(true)
				Motion.set(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) })
			end)

			btn.MouseEnter:Connect(function()
				if not Dropdown.Opened or not Creator.CanHover() then
					return
				end
				hoveringPill = true
				paintPill(false)
			end)
			btn.MouseLeave:Connect(function()
				if not Dropdown.Opened then
					return
				end
				hoveringPill = false
				paintPill(false)
				Motion.spring(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) }, 7.0, 0.72)
			end)
			btn.InputBegan:Connect(function(input)
				if not Dropdown.Opened then
					return
				end
				if Overlay.IsPress(input) then
					Motion.spring(face, { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2) }, 14, 1)
				end
			end)
			btn.InputEnded:Connect(function(input)
				if not Dropdown.Opened then
					return
				end
				if Overlay.IsPress(input) then
					Motion.spring(face, { Position = UDim2.new(), Size = UDim2.fromScale(1, 1) }, 7.0, 0.72)
				end
			end)
			btn.Activated:Connect(function()
				if not Dropdown.Opened then
					return
				end
				onClick()
			end)
		end

		makeActionPill("Select all", "check-check", "Success", 0, 0, function()
			Dropdown:SelectAll(true)
		end)
		makeActionPill("Clear", "x", "Danger", 0.5, 3, function()
			Dropdown:DeselectAll(true)
		end)
		New("Frame", {
			Name = "ActionsDivider",
			Position = UDim2.fromOffset(8, topY + 35),
			Size = UDim2.new(1, -16, 0, 1),
			BorderSizePixel = 0,
			ZIndex = 218,
			Parent = Inner,
			ThemeTag = { BackgroundColor3 = "Line" },
		})
		topY += 42
	end

	-- Gliding selection glow behind hovered / keyboard-focused option row (Script Creator popover!)
	local HoverGlow = New("Frame", {
		Name = "HoverGlow",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundTransparency = 1,
		ZIndex = 218,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, { Creator.Corner(8) })

	local ListFrame = New("Frame", {
		Name = "OptionList",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 219,
	}, {
		Creator.List("y", 2),
	})

	local OptionsContent = New("Frame", {
		Name = "OptionsContent",
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 219,
	}, {
		HoverGlow,
		ListFrame,
	})

	local Scroll = New("ScrollingFrame", {
		Name = "OptionsScroll",
		Position = UDim2.fromOffset(4, topY),
		Size = UDim2.new(1, -8, 1, -(topY + 6)),
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.50,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 218,
		Parent = Inner,
	}, {
		Creator.Pad(0, 0, 2, 0),
		OptionsContent,
	})

	local EmptyLabel = New("TextLabel", {
		Text = "No matches",
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		TextSize = 14,
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, topY),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 219,
		Parent = Inner,
		ThemeTag = { TextColor3 = "Faint" },
	})

	local listWidth = 200
	local visibleRows = {}
	local focusIdx = nil
	local focusedRow = nil
	local openedAbove = false
	local currentTargetW = 200
	local currentTargetH = 120
	local currentTargetX = 0
	local currentTargetY = 0
	local suppressSearchReset = false
	local popOverlay = nil
	local keyConn = nil
	local openToken = 0
	local stopMenuAnim = nil
	local activeFade = nil
	local animProgress = 0 -- 0 = closed, 1 = open

	local OPEN_DUR = 0.22
	local CLOSE_DUR = 0.20

	local function cancelMenuAnim(restoreFade)
		if stopMenuAnim then
			stopMenuAnim()
			stopMenuAnim = nil
		end
		if restoreFade and activeFade then
			activeFade.restore()
			activeFade = nil
		end
	end

	local function applyRollFrame(p)
		-- Single unified bottom<->top solid matte roll (zero bleed-through, zero naked text, zero double-vision).
		local c = math.clamp(p, 0, 1)
		local h = math.round(currentTargetH * c)
		local innerAlpha = math.clamp((c - 0.14) / 0.14, 0, 1)
		local panelAlpha = math.clamp(c / 0.14, 0, 1)
		Panel.Size = UDim2.fromOffset(currentTargetW, h)
		Panel.Position = UDim2.fromOffset(currentTargetX, currentTargetY)
		Panel.BackgroundTransparency = 1 - panelAlpha
		fadePanelDepth(panelAlpha)
		Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
		Inner.Visible = innerAlpha > 0.004
		if activeFade then
			activeFade.apply(innerAlpha)
		end
	end

	local function hasAnySelection()
		if Dropdown.Multi then
			for _, state in next, Dropdown.Value do
				if state then
					return true
				end
			end
			return false
		end
		return Dropdown.Value ~= nil
	end

	local function clearFocusHighlight(instant)
		local prev = focusedRow
		focusedRow = nil
		focusIdx = nil
		if prev then
			prev.Focused = false
			prev:UpdateButton(instant)
		end
		if instant then
			Motion.set(HoverGlow, { BackgroundTransparency = 1 })
		else
			Motion.spring(HoverGlow, { BackgroundTransparency = 1 }, 8.5, 1)
		end
	end

	local function moveGlowTo(idx, instant)
		local row = visibleRows[idx]
		if not row or not row.Button or not row.Button.Visible then
			clearFocusHighlight(instant)
			return
		end
		local prev = focusedRow
		focusIdx = idx
		focusedRow = row
		if prev and prev ~= row then
			prev.Focused = false
			prev:UpdateButton(instant)
		end
		row.Focused = true
		row:UpdateButton(instant)

		local relY = (row.Button.AbsolutePosition.Y - ListFrame.AbsolutePosition.Y) / math.max(Creator.Scale, 0.25)
		local goal = {
			Position = UDim2.fromOffset(0, math.round(relY)),
			BackgroundTransparency = row.Selected and 1 or 0,
		}
		if instant then
			Motion.set(HoverGlow, goal)
		else
			Motion.spring(HoverGlow, goal, 7.5, 0.88)
		end
	end

	OptionsContent.MouseLeave:Connect(function()
		if Dropdown.Opened then
			clearFocusHighlight(false)
		end
	end)

	Creator.Watch(Panel, function()
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton(true)
		end
	end)

	local function computeMenuDimensions()
		local area = Overlay.Area()
		local minW = math.max(ShowSelectActions and 220 or 184, Overlay.Extent(Trigger).X)
		local maxW = Config.MaxWidth or math.min(340, math.max(minW, area.X - 24))
		local w = math.clamp(math.round(listWidth), math.round(minW), math.round(maxW))

		local maxListH = Config.MaxHeight or math.min(264, math.max(132, math.floor(area.Y * 0.42)))
		local count = #visibleRows
		local rawH = count > 0 and (count * ROW_H + math.max(0, count - 1) * 2) or 48
		local listH = math.min(rawH, maxListH)
		local totalH = topY + listH + 8
		return w, totalH, rawH
	end

	local function applyScrollClearance(rawH, clampedH)
		local actualListH = math.max(36, clampedH - topY - 6)
		local needsScroll = rawH > (actualListH + 1)
		Scroll.ScrollingEnabled = needsScroll
		Scroll.ScrollBarThickness = needsScroll and 3 or 0
		OptionsContent.Size = UDim2.new(1, needsScroll and -16 or -8, 0, 0)
	end

	local function reposition(animateResize)
		local w, desiredH, rawH = computeMenuDimensions()
		local x, y, up, clampedH = Overlay.Place(Trigger, w, desiredH, "right", nil)
		applyScrollClearance(rawH, clampedH)
		openedAbove = up
		currentTargetW = w
		currentTargetH = clampedH
		currentTargetX = math.round(x)
		currentTargetY = math.round(y)

		Panel.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Motion.unwrap(Inner)
		Inner.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Inner.Position = UDim2.fromScale(0, up and 1 or 0)
		Inner.Size = UDim2.fromOffset(w, clampedH)

		if animateResize and Dropdown.Opened then
			Motion.set(Panel, { Position = UDim2.fromOffset(currentTargetX, currentTargetY) })
			Motion.spring(Panel, { Size = UDim2.fromOffset(w, clampedH) }, Motion.Preset.Smooth)
		else
			Motion.set(Panel, {
				Position = UDim2.fromOffset(currentTargetX, currentTargetY),
				Size = UDim2.fromOffset(w, clampedH),
			})
		end
	end

	-- True when the trigger has scrolled out of its ancestor ScrollingFrame's visible vertical bounds
	local function triggerScrolledOut()
		local scroller = Trigger.Parent
		while scroller and not scroller:IsA("ScrollingFrame") do
			scroller = scroller.Parent
		end
		if not scroller then
			return false
		end
		local scrollerTop = scroller.AbsolutePosition.Y
		local scrollerBottom = scrollerTop + scroller.AbsoluteSize.Y
		local centerY = Trigger.AbsolutePosition.Y + Trigger.AbsoluteSize.Y * 0.5
		return centerY < scrollerTop or centerY > scrollerBottom
	end

	local function openStrokeColor()
		local t = Creator.GetTheme()
		if SectionAccent then
			return t.Strong:Lerp(SectionAccent, 0.30)
		end
		return "Strong"
	end

	local function baseStrokeThickness()
		return math.max(1, 1 / math.max(Creator.Scale, 0.5))
	end

	local FullDisplayText = ""
	local IsDisplayCompacted = false

	function Dropdown:Display()
		local IconOpt = nil
		FullDisplayText = ""
		IsDisplayCompacted = false
		if Dropdown.Multi then
			local labels, selectedOpts = {}, {}
			for _, opt in ipairs(Dropdown.NormalizedValues) do
				if Dropdown.Value[opt.Value] then
					table.insert(labels, opt.Label)
					table.insert(selectedOpts, opt)
					if not IconOpt and opt.Icon then
						IconOpt = opt
					end
				end
			end
			local fullStr = table.concat(labels, ", ")
			FullDisplayText = fullStr
			local str
			local compactMulti = (Config.CompactMulti ~= false)
			if compactMulti and #labels >= 4 then
				str = labels[1] .. ", " .. labels[2] .. " +" .. tostring(#labels - 2)
				IsDisplayCompacted = true
			else
				str = fullStr
			end
			DisplayLabel.Text = str ~= "" and str or "--"
			DisplayLabel.TextTransparency = 0
			if #selectedOpts == 1 and selectedOpts[1].Color then
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", selectedOpts[1].Color, "Text")
			else
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", nil, str ~= "" and "Text" or "Faint")
			end
		else
			local opt = Dropdown.Value ~= nil and Dropdown.OptionByValue[Dropdown.Value] or nil
			if opt then
				DisplayLabel.Text = opt.Label
				FullDisplayText = opt.Label
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", opt.Color, "Text")
				if opt.Icon then
					IconOpt = opt
				end
			else
				local str = Dropdown.Value ~= nil and tostring(Dropdown.Value) or ""
				DisplayLabel.Text = str ~= "" and str or "--"
				FullDisplayText = str
				Creator.ApplyCustomColor(DisplayLabel, "TextColor3", nil, str ~= "" and "Text" or "Faint")
			end
		end

		local hasIcon = IconOpt and Icons.Apply(DisplayIcon, IconOpt.Icon) or false
		if hasIcon then
			DisplayIcon.Visible = true
			Creator.ApplyCustomColor(DisplayIcon, "ImageColor3", IconOpt.IconColor or IconOpt.Color or SectionAccent, "AccentText")
			DisplayLabel.Position = UDim2.fromOffset(29, 0)
			DisplayLabel.Size = UDim2.new(1, -54, 1, 0)
		else
			DisplayIcon.Visible = false
			DisplayLabel.Position = UDim2.fromOffset(10, 0)
			DisplayLabel.Size = UDim2.new(1, -34, 1, 0)
		end
	end

	function Dropdown:GetActiveValues()
		if Dropdown.Multi then
			local out = {}
			for val, state in next, Dropdown.Value do
				if state then
					table.insert(out, val)
				end
			end
			return out
		end
		return Dropdown.Value ~= nil and 1 or 0
	end

	function Dropdown:SelectAll(RespectFilter)
		if not Dropdown.Multi then
			return
		end
		for btn, row in next, Dropdown.Buttons do
			if not RespectFilter or btn.Visible then
				Dropdown.Value[row.Value] = true
			end
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:DeselectAll(RespectFilter)
		if not Dropdown.Multi then
			return
		end
		if RespectFilter and SearchEnabled and Dropdown.SearchFilter ~= "" then
			for btn, row in next, Dropdown.Buttons do
				if btn.Visible then
					Dropdown.Value[row.Value] = nil
				end
			end
		else
			Dropdown.Value = {}
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	local function pickRow(row)
		local val = row.Value
		local nextSel = not row.Selected
		if not Dropdown.Multi and Dropdown:GetActiveValues() == 1 and not nextSel and not Config.AllowNull then
			return
		end
		if Dropdown.Multi then
			row.Selected = nextSel
			Dropdown.Value[val] = nextSel and true or nil
		else
			row.Selected = nextSel
			Dropdown.Value = nextSel and val or nil
		end

		local willClose = false
		if not Dropdown.Multi and Config.CloseOnSelect ~= false then
			local keepOpenForSearch = SearchEnabled and Dropdown.SearchFilter ~= "" and Config.CloseOnSelect ~= true
			willClose = not keepOpenForSearch
		end

		for _, other in next, Dropdown.Buttons do
			other:UpdateButton(willClose)
		end
		if not willClose and focusedRow == row then
			Motion.spring(HoverGlow, { BackgroundTransparency = row.Selected and 1 or 0 }, 8.5, 1)
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

		if willClose then
			Dropdown:Close()
		end
	end

	function Dropdown:ApplySearch(skipReposition)
		local filterText = SearchEnabled and Dropdown.SearchFilter ~= "" and string.lower(Dropdown.SearchFilter) or nil
		table.clear(visibleRows)
		Scroll.CanvasPosition = Vector2.zero

		for _, opt in ipairs(Dropdown.NormalizedValues) do
			local row = opt._Row
			if row and row.Button then
				local matches = true
				if filterText then
					local plain = string.lower((row.Label or ""):gsub("<[^>]->", ""))
					if not string.find(plain, filterText, 1, true) and not string.find(string.lower(tostring(row.Value)), filterText, 1, true) then
						matches = false
					end
				end
				row.Button.Visible = matches
				if matches then
					table.insert(visibleRows, row)
					row._VisIdx = #visibleRows
				else
					row._VisIdx = nil
				end
			end
		end

		EmptyLabel.Visible = (#visibleRows == 0)
		Scroll.Visible = (#visibleRows > 0)
		clearFocusHighlight(true)

		if Dropdown.Opened and not skipReposition then
			reposition(true)
		end
	end

	function Dropdown:BuildDropdownList()
		for _, child in ipairs(ListFrame:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		Dropdown.Buttons = {}
		Dropdown.NormalizedValues = {}
		Dropdown.OptionByValue = {}
		focusedRow = nil
		focusIdx = nil

		local maxLabelW = 0
		local anyIcon = false

		for idx, raw in ipairs(Dropdown.Values) do
			local opt = NormalizeOption(raw, Config)
			table.insert(Dropdown.NormalizedValues, opt)
			Dropdown.OptionByValue[opt.Value] = opt
			if opt.Icon then
				anyIcon = true
			end

			local checkImg = Icons.Image({
				Icon = "check",
				Size = UDim2.fromOffset(11, 11),
			}).IconFrame
			checkImg.AnchorPoint = Vector2.new(0.5, 0.5)
			checkImg.Position = UDim2.fromScale(0.5, 0.5)
			checkImg.ImageTransparency = 1
			checkImg.ZIndex = 222

			local checkStroke = Creator.Stroke(nil, 1, 1, "inner")
			local checkBadge = New("Frame", {
				Name = "CheckBadge",
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				BackgroundTransparency = 1,
				ZIndex = 221,
			}, {
				Creator.Corner(6),
				checkStroke,
				checkImg,
			})

			local optIcon = New("ImageLabel", {
				Size = UDim2.fromOffset(15, 15),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				BackgroundTransparency = 1,
				Visible = false,
				ZIndex = 221,
			})
			local hasIcon = opt.Icon and Icons.Apply(optIcon, opt.Icon) or false
			optIcon.Visible = hasIcon

			local labelLeft = hasIcon and 32 or 11
			local lbl = New("TextLabel", {
				FontFace = Creator.Font(Enum.FontWeight.Medium),
				Text = opt.Label,
				RichText = true,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Creator.TruncateMode,
				Position = UDim2.fromOffset(labelLeft, 0),
				Size = UDim2.new(1, -(labelLeft + 36), 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 221,
			})

			local rowStroke = Creator.Stroke(nil, 1, 1, "inner")
			local btn = New("TextButton", {
				Name = "Opt_" .. tostring(idx),
				Size = UDim2.new(1, 0, 0, ROW_H),
				BackgroundTransparency = 1,
				Text = "",
				LayoutOrder = idx,
				ZIndex = 220,
				Parent = ListFrame,
			}, {
				Creator.Corner(8),
				rowStroke,
				optIcon,
				lbl,
				checkBadge,
			})

			local row = {
				Value = opt.Value,
				Label = opt.Label,
				Option = opt,
				Selected = false,
				Hovered = false,
				Focused = false,
				Button = btn,
			}
			opt._Row = row

			function row:UpdateButton(instant)
				if Dropdown.Multi then
					row.Selected = Dropdown.Value[row.Value] == true
				else
					row.Selected = (Dropdown.Value == row.Value)
				end

				local t = Creator.GetTheme()
				local tone = opt.Color or SectionAccent or t.Accent
				local anySel = hasAnySelection()
				local emphasized = row.Selected or row.Hovered or row.Focused
				local dimTrans = (anySel and not emphasized) and 0.52 or 0

				local textCol = opt.Color or (row.Selected and (SectionAccent or t.AccentText) or t.Text)
				lbl.FontFace = Creator.Font(row.Selected and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium)

				local iconCol = opt.IconColor or (row.Selected and (SectionAccent or t.AccentText) or t.SubText)

				local rowBg, rowBgTrans, rowRim, rowRimTrans
				if row.Selected then
					local fillAlpha = (row.Hovered or row.Focused) and (t.Dark and 0.20 or 0.16) or (t.Dark and 0.15 or 0.11)
					rowBg = t.Elevated:Lerp(tone, fillAlpha)
					rowBgTrans = 0
					rowRim = t.Elevated:Lerp(tone, t.Dark and 0.36 or 0.32)
					rowRimTrans = 0
				else
					rowBg = t.Elevated
					rowBgTrans = 1
					rowRim = t.Line
					rowRimTrans = 1
				end

				local checkInk = Creator.ContrastInk(tone)
				local badgeBg, badgeTrans, badgeRimCol, badgeRimTrans, checkTrans
				if Dropdown.Multi then
					if row.Selected then
						badgeBg = tone
						badgeTrans = 0
						badgeRimCol = tone
						badgeRimTrans = 0
						checkTrans = 0
					else
						badgeBg = t.Recessed
						badgeTrans = 0.45
						badgeRimCol = t.Strong
						badgeRimTrans = (anySel and not emphasized) and 0.32 or 0
						checkTrans = 1
					end
				else
					if row.Selected then
						badgeBg = tone
						badgeTrans = 0
						badgeRimCol = tone
						badgeRimTrans = 1
						checkTrans = 0
					else
						badgeBg = tone
						badgeTrans = 1
						badgeRimCol = t.Line
						badgeRimTrans = 1
						checkTrans = 1
					end
				end

				local snap = instant == true or Creator.IsReducedMotion()
				if snap then
					Motion.set(btn, { BackgroundColor3 = rowBg, BackgroundTransparency = rowBgTrans })
					Motion.set(rowStroke, { Color = rowRim, Transparency = rowRimTrans })
					Motion.set(lbl, { TextColor3 = textCol, TextTransparency = dimTrans })
					if hasIcon then
						Motion.set(optIcon, { ImageColor3 = iconCol, ImageTransparency = dimTrans })
					end
					Motion.set(checkBadge, { BackgroundColor3 = badgeBg, BackgroundTransparency = badgeTrans })
					Motion.set(checkStroke, { Color = badgeRimCol, Transparency = badgeRimTrans })
					Motion.set(checkImg, { ImageColor3 = checkInk, ImageTransparency = checkTrans })
				else
					Motion.spring(btn, { BackgroundColor3 = rowBg, BackgroundTransparency = rowBgTrans }, 9.0, 1)
					Motion.spring(rowStroke, { Color = rowRim, Transparency = rowRimTrans }, 9.0, 1)
					Motion.spring(lbl, { TextColor3 = textCol, TextTransparency = dimTrans }, 9.0, 1)
					if hasIcon then
						Motion.spring(optIcon, { ImageColor3 = iconCol, ImageTransparency = dimTrans }, 9.0, 1)
					end
					Motion.spring(checkBadge, { BackgroundColor3 = badgeBg, BackgroundTransparency = badgeTrans }, 9.5, 1)
					Motion.spring(checkStroke, { Color = badgeRimCol, Transparency = badgeRimTrans }, 9.5, 1)
					Motion.spring(checkImg, { ImageColor3 = checkInk, ImageTransparency = checkTrans }, 9.5, 1)
				end
			end

			btn.MouseEnter:Connect(function()
				if not Dropdown.Opened or not Creator.CanHover() then
					return
				end
				row.Hovered = true
				local visIdx = row._VisIdx
				if visIdx then
					moveGlowTo(visIdx, false)
				else
					row:UpdateButton(false)
				end
			end)

			btn.MouseLeave:Connect(function()
				if not Dropdown.Opened then
					return
				end
				row.Hovered = false
				if focusedRow == row then
					row.Focused = false
					focusedRow = nil
					focusIdx = nil
				end
				row:UpdateButton(false)
			end)

			btn.Activated:Connect(function()
				if not Dropdown.Opened or Creator.ConsumeLongPress(btn) then
					return
				end
				pickRow(row)
			end)

			Creator.OverflowHint(btn, lbl)

			local estW = #opt.Label * 7.8
			if estW > maxLabelW then
				maxLabelW = estW
			end

			row:UpdateButton(true)
			Dropdown.Buttons[btn] = row
		end

		listWidth = maxLabelW + (anyIcon and 82 or 62)
		Dropdown:Display()
		Dropdown:ApplySearch()
	end

	function Dropdown:Open()
		if Dropdown.Opened then
			return
		end
		openToken += 1
		local myToken = openToken

		for _, other in next, Library._OpenDropdowns or {} do
			if other and other ~= Dropdown and other.Opened then
				other:Close(true)
			end
		end

		-- Cancel any in-flight open/close animation and restore clean base transparencies
		local resumeFrom = Panel.Visible and math.clamp(animProgress, 0, 1) or 0
		cancelMenuAnim(true)
		Motion.cancel(Panel)
		Motion.unwrap(Inner)
		panelDepthSpring:stop()

		-- Ensure search textbox starts calm (no lingering focus stroke flash)
		if SearchTb and SearchTb.Stroke then
			Motion.cancel(SearchTb.Stroke)
			Creator.OverrideTag(SearchTb.Stroke, { Color = "Line" })
			SearchTb.Stroke.Thickness = math.max(1, 1 / math.max(Creator.Scale, 0.5))
		end

		Dropdown.Opened = true
		DismissBtn.Visible = true
		Scroll.CanvasPosition = Vector2.zero

		-- Populate visibleRows WITHOUT triggering an animated reposition from (0, 0)!
		Dropdown:ApplySearch(true)
		local w, desiredH, rawH = computeMenuDimensions()
		local x, y, up, clampedH = Overlay.Place(Trigger, w, desiredH, "right", nil)
		applyScrollClearance(rawH, clampedH)
		openedAbove = up
		currentTargetW = w
		currentTargetH = clampedH
		currentTargetX = math.round(x)
		currentTargetY = math.round(y)

		Panel.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Motion.unwrap(Inner)
		Inner.AnchorPoint = Vector2.new(0, up and 1 or 0)
		Inner.Size = UDim2.fromOffset(w, clampedH)
		Inner.Position = UDim2.fromScale(0, up and 1 or 0)
		Inner.Visible = true
		Panel.Visible = true

		-- Snap ALL rows/pills/glow to current true selection state BEFORE captureFade
		-- so stale deselected highlights can never resurrect on reopen.
		for _, row in next, Dropdown.Buttons do
			row.Hovered = false
			row.Focused = false
			row:UpdateButton(true)
		end
		for _, resetPill in ipairs(actionPillResetters) do
			resetPill()
		end
		focusedRow = nil
		focusIdx = nil
		Motion.set(HoverGlow, { BackgroundTransparency = 1 })

		Creator.Paint(Trigger, "BackgroundColor3", "Hover", 6.5)
		Creator.Paint(TriggerStroke, "Color", openStrokeColor(), 6.5)
		Motion.spring(TriggerStroke, { Thickness = baseStrokeThickness() }, 6.5, 1)
		Motion.spring(Chevron, { Rotation = 180 }, 5.6, 0.84)

		local function maybeFocusSearch()
			if Config.AutoFocusSearch == true and SearchEnabled and SearchBox and UserInputService.KeyboardEnabled then
				if myToken == openToken and Dropdown.Opened then
					pcall(SearchBox.CaptureFocus, SearchBox)
				end
			end
		end

		if Creator.IsReducedMotion() then
			animProgress = 1
			applyRollFrame(1)
			maybeFocusSearch()
		else
			activeFade = Motion.captureFade(Inner)
			local u = 1 - (1 - resumeFrom) ^ (1 / 3)
			local startP = 1 - (1 - u) ^ 3
			animProgress = startP
			applyRollFrame(startP)

			stopMenuAnim = Motion.loop(Panel, function(dt)
				if myToken ~= openToken or not Dropdown.Opened then
					cancelMenuAnim(false)
					return
				end
				u = math.min(1, u + dt / OPEN_DUR)
				local p = 1 - (1 - u) ^ 3
				animProgress = p
				applyRollFrame(p)
				if u >= 1 then
					cancelMenuAnim(true)
					animProgress = 1
					Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
					Inner.Visible = true
					maybeFocusSearch()
				end
			end)
		end

		popOverlay = Overlay.Push(function()
			Dropdown:Close()
		end)

		if keyConn then
			keyConn:Disconnect()
		end
		keyConn = UserInputService.InputBegan:Connect(function(input)
			if not Dropdown.Opened or #visibleRows == 0 then
				return
			end
			if input.KeyCode == Enum.KeyCode.Down then
				local nextIdx = focusIdx and math.min(#visibleRows, focusIdx + 1) or 1
				moveGlowTo(nextIdx, false)
			elseif input.KeyCode == Enum.KeyCode.Up then
				local nextIdx = focusIdx and math.max(1, focusIdx - 1) or #visibleRows
				moveGlowTo(nextIdx, false)
			elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
				local row = visibleRows[focusIdx or 1]
				if row then
					pickRow(row)
				end
			end
		end)
	end

	function Dropdown:Close(Instant)
		if not Dropdown.Opened then
			return
		end
		openToken += 1
		local myToken = openToken
		Dropdown.Opened = false
		DismissBtn.Visible = false

		if popOverlay then
			popOverlay()
			popOverlay = nil
		end
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end

		-- Release search box focus cleanly before closing
		if SearchBox and SearchBox:IsFocused() then
			pcall(SearchBox.ReleaseFocus, SearchBox)
		end

		-- Cancel any in-flight open animation and snap ALL row/pill springs cleanly so
		-- captureFade reads every active selection highlight and zero child springs fight the close fade.
		local resumeFrom = math.clamp(animProgress, 0, 1)
		cancelMenuAnim(true)
		Motion.cancel(Panel)
		Motion.unwrap(Inner)
		panelDepthSpring:stop()
		for _, row in next, Dropdown.Buttons do
			row.Hovered = false
			row.Focused = false
			row:UpdateButton(true)
		end
		for _, resetPill in ipairs(actionPillResetters) do
			resetPill()
		end
		focusedRow = nil
		focusIdx = nil
		Motion.set(HoverGlow, { BackgroundTransparency = 1 })

		Creator.Paint(Trigger, "BackgroundColor3", TriggerBaseTag, 5.6)
		Creator.Paint(TriggerStroke, "Color", "Line", 5.6)
		Motion.spring(TriggerStroke, { Thickness = baseStrokeThickness() }, 5.6, 1)
		Motion.spring(Chevron, { Rotation = 0 }, 5.2, 0.86)

		local function resetSearch()
			if SearchEnabled and SearchBox and SearchBox.Text ~= "" then
				suppressSearchReset = true
				SearchBox.Text = ""
				Dropdown.SearchFilter = ""
				if SearchClearBtn then
					SearchClearBtn.Visible = false
				end
				suppressSearchReset = false
				Dropdown:ApplySearch(true)
			end
		end

		if Instant or Creator.IsReducedMotion() then
			animProgress = 0
			Panel.Visible = false
			Inner.Visible = true
			Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
			Panel.BackgroundTransparency = 0
			fadePanelDepth(0)
			resetSearch()
			return
		end

		-- Single-clock unified bottom->top matte roll (200ms, easeInOutQuad):
		-- Panel stays 100% solid opaque while rolling back up into the trigger as one piece.
		activeFade = Motion.captureFade(Inner)
		local inv = 1 - resumeFrom
		local u = (inv < 0.5) and math.sqrt(inv * 0.5) or (1 - math.sqrt((1 - inv) * 0.5))
		local initP = 1 - ((u < 0.5) and (2 * u * u) or (1 - ((-2 * u + 2) ^ 2) * 0.5))
		animProgress = initP
		applyRollFrame(initP)

		stopMenuAnim = Motion.loop(Panel, function(dt)
			if myToken ~= openToken or Dropdown.Opened then
				cancelMenuAnim(false)
				return
			end
			u = math.min(1, u + dt / CLOSE_DUR)
			local e = (u < 0.5) and (2 * u * u) or (1 - ((-2 * u + 2) ^ 2) * 0.5)
			local p = 1 - e
			animProgress = p
			applyRollFrame(p)
			if u >= 1 then
				cancelMenuAnim(true)
				animProgress = 0
				Panel.Visible = false
				Inner.Visible = true
				Inner.Position = UDim2.fromScale(0, openedAbove and 1 or 0)
				Panel.BackgroundTransparency = 0
				fadePanelDepth(0)
				resetSearch()
			end
		end)
	end

	Creator.OverflowHint(Trigger, DisplayLabel, {
		GetText = function(lbl)
			if Dropdown.Opened or FullDisplayText == "" then
				return ""
			end
			if IsDisplayCompacted or (lbl.AbsoluteSize.X > 0 and not lbl.TextFits) then
				return FullDisplayText:gsub("<[^>]->", "")
			end
			return ""
		end,
	})

	Trigger.Activated:Connect(function()
		if Creator.ConsumeLongPress(Trigger) then
			return
		end
		if Dropdown.Opened then
			Dropdown:Close()
		else
			Dropdown:Open()
		end
	end)

	DismissBtn.Activated:Connect(function()
		Dropdown:Close()
	end)

	Trigger:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if Dropdown.Opened then
			if triggerScrolledOut() then
				Dropdown:Close()
			else
				reposition(false)
			end
		end
	end)

	if SearchEnabled and SearchBox then
		SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
			local hasText = SearchBox.Text ~= ""
			if SearchClearBtn then
				SearchClearBtn.Visible = hasText
			end
			if suppressSearchReset then
				return
			end
			Dropdown.SearchFilter = SearchBox.Text
			Dropdown:ApplySearch()
		end)
	end

	function Dropdown:SetValues(NewValues)
		if NewValues then
			Dropdown.Values = NewValues
		end
		Dropdown:BuildDropdownList()
	end

	function Dropdown:OnChanged(Func)
		Dropdown.Changed = Func
		Func(Dropdown.Value)
	end

	function Dropdown:SetValue(Val)
		if Dropdown.Multi then
			local nTable = {}
			if type(Val) == "table" then
				for Key, State in next, Val do
					if type(Key) == "number" and State ~= nil and Dropdown.OptionByValue[State] then
						nTable[State] = true
					elseif State == true and Dropdown.OptionByValue[Key] then
						nTable[Key] = true
					end
				end
			end
			Dropdown.Value = nTable
		else
			if Val == nil then
				Dropdown.Value = nil
			elseif Dropdown.OptionByValue[Val] then
				Dropdown.Value = Val
			end
		end
		for _, row in next, Dropdown.Buttons do
			row:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		cancelMenuAnim(true)
		if Dropdown.Opened then
			Dropdown:Close(true)
		end
		maid:clean()
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end
		for i = #Library._OpenDropdowns, 1, -1 do
			if Library._OpenDropdowns[i] == Dropdown then
				table.remove(Library._OpenDropdowns, i)
			end
		end
		for i = #Library.OpenFrames, 1, -1 do
			if Library.OpenFrames[i] == Panel or Library.OpenFrames[i] == DismissBtn then
				table.remove(Library.OpenFrames, i)
			end
		end
		DropdownFrame:Destroy()
		if DismissBtn and DismissBtn.Parent then
			DismissBtn:Destroy()
		end
		if Panel and Panel.Parent then
			Panel:Destroy()
		end
		Library.Options[Idx] = nil
	end

	Dropdown:BuildDropdownList()

	-- Apply initial Default cleanly
	if Config.Default ~= nil then
		if Dropdown.Multi then
			Dropdown:SetValue(Config.Default)
		else
			if type(Config.Default) == "number" and not Dropdown.OptionByValue[Config.Default] and Dropdown.NormalizedValues[Config.Default] then
				Dropdown:SetValue(Dropdown.NormalizedValues[Config.Default].Value)
			else
				Dropdown:SetValue(Config.Default)
			end
		end
	end

	Library.Options[Idx] = Dropdown
	return Dropdown
end

return Element

end,[26]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(26)
-- Text Input element with recessed well, analytical focus ring (1 -> 1.6px), optional icon,
-- and tactile horizontal reject shake on invalid numeric input or Input:Reject().

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Input"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Input - Missing Title")
	Config.Callback = Config.Callback or function() end

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Input = {
		Value = Config.Default or "",
		Numeric = Config.Numeric == true,
		Finished = Config.Finished == true,
		Callback = Config.Callback or function() end,
		Type = "Input",
	}

	local IsInRow = (self.Type == "Row")
	local BoxWidth = Config.Width or (IsInRow and 106 or 172)

	local InputFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	InputFrame.LabelHolder.Size = UDim2.new(1, -(BoxWidth + (InputFrame.InSection and 46 or 36)), 0, 0)

	Input.Frame = InputFrame.Frame
	Input.SetTitle = InputFrame.SetTitle
	Input.SetDesc = InputFrame.SetDesc
	Input.SetTitleColor = InputFrame.SetTitleColor
	Input.SetDescColor = InputFrame.SetDescColor
	Creator.AttachOrderMethods(Input, InputFrame.Frame)

	local Textbox = require(Components.Textbox)(InputFrame.Frame, true, {
		Icon = Config.Icon,
		Mono = Config.Mono,
		AccentColor = SectionAccent,
	})
	Textbox.Frame.Position = UDim2.new(1, InputFrame.InSection and -16 or -10, 0.5, 0)
	Textbox.Frame.AnchorPoint = Vector2.new(1, 0.5)
	Textbox.Frame.Size = UDim2.fromOffset(BoxWidth, 32)
	Textbox.Frame.ZIndex = 5
	Textbox.Input.Text = Config.Default or ""
	Textbox.Input.PlaceholderText = Config.Placeholder or ""

	local Box = Textbox.Input

	function Input:Reject()
		Textbox:Reject()
	end

	function Input:SetValue(Text)
		Text = tostring(Text or "")
		if Config.MaxLength and #Text > Config.MaxLength then
			Text = Text:sub(1, Config.MaxLength)
		end

		if Input.Numeric then
			if (not tonumber(Text)) and #Text > 0 and Text ~= "-" and Text ~= "." then
				Text = Input.Value
				Textbox:Reject()
			end
		end

		Input.Value = Text
		if Box.Text ~= Text then
			Box.Text = Text
		end

		Library:SafeCallback(Input.Callback, Input.Value)
		Library:SafeCallback(Input.Changed, Input.Value)
	end

	if Input.Finished then
		Box.FocusLost:Connect(function(enter)
			if not enter then
				return
			end
			Input:SetValue(Box.Text)
		end)
	else
		Box:GetPropertyChangedSignal("Text"):Connect(function()
			Input:SetValue(Box.Text)
		end)
	end

	function Input:OnChanged(Func)
		Input.Changed = Func
		Func(Input.Value)
	end

	function Input:Destroy()
		InputFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Library.Options[Idx] = Input
	return Input
end

return Element

end,[27]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(27)
-- Tactile monospace Keycap Keybind element with listening focus highlight & Escape cancel.

local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)

local New = Creator.New
local Components = Root.Components

local BLOCKED_KEYS = {
	[Enum.KeyCode.F13] = true,
	[Enum.KeyCode.F14] = true,
	[Enum.KeyCode.F15] = true,
}

local Element = {}
Element.__index = Element
Element.__type = "Keybind"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "KeyBind - Missing Title")
	assert(Config.Default, "KeyBind - Missing default value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Keybind = {
		Value = Config.Default,
		Toggled = false,
		Mode = Config.Mode or "Toggle",
		Type = "Keybind",
		Callback = Config.Callback or function() end,
		ChangedCallback = Config.ChangedCallback or function() end,
	}

	local Picking = false
	local maid = Creator.Maid.new()

	local KeybindFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	KeybindFrame.LabelHolder.Size = UDim2.new(1, -(KeybindFrame.InSection and 128 or 118), 0, 0)

	Keybind.Frame = KeybindFrame.Frame
	Keybind.SetTitle = KeybindFrame.SetTitle
	Keybind.SetDesc = KeybindFrame.SetDesc
	Keybind.SetTitleColor = KeybindFrame.SetTitleColor
	Keybind.SetDescColor = KeybindFrame.SetDescColor
	Creator.AttachOrderMethods(Keybind, KeybindFrame.Frame)

	local KeycapLabel = New("TextLabel", {
		FontFace = Creator.MonoFont,
		Text = Config.Default,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(0, 16),
		Position = UDim2.fromScale(0, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text" },
	})

	local KeycapStroke = Creator.Stroke("Strong", 0.35, 1, "inner")

	local KeycapLedge = New("Frame", {
		Name = "KeycapLedge",
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.new(1, 0, 1, -2),
		ZIndex = 5,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
	})

	local KeycapFace = New("Frame", {
		Name = "KeycapFace",
		Position = UDim2.new(),
		Size = UDim2.new(0, 0, 1, -2),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 6,
		ThemeTag = { BackgroundColor3 = "Raised" },
	}, {
		Creator.Corner(7),
		Creator.Pad(0, 10, 0, 10),
		KeycapStroke,
		KeycapLabel,
	})

	local KeycapFrame = New("TextButton", {
		Name = "Keycap",
		Size = UDim2.fromOffset(0, 30),
		Position = UDim2.new(1, KeybindFrame.InSection and -16 or -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		Parent = KeybindFrame.Frame,
	}, {
		KeycapLedge,
		KeycapFace,
	})

	local function fitLabels()
		local kw = math.ceil(KeycapFrame.AbsoluteSize.X / math.max(Creator.Scale, 0.25))
		if kw > 0 then
			KeybindFrame.LabelHolder.Size = UDim2.new(1, -(kw + (KeybindFrame.InSection and 46 or 38)), 0, 0)
		end
	end
	KeycapFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitLabels)
	task.defer(fitLabels)

	KeycapFrame.InputBegan:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(KeycapFace, { Position = UDim2.fromOffset(0, 1.5) }, 14, 1)
		end
	end)
	KeycapFrame.InputEnded:Connect(function(input)
		if Overlay.IsPress(input) then
			Motion.spring(KeycapFace, { Position = UDim2.new() }, 6.5, 0.58)
		end
	end)

	local function setListeningVisual(on)
		if on then
			Creator.Paint(KeycapFace, "BackgroundColor3", "AccentSoft", 8)
			Creator.Paint(KeycapStroke, "Color", SectionAccent or "Accent", 8)
			Motion.spring(KeycapStroke, { Thickness = 1.5, Transparency = 0 }, 8, 0.75)
			Creator.Paint(KeycapLabel, "TextColor3", SectionAccent or "AccentText", 8)
		else
			Creator.Paint(KeycapFace, "BackgroundColor3", "Raised", 6.5)
			Creator.Paint(KeycapStroke, "Color", "Strong", 6.5)
			Motion.spring(KeycapStroke, { Thickness = 1, Transparency = 0.35 }, 6.5, 1)
			Creator.Paint(KeycapLabel, "TextColor3", "Text", 6.5)
		end
	end

	function Keybind:GetState()
		if UserInputService:GetFocusedTextBox() and Keybind.Mode ~= "Always" then
			return false
		end
		if Keybind.Mode == "Always" then
			return true
		elseif Keybind.Mode == "Hold" then
			if Keybind.Value == "None" then
				return false
			end
			local Key = Keybind.Value
			if Key == "MouseLeft" or Key == "MouseRight" then
				return (Key == "MouseLeft" and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
					or (Key == "MouseRight" and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2))
			else
				local ok, down = pcall(UserInputService.IsKeyDown, UserInputService, Enum.KeyCode[Key])
				return ok and down or false
			end
		else
			return Keybind.Toggled
		end
	end

	function Keybind:SetValue(Key, Mode)
		Key = Key or Keybind.Value
		Mode = Mode or Keybind.Mode
		KeycapLabel.Text = Key
		Keybind.Value = Key
		Keybind.Mode = Mode
	end

	function Keybind:OnClick(Callback)
		Keybind.Clicked = Callback
	end

	function Keybind:OnChanged(Callback)
		Keybind.Changed = Callback
		Callback(Keybind.Value)
	end

	function Keybind:DoClick()
		Library:SafeCallback(Keybind.Callback, Keybind.Toggled)
		Library:SafeCallback(Keybind.Clicked, Keybind.Toggled)
	end

	function Keybind:Destroy()
		maid:clean()
		KeybindFrame:Destroy()
		Library.Options[Idx] = nil
	end

	local function startPick()
		if Picking then
			return
		end
		Picking = true
		KeycapLabel.Text = "Press key..."
		setListeningVisual(true)

		task.delay(0.15, function()
			if not Picking then
				return
			end
			local conn
			conn = UserInputService.InputBegan:Connect(function(input)
				local Key = nil
				if input.UserInputType == Enum.UserInputType.Keyboard then
					if BLOCKED_KEYS[input.KeyCode] then
						return
					end
					if input.KeyCode == Enum.KeyCode.Escape then
						conn:Disconnect()
						Picking = false
						KeycapLabel.Text = Keybind.Value
						setListeningVisual(false)
						return
					end
					Key = input.KeyCode.Name
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
					Key = "MouseLeft"
				elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
					Key = "MouseRight"
				end

				if not Key then
					return
				end

				conn:Disconnect()
				Picking = false
				KeycapLabel.Text = Key
				Keybind.Value = Key
				setListeningVisual(false)

				Library:SafeCallback(Keybind.ChangedCallback, input.KeyCode or input.UserInputType)
				Library:SafeCallback(Keybind.Changed, input.KeyCode or input.UserInputType)
			end)
			maid:give(conn)
		end)
	end

	KeycapFrame.Activated:Connect(function()
		if Creator.ConsumeLongPress(KeybindFrame.Frame) or Creator.ConsumeLongPress(KeycapFrame) then
			return
		end
		startPick()
	end)
	KeybindFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(KeybindFrame.Frame) then
			return
		end
		startPick()
	end)

	maid:give(UserInputService.InputBegan:Connect(function(input)
		if Picking or UserInputService:GetFocusedTextBox() then
			return
		end
		if Keybind.Mode == "Toggle" then
			local Key = Keybind.Value
			if Key == "MouseLeft" and input.UserInputType == Enum.UserInputType.MouseButton1 then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			elseif Key == "MouseRight" and input.UserInputType == Enum.UserInputType.MouseButton2 then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			elseif input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == Key then
				Keybind.Toggled = not Keybind.Toggled
				Keybind:DoClick()
			end
		end
	end))

	Library.Options[Idx] = Keybind
	return Keybind
end

return Element

end,[28]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(28)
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

end,[29]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(29)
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

end,[30]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(30)
-- Tactile spring-animated ProgressBar element (`AddProgressBar`, v2) with smoothly width-animated
-- readout pill, rolling tabular RobotoMono digits, semantic/section tint, and live updates.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "ProgressBar"

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}
	assert(Config.Title, "ProgressBar - Missing Title")

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local SectionAccent = Creator.ResolveColor(Config.Color or Config.Accent or Config.AccentColor) or self.AccentColor
	local FormatFn = type(Config.Format) == "function" and Config.Format or nil
	local Suffix = Config.Suffix and tostring(Config.Suffix) or ""
	local ShowPercent = Config.ShowPercent ~= false

	local Bar = {
		Value = tonumber(Config.Value) or 0,
		Max = math.max(1e-6, tonumber(Config.Max) or 100),
		Type = "ProgressBar",
	}

	local padX = InSection and 16 or 12
	local padY = InSection and 13 or 10

	local TitleLabel = New("TextLabel", {
		Name = "_ElementTitle",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = tostring(Config.Title or ""),
		RichText = true,
		TextSize = 15,
		TextTruncate = Creator.TruncateMode,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, -76, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "Text" },
	})

	local readoutFont = Creator.Font(Enum.FontWeight.SemiBold)

	-- Invisible fixed-width measure label reads exact TextBounds.X reliably (no AutomaticSize lag!)
	-- so ReadoutPill glides smoothly wider/narrower to the left via analytical spring.
	local MeasureLabel = New("TextLabel", {
		Name = "_ReadoutMeasure",
		FontFace = readoutFont,
		Text = "0%",
		TextSize = 14,
		TextWrapped = false,
		TextTransparency = 1,
		Size = UDim2.fromOffset(300, 22),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})

	local ReadoutRoller = Creator.NumberRoller({
		Name = "ReadoutRoller",
		Text = "0%",
		TextSize = 14,
		Height = 22,
		FontFace = readoutFont,
		Align = Enum.TextXAlignment.Center,
		ColorRole = "Text",
		AutoWidth = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -6, 0, 22),
		ZIndex = 5,
	})

	local ReadoutPill = New("Frame", {
		Name = "ReadoutPill",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(46, 26),
		ClipsDescendants = true,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
		Creator.Stroke("Line", 0, 1, "inner"),
		ReadoutRoller.Root,
	})

	local HeaderRow = New("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 4,
	}, {
		MeasureLabel,
		TitleLabel,
		ReadoutPill,
	})

	local pillWidthReady = false
	local pendingInstantWidth = true
	local lastTargetPillW = 46

	local function syncPillWidth(instant)
		local tb = MeasureLabel.TextBounds.X
		local scale = math.max(Creator.Scale, 0.25)
		local rawW = tb > 0 and (tb / scale) or (#tostring(MeasureLabel.Text or "") * 8.2)
		if rawW <= 0 then
			return
		end
		local targetW = math.max(44, math.ceil(rawW) + 20)
		local snap = instant == true or (not pillWidthReady) or Creator.IsReducedMotion()
		pillWidthReady = true
		if targetW == lastTargetPillW and not snap then
			return
		end
		lastTargetPillW = targetW
		TitleLabel.Size = UDim2.new(1, -(targetW + 14), 0, 20)
		if snap then
			Motion.set(ReadoutPill, { Size = UDim2.fromOffset(targetW, 26) })
		else
			Motion.spring(ReadoutPill, { Size = UDim2.fromOffset(targetW, 26) }, 4.2, 1.0)
		end
	end

	MeasureLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
		syncPillWidth(pendingInstantWidth)
		pendingInstantWidth = false
	end)
	task.defer(function()
		syncPillWidth(true)
		pendingInstantWidth = false
	end)
	Creator.OverflowHint(HeaderRow, TitleLabel)

	local HasDesc = (Config.Description ~= nil and Config.Description ~= "")
	local DescLabel = New("TextLabel", {
		Name = "_ElementDesc",
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		Text = HasDesc and tostring(Config.Description) or "",
		RichText = true,
		TextSize = 14,
		LineHeight = 1.18,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = HasDesc,
		LayoutOrder = 2,
		ZIndex = 4,
		ThemeTag = { TextColor3 = "SubText" },
	})

	local Fill = New("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 5,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, {
		Creator.Round(),
	})

	local Track = New("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 8),
		ClipsDescendants = true,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Round(),
		Creator.Stroke("Line", 0.15, 1, "inner"),
		Fill,
	})

	local Body = New("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, {
		Creator.Pad(padY, padX, padY, padX),
		Creator.List("y", 7),
		HeaderRow,
		DescLabel,
		Track,
	})

	local Children = { Body }
	if InSection then
		table.insert(Children, New("Frame", {
			Name = "_RowDivider",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 0, 1),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 3,
			ThemeTag = { BackgroundColor3 = "Line" },
		}))
	else
		table.insert(Children, Creator.Corner(Creator.Radius.Control))
		table.insert(Children, Creator.Stroke("Line", 0, 1, "inner"))
	end

	local RootFrame = New("Frame", {
		Name = "ProgressBar_" .. tostring(Config.Title),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = InSection and 1 or 0,
		LayoutOrder = 0,
		Parent = self.Container,
		ThemeTag = not InSection and { BackgroundColor3 = "Raised" } or nil,
	}, Children)

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	if Config.TitleColor then
		Creator.ApplyCustomColor(TitleLabel, "TextColor3", Config.TitleColor, "Text")
	end
	if Config.DescriptionColor then
		Creator.ApplyCustomColor(DescLabel, "TextColor3", Config.DescriptionColor, "SubText")
	end

	local function formatReadout(val, maxVal, pct)
		if FormatFn then
			local ok, str = pcall(FormatFn, val, maxVal, pct)
			if ok and str ~= nil then
				return tostring(str)
			end
		end
		if ShowPercent then
			local pctNum = pct * 100
			if math.abs(pctNum - math.floor(pctNum + 0.5)) < 0.05 then
				return string.format("%d%%", math.floor(pctNum + 0.5))
			end
			return string.format("%.1f%%", pctNum)
		end
		return tostring(val) .. Suffix .. " / " .. tostring(maxVal) .. Suffix
	end

	function Bar:SetValue(value, maxVal, instant)
		if maxVal ~= nil then
			Bar.Max = math.max(1e-6, tonumber(maxVal) or Bar.Max)
		end
		Bar.Value = math.clamp(tonumber(value) or 0, 0, Bar.Max)
		local pct = math.clamp(Bar.Value / Bar.Max, 0, 1)
		local nextStr = formatReadout(Bar.Value, Bar.Max, pct)
		pendingInstantWidth = (instant == true)
		MeasureLabel.Text = nextStr
		-- Defer 1 tick if TextBounds hasn't refreshed yet so we measure the NEW text, not the old one
		task.defer(function()
			if MeasureLabel and MeasureLabel.Parent then
				syncPillWidth(pendingInstantWidth)
				pendingInstantWidth = false
			end
		end)
		ReadoutRoller.Set(nextStr, nil, nil, instant)
		if instant or Creator.IsReducedMotion() then
			Motion.set(Fill, { Size = UDim2.fromScale(pct, 1) })
		else
			Motion.spring(Fill, { Size = UDim2.fromScale(pct, 1) }, Motion.Preset.Smooth)
		end
	end

	function Bar:SetProgress(pct, instant)
		pct = math.clamp(tonumber(pct) or 0, 0, 1)
		Bar:SetValue(pct * Bar.Max, Bar.Max, instant)
	end

	function Bar:SetTitle(text)
		TitleLabel.Text = tostring(text or "")
	end

	function Bar:SetDesc(text)
		local str = text ~= nil and tostring(text) or ""
		DescLabel.Text = str
		DescLabel.Visible = str ~= ""
	end

	function Bar:SetColor(color)
		local resolved = Creator.ResolveColor(color)
		SectionAccent = resolved
		if resolved then
			Creator.ApplyCustomColor(Fill, "BackgroundColor3", resolved, "Accent", true)
		else
			Creator.Paint(Fill, "BackgroundColor3", "Accent", 7)
		end
	end

	function Bar:Destroy()
		if RootFrame and RootFrame.Parent then
			RootFrame:Destroy()
		end
		if Idx and self.Library and self.Library.Options then
			self.Library.Options[Idx] = nil
		end
	end

	Bar.Frame = RootFrame
	Creator.AttachOrderMethods(Bar, RootFrame)
	Bar:SetValue(Bar.Value, Bar.Max, true)

	if Idx and self.Library and self.Library.Options then
		self.Library.Options[Idx] = Bar
	end
	return Bar
end

return Element

end,[31]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(31)
-- Script Creator sliding-pill Segmented control element (`AddSegmented`).
-- Supports optional per-option soft semantic tonal tints (`Color` / `ValueColors` / `ValueIcons`)
-- and works standalone or inside Sections/Rows with SaveManager support.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Overlay = require(Root.Overlay)
local Icons = require(Root.Icons)
local Themes = require(Root.Themes)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Segmented"

local SEMANTIC_TOKENS = {
	Success = "Success",
	Warning = "Warning",
	Danger = "Danger",
	Info = "Info",
	Accent = "Accent",
	Primary = "Accent",
}

local function parseColorSpec(rawColor)
	if rawColor == nil then
		return nil, nil
	end
	if type(rawColor) == "string" then
		local tok = SEMANTIC_TOKENS[rawColor]
		if tok then
			return nil, tok
		end
	end
	return Creator.ResolveColor(rawColor), nil
end

local function resolveColorSpec(color, token, t)
	if color then
		return color
	end
	if token and t then
		return t[token]
	end
	return nil
end

local function readableToneText(tone, t)
	if not tone then
		return t.Text
	end
	local baseSurf = t.Dark and t.Panel or t.Raised
	local pillFill = baseSurf:Lerp(tone, t.Dark and 0.24 or 0.16)
	if Themes.Contrast(tone, pillFill) >= 4.5 then
		return tone
	end
	local target = t.Dark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = tone:Lerp(target, step / 12)
		if Themes.Contrast(cand, pillFill) >= 4.6 then
			return cand
		end
	end
	return tone:Lerp(target, 0.5)
end

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Segmented - Missing Title")
	assert(type(Config.Values) == "table" and #Config.Values > 0, "Segmented - Missing Values")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local TintInactive = Config.TintInactive == true

	local normalized = {}
	for _, raw in ipairs(Config.Values) do
		if type(raw) == "table" then
			local id = raw.Value ~= nil and raw.Value or (raw.Id or raw.Label or raw.Title)
			local rawCol = raw.Color or raw.TextColor or (Config.ValueColors and Config.ValueColors[id])
			local rawIconCol = raw.IconColor or (Config.ValueIconColors and Config.ValueIconColors[id]) or rawCol
			local col, colTok = parseColorSpec(rawCol)
			local iCol, iTok = parseColorSpec(rawIconCol)
			table.insert(normalized, {
				Value = id,
				Label = tostring(raw.Label or raw.Title or id),
				Icon = raw.Icon or (Config.ValueIcons and Config.ValueIcons[id]),
				Color = col,
				ColorToken = colTok,
				IconColor = iCol,
				IconColorToken = iTok,
			})
		else
			local rawCol = Config.ValueColors and Config.ValueColors[raw] or nil
			local rawIconCol = (Config.ValueIconColors and Config.ValueIconColors[raw]) or rawCol
			local col, colTok = parseColorSpec(rawCol)
			local iCol, iTok = parseColorSpec(rawIconCol)
			table.insert(normalized, {
				Value = raw,
				Label = tostring(raw),
				Icon = Config.ValueIcons and Config.ValueIcons[raw] or nil,
				Color = col,
				ColorToken = colTok,
				IconColor = iCol,
				IconColorToken = iTok,
			})
		end
	end

	local Segmented = {
		Value = Config.Default ~= nil and Config.Default or normalized[1].Value,
		Values = normalized,
		Callback = Config.Callback or function() end,
		Type = "Segmented",
	}

	local RowFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	Segmented.Frame = RowFrame.Frame
	Segmented.SetTitle = RowFrame.SetTitle
	Segmented.SetDesc = RowFrame.SetDesc
	Segmented.SetTitleColor = RowFrame.SetTitleColor
	Segmented.SetDescColor = RowFrame.SetDescColor
	Creator.AttachOrderMethods(Segmented, RowFrame.Frame)

	local pad = 3
	local height = 32
	local pillH = height - pad * 2

	local BtnRow = New("Frame", {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 8,
	}, {
		Creator.Pad(pad, pad, pad, pad),
		Creator.List("x", 0),
	})

	local Track = New("Frame", {
		Name = "SegmentedTrack",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, RowFrame.InSection and -16 or -12, 0.5, 0),
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 5,
		Parent = RowFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(9),
		Creator.Stroke("Line", 0, 1, "inner"),
		BtnRow,
	})

	local Pill = Creator.TactilePill(Track, {
		Name = "ActivePill",
		Radius = 6,
		Ledge = 2,
		SoftTone = true,
		ZIndex = 6,
	})

	local buttons = {}

	local function paintItem(item, instant)
		local t = Creator.GetTheme()
		local opt = item.Option
		local active = (Segmented.Value == opt.Value)
		local optTone = resolveColorSpec(opt.Color, opt.ColorToken, t)
		local optIconTone = resolveColorSpec(opt.IconColor, opt.IconColorToken, t) or optTone

		local textCol, textTrans
		if active then
			textCol = optTone and readableToneText(optTone, t) or t.Text
			textTrans = 0
		elseif item.Hovered then
			textCol = optTone and readableToneText(optTone, t) or t.Text
			textTrans = 0
		elseif TintInactive and optTone then
			textCol = readableToneText(optTone, t)
			textTrans = 0.36
		else
			textCol = t.SubText
			textTrans = 0
		end

		item.Label.FontFace = Creator.Font(active and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium)

		local iconCol, iconTrans
		if item.Icon then
			if active then
				iconCol = optIconTone and readableToneText(optIconTone, t) or (SectionAccent or t.AccentText)
				iconTrans = 0
			elseif item.Hovered then
				iconCol = optIconTone and readableToneText(optIconTone, t) or t.Text
				iconTrans = 0
			elseif TintInactive and optIconTone then
				iconCol = readableToneText(optIconTone, t)
				iconTrans = 0.36
			else
				iconCol = t.Faint
				iconTrans = 0
			end
		end

		local snap = instant == true or Creator.IsReducedMotion()
		if snap then
			Motion.set(item.Label, { TextColor3 = textCol, TextTransparency = textTrans })
			if item.Icon then
				Motion.set(item.Icon, { ImageColor3 = iconCol, ImageTransparency = iconTrans })
			end
		else
			Motion.spring(item.Label, { TextColor3 = textCol, TextTransparency = textTrans }, 8.0, 1)
			if item.Icon then
				Motion.spring(item.Icon, { ImageColor3 = iconCol, ImageTransparency = iconTrans }, 8.0, 1)
			end
		end
	end

	local function syncVisuals(instant)
		local t = Creator.GetTheme()
		local activeItem = buttons[Segmented.Value]
		local activeTone = activeItem and resolveColorSpec(activeItem.Option.Color, activeItem.Option.ColorToken, t) or nil
		Pill:SetTone(activeTone, instant)
		for _, item in next, buttons do
			paintItem(item, instant)
		end
	end

	local function placePill(instant)
		local item = buttons[Segmented.Value]
		if not item or item.Button.AbsoluteSize.X <= 0 then
			return
		end
		local scale = math.max(Creator.Scale, 0.25)
		local x = (item.Button.AbsolutePosition.X - Track.AbsolutePosition.X) / scale
		local w = item.Button.AbsoluteSize.X / scale
		Pill:MoveTo(x, pad, w, pillH, instant)
	end

	local function fitLabels()
		local tw = math.ceil(Track.AbsoluteSize.X / math.max(Creator.Scale, 0.25))
		RowFrame.LabelHolder.Size = UDim2.new(1, -(tw + (RowFrame.InSection and 46 or 38)), 0, 0)
	end
	Track:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitLabels()
		placePill(true)
	end)
	Track:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		placePill(true)
	end)

	for idx, opt in ipairs(normalized) do
		local img = nil
		if opt.Icon then
			img = Icons.Image({ Icon = opt.Icon, Size = UDim2.fromOffset(13, 13) }).IconFrame
			img.LayoutOrder = 1
			img.ZIndex = 8
		end

		local lbl = New("TextLabel", {
			Text = opt.Label,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			Size = UDim2.new(),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 8,
		})

		local ch = {
			Creator.Pad(0, 11, 0, 11),
			Creator.List("x", 5, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			lbl,
		}
		if img then
			table.insert(ch, img)
		end

		local btn = New("TextButton", {
			Name = "Seg_" .. tostring(idx),
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = idx,
			ZIndex = 8,
			Parent = BtnRow,
		}, ch)

		local item = { Button = btn, Label = lbl, Icon = img, Option = opt, Hovered = false }
		buttons[opt.Value] = item

		btn.MouseEnter:Connect(function()
			if Creator.CanHover() and Segmented.Value ~= opt.Value then
				item.Hovered = true
				paintItem(item, false)
			end
		end)
		btn.MouseLeave:Connect(function()
			if item.Hovered then
				item.Hovered = false
				paintItem(item, false)
			end
		end)
		btn.InputBegan:Connect(function(input)
			if Overlay.IsPress(input) then
				Pill:Press(true)
			end
		end)
		btn.InputEnded:Connect(function(input)
			if Overlay.IsPress(input) then
				Pill:Press(false)
			end
		end)
		btn.Activated:Connect(function()
			Segmented:SetValue(opt.Value)
		end)
	end

	Creator.Watch(Track, function()
		syncVisuals(true)
	end)

	function Segmented:SetValue(val, instant)
		if not buttons[val] then
			return
		end
		Segmented.Value = val
		syncVisuals(instant)
		placePill(instant)
		Library:SafeCallback(Segmented.Callback, Segmented.Value)
		Library:SafeCallback(Segmented.Changed, Segmented.Value)
	end

	function Segmented:OnChanged(Func)
		Segmented.Changed = Func
		Func(Segmented.Value)
	end

	function Segmented:Destroy()
		RowFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Segmented:SetValue(Segmented.Value, true)
	task.defer(function()
		fitLabels()
		placePill(true)
	end)

	Library.Options[Idx] = Segmented
	return Segmented
end

return Element

end,[32]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(32)
-- Tactile spring Slider with Ghost Hover Preview (forward & backward), Script Creator floating
-- grab readout bubble, RobotoMono tabular value input, scroll-lock on drag, and Section Accent.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Slider"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Slider - Missing Title.")
	assert(Config.Default ~= nil, "Slider - Missing default value.")
	assert(Config.Min ~= nil, "Slider - Missing minimum value.")
	assert(Config.Max ~= nil, "Slider - Missing maximum value.")
	assert(Config.Rounding ~= nil, "Slider - Missing rounding value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local FormatFn = type(Config.Format) == "function" and Config.Format or nil
	local Suffix = Config.Suffix and tostring(Config.Suffix) or ""
	local UseStepButtons = Config.StepButtons == true
	local StepDelta = tonumber(Config.Step) or (10 ^ -(tonumber(Config.Rounding) or 0))
	if StepDelta <= 0 then
		StepDelta = 1
	end

	local Slider = {
		Value = nil,
		Min = Config.Min,
		Max = Config.Max,
		Rounding = Config.Rounding,
		Callback = Config.Callback or function() end,
		Type = "Slider",
	}

	local IsInRow = (self.Type == "Row")
	local RailMaxWidth = IsInRow and (UseStepButtons and 72 or 92) or (UseStepButtons and 136 or 162)
	local ExtraStepperW = UseStepButtons and 52 or 0

	local SliderFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	SliderFrame.Frame.ClipsDescendants = false -- Allows grab readout bubble to float cleanly above track!
	SliderFrame.LabelHolder.Size = UDim2.new(1, -(RailMaxWidth + ExtraStepperW + (SliderFrame.InSection and 108 or 98)), 0, 0)

	Slider.Frame = SliderFrame.Frame
	Slider.SetTitle = SliderFrame.SetTitle
	Slider.SetDesc = SliderFrame.SetDesc
	Slider.SetTitleColor = SliderFrame.SetTitleColor
	Slider.SetDescColor = SliderFrame.SetDescColor
	Creator.AttachOrderMethods(Slider, SliderFrame.Frame)

	local function formatVal(v)
		if FormatFn then
			local ok, s = pcall(FormatFn, v)
			if ok and s ~= nil then
				return tostring(s)
			end
		end
		return tostring(v) .. Suffix
	end

	local SoccerBallLabel = New("ImageLabel", {
		Image = "rbxassetid://4642432897",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 9,
	})

	-- Floating grab readout bubble (BuilderSans SemiBold matching the UI language!)
	local BubbleLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "",
		TextSize = 14,
		TextTransparency = 1,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 16,
		ThemeTag = { TextColor3 = "Canvas" },
	})

	local Bubble = New("Frame", {
		Name = "GrabBubble",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -4),
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 15,
		ThemeTag = { BackgroundColor3 = "Text" },
	}, {
		Creator.Corner(6),
		Creator.Pad(3, 7, 3, 7),
		BubbleLabel,
	})

	local KnobStroke = Creator.Stroke(SliderFrame.InSection and "Panel" or "Raised", 0, 2.5, "outer")
	local SliderDot = New("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(15, 15),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 8,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Text" } or nil,
	}, {
		Creator.Round(),
		KnobStroke,
		SoccerBallLabel,
		Bubble,
	})

	Creator.Watch(SliderDot, function(t)
		local isBrasil = (Library.Theme == "Brasil") and (SectionAccent == nil)
		SoccerBallLabel.Visible = isBrasil
		SliderDot.BackgroundTransparency = isBrasil and 1 or 0
		if isBrasil then
			SliderDot.Size = UDim2.fromOffset(22, 22)
		end
		if SectionAccent then
			SliderDot.BackgroundColor3 = SectionAccent
		else
			SliderDot.BackgroundColor3 = t.Text
		end
	end)

	-- Ghost hover preview (forward translucent accent extension + backward dim overlay)
	local SliderGhostFill = New("Frame", {
		Name = "GhostFill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	local SliderGhostDim = New("Frame", {
		Name = "GhostDim",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 7,
	}, { Creator.Round() })

	local SliderGhostDot = New("Frame", {
		Name = "GhostDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ZIndex = 8,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	local SliderHitbox = New("TextButton", {
		Name = "Hitbox",
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, 16, 1, 26),
		Position = UDim2.fromOffset(-8, -13),
		ZIndex = 10,
	})

	local SliderRail = New("Frame", {
		Name = "Rail",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
		ZIndex = 7,
	}, {
		SliderGhostDot,
		SliderDot,
		SliderHitbox,
	})

	local SliderFill = New("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 6,
		ThemeTag = not SectionAccent and { BackgroundColor3 = "Accent" } or nil,
	}, { Creator.Round() })

	-- Editable readout pill (crisp BuilderSans SemiBold 14px matching the rest of Pluent)
	local SliderDisplay = New("TextBox", {
		Name = "ValueDisplay",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "0",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(UseStepButtons and 48 or 58, 26),
		Position = UDim2.new(0, UseStepButtons and -36 or -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		ClearTextOnFocus = false,
		ZIndex = 6,
		ThemeTag = { TextColor3 = "Text", BackgroundColor3 = "Recessed" },
	}, {
		Creator.Corner(7),
		Creator.Stroke("Line", 0, 1, "inner"),
	})

	local trackChildren = {
		Creator.Round(),
		New("UISizeConstraint", { MaxSize = Vector2.new(RailMaxWidth, math.huge) }),
		SliderDisplay,
		SliderGhostFill,
		SliderFill,
		SliderGhostDim,
		SliderRail,
	}

	if UseStepButtons then
		local function makeStepBtn(name, iconName, offsetX, delta)
			local ico = Icons.Image({ Icon = iconName, Size = UDim2.fromOffset(12, 12), Colors = { "SubText" } }).IconFrame
			ico.AnchorPoint = Vector2.new(0.5, 0.5)
			ico.Position = UDim2.fromScale(0.5, 0.5)
			ico.ZIndex = 7

			local btn = New("TextButton", {
				Name = name,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(0, offsetX, 0.5, 0),
				Size = UDim2.fromOffset(22, 26),
				Text = "",
				AutoButtonColor = false,
				ZIndex = 6,
				ThemeTag = { BackgroundColor3 = "Recessed" },
			}, {
				Creator.Corner(6),
				Creator.Stroke("Line", 0, 1, "inner"),
				ico,
			})

			btn.MouseEnter:Connect(function()
				if Creator.CanHover() then
					Creator.Paint(btn, "BackgroundColor3", "Hover", 9)
					Creator.Paint(ico, "ImageColor3", "Text", 9)
				end
			end)
			btn.MouseLeave:Connect(function()
				Creator.Paint(btn, "BackgroundColor3", "Recessed", 7)
				Creator.Paint(ico, "ImageColor3", "SubText", 7)
			end)
			btn.Activated:Connect(function()
				if Slider.Value ~= nil then
					Slider:SetValue(Slider.Value + delta, false)
				end
			end)
			return btn
		end
		table.insert(trackChildren, makeStepBtn("StepMinus", "minus", -88, -StepDelta))
		table.insert(trackChildren, makeStepBtn("StepPlus", "plus", -10, StepDelta))
	end

	local SliderInner = New("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 4),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, SliderFrame.InSection and -16 or -14, 0.5, 0),
		ZIndex = 5,
		Parent = SliderFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, trackChildren)

	local dragging = false
	local hoveringTrack = false

	local function hideGhost()
		hoveringTrack = false
		Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
		Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
		Motion.spring(SliderGhostDot, { BackgroundTransparency = 1 }, 9, 1)
		if not dragging and Slider.Value ~= nil then
			SliderDisplay.Text = formatVal(Slider.Value)
			Motion.spring(SliderDisplay, { TextTransparency = 0 }, 9, 1)
		end
	end

	local function updateGhost(mouseX)
		if dragging or not Creator.CanHover() or SliderRail.AbsoluteSize.X <= 0 or Slider.Value == nil then
			return
		end
		local rawScale = math.clamp((mouseX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		local range = Slider.Max - Slider.Min
		if range == 0 then
			return
		end
		local hoverVal = Library:Round(Slider.Min + range * rawScale, Slider.Rounding)
		local hoverScale = math.clamp((hoverVal - Slider.Min) / range, 0, 1)
		local curScale = math.clamp((Slider.Value - Slider.Min) / range, 0, 1)

		if hoverScale > curScale + 0.005 then
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
			SliderGhostFill.Position = UDim2.fromScale(curScale, 0)
			SliderGhostFill.Size = UDim2.fromScale(hoverScale - curScale, 1)
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 0.55 }, 9, 1)
			SliderGhostDot.Position = UDim2.fromScale(hoverScale, 0.5)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 0.45 }, 9, 1)
			SliderDisplay.Text = formatVal(hoverVal)
			SliderDisplay.TextTransparency = 0.35
		elseif hoverScale < curScale - 0.005 then
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
			SliderGhostDim.Position = UDim2.fromScale(hoverScale, 0)
			SliderGhostDim.Size = UDim2.fromScale(curScale - hoverScale, 1)
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 0.45 }, 9, 1)
			SliderGhostDot.Position = UDim2.fromScale(hoverScale, 0.5)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 0.38 }, 9, 1)
			SliderDisplay.Text = formatVal(hoverVal)
			SliderDisplay.TextTransparency = 0.35
		else
			Motion.spring(SliderGhostFill, { BackgroundTransparency = 1 }, 9, 1)
			Motion.spring(SliderGhostDim, { BackgroundTransparency = 1 }, 9, 1)
			Motion.spring(SliderGhostDot, { BackgroundTransparency = 1 }, 9, 1)
			SliderDisplay.Text = formatVal(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	local function setGrabVisual(on)
		dragging = on
		if Library.Theme ~= "Brasil" or SectionAccent then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(on and 19 or (hoveringTrack and 17 or 15), on and 19 or (hoveringTrack and 17 or 15)) }, 7.5, 0.65)
		end
		Motion.spring(Bubble, {
			BackgroundTransparency = on and 0 or 1,
			Position = UDim2.new(0.5, 0, 0, on and -8 or -3),
		}, 8.5, 0.82)
		Motion.spring(BubbleLabel, { TextTransparency = on and 0 or 1 }, 8.5, 1)
		if on then
			Creator.Paint(SliderDisplay, "TextColor3", "Text", 8)
		else
			Creator.Paint(SliderDisplay, "TextColor3", "Text", 6)
		end
	end

	SliderHitbox.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		hoveringTrack = true
		if not dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(17, 17) }, 8, 0.72)
		end
	end)

	SliderHitbox.MouseMoved:Connect(function(x)
		hoveringTrack = true
		updateGhost(x)
	end)

	SliderHitbox.MouseLeave:Connect(function()
		hideGhost()
		if not dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Motion.spring(SliderDot, { Size = UDim2.fromOffset(15, 15) }, 7, 0.82)
		end
	end)

	local parentScroller = nil
	local function aimAtX(absX, direct)
		if SliderRail.AbsoluteSize.X <= 0 then
			return
		end
		local pct = math.clamp((absX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		Slider:SetValue(Slider.Min + (Slider.Max - Slider.Min) * pct, direct)
	end

	Creator.Drag(SliderHitbox, {
		threshold = 0,
		begin = function(startPos)
			hideGhost()
			setGrabVisual(true)
			parentScroller = SliderFrame.Frame:FindFirstAncestorOfClass("ScrollingFrame")
			if parentScroller then
				parentScroller.ScrollingEnabled = false
			end
			aimAtX(startPos.X, false)
			return true
		end,
		move = function(_, _, curPos)
			aimAtX(curPos.X, true)
		end,
		finish = function()
			setGrabVisual(false)
			if parentScroller and parentScroller.Parent then
				parentScroller.ScrollingEnabled = true
			end
			parentScroller = nil
		end,
	})

	SliderDisplay.FocusLost:Connect(function()
		local num = tonumber(SliderDisplay.Text)
		if num then
			Slider:SetValue(num)
		else
			SliderDisplay.Text = formatVal(Slider.Value)
		end
	end)

	function Slider:OnChanged(Func)
		Slider.Changed = Func
		Func(Slider.Value)
	end

	function Slider:SetValue(Value, Direct)
		local rounded = Library:Round(math.clamp(Value, Slider.Min, Slider.Max), Slider.Rounding)
		self.Value = rounded

		local range = Slider.Max - Slider.Min
		local pct = (range ~= 0) and math.clamp((rounded - Slider.Min) / range, 0, 1) or 0
		local formatted = formatVal(rounded)
		SliderDisplay.Text = formatted
		SliderDisplay.TextTransparency = 0
		BubbleLabel.Text = formatted

		if Direct or Library._LoadingConfig or Creator.IsReducedMotion() then
			Motion.set(SliderFill, { Size = UDim2.fromScale(pct, 1) })
			Motion.set(SliderDot, { Position = UDim2.fromScale(pct, 0.5) })
		else
			Motion.spring(SliderFill, { Size = UDim2.fromScale(pct, 1) }, 11, 1)
			Motion.spring(SliderDot, { Position = UDim2.fromScale(pct, 0.5) }, 11, 0.82)
		end

		SoccerBallLabel.Rotation = pct * 360 * 3

		Library:SafeCallback(Slider.Callback, self.Value)
		Library:SafeCallback(Slider.Changed, self.Value)
	end

	function Slider:Destroy()
		SliderFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Slider:SetValue(Config.Default, true)

	Library.Options[Idx] = Slider
	return Slider
end

return Element

end,[33]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(33)
-- Live KPI metric summary row (`AddStatRow`, pure matte Pluent v2):
-- Solid opaque matte $Raised tiles with calm neutral $Line hairlines (zero glassmorphism,
-- zero gradient gloss, zero neon wireframes), crisp direct icons, and per-character vertical
-- rolling digit animation (`Creator.NumberRoller`).

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)
local Icons = require(Root.Icons)
local Themes = require(Root.Themes)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "StatRow"

local function readableTint(color, ground, isDark)
	if not color then
		return nil
	end
	if Themes.Contrast(color, ground) >= 4.5 then
		return color
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 10 do
		local cand = color:Lerp(target, step / 12)
		if Themes.Contrast(cand, ground) >= 4.6 then
			return cand
		end
	end
	return color:Lerp(target, 0.5)
end

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor
	local Gap = Config.Gap or 8
	local Items = Config.Items or {}

	local Inner = New("Frame", {
		Name = "StatRowInner",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		Creator.List("x", Gap, Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left),
	})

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
			Name = "StatPad",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Creator.Pad(12, 16, 12, 16),
			Inner,
		})
		RootFrame = New("Frame", {
			Name = "StatRow",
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
		Inner.Name = "StatRow"
		Inner.LayoutOrder = 0
		Inner.Parent = self.Container
		RootFrame = Inner
	end

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	local StatRow = {
		Type = "StatRow",
		Frame = RootFrame,
		Items = {},
		ById = {},
	}

	local count = math.max(1, #Items)
	local totalGap = (count - 1) * Gap

	for i, itemCfg in ipairs(Items) do
		local id = itemCfg.Id or itemCfg.Key or itemCfg.Label or i
		local customColor = Creator.ResolveColor(itemCfg.Color or itemCfg.Accent) or SectionAccent
		local hasSub = (itemCfg.Sub ~= nil and itemCfg.Sub ~= "")

		local tileStroke = Creator.Stroke("Line", 0, 1, "inner")

		-- Direct crisp icon inline with label (no frosted box!)
		local icoFrame = nil
		if itemCfg.Icon then
			local io = Icons.Image({
				Icon = itemCfg.Icon,
				Size = UDim2.fromOffset(14, 14),
				Colors = {},
			})
			if io and io.IconFrame and io.IconFrame.Image ~= "" then
				icoFrame = io.IconFrame
				icoFrame.LayoutOrder = 1
				icoFrame.ZIndex = 6
			elseif io and io.IconFrame then
				io.IconFrame:Destroy()
			end
		end

		local labelLbl = New("TextLabel", {
			Name = "StatLabel",
			Text = tostring(itemCfg.Label or itemCfg.Title or ""),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, icoFrame and -20 or 0, 1, 0),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 6,
			ThemeTag = { TextColor3 = "SubText" },
		})

		local headerChildren = {
			Creator.List("x", 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left),
			labelLbl,
		}
		if icoFrame then
			table.insert(headerChildren, icoFrame)
		end

		local headerRow = New("Frame", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 6,
		}, headerChildren)

		-- Per-character vertical rolling number display (digits roll up on increase, down on decrease!)
		local valueRoller = Creator.NumberRoller({
			Name = "StatValueRoller",
			Text = tostring(itemCfg.Value ~= nil and itemCfg.Value or "--"),
			TextSize = 21,
			Height = 26,
			Weight = Enum.FontWeight.Bold,
			Align = Enum.TextXAlignment.Left,
			ColorRole = "Text",
			LayoutOrder = 2,
			ZIndex = 6,
		})

		local subRoller = Creator.Roller({
			Name = "StatSubRoller",
			Text = hasSub and tostring(itemCfg.Sub) or "",
			TextSize = 13,
			Weight = Enum.FontWeight.Regular,
			Align = Enum.TextXAlignment.Left,
			ColorRole = "SubText",
			Size = UDim2.new(1, 0, 0, 17),
			LayoutOrder = 3,
			ZIndex = 6,
		})
		subRoller.Root.Visible = hasSub

		local ratio = 1 / count
		local offsetAdjust = -math.floor(totalGap * ratio + 0.5)

		local tile = New("Frame", {
			Name = "StatTile_" .. tostring(id),
			Size = UDim2.new(ratio, offsetAdjust, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			ZIndex = 4,
			Parent = Inner,
		}, {
			Creator.Corner(9),
			tileStroke,
			Creator.Pad(11, 13, 11, 13),
			Creator.List("y", 4),
			headerRow,
			valueRoller.Root,
			subRoller.Root,
		})

		local entry = {
			Id = id,
			Tile = tile,
			Label = labelLbl,
			ValueRoller = valueRoller,
			SubRoller = subRoller,
			IconFrame = icoFrame,
			Stroke = tileStroke,
			Color = customColor,
			Value = itemCfg.Value,
			Sub = itemCfg.Sub,
			_Hovering = false,
		}

		local function resolveSubTone(subStr, t)
			if type(subStr) == "string" then
				if string.sub(subStr, 1, 1) == "+" then
					return t.Success
				elseif string.sub(subStr, 1, 1) == "-" and string.match(subStr, "^%-%d") then
					return t.Danger
				end
			end
			return nil
		end

		local function paintTile(t, animate)
			t = t or Creator.GetTheme()
			local targetBg = entry._Hovering and t.Hover or t.Raised
			local targetRim = entry._Hovering and t.Strong or t.Line

			if animate and not Creator.IsReducedMotion() then
				Motion.spring(tile, { BackgroundColor3 = targetBg }, 8, 1)
				Motion.spring(tileStroke, { Color = targetRim, Transparency = 0 }, 8, 1)
			else
				Motion.set(tile, { BackgroundColor3 = targetBg })
				Motion.set(tileStroke, { Color = targetRim, Transparency = 0 })
			end

			if icoFrame then
				local icoCol = entry.Color and readableTint(entry.Color, targetBg, t.Dark) or t.SubText
				if animate and not Creator.IsReducedMotion() then
					Motion.spring(icoFrame, { ImageColor3 = icoCol }, 7.5, 1)
				else
					icoFrame.ImageColor3 = icoCol
				end
			end

			local subTone = resolveSubTone(entry.Sub, t)
			local subLbl = subRoller.Label and subRoller.Label()
			if subLbl and subLbl.Parent then
				subLbl.TextColor3 = subTone or t.SubText
			end

			if itemCfg.ColorValue == true and entry.Color then
				valueRoller.SetColor(readableTint(entry.Color, targetBg, t.Dark))
			end
		end

		entry._Paint = paintTile
		Creator.Watch(tile, function(t)
			paintTile(t, false)
		end)

		tile.MouseEnter:Connect(function()
			if Creator.CanHover() then
				entry._Hovering = true
				paintTile(nil, true)
			end
		end)
		tile.MouseLeave:Connect(function()
			if entry._Hovering then
				entry._Hovering = false
				paintTile(nil, true)
			end
		end)

		if hasSub then
			local t = Creator.GetTheme()
			local subTone = resolveSubTone(itemCfg.Sub, t)
			if subTone then
				subRoller.Set(tostring(itemCfg.Sub), subTone, 1, true)
			end
		end

		StatRow.Items[i] = entry
		StatRow.ById[id] = entry
	end

	function StatRow:Set(idOrIndex, value, sub, color, direction, instant)
		local entry = StatRow.ById[idOrIndex] or StatRow.Items[idOrIndex]
		if not entry then
			return
		end
		if value ~= nil then
			entry.Value = value
			entry.ValueRoller.Set(tostring(value), nil, direction, instant)
		end
		if sub ~= nil then
			entry.Sub = sub
			local str = tostring(sub)
			entry.SubRoller.Root.Visible = str ~= ""
			if str ~= "" then
				local t = Creator.GetTheme()
				local subTone = nil
				if string.sub(str, 1, 1) == "+" then
					subTone = t.Success
				elseif string.sub(str, 1, 1) == "-" and string.match(str, "^%-%d") then
					subTone = t.Danger
				end
				entry.SubRoller.Set(str, subTone, direction or 1, instant)
			end
		end
		if color ~= nil then
			entry.Color = Creator.ResolveColor(color)
			entry._Paint(nil, true)
		elseif sub ~= nil then
			entry._Paint(nil, true)
		end
	end

	function StatRow:SetValues(map)
		if type(map) ~= "table" then
			return
		end
		for k, v in next, map do
			if type(v) == "table" then
				StatRow:Set(k, v.Value, v.Sub, v.Color, v.Direction, v.Instant)
			else
				StatRow:Set(k, v)
			end
		end
	end

	function StatRow:Get(idOrIndex)
		local entry = StatRow.ById[idOrIndex] or StatRow.Items[idOrIndex]
		return entry and entry.Value or nil
	end

	function StatRow:Destroy()
		if RootFrame and RootFrame.Parent then
			RootFrame:Destroy()
		end
		if Idx and self.Library and self.Library.Options then
			self.Library.Options[Idx] = nil
		end
	end

	Creator.AttachOrderMethods(StatRow, RootFrame)
	if Idx and self.Library and self.Library.Options then
		self.Library.Options[Idx] = StatRow
	end
	return StatRow
end

return Element

end,[34]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(34)
-- Native Matte Data Table element (`AddTable`, Pluent v2.1):
--   - Seamless Pluent surface harmony (single unified tonal ground, zero harsh zebra stripes).
--   - Integrated optional title header bar with subtle item-count pill.
--   - Quiet column labels with tactile click-to-sort headers (custom `SortOrder`, `SortKey`, `SortValue`,
--     `SortCompare`, and smart numeric/suffix/natural auto-sorting with rotating Lucide chevron).
--   - Optional cell `Badge = true` (soft tinted pill) and `Dot = true` (status indicator dot).
--   - Optional `Mono = true` columns for crisp tabular numeric alignment (`Creator.Mono`).
--   - Pooled row reuse + dirty-fingerprint skip so 1 Hz live updates allocate zero GC churn.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)
local Motion = require(Root.Motion)
local Themes = require(Root.Themes)

local New = Creator.New

local Element = {}
Element.__index = Element
Element.__type = "Table"

local ALIGN_MAP = {
	Left = Enum.TextXAlignment.Left,
	Center = Enum.TextXAlignment.Center,
	Right = Enum.TextXAlignment.Right,
}

local H_ALIGN_MAP = {
	[Enum.TextXAlignment.Left] = Enum.HorizontalAlignment.Left,
	[Enum.TextXAlignment.Center] = Enum.HorizontalAlignment.Center,
	[Enum.TextXAlignment.Right] = Enum.HorizontalAlignment.Right,
}

local ANCHOR_X_MAP = {
	[Enum.TextXAlignment.Left] = 0,
	[Enum.TextXAlignment.Center] = 0.5,
	[Enum.TextXAlignment.Right] = 1,
}

local SUFFIX_MULT = {
	[""] = 1,
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
	oc = 1e27,
	no = 1e30,
	dc = 1e33,
	ud = 1e36,
	dd = 1e39,
	td = 1e42,
}

local function trimStr(s)
	return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripRichText(s)
	return trimStr((tostring(s or ""):gsub("<[^>]+>", "")))
end

local function isEmptySortText(s)
	if s == "" or s == "-" or s == "—" or s == "–" then
		return true
	end
	local low = string.lower(s)
	return low == "none" or low == "n/a" or low == "nil"
end

local function parseSmartNumber(txt)
	local s = stripRichText(txt)
	if isEmptySortText(s) then
		return nil
	end
	local clean = s:gsub(",", "")
	-- Handle "1 in 250K" / "1/250K" odds format
	local denom = clean:match("^1%s*[iI][nN]%s*(.+)$") or clean:match("^1%s*/%s*(.+)$")
	if denom then
		clean = trimStr(denom)
	end
	-- Strip leading currency / star / hash / tilde symbols
	clean = clean:gsub("^[%$€£¥★☆~]+%s*", "")
	-- Strip trailing "/s", "/m", "/h", "%", "x"
	clean = clean:gsub("%s*/[sSmMhH]$", "")
	clean = clean:gsub("[%%xX]$", "")
	clean = trimStr(clean)

	local numPart, sufPart = clean:match("^([%+%-]?%d+%.?%d*)%s*([A-Za-z]*)$")
	if not numPart then
		numPart, sufPart = clean:match("^([%+%-]?%.%d+)%s*([A-Za-z]*)$")
	end
	if not numPart then
		return nil
	end
	local n = tonumber(numPart)
	if not n then
		return nil
	end
	local mult = SUFFIX_MULT[string.lower(sufPart or "")]
	if not mult then
		return nil
	end
	return n * mult
end

local function naturalLower(txt)
	local s = string.lower(stripRichText(txt))
	return (s:gsub("%d+", function(d)
		if #d <= 12 then
			return string.format("%012d", tonumber(d) or 0)
		end
		return d
	end))
end

local function buildSortRankMap(rawOrder, highFirst)
	if type(rawOrder) ~= "table" then
		return nil
	end
	local map = {}
	local count = 0
	local n = #rawOrder
	if n > 0 and rawOrder[1] ~= nil then
		for i = 1, n do
			local item = rawOrder[i]
			if item ~= nil then
				local key = trimStr(item)
				local rank = highFirst and (n - i + 1) or i
				map[key] = rank
				map[string.lower(key)] = rank
				count += 1
			end
		end
	else
		for k, v in pairs(rawOrder) do
			local num = tonumber(v)
			if num ~= nil then
				local key = trimStr(k)
				map[key] = num
				map[string.lower(key)] = num
				count += 1
			end
		end
	end
	return count > 0 and map or nil
end

local function normalizeSortDir(dir)
	if type(dir) ~= "string" then
		return nil
	end
	local d = string.lower(dir)
	if d == "asc" or d == "ascending" or d == "up" then
		return "asc"
	elseif d == "desc" or d == "descending" or d == "down" then
		return "desc"
	end
	return nil
end

local function readableColor(col, ground, isDark, minRatio)
	if not col then
		return nil
	end
	local req = minRatio or 4.3
	if Themes.Contrast(col, ground) >= req then
		return col
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.fromHex("#111216")
	for step = 1, 12 do
		local cand = col:Lerp(target, step / 13)
		if Themes.Contrast(cand, ground) >= req + 0.1 then
			return cand
		end
	end
	return col:Lerp(target, 0.58)
end

local function normalizeColumns(rawCols, defaultSortable)
	local cols = {}
	local canSortDefault = (defaultSortable ~= false)
	if type(rawCols) ~= "table" or #rawCols == 0 then
		return { {
			Key = 1,
			Index = 1,
			Title = "Value",
			Weight = 1,
			Scale = 1,
			Align = Enum.TextXAlignment.Left,
			Mono = false,
			Badge = false,
			Dot = false,
			Sortable = canSortDefault,
			SortType = "auto",
		} }
	end
	local totalW = 0
	for i, c in ipairs(rawCols) do
		if type(c) == "table" then
			local w = tonumber(c.Width or c.Weight) or 1
			if w <= 0 then
				w = 1
			end
			totalW += w
			local rankMap = buildSortRankMap(c.SortOrder or c.SortRank, c.SortOrderHighFirst == true or c.HighestFirst == true)
			local sortValueFn = type(c.SortValue) == "function" and c.SortValue or (type(c.SortBy) == "function" and c.SortBy or nil)
			local sortKey = c.SortKey
			if sortKey == nil and type(c.SortBy) == "string" then
				sortKey = c.SortBy
			end
			local sortCompare = type(c.SortCompare) == "function" and c.SortCompare or nil
			local hasExplicitSortCfg = (rankMap ~= nil) or (sortValueFn ~= nil) or (sortKey ~= nil) or (sortCompare ~= nil) or (c.SortDir ~= nil) or (c.DefaultDir ~= nil)
			local colSortable
			if c.Sortable ~= nil then
				colSortable = c.Sortable == true
			elseif hasExplicitSortCfg then
				colSortable = true
			else
				colSortable = canSortDefault
			end
			table.insert(cols, {
				Key = c.Key ~= nil and c.Key or i,
				Index = i,
				Title = tostring(c.Title or c.Label or c.Key or ("Col " .. i)),
				Weight = w,
				Align = ALIGN_MAP[c.Align] or Enum.TextXAlignment.Left,
				Mono = c.Mono == true,
				Badge = c.Badge == true,
				Dot = c.Dot == true,
				Color = Creator.ResolveColor(c.Color),
				Sortable = colSortable,
				SortRankMap = rankMap,
				SortKey = sortKey,
				SortValue = sortValueFn,
				SortCompare = sortCompare,
				SortType = type(c.SortType) == "string" and string.lower(c.SortType) or "auto",
				DefaultDir = normalizeSortDir(c.SortDir or c.DefaultDir),
			})
		else
			totalW += 1
			table.insert(cols, {
				Key = i,
				Index = i,
				Title = tostring(c),
				Weight = 1,
				Align = Enum.TextXAlignment.Left,
				Mono = false,
				Badge = false,
				Dot = false,
				Sortable = canSortDefault,
				SortType = "auto",
			})
		end
	end
	if totalW <= 0 then
		totalW = #cols
	end
	for _, col in ipairs(cols) do
		col.Scale = col.Weight / totalW
	end
	return cols
end

local function extractCell(row, col)
	local raw = nil
	if type(row) == "table" then
		raw = row[col.Key]
		if raw == nil and col.Index ~= nil then
			raw = row[col.Index]
		end
	end
	if type(raw) == "table" then
		local isBadge = (raw.Badge == true) or (raw.Badge == nil and col.Badge == true)
		local isDot = (raw.Dot == true) or (raw.Dot == nil and col.Dot == true)
		return tostring(raw.Text ~= nil and raw.Text or (raw.Value ~= nil and raw.Value or "")),
			Creator.ResolveColor(raw.Color or raw.TextColor) or col.Color,
			raw.Bold == true,
			raw.Mono == true or col.Mono,
			isBadge,
			isDot,
			raw
	end
	if raw == nil then
		return "—", col.Color, false, col.Mono, col.Badge == true, col.Dot == true, nil
	end
	return tostring(raw), col.Color, false, col.Mono, col.Badge == true, col.Dot == true, raw
end

local function resolveSortValue(row, col)
	local txt, _, _, _, _, _, raw = extractCell(row, col)
	local plain = stripRichText(txt)

	-- 1. Custom SortValue / SortBy extractor function
	if col.SortValue then
		local ok, v = pcall(col.SortValue, row, raw, plain)
		if ok then
			if type(v) == "number" then
				return v, true
			elseif type(v) == "string" and not isEmptySortText(v) then
				return naturalLower(v), false
			end
			return nil, false
		end
	end

	-- 2. Row-level SortKey field
	if col.SortKey ~= nil and type(row) == "table" and row[col.SortKey] ~= nil then
		local v = row[col.SortKey]
		if type(v) == "number" then
			return v, true
		elseif type(v) == "boolean" then
			return v and 1 or 0, true
		elseif type(v) == "string" and not isEmptySortText(v) then
			return naturalLower(v), false
		end
		return nil, false
	end

	-- 3. Cell-level explicit SortValue / Sort / Rank
	if type(raw) == "table" then
		local sv = raw.SortValue
		if sv == nil then sv = raw.Sort end
		if sv == nil then sv = raw.Rank end
		if sv ~= nil then
			if type(sv) == "number" then
				return sv, true
			elseif type(sv) == "boolean" then
				return sv and 1 or 0, true
			elseif type(sv) == "string" and not isEmptySortText(sv) then
				return naturalLower(sv), false
			end
			return nil, false
		end
	end

	-- 4. Column custom SortOrder / SortRank lookup
	if col.SortRankMap then
		if isEmptySortText(plain) then
			return nil, false
		end
		local rank = col.SortRankMap[plain]
		if rank == nil then
			rank = col.SortRankMap[string.lower(plain)]
		end
		if rank ~= nil then
			return rank, true
		end
		return nil, false
	end

	-- 5. Type-specific / Auto smart parsing
	if col.SortType == "number" then
		if type(raw) == "number" then
			return raw, true
		end
		local n = parseSmartNumber(plain)
		if n ~= nil then
			return n, true
		end
		return nil, false
	elseif col.SortType == "string" then
		if isEmptySortText(plain) then
			return nil, false
		end
		return naturalLower(plain), false
	end

	if type(raw) == "number" then
		return raw, true
	end
	if isEmptySortText(plain) then
		return nil, false
	end
	local smartNum = parseSmartNumber(plain)
	if smartNum ~= nil then
		return smartNum, true
	end
	return naturalLower(plain), false
end

local function inferDefaultDir(col, rows)
	if col.DefaultDir then
		return col.DefaultDir
	end
	if col.SortRankMap or col.Mono or col.SortType == "number" then
		return "desc"
	end
	if type(rows) == "table" and #rows > 0 then
		local numCount, strCount = 0, 0
		local lim = math.min(#rows, 24)
		for i = 1, lim do
			local v, isNum = resolveSortValue(rows[i], col)
			if v ~= nil then
				if isNum then
					numCount += 1
				else
					strCount += 1
				end
			end
		end
		if numCount > 0 and numCount >= strCount then
			return "desc"
		end
	end
	return "asc"
end

local function buildFingerprint(cols, rows)
	local parts = { tostring(#cols), ":", tostring(#rows) }
	for _, r in ipairs(rows) do
		table.insert(parts, "\n")
		for _, c in ipairs(cols) do
			local txt, col, bold, mono, badge, dot = extractCell(r, c)
			table.insert(parts, txt)
			table.insert(parts, "|")
			if col then
				table.insert(parts, col:ToHex())
			end
			if bold then table.insert(parts, "B") end
			if mono then table.insert(parts, "M") end
			if badge then table.insert(parts, "P") end
			if dot then table.insert(parts, "D") end
			table.insert(parts, ";")
		end
	end
	return table.concat(parts)
end

local function sortRows(rawRows, col, dir)
	local n = #rawRows
	if n <= 1 or not col or not dir then
		local copy = table.create(n)
		for i = 1, n do
			copy[i] = rawRows[i]
		end
		return copy
	end
	local isDesc = (dir == "desc")
	local items = table.create(n)
	if col.SortCompare then
		for i = 1, n do
			items[i] = { row = rawRows[i], idx = i }
		end
		table.sort(items, function(a, b)
			local okAB, ab = pcall(col.SortCompare, a.row, b.row)
			local okBA, ba = pcall(col.SortCompare, b.row, a.row)
			if not okAB or not okBA then
				return a.idx < b.idx
			end
			if ab == ba then
				return a.idx < b.idx
			end
			return isDesc and ba or ab
		end)
	else
		for i = 1, n do
			local r = rawRows[i]
			local val, isNum = resolveSortValue(r, col)
			items[i] = { row = r, val = val, isNum = isNum, idx = i }
		end
		table.sort(items, function(a, b)
			local va, vb = a.val, b.val
			if va == nil and vb == nil then
				return a.idx < b.idx
			elseif va == nil then
				return false
			elseif vb == nil then
				return true
			end
			if a.isNum ~= b.isNum then
				return a.isNum
			end
			if va == vb then
				return a.idx < b.idx
			end
			if isDesc then
				return va > vb
			end
			return va < vb
		end)
	end
	local out = table.create(n)
	for i = 1, n do
		out[i] = items[i].row
	end
	return out
end

local function computePalette(t, inSection)
	local shellBg = inSection and t.Canvas or t.Panel
	local headBg = shellBg:Lerp(t.Raised, t.Dark and 0.48 or 0.55)
	local stripeBg = shellBg:Lerp(t.Raised, t.Dark and 0.24 or 0.30)
	local hoverBg = t.Hover
	return shellBg, headBg, stripeBg, hoverBg
end

function Element:New(Idx, Config)
	if type(Idx) == "table" and Config == nil then
		Config = Idx
		Idx = nil
	end
	Config = Config or {}

	local Library = self.Library
	local InSection = (self.Container ~= nil and self.Container.Name == "SectionCard")
	local ExplicitTitleColor = Creator.ResolveColor(Config.TitleColor)
	local TitleText = Config.Title
	local DescText = Config.Description
	local EmptyText = tostring(Config.EmptyText or "No data yet")
	local RowHeight = math.max(28, tonumber(Config.RowHeight) or 32)
	local MaxHeight = tonumber(Config.MaxHeight) or 224
	local Striped = Config.Striped == true -- Default false: pure seamless modern matte table
	local ShowHeader = Config.ShowHeader ~= false
	local ShowCount = Config.ShowCount ~= false
	local MaxRows = tonumber(Config.MaxRows) or 0
	local DefaultSortable = Config.Sortable ~= false
	local AllowClearSort = Config.AllowClearSort ~= false
	local OnSortCallback = type(Config.OnSort) == "function" and Config.OnSort or nil

	local Columns = normalizeColumns(Config.Columns, DefaultSortable)
	local RawRows = {}
	local Rows = {}
	local sortColKey = nil
	local sortDir = nil
	local lastFingerprint = nil

	if type(Config.DefaultSort) == "table" then
		sortColKey = Config.DefaultSort.Key or Config.DefaultSort.Column or Config.DefaultSort[1]
		sortDir = normalizeSortDir(Config.DefaultSort.Direction or Config.DefaultSort.Dir or Config.DefaultSort[2])
	elseif type(Config.DefaultSort) == "string" and Config.DefaultSort ~= "" then
		sortColKey = Config.DefaultSort
	end

	local HeaderTitleLbl = nil
	local CountPill = nil
	local CountLbl = nil
	local TitleBar = nil

	if TitleText and TitleText ~= "" then
		HeaderTitleLbl = New("TextLabel", {
			Name = "TableTitle",
			Text = tostring(TitleText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Creator.TruncateMode,
			Size = UDim2.new(1, -46, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1,
			ZIndex = 5,
			ThemeTag = not ExplicitTitleColor and { TextColor3 = "Text" } or nil,
		})
		if ExplicitTitleColor then
			Creator.ApplyCustomColor(HeaderTitleLbl, "TextColor3", ExplicitTitleColor, "Text")
		end

		if ShowCount then
			CountLbl = New("TextLabel", {
				Name = "Count",
				Text = "0",
				FontFace = Creator.Mono(Enum.FontWeight.SemiBold),
				TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				ThemeTag = { TextColor3 = "SubText" },
			})
			CountPill = New("Frame", {
				Name = "CountPill",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 18),
				BorderSizePixel = 0,
				ZIndex = 5,
				ThemeTag = { BackgroundColor3 = "Raised" },
			}, {
				Creator.Round(),
				Creator.Pad(0, 7, 0, 7),
				CountLbl,
			})
		end

		TitleBar = New("Frame", {
			Name = "TitleBar",
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 1,
			ZIndex = 4,
		}, {
			HeaderTitleLbl,
			CountPill,
		})
	end

	local DescLbl = nil
	if DescText and DescText ~= "" then
		DescLbl = New("TextLabel", {
			Name = "TableDesc",
			Text = tostring(DescText),
			RichText = true,
			FontFace = Creator.Font(Enum.FontWeight.Regular),
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
			ThemeTag = { TextColor3 = "SubText" },
		})
	end

	-- Concentric inner corner radius: Shell(10px) - Pad(4px) = 6px
	local HeaderRow = New("Frame", {
		Name = "HeaderRow",
		Size = UDim2.new(1, 0, 0, 28),
		BorderSizePixel = 0,
		Visible = ShowHeader,
		LayoutOrder = 2,
		ZIndex = 4,
	}, {
		Creator.Corner(6),
		Creator.Pad(0, 10, 0, 10),
	})

	local EmptyLbl = New("TextLabel", {
		Name = "EmptyState",
		Text = EmptyText,
		FontFace = Creator.Font(Enum.FontWeight.Regular),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
		Visible = true,
		LayoutOrder = 1,
		ZIndex = 5,
		ThemeTag = { TextColor3 = "Faint" },
	})

	local BodyList = Creator.List("y", 0)
	local BodyScroll = New("ScrollingFrame", {
		Name = "TableBody",
		Size = UDim2.new(1, 0, 0, 42),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.45,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ScrollingEnabled = false,
		LayoutOrder = 3,
		ZIndex = 4,
		ThemeTag = { ScrollBarImageColor3 = "Strong" },
	}, {
		BodyList,
		Creator.Pad(2, 0, 2, 0),
		EmptyLbl,
	})

	local ShellStroke = Creator.Stroke("Line", 0.28, 1, "inner")
	local innerChildren = {
		Creator.List("y", 3),
	}
	if TitleBar then
		table.insert(innerChildren, TitleBar)
	end
	table.insert(innerChildren, HeaderRow)
	table.insert(innerChildren, BodyScroll)

	local InnerContent = New("Frame", {
		Name = "InnerContent",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, innerChildren)

	local TableShell = New("Frame", {
		Name = "TableShell",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		ZIndex = 4,
	}, {
		Creator.Corner(10),
		ShellStroke,
		Creator.Pad(4, 4, 4, 4),
		InnerContent,
	})

	local StackChildren = {
		Creator.List("y", 6),
	}
	if DescLbl then
		table.insert(StackChildren, DescLbl)
	end
	table.insert(StackChildren, TableShell)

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
			Name = "TablePad",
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
			Name = "Table_" .. tostring(Idx or TitleText or "Data"),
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
			Name = "Table_" .. tostring(Idx or TitleText or "Data"),
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = self.Container,
		}, StackChildren)
	end

	Creator.ApplyOrder(self.Container, RootFrame, Config)

	local rowPool = {}
	local headerEntries = {}
	local cellStyleMeta = {} -- [rowIdx][colIdx] = { color, bold, badge, dot }

	local function findColumn(keyOrIdx)
		if keyOrIdx == nil then
			return nil
		end
		for _, col in ipairs(Columns) do
			if col.Key == keyOrIdx or col.Index == keyOrIdx then
				return col
			end
		end
		return nil
	end

	local function paintShell(t)
		t = t or Creator.GetTheme()
		local shellBg, headBg = computePalette(t, InSection)
		TableShell.BackgroundColor3 = shellBg
		HeaderRow.BackgroundColor3 = headBg
		HeaderRow.BackgroundTransparency = 0
	end

	local function paintHeaderEntry(entry, t, animate)
		t = t or Creator.GetTheme()
		local col = entry.Col
		local isActive = (sortColKey ~= nil and col.Key == sortColKey and sortDir ~= nil)
		local isHover = entry._Hovering == true

		if entry.Label then
			local targetColor
			if isActive then
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
				targetColor = isHover and t.AccentText:Lerp(t.Text, 0.28) or t.AccentText
			elseif isHover then
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.Medium)
				targetColor = t.Text
			else
				entry.Label.FontFace = Creator.Font(Enum.FontWeight.Medium)
				targetColor = t.Faint
			end
			if animate then
				Motion.spring(entry.Label, { TextColor3 = targetColor }, 10, 1)
			else
				entry.Label.TextColor3 = targetColor
			end
		end

		if entry.IconSocket and entry.Chevron then
			if isActive then
				entry.IconSocket.Visible = true
				local iconColor = isHover and t.AccentText:Lerp(t.Text, 0.28) or t.AccentText
				local targetRot = (sortDir == "asc") and 180 or 0
				if animate then
					Motion.spring(entry.Chevron, { ImageColor3 = iconColor, Rotation = targetRot, ImageTransparency = 0 }, 7, 0.86)
				else
					entry.Chevron.ImageColor3 = iconColor
					entry.Chevron.Rotation = targetRot
					entry.Chevron.ImageTransparency = 0
				end
			elseif isHover then
				entry.IconSocket.Visible = true
				local previewDir = inferDefaultDir(col, RawRows)
				local targetRot = (previewDir == "asc") and 180 or 0
				if animate then
					Motion.spring(entry.Chevron, { ImageColor3 = t.SubText, Rotation = targetRot, ImageTransparency = 0.32 }, 9, 1)
				else
					entry.Chevron.ImageColor3 = t.SubText
					entry.Chevron.Rotation = targetRot
					entry.Chevron.ImageTransparency = 0.32
				end
			else
				entry.IconSocket.Visible = false
				entry.Chevron.ImageTransparency = 1
			end
		end
	end

	local function paintAllHeaders(t, animate)
		t = t or Creator.GetTheme()
		for _, entry in ipairs(headerEntries) do
			paintHeaderEntry(entry, t, animate)
		end
	end

	local renderRows
	local rebuildDisplayRows

	local function cycleSortColumn(col)
		if not col or not col.Sortable then
			return
		end
		local defDir = inferDefaultDir(col, RawRows)
		local oppDir = (defDir == "desc") and "asc" or "desc"
		if sortColKey ~= col.Key or sortDir == nil then
			sortColKey = col.Key
			sortDir = defDir
		elseif sortDir == defDir then
			sortDir = oppDir
		elseif AllowClearSort then
			sortColKey = nil
			sortDir = nil
		else
			sortDir = defDir
		end
		paintAllHeaders(Creator.GetTheme(), true)
		rebuildDisplayRows()
		renderRows(true)
		BodyScroll.CanvasPosition = Vector2.new(0, 0)
		if OnSortCallback then
			pcall(OnSortCallback, sortColKey, sortDir)
		end
	end

	local function buildHeaderCells()
		for _, ch in ipairs(HeaderRow:GetChildren()) do
			if ch:IsA("TextLabel") or ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		table.clear(headerEntries)
		local xScale = 0
		local t = Creator.GetTheme()
		for i, col in ipairs(Columns) do
			local padRight = (i < #Columns) and 6 or 0
			if col.Sortable then
				local hBtn = New("TextButton", {
					Name = "ColH_" .. i,
					Text = "",
					AutoButtonColor = false,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					Position = UDim2.fromScale(xScale, 0),
					Size = UDim2.new(col.Scale, -padRight, 1, 0),
					ZIndex = 5,
					Parent = HeaderRow,
				})

				local hLbl = New("TextLabel", {
					Name = "Title",
					Text = col.Title,
					FontFace = Creator.Font(Enum.FontWeight.Medium),
					TextSize = 11,
					TextXAlignment = col.Align,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					BackgroundTransparency = 1,
					LayoutOrder = 1,
					ZIndex = 7,
				})
				pcall(function()
					local fx = Instance.new("UIFlexItem")
					fx.FlexMode = Enum.UIFlexMode.Shrink
					fx.Parent = hLbl
				end)
				Creator.OverflowHint(hLbl, hBtn)

				local chevron = Icons.Image({
					Icon = "chevron-down",
					Size = UDim2.fromOffset(11, 11),
				}).IconFrame
				chevron.AnchorPoint = Vector2.new(0.5, 0.5)
				chevron.Position = UDim2.fromScale(0.5, 0.5)
				chevron.ImageTransparency = 1
				chevron.ZIndex = 8

				local iconSocket = New("Frame", {
					Name = "SortIconSocket",
					Size = UDim2.fromOffset(11, 11),
					BackgroundTransparency = 1,
					Visible = false,
					LayoutOrder = (col.Align == Enum.TextXAlignment.Right) and 0 or 2,
					ZIndex = 7,
				}, {
					chevron,
				})

				local innerLayout = New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = H_ALIGN_MAP[col.Align] or Enum.HorizontalAlignment.Left,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 3),
				})

				New("Frame", {
					Name = "Content",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 6,
					Parent = hBtn,
				}, {
					innerLayout,
					hLbl,
					iconSocket,
				})

				local entry = {
					Col = col,
					Button = hBtn,
					Label = hLbl,
					IconSocket = iconSocket,
					Chevron = chevron,
					_Hovering = false,
				}

				hBtn.MouseEnter:Connect(function()
					if not Creator.CanHover() then
						return
					end
					entry._Hovering = true
					paintHeaderEntry(entry, Creator.GetTheme(), true)
				end)
				hBtn.MouseLeave:Connect(function()
					entry._Hovering = false
					paintHeaderEntry(entry, Creator.GetTheme(), true)
				end)
				hBtn.MouseButton1Click:Connect(function()
					cycleSortColumn(col)
				end)

				table.insert(headerEntries, entry)
				paintHeaderEntry(entry, t, false)
			else
				local hLbl = New("TextLabel", {
					Name = "ColH_" .. i,
					Text = col.Title,
					FontFace = Creator.Font(Enum.FontWeight.Medium),
					TextSize = 11,
					TextXAlignment = col.Align,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Creator.TruncateMode,
					Position = UDim2.fromScale(xScale, 0),
					Size = UDim2.new(col.Scale, -padRight, 1, 0),
					BackgroundTransparency = 1,
					ZIndex = 5,
					Parent = HeaderRow,
					ThemeTag = { TextColor3 = "Faint" },
				})
				Creator.OverflowHint(hLbl, hLbl)
				table.insert(headerEntries, { Col = col, Label = hLbl })
			end
			xScale += col.Scale
		end
	end

	local function paintRowEntry(entry, idx, t)
		t = t or Creator.GetTheme()
		local shellBg, _, stripeBg, hoverBg = computePalette(t, InSection)
		local isStriped = Striped and (idx % 2 == 0)
		local ground = entry._Hovering and hoverBg or (isStriped and stripeBg or shellBg)

		if entry.HoverBg then
			if entry._Hovering then
				entry.HoverBg.BackgroundColor3 = hoverBg
				entry.HoverBg.BackgroundTransparency = 0.35
			elseif isStriped then
				entry.HoverBg.BackgroundColor3 = stripeBg
				entry.HoverBg.BackgroundTransparency = 0
			else
				entry.HoverBg.BackgroundTransparency = 1
			end
		end

		if entry.Line then
			entry.Line.BackgroundColor3 = t.Line
			entry.Line.BackgroundTransparency = 0.65
			entry.Line.Visible = (idx > 1) and (not entry._Hovering)
		end

		local rowMeta = cellStyleMeta[idx]
		for cIdx, cell in ipairs(entry.Cells) do
			local meta = rowMeta and rowMeta[cIdx]
			local rawCol = meta and meta.color or nil
			if meta and meta.badge and cell.Badge then
				local pillCol = rawCol or t.SubText
				local txtCol = readableColor(pillCol, ground:Lerp(pillCol, 0.16), t.Dark, 4.5)
				cell.Label.Visible = false
				if cell.Dot then cell.Dot.Visible = false end
				cell.Badge.Visible = true
				cell.Badge.BackgroundColor3 = pillCol
				cell.Badge.BackgroundTransparency = t.Dark and 0.86 or 0.88
				if cell.BadgeStroke then
					cell.BadgeStroke.Color = pillCol
					cell.BadgeStroke.Transparency = t.Dark and 0.72 or 0.74
				end
				cell.BadgeLabel.TextColor3 = txtCol
			elseif meta and meta.dot and cell.Dot then
				local dotCol = rawCol or t.SubText
				if cell.Badge then cell.Badge.Visible = false end
				cell.Dot.Visible = true
				cell.Dot.BackgroundColor3 = dotCol
				cell.Label.Visible = true
				cell.Label.TextColor3 = rawCol and readableColor(rawCol, ground, t.Dark, 4.3) or t.Text
			else
				if cell.Badge then cell.Badge.Visible = false end
				if cell.Dot then cell.Dot.Visible = false end
				cell.Label.Visible = true
				if rawCol then
					cell.Label.TextColor3 = readableColor(rawCol, ground, t.Dark, 4.3)
				else
					cell.Label.TextColor3 = (cIdx == 1) and t.Text or t.SubText:Lerp(t.Text, 0.45)
				end
			end
		end
	end

	local function ensureRowEntry(idx)
		local entry = rowPool[idx]
		if entry and #entry.Cells == #Columns then
			return entry
		end
		if entry and entry.Frame then
			entry.Frame:Destroy()
		end

		local line = New("Frame", {
			Name = "Sep",
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundTransparency = 0.65,
			BorderSizePixel = 0,
			Visible = idx > 1,
			ZIndex = 5,
		})

		-- Rounded concentric highlight plate for hover (6px radius matches HeaderRow)
		local hoverBg = New("Frame", {
			Name = "RowPlate",
			Position = UDim2.fromOffset(0, 1),
			Size = UDim2.new(1, 0, 1, -2),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, {
			Creator.Corner(6),
		})

		local cellHolder = New("Frame", {
			Name = "Cells",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, {
			Creator.Pad(0, 10, 0, 10),
		})

		local cells = {}
		local xScale = 0
		for cIdx, col in ipairs(Columns) do
			local padRight = (cIdx < #Columns) and 6 or 0
			local slot = New("Frame", {
				Name = "S_" .. cIdx,
				Position = UDim2.fromScale(xScale, 0),
				Size = UDim2.new(col.Scale, -padRight, 1, 0),
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = cellHolder,
			})

			local cLbl = New("TextLabel", {
				Name = "Lbl",
				Text = "",
				RichText = true,
				FontFace = col.Mono and Creator.Mono(Enum.FontWeight.Regular) or Creator.Font(Enum.FontWeight.Regular),
				TextSize = 12,
				TextXAlignment = col.Align,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Creator.TruncateMode,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 7,
				Parent = slot,
			})
			Creator.OverflowHint(cLbl, cLbl)

			local anchorX = ANCHOR_X_MAP[col.Align] or 0
			local badgeLbl = New("TextLabel", {
				Name = "Txt",
				Text = "",
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				TextYAlignment = Enum.TextYAlignment.Center,
				BackgroundTransparency = 1,
				ZIndex = 8,
			})
			local badgeStroke = Creator.Stroke(nil, 0.72, 1, "inner")
			local badge = New("Frame", {
				Name = "Pill",
				AnchorPoint = Vector2.new(anchorX, 0.5),
				Position = UDim2.new(anchorX, 0, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 20),
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 7,
				Parent = slot,
			}, {
				Creator.Round(),
				badgeStroke,
				Creator.Pad(0, 8, 0, 8),
				badgeLbl,
			})

			local dot = New("Frame", {
				Name = "Dot",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 0, 0.5, 0),
				Size = UDim2.fromOffset(6, 6),
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 7,
				Parent = slot,
			}, {
				Creator.Round(),
			})

			cells[cIdx] = {
				Slot = slot,
				Label = cLbl,
				Badge = badge,
				BadgeLabel = badgeLbl,
				BadgeStroke = badgeStroke,
				Dot = dot,
				Align = col.Align,
			}
			xScale += col.Scale
		end

		local rowFrame = New("Frame", {
			Name = "Row_" .. idx,
			Size = UDim2.new(1, 0, 0, RowHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = idx,
			Visible = false,
			ZIndex = 4,
			Parent = BodyScroll,
		}, {
			line,
			hoverBg,
			cellHolder,
		})

		entry = {
			Frame = rowFrame,
			Line = line,
			HoverBg = hoverBg,
			Cells = cells,
			_Hovering = false,
		}

		rowFrame.MouseEnter:Connect(function()
			if not Creator.CanHover() then
				return
			end
			entry._Hovering = true
			local t = Creator.GetTheme()
			if entry.Line then
				entry.Line.Visible = false
			end
			Motion.spring(hoverBg, { BackgroundColor3 = t.Hover, BackgroundTransparency = 0.35 }, 9, 1)
		end)
		rowFrame.MouseLeave:Connect(function()
			entry._Hovering = false
			local t = Creator.GetTheme()
			local _, _, stripeBg = computePalette(t, InSection)
			if entry.Line and idx > 1 then
				entry.Line.Visible = true
			end
			if Striped and (idx % 2 == 0) then
				Motion.spring(hoverBg, { BackgroundColor3 = stripeBg, BackgroundTransparency = 0 }, 7, 1)
			else
				Motion.spring(hoverBg, { BackgroundTransparency = 1 }, 7, 1)
			end
		end)

		rowPool[idx] = entry
		return entry
	end

	renderRows = function(force)
		local fp = buildFingerprint(Columns, Rows)
		if not force and fp == lastFingerprint then
			return
		end
		lastFingerprint = fp

		local t = Creator.GetTheme()
		local count = #Rows
		EmptyLbl.Visible = (count == 0)
		if CountLbl then
			CountLbl.Text = tostring(count)
		end

		table.clear(cellStyleMeta)
		for idx = 1, count do
			local row = Rows[idx]
			local entry = ensureRowEntry(idx)
			entry.Frame.Visible = true
			entry.Frame.LayoutOrder = idx
			local rMeta = {}
			cellStyleMeta[idx] = rMeta
			for cIdx, col in ipairs(Columns) do
				local txt, customCol, isBold, isMono, isBadge, isDot = extractCell(row, col)
				local cell = entry.Cells[cIdx]
				cell.Label.Text = txt
				cell.BadgeLabel.Text = txt
				if isDot and not isBadge then
					local align = cell.Align
					if align == Enum.TextXAlignment.Right then
						local tw = math.max(12, math.ceil(#txt * 6.5))
						cell.Dot.AnchorPoint = Vector2.new(1, 0.5)
						cell.Dot.Position = UDim2.new(1, -(tw + 5), 0.5, 0)
						cell.Label.Position = UDim2.fromOffset(0, 0)
						cell.Label.Size = UDim2.fromScale(1, 1)
					else
						cell.Dot.AnchorPoint = Vector2.new(0, 0.5)
						cell.Dot.Position = UDim2.new(0, 0, 0.5, 0)
						cell.Label.Position = UDim2.fromOffset(12, 0)
						cell.Label.Size = UDim2.new(1, -12, 1, 0)
					end
				else
					cell.Label.Position = UDim2.fromOffset(0, 0)
					cell.Label.Size = UDim2.fromScale(1, 1)
				end

				if isMono then
					cell.Label.FontFace = Creator.Mono(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				else
					cell.Label.FontFace = Creator.Font(isBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular)
				end
				rMeta[cIdx] = { color = customCol, bold = isBold, badge = isBadge, dot = isDot }
			end
			paintRowEntry(entry, idx, t)
		end

		for idx = count + 1, #rowPool do
			if rowPool[idx] and rowPool[idx].Frame then
				rowPool[idx].Frame.Visible = false
			end
		end

		local naturalH = ((count == 0) and 42 or (count * RowHeight)) + 7
		local needScroll = (MaxHeight > 0 and naturalH > MaxHeight)
		BodyScroll.Size = UDim2.new(1, 0, 0, needScroll and MaxHeight or naturalH)
		BodyScroll.ScrollingEnabled = needScroll
		BodyScroll.ScrollBarThickness = needScroll and 3 or 0
	end

	Creator.Watch(TableShell, function(t)
		paintShell(t)
		paintAllHeaders(t, false)
		for idx = 1, #Rows do
			local entry = rowPool[idx]
			if entry and entry.Frame and entry.Frame.Visible then
				paintRowEntry(entry, idx, t)
			end
		end
	end)

	local TableObj = {
		Type = "Table",
		Frame = RootFrame,
		Columns = Columns,
		Rows = Rows,
	}

	rebuildDisplayRows = function()
		local col = findColumn(sortColKey)
		if col and col.Sortable then
			if sortDir == nil then
				sortDir = inferDefaultDir(col, RawRows)
			end
			Rows = sortRows(RawRows, col, sortDir)
		else
			sortColKey = nil
			sortDir = nil
			Rows = sortRows(RawRows, nil, nil)
		end
		TableObj.Rows = Rows
	end

	function TableObj:Sort(colKey, direction)
		if colKey == nil then
			sortColKey = nil
			sortDir = nil
		else
			local col = findColumn(colKey)
			if not col or not col.Sortable then
				return
			end
			sortColKey = col.Key
			sortDir = normalizeSortDir(direction) or inferDefaultDir(col, RawRows)
		end
		paintAllHeaders(Creator.GetTheme(), true)
		rebuildDisplayRows()
		renderRows(true)
		BodyScroll.CanvasPosition = Vector2.new(0, 0)
		if OnSortCallback then
			pcall(OnSortCallback, sortColKey, sortDir)
		end
	end

	function TableObj:ClearSort()
		TableObj:Sort(nil, nil)
	end

	function TableObj:GetSort()
		return sortColKey, sortDir
	end

	function TableObj:SetColumns(newCols)
		Columns = normalizeColumns(newCols, DefaultSortable)
		TableObj.Columns = Columns
		if sortColKey ~= nil then
			local col = findColumn(sortColKey)
			if not col or not col.Sortable then
				sortColKey = nil
				sortDir = nil
			end
		end
		for _, entry in ipairs(rowPool) do
			if entry and entry.Frame then
				entry.Frame:Destroy()
			end
		end
		table.clear(rowPool)
		buildHeaderCells()
		rebuildDisplayRows()
		renderRows(true)
	end

	function TableObj:SetRows(newRows)
		RawRows = {}
		if type(newRows) == "table" then
			local limit = (MaxRows > 0) and math.min(#newRows, MaxRows) or #newRows
			for i = 1, limit do
				RawRows[i] = newRows[i]
			end
		end
		rebuildDisplayRows()
		paintAllHeaders(Creator.GetTheme(), false)
		renderRows(false)
	end

	function TableObj:AddRow(row, prepend)
		if type(row) ~= "table" then
			return
		end
		if prepend then
			table.insert(RawRows, 1, row)
			if MaxRows > 0 and #RawRows > MaxRows then
				table.remove(RawRows)
			end
		else
			table.insert(RawRows, row)
			if MaxRows > 0 and #RawRows > MaxRows then
				table.remove(RawRows, 1)
			end
		end
		rebuildDisplayRows()
		renderRows(true)
	end

	function TableObj:Clear()
		table.clear(RawRows)
		table.clear(Rows)
		TableObj.Rows = Rows
		renderRows(true)
	end

	function TableObj:SetEmptyText(text)
		EmptyText = tostring(text or "No data yet")
		EmptyLbl.Text = EmptyText
	end

	function TableObj:SetTitle(text)
		if HeaderTitleLbl then
			HeaderTitleLbl.Text = tostring(text or "")
		end
	end

	function TableObj:Destroy()
		if RootFrame then
			RootFrame:Destroy()
		end
		if Idx and Library and Library.Options then
			Library.Options[Idx] = nil
		end
	end

	Creator.AttachOrderMethods(TableObj, RootFrame)

	paintShell(Creator.GetTheme())
	buildHeaderCells()
	TableObj:SetRows(Config.Rows or {})

	if Idx and Library and Library.Options then
		Library.Options[Idx] = TableObj
	end

	return TableObj
end

return Element

end,[35]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(35)
-- Tactile squash-and-stretch spring Toggle (Script Creator feel) with hover anticipation,
-- Section Accent inheritance, and instant snap during SaveManager config loads.

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Motion = require(Root.Motion)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Toggle"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Toggle - Missing Title")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Toggle = {
		Value = Config.Default == true,
		Callback = Config.Callback or function() end,
		Type = "Toggle",
	}

	local ToggleFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -(ToggleFrame.InSection and 88 or 78), 0, 0)

	Toggle.Frame = ToggleFrame.Frame
	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor
	Creator.AttachOrderMethods(Toggle, ToggleFrame.Frame)

	local TrackStroke = Creator.Stroke("Strong", 0.3, 1, "inner")

	local Knob = New("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 3, 0.5, 0),
		ZIndex = 6,
		ThemeTag = { BackgroundColor3 = "ToggleSlider" },
	}, {
		Creator.Round(),
	})

	local Track = New("Frame", {
		Name = "Track",
		Size = UDim2.fromOffset(42, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, ToggleFrame.InSection and -16 or -12, 0.5, 0),
		ZIndex = 5,
		Parent = ToggleFrame.Frame,
		ThemeTag = { BackgroundColor3 = "Hover" },
	}, {
		Creator.Round(),
		TrackStroke,
		Knob,
	})

	local hovering = false
	local toggleToken = 0

	local function resolveOnPalette(t)
		t = t or Creator.GetTheme()
		if SectionAccent then
			return Creator.SolidTone(SectionAccent, false)
		end
		return Creator.SolidTone(t.Accent, true)
	end

	local function applyColors(instant)
		local on = Toggle.Value
		if on then
			local trackCol, knobCol = resolveOnPalette()
			Creator.Paint(Track, "BackgroundColor3", trackCol, 6.8, instant)
			Creator.Paint(TrackStroke, "Color", trackCol, 6.8, instant)
			Creator.Paint(Knob, "BackgroundColor3", knobCol, 6.8, instant)
		else
			Creator.Paint(Track, "BackgroundColor3", "Hover", 6.8, instant)
			Creator.Paint(TrackStroke, "Color", "Strong", 6.8, instant)
			Creator.Paint(Knob, "BackgroundColor3", "ToggleSlider", 6.8, instant)
		end
	end

	Creator.Watch(Track, function()
		if Toggle.Value then
			local trackCol, knobCol = resolveOnPalette()
			Motion.spring(Track, { BackgroundColor3 = trackCol }, Motion.Preset.Theme)
			Motion.spring(TrackStroke, { Color = trackCol }, Motion.Preset.Theme)
			Motion.spring(Knob, { BackgroundColor3 = knobCol }, Motion.Preset.Theme)
		end
	end)

	local function restKnobPos(on, w)
		w = w or 16
		return on and UDim2.new(1, -(w + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
	end

	local function animateState(instant)
		toggleToken += 1
		local myToken = toggleToken
		local on = Toggle.Value
		applyColors(instant)

		local targetW = hovering and 19 or 16
		if instant or Library._LoadingConfig or Creator.IsReducedMotion() then
			Motion.set(Knob, {
				Size = UDim2.fromOffset(targetW, 16),
				Position = restKnobPos(on, targetW),
			})
			return
		end

		-- Script Creator squash-and-stretch travel + bouncy landing!
		local stretchPos = on and UDim2.new(1, -25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		Motion.spring(Knob, { Position = stretchPos }, 7.5, 0.82)
		Motion.spring(Knob, { Size = UDim2.fromOffset(22, 14) }, 12.5, 1, function()
			if myToken ~= toggleToken or not Knob.Parent then
				return
			end
			local endW = hovering and 19 or 16
			Motion.spring(Knob, { Size = UDim2.fromOffset(endW, 16) }, 6.2, 0.62)
			Motion.spring(Knob, { Position = restKnobPos(Toggle.Value, endW) }, 6.5, 0.72)
		end)
	end

	ToggleFrame.Frame.MouseEnter:Connect(function()
		if not Creator.CanHover() then
			return
		end
		hovering = true
		local w = 19
		Motion.spring(Knob, {
			Size = UDim2.fromOffset(w, 16),
			Position = restKnobPos(Toggle.Value, w),
		}, 7.5, 0.78)
	end)

	ToggleFrame.Frame.MouseLeave:Connect(function()
		hovering = false
		Motion.spring(Knob, {
			Size = UDim2.fromOffset(16, 16),
			Position = restKnobPos(Toggle.Value, 16),
		}, 6.5, 0.82)
	end)

	function Toggle:OnChanged(Func)
		Toggle.Changed = Func
		Func(Toggle.Value)
	end

	function Toggle:SetValue(Value, Instant)
		Value = not not Value
		local changed = (Toggle.Value ~= Value)
		Toggle.Value = Value
		animateState(Instant or (not changed))
		Library:SafeCallback(Toggle.Callback, Toggle.Value)
		Library:SafeCallback(Toggle.Changed, Toggle.Value)
	end

	function Toggle:Destroy()
		toggleToken += 1
		ToggleFrame:Destroy()
		Library.Options[Idx] = nil
	end

	ToggleFrame.Frame.Activated:Connect(function()
		if Creator.ConsumeLongPress(ToggleFrame.Frame) then
			return
		end
		Toggle:SetValue(not Toggle.Value)
	end)

	animateState(true)
	Library:SafeCallback(Toggle.Callback, Toggle.Value)
	Library:SafeCallback(Toggle.Changed, Toggle.Value)

	Library.Options[Idx] = Toggle
	return Toggle
end

return Element

end,[36]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(36)
-- Verified MIT-licensed Lucide icon atlas embedded directly for instant zero-HTTP rendering,
-- with transparent fallback to remote icon packs (lucide, solar, craft, geist, sfsymbols, gravity).

local cloneref = (cloneref or clonereference or function(instance)
	return instance
end)

local HttpService = cloneref(game:GetService("HttpService"))
local ContentProvider = cloneref(game:GetService("ContentProvider"))

local function HttpGet(url)
	if writefile and game.HttpGet then
		local ok, res = pcall(game.HttpGet, game, url)
		if ok then
			return res
		end
	end
	local ok, res = pcall(HttpService.GetAsync, HttpService, url)
	return ok and res or nil
end

-- Pre-verified MIT Lucide asset IDs (Fluent / Script Creator atlas). Zero tofu boxes, instant load.
local BUILTIN_LUCIDE = {
	activity = "10709752035",
	["alert-circle"] = "10709752996",
	["alert-triangle"] = "10709753149",
	["arrow-down"] = "10709767827",
	["arrow-left"] = "10709768114",
	["arrow-right"] = "10709768347",
	["arrow-up"] = "10709768939",
	["arrow-up-right"] = "10709768787",
	["at-sign"] = "10709769286",
	bell = "10709775704",
	binary = "10709776050",
	bookmark = "10709782154",
	bot = "10709782230",
	box = "10709782497",
	boxes = "10709782582",
	bug = "10709782845",
	camera = "10709789686",
	check = "10709790644",
	["check-circle"] = "10709790387",
	["check-circle-2"] = "10709790298",
	["chevron-down"] = "10709790948",
	["chevron-left"] = "10709791281",
	["chevron-right"] = "10709791437",
	["chevron-up"] = "10709791523",
	["chevrons-up"] = "10709797622",
	circle = "10709798174",
	["circle-dot"] = "10709797837",
	clipboard = "10709799288",
	["clipboard-list"] = "10709798792",
	clock = "10709805144",
	cloud = "10709806740",
	code = "10709810463",
	["code-2"] = "10709807111",
	command = "10709811365",
	compass = "10709811445",
	component = "10709811595",
	copy = "10709812159",
	["corner-down-left"] = "10709812396",
	["corner-down-right"] = "10709812485",
	cpu = "10709813383",
	crosshair = "10709818534",
	crown = "10709818626",
	database = "10709818996",
	download = "10723344270",
	edit = "10734883598",
	["edit-2"] = "10723344885",
	["edit-3"] = "10723345088",
	eraser = "10723346158",
	expand = "10723346553",
	["external-link"] = "10723346684",
	eye = "10723346959",
	["eye-off"] = "10723346871",
	file = "10723374641",
	["file-code"] = "10723356507",
	["file-plus"] = "10723365877",
	["file-search"] = "10723366550",
	["file-text"] = "10723367380",
	filter = "10723375128",
	flag = "10723375890",
	flame = "10723376114",
	["flask-conical"] = "10734883986",
	folder = "10723387563",
	["folder-open"] = "10723386277",
	["folder-tree"] = "10723387085",
	["function-square"] = "10723395041",
	["gamepad-2"] = "10723395215",
	gem = "10723396000",
	["git-branch"] = "10723396676",
	["git-commit"] = "10723396812",
	globe = "10723404337",
	hammer = "10723405360",
	hand = "10723405649",
	["hard-drive"] = "10723405749",
	hash = "10723405975",
	["help-circle"] = "10723406988",
	history = "10723407335",
	home = "10723407389",
	image = "10723415040",
	info = "10723415903",
	key = "10723416652",
	keyboard = "10723416765",
	layers = "10723424505",
	["layout-dashboard"] = "10723424646",
	["layout-grid"] = "10723424838",
	["layout-list"] = "10723424963",
	["layout-template"] = "10723425187",
	leaf = "10723425539",
	link = "10723426722",
	list = "10723433811",
	["list-checks"] = "10734884548",
	loader = "10723434070",
	["loader-2"] = "10723433935",
	locate = "10723434557",
	lock = "10723434711",
	["log-in"] = "10723434830",
	["log-out"] = "10723434906",
	["map-pin"] = "10734886004",
	maximize = "10734886735",
	["maximize-2"] = "10734886496",
	["message-square"] = "10734888228",
	minimize = "10734895698",
	["minimize-2"] = "10734895530",
	minus = "10734896206",
	monitor = "10734896881",
	moon = "10734897102",
	["more-horizontal"] = "10734897250",
	["more-vertical"] = "10734897387",
	["mouse-pointer"] = "10734898476",
	["mouse-pointer-2"] = "10734898194",
	["mouse-pointer-click"] = "10734898355",
	move = "10734900011",
	navigation = "10734906744",
	network = "10734906975",
	package = "10734909540",
	palette = "10734910430",
	["panel-left"] = "10734954301",
	["panel-left-close"] = "10734953715",
	["panel-left-open"] = "10734954000",
	["panel-right"] = "10734954000",
	paperclip = "10734910927",
	pause = "10734919336",
	pencil = "10734919691",
	play = "10734923549",
	plus = "10734924532",
	power = "10734930466",
	puzzle = "10734930886",
	radio = "10734931596",
	redo = "10734932822",
	["refresh-ccw"] = "10734933056",
	["refresh-cw"] = "10734933222",
	["repeat"] = "10734933966",
	rocket = "10734934585",
	["rotate-ccw"] = "10734940376",
	["rotate-cw"] = "10734940654",
	ruler = "10734941018",
	save = "10734941499",
	scan = "10734942565",
	["scan-line"] = "10734942351",
	scroll = "10734943448",
	search = "10734943674",
	send = "10734943902",
	server = "10734949856",
	settings = "10734950309",
	["settings-2"] = "10734950020",
	share = "10734950813",
	["share-2"] = "10734950553",
	shield = "10734951847",
	["shield-check"] = "10734951367",
	shuffle = "10734953451",
	sidebar = "10734954301",
	["sidebar-close"] = "10734953715",
	["sidebar-open"] = "10734954000",
	sliders = "10734963400",
	["sliders-horizontal"] = "10734963191",
	snowflake = "10734964600",
	sparkles = "10747376349",
	sprout = "10734965572",
	square = "10734965702",
	star = "10734966248",
	["stop-circle"] = "10734972621",
	sun = "10734974297",
	sword = "10734975486",
	swords = "10734975692",
	table = "10734976230",
	tag = "10734976528",
	target = "10734977012",
	terminal = "10734982144",
	["terminal-square"] = "10734981995",
	["text-cursor-input"] = "10734982297",
	["thumbs-up"] = "10734983629",
	timer = "10734984606",
	["toggle-left"] = "10734984834",
	trash = "10747362393",
	["trash-2"] = "10747362241",
	trees = "10747363016",
	type = "10747364761",
	undo = "10747365484",
	["undo-2"] = "10747365359",
	unlock = "10747366027",
	upload = "10747366434",
	user = "10747373176",
	users = "10747373426",
	view = "10747375132",
	wand = "10747376565",
	["wand-2"] = "10747376349",
	wifi = "10747382504",
	wrench = "10747383470",
	x = "10747384394",
	["x-circle"] = "10747383819",
	zap = "10709805727",
	["zoom-in"] = "10747384552",
	-- Convenient semantic aliases so common script icons never return blank
	backpack = "10709769841",
	["check-check"] = "10734884548",
	["arrow-down-wide-narrow"] = "10723375128",
	["trash-bin"] = "10747362241",
}

local IconModule = {
	IconsType = "lucide",
	New = nil,
	IconThemeTag = nil,
	Builtin = BUILTIN_LUCIDE,
	IconURLs = {
		lucide = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua",
		solar = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/solar/dist/Icons.lua",
		craft = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/craft/dist/Icons.lua",
		geist = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/geist/dist/Icons.lua",
		sfsymbols = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/sfsymbols/dist/Icons.lua",
		gravity = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/gravity/dist/Icons.lua",
	},
	Icons = {},
	_FailedPacks = {},
}

function IconModule.GetIconPack(packName)
	if IconModule._FailedPacks[packName] then
		return nil
	end
	if not IconModule.Icons[packName] then
		local url = IconModule.IconURLs[packName]
		if url then
			local src = HttpGet(url)
			if src and #src > 0 then
				local ok, pack = pcall(function()
					return loadstring(src)()
				end)
				if ok and type(pack) == "table" then
					IconModule.Icons[packName] = pack
				else
					IconModule._FailedPacks[packName] = true
				end
			else
				IconModule._FailedPacks[packName] = true
			end
		end
	end
	return IconModule.Icons[packName]
end

local function parseIconString(iconString)
	if type(iconString) == "string" then
		local splitIndex = iconString:find(":")
		if splitIndex then
			local iconType = iconString:sub(1, splitIndex - 1)
			local iconName = iconString:sub(splitIndex + 1)
			return iconType, iconName
		end
	end
	return nil, iconString
end

function IconModule.AddIcons(packName, iconsData)
	if type(packName) ~= "string" or type(iconsData) ~= "table" then
		error("AddIcons: packName must be string, iconsData must be table")
	end

	if not IconModule.Icons[packName] then
		IconModule.Icons[packName] = { Icons = {}, Spritesheets = {} }
	end

	for iconName, iconValue in pairs(iconsData) do
		if type(iconValue) == "number" or (type(iconValue) == "string" and iconValue:match("^rbxassetid://")) then
			local imageId = type(iconValue) == "number" and ("rbxassetid://" .. tostring(iconValue)) or iconValue
			IconModule.Icons[packName].Icons[iconName] = {
				Image = imageId,
				ImageRectSize = Vector2.new(0, 0),
				ImageRectPosition = Vector2.new(0, 0),
				Parts = nil,
			}
			IconModule.Icons[packName].Spritesheets[imageId] = imageId
		elseif type(iconValue) == "table" and iconValue.Image and iconValue.ImageRectSize and iconValue.ImageRectPosition then
			local imageId = type(iconValue.Image) == "number" and ("rbxassetid://" .. tostring(iconValue.Image)) or iconValue.Image
			IconModule.Icons[packName].Icons[iconName] = {
				Image = imageId,
				ImageRectSize = iconValue.ImageRectSize,
				ImageRectPosition = iconValue.ImageRectPosition,
				Parts = iconValue.Parts,
			}
			IconModule.Icons[packName].Spritesheets[imageId] = imageId
		end
	end
end

function IconModule.SetIconsType(iconType)
	IconModule.IconsType = iconType
end

function IconModule.Init(New, IconThemeTag)
	IconModule.New = New
	IconModule.IconThemeTag = IconThemeTag
	return IconModule
end

function IconModule.Icon(Icon, Type, DefaultFormat)
	DefaultFormat = DefaultFormat ~= false

	if type(Icon) == "table" then
		return Icon
	end
	if type(Icon) == "number" then
		Icon = "rbxassetid://" .. tostring(Icon)
	end
	if type(Icon) ~= "string" or Icon == "" then
		return nil
	end

	-- Direct asset paths
	if
		string.find(Icon, "rbxassetid://")
		or string.find(Icon, "rbxasset://")
		or string.find(Icon, "rbxthumb://")
		or string.find(Icon, "http://")
		or string.find(Icon, "https://")
	then
		return DefaultFormat
				and { Icon, { ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero } }
			or Icon
	end

	local iconType, iconName = parseIconString(Icon)
	local targetType = iconType or Type or IconModule.IconsType
	local targetName = iconName

	-- Fast zero-network hit in embedded verified Lucide atlas
	if targetType == "lucide" or (not iconType and BUILTIN_LUCIDE[targetName]) then
		local id = BUILTIN_LUCIDE[targetName]
		if id then
			local asset = "rbxassetid://" .. id
			return DefaultFormat
					and { asset, { ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero } }
				or asset
		end
	end

	-- Fallback to registered/remote icon packs
	local iconSet = IconModule.GetIconPack(targetType)
	if iconSet and iconSet.Icons and iconSet.Icons[targetName] then
		return {
			iconSet.Spritesheets[tostring(iconSet.Icons[targetName].Image)],
			iconSet.Icons[targetName],
		}
	elseif iconSet and type(iconSet[targetName]) == "string" and (string.find(iconSet[targetName], "rbxassetid://") or string.find(iconSet[targetName], "rbxasset://")) then
		return DefaultFormat
				and { iconSet[targetName], { ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero } }
			or iconSet[targetName]
	end

	-- Final fallback to built-in alias if a prefixed pack (e.g. gravity:trash-bin) failed offline
	if BUILTIN_LUCIDE[targetName] then
		local asset = "rbxassetid://" .. BUILTIN_LUCIDE[targetName]
		return DefaultFormat
				and { asset, { ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero } }
			or asset
	end

	return nil
end

function IconModule.GetIcon(Icon, Type)
	return IconModule.Icon(Icon, Type, false)
end

function IconModule.Icon2(Icon, Type)
	return IconModule.Icon(Icon, Type, true)
end

function IconModule.Apply(imageLabel, iconName, iconType)
	if not imageLabel then
		return false
	end
	local iconData = iconName and IconModule.Icon2(iconName, iconType) or nil
	if not iconData then
		imageLabel.Image = ""
		return false
	end
	if type(iconData) == "string" then
		imageLabel.Image = iconData
		imageLabel.ImageRectSize = Vector2.zero
		imageLabel.ImageRectOffset = Vector2.zero
	else
		imageLabel.Image = iconData[1] or ""
		local meta = iconData[2]
		imageLabel.ImageRectSize = (meta and meta.ImageRectSize) or Vector2.zero
		imageLabel.ImageRectOffset = (meta and meta.ImageRectPosition) or Vector2.zero
	end
	return imageLabel.Image ~= ""
end

function IconModule.Image(IconConfig)
	local Icon = {
		Icon = IconConfig.Icon or nil,
		Type = IconConfig.Type,
		Colors = IconConfig.Colors or { (IconModule.IconThemeTag or Color3.new(1, 1, 1)), Color3.new(1, 1, 1) },
		Size = IconConfig.Size or UDim2.fromOffset(16, 16),
		IconFrame = nil,
	}

	local Colors = {}
	for i, color in next, Icon.Colors do
		Colors[i] = {
			ThemeTag = typeof(color) == "string" and color or nil,
			Color = typeof(color) == "Color3" and color or nil,
		}
	end

	local IconLabel = Icon.Icon and IconModule.Icon2(Icon.Icon, Icon.Type) or nil
	local isString = type(IconLabel) == "string"

	local ImageVal = ""
	local ImageRectSizeVal = Vector2.zero
	local ImageRectOffsetVal = Vector2.zero

	if IconLabel then
		if isString then
			ImageVal = IconLabel
		else
			ImageVal = IconLabel[1] or ""
			if IconLabel[2] then
				ImageRectSizeVal = IconLabel[2].ImageRectSize or Vector2.zero
				ImageRectOffsetVal = IconLabel[2].ImageRectPosition or Vector2.zero
			end
		end
	end

	if IconModule.New then
		local New = IconModule.New
		local IconFrame = New("ImageLabel", {
			Size = Icon.Size,
			BackgroundTransparency = 1,
			ImageColor3 = Colors[1] and Colors[1].Color or nil,
			ThemeTag = Colors[1] and Colors[1].ThemeTag and {
				ImageColor3 = Colors[1].ThemeTag,
			} or nil,
			Image = ImageVal,
			ImageRectSize = ImageRectSizeVal,
			ImageRectOffset = ImageRectOffsetVal,
		})

		if not isString and IconLabel and IconLabel[2] and IconLabel[2].Parts then
			for idx, part in next, IconLabel[2].Parts do
				local IconPartLabel = IconModule.Icon(part, Icon.Type)
				if IconPartLabel then
					New("ImageLabel", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						ImageColor3 = Colors[1 + idx] and Colors[1 + idx].Color or nil,
						ThemeTag = Colors[1 + idx] and Colors[1 + idx].ThemeTag and {
							ImageColor3 = Colors[1 + idx].ThemeTag,
						} or nil,
						Image = IconPartLabel[1],
						ImageRectSize = IconPartLabel[2] and IconPartLabel[2].ImageRectSize or Vector2.zero,
						ImageRectOffset = IconPartLabel[2] and IconPartLabel[2].ImageRectPosition or Vector2.zero,
						Parent = IconFrame,
					})
				end
			end
		end

		Icon.IconFrame = IconFrame
	else
		local IconFrame = Instance.new("ImageLabel")
		IconFrame.Size = Icon.Size
		IconFrame.BackgroundTransparency = 1
		if Colors[1] and Colors[1].Color then
			IconFrame.ImageColor3 = Colors[1].Color
		end
		IconFrame.Image = ImageVal
		IconFrame.ImageRectSize = ImageRectSizeVal
		IconFrame.ImageRectOffset = ImageRectOffsetVal
		Icon.IconFrame = IconFrame
	end

	return Icon
end

function IconModule.Verify()
	local images, seen, failed = {}, {}, {}
	for _, id in next, BUILTIN_LUCIDE do
		local asset = "rbxassetid://" .. id
		if not seen[asset] then
			seen[asset] = true
			table.insert(images, asset)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(images, function(id, status)
			if status ~= Enum.AssetFetchStatus.Success then
				table.insert(failed, id)
			end
		end)
	end)
	return failed
end

return IconModule

end,[37]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(37)
-- Analytical damped spring engine, auto-sleeping frame loops, and anti-blur temporary CanvasGroup fades.
-- Zero TweenService. Single shared RenderStepped loop that disconnects completely when all springs rest.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local _getThreadId = typeof(getthreadidentity) == "function" and getthreadidentity or nil
local _setThreadId = typeof(setthreadidentity) == "function" and setthreadidentity or nil
local _execIdentity = (function()
	if _getThreadId then
		local ok, id = pcall(_getThreadId)
		if ok and type(id) == "number" and id >= 2 then
			return id
		end
	end
	return 8
end)()

local function restoreIdentity()
	if _setThreadId then
		pcall(_setThreadId, _execIdentity)
	end
end

local MAX_DT = 1 / 15

local Motion = {
	reduced = false,
}

Motion.Preset = {
	Snappy = { speed = 7.2, damping = 0.86 }, -- hover, press, toggles, pills
	Smooth = { speed = 5.2, damping = 1.0 }, -- layout sizes, expanders, sidebar, drawers (never overshoots)
	Bouncy = { speed = 5.6, damping = 0.72 }, -- tactile knobs, popovers, icon flips
	Window = { speed = 4.2, damping = 0.86 }, -- window open, morph to pill, restore
	Theme = { speed = 3.8, damping = 1.0 }, -- animated theme transitions
	Chase = { speed = 3.2, damping = 1.0 }, -- smooth scrolling / chase
}

-- Direct shorthand aliases for compatibility with Creator.Tween(..., Creator.Motion.Fast / Smooth / etc.)
Motion.Fast = { speed = 8.4, damping = 1.0 }
Motion.Smooth = Motion.Preset.Smooth
Motion.Snappy = Motion.Preset.Snappy
Motion.Spring = Motion.Preset.Bouncy
Motion.Entrance = { speed = 5.0, damping = 0.90 }
Motion.Exit = { speed = 7.8, damping = 1.0 }

local TYPES = {
	number = {
		function(v)
			return { v }
		end,
		function(n)
			return n[1]
		end,
		0.0015,
	},
	UDim2 = {
		function(v)
			return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
		end,
		function(n)
			return UDim2.new(n[1], math.round(n[2]), n[3], math.round(n[4]))
		end,
		0.015,
	},
	UDim = {
		function(v)
			return { v.Scale, v.Offset }
		end,
		function(n)
			return UDim.new(n[1], math.round(n[2]))
		end,
		0.015,
	},
	Vector2 = {
		function(v)
			return { v.X, v.Y }
		end,
		function(n)
			return Vector2.new(n[1], n[2])
		end,
		0.004,
	},
	Color3 = {
		function(v)
			return { v.R, v.G, v.B }
		end,
		function(n)
			return Color3.new(math.clamp(n[1], 0, 1), math.clamp(n[2], 0, 1), math.clamp(n[3], 0, 1))
		end,
		0.0025,
	},
}

local springs = {} -- [instance] = { [property] = spring }
local loops = {} -- [key] = { instance = Instance?, callback = fn }
local connection = nil

local function isReduced()
	if Motion.reduced then
		return true
	end
	local ok, flag = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and flag == true
end
Motion.isReduced = isReduced

local TWO_PI = 2 * math.pi

local function getProp(inst, prop)
	return inst[prop]
end

local function setProp(inst, prop, val)
	inst[prop] = val
end

-- Reusable scratch buffers so step(dt) does ZERO table or closure allocations per frame!
local instBuf = {}
local propBuf = {}
local loopKeyBuf = {}
local loopEntryBuf = {}

-- Closed-form analytical solution of a damped harmonic oscillator.
-- 30 FPS and 240 FPS land on the exact same trajectory and no stiffness can blow up.
-- Hoists exp/cos/sin outside the component loop (3x-4x faster for Color3 and UDim2 springs!).
local function advance(spring, dt)
	local w = spring.w
	local z = spring.damping
	local mode = spring.mode
	local now = spring.now
	local vel = spring.velocity
	local goal = spring.goal
	local rest = spring.rest
	local invW = spring.invW
	local settled = true

	if mode == 0 then
		local wd = spring.wd
		local invWd = spring.invWd
		local decay = math.exp(-z * w * dt)
		local c = math.cos(wd * dt)
		local s = math.sin(wd * dt)
		local zw = z * w
		local ww = w * w
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local nextD = decay * (d * c + ((v + zw * d) * invWd) * s)
			local nextV = decay * (v * c - ((zw * v + ww * d) * invWd) * s)
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	elseif mode == 1 then
		local decay = math.exp(-w * dt)
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local b = v + w * d
			local nextD = decay * (d + b * dt)
			local nextV = decay * (v - w * b * dt)
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	else
		local r1 = spring.r1
		local r2 = spring.r2
		local invR21 = spring.invR21
		local e1 = math.exp(r1 * dt)
		local e2 = math.exp(r2 * dt)
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local b = (v - r1 * d) * invR21
			local a = d - b
			local nextD = a * e1 + b * e2
			local nextV = a * r1 * e1 + b * r2 * e2
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	end

	return settled
end

local function finishGroup(spring)
	local group = spring.group
	if group then
		group.left -= 1
		if group.left == 0 and not group.replaced and group.done then
			task.spawn(group.done)
		end
	end
end

local function disconnectIfIdle()
	if connection and next(springs) == nil and next(loops) == nil then
		connection:Disconnect()
		connection = nil
	end
end

local function step(dt)
	dt = math.min(dt, MAX_DT)

	-- Snapshot keys into reusable scratch buffers (zero per-frame GC allocations)
	local instCount = 0
	for inst in next, springs do
		instCount += 1
		instBuf[instCount] = inst
	end

	if instCount > 0 then
		restoreIdentity()
	end

	for i = 1, instCount do
		local instance = instBuf[i]
		instBuf[i] = nil
		local props = springs[instance]
		if props then
			local deadInstance = false
			if typeof(instance) == "Instance" then
				local okP, par = pcall(getProp, instance, "Parent")
				deadInstance = (not okP) or (par == nil)
			end
			if deadInstance and not props._allowOrphan then
				springs[instance] = nil
			else
				local propCount = 0
				for prop in next, props do
					if prop ~= "_allowOrphan" then
						propCount += 1
						propBuf[propCount] = prop
					end
				end
				for j = 1, propCount do
					local property = propBuf[j]
					propBuf[j] = nil
					local spring = props[property]
					if spring then
						if advance(spring, dt) then
							props[property] = nil
							pcall(setProp, instance, property, spring.target)
							finishGroup(spring)
						else
							pcall(setProp, instance, property, spring.build(spring.now))
						end
					end
				end
				local hasAny = false
				for k in next, props do
					if k ~= "_allowOrphan" then
						hasAny = true
						break
					end
				end
				if not hasAny then
					springs[instance] = nil
				end
			end
		end
	end

	local loopCount = 0
	for key, entry in next, loops do
		loopCount += 1
		loopKeyBuf[loopCount] = key
		loopEntryBuf[loopCount] = entry
	end
	if loopCount > 0 then
		local nowClock = os.clock()
		for i = 1, loopCount do
			local key = loopKeyBuf[i]
			local entry = loopEntryBuf[i]
			loopKeyBuf[i] = nil
			loopEntryBuf[i] = nil
			if loops[key] == entry then
				if entry.instance and entry.instance.Parent == nil then
					loops[key] = nil
				else
					local ok = pcall(entry.callback, dt, nowClock)
					if not ok then
						loops[key] = nil
					end
				end
			end
		end
	end

	disconnectIfIdle()
end

local function ensureRunning()
	if not connection then
		local sig = RunService:IsClient() and RunService.RenderStepped or RunService.Heartbeat
		connection = sig:Connect(step)
	end
end

local function replace(instance, property)
	local props = springs[instance]
	local existing = props and props[property]
	if existing then
		if existing.group then
			existing.group.replaced = true
		end
		props[property] = nil
		local hasAny = false
		for k in next, props do
			if k ~= "_allowOrphan" then
				hasAny = true
				break
			end
		end
		if not hasAny then
			springs[instance] = nil
		end
	end
	return existing
end

-- Immediately sets properties and cancels any running spring on them.
function Motion.set(instance, goals)
	if not instance then
		return
	end
	restoreIdentity()
	for property, value in next, goals do
		replace(instance, property)
		pcall(setProp, instance, property, value)
	end
	disconnectIfIdle()
end

-- Cancels all active springs on an instance without snapping.
function Motion.cancel(instance)
	if not instance then
		return
	end
	local props = springs[instance]
	if props then
		for k, sp in next, props do
			if k ~= "_allowOrphan" and sp.group then
				sp.group.replaced = true
			end
		end
		springs[instance] = nil
	end
	disconnectIfIdle()
end

-- Animates properties on `instance` using an analytical damped spring.
-- Accepts either (instance, goals, speed, damping, done) or (instance, goals, presetTable, done).
function Motion.spring(instance, goals, speedOrPreset, dampingOrDone, maybeDone)
	if not instance or not goals then
		return
	end
	restoreIdentity()

	local speed, damping, done
	if type(speedOrPreset) == "table" then
		speed = speedOrPreset.speed or 5.2
		damping = speedOrPreset.damping or 1.0
		done = dampingOrDone
	else
		speed = speedOrPreset or 5.2
		damping = dampingOrDone or 1.0
		done = maybeDone
	end

	if isReduced() then
		Motion.set(instance, goals)
		if done then
			task.spawn(done)
		end
		return
	end

	local count = 0
	for _ in next, goals do
		count += 1
	end
	if count == 0 then
		if done then
			task.spawn(done)
		end
		return
	end

	local group = { left = count, done = done }
	local startedAny = false
	local w = speed * TWO_PI
	local invW = 1 / w
	local mode = damping < 0.9999 and 0 or (damping < 1.0001 and 1 or 2)
	local wd = mode == 0 and (w * math.sqrt(1 - damping * damping)) or 0
	local invWd = mode == 0 and (1 / wd) or 0
	local r1, r2, invR21 = 0, 0, 0
	if mode == 2 then
		local r = w * math.sqrt(damping * damping - 1)
		r1, r2 = -damping * w + r, -damping * w - r
		invR21 = 1 / (r2 - r1)
	end

	for property, target in next, goals do
		local kind = TYPES[typeof(target)]
		if kind then
			local previous = replace(instance, property)
			local currentVal
			if previous then
				currentVal = previous.now
			else
				local ok, raw = pcall(getProp, instance, property)
				if ok and typeof(raw) == typeof(target) then
					currentVal = kind[1](raw)
				end
			end

			if currentVal then
				local goalNums = kind[1](target)
				-- Skip waking RenderStepped if already at rest on the target
				local alreadyAtTarget = true
				local vel = previous and previous.velocity or table.create(#currentVal, 0)
				for i = 1, #currentVal do
					if math.abs(currentVal[i] - goalNums[i]) > kind[3] or math.abs(vel[i]) > kind[3] * 10 then
						alreadyAtTarget = false
						break
					end
				end

				if alreadyAtTarget then
					pcall(setProp, instance, property, target)
					group.left -= 1
				else
					local props = springs[instance]
					if not props then
						props = {}
						springs[instance] = props
					end
					props[property] = {
						now = currentVal,
						velocity = vel,
						goal = goalNums,
						target = target,
						build = kind[2],
						rest = kind[3],
						speed = speed,
						damping = damping,
						w = w,
						invW = invW,
						mode = mode,
						wd = wd,
						invWd = invWd,
						r1 = r1,
						r2 = r2,
						invR21 = invR21,
						group = group,
					}
					startedAny = true
				end
			else
				pcall(setProp, instance, property, target)
				group.left -= 1
			end
		else
			pcall(setProp, instance, property, target)
			group.left -= 1
		end
	end

	if startedAny then
		ensureRunning()
	elseif group.left <= 0 and done then
		task.spawn(done)
	end
end

-- Scalar spring value (drives composite paints, sheen gradients, expanders, morphs).
local Value = {}
Value.__index = Value

function Motion.value(initial, presetOrCallback, maybeCallback)
	local preset = Motion.Preset.Smooth
	local initialCb = nil
	if type(presetOrCallback) == "function" then
		initialCb = presetOrCallback
	elseif type(presetOrCallback) == "table" then
		preset = presetOrCallback
		initialCb = maybeCallback
	end

	local self = setmetatable({
		position = initial,
		target = initial,
		_preset = preset,
		_steps = {},
		_rests = {},
		_tied = nil,
	}, Value)

	self._proxy = setmetatable({}, {
		__index = function(_, key)
			if key == "Value" then
				return self.position
			end
			return nil
		end,
		__newindex = function(_, key, val)
			if key == "Value" then
				self.position = val
				for _, fn in ipairs(self._steps) do
					fn(val)
				end
			end
		end,
	})

	if initialCb then
		table.insert(self._steps, initialCb)
	end

	return self
end

function Value:get()
	return self.position
end

function Value:now()
	return self.position
end

function Value:to(goal, speedOrPreset, dampingOrDone, maybeDone)
	self.target = goal
	local speed, damping, done
	if type(speedOrPreset) == "table" then
		speed, damping, done = speedOrPreset.speed, speedOrPreset.damping, dampingOrDone
	elseif type(speedOrPreset) == "number" then
		speed, damping, done = speedOrPreset, dampingOrDone or self._preset.damping, maybeDone
	else
		speed, damping, done = self._preset.speed, self._preset.damping, speedOrPreset
	end

	Motion.spring(self._proxy, { Value = goal }, speed, damping, function()
		if done then
			done()
		end
		for _, fn in ipairs(self._rests) do
			fn()
		end
	end)
	return self
end

function Value:set(goal)
	return self:to(goal)
end

function Value:jump(pos)
	self.target = pos
	Motion.set(self._proxy, { Value = pos })
	for _, fn in ipairs(self._rests) do
		fn()
	end
	return self
end

function Value:stop()
	Motion.cancel(self._proxy)
	self.target = self.position
	return self
end

function Value:onStep(fn)
	table.insert(self._steps, fn)
	fn(self.position)
	return self
end

function Value:onRest(fn)
	table.insert(self._rests, fn)
	return self
end

function Value:tie(instance)
	if instance and typeof(instance) == "Instance" then
		self._tied = instance
		instance.Destroying:Once(function()
			self:stop()
			table.clear(self._steps)
			table.clear(self._rests)
		end)
	end
	return self
end

-- Per-frame loop tied to an instance (auto-stops when instance is destroyed or stop() is called).
function Motion.loop(instance, callback)
	local key = {}
	loops[key] = { instance = instance, callback = callback }
	ensureRunning()
	return function()
		loops[key] = nil
		disconnectIfIdle()
	end
end

-- Native zero-CanvasGroup subtree fades (zero Roblox white-page CanvasGroup VRAM bug,
-- zero text blur even mid-animation, zero reparenting/layout flicker, and 100% interruptible).
local wrapped = {}

local function addOffset(pos, shift)
	return UDim2.new(pos.X.Scale, pos.X.Offset + math.round(shift.X), pos.Y.Scale, pos.Y.Offset + math.round(shift.Y))
end

local function collectTargets(root)
	local entries = {}
	local function scan(inst)
		if inst:IsA("GuiObject") then
			local bg = inst.BackgroundTransparency
			if bg < 0.999 then
				table.insert(entries, { inst, "BackgroundTransparency", bg })
			end
			if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
				local tt = inst.TextTransparency
				if tt < 0.999 then
					table.insert(entries, { inst, "TextTransparency", tt })
				end
				local ts = inst.TextStrokeTransparency
				if ts < 0.999 then
					table.insert(entries, { inst, "TextStrokeTransparency", ts })
				end
			elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
				local it = inst.ImageTransparency
				if it < 0.999 then
					table.insert(entries, { inst, "ImageTransparency", it })
				end
			elseif inst:IsA("ScrollingFrame") then
				local sb = inst.ScrollBarImageTransparency
				if sb < 0.999 then
					table.insert(entries, { inst, "ScrollBarImageTransparency", sb })
				end
			end
		elseif inst:IsA("UIStroke") or inst.ClassName == "UIShadow" then
			local st = inst.Transparency
			if st < 0.999 then
				table.insert(entries, { inst, "Transparency", st })
			end
			return
		else
			return
		end

		for _, child in ipairs(inst:GetChildren()) do
			if child:IsA("GuiObject") then
				if child.Visible then
					scan(child)
				end
			elseif child:IsA("UIStroke") or child.ClassName == "UIShadow" then
				scan(child)
			end
		end
	end
	scan(root)
	return entries
end

local function applyAlpha(entries, alpha)
	local a = math.clamp(alpha, 0, 1)
	for i = 1, #entries do
		local e = entries[i]
		local obj = e[1]
		if obj and obj.Parent then
			obj[e[2]] = 1 - (1 - e[3]) * a
		end
	end
end

local function ensureFade(frame, initialAlpha)
	local rec = wrapped[frame]
	if rec then
		return rec, false
	end
	local entries = collectTargets(frame)
	local spring = Motion.value(initialAlpha, function(v)
		if wrapped[frame] then
			wrapped[frame].alpha = v
			applyAlpha(entries, v)
		end
	end):tie(frame)

	rec = {
		basePos = frame.Position,
		entries = entries,
		alpha = initialAlpha,
		spring = spring,
		token = {},
	}
	wrapped[frame] = rec
	frame.Destroying:Once(function()
		if wrapped[frame] == rec then
			wrapped[frame] = nil
		end
	end)
	return rec, true
end

local function unwrapFade(frame)
	local rec = wrapped[frame]
	if not rec then
		return
	end
	rec.token = nil
	wrapped[frame] = nil
	rec.spring:stop()
	replace(frame, "Position")
	if frame and frame.Parent then
		frame.Position = rec.basePos
	end
	applyAlpha(rec.entries, 1)
end
Motion.unwrap = unwrapFade

-- Captures visible descendants' base transparencies for deterministic single-clock fades.
function Motion.captureFade(root)
	local entries = collectTargets(root)
	return {
		apply = function(alpha)
			applyAlpha(entries, alpha)
		end,
		restore = function()
			applyAlpha(entries, 1)
		end,
	}
end

-- Fades & glides `frame` in from `shift` pixels away natively (zero CanvasGroup white flash or blur).
function Motion.enter(frame, options)
	options = options or {}
	if not frame then
		return
	end
	frame.Visible = true
	if isReduced() or not frame.Parent then
		unwrapFade(frame)
		if options.done then
			task.spawn(options.done)
		end
		return
	end

	local shift = options.shift or Vector2.new(0, 12)
	local rec, fresh = ensureFade(frame, 0)
	local token = {}
	rec.token = token
	rec.spring:stop()
	replace(frame, "Position")

	if fresh then
		applyAlpha(rec.entries, 0)
		frame.Position = addOffset(rec.basePos, shift)
	end

	local function run()
		if rec.token ~= token or wrapped[frame] ~= rec or not frame.Parent then
			return
		end
		local spd = options.speed or 5.0
		Motion.spring(frame, { Position = rec.basePos }, spd, 1)
		rec.spring:to(1, spd, 1, function()
			if rec.token == token and wrapped[frame] == rec then
				unwrapFade(frame)
				if options.done then
					options.done()
				end
			end
		end)
	end

	if options.delay and options.delay > 0 then
		task.delay(options.delay, run)
	else
		run()
	end
end

-- Fades & glides `frame` out cleanly natively, hiding/completing BEFORE restoring base transparencies.
function Motion.leave(frame, options)
	options = options or {}
	if not frame then
		return
	end
	local function complete()
		if options.done then
			options.done()
		elseif frame and frame.Parent then
			frame.Visible = false
		end
	end

	if isReduced() or not frame.Parent then
		unwrapFade(frame)
		complete()
		return
	end

	local shift = options.shift or Vector2.new(0, -8)
	local rec = ensureFade(frame, 1)
	local token = {}
	rec.token = token
	rec.spring:stop()
	replace(frame, "Position")
	local spd = options.speed or 7.2

	Motion.spring(frame, { Position = addOffset(rec.basePos, shift) }, spd, 1)
	rec.spring:to(0, spd, 1, function()
		if rec.token == token and wrapped[frame] == rec then
			rec.token = nil
			wrapped[frame] = nil
			replace(frame, "Position")
			complete()
			if frame and frame.Parent then
				frame.Position = rec.basePos
				applyAlpha(rec.entries, 1)
			end
		end
	end)
end

-- Diagnostic QA gate: must return 0 when all animations are at rest.
function Motion.awake()
	local n = 0
	for _, props in next, springs do
		for k in next, props do
			if k ~= "_allowOrphan" then
				n += 1
			end
		end
	end
	for _ in next, loops do
		n += 1
	end
	return n
end

-- Complete clean teardown on library destroy / re-execution.
function Motion.stopAll()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for frame in next, wrapped do
		pcall(unwrapFade, frame)
	end
	table.clear(wrapped)
	table.clear(springs)
	table.clear(loops)
end

return Motion

end,[38]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(38)
-- Single top overlay layer for popovers, dropdowns, hints/tooltips, modals, and toasts.
-- Handles GuiInset, UIScale coordinate conversion, viewport clamping, Esc/MenuOpened/outside dismiss.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Overlay = {
	Root = nil,
	Scale = 1,
	Stack = {},
	_Conns = {},
	_DismissCallbacks = {},
}

function Overlay.Mount(stageFrame)
	Overlay.Cleanup()
	local layer = Instance.new("Frame")
	layer.Name = "PluentOverlay"
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 200
	layer.Parent = stageFrame
	Overlay.Root = layer

	table.insert(Overlay._Conns, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			Overlay.DismissTop()
		end
	end))

	pcall(function()
		table.insert(Overlay._Conns, GuiService.MenuOpened:Connect(function()
			Overlay.DismissAll()
		end))
	end)

	return layer
end

function Overlay.SetScale(scale)
	Overlay.Scale = math.max(0.25, scale or 1)
end

function Overlay.IsPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

function Overlay.CursorPosition()
	local mouse = UserInputService:GetMouseLocation()
	local rootGui = Overlay.Root and Overlay.Root:FindFirstAncestorOfClass("ScreenGui")
	if rootGui and rootGui.IgnoreGuiInset then
		return Vector2.new(mouse.X, mouse.Y)
	end
	local ok, inset = pcall(GuiService.GetGuiInset, GuiService)
	if ok and inset then
		return Vector2.new(mouse.X - inset.X, mouse.Y - inset.Y)
	end
	return Vector2.new(mouse.X, mouse.Y)
end

function Overlay.LocalPoint(absPoint)
	if not Overlay.Root then
		return Vector2.new(absPoint.X, absPoint.Y)
	end
	return (Vector2.new(absPoint.X, absPoint.Y) - Overlay.Root.AbsolutePosition) / Overlay.Scale
end

function Overlay.Extent(guiObject)
	if not guiObject then
		return Vector2.zero
	end
	return guiObject.AbsoluteSize / Overlay.Scale
end

function Overlay.Area()
	if not Overlay.Root then
		return Vector2.new(1280, 720)
	end
	return Overlay.Root.AbsoluteSize / Overlay.Scale
end

function Overlay.SafeTop()
	local rootGui = Overlay.Root and Overlay.Root:FindFirstAncestorOfClass("ScreenGui")
	if rootGui and not rootGui.IgnoreGuiInset then
		return 8
	end
	local ok, inset = pcall(GuiService.GetGuiInset, GuiService)
	local insetY = (ok and inset and inset.Y) or 44
	return math.max(12, insetY / Overlay.Scale + 6)
end

-- Computes a clamped (x, y, openedAbove) for a popover anchored to `anchor` in overlay local coordinates.
function Overlay.Place(anchor, width, height, align, preferAbove)
	local area = Overlay.Area()
	local topSafe = Overlay.SafeTop()
	local at = Overlay.LocalPoint(anchor.AbsolutePosition)
	local sz = Overlay.Extent(anchor)

	local below = area.Y - (at.Y + sz.Y) - 12
	local above = at.Y - topSafe - 8
	local up
	if preferAbove ~= nil then
		up = preferAbove
	else
		up = below < height and above > below
	end

	local clampedH = math.max(72, math.min(height, up and above or below))
	local x = (align == "right") and (at.X + sz.X - width) or at.X
	x = math.clamp(x, 8, math.max(8, area.X - width - 8))

	local y
	if up then
		y = math.max(topSafe + clampedH, at.Y - 6)
	else
		y = math.min(math.max(topSafe, area.Y - clampedH - 8), at.Y + sz.Y + 6)
	end

	return x, y, up, clampedH
end

function Overlay.Push(closeFn)
	local entry = { close = closeFn }
	table.insert(Overlay.Stack, entry)
	return function()
		local idx = table.find(Overlay.Stack, entry)
		if idx then
			table.remove(Overlay.Stack, idx)
		end
	end
end

function Overlay.DismissTop()
	local top = Overlay.Stack[#Overlay.Stack]
	if top and top.close then
		pcall(top.close)
		return true
	end
	return false
end

function Overlay.DismissAll()
	while #Overlay.Stack > 0 do
		local entry = table.remove(Overlay.Stack)
		if entry and entry.close then
			pcall(entry.close)
		end
	end
	for _, fn in ipairs(Overlay._DismissCallbacks) do
		pcall(fn)
	end
end

function Overlay.OnDismissAll(fn)
	table.insert(Overlay._DismissCallbacks, fn)
	return function()
		local idx = table.find(Overlay._DismissCallbacks, fn)
		if idx then
			table.remove(Overlay._DismissCallbacks, idx)
		end
	end
end

function Overlay.Cleanup()
	Overlay.DismissAll()
	for i = #Overlay._Conns, 1, -1 do
		local c = table.remove(Overlay._Conns, i)
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(Overlay._DismissCallbacks)
	if Overlay.Root and Overlay.Root.Parent then
		pcall(function()
			Overlay.Root:Destroy()
		end)
	end
	Overlay.Root = nil
end

return Overlay

end,[39]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(39)
-- Cohesive tonal theme system (Script Creator + roblox-luau-ui-craft surface ladder).
-- Every theme defines a warm/tinted 5-step surface ladder with verified WCAG >= 4.5:1 text contrast,
-- plus full backward-compatible token mappings for all legacy Pluent/Fluent theme keys.

local hex = Color3.fromHex

local DARK_SEMANTICS = {
	Success = hex("#5CCB8F"),
	Warning = hex("#E6B655"),
	Danger = hex("#F68D81"),
	Info = hex("#74B4F0"),
	Shadow = 0.46,
}

local LIGHT_SEMANTICS = {
	Success = hex("#126B46"),
	Warning = hex("#7F4D00"),
	Danger = hex("#B52B22"),
	Info = hex("#1A5E9E"),
	Shadow = 0.80,
}

local ACCENTS = {
	Theme = nil, -- Follow the active theme's native accent
	Azure = { dark = hex("#6BB2FA"), light = hex("#0E5DBA") },
	Amber = { dark = hex("#F5CD30"), light = hex("#7A5900") },
	Iris = { dark = hex("#A98BF0"), light = hex("#5546C6") },
	Glacier = { dark = hex("#5ECADF"), light = hex("#0A6577") },
	Emerald = { dark = hex("#5CCB8F"), light = hex("#126B46") },
	Orange = { dark = hex("#EF9450"), light = hex("#9A490D") },
	Coral = { dark = hex("#F07668"), light = hex("#B52B22") },
	Rose = { dark = hex("#F288B4"), light = hex("#9E2B78") },
	Mono = { dark = hex("#ECEDEF"), light = hex("#232226") },
}

local ACCENT_ORDER = {
	"Theme",
	"Azure",
	"Amber",
	"Iris",
	"Glacier",
	"Emerald",
	"Orange",
	"Coral",
	"Rose",
	"Mono",
}

local function luminance(c)
	local function ch(v)
		return v <= 0.04045 and (v / 12.92) or (((v + 0.055) / 1.055) ^ 2.4)
	end
	return 0.2126 * ch(c.R) + 0.7152 * ch(c.G) + 0.0722 * ch(c.B)
end

local function contrastRatio(a, b)
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- Computes an ink colour guaranteed >= 4.5:1 against `fill`
local function contrastInk(fill)
	local darkInk = hex("#111216")
	local lightInk = hex("#FFFFFF")
	return contrastRatio(darkInk, fill) >= contrastRatio(lightInk, fill) and darkInk or lightInk
end

-- Ensures accent text/icons reach >= 4.5:1 on the canvas & raised surfaces
local function readableAccent(accent, ground, isDark)
	if contrastRatio(accent, ground) >= 4.5 then
		return accent
	end
	local target = isDark and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
	for step = 1, 12 do
		local candidate = accent:Lerp(target, step / 14)
		if contrastRatio(candidate, ground) >= 4.6 then
			return candidate
		end
	end
	return accent:Lerp(target, 0.55)
end

local function makeTheme(spec)
	local dark = spec.dark ~= false
	local sem = dark and DARK_SEMANTICS or LIGHT_SEMANTICS
	local black, white = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

	local canvas = spec.canvas
	local panel = spec.panel
	local raised = spec.raised
	local hover = spec.hover
	local recessed = spec.recessed
	local elevated = spec.elevated or raised
	local line = spec.line
	local strong = spec.strong
	local text = spec.text
	local muted = spec.muted
	local faint = spec.faint or muted:Lerp(canvas, 0.16)
	local accent = spec.accent

	local accentInk = contrastInk(accent)
	local accentText = readableAccent(accent, raised, dark)
	local accentHigh = accent:Lerp(white, dark and 0.36 or 0.22)
	local accentDeep = accent:Lerp(black, 0.36)
	local accentSoft = raised:Lerp(accent, dark and 0.16 or 0.14)

	return {
		Name = spec.name,
		Dark = dark,

		-- Core tonal ladder (Script Creator / ui-craft tokens)
		Canvas = canvas,
		Panel = panel,
		Raised = raised,
		Hover = hover,
		Recessed = recessed,
		Elevated = elevated,
		Line = line,
		Strong = strong,
		Text = text,
		SubText = muted,
		Faint = faint,

		Accent = accent,
		AccentInk = accentInk,
		AccentText = accentText,
		AccentHigh = accentHigh,
		AccentDeep = accentDeep,
		AccentSoft = accentSoft,

		Success = spec.success or sem.Success,
		Warning = spec.warning or sem.Warning,
		Danger = spec.danger or sem.Danger,
		Info = spec.info or sem.Info,
		Shadow = sem.Shadow,

		-- Full backward-compatible Pluent / Fluent legacy token aliases
		AcrylicMain = panel,
		AcrylicBorder = strong,
		AcrylicGradient = ColorSequence.new(panel, canvas),
		AcrylicNoise = 0.98,

		TitleBarLine = line,
		Tab = text,
		SidebarBackground = panel,
		ContentBackground = canvas,
		SelectedTabBackground = raised,
		SelectedTabText = accentText,

		Element = raised,
		ElementBorder = line,
		InElementBorder = strong,
		ElementTransparency = 0,

		ToggleSlider = dark and muted or hex("#FFFFFF"),
		ToggleToggled = accentInk,
		SliderRail = hover,

		DropdownFrame = raised,
		DropdownHolder = elevated,
		DropdownBorder = strong,
		DropdownOption = hover,

		Keybind = recessed,
		Input = recessed,
		InputFocused = recessed,
		InputIndicator = strong,

		Dialog = elevated,
		DialogHolder = panel,
		DialogHolderLine = line,
		DialogButton = raised,
		DialogButtonBorder = strong,
		DialogBorder = strong,
		DialogInput = recessed,
		DialogInputLine = strong,

		SubTabBackground = recessed,
		SubTabActive = raised,
		SubTabBorder = line,

		TooltipBackground = text,
		TooltipBorder = strong,
		TooltipText = canvas,

		ButtonSurface = raised,
		ButtonHover = hover,
		HoverChange = 0.04,

		SecondaryContainer = accentSoft,
		OnSecondaryContainer = text,
	}
end

-- Curated tonal palette definitions (every pair audited for clarity & warmth)
local RAW_THEMES = {
	-- Flagship Script Creator & Modern Craft palettes
	{
		name = "Baseplate",
		dark = true,
		canvas = hex("#1C1B1E"),
		panel = hex("#242327"),
		raised = hex("#2D2B31"),
		hover = hex("#38363D"),
		recessed = hex("#171619"),
		elevated = hex("#2A282E"),
		line = hex("#3A3840"),
		strong = hex("#524F5A"),
		text = hex("#F3F1EE"),
		muted = hex("#B9B6BF"),
		faint = hex("#A29FA9"),
		accent = hex("#F5CD30"),
	},
	{
		name = "Dark",
		dark = true,
		canvas = hex("#16171A"),
		panel = hex("#1D1F23"),
		raised = hex("#25282E"),
		hover = hex("#30343C"),
		recessed = hex("#121316"),
		elevated = hex("#24272D"),
		line = hex("#31353D"),
		strong = hex("#4A505C"),
		text = hex("#F0F1F4"),
		muted = hex("#B1B6C0"),
		faint = hex("#969CA8"),
		accent = hex("#68B0FA"),
	},
	{
		name = "Midnight",
		dark = true,
		canvas = hex("#121722"),
		panel = hex("#19202D"),
		raised = hex("#212A3A"),
		hover = hex("#2C374A"),
		recessed = hex("#0E121B"),
		elevated = hex("#202939"),
		line = hex("#2D384C"),
		strong = hex("#455470"),
		text = hex("#EDF2FA"),
		muted = hex("#A6B3C9"),
		faint = hex("#8492AD"),
		accent = hex("#74B4F0"),
	},
	{
		name = "Forest",
		dark = true,
		canvas = hex("#141D18"),
		panel = hex("#1B261F"),
		raised = hex("#24322A"),
		hover = hex("#2F4037"),
		recessed = hex("#101713"),
		elevated = hex("#212E26"),
		line = hex("#304138"),
		strong = hex("#486054"),
		text = hex("#EEF5EF"),
		muted = hex("#A8BCB0"),
		faint = hex("#869D8F"),
		accent = hex("#74CB81"),
	},
	{
		name = "Daylight",
		dark = false,
		canvas = hex("#F6F5F2"),
		panel = hex("#EAE8E3"),
		raised = hex("#FFFFFF"),
		hover = hex("#DFDCD5"),
		recessed = hex("#E2DFD9"),
		elevated = hex("#FFFFFF"),
		line = hex("#D4D0C7"),
		strong = hex("#B1ACA1"),
		text = hex("#222125"),
		muted = hex("#524F58"),
		faint = hex("#69666F"),
		accent = hex("#1A5E9E"),
	},
	{
		name = "Glacier",
		dark = true,
		canvas = hex("#12151B"),
		panel = hex("#181C24"),
		raised = hex("#212732"),
		hover = hex("#2B3342"),
		recessed = hex("#0E1116"),
		elevated = hex("#1E242E"),
		line = hex("#2D3544"),
		strong = hex("#465268"),
		text = hex("#EEF3FA"),
		muted = hex("#A6B2C4"),
		faint = hex("#8795AA"),
		accent = hex("#8CCFFF"),
	},
	{
		name = "Darker",
		dark = true,
		canvas = hex("#0B0B0E"),
		panel = hex("#121216"),
		raised = hex("#1B1B21"),
		hover = hex("#26262F"),
		recessed = hex("#08080A"),
		elevated = hex("#19191F"),
		line = hex("#272730"),
		strong = hex("#41414F"),
		text = hex("#F3F3F6"),
		muted = hex("#A4A4B0"),
		faint = hex("#848492"),
		accent = hex("#45C0FF"),
	},
	{
		name = "Light",
		dark = false,
		canvas = hex("#F7F8FA"),
		panel = hex("#EBEEF2"),
		raised = hex("#FFFFFF"),
		hover = hex("#DFE3EA"),
		recessed = hex("#E4E8EE"),
		elevated = hex("#FFFFFF"),
		line = hex("#D3D8E0"),
		strong = hex("#B0B7C3"),
		text = hex("#1B1E24"),
		muted = hex("#4E5562"),
		faint = hex("#666E7C"),
		accent = hex("#0E5DBA"),
	},
	{
		name = "Nord",
		dark = true,
		canvas = hex("#242933"),
		panel = hex("#2B313E"),
		raised = hex("#343C4C"),
		hover = hex("#3F485C"),
		recessed = hex("#1E222B"),
		elevated = hex("#323949"),
		line = hex("#414B5E"),
		strong = hex("#58657E"),
		text = hex("#ECEFF4"),
		muted = hex("#B2BDCE"),
		faint = hex("#94A1B5"),
		accent = hex("#88C0D0"),
	},
	{
		name = "Dracula",
		dark = true,
		canvas = hex("#21222C"),
		panel = hex("#282A36"),
		raised = hex("#323544"),
		hover = hex("#3E4254"),
		recessed = hex("#1B1C24"),
		elevated = hex("#303342"),
		line = hex("#42465B"),
		strong = hex("#5A5F7A"),
		text = hex("#F8F8F2"),
		muted = hex("#B4BCE0"),
		faint = hex("#919AC2"),
		accent = hex("#BD93F9"),
	},
	{
		name = "Aqua",
		dark = true,
		canvas = hex("#101D20"),
		panel = hex("#16262A"),
		raised = hex("#1E3237"),
		hover = hex("#284147"),
		recessed = hex("#0C1618"),
		elevated = hex("#1C2F34"),
		line = hex("#2A4248"),
		strong = hex("#3F6169"),
		text = hex("#ECF7F8"),
		muted = hex("#9FC0C6"),
		faint = hex("#7EA3AA"),
		accent = hex("#4CE0D2"),
	},
	{
		name = "Amethyst",
		dark = true,
		canvas = hex("#171222"),
		panel = hex("#1F182D"),
		raised = hex("#29203B"),
		hover = hex("#352A4C"),
		recessed = hex("#120E1B"),
		elevated = hex("#261E38"),
		line = hex("#372C4F"),
		strong = hex("#514272"),
		text = hex("#F4F0FA"),
		muted = hex("#B8ACCE"),
		faint = hex("#9688B0"),
		accent = hex("#B88CFF"),
	},
	{
		name = "Rose",
		dark = true,
		canvas = hex("#1D1318"),
		panel = hex("#261920"),
		raised = hex("#32212A"),
		hover = hex("#402B36"),
		recessed = hex("#160E12"),
		elevated = hex("#2F1F28"),
		line = hex("#442E3A"),
		strong = hex("#614354"),
		text = hex("#FAF0F4"),
		muted = hex("#C8AAB7"),
		faint = hex("#A58695"),
		accent = hex("#FF7597"),
	},
	{
		name = "Synthwave",
		dark = true,
		canvas = hex("#161124"),
		panel = hex("#1E1730"),
		raised = hex("#281F40"),
		hover = hex("#342852"),
		recessed = hex("#110D1C"),
		elevated = hex("#251D3B"),
		line = hex("#382B57"),
		strong = hex("#544180"),
		text = hex("#F7F2FF"),
		muted = hex("#A3C9E8"),
		faint = hex("#8FA4CC"),
		accent = hex("#FF6BB5"),
	},
	{
		name = "Sakura",
		dark = false,
		canvas = hex("#FDF5F7"),
		panel = hex("#F5E6EB"),
		raised = hex("#FFFFFF"),
		hover = hex("#ECD5DD"),
		recessed = hex("#EEDCE2"),
		elevated = hex("#FFFFFF"),
		line = hex("#DFC4CE"),
		strong = hex("#C09CA9"),
		text = hex("#381F28"),
		muted = hex("#6B4754"),
		faint = hex("#845E6C"),
		accent = hex("#B8325E"),
	},
	{
		name = "MidnightGold",
		dark = true,
		canvas = hex("#151412"),
		panel = hex("#1D1B18"),
		raised = hex("#262420"),
		hover = hex("#33302A"),
		recessed = hex("#100F0D"),
		elevated = hex("#24211D"),
		line = hex("#36322B"),
		strong = hex("#524C41"),
		text = hex("#F8F4EC"),
		muted = hex("#BEB4A2"),
		faint = hex("#9B917E"),
		accent = hex("#F5BE38"),
	},
	{
		name = "Brasil",
		dark = true,
		canvas = hex("#0F2216"),
		panel = hex("#142C1D"),
		raised = hex("#1C3A27"),
		hover = hex("#244A32"),
		recessed = hex("#0B1A10"),
		elevated = hex("#193423"),
		line = hex("#274F36"),
		strong = hex("#3B7350"),
		text = hex("#F2FBF4"),
		muted = hex("#A6C9B0"),
		faint = hex("#84AB8F"),
		accent = hex("#FFD62E"),
	},
	{
		name = "Emerald",
		dark = true,
		canvas = hex("#0E1D15"),
		panel = hex("#14271D"),
		raised = hex("#1C3427"),
		hover = hex("#254333"),
		recessed = hex("#0A1610"),
		elevated = hex("#193024"),
		line = hex("#274736"),
		strong = hex("#3D6B53"),
		text = hex("#EEF9F2"),
		muted = hex("#A2C4B0"),
		faint = hex("#81A590"),
		accent = hex("#45DE8F"),
	},
	{
		name = "Aero",
		dark = false,
		canvas = hex("#F2FAFF"),
		panel = hex("#E1F2FC"),
		raised = hex("#FFFFFF"),
		hover = hex("#CFE7F7"),
		recessed = hex("#D7ECF9"),
		elevated = hex("#FFFFFF"),
		line = hex("#B9D9ED"),
		strong = hex("#91BDD9"),
		text = hex("#143247"),
		muted = hex("#355B73"),
		faint = hex("#4F748C"),
		accent = hex("#0D7A40"),
	},
	{
		name = "Cosmic",
		dark = true,
		canvas = hex("#111022"),
		panel = hex("#18162E"),
		raised = hex("#211E3D"),
		hover = hex("#2C2850"),
		recessed = hex("#0C0B19"),
		elevated = hex("#1F1C3A"),
		line = hex("#312C57"),
		strong = hex("#4B4482"),
		text = hex("#F4F3FC"),
		muted = hex("#B4AFD2"),
		faint = hex("#918BB4"),
		accent = hex("#F5CE56"),
	},
}

local Themes = {
	Names = {},
	Accents = ACCENT_ORDER,
	AccentPresets = ACCENTS,
}

for _, spec in ipairs(RAW_THEMES) do
	table.insert(Themes.Names, spec.name)
	Themes[spec.name] = makeTheme(spec)
end

-- Resolves an effective theme table with optional accent override (named preset, Color3, or hex string).
function Themes.Resolve(themeName, accentOverride)
	local base = Themes[themeName] or Themes.Dark
	if not accentOverride or accentOverride == "Theme" then
		return base
	end

	local resolvedAccent
	local side = base.Dark and "dark" or "light"
	if type(accentOverride) == "string" and ACCENTS[accentOverride] then
		resolvedAccent = ACCENTS[accentOverride][side]
	elseif typeof(accentOverride) == "Color3" then
		resolvedAccent = accentOverride
	elseif type(accentOverride) == "string" then
		local clean = accentOverride:gsub("^#", "")
		if #clean == 6 then
			local ok, c = pcall(Color3.fromHex, clean)
			if ok and typeof(c) == "Color3" then
				resolvedAccent = c
			end
		end
	end

	if not resolvedAccent then
		return base
	end

	local clone = table.clone(base)
	local black, white = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
	clone.Accent = resolvedAccent
	clone.AccentInk = contrastInk(resolvedAccent)
	clone.AccentText = readableAccent(resolvedAccent, base.Raised, base.Dark)
	clone.AccentHigh = resolvedAccent:Lerp(white, base.Dark and 0.36 or 0.22)
	clone.AccentDeep = resolvedAccent:Lerp(black, 0.36)
	clone.AccentSoft = base.Raised:Lerp(resolvedAccent, base.Dark and 0.16 or 0.14)
	clone.SelectedTabText = clone.AccentText
	clone.ToggleToggled = clone.AccentInk
	clone.SecondaryContainer = clone.AccentSoft
	return clone
end

function Themes.AccentSwatch(name, isDark)
	if name == "Theme" then
		return nil
	end
	local preset = ACCENTS[name]
	if not preset then
		return nil
	end
	return isDark and preset.dark or preset.light
end

function Themes.Contrast(a, b)
	return contrastRatio(a, b)
end

-- Audits WCAG >= 4.5:1 text legibility across all 20 themes. Returns {} when all pass.
function Themes.Audit()
	local failures = {}
	for _, name in ipairs(Themes.Names) do
		local t = Themes[name]
		local grounds = { Canvas = t.Canvas, Panel = t.Panel, Raised = t.Raised, Elevated = t.Elevated }
		local inks = { Text = t.Text, SubText = t.SubText, AccentText = t.AccentText, Success = t.Success, Warning = t.Warning, Danger = t.Danger }
		for gName, gCol in next, grounds do
			for iName, iCol in next, inks do
				local r = contrastRatio(iCol, gCol)
				if r < 4.5 then
					table.insert(failures, string.format("%s: %s on %s = %.2f:1", name, iName, gName, r))
				end
			end
		end
		local inkRatio = contrastRatio(t.AccentInk, t.Accent)
		if inkRatio < 4.5 then
			table.insert(failures, string.format("%s: AccentInk on Accent = %.2f:1", name, inkRatio))
		end
	end
	return failures
end

return Themes

end} -- [RefId] = Closure

-- Set up from data
do
    -- Localizing certain libraries and built-ins for runtime efficiency
    local task, setmetatable, error, newproxy, getmetatable, next, table, unpack, coroutine, script, type, require, pcall, getfenv, setfenv, rawget= task, setmetatable, error, newproxy, getmetatable, next, table, unpack, coroutine, script, type, require, pcall, getfenv, setfenv, rawget

    local table_insert = table.insert
    local table_remove = table.remove

    -- lol
    local table_freeze = table.freeze or function(t) return t end

    -- If we're not running on Roblox or Lune runtime, we won't have a task library
    local Defer = task and task.defer or function(f, ...)
        local Thread = coroutine.create(f)
        coroutine.resume(Thread, ...)
        return Thread
    end

    -- `maui.Version` compat
    local Version = "0.0.0-venv"

    local RefBindings = {} -- [RefId] = RealObject

    local ScriptClosures = {}
    local StoredModuleValues = {}
    local ScriptsToRun = {}

    -- maui.Shared
    local SharedEnvironment = {}

    -- We're creating 'fake' instance refs soley for traversal of the DOM for require() compatibility
    -- It's meant to be as lazy as possible lol
    local RefChildren = {} -- [Ref] = {ChildrenRef, ...}

    -- Implemented instance methods
    local InstanceMethods = {
        GetChildren = function(self)
            local Children = RefChildren[self]
            local ReturnArray = {}
    
            for Child in next, Children do
                table_insert(ReturnArray, Child)
            end
    
            return ReturnArray
        end,

        -- Not implementing `recursive` arg, as it isn't needed for us here
        FindFirstChild = function(self, name)
            if not name then
                error("Argument 1 missing or nil", 2)
            end

            for Child in next, RefChildren[self] do
                if Child.Name == name then
                    return Child
                end
            end

            return
        end,

        GetFullName = function(self)
            local Path = self.Name
            local ObjectPointer = self.Parent

            while ObjectPointer do
                Path = ObjectPointer.Name .. "." .. Path

                -- Move up the DOM (parent will be nil at the end, and this while loop will stop)
                ObjectPointer = ObjectPointer.Parent
            end

            return "VirtualEnv." .. Path
        end,
    }

    -- "Proxies" to instance methods, with err checks etc
    local InstanceMethodProxies = {}
    for MethodName, Method in next, InstanceMethods do
        InstanceMethodProxies[MethodName] = function(self, ...)
            if not RefChildren[self] then
                error("Expected ':' not '.' calling member function " .. MethodName, 1)
            end

            return Method(self, ...)
        end
    end

    local function CreateRef(className, name, parent)
        -- `name` and `parent` can also be set later by the init script if they're absent

        -- Extras
        local StringValue_Value

        -- Will be set to RefChildren later aswell
        local Children = setmetatable({}, {__mode = "k"})

        -- Err funcs
        local function InvalidMember(member)
            error(member .. " is not a valid (virtual) member of " .. className .. " \"" .. name .. "\"", 1)
        end

        local function ReadOnlyProperty(property)
            error("Unable to assign (virtual) property " .. property .. ". Property is read only", 1)
        end

        local Ref = newproxy(true)
        local RefMetatable = getmetatable(Ref)

        RefMetatable.__index = function(_, index)
            if index == "ClassName" then -- First check "properties"
                return className
            elseif index == "Name" then
                return name
            elseif index == "Parent" then
                return parent
            elseif className == "StringValue" and index == "Value" then
                -- Supporting StringValue.Value for Rojo .txt file conv
                return StringValue_Value
            else -- Lastly, check "methods"
                local InstanceMethod = InstanceMethodProxies[index]

                if InstanceMethod then
                    return InstanceMethod
                end
            end

            -- Next we'll look thru child refs
            for Child in next, Children do
                if Child.Name == index then
                    return Child
                end
            end

            -- At this point, no member was found; this is the same err format as Roblox
            InvalidMember(index)
        end

        RefMetatable.__newindex = function(_, index, value)
            -- __newindex is only for props fyi
            if index == "ClassName" then
                ReadOnlyProperty(index)
            elseif index == "Name" then
                name = value
            elseif index == "Parent" then
                -- We'll just ignore the process if it's trying to set itself
                if value == Ref then
                    return
                end

                if parent ~= nil then
                    -- Remove this ref from the CURRENT parent
                    RefChildren[parent][Ref] = nil
                end

                parent = value

                if value ~= nil then
                    -- And NOW we're setting the new parent
                    RefChildren[value][Ref] = true
                end
            elseif className == "StringValue" and index == "Value" then
                -- Supporting StringValue.Value for Rojo .txt file conv
                StringValue_Value = value
            else
                -- Same err as __index when no member is found
                InvalidMember(index)
            end
        end

        RefMetatable.__tostring = function()
            return name
        end

        RefChildren[Ref] = Children

        if parent ~= nil then
            RefChildren[parent][Ref] = true
        end

        return Ref
    end

    -- Create real ref DOM from object tree
    local function CreateRefFromObject(object, parent)
        local RefId = object[1]
        local ClassName = object[2]
        local Properties = object[3]
        local Children = object[4] -- Optional

        local Name = table_remove(Properties, 1)

        local Ref = CreateRef(ClassName, Name, parent) -- 3rd arg may be nil if this is from root
        RefBindings[RefId] = Ref

        if Properties then
            for PropertyName, PropertyValue in next, Properties do
                Ref[PropertyName] = PropertyValue
            end
        end

        if Children then
            for _, ChildObject in next, Children do
                CreateRefFromObject(ChildObject, Ref)
            end
        end

        return Ref
    end

    local RealObjectRoot = {}
    for _, Object in next, ObjectTree do
        table_insert(RealObjectRoot, CreateRefFromObject(Object))
    end

    -- Now we'll set script closure refs and check if they should be ran as a BaseScript
    for RefId, Closure in next, ClosureBindings do
        local Ref = RefBindings[RefId]

        ScriptClosures[Ref] = Closure

        local ClassName = Ref.ClassName
        if ClassName == "LocalScript" or ClassName == "Script" then
            table_insert(ScriptsToRun, Ref)
        end
    end

    local function LoadScript(scriptRef)
        local ScriptClassName = scriptRef.ClassName

        -- First we'll check for a cached module value (packed into a tbl)
        local StoredModuleValue = StoredModuleValues[scriptRef]
        if StoredModuleValue and ScriptClassName == "ModuleScript" then
            return unpack(StoredModuleValue)
        end

        local Closure = ScriptClosures[scriptRef]
        if not Closure then
            return
        end

        -- If it's a BaseScript, we'll just run it directly!
        if ScriptClassName == "LocalScript" or ScriptClassName == "Script" then
            Closure()
            return
        else
            local ClosureReturn = {Closure()}
            StoredModuleValues[scriptRef] = ClosureReturn
            return unpack(ClosureReturn)
        end
    end

    -- We'll assign the actual func from the top of this output for flattening user globals at runtime
    -- Returns (in a tuple order): maui, script, require, getfenv, setfenv
    function ImportGlobals(refId)
        local ScriptRef = RefBindings[refId]

        local Closure = ScriptClosures[ScriptRef]
        if not Closure then
            return
        end

        -- This will be set right after the other global funcs, it's for handling proper behavior when
        -- getfenv/setfenv is called and safeenv needs to be disabled
        local EnvHasBeenSet = false
        local RealEnv
        local VirtualEnv
        local SetEnv

        local Global_maui = table_freeze({
            Version = Version,
            Script = script, -- The actual script object for the script this is running on, not a fake ref
            Shared = SharedEnvironment,

            -- For compatibility purposes..
            GetScript = function()
                return script
            end,
            GetShared = function()
                return SharedEnvironment
            end,
        })

        local Global_script = ScriptRef

        local function Global_require(module, ...)
            if RefChildren[module] and module.ClassName == "ModuleScript" and ScriptClosures[module] then
                return LoadScript(module)
            end

            return require(module, ...)
        end

        -- Calling these flattened getfenv/setfenv functions will disable safeenv for the WHOLE SCRIPT
        local function Global_getfenv(stackLevel, ...)
            -- Now we have to set the env for the other variables used here to be valid
            if not EnvHasBeenSet then
                SetEnv()
            end

            if type(stackLevel) == "number" and stackLevel >= 0 then
                if stackLevel == 0 then
                    return VirtualEnv
                else
                    -- Offset by 1 for the actual env
                    stackLevel = stackLevel + 1

                    local GetOk, FunctionEnv = pcall(getfenv, stackLevel)
                    if GetOk and FunctionEnv == RealEnv then
                        return VirtualEnv
                    end
                end
            end

            return getfenv(stackLevel, ...)
        end

        local function Global_setfenv(stackLevel, newEnv, ...)
            if not EnvHasBeenSet then
                SetEnv()
            end

            if type(stackLevel) == "number" and stackLevel >= 0 then
                if stackLevel == 0 then
                    return setfenv(VirtualEnv, newEnv)
                else
                    stackLevel = stackLevel + 1

                    local GetOk, FunctionEnv = pcall(getfenv, stackLevel)
                    if GetOk and FunctionEnv == RealEnv then
                        return setfenv(VirtualEnv, newEnv)
                    end
                end
            end

            return setfenv(stackLevel, newEnv, ...)
        end

        -- From earlier, will ONLY be set if needed
        function SetEnv()
            RealEnv = getfenv(0)

            local GlobalEnvOverride = {
                ["maui"] = Global_maui,
                ["script"] = Global_script,
                ["require"] = Global_require,
                ["getfenv"] = Global_getfenv,
                ["setfenv"] = Global_setfenv,
            }

            VirtualEnv = setmetatable({}, {
                __index = function(_, index)
                    local IndexInVirtualEnv = rawget(VirtualEnv, index)
                    if IndexInVirtualEnv ~= nil then
                        return IndexInVirtualEnv
                    end

                    local IndexInGlobalEnvOverride = GlobalEnvOverride[index]
                    if IndexInGlobalEnvOverride ~= nil then
                        return IndexInGlobalEnvOverride
                    end

                    return RealEnv[index]
                end
            })

            setfenv(Closure, VirtualEnv)
            EnvHasBeenSet = true
        end

        -- Now, return flattened globals ready for direct runtime exec
        return Global_maui, Global_script, Global_require, Global_getfenv, Global_setfenv
    end

    for _, ScriptRef in next, ScriptsToRun do
        Defer(LoadScript, ScriptRef)
    end

    -- If there's a "MainModule" top-level modulescript, we'll return it from the output's closure directly
    do
        local MainModule
        for _, Ref in next, RealObjectRoot do
            if Ref.ClassName == "ModuleScript" and Ref.Name == "MainModule" then
                MainModule = Ref
                break
            end
        end

        if MainModule then
            return LoadScript(MainModule)
        end
    end

    -- If any scripts are currently running now from task scheduler, the scope won't close until all running threads are closed
    -- (thanks for coming to my ted talk)
end
