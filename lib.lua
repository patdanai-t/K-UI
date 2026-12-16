if not game:IsLoaded() then
	game.Loaded:Wait()
end

local env = if type(getgenv) == "function" then getgenv() else _G
if env.UNFLOW then
	pcall(function() env.UNFLOW:Destroy() end)
	env.UNFLOW = nil
end

local factories, loaded = {}, {}
local function node(path)
	return setmetatable({ path = path }, {
		__index = function(_, key)
			if key == "Parent" then
				return node(string.match(path, "^(.*)/") or "")
			end
			return node(if path == "" then key else path .. "/" .. key)
		end,
	})
end
local function import(target)
	local path = target.path
	if loaded[path] == nil then
		loaded[path] = factories[path](node(path), import)
	end
	return loaded[path]
end

factories["UNFLOW/Components/Button"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Button = Control.Extend()

function Button.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local described = options.Description ~= nil
	local height = options.Height or (if described then theme.Height.Button + 12 else theme.Height.Button)
	local self = Control.new(Button, ctx, parent, options, height)
	self.Instance.Name = options.Title or "Button"
	local idle = options.Color or theme.SurfaceSecondary
	local stroke = Helpers.Stroke(theme.Border)
	local button = create("TextButton", {
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = if options.Width then UDim2.new(0, options.Width, 1, 0) else UDim2.new(options.WidthScale or 1, 0, 1, 0),
		BackgroundColor3 = idle,
		Parent = self.Instance,
	}, { Helpers.Corner(theme.Radius.Small), stroke })
	self.button = button
	self.title = self:Label({
		Parent = button,
		Text = options.Title or "Button",
		FontFace = typo.Button.Font,
		TextSize = typo.Button.Size,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, if described then 0.55 else 1),
	})
	if described then
		self:Label({
			Parent = button,
			Text = options.Description,
			FontFace = typo.Description.Font,
			TextColor3 = theme.SubText,
			TextSize = typo.Description.Size,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromScale(1, 0.4),
		})
	end
	self:Track(button)
	ctx.Animation:Interactive(self.maid, button, function()
		return idle
	end, function()
		return theme.Hover
	end, true)
	self.maid:Give(button.MouseEnter:Connect(function()
		if button.Active then
			ctx.Animation:Play(stroke, { Color = theme.BorderHover }, theme.Duration.Fast)
		end
	end))
	self.maid:Give(button.MouseLeave:Connect(function()
		ctx.Animation:Play(stroke, { Color = theme.Border }, theme.Duration.Fast)
	end))
	self.maid:Give(button.Activated:Connect(function()
		if not self.Disabled then
			self.Changed:Fire()
			Helpers.Call(options.Callback)
		end
	end))
	return self:Ready()
end

function Button:SetTitle(title: string)
	self.title.Text = title
end

return Button
end

factories["UNFLOW/Components/Divider"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Divider = Control.Extend()

function Divider.new(ctx: any, parent: Instance, options: any?): any
	local self = Control.new(Divider, ctx, parent, options or {}, 9)
	create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, ctx.Theme.Stroke),
		BackgroundColor3 = ctx.Theme.Border,
		Parent = self.Instance,
	})
	return self:Ready()
end

return Divider
end

factories["UNFLOW/Managers/PopupManager"] = function(script, require)
local Root = script.Parent.Parent
local Helpers = require(Root.Utilities.Helpers)
local Geometry = require(Root.Utilities.Geometry)
local create = Helpers.Create

local PopupManager = {}
local EDGE, GAP = 8, 4
local SHADOWS = { { 2, 0.72 }, { 5, 0.84 }, { 9, 0.92 } }
local current: any = nil

function PopupManager.Create(ctx: any, name: string): any
	local theme = ctx.Theme
	local backdrop = create("TextButton", {
		Name = name .. "Backdrop",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 100,
		Visible = false,
	})
	local holder = create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 101,
		Visible = false,
	})
	local popup: any = { backdrop = backdrop, holder = holder, shadows = {}, ticket = 0 }
	popup.scale = create("UIScale", { Parent = holder })
	for index, layer in SHADOWS do
		popup.shadows[index] = create("Frame", {
			Name = "Shadow",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-layer[1], -layer[1] + 3),
			Size = UDim2.new(1, layer[1] * 2, 1, layer[1] * 2),
			Parent = holder,
		}, { Helpers.Corner(theme.Radius.Medium + layer[1]) })
	end
	popup.panel = create("CanvasGroup", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.Surface,
		GroupTransparency = 1,
		ZIndex = 2,
		Parent = holder,
	}, { Helpers.Corner(theme.Radius.Medium), Helpers.Stroke(theme.Border) })

	backdrop.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.Touch then
			PopupManager.Close()
		end
	end)
	return popup
end

function PopupManager.Current(): any
	return current
end

function PopupManager.Close(instant: boolean?)
	local popup = current
	if not popup then
		return
	end
	current = nil
	popup.ticket += 1
	local ticket = popup.ticket
	local ctx = popup.ctx
	if popup.follow then
		popup.follow:Disconnect()
		popup.follow = nil
	end
	popup.backdrop.Visible = false
	if popup.onClose then
		popup.onClose()
		popup.onClose = nil
	end
	local duration = if instant then 0 else ctx.Theme.Duration.Fast
	for _, shadow in popup.shadows do
		ctx.Animation:Play(shadow, { BackgroundTransparency = 1 }, duration, "Dropdown")
	end
	ctx.Animation:Play(popup.scale, { Scale = popup.target * 0.95 }, duration, "Dropdown")
	ctx.Animation:Play(popup.panel, { GroupTransparency = 1 }, duration, "Dropdown", function()
		if popup.ticket == ticket then
			popup.holder.Visible = false
		end
	end)
end

function PopupManager.Show(ctx: any, popup: any, anchor: GuiObject, width: number, height: number, onClose: (() -> ())?)
	PopupManager.Close(true)
	local gui: any = anchor:FindFirstAncestorOfClass("ScreenGui")
	if not gui then
		return false
	end
	popup.ticket += 1
	popup.ctx = ctx
	popup.onClose = onClose
	popup.backdrop.Parent = gui
	popup.holder.Parent = gui

	local scale = ctx.Scale()
	local view = gui.AbsoluteSize
	local probe = create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = gui })
	local origin = probe.AbsolutePosition
	probe:Destroy()
	local position = anchor.AbsolutePosition - origin
	local size = anchor.AbsoluteSize
	local x, y = Geometry.PlacePopup(position.X, position.Y, size.X, size.Y, width * scale, height * scale, view.X, view.Y, EDGE, GAP)

	popup.target = scale
	popup.holder.Position = UDim2.fromOffset(x, y)
	popup.holder.Size = UDim2.fromOffset(width, height)
	popup.holder.Visible = true
	popup.backdrop.Visible = true
	popup.scale.Scale = scale * 0.95
	current = popup

	-- the popup does not move with its anchor, so scrolling or dragging dismisses it
	popup.follow = anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if current == popup then
			PopupManager.Close()
		end
	end)

	local duration = ctx.Theme.Duration.Normal
	for index, shadow in popup.shadows do
		ctx.Animation:Play(shadow, { BackgroundTransparency = SHADOWS[index][2] }, duration, "Dropdown")
	end
	ctx.Animation:Play(popup.scale, { Scale = scale }, duration, "Dropdown")
	ctx.Animation:Play(popup.panel, { GroupTransparency = 0 }, duration, "Dropdown")
	return true
end

function PopupManager.Destroy(popup: any)
	if current == popup then
		PopupManager.Close(true)
	end
	popup.ticket += 1
	popup.backdrop:Destroy()
	popup.holder:Destroy()
end

return PopupManager
end

factories["UNFLOW/Components/Dropdown"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local PopupManager = require(Root.Managers.PopupManager)
local create = Helpers.Create

local Dropdown = Control.Extend()
local ITEM, ITEM_GAP, PAD, MAX_ROWS, MIN_WIDTH = 28, 2, 4, 6, 150

function Dropdown.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local rowHeight = theme.Height.Control
	local self = Control.new(Dropdown, ctx, parent, options, rowHeight)
	self.choices = options.Options or {}
	self.Value = options.Default or self.choices[1]
	self.Default = self.Value
	self.Open = false
	self.items = {} :: { [string]: any }

	self:Label({ Text = options.Title or "", TextColor3 = theme.SubText, Size = UDim2.new(0.45, 0, 0, rowHeight) })
	local head = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.55, 0, 0, rowHeight),
		BackgroundColor3 = theme.SurfaceSecondary,
		Text = "",
		Parent = self.Instance,
	}, { Helpers.Corner(theme.Radius.Medium), Helpers.Stroke(theme.Border) })
	self.valueLabel = self:Label({
		Parent = head,
		FontFace = typo.Component.Font,
		TextSize = typo.Component.Size,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Text = tostring(self.Value or "-"),
	})
	self.chevron = create("TextLabel", {
		Name = "Chevron",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		FontFace = theme.Font.Regular,
		TextSize = 8,
		TextColor3 = theme.SubText,
		Text = "▼",
		Parent = head,
	})
	self.head = head
	self:Track(head)
	ctx.Animation:Interactive(self.maid, head, function()
		return theme.SurfaceSecondary
	end, function()
		return theme.Hover
	end)
	self.maid:Give(head.Activated:Connect(function()
		if not self.Disabled then
			self:SetOpen(not self.Open)
		end
	end))
	self.maid:Give(function()
		if self.popup then
			PopupManager.Destroy(self.popup)
			self.popup = nil
		end
	end)
	return self:Ready()
end

-- built on first open, then reused
function Dropdown:_build()
	local ctx, theme = self.ctx, self.theme
	local typo = theme.Typography
	local popup = PopupManager.Create(ctx, "Dropdown")
	self.popup = popup
	local list = create("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD, PAD),
		Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2),
		CanvasSize = UDim2.fromOffset(0, math.max(0, #self.choices * (ITEM + ITEM_GAP) - ITEM_GAP)),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = theme.BorderHover,
		Parent = popup.panel,
	}, { Helpers.List(ITEM_GAP) })
	self.list = list

	for index, choice in self.choices do
		local item = create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(1, -4, 0, ITEM),
			BackgroundColor3 = theme.Surface,
			Text = "",
			Parent = list,
		}, { Helpers.Corner(theme.Radius.Small) })
		local text = self:Label({
			Parent = item,
			Text = tostring(choice),
			FontFace = typo.Component.Font,
			TextSize = typo.Description.Size,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -20, 1, 0),
		})
		local mark = create("Frame", {
			Name = "Mark",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 4, 0.5, 0),
			Size = UDim2.fromOffset(3, 12),
			BackgroundColor3 = theme.Accent,
			Parent = item,
		}, { Helpers.Round() })
		self.items[choice] = { button = item, text = text, mark = mark }
		item.MouseEnter:Connect(function()
			ctx.Animation:Play(item, { BackgroundColor3 = theme.Hover }, theme.Duration.Fast, "Hover")
		end)
		item.MouseLeave:Connect(function()
			ctx.Animation:Play(item, { BackgroundColor3 = theme.Surface }, theme.Duration.Fast, "Hover")
		end)
		item.Activated:Connect(function()
			if not self.Disabled then
				self:Set(choice)
				self:SetOpen(false)
			end
		end)
	end
	self:_markSelected()
end

function Dropdown:_markSelected()
	for choice, item in self.items do
		local selected = choice == self.Value
		item.mark.Visible = selected
		item.text.TextColor3 = if selected then self.theme.Text else self.theme.SubText
	end
end

function Dropdown:SetOpen(open: boolean)
	if open == self.Open then
		return
	end
	if not open then
		if PopupManager.Current() == self.popup then
			PopupManager.Close()
		end
		return
	end
	if self.Disabled or #self.choices == 0 then
		return
	end
	if not self.popup then
		self:_build()
	end
	local rows = math.min(#self.choices, MAX_ROWS)
	local height = rows * (ITEM + ITEM_GAP) - ITEM_GAP + PAD * 2
	local width = math.max(MIN_WIDTH, self.head.AbsoluteSize.X / self.ctx.Scale())
	self.Open = PopupManager.Show(self.ctx, self.popup, self.head, width, height, function()
		self.Open = false
		self.ctx.Animation:Play(self.chevron, { Rotation = 0 }, self.theme.Duration.Fast, "Dropdown")
	end)
	if self.Open then
		for _, item in self.items do
			item.button.BackgroundColor3 = self.theme.Surface
		end
		local index = table.find(self.choices, self.Value) or 1
		self.list.CanvasPosition = Vector2.new(0, math.max(0, index - MAX_ROWS) * (ITEM + ITEM_GAP))
		self.ctx.Animation:Play(self.chevron, { Rotation = 180 }, self.theme.Duration.Fast, "Dropdown")
	end
end

function Dropdown:Get(): string?
	return self.Value
end

function Dropdown:Set(value: string, silent: boolean?)
	if value == self.Value or not table.find(self.choices, value) then
		return
	end
	self.Value = value
	self.valueLabel.Text = tostring(value)
	self:_markSelected()
	self:Emit(value, silent)
end

return Dropdown
end

factories["UNFLOW/Components/Keybind"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Formatter = require(Root.Utilities.Formatter)

local Keybind = Control.Extend()

function Keybind.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local self = Control.new(Keybind, ctx, parent, options, theme.Height.Control)
	self.Value = options.Default
	self.Default = options.Default
	self.Recording = false
	self.Pressed = require(Root.Utilities.Signal).new()
	self.Released = require(Root.Utilities.Signal).new()
	self.maid:Give(self.Pressed)
	self.maid:Give(self.Released)

	local titled = options.Title ~= nil and options.Title ~= ""
	if titled then
		self:Label({ Text = options.Title, TextColor3 = theme.SubText, Size = UDim2.new(1, -84, 1, 0) })
	end
	self.chip = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = if titled then UDim2.new(0, 76, 1, 0) else UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.SurfaceSecondary,
		FontFace = theme.Font.Medium,
		TextSize = theme.TextSize.Small,
		TextColor3 = theme.SubText,
		Text = if self.Value then Formatter.Key(self.Value) else "Set key",
		Parent = self.Instance,
	}, { Helpers.Corner(theme.Radius.Small) })
	self.stroke = Helpers.Stroke(theme.Border)
	self.stroke.Parent = self.chip

	self:Track(self.chip)
	ctx.Animation:Interactive(self.maid, self.chip, function()
		return theme.SurfaceSecondary
	end, function()
		return theme.Hover
	end, true)
	self.maid:Give(self.chip.Activated:Connect(function()
		if self.Disabled or ctx.Input.Swallowing then
			return
		end
		if self.Recording then
			ctx.Input:CancelCapture(self)
		else
			self:StartRecording()
		end
	end))

	self.maid:Give(ctx.Input:Bind({
		key = function()
			if self.Disabled or self.Recording then
				return nil
			end
			return self.Value
		end,
		pressed = function()
			self.Pressed:Fire()
			Helpers.Call(options.OnPress)
		end,
		released = function()
			self.Released:Fire()
			Helpers.Call(options.OnRelease)
		end,
	}))
	self.maid:Give(function()
		ctx.Input:CancelCapture(self)
	end)
	return self:Ready()
end

function Keybind:_render()
	self.chip.Text = if self.Recording then "..." elseif self.Value then Formatter.Key(self.Value) else "Set key"
	self.stroke.Color = if self.Recording then self.theme.Accent else self.theme.Border
end

function Keybind:StartRecording()
	self.ctx.Input:ReleaseAll()
	self.ctx.Input:Capture(self, self.options.AllowMouseInput == true, function(key: EnumItem?)
		self.Recording = false
		if key then
			self:Set(key)
		end
		self:_render()
	end)
	self.Recording = true
	self:_render()
end

function Keybind:SetDisabled(disabled: boolean)
	if disabled then
		self.ctx.Input:CancelCapture(self)
		self.ctx.Input:ReleaseAll()
	end
	Control.SetDisabled(self, disabled)
end

function Keybind:Get(): EnumItem?
	return self.Value
end

function Keybind:Set(key: EnumItem?, silent: boolean?)
	if key == self.Value then
		return
	end
	self.ctx.Input:ReleaseAll()
	self.Value = key
	self:_render()
	self:Emit(key, silent)
end

return Keybind
end

factories["UNFLOW/Components/Label"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Label = Control.Extend()

function Label.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local self = Control.new(Label, ctx, parent, options, 22)
	self.text = self:Label({
		Text = options.Text or options.Title or "",
		TextColor3 = options.Color or theme.SubText,
		TextXAlignment = options.Align or Enum.TextXAlignment.Left,
	})
	return self:Ready()
end

function Label:SetText(text: string, color: Color3?)
	self.text.Text = text
	if color then
		self.text.TextColor3 = color
	end
end

return Label
end

factories["UNFLOW/Components/Paragraph"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Paragraph = Control.Extend()

function Paragraph.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo_body = theme.Typography.Body.Size
	local self = Control.new(Paragraph, ctx, parent, options, 0)
	self.Instance.AutomaticSize = Enum.AutomaticSize.Y
	self.text = self:Label({
		Text = options.Text or "",
		TextColor3 = theme.SubText,
		TextSize = typo_body,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = options.Align or Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
	})
	return self:Ready()
end

function Paragraph:SetText(text: string)
	self.text.Text = text
end

return Paragraph
end

factories["UNFLOW/Components/SegmentedControl"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local SegmentedControl = Control.Extend()

function SegmentedControl.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local choices: { string } = options.Options
	assert(choices and #choices > 0, "SegmentedControl: Options must be a non-empty array")
	local self = Control.new(SegmentedControl, ctx, parent, options, theme.Height.Control)
	self.choices = choices
	self.Value = if table.find(choices, options.Default) then options.Default else choices[1]
	self.Default = self.Value
	self.labels = {}

	local back = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.Inset,
		Parent = self.Instance,
	}, { Helpers.Corner(theme.Radius.Small), Helpers.Padding(3, 3) })
	self.indicator = create("Frame", {
		Size = UDim2.fromScale(1 / #choices, 1),
		BackgroundColor3 = theme.SurfaceSecondary,
		Parent = back,
	}, { Helpers.Corner(theme.Radius.Small), Helpers.Stroke(theme.Border) })

	for index, choice in choices do
		local button = create("TextButton", {
			Name = choice,
			BackgroundTransparency = 1,
			Position = UDim2.fromScale((index - 1) / #choices, 0),
			Size = UDim2.fromScale(1 / #choices, 1),
			FontFace = theme.Font.Medium,
			TextSize = theme.TextSize.Small,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = choice,
			ZIndex = 2,
			Parent = back,
		})
		self.labels[index] = button
		self:Track(button)
		self.maid:Give(button.Activated:Connect(function()
			if not self.Disabled then
				self:Set(choice)
			end
		end))
		self.maid:Give(button.MouseEnter:Connect(function()
			button.TextColor3 = theme.Text
		end))
		self.maid:Give(button.MouseLeave:Connect(function()
			button.TextColor3 = if self.Value == choice then theme.Text else theme.SubText
		end))
	end
	self:_render(true)
	return self:Ready()
end

function SegmentedControl:_render(instant: boolean?)
	local selected = table.find(self.choices, self.Value) :: number
	self.ctx.Animation:Play(
		self.indicator,
		{ Position = UDim2.fromScale((selected - 1) / #self.choices, 0) },
		if instant then 0 else self.theme.Duration.Normal
	)
	for index, label in self.labels do
		label.TextColor3 = if index == selected then self.theme.Text else self.theme.SubText
	end
end

function SegmentedControl:Get(): string
	return self.Value
end

function SegmentedControl:Set(value: string, silent: boolean?)
	if value == self.Value or not table.find(self.choices, value) then
		return
	end
	self.Value = value
	self:_render()
	self:Emit(value, silent)
end

return SegmentedControl
end

factories["UNFLOW/Components/Slider"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Formatter = require(Root.Utilities.Formatter)
local Geometry = require(Root.Utilities.Geometry)
local Icons = require(Root.Utilities.Icons)

local Slider = Control.Extend()

local ROW = 20
local THUMB = 12
local TRACK = 3

function Slider.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local self = Control.new(Slider, ctx, parent, options, theme.Height.Slider)
	self.Min = options.Min or 0
	self.Max = options.Max or 100
	assert(self.Max > self.Min, "Slider: Max must be greater than Min")
	self.Step = options.Step or 1
	self.Value = Geometry.Snap(options.Default or self.Min, self.Min, self.Max, self.Step)
	self.Default = self.Value
	local accent = options.AccentColor or theme.Accent
	local reset = options.Resettable ~= false
	local right = if reset then ROW + 4 else 0

	self:Label({ Text = options.Title or "", TextColor3 = theme.SubText, Size = UDim2.new(1, -70, 0, ROW) })
	self.valueLabel = self:Label({
		FontFace = typo.Value.Font,
		TextSize = typo.Value.Size,
		TextColor3 = options.ValueColor or theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -right, 0, 0),
		Size = UDim2.fromOffset(60, ROW),
	})
	if reset then
		local button = create("TextButton", {
			Name = "Reset",
			Text = "",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(ROW, ROW),
			Parent = self.Instance,
		}, { Icons.Refresh(theme.SubText) })
		self:Track(button)
		self.maid:Give(button.Activated:Connect(function()
			if not self.Disabled then
				self:Reset()
			end
		end))
	end

	local hit = create("TextButton", {
		Name = "Hit",
		Text = "",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, ROW),
		Size = UDim2.new(1, 0, 1, -ROW),
		Parent = self.Instance,
	})
	self.track = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -THUMB, 0, TRACK),
		BackgroundColor3 = theme.SurfaceSecondary,
		Parent = hit,
	}, { Helpers.Round() })
	self.fill = create("Frame", { BackgroundColor3 = accent, Size = UDim2.fromScale(0, 1), Parent = self.track }, { Helpers.Round() })
	self.thumb = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(THUMB, THUMB),
		BackgroundColor3 = theme.Knob,
		ZIndex = 2,
		Parent = self.track,
	}, { Helpers.Round() })
	local thumbScale = create("UIScale", { Parent = self.thumb })
	self:_render(true)

	self:Track(hit)
	self.maid:Give(hit.MouseEnter:Connect(function()
		if not self.Disabled then
			ctx.Animation:Play(thumbScale, { Scale = 1.15 }, theme.Duration.Fast)
		end
	end))
	self.maid:Give(hit.MouseLeave:Connect(function()
		ctx.Animation:Play(thumbScale, { Scale = 1 }, theme.Duration.Fast)
	end))
	self.maid:Give(hit.InputBegan:Connect(function(input: InputObject)
		if self.Disabled then
			return
		end
		self:Drag(input, function(position: Vector3)
			local width = self.track.AbsoluteSize.X
			if width <= 0 then
				return
			end
			local alpha = math.clamp((position.X - self.track.AbsolutePosition.X) / width, 0, 1)
			self:Set(self.Min + alpha * (self.Max - self.Min), false, true)
		end)
	end))
	return self:Ready()
end

function Slider:_render(instant: boolean?)
	local alpha = (self.Value - self.Min) / (self.Max - self.Min)
	local duration = if instant then 0 else self.theme.Duration.Fast
	self.ctx.Animation:Play(self.fill, { Size = UDim2.fromScale(alpha, 1) }, duration)
	self.ctx.Animation:Play(self.thumb, { Position = UDim2.fromScale(alpha, 0.5) }, duration)
	self.valueLabel.Text = Formatter.Number(self.Value, self.options.Precision, self.options.Suffix)
end

function Slider:Get(): number
	return self.Value
end

function Slider:Set(value: number, silent: boolean?, instant: boolean?)
	local snapped = Geometry.Snap(value, self.Min, self.Max, self.Step)
	if snapped == self.Value then
		return
	end
	self.Value = snapped
	self:_render(instant)
	self:Emit(snapped, silent)
end

return Slider
end

factories["UNFLOW/Components/Toggle"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Toggle = Control.Extend()

local KNOB_INSET = 2

function Toggle.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local size: Vector2 = options.Size or Vector2.new(30, 16)
	local described = options.Description ~= nil
	local self = Control.new(Toggle, ctx, parent, options, if described then 44 else theme.Height.Toggle)
	self.Value = options.Default == true
	self.Default = self.Value
	self.accent = options.AccentColor or theme.Accent

	self:Label({
		Text = options.Title or "",
		Size = UDim2.new(1, -size.X - 8, if described then 0.5 else 1, 0),
	})
	if described then
		self:Label({
			Text = options.Description,
			FontFace = typo.Description.Font,
			TextColor3 = theme.SubText,
			TextSize = typo.Description.Size,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, -size.X - 8, 0.5, 0),
		})
	end

	self.track = create("TextButton", {
		Text = "",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = if self.Value then self.accent else theme.SurfaceSecondary,
		Parent = self.Instance,
	}, { Helpers.Round() })
	self.stroke = Helpers.Stroke(theme.Border)
	self.stroke.Parent = self.track
	self.knobSize = size.Y - KNOB_INSET * 2
	self.knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(self.knobSize, self.knobSize),
		Parent = self.track,
	}, { Helpers.Round() })
	self:_render(true)

	self:Track(self.track)
	self.maid:Give(self.track.Activated:Connect(function()
		if not self.Disabled then
			self:Set(not self.Value)
		end
	end))
	self.maid:Give(self.track.MouseEnter:Connect(function()
		ctx.Animation:Play(self.stroke, { Color = self.accent }, theme.Duration.Fast)
	end))
	self.maid:Give(self.track.MouseLeave:Connect(function()
		ctx.Animation:Play(self.stroke, { Color = theme.Border }, theme.Duration.Fast)
	end))
	return self:Ready()
