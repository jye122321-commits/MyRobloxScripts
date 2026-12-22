--[[
	FlyGui (คริสตัล) — LocalScript ไฟล์เดียวจบ (ฉบับปรับปรุง & แก้บั๊กแล้ว)
	วางไฟล์นี้ใน StarterPlayer > StarterPlayerScripts แล้วตั้งชื่อว่า "FlyGui"

	วิธีใช้:
	  • แตะปุ่มคริสตัล = เปิด/ปิดแผงเต็ม
	  • กดค้างที่ปุ่มคริสตัล (ประมาณ 0.45 วินาที) = เปิด/ปิดหน้าต่างลัด (mini)
	  • ลากปุ่มคริสตัล = ย้ายตำแหน่ง (แผงและหน้าต่างลัดจะตามไปด้วย)
	  • หน้าต่างลัด: ลากแถบหัวเรื่องเพื่อย้าย, กด × เพื่อปิด, กดปุ่มเพื่อสั่งงานได้ทันที
	  • ปุ่ม F = เปิด/ปิดโหมดบิน

	หมายเหตุ:
	  • สคริปต์ทำงานฝั่ง client เท่านั้น (ไม่กระทบผู้เล่นคนอื่น)
	  • ถ้าเกมมี anti-cheat ฝั่ง server ที่ตรวจ CFrame/ความเร็ว ต้องให้แอดมินอนุญาตก่อน
	  • จุดวาร์ปเก็บในหน่วยความจำของ client เท่านั้น (ออกเกมแล้วหาย)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local UDim2New = UDim2.new
local HALF = UDim.new(0.5, 0)
local FONT = Enum.Font.SourceSansBold
local ALIGN_LEFT = Enum.TextXAlignment.Left
local ALIGN_RIGHT = Enum.TextXAlignment.Right

local FLY_SPEED_MIN, FLY_SPEED_MAX = 10, 250
local TOGGLE_SIZE = 56
local PANEL_WIDTH = 220
local TAB_HEIGHT = 34
local CONTENT_HEIGHT = 172
local PANEL_HEIGHT = TAB_HEIGHT + CONTENT_HEIGHT
local WARP_OFFSET = 4 -- ระยะด้านหลังเป้าหมาย (studs)
local WARP_COOLDOWN = 0.5
local HOLD_TIME = 0.45 -- กดค้างปุ่มคริสตัลกี่วินาทีถึงเปิดหน้าต่างลัด
local DRAG_THRESHOLD = 8
local TOP_MARGIN = 52

local MINI_WIDTH = 158
local MINI_HEADER = 26
local MINI_TOP = 6
local MINI_ROW = 26
local MINI_GAP = 3
local MINI_BOTTOM = 6

local ACCENT = Color3.fromRGB(88, 166, 255)
local SUCCESS = Color3.fromRGB(80, 220, 140)
local BG = Color3.fromRGB(24, 26, 33)
local SURFACE = Color3.fromRGB(40, 44, 56)
local TRACK = Color3.fromRGB(78, 82, 98)
local TEXT = Color3.fromRGB(235, 238, 245)
local MUTED = Color3.fromRGB(150, 156, 172)
local WHITE = Color3.new(1, 1, 1)
local FAST_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local WARP_COLOR_FROM = Color3.fromRGB(170, 120, 255)
local WARP_COLOR_TO = Color3.fromRGB(120, 180, 255)
local FLASH_COLOR = Color3.fromRGB(140, 125, 255)

--===== ตัวช่วยสร้าง GUI =====

local function make(className, props, parent)
	local obj = Instance.new(className)
	if obj:IsA("GuiObject") then
		obj.BorderSizePixel = 0
	end
	if obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton") then
		obj.Font = FONT
		obj.TextColor3 = TEXT
		obj.TextSize = 16
		obj.BackgroundTransparency = props.BackgroundColor3 and 0 or 1
		if obj:IsA("TextButton") then
			obj.AutoButtonColor = false
		end
	end
	for key, value in pairs(props) do
		obj[key] = value
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function round(obj, radius)
	make("UICorner", { CornerRadius = radius or UDim.new(0, 8) }, obj)
	return obj
end

local function isPress(input)
	local inputType = input.UserInputType
	return inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch
end

-- ผูกการกด/ลาก/ปล่อย บนปุ่มหรือกรอบ (รองรับทั้งเมาส์และนิ้ว)
local function bindPress(gui, onDown, onMove, onUp)
	local activeInput = nil
	local moveConn = nil

	gui.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		activeInput = input
		if onDown then
			onDown(input)
		end

		if onMove and not moveConn then
			moveConn = UserInputService.InputChanged:Connect(function(changed)
				if not activeInput then
					return
				end
				local sameInput = changed == activeInput
				local mouseDrag = changed.UserInputType == Enum.UserInputType.MouseMovement
					and activeInput.UserInputType == Enum.UserInputType.MouseButton1
				if sameInput or mouseDrag then
					onMove(changed)
				end
			end)
		end

		local released = false
		local endConn = nil
		endConn = UserInputService.InputEnded:Connect(function(ended)
			if released or ended ~= activeInput then
				return
			end
			released = true
			endConn:Disconnect()
			if moveConn then
				moveConn:Disconnect()
				moveConn = nil
			end
			activeInput = nil
			if onUp then
				onUp(ended)
			end
		end)
	end)
end

local function getHumanoid()
	local character = localPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

--===== ข้อความสถานะ =====

local statusLabels = {}
local statusToken = 0

local function hint(parent, text, y)
	local label = make("TextLabel", {
		Text = text,
		TextSize = 15,
		TextColor3 = MUTED,
		Size = UDim2New(1, -20, 0, 20),
		Position = UDim2New(0, 10, 0, y),
	}, parent)
	statusLabels[label] = text
	return label
end

local function setStatus(text, color)
	statusToken = statusToken + 1
	local token = statusToken
	for label in pairs(statusLabels) do
		label.Text = text
		label.TextColor3 = color or TEXT
	end
	task.delay(2.5, function()
		if statusToken ~= token then
			return
		end
		for label, defaultText in pairs(statusLabels) do
			label.Text = defaultText
			label.TextColor3 = MUTED
		end
	end)
end

--===== สวิตช์เปิด/ปิด และสไลเดอร์ =====

local function makeSwitch(parent, labelText, y, callback)
	make("TextLabel", {
		Text = labelText,
		TextSize = 16,
		TextXAlignment = ALIGN_LEFT,
		Position = UDim2New(0, 14, 0, y),
		Size = UDim2New(1, -80, 0, 24),
	}, parent)
	local button = round(make("TextButton", {
		Text = "",
		BackgroundColor3 = TRACK,
		Size = UDim2New(0, 46, 0, 24),
		Position = UDim2New(1, -60, 0, y),
	}, parent), HALF)
	local knob = round(make("Frame", {
		Size = UDim2New(0, 18, 0, 18),
		Position = UDim2New(0, 3, 0.5, -9),
		BackgroundColor3 = WHITE,
	}, button), HALF)
	local state = false
	local function setState(on, fire)
		state = on and true or false
		TweenService:Create(button, FAST_TWEEN, { BackgroundColor3 = state and ACCENT or TRACK }):Play()
		TweenService:Create(knob, FAST_TWEEN, { Position = UDim2New(0, state and 25 or 3, 0.5, -9) }):Play()
		if fire and callback then
			callback(state)
		end
	end
	button.Activated:Connect(function()
		setState(not state, true)
	end)
	return setState
end

local function makeSlider(parent, y, labelText, minValue, maxValue, value, onChanged)
	make("TextLabel", {
		Text = labelText,
		TextColor3 = MUTED,
		TextXAlignment = ALIGN_LEFT,
		Position = UDim2New(0, 14, 0, y),
		Size = UDim2New(0, 120, 0, 18),
	}, parent)
	local valueLabel = make("TextLabel", {
		TextSize = 18,
		TextColor3 = ACCENT,
		TextXAlignment = ALIGN_RIGHT,
		Position = UDim2New(1, -74, 0, y),
		Size = UDim2New(0, 60, 0, 18),
	}, parent)
	local hit = make("Frame", {
		Size = UDim2New(1, -46, 0, 22),
		Position = UDim2New(0, 23, 0, y + 22),
		BackgroundTransparency = 1,
		Active = true,
	}, parent)
	local track = round(make("Frame", {
		Size = UDim2New(1, 0, 0, 6),
		Position = UDim2New(0, 0, 0.5, -3),
		BackgroundColor3 = SURFACE,
	}, hit), UDim.new(0, 3))
	local fill = round(make("Frame", { BackgroundColor3 = ACCENT }, track), UDim.new(0, 3))
	local knob = round(make("Frame", {
		Size = UDim2New(0, 18, 0, 18),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
	}, hit), HALF)

	local current = value
	local function setValue(newValue)
		current = math.clamp(newValue, minValue, maxValue)
		local alpha = 0
		if maxValue > minValue then
			alpha = (current - minValue) / (maxValue - minValue)
		end
		fill.Size = UDim2New(alpha, 0, 1, 0)
		knob.Position = UDim2New(alpha, -9, 0.5, -9)
		valueLabel.Text = tostring(math.floor(current + 0.5))
	end
	local function updateFromInput(input)
		local width = math.max(hit.AbsoluteSize.X, 1)
		local alpha = math.clamp((input.Position.X - hit.AbsolutePosition.X) / width, 0, 1)
		setValue(math.floor(minValue + (maxValue - minValue) * alpha + 0.5))
		if onChanged then
			onChanged(current)
		end
	end
	bindPress(hit, updateFromInput, updateFromInput, nil)
	setValue(value)
	return setValue
end

--===== ล้าง GUI เก่า (ถ้ารันซ้ำ) =====

for _, oldName in ipairs({ "FlyGui", "FlyGuiWarpFx" }) do
	local old = playerGui:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end

--===== Effect ตอนวาร์ป: แฟลชจอ + ลำแสง =====

local warpFxGui = make("ScreenGui", {
	Name = "FlyGuiWarpFx",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 100,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local warpFlash = make("Frame", {
	Name = "Flash",
	Size = UDim2New(1, 0, 1, 0),
	BackgroundColor3 = FLASH_COLOR,
	BackgroundTransparency = 1,
	Active = false,
	Visible = false,
}, warpFxGui)

local flashToken = 0
local flashTween = nil

local function playScreenFlash()
	flashToken = flashToken + 1
	local token = flashToken
	if flashTween then
		flashTween:Cancel()
	end
	warpFlash.BackgroundTransparency = 1
	warpFlash.Visible = true
	flashTween = TweenService:Create(warpFlash, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.45,
	})
	flashTween:Play()
	task.delay(0.09, function()
		if token ~= flashToken then
			return
		end
		flashTween = TweenService:Create(warpFlash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		})
		flashTween:Play()
		task.delay(0.5, function()
			if token == flashToken then
				warpFlash.Visible = false
			end
		end)
	end)
end

local function spawnWarpBeam(position, color, withLight)
	local beam = Instance.new("Part")
	beam.Name = "WarpBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.25
	beam.Size = Vector3.new(6, 30, 6)
	beam.CFrame = CFrame.new(position + Vector3.new(0, 12, 0))
	beam.Parent = workspace

	local light = nil
	if withLight then
		light = Instance.new("PointLight")
		light.Color = color
		light.Range = 24
		light.Brightness = 8
		light.Parent = beam
	end

	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(beam, info, { Size = Vector3.new(0.5, 38, 0.5), Transparency = 1 }):Play()
	if light then
		TweenService:Create(light, info, { Brightness = 0 }):Play()
	end
	Debris:AddItem(beam, 0.7)
end

local function playWarpEffect(fromPosition, toPosition)
	playScreenFlash()
	spawnWarpBeam(fromPosition, WARP_COLOR_FROM, false)
	spawnWarpBeam(toPosition, WARP_COLOR_TO, true)
end

--===== ตัวแปรสถานะที่ใช้ร่วมกัน =====

local flyState = { active = false, speed = 60, up = false, down = false }
local startFly, stopFly, syncFlyUi, toggleFly, toggleMini
local refreshMini = function() end
local warpTarget = nil

--===== สร้างหน้าจอหลัก + ปุ่มคริสตัล =====

local screenGui = make("ScreenGui", {
	Name = "FlyGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local toggleHolder = make("Frame", {
	Size = UDim2New(0, TOGGLE_SIZE, 0, TOGGLE_SIZE),
	Position = UDim2New(0, 16, 0.35, 0),
	BackgroundTransparency = 1,
}, screenGui)

local crystalButton = round(make("TextButton", {
	Text = "",
	TextSize = 26,
	BackgroundColor3 = BG,
	Size = UDim2New(1, 0, 1, 0),
}, toggleHolder), HALF)
make("UIAspectRatioConstraint", { AspectRatio = 1 }, crystalButton)
local crystalStroke = make("UIStroke", {
	Color = TRACK,
	Thickness = 2.5,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, crystalButton)

-- ไอคอนคริสตัล
do
	local palette = {
		a = Color3.fromRGB(95, 39, 125),
		b = Color3.fromRGB(149, 77, 187),
		c = Color3.fromRGB(190, 149, 212),
		d = Color3.fromRGB(207, 178, 221),
		e = Color3.fromRGB(220, 199, 230),
		r = Color3.fromRGB(226, 6, 39),
		s = Color3.fromRGB(183, 5, 32),
	}
	local rows = {
		"....b.....",
		"...beb....",
		".aacecba..",
		".abcdccb..",
		"bccrsddca.",
		"ceercrrdba",
		"bcccccdca.",
		".bcdrrcb..",
		".abcdcbb..",
		"...aba....",
	}
	local grid = #rows
	local icon = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2New(0, 34, 0, 34),
		Position = UDim2New(0.5, -17, 0.5, -17),
	}, crystalButton)
	for y, row in ipairs(rows) do
		local x = 1
		while x <= grid do
			local ch = row:sub(x, x)
			if ch ~= "." then
				local x2 = x
				while x2 < grid and row:sub(x2 + 1, x2 + 1) == ch do
					x2 = x2 + 1
				end
				make("Frame", {
					BackgroundColor3 = palette[ch],
					Position = UDim2New((x - 1) / grid, 0, (y - 1) / grid, 0),
					Size = UDim2New((x2 - x + 1) / grid, 0, 1 / grid, 0),
				}, icon)
				x = x2 + 1
			else
				x = x + 1
			end
		end
	end
