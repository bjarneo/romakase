-- 10 distinct F-Zero worlds with handcrafted circuits and procedural endless sectors.
local M = {}

M.SEG_LEN = 200
M.ROAD_W = 2000
M.RUMBLE_LEN = 5
-- Each section entry is multiplied by STRETCH, so a turn lasts about two seconds at cruise speed.
M.STRETCH = 2
-- Hills stay low enough that a crest does not hide the road beyond it.
M.HILL_SCALE = 0.3
-- Screen bend for one unit of curve. The physics uses the unscaled curve.
M.CURVE_SCALE = 0.34
M.SHARP_CURVE = 2.6

local function rgb(hex)
  local n = tonumber(hex, 16)
  return {
    math.floor(n / 65536) / 255,
    math.floor(n / 256) % 256 / 255,
    (n % 256) / 255,
  }
end

local function easeIn(a, b, p)
  return a + (b - a) * (p * p)
end

local function easeOut(a, b, p)
  return a + (b - a) * (1 - (1 - p) * (1 - p))
end

local function easeInOut(a, b, p)
  return a + (b - a) * ((-math.cos(p * math.pi) / 2) + 0.5)
end

-- All 10 unique worlds / circuits
M.maps = {
  {
    id = 1,
    name = 'MUTE METRO',
    world = 'NEO-TOKYO LOOP',
    desc = 'NEON SKYLINE HIGHWAY WITH FAST SWEEPERS AND BOOST CHAINS.',
    difficulty = 1,
    gripMul = 1.0,
    gravityMul = 1.0,
    rivalSpeed = 0.78,
    rivalAggro = 0.35,
    weather = 'rain',
    bgStyle = 'city',
    propStyle = 'pylon',
    laps = 3,
    palette = {
      skyTop = rgb('0c0f2b'),
      skyMid = rgb('1b2259'),
      skyHorizon = rgb('6e2c8a'),
      sun = rgb('ff5e9c'),
      sunGlow = rgb('ff99c8'),
      bgFar = rgb('13173d'),
      bgNear = rgb('1f265c'),
      bgLit = rgb('5df7ff'),
      groundA = rgb('12142b'),
      groundB = rgb('191d3b'),
      roadA = rgb('272c47'),
      roadB = rgb('2d3352'),
      rumbleA = rgb('4deeff'),
      rumbleB = rgb('ff3d8b'),
      lane = rgb('7df9ff'),
      rail = rgb('ff4da6'),
      accent = rgb('4deeff'),
    },
    music = {
      key = 40,
      tempo = 0.135,
      bass = { 0, 0, 12, 0, 3, 3, 15, 3, 5, 5, 17, 5, 7, 7, 10, 7 },
      lead = { 12, -1, 15, 19, 17, -1, 15, 12, 19, -1, 22, 19, 17, 15, 14, -1 },
    },
    -- Handcrafted section blueprint: {enter, hold, leave, curve, hill, feature}
    sections = {
      { 10, 32, 10, 0, 0, 'start' },
      { 14, 34, 14, 2.2, 22, 'boost_l' },
      { 12, 22, 12, -1.8, -14, 'recharge' },
      { 10, 26, 10, 0, 34, 'jump' },
      { 14, 38, 14, -3.0, -24, 'boost_r' },
      { 12, 24, 12, 2.6, 18, 'arch' },
      { 10, 26, 10, -2.2, -22, 'boost_c' },
      { 12, 30, 12, 1.5, -14, 'finish' },
    },
  },
  {
    id = 2,
    name = 'SUNBURST CANYON',
    world = 'RED MESA SPEEDWAY',
    desc = 'SUNSET CANYON CRESTS, HIGH AIR JUMPS AND WIDE DRIFT BOWLS.',
    difficulty = 2,
    gripMul = 0.96,
    gravityMul = 0.94,
    rivalSpeed = 0.82,
    rivalAggro = 0.42,
    weather = 'sand',
    bgStyle = 'mesa',
    propStyle = 'canyon',
    laps = 3,
    palette = {
      skyTop = rgb('2c113d'),
      skyMid = rgb('9e2e49'),
      skyHorizon = rgb('ff9b42'),
      sun = rgb('fff08a'),
      sunGlow = rgb('ff7c3b'),
      bgFar = rgb('611d38'),
      bgNear = rgb('8f302e'),
      bgLit = rgb('ffba5a'),
      groundA = rgb('692922'),
      groundB = rgb('7d3527'),
      roadA = rgb('3b2c33'),
      roadB = rgb('47353d'),
      rumbleA = rgb('ffbd42'),
      rumbleB = rgb('f24949'),
      lane = rgb('ffe07d'),
      rail = rgb('ff8b3d'),
      accent = rgb('ffba42'),
    },
    music = {
      key = 43,
      tempo = 0.130,
      bass = { 0, 0, 7, 0, 10, 10, 7, 5, 3, 3, 7, 3, 5, 5, 10, 7 },
      lead = { 12, 14, 15, -1, 19, 17, 15, 14, 12, -1, 19, 22, 24, 22, 19, -1 },
    },
    sections = {
      { 10, 28, 10, 0, 0, 'start' },
      { 12, 28, 12, -2.5, 42, 'jump' },
      { 14, 34, 14, 3.6, -28, 'boost_l' },
      { 10, 22, 10, 0, 36, 'jump' },
      { 14, 36, 14, -3.4, -32, 'recharge' },
      { 12, 26, 12, 2.8, 22, 'boost_r' },
      { 12, 28, 12, -2.2, -30, 'arch' },
      { 10, 26, 10, 1.4, -10, 'finish' },
    },
  },
  {
    id = 3,
    name = 'CRYO GLACIER',
    world = 'SUB-ZERO ICE CHUTE',
    desc = 'SLICK GLACIAL ICE, AURORA SKIES AND LONG DOWNHILL DROPS.',
    difficulty = 2,
    gripMul = 0.72,
    gravityMul = 1.0,
    rivalSpeed = 0.84,
    rivalAggro = 0.48,
    weather = 'snow',
    bgStyle = 'glacier',
    propStyle = 'crystal',
    laps = 3,
    palette = {
      skyTop = rgb('081c36'),
      skyMid = rgb('11486b'),
      skyHorizon = rgb('6be8e0'),
      sun = rgb('e8ffff'),
      sunGlow = rgb('7df9ff'),
      bgFar = rgb('133b5c'),
      bgNear = rgb('266b8c'),
      bgLit = rgb('a6fff9'),
      groundA = rgb('8ccbe3'),
      groundB = rgb('a5ddf0'),
      roadA = rgb('2b5478'),
      roadB = rgb('34658f'),
      rumbleA = rgb('e6ffff'),
      rumbleB = rgb('3bc9ff'),
      lane = rgb('b8fcff'),
      rail = rgb('6ef5ff'),
      accent = rgb('7df9ff'),
    },
    music = {
      key = 45,
      tempo = 0.128,
      bass = { 0, 12, 0, 12, 8, 20, 8, 20, 5, 17, 5, 17, 7, 19, 10, 7 },
      lead = { 19, -1, 15, 12, 14, 15, 19, -1, 24, 22, 19, 15, 17, 15, 14, -1 },
    },
    sections = {
      { 10, 26, 10, 0, 0, 'start' },
      { 14, 34, 14, 3.2, -38, 'ice_boost' },
      { 12, 24, 12, -3.5, 24, 'recharge' },
      { 14, 32, 14, 3.8, -30, 'arch' },
      { 10, 24, 10, 0, 44, 'jump' },
      { 14, 30, 14, -3.2, -20, 'boost_c' },
      { 12, 26, 12, 2.4, 26, 'boost_l' },
      { 10, 26, 10, -1.6, -6, 'finish' },
    },
  },
  {
    id = 4,
    name = 'MAGMA CORE',
    world = 'VOLCANIC FOUNDRY',
    desc = 'MOLTEN LAVA FIELDS, STEEP CLIMBS AND AGGRESSIVE GUNSHIPS.',
    difficulty = 3,
    gripMul = 0.94,
    gravityMul = 1.05,
    rivalSpeed = 0.87,
    rivalAggro = 0.60,
    weather = 'embers',
    bgStyle = 'volcano',
    propStyle = 'lava',
    laps = 3,
    palette = {
      skyTop = rgb('1f060c'),
      skyMid = rgb('59101a'),
      skyHorizon = rgb('e34a1e'),
      sun = rgb('ffcf4d'),
      sunGlow = rgb('ff5724'),
      bgFar = rgb('380b14'),
      bgNear = rgb('5c1518'),
      bgLit = rgb('ff7b29'),
      groundA = rgb('8f1d14'),
      groundB = rgb('b82e18'),
      roadA = rgb('261f24'),
      roadB = rgb('30272e'),
      rumbleA = rgb('ffaa2b'),
      rumbleB = rgb('ff2e2e'),
      lane = rgb('ff6f33'),
      rail = rgb('ffaa2b'),
      accent = rgb('ff5e2b'),
    },
    music = {
      key = 38,
      tempo = 0.122,
      bass = { 0, 0, 1, 0, 0, 0, 3, 1, 5, 5, 6, 5, 7, 7, 10, 7 },
      lead = { 12, 13, 12, 10, 12, 15, 17, -1, 19, 18, 17, 15, 13, 12, 10, -1 },
    },
    sections = {
      { 10, 24, 10, 0, 0, 'start' },
      { 12, 28, 12, 3.8, 44, 'boost_r' },
      { 10, 22, 10, -4.2, -36, 'mines' },
      { 12, 28, 12, 3.4, 30, 'recharge' },
      { 10, 20, 10, 0, 36, 'jump' },
      { 14, 32, 14, -4.0, -42, 'boost_l' },
      { 12, 24, 12, 3.2, -18, 'arch' },
      { 10, 26, 10, -2.0, -14, 'finish' },
    },
  },
  {
    id = 5,
    name = 'EMERALD MATRIX',
    world = 'BIO-GRID SKYWAY',
    desc = 'RAPID S-CURVE SLALOMS ACROSS A LUMINOUS CYBER GRID.',
    difficulty = 3,
    gripMul = 1.06,
    gravityMul = 0.96,
    rivalSpeed = 0.89,
    rivalAggro = 0.58,
    weather = 'sparks',
    bgStyle = 'grid',
    propStyle = 'holo',
    laps = 3,
    palette = {
      skyTop = rgb('041c1a'),
      skyMid = rgb('0b3d38'),
      skyHorizon = rgb('24b887'),
      sun = rgb('b8ff66'),
      sunGlow = rgb('3bffa3'),
      bgFar = rgb('082b29'),
      bgNear = rgb('0f4a41'),
      bgLit = rgb('7dff88'),
      groundA = rgb('082623'),
      groundB = rgb('0e3832'),
      roadA = rgb('18292e'),
      roadB = rgb('1f353b'),
      rumbleA = rgb('7dff54'),
      rumbleB = rgb('1ee6c8'),
      lane = rgb('9eff6b'),
      rail = rgb('2effa8'),
      accent = rgb('6bff7a'),
    },
    music = {
      key = 42,
      tempo = 0.120,
      bass = { 0, 12, 7, 12, 3, 15, 7, 15, 5, 17, 10, 17, 7, 19, 10, 19 },
      lead = { 24, 19, 15, 19, 22, 17, 14, 17, 19, 15, 12, 15, 17, 19, 22, 24 },
    },
    sections = {
      { 10, 24, 10, 0, 0, 'start' },
      { 10, 22, 10, 4.2, 16, 'boost_l' },
      { 10, 22, 10, -4.4, -16, 'boost_r' },
      { 10, 22, 10, 4.4, 24, 'boost_c' },
      { 12, 26, 12, -3.6, -24, 'recharge' },
      { 10, 20, 10, 0, 40, 'jump' },
      { 12, 26, 12, 4.0, -26, 'arch' },
      { 10, 26, 10, -3.2, -14, 'finish' },
    },
  },
  {
    id = 6,
    name = 'STORM CITADEL',
    world = 'THUNDER SPIRE',
    desc = 'ELECTRIFIED HAIRPINS AND LIGHTNING SQUALLS ABOVE THE CLOUDS.',
    difficulty = 4,
    gripMul = 0.88,
    gravityMul = 1.0,
    rivalSpeed = 0.91,
    rivalAggro = 0.66,
    weather = 'rain',
    bgStyle = 'citadel',
    propStyle = 'tesla',
    laps = 3,
    palette = {
      skyTop = rgb('0c0b24'),
      skyMid = rgb('242059'),
      skyHorizon = rgb('5a52a8'),
      sun = rgb('fff078'),
      sunGlow = rgb('9c94ff'),
      bgFar = rgb('17153d'),
      bgNear = rgb('2b2763'),
      bgLit = rgb('ffe359'),
      groundA = rgb('181938'),
      groundB = rgb('22244d'),
      roadA = rgb('282b47'),
      roadB = rgb('323659'),
      rumbleA = rgb('ffe64d'),
      rumbleB = rgb('7d7aff'),
      lane = rgb('fff085'),
      rail = rgb('8f8cff'),
      accent = rgb('ffe14d'),
    },
    music = {
      key = 41,
      tempo = 0.118,
      bass = { 0, 0, 0, 12, 7, 7, 10, 7, 5, 5, 5, 17, 8, 8, 7, 3 },
      lead = { 19, 17, 15, 19, 24, -1, 22, 19, 17, 15, 14, 17, 19, 22, 24, -1 },
    },
    sections = {
      { 10, 22, 10, 0, 0, 'start' },
      { 12, 28, 12, -4.8, 30, 'boost_l' },
      { 12, 26, 12, 4.8, -36, 'recharge' },
      { 10, 22, 10, 0, 42, 'jump' },
      { 12, 30, 12, -4.6, -24, 'mines' },
      { 10, 24, 10, 4.4, 28, 'boost_r' },
      { 12, 26, 12, -3.8, -26, 'arch' },
      { 10, 26, 10, 2.5, -14, 'finish' },
    },
  },
  {
    id = 7,
    name = 'SAND VIPER',
    world = 'DUNE MIRAGE CIRCUIT',
    desc = 'BLAZING PYRAMID DUNES, BLIND CREST JUMPS AND BOOST RUNWAYS.',
    difficulty = 4,
    gripMul = 0.90,
    gravityMul = 0.92,
    rivalSpeed = 0.93,
    rivalAggro = 0.68,
    weather = 'sand',
    bgStyle = 'pyramid',
    propStyle = 'obelisk',
    laps = 3,
    palette = {
      skyTop = rgb('14335c'),
      skyMid = rgb('2c829e'),
      skyHorizon = rgb('ffe08a'),
      sun = rgb('fffbe0'),
      sunGlow = rgb('ffd257'),
      bgFar = rgb('b87932'),
      bgNear = rgb('d99b43'),
      bgLit = rgb('52f7eb'),
      groundA = rgb('c78e3c'),
      groundB = rgb('db9f48'),
      roadA = rgb('473930'),
      roadB = rgb('544439'),
      rumbleA = rgb('3ef2e0'),
      rumbleB = rgb('ff9f29'),
      lane = rgb('5ef7e8'),
      rail = rgb('ffd54d'),
      accent = rgb('3ef2e0'),
    },
    music = {
      key = 44,
      tempo = 0.116,
      bass = { 0, 0, 12, 1, 4, 4, 16, 4, 5, 5, 17, 5, 7, 7, 13, 7 },
      lead = { 12, 13, 16, 17, 19, -1, 17, 16, 13, 12, 16, 19, 24, 20, 19, -1 },
    },
    sections = {
      { 10, 22, 10, 0, 0, 'start' },
      { 10, 24, 10, 2.8, 52, 'jump' },
      { 12, 28, 12, -4.6, -44, 'boost_c' },
      { 10, 22, 10, 3.8, 48, 'jump' },
      { 12, 30, 12, -4.2, -38, 'recharge' },
      { 12, 26, 12, 4.8, 22, 'boost_l' },
      { 10, 24, 10, -3.6, -28, 'arch' },
      { 10, 24, 10, 2.2, -12, 'finish' },
    },
  },
  {
    id = 8,
    name = 'VENOM MARSH',
    world = 'TOXIC REFINERY',
    desc = 'ACID CANALS, MINEFIELDS AND HEAVY BRUISER PACKS.',
    difficulty = 4,
    gripMul = 0.86,
    gravityMul = 1.0,
    rivalSpeed = 0.95,
    rivalAggro = 0.76,
    weather = 'spores',
    bgStyle = 'refinery',
    propStyle = 'pipe',
    laps = 3,
    palette = {
      skyTop = rgb('160a26'),
      skyMid = rgb('381859'),
      skyHorizon = rgb('7ac736'),
      sun = rgb('d6ff59'),
      sunGlow = rgb('7eff47'),
      bgFar = rgb('241038'),
      bgNear = rgb('37194f'),
      bgLit = rgb('a6ff3d'),
      groundA = rgb('314f1c'),
      groundB = rgb('3f6623'),
      roadA = rgb('282433'),
      roadB = rgb('322d40'),
      rumbleA = rgb('b4ff33'),
      rumbleB = rgb('c742ff'),
      lane = rgb('c8ff4d'),
      rail = rgb('d454ff'),
      accent = rgb('b4ff33'),
    },
    music = {
      key = 39,
      tempo = 0.114,
      bass = { 0, 3, 6, 3, 0, 3, 7, 6, 5, 8, 11, 8, 7, 10, 6, 3 },
      lead = { 12, -1, 15, 18, 19, 18, 15, 12, 22, -1, 19, 18, 15, 14, 12, -1 },
    },
    sections = {
      { 10, 20, 10, 0, 0, 'start' },
      { 10, 24, 10, -5.0, 20, 'mines' },
      { 10, 24, 10, 5.2, -26, 'boost_r' },
      { 12, 26, 12, -4.6, 32, 'recharge' },
      { 10, 22, 10, 4.8, -32, 'mines' },
      { 10, 20, 10, 0, 38, 'jump' },
      { 12, 28, 12, -4.8, -22, 'boost_l' },
      { 10, 24, 10, 3.6, -10, 'finish' },
    },
  },
  {
    id = 9,
    name = 'ORBITAL RING',
    world = 'STRATOSPHERE HALO',
    desc = 'LOW-GRAVITY ORBITAL TRACK WITH MASSIVE JUMPS AND HYPER STRAIGHTS.',
    difficulty = 5,
    gripMul = 0.96,
    gravityMul = 0.72,
    rivalSpeed = 0.98,
    rivalAggro = 0.80,
    weather = 'stars',
    bgStyle = 'space',
    propStyle = 'ring',
    laps = 3,
    palette = {
      skyTop = rgb('040514'),
      skyMid = rgb('0b1033'),
      skyHorizon = rgb('26408c'),
      sun = rgb('8ad4ff'),
      sunGlow = rgb('548dff'),
      bgFar = rgb('0a102e'),
      bgNear = rgb('19295e'),
      bgLit = rgb('8ae8ff'),
      groundA = rgb('070a1f'),
      groundB = rgb('0c1130'),
      roadA = rgb('222e4f'),
      roadB = rgb('2b3a63'),
      rumbleA = rgb('70f3ff'),
      rumbleB = rgb('ffffff'),
      lane = rgb('a6f7ff'),
      rail = rgb('61a8ff'),
      accent = rgb('70f3ff'),
    },
    music = {
      key = 47,
      tempo = 0.110,
      bass = { 0, 12, 0, 12, 5, 17, 5, 17, 7, 19, 7, 19, 10, 22, 12, 19 },
      lead = { 24, 22, 19, 24, 26, 24, 22, 19, 29, 26, 24, 22, 19, 22, 24, -1 },
    },
    sections = {
      { 10, 22, 10, 0, 0, 'start' },
      { 10, 26, 10, 0, 58, 'jump' },
      { 12, 30, 12, 5.2, -46, 'boost_c' },
      { 10, 24, 10, -5.0, 50, 'jump' },
      { 12, 28, 12, 4.6, -42, 'recharge' },
      { 10, 24, 10, -5.4, 34, 'boost_r' },
      { 12, 26, 12, 4.2, -38, 'arch' },
      { 10, 24, 10, -2.4, -16, 'finish' },
    },
  },
  {
    id = 10,
    name = 'ZERO OMEGA',
    world = 'SINGULARITY FINAL',
    desc = 'PRISMATIC VOID GAUNTLET WITH RELENTLESS DROPS AND ACE RIVALS.',
    difficulty = 5,
    gripMul = 0.92,
    gravityMul = 0.88,
    rivalSpeed = 1.03,
    rivalAggro = 0.90,
    weather = 'void',
    bgStyle = 'vortex',
    propStyle = 'omega',
    laps = 3,
    palette = {
      skyTop = rgb('0f041c'),
      skyMid = rgb('470c4f'),
      skyHorizon = rgb('ff2e7a'),
      sun = rgb('ffffff'),
      sunGlow = rgb('4df7ff'),
      bgFar = rgb('260836'),
      bgNear = rgb('4a105c'),
      bgLit = rgb('ff57b9'),
      groundA = rgb('1b0829'),
      groundB = rgb('2a0d3d'),
      roadA = rgb('241a36'),
      roadB = rgb('2f2247'),
      rumbleA = rgb('ff3b8d'),
      rumbleB = rgb('4df7ff'),
      lane = rgb('ffe066'),
      rail = rgb('ff3b8d'),
      accent = rgb('ff47a3'),
    },
    music = {
      key = 45,
      tempo = 0.105,
      bass = { 0, 12, 0, 15, 7, 19, 10, 19, 3, 15, 5, 17, 7, 19, 10, 22 },
      lead = { 24, 19, 22, 24, 27, 24, 22, 19, 26, 22, 24, 26, 29, 27, 26, 24 },
    },
    sections = {
      { 10, 20, 10, 0, 0, 'start' },
      { 10, 24, 10, 5.6, 48, 'boost_l' },
      { 10, 24, 10, -5.8, -52, 'mines' },
      { 10, 20, 10, 0, 56, 'jump' },
      { 10, 26, 10, 5.5, -44, 'recharge' },
      { 10, 24, 10, -5.6, 42, 'boost_r' },
      { 10, 24, 10, 5.2, -38, 'arch' },
      { 10, 24, 10, -3.6, -12, 'finish' },
    },
  },
}

