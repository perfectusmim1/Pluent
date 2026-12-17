--[[
    Pluent Interface Suite
    https://github.com/perfectusmim1/Pluent
    License: MIT
--]]
-- Will be used later for getting flattened globals
local ImportGlobals

-- Holds the actual DOM data
local ObjectTree = {{1,"ModuleScript",{"MainModule"},{{2,"ModuleScript",{"Acrylic"},{{3,"ModuleScript",{"AcrylicBlur"}},{4,"ModuleScript",{"AcrylicPaint"}},{5,"ModuleScript",{"CreateAcrylic"}},{6,"ModuleScript",{"Utils"}}}},{7,"Folder",{"Components"},{{8,"ModuleScript",{"Button"}},{9,"ModuleScript",{"Dialog"}},{10,"ModuleScript",{"Element"}},{11,"ModuleScript",{"Notification"}},{12,"ModuleScript",{"Row"}},{13,"ModuleScript",{"Section"}},{14,"ModuleScript",{"Tab"}},{15,"ModuleScript",{"Textbox"}},{16,"ModuleScript",{"TitleBar"}},{17,"ModuleScript",{"Window"}}}},{18,"ModuleScript",{"Creator"}},{19,"ModuleScript",{"Elements"},{{20,"ModuleScript",{"Button"}},{21,"ModuleScript",{"Colorpicker"}},{22,"ModuleScript",{"Divider"}},{23,"ModuleScript",{"Dropdown"}},{24,"ModuleScript",{"Input"}},{25,"ModuleScript",{"Keybind"}},{26,"ModuleScript",{"Paragraph"}},{27,"ModuleScript",{"Slider"}},{28,"ModuleScript",{"Toggle"}}}},{29,"ModuleScript",{"Icons"}},{30,"Folder",{"Packages"},{{31,"ModuleScript",{"Flipper"},{{32,"ModuleScript",{"BaseMotor"}},{33,"ModuleScript",{"GroupMotor"}},{34,"ModuleScript",{"Instant"}},{35,"ModuleScript",{"isMotor"}},{36,"ModuleScript",{"Linear"}},{37,"ModuleScript",{"Signal"}},{38,"ModuleScript",{"SingleMotor"}},{39,"ModuleScript",{"Spring"}}}}}},{40,"ModuleScript",{"Themes"},{{41,"ModuleScript",{"Aero"}},{42,"ModuleScript",{"Amethyst"}},{43,"ModuleScript",{"Aqua"}},{44,"ModuleScript",{"Brasil"}},{45,"ModuleScript",{"Cosmic"}},{46,"ModuleScript",{"Dark"}},{47,"ModuleScript",{"Darker"}},{48,"ModuleScript",{"Dracula"}},{49,"ModuleScript",{"Emerald"}},{50,"ModuleScript",{"Glacier"}},{51,"ModuleScript",{"Light"}},{52,"ModuleScript",{"MidnightGold"}},{53,"ModuleScript",{"Nord"}},{54,"ModuleScript",{"Rose"}},{55,"ModuleScript",{"Sakura"}},{56,"ModuleScript",{"Synthwave"}}}}}}}

-- Holds direct closure data
local ClosureBindings = {[1]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(1)
local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local Root = script
local Creator = require(Root.Creator)
local ElementsTable = require(Root.Elements)
local Acrylic = require(Root.Acrylic)
local Components = Root.Components
local NotificationModule = require(Components.Notification)

local New = Creator.New

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GUI = New("ScreenGui", {
	Parent = RunService:IsStudio() and LocalPlayer.PlayerGui or game:GetService("CoreGui"),
})
ProtectGui(GUI)
NotificationModule:Init(GUI)

local Library = {
	Version = "0.3.0",

	OpenFrames = {},
	Options = {},
	Themes = require(Root.Themes).Names,

	Window = nil,
	Unloaded = false,

	Theme = "Dark",
	DialogOpen = false,
	UseAcrylic = false,
	Acrylic = false,
	Transparency = false,
	ReducedMotion = false,
	MinimizeKeybind = nil,
	MinimizeKey = Enum.KeyCode.LeftControl,

	GUI = GUI,
}

function Library:SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		local _, i = Event:find(":%d+: ")

		if not i then
			return Library:Notify({
				Title = "Interface",
				Content = "Callback error",
				SubContent = Event,
				Duration = 5,
			})
		end

		return Library:Notify({
			Title = "Interface",
			Content = "Callback error",
			SubContent = Event:sub(i + 1),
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
Elements.__namecall = function(Table, Key, ...)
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

function Library:CreateWindow(Config)
	assert(Config.Title, "Window - Missing Title")

	if Library.Window then
		print("You cannot create more than one window.")
		return
	end

	Library.MinimizeKey = Config.MinimizeKey or Enum.KeyCode.LeftControl
	Library.UseAcrylic = Config.Acrylic or false
	Library.Acrylic = Config.Acrylic or false
	Library.Theme = Config.Theme or "Dark"
	Library.ReducedMotion = Config.ReducedMotion or false
	Library.Transparency = Config.Transparency or false

	if Config.Acrylic then
		Acrylic.init()
	end

	local Window = require(Components.Window)({
		Parent = GUI,
		Size = Config.Size,
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		TabWidth = Config.TabWidth,
		TabStyle = Config.TabStyle,
		TabPosition = Config.TabPosition,
		SidebarCollapsible = Config.SidebarCollapsible,
		SidebarCollapsed = Config.SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons,
		MinimizeButton = Config.MinimizeButton or false,
		MinimizeButtonImage = Config.MinimizeButtonImage,
		MinimizeButtonSize = Config.MinimizeButtonSize,
	})

	Library.Window = Window
	Library:SetTheme(Library.Theme)
	Library:ToggleTransparency(Library.Transparency)

	return Window
end

function Library:SetTheme(Value)
	if Library.Window and table.find(Library.Themes, Value) then
		Library.Theme = Value
		Creator.UpdateTheme()
	end
end

function Library:SetReducedMotion(Value)
	Library.ReducedMotion = not not Value
end

function Library:Destroy()
	if Library.Window then
		Library.Unloaded = true
		if Library.UseAcrylic and Library.Window.AcrylicPaint and Library.Window.AcrylicPaint.Model then
			pcall(function() Library.Window.AcrylicPaint.Model:Destroy() end)
		end
		if Library.Window.MinimizeGui then
			pcall(function() Library.Window.MinimizeGui:Destroy() end)
		end
		if Library.Window.TabTooltip then
			pcall(function() Library.Window.TabTooltip:Destroy() end)
		end
		Creator.Disconnect()
		if Library.GUI and Library.GUI.Parent then
			pcall(function() Library.GUI:Destroy() end)
		end
		Library.Window = nil
	end
end

function Library:ToggleAcrylic(Value)
	if Library.Window then
		if Library.UseAcrylic then
			Library.Acrylic = Value
			Library.Window.AcrylicPaint.Model.Transparency = Value and 0.98 or 1
			if Value then
				Acrylic.Enable()
			else
				Acrylic.Disable()
			end
		end
	end
end

function Library:ToggleTransparency(Value)
	Library.Transparency = not not Value
	if Library.Window then
		Library.Window.AcrylicPaint.Frame.Background.BackgroundTransparency = Value and 0.35 or 0

		local sidebarTrans = Value and 1 or 0
		local contentTrans = Value and 0.7 or 0

		local function updateTrans(frame, trans)
			if frame then
				frame.BackgroundTransparency = trans
				for _, child in ipairs(frame:GetChildren()) do
					if child:IsA("Frame") and string.find(child.Name, "Cover") then
						child.BackgroundTransparency = trans
					end
				end
			end
		end

		updateTrans(Library.Window.SidebarBackground, sidebarTrans)
		updateTrans(Library.Window.TopTabBackground, sidebarTrans)
		updateTrans(Library.Window.ContentBackground, contentTrans)
	end
end

function Library:Notify(Config)
	return NotificationModule:New(Config)
end

if getgenv then
	getgenv().Fluent = Library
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
local Creator = require(script.Parent.Parent.Creator)
local AcrylicBlur = require(script.Parent.AcrylicBlur)

local New = Creator.New

return function()
	local AcrylicPaint = {}

	AcrylicPaint.Frame = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0.9,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	}, {
		New("ImageLabel", {
			Image = "rbxassetid://8992230677",
			ScaleType = "Slice",
			SliceCenter = Rect.new(Vector2.new(99, 99), Vector2.new(99, 99)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(1, 120, 1, 116),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1,
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = 0.7,
		}),

		New("UICorner", {
			CornerRadius = UDim.new(0, 14),
		}),

		New("Frame", {
			BackgroundTransparency = 0.45,
			Size = UDim2.fromScale(1, 1),
			Name = "Background",
			ThemeTag = {
				BackgroundColor3 = "AcrylicMain",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 14),
			}),
		}),

		New("Frame", {
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 0.4,
			Size = UDim2.fromScale(1, 1),
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 14),
			}),

			New("UIGradient", {
				Rotation = 90,
				ThemeTag = {
					Color = "AcrylicGradient",
				},
			}),
		}),

		New("ImageLabel", {
			Image = "rbxassetid://9968344105",
			ImageTransparency = 0.98,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.new(0, 128, 0, 128),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 14),
			}),
		}),

		New("ImageLabel", {
			Image = "rbxassetid://9968344227",
			ImageTransparency = 0.9,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.new(0, 128, 0, 128),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ThemeTag = {
				ImageTransparency = "AcrylicNoise",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 14),
			}),
		}),

		New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 14),
			}),
			New("UIStroke", {
				Transparency = 0.5,
				Thickness = 1,
				ThemeTag = {
					Color = "AcrylicBorder",
				},
			}),
		}),
	})

	local Blur

	if require(script.Parent.Parent).UseAcrylic then
		Blur = AcrylicBlur()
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
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, DialogCheck)
	DialogCheck = DialogCheck or false
	local Button = {}

	Button.Title = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		RichText = true,
		TextColor3 = Color3.fromRGB(244, 244, 246),
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Button.HoverFrame = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ThemeTag = {
			BackgroundColor3 = "Hover",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
	})

	Button.Stroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0.55,
		ThemeTag = {
			Color = "DialogButtonBorder",
		},
	})

	Button.Frame = New("TextButton", {
		Size = UDim2.new(0, 0, 0, 36),
		Parent = Parent,
		ThemeTag = {
			BackgroundColor3 = "DialogButton",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		Button.Stroke,
		Button.HoverFrame,
		Button.Title,
	})

	local Motor, SetTransparency = Creator.SpringMotor(1, Button.HoverFrame, "BackgroundTransparency", DialogCheck)
	local Hovering = false
	Creator.AddSignal(Button.Frame.MouseEnter, function()
		Hovering = true
		SetTransparency(0.92)
		Creator.Tween(Button.Stroke, { Transparency = 0.25 }, Creator.Motion.Smooth)
	end)
	Creator.AddSignal(Button.Frame.MouseLeave, function()
		Hovering = false
		SetTransparency(1)
		Creator.Tween(Button.Stroke, { Transparency = 0.55 }, Creator.Motion.Smooth)
	end)
	Creator.AddSignal(Button.Frame.MouseButton1Down, function()
		SetTransparency(0.98)
		Creator.Tween(Button.Stroke, { Transparency = 0.82 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(Button.Frame.MouseButton1Up, function()
		SetTransparency(Hovering and 0.92 or 1)
		Creator.Tween(Button.Stroke, { Transparency = Hovering and 0.25 or 0.55 }, Creator.Motion.Smooth)
	end)

	return Button
end

end,[9]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(9)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New

local Dialog = {
	Window = nil,
}

function Dialog:Init(Window)
	Dialog.Window = Window
	return Dialog
end

function Dialog:Create()
	local NewDialog = {
		Buttons = 0,
	}

	NewDialog.TintFrame = New("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Active = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = Dialog.Window.Root,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 14),
		}),
	})

	local TintMotor, TintTransparency = Creator.SpringMotor(1, NewDialog.TintFrame, "BackgroundTransparency", true)

	NewDialog.ButtonHolder = New("Frame", {
		Size = UDim2.new(1, -40, 1, -40),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		New("UIListLayout", {
			Padding = UDim.new(0, 10),
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	NewDialog.ButtonHolderFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 70),
		Position = UDim2.new(0, 0, 1, -70),
		BackgroundTransparency = 1,
	}, {
		NewDialog.ButtonHolder,
	})

	NewDialog.Title = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Dialog",
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	NewDialog.Root = New("CanvasGroup", {
		Size = UDim2.fromOffset(300, 165),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 14),
		GroupTransparency = 1,
		ZIndex = 51,
		Parent = NewDialog.TintFrame,
		ThemeTag = {
			BackgroundColor3 = "Dialog",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 14),
		}),
		NewDialog.Title,
		NewDialog.ButtonHolderFrame,
	})

	local RootMotor, RootTransparency = Creator.SpringMotor(1, NewDialog.Root, "GroupTransparency", true)

	-- Zero-jitter reveal: drift card up + fade in, no UIScale on text!
	function NewDialog:Open()
		require(Root).DialogOpen = true
		NewDialog.Root.Position = UDim2.new(0.5, 0, 0.5, 14)
		TintTransparency(0.58)
		RootTransparency(0)
		Creator.Tween(NewDialog.Root, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Creator.Motion.Entrance)
	end

	function NewDialog:Close()
		require(Root).DialogOpen = false
		TintTransparency(1)
		RootTransparency(1)
		Creator.Tween(NewDialog.Root, { Position = UDim2.new(0.5, 0, 0.5, 10) }, Creator.Motion.Exit)
		if NewDialog.Root:FindFirstChild("UIStroke") then
			NewDialog.Root.UIStroke:Destroy()
		end
		task.wait(0.18)
		NewDialog.TintFrame:Destroy()
	end

	function NewDialog:Button(Title, Callback)
		NewDialog.Buttons = NewDialog.Buttons + 1
		Title = Title or "Button"
		Callback = Callback or function() end

		local Button = require(Root.Components.Button)(NewDialog.ButtonHolder, true)
		Button.Title.Text = Title

		for _, Btn in next, NewDialog.ButtonHolder:GetChildren() do
			if Btn:IsA("TextButton") then
				Btn.Size =
					UDim2.new(1 / NewDialog.Buttons, -(((NewDialog.Buttons - 1) * 10) / NewDialog.Buttons), 0, 36)
			end
		end

		Creator.AddSignal(Button.Frame.MouseButton1Click, function()
			require(Root):SafeCallback(Callback)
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
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Title, Desc, Parent, Hover, StyleConfig)
	StyleConfig = StyleConfig or {}
	local Element = {}

	local AccentColor = Creator.ResolveColor(StyleConfig.AccentColor)
	local SurfaceColor = Creator.ResolveColor(StyleConfig.SurfaceColor)

	Element.TitleLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Title,
		RichText = true,
		TextColor3 = Color3.fromRGB(246, 246, 250),
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 3,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Element.DescLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = Desc,
		RichText = true,
		TextColor3 = Color3.fromRGB(172, 172, 186),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 15),
		ZIndex = 3,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	Element.LabelHolder = New("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -32, 0, 0),
		ZIndex = 3,
	}, {
		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 2),
		}),
		New("UIPadding", {
			PaddingBottom = UDim.new(0, 11),
			PaddingTop = UDim.new(0, 11),
		}),
		Element.TitleLabel,
		Element.DescLabel,
	})

	-- Keep an invisible border reference for backward compatibility without rendering noisy thin outlines
	Element.Border = New("UIStroke", {
		Transparency = 1,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		ThemeTag = {
			Color = "ElementBorder",
		},
	})

	local Children = {
		New("UICorner", {
			CornerRadius = UDim.new(0, 11),
		}),
		Element.Border,
		Element.LabelHolder,
	}

	-- Soft ambient tonal tint when Section Accent is active (borderless, no vertical bars!)
	if AccentColor and not SurfaceColor then
		Element.AccentTint = New("Frame", {
			Name = "SectionAccentTint",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = AccentColor,
			BackgroundTransparency = 0.90,
			ZIndex = 1,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 11) }),
		})
		table.insert(Children, Element.AccentTint)
	end

	Element.Frame = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = StyleConfig.BaseTransparency or 0.905,
		BackgroundColor3 = SurfaceColor or Color3.fromRGB(255, 255, 255),
		Parent = Parent,
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		Text = "",
		LayoutOrder = 0,
		ThemeTag = not SurfaceColor and {
			BackgroundColor3 = "Element",
			BackgroundTransparency = StyleConfig.BaseTransparency == nil and "ElementTransparency" or nil,
		} or nil,
	}, Children)

	-- Dynamic positional ordering (Before / After / Index / LayoutOrder)
	Creator.ApplyOrder(Parent, Element.Frame, StyleConfig)

	function Element:SetTitle(Set)
		Element.TitleLabel.Text = Set
	end

	function Element:SetDesc(Set)
		if Set == nil then
			Set = ""
		end
		if Set == "" then
			Element.DescLabel.Visible = false
		else
			Element.DescLabel.Visible = true
		end
		Element.DescLabel.Text = Set
	end

	function Element:SetTitleColor(Color)
		Creator.ApplyCustomColor(Element.TitleLabel, "TextColor3", Color, "Text")
	end

	function Element:SetDescColor(Color)
		Creator.ApplyCustomColor(Element.DescLabel, "TextColor3", Color, "SubText")
	end

	function Element:Destroy()
		Element.Frame:Destroy()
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

	-- Pure tonal adaptive hover & press feedback (zero thin outline borders, crisp luminance-aware surface lift!)
	if Hover then
		local CustomBaseAlpha = StyleConfig.BaseTransparency
		local InitAlpha = CustomBaseAlpha ~= nil and CustomBaseAlpha or Creator.GetThemeProperty("ElementTransparency")
		local Motor, SetTransparency = Creator.SpringMotor(
			InitAlpha,
			Element.Frame,
			"BackgroundTransparency",
			false,
			CustomBaseAlpha == nil,
			{ frequency = 11, dampingRatio = 0.92 }
		)
		Element._SetTransparency = SetTransparency

		local function ResolveAdaptiveHoverColor()
			if StyleConfig.HoverTintColor then
				return StyleConfig.HoverTintColor
			end
			if SurfaceColor then
				if Creator.GetLuminance(SurfaceColor) > 0.62 then
					return Color3.fromRGB(16, 16, 20)
				end
				return SurfaceColor
			end
			if AccentColor then
				return AccentColor
			end
			return Creator.GetThemeProperty("Hover")
		end

		local HoverOverlay = New("Frame", {
			Name = "HoverOverlay",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BackgroundColor3 = ResolveAdaptiveHoverColor(),
			ZIndex = 2,
			Parent = Element.Frame,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 11),
			}),
		})
		Element.HoverOverlay = HoverOverlay

		Creator.AddThemeObject(HoverOverlay, {
			BackgroundColor3 = function()
				HoverOverlay.BackgroundColor3 = ResolveAdaptiveHoverColor()
			end,
		})

		local Hovering = false

		local function getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return CustomBaseAlpha
			end
			return Creator.GetThemeProperty("ElementTransparency")
		end

		local function getHoverAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, base - 0.06)
			end
			local delta = math.min(0.035, Creator.GetThemeProperty("HoverChange") or 0.035)
			return math.clamp(base - delta, 0, 1)
		end

		local function getPressAlpha()
			local base = getBaseAlpha()
			if CustomBaseAlpha ~= nil then
				return math.max(0, base - 0.10)
			end
			return math.clamp(base - 0.015, 0, 1)
		end

		local function getHoverOverlayAlpha()
			if SurfaceColor then
				return 0.94
			elseif AccentColor then
				return 0.93
			end
			return Creator.IsLightTheme() and 0.94 or 0.94
		end

		local function getPressOverlayAlpha()
			if SurfaceColor then
				return 0.89
			elseif AccentColor then
				return 0.89
			end
			return Creator.IsLightTheme() and 0.90 or 0.90
		end

		Creator.AddSignal(Element.Frame.MouseEnter, function()
			Hovering = true
			SetTransparency(getHoverAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getHoverOverlayAlpha() }, Creator.Motion.Fast)
			if Element.AccentTint then
				Creator.Tween(Element.AccentTint, { BackgroundTransparency = 0.87 }, Creator.Motion.Fast)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseLeave, function()
			Hovering = false
			SetTransparency(getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			if Element.AccentTint then
				Creator.Tween(Element.AccentTint, { BackgroundTransparency = 0.90 }, Creator.Motion.Smooth)
			end
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Down, function()
			SetTransparency(getPressAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = getPressOverlayAlpha() }, Creator.Motion.Fast)
		end)

		Creator.AddSignal(Element.Frame.MouseButton1Up, function()
			SetTransparency(Hovering and getHoverAlpha() or getBaseAlpha())
			Creator.Tween(HoverOverlay, { BackgroundTransparency = Hovering and getHoverOverlayAlpha() or 1 }, Creator.Motion.Smooth)
		end)
	end

	return Element
end

end,[11]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(11)
local Root = script.Parent.Parent
local Flipper = require(Root.Packages.Flipper)
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)
local TweenService = game:GetService("TweenService")

local Spring = Flipper.Spring.new
local New = Creator.New

local Notification = {}

function Notification:Init(GUI)
	Notification.Holder = New("Frame", {
		Position = UDim2.new(1, -30, 1, -30),
		Size = UDim2.new(0, 310, 1, -30),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Parent = GUI,
	}, {
		New("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 20),
		}),
	})
end

function Notification:New(Config)
	Config.Title = Config.Title or "Title"
	Config.Content = Config.Content or "Content"
	Config.SubContent = Config.SubContent or ""
	Config.Duration = Config.Duration or nil
	Config.Buttons = Config.Buttons or {}
	local NewNotification = {
		Closed = false,
	}

	NewNotification.Title = New("TextLabel", {
		Position = UDim2.new(0, 14, 0, 17),
		Text = Config.Title,
		RichText = true,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextTransparency = 0,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 15,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = UDim2.new(1, -12, 0, 12),
		TextWrapped = true,
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	NewNotification.ContentLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = Config.Content,
		RichText = true,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		TextWrapped = true,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	NewNotification.SubContentLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Medium),
		Text = Config.SubContent,
		RichText = true,
		TextColor3 = Color3.fromRGB(167, 167, 174),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		TextWrapped = true,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	if Config.TitleColor then
		Creator.ApplyCustomColor(NewNotification.Title, "TextColor3", Config.TitleColor, "Text")
	end
	if Config.ContentColor then
		Creator.ApplyCustomColor(NewNotification.ContentLabel, "TextColor3", Config.ContentColor, "Text")
	end
	if Config.SubContentColor then
		Creator.ApplyCustomColor(NewNotification.SubContentLabel, "TextColor3", Config.SubContentColor, "SubText")
	end

	NewNotification.LabelHolder = New("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 40),
		Size = UDim2.new(1, -28, 0, 0),
	}, {
		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 3),
		}),
		NewNotification.ContentLabel,
		NewNotification.SubContentLabel,
	})

	NewNotification.CloseButton = New("TextButton", {
		Text = "",
		Position = UDim2.new(1, -14, 0, 13),
		Size = UDim2.fromOffset(20, 20),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
	}, {
		(function()
			local CloseIcon = Icons.Image({
				Icon = "lucide:x",
				Size = UDim2.fromOffset(16, 16),
				Colors = { "Text" },
			})
			CloseIcon.IconFrame.Position = UDim2.fromScale(0.5, 0.5)
			CloseIcon.IconFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			return CloseIcon.IconFrame
		end)(),
	})

	NewNotification.Root = New("Frame", {
		BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.fromScale(1, 0),
		ThemeTag = {
			BackgroundColor3 = "Dialog",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 12),
		}),
		New("UIStroke", {
			Transparency = 0.5,
			ThemeTag = {
				Color = "DialogBorder",
			},
		}),
		NewNotification.Title,
		NewNotification.CloseButton,
		NewNotification.LabelHolder,
	})

	if Config.Content == "" then
		NewNotification.ContentLabel.Visible = false
	end

	if Config.SubContent == "" then
		NewNotification.SubContentLabel.Visible = false
	end

	NewNotification.Holder = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 200),
		Parent = Notification.Holder,
	}, {
		NewNotification.Root,
	})

	local ProgressTrack = New("Frame", {
		Size = UDim2.new(1, -28, 0, 4),
		Position = UDim2.new(0, 14, 1, -12),
		BorderSizePixel = 0,
		BackgroundTransparency = 0.8,
		Parent = NewNotification.Root,
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local ProgressBar = New("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BorderSizePixel = 0,
		Parent = ProgressTrack,
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local RootMotor = Flipper.GroupMotor.new({
		Scale = 1,
		Offset = 60,
	})

	RootMotor:onStep(function(Values)
		NewNotification.Root.Position = UDim2.new(Values.Scale, Values.Offset, 0, 0)
	end)

	Creator.AddSignal(NewNotification.CloseButton.MouseButton1Click, function()
		NewNotification:Close()
	end)

	function NewNotification:Open()
		local ContentSize = NewNotification.LabelHolder.AbsoluteSize.Y
		NewNotification.Holder.Size = UDim2.new(1, 0, 0, 64 + ContentSize)

		RootMotor:setGoal({
			Scale = Spring(0, { frequency = 5 }),
			Offset = Spring(0, { frequency = 5 }),
		})
	end

	function NewNotification:Close()
		if not NewNotification.Closed then
			NewNotification.Closed = true
			task.spawn(function()
				RootMotor:setGoal({
					Scale = Spring(1, { frequency = 5 }),
					Offset = Spring(60, { frequency = 5 }),
				})
				task.wait(0.4)
				NewNotification.Holder:Destroy()
			end)
		end
	end

	NewNotification:Open()
	if Config.Duration then
		local Tween = TweenService:Create(ProgressBar, TweenInfo.new(Config.Duration, Enum.EasingStyle.Linear), {
			Size = UDim2.new(0, 0, 1, 0),
		})
		Tween:Play()

		task.delay(Config.Duration, function()
			NewNotification:Close()
		end)
	else
		ProgressTrack.Visible = false
	end
	return NewNotification
end

return Notification

end,[12]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(12)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, ScrollFrame, Config, InheritedAccent)
	Config = Config or {}
	local Gap = Config.Gap or 6
	local Weights = Config.Weights -- optional e.g. { 0.65, 0.35 }
	local RowAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.Color) or InheritedAccent

	local RowLayout = New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, Gap),
	})

	local RowFrame = New("Frame", {
		Name = "Row",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Parent = Parent,
	}, {
		RowLayout,
	})

	Creator.ApplyOrder(Parent, RowFrame, Config)

	local function Reflow()
		local Items = Creator.GetOrderedChildren(RowFrame)
		local Count = #Items
		if Count == 0 then
			return
		end

		local TotalGap = (Count - 1) * Gap

		-- Compute normalized weights if provided, otherwise equal split
		local WeightSum = 0
		if type(Weights) == "table" and #Weights >= Count then
			for i = 1, Count do
				WeightSum = WeightSum + (tonumber(Weights[i]) or 1)
			end
		end

		for i, Child in ipairs(Items) do
			local Ratio
			if WeightSum > 0 then
				Ratio = (tonumber(Weights[i]) or 1) / WeightSum
			else
				Ratio = 1 / Count
			end
			local OffsetAdjust = -math.floor(TotalGap * Ratio + 0.5)
			Child.Size = UDim2.new(Ratio, OffsetAdjust, 0, 0)
		end
	end

	Creator.AddSignal(RowFrame.ChildAdded, function()
		task.defer(Reflow)
	end)
	Creator.AddSignal(RowFrame.ChildRemoved, function()
		task.defer(Reflow)
	end)

	local Row = {
		Type = "Row",
		Root = RowFrame,
		Container = RowFrame,
		ScrollFrame = ScrollFrame,
		AccentColor = RowAccent,
		Reflow = Reflow,
	}

	function Row:Destroy()
		RowFrame:Destroy()
	end

	Creator.AttachOrderMethods(Row, RowFrame)

	return Row
end

end,[13]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(13)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New

return function(Title, Parent, Justify, Config)
	Config = Config or {}
	local Section = {}

	local JustifyMap = {
		Left = "Left",
		Center = "Center",
		Right = "Right",
	}

	Justify = JustifyMap[Justify] or JustifyMap.Left

	-- Section-level accent color (themes the header AND every child element inside this section — clean, no vertical bar!)
	local AccentColor = Creator.ResolveColor(Config.Accent or Config.AccentColor or Config.ThemeColor or Config.Color)
	local CustomTitleColor = Creator.ResolveColor(Config.TitleColor) or AccentColor

	Section.AccentColor = AccentColor

	Section.Layout = New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	Section.Container = New("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 1,
	}, {
		Section.Layout,
	})

	Section.TitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		TextTransparency = 0,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 16,
		TextXAlignment = Justify,
		TextYAlignment = "Center",
		Size = UDim2.new(1, -12, 0, 22),
		Position = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	if CustomTitleColor then
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", CustomTitleColor, "Text")
	end

	Section.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 0,
		Parent = Parent,
	}, {
		Section.TitleLabel,
		Section.Container,
	})

	Creator.ApplyOrder(Parent, Section.Root, Config)

	function Section:SetTitle(NewTitle)
		Section.TitleLabel.Text = NewTitle
	end

	function Section:SetTitleColor(Color)
		Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", Color, "Text")
	end

	function Section:SetAccent(Color)
		local resolved = Creator.ResolveColor(Color)
		Section.AccentColor = resolved
		if resolved then
			Creator.ApplyCustomColor(Section.TitleLabel, "TextColor3", resolved, "Text")
		end
	end

	function Section:Destroy()
		if Section.Root then
			Section.Root:Destroy()
		end
	end

	Creator.AttachOrderMethods(Section, Section.Root)

	Creator.AddSignal(Section.Layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Section.Container.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y)
		Section.Root.Size = UDim2.new(1, 0, 0, Section.Layout.AbsoluteContentSize.Y + 32)
	end)
	return Section
end

