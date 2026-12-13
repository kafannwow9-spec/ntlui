--[[
	╔══════════════════════════════════════════════╗
	║   NTL UI Library  v1.0.0                     ║
	║   © NTL — All Rights Reserved                ║
	║   Interface library for Roblox (Luau)        ║
	╚══════════════════════════════════════════════╝

	الاستخدام:
		local NTL = loadstring(game:HttpGet("RAW_URL"))()   -- أو require(ModuleScript)
		local Win = NTL:CreateWindow({ Name = "My Hub" })

	لا تزيل سطور الحقوق (NTL) من هذا الملف.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local NTL = {
	Version = "1.0.0",
	Author = "NTL",
	Credits = "NTL UI Library © NTL",
	Flags = {},
	Windows = {},
	Logs = {},
	Themes = {},
}

------------------------------------------------------------------------
-- Themes
------------------------------------------------------------------------
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

NTL.Themes.Dark = {
	Background = C(20, 20, 26), Topbar = C(26, 26, 34), Sidebar = C(24, 24, 31),
	Element = C(32, 32, 42), ElementHover = C(42, 42, 55), Accent = C(108, 99, 255),
	Text = C(240, 240, 245), SubText = C(150, 150, 168), Stroke = C(52, 52, 68),
	Success = C(70, 200, 120), Warning = C(240, 180, 60), Error = C(235, 80, 80),
}

function NTL:RegisterTheme(name, tbl)
	local base = table.clone(self.Themes.Dark)
	for k, v in pairs(tbl) do base[k] = v end
	self.Themes[name] = base
end

NTL:RegisterTheme("Light", {
	Background = C(238, 238, 244), Topbar = C(250, 250, 253), Sidebar = C(245, 245, 249),
	Element = C(255, 255, 255), ElementHover = C(232, 232, 242), Accent = C(88, 80, 236),
	Text = C(30, 30, 40), SubText = C(105, 105, 122), Stroke = C(214, 214, 226),
})
NTL:RegisterTheme("Midnight", {
	Background = C(0, 0, 0), Topbar = C(10, 10, 12), Sidebar = C(6, 6, 8),
	Element = C(16, 16, 20), ElementHover = C(26, 26, 32), Accent = C(255, 255, 255),
	Stroke = C(38, 38, 46),
})
NTL:RegisterTheme("Ocean", {
	Background = C(11, 22, 34), Topbar = C(15, 29, 44), Sidebar = C(13, 25, 39),
	Element = C(20, 38, 58), ElementHover = C(28, 50, 74), Accent = C(0, 168, 232),
	Stroke = C(36, 64, 92),
})
NTL:RegisterTheme("Rose", {
	Background = C(28, 18, 24), Topbar = C(36, 22, 30), Sidebar = C(32, 20, 27),
	Element = C(46, 29, 39), ElementHover = C(60, 38, 51), Accent = C(255, 92, 150),
	Stroke = C(76, 48, 64),
})
NTL:RegisterTheme("Emerald", {
	Background = C(14, 24, 20), Topbar = C(18, 31, 26), Sidebar = C(16, 28, 23),
	Element = C(24, 42, 35), ElementHover = C(32, 56, 46), Accent = C(46, 204, 133),
	Stroke = C(40, 70, 58),
})

------------------------------------------------------------------------
-- Utilities
------------------------------------------------------------------------
local function Tween(o, t, p, style)
	if not o or not o.Parent then return end
	if t <= 0 then
		for k, v in pairs(p) do o[k] = v end
		return
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), p)
	tw:Play()
	return tw
end

local function New(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end

local function Corner(r) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function Pad(l, t, r, b)
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t),
	})
end

local function ParseKey(k)
	if typeof(k) == "EnumItem" then return k end
	if type(k) == "string" then
		local ok, r = pcall(function() return Enum.KeyCode[k] end)
		if ok then return r end
	end
end