end

function Toggle:_render(instant: boolean?)
	local theme, on = self.theme, self.Value
	local duration = if instant then 0 else theme.Duration.Normal
	self.ctx.Animation:Play(self.track, { BackgroundColor3 = if on then self.accent else theme.SurfaceSecondary }, duration, "Toggle")
	self.ctx.Animation:Play(self.knob, {
		Position = if on then UDim2.new(1, -self.knobSize - KNOB_INSET, 0.5, 0) else UDim2.new(0, KNOB_INSET, 0.5, 0),
		BackgroundColor3 = if on then theme.Knob else theme.SubText,
	}, duration, "Toggle")
end

function Toggle:Get(): boolean
	return self.Value
end

function Toggle:Set(value: boolean, silent: boolean?)
	if value == self.Value then
		return
	end
	self.Value = value == true
	self:_render()
	self:Emit(self.Value, silent)
end

return Toggle
end

factories["UNFLOW/Core/Animation"] = function(script, require)
local TweenService = game:GetService("TweenService")

local Animation = {}
Animation.__index = Animation

local EASES: { [string]: { any } } = {
	Open = { Enum.EasingStyle.Quint, Enum.EasingDirection.Out },
	Close = { Enum.EasingStyle.Quart, Enum.EasingDirection.In },
	Toggle = { Enum.EasingStyle.Sine, Enum.EasingDirection.Out },
	Dropdown = { Enum.EasingStyle.Quart, Enum.EasingDirection.Out },
	Hover = { Enum.EasingStyle.Sine, Enum.EasingDirection.Out },
	Logo = { Enum.EasingStyle.Back, Enum.EasingDirection.Out },
}

function Animation.new(theme: any)
	return setmetatable({
		_theme = theme,
		_active = {} :: any,
		_infos = {} :: { [string]: any },
		Enabled = true,
	}, Animation)
end

function Animation:_info(seconds: number, ease: string?): any
	local key = `{seconds}/{ease or "Default"}`
	local info = self._infos[key]
	if not info then
		local pair = ease and EASES[ease]
		info = TweenInfo.new(
			seconds,
			if pair then pair[1] else self._theme.EasingStyle,
			if pair then pair[2] else self._theme.EasingDirection
		)
		self._infos[key] = info
	end
	return info
end

-- One tween owns a property at a time. onDone only runs when the goal was actually reached.
function Animation:Play(instance: any, goal: { [string]: any }, duration: number?, ease: string?, onDone: (() -> ())?)
	local seconds = duration or self._theme.Duration.Normal
	local active = self._active[instance]

	local needed = false
	local orphans: any = nil
	for property, value in goal do
		local running = active and active[property]
		if running then
			needed = true
			running.tween:Cancel()
			for other, target in running.goal do
				if active[other] == running then
					active[other] = nil
					if goal[other] == nil then
						orphans = orphans or {}
						orphans[other] = target
					end
				end
			end
		elseif instance[property] ~= value then
			needed = true
		end
	end
	if orphans then
		self:Play(instance, orphans, seconds, ease)
		active = self._active[instance]
	end

	if not needed or not self.Enabled or seconds <= 0 then
		for property, value in goal do
			instance[property] = value
		end
		if active and next(active) == nil then
			self._active[instance] = nil
		end
		if onDone then
			onDone()
		end
		return
	end

	if not active then
		active = {}
		self._active[instance] = active
	end
	local tween = TweenService:Create(instance, self:_info(seconds, ease), goal)
	local record = { tween = tween, goal = goal }
	for property in goal do
		active[property] = record
	end
	tween.Completed:Once(function(state)
		for property in goal do
			if active[property] == record then
				active[property] = nil
			end
		end
		if next(active) == nil and self._active[instance] == active then
			self._active[instance] = nil
		end
		tween:Destroy()
		if onDone and state == Enum.PlaybackState.Completed then
			onDone()
		end
	end)
	tween:Play()
end

function Animation:Set(instance: any, goal: { [string]: any })
	self:Play(instance, goal, 0)
end

function Animation:CancelAll()
	for _, active in self._active do
		for _, record in active do
			record.tween:Cancel()
		end
	end
	table.clear(self._active)
end

function Animation:Interactive(maid: any, button: any, idle: () -> Color3, hover: () -> Color3, press: boolean?)
	local scale: any = nil
	if press then
		scale = Instance.new("UIScale")
		scale.Parent = button
	end
	local function release()
		if scale then
			self:Play(scale, { Scale = 1 }, self._theme.Duration.Fast, "Hover")
		end
	end
	maid:Give(button.MouseEnter:Connect(function()
		if button.Active then
			self:Play(button, { BackgroundColor3 = hover() }, self._theme.Duration.Fast, "Hover")
		end
	end))
	maid:Give(button.MouseLeave:Connect(function()
		self:Play(button, { BackgroundColor3 = idle() }, self._theme.Duration.Fast, "Hover")
		release()
	end))
	maid:Give(button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if scale and button.Active and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			self:Play(scale, { Scale = self._theme.PressScale }, self._theme.Duration.Fast, "Hover")
		end
	end))
	maid:Give(button.InputEnded:Connect(release))
end

return Animation
end

factories["UNFLOW/Core/Container"] = function(script, require)
local Root = script.Parent.Parent
local Helpers = require(Root.Utilities.Helpers)
local Components = Root.Components

local Container = {}
Container.__index = Container

local NAMES = {
	"Toggle", "Slider", "Button", "Keybind", "Dropdown", "Label",
	"Divider", "Paragraph", "SegmentedControl", "CircularControl",
}

function Container.new(ctx: any, body: GuiObject, weights: { number }?, gap: number?): any
	return setmetatable({
		ctx = ctx,
		Body = body,
		_count = 0,
		_weights = weights,
		_gap = gap or 0,
		_items = {} :: { any },
	}, Container)
end

function Container:_place(instance: GuiObject)
	self._count += 1
	instance.LayoutOrder = self._count
	local weights = self._weights
	if weights then
		local total = 0
		for _, weight in weights do
			total += weight
		end
		local share = (weights[self._count] or 1) / total
		local trim = self._gap * (#weights - 1) / #weights
		instance.Size = UDim2.new(share, -trim, instance.Size.Y.Scale, instance.Size.Y.Offset)
	end
end

for _, name in NAMES do
	local component = require(Components[name])
	Container["Create" .. name] = function(self: any, options: any?): any
		local control = component.new(self.ctx, self.Body, options or {})
		self:_place(control.Instance)
		table.insert(self._items, control)
		return control
	end
end

function Container:CreateRow(options: any?): any
	local config = options or {}
	local gap = config.Gap or self.ctx.Theme.Spacing.Small
	local frame = Helpers.Create("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		Parent = self.Body,
	}, { Helpers.List(gap, Enum.FillDirection.Horizontal) })
	self:_place(frame)
	local row = Container.new(self.ctx, frame, config.Weights or { 1, 1 }, gap)
	table.insert(self._items, row)
	return row
end

function Container:Destroy()
	for _, item in self._items do
		item:Destroy()
	end
	table.clear(self._items)
end

return Container
end

factories["UNFLOW/Core/Control"] = function(script, require)
local Root = script.Parent.Parent
local Maid = require(Root.Utilities.Maid)
local Signal = require(Root.Utilities.Signal)
local Helpers = require(Root.Utilities.Helpers)

local Control = {}
Control.__index = Control

function Control.new(class: any, ctx: any, parent: Instance, options: any, height: number?): any
	local self = setmetatable({
		ctx = ctx,
		theme = ctx.Theme,
		options = options,
		maid = Maid.new(),
		Changed = Signal.new(),
		Disabled = false,
		_buttons = {} :: { any },
	}, class)
	self.Instance = Helpers.Create("Frame", {
		Name = options.Title or "Control",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height or ctx.Theme.Height.Control),
		LayoutOrder = options.LayoutOrder or 0,
		Parent = parent,
	})
	self.maid:Give(self.Instance)
	self.maid:Give(self.Changed)
	return self
end

function Control:Label(props: { [string]: any }): any
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = self.theme.Font.Medium,
		TextSize = self.theme.TextSize.Body,
		TextColor3 = self.theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.fromScale(1, 1),
		Parent = self.Instance,
	}
	for key, value in props do
		base[key] = value
	end
	return Helpers.Create("TextLabel", base)
end

function Control:Drag(input: InputObject, move: (Vector3) -> ())
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
		return
	end
	local scroller = self.Instance:FindFirstAncestorOfClass("ScrollingFrame")
	self.ctx.Input:EndDrag()
	if scroller then
		scroller.ScrollingEnabled = false
	end
	self.ctx.Input:BeginDrag(input, move, function()
		if scroller then
			scroller.ScrollingEnabled = true
		end
	end)
end

function Control:Track(button: any)
	table.insert(self._buttons, button)
	button.Active = not self.Disabled
end

function Control:Ready()
	if self.Get and self.options.Persist ~= false then
		self.ctx.State:Register(self, self.options.Flag)
		self.maid:Give(function()
			self.ctx.State:Unregister(self)
		end)
	end
	if self.options.Disabled or self.options.Enabled == false then
		self:SetDisabled(true)
	end
	return self
end

function Control:Emit(value: any, silent: boolean?)
	if not silent then
		self.Changed:Fire(value)
		Helpers.Call(self.options.Callback, value)
	end
end

function Control:SetDisabled(disabled: boolean)
	self.Disabled = disabled
	for _, button in self._buttons do
		button.Active = not disabled
	end
	local veil = self._veil
	if disabled and not veil then
		veil = Helpers.Create("TextButton", {
			Name = "Veil",
			Text = "",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = self.theme.Surface,
			BackgroundTransparency = 1 - self.theme.DisabledTransparency,
			ZIndex = 50,
			Parent = self.Instance,
		})
		self._veil = veil
	elseif not disabled and veil then
		veil:Destroy()
		self._veil = nil
	end
end

function Control:Reset()
	if self.Set then
		self:Set(self.Default)
	end
end

function Control:Destroy()
	self.maid:Destroy()
end

function Control.Extend(): any
	local class = setmetatable({}, Control)
	class.__index = class
	return class
end

return Control
end

factories["UNFLOW/Core/InputManager"] = function(script, require)
local UserInputService = game:GetService("UserInputService")
local Maid = require(script.Parent.Parent.Utilities.Maid)
local Helpers = require(script.Parent.Parent.Utilities.Helpers)

local InputManager = {}
InputManager.__index = InputManager

local MOUSE_BUTTONS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true,
}

local function keyOf(input: InputObject): EnumItem?
	if input.UserInputType == Enum.UserInputType.Keyboard then
		return input.KeyCode
	end
	if MOUSE_BUTTONS[input.UserInputType] then
		return input.UserInputType
	end
	return nil
end

function InputManager.new()
	local self = setmetatable({
		_maid = Maid.new(),
		_drag = nil :: any,
		_capture = nil :: any,
		_binds = {} :: { [any]: any },
		Swallowing = false,
	}, InputManager)

	self._maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
		self:_began(input, processed)
	end))
	self._maid:Give(UserInputService.InputChanged:Connect(function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local isMouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if isMouse or input == drag.input then
			drag.move(input.Position)
		end
	end))
	self._maid:Give(UserInputService.InputEnded:Connect(function(input)
		self:_ended(input)
	end))
	self._maid:Give(UserInputService.WindowFocusReleased:Connect(function()
		self:EndDrag()
		self:CancelCapture()
		self:ReleaseAll()
	end))
	return self
end

function InputManager:BeginDrag(input: InputObject, move: (Vector3) -> (), finished: (() -> ())?)
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
		return
	end
	self:EndDrag()
	self._drag = { input = input, move = move, finished = finished }
	move(input.Position)
end

function InputManager:EndDrag()
	local drag = self._drag
	self._drag = nil
	if drag and drag.finished then
		drag.finished()
	end
end

function InputManager:Capture(owner: any, allowMouse: boolean, done: (EnumItem?) -> ())
	self:CancelCapture()
	self._capture = { owner = owner, allowMouse = allowMouse, done = done }
end

function InputManager:CancelCapture(owner: any?)
	local capture = self._capture
	if capture and (owner == nil or capture.owner == owner) then
		self._capture = nil
		capture.done(nil)
	end
end

function InputManager:Bind(bind: any): () -> ()
	self._binds[bind] = bind
	return function()
		self:_release(bind)
		self._binds[bind] = nil
	end
end

function InputManager:_release(bind: any)
	if bind.down then
		bind.down = nil
		Helpers.Call(bind.released)
	end
end

function InputManager:ReleaseAll()
	for bind in table.clone(self._binds) do
		self:_release(bind)
	end
end

function InputManager:_began(input: InputObject, processed: boolean)
	local key = keyOf(input)
	local capture = self._capture
	if capture then
		if not key then
			return
		end
		if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then
			self:CancelCapture()
		elseif key == Enum.UserInputType.MouseButton1 or (MOUSE_BUTTONS[key :: any] and not capture.allowMouse) then
			self:CancelCapture()
			self.Swallowing = true
		elseif key ~= Enum.KeyCode.Unknown then
			self._capture = nil
			self.Swallowing = MOUSE_BUTTONS[key :: any] == true
			capture.done(key)
		end
		return
	end
	if not key or UserInputService:GetFocusedTextBox() then
		return
	end
	-- snapshot: a callback may add or remove binds
	for bind in table.clone(self._binds) do
		if self._binds[bind] and (bind.anyProcessed or not processed) and bind.key() == key and not bind.down then
			bind.down = input.UserInputType
			bind.downKey = key
			Helpers.Call(bind.pressed)
		end
	end
end

function InputManager:_ended(input: InputObject)
	local drag = self._drag
	if drag then
		local mouseUp = drag.input.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if mouseUp or input == drag.input then
			self:EndDrag()
		end
	end
	local key = keyOf(input)
	for bind in table.clone(self._binds) do
		if bind.down and bind.downKey == key then
			self:_release(bind)
		end
	end
	if self.Swallowing and MOUSE_BUTTONS[input.UserInputType] then
		task.delay(0.05, function()
			self.Swallowing = false
		end)
	end
end

function InputManager:Destroy()
	self:EndDrag()
	self:CancelCapture()
	self:ReleaseAll()
	table.clear(self._binds)
	self._maid:Destroy()
end

return InputManager
end

factories["UNFLOW/Core/Section"] = function(script, require)
local Root = script.Parent.Parent
local Helpers = require(Root.Utilities.Helpers)
local Maid = require(Root.Utilities.Maid)
local Container = require(script.Parent.Container)
local Toggle = require(Root.Components.Toggle)
local create = Helpers.Create

local Section = {}

local TITLE_HEIGHT = 22
local DESCRIPTION_HEIGHT = 17

function Section.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local maid = Maid.new()
	local described = options.Description ~= nil

	local card = create("Frame", {
		Name = options.Title or "Section",
		BackgroundColor3 = theme.Surface,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		Parent = parent,
	}, {
		Helpers.Corner(theme.Radius.Medium),
		Helpers.Stroke(theme.Border, theme.Stroke, 0.45),
		Helpers.Padding(theme.Spacing.LG, theme.Spacing.MD + 2),
		Helpers.List(theme.Spacing.SM),
	})
	maid:Give(card)

	if options.Fill and parent:IsA("ScrollingFrame") then
		local function stretch()
			card.Size = UDim2.new(1, 0, 0, math.max(0, math.floor(parent.AbsoluteSize.Y / ctx.Scale()) - 2))
		end
		maid:Give(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(stretch))
		stretch()
	end

	local header = create("TextButton", {
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, if described then TITLE_HEIGHT + DESCRIPTION_HEIGHT else TITLE_HEIGHT),
		LayoutOrder = 1,
		Parent = card,
	})
	local function text(value: string, props: { [string]: any }): any
		local base: { [string]: any } = {
			BackgroundTransparency = 1,
			Text = value,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -44, 0, TITLE_HEIGHT),
			Parent = header,
		}
		for key, item in props do
			base[key] = item
		end
		return create("TextLabel", base)
	end
	local title = text(options.Title or "", {
		FontFace = typo.Section.Font,
		TextSize = typo.Section.Size,
		TextColor3 = theme.Text,
	})
	if described then
		text(options.Description, {
			FontFace = typo.Description.Font,
			TextSize = typo.Description.Size,
			TextColor3 = theme.SubText,
			Position = UDim2.fromOffset(0, TITLE_HEIGHT - 1),
			Size = UDim2.new(1, -44, 0, DESCRIPTION_HEIGHT),
		})
	end
	if options.Status then
		title.AutomaticSize = Enum.AutomaticSize.X
		title.Size = UDim2.fromOffset(0, TITLE_HEIGHT)
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = options.Status,
			Parent = header,
		}, { Helpers.Round() })
		local function follow()
			dot.Position = UDim2.fromOffset(title.AbsoluteSize.X / ctx.Scale() + 7, TITLE_HEIGHT / 2)
		end
		maid:Give(title:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow))
		follow()
	end

	local holder = create("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		LayoutOrder = 2,
		Parent = card,
	})
	local body = create("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		Parent = holder,
	}, { Helpers.List(theme.Spacing.SM), Helpers.Padding(1, 1) })

	local self: any = Container.new(ctx, body)
	self.Instance = card
	self.Expanded = true

	if options.Toggle then
		local config = table.clone(options.Toggle)
		config.Title = ""
		config.Compact = true
		config.MenuTitle = options.Title
		config.Size = config.Size or Vector2.new(30, 16)
		local toggle = Toggle.new(ctx, header, config)
		toggle.Instance.AnchorPoint = Vector2.new(1, 0)
		toggle.Instance.Position = UDim2.fromScale(1, 0)
		local function fit(width: number)
			toggle.Instance.Size = UDim2.fromOffset(width, TITLE_HEIGHT)
			for _, child in header:GetChildren() do
				if child:IsA("TextLabel") and child.AutomaticSize ~= Enum.AutomaticSize.X then
					child.Size = UDim2.new(1, -(width + 8), 0, child.Size.Y.Offset)
				end
			end
		end
		toggle.OnWidth = fit
		fit(toggle.CompactWidth or 34)
		self.Toggle = toggle
		maid:Give(toggle)
	end

	local generation = 0
	function self:SetExpanded(expanded: boolean, instant: boolean?)
		if expanded == self.Expanded then
			return
		end
		self.Expanded = expanded
		generation += 1
		local ticket = generation
		local duration = if instant then 0 else theme.Duration.Slow
		local current = holder.AbsoluteSize.Y / ctx.Scale()
		holder.ClipsDescendants = true
		holder.AutomaticSize = Enum.AutomaticSize.None
		holder.Size = UDim2.new(1, 0, 0, current)
		if expanded then
			holder.Visible = true
		end
		local target = if expanded then body.AbsoluteSize.Y / ctx.Scale() else 0
		ctx.Animation:Play(holder, { Size = UDim2.new(1, 0, 0, target) }, duration)
		task.delay(duration, function()
			if ticket ~= generation then
				return
			end
			if expanded then
				holder.Size = UDim2.fromScale(1, 0)
				holder.AutomaticSize = Enum.AutomaticSize.Y
				holder.ClipsDescendants = false
			else
				holder.Visible = false
			end
		end)
	end

	if options.Collapsible then
		maid:Give(header.Activated:Connect(function()
			self:SetExpanded(not self.Expanded)
		end))
		if options.DefaultExpanded == false then
			self:SetExpanded(false, true)
		end
	end

	local destroyChildren = self.Destroy
	function self:Destroy()
		generation += 1
		destroyChildren(self)
		maid:Destroy()
	end

	return self
end

return Section
end

factories["UNFLOW/Core/StateManager"] = function(script, require)
local StateManager = {}
StateManager.__index = StateManager

function StateManager.new()
	return setmetatable({ _controls = {} :: { any }, _flags = {} :: { [string]: any } }, StateManager)
end

function StateManager:Register(control: any, flag: string?)
	table.insert(self._controls, control)
	if flag then
		if self._flags[flag] then
			warn("[UNFLOW] duplicate Flag: " .. flag)
		end
		self._flags[flag] = control
	end
end

function StateManager:Unregister(control: any)
	local index = table.find(self._controls, control)
	if index then
		table.remove(self._controls, index)
	end
	for flag, owner in self._flags do
		if owner == control then
			self._flags[flag] = nil
		end
	end
end

function StateManager:Get(flag: string): any
	local control = self._flags[flag]
	return if control then control:Get() else nil
end

function StateManager:Set(flag: string, value: any)
	local control = self._flags[flag]
	if control then
		control:Set(value)
	end
end

function StateManager:Snapshot(): { [string]: any }
	local values = {}
	for flag, control in self._flags do
		values[flag] = control:Get()
	end
	return values
end

function StateManager:ResetAll()
	for _, control in table.clone(self._controls) do
		control:Reset()
	end
end

return StateManager
end

factories["UNFLOW/Core/Tab"] = function(script, require)
local Root = script.Parent.Parent
local Helpers = require(Root.Utilities.Helpers)
local Section = require(script.Parent.Section)
local Container = require(script.Parent.Container)
local create = Helpers.Create

local Tab = {}
Tab.__index = Tab

function Tab.new(ctx: any, parent: Instance, name: string, options: any): any
	local theme = ctx.Theme
	local page = create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = parent,
	})
	local split = options.LeftWidth or theme.Layout.ColumnSplit
	local gap = theme.Layout.Gutter
	local function column(position: UDim2, size: UDim2): any
		return create("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = position,
			Size = size,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = theme.Border,
			Parent = page,
		}, { Helpers.List(gap), Helpers.Padding(1, 1) })
	end
	local left = column(UDim2.new(), UDim2.new(split, -gap / 2, 1, 0))
	local right = column(UDim2.new(split, gap / 2, 0, 0), UDim2.new(1 - split, -gap / 2, 1, 0))
	return setmetatable({
		ctx = ctx,
		Name = name,
		Hidden = options.Hidden == true,
		Page = page,
		Columns = { Left = left, Right = right },
		_sections = {} :: { any },
		_order = { Left = 0, Right = 0 },
		_halfRow = {} :: { [string]: any },
	}, Tab)
end

function Tab:CreateSection(options: any): any
	if type(options) == "string" then
		options = { Title = options }
	end
	local side: string = options.Column or "Left"
	local column = assert(self.Columns[side], "Column must be Left or Right")
	local parent = column
	local row = self._halfRow[side]
	local gap = self.ctx.Theme.Layout.Gutter
	if options.Half then
		if not row then
			self._order[side] += 1
			row = {
				frame = create("Frame", {
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.Y,
					Size = UDim2.fromScale(1, 0),
					LayoutOrder = self._order[side],
					Parent = column,
				}, { Helpers.List(gap, Enum.FillDirection.Horizontal) }),
				count = 0,
			}
			self._halfRow[side] = row
		end
		parent = row.frame
	else
		self._halfRow[side] = nil
	end

	local section = Section.new(self.ctx, parent, options)
	if options.Half then
		row.count += 1
		section.Instance.Size = UDim2.new(0.5, -gap / 2, 0, 0)
		section.Instance.LayoutOrder = row.count
		if row.count == 2 then
			self._halfRow[side] = nil
		end
	else
		self._order[side] += 1
		section.Instance.LayoutOrder = self._order[side]
	end
	table.insert(self._sections, section)
	return section