end

--===== แผงเต็ม (แท็บต่าง ๆ) =====

local panel = round(make("Frame", {
	Name = "Panel",
	Size = UDim2New(0, PANEL_WIDTH, 0, PANEL_HEIGHT),
	BackgroundColor3 = BG,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 2,
}, toggleHolder), UDim.new(0, 12))

local content = make("Frame", {
	Size = UDim2New(1, 0, 0, CONTENT_HEIGHT),
	Position = UDim2New(0, 0, 0, TAB_HEIGHT),
	BackgroundTransparency = 1,
}, panel)

local tabButtons = {}
local tabFrames = {}

local function selectTab(name)
	for key, button in pairs(tabButtons) do
		local on = key == name
		tabFrames[key].Visible = on
		button.BackgroundColor3 = on and ACCENT or SURFACE
		button.TextColor3 = on and TEXT or MUTED
	end
end

for i, entry in ipairs({ { "fly", "✈" }, { "warp", "🌀" }, { "walk", "🚶" }, { "points", "📍" }, { "misc", "🛠" } }) do
	local key = entry[1]
	tabButtons[key] = round(make("TextButton", {
		Text = entry[2],
		BackgroundColor3 = SURFACE,
		Size = UDim2New(0.2, -6, 0, 24),
		Position = UDim2New((i - 1) * 0.2, 3, 0, 5),
	}, panel))
	tabFrames[key] = make("Frame", {
		Size = UDim2New(1, 0, 1, 0),
		BackgroundTransparency = 1,
	}, content)
	tabButtons[key].Activated:Connect(function()
		selectTab(key)
	end)
