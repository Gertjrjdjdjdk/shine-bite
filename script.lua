--=============================================================
--  shine  |  Bite by Daylight
--  author: Gertjrjdjdjdk      discord: https://discord.gg/Y8vExTwwQ
--  ui: dark neon glass · Alt toggle · 4 themes
--=============================================================

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")
local Stats            = game:GetService("Stats")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera
local clamp       = math.clamp

--=============================================================
--  CONFIG
--=============================================================
local Themes = {
	{ name = "Crimson Ascension", accent = Color3.fromRGB(255, 46, 88),   accent2 = Color3.fromRGB(120, 18, 44),  bg = Color3.fromRGB(16, 9, 13) },
	{ name = "New Year Snow",     accent = Color3.fromRGB(150, 220, 255), accent2 = Color3.fromRGB(60, 120, 170), bg = Color3.fromRGB(12, 15, 20) },
	{ name = "Midnight Violet",   accent = Color3.fromRGB(160, 90, 255),  accent2 = Color3.fromRGB(80, 40, 150),  bg = Color3.fromRGB(13, 10, 20) },
	{ name = "Emerald Matrix",    accent = Color3.fromRGB(60, 255, 160),  accent2 = Color3.fromRGB(20, 130, 80),  bg = Color3.fromRGB(8, 16, 13) },
}

local State = {
	theme = 1,
	esp = true,
	espKiller = true,
	espSurvivors = true,
	espRange = 260,
	showNames = true,
	showDistance = true,
	ring = true,
	ringRange = 90,
	alert = true,
	autoPrompt = false,
	promptRange = 14,
	antiAfk = true,
	humanizer = true,
	killerOverride = nil,
	fps = 0,
}

local function jitter(base, spread)
	if not State.humanizer then return base end
	return base + math.random() * spread
end

--=============================================================
--  HELPERS
--=============================================================
local function new(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end

local function round(obj, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, obj)
	return obj
end

local function stroke(obj, color, thickness, transparency)
	local s = new("UIStroke", {
		Color = color or Color3.fromRGB(255, 255, 255),
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
	return s
end

-- роль игрока (эвристика: атрибуты -> тима -> теги -> имя персонажа)
local ROLE_KEYS = { "Role", "Team", "Class", "Side", "Type", "Kind" }
local function rawRole(plr)
	for _, key in ipairs(ROLE_KEYS) do
		local ok, val = pcall(function() return plr:GetAttribute(key) end)
		if ok and type(val) == "string" then return val end
	end
	if plr.Team then return plr.Team.Name end
	local char = plr.Character
	if char then
		for _, tag in ipairs({ "Role", "Team", "Class", "Type" }) do
			local ok, val = pcall(function() return char:GetAttribute(tag) end)
			if ok and type(val) == "string" then return val end
		end
		if char:FindFirstChild("KillerTag") or char:FindFirstChild("Killer") then return "Killer" end
	end
	return nil
end

local function getRole(plr)
	if plr == LocalPlayer and State.killerOverride == "self" then return "KILLER" end
	if State.killerOverride and State.killerOverride ~= "auto" and State.killerOverride ~= "self" then
		if plr.Name == State.killerOverride then return "KILLER" end
	end
	local raw = rawRole(plr)
	if not raw then return "?" end
	raw = string.lower(raw)
	if string.find(raw, "kill") or string.find(raw, "hunt") or string.find(raw, "anim") then
		return "KILLER"
	end
	if string.find(raw, "surv") or string.find(raw, "human") or string.find(raw, "player") then
		return "SURVIVOR"
	end
	return "?"
end

local function getKiller()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character and getRole(plr) == "KILLER" then
			return plr
		end
	end
	return nil
end

--=============================================================
--  UI
--=============================================================
local gui = new("ScreenGui", {
	Name = "shine_bbd",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 99,
})
if not pcall(function() gui.Parent = CoreGui end) then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local blur = new("BlurEffect", { Size = 0, Parent = Lighting })

local accentLinks = {}
local function link(obj, prop)
	table.insert(accentLinks, { obj = obj, prop = prop })
	obj[prop] = Themes[State.theme].accent
end

local main = new("Frame", {
	Size = UDim2.fromOffset(470, 320),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Themes[State.theme].bg,
	BackgroundTransparency = 0.12,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
round(main, 14)
local mainStroke = stroke(main, Themes[State.theme].accent, 1, 0.45)
local mainGrad = new("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 120)),
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0.92),
	}),
}, main)

local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 54),
	BackgroundTransparency = 1,
}, main)

