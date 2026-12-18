-- BattleUI: หน้าจอต่อสู้แบบชั่วคราว (กล่องสีแทนตัวละคร) เล่นแอนิเมชันตาม log จากเซิร์ฟเวอร์
-- ปุ่ม: เริ่มสู้ / Auto (สู้ด่านถัดไปต่อเอง) / ความเร็ว 1x-2x-3x

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Elements = require(Shared.Config.Elements)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StartBattle = Remotes:WaitForChild("StartBattle")
local GetProfile = Remotes:WaitForChild("GetProfile")

local BASE_DELAY = 0.7 -- วินาทีต่อหนึ่งการกระทำที่ความเร็ว 1x

local state = {
	speed = 1,
	auto = false,
	running = false,
	profile = nil,
}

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

local function elementColor(element)
	local c = Elements.Colors[element] or { 200, 200, 200 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

---------------------------------------------------------------- Layout
local gui = make("ScreenGui", { Name = "BattleUI", ResetOnSpawn = false, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

local root = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(18, 18, 28),
}, gui)

local header = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 50),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 26,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Anime Idle RPG",
}, root)

local currency = make("TextLabel", {
	Position = UDim2.new(0, 0, 0, 46),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 16,
	TextColor3 = Color3.fromRGB(255, 220, 120),
	Text = "",
}, root)

local arena = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.new(0, 760, 0, 360),
	BackgroundTransparency = 1,
}, root)

local logLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.48, 190),
	Size = UDim2.new(0, 760, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 18,
	TextColor3 = Color3.fromRGB(220, 220, 240),
	Text = "",
}, root)

local buttonBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.new(0, 560, 0, 54),
	BackgroundTransparency = 1,
}, root)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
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
	return b
end

local fightButton = button("Fight", Color3.fromRGB(220, 70, 90))
local autoButton = button("Auto: OFF", Color3.fromRGB(70, 80, 110))
local speedButton = button("Speed: 1x", Color3.fromRGB(70, 110, 200))

---------------------------------------------------------------- Unit cards
local cards = {} -- uid -> { frame, hpBar, energyBar, hpText, maxHp }

local CARD_W, CARD_H = 150, 150

local function cardPosition(side, slot)
	-- แถวหน้า (slot 1-2) อยู่ใกล้กลางจอ แถวหลัง (3-4) อยู่ห่างออกไป
	local isFront = slot <= 2
	local rowIndex = (slot - 1) % 2
	local y = 20 + rowIndex * (CARD_H + 30)
	local x
	if side == "A" then
		x = isFront and 220 or 40
	else
		x = isFront and 760 - 220 - CARD_W or 760 - 40 - CARD_W
	end
	return UDim2.new(0, x, 0, y)
end

local function clearCards()
	for _, c in pairs(cards) do
		c.frame:Destroy()
	end
	cards = {}
end

local function buildCards(units)
	clearCards()
	for _, u in ipairs(units) do
		local frame = make("Frame", {
			Position = cardPosition(u.side, u.slot),
			Size = UDim2.new(0, CARD_W, 0, CARD_H),
			BackgroundColor3 = elementColor(u.element),
		}, arena)
		corner(frame, 12)
		make("UIStroke", { Thickness = 2, Color = u.side == "A" and Color3.fromRGB(120, 200, 255) or Color3.fromRGB(255, 110, 110) }, frame)

		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.5,
			Text = u.name,
		}, frame)
		make("TextLabel", {
			Position = UDim2.new(0, 0, 0, 26),
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1),
			Text = u.element,
		}, frame)

		local hpBg = make("Frame", {
			Position = UDim2.new(0, 8, 1, -40),
			Size = UDim2.new(1, -16, 0, 14),
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),
		}, frame)
		corner(hpBg, 4)
		local hpBar = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 110) }, hpBg)
		corner(hpBar, 4)
		local hpText = make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = Color3.new(1, 1, 1),
			Text = u.maxHp .. "/" .. u.maxHp,
		}, hpBg)

		local enBg = make("Frame", {
			Position = UDim2.new(0, 8, 1, -20),
			Size = UDim2.new(1, -16, 0, 8),
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),
		}, frame)
		corner(enBg, 4)
		local energyBar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 210, 60) }, enBg)
		corner(energyBar, 4)

		cards[u.uid] = { frame = frame, hpBar = hpBar, hpText = hpText, energyBar = energyBar, maxHp = u.maxHp, basePos = frame.Position }
	end
