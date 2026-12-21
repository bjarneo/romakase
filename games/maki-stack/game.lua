-- title:  Maki Stack
-- author: Romakase
-- desc:   Crisp falling-block arcade puzzle game
-- script: lua

local COLS, ROWS = 10, 20
local CELL = 6
local BX, BY = 90, 8

local SHAPES = {
 {col = 11, cells = {{0,1},{1,1},{2,1},{3,1}}, sz = 4}, -- I
 {col = 4,  cells = {{0,0},{1,0},{0,1},{1,1}}, sz = 2}, -- O
 {col = 1,  cells = {{1,0},{0,1},{1,1},{2,1}}, sz = 3}, -- T
 {col = 5,  cells = {{1,0},{2,0},{0,1},{1,1}}, sz = 3}, -- S
 {col = 2,  cells = {{0,0},{1,0},{1,1},{2,1}}, sz = 3}, -- Z
 {col = 10, cells = {{0,0},{0,1},{1,1},{2,1}}, sz = 3}, -- J
 {col = 3,  cells = {{2,0},{0,1},{1,1},{2,1}}, sz = 3}, -- L
}

local state = "title"
local t = 0
-- include arcade.lua
local board = {}
local bag = {}
local cur = nil
local next_id = 1
local hold_id = nil
local can_hold = true
local score = 0
local best = pmem(0)
local lines = 0
local level = 1
local drop_t = 0
local clear_rows = {}
local clear_t = 0
local streak,toast,bonus=0,0,0
local orders={3,5,7,10}