end,[14]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(14)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local TabModule = {
	Window = nil,
	Tabs = {},
	Containers = {},
	PageTweens = {},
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

-- Preserves exact original hue when selected, boosts vibrancy in its own color on hover (never washes out to white!),
-- and supports always-colored or custom inactive/active tab icons.
local function ApplyLabelGlow(Label, IconFrame, InitialLabel, CustomTitleColor, CustomIconColor, State, Instant, Options)
	Options = Options or {}
	local AlwaysColorIcon = Options.AlwaysColorIcon == true
	local InactiveIconColor = Options.InactiveIconColor
	local ActiveIconColor = Options.ActiveIconColor
	local info = Creator.Motion.Fast

	if Label then
		if CustomTitleColor then
			local targetColor
			local targetTrans
			if State == "selected" then
				-- Exact original color at full opacity!
				targetColor = CustomTitleColor
				targetTrans = 0
			elseif State == "hover" then
				-- Brighter & slightly more vivid in its OWN hue (no white wash-out!)
				targetColor = Creator.BoostColor(CustomTitleColor, 1.12, 1.16)
				targetTrans = 0
			else
				-- Slightly calmer version of its own hue when unselected
				targetColor = Creator.BoostColor(CustomTitleColor, 0.92, 0.80)
				targetTrans = 0.16
			end
			if Instant then
				Label.TextColor3 = targetColor
				Label.TextTransparency = targetTrans
			else
				Creator.Tween(Label, { TextColor3 = targetColor, TextTransparency = targetTrans }, info)
			end
		else
			local tag = (State == "selected" or State == "hover") and "Text" or "SubText"
			if Creator.Registry[Label] then
				Creator.Registry[Label].Properties.TextColor3 = tag
			end
			local targetColor = Creator.GetThemeProperty(tag)
			if Instant then
				Label.TextColor3 = targetColor
				Label.TextTransparency = 0
			else
				Creator.Tween(Label, { TextColor3 = targetColor, TextTransparency = 0 }, info)
			end
		end
	end

	if InitialLabel then
		if CustomTitleColor then
			local targetColor = State == "selected" and CustomTitleColor
				or (State == "hover" and Creator.BoostColor(CustomTitleColor, 1.12, 1.16) or Creator.BoostColor(CustomTitleColor, 0.92, 0.80))
			InitialLabel.TextColor3 = targetColor
			InitialLabel.TextTransparency = State == "idle" and 0.16 or 0
		else
			local tag = State == "selected" and "Accent" or (State == "hover" and "Text" or "SubText")
			Creator.OverrideTag(InitialLabel, { TextColor3 = tag })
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
			local targetColor
			local targetTrans
			if State == "selected" then
				targetColor = resolvedIcon
				targetTrans = 0
			elseif State == "hover" then
				targetColor = Creator.BoostColor(resolvedIcon, 1.12, 1.16)
				targetTrans = 0
			else
				targetColor = InactiveIconColor and resolvedIcon or Creator.BoostColor(resolvedIcon, 0.92, 0.82)
				targetTrans = InactiveIconColor and 0 or 0.18
			end
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = nil
			end
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = targetTrans
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, info)
			end
		elseif AlwaysColorIcon then
			-- Window-wide or per-tab colored icons even when unselected (uses theme Accent!)
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = "Accent"
			end
			local accent = Creator.GetThemeProperty("Accent")
			local targetColor = State == "selected" and accent
				or (State == "hover" and Creator.BoostColor(accent, 1.10, 1.15) or Creator.BoostColor(accent, 0.92, 0.84))
			local targetTrans = State == "idle" and 0.22 or 0
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = targetTrans
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = targetTrans }, info)
			end
		else
			local tag = State == "selected" and "Accent" or (State == "hover" and "Text" or "SubText")
			if Creator.Registry[IconFrame] then
				Creator.Registry[IconFrame].Properties.ImageColor3 = tag
			end
			local targetColor = Creator.GetThemeProperty(tag)
			if Instant then
				IconFrame.ImageColor3 = targetColor
				IconFrame.ImageTransparency = 0
			else
				Creator.Tween(IconFrame, { ImageColor3 = targetColor, ImageTransparency = 0 }, info)
			end
		end
	end
end

function TabModule:Init(Window)
	TabModule.Window = Window
	TabModule.Tabs = {}
	TabModule.Containers = {}
	TabModule.PageTweens = {}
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
	end

	return TabModule
end

