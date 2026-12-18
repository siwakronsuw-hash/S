-- ArenaView: ฉากต่อสู้ 3D (สร้างฝั่ง client เท่านั้น ผู้เล่นแต่ละคนเห็นฉากของตัวเอง)
--
-- วิธีใส่โมเดลตัวละคร:
--   ใน Studio สร้าง Folder ชื่อ "CharacterModels" ไว้ใน ReplicatedStorage
--   แล้ววาง Model ที่ตั้งชื่อตาม id ตัวละคร เช่น blaze_rookie, stone_guard, slime
--   (ดู id ทั้งหมดใน src/shared/Config/Characters.lua) ; ถ้าไม่มีโมเดลจะใช้หุ่นสีแทน
--
-- แอนิเมชัน (ไม่ใส่ก็ได้):
--   ในโมเดลให้มี Humanoid หรือ AnimationController
--   และ Folder ชื่อ "Animations" ที่มี Animation ชื่อ Idle / Attack / Skill / Ult / Hit / Death
--
-- ฉากเอง (ไม่ใส่ก็ได้):
--   สร้าง Model ชื่อ "BattleArena" ใน Workspace ที่มี Folder "Slots"
--   ข้างในเป็น Part ชื่อ A1 A2 A3 A4 (ทีมเรา) และ B1 B2 B3 B4 (ศัตรู) ; 1-2 = แถวหน้า, 3-4 = แถวหลัง
--   ถ้าไม่มีจะสร้างลานให้อัตโนมัติที่ความสูง Y = 200

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Elements = require(ReplicatedStorage:WaitForChild("Shared").Config.Elements)

local ArenaView = {}
ArenaView.__index = ArenaView

local ORIGIN = Vector3.new(0, 200, 0)
local DEFAULT_SLOTS = {
	A1 = Vector3.new(-7, 0, -4), A2 = Vector3.new(-7, 0, 4),
	A3 = Vector3.new(-13, 0, -4), A4 = Vector3.new(-13, 0, 4),
	B1 = Vector3.new(7, 0, -4), B2 = Vector3.new(7, 0, 4),
	B3 = Vector3.new(13, 0, -4), B4 = Vector3.new(13, 0, 4),
}
local LUNGE_DISTANCE = 4

local function elementColor(element)
	local c = Elements.Colors[element] or { 200, 200, 200 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

---------------------------------------------------------------- Arena
local function buildDefaultArena()
	local arena = Instance.new("Model")
	arena.Name = "BattleArena"

	local floor = Instance.new("Part")
	floor.Name = "Floor"
	floor.Anchored = true
	floor.Size = Vector3.new(44, 1, 26)
	floor.CFrame = CFrame.new(ORIGIN - Vector3.new(0, 0.5, 0))
	floor.Color = Color3.fromRGB(45, 42, 60)
	floor.Material = Enum.Material.Slate
	floor.Parent = arena

	local line = Instance.new("Part")
	line.Name = "CenterLine"
	line.Anchored = true
	line.CanCollide = false
	line.Size = Vector3.new(0.3, 0.05, 24)
	line.CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0.03, 0))
	line.Color = Color3.fromRGB(255, 210, 90)
	line.Material = Enum.Material.Neon
	line.Parent = arena

	local slots = Instance.new("Folder")
	slots.Name = "Slots"
	slots.Parent = arena
	for name, offset in pairs(DEFAULT_SLOTS) do
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.1, 4, 4)
		p.CFrame = CFrame.new(ORIGIN + offset + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = string.sub(name, 1, 1) == "A" and Color3.fromRGB(90, 170, 255) or Color3.fromRGB(255, 90, 90)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.6
		p.Parent = slots
	end

	arena.Parent = Workspace
	return arena
end

local function getArena()
	local arena = Workspace:FindFirstChild("BattleArena")
	if arena and arena:FindFirstChild("Slots") then
		return arena
	end
	return buildDefaultArena()
end

---------------------------------------------------------------- Models
local function makePlaceholder(charId, element)
	local model = Instance.new("Model")
	model.Name = charId

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2, 3, 1.2)
	body.Color = elementColor(element)
	body.Material = Enum.Material.SmoothPlastic
	body.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.7, 1.7, 1.7)
	head.Color = Color3.fromRGB(255, 225, 200)
	head.Material = Enum.Material.SmoothPlastic
	head.CFrame = body.CFrame * CFrame.new(0, 2.3, 0)
	head.Parent = model

	-- จุดบอกทิศหน้า
	local eye = Instance.new("Part")
	eye.Name = "Face"
	eye.Size = Vector3.new(0.8, 0.25, 0.2)
	eye.Color = Color3.fromRGB(30, 30, 40)
	eye.CFrame = head.CFrame * CFrame.new(0, 0.15, -0.8)
	eye.Parent = model

	model.PrimaryPart = body
	return model
end

