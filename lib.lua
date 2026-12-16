-- UNFLOW single-file build v2 (original build + redesign patch merged; edit src/ instead)
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local env = if type(getgenv) == "function" then getgenv() else _G
if env.UNFLOW then
	pcall(function() env.UNFLOW:Destroy() end) -- re-executing replaces the old window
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

-- Options: Title, Description, Callback, Color, Height, plus either Width (pixels) or WidthScale (0..1).
function Button.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local typo = theme.Typography
	local described = options.Description ~= nil
	local height = options.Height or (if described then theme.Height.Button + 8 else theme.Height.Button)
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

factories["UNFLOW/Components/CircularControl"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

local Geometry = require(Root.Utilities.Geometry)

local DEFAULT_DIAMETER = 210
local LABEL_BAND = 48 -- vertical room around the disc for the FRONT marker

-- Value = { Left = 0..180, Right = 0..180, Area = 0..100 }
local CircularControl = Control.Extend()

local function halfStep(rotationVisibleLeft: number): Instance
	return create("UIGradient", {
		Rotation = rotationVisibleLeft,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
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

local function hexGrid(parent: Instance, diameter: number, cell: number, color: Color3)
	local layer = create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = parent })
	local width = math.sqrt(3) * cell
	local center = diameter / 2
	local row, y = 0, 0
	while y <= diameter + cell do
		local x = if row % 2 == 1 then width / 2 else 0
		while x <= diameter + width do
			if (x - center) ^ 2 + (y - center) ^ 2 <= (center + cell) ^ 2 then
				-- three edges per cell are enough to tile the whole honeycomb
				for _, angle in { 90, 150, 210 } do
					local ox, oy = Geometry.OnCircle(angle, width / 2)
					create("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(x + ox, y + oy),
						Size = UDim2.fromOffset(1, cell),
						Rotation = angle - 90,
						BackgroundColor3 = color,
						BackgroundTransparency = 0.86,
						Parent = layer,
					})
				end
			end
			x += width
		end
		y += cell * 1.5
		row += 1
	end
end

function CircularControl.new(ctx: any, parent: Instance, options: any): any
	local theme = ctx.Theme
	local diameter: number = options.Size or DEFAULT_DIAMETER
	local self = Control.new(CircularControl, ctx, parent, options, diameter + LABEL_BAND)
	local default = options.Default or {}
	self.Value = {
		Left = math.clamp(default.Left or 180, 0, 180),
		Right = math.clamp(default.Right or 0, 0, 180),
		Area = math.clamp(default.Area or 50, 0, 100),
	}
	self.Default = table.clone(self.Value)
	self.diameter = diameter
	self.minFill = options.MinFill or 0.7
	local leftColor = options.LeftColor or theme.AccentSecondary
	local rightColor = options.RightColor or theme.Warning
	local leftFill = options.LeftFill or Color3.fromRGB(36, 128, 165)
	local rightFill = options.RightFill or Color3.fromRGB(62, 66, 76)

	local stage = centered(self.Instance, diameter)

	-- glow: a few widening, fading strokes instead of an image asset
	for index = 1, 3 do
		local glow = centered(stage, diameter + index * 5)
		local stroke = Helpers.Stroke(theme.Accent, 3, 0.82 + index * 0.05)
		stroke.Parent = glow
	end

	local disc = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(diameter - 10, diameter - 10),
		BackgroundColor3 = theme.Inset,
		Parent = stage,
	}, { Helpers.Round() })

	local inner = diameter - 10
	self.wedges = {}
	for _, side in { "Left", "Right" } do
		local isLeft = side == "Left"
		local clip = create("Frame", {
			Name = side,
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromScale(if isLeft then 0 else 0.5, 0),
			Size = UDim2.fromScale(0.5, 1),
			Parent = disc,
		})
		local circle = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(if isLeft then 1 else 0, 0.5),
			BackgroundColor3 = if isLeft then leftFill else rightFill,
			Parent = clip,
		}, { Helpers.Round() })
		local gradient = halfStep(0) :: any
		gradient.Parent = circle
		self.wedges[side] = { circle = circle, gradient = gradient }
	end

	if options.ShowHexGrid ~= false then
		hexGrid(disc, inner, options.HexSize or math.max(6, math.floor(diameter / 21)), theme.Text)
	end
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = theme.Text,
		BackgroundTransparency = 0.65,
		ZIndex = 4,
		Parent = disc,
	})

	-- outer ring, one colored half per side
	for _, side in { "Left", "Right" } do
		local ring = centered(stage, diameter)
		local stroke = Helpers.Stroke(if side == "Left" then leftColor else rightColor, 1.5)
		stroke.Parent = ring
		local gradient = halfStep(if side == "Left" then 0 else 180) :: any
		gradient.Parent = stroke
	end

	centered(stage, 7, { BackgroundTransparency = 0, BackgroundColor3 = theme.Warning, ZIndex = 5 })

	self.handles = {}
	for _, side in { "Left", "Right" } do
		self.handles[side] = centered(stage, 9, {
			BackgroundTransparency = 0,
			BackgroundColor3 = if side == "Left" then leftColor else rightColor,
			ZIndex = 6,
		})
	end

	local function direction(text: string, x: number, y: number, color: Color3, width: number)
		self:Label({
			Text = text,
			FontFace = theme.Typography.Status.Font,
			TextSize = theme.Typography.Status.Size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, x, 0.5, y),
			Size = UDim2.fromOffset(width, 14),
		})
	end
	local reach = diameter / 2 + 16
	direction("FRONT", 0, -reach, theme.Text, 40)
	direction("▼", 0, -reach + 9, theme.Text, 40)
	direction("L", -reach, 0, leftColor, 16)
	direction("R", reach, 0, rightColor, 16)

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
			-- stay on the side where the drag started; snap to the nearer end if it crosses
			local signed = if side == "Left" then -angle else angle
			if signed < 0 then
				signed = if math.abs(angle) > 90 then 180 else 0
			end
			self:Set({ [side :: string] = math.floor(signed + 0.5) })
		end)
	end))

	self:_render()
	if options.Visible == false then
		self.Instance.Visible = false
	end
	return self:Ready()
