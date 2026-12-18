-- ตัวละครทั้งหมด (ตัวละครออริจินัล ห้ามใช้ชื่อหรือตัวละครจากอนิเมะจริง)
-- ค่าที่นี่เป็นค่าที่เลเวล 1 ; ค่าเติบโตต่อเลเวลอยู่ที่ Characters.statsAt
--
-- target:
--   "front"       ศัตรูแถวหน้าที่ยังมีชีวิต (ถ้าไม่มีจะไปแถวหลัง)
--   "back"        ศัตรูแถวหลังก่อน
--   "lowest"      ศัตรูที่ HP เหลือน้อยที่สุด
--   "all"         ศัตรูทุกตัว
--   "ally_lowest" ฮีลพวกเดียวกันที่ HP% ต่ำสุด
--   "ally_all"    ฮีลพวกเดียวกันทุกตัว
local Characters = {}

Characters.List = {
	-- Common
	blaze_rookie = {
		name = "Kaito", rarity = "Common", element = "Fire", role = "Attacker",
		hp = 520, atk = 62, def = 28, spd = 104,
		skill = { name = "Flame Slash", mult = 1.6, cd = 2, target = "front" },
		ult = { name = "Inferno Rush", mult = 2.6, target = "front" },
	},
	stone_guard = {
		name = "Gouki", rarity = "Common", element = "Earth", role = "Tank",
		hp = 820, atk = 40, def = 50, spd = 92,
		skill = { name = "Rock Bash", mult = 1.3, cd = 2, target = "front" },
		ult = { name = "Quake", mult = 1.4, target = "all" },
	},
	breeze_archer = {
		name = "Sora", rarity = "Common", element = "Wind", role = "Attacker",
		hp = 460, atk = 66, def = 22, spd = 112,
		skill = { name = "Gale Arrow", mult = 1.5, cd = 2, target = "back" },
		ult = { name = "Storm Volley", mult = 1.3, target = "all" },
	},
	tide_medic = {
		name = "Mio", rarity = "Common", element = "Water", role = "Healer",
		hp = 500, atk = 48, def = 26, spd = 100,
		skill = { name = "Aqua Mend", mult = 1.4, cd = 2, target = "ally_lowest", heal = true },
		ult = { name = "Healing Rain", mult = 1.0, target = "ally_all", heal = true },
	},
	shade_thief = {
		name = "Ren", rarity = "Common", element = "Dark", role = "Assassin",
		hp = 440, atk = 70, def = 20, spd = 118,
		skill = { name = "Backstab", mult = 1.7, cd = 3, target = "lowest" },
		ult = { name = "Night Fang", mult = 3.0, target = "lowest" },
	},

	-- Rare
	frost_lancer = {
		name = "Yuki", rarity = "Rare", element = "Water", role = "Attacker",
		hp = 600, atk = 78, def = 30, spd = 108,
		skill = { name = "Ice Pierce", mult = 1.7, cd = 2, target = "front" },
		ult = { name = "Glacier Spear", mult = 2.9, target = "front" },
	},
	thunder_monk = {
		name = "Raiden", rarity = "Rare", element = "Wind", role = "Tank",
		hp = 950, atk = 52, def = 58, spd = 96,
		skill = { name = "Thunder Palm", mult = 1.4, cd = 2, target = "front" },
		ult = { name = "Sky Judgement", mult = 1.6, target = "all" },
	},
	sun_priestess = {
		name = "Hikari", rarity = "Rare", element = "Light", role = "Healer",
		hp = 580, atk = 56, def = 30, spd = 104,
		skill = { name = "Holy Light", mult = 1.6, cd = 2, target = "ally_lowest", heal = true },
		ult = { name = "Sanctuary", mult = 1.2, target = "ally_all", heal = true },
	},
	ember_twins = {
		name = "Aka & Ao", rarity = "Rare", element = "Fire", role = "Mage",
		hp = 540, atk = 80, def = 24, spd = 102,
		skill = { name = "Twin Flare", mult = 1.1, cd = 3, target = "all" },
		ult = { name = "Phoenix Dance", mult = 1.8, target = "all" },
	},

	-- Epic
	void_ronin = {
		name = "Kurogane", rarity = "Epic", element = "Dark", role = "Attacker",
		hp = 720, atk = 98, def = 36, spd = 114,
		skill = { name = "Void Cut", mult = 1.9, cd = 2, target = "lowest" },
		ult = { name = "Abyss Blade", mult = 2.2, target = "all" },
	},
	earth_titan = {
		name = "Daichi", rarity = "Epic", element = "Earth", role = "Tank",
		hp = 1250, atk = 64, def = 72, spd = 94,
		skill = { name = "Titan Slam", mult = 1.6, cd = 2, target = "front" },
		ult = { name = "Continental Crush", mult = 1.9, target = "all" },
	},

	-- Legendary
	celestial_empress = {
		name = "Seren", rarity = "Legendary", element = "Light", role = "Mage",
		hp = 900, atk = 120, def = 44, spd = 120,
		skill = { name = "Starfall", mult = 1.4, cd = 2, target = "all" },
		ult = { name = "Celestial Verdict", mult = 2.6, target = "all" },
	},
}

-- ศัตรู (ใช้ในด่าน)
Characters.Enemies = {
	slime = {
		name = "Slime", element = "Water", role = "Tank",
		hp = 400, atk = 35, def = 20, spd = 90,
		skill = { name = "Splash", mult = 1.3, cd = 3, target = "front" },
		ult = { name = "Big Splash", mult = 1.1, target = "all" },
	},
	goblin = {
		name = "Goblin", element = "Earth", role = "Attacker",
		hp = 360, atk = 45, def = 18, spd = 100,
		skill = { name = "Club Hit", mult = 1.5, cd = 3, target = "front" },
		ult = { name = "Frenzy", mult = 2.0, target = "lowest" },
	},
	fire_imp = {
		name = "Fire Imp", element = "Fire", role = "Mage",
		hp = 330, atk = 50, def = 16, spd = 106,
		skill = { name = "Fireball", mult = 1.4, cd = 3, target = "back" },
		ult = { name = "Firestorm", mult = 1.2, target = "all" },
	},
	wind_wolf = {
		name = "Wind Wolf", element = "Wind", role = "Assassin",
		hp = 340, atk = 52, def = 16, spd = 116,
		skill = { name = "Bite", mult = 1.6, cd = 3, target = "lowest" },
		ult = { name = "Howl Strike", mult = 2.2, target = "lowest" },
	},
	dark_knight = {
		name = "Dark Knight", element = "Dark", role = "Tank",
		hp = 900, atk = 60, def = 55, spd = 95,
		skill = { name = "Shadow Slash", mult = 1.5, cd = 2, target = "front" },
		ult = { name = "Dark Wave", mult = 1.5, target = "all" },
	},
}

Characters.RarityOrder = { "Common", "Rare", "Epic", "Legendary" }

-- ค่าสเตตัสตามเลเวลและดาว (ดาว 1–6, แต่ละดาว +12%)
function Characters.statsAt(base, level, stars)
	level = level or 1
	stars = stars or 1
	local levelMult = 1 + (level - 1) * 0.08
	local starMult = 1 + (stars - 1) * 0.12
	local m = levelMult * starMult
	return {
		hp = math.floor(base.hp * m),
		atk = math.floor(base.atk * m),
		def = math.floor(base.def * m),
		spd = base.spd + (stars - 1) * 2,
	}
end

return Characters
