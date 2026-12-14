-- toly chase: a breakpoint badge game (fan-made parody). chase toly around the venue for selfies, dodge security.
local W, H = 80, 54                    -- canvas pixels, shown 4x on the 320x216 screen
local TOP = 5                          -- play area starts below the hud
local ROUND_MS = 45000
local FLOOR, TILE, GUARD_C = 0x101018, 0x16161F, 0x2B2B3A
local WHITE, DIM, GREEN, BAD, PURPLE = 0xFFFFFF, 0x8A90A8, 0x14F195, 0xE5484D, 0x9945FF

local fan = ui.load({                  -- you, with a phone up
  "..aaa..",
  ".aaaaa.",
  "..www..",
  ".aaaaaw",
  "a.aaa.w",
  "..a.a..",
  "..a.a..",
})
local toly = ui.load({                 -- a purple-hoodie founder with glasses
  "..kkk..",
  ".kwwwk.",
  ".kkwkk.",
  ".ppppp.",
  "ppppppp",
  "..p.p..",
  "..k.k..",
})
local guard = ui.load({
  ".kkkkk.",
  "..www..",
  ".kkkkk.",
  "kkyykkk",
  "k.kkk.k",
  "..k.k..",
  "..k.k..",
})

ui.bg(FLOOR)
local cv = ui.canvas(0, 0, W, H, {scale = 4, color = FLOOR})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local time_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local pop_l = ui.label(0, 30, "", {size = 20, w = ui.W, align = "center", color = GREEN})
local msg_l = ui.label(0, 26, "Toly Chase", {size = 32, w = ui.W, align = "center", color = PURPLE})
local r1_l = ui.label(0, 76, "D-pad: run after toly.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r2_l = ui.label(0, 96, "Touch him for a selfie. He gets faster.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r3_l = ui.label(0, 116, "Avoid security. They stun you.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r4_l = ui.label(0, 136, "45 seconds. Most selfies wins.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 170, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms, pop_ms = true, 0, 0
local px, py, tx, ty, tvx, tvy, tspeed, dash_ms, dash_cd, stun_ms, left_ms, score, guards = 10, 30, 60, 30, 0, 0, 16, 0, 0, 0, ROUND_MS, 0, {}
local led_t

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function hud()
  score_l:text("Selfies " .. score .. "   Best " .. best)
  local s = math.ceil(left_ms / 1000)
  time_l:text(over and "" or (s .. "s"))
end

local function flash(r, g, b, ms)
  for i = 1, led.count do led.set(i, r, g, b) end
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(ms or 150, function() led.off(); led_t = nil end)
end

local function rules(show)
  r1_l:show(show)
  r2_l:show(show)
  r3_l:show(show)
  r4_l:show(show)
end

local function place_toly()            -- somewhere far from you
  for _ = 1, 10 do
    tx, ty = math.random(4, W - 8), math.random(TOP + 2, H - 8)
    if math.abs(tx - px) + math.abs(ty - py) > 30 then break end
  end
  local a = math.random() * 6.283
  tvx, tvy = math.cos(a), math.sin(a)
end

local function start()
  over, pop_ms = false, 0
  px, py, tspeed, dash_ms, dash_cd, stun_ms, left_ms, score = 10, 30, 16, 0, 0, 0, ROUND_MS, 0
  place_toly()
  guards = {}
  for i = 1, 2 do
    local a = math.random() * 6.283
    guards[i] = {x = math.random(25, 55), y = math.random(TOP + 5, H - 10), vx = math.cos(a) * 11, vy = math.sin(a) * 11}
  end
  msg_l:text("")
  rules(false)
  go_l:text("")
  hud()
end

local function finish()
  over, cool_ms = true, 500
  local record = score > best
  if record then
    best = score
    storage.set("best", best)
  end
  pop_l:text("")
  msg_l:text(record and "New record!" or "Time's up")
  msg_l:color(record and GREEN or PURPLE)
  r1_l:text(score .. " selfies with toly")
  r2_l:text("Best " .. best)
  r3_l:text("")
  r4_l:text("")
  rules(true)
  go_l:text("SELECT to chase again")
  hud()
end

local function play(ms, dt)
  left_ms = left_ms - ms
  if left_ms <= 0 then return finish() end
  if pop_ms > 0 then
    pop_ms = pop_ms - ms
    if pop_ms <= 0 then pop_l:text("") end
  end
  dash_ms = math.max(0, dash_ms - ms)
  dash_cd = math.max(0, dash_cd - ms)

  if stun_ms > 0 then                               -- stunned: you cannot move
    stun_ms = stun_ms - ms
  else
    local k = sys.keys and sys.keys() or {}
    local step = 24 * dt
    if k.left then px = px - step end
    if k.right then px = px + step end
    if k.up then py = py - step end
    if k.down then py = py + step end
    px, py = clamp(px, 0, W - 7), clamp(py, TOP, H - 7)
  end

  -- toly runs away from you, wanders a bit, and dashes sideways when you get close
  local dx, dy = tx - px, ty - py
  local d = math.sqrt(dx * dx + dy * dy) + 0.01
  if d < 11 and dash_cd == 0 then
    local side = math.random() < 0.5 and 1 or -1
    tvx, tvy = -dy / d * side, dx / d * side
    dash_ms, dash_cd = 320, 1300
  elseif dash_ms == 0 then
    tvx = tvx * 0.9 + (dx / d) * 0.1 + (math.random() - 0.5) * 0.15
    tvy = tvy * 0.9 + (dy / d) * 0.1 + (math.random() - 0.5) * 0.15
  end
  local n = math.sqrt(tvx * tvx + tvy * tvy) + 0.01
  local sp = tspeed * (dash_ms > 0 and 1.8 or 1) * dt
  tx, ty = tx + tvx / n * sp, ty + tvy / n * sp
  if tx < 0 or tx > W - 7 then tvx = -tvx; tvy = tvy + (math.random() - 0.5) end
  if ty < TOP or ty > H - 7 then tvy = -tvy; tvx = tvx + (math.random() - 0.5) end
  tx, ty = clamp(tx, 0, W - 7), clamp(ty, TOP, H - 7)

  if math.abs(tx - px) < 5 and math.abs(ty - py) < 5 then   -- selfie
    score = score + 1
    tspeed = math.min(24, tspeed + 0.8)
    pop_l:text("SELFIE!")
    pop_l:color(GREEN)
    pop_ms = 600
    flash(255, 255, 255, 120)
    place_toly()
  end

  for _, g in ipairs(guards) do
    g.x, g.y = g.x + g.vx * dt, g.y + g.vy * dt
    if g.x < 0 or g.x > W - 7 then g.vx = -g.vx; g.x = clamp(g.x, 0, W - 7) end
    if g.y < TOP or g.y > H - 7 then g.vy = -g.vy; g.y = clamp(g.y, TOP, H - 7) end
    if stun_ms <= 0 and math.abs(g.x - px) < 5 and math.abs(g.y - py) < 5 then
      stun_ms = 1000
      pop_l:text("SECURITY!")
      pop_l:color(BAD)
      pop_ms = 800
      flash(255, 40, 40, 300)
    end
  end
  hud()
end

local function draw()
  cv:clear()
  for y = TOP, H, 6 do                              -- carpet tiles
    for x = (y // 6) % 2 * 6, W, 12 do cv:rect(x, y, 6, 6, TILE) end
  end
  if over then return end
  for _, g in ipairs(guards) do cv:image(guard, math.floor(g.x), math.floor(g.y)) end
  cv:image(toly, math.floor(tx), math.floor(ty))
  if stun_ms <= 0 or (stun_ms // 100) % 2 == 0 then cv:image(fan, math.floor(px), math.floor(py)) end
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
  if over and key == "select" and not rep and cool_ms == 0 then start() end
  return true
end

hud()
draw()
