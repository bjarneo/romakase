-- Pseudo-3D Super-Scaler / F-Zero renderer, hovercraft art, skyboxes, and HUD.
local tracks = require('tracks')

local M = {}

local VW, VH = 480, 272
local HORIZON_BASE = 114
local ROAD_HALF = 1000
local CAM_HEIGHT = 1280
local PLAYER_DEPTH = 1080
local DRAW_DIST = 112
local SEG_LEN = tracks.SEG_LEN

M.VW = VW
M.VH = VH

local floor, ceil, min, max, abs, sin, cos = math.floor, math.ceil, math.min, math.max, math.abs, math.sin, math.cos

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local VALID_CHARS = {}
do
  local glyphStr = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? .,'%><()@"
  for i = 1, #glyphStr do
    VALID_CHARS[glyphStr:sub(i, i)] = true
  end
end

local font = nil
local function sanitize(s)
  s = tostring(s):upper()
  local out = {}
  for i = 1, #s do
    local ch = s:sub(i, i)
    out[i] = VALID_CHARS[ch] and ch or ' '
  end
  return table.concat(out)
end

function M.load()
  local g = love.graphics
  g.setDefaultFilter('nearest', 'nearest')
  g.setLineStyle('rough')
  font = g.newImageFont('pixel.png', "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? .,'%><()@")
  g.setFont(font)
end

function M.setFont(f)
  font = f
end

function M.textWidth(s, scale)
  s = sanitize(s)
  scale = max(1, floor((scale or 1) + 0.35))
  if font and font.getWidth then
    return font:getWidth(s) * scale
  end
  return #s * 6 * scale
end

function M.text(s, x, y, col, scale, align)
  local g = love.graphics
  s = sanitize(s)
  -- Clamp bitmap font to clean integer scales (>= 1) so every glyph stays razor sharp!
  scale = max(1, floor((scale or 1) + 0.35))
  local w = M.textWidth(s, scale)
  if align == 'center' then
    x = x - w * 0.5
  elseif align == 'right' then
    x = x - w
  end
  x, y = floor(x), floor(y)
  g.setColor(0.05, 0.04, 0.12, (col and col[4]) or 1)
  g.print(s, x + 1, y + 1, 0, scale, scale)
  g.print(s, x - 1, y + 1, 0, scale, scale)
  g.print(s, x, y - 1, 0, scale, scale)
  if col then
    g.setColor(col[1], col[2], col[3], col[4] or 1)
  else
    g.setColor(1, 1, 1, 1)
  end
  g.print(s, x, y, 0, scale, scale)
end

local function lerpColor(a, b, t)
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- Draw distinct sky, celestial body, and 2 parallax backdrop layers for each of the 10 maps
local function drawBackdrop(g, eng, horizonY)
  local map = eng.map
  local pal = map.palette
  local style = map.bgStyle
  local t = eng.time
  local scroll = eng.bgScroll

  -- Sky gradient bands
  local bands = 16
  local skyH = max(24, floor(horizonY + 8))
  local bh = ceil(skyH / bands)
  for i = 0, bands - 1 do
    local p = i / (bands - 1)
    local r, gr, b
    if p < 0.55 then
      r, gr, b = lerpColor(pal.skyTop, pal.skyMid, p / 0.55)
    else
      r, gr, b = lerpColor(pal.skyMid, pal.skyHorizon, (p - 0.55) / 0.45)
    end
    g.setColor(r, gr, b, 1)
    g.rectangle('fill', 0, i * bh, VW, bh + 1)
  end

  -- Stars / Aurora in upper sky
  if style == 'city' or style == 'space' or style == 'vortex' or style == 'citadel' or style == 'glacier' then
    for i = 1, 28 do
      local sx = ((i * 73 - scroll * 0.15) % VW)
      local sy = (i * 29) % max(20, floor(horizonY - 22))
      local tw = 0.5 + 0.5 * sin(t * 3 + i * 1.7)
      g.setColor(1, 1, 1, 0.35 + 0.55 * tw)
      g.rectangle('fill', floor(sx), floor(sy), (i % 4 == 0) and 2 or 1, 1)
    end
  end

  if style == 'glacier' then
    -- Shimmering aurora ribbons
    for i = 0, 14 do
      local ax = (i * 36 - scroll * 0.2) % (VW + 60) - 30
      local ay = 22 + sin(t * 1.4 + i * 0.6) * 8
      g.setColor(0.32, 0.98, 0.85, 0.24)
      g.rectangle('fill', floor(ax), floor(ay), 24, 18)
      g.setColor(0.62, 0.45, 1.0, 0.16)
      g.rectangle('fill', floor(ax + 6), floor(ay - 8), 18, 16)
    end
  end

  -- Celestial sun / planet / singularity
  local sunX = floor(VW * 0.5 - ((scroll * 0.22) % VW) * 0.18)
  local sunY = floor(horizonY - 36)
  if style == 'space' then
    -- Giant ringed planet
    g.setColor(pal.sunGlow[1], pal.sunGlow[2], pal.sunGlow[3], 0.25)
    g.circle('fill', sunX, sunY, 34)
    g.setColor(pal.sun[1], pal.sun[2], pal.sun[3], 0.95)
    g.circle('fill', sunX, sunY, 22)
    g.setColor(0.15, 0.28, 0.65, 0.45)
    g.rectangle('fill', sunX - 20, sunY - 4, 40, 5)
    g.rectangle('fill', sunX - 18, sunY + 6, 36, 4)
    g.setColor(0.75, 0.96, 1.0, 0.8)
    g.polygon('fill', sunX - 44, sunY + 8, sunX + 44, sunY - 10, sunX + 42, sunY - 6, sunX - 42, sunY + 12)
  elseif style == 'vortex' then
    -- Cosmic singularity rings
    for r = 38, 10, -7 do
      local pulse = sin(t * 4 - r * 0.2) * 3
      g.setColor(r % 14 == 0 and pal.sunGlow or pal.accent)
      g.circle('line', sunX, sunY, r + pulse)
    end
    g.setColor(1, 1, 1, 0.95)
    g.circle('fill', sunX, sunY, 7)
  else
    -- Retro synthwave striped sun
    g.setColor(pal.sunGlow[1], pal.sunGlow[2], pal.sunGlow[3], 0.22)
    g.circle('fill', sunX, sunY, 38)
    g.setColor(pal.sunGlow[1], pal.sunGlow[2], pal.sunGlow[3], 0.40)
    g.circle('fill', sunX, sunY, 27)
    g.setColor(pal.sun[1], pal.sun[2], pal.sun[3], 0.95)
    g.circle('fill', sunX, sunY, 20)
    -- Horizontal retro sun scan cutouts
    g.setColor(pal.skyHorizon[1], pal.skyHorizon[2], pal.skyHorizon[3], 0.8)
    for k = 0, 3 do
      g.rectangle('fill', sunX - 22, sunY + 4 + k * 4, 44, 1 + floor(k * 0.5))
    end
  end

  -- Far parallax layer
  local farOff = floor(scroll * 0.45) % 160
  g.setColor(pal.bgFar)
  for x = -160 - farOff, VW + 160, 40 do
    local idx = floor((x + farOff) / 40)
    local h = 22 + ((idx * 37 + map.id * 13) % 34)
    if style == 'city' or style == 'grid' or style == 'citadel' then
      g.rectangle('fill', x, horizonY - h, 34, h + 6)
    elseif style == 'mesa' then
      g.polygon('fill', x, horizonY + 4, x + 8, horizonY - h, x + 32, horizonY - h, x + 42, horizonY + 4)
    elseif style == 'pyramid' then
      g.polygon('fill', x - 8, horizonY + 4, x + 22, horizonY - h - 10, x + 52, horizonY + 4)
    elseif style == 'space' then
      -- Orbital horizon truss
      g.rectangle('fill', x, horizonY - 8, 38, 10)
      if idx % 3 == 0 then
        g.rectangle('fill', x + 12, horizonY - h, 10, h)
      end
    else
      -- Mountain / glacier / volcano peaks
      g.polygon('fill', x - 10, horizonY + 4, x + 18, horizonY - h - 6, x + 46, horizonY + 4)
    end
  end

  -- Near parallax layer with glowing architectural details
  local nearOff = floor(scroll * 0.95) % 120
  for x = -120 - nearOff, VW + 120, 30 do
    local idx = floor((x + nearOff) / 30)
    local h = 14 + ((idx * 53 + map.id * 19) % 28)
    g.setColor(pal.bgNear)
    if style == 'city' or style == 'refinery' then
      g.rectangle('fill', x, horizonY - h, 24, h + 6)
      -- Lit skyscraper windows / refinery lights
      g.setColor(pal.bgLit[1], pal.bgLit[2], pal.bgLit[3], 0.72)
      for wy = horizonY - h + 4, horizonY - 4, 5 do
        if (idx + wy) % 2 == 0 then
          g.rectangle('fill', x + 4, wy, 4, 2)
        end
        if (idx + wy) % 3 ~= 0 then
          g.rectangle('fill', x + 14, wy, 4, 2)
        end
      end
    elseif style == 'citadel' then
      g.polygon('fill', x + 2, horizonY + 4, x + 12, horizonY - h - 10, x + 22, horizonY + 4)
      g.setColor(pal.bgLit[1], pal.bgLit[2], pal.bgLit[3], 0.7)
      g.rectangle('fill', x + 11, horizonY - h - 4, 2, 8)
    elseif style == 'volcano' then
      g.polygon('fill', x - 4, horizonY + 4, x + 15, horizonY - h, x + 34, horizonY + 4)
      if idx % 3 == 0 then
        g.setColor(pal.bgLit[1], pal.bgLit[2], pal.bgLit[3], 0.85)
        g.rectangle('fill', x + 13, horizonY - h + 2, 4, h - 4)
      end
    elseif style == 'glacier' then
      g.polygon('fill', x - 4, horizonY + 4, x + 14, horizonY - h - 4, x + 32, horizonY + 4)
      g.setColor(pal.bgLit[1], pal.bgLit[2], pal.bgLit[3], 0.45)
      g.polygon('fill', x + 14, horizonY - h - 4, x + 22, horizonY + 4, x + 14, horizonY + 4)
    elseif style == 'grid' then
      g.polygon('fill', x, horizonY + 4, x + 15, horizonY - h, x + 30, horizonY + 4)
      g.setColor(pal.bgLit[1], pal.bgLit[2], pal.bgLit[3], 0.7)
      g.line(x, horizonY + 2, x + 15, horizonY - h)
      g.line(x + 15, horizonY - h, x + 30, horizonY + 2)
    else
      g.polygon('fill', x - 4, horizonY + 4, x + 12, horizonY - h, x + 32, horizonY + 4)
    end
  end

  -- Horizon glow line
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.35)
  g.rectangle('fill', 0, floor(horizonY - 2), VW, 4)

  -- Fill below horizon with dark base ground in case hills dip low
  g.setColor(pal.groundA)
  g.rectangle('fill', 0, floor(horizonY), VW, VH - floor(horizonY) + 2)
