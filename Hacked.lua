-- FlyGui.client.lua
-- Modified from "Fly1_1Gui_crystal.lua" (LocalScript in StarterPlayer > StarterPlayerScripts)
--
-- What changed:
--   * Hit-box action removed: tap the ground to teleport (raycast hit test) is gone.
--   * Teleport particle effect removed; a Goku (Instant Transmission) sound plays instead.
--   * New quick menu: hold the H key to open a small popup window with buttons.
--   * All other original features are kept:
--     fly, warp to player / spectate, walk speed, jump power, air jump,
--     saved points, noclip, bright map, hide under map, status messages.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--===== Config =====
local FONT = Enum.Font.SourceSansBold
local TEXT_LEFT = Enum.TextXAlignment.Left
local TEXT_RIGHT = Enum.TextXAlignment.Right

local FLY_SPEED_MIN, FLY_SPEED_MAX = 10, 250
local FLY_SPEED_DEFAULT = 60
local TOGGLE_SIZE = 56
local PANEL_WIDTH = 220
local TAB_BAR_HEIGHT = 34
local BODY_HEIGHT = 172
local WARP_BEHIND_OFFSET = 4
local PANEL_HEIGHT = TAB_BAR_HEIGHT + BODY_HEIGHT
local TELEPORT_COOLDOWN = 0.5

local MENU_KEY = Enum.KeyCode.H -- hold this key to open the quick menu
local QUICK_WIDTH = 190

-- Goku "Instant Transmission" sound. Change this ID to use another sound.
local TELEPORT_SOUND_ID = "rbxassetid://4861638982"

local COLORS = {
	accent = Color3.fromRGB(88, 166, 255),
	success = Color3.fromRGB(80, 220, 140),
	bg = Color3.fromRGB(24, 26, 33),
	surface = Color3.fromRGB(40, 44, 56),
	track = Color3.fromRGB(78, 82, 98),
	text = Color3.fromRGB(235, 238, 245),
	muted = Color3.fromRGB(150, 156, 172),
	white = Color3.new(1, 1, 1),
}
local TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local HINT_WARP = "แตะชื่อ=วาร์ป · 👁=ส่อง"

--===== Helpers =====
local function new(className, props, parent)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextLabel") or inst:IsA("TextBox") or inst:IsA("TextButton") then
		inst.Font, inst.TextColor3, inst.TextSize = FONT, COLORS.text, 16
		inst.BackgroundTransparency = props.BackgroundColor3 and 0 or 1
		if inst:IsA("TextButton") then
			inst.AutoButtonColor = false
		end
	end
	for key, value in pairs(props) do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function round(inst, radius)
	new("UICorner", { CornerRadius = radius or UDim.new(0, 8) }, inst)
	return inst
end

-- Press / drag helper (mouse and touch)
local function bindPress(guiObject, onPress, onMove, onEnd)
	local activeInput
	guiObject.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeInput = input
			if onPress then
				onPress(input)
			end
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and activeInput == input then
					activeInput = nil
					if onEnd then
						onEnd()
					end
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if activeInput and onMove and (input == activeInput or (input.UserInputType == Enum.UserInputType.MouseMovement
			and activeInput.UserInputType == Enum.UserInputType.MouseButton1)) then
			onMove(input)
		end
	end)
end

local function getHumanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

--===== Status messages =====
local statusLabels, statusToken = {}, 0

local function createStatusLabel(parent, text, y)
	local label = new("TextLabel", {
		Text = text,
		TextSize = 15,
		TextColor3 = COLORS.muted,
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.new(0, 10, 0, y),
	}, parent)
	statusLabels[label] = text
	return label
end

local function setStatus(text, color)
	statusToken = statusToken + 1
	local token = statusToken
	for label in pairs(statusLabels) do
		label.Text, label.TextColor3 = text, color or COLORS.text
	end
	task.delay(2.5, function()
		if statusToken == token then
			for label, original in pairs(statusLabels) do
				label.Text, label.TextColor3 = original, COLORS.muted
			end
		end
	end)
end

--===== Controls: switch + slider =====
-- Returns setter(value, fireCallback)
local function createSwitch(parent, title, y, onChanged)
	new("TextLabel", {
		Text = title, TextSize = 16, TextXAlignment = TEXT_LEFT,
		Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -80, 0, 24),
	}, parent)
	local button = round(new("TextButton", {
		Text = "", BackgroundColor3 = COLORS.track,
		Size = UDim2.new(0, 46, 0, 24), Position = UDim2.new(1, -60, 0, y),
	}, parent), UDim.new(0.5, 0))
	local knob = round(new("Frame", {
		Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 3, 0.5, -9),
		BackgroundColor3 = COLORS.white,
	}, button), UDim.new(0.5, 0))
	local state = false
	local function set(value, fire)
		state = value and true or false
		TweenService:Create(button, TWEEN_INFO, { BackgroundColor3 = state and COLORS.accent or COLORS.track }):Play()
		TweenService:Create(knob, TWEEN_INFO, { Position = UDim2.new(0, state and 25 or 3, 0.5, -9) }):Play()
		if fire and onChanged then
			onChanged(state)
		end
	end
	button.Activated:Connect(function()
		set(not state, true)
	end)
	return set
