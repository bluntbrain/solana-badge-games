-- slot leader: a breakpoint badge game. a light runs across six slots and the top leds; press when it is on yours.
local BG, OFF, RUN, GREEN, BAD, WHITE, DIM = 0x09080F, 0x1B1C2A, 0x9945FF, 0x14F195, 0xE5484D, 0xFFFFFF, 0x8A90A8
local N, SLOT_W, SLOT_H, SLOT_Y = 6, 44, 56, 78
local function slot_x(i) return 8 + (i - 1) * 52 end

ui.bg(BG)
local slots = {}
for i = 1, N do slots[i] = ui.rect(slot_x(i), SLOT_Y, SLOT_W, SLOT_H, {color = OFF, radius = 6}) end
local mark_top = ui.rect(slot_x(1), SLOT_Y - 10, SLOT_W, 5, {color = GREEN, radius = 2})   -- brackets on your slot
local mark_bot = ui.rect(slot_x(1), SLOT_Y + SLOT_H + 5, SLOT_W, 5, {color = GREEN, radius = 2})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 22, "Slot Leader", {size = 32, w = ui.W, align = "center", color = RUN})
local status_l = ui.label(0, 156, "Press SELECT when the light is on your slot.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 180, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms = true, 0
local cur, dir, target, step_ms, acc, score, lives, pop_ms = 1, 1, 4, 220, 0, 0, 3, 0

local function paint()                 -- the screen and the six top leds show the same thing
  for i = 1, N do
    local on_target = i == target and not over
    if i == cur then
      slots[i]:color(on_target and GREEN or RUN)
      led.hex(i, on_target and GREEN or RUN)
    else
      slots[i]:color(OFF)
      if on_target then led.set(i, 0, 60, 30) else led.set(i, 0, 0, 0) end
    end
  end
end

local function hud()
  score_l:text("Blocks " .. score .. "   Best " .. best)
  lives_l:text("Lives " .. lives)
  mark_top:pos(slot_x(target), SLOT_Y - 10)
  mark_bot:pos(slot_x(target), SLOT_Y + SLOT_H + 5)
  local r = lives >= 2 and 0 or 255                 -- side leds: green, then red on the last life
  local g = lives >= 2 and 255 or 0
  led.set(7, r, g, 0)
  if lives >= 3 then led.set(8, 0, 255, 0) else led.set(8, 0, 0, 0) end
end

local function say(text, color)
  status_l:text(text)
  status_l:color(color)
  pop_ms = 700
end

local function game_over()
  over, cool_ms = true, 400
  local record = score > best
  if record then
    best = score
    storage.set("best", best)
  end
  hud()
  msg_l:text(record and "New ATH!" or "DELINQUENT")
  msg_l:color(record and GREEN or BAD)
  status_l:text("Blocks " .. score .. "   Best " .. best)
  status_l:color(WHITE)
  go_l:text("SELECT to validate again")
  paint()
end

local function start()
  over = false
  cur, dir, target, step_ms, acc, score, lives, pop_ms = 1, 1, math.random(3, N), 220, 0, 0, 3, 0
  msg_l:text("")
  go_l:text("")
  status_l:text("Wait for the light. SELECT on your slot.")
  status_l:color(DIM)
  hud()
  paint()
end

local function press()
  if cur == target then
    score = score + 1
    step_ms = math.max(55, step_ms * 0.93)          -- the light speeds up with every block
    local nxt = math.random(1, N - 1)               -- a new slot, never the same one
    if nxt >= target then nxt = nxt + 1 end
    target = nxt
    say("Block produced", GREEN)
  else
    lives = lives - 1
    say("Skipped slot", BAD)
    if lives <= 0 then return game_over() end
  end
  hud()
  paint()
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  cool_ms = math.max(0, cool_ms - ms)
  if not over and pop_ms > 0 then
    pop_ms = pop_ms - ms
    if pop_ms <= 0 then
      status_l:text("")
    end
  end
  acc = acc + ms
  local moved = false
  while acc >= step_ms do                           -- the light bounces between slot 1 and slot 6
    acc = acc - step_ms
    cur = cur + dir
    if cur > N then cur, dir = N - 1, -1 elseif cur < 1 then cur, dir = 2, 1 end
    moved = true
  end
  if moved then paint() end
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep or key ~= "select" then return true end
  if over then
    if cool_ms == 0 then start() end
  else
    press()
  end
  return true
end

hud()
paint()
