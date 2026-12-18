-- BattleService: รับคำขอสู้จาก client, คำนวณผลบนเซิร์ฟเวอร์ แล้วส่ง log กลับไปให้เล่นแอนิเมชัน
-- ตอนนี้เก็บความคืบหน้าในหน่วยความจำ (ออกเกมแล้วหาย) ; ระบบ DataStore จะเพิ่มในขั้นถัดไป

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Elements = require(Shared.Config.Elements)
local Characters = require(Shared.Config.Characters)
local Stages = require(Shared.Config.Stages)
local BattleEngine = require(Shared.Battle.BattleEngine)

local engine = BattleEngine.new({ Elements = Elements, Characters = Characters })

-- Remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local startBattle = Instance.new("RemoteFunction")
startBattle.Name = "StartBattle"
startBattle.Parent = remotes

local getProfile = Instance.new("RemoteFunction")
getProfile.Name = "GetProfile"
getProfile.Parent = remotes

-- ข้อมูลผู้เล่น (ชั่วคราว)
local profiles = {}

local STARTER_TEAM = {
	{ id = "stone_guard", level = 1, stars = 1 },
	{ id = "blaze_rookie", level = 1, stars = 1 },
	{ id = "tide_medic", level = 1, stars = 1 },
	{ id = "breeze_archer", level = 1, stars = 1 },
}

local function newProfile()
	local team = {}
	for i, e in ipairs(STARTER_TEAM) do
		team[i] = { id = e.id, level = e.level, stars = e.stars }
	end
	return {
		gold = 0,
		gems = 0,
		exp = 0,
		highestStage = 0, -- ด่านสูงสุดที่ผ่านแล้ว
		team = team,
	}
end

Players.PlayerAdded:Connect(function(player)
	profiles[player] = newProfile()
end)
for _, player in ipairs(Players:GetPlayers()) do
	profiles[player] = profiles[player] or newProfile()
end
Players.PlayerRemoving:Connect(function(player)
	profiles[player] = nil
end)

-- ชั่วคราว: ทุก 100 EXP ทั้งทีมขึ้น 1 เลเวล (ระบบอัปเกรดจริงจะมาแทน)
local function applyExp(profile, exp)
	profile.exp = profile.exp + exp
	while profile.exp >= 100 do
		profile.exp = profile.exp - 100
		for _, unit in ipairs(profile.team) do
			unit.level = unit.level + 1
		end
	end
end

local function publicProfile(profile)
	return {
		gold = profile.gold,
		gems = profile.gems,
		exp = profile.exp,
		highestStage = profile.highestStage,
		maxStage = Stages.COUNT,
		team = profile.team,
	}
end

-- กันกดรัว
local busy = {}

getProfile.OnServerInvoke = function(player)
	local profile = profiles[player]
	return profile and publicProfile(profile)
end

startBattle.OnServerInvoke = function(player, stageIndex)
	local profile = profiles[player]
	if not profile then
		return nil, "no profile"
	end
	if busy[player] then
		return nil, "busy"
	end
	if typeof(stageIndex) ~= "number" then
		return nil, "bad stage"
	end
	stageIndex = math.floor(stageIndex)
	-- เล่นได้เฉพาะด่านที่ปลดแล้ว
	if stageIndex < 1 or stageIndex > math.min(profile.highestStage + 1, Stages.COUNT) then
		return nil, "stage locked"
	end

	busy[player] = true
	local stage = Stages.List[stageIndex]
	local ok, result = pcall(function()
		return engine:simulate(profile.team, stage.enemies, { seed = math.random(1, 2 ^ 30) })
	end)
	busy[player] = nil

	if not ok then
		warn("Battle error:", result)
		return nil, "error"
	end

	local rewards = nil
	if result.winner == "A" then
		rewards = stage.rewards
		profile.gold = profile.gold + rewards.gold
		profile.gems = profile.gems + rewards.gems
		applyExp(profile, rewards.exp)
		if stageIndex > profile.highestStage then
			profile.highestStage = stageIndex
		end
	end

	return {
		stage = stageIndex,
		stageName = stage.name,
		battle = result,
		rewards = rewards,
		profile = publicProfile(profile),
	}
end