end

-- Draw a sharp quad strip between two projected scanlines
local function quad(g, x1, y1, w1, x2, y2, w2)
  g.polygon('fill', x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2)
end

local function quadOffset(g, x1, y1, w1, offA1, offB1, x2, y2, w2, offA2, offB2)
  g.polygon('fill',
    x1 + w1 * offA1, y1,
    x1 + w1 * offB1, y1,
    x2 + w2 * offB2, y2,
    x2 + w2 * offA2, y2)
end

-- Render a detailed 3D-styled F-Zero / Wipeout hovercraft hull (used for player, garage & all 15 AI bots!)
function M.drawCraft(g, cx, cy, scale, shape, colors, bank, boosting, muzzleFlash, hitFlash, isPlayer, t)
  if scale < 0.04 then return end
  local w = 38 * scale
  local h = 16 * scale
  local bk = bank or 0
  local tilt = bk * 9 * scale
  local shift = bk * 4 * scale
  local hull = hitFlash and { 1, 1, 1 } or colors.hull
  local dark = hitFlash and { 1, 0.88, 0.88 } or colors.hullDark
  local trim = colors.trim
  local canopy = colors.canopy or { 0.65, 0.96, 1.0 }
  local flame = colors.flame or { 0.4, 0.95, 1.0 }
  local light = {
    min(1, hull[1] * 1.32 + 0.14),
    min(1, hull[2] * 1.32 + 0.14),
    min(1, hull[3] * 1.32 + 0.14),
  }
  local deep = { dark[1] * 0.55, dark[2] * 0.55, dark[3] * 0.62 }
  local metal = { 0.16, 0.18, 0.28 }
  local metalHi = { 0.42, 0.48, 0.62 }
  local pulse = 0.86 + 0.22 * sin((t or 0) * 54)

  -- Helper: draw recessed metallic thruster bell + Mach-diamond plasma jet
  local function thruster(nx, ny, radiusMul)
    local fx = cx + nx * w
    local fy = cy + ny * h + nx * tilt * 0.72
    local rx = (4.6 * (radiusMul or 1)) * scale
    local ry = (3.4 * (radiusMul or 1)) * scale
    local fl = (boosting and 22 or 11) * (radiusMul or 1) * pulse * scale

    -- Outer thruster glow halo
    g.setColor(flame[1], flame[2], flame[3], boosting and 0.42 or 0.26)
    g.polygon('fill', fx - rx * 1.35, fy, fx + rx * 1.35, fy, fx, fy + fl * 1.22)
    -- Main plasma jet plume
    g.setColor(flame[1], flame[2], flame[3], 0.94)
    g.polygon('fill', fx - rx * 0.85, fy, fx + rx * 0.85, fy, fx, fy + fl)
    -- White-hot inner core
    g.setColor(1, 1, 1, 0.96)
    g.polygon('fill', fx - rx * 0.42, fy, fx + rx * 0.42, fy, fx, fy + fl * 0.56)
    -- Mach shock diamond rings when boosting!
    if boosting and scale > 0.35 then
      g.setColor(1, 1, 1, 0.75)
      g.ellipse('fill', fx, fy + fl * 0.38, rx * 0.52, max(1, 1.4 * scale))
      g.ellipse('fill', fx, fy + fl * 0.68, rx * 0.30, max(1, 1.1 * scale))
    end
    -- Recessed metallic exhaust ring
    g.setColor(0.06, 0.07, 0.14, 1)
    g.ellipse('fill', fx, fy, rx * 1.15, ry * 1.05)
    g.setColor(metalHi[1], metalHi[2], metalHi[3], 1)
    g.ellipse('line', fx, fy, rx * 1.12, ry * 1.0)
    g.setColor(flame[1], flame[2], flame[3], 0.95)
    g.ellipse('fill', fx, fy, rx * 0.72, ry * 0.64)
    g.setColor(1, 1, 1, 0.95)
    g.ellipse('fill', fx, fy, rx * 0.34, ry * 0.30)
  end

  -- Under-hull anti-grav repulsor glow
  if scale > 0.25 then
    g.setColor(flame[1], flame[2], flame[3], boosting and 0.32 or 0.18)
    g.ellipse('fill', cx, cy + h * 0.46, w * 0.78, h * 0.28)
  end

  -- Twin wing-mounted plasma cannon barrels + muzzle flare
  if isPlayer and scale > 0.3 then
    local recoil = (muzzleFlash and muzzleFlash > 0) and (3.2 * scale) or 0
    for _, side in ipairs({ -1, 1 }) do
      local bx = cx + side * w * 0.54
      local by = cy - h * 0.44 + side * tilt * 0.52 + recoil
      g.setColor(metal[1], metal[2], metal[3], 1)
      g.rectangle('fill', bx - 2.2 * scale, by - 6 * scale, 4.4 * scale, 8 * scale)
      g.setColor(trim[1], trim[2], trim[3], 0.95)
      g.rectangle('fill', bx - 1.0 * scale, by - 6 * scale, 2.0 * scale, 3 * scale)
      if muzzleFlash and muzzleFlash > 0 then
        g.setColor(flame[1], flame[2], flame[3], 0.9)
        g.circle('fill', bx, by - 7 * scale, 6.0 * scale)
        g.setColor(1, 1, 1, 0.98)
        g.circle('fill', bx, by - 7 * scale, 3.0 * scale)
      end
    end
  end

  -- =========================================================================
  -- 4 DISTINCT SCULPTED 3D HOVERCRAFT DESIGNS
  -- =========================================================================
  if shape == 'viper' then
    -- CRIMSON VIPER: Twin-fang hyper-striker with swept razor wings & triple cluster rockets
    -- Crisp silhouette rim
    g.setColor(0.04, 0.04, 0.10, 0.96)
    g.polygon('fill',
      cx - w * 1.12, cy + h * 0.36 - tilt,
      cx - w * 0.44, cy - h * 0.78 - tilt * 0.4,
      cx - w * 0.18, cy - h * 1.52,
      cx + w * 0.18, cy - h * 1.52,
      cx + w * 0.44, cy - h * 0.78 + tilt * 0.4,
      cx + w * 1.12, cy + h * 0.36 + tilt,
      cx + w * 0.62, cy + h * 0.48 + tilt * 0.5,
      cx - w * 0.62, cy + h * 0.48 - tilt * 0.5)

    -- Left & right swept arrow wings (bevel shaded!)
    g.setColor(dark[1], dark[2], dark[3], 1)
    g.polygon('fill',
      cx - w * 1.06, cy + h * 0.30 - tilt,
      cx - w * 0.42, cy - h * 0.66 - tilt * 0.4,
      cx - w * 0.14, cy + h * 0.28 - tilt * 0.1)
    g.polygon('fill',
      cx + w * 1.06, cy + h * 0.30 + tilt,
      cx + w * 0.42, cy - h * 0.66 + tilt * 0.4,
      cx + w * 0.14, cy + h * 0.28 + tilt * 0.1)

    -- Upper lit wing armor plates
    g.setColor(hull[1], hull[2], hull[3], 1)
    g.polygon('fill',
      cx - w * 0.92, cy + h * 0.14 - tilt * 0.9,
      cx - w * 0.38, cy - h * 0.72 - tilt * 0.4,
      cx - w * 0.12, cy - h * 1.40,
      cx + w * 0.12, cy - h * 1.40,
      cx + w * 0.38, cy - h * 0.72 + tilt * 0.4,
      cx + w * 0.92, cy + h * 0.14 + tilt * 0.9,
      cx + w * 0.48, cy + h * 0.28 + tilt * 0.4,
      cx - w * 0.48, cy + h * 0.28 - tilt * 0.4)

    -- Split twin needle-nose forward fangs with dark air channel
    g.setColor(0.05, 0.05, 0.12, 1)
    g.polygon('fill', cx - w * 0.06, cy - h * 0.92, cx, cy - h * 1.44, cx + w * 0.06, cy - h * 0.92)

    -- Illuminated dorsal ridge + racing stripes
    g.setColor(light[1], light[2], light[3], 1)
    g.polygon('fill',
      cx - w * 0.24 + shift * 0.2, cy + h * 0.12,
      cx - w * 0.14, cy - h * 1.24,
      cx + w * 0.14, cy - h * 1.24,
      cx + w * 0.24 + shift * 0.2, cy + h * 0.12)

    -- Sharp trim chevrons on wings
    g.setColor(trim[1], trim[2], trim[3], 1)
    g.polygon('fill', cx - w * 0.86, cy + h * 0.08 - tilt * 0.85, cx - w * 0.44, cy - h * 0.56 - tilt * 0.4, cx - w * 0.36, cy - h * 0.44 - tilt * 0.35, cx - w * 0.72, cy + h * 0.12 - tilt * 0.7)
    g.polygon('fill', cx + w * 0.86, cy + h * 0.08 + tilt * 0.85, cx + w * 0.44, cy - h * 0.56 + tilt * 0.4, cx + w * 0.36, cy - h * 0.44 + tilt * 0.35, cx + w * 0.72, cy + h * 0.12 + tilt * 0.7)

    -- Canted rear winglets
    g.setColor(dark[1], dark[2], dark[3], 1)
    g.polygon('fill', cx - w * 1.04, cy + h * 0.28 - tilt, cx - w * 1.12, cy - h * 0.48 - tilt, cx - w * 0.82, cy + h * 0.06 - tilt * 0.8)
    g.polygon('fill', cx + w * 1.04, cy + h * 0.28 + tilt, cx + w * 1.12, cy - h * 0.48 + tilt, cx + w * 0.82, cy + h * 0.06 + tilt * 0.8)
    g.setColor(trim[1], trim[2], trim[3], 1)
    g.line(cx - w * 1.10, cy - h * 0.44 - tilt, cx - w * 0.90, cy + h * 0.18 - tilt * 0.85)
    g.line(cx + w * 1.10, cy - h * 0.44 + tilt, cx + w * 0.90, cy + h * 0.18 + tilt * 0.85)

    -- Fighter bubble canopy with bright specular glint
    g.setColor(0.06, 0.07, 0.14, 1)
    g.polygon('fill', cx - w * 0.22, cy - h * 0.10, cx, cy - h * 0.94, cx + w * 0.22, cy - h * 0.10, cx, cy + h * 0.10)
    g.setColor(canopy[1], canopy[2], canopy[3], 1)
    g.polygon('fill', cx - w * 0.17, cy - h * 0.12, cx, cy - h * 0.84, cx + w * 0.17, cy - h * 0.12, cx, cy + h * 0.03)
    g.setColor(1, 1, 1, 0.82)
    g.polygon('fill', cx - w * 0.09, cy - h * 0.28, cx - w * 0.02, cy - h * 0.70, cx + w * 0.04, cy - h * 0.56, cx - w * 0.02, cy - h * 0.24)

    -- Rear engine manifold + triple rocket nozzles
    g.setColor(metal[1], metal[2], metal[3], 1)
    g.polygon('fill', cx - w * 0.58, cy + h * 0.14 - tilt * 0.45, cx + w * 0.58, cy + h * 0.14 + tilt * 0.45, cx + w * 0.50, cy + h * 0.44 + tilt * 0.4, cx - w * 0.50, cy + h * 0.44 - tilt * 0.4)
    thruster(-0.34, 0.30, 0.85)
    thruster(0.34, 0.30, 0.85)
    thruster(0.00, 0.22, 1.05)

  elseif shape == 'titan' then
    -- JADE TITAN: Heavy armored twin-pontoon juggernaut with central railgun spine & quad jets
    g.setColor(0.04, 0.04, 0.10, 0.96)
    g.polygon('fill',
      cx - w * 1.10, cy + h * 0.42 - tilt,
      cx - w * 0.96, cy - h * 0.92 - tilt * 0.8,
      cx - w * 0.40, cy - h * 1.12 - tilt * 0.3,
      cx + w * 0.40, cy - h * 1.12 + tilt * 0.3,
      cx + w * 0.96, cy - h * 0.92 + tilt * 0.8,
      cx + w * 1.10, cy + h * 0.42 + tilt)

    -- Heavy twin outer armored pontoons
    for _, s in ipairs({ -1, 1 }) do
      g.setColor(dark[1], dark[2], dark[3], 1)
      g.polygon('fill',
        cx + s * w * 1.04, cy + h * 0.34 + s * tilt,
        cx + s * w * 0.90, cy - h * 0.86 + s * tilt * 0.8,
        cx + s * w * 0.46, cy - h * 0.96 + s * tilt * 0.4,
        cx + s * w * 0.42, cy + h * 0.36 + s * tilt * 0.4)
      g.setColor(hull[1], hull[2], hull[3], 1)
      g.polygon('fill',
        cx + s * w * 0.92, cy + h * 0.10 + s * tilt * 0.85,
        cx + s * w * 0.84, cy - h * 0.78 + s * tilt * 0.75,
        cx + s * w * 0.50, cy - h * 0.86 + s * tilt * 0.4,
        cx + s * w * 0.48, cy + h * 0.14 + s * tilt * 0.4)
      -- Glowing armored hazard strip on ram shoulders
      g.setColor(trim[1], trim[2], trim[3], 1)
      g.polygon('fill',
        cx + s * w * 0.86, cy - h * 0.32 + s * tilt * 0.75,
        cx + s * w * 0.80, cy - h * 0.72 + s * tilt * 0.7,
        cx + s * w * 0.64, cy - h * 0.76 + s * tilt * 0.55,
        cx + s * w * 0.68, cy - h * 0.30 + s * tilt * 0.55)
    end

    -- Central armored bridge & heavy railgun deck
    g.setColor(hull[1], hull[2], hull[3], 1)
    g.polygon('fill',
      cx - w * 0.48, cy + h * 0.24 - tilt * 0.35,
      cx - w * 0.36, cy - h * 0.96 - tilt * 0.25,
      cx + w * 0.36, cy - h * 0.96 + tilt * 0.25,
      cx + w * 0.48, cy + h * 0.24 + tilt * 0.35)
    g.setColor(light[1], light[2], light[3], 1)
    g.polygon('fill',
      cx - w * 0.22, cy - h * 0.36,
      cx - w * 0.16, cy - h * 1.08,
      cx + w * 0.16, cy - h * 1.08,
      cx + w * 0.22, cy - h * 0.36)

    -- Wide armored visor cockpit
    g.setColor(0.05, 0.06, 0.12, 1)
    g.polygon('fill', cx - w * 0.34, cy - h * 0.14, cx - w * 0.22, cy - h * 0.66, cx + w * 0.22, cy - h * 0.66, cx + w * 0.34, cy - h * 0.14)
    g.setColor(canopy[1], canopy[2], canopy[3], 1)
    g.polygon('fill', cx - w * 0.28, cy - h * 0.18, cx - w * 0.18, cy - h * 0.58, cx + w * 0.18, cy - h * 0.58, cx + w * 0.28, cy - h * 0.18)
    g.setColor(1, 1, 1, 0.75)
    g.rectangle('fill', cx - w * 0.16, cy - h * 0.50, w * 0.14, max(1, 2.2 * scale))

    -- Heavy rear engine housing + QUAD thrusters
    g.setColor(metal[1], metal[2], metal[3], 1)
    g.polygon('fill', cx - w * 0.92, cy + h * 0.14 - tilt * 0.8, cx + w * 0.92, cy + h * 0.14 + tilt * 0.8, cx + w * 0.88, cy + h * 0.46 + tilt * 0.75, cx - w * 0.88, cy + h * 0.46 - tilt * 0.75)
    thruster(-0.68, 0.30, 0.88)
    thruster(-0.24, 0.30, 0.95)
    thruster(0.24, 0.30, 0.95)
    thruster(0.68, 0.30, 0.88)

  elseif shape == 'phantom' then
    -- NOVA PHANTOM: Wipeout stealth split-wing with floating magnetic energy nacelles & V-tails
    g.setColor(0.04, 0.04, 0.10, 0.96)
    g.polygon('fill',
      cx - w * 1.24, cy + h * 0.32 - tilt * 1.1,
      cx - w * 0.52, cy - h * 0.54 - tilt * 0.4,
      cx, cy - h * 1.48,
      cx + w * 0.52, cy - h * 0.54 + tilt * 0.4,
      cx + w * 1.24, cy + h * 0.32 + tilt * 1.1,
      cx + w * 0.56, cy + h * 0.38 + tilt * 0.5,
      cx, cy + h * 0.18,
      cx - w * 0.56, cy + h * 0.38 - tilt * 0.5)

    -- Swept delta main wings
    g.setColor(dark[1], dark[2], dark[3], 1)
    g.polygon('fill',
      cx - w * 1.18, cy + h * 0.26 - tilt * 1.05,
      cx, cy - h * 1.38,
      cx + w * 1.18, cy + h * 0.26 + tilt * 1.05,
      cx + w * 0.52, cy + h * 0.32 + tilt * 0.45,
      cx, cy + h * 0.10,
      cx - w * 0.52, cy + h * 0.32 - tilt * 0.45)

    -- Upper sculpted fuselage + glowing energy veins
    g.setColor(hull[1], hull[2], hull[3], 1)
    g.polygon('fill',
      cx - w * 0.82, cy + h * 0.16 - tilt * 0.72,
      cx - w * 0.26, cy - h * 0.78 - tilt * 0.2,
      cx, cy - h * 1.32,
      cx + w * 0.26, cy - h * 0.78 + tilt * 0.2,
      cx + w * 0.82, cy + h * 0.16 + tilt * 0.72,
      cx, cy + h * 0.08)

    -- Glowing cyan/plasma wing energy conduits
    g.setColor(trim[1], trim[2], trim[3], 0.96)
    g.polygon('fill', cx - w * 1.10, cy + h * 0.22 - tilt, cx - w * 0.52, cy - h * 0.46 - tilt * 0.45, cx - w * 0.42, cy - h * 0.36 - tilt * 0.35, cx - w * 0.92, cy + h * 0.22 - tilt * 0.85)
    g.polygon('fill', cx + w * 1.10, cy + h * 0.22 + tilt, cx + w * 0.52, cy - h * 0.46 + tilt * 0.45, cx + w * 0.42, cy - h * 0.36 + tilt * 0.35, cx + w * 0.92, cy + h * 0.22 + tilt * 0.85)

    -- High canted twin V-tail fins
    g.setColor(light[1], light[2], light[3], 1)
    g.polygon('fill', cx - w * 0.52, cy + h * 0.16 - tilt * 0.45, cx - w * 0.78, cy - h * 0.72 - tilt * 0.65, cx - w * 0.32, cy - h * 0.06 - tilt * 0.3)
    g.polygon('fill', cx + w * 0.52, cy + h * 0.16 + tilt * 0.45, cx + w * 0.78, cy - h * 0.72 + tilt * 0.65, cx + w * 0.32, cy - h * 0.06 + tilt * 0.3)

    -- Sleek crystal diamond canopy
    g.setColor(0.06, 0.05, 0.14, 1)
    g.polygon('fill', cx - w * 0.20, cy - h * 0.14, cx, cy - h * 1.02, cx + w * 0.20, cy - h * 0.14, cx, cy + h * 0.04)
    g.setColor(canopy[1], canopy[2], canopy[3], 1)
    g.polygon('fill', cx - w * 0.15, cy - h * 0.16, cx, cy - h * 0.92, cx + w * 0.15, cy - h * 0.16, cx, cy - h * 0.02)
    g.setColor(1, 1, 1, 0.88)
    g.polygon('fill', cx - w * 0.07, cy - h * 0.34, cx, cy - h * 0.80, cx + w * 0.04, cy - h * 0.56, cx - w * 0.02, cy - h * 0.28)

    -- Twin ion-ring drives
    thruster(-0.34, 0.26, 1.02)
    thruster(0.34, 0.26, 1.02)

  else
    -- BLUE FALCON X (falcon): Iconic F-Zero sculpted twin-intake interceptor!
    -- Crisp silhouette rim
    g.setColor(0.04, 0.04, 0.10, 0.96)
    g.polygon('fill',
      cx - w * 1.14, cy + h * 0.36 - tilt,
      cx - w * 0.88, cy - h * 0.54 - tilt * 0.7,
      cx - w * 0.36, cy - h * 0.92 - tilt * 0.3,
      cx, cy - h * 1.38,
      cx + w * 0.36, cy - h * 0.92 + tilt * 0.3,
      cx + w * 0.88, cy - h * 0.54 + tilt * 0.7,
      cx + w * 1.14, cy + h * 0.36 + tilt,
      cx + w * 0.66, cy + h * 0.48 + tilt * 0.5,
      cx - w * 0.66, cy + h * 0.48 - tilt * 0.5)

    -- Deep shadowed under-wings & side intake pods
    g.setColor(deep[1], deep[2], deep[3], 1)
    g.polygon('fill',
      cx - w * 1.08, cy + h * 0.32 - tilt,
      cx - w * 0.82, cy - h * 0.48 - tilt * 0.7,
      cx + w * 0.82, cy - h * 0.48 + tilt * 0.7,
      cx + w * 1.08, cy + h * 0.32 + tilt)

    -- Sculpted gull-wing side pods (left & right with dynamic banking highlight!)
    for _, s in ipairs({ -1, 1 }) do
      local litSide = (s * bk < 0) and light or hull
      g.setColor(dark[1], dark[2], dark[3], 1)
      g.polygon('fill',
        cx + s * w * 1.06, cy + h * 0.26 + s * tilt,
        cx + s * w * 0.82, cy - h * 0.46 + s * tilt * 0.7,
        cx + s * w * 0.44, cy - h * 0.56 + s * tilt * 0.4,
        cx + s * w * 0.42, cy + h * 0.28 + s * tilt * 0.35)
      g.setColor(litSide[1], litSide[2], litSide[3], 1)
      g.polygon('fill',
        cx + s * w * 0.96, cy + h * 0.14 + s * tilt * 0.9,
        cx + s * w * 0.76, cy - h * 0.42 + s * tilt * 0.65,
        cx + s * w * 0.46, cy - h * 0.48 + s * tilt * 0.4,
        cx + s * w * 0.46, cy + h * 0.14 + s * tilt * 0.4)
      -- Glowing intake energy vent
      g.setColor(flame[1], flame[2], flame[3], 0.92)
      g.polygon('fill',
        cx + s * w * 0.78, cy - h * 0.04 + s * tilt * 0.7,
        cx + s * w * 0.72, cy - h * 0.26 + s * tilt * 0.62,
        cx + s * w * 0.58, cy - h * 0.28 + s * tilt * 0.5,
        cx + s * w * 0.62, cy - h * 0.02 + s * tilt * 0.5)
    end

    -- Central sculpted fuselage body
    g.setColor(hull[1], hull[2], hull[3], 1)
    g.polygon('fill',
      cx - w * 0.52, cy + h * 0.20 - tilt * 0.4,
      cx - w * 0.32, cy - h * 0.84 - tilt * 0.25,
      cx, cy - h * 1.30,
      cx + w * 0.32, cy - h * 0.84 + tilt * 0.25,
      cx + w * 0.52, cy + h * 0.20 + tilt * 0.4)

    -- Bright metallic nose highlight & iconic gold center racing stripe
    g.setColor(light[1], light[2], light[3], 1)
    g.polygon('fill',
      cx - w * 0.26 + shift * 0.2, cy - h * 0.10,
      cx - w * 0.14, cy - h * 1.18,
      cx + w * 0.14, cy - h * 1.18,
      cx + w * 0.26 + shift * 0.2, cy - h * 0.10)
    g.setColor(trim[1], trim[2], trim[3], 1)
    g.polygon('fill',
      cx - w * 0.11, cy + h * 0.14,
      cx - w * 0.07, cy - h * 1.24,
      cx + w * 0.07, cy - h * 1.24,
      cx + w * 0.11, cy + h * 0.14)

    -- Twin iconic angled stabilizer fins with gold leading edge
    for _, s in ipairs({ -1, 1 }) do
      g.setColor(dark[1], dark[2], dark[3], 1)
      g.polygon('fill',
        cx + s * w * 0.94, cy + h * 0.20 + s * tilt * 0.9,
        cx + s * w * 1.04, cy - h * 0.66 + s * tilt * 0.95,
        cx + s * w * 0.74, cy + h * 0.08 + s * tilt * 0.65)
      g.setColor(trim[1], trim[2], trim[3], 1)
      g.polygon('fill',
        cx + s * w * 0.96, cy + h * 0.14 + s * tilt * 0.9,
        cx + s * w * 1.04, cy - h * 0.66 + s * tilt * 0.95,
        cx + s * w * 0.90, cy - h * 0.32 + s * tilt * 0.82)
    end

    -- Wraparound tinted cockpit canopy + specular glass streak
    g.setColor(0.05, 0.06, 0.14, 1)
    g.polygon('fill', cx - w * 0.28, cy - h * 0.10, cx - w * 0.14, cy - h * 0.72, cx, cy - h * 0.90, cx + w * 0.14, cy - h * 0.72, cx + w * 0.28, cy - h * 0.10, cx, cy + h * 0.08)
    g.setColor(canopy[1], canopy[2], canopy[3], 1)
    g.polygon('fill', cx - w * 0.22, cy - h * 0.12, cx - w * 0.11, cy - h * 0.66, cx, cy - h * 0.82, cx + w * 0.11, cy - h * 0.66, cx + w * 0.22, cy - h * 0.12, cx, cy + h * 0.02)
    g.setColor(1, 1, 1, 0.86)
    g.polygon('fill', cx - w * 0.12, cy - h * 0.26, cx - w * 0.04, cy - h * 0.68, cx + w * 0.03, cy - h * 0.56, cx - w * 0.04, cy - h * 0.22)

    -- Rear sculpted engine cowling + recessed dual turbine thrusters
    g.setColor(metal[1], metal[2], metal[3], 1)
    g.polygon('fill',
      cx - w * 0.64, cy + h * 0.10 - tilt * 0.5,
      cx + w * 0.64, cy + h * 0.10 + tilt * 0.5,
      cx + w * 0.56, cy + h * 0.44 + tilt * 0.45,
      cx - w * 0.56, cy + h * 0.44 - tilt * 0.45)
    g.setColor(metalHi[1], metalHi[2], metalHi[3], 0.85)
    g.line(cx - w * 0.60, cy + h * 0.12 - tilt * 0.48, cx + w * 0.60, cy + h * 0.12 + tilt * 0.48)

    thruster(-0.32, 0.28, 1.05)
    thruster(0.32, 0.28, 1.05)
  end

  -- Crisp glowing rear brake / tail-light strips on outer cowling
  local tailR = isPlayer and 0.38 or 1.0
  local tailG = isPlayer and 0.96 or 0.22
  local tailB = isPlayer and 1.0 or 0.28
  g.setColor(tailR, tailG, tailB, 0.95)
  g.rectangle('fill', cx - w * 0.72, cy + h * 0.14 - tilt * 0.6, max(2, w * 0.15), max(1.5, h * 0.13))
  g.rectangle('fill', cx + w * 0.57, cy + h * 0.14 + tilt * 0.6, max(2, w * 0.15), max(1.5, h * 0.13))
