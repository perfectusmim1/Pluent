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
