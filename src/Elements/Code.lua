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
