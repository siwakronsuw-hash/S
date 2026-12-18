-- ธาตุและการชนะทาง
-- Fire > Wind > Earth > Water > Fire ; Light <-> Dark ชนะทางกันและกัน
local Elements = {}

Elements.ADVANTAGE = 1.3
Elements.DISADVANTAGE = 0.8

Elements.Colors = {
	Fire = { 235, 87, 60 },
	Wind = { 110, 210, 130 },
	Earth = { 190, 140, 80 },
	Water = { 70, 150, 235 },
	Light = { 250, 225, 110 },
	Dark = { 150, 90, 200 },
}

local beats = {
	Fire = "Wind",
	Wind = "Earth",
	Earth = "Water",
	Water = "Fire",
	Light = "Dark",
	Dark = "Light",
}

function Elements.multiplier(attacker, defender)
	if beats[attacker] == defender then
		return Elements.ADVANTAGE
	end
	if beats[defender] == attacker and attacker ~= "Light" and attacker ~= "Dark" then
		return Elements.DISADVANTAGE
	end
	return 1
end

return Elements
