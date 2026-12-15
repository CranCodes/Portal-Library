--[[
	UILibrary  -  a small, single-file Roblox GUI library (Luau)

	Look: dark window, title bar with minimize/close, tabs, sliding switches,
	big ON/OFF toggle buttons, selectable lists, and a UIScale that shrinks the
	window on small screens.

	Usage:
		local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOU/REPO/main/UILibrary.lua"))()
		local Window = Library:CreateWindow({ Title = "My GUI" })
		local Tab = Window:AddTab("Main")
		Tab:AddSwitch({ Text = "Auto Farm", Callback = function(on) print(on) end })

	See README.md for every element and option.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Library = {}
Library.Version = "1.0.0"

-- Edit these fields (Library.Theme.On = ...) BEFORE calling CreateWindow to re-skin everything.
Library.Theme = {
	Background = Color3.fromRGB(30, 30, 35),
	TitleBar = Color3.fromRGB(45, 45, 55),
	Input = Color3.fromRGB(22, 22, 26),
	Item = Color3.fromRGB(55, 55, 65),
	ItemSelected = Color3.fromRGB(60, 110, 200),
	On = Color3.fromRGB(50, 180, 80),
	Off = Color3.fromRGB(200, 50, 50),
	SwitchOff = Color3.fromRGB(70, 70, 80),
	MinimizeButton = Color3.fromRGB(90, 90, 110),
	Text = Color3.new(1, 1, 1),
	Muted = Color3.fromRGB(170, 170, 180),
	Placeholder = Color3.fromRGB(120, 120, 130),
}
local T = Library.Theme

local TWEEN = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

----------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------

local function create(className, props)
	local inst = Instance.new(className)
	local parent = nil
	for k, v in pairs(props) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	inst.Parent = parent
	return inst
end

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
	return c
end

local function pad(inst, top, bottom, left, right)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top or 0)
	p.PaddingBottom = UDim.new(0, bottom or 0)
	p.PaddingLeft = UDim.new(0, left or 0)
	p.PaddingRight = UDim.new(0, right or 0)
	p.Parent = inst
	return p
end

local function listLayout(parent, padding)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

-- run user callbacks safely so one error can't kill the UI
local function safeCall(callback, ...)
	if type(callback) ~= "function" then return end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn("[UILibrary] callback error: " .. tostring(err))
	end
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

----------------------------------------------------------------------
-- Container: every element method lives here, so tabs AND columns share the same API
----------------------------------------------------------------------

local Container = {}
Container.__index = Container

local function newContainer(parent, window)
	return setmetatable({ _parent = parent, _window = window, _order = 0 }, Container)
end

function Container:_nextOrder()
	self._order = self._order + 1
	return self._order
end

-- Label ---------------------------------------------------------------
function Container:AddLabel(text)
	local label = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Text = text or "",
		TextColor3 = T.Muted,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = self._parent,
	})
	local obj = { Instance = label }
	function obj:Set(newText) label.Text = newText end
	function obj:SetVisible(v) label.Visible = v end
	return obj
end

-- Section header ------------------------------------------------------
function Container:AddSection(text)
	local label = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Text = text or "",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = self._parent,
	})
	return { Instance = label }
end

-- Button --------------------------------------------------------------
-- opts: Text, Color, Callback
function Container:AddButton(opts)
	opts = opts or {}
	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = self:_nextOrder(),
		BackgroundColor3 = opts.Color or T.ItemSelected,
		Text = opts.Text or "Button",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Parent = self._parent,
	})
	corner(button, 8)
	button.MouseButton1Click:Connect(function()
		safeCall(opts.Callback)
	end)

	local obj = { Instance = button }
	function obj:SetText(text) button.Text = text end
	function obj:SetVisible(v) button.Visible = v end
	return obj
end

