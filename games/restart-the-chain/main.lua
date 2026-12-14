-- restart the chain: a breakpoint badge game. the eight leds are eight validators. they keep going
-- offline; move to one and press select to restart it. three down at once and the chain halts.
local N, HALT = 8, 3
local BG, ON, OFFC, BOOT, CUR, WHITE, DIM, GREEN, BAD = 0x08080E, 0x14F195, 0xE5484D, 0xF5C542, 0xFFFFFF, 0xFFFFFF, 0x8A90A8, 0x14F195, 0xE5484D
local BOX_W, BOX_H, BOX_Y = 32, 40, 86
local function box_x(i) return 10 + (i - 1) * 38 end

ui.bg(BG)
local boxes = {}
for i = 1, N do
  boxes[i] = ui.rect(box_x(i), BOX_Y, BOX_W, BOX_H, {color = ON, radius = 4})
end
local cursor = ui.rect(box_x(1) - 3, BOX_Y + BOX_H + 6, BOX_W + 6, 4, {color = CUR, radius = 2})
local slot_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local up_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 22, "Restart The Chain", {size = 32, w = ui.W, align = "center", color = GREEN})
local r1_l = ui.label(0, 62, "8 validators. They keep going offline.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r2_l = ui.label(0, 140, "LEFT and RIGHT pick one. SELECT restarts it.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r3_l = ui.label(0, 160, "3 offline at once and the chain halts.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 186, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms = true, 0
local state, boot_ms, cur, slots, acc, fail_in = {}, {}, 1, 0, 0, 0

local function offline_count()
  local n = 0
  for i = 1, N do if state[i] ~= "on" then n = n + 1 end end
  return n
end

local function paint()                 -- the screen and the eight leds show the same validators
  for i = 1, N do
    local s = state[i]
    local c = s == "on" and ON or (s == "boot" and BOOT or OFFC)
    boxes[i]:color(c)
    led.hex(i, c)
  end
  cursor:pos(box_x(cur) - 3, BOX_Y + BOX_H + 6)
  cursor:show(not over)
end

local function hud()
  slot_l:text("Slot " .. slots .. "   Best " .. best)
  up_l:text((N - offline_count()) .. "/" .. N .. " online")
end

local function rules(show)
  r1_l:show(show)
  r2_l:show(show)
  r3_l:show(show)
end

local function halt()
  over, cool_ms = true, 600
  local record = slots > best
  if record then
    best = slots
    storage.set("best", best)
  end
  msg_l:text(record and "New record!" or "SOLANA IS DOWN")
  msg_l:color(record and GREEN or BAD)
  r1_l:text("The chain halted at slot " .. slots)
  r2_l:text("Best " .. best)
  r3_l:text("")
  rules(true)
  go_l:text("SELECT to restart the chain")
  hud()
  paint()
end

local function start()
  over = false
  for i = 1, N do state[i], boot_ms[i] = "on", 0 end
  cur, slots, acc, fail_in = 1, 0, 0, 1500
  msg_l:text("")
  rules(false)
  go_l:text("")
  hud()
  paint()
end

local function knock_out()             -- one online validator goes offline
  local up = {}
  for i = 1, N do if state[i] == "on" then up[#up + 1] = i end end
  if #up == 0 then return end
  state[up[math.random(#up)]] = "off"
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  if over then
    cool_ms = math.max(0, cool_ms - ms)
    return
  end
  local changed = false
  acc = acc + ms
  while acc >= 400 do                  -- a slot every 400 ms, like mainnet
    acc = acc - 400
    slots = slots + 1
    changed = true
  end
  for i = 1, N do
    if state[i] == "boot" then
      boot_ms[i] = boot_ms[i] - ms
      if boot_ms[i] <= 0 then state[i], changed = "on", true end
    end
  end
  fail_in = fail_in - ms
  if fail_in <= 0 then
    knock_out()
    if slots > 60 and math.random() < 0.2 then knock_out() end   -- a spam wave takes out two
    fail_in = math.max(380, 1600 - 9 * slots) * (0.6 + math.random() * 0.8)
    changed = true
  end
  if offline_count() >= HALT then return halt() end
  if changed then
    hud()
    paint()
  end
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if over then
    if key == "select" and not rep and cool_ms == 0 then start() end
    return true
  end
  if key == "left" then
    cur = cur == 1 and N or cur - 1
  elseif key == "right" then
    cur = cur == N and 1 or cur + 1
  elseif key == "select" and not rep and state[cur] == "off" then
    state[cur], boot_ms[cur] = "boot", 500           -- it takes half a second to come back
  end
  paint()
  return true
end

for i = 1, N do state[i], boot_ms[i] = "on", 0 end
hud()
paint()
