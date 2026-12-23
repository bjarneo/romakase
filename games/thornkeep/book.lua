-- The Book of Deeds, and the live figures of the windows.
--
-- X.book is the list of the pages. A pack can add pages and rows in its function data or game:
--   A page is {id='mounts',name='Mounts',rows={...}}. empty is the text of a page without rows.
--   A row is {id=,name=,text=,have=function(hero) return true or false end}. text is one line about the way to it.
--   Its picture is one of these: look='great_wolf' is a figure of the cast, mount=2 is a row of X.mounts with the saddle and the cloth of
--   the steed of the hero, and icon='i_sword' is an icon. It is dark when the hero does not have it.
--   gift is one more line that tells what it does for the hero.
--   own(hero) returns the words that take the place of text when the hero has it.
--   verb(hero) returns the word on button A for a row that the hero has, or nil, and act(hero) runs when he presses it.
--   mark(hero) returns true for a row that gets a gold star, such as the chosen steed.
--   item is an item for the icon, so a dye or a metal shows its colour.
--   The field draw of a page takes the place of the pictures: draw(w,list,x,y,width,height). press(b,w,p) comes before the arrows.
--   hint() gives the word on button Y when the page uses it.
--   sum(p) gives the number at the top when a row of the page is not one thing to find.
local X,G,R,F,Stage,Motion=require 'data',require 'game',require 'render',require 'folio',require 'stage',require 'motion'
local g=love.graphics
local floor,ceil,max,min=math.floor,math.ceil,math.max,math.min
local B={}
local U
function B.load(ui) U=ui end
local gold,cream,dim,green='ffdb87','fff3ce','a8977c','aade78'

-- Figures ---------------------------------------------------------------------------------
-- A window calls B.open before its figures and B.close after them, so that the page of the figures draws them together.
-- Each place in a window has a name. The figure at this place keeps its movement from picture to picture.
local actors,waiting,count={},{},0
local size=setmetatable({},{__mode='k'})
function B.open() Stage.begin() count=0 end
-- The scale at which a figure fills w by h units of F. 1 shows it with the size that it has in the world.
local function fit(look,w,h,most)
  local q=size[look]
  if not q then
    local e=Motion.update({x=0,y=0,fx=.92,fy=-.28},look,0,32)
    Stage.show(e,true)
    local a,b=Stage.box(e)
    q={a or 80,b or 80}
    size[look]=q
  end
  return max(.2,min(most,floor(min(w/q[1],h/q[2])*10)/10))
end
-- Draw a figure of the look at the place id. x,y is the ground below it, and w by h is its room, all in units of F.
--   go     the speed on the spot in tiles for a second      dark    true shows only its shape
--   most   the largest scale                                 still   true for a figure without breath
--   fx fy  its direction                                     hold    a pose that stays, such as kneel
local none={}
function B.figure(id,look,x,y,w,h,o)
  o=o or none
  local e=actors[id]
  if not e then e={x=0,y=0} actors[id]=e end
  local now=love.timer.getTime()
  local dt=min(.05,now-(e.at or now))
  local k=fit(look,w,h,o.most or 2.6)
  -- A larger or a smaller figure gets its own outlines, so it is as clear as in the world.
  if k~=1 then look=R.grow(look,k) end
  if e.base~=look then e.base,e.figure=look,nil end
  e.at,e.fx,e.fy,e.hold=now,o.fx or .92,o.fy or -.28,o.hold
  local v=o.go or 0
  e.x,e.y=e.x+e.fx*v*dt,e.y+e.fy*v*dt
  local q=Motion.update(e,look,o.still and 0 or now,32)
  Stage.show(q,true)
  count=count+1
  local s=waiting[count]
  if not s then s={} waiting[count]=s end
  s.q,s.x,s.y,s.dark=q,floor(x),floor(y),o.dark
end
function B.close()
  Stage.finish()
  for i=1,count do
    local s=waiting[i]
    if s.dark then g.setColor(.085,.06,.075) else g.setColor(1,1,1) end
    Stage.stamp(s.q,s.x,s.y,1)
    s.q=nil
  end
  count=0
