-- spout catch: a breakpoint badge game. the spout whale catches green stock candles, dodges red ones.
local W, H = 80, 54                    -- canvas pixels, shown 4x on the 320x216 screen
local NAVY, RED, WHITE = 0x0A0F1E, 0xE5484D, 0xFFFFFF
local TICKERS = {"PFE", "XOM", "AAPL", "TSLA", "NVDA", "SPY", "MSFT", "KO"}

-- the spout whale mark as pixel art (from spout-client-web/public/logos/spout-mark.svg)
local whale = ui.load({
  "ww...ww.............",
  ".ww.ww..............",
  "..www...............",
  "...w..........wwwww.",
  "...ww....wwwwwwwwwww",
  "....wwwwwwwwwwwwwww.",
  ".....wwwwwwwwwwwwww.",
  "......wwwwwwwwwww...",
  "........wwwwwww.....",
  "..........wwww......",
  "...........ww.......",
})
local PAD_W, PAD_Y = 20, H - 12        -- whale size 20 x 11, one pixel above the bottom

ui.bg(NAVY)
local cv = ui.canvas(0, 0, W, H, {scale = 4, color = NAVY})
local logo = ui.image(50, 36, "art/lockup.png")   -- full spout finance logo, 220 x 32
local score_l = ui.label(6, 4, "", {size = 14, color = WHITE})
local lives_l = ui.label(0, 4, "", {size = 14, color = "dim", w = ui.W - 6, align = "right"})
local tick_l = ui.label(0, 24, "", {size = 14, w = ui.W, align = "center", color = "green"})
local msg_l = ui.label(0, 84, "Spout Catch", {size = 32, w = ui.W, align = "center", color = "green"})
local sub_l = ui.label(0, 130, "Catch green, dodge red. SELECT to start",
  {size = 14, w = ui.W, align = "center", color = "dim"})

local best = storage.get("best") or 0
local pad_x, candles, score, lives, spawn_in, elapsed = (W - PAD_W) / 2, {}, 0, 3, 0, 0
local over = true
local tick_t, led_t                    -- one pending timer each, so timers never pile up

local function hud()
  score_l:text("Score " .. score .. "   Best " .. best)
  lives_l:text("Lives " .. lives)
  for i = 1, 3 do
    if i <= lives then led.set(i, 0, 255, 120) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(150, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function draw()
  cv:clear()
  for _, c in ipairs(candles) do
    local x, y = c.x, math.floor(c.y)
    local col = c.green and "green" or RED
    cv:line(x + 1, y, x + 1, y + 6, col)  -- wick
    cv:rect(x, y + 1, 3, 4, col)          -- body
  end
  cv:image(whale, math.floor(pad_x), PAD_Y)
end

local function reset()
  pad_x, candles, score, lives, spawn_in, elapsed = (W - PAD_W) / 2, {}, 0, 3, 0, 0
  over = false
  logo:show(false)
  msg_l:text("")
  sub_l:text("")
  hud()
  draw()
end

local function game_over()
  over = true
  if score > best then
    best = score
    storage.set("best", best)
  end
  hud()
  logo:show(true)
  msg_l:text("Market closed")
  sub_l:text("Score " .. score .. "   Best " .. best .. "   SELECT again")
end

local function spawn()
  candles[#candles + 1] = {
    x = math.random(1, W - 4),
    y = -7,
    green = math.random() < 0.65,
    speed = 14 + math.min(elapsed / 1000, 60) * 0.5,   -- px a second, faster over time
    ticker = TICKERS[math.random(#TICKERS)],
  }
end

local function caught(c)
  if c.green then
    score = score + 1
    tick_l:text("+" .. c.ticker)
    if tick_t then timer.cancel(tick_t) end
    tick_t = timer.after(600, function() tick_l:text(""); tick_t = nil end)
    flash(0, 255, 120)
  else
    lives = lives - 1
    flash(255, 40, 40)
    if lives <= 0 then return game_over() end
  end
  hud()
end

function on_tick(ms)
  if over then return end
  elapsed = elapsed + ms

  local k = sys.keys and sys.keys() or {}
  local step = 60 * ms / 1000
  if k.left then pad_x = math.max(0, pad_x - step) end
  if k.right then pad_x = math.min(W - PAD_W, pad_x + step) end

  spawn_in = spawn_in - ms
  if spawn_in <= 0 then
    spawn()
    spawn_in = math.max(350, 1100 - elapsed // 60)
  end

  for i = #candles, 1, -1 do
    local c = candles[i]
    c.y = c.y + c.speed * ms / 1000
    local bottom = c.y + 6
    -- catch zone: the whale's back (rows 3-7 of the art)
    if bottom >= PAD_Y + 3 and bottom <= PAD_Y + 7 and c.x + 3 > pad_x + 2 and c.x < pad_x + PAD_W then
      table.remove(candles, i)
      caught(c)
      if over then break end
    elseif c.y > H then
      table.remove(candles, i)
    end
  end
  draw()
end

function on_key(key)
  if key == "back" then return false end   -- cancel exits the app
  if over and key == "select" then reset() end
  return true
end

hud()
draw()
