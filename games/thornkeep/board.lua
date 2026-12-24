-- A board of colours: each column is a family of dyes, from dark to light. The creation screen, the dye window and the hair window use it.
local B={}
B.__index=B
local g=love.graphics
local floor,min,max=math.floor,math.min,math.max
local X=require 'data'
local sparks={ember=0xffb04a,night=0xe8ecff,gold=0xfff0a0,frost=0xffffff,silver=0xffffff,spring=0xf4ffb0}
local function paint(c,a) c=c%16777216 g.setColor(floor(c/65536)/255,floor(c/256)%256/255,c%256/255,a or 1) end
-- Draw one colour. A rare dye shows two sparks of its effect.
function B.swatch(c,x,y,w,h,finish)
  paint(c) g.rectangle('fill',x,y,w,h)
  g.setColor(1,1,1,.16) g.rectangle('fill',x,y,w,1)
  g.setColor(0,0,0,.22) g.rectangle('fill',x,y+h-1,w,1)
  if finish then paint(sparks[finish]) g.rectangle('fill',x+1.5,y+h-3.5,1.5,1.5) g.rectangle('fill',x+w-3.5,y+1.5,1.5,1.5) end
end
-- The columns of all dyes. rare adds the rare ones. A cell holds the id of its dye, its colour and its name.
function B.dyes(rare)
  local l={}
  for _,f in ipairs(X.dyeing) do if rare or not f.rare then
    local col={name=f.name}
    for i,id in ipairs(f.shades) do local q=X.dyes[id] col[i]={id=id,c=q.c,name=q.name,finish=q.finish,rare=q.rare} end
    l[#l+1]=col
  end end
  return l
end
-- Put plain colours in front of the dyes, 6 in one column. Their id is the number in the list.
function B.plain(list,name)
  local l={}
  for i,c in ipairs(list) do
    local k=floor((i-1)/6)+1
    l[k]=l[k] or {name=name}
    l[k][#l[k]+1]={plain=i,c=c,name=name..' '..i}
  end
  return l
end
function B.new(columns) return setmetatable({columns=columns,col=1,row=1},B) end
function B:cell() local q=self.columns[self.col] return q[min(self.row,#q)] end
-- Put the cursor on the first cell for which test returns true.
function B:find(test)
  for i,q in ipairs(self.columns) do for k,cell in ipairs(q) do if test(cell) then self.col,self.row=i,k return true end end end
end
-- Move the cursor. Return true for a button that moves it. With open, the cursor leaves the board at the upper edge.
function B:press(b,open)
  local q=self.columns[self.col]
  if b=='left' or b=='l1' then self.col=(self.col-2)%#self.columns+1
  elseif b=='right' or b=='r1' then self.col=self.col%#self.columns+1
  elseif b=='up' then local r=min(self.row,#q) if r==1 and open then return false end self.row=(r-2)%#q+1
  elseif b=='down' then self.row=min(self.row,#q)%#q+1
  else return false end
  return true
end
-- Return the width and the height of the board with cells of this size.
function B:size(k,h) local most=0 for _,q in ipairs(self.columns) do most=max(most,#q) end return #self.columns*k,most*h end
-- closed tells which cells stay pale, because the hero cannot use them now.
function B:draw(x,y,k,h,on,closed)
  for i,q in ipairs(self.columns) do for j,cell in ipairs(q) do
    local cx,cy=x+(i-1)*k,y+(j-1)*h
    if cell.none then g.setColor(.75,.68,.58,.9) g.rectangle('line',cx+.5,cy+.5,k-2,h-2) g.line(cx+1,cy+h-2,cx+k-2,cy+1)
    else B.swatch(cell.c,cx,cy,k-1,h-1,cell.finish) end
    if closed and closed(cell) then g.setColor(.08,.05,.04,.62) g.rectangle('fill',cx,cy,k-1,h-1) end
  end end
  if on then
    local q=self.columns[self.col]
    local cx,cy=x+(self.col-1)*k,y+(min(self.row,#q)-1)*h
    local cell=self:cell()
    paint(0x1a1018) g.rectangle('fill',cx-2,cy-2,k+3,h+3) paint(0xffdb87) g.rectangle('fill',cx-1.5,cy-1.5,k+2,h+2)
    if cell.none then g.setColor(.2,.14,.1) g.rectangle('fill',cx,cy,k-1,h-1) g.setColor(.75,.68,.58) g.line(cx+1,cy+h-2,cx+k-2,cy+1) else B.swatch(cell.c,cx-.5,cy-.5,k,h,cell.finish) end
  end
end
return B