end

-- Returns setter(value)
local function createSlider(parent, y, title, minimum, maximum, initial, onChanged)
	new("TextLabel", {
		Text = title, TextColor3 = COLORS.muted, TextXAlignment = TEXT_LEFT,
		Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(0, 120, 0, 18),
	}, parent)
	local valueLabel = new("TextLabel", {
		TextSize = 18, TextColor3 = COLORS.accent, TextXAlignment = TEXT_RIGHT,
		Position = UDim2.new(1, -74, 0, y), Size = UDim2.new(0, 60, 0, 18),
	}, parent)
	local track = new("Frame", {
		Size = UDim2.new(1, -46, 0, 22), Position = UDim2.new(0, 23, 0, y + 22),
		BackgroundTransparency = 1, Active = true,
	}, parent)
	local bar = round(new("Frame", {
		Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
		BackgroundColor3 = COLORS.track,
	}, track), UDim.new(0, 3))
	local fill = round(new("Frame", { BackgroundColor3 = COLORS.accent }, bar), UDim.new(0, 3))
	local knob = round(new("Frame", {
		Size = UDim2.new(0, 18, 0, 18), BackgroundColor3 = COLORS.white, ZIndex = 2,
	}, track), UDim.new(0.5, 0))
	local value
	local function set(v)
		value = math.clamp(v, minimum, maximum)
		local alpha = (value - minimum) / (maximum - minimum)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, -9, 0.5, -9)
		valueLabel.Text = tostring(math.floor(value + 0.5))
	end
	local function update(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		set(math.floor(minimum + (maximum - minimum) * alpha + 0.5))
		if onChanged then
			onChanged(value)
		end
	end
	bindPress(track, update, update)
	set(initial)
	return set
end

--===== Build GUI =====
local existingGui = playerGui:FindFirstChild("FlyGui")
if existingGui then
	existingGui:Destroy()
end

local screenGui = new("ScreenGui", {
	Name = "FlyGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

--===== Crystal button (drag handle + panel toggle) =====
local toggleFrame = new("Frame", {
	Size = UDim2.new(0, TOGGLE_SIZE, 0, TOGGLE_SIZE),
	Position = UDim2.new(0, 16, 0, 0.35, 0),
	BackgroundTransparency = 1,
}, screenGui)

local toggleButton = round(new("TextButton", {
	Text = "", TextSize = 26, BackgroundColor3 = COLORS.bg,
	Size = UDim2.new(1, 0, 1, 0),
}, toggleFrame), UDim.new(0.5, 0))
new("UIAspectRatioConstraint", { AspectRatio = 1 }, toggleButton)
local toggleStroke = new("UIStroke", {
	Color = COLORS.track, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, toggleButton)

-- Pixel-art crystal icon (same art as the original script)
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
	local gridSize = #rows
	local icon = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(0, 34, 0, 34),
		Position = UDim2.new(0.5, -17, 0.5, -17),
	}, toggleButton)
	for y, row in ipairs(rows) do
		local x = 1
		while x <= gridSize do
			local ch = row:sub(x, x)
			if ch ~= "." then
				local x2 = x
				while x2 < gridSize and row:sub(x2 + 1, x2 + 1) == ch do
					x2 = x2 + 1
				end
				new("Frame", {
					BackgroundColor3 = palette[ch],
					Position = UDim2.new((x - 1) / gridSize, 0, (y - 1) / gridSize, 0),
					Size = UDim2.new((x2 - x + 1) / gridSize, 0, 1 / gridSize, 0),
				}, icon)
				x = x2 + 1
			else
				x = x + 1
			end
		end
	end
end

--===== Main panel =====
local panel = round(new("Frame", {
	Size = UDim2.new(0, PANEL_WIDTH, 0, PANEL_HEIGHT),
	BackgroundColor3 = COLORS.bg,
	ClipsDescendants = true,
	Visible = false,
}, toggleFrame), UDim.new(0, 12))

local body = new("Frame", {
	Size = UDim2.new(1, 0, 0, BODY_HEIGHT),
	Position = UDim2.new(0, 0, 0, TAB_BAR_HEIGHT),
	BackgroundTransparency = 1,
}, panel)

-- Tab buttons + tab pages
local tabButtons, tabFrames = {}, {}
local function selectTab(name)
	for key, frame in pairs(tabFrames) do
		local active = key == name
		frame.Visible = active
		tabButtons[key].BackgroundColor3 = active and COLORS.accent or COLORS.surface
		tabButtons[key].TextColor3 = active and COLORS.text or COLORS.muted
	end
end

local TAB_LIST = { { "fly", "✈" }, { "warp", "🌀" }, { "walk", "🚶" }, { "points", "📍" }, { "misc", "🛠" } }
for i, tab in ipairs(TAB_LIST) do
	tabButtons[tab[1]] = round(new("TextButton", {
		Text = tab[2], BackgroundColor3 = COLORS.surface,
		Size = UDim2.new(0.2, -6, 0, 24),
		Position = UDim2.new((i - 1) * 0.2, 3, 0, 5),
	}, panel))
	tabFrames[tab[1]] = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
	}, body)
	tabButtons[tab[1]].Activated:Connect(function()
		selectTab(tab[1])
	end)
