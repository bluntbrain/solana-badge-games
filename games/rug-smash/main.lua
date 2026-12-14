-- rug smash: a breakpoint badge game. smash rugs with the d-pad before they get pulled, spare the builders.
local W, H = 80, 54                    -- canvas pixels, shown 4x on the 320x216 screen
local BG, HOLE, RIM, HIT, BAD = 0x0D0B14, 0x1F1B2E, 0x3A3357, 0x14F195, 0xE5484D
local WHITE, DIM, PINK = 0xFFFFFF, 0x8A90A8, 0xEB54BC
local PAD_W, PAD_H = 18, 13
local ORDER = {"up", "left", "right", "down"}
local POS = {up = {31, 5}, left = {8, 21}, right = {54, 21}, down = {31, 37}}   -- pad top-left corners

local rug = ui.load({
  "w.w.w.w.w.w.",
  "mmmmmmmmmmmm",
  "myyyyyyyyyym",
  "mymmmmmmmmym",
  "mymmmmmmmmym",
  "myyyyyyyyyym",
  "mmmmmmmmmmmm",
  ".w.w.w.w.w.w",
})
local dev = ui.load({                  -- a friendly green builder
  "..ggggg..",
  ".ggggggg.",
  "ggkgggkgg",
  "ggggggggg",
  "gkgggggkg",
  "ggkkkkkgg",
  ".ggggggg.",
  "..ggggg..",
})

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 4, color = BG})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local pop_l = ui.label(0, 96, "", {size = 20, w = ui.W, align = "center", color = WHITE})
local msg_l = ui.label(0, 22, "Rug Smash", {size = 32, w = ui.W, align = "center", color = PINK})
local sub_l = ui.label(0, 66, "Smash rugs with the D-pad.", {size = 14, w = ui.W, align = "center", color = WHITE})
local sub2_l = ui.label(0, 86, "Do not hit the green builders.", {size = 14, w = ui.W, align = "center", color = WHITE})
local leg1_l = ui.label(84, 148, "SMASH", {size = 12, color = PINK})
local leg2_l = ui.label(184, 148, "SPARE", {size = 12, color = HIT})
local go_l = ui.label(0, 176, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, intro, cool_ms = true, true, 0
local pads, score, lives, spawn_in, pop_ms = {}, 0, 3, 0, 0
local led_t
for _, n in ipairs(ORDER) do pads[n] = {ttl = 0, fx_ms = 0} end

local function hud()
  score_l:text("Score " .. score .. "   Best " .. best)
  lives_l:text("Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 235, 84, 188) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(200, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function pop(text, color)        -- a short shout in the middle of the pads
  pop_l:text(text)
  pop_l:color(color)
  pop_ms = 450
end

local function game_over()
  over, cool_ms = true, 400
  for _, n in ipairs(ORDER) do pads[n].kind, pads[n].fx_ms = nil, 0 end
  if score > best then
    best = score
    storage.set("best", best)
  end
  hud()
  pop_l:text("")
  msg_l:text("RUGGED")
  sub_l:text("Score " .. score .. "   Best " .. best)
  go_l:text("SELECT to try again")
end

local function lose_life()
  lives = lives - 1
  flash(255, 40, 40)
  if lives <= 0 then return game_over() end
  hud()
end

local function start()
  over, intro = false, false
  score, lives, spawn_in, pop_ms = 0, 3, 600, 0
  for _, n in ipairs(ORDER) do pads[n].kind, pads[n].fx_ms = nil, 0 end
  msg_l:text("")
  sub_l:text("")
  sub2_l:text("")
  leg1_l:text("")
  leg2_l:text("")
  go_l:text("")
  hud()
end

local function spawn()
  local level = score // 5
  local max_up = level < 2 and 1 or (level < 6 and 2 or 3)
  local empty = {}
  for _, n in ipairs(ORDER) do
    local p = pads[n]
    if not p.kind and p.fx_ms <= 0 then empty[#empty + 1] = p end
  end
  local busy = 0
  for _, n in ipairs(ORDER) do if pads[n].kind then busy = busy + 1 end end
  if #empty == 0 or busy >= max_up then return end
  local p = empty[math.random(#empty)]
  p.kind = math.random() < 0.75 and "rug" or "dev"
  p.ttl = math.max(600, 1500 - 70 * level)          -- how long it stays up
end

local function play(ms)
  for _, n in ipairs(ORDER) do
    local p = pads[n]
    if p.fx_ms > 0 then p.fx_ms = p.fx_ms - ms end
    if p.kind then
      p.ttl = p.ttl - ms
      if p.ttl <= 0 then
        local was = p.kind
        p.kind = nil
        if was == "rug" then                        -- the rug got pulled
          p.fx_ms, p.fx_col = 250, BAD
          pop("RUGGED!", BAD)
          lose_life()
          if over then return end
        end
      end
    end
  end
  spawn_in = spawn_in - ms
  if spawn_in <= 0 then
    spawn()
    spawn_in = math.max(350, 900 - 45 * (score // 5))
  end
end

local function draw()
  cv:clear()
  if over then
    if intro then                                   -- legend on the first screen
      cv:image(rug, 22, 27)
      cv:image(dev, 47, 27)
    end
    return
  end
  for _, n in ipairs(ORDER) do
    local p, x, y = pads[n], POS[n][1], POS[n][2]
    cv:rect(x - 1, y - 1, PAD_W + 2, PAD_H + 2, RIM)
    cv:rect(x, y, PAD_W, PAD_H, p.fx_ms > 0 and p.fx_col or HOLE)
    if p.kind == "rug" then
      cv:image(rug, x + 3, y + 3)
    elseif p.kind == "dev" then
      cv:image(dev, x + 4, y + 3)
    end
  end
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  if over then
    cool_ms = math.max(0, cool_ms - ms)
  else
    if pop_ms > 0 then
      pop_ms = pop_ms - ms
      if pop_ms <= 0 then pop_l:text("") end
    end
    play(ms)
  end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep then return true end
  if over then
    if key == "select" and cool_ms == 0 then start() end
    return true
  end
  local p = pads[key]
  if not p then return true end
  if p.kind == "rug" then
    p.kind = nil
    p.fx_ms, p.fx_col = 150, HIT
    score = score + 1
    pop("POW!", HIT)
    flash(0, 255, 120)
    hud()
  elseif p.kind == "dev" then
    p.kind = nil
    p.fx_ms, p.fx_col = 250, BAD
    pop("OOPS!", BAD)
    lose_life()
  else
    p.fx_ms, p.fx_col = 80, RIM                     -- an empty swing still shows
  end
  return true
end

hud()
draw()
