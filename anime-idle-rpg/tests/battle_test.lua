-- รันด้วย Luau CLI:  luau tests/battle_test.lua  (จากโฟลเดอร์ anime-idle-rpg)
local Elements = require("../src/shared/Config/Elements")
local Characters = require("../src/shared/Config/Characters")
local Stages = require("../src/shared/Config/Stages")
local BattleEngine = require("../src/shared/Battle/BattleEngine")

local engine = BattleEngine.new({ Elements = Elements, Characters = Characters })
local failures = 0
local function check(cond, msg)
	if not cond then failures += 1; print("FAIL: " .. msg) end
end

-- ธาตุ
check(Elements.multiplier("Fire", "Wind") == 1.3, "fire beats wind")
check(Elements.multiplier("Wind", "Fire") == 0.8, "wind weak to fire")
check(Elements.multiplier("Light", "Dark") == 1.3 and Elements.multiplier("Dark", "Light") == 1.3, "light/dark mutual")
check(Elements.multiplier("Fire", "Fire") == 1, "neutral")

-- ข้อมูล
local n = 0
for id, c in pairs(Characters.List) do
	n += 1
	check(c.skill and c.ult, id .. " has moves")
end
check(n == 12, "12 characters, got " .. n)
check(#Stages.List == 30, "30 stages")

-- การต่อสู้เล่นซ้ำได้ผลเดิมด้วย seed เดิม
local team = {
	{ id = "stone_guard", level = 5 }, { id = "blaze_rookie", level = 5 },
	{ id = "tide_medic", level = 5 }, { id = "breeze_archer", level = 5 },
}
local r1 = engine:simulate(team, Stages.List[1].enemies, { seed = 42 })
local r2 = engine:simulate(team, Stages.List[1].enemies, { seed = 42 })
check(#r1.events == #r2.events and r1.winner == r2.winner, "deterministic")
check(r1.winner == "A", "lv5 team beats stage 1")
check(r1.events[#r1.events].type == "end", "ends with end event")

-- HP ไม่ติดลบ ไม่เกิน max และคนตายไม่ได้ลงมือ
local maxHp, dead = {}, {}
for _, u in ipairs(r1.units) do maxHp[u.uid] = u.maxHp end
for _, e in ipairs(r1.events) do
	if e.type == "action" then
		check(not dead[e.actor], "dead unit acted: " .. e.actor)
		for _, h in ipairs(e.hits) do
			check(h.hp >= 0 and h.hp <= maxHp[h.uid], "hp in range")
			if h.hp == 0 then dead[h.uid] = true end
		end
	end
end

-- ทีมเลเวล 1 ควรแพ้บอสด่าน 30
local r3 = engine:simulate(team, Stages.List[30].enemies, { seed = 1 })
check(r3.winner == "B", "weak team loses stage 30")

-- สรุปความยาก: ทีมเลเวล 1 ผ่านได้ถึงด่านไหน
for _, lvl in ipairs({ 1, 10, 25, 45 }) do
	local t = {}
	for i, e in ipairs(team) do t[i] = { id = e.id, level = lvl } end
	local cleared = 0
	for i = 1, 30 do
		if engine:simulate(t, Stages.List[i].enemies, { seed = i }).winner == "A" then cleared = i else break end
	end
	print(("team lv%d clears up to stage %d (rounds on stage1: %d)"):format(lvl, cleared,
		engine:simulate(t, Stages.List[1].enemies, { seed = 7 }).rounds))
end

print(failures == 0 and "ALL PASSED" or (failures .. " FAILED"))
