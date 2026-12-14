-- mert's rpc rush: a breakpoint badge game (fan-made parody). requests fall down four lanes;
-- press the lane's direction as each one reaches the line to serve it.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local LANES = {"left", "up", "down", "right"}
local LANE_OF = {left = 1, up = 2, down = 3, right = 4}
local LX, LW = 24, 28                  -- first lane x, lane width
local HIT_Y, WINDOW, PH = 90, 7, 5     -- hit line, how far from it still counts, packet height
local MAX_HP = 5
local BG, LANE_C, LINE_C, GREEN, BAD, ORANGE = 0x0A0A0F, 0x14141D, 0x3A3A55, 0x14F195, 0xE5484D, 0xFF8A00
local WHITE, DIM = 0xFFFFFF, 0x8A90A8
local COLS = {0x9945FF, 0x00C2FF, 0xEB54BC, 0x14F195}

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = BG})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local hp_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local pop_l = ui.label(0, 60, "", {size = 20, w = ui.W, align = "center", color = GREEN})
local msg_l = ui.label(0, 22, "Mert's RPC Rush", {size = 32, w = ui.W, align = "center", color = ORANGE})
local r1_l = ui.label(0, 70, "Requests fall down four lanes.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r2_l = ui.label(0, 90, "Press that direction when one hits the line.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r3_l = ui.label(0, 110, "Miss 5 and the RPC goes down.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r4_l = ui.label(0, 130, "Keep a combo for bonus points.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 152, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

for i, name in ipairs({"LEFT", "UP", "DOWN", "RIGHT"}) do     -- lane names under the hit line
  ui.label(2 * (LX + (i - 1) * LW), 2 * HIT_Y + 8, name, {size = 12, w = 2 * LW, align = "center", color = COLS[i]})
end

local best = storage.get("best") or 0
local over, cool_ms, pop_ms = true, 0, 0
local packets, score, combo, hp, spawn_in, served, glow = {}, 0, 0, MAX_HP, 0, 0, {0, 0, 0, 0}

local function lane_x(i) return LX + (i - 1) * LW end

local function hud()
  score_l:text("Score " .. score .. (combo >= 5 and ("  x" .. combo) or ""))
  hp_l:text("Uptime " .. hp .. "/" .. MAX_HP)
  for i = 1, 5 do                      -- top leds show uptime
    if i <= hp then led.set(i, 255, 138, 0) else led.set(i, 0, 0, 0) end
  end
end

local function pop(text, color)
  pop_l:text(text)
  pop_l:color(color)
  pop_ms = 350
end

local function rules(show)
  r1_l:show(show)
  r2_l:show(show)
  r3_l:show(show)
  r4_l:show(show)
end

local function game_over()
  over, cool_ms = true, 500
  packets = {}
  local record = score > best
  if record then
    best = score
    storage.set("best", best)
  end
  led.off()
  pop_l:text("")
  msg_l:text(record and "New record!" or "RPC DOWN")
  msg_l:color(record and GREEN or BAD)
  r1_l:text("Served " .. served .. " requests")
  r2_l:text("Score " .. score .. "   Best " .. best)
  r3_l:text("")
  r4_l:text("")
  rules(true)
  go_l:text("SELECT to restart the RPC")
  hud()
end

local function start()
  over, pop_ms = false, 0
  packets, score, combo, hp, spawn_in, served = {}, 0, 0, MAX_HP, 600, 0
  msg_l:text("")
  rules(false)
  go_l:text("")
  hud()
end

local function miss(text)
  combo = 0
  hp = hp - 1
  pop(text, BAD)
  led.set(7, 255, 40, 40)
  led.set(8, 255, 40, 40)
  timer.after(150, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0) end)
  if hp <= 0 then return game_over() end
  hud()
end

local function play(ms, dt)
  if pop_ms > 0 then
    pop_ms = pop_ms - ms
    if pop_ms <= 0 then pop_l:text("") end
  end
  for i = 1, 4 do glow[i] = math.max(0, glow[i] - ms) end
  local speed = 40 + math.min(served, 80) * 0.6     -- px a second
  spawn_in = spawn_in - ms
  if spawn_in <= 0 then
    packets[#packets + 1] = {lane = math.random(4), y = -PH}
    if served >= 25 and math.random() < 0.25 then   -- later on, two at once
      local other = math.random(3)
      if other >= packets[#packets].lane then other = other + 1 end
      packets[#packets + 1] = {lane = other, y = -PH}
    end
    spawn_in = math.max(260, 820 - 8 * served) * (0.8 + math.random() * 0.4)
  end
  for i = #packets, 1, -1 do
    local p = packets[i]
    p.y = p.y + speed * dt
    if p.y > HIT_Y + WINDOW then                    -- it slipped past the line
      table.remove(packets, i)
      miss("429")
      if over then return end
    end
  end
end

local function press(lane)
  local hit_i, hit_d
  for i, p in ipairs(packets) do
    local d = math.abs(p.y + PH / 2 - HIT_Y)
    if p.lane == lane and d <= WINDOW and (not hit_d or d < hit_d) then hit_i, hit_d = i, d end
  end
  glow[lane] = 120
  if not hit_i then return miss("timeout") end      -- pressing with nothing there is a wasted call
  table.remove(packets, hit_i)
  served = served + 1
  combo = combo + 1
  score = score + (hit_d <= 2 and 2 or 1) + combo // 5
  pop(hit_d <= 2 and "200 OK!" or "200", GREEN)
  led.hex(6, COLS[lane])
  timer.after(100, function() led.set(6, 0, 0, 0) end)
  hud()
end

local function draw()
  cv:clear()
  for i = 1, 4 do
    local x = lane_x(i)
    cv:rect(x + 1, 0, LW - 2, H, glow[i] > 0 and LINE_C or LANE_C)
  end
  cv:rect(LX, HIT_Y - 1, LW * 4, 2, LINE_C)
  for _, p in ipairs(packets) do
    cv:rect(lane_x(p.lane) + 4, math.floor(p.y), LW - 8, PH, COLS[p.lane])
  end
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  if over then
    cool_ms = math.max(0, cool_ms - ms)
  else
    play(ms, ms / 1000)
  end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep then return true end
  if over then
    if key == "select" and cool_ms == 0 then start() end
  elseif LANE_OF[key] then
    press(LANE_OF[key])
  end
  return true
end

hud()
draw()
