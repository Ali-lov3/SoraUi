pcall(function()
	Lucide = loadstring(game:HttpGet("https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/icons.lua"))()
end)

local function ResolveIcon(Icon)
	if type(Icon) == "number" then return "rbxassetid://" .. Icon end
	if type(Icon) == "string" then
		if string.match(Icon, "^rbxassetid://") then return Icon end
		if string.match(Icon, "^%d+$") then return "rbxassetid://" .. Icon end
		local Aliases = {house = "home", home = "house"}
		local Lower = string.lower(Icon)
		for _, Name in ipairs({Lower, Aliases[Lower] or Lower}) do
			if type(Lucide) == "function" then
				local ok, Data = pcall(Lucide, Name)
				if ok and type(Data) == "table" then
					local Id = Data.id or Data.Id or Data[1]
					local Size = Data.imageRectSize or Data.ImageRectSize or Data[2]
					local Offset = Data.imageRectOffset or Data.imageRectPosition or Data.ImageRectOffset or Data[3]
					if Id then return "rbxassetid://" .. tostring(Id), Offset, Size end
				end
			elseif type(Lucide) == "table" then
				for _, Set in { Lucide["48px"], Lucide["256px"], Lucide } do
					if type(Set) == "table" then
						local Data = Set[Name]
						if type(Data) == "table" and Data[1] then
							return "rbxassetid://" .. tostring(Data[1]), Data[3], Data[2]
						end
					end
				end
			end
		end
	end
	return "rbxassetid://0"
end

local function ToVector2(Value)
	if typeof(Value) == "Vector2" then return Value end
	if type(Value) == "table" then return Vector2.new(Value[1] or Value.X or 0, Value[2] or Value.Y or 0) end
	return Vector2.new(0, 0)
end

local function ApplyIcon(Object, Icon)
	if not Icon then return end
	local Image, Offset, Size = ResolveIcon(Icon)
	Object.Image = Image
	if Offset then Object.ImageRectOffset = ToVector2(Offset) end
	if Size then Object.ImageRectSize = ToVector2(Size) end
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Theme = {
	Background = Color3.fromRGB(14, 14, 14),
	Sidebar = Color3.fromRGB(18, 18, 18),
	Element = Color3.fromRGB(24, 24, 24),
	ElementHover = Color3.fromRGB(32, 32, 32),
	Stroke = Color3.fromRGB(42, 42, 42),
	Off = Color3.fromRGB(58, 58, 58),
	Text = Color3.fromRGB(235, 235, 235),
	SubText = Color3.fromRGB(138, 138, 138),
	Accent = Color3.fromRGB(236, 236, 236),
}

local LogoImage = "rbxassetid://77434646025119"

local Sora = {}
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab

local SoundOwner = nil

local function create(class, props, children)
	local instance = Instance.new(class)
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if class == "TextButton" and SoundOwner then
		local owner = SoundOwner
		instance.MouseButton1Click:Connect(function()
			if not instance:GetAttribute("NoSound") then
				owner:PlaySound("click")
			end
		end)
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(radius)
	return create("UICorner", {CornerRadius = UDim.new(0, radius)})
end

local function stroke(color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(top, right, bottom, left)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
	})
end

local function gradient(from, to, rotation)
	return create("UIGradient", {
		Color = ColorSequence.new(from, to),
		Rotation = rotation or 90,
	})
end

local function softGradient()
	return gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(212, 212, 212), 90)
end

local GlowImage = "rbxassetid://5554236805"

local function glow(parent, color, spread, transparency, zindex, sliceScale)
	return create("ImageLabel", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, spread * 2, 1, spread * 2),
		BackgroundTransparency = 1,
		Image = GlowImage,
		ImageColor3 = color,
		ImageTransparency = transparency,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(23, 23, 277, 277),
		SliceScale = sliceScale or 1,
		ZIndex = zindex or 1,
		Parent = parent,
	})
end

local function tween(instance, props, duration, style)
	local info = TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local animation = TweenService:Create(instance, info, props)
	animation:Play()
	return animation
end

local function bindHover(frame)
	local border = frame:FindFirstChildOfClass("UIStroke")
	frame.MouseEnter:Connect(function()
		tween(frame, {BackgroundColor3 = Theme.ElementHover}, 0.12)
		if border then
			tween(border, {Color = Theme.Stroke:Lerp(Theme.Accent, 0.5)}, 0.12)
		end
	end)
	frame.MouseLeave:Connect(function()
		tween(frame, {BackgroundColor3 = Theme.Element}, 0.12)
		if border then
			tween(border, {Color = Theme.Stroke}, 0.12)
		end
	end)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local KeyNames = {
	LeftControl = "LCtrl",
	RightControl = "RCtrl",
	LeftShift = "LShift",
	RightShift = "RShift",
	LeftAlt = "LAlt",
	RightAlt = "RAlt",
	Return = "Enter",
	CapsLock = "Caps",
	Backquote = "`",
	Minus = "-",
	Equals = "=",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9",
}

local MouseNames = {
	[Enum.UserInputType.MouseButton2] = "MB2",
	[Enum.UserInputType.MouseButton3] = "MB3",
}

local function keyLabel(key)
	if not key then
		return "None"
	end
	if key.EnumType == Enum.KeyCode then
		return KeyNames[key.Name] or key.Name
	end
	return MouseNames[key] or key.Name
end

local function matchesKey(key, input)
	if not key then
		return false
	end
	if key.EnumType == Enum.KeyCode then
		return input.KeyCode == key
	end
	return input.UserInputType == key
end

local function getParent(name)
	local parent
	local ok, result = pcall(function()
		return gethui and gethui()
	end)
	if ok and result then
		parent = result
	else
		local accessible = pcall(function()
			return CoreGui.Name
		end)
		parent = accessible and CoreGui or Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	local existing = parent:FindFirstChild(name or "Sora")
	if existing then
		existing:Destroy()
	end
	return parent
end

local LoadingSteps = {"Initializing", "Loading assets", "Building interface", "Finalizing"}