end

function Tab:Destroy()
	for _, section in self._sections do
		section:Destroy()
	end
	table.clear(self._sections)
	self.Page:Destroy()
end

return Tab
end

factories["UNFLOW/Core/Window"] = function(script, require)
local Players = game:GetService("Players")

local Root = script.Parent.Parent
local Helpers = require(Root.Utilities.Helpers)
local Maid = require(Root.Utilities.Maid)
local Signal = require(Root.Utilities.Signal)
local Icons = require(Root.Utilities.Icons)
local Geometry = require(Root.Utilities.Geometry)
local Theme = require(script.Parent.Theme)
local Animation = require(script.Parent.Animation)
local InputManager = require(script.Parent.InputManager)
local StateManager = require(script.Parent.StateManager)
local Tab = require(script.Parent.Tab)
local create = Helpers.Create

local Window = {}
Window.__index = Window

local MARGIN = 8
local INTRO_WIDTH, INTRO_HEIGHT = 240, 120

function Window.new(options: any): any
	local theme = Theme.Resolve(options.Theme)
	local defaultSize: Vector2 = theme.Layout.WindowSize
	local self = setmetatable({
		theme = theme,
		options = options,
		maid = Maid.new(),
		Visible = true,
		Minimized = false,
		Destroyed = false,
		Closed = Signal.new(),
		SettingsPressed = Signal.new(),
		Destroying = Signal.new(),
		ToggleKeyChanged = Signal.new(),
		_tabs = {} :: { any },
		_userScale = options.Scale or 1,
		_scale = 1,
		_placed = false,
		center = Vector2.new(),
		_size = options.Size or UDim2.fromOffset(defaultSize.X, defaultSize.Y),
	}, Window)
	self.width = self._size.X.Offset
	self.height = self._size.Y.Offset
	assert(self.width > 0 and self.height > 0, "Window Size must use offsets (UDim2.fromOffset)")

	self.input = self.maid:Give(InputManager.new())
	self.state = StateManager.new()
	self.animation = Animation.new(theme)
	self.ctx = {
		Theme = theme,
		Animation = self.animation,
		Input = self.input,
		State = self.state,
		-- the live scale, so AbsoluteSize / Scale() stays stable while the window animates
		Scale = function()
			return if self.uiScale then self.uiScale.Scale else self._scale
		end,
		Toggles = {} :: { [any]: boolean },
		IsReserved = function(key: any): boolean
			return key == self.ToggleKey
		end,
		Status = function(message: string, kind: string?)
			self:SetStatus(message, kind)
		end,
	}

	local playerGui = options.Parent or Players.LocalPlayer:WaitForChild("PlayerGui")
	self.gui = self.maid:Give(create("ScreenGui", {
		Name = "UNFLOW_" .. (options.Title or "Window"),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = options.DisplayOrder or 20,
		Parent = playerGui,
	}))
	self.root = create("CanvasGroup", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(self.width, self.height),
		BackgroundColor3 = theme.Background,
		ClipsDescendants = true,
		Parent = self.gui,
	}, { Helpers.Corner(theme.Radius.Large), Helpers.Stroke(theme.Border) })
	self.uiScale = create("UIScale", { Parent = self.root })

	self:_buildHeader()
	self:_buildBody()
	self:_buildFooter()
	if options.Resizable then
		self:_buildResizeGrip()
	end

	self:_layout()
	self.maid:Give(self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:_layout()
	end))

	self.ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	self.maid:Give(self.input:Bind({
		anyProcessed = true,
		key = function()
			return self.ToggleKey
		end,
		pressed = function()
			self:ToggleVisibility()
		end,
	}))

	if options.Intro == false then
		self.uiScale.Scale = self._scale * 0.96
		self.animation:Play(self.uiScale, { Scale = self._scale }, theme.Duration.Slow, "Open")
	else
		self:_playIntro()
	end
	return self
end

function Window:_layout()
	local view = self.gui.AbsoluteSize
	self._scale = Geometry.FitScale(view.X, view.Y, self.width, self.height, MARGIN, self._userScale)
	self.animation:Set(self.uiScale, { Scale = self._scale })
	if not self._placed and view.X > 0 and view.Y > 0 then
		self._placed = true
		self.center = Vector2.new(view.X / 2, math.max(0, (view.Y - self.height * self._scale) / 2))
	end
	self:_moveTo(self.center.X, self.center.Y)
end

function Window:_moveTo(x: number, y: number)
	local view = self.gui.AbsoluteSize
	local shownHeight = if self.Minimized then self.theme.Height.Header else self.height
	if view.X > 0 and view.Y > 0 then
		x, y = Geometry.ClampTopCenter(x, y, self.width * self._scale, shownHeight * self._scale, view.X, view.Y)
	end
	self.center = Vector2.new(x, y)
	self.root.Position = UDim2.fromOffset(x, y)
end

function Window:_headerButton(icon: any, order: number, onClick: () -> (), label: string?): any
	local theme = self.theme
	local button = create("TextButton", {
		Text = "",
		LayoutOrder = order,
		Size = UDim2.fromOffset(if label then 0 else 26, 26),
		AutomaticSize = if label then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
		BackgroundColor3 = theme.SurfaceSecondary,
		BackgroundTransparency = if label then 0 else 1,
		Parent = self.actions,
	}, { Helpers.Corner(theme.Radius.Small), icon })
	if label then
		Helpers.Stroke(theme.Border).Parent = button
		local list: any = Helpers.List(6, Enum.FillDirection.Horizontal)
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.Parent = button
		Helpers.Padding(9, 0).Parent = button
		icon.AnchorPoint = Vector2.new(0, 0)
		icon.LayoutOrder = 1
		create("TextLabel", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			LayoutOrder = 2,
			FontFace = theme.Typography.Nav.Font,
			TextSize = theme.Typography.Nav.Size,
			TextColor3 = theme.Text,
			Text = label,
			Parent = button,
		})
	end
	local pressScale = create("UIScale", { Parent = button })
	self.maid:Give(button.MouseEnter:Connect(function()
		self.animation:Play(button, { BackgroundTransparency = 0, BackgroundColor3 = theme.Hover }, theme.Duration.Fast)
		Icons.Tint(icon, theme.Text)
	end))
	self.maid:Give(button.MouseLeave:Connect(function()
		self.animation:Play(button, {
			BackgroundTransparency = if label then 0 else 1,
			BackgroundColor3 = theme.SurfaceSecondary,
		}, theme.Duration.Fast)
		self.animation:Play(pressScale, { Scale = 1 }, theme.Duration.Fast)
		Icons.Tint(icon, theme.SubText)
	end))
	self.maid:Give(button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			self.animation:Play(pressScale, { Scale = theme.PressScale }, theme.Duration.Fast)
		end
	end))
	self.maid:Give(button.InputEnded:Connect(function()
		self.animation:Play(pressScale, { Scale = 1 }, theme.Duration.Fast)
	end))
	self.maid:Give(button.Activated:Connect(onClick))
	return button
end

function Window:_buildHeader()
	local theme, options = self.theme, self.options
	local typo = theme.Typography
	local header = create("Frame", {
		Name = "Header",
		BackgroundColor3 = theme.Header,
		Active = true,
		Size = UDim2.new(1, 0, 0, theme.Height.Header),
		Parent = self.root,
	}, { Helpers.Corner(theme.Radius.Large) })
	self.headerEdge = create("Frame", {
		Name = "Edge",
		BackgroundColor3 = theme.Header,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, theme.Radius.Large),
		Parent = header,
	}, {
		create("Frame", {
			BackgroundColor3 = theme.Border,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, theme.Stroke),
		}),
	})

	local left = create("Frame", {
		Name = "Brand",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(theme.Spacing.LG, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, theme.Height.Header),
		Parent = header,
	}, { Helpers.List(theme.Spacing.SM + 2, Enum.FillDirection.Horizontal) })
	left:FindFirstChildOfClass("UIListLayout").VerticalAlignment = Enum.VerticalAlignment.Center

	create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), LayoutOrder = 1, Parent = left },
		{ Icons.Logo(theme.Accent, theme.AccentSecondary) })
	local function text(value: string, order: number, role: any, color: Color3): any
		return create("TextLabel", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			LayoutOrder = order,
			FontFace = role.Font,
			TextSize = role.Size,
			TextColor3 = color,
			Text = value,
			Parent = left,
		})
	end
	text(options.Title or "UNFLOW", 2, typo.AppTitle, theme.Text)
	self.indicatorDot = create("Frame", {
		Size = UDim2.fromOffset(6, 6),
		LayoutOrder = 3,
		BackgroundColor3 = theme.Success,
		Parent = left,
	}, { Helpers.Round() })
	self.indicatorText = text(options.Subtitle or "ONLINE", 4, typo.Status, theme.SubText)

	self.tabBar = create("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		Visible = false,
		Parent = header,
	}, { Helpers.List(2, Enum.FillDirection.Horizontal) })

	self.actions = create("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -theme.Spacing.MD - 2, 0, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, theme.Height.Header),
		Parent = header,
	}, { Helpers.List(theme.Spacing.XS, Enum.FillDirection.Horizontal) })
	local layout = self.actions:FindFirstChildOfClass("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center

	self:_headerButton(Icons.Refresh(theme.SubText), 1, function()
		if options.OnRefresh then
			Helpers.Call(options.OnRefresh)
		else
			self:ResetAll()
		end
	end, options.RefreshLabel or "Reset all")
	self:_headerButton(Icons.Gear(theme.SubText), 2, function()
		self.SettingsPressed:Fire()
	end)
	self:_headerButton(Icons.Close(theme.SubText), 4, function()
		self:SetVisible(false)
	end)

	self.maid:Give(header.InputBegan:Connect(function(input: InputObject)
		local start, origin = input.Position, self.center
		self.input:BeginDrag(input, function(position: Vector3)
			self:_moveTo(origin.X + position.X - start.X, origin.Y + position.Y - start.Y)
		end)
	end))
end

function Window:_buildBody()
	local theme = self.theme
	local margin = theme.Layout.Margin
	local top = theme.Height.Header + theme.Spacing.SM + 2
	local bottom = theme.Height.Footer + theme.Spacing.SM + 2
	self.body = create("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(margin, top),
		Size = UDim2.new(1, -margin * 2, 1, -top - bottom),
		Parent = self.root,
	})
end

function Window:_buildFooter()
	local theme = self.theme
	local typo = theme.Typography
	local footer = create("Frame", {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, theme.Height.Footer),
		BackgroundColor3 = theme.Footer,
		Parent = self.root,
	}, { Helpers.Corner(theme.Radius.Large) })
	self.footer = footer
	create("Frame", {
		Name = "Edge",
		BackgroundColor3 = theme.Footer,
		Size = UDim2.new(1, 0, 0, theme.Radius.Large),
		Parent = footer,
	}, {
		create("Frame", {
			BackgroundColor3 = theme.Border,
			Size = UDim2.new(1, 0, 0, theme.Stroke),
		}),
	})
	self.statusRing = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, theme.Spacing.LG, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		Parent = footer,
	}, { Helpers.Round(), Icons.Check(theme.Success) })
	self.statusStroke = Helpers.Stroke(theme.Success)
	self.statusStroke.Parent = self.statusRing
	self.statusText = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(theme.Spacing.LG + 18 + theme.Spacing.SM + 2, 0),
		Size = UDim2.new(1, -120, 1, 0),
		FontFace = typo.Status.Font,
		TextSize = typo.Status.Size,
		TextColor3 = theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "Ready",
		Parent = footer,
	})
	local exit = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -theme.Spacing.MD, 0.5, 0),
		Size = UDim2.fromOffset(64, 24),
		BackgroundTransparency = 1,
		FontFace = typo.Status.Font,
		TextSize = typo.Status.Size,
		TextColor3 = theme.SubText,
		Text = self.options.ExitLabel or "Exit",
		Parent = footer,
	})
	self.maid:Give(exit.MouseEnter:Connect(function()
		self.animation:Play(exit, { TextColor3 = theme.Danger }, theme.Duration.Fast)
	end))
	self.maid:Give(exit.MouseLeave:Connect(function()
		self.animation:Play(exit, { TextColor3 = theme.SubText }, theme.Duration.Fast)
	end))
	self.maid:Give(exit.Activated:Connect(function()
		self:Destroy()
	end))
end

function Window:_buildResizeGrip()
	local theme = self.theme
	local minimum: Vector2 = self.options.MinSize or theme.Layout.MinSize
	local maximum: Vector2 = self.options.MaxSize or theme.Layout.MaxSize
	self.grip = create("TextButton", {
		Name = "Grip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Text = "◢",
		TextSize = 10,
		TextColor3 = theme.Muted,
		ZIndex = 20,
		Parent = self.root,
	})
	self.maid:Give(self.grip.InputBegan:Connect(function(input: InputObject)
		local start = input.Position
		local width, height = self.width, self.height
		local leftEdge = self.center.X - width * self._scale / 2
		local scale = self._scale
		self.input:BeginDrag(input, function(position: Vector3)
			self.width = math.clamp(width + (position.X - start.X) / scale, minimum.X, maximum.X)
			self.height = math.clamp(height + (position.Y - start.Y) / scale, minimum.Y, maximum.Y)
			self.root.Size = UDim2.fromOffset(self.width, self.height)
			self.center = Vector2.new(leftEdge + self.width * self._scale / 2, self.center.Y)
			self:_layout()
		end)
	end))
end

function Window:CreateTab(name: string, options: any?): any
	local tab = Tab.new(self.ctx, self.body, name, options or {})
	table.insert(self._tabs, tab)
	if not tab.Hidden then
		local theme = self.theme
		local nav = theme.Typography.Nav
		local button = create("TextButton", {
			Name = name,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			BackgroundColor3 = theme.SurfaceSecondary,
			BackgroundTransparency = 1,
			FontFace = nav.Font,
			TextSize = nav.Size,
			TextColor3 = theme.SubText,
			Text = name,
			LayoutOrder = #self._tabs,
			Parent = self.tabBar,
		}, { Helpers.Corner(theme.Radius.Small), Helpers.Padding(10, 0) })
		tab.Button = button
		self.maid:Give(button.Activated:Connect(function()
			self:SelectTab(tab)
		end))
		self.maid:Give(button.MouseEnter:Connect(function()
			if self.ActiveTab ~= tab then
				self.animation:Play(button, { TextColor3 = theme.Text }, theme.Duration.Fast)
			end
		end))
		self.maid:Give(button.MouseLeave:Connect(function()
			if self.ActiveTab ~= tab then
				self.animation:Play(button, { TextColor3 = theme.SubText }, theme.Duration.Fast)
			end
		end))
		local visible = 0
		for _, other in self._tabs do
			if not other.Hidden then
				visible += 1
			end
		end
		self.tabBar.Visible = visible > 1
	end
	if not self.ActiveTab then
		self:SelectTab(tab)
	else
		self:SelectTab(self.ActiveTab)
	end
	return tab
end

function Window:SelectTab(tab: any)
	self.input:CancelCapture()
	self.input:EndDrag()
	self.ActiveTab = tab
	for _, other in self._tabs do
		local active = other == tab
		other.Page.Visible = active
		if other.Button then
			self.animation:Play(other.Button, {
				BackgroundTransparency = if active then 0 else 1,
				TextColor3 = if active then self.theme.Text else self.theme.SubText,
			}, self.theme.Duration.Fast)
		end
	end
end

function Window:SetVisible(visible: boolean)
	if self.Destroyed or visible == self.Visible then
		return
	end
	self:_finishIntro()
	self.Visible = visible
	self.input:CancelCapture()
	self.input:EndDrag()
	local duration = self.theme.Duration.Normal
	if visible then
		if not self.root.Visible then
			self.root.GroupTransparency = 1
			self.uiScale.Scale = self._scale * 0.94
			self.root.Visible = true
		end
		self.animation:Play(self.uiScale, { Scale = self._scale }, duration, "Open")
		self.animation:Play(self.root, { GroupTransparency = 0 }, duration, "Open")
	else
		self.animation:Play(self.uiScale, { Scale = self._scale * 0.94 }, duration, "Close")
		self.animation:Play(self.root, { GroupTransparency = 1 }, duration, "Close", function()
			if not self.Visible and not self.Destroyed then
				self.root.Visible = false
			end
		end)
		self.Closed:Fire()
	end
end

function Window:Show()
	self:SetVisible(true)
end

function Window:Hide()
	self:SetVisible(false)
end

function Window:ToggleVisibility()
	self:SetVisible(not self.Visible)
end

function Window:IsVisible(): boolean
	return self.Visible and not self.Destroyed
end

function Window:GetToggleKey(): EnumItem
	return self.ToggleKey
end

function Window:SetToggleKey(key: any): boolean
	if self.Destroyed or typeof(key) ~= "EnumItem" or key.EnumType ~= Enum.KeyCode
		or key == Enum.KeyCode.Unknown or key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace
	then
		return false
	end
	if key == self.ToggleKey then
		return true
	end
	self.ToggleKey = key
	for toggle in table.clone(self.ctx.Toggles) do
		if toggle.BoundKey == key then
			toggle:SetKeybind(nil)
		end
	end
	self.ToggleKeyChanged:Fire(key)
	return true
end