end

-- Draw trackside 3D props and overhead gates clipped against hill horizon
local function drawProp(g, prop, px, py, rw, scale, clipY, pal, t)
  local sx = px + rw * prop.side
  local sc = rw / 180
  if sc < 0.05 then return end

  if prop.kind == 'arch' or prop.kind == 'gantry' or prop.kind == 'warp' then
    local lx = px - rw * 1.16
    local rx = px + rw * 1.16
    local h = (prop.kind == 'warp' and 128 or 94) * sc
    local topY = py - h
    local botY = min(py, clipY)
    if botY <= topY + 2 then return end
    local pw = max(2, 10 * sc)

    local col = (prop.kind == 'warp') and { 0.45, 0.98, 1.0 }
      or (prop.kind == 'gantry') and { 1.0, 0.90, 0.32 }
      or pal.rail
    g.setColor(0.10, 0.11, 0.22, 1)
    g.rectangle('fill', lx - pw, topY, pw, botY - topY)
    g.rectangle('fill', rx, topY, pw, botY - topY)
    g.setColor(col[1], col[2], col[3], 0.92)
    g.rectangle('fill', lx - pw * 0.6, topY, max(1, pw * 0.4), botY - topY)
    g.rectangle('fill', rx + pw * 0.2, topY, max(1, pw * 0.4), botY - topY)

    -- Overhead crossbar
    if topY < clipY then
      local barH = max(2, 11 * sc)
      g.setColor(0.09, 0.10, 0.20, 1)
      g.rectangle('fill', lx - pw, topY, (rx - lx) + pw * 2, barH)
      g.setColor(col[1], col[2], col[3], 0.95)
      g.rectangle('fill', lx, topY + barH * 0.25, rx - lx, max(1, barH * 0.45))

      if prop.kind == 'warp' then
        -- Glowing portal shimmer inside warp gate
        local pulse = 0.22 + 0.14 * sin(t * 10)
        g.setColor(0.38, 0.96, 1.0, pulse)
        g.rectangle('fill', lx, topY + barH, rx - lx, max(0, botY - topY - barH))
      end
    end
    return
  end

  local h = (prop.kind == 'beacon' and 68 or 54) * sc
  local w = (prop.kind == 'beacon' and 12 or 16) * sc
  local topY = py - h
  local botY = min(py, clipY)
  if botY <= topY + 2 then return end

  if prop.kind == 'crystal' or prop.kind == 'omega' then
    g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.9)
    g.polygon('fill', sx - w * 0.6, botY, sx, topY, sx + w * 0.6, botY)
    g.setColor(1, 1, 1, 0.55)
    g.polygon('fill', sx - w * 0.2, botY, sx, topY, sx + w * 0.15, botY)
  elseif prop.kind == 'canyon' or prop.kind == 'obelisk' then
    g.setColor(pal.bgNear[1], pal.bgNear[2], pal.bgNear[3], 1)
    g.polygon('fill', sx - w * 0.7, botY, sx - w * 0.35, topY, sx + w * 0.35, topY, sx + w * 0.7, botY)
    g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.85)
    g.rectangle('fill', sx - w * 0.16, topY + 2, max(1, w * 0.32), max(1, (botY - topY) * 0.3))
  elseif prop.kind == 'lava' then
    g.setColor(0.24, 0.10, 0.12, 1)
    g.polygon('fill', sx - w * 0.8, botY, sx - w * 0.25, topY, sx + w * 0.25, topY, sx + w * 0.8, botY)
    g.setColor(1.0, 0.55, 0.14, 0.9)
    g.circle('fill', sx, topY + 2, max(1.5, w * 0.32))
  else
    -- Sci-fi pylon / beacon / tesla / holo tower
    g.setColor(0.11, 0.13, 0.24, 1)
    g.rectangle('fill', sx - w * 0.36, topY, max(2, w * 0.72), botY - topY)
    g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.95)
    g.rectangle('fill', sx - w * 0.14, topY + 2, max(1, w * 0.28), max(1, (botY - topY) * 0.75))
    g.setColor(1, 1, 1, 0.9)
    g.rectangle('fill', sx - w * 0.44, topY, max(2, w * 0.88), max(1.5, 4 * sc))
  end