end

local function positionPanel()
	local viewport = screenGui.AbsoluteSize
	local pos = toggleHolder.AbsolutePosition
	local x = 0
	if pos.X + PANEL_WIDTH > viewport.X then
		x = TOGGLE_SIZE - PANEL_WIDTH
	end
	local y = 0
	if pos.Y + TOGGLE_SIZE / 2 > viewport.Y / 2 then
		y = -(PANEL_HEIGHT + 8)
	else
		y = TOGGLE_SIZE + 8
	end
	panel.Position = UDim2New(0, x, 0, y)
end

--===== ฟังก์ชันวาร์ป =====

local warpLocked = false

local function teleport(cframe)
	if warpLocked then
		return false
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = getHumanoid()
	if not root or not humanoid or humanoid.Health <= 0 then
		setStatus("❌ ตัวละครคุณยังไม่พร้อม")
		return false
	end
	warpLocked = true
	task.delay(WARP_COOLDOWN, function()
		warpLocked = false
	end)
	local fromPosition = root.Position
	character:PivotTo(cframe)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	playWarpEffect(fromPosition, cframe.Position)
	return true
end

--===== แท็บ: บิน =====

local flyTab = tabFrames.fly
local flyToggle

flyToggle = makeSwitch(flyTab, "เปิดบิน", 10, function(on)
	if on then
		startFly()
	else
		stopFly()
	end
end)

makeSlider(flyTab, 46, "ความเร็วบิน", FLY_SPEED_MIN, FLY_SPEED_MAX, flyState.speed, function(value)
	flyState.speed = value
end)

for i, entry in ipairs({ { "▲ ขึ้น", "up" }, { "▼ ลง", "down" } }) do
	local button = round(make("TextButton", {
		Text = entry[1],
		TextSize = 18,
		BackgroundColor3 = SURFACE,
		Size = UDim2New(0, 92, 0, 28),
		Position = UDim2New(0, i == 1 and 14 or 114, 0, 104),
	}, flyTab))
	bindPress(button, function()
		flyState[entry[2]] = true
		button.BackgroundColor3 = ACCENT
	end, nil, function()
		flyState[entry[2]] = false
		button.BackgroundColor3 = SURFACE
	end)
end

--===== แท็บ: วาร์ป =====

local warpTab = tabFrames.warp

local searchBox = round(make("TextBox", {
	PlaceholderText = "🔍 ค้นหาชื่อ",
	PlaceholderColor3 = MUTED,
	Text = "",
	ClearTextOnFocus = false,
	BackgroundColor3 = SURFACE,
	Size = UDim2New(1, -20, 0, 26),
	Position = UDim2New(0, 10, 0, 4),
}, warpTab))

