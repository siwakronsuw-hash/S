-- BattleUI: แถบ HUD (เงิน, ปุ่ม Fight/Auto/Speed) และเล่น log การต่อสู้บนฉาก 3D (ArenaView)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StartBattle = Remotes:WaitForChild("StartBattle")
local GetProfile = Remotes:WaitForChild("GetProfile")
local ArenaView = require(script.Parent:WaitForChild("ArenaView"))

local BASE_DELAY = 0.7 -- วินาทีต่อหนึ่งการกระทำที่ความเร็ว 1x

local state = {
	speed = 1,
	auto = false,
	running = false,
	profile = nil,
}

local arena = ArenaView.new(function()
	return state.speed
end)

---------------------------------------------------------------- UI helpers
local function make(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

---------------------------------------------------------------- HUD
local gui = make("ScreenGui", { Name = "BattleUI", ResetOnSpawn = false, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

local topBar = make("Frame", {
	Size = UDim2.new(1, 0, 0, 76),
	BackgroundColor3 = Color3.fromRGB(15, 15, 25),
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
}, gui)

local header = make("TextLabel", {
	Position = UDim2.new(0, 0, 0, 6),
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Anime Idle RPG",
}, topBar)

local currency = make("TextLabel", {
	Position = UDim2.new(0, 0, 0, 44),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 16,
	TextColor3 = Color3.fromRGB(255, 220, 120),
	Text = "",
}, topBar)

-- ชื่อท่าตอนใช้สกิล/อัลติเมต
local moveBanner = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	Size = UDim2.new(0.8, 0, 0, 50),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.2,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
	Text = "",
}, gui)
make("UITextSizeConstraint", { MaxTextSize = 40 }, moveBanner)

local resultLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -90),
	Size = UDim2.new(0.9, 0, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.3,
	Text = "",
}, gui)

local buttonBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.new(0.95, 0, 0, 54),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 10),
}, buttonBar)

local function button(text, color)
	local b = make("TextButton", {
		Size = UDim2.new(0, 170, 1, 0),
		BackgroundColor3 = color,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		AutoButtonColor = true,
	}, buttonBar)
	corner(b, 10)
	make("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

local fightButton = button("Fight", Color3.fromRGB(220, 70, 90))
local autoButton = button("Auto: OFF", Color3.fromRGB(70, 80, 110))
local speedButton = button("Speed: 1x", Color3.fromRGB(70, 110, 200))

local function showBanner(text, color)
	moveBanner.Text = text
	moveBanner.TextColor3 = color
	moveBanner.TextTransparency = 0
	moveBanner.TextStrokeTransparency = 0.2
	local tw = TweenInfo.new(0.6 / state.speed, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4 / state.speed)
	TweenService:Create(moveBanner, tw, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

---------------------------------------------------------------- Playback
local function playEvent(e)
	if e.type == "round" then
		header.Text = "Round " .. e.round
	elseif e.type == "action" then
		if e.kind == "ult" then
			showBanner(e.move .. "!", Color3.fromRGB(255, 210, 60))
			arena:shakeCamera(0.6)
		elseif e.kind == "skill" then
			showBanner(e.move, Color3.fromRGB(150, 220, 255))
		end

		arena:setEnergy(e.actor, e.energy)
		arena:lunge(e.actor, e.kind)

		for _, h in ipairs(e.hits) do
			if h.heal then
				arena:popText(h.uid, "+" .. h.heal, Color3.fromRGB(120, 255, 140))
			else
				local text = tostring(h.damage)
				local color = Color3.new(1, 1, 1)
				if h.effective == "strong" then
					color = Color3.fromRGB(255, 170, 60)
				elseif h.effective == "weak" then
					color = Color3.fromRGB(160, 160, 180)
				end
				if h.crit then
					text = text .. "!"
					color = Color3.fromRGB(255, 80, 80)
				end
				arena:popText(h.uid, text, color, h.crit)
				arena:hit(h.uid)
			end
			arena:setHp(h.uid, h.hp)
		end
		task.wait((e.kind == "ult" and BASE_DELAY * 1.5 or BASE_DELAY) / state.speed)
	end
end

local function refreshCurrency(profile)
	if not profile then
		return
	end
	state.profile = profile
	currency.Text = ("Gold %d   Gems %d   Team Lv %d   Cleared %d/%d"):format(
		profile.gold, profile.gems, profile.team[1] and profile.team[1].level or 1, profile.highestStage, profile.maxStage
	)
	local nextStage = math.min(profile.highestStage + 1, profile.maxStage)
	fightButton.Text = "Fight Stage " .. nextStage
end

local function runBattle()
	if state.running or not state.profile then
		return
	end
	state.running = true
	resultLabel.Text = ""
	local stage = math.min(state.profile.highestStage + 1, state.profile.maxStage)
	local result, err = StartBattle:InvokeServer(stage)
	if not result then
		resultLabel.Text = "Error: " .. tostring(err)
		state.running = false
		return
	end

	header.Text = result.stageName
	arena:setup(result.battle.units)
	task.wait(0.6 / state.speed)
	for _, e in ipairs(result.battle.events) do
		playEvent(e)
	end

	if result.battle.winner == "A" then
		header.Text = "VICTORY!"
		resultLabel.TextColor3 = Color3.fromRGB(255, 220, 120)
		resultLabel.Text = ("+%d Gold  +%d Gems  +%d EXP"):format(result.rewards.gold, result.rewards.gems, result.rewards.exp)
	else
		header.Text = "DEFEAT"
		resultLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
		resultLabel.Text = "อัปเลเวลทีมแล้วลองใหม่"
		-- แพ้แล้วหยุด Auto ไม่ให้วนแพ้ซ้ำ
		state.auto = false
		autoButton.Text = "Auto: OFF"
	end
	refreshCurrency(result.profile)
	task.wait(1.2 / state.speed)
	state.running = false

	if state.auto then
		task.defer(runBattle)
	end
end

fightButton.Activated:Connect(function()
	task.spawn(runBattle)
end)

autoButton.Activated:Connect(function()
	state.auto = not state.auto
	autoButton.Text = state.auto and "Auto: ON" or "Auto: OFF"
	if state.auto and not state.running then
		task.spawn(runBattle)
	end
end)

speedButton.Activated:Connect(function()
	state.speed = state.speed % 3 + 1
	speedButton.Text = ("Speed: %dx"):format(state.speed)
end)

refreshCurrency(GetProfile:InvokeServer())