function Sora:CreateLoadingScreen(options)
	options = options or {}
	local accent = options.Accent or Theme.Accent
	local loader = {}
	local closing = false
	local destroyed = false
	local connections = {}

	local gui = create("ScreenGui", {
		Name = "SoraLoading",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 1000,
		Parent = getParent("SoraLoading"),
	})

	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)

	local root = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = options.Background or Theme.Background,
		BackgroundTransparency = options.BackgroundTransparency or 0.05,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Active = true,
		Parent = gui,
	})

	local content = create("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = root,
	}, {
		create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})

	local holder = create("Frame", {
		Name = "LogoHolder",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(96, 96),
		BackgroundTransparency = 1,
		Parent = content,
	})

	glow(holder, accent, 18, 0.88, 1, 1)

	create("Frame", {
		Name = "RingBase",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = holder,
	}, {corner(48), stroke(Theme.Stroke, 2)})

	local ring = create("Frame", {
		Name = "Ring",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = holder,
	}, {corner(48)})

	local ringStroke = create("UIStroke", {
		Color = accent,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = ring,
	})

	local ringGradient = create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = ringStroke,
	})

	local logo = create("ImageLabel", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		BackgroundTransparency = 1,
		Image = LogoImage,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 4,
		Parent = holder,
	})

	if options.Logo then
		ApplyIcon(logo, options.Logo)
	end

	local pulse = TweenService:Create(
		logo,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ImageTransparency = 0.45}
	)
	pulse:Play()

	table.insert(connections, RunService.RenderStepped:Connect(function()
		ringGradient.Rotation = (os.clock() * 260) % 360
	end))

	create("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = options.Title or "Sora",
		TextColor3 = Theme.Text,
		TextSize = 20,
		Parent = content,
	})

	if options.Subtitle then
		create("TextLabel", {
			Name = "Subtitle",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = options.Subtitle,
			TextColor3 = Theme.SubText,
			TextSize = 12,
			Parent = content,
		})
	end

	create("Frame", {
		Name = "Spacer",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundTransparency = 1,
		Parent = content,
	})

	local bar = create("Frame", {
		Name = "Bar",
		LayoutOrder = 4,
		Size = UDim2.fromOffset(260, 4),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = content,
	}, {corner(2)})

	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = bar,
	}, {corner(2), gradient(accent:Lerp(Color3.fromRGB(255, 255, 255), 0.45), accent, 0)})

	local info = create("Frame", {
		Name = "Info",
		LayoutOrder = 5,
		Size = UDim2.fromOffset(260, 16),
		BackgroundTransparency = 1,
		Parent = content,
	})

	local status = create("TextLabel", {
		Name = "Status",
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = options.Text or "Loading",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = info,
	})

	local percent = create("TextLabel", {
		Name = "Percent",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(40, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "0%",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = info,
	})

	local counter = Instance.new("NumberValue")
	counter.Changed:Connect(function(value)
		local clamped = math.clamp(value, 0, 1)
		fill.Size = UDim2.fromScale(clamped, 1)
		percent.Text = math.floor(clamped * 100 + 0.5) .. "%"
	end)

	tween(root, {GroupTransparency = 0}, 0.35)
	tween(content, {Position = UDim2.fromScale(0.5, 0.5)}, 0.5)

	function loader:SetText(text)
		if destroyed or closing then
			return
		end
		status.Text = tostring(text)
	end

	function loader:SetProgress(value, text, duration)
		if destroyed or closing then
			return
		end
		value = tonumber(value) or 0
		if value > 1 then
			value = value / 100
		end
		tween(counter, {Value = math.clamp(value, 0, 1)}, duration or 0.4)
		if text then
			status.Text = tostring(text)
		end
	end

	function loader:GetProgress()
		return counter.Value
	end

	function loader:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		pulse:Cancel()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		connections = {}
		counter:Destroy()
		gui:Destroy()
	end

	function loader:Close(callback)
		if destroyed or closing then
			return
		end
		self:SetProgress(1, options.DoneText or "Done", 0.3)
		closing = true
		task.delay(0.55, function()
			if destroyed then
				return
			end
			if callback then
				callback()
			end
			tween(root, {GroupTransparency = 1}, 0.45)
			tween(content, {Position = UDim2.new(0.5, 0, 0.5, -10)}, 0.45)
			task.delay(0.5, function()
				loader:Destroy()
			end)
		end)
	end

	function loader:Run(steps, duration, callback)
		steps = steps or LoadingSteps
		duration = duration or 2.4
		task.spawn(function()
			local count = #steps
			local weights = {}
			local total = 0
			for index = 1, count do
				weights[index] = 0.7 + math.random() * 0.6
				total = total + weights[index]
			end
			for index, step in ipairs(steps) do
				if destroyed or closing then
					return
				end
				local wait = duration * weights[index] / total
				loader:SetProgress(index / count, step, wait * 0.9)
				task.wait(wait)
			end
			loader:Close(callback)
		end)
	end

	return loader
end

local ThemeKeys = {"Background", "Sidebar", "Element", "ElementHover", "Stroke", "Off", "Text", "SubText", "Accent"}

local Themes = {
	Midnight = {
		Background = Color3.fromRGB(10, 12, 20),
		Sidebar = Color3.fromRGB(14, 17, 28),
		Element = Color3.fromRGB(19, 23, 36),
		ElementHover = Color3.fromRGB(27, 32, 50),
		Stroke = Color3.fromRGB(36, 42, 64),
		Off = Color3.fromRGB(52, 58, 82),
		Text = Color3.fromRGB(232, 236, 246),
		SubText = Color3.fromRGB(128, 138, 168),
		Accent = Color3.fromRGB(96, 140, 255),
	},
	Crimson = {
		Background = Color3.fromRGB(16, 10, 11),
		Sidebar = Color3.fromRGB(21, 13, 14),
		Element = Color3.fromRGB(28, 17, 18),
		ElementHover = Color3.fromRGB(38, 23, 24),
		Stroke = Color3.fromRGB(54, 32, 34),
		Off = Color3.fromRGB(66, 48, 50),
		Text = Color3.fromRGB(240, 230, 230),
		SubText = Color3.fromRGB(150, 125, 126),
		Accent = Color3.fromRGB(235, 64, 80),
	},
	Emerald = {
		Background = Color3.fromRGB(9, 15, 12),
		Sidebar = Color3.fromRGB(12, 20, 16),
		Element = Color3.fromRGB(17, 27, 21),
		ElementHover = Color3.fromRGB(24, 37, 29),
		Stroke = Color3.fromRGB(33, 52, 40),
		Off = Color3.fromRGB(48, 64, 55),
		Text = Color3.fromRGB(228, 242, 234),
		SubText = Color3.fromRGB(124, 150, 134),
		Accent = Color3.fromRGB(52, 211, 130),
	},
	Violet = {
		Background = Color3.fromRGB(13, 10, 19),
		Sidebar = Color3.fromRGB(18, 13, 26),
		Element = Color3.fromRGB(25, 19, 36),
		ElementHover = Color3.fromRGB(35, 27, 50),
		Stroke = Color3.fromRGB(50, 40, 72),
		Off = Color3.fromRGB(62, 54, 84),
		Text = Color3.fromRGB(238, 232, 248),
		SubText = Color3.fromRGB(142, 128, 168),
		Accent = Color3.fromRGB(165, 110, 255),
	},
	Sunset = {
		Background = Color3.fromRGB(17, 12, 9),
		Sidebar = Color3.fromRGB(23, 16, 11),
		Element = Color3.fromRGB(31, 22, 15),
		ElementHover = Color3.fromRGB(42, 30, 20),
		Stroke = Color3.fromRGB(58, 42, 30),
		Off = Color3.fromRGB(70, 58, 48),
		Text = Color3.fromRGB(245, 236, 226),
		SubText = Color3.fromRGB(156, 136, 118),
		Accent = Color3.fromRGB(255, 146, 60),
	},
	Ocean = {
		Background = Color3.fromRGB(8, 14, 17),
		Sidebar = Color3.fromRGB(11, 19, 23),
		Element = Color3.fromRGB(16, 27, 32),
		ElementHover = Color3.fromRGB(23, 38, 45),
		Stroke = Color3.fromRGB(31, 53, 62),
		Off = Color3.fromRGB(46, 66, 74),
		Text = Color3.fromRGB(226, 243, 247),
		SubText = Color3.fromRGB(120, 150, 160),
		Accent = Color3.fromRGB(48, 200, 230),
	},
	Rose = {
		Background = Color3.fromRGB(18, 10, 15),
		Sidebar = Color3.fromRGB(24, 13, 20),
		Element = Color3.fromRGB(32, 18, 27),
		ElementHover = Color3.fromRGB(44, 25, 37),
		Stroke = Color3.fromRGB(62, 36, 52),
		Off = Color3.fromRGB(76, 52, 66),
		Text = Color3.fromRGB(246, 230, 238),
		SubText = Color3.fromRGB(160, 126, 144),
		Accent = Color3.fromRGB(255, 110, 170),
	},
}

local ThemeOrder = {"Default", "Midnight", "Crimson", "Emerald", "Violet", "Sunset", "Ocean", "Rose"}

do
	local default = {}
	for _, key in ipairs(ThemeKeys) do
		default[key] = Theme[key]
	end
	default.Accent = nil
	Themes.Default = default
end

local ThemeRecipes = {
	function(c) return c.Background end,
	function(c) return c.Sidebar end,
	function(c) return c.Element end,
	function(c) return c.ElementHover end,
	function(c) return c.Stroke end,
	function(c) return c.Off end,
	function(c) return c.Text end,
	function(c) return c.SubText end,
	function(c) return c.Accent end,
	function(c) return c.Stroke:Lerp(c.Accent, 0.15) end,
	function(c) return c.Stroke:Lerp(c.Accent, 0.3) end,
	function(c) return c.Stroke:Lerp(c.Accent, 0.4) end,
	function(c) return c.Stroke:Lerp(c.Accent, 0.5) end,
	function(c) return c.Stroke:Lerp(c.Accent, 0.6) end,
	function(c) return c.Element:Lerp(c.Accent, 0.18) end,
	function(c) return c.Element:Lerp(c.Accent, 0.28) end,
	function(c) return c.Accent:Lerp(c.SubText, 0.45) end,
}

local function sameColor(a, b)
	return math.abs(a.R - b.R) < 0.0015 and math.abs(a.G - b.G) < 0.0015 and math.abs(a.B - b.B) < 0.0015
end

local function makeColorMapper(oldSets, newColors)
	local entries = {}
	for _, old in ipairs(oldSets) do
		for _, recipe in ipairs(ThemeRecipes) do
			table.insert(entries, {recipe(old), recipe(newColors)})
		end
	end
	return function(color)
		for _, entry in ipairs(entries) do
			if sameColor(color, entry[1]) then
				return entry[2], true
			end
		end
		return color, false
	end
end

local function remapInstance(instance, map)
	if instance:IsA("GuiObject") then
		local color, changed = map(instance.BackgroundColor3)
		if changed then
			instance.BackgroundColor3 = color
		end
		if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
			color, changed = map(instance.TextColor3)
			if changed then
				instance.TextColor3 = color
			end
		end
		if instance:IsA("TextBox") then
			color, changed = map(instance.PlaceholderColor3)
			if changed then
				instance.PlaceholderColor3 = color
			end
		end
		if instance:IsA("ImageLabel") or instance:IsA("ImageButton") then
			color, changed = map(instance.ImageColor3)
			if changed then
				instance.ImageColor3 = color
			end
		end
		if instance:IsA("ScrollingFrame") then
			color, changed = map(instance.ScrollBarImageColor3)
			if changed then
				instance.ScrollBarImageColor3 = color
			end
		end
	elseif instance:IsA("UIStroke") then
		local color, changed = map(instance.Color)
		if changed then
			instance.Color = color
		end
	elseif instance:IsA("UIGradient") then
		local list = {}
		local any = false
		for _, keypoint in ipairs(instance.Color.Keypoints) do
			local color, changed = map(keypoint.Value)
			if changed then
				any = true
			end
			table.insert(list, ColorSequenceKeypoint.new(keypoint.Time, color))
		end
		if any then
			instance.Color = ColorSequence.new(list)
		end
	end
end

function Sora:GetThemes()
	local list = {}
	for _, name in ipairs(ThemeOrder) do
		table.insert(list, name)
	end
	return list
end

function Sora:AddTheme(name, colors)
	if type(name) ~= "string" or type(colors) ~= "table" then
		return false
	end
	local theme = {}
	for _, key in ipairs(ThemeKeys) do
		theme[key] = colors[key] or Themes.Default[key]
	end
	theme.Accent = colors.Accent
	if not Themes[name] then
		table.insert(ThemeOrder, name)
	end
	Themes[name] = theme
	return true
end

function Window:SetTheme(name)
	local source = Themes[name]
	if not source then
		return false
	end
	local old = {}
	local oldTheme = {}
	for _, key in ipairs(ThemeKeys) do
		old[key] = Theme[key]
		oldTheme[key] = Theme[key]
	end
	old.Accent = self.Accent
	local new = {}
	for _, key in ipairs(ThemeKeys) do
		new[key] = source[key] or Theme[key]
	end
	new.Accent = source.Accent or self.BaseAccent
	local sets = {old}
	if not sameColor(old.Accent, oldTheme.Accent) then
		table.insert(sets, oldTheme)
	end
	local map = makeColorMapper(sets, new)
	for _, instance in ipairs(self.Gui:GetDescendants()) do
		remapInstance(instance, map)
	end
	for _, key in ipairs(ThemeKeys) do
		Theme[key] = new[key]
	end
	self.Accent = new.Accent
	self.ThemeName = name
	return true
end

function Window:GetTheme()
	return self.ThemeName
end

function Window:_connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(self.Connections, connection)
	return connection
end

function Sora:CreateWindow(options)
	options = options or {}
	if options.Logo then
		local resolved = ResolveIcon(options.Logo)
		if resolved and resolved ~= "rbxassetid://0" then
			LogoImage = resolved
		end
	end
	local self = setmetatable({}, Window)
	self.Anonymous = options.Anonymous == true
	self.ConfigFolder = options.ConfigFolder or "Sora"
	self.Flags = {}
	self.Title = options.Title or "Sora"
	self.Accent = options.Accent or Theme.Accent
	self.BaseAccent = self.Accent
	self.ThemeName = "Default"
	self.Tabs = {}
	self.KeybindEntries = {}
	self.Connections = {}
	self.SoundsEnabled = options.Sounds ~= false
	self.ClickSound = options.ClickSound
	self.NotifySound = options.NotifySound
	self.SoundVolume = options.SoundVolume or 0.45
	SoundOwner = self
	self.Loading = options.LoadingScreen ~= nil and options.LoadingScreen ~= false
	self.Active = nil
	self.Minimized = false

	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local compact = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local width = compact and math.min(540, viewport.X - 32) or 720
	local height = compact and math.min(320, viewport.Y - 32) or 480
	local collapsedWidth = compact and 56 or 62
	local expandedWidth = compact and 140 or 176
	self.CollapsedWidth = collapsedWidth
	self.ExpandedWidth = expandedWidth
	self.Expanded = false
	self.LastTouch = false
	self.TouchWasExpanded = false
	local topbarHeight = 52

	self.Gui = create("ScreenGui", {
		Name = "Sora",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		Parent = getParent(),
	})

	local finalPosition = UDim2.new(0.5, -width / 2, 0.5, -height / 2)

	local glowSpread = 12
	local glowBase = 0.4
	local windowGlow = glow(self.Gui, self.Accent, 0, glowBase, 0, 1)
	windowGlow.Name = "WindowGlow"
	windowGlow.ImageTransparency = 1

	local main = create("CanvasGroup", {
		Name = "Main",
		Position = finalPosition + UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = self.Gui,
	}, {
		corner(16),
		stroke(Theme.Stroke:Lerp(self.Accent, 0.15)),
	})
	self.Main = main
	self.WindowGlow = windowGlow

	local function syncGlow()
		local size = main.Size
		windowGlow.Size = UDim2.fromOffset(size.X.Offset + glowSpread * 2, size.Y.Offset + glowSpread * 2)
		windowGlow.Position = main.Position + UDim2.fromOffset(size.X.Offset / 2, size.Y.Offset / 2)
		windowGlow.ImageTransparency = glowBase + (1 - glowBase) * main.GroupTransparency
		windowGlow.Visible = main.Visible
	end

	main:GetPropertyChangedSignal("Position"):Connect(syncGlow)
	main:GetPropertyChangedSignal("Size"):Connect(syncGlow)
	main:GetPropertyChangedSignal("GroupTransparency"):Connect(syncGlow)
	main:GetPropertyChangedSignal("Visible"):Connect(syncGlow)
	syncGlow()

	self.Visible = true
	self.ShownPosition = finalPosition

	local function reveal()
		self.Loading = false
		tween(main, {GroupTransparency = 0, Position = finalPosition}, 0.4)
	end

	local startTheme = options.Theme and Themes[options.Theme]

	if self.Loading then
		local loading = type(options.LoadingScreen) == "table" and options.LoadingScreen or {}
		self.LoadingScreen = Sora:CreateLoadingScreen({
			Title = loading.Title or self.Title,
			Subtitle = loading.Subtitle or options.Subtitle,
			Logo = loading.Logo,
			Accent = loading.Accent or (startTheme and startTheme.Accent) or self.Accent,
			Background = startTheme and startTheme.Background,
			Text = loading.Text,
			DoneText = loading.DoneText,
			BackgroundTransparency = loading.BackgroundTransparency,
		})
		self.LoadingScreen:Run(loading.Steps, loading.Duration, function()
			if self.Gui and self.Gui.Parent then
				reveal()
				if loading.Callback then
					task.spawn(loading.Callback, self)
				end
			end
		end)
	else
		reveal()
	end

	local topbar = create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, topbarHeight),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Parent = main,
	})

	create("Frame", {
		Name = "Divider",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = topbar,
	}, {
		create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Stroke),
				ColorSequenceKeypoint.new(0.5, self.Accent),
				ColorSequenceKeypoint.new(1, Theme.Stroke),
			}),
		}),
	})

	local titleHolder = create("Frame", {
		Name = "TitleHolder",
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -100, 1, 0),
		BackgroundTransparency = 1,
		Parent = topbar,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 9),
		}),
	})

	create("ImageLabel", {
		Name = "Logo",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Image = LogoImage,
		ScaleType = Enum.ScaleType.Fit,
		Parent = titleHolder,
	})

	create("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = self.Title,
		TextColor3 = Theme.Text,
		TextSize = 15,
		Parent = titleHolder,
	})

	if options.Subtitle then
		create("TextLabel", {
			Name = "Subtitle",
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = options.Subtitle,
			TextColor3 = Theme.SubText,
			TextSize = 12,
			Parent = titleHolder,
		})
	end

	local function headerButton(text, offset, icon)
		local button = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, offset, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Theme.Element,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextColor3 = Theme.SubText,
			TextSize = 16,
			Parent = topbar,
		}, {corner(7)})
		local image = create("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			BackgroundTransparency = 1,
			ImageColor3 = Theme.SubText,
			Parent = button,
		})
		ApplyIcon(image, icon)
		if image.Image == "" or image.Image == "rbxassetid://0" then
			image:Destroy()
			image = nil
		else
			button.Text = ""
		end
		button.MouseEnter:Connect(function()
			tween(button, {BackgroundTransparency = 0, TextColor3 = Theme.Text}, 0.12)
			if image then
				tween(image, {ImageColor3 = Theme.Text}, 0.12)
			end
		end)
		button.MouseLeave:Connect(function()
			tween(button, {BackgroundTransparency = 1, TextColor3 = Theme.SubText}, 0.12)
			if image then
				tween(image, {ImageColor3 = Theme.SubText}, 0.12)
			end
		end)
		return button
	end

	local closeButton = headerButton("×", -10, "x")
	local minimizeButton = headerButton("–", -44, "minus")

	closeButton.MouseButton1Click:Connect(function()
		self:Destroy()
	end)

	minimizeButton.MouseButton1Click:Connect(function()
		self.Minimized = not self.Minimized
		self:_setExpanded(false)
		tween(main, {Size = UDim2.fromOffset(width, self.Minimized and topbarHeight or height)}, 0.3)
	end)

	local dragging = false
	local dragStart
	local startPosition

	topbar.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			dragStart = input.Position
			startPosition = main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	self:_connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(
				startPosition.X.Scale,
				startPosition.X.Offset + delta.X,
				startPosition.Y.Scale,
				startPosition.Y.Offset + delta.Y
			)
		end
	end)

	local body = create("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, topbarHeight),
		Size = UDim2.new(1, 0, 1, -topbarHeight),
		BackgroundTransparency = 1,
		Parent = main,
	})

	local sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, collapsedWidth, 1, 0),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 5,
		Parent = body,
	})
	self.Sidebar = sidebar

	create("Frame", {
		Name = "Divider",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = sidebar,
	})

	self.TabList = create("ScrollingFrame", {
		Name = "Tabs",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Off,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = sidebar,
	}, {
		padding(10, 8, 10, 8),
	})

	self.TabHolder = create("Frame", {
		Name = "Holder",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = self.TabList,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	self.HighlightBar = create("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(3, 16),
		BackgroundColor3 = self.Accent,
		BorderSizePixel = 0,
	}, {
		corner(2),
		gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 190, 190), 90),
	})

	self.Highlight = create("Frame", {
		Name = "Highlight",
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = self.Accent,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 1,
		Parent = self.TabList,
	}, {
		corner(10),
		create("UIStroke", {
			Color = self.Accent,
			Thickness = 1,
			Transparency = 0.86,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIGradient", {
			Rotation = 0,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.82),
				NumberSequenceKeypoint.new(0.6, 0.92),
				NumberSequenceKeypoint.new(1, 0.97),
			}),
		}),
	})
	self.HighlightBar.Parent = self.Highlight
	self.HighlightToken = 0

	self.Pages = create("Frame", {
		Name = "Pages",
		Position = UDim2.fromOffset(collapsedWidth, 0),
		Size = UDim2.new(1, -collapsedWidth, 1, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = body,
	})

	self.NotifyHolder = create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 260, 1, -32),
		BackgroundTransparency = 1,
		Parent = self.Gui,
	}, {
		create("UIListLayout", {
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	self.NotifyCount = 0
	self:SetNotificationPosition(options.NotificationPosition or "BottomRight")

	if options.Watermark ~= false then
		self:SetWatermark(type(options.Watermark) == "table" and options.Watermark or nil)
	end

	if options.KeybindList ~= false then
		self:SetKeybindList(type(options.KeybindList) == "table" and options.KeybindList or nil)
	end

	self:_connect(UserInputService.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement or self.Minimized or dragging then
			return
		end
		local mouse = UserInputService:GetMouseLocation()
		local position = sidebar.AbsolutePosition
		local size = sidebar.AbsoluteSize
		local inside = mouse.X >= position.X and mouse.X <= position.X + size.X
			and mouse.Y >= position.Y and mouse.Y <= position.Y + size.Y
		self.LastTouch = false
		self:_setExpanded(inside)
	end)

	sidebar.InputBegan:Connect(function(input)
		self:_touchBegan(input)
	end)

	local function collapseOnTouch(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			self.LastTouch = true
			self:_setExpanded(false)
		end
	end

	self.Pages.InputBegan:Connect(collapseOnTouch)
	topbar.InputBegan:Connect(collapseOnTouch)

	local showToggle = options.ToggleButton
	if showToggle == nil then
		showToggle = UserInputService.TouchEnabled
	end

	if showToggle then
		local buttonSize = compact and 48 or 44
		local toggleButton = create("TextButton", {
			Name = "Toggle",
			Position = UDim2.new(0, 16, 0.5, -buttonSize / 2),
			Size = UDim2.fromOffset(buttonSize, buttonSize),
			BackgroundColor3 = Theme.Sidebar,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			ZIndex = 20,
			Parent = self.Gui,
		}, {corner(buttonSize / 2), stroke(Theme.Stroke:Lerp(self.Accent, 0.4), 1.5)})

		toggleButton:SetAttribute("NoSound", true)

		self.ToggleIcon = create("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -18, 1, -18),
			BackgroundTransparency = 1,
			Image = LogoImage,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 21,
			Parent = toggleButton,
		})
		self.ToggleButton = toggleButton

		local pressing = false
		local moved = false
		local pressStart
		local buttonStart

		toggleButton.InputBegan:Connect(function(input)
			if isPress(input) then
				pressing = true
				moved = false
				pressStart = input.Position
				buttonStart = toggleButton.AbsolutePosition
			end
		end)

		self:_connect(UserInputService.InputChanged, function(input)
			if not pressing or not isMove(input) then
				return
			end
			local delta = input.Position - pressStart
			if delta.Magnitude > 6 then
				moved = true
			end
			if moved then
				local camera = workspace.CurrentCamera
				local view = camera and camera.ViewportSize or viewport
				local x = math.clamp(buttonStart.X + delta.X, 0, view.X - buttonSize)
				local y = math.clamp(buttonStart.Y + delta.Y, 0, view.Y - buttonSize)
				toggleButton.Position = UDim2.fromOffset(x, y)
			end
		end)

		self:_connect(UserInputService.InputEnded, function(input)
			if pressing and isPress(input) then
				pressing = false
				if not moved then
					self:SetVisible(not self.Visible)
				end
			end
		end)
	end

	if startTheme then
		self:SetTheme(options.Theme)
	end

	return self
end

function Window:SetVisible(value)
	if self.Loading or self.Visible == value then
		return
	end
	self.Visible = value
	self:PlaySound(value and "on" or "off")
	local main = self.Main
	if self.ToggleIcon then
		tween(self.ToggleIcon, {ImageTransparency = value and 0 or 0.5}, 0.2)
	end
	if value then
		main.Visible = true
		tween(main, {GroupTransparency = 0, Position = self.ShownPosition}, 0.3)
	else
		self:_setExpanded(false)
		self.ShownPosition = main.Position
		tween(main, {GroupTransparency = 1, Position = main.Position + UDim2.fromOffset(0, 10)}, 0.25)
		task.delay(0.2, function()
			if not self.Visible and main.Parent then
				main.Visible = false
			end
		end)
	end
end

function Window:Toggle()
	self:SetVisible(not self.Visible)
end

function Window:_setExpanded(value)
	if self.Expanded == value or not self.Sidebar then
		return
	end
	self.Expanded = value
	tween(self.Sidebar, {Size = UDim2.new(0, value and self.ExpandedWidth or self.CollapsedWidth, 1, 0)}, 0.28)
	for _, tab in ipairs(self.Tabs) do
		tween(tab.Label, {TextTransparency = value and 0 or 1}, 0.22)
	end
end

function Window:_touchBegan(input)
	if input.UserInputType ~= Enum.UserInputType.Touch or self.LastTouchInput == input then
		return
	end
	self.LastTouchInput = input
	self.LastTouch = true
	self.TouchWasExpanded = self.Expanded
	self:_setExpanded(true)
end

function Window:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	self.Connections = {}
	if self.LoadingScreen then
		self.LoadingScreen:Destroy()
		self.LoadingScreen = nil
	end
	if self.Gui then
		self.Gui:Destroy()
	end
end

local WatermarkAnchors = {
	TopLeft = {Vector2.new(0, 0), UDim2.fromOffset(16, 48)},
	TopRight = {Vector2.new(1, 0), UDim2.new(1, -16, 0, 48)},
	BottomLeft = {Vector2.new(0, 1), UDim2.new(0, 16, 1, -16)},
	BottomRight = {Vector2.new(1, 1), UDim2.new(1, -16, 1, -16)},
}

function Window:SetWatermark(options)
	options = options or {}
	if self.Watermark then
		self.Watermark:Destroy()
		self.Watermark = nil
	end

	local anchor = WatermarkAnchors[options.Position or "TopLeft"] or WatermarkAnchors.TopLeft
	local showName = options.ShowName ~= false
	local showFps = options.ShowFPS ~= false
	local showPing = options.ShowPing ~= false
	local showTime = options.ShowTime ~= false
	local customText = options.Text
	local fps = 60

	local border = stroke(Color3.fromRGB(255, 255, 255))
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Stroke),
			ColorSequenceKeypoint.new(0.5, self.Accent:Lerp(Theme.Stroke, 0.4)),
			ColorSequenceKeypoint.new(1, Theme.Stroke),
		}),
		Parent = border,
	})

	local frame = create("Frame", {
		Name = "Watermark",
		AnchorPoint = anchor[1],
		Position = anchor[2],
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		ZIndex = 30,
		Visible = options.Visible ~= false,
		Parent = self.Gui,
	}, {
		corner(10),
		border,
		padding(0, 12, 0, 10),
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})

	create("ImageLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		Image = LogoImage,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 31,
		Parent = frame,
	})

	create("TextLabel", {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = options.Title or self.Title,
		TextColor3 = Theme.Text,
		TextSize = 12,
		ZIndex = 31,
		Parent = frame,
	})

	create("Frame", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(1, 12),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		ZIndex = 31,
		Parent = frame,
	})

	local info = create("TextLabel", {
		LayoutOrder = 4,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		ZIndex = 31,
		Parent = frame,
	})

	local function getPing()
		local ok, value = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		return ok and math.floor(value + 0.5) or 0
	end

	local function refresh()
		local parts = {}
		if customText then
			table.insert(parts, customText)
		end
		if showName then
			local player = Players.LocalPlayer
			table.insert(parts, self.Anonymous and "Anonymous" or (player and player.DisplayName or "Player"))
		end
		if showFps then
			table.insert(parts, fps .. " fps")
		end
		if showPing then
			table.insert(parts, getPing() .. " ms")
		end
		if showTime then
			table.insert(parts, os.date("%H:%M"))
		end
		info.Text = table.concat(parts, "  |  ")
	end

	refresh()

	local frames = 0
	local elapsed = 0
	local connection = self:_connect(RunService.Heartbeat, function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= 0.5 then
			fps = math.floor(frames / elapsed + 0.5)
			frames = 0
			elapsed = 0
			refresh()
		end
	end)

	local object = {Frame = frame}
	function object:SetVisible(value)
		frame.Visible = value
	end
	function object:SetText(text)
		customText = text
		refresh()
	end
	function object:Destroy()
		connection:Disconnect()
		frame:Destroy()
	end

	self.Watermark = object
	return object