function TabModule:_CancelPageTween(Page)
	local tw = TabModule.PageTweens[Page]
	if tw then
		pcall(function() tw:Cancel() end)
		TabModule.PageTweens[Page] = nil
	end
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
	local relX = btn.AbsolutePosition.X - Window.TopTabButtonHolder.AbsolutePosition.X
	local width = btn.AbsoluteSize.X
	if width <= 0 then
		return
	end

	local pillProps = {
		Position = UDim2.fromOffset(relX, 6),
		Size = UDim2.fromOffset(width, 32),
		BackgroundTransparency = 0,
	}

	if Instant or Creator.IsReducedMotion() then
		Window.TopTabPill.Position = pillProps.Position
		Window.TopTabPill.Size = pillProps.Size
		Window.TopTabPill.BackgroundTransparency = 0
	else
		Creator.Tween(Window.TopTabPill, pillProps, TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
	end
end

function TabModule:_UpdateSidebarIndicator(Instant)
	local Window = TabModule.Window
	if not Window or Window.TabPosition == "Top" or not Window.SidebarIndicator then
		return
	end
	local SelectedTab = TabModule.Tabs[TabModule.SelectedTab]
	if not SelectedTab or not SelectedTab.Frame or not Window.InnerFrame then
		return
	end

	local tabFrame = SelectedTab.Frame
	local relY = tabFrame.AbsolutePosition.Y - Window.InnerFrame.AbsolutePosition.Y + tabFrame.AbsoluteSize.Y / 2
	local targetX = Window.SidebarCollapsed and 10 or 15
	local targetColor = SelectedTab.CustomIconColor or SelectedTab.CustomTitleColor or Creator.GetThemeProperty("Accent")

	if Creator.Registry[Window.SidebarIndicator] then
		Creator.Registry[Window.SidebarIndicator].Properties.BackgroundColor3 = (SelectedTab.CustomIconColor or SelectedTab.CustomTitleColor) and nil or "Accent"
	end

	local props = {
		Position = UDim2.fromOffset(targetX, relY),
		BackgroundTransparency = 0,
		BackgroundColor3 = targetColor,
	}

	if Instant or Creator.IsReducedMotion() then
		Window.SidebarIndicator.Position = props.Position
		Window.SidebarIndicator.BackgroundTransparency = 0
		Window.SidebarIndicator.BackgroundColor3 = targetColor
	else
		Creator.Tween(Window.SidebarIndicator, props, TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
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
		TabModule:_UpdateSidebarIndicator(false)
	end)
end

function TabModule:New(Title, Icon, Parent, TabConfig)
	TabConfig = TabConfig or {}
	local Library = require(Root)
	local Window = TabModule.Window
	local Elements = Library.Elements

	TabModule.TabCount = TabModule.TabCount + 1
	local TabIndex = TabModule.TabCount

	local IsTopMode = Window.TabPosition == "Top"
	local IsIconOnly = (not IsTopMode) and (Window.SidebarCollapsed or Window.TabStyle == "Icons")

	local ResolvedTitleColor = Creator.ResolveColor(TabConfig.TitleColor)
	-- If TitleColor is set and IconColor isn't explicitly false, inherit TitleColor so icon matches the tab color!
	local ResolvedIconColor = Creator.ResolveColor(TabConfig.IconColor)
		or (TabConfig.IconColor ~= false and ResolvedTitleColor or nil)

	local Tab = {
		Selected = false,
		Index = TabIndex,
		Name = Title,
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
			IconFrame.ZIndex = 3
		elseif IconObject and IconObject.IconFrame then
			IconObject.IconFrame:Destroy()
		end
	end

	-- Fallback 1-letter initial when sidebar is collapsed and a tab has no icon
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
		ZIndex = 3,
		ThemeTag = not Tab.CustomTitleColor and {
			TextColor3 = "SubText",
		} or nil,
		TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
	}) or nil

	local LabelOffset = IconFrame and 38 or 14
	local LabelRightPadding = 10
	local TextLabel

	if IsTopMode then
		TextLabel = New("TextLabel", {
			Text = Title,
			RichText = true,
			TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
			TextTransparency = Tab.CustomTitleColor and 0.28 or 0,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 3,
			ThemeTag = not Tab.CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local TopBtnChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			TextLabel,
		}
		if IconFrame then
			IconFrame.LayoutOrder = 1
			table.insert(TopBtnChildren, IconFrame)
		end

		Tab.Frame = New("TextButton", {
			Name = "TopTab_" .. tostring(Title),
			Size = UDim2.new(0, 0, 0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			ZIndex = 3,
			Parent = Parent,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, TopBtnChildren)
	else
		if IconFrame then
			IconFrame.AnchorPoint = IsIconOnly and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = IsIconOnly and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 14, 0.5, 0)
		end

		TextLabel = New("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, LabelOffset, 0.5, 0),
			Text = Title,
			RichText = true,
			TextColor3 = Tab.CustomTitleColor or Color3.fromRGB(238, 238, 245),
			TextTransparency = Tab.CustomTitleColor and 0.28 or 0,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 15,
			TextXAlignment = "Left",
			TextYAlignment = "Center",
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0),
			BackgroundTransparency = 1,
			Visible = not IsIconOnly,
			ZIndex = 3,
			ThemeTag = not Tab.CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local LeftChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 10) }),
			TextLabel,
		}
		if IconFrame then table.insert(LeftChildren, IconFrame) end
		if InitialLabel then table.insert(LeftChildren, InitialLabel) end

		Tab.Frame = New("TextButton", {
			Name = "Tab_" .. tostring(Title),
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = TabIndex,
			Parent = Parent,
			ThemeTag = {
				BackgroundColor3 = "SelectedTabBackground",
			},
		}, LeftChildren)
	end

	Tab.TextLabel = TextLabel
	Tab.IconFrame = IconFrame
	Tab.InitialLabel = InitialLabel
	Tab.Hovered = false

	local function UpdateTextLabelSize()
		if IsTopMode or not TextLabel then return end
		if Tab.Badge and Tab.Badge.Frame and Tab.Badge.Frame.Visible then
			local BadgeWidth = Tab.Badge.Frame.AbsoluteSize.X
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding - BadgeWidth - 6, 1, 0)
		else
			TextLabel.Size = UDim2.new(1, -LabelOffset - LabelRightPadding, 1, 0)
		end
	end

	function Tab:_ApplyCollapsedState(Collapsed)
		if IsTopMode then return end
		if TextLabel then
			TextLabel.Visible = not Collapsed
		end
		if Tab.Badge and Tab.Badge.Frame then
			Tab.Badge.Frame.Visible = not Collapsed
		end
		if IconFrame then
			IconFrame.AnchorPoint = Collapsed and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5)
			IconFrame.Position = Collapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 14, 0.5, 0)
		end
		if InitialLabel then
			InitialLabel.Visible = Collapsed
		end
		UpdateTextLabelSize()
	end

	Tab.PageFrame = New("Frame", {
		Name = "TabPage_" .. tostring(TabIndex),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ClipsDescendants = true,
		Parent = Window.ContainerHolder,
	})

	local ContainerLayout = New("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local TabTitleLabel = New("TextLabel", {
		RichText = true,
		Text = Title,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = 22,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		LayoutOrder = -10000,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})
	if Tab.CustomHeaderColor then
		Creator.ApplyCustomColor(TabTitleLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
	end
	Tab.HeaderLabel = TabTitleLabel

	Tab.ContainerFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -16),
		Position = UDim2.fromOffset(0, 8),
		BackgroundTransparency = 1,
		Parent = Tab.PageFrame,
		Visible = true,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 0.85,
		ScrollBarThickness = 3,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		ContainerLayout,
		TabTitleLabel,
		New("UIPadding", {
			PaddingRight = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 2),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 12),
		}),
	})

	Creator.AddSignal(ContainerLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Tab.ContainerFrame.CanvasSize = UDim2.new(0, 0, 0, ContainerLayout.AbsoluteContentSize.Y + 24)
	end)

	Tab.Motor, Tab.SetTransparency = Creator.SpringMotor(1, Tab.Frame, "BackgroundTransparency")

	Creator.AddSignal(Tab.Frame.MouseEnter, function()
		Tab.Hovered = true
		if not Tab.Selected then
			Tab.SetTransparency(0.93)
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "hover", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode and (Window.SidebarCollapsed or Window.TabStyle == "Icons") then
			Window:ShowTabTooltip(Tab.Frame, Title)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseLeave, function()
		Tab.Hovered = false
		if not Tab.Selected then
			Tab.SetTransparency(1)
			ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, "idle", false, GetTabGlowOpts(Tab))
		end
		if not IsTopMode then
			Window:HideTabTooltip()
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Down, function()
		if not Tab.Selected then
			Tab.SetTransparency(0.88)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Up, function()
		if not Tab.Selected then
			Tab.SetTransparency(Tab.Hovered and 0.93 or 1)
		end
	end)

	Creator.AddSignal(Tab.Frame.MouseButton1Click, function()
		TabModule:SelectTab(TabIndex)
	end)

	if IsTopMode then
		Creator.AddSignal(Tab.Frame:GetPropertyChangedSignal("AbsoluteSize"), function()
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
		if Tab.HeaderLabel then
			Creator.ApplyCustomColor(Tab.HeaderLabel, "TextColor3", Color, "Text")
		end
		if Tab.SubTabHeaderLabel then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Color, "Text")
		end
	end

	function Tab:SetIconColor(Color)
		Tab.CustomIconColor = Creator.ResolveColor(Color)
		ApplyLabelGlow(TextLabel, IconFrame, InitialLabel, Tab.CustomTitleColor, Tab.CustomIconColor, Tab.Selected and "selected" or (Tab.Hovered and "hover" or "idle"), true, GetTabGlowOpts(Tab))
	end

	-- Apply initial idle visual state cleanly (so colored/always-colored icons render immediately before any click!)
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

	----------------------------------------------------------------
	-- SUBTABS (Borderless Segmented Pill Bar — Non-Overlapping Horizontal Push!)
	----------------------------------------------------------------
	local SubTabTweens = {}
	local function CancelSubTween(Frame)
		local tw = SubTabTweens[Frame]
		if tw then
			pcall(function() tw:Cancel() end)
			SubTabTweens[Frame] = nil
		end
	end

	local function EnsureSubTabShell()
		if Tab.HasSubTabs then
			return
		end
		Tab.HasSubTabs = true
		Tab.ContainerFrame.Visible = false

		Tab.SubTabHeaderLabel = New("TextLabel", {
			Name = "TabFixedHeader",
			RichText = true,
			Text = Title,
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 21,
			TextXAlignment = "Left",
			TextYAlignment = "Center",
			Size = UDim2.new(1, -10, 0, 26),
			Position = UDim2.fromOffset(2, 10),
			BackgroundTransparency = 1,
			Parent = Tab.PageFrame,
			ThemeTag = {
				TextColor3 = "Text",
			},
		})
		if Tab.CustomHeaderColor then
			Creator.ApplyCustomColor(Tab.SubTabHeaderLabel, "TextColor3", Tab.CustomHeaderColor, "Text")
		end

		Tab.SubTabPill = New("Frame", {
			Name = "ActivePill",
			Size = UDim2.fromOffset(0, 30),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 0,
			ZIndex = 1,
			ThemeTag = {
				BackgroundColor3 = "SubTabActive",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})

		Tab.SubTabListLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		})

		Tab.SubTabButtonHolder = New("Frame", {
			Name = "Buttons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
			}),
			Tab.SubTabListLayout,
		})

		Tab.SubTabScroll = New("ScrollingFrame", {
			Name = "SubTabScroll",
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.fromOffset(3, 3),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ClipsDescendants = true,
		}, {
			Tab.SubTabPill,
			Tab.SubTabButtonHolder,
		})

		Tab.SubTabBarFrame = New("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, -10, 0, 40),
			Position = UDim2.fromOffset(2, 42),
			BackgroundTransparency = 0.04,
			ClipsDescendants = false,
			Parent = Tab.PageFrame,
			ThemeTag = {
				BackgroundColor3 = "SubTabBackground",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 11) }),
			Tab.SubTabScroll,
		})

		Creator.AddSignal(Tab.SubTabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)
		Creator.AddSignal(Tab.SubTabBarFrame:GetPropertyChangedSignal("AbsoluteSize"), function()
			Tab:_UpdateSubTabPill(true)
		end)

		Tab.SubTabContentHolder = New("Frame", {
			Name = "SubTabContentHolder",
			Size = UDim2.new(1, 0, 1, -92),
			Position = UDim2.fromOffset(0, 90),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = Tab.PageFrame,
		})
	end

	function Tab:_UpdateSubTabPill(Instant)
		local Active = Tab.SelectedSubTab
		if not Active or not Tab.SubTabPill or not Active.Button then
			return
		end
		local btn = Active.Button
		local relX = btn.AbsolutePosition.X - Tab.SubTabButtonHolder.AbsolutePosition.X
		local width = btn.AbsoluteSize.X
		if width <= 0 then
			return
		end

		local pillTargetColor = Active.PillColor or Creator.GetThemeProperty("SubTabActive")
		if Creator.Registry[Tab.SubTabPill] then
			Creator.Registry[Tab.SubTabPill].Properties.BackgroundColor3 = Active.PillColor and nil or "SubTabActive"
		end

		if Instant or Creator.IsReducedMotion() then
			Tab.SubTabPill.Position = UDim2.fromOffset(relX, 2)
			Tab.SubTabPill.Size = UDim2.fromOffset(width, 30)
			Tab.SubTabPill.BackgroundColor3 = pillTargetColor
		else
			Creator.Tween(Tab.SubTabPill, {
				Position = UDim2.fromOffset(relX, 2),
				Size = UDim2.fromOffset(width, 30),
				BackgroundColor3 = pillTargetColor,
			}, TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))
		end
	end

	local SubTabSwitchToken = 0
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

		SubTabSwitchToken = SubTabSwitchToken + 1
		local myToken = SubTabSwitchToken

		local prevSub = Tab.SelectedSubTab
		local prevIndex = prevSub and prevSub.Index or 0
		Tab.SelectedSubTab = SubTabObj

		local dir = (SubTabObj.Index >= prevIndex) and 1 or -1
		local reduced = Instant or Creator.IsReducedMotion() or prevIndex == 0 or not prevSub
		local slideInfo = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		for _, other in ipairs(Tab.SubTabOrder) do
			local isActive = (other == SubTabObj)
			other.Selected = isActive
			if other.Button then
				other.Button.BackgroundTransparency = 1
			end
			if other.Label then
				other.Label.FontFace = Creator.Font(isActive and Enum.FontWeight.Bold or Enum.FontWeight.SemiBold)
			end
			ApplyLabelGlow(other.Label, other.IconFrame, nil, other.CustomTitleColor, other.CustomIconColor, isActive and "selected" or "idle", Instant, {
				AlwaysColorIcon = other.AlwaysColorIcon,
				InactiveIconColor = other.InactiveIconColor,
				ActiveIconColor = other.ActiveIconColor,
			})

			CancelSubTween(other.ContainerFrame)
			if isActive then
				other.ContainerFrame.Visible = true
				if not reduced then
					-- Edge-to-edge non-overlapping horizontal push: [1*dir -> 0]
					other.ContainerFrame.Position = UDim2.fromScale(dir, 0)
					SubTabTweens[other.ContainerFrame] = Creator.Tween(other.ContainerFrame, {
						Position = UDim2.fromScale(0, 0),
					}, slideInfo)
				else
					other.ContainerFrame.Position = UDim2.fromScale(0, 0)
				end
			elseif other == prevSub and not reduced then
				-- Old page slides completely out edge-to-edge: [0 -> -1*dir]
				other.ContainerFrame.Position = UDim2.fromScale(0, 0)
				local exitTw = Creator.Tween(other.ContainerFrame, {
					Position = UDim2.fromScale(-dir, 0),
				}, slideInfo)
				SubTabTweens[other.ContainerFrame] = exitTw
				if exitTw then
					exitTw.Completed:Connect(function()
						if Tab.SelectedSubTab ~= other then
							other.ContainerFrame.Visible = false
							other.ContainerFrame.Position = UDim2.fromScale(0, 0)
						end
					end)
				end
			else
				other.ContainerFrame.Visible = false
				other.ContainerFrame.Position = UDim2.fromScale(0, 0)
			end
		end

		task.delay(0.38, function()
			if myToken == SubTabSwitchToken then
				for _, other in ipairs(Tab.SubTabOrder) do
					other.ContainerFrame.Visible = (other == Tab.SelectedSubTab)
					if other == Tab.SelectedSubTab then
						other.ContainerFrame.Position = UDim2.fromScale(0, 0)
					end
				end
			end
		end)

		task.defer(function()
			Tab:_UpdateSubTabPill(Instant)
		end)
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
		end

		local SubLabel = New("TextLabel", {
			RichText = true,
			Text = SubTitle,
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			TextSize = 14,
			TextColor3 = CustomTitleColor or Color3.fromRGB(174, 174, 184),
			TextTransparency = CustomTitleColor and 0.28 or 0,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
			ThemeTag = not CustomTitleColor and {
				TextColor3 = "SubText",
			} or nil,
		})

		local ButtonChildren = {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			SubLabel,
		}
		if SubIconFrame then
			table.insert(ButtonChildren, SubIconFrame)
		end

		local SubButton = New("TextButton", {
			Name = "SubTab_" .. SubTitle,
			Size = UDim2.new(0, 0, 0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = SubIndex,
			ZIndex = 3,
			Parent = Tab.SubTabButtonHolder,
			ThemeTag = {
				BackgroundColor3 = "Hover",
			},
		}, ButtonChildren)

		local SubLayout = New("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})

		local SubContainerFrame = New("ScrollingFrame", {
			Name = "SubTabContent_" .. SubTitle,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
			BackgroundTransparency = 1,
			Parent = Tab.SubTabContentHolder,
			Visible = false,
			BottomImage = "rbxassetid://6889812791",
			MidImage = "rbxassetid://6889812721",
			TopImage = "rbxassetid://6276641225",
			ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
			ScrollBarImageTransparency = 0.85,
			ScrollBarThickness = 3,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, {
			SubLayout,
			New("UIPadding", {
				PaddingRight = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 2),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 12),
			}),
		})

		Creator.AddSignal(SubLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			SubContainerFrame.CanvasSize = UDim2.new(0, 0, 0, SubLayout.AbsoluteContentSize.Y + 20)
		end)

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

		Creator.AddSignal(SubButton.MouseEnter, function()
			SubTab.Hovered = true
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "hover", false, GetSubGlowOpts())
			end
		end)

		Creator.AddSignal(SubButton.MouseLeave, function()
			SubTab.Hovered = false
			SubButton.BackgroundTransparency = 1
			if not SubTab.Selected then
				ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", false, GetSubGlowOpts())
			end
		end)

		ApplyLabelGlow(SubLabel, SubIconFrame, nil, SubTab.CustomTitleColor, SubTab.CustomIconColor, "idle", true, GetSubGlowOpts())

		Creator.AddSignal(SubButton.MouseButton1Click, function()
			SubButton.BackgroundTransparency = 1
			Tab:SelectSubTab(SubTab)
		end)

		Creator.AddSignal(SubButton:GetPropertyChangedSignal("AbsoluteSize"), function()
			if SubTab.Selected then
				Tab:_UpdateSubTabPill(true)
			end
		end)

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

	function Tab:AddBadge(Config)
		if self.Badge then
			self.Badge:Destroy()
		end

		Config = Config or {}

		local BgColor = Config.Color
		local TextColor = Config.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"

		if not UseTheme and not TextColor then
			if IsGradient then
				local Total = 0
				local Keypoints = BgColor.Keypoints
				for _, Keypoint in ipairs(Keypoints) do
					local C = Keypoint.Value
					Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
				end
				TextColor = (Total / #Keypoints) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
			else
				TextColor = Creator.GetLuminance(BgColor) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
			end
		end

		local Children = {
			New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
			}),
			New("UIListLayout", {
				Padding = UDim.new(0, 3),
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		}

		if IsGradient then
			table.insert(Children, New("UIGradient", {
				Color = BgColor,
				Rotation = Config.Rotation or 0,
			}))
		end

		if Config.Icon then
			local IconObject = Icons.Image({
				Icon = Config.Icon,
				Size = UDim2.fromOffset(10, 10),
				Colors = { TextColor or (UseTheme and "Accent") or Color3.fromRGB(255, 255, 255) },
			})
			table.insert(Children, IconObject.IconFrame)
		end

		local LabelColor, LabelThemeTag
		if TextColor then
			LabelColor = TextColor
			LabelThemeTag = nil
		elseif UseTheme then
			LabelColor = Creator.GetThemeProperty("Accent")
			LabelThemeTag = { TextColor3 = "Accent" }
		else
			LabelColor = Color3.fromRGB(255, 255, 255)
			LabelThemeTag = nil
		end

		table.insert(Children, New("TextLabel", {
			Text = Config.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 11,
			TextColor3 = LabelColor,
			ThemeTag = LabelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
		}))

		local TagProps = {
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			Parent = self.Frame,
			Visible = not IsIconOnly,
		}
		if IsTopMode then
			TagProps.LayoutOrder = 3
		else
			TagProps.AnchorPoint = Vector2.new(1, 0.5)
			TagProps.Position = UDim2.new(1, -8, 0.5, 0)
		end

		if UseTheme then
			TagProps.BackgroundColor3 = Creator.GetThemeProperty("Accent")
			TagProps.BackgroundTransparency = 0.85
			TagProps.ThemeTag = { BackgroundColor3 = "Accent" }
		else
			TagProps.BackgroundColor3 = IsGradient and Color3.fromRGB(255, 255, 255) or BgColor
			TagProps.BackgroundTransparency = Config.BackgroundTransparency or 0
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
			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.Text = Text
			end
		end

		function Tag:SetColor(ColorData)
			local TargetColor = typeof(ColorData) == "table" and ColorData.Color or ColorData
			if not TargetColor then return end
			local IsColorSequence = typeof(TargetColor) == "ColorSequence"
			local Gradient = TagFrame:FindFirstChildOfClass("UIGradient")
			local ComputedTextColor = Color3.fromRGB(255, 255, 255)

			if IsColorSequence then
				local Total = 0
				for _, kp in ipairs(TargetColor.Keypoints) do
					Total = Total + Creator.GetLuminance(kp.Value)
				end
				ComputedTextColor = (Total / #TargetColor.Keypoints) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
				if not Gradient then Gradient = New("UIGradient", { Parent = TagFrame }) end
				Gradient.Enabled = true
				Gradient.Color = TargetColor
				Gradient.Rotation = (typeof(ColorData) == "table" and ColorData.Rotation) or 0
				TagFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			else
				if Gradient then Gradient.Enabled = false end
				ComputedTextColor = Creator.GetLuminance(TargetColor) > 0.55 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(255, 255, 255)
				TagFrame.BackgroundColor3 = TargetColor
			end
			TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
			local BadgeLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if BadgeLabel then
				BadgeLabel.TextColor3 = ComputedTextColor
				if Creator.Registry[BadgeLabel] then Creator.Registry[BadgeLabel].Properties.TextColor3 = nil end
			end
			if Creator.Registry[TagFrame] then Creator.Registry[TagFrame].Properties.BackgroundColor3 = nil end
		end

		self.Badge = Tag
		Creator.AddSignal(TagFrame:GetPropertyChangedSignal("AbsoluteSize"), UpdateTextLabelSize)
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
	TabModule.SwitchToken = TabModule.SwitchToken + 1
	local myToken = TabModule.SwitchToken

	local IsTopMode = Window.TabPosition == "Top"
	local Reduced = Instant or Creator.IsReducedMotion() or PrevIndex == 0

	for _, TabObject in next, TabModule.Tabs do
		TabObject.SetTransparency(1)
		TabObject.Selected = false
		if not IsTopMode then
			Creator.OverrideTag(TabObject.Frame, { BackgroundColor3 = "SelectedTabBackground" })
		end
		if TabObject.TextLabel then
			TabObject.TextLabel.FontFace = Creator.Font(Enum.FontWeight.SemiBold)
		end
		ApplyLabelGlow(TabObject.TextLabel, TabObject.IconFrame, TabObject.InitialLabel, TabObject.CustomTitleColor, TabObject.CustomIconColor, "idle", Instant, {
			AlwaysColorIcon = TabObject.AlwaysColorIcon,
			InactiveIconColor = TabObject.InactiveIconColor,
			ActiveIconColor = TabObject.ActiveIconColor,
		})
	end

	local SelectedTab = TabModule.Tabs[TargetIndex]
	SelectedTab.Selected = true

	if not IsTopMode then
		Creator.OverrideTag(SelectedTab.Frame, { BackgroundColor3 = "Hover" })
		SelectedTab.SetTransparency(0.90)
	else
		SelectedTab.SetTransparency(1)
	end

	if SelectedTab.TextLabel then
		SelectedTab.TextLabel.FontFace = Creator.Font(Enum.FontWeight.Bold)
	end
	ApplyLabelGlow(SelectedTab.TextLabel, SelectedTab.IconFrame, SelectedTab.InitialLabel, SelectedTab.CustomTitleColor, SelectedTab.CustomIconColor, "selected", Instant, {
		AlwaysColorIcon = SelectedTab.AlwaysColorIcon,
		InactiveIconColor = SelectedTab.InactiveIconColor,
		ActiveIconColor = SelectedTab.ActiveIconColor,
	})

	if IsTopMode then
		task.defer(function()
			TabModule:_UpdateTopTabPill(Reduced)
		end)
	else
		task.defer(function()
			TabModule:_UpdateSidebarIndicator(Reduced)
		end)
	end

	-- Edge-to-edge NON-OVERLAPPING directional slide (0.34s Exponential Out):
	-- PrevPage slides [0 -> -1*Dir], ActivePage slides [+1*Dir -> 0]. Physically impossible to overlap!
	local ActivePage = TabModule.Containers[TargetIndex]
	local Dir = (TargetIndex >= PrevIndex) and 1 or -1
	local slideInfo = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

	for idx, Container in next, TabModule.Containers do
		TabModule:_CancelPageTween(Container)
		if idx ~= TargetIndex and Container ~= PrevPage then
			Container.Visible = false
			Container.Position = UDim2.fromScale(0, 0)
		end
	end

	if Reduced or not PrevPage or PrevPage == ActivePage then
		if PrevPage and PrevPage ~= ActivePage then
			PrevPage.Visible = false
			PrevPage.Position = UDim2.fromScale(0, 0)
		end
		ActivePage.Position = UDim2.fromScale(0, 0)
		ActivePage.Visible = true
	else
		local enterStart = IsTopMode and UDim2.fromScale(Dir, 0) or UDim2.fromScale(0, Dir)
		local exitTarget = IsTopMode and UDim2.fromScale(-Dir, 0) or UDim2.fromScale(0, -Dir)

		PrevPage.Position = UDim2.fromScale(0, 0)
		PrevPage.Visible = true
		local exitTw = Creator.Tween(PrevPage, { Position = exitTarget }, slideInfo)
		TabModule.PageTweens[PrevPage] = exitTw
		if exitTw then
			exitTw.Completed:Connect(function()
				if TabModule.SelectedTab ~= PrevIndex and PrevPage then
					PrevPage.Visible = false
					PrevPage.Position = UDim2.fromScale(0, 0)
				end
			end)
		end

		ActivePage.Position = enterStart
		ActivePage.Visible = true
		TabModule.PageTweens[ActivePage] = Creator.Tween(ActivePage, { Position = UDim2.fromScale(0, 0) }, slideInfo)

		-- Automatic stuck-page recovery safety net
		task.delay(0.38, function()
			if myToken == TabModule.SwitchToken then
				for idx, Container in next, TabModule.Containers do
					Container.Visible = (idx == TabModule.SelectedTab)
					if idx == TabModule.SelectedTab then
						Container.Position = UDim2.fromScale(0, 0)
					end
				end
			end
		end)
	end

	if SelectedTab.HasSubTabs then
		task.defer(function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
		task.delay(0.05, function()
			SelectedTab:_UpdateSubTabPill(true)
		end)
	end
end

return TabModule

end,[15]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(15)
local TextService = game:GetService("TextService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local New = Creator.New

return function(Parent, Acrylic)
	Acrylic = Acrylic or false
	local Textbox = {}

	Textbox.Input = New("TextBox", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextColor3 = Color3.fromRGB(244, 244, 246),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(10, 0),
		ThemeTag = {
			TextColor3 = "Text",
			PlaceholderColor3 = "SubText",
		},
	})

	Textbox.Container = New("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -16, 1, 0),
	}, {
		Textbox.Input,
	})

	Textbox.Indicator = New("Frame", {
		Size = UDim2.new(1, -20, 0, 1),
		Position = UDim2.new(0.5, 0, 1, -1),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = Acrylic and 0.85 or 0.45,
		ThemeTag = {
			BackgroundColor3 = Acrylic and "InputIndicator" or "DialogInputLine",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	Textbox.Stroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = Acrylic and 0.45 or 0.55,
		ThemeTag = {
			Color = Acrylic and "InElementBorder" or "DialogButtonBorder",
		},
	})

	Textbox.Frame = New("Frame", {
		Size = UDim2.new(0, 0, 0, 32),
		BackgroundTransparency = Acrylic and 0.92 or 0,
		Parent = Parent,
		ThemeTag = {
			BackgroundColor3 = Acrylic and "Input" or "DialogInput",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		Textbox.Stroke,
		Textbox.Indicator,
		Textbox.Container,
	})

	local function MeasureTextWidth(subtext)
		local fontEnum = Textbox.Input.Font
		if fontEnum == Enum.Font.Unknown then
			fontEnum = Enum.Font.GothamMedium
		end
		local ok, size = pcall(function()
			return TextService:GetTextSize(
				subtext,
				Textbox.Input.TextSize,
				fontEnum,
				Vector2.new(math.huge, math.huge)
			)
		end)
		if ok and size then
			return size.X
		end
		return #subtext * (Textbox.Input.TextSize * 0.52)
	end

	local updatePending = false
	local function Update()
		updatePending = false
		local PADDING = 2
		local Reveal = Textbox.Container.AbsoluteSize.X

		if not Textbox.Input:IsFocused() or Textbox.Input.TextBounds.X <= Reveal - 2 * PADDING then
			Textbox.Input.Position = UDim2.new(0, PADDING, 0, 0)
		else
			local Cursor = Textbox.Input.CursorPosition
			if Cursor ~= -1 then
				local subtext = string.sub(Textbox.Input.Text, 1, Cursor - 1)
				local width = MeasureTextWidth(subtext)

				local CurrentCursorPos = Textbox.Input.Position.X.Offset + width
				if CurrentCursorPos < PADDING then
					Textbox.Input.Position = UDim2.fromOffset(PADDING - width, 0)
				elseif CurrentCursorPos > Reveal - PADDING - 1 then
					Textbox.Input.Position = UDim2.fromOffset(Reveal - width - PADDING - 1, 0)
				end
			end
		end
	end

	local function ScheduleUpdate()
		if not updatePending then
			updatePending = true
			task.defer(Update)
		end
	end

	task.spawn(Update)

	Creator.AddSignal(Textbox.Input:GetPropertyChangedSignal("Text"), ScheduleUpdate)
	Creator.AddSignal(Textbox.Input:GetPropertyChangedSignal("CursorPosition"), ScheduleUpdate)

	Creator.AddSignal(Textbox.Input.Focused, function()
		Update()
		Creator.Tween(Textbox.Indicator, {
			Size = UDim2.new(1, -14, 0, 2),
			BackgroundTransparency = 0,
		}, Creator.Motion.Smooth)
		Creator.Tween(Textbox.Stroke, { Transparency = 0.15 }, Creator.Motion.Smooth)
		Creator.OverrideTag(Textbox.Frame, { BackgroundColor3 = Acrylic and "InputFocused" or "DialogHolder" })
		Creator.OverrideTag(Textbox.Indicator, { BackgroundColor3 = "Accent" })
		Creator.OverrideTag(Textbox.Stroke, { Color = "Accent" })
	end)

	Creator.AddSignal(Textbox.Input.FocusLost, function()
		Update()
		Creator.Tween(Textbox.Indicator, {
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundTransparency = Acrylic and 0.85 or 0.45,
		}, Creator.Motion.Smooth)
		Creator.Tween(Textbox.Stroke, { Transparency = Acrylic and 0.45 or 0.55 }, Creator.Motion.Smooth)
		Creator.OverrideTag(Textbox.Frame, { BackgroundColor3 = Acrylic and "Input" or "DialogInput" })
		Creator.OverrideTag(Textbox.Indicator, { BackgroundColor3 = Acrylic and "InputIndicator" or "DialogInputLine" })
		Creator.OverrideTag(Textbox.Stroke, { Color = Acrylic and "InElementBorder" or "DialogButtonBorder" })
	end)

	return Textbox
end

end,[16]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(16)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local AddSignal = Creator.AddSignal

return function(Config)
	local TitleBar = {}

	TitleBar.TagsFrame = New("Frame", {
		Name = "Tags",
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		LayoutOrder = 3,
	}, {
		New("UIListLayout", {
			Padding = UDim.new(0, 6),
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	local Library = require(Root)

	local SubTitleBelow = Config.SubTitlePosition == "Below"
	local BarHeight = 40
	local ShowSidebarToggle = Config.Window
		and Config.Window.TabPosition == "Left"
		and Config.Window.SidebarCollapsible == true

	local SidebarToggleBtn = nil
	local SidebarToggleIcon = nil

	if ShowSidebarToggle then
		local initialIcon = Config.Window.SidebarCollapsed and "lucide:panel-left-open" or "lucide:panel-left-close"
		local toggleIconObj = Icons.Image({
			Icon = initialIcon,
			Size = UDim2.fromOffset(15, 15),
			Colors = { "SubText" },
		})
		SidebarToggleIcon = toggleIconObj.IconFrame
		SidebarToggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		SidebarToggleIcon.Position = UDim2.fromScale(0.5, 0.5)

		SidebarToggleBtn = New("TextButton", {
			Name = "SidebarToggle",
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = 0,
			ThemeTag = {
				BackgroundColor3 = "Text",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 8) }),
			SidebarToggleIcon,
		})

		local stMotor, stSetTrans = Creator.SpringMotor(1, SidebarToggleBtn, "BackgroundTransparency")
		AddSignal(SidebarToggleBtn.MouseEnter, function()
			stSetTrans(0.91)
			Creator.OverrideTag(SidebarToggleIcon, { ImageColor3 = "Text" })
		end)
		AddSignal(SidebarToggleBtn.MouseLeave, function()
			stSetTrans(1, true)
			Creator.OverrideTag(SidebarToggleIcon, { ImageColor3 = "SubText" })
		end)
		AddSignal(SidebarToggleBtn.MouseButton1Down, function()
			stSetTrans(0.86)
		end)
		AddSignal(SidebarToggleBtn.MouseButton1Up, function()
			stSetTrans(0.91)
		end)
		AddSignal(SidebarToggleBtn.MouseButton1Click, function()
			if Config.Window and Config.Window.ToggleSidebar then
				Config.Window:ToggleSidebar()
			end
		end)
	end

	TitleBar.SidebarToggleButton = SidebarToggleBtn

	TitleBar.TitleLabel = New("TextLabel", {
		RichText = true,
		Text = Config.Title,
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		TextSize = Config.TitleSize or 17,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = SubTitleBelow and UDim2.new(0, 0, 0, 18) or UDim2.fromScale(0, 1),
		AutomaticSize = SubTitleBelow and Enum.AutomaticSize.X or Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})
	if Config.TitleColor then
		Creator.ApplyCustomColor(TitleBar.TitleLabel, "TextColor3", Config.TitleColor, "Text")
	end

	TitleBar.SubTitleLabel = New("TextLabel", {
		RichText = true,
		Text = Config.SubTitle or "",
		TextTransparency = Config.SubTitleColor and 0 or 0.35,
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = SubTitleBelow and 13 or 14,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = SubTitleBelow and UDim2.new(0, 0, 0, 14) or UDim2.fromScale(0, 1),
		AutomaticSize = SubTitleBelow and Enum.AutomaticSize.X or Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})
	if Config.SubTitleColor then
		Creator.ApplyCustomColor(TitleBar.SubTitleLabel, "TextColor3", Config.SubTitleColor, "SubText")
	end

	local function SetIconFrame(IconFrame, Icon)
		local IconLabel = Icons.Icon2(Icon)
		if IconLabel then
			local isrbxassetid = typeof(IconLabel) == "string" and string.find(IconLabel, "rbxassetid://")
			if isrbxassetid then
				IconFrame.Image = IconLabel
				IconFrame.ImageRectSize = Vector2.new(0, 0)
				IconFrame.ImageRectOffset = Vector2.new(0, 0)
			else
				IconFrame.Image = IconLabel[1] or ""
				if IconLabel[2] then
					IconFrame.ImageRectSize = IconLabel[2].ImageRectSize
					IconFrame.ImageRectOffset = IconLabel[2].ImageRectPosition
				end
			end
		end
	end

	local function BarButton(Icon, Pos, Parent, Callback, IsClose, IconSize)
		local Button = {
			Callback = Callback or function() end,
		}

		local IconObject = Icons.Image({
			Icon = Icon,
			Size = UDim2.fromOffset(IconSize or 14, IconSize or 14),
			Colors = { "Text" },
		})
		local IconFrame = IconObject.IconFrame
		IconFrame.Position = UDim2.fromScale(0.5, 0.5)
		IconFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		IconFrame.Name = "Icon"

		Button.SetIcon = function(NewIcon)
			SetIconFrame(IconFrame, NewIcon)
		end

		Button.Frame = New("TextButton", {
			Size = UDim2.new(0, 30, 1, -12),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
			Parent = Parent,
			Position = Pos,
			Text = "",
			ThemeTag = {
				BackgroundColor3 = "Text",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(1, 0), -- MD3 circular hover states
			}),
			IconFrame,
		})

		local Motor, SetTransparency = Creator.SpringMotor(1, Button.Frame, "BackgroundTransparency")

		if IsClose then
			AddSignal(Button.Frame.MouseEnter, function()
				Button.Frame.BackgroundColor3 = Color3.fromRGB(232, 17, 35)
				Button.Frame.Icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
				SetTransparency(0)
			end)
			AddSignal(Button.Frame.MouseLeave, function()
				SetTransparency(1, true)
				task.delay(0.15, function()
					if Button.Frame.BackgroundTransparency >= 0.99 then
						Button.Frame.BackgroundColor3 = Creator.GetThemeProperty("Text")
						Button.Frame.Icon.ImageColor3 = Creator.GetThemeProperty("Text")
					end
				end)
			end)
			AddSignal(Button.Frame.MouseButton1Down, function()
				Button.Frame.BackgroundColor3 = Color3.fromRGB(175, 10, 25)
				SetTransparency(0)
			end)
			AddSignal(Button.Frame.MouseButton1Up, function()
				Button.Frame.BackgroundColor3 = Color3.fromRGB(232, 17, 35)
				SetTransparency(0)
			end)
		else
			AddSignal(Button.Frame.MouseEnter, function()
				SetTransparency(0.92)
			end)
			AddSignal(Button.Frame.MouseLeave, function()
				SetTransparency(1, true)
			end)
			AddSignal(Button.Frame.MouseButton1Down, function()
				SetTransparency(0.88)
			end)
			AddSignal(Button.Frame.MouseButton1Up, function()
				SetTransparency(0.92)
			end)
		end

		AddSignal(Button.Frame.MouseButton1Click, Button.Callback)

		Button.SetCallback = function(Func)
			Button.Callback = Func
		end

		return Button
	end

	local LeftBarChildren = {
		New("UIListLayout", {
			Padding = UDim.new(0, 8),
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		New("Frame", {
			Size = SubTitleBelow and UDim2.new(0, 0, 1, -4) or UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
		}, {
			New("UIListLayout", {
				Padding = UDim.new(0, SubTitleBelow and 2 or 6),
				FillDirection = SubTitleBelow and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
			TitleBar.TitleLabel,
			TitleBar.SubTitleLabel,
		}),
		TitleBar.TagsFrame,
	}
	if SidebarToggleBtn then
		table.insert(LeftBarChildren, SidebarToggleBtn)
	end

	TitleBar.Frame = New("Frame", {
		Size = UDim2.new(1, 0, 0, BarHeight),
		BackgroundTransparency = 1,
		Parent = Config.Parent,
	}, {
		New("Frame", {
			Size = UDim2.new(1, -110, 1, 0),
			Position = UDim2.new(0, ShowSidebarToggle and 10 or 16, 0, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
		}, LeftBarChildren)
	})

	TitleBar.CloseButton = BarButton("lucide:x", UDim2.new(1, -4, 0, 4), TitleBar.Frame, function()
		Library.Window:Dialog({
			Title = "Close",
			Content = "Are you sure you want to unload the interface?",
			Buttons = {
				{
					Title = "Yes",
					Callback = function()
						Library:Destroy()
					end,
				},
				{
					Title = "No",
				},
			},
		})
	end, true)
	TitleBar.MaxButton = BarButton("lucide:square", UDim2.new(1, -38, 0, 4), TitleBar.Frame, function()
		Config.Window.Maximize(not Config.Window.Maximized)
	end, false, 12)
	TitleBar.MinButton = BarButton("lucide:minus", UDim2.new(1, -72, 0, 4), TitleBar.Frame, function()
		Library.Window:Minimize()
	end)

	function TitleBar:AddTag(Config)
		Config = Config or {}

		local BgColor = Config.Color
		local TextColor = Config.TextColor
		local UseTheme = (BgColor == nil)
		local IsGradient = typeof(BgColor) == "ColorSequence"
		local IsTransparent = Config.Transparent or Config.BackgroundTransparency == 1

		-- Automatically compute text contrast color for custom backgrounds
		if not UseTheme and not TextColor and not IsTransparent then
			if IsGradient then
				local Total = 0
				local Keypoints = BgColor.Keypoints
				for _, Keypoint in ipairs(Keypoints) do
					local C = Keypoint.Value
					Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
				end
				local AvgLuminance = Total / #Keypoints
				if AvgLuminance > 0.55 then
					TextColor = Color3.fromRGB(30, 30, 30)
				else
					TextColor = Color3.fromRGB(255, 255, 255)
				end
			else
				local r, g, b = BgColor.R, BgColor.G, BgColor.B
				local luminance = 0.299 * r + 0.587 * g + 0.114 * b
				if luminance > 0.55 then
					TextColor = Color3.fromRGB(30, 30, 30)
				else
					TextColor = Color3.fromRGB(255, 255, 255)
				end
			end
		end

		local Radius = math.clamp(Config.Radius or 4, 0, 10)



		local Children = {
			New("UICorner", {
				CornerRadius = UDim.new(0, Radius),
			}),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 6),
				PaddingRight = UDim.new(0, 6),
				PaddingTop = UDim.new(0, 3),
				PaddingBottom = UDim.new(0, 3),
			}),
			New("UIListLayout", {
				Padding = UDim.new(0, 4),
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		}

		if IsGradient and not IsTransparent then
			table.insert(Children, New("UIGradient", {
				Color = BgColor,
				Rotation = Config.Rotation or 0,
			}))
		end



		-- Only show icon if not transparent, or if explicitly requested to show on transparent
		if Config.Icon and (not IsTransparent or Config.ShowIconOnTransparent) then
			local IconObject = Icons.Image({
				Icon = Config.Icon,
				Size = UDim2.fromOffset(12, 12),
				Colors = { TextColor or (UseTheme and "Accent") or Color3.fromRGB(255, 255, 255) }
			})
			table.insert(Children, IconObject.IconFrame)
		end

		local LabelColor, LabelThemeTag
		local TextChildren = {}

		if IsTransparent then
			if IsGradient then
				LabelColor = Color3.fromRGB(255, 255, 255)
				LabelThemeTag = nil
				table.insert(TextChildren, New("UIGradient", {
					Color = BgColor,
					Rotation = Config.Rotation or 0,
				}))
			else
				LabelColor = BgColor or Creator.GetThemeProperty("Accent")
				LabelThemeTag = (BgColor == nil) and { TextColor3 = "Accent" } or nil
			end
		else
			if TextColor then
				LabelColor = TextColor
				LabelThemeTag = nil
			elseif UseTheme then
				LabelColor = Creator.GetThemeProperty("Accent")
				LabelThemeTag = { TextColor3 = "Accent" }
			else
				LabelColor = Color3.fromRGB(255, 255, 255)
				LabelThemeTag = nil
			end
		end

		table.insert(Children, New("TextLabel", {
			Text = Config.Title or "",
			FontFace = Creator.Font(Enum.FontWeight.Bold),
			TextSize = 13,
			TextColor3 = LabelColor,
			ThemeTag = LabelThemeTag,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
		}, TextChildren))

		local TagFrame
		if IsTransparent then
			TagFrame = New("Frame", {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				Parent = self.TagsFrame,
			}, Children)
		elseif UseTheme then
			-- Accent-tinted pill for default theme tags
			TagFrame = New("Frame", {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = Creator.GetThemeProperty("Accent"),
				BackgroundTransparency = 0.85,
				ThemeTag = {
					BackgroundColor3 = "Accent",
				},
				Parent = self.TagsFrame,
			}, Children)
		else
			TagFrame = New("Frame", {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = IsGradient and Color3.fromRGB(255, 255, 255) or BgColor,
				BackgroundTransparency = Config.BackgroundTransparency or 0,
				Parent = self.TagsFrame,
			}, Children)
		end

		local Tag = {
			Frame = TagFrame,
		}

		function Tag:Destroy()
			TagFrame:Destroy()
		end

		function Tag:SetTitle(Text)
			local TextLabel = TagFrame:FindFirstChildOfClass("TextLabel")
			if TextLabel then
				TextLabel.Text = Text
			end
		end

		function Tag:SetColor(ColorData)
			local TargetColor
			local Rotation = 0
			local IsColorSequence = false

			if typeof(ColorData) == "Color3" then
				TargetColor = ColorData
			elseif typeof(ColorData) == "ColorSequence" then
				TargetColor = ColorData
				IsColorSequence = true
			elseif typeof(ColorData) == "table" then
				TargetColor = ColorData.Color
				Rotation = ColorData.Rotation or 0
				IsColorSequence = typeof(TargetColor) == "ColorSequence"
			end

			if not TargetColor then return end

			local TextLabel = TagFrame:FindFirstChildOfClass("TextLabel")

			if IsTransparent then
				TagFrame.BackgroundTransparency = 1
				if TextLabel then
					local textGradient = TextLabel:FindFirstChildOfClass("UIGradient")
					if IsColorSequence then
						if not textGradient then
							textGradient = New("UIGradient", {
								Parent = TextLabel,
							})
						end
						textGradient.Enabled = true
						textGradient.Color = TargetColor
						textGradient.Rotation = Rotation
						TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
					else
						if textGradient then
							textGradient.Enabled = false
						end
						TextLabel.TextColor3 = TargetColor
					end
					if Creator.Registry[TextLabel] then
						Creator.Registry[TextLabel].Properties.TextColor3 = nil
					end
				end
			else
				local Gradient = TagFrame:FindFirstChildOfClass("UIGradient")
				local TextColor
				local StrokeColor

				if IsColorSequence then
					local Total = 0
					local Keypoints = TargetColor.Keypoints
					for _, Keypoint in ipairs(Keypoints) do
						local C = Keypoint.Value
						Total = Total + (0.299 * C.R + 0.587 * C.G + 0.114 * C.B)
					end
					local AvgLuminance = Total / #Keypoints

					if AvgLuminance > 0.55 then
						TextColor = Color3.fromRGB(30, 30, 30)
					else
						TextColor = Color3.fromRGB(255, 255, 255)
					end
					StrokeColor = TextColor

					if not Gradient then
						Gradient = New("UIGradient", {
							Parent = TagFrame,
						})
					end
					Gradient.Enabled = true
					Gradient.Color = TargetColor
					Gradient.Rotation = Rotation
					TagFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
				else
					if Gradient then
						Gradient.Enabled = false
					end

					local r, g, b = TargetColor.R, TargetColor.G, TargetColor.B
					local luminance = 0.299 * r + 0.587 * g + 0.114 * b
					if luminance > 0.55 then
						TextColor = Color3.fromRGB(30, 30, 30)
					else
						TextColor = Color3.fromRGB(255, 255, 255)
					end
					StrokeColor = TextColor

					TagFrame.BackgroundColor3 = TargetColor
					TagFrame.BackgroundTransparency = (typeof(ColorData) == "table" and ColorData.BackgroundTransparency) or 0
				end

				-- Update elements and detach ThemeTag updates to prevent overrides
				if TextLabel then
					TextLabel.TextColor3 = TextColor
					if Creator.Registry[TextLabel] then
						Creator.Registry[TextLabel].Properties.TextColor3 = nil
					end
				end

				local ImageLabel = TagFrame:FindFirstChildOfClass("ImageLabel")
				if ImageLabel then
					ImageLabel.ImageColor3 = TextColor
					if Creator.Registry[ImageLabel] then
						Creator.Registry[ImageLabel].Properties.ImageColor3 = nil
					end
				end



				if Creator.Registry[TagFrame] then
					Creator.Registry[TagFrame].Properties.BackgroundColor3 = nil
				end
			end
		end

		return Tag
	end

	function TitleBar:SetTitle(Text)
		if self.TitleLabel then
			self.TitleLabel.Text = Text
		end
	end

	function TitleBar:SetSubtitle(Text)
		if self.SubTitleLabel then
			self.SubTitleLabel.Text = Text
		end
	end

	function TitleBar:SetTitleColor(Color)
		Creator.ApplyCustomColor(self.TitleLabel, "TextColor3", Color, "Text")
	end

	function TitleBar:SetSubtitleColor(Color)
		if self.SubTitleLabel then
			self.SubTitleLabel.TextTransparency = Color and 0 or 0.4
			Creator.ApplyCustomColor(self.SubTitleLabel, "TextColor3", Color, "SubText")
		end
	end

	function TitleBar:UpdateSidebarToggleIcon(Collapsed)
		if SidebarToggleIcon then
			SetIconFrame(SidebarToggleIcon, Collapsed and "lucide:panel-left-open" or "lucide:panel-left-close")
		end
	end

	return TitleBar
end

end,[17]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(17)
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Camera = game:GetService("Workspace").CurrentCamera

local Root = script.Parent.Parent
local Flipper = require(Root.Packages.Flipper)
local Creator = require(Root.Creator)
local Acrylic = require(Root.Acrylic)
local Components = script.Parent

local Spring = Flipper.Spring.new
local Instant = Flipper.Instant.new
local New = Creator.New

return function(Config)
	local Library = require(Root)

	local TabPosition = (Config.TabPosition == "Top") and "Top" or "Left"
	local IsTopTabs = (TabPosition == "Top")
	local TopTabBarHeight = IsTopTabs and 44 or 0
	local BarOffset = TopTabBarHeight

	local TabStyle = Config.TabStyle or "Tabs"
	local ExpandedTabWidth = Config.TabWidth or (TabStyle == "Icons" and 44 or 144)
	local CollapsedTabWidth = 44
	local SidebarCollapsible = (not IsTopTabs) and (Config.SidebarCollapsible ~= false) and (TabStyle ~= "Icons")
	local SidebarCollapsed = (not IsTopTabs) and ((Config.SidebarCollapsed == true) or (TabStyle == "Icons"))
	local CurrentTabWidth = IsTopTabs and 0 or (SidebarCollapsed and CollapsedTabWidth or ExpandedTabWidth)

	local Window = {
		Minimized = false,
		Maximized = false,
		Size = Config.Size,
		CurrentPos = 0,
		TabWidth = CurrentTabWidth,
		ExpandedTabWidth = ExpandedTabWidth,
		CollapsedTabWidth = CollapsedTabWidth,
		TabStyle = TabStyle,
		TabPosition = TabPosition,
		SidebarCollapsible = SidebarCollapsible,
		SidebarCollapsed = SidebarCollapsed,
		ColoredTabIcons = Config.ColoredTabIcons == true,

		Position = UDim2.fromOffset(
			Camera.ViewportSize.X / 2 - Config.Size.X.Offset / 2,
			Camera.ViewportSize.Y / 2 - Config.Size.Y.Offset / 2
		),
	}

	local Dragging, DragInput, MousePos, StartPos = false
	local Resizing, ResizePos = false
	local MinimizeNotif = false

	Window.AcrylicPaint = Acrylic.AcrylicPaint()

	local ResizeStartFrame = New("Frame", {
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -20, 1, -20),
		ZIndex = 12,
	})

	-- TabHolder (Horizontal pill bar for Top mode — pure borderless pill, no horizontal underline; Vertical rail for Left mode)
	if IsTopTabs then
		Window.TopTabPill = New("Frame", {
			Name = "TopTabActivePill",
			Size = UDim2.fromOffset(0, 32),
			Position = UDim2.fromOffset(10, 6),
			BackgroundTransparency = 1,
			ZIndex = 1,
			ThemeTag = {
				BackgroundColor3 = "SubTabActive",
			},
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 9) }),
		})

		Window.TopTabListLayout = New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		})

		Window.TopTabButtonHolder = New("Frame", {
			Name = "TopTabButtons",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
			Window.TopTabListLayout,
		})

		Window.TabHolder = New("ScrollingFrame", {
			Name = "TopTabScroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			BorderSizePixel = 0,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ClipsDescendants = true,
		}, {
			Window.TopTabPill,
			Window.TopTabButtonHolder,
		})
	else
		Window.TabHolder = New("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 1,
			ScrollBarThickness = 0,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, {
			New("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			New("UIPadding", {
				PaddingLeft = UDim.new(0, 1),
				PaddingRight = UDim.new(0, 1),
				PaddingTop = UDim.new(0, 1),
				PaddingBottom = UDim.new(0, 1),
			}),
		})
	end

	local TabFrame = New("Frame", {
		Name = IsTopTabs and "TopTabFrame" or "SidebarTabFrame",
		Size = IsTopTabs
			and UDim2.new(1, 0, 0, TopTabBarHeight)
			or UDim2.new(0, Window.TabWidth, 1, -64),
		Position = IsTopTabs
			and UDim2.new(0, 0, 0, 40)
			or UDim2.new(0, SidebarCollapsed and 8 or 12, 0, 52),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, {
		Window.TabHolder,
	})
	Window.TabFrame = TabFrame

	Window.ContainerHolder = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})

	local function GetSidebarTotalWidth(tabW, collapsed)
		return tabW + (collapsed and 16 or 24)
	end

	local InitRailWidth = IsTopTabs and 0 or GetSidebarTotalWidth(Window.TabWidth, SidebarCollapsed)

	Window.ContainerCanvas = New("Frame", {
		Size = IsTopTabs
			and UDim2.new(1, -24, 1, -(42 + BarOffset))
			or UDim2.new(1, -(InitRailWidth + 24), 1, -40),
		Position = IsTopTabs
			and UDim2.fromOffset(12, 41 + BarOffset)
			or UDim2.fromOffset(InitRailWidth + 12, 40),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, {
		Window.ContainerHolder,
	})

	-- Horizontal Divider under the Titlebar
	local TitleBarDivider = New("Frame", {
		Name = "TitleBarDivider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	})

	local TopTabDivider = IsTopTabs and New("Frame", {
		Name = "TopTabDivider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 0, 40 + TopTabBarHeight),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	}) or nil

	-- Vertical Divider between Sidebar and Content (Left mode only)
	local SidebarDivider = not IsTopTabs and New("Frame", {
		Name = "SidebarDivider",
		Size = UDim2.new(0, 1, 1, -40),
		Position = UDim2.new(0, InitRailWidth, 0, 40),
		BorderSizePixel = 0,
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "TitleBarLine",
		},
	}) or nil

	local TopTabBackground = IsTopTabs and New("Frame", {
		Name = "TopTabBackground",
		Size = UDim2.new(1, 0, 0, TopTabBarHeight),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "SidebarBackground",
		},
	}) or nil
	Window.TopTabBackground = TopTabBackground

	local SidebarBackground = not IsTopTabs and New("Frame", {
		Name = "SidebarBackground",
		Size = UDim2.new(0, InitRailWidth, 1, -40),
		Position = UDim2.new(0, 0, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "SidebarBackground",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("Frame", {
			Name = "SidebarBackgroundCoverTopLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
		New("Frame", {
			Name = "SidebarBackgroundCoverTopRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
		New("Frame", {
			Name = "SidebarBackgroundCoverBottomRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 1, -14),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "SidebarBackground" },
		}),
	}) or nil
	Window.SidebarBackground = SidebarBackground

	local ContentCoverChildren = {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		New("Frame", {
			Name = "ContentBackgroundCoverTopLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}),
		New("Frame", {
			Name = "ContentBackgroundCoverTopRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -14, 0, 0),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}),
	}
	if not IsTopTabs then
		table.insert(ContentCoverChildren, New("Frame", {
			Name = "ContentBackgroundCoverBottomLeft",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 0, 1, -14),
			BorderSizePixel = 0,
			ThemeTag = { BackgroundColor3 = "ContentBackground" },
		}))
	end

	local ContentBackground = New("Frame", {
		Name = "ContentBackground",
		Size = IsTopTabs
			and UDim2.new(1, 0, 1, -(41 + TopTabBarHeight))
			or UDim2.new(1, -(InitRailWidth + 1), 1, -40),
		Position = IsTopTabs
			and UDim2.new(0, 0, 0, 41 + TopTabBarHeight)
			or UDim2.new(0, InitRailWidth + 1, 0, 40),
		BorderSizePixel = 0,
		ThemeTag = {
			BackgroundColor3 = "ContentBackground",
		},
	}, ContentCoverChildren)
	Window.ContentBackground = ContentBackground

	Window.SidebarIndicator = not IsTopTabs and New("Frame", {
		Name = "SidebarIndicator",
		Size = UDim2.fromOffset(3, 16),
		Position = UDim2.fromOffset(SidebarCollapsed and 10 or 15, 52),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 6,
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	}) or nil

	-- Fixed-size InnerFrame inside a ClipsDescendants BodyClip:
	-- When Window.Root smoothly unrolls/collapses its height during Minimize & Restore,
	-- InnerFrame keeps exact full size so ZERO text wraps, squishes, or jitters!
	local InnerChildren = {
		ContentBackground,
		TitleBarDivider,
		Window.ContainerCanvas,
		TabFrame,
		ResizeStartFrame,
	}
	if SidebarBackground then table.insert(InnerChildren, SidebarBackground) end
	if TopTabBackground then table.insert(InnerChildren, TopTabBackground) end
	if SidebarDivider then table.insert(InnerChildren, SidebarDivider) end
	if TopTabDivider then table.insert(InnerChildren, TopTabDivider) end
	if Window.SidebarIndicator then table.insert(InnerChildren, Window.SidebarIndicator) end

	local InnerFrame = New("Frame", {
		Name = "InnerFrame",
		Size = Window.Size,
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	}, InnerChildren)
	Window.InnerFrame = InnerFrame

	local BodyClip = New("Frame", {
		Name = "BodyClip",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 14) }),
		InnerFrame,
	})
	Window.BodyClip = BodyClip

	Window.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(Window.Size.X.Offset, 0),
		Position = UDim2.fromOffset(Window.Position.X.Offset, Window.Position.Y.Offset + 32),
		Parent = Config.Parent,
	}, {
		Window.AcrylicPaint.Frame,
		BodyClip,
	})

	-- Floating Hover Tooltip for Minimized/Icon-only Left Sidebar tabs
	local TooltipStroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1,
		Transparency = 1,
		ThemeTag = {
			Color = "TooltipBorder",
		},
	})

	local TooltipLabel = New("TextLabel", {
		Text = "",
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		TextSize = 13,
		BackgroundTransparency = 1,
		TextTransparency = 1,
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		ZIndex = 66,
		ThemeTag = {
			TextColor3 = "TooltipText",
		},
	})

	local TabTooltip = New("Frame", {
		Name = "PluentTabTooltip",
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 65,
		Parent = Config.Parent,
		ThemeTag = {
			BackgroundColor3 = "TooltipBackground",
		},
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 8) }),
		TooltipStroke,
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
		}),
		TooltipLabel,
	})
	Window.TabTooltip = TabTooltip

	local TooltipToken = 0
	function Window:ShowTabTooltip(TargetFrame, Text)
		if not TargetFrame or not Text or Text == "" or Window.Minimized then
			return
		end
		TooltipToken = TooltipToken + 1
		TooltipLabel.Text = Text
		local absPos = TargetFrame.AbsolutePosition
		local absSize = TargetFrame.AbsoluteSize
		local startX = absPos.X + absSize.X + 6
		local targetX = absPos.X + absSize.X + 11
		local centerY = absPos.Y + absSize.Y / 2

		TabTooltip.Position = UDim2.fromOffset(startX, centerY)
		TabTooltip.Visible = true
		Creator.Tween(TabTooltip, {
			Position = UDim2.fromOffset(targetX, centerY),
			BackgroundTransparency = 0.04,
		}, Creator.Motion.Fast)
		Creator.Tween(TooltipLabel, { TextTransparency = 0 }, Creator.Motion.Fast)
		Creator.Tween(TooltipStroke, { Transparency = 0.45 }, Creator.Motion.Fast)
	end

	function Window:HideTabTooltip()
		TooltipToken = TooltipToken + 1
		local myToken = TooltipToken
		if not TabTooltip.Visible then
			return
		end
		Creator.Tween(TabTooltip, { BackgroundTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		Creator.Tween(TooltipLabel, { TextTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		Creator.Tween(TooltipStroke, { Transparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		task.delay(0.11, function()
			if myToken == TooltipToken then
				TabTooltip.Visible = false
			end
		end)
	end

	Window.TitleBar = require(script.Parent.TitleBar)({
		Title = Config.Title,
		TitleColor = Config.TitleColor,
		SubTitle = Config.SubTitle,
		SubTitleColor = Config.SubTitleColor,
		SubTitlePosition = Config.SubTitlePosition,
		Parent = InnerFrame,
		Window = Window,
	})

	if require(Root).UseAcrylic then
		Window.AcrylicPaint.AddParent(Window.Root)
	end

	local SizeMotor = Flipper.GroupMotor.new({
		X = Window.Size.X.Offset,
		Y = Window.Size.Y.Offset,
	})

	local PosMotor = Flipper.GroupMotor.new({
		X = Window.Position.X.Offset,
		Y = Window.Position.Y.Offset,
	})

	local IsMinimizeAnimating = false

	SizeMotor:onStep(function(values)
		if IsMinimizeAnimating then return end
		local sz = UDim2.new(0, values.X, 0, values.Y)
		Window.Root.Size = sz
		InnerFrame.Size = sz
	end)

	PosMotor:onStep(function(values)
		if IsMinimizeAnimating then return end
		Window.Root.Position = UDim2.new(0, values.X, 0, values.Y)
	end)

	local ActiveRootTween = nil
	local function CancelRootTween()
		if ActiveRootTween then
			pcall(function() ActiveRootTween:Cancel() end)
			ActiveRootTween = nil
		end
	end

	local function GetAcrylicVisuals()
		local f = Window.AcrylicPaint and Window.AcrylicPaint.Frame
		if not f then return nil, nil, nil end
		return f:FindFirstChild("Shadow"), f:FindFirstChild("Background"), f:FindFirstChild("Border")
	end

	-- Silky curtain-unroll entrance animation (0.42s Exponential Out, zero text jitter!)
	do
		local shadow, bg, border = GetAcrylicVisuals()
		if Creator.IsReducedMotion() then
			Window.Root.Size = Window.Size
			Window.Root.Position = Window.Position
			InnerFrame.Size = Window.Size
		else
			IsMinimizeAnimating = true
			if shadow then shadow.ImageTransparency = 1 end
			local info = TweenInfo.new(0.42, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
			ActiveRootTween = TweenService:Create(Window.Root, info, {
				Size = Window.Size,
				Position = Window.Position,
			})
			ActiveRootTween:Play()
			if shadow then
				TweenService:Create(shadow, info, { ImageTransparency = 0.5 }):Play()
			end
			ActiveRootTween.Completed:Connect(function()
				IsMinimizeAnimating = false
			end)
		end
	end

	local OldSizeX
	local OldSizeY
	Window.Maximize = function(Value, NoPos, Instant)
		CancelRootTween()
		IsMinimizeAnimating = false
		Window.Maximized = Value
		Window.TitleBar.MaxButton.SetIcon(Value and "lucide:copy" or "lucide:square")

		if Value then
			OldSizeX = Window.Size.X.Offset
			OldSizeY = Window.Size.Y.Offset
		end
		local SizeX = Value and Camera.ViewportSize.X or OldSizeX
		local SizeY = Value and Camera.ViewportSize.Y or OldSizeY
		SizeMotor:setGoal({
			X = Flipper[Instant and "Instant" or "Spring"].new(SizeX, { frequency = 6 }),
			Y = Flipper[Instant and "Instant" or "Spring"].new(SizeY, { frequency = 6 }),
		})
		Window.Size = UDim2.fromOffset(SizeX, SizeY)

		if not NoPos then
			PosMotor:setGoal({
				X = Spring(Value and 0 or Window.Position.X.Offset, { frequency = 6 }),
				Y = Spring(Value and 0 or Window.Position.Y.Offset, { frequency = 6 }),
			})
		end
	end

	Creator.AddSignal(Window.TitleBar.Frame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			CancelRootTween()
			IsMinimizeAnimating = false
			Dragging = true
			MousePos = Input.Position
			StartPos = Window.Root.Position

			if Window.Maximized then
				StartPos = UDim2.fromOffset(
					Mouse.X - (Mouse.X * ((OldSizeX - 100) / Window.Root.AbsoluteSize.X)),
					Mouse.Y - (Mouse.Y * (OldSizeY / Window.Root.AbsoluteSize.Y))
				)
			end

			local DragConnection
			DragConnection = Input.Changed:Connect(function()
				if Input.UserInputState == Enum.UserInputState.End then
					Dragging = false
					if DragConnection then
						DragConnection:Disconnect()
					end
				end
			end)
		end
	end)

	Creator.AddSignal(Window.TitleBar.Frame.InputChanged, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseMovement
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			DragInput = Input
		end
	end)

	Creator.AddSignal(ResizeStartFrame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			CancelRootTween()
			IsMinimizeAnimating = false
			Resizing = true
			ResizePos = Input.Position
		end
	end)

	Creator.AddSignal(UserInputService.InputChanged, function(Input)
		if Input == DragInput and Dragging then
			local Delta = Input.Position - MousePos
			Window.Position = UDim2.fromOffset(StartPos.X.Offset + Delta.X, StartPos.Y.Offset + Delta.Y)
			PosMotor:setGoal({
				X = Instant(Window.Position.X.Offset),
				Y = Instant(Window.Position.Y.Offset),
			})

			if Window.Maximized then
				Window.Maximize(false, true, true)
			end
		end

		if
			(Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch)
			and Resizing
		then
			local Delta = Input.Position - ResizePos
			local StartSize = Window.Size

			local TargetSize = Vector3.new(StartSize.X.Offset, StartSize.Y.Offset, 0) + Vector3.new(1, 1, 0) * Delta
			local TargetSizeClamped =
				Vector2.new(math.clamp(TargetSize.X, 420, 2048), math.clamp(TargetSize.Y, 340, 2048))

			SizeMotor:setGoal({
				X = Flipper.Instant.new(TargetSizeClamped.X),
				Y = Flipper.Instant.new(TargetSizeClamped.Y),
			})
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(Input)
		if Resizing == true or Input.UserInputType == Enum.UserInputType.Touch then
			if Resizing then
				Resizing = false
				Window.Size = UDim2.fromOffset(SizeMotor:getValue().X, SizeMotor:getValue().Y)
				InnerFrame.Size = Window.Size
			end
		end
	end)

	if not IsTopTabs then
		Creator.AddSignal(Window.TabHolder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Window.TabHolder.CanvasSize = UDim2.new(0, 0, 0, Window.TabHolder.UIListLayout.AbsoluteContentSize.Y)
		end)
	end

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if Input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if UserInputService:GetFocusedTextBox() then return end

		if
			type(Library.MinimizeKeybind) == "table"
			and Library.MinimizeKeybind.Type == "Keybind"
		then
			if Input.KeyCode.Name == Library.MinimizeKeybind.Value then
				Window:Minimize()
			end
		elseif Input.KeyCode == Library.MinimizeKey then
			Window:Minimize()
		end
	end)

	-- Buttery-smooth curtain-unroll Minimize & Restore (fixed InnerFrame = ZERO text jitter, ZERO stutter!)
	local MinimizeToken = 0
	function Window:Minimize()
		Window.Minimized = not Window.Minimized
		MinimizeToken = MinimizeToken + 1
		local myToken = MinimizeToken

		Window:HideTabTooltip()
		CancelRootTween()

		local targetX = Window.Maximized and 0 or Window.Position.X.Offset
		local targetY = Window.Maximized and 0 or Window.Position.Y.Offset
		local targetW = Window.Size.X.Offset
		local targetH = Window.Size.Y.Offset
		local reduced = Creator.IsReducedMotion()
		local shadow, bg, border = GetAcrylicVisuals()
		local borderStroke = border and border:FindFirstChildOfClass("UIStroke")

		InnerFrame.Size = UDim2.fromOffset(targetW, targetH)

		if Window.Minimized then
			for _, drop in next, Library._OpenDropdowns or {} do
				if drop and drop.Opened and drop.Close then
					drop:Close()
				end
			end
			for _, frame in next, Library.OpenFrames do
				if frame and frame.Parent then
					frame.Visible = false
				end
			end

			if reduced then
				IsMinimizeAnimating = false
				Window.Root.Visible = false
			else
				IsMinimizeAnimating = true
				local closeInfo = TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
				local fadeInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

				ActiveRootTween = TweenService:Create(Window.Root, closeInfo, {
					Size = UDim2.fromOffset(targetW, 0),
					Position = UDim2.fromOffset(targetX, targetY + 34),
				})
				ActiveRootTween:Play()

				if shadow then TweenService:Create(shadow, fadeInfo, { ImageTransparency = 1 }):Play() end
				if borderStroke then TweenService:Create(borderStroke, fadeInfo, { Transparency = 1 }):Play() end

				ActiveRootTween.Completed:Connect(function()
					if myToken == MinimizeToken and Window.Minimized then
						Window.Root.Visible = false
						IsMinimizeAnimating = false
					end
				end)
			end
		else
			if reduced then
				IsMinimizeAnimating = false
				Window.Root.Position = UDim2.fromOffset(targetX, targetY)
				Window.Root.Size = UDim2.fromOffset(targetW, targetH)
				if shadow then shadow.ImageTransparency = 0.5 end
				if borderStroke then borderStroke.Transparency = 0.45 end
				Window.Root.Visible = true
			else
				IsMinimizeAnimating = true
				if not Window.Root.Visible then
					Window.Root.Position = UDim2.fromOffset(targetX, targetY + 34)
					Window.Root.Size = UDim2.fromOffset(targetW, 0)
					if shadow then shadow.ImageTransparency = 1 end
					if borderStroke then borderStroke.Transparency = 1 end
				end
				Window.Root.Visible = true

				local openInfo = TweenInfo.new(0.40, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
				local fadeInfo = TweenInfo.new(0.30, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

				ActiveRootTween = TweenService:Create(Window.Root, openInfo, {
					Size = UDim2.fromOffset(targetW, targetH),
					Position = UDim2.fromOffset(targetX, targetY),
				})
				ActiveRootTween:Play()

				if shadow then TweenService:Create(shadow, fadeInfo, { ImageTransparency = 0.5 }):Play() end
				if borderStroke then TweenService:Create(borderStroke, fadeInfo, { Transparency = 0.45 }):Play() end

				ActiveRootTween.Completed:Connect(function()
					if myToken == MinimizeToken and not Window.Minimized then
						IsMinimizeAnimating = false
						PosMotor:setGoal({ X = Instant(targetX), Y = Instant(targetY) })
						SizeMotor:setGoal({ X = Instant(targetW), Y = Instant(targetH) })
					end
				end)
			end
		end

		if not MinimizeNotif then
			MinimizeNotif = true
			local Key = Library.MinimizeKeybind and Library.MinimizeKeybind.Value or Library.MinimizeKey.Name
			Library:Notify({
				Title = "Interface",
				Content = "Press " .. Key .. " to toggle the interface.",
				Duration = 6,
			})
		end
	end

	function Window:Destroy()
		Library.Unloaded = true
		CancelRootTween()
		if require(Root).UseAcrylic and Window.AcrylicPaint and Window.AcrylicPaint.Model then
			pcall(function() Window.AcrylicPaint.Model:Destroy() end)
		end
		for _, frame in next, Library.OpenFrames do
			if frame and frame.Parent then
				pcall(function() frame:Destroy() end)
			end
		end
		table.clear(Library.OpenFrames)
		if Window.TabTooltip and Window.TabTooltip.Parent then
			pcall(function() Window.TabTooltip:Destroy() end)
		end
		if Window.Root then
			pcall(function() Window.Root:Destroy() end)
		end
		if Window.MinimizeGui then
			pcall(function() Window.MinimizeGui:Destroy() end)
		end
		Creator.Disconnect()
		if Library.GUI and Library.GUI.Parent then
			pcall(function() Library.GUI:Destroy() end)
		end
		Library.Window = nil
	end

	----------------------------------------------------------------
	-- MINIMIZE BUTTON
	----------------------------------------------------------------
	if Config.MinimizeButton then
		local RunService = game:GetService("RunService")
		local LocalPlayer = game:GetService("Players").LocalPlayer

		local COREGUI = nil
		if not RunService:IsStudio() then
			local ok, cg = pcall(game.GetService, game, "CoreGui")
			if ok and cg then
				COREGUI = cg
			end
		end

		local guiParent = COREGUI or LocalPlayer:WaitForChild("PlayerGui")

		local MINIMIZE_GUI_NAME = "zM_GUI"
		local MINIMIZE_BUTTON_NAME = "zM_BTN"

		local MinButtonImage = Config.MinimizeButtonImage or "rbxassetid://72031513619068"
		local MinButtonSize = Config.MinimizeButtonSize or 50

		local screenGui = guiParent:FindFirstChild(MINIMIZE_GUI_NAME)
		if not screenGui then
			screenGui = Instance.new("ScreenGui")
			screenGui.Name = MINIMIZE_GUI_NAME
			screenGui.ResetOnSpawn = false
			screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			screenGui.DisplayOrder = 999
			screenGui.Parent = guiParent
		elseif screenGui.Parent ~= guiParent then
			screenGui.Parent = guiParent
		end

		local frame = screenGui:FindFirstChild(MINIMIZE_BUTTON_NAME)
		if not frame then
			frame = Instance.new("ImageButton")
			frame.Name = MINIMIZE_BUTTON_NAME
			frame.Size = UDim2.new(0, MinButtonSize, 0, MinButtonSize)
			frame.Image = MinButtonImage
			frame.ScaleType = Enum.ScaleType.Stretch
			frame.BackgroundTransparency = 1
			frame.Parent = screenGui

			local uiCorner = Instance.new("UICorner")
			uiCorner.CornerRadius = UDim.new(0, 8)
			uiCorner.Parent = frame

			local uiStroke = Instance.new("UIStroke")
			uiStroke.Thickness = 1.8
			uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			uiStroke.Parent = frame
		end

		local framePosition = UDim2.new(0, 100, 0, 100)
		if getgenv and getgenv().MFP then
			framePosition = getgenv().MFP
		end
		frame.Position = framePosition

		if getgenv then
			getgenv().MG = screenGui
		end

		Window.MinimizeGui = screenGui

		local cachedStroke = frame:FindFirstChildOfClass("UIStroke")
		local function getAccentColor()
			return Creator.GetThemeProperty("Accent")
		end

		local function brighten(color, factor)
			local r = math.clamp(color.R + factor, 0, 1)
			local g = math.clamp(color.G + factor, 0, 1)
			local b = math.clamp(color.B + factor, 0, 1)
			return Color3.new(r, g, b)
		end

		local function setBorderColor(color)
			if cachedStroke then
				cachedStroke.Color = color
			end
		end

		setBorderColor(getAccentColor())

		Creator.AddThemeObject(cachedStroke, {
			Color = function(GetTheme)
				if not Window._minBtnHovering and not Window._minBtnDragging then
					cachedStroke.Color = GetTheme("Accent")
				end
			end,
		})

		local dragging = false
		local isHovering = false
		local dragStart = nil
		local startPos = nil
		local totalDragDistance = 0
		local DRAG_THRESHOLD = 5
		local LERP_SPEED = 0.5
		local targetPosition = frame.Position

		Window._minBtnHovering = false
		Window._minBtnDragging = false

		Creator.AddSignal(frame.MouseEnter, function()
			isHovering = true
			Window._minBtnHovering = true
			setBorderColor(brighten(getAccentColor(), 0.2))
		end)

		Creator.AddSignal(frame.MouseLeave, function()
			isHovering = false
			Window._minBtnHovering = false
			if not dragging then
				setBorderColor(getAccentColor())
			end
		end)

		Creator.AddSignal(frame.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				Window._minBtnDragging = true
				dragStart = Vector2.new(input.Position.X, input.Position.Y)
				startPos = frame.Position
				totalDragDistance = 0
				setBorderColor(brighten(getAccentColor(), 0.35))
			end
		end)

		Creator.AddSignal(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local currentPos = Vector2.new(input.Position.X, input.Position.Y)
				local delta = currentPos - dragStart
				totalDragDistance = delta.Magnitude

				targetPosition = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end)

		Creator.AddSignal(UserInputService.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging then
					dragging = false
					Window._minBtnDragging = false
					if totalDragDistance < DRAG_THRESHOLD then
						Window:Minimize()
					end

					local vpSize = Camera.ViewportSize
					local clampedX = math.clamp(targetPosition.X.Offset, 0, vpSize.X - MinButtonSize)
					local clampedY = math.clamp(targetPosition.Y.Offset, 0, vpSize.Y - MinButtonSize)
					framePosition = UDim2.new(0, clampedX, 0, clampedY)

					if getgenv then
						getgenv().MFP = framePosition
					end
					frame.Position = framePosition
					setBorderColor(isHovering and brighten(getAccentColor(), 0.2) or getAccentColor())
				end
			end
		end)

		Creator.AddSignal(RunService.RenderStepped, function()
			if dragging then
				local currentPos = frame.Position
				local newX = currentPos.X.Offset + (targetPosition.X.Offset - currentPos.X.Offset) * LERP_SPEED
				local newY = currentPos.Y.Offset + (targetPosition.Y.Offset - currentPos.Y.Offset) * LERP_SPEED

				frame.Position = UDim2.new(
					targetPosition.X.Scale,
					newX,
					targetPosition.Y.Scale,
					newY
				)
			end
		end)

		Creator.AddSignal(frame.AncestryChanged, function()
			if not frame:IsDescendantOf(game) then
				Window.MinimizeGui = nil
			end
		end)
	end

	local DialogModule = require(Components.Dialog):Init(Window)
	function Window:Dialog(Config)
		local Dialog = DialogModule:Create()
		Dialog.Title.Text = Config.Title

		local Content = New("TextLabel", {
			FontFace = Creator.Font(Enum.FontWeight.Medium),
			Text = Config.Content,
			RichText = true,
			TextColor3 = Color3.fromRGB(240, 240, 240),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -48, 1, 0),
			Position = UDim2.fromOffset(24, 64),
			BackgroundTransparency = 1,
			Parent = Dialog.Root,
			ClipsDescendants = false,
			ThemeTag = {
				TextColor3 = "SubText",
			},
		})

		New("UISizeConstraint", {
			MinSize = Vector2.new(300, 165),
			MaxSize = Vector2.new(620, math.huge),
			Parent = Dialog.Root,
		})

		local dialogWidth = math.clamp(Content.TextBounds.X + 48, 300, math.max(300, Window.Size.X.Offset - 120))
		Content.Size = UDim2.new(0, dialogWidth - 48, 0, 0)
		Content.TextWrapped = true

		local dialogHeight = math.max(165, Content.TextBounds.Y + 150)
		Dialog.Root.Size = UDim2.fromOffset(dialogWidth, dialogHeight)
		Content.Size = UDim2.new(1, -48, 0, Content.TextBounds.Y)

		for _, Button in next, Config.Buttons do
			Dialog:Button(Button.Title, Button.Callback)
		end

		Dialog:Open()
	end

	function Window:Tag(Config)
		return self.TitleBar:AddTag(Config)
	end

	function Window:SetTitle(Text)
		self.TitleBar:SetTitle(Text)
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

	-- Collapsible Left Sidebar API (icon-only mode with hover tooltips)
	function Window:SetSidebarCollapsed(Collapsed, InstantMove)
		if IsTopTabs then
			return
		end
		Collapsed = not not Collapsed
		Window.SidebarCollapsed = Collapsed
		Window.TabWidth = Collapsed and Window.CollapsedTabWidth or Window.ExpandedTabWidth
		Window:HideTabTooltip()

		local railW = GetSidebarTotalWidth(Window.TabWidth, Collapsed)
		local tabFramePos = UDim2.new(0, Collapsed and 8 or 12, 0, 52)
		local tabFrameSize = UDim2.new(0, Window.TabWidth, 1, -64)
		local railSize = UDim2.new(0, railW, 1, -40)
		local dividerPos = UDim2.new(0, railW, 0, 40)
		local contentSize = UDim2.new(1, -(railW + 1), 1, -40)
		local contentPos = UDim2.new(0, railW + 1, 0, 40)
		local canvasSize = UDim2.new(1, -(railW + 24), 1, -40)
		local canvasPos = UDim2.fromOffset(railW + 12, 40)

		if InstantMove or Creator.IsReducedMotion() then
			TabFrame.Position = tabFramePos
			TabFrame.Size = tabFrameSize
			if SidebarBackground then SidebarBackground.Size = railSize end
			if SidebarDivider then SidebarDivider.Position = dividerPos end
			ContentBackground.Size = contentSize
			ContentBackground.Position = contentPos
			Window.ContainerCanvas.Size = canvasSize
			Window.ContainerCanvas.Position = canvasPos
		else
			local ease = Creator.Motion.Smooth
			Creator.Tween(TabFrame, { Position = tabFramePos, Size = tabFrameSize }, ease)
			if SidebarBackground then Creator.Tween(SidebarBackground, { Size = railSize }, ease) end
			if SidebarDivider then Creator.Tween(SidebarDivider, { Position = dividerPos }, ease) end
			Creator.Tween(ContentBackground, { Size = contentSize, Position = contentPos }, ease)
			Creator.Tween(Window.ContainerCanvas, { Size = canvasSize, Position = canvasPos }, ease)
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
		local parentContainer = IsTopTabs and Window.TopTabButtonHolder or Window.TabHolder
		local Tab = TabModule:New(TabConfig.Title, TabConfig.Icon, parentContainer, TabConfig)
		if TabConfig.Badge then
			Tab:AddBadge(TabConfig.Badge)
		end
		return Tab
	end

	function Window:SelectTab(Tab, InstantSelect)
		TabModule:SelectTab(Tab, InstantSelect)
	end

	return Window
end

end,[18]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(18)
local Root = script.Parent
local Themes = require(Root.Themes)
local Flipper = require(Root.Packages.Flipper)
local TweenService = game:GetService("TweenService")

local Creator = {
	Registry = {},
	Signals = {},
	TransparencyMotors = {},
	DefaultProperties = {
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
			BorderColor3 = Color3.new(0, 0, 0),
			ScrollBarImageColor3 = Color3.new(0, 0, 0),
		},
		TextLabel = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			TextSize = 16,
		},
		TextButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 16,
		},
		TextBox = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ClearTextOnFocus = false,
			Font = Enum.Font.Roboto,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 16,
		},
		ImageLabel = {
			BackgroundTransparency = 1,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
		ImageButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
		},
		CanvasGroup = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
	},
}

Creator.FontFamily = "rbxasset://fonts/families/BuilderSans.json"

function Creator.Font(Weight, Style)
	return Font.new(
		Creator.FontFamily,
		Weight or Enum.FontWeight.SemiBold,
		Style or Enum.FontStyle.Normal
	)
end

Creator.Typography = {
	Display = { Font = Enum.Font.BuilderSansBold, Size = 36 },
	Headline = { Font = Enum.Font.BuilderSansBold, Size = 24 },
	Title = { Font = Enum.Font.BuilderSansBold, Size = 16, Weight = Enum.FontWeight.SemiBold },
	Label = { Font = Enum.Font.BuilderSansMedium, Size = 14, Weight = Enum.FontWeight.SemiBold },
	Body = { Font = Enum.Font.BuilderSans, Size = 14 },
}

-- Perfectus animation curves (zero text-jitter Exponential/Quint Out)
Creator.Motion = {
	Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Snappy = TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Spring = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Entrance = TweenInfo.new(0.30, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	Exit = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

function Creator.IsReducedMotion()
	local ok, lib = pcall(require, Root)
	return ok and type(lib) == "table" and lib.ReducedMotion == true
end

function Creator.Tween(Object, Properties, InfoOrDuration, Style, Direction)
	if not Object then
		return nil
	end
	if Creator.IsReducedMotion() then
		for prop, val in next, Properties do
			pcall(function()
				Object[prop] = val
			end)
		end
		return nil
	end
	local Info
	if typeof(InfoOrDuration) == "TweenInfo" then
		Info = InfoOrDuration
	elseif type(InfoOrDuration) == "number" then
		Info = TweenInfo.new(
			InfoOrDuration,
			Style or Enum.EasingStyle.Quint,
			Direction or Enum.EasingDirection.Out
		)
	else
		Info = Creator.Motion.Smooth
	end
	local Tween = TweenService:Create(Object, Info, Properties)
	Tween:Play()
	return Tween
end

function Creator.GetLuminance(Color)
	if typeof(Color) ~= "Color3" then
		return 0
	end
	return 0.299 * Color.R + 0.587 * Color.G + 0.114 * Color.B
end

function Creator.IsLightTheme()
	local bg = Creator.GetThemeProperty("ContentBackground")
	return Creator.GetLuminance(bg) > 0.55
end

function Creator.MixColor(A, B, Alpha)
	if typeof(A) ~= "Color3" then return B end
	if typeof(B) ~= "Color3" then return A end
	Alpha = math.clamp(Alpha or 0.5, 0, 1)
	return Color3.new(
		A.R + (B.R - A.R) * Alpha,
		A.G + (B.G - A.G) * Alpha,
		A.B + (B.B - A.B) * Alpha
	)
end

-- HSV-preserving vibrancy/brightness adjustment (brightens a color in its own hue without washing it out to white!)
function Creator.BoostColor(Color, SatMult, ValMult)
	if typeof(Color) ~= "Color3" then
		return Color
	end
	local h, s, v = Color3.toHSV(Color)
	s = math.clamp(s * (SatMult or 1), 0, 1)
	v = math.clamp(v * (ValMult or 1), 0, 1)
	return Color3.fromHSV(h, s, v)
end

-- Dynamic container ordering (supports Before, After, Index, LayoutOrder, MoveBefore, MoveAfter, SetOrder)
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
		if Child:IsA("GuiObject") and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" then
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

	-- Explicit numeric LayoutOrder takes priority if no relational placement was requested
	if type(Config.LayoutOrder) == "number" and Config.Before == nil and Config.After == nil and Config.Index == nil then
		GuiObject.LayoutOrder = Config.LayoutOrder
		local currentMax = Creator._ContainerOrders[Container] or 0
		if Config.LayoutOrder > currentMax then
			Creator._ContainerOrders[Container] = Config.LayoutOrder
		end
		return
	end

	-- Collect existing ordered siblings excluding GuiObject
	local Siblings = {}
	for _, Child in ipairs(Container:GetChildren()) do
		if Child:IsA("GuiObject") and Child ~= GuiObject and Child.LayoutOrder >= 0 and Child.Name ~= "TabFixedHeader" then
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

function Creator.ApplyCustomColor(Object, Property, CustomColor, FallbackThemeTag)
	if not Object then
		return
	end
	local Resolved = Creator.ResolveColor(CustomColor)
	if Resolved then
		Object[Property] = Resolved
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = nil
		end
	elseif FallbackThemeTag then
		if Creator.Registry[Object] and Creator.Registry[Object].Properties then
			Creator.Registry[Object].Properties[Property] = FallbackThemeTag
			Object[Property] = Creator.GetThemeProperty(FallbackThemeTag)
		else
			Creator.AddThemeObject(Object, { [Property] = FallbackThemeTag })
		end
	end
end

-- Zero-jitter tactile press feedback (no UIScale on text-bearing controls!)
function Creator.AttachPressable(Button, Options)
	Options = Options or {}
	local Stroke = Options.Stroke or Button:FindFirstChildOfClass("UIStroke")
	local BaseStrokeTrans = Options.BaseStrokeTransparency or (Stroke and Stroke.Transparency) or 0.45
	local HoverStrokeTrans = Options.HoverStrokeTransparency or math.max(0.15, BaseStrokeTrans - 0.25)

	local parentCorner = Button:FindFirstChildOfClass("UICorner")
	local cornerRadius = parentCorner and parentCorner.CornerRadius or UDim.new(0, 10)

	local PressOverlay = Button:FindFirstChild("_PressOverlay")
	if not PressOverlay then
		PressOverlay = Creator.New("Frame", {
			Name = "_PressOverlay",
			Parent = Button,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 90,
		}, {
			Creator.New("UICorner", { CornerRadius = cornerRadius }),
		})
		Creator.AddThemeObject(PressOverlay, { BackgroundColor3 = "Hover" })
	end

	local Hovering = false

	Creator.AddSignal(Button.MouseEnter, function()
		Hovering = true
		Creator.Tween(PressOverlay, { BackgroundTransparency = 0.96 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = HoverStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(Button.MouseLeave, function()
		Hovering = false
		Creator.Tween(PressOverlay, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = BaseStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(Button.MouseButton1Down, function()
		Creator.Tween(PressOverlay, { BackgroundTransparency = 0.90 }, Creator.Motion.Fast)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = 0.78 }, Creator.Motion.Fast)
		end
	end)

	Creator.AddSignal(Button.MouseButton1Up, function()
		Creator.Tween(PressOverlay, { BackgroundTransparency = Hovering and 0.96 or 1 }, Creator.Motion.Smooth)
		if Stroke and Options.AnimateStroke ~= false then
			Creator.Tween(Stroke, { Transparency = Hovering and HoverStrokeTrans or BaseStrokeTrans }, Creator.Motion.Smooth)
		end
	end)

	return PressOverlay
end

-- Disabled white click flash so controls use clean tonal press depth instead
function Creator.CreateRipple(Button)
end

local function ApplyCustomProps(Object, Props)
	if Props and Props.ThemeTag then
		Creator.AddThemeObject(Object, Props.ThemeTag)
	end
end

function Creator.AddSignal(Signal, Function)
	local Conn = Signal:Connect(Function)
	table.insert(Creator.Signals, Conn)
	return Conn
end

function Creator.Disconnect()
	for Idx = #Creator.Signals, 1, -1 do
		local Connection = table.remove(Creator.Signals, Idx)
		pcall(function()
			Connection:Disconnect()
		end)
	end

	for Idx = #Creator.TransparencyMotors, 1, -1 do
		table.remove(Creator.TransparencyMotors, Idx)
	end
end

function Creator.GetThemeProperty(Property)
	local ThemeTable = Themes[require(Root).Theme] or Themes["Dark"]
	if ThemeTable[Property] ~= nil then
		return ThemeTable[Property]
	end

	-- Fallbacks for structural & Perfectus surface tokens
	if Property == "SidebarBackground" then
		return ThemeTable.DialogHolder or ThemeTable.AcrylicMain
	elseif Property == "ContentBackground" then
		return ThemeTable.AcrylicMain or ThemeTable.Dialog
	elseif Property == "SelectedTabBackground" then
		return ThemeTable.Dialog
	elseif Property == "SelectedTabText" then
		return ThemeTable.Accent or ThemeTable.Text
	elseif Property == "SubTabBackground" then
		return ThemeTable.SidebarBackground or ThemeTable.DialogHolder or ThemeTable.AcrylicMain
	elseif Property == "SubTabActive" then
		return ThemeTable.DialogButton or ThemeTable.Dialog or ThemeTable.Accent
	elseif Property == "SubTabBorder" then
		return ThemeTable.ElementBorder or ThemeTable.TitleBarLine
	elseif Property == "ButtonSurface" then
		return ThemeTable.DialogButton or ThemeTable.Element
	elseif Property == "ButtonHover" then
		return ThemeTable.Hover or Color3.fromRGB(255, 255, 255)
	elseif Property == "Success" then
		return Color3.fromRGB(52, 211, 153)
	elseif Property == "Danger" then
		return Color3.fromRGB(248, 113, 113)
	elseif Property == "Warning" then
		return Color3.fromRGB(245, 184, 61)
	elseif Property == "TooltipBackground" then
		return ThemeTable.DropdownHolder or ThemeTable.Dialog or Color3.fromRGB(26, 26, 33)
	elseif Property == "TooltipBorder" then
		return ThemeTable.DropdownBorder or ThemeTable.ElementBorder or Color3.fromRGB(70, 70, 84)
	elseif Property == "TooltipText" then
		return ThemeTable.Text or Color3.fromRGB(246, 246, 250)
	end

	return Themes["Dark"][Property]
end

function Creator.UpdateTheme()
	for Instance, Object in next, Creator.Registry do
		if Instance and Instance.Parent ~= nil then
			for Property, ColorIdx in next, Object.Properties do
				if type(ColorIdx) == "function" then
					pcall(ColorIdx, Creator.GetThemeProperty)
				else
					pcall(function()
						Instance[Property] = Creator.GetThemeProperty(ColorIdx)
					end)
				end
			end
		end
	end

	for _, Motor in next, Creator.TransparencyMotors do
		Motor:setGoal(Flipper.Instant.new(Creator.GetThemeProperty("ElementTransparency")))
	end
end

local function ApplyThemeToObject(Object, Properties)
	for Property, ColorIdx in next, Properties do
		if type(ColorIdx) == "function" then
			ColorIdx(Creator.GetThemeProperty)
		else
			Object[Property] = Creator.GetThemeProperty(ColorIdx)
		end
	end
end

function Creator.AddThemeObject(Object, Properties)
	local Data = {
		Object = Object,
		Properties = Properties,
	}

	Creator.Registry[Object] = Data
	ApplyThemeToObject(Object, Properties)
	return Object
end

function Creator.OverrideTag(Object, Properties)
	if not Creator.Registry[Object] then
		Creator.Registry[Object] = { Object = Object, Properties = {} }
	end
	Creator.Registry[Object].Properties = Properties
	for Property, ColorIdx in next, Properties do
		if type(ColorIdx) == "function" then
			ColorIdx(Creator.GetThemeProperty)
		else
			Object[Property] = Creator.GetThemeProperty(ColorIdx)
		end
	end
end

function Creator.New(Name, Properties, Children)
	local Object = Instance.new(Name)

	-- Default properties
	for PropName, Value in next, Creator.DefaultProperties[Name] or {} do
		Object[PropName] = Value
	end

	-- Properties
	for PropName, Value in next, Properties or {} do
		if PropName ~= "ThemeTag" then
			Object[PropName] = Value
		end
	end

	-- Children
	for _, Child in next, Children or {} do
		Child.Parent = Object
	end

	ApplyCustomProps(Object, Properties)
	return Object
end

function Creator.SpringMotor(Initial, Instance, Prop, IgnoreDialogCheck, ResetOnThemeChange, SpringOptions)
	IgnoreDialogCheck = IgnoreDialogCheck or false
	ResetOnThemeChange = ResetOnThemeChange or false
	SpringOptions = SpringOptions or { frequency = 9, dampingRatio = 0.88 }
	local Motor = Flipper.SingleMotor.new(Initial)
	Motor:onStep(function(value)
		Instance[Prop] = value
	end)

	if ResetOnThemeChange then
		table.insert(Creator.TransparencyMotors, Motor)
		Instance.Destroying:Connect(function()
			for i = #Creator.TransparencyMotors, 1, -1 do
				if Creator.TransparencyMotors[i] == Motor then
					table.remove(Creator.TransparencyMotors, i)
					break
				end
			end
		end)
	end

	local function SetValue(Value, Ignore)
		Ignore = Ignore or false
		if not IgnoreDialogCheck then
			if not Ignore then
				if Prop == "BackgroundTransparency" and require(Root).DialogOpen then
					return
				end
			end
		end
		Motor:setGoal(Flipper.Spring.new(Value, SpringOptions))
	end

	return Motor, SetValue
end

return Creator

end,[19]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(19)
local Elements = {}

for _, Theme in next, script:GetChildren() do
	table.insert(Elements, require(Theme))
end

return Elements

end,[20]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(20)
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
		HoverTintColor = ResolvedSurfaceColor and (IsSolid and (Creator.GetLuminance(ResolvedSurfaceColor) > 0.62 and Color3.fromRGB(16, 16, 20) or Color3.fromRGB(255, 255, 255)) or ResolvedSurfaceColor) or nil,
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

end,[21]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(21)
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local RenderStepped = RunService.RenderStepped
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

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
		Callback = Config.Callback or function(Color) end,
	}

	function Colorpicker:SetHSVFromRGB(Color)
		local H, S, V = Color3.toHSV(Color)
		Colorpicker.Hue = H
		Colorpicker.Sat = S
		Colorpicker.Vib = V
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

	Colorpicker.Frame = ColorpickerFrame.Frame
	Colorpicker.SetTitle = ColorpickerFrame.SetTitle
	Colorpicker.SetDesc = ColorpickerFrame.SetDesc
	Colorpicker.SetTitleColor = ColorpickerFrame.SetTitleColor
	Colorpicker.SetDescColor = ColorpickerFrame.SetDescColor
	Creator.AttachOrderMethods(Colorpicker, ColorpickerFrame.Frame)

	local DisplayFrameColor = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Colorpicker.Value,
		Parent = ColorpickerFrame.Frame,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
	})

	local DisplayFrame = New("ImageLabel", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = ColorpickerFrame.Frame,
		Image = "http://www.roblox.com/asset/?id=14204231522",
		ImageTransparency = 0.45,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(40, 40),
		ZIndex = 4,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		DisplayFrameColor,
	})

	local function CreateColorDialog()
		local Dialog = require(Components.Dialog):Create()
		Dialog.Title.Text = Colorpicker.Title
		Dialog.Root.Size = UDim2.fromOffset(430, 330)

		local Hue, Sat, Vib = Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib
		local Transparency = Colorpicker.Transparency

		local function CreateInput()
			local Box = require(Components.Textbox)()
			Box.Frame.Parent = Dialog.Root
			Box.Frame.Size = UDim2.new(0, 90, 0, 32)

			return Box
		end

		local function CreateInputLabel(Text, Pos)
			return New("TextLabel", {
				FontFace = Font.new(
					"rbxasset://fonts/families/Roboto.json",
					Enum.FontWeight.Medium,
					Enum.FontStyle.Normal
				),
				Text = Text,
				TextColor3 = Color3.fromRGB(240, 240, 240),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, 32),
				Position = Pos,
				BackgroundTransparency = 1,
				Parent = Dialog.Root,
				ThemeTag = {
					TextColor3 = "Text",
				},
			})
		end

		local function GetRGB()
			local Value = Color3.fromHSV(Hue, Sat, Vib)
			return { R = math.floor(Value.r * 255), G = math.floor(Value.g * 255), B = math.floor(Value.b * 255) }
		end

		local SatCursor = New("ImageLabel", {
			Size = UDim2.new(0, 18, 0, 18),
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = "http://www.roblox.com/asset/?id=4805639000",
		})

		local SatVibMap = New("ImageLabel", {
			Size = UDim2.fromOffset(180, 160),
			Position = UDim2.fromOffset(20, 55),
			Image = "rbxassetid://4155801252",
			BackgroundColor3 = Colorpicker.Value,
			BackgroundTransparency = 0,
			Parent = Dialog.Root,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			SatCursor,
		})

		local OldColorFrame = New("Frame", {
			BackgroundColor3 = Colorpicker.Value,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = Colorpicker.Transparency,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
		})

		local OldColorFrameChecker = New("ImageLabel", {
			Image = "http://www.roblox.com/asset/?id=14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(40, 40),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(112, 220),
			Size = UDim2.fromOffset(88, 24),
			Parent = Dialog.Root,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			New("UIStroke", {
				Thickness = 2,
				Transparency = 0.75,
			}),
			OldColorFrame,
		})

		local DialogDisplayFrame = New("Frame", {
			BackgroundColor3 = Colorpicker.Value,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
		})

		local DialogDisplayFrameChecker = New("ImageLabel", {
			Image = "http://www.roblox.com/asset/?id=14204231522",
			ImageTransparency = 0.45,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(40, 40),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(20, 220),
			Size = UDim2.fromOffset(88, 24),
			Parent = Dialog.Root,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			New("UIStroke", {
				Thickness = 2,
				Transparency = 0.75,
			}),
			DialogDisplayFrame,
		})

		local SequenceTable = {}

		for Color = 0, 1, 0.1 do
			table.insert(SequenceTable, ColorSequenceKeypoint.new(Color, Color3.fromHSV(Color, 1, 1)))
		end

		local HueSliderGradient = New("UIGradient", {
			Color = ColorSequence.new(SequenceTable),
			Rotation = 90,
		})

		local HueDragHolder = New("Frame", {
			Size = UDim2.new(1, 0, 1, -10),
			Position = UDim2.fromOffset(0, 5),
			BackgroundTransparency = 1,
		})

		local HueDrag = New("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Image = "http://www.roblox.com/asset/?id=12266946128",
			Parent = HueDragHolder,
			ThemeTag = {
				ImageColor3 = "DialogInput",
			},
		})

		local HueSlider = New("Frame", {
			Size = UDim2.fromOffset(12, 190),
			Position = UDim2.fromOffset(210, 55),
			Parent = Dialog.Root,
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),
			HueSliderGradient,
			HueDragHolder,
		})

		local HexInput = CreateInput()
		HexInput.Frame.Position = UDim2.fromOffset(Config.Transparency and 260 or 240, 55)
		CreateInputLabel("Hex", UDim2.fromOffset(Config.Transparency and 360 or 340, 55))

		local RedInput = CreateInput()
		RedInput.Frame.Position = UDim2.fromOffset(Config.Transparency and 260 or 240, 95)
		CreateInputLabel("Red", UDim2.fromOffset(Config.Transparency and 360 or 340, 95))

		local GreenInput = CreateInput()
		GreenInput.Frame.Position = UDim2.fromOffset(Config.Transparency and 260 or 240, 135)
		CreateInputLabel("Green", UDim2.fromOffset(Config.Transparency and 360 or 340, 135))

		local BlueInput = CreateInput()
		BlueInput.Frame.Position = UDim2.fromOffset(Config.Transparency and 260 or 240, 175)
		CreateInputLabel("Blue", UDim2.fromOffset(Config.Transparency and 360 or 340, 175))

		local AlphaInput
		if Config.Transparency then
			AlphaInput = CreateInput()
			AlphaInput.Frame.Position = UDim2.fromOffset(260, 215)
			CreateInputLabel("Alpha", UDim2.fromOffset(360, 215))
		end

		local TransparencySlider, TransparencyDrag, TransparencyColor
		if Config.Transparency then
			local TransparencyDragHolder = New("Frame", {
				Size = UDim2.new(1, 0, 1, -10),
				Position = UDim2.fromOffset(0, 5),
				BackgroundTransparency = 1,
			})

			TransparencyDrag = New("ImageLabel", {
				Size = UDim2.fromOffset(14, 14),
				Image = "http://www.roblox.com/asset/?id=12266946128",
				Parent = TransparencyDragHolder,
				ThemeTag = {
					ImageColor3 = "DialogInput",
				},
			})

			TransparencyColor = New("Frame", {
				Size = UDim2.fromScale(1, 1),
			}, {
				New("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Rotation = 270,
				}),
				New("UICorner", {
					CornerRadius = UDim.new(1, 0),
				}),
			})

			TransparencySlider = New("Frame", {
				Size = UDim2.fromOffset(12, 190),
				Position = UDim2.fromOffset(230, 55),
				Parent = Dialog.Root,
				BackgroundTransparency = 1,
			}, {
				New("UICorner", {
					CornerRadius = UDim.new(1, 0),
				}),
				New("ImageLabel", {
					Image = "http://www.roblox.com/asset/?id=14204231522",
					ImageTransparency = 0.45,
					ScaleType = Enum.ScaleType.Tile,
					TileSize = UDim2.fromOffset(40, 40),
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Parent = Dialog.Root,
				}, {
					New("UICorner", {
						CornerRadius = UDim.new(1, 0),
					}),
				}),
				TransparencyColor,
				TransparencyDragHolder,
			})
		end

		local function Display()
			SatVibMap.BackgroundColor3 = Color3.fromHSV(Hue, 1, 1)
			HueDrag.Position = UDim2.new(0, -1, Hue, -6)
			SatCursor.Position = UDim2.new(Sat, 0, 1 - Vib, 0)
			DialogDisplayFrame.BackgroundColor3 = Color3.fromHSV(Hue, Sat, Vib)

			HexInput.Input.Text = "#" .. Color3.fromHSV(Hue, Sat, Vib):ToHex()
			RedInput.Input.Text = GetRGB()["R"]
			GreenInput.Input.Text = GetRGB()["G"]
			BlueInput.Input.Text = GetRGB()["B"]

			if Config.Transparency then
				TransparencyColor.BackgroundColor3 = Color3.fromHSV(Hue, Sat, Vib)
				DialogDisplayFrame.BackgroundTransparency = Transparency
				TransparencyDrag.Position = UDim2.new(0, -1, 1 - Transparency, -6)
				AlphaInput.Input.Text = require(Root):Round((1 - Transparency) * 100, 0) .. "%"
			end
		end

		Creator.AddSignal(HexInput.Input.FocusLost, function(Enter)
			if Enter then
				local Success, Result = pcall(Color3.fromHex, HexInput.Input.Text)
				if Success and typeof(Result) == "Color3" then
					Hue, Sat, Vib = Color3.toHSV(Result)
				end
			end
			Display()
		end)

		Creator.AddSignal(RedInput.Input.FocusLost, function(Enter)
			if Enter then
				local CurrentColor = GetRGB()
				local Success, Result = pcall(Color3.fromRGB, RedInput.Input.Text, CurrentColor["G"], CurrentColor["B"])
				if Success and typeof(Result) == "Color3" then
					if tonumber(RedInput.Input.Text) <= 255 then
						Hue, Sat, Vib = Color3.toHSV(Result)
					end
				end
			end
			Display()
		end)

		Creator.AddSignal(GreenInput.Input.FocusLost, function(Enter)
			if Enter then
				local CurrentColor = GetRGB()
				local Success, Result =
					pcall(Color3.fromRGB, CurrentColor["R"], GreenInput.Input.Text, CurrentColor["B"])
				if Success and typeof(Result) == "Color3" then
					if tonumber(GreenInput.Input.Text) <= 255 then
						Hue, Sat, Vib = Color3.toHSV(Result)
					end
				end
			end
			Display()
		end)

		Creator.AddSignal(BlueInput.Input.FocusLost, function(Enter)
			if Enter then
				local CurrentColor = GetRGB()
				local Success, Result =
					pcall(Color3.fromRGB, CurrentColor["R"], CurrentColor["G"], BlueInput.Input.Text)
				if Success and typeof(Result) == "Color3" then
					if tonumber(BlueInput.Input.Text) <= 255 then
						Hue, Sat, Vib = Color3.toHSV(Result)
					end
				end
			end
			Display()
		end)

		if Config.Transparency then
			Creator.AddSignal(AlphaInput.Input.FocusLost, function(Enter)
				if Enter then
					pcall(function()
						local Value = tonumber(AlphaInput.Input.Text)
						if Value >= 0 and Value <= 100 then
							Transparency = 1 - Value * 0.01
						end
					end)
				end
				Display()
			end)
		end

		Creator.AddSignal(SatVibMap.InputBegan, function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
					local MinX = SatVibMap.AbsolutePosition.X
					local MaxX = MinX + SatVibMap.AbsoluteSize.X
					local MouseX = math.clamp(Mouse.X, MinX, MaxX)

					local MinY = SatVibMap.AbsolutePosition.Y
					local MaxY = MinY + SatVibMap.AbsoluteSize.Y
					local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

					Sat = (MouseX - MinX) / (MaxX - MinX)
					Vib = 1 - ((MouseY - MinY) / (MaxY - MinY))
					Display()

					RenderStepped:Wait()
				end
			end
		end)

		Creator.AddSignal(HueSlider.InputBegan, function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
					local MinY = HueSlider.AbsolutePosition.Y
					local MaxY = MinY + HueSlider.AbsoluteSize.Y
					local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

					Hue = ((MouseY - MinY) / (MaxY - MinY))
					Display()

					RenderStepped:Wait()
				end
			end
		end)

		if Config.Transparency then
			Creator.AddSignal(TransparencySlider.InputBegan, function(Input)
				if Input.UserInputType == Enum.UserInputType.MouseButton1 then
					while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
						local MinY = TransparencySlider.AbsolutePosition.Y
						local MaxY = MinY + TransparencySlider.AbsoluteSize.Y
						local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

						Transparency = 1 - ((MouseY - MinY) / (MaxY - MinY))
						Display()

						RenderStepped:Wait()
					end
				end
			end)
		end

		Display()

		Dialog:Button("Done", function()
			Colorpicker:SetValue({ Hue, Sat, Vib }, Transparency)
		end)
		Dialog:Button("Cancel")
		Dialog:Open()
	end

	function Colorpicker:Display()
		Colorpicker.Value = Color3.fromHSV(Colorpicker.Hue, Colorpicker.Sat, Colorpicker.Vib)

		DisplayFrameColor.BackgroundColor3 = Colorpicker.Value
		DisplayFrameColor.BackgroundTransparency = Colorpicker.Transparency

		Element.Library:SafeCallback(Colorpicker.Callback, Colorpicker.Value)
		Element.Library:SafeCallback(Colorpicker.Changed, Colorpicker.Value)
	end

	function Colorpicker:SetValue(HSV, Transparency)
		local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

		Colorpicker.Transparency = Transparency or 0
		Colorpicker:SetHSVFromRGB(Color)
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

	Creator.AddSignal(ColorpickerFrame.Frame.MouseButton1Click, function()
		CreateColorDialog()
	end)

	Colorpicker:Display()

	Library.Options[Idx] = Colorpicker
	return Colorpicker
