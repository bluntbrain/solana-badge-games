-- stake stack: a breakpoint badge game. drop the sliding block on the tower; only the part that overlaps stays.
local W, H = 160, 108                  -- canvas pixels, shown 2x on the 320x216 screen
local BH, BASE_W = 8, 56               -- block height, width of the first block
local VIS, VIS_OVER = 9, 3             -- tower rows kept on screen while playing, and behind the text
local BG, WHITE, DIM, GREEN, BAD = 0x08070F, 0xFFFFFF, 0x8A90A8, 0x14F195, 0xE5484D
local GRAD = {0x9945FF, 0x8752F3, 0x5497D5, 0x43B4CA, 0x28E0B9, 0x14F195}

ui.bg(BG)
local cv = ui.canvas(0, 0, W, H, {scale = 2, color = BG})
local score_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local best_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local pop_l = ui.label(0, 26, "", {size = 20, w = ui.W, align = "center", color = GREEN})
local msg_l = ui.label(0, 30, "Stake Stack", {size = 32, w = ui.W, align = "center", color = 0x9945FF})
local sub_l = ui.label(0, 78, "SELECT drops the block. Line it up.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 102, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local over, cool_ms, pop_ms = true, 0, 0
local stack, mx, mw, dir = {{x = (W - BASE_W) // 2, w = BASE_W}}, 0, BASE_W, 1
local led_t

local function height() return #stack - 1 end       -- the base does not count

local function hud()
  score_l:text("Height " .. height())
  best_l:text("Best " .. best)
  for i = 1, 6 do                      -- one top led per 4 blocks, in the solana gradient
    if height() >= i * 4 then led.hex(i, GRAD[i]) else led.set(i, 0, 0, 0) end
  end
end

local function flash(r, g, b)
  led.set(7, r, g, b)
  led.set(8, r, g, b)
  if led_t then timer.cancel(led_t) end
  led_t = timer.after(200, function() led.set(7, 0, 0, 0); led.set(8, 0, 0, 0); led_t = nil end)
end

local function game_over()
  over, cool_ms = true, 400
  local record = height() > best
  if record then
    best = height()
    storage.set("best", best)
  end
  flash(255, 40, 40)
  hud()
  pop_l:text("")
  msg_l:text(record and "New ATH!" or "SLASHED")
  msg_l:color(record and GREEN or BAD)
  sub_l:text("Height " .. height() .. "   Best " .. best)
  go_l:text("SELECT to stack again")
end

local function start()
  over, pop_ms = false, 0
  stack, mx, mw, dir = {{x = (W - BASE_W) // 2, w = BASE_W}}, 0, BASE_W, 1
  pop_l:text("")
  msg_l:text("")
  sub_l:text("")
  go_l:text("")
  hud()
end

local function drop()
  local prev = stack[#stack]
  local x = math.floor(mx + 0.5)
  local perfect = math.abs(x - prev.x) <= 1         -- one pixel of mercy
  if perfect then x = prev.x end
  local x1, x2 = math.max(x, prev.x), math.min(x + mw, prev.x + prev.w)
  if x2 - x1 < 2 then return game_over() end        -- missed the tower
  stack[#stack + 1] = {x = x1, w = x2 - x1}
  mw = x2 - x1
  if #stack % 2 == 0 then mx, dir = W - mw, -1 else mx, dir = 0, 1 end   -- next block comes from the other side
  if perfect then
    pop_l:text("PERFECT")
    pop_ms = 500
    flash(0, 255, 120)
  end
  hud()
end

local function draw()
  cv:clear()
  local cam = math.max(0, #stack - (over and VIS_OVER or VIS))   -- rows scrolled off the bottom
  for i = cam + 1, #stack do
    local s = stack[i]
    cv:rect(s.x, H - BH * (i - cam), s.w, BH - 1, GRAD[(i - 1) % 6 + 1])
  end
  if not over then
    cv:rect(math.floor(mx), H - BH * (#stack + 1 - cam), mw, BH - 1, WHITE)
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
    local speed = math.min(190, 55 + 5 * #stack)    -- px a second, faster as the tower grows
    mx = mx + dir * speed * ms / 1000
    if mx <= 0 then mx, dir = 0, 1 elseif mx >= W - mw then mx, dir = W - mw, -1 end
  end
  draw()
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep or key ~= "select" then return true end
  if over then
    if cool_ms == 0 then start() end
  else
    drop()
  end
  return true
end

hud()
draw()
