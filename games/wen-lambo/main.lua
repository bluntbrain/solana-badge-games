-- wen lambo: a breakpoint badge game. switch lanes to dodge red candles and rugs, and grab coins.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local ROAD_Y, LANE_H = 18, 30          -- three lanes of 30 px under the hud
local CAR_X = 10
local SKY, ASPHALT, LINE, EDGE, RED, WICK = 0x08090F, 0x1B1C25, 0x6B7280, 0xF5C542, 0xE5484D, 0xA83238
local WHITE, DIM, GOLD = 0xFFFFFF, 0x8A90A8, 0xF5C542
local SIZE = {candle = {6, 16, 7}, rug = {14, 8, 11}, coin = {8, 8, 11}}   -- width, height, y offset in the lane

local car = ui.load({
  "........yyyyyy......",
  "......yybbbbyyy.....",
  "...yyyyybbbbbyyyy...",
  ".yyyyyyyyyyyyyyyyyy.",
  "yyyyyyyyyyyyyyyyyyyy",
  "yykkkyyyyyyyyykkkyyy",
  "..kwk.........kwk...",
  "..kkk.........kkk...",
})
local rug = ui.load({
  "w.w.w.w.w.w.w.",
  "mmmmmmmmmmmmmm",
  "myyyyyyyyyyyym",
  "mymmmmmmmmmmym",
  "mymmmmmmmmmmym",
  "myyyyyyyyyyyym",
  "mmmmmmmmmmmmmm",
  ".w.w.w.w.w.w.w",
})
local coin = ui.load({
  "..yyyy..",
  ".yyyyyy.",
  "yyoooyyy",
  "yyoyyyyy",
  "yyoooyyy",
  "yyyyoyyy",
  ".yoooyy.",
  "..yyyy..",
})

ui.bg(SKY)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = SKY})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local msg_l = ui.label(0, 62, "Wen Lambo", {size = 32, w = ui.W, align = "center", color = GOLD})
local sub_l = ui.label(0, 108, "UP and DOWN switch lanes.", {size = 14, w = ui.W, align = "center", color = WHITE})
local sub2_l = ui.label(0, 128, "Grab coins, dodge the dips. SELECT to start", {size = 14, w = ui.W, align = "center", color = WHITE})

local best = storage.get("best") or 0
local over, cool_ms = true, 0
local PARK_Y = ROAD_Y + 2 * LANE_H + 11            -- on the title screen the car waits in the bottom lane, clear of the text
local lane, car_y, objs, dist, coins, lives, inv_ms, spawn_left, scroll, shown = 1, PARK_Y, {}, 0, 0, 3, 0, 0, 0, -1
local led_t

local function lane_y(l) return ROAD_Y + l * LANE_H end

local function score() return math.floor(dist / 20) + coins * 10 end

local function hud()
  shown = score()
  score_l:text("Score " .. shown)
  lives_l:text("Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 245, 197, 66) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(200, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function wave()                  -- a column of hazards that always leaves one lane open
  local free = math.random(0, 2)
  local also = math.random() < 0.55 and (free + math.random(1, 2)) % 3 or -1
  for l = 0, 2 do
    if l == free then
      if math.random() < 0.5 then objs[#objs + 1] = {x = W, lane = l, kind = "coin"} end
    elseif l ~= also then
      objs[#objs + 1] = {x = W, lane = l, kind = math.random() < 0.5 and "candle" or "rug"}
    end
  end
end

local function game_over()
  over, cool_ms = true, 400
  objs, car_y, inv_ms = {}, PARK_Y, 0
  local final = score()
  local record = final > best
  if record then
    best = final
    storage.set("best", best)
  end
  hud()
  msg_l:text(record and "WAGMI" or "NGMI")
  sub_l:text("Score " .. final .. "   Best " .. best)
  sub2_l:text("SELECT to drive again")
end

local function start()
  over = false
  lane, car_y, objs, dist, coins, lives, inv_ms, spawn_left = 1, lane_y(1) + 11, {}, 0, 0, 3, 0, 60
  msg_l:text("")
  sub_l:text("")
  sub2_l:text("")
  hud()
end

local function play(ms, dt)
  inv_ms = math.max(0, inv_ms - ms)
  local speed = 60 + math.min(dist / 40, 90)        -- px a second, 60 rising to 150
  local step = speed * dt
  dist = dist + step
  scroll = scroll + step

  local target = lane_y(lane) + 11                  -- slide toward the chosen lane
  if car_y < target then car_y = math.min(target, car_y + 220 * dt)
  elseif car_y > target then car_y = math.max(target, car_y - 220 * dt) end

  spawn_left = spawn_left - step
  if spawn_left <= 0 then
    wave()
    spawn_left = math.max(70, speed * 0.6)          -- always time to cross two lanes
  end

  for i = #objs, 1, -1 do
    local o = objs[i]
    local s = SIZE[o.kind]
    o.x = o.x - step
    local oy = lane_y(o.lane) + s[3]
    if o.x + s[1] < 0 then
      table.remove(objs, i)
    elseif o.x < CAR_X + 18 and o.x + s[1] > CAR_X + 2 and oy < car_y + 7 and oy + s[2] > car_y + 1 then
      if o.kind == "coin" then
        table.remove(objs, i)
        coins = coins + 1
        flash(245, 197, 66)
      elseif inv_ms == 0 then
        table.remove(objs, i)
        lives = lives - 1
        inv_ms = 900
        flash(255, 40, 40)
        if lives <= 0 then return game_over() end
        hud()
      end
    end
  end
  if score() ~= shown then hud() end
end

local function draw()
  cv:clear()
  cv:rect(0, ROAD_Y, W, 3 * LANE_H, ASPHALT)
  cv:rect(0, ROAD_Y - 1, W, 1, EDGE)
  cv:rect(0, H - 1, W, 1, EDGE)
  local off = math.floor(scroll) % 16
  for x = -off, W, 16 do                            -- dashed lane lines scroll with the road
    cv:rect(x, ROAD_Y + LANE_H, 8, 1, LINE)
    cv:rect(x, ROAD_Y + 2 * LANE_H, 8, 1, LINE)
  end
  for _, o in ipairs(objs) do
    local x, y = math.floor(o.x), lane_y(o.lane) + SIZE[o.kind][3]
    if o.kind == "candle" then
      cv:rect(x + 2, y, 2, 16, WICK)
      cv:rect(x, y + 3, 6, 10, RED)
    else
      cv:image(o.kind == "rug" and rug or coin, x, y)
    end
  end
  if inv_ms == 0 or (inv_ms // 100) % 2 == 0 then   -- blink while invulnerable after a hit
    cv:image(car, CAR_X, math.floor(car_y))
  end
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  if over then
    cool_ms = math.max(0, cool_ms - ms)
    scroll = scroll + 60 * ms / 1000                -- the road keeps rolling on the title screen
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
  elseif key == "up" then
    lane = math.max(0, lane - 1)
  elseif key == "down" then
    lane = math.min(2, lane + 1)
  end
  return true
end

hud()
draw()