end

return Element

end,[22]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(22)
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
		elseif typeof(Config.Width) == "number" then
			if Config.Width > 1 then
				LineWidth = UDim2.new(0, Config.Width, 0, 1)
			else
				LineWidth = UDim2.new(Config.Width, 0, 0, 1)
			end
		end
	end

	local DividerFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 9),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = self.Container,
		LayoutOrder = 0,
	}, {
		New("Frame", {
			Size = LineWidth,
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 0.45,
			ThemeTag = {
				BackgroundColor3 = "TitleBarLine",
			},
		})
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

end,[23]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(23)
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Camera = game:GetService("Workspace").CurrentCamera

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Icons = require(Root.Icons)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

-- Normalize flat values ("Forest") or rich option tables ({ Value, Label, Icon, Color, TextColor, IconColor })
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

local function ApplyIconToImageLabel(ImgLabel, IconName)
	if not ImgLabel then return false end
	if not IconName or IconName == "" then
		ImgLabel.Image = ""
		ImgLabel.Visible = false
		return false
	end

	local IconLabel = Icons.Icon2(IconName)
	if IconLabel then
		local isAsset = typeof(IconLabel) == "string" and string.find(IconLabel, "rbxassetid://")
		if isAsset then
			ImgLabel.Image = IconLabel
			ImgLabel.ImageRectSize = Vector2.new(0, 0)
			ImgLabel.ImageRectOffset = Vector2.new(0, 0)
		else
			ImgLabel.Image = IconLabel[1] or ""
			if IconLabel[2] then
				ImgLabel.ImageRectSize = IconLabel[2].ImageRectSize or Vector2.new(0, 0)
				ImgLabel.ImageRectOffset = IconLabel[2].ImageRectPosition or Vector2.new(0, 0)
			else
				ImgLabel.ImageRectSize = Vector2.new(0, 0)
				ImgLabel.ImageRectOffset = Vector2.new(0, 0)
			end
		end
		ImgLabel.Visible = ImgLabel.Image ~= ""
		return ImgLabel.Visible
	end

	ImgLabel.Image = ""
	ImgLabel.Visible = false
	return false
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

	local SearchEnabled = Config.Search == true
	local ShowSelectActions = Dropdown.Multi and (Config.AllowSelectAll ~= false)

	local IsInRow = (self.Type == "Row")
	local TriggerWidth = Config.Width or (IsInRow and 112 or 164)

	local DropdownFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	DropdownFrame.LabelHolder.Size = UDim2.new(1, -(TriggerWidth + 32), 0, 0)
	DropdownFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Dropdown.Frame = DropdownFrame.Frame
	Dropdown.SetTitle = DropdownFrame.SetTitle
	Dropdown.SetDesc = DropdownFrame.SetDesc
	Dropdown.SetTitleColor = DropdownFrame.SetTitleColor
	Dropdown.SetDescColor = DropdownFrame.SetDescColor
	Creator.AttachOrderMethods(Dropdown, DropdownFrame.Frame)

	local DropdownDisplayIcon = New("ImageLabel", {
		Name = "DropdownDisplayIcon",
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
		ThemeTag = {
			ImageColor3 = "SubText",
		},
	})

	local DropdownDisplay = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.SemiBold),
		Text = "--",
		RichText = true,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -32, 0, 16),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local DropdownIco = New("ImageLabel", {
		Image = "rbxassetid://10709790948",
		Size = UDim2.fromOffset(15, 15),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = {
			ImageColor3 = "SubText",
		},
	})

	local DropdownInnerStroke = New("UIStroke", {
		Transparency = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		ThemeTag = {
			Color = "InElementBorder",
		},
	})

	local DropdownInner = New("TextButton", {
		Size = UDim2.fromOffset(TriggerWidth, 32),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.87,
		Parent = DropdownFrame.Frame,
		Text = "",
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "DropdownFrame",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),
		DropdownInnerStroke,
		DropdownIco,
		DropdownDisplayIcon,
		DropdownDisplay,
	})

	Creator.AddSignal(DropdownInner.MouseEnter, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.80 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(DropdownInner.MouseLeave, function()
		if not Dropdown.Opened then
			Creator.Tween(DropdownInner, { BackgroundTransparency = 0.87 }, Creator.Motion.Fast)
		end
	end)
	Creator.AddSignal(DropdownInner.MouseButton1Down, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.75 }, Creator.Motion.Fast)
	end)
	Creator.AddSignal(DropdownInner.MouseButton1Up, function()
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.80 }, Creator.Motion.Fast)
	end)

	local DropdownListLayout = New("UIListLayout", {
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	-- Zero top/bottom internal padding so outer 6px top & 6px bottom margins stay 100% symmetrical!
	local DropdownScrollPadding = New("UIPadding", {
		PaddingRight = UDim.new(0, 0),
		PaddingTop = UDim.new(0, 0),
		PaddingBottom = UDim.new(0, 0),
	})

	local DropdownScrollFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 1, -- Hidden until actually scrollable & fully open (zero scrollbar flash!)
		ScrollBarThickness = 0,
		ScrollingEnabled = false,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 22,
	}, {
		DropdownListLayout,
		DropdownScrollPadding,
	})

	local DropdownHolderStroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1,
		Transparency = 0.55,
		ThemeTag = {
			Color = "DropdownBorder",
		},
	})

	-- Clipped content card (prevents ANY item/hover/focus overflow outside bounds!)
	local DropdownHolderFrame = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		ZIndex = 21,
		ThemeTag = {
			BackgroundColor3 = "DropdownHolder",
		},
	}, {
		DropdownScrollFrame,
		New("UICorner", {
			CornerRadius = UDim.new(0, 12),
		}),
		DropdownHolderStroke,
	})

	-- Soft drop shadow kept OUTSIDE the clipped content card so shadow stays visible while content stays strictly clipped
	local DropdownShadow = New("ImageLabel", {
		BackgroundTransparency = 1,
		Image = "http://www.roblox.com/asset/?id=5554236805",
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(23, 23, 277, 277),
		Size = UDim2.fromScale(1, 1) + UDim2.fromOffset(32, 32),
		Position = UDim2.fromOffset(-16, -16),
		ImageColor3 = Color3.fromRGB(0, 0, 0),
		ImageTransparency = 1,
		ZIndex = 20,
	})

	local DropdownHolderCanvas = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(190, 200),
		Parent = self.Library.GUI,
		Visible = false,
		ZIndex = 20,
	}, {
		DropdownShadow,
		DropdownHolderFrame,
	})
	table.insert(Library.OpenFrames, DropdownHolderCanvas)
	Library._OpenDropdowns = Library._OpenDropdowns or {}
	table.insert(Library._OpenDropdowns, Dropdown)

	local TopContentY = 6
	local SearchBox
	local TopHeaderFrames = {}

	if SearchEnabled then
		local SearchIcon = New("ImageLabel", {
			Image = "rbxassetid://10734943674",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 24,
			ThemeTag = {
				ImageColor3 = "SubText",
			},
		})

		SearchBox = New("TextBox", {
			FontFace = Creator.Font(Enum.FontWeight.SemiBold),
			Text = "",
			PlaceholderText = "Search...",
			TextColor3 = Color3.fromRGB(240, 240, 240),
			PlaceholderColor3 = Color3.fromRGB(145, 145, 155),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -34, 1, 0),
			Position = UDim2.fromOffset(30, 0),
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			ZIndex = 24,
			ThemeTag = {
				TextColor3 = "Text",
				PlaceholderColor3 = "SubText",
			},
		})

		local SearchStroke = New("UIStroke", {
			Transparency = 0.65,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "InElementBorder",
			},
		})

		local SearchFrame = New("Frame", {
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, TopContentY),
			BackgroundTransparency = 0.90,
			ClipsDescendants = true,
			ZIndex = 23,
			Parent = DropdownHolderFrame,
			ThemeTag = {
				BackgroundColor3 = "DropdownFrame",
			},
		}, {
			New("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			SearchStroke,
			SearchIcon,
			SearchBox,
		})
		table.insert(TopHeaderFrames, SearchFrame)

		Creator.AddSignal(SearchBox.Focused, function()
			if SectionAccent then
				SearchStroke.Color = SectionAccent
			else
				Creator.OverrideTag(SearchStroke, { Color = "Accent" })
			end
			Creator.Tween(SearchStroke, { Transparency = 0.25 }, Creator.Motion.Fast)
		end)
		Creator.AddSignal(SearchBox.FocusLost, function()
			Creator.OverrideTag(SearchStroke, { Color = "InElementBorder" })
			Creator.Tween(SearchStroke, { Transparency = 0.65 }, Creator.Motion.Fast)
		end)

		TopContentY = TopContentY + 36
	end

	-- Select All / Deselect All Action Bar (borderless soft tonal pills, pinned at top of Multi dropdowns)
	if ShowSelectActions then
		local ActionsHolder = New("Frame", {
			Name = "SelectActionsBar",
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, TopContentY),
			BackgroundTransparency = 1,
			ZIndex = 23,
			Parent = DropdownHolderFrame,
		})
		table.insert(TopHeaderFrames, ActionsHolder)

		local function MakeActionPill(Name, LabelText, IconName, ThemeColorKey, PosXScale, PosXOffset, OnClick)
			local IconObj = Icons.Image({
				Icon = IconName,
				Size = UDim2.fromOffset(13, 13),
				Colors = { ThemeColorKey },
			})
			IconObj.IconFrame.ZIndex = 25

			local PillLabel = New("TextLabel", {
				Text = LabelText,
				FontFace = Creator.Font(Enum.FontWeight.SemiBold),
				TextSize = 13,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				ZIndex = 25,
				ThemeTag = {
					TextColor3 = ThemeColorKey,
				},
			})

			local PillBtn = New("TextButton", {
				Name = Name,
				Size = UDim2.new(0.5, -3, 1, 0),
				Position = UDim2.new(PosXScale, PosXOffset, 0, 0),
				BackgroundTransparency = 0.84,
				Text = "",
				ZIndex = 24,
				Parent = ActionsHolder,
				ThemeTag = {
					BackgroundColor3 = ThemeColorKey,
				},
			}, {
				New("UICorner", {
					CornerRadius = UDim.new(0, 8),
				}),
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				}),
				IconObj.IconFrame,
				PillLabel,
			})

			Creator.AddSignal(PillBtn.MouseEnter, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.72 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseLeave, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.84 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Down, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.62 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Up, function()
				Creator.Tween(PillBtn, { BackgroundTransparency = 0.72 }, Creator.Motion.Fast)
			end)
			Creator.AddSignal(PillBtn.MouseButton1Click, OnClick)

			return PillBtn
		end

		MakeActionPill("SelectAllBtn", "Select All", "check-check", "Success", 0, 0, function()
			Dropdown:SelectAll(true)
		end)
		MakeActionPill("DeselectAllBtn", "Deselect All", "x", "Danger", 0.5, 3, function()
			Dropdown:DeselectAll(true)
		end)

		TopContentY = TopContentY + 36
	end

	DropdownScrollFrame.Position = UDim2.fromOffset(6, TopContentY)
	DropdownScrollFrame.Size = UDim2.new(1, -12, 1, -(TopContentY + 6))

	local ListSizeX = 190
	local VisibleCount = 0
	local NeedsScroll = false
	local IsAnimatingOpenClose = false

	local function GetViewportSize()
		local cam = workspace.CurrentCamera or Camera
		return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	end

	local OpenedAbove = false

	local function SyncScrollBarState()
		if NeedsScroll and Dropdown.Opened and not IsAnimatingOpenClose then
			DropdownScrollFrame.ScrollingEnabled = true
			DropdownScrollFrame.ScrollBarThickness = 3
			DropdownScrollPadding.PaddingRight = UDim.new(0, 6)
			Creator.Tween(DropdownScrollFrame, { ScrollBarImageTransparency = 0.78 }, Creator.Motion.Fast)
		else
			DropdownScrollFrame.ScrollingEnabled = false
			DropdownScrollFrame.ScrollBarThickness = 0
			DropdownScrollFrame.ScrollBarImageTransparency = 1
			DropdownScrollPadding.PaddingRight = UDim.new(0, 0)
		end
	end

	local function RecalculateListPosition()
		local vp = GetViewportSize()
		local innerPos = DropdownInner.AbsolutePosition
		local innerSize = DropdownInner.AbsoluteSize
		local menuW = DropdownHolderCanvas.Size.X.Offset
		local menuH = DropdownHolderCanvas.Size.Y.Offset

		local targetX = innerPos.X + innerSize.X - menuW
		targetX = math.clamp(targetX, 8, math.max(8, vp.X - menuW - 8))

		local belowY = innerPos.Y + innerSize.Y + 6
		local aboveY = innerPos.Y - menuH - 6
		local targetY = belowY
		OpenedAbove = false
		if belowY + menuH > vp.Y - 8 then
			if aboveY >= 8 then
				targetY = aboveY
				OpenedAbove = true
			else
				targetY = math.clamp(vp.Y - menuH - 8, 8, math.max(8, vp.Y - menuH - 8))
			end
		end

		DropdownHolderCanvas.Position = UDim2.fromOffset(targetX, targetY)
	end

	local function RecalculateListSize()
		local vp = GetViewportSize()
		local minW = math.max(ShowSelectActions and 206 or 176, DropdownInner.AbsoluteSize.X)
		local maxW = Config.MaxWidth or math.min(340, math.max(minW, vp.X - 24))
		local clampedW = math.clamp(ListSizeX, minW, maxW)

		local maxListHeight = Config.MaxHeight or math.min(264, math.max(132, math.floor(vp.Y * 0.44)))
		-- Exact item stack height (no inflated extra bottom gap!)
		local rawContentH = math.max(32, DropdownListLayout.AbsoluteContentSize.Y)
		local listAreaH = math.min(rawContentH, maxListHeight)
		local totalH = TopContentY + listAreaH + 6
		local maxAllowedH = math.max(120, vp.Y - 24)
		if totalH > maxAllowedH then
			totalH = maxAllowedH
			listAreaH = math.max(32, totalH - TopContentY - 6)
		end

		NeedsScroll = rawContentH > (listAreaH + 1)
		DropdownScrollFrame.CanvasSize = UDim2.fromOffset(0, NeedsScroll and rawContentH or 0)
		DropdownHolderCanvas.Size = UDim2.fromOffset(clampedW, totalH)

		if not IsAnimatingOpenClose then
			SyncScrollBarState()
		end
		RecalculateListPosition()
	end

	local function RecalculateCanvasSize()
		local rawContentH = math.max(0, DropdownListLayout.AbsoluteContentSize.Y)
		DropdownScrollFrame.CanvasSize = UDim2.fromOffset(0, NeedsScroll and rawContentH or 0)
	end

	RecalculateListSize()

	Creator.AddSignal(DropdownInner:GetPropertyChangedSignal("AbsolutePosition"), function()
		if Dropdown.Opened then
			RecalculateListPosition()
		end
	end)
	Creator.AddSignal(DropdownListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		RecalculateListSize()
		RecalculateCanvasSize()
	end)

	Creator.AddSignal(DropdownInner.MouseButton1Click, function()
		if Dropdown.Opened then
			Dropdown:Close()
		else
			Dropdown:Open()
		end
	end)

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if not Dropdown.Opened then return end
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			local pos = Input.Position
			local clickX, clickY = pos.X, pos.Y
			local mPos, mSize = DropdownHolderFrame.AbsolutePosition, DropdownHolderFrame.AbsoluteSize
			local tPos, tSize = DropdownInner.AbsolutePosition, DropdownInner.AbsoluteSize

			local inMenu = clickX >= mPos.X and clickX <= mPos.X + mSize.X and clickY >= mPos.Y and clickY <= mPos.Y + mSize.Y
			local inTrigger = clickX >= tPos.X and clickX <= tPos.X + tSize.X and clickY >= tPos.Y and clickY <= tPos.Y + tSize.Y

			if not inMenu and not inTrigger then
				Dropdown:Close()
			end
		end
	end)

	if SearchEnabled then
		Creator.AddSignal(SearchBox:GetPropertyChangedSignal("Text"), function()
			Dropdown.SearchFilter = SearchBox.Text
			Dropdown:ApplySearch()
		end)
	end

	local ScrollFrame = self.ScrollFrame
	local OpenToken = 0

	function Dropdown:Open()
		OpenToken = OpenToken + 1
		local myToken = OpenToken

		for _, otherDrop in next, Library._OpenDropdowns or {} do
			if otherDrop and otherDrop ~= Dropdown and otherDrop.Opened then
				otherDrop:Close()
			end
		end

		Dropdown.Opened = true
		IsAnimatingOpenClose = true

		if ScrollFrame then
			ScrollFrame.ScrollingEnabled = false
		end

		-- Guarantee scrollbar is completely hidden while opening so it NEVER flashes on short dropdowns
		DropdownScrollFrame.ScrollingEnabled = false
		DropdownScrollFrame.ScrollBarThickness = 0
		DropdownScrollFrame.ScrollBarImageTransparency = 1
		DropdownScrollFrame.Visible = true
		for _, hdr in ipairs(TopHeaderFrames) do
			hdr.Visible = true
		end

		RecalculateListSize()
		DropdownScrollFrame.CanvasPosition = Vector2.new(0, 0)

		-- Zero-jitter height expand from trigger edge with clean fade-in (no UIScale, no border flash)
		DropdownHolderFrame.AnchorPoint = OpenedAbove and Vector2.new(0, 1) or Vector2.new(0, 0)
		DropdownHolderFrame.Position = OpenedAbove and UDim2.fromScale(0, 1) or UDim2.fromScale(0, 0)
		DropdownHolderFrame.Size = UDim2.new(1, 0, 0, 10)
		DropdownHolderFrame.BackgroundTransparency = 0.25
		DropdownHolderStroke.Transparency = 1
		DropdownShadow.ImageTransparency = 1
		DropdownHolderCanvas.Visible = true

		local openTween = Creator.Tween(DropdownHolderFrame, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
		}, Creator.Motion.Snappy)
		Creator.Tween(DropdownHolderStroke, { Transparency = 0.55 }, Creator.Motion.Fast)
		Creator.Tween(DropdownShadow, { ImageTransparency = 0.28 }, Creator.Motion.Smooth)
		Creator.Tween(DropdownIco, { Rotation = 180 }, Creator.Motion.Smooth)
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.78 }, Creator.Motion.Fast)

		local function finishOpen()
			if myToken == OpenToken and Dropdown.Opened then
				IsAnimatingOpenClose = false
				SyncScrollBarState()
			end
		end

		if openTween then
			openTween.Completed:Connect(finishOpen)
		else
			finishOpen()
		end
	end

	function Dropdown:Close()
		if not Dropdown.Opened then return end
		OpenToken = OpenToken + 1
		local myToken = OpenToken

		Dropdown.Opened = false
		IsAnimatingOpenClose = true

		if ScrollFrame then
			ScrollFrame.ScrollingEnabled = true
		end

		-- Hide scrollbar IMMEDIATELY before shrinking height so it never flashes during close
		DropdownScrollFrame.ScrollingEnabled = false
		DropdownScrollFrame.ScrollBarThickness = 0
		DropdownScrollFrame.ScrollBarImageTransparency = 1

		Creator.Tween(DropdownIco, { Rotation = 0 }, Creator.Motion.Smooth)
		Creator.Tween(DropdownInner, { BackgroundTransparency = 0.87 }, Creator.Motion.Fast)
		Creator.Tween(DropdownShadow, { ImageTransparency = 1 }, TweenInfo.new(0.10, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))

		-- Fade stroke & background out BEFORE height hits 0 so ZERO leftover horizontal line ever renders!
		Creator.Tween(DropdownHolderStroke, { Transparency = 1 }, TweenInfo.new(0.08, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		local closeTween = Creator.Tween(DropdownHolderFrame, {
			Size = UDim2.new(1, 0, 0, 6),
			BackgroundTransparency = 1,
		}, TweenInfo.new(0.13, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))

		task.delay(0.05, function()
			if myToken == OpenToken and not Dropdown.Opened then
				DropdownScrollFrame.Visible = false
				for _, hdr in ipairs(TopHeaderFrames) do
					hdr.Visible = false
				end
			end
		end)

		local function finishClose()
			if myToken == OpenToken and not Dropdown.Opened then
				IsAnimatingOpenClose = false
				DropdownHolderCanvas.Visible = false
				DropdownHolderFrame.Size = UDim2.fromScale(1, 1)
				DropdownHolderFrame.BackgroundTransparency = 0
				DropdownHolderStroke.Transparency = 0.42
				DropdownScrollFrame.Visible = true
				for _, hdr in ipairs(TopHeaderFrames) do
					hdr.Visible = true
				end
			end
		end

		if closeTween then
			closeTween.Completed:Connect(finishClose)
		else
			finishClose()
		end

		if SearchEnabled and SearchBox then
			SearchBox.Text = ""
			Dropdown.SearchFilter = ""
			Dropdown:ApplySearch()
		end
	end

	function Dropdown:Display()
		local Str = ""
		local IconOption = nil

		if Dropdown.Multi then
			local Labels = {}
			local SelectedOptions = {}
			for _, Option in ipairs(Dropdown.NormalizedValues) do
				if Dropdown.Value[Option.Value] then
					table.insert(Labels, Option.Label)
					table.insert(SelectedOptions, Option)
					if not IconOption and Option.Icon then
						IconOption = Option
					end
				end
			end
			Str = table.concat(Labels, ", ")
			DropdownDisplay.Text = (Str == "" and "--" or Str)
			if #SelectedOptions == 1 and SelectedOptions[1].Color then
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", SelectedOptions[1].Color, "Text")
			else
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", nil, "Text")
			end
		else
			local SelectedOption = Dropdown.Value ~= nil and Dropdown.OptionByValue[Dropdown.Value] or nil
			if SelectedOption then
				DropdownDisplay.Text = SelectedOption.Label
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", SelectedOption.Color, "Text")
				if SelectedOption.Icon then
					IconOption = SelectedOption
				end
			else
				Str = Dropdown.Value ~= nil and tostring(Dropdown.Value) or ""
				DropdownDisplay.Text = (Str == "" and "--" or Str)
				Creator.ApplyCustomColor(DropdownDisplay, "TextColor3", nil, "Text")
			end
		end

		local HasDisplayIcon = IconOption and ApplyIconToImageLabel(DropdownDisplayIcon, IconOption.Icon) or false
		if HasDisplayIcon then
			DropdownDisplayIcon.Visible = true
			Creator.ApplyCustomColor(DropdownDisplayIcon, "ImageColor3", IconOption.IconColor or IconOption.Color or SectionAccent, "Accent")
			DropdownDisplay.Position = UDim2.new(0, 29, 0.5, 0)
			DropdownDisplay.Size = UDim2.new(1, -50, 0, 16)
		else
			DropdownDisplayIcon.Visible = false
			DropdownDisplay.Position = UDim2.new(0, 10, 0.5, 0)
			DropdownDisplay.Size = UDim2.new(1, -32, 0, 16)
		end
	end

	function Dropdown:GetActiveValues()
		if Dropdown.Multi then
			local T = {}
			for Value, Bool in next, Dropdown.Value do
				if Bool then
					table.insert(T, Value)
				end
			end
			return T
		else
			return Dropdown.Value ~= nil and 1 or 0
		end
	end

	function Dropdown:SelectAll(RespectFilter)
		if not Dropdown.Multi then return end
		for Button, Table in next, Dropdown.Buttons do
			if not RespectFilter or Button.Visible then
				Dropdown.Value[Table.Value] = true
			end
		end
		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:DeselectAll(RespectFilter)
		if not Dropdown.Multi then return end
		if RespectFilter and SearchEnabled and Dropdown.SearchFilter ~= "" then
			for Button, Table in next, Dropdown.Buttons do
				if Button.Visible then
					Dropdown.Value[Table.Value] = nil
				end
			end
		else
			Dropdown.Value = {}
		end
		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:BuildDropdownList()
		if not Dropdown.ButtonPool then
			Dropdown.ButtonPool = {}
		end

		Dropdown.Buttons = {}
		Dropdown.NormalizedValues = {}
		Dropdown.OptionByValue = {}

		if Dropdown.NoResultsLabel then
			Dropdown.NoResultsLabel:Destroy()
			Dropdown.NoResultsLabel = nil
		end

		local Count = 0
		local MaxLabelWidth = 0
		local AnyHasIcon = false

		for IdxKey, RawItem in ipairs(Dropdown.Values) do
			local Option = NormalizeOption(RawItem, Config)
			table.insert(Dropdown.NormalizedValues, Option)
			Dropdown.OptionByValue[Option.Value] = Option
			if Option.Icon then
				AnyHasIcon = true
			end

			local Table = {
				Value = Option.Value,
				Label = Option.Label,
				Option = Option,
				Selected = false,
			}

			Count = Count + 1
			local CurrentCount = Count

			local Button, ButtonLabel, ButtonSelector, OptionIcon
			local Cache

			if CurrentCount <= #Dropdown.ButtonPool then
				Cache = Dropdown.ButtonPool[CurrentCount]
				Button = Cache.Button
				ButtonLabel = Cache.Label
				ButtonSelector = Cache.Selector
				OptionIcon = Cache.OptionIcon

				Button.Visible = true
				Button.LayoutOrder = CurrentCount
				ButtonLabel.Text = Option.Label
			else
				local CheckIcon = Icons.Image({
					Icon = "check",
					Size = UDim2.fromOffset(13, 13),
					Colors = { SectionAccent or "Accent" },
				})
				ButtonSelector = CheckIcon.IconFrame
				ButtonSelector.Name = "ButtonSelector"
				ButtonSelector.Position = UDim2.new(0, 9, 0.5, 0)
				ButtonSelector.AnchorPoint = Vector2.new(0, 0.5)
				ButtonSelector.ZIndex = 24

				OptionIcon = New("ImageLabel", {
					Name = "OptionIcon",
					Size = UDim2.fromOffset(15, 15),
					Position = UDim2.new(0, 28, 0.5, 0),
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 1,
					Visible = false,
					ZIndex = 24,
					ThemeTag = {
						ImageColor3 = "SubText",
					},
				})

				ButtonLabel = New("TextLabel", {
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					Text = Option.Label,
					RichText = true,
					TextColor3 = Color3.fromRGB(235, 235, 240),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -38, 1, 0),
					Position = UDim2.fromOffset(30, 0),
					Name = "ButtonLabel",
					ZIndex = 24,
					ThemeTag = { TextColor3 = "Text" },
				})

				Button = New("TextButton", {
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					LayoutOrder = CurrentCount,
					ZIndex = 23,
					Text = "",
					Parent = DropdownScrollFrame,
					ThemeTag = { BackgroundColor3 = "DropdownOption" },
				}, {
					ButtonSelector,
					OptionIcon,
					ButtonLabel,
					New("UICorner", { CornerRadius = UDim.new(0, 8) }),
				})

				local BackMotor, SetBackTransparency = Creator.SpringMotor(1, Button, "BackgroundTransparency", true)
				local SelMotor, SetSelTransparency = Creator.SpringMotor(1, ButtonSelector, "ImageTransparency", true)

				Creator.AddSignal(Button.MouseEnter, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.84 or 0.89)
				end)
				Creator.AddSignal(Button.MouseLeave, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.89 or 1)
				end)
				Creator.AddSignal(Button.MouseButton1Down, function()
					SetBackTransparency(0.80)
				end)
				Creator.AddSignal(Button.MouseButton1Up, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					SetBackTransparency(CurrentTable.Selected and 0.84 or 0.89)
				end)

				Creator.AddSignal(Button.MouseButton1Click, function()
					local CurrentTable = Dropdown.ButtonPool[CurrentCount].Table
					local CurrentValue = CurrentTable.Value
					local Try = not CurrentTable.Selected

					if not Dropdown.Multi and Dropdown:GetActiveValues() == 1 and not Try and not Config.AllowNull then
						return
					end

					if Dropdown.Multi then
						CurrentTable.Selected = Try
						Dropdown.Value[CurrentValue] = CurrentTable.Selected and true or nil
					else
						CurrentTable.Selected = Try
						Dropdown.Value = CurrentTable.Selected and CurrentValue or nil

						for _, OtherButton in next, Dropdown.Buttons do
							OtherButton:UpdateButton()
						end
					end

					CurrentTable:UpdateButton()
					Dropdown:Display()

					Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
					Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

					if not Dropdown.Multi and Config.CloseOnSelect ~= false then
						Dropdown:Close()
					end
				end)

				Cache = {
					Button = Button,
					Label = ButtonLabel,
					Selector = ButtonSelector,
					OptionIcon = OptionIcon,
					SetBackTransparency = SetBackTransparency,
					SetSelTransparency = SetSelTransparency,
				}
				Dropdown.ButtonPool[CurrentCount] = Cache
			end

			local HasItemIcon = ApplyIconToImageLabel(OptionIcon, Option.Icon)
			if HasItemIcon then
				ButtonLabel.Position = UDim2.fromOffset(50, 0)
				ButtonLabel.Size = UDim2.new(1, -58, 1, 0)
			else
				ButtonLabel.Position = UDim2.fromOffset(30, 0)
				ButtonLabel.Size = UDim2.new(1, -38, 1, 0)
			end

			Cache.Table = Table

			local estWidth = math.max(ButtonLabel.TextBounds.X, #Option.Label * 7.5)
			if estWidth > MaxLabelWidth then
				MaxLabelWidth = estWidth
			end

			function Table:UpdateButton()
				local CurrentValue = Table.Value
				if Dropdown.Multi then
					Table.Selected = Dropdown.Value[CurrentValue] == true
					Cache.SetBackTransparency(Table.Selected and 0.89 or 1)
				else
					Table.Selected = (Dropdown.Value == CurrentValue)
					Cache.SetBackTransparency(Table.Selected and 0.89 or 1)
				end

				if Table.Option.Color then
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", Table.Option.Color, "Text")
				elseif Table.Selected and SectionAccent then
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", SectionAccent, "Accent")
				else
					Creator.ApplyCustomColor(Cache.Label, "TextColor3", nil, Table.Selected and "Accent" or "Text")
				end

				if Cache.OptionIcon and Cache.OptionIcon.Visible then
					if Table.Option.IconColor then
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", Table.Option.IconColor, "SubText")
					elseif Table.Selected and SectionAccent then
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", SectionAccent, "Accent")
					else
						Creator.ApplyCustomColor(Cache.OptionIcon, "ImageColor3", nil, Table.Selected and "Accent" or "SubText")
					end
				end

				Cache.SetSelTransparency(Table.Selected and 0 or 1)
			end

			Table:UpdateButton()
			Dropdown.Buttons[Button] = Table
		end

		if Dropdown.ButtonPool then
			for i = Count + 1, #Dropdown.ButtonPool do
				Dropdown.ButtonPool[i].Button.Visible = false
			end
		end

		VisibleCount = Count

		if Count > 0 then
			local extraPad = AnyHasIcon and 72 or 52
			ListSizeX = MaxLabelWidth + extraPad
		end

		Dropdown:Display()
		RecalculateListSize()
		RecalculateCanvasSize()
	end

	function Dropdown:ApplySearch()
		local filterText = SearchEnabled and Dropdown.SearchFilter ~= "" and string.lower(Dropdown.SearchFilter) or nil
		local Count = 0

		DropdownScrollFrame.CanvasPosition = Vector2.new(0, 0)

		for Button, Table in next, Dropdown.Buttons do
			local matches = true
			if filterText then
				local labelMatch = string.find(string.lower(Table.Label), filterText, 1, true)
				local valueMatch = string.find(string.lower(tostring(Table.Value)), filterText, 1, true)
				if not labelMatch and not valueMatch then
					matches = false
				end
			end

			Button.Visible = matches
			if matches then
				Count = Count + 1
			end
		end

		VisibleCount = Count

		if Count == 0 and SearchEnabled and Dropdown.SearchFilter ~= "" then
			if not Dropdown.NoResultsLabel then
				Dropdown.NoResultsLabel = New("TextLabel", {
					FontFace = Creator.Font(Enum.FontWeight.SemiBold),
					Text = "No results found",
					TextColor3 = Color3.fromRGB(160, 160, 170),
					TextSize = 14,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -5, 0, 32),
					ZIndex = 24,
					ThemeTag = {
						TextColor3 = "SubText",
					},
				})
			end
			Dropdown.NoResultsLabel.Parent = DropdownScrollFrame
			Dropdown.NoResultsLabel.Visible = true
		else
			if Dropdown.NoResultsLabel then
				Dropdown.NoResultsLabel.Visible = false
			end
		end

		RecalculateListSize()
		RecalculateCanvasSize()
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
					if type(Key) == "number" and State ~= nil then
						if Dropdown.OptionByValue[State] then
							nTable[State] = true
						end
					elseif State == true then
						if Dropdown.OptionByValue[Key] then
							nTable[Key] = true
						end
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

		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()

		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		DropdownFrame:Destroy()
		if DropdownHolderCanvas and DropdownHolderCanvas.Parent then
			DropdownHolderCanvas:Destroy()
		end
		Library.Options[Idx] = nil
	end

	Dropdown:BuildDropdownList()

	local Defaults = {}

	if type(Config.Default) == "string" then
		if Dropdown.OptionByValue[Config.Default] then
			table.insert(Defaults, Config.Default)
		end
	elseif type(Config.Default) == "table" then
		for k, v in next, Config.Default do
			if type(k) == "number" and Dropdown.OptionByValue[v] then
				table.insert(Defaults, v)
			elseif v == true and Dropdown.OptionByValue[k] then
				table.insert(Defaults, k)
			end
		end
	elseif type(Config.Default) == "number" and Dropdown.NormalizedValues[Config.Default] ~= nil then
		table.insert(Defaults, Dropdown.NormalizedValues[Config.Default].Value)
	end

	if #Defaults > 0 then
		if Dropdown.Multi then
			Dropdown.Value = {}
			for _, val in ipairs(Defaults) do
				Dropdown.Value[val] = true
			end
		else
			Dropdown.Value = Defaults[1]
		end

		for _, ButtonTable in next, Dropdown.Buttons do
			ButtonTable:UpdateButton()
		end
		Dropdown:Display()
	else
		Dropdown:Display()
	end

	Library.Options[Idx] = Dropdown
	return Dropdown