local logo = new("TextLabel", {
	Text = "shine",
	Font = Enum.Font.GothamBold,
	TextSize = 21,
	TextXAlignment = Enum.TextXAlignment.Left,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.new(0, 90, 0, 24),
}, header)
link(logo, "TextColor3")

local sub = new("TextLabel", {
	Text = "Bite by Daylight  ·  safe build",
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = Color3.fromRGB(150, 150, 160),
	TextXAlignment = Enum.TextXAlignment.Left,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(18, 32),
	Size = UDim2.new(0, 240, 0, 16),
}, header)

-- темы
local themeStrip = new("Frame", {
	Size = UDim2.fromOffset(120, 14),
	Position = UDim2.new(1, -92, 0, 20),
	BackgroundTransparency = 1,
}, header)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, themeStrip)
for i, t in ipairs(Themes) do
	local dot = new("TextButton", {
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = t.accent,
		Text = "",
		AutoButtonColor = false,
	}, themeStrip)
	round(dot, 7)
	local ds = stroke(dot, Color3.fromRGB(255, 255, 255), 1, 0.6)
	dot.MouseButton1Click:Connect(function()
		State.theme = i
		applyTheme()
	end)
end

local minimize = new("TextButton", {
	Text = "—",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(200, 200, 210),
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(24, 24),
	Position = UDim2.new(1, -22, 0, 18),
}, header)
minimize.MouseButton1Click:Connect(function()
	main.Visible = false
end)

-- табы
local tabBar = new("Frame", {
	Size = UDim2.new(0, 118, 1, -72),
	Position = UDim2.fromOffset(12, 62),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BackgroundTransparency = 0.94,
	BorderSizePixel = 0,
}, main)
round(tabBar, 10)
new("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tabBar)

local content = new("Frame", {
	Size = UDim2.new(1, -152, 1, -100),
	Position = UDim2.fromOffset(140, 62),
	BackgroundTransparency = 1,
}, main)

local pages, tabButtons = {}, {}

local function makeTab(name, order)
	local btn = new("TextButton", {
		Text = name,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(165, 165, 175),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.95,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = order,
		AutoButtonColor = false,
	}, tabBar)
	round(btn, 7)

	local page = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Themes[State.theme].accent2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, content)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)

	table.insert(pages, page)
	table.insert(tabButtons, btn)

	btn.MouseButton1Click:Connect(function()
		for i, p in ipairs(pages) do
			p.Visible = (p == page)
			tabButtons[i].TextColor3 = (p == page) and Themes[State.theme].accent or Color3.fromRGB(165, 165, 175)
			tabButtons[i].BackgroundTransparency = (p == page) and 0.88 or 0.95
		end
	end)
	return page
end

-- компоненты
local function section(parent, text)
	local lbl = new("TextLabel", {
		Text = string.upper(text),
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Color3.fromRGB(120, 120, 132),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
	}, parent)
	return lbl
end

local function toggleRow(parent, text, flag, onChange)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.96,
		BorderSizePixel = 0,
	}, parent)
	round(row, 7)

	new("TextLabel", {
		Text = text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(215, 215, 225),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -50, 1, 0),
	}, row)

	local btn = new("TextButton", {
		Size = UDim2.fromOffset(34, 16),
		Position = UDim2.new(1, -44, 0.5, -8),
		BackgroundColor3 = State[flag] and Themes[State.theme].accent or Color3.fromRGB(60, 60, 70),
		Text = "",
		AutoButtonColor = false,
	}, row)
	round(btn, 8)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = State[flag] and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	}, btn)
	round(knob, 6)

	btn.MouseButton1Click:Connect(function()
		State[flag] = not State[flag]
		TweenService:Create(knob, TweenInfo.new(0.14), {
			Position = State[flag] and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2),
		}):Play()
		TweenService:Create(btn, TweenInfo.new(0.14), {
			BackgroundColor3 = State[flag] and Themes[State.theme].accent or Color3.fromRGB(60, 60, 70),
		}):Play()
		if onChange then onChange(State[flag]) end
	end)
	return row
end

