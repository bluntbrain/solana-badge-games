-- buy the dip: a breakpoint badge game. one button and 60 seconds: buy low and sell high on a live chart.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local BOT = 94                         -- canvas row of price 0
local STEP_MS, ROUND_MS, START = 50, 60000, 1000
local BG, GRID, GREEN, GRAY, RED, IDLE, ENTRY = 0x07090D, 0x141821, 0x14F195, 0x9AA0B4, 0xE5484D, 0x2A3040, 0x1F6B4F
local WHITE, DIM = 0xFFFFFF, 0x8A90A8

-- the market: a random walk whose trend flips every second or two, kept between 4 and 78
local p, trend, hold = 40, 0, 0
local function next_price()
  hold = hold - 1
  if hold <= 0 then
    hold = math.random(12, 36)
    trend = (math.random() - 0.5) * 2.6
    if p > 62 then trend = -math.abs(trend) elseif p < 18 then trend = math.abs(trend) end
  end
  p = p + trend + (math.random() - 0.5) * 2.4
  if p < 4 then p, trend = 4, math.abs(trend) elseif p > 78 then p, trend = 78, -math.abs(trend) end
  return p
end
local prices = {}
for i = 1, W do prices[i] = next_price() end
local function usd(v) return 20 + 2 * v end

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = BG})
local value_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local time_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local hint_l = ui.label(0, 196, "", {size = 14, w = ui.W, align = "center", color = WHITE})
local msg_l = ui.label(0, 40, "Buy The Dip", {size = 32, w = ui.W, align = "center", color = GREEN})
local sub_l = ui.label(0, 86, "SELECT buys. SELECT again sells.", {size = 14, w = ui.W, align = "center", color = WHITE})
local sub2_l = ui.label(0, 106, "You get $1000 and 60 seconds.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 140, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms, acc = true, 0, 0
local cash, units, entry, left_ms, marks = START, 0, nil, ROUND_MS, {}
local led_t

local function value() return cash + units * usd(prices[W]) end

local function hud()
  local s = math.ceil(left_ms / 1000)
  value_l:text("$" .. math.floor(value()) .. (units ~= 0 and "  in SOL" or "  in cash"))
  time_l:text(string.format("%d:%02d", s // 60, s % 60))
  hint_l:text(units ~= 0 and "SELECT to sell" or "SELECT to buy")
  for i = 1, 6 do                      -- the top leds count the minute down, 10 s each
    if left_ms > (i - 1) * 10000 then led.set(i, 60, 60, 70) else led.set(i, 0, 0, 0) end
  end
end

local function position_leds()         -- side leds are green while you hold
  if led_t then timer.cancel(led_t); led_t = nil end
  local g = units ~= 0 and 255 or 0
  led.set(7, 0, g, g // 2)
  led.set(8, 0, g, g // 2)
end

local function trade()
  local price = usd(prices[W])
  if units == 0 then
    units, cash, entry = cash / price, 0, prices[W]
  else
    cash, units, entry = units * price, 0, nil
  end
  marks[#marks + 1] = {x = W - 1, p = prices[W], buy = units ~= 0}
  position_leds()
  hud()
end

local function finish()
  if units ~= 0 then cash, units, entry = units * usd(prices[W]), 0, nil end
  over, cool_ms, marks = true, 500, {}
  local final = math.floor(cash)
  local pct = math.floor((final - START) / 10 + 0.5)
  if final > best then
    best = final
    storage.set("best", best)
  end
  position_leds()
  value_l:text("")
  time_l:text("")
  hint_l:text("")
  msg_l:text((pct >= 0 and "+" or "") .. pct .. "%")
  msg_l:color(pct >= 0 and GREEN or RED)
  sub_l:text("Portfolio $" .. final .. "   Best $" .. best)
  sub2_l:text(pct >= 0 and "WAGMI" or "NGMI")
  go_l:text("SELECT to trade again")
end

local function start()
  over = false
  cash, units, entry, left_ms, marks = START, 0, nil, ROUND_MS, {}
  msg_l:text("")
  sub_l:text("")
  sub2_l:text("")
  go_l:text("")
  position_leds()
  hud()
end

local function step()                  -- the chart moves one column to the left
  table.remove(prices, 1)
  prices[W] = next_price()
  for i = #marks, 1, -1 do
    local m = marks[i]
    m.x = m.x - 1
    if m.x < 0 then table.remove(marks, i) end
  end
end

local function draw()
  cv:clear()
  for y = 14, BOT, 20 do cv:rect(0, y, W, 1, GRID) end
  if entry then                                     -- dotted line at the price you bought at
    local ey = BOT - math.floor(entry)
    for x = 0, W, 6 do cv:rect(x, ey, 3, 1, ENTRY) end
  end
  local col = over and IDLE or (units ~= 0 and GREEN or GRAY)
  local py = BOT - math.floor(prices[1])
  for x = 2, W do
    local y = BOT - math.floor(prices[x])
    cv:line(x - 2, py, x - 1, y, col)
    py = y
  end
  for _, m in ipairs(marks) do
    cv:rect(m.x - 1, BOT - math.floor(m.p) - 1, 3, 3, m.buy and GREEN or RED)
  end
  if not over then cv:rect(W - 3, py - 1, 3, 3, WHITE) end
end

function on_tick(ms)
  if ms > 100 then ms = 100 end
  cool_ms = math.max(0, cool_ms - ms)
  acc = acc + ms
  while acc >= STEP_MS do
    acc = acc - STEP_MS
    step()
    if not over then
      left_ms = left_ms - STEP_MS
      if left_ms <= 0 then finish() end
    end
  end
  if not over then hud() end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep or key ~= "select" then return true end
  if over then
    if cool_ms == 0 then start() end
  else
    trade()
  end
  return true
end

draw()