end

return Element

end,[24]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(24)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local AddSignal = Creator.AddSignal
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
		Numeric = Config.Numeric or false,
		Finished = Config.Finished or false,
		Callback = Config.Callback or function(Value) end,
		Type = "Input",
	}

	local IsInRow = (self.Type == "Row")
	local BoxWidth = Config.Width or (IsInRow and 104 or 160)

	local InputFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	InputFrame.LabelHolder.Size = UDim2.new(1, -(BoxWidth + 32), 0, 0)
	InputFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Input.Frame = InputFrame.Frame
	Input.SetTitle = InputFrame.SetTitle
	Input.SetDesc = InputFrame.SetDesc
	Input.SetTitleColor = InputFrame.SetTitleColor
	Input.SetDescColor = InputFrame.SetDescColor
	Creator.AttachOrderMethods(Input, InputFrame.Frame)

	local Textbox = require(Components.Textbox)(InputFrame.Frame, true)
	Textbox.Frame.Position = UDim2.new(1, -10, 0.5, 0)
	Textbox.Frame.AnchorPoint = Vector2.new(1, 0.5)
	Textbox.Frame.Size = UDim2.fromOffset(BoxWidth, 30)
	Textbox.Frame.ZIndex = 4
	Textbox.Input.Text = Config.Default or ""
	Textbox.Input.PlaceholderText = Config.Placeholder or ""

	local Box = Textbox.Input

	function Input:SetValue(Text)
		if Config.MaxLength and #Text > Config.MaxLength then
			Text = Text:sub(1, Config.MaxLength)
		end

		if Input.Numeric then
			if (not tonumber(Text)) and Text:len() > 0 then
				Text = Input.Value
			end
		end

		Input.Value = Text
		Box.Text = Text

		Library:SafeCallback(Input.Callback, Input.Value)
		Library:SafeCallback(Input.Changed, Input.Value)
	end

	if Input.Finished then
		AddSignal(Box.FocusLost, function(enter)
			if not enter then
				return
			end
			Input:SetValue(Box.Text)
		end)
	else
		AddSignal(Box:GetPropertyChangedSignal("Text"), function()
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

end,[25]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(25)
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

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
		Callback = Config.Callback or function(Value) end,
		ChangedCallback = Config.ChangedCallback or function(New) end,
	}

	local Picking = false

	local KeybindFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})

	Keybind.Frame = KeybindFrame.Frame
	Keybind.SetTitle = KeybindFrame.SetTitle
	Keybind.SetDesc = KeybindFrame.SetDesc
	Keybind.SetTitleColor = KeybindFrame.SetTitleColor
	Keybind.SetDescColor = KeybindFrame.SetDescColor
	Creator.AttachOrderMethods(Keybind, KeybindFrame.Frame)

	local KeybindDisplayLabel = New("TextLabel", {
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = Config.Default,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(0, 0, 0, 14),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local KeybindDisplayFrame = New("TextButton", {
		Size = UDim2.fromOffset(0, 30),
		Position = UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.88,
		Parent = KeybindFrame.Frame,
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "Keybind",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
		New("UIStroke", {
			Transparency = 0.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "InElementBorder",
			},
		}),
		KeybindDisplayLabel,
	})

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
				return Key == "MouseLeft" and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
					or Key == "MouseRight"
						and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
			else
				return UserInputService:IsKeyDown(Enum.KeyCode[Keybind.Value])
			end
		else
			return Keybind.Toggled
		end
	end

	function Keybind:SetValue(Key, Mode)
		Key = Key or Keybind.Key
		Mode = Mode or Keybind.Mode

		KeybindDisplayLabel.Text = Key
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
		KeybindFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Creator.AddSignal(KeybindDisplayFrame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Picking = true
			KeybindDisplayLabel.Text = "..."

			task.wait(0.2)

			local Event
			Event = UserInputService.InputBegan:Connect(function(Input)
				local Key

				if Input.UserInputType == Enum.UserInputType.Keyboard then
					if BLOCKED_KEYS[Input.KeyCode] then return end
					Key = Input.KeyCode.Name
				elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
					Key = "MouseLeft"
				elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
					Key = "MouseRight"
				end

				local EndedEvent
				EndedEvent = UserInputService.InputEnded:Connect(function(Input)
					if
						Input.KeyCode.Name == Key
						or Key == "MouseLeft" and Input.UserInputType == Enum.UserInputType.MouseButton1
						or Key == "MouseRight" and Input.UserInputType == Enum.UserInputType.MouseButton2
					then
						Picking = false

						KeybindDisplayLabel.Text = Key
						Keybind.Value = Key

						Library:SafeCallback(Keybind.ChangedCallback, Input.KeyCode or Input.UserInputType)
						Library:SafeCallback(Keybind.Changed, Input.KeyCode or Input.UserInputType)

						Event:Disconnect()
						EndedEvent:Disconnect()
					end
				end)
			end)
		end
	end)

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if not Picking and not UserInputService:GetFocusedTextBox() then
			if Keybind.Mode == "Toggle" then
				local Key = Keybind.Value

				if Key == "MouseLeft" or Key == "MouseRight" then
					if
						Key == "MouseLeft" and Input.UserInputType == Enum.UserInputType.MouseButton1
						or Key == "MouseRight" and Input.UserInputType == Enum.UserInputType.MouseButton2
					then
						Keybind.Toggled = not Keybind.Toggled
						Keybind:DoClick()
					end
				elseif Input.UserInputType == Enum.UserInputType.Keyboard then
					if Input.KeyCode.Name == Key then
						Keybind.Toggled = not Keybind.Toggled
						Keybind:DoClick()
					end
				end
			end
		end
	end)

	Library.Options[Idx] = Keybind
	return Keybind