local playerList = make("ScrollingFrame", {
	Size = UDim2New(1, -20, 0, 108),
	Position = UDim2New(0, 10, 0, 36),
	BackgroundTransparency = 1,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = TRACK,
	CanvasSize = UDim2New(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, warpTab)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, playerList)

local playerEmpty = make("TextLabel", {
	TextColor3 = MUTED,
	Size = UDim2New(1, -20, 0, 108),
	Position = UDim2New(0, 10, 0, 36),
	Visible = false,
}, warpTab)

hint(warpTab, "แตะชื่อ=วาร์ป · 👁=ส่อง", 148)

local spectating, spectateConn = nil, nil
local refreshPlayers

local function stopSpectating(silent)
	if spectateConn then
		spectateConn:Disconnect()
		spectateConn = nil
	end
	spectating = nil
	local camera = workspace.CurrentCamera
	local humanoid = getHumanoid()
	if camera and humanoid then
		camera.CameraSubject = humanoid
	end
	refreshPlayers()
	if not silent then
		setStatus("↩ กลับมาที่ตัวเองแล้ว", SUCCESS)
	end
end

local function spectatePlayer(player)
	if spectating == player then
		stopSpectating()
		return
	end
	local camera = workspace.CurrentCamera
	local targetHumanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not camera or not targetHumanoid then
		setStatus("❌ " .. player.DisplayName .. " ยังไม่โหลด")
		return
	end
	if spectateConn then
		spectateConn:Disconnect()
	end
	spectating = player
	camera.CameraSubject = targetHumanoid
	spectateConn = player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if spectating == player and humanoid and workspace.CurrentCamera then
			workspace.CurrentCamera.CameraSubject = humanoid
		end
	end)
	refreshPlayers()
	setStatus("👁 ส่อง " .. player.DisplayName, ACCENT)
end

local function warpToPlayer(player)
	if not player or not player.Parent then
		setStatus("❌ ผู้เล่นออกจากเกมแล้ว")
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		setStatus("❌ " .. player.DisplayName .. " ยังไม่โหลด")
		return
	end
	if teleport(root.CFrame * CFrame.new(0, 0, WARP_OFFSET)) then
		setStatus("✅ วาร์ปหา " .. player.DisplayName, SUCCESS)
	end
end

refreshPlayers = function()
	for _, child in ipairs(playerList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local keyword = searchBox.Text:lower():match("^%s*(.-)%s*$")
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer
			and (keyword == ""
				or player.Name:lower():find(keyword, 1, true)
				or player.DisplayName:lower():find(keyword, 1, true)) then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	for i, player in ipairs(list) do
		local row = round(make("TextButton", {
			Text = "",
			BackgroundColor3 = SURFACE,
			Size = UDim2New(1, -6, 0, 34),
			LayoutOrder = i,
		}, playerList))
		round(make("ImageLabel", {
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=48&h=48",
			BackgroundColor3 = TRACK,
			Size = UDim2New(0, 26, 0, 26),
			Position = UDim2New(0, 6, 0.5, -13),
		}, row), HALF)
		make("TextLabel", {
			Text = player.DisplayName,
			TextXAlignment = ALIGN_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2New(0, 38, 0, 2),
			Size = UDim2New(1, -102, 0, 16),
		}, row)
		make("TextLabel", {
			Text = "@" .. player.Name,
			Font = Enum.Font.SourceSans,
			TextSize = 13,
			TextColor3 = MUTED,
			TextXAlignment = ALIGN_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2New(0, 38, 0, 17),
			Size = UDim2New(1, -102, 0, 14),
		}, row)
		local eyeButton = round(make("TextButton", {
			Text = "👁",
			TextSize = 15,
			BackgroundColor3 = spectating == player and ACCENT or BG,
			Size = UDim2New(0, 26, 0, 26),
			Position = UDim2New(1, -62, 0.5, -13),
		}, row))
		make("TextLabel", {
			Text = "🌀",
			Position = UDim2New(1, -32, 0, 0),
			Size = UDim2New(0, 26, 1, 0),
		}, row)
		row.Activated:Connect(function()
			warpToPlayer(player)
		end)
		eyeButton.Activated:Connect(function()
			spectatePlayer(player)
		end)
	end
	playerEmpty.Text = keyword ~= "" and "ไม่เจอผู้เล่น" or "ไม่มีผู้เล่นคนอื่น"
	playerEmpty.Visible = #list == 0
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refreshPlayers)

Players.PlayerAdded:Connect(function()
	refreshPlayers()
	refreshMini()
end)

Players.PlayerRemoving:Connect(function(player)
	if player == spectating then
		stopSpectating(true)
		setStatus("👁 ผู้เล่นที่ส่องอยู่ออกแล้ว")
	end
	if player == warpTarget then
		warpTarget = nil
		refreshMini()
	end
	task.defer(refreshPlayers)
end)

refreshPlayers()

--===== แท็บ: เดิน =====

local walkTab = tabFrames.walk
local walkSpeedOn, jumpPowerOn, airJump = false, false, false
local targetWalkSpeed, targetJumpPower = 16, 50
local originalWalkSpeed, originalJumpPower, originalUseJumpPower, originalJumpHeight = 16, 50, true, 7.2

local walkSlider
local jumpSlider

walkSlider = makeSlider(walkTab, 4, "ความเร็วเดิน", 0, 200, targetWalkSpeed, function(value)
	if not walkSpeedOn then
		local humanoid = getHumanoid()
		if humanoid then
			originalWalkSpeed = humanoid.WalkSpeed
		end
	end
	targetWalkSpeed = value
	walkSpeedOn = true
	refreshMini()
end)

jumpSlider = makeSlider(walkTab, 52, "พลังกระโดด", 20, 300, targetJumpPower, function(value)
	if not jumpPowerOn then
		local humanoid = getHumanoid()
		if humanoid then
			originalJumpPower = humanoid.JumpPower
			originalUseJumpPower = humanoid.UseJumpPower
			originalJumpHeight = humanoid.JumpHeight
		end
	end
	targetJumpPower = value
	jumpPowerOn = true
end)

makeSwitch(walkTab, "♾ กระโดดกลางอากาศ", 102, function(on)
	airJump = on
end)

local resetWalkButton = round(make("TextButton", {
	Text = "↺ รีเซ็ตเป็นค่าเดิม",
	BackgroundColor3 = SURFACE,
	Size = UDim2New(1, -28, 0, 28),
	Position = UDim2New(0, 14, 0, 136),
}, walkTab))

resetWalkButton.Activated:Connect(function()
	local humanoid = getHumanoid()
	if humanoid then
		humanoid.WalkSpeed = originalWalkSpeed
		humanoid.UseJumpPower = originalUseJumpPower
		humanoid.JumpPower = originalJumpPower
		humanoid.JumpHeight = originalJumpHeight
	end
	walkSpeedOn, jumpPowerOn = false, false
	targetWalkSpeed, targetJumpPower = originalWalkSpeed, originalJumpPower
	walkSlider(originalWalkSpeed)
	jumpSlider(originalJumpPower)
	refreshMini()
end)