end

local positionQuickMenu = function() end
local quickMenu = nil

local function updatePanelPosition()
	local viewport, pos = screenGui.AbsoluteSize, toggleFrame.AbsolutePosition
	panel.Position = UDim2.new(
		0, pos.X + PANEL_WIDTH > viewport.X and TOGGLE_SIZE - PANEL_WIDTH or 0,
		0, pos.Y + TOGGLE_SIZE / 2 > viewport.Y / 2 and -(PANEL_HEIGHT + 8) or TOGGLE_SIZE + 8
	)
	if quickMenu and quickMenu.Visible then
		positionQuickMenu()
	end
end

--===== Shared state (declared early so tabs and quick menu can share it) =====
local flying = false
local flyHeldUp, flyHeldDown = false, false
local flySpeed = FLY_SPEED_DEFAULT
local noclipEnabled, brightEnabled, airJumpEnabled = false, false, false
local refreshQuick = function() end
local flySet, noclipSet, brightSet, airJumpSet
local startFlight, stopFlight, toggleFlight, savePoint, resetWalk

--===== Tab: Fly =====
local flyTab = tabFrames.fly

flySet = createSwitch(flyTab, "เปิดบิน", 10, function(on)
	if on then
		startFlight()
	else
		stopFlight()
	end
	flySet(flying)
end)

createSlider(flyTab, 46, "ความเร็วบิน", FLY_SPEED_MIN, FLY_SPEED_MAX, FLY_SPEED_DEFAULT, function(value)
	flySpeed = value
end)

for i, action in ipairs({
	{ "▲ ขึ้น", function(value) flyHeldUp = value end },
	{ "▼ ลง", function(value) flyHeldDown = value end },
}) do
	local button = round(new("TextButton", {
		Text = action[1], TextSize = 18, BackgroundColor3 = COLORS.surface,
		Size = UDim2.new(0, 92, 0, 28),
		Position = UDim2.new(0, i == 1 and 14 or 114, 0, 104),
	}, flyTab))
	bindPress(button, function()
		action[2](true)
		button.BackgroundColor3 = COLORS.accent
	end, nil, function()
		action[2](false)
		button.BackgroundColor3 = COLORS.surface
	end)
end

--===== Teleport (Goku sound instead of particle effect) =====
local teleportBusy = false

local function playTeleportSound(parent)
	local sound = Instance.new("Sound")
	sound.Name = "TeleportSound"
	sound.SoundId = TELEPORT_SOUND_ID
	sound.Volume = 1
	sound.Parent = parent or workspace
	sound:Play()
	Debris:AddItem(sound, 5)
end

local function teleport(cframe)
	if teleportBusy then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = getHumanoid()
	if not root or not humanoid or humanoid.Health <= 0 then
		setStatus("❌ ตัวละครคุณยังไม่พร้อม")
		return false
	end
	teleportBusy = true
	task.delay(TELEPORT_COOLDOWN, function()
		teleportBusy = false
	end)
	character:PivotTo(cframe)
	playTeleportSound(root)
	return true
end

--===== Tab: Warp (players + spectate) =====
local warpTab = tabFrames.warp

local warpSearchBox = round(new("TextBox", {
	PlaceholderText = "🔍 ค้นหาชื่อ", PlaceholderColor3 = COLORS.muted, Text = "",
	ClearTextOnFocus = false, BackgroundColor3 = COLORS.surface,
	Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 4),
}, warpTab))
local warpList = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 0, 108), Position = UDim2.new(0, 10, 0, 36),
	BackgroundTransparency = 1, ScrollBarThickness = 3, ScrollBarImageColor3 = COLORS.track,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, warpTab)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, warpList)