end

return Element

end,[26]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(26)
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
	ParagraphObj.Border.Transparency = 1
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

end,[27]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(27)
local UserInputService = game:GetService("UserInputService")
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local Element = {}
Element.__index = Element
Element.__type = "Slider"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "Slider - Missing Title.")
	assert(Config.Default, "Slider - Missing default value.")
	assert(Config.Min, "Slider - Missing minimum value.")
	assert(Config.Max, "Slider - Missing maximum value.")
	assert(Config.Rounding, "Slider - Missing rounding value.")

	local SectionAccent = Creator.ResolveColor(Config.Accent or Config.AccentColor) or self.AccentColor

	local Slider = {
		Value = nil,
		Min = Config.Min,
		Max = Config.Max,
		Rounding = Config.Rounding,
		Callback = Config.Callback or function(Value) end,
		Type = "Slider",
	}

	local Dragging = false
	local HoveringTrack = false

	local IsInRow = (self.Type == "Row")
	local RailMaxWidth = IsInRow and 90 or 154

	local SliderFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false, {
		TitleColor = Config.TitleColor,
		DescriptionColor = Config.DescriptionColor,
		AccentColor = SectionAccent,
		LayoutOrder = Config.LayoutOrder,
		Index = Config.Index,
		Before = Config.Before,
		After = Config.After,
	})
	SliderFrame.LabelHolder.Size = UDim2.new(1, -(RailMaxWidth + 52), 0, 0)
	SliderFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Slider.Frame = SliderFrame.Frame
	Slider.SetTitle = SliderFrame.SetTitle
	Slider.SetDesc = SliderFrame.SetDesc
	Slider.SetTitleColor = SliderFrame.SetTitleColor
	Slider.SetDescColor = SliderFrame.SetDescColor
	Creator.AttachOrderMethods(Slider, SliderFrame.Frame)

	local SoccerBallLabel = New("ImageLabel", {
		Image = "rbxassetid://4642432897",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 8,
	})

	local SliderDot = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = SectionAccent or Color3.new(1, 1, 1),
		ZIndex = 7,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		New("UIStroke", {
			Thickness = 2,
			Transparency = 0.55,
			ThemeTag = { Color = "ContentBackground" },
		}),
		SoccerBallLabel,
	})

	Creator.AddThemeObject(SliderDot, {
		BackgroundColor3 = function(GetTheme)
			local isBrasil = (Library.Theme == "Brasil") and (SectionAccent == nil)
			SoccerBallLabel.Visible = isBrasil
			SliderDot.BackgroundTransparency = isBrasil and 1 or 0
			SliderDot.Size = isBrasil and UDim2.fromOffset(22, 22) or UDim2.fromOffset(14, 14)
			SliderDot.BackgroundColor3 = SectionAccent or GetTheme("Accent")
		end,
	})

	-- Translucent ghost hover preview:
	--   Forward hover (hover > value): translucent accent extension ahead of fill
	--   Backward hover (hover < value): darkened overlay over the segment that would be reduced!
	local SliderGhostFill = New("Frame", {
		Name = "GhostFill",
		Size = UDim2.fromScale(0, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 4,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderGhostDim = New("Frame", {
		Name = "GhostDim",
		Size = UDim2.fromScale(0, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = Color3.fromRGB(10, 10, 14),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderGhostDot = New("Frame", {
		Name = "GhostDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		ZIndex = 7,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local SliderHitbox = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, 14, 1, 24),
		Position = UDim2.fromOffset(-7, -12),
		AutoButtonColor = false,
		ZIndex = 9,
	})

	local SliderRail = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
		ZIndex = 6,
	}, {
		SliderGhostDot,
		SliderDot,
		SliderHitbox,
	})

	local SliderFill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = SectionAccent or Color3.fromRGB(255, 255, 255),
		ZIndex = 5,
		ThemeTag = not SectionAccent and {
			BackgroundColor3 = "Accent",
		} or nil,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local SliderDisplay = New("TextBox", {
		FontFace = Creator.Font(Enum.FontWeight.Bold),
		Text = "Value",
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 100, 0, 14),
		Position = UDim2.new(0, -6, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		ClearTextOnFocus = false,
		ZIndex = 5,
		ThemeTag = {
			TextColor3 = "SubText",
		},
	})

	local SliderInner = New("Frame", {
		Size = UDim2.new(1, 0, 0, 5),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundTransparency = 0,
		Parent = SliderFrame.Frame,
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		New("UISizeConstraint", {
			MaxSize = Vector2.new(RailMaxWidth, math.huge),
		}),
		SliderDisplay,
		SliderGhostFill,
		SliderFill,
		SliderGhostDim,
		SliderRail,
	})

	local function HideGhostPreview()
		HoveringTrack = false
		Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		Creator.Tween(SliderGhostDot, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
		if not Dragging and Slider.Value ~= nil then
			SliderDisplay.Text = tostring(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	local function UpdateGhostPreview(MouseX)
		if Dragging or SliderRail.AbsoluteSize.X <= 0 or Slider.Value == nil then
			return
		end
		local rawScale = math.clamp((MouseX - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
		local range = Slider.Max - Slider.Min
		if range == 0 then
			return
		end
		local hoverVal = Library:Round(Slider.Min + (range * rawScale), Slider.Rounding)
		local hoverScale = math.clamp((hoverVal - Slider.Min) / range, 0, 1)
		local curScale = math.clamp((Slider.Value - Slider.Min) / range, 0, 1)

		-- Forward preview: translucent accent extension from current value to hovered value
		if hoverScale > curScale + 0.005 then
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)

			SliderGhostFill.Position = UDim2.fromScale(curScale, 0)
			SliderGhostFill.Size = UDim2.fromScale(hoverScale - curScale, 1)
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 0.55 }, Creator.Motion.Fast)

			SliderGhostDot.Position = UDim2.new(hoverScale, 0, 0.5, 0)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 0.48 }, Creator.Motion.Fast)

			SliderDisplay.Text = tostring(hoverVal)
			SliderDisplay.TextTransparency = 0.32
		-- Backward preview: visibly darken the portion of the filled bar between hoverScale and curScale!
		elseif hoverScale < curScale - 0.005 then
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)

			SliderGhostDim.Position = UDim2.fromScale(hoverScale, 0)
			SliderGhostDim.Size = UDim2.fromScale(curScale - hoverScale, 1)
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 0.42 }, Creator.Motion.Fast)

			SliderGhostDot.Position = UDim2.new(hoverScale, 0, 0.5, 0)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 0.35 }, Creator.Motion.Fast)

			SliderDisplay.Text = tostring(hoverVal)
			SliderDisplay.TextTransparency = 0.32
		else
			Creator.Tween(SliderGhostFill, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(SliderGhostDim, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			Creator.Tween(SliderGhostDot, { BackgroundTransparency = 1 }, Creator.Motion.Fast)
			SliderDisplay.Text = tostring(Slider.Value)
			SliderDisplay.TextTransparency = 0
		end
	end

	Creator.AddSignal(SliderHitbox.MouseEnter, function()
		HoveringTrack = true
		if Library.Theme ~= "Brasil" or SectionAccent then
			Creator.Tween(SliderDot, { Size = UDim2.fromOffset(16, 16) }, Creator.Motion.Fast)
		end
	end)

	Creator.AddSignal(SliderHitbox.MouseMoved, function(x)
		HoveringTrack = true
		UpdateGhostPreview(x)
	end)

	Creator.AddSignal(SliderHitbox.MouseLeave, function()
		HideGhostPreview()
		if not Dragging and (Library.Theme ~= "Brasil" or SectionAccent) then
			Creator.Tween(SliderDot, { Size = UDim2.fromOffset(14, 14) }, Creator.Motion.Smooth)
		end
	end)

	Creator.AddSignal(SliderHitbox.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			HideGhostPreview()
			if Library.Theme ~= "Brasil" or SectionAccent then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
			if SliderRail.AbsoluteSize.X > 0 then
				local SizeScale =
					math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
				Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
			end
		end
	end)

	Creator.AddSignal(SliderDot.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			HideGhostPreview()
			if Library.Theme ~= "Brasil" or SectionAccent then
				Creator.Tween(SliderDot, { Size = UDim2.fromOffset(17, 17) }, Creator.Motion.Fast)
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			if Dragging then
				Dragging = false
				if Library.Theme ~= "Brasil" or SectionAccent then
					Creator.Tween(SliderDot, { Size = UDim2.fromOffset(HoveringTrack and 16 or 14, HoveringTrack and 16 or 14) }, Creator.Motion.Smooth)
				end
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputChanged, function(Input)
		if
			Dragging
			and (
				Input.UserInputType == Enum.UserInputType.MouseMovement
				or Input.UserInputType == Enum.UserInputType.Touch
			)
		then
			if SliderRail.AbsoluteSize.X > 0 then
				local SizeScale =
					math.clamp((Input.Position.X - SliderRail.AbsolutePosition.X) / SliderRail.AbsoluteSize.X, 0, 1)
				Slider:SetValue(Slider.Min + ((Slider.Max - Slider.Min) * SizeScale))
			end
		end
	end)

	Creator.AddSignal(SliderDisplay.FocusLost, function()
		local Number = tonumber(SliderDisplay.Text)
		if Number then
			Slider:SetValue(Number)
		else
			Slider:SetValue(Slider.Value)
		end
	end)

	function Slider:OnChanged(Func)
		Slider.Changed = Func
		Func(Slider.Value)
	end

	function Slider:SetValue(Value)
		self.Value = Library:Round(math.clamp(Value, Slider.Min, Slider.Max), Slider.Rounding)

		local percent = (Slider.Max ~= Slider.Min) and ((self.Value - Slider.Min) / (Slider.Max - Slider.Min)) or 0
		Creator.Tween(SliderDot, {
			Position = UDim2.new(percent, 0, 0.5, 0),
		}, Creator.Motion.Fast)
		Creator.Tween(SliderFill, {
			Size = UDim2.fromScale(percent, 1),
		}, Creator.Motion.Fast)
		SliderDisplay.Text = tostring(self.Value)
		SliderDisplay.TextTransparency = 0

		SoccerBallLabel.Rotation = percent * 360 * 3

		Library:SafeCallback(Slider.Callback, self.Value)
		Library:SafeCallback(Slider.Changed, self.Value)
	end

	function Slider:Destroy()
		SliderFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Slider:SetValue(Config.Default)

	Library.Options[Idx] = Slider
	return Slider
end

return Element

end,[28]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(28)
local Root = script.Parent.Parent
local Creator = require(Root.Creator)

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
		Value = Config.Default or false,
		Callback = Config.Callback or function(Value) end,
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
	ToggleFrame.LabelHolder.Size = UDim2.new(1, -72, 0, 0)
	ToggleFrame.DescLabel.Size = UDim2.new(1, 0, 0, 15)

	Toggle.Frame = ToggleFrame.Frame
	Toggle.SetTitle = ToggleFrame.SetTitle
	Toggle.SetDesc = ToggleFrame.SetDesc
	Toggle.SetTitleColor = ToggleFrame.SetTitleColor
	Toggle.SetDescColor = ToggleFrame.SetDescColor
	Creator.AttachOrderMethods(Toggle, ToggleFrame.Frame)

	local Hovering = false

	-- Crisp 16x16 thumb inside a clean, borderless 44x24 pill track (stationary pill, subtle in-place thumb plump on hover)
	local ToggleCircle = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 4, 0.5, 0),
		BackgroundColor3 = Color3.fromRGB(220, 220, 232),
		ZIndex = 5,
		ThemeTag = {
			BackgroundColor3 = "ToggleSlider",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})

	local ToggleSlider = New("Frame", {
		Size = UDim2.fromOffset(44, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Parent = ToggleFrame.Frame,
		BackgroundTransparency = 0,
		ZIndex = 4,
		ThemeTag = {
			BackgroundColor3 = "SliderRail",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
		ToggleCircle,
	})

	local function GetActiveAccent()
		return SectionAccent or Creator.GetThemeProperty("Accent")
	end

	-- Keep ToggleSlider 100% stationary; only plump the thumb in-place (anchored to its active edge) on hover!
	local function UpdateThumbVisual(UseSmooth)
		local targetW = Hovering and 19 or 16
		local targetX = Toggle.Value and (40 - targetW) or 4
		local ease = UseSmooth and Creator.Motion.Smooth or Creator.Motion.Fast

		Creator.Tween(ToggleCircle, {
			Position = UDim2.new(0, targetX, 0.5, 0),
			Size = UDim2.fromOffset(targetW, 16),
		}, ease)
	end

	Creator.AddSignal(ToggleFrame.Frame.MouseEnter, function()
		Hovering = true
		UpdateThumbVisual(false)
	end)

	Creator.AddSignal(ToggleFrame.Frame.MouseLeave, function()
		Hovering = false
		UpdateThumbVisual(true)
	end)

	function Toggle:OnChanged(Func)
		Toggle.Changed = Func
		Func(Toggle.Value)
	end

	function Toggle:SetValue(Value)
		Value = not not Value
		Toggle.Value = Value

		local activeAccent = GetActiveAccent()
		local targetBg = Toggle.Value and activeAccent or Creator.GetThemeProperty("SliderRail")
		local targetCircle = Creator.GetThemeProperty(Toggle.Value and "ToggleToggled" or "ToggleSlider")

		if SectionAccent and Toggle.Value then
			if Creator.Registry[ToggleSlider] then Creator.Registry[ToggleSlider].Properties.BackgroundColor3 = nil end
		else
			if Creator.Registry[ToggleSlider] then
				Creator.Registry[ToggleSlider].Properties.BackgroundColor3 = Toggle.Value and "Accent" or "SliderRail"
			end
		end
		if Creator.Registry[ToggleCircle] then
			Creator.Registry[ToggleCircle].Properties.BackgroundColor3 = Toggle.Value and "ToggleToggled" or "ToggleSlider"
		end

		local targetW = Hovering and 19 or 16
		local targetX = Toggle.Value and (40 - targetW) or 4
		local ease = TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		Creator.Tween(ToggleCircle, {
			Position = UDim2.new(0, targetX, 0.5, 0),
			Size = UDim2.fromOffset(targetW, 16),
			BackgroundColor3 = targetCircle,
		}, ease)
		Creator.Tween(ToggleSlider, {
			BackgroundColor3 = targetBg,
		}, ease)

		Library:SafeCallback(Toggle.Callback, Toggle.Value)
		Library:SafeCallback(Toggle.Changed, Toggle.Value)
	end

	function Toggle:Destroy()
		ToggleFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Creator.AddSignal(ToggleFrame.Frame.MouseButton1Click, function()
		Toggle:SetValue(not Toggle.Value)
	end)

	Toggle:SetValue(Toggle.Value)

	Library.Options[Idx] = Toggle
	return Toggle
end

return Element

end,[29]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(29)
local cloneref = (cloneref or clonereference or function(instance)
	return instance
end)

local RunService = cloneref(game:GetService("RunService"))
local HttpService = cloneref(game:GetService("HttpService"))

local function Get(url)
	if writefile and game.HttpGet then
		return game:HttpGet(url)
	else
		return HttpService:GetAsync(url)
	end
end

local IconModule = {
	IconsType = "lucide",

	New = nil,
	IconThemeTag = nil,

	IconURLs = {
		lucide = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua",
		solar = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/solar/dist/Icons.lua",
		craft = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/craft/dist/Icons.lua",
		geist = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/geist/dist/Icons.lua",
		sfsymbols = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/sfsymbols/dist/Icons.lua",
		gravity = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/gravity/dist/Icons.lua",
	},
	Icons = {},
}

function IconModule.GetIconPack(packName)
	if not IconModule.Icons[packName] then
		local url = IconModule.IconURLs[packName]
		if url then
			IconModule.Icons[packName] = loadstring(Get(url))()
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
		return
	end

	if not IconModule.Icons[packName] then
		IconModule.Icons[packName] = {
			Icons = {},
			Spritesheets = {},
		}
	end

	for iconName, iconValue in pairs(iconsData) do
		if type(iconValue) == "number" or (type(iconValue) == "string" and iconValue:match("^rbxassetid://")) then
			local imageId = iconValue
			if type(iconValue) == "number" then
				imageId = "rbxassetid://" .. tostring(iconValue)
			end

			IconModule.Icons[packName].Icons[iconName] = {
				Image = imageId,
				ImageRectSize = Vector2.new(0, 0),
				ImageRectPosition = Vector2.new(0, 0),
				Parts = nil,
			}
			IconModule.Icons[packName].Spritesheets[imageId] = imageId
		elseif type(iconValue) == "table" then
			if iconValue.Image and iconValue.ImageRectSize and iconValue.ImageRectPosition then
				local imageId = iconValue.Image
				if type(imageId) == "number" then
					imageId = "rbxassetid://" .. tostring(imageId)
				end

				IconModule.Icons[packName].Icons[iconName] = {
					Image = imageId,
					ImageRectSize = iconValue.ImageRectSize,
					ImageRectPosition = iconValue.ImageRectPosition,
					Parts = iconValue.Parts,
				}

				if not IconModule.Icons[packName].Spritesheets[imageId] then
					IconModule.Icons[packName].Spritesheets[imageId] = imageId
				end
			else
				warn("AddIcons: Invalid spritesheet data format for icon '" .. iconName .. "'")
			end
		else
			warn("AddIcons: Unsupported data type for icon '" .. iconName .. "': " .. type(iconValue))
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
	
	-- Support direct/raw asset paths (like rbxassetid://) immediately
	if type(Icon) == "string" and (string.find(Icon, "rbxassetid://") or string.find(Icon, "rbxasset://") or string.find(Icon, "http://") or string.find(Icon, "https://")) then
		return DefaultFormat
				and {
					Icon,
					{ ImageRectSize = Vector2.new(0, 0), ImageRectPosition = Vector2.new(0, 0) },
				}
			or Icon
	end

	local iconType, iconName = parseIconString(Icon)

	local targetType = iconType or Type or IconModule.IconsType
	local targetName = iconName

	local iconSet = IconModule.GetIconPack(targetType)

	if iconSet and iconSet.Icons and iconSet.Icons[targetName] then
		return {
			iconSet.Spritesheets[tostring(iconSet.Icons[targetName].Image)],
			iconSet.Icons[targetName],
		}
	elseif iconSet and type(iconSet[targetName]) == "string" and (string.find(iconSet[targetName], "rbxassetid://") or string.find(iconSet[targetName], "rbxasset://") or string.find(iconSet[targetName], "http://") or string.find(iconSet[targetName], "https://")) then
		return DefaultFormat
				and {
					iconSet[targetName],
					{ ImageRectSize = Vector2.new(0, 0), ImageRectPosition = Vector2.new(0, 0) },
				}
			or iconSet[targetName]
	end
	return nil
end

function IconModule.GetIcon(Icon, Type)
	return IconModule.Icon(Icon, Type, false)
end

function IconModule.Icon2(Icon, Type, DefaultFormat)
	return IconModule.Icon(Icon, Type, true)
end

function IconModule.Image(IconConfig)
	local Icon = {
		Icon = IconConfig.Icon or nil,
		Type = IconConfig.Type,
		Colors = IconConfig.Colors or { (IconModule.IconThemeTag or Color3.new(1, 1, 1)), Color3.new(1, 1, 1) },
		Size = IconConfig.Size or UDim2.new(0, 24, 0, 24),

		IconFrame = nil,
	}

	local Colors = {}

	for _, color in next, Icon.Colors do
		Colors[_] = {
			ThemeTag = typeof(color) == "string" and color,
			Color = typeof(color) == "Color3" and color,
		}
	end

	local IconLabel = Icon.Icon and IconModule.Icon2(Icon.Icon, Icon.Type) or nil
	local isrbxassetid = typeof(IconLabel) == "string" and string.find(IconLabel, "rbxassetid://")

	local ImageVal = ""
	local ImageRectSizeVal = nil
	local ImageRectOffsetVal = nil

	if IconLabel then
		if isrbxassetid then
			ImageVal = IconLabel
		else
			ImageVal = IconLabel[1] or ""
			if IconLabel[2] then
				ImageRectSizeVal = IconLabel[2].ImageRectSize
				ImageRectOffsetVal = IconLabel[2].ImageRectPosition
			end
		end
	end

	if IconModule.New then
		local New = IconModule.New

		local IconFrame = New("ImageLabel", {
			Size = Icon.Size,
			BackgroundTransparency = 1,
			ImageColor3 = Colors[1].Color or nil,
			ThemeTag = Colors[1].ThemeTag and {
				ImageColor3 = Colors[1].ThemeTag,
			},
			Image = ImageVal,
			ImageRectSize = ImageRectSizeVal,
			ImageRectOffset = ImageRectOffsetVal,
		})

		if not isrbxassetid and IconLabel and IconLabel[2] and IconLabel[2].Parts then
			for _, part in next, IconLabel[2].Parts do
				local IconPartLabel = IconModule.Icon(part, Icon.Type)
				if IconPartLabel then
					local IconPart = New("ImageLabel", {
						Size = UDim2.new(1, 0, 1, 0),
						BackgroundTransparency = 1,
						ImageColor3 = Colors[1 + _].Color or nil,
						ThemeTag = Colors[1 + _].ThemeTag and {
							ImageColor3 = Colors[1 + _].ThemeTag,
						},
						Image = IconPartLabel[1],
						ImageRectSize = IconPartLabel[2] and IconPartLabel[2].ImageRectSize or nil,
						ImageRectOffset = IconPartLabel[2] and IconPartLabel[2].ImageRectPosition or nil,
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
		IconFrame.ImageColor3 = Colors[1].Color
		IconFrame.Image = ImageVal
		if ImageRectSizeVal then IconFrame.ImageRectSize = ImageRectSizeVal end
		if ImageRectOffsetVal then IconFrame.ImageRectOffset = ImageRectOffsetVal end

		if not isrbxassetid and IconLabel and IconLabel[2] and IconLabel[2].Parts then
			for _, part in next, IconLabel[2].Parts do
				local IconPartLabel = IconModule.Icon(part, Icon.Type)
				if IconPartLabel then
					local IconPart = Instance.new("ImageLabel")
					IconPart.Size = UDim2.new(1, 0, 1, 0)
					IconPart.BackgroundTransparency = 1
					IconPart.ImageColor3 = Colors[1 + _].Color
					IconPart.Image = IconPartLabel[1]
					if IconPartLabel[2] then
						IconPart.ImageRectSize = IconPartLabel[2].ImageRectSize
						IconPart.ImageRectOffset = IconPartLabel[2].ImageRectPosition
					end
					IconPart.Parent = IconFrame
				end
			end
		end

		Icon.IconFrame = IconFrame
	end

	return Icon
end

return IconModule

end,[31]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(31)
local Flipper = {
	SingleMotor = require(script.SingleMotor),
	GroupMotor = require(script.GroupMotor),

	Instant = require(script.Instant),
	Linear = require(script.Linear),
	Spring = require(script.Spring),

	isMotor = require(script.isMotor),
}

return Flipper

end,[32]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(32)
local RunService = game:GetService("RunService")

local Signal = require(script.Parent.Signal)

local noop = function() end

local BaseMotor = {}
BaseMotor.__index = BaseMotor

function BaseMotor.new()
	return setmetatable({
		_onStep = Signal.new(),
		_onStart = Signal.new(),
		_onComplete = Signal.new(),
	}, BaseMotor)
end

function BaseMotor:onStep(handler)
	return self._onStep:connect(handler)
end

function BaseMotor:onStart(handler)
	return self._onStart:connect(handler)
end

function BaseMotor:onComplete(handler)
	return self._onComplete:connect(handler)
end

function BaseMotor:start()
	if not self._connection then
		self._connection = RunService.RenderStepped:Connect(function(deltaTime)
			self:step(deltaTime)
		end)
	end
end

function BaseMotor:stop()
	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end
end

BaseMotor.destroy = BaseMotor.stop

BaseMotor.step = noop
BaseMotor.getValue = noop
BaseMotor.setGoal = noop

function BaseMotor:__tostring()
	return "Motor"
end

return BaseMotor

end,[33]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(33)
local BaseMotor = require(script.Parent.BaseMotor)
local SingleMotor = require(script.Parent.SingleMotor)

local isMotor = require(script.Parent.isMotor)

local GroupMotor = setmetatable({}, BaseMotor)
GroupMotor.__index = GroupMotor

local function toMotor(value)
	if isMotor(value) then
		return value
	end

	local valueType = typeof(value)

	if valueType == "number" then
		return SingleMotor.new(value, false)
	elseif valueType == "table" then
		return GroupMotor.new(value, false)
	end

	error(("Unable to convert %q to motor; type %s is unsupported"):format(value, valueType), 2)
end

function GroupMotor.new(initialValues, useImplicitConnections)
	assert(initialValues, "Missing argument #1: initialValues")
	assert(typeof(initialValues) == "table", "initialValues must be a table!")
	assert(
		not initialValues.step,
		'initialValues contains disallowed property "step". Did you mean to put a table of values here?'
	)

	local self = setmetatable(BaseMotor.new(), GroupMotor)

	if useImplicitConnections ~= nil then
		self._useImplicitConnections = useImplicitConnections
	else
		self._useImplicitConnections = true
	end

	self._complete = true
	self._motors = {}

	for key, value in pairs(initialValues) do
		self._motors[key] = toMotor(value)
	end

	return self
end

function GroupMotor:step(deltaTime)
	if self._complete then
		return true
	end

	local allMotorsComplete = true

	for _, motor in pairs(self._motors) do
		local complete = motor:step(deltaTime)
		if not complete then
			-- If any of the sub-motors are incomplete, the group motor will not be complete either
			allMotorsComplete = false
		end
	end

	self._onStep:fire(self:getValue())

	if allMotorsComplete then
		if self._useImplicitConnections then
			self:stop()
		end

		self._complete = true
		self._onComplete:fire()
	end

	return allMotorsComplete
end

function GroupMotor:setGoal(goals)
	assert(not goals.step, 'goals contains disallowed property "step". Did you mean to put a table of goals here?')

	self._complete = false
	self._onStart:fire()

	for key, goal in pairs(goals) do
		local motor = assert(self._motors[key], ("Unknown motor for key %s"):format(key))
		motor:setGoal(goal)
	end

	if self._useImplicitConnections then
		self:start()
	end
end

function GroupMotor:getValue()
	local values = {}

	for key, motor in pairs(self._motors) do
		values[key] = motor:getValue()
	end

	return values
end

function GroupMotor:__tostring()
	return "Motor(Group)"
end

return GroupMotor

end,[34]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(34)
local Instant = {}
Instant.__index = Instant

function Instant.new(targetValue)
	return setmetatable({
		_targetValue = targetValue,
	}, Instant)
end

function Instant:step()
	return {
		complete = true,
		value = self._targetValue,
	}
end

return Instant

end,[35]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(35)
local function isMotor(value)
	local motorType = tostring(value):match("^Motor%((.+)%)$")

	if motorType then
		return true, motorType
	else
		return false
	end
end

return isMotor

end,[36]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(36)
local Linear = {}
Linear.__index = Linear

function Linear.new(targetValue, options)
	assert(targetValue, "Missing argument #1: targetValue")

	options = options or {}

	return setmetatable({
		_targetValue = targetValue,
		_velocity = options.velocity or 1,
	}, Linear)
end

function Linear:step(state, dt)
	local position = state.value
	local velocity = self._velocity -- Linear motion ignores the state's velocity
	local goal = self._targetValue

	local dPos = dt * velocity

	local complete = dPos >= math.abs(goal - position)
	position = position + dPos * (goal > position and 1 or -1)
	if complete then
		position = self._targetValue
		velocity = 0
	end

	return {
		complete = complete,
		value = position,
		velocity = velocity,
	}
end

return Linear

end,[37]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(37)
local Connection = {}
Connection.__index = Connection

function Connection.new(signal, handler)
	return setmetatable({
		signal = signal,
		connected = true,
		_handler = handler,
	}, Connection)
end

function Connection:disconnect()
	if self.connected then
		self.connected = false

		for index, connection in pairs(self.signal._connections) do
			if connection == self then
				table.remove(self.signal._connections, index)
				return
			end
		end
	end
end

local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({
		_connections = {},
		_threads = {},
	}, Signal)
end

function Signal:fire(...)
	for _, connection in pairs(self._connections) do
		connection._handler(...)
	end

	for _, thread in pairs(self._threads) do
		coroutine.resume(thread, ...)
	end

	self._threads = {}
end

function Signal:connect(handler)
	local connection = Connection.new(self, handler)
	table.insert(self._connections, connection)
	return connection
end

function Signal:wait()
	table.insert(self._threads, coroutine.running())
	return coroutine.yield()
end

return Signal

end,[38]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(38)
local BaseMotor = require(script.Parent.BaseMotor)

local SingleMotor = setmetatable({}, BaseMotor)
SingleMotor.__index = SingleMotor

function SingleMotor.new(initialValue, useImplicitConnections)
	assert(initialValue, "Missing argument #1: initialValue")
	assert(typeof(initialValue) == "number", "initialValue must be a number!")

	local self = setmetatable(BaseMotor.new(), SingleMotor)

	if useImplicitConnections ~= nil then
		self._useImplicitConnections = useImplicitConnections
	else
		self._useImplicitConnections = true
	end

	self._goal = nil
	self._state = {
		complete = true,
		value = initialValue,
	}

	return self
end

function SingleMotor:step(deltaTime)
	if self._state.complete then
		return true
	end

	local newState = self._goal:step(self._state, deltaTime)

	self._state = newState
	self._onStep:fire(newState.value)

	if newState.complete then
		if self._useImplicitConnections then
			self:stop()
		end

		self._onComplete:fire()
	end

	return newState.complete
end

function SingleMotor:getValue()
	return self._state.value
end

function SingleMotor:setGoal(goal)
	self._state.complete = false
	self._goal = goal

	self._onStart:fire()

	if self._useImplicitConnections then
		self:start()
	end
end

function SingleMotor:__tostring()
	return "Motor(Single)"
end

return SingleMotor

end,[39]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(39)
local VELOCITY_THRESHOLD = 0.001
local POSITION_THRESHOLD = 0.001

local EPS = 0.0001

local Spring = {}
Spring.__index = Spring

function Spring.new(targetValue, options)
	assert(targetValue, "Missing argument #1: targetValue")
	options = options or {}

	return setmetatable({
		_targetValue = targetValue,
		_frequency = options.frequency or 4,
		_dampingRatio = options.dampingRatio or 1,
	}, Spring)
end

function Spring:step(state, dt)
	-- Copyright 2018 Parker Stebbins (parker@fractality.io)
	-- github.com/Fraktality/Spring
	-- Distributed under the MIT license

	local d = self._dampingRatio
	local f = self._frequency * 2 * math.pi
	local g = self._targetValue
	local p0 = state.value
	local v0 = state.velocity or 0

	local offset = p0 - g
	local decay = math.exp(-d * f * dt)

	local p1, v1

	if d == 1 then -- Critically damped
		p1 = (offset * (1 + f * dt) + v0 * dt) * decay + g
		v1 = (v0 * (1 - f * dt) - offset * (f * f * dt)) * decay
	elseif d < 1 then -- Underdamped
		local c = math.sqrt(1 - d * d)

		local i = math.cos(f * c * dt)
		local j = math.sin(f * c * dt)

		-- Damping ratios approaching 1 can cause division by small numbers.
		-- To fix that, group terms around z=j/c and find an approximation for z.
		-- Start with the definition of z:
		--    z = sin(dt*f*c)/c
		-- Substitute a=dt*f:
		--    z = sin(a*c)/c
		-- Take the Maclaurin expansion of z with respect to c:
		--    z = a - (a^3*c^2)/6 + (a^5*c^4)/120 + O(c^6)
		--    z ≈ a - (a^3*c^2)/6 + (a^5*c^4)/120
		-- Rewrite in Horner form:
		--    z ≈ a + ((a*a)*(c*c)*(c*c)/20 - c*c)*(a*a*a)/6

		local z
		if c > EPS then
			z = j / c
		else
			local a = dt * f
			z = a + ((a * a) * (c * c) * (c * c) / 20 - c * c) * (a * a * a) / 6
		end

		-- Frequencies approaching 0 present a similar problem.
		-- We want an approximation for y as f approaches 0, where:
		--    y = sin(dt*f*c)/(f*c)
		-- Substitute b=dt*c:
		--    y = sin(b*c)/b
		-- Now reapply the process from z.

		local y
		if f * c > EPS then
			y = j / (f * c)
		else
			local b = f * c
			y = dt + ((dt * dt) * (b * b) * (b * b) / 20 - b * b) * (dt * dt * dt) / 6
		end

		p1 = (offset * (i + d * z) + v0 * y) * decay + g
		v1 = (v0 * (i - z * d) - offset * (z * f)) * decay
	else -- Overdamped
		local c = math.sqrt(d * d - 1)

		local r1 = -f * (d - c)
		local r2 = -f * (d + c)

		local co2 = (v0 - offset * r1) / (2 * f * c)
		local co1 = offset - co2

		local e1 = co1 * math.exp(r1 * dt)
		local e2 = co2 * math.exp(r2 * dt)

		p1 = e1 + e2 + g
		v1 = e1 * r1 + e2 * r2
	end

	local complete = math.abs(v1) < VELOCITY_THRESHOLD and math.abs(p1 - g) < POSITION_THRESHOLD

	return {
		complete = complete,
		value = complete and g or p1,
		velocity = v1,
	}
end

return Spring

end,[40]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(40)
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

end,[41]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(41)
return {
	Name = "Aero",
	Accent = Color3.fromRGB(0, 210, 90), -- Vibrant nature-inspired grass green

	AcrylicMain = Color3.fromRGB(225, 245, 255), -- Crystal clear sky-blue water base
	AcrylicBorder = Color3.fromRGB(180, 225, 245), -- Glossy glass reflection border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(240, 250, 255), Color3.fromRGB(205, 235, 250)), -- Sunny sky to pool-blue gradient
	AcrylicNoise = 0.97, -- Pristine glass finish

	TitleBarLine = Color3.fromRGB(180, 220, 240), -- Translucent glass line
	Tab = Color3.fromRGB(20, 50, 70),

	Element = Color3.fromRGB(255, 255, 255), -- Extremely glassy translucent card look
	ElementBorder = Color3.fromRGB(180, 220, 240),
	InElementBorder = Color3.fromRGB(215, 240, 250),
	ElementTransparency = 0.65, -- Premium high-transparency glassy overlay

	ToggleSlider = Color3.fromRGB(0, 200, 80), -- Glassy green active switch
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(180, 220, 240),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(255, 255, 255),
	DropdownBorder = Color3.fromRGB(180, 220, 240),
	DropdownOption = Color3.fromRGB(20, 50, 70),

	Keybind = Color3.fromRGB(20, 50, 70),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(240, 250, 255),
	InputIndicator = Color3.fromRGB(20, 50, 70),

	Dialog = Color3.fromRGB(230, 246, 255),
	DialogHolder = Color3.fromRGB(240, 250, 255),
	DialogHolderLine = Color3.fromRGB(215, 240, 250),
	DialogButton = Color3.fromRGB(255, 255, 255),
	DialogButtonBorder = Color3.fromRGB(180, 225, 245),
	DialogBorder = Color3.fromRGB(160, 215, 240),
	DialogInput = Color3.fromRGB(255, 255, 255),
	DialogInputLine = Color3.fromRGB(20, 50, 70),

	Text = Color3.fromRGB(20, 50, 70), -- High-readability sky-slate text
	SubText = Color3.fromRGB(75, 120, 140), -- Soft aquatic slate subtext
	Hover = Color3.fromRGB(10, 40, 60),
	HoverChange = 0.08, -- Smooth light hover transition

	SidebarBackground = Color3.fromRGB(225, 245, 255), -- Same as AcrylicMain — matches TitleBar
	ContentBackground = Color3.fromRGB(235, 248, 255), -- Slightly whiter crystal
}

end,[42]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(42)
return {
	Name = "Amethyst",
	Accent = Color3.fromRGB(180, 110, 255), -- Glowing neon royal violet

	AcrylicMain = Color3.fromRGB(18, 12, 28), -- Velvet space purple base
	AcrylicBorder = Color3.fromRGB(56, 36, 85), -- Elegant dark amethyst steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(32, 20, 50), Color3.fromRGB(14, 8, 22)), -- Smooth majestic purple gradient
	AcrylicNoise = 0.96, -- Less visible grain for cleaner frosted glass

	TitleBarLine = Color3.fromRGB(45, 30, 70),
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(30, 20, 45),
	InElementBorder = Color3.fromRGB(75, 50, 110),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(165, 150, 180),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(48, 32, 72),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(22, 14, 34),
	DropdownBorder = Color3.fromRGB(36, 24, 56),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(14, 8, 22),
	InputIndicator = Color3.fromRGB(165, 150, 180),

	Dialog = Color3.fromRGB(26, 18, 40),
	DialogHolder = Color3.fromRGB(18, 12, 28),
	DialogHolderLine = Color3.fromRGB(34, 22, 52),
	DialogButton = Color3.fromRGB(34, 22, 52),
	DialogButtonBorder = Color3.fromRGB(60, 40, 92),
	DialogBorder = Color3.fromRGB(50, 32, 76),
	DialogInput = Color3.fromRGB(22, 14, 34),
	DialogInputLine = Color3.fromRGB(165, 150, 180),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(165, 150, 180), -- Soft lavender-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(18, 12, 28), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(26, 18, 40), -- Slightly lighter velvet
}

end,[43]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(43)
return {
	Name = "Aqua",
	Accent = Color3.fromRGB(0, 220, 200), -- Bright glowing electric turquoise

	AcrylicMain = Color3.fromRGB(12, 22, 24), -- Deep sea obsidian base
	AcrylicBorder = Color3.fromRGB(32, 64, 70), -- Translucent ocean steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(20, 42, 46), Color3.fromRGB(8, 18, 20)), -- Smooth deep sea gradient
	AcrylicNoise = 0.96, -- Less visible grain for cleaner frosted glass

	TitleBarLine = Color3.fromRGB(26, 52, 58),
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(22, 45, 50),
	InElementBorder = Color3.fromRGB(40, 80, 88),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(140, 180, 185),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(30, 60, 66),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(16, 32, 36),
	DropdownBorder = Color3.fromRGB(24, 48, 54),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(10, 20, 22),
	InputIndicator = Color3.fromRGB(140, 180, 185),

	Dialog = Color3.fromRGB(18, 36, 40),
	DialogHolder = Color3.fromRGB(12, 24, 28),
	DialogHolderLine = Color3.fromRGB(22, 44, 50),
	DialogButton = Color3.fromRGB(22, 44, 50),
	DialogButtonBorder = Color3.fromRGB(38, 76, 85),
	DialogBorder = Color3.fromRGB(32, 64, 70),
	DialogInput = Color3.fromRGB(15, 30, 34),
	DialogInputLine = Color3.fromRGB(140, 180, 185),

	Text = Color3.fromRGB(255, 255, 255), -- High visibility white
	SubText = Color3.fromRGB(145, 170, 175), -- Soft seafoam silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(12, 22, 24), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(18, 36, 40), -- Slightly lighter ocean
}

end,[44]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(44)
return {
	Name = "Brasil",
	Accent = Color3.fromRGB(255, 220, 0), -- Iconic Canary Yellow

	AcrylicMain = Color3.fromRGB(8, 36, 16), -- Deep Brazilian forest obsidian base
	AcrylicBorder = Color3.fromRGB(24, 75, 38), -- Translucent rich emerald border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(15, 55, 25), Color3.fromRGB(6, 20, 40)), -- Forest-green to starry-blue gradient
	AcrylicNoise = 0.96, -- Pristine sleek frosted grain

	TitleBarLine = Color3.fromRGB(24, 75, 38), -- Translucent rich emerald divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(20, 48, 30),
	InElementBorder = Color3.fromRGB(220, 190, 40),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(255, 220, 0), -- Glowing yellow active switch
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(15, 55, 25),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(6, 26, 12),
	DropdownBorder = Color3.fromRGB(20, 48, 30),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(6, 20, 40),
	InputIndicator = Color3.fromRGB(255, 220, 0),

	Dialog = Color3.fromRGB(10, 32, 24),
	DialogHolder = Color3.fromRGB(6, 26, 12),
	DialogHolderLine = Color3.fromRGB(24, 75, 38),
	DialogButton = Color3.fromRGB(20, 48, 30),
	DialogButtonBorder = Color3.fromRGB(36, 90, 52),
	DialogBorder = Color3.fromRGB(24, 75, 38),
	DialogInput = Color3.fromRGB(8, 36, 16),
	DialogInputLine = Color3.fromRGB(255, 220, 0),

	Text = Color3.fromRGB(255, 255, 255), -- High contrast crisp white
	SubText = Color3.fromRGB(160, 185, 165), -- Soft golden forest-green subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(8, 36, 16), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(14, 52, 26), -- Slightly lighter forest
}

end,[45]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(45)
return {
	Name = "Cosmic",
	Accent = Color3.fromRGB(255, 210, 80), -- Glowing celestial starlight gold

	AcrylicMain = Color3.fromRGB(12, 10, 24), -- Deep space obsidian indigo base
	AcrylicBorder = Color3.fromRGB(85, 30, 95), -- Space-dust magenta/purple border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(36, 16, 60), Color3.fromRGB(10, 8, 20)), -- Swirling nebula purple-to-indigo
	AcrylicNoise = 0.94, -- Soft stardust celestial grain

	TitleBarLine = Color3.fromRGB(56, 24, 76), -- Starfield divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(42, 20, 64),
	InElementBorder = Color3.fromRGB(110, 40, 120),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(170, 150, 190),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(56, 24, 76),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(16, 12, 32),
	DropdownBorder = Color3.fromRGB(48, 20, 72),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(10, 8, 20),
	InputIndicator = Color3.fromRGB(170, 150, 190),

	Dialog = Color3.fromRGB(22, 16, 40),
	DialogHolder = Color3.fromRGB(14, 10, 26),
	DialogHolderLine = Color3.fromRGB(38, 22, 60),
	DialogButton = Color3.fromRGB(38, 22, 60),
	DialogButtonBorder = Color3.fromRGB(68, 32, 90),
	DialogBorder = Color3.fromRGB(58, 28, 80),
	DialogInput = Color3.fromRGB(18, 12, 32),
	DialogInputLine = Color3.fromRGB(170, 150, 190),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(170, 150, 190), -- Soft cosmic stardust purple subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(12, 10, 24), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(20, 16, 38), -- Deep space obsidian
}