local function changeWalkSpeed(delta)
	local humanoid = getHumanoid()
	if not humanoid then
		setStatus("❌ ตัวละครคุณยังไม่พร้อม")
		return
	end
	if not walkSpeedOn then
		originalWalkSpeed = humanoid.WalkSpeed
		targetWalkSpeed = originalWalkSpeed
	end
	targetWalkSpeed = math.clamp(targetWalkSpeed + delta, 0, 200)
	walkSpeedOn = true
	humanoid.WalkSpeed = targetWalkSpeed
	walkSlider(targetWalkSpeed)
	refreshMini()
end

local function bindCharacterStats()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if not walkSpeedOn then
		originalWalkSpeed = humanoid.WalkSpeed
		targetWalkSpeed = originalWalkSpeed
		walkSlider(originalWalkSpeed)
	else
		humanoid.WalkSpeed = targetWalkSpeed
	end
	if not jumpPowerOn then
		originalJumpPower = humanoid.JumpPower
		originalUseJumpPower = humanoid.UseJumpPower
		originalJumpHeight = humanoid.JumpHeight
		targetJumpPower = originalJumpPower
		jumpSlider(originalJumpPower)
	else
		humanoid.UseJumpPower = true
		humanoid.JumpPower = targetJumpPower
	end
	refreshMini()
end

