-- ด่านเนื้อเรื่อง 30 ด่าน (สร้างจากสูตร ปรับความยากได้ที่ตัวแปรด้านล่าง)
local Stages = {}

local COUNT = 30
local LEVEL_PER_STAGE = 1.4 -- ศัตรูเลเวลเพิ่มเท่านี้ต่อด่าน
local BOSS_EVERY = 5

local pools = {
	{ "slime", "goblin", "slime", "goblin" },
	{ "goblin", "fire_imp", "slime", "wind_wolf" },
	{ "fire_imp", "wind_wolf", "goblin", "fire_imp" },
	{ "wind_wolf", "dark_knight", "fire_imp", "wind_wolf" },
}

Stages.List = {}

for i = 1, COUNT do
	local pool = pools[math.min(#pools, math.floor((i - 1) / 8) + 1)]
	local level = math.floor(1 + (i - 1) * LEVEL_PER_STAGE)
	local isBoss = i % BOSS_EVERY == 0
	local enemies = {}
	for slot = 1, 4 do
		local id = pool[((i + slot) % #pool) + 1]
		local enemyLevel = level
		if isBoss and slot == 1 then
			id = "dark_knight"
			enemyLevel = level + 3
		end
		enemies[slot] = { id = id, level = enemyLevel, stars = 1 }
	end
	Stages.List[i] = {
		index = i,
		name = (isBoss and "BOSS " or "Stage ") .. i,
		isBoss = isBoss,
		enemies = enemies,
		rewards = {
			gold = 50 + i * 25,
			exp = 20 + i * 10,
			gems = isBoss and 30 or 5,
		},
	}
end

Stages.COUNT = COUNT

return Stages