end

function Window:SetWatermarkVisible(value)
	if self.Watermark then
		self.Watermark:SetVisible(value)
	end
end

local KeybindAnchors = {
	TopLeft = {Vector2.new(0, 0), UDim2.fromOffset(16, 84)},
	TopRight = {Vector2.new(1, 0), UDim2.new(1, -16, 0, 84)},
	BottomLeft = {Vector2.new(0, 1), UDim2.new(0, 16, 1, -16)},
	BottomRight = {Vector2.new(1, 1), UDim2.new(1, -16, 1, -16)},
}

local function escapeRich(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Window:SetKeybindList(options)
	options = options or {}
	local window = self
	if self.KeybindList then
		self.KeybindList:Destroy()
		self.KeybindList = nil
	end

	local anchor = KeybindAnchors[options.Position or "TopLeft"] or KeybindAnchors.TopLeft
	local alwaysVisible = options.AlwaysVisible == true
	local draggable = options.Draggable ~= false
	local shown = options.Visible ~= false
	local subHex = Theme.SubText:ToHex()
	local connections = {}
	local rows = {}

	local border = stroke(Color3.fromRGB(255, 255, 255))
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Stroke),
			ColorSequenceKeypoint.new(0.5, self.Accent:Lerp(Theme.Stroke, 0.4)),
			ColorSequenceKeypoint.new(1, Theme.Stroke),
		}),
		Parent = border,
	})

	local frame = create("Frame", {
		Name = "KeybindList",
		AnchorPoint = anchor[1],
		Position = anchor[2],
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		ZIndex = 30,
		Visible = false,
		Parent = self.Gui,
	}, {
		corner(10),
		border,
		padding(8, 12, 10, 12),
		create("UISizeConstraint", {MinSize = Vector2.new(150, 0)}),
		create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
	})

	create("TextLabel", {
		Name = "Header",
		LayoutOrder = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = options.Title or "Keybinds",
		TextColor3 = Theme.Text,
		TextSize = 12,
		ZIndex = 31,
		Parent = frame,
	})

	if draggable then
		local dragging = false
		local dragStart
		local startPosition
		frame.InputBegan:Connect(function(input)
			if isPress(input) then
				dragging = true
				dragStart = input.Position
				startPosition = frame.Position
			end
		end)
		table.insert(connections, self:_connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then
				local delta = input.Position - dragStart
				frame.Position = UDim2.new(
					startPosition.X.Scale,
					startPosition.X.Offset + delta.X,
					startPosition.Y.Scale,
					startPosition.Y.Offset + delta.Y
				)
			end
		end))
		table.insert(connections, self:_connect(UserInputService.InputEnded, function(input)
			if dragging and isPress(input) then
				dragging = false
			end
		end))
	end

	local object = {Frame = frame}

	function object:Refresh()
		for _, row in ipairs(rows) do
			row:Destroy()
		end
		rows = {}
		for _, entry in ipairs(window.KeybindEntries) do
			local key = entry.Key()
			if key and entry.Active() then
				local text = string.format(
					'%s  <font color="#%s">[%s] %s</font>',
					escapeRich(entry.Name),
					subHex,
					escapeRich(keyLabel(key)),
					string.lower(entry.Mode())
				)
				table.insert(rows, create("TextLabel", {
					LayoutOrder = #rows + 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 18),
					BackgroundTransparency = 1,
					Font = Enum.Font.Gotham,
					RichText = true,
					Text = text,
					TextColor3 = Theme.Text,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 31,
					Parent = frame,
				}))
			end
		end
		frame.Visible = shown and (alwaysVisible or #rows > 0)
	end

	function object:SetVisible(value)
		shown = value
		object:Refresh()
	end

	function object:Destroy()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		frame:Destroy()
	end

	self.KeybindList = object
	object:Refresh()
	return object
end

function Window:SetKeybindListVisible(value)
	if self.KeybindList then
		self.KeybindList:SetVisible(value)
	end
end

function Window:_registerKeybind(entry)
	table.insert(self.KeybindEntries, entry)
	self:_refreshKeybindList()
end

function Window:_refreshKeybindList()
	if self.KeybindList then
		self.KeybindList:Refresh()
	end
end

local SoundPresets = {
	click = {Id = "rbxasset://sounds/switch.wav", Speed = 1.15},
	on = {Id = "rbxasset://sounds/switch.wav", Speed = 1.35},
	off = {Id = "rbxasset://sounds/switch.wav", Speed = 0.95},
	notify = {Id = "rbxasset://sounds/electronicpingshort.wav", Speed = 1},
}

function Window:PlaySound(kind)
	if not self.SoundsEnabled then
		return
	end
	local preset = SoundPresets[kind] or SoundPresets.click
	local id = preset.Id
	if kind == "notify" then
		id = self.NotifySound or id
	else
		id = self.ClickSound or id
	end
	pcall(function()
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = self.SoundVolume
		sound.PlaybackSpeed = preset.Speed
		sound.Parent = SoundService
		sound:Play()
		Debris:AddItem(sound, 3)
	end)
end

function Window:SetSoundsEnabled(value)
	self.SoundsEnabled = value == true
end

function Window:SetClickSound(id)
	self.ClickSound = id
end

local NotifyPositions = {
	TopLeft = {Vector2.new(0, 0), UDim2.new(0, 16, 0, 84), UDim2.new(0, 260, 1, -100), Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left},
	TopCenter = {Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 56), UDim2.new(0, 260, 1, -72), Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Center},
	TopRight = {Vector2.new(1, 0), UDim2.new(1, -16, 0, 84), UDim2.new(0, 260, 1, -100), Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Right},
	MiddleLeft = {Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0), UDim2.new(0, 260, 1, -32), Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left},
	MiddleRight = {Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, 0), UDim2.new(0, 260, 1, -32), Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right},
	BottomLeft = {Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), UDim2.new(0, 260, 1, -32), Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Left},
	BottomCenter = {Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), UDim2.new(0, 260, 1, -32), Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Center},
	BottomRight = {Vector2.new(1, 1), UDim2.new(1, -16, 1, -16), UDim2.new(0, 260, 1, -32), Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Right},
}

local NotifyPositionOrder = {"TopLeft", "TopCenter", "TopRight", "MiddleLeft", "MiddleRight", "BottomLeft", "BottomCenter", "BottomRight"}

function Sora:GetNotificationPositions()
	local list = {}
	for _, name in ipairs(NotifyPositionOrder) do
		table.insert(list, name)
	end
	return list
end

function Window:SetNotificationPosition(name)
	local data = NotifyPositions[name]
	if not data or not self.NotifyHolder then
		return false
	end
	local holder = self.NotifyHolder
	holder.AnchorPoint = data[1]
	holder.Position = data[2]
	holder.Size = data[3]
	local layout = holder:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.VerticalAlignment = data[4]
		layout.HorizontalAlignment = data[5]
	end
	self.NotifyPosition = name
	return true
end

function Window:GetNotificationPosition()
	return self.NotifyPosition
end

function Window:Notify(options)
	options = options or {}
	self:PlaySound("notify")
	local duration = options.Duration or 4
	self.NotifyCount += 1

	local card = create("CanvasGroup", {
		LayoutOrder = self.NotifyCount,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = self.NotifyHolder,
	}, {
		corner(12),
		stroke(Theme.Stroke:Lerp(self.Accent, 0.3)),
		create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}),
	})

	local content = create("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		padding(10, 14, 10, 14),
		create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 3),
		}),
	})

	create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = options.Title or "Notification",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = content,
	})

	if options.Content then
		create("TextLabel", {
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 14),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = options.Content,
			TextColor3 = Theme.SubText,
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = content,
		})
	end

	local progress = create("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = card,
	})

	local fill = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = self.Accent,
		BorderSizePixel = 0,
		Parent = progress,
	})

	tween(card, {GroupTransparency = 0}, 0.3)
	tween(fill, {Size = UDim2.fromScale(0, 1)}, duration, Enum.EasingStyle.Linear)

	task.delay(duration, function()
		if not card.Parent then
			return
		end
		local out = tween(card, {GroupTransparency = 1}, 0.25)
		out.Completed:Wait()
		card:Destroy()
	end)
