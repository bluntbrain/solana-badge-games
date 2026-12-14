-- proof of memory: a breakpoint badge game. watch the pads and leds light up, then repeat the pattern.
local BG, WHITE, DIM, BAD = 0x0B0B12, 0xFFFFFF, 0x8A90A8, 0xE5484D
local PADS = {                         -- the four pads sit like the d-pad, in solana colours
  {key = "up",    x = 128, y = 24,  on = 0x14F195, off = 0x0B3D2C},
  {key = "left",  x = 60,  y = 74,  on = 0x9945FF, off = 0x2C1650},
  {key = "right", x = 196, y = 74,  on = 0x00C2FF, off = 0x063A4D},
  {key = "down",  x = 128, y = 124, on = 0xEB54BC, off = 0x4A1A3B},
}
local BY_KEY = {up = 1, left = 2, right = 3, down = 4}
local GAP_MS = 110                     -- dark time between two pads of the pattern

ui.bg(BG)
for _, p in ipairs(PADS) do p.r = ui.rect(p.x, p.y, 64, 44, {color = p.off, radius = 8}) end
local block_l = ui.label(6, 2, "", {size = 14, color = WHITE})
local title_l = ui.label(0, 2, "Proof of Memory", {size = 14, w = ui.W, align = "center", color = 0x14F195})
local best_l = ui.label(0, 2, "", {size = 14, color = DIM, w = ui.W - 6, align = "right"})
local count_l = ui.label(128, 84, "", {size = 20, w = 64, align = "center", color = WHITE})
local status_l = ui.label(0, 176, "Watch the pattern, then repeat it.", {size = 14, w = ui.W, align = "center", color = WHITE})
local go_l = ui.label(0, 196, "SELECT to start", {size = 14, w = ui.W, align = "center", color = DIM})

local best = storage.get("best") or 0
local state = "title"                  -- title | show | input | pause | over
local seq, idx, t, showing, cur, lit_ms = {}, 0, 0, false, nil, 0

local function hud()
  block_l:text(#seq > 0 and ("Block " .. #seq) or "")
  best_l:text("Best " .. best)
  count_l:text(#seq > 0 and tostring(#seq) or "")
end

local function light(i, on)            -- one pad is lit at a time; the leds copy its colour
  if cur then PADS[cur].r:color(PADS[cur].off) end
  cur = on and i or nil
  if cur then
    PADS[i].r:color(PADS[i].on)
    for j = 1, led.count do led.hex(j, PADS[i].on) end
  else
    led.off()
  end
end

local function begin_show()
  state, idx, t, showing = "show", 0, 500, false
  status_l:text("Watch the pattern")
  status_l:color(WHITE)
  hud()
end

local function start()
  light(nil, false)
  lit_ms = 0
  seq = {math.random(4)}
  go_l:text("")
  begin_show()
end

local function fail()
  local confirmed = #seq - 1
  state, lit_ms = "over", 0
  light(seq[idx], true)                -- show the pad that was right
  for j = 1, led.count do led.hex(j, BAD) end
  if confirmed > best then
    best = confirmed
    storage.set("best", best)
  end
  best_l:text("Best " .. best)
  status_l:text("Fork! Chain halted at block " .. #seq .. ".")
  status_l:color(BAD)
  go_l:text("SELECT to restart")
end

function on_tick(ms)
  if lit_ms > 0 then                   -- the flash of the pad you just pressed
    lit_ms = lit_ms - ms
    if lit_ms <= 0 and state ~= "over" then light(nil, false) end
  end
  if state == "show" then
    t = t - ms
    if t > 0 then return end
    if showing then
      light(nil, false)
      showing = false
      if idx == #seq then
        state, idx = "input", 1
        status_l:text("Your turn")
      else
        t = GAP_MS
      end
    else
      idx = idx + 1
      light(seq[idx], true)
      showing = true
      t = math.max(170, 460 - 18 * #seq)             -- the pattern plays faster as it grows
    end
  elseif state == "pause" then
    t = t - ms
    if t <= 0 then
      seq[#seq + 1] = math.random(4)
      begin_show()
    end
  end
end

function on_key(key, rep)
  if key == "back" then return false end            -- cancel exits the app
  if rep then return true end
  if key == "select" then
    if state == "title" or state == "over" then start() end
    return true
  end
  local i = BY_KEY[key]
  if state ~= "input" or not i then return true end
  light(i, true)
  lit_ms = 160
  if seq[idx] ~= i then return fail() or true end
  idx = idx + 1
  if idx > #seq then
    state, t = "pause", 700
    status_l:text("Block " .. #seq .. " confirmed")
    status_l:color(0x14F195)
  end
  return true
end

hud()