end
local function plate(x,y,w,h,light)
  g.setColor(.04,.025,.015,.55) g.rectangle('fill',x,y,w,h,5)
  g.setColor(light,light*.84,light*.62,.34) g.rectangle('fill',x+1,y+1,w-2,h-2,4)
end
local function shade(x,y,w) g.setColor(.02,.01,.01,.42) g.ellipse('fill',x,y,w,w*.36) end
-- Draw one figure on a plate into a window, in the units of the window. Return the height that it takes.
function B.picture(id,look,x,y,w,h,o)
  g.push() g.scale(.5)
  x,y,w,h=x*2,y*2,w*2,h*2
  plate(x,y,w,h,.6)
  local foot=y+h*.8
  shade(x+w/2,foot,min(w*.36,h*.42))
  B.open() B.figure(id,look,x+w/2,foot,w-14,h*.92,o) B.close()
  g.pop()
  return h/2+4
end

-- The pages -------------------------------------------------------------------------------
B.at=1
-- Turn to the page n. The first page follows the last one.
function B.turn(n) B.at=(n-1)%max(1,#X.book)+1 return X.book[B.at] end
function B.page() return X.book[min(B.at,#X.book)] end
-- The rows of the page for the menu.
function B.rows()
  local l,p={},B.page()
  for i,r in ipairs(p and p.rows or none) do l[i]={text=r.name,book=r,have=r.have(G.hero) and true or false} end
  return l
end
-- What the player reads about a row.
function B.lines(r)
  local q=r.book
  local l={{q.name}}
  if q.gift then l[2]={q.gift,r.have and green or nil} end
  l[#l+1]={r.have and q.own and q.own(G.hero) or q.text}
  return l
end
-- The buttons of a row, and what they do.
function B.hints(r)
  local q=r.book
  local word=q and r.have and q.act and (q.verb and q.verb(G.hero) or not q.verb and 'Select')
  local l={}
  if word then l[1]={'a',word} end
  if #X.book>1 then l[#l+1]={'x',word and 'Next' or 'Next page'} end
  local p=B.page()
  local own=p.hint and p.hint()
  if own then l[#l+1]={'y',own} elseif X.book[1].home and B.at>1 then l[#l+1]={'y','Contents'} end
  l[#l+1]={'b','Close'}
  return l
end
function B.act(r)
  local q=r.book
  if r.have and q.act and (not q.verb or q.verb(G.hero)) then q.act(G.hero) else G.sound('deny') end
end
-- Return the picture that the player reaches from the picture i of n in rows of cols, or nil at the left and the right edge.
function B.step(b,i,n,cols)
  local col=(i-1)%cols
  if b=='left' then return col>0 and i-1 or nil end
  if b=='right' then return col<cols-1 and i<n and i+1 or nil end
  if b=='down' then return i+cols<=n and i+cols or ceil(i/cols)<ceil(n/cols) and n or col+1 end
  if i>cols then return i-cols end
  return min(n,(ceil(n/cols)-1)*cols+col+1)
end
-- Button X turns the page of the window w, and the arrows go from picture to picture. Return true when the press is used.
-- At the left and the right edge, the menu gets the press and changes its tab.
local arrows={left=true,right=true,up=true,down=true}
-- A first page with the field home lists all pages. Button Y goes back to it, to the row of the page that the player leaves.
function B.back(w) local n=B.at B.turn(1) w.list=nil w.sel=min(max(1,n-1),max(1,#B.page().rows)) end
function B.press(b,w)
  if b=='x' then
    if #X.book>1 then B.turn(B.at+1) w.sel,w.list=1,nil G.sound('move') end
    return true
  end
  local p=B.page()
  if p and p.press and p.press(b,w,p) then return true end
  if b=='y' and X.book[1].home and B.at>1 then B.back(w) G.sound('move') return true end
  if not p or not arrows[b] or #p.rows==0 then return false end
  local to=B.step(b,w.sel,#p.rows,w.cols or 4)
  if to then w.sel=to G.sound('move') end
  return to~=nil
end
-- The look of a row. A mount shows its saddle and the cloth of the hero's steed.
local wild={}
local function lookOf(r)
  if not r.mount then return G.look(r.look) end
  local mob=X.mounts[r.mount].mob
  if not wild[mob] then wild[mob]={mob=mob} end
  return G.steedLook(G.hero.steeds[mob] or wild[mob])
end
local function star(x,y,r)
  U.color('3a2410') g.polygon('fill',x-r-1.5,y,x,y-r-1.5,x+r+1.5,y,x,y+r+1.5)
  U.color(gold) g.polygon('fill',x-r,y,x,y-r,x+r,y,x,y+r)
end
-- Draw the page into the right part of the menu. The selected row stands large above the others.
local large,small={},{still=true,most=1}
function B.draw(w,list,x,y,width,height)
  F.frame('stone',x,y,width,height)
  local p=B.page()
  if not p then return end
  local have=0
  for _,r in ipairs(list) do if r.have then have=have+1 end end
  F.label(p.name,x+16,y+20,gold,F.gilt,'l')
  if p.sum then have=p.sum(p) end
  F.label(have..' of '..#list,x+width-16,y+20,have==#list and #list>0 and green or cream,nil,'r')
  -- More than 12 pages have no room for a point each, so a number shows the place.
  if #X.book>12 then if #p.name<18 then F.label(B.at..' / '..#X.book,x+width-92,y+20,dim,nil,'r') end
  elseif #X.book>1 then for i=1,#X.book do local d=x+width-92-(#X.book-i)*13 U.color(i==B.at and gold or '6a5138') g.circle('fill',d,y+20,i==B.at and 3.5 or 2.5) end end
  if p.draw then return p.draw(w,list,x,y,width,height) end
  if #list==0 then F.label(p.empty or 'Nothing here.',x+width/2,y+height/2,dim) return end
  local top,room=y+34,height-42
  local cols=max(3,floor((width-16)/76))
  w.cols=cols
  local cw=(width-16)/cols
  -- The small pictures get as many rows as they need. The large one takes the rest, and at least 42 percent.
  local ch=min(74,floor(room*.29))
  local rows=max(1,min(ceil(#list/cols),floor(room*.58/ch)))
  local stage=room-rows*ch
  local per=cols*rows
  local page=floor((w.sel-1)/per)
  B.open()
  local r=list[w.sel]
  local cx,foot=x+width/2,top+stage-floor(stage*.2)
  plate(x+8,top,width-16,stage-4,r.have and .62 or .4)
  shade(cx,foot,stage*.42)
  if r.book.icon then U.icon(r.book.icon,cx,top+stage/2,stage*.045,r.have and 1 or .3,r.book.item)
  else
    large.go,large.dark,large.still=r.have and (r.book.go or 2.4) or 0,not r.have,not r.have
    B.figure('stage',lookOf(r.book),cx,foot,width-60,stage*.9,large)
  end
  for k=1,per do
    local i=page*per+k
    local q=list[i]
    if q then
      local ax,ay=x+8+((k-1)%cols)*cw,top+stage+floor((k-1)/cols)*ch
      local mx,my=ax+cw/2,ay+ch-14
      plate(ax+2,ay+2,cw-4,ch-4,i==w.sel and .75 or q.have and .5 or .3)
      if i==w.sel then U.color('ffedab') g.setLineWidth(2) g.rectangle('line',ax+2,ay+2,cw-4,ch-4,4) g.setLineWidth(1) end
      if q.book.icon then U.icon(q.book.icon,mx,ay+ch/2,ch*.045,q.have and 1 or .3,q.book.item)
      else
        shade(mx,my,cw*.28)
        small.dark=not q.have
        B.figure(k,lookOf(q.book),mx,my,cw-10,ch-10,small)
      end
    end
  end
  B.close()
  for k=1,per do
    local q=list[page*per+k]
    if q and q.have and q.book.mark and q.book.mark(G.hero) then star(x+8+((k-1)%cols+1)*cw-13,top+stage+floor((k-1)/cols)*ch+13,4) end
  end
  if #list>per then F.label((page+1)..' / '..ceil(#list/per),x+width-20,top+stage-16,dim,nil,'r') end
end
return B