end

local function tintIcon(tab, color, duration)
	local property = tab.IconIsText and "TextColor3" or "ImageColor3"
	tween(tab.Icon, {[property] = color}, duration)
end

function Window:AddTab(name, icon)
	local tab = setmetatable({Window = self, Name = name, Count = 0, Index = #self.Tabs + 1}, Tab)
	local center = (self.CollapsedWidth - 16) / 2

	tab.Button = create("TextButton", {
		Name = name,
		LayoutOrder = #self.Tabs + 1,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = self.TabHolder,
	}, {corner(10)})

	tab.IconIsText = false
	tab.Icon = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, center, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		ImageColor3 = Theme.SubText,
		Parent = tab.Button,
	})

	if icon then
		ApplyIcon(tab.Icon, icon)
	end

	if not icon or tab.Icon.Image == "" or tab.Icon.Image == "rbxassetid://0" then
		tab.Icon:Destroy()
		tab.IconIsText = true
		tab.Icon = create("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, center, 0.5, 0),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = string.upper(string.sub(name, 1, 1)),
			TextColor3 = Theme.SubText,
			TextSize = 15,
			Parent = tab.Button,
		})
	end

	tab.Label = create("TextLabel", {
		Position = UDim2.fromOffset(center * 2 + 2, 0),
		Size = UDim2.new(1, -(center * 2 + 8), 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = name,
		TextColor3 = Theme.SubText,
		TextSize = 13,
		TextTransparency = self.Expanded and 0 or 1,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = tab.Button,
	})

	tab.Page = create("ScrollingFrame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Off,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = self.Pages,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		padding(14, 16, 14, 14),
	})

	tab.Button.MouseEnter:Connect(function()
		if self.Active ~= tab then
			tween(tab.Label, {TextColor3 = Theme.Text}, 0.12)
			tintIcon(tab, Theme.Text, 0.12)
		end
	end)

	tab.Button.MouseLeave:Connect(function()
		if self.Active ~= tab then
			tween(tab.Label, {TextColor3 = Theme.SubText}, 0.12)
			tintIcon(tab, Theme.SubText, 0.12)
		end
	end)

	tab.Button.InputBegan:Connect(function(input)
		self:_touchBegan(input)
	end)

	tab.Button.MouseButton1Click:Connect(function()
		if self.LastTouch then
			if not self.TouchWasExpanded then
				return
			end
			tab:Select()
			self:_setExpanded(false)
			return
		end
		tab:Select()
	end)

	table.insert(self.Tabs, tab)

	if #self.Tabs == 1 then
		tab:Select()
	end

	return tab
end

local TabStep = 42
local TabHeight = 38

local function moveHighlight(window, from, to)
	local highlight = window.Highlight
	local bar = window.HighlightBar
	local target = (to.Index - 1) * TabStep
	window.HighlightToken += 1
	local token = window.HighlightToken

	if not from or not highlight.Visible then
		highlight.Position = UDim2.new(0, 0, 0, target)
		highlight.Size = UDim2.new(1, 0, 0, TabHeight)
		highlight.Visible = true
		return
	end

	local origin = (from.Index - 1) * TabStep
	local top = math.min(origin, target)
	local span = math.abs(target - origin) + TabHeight

	tween(highlight, {
		Position = UDim2.new(0, 0, 0, top),
		Size = UDim2.new(1, 0, 0, span),
	}, 0.13)

	bar.Size = UDim2.fromOffset(3, 6)
	tween(bar, {Size = UDim2.fromOffset(3, 16)}, 0.4, Enum.EasingStyle.Back)

	task.delay(0.11, function()
		if window.HighlightToken ~= token or not highlight.Parent then
			return
		end
		tween(highlight, {
			Position = UDim2.new(0, 0, 0, target),
			Size = UDim2.new(1, 0, 0, TabHeight),
		}, 0.24)
	end)
end

function Tab:Select()
	local window = self.Window
	local current = window.Active
	if current == self then
		return
	end
	if current then
		current:Deselect()
	end
	window.Active = self
	self.Page.Position = UDim2.fromOffset(0, 8)
	self.Page.Visible = true
	tween(self.Page, {Position = UDim2.fromOffset(0, 0)}, 0.3)
	tween(self.Label, {TextColor3 = Theme.Text}, 0.15)
	tintIcon(self, window.Accent, 0.15)
	moveHighlight(window, current, self)
	local list = window.TabList
	local viewHeight = list.AbsoluteSize.Y
	if viewHeight > 0 then
		local top = (self.Index - 1) * TabStep
		local position = list.CanvasPosition.Y
		local bottom = top + TabHeight + 20
		if top < position then
			tween(list, {CanvasPosition = Vector2.new(0, top)}, 0.2)
		elseif bottom > position + viewHeight then
			tween(list, {CanvasPosition = Vector2.new(0, bottom - viewHeight)}, 0.2)
		end
	end
end

function Tab:Deselect()
	self.Page.Visible = false
	tween(self.Label, {TextColor3 = Theme.SubText}, 0.15)
	tintIcon(self, Theme.SubText, 0.15)
end

function Tab:_next()
	self.Count += 1
	self.Columns = nil
	return self.Count
end

local SubTab = setmetatable({}, {__index = Tab})
SubTab.__index = SubTab

local SubTabTop = 46

function SubTab:Select()
	local parent = self.Parent
	local current = parent.ActiveSub
	if current == self then
		return
	end
	if current then
		current:Deselect()
	end
	parent.ActiveSub = self
	self.Page.Position = UDim2.fromOffset(0, SubTabTop + 8)
	self.Page.Visible = true
	tween(self.Page, {Position = UDim2.fromOffset(0, SubTabTop)}, 0.3)
	tween(self.Label, {TextColor3 = Theme.Text}, 0.15)
	tween(self.Underline, {BackgroundTransparency = 0}, 0.15)
	local bar = parent.SubBar
	local windowWidth = bar.AbsoluteWindowSize.X
	if windowWidth > 0 then
		local left = self.Button.AbsolutePosition.X - bar.AbsolutePosition.X + bar.CanvasPosition.X
		local right = left + self.Button.AbsoluteSize.X
		if left < bar.CanvasPosition.X then
			tween(bar, {CanvasPosition = Vector2.new(left, 0)}, 0.2)
		elseif right > bar.CanvasPosition.X + windowWidth then
			tween(bar, {CanvasPosition = Vector2.new(right - windowWidth, 0)}, 0.2)
		end
	end
end

function SubTab:Deselect()
	self.Page.Visible = false
	tween(self.Label, {TextColor3 = Theme.SubText}, 0.15)
	tween(self.Underline, {BackgroundTransparency = 1}, 0.15)
end

function Tab:_setupSubTabs()
	if self.SubBar then
		return
	end
	local page = self.Page
	for _, child in ipairs(page:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then
			child:Destroy()
		end
	end
	page.ScrollingEnabled = false
	page.AutomaticCanvasSize = Enum.AutomaticSize.None
	page.CanvasSize = UDim2.new()
	page.ScrollBarThickness = 0
	self.SubTabs = {}
	create("Frame", {
		Name = "SubTabDivider",
		Position = UDim2.new(0, 14, 0, SubTabTop - 4),
		Size = UDim2.new(1, -30, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = page,
	})
	self.SubBar = create("ScrollingFrame", {
		Name = "SubTabs",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -30, 0, 33),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Off,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ZIndex = 2,
		Parent = page,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	self.SubBar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local bar = self.SubBar
			local maxX = math.max(0, bar.AbsoluteCanvasSize.X - bar.AbsoluteWindowSize.X)
			bar.CanvasPosition = Vector2.new(math.clamp(bar.CanvasPosition.X - input.Position.Z * 48, 0, maxX), 0)
		end
	end)
end

function Tab:AddSubTab(name)
	self:_setupSubTabs()
	local sub = setmetatable({Window = self.Window, Name = name, Count = 0, Parent = self}, SubTab)

	sub.Button = create("TextButton", {
		Name = name,
		LayoutOrder = #self.SubTabs + 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 2,
		Parent = self.SubBar,
	})

	sub.Label = create("TextLabel", {
		Size = UDim2.new(0, 0, 1, -2),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = name,
		TextColor3 = Theme.SubText,
		TextSize = 12,
		ZIndex = 2,
		Parent = sub.Button,
	}, {padding(0, 12, 0, 12)})

	sub.Underline = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = self.Window.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = sub.Button,
	}, {corner(1)})

	sub.Page = create("ScrollingFrame", {
		Name = name,
		Position = UDim2.fromOffset(0, SubTabTop),
		Size = UDim2.new(1, 0, 1, -SubTabTop),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Off,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = self.Page,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		padding(12, 16, 14, 14),
	})

	sub.Button.MouseEnter:Connect(function()
		if self.ActiveSub ~= sub then
			tween(sub.Label, {TextColor3 = Theme.Text}, 0.12)
		end
	end)

	sub.Button.MouseLeave:Connect(function()
		if self.ActiveSub ~= sub then
			tween(sub.Label, {TextColor3 = Theme.SubText}, 0.12)
		end
	end)

	sub.Button.MouseButton1Click:Connect(function()
		sub:Select()
	end)

	table.insert(self.SubTabs, sub)

	if #self.SubTabs == 1 then
		sub:Select()
	end

	return sub
end

function Tab:AddSection(name)
	return create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Parent = self.Page,
	}, {
		create("TextLabel", {
			Position = UDim2.fromOffset(2, 0),
			Size = UDim2.new(1, -2, 1, -10),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = string.upper(name),
			TextColor3 = self.Window.Accent:Lerp(Theme.SubText, 0.45),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Bottom,
		}),
		create("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, 0),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Theme.Stroke,
			BorderSizePixel = 0,
		}),
	})
end

local Section = setmetatable({}, {__index = Tab})
Section.__index = Section

function Section:SetName(value)
	self.TitleLabel.Text = string.upper(tostring(value))
end

function Section:SetVisible(value)
	self.Frame.Visible = value == true
end

function Tab:_columns()
	if self.Columns then
		return self.Columns
	end
	local row = create("Frame", {
		Name = "Columns",
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = self.Page,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	local function column(name, order)
		return create("Frame", {
			Name = name,
			LayoutOrder = order,
			Size = UDim2.new(0.5, -4, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = row,
		}, {
			create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}),
		})
	end
	self.Columns = {
		Left = column("Left", 1),
		Right = column("Right", 2),
		LeftCount = 0,
		RightCount = 0,
	}
	return self.Columns
end

function Tab:_addSideSection(name, side)
	if type(name) == "table" then
		name = name.Name or name.Title
	end
	name = tostring(name or side)
	local columns = self:_columns()
	local countKey = side .. "Count"
	columns[countKey] += 1

	local card = create("Frame", {
		Name = name,
		LayoutOrder = columns[countKey],
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Parent = columns[side],
	}, {
		corner(12),
		stroke(Theme.Stroke),
		padding(10, 10, 12, 10),
		create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})

	local header = create("Frame", {
		Name = "Header",
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Parent = card,
	})

	local title = create("TextLabel", {
		Name = "Title",
		Size = UDim2.new(1, 0, 1, -6),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = string.upper(name),
		TextColor3 = self.Window.Accent:Lerp(Theme.SubText, 0.45),
		TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Parent = header,
	})

	create("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = header,
	})

	return setmetatable({
		Window = self.Window,
		Name = name,
		Count = 0,
		Page = card,
		Scroller = self.Scroller or self.Page,
		Frame = card,
		TitleLabel = title,
	}, Section)
end

function Tab:AddLeftSection(name)
	return self:_addSideSection(name, "Left")
end

function Tab:AddRightSection(name)
	return self:_addSideSection(name, "Right")
end

function Tab:AddLabel(options)
	if type(options) ~= "table" then
		local label = create("TextLabel", {
			LayoutOrder = self:_next(),
			Size = UDim2.new(1, 0, 0, 16),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = options or "",
			TextColor3 = Theme.SubText,
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = self.Page,
		}, {padding(0, 2, 0, 2)})

		local object = {}
		function object:Set(value)
			label.Text = value
		end
		return object
	end

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 38),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = self.Page,
	}, {
		corner(10),
		stroke(Theme.Stroke),
		softGradient(),
		padding(10, 14, 10, 14),
		create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 3),
		}),
	})

	local title = create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or options.Text or "Label",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local description = create("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 14),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = options.Description or "",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = options.Description ~= nil and options.Description ~= "",
		Parent = frame,
	})

	local object = {}
	function object:Set(value)
		title.Text = value
	end
	function object:SetDescription(value)
		description.Text = value or ""
		description.Visible = value ~= nil and value ~= ""
	end
	return object
end

function Tab:AddButton(options)
	options = options or {}
	local frame = create("TextButton", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Button",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "›",
		TextColor3 = self.Window.Accent,
		TextSize = 18,
		Parent = frame,
	})

	bindHover(frame)

	frame.MouseButton1Click:Connect(function()
		frame.BackgroundColor3 = Theme.Element:Lerp(self.Window.Accent, 0.28)
		tween(frame, {BackgroundColor3 = Theme.ElementHover}, 0.25)
		if options.Callback then
			task.spawn(options.Callback)
		end
	end)
end

local function formatAccountAge(days)
	local years = math.floor(days / 365)
	local months = math.floor((days % 365) / 30)
	local rest = (days % 365) % 30
	return string.format("%dy %dm %dd  ·  %d days", years, months, rest, days)
end

local function createCard(tab, height)
	return create("Frame", {
		LayoutOrder = tab:_next(),
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = tab.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient(), padding(12, 14, 12, 14)})
end