local function prepareModel(model)
	local animHost = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	local root = model.PrimaryPart
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChildWhichIsA("BasePart", true)
	model.PrimaryPart = root

	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			-- มีระบบแอนิเมชัน: ยึดเฉพาะ root ไม่งั้นข้อต่อขยับไม่ได้
			d.Anchored = (not animHost) or d == root
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d.Disabled = true
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end

	local tracks = {}
	local folder = model:FindFirstChild("Animations")
	if animHost and folder then
		local animator = animHost:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = animHost
		end
		for _, anim in ipairs(folder:GetChildren()) do
			if anim:IsA("Animation") then
				local ok, track = pcall(function()
					return animator:LoadAnimation(anim)
				end)
				if ok then
					tracks[anim.Name] = track
				end
			end
		end
	end
	return tracks
end

local function makeBillboard(unit, adornee, height)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Info"
	bb.Adornee = adornee
	bb.AlwaysOnTop = true
	bb.Size = UDim2.new(0, 130, 0, 46)
	bb.StudsOffsetWorldSpace = Vector3.new(0, height + 1.2, 0)
	bb.LightInfluence = 0

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0, 20)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextSize = 15
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = unit.name
	name.Parent = bb

	local function bar(y, h, color)
		local bg = Instance.new("Frame")
		bg.Position = UDim2.new(0, 5, 0, y)
		bg.Size = UDim2.new(1, -10, 0, h)
		bg.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
		bg.BorderSizePixel = 0
		bg.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 3)
		c.Parent = bg
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = color
		fill.BorderSizePixel = 0
		fill.Parent = bg
		local c2 = c:Clone()
		c2.Parent = fill
		return bg, fill
	end

	local hpBg, hpFill = bar(22, 12, unit.side == "A" and Color3.fromRGB(90, 220, 110) or Color3.fromRGB(235, 80, 80))
	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 10
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.Text = unit.maxHp .. "/" .. unit.maxHp
	hpText.ZIndex = 2
	hpText.Parent = hpBg

	local _, enFill = bar(37, 6, Color3.fromRGB(255, 210, 60))
	enFill.Size = UDim2.fromScale(0, 1)

	-- แถบสีธาตุ
	local tag = Instance.new("Frame")
	tag.Position = UDim2.new(0, 5, 0, 4)
	tag.Size = UDim2.new(0, 6, 0, 14)
	tag.BackgroundColor3 = elementColor(unit.element)
	tag.BorderSizePixel = 0
	tag.Parent = bb

	return bb, hpFill, hpText, enFill
end

---------------------------------------------------------------- Class
function ArenaView.new(getSpeed)
	local self = setmetatable({}, ArenaView)
	self.getSpeed = getSpeed or function()
		return 1
	end
	self.arena = getArena()
	self.unitsFolder = Instance.new("Folder")
	self.unitsFolder.Name = "Units"
	self.unitsFolder.Parent = self.arena
	self.units = {}
	self.shakeOffset = CFrame.new()

	-- จุดกลางฉาก
	local slots = self.arena.Slots
	local sum, n = Vector3.zero, 0
	for _, p in ipairs(slots:GetChildren()) do
		if p:IsA("BasePart") then
			sum += p.Position
			n += 1
		end
	end
	self.center = n > 0 and sum / n or ORIGIN

	-- กล้อง: บังคับมุมทุกเฟรม (กันสคริปต์กล้องของ Roblox เปลี่ยนกลับ)
	self.cameraCFrame = CFrame.lookAt(self.center + Vector3.new(0, 13, 30), self.center + Vector3.new(0, 2, 0))
	RunService:BindToRenderStep("BattleCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = self.cameraCFrame * self.shakeOffset
		end
	end)
	return self
end

function ArenaView:t(seconds)
	return seconds / self.getSpeed()
end

function ArenaView:clear()
	for _, u in pairs(self.units) do
		u.model:Destroy()
	end
	self.units = {}
end

function ArenaView:slotCFrame(uid)
	local part = self.arena.Slots:FindFirstChild(uid)
	local pos = part and part.Position or (ORIGIN + (DEFAULT_SLOTS[uid] or Vector3.zero))
	local floorY = part and (part.Position.Y - part.Size.Y / 2) or ORIGIN.Y
	-- หันหน้าเข้าหากลางฉาก (ตามแกน X)
	local facing = Vector3.new(self.center.X, pos.Y, pos.Z)
	if (facing - pos).Magnitude < 0.01 then
		facing = pos + Vector3.new(string.sub(uid, 1, 1) == "A" and 1 or -1, 0, 0)
	end
	return CFrame.lookAt(pos, facing), floorY
end

