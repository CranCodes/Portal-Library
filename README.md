# UILibrary

A small, single-file Roblox GUI library (Luau). Dark window, draggable title bar with minimize/close, tabs, sliding switches, big ON/OFF toggle buttons, selectable lists, sliders, dropdowns, columns and notifications. The window shrinks automatically on small screens (mobile).

## Install

Upload `UILibrary.lua` to your GitHub repo, then load it with its raw link:

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/UILibrary.lua"))()
```

## Quick start

```lua
local Window = Library:CreateWindow({ Title = "My GUI" })
local Tab = Window:AddTab("Main")

Tab:AddSwitch({ Text = "Auto Farm", Callback = function(on) print(on) end })
Tab:AddButton({ Text = "Click me", Callback = function() Window:Notify("Clicked!") end })
```

See `Example.lua` for a bigger one.

## Window

```lua
local Window = Library:CreateWindow({
	Title = "My GUI",        -- title bar text
	Width = 460,             -- default 460
	Height = 560,            -- default 560
	Name = "MyGui",          -- ScreenGui name
	Parent = nil,            -- default: LocalPlayer.PlayerGui
	ToggleKey = Enum.KeyCode.RightShift, -- optional show/hide key
	OnClose = function() end -- runs when the window is closed/destroyed
})
```

| Method | Description |
| --- | --- |
| `Window:AddTab(name)` | Adds a tab and returns it. The first tab is selected automatically. |
| `Window:SelectTab(tab)` | Switches to a tab. |
| `Window:Notify(textOrTable)` | `"text"` or `{ Title, Text, Duration }`. |
| `Window:SetTitle(text)` | Changes the title. |
| `Window:SetMinimized(bool)` | Collapses or expands the window. |
| `Window:SetVisible(bool)` / `Window:Toggle()` | Shows or hides it. |
| `Window:IsOpen()` | `false` once the window is destroyed. Good for `while` loops. |
| `Window:Destroy()` | Removes the GUI and disconnects everything. |

## Elements

Every method below works on tabs **and** on columns. Every element returns an object that has `:SetVisible(bool)` and its `.Instance`.

### Label / Section
```lua
local label = Tab:AddLabel("Status: idle")
label:Set("Status: farming")
Tab:AddSection("Farming")
```

### Button
```lua
Tab:AddButton({ Text = "Click me", Color = Color3.fromRGB(60, 110, 200), Callback = function() end })
```

### Toggle button (big, shows `Text: ON/OFF`)
```lua
local t = Tab:AddToggleButton({ Text = "Chest TP", Default = false, Callback = function(state) end })
t:Set(true)      -- also fires the callback; t:Set(true, true) does not
print(t:Get())
```

### Switch (label left, slider right)
```lua
local s = Tab:AddSwitch({ Text = "Hidden Mode", Default = false, Callback = function(state) end })
s:Set(true) ; s:Get()
```

### TextBox
```lua
local box = Tab:AddTextBox({
	Text = "Amount:",         -- optional label above
	Placeholder = "e.g. 200",
	Default = "",
	Numeric = true,           -- digits only
	Callback = function(text, enterPressed) end,
})
box:Get() ; box:GetNumber() ; box:Set("5")
```

### Slider
```lua
local slider = Tab:AddSlider({
	Text = "Walk speed", Min = 16, Max = 100, Default = 16,
	Increment = 1, Suffix = "", Callback = function(value) end,
})
slider:Set(50) ; slider:Get()
```

### List (single or multi select)
Multi lists show the order items were picked in (`1. Name`, `2. Name`, ...).
```lua
local list = Tab:AddList({
	Text = "Dimensions",
	Multi = true,
	Height = 80,
	Items = { "A", "B", "C" },
	Callback = function(selectedInOrder) end,
})
list:SetItems({ "A", "B", "C", "D" }) -- safe to call every second, only rebuilds on change
list:GetSelected()                    -- ordered table of names
list:SetSelected({ "B" }) ; list:Clear()
```

### Dropdown
```lua
local dd = Tab:AddDropdown({ Text = "Location", Items = { "Spawn", "Shop" }, Default = "Spawn", Callback = function(choice) end })
dd:Set("Shop") ; dd:Get() ; dd:SetItems({ "Spawn", "Shop", "Arena" })
```

### Columns
```lua
local left, right = Tab:AddColumns(2)   -- or 3, 4...
left:AddList({ ... })
right:AddToggleButton({ ... })
```

## Theme

Change colors before creating a window:

```lua
Library.Theme.ItemSelected = Color3.fromRGB(170, 70, 200)
Library.Theme.On = Color3.fromRGB(0, 200, 120)
local Window = Library:CreateWindow({ Title = "Purple GUI" })
```

Fields: `Background, TitleBar, Input, Item, ItemSelected, On, Off, SwitchOff, MinimizeButton, Text, Muted, Placeholder`.

## License

MIT. Do what you want, credit appreciated.