local warpEmptyLabel = new("TextLabel", {
	TextColor3 = COLORS.muted, Size = UDim2.new(1, -20, 0, 108),
	Position = UDim2.new(0, 10, 0, 36), Visible = false,
}, warpTab)
createStatusLabel(warpTab, HINT_WARP, 148)

local spectatingPlayer, spectateConnection
local toggleSpectate

local function warpToPlayer(target)
	local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return setStatus("❌ " .. target.DisplayName .. " ยังไม่โหลด")
	end
	if teleport(root.CFrame * CFrame.new(0, 0, WARP_BEHIND_OFFSET)) then
		setStatus("✅ วาร์ปหา " .. target.DisplayName, COLORS.success)
	end
end

local function refreshWarpList()
	for _, child in ipairs(warpList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local keyword = warpSearchBox.Text:lower():match("^%s*(.-)%s*$")
	local targets = {}
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and (keyword == "" or other.Name:lower():find(keyword, 1, true)
			or other.DisplayName:lower():find(keyword, 1, true)) then
			table.insert(targets, other)
		end
	end
	table.sort(targets, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	for i, other in ipairs(targets) do
		local row = round(new("TextButton", {
			Text = "", BackgroundColor3 = COLORS.surface,
			Size = UDim2.new(1, -6, 0, 34), LayoutOrder = i,
		}, warpList))
		round(new("ImageLabel", {
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. other.UserId .. "&w=48&h=48",
			BackgroundColor3 = COLORS.track, Size = UDim2.new(0, 26, 0, 26),
			Position = UDim2.new(0, 6, 0.5, -13),
		}, row), UDim.new(0.5, 0))
		new("TextLabel", {
			Text = other.DisplayName, TextXAlignment = TEXT_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.new(0, 38, 0, 2), Size = UDim2.new(1, -102, 0, 16),
		}, row)
		new("TextLabel", {
			Text = "@" .. other.Name, Font = Enum.Font.SourceSans, TextSize = 13,
			TextColor3 = COLORS.muted, TextXAlignment = TEXT_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.new(0, 38, 0, 17), Size = UDim2.new(1, -102, 0, 14),
		}, row)
		local eyeButton = round(new("TextButton", {
			Text = "👁", TextSize = 15,
			BackgroundColor3 = spectatingPlayer == other and COLORS.accent or COLORS.bg,
			Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(1, -62, 0.5, -13),
		}, row))
		new("TextLabel", {
			Text = "🌀", Position = UDim2.new(1, -32, 0, 0), Size = UDim2.new(0, 26, 1, 0),
		}, row)
		row.Activated:Connect(function()
			warpToPlayer(other)
		end)
		eyeButton.Activated:Connect(function()
			toggleSpectate(other)
		end)
	end
	warpEmptyLabel.Text = keyword ~= "" and "ไม่เจอผู้เล่น" or "ไม่มีผู้เล่นคนอื่น"
	warpEmptyLabel.Visible = #targets == 0
end

local function stopSpectate(quiet)
	if spectateConnection then
		spectateConnection:Disconnect()
		spectateConnection = nil
	end
	spectatingPlayer = nil
	local camera, humanoid = workspace.CurrentCamera, getHumanoid()
	if camera and humanoid then
		camera.CameraSubject = humanoid
	end
	refreshWarpList()
	if not quiet then
		setStatus("↩ กลับมาที่ตัวเองแล้ว", COLORS.success)
	end
end

toggleSpectate = function(target)
	if spectatingPlayer == target then
		return stopSpectate()
	end
	local camera = workspace.CurrentCamera
	local targetHumanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
	if not camera or not targetHumanoid then
		return setStatus("❌ " .. target.DisplayName .. " ยังไม่โหลด")
	end
	if spectateConnection then
		spectateConnection:Disconnect()
	end
	spectatingPlayer = target
	camera.CameraSubject = targetHumanoid
	spectateConnection = target.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if spectatingPlayer == target and humanoid then
			workspace.CurrentCamera.CameraSubject = humanoid
		end
	end)
	refreshWarpList()
	setStatus("👁 ส่อง " .. target.DisplayName, COLORS.accent)
end

warpSearchBox:GetPropertyChangedSignal("Text"):Connect(refreshWarpList)
Players.PlayerAdded:Connect(refreshWarpList)
Players.PlayerRemoving:Connect(function(other)
	if other == spectatingPlayer then
		stopSpectate(true)
		setStatus("👁 ผู้เล่นที่ส่องอยู่ออกแล้ว")
	end
	task.defer(refreshWarpList)
end)
refreshWarpList()

--===== Tab: Walk (speed + jump) =====
local walkTab = tabFrames.walk

local walkSpeedEnabled, jumpPowerEnabled = false, false
local walkSpeedValue, jumpPowerValue = 16, 50
local savedWalkSpeed, savedJumpPower, savedUseJumpPower, savedJumpHeight = 16, 50, true, 7.2

local walkSpeedSet = createSlider(walkTab, 4, "ความเร็วเดิน", 0, 200, walkSpeedValue, function(value)
	walkSpeedValue, walkSpeedEnabled = value, true
end)
local jumpPowerSet = createSlider(walkTab, 52, "พลังกระโดด", 20, 300, jumpPowerValue, function(value)
	jumpPowerValue, jumpPowerEnabled = value, true
end)
airJumpSet = createSwitch(walkTab, "♾ กระโดดกลางอากาศ", 102, function(on)
	airJumpEnabled = on
	refreshQuick()
end)
local resetWalkButton = round(new("TextButton", {
	Text = "↺ รีเซ็ตเป็นค่าเดิม", BackgroundColor3 = COLORS.surface,
	Size = UDim2.new(1, -28, 0, 28), Position = UDim2.new(0, 14, 0, 136),
}, walkTab))

local function syncWalkDefaults()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if not walkSpeedEnabled then
		savedWalkSpeed = humanoid.WalkSpeed
		walkSpeedValue = savedWalkSpeed
		walkSpeedSet(savedWalkSpeed)
	end
	if not jumpPowerEnabled then
		savedJumpPower, savedUseJumpPower, savedJumpHeight = humanoid.JumpPower, humanoid.UseJumpPower, humanoid.JumpHeight
		jumpPowerValue = savedJumpPower
		jumpPowerSet(savedJumpPower)
	end
end

resetWalk = function()
	walkSpeedEnabled, jumpPowerEnabled = false, false
	local humanoid = getHumanoid()
	if humanoid then
		humanoid.WalkSpeed, humanoid.UseJumpPower, humanoid.JumpPower, humanoid.JumpHeight =
			savedWalkSpeed, savedUseJumpPower, savedJumpPower, savedJumpHeight
	end
	walkSpeedValue, jumpPowerValue = savedWalkSpeed, savedJumpPower
	walkSpeedSet(savedWalkSpeed)
	jumpPowerSet(savedJumpPower)
	refreshQuick()
end
resetWalkButton.Activated:Connect(resetWalk)

RunService.Heartbeat:Connect(function()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if walkSpeedEnabled and humanoid.WalkSpeed ~= walkSpeedValue then
		humanoid.WalkSpeed = walkSpeedValue
	end
	if jumpPowerEnabled then
		if not humanoid.UseJumpPower then
			humanoid.UseJumpPower = true
		end
		if humanoid.JumpPower ~= jumpPowerValue then
			humanoid.JumpPower = jumpPowerValue
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if not airJumpEnabled or flying then
		return
	end
	local humanoid = getHumanoid()
	if humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

--===== Tab: Points (saved spots) =====
local pointsTab = tabFrames.points
local points, pointCounter = {}, 0

local pointNameBox = round(new("TextBox", {
	PlaceholderText = "ตั้งชื่อจุด", PlaceholderColor3 = COLORS.muted, Text = "",
	ClearTextOnFocus = false, BackgroundColor3 = COLORS.surface,
	Size = UDim2.new(1, -90, 0, 26), Position = UDim2.new(0, 10, 0, 4),
}, pointsTab))
local savePointButton = round(new("TextButton", {
	Text = "＋ เซฟ", BackgroundColor3 = COLORS.accent,
	Size = UDim2.new(0, 64, 0, 26), Position = UDim2.new(1, -74, 0, 4),
}, pointsTab))
local pointsList = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 0, 108), Position = UDim2.new(0, 10, 0, 36),
	BackgroundTransparency = 1, ScrollBarThickness = 3, ScrollBarImageColor3 = COLORS.track,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, pointsTab)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pointsList)