end,[46]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(46)
return {
	Name = "Dark",
	Accent = Color3.fromRGB(56, 152, 255), -- Crisp modern blue with strong contrast

	AcrylicMain = Color3.fromRGB(15, 15, 19), -- Deep carbon base
	AcrylicBorder = Color3.fromRGB(58, 58, 70), -- Clean outer border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(20, 20, 25), Color3.fromRGB(14, 14, 18)),
	AcrylicNoise = 0.97,

	TitleBarLine = Color3.fromRGB(42, 42, 52), -- Crisp structural hairline
	Tab = Color3.fromRGB(238, 238, 245),

	Element = Color3.fromRGB(255, 255, 255), -- Tonal surface stepping over carbon canvas
	ElementBorder = Color3.fromRGB(68, 68, 82), -- Clearly visible card edge
	InElementBorder = Color3.fromRGB(88, 88, 104), -- Distinct inset control edge
	ElementTransparency = 0.905, -- Crisp ~42 RGB card over 20 RGB canvas

	ToggleSlider = Color3.fromRGB(220, 220, 232),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(62, 62, 76), -- Unmistakably distinct from card surface

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(26, 26, 33), -- Raised menu surface
	DropdownBorder = Color3.fromRGB(74, 74, 90),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(24, 24, 31),
	InputIndicator = Color3.fromRGB(138, 138, 156),

	Dialog = Color3.fromRGB(27, 27, 34), -- Raised modal surface
	DialogHolder = Color3.fromRGB(18, 18, 23),
	DialogHolderLine = Color3.fromRGB(46, 46, 56),
	DialogButton = Color3.fromRGB(44, 44, 54),
	DialogButtonBorder = Color3.fromRGB(74, 74, 88),
	DialogBorder = Color3.fromRGB(66, 66, 80),
	DialogInput = Color3.fromRGB(20, 20, 26),
	DialogInputLine = Color3.fromRGB(138, 138, 156),

	Text = Color3.fromRGB(246, 246, 250), -- High-clarity foreground text
	SubText = Color3.fromRGB(172, 172, 186), -- Easy-to-read secondary text
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.055,

	SidebarBackground = Color3.fromRGB(15, 15, 19), -- Matches TitleBar tone
	ContentBackground = Color3.fromRGB(20, 20, 25), -- Distinctly elevated content canvas

	SubTabBackground = Color3.fromRGB(14, 14, 18), -- Inset pill container
	SubTabActive = Color3.fromRGB(42, 42, 52), -- Clean high-contrast active pill
	SubTabBorder = Color3.fromRGB(58, 58, 70),

	Success = Color3.fromRGB(52, 211, 153), -- Emerald
	Danger = Color3.fromRGB(248, 113, 113), -- Coral red
	Warning = Color3.fromRGB(245, 184, 61), -- Amber

	SecondaryContainer = Color3.fromRGB(28, 34, 46),
	OnSecondaryContainer = Color3.fromRGB(246, 246, 250),
}

