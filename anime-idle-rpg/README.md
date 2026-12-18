# Anime Idle RPG (Turn-based) — Roblox

เกมเก็บตัวละครแนวอนิเมะ ทีมสู้กันเองแบบผลัดกันตี (Turn-based) และ AFK ได้

## สถานะตอนนี้ (ขั้นที่ 1: ระบบต่อสู้)
- [x] เอนจินต่อสู้ Turn-based คำนวณบนเซิร์ฟเวอร์ (กันโกง) เรียงคนตีตาม Speed
- [x] ตีปกติ / สกิล (คูลดาวน์) / อัลติเมต (พลังเต็ม 100)
- [x] ธาตุ 6 ธาตุ ชนะทาง x1.3 แพ้ทาง x0.8, คริติคอล 10% x1.5
- [x] ตัวละคร 12 ตัว (Common 5 / Rare 4 / Epic 2 / Legendary 1) + ศัตรู 5 แบบ
- [x] ด่าน 30 ด่าน บอสทุก 5 ด่าน
- [x] ฉากต่อสู้ 3D ใส่โมเดลตัวละครเองได้ (ไม่มีโมเดลจะใช้หุ่นสีแทน), ปุ่ม Auto, ความเร็ว 1x/2x/3x
- [ ] บันทึกข้อมูล (DataStore)
- [ ] ตู้สุ่ม + ระบบการันตี + แสดงอัตรา
- [ ] อัปเลเวล / อัปดาว / จัดทีม
- [ ] รางวัลตอน AFK
- [ ] Game Pass / Dev Product

## วิธีเอาเข้า Roblox Studio (ใช้ Rojo)
1. ติดตั้ง Rojo: https://rojo.space/docs/v7/getting-started/installation/
   - ปลั๊กอินใน Studio และตัว CLI
2. เปิด terminal ในโฟลเดอร์นี้ (`anime-idle-rpg`) แล้วรัน
   ```
   rojo serve
   ```
3. เปิด Roblox Studio → Baseplate ใหม่ → แท็บ Plugins → Rojo → **Connect**
4. กด **Play** แล้วกดปุ่ม Fight หรือเปิด Auto

## ใส่โมเดลตัวละคร
1. ใน Studio: Explorer → ReplicatedStorage → สร้าง **Folder** ชื่อ `CharacterModels`
2. วาง **Model** ตัวละครลงไป แล้วตั้งชื่อตาม id เช่น `blaze_rookie`, `stone_guard`, `slime`
   (id ทั้งหมดอยู่ใน `src/shared/Config/Characters.lua` ทั้งตัวละครและศัตรู)
3. ให้โมเดล**หันหน้าไปทาง -Z** (ทิศ Front ของ PrimaryPart) จะยืนหันเข้าหาศัตรูเอง
4. แอนิเมชัน (ไม่ใส่ก็ได้): ในโมเดลต้องมี `Humanoid` หรือ `AnimationController`
   และ Folder ชื่อ `Animations` ที่มี Animation ชื่อ `Idle`, `Attack`, `Skill`, `Ult`, `Hit`, `Death`
5. กด **File → Save** เก็บไฟล์ .rbxl (Rojo ไม่ยุ่งกับ Folder นี้)

## แต่งฉากเอง (ไม่ทำก็ได้)
สร้าง Model ชื่อ `BattleArena` ใน Workspace ข้างในมี Folder `Slots`
และ Part ชื่อ `A1` `A2` `A3` `A4` (ทีมเรา) `B1` `B2` `B3` `B4` (ศัตรู) — 1-2 แถวหน้า, 3-4 แถวหลัง
ถ้าไม่มี ระบบสร้างลานให้เองที่ความสูง Y = 200

## โครงสร้าง
```
src/shared/Config/Characters.lua   ข้อมูลตัวละครและศัตรู (แก้สเตตัสที่นี่)
src/shared/Config/Stages.lua       สูตรสร้างด่านและความยาก
src/shared/Config/Elements.lua     ธาตุและการชนะทาง
src/shared/Battle/BattleEngine.lua เอนจินต่อสู้ (logic ล้วน ไม่ใช้ Roblox API)
src/server/BattleService.server.lua รับคำขอสู้ คำนวณ ให้รางวัล
src/client/BattleUI.client.lua     HUD ปุ่ม และเล่น log การต่อสู้
src/client/ArenaView.lua           ฉาก 3D โมเดล กล้อง เอฟเฟกต์
tests/battle_test.lua              ทดสอบเอนจินนอก Studio
```

## รันเทส (ไม่ต้องเปิด Studio)
ดาวน์โหลด Luau CLI จาก https://github.com/luau-lang/luau/releases แล้วรัน
```
luau tests/battle_test.lua
```

## หมายเหตุ
- ตัวละครทั้งหมดเป็นตัวออริจินัล ห้ามใช้ชื่อหรือหน้าตาตัวละครจากอนิเมะจริง (เสี่ยงโดนลบเกม)
- ตอนนี้ทีมได้ EXP รวม ทุก 100 EXP ขึ้น 1 เลเวล (ชั่วคราว) และออกเกมแล้วข้อมูลหาย