-- Intro: a separate empty card animates, so the real window is laid out once and never resized.
function Window:_playIntro()
	local theme = self.theme
	self.root.GroupTransparency = 1
	local card = create("CanvasGroup", {
		Name = "Intro",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = theme.Background,
		Size = UDim2.fromOffset(INTRO_WIDTH, INTRO_HEIGHT),
		GroupTransparency = 1,
		ZIndex = 60,
		Parent = self.gui,
	}, { Helpers.Corner(theme.Radius.Large), Helpers.Stroke(theme.Border) })
	local logo = create("ImageLabel", {
		Name = "Logo",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 8),
		Size = UDim2.fromOffset(192, 64),
		ImageTransparency = 1,
		Parent = card,
	})
	local logoScale = create("UIScale", { Scale = 0.86, Parent = logo })
	local intro = { card = card, logo = logo, logoScale = logoScale, started = false }
	self._intro = intro

	local function middle(): UDim2
		return UDim2.fromOffset(self.center.X, self.center.Y + self.height * self._scale / 2)
	end

	local function expand()
		if self._intro ~= intro then
			return
		end
		card.Position = middle()
		self.animation:Play(card, {
			Size = UDim2.fromOffset(self.width * self._scale, self.height * self._scale),
		}, 0.34, "Open", function()
			if self._intro ~= intro then
				return
			end
			self.animation:Play(self.root, { GroupTransparency = 0 }, 0.22, "Open")
			self.animation:Play(card, { GroupTransparency = 1 }, 0.22, "Open", function()
				if self._intro == intro then
					self:_finishIntro()
				end
			end)
		end)
	end

	function intro.start(asset: string?)
		if intro.started or self._intro ~= intro then
			return
		end
		intro.started = true
		card.Position = middle()
		self.animation:Play(card, { GroupTransparency = 0 }, 0.18, "Open")
		if not asset then
			task.delay(0.2, expand)
			return
		end
		logo.Image = asset
		self.animation:Play(logo, { ImageTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.45, "Open")
		self.animation:Play(logoScale, { Scale = 1 }, 0.5, "Logo", function()
			task.delay(0.2, expand)
		end)
	end

	-- never leave the window invisible if the logo request hangs
	task.delay(3, function()
		intro.start(nil)
	end)
	task.defer(function()
		local asset = if self.options.Logo ~= false and self._loadLogo then self:_loadLogo() else nil
		intro.start(asset)
	end)
end

function Window:_finishIntro()
	local intro = self._intro
	if not intro then
		return
	end
	self._intro = nil
	self.animation:Set(intro.card, { GroupTransparency = 1 })
	self.animation:Set(intro.logo, { ImageTransparency = 1, Position = UDim2.fromScale(0.5, 0.5) })
	self.animation:Set(intro.logoScale, { Scale = 1 })
	intro.card:Destroy()
	self.animation:Set(self.root, { GroupTransparency = 0 })
end

function Window:SetMinimized(minimized: boolean)
	if minimized == self.Minimized then
		return
	end
	self.Minimized = minimized
	self.input:CancelCapture()
	self.input:EndDrag()
	local duration = self.theme.Duration.Slow
	self.headerEdge.Visible = not minimized
	if not minimized then
		self.body.Visible = true
		self.footer.Visible = true
	end
	if self.grip then
		self.grip.Visible = not minimized
	end
	self.animation:Play(self.root, {
		Size = UDim2.fromOffset(self.width, if minimized then self.theme.Height.Header else self.height),
	}, duration)
	self:_moveTo(self.center.X, self.center.Y)
	task.delay(duration, function()
		if self.Minimized and not self.Destroyed then
			self.body.Visible = false
			self.footer.Visible = false
		end
	end)
end

function Window:SetStatus(message: string, kind: string?)
	if self.Destroyed then
		return
	end
	local color = if kind == "Warning" then self.theme.Warning
		elseif kind == "Error" then self.theme.Danger
		else self.theme.Success
	self.statusText.Text = message
	self.statusStroke.Color = color
	Icons.Tint(self.statusRing, color)
end

function Window:SetIndicator(text: string, color: Color3?)
	self.indicatorText.Text = text
	if color then
		self.indicatorDot.BackgroundColor3 = color
	end
end

function Window:GetValue(flag: string): any
	return self.state:Get(flag)
end

function Window:SetValue(flag: string, value: any)
	self.state:Set(flag, value)
end

function Window:GetValues(): { [string]: any }
	return self.state:Snapshot()
end

function Window:ResetAll()
	self.input:CancelCapture()
	self.state:ResetAll()
	self:SetStatus("Configuration reset to defaults")
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Destroying:Fire()
	self.input:EndDrag()
	self.input:ReleaseAll()
	self._intro = nil
	self.animation:CancelAll()
	for _, tab in self._tabs do
		tab:Destroy()
	end
	table.clear(self._tabs)
	self.maid:Destroy()
	self.Closed:Destroy()
	self.SettingsPressed:Destroy()
	self.ToggleKeyChanged:Destroy()
	self.Destroying:Destroy()
end

return Window
end

factories["UNFLOW/Utilities/Formatter"] = function(script, require)
local Formatter = {}

function Formatter.Number(value: number, precision: number?, suffix: string?): string
	return string.format("%." .. tostring(precision or 0) .. "f", value) .. (suffix or "")
end

local SHORT_NAMES: { [string]: string } = {
	MouseButton1 = "MB1",
	MouseButton2 = "MB2",
	MouseButton3 = "MB3",
	PageDown = "PGDN",
	PageUp = "PGUP",
	LeftShift = "LSHIFT",
	RightShift = "RSHIFT",
	LeftControl = "LCTRL",
	RightControl = "RCTRL",
	LeftAlt = "LALT",
	RightAlt = "RALT",
}

function Formatter.Key(key: EnumItem?): string
	if not key then
		return ""
	end
	return SHORT_NAMES[key.Name] or string.upper(key.Name)
end

return Formatter
end

factories["UNFLOW/Utilities/Geometry"] = function(script, require)
local Geometry = {}

function Geometry.Snap(value: number, min: number, max: number, step: number): number
	if value ~= value then
		return min
	end
	value = math.clamp(value, min, max)
	if step > 0 and value < max then
		value = min + math.floor((value - min) / step + 0.5) * step
		value = math.floor(value * 1e6 + 0.5) / 1e6
	end
	return math.clamp(value, min, max)
end

function Geometry.AngleFromTop(dx: number, dy: number): number
	return math.deg(math.atan2(dx, -dy))
end

function Geometry.WedgeRotation(side: "Left" | "Right", angle: number): number
	if side == "Right" then
		return angle
	end
	return 180 - angle
end

function Geometry.OnCircle(angle: number, radius: number): (number, number)
	local rad = math.rad(angle)
	return math.sin(rad) * radius, -math.cos(rad) * radius
end

function Geometry.FitScale(viewW: number, viewH: number, w: number, h: number, margin: number, userScale: number): number
	if viewW <= 0 or viewH <= 0 then
		return userScale
	end
	return math.max(0.1, math.min(userScale, (viewW - margin * 2) / w, (viewH - margin * 2) / h))
end

function Geometry.ClampTopCenter(x: number, y: number, w: number, h: number, viewW: number, viewH: number): (number, number)
	local half = w / 2
	local cx = if w >= viewW then viewW / 2 else math.clamp(x, half, viewW - half)
	local cy = math.clamp(y, 0, math.max(0, viewH - h))
	return cx, cy
end

return Geometry
end

factories["UNFLOW/Utilities/Helpers"] = function(script, require)
local Helpers = {}

function Helpers.Create(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance: any = Instance.new(className)
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	if instance:IsA("GuiButton") then
		instance.AutoButtonColor = false
	end
	local parent = nil
	for name, value in props or {} do
		if name == "Parent" then
			parent = value
		else
			instance[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

function Helpers.Corner(radius: number): Instance
	return Helpers.Create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Helpers.Round(): Instance
	return Helpers.Create("UICorner", { CornerRadius = UDim.new(1, 0) })
end

function Helpers.Stroke(color: Color3, thickness: number?, transparency: number?): any
	return Helpers.Create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Helpers.Padding(x: number, y: number): Instance
	return Helpers.Create("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Helpers.List(gap: number, direction: Enum.FillDirection?): Instance
	return Helpers.Create("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = direction or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

function Helpers.Call(callback: any, ...: any)
	if callback then
		task.spawn(callback, ...)
	end
end

return Helpers
end

factories["UNFLOW/Utilities/Icons"] = function(script, require)
local Helpers = require(script.Parent.Helpers)
local create = Helpers.Create

local Icons = {}

local function holder(size: number): Frame
	return create("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
end

local function bar(parent: Instance, color: Color3, x: number, y: number, w: number, h: number, rotation: number?)
	create("Frame", {
		Name = "Ink",
		BackgroundColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Rotation = rotation or 0,
		Parent = parent,
	}, { Helpers.Round() })
end

local function ring(parent: Instance, color: Color3, diameter: number): any
	local frame = create("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(diameter, diameter),
		Parent = parent,
	}, { Helpers.Round() })
	local stroke = Helpers.Stroke(color, 1.5)
	stroke.Parent = frame
	return stroke
end

function Icons.Minimize(color: Color3): Frame
	local icon = holder(14)
	bar(icon, color, 7, 7, 10, 1)
	return icon
end

function Icons.Close(color: Color3): Frame
	local icon = holder(14)
	bar(icon, color, 7, 7, 12, 1, 45)
	bar(icon, color, 7, 7, 12, 1, -45)
	return icon
end

function Icons.Check(color: Color3): Frame
	local icon = holder(14)
	bar(icon, color, 4.5, 8.5, 5, 1.5, 45)
	bar(icon, color, 8.8, 7, 8.5, 1.5, -50)
	return icon
end

function Icons.Refresh(color: Color3): Frame
	local icon = holder(14)
	local stroke = ring(icon, color, 9)
	Helpers.Create("UIGradient", {
		Rotation = -45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.72, 0),
			NumberSequenceKeypoint.new(0.73, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = stroke,
	})
	bar(icon, color, 11, 3.5, 4, 1.5, 0)
	bar(icon, color, 12, 4.8, 1.5, 4, 0)
	return icon
end

function Icons.Gear(color: Color3): Frame
	local icon = holder(16)
	for index = 0, 3 do
		bar(icon, color, 8, 8, 2.5, 15, index * 45)
	end
	create("Frame", {
		Name = "Ink",
		BackgroundColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		Parent = icon,
	}, { Helpers.Round() })
	create("Frame", {
		Name = "Hole",
		BackgroundColor3 = Color3.fromRGB(18, 20, 24),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 4),
		ZIndex = 2,
		Parent = icon,
	}, { Helpers.Round() })
	return icon
end

function Icons.Logo(primary: Color3, secondary: Color3): Frame
	local icon = holder(24)
	bar(icon, primary, 12, 12, 24, 3, 32)
	bar(icon, secondary, 12, 12, 24, 3, -32)
	bar(icon, primary, 12, 12, 18, 2, 0)
	create("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		Rotation = 45,
		Parent = icon,
	})
	return icon
end

function Icons.Tint(icon: Instance, color: Color3)
	for _, child in icon:GetDescendants() do
		if child:IsA("UIStroke") then
			child.Color = color
		elseif child:IsA("Frame") and child.Name == "Ink" then
			child.BackgroundColor3 = color
		end
	end
end

return Icons
end

factories["UNFLOW/Utilities/Maid"] = function(script, require)
local Maid = {}
Maid.__index = Maid

type Maid = typeof(setmetatable({} :: { _tasks: { any } }, Maid))

local function dispose(item: any)
	local kind = typeof(item)
	if kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "function" then
		item()
	elseif kind == "thread" then
		pcall(task.cancel, item)
	elseif kind == "table" and item.Destroy then
		item:Destroy()
	elseif kind == "table" and item.Disconnect then
		item:Disconnect()
	end
end

function Maid.new(): Maid
	return setmetatable({ _tasks = {} }, Maid)
end

function Maid.Give<T>(self: Maid, item: T): T
	table.insert(self._tasks, item)
	return item
end

function Maid.Destroy(self: Maid)
	local tasks = self._tasks
	self._tasks = {}
	for index = #tasks, 1, -1 do
		local ok, err = pcall(dispose, tasks[index])
		if not ok then
			warn("[UNFLOW] cleanup failed: " .. tostring(err))
		end
	end
end

return Maid
end

factories["UNFLOW/Utilities/Signal"] = function(script, require)
local Signal = {}
Signal.__index = Signal

type Connection = { Disconnect: (Connection) -> () }

function Signal.new()
	return setmetatable({ _listeners = {} :: { [any]: (...any) -> () } }, Signal)
end

function Signal:Connect(callback: (...any) -> ()): Connection
	local key = {}
	self._listeners[key] = callback
	local listeners = self._listeners
	return {
		Disconnect = function()
			listeners[key] = nil
		end,
	}
end

function Signal:Fire(...: any)
	local snapshot = {}
	for _, callback in self._listeners do
		table.insert(snapshot, callback)
	end
	for _, callback in snapshot do
		task.spawn(callback, ...)
	end
end

function Signal:Destroy()
	table.clear(self._listeners)
end

return Signal
end

factories["UNFLOW"] = function(script, require)
local Window = require(script.Core.Window)

local Library = { Version = "4.0.0", _windows = {} :: { any } }

function Library:CreateWindow(options: any?): any
	local window = Window.new(options or {})
	table.insert(self._windows, window)
	window.Destroying:Connect(function()
		local index = table.find(self._windows, window)
		if index then
			table.remove(self._windows, index)
		end
	end)
	return window
end

function Library:Destroy()
	for _, window in table.clone(self._windows) do
		window:Destroy()
	end
end

return Library
end

local function wrap(path: string, patch: (any, any, any) -> any)
	local base = factories[path]
	assert(base, "UNFLOW patch: base factory missing: " .. path)
	factories[path] = function(script, require)
		return patch(base(script, require), script, require)
	end
end

factories["UNFLOW/Core/Theme"] = function(script, require)
	local Theme = {}

	local function rgb(r: number, g: number, b: number): Color3
		return Color3.fromRGB(r, g, b)
	end

	local function dark(): { [string]: any }
		local fonts = {
			Regular = Font.fromEnum(Enum.Font.Gotham),
			Medium = Font.fromEnum(Enum.Font.GothamMedium),
			Bold = Font.fromEnum(Enum.Font.GothamBold),
		}
		return {
			Background = rgb(14, 15, 17),
			Header = rgb(19, 20, 23),
			Footer = rgb(17, 18, 21),
			Surface = rgb(25, 26, 30),
			SurfaceSecondary = rgb(30, 31, 35),
			Inset = rgb(17, 18, 21),
			Border = rgb(46, 48, 53),
			BorderHover = rgb(68, 71, 78),
			Hover = rgb(39, 41, 46),
			Text = rgb(240, 241, 244),
			SubText = rgb(160, 163, 170),
			Muted = rgb(112, 116, 124),
			Accent = rgb(55, 155, 220),
			AccentHover = rgb(75, 175, 235),
			AccentSecondary = rgb(55, 195, 200),
			Success = rgb(65, 190, 145),
			Warning = rgb(225, 175, 75),
			Danger = rgb(225, 80, 100),
			Knob = rgb(240, 243, 247),

			Spacing = {
				XS = 4, SM = 8, MD = 10, LG = 12, XL = 16,
				Tight = 4, Small = 6, Medium = 10, Large = 12,
			},
			Radius = { Small = 6, Medium = 8, Large = 10 },

			Typography = {
				AppTitle = { Font = fonts.Bold, Size = 16 },
				Nav = { Font = fonts.Medium, Size = 11 },
				PageTitle = { Font = fonts.Bold, Size = 14 },
				Section = { Font = fonts.Bold, Size = 13 },
				Component = { Font = fonts.Medium, Size = 12 },
				Body = { Font = fonts.Regular, Size = 11 },
				Description = { Font = fonts.Regular, Size = 10 },
				Button = { Font = fonts.Medium, Size = 11 },
				Value = { Font = fonts.Medium, Size = 12 },
				Status = { Font = fonts.Regular, Size = 10 },
			},
			TextSize = { Small = 11, Body = 12, Title = 14, Brand = 16 },
			Font = fonts,

			Height = { Header = 44, Footer = 34, Control = 30, Button = 34, Slider = 36, Toggle = 26, Dropdown = 34 },
			ToggleSize = Vector2.new(38, 20),
			Layout = {
				WindowSize = Vector2.new(640, 550),
				MinSize = Vector2.new(580, 490),
				MaxSize = Vector2.new(760, 650),
				ColumnSplit = 0.48,
				Gutter = 8,
				Margin = 10,
				ContentWidth = 480,
			},
			Stroke = 1,
			Duration = { Fast = 0.12, Normal = 0.2, Slow = 0.28 },
			EasingStyle = Enum.EasingStyle.Quint,
			EasingDirection = Enum.EasingDirection.Out,
			DisabledTransparency = 0.55,
			PressScale = 0.97,
		}
	end

	local PRESETS = { Dark = dark }

	function Theme.Resolve(source: any): { [string]: any }
		local base = if type(source) == "string" and PRESETS[source] then PRESETS[source]() else dark()
		if type(source) == "table" then
			for key, value in source do
				if type(value) == "table" and type(base[key]) == "table" then
					for inner, innerValue in value do
						base[key][inner] = innerValue
					end
				else
					base[key] = value
				end
			end
		end
		return base
	end

	return Theme
end

wrap("UNFLOW/Utilities/Helpers", function(Helpers, script, require)
	local Typography = require(script.Parent.Typography)
	local rawCreate = Helpers.Create
	function Helpers.Create(className: string, props: any?, children: any?): any
		local instance = rawCreate(className, props, children)
		if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
			Typography.Bind(instance)
		end
		return instance
	end
	return Helpers
end)

factories["UNFLOW/Managers/LogoManager"] = function(script, require)
	local LogoManager = {}

	LogoManager.DefaultUrl = "https://media.discordapp.net/attachments/1531728306745905294/1582597718797451324/logo.png?ex=6b23547b&is=6b2202fb&hm=f2caa391f1bd23208a2b654ff7d96e508ead8218e5ebea52404c990b88238139&format=webp&quality=lossless&width=2048&height=683"
	LogoManager.Folder = "UNFLOW/assets"
	LogoManager.File = "logo.png"

	local env = if type(getgenv) == "function" then getgenv() else _G
	local function global(name: string): any
		local value = env[name]
		if type(value) == "function" then
			return value
		end
		return nil
	end

	function LogoManager.DetectImageKind(bytes: string): string?
		if #bytes < 16 then
			return nil
		end
		if string.sub(bytes, 1, 8) == "\137PNG\r\n\26\n" then
			return "png"
		end
		if string.sub(bytes, 1, 3) == "\255\216\255" then
			return "jpeg"
		end
		if string.sub(bytes, 1, 4) == "RIFF" and string.sub(bytes, 9, 12) == "WEBP" then
			return "webp"
		end
		return nil
	end

	function LogoManager.RewriteFormat(url: string, format: string): string
		local rewritten = string.gsub(url, "([?&]format=)[^&]*", "%1" .. format)
		return rewritten
	end

	function LogoManager.DecodeExpiry(url: string): number?
		local hex = string.match(url, "[?&]ex=(%x+)")
		return if hex then tonumber(hex, 16) else nil
	end

	local function httpRequest(): any
		local direct = global("request") or global("http_request")
		if direct then
			return direct
		end
		for _, name in { "syn", "http", "fluxus" } do
			local library = env[name]
			if type(library) == "table" and type(library.request) == "function" then
				return library.request
			end
		end
		return nil
	end

	local function ensureFolder(folder: string)
		local isfolder, makefolder = global("isfolder"), global("makefolder")
		if not (isfolder and makefolder) then
			return
		end
		local built = ""
		for part in string.gmatch(folder, "[^/]+") do
			built = if built == "" then part else built .. "/" .. part
			if not isfolder(built) then
				pcall(makefolder, built)
			end
		end
	end

	local function paths(config: any?): (string, string)
		local settings = config or {}
		local folder = settings.Folder or LogoManager.Folder
		return folder, folder .. "/" .. (settings.File or LogoManager.File)
	end

	local cache: { [string]: string } = {}
	local loading: { [string]: boolean } = {}

	function LogoManager.Load(config: any?): (string?, string?)
		local _, path = paths(config)
		while loading[path] do
			task.wait()
		end
		if cache[path] then
			return cache[path], nil
		end
		loading[path] = true
		local ok, asset, reason = pcall(LogoManager.Fetch, config)
		loading[path] = nil
		if not ok then
			return nil, tostring(asset)
		end
		if asset then
			cache[path] = asset
		end
		return asset, reason
	end

	function LogoManager.Fetch(config: any?): (string?, string?)
		local url = (config and config.Url) or LogoManager.DefaultUrl
		local folder, path = paths(config)
		local isfile, readfile, writefile = global("isfile"), global("readfile"), global("writefile")
		local getAsset = global("getcustomasset") or global("getsynasset")
		if not (isfile and readfile and writefile) then
			return nil, "executor has no isfile/readfile/writefile, cannot cache the logo"
		end
		if not getAsset then
			return nil, "executor has no getcustomasset/getsynasset"
		end
		ensureFolder(folder)

		local problems = {}
		if isfile(path) then
			local okRead, bytes = pcall(readfile, path)
			local kind = if okRead and type(bytes) == "string" then LogoManager.DetectImageKind(bytes) else nil
			if kind == "png" or kind == "jpeg" then
				local okAsset, asset = pcall(getAsset, path)
				if okAsset and type(asset) == "string" and asset ~= "" then
					return asset, nil
				end
				table.insert(problems, "getcustomasset failed on the cached file")
			else
				table.insert(problems, "cached file is missing or corrupted (not PNG/JPEG), re-downloading")
			end
		end

		local request = httpRequest()
		if not request then
			table.insert(problems, "executor has no HTTP request function")
			return nil, table.concat(problems, "; ")
		end

		local candidates = { LogoManager.RewriteFormat(url, "png") }
		if candidates[1] ~= url then
			table.insert(candidates, url)
		end
		for index, candidate in candidates do
			local okCall, response = pcall(request, { Url = candidate, Method = "GET" })
			if not okCall or type(response) ~= "table" then
				table.insert(problems, `attempt {index}: request error`)
			elseif response.Success == false or (response.StatusCode and response.StatusCode ~= 200) then
				table.insert(problems, `attempt {index}: HTTP {tostring(response.StatusCode)}`)
			elseif type(response.Body) ~= "string" then
				table.insert(problems, `attempt {index}: empty body`)
			else
				local kind = LogoManager.DetectImageKind(response.Body)
				if kind == "png" or kind == "jpeg" then
					if pcall(writefile, path, response.Body) then
						local okAsset, asset = pcall(getAsset, path)
						if okAsset and type(asset) == "string" and asset ~= "" then
							return asset, nil
						end
						table.insert(problems, `attempt {index}: getcustomasset failed after saving`)
					else
						table.insert(problems, `attempt {index}: writefile failed`)
					end
				elseif kind == "webp" then
					table.insert(problems, `attempt {index}: server sent WebP, which Roblox cannot display`)
				else
					table.insert(problems, `attempt {index}: response is not a recognised image ({#response.Body} bytes)`)
				end
			end
		end
		local expiry = LogoManager.DecodeExpiry(url)
		if expiry and os.time() > expiry then
			table.insert(problems, `the URL's ex= timestamp ({expiry}) has passed, so the signed link has expired`)
		end
		return nil, table.concat(problems, "; ")
	end

	function LogoManager.Invalidate(config: any?)
		local _, path = paths(config)
		cache[path] = nil
		local delfile, writefile = global("delfile"), global("writefile")
		if delfile then
			pcall(delfile, path)
		elseif writefile then
			pcall(writefile, path, "")
		end
	end

	return LogoManager
end

wrap("UNFLOW/Components/Toggle", function(Toggle)
	local rawNew = Toggle.new
	function Toggle.new(ctx: any, parent: Instance, options: any): any
		if not options.Size then
			options = table.clone(options)
			options.Size = ctx.Theme.ToggleSize
		end
		return rawNew(ctx, parent, options)
	end
	return Toggle
end)

wrap("UNFLOW/Core/Section", function(Section)
	local rawNew = Section.new
	function Section.new(ctx: any, parent: Instance, options: any): any
		if options.Toggle and not options.Toggle.Size then
			options = table.clone(options)
			options.Toggle = table.clone(options.Toggle)
			options.Toggle.Size = ctx.Theme.ToggleSize
		end
		return rawNew(ctx, parent, options)
	end
	return Section
end)

wrap("UNFLOW/Components/Dropdown", function(Dropdown)
	local rawNew = Dropdown.new
	local scopedThemes = setmetatable({}, { __mode = "k" }) :: any
	function Dropdown.new(ctx: any, parent: Instance, options: any): any
		local theme = ctx.Theme
		local scoped = scopedThemes[theme]
		if not scoped then
			scoped = table.clone(theme)
			scoped.Height = table.clone(theme.Height)
			scoped.Height.Control = theme.Height.Dropdown or theme.Height.Control
			scopedThemes[theme] = scoped
		end
		return rawNew(setmetatable({ Theme = scoped }, { __index = ctx }), parent, options)
	end
	return Dropdown
end)

wrap("UNFLOW/Core/Tab", function(Tab)
	local rawNew = Tab.new
	function Tab.new(ctx: any, parent: Instance, name: string, options: any): any
		options = options or {}
		local tab = rawNew(ctx, parent, name, options)
		local width = options.ContentWidth
		if width == true then
			width = ctx.Theme.Layout.ContentWidth
		end
		if type(width) == "number" then
			tab.Columns.Left.Size = UDim2.new(0, width, 1, 0)
			tab.Columns.Right.Visible = false
		end
		return tab
	end
	return Tab
end)

wrap("UNFLOW/Core/Window", function(Window, script, require)
	local Helpers = require(script.Parent.Parent.Utilities.Helpers)
	local LogoManager = require(script.Parent.Parent.Managers.LogoManager)
	local ContentProvider = game:GetService("ContentProvider")

	local rawBuildHeader = Window._buildHeader
	function Window:_buildHeader()
		rawBuildHeader(self)
		if self.options.Logo ~= false then
			self:_buildBranding()
		end
	end

	function Window:_loadLogo(): string?
		local asset = LogoManager.Load({ Url = self.options.LogoUrl })
		if asset and not self.Destroyed then
			local probe = Helpers.Create("ImageLabel", { Image = asset })
			pcall(function()
				ContentProvider:PreloadAsync({ probe })
			end)
			probe:Destroy()
		end
		return asset
	end

	function Window:_buildBranding()
		local header = self.root:FindFirstChild("Header")
		local brand = header and header:FindFirstChild("Brand")
		if not brand then
			return
		end
		local slot, title = nil, nil
		for _, child in brand:GetChildren() do
			if child:IsA("GuiObject") then
				if child.LayoutOrder == 1 then
					slot = child
				elseif child.LayoutOrder == 2 then
					title = child
				end
			end
		end
		if not (slot and title) then
			return
		end

		local size: Vector2 = self.options.LogoSize or Vector2.new(76, 26)
		slot:ClearAllChildren()
		slot.Size = UDim2.fromOffset(size.X, size.Y)
		title.Visible = false
		local image = Helpers.Create("ImageLabel", {
			Name = "Logo",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			Parent = slot,
		})

		local function failed(reason: string)
			warn("[UNFLOW] logo unavailable: " .. reason)
			if self.Destroyed then
				return
			end
			slot.Visible = false
			title.Visible = true
			if self.statusText then
				self:SetStatus("Logo unavailable (see output)", "Warning")
			end
		end

		task.defer(function()
			local asset, reason = LogoManager.Load({ Url = self.options.LogoUrl })
			if self.Destroyed or not image.Parent then
				return
			end
			if not asset then
				failed(reason or "unknown")
				return
			end
			image.Image = asset
			pcall(function()
				ContentProvider:PreloadAsync({ image })
			end)
			if not self.Destroyed and not image.IsLoaded then
				failed("image did not load from the cached asset")
			end
		end)
	end

	local rawCreateTab = Window.CreateTab
	function Window:CreateTab(name: string, options: any?): any
		local tab = rawCreateTab(self, name, options)
		local padding = tab.Button and tab.Button:FindFirstChildOfClass("UIPadding")
		if padding then
			padding.PaddingLeft = UDim.new(0, 8)
			padding.PaddingRight = UDim.new(0, 8)
		end
		return tab
	end
	return Window
end)

wrap("UNFLOW", function(Library, script, require)
	Library.Typography = require(script.Utilities.Typography)
	Library.LogoManager = require(script.Managers.LogoManager)
	return Library
end)

wrap("UNFLOW/Core/Theme", function(Theme)
	local rawResolve = Theme.Resolve

	local function applyV3(theme: any)
		local face = Font.fromEnum(Enum.Font.GothamMedium)
		theme.Font = { Regular = face, Medium = face, Bold = face }
		theme.Typography = {
			AppTitle = { Font = face, Size = 16 },
			Nav = { Font = face, Size = 12 },
			PageTitle = { Font = face, Size = 14 },
			Section = { Font = face, Size = 14 },
			Component = { Font = face, Size = 13 },
			Body = { Font = face, Size = 12 },
			Description = { Font = face, Size = 11 },
			Button = { Font = face, Size = 12 },
			Value = { Font = face, Size = 12 },
			Status = { Font = face, Size = 11 },
		}
		theme.TextSize = { Small = 11, Body = 13, Title = 14, Brand = 16 }
		theme.Height = { Header = 44, Footer = 36, Control = 32, Button = 36, Slider = 40, Toggle = 28, Dropdown = 36 }
		theme.ToggleSize = Vector2.new(38, 20)
	end

	function Theme.Resolve(source: any): { [string]: any }
		local theme = rawResolve(if type(source) == "string" then source else nil)
		applyV3(theme)
		if type(source) == "table" then
			for key, value in source do
				if type(value) == "table" and type(theme[key]) == "table" then
					for inner, innerValue in value do
						theme[key][inner] = innerValue
					end
				else
					theme[key] = value
				end
			end
		end
		return theme
	end
	return Theme
end)

factories["UNFLOW/Utilities/Typography"] = function(script, require)
	local Typography = {}

	Typography.Config = {
		ThaiFontFile = "UNFLOW/assets/IBMPlexSansThai-Medium.ttf",
		AltFontFile = "UNFLOW/assets/IBMPlexSansThai.ttf",
		ThaiFontUrl = nil :: string?,
		Fallback = Font.fromEnum(Enum.Font.GothamMedium),
		ThaiLineHeight = 1.2,
	}

	local env = if type(getgenv) == "function" then getgenv() else _G
	local function global(name: string): any
		local value = env[name]
		if type(value) == "function" then
			return value
		end
		return nil
	end

	function Typography.HasThai(text: string): boolean
		return string.find(text, "\224[\184\185]") ~= nil
	end

	function Typography.ThaiSize(size: number): number
		if size >= 16 then
			return size
		end
		return size + 1
	end

	function Typography.DetectFontFile(bytes: string): boolean
		if #bytes < 12 then
			return false
		end
		local tag = string.sub(bytes, 1, 4)
		return tag == "\0\1\0\0" or tag == "true" or tag == "OTTO"
	end

	local function httpRequest(): any
		local direct = global("request") or global("http_request")
		if direct then
			return direct
		end
		for _, name in { "syn", "http", "fluxus" } do
			local library = env[name]
			if type(library) == "table" and type(library.request) == "function" then
				return library.request
			end
		end
		return nil
	end

	local function ensureFolderOf(file: string)
		local isfolder, makefolder = global("isfolder"), global("makefolder")
		if not (isfolder and makefolder) then
			return
		end
		local folder = string.match(file, "^(.*)/[^/]*$")
		if not folder then
			return
		end
		local built = ""
		for part in string.gmatch(folder, "[^/]+") do
			built = if built == "" then part else built .. "/" .. part
			if not isfolder(built) then
				pcall(makefolder, built)
			end
		end
	end

	local resolved: string? = nil
	local attempted = false

	local function customFamily(): string?
		if attempted then
			return resolved
		end
		attempted = true
		local file = Typography.Config.ThaiFontFile
		if not file then
			return nil
		end
		local isfile, writefile, readfile = global("isfile"), global("writefile"), global("readfile")
		local getAsset = global("getcustomasset") or global("getsynasset")
		if not (isfile and writefile and readfile and getAsset) then
			warn("[UNFLOW] font: executor lacks isfile/writefile/readfile/getcustomasset; using fallback font")
			return nil
		end

		local alternative = Typography.Config.AltFontFile
		if not isfile(file) and alternative and isfile(alternative) then
			file = alternative
		end
		if not isfile(file) then
			local url = Typography.Config.ThaiFontUrl
			if not url then
				warn("[UNFLOW] font: " .. file .. " not found and ThaiFontUrl is not set; using fallback font")
				return nil
			end
			local request = httpRequest()
			if not request then
				warn("[UNFLOW] font: executor has no HTTP request function; using fallback font")
				return nil
			end
			local okCall, response = pcall(request, { Url = url, Method = "GET" })
			if not okCall or type(response) ~= "table" or type(response.Body) ~= "string" or not Typography.DetectFontFile(response.Body) then
				warn("[UNFLOW] font: download failed or the response is not a TTF/OTF; using fallback font")
				return nil
			end
			ensureFolderOf(file)
			if not pcall(writefile, file, response.Body) then
				warn("[UNFLOW] font: could not save the downloaded font; using fallback font")
				return nil
			end
		end

		local okRead, bytes = pcall(readfile, file)
		if not okRead or type(bytes) ~= "string" or not Typography.DetectFontFile(bytes) then
			warn("[UNFLOW] font: " .. file .. " is not a valid TTF/OTF; using fallback font")
			return nil
		end
		local okFont, fontAsset = pcall(getAsset, file)
		if not okFont or type(fontAsset) ~= "string" or fontAsset == "" then
			warn("[UNFLOW] font: getcustomasset failed on the font file; using fallback font")
			return nil
		end
		local json = game:GetService("HttpService"):JSONEncode({
			name = "UNFLOWPlexThai",
			faces = { { name = "Medium", weight = 500, style = "normal", assetId = fontAsset } },
		})
		local familyPath = file .. ".family.json"
		if not pcall(writefile, familyPath, json) then
			warn("[UNFLOW] font: could not write the family json; using fallback font")
			return nil
		end
		local okFamily, familyAsset = pcall(getAsset, familyPath)
		if not okFamily or type(familyAsset) ~= "string" or familyAsset == "" then
			warn("[UNFLOW] font: getcustomasset failed on the family json; using fallback font")
			return nil
		end
		resolved = familyAsset
		return resolved
	end

	function Typography.Face(): Font
		local family = customFamily()
		if family then
			return Font.new(family, Enum.FontWeight.Medium, Enum.FontStyle.Normal)
		end
		return Typography.Config.Fallback
	end

	function Typography.ThaiFace(_base: Font?): Font
		return Typography.Face()
	end

	local records = setmetatable({}, { __mode = "k" }) :: any

	-- records must not reference the label: Luau weak keys are not ephemerons
	local function apply(label: any, record: any)
		local thai = Typography.HasThai(label.Text)
		record.thai = thai
		local size = if thai then Typography.ThaiSize(record.base) else record.base
		record.applied = size
		label.FontFace = Typography.Face()
		label.TextSize = size
		label.LineHeight = if thai then Typography.Config.ThaiLineHeight else 1
	end

	function Typography.Bind(label: any)
		if records[label] then
			return
		end
		local record: any = { base = label.TextSize, applied = -1, thai = false }
		records[label] = record
		label:GetPropertyChangedSignal("Text"):Connect(function()
			if Typography.HasThai(label.Text) ~= record.thai then
				apply(label, record)
			end
		end)
		label:GetPropertyChangedSignal("TextSize"):Connect(function()
			if label.TextSize ~= record.applied then
				record.base = label.TextSize
				apply(label, record)
			end
		end)
		apply(label, record)
	end

	function Typography.Refresh()
		for label, record in records do
			apply(label, record)
		end
	end

	function Typography.Configure(config: { [string]: any })
		for key, value in config do
			Typography.Config[key] = value
		end
		resolved, attempted = nil, false
		Typography.Refresh()
	end

	return Typography
end

wrap("UNFLOW/Utilities/Geometry", function(Geometry)
	function Geometry.PlacePopup(ax: number, ay: number, aw: number, ah: number, w: number, h: number, viewW: number, viewH: number, margin: number, gap: number): (number, number)
		local cx = ax + aw - w / 2
		local minX, maxX = w / 2 + margin, viewW - w / 2 - margin
		if minX > maxX then
			cx = viewW / 2
		else
			cx = math.clamp(cx, minX, maxX)
		end
		local y = ay + ah + gap
		if y + h > viewH - margin then
			y = ay - gap - h
		end
		y = math.clamp(y, margin, math.max(margin, viewH - h - margin))
		return cx, y
	end

	function Geometry.DomeCircle(angle: number, radius: number, depth: number, maxRadius: number): (number, number)
		local t = radius * math.cos(math.rad(angle)) - depth
		if t >= -1e-6 then
			return maxRadius - depth, maxRadius
		end
		local center = (depth * depth - radius * radius) / (2 * t)
		local r = center + depth
		if r > maxRadius then
			return maxRadius - depth, maxRadius
		end
		return center, r
	end
	return Geometry
end)

wrap("UNFLOW/Utilities/Formatter", function(Formatter)
	function Formatter.KeyToString(key: EnumItem?): string?
		if not key then
			return nil
		end
		return (if key.EnumType == Enum.KeyCode then "KeyCode." else "UserInputType.") .. key.Name
	end

	function Formatter.KeyFromString(text: any): EnumItem?
		if type(text) ~= "string" then
			return nil
		end
		local kind, name = string.match(text, "^(%a+)%.(%w+)$")
		if kind == "KeyCode" then
			local ok, item = pcall(function()
				return (Enum.KeyCode :: any)[name]
			end)
			return if ok then item else nil
		elseif kind == "UserInputType" then
			local ok, item = pcall(function()
				return (Enum.UserInputType :: any)[name]
			end)
			return if ok then item else nil
		end
		return nil
	end
	return Formatter
end)

wrap("UNFLOW/Utilities/Icons", function(Icons, script, require)
	local Helpers = require(script.Parent.Helpers)
	function Icons.Dots(color: Color3): Frame
		local icon: any = Helpers.Create("Frame", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
		for index = 0, 2 do
			Helpers.Create("Frame", {
				Name = "Ink",
				BackgroundColor3 = color,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(7, 2.5 + index * 4.5),
				Size = UDim2.fromOffset(3, 3),
				Parent = icon,
			}, { Helpers.Round() })
		end
		return icon
	end
	return Icons
end)

wrap("UNFLOW/Core/InputManager", function(InputManager)
	local UserInputService = game:GetService("UserInputService")
	local rawBegan = InputManager._began

	function InputManager:CaptureKey(owner: any, allowMouse: boolean, done: (any) -> ())
		self:Capture(owner, allowMouse, done)
		if self._capture then
			self._capture.managed = true
		end
	end

	function InputManager:_began(input: InputObject, processed: boolean)
		local capture = self._capture
		if capture and capture.managed then
			if UserInputService:GetFocusedTextBox() then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
				self._capture = nil
				capture.done(false)
				return
			end
		end
		rawBegan(self, input, processed)
	end
	return InputManager
end)

factories["UNFLOW/Managers/KeybindPopup"] = function(script, require)
	local Root = script.Parent.Parent
	local Helpers = require(Root.Utilities.Helpers)
	local Formatter = require(Root.Utilities.Formatter)
	local PopupManager = require(Root.Managers.PopupManager)
	local SegmentedControl = require(Root.Components.SegmentedControl)
	local create = Helpers.Create

	local KeybindPopup = {}

	local WIDTH, HEIGHT, PAD = 212, 180, 12

	local function label(parent: Instance, theme: any, props: { [string]: any }): any
		local base: { [string]: any } = {
			BackgroundTransparency = 1,
			FontFace = theme.Font.Medium,
			TextSize = 11,
			TextColor3 = theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = parent,
		}
		for key, value in props do
			base[key] = value
		end
		return create("TextLabel", base)
	end

	-- one popup per window, re-pointed at whichever toggle opened it
	local function build(ctx: any): any
		local theme = ctx.Theme
		local popup = PopupManager.Create(ctx, "KeybindSettings")
		local panel = popup.panel
		popup.title = label(panel, theme, {
			Text = "Keybind Settings",
			TextSize = 12,
			TextColor3 = theme.Text,
			Position = UDim2.fromOffset(PAD, 10),
			Size = UDim2.new(1, -PAD * 2, 0, 20),
		})
		label(panel, theme, { Text = "Key", Position = UDim2.fromOffset(PAD, 34), Size = UDim2.new(1, -PAD * 2, 0, 14) })
		local field = create("TextButton", {
			Name = "KeyField",
			Position = UDim2.fromOffset(PAD, 50),
			Size = UDim2.new(1, -PAD * 2, 0, 28),
			BackgroundColor3 = theme.Inset,
			FontFace = theme.Font.Medium,
			TextSize = theme.TextSize.Body,
			TextColor3 = theme.SubText,
			Text = "",
			Parent = panel,
		}, { Helpers.Corner(theme.Radius.Small) })
		local fieldStroke = Helpers.Stroke(theme.Border)
		fieldStroke.Parent = field
		ctx.Animation:Interactive({ Give = function(_, item)
			return item
		end }, field, function()
			return theme.Inset
		end, function()
			return theme.Hover
		end)

		label(panel, theme, { Text = "Mode", Position = UDim2.fromOffset(PAD, 86), Size = UDim2.new(1, -PAD * 2, 0, 14) })
		local segmented = SegmentedControl.new(ctx, panel, {
			Options = { "Toggle", "Hold" },
			Default = "Toggle",
			Persist = false,
			Callback = function(mode: string)
				local owner = popup.owner
				if owner then
					owner:SetKeybind(owner.BoundKey, mode)
				end
			end,
		})
		segmented.Instance.Position = UDim2.fromOffset(PAD, 102)
		segmented.Instance.Size = UDim2.new(1, -PAD * 2, 0, theme.Height.Control)
		label(panel, theme, {
			Text = "Press ESC to clear the assigned key.",
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(PAD, 142),
			Size = UDim2.new(1, -PAD * 2, 0, 30),
		})

		function popup.refresh()
			local owner = popup.owner
			if not owner then
				return
			end
			local key = owner.BoundKey
			if owner.Capturing then
				field.Text = "Press any key..."
				field.TextColor3 = theme.Text
				fieldStroke.Color = theme.Accent
			else
				field.Text = if key then Formatter.Key(key) else "Press a key..."
				field.TextColor3 = if key then theme.Text else theme.SubText
				fieldStroke.Color = theme.Border
			end
			segmented:Set(owner.KeyMode, true)
		end

		field.Activated:Connect(function()
			local owner = popup.owner
			if not owner or ctx.Input.Swallowing then
				return
			end
			if owner.Capturing then
				ctx.Input:CancelCapture(owner)
				return
			end
			owner.Capturing = true
			ctx.Input:CaptureKey(owner, true, function(result: any)
				owner.Capturing = false
				if result == false then
					owner:SetKeybind(nil)
				elseif result then
					owner:SetKeybind(result)
				end
				popup.refresh()
			end)
			popup.refresh()
		end)
		return popup
	end

	local function openPopup(): any
		local current = PopupManager.Current()
		return if current and current.owner then current else nil
	end

	function KeybindPopup.IsOpenFor(owner: any): boolean
		local popup = openPopup()
		return popup ~= nil and popup.owner == owner
	end

	function KeybindPopup.Refresh(owner: any)
		if KeybindPopup.IsOpenFor(owner) then
			openPopup().refresh()
		end
	end

	function KeybindPopup.Close(instant: boolean?)
		if openPopup() then
			PopupManager.Close(instant)
		end
	end

	function KeybindPopup.Open(owner: any, anchor: GuiObject)
		PopupManager.Close(true)
		local ctx = owner.ctx
		local popup = ctx._keybindPopup
		if not popup then
			popup = build(ctx)
			ctx._keybindPopup = popup
		end
		popup.owner = owner
		popup.title.Text = "Keybind Settings"
		popup.refresh()
		local shown = PopupManager.Show(ctx, popup, anchor, WIDTH, HEIGHT, function()
			popup.owner = nil
			ctx.Input:CancelCapture(owner)
			owner.Capturing = false
			if owner._onMenuState then
				owner:_onMenuState(false)
			end
		end)
		if shown and owner._onMenuState then
			owner:_onMenuState(true)
		end
	end

	function KeybindPopup.Toggle(owner: any, anchor: GuiObject)
		if KeybindPopup.IsOpenFor(owner) then
			KeybindPopup.Close()
		else
			KeybindPopup.Open(owner, anchor)
		end
	end

	return KeybindPopup
end

wrap("UNFLOW/Components/Toggle", function(Toggle, script, require)
	local Root = script.Parent.Parent
	local Helpers = require(Root.Utilities.Helpers)
	local Formatter = require(Root.Utilities.Formatter)
	local Icons = require(Root.Utilities.Icons)
	local KeybindPopup = require(Root.Managers.KeybindPopup)
	local create = Helpers.Create

	local DOTS, GAP, CHIP_H, CHIP_MIN, CHIP_MAX = 24, 6, 22, 32, 52
	local rawNew = Toggle.new
	local rawSetDisabled = Toggle.SetDisabled

	local function validKey(key: any): boolean
		if typeof(key) ~= "EnumItem" then
			return false
		end
		if key.EnumType == Enum.KeyCode then
			return key ~= Enum.KeyCode.Unknown
		end
		return key == Enum.UserInputType.MouseButton2 or key == Enum.UserInputType.MouseButton3
	end

	function Toggle.new(ctx: any, parent: Instance, options: any): any
		local self = rawNew(ctx, parent, options)
		self:_initKeybind()
		if options.KeybindMenu ~= false and (options.Compact or options.Title ~= "") then
			self:_buildKeybindUI()
		end
		return self
	end

	function Toggle:_initKeybind()
		local options = self.options
		if options.Keybind ~= nil and not validKey(options.Keybind) then
			warn("[UNFLOW] Toggle '" .. tostring(options.Title) .. "': unsupported Keybind ignored")
		end
		self.BoundKey = if validKey(options.Keybind) and not self.ctx.IsReserved(options.Keybind) then options.Keybind else nil
		self.KeyMode = if options.KeyMode == "Hold" then "Hold" else "Toggle"
		self.DefaultKey, self.DefaultMode = self.BoundKey, self.KeyMode
		self.ctx.Toggles[self] = true
		self.maid:Give(function()
			self.ctx.Toggles[self] = nil
		end)
		self.Capturing = false
		self._bind = {
			key = function()
				if self.Disabled or self.Capturing then
					return nil
				end
				return self.BoundKey
			end,
			pressed = function()
				if self.KeyMode == "Hold" then
					self:Set(true)
				else
					self:Set(not self.Value)
				end
			end,
			released = function()
				if self.KeyMode == "Hold" then
					self:Set(false)
				end
			end,
		}
		self.maid:Give(self.ctx.Input:Bind(self._bind))
		self.maid:Give(function()
			if KeybindPopup.IsOpenFor(self) then
				KeybindPopup.Close(true)
			end
		end)
	end

	function Toggle:_buildKeybindUI()
		local ctx, theme = self.ctx, self.theme
		local icon = Icons.Dots(theme.SubText)
		local dots = create("TextButton", {
			Name = "KeybindMenu",
			Text = "",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(DOTS, DOTS),
			BackgroundColor3 = theme.Hover,
			BackgroundTransparency = 1,
			Parent = self.Instance,
		}, { Helpers.Corner(theme.Radius.Small), icon })
		local chip = create("TextButton", {
			Name = "KeyChip",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -(DOTS + GAP), 0.5, 0),
			Size = UDim2.fromOffset(CHIP_MIN, CHIP_H),
			BackgroundColor3 = theme.SurfaceSecondary,
			FontFace = theme.Font.Medium,
			TextSize = theme.TextSize.Small,
			TextColor3 = theme.SubText,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = "",
			Parent = self.Instance,
		}, { Helpers.Corner(theme.Radius.Small), Helpers.Stroke(theme.Border) })
		self.dots, self.dotsIcon, self.chip = dots, icon, chip
		self:Track(dots)
		self:Track(chip)

		self.maid:Give(dots.MouseEnter:Connect(function()
			if dots.Active then
				ctx.Animation:Play(dots, { BackgroundTransparency = 0 }, theme.Duration.Fast)
				Icons.Tint(icon, theme.Text)
			end
		end))
		self.maid:Give(dots.MouseLeave:Connect(function()
			if not self._menuOpen then
				ctx.Animation:Play(dots, { BackgroundTransparency = 1 }, theme.Duration.Fast)
				Icons.Tint(icon, theme.SubText)
			end
		end))
		self.maid:Give(dots.Activated:Connect(function()
			if not self.Disabled then
				KeybindPopup.Toggle(self, dots)
			end
		end))
		self.maid:Give(chip.Activated:Connect(function()
			if not self.Disabled then
				KeybindPopup.Toggle(self, dots)
			end
		end))
		self:_renderKeybind()
	end

	function Toggle:_onMenuState(open: boolean)
		self._menuOpen = open
		if not self.dots then
			return
		end
		self.ctx.Animation:Play(self.dots, { BackgroundTransparency = if open then 0 else 1 }, self.theme.Duration.Fast)
		Icons.Tint(self.dotsIcon, if open then self.theme.Text else self.theme.SubText)
	end

	function Toggle:_renderKeybind()
		local chip = self.chip
		if not chip then
			return
		end
		local text = Formatter.Key(self.BoundKey)
		local width = math.clamp(10 + #text * 7, CHIP_MIN, CHIP_MAX)
		local assigned = self.BoundKey ~= nil
		chip.Visible = assigned
		chip.Text = text
		chip.Size = UDim2.fromOffset(width, CHIP_H)
		local reserved = DOTS + GAP + (if assigned then width + GAP else 0)
		self.track.Position = UDim2.new(1, -reserved, 0.5, 0)
		local trackWidth = self.track.Size.X.Offset
		if self.options.Compact then
			self.CompactWidth = reserved + trackWidth
			if self.OnWidth then
				self.OnWidth(self.CompactWidth)
			end
		end
		for _, child in self.Instance:GetChildren() do
			if child:IsA("TextLabel") then
				child.Size = UDim2.new(1, -(reserved + trackWidth + 8), child.Size.Y.Scale, child.Size.Y.Offset)
			end
		end
	end

	function Toggle:SetKeybind(key: EnumItem?, mode: string?, silent: boolean?)
		if key ~= nil and not validKey(key) then
			warn("[UNFLOW] SetKeybind: unsupported key ignored")
			return
		end
		if mode ~= nil and mode ~= "Toggle" and mode ~= "Hold" then
			warn("[UNFLOW] SetKeybind: mode must be 'Toggle' or 'Hold'")
			return
		end
		if key ~= nil and self.ctx.IsReserved(key) then
			self.ctx.Status("That key shows and hides the window", "Warning")
			return
		end
		self.ctx.Input:_release(self._bind)
		self.BoundKey = key
		if mode then
			self.KeyMode = mode
		end
		self:_renderKeybind()
		KeybindPopup.Refresh(self)
		if not silent then
			Helpers.Call(self.options.OnKeybindChanged, self.BoundKey, self.KeyMode)
		end
	end

	function Toggle:Reset()
		self:SetKeybind(self.DefaultKey, self.DefaultMode)
		self:Set(self.Default)
	end

	function Toggle:GetKeybind(): (EnumItem?, string)
		return self.BoundKey, self.KeyMode
	end

	function Toggle:SetDisabled(disabled: boolean)
		if disabled and self._bind then
			self.ctx.Input:_release(self._bind)
		end
		rawSetDisabled(self, disabled)
	end
	return Toggle
end)

wrap("UNFLOW/Core/StateManager", function(StateManager, script, require)
	local Formatter = require(script.Parent.Parent.Utilities.Formatter)

	function StateManager:SnapshotKeybinds(): { [string]: any }
		local out = {}
		for flag, control in self._flags do
			if control.GetKeybind then
				local key, mode = control:GetKeybind()
				out[flag] = { Key = Formatter.KeyToString(key) or "", Mode = mode }
			end
		end
		return out
	end

	function StateManager:RestoreKeybinds(data: any)
		if type(data) ~= "table" then
			return
		end
		for flag, entry in data do
			local control = self._flags[flag]
			if control and control.SetKeybind and type(entry) == "table" then
				control:SetKeybind(Formatter.KeyFromString(entry.Key), entry.Mode)
			end
		end
	end
	return StateManager
end)

wrap("UNFLOW/Core/Window", function(Window, script, require)
	local PopupManager = require(script.Parent.Parent.Managers.PopupManager)
	local rawVisible, rawSelect, rawMinimized, rawDestroy = Window.SetVisible, Window.SelectTab, Window.SetMinimized, Window.Destroy

	function Window:SetVisible(visible: boolean)
		if not visible then
			PopupManager.Close(true)
		end
		return rawVisible(self, visible)
	end
	function Window:SelectTab(tab: any)
		PopupManager.Close(true)
		return rawSelect(self, tab)
	end
	function Window:SetMinimized(minimized: boolean)
		PopupManager.Close(true)
		return rawMinimized(self, minimized)
	end
	function Window:Destroy()
		PopupManager.Close(true)
		return rawDestroy(self)
	end

	function Window:GetKeybinds(): { [string]: any }
		return self.state:SnapshotKeybinds()
	end
	function Window:SetKeybinds(data: any)
		self.state:RestoreKeybinds(data)
	end
	return Window
end)

wrap("UNFLOW/Core/Window", function(Window, script, require)
	local Root = script.Parent.Parent
	local Formatter = require(Root.Utilities.Formatter)
	local Helpers = require(Root.Utilities.Helpers)
	local HttpService = game:GetService("HttpService")

	local VERSION = 1
	local FOLDER = "UNFLOW/configs"

	local env = if type(getgenv) == "function" then getgenv() else _G
	local function global(name: string): any
		local value = env[name]
		return if type(value) == "function" then value else nil
	end

	local function pathOf(name: any): string?
		if type(name) ~= "string" or not string.match(name, "^[%w_%- ]+$") then
			return nil
		end
		return `{FOLDER}/{name}.json`
	end

	function Window:ExportConfig(): { [string]: any }
		local values = {}
		for flag, control in self.state._flags do
			local value = control:Get()
			if control.StartRecording then
				value = { Key = Formatter.KeyToString(value) or "" }
			end
			values[flag] = value
		end
		return {
			Version = VERSION,
			ToggleKey = Formatter.KeyToString(self.ToggleKey),
			Values = values,
			Keybinds = self:GetKeybinds(),
		}
	end

	local function restore(control: any, value: any)
		if control.StartRecording then
			if type(value) == "table" and type(value.Key) == "string" then
				control:Set(Formatter.KeyFromString(value.Key))
			end
		elseif control.GetKeybind and control.KeyMode == "Hold" and control.BoundKey then
			control:Set(false)
		elseif type(value) == type(control:Get()) then
			if type(value) == "table" then
				for _, number in value do
					if type(number) ~= "number" then
						return
					end
				end
			end
			control:Set(value)
		end
	end

	function Window:ImportConfig(data: any): (boolean, string?)
		if self.Destroyed then
			return false, "window destroyed"
		end
		if type(data) ~= "table" or data.Version ~= VERSION or type(data.Values) ~= "table" then
			return false, "unrecognised config format or version"
		end
		-- visibility key first (it reserves a key), then binds (mode decides how values restore)
		local toggleKey = Formatter.KeyFromString(data.ToggleKey)
		if toggleKey then
			self:SetToggleKey(toggleKey)
		end
		self:SetKeybinds(data.Keybinds)
		for flag, value in data.Values do
			local control = self.state._flags[flag]
			if control then
				local ok, err = pcall(restore, control, value)
				if not ok then
					warn(`[UNFLOW] config: could not restore '{flag}': {err}`)
				end
			end
		end
		return true, nil
	end

	function Window:SaveConfig(name: string): (boolean, string?)
		local path = pathOf(name)
		local writefile, readfile, isfile = global("writefile"), global("readfile"), global("isfile")
		local isfolder, makefolder = global("isfolder"), global("makefolder")
		if not path then
			return false, "name may only use letters, digits, spaces, _ and -"
		end
		if not (writefile and readfile and isfile) then
			return false, "executor has no file functions"
		end
		if isfolder and makefolder then
			for _, folder in { "UNFLOW", FOLDER } do
				if not isfolder(folder) then
					pcall(makefolder, folder)
				end
			end
		end
		local ok, err = pcall(function()
			local json = HttpService:JSONEncode(self:ExportConfig())
			if isfile(path) then
				writefile(path .. ".bak", readfile(path))
			end
			writefile(path, json)
		end)
		return ok, if ok then nil else tostring(err)
	end

	function Window:LoadConfig(name: string): (boolean, string?)
		local path = pathOf(name)
		local readfile, isfile = global("readfile"), global("isfile")
		if not (path and readfile and isfile) then
			return false, "bad name or no file functions"
		end
		if not isfile(path) then
			return false, "config not found"
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(path))
		end)
		if not ok then
			return false, "config is not valid JSON"
		end
		return self:ImportConfig(data)
	end

	-- drop-in controls for an existing settings tab
	function Window:CreateConfigSection(tab: any, options: any?): any
		local config = options or {}
		local name = config.Name or "default"
		local section = tab:CreateSection({ Title = config.Title or "Interface", Column = config.Column })
		local keybind
		keybind = section:CreateKeybind({
			Title = "UI toggle key",
			Default = self.ToggleKey,
			Persist = false,
			Callback = function(key)
				if not self:SetToggleKey(key) then
					keybind:Set(self.ToggleKey, true)
				end
			end,
		})
		local link = self.ToggleKeyChanged:Connect(function(key)
			keybind:Set(key, true)
		end)
		keybind.maid:Give(function()
			link:Disconnect()
		end)
		local function report(done: string, ok: boolean, err: string?)
			self:SetStatus(if ok then done else (err or "failed"), if ok then nil else "Error")
		end
		section:CreateButton({ Title = "Save configuration", Callback = function()
			report("Configuration saved", self:SaveConfig(name))
		end })
		section:CreateButton({ Title = "Load configuration", Callback = function()
			report("Configuration loaded", self:LoadConfig(name))
		end })
		return section
	end
	return Window
end)

factories["UNFLOW/Components/CircularControl"] = function(script, require)
	local Root = script.Parent.Parent
	local Control = require(Root.Core.Control)
	local Helpers = require(Root.Utilities.Helpers)
	local Geometry = require(Root.Utilities.Geometry)
	local create = Helpers.Create

	local DEFAULT_DIAMETER = 210
	local LABEL_BAND = 48
	local SIDE_BAND = 24
	local RING_PAD = 8
	local MARKERS = { -135, -45, 45, 135, 180 }
	local SIDES = { "Left", "Right" }

	local CircularControl = Control.Extend()

	local function halfStep(rotation: number, inverted: boolean?): any
		local first = if inverted then 1 else 0
		local second = if inverted then 0 else 1
		return create("UIGradient", {
			Rotation = rotation,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, first),
				NumberSequenceKeypoint.new(0.5, first),
				NumberSequenceKeypoint.new(0.501, second),
				NumberSequenceKeypoint.new(1, second),
			}),
		})
	end

	local function centered(parent: Instance, size: number, props: { [string]: any }?): any
		local base: { [string]: any } = {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			Parent = parent,
		}
		for key, value in props or {} do
			base[key] = value
		end
		return create("Frame", base, { Helpers.Round() })
	end

	-- only edges that lie fully inside the circle are created, so no CanvasGroup clip is needed
	local function hexGrid(parent: Instance, diameter: number, cell: number, color: Color3, transparency: number)
		local layer = create("Frame", { Name = "Honeycomb", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = parent })
		local width = math.sqrt(3) * cell
		local center = diameter / 2
		local limit = (center - 1) ^ 2
		local function inside(x: number, y: number): boolean
			return (x - center) ^ 2 + (y - center) ^ 2 <= limit
		end
		local rows = math.ceil(center / (cell * 1.5)) + 1
		local columns = math.ceil(center / width) + 1
		for row = -rows, rows do
			local y = center + row * cell * 1.5
			for column = -columns, columns do
				local x = center + column * width + (if row % 2 == 1 then width / 2 else 0)
				for _, angle in { 90, 150, 210 } do
					local ox, oy = Geometry.OnCircle(angle, width / 2)
					local dx, dy = Geometry.OnCircle(angle - 90, cell / 2)
					local mx, my = x + ox, y + oy
					if inside(mx + dx, my + dy) and inside(mx - dx, my - dy) then
						create("Frame", {
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromOffset(mx, my),
							Size = UDim2.fromOffset(cell, 1),
							Rotation = angle,
							BackgroundColor3 = color,
							BackgroundTransparency = transparency,
							Parent = layer,
						})
					end
				end
			end
		end
	end

	function CircularControl.new(ctx: any, parent: Instance, options: any): any
		local theme = ctx.Theme
		local diameter: number = options.Size or DEFAULT_DIAMETER
		local inner = diameter - 10
		local radius = inner / 2
		local baseW, baseH = diameter + SIDE_BAND * 2, diameter + LABEL_BAND
		local self = Control.new(CircularControl, ctx, parent, options, baseH)
		local default = options.Default or {}
		self.Value = {
			Left = math.clamp(default.Left or 180, 0, 180),
			Right = math.clamp(default.Right or 0, 0, 180),
			Area = math.clamp(default.Area or 50, 0, 100),
		}
		self.Default = table.clone(self.Value)
		self.diameter = diameter
		self.minFill = options.MinFill or 0.7
		self.animated = options.Animated ~= false

		local leftColor = options.LeftColor or Color3.fromRGB(60, 205, 225)
		local rightColor = options.RightColor or options.RingColor or Color3.fromRGB(232, 185, 70)
		local leftFill = options.LeftFill or Color3.fromRGB(45, 165, 200)
		local rightFill = options.RightFill or Color3.fromRGB(46, 49, 56)
		local markerColor = options.MarkerColor or Color3.fromRGB(240, 243, 247)

		local canvas = create("Frame", {
			Name = "Canvas",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(baseW, baseH),
			Parent = self.Instance,
		})
		local canvasScale = create("UIScale", { Parent = canvas })
		local function refit()
			local available = self.Instance.AbsoluteSize.X / ctx.Scale()
			local factor = if options.Fit ~= false and available > 0 then math.min(1, available / baseW) else 1
			canvasScale.Scale = factor
			local size = self.Instance.Size
			self.Instance.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, math.floor(baseH * factor + 0.5))
		end
		self.maid:Give(self.Instance:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit))

		local stage = centered(canvas, diameter)

		local function ringHalf(isLeft: boolean, zindex: number): any
			return create("Frame", {
				Name = if isLeft then "LeftRing" else "RightRing",
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				AnchorPoint = Vector2.new(if isLeft then 1 else 0, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(diameter / 2 + RING_PAD, diameter + RING_PAD * 2),
				ZIndex = zindex,
				Parent = stage,
			})
		end
		local function ringCircle(clip: any, isLeft: boolean, size: number, color: Color3, thickness: number, transparency: number)
			local circle = centered(clip, size, { Position = UDim2.fromScale(if isLeft then 1 else 0, 0.5) })
			Helpers.Stroke(color, thickness, transparency).Parent = circle
		end

		for _, side in SIDES do
			local isLeft = side == "Left"
			local color = options.GlowColor or (if isLeft then leftColor else rightColor)
			local outer = ringHalf(isLeft, 1)
			ringCircle(outer, isLeft, diameter + 4, color, 3, 0.82)
			ringCircle(outer, isLeft, diameter + 9, color, 3, 0.92)
		end

		local disc = centered(stage, inner, {
			BackgroundTransparency = 0,
			BackgroundColor3 = options.DiscColor or theme.Inset,
			ZIndex = 2,
		})
		disc.Name = "Disc"

		self.wedges, self.handles = {}, {}
		for _, side in SIDES do
			local isLeft = side == "Left"
			local anchorX = if isLeft then 1 else 0
			local clip = create("Frame", {
				Name = side,
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Position = UDim2.fromScale(if isLeft then 0 else 0.5, 0),
				Size = UDim2.fromScale(0.5, 1),
				Parent = disc,
			})
			create("Frame", {
				Name = "Base",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(anchorX, 0.5),
				Size = UDim2.fromOffset(inner, inner),
				BackgroundColor3 = if isLeft then leftFill else rightFill,
				BackgroundTransparency = if isLeft then 0.55 else 0.1,
				Parent = clip,
			}, { Helpers.Round() })
			local wedge = create("Frame", {
				Name = "Sector",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(anchorX, 0.5),
				BackgroundColor3 = if isLeft then leftColor else markerColor,
				BackgroundTransparency = options.SectorTransparency or (if isLeft then 0.82 else 0.9),
				ZIndex = 2,
				Parent = clip,
			}, { Helpers.Round() })
			local wedgeGradient = halfStep(0)
			wedgeGradient.Parent = wedge
			self.wedges[side] = { circle = wedge, gradient = wedgeGradient }
		end

		if options.ShowHexGrid ~= false then
			hexGrid(disc, inner, options.HexSize or math.max(6, math.floor(diameter / 21)), theme.Text, 1 - (options.HexOpacity or 0.16))
		end
		create("Frame", {
			Name = "Divider",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = theme.Text,
			BackgroundTransparency = 0.55,
			ZIndex = 4,
			Parent = disc,
		})

		for _, side in SIDES do
			local isLeft = side == "Left"
			ringCircle(ringHalf(isLeft, 3), isLeft, diameter - 4, if isLeft then leftColor else rightColor, 2.5, 0)
		end

		for _, angle in MARKERS do
			local x, y = Geometry.OnCircle(angle, diameter / 2 + 4)
			centered(stage, 4, {
				Name = "Marker",
				Position = UDim2.new(0.5, x, 0.5, y),
				BackgroundTransparency = 0,
				BackgroundColor3 = if angle == 180 then markerColor elseif angle < 0 then leftColor else rightColor,
				ZIndex = 4,
			})
		end

		for _, side in SIDES do
			local handle = centered(stage, 9, {
				BackgroundTransparency = 0,
				BackgroundColor3 = if side == "Left" then leftColor else rightColor,
				ZIndex = 6,
			})
			Helpers.Stroke(markerColor, 1, 0.35).Parent = handle
			self.handles[side] = handle
		end
		local core = centered(stage, 15, { ZIndex = 5 })
		Helpers.Stroke(markerColor, 1, 0.55).Parent = core
		centered(stage, 5, { BackgroundTransparency = 0, BackgroundColor3 = markerColor, ZIndex = 6 })

		local function mark(text: string, x: number, y: number, color: Color3, width: number, size: number?)
			self:Label({
				Parent = canvas,
				Text = text,
				FontFace = theme.Typography.Status.Font,
				TextSize = size or theme.Typography.Status.Size,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Center,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, x, 0.5, y),
				Size = UDim2.fromOffset(width, 14),
			})
		end
		local reach = diameter / 2 + 16
		mark("FRONT", 0, -reach, theme.Text, 44)
		mark("▲", 0, -reach + 10, markerColor, 20, 9)
		mark("L", -reach, 0, leftColor, 16)
		mark("R", reach, 0, rightColor, 16)

		local hit = create("TextButton", {
			Text = "",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 8,
			Parent = stage,
		}, { Helpers.Round() })
		self:Track(hit)
		self.maid:Give(hit.InputBegan:Connect(function(input: InputObject)
			if self.Disabled or options.Interactive == false then
				return
			end
			local side: string? = nil
			self:Drag(input, function(position: Vector3)
				local origin, size = hit.AbsolutePosition, hit.AbsoluteSize
				local dx = position.X - (origin.X + size.X / 2)
				local dy = position.Y - (origin.Y + size.Y / 2)
				if dx * dx + dy * dy < 16 then
					return
				end
				local angle = Geometry.AngleFromTop(dx, dy)
				if not side then
					side = if angle < 0 then "Left" else "Right"
				end
				local signed = if side == "Left" then -angle else angle
				if signed < 0 then
					signed = if math.abs(angle) > 90 then 180 else 0
				end
				self:Set({ [side :: string] = math.floor(signed + 0.5) })
			end)
		end))

		self:_render(true)
		refit()
		if options.Visible == false then
			self.Instance.Visible = false
		end
		return self:Ready()
	end

	function CircularControl:_render(instant: boolean?)
		local value = self.Value
		local animation = self.ctx.Animation
		local duration = if instant or not self.animated then 0 else self.theme.Duration.Fast
		local inner = self.diameter - 10
		local fill = inner * (self.minFill + (1 - self.minFill) * value.Area / 100)
		for _, side in SIDES do
			local angle = value[side]
			local wedge = self.wedges[side]
			wedge.circle.Visible = angle > 0
			animation:Play(wedge.circle, { Size = UDim2.fromOffset(fill, fill) }, duration)
			animation:Play(wedge.gradient, { Rotation = Geometry.WedgeRotation(side :: any, angle) }, duration)

			local signed = if side == "Left" then -angle else angle
			local x, y = Geometry.OnCircle(signed, self.diameter / 2 - 2)
			animation:Play(self.handles[side], { Position = UDim2.new(0.5, x, 0.5, y) }, duration)
		end
	end

	function CircularControl:Get(): { [string]: number }
		return table.clone(self.Value)
	end

	function CircularControl:Set(patch: { [string]: number }, silent: boolean?)
		local changed = false
		for key, number in patch do
			local max = if key == "Area" then 100 else 180
			if self.Value[key] ~= nil and number == number then
				local clamped = math.clamp(number, 0, max)
				changed = changed or clamped ~= self.Value[key]
				self.Value[key] = clamped
			end
		end
		if changed then
			self:_render()
			self:Emit(self:Get(), silent)
		end
	end

	function CircularControl:SetVisible(visible: boolean)
		self.Instance.Visible = visible
	end

	return CircularControl