local pointsEmptyLabel = new("TextLabel", {
	Text = "ยังไม่มีจุดที่บันทึก", TextColor3 = COLORS.muted,
	Size = UDim2.new(1, -20, 0, 108), Position = UDim2.new(0, 10, 0, 36),
}, pointsTab)
createStatusLabel(pointsTab, "แตะชื่อจุดเพื่อวาร์ปกลับ", 148)

local function refreshPoints()
	for _, child in ipairs(pointsList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	for i, point in ipairs(points) do
		local row = round(new("TextButton", {
			Text = "", BackgroundColor3 = COLORS.surface,
			Size = UDim2.new(1, -6, 0, 30), LayoutOrder = i,
		}, pointsList))
		new("TextLabel", {
			Text = "📍 " .. point.name, TextXAlignment = TEXT_LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -52, 1, 0),
		}, row)
		local deleteButton = round(new("TextButton", {
			Text = "🗑", TextSize = 15, BackgroundColor3 = COLORS.bg,
			Size = UDim2.new(0, 26, 0, 24), Position = UDim2.new(1, -32, 0.5, -12),
		}, row))
		row.Activated:Connect(function()
			if teleport(point.cf) then
				setStatus("✅ ไปที่ " .. point.name, COLORS.success)
			end
		end)
		deleteButton.Activated:Connect(function()
			local index = table.find(points, point)
			if index then
				table.remove(points, index)
			end
			refreshPoints()
		end)
	end
	pointsEmptyLabel.Visible = #points == 0
