-- BattleEngine: จำลองการต่อสู้ Turn-based ทั้งหมดในครั้งเดียว แล้วคืน "log" ของเหตุการณ์
-- เซิร์ฟเวอร์เป็นคนคำนวณ (กันโกง) แล้วส่ง log ให้ client เล่นแอนิเมชันตาม
--
-- ไฟล์นี้เป็น logic ล้วน ไม่แตะ Roblox API จึงทดสอบนอก Studio ได้
-- requireFn ใช้สลับวิธี require ระหว่าง Roblox กับการทดสอบ

local BattleEngine = {}

local MAX_ROUNDS = 30
local ENERGY_PER_ACTION = 25
local ENERGY_ON_HIT = 10
local ENERGY_MAX = 100
local CRIT_CHANCE = 0.1
local CRIT_MULT = 1.5

-- deps = { Elements = ..., Characters = ... }
function BattleEngine.new(deps)
	local self = setmetatable({}, { __index = BattleEngine })
	self.Elements = deps.Elements
	self.Characters = deps.Characters
	return self
end

-- สร้างยูนิตจากข้อมูลตัวละคร
-- entry = { id = "blaze_rookie", level = 1, stars = 1 }
local function makeUnit(self, side, slot, entry, isEnemy)
	local source = isEnemy and self.Characters.Enemies or self.Characters.List
	local base = source[entry.id]
	assert(base, "unknown character: " .. tostring(entry.id))
	local s = self.Characters.statsAt(base, entry.level, entry.stars)
	return {
		uid = side .. slot,
		side = side,
		slot = slot,
		row = slot <= 2 and "front" or "back",
		charId = entry.id,
		name = base.name,
		element = base.element,
		maxHp = s.hp,
		hp = s.hp,
		atk = s.atk,
		def = s.def,
		spd = s.spd,
		energy = 0,
		skill = base.skill,
		ult = base.ult,
		skillCd = 0,
	}
end

local function alive(units)
	local out = {}
	for _, u in ipairs(units) do
		if u.hp > 0 then
			table.insert(out, u)
		end
	end
	return out
end

local function pickTargets(kind, allies, enemies)
	if kind == "all" then
		return alive(enemies)
	elseif kind == "ally_all" then
		return alive(allies)
	elseif kind == "ally_lowest" then
		local best, bestPct = nil, math.huge
		for _, u in ipairs(alive(allies)) do
			local pct = u.hp / u.maxHp
			if pct < bestPct then
				best, bestPct = u, pct
			end
		end
		return { best }
	elseif kind == "lowest" then
		local best = nil
		for _, u in ipairs(alive(enemies)) do
			if not best or u.hp < best.hp then
				best = u
			end
		end
		return { best }
	else
		-- "front" / "back": เลือกแถวที่ต้องการก่อน ถ้าไม่มีใครเหลือค่อยไปอีกแถว
		local wantRow = kind == "back" and "back" or "front"
		local living = alive(enemies)
		for _, u in ipairs(living) do
			if u.row == wantRow then
				return { u }
			end
		end
		return { living[1] }
	end
end

local function chooseAction(unit)
	if unit.energy >= ENERGY_MAX then
		return "ult", unit.ult
	elseif unit.skillCd <= 0 then
		return "skill", unit.skill
	end
	return "basic", { name = "Attack", mult = 1.0, target = "front" }
end

-- options = { seed = number, maxRounds = number }
-- คืน { winner = "A" | "B", rounds = n, events = {...}, units = { snapshot } }
function BattleEngine:simulate(teamA, teamB, options)
	options = options or {}
	local rng = options.rng
	if not rng then
		local seed = options.seed or os.time()
		if Random then
			local r = Random.new(seed)
			rng = function()
				return r:NextNumber()
			end
		else
			math.randomseed(seed)
			rng = math.random
		end
	end
	local maxRounds = options.maxRounds or MAX_ROUNDS

	local sides = { A = {}, B = {} }
	for i, entry in ipairs(teamA) do
		table.insert(sides.A, makeUnit(self, "A", i, entry, false))
	end
	for i, entry in ipairs(teamB) do
		table.insert(sides.B, makeUnit(self, "B", i, entry, options.enemiesAreMonsters ~= false))
	end

	local events = {}
	local snapshot = {}
	for _, side in ipairs({ "A", "B" }) do
		for _, u in ipairs(sides[side]) do
			table.insert(snapshot, {
				uid = u.uid, side = u.side, slot = u.slot, charId = u.charId,
				name = u.name, element = u.element, maxHp = u.maxHp,
			})
		end
	end

	local winner = nil
	local round = 0

	while not winner and round < maxRounds do
		round = round + 1
		table.insert(events, { type = "round", round = round })

		-- เรียงลำดับตาม Speed (เท่ากันให้ฝั่ง A ก่อน)
		local order = {}
		for _, u in ipairs(sides.A) do table.insert(order, u) end
		for _, u in ipairs(sides.B) do table.insert(order, u) end
		table.sort(order, function(x, y)
			if x.spd ~= y.spd then
				return x.spd > y.spd
			end
			if x.side ~= y.side then
				return x.side == "A"
			end
			return x.slot < y.slot
		end)

		for _, actor in ipairs(order) do
			if actor.hp > 0 then
				local allies = sides[actor.side]
				local foes = sides[actor.side == "A" and "B" or "A"]
				local kind, move = chooseAction(actor)
				local targets = pickTargets(move.target, allies, foes)

				local hits = {}
				for _, t in ipairs(targets) do
					if move.heal then
						local amount = math.floor(actor.atk * move.mult * (0.95 + rng() * 0.1))
						local before = t.hp
						t.hp = math.min(t.maxHp, t.hp + amount)
						table.insert(hits, { uid = t.uid, heal = t.hp - before, hp = t.hp })
					else
						local defMult = 100 / (100 + t.def)
						local elemMult = self.Elements.multiplier(actor.element, t.element)
						local crit = rng() < CRIT_CHANCE
						local variance = 0.95 + rng() * 0.1
						local dmg = actor.atk * move.mult * defMult * elemMult * variance * 1.8
						if crit then
							dmg = dmg * CRIT_MULT
						end
						dmg = math.max(1, math.floor(dmg))
						t.hp = math.max(0, t.hp - dmg)
						t.energy = math.min(ENERGY_MAX, t.energy + ENERGY_ON_HIT)
						table.insert(hits, {
							uid = t.uid,
							damage = dmg,
							crit = crit,
							effective = elemMult > 1 and "strong" or (elemMult < 1 and "weak" or nil),
							hp = t.hp,
							died = t.hp <= 0,
						})
					end
				end

				if kind == "ult" then
					actor.energy = 0
				else
					actor.energy = math.min(ENERGY_MAX, actor.energy + ENERGY_PER_ACTION)
				end
				if kind == "skill" then
					actor.skillCd = move.cd or 2
				else
					actor.skillCd = actor.skillCd - 1
				end

				table.insert(events, {
					type = "action",
					actor = actor.uid,
					kind = kind,
					move = move.name,
					energy = actor.energy,
					hits = hits,
				})

				if #alive(sides.B) == 0 then
					winner = "A"
					break
				elseif #alive(sides.A) == 0 then
					winner = "B"
					break
				end
			end
		end
	end

	-- หมดเวลา = ผู้เล่นแพ้
	winner = winner or "B"
	table.insert(events, { type = "end", winner = winner, rounds = round })

	return {
		winner = winner,
		rounds = round,
		events = events,
		units = snapshot,
	}
end

return BattleEngine