end

---------------------------------------------------------------------------
-- UNFLOW V4.1 layer. Paste directly ABOVE: local Library = import(node("UNFLOW"))
---------------------------------------------------------------------------
do
local CHUNK = debug.info(1, "s")

local function envTable(): any
	return if type(getgenv) == "function" then getgenv() else _G
end
local function exec(name: string): any
	local value = envTable()[name]
	if value == nil then
		value = (getfenv() :: any)[name]
	end
	return if type(value) == "function" then value else nil
end

-- shared, library-wide configuration (ConfigurationManager)
factories["UNFLOW/Managers/ConfigurationManager"] = function()
	return {
		Theme = {} :: any,
		Appearance = {} :: any,
		Typography = {} :: any,
		Animation = { Enabled = true, Speed = 0.2, ReducedMotion = false, LogoIntro = true, Easing = {} } :: any,
		Components = {} :: any,
		Preset = {} :: any,
	}
end

factories["UNFLOW/Managers/FontManager"] = function()
	local FontManager = { FileName = "IBMPlexSansThai-Medium.ttf", LibraryName = "UiLib.lua", Directory = nil :: string?, ResolvedPath = nil :: string? }
	local attempted, family = false, nil :: string?

	local function normal(path: string): string
		local p = string.gsub(path, "\\", "/")
		p = string.gsub(p, "^[@=]", "")
		p = string.gsub(p, "^%./", "")
		return p
	end
	function FontManager.Join(dir: string, name: string): string
		return if dir == "" then name else dir .. "/" .. name
	end
	function FontManager.DirectoryOf(path: string): string
		return string.match(normal(path), "^(.*)/[^/]*$") or ""
	end

	local function exists(path: string): boolean
		local isfile = exec("isfile")
		if not isfile then
			return false
		end
		local ok, result = pcall(isfile, path)
		return ok and result == true
	end

	local function search(): { string }
		local listfiles, isfolder = exec("listfiles"), exec("isfolder")
		local found, seen = {}, 0
		if not (listfiles and isfolder) then
			return found
		end
		local function walk(folder: string, depth: number)
			local ok, entries = pcall(listfiles, folder)
			if not ok or type(entries) ~= "table" then
				return
			end
			for _, entry in entries do
				seen += 1
				if seen > 2000 then
					return
				end
				local path = normal(entry)
				local name = string.match(path, "[^/]+$") or path
				if string.lower(name) == string.lower(FontManager.LibraryName) then
					table.insert(found, FontManager.DirectoryOf(path))
				elseif depth < 3 then
					local okDir, dir = pcall(isfolder, path)
					if okDir and dir then
						walk(path, depth + 1)
					end
				end
			end
		end
		walk("", 0)
		table.sort(found)
		return found
	end

	-- order: explicit directory, chunk name, search for UiLib.lua, "UNFLOW"
	function FontManager.Resolve(): (string?, { string })
		local tried = {}
		local function try(dir: any): string?
			if type(dir) ~= "string" then
				return nil
			end
			local path = FontManager.Join((string.gsub(normal(dir), "/$", "")), FontManager.FileName)
			table.insert(tried, path)
			return if exists(path) then path else nil
		end
		local hit = try(FontManager.Directory) or try(envTable().UNFLOW_DIR)
		if not hit and type(CHUNK) == "string" then
			local source = normal(CHUNK)
			if string.match(string.lower(source), "%.lua[u]?$") and exists(source) then
				hit = try(FontManager.DirectoryOf(source))
			end
		end
		if not hit then
			for _, dir in search() do
				hit = try(dir)
				if hit then
					break
				end
			end
		end
		return hit or try("UNFLOW"), tried
	end

	function FontManager.Family(): string?
		if attempted then
			return family
		end
		attempted = true
		local getAsset = exec("getcustomasset") or exec("getsynasset")
		local isfile, readfile, writefile = exec("isfile"), exec("readfile"), exec("writefile")
		if not (getAsset and isfile and readfile and writefile) then
			warn("[UNFLOW] font: this executor cannot register local fonts (needs isfile, readfile, writefile, getcustomasset); using fallback")
			return nil
		end
		local path, tried = FontManager.Resolve()
		if not path then
			warn("[UNFLOW] font: not found. Tried: " .. table.concat(tried, " | ") .. ". Set getgenv().UNFLOW_DIR to the folder holding " .. FontManager.LibraryName)
			return nil
		end
		FontManager.ResolvedPath = path
		local ok, result = pcall(function()
			local bytes = readfile(path)
			local tag = string.sub(bytes, 1, 4)
			assert(#bytes >= 12 and (tag == "\0\1\0\0" or tag == "true" or tag == "OTTO"), "file is not a TTF/OTF")
			local json = game:GetService("HttpService"):JSONEncode({
				name = "UNFLOWPlexThai",
				faces = { { name = "Medium", weight = 500, style = "normal", assetId = getAsset(path) } },
			})
			writefile(path .. ".family.json", json)
			return getAsset(path .. ".family.json")
		end)
		if not ok or type(result) ~= "string" or result == "" then
			warn(`[UNFLOW] font: found {path} but registration failed: {tostring(result)}`)
			return nil
		end
		family = result
		print("[UNFLOW] font: loaded from " .. path)
		return family
	end

	function FontManager.Reset()
		attempted, family, FontManager.ResolvedPath = false, nil, nil
	end
	return FontManager
end

wrap("UNFLOW/Utilities/Typography", function(Typography, script, require)
	local FontManager = require(script.Parent.Parent.Managers.FontManager)
	local Config = require(script.Parent.Parent.Managers.ConfigurationManager)

	function Typography.Face(): Font
		local font = Config.Typography.Font
		local weight = Config.Typography.Weight
		local enumWeight = Enum.FontWeight.Medium
		for _, item in Enum.FontWeight:GetEnumItems() do
			if item.Value == weight then
				enumWeight = item
			end
		end
		if typeof(font) == "Font" then
			return font
		elseif typeof(font) == "EnumItem" then
			local base = Font.fromEnum(font)
			return Font.new(base.Family, if weight then enumWeight else base.Weight, base.Style)
		end
		local family = FontManager.Family()
		if family then
			-- only a Medium face exists on disk, so Weight does not change it
			return Font.new(family, Enum.FontWeight.Medium, Enum.FontStyle.Normal)
		end
		local fallback = Config.Typography.Fallback or Typography.Config.Fallback
		return Font.new(fallback.Family, if weight then enumWeight else fallback.Weight, fallback.Style)
	end
	return Typography
end)

factories["UNFLOW/Managers/ThemeManager"] = function(script, require)
	local Root = script.Parent.Parent
	local Config = require(Root.Managers.ConfigurationManager)

	local ThemeManager = { Scopes = {} :: any, Presets = {} :: any }
	ThemeManager.Tokens = {
		"Background", "Header", "Footer", "Sidebar", "Surface", "SurfaceSecondary", "Inset", "Border", "Divider",
		"BorderHover", "Hover", "Selected", "Text", "SubText", "Muted", "Accent", "AccentHover",
		"AccentSecondary", "Success", "Warning", "Danger", "Info", "Knob",
	}
	ThemeManager.Aliases = { Error = "Danger", SecondaryBackground = "SurfaceSecondary", PrimaryText = "Text", SecondaryText = "SubText" }

	local function key(c: Color3): number
		return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
	end

	local function copy(source: any): any
		local out = {}
		for k, v in source do
			out[k] = if type(v) == "table" then copy(v) else v
		end
		return out
	end

	-- every token gets a distinct RGB value so an existing instance can be traced back to its token
	function ThemeManager.Unique(theme: any)
		local taken = {}
		for _, token in ThemeManager.Tokens do
			local c = theme[token]
			local n = key(c)
			while taken[n] do
				n = if n % 256 > 0 then n - 1 else n + 1
				while taken[n] do
					n += 1
				end
				c = Color3.fromRGB(n // 65536, (n // 256) % 256, n % 256)
			end
			taken[n] = true
			theme[token] = c
		end
	end

	function ThemeManager.Complete(theme: any)
		theme.Sidebar = theme.Sidebar or theme.Header
		theme.Divider = theme.Divider or theme.Border
		theme.Selected = theme.Selected or theme.SurfaceSecondary
		theme.Info = theme.Info or theme.Accent
		ThemeManager.Unique(theme)
	end

	function ThemeManager.NewScope(theme: any, root: Instance): any
		local scope = { theme = theme, base = copy(theme), root = root, alias = {}, current = {} }
		for _, token in ThemeManager.Tokens do
			scope.current[key(theme[token])] = token
		end
		ThemeManager.Scopes[scope] = true
		return scope
	end

	function ThemeManager.Translate(scope: any, color: Color3): Color3
		local n = key(color)
		if scope.current[n] then
			return color
		end
		local token = scope.alias[n]
		return if token then scope.theme[token] else color
	end

	local function recolor(scope: any, instance: any)
		local function fix(property: string)
			local old = instance[property]
			local new = ThemeManager.Translate(scope, old)
			if new ~= old then
				instance[property] = new
			end
		end
		if instance:GetAttribute("UFNoTheme") then
			return
		end
		if instance:IsA("GuiObject") then
			fix("BackgroundColor3")
		end
		if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
			fix("TextColor3")
		end
		if instance:IsA("TextBox") then
			fix("PlaceholderColor3")
		elseif instance:IsA("UIStroke") then
			fix("Color")
		elseif instance:IsA("ScrollingFrame") then
			fix("ScrollBarImageColor3")
		end
	end

	function ThemeManager.Apply(scope: any)
		local target = copy(scope.base)
		for _, layer in { Config.Preset.Theme or {}, Config.Theme } do
			for name, value in layer do
				local token = ThemeManager.Aliases[name] or name
				if typeof(value) == "Color3" then
					target[token] = value
				end
			end
		end
		-- unset derived tokens follow their parent
		local explicit = function(name: string): boolean
			return Config.Theme[name] ~= nil or (Config.Preset.Theme ~= nil and Config.Preset.Theme[name] ~= nil)
		end
		if not explicit("Sidebar") and explicit("Header") then target.Sidebar = target.Header end
		if not explicit("Divider") and explicit("Border") then target.Divider = target.Border end
		if not explicit("Selected") and explicit("SurfaceSecondary") then target.Selected = target.SurfaceSecondary end

		local appearance = setmetatable(table.clone(Config.Appearance), { __index = Config.Preset.Appearance })
		local radius = appearance.Radius
		target.Radius.Small = appearance.ButtonRadius or radius or target.Radius.Small
		target.Radius.Medium = appearance.ComponentRadius or radius or target.Radius.Medium
		target.Radius.Large = appearance.WindowRadius or radius or target.Radius.Large
		if appearance.Square then
			target.Radius.Small, target.Radius.Medium, target.Radius.Large = 0, 0, 0
		end
		target.Stroke = appearance.BorderThickness or target.Stroke
		target.Height.Header = appearance.HeaderHeight or target.Height.Header

		local sizes = Config.Typography
		local map = { AppTitle = sizes.TitleSize, Section = sizes.SectionSize, Component = sizes.ComponentSize or sizes.BodySize, Description = sizes.DescriptionSize, Button = sizes.ButtonSize, Value = sizes.BodySize }
		for role, size in map do
			target.Typography[role].Size = size
		end
		target.TextSize.Body = sizes.BodySize or target.TextSize.Body

		local animation = Config.Animation
		local factor = if animation.ReducedMotion or not animation.Enabled then 0 else animation.Speed / 0.2
		for name, seconds in scope.base.Duration do
			target.Duration[name] = seconds * factor
		end
		target.EasingStyle = animation.EasingStyle or target.EasingStyle
		target.EasingDirection = animation.EasingDirection or target.EasingDirection

		ThemeManager.Unique(target)
		local theme = scope.theme
		for _, token in ThemeManager.Tokens do
			scope.alias[key(theme[token])] = token
		end
		scope.current = {}
		for name, value in target do
			if type(value) == "table" and type(theme[name]) == "table" then
				for inner, innerValue in value do
					theme[name][inner] = innerValue
				end
			else
				theme[name] = value
			end
		end
		for _, token in ThemeManager.Tokens do
			scope.current[key(theme[token])] = token
		end
		if scope.animation then
			scope.animation:FlushColors()
		end
		recolor(scope, scope.root)
		for _, instance in scope.root:GetDescendants() do
			recolor(scope, instance)
		end
		if scope.after then
			scope.after(appearance)
		end
	end

	function ThemeManager.RefreshAll()
		for scope in ThemeManager.Scopes do
			ThemeManager.Apply(scope)
		end
	end

	local function preset(appearance: any): any
		return { Appearance = appearance }
	end
	ThemeManager.Presets.Modern = preset({})
	ThemeManager.Presets.Minimal = preset({ Shadows = false, BorderTransparency = 0.7, Radius = 4 })
	ThemeManager.Presets.Compact = preset({ CompactMode = true, Spacing = 5, Padding = 8 })
	ThemeManager.Presets.Glass = preset({ Transparency = 0.18, BorderTransparency = 0.35, Blur = 12, Radius = 12 })
	ThemeManager.Presets.Rounded = preset({ Radius = 14 })
	ThemeManager.Presets.Sharp = preset({ Radius = 0, Square = true })
	ThemeManager.Presets.Custom = preset({})

	function ThemeManager.Export(theme: any): string
		local out = {}
		for _, token in ThemeManager.Tokens do
			out[token] = theme[token]:ToHex()
		end
		return game:GetService("HttpService"):JSONEncode(out)
	end

	function ThemeManager.Import(json: string): (any, string?)
		local ok, data = pcall(function()
			return game:GetService("HttpService"):JSONDecode(json)
		end)
		if not ok or type(data) ~= "table" then
			return nil, "not valid JSON"
		end
		local out = {}
		for _, token in ThemeManager.Tokens do
			local hex = data[token]
			if hex ~= nil then
				if type(hex) ~= "string" or not string.match(hex, "^#?%x%x%x%x%x%x$") then
					return nil, "bad color for " .. token
				end
				out[token] = Color3.fromHex(hex)
			end
		end
		return out, nil
	end

	return ThemeManager
end

wrap("UNFLOW/Core/Theme", function(Theme, script, require)
	local ThemeManager = require(script.Parent.Parent.Managers.ThemeManager)
	local rawResolve = Theme.Resolve
	function Theme.Resolve(source: any): any
		local theme = rawResolve(source)
		ThemeManager.Complete(theme)
		return theme
	end
	return Theme
end)

wrap("UNFLOW/Core/Animation", function(Animation, script, require)
	local Root = script.Parent.Parent
	local Config = require(Root.Managers.ConfigurationManager)
	local ThemeManager = require(Root.Managers.ThemeManager)
	local rawPlay, rawInfo = Animation.Play, Animation._info

	function Animation:_info(seconds: number, ease: string?): any
		local custom = Config.Animation.Easing[ease or "Default"]
		if custom then
			return TweenInfo.new(seconds, custom.Style or self._theme.EasingStyle, custom.Direction or self._theme.EasingDirection)
		end
		return rawInfo(self, seconds, ease)
	end

	function Animation:Play(instance: any, goal: any, duration: number?, ease: string?, onDone: any)
		if self._scope then
			local translated = {}
			for property, value in goal do
				translated[property] = if typeof(value) == "Color3" then ThemeManager.Translate(self._scope, value) else value
			end
			goal = translated
		end
		local seconds = duration or self._theme.Duration.Normal
		local custom = Config.Animation.Easing[ease or "Default"]
		if Config.Animation.ReducedMotion or not Config.Animation.Enabled then
			seconds = 0
		elseif custom and custom.Scale then
			seconds *= custom.Scale
		end
		return rawPlay(self, instance, goal, seconds, ease, onDone)
	end

	-- finish color tweens before a theme swap; they never carry onDone callbacks
	function Animation:FlushColors()
		for instance, active in self._active do
			for property, record in table.clone(active) do
				if active[property] == record and typeof(record.goal[property]) == "Color3" then
					record.tween:Cancel()
					for name, value in record.goal do
						active[name] = nil
						instance[name] = value
					end
				end
			end
		end
	end
	return Animation
end)

factories["UNFLOW/Managers/NotificationManager"] = function(script, require)
	local Root = script.Parent.Parent
	local Helpers = require(Root.Utilities.Helpers)
	local Maid = require(Root.Utilities.Maid)
	local Theme = require(Root.Core.Theme)
	local Animation = require(Root.Core.Animation)
	local ThemeManager = require(Root.Managers.ThemeManager)
	local Config = require(Root.Managers.ConfigurationManager)
	local RunService = game:GetService("RunService")
	local create = Helpers.Create

	local Manager = {}
	Manager.Config = {
		Position = "TopRight", Duration = 4, MaxVisible = 5, Spacing = 10, Margin = 16, Width = 280,
		AnimationSpeed = 0.25, PauseOnHover = true, ShowProgress = true, KeepWhenHidden = true,
		Radius = nil :: number?, Transparency = 0, ShadowTransparency = 0.8, TitleSize = 13, TextSize = 11,
		Types = {
			Success = { Icon = "✓", Token = "Success" },
			Error = { Icon = "✕", Token = "Danger" },
			Warning = { Icon = "!", Token = "Warning" },
			Info = { Icon = "i", Token = "Info" },
			Custom = { Icon = "•", Token = "Accent" },
		} :: any,
	}
	local POSITIONS = { TopRight = true, TopLeft = true, BottomRight = true, BottomLeft = true, TopCenter = true, BottomCenter = true }

	local active: { any }, queue: { any } = {}, {}
	local gui: any, scope: any, animation: any, ticker: any = nil, nil, nil, nil

	local function ensure(parent: any)
		if gui and gui.Parent then
			return
		end
		gui = create("ScreenGui", {
			Name = "UNFLOW_Notifications", ResetOnSpawn = false, DisplayOrder = 1000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = parent or (type(gethui) == "function" and gethui())
				or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"),
		})
		local theme = Theme.Resolve(nil)
		scope = ThemeManager.NewScope(theme, gui)
		animation = Animation.new(theme)
		animation._scope = scope
		scope.animation = animation
		ThemeManager.Apply(scope)
	end

	local function speed(): number
		return Manager.Config.AnimationSpeed
	end

	local function place(position: string, offset: number, height: number, outside: boolean): UDim2
		local c = Manager.Config
		local top = string.sub(position, 1, 3) == "Top"
		local y = if top then offset else -offset - height
		local yScale = if top then 0 else 1
		if string.find(position, "Right") then
			return if outside then UDim2.new(1, 24, yScale, y) else UDim2.new(1, -c.Margin - c.Width, yScale, y)
		elseif string.find(position, "Left") then
			return if outside then UDim2.new(0, -c.Width - 24, yScale, y) else UDim2.new(0, c.Margin, yScale, y)
		end
		if outside then
			y = if top then -height - 24 else 24
		end
		return UDim2.new(0.5, -c.Width / 2, yScale, y)
	end

	local function restack()
		local offsets = {}
		for _, item in active do
			local offset = offsets[item.position] or Manager.Config.Margin
			local goal = place(item.position, offset, item.height, false)
			if item.goal ~= goal then
				item.goal = goal
				item.offset = offset
				animation:Play(item.holder, { Position = goal }, speed(), "Notification")
			end
			offsets[item.position] = offset + item.height + Manager.Config.Spacing
		end
	end

	local function step(dt: number)
		local timed = false
		for _, item in table.clone(active) do
			if item.duration > 0 then
				timed = true
				if not (item.hover and Manager.Config.PauseOnHover) then
					item.remaining -= dt
				end
				if item.progress == nil then
					item.fill.Size = UDim2.fromScale(math.clamp(item.remaining / item.duration, 0, 1), 1)
				end
				if item.remaining <= 0 then
					item:Close()
				end
			end
		end
		if not timed and ticker then
			ticker:Disconnect()
			ticker = nil
		end
	end

	local Notification = {}
	Notification.__index = Notification

	function Notification:_paint()
		local data, theme = self.data, scope.theme
		local style = Manager.Config.Types[data.Type] or Manager.Config.Types.Info
		local accent = data.AccentColor or style.AccentColor or theme[style.Token or "Accent"]
		self.title.Text = tostring(data.Title or "UNFLOW")
		self.text.Text = tostring(data.Description or "")
		self.text.Visible = self.text.Text ~= ""
		local icon = tostring(data.Icon or style.Icon or "i")
		local image = string.match(icon, "^rbx") ~= nil
		self.icon.Text = if image then "" else icon
		self.image.Image = if image then icon else ""
		self.icon.TextColor3 = accent
		self.stroke.Color = data.BorderColor or style.BorderColor or theme.Border
		self.fill.BackgroundColor3 = data.ProgressColor or style.ProgressColor or accent
		self.bar.Visible = self.progress ~= nil or (Manager.Config.ShowProgress and self.duration > 0)
	end

	function Notification:_measure()
		local scale = self.scale.Scale
		if scale <= 0 then
			return
		end
		local height = math.max(46, math.ceil(self.layout.AbsoluteContentSize.Y / scale) + 22)
		if height ~= self.height then
			self.height = height
			self.holder.Size = UDim2.fromOffset(Manager.Config.Width, height)
			if table.find(active, self) then
				restack()
			end
		end
	end

	function Notification:_show()
		local c, theme = Manager.Config, scope.theme
		local radius = c.Radius or theme.Radius.Medium
		self.maid = Maid.new()
		self.height = 56
		self.holder = self.maid:Give(create("Frame", {
			Name = "Notification", BackgroundTransparency = 1, Size = UDim2.fromOffset(c.Width, self.height), Parent = gui,
		}))
		self.shadow = create("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-3, 0), Size = UDim2.new(1, 6, 1, 6), Parent = self.holder,
		}, { Helpers.Corner(radius + 3) })
		self.stroke = Helpers.Stroke(theme.Border)
		self.card = create("CanvasGroup", {
			BackgroundColor3 = theme.Surface, BackgroundTransparency = c.Transparency, GroupTransparency = 1,
			Active = true, ZIndex = 2, Size = UDim2.fromScale(1, 1), Parent = self.holder,
		}, { Helpers.Corner(radius), self.stroke })
		self.scale = create("UIScale", { Scale = 0.96, Parent = self.card })
		self.icon = create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(18, 18),
			TextSize = 14, FontFace = theme.Font.Bold, Parent = self.card,
		})
		self.image = create("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = self.icon })
		local content = create("Frame", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 10), Size = UDim2.new(1, -64, 1, -20), Parent = self.card,
		})
		self.layout = Helpers.List(4)
		self.layout.Parent = content
		local function line(order: number, size: number, color: Color3): any
			return create("TextLabel", {
				BackgroundTransparency = 1, LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0),
				TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextSize = size, TextColor3 = color,
				FontFace = theme.Font.Medium, Text = "", Parent = content,
			})
		end
		self.title = line(1, c.TitleSize, theme.Text)
		self.text = line(2, c.TextSize, theme.SubText)
		local close = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 8), Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1, Text = "✕", TextSize = 11, TextColor3 = theme.SubText, Parent = self.card,
		})
		self.bar = create("Frame", {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = theme.SurfaceSecondary, Parent = self.card,
		})
		self.fill = create("Frame", { Size = UDim2.fromScale(self.progress or 1, 1), Parent = self.bar })

		self.maid:Give(close.Activated:Connect(function()
			self:Close()
		end))
		self.maid:Give(self.card.MouseEnter:Connect(function()
			self.hover = true
		end))
		self.maid:Give(self.card.MouseLeave:Connect(function()
			self.hover = false
		end))
		self.maid:Give(self.layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			self:_measure()
		end))
		self:_paint()
		self:_measure()

		local offset = c.Margin
		for _, other in active do
			if other.position == self.position then
				offset += other.height + c.Spacing
			end
		end
		self.holder.Position = place(self.position, offset, self.height, true)
		table.insert(active, self)
		restack()
		animation:Play(self.card, { GroupTransparency = 0 }, speed(), "Notification")
		animation:Play(self.scale, { Scale = 1 }, speed(), "Notification")
		animation:Play(self.shadow, { BackgroundTransparency = c.ShadowTransparency }, speed(), "Notification")
		if self.duration > 0 and not ticker then
			ticker = RunService.Heartbeat:Connect(step)
		end
	end

	local function pump()
		local index = 1
		while queue[index] do
			local item = queue[index]
			local count, used = 0, Manager.Config.Margin
			for _, other in active do
				if other.position == item.position then
					count += 1
					used += other.height + Manager.Config.Spacing
				end
			end
			local view = gui.AbsoluteSize.Y
			if count < Manager.Config.MaxVisible and (count == 0 or view <= 0 or used + 90 <= view) then
				table.remove(queue, index)
				item:_show()
			else
				index += 1
			end
		end
	end

	function Notification:Close()
		if self.closed then
			return
		end
		self.closed = true
		local pending = table.find(queue, self)
		if pending then
			table.remove(queue, pending)
			return
		end
		local index = table.find(active, self)
		if not index then
			return
		end
		table.remove(active, index)
		animation:Play(self.card, { GroupTransparency = 1 }, speed(), "Notification")
		animation:Play(self.scale, { Scale = 0.96 }, speed(), "Notification")
		animation:Play(self.shadow, { BackgroundTransparency = 1 }, speed(), "Notification")
		animation:Play(self.holder, { Position = place(self.position, self.offset or 0, self.height, true) }, speed(), "Notification", function()
			self.maid:Destroy()
		end)
		restack()
		pump()
	end

	function Notification:Update(data: any)
		if self.closed then
			return
		end
		for k, v in data do
			self.data[k] = v
		end
		if data.Duration ~= nil or data.Persistent ~= nil then
			self.duration = if self.data.Persistent then 0 else math.max(0, self.data.Duration or Manager.Config.Duration)
			self.remaining = self.duration
		end
		if data.Position and POSITIONS[data.Position] then
			self.position = data.Position
		end
		if self.holder then
			self:_paint()
			self:_measure()
			restack()
			if self.duration > 0 and not ticker then
				ticker = RunService.Heartbeat:Connect(step)
			end
		end
	end

	-- 0..1; takes over the bar from the countdown
	function Notification:SetProgress(value: number)
		if self.closed or value ~= value then
			return
		end
		self.progress = math.clamp(value, 0, 1)
		if self.fill then
			self.bar.Visible = true
			self.fill.Size = UDim2.fromScale(self.progress, 1)
		end
	end

	function Manager.Notify(data: any, parent: any?): any
		ensure(parent)
		data = table.clone(data or {})
		data.Type = data.Type or "Info"
		local duration = if data.Persistent then 0 else math.max(0, data.Duration or Manager.Config.Duration)
		local item = setmetatable({
			data = data, duration = duration, remaining = duration, closed = false, hover = false,
			position = if POSITIONS[data.Position] then data.Position else Manager.Config.Position,
		}, Notification)
		table.insert(queue, item)
		pump()
		return item
	end

	function Manager.Configure(config: any)
		for k, v in config do
			if k == "Position" and not POSITIONS[v] then
				warn("[UNFLOW] notification: unknown Position " .. tostring(v))
			elseif k == "Types" then
				for name, style in v do
					local merged = table.clone(Manager.Config.Types[name] or Manager.Config.Types.Custom)
					for inner, value in style do
						merged[inner] = value
					end
					Manager.Config.Types[name] = merged
				end
			else
				Manager.Config[k] = v
			end
		end
		-- applies to notifications created afterwards
		if gui then
			pump()
			restack()
		end
	end

	function Manager.SetHidden(hidden: boolean)
		if gui then
			gui.Enabled = Manager.Config.KeepWhenHidden or not hidden
		end
	end

	function Manager.Destroy()
		if ticker then
			ticker:Disconnect()
			ticker = nil
		end
		for _, item in active do
			item.closed = true
			item.maid:Destroy()
		end
		table.clear(active)
		table.clear(queue)
		if gui then
			animation:CancelAll()
			ThemeManager.Scopes[scope] = nil
			gui:Destroy()
			gui, scope, animation = nil, nil, nil
		end
	end

	return Manager