function Tab:AddProfileCard()
	local player = Players.LocalPlayer
	local frame = createCard(self, 84)

	local avatar = create("ImageLabel", {
		Size = UDim2.fromOffset(60, 60),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Image = "",
		Parent = frame,
	}, {corner(30), stroke(Theme.Stroke:Lerp(self.Window.Accent, 0.4), 2)})

	create("TextLabel", {
		Position = UDim2.fromOffset(74, 2),
		Size = UDim2.new(1, -74, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = self.Window.Anonymous and "Anonymous" or player.DisplayName,
		TextColor3 = Theme.Text,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(74, 22),
		Size = UDim2.new(1, -74, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = self.Window.Anonymous and "@anonymous" or ("@" .. player.Name),
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(74, 40),
		Size = UDim2.new(1, -74, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = self.Window.Anonymous and "Account age: hidden" or ("Account age: " .. formatAccountAge(player.AccountAge)),
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and content and avatar.Parent and not self.Window.Anonymous then
			avatar.Image = content
		end
	end)

	return frame
end

function Tab:AddGameCard()
	local window = self.Window
	local frame = createCard(self, 108)

	create("ImageLabel", {
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150",
		Parent = frame,
	}, {corner(10), stroke(Theme.Stroke)})

	local nameLabel = create("TextLabel", {
		Position = UDim2.fromOffset(68, 4),
		Size = UDim2.new(1, -68, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = game.Name,
		TextColor3 = Theme.Text,
		TextSize = 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local countLabel = create("TextLabel", {
		Position = UDim2.fromOffset(68, 26),
		Size = UDim2.new(1, -68, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = "",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local track = create("Frame", {
		Position = UDim2.fromOffset(0, 70),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = frame,
	}, {corner(4)})

	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = window.Accent,
		BorderSizePixel = 0,
		Parent = track,
	}, {corner(4)})

	local function update()
		local current = #Players:GetPlayers()
		local maximum = math.max(Players.MaxPlayers, 1)
		countLabel.Text = string.format("%d / %d players", current, maximum)
		tween(fill, {Size = UDim2.new(math.clamp(current / maximum, 0, 1), 0, 1, 0)}, 0.3)
	end

	update()
	window:_connect(Players.PlayerAdded, function()
		task.defer(update)
	end)
	window:_connect(Players.PlayerRemoving, function()
		task.defer(update)
	end)

	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
		end)
		if ok and info and info.Name and nameLabel.Parent then
			nameLabel.Text = info.Name
		end
	end)

	return frame
end

function Tab:AddServerButtons()
	local window = self.Window
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")
	local player = Players.LocalPlayer

	self:AddButton({
		Name = "Rejoin Server",
		Callback = function()
			window:Notify({Title = "Rejoin", Content = "Rejoining the current server...", Duration = 3})
			local ok = pcall(function()
				if #Players:GetPlayers() <= 1 then
					TeleportService:Teleport(game.PlaceId, player)
				else
					TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
				end
			end)
			if not ok then
				window:Notify({Title = "Rejoin", Content = "Teleport failed.", Duration = 4})
			end
		end,
	})

	self:AddButton({
		Name = "Server Hop",
		Callback = function()
			window:Notify({Title = "Server Hop", Content = "Searching for a new server...", Duration = 3})
			local ok, list = pcall(function()
				local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
				local data = HttpService:JSONDecode(game:HttpGet(url))
				local found = {}
				for _, server in ipairs(data.data or {}) do
					if server.id ~= game.JobId and server.playing < server.maxPlayers then
						table.insert(found, server.id)
					end
				end
				return found
			end)
			if not ok or #list == 0 then
				window:Notify({Title = "Server Hop", Content = "No other server found.", Duration = 4})
				return
			end
			local teleported = pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(#list)], player)
			end)
			if not teleported then
				window:Notify({Title = "Server Hop", Content = "Teleport failed.", Duration = 4})
			end
		end,
	})
end

function Tab:AddChangeLogs(logs)
	self:AddSection("ChangeLogs")
	for _, entry in ipairs(logs or {}) do
		local lines = {}
		for _, change in ipairs(entry.Changes or {}) do
			table.insert(lines, "•  " .. change)
		end
		local title = entry.Version or "Update"
		if entry.Date then
			title = title .. "  ·  " .. entry.Date
		end
		self:AddLabel({Name = title, Description = table.concat(lines, "\n")})
	end
end

function Tab:AddHomeManager(options)
	options = options or {}
	self:AddSection("Player")
	self:AddProfileCard()
	self:AddSection("Game")
	self:AddGameCard()
	self:AddSection("Server")
	self:AddServerButtons()
	self:AddChangeLogs(options.ChangeLogs)
end

local function createKeybindCore(window, options, keycapProps, modeParent, hooks)
	local core = {
		Key = options.Default,
		Mode = options.Mode == "Hold" and "Hold" or "Toggle",
	}
	local listening = false
	local held = false

	local props = {
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 11,
	}
	for name, value in pairs(keycapProps) do
		props[name] = value
	end

	local keycap = create("TextButton", props, {
		corner(6),
		stroke(Theme.Stroke),
		padding(0, 10, 0, 10),
		create("UISizeConstraint", {MinSize = Vector2.new(34, 24)}),
	})
	local keycapStroke = keycap:FindFirstChildOfClass("UIStroke")

	local modeLabel
	if modeParent then
		modeLabel = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(50, 24),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = "",
			TextColor3 = Theme.SubText,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = modeParent,
		})
	end

	local function layout()
		if modeLabel then
			modeLabel.Position = UDim2.new(1, -(keycap.AbsoluteSize.X + 16), 0.5, 0)
		end
	end

	local function caption()
		if listening then
			return "..."
		end
		local text = keyLabel(core.Key)
		if not modeLabel and core.Mode == "Hold" then
			text = text .. " · hold"
		end
		return text
	end

	local function render()
		keycap.Text = caption()
		tween(keycapStroke, {Color = listening and window.Accent or Theme.Stroke}, 0.15)
		tween(keycap, {TextColor3 = listening and window.Accent or Theme.Text}, 0.15)
		if modeLabel then
			modeLabel.Text = string.lower(core.Mode)
			task.defer(layout)
		end
	end

	local function release()
		if held then
			held = false
			hooks.Release()
		end
	end

	function core.SetKey(newKey, fire)
		release()
		core.Key = newKey
		listening = false
		render()
		if fire then
			hooks.KeyChanged(newKey)
		end
	end

	function core.SetMode(newMode)
		release()
		core.Mode = newMode == "Hold" and "Hold" or "Toggle"
		render()
		hooks.ModeChanged(core.Mode)
	end

	function core.SetActive(active)
		tween(keycap, {BackgroundColor3 = active and Theme.Off or Theme.Background}, 0.15)
	end

	keycap:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	keycap.MouseButton1Click:Connect(function()
		listening = not listening
		render()
	end)

	keycap.MouseButton2Click:Connect(function()
		core.SetMode(core.Mode == "Toggle" and "Hold" or "Toggle")
		if options.OnModeChanged then
			task.spawn(options.OnModeChanged, core.Mode)
		end
	end)

	window:_connect(UserInputService.InputBegan, function(input, processed)
		if listening then
			if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
				core.SetKey(nil, true)
			elseif input.UserInputType == Enum.UserInputType.Keyboard then
				core.SetKey(input.KeyCode, true)
			elseif MouseNames[input.UserInputType] then
				core.SetKey(input.UserInputType, true)
			end
			return
		end
		if processed or not matchesKey(core.Key, input) then
			return
		end
		if core.Mode == "Hold" then
			held = true
		end
		hooks.Press(core.Mode)
	end)

	window:_connect(UserInputService.InputEnded, function(input)
		if held and matchesKey(core.Key, input) then
			release()
		end
	end)

	render()
	task.defer(layout)

	return core
end

local function buildColorPicker(window, page, frame, closedHeight, startColor, onChange)
	local boxHeight = 112
	local boxTop = closedHeight + 12
	local hueTop = boxTop + boxHeight + 10
	local hexTop = hueTop + 12 + 10
	local openHeight = hexTop + 26 + 12
	local dragging = nil
	local hue, sat, val = startColor:ToHSV()

	create("Frame", {
		Position = UDim2.fromOffset(0, closedHeight),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	})

	local box = create("Frame", {
		Position = UDim2.fromOffset(12, boxTop),
		Size = UDim2.new(1, -24, 0, boxHeight),
		BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
		BorderSizePixel = 0,
		Parent = frame,
	}, {corner(8)})

	create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = box,
	}, {
		corner(8),
		create("UIGradient", {
			Transparency = NumberSequence.new(0, 1),
			Rotation = 0,
		}),
	})

	create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BorderSizePixel = 0,
		Parent = box,
	}, {
		corner(8),
		create("UIGradient", {
			Transparency = NumberSequence.new(1, 0),
			Rotation = 90,
		}),
	})

	local boxCursor = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = box,
	}, {corner(6), stroke(Color3.fromRGB(255, 255, 255), 2)})

	local hueBar = create("Frame", {
		Position = UDim2.fromOffset(12, hueTop),
		Size = UDim2.new(1, -24, 0, 12),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = frame,
	}, {
		corner(6),
		create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
				ColorSequenceKeypoint.new(0.167, Color3.fromHSV(0.167, 1, 1)),
				ColorSequenceKeypoint.new(0.333, Color3.fromHSV(0.333, 1, 1)),
				ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
				ColorSequenceKeypoint.new(0.667, Color3.fromHSV(0.667, 1, 1)),
				ColorSequenceKeypoint.new(0.833, Color3.fromHSV(0.833, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
			}),
		}),
	})

	local hueCursor = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(8, 18),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = hueBar,
	}, {corner(4), stroke(Theme.Background, 2)})

	local hexBox = create("TextBox", {
		Position = UDim2.fromOffset(12, hexTop),
		Size = UDim2.new(1, -24, 0, 26),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		PlaceholderText = "#FFFFFF",
		PlaceholderColor3 = Theme.SubText,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	}, {corner(8), stroke(Theme.Stroke), padding(0, 10, 0, 10)})

	local function currentColor()
		return Color3.fromHSV(hue, sat, val)
	end

	local function render(fire, skipHex)
		local color = currentColor()
		box.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
		boxCursor.Position = UDim2.fromScale(sat, 1 - val)
		hueCursor.Position = UDim2.fromScale(hue, 0.5)
		if not skipHex then
			hexBox.Text = "#" .. color:ToHex():upper()
		end
		onChange(color, fire)
	end

	render(false)

	local function fromBox(input)
		sat = math.clamp((input.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
		val = 1 - math.clamp((input.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
		render(true)
	end

	local function fromHue(input)
		hue = math.clamp((input.Position.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
		render(true)
	end

	local function beginDrag(kind, input, handler)
		if isPress(input) then
			dragging = kind
			page.ScrollingEnabled = false
			handler(input)
		end
	end

	box.InputBegan:Connect(function(input)
		beginDrag("box", input, fromBox)
	end)

	hueBar.InputBegan:Connect(function(input)
		beginDrag("hue", input, fromHue)
	end)

	window:_connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			if dragging == "box" then
				fromBox(input)
			else
				fromHue(input)
			end
		end
	end)

	window:_connect(UserInputService.InputEnded, function(input)
		if dragging and isPress(input) then
			dragging = nil
			page.ScrollingEnabled = true
		end
	end)

	hexBox.FocusLost:Connect(function()
		local text = hexBox.Text:gsub("#", ""):gsub("%s", "")
		local ok, color = pcall(Color3.fromHex, text)
		if ok and color then
			hue, sat, val = color:ToHSV()
		end
		render(ok and color ~= nil)
	end)

	return {
		OpenHeight = openHeight,
		Get = currentColor,
		Set = function(color)
			hue, sat, val = color:ToHSV()
			render(true)
		end,
	}
end

function Tab:AddToggle(options)
	options = options or {}
	local window = self.Window
	local state = options.Default == true
	local closedHeight = 38
	local keybindObject
	local colorObject
	local page = self.Scroller or self.Page

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	})

	local label = create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -72, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Toggle",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local holder = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0.5, 0),
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = header,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
	})

	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = holder.AbsoluteSize.X
		label.Size = UDim2.new(1, -(72 + (width > 0 and width + 8 or 0)), 1, 0)
	end)

	local track = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(40, 22),
		BackgroundColor3 = state and window.Accent or Theme.Off,
		BorderSizePixel = 0,
		Parent = header,
	}, {corner(11), gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 200), 0)})

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = state and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = state and Theme.Background or Theme.SubText,
		BorderSizePixel = 0,
		Parent = track,
	}, {corner(9)})

	local function apply(value, fire)
		state = value
		window:_refreshKeybindList()
		tween(track, {BackgroundColor3 = state and window.Accent or Theme.Off}, 0.25)
		tween(knob, {Position = state and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)}, 0.25)
		tween(knob, {BackgroundColor3 = state and Theme.Background or Theme.SubText}, 0.25)
		if fire and options.Callback then
			task.spawn(options.Callback, state)
		end
	end

	bindHover(frame)

	header:SetAttribute("NoSound", true)

	header.MouseButton1Click:Connect(function()
		window:PlaySound(state and "off" or "on")
		apply(not state, true)
	end)

	local object = {}

	function object:Set(value)
		apply(value == true, true)
	end

	function object:Get()
		return state
	end

	function object:AddKeybind(keyOptions)
		if keybindObject then
			return keybindObject
		end
		keyOptions = keyOptions or {}
		local core = createKeybindCore(window, keyOptions, {LayoutOrder = 1, Parent = holder}, nil, {
			Press = function(mode)
				if mode == "Hold" then
					if not state then
						apply(true, true)
					end
				else
					apply(not state, true)
				end
			end,
			Release = function()
				if state then
					apply(false, true)
				end
			end,
			ModeChanged = function()
				window:_refreshKeybindList()
			end,
			KeyChanged = function(key)
				window:_refreshKeybindList()
				if keyOptions.OnChanged then
					task.spawn(keyOptions.OnChanged, key)
				end
			end,
		})
		if keyOptions.ShowInList ~= false then
			window:_registerKeybind({
				Name = options.Name or "Toggle",
				Key = function()
					return core.Key
				end,
				Mode = function()
					return core.Mode
				end,
				Active = function()
					return state
				end,
			})
		end
		keybindObject = {}
		function keybindObject:Set(newKey)
			core.SetKey(newKey, true)
		end
		function keybindObject:Get()
			return core.Key
		end
		function keybindObject:SetMode(newMode)
			core.SetMode(newMode)
		end
		function keybindObject:GetMode()
			return core.Mode
		end
		return keybindObject
	end

	function object:AddColorPicker(colorOptions)
		if colorObject then
			return colorObject
		end
		colorOptions = colorOptions or {}
		local startColor = colorOptions.Default or Color3.fromRGB(255, 255, 255)
		local open = false

		local swatch = create("TextButton", {
			LayoutOrder = 2,
			Size = UDim2.fromOffset(30, 18),
			BackgroundColor3 = startColor,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = holder,
		}, {corner(6), stroke(Theme.Stroke)})

		local picker = buildColorPicker(window, self.Page or page, frame, closedHeight, startColor, function(color, fire)
			swatch.BackgroundColor3 = color
			if fire and colorOptions.Callback then
				task.spawn(colorOptions.Callback, color)
			end
		end)

		swatch.MouseButton1Click:Connect(function()
			open = not open
			tween(frame, {Size = UDim2.new(1, 0, 0, open and picker.OpenHeight or closedHeight)}, 0.3)
		end)

		colorObject = {}
		function colorObject:Set(color)
			picker.Set(color)
		end
		function colorObject:Get()
			return picker.Get()
		end
		return colorObject
	end

	if options.Keybind then
		object:AddKeybind(options.Keybind)
	end
	if options.ColorPicker then
		object:AddColorPicker(options.ColorPicker)
	end

	return object
end

