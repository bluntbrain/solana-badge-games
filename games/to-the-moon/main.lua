-- to the moon: a breakpoint badge game. tap to boost a rocket through the gaps between red candles.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local SKY, RED, WICK, MOON, CRATER, STAR = 0x05060F, 0xE5484D, 0xA83238, 0xECE9D2, 0xBDB9A0, 0x8A90A8
local WHITE, DIM = 0xFFFFFF, 0x8A90A8
local RX, RW, RH = 28, 12, 7           -- rocket x, width, height
local GRAVITY, BOOST = 260, -95        -- px/s^2 down, px/s up on a tap
local PIL_W, SPACING = 12, 64
local GRAD = {0x9945FF, 0x8752F3, 0x5497D5, 0x43B4CA, 0x28E0B9, 0x14F195}

local rocket = ui.load({
  "pp..........",
  ".pwwwww.....",
  ".wwwwbbww...",
  ".wwwwbbwwww.",
  ".wwwwbbww...",
  ".pwwwww.....",
  "pp..........",
})

local stars = {}
for i = 1, 16 do stars[i] = {x = math.random(0, W - 1), y = math.random(0, H - 1)} end

ui.bg(SKY)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = SKY})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local best_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 70, "To The Moon", {size = 32, w = ui.W, align = "center", color = 0x14F195})
local sub_l = ui.label(0, 116, "SELECT boosts. Dodge the red candles.", {size = 14, w = ui.W, align = "center", color = WHITE})
local sub2_l = ui.label(0, 138, "SELECT to launch", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, dead_ms, cool_ms = true, 0, 0
local ry, vy, pillars, score, scroll, flame_ms, bob = H / 2 - 3, 0, {}, 0, 0, 0, 0
local led_t

local function hud()
  score_l:text("Score " .. score)
  best_l:text("Best " .. best)
  for i = 1, 6 do                      -- altimeter: one top led per 5 points, in the solana gradient
    if score >= i * 5 then led.hex(i, GRAD[i]) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(200, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function spawn()
  local gh = math.max(30, 46 - score // 3)
  local lo, hi = 10, H - gh - 10
  local prev = pillars[#pillars]
  if prev then                         -- keep the next gap reachable from the last one
    lo = math.max(lo, prev.gy - 34)
    hi = math.min(hi, prev.gy + 34)
  end
  pillars[#pillars + 1] = {x = W, gy = math.random(lo, hi), gh = gh}
end

local function crash()
  dead_ms = 700
  flash(255, 40, 40)
end

local function game_over()
  over, cool_ms = true, 400
  pillars = {}
  local ath = score > best
  if ath then
    best = score
    storage.set("best", best)
  end
  msg_l:text(ath and "New ATH!" or "REKT")
  sub_l:text("Score " .. score .. "   Best " .. best)
  sub2_l:text("SELECT to launch again")
  hud()
end

local function start()
  over, dead_ms = false, 0
  ry, vy, pillars, score, flame_ms = H / 2 - 3, BOOST, {}, 0, 200
  msg_l:text("")
  sub_l:text("")
  sub2_l:text("")
  hud()
end

local function play(ms, dt)
  flame_ms = math.max(0, flame_ms - ms)
  local speed = 48 + math.min(score, 45)            -- px a second, faster as you climb
  scroll = scroll + speed * dt
  vy = vy + GRAVITY * dt
  ry = ry + vy * dt
  if ry < 0 then ry, vy = 0, 0 end
  if ry > H - RH then return crash() end

  local last = pillars[#pillars]
  if not last or last.x <= W - SPACING then spawn() end

  for i = #pillars, 1, -1 do
    local p = pillars[i]
    p.x = p.x - speed * dt
    if p.x + PIL_W < 0 then
      table.remove(pillars, i)
    else
      if not p.passed and p.x + PIL_W < RX then
        p.passed = true
        score = score + 1
        flash(0, 255, 120)
        hud()
      end
      -- the wicks are see-through for collisions, so the gap is 2 px kinder than it looks
      local in_x = RX + RW - 2 > p.x and RX + 1 < p.x + PIL_W
      if in_x and (ry + 1 < p.gy - 2 or ry + RH - 1 > p.gy + p.gh + 2) then return crash() end
    end
  end
end

local function draw()
  cv:clear()
  local off = math.floor(scroll * 0.3)
  for _, s in ipairs(stars) do cv:pixel((s.x - off) % W, s.y, STAR) end
  for dy = -9, 9 do                                 -- the moon
    local half = math.floor(math.sqrt(81 - dy * dy))
    cv:line(140 - half, 18 + dy, 140 + half, 18 + dy, MOON)
  end
  cv:rect(136, 14, 3, 2, CRATER)
  cv:rect(143, 20, 2, 2, CRATER)
  cv:pixel(139, 23, CRATER)

  for _, p in ipairs(pillars) do
    local x, top, bot = math.floor(p.x), p.gy, p.gy + p.gh
    cv:rect(x, 0, PIL_W, top - 4, RED)
    cv:rect(x + 5, top - 4, 2, 4, WICK)
    cv:rect(x + 5, bot, 2, 4, WICK)
    cv:rect(x, bot + 4, PIL_W, H - bot - 4, RED)
  end

  local y = math.floor(ry)
  if dead_ms > 0 then                               -- explosion
    cv:rect(RX, y - 1, 10, 9, 0xFF8A00)
    cv:rect(RX + 2, y + 1, 6, 5, 0xFFD23F)
    cv:rect(RX + 4, y + 2, 2, 3, WHITE)
    return
  end
  if flame_ms > 0 or over then
    cv:rect(RX - 3, y + 2, 3, 3, 0xFF8A00)
    cv:rect(RX - 5, y + 3, 2, 1, 0xFFD23F)
  end
  cv:image(rocket, RX, y)
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  local dt = ms / 1000
  if over then                                      -- title and game-over: the rocket idles
    cool_ms = math.max(0, cool_ms - ms)
    bob = bob + dt
    ry = H / 2 - 3 + math.sin(bob * 3) * 3
    scroll = scroll + 20 * dt
  elseif dead_ms > 0 then
    dead_ms = dead_ms - ms
    if dead_ms <= 0 then game_over() end
  else
    play(ms, dt)
  end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep then return true end
  if over then
    if key == "select" and cool_ms == 0 then start() end
  elseif dead_ms <= 0 and (key == "select" or key == "up") then
    vy, flame_ms = BOOST, 150
  end
  return true
end

hud()
draw()