end

factories["UNFLOW/Components/Checkbox"] = function(script, require)
	local Root = script.Parent.Parent
	local Control = require(Root.Core.Control)
	local Helpers = require(Root.Utilities.Helpers)
	local create = Helpers.Create
	local Checkbox = Control.Extend()

	function Checkbox.new(ctx: any, parent: Instance, options: any): any
		local theme = ctx.Theme
		local self = Control.new(Checkbox, ctx, parent, options, theme.Height.Toggle)
		self.Value = options.Default == true
		self.Default = self.Value
		self:Label({ Text = options.Title or "", Size = UDim2.new(1, -28, 1, 0) })
		self.box = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(18, 18),
			FontFace = theme.Font.Bold, TextSize = 13, Parent = self.Instance,
		}, { Helpers.Corner(4), Helpers.Stroke(theme.Border) })
		self:_render()
		self:Track(self.box)
		self.maid:Give(self.box.Activated:Connect(function()
			if not self.Disabled then
				self:Set(not self.Value)
			end
		end))
		return self:Ready()
	end
	function Checkbox:_render()
		self.box.Text = if self.Value then "✓" else ""
		self.box.TextColor3 = self.theme.Knob
		self.box.BackgroundColor3 = if self.Value then self.theme.Accent else self.theme.SurfaceSecondary
	end
	function Checkbox:Get(): boolean
		return self.Value
	end
	function Checkbox:Set(value: boolean, silent: boolean?)
		if (value == true) == self.Value then
			return
		end
		self.Value = value == true
		self:_render()
		self:Emit(self.Value, silent)
	end
	return Checkbox