local function sliderRow(parent, text, flag, min, max, suffix)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.96,
		BorderSizePixel = 0,
	}, parent)
	round(row, 7)

	local lbl = new("TextLabel", {
		Text = text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(215, 215, 225),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 16),
	}, row)

	local valueLbl = new("TextLabel", {
		Text = tostring(State[flag]) .. (suffix or ""),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Themes[State.theme].accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 16),
	}, row)

	local bar = new("Frame", {
		Size = UDim2.new(1, -20, 0, 4),
		Position = UDim2.fromOffset(10, 26),
		BackgroundColor3 = Color3.fromRGB(55, 55, 65),
		BorderSizePixel = 0,
	}, row)
	round(bar, 2)

	local fill = new("Frame", {
		Size = UDim2.fromScale((State[flag] - min) / (max - min), 1),
		BackgroundColor3 = Themes[State.theme].accent,
		BorderSizePixel = 0,
	}, bar)
	round(fill, 2)

	local dragging = false
	local function set(input)
		local rel = clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local val = math.floor(min + (max - min) * rel + 0.5)
		State[flag] = val
		fill.Size = UDim2.fromScale(rel, 1)
		valueLbl.Text = tostring(val) .. (suffix or "")
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true set(input) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then set(input) end
	end)

	return { row = row, label = lbl, value = valueLbl, fill = fill }
end

local function buttonRow(parent, text, callback)
	local btn = new("TextButton", {
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(225, 225, 235),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.94,
		Size = UDim2.new(1, 0, 0, 28),
		AutoButtonColor = false,
	}, parent)
	round(btn, 7)
	stroke(btn, Themes[State.theme].accent2, 1, 0.6)
	btn.MouseButton1Click:Connect(callback)
	return btn
end

-- страницы
local visuals = makeTab("Visuals", 1)
section(visuals, "ESP")
toggleRow(visuals, "ESP включён", "esp")
toggleRow(visuals, "Показывать убийцу", "espKiller")
toggleRow(visuals, "Показывать выживших", "espSurvivors")
toggleRow(visuals, "Имена над головой", "showNames")
toggleRow(visuals, "Дистанция в метрах", "showDistance")
sliderRow(visuals, "Радиус ESP", "espRange", 60, 600, " m")
section(visuals, "Danger Ring")
toggleRow(visuals, "2D кольцо угрозы", "ring")
sliderRow(visuals, "Радиус кольца", "ringRange", 20, 200, " m")
toggleRow(visuals, "Красный алерт по краям", "alert")

local survival = makeTab("Survival", 2)
section(survival, "Задачи")
toggleRow(survival, "Auto-Interact (промпты)", "autoPrompt")
sliderRow(survival, "Дистанция срабатывания", "promptRange", 4, 40, " m")
section(survival, "Защита")
toggleRow(survival, "Humanizer (задержки)", "humanizer")
toggleRow(survival, "Anti-AFK", "antiAfk")

local settings = makeTab("Settings", 3)
section(settings, "Роль убийцы")
local roleInfo = new("TextLabel", {
	Text = "Определяется автоматически. Если ESP пустой — укажи вручную.",
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = Color3.fromRGB(130, 130, 142),
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 26),
}, settings)

local playerList = new("Frame", {
	Size = UDim2.new(1, 0, 0, 80),
	BackgroundTransparency = 1,
}, settings)
new("UIListLayout", { Padding = UDim.new(0, 3) }, playerList)
new("UIScrollBox", { Size = UDim2.fromScale(1, 1) }, playerList) -- fallback, список ниже