-- Toggle button (big, shows "Text: ON/OFF") ------------------------------
-- opts: Text, Default, Callback(state)
function Container:AddToggleButton(opts)
	opts = opts or {}
	local baseText = opts.Text or "Toggle"
	local state = opts.Default == true

	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = self:_nextOrder(),
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Parent = self._parent,
	})
	corner(button, 8)

	local obj = { Instance = button }

	local function refresh()
		button.Text = baseText .. ": " .. (state and "ON" or "OFF")
		button.BackgroundColor3 = state and T.On or T.Off
	end

	function obj:Set(value, silent)
		state = value == true
		refresh()
		if not silent then safeCall(opts.Callback, state) end
	end
	function obj:Get() return state end
	function obj:SetText(text) baseText = text refresh() end
	function obj:SetVisible(v) button.Visible = v end

	button.MouseButton1Click:Connect(function()
		obj:Set(not state)
	end)
	refresh()
	return obj
end

-- Switch (label left, sliding switch right) ------------------------------
-- opts: Text, Default, Callback(state)
function Container:AddSwitch(opts)
	opts = opts or {}
	local state = opts.Default == true

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Parent = self._parent,
	})
	create("TextLabel", {
		Size = UDim2.new(1, -54, 1, 0),
		BackgroundTransparency = 1,
		Text = opts.Text or "Switch",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local track = create("TextButton", {
		Size = UDim2.new(0, 44, 0, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = row,
	})
	corner(track, 11)
	local knob = create("Frame", {
		Size = UDim2.new(0, 18, 0, 18),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(knob, 9)

	local function apply(instant)
		local knobPos = state and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		local trackColor = state and T.On or T.SwitchOff
		if instant then
			knob.Position = knobPos
			track.BackgroundColor3 = trackColor
		else
			TweenService:Create(knob, TWEEN, { Position = knobPos }):Play()
			TweenService:Create(track, TWEEN, { BackgroundColor3 = trackColor }):Play()
		end
	end
	apply(true)

	local obj = { Instance = row }
	function obj:Set(value, silent)
		state = value == true
		apply(false)
		if not silent then safeCall(opts.Callback, state) end
	end
	function obj:Get() return state end
	function obj:SetVisible(v) row.Visible = v end

	track.MouseButton1Click:Connect(function()
		obj:Set(not state)
	end)
	return obj
end

-- TextBox ---------------------------------------------------------------
-- opts: Text (label above), Placeholder, Default, Numeric (digits only), ClearOnFocus, Callback(text, enterPressed)
function Container:AddTextBox(opts)
	opts = opts or {}
	local labelObj = nil
	if opts.Text then
		labelObj = self:AddLabel(opts.Text)
	end

	local box = create("TextBox", {
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = self:_nextOrder(),
		BackgroundColor3 = T.Input,
		BorderSizePixel = 0,
		Text = opts.Default or "",
		PlaceholderText = opts.Placeholder or "",
		TextColor3 = T.Text,
		PlaceholderColor3 = T.Placeholder,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		ClearTextOnFocus = opts.ClearOnFocus == true,
		Parent = self._parent,
	})
	corner(box, 8)

	if opts.Numeric then
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local cleaned = box.Text:gsub("%D", "")
			if cleaned ~= box.Text then
				box.Text = cleaned
			end
		end)
	end

	box.FocusLost:Connect(function(enterPressed)
		safeCall(opts.Callback, box.Text, enterPressed)
	end)

	local obj = { Instance = box }
	function obj:Get() return box.Text end
	function obj:GetNumber()
		local n = tonumber(box.Text)
		return n and math.floor(n) or nil
	end
	function obj:Set(text) box.Text = tostring(text) end
	function obj:SetVisible(v)
		box.Visible = v
		if labelObj then labelObj:SetVisible(v) end
	end
	return obj
end

-- Slider ----------------------------------------------------------------
-- opts: Text, Min, Max, Default, Increment, Suffix, Callback(value)
function Container:AddSlider(opts)
	opts = opts or {}
	local min = opts.Min or 0
	local max = opts.Max or 100
	local increment = opts.Increment or 1
	local suffix = opts.Suffix or ""
	local value = math.clamp(opts.Default or min, min, max)

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Parent = self._parent,
	})
	create("TextLabel", {
		Size = UDim2.new(1, -70, 0, 18),
		BackgroundTransparency = 1,
		Text = opts.Text or "Slider",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local valueLabel = create("TextLabel", {
		Size = UDim2.new(0, 66, 0, 18),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		TextColor3 = T.Muted,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	local track = create("Frame", {
		Size = UDim2.new(1, 0, 0, 8),
		Position = UDim2.new(0, 0, 0, 26),
		BackgroundColor3 = T.SwitchOff,
		BorderSizePixel = 0,
		Parent = row,
	})
	corner(track, 4)
	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.ItemSelected,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, 4)
	local knob = create("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(knob, 7)
	-- invisible, taller hit area so the slider is easy to grab on mobile
	local hit = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.new(0, 0, 0, 19),
		BackgroundTransparency = 1,
		Text = "",
		Parent = row,
	})

	local obj = { Instance = row }

	local function render()
		local alpha = (max > min) and (value - min) / (max - min) or 0
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = tostring(value) .. suffix
	end

	local function setValue(v, silent)
		v = math.floor((v - min) / increment + 0.5) * increment + min
		v = math.floor(v * 1e6 + 0.5) / 1e6 -- remove float noise
		v = math.clamp(v, min, max)
		if v == value then return end
		value = v
		render()
		if not silent then safeCall(opts.Callback, value) end
	end

	function obj:Set(v, silent) setValue(v, silent) end
	function obj:Get() return value end
	function obj:SetVisible(v) row.Visible = v end

	local dragging = false
	local function fromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		setValue(min + (max - min) * alpha)
	end

	hit.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			fromInput(input)
		end
	end)
	self._window:_connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input)
		end
	end)
	self._window:_connect(UserInputService.InputEnded, function(input)
		if isPointer(input) then
			dragging = false
		end
	end)

	render()
	return obj
end

-- List (single or multi select; multi shows the click order as "1. Name") ---
-- opts: Text, Multi, Height, Items, Callback(selectedNamesInOrder)
function Container:AddList(opts)
	opts = opts or {}
	local multi = opts.Multi == true

	if opts.Text then
		self:AddLabel(opts.Text)
	end

	local scroll = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, opts.Height or 80),
		LayoutOrder = self:_nextOrder(),
		BackgroundColor3 = T.Input,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = self._parent,
	})
	corner(scroll, 8)
	listLayout(scroll, 3)
	pad(scroll, 3, 3, 3, 6)

	local list = { Instance = scroll, Items = {}, Order = {}, Callback = opts.Callback }
	local buttons = {}

	local function indexOf(name)
		for i, n in ipairs(list.Order) do
			if n == name then return i end
		end
	end

	local function restyle()
		for name, b in pairs(buttons) do
			local idx = indexOf(name)
			if idx then
				b.BackgroundColor3 = T.ItemSelected
				b.Text = multi and (idx .. ". " .. name) or name
			else
				b.BackgroundColor3 = T.Item
				b.Text = name
			end
		end
	end

	local function notify()
		safeCall(list.Callback, table.clone(list.Order))
	end

	local function toggle(name)
		local idx = indexOf(name)
		if idx then
			table.remove(list.Order, idx)
		else
			if not multi then table.clear(list.Order) end
			table.insert(list.Order, name)
		end
		restyle()
		notify()
	end

	function list:SetItems(newNames)
		-- skip when nothing changed (avoids flicker and scroll resets)
		if #newNames == #self.Items then
			local same = true
			for i, n in ipairs(newNames) do
				if self.Items[i] ~= n then same = false break end
			end
			if same then return end
		end
		self.Items = newNames

		local present = {}
		for _, n in ipairs(newNames) do present[n] = true end

		for name, b in pairs(buttons) do
			if not present[name] then
				b:Destroy()
				buttons[name] = nil
			end
		end

		local selectionChanged = false
		for i = #self.Order, 1, -1 do
			if not present[self.Order[i]] then
				table.remove(self.Order, i)
				selectionChanged = true
			end
		end

		for i, name in ipairs(newNames) do
			local b = buttons[name]
			if not b then
				b = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 24),
					TextColor3 = T.Text,
					Font = Enum.Font.Gotham,
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = scroll,
				})
				corner(b, 6)
				pad(b, 0, 0, 8, 0)
				b.MouseButton1Click:Connect(function() toggle(name) end)
				buttons[name] = b
			end
			b.LayoutOrder = i
		end

		restyle()
		if selectionChanged then notify() end
	end

	function list:GetSelected() return table.clone(self.Order) end
	function list:SetSelected(names, silent)
		table.clear(self.Order)
		for _, n in ipairs(names or {}) do
			if buttons[n] and (multi or #self.Order == 0) then
				table.insert(self.Order, n)
			end
		end
		restyle()
		if not silent then notify() end
	end
	function list:Clear(silent) self:SetSelected({}, silent) end
	function list:SetVisible(v) scroll.Visible = v end

	list:SetItems(opts.Items or {})
	return list
end

-- Dropdown (expands in place, pushing the elements below it down) ---------
-- opts: Text, Items, Default, Callback(selected)
function Container:AddDropdown(opts)
	opts = opts or {}
	local items = opts.Items or {}
	local selected = opts.Default
	local open = false
	local rowHeight = 24

	local holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Parent = self._parent,
	})
	listLayout(holder, 3)

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 1,
		BackgroundColor3 = T.Item,
		TextColor3 = T.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = holder,
	})
	corner(header, 6)
	pad(header, 0, 0, 8, 8)

	local listFrame = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = 2,
		Visible = false,
		BackgroundColor3 = T.Input,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = holder,
	})
	corner(listFrame, 8)
	listLayout(listFrame, 3)
	pad(listFrame, 3, 3, 3, 6)

	local obj = { Instance = holder }

	local function refreshHeader()
		local prefix = opts.Text and (opts.Text .. ": ") or ""
		header.Text = prefix .. (selected or "Select...") .. (open and "   ^" or "   v")
	end

	local function setOpen(value)
		open = value
		listFrame.Visible = open
		refreshHeader()
	end

	local function rebuild()
		for _, child in ipairs(listFrame:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		for i, name in ipairs(items) do
			local b = create("TextButton", {
				Size = UDim2.new(1, 0, 0, rowHeight),
				LayoutOrder = i,
				BackgroundColor3 = (name == selected) and T.ItemSelected or T.Item,
				Text = name,
				TextColor3 = T.Text,
				Font = Enum.Font.Gotham,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = listFrame,
			})
			corner(b, 6)
			pad(b, 0, 0, 8, 0)
			b.MouseButton1Click:Connect(function()
				obj:Set(name)
				setOpen(false)
			end)
		end
		listFrame.Size = UDim2.new(1, 0, 0, math.min(#items, 5) * (rowHeight + 3) + 3)
	end

	function obj:Set(name, silent)
		selected = name
		rebuild()
		refreshHeader()
		if not silent then safeCall(opts.Callback, selected) end
	end
	function obj:Get() return selected end
	function obj:SetItems(newItems)
		items = newItems
		if selected and not table.find(items, selected) then
			selected = nil
		end
		rebuild()
		refreshHeader()
	end
	function obj:SetVisible(v) holder.Visible = v end

	header.MouseButton1Click:Connect(function() setOpen(not open) end)
	rebuild()
	refreshHeader()
	return obj
end

-- Columns: returns N containers that sit side by side and have the full element API
-- local left, right = Tab:AddColumns(2)
function Container:AddColumns(count)
	count = math.max(count or 2, 1)
	local gap = 8

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:_nextOrder(),
		BackgroundTransparency = 1,
		Parent = self._parent,
	})
	local layout = listLayout(row, gap)
	layout.FillDirection = Enum.FillDirection.Horizontal

	local columns = {}
	for i = 1, count do
		local col = create("Frame", {
			Size = UDim2.new(1 / count, -(gap * (count - 1) / count), 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			BackgroundTransparency = 1,
			Parent = row,
		})
		listLayout(col, 6)
		columns[i] = newContainer(col, self._window)
	end
	return table.unpack(columns)
end

-- Select this tab (only meaningful on containers returned by Window:AddTab)
function Container:Select()
	if self._window and self._button then
		self._window:SelectTab(self)
	end
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------

local Window = {}
Window.__index = Window

function Window:_connect(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(self._connections, conn)
	return conn
end

function Window:SelectTab(tab)
	for _, t in ipairs(self.Tabs) do
		local active = (t == tab)
		t._page.Visible = active
		t._button.BackgroundColor3 = active and T.ItemSelected or T.Item
	end
end

function Window:AddTab(name)
	local button = create("TextButton", {
		LayoutOrder = #self.Tabs + 1,
		Text = name,
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		BorderSizePixel = 0,
		BackgroundColor3 = T.Item,
		Parent = self._tabBar,
	})
	corner(button, 6)

	local page = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -32),
		Position = UDim2.new(0, 0, 0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = self._content,
	})
	listLayout(page, 6)
	pad(page, 2, 8, 10, 10)

	local tab = newContainer(page, self)
	tab._button = button
	tab._page = page
	tab.Name = name
	table.insert(self.Tabs, tab)

	-- share the tab bar evenly between all tabs
	local count = #self.Tabs
	local gap = 6
	for _, t in ipairs(self.Tabs) do
		t._button.Size = UDim2.new(1 / count, -(gap * (count - 1) / count), 1, 0)
	end

	button.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end)

	if count == 1 then
		self:SelectTab(tab)
	end
	return tab