end

factories["UNFLOW/Components/Input"] = function(script, require)
	local Root = script.Parent.Parent
	local Control = require(Root.Core.Control)
	local Helpers = require(Root.Utilities.Helpers)
	local create = Helpers.Create
	local Input = Control.Extend()

	function Input.new(ctx: any, parent: Instance, options: any): any
		local theme = ctx.Theme
		local self = Control.new(Input, ctx, parent, options, theme.Height.Control)
		self.Value = tostring(options.Default or "")
		self.Default = self.Value
		self:Label({ Text = options.Title or "", TextColor3 = theme.SubText, Size = UDim2.new(0.45, 0, 1, 0) })
		self.box = create("TextBox", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.55, 1),
			BackgroundColor3 = theme.Inset, TextColor3 = theme.Text, PlaceholderColor3 = theme.Muted,
			PlaceholderText = options.Placeholder or "", Text = self.Value, ClearTextOnFocus = false,
			FontFace = theme.Font.Medium, TextSize = theme.TextSize.Body, ClipsDescendants = true, Parent = self.Instance,
		}, { Helpers.Corner(theme.Radius.Small), Helpers.Stroke(theme.Border), Helpers.Padding(8, 0) })
		self.maid:Give(self.box.FocusLost:Connect(function()
			if self.Disabled then
				self.box.Text = self.Value
			else
				self:Set(self.box.Text)
			end
		end))
		return self:Ready()
	end
	function Input:SetDisabled(disabled: boolean)
		self.box.TextEditable = not disabled
		if disabled then
			self.box:ReleaseFocus()
		end
		Control.SetDisabled(self, disabled)
	end
	function Input:Get(): string
		return self.Value
	end
	function Input:Set(value: string, silent: boolean?)
		value = tostring(value)
		local limit = self.options.MaxLength
		if limit then
			value = string.sub(value, 1, (utf8.offset(value, limit + 1) or #value + 1) - 1)
		end
		self.box.Text = value
		if value == self.Value then
			return
		end
		self.Value = value
		self:Emit(value, silent)
	end
	return Input
end

factories["UNFLOW/Components/ColorPicker"] = function(script, require)
	local Root = script.Parent.Parent
	local Control = require(Root.Core.Control)
	local Helpers = require(Root.Utilities.Helpers)
	local PopupManager = require(Root.Managers.PopupManager)
	local create = Helpers.Create
	local ColorPicker = Control.Extend()

	function ColorPicker.new(ctx: any, parent: Instance, options: any): any
		local theme = ctx.Theme
		local self = Control.new(ColorPicker, ctx, parent, options, theme.Height.Control)
		self.Value = options.Default or Color3.new(1, 1, 1)
		self.Default = self.Value
		self.hsv = { self.Value:ToHSV() }
		self:Label({ Text = options.Title or "", TextColor3 = theme.SubText, Size = UDim2.new(1, -52, 1, 0) })
		self.swatch = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(44, 18),
			BackgroundColor3 = self.Value, Text = "", Parent = self.Instance,
		}, { Helpers.Corner(theme.Radius.Small), Helpers.Stroke(theme.Border) })
		self.swatch:SetAttribute("UFNoTheme", true)
		self:Track(self.swatch)
		self.maid:Give(self.swatch.Activated:Connect(function()
			if not self.Disabled then
				self:_open()
			end
		end))
		self.maid:Give(function()
			if self.popup then
				PopupManager.Destroy(self.popup)
			end
		end)
		return self:Ready()
	end

	function ColorPicker:_build()
		local popup = PopupManager.Create(self.ctx, "ColorPicker")
		self.popup, self.bars = popup, {}
		for index = 1, 3 do
			local bar = create("TextButton", {
				Text = "", Position = UDim2.fromOffset(12, 12 + (index - 1) * 26), Size = UDim2.new(1, -24, 0, 16),
				BackgroundColor3 = Color3.new(1, 1, 1), Parent = popup.panel,
			}, { Helpers.Corner(4) })
			bar:SetAttribute("UFNoTheme", true)
			local gradient = create("UIGradient", { Parent = bar })
			local knob = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 4, 1, 4),
				BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar,
			}, { Helpers.Stroke(Color3.new(0, 0, 0)) })
			knob:SetAttribute("UFNoTheme", true)
			self.bars[index] = { gradient = gradient, knob = knob }
			bar.InputBegan:Connect(function(input: InputObject)
				if self.Disabled then
					return
				end
				self.ctx.Input:BeginDrag(input, function(position: Vector3)
					local width = bar.AbsoluteSize.X
					if width > 0 then
						self.hsv[index] = math.clamp((position.X - bar.AbsolutePosition.X) / width, 0, 1)
						self:_commit(Color3.fromHSV(self.hsv[1], self.hsv[2], self.hsv[3]))
					end
				end)
			end)
		end
	end

	function ColorPicker:_render()
		self.swatch.BackgroundColor3 = self.Value
		if not self.bars then
			return
		end
		local h, s, v = self.hsv[1], self.hsv[2], self.hsv[3]
		local hues = {}
		for i = 0, 6 do
			table.insert(hues, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
		end
		self.bars[1].gradient.Color = ColorSequence.new(hues)
		self.bars[2].gradient.Color = ColorSequence.new(Color3.fromHSV(h, 0, v), Color3.fromHSV(h, 1, v))
		self.bars[3].gradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		for index, bar in self.bars do
			bar.knob.Position = UDim2.fromScale(self.hsv[index], 0.5)
		end
	end

	function ColorPicker:_open()
		if not self.popup then
			self:_build()
		end
		self:_render()
		PopupManager.Show(self.ctx, self.popup, self.swatch, 200, 92)
	end

	function ColorPicker:_commit(value: Color3, silent: boolean?)
		local changed = value ~= self.Value
		self.Value = value
		self:_render()
		if changed then
			self:Emit(value, silent)
		end
	end
	function ColorPicker:Get(): Color3
		return self.Value
	end
	function ColorPicker:Set(value: Color3, silent: boolean?)
		if typeof(value) ~= "Color3" then
			return
		end
		self.hsv = { value:ToHSV() }
		self:_commit(value, silent)
	end
	return ColorPicker
end

-- per-instance styling of existing controls
factories["UNFLOW/Managers/Styler"] = function(script, require)
	local Config = require(script.Parent.ConfigurationManager)
	local Styler = {}
	local SCALABLE = { Toggle = true, Button = true, Keybind = true, Dropdown = true, SegmentedControl = true, Slider = true, Input = true, Checkbox = true, ColorPicker = true }
	local POPUPS = { Dropdown = true, ColorPicker = true, KeybindSettings = true }

	local function appearance(): any
		return setmetatable(table.clone(Config.Appearance), { __index = Config.Preset.Appearance })
	end

	local function remember(instance: any, name: string, value: any): any
		local saved = instance:GetAttribute(name)
		if saved == nil then
			instance:SetAttribute(name, value)
			return value
		end
		return saved
	end

	local function context(instance: any, stop: Instance): (string?, boolean)
		local node = instance
		while node and node ~= stop do
			local kind = node:GetAttribute("UFKind")
			if kind then
				return kind, false
			end
			if node:IsA("Frame") and POPUPS[node.Name] then
				return "Dropdown", true
			end
			node = node.Parent
		end
		return nil, false
	end

	function Styler.Tree(root: Instance, theme: any)
		local a = appearance()
		local list = root:GetDescendants()
		table.insert(list, root)
		for _, item in list do
			if item:IsA("UICorner") then
				local kind, popup = context(item, root.Parent :: any)
				local style = kind and Config.Components[kind] or {}
				local parent: any = item.Parent
				local square = style.Square or a.Square
				local round = remember(item, "UFRound", item.CornerRadius.Scale > 0)
				if round then
					item.CornerRadius = if square then UDim.new(0, 0) else UDim.new(1, 0)
				elseif parent and parent.Name ~= "Shadow" then
					local original = remember(item, "UFRadius", item.CornerRadius.Offset)
					local r = style.Radius
					if not r and (popup or kind == "Dropdown") then
						r = a.DropdownRadius or a.Radius
					elseif not r and (parent.Name == "Window" or parent.Name == "Header" or parent.Name == "Footer") then
						r = a.WindowRadius or a.Radius
					elseif not r and parent:IsA("TextButton") then
						r = a.ButtonRadius or a.Radius
					elseif not r then
						r = a.ComponentRadius or a.Radius
					end
					item.CornerRadius = UDim.new(0, if square then 0 else r or original)
				end
			elseif item:IsA("UIStroke") and not (item.Parent and item.Parent.Parent and item.Parent.Parent.Name == "Icon") then
				local kind = context(item, root.Parent :: any)
				local style = kind and Config.Components[kind] or {}
				local thick = remember(item, "UFThick", item.Thickness)
				local trans = remember(item, "UFTrans", item.Transparency)
				item.Thickness = style.BorderThickness or a.BorderThickness or thick
				item.Transparency = style.BorderTransparency or a.BorderTransparency or trans
			end
		end
	end

	function Styler.Control(control: any)
		local kind = control.Instance:GetAttribute("UFKind")
		local a, style = appearance(), Config.Components[kind] or {}
		local theme = control.theme
		if SCALABLE[kind] then
			local original = remember(control.Instance, "UFHeight", control.Instance.Size.Y.Offset)
			local delta = (if a.ComponentHeight then a.ComponentHeight - 32 else 0) + (if a.CompactMode then -4 else 0)
			local height = math.max(18, style.Height or original + delta)
			local size = control.Instance.Size
			control.Instance.Size = UDim2.new(size.X.Scale, size.X.Offset, size.Y.Scale, height)
			if kind == "Dropdown" then
				control.head.Size = UDim2.new(0.55, 0, 0, height)
				local title = control.Instance:FindFirstChildOfClass("TextLabel")
				if title then
					title.Size = UDim2.new(0.45, 0, 0, height)
				end
			end
		end
		local first = true
		for _, label in control.Instance:GetDescendants() do
			if label:IsA("TextLabel") and label.Name ~= "Chevron" then
				local role = if kind == "Button" then (if label == control.title then "Button" else "Description")
					elseif first or label == control.valueLabel then "Component" else "Description"
				first = false
				local size = style.TextSize or theme.Typography[role].Size
				local Typography = Config.Typography
				if style.TextSize or Typography.BodySize or Typography.ComponentSize or Typography.DescriptionSize or Typography.ButtonSize then
					label.TextSize = size
				end
			end
		end
		if kind == "Divider" then
			local line = control.Instance:FindFirstChildOfClass("Frame")
			line.BackgroundColor3 = theme.Divider
			line.Size = UDim2.new(1, 0, 0, theme.Stroke)
		elseif kind == "SegmentedControl" then
			control.indicator.BackgroundColor3 = theme.Selected
		elseif kind == "Checkbox" then
			control:_render()
		end
		if style.BackgroundTransparency then
			for _, child in control.Instance:GetDescendants() do
				if child:IsA("TextButton") and child.Name ~= "Veil" and child.BackgroundTransparency < 1 then
					child.BackgroundTransparency = style.BackgroundTransparency
				end
			end
		end
		Styler.Tree(control.Instance, theme)
	end
	return Styler
end

wrap("UNFLOW/Core/Container", function(Container, script, require)
	local Root = script.Parent.Parent
	local Styler = require(Root.Managers.Styler)
	for _, name in { "Checkbox", "Input", "ColorPicker" } do
		local component = require(Root.Components[name])
		Container["Create" .. name] = function(self: any, options: any?): any
			local control = component.new(self.ctx, self.Body, options or {})
			self:_place(control.Instance)
			table.insert(self._items, control)
			return control
		end
	end
	for _, name in { "Toggle", "Slider", "Button", "Keybind", "Dropdown", "Label", "Divider", "Paragraph", "SegmentedControl", "CircularControl", "Checkbox", "Input", "ColorPicker" } do
		local make = Container["Create" .. name]
		Container["Create" .. name] = function(self: any, options: any?): any
			local control = make(self, options)
			control.Instance:SetAttribute("UFKind", name)
			table.insert(self.ctx.Controls, control)
			control.maid:Give(function()
				local index = table.find(self.ctx.Controls, control)
				if index then
					table.remove(self.ctx.Controls, index)
				end
			end)
			Styler.Control(control)
			return control
		end
	end
	return Container
end)

wrap("UNFLOW/Components/Dropdown", function(Dropdown)
	local rawNew = Dropdown.new
	function Dropdown.new(ctx: any, parent: Instance, options: any): any
		local self = rawNew(ctx, parent, options)
		-- drop the cloned theme from the V3 patch so later theme changes reach it
		self.ctx, self.theme = ctx, ctx.Theme
		return self
	end
	return Dropdown
end)

wrap("UNFLOW/Managers/PopupManager", function(PopupManager, script, require)
	local Styler = require(script.Parent.Styler)
	local rawShow = PopupManager.Show
	function PopupManager.Show(ctx: any, popup: any, anchor: any, width: number, height: number, onClose: any): boolean
		local shown = rawShow(ctx, popup, anchor, width, height, onClose)
		if shown then
			Styler.Tree(popup.holder, ctx.Theme)
		end
		return shown
	end
	return PopupManager
end)

wrap("UNFLOW/Core/Window", function(Window, script, require)
	local Root = script.Parent.Parent
	local Helpers = require(Root.Utilities.Helpers)
	local Config = require(Root.Managers.ConfigurationManager)
	local ThemeManager = require(Root.Managers.ThemeManager)
	local Styler = require(Root.Managers.Styler)
	local Notifications = require(Root.Managers.NotificationManager)
	local PopupManager = require(Root.Managers.PopupManager)
	local Lighting = game:GetService("Lighting")
	local create = Helpers.Create

	-- replaces the old footer status area (the bottom-left notification)
	function Window:_buildFooter()
		local theme = self.theme
		local footer = create("Frame", {
			Name = "Footer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, theme.Height.Footer), BackgroundColor3 = theme.Footer, Parent = self.root,
		}, { Helpers.Corner(theme.Radius.Large) })
		self.footer = footer
		create("Frame", { Name = "Edge", BackgroundColor3 = theme.Footer, Size = UDim2.new(1, 0, 0, theme.Radius.Large), Parent = footer },
			{ create("Frame", { BackgroundColor3 = theme.Border, Size = UDim2.new(1, 0, 0, theme.Stroke) }) })
		local exit = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -theme.Spacing.MD, 0.5, 0), Size = UDim2.fromOffset(64, 24),
			BackgroundTransparency = 1, FontFace = theme.Typography.Status.Font, TextSize = theme.Typography.Status.Size,
			TextColor3 = theme.SubText, Text = self.options.ExitLabel or "Exit", Parent = footer,
		})
		self.maid:Give(exit.MouseEnter:Connect(function()
			self.animation:Play(exit, { TextColor3 = theme.Danger }, theme.Duration.Fast)
		end))
		self.maid:Give(exit.MouseLeave:Connect(function()
			self.animation:Play(exit, { TextColor3 = theme.SubText }, theme.Duration.Fast)
		end))
		self.maid:Give(exit.Activated:Connect(function()
			self:Destroy()
		end))
	end

	function Window:Notify(data: any): any
		return Notifications.Notify(data)
	end

	-- kept for compatibility: every old status call becomes a notification
	function Window:SetStatus(message: string, kind: string?)
		if not self.Destroyed then
			Notifications.Notify({
				Title = self.options.Title or "UNFLOW", Description = message,
				Type = if kind == "Warning" or kind == "Error" then kind else "Success",
			})
		end
	end

	local function sidebar(self: any, width: number)
		local theme = self.theme
		local header, footer = theme.Height.Header, theme.Height.Footer
		local list = self.tabBar:FindFirstChildOfClass("UIListLayout")
		if width > 0 then
			if not self.sidebar then
				self.sidebar = create("Frame", { Name = "Sidebar", BackgroundColor3 = theme.Sidebar, Parent = self.root })
			end
			self.sidebar.Position = UDim2.fromOffset(0, header)
			self.sidebar.Size = UDim2.new(0, width, 1, -header - footer)
			self.sidebar.Visible = not self.Minimized
			self.tabBar.Parent = self.sidebar
			self.tabBar.AnchorPoint = Vector2.zero
			self.tabBar.Position = UDim2.fromOffset(8, 8)
			self.tabBar.AutomaticSize = Enum.AutomaticSize.Y
			self.tabBar.Size = UDim2.new(1, -16, 0, 0)
			list.FillDirection = Enum.FillDirection.Vertical
		elseif self.sidebar then
			self.tabBar.Parent = self.root:FindFirstChild("Header")
			self.tabBar.AnchorPoint = Vector2.new(0.5, 0.5)
			self.tabBar.Position = UDim2.fromScale(0.5, 0.5)
			self.tabBar.AutomaticSize = Enum.AutomaticSize.X
			self.tabBar.Size = UDim2.fromOffset(0, 24)
			list.FillDirection = Enum.FillDirection.Horizontal
			self.sidebar:Destroy()
			self.sidebar = nil
		end
	end

	local function effects(self: any, a: any)
		local theme = self.theme
		local shadows = a.Shadows == true or (a.Shadows ~= false and a.ShadowTransparency ~= nil)
		if shadows and not self.shadow then
			self.shadow = create("Frame", { Name = "Shadow", BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 0, Parent = self.gui }, { Helpers.Corner(theme.Radius.Large) })
			self.shadowScale = create("UIScale", { Parent = self.shadow })
			local function sync()
				local root = self.root
				self.shadow.AnchorPoint = root.AnchorPoint
				self.shadow.Position = root.Position + UDim2.fromOffset(0, 6)
				self.shadow.Size = root.Size
				self.shadow.Visible = root.Visible and root.GroupTransparency < 0.5
				self.shadowScale.Scale = self.uiScale.Scale * 1.015
			end
			self.shadowLinks = {}
			for _, property in { "Position", "Size", "Visible", "GroupTransparency" } do
				table.insert(self.shadowLinks, self.root:GetPropertyChangedSignal(property):Connect(sync))
			end
			table.insert(self.shadowLinks, self.uiScale:GetPropertyChangedSignal("Scale"):Connect(sync))
			self.root.ZIndex = 1
			sync()
		elseif not shadows and self.shadow then
			for _, link in self.shadowLinks do
				link:Disconnect()
			end
			self.shadow:Destroy()
			self.shadow = nil
		end
		if self.shadow then
			self.shadow.BackgroundTransparency = a.ShadowTransparency or 0.7
		end
		local blur = a.Blur or 0
		if blur > 0 then
			self.blur = self.blur or create("BlurEffect", { Name = "UNFLOW_Blur", Parent = Lighting })
			self.blur.Size = blur
			self.blur.Enabled = self.Visible
		elseif self.blur then
			self.blur:Destroy()
			self.blur = nil
		end
	end

	local function styleSection(theme: any, section: any, a: any)
		local card = section.Instance
		card.BackgroundTransparency = a.Transparency or 0
		local gap = a.Spacing or (if a.CompactMode then 5 else theme.Spacing.SM)
		card:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, gap)
		section.Body:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, gap)
		local pad = card:FindFirstChildOfClass("UIPadding")
		local x = a.Padding or (if a.CompactMode then 8 else theme.Spacing.LG)
		local y = a.Padding or (if a.CompactMode then 8 else theme.Spacing.MD + 2)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, x), UDim.new(0, x)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
		local head = card:FindFirstChildOfClass("TextButton")
		if head then
			for _, label in head:GetChildren() do
				if label:IsA("TextLabel") then
					local title = label.Position.Y.Offset == 0
					label.TextSize = theme.Typography[if title then "Section" else "Description"].Size
				end
			end
		end
	end

	local function relayout(self: any, a: any)
		local theme, base = self.theme, self._baseLayout
		local oldWidth, oldHeight = self.width, self.height
		PopupManager.Close(true)
		self.width = a.WindowWidth or base.width
		self.height = a.WindowHeight or base.height
		local header, footer = theme.Height.Header, theme.Height.Footer
		local side = a.SidebarWidth or 0
		local margin = a.WindowPadding or theme.Layout.Margin
		local top = header + theme.Spacing.SM + 2
		self.root.Size = UDim2.fromOffset(self.width, if self.Minimized then header else self.height)
		local bar = self.root:FindFirstChild("Header")
		bar.Size = UDim2.new(1, 0, 0, header)
		bar.Brand.Size = UDim2.fromOffset(0, header)
		self.actions.Size = UDim2.fromOffset(0, header)
		self.body.Position = UDim2.fromOffset(side + margin, top)
		self.body.Size = UDim2.new(1, -side - margin * 2, 1, -top - footer - theme.Spacing.SM - 2)
		sidebar(self, side)

		local transparency = a.Transparency or 0
		for _, frame in { self.root, bar, self.footer, self.sidebar } do
			if frame then
				frame.BackgroundTransparency = transparency
			end
		end
		self.headerEdge.BackgroundTransparency = transparency
		local edge = self.footer:FindFirstChild("Edge")
		edge.BackgroundTransparency = transparency

		for _, tab in self._tabs do
			if tab.Button then
				tab.Button.BackgroundColor3 = theme.Selected
				if Config.Typography.NavSize then
					tab.Button.TextSize = Config.Typography.NavSize
				end
			end
			for _, section in tab._sections do
				styleSection(theme, section, a)
			end
		end
		local brand = bar.Brand
		for _, child in brand:GetChildren() do
			if child:IsA("TextLabel") and child.LayoutOrder == 2 then
				child.TextSize = theme.Typography.AppTitle.Size
			end
		end
		Styler.Tree(self.root, theme)
		for _, control in self.ctx.Controls do
			Styler.Control(control)
		end
		effects(self, a)
		if a.WindowPosition and a.WindowPosition ~= self._position then
			self._position = a.WindowPosition
			self.center = Vector2.new(a.WindowPosition.X + self.width * self._scale / 2, a.WindowPosition.Y)
			self:_layout()
		elseif self.width ~= oldWidth or self.height ~= oldHeight then
			self:_layout()
		else
			self:_moveTo(self.center.X, self.center.Y)
		end
	end

	local rawNew = Window.new
	function Window.new(options: any): any
		if not Config.Animation.LogoIntro or Config.Animation.ReducedMotion or not Config.Animation.Enabled then
			options = table.clone(options)
			options.Intro = false
		end
		local self = rawNew(options)
		self.ctx.Controls = {}
		self._baseLayout = { width = self.width, height = self.height }
		local scope = ThemeManager.NewScope(self.theme, self.gui)
		self._scope = scope
		self.animation._scope = scope
		scope.animation = self.animation
		scope.after = function(a)
			relayout(self, a)
		end
		ThemeManager.Apply(scope)
		return self
	end

	local rawTab = Window.CreateTab
	function Window:CreateTab(name: string, options: any?): any
		local tab = rawTab(self, name, options)
		if tab.Button then
			tab.Button.BackgroundColor3 = self.theme.Selected
			Styler.Tree(tab.Button, self.theme)
		end
		local rawSection = tab.CreateSection
		tab.CreateSection = function(t: any, config: any): any
			local section = rawSection(t, config)
			local a = setmetatable(table.clone(Config.Appearance), { __index = Config.Preset.Appearance })
			styleSection(self.theme, section, a)
			Styler.Tree(section.Instance, self.theme)
			return section
		end
		return tab
	end

	local rawVisible, rawMinimized, rawDestroy = Window.SetVisible, Window.SetMinimized, Window.Destroy
	function Window:SetVisible(visible: boolean)
		rawVisible(self, visible)
		if self.blur then
			self.blur.Enabled = self.Visible
		end
		Notifications.SetHidden(not self.Visible)
	end
	function Window:SetMinimized(minimized: boolean)
		rawMinimized(self, minimized)
		if self.sidebar then
			self.sidebar.Visible = not minimized
		end
	end
	function Window:Destroy()
		if self.Destroyed then
			return
		end
		ThemeManager.Scopes[self._scope] = nil
		if self.blur then
			self.blur:Destroy()
			self.blur = nil
		end
		Notifications.SetHidden(false)
		rawDestroy(self)
	end

	local rawExport, rawImport = Window.ExportConfig, Window.ImportConfig
	function Window:ExportConfig(): any
		local data = rawExport(self)
		for flag, value in data.Values do
			if typeof(value) == "Color3" then
				data.Values[flag] = { Color = value:ToHex() }
			end
		end
		return data
	end
	function Window:ImportConfig(data: any): (boolean, string?)
		local ok, err = rawImport(self, data)
		if ok then
			for flag, value in data.Values do
				local control = self.state._flags[flag]
				if control and type(value) == "table" and type(value.Color) == "string" and string.match(value.Color, "^%x%x%x%x%x%x$") then
					control:Set(Color3.fromHex(value.Color))
				end
			end
		end
		return ok, err
	end
	return Window