end

-- Project any 3D world (z, x, alt) onto the precomputed road segment array
local function projectOnRoad(eng, proj, baseAbsIdx, objZ, objX, objAlt)
  local dz = eng:wrapDeltaZ(objZ, eng.player.z)
  local relSeg = dz / SEG_LEN + (PLAYER_DEPTH / SEG_LEN)
  local k = floor(relSeg)
  if k < 1 or k >= #proj then return nil end
  local frac = relSeg - k
  local a = proj[k]
  local b = proj[k + 1]
  if not a or not b then return nil end
  local px = a.x1 + (b.x1 - a.x1) * frac
  local py = a.y1 + (b.y1 - a.y1) * frac
  local rw = a.w1 + (b.w1 - a.w1) * frac
  local sc = a.s1 + (b.s1 - a.s1) * frac
  local clipY = min(a.clipY, b.clipY)
  local sx = px + rw * objX
  local sy = py - (objAlt or 0) * sc * (VH * 0.5)
  return sx, sy, rw, sc, clipY, k
end

local function drawWeatherAndSpeedLines(g, eng, spdRatio)
  local kind = eng.map.weather
  for _, w in ipairs(eng.weather) do
    if kind == 'rain' then
      g.setColor(0.68, 0.88, 1.0, 0.32)
      g.line(w.x, w.y, w.x - 4 * w.z, w.y + 10 * w.z)
    elseif kind == 'snow' then
      g.setColor(0.95, 1.0, 1.0, 0.65)
      g.rectangle('fill', floor(w.x), floor(w.y), 2, 2)
    elseif kind == 'embers' then
      g.setColor(1.0, 0.62, 0.22, 0.72)
      g.rectangle('fill', floor(w.x), floor(w.y), 2, 2)
    elseif kind == 'spores' then
      g.setColor(0.75, 1.0, 0.32, 0.55)
      g.rectangle('fill', floor(w.x), floor(w.y), 2, 2)
    elseif kind == 'sand' then
      g.setColor(1.0, 0.84, 0.48, 0.32)
      g.rectangle('fill', floor(w.x), floor(w.y), 5, 1)
    else
      g.setColor(0.78, 0.95, 1.0, 0.45)
      g.rectangle('fill', floor(w.x), floor(w.y), 2, 1)
    end
  end

  -- Radial hyper-speed warp lines around screen borders above 92% top speed
  if spdRatio > 0.94 then
    local intensity = clamp((spdRatio - 0.94) * 2.1, 0, 1)
    local t = eng.time
    g.setColor(0.65, 0.98, 1.0, intensity * 0.42)
    for i = 1, 14 do
      local a = (i / 14) * math.pi * 2 + sin(t * 2 + i) * 0.08
      local r1 = 150 + ((t * 420 + i * 37) % 70)
      local r2 = r1 + 26 + intensity * 26
      g.line(240 + cos(a) * r1, 136 + sin(a) * r1 * 0.62, 240 + cos(a) * r2, 136 + sin(a) * r2 * 0.62)
    end
  end
