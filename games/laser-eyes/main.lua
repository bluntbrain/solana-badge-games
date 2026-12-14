-- laser eyes: a breakpoint badge game. move between four rows and laser the bears before they reach you.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local ROW_Y, ROW_H, ROWS = 18, 22, 4
local PX, LINE_X = 4, 18               -- face x, and the line the bears must not cross
local BG, ROWLINE, BEAM, CORE, GUARD = 0x0A0808, 0x1E1A1A, 0xFF2D2D, 0xFFD0D0, 0x5A1F1F
local WHITE, DIM, GOLD = 0xFFFFFF, 0x8A90A8, 0xF5C542

local face = ui.load({
  "...yyyyyy...",
  "..yyyyyyyy..",
  ".yyyyyyyyyy.",
  "yyyyyyyyyyyy",
  "yymmyyyymmyy",
  "yymmyyyymmyy",
  "yyyyyyyyyyyy",
  "yyykyyyykyyy",
  ".yyykkkkyyy.",
  "..yyyyyyyy..",
  "...yyyyyy...",
})
local bear = ui.load({
  ".oo......oo.",
  "oooooooooooo",
  "ookooooookoo",
  "oooooooooooo",
  "ooookkkkoooo",
  "oooooooooooo",
  ".oooooooooo.",
  ".oo.oo.oo.oo",
})
local tank = ui.load({                 -- a purple bear that takes two hits
  ".pp......pp.",
  "pppppppppppp",
  "ppwppppppwpp",
  "pppppppppppp",
  "ppppwwwwpppp",
  "pppppppppppp",
  ".pppppppppp.",
  ".pp.pp.pp.pp",
})

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = BG})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 56, "Laser Eyes", {size = 32, w = ui.W, align = "center", color = BEAM})
local sub_l = ui.label(0, 102, "UP and DOWN move. SELECT fires.", {size = 14, w = ui.W, align = "center", color = WHITE})
local sub2_l = ui.label(0, 122, "Stop the bears. SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms = true, 0
local row, bears, score, lives, spawn_in, fire_cd, beam_ms, beam_x, beam_row = 1, {}, 0, 3, 0, 0, 0, W, 1
local led_t

local function mid(r) return ROW_Y + r * ROW_H + 11 end   -- centre line of row r (0..3)

local function hud()
  score_l:text("Score " .. score .. "   Best " .. best)
  lives_l:text("Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 255, 45, 45) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(150, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function game_over()
  over, cool_ms = true, 400
  bears, beam_ms = {}, 0
  local record = score > best
  if record then
    best = score
    storage.set("best", best)
  end
  hud()
  msg_l:text(record and "BULL MARKET" or "BEAR MARKET")
  msg_l:color(record and 0x14F195 or BEAM)
  sub_l:text("Score " .. score .. "   Best " .. best)
  sub2_l:text("SELECT to fight again")
end

local function start()
  over = false
  row, bears, score, lives, spawn_in, fire_cd, beam_ms = 1, {}, 0, 3, 500, 0, 0
  msg_l:text("")
  sub_l:text("")
  sub2_l:text("")
  hud()
end

local function fire()
  if fire_cd > 0 then return end
  fire_cd, beam_ms, beam_row, beam_x = 220, 90, row, W
  local hit, hit_i
  for i, b in ipairs(bears) do                      -- the beam stops at the nearest bear in this row
    if b.row == row and (not hit or b.x < hit.x) then hit, hit_i = b, i end
  end
  if not hit then return end
  beam_x = math.floor(hit.x) + 2
  hit.hp = hit.hp - 1
  if hit.hp <= 0 then
    table.remove(bears, hit_i)
    score = score + (hit.tank and 2 or 1)
    flash(255, 200, 40)
    hud()
  end
end

local function play(ms, dt)
  fire_cd = math.max(0, fire_cd - ms)
  beam_ms = math.max(0, beam_ms - ms)
  spawn_in = spawn_in - ms
  if spawn_in <= 0 then
    local is_tank = score >= 10 and math.random() < 0.25
    bears[#bears + 1] = {x = W, row = math.random(0, ROWS - 1), hp = is_tank and 2 or 1, tank = is_tank}
    spawn_in = math.max(450, 1500 - 25 * score) * (0.7 + math.random() * 0.6)
  end
  local speed = 18 + math.min(score, 40) * 0.9      -- px a second
  for i = #bears, 1, -1 do
    local b = bears[i]
    b.x = b.x - speed * (b.tank and 0.7 or 1) * dt
    if b.x < LINE_X then                            -- a bear got through
      table.remove(bears, i)
      lives = lives - 1
      flash(255, 40, 40)
      if lives <= 0 then return game_over() end
      hud()
    end
  end
end

local function draw()
  cv:clear()
  for r = 1, ROWS - 1 do cv:rect(0, ROW_Y + r * ROW_H, W, 1, ROWLINE) end
  cv:rect(LINE_X, ROW_Y, 1, ROWS * ROW_H, GUARD)
  for _, b in ipairs(bears) do
    cv:image(b.tank and tank or bear, math.floor(b.x), mid(b.row) - 4)
  end
  local y = mid(row)
  if beam_ms > 0 then
    local by = mid(beam_row)
    cv:rect(PX + 12, by - 1, beam_x - PX - 12, 2, BEAM)
    cv:rect(PX + 12, by - 1, beam_x - PX - 12, 1, CORE)
  end
  cv:image(face, PX, y - 5)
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
  if over then
    if key == "select" and not rep and cool_ms == 0 then start() end
  elseif key == "up" then                           -- holding up or down keeps moving
    row = math.max(0, row - 1)
  elseif key == "down" then
    row = math.min(ROWS - 1, row + 1)
  elseif key == "select" and not rep then
    fire()
  end
  return true
end

hud()
draw()