end

savePoint = function()
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return setStatus("❌ ตัวละครคุณยังไม่พร้อม")
	end
	pointCounter = pointCounter + 1
	local name = pointNameBox.Text:match("^%s*(.-)%s*$")
	if name == "" then
		name = "จุด " .. pointCounter
	end
	table.insert(points, 1, { name = name, cf = character:GetPivot() })
	pointNameBox.Text = ""
	refreshPoints()
	setStatus("✅ เซฟ " .. name, COLORS.success)
end
savePointButton.Activated:Connect(savePoint)
refreshPoints()

--===== Tab: Misc =====
local miscTab = tabFrames.misc

-- Noclip (walk through walls)
local noclipConnection, noclipSaved = nil, {}
local function setNoclip(on)
	if noclipConnection then
		noclipConnection:Disconnect()
		noclipConnection = nil
	end
	if on then
		noclipConnection = RunService.Stepped:Connect(function()
			local character = player.Character
			if not character then
				return
			end
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					noclipSaved[part] = true
					part.CanCollide = false
				end
			end
		end)
	else
		for part in pairs(noclipSaved) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		table.clear(noclipSaved)
	end
end
noclipSet = createSwitch(miscTab, "👻 ทะลุกำแพง", 10, function(on)
	noclipEnabled = on
	setNoclip(on)
	refreshQuick()
end)

-- Bright map (client side only; original values are restored when turned off)
local BRIGHT_PROPS = { "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient" }
local BRIGHT_COLOR = Color3.fromRGB(178, 178, 178)
local brightConnection, brightOriginal = nil, nil
local function applyBright()
	Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows = 2, 14, 1e6, false
	Lighting.Ambient, Lighting.OutdoorAmbient = BRIGHT_COLOR, BRIGHT_COLOR
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Density, atmosphere.Haze = 0, 0
	end
end
local function setBright(on)
	if brightConnection then
		brightConnection:Disconnect()
		brightConnection = nil
	end
	if on then
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		brightOriginal = { atmosphere = atmosphere, Density = atmosphere and atmosphere.Density, Haze = atmosphere and atmosphere.Haze }
		for _, key in ipairs(BRIGHT_PROPS) do
			brightOriginal[key] = Lighting[key]
		end
		brightConnection = RunService.RenderStepped:Connect(applyBright)
	elseif brightOriginal then
		local saved = brightOriginal
		brightOriginal = nil
		for _, key in ipairs(BRIGHT_PROPS) do
			Lighting[key] = saved[key]
		end
		if saved.atmosphere and saved.atmosphere.Parent then
			saved.atmosphere.Density, saved.atmosphere.Haze = saved.Density, saved.Haze
		end
	end
end
brightSet = createSwitch(miscTab, "☀ สว่างทั้งแมพ", 46, function(on)
	brightEnabled = on
	setBright(on)
	refreshQuick()
end)