end

-- Draw the complete pseudo-3D scene (road, props, bots, lasers, explosions, player craft, weather)
function M.drawWorld(eng)
  local g = love.graphics
  local p = eng.player
  local pal = eng.map.palette
  local t = eng.time

  -- Screen shake offset
  local shakeX, shakeY = 0, 0
  if eng.shake > 0.2 then
    shakeX = (sin(t * 73) * eng.shake)
    shakeY = (cos(t * 61) * eng.shake * 0.7)
  end

  g.push()
  g.translate(floor(shakeX), floor(shakeY))

  -- Camera eye slightly behind player so road flows smoothly underneath
  local camZ = p.z - PLAYER_DEPTH
  if not eng.isEndless then
    while camZ < 0 do camZ = camZ + eng.trackLength end
    camZ = camZ % eng.trackLength
  elseif camZ < 0 then
    camZ = 0
  end

  local baseSeg, baseAbsIdx = eng:segmentAtZ(camZ)
  local basePercent = (camZ % SEG_LEN) / SEG_LEN
  local playerGroundY = eng:heightAtZ(p.z)
  local camY = playerGroundY + CAM_HEIGHT + p.alt * 1.45
  local camX = p.x * ROAD_HALF * 0.88
  local camDepth = 0.84 - eng.fovZoom * 0.32

  -- Dynamic horizon height shifts slightly with hill slope & altitude
  local pSeg = eng:segmentAtZ(p.z)
  local slopeTilt = clamp((pSeg.y2 - pSeg.y1) / SEG_LEN * 18, -22, 22)
  local horizonY = HORIZON_BASE + slopeTilt - p.alt * 0.03

  -- 1) Sky & 2-layer parallax world backdrop
  drawBackdrop(g, eng, horizonY)

  -- 2) Project road segments near-to-far and draw road polygons with hill occlusion!
  local proj = {}
  local maxY = VH + 10
  local dx = -(baseSeg.curve * basePercent)
  local xCurve = 0
  local halfW = VW * 0.5
  local halfH = VH * 0.5

  for n = 0, DRAW_DIST - 1 do
    local seg = eng:getSegment(baseAbsIdx + n)
    local z1 = (n - basePercent) * SEG_LEN
    local z2 = z1 + SEG_LEN
    if z1 < 80 then z1 = 80 end
    if z2 <= z1 then z2 = z1 + 1 end

    local s1 = camDepth / z1
    local s2 = camDepth / z2

    local px1 = halfW + (0 - camX - xCurve) * s1 * halfW
    local py1 = horizonY - (seg.y1 - camY) * s1 * halfH
    local pw1 = ROAD_HALF * s1 * halfW

    local nextCurveX = xCurve + dx
    local px2 = halfW + (0 - camX - nextCurveX) * s2 * halfW
    local py2 = horizonY - (seg.y2 - camY) * s2 * halfH
    local pw2 = ROAD_HALF * s2 * halfW

    xCurve = nextCurveX
    dx = dx + seg.curve

    local segClip = maxY
    proj[n + 1] = {
      seg = seg,
      x1 = px1, y1 = py1, w1 = pw1, s1 = s1,
      x2 = px2, y2 = py2, w2 = pw2, s2 = s2,
      clipY = segClip,
    }

    if py2 < maxY and py1 > py2 then
      local drawY1 = min(py1, maxY)
      local drawY2 = py2
      local alt = (seg.colorIdx == 0)

      -- Off-road terrain band
      g.setColor(alt and pal.groundA or pal.groundB)
      g.rectangle('fill', 0, drawY2, VW, drawY1 - drawY2 + 1)

      -- Magnetic outer barrier / elevated track glow edge
      g.setColor(pal.rail[1], pal.rail[2], pal.rail[3], alt and 0.95 or 0.55)
      quad(g, px1, drawY1, pw1 * 1.15, px2, drawY2, pw2 * 1.15)

      -- Rumble strips
      g.setColor(alt and pal.rumbleA or pal.rumbleB)
      quad(g, px1, drawY1, pw1 * 1.07, px2, drawY2, pw2 * 1.07)

      -- Main road surface
      if seg.isFinish then
        -- Checkered Start/Finish line
        g.setColor(1, 1, 1, 1)
        quad(g, px1, drawY1, pw1, px2, drawY2, pw2)
        g.setColor(0.08, 0.08, 0.14, 1)
        for c = -4, 3, 2 do
          local offA = c * 0.25 + (alt and 0 or 0.25)
          quadOffset(g, px1, drawY1, pw1, offA, offA + 0.25, px2, drawY2, pw2, offA, offA + 0.25)
        end
      else
        g.setColor(alt and pal.roadA or pal.roadB)
        quad(g, px1, drawY1, pw1, px2, drawY2, pw2)

        -- Subtle cyber center track strip & dashed lane dividers
        if alt then
          g.setColor(pal.lane[1], pal.lane[2], pal.lane[3], 0.55)
          quad(g, px1, drawY1, pw1 * 0.025, px2, drawY2, pw2 * 0.025)
          quadOffset(g, px1, drawY1, pw1, -0.35, -0.32, px2, drawY2, pw2, -0.35, -0.32)
          quadOffset(g, px1, drawY1, pw1, 0.32, 0.35, px2, drawY2, pw2, 0.32, 0.35)
        end
      end

      -- On-road pads: Boost Chevrons, Recharge Strips, Jump Ramps, Mines
      for _, pad in ipairs(seg.pads) do
        local a = pad.x - pad.w
        local b = pad.x + pad.w
        if pad.kind == 'boost' then
          local pulse = 0.72 + 0.28 * sin(t * 18 + n)
          g.setColor(1.0, 0.92 * pulse, 0.18, 0.96)
          quadOffset(g, px1, drawY1, pw1, a, b, px2, drawY2, pw2, a, b)
          g.setColor(0.36, 0.98, 1.0, 0.95)
          quadOffset(g, px1, drawY1, pw1, a + pad.w * 0.35, b - pad.w * 0.35, px2, drawY2, pw2, a + pad.w * 0.35, b - pad.w * 0.35)
        elseif pad.kind == 'recharge' then
          local pulse = 0.65 + 0.35 * sin(t * 12 + n * 0.5)
          g.setColor(1.0, 0.28, 0.72, 0.88 * pulse)
          quadOffset(g, px1, drawY1, pw1, a, b, px2, drawY2, pw2, a, b)
          g.setColor(1.0, 0.85, 0.96, 0.75)
          quadOffset(g, px1, drawY1, pw1, a + pad.w * 0.4, b - pad.w * 0.4, px2, drawY2, pw2, a + pad.w * 0.4, b - pad.w * 0.4)
        elseif pad.kind == 'jump' then
          g.setColor(1.0, 0.52, 0.14, 0.96)
          quadOffset(g, px1, drawY1, pw1, a, b, px2, drawY2, pw2, a, b)
          g.setColor(1.0, 0.96, 0.68, 0.9)
          quadOffset(g, px1, drawY1, pw1, a + pad.w * 0.25, b - pad.w * 0.25, px2, drawY2, pw2, a + pad.w * 0.25, b - pad.w * 0.25)
        end
      end

      maxY = drawY2
    end
  end

  -- 3) Collect all 3D billboards / entities into depth buckets (far-to-near painter's sort!)
  local buckets = {}
  local function pushBucket(k, item)
    if k < 1 or k > #proj then return end
    local b = buckets[k]
    if not b then b = {}; buckets[k] = b end
    b[#b + 1] = item
  end

  -- AI Racing Bots
  for _, e in ipairs(eng.enemies) do
    if e.alive then
      local sx, sy, rw, sc, clipY, k = projectOnRoad(eng, proj, baseAbsIdx, e.z, e.x, 0)
      if sx and sy < clipY + 14 then
        pushBucket(k, { kind = 'enemy', obj = e, sx = sx, sy = sy, rw = rw, sc = sc, clipY = clipY })
      end
    end
  end

  -- Player shots
  for _, s in ipairs(eng.shots) do
    local sx, sy, rw, sc, clipY, k = projectOnRoad(eng, proj, baseAbsIdx, s.z, s.x, s.alt or 0)
    if sx and sy < clipY + 8 then
      pushBucket(k, { kind = 'shot', obj = s, sx = sx, sy = sy, rw = rw, sc = sc, clipY = clipY })
    end
  end

  -- Enemy shots
  for _, s in ipairs(eng.enemyShots) do
    local sx, sy, rw, sc, clipY, k = projectOnRoad(eng, proj, baseAbsIdx, s.z, s.x, 8)
    if sx and sy < clipY + 8 then
      pushBucket(k, { kind = 'eshot', obj = s, sx = sx, sy = sy, rw = rw, sc = sc, clipY = clipY })
    end
  end

  -- Energy Orbs
  for _, o in ipairs(eng.orbs) do
    if o.alive then
      local sx, sy, rw, sc, clipY, k = projectOnRoad(eng, proj, baseAbsIdx, o.z, o.x, 22 + sin(t * 8 + o.t) * 8)
      if sx and sy < clipY + 8 then
        pushBucket(k, { kind = 'orb', obj = o, sx = sx, sy = sy, rw = rw, sc = sc, clipY = clipY })
      end
    end
  end

  -- Explosions
  for _, ex in ipairs(eng.explosions) do
    local sx, sy, rw, sc, clipY, k = projectOnRoad(eng, proj, baseAbsIdx, ex.z, ex.x, ex.alt or 16)
    if sx and sy < clipY + 24 then
      pushBucket(k, { kind = 'explosion', obj = ex, sx = sx, sy = sy, rw = rw, sc = sc, clipY = clipY })
    end
  end

  -- 4) Render far-to-near: trackside props, mines, orbs, bots, projectiles, explosions
  for n = #proj, 1, -1 do
    local pr = proj[n]
    local seg = pr.seg

    -- Trackside props
    for _, prop in ipairs(seg.props) do
      drawProp(g, prop, pr.x1, pr.y1, pr.w1, pr.s1, pr.clipY, pal, t)
    end

    -- 3D Blinking Track Mines
    for _, pad in ipairs(seg.pads) do
      if pad.kind == 'mine' and pad.alive and pr.y1 < pr.clipY + 4 then
        local mx = pr.x1 + pr.w1 * pad.x
        local r = max(1.5, pr.w1 * 0.07)
        g.setColor(0.20, 0.08, 0.28, 1)
        g.circle('fill', mx, pr.y1 - r * 0.6, r)
        local blink = sin(t * 14 + n) > 0
        g.setColor(blink and 0.78 or 1.0, blink and 1.0 or 0.25, 0.22, 1)
        g.circle('fill', mx, pr.y1 - r * 0.8, r * 0.55)
      end
    end

    -- Dynamic entities at this depth bucket
    local b = buckets[n]
    if b then
      for _, it in ipairs(b) do
        local sc = it.rw / 170
        if it.kind == 'enemy' then
          local e = it.obj
          local craftScale = clamp(sc * 1.15, 0.08, 1.55)
          -- Shadow
          g.setColor(0, 0, 0, 0.42)
          g.ellipse('fill', it.sx, it.sy + 2 * craftScale, 22 * craftScale, 5 * craftScale)

          local eCols = {
            hull = e.colorA,
            hullDark = e.colorB,
            trim = e.trim,
            canopy = { 1.0, 0.95, 0.65 },
            flame = (e.boostTimer and e.boostTimer > 0) and { 0.42, 0.98, 1.0 } or { 1.0, 0.55, 0.2 },
          }
          M.drawCraft(g, it.sx, it.sy - 6 * craftScale, craftScale, e.shape or 'falcon', eCols, e.bank, e.boostTimer and e.boostTimer > 0, false, e.hitFlash > 0, false, t)

          -- Gunship/Ace firing telegraph ring
          if e.chargeTelegraph > 0 then
            g.setColor(1, 0.22, 0.28, 0.85)
            g.circle('line', it.sx, it.sy - 10 * craftScale, (16 - e.chargeTelegraph * 10) * craftScale)
          end

          -- Target lock-on reticle & bot callsign + HP bar
          local isLocked = (p.lockTarget == e)
          if isLocked and craftScale > 0.14 then
            local boxR = max(8, 22 * craftScale)
            local ly = it.sy - 8 * craftScale
            local pulse = sin(t * 18) * 1.5
            g.setColor(1.0, 0.90, 0.24, 0.95)
            -- Corner target brackets
            local L = max(3, boxR * 0.35)
            g.line(it.sx - boxR - pulse, ly - boxR - pulse, it.sx - boxR - pulse + L, ly - boxR - pulse)
            g.line(it.sx - boxR - pulse, ly - boxR - pulse, it.sx - boxR - pulse, ly - boxR - pulse + L)
            g.line(it.sx + boxR + pulse, ly - boxR - pulse, it.sx + boxR + pulse - L, ly - boxR - pulse)
            g.line(it.sx + boxR + pulse, ly - boxR - pulse, it.sx + boxR + pulse, ly - boxR - pulse + L)
            g.line(it.sx - boxR - pulse, ly + boxR + pulse, it.sx - boxR - pulse + L, ly + boxR + pulse)
            g.line(it.sx - boxR - pulse, ly + boxR + pulse, it.sx - boxR - pulse, ly + boxR + pulse - L)
            g.line(it.sx + boxR + pulse, ly + boxR + pulse, it.sx + boxR + pulse - L, ly + boxR + pulse)
            g.line(it.sx + boxR + pulse, ly + boxR + pulse, it.sx + boxR + pulse, ly + boxR + pulse - L)
          end

          -- Show HP bar & Callsign for close / damaged / locked / Ace bots (hidden in demo background)
          if eng.mode ~= 'demo' and (craftScale > 0.22 or isLocked or e.kind == 'ace' or e.hp < e.maxHp) then
            local bw = max(14, 34 * craftScale)
            local by = it.sy - 24 * craftScale
            if e.hp < e.maxHp or isLocked or e.kind == 'ace' then
              g.setColor(0.06, 0.06, 0.12, 0.85)
              g.rectangle('fill', it.sx - bw * 0.5 - 1, by - 1, bw + 2, 4)
              g.setColor(e.kind == 'ace' and { 1.0, 0.84, 0.2 } or { 1.0, 0.30, 0.38 })
              g.rectangle('fill', it.sx - bw * 0.5, by, bw * max(0, e.hp / e.maxHp), 2)
            end
            if (craftScale > 0.34 or isLocked or e.kind == 'ace') and e.callsign then
              M.text(e.callsign, it.sx, by - 8, e.kind == 'ace' and { 1.0, 0.88, 0.3 } or (isLocked and { 1.0, 0.94, 0.4 } or { 0.86, 0.94, 1.0 }), 0.75, 'center')
            end
          end
        elseif it.kind == 'shot' then
          local s = it.obj
          local r = max(1.6, (s.kind == 'rail' and 7.5 or (s.kind == 'missile' and 6.0 or 4.2)) * sc)
          g.setColor(s.color[1], s.color[2], s.color[3], 0.95)
          g.ellipse('fill', it.sx, it.sy - r, r * 0.8, r * 1.9)
          g.setColor(1, 1, 1, 0.95)
          g.circle('fill', it.sx, it.sy - r, r * 0.55)
        elseif it.kind == 'eshot' then
          local s = it.obj
          local r = max(2.2, 7.2 * sc)
          g.setColor(s.color[1], s.color[2], s.color[3], 0.95)
          g.circle('fill', it.sx, it.sy - r, r)
          g.setColor(1, 0.95, 0.8, 0.95)
          g.circle('fill', it.sx, it.sy - r, r * 0.45)
        elseif it.kind == 'orb' then
          local r = max(2.0, 8.5 * sc)
          g.setColor(0.32, 1.0, 0.75, 0.42)
          g.circle('fill', it.sx, it.sy - r, r * 1.6)
          g.setColor(0.45, 1.0, 0.82, 0.95)
          g.circle('fill', it.sx, it.sy - r, r)
          g.setColor(1, 1, 1, 0.95)
          g.circle('fill', it.sx, it.sy - r, r * 0.42)
        elseif it.kind == 'explosion' then
          local ex = it.obj
          local u = ex.t / ex.duration
          local r = max(4, (14 + u * 54) * sc * ex.size)
          g.setColor(ex.color[1], ex.color[2], ex.color[3], (1 - u) * 0.85)
          g.circle('fill', it.sx, it.sy - r * 0.35, r)
          g.setColor(1.0, 0.94, 0.52, (1 - u) * 0.95)
          g.circle('fill', it.sx, it.sy - r * 0.35, r * 0.58)
          g.setColor(1, 1, 1, (1 - u))
          g.circle('line', it.sx, it.sy - r * 0.35, r * 1.25)
        end
      end
    end
  end

  -- 5) Player Hovercraft in crisp 3D foreground!
  if p.alive then
    local hoverBob = sin(t * 13) * 1.8
    local px = VW * 0.5 + p.driftAngle * 16 + (p.bashTimer > 0 and p.bashDir * 14 or 0)
    local groundPy = 228 + p.landSquash * 5
    local altPx = min(78, p.alt * 0.24)
    local py = groundPy - altPx + hoverBob
    local pScale = 1.18 + (p.alt * 0.0005) - p.landSquash * 0.08

    -- Ground shadow shrinks & separates when jumping!
    local shScale = max(0.35, 1 - altPx / 110)
    g.setColor(0, 0, 0, 0.45 * shScale)
    g.ellipse('fill', px, groundPy + 12, 34 * shScale, 7 * shScale)

    -- Shield recharge / invulnerability aura
    if p.recharging or p.bashTimer > 0 then
      g.setColor(p.recharging and { 1.0, 0.38, 0.82, 0.42 } or { 0.42, 0.98, 1.0, 0.45 })
      g.ellipse('fill', px, py - 2, 46, 20)
    end

    local blinkHide = (p.invuln > 0 and floor(t * 24) % 2 == 0 and p.hitFlash > 0)
    if not blinkHide then
      local boosting = (p.boostTimer > 0 or p.padBoost > 0 or p.miniTurbo > 0)
      M.drawCraft(g, px, py, pScale, eng.craft.shape, eng.craft.colors, p.roll, boosting, p.muzzleFlash, p.hitFlash > 0, true, t)
    end
  end

  -- 6) Drift & collision sparks
  for _, s in ipairs(eng.sparks) do
    g.setColor(s.color[1], s.color[2], s.color[3], min(1, s.life * 4))
    g.rectangle('fill', floor(s.x), floor(s.y), 2, 2)
  end

  -- 7) Weather & Speed Warp Lines
  local spdRatio = p.speed / eng.craft.topSpeed
  drawWeatherAndSpeedLines(g, eng, spdRatio)

  -- 8) Flash overlays (Warp Gate / Storm Lightning / Hit Flash)
  if eng.warpFlash > 0 then
    g.setColor(0.55, 0.98, 1.0, eng.warpFlash * 0.55)
    g.rectangle('fill', 0, 0, VW, VH)
  end
  if eng.lightningFlash > 0 then
    g.setColor(0.85, 0.90, 1.0, eng.lightningFlash * 0.35)
    g.rectangle('fill', 0, 0, VW, VH)
  end
  if p.hitFlash > 0 then
    g.setColor(1.0, 0.18, 0.22, p.hitFlash * 0.45)
    g.rectangle('fill', 0, 0, VW, VH)
  end

  -- 9) Floating Combat / Drift Popups
  for _, pop in ipairs(eng.popups) do
    local alpha = min(1, pop.life * 2)
    M.text(pop.text, pop.x, pop.y, { pop.color[1], pop.color[2], pop.color[3], alpha }, 1, 'center')
  end

  g.pop()