local function refreshPlayers()
	for _, child in ipairs(playerList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local auto = new("TextButton", {
		Text = "Автоопределение",
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(200, 200, 210),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.94,
		Size = UDim2.new(1, 0, 0, 22),
		AutoButtonColor = false,
	}, playerList)
	round(auto, 6)
	auto.MouseButton1Click:Connect(function()
		State.killerOverride = "auto"
		roleInfo.Text = "Режим: автоопределение"
	end)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local b = new("TextButton", {
				Text = plr.Name,
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = Color3.fromRGB(200, 200, 210),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 0.94,
				Size = UDim2.new(1, 0, 0, 22),
				AutoButtonColor = false,
			}, playerList)
			round(b, 6)
			b.MouseButton1Click:Connect(function()
				State.killerOverride = plr.Name
				roleInfo.Text = "Убийца задан вручную: " .. plr.Name
			end)
		end
	end
end
Players.PlayerAdded:Connect(function(p) task.delay(1, refreshPlayers) end)
Players.PlayerRemoving:Connect(function() task.delay(1, refreshPlayers) end)
task.spawn(refreshPlayers)

section(settings, "Интерфейс")
buttonRow(settings, "Сбросить настройки", function()
	State.esp, State.ring, State.autoPrompt = true, true, false
	State.espRange, State.promptRange, State.ringRange = 260, 14, 90
end)
buttonRow(settings, "Свернуть меню (Alt)", function()
	main.Visible = false
end)

-- футер-статус
local footer = new("Frame", {
	Size = UDim2.new(1, -24, 0, 20),
	Position = UDim2.new(0, 12, 1, -28),
	BackgroundTransparency = 1,
}, main)
local statusLbl = new("TextLabel", {
	Text = "role: —   players: 0   killer: —   ping: —   fps: —",
	Font = Enum.Font.Code,
	TextSize = 10,
	TextColor3 = Color3.fromRGB(130, 130, 142),
	TextXAlignment = Enum.TextXAlignment.Left,
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
}, footer)

-- алерт-оверлей
local alertFrame = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = true,
}, gui)
local alertStroke = new("UIStroke", {
	Color = Color3.fromRGB(255, 50, 70),
	Thickness = 0,
	Transparency = 0.2,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, alertFrame)

local function applyTheme()
	local t = Themes[State.theme]
	main.BackgroundColor3 = t.bg
	mainStroke.Color = t.accent
	mainGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0.92),
	})
	for _, l in ipairs(accentLinks) do
		pcall(function() l.obj[l.prop] = t.accent end)
	end
	for i, b in ipairs(tabButtons) do
		b.TextColor3 = pages[i].Visible and t.accent or Color3.fromRGB(165, 165, 175)
	end
end

-- drag
local dragging, dragStart, startPos
header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		local d = input.Position - dragStart
		main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- Alt toggle
UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
		local show = not main.Visible
		main.Visible = show
		TweenService:Create(blur, TweenInfo.new(0.2), { Size = show and 14 or 0 }):Play()
	end
end)

--=============================================================
--  ESP
--=============================================================
local espCache = {}

local function destroyESP(plr)
	local entry = espCache[plr]
	if not entry then return end
	for _, obj in ipairs(entry) do
		pcall(function() obj:Destroy() end)
	end
	espCache[plr] = nil
end

local function buildESP(plr)
	destroyESP(plr)
	local char = plr.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local hl = new("Highlight", {
		Name = "shine_hl",
		Adornee = char,
		Parent = char,
		FillTransparency = 0.62,
		OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	})

	local bb = new("BillboardGui", {
		Name = "shine_bb",
		Size = UDim2.fromOffset(170, 32),
		StudsOffset = Vector3.new(0, 3.1, 0),
		AlwaysOnTop = true,
		Adornee = root,
		Parent = root,
	})

	local nameLbl = new("TextLabel", {
		Text = plr.Name,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextStrokeTransparency = 0.35,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
	}, bb)

	local distLbl = new("TextLabel", {
		Text = "",
		Font = Enum.Font.Code,
		TextSize = 11,
		TextStrokeTransparency = 0.35,
		TextColor3 = Color3.fromRGB(220, 220, 230),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, 0, 0, 16),
	}, bb)

	espCache[plr] = { hl, bb }
end

task.spawn(function()
	while task.wait(0.25) do
		local lchar = LocalPlayer.Character
		local lroot = lchar and lchar:FindFirstChild("HumanoidRootPart")

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr == LocalPlayer or not State.esp then
				destroyESP(plr)
			else
				local role = getRole(plr)
				local allowed = (role == "KILLER" and State.espKiller) or (role ~= "KILLER" and State.espSurvivors)
				local char = plr.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")

				if allowed and root and lroot then
					local dist = (root.Position - lroot.Position).Magnitude
					if dist <= State.espRange then
						if not espCache[plr] or espCache[plr][1].Adornee ~= char then
							buildESP(plr)
						end
						local entry = espCache[plr]
						if entry then
							local t = Themes[State.theme]
							local col = (role == "KILLER") and Color3.fromRGB(255, 55, 70) or t.accent
							entry[1].FillColor = col
							entry[1].OutlineColor = col
							entry[2].Enabled = true
							local nl, dl = entry[2]:FindFirstChildOfClass("TextLabel"), entry[2]:FindFirstChild("TextLabel", true)
							if nl then
								nl.Text = State.showNames and plr.Name or (role == "KILLER" and "KILLER" or "")
								nl.TextColor3 = col
							end
							local second = entry[2]:GetChildren()[2]
							if second and second:IsA("TextLabel") then
								second.Text = State.showDistance and (math.floor(dist) .. " m") or ""
							end
						end
					else
						destroyESP(plr)
					end
				else
					destroyESP(plr)
				end
			end
		end
	end
end)