function Tab:AddSlider(options)
	options = options or {}
	local window = self.Window
	local page = self.Page
	local scroller = self.Scroller or self.Page
	local min = options.Min or 0
	local max = options.Max or 100
	local increment = options.Increment or 1
	local suffix = options.Suffix or ""
	local value = math.clamp(options.Default or min, min, max)

	local decimals = 0
	local fraction = tostring(increment):match("%.(%d+)")
	if fraction then
		decimals = #fraction
	end
	local numberFormat = "%." .. decimals .. "f"

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -110, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Slider",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(90, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "",
		TextColor3 = window.Accent,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})

	local editBox = create("TextBox", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 5),
		Size = UDim2.fromOffset(74, 24),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		ZIndex = 5,
		Parent = frame,
	}, {corner(6), stroke(Theme.Stroke:Lerp(window.Accent, 0.6)), padding(0, 8, 0, 8)})

	local track = create("Frame", {
		Position = UDim2.new(0, 14, 0, 35),
		Size = UDim2.new(1, -28, 0, 6),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	}, {corner(3)})

	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = window.Accent,
		BorderSizePixel = 0,
		Parent = track,
	}, {corner(3), gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170), 0)})

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = track,
	}, {corner(7), stroke(window.Accent, 2)})

	local targetRatio = 0
	local shownRatio = 0

	local function renderRatio()
		fill.Size = UDim2.fromScale(shownRatio, 1)
		knob.Position = UDim2.fromScale(shownRatio, 0.5)
	end

	local function setValue(raw, fire, instant)
		local previous = value
		local stepped = math.clamp(math.floor(raw / increment + 0.5) * increment, min, max)
		value = tonumber(string.format(numberFormat, stepped))
		targetRatio = (value - min) / (max - min)
		if instant then
			shownRatio = targetRatio
			renderRatio()
		end
		valueLabel.Text = string.format(numberFormat, value) .. suffix
		if fire and value ~= previous and options.Callback then
			task.spawn(options.Callback, value)
		end
	end

	setValue(value, false, true)

	window:_connect(RunService.RenderStepped, function(dt)
		if shownRatio == targetRatio then
			return
		end
		shownRatio = shownRatio + (targetRatio - shownRatio) * (1 - math.exp(-dt * 20))
		if math.abs(targetRatio - shownRatio) < 0.0005 then
			shownRatio = targetRatio
		end
		renderRatio()
	end)

	local sliding = false

	local function fromInput(input)
		local ratio = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		setValue(min + (max - min) * ratio, true)
	end

	local editing = false
	local valueTouched = nil
	local lastPress = 0
	local filtering = false

	local function beginEdit()
		if editing then
			return
		end
		editing = true
		editBox.Text = string.format(numberFormat, value)
		valueLabel.Visible = false
		editBox.Visible = true
		editBox:CaptureFocus()
		task.defer(function()
			editBox.SelectionStart = 1
			editBox.CursorPosition = #editBox.Text + 1
		end)
	end

	local function endEdit(commit)
		if not editing then
			return
		end
		editing = false
		editBox.Visible = false
		valueLabel.Visible = true
		if commit then
			local number = tonumber((editBox.Text:gsub("[^%d%.%-]", "")))
			if number then
				setValue(number, true)
			end
		end
	end

	editBox:GetPropertyChangedSignal("Text"):Connect(function()
		if filtering then
			return
		end
		local cleaned = editBox.Text:gsub("[^%d%.%-]", "")
		if cleaned ~= editBox.Text then
			filtering = true
			editBox.Text = cleaned
			filtering = false
		end
	end)

	editBox.FocusLost:Connect(function(enterPressed, input)
		endEdit(not (input and input.KeyCode == Enum.KeyCode.Escape))
	end)

	editBox.InputBegan:Connect(function(input)
		if isPress(input) then
			valueTouched = input
		end
	end)

	valueLabel.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		valueTouched = input
		local now = os.clock()
		if now - lastPress < 0.4 then
			lastPress = 0
			beginEdit()
		else
			lastPress = now
		end
	end)

	frame.InputBegan:Connect(function(input)
		if isPress(input) then
			task.defer(function()
				local skip = valueTouched == input
				valueTouched = nil
				if skip or editing or input.UserInputState == Enum.UserInputState.End then
					return
				end
				sliding = true
				scroller.ScrollingEnabled = false
				tween(knob, {Size = UDim2.fromOffset(18, 18)}, 0.15)
				fromInput(input)
			end)
		end
	end)

	window:_connect(UserInputService.InputChanged, function(input)
		if sliding and isMove(input) then
			fromInput(input)
		end
	end)

	window:_connect(UserInputService.InputEnded, function(input)
		valueTouched = nil
		if sliding and isPress(input) then
			sliding = false
			scroller.ScrollingEnabled = true
			tween(knob, {Size = UDim2.fromOffset(14, 14)}, 0.15)
		end
	end)

	local object = {}
	function object:Set(newValue)
		setValue(newValue, true)
	end
	function object:Get()
		return value
	end
	return object
end

function Tab:AddDropdown(options)
	options = options or {}
	local list = options.Options or {}
	local selected = options.Default
	local open = false
	local closedHeight = 38
	local openHeight = closedHeight + 8 + #list * 30

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundTransparency = 1,
		Text = "",
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.5, -14, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Dropdown",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0.5, -40, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = selected ~= nil and tostring(selected) or "Select",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})

	local arrow = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "›",
		TextColor3 = Theme.SubText,
		TextSize = 18,
		Parent = header,
	})

	create("Frame", {
		Position = UDim2.fromOffset(0, closedHeight),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	})

	local buttons = {}

	local function refresh()
		for option, button in pairs(buttons) do
			button.TextColor3 = option == selected and self.Window.Accent or Theme.SubText
		end
		valueLabel.Text = selected ~= nil and tostring(selected) or "Select"
	end

	local function toggle(value)
		open = value
		tween(frame, {Size = UDim2.new(1, 0, 0, open and openHeight or closedHeight)}, 0.3)
		tween(arrow, {Rotation = open and 90 or 0}, 0.3)
	end

	for index, option in ipairs(list) do
		local button = create("TextButton", {
			Position = UDim2.fromOffset(6, closedHeight + 6 + (index - 1) * 30),
			Size = UDim2.new(1, -12, 0, 28),
			BackgroundColor3 = Theme.Element:Lerp(self.Window.Accent, 0.18),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Font = Enum.Font.Gotham,
			Text = tostring(option),
			TextColor3 = Theme.SubText,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		}, {corner(8), padding(0, 0, 0, 10)})

		button.MouseEnter:Connect(function()
			tween(button, {BackgroundTransparency = 0}, 0.1)
		end)

		button.MouseLeave:Connect(function()
			tween(button, {BackgroundTransparency = 1}, 0.1)
		end)

		button.MouseButton1Click:Connect(function()
			selected = option
			refresh()
			toggle(false)
			if options.Callback then
				task.spawn(options.Callback, option)
			end
		end)

		buttons[option] = button
	end

	refresh()

	header.MouseButton1Click:Connect(function()
		toggle(not open)
	end)

	local object = {}
	function object:Set(value)
		selected = value
		refresh()
		if options.Callback then
			options.Callback(value)
		end
	end
	function object:Get()
		return selected
	end
	return object
end

function Tab:AddMultiDropdown(options)
	options = options or {}
	local list = options.Options or {}
	local chosen = {}
	local open = false
	local closedHeight = 38
	local openHeight = closedHeight + 8 + #list * 30

	for _, value in ipairs(options.Default or {}) do
		chosen[value] = true
	end

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundTransparency = 1,
		Text = "",
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.5, -14, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Multi Dropdown",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0.5, -40, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "None",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})

	local arrow = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "›",
		TextColor3 = Theme.SubText,
		TextSize = 18,
		Parent = header,
	})

	create("Frame", {
		Position = UDim2.fromOffset(0, closedHeight),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	})

	local rows = {}

	local function getList()
		local result = {}
		for _, option in ipairs(list) do
			if chosen[option] then
				table.insert(result, option)
			end
		end
		return result
	end

	local function summary()
		local result = getList()
		if #result == 0 then
			return "None"
		end
		if #result > 2 then
			return #result .. " selected"
		end
		local names = {}
		for _, option in ipairs(result) do
			table.insert(names, tostring(option))
		end
		return table.concat(names, ", ")
	end

	local function paint(option, animate)
		local row = rows[option]
		local on = chosen[option] == true
		local duration = animate and 0.16 or 0
		tween(row.Label, {TextColor3 = on and Theme.Text or Theme.SubText}, duration)
		tween(row.BoxStroke, {Color = on and self.Window.Accent or Theme.Off}, duration)
		tween(row.Fill, {
			Size = on and UDim2.fromOffset(10, 10) or UDim2.fromOffset(0, 0),
			BackgroundTransparency = on and 0 or 1,
		}, animate and 0.2 or 0, Enum.EasingStyle.Back)
	end

	local function refresh(animate)
		for _, option in ipairs(list) do
			paint(option, animate)
		end
		valueLabel.Text = summary()
		valueLabel.TextColor3 = #getList() > 0 and Theme.Text or Theme.SubText
	end

	local function fire()
		if options.Callback then
			task.spawn(options.Callback, getList())
		end
	end

	local function toggle(value)
		open = value
		tween(frame, {Size = UDim2.new(1, 0, 0, open and openHeight or closedHeight)}, 0.3)
		tween(arrow, {Rotation = open and 90 or 0}, 0.3)
	end

	for index, option in ipairs(list) do
		local button = create("TextButton", {
			Position = UDim2.fromOffset(6, closedHeight + 6 + (index - 1) * 30),
			Size = UDim2.new(1, -12, 0, 28),
			BackgroundColor3 = Theme.Element:Lerp(self.Window.Accent, 0.18),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = frame,
		}, {corner(8)})

		local label = create("TextLabel", {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -44, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = tostring(option),
			TextColor3 = Theme.SubText,
			TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = button,
		})

		local boxStroke = create("UIStroke", {
			Color = Theme.Off,
			Thickness = 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})

		local box = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = button,
		}, {corner(5), boxStroke})

		local fill = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = self.Window.Accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = box,
		}, {corner(3)})

		rows[option] = {Label = label, BoxStroke = boxStroke, Fill = fill}

		button.MouseEnter:Connect(function()
			tween(button, {BackgroundTransparency = 0}, 0.1)
		end)

		button.MouseLeave:Connect(function()
			tween(button, {BackgroundTransparency = 1}, 0.1)
		end)

		button.MouseButton1Click:Connect(function()
			chosen[option] = not chosen[option] or nil
			paint(option, true)
			valueLabel.Text = summary()
			valueLabel.TextColor3 = #getList() > 0 and Theme.Text or Theme.SubText
			fire()
		end)
	end

	refresh(false)

	header.MouseButton1Click:Connect(function()
		toggle(not open)
	end)

	local object = {}
	function object:Set(values)
		chosen = {}
		for _, value in ipairs(values or {}) do
			chosen[value] = true
		end
		refresh(true)
		fire()
	end
	function object:Get()
		return getList()
	end
	function object:Has(option)
		return chosen[option] == true
	end
	return object
end

function Tab:AddSearchDropdown(options)
	options = options or {}
	local list = options.Options or {}
	local selected = options.Default
	local open = false
	local closedHeight = 38
	local rowHeight = 30
	local maxRows = options.MaxRows or 5
	local searchTop = closedHeight + 6
	local listTop = searchTop + 28 + 6
	local visibleCount = 0
	local rows = {}

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundTransparency = 1,
		Text = "",
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.5, -14, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Search Dropdown",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0.5, -40, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "Select",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})

	local arrow = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "›",
		TextColor3 = Theme.SubText,
		TextSize = 18,
		Parent = header,
	})

	create("Frame", {
		Position = UDim2.fromOffset(0, closedHeight),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	})

	local searchStroke = stroke(Theme.Stroke)

	local searchBox = create("TextBox", {
		Position = UDim2.fromOffset(6, searchTop),
		Size = UDim2.new(1, -12, 0, 28),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		PlaceholderText = "Search...",
		PlaceholderColor3 = Theme.SubText,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	}, {corner(8), searchStroke, padding(0, 10, 0, 10)})

	local listFrame = create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, listTop),
		Size = UDim2.new(1, 0, 0, rowHeight),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Off,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = frame,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		padding(0, 8, 0, 6),
	})

	local emptyLabel = create("TextLabel", {
		Position = UDim2.fromOffset(0, listTop),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "No results",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		Visible = false,
		Parent = frame,
	})

	searchBox.Focused:Connect(function()
		tween(searchStroke, {Color = self.Window.Accent}, 0.15)
	end)

	searchBox.FocusLost:Connect(function()
		tween(searchStroke, {Color = Theme.Stroke}, 0.15)
	end)

	local function shownRows()
		return math.max(1, math.min(visibleCount, maxRows))
	end

	local function openHeight()
		return listTop + shownRows() * rowHeight + 4
	end

	local function resize()
		tween(listFrame, {Size = UDim2.new(1, 0, 0, shownRows() * rowHeight)}, 0.2)
		if open then
			tween(frame, {Size = UDim2.new(1, 0, 0, openHeight())}, 0.2)
		end
	end

	local function refresh()
		for _, row in ipairs(rows) do
			local on = row.Option == selected
			tween(row.Label, {TextColor3 = on and self.Window.Accent or Theme.SubText}, 0.12)
			tween(row.Dot, {BackgroundTransparency = on and 0 or 1}, 0.12)
		end
		valueLabel.Text = selected ~= nil and tostring(selected) or "Select"
		valueLabel.TextColor3 = selected ~= nil and Theme.Text or Theme.SubText
	end

	local function applyFilter()
		local needle = string.lower(searchBox.Text)
		visibleCount = 0
		for _, row in ipairs(rows) do
			local match = needle == "" or string.find(string.lower(row.Text), needle, 1, true) ~= nil
			row.Button.Visible = match
			if match then
				visibleCount += 1
			end
		end
		emptyLabel.Visible = visibleCount == 0
		listFrame.Visible = visibleCount > 0
		listFrame.CanvasPosition = Vector2.new(0, 0)
		resize()
	end

	local function toggle(value)
		open = value
		tween(frame, {Size = UDim2.new(1, 0, 0, open and openHeight() or closedHeight)}, 0.3)
		tween(arrow, {Rotation = open and 90 or 0}, 0.3)
		if not open then
			searchBox:ReleaseFocus()
			searchBox.Text = ""
		end
	end

	local function fire()
		if options.Callback then
			task.spawn(options.Callback, selected)
		end
	end

	local function build()
		for _, row in ipairs(rows) do
			row.Button:Destroy()
		end
		rows = {}
		for index, option in ipairs(list) do
			local button = create("TextButton", {
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = Theme.Element:Lerp(self.Window.Accent, 0.18),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Parent = listFrame,
			}, {corner(8)})

			local label = create("TextLabel", {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -30, 1, 0),
				BackgroundTransparency = 1,
				Font = Enum.Font.Gotham,
				Text = tostring(option),
				TextColor3 = Theme.SubText,
				TextSize = 12,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = button,
			})

			local dot = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(6, 6),
				BackgroundColor3 = self.Window.Accent,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Parent = button,
			}, {corner(3)})

			button.MouseEnter:Connect(function()
				tween(button, {BackgroundTransparency = 0}, 0.1)
			end)

			button.MouseLeave:Connect(function()
				tween(button, {BackgroundTransparency = 1}, 0.1)
			end)

			button.MouseButton1Click:Connect(function()
				selected = option
				refresh()
				toggle(false)
				fire()
			end)

			table.insert(rows, {Option = option, Text = tostring(option), Button = button, Label = label, Dot = dot})
		end
		refresh()
		applyFilter()
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(applyFilter)

	header.MouseButton1Click:Connect(function()
		toggle(not open)
	end)

	build()

	local object = {}
	function object:Set(value)
		selected = value
		refresh()
		fire()
	end
	function object:Get()
		return selected
	end
	function object:SetOptions(newList)
		list = newList or {}
		local found = false
		for _, option in ipairs(list) do
			if option == selected then
				found = true
				break
			end
		end
		if not found then
			selected = nil
		end
		build()
	end
	return object
