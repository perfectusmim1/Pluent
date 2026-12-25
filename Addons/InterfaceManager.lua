local HttpService = game:GetService("HttpService")

local InterfaceManager = {}
do
	InterfaceManager.Folder = "FluentSettings"
	InterfaceManager.Settings = {
		Theme = "Baseplate",
		Accent = "Theme",
		Scale = 100,
		Acrylic = false,
		Transparency = false,
		ReducedMotion = false,
		MenuKeybind = "LeftControl",
	}

	local function hasFs()
		return type(isfolder) == "function"
			and type(makefolder) == "function"
			and type(isfile) == "function"
			and type(readfile) == "function"
			and type(writefile) == "function"
	end

	function InterfaceManager:SetFolder(folder)
		self.Folder = folder
		self:BuildFolderTree()
	end

	function InterfaceManager:SetLibrary(library)
		self.Library = library
	end

	function InterfaceManager:BuildFolderTree()
		if not hasFs() then
			return
		end
		local paths = {}

		local parts = self.Folder:split("/")
		for idx = 1, #parts do
			paths[#paths + 1] = table.concat(parts, "/", 1, idx)
		end

		table.insert(paths, self.Folder)
		table.insert(paths, self.Folder .. "/settings")

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				pcall(makefolder, str)
			end
		end
	end

	function InterfaceManager:SaveSettings()
		if not hasFs() then
			return
		end
		pcall(writefile, self.Folder .. "/options.json", HttpService:JSONEncode(InterfaceManager.Settings))
	end

	function InterfaceManager:LoadSettings()
		if not hasFs() then
			return
		end
		local path = self.Folder .. "/options.json"
		if isfile(path) then
			local okRead, data = pcall(readfile, path)
			if okRead and type(data) == "string" then
				local success, decoded = pcall(HttpService.JSONDecode, HttpService, data)
				if success and type(decoded) == "table" then
					for i, v in next, decoded do
						InterfaceManager.Settings[i] = v
					end
				end
			end
		end

		local BLOCKED_BINDS = { F13 = true, F14 = true, F15 = true }
		if BLOCKED_BINDS[InterfaceManager.Settings.MenuKeybind] then
			InterfaceManager.Settings.MenuKeybind = "LeftControl"
			InterfaceManager:SaveSettings()
		end
	end

	function InterfaceManager:BuildInterfaceSection(tab)
		assert(self.Library, "Must set InterfaceManager.Library")
		local Library = self.Library
		local Settings = InterfaceManager.Settings

		InterfaceManager:LoadSettings()

		-- If saved theme isn't in Library.Themes, fall back gracefully
		if Library.Themes and not table.find(Library.Themes, Settings.Theme) then
			Settings.Theme = Library.Theme or Library.Themes[1] or "Baseplate"
		end

		local section = tab:AddSection("Interface")

		local InterfaceTheme = section:AddDropdown("InterfaceTheme", {
			Title = "Theme",
			Description = "Switches surface palette with live spring blending.",
			Values = Library.Themes,
			Search = #Library.Themes > 8,
			Default = Settings.Theme,
			Callback = function(Value)
				Library:SetTheme(Value)
				Settings.Theme = Value
				InterfaceManager:SaveSettings()
			end,
		})
		InterfaceTheme:SetValue(Settings.Theme)

		if Library.Accents and Library.SetAccent then
			local accentList = Library.Accents
			local accentDefault = Settings.Accent or "Theme"
			if not table.find(accentList, accentDefault) then
				accentDefault = "Theme"
			end
			local InterfaceAccent = section:AddDropdown("InterfaceAccent", {
				Title = "Accent",
				Description = "Overrides highlight color without altering surface contrast.",
				Values = accentList,
				Default = accentDefault,
				Callback = function(Value)
					Library:SetAccent(Value)
					Settings.Accent = Value
					InterfaceManager:SaveSettings()
				end,
			})
			InterfaceAccent:SetValue(accentDefault)
		end

		if Library.SetScale then
			local scalePct = math.clamp(tonumber(Settings.Scale) or 100, 75, 130)
			section:AddSlider("InterfaceScale", {
				Title = "UI Scale",
				Description = "Global interface scale percentage.",
				Default = scalePct,
				Min = 75,
				Max = 130,
				Rounding = 0,
				Suffix = "%",
				Callback = function(Value)
					Library:SetScale(Value / 100)
					Settings.Scale = Value
					InterfaceManager:SaveSettings()
				end,
			})
		end

		if Library.UseAcrylic then
			section:AddToggle("AcrylicToggle", {
				Title = "Acrylic",
				Description = "The blurred background requires graphic quality 8+",
				Default = Settings.Acrylic,
				Callback = function(Value)
					Library:ToggleAcrylic(Value)
					Settings.Acrylic = Value
					InterfaceManager:SaveSettings()
				end,
			})
		end

		section:AddToggle("TransparentToggle", {
			Title = "Transparency",
			Description = "Adds subtle translucency to the outer shell.",
			Default = Settings.Transparency,
			Callback = function(Value)
				Library:ToggleTransparency(Value)
				Settings.Transparency = Value
				InterfaceManager:SaveSettings()
			end,
		})

		section:AddToggle("ReducedMotionToggle", {
			Title = "Reduced Motion",
			Description = "Snaps transitions immediately with zero spring motion.",
			Default = Settings.ReducedMotion or false,
			Callback = function(Value)
				if Library.SetReducedMotion then
					Library:SetReducedMotion(Value)
				else
					Library.ReducedMotion = Value
				end
				Settings.ReducedMotion = Value
				InterfaceManager:SaveSettings()
			end,
		})

		local MenuKeybind = section:AddKeybind("MenuKeybind", {
			Title = "Minimize Bind",
			Default = Settings.MenuKeybind,
		})
		MenuKeybind:OnChanged(function()
			Settings.MenuKeybind = MenuKeybind.Value
			InterfaceManager:SaveSettings()
		end)
		Library.MinimizeKeybind = MenuKeybind
	end
end

return InterfaceManager