function M.get(id)
  local idx = ((id - 1) % #M.maps) + 1
  return M.maps[idx]
end

local function makeSegment(index, mapId, curve, y1, y2, props, pads, isWarp, isFinish)
  local colorIdx = math.floor(index / M.RUMBLE_LEN) % 2
  return {
    index = index,
    mapId = mapId,
    z1 = (index - 1) * M.SEG_LEN,
    z2 = index * M.SEG_LEN,
    y1 = y1,
    y2 = y2,
    curve = curve,
    colorIdx = colorIdx,
    props = props or {},
    pads = pads or {},
    isWarp = isWarp or false,
    isFinish = isFinish or false,
  }
end

local function decorateSegment(seg, n, map, feature)
  -- Trackside scenery rhythm
  local style = map.propStyle
  if n % 36 == 0 then
    seg.props[#seg.props + 1] = { side = 0, kind = 'arch', style = style }
  elseif math.abs(seg.curve) >= M.SHARP_CURVE and n % 5 == 0 then
    -- Arrow boards on the outside of a sharp turn show its direction from far away
    local dir = seg.curve > 0 and 1 or -1
    seg.props[#seg.props + 1] = { side = -dir * 1.34, kind = 'chevron', dir = dir }
  elseif n % 6 == 0 then
    -- Leave the outside of a sharp turn free for the arrow boards
    if seg.curve < M.SHARP_CURVE then seg.props[#seg.props + 1] = { side = -1.28, kind = style } end
    if seg.curve > -M.SHARP_CURVE then seg.props[#seg.props + 1] = { side = 1.28, kind = style } end
  elseif n % 12 == 3 then
    local side = (n % 24 == 3) and -1.85 or 1.85
    seg.props[#seg.props + 1] = { side = side, kind = 'beacon', style = style }
  end

  -- Pads use the unstretched section index, so each pad covers STRETCH segments
  local localIdx = math.floor(n / M.STRETCH)

  -- On-road features
  if feature == 'boost_l' and localIdx % 12 == 4 then
    seg.pads[#seg.pads + 1] = { x = -0.45, w = 0.28, kind = 'boost' }
  elseif feature == 'boost_r' and localIdx % 12 == 4 then
    seg.pads[#seg.pads + 1] = { x = 0.45, w = 0.28, kind = 'boost' }
  elseif feature == 'boost_c' and localIdx % 11 == 4 then
    seg.pads[#seg.pads + 1] = { x = ((localIdx % 22 == 4) and -0.25 or 0.25), w = 0.28, kind = 'boost' }
  elseif feature == 'ice_boost' and localIdx % 14 == 5 then
    seg.pads[#seg.pads + 1] = { x = 0, w = 0.30, kind = 'boost' }
  elseif feature == 'recharge' and localIdx >= 6 and localIdx <= 28 then
    seg.pads[#seg.pads + 1] = { x = -0.76, w = 0.22, kind = 'recharge' }
    seg.pads[#seg.pads + 1] = { x = 0.76, w = 0.22, kind = 'recharge' }
  elseif feature == 'jump' and localIdx >= 14 and localIdx <= 19 then
    seg.pads[#seg.pads + 1] = { x = 0, w = 0.56, kind = 'jump' }
  elseif feature == 'arch' and n % 36 == 18 then
    seg.props[#seg.props + 1] = { side = 0, kind = 'arch', style = style }
  elseif feature == 'mines' and localIdx % 15 == 7 and n % M.STRETCH == 0 then
    local mx = ((localIdx % 30 == 7) and -0.36 or 0.36)
    seg.pads[#seg.pads + 1] = { x = mx, w = 0.16, kind = 'mine', alive = true }
  end
end

local function appendRoad(segments, mapId, enter, hold, leave, curve, hillDelta, feature, segOffset)
  local map = M.get(mapId)
  enter, hold, leave = enter * M.STRETCH, hold * M.STRETCH, leave * M.STRETCH
  local total = enter + hold + leave
  local startY = #segments > 0 and segments[#segments].y2 or 0
  local endY = startY + hillDelta * M.SEG_LEN * M.HILL_SCALE
  local y = startY
  local baseOff = segOffset or 0

  for n = 0, total - 1 do
    local c = 0
    if n < enter then
      c = easeIn(0, curve, n / math.max(1, enter))
    elseif n < enter + hold then
      c = curve
    else
      c = easeOut(curve, 0, (n - enter - hold) / math.max(1, leave))
    end
    local nextY = easeInOut(startY, endY, (n + 1) / total)
    local localIdx = #segments + 1
    local absIdx = baseOff + localIdx
    local seg = makeSegment(absIdx, mapId, c, y, nextY)
    decorateSegment(seg, n, map, feature)
    segments[localIdx] = seg
    y = nextY
  end
end

-- Build a closed circuit for Single Race / Grand Prix (smoothly returns y to 0)
function M.buildCircuit(mapId)
  local map = M.get(mapId)
  local segments = {}
  local sumHill = 0
  for i = 1, #map.sections - 1 do
    sumHill = sumHill + map.sections[i][5]
  end

  for i, sec in ipairs(map.sections) do
    local hill = sec[5]
    if i == #map.sections then
      -- Force exact loop closure in elevation
      hill = -sumHill
    end
    appendRoad(segments, mapId, sec[1], sec[2], sec[3], sec[4], hill, sec[6])
  end

  -- Mark start/finish line gantry and checkered strip
  if segments[1] then
    segments[1].isFinish = true
    segments[2].isFinish = true
    segments[1].props[#segments[1].props + 1] = { side = 0, kind = 'gantry', style = map.propStyle }
  end

  return segments
end

-- Procedural sector generator for Endless Highway (appends about 770 segments ending in a WARP GATE)
function M.appendEndlessSector(segments, mapId, sectorNum, rng, segOffset)
  local map = M.get(mapId)
  local rand = rng or math.random
  local scale = 1.0 + math.min(0.65, (sectorNum - 1) * 0.08)

  -- Lead-in straight with recharge strips at the start of each new sector
  appendRoad(segments, mapId, 8, 22, 8, 0, 0, sectorNum == 1 and 'boost_c' or 'recharge', segOffset)

  -- 6 curated high-speed chunks tuned to this world's character
  local features = { 'boost_l', 'boost_r', 'boost_c', 'jump', 'recharge', 'arch', 'mines' }
  local baseCurve = 2.0 + map.difficulty * 0.65
  local sign = (rand() < 0.5) and 1 or -1

  for chunk = 1, 6 do
    local enter = 10 + math.floor(rand() * 5)
    local hold = 20 + math.floor(rand() * 14)
    local leave = 10 + math.floor(rand() * 5)
    local curve = 0
    local hill = 0
    local feat = features[1 + math.floor(rand() * #features)]

    if chunk == 4 then
      -- Guaranteed recharge strip midway through every sector
      feat = 'recharge'
      curve = sign * (baseCurve * 0.65)
      hill = (rand() - 0.5) * 28
    elseif feat == 'jump' then
      curve = sign * (baseCurve * 0.35)
      hill = 36 + math.floor(rand() * 20)
    else
      curve = sign * (baseCurve * (0.6 + rand() * 0.55)) * math.min(1.25, scale)
      hill = (rand() - 0.5) * (42 + map.difficulty * 6)
    end
    sign = -sign
    appendRoad(segments, mapId, enter, hold, leave, curve, hill, feat, segOffset)
  end

  -- Final warp approach straightaway with boost pads + towering WARP GATE
  appendRoad(segments, mapId, 8, 24, 8, 0, 0, 'boost_c', segOffset)
  local warpIdx = #segments - 6
  if segments[warpIdx] then
    segments[warpIdx].isWarp = true
    segments[warpIdx].warpSector = sectorNum
    segments[warpIdx].nextMapId = (mapId % #M.maps) + 1
    segments[warpIdx].props[#segments[warpIdx].props + 1] = { side = 0, kind = 'warp', style = map.propStyle }
  end
  return warpIdx
end

return M