end

-- Draw full Racing + Combat Cockpit HUD
function M.drawHUD(eng, isGamepad)
  local g = love.graphics
  local p = eng.player
  local pal = eng.map.palette
  local t = eng.time

  -- Top-left panel: ENERGY / BOOST + OVERDRIVE MISSILE METER
  g.setColor(0.05, 0.06, 0.14, 0.76)
  g.rectangle('fill', 8, 6, 132, 34)
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.8)
  g.rectangle('line', 8.5, 6.5, 131, 33)

  local ePct = clamp(p.energy / p.maxEnergy, 0, 1)
  local lowE = ePct < 0.25
  local eCol = p.recharging and { 1.0, 0.42, 0.85 }
    or (lowE and (floor(t * 10) % 2 == 0 and { 1.0, 0.22, 0.26 } or { 1.0, 0.7, 0.2 }))
    or (p.boosting and { 0.42, 0.98, 1.0 } or { 0.35, 0.95, 0.56 })
  M.text(lowE and 'LOW ENERGY!' or 'ENERGY', 13, 9, eCol, 0.85)
  M.text(floor(ePct * 100) .. '%', 134, 9, { 1, 1, 1 }, 0.85, 'right')

  g.setColor(0.14, 0.15, 0.26, 1)
  g.rectangle('fill', 13, 18, 122, 7)
  g.setColor(eCol[1], eCol[2], eCol[3], 1)
  g.rectangle('fill', 13, 18, floor(122 * ePct), 7)
  -- Segment ticks
  g.setColor(0.05, 0.06, 0.14, 0.7)
  for i = 1, 9 do g.rectangle('fill', 13 + i * 12, 18, 1, 7) end

  -- Overdrive missile charge bar
  local odPct = clamp(p.overdrive / 100, 0, 1)
  local odReady = odPct >= 1
  local odCol = odReady and (floor(t * 10) % 2 == 0 and { 1.0, 0.92, 0.25 } or { 0.45, 0.98, 1.0 }) or { 0.72, 0.52, 1.0 }
  M.text(odReady and (isGamepad and 'SALVO Y!' or 'SALVO S!') or 'SALVO', 13, 29, odCol, 1)
  g.setColor(0.14, 0.15, 0.26, 1)
  g.rectangle('fill', 74, 30, 61, 5)
  g.setColor(odCol[1], odCol[2], odCol[3], 1)
  g.rectangle('fill', 74, 30, floor(61 * odPct), 5)

  -- Top-center header: Map name + Mode progress (Lap/Pos OR Sector/Dist)
  g.setColor(0.05, 0.06, 0.14, 0.76)
  g.rectangle('fill', 152, 6, 176, 30)
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.8)
  g.rectangle('line', 152.5, 6.5, 175, 29)
  M.text(eng.map.name, 240, 9, pal.accent, 1, 'center')
  if eng.isEndless then
    M.text('SEC ' .. eng.sector .. '   ' .. floor(eng.distance) .. 'M', 240, 22, { 1, 0.96, 0.85 }, 0.9, 'center')
  else
    M.text('POS ' .. eng:rankLabel(eng.rank) .. '/' .. eng.totalRacers .. '   LAP ' .. min(eng.lap, eng.totalLaps) .. '/' .. eng.totalLaps, 240, 22, { 1, 0.96, 0.85 }, 0.88, 'center')
  end

  -- Top-right panel: SCORE, KO, COMBO
  g.setColor(0.05, 0.06, 0.14, 0.76)
  g.rectangle('fill', 340, 6, 132, 34)
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.8)
  g.rectangle('line', 340.5, 6.5, 131, 33)
  M.text('SCORE', 346, 9, { 0.75, 0.86, 1.0 }, 0.8)
  M.text(tostring(eng.score), 466, 9, { 1.0, 0.94, 0.42 }, 0.95, 'right')
  M.text('KO ' .. eng.kills, 346, 22, { 1.0, 0.42, 0.52 }, 0.85)
  if eng.combo > 1 then
    M.text('X' .. eng.combo .. ' STREAK', 466, 22, { 0.45, 0.98, 1.0 }, 0.85, 'right')
  else
    local m = floor(eng.raceTime / 60)
    local s = floor(eng.raceTime % 60)
    M.text(string.format('%02d:%02d', m, s), 466, 22, { 0.82, 0.88, 0.96 }, 0.85, 'right')
  end

  -- Upcoming Sharp Curve / Jump Warning Indicator
  if abs(eng.upcomingTurn) > 2.4 then
    local blink = floor(t * 12) % 2 == 0
    if blink then
      local label = eng.upcomingTurn > 0 and 'SHARP RIGHT >>>' or '<<< SHARP LEFT'
      M.text(label, 240, 44, { 1.0, 0.86, 0.22 }, 1.1, 'center')
    end
  elseif eng.upcomingJump then
    M.text('^^^ HYPER JUMP ^^^', 240, 44, { 0.42, 0.98, 1.0 }, 1.0, 'center')
  end

  -- Bottom-left: LIVE AI BOT PACK RADAR
  local rx, ry, rw, rh = 10, 174, 42, 74
  g.setColor(0.05, 0.06, 0.14, 0.74)
  g.rectangle('fill', rx, ry, rw, rh)
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.65)
  g.rectangle('line', rx + 0.5, ry + 0.5, rw - 1, rh - 1)
  g.setColor(1, 1, 1, 0.15)
  g.line(rx + rw * 0.5, ry + 2, rx + rw * 0.5, ry + rh - 2)
  M.text('BOTS', rx + rw * 0.5, ry + 2, { 0.72, 0.84, 1.0 }, 0.65, 'center')

  local pRadarY = ry + rh - 14
  local pRadarX = rx + rw * 0.5 + clamp(p.x, -1, 1) * (rw * 0.36)
  for _, e in ipairs(eng.enemies) do
    if e.alive then
      local dz = eng:wrapDeltaZ(e.z, p.z)
      if dz > -2200 and dz < 14000 then
        local by = pRadarY - (dz / 14000) * (rh - 22)
        if by > ry + 9 and by < ry + rh - 3 then
          local bx = rx + rw * 0.5 + clamp(e.x, -1, 1) * (rw * 0.36)
          g.setColor(e.kind == 'ace' and { 1.0, 0.86, 0.2 } or e.colorA)
          g.rectangle('fill', floor(bx - 1.5), floor(by - 1.5), 3, 3)
        end
      end
    end
  end
  -- Player chevron on radar
  g.setColor(0.38, 0.98, 1.0, 1)
  g.polygon('fill', pRadarX, pRadarY - 4, pRadarX - 3, pRadarY + 2, pRadarX + 3, pRadarY + 2)

  -- Bottom-right: DIGITAL + BAR SPEEDOMETER
  local sx, sy = 368, 214
  g.setColor(0.05, 0.06, 0.14, 0.78)
  g.rectangle('fill', sx, sy, 104, 34)
  g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.8)
  g.rectangle('line', sx + 0.5, sy + 0.5, 103, 33)

  local kmh = eng:speedKmh()
  local speedPct = clamp(p.speed / (eng.craft.topSpeed + eng.craft.boostBonus), 0, 1)
  local spdCol = (p.boostTimer > 0 or p.padBoost > 0) and { 0.42, 0.98, 1.0 } or { 1.0, 0.96, 0.82 }
  M.text(string.format('%04d', kmh), sx + 68, sy + 4, spdCol, 1.6, 'right')
  M.text('KM/H', sx + 72, sy + 9, { 0.72, 0.82, 0.96 }, 0.8)

  g.setColor(0.14, 0.16, 0.28, 1)
  g.rectangle('fill', sx + 6, sy + 23, 92, 6)
  for segI = 0, 14 do
    local frac = segI / 15
    if frac < speedPct then
      if frac > 0.75 then g.setColor(0.38, 0.98, 1.0, 1)
      elseif frac > 0.45 then g.setColor(1.0, 0.86, 0.25, 1)
      else g.setColor(0.32, 0.95, 0.52, 1) end
      g.rectangle('fill', sx + 6 + segI * 6, sy + 23, 5, 6)
    end
  end

  -- Countdown 3-2-1 overlay
  if eng.countdown > 0 then
    local stage = (eng.countdown > 1.7) and '3' or ((eng.countdown > 0.85) and '2' or '1')
    M.text(stage, 240, 88, { 1.0, 0.90, 0.25 }, 4.0, 'center')
    M.text(eng.map.name .. '  -  ' .. eng.map.world, 240, 128, pal.accent, 1.0, 'center')
  elseif eng.bannerTimer > 0 and eng.bannerText then
    local a = min(1, eng.bannerTimer * 1.5)
    g.setColor(0.05, 0.06, 0.15, 0.74 * a)
    g.rectangle('fill', 96, 62, 288, 36)
    g.setColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.9 * a)
    g.rectangle('line', 96.5, 62.5, 287, 35)
    M.text(eng.bannerText, 240, 68, { 1.0, 0.95, 0.42, a }, 1.3, 'center')
    if eng.bannerSub then
      M.text(eng.bannerSub, 240, 84, { 0.85, 0.95, 1.0, a }, 0.9, 'center')
    end
  end

  -- Compact bottom control bar
  g.setColor(0.04, 0.05, 0.12, 0.78)
  g.rectangle('fill', 0, VH - 14, VW, 14)
  local hint = isGamepad
    and 'A FIRE  B BOOST  X/L1 DRIFT  Y SALVO  START PAUSE'
    or 'Z FIRE  X BOOST  C DRIFT  S SALVO  DOWN BRAKE  P PAUSE'
  M.text(hint, 240, VH - 10, { 0.84, 0.92, 1.0 }, 1, 'center')
end

return M