-- Hide under the map
local hideSet
do
	local hideOn, hidePlatform, hideCframe = false, nil, nil
	local function hideEnd(returnBack)
		hideOn = false
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if returnBack and hideCframe and root then
			character:PivotTo(hideCframe)
			root.AssemblyLinearVelocity = Vector3.zero
		end
		hideCframe = nil
		if hidePlatform then
			hidePlatform:Destroy()
			hidePlatform = nil
		end
	end
	hideSet = createSwitch(miscTab, "⬇ ซ่อนใต้แมพ", 82, function(on)
		if not on then
			hideEnd(true)
			setStatus("↩ กลับขึ้นมาแล้ว", COLORS.success)
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = getHumanoid()
		if not root or not humanoid or humanoid.Health <= 0 then
			setStatus("❌ ตัวละครคุณยังไม่พร้อม")
			hideSet(false)
			return
		end
		if flying then
			stopFlight()
		end
		local position = root.Position
		local lowest = position.Y
		for _, part in ipairs(workspace:GetDescendants()) do
			if part:IsA("BasePart") and not part:IsDescendantOf(character) then
				local bottom = part.Position.Y - part.Size.Magnitude / 2
				if bottom < lowest then
					lowest = bottom
				end
			end
		end
		local y = math.max(lowest - 150, workspace.FallenPartsDestroyHeight + 40)
		local spot = Vector3.new(position.X, y, position.Z)
		local overlapParams = OverlapParams.new()
		overlapParams.FilterDescendantsInstances = { character }
		if #workspace:GetPartBoundsInBox(CFrame.new(spot), Vector3.new(80, 30, 80), overlapParams) > 0 then
			setStatus("❌ ไม่มีที่โล่งใต้แมพ")
			hideSet(false)
			return
		end
		hideCframe = character:GetPivot()
		hidePlatform = new("Part", {
			Name = "HideFloor", Anchored = true, Size = Vector3.new(60, 2, 60),
			CFrame = CFrame.new(spot), Transparency = 0.7, Color = COLORS.surface,
		}, workspace)
		local current = hideCframe
		character:PivotTo(CFrame.new(spot + Vector3.new(0, 4, 0)) * (current - current.Position))
		root.AssemblyLinearVelocity = Vector3.zero
		hideOn = true
		setStatus("⬇ ซ่อนใต้แมพแล้ว", COLORS.accent)
	end)
	player.CharacterAdded:Connect(function()
		if hideOn then
			hideEnd(false)
			hideSet(false)
		end
	end)
end

--===== Quick menu (hold MENU_KEY to open) =====
local QUICK_ACTIONS = {
	{ key = "fly", run = function() toggleFlight() end },
	{ key = "noclip", run = function() noclipSet(not noclipEnabled, true) end },
	{ key = "bright", run = function() brightSet(not brightEnabled, true) end },
	{ key = "airjump", run = function() airJumpSet(not airJumpEnabled, true) end },
	{ key = "save", run = function() savePoint() end },
	{ key = "resetwalk", run = function() resetWalk() end },
}
local QUICK_HEIGHT = 36 + #QUICK_ACTIONS * 32

quickMenu = round(new("Frame", {
	Name = "QuickMenu",
	BackgroundColor3 = COLORS.bg,
	Size = UDim2.new(0, QUICK_WIDTH, 0, QUICK_HEIGHT),
	Visible = false,
	ZIndex = 10,
}, screenGui), UDim.new(0, 12))
new("UIStroke", { Color = COLORS.track, Thickness = 2 }, quickMenu)
new("TextLabel", {
	Text = "⚡ เมนูลัด · กด H ค้าง", TextSize = 13, TextColor3 = COLORS.muted,
	TextXAlignment = TEXT_LEFT,
	Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 18),
}, quickMenu)

local quickButtons = {}
for i, action in ipairs(QUICK_ACTIONS) do
	local button = round(new("TextButton", {
		Text = "", TextSize = 14, TextXAlignment = TEXT_LEFT,
		BackgroundColor3 = COLORS.surface,
		Size = UDim2.new(1, -16, 0, 28),
		Position = UDim2.new(0, 8, 0, 32 + (i - 1) * 32),
		ZIndex = 11,
	}, quickMenu))
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, button)
	button.Activated:Connect(function()
		action.run()
		refreshQuick()
	end)
	quickButtons[action.key] = button
end

refreshQuick = function()
	local labels = {
		fly = "✈ บิน: " .. (flying and "เปิด" or "ปิด"),
		noclip = "👻 ทะลุกำแพง: " .. (noclipEnabled and "เปิด" or "ปิด"),
		bright = "☀ สว่างทั้งแมพ: " .. (brightEnabled and "เปิด" or "ปิด"),
		airjump = "♾ กระโดดกลางอากาศ: " .. (airJumpEnabled and "เปิด" or "ปิด"),
		save = "📍 เซฟจุดนี้",
		resetwalk = "↺ รีเซ็ตค่าเดิน",
	}
	local active = {
		fly = flying, noclip = noclipEnabled, bright = brightEnabled, airjump = airJumpEnabled,
		save = false, resetwalk = false,
	}
	for key, button in pairs(quickButtons) do
		button.Text = labels[key]
		button.BackgroundColor3 = active[key] and COLORS.accent or COLORS.surface
		button.TextColor3 = COLORS.text
	end
end

positionQuickMenu = function()
	local viewport = screenGui.AbsoluteSize
	local pos = toggleFrame.AbsolutePosition
	local x = pos.X + TOGGLE_SIZE + 8
	if x + QUICK_WIDTH > viewport.X - 8 then
		x = pos.X - QUICK_WIDTH - 8
	end
	x = math.clamp(x, 8, math.max(8, viewport.X - QUICK_WIDTH - 8))
	local y = pos.Y + TOGGLE_SIZE / 2 - QUICK_HEIGHT / 2
	y = math.clamp(y, 8, math.max(8, viewport.Y - QUICK_HEIGHT - 8))
	quickMenu.Position = UDim2.new(0, x, 0, y)