end

function Window:SetTitle(text)
	self._title.Text = text
end

function Window:SetMinimized(value)
	self._minimized = value
	self._content.Visible = not value
	self.Frame.Size = UDim2.new(0, self._width, 0, value and 28 or self._height)
	self._minimizeButton.Text = value and "+" or "-"
end

function Window:SetVisible(value)
	self.Frame.Visible = value
end

function Window:Toggle()
	self.Frame.Visible = not self.Frame.Visible
end

-- Notify("text")  or  Notify({ Title = "...", Text = "...", Duration = 3 })
function Window:Notify(opts)
	if type(opts) == "string" then
		opts = { Text = opts }
	end
	opts = opts or {}

	if not self._notifyHolder then
		local holder = create("Frame", {
			Size = UDim2.new(0, 240, 1, -32),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -16),
			BackgroundTransparency = 1,
			Parent = self.ScreenGui,
		})
		local layout = listLayout(holder, 6)
		layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		self._notifyHolder = holder
	end

	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = T.TitleBar,
		BorderSizePixel = 0,
		Parent = self._notifyHolder,
	})
	corner(card, 8)
	pad(card, 8, 8, 10, 10)
	listLayout(card, 2)

	if opts.Title then
		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			BackgroundTransparency = 1,
			Text = opts.Title,
			TextColor3 = T.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})
	end
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Text = opts.Text or "",
		TextColor3 = T.Muted,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	task.delay(opts.Duration or 3, function()
		if card.Parent then card:Destroy() end
	end)