end

function CircularControl:_render()
	local value = self.Value
	local fill = (self.diameter - 10) * (self.minFill + (1 - self.minFill) * value.Area / 100)
	for _, side in { "Left", "Right" } do
		local wedge = self.wedges[side]
		wedge.circle.Size = UDim2.fromOffset(fill, fill)
		wedge.circle.Visible = value[side] > 0
		wedge.gradient.Rotation = Geometry.WedgeRotation(side :: any, value[side])
		local signed = if side == "Left" then -value[side] else value[side]
		local x, y = Geometry.OnCircle(signed, self.diameter / 2)
		self.handles[side].Position = UDim2.new(0.5, x, 0.5, y)
	end
end

function CircularControl:Get(): { [string]: number }
	return table.clone(self.Value)
end

-- Accepts a partial table, e.g. control:Set({ Left = 90 })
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

factories["UNFLOW/Components/Dropdown"] = function(script, require)
local Root = script.Parent.Parent
local Control = require(Root.Core.Control)
local Helpers = require(Root.Utilities.Helpers)
local create = Helpers.Create

-- Expands inline, so it is never clipped by the scrolling column.
local Dropdown = Control.Extend()
local ITEM = 24
local LIST_GAP = 4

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
	self.Instance.ClipsDescendants = true

	self:Label({ Text = options.Title or "", TextColor3 = theme.SubText, Size = UDim2.new(0.45, 0, 0, rowHeight) })
	local head = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.55, 0, 0, rowHeight),
		BackgroundColor3 = theme.SurfaceSecondary,
		FontFace = typo.Component.Font,
		TextSize = typo.Component.Size,
		TextColor3 = theme.Text,
		Parent = self.Instance,
	}, { Helpers.Corner(theme.Radius.Small), Helpers.Stroke(theme.Border) })
	create("TextLabel", {
		Name = "Chevron",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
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

	for index, choice in self.choices do
		local item = create("TextButton", {
			Position = UDim2.new(0.45, 0, 0, rowHeight + LIST_GAP + (index - 1) * ITEM),
			Size = UDim2.new(0.55, 0, 0, ITEM - 2),
			BackgroundColor3 = theme.Inset,
			FontFace = typo.Description.Font,
			TextSize = typo.Description.Size,
			TextColor3 = theme.SubText,
			Text = choice,
			Parent = self.Instance,
		}, { Helpers.Corner(theme.Radius.Small) })
		self.items[choice] = item
		self:Track(item)
		ctx.Animation:Interactive(self.maid, item, function()
			return theme.Inset
		end, function()
			return theme.Hover
		end)
		self.maid:Give(item.Activated:Connect(function()
			if not self.Disabled then
				self:Set(choice)
				self:SetOpen(false)
			end
		end))
	end
	head.Text = tostring(self.Value or "-")
	self:_markSelected()
	return self:Ready()
end

function Dropdown:_markSelected()
	for choice, item in self.items do
		item.TextColor3 = if choice == self.Value then self.theme.Text else self.theme.SubText
	end
end

function Dropdown:SetOpen(open: boolean)
	self.Open = open
	local height = if open
		then self.theme.Height.Control + LIST_GAP + #self.choices * ITEM
		else self.theme.Height.Control
	self.ctx.Animation:Play(self.Instance, { Size = UDim2.new(self.Instance.Size.X.Scale, self.Instance.Size.X.Offset, 0, height) })
end

function Dropdown:Get(): string?
	return self.Value
end

function Dropdown:Set(value: string, silent: boolean?)
	if value == self.Value or not table.find(self.choices, value) then
		return
	end
	self.Value = value
	self.head.Text = value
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

-- Value is an EnumItem (KeyCode or mouse UserInputType) or nil.
-- Options: Callback(key) on rebind, OnPress(), OnRelease() while the bound key is used.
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
		Text = Formatter.Key(self.Value),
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
	self.chip.Text = if self.Recording then "..." else Formatter.Key(self.Value)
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
	local self = Control.new(Label, ctx, parent, options, 18)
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
	local self = Control.new(Paragraph, ctx, parent, options, 0)
	self.Instance.AutomaticSize = Enum.AutomaticSize.Y
	self.text = self:Label({
		Text = options.Text or "",
		TextColor3 = theme.SubText,
		TextSize = theme.TextSize.Small,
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

local ROW = 16 -- title row height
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

	-- tall invisible hit area so touch users do not have to hit a 3px line
	local hit = create("TextButton", {
		Name = "Hit",
		Text = "",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, ROW),
		Size = UDim2.new(1, 0, 1, -ROW),
		Parent = self.Instance,
	})
	-- the track is inset by half a thumb on each side, so the thumb never leaves the hit area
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
	local self = Control.new(Toggle, ctx, parent, options, if described then 36 else theme.Height.Toggle)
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
	self.ctx.Animation:Play(self.track, { BackgroundColor3 = if on then self.accent else theme.SurfaceSecondary }, duration)
	self.ctx.Animation:Play(self.knob, {
		Position = if on then UDim2.new(1, -self.knobSize - KNOB_INSET, 0.5, 0) else UDim2.new(0, KNOB_INSET, 0.5, 0),
		BackgroundColor3 = if on then theme.Knob else theme.SubText,
	}, duration)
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

function Animation.new(theme: any)
	return setmetatable({
		_theme = theme,
		_active = setmetatable({}, { __mode = "k" }) :: any,
		Enabled = true,
	}, Animation)
end

-- Cancels only the tweens that touch the same properties, and skips no-op tweens.
function Animation:Play(instance: any, goal: { [string]: any }, duration: number?)
	local active = self._active[instance]
	if not active then
		active = {}
		self._active[instance] = active
	end

	local needed = false
	for property, value in goal do
		local running = active[property]
		if running then
			running.tween:Cancel()
			active[property] = nil
			needed = true
		elseif instance[property] ~= value then
			needed = true
		end
	end
	if not needed then
		return
	end

	local seconds = duration or self._theme.Duration.Normal
	if not self.Enabled or seconds <= 0 then
		for property, value in goal do
			instance[property] = value
		end
		return
	end

	local tween = TweenService:Create(
		instance,
		TweenInfo.new(seconds, self._theme.EasingStyle, self._theme.EasingDirection),
		goal
	)
	local record = { tween = tween }
	for property in goal do
		active[property] = record
	end
	tween.Completed:Once(function()
		for property in goal do
			if active[property] == record then
				active[property] = nil
			end
		end
		tween:Destroy()
	end)
	tween:Play()
end

-- Sets values immediately, cancelling any tween that would overwrite them.
function Animation:Set(instance: any, goal: { [string]: any })
	self:Play(instance, goal, 0)
end

-- Hover color plus optional press shrink for any GuiButton.
function Animation:Interactive(maid: any, button: any, idle: () -> Color3, hover: () -> Color3, press: boolean?)
	local scale: any = nil
	if press then
		scale = Instance.new("UIScale")
		scale.Parent = button
	end
	local function release()
		if scale then
			self:Play(scale, { Scale = 1 }, self._theme.Duration.Fast)
		end
	end
	maid:Give(button.MouseEnter:Connect(function()
		if button.Active then
			self:Play(button, { BackgroundColor3 = hover() }, self._theme.Duration.Fast)
		end
	end))
	maid:Give(button.MouseLeave:Connect(function()
		self:Play(button, { BackgroundColor3 = idle() }, self._theme.Duration.Fast)
		release()
	end))
	maid:Give(button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if scale and button.Active and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			self:Play(scale, { Scale = self._theme.PressScale }, self._theme.Duration.Fast)
		end
	end))
	maid:Give(button.InputEnded:Connect(release))
end

return Animation
end

factories["UNFLOW/Core/Container"] = function(script, require)
-- Component factory methods shared by columns, sections and rows.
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

-- Side-by-side layout. options = { Weights = { 2, 1 }, Gap = 8 }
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
-- Base class shared by every component.
local Root = script.Parent.Parent
local Maid = require(Root.Utilities.Maid)
local Signal = require(Root.Utilities.Signal)
local Helpers = require(Root.Utilities.Helpers)

local Control = {}
Control.__index = Control

-- ctx = { Theme, Animation, Input, State, Scale: () -> number }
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

-- Drag that also stops the surrounding column from scrolling under a finger.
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

-- Finishes construction: registers stateful controls and applies Disabled.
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
		-- translucent cover: dims the control and blocks its input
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
-- One set of UserInputService connections shared by every control.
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

-- Only one key recording can be active; starting another cancels the previous one.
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

-- bind = { key: () -> EnumItem?, pressed: () -> (), released: (() -> ())? }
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
	for bind in self._binds do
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
			-- left click always cancels; it is needed to operate the UI
			self:CancelCapture()
			self.Swallowing = true
		elseif key ~= Enum.KeyCode.Unknown then
			self._capture = nil
			self.Swallowing = MOUSE_BUTTONS[key :: any] == true
			capture.done(key)
		end
		return
	end
	if not key or processed or UserInputService:GetFocusedTextBox() then
		return
	end
	for bind in self._binds do
		if bind.key() == key and not bind.down then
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
	for bind in self._binds do
		if bind.down and bind.downKey == key then
			self:_release(bind)
		end
	end
	if self.Swallowing and MOUSE_BUTTONS[input.UserInputType] then
		-- the click that ended a recording must not immediately start a new one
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

local TITLE_HEIGHT = 18
local DESCRIPTION_HEIGHT = 13

-- options: Title, Description, Collapsible, DefaultExpanded, Status (Color3),
-- Toggle = { Default, Callback, Flag }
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

	-- Fill = true: the card is at least as tall as its column (Size acts as the minimum while
	-- AutomaticSize is on). Meant for the only card in a column, so both panels end level.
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
		config.Size = config.Size or Vector2.new(30, 16)
		local toggle = Toggle.new(ctx, header, config)
		toggle.Instance.AnchorPoint = Vector2.new(1, 0)
		toggle.Instance.Position = UDim2.fromScale(1, 0)
		toggle.Instance.Size = UDim2.fromOffset(34, TITLE_HEIGHT)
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
-- Registry of value controls, for reset-all and reading values by flag.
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

-- options.Column = "Left" | "Right"; options.Half = true pairs two cards on one row.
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

local MARGIN = 8 -- minimum gap between the window and the screen edge when it is scaled to fit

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
		Scale = function()
			return self._scale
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
	self.root = create("Frame", {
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
	self:_buildReopen()
	if options.Resizable then
		self:_buildResizeGrip()
	end

	self:_layout()
	self.maid:Give(self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:_layout()
	end))

	self.ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	self.maid:Give(self.input:Bind({
		key = function()
			return self.ToggleKey
		end,
		pressed = function()
			self:SetVisible(not self.Visible)
		end,
	}))

	self.uiScale.Scale = self._scale * 0.96
	self.animation:Play(self.uiScale, { Scale = self._scale }, theme.Duration.Slow)
	return self
end

-- Recomputes fit scale and keeps the window on screen. The first time the screen
-- has a real size, the window is centered; after that it stays where the user put it.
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

-- Icon-only buttons are 26x26. With a label the button sizes itself to icon + text.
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
	-- squares off the header's bottom corners and draws its divider; hidden while minimized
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

	-- navigation sits in the middle of the header; it stays hidden until there are two visible tabs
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
	self:_headerButton(Icons.Minimize(theme.SubText), 3, function()
		self:SetMinimized(not self.Minimized)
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
	-- squares off the footer's top corners and draws its divider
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

-- Touch users have no toggle key, so closing leaves a small button to reopen.
function Window:_buildReopen()
	local theme = self.theme
	self.reopen = create("TextButton", {
		Text = "",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = theme.Surface,
		Visible = false,
		Parent = self.gui,
	}, {
		Helpers.Corner(theme.Radius.Medium),
		Helpers.Stroke(theme.Border),
		Icons.Logo(theme.Accent, theme.AccentSecondary),
	})
	self.maid:Give(self.reopen.Activated:Connect(function()
		self:SetVisible(true)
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
		-- left edge stays put while the right edge follows the pointer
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
	self.Visible = visible
	self.input:CancelCapture()
	self.input:EndDrag()
	local duration = self.theme.Duration.Normal
	if visible then
		self.reopen.Visible = false
		self.root.Visible = true
		self.animation:Set(self.uiScale, { Scale = self._scale * 0.96 })
		self.animation:Play(self.uiScale, { Scale = self._scale }, duration)
	else
		self.animation:Play(self.uiScale, { Scale = self._scale * 0.92 }, duration)
		task.delay(duration, function()
			if not self.Visible and not self.Destroyed then
				self.root.Visible = false
				self.reopen.Visible = true
			end
		end)
		self.Closed:Fire()
	end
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
	-- input first, so held binds get their release callback while controls still exist
	self.input:EndDrag()
	self.input:ReleaseAll()
	for _, tab in self._tabs do
		tab:Destroy()
	end
	table.clear(self._tabs)
	self.maid:Destroy()
	self.Closed:Destroy()
	self.SettingsPressed:Destroy()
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
		return "NONE"
	end
	return SHORT_NAMES[key.Name] or string.upper(key.Name)
end

return Formatter
end

factories["UNFLOW/Utilities/Geometry"] = function(script, require)
-- Pure math (screen space: +x right, +y down; angles in degrees). No Instances.
local Geometry = {}

function Geometry.Snap(value: number, min: number, max: number, step: number): number
	if value ~= value then
		return min
	end
	value = math.clamp(value, min, max)
	if step > 0 and value < max then
		value = min + math.floor((value - min) / step + 0.5) * step
		-- strip float drift such as 0.30000000000000004
		value = math.floor(value * 1e6 + 0.5) / 1e6
	end
	return math.clamp(value, min, max)
end

-- 0 is straight up, positive clockwise, range (-180, 180].
function Geometry.AngleFromTop(dx: number, dy: number): number
	return math.deg(math.atan2(dx, -dy))
end

-- UIGradient.Rotation that reveals a wedge of `angle` degrees from the top,
-- for a gradient that is opaque on its first half and clipped to one side.
function Geometry.WedgeRotation(side: "Left" | "Right", angle: number): number
	if side == "Right" then
		return angle
	end
	return 180 - angle
end

-- Point on a circle, as offsets from its center.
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

-- Clamps a top-center anchored rectangle so it stays on screen.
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

-- Developer callbacks are isolated so an error in one never breaks the control.
function Helpers.Call(callback: any, ...: any)
	if callback then
		task.spawn(callback, ...)
	end
end

return Helpers
end

factories["UNFLOW/Utilities/Icons"] = function(script, require)
-- Icons drawn from primitives, so no uploaded image assets are needed.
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
	-- a transparent slice in the stroke makes the gap of the circular arrow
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

-- Application mark: two crossed strokes with a center diamond.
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

-- Recolors every part of an icon (used for hover states).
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
-- Owns connections, instances, threads, functions and nested maids.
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
-- Pure Luau signal. Each listener runs on its own thread so one error cannot stop the rest.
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
-- UNFLOW: client-side UI library. require() this from a LocalScript.
local Window = require(script.Core.Window)

local Library = { Version = "1.0.0", _windows = {} :: { any } }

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

-- UNFLOW redesign v2 patch.
-- INSERT this whole block into the single-file build directly ABOVE the line:
--     local Library = import(node("UNFLOW"))
-- Factories are only executed on import(), so later assignments to the same path override the originals.
-- Nothing here removes a public method; wrappers delegate to the original implementation.

local function wrap(path: string, patch: (any, any, any) -> any)
	local base = factories[path]
	assert(base, "UNFLOW patch: base factory missing: " .. path)
	factories[path] = function(script, require)
		return patch(base(script, require), script, require)
	end
end

------------------------------------------------------------------------------------------
-- Core/Theme (full replacement; legacy token names preserved)
------------------------------------------------------------------------------------------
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
			Footer = rgb(17, 18, 21), -- not in the spec palette; chosen between Header and Input
			Surface = rgb(25, 26, 30), -- Panel
			SurfaceSecondary = rgb(30, 31, 35), -- PanelSecondary / Button
			Inset = rgb(17, 18, 21), -- Input
			Border = rgb(46, 48, 53),
			BorderHover = rgb(68, 71, 78), -- not in the spec palette
			Hover = rgb(39, 41, 46), -- ButtonHover
			Text = rgb(240, 241, 244),
			SubText = rgb(160, 163, 170),
			Muted = rgb(112, 116, 124),
			Accent = rgb(55, 155, 220),
			AccentHover = rgb(75, 175, 235),
			AccentSecondary = rgb(55, 195, 200), -- AccentCyan
			Success = rgb(65, 190, 145),
			Warning = rgb(225, 175, 75),
			Danger = rgb(225, 80, 100),
			Knob = rgb(240, 243, 247),

			Spacing = {
				XS = 4, SM = 8, MD = 10, LG = 12, XL = 16,
				Tight = 4, Small = 6, Medium = 10, Large = 12, -- legacy names
			},
			-- Small = ButtonRadius, Medium = PanelRadius
			Radius = { Small = 6, Medium = 8, Large = 10 },

			-- Thai text gets its weight bumped one step in Utilities/Typography (Regular->Medium, Medium->SemiBold)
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
				ContentWidth = 480, -- used by Tab option ContentWidth = true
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

------------------------------------------------------------------------------------------
-- Utilities/Typography (new): Thai-aware font weights
------------------------------------------------------------------------------------------
factories["UNFLOW/Utilities/Typography"] = function(script, require)
	local Typography = {}
	-- ThaiFontFile: workspace path of a Thai .ttf you supply (UNKNOWN by default; see notes).
	Typography.Config = { ThaiFontFile = nil :: string? }

	local env = if type(getgenv) == "function" then getgenv() else _G
	local function global(name: string): any
		local value = env[name]
		if type(value) == "function" then
			return value
		end
		return nil
	end

	local resolved: string? = nil
	local attempted = false

	function Typography.Configure(config: { [string]: any })
		for key, value in config do
			Typography.Config[key] = value
		end
		resolved, attempted = nil, false
	end

	-- U+0E00..U+0E7F is E0 B8 80 .. E0 B9 BF in UTF-8.
	function Typography.HasThai(text: string): boolean
		return string.find(text, "\224[\184\185]") ~= nil
	end

	-- Builds a Roblox font-family JSON from the supplied TTF. Unverified in-game.
	local function customFamily(): string?
		if attempted then
			return resolved
		end
		attempted = true
		local file = Typography.Config.ThaiFontFile
		if not file then
			return nil
		end
		local isfile, writefile = global("isfile"), global("writefile")
		local getAsset = global("getcustomasset") or global("getsynasset")
		if not (isfile and writefile and getAsset) then
			warn("[UNFLOW] ThaiFontFile set, but isfile/writefile/getcustomasset is unavailable; using default font")
			return nil
		end
		if not isfile(file) then
			warn("[UNFLOW] ThaiFontFile not found in workspace: " .. file)
			return nil
		end
		local okFont, fontAsset = pcall(getAsset, file)
		if not okFont or type(fontAsset) ~= "string" then
			warn("[UNFLOW] getcustomasset failed for ThaiFontFile; using default font")
			return nil
		end
		local faces = {}
		for _, face in { { "Regular", 400 }, { "Medium", 500 }, { "SemiBold", 600 }, { "Bold", 700 } } do
			table.insert(faces, { name = face[1], weight = face[2], style = "normal", assetId = fontAsset })
		end
		local json = game:GetService("HttpService"):JSONEncode({ name = "UNFLOWThai", faces = faces })
		local familyPath = file .. ".family.json"
		if not pcall(writefile, familyPath, json) then
			warn("[UNFLOW] could not write font family json; using default font")
			return nil
		end
		local okFamily, familyAsset = pcall(getAsset, familyPath)
		if not okFamily or type(familyAsset) ~= "string" then
			warn("[UNFLOW] getcustomasset failed for font family json; using default font")
			return nil
		end
		resolved = familyAsset
		return resolved
	end

	local function bumpWeight(weight: Enum.FontWeight): Enum.FontWeight
		if weight == Enum.FontWeight.Regular or weight == Enum.FontWeight.Light or weight == Enum.FontWeight.ExtraLight or weight == Enum.FontWeight.Thin then
			return Enum.FontWeight.Medium
		elseif weight == Enum.FontWeight.Medium then
			return Enum.FontWeight.SemiBold
		elseif weight == Enum.FontWeight.SemiBold then
			return Enum.FontWeight.Bold
		end
		return weight
	end

	function Typography.ThaiFace(base: Font): Font
		local family = customFamily() or base.Family
		return Font.new(family, bumpWeight(base.Weight), base.Style)
	end

	local bases = setmetatable({}, { __mode = "k" }) :: any
	local isThai = setmetatable({}, { __mode = "k" }) :: any

	-- Called for every TextLabel/TextButton/TextBox. The face set at creation is the English face;
	-- whenever Text flips between Thai and non-Thai the face switches. A FontFace assigned after creation is not tracked.
	function Typography.Bind(label: any)
		bases[label] = label.FontFace
		isThai[label] = false
		local function refresh()
			local thai = Typography.HasThai(label.Text)
			if isThai[label] == thai then
				return
			end
			isThai[label] = thai
			label.FontFace = if thai then Typography.ThaiFace(bases[label]) else bases[label]
		end
		label:GetPropertyChangedSignal("Text"):Connect(refresh)
		refresh()
	end

	return Typography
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

------------------------------------------------------------------------------------------
-- Managers/LogoManager (new): download once, cache in the executor workspace, reuse
------------------------------------------------------------------------------------------
factories["UNFLOW/Managers/LogoManager"] = function(script, require)
	local LogoManager = {}

	-- Exactly as supplied. Its ex= parameter is an expiry timestamp (see DecodeExpiry).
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

	-- Pure helpers ------------------------------------------------------------------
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

	-- Executor access ---------------------------------------------------------------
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

	-- Returns (asset, nil) or (nil, reason). Never substitutes another image.
	function LogoManager.Load(config: any?): (string?, string?)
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

		-- Roblox cannot display WebP, so ask the proxy for PNG first, then fall back to the URL as given.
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

	-- Forget the cached file (used if you know it is bad).
	function LogoManager.Invalidate(config: any?)
		local _, path = paths(config)
		local delfile, writefile = global("delfile"), global("writefile")
		if delfile then
			pcall(delfile, path)
		elseif writefile then
			pcall(writefile, path, "")
		end
	end

	return LogoManager
end

------------------------------------------------------------------------------------------
-- Compact components (wrappers; APIs unchanged)
------------------------------------------------------------------------------------------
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

------------------------------------------------------------------------------------------
-- Tab: ContentWidth (number or true) = single left-aligned compact column (Config-style pages)
------------------------------------------------------------------------------------------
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

------------------------------------------------------------------------------------------
-- Window: cached logo in the header, tighter tab padding
-- Options: Logo = false (keep old mark), LogoUrl, LogoSize (Vector2, default 76x26)
------------------------------------------------------------------------------------------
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
		title.Visible = false -- the image carries the wordmark; text returns only if the image fails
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

		-- deferred so Window.new has finished building the footer before any result is reported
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

------------------------------------------------------------------------------------------
-- Root: expose helpers (UNFLOW.Typography.Configure{...}, UNFLOW.LogoManager)
------------------------------------------------------------------------------------------
wrap("UNFLOW", function(Library, script, require)
	Library.Typography = require(script.Utilities.Typography)
	Library.LogoManager = require(script.Managers.LogoManager)
	return Library
end)

local Library = import(node("UNFLOW"))
env.UNFLOW = Library

-- use the executor's UI container when it offers one, otherwise PlayerGui
local createWindow = Library.CreateWindow
function Library:CreateWindow(options)
	local settings = if options then table.clone(options) else {}
	if not settings.Parent and type(gethui) == "function" then
		settings.Parent = gethui()
	end
	return createWindow(self, settings)
end

return Library