end,[47]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(47)
return {
	Name = "Darker",
	Accent = Color3.fromRGB(10, 180, 255), -- Electric glowing cyan-blue

	AcrylicMain = Color3.fromRGB(10, 10, 10), -- Extreme pitch black
	AcrylicBorder = Color3.fromRGB(32, 32, 35), -- Sleek dark steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(16, 16, 18), Color3.fromRGB(6, 6, 8)), -- Darkest vertical obsidian gradient
	AcrylicNoise = 0.97, -- Clean, minimal frosted grain

	TitleBarLine = Color3.fromRGB(28, 28, 30), -- Very subtle dark divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255),
	ElementBorder = Color3.fromRGB(38, 38, 44), -- More visible card border
	InElementBorder = Color3.fromRGB(50, 50, 58),
	ElementTransparency = 0.91, -- Frosted but visible

	ToggleSlider = Color3.fromRGB(150, 150, 160),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(40, 40, 45),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(20, 20, 22),
	DropdownBorder = Color3.fromRGB(28, 28, 30),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(12, 12, 14),
	InputIndicator = Color3.fromRGB(150, 150, 160),

	Dialog = Color3.fromRGB(18, 18, 20),
	DialogHolder = Color3.fromRGB(12, 12, 14),
	DialogHolderLine = Color3.fromRGB(24, 24, 26),
	DialogButton = Color3.fromRGB(24, 24, 26),
	DialogButtonBorder = Color3.fromRGB(40, 40, 45),
	DialogBorder = Color3.fromRGB(32, 32, 35),
	DialogInput = Color3.fromRGB(16, 16, 18),
	DialogInputLine = Color3.fromRGB(150, 150, 160),

	Text = Color3.fromRGB(255, 255, 255), -- High contrast bright white
	SubText = Color3.fromRGB(130, 130, 140), -- Dimmed slate subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03, -- Smooth micro-animation hover effect

	SidebarBackground = Color3.fromRGB(10, 10, 10), -- Same as AcrylicMain â€” matches TitleBar tone
	ContentBackground = Color3.fromRGB(18, 18, 22), -- Distinctly lighter than sidebar

	SecondaryContainer = Color3.fromRGB(18, 22, 32), -- Deepest dark blue for selected tab
	OnSecondaryContainer = Color3.fromRGB(255, 255, 255),
}

end,[48]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(48)
return {
	Name = "Dracula",
	Accent = Color3.fromRGB(189, 147, 249), -- Luminous Dracula purple (#bd93f9)

	AcrylicMain = Color3.fromRGB(40, 42, 54), -- Soft deep vampire violet base (#282a36)
	AcrylicBorder = Color3.fromRGB(98, 114, 164), -- Comment blue-slate border (#6272a4)
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(40, 42, 54), Color3.fromRGB(24, 25, 33)), -- Deep vampire gradient
	AcrylicNoise = 0.96, -- Clean frosted velvet grain

	TitleBarLine = Color3.fromRGB(68, 71, 90), -- Selection grey divider (#44475a)
	Tab = Color3.fromRGB(248, 248, 242), -- Dracula white (#f8f8f2)

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(68, 71, 90),
	InElementBorder = Color3.fromRGB(98, 114, 164),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(255, 121, 198), -- Luminous Dracula pink (#ff79c6)
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(68, 71, 90),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(30, 31, 41),
	DropdownBorder = Color3.fromRGB(68, 71, 90),
	DropdownOption = Color3.fromRGB(248, 248, 242),

	Keybind = Color3.fromRGB(248, 248, 242),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(30, 31, 41),
	InputIndicator = Color3.fromRGB(255, 121, 198),

	Dialog = Color3.fromRGB(40, 42, 54),
	DialogHolder = Color3.fromRGB(30, 31, 41),
	DialogHolderLine = Color3.fromRGB(68, 71, 90),
	DialogButton = Color3.fromRGB(68, 71, 90),
	DialogButtonBorder = Color3.fromRGB(98, 114, 164),
	DialogBorder = Color3.fromRGB(68, 71, 90),
	DialogInput = Color3.fromRGB(30, 31, 41),
	DialogInputLine = Color3.fromRGB(255, 121, 198),

	Text = Color3.fromRGB(248, 248, 242), -- High visibility Dracula white (#f8f8f2)
	SubText = Color3.fromRGB(162, 174, 212), -- Soft slate-violet subtext (#a2aed4)
	Hover = Color3.fromRGB(248, 248, 242),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(40, 42, 54), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(48, 50, 65), -- Slightly lighter
}

end,[49]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(49)
return {
	Name = "Emerald",
	Accent = Color3.fromRGB(0, 220, 110), -- Glowing mint/emerald green

	AcrylicMain = Color3.fromRGB(10, 22, 15), -- Deep pine forest charcoal base
	AcrylicBorder = Color3.fromRGB(30, 65, 45), -- Translucent jade steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(20, 45, 30), Color3.fromRGB(8, 16, 12)), -- Pine-to-spruce gradient
	AcrylicNoise = 0.96, -- Clean sleek frosted grain

	TitleBarLine = Color3.fromRGB(24, 50, 34), -- Soft forest divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(20, 40, 28),
	InElementBorder = Color3.fromRGB(50, 100, 70),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(145, 175, 155),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(30, 60, 42),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(12, 26, 18),
	DropdownBorder = Color3.fromRGB(25, 52, 36),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(8, 16, 12),
	InputIndicator = Color3.fromRGB(145, 175, 155),

	Dialog = Color3.fromRGB(18, 38, 26),
	DialogHolder = Color3.fromRGB(12, 26, 18),
	DialogHolderLine = Color3.fromRGB(24, 50, 34),
	DialogButton = Color3.fromRGB(24, 50, 34),
	DialogButtonBorder = Color3.fromRGB(42, 90, 60),
	DialogBorder = Color3.fromRGB(34, 72, 48),
	DialogInput = Color3.fromRGB(14, 30, 20),
	DialogInputLine = Color3.fromRGB(145, 175, 155),

	Text = Color3.fromRGB(255, 255, 255), -- High contrast crisp white
	SubText = Color3.fromRGB(145, 175, 155), -- Soft mint-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(10, 22, 15), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(18, 38, 26), -- Deep forest dark
}

end,[50]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(50)
return {
	Name = "Glacier",
	Accent = Color3.fromRGB(140, 207, 255), -- Perfectus Glacier sky blue (#8ccfff)

	AcrylicMain = Color3.fromRGB(12, 12, 14),
	AcrylicBorder = Color3.fromRGB(54, 54, 62),
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(16, 16, 19), Color3.fromRGB(11, 11, 13)),
	AcrylicNoise = 0.98,

	TitleBarLine = Color3.fromRGB(38, 38, 45),
	Tab = Color3.fromRGB(244, 244, 248),

	Element = Color3.fromRGB(255, 255, 255),
	ElementBorder = Color3.fromRGB(58, 58, 68),
	InElementBorder = Color3.fromRGB(76, 76, 88),
	ElementTransparency = 0.91,

	ToggleSlider = Color3.fromRGB(210, 210, 222),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(58, 58, 68),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(24, 24, 28),
	DropdownBorder = Color3.fromRGB(62, 62, 72),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(20, 20, 25),
	InputIndicator = Color3.fromRGB(140, 207, 255),

	Dialog = Color3.fromRGB(24, 24, 28),
	DialogHolder = Color3.fromRGB(16, 16, 19),
	DialogHolderLine = Color3.fromRGB(40, 40, 48),
	DialogButton = Color3.fromRGB(38, 38, 44),
	DialogButtonBorder = Color3.fromRGB(64, 64, 74),
	DialogBorder = Color3.fromRGB(56, 56, 66),
	DialogInput = Color3.fromRGB(17, 17, 21),
	DialogInputLine = Color3.fromRGB(140, 207, 255),

	Text = Color3.fromRGB(244, 244, 248),
	SubText = Color3.fromRGB(168, 168, 178),
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.05,

	SidebarBackground = Color3.fromRGB(12, 12, 15),
	ContentBackground = Color3.fromRGB(18, 18, 22),

	SubTabBackground = Color3.fromRGB(12, 12, 15),
	SubTabActive = Color3.fromRGB(38, 38, 46),
	SubTabBorder = Color3.fromRGB(50, 50, 60),

	Success = Color3.fromRGB(52, 211, 153),
	Danger = Color3.fromRGB(248, 113, 113),
	Warning = Color3.fromRGB(245, 184, 61),

	SecondaryContainer = Color3.fromRGB(24, 34, 46),
	OnSecondaryContainer = Color3.fromRGB(244, 244, 248),
}

end,[51]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(51)
return {
	Name = "Light",
	Accent = Color3.fromRGB(0, 103, 192),

	AcrylicMain = Color3.fromRGB(200, 200, 200),
	AcrylicBorder = Color3.fromRGB(120, 120, 120),
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255)),
	AcrylicNoise = 0.96,

	TitleBarLine = Color3.fromRGB(160, 160, 160),
	Tab = Color3.fromRGB(90, 90, 90),

	Element = Color3.fromRGB(255, 255, 255),
	ElementBorder = Color3.fromRGB(180, 180, 180),
	InElementBorder = Color3.fromRGB(150, 150, 150),
	ElementTransparency = 0.65,

	ToggleSlider = Color3.fromRGB(70, 70, 80),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(204, 204, 214),

	DropdownFrame = Color3.fromRGB(200, 200, 200),
	DropdownHolder = Color3.fromRGB(240, 240, 240),
	DropdownBorder = Color3.fromRGB(200, 200, 200),
	DropdownOption = Color3.fromRGB(150, 150, 150),

	Keybind = Color3.fromRGB(120, 120, 120),

	Input = Color3.fromRGB(200, 200, 200),
	InputFocused = Color3.fromRGB(100, 100, 100),
	InputIndicator = Color3.fromRGB(80, 80, 80),

	Dialog = Color3.fromRGB(255, 255, 255),
	DialogHolder = Color3.fromRGB(240, 240, 240),
	DialogHolderLine = Color3.fromRGB(228, 228, 228),
	DialogButton = Color3.fromRGB(255, 255, 255),
	DialogButtonBorder = Color3.fromRGB(190, 190, 190),
	DialogBorder = Color3.fromRGB(140, 140, 140),
	DialogInput = Color3.fromRGB(250, 250, 250),
	DialogInputLine = Color3.fromRGB(160, 160, 160),

	Text = Color3.fromRGB(0, 0, 0),
	SubText = Color3.fromRGB(40, 40, 40),
	Hover = Color3.fromRGB(50, 50, 50),
	HoverChange = 0.16,

	SidebarBackground = Color3.fromRGB(218, 218, 224),
	ContentBackground = Color3.fromRGB(238, 238, 242),

	SubTabBackground = Color3.fromRGB(214, 214, 222),
	SubTabActive = Color3.fromRGB(255, 255, 255),
	SubTabBorder = Color3.fromRGB(185, 185, 195),
}

end,[52]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(52)
return {
	Name = "MidnightGold",
	Accent = Color3.fromRGB(255, 180, 0), -- Honey amber gold

	AcrylicMain = Color3.fromRGB(14, 14, 16), -- Deep charcoal obsidian base
	AcrylicBorder = Color3.fromRGB(60, 55, 45), -- Warm bronze/amber steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(24, 22, 18), Color3.fromRGB(10, 10, 11)), -- Dark bronze-to-black gradient
	AcrylicNoise = 0.96, -- Clean sleek frosted grain

	TitleBarLine = Color3.fromRGB(42, 38, 32), -- Soft bronze divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(32, 30, 26),
	InElementBorder = Color3.fromRGB(75, 68, 55),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(160, 150, 135),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(48, 44, 38),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(20, 20, 22),
	DropdownBorder = Color3.fromRGB(42, 38, 32),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(10, 10, 11),
	InputIndicator = Color3.fromRGB(160, 150, 135),

	Dialog = Color3.fromRGB(24, 22, 20),
	DialogHolder = Color3.fromRGB(16, 16, 18),
	DialogHolderLine = Color3.fromRGB(32, 30, 28),
	DialogButton = Color3.fromRGB(32, 30, 28),
	DialogButtonBorder = Color3.fromRGB(56, 52, 45),
	DialogBorder = Color3.fromRGB(48, 44, 38),
	DialogInput = Color3.fromRGB(18, 18, 20),
	DialogInputLine = Color3.fromRGB(160, 150, 135),

	Text = Color3.fromRGB(255, 255, 255), -- High contrast crisp white
	SubText = Color3.fromRGB(160, 150, 135), -- Soft golden bronze-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(14, 14, 16), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(22, 20, 18), -- Slightly lighter charcoal
}

end,[53]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(53)
return {
	Name = "Nord",
	Accent = Color3.fromRGB(136, 192, 208), -- Frost ice blue (nord8)

	AcrylicMain = Color3.fromRGB(46, 52, 64), -- polar night dark slate base (nord0)
	AcrylicBorder = Color3.fromRGB(76, 86, 106), -- cool grey border (nord3)
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(46, 52, 64), Color3.fromRGB(36, 41, 51)), -- Polar night gradient
	AcrylicNoise = 0.96, -- Clean arctic frosted grain

	TitleBarLine = Color3.fromRGB(59, 66, 82), -- nord1 divider
	Tab = Color3.fromRGB(236, 239, 244), -- snow storm white (nord6)

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(59, 66, 82),
	InElementBorder = Color3.fromRGB(76, 86, 106),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(129, 161, 193), -- nord9 frost blue
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(59, 66, 82),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(46, 52, 64),
	DropdownBorder = Color3.fromRGB(59, 66, 82),
	DropdownOption = Color3.fromRGB(236, 239, 244),

	Keybind = Color3.fromRGB(236, 239, 244),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(40, 44, 52),
	InputIndicator = Color3.fromRGB(129, 161, 193),

	Dialog = Color3.fromRGB(46, 52, 64),
	DialogHolder = Color3.fromRGB(36, 41, 51),
	DialogHolderLine = Color3.fromRGB(59, 66, 82),
	DialogButton = Color3.fromRGB(59, 66, 82),
	DialogButtonBorder = Color3.fromRGB(76, 86, 106),
	DialogBorder = Color3.fromRGB(59, 66, 82),
	DialogInput = Color3.fromRGB(40, 44, 52),
	DialogInputLine = Color3.fromRGB(129, 161, 193),

	Text = Color3.fromRGB(236, 239, 244), -- Crisp snow storm white (nord6)
	SubText = Color3.fromRGB(163, 172, 188), -- Dimmed cool grey-silver subtext
	Hover = Color3.fromRGB(236, 239, 244),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(46, 52, 64), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(54, 60, 74), -- Slightly lighter polar night
}

end,[54]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(54)
return {
	Name = "Rose",
	Accent = Color3.fromRGB(255, 65, 110), -- Glowing neon rose/pink

	AcrylicMain = Color3.fromRGB(24, 14, 18), -- Luxurious dark burgundy charcoal base
	AcrylicBorder = Color3.fromRGB(80, 36, 54), -- Dark rose gold / ruby steel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(45, 20, 32), Color3.fromRGB(18, 8, 12)), -- Elegant deep burgundy gradient
	AcrylicNoise = 0.96, -- Less visible grain for cleaner frosted glass

	TitleBarLine = Color3.fromRGB(60, 28, 42),
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(42, 20, 28),
	InElementBorder = Color3.fromRGB(105, 48, 72),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(180, 150, 160),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(68, 30, 46),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(30, 12, 20),
	DropdownBorder = Color3.fromRGB(50, 22, 34),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(18, 8, 12),
	InputIndicator = Color3.fromRGB(180, 150, 160),

	Dialog = Color3.fromRGB(36, 18, 26),
	DialogHolder = Color3.fromRGB(24, 12, 18),
	DialogHolderLine = Color3.fromRGB(48, 24, 34),
	DialogButton = Color3.fromRGB(48, 24, 34),
	DialogButtonBorder = Color3.fromRGB(88, 42, 62),
	DialogBorder = Color3.fromRGB(72, 34, 50),
	DialogInput = Color3.fromRGB(30, 14, 22),
	DialogInputLine = Color3.fromRGB(180, 150, 160),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(180, 150, 160), -- Soft rose-silver subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(24, 14, 18), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(34, 18, 26), -- Dark burgundy charcoal
}

end,[55]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(55)
return {
	Name = "Sakura",
	Accent = Color3.fromRGB(220, 80, 120), -- Rich blossom rose

	AcrylicMain = Color3.fromRGB(255, 232, 238), -- Soft cherry blossom pink base
	AcrylicBorder = Color3.fromRGB(235, 195, 205), -- Rose-gold pastel border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(255, 245, 248), Color3.fromRGB(255, 222, 230)), -- Soft pink-to-white gradient
	AcrylicNoise = 0.96, -- Soft aesthetic frosted grain

	TitleBarLine = Color3.fromRGB(230, 180, 190), -- Rose pastel divider
	Tab = Color3.fromRGB(120, 70, 85),

	Element = Color3.fromRGB(255, 255, 255), -- Pure white highlighted cards
	ElementBorder = Color3.fromRGB(235, 205, 212),
	InElementBorder = Color3.fromRGB(245, 220, 225),
	ElementTransparency = 0.65, -- Beautiful frosted transparency

	ToggleSlider = Color3.fromRGB(120, 70, 85),
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(235, 195, 205),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(255, 248, 250),
	DropdownBorder = Color3.fromRGB(235, 195, 205),
	DropdownOption = Color3.fromRGB(120, 70, 85),

	Keybind = Color3.fromRGB(120, 70, 85),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(255, 240, 244),
	InputIndicator = Color3.fromRGB(120, 70, 85),

	Dialog = Color3.fromRGB(255, 238, 243),
	DialogHolder = Color3.fromRGB(255, 248, 250),
	DialogHolderLine = Color3.fromRGB(245, 220, 228),
	DialogButton = Color3.fromRGB(255, 255, 255),
	DialogButtonBorder = Color3.fromRGB(235, 195, 205),
	DialogBorder = Color3.fromRGB(220, 175, 185),
	DialogInput = Color3.fromRGB(255, 252, 253),
	DialogInputLine = Color3.fromRGB(120, 70, 85),

	Text = Color3.fromRGB(80, 50, 60), -- Warm dark burgundy charcoal for soft high contrast
	SubText = Color3.fromRGB(150, 115, 125), -- Soft rose-silver subtext
	Hover = Color3.fromRGB(100, 60, 72),
	HoverChange = 0.08, -- Vibrant clean hover feedback

	SidebarBackground = Color3.fromRGB(255, 232, 238), -- Same as AcrylicMain — matches TitleBar
	ContentBackground = Color3.fromRGB(255, 242, 246), -- Soft blossom pink content
}

end,[56]=function()local maui,script,require,getfenv,setfenv=ImportGlobals(56)
return {
	Name = "Synthwave",
	Accent = Color3.fromRGB(255, 0, 127), -- Radiant hot neon magenta/pink

	AcrylicMain = Color3.fromRGB(15, 10, 25), -- Deep retrowave outrun violet
	AcrylicBorder = Color3.fromRGB(0, 240, 255), -- Glowing neon cyan/blue border
	AcrylicGradient = ColorSequence.new(Color3.fromRGB(32, 12, 54), Color3.fromRGB(12, 6, 20)), -- Retro violet-to-indigo gradient
	AcrylicNoise = 0.95, -- Soft retro frosted grain

	TitleBarLine = Color3.fromRGB(80, 20, 120), -- Retro purple divider
	Tab = Color3.fromRGB(255, 255, 255),

	Element = Color3.fromRGB(255, 255, 255), -- Clean translucent highlighted cards
	ElementBorder = Color3.fromRGB(50, 15, 90),
	InElementBorder = Color3.fromRGB(120, 0, 180),
	ElementTransparency = 0.91, -- Frosted high-transparency overlay

	ToggleSlider = Color3.fromRGB(0, 240, 255), -- Neon cyan active elements
	ToggleToggled = Color3.fromRGB(255, 255, 255),

	SliderRail = Color3.fromRGB(60, 20, 100),

	DropdownFrame = Color3.fromRGB(255, 255, 255),
	DropdownHolder = Color3.fromRGB(18, 12, 32),
	DropdownBorder = Color3.fromRGB(60, 20, 110),
	DropdownOption = Color3.fromRGB(255, 255, 255),

	Keybind = Color3.fromRGB(255, 255, 255),

	Input = Color3.fromRGB(255, 255, 255),
	InputFocused = Color3.fromRGB(12, 6, 20),
	InputIndicator = Color3.fromRGB(0, 240, 255),

	Dialog = Color3.fromRGB(24, 16, 40),
	DialogHolder = Color3.fromRGB(15, 10, 25),
	DialogHolderLine = Color3.fromRGB(40, 15, 70),
	DialogButton = Color3.fromRGB(40, 15, 70),
	DialogButtonBorder = Color3.fromRGB(80, 20, 130),
	DialogBorder = Color3.fromRGB(0, 240, 255),
	DialogInput = Color3.fromRGB(18, 12, 32),
	DialogInputLine = Color3.fromRGB(0, 240, 255),

	Text = Color3.fromRGB(255, 255, 255), -- Crisp high-visibility white
	SubText = Color3.fromRGB(100, 220, 255), -- Radiant electric cyan subtext
	Hover = Color3.fromRGB(255, 255, 255),
	HoverChange = 0.03,

	SidebarBackground = Color3.fromRGB(15, 10, 25), -- Same as AcrylicMain â€” matches TitleBar
	ContentBackground = Color3.fromRGB(22, 14, 38), -- Deep retrowave purple
}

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
