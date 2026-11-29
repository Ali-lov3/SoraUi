local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Ali-lov3/SoraUi/main/Source.lua"))()

local LoadingScreen = {
	Title = "Sora",
	Subtitle = "Example",
	Logo = nil,
	Steps = {"Initializing", "Loading assets", "Building interface", "Finalizing"},
	Duration = 2.6,
	DoneText = "Ready",
}

local Watermark = {
	Position = "TopLeft",
	Text = "Sora",
	ShowName = true,
	ShowFPS = true,
	ShowPing = true,
	ShowTime = true,
	Visible = true,
}

local Window = Library:CreateWindow({
	Title = "Sora",
	Subtitle = "Example",
	Logo = "rbxassetid://77434646025119",
	Anonymous = false,
	ConfigFolder = "SoraUi",
	Theme = "Default",
	Sounds = true,
	NotificationPosition = "BottomRight",
	LoadingScreen = LoadingScreen,
	Watermark = Watermark,
	KeybindList = {Title = "Keybinds", Position = "TopRight"},
})

local Example = Window:AddTab("Example", "layout-grid")

Example:AddSection("Basics")
Example:AddLabel("Plain label text.")
Example:AddLabel({Name = "Label", Description = "Label with a description."})
Example:AddButton({
	Name = "Button",
	Callback = function()
		Window:Notify({Title = "Button", Content = "Button pressed.", Duration = 3})
	end,
})

Example:AddSection("Toggle")
local Toggle = Example:AddToggle({
	Name = "Toggle",
	Flag = "Toggle",
	Default = false,
	Callback = function(value)
		print("Toggle", value)
	end,
})
Toggle:AddKeybind({
	Default = Enum.KeyCode.Q,
	Mode = "Toggle",
})
Toggle:AddColorPicker({
	Default = Color3.fromRGB(255, 255, 255),
	Callback = function(color)
		print("Toggle color", color)
	end,
})

Example:AddToggle({
	Name = "Toggle with inline options",
	Flag = "InlineToggle",
	Default = false,
	Keybind = {Default = Enum.KeyCode.B, Mode = "Hold"},
	ColorPicker = {Default = Color3.fromRGB(120, 180, 255)},
	Callback = function(value)
		print("Inline toggle", value)
	end,
})

Example:AddSection("Slider")
Example:AddSlider({
	Name = "Slider",
	Flag = "Slider",
	Min = 0,
	Max = 100,
	Default = 50,
	Suffix = "%",
	Callback = function(value)
		print("Slider", value)
	end,
})
Example:AddSlider({
	Name = "Decimal slider",
	Flag = "DecimalSlider",
	Min = 0,
	Max = 1,
	Increment = 0.05,
	Default = 0.8,
	Callback = function(value)
		print("Decimal slider", value)
	end,
})

Example:AddSection("Dropdowns")
Example:AddDropdown({
	Name = "Dropdown",
	Flag = "Dropdown",
	Options = {"Head", "Torso", "Random"},
	Default = "Head",
	Callback = function(value)
		print("Dropdown", value)
	end,
})
Example:AddMultiDropdown({
	Name = "Multi dropdown",
	Flag = "MultiDropdown",
	Options = {"Head", "Torso", "Arms", "Legs"},
	Default = {"Head", "Torso"},
	Callback = function(values)
		print("Multi dropdown", table.concat(values, ", "))
	end,
})
Example:AddSearchDropdown({
	Name = "Search dropdown",
	Flag = "SearchDropdown",
	Options = {"Sword", "Axe", "Bow", "Dagger", "Spear", "Hammer", "Staff", "Crossbow", "Katana", "Mace"},
	Default = "Sword",
	Callback = function(value)
		print("Search dropdown", value)
	end,
})

Example:AddSection("Colors")
Example:AddColorPicker({
	Name = "Color picker",
	Flag = "ColorPicker",
	Default = Color3.fromRGB(255, 255, 255),
	Callback = function(color)
		print("Color picker", color)
	end,
})
Example:AddGradientColorPicker({
	Name = "Gradient color picker",
	Flag = "GradientColorPicker",
	Default = {Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 120)},
	Rotation = 90,
	Callback = function(sequence, rotation)
		print("Gradient", #sequence.Keypoints, rotation)
	end,
})

Example:AddSection("Input")
Example:AddTextBox({
	Name = "Text box",
	Flag = "TextBox",
	Placeholder = "Enter text",
	Callback = function(text)
		print("Text box", text)
	end,
})
Example:AddTextBox({
	Name = "Numeric text box",
	Flag = "NumericTextBox",
	Numeric = true,
	Default = 16,
	Min = 0,
	Max = 200,
	Callback = function(number)
		print("Numeric text box", number)
	end,
})
Example:AddKeybind({
	Name = "Keybind",
	Flag = "Keybind",
	Default = Enum.KeyCode.E,
	Mode = "Hold",
	Callback = function(active)
		print("Keybind", active)
	end,
})

local Settings = Window:AddTab("Settings", "settings")

Settings:AddSettingManager()

Settings:AddSection("Interface")
Settings:AddToggle({
	Name = "Keybind list",
	Default = true,
	Callback = function(value)
		Window:SetKeybindListVisible(value)
	end,
})
Settings:AddToggle({
	Name = "UI sounds",
	Default = true,
	Callback = function(value)
		Window:SetSoundsEnabled(value)
	end,
})
Settings:AddKeybind({
	Name = "Menu key",
	ShowInList = false,
	Default = Enum.KeyCode.RightShift,
	Mode = "Toggle",
	Callback = function()
		Window:Toggle()
	end,
})
Settings:AddButton({
	Name = "Close window",
	Callback = function()
		Window:Destroy()
	end,
})

Settings:AddConfigManager()

Window:LoadAutoLoad()