end

---------------------------------------------------------------- Effects
local function tween(inst, t, props)
	local tw = TweenService:Create(inst, TweenInfo.new(t / state.speed, Enum.EasingStyle.Quad), props)
	tw:Play()
	return tw
end

local function popText(card, text, color, big)
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0, 160, 0, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = big and 32 or 24,
		TextColor3 = color,
		TextStrokeTransparency = 0,
		Text = text,
		ZIndex = 5,
	}, card.frame)
	tween(label, 0.8, { Position = UDim2.fromScale(0.5, -0.1), TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(0.8 / state.speed, function()
		label:Destroy()
	end)
end

local function lunge(card, side)
	local dx = side == "A" and 30 or -30
	local base = card.basePos
	tween(card.frame, 0.12, { Position = base + UDim2.new(0, dx, 0, 0) }).Completed:Wait()
	tween(card.frame, 0.12, { Position = base })
end

local function shake(card)
	local base = card.basePos
	for _, dx in ipairs({ -6, 6, -3, 0 }) do
		tween(card.frame, 0.04, { Position = base + UDim2.new(0, dx, 0, 0) }).Completed:Wait()
	end
end

local function setHp(card, hp)
	local pct = math.clamp(hp / card.maxHp, 0, 1)
	tween(card.hpBar, 0.25, { Size = UDim2.fromScale(pct, 1) })
	card.hpText.Text = hp .. "/" .. card.maxHp
	if hp <= 0 then
		tween(card.frame, 0.3, { BackgroundTransparency = 0.7 })
	end
end

---------------------------------------------------------------- Playback
local KIND_LABEL = { basic = "", skill = "SKILL: ", ult = "ULTIMATE: " }

local function playEvent(e)
	if e.type == "round" then
		header.Text = "Round " .. e.round
	elseif e.type == "action" then
		local actor = cards[e.actor]
		if not actor then
			return
		end
		logLabel.Text = KIND_LABEL[e.kind] .. e.move
		logLabel.TextColor3 = e.kind == "ult" and Color3.fromRGB(255, 210, 60) or Color3.fromRGB(220, 220, 240)
		tween(actor.energyBar, 0.2, { Size = UDim2.fromScale(math.clamp(e.energy / 100, 0, 1), 1) })
		lunge(actor, string.sub(e.actor, 1, 1))
		for _, h in ipairs(e.hits) do
			local target = cards[h.uid]
			if target then
				if h.heal then
					popText(target, "+" .. h.heal, Color3.fromRGB(120, 255, 140))
				else
					local text = tostring(h.damage)
					local color = Color3.new(1, 1, 1)
					if h.crit then
						text = text .. "!"
						color = Color3.fromRGB(255, 90, 90)
					end
					if h.effective == "strong" then
						color = Color3.fromRGB(255, 170, 60)
					elseif h.effective == "weak" then
						color = Color3.fromRGB(160, 160, 180)
					end
					popText(target, text, color, h.crit)
					task.spawn(shake, target)
				end
				setHp(target, h.hp)
			end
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
	local stage = math.min(state.profile.highestStage + 1, state.profile.maxStage)
	local result, err = StartBattle:InvokeServer(stage)
	if not result then
		logLabel.Text = "Error: " .. tostring(err)
		state.running = false
		return
	end

	header.Text = result.stageName
	buildCards(result.battle.units)
	task.wait(0.5 / state.speed)
	for _, e in ipairs(result.battle.events) do
		playEvent(e)
	end

	if result.battle.winner == "A" then
		header.Text = "VICTORY!"
		logLabel.Text = ("+%d Gold  +%d Gems  +%d EXP"):format(result.rewards.gold, result.rewards.gems, result.rewards.exp)
	else
		header.Text = "DEFEAT"
		logLabel.Text = "อัปเลเวลทีมแล้วลองใหม่"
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
