-- eth killer: a breakpoint badge game (a meme, not advice). fly a solana ship and blast the gas fees
-- before they land on users.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local TOP, SHIP_Y = 10, 96
local BG, STAR, SHOT, GAS, GAS_DK, GOLD = 0x06060C, 0x2A2A40, 0x14F195, 0x627EEA, 0x3C4C8F, 0xF5C542
local WHITE, DIM, GREEN, BAD = 0xFFFFFF, 0x8A90A8, 0x14F195, 0xE5484D

local ship = ui.load({                 -- solana-coloured fighter
  "....w....",
  "...pwp...",
  "..ppwpp..",
  ".ppgggpp.",
  "ppggaggpp",
  "p.gg.gg.p",
})
local gas = ui.load({                  -- a gas fee: a blue diamond with a dollar on it
  "....bb....",
  "...bbbb...",
  "..bbwwbb..",
  ".bbwbbbbb.",
  "bbbbwwbbbb",
  ".bbbbbwbb.",
  "..bbwwbb..",
  "...bbbb...",
  "....bb....",
})
local whale = ui.load({                -- a gas whale: takes three hits, worth 5
  "...bbbbbb...",
  "..bbbbbbbb..",
  ".bbbwwwwbbb.",
  "bbbwbbbbbbbb",
  "bbbbwwwwbbbb",
  "bbbbbbbbwbbb",
  ".bbbwwwwbbb.",
  "..bbbbbbbb..",
  "...bbbbbb...",
})

local stars = {}
for i = 1, 20 do stars[i] = {x = math.random(0, W - 1), y = math.random(TOP, H - 1)} end

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = BG})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 24, "ETH Killer", {size = 32, w = ui.W, align = "center", color = 0x9945FF})
local r1_l = ui.label(0, 72, "LEFT and RIGHT fly the ship.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r2_l = ui.label(0, 92, "Hold SELECT to fire.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r3_l = ui.label(0, 112, "Blast the gas fees before they land.", {size = 14, w = ui.W, align = "center", color = WHITE})
local r4_l = ui.label(0, 132, "3 fees land and users quit.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 168, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms = true, 0
local sx, shots, foes, score, lives, fire_cd, spawn_in, scroll, hit_ms = 76, {}, {}, 0, 3, 0, 0, 0, 0
local led_t

local function hud()
  score_l:text("Score " .. score .. "   Best " .. best)
  lives_l:text("Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 20, 241, 149) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(150, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function rules(show)
  r1_l:show(show)
  r2_l:show(show)
  r3_l:show(show)
  r4_l:show(show)
end

local function game_over()
  over, cool_ms = true, 500
  shots, foes = {}, {}
  local record = score > best
  if record then
    best = score
    storage.set("best", best)
  end
  msg_l:text(record and "New record!" or "GAS WON")
  msg_l:color(record and GREEN or BAD)
  r1_l:text("Score " .. score .. "   Best " .. best)
  r2_l:text("")
  r3_l:text("")
  r4_l:text("")
  rules(true)
  go_l:text("SELECT to fly again")
  hud()
end

local function start()
  over = false
  sx, shots, foes, score, lives, fire_cd, spawn_in, hit_ms = 76, {}, {}, 0, 3, 300, 400, 0
  msg_l:text("")
  rules(false)
  go_l:text("")
  hud()
end

local function play(ms, dt)
  local k = sys.keys and sys.keys() or {}
  if k.left then sx = math.max(0, sx - 70 * dt) end
  if k.right then sx = math.min(W - 9, sx + 70 * dt) end
  fire_cd = math.max(0, fire_cd - ms)
  hit_ms = math.max(0, hit_ms - ms)
  if k.select and fire_cd == 0 then                 -- hold to auto-fire
    shots[#shots + 1] = {x = math.floor(sx) + 4, y = SHIP_Y - 3}
    fire_cd = 240
  end

  spawn_in = spawn_in - ms
  if spawn_in <= 0 then
    local big = score >= 15 and math.random() < 0.2
    foes[#foes + 1] = {x = math.random(2, W - 14), y = TOP - 9, hp = big and 3 or 1, big = big,
      vx = (math.random() - 0.5) * 16}
    spawn_in = math.max(380, 1300 - 18 * score) * (0.7 + math.random() * 0.6)
  end

  for i = #shots, 1, -1 do
    local s = shots[i]
    s.y = s.y - 150 * dt
    if s.y < TOP then table.remove(shots, i) end
  end

  local fall = 16 + math.min(score, 50) * 0.5
  for i = #foes, 1, -1 do
    local f = foes[i]
    local fw = f.big and 12 or 10
    f.y = f.y + fall * (f.big and 0.7 or 1) * dt
    f.x = f.x + f.vx * dt
    if f.x < 0 or f.x > W - fw then f.vx = -f.vx end
    for j = #shots, 1, -1 do                        -- shots that hit
      local s = shots[j]
      if s.x >= f.x and s.x <= f.x + fw and s.y <= f.y + 9 and s.y + 3 >= f.y then
        table.remove(shots, j)
        f.hp = f.hp - 1
        if f.hp <= 0 then break end
      end
    end
    if f.hp <= 0 then
      table.remove(foes, i)
      score = score + (f.big and 5 or 1)
      flash(20, 241, 149)
      hud()
    elseif f.y > SHIP_Y + 4 then                    -- the fee landed on users
      table.remove(foes, i)
      lives = lives - 1
      hit_ms = 300
      flash(255, 40, 40)
      if lives <= 0 then return game_over() end
      hud()
    end
  end
  scroll = scroll + 12 * dt
end

local function draw()
  cv:clear()
  local off = math.floor(scroll)
  for _, s in ipairs(stars) do cv:pixel(s.x, TOP + (s.y - TOP + off) % (H - TOP), STAR) end
  if hit_ms > 0 then cv:rect(0, H - 3, W, 3, BAD) end
  if over then return end
  for _, s in ipairs(shots) do cv:rect(s.x, math.floor(s.y), 1, 3, SHOT) end
  for _, f in ipairs(foes) do cv:image(f.big and whale or gas, math.floor(f.x), math.floor(f.y)) end
  cv:image(ship, math.floor(sx), SHIP_Y)
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  if over then
    cool_ms = math.max(0, cool_ms - ms)
    scroll = scroll + 12 * ms / 1000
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
