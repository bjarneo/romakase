-- A sheet of letters, on which a player writes a name with a gamepad. A keyboard writes on it at once.
-- Only one sheet is open at a time. Pen.now holds it, and main.lua gives it the keys and the letters of a keyboard.
local P={}
local g=love.graphics
local floor,min=math.floor,math.min
local gold,white,dim,cream='ffdb87','fff3ce','a8977c','ffe8a0'
local U,F,G
local sheet={"ABCDEFGHIJ","KLMNOPQRST","UVWXYZ'-.",' '}
local digits={'1234567890'}
local function letters(s) local l={} for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do l[#l+1]=ch end return l end
local function tidy(s) return (s:gsub('%s+',' '):gsub('^ ',''):gsub(' $','')) end
local function sound(s) G.sound(s) end
-- Open a sheet. o has these fields: title, text, long for the most letters, other for a function that finds another name, and
-- done for a function that gets the name. With digits, the sheet has numbers too, and a name can start with one.
function P.open(o)
  U,F,G=require 'ui',require 'folio',require 'game'
  -- The key that opens the sheet also sends its letter, and that letter does not count. The next key ends this.
  P.now={o=o,text=o.text or '',long=o.long or 14,col=1,row=1,low=true,fresh=true,sheet={}}
  local l=P.now.sheet
  if o.digits then l[1]=digits[1] end
  for _,row in ipairs(sheet) do l[#l+1]=row end
  P.now.row=o.digits and 2 or 1
  if love.keyboard.setTextInput then love.keyboard.setTextInput(true) end
end
local function close(keep)
  local q=P.now
  local s=tidy(q.text)
  if keep and not s:find('%a') then sound 'deny' return end
  if love.keyboard.setTextInput then love.keyboard.setTextInput(false) end
  P.now=nil
  sound(keep and 'select' or 'move')
  -- The first letter of a name is a capital, also from a keyboard.
  if keep then q.o.done((s:gsub('^%l',string.upper))) end
end
local function add(ch)
  local q=P.now
  local l=letters(q.text)
  -- A name starts with a letter, and two spaces never follow each other.
  if #l>=q.long or not F.font:hasGlyphs(ch) or ch=='%' or #l==0 and not ch:find(q.o.digits and '%w' or '%a') or ch==' ' and l[#l]==' ' then sound 'deny' return end
  q.text=q.text..ch
  sound 'move'
end
local function erase()
  local l=letters(P.now.text)
  if #l==0 then sound 'deny' return end
  l[#l]=nil P.now.text=table.concat(l) sound 'move'
end
-- The sheet shows small letters after the first one of a word.
local function small() local l=letters(P.now.text) return P.now.low and #l>0 and l[#l]~=' ' and l[#l]~='-' end
local wide={{'Space',function() add ' ' end},{'Delete',erase},{'Done',function() close(true) end}}
function P.press(b)
  local q=P.now
  local rows=q.sheet
  local last=#rows
  if b=='up' or b=='down' then
    local from=q.row
    q.row=(q.row-1+(b=='up' and -1 or 1))%last+1
    -- The last row has three wide keys below ten letters.
    if q.row==last and from~=last then q.col=min(3,floor((q.col-1)/3.4)+1) elseif from==last and q.row~=last then q.col=({2,5,9})[q.col] end
    q.col=min(q.col,q.row==last and 3 or #rows[q.row])
    sound 'move'
  elseif b=='left' or b=='right' then
    local n=q.row==last and 3 or #rows[q.row]
    q.col=(q.col-1+(b=='left' and -1 or 1))%n+1 sound 'move'
  elseif b=='a' then
    if q.row==last then wide[q.col][2]() else local ch=rows[q.row]:sub(q.col,q.col) add(small() and ch:lower() or ch) end
  elseif b=='b' then if q.text=='' then close(false) else erase() end
  elseif b=='x' then q.low=not q.low sound 'move'
  elseif b=='y' then if q.o.other then q.text=q.o.other() sound 'move' end
  elseif b=='start' then close(true) end
end
-- A keyboard writes into the open sheet. Return true when the key is used.
function P.key(k)
  local q=P.now
  if not q then return false end
  q.fresh=nil
  if k=='backspace' then erase() elseif k=='return' or k=='kpenter' then close(true) elseif k=='escape' then close(false)
  elseif k=='up' or k=='down' or k=='left' or k=='right' then P.press(k) end
  return true
end
function P.type(t) if P.now and not P.now.fresh then add(t) end end
function P.hints()
  local l={{'a','Write'},{'b','Delete'},{'x',P.now.low and 'Capitals' or 'Small'}}
  if P.now.o.other then l[#l+1]={'y','Other name'} end
  l[#l+1]={'start','Done'}
  return l
end
-- Draw the sheet in a window. x,y is the upper left corner of the window, and w its width.
function P.draw(x,y,w,clock)
  local q=P.now
  U.text(q.o.title,x+10,y+8,gold)
  U.color('1c1214') g.rectangle('fill',x+10,y+22,w-20,16,2)
  U.color(gold,.5) g.rectangle('line',x+10.5,y+22.5,w-21,15,2)
  U.text(q.text,x+16,y+27,white)
  if clock%1<.6 then U.color(gold) g.rectangle('fill',x+17+U.width(q.text),y+26,1,9) end
  U.text(#letters(q.text)..'/'..q.long,x+w-15,y+27,dim,'r')
  local k=floor((w-20)/10)
  local low=small()
  local rows=q.sheet
  for r,row in ipairs(rows) do
    local ry=y+46+(r-1)*17
    local n=r==#rows and #wide or #row
    local kw=r==#rows and floor((w-20)/3) or k
    for i=1,n do
      local ch=r==#rows and wide[i][1] or row:sub(i,i)
      local kx=x+10+(i-1)*kw
      local on=q.row==r and q.col==i
      U.color(on and '78502a' or r==#rows and '3a2618' or '2a1c18') g.rectangle('fill',kx,ry,kw-2,15,2)
      U.text(low and r<#rows and ch:lower() or ch,kx+(kw-2)/2,ry+4,on and white or cream,'c')
    end
  end
  U.text('A keyboard writes here too.',x+10,y+52+#rows*17,dim)
end
return P