local function mk_sfx(id, wave_id, vols, pitches, speed, oct, note)
 local base = 0x100E4 + id * 66
 for i = 0, 65 do poke(base + i, 0) end
 for i = 1, math.min(#vols, 30) do
  local v = math.max(0, math.min(15, vols[i]))
  local p = pitches and pitches[i] or 0
  if p < 0 then p = p + 16 end
  poke(base + (i - 1) * 2, ((wave_id & 15) << 4) | (15 - v))
  poke(base + (i - 1) * 2 + 1, ((p & 15) << 4))
 end
 poke(base + 60, (oct & 7) | (((speed + 8) & 7) << 4))
 poke(base + 61, note & 15)
end

-- 0: move, 1: rotate, 2: lock, 3: clear, 4: over
mk_sfx(0, 0, {7, 4, 1}, {0, 0, 0}, -3, 5, 0)
mk_sfx(1, 1, {9, 6, 3}, {0, 3, 5}, -3, 5, 2)
mk_sfx(2, 3, {10, 6, 2}, {-2, -4, -6}, -2, 3, 0)
mk_sfx(3, 1, {12, 12, 10, 10, 8, 6, 4, 2}, {0, 2, 4, 7, 7, 5, 7, 7}, -1, 5, 0)
mk_sfx(4, 2, {12, 10, 8, 6, 4, 2}, {0, -2, -4, -5, -6, -7}, 1, 3, 0)

local function refill_bag()
 local b = {1, 2, 3, 4, 5, 6, 7}
 for i = 7, 2, -1 do
  local j = math.random(1, i)
  b[i], b[j] = b[j], b[i]
 end
 for i = 1, 7 do bag[#bag + 1] = b[i] end
end

local function pop_bag()
 if #bag < 3 then refill_bag() end
 return table.remove(bag, 1)
end

local function rot_cells(cells, sz, dir)
 local out = {}
 for i, c in ipairs(cells) do
  if dir == 1 then
   out[i] = {sz - 1 - c[2], c[1]}
  else
   out[i] = {c[2], sz - 1 - c[1]}
  end
 end
 return out
end

local function fits(cells, px, py)
 for _, c in ipairs(cells) do
  local x, y = px + c[1], py + c[2]
  if x < 1 or x > COLS or y > ROWS then return false end
  if y >= 1 and board[y][x] ~= 0 then return false end
 end
 return true
end

local function spawn_piece(id)
 local s = SHAPES[id]
 local cells = {}
 for i, c in ipairs(s.cells) do cells[i] = {c[1], c[2]} end
 cur = {
  id = id, col = s.col, sz = s.sz, cells = cells,
  x = math.floor((COLS - s.sz) / 2) + 1, y = 0
 }
 if not fits(cur.cells, cur.x, cur.y) then
  state = "over"
  sfx(4, "C-3", 28, 2)
 end
end

local function reset_game()
 streak,toast,bonus=0,0,0
 board = {}
 for r = 1, ROWS do
  board[r] = {}
  for c = 1, COLS do board[r][c] = 0 end
 end
 bag = {}
 refill_bag()
 score = 0
 lines = 0
 level = act
 if story then
  -- The kitchen starts with plates left by the previous shift.
  for i=1,({0,2,4,6})[act] do
   local gap=2+((i-1)//2*3+act)%7
   for x=1,COLS do
    if x~=gap and x~=gap+1 then board[ROWS-i+1][x]=SHAPES[1+(i+x)%7].col end
   end
  end
 end
 hold_id = nil
 can_hold = true
 clear_rows = {}
 clear_t = 0
 drop_t = 0
 next_id = pop_bag()
 spawn_piece(pop_bag())
 state = "play"
end

local function try_rotate(dir)
 local nc = rot_cells(cur.cells, cur.sz, dir)
 for _, kick in ipairs({0, -1, 1, -2, 2}) do
  if fits(nc, cur.x + kick, cur.y) then
   cur.cells = nc
   cur.x = cur.x + kick
   sfx(1, "E-5", 6, 0, 8)
   return
  end
 end
end

local function lock_piece()
 for _,c in ipairs(cur.cells) do
  if cur.y+c[2]<1 then state='over';sfx(4,'C-3',28,2);return end
 end
 for _, c in ipairs(cur.cells) do
  local x, y = cur.x + c[1], cur.y + c[2]
  if y >= 1 and y <= ROWS then
   board[y][x] = cur.col
  end
 end
 sfx(2, "C-3", 8, 1, 9)

 clear_rows = {}
 for r = 1, ROWS do
  local full = true
  for c = 1, COLS do
   if board[r][c] == 0 then full = false break end
  end
  if full then clear_rows[#clear_rows + 1] = r end
 end

 if #clear_rows > 0 then
  clear_t = 14
  sfx(3, "C-5", 20, 2, 11)
 else
  streak=0
  can_hold = true
  local id = next_id
  next_id = pop_bag()
  spawn_piece(id)
 end
end

local function finish_clear()
 local n = #clear_rows
 local pts = ({100, 300, 500, 800})[n] or (n * 200)
 streak=streak+1
 bonus=(pts+(streak-1)*75)*level
 toast=55
 score=score+bonus
 lines = lines + n
 level = act + lines // 10
 if score > best then
  best = score
  pmem(0, best)
 end
 for i = #clear_rows, 1, -1 do
  table.remove(board, clear_rows[i])
 end
 for _ = 1, n do
  local row = {}
  for c = 1, COLS do row[c] = 0 end
  table.insert(board, 1, row)
 end
 clear_rows = {}
 if story and lines>=orders[act] then complete();return end
 can_hold = true
 local id = next_id
 next_id = pop_bag()
 spawn_piece(id)
end

local function draw_cell(px, py, col, ghost)
 if ghost then
  rectb(px, py, CELL, CELL, col)
  return
 end
 rect(px,py,6,6,15)
 rect(px,py+1,5,4,12);rect(px+1,py,3,5,12)
 rect(px+1,py+1,3,3,col);pix(px+1,py+1,12)
 pix(px+4,py+4,13)
end

local function draw_mini(id, mx, my)
 if not id then return end
 local s = SHAPES[id]
 for _, c in ipairs(s.cells) do
  draw_cell(mx + c[1] * 5, my + c[2] * 5, s.col, false)
 end
end

local function update_play()
 toast=math.max(0,toast-1)
 if clear_t > 0 then
  clear_t = clear_t - 1
  if clear_t == 0 then finish_clear() end
  return
 end

 if btnp(2, 10, 3) and fits(cur.cells, cur.x - 1, cur.y) then
  cur.x = cur.x - 1
  sfx(0, "C-5", 4, 0, 5)
 elseif btnp(3, 10, 3) and fits(cur.cells, cur.x + 1, cur.y) then
  cur.x = cur.x + 1
  sfx(0, "C-5", 4, 0, 5)
 end

 if btnp(4) then try_rotate(1) end
 if btnp(5) then try_rotate(-1) end

 if btnp(6) and can_hold then
  can_hold = false
  local prev = hold_id
  hold_id = cur.id
  if prev then
   spawn_piece(prev)
  else
   local id = next_id
   next_id = pop_bag()
   spawn_piece(id)
  end
  sfx(1, "G-5", 8, 0, 8)
  return
 end

 -- Up: hard drop
 if btnp(0) then
  local dist = 0
  while fits(cur.cells, cur.x, cur.y + 1) do
   cur.y = cur.y + 1
   dist = dist + 1
  end
  score = score + dist * 2
  if score > best then best = score pmem(0, best) end
  lock_piece()
  return
 end

 local delay = math.max(5, 42 - (level - 1) * 4)
 if btn(1) then delay = math.min(delay, 3) end
 drop_t = drop_t + 1
 if drop_t >= delay then
  drop_t = 0
  if fits(cur.cells, cur.x, cur.y + 1) then
   cur.y = cur.y + 1
   if btn(1) then
    score = score + 1
    if score > best then best = score pmem(0, best) end
   end
  else
   lock_piece()
  end
 end
end

local function draw_play()
 background(story and act or (level-1)%4+1)
 for _,x in ipairs({15,157}) do
  card(x,7,56,45,3);card(x,57,56,29,4);card(x,90,56,24,5)
 end
 card(86,4,68,128,4)
 -- Board frame
 rect(BX - 1, BY - 1, COLS * CELL + 2, ROWS * CELL + 2, 15)
 rect(BX, BY, COLS * CELL, ROWS * CELL, 0)

 -- Subtle grid dots
 for r = 1, ROWS do
  for c = 1, COLS do
   pix(BX + (c - 1) * CELL + 2, BY + (r - 1) * CELL + 2, 15)
  end
 end

 local clearing = {}
 for _, r in ipairs(clear_rows) do clearing[r] = true end

 for r = 1, ROWS do
  for c = 1, COLS do
   local col = board[r][c]
   if col ~= 0 then
    if clearing[r] then
     col = ((clear_t // 2) % 2 == 0) and 12 or 4
    end
    draw_cell(BX + (c - 1) * CELL, BY + (r - 1) * CELL, col, false)
   end
  end
 end

 if state == "play" and clear_t == 0 and cur then
  -- Ghost piece
  local gy = cur.y
  while fits(cur.cells, cur.x, gy + 1) do gy = gy + 1 end
  for _, c in ipairs(cur.cells) do
   local y = gy + c[2]
   if y >= 1 then
    draw_cell(BX + (cur.x + c[1] - 1) * CELL, BY + (y - 1) * CELL, 14, true)
   end
  end
  -- Active piece
  for _, c in ipairs(cur.cells) do
   local y = cur.y + c[2]
   if y >= 1 then
    draw_cell(BX + (cur.x + c[1] - 1) * CELL, BY + (y - 1) * CELL, cur.col, false)
   end
  end
 end

 -- Left panel: HOLD & stats
 print("HOLD", 26, 12, 13)
 rectb(22, 22, 42, 26, 15)
 draw_mini(hold_id, 30, 29)

 print("LEVEL", 26, 62, 13)
 print(tostring(level), 26, 72, 11, false, 2)

 print(story and 'ORDER' or 'LINES', 26, 94, 13)
 print(lines..(story and '/'..orders[act] or ''),26,104,12)

 -- Right panel: NEXT & score
 print("NEXT", 168, 12, 13)
 rectb(164, 22, 42, 26, 15)
 draw_mini(next_id, 172, 29)

 print("SCORE", 166, 62, 13)
 print(tostring(score), 166, 72, 4)

 print("BEST", 166, 92, 13)
 print(tostring(best), 166, 102, 5)
 if toast>0 then
  card(157,116,56,14,4)
  center('+'..bonus,120,4,1,185)
 end
end

local game={name='MAKI STACK',subtitle='THE MIDNIGHT COUNTER',color=4,
 help='A/B ROTATE   UP DROP   X HOLD',tempo=12,key=25,
 chords={0,5,7,5},tune={4,7,12,-1,9,7,4,-1,2,4,7,9,7,-1,4,-1},
 acts={
  {'FIRST SHIFT','Grandma left me her sushi bar.','Fill 3 rows before the ferry docks.','My first customer paid in seashells.'},
  {'LOW TIDE','The ferry brought a whole crew.','Fill 5 rows. Use X to save a piece.','They left a lantern on the pier.'},
  {'FESTIVAL','A hundred lanterns lead to our door.','Fill 7 rows. Chain clears for tips.','One last order came from the hills.'},
  {'SNOW DAY','Grandma is stuck at the station.','Fill 10 rows for her last train.','The train pulls in.'}},
 ending={'TABLE FOR TWO','Grandma takes off her apron.','Tonight I cook for her.'},
 result=function() return 'KITCHEN FULL','Score '..score..'   Best '..best,'Rows served: '..lines end,
 intro=function()
  for i=1,5 do
   local x,y=30*i+30,69+math.floor(math.sin(t*.05+i)*3)
   circ(x,y,11,0);circ(x,y,9,12);circ(x,y,6,SHAPES[i].col)
   rect(x-4,y-2,2,3,0);rect(x+3,y-2,2,3,0);rect(x-1,y+2,3,1,0)
  end
 end}

function TIC() arcade(game,reset_game,update_play,draw_play) end