end

function Tab:AddColorPicker(options)
	options = options or {}
	local window = self.Window
	local closedHeight = 38
	local open = false
	local startColor = options.Default or Color3.fromRGB(255, 255, 255)

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, closedHeight),
		BackgroundTransparency = 1,
		Text = "",
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -80, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Color",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(34, 18),
		BackgroundColor3 = startColor,
		BorderSizePixel = 0,
		Parent = header,
	}, {corner(6), stroke(Theme.Stroke)})

	local picker = buildColorPicker(window, self.Scroller or self.Page, frame, closedHeight, startColor, function(color, fire)
		swatch.BackgroundColor3 = color
		if fire and options.Callback then
			task.spawn(options.Callback, color)
		end
	end)

	local function toggle(value)
		open = value
		tween(frame, {Size = UDim2.new(1, 0, 0, open and picker.OpenHeight or closedHeight)}, 0.3)
	end

	header.MouseButton1Click:Connect(function()
		toggle(not open)
	end)

	local object = {}
	function object:Set(color)
		picker.Set(color)
	end
	function object:Get()
		return picker.Get()
	end
	return object
end

function Tab:AddGradientColorPicker(options)
	options = options or {}
	local window = self.Window
	local page = self.Scroller or self.Page
	local maxStops = options.MaxStops or 8
	local headerHeight = 38
	local barTop = 50
	local barHeight = 20
	local markerTop = barTop + barHeight + 3
	local markerHeight = 18
	local buttonsTop = markerTop + markerHeight + 10
	local rotationTop = buttonsTop + 24 + 10
	local trackTop = rotationTop + 22
	local sectionHeight = trackTop + 20

	local stops
	local selected
	local picker
	local suppress = false
	local dragStop = nil
	local draggingRotation = false
	local rotation = math.floor((options.Rotation or 0) % 360)
	local open = false

	local function parseStops(value)
		local result = {}
		if typeof(value) == "ColorSequence" then
			for _, keypoint in ipairs(value.Keypoints) do
				table.insert(result, {Time = keypoint.Time, Color = keypoint.Value})
			end
		elseif type(value) == "table" and #value >= 2 then
			for index, color in ipairs(value) do
				table.insert(result, {Time = (index - 1) / (#value - 1), Color = color})
			end
		else
			result = {
				{Time = 0, Color = Color3.fromRGB(255, 255, 255)},
				{Time = 1, Color = Color3.fromRGB(110, 110, 110)},
			}
		end
		return result
	end

	stops = parseStops(options.Default)

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, headerHeight),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, headerHeight),
		BackgroundTransparency = 1,
		Text = "",
		Parent = frame,
	})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -80, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Gradient",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(34, 18),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = header,
	}, {corner(6), stroke(Theme.Stroke)})
	local swatchGradient = create("UIGradient", {Parent = swatch})

	create("Frame", {
		Position = UDim2.fromOffset(0, headerHeight),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = frame,
	})

	local bar = create("Frame", {
		Position = UDim2.fromOffset(12, barTop),
		Size = UDim2.new(1, -24, 0, barHeight),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = frame,
	}, {corner(6), stroke(Theme.Stroke)})
	local barGradient = create("UIGradient", {Parent = bar})

	local markerHolder = create("Frame", {
		Position = UDim2.fromOffset(12, markerTop),
		Size = UDim2.new(1, -24, 0, markerHeight),
		BackgroundTransparency = 1,
		Parent = frame,
	})

	local buttonRow = create("Frame", {
		Position = UDim2.fromOffset(12, buttonsTop),
		Size = UDim2.new(1, -24, 0, 24),
		BackgroundTransparency = 1,
		Parent = frame,
	})

	local function makeButton(text, position, size, callback)
		local button = create("TextButton", {
			Position = position,
			Size = size,
			BackgroundColor3 = Theme.Background,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			Text = text,
			TextColor3 = Theme.Text,
			TextSize = 12,
			Parent = buttonRow,
		}, {corner(8), stroke(Theme.Stroke)})
		button.MouseEnter:Connect(function()
			tween(button, {BackgroundColor3 = Theme.ElementHover}, 0.12)
		end)
		button.MouseLeave:Connect(function()
			tween(button, {BackgroundColor3 = Theme.Background}, 0.12)
		end)
		button.MouseButton1Click:Connect(callback)
		return button
	end

	create("TextLabel", {
		Position = UDim2.fromOffset(12, rotationTop),
		Size = UDim2.new(1, -24, 0, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = "Rotation",
		TextColor3 = Theme.SubText,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local rotationValue = create("TextLabel", {
		Position = UDim2.fromOffset(12, rotationTop),
		Size = UDim2.new(1, -24, 0, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})

	local rotationHit = create("Frame", {
		Position = UDim2.fromOffset(12, trackTop - 7),
		Size = UDim2.new(1, -24, 0, 20),
		BackgroundTransparency = 1,
		Parent = frame,
	})

	local track = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
		Parent = rotationHit,
	}, {corner(3)})

	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	}, {corner(3)})

	local thumb = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = track,
	}, {corner(7), stroke(Theme.Background, 2)})

	local function sequence()
		local keypoints = {}
		for _, stop in ipairs(stops) do
			table.insert(keypoints, ColorSequenceKeypoint.new(stop.Time, stop.Color))
		end
		return ColorSequence.new(keypoints)
	end

	local function findIndex(stop)
		for index, value in ipairs(stops) do
			if value == stop then
				return index
			end
		end
		return nil
	end

	local function refresh(fire)
		local result = sequence()
		barGradient.Color = result
		swatchGradient.Color = result
		swatchGradient.Rotation = rotation
		rotationValue.Text = rotation .. "°"
		fill.Size = UDim2.fromScale(rotation / 360, 1)
		thumb.Position = UDim2.fromScale(rotation / 360, 0.5)
		for _, stop in ipairs(stops) do
			local isSelected = stop == selected
			stop.Marker.Position = UDim2.new(stop.Time, 0, 0, 0)
			stop.Marker.BackgroundColor3 = stop.Color
			stop.Marker.ZIndex = isSelected and 3 or 2
			stop.Border.Color = isSelected and Color3.fromRGB(255, 255, 255) or Theme.SubText
			stop.Border.Thickness = isSelected and 2 or 1
		end
		if fire and options.Callback then
			task.spawn(options.Callback, result, rotation)
		end
	end

	local function selectStop(stop)
		selected = stop
		if picker then
			suppress = true
			picker.Set(stop.Color)
			suppress = false
		end
		refresh(false)
	end

	local function beginStopDrag(stop)
		local index = findIndex(stop)
		if index and index > 1 and index < #stops then
			dragStop = stop
			page.ScrollingEnabled = false
		end
	end

	local function createMarker(stop)
		local marker = create("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(16, markerHeight),
			BackgroundColor3 = stop.Color,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			ZIndex = 2,
			Parent = markerHolder,
		}, {corner(5)})
		local border = stroke(Theme.SubText, 1)
		border.Parent = marker
		stop.Marker = marker
		stop.Border = border
		marker.InputBegan:Connect(function(input)
			if isPress(input) then
				selectStop(stop)
				beginStopDrag(stop)
			end
		end)
	end

	for _, stop in ipairs(stops) do
		createMarker(stop)
	end
	selected = stops[1]

	local function colorAt(time)
		for index = 1, #stops - 1 do
			local first = stops[index]
			local second = stops[index + 1]
			if time >= first.Time and time <= second.Time then
				local span = second.Time - first.Time
				local alpha = span > 0 and (time - first.Time) / span or 0
				return first.Color:Lerp(second.Color, alpha)
			end
		end
		return stops[#stops].Color
	end

	local function addStop(time)
		if #stops >= maxStops then
			return nil
		end
		if not time then
			local bestIndex = 1
			local bestGap = -1
			for index = 1, #stops - 1 do
				local gap = stops[index + 1].Time - stops[index].Time
				if gap > bestGap then
					bestGap = gap
					bestIndex = index
				end
			end
			time = (stops[bestIndex].Time + stops[bestIndex + 1].Time) / 2
		end
		time = math.clamp(time, 0.02, 0.98)
		for _, existing in ipairs(stops) do
			if math.abs(existing.Time - time) < 0.02 then
				return nil
			end
		end
		local stop = {Time = time, Color = colorAt(time)}
		table.insert(stops, stop)
		table.sort(stops, function(a, b)
			return a.Time < b.Time
		end)
		createMarker(stop)
		selectStop(stop)
		refresh(true)
		return stop
	end

	local function removeStop()
		if #stops <= 2 or not selected then
			return
		end
		local index = findIndex(selected)
		if not index then
			return
		end
		selected.Marker:Destroy()
		table.remove(stops, index)
		stops[1].Time = 0
		stops[#stops].Time = 1
		selectStop(stops[math.min(index, #stops)])
		refresh(true)
	end

	makeButton("Add stop", UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -4, 1, 0), function()
		addStop(nil)
	end)
	makeButton("Remove stop", UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -4, 1, 0), function()
		removeStop()
	end)

	picker = buildColorPicker(window, page, frame, sectionHeight, selected.Color, function(color, fire)
		if not fire or suppress or not selected then
			return
		end
		selected.Color = color
		refresh(true)
	end)

	local function setRotation(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		rotation = math.floor(alpha * 360 + 0.5)
		refresh(true)
	end

	bar.InputBegan:Connect(function(input)
		if isPress(input) then
			local time = (input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X
			local stop = addStop(time)
			if stop then
				beginStopDrag(stop)
			end
		end
	end)

	rotationHit.InputBegan:Connect(function(input)
		if isPress(input) then
			draggingRotation = true
			page.ScrollingEnabled = false
			setRotation(input)
		end
	end)

	window:_connect(UserInputService.InputChanged, function(input)
		if not isMove(input) then
			return
		end
		if dragStop then
			local index = findIndex(dragStop)
			if index and index > 1 and index < #stops then
				local time = (input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X
				local low = stops[index - 1].Time + 0.02
				local high = math.max(low, stops[index + 1].Time - 0.02)
				dragStop.Time = math.clamp(time, low, high)
				refresh(true)
			end
		elseif draggingRotation then
			setRotation(input)
		end
	end)

	window:_connect(UserInputService.InputEnded, function(input)
		if (dragStop or draggingRotation) and isPress(input) then
			dragStop = nil
			draggingRotation = false
			page.ScrollingEnabled = true
		end
	end)

	header.MouseButton1Click:Connect(function()
		open = not open
		tween(frame, {Size = UDim2.new(1, 0, 0, open and picker.OpenHeight or headerHeight)}, 0.3)
	end)

	refresh(false)

	local object = {}
	function object:Get()
		return sequence(), rotation
	end
	function object:Set(value, newRotation)
		for _, stop in ipairs(stops) do
			stop.Marker:Destroy()
		end
		stops = parseStops(value)
		for _, stop in ipairs(stops) do
			createMarker(stop)
		end
		if newRotation then
			rotation = math.floor(newRotation % 360)
		end
		selectStop(stops[1])
		refresh(true)
	end
	return object
end

function Tab:AddTextBox(options)
	options = options or {}
	local numeric = options.Numeric == true
	local live = options.Live == true
	local sanitizing = false
	local current
	if numeric then
		current = tonumber(options.Default)
	else
		current = options.Default and tostring(options.Default) or ""
	end

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	local boxWidth = options.Width or 170

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -(boxWidth + 30), 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Textbox",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})

	local boxStroke = stroke(Theme.Stroke)
	local box = create("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(boxWidth, 26),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClearTextOnFocus = options.ClearOnFocus == true,
		ClipsDescendants = true,
		Font = Enum.Font.Gotham,
		PlaceholderText = options.Placeholder or "Type here...",
		PlaceholderColor3 = Theme.SubText,
		Text = current ~= nil and tostring(current) or "",
		TextColor3 = Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	}, {corner(8), boxStroke, padding(0, 10, 0, 10)})

	local function sanitize(text)
		local negative = text:sub(1, 1) == "-"
		local digits = text:gsub("[^%d%.]", "")
		local first = digits:find(".", 1, true)
		if first then
			digits = digits:sub(1, first) .. digits:sub(first + 1):gsub("%.", "")
		end
		return (negative and "-" or "") .. digits
	end

	local function clampNumber(number)
		if options.Min then
			number = math.max(number, options.Min)
		end
		if options.Max then
			number = math.min(number, options.Max)
		end
		return number
	end

	local function commit(enterPressed)
		if numeric then
			local number = tonumber(box.Text)
			if number == nil then
				box.Text = current ~= nil and tostring(current) or ""
				return
			end
			number = clampNumber(number)
			current = number
			box.Text = tostring(number)
		else
			current = box.Text
		end
		if options.Callback then
			task.spawn(options.Callback, current, enterPressed)
		end
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if sanitizing then
			return
		end
		local text = box.Text
		local fixed = text
		if numeric then
			fixed = sanitize(fixed)
		end
		if options.MaxLength and #fixed > options.MaxLength then
			fixed = fixed:sub(1, options.MaxLength)
		end
		if fixed ~= text then
			sanitizing = true
			box.Text = fixed
			sanitizing = false
		end
		if live and options.Callback then
			if numeric then
				local number = tonumber(fixed)
				if number then
					task.spawn(options.Callback, clampNumber(number), false)
				end
			else
				task.spawn(options.Callback, fixed, false)
			end
		end
	end)

	box.Focused:Connect(function()
		self.Window:PlaySound("click")
		tween(boxStroke, {Color = Theme.Stroke:Lerp(self.Window.Accent, 0.6)}, 0.15)
	end)

	box.FocusLost:Connect(function(enterPressed)
		tween(boxStroke, {Color = Theme.Stroke}, 0.15)
		commit(enterPressed)
	end)

	bindHover(frame)

	local object = {}
	function object:Set(value)
		box.Text = value ~= nil and tostring(value) or ""
		commit(false)
	end
	function object:Get()
		return current
	end
	function object:SetPlaceholder(text)
		box.PlaceholderText = text or ""
	end
	return object
end

function Tab:AddKeybind(options)
	options = options or {}
	local state = false
	local core

	local frame = create("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = self.Page,
	}, {corner(10), stroke(Theme.Stroke), softGradient()})

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -150, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = options.Name or "Keybind",
		TextColor3 = Theme.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local function setState(value)
		if state == value then
			return
		end
		state = value
		core.SetActive(state)
		self.Window:_refreshKeybindList()
		if options.Callback then
			task.spawn(options.Callback, state)
		end
	end

	core = createKeybindCore(self.Window, options, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Parent = frame,
	}, frame, {
		Press = function(mode)
			if mode == "Hold" then
				setState(true)
			else
				setState(not state)
			end
		end,
		Release = function()
			setState(false)
		end,
		ModeChanged = function()
			setState(false)
			self.Window:_refreshKeybindList()
		end,
		KeyChanged = function(key)
			self.Window:_refreshKeybindList()
			if options.OnChanged then
				task.spawn(options.OnChanged, key)
			end
		end,
	})

	if options.ShowInList ~= false then
		self.Window:_registerKeybind({
			Name = options.Name or "Keybind",
			Key = function()
				return core.Key
			end,
			Mode = function()
				return core.Mode
			end,
			Active = function()
				return state
			end,
		})
	end

	bindHover(frame)

	local object = {}
	function object:Set(newKey)
		core.SetKey(newKey, true)
	end
	function object:Get()
		return core.Key
	end
	function object:GetState()
		return state
	end
	function object:SetMode(newMode)
		core.SetMode(newMode)
	end
	function object:GetMode()
		return core.Mode
	end
	return object
end

function Tab:AddSettingManager(options)
	options = options or {}
	local window = self.Window
	if options.Section ~= false then
		self:AddSection(options.Name or "Settings")
	end
	local themeDropdown = self:AddDropdown({
		Name = options.ThemeName or "Theme",
		Options = Sora:GetThemes(),
		Default = window.ThemeName,
		Callback = function(value)
			window:SetTheme(value)
			if options.OnThemeChanged then
				options.OnThemeChanged(value)
			end
		end,
	})
	local positionDropdown
	if options.NotificationPosition ~= false then
		positionDropdown = self:AddDropdown({
			Name = options.NotificationPositionName or "Notification position",
			Options = Sora:GetNotificationPositions(),
			Default = window.NotifyPosition,
			Callback = function(value)
				if window:SetNotificationPosition(value) then
					window:Notify({Title = "Notifications", Content = "Position: " .. value, Duration = 2.5})
				end
			end,
		})
	end
	local visible = window.Watermark ~= nil and window.Watermark.Frame.Visible
	local watermarkToggle = self:AddToggle({
		Name = options.WatermarkName or "Show Watermark",
		Default = visible,
		Callback = function(value)
			window:SetWatermarkVisible(value)
		end,
	})
	if options.TestNotification ~= false then
		self:AddButton({
			Name = options.TestNotificationName or "Send notification",
			Callback = function()
				window:Notify({
					Title = options.NotificationTitle or window.Title,
					Content = options.NotificationContent or "This is a test notification.",
					Duration = options.NotificationDuration or 4,
				})
			end,
		})
	end
	return {Theme = themeDropdown, Watermark = watermarkToggle, NotificationPosition = positionDropdown}
end

do
	local HttpService = game:GetService("HttpService")

	local function register(window, flag, kind, object)
		if flag and object then
			window.Flags[flag] = {Kind = kind, Object = object}
		end
	end

	local function wrap(name, kind)
		local original = Tab[name]
		Tab[name] = function(self, options)
			local object = original(self, options)
			local flag = type(options) == "table" and options.Flag or nil
			if flag then
				register(self.Window, flag, kind, object)
			end
			if kind == "Toggle" then
				local window = self.Window
				local addKeybind = object.AddKeybind
				local addColorPicker = object.AddColorPicker
				function object:AddKeybind(keyOptions)
					local keybind = addKeybind(self, keyOptions)
					local keyFlag = (keyOptions and keyOptions.Flag) or (flag and flag .. "_Keybind")
					register(window, keyFlag, "Keybind", keybind)
					return keybind
				end
				function object:AddColorPicker(colorOptions)
					local picker = addColorPicker(self, colorOptions)
					local colorFlag = (colorOptions and colorOptions.Flag) or (flag and flag .. "_Color")
					register(window, colorFlag, "ColorPicker", picker)
					return picker
				end
				if options and options.Keybind then
					object:AddKeybind(options.Keybind)
				end
				if options and options.ColorPicker then
					object:AddColorPicker(options.ColorPicker)
				end
			end
			return object
		end
	end

	wrap("AddToggle", "Toggle")
	wrap("AddSlider", "Slider")
	wrap("AddDropdown", "Dropdown")
	wrap("AddMultiDropdown", "MultiDropdown")
	wrap("AddSearchDropdown", "SearchDropdown")
	wrap("AddColorPicker", "ColorPicker")
	wrap("AddGradientColorPicker", "Gradient")
	wrap("AddTextBox", "TextBox")
	wrap("AddKeybind", "Keybind")

	local function toRGB(color)
		return {
			R = math.floor(color.R * 255 + 0.5),
			G = math.floor(color.G * 255 + 0.5),
			B = math.floor(color.B * 255 + 0.5),
		}
	end

	local function fromRGB(data)
		return Color3.fromRGB(data.R, data.G, data.B)
	end

	local Codecs = {
		Toggle = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) object:Set(value == true) end,
		},
		Slider = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) object:Set(tonumber(value)) end,
		},
		Dropdown = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) if value ~= nil then object:Set(value) end end,
		},
		SearchDropdown = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) if value ~= nil then object:Set(value) end end,
		},
		MultiDropdown = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) if type(value) == "table" then object:Set(value) end end,
		},
		TextBox = {
			Get = function(object) return object:Get() end,
			Set = function(object, value) if value ~= nil then object:Set(value) end end,
		},
		ColorPicker = {
			Get = function(object) return toRGB(object:Get()) end,
			Set = function(object, value) object:Set(fromRGB(value)) end,
		},
		Gradient = {
			Get = function(object)
				local sequence, rotation = object:Get()
				local stops = {}
				for _, keypoint in ipairs(sequence.Keypoints) do
					local color = toRGB(keypoint.Value)
					table.insert(stops, {Time = keypoint.Time, R = color.R, G = color.G, B = color.B})
				end
				return {Stops = stops, Rotation = rotation}
			end,
			Set = function(object, value)
				local keypoints = {}
				for _, stop in ipairs(value.Stops or {}) do
					table.insert(keypoints, ColorSequenceKeypoint.new(math.clamp(stop.Time, 0, 1), Color3.fromRGB(stop.R, stop.G, stop.B)))
				end
				if #keypoints >= 2 then
					object:Set(ColorSequence.new(keypoints), value.Rotation)
				end
			end,
		},
		Keybind = {
			Get = function(object)
				local key = object:Get()
				return {
					Key = key and key.Name or nil,
					Type = key and (key.EnumType == Enum.KeyCode and "KeyCode" or "UserInputType") or nil,
					Mode = object:GetMode(),
				}
			end,
			Set = function(object, value)
				if value.Mode then
					object:SetMode(value.Mode)
				end
				local key
				if value.Key and value.Type then
					pcall(function()
						key = Enum[value.Type][value.Key]
					end)
				end
				object:Set(key)
			end,
		},
	}

	local function hasFiles()
		return type(writefile) == "function" and type(readfile) == "function"
			and type(isfolder) == "function" and type(makefolder) == "function"
			and type(isfile) == "function" and type(listfiles) == "function"
	end

	local function configDirectory(window)
		return window.ConfigFolder .. "/configs"
	end

	local function ensureFolders(window)
		if not hasFiles() then
			return false
		end
		pcall(function()
			if not isfolder(window.ConfigFolder) then
				makefolder(window.ConfigFolder)
			end
			if not isfolder(configDirectory(window)) then
				makefolder(configDirectory(window))
			end
		end)
		return true
	end

	local function cleanName(name)
		name = tostring(name or "")
		name = string.gsub(name, "[^%w%-_ ]", "")
		name = string.match(name, "^%s*(.-)%s*$")
		if name == "" then
			return nil
		end
		return name
	end

	function Window:GetConfigs()
		local list = {}
		if not ensureFolders(self) then
			return list
		end
		local ok, files = pcall(listfiles, configDirectory(self))
		if ok and type(files) == "table" then
			for _, file in ipairs(files) do
				local name = string.match(file, "([^/\\]+)%.json$")
				if name then
					table.insert(list, name)
				end
			end
		end
		table.sort(list)
		return list
	end

	function Window:SaveConfig(name)
		name = cleanName(name)
		if not name then
			return false, "Invalid config name"
		end
		if not ensureFolders(self) then
			return false, "Your executor does not support file functions"
		end
		local data = {}
		for flag, entry in pairs(self.Flags) do
			local codec = Codecs[entry.Kind]
			if codec then
				local ok, value = pcall(codec.Get, entry.Object)
				if ok and value ~= nil then
					data[flag] = value
				end
			end
		end
		local encoded, result = pcall(HttpService.JSONEncode, HttpService, data)
		if not encoded then
			return false, "Could not encode config"
		end
		local wrote, err = pcall(writefile, configDirectory(self) .. "/" .. name .. ".json", result)
		if not wrote then
			return false, tostring(err)
		end
		return true
	end

	function Window:LoadConfig(name)
		name = cleanName(name)
		if not name then
			return false, "Invalid config name"
		end
		if not ensureFolders(self) then
			return false, "Your executor does not support file functions"
		end
		local path = configDirectory(self) .. "/" .. name .. ".json"
		if not isfile(path) then
			return false, "Config not found"
		end
		local read, content = pcall(readfile, path)
		if not read then
			return false, "Could not read config"
		end
		local decoded, data = pcall(HttpService.JSONDecode, HttpService, content)
		if not decoded or type(data) ~= "table" then
			return false, "Config is corrupted"
		end
		for flag, value in pairs(data) do
			local entry = self.Flags[flag]
			if entry then
				local codec = Codecs[entry.Kind]
				if codec then
					pcall(codec.Set, entry.Object, value)
				end
			end
		end
		return true
	end

	function Window:DeleteConfig(name)
		name = cleanName(name)
		if not name or not ensureFolders(self) or type(delfile) ~= "function" then
			return false
		end
		local path = configDirectory(self) .. "/" .. name .. ".json"
		if not isfile(path) then
			return false
		end
		if self:GetAutoLoad() == name then
			self:ClearAutoLoad()
		end
		return (pcall(delfile, path))
	end

	function Window:SetAutoLoad(name)
		name = cleanName(name)
		if not name or not ensureFolders(self) then
			return false
		end
		return (pcall(writefile, self.ConfigFolder .. "/autoload.txt", name))
	end

	function Window:GetAutoLoad()
		if not hasFiles() then
			return nil
		end
		local path = self.ConfigFolder .. "/autoload.txt"
		local ok, exists = pcall(isfile, path)
		if not ok or not exists then
			return nil
		end
		local read, content = pcall(readfile, path)
		if not read then
			return nil
		end
		return cleanName(content)
	end

	function Window:ClearAutoLoad()
		if hasFiles() and type(delfile) == "function" then
			local path = self.ConfigFolder .. "/autoload.txt"
			if isfile(path) then
				pcall(delfile, path)
			end
		end
	end

	function Window:LoadAutoLoad()
		local name = self:GetAutoLoad()
		if not name then
			return false
		end
		return self:LoadConfig(name)
	end

	function Tab:AddConfigManager(options)
		options = options or {}
		local window = self.Window
		if options.Section ~= false then
			self:AddSection(options.Name or "Configs")
		end

		local nameBox = self:AddTextBox({
			Name = "Config name",
			Placeholder = "Enter name",
		})

		local list
		local autoLabel

		local function refreshAutoLabel()
			autoLabel:Set("Autoload: " .. (window:GetAutoLoad() or "None"))
		end

		local function refreshList()
			list:SetOptions(window:GetConfigs())
		end

		local function notify(content)
			window:Notify({Title = options.NotificationTitle or "Configs", Content = content, Duration = 3})
		end

		self:AddButton({
			Name = "Create config",
			Callback = function()
				local name = nameBox:Get()
				local ok, err = window:SaveConfig(name)
				if ok then
					refreshList()
					notify("Created " .. cleanName(name))
				else
					notify(err or "Could not create config")
				end
			end,
		})

		list = self:AddSearchDropdown({
			Name = "Config list",
			Options = window:GetConfigs(),
		})

		self:AddButton({
			Name = "Load config",
			Callback = function()
				local name = list:Get()
				if not name then
					notify("Select a config first")
					return
				end
				local ok, err = window:LoadConfig(name)
				notify(ok and ("Loaded " .. name) or (err or "Could not load config"))
			end,
		})

		self:AddButton({
			Name = "Overwrite config",
			Callback = function()
				local name = list:Get()
				if not name then
					notify("Select a config first")
					return
				end
				local ok, err = window:SaveConfig(name)
				notify(ok and ("Saved " .. name) or (err or "Could not save config"))
			end,
		})

		self:AddButton({
			Name = "Delete config",
			Callback = function()
				local name = list:Get()
				if not name then
					notify("Select a config first")
					return
				end
				if window:DeleteConfig(name) then
					refreshList()
					refreshAutoLabel()
					notify("Deleted " .. name)
				else
					notify("Could not delete config")
				end
			end,
		})

		self:AddButton({
			Name = "Set as autoload",
			Callback = function()
				local name = list:Get()
				if not name then
					notify("Select a config first")
					return
				end
				if window:SetAutoLoad(name) then
					refreshAutoLabel()
					notify("Autoload: " .. name)
				else
					notify("Could not set autoload")
				end
			end,
		})

		self:AddButton({
			Name = "Clear autoload",
			Callback = function()
				window:ClearAutoLoad()
				refreshAutoLabel()
				notify("Autoload cleared")
			end,
		})

		self:AddButton({
			Name = "Refresh list",
			Callback = function()
				refreshList()
				refreshAutoLabel()
			end,
		})

		autoLabel = self:AddLabel("Autoload: None")
		refreshAutoLabel()

		return {Name = nameBox, List = list, Refresh = refreshList}
	end
end

return Sora