end)

wrap("UNFLOW", function(Library, script, require)
	local Config = require(script.Managers.ConfigurationManager)
	local ThemeManager = require(script.Managers.ThemeManager)
	local Notifications = require(script.Managers.NotificationManager)
	local FontManager = require(script.Managers.FontManager)
	local Typography = Library.Typography

	Library.Version = "4.1.0"
	Library.ThemeManager, Library.ConfigurationManager = ThemeManager, Config
	Library.NotificationManager, Library.FontManager = Notifications, FontManager

	local function merge(target: any, values: any)
		for k, v in values do
			target[k] = v
		end
	end

	function Library:Notify(data: any): any
		return Notifications.Notify(data)
	end
	function Library:SetNotificationConfig(config: any)
		Notifications.Configure(config)
	end
	function Library:SetTheme(theme: any)
		local colors = table.clone(theme)
		if type(colors.Radius) == "number" then
			Config.Appearance.Radius = colors.Radius
			colors.Radius = nil
		end
		merge(Config.Theme, colors)
		ThemeManager.RefreshAll()
	end
	function Library:SetAppearance(appearance: any)
		merge(Config.Appearance, appearance)
		ThemeManager.RefreshAll()
	end
	function Library:SetConfig(config: any)
		local a, n = Config.Appearance, Config.Animation
		for k, v in config do
			if k == "AnimationSpeed" then
				n.Speed = v
			elseif k == "ReducedMotion" then
				n.ReducedMotion = v
			elseif k == "RoundedCorners" then
				a.Square = not v
			else
				a[k] = v
			end
		end
		ThemeManager.RefreshAll()
	end
	function Library:SetTypography(typography: any)
		local t = table.clone(typography)
		if t.Font == "IBMPlexSansThai" then
			Config.Typography.Font, t.Font = nil, nil
		end
		merge(Config.Typography, t)
		Typography.Refresh()
		ThemeManager.RefreshAll()
	end
	function Library:SetAnimationConfig(config: any)
		for k, v in config do
			if k == "Easing" then
				merge(Config.Animation.Easing, v)
			elseif k == "EasingStyle" then
				Config.Animation.EasingStyle = v
				-- a global style replaces the per-kind defaults
				for _, name in { "Default", "Open", "Close", "Dropdown", "Hover", "Toggle", "Logo", "Notification" } do
					Config.Animation.Easing[name] = { Style = v }
				end
			else
				Config.Animation[k] = v
			end
		end
		ThemeManager.RefreshAll()
	end
	function Library:SetComponentStyle(kind: string, style: any)
		Config.Components[kind] = Config.Components[kind] or {}
		merge(Config.Components[kind], style)
		ThemeManager.RefreshAll()
	end

	function Library:RegisterTheme(name: string, theme: any)
		ThemeManager.Presets[name] = { Theme = table.clone(theme) }
	end
	function Library:RegisterPreset(name: string, preset: any)
		ThemeManager.Presets[name] = preset
	end
	function Library:ApplyTheme(name: string): boolean
		local preset = ThemeManager.Presets[name]
		if not preset then
			warn("[UNFLOW] unknown preset: " .. tostring(name))
			return false
		end
		if preset.Theme then
			Config.Preset.Theme = preset.Theme
			table.clear(Config.Theme)
		end
		if preset.Appearance then
			Config.Preset.Appearance = preset.Appearance
		end
		ThemeManager.RefreshAll()
		return true
	end
	function Library:ExportTheme(): string?
		local window = self._windows[1]
		return if window then ThemeManager.Export(window.theme) else nil
	end
	function Library:ImportTheme(json: string): (boolean, string?)
		local theme, err = ThemeManager.Import(json)
		if not theme then
			return false, err
		end
		self:SetTheme(theme)
		return true, nil
	end

	local rawDestroy = Library.Destroy
	function Library:Destroy()
		rawDestroy(self)
		Notifications.Destroy()
	end
	return Library
end)
end


local Library = import(node("UNFLOW"))
env.UNFLOW = Library

local createWindow = Library.CreateWindow
function Library:CreateWindow(options)
	local settings = if options then table.clone(options) else {}
	if not settings.Parent and type(gethui) == "function" then
		settings.Parent = gethui()
	end
	return createWindow(self, settings)
end

return Library
