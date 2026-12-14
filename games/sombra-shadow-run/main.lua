-- sombra shadow run: a breakpoint badge stealth game. sneak a token past chain-analytics
-- spotlights into the shielded pool. select shields you for a moment, like a private transfer.
local W, H = 80, 54                    -- canvas pixels, shown 4x on the 320x216 screen
local TOP = 5                          -- play area starts below the hud
local POOL_X = 72                      -- shielded pool on the right edge
local FLOOR, LIGHT, POOL, GOLD, WHITE, DIM, RED = 0x0B0B0F, 0x34344A, 0x1E1E2C, 0xF5C542, 0xFFFFFF, 0x5A5A70, 0xE5484D
local SPEED, SHIELD_MS, GRACE_MS, R = 28, 1500, 1000, 8

-- the sombra mark as a 5x5 player sprite
local me = ui.load({"ww.ww", "wwwww", ".www.", "wwwww", "ww.ww"})
local me_dim = ui.load({"aa.aa", "aaaaa", ".aaa.", "aaaaa", "aa.aa"})   -- aqua while shielded

ui.bg(FLOOR)
local cv = ui.canvas(0, 0, W, H, {scale = 4, color = FLOOR})
local logo = ui.image(136, 22, "art/mark.png")      -- sombra logomark, 48 x 48
local left_l = ui.label(4, 2, "", {size = 12, color = WHITE})
local right_l = ui.label(0, 2, "", {size = 12, color = DIM, w = ui.W - 4, align = "right"})
local msg_l = ui.label(0, 82, "Shadow Run", {size = 32, w = ui.W, align = "center", color = WHITE})
local sub_l = ui.label(0, 126, "Stay in the shadows. Reach the pool.", {size = 14, w = ui.W, align = "center", color = DIM})
local sub2_l = ui.label(0, 148, "SELECT shield   SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over = true
local level, score, lives, shields, shield_ms, grace_ms
local px, py, lights, coins
local led_t

local function rnd(a, b) return a + math.random() * (b - a) end

local function new_level()
  px, py = 1, (TOP + H) // 2 - 2
  shields, shield_ms, grace_ms = 2, 0, GRACE_MS
  lights, coins = {}, {}
  local n, v = math.min(level + 1, 7), 10 + 3 * level
  for _ = 1, n do
    local a = rnd(0, 6.283)
    lights[#lights + 1] = {x = rnd(18, 66), y = rnd(TOP + R, H - R), vx = math.cos(a) * v, vy = math.sin(a) * v}
  end
  for _ = 1, 4 do
    coins[#coins + 1] = {x = math.random(10, POOL_X - 6), y = math.random(TOP + 2, H - 4)}
  end
end

local function hud()
  left_l:text("Lvl " .. level .. "  Score " .. score)
  right_l:text("Shield " .. shields .. "  Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 200, 200, 255) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(200, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function title(show)
  logo:show(show)
  if not show then
    msg_l:text("")
    sub_l:text("")
    sub2_l:text("")
  end
end

local function start()
  level, score, lives = 1, 0, 3
  new_level()
  over = false
  title(false)
  hud()
end

local function game_over()
  over = true
  if score > best then
    best = score
    storage.set("best", best)
  end
  title(true)
  msg_l:text("TRACED")
  sub_l:text("Score " .. score .. "   Best " .. best)
  sub2_l:text("SELECT to run again")
end

local function draw()
  cv:clear()
  cv:rect(POOL_X, TOP, W - POOL_X, H - TOP, POOL)            -- shielded pool
  for y = TOP, H - 1, 3 do cv:pixel(POOL_X, y, DIM) end      -- dotted pool edge
  for _, l in ipairs(lights) do                              -- spotlights as filled discs
    local cx, cy = math.floor(l.x), math.floor(l.y)
    for dy = -R, R do
      local half = math.floor(math.sqrt(R * R - dy * dy))
      cv:line(cx - half, cy + dy, cx + half, cy + dy, LIGHT)
    end
  end
  if over then return end
  for _, c in ipairs(coins) do cv:rect(c.x, c.y, 2, 2, GOLD) end
  local blink = grace_ms > 0 and (grace_ms // 100) % 2 == 0
  if not blink then cv:image(shield_ms > 0 and me_dim or me, math.floor(px), math.floor(py)) end
end

local function move_lights(ms)
  for _, l in ipairs(lights) do
    l.x = l.x + l.vx * ms / 1000
    l.y = l.y + l.vy * ms / 1000
    if l.x < 12 or l.x > POOL_X - 4 then l.vx = -l.vx; l.x = math.max(12, math.min(POOL_X - 4, l.x)) end
    if l.y < TOP + 2 or l.y > H - 2 then l.vy = -l.vy; l.y = math.max(TOP + 2, math.min(H - 2, l.y)) end
  end
end

local function traced()
  lives = lives - 1
  flash(255, 40, 40)
  if lives <= 0 then return game_over() end
  px, py, grace_ms = 1, (TOP + H) // 2 - 2, GRACE_MS
  hud()
end

local function play(ms)
  shield_ms = math.max(0, shield_ms - ms)
  grace_ms = math.max(0, grace_ms - ms)

  local k = sys.keys and sys.keys() or {}
  local step = SPEED * ms / 1000
  if k.left then px = px - step end
  if k.right then px = px + step end
  if k.up then py = py - step end
  if k.down then py = py + step end
  px = math.max(0, math.min(W - 5, px))
  py = math.max(TOP, math.min(H - 5, py))

  local cx, cy = px + 2, py + 2                               -- sprite centre
  for i = #coins, 1, -1 do
    local c = coins[i]
    if math.abs(c.x + 1 - cx) < 3 and math.abs(c.y + 1 - cy) < 3 then
      table.remove(coins, i)
      score = score + 10
      flash(255, 200, 40)
      hud()
    end
  end

  if shield_ms == 0 and grace_ms == 0 then
    for _, l in ipairs(lights) do
      local dx, dy = l.x - cx, l.y - cy
      if dx * dx + dy * dy < R * R then return traced() end
    end
  end

  if px >= POOL_X then                                        -- made it into the pool
    score = score + 50 + 25 * level
    level = level + 1
    flash(180, 120, 255)
    ui.toast("Shielded! Level " .. level)
    new_level()
    hud()
  end
end

function on_tick(ms)
  move_lights(ms)                      -- lights sweep on the title screen too
  if not over then play(ms) end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end    -- cancel exits the app
  if key == "select" and not rep then
    if over then
      start()
    elseif shields > 0 and shield_ms == 0 then
      shields = shields - 1
      shield_ms = SHIELD_MS
      flash(120, 120, 255)
      hud()
    end
  end
  return true
end

level = 1
new_level()
draw()