-- units = snapshot จาก BattleEngine
function ArenaView:setup(units)
	self:clear()
	local library = ReplicatedStorage:FindFirstChild("CharacterModels")
	for _, info in ipairs(units) do
		local template = library and library:FindFirstChild(info.charId)
		local model
		if template and template:IsA("Model") then
			model = template:Clone()
		else
			model = makePlaceholder(info.charId, info.element)
		end
		local tracks = prepareModel(model)
		model.Name = info.uid
		model.Parent = self.unitsFolder

		-- วางให้เท้าแตะพื้นช่อง
		local cf, floorY = self:slotCFrame(info.uid)
		model:PivotTo(cf)
		local bbCf, size = model:GetBoundingBox()
		local bottom = bbCf.Position.Y - size.Y / 2
		model:PivotTo(cf + Vector3.new(0, floorY - bottom, 0))
		local home = model:GetPivot()

		-- ระยะจาก PrimaryPart ถึงหัวของโมเดล
		local topCf, topSize = model:GetBoundingBox()
		local topOffset = (topCf.Position.Y + topSize.Y / 2) - model.PrimaryPart.Position.Y
		local bb, hpFill, hpText, enFill = makeBillboard(info, model.PrimaryPart, topOffset)
		bb.Parent = model

		if tracks.Idle then
			tracks.Idle.Looped = true
			tracks.Idle:Play()
		end

		self.units[info.uid] = {
			info = info,
			model = model,
			home = home,
			tracks = tracks,
			billboard = bb,
			hpFill = hpFill,
			hpText = hpText,
			enFill = enFill,
			height = size.Y,
		}
	end
end

function ArenaView:play(uid, animName)
	local u = self.units[uid]
	local track = u and u.tracks[animName]
	if track then
		track:Play(0.1, 1, self.getSpeed())
		return track
	end
end

local function tweenPivot(model, target, duration)
	local value = Instance.new("CFrameValue")
	value.Value = model:GetPivot()
	local conn = value.Changed:Connect(function(cf)
		model:PivotTo(cf)
	end)
	local tw = TweenService:Create(value, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Value = target })
	tw:Play()
	tw.Completed:Wait()
	conn:Disconnect()
	value:Destroy()
end

-- พุ่งไปข้างหน้าแล้วกลับที่ (yield)
function ArenaView:lunge(uid, kind)
	local u = self.units[uid]
	if not u then
		return
	end
	self:play(uid, kind == "ult" and "Ult" or (kind == "skill" and "Skill" or "Attack"))
	local forward = u.home.LookVector * LUNGE_DISTANCE
	tweenPivot(u.model, u.home + forward, self:t(0.15))
	tweenPivot(u.model, u.home, self:t(0.15))
end

function ArenaView:hit(uid)
	local u = self.units[uid]
	if not u then
		return
	end
	self:play(uid, "Hit")
	task.spawn(function()
		local back = -u.home.LookVector
		for _, d in ipairs({ 0.6, -0.3, 0.2, 0 }) do
			u.model:PivotTo(u.home + back * d)
			task.wait(self:t(0.04))
		end
	end)
end

function ArenaView:setHp(uid, hp)
	local u = self.units[uid]
	if not u then
		return
	end
	local pct = math.clamp(hp / u.info.maxHp, 0, 1)
	TweenService:Create(u.hpFill, TweenInfo.new(self:t(0.25)), { Size = UDim2.fromScale(pct, 1) }):Play()
	u.hpText.Text = hp .. "/" .. u.info.maxHp
	if hp <= 0 then
		self:die(uid)
	end
end

function ArenaView:setEnergy(uid, energy)
	local u = self.units[uid]
	if u then
		TweenService:Create(u.enFill, TweenInfo.new(self:t(0.2)), { Size = UDim2.fromScale(math.clamp(energy / 100, 0, 1), 1) }):Play()
	end
end

function ArenaView:die(uid)
	local u = self.units[uid]
	if not u or u.dead then
		return
	end
	u.dead = true
	self:play(uid, "Death")
	task.delay(self:t(0.3), function()
		for _, d in ipairs(u.model:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 then
				TweenService:Create(d, TweenInfo.new(self:t(0.5)), { Transparency = 1 }):Play()
			elseif d:IsA("Decal") then
				TweenService:Create(d, TweenInfo.new(self:t(0.5)), { Transparency = 1 }):Play()
			end
		end
		u.billboard.Enabled = false
	end)
end

function ArenaView:popText(uid, text, color, big)
	local u = self.units[uid]
	if not u then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = u.model.PrimaryPart
	bb.AlwaysOnTop = true
	bb.Size = UDim2.new(0, 160, 0, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(math.random(-10, 10) / 10, u.height * 0.4, 0)
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = big and 34 or 26
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = bb
	bb.Parent = u.model

	local dur = self:t(0.8)
	TweenService:Create(bb, TweenInfo.new(dur, Enum.EasingStyle.Quad), {
		StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 3, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(dur), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(dur, function()
		bb:Destroy()
	end)
end

function ArenaView:shakeCamera(strength)
	strength = strength or 0.4
	task.spawn(function()
		for _ = 1, 8 do
			self.shakeOffset = CFrame.new(
				(math.random() - 0.5) * strength,
				(math.random() - 0.5) * strength,
				0
			)
			task.wait(0.03)
		end
		self.shakeOffset = CFrame.new()
	end)
end

return ArenaView