--=============================================================
--  DANGER RING + ALERT
--=============================================================
local ringDraw
if Drawing then
	ringDraw = Drawing.new("Circle")
	ringDraw.Thickness = 2
	ringDraw.Filled = false
	ringDraw.Visible = false
end

RunService.RenderStepped:Connect(function()
	local killer = getKiller()
	local lchar = LocalPlayer.Character
	local lroot = lchar and lchar:FindFirstChild("HumanoidRootPart")

	if not killer or not killer.Character or not lroot then
		if ringDraw then ringDraw.Visible = false end
		alertStroke.Thickness = 0
		return
	end

	local kroot = killer.Character:FindFirstChild("HumanoidRootPart")
	if not kroot then return end

	local dist = (kroot.Position - lroot.Position).Magnitude
	local intensity = clamp(1 - dist / State.ringRange, 0, 1)

	if ringDraw then
		local pos, onScreen = Camera:WorldToViewportPoint(kroot.Position)
		if State.ring and onScreen and dist <= State.ringRange then
			ringDraw.Position = Vector2.new(pos.X, pos.Y)
			ringDraw.Radius = 26 + intensity * 26
			ringDraw.Color = Color3.fromRGB(255, math.floor(200 - intensity * 170), math.floor(180 - intensity * 150))
			ringDraw.Transparency = 0.25 + (1 - intensity) * 0.5
			ringDraw.Visible = true
		else
			ringDraw.Visible = false
		end
	end

	if State.alert then
		alertStroke.Thickness = math.floor(intensity * 6)
		alertStroke.Transparency = 0.35 + (1 - intensity) * 0.55
	else
		alertStroke.Thickness = 0
	end
end)

--=============================================================
--  AUTO PROMPT
--=============================================================
task.spawn(function()
	while true do
		task.wait(jitter(0.16, 0.14))
		if State.autoPrompt then
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local best, bestDist
				for _, obj in ipairs(Workspace:GetDescendants()) do
					if obj:IsA("ProximityPrompt") and obj.Enabled then
						local part = obj.Parent
						if part and part:IsA("BasePart") then
							local d = (part.Position - root.Position).Magnitude
							if d <= State.promptRange and (not bestDist or d < bestDist) then
								best, bestDist = obj, d
							end
						end
					end
				end
				if best then pcall(fireproximityprompt, best) end
			end
		end
	end
end)

--=============================================================
--  ANTI-AFK + STATUS
--=============================================================
LocalPlayer.Idled:Connect(function()
	if not State.antiAfk then return end
	local vu = game:GetService("VirtualUser")
	vu:CaptureController()
	vu:ClickButton2(Vector2.new())
end)

local frames, fpsClock = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	if os.clock() - fpsClock >= 1 then
		State.fps = frames
		frames, fpsClock = 0, os.clock()
	end
end)

task.spawn(function()
	while task.wait(0.5) do
		local ping = "—"
		pcall(function()
			ping = tostring(math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()))
		end)
		local killer = getKiller()
		local lchar = LocalPlayer.Character
		local lroot = lchar and lchar:FindFirstChild("HumanoidRootPart")
		local kdist = "—"
		if killer and killer.Character and lroot then
			local kroot = killer.Character:FindFirstChild("HumanoidRootPart")
			if kroot then kdist = math.floor((kroot.Position - lroot.Position).Magnitude) .. "m" end
		end
		statusLbl.Text = string.format(
			"role: %s   players: %d   killer: %s   ping: %s   fps: %d",
			getRole(LocalPlayer), #Players:GetPlayers(), kdist, ping, State.fps
		)
	end
end)

--=============================================================
--  START
--=============================================================
for i, p in ipairs(pages) do
	p.Visible = (i == 1)
	tabButtons[i].TextColor3 = (i == 1) and Themes[State.theme].accent or Color3.fromRGB(165, 165, 175)
end

main.Visible = true
TweenService:Create(blur, TweenInfo.new(0.25), { Size = 14 }):Play()

print("[shine] Bite by Daylight loaded · Alt — меню")