RunService.Heartbeat:Connect(function()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if walkSpeedOn and humanoid.WalkSpeed ~= targetWalkSpeed then
		humanoid.WalkSpeed = targetWalkSpeed
	end
	if jumpPowerOn then
		if not humanoid.UseJumpPower then
			humanoid.UseJumpPower = true
		end
		if humanoid.JumpPower ~= targetJumpPower then
			humanoid.JumpPower = targetJumpPower
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if not airJump or flyState.active then
		return
	end
	local humanoid = getHumanoid()
	if humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

--===== แท็บ: จุดวาร์ป =====

local pointsTab = tabFrames.points
local savedPoints = {}
local pointCounter = 0

local pointNameBox = round(make("TextBox", {
	PlaceholderText = "ตั้งชื่อจุด",
	PlaceholderColor3 = MUTED,
	Text = "",
	ClearTextOnFocus = false,
	BackgroundColor3 = SURFACE,
	Size = UDim2New(1, -90, 0, 26),
	Position = UDim2New(0, 10, 0, 4),
}, pointsTab))

local savePointButton = round(make("TextButton", {
	Text = "＋ เซฟ",
	BackgroundColor3 = ACCENT,
	Size = UDim2New(0, 64, 0, 26),
	Position = UDim2New(1, -74, 0, 4),
}, pointsTab))

local pointList = make("ScrollingFrame", {
	Size = UDim2New(1, -20, 0, 108),
	Position = UDim2New(0, 10, 0, 36),
	BackgroundTransparency = 1,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = TRACK,
	CanvasSize = UDim2New(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, pointsTab)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pointList)

local pointEmpty = make("TextLabel", {
	Text = "ยังไม่มีจุดที่บันทึก",
	TextColor3 = MUTED,
	Size = UDim2New(1, -20, 0, 108),
	Position = UDim2New(0, 10, 0, 36),
}, pointsTab)

hint(pointsTab, "แตะชื่อจุดเพื่อวาร์ปกลับ", 148)

local function refreshPoints()
	for _, child in ipairs(pointList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	for i, point in ipairs(savedPoints) do
		local row = round(make("TextButton", {
			Text = "",
			BackgroundColor3 = SURFACE,
			Size = UDim2New(1, -6, 0, 30),
			LayoutOrder = i,
		}, pointList))
		make("TextLabel", {
			Text = "📍 " .. point.name,
			TextXAlignment = ALIGN_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2New(0, 10, 0, 0),
			Size = UDim2New(1, -52, 1, 0),
		}, row)
		local deleteButton = round(make("TextButton", {
			Text = "🗑",
			TextSize = 15,
			BackgroundColor3 = BG,
			Size = UDim2New(0, 26, 0, 24),
			Position = UDim2New(1, -32, 0.5, -12),
		}, row))
		row.Activated:Connect(function()
			if teleport(point.cframe) then
				setStatus("✅ ไปที่ " .. point.name, SUCCESS)
			end
		end)
		deleteButton.Activated:Connect(function()
			local index = table.find(savedPoints, point)
			if index then
				table.remove(savedPoints, index)
			end
			refreshPoints()
		end)
	end
	pointEmpty.Visible = #savedPoints == 0
end

savePointButton.Activated:Connect(function()
	local character = localPlayer.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		setStatus("❌ ตัวละครคุณยังไม่พร้อม")
		return
	end
	pointCounter = pointCounter + 1
	local name = pointNameBox.Text:match("^%s*(.-)%s*$")
	if name == "" then
		name = "จุด " .. pointCounter
	end
	table.insert(savedPoints, 1, { name = name, cframe = character:GetPivot() })
	pointNameBox.Text = ""
	refreshPoints()
	setStatus("✅ เซฟ " .. name, SUCCESS)
end)

refreshPoints()

--===== แท็บ: อื่น ๆ =====

local miscTab = tabFrames.misc

-- ทะลุกำแพง
local noclipConn, noclipParts = nil, {}
local noclipOn = false

local function setNoclip(on)
	if noclipConn then
		noclipConn:Disconnect()
		noclipConn = nil
	end
	if on then
		noclipOn = true
		noclipConn = RunService.Stepped:Connect(function()
			local character = localPlayer.Character
			if not character then
				return
			end
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					noclipParts[part] = true
					part.CanCollide = false
				end
			end
		end)
	else
		noclipOn = false
		for part in pairs(noclipParts) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		table.clear(noclipParts)
	end
	refreshMini()
end

local noclipSwitch = makeSwitch(miscTab, "👻 ทะลุกำแพง", 10, setNoclip)

-- แตะพื้นวาร์ป
local tapWarpOn = false
makeSwitch(miscTab, "🖱 แตะพื้นวาร์ป", 46, function(on)
	tapWarpOn = on
end)

-- สว่างทั้งแมพ (ใช้ PropertyChangedSignal แทน RenderStepped เพื่อลดภาระ CPU)
local LIGHT_PROPS = { "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient" }
local BRIGHT_AMBIENT = Color3.fromRGB(178, 178, 178)
local savedLighting = nil
local fullbrightConns = {}
local fullbrightOn = false
local applyingFullbright = false

local function applyFullbright()
	if not fullbrightOn or applyingFullbright then
		return
	end
	applyingFullbright = true
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.FogEnd = 1e6
	Lighting.GlobalShadows = false
	Lighting.Ambient = BRIGHT_AMBIENT
	Lighting.OutdoorAmbient = BRIGHT_AMBIENT
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Density = 0
		atmosphere.Haze = 0
	end
	applyingFullbright = false
end

local function clearFullbrightConns()
	for _, conn in ipairs(fullbrightConns) do
		conn:Disconnect()
	end
	table.clear(fullbrightConns)
end

local function setFullbright(on)
	clearFullbrightConns()
	if on then
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		savedLighting = {
			atmosphere = atmosphere,
			Density = atmosphere and atmosphere.Density,
			Haze = atmosphere and atmosphere.Haze,
		}
		for _, prop in ipairs(LIGHT_PROPS) do
			savedLighting[prop] = Lighting[prop]
		end
		fullbrightOn = true
		applyFullbright()
		for _, prop in ipairs(LIGHT_PROPS) do
			table.insert(fullbrightConns, Lighting:GetPropertyChangedSignal(prop):Connect(applyFullbright))
		end
		if atmosphere then
			table.insert(fullbrightConns, atmosphere:GetPropertyChangedSignal("Density"):Connect(applyFullbright))
			table.insert(fullbrightConns, atmosphere:GetPropertyChangedSignal("Haze"):Connect(applyFullbright))
		end
	else
		fullbrightOn = false
		if savedLighting then
			local saved = savedLighting
			savedLighting = nil
			for _, prop in ipairs(LIGHT_PROPS) do
				Lighting[prop] = saved[prop]
			end
			local atmosphere = saved.atmosphere
			if atmosphere and atmosphere.Parent then
				atmosphere.Density = saved.Density
				atmosphere.Haze = saved.Haze
			end
		end
	end
	refreshMini()
end

local fullbrightSwitch = makeSwitch(miscTab, "☀ สว่างทั้งแมพ", 82, setFullbright)

-- ซ่อนใต้แมพ
do
	local hideOn, hidePlatform, hideCF, hideSwitch = false, nil, nil, nil

	local function hideEnd(back)
		hideOn = false
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if back and hideCF and root then
			character:PivotTo(hideCF)
			root.AssemblyLinearVelocity = Vector3.zero
		end
		hideCF = nil
		if hidePlatform then
			hidePlatform:Destroy()
			hidePlatform = nil
		end
	end

	hideSwitch = makeSwitch(miscTab, "⬇ ซ่อนใต้แมพ", 118, function(on)
		if not on then
			hideEnd(true)
			setStatus("↩ กลับขึ้นมาแล้ว", SUCCESS)
			return
		end
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = getHumanoid()
		if not root or not humanoid or humanoid.Health <= 0 then
			setStatus("❌ ตัวละครคุณยังไม่พร้อม")
			hideSwitch(false, false)
			return
		end
		if flyState.active then
			stopFly()
		end
		local pos = root.Position
		local lowest = pos.Y
		for _, part in ipairs(workspace:GetDescendants()) do
			if part:IsA("BasePart") and not part:IsDescendantOf(character) then
				local bottom = part.Position.Y - part.Size.Magnitude / 2
				if bottom < lowest then
					lowest = bottom
				end
			end
		end
		local y = math.max(lowest - 150, workspace.FallenPartsDestroyHeight + 40)
		local target = Vector3.new(pos.X, y, pos.Z)
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.FilterDescendantsInstances = { character }
		if #workspace:GetPartBoundsInBox(CFrame.new(target), Vector3.new(80, 30, 80), overlapParams) > 0 then
			setStatus("❌ ไม่มีที่โล่งใต้แมพ")
			hideSwitch(false, false)
			return
		end
		hideCF = character:GetPivot()
		hidePlatform = make("Part", {
			Name = "HideFloor",
			Anchored = true,
			CanCollide = true,
			Size = Vector3.new(60, 2, 60),
			CFrame = CFrame.new(target),
			Transparency = 0.7,
			Color = SURFACE,
		}, workspace)
		character:PivotTo(CFrame.new(target + Vector3.new(0, 4, 0)) * (hideCF - hideCF.Position))
		root.AssemblyLinearVelocity = Vector3.zero
		hideOn = true
		setStatus("⬇ ซ่อนใต้แมพแล้ว", ACCENT)
	end)

	localPlayer.CharacterAdded:Connect(function()
		if hideOn then
			hideEnd(false)
			hideSwitch(false, false)
		end
	end)
end

make("TextLabel", {
	Text = "💡 เปิดแล้วแตะพื้นเพื่อวาร์ป",
	TextSize = 13,
	TextColor3 = MUTED,
	TextXAlignment = ALIGN_LEFT,
	Position = UDim2New(0, 14, 0, 148),
	Size = UDim2New(1, -28, 0, 18),
}, miscTab)

local function tapWarp(position)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	if not camera or not character then
		return
	end
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not hit then
		return
	end
	local pivot = character:GetPivot()
	teleport(CFrame.new(hit.Position + hit.Normal * 1.5 + Vector3.new(0, 3, 0)) * (pivot - pivot.Position))
end

--===== หน้าต่างลัด (mini) =====

local MINI_ROWS = 6
local MINI_HEIGHT = MINI_HEADER + MINI_TOP + MINI_ROWS * MINI_ROW + (MINI_ROWS - 1) * MINI_GAP + MINI_BOTTOM

local mini = round(make("Frame", {
	Name = "Mini",
	Size = UDim2New(0, MINI_WIDTH, 0, MINI_HEIGHT),
	Position = UDim2New(0, TOGGLE_SIZE + 8, 0, 0),
	BackgroundColor3 = BG,
	Visible = false,
	ZIndex = 3,
}, toggleHolder), UDim.new(0, 12))
make("UIStroke", {
	Color = TRACK,
	Thickness = 1,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, mini)

local miniHeader = make("Frame", {
	Size = UDim2New(1, -32, 0, MINI_HEADER),
	BackgroundTransparency = 1,
	Active = true,
}, mini)
make("TextLabel", {
	Text = "⚡ ลัดด่วน",
	TextSize = 14,
	TextColor3 = ACCENT,
	TextXAlignment = ALIGN_LEFT,
	Position = UDim2New(0, 10, 0, 0),
	Size = UDim2New(1, -10, 1, 0),
}, miniHeader)
local miniClose = round(make("TextButton", {
	Text = "×",
	TextSize = 18,
	BackgroundColor3 = SURFACE,
	Size = UDim2New(0, 24, 0, 24),
	Position = UDim2New(1, -28, 0, 1),
}, mini), UDim.new(0, 6))
miniClose.Activated:Connect(function()
	mini.Visible = false
end)

local function miniRow(index)
	return MINI_HEADER + MINI_TOP + (index - 1) * (MINI_ROW + MINI_GAP)
end

local function miniButton(index, text, callback)
	local button = round(make("TextButton", {
		Text = text,
		TextSize = 13,
		BackgroundColor3 = SURFACE,
		Size = UDim2New(1, -16, 0, MINI_ROW),
		Position = UDim2New(0, 8, 0, miniRow(index)),
	}, mini), UDim.new(0, 7))
	button.Activated:Connect(function()
		callback(button)
	end)
	return button
end

local function getOtherPlayers()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	return list
end

local function cycleWarpTarget()
	local list = getOtherPlayers()
	if #list == 0 then
		warpTarget = nil
	else
		local index = warpTarget and table.find(list, warpTarget) or 0
		warpTarget = list[(index % #list) + 1]
	end
	refreshMini()
end

local function warpToMiniTarget()
	if not warpTarget or not warpTarget.Parent then
		cycleWarpTarget()
	end
	if not warpTarget then
		setStatus("❌ ไม่มีผู้เล่นให้วาร์ป")
		return
	end
	warpToPlayer(warpTarget)
end

local miniFlyButton = miniButton(1, "✈ บิน: ปิด", function()
	toggleFly()
end)

local miniTargetButton = miniButton(2, "🎯 เพื่อน: ไม่มี", function()
	cycleWarpTarget()
end)

miniButton(3, "🌀 วาร์ปหาเพื่อน", function()
	warpToMiniTarget()
end)

local miniWalkRow = make("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2New(1, -16, 0, MINI_ROW),
	Position = UDim2New(0, 8, 0, miniRow(4)),
}, mini)
local miniMinus = round(make("TextButton", {
	Text = "−",
	TextSize = 18,
	BackgroundColor3 = SURFACE,
	Size = UDim2New(0, 34, 1, 0),
}, miniWalkRow), UDim.new(0, 7))
local miniSpeed = make("TextLabel", {
	Text = "🚶 16",
	TextSize = 13,
	Position = UDim2New(0, 38, 0, 0),
	Size = UDim2New(1, -78, 1, 0),
}, miniWalkRow)
local miniPlus = round(make("TextButton", {
	Text = "+",
	TextSize = 18,
	BackgroundColor3 = SURFACE,
	Size = UDim2New(0, 34, 1, 0),
	Position = UDim2New(1, -34, 0, 0),
}, miniWalkRow), UDim.new(0, 7))
miniMinus.Activated:Connect(function()
	changeWalkSpeed(-4)
end)
miniPlus.Activated:Connect(function()
	changeWalkSpeed(4)
end)

local miniNoclipButton = miniButton(5, "👻 ทะลุกำแพง: ปิด", function()
	noclipSwitch(not noclipOn, true)
end)

local miniBrightButton = miniButton(6, "☀ สว่างทั้งแมพ: ปิด", function()
	fullbrightSwitch(not fullbrightOn, true)
end)

refreshMini = function()
	if warpTarget and not warpTarget.Parent then
		warpTarget = nil
	end
	miniFlyButton.Text = "✈ บิน: " .. (flyState.active and "เปิด" or "ปิด")
	miniFlyButton.BackgroundColor3 = flyState.active and ACCENT or SURFACE

	miniTargetButton.Text = "🎯 เพื่อน: " .. (warpTarget and warpTarget.DisplayName or "ไม่มี")

	miniSpeed.Text = "🚶 " .. math.floor(targetWalkSpeed + 0.5)

	miniNoclipButton.Text = "👻 ทะลุกำแพง: " .. (noclipOn and "เปิด" or "ปิด")
	miniNoclipButton.BackgroundColor3 = noclipOn and ACCENT or SURFACE

	miniBrightButton.Text = "☀ สว่างทั้งแมพ: " .. (fullbrightOn and "เปิด" or "ปิด")
	miniBrightButton.BackgroundColor3 = fullbrightOn and ACCENT or SURFACE
end

local function positionMini()
	local viewport = screenGui.AbsoluteSize
	local holderAbs = toggleHolder.AbsolutePosition
	local x = holderAbs.X + TOGGLE_SIZE + 8
	if x + MINI_WIDTH > viewport.X - 4 then
		x = holderAbs.X - MINI_WIDTH - 8
	end
	if x < 4 then
		x = 4
	end
	local maxY = math.max(4, viewport.Y - MINI_HEIGHT - 4)
	local y = math.clamp(holderAbs.Y, math.min(TOP_MARGIN, maxY), maxY)
	mini.Position = UDim2New(0, x - holderAbs.X, 0, y - holderAbs.Y)
end

toggleMini = function()
	if mini.Visible then
		mini.Visible = false
		return
	end
	mini.Visible = true
	refreshMini()
	positionMini()
end

-- ลากหน้าต่างลัดได้ที่แถบหัวเรื่อง
local miniDrag = nil
bindPress(miniHeader, function(input)
	miniDrag = {
		pos = input.Position,
		offset = mini.Position,
		abs = mini.AbsolutePosition,
		moved = false,
	}
end, function(input)
	if not miniDrag then
		return
	end
	local delta = input.Position - miniDrag.pos
	if not miniDrag.moved then
		if delta.Magnitude < DRAG_THRESHOLD then
			return
		end
		miniDrag.moved = true
	end
	local viewport = screenGui.AbsoluteSize
	local abs = miniDrag.abs + delta
	abs = Vector2.new(
		math.clamp(abs.X, 4, math.max(4, viewport.X - MINI_WIDTH - 4)),
		math.clamp(abs.Y, 4, math.max(4, viewport.Y - MINI_HEIGHT - 4))
	)
	local shift = abs - miniDrag.abs
	mini.Position = UDim2New(
		miniDrag.offset.X.Scale, miniDrag.offset.X.Offset + shift.X,
		miniDrag.offset.Y.Scale, miniDrag.offset.Y.Offset + shift.Y
	)
end, function()
	miniDrag = nil
end)

--===== ปุ่มคริสตัล: แตะ = เปิดแผงเต็ม, กดค้าง = เปิดหน้าต่างลัด, ลาก = ย้ายตำแหน่ง =====

local crystalPress = nil
local holdToken = 0

bindPress(crystalButton, function(input)
	holdToken = holdToken + 1
	local token = holdToken
	crystalPress = {
		input = input,
		startPos = input.Position,
		startOffset = toggleHolder.Position,
		startAbs = toggleHolder.AbsolutePosition,
		moved = false,
		held = false,
	}
	task.delay(HOLD_TIME, function()
		local press = crystalPress
		if holdToken == token and press and press.input == input and not press.moved then
			press.held = true
			toggleMini()
		end
	end)
end, function(input)
	local press = crystalPress
	if not press then
		return
	end
	local delta = input.Position - press.startPos
	if not press.moved then
		if delta.Magnitude < DRAG_THRESHOLD then
			return
		end
		press.moved = true
		holdToken = holdToken + 1
	end
	local viewport = screenGui.AbsoluteSize
	local abs = press.startAbs + delta
	abs = Vector2.new(
		math.clamp(abs.X, 4, math.max(4, viewport.X - TOGGLE_SIZE - 4)),
		math.clamp(abs.Y, math.min(TOP_MARGIN, math.max(4, viewport.Y - TOGGLE_SIZE - 4)), math.max(4, viewport.Y - TOGGLE_SIZE - 4))
	)
	local shift = abs - press.startAbs
	toggleHolder.Position = UDim2New(
		press.startOffset.X.Scale, press.startOffset.X.Offset + shift.X,
		press.startOffset.Y.Scale, press.startOffset.Y.Offset + shift.Y
	)
	if panel.Visible then
		positionPanel()
	end
	if mini.Visible then
		positionMini()
	end
end, function()
	local press = crystalPress
	crystalPress = nil
	holdToken = holdToken + 1
	if not press or press.moved or press.held then
		return
	end
	panel.Visible = not panel.Visible
	if panel.Visible then
		positionPanel()
	end
end)

--===== ระบบบิน =====

local flyParts = nil
local flyControls = nil

task.spawn(function()
	local ok, controls = pcall(function()
		return require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)):GetControls()
	end)
	flyControls = ok and controls or nil
end)

local function isAnyKeyDown(...)
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	local keys = { ... }
	for _, key in ipairs(keys) do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

syncFlyUi = function()
	flyToggle(flyState.active, false)
	TweenService:Create(crystalStroke, FAST_TWEEN, { Color = flyState.active and SUCCESS or TRACK }):Play()
	refreshMini()
end

stopFly = function()
	local state = flyParts
	if state then
		state.conn:Disconnect()
		state.died:Disconnect()
		state.lv:Destroy()
		state.ao:Destroy()
		state.att:Destroy()
		if state.hum.Parent then
			state.hum.PlatformStand = false
			state.hum.AutoRotate = true
		end
		flyParts = nil
	end
	flyState.active = false
	syncFlyUi()
end

startFly = function()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = getHumanoid()
	if not root or not humanoid or humanoid.Health <= 0 then
		setStatus("❌ ตัวละครคุณยังไม่พร้อม")
		flyState.active = false
		syncFlyUi()
		return
	end
	flyState.active = true
	flyState.up = false
	flyState.down = false

	local att = make("Attachment", {}, root)
	local lv = make("LinearVelocity", {
		Attachment0 = att,
		MaxForce = math.huge,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		VectorVelocity = Vector3.zero,
	}, root)
	local ao = make("AlignOrientation", {
		Mode = Enum.OrientationAlignmentMode.OneAttachment,
		Attachment0 = att,
		MaxTorque = math.huge,
		Responsiveness = 40,
	}, root)
	humanoid.PlatformStand = true
	humanoid.AutoRotate = false

	local velocity, facing = Vector3.zero, Vector3.new(0, 0, -1)
	local state = { att = att, lv = lv, ao = ao, hum = humanoid }
	flyParts = state

	state.died = humanoid.Died:Connect(function()
		stopFly()
	end)

	state.conn = RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera or not root.Parent or humanoid.Health <= 0 then
			stopFly()
			return
		end
		local move = humanoid.MoveDirection
		if flyControls then
			local v = flyControls:GetMoveVector()
			move = camera.CFrame.RightVector * v.X + camera.CFrame.LookVector * -v.Z
		end
		local up = (flyState.up or isAnyKeyDown(Enum.KeyCode.Space, Enum.KeyCode.E)) and 1 or 0
		local down = (flyState.down or isAnyKeyDown(Enum.KeyCode.LeftShift, Enum.KeyCode.Q)) and 1 or 0
		local desired = move + Vector3.new(0, up - down, 0)
		if desired.Magnitude > 1 then
			desired = desired.Unit
		end
		velocity = velocity:Lerp(desired * flyState.speed, math.clamp(dt * 8, 0, 1))
		lv.VectorVelocity = velocity

		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.05 then
			facing = flat.Unit
		end
		local tilt = math.rad(35) * math.clamp(velocity:Dot(facing) / flyState.speed, 0, 1)
		ao.CFrame = CFrame.lookAt(Vector3.zero, facing) * CFrame.Angles(-tilt, 0, 0)
	end)

	syncFlyUi()
end

toggleFly = function()
	if flyState.active then
		stopFly()
	else
		startFly()
	end
end

--===== ปุ่มลัดคีย์บอร์ด + แตะพื้นวาร์ป =====

local activeTap = nil

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		toggleFly()
	elseif tapWarpOn and isPress(input) then
		activeTap = { input = input, pos = input.Position, time = os.clock() }
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if not activeTap or activeTap.input ~= input then
		return
	end
	local tap = activeTap
	activeTap = nil
	if (input.Position - tap.pos).Magnitude < 10 and os.clock() - tap.time < 0.35 then
		tapWarp(input.Position)
	end
end)

--===== เกิดใหม่ / เริ่มเกม =====

localPlayer.CharacterAdded:Connect(function(character)
	if flyState.active then
		stopFly()
	end
	if spectating then
		stopSpectating(true)
	end
	if noclipOn then
		noclipSwitch(false, true)
	else
		table.clear(noclipParts)
	end
	task.spawn(function()
		character:WaitForChild("Humanoid", 5)
		if localPlayer.Character == character then
			bindCharacterStats()
		end
	end)
end)

selectTab("fly")
refreshMini()

task.spawn(function()
	local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
	character:WaitForChild("Humanoid", 5)
	bindCharacterStats()
end)