end

function Window:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	for _, conn in ipairs(self._connections) do
		conn:Disconnect()
	end
	self.ScreenGui:Destroy()
	safeCall(self._onClose)
end

-- Is the window still alive? Handy for `while Window:IsOpen() do ... end` loops
function Window:IsOpen()
	return not self._destroyed and self.ScreenGui.Parent ~= nil
end

----------------------------------------------------------------------
-- Library:CreateWindow
-- config: Title, Width (460), Height (560), Name, Parent, ToggleKey (Enum.KeyCode), OnClose
----------------------------------------------------------------------

function Library:CreateWindow(config)
	config = config or {}
	local width = config.Width or 460
	local height = config.Height or 560

	local window = setmetatable({
		Tabs = {},
		_connections = {},
		_width = width,
		_height = height,
		_minimized = false,
		_destroyed = false,
		_onClose = config.OnClose,
	}, Window)

	local parent = config.Parent
	if not parent then
		local player = Players.LocalPlayer
		parent = player:WaitForChild("PlayerGui")
	end

	local screenGui = create("ScreenGui", {
		Name = config.Name or "UILibraryWindow",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
	window.ScreenGui = screenGui

	local frame = create("Frame", {
		Size = UDim2.new(0, width, 0, height),
		Position = UDim2.new(0, 20, 0.5, -height / 2),
		BackgroundColor3 = T.Background,
		BorderSizePixel = 0,
		Active = true,
		Parent = screenGui,
	})
	corner(frame, 10)
	window.Frame = frame

	-- title bar
	local titleBar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = T.TitleBar,
		BorderSizePixel = 0,
		Parent = frame,
	})
	corner(titleBar, 10)

	window._title = create("TextLabel", {
		Size = UDim2.new(1, -64, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		Text = config.Title or "Window",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = titleBar,
	})

	local minimizeButton = create("TextButton", {
		Size = UDim2.new(0, 22, 0, 22),
		Position = UDim2.new(1, -51, 0, 3),
		BackgroundColor3 = T.MinimizeButton,
		Text = "-",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Parent = titleBar,
	})
	corner(minimizeButton, 6)
	window._minimizeButton = minimizeButton

	local closeButton = create("TextButton", {
		Size = UDim2.new(0, 22, 0, 22),
		Position = UDim2.new(1, -25, 0, 3),
		BackgroundColor3 = T.Off,
		Text = "X",
		TextColor3 = T.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Parent = titleBar,
	})
	corner(closeButton, 6)

	-- content area (tab bar + pages)
	local content = create("Frame", {
		Size = UDim2.new(1, 0, 1, -28),
		Position = UDim2.new(0, 0, 0, 28),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	window._content = content

	local tabBar = create("Frame", {
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.new(0, 10, 0, 6),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local tabLayout = listLayout(tabBar, 6)
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	window._tabBar = tabBar

	minimizeButton.MouseButton1Click:Connect(function()
		window:SetMinimized(not window._minimized)
	end)
	closeButton.MouseButton1Click:Connect(function()
		window:Destroy()
	end)

	-- dragging by the title bar
	local dragging = false
	local dragStart, startPos
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = frame

	titleBar.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	window:_connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			-- UIScale scales offsets, so convert the screen-pixel delta back
			local delta = (input.Position - dragStart) / uiScale.Scale
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)

	-- small screens / mobile: shrink the whole window so it fits
	local MIN_SCALE = 0.55
	local function applyScale(recenter)
		local size = screenGui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			local camera = workspace.CurrentCamera
			if camera then size = camera.ViewportSize end
		end
		if size.X <= 0 or size.Y <= 0 then return end

		local fit = math.min((size.X - 20) / width, (size.Y - 20) / height)
		local scale = math.clamp(fit, MIN_SCALE, 1)
		uiScale.Scale = scale
		if recenter then
			frame.Position = UDim2.new(0, scale < 1 and 10 or 20, 0.5, -math.floor(height * scale / 2))
		end
	end
	applyScale(true)
	window:_connect(screenGui:GetPropertyChangedSignal("AbsoluteSize"), function()
		applyScale(false)
	end)

	-- optional show/hide key
	if config.ToggleKey then
		window:_connect(UserInputService.InputBegan, function(input, processed)
			if not processed and input.KeyCode == config.ToggleKey then
				window:Toggle()
			end
		end)
	end

	return window
end

return Library
