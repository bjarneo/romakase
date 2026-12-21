love.filesystem.setSymlinksEnabled(true)
local studio=require('studio')
local run=require('arcade')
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


local board = {}
local bag = {}
local cur = nil
local next_id = 1
local hold_id = nil
local can_hold = true
local score = 0
local best = studio.save(0)
local lines = 0
local level = 1
local drop_t = 0
local clear_rows = {}
local clear_t = 0
local streak,toast,bonus=0,0,0
local orders={3,5,7,10}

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
  run.state = "over"
  run.sound(4, "C-3", 28, 2)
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
 level = run.act
 if run.story then
  -- The kitchen starts with plates left by the previous shift.
  for i=1,({0,2,4,6})[run.act] do
   local gap=2+(math.floor((i-1)/2)*3+run.act)%7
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
 run.state = "play"
end

local function try_rotate(dir)
 local nc = rot_cells(cur.cells, cur.sz, dir)
 for _, kick in ipairs({0, -1, 1, -2, 2}) do
  if fits(nc, cur.x + kick, cur.y) then
   cur.cells = nc
   cur.x = cur.x + kick
   run.sound(1, "E-5", 6, 0, 8)
   return
  end
 end
end

local function lock_piece()
 for _,c in ipairs(cur.cells) do
  if cur.y+c[2]<1 then run.state='over';run.sound(4,'C-3',28,2);return end
 end
 for _, c in ipairs(cur.cells) do
  local x, y = cur.x + c[1], cur.y + c[2]
  if y >= 1 and y <= ROWS then
   board[y][x] = cur.col
  end
 end
 run.sound(2, "C-3", 8, 1, 9)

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
  run.sound(3, "C-5", 20, 2, 11)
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
 level = run.act + math.floor(lines/10)
 if score > best then
  best = score
  studio.save(0, best)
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
 if run.story and lines>=orders[run.act] then run.complete();return end
 can_hold = true
 local id = next_id
 next_id = pop_bag()
 spawn_piece(id)
end

local function draw_cell(px, py, col, ghost)
 if ghost then
  studio.border(px, py, CELL, CELL, col)
  return
 end
 studio.rect(px,py,6,6,15)
 studio.rect(px,py+1,5,4,12);studio.rect(px+1,py,3,5,12)
 studio.rect(px+1,py+1,3,3,col);studio.pixel(px+1,py+1,12)
 studio.pixel(px+4,py+4,13)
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

 if studio.pressed(2, 10, 3) and fits(cur.cells, cur.x - 1, cur.y) then
  cur.x = cur.x - 1
  run.sound(0, "C-5", 4, 0, 5)
 elseif studio.pressed(3, 10, 3) and fits(cur.cells, cur.x + 1, cur.y) then
  cur.x = cur.x + 1
  run.sound(0, "C-5", 4, 0, 5)
 end

 if studio.pressed(4) then try_rotate(1) end
 if studio.pressed(5) then try_rotate(-1) end

 if studio.pressed(6) and can_hold then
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
  run.sound(1, "G-5", 8, 0, 8)
  return
 end

 -- Up: hard drop
 if studio.pressed(0) then
  local dist = 0
  while fits(cur.cells, cur.x, cur.y + 1) do
   cur.y = cur.y + 1
   dist = dist + 1
  end
  score = score + dist * 2
  if score > best then best = score studio.save(0, best) end
  lock_piece()
  return
 end

 local delay = math.max(5, 42 - (level - 1) * 4)
 if studio.down(1) then delay = math.min(delay, 3) end
 drop_t = drop_t + 1
 if drop_t >= delay then
  drop_t = 0
  if fits(cur.cells, cur.x, cur.y + 1) then
   cur.y = cur.y + 1
   if studio.down(1) then
    score = score + 1
    if score > best then best = score studio.save(0, best) end
   end
  else
   lock_piece()
  end
 end
end

local function draw_play()
 studio.background(run.story and run.act or (level-1)%4+1)
 for _,x in ipairs({15,157}) do
  run.card(x,7,56,45,3);run.card(x,57,56,29,4);run.card(x,90,56,24,5)
 end
 run.card(86,4,68,128,4)
 -- Board frame
 studio.rect(BX - 1, BY - 1, COLS * CELL + 2, ROWS * CELL + 2, 15)
 studio.rect(BX, BY, COLS * CELL, ROWS * CELL, 0)

 -- Subtle grid dots
 for r = 1, ROWS do
  for c = 1, COLS do
   studio.pixel(BX + (c - 1) * CELL + 2, BY + (r - 1) * CELL + 2, 15)
  end
 end

 local clearing = {}
 for _, r in ipairs(clear_rows) do clearing[r] = true end

 for r = 1, ROWS do
  for c = 1, COLS do
   local col = board[r][c]
   if col ~= 0 then
    if clearing[r] then
     col = ((math.floor(clear_t/2)) % 2 == 0) and 12 or 4
    end
    draw_cell(BX + (c - 1) * CELL, BY + (r - 1) * CELL, col, false)
   end
  end
 end

 if run.state == "play" and clear_t == 0 and cur then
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
 studio.text("HOLD", 26, 12, 13)
 studio.border(22, 22, 42, 26, 15)
 draw_mini(hold_id, 30, 29)

 studio.text("LEVEL", 26, 62, 13)
 studio.text(tostring(level), 26, 72, 11, false, 2)

 studio.text(run.story and 'ORDER' or 'LINES', 26, 94, 13)
 studio.text(lines..(run.story and '/'..orders[run.act] or ''),26,104,12)

 -- Right panel: NEXT & score
 studio.text("NEXT", 168, 12, 13)
 studio.border(164, 22, 42, 26, 15)
 draw_mini(next_id, 172, 29)

 studio.text("SCORE", 166, 62, 13)
 studio.text(tostring(score), 166, 72, 4)

 studio.text("BEST", 166, 92, 13)
 studio.text(tostring(best), 166, 102, 5)
 if toast>0 then
  run.card(157,116,56,14,4)
  run.center('+'..bonus,120,4,1,185)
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
   local x,y=30*i+30,69+math.floor(math.sin(run.t*.05+i)*3)
   studio.disc(x,y,11,0);studio.disc(x,y,9,12);studio.disc(x,y,6,SHAPES[i].col)
   studio.rect(x-4,y-2,2,3,0);studio.rect(x+3,y-2,2,3,0);studio.rect(x-1,y+2,3,1,0)
  end
 end}

studio.start(function() run.frame(game,reset_game,update_play,draw_play) end)