end

local function setQuickMenuOpen(open)
	quickMenu.Visible = open
	if open then
		refreshQuick()
		positionQuickMenu()
	end
end

--===== Crystal button: drag to move + tap to open/close panel =====
local function makeDraggable(handle, target, onTap)
	local pressPos, startPos, moved
	bindPress(handle, function(input)
		pressPos, startPos, moved = input.Position, target.Position, false
	end, function(input)
		local delta = input.Position - pressPos
		if not moved and delta.Magnitude < 8 then
			return
		end
		moved = true
		target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		if target == toggleFrame and panel.Visible then
			updatePanelPosition()
		end
	end, function()
		if not moved and onTap then
			onTap()
		end
	end)
end

makeDraggable(toggleButton, toggleFrame, function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		updatePanelPosition()
	end
end)

--===== Flight =====
local flight = nil -- { conn, died, lv, ao, att, hum }
local controls = nil

local function isKeyHeld(...)
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	for _, key in ipairs({ ... }) do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

local function updateFlyUi()
	flySet(flying)
	TweenService:Create(toggleStroke, TWEEN_INFO, { Color = flying and COLORS.success or COLORS.track }):Play()
	refreshQuick()
end

stopFlight = function()
	if flight then
		flight.conn:Disconnect()
		flight.died:Disconnect()
		flight.lv:Destroy()
		flight.ao:Destroy()
		flight.att:Destroy()
		if flight.hum.Parent then
			flight.hum.PlatformStand, flight.hum.AutoRotate = false, true
		end
		flight = nil
	end
	flying = false
	updateFlyUi()
end

startFlight = function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = getHumanoid()
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	flying = true
	local attachment = new("Attachment", {}, root)
	local velocityConstraint = new("LinearVelocity", {
		Attachment0 = attachment, MaxForce = math.huge,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero,
	}, root)
	local orientation = new("AlignOrientation", {
		Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = attachment,
		MaxTorque = math.huge, Responsiveness = 40,
	}, root)
	humanoid.PlatformStand, humanoid.AutoRotate = true, false
	local velocity, facing = Vector3.zero, Vector3.new(0, 0, -1)
	flight = {
		att = attachment, lv = velocityConstraint, ao = orientation, hum = humanoid,
		died = humanoid.Died:Connect(stopFlight),
	}
	flight.conn = RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera or not root.Parent then
			return
		end
		local move = humanoid.MoveDirection
		if controls then
			local v = controls:GetMoveVector()
			move = camera.CFrame.RightVector * v.X + camera.CFrame.LookVector * -v.Z
		end
		local up = (flyHeldUp or isKeyHeld(Enum.KeyCode.Space, Enum.KeyCode.E)) and 1 or 0
		local down = (flyHeldDown or isKeyHeld(Enum.KeyCode.LeftShift, Enum.KeyCode.Q)) and 1 or 0
		local target = move + Vector3.new(0, up - down, 0)
		if target.Magnitude > 1 then
			target = target.Unit
		end
		velocity = velocity:Lerp(target * flySpeed, math.clamp(dt * 8, 0, 1))
		velocityConstraint.VectorVelocity = velocity
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.05 then
			facing = flat.Unit
		end
		local pitch = math.rad(35) * math.clamp(velocity:Dot(facing) / flySpeed, 0, 1)
		orientation.CFrame = CFrame.lookAt(Vector3.zero, facing) * CFrame.Angles(-pitch, 0, 0)
	end)
	updateFlyUi()
end

toggleFlight = function()
	if flying then
		stopFlight()
	else
		startFlight()
	end
end

-- Read the mobile thumbstick through PlayerModule when it is available
task.spawn(function()
	local ok, result = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)):GetControls()
	end)
	controls = ok and result or nil
end)

--===== Input (F = fly toggle, hold H = quick menu) =====
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == MENU_KEY then
			setQuickMenuOpen(true)
		elseif input.KeyCode == Enum.KeyCode.F then
			toggleFlight()
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == MENU_KEY then
		setQuickMenuOpen(false)
	end
end)

--===== Character spawn / respawn =====
player.CharacterAdded:Connect(function(character)
	if flying then
		stopFlight()
	end
	if spectatingPlayer then
		stopSpectate(true)
	end
	table.clear(noclipSaved)
	task.spawn(function()
		character:WaitForChild("Humanoid", 5)
		if player.Character == character then
			syncWalkDefaults()
		end
	end)
end)

task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("Humanoid", 5)
	syncWalkDefaults()
end)

--===== Start =====
selectTab("fly") 
