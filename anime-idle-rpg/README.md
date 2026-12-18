# Anime Idle RPG (Turn-based) — Roblox

เกมเก็บตัวละครแนวอนิเมะ ทีมสู้กันเองแบบผลัดกันตี (Turn-based) และ AFK ได้

## สถานะตอนนี้ (ขั้นที่ 1: ระบบต่อสู้)
- [x] เอนจินต่อสู้ Turn-based คำนวณบนเซิร์ฟเวอร์ (กันโกง) เรียงคนตีตาม Speed
- [x] ตีปกติ / สกิล (คูลดาวน์) / อัลติเมต (พลังเต็ม 100)
- [x] ธาตุ 6 ธาตุ ชนะทาง x1.3 แพ้ทาง x0.8, คริติคอล 10% x1.5
- [x] ตัวละคร 12 ตัว (Common 5 / Rare 4 / Epic 2 / Legendary 1) + ศัตรู 5 แบบ
- [x] ด่าน 30 ด่าน บอสทุก 5 ด่าน
- [x] หน้าจอต่อสู้ชั่วคราว (กล่องสีแทนตัวละคร), ปุ่ม Auto, ความเร็ว 1x/2x/3x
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

## โครงสร้าง
```
src/shared/Config/Characters.lua   ข้อมูลตัวละครและศัตรู (แก้สเตตัสที่นี่)
src/shared/Config/Stages.lua       สูตรสร้างด่านและความยาก
src/shared/Config/Elements.lua     ธาตุและการชนะทาง
src/shared/Battle/BattleEngine.lua เอนจินต่อสู้ (logic ล้วน ไม่ใช้ Roblox API)
src/server/BattleService.server.lua รับคำขอสู้ คำนวณ ให้รางวัล
src/client/BattleUI.client.lua     หน้าจอและแอนิเมชัน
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