local function Escape(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local Signal = {}
Signal.__index = Signal
function Signal.new() return setmetatable({ _h = {} }, Signal) end
function Signal:Connect(f)
	local h = { f = f }
	table.insert(self._h, h)
	return { Disconnect = function() local i = table.find(self._h, h) if i then table.remove(self._h, i) end end }
end
function Signal:Fire(...)
	for _, h in ipairs(table.clone(self._h)) do task.spawn(h.f, ...) end
end

NTL.Signal = Signal

local hasFS = typeof(writefile) == "function" and typeof(readfile) == "function"
	and typeof(isfile) == "function" and typeof(makefolder) == "function" and typeof(isfolder) == "function"

------------------------------------------------------------------------
-- Logging (developer feature)
------------------------------------------------------------------------
function NTL:Log(level, ...)
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
	local entry = { Time = os.date("%H:%M:%S"), Level = level, Message = table.concat(parts, " ") }
	table.insert(self.Logs, entry)
	if #self.Logs > 500 then table.remove(self.Logs, 1) end
	for _, w in ipairs(self.Windows) do
		if w._onLog then w._onLog(entry) end
	end
	return entry
end

------------------------------------------------------------------------
-- Element base class
------------------------------------------------------------------------
local ElementMT = {}
ElementMT.__index = function(t, k)
	if k == "CurrentValue" or k == "CurrentOption" then return rawget(t, "Value") end -- Rayfield-style alias
	return ElementMT[k]
end
function ElementMT:SetVisible(b) self._hidden = not b; self.Frame.Visible = b end
function ElementMT:SetName(n) self.Name = n; if self.Title then self.Title.Text = n end end
function ElementMT:Get() return self.Value end
function ElementMT:Lock(b)
	b = b ~= false
	self.Locked = b
	if self._lock then self._lock.Visible = b end
end
function ElementMT:Destroy()
	local tab, win = self.Tab, self.Window
	local i = table.find(tab.Elements, self); if i then table.remove(tab.Elements, i) end
	local j = table.find(win.Elements, self); if j then table.remove(win.Elements, j) end
	if self.Flag then win.Flags[self.Flag] = nil; NTL.Flags[self.Flag] = nil end
	self.Frame:Destroy()
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
function NTL:CreateWindow(cfg)
	cfg = cfg or {}
	local W = {
		Flags = {}, Tabs = {}, Elements = {}, Connections = {},
		_themed = {}, _refresh = {}, Debug = cfg.Debug or false, Visible = true,
		OnClose = Signal.new(), OnToggle = Signal.new(), OnThemeChanged = Signal.new(),
	}

	-- theme
	local themeName = "Dark"
	if type(cfg.Theme) == "string" and NTL.Themes[cfg.Theme] then
		themeName = cfg.Theme
	elseif type(cfg.Theme) == "table" then
		NTL:RegisterTheme("Custom", cfg.Theme)
		themeName = "Custom"
	end
	W.ThemeName = themeName
	local T = table.clone(NTL.Themes[themeName])
	W.Theme = T

	local function Conn(c) table.insert(W.Connections, c); return c end
	local function Bind(obj, prop, key)
		obj[prop] = T[key]
		table.insert(W._themed, { obj, prop, key })
		return obj
	end

	-- ScreenGui
	local Gui = New("ScreenGui", {
		Name = "NTL_" .. HttpService:GenerateGUID(false):sub(1, 6),
		ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 1000, IgnoreGuiInset = true,
	})
	local parented = false
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then parented = pcall(function() Gui.Parent = h end) and Gui.Parent ~= nil end
	end
	if not parented and not RunService:IsStudio() then
		parented = pcall(function() Gui.Parent = game:GetService("CoreGui") end) and Gui.Parent ~= nil
	end
	if not parented then Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
	W.Gui = Gui

	-- Main frame
	local size = cfg.Size or UDim2.fromOffset(580, 400)
	local Main = New("Frame", {
		Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = size, BorderSizePixel = 0, ClipsDescendants = true, Parent = Gui,
	}, { Corner(10) })
	Bind(Main, "BackgroundColor3", "Background")
	Bind(New("UIStroke", { Thickness = 1, Parent = Main }), "Color", "Stroke")

	local autoScale = 1
	local cam = workspace.CurrentCamera
	if cam and size.X.Offset > 0 and size.Y.Offset > 0 then
		local vp = cam.ViewportSize
		autoScale = math.min(1, (vp.X - 20) / size.X.Offset, (vp.Y - 20) / size.Y.Offset)
	end
	local UIScale = New("UIScale", { Scale = cfg.Scale or autoScale, Parent = Main })

	-- Topbar
	local Top = New("Frame", { Size = UDim2.new(1, 0, 0, 42), BorderSizePixel = 0, Parent = Main })
	Bind(Top, "BackgroundColor3", "Topbar")
	local titleText = Escape(cfg.Name or "NTL UI")
	if cfg.Subtitle then
		titleText = titleText .. '  <font size="11" color="rgb(150,150,168)">' .. Escape(cfg.Subtitle) .. "</font>"
	end
	Bind(New("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -110, 1, 0),
		Text = titleText, RichText = true, Font = Enum.Font.GothamBold, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = Top,
	}), "TextColor3", "Text")

	local function TopBtn(text, xo)
		local b = New("TextButton", {
			Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -xo, 0.5, -15),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 18,
			AutoButtonColor = false, Parent = Top,
		}, { Corner(6) })
		Bind(b, "TextColor3", "SubText")
		Bind(b, "BackgroundColor3", "ElementHover")
		b.MouseEnter:Connect(function() Tween(b, 0.12, { BackgroundTransparency = 0 }) end)
		b.MouseLeave:Connect(function() Tween(b, 0.12, { BackgroundTransparency = 1 }) end)
		return b
	end
	local CloseBtn = TopBtn("×", 38)
	local MinBtn = TopBtn("–", 72)

	-- dragging (position stored as scale so UIScale doesn't matter)
	do
		local dragging, startPos, origin
		Conn(Top.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, startPos, origin = true, i.Position, Main.Position
			end
		end))
		Conn(UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - startPos
				local vp = Gui.AbsoluteSize
				Main.Position = UDim2.new(origin.X.Scale + d.X / vp.X, origin.X.Offset, origin.Y.Scale + d.Y / vp.Y, origin.Y.Offset)
			end
		end))
		Conn(UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end))
	end

	-- Body
	local Body = New("Frame", {
		Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42),
		BackgroundTransparency = 1, Parent = Main,
	})
	local Side = New("Frame", { Size = UDim2.new(0, 150, 1, 0), BorderSizePixel = 0, Parent = Body })
	Bind(Side, "BackgroundColor3", "Sidebar")

	local Search = New("TextBox", {
		Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 28), BorderSizePixel = 0,
		Text = "", PlaceholderText = "🔍 Search...", ClearTextOnFocus = false,
		Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = Side,
	}, { Corner(6), Pad(8, 0) })
	Bind(Search, "BackgroundColor3", "Element")
	Bind(Search, "TextColor3", "Text")
	Bind(Search, "PlaceholderColor3", "SubText")

	local TabList = New("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -70), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = Side,
	}, { New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }), Pad(8, 2) })

	Bind(New("TextLabel", {
		Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
		Text = "NTL UI  •  v" .. NTL.Version, Font = Enum.Font.Gotham, TextSize = 10, Parent = Side,
	}), "TextColor3", "SubText")

	local Pages = New("Frame", {
		Position = UDim2.fromOffset(150, 0), Size = UDim2.new(1, -150, 1, 0),
		BackgroundTransparency = 1, Parent = Body,
	})

	-- Tooltip
	local Tip = New("TextLabel", {
		Visible = false, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), BorderSizePixel = 0,
		Font = Enum.Font.Gotham, TextSize = 12, ZIndex = 100, Parent = Gui,
	}, { Corner(5), Pad(8, 5) })
	Bind(Tip, "BackgroundColor3", "Topbar")
	Bind(Tip, "TextColor3", "Text")
	local function AttachTip(frame, text)
		Conn(frame.MouseEnter:Connect(function() Tip.Text = text; Tip.Visible = true end))
		Conn(frame.MouseLeave:Connect(function() Tip.Visible = false end))
		Conn(frame.MouseMoved:Connect(function(x, y) Tip.Position = UDim2.fromOffset(x + 14, y + 14) end))
	end

	-- Notifications
	local NotifHolder = New("Frame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.new(0, 290, 1, -20),
		BackgroundTransparency = 1, Parent = Gui,
	}, { New("UIListLayout", {
		Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
	}) })

	function W:Notify(n)
		if type(n) == "string" then n = { Content = n } end
		local typ = n.Type or "Info"
		local colKey = ({ Info = "Accent", Success = "Success", Warning = "Warning", Error = "Error" })[typ] or "Accent"
		local col = T[colKey]
		local dur = n.Duration or 4
		local card = New("CanvasGroup", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
			BackgroundColor3 = T.Topbar, GroupTransparency = 1, Parent = NotifHolder,
		}, {
			Corner(8),
			New("UIStroke", { Color = col, Thickness = 1, Transparency = 0.5 }),
			New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local inner = New("Frame", {
			LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Parent = card,
		}, { Pad(12, 9), New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })
		New("TextLabel", {
			LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
			Text = n.Title or typ, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = col,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = inner,
		})
		New("TextLabel", {
			LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Text = n.Content or "", Font = Enum.Font.Gotham, TextSize = 12,
			TextColor3 = T.Text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = inner,
		})
		local bar = New("Frame", {
			LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = card,
		})
		local closed = false
		local function close()
			if closed then return end
			closed = true
			Tween(card, 0.25, { GroupTransparency = 1 })
			task.delay(0.3, function() card:Destroy() end)
		end
		local click = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = card })
		click.MouseButton1Click:Connect(close)
		Tween(card, 0.25, { GroupTransparency = 0 })
		Tween(bar, dur, { Size = UDim2.new(0, 0, 0, 3) }, Enum.EasingStyle.Linear)
		task.delay(dur, close)
		NTL:Log(typ == "Error" and "error" or typ == "Warning" and "warn" or "info", "[Notify]", n.Title or "", n.Content or "")
		return { Close = close }
	end

	----------------------------------------------------------------
	-- Event helpers
	----------------------------------------------------------------
	local cs = cfg.ConfigurationSaving or {}

	local function Run(el, ...)
		if el.Callback then
			local ok, err = pcall(el.Callback, ...)
			if not ok then
				NTL:Log("error", "[" .. tostring(el.Name) .. "]", err)
				warn("[NTL] Callback error in '" .. tostring(el.Name) .. "': " .. tostring(err))
			end
		end
	end
	local function Notify(el, ...)
		el.Changed:Fire(...)
		if W.Debug then NTL:Log("debug", "[" .. tostring(el.Name) .. "] ->", ...) end
		W:_queueSave()
	end
	local function Fire(el, ...) Run(el, ...); Notify(el, ...) end

	function W:_queueSave()
		if not cs.Enabled or W._saving then return end
		W._saving = true
		task.delay(0.6, function() W._saving = false; W:SaveConfiguration() end)
	end

	----------------------------------------------------------------
	-- Element construction helpers
	----------------------------------------------------------------
	local function NewEl(tab, o, kind, frame, title)
		return setmetatable({
			Name = o.Name or kind, Frame = frame, Title = title, Tab = tab, Window = W, Type = kind,
			Changed = Signal.new(), Callback = o.Callback, Flag = o.Flag, _hidden = false,
		}, ElementMT)
	end

	local function Base(tab, o, kind, h, rightPad)
		local hasDesc = o.Description ~= nil
		local topH = hasDesc and 52 or 38
		tab._n = (tab._n or 0) + 1
		local f = New("Frame", {
			Name = o.Name or kind, Size = UDim2.new(1, 0, 0, h or topH), BorderSizePixel = 0,
			ClipsDescendants = true, LayoutOrder = tab._n, Parent = tab.Page,
		}, { Corner(7) })
		Bind(f, "BackgroundColor3", "Element")
		Bind(New("UIStroke", { Thickness = 1, Parent = f }), "Color", "Stroke")
		local rp = (rightPad or 24) + 12
		local title = New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(12, hasDesc and 8 or 0),
			Size = UDim2.new(1, -rp, 0, hasDesc and 18 or math.min(h or 38, 38)),
			Text = o.Name or kind, Font = Enum.Font.GothamMedium, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
		})
		Bind(title, "TextColor3", "Text")
		if hasDesc then
			local d = New("TextLabel", {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -rp, 0, 18),
				Text = o.Description, Font = Enum.Font.Gotham, TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
			})
			Bind(d, "TextColor3", "SubText")
		end
		local el = NewEl(tab, o, kind, f, title)
		el._topH = topH
		el._lock = New("TextButton", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
			Text = "", AutoButtonColor = false, Visible = false, ZIndex = 10, Parent = f,
		}, { Corner(7) })
		Conn(f.MouseEnter:Connect(function() if not el._noHover then Tween(f, 0.12, { BackgroundColor3 = T.ElementHover }) end end))
		Conn(f.MouseLeave:Connect(function() Tween(f, 0.12, { BackgroundColor3 = T.Element }) end))
		return f, el
	end

	local function Register(el, o)
		table.insert(el.Tab.Elements, el)
		table.insert(W.Elements, el)
		if o.Flag then W.Flags[o.Flag] = el; NTL.Flags[o.Flag] = el end
		if o.Tooltip then AttachTip(el.Frame, o.Tooltip) end
		if o.Locked then el:Lock(true) end
		if o.CallOnStart then Run(el, el.Value) end
		return el
	end

	local function DragBar(hit, cb)
		local dragging = false
		local function upd(x)
			cb(math.clamp((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1))
		end
		Conn(hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true; upd(i.Position.X)
			end
		end))
		Conn(UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				upd(i.Position.X)
			end
		end))
		Conn(UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end))
	end

	----------------------------------------------------------------
	-- Elements
	----------------------------------------------------------------
	local Methods = {}

	function Methods:CreateSection(name)
		self._n = (self._n or 0) + 1
		local f = New("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = self._n, Parent = self.Page })
		local bar = New("Frame", { Position = UDim2.fromOffset(2, 7), Size = UDim2.fromOffset(3, 14), BorderSizePixel = 0, Parent = f }, { Corner(2) })
		Bind(bar, "BackgroundColor3", "Accent")
		local l = New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 1, 0),
			Text = string.upper(name or "Section"), Font = Enum.Font.GothamBold, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = f,
		})
		Bind(l, "TextColor3", "SubText")
		local el = NewEl(self, { Name = name }, "Section", f, l)
		table.insert(self.Elements, el); table.insert(W.Elements, el)
		return el
	end

	function Methods:CreateDivider()
		self._n = (self._n or 0) + 1
		local f = New("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, LayoutOrder = self._n, Parent = self.Page })
		Bind(f, "BackgroundColor3", "Stroke")
		local el = NewEl(self, { Name = "" }, "Divider", f)
		table.insert(self.Elements, el)
		return el
	end

	function Methods:CreateLabel(o)
		if type(o) == "string" then o = { Name = o } end
		local f, el = Base(self, o, "Label", 32, 24)
		el._noHover = true
		function el:Set(t) self.Title.Text = t; self.Name = t end
		return Register(el, o)
	end

	function Methods:CreateParagraph(o)
		self._n = (self._n or 0) + 1
		local f = New("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
			LayoutOrder = self._n, Parent = self.Page,
		}, { Corner(7), Pad(12, 10), New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
		Bind(f, "BackgroundColor3", "Element")
		Bind(New("UIStroke", { Thickness = 1, Parent = f }), "Color", "Stroke")
		local t = New("TextLabel", {
			LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = o.Title or o.Name or "",
			Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = f,
		})
		Bind(t, "TextColor3", "Text")
		local c = New("TextLabel", {
			LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Text = o.Content or "", Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = f,
		})
		Bind(c, "TextColor3", "SubText")
		local el = NewEl(self, { Name = o.Title or o.Name }, "Paragraph", f, t)
		function el:Set(title, content) t.Text = title or t.Text; c.Text = content or c.Text end
		return Register(el, o)
	end

	function Methods:CreateButton(o)
		local f, el = Base(self, o, "Button", nil, 40)
		Bind(New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(1, -30, 0, 0), Size = UDim2.fromOffset(20, el._topH),
			Text = "›", Font = Enum.Font.GothamBold, TextSize = 20, Parent = f,
		}), "TextColor3", "Accent")
		local btn = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f })
		btn.MouseButton1Click:Connect(function()
			Tween(f, 0.08, { BackgroundColor3 = T.Accent })
			task.delay(0.1, function() Tween(f, 0.25, { BackgroundColor3 = T.ElementHover }) end)
			Fire(el)
		end)
		function el:SetText(t) self:SetName(t) end
		return Register(el, o)
	end

	function Methods:CreateToggle(o)
		local f, el = Base(self, o, "Toggle", nil, 64)
		local sw = New("Frame", {
			Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -50, 0, el._topH / 2 - 10),
			BorderSizePixel = 0, Parent = f,
		}, { Corner(100) })
		local knob = New("Frame", {
			Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Parent = sw,
		}, { Corner(100) })
		local click = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f })
		local function visual(anim)
			local d = anim and 0.15 or 0
			Tween(sw, d, { BackgroundColor3 = el.Value and T.Accent or T.Stroke })
			Tween(knob, d, { Position = el.Value and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) })
		end
		function el:Set(v, silent)
			self.Value = v and true or false
			visual(true)
			if not silent then Fire(self, self.Value) end
		end
		function el:Toggle() self:Set(not self.Value) end
		el.Value = o.CurrentValue and true or false
		visual(false)
		table.insert(W._refresh, function() visual(false) end)
		click.MouseButton1Click:Connect(function() el:Set(not el.Value) end)
		return Register(el, o)
	end

	function Methods:CreateSlider(o)
		local f, el = Base(self, o, "Slider", 54, 120)
		local r = o.Range or { 0, 100 }
		local inc = o.Increment or 1
		local suf = o.Suffix or ""
		el.Title.Size = UDim2.new(1, -132, 0, 30)
		local val = New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(1, -112, 0, 0), Size = UDim2.fromOffset(100, 30),
			Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, Parent = f,
		})
		Bind(val, "TextColor3", "SubText")
		local hit = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), Parent = f })
		local bar = New("Frame", { Position = UDim2.new(0, 0, 0.5, -3), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = hit }, { Corner(100) })
		Bind(bar, "BackgroundColor3", "Stroke")
		local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = bar }, { Corner(100) })
		Bind(fill, "BackgroundColor3", "Accent")
		New("Frame", {
			Position = UDim2.new(1, -6, 0.5, -6), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Parent = fill,
		}, { Corner(100) })
		function el:Set(v, silent)
			v = math.clamp(tonumber(v) or r[1], r[1], r[2])
			v = math.floor((v - r[1]) / inc + 0.5) * inc + r[1]
			v = math.clamp(math.round(v * 1e4) / 1e4, r[1], r[2])
			local changed = v ~= self.Value
			self.Value = v
			Tween(fill, 0.06, { Size = UDim2.fromScale((v - r[1]) / math.max(r[2] - r[1], 1e-9), 1) })
			val.Text = tostring(v) .. suf
			if changed and not silent then Fire(self, v) end
		end
		el:Set(o.CurrentValue or r[1], true)
		DragBar(hit, function(a) if not el.Locked then el:Set(r[1] + (r[2] - r[1]) * a) end end)
		return Register(el, o)
	end

	function Methods:CreateInput(o)
		local f, el = Base(self, o, "Input", nil, 176)
		local box = New("TextBox", {
			Position = UDim2.new(1, -162, 0.5, -13), Size = UDim2.fromOffset(150, 26), BorderSizePixel = 0,
			Text = tostring(o.CurrentValue or ""), PlaceholderText = o.Placeholder or "Type here...",
			ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 12, Parent = f,
		}, { Corner(5), Pad(6, 0) })
		Bind(box, "BackgroundColor3", "Background")
		Bind(box, "TextColor3", "Text")
		Bind(box, "PlaceholderColor3", "SubText")
		el.Value = o.Numeric and (tonumber(o.CurrentValue) or 0) or tostring(o.CurrentValue or "")
		function el:Set(v, silent)
			self.Value = v
			box.Text = tostring(v)
			if not silent then Fire(self, v) end
		end
		box.FocusLost:Connect(function()
			local txt = box.Text
			if o.Numeric then
				local n = tonumber(txt)
				if not n then box.Text = tostring(el.Value); return end
				txt = n
			end
			el.Value = txt
			Fire(el, txt)
			if o.RemoveTextAfterFocusLost then box.Text = "" end
		end)
		return Register(el, o)
	end

	function Methods:CreateDropdown(o)
		local f, el = Base(self, o, "Dropdown", 38, 200)
		local multi = o.Multi == true
		local options = table.clone(o.Options or {})
		local sel, btns, open = {}, {}, false
		local cur = o.CurrentOption
		if type(cur) == "string" then cur = { cur } end
		for _, v in ipairs(cur or {}) do sel[v] = true end

		local valLbl = New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(1, -190, 0, 0), Size = UDim2.fromOffset(150, 38),
			Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
		})
		Bind(valLbl, "TextColor3", "SubText")
		local arrow = New("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(1, -30, 0, 0), Size = UDim2.fromOffset(20, 38),
			Text = "▾", Font = Enum.Font.GothamBold, TextSize = 14, Parent = f,
		})
		Bind(arrow, "TextColor3", "Text")
		local head = New("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 38), Parent = f })
		local list = New("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 0),
			ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = f,
		}, { New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

		local function lh() local n = math.min(#options, 6); return n * 28 + math.max(n - 1, 0) * 2 end
		local function resize()
			list.Size = UDim2.new(1, -16, 0, lh())
			Tween(f, 0.18, { Size = UDim2.new(1, 0, 0, open and (44 + lh() + 8) or 38) })
			Tween(arrow, 0.18, { Rotation = open and 180 or 0 })
		end
		local function getValue()
			if multi then
				local t = {}
				for _, op in ipairs(options) do if sel[op] then table.insert(t, op) end end
				return t
			end
			for _, op in ipairs(options) do if sel[op] then return op end end
		end
		local function paint()
			for op, b in pairs(btns) do
				local on = sel[op] == true
				b.BackgroundTransparency = on and 0.8 or 1
				b.TextColor3 = on and T.Accent or T.Text
			end
			if multi then
				valLbl.Text = (#el.Value > 0) and table.concat(el.Value, ", ") or "None"
			else
				valLbl.Text = el.Value and tostring(el.Value) or "None"
			end
		end
		local function build()
			for _, b in pairs(btns) do b:Destroy() end
			btns = {}
			for i, op in ipairs(options) do
				local b = New("TextButton", {
					LayoutOrder = i, Size = UDim2.new(1, -6, 0, 28), BorderSizePixel = 0, AutoButtonColor = false,
					Text = "  " .. tostring(op), Font = Enum.Font.Gotham, TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left, Parent = list,
				}, { Corner(5) })
				Bind(b, "BackgroundColor3", "Accent")
				btns[op] = b
				b.MouseButton1Click:Connect(function()
					if multi then
						sel[op] = not sel[op] or nil
					else
						sel = { [op] = true }
						open = false
						resize()
					end
					el.Value = getValue()
					paint()
					Fire(el, el.Value)
				end)
			end
			paint()
		end

		if not multi then
			local first
			for _, op in ipairs(options) do if sel[op] then first = op break end end
			sel = {}
			if first then sel[first] = true end
		end
		el.Value = getValue()
		build()
		table.insert(W._refresh, paint)

		function el:Set(v, silent)
			if type(v) == "string" then v = { v } end
			sel = {}
			for _, x in ipairs(v or {}) do sel[x] = true end
			if not multi then
				local keep
				for _, op in ipairs(options) do if sel[op] then keep = op break end end
				sel = {}
				if keep then sel[keep] = true end
			end
			self.Value = getValue()
			paint()
			if not silent then Fire(self, self.Value) end
		end
		function el:Refresh(newOptions, keepSelection)
			options = table.clone(newOptions or {})
			if not keepSelection then sel = {} else
				local ns = {}
				for _, op in ipairs(options) do if sel[op] then ns[op] = true end end
				sel = ns
			end
			self.Value = getValue()
			build()
			if open then resize() end
		end
		head.MouseButton1Click:Connect(function() open = not open; resize() end)
		return Register(el, o)
	end

	function Methods:CreateKeybind(o)
		local f, el = Base(self, o, "Keybind", nil, 116)
		local btn = New("TextButton", {
			Position = UDim2.new(1, -102, 0.5, -13), Size = UDim2.fromOffset(90, 26), BorderSizePixel = 0, AutoButtonColor = false,
			Font = Enum.Font.GothamMedium, TextSize = 12, Parent = f,
		}, { Corner(5) })
		Bind(btn, "BackgroundColor3", "Background")
		Bind(btn, "TextColor3", "Accent")
		el.Pressed = Signal.new()
		el.Value = ParseKey(o.CurrentKeybind)
		local listening = false
		local function show() btn.Text = listening and "..." or (el.Value and el.Value.Name or "None") end
		show()
		function el:Set(k, silent)
			self.Value = ParseKey(k)
			show()
			if not silent then Notify(self, self.Value) end
		end
		btn.MouseButton1Click:Connect(function() listening = true; W._listening = true; show() end)
		Conn(UIS.InputBegan:Connect(function(i, gp)
			if listening then
				if i.UserInputType == Enum.UserInputType.Keyboard then
					listening = false
					W._listening = false
					el.Value = (i.KeyCode ~= Enum.KeyCode.Escape) and i.KeyCode or nil
					show()
					Notify(el, el.Value)
				end
				return
			end
			if gp or el.Locked then return end
			if el.Value and i.KeyCode == el.Value then
				el.Pressed:Fire()
				Run(el, el.Value)
			end
		end))
		return Register(el, o)
	end

	function Methods:CreateColorPicker(o)
		local f, el = Base(self, o, "Color", 38, 70)
		local h, s, v = (o.Color or Color3.new(1, 0, 0)):ToHSV()
		local prev = New("Frame", {
			Position = UDim2.new(1, -50, 0, 8), Size = UDim2.fromOffset(38, 22), BorderSizePixel = 0, Parent = f,
		}, { Corner(5) })
		Bind(New("UIStroke", { Thickness = 1, Parent = prev }), "Color", "Stroke")
		local head = New("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 38), Parent = f })
		local open = false
		local bars = {}
		local function color() return Color3.fromHSV(h, s, v) end
		local function mkBar(key, y, cb)
			local hit = New("Frame", {
				Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, 16), BorderSizePixel = 0,
				BackgroundColor3 = Color3.new(1, 1, 1), Parent = f,
			}, { Corner(5) })
			local grad = New("UIGradient", { Parent = hit })
			local knob = New("Frame", {
				Size = UDim2.new(0, 6, 1, 4), Position = UDim2.new(0, -3, 0, -2), BorderSizePixel = 0,
				BackgroundColor3 = Color3.new(1, 1, 1), Parent = hit,
			}, { Corner(3), New("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.4 }) })
			DragBar(hit, cb)
			bars[key] = { grad = grad, knob = knob }
		end
		local function refresh()
			prev.BackgroundColor3 = color()
			bars.S.grad.Color = ColorSequence.new(Color3.fromHSV(h, 0, v), Color3.fromHSV(h, 1, v))
			bars.V.grad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
			bars.H.knob.Position = UDim2.new(h, -3, 0, -2)
			bars.S.knob.Position = UDim2.new(s, -3, 0, -2)
			bars.V.knob.Position = UDim2.new(v, -3, 0, -2)
		end
		local function changed() el.Value = color(); refresh(); Fire(el, el.Value) end
		mkBar("H", 44, function(a) h = a; changed() end)
		mkBar("S", 68, function(a) s = a; changed() end)
		mkBar("V", 92, function(a) v = a; changed() end)
		local kp = {}
		for i = 0, 6 do table.insert(kp, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(math.min(i / 6, 0.999), 1, 1))) end
		bars.H.grad.Color = ColorSequence.new(kp)
		el.Value = color()
		refresh()
		function el:Set(c, silent)
			h, s, v = c:ToHSV()
			self.Value = c
			refresh()
			if not silent then Fire(self, c) end
		end
		head.MouseButton1Click:Connect(function()
			open = not open
			Tween(f, 0.18, { Size = UDim2.new(1, 0, 0, open and 120 or 38) })
		end)
		return Register(el, o)
	end

	----------------------------------------------------------------
	-- Tabs
	----------------------------------------------------------------
	local function SelectTab(tab)
		for _, t in ipairs(W.Tabs) do
			local on = t == tab
			t.Page.Visible = on
			Tween(t.Button, 0.15, { BackgroundTransparency = on and 0.85 or 1 })
			t.Label.TextColor3 = on and T.Accent or T.SubText
		end
		W.CurrentTab = tab
	end
	table.insert(W._refresh, function() if W.CurrentTab then SelectTab(W.CurrentTab) end end)

	function W:CreateTab(name, icon)
		local tab = setmetatable({ Name = name, Elements = {}, Window = W, _n = 0 }, { __index = Methods })
		local btn = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			LayoutOrder = #W.Tabs + 1, Parent = TabList,
		}, { Corner(6) })
		Bind(btn, "BackgroundColor3", "Accent")
		local lbl = New("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(10, 0),
			Text = (icon and (icon .. "  ") or "") .. name, Font = Enum.Font.GothamMedium, TextSize = 13,
			TextColor3 = T.SubText, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
		})
		lbl.Size = UDim2.new(1, -10, 1, 0)
		local page = New("ScrollingFrame", {
			Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false, Parent = Pages,
		}, { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }), Pad(10, 10) })
		Bind(page, "ScrollBarImageColor3", "Accent")
		tab.Button, tab.Label, tab.Page = btn, lbl, page
		table.insert(W.Tabs, tab)
		btn.MouseButton1Click:Connect(function() SelectTab(tab) end)
		if #W.Tabs == 1 then SelectTab(tab) else lbl.TextColor3 = T.SubText end
		return tab
	end

	-- search
	Conn(Search:GetPropertyChangedSignal("Text"):Connect(function()
		local q = Search.Text:lower()
		for _, el in ipairs(W.Elements) do
			if el.Type ~= "Divider" then
				local match = q == "" or tostring(el.Name or ""):lower():find(q, 1, true) ~= nil
				el.Frame.Visible = (not el._hidden) and match
			end
		end
	end))

	----------------------------------------------------------------
	-- Window API
	----------------------------------------------------------------
	function W:SetTheme(name)
		local t = NTL.Themes[name]
		if not t then NTL:Log("warn", "Unknown theme:", name); return end
		W.ThemeName = name
		for k, v in pairs(t) do T[k] = v end
		for _, b in ipairs(W._themed) do
			if b[1] and b[1].Parent then Tween(b[1], 0.25, { [b[2]] = T[b[3]] }) end
		end
		for _, fn in ipairs(W._refresh) do pcall(fn) end
		W.OnThemeChanged:Fire(name)
	end

	function W:SetScale(s) UIScale.Scale = math.clamp(s, 0.4, 2) end

	function W:Toggle(state)
		if state == nil then state = not W.Visible end
		W.Visible = state
		Main.Visible = state
		W.OnToggle:Fire(state)
	end

	function W:GetFlag(flag) local e = W.Flags[flag]; return e and e.Value end
	function W:SetFlag(flag, value, silent) local e = W.Flags[flag]; if e and e.Set then e:Set(value, silent) end end

	-- config
	local function Encode(el)
		if el.Type == "Color" then local c = el.Value; return { c.R, c.G, c.B } end
		if el.Type == "Keybind" then return el.Value and el.Value.Name end
		return el.Value
	end
	local function Decode(el, v)
		if el.Type == "Color" then return Color3.new(v[1], v[2], v[3]) end
		if el.Type == "Keybind" then return ParseKey(v) end
		return v
	end
	function W:Export()
		local data = {}
		for flag, el in pairs(W.Flags) do
			local v = Encode(el)
			if v ~= nil then data[flag] = v end
		end
		return HttpService:JSONEncode(data)
	end
	function W:Import(json)
		local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
		if not ok or type(data) ~= "table" then NTL:Log("error", "Import failed: invalid JSON"); return false end
		for flag, v in pairs(data) do
			local el = W.Flags[flag]
			if el and el.Set then
				local ok2, err = pcall(function() el:Set(Decode(el, v)) end)
				if not ok2 then NTL:Log("error", "Import flag '" .. flag .. "':", err) end
			end
		end
		return true
	end
	local function cfgPath()
		return cs.FolderName or "NTL", (cs.FileName or ("config_" .. tostring(game.GameId))) .. ".json"
	end
	function W:SaveConfiguration()
		local json = W:Export()
		if hasFS then
			local folder, file = cfgPath()
			pcall(function()
				if not isfolder(folder) then makefolder(folder) end
				writefile(folder .. "/" .. file, json)
			end)
			NTL:Log("success", "Configuration saved:", folder .. "/" .. file)
		end
		return json
	end
	function W:LoadConfiguration()
		if not hasFS then return false end
		local folder, file = cfgPath()
		local path = folder .. "/" .. file
		if isfile(path) then
			local ok = W:Import(readfile(path))
			if ok then NTL:Log("success", "Configuration loaded:", path) end
			return ok
		end
		return false
	end

	-- developer: inspect all flags
	function W:Inspect()
		local rows = {}
		for flag, el in pairs(W.Flags) do
			table.insert(rows, string.format("%s [%s] = %s", flag, el.Type, tostring(el.Value)))
		end
		table.sort(rows)
		local out = table.concat(rows, "\n")
		print("[NTL] Flags:\n" .. out)
		return out
	end

	-- built-in tabs
	function W:CreateSettingsTab(name)
		local tab = W:CreateTab(name or "Settings", "⚙")
		tab:CreateSection("Interface")
		local names = {}
		for k in pairs(NTL.Themes) do table.insert(names, k) end
		table.sort(names)
		tab:CreateDropdown({ Name = "Theme", Options = names, CurrentOption = W.ThemeName, Callback = function(v) if v then W:SetTheme(v) end end })
		tab:CreateSlider({ Name = "UI Scale", Range = { 0.5, 1.5 }, Increment = 0.05, CurrentValue = UIScale.Scale, Callback = function(v) W:SetScale(v) end })
		local kb = tab:CreateKeybind({ Name = "Toggle UI Key", CurrentKeybind = W.ToggleKey.Name })
		kb.Changed:Connect(function(k) if k then W.ToggleKey = k end end)
		tab:CreateToggle({ Name = "Debug Mode", Description = "Log every element change to the console", CurrentValue = W.Debug, Callback = function(v) W.Debug = v end })
		tab:CreateSection("Configuration")
		tab:CreateButton({ Name = "Save Configuration", Callback = function() W:SaveConfiguration(); W:Notify({ Title = "Saved", Content = "Configuration saved.", Type = "Success" }) end })
		tab:CreateButton({ Name = "Load Configuration", Callback = function()
			local ok = W:LoadConfiguration()
			W:Notify({ Title = ok and "Loaded" or "Not found", Content = ok and "Configuration loaded." or "No saved configuration.", Type = ok and "Success" or "Warning" })
		end })
		tab:CreateButton({ Name = "Copy Config (JSON)", Callback = function()
			local j = W:Export()
			if typeof(setclipboard) == "function" then setclipboard(j); W:Notify({ Title = "Copied", Content = "JSON copied.", Type = "Success" })
			else print(j); W:Notify({ Title = "Printed", Content = "Clipboard unavailable; printed to output.", Type = "Info" }) end
		end })
		tab:CreateSection("Danger")
		tab:CreateButton({ Name = "Destroy UI", Callback = function() W:Destroy() end })
		return tab
	end

	function W:CreateConsoleTab(name)
		local tab = W:CreateTab(name or "Console", "🛠")
		tab:CreateSection("Developer Console")
		tab:CreateToggle({ Name = "Debug Mode", CurrentValue = W.Debug, Callback = function(v) W.Debug = v end })
		local lines = {}
		tab:CreateButton({ Name = "Clear Console", Callback = function()
			for _, l in ipairs(lines) do l:Destroy() end
			lines = {}
			NTL.Logs = {}
		end })
		tab:CreateButton({ Name = "Copy Logs", Callback = function()
			local out = {}
			for _, e in ipairs(NTL.Logs) do table.insert(out, string.format("[%s][%s] %s", e.Time, e.Level, e.Message)) end
			local s = table.concat(out, "\n")
			if typeof(setclipboard) == "function" then setclipboard(s) else print(s) end
		end })
		local colors = { info = "Text", debug = "SubText", warn = "Warning", error = "Error", success = "Success" }
		local function add(e)
			tab._n += 1
			local col = T[colors[e.Level] or "Text"]
			local l = New("TextLabel", {
				LayoutOrder = tab._n, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				RichText = true, TextWrapped = true, Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Text = string.format('<font color="#%s">[%s] [%s] %s</font>', col:ToHex(), e.Time, e.Level:upper(), Escape(e.Message)),
				Parent = tab.Page,
			})
			table.insert(lines, l)
			if #lines > 200 then table.remove(lines, 1):Destroy() end
		end
		for _, e in ipairs(NTL.Logs) do add(e) end
		W._onLog = add
		return tab
	end

	function W:Destroy()
		for _, c in ipairs(W.Connections) do pcall(function() c:Disconnect() end) end
		W.Connections = {}
		for flag in pairs(W.Flags) do NTL.Flags[flag] = nil end
		local i = table.find(NTL.Windows, W)
		if i then table.remove(NTL.Windows, i) end
		Gui:Destroy()
		W.OnClose:Fire()
	end

	-- toggle key / minimize / close
	W.ToggleKey = ParseKey(cfg.ToggleKey) or Enum.KeyCode.RightShift
	Conn(UIS.InputBegan:Connect(function(i, gp)
		if gp or W._listening then return end
		if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == W.ToggleKey then W:Toggle() end
	end))

	local minimized, fullSize = false, Main.Size
	MinBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		if minimized then fullSize = Main.Size end
		Body.Visible = not minimized
		Tween(Main, 0.2, { Size = minimized and UDim2.new(fullSize.X, UDim.new(0, 42)) or fullSize })
	end)
	CloseBtn.MouseButton1Click:Connect(function() W:Destroy() end)

	-- mobile floating button
	if cfg.MobileButton ~= false and UIS.TouchEnabled and not UIS.KeyboardEnabled then
		local mb = New("TextButton", {
			Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 14, 0.4, 0), Text = "NTL",
			Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
			Parent = Gui,
		}, { Corner(100) })
		Bind(mb, "BackgroundColor3", "Accent")
		mb.MouseButton1Click:Connect(function() W:Toggle() end)
	end

	table.insert(NTL.Windows, W)
	NTL._last = W
	NTL:Log("info", "Window created:", cfg.Name or "NTL UI")

	if cfg.LoadingNotify ~= false and cfg.Name then
		task.defer(function() W:Notify({ Title = cfg.Name, Content = "Loaded with NTL UI v" .. NTL.Version, Type = "Success", Duration = 3 }) end)
	end
	return W
end

function NTL:Notify(n)
	if NTL._last then return NTL._last:Notify(n) end
end

function NTL:DestroyAll()
	for _, w in ipairs(table.clone(NTL.Windows)) do w:Destroy() end
end

return NTL
