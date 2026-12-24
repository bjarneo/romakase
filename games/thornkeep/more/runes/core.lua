-- The rules of the runes: the marks, the book, the charges, the spells and the two gates.
local R={}
local X,World,D=require 'data',require 'world',require 'defs'
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
local G,M
local GOLD,GREEN,RED,BLUE='ffda48','aade78','ff6a7a','9ec4ff'
R.ROOM,R.CHARGES=16,10     -- The runes and the charges in one book.
R.TRAVEL,R.GATE=1,3        -- The charges for a travel and for a gate.
R.OPEN=40                  -- The seconds that a gate stays open.
R.DUST={{'moonbell',1},{'bonedust',1}}   -- What one charge needs.
local function deny(s) G.say(s,RED) G.sound('deny') return false end

-- Places -------------------------------------------------------------------------------------
function R.books() local l={} for _,it in ipairs(G.hero.pack) do if it.id=='runebook' then it.runes=it.runes or {} l[#l+1]=it end end return l end
-- All marked places of the hero: those in his books, and then the single runes and waystones. item is the book or the stone.
function R.places()
  local l={}
  for _,b in ipairs(R.books()) do for _,p in ipairs(b.runes) do l[#l+1]={place=p,id='rune_marked',item=b} end end
  for _,it in ipairs(G.hero.pack) do if it.place then l[#l+1]={place=it.place,id=it.id,item=it} end end
  return l
end
-- Tell if a rune can hold the place of the hero, and the reason when it cannot.
function R.canMark()
  local h=G.hero
  if h.shade then return false,'The dead cannot mark a rune.' end
  if h.y>=D.LAND then return false,'The rune stays silent below ground.' end
  if h.wings then return false,'A rune holds a place on the ground. Land first.' end
  if h.boat or h.ship then return false,'The rune needs firm ground.' end
  return true
end
-- A name that no other rune has: the town, the cave or the region, and then a number.
function R.nameHere()
  local h,P=G.hero,World.places
  local name
  for i,t in ipairs(P.towns) do if (t.x-h.x)^2+(t.y-h.y)^2<(t.r+4)^2 and not t.hidden then name=t.name end end
  for i,d in ipairs(P.dungeons) do if d.ey<D.LAND and (d.ex-h.x)^2+(d.ey-h.y)^2<36 and (h.found[i] or not d.seal) then name=d.name end end
  for _,q in ipairs(G.houses) do local p=X.houses[q.plan] if h.x>q.x-3 and h.y>q.y-3 and h.x<q.x+p.w+3 and h.y<q.y+p.h+3 then name='Home' end end
  name=name or G.where or World.regionName(h.x,h.y) or 'A place'
  name=name:gsub('^Unknown ','')
  local used={} for _,q in ipairs(R.places()) do used[q.place.name]=true end
  if not used[name] then return name end
  for n=2,99 do if not used[name..' '..n] then return name..' '..n end end
  return name
end
-- Mark a blank rune with the place of the hero. It goes into the first book with room. Return the place.
function R.mark()
  local h=G.hero
  G.take('rune',1)
  local p={x=floor(h.x*100)/100,y=floor(h.y*100)/100,name=R.nameHere()}
  local into
  for _,b in ipairs(R.books()) do if #b.runes<R.ROOM then into=b break end end
  if into then into.runes[#into.runes+1]=p
  elseif not G.add(G.item('rune_marked',1,{place=p})) then G.add(G.item('rune')) return nil,deny('Your pack is full.') end
  G.sound('rune_carve') G.burst(h.x,h.y,h.z+6,16,120,170,255,1.6)
  G.say(into and 'The rune in your book holds this place: '..p.name..'.' or 'The rune holds this place: '..p.name..'.',GOLD)
  h.flags.runes_first=true
  return p
end
-- Carve a rune by hand. It needs no spell, but the hero kneels for a moment.
function R.carve()
  if G.count('rune')==0 then return deny('You have no blank rune. A mage sells them.') end
  local ok,why=R.canMark()
  if not ok then return deny(why) end
  if (G.quiet or 0)<3 then return deny('A foe is too near.') end
  G.hero.sneak=nil
  G.act(G.hero,'kneel',1.8) G.sound('rune_carve')
  M.kit.work(1.8,function()
    if G.count('rune')==0 or not R.canMark() then return end
    local p=R.mark()
    if p then G.open('runename',p) end
  end,{still=true})
  -- The button that opened the window closes all windows, and the hero starts.
  return true
end

-- The book --------------------------------------------------------------------------------------
function R.notes(it)
  return {{'Runes '..#(it.runes or {})..' of '..R.ROOM..', charges '..(it.charge or 0)..' of '..R.CHARGES,BLUE}}
end
-- A save can hold a damaged book. point(p) tells if p is a point inside the world.
function R.fair(it,point,num)
  local l={}
  for _,p in ipairs(type(it.runes)=='table' and it.runes or {}) do if #l<R.ROOM and point(p) then l[#l+1]={x=p.x,y=p.y,name=tostring(p.name)} end end
  it.runes,it.charge=l,floor(num(it.charge,0,R.CHARGES,0))
end
function R.read(it) it.runes=it.runes or {} G.open('runebook',it) return false end
function R.hold(it) G.open('rune',it) return false end
-- Fill the charges with herbs from the pack. Return the number of new charges.
function R.fill(b)
  local n=R.CHARGES-(b.charge or 0)
  if n<=0 then return deny('The book has all its charges.') end
  for _,q in ipairs(R.DUST) do n=min(n,floor(G.count(q[1])/q[2])) end
  if n<=0 then return deny('One charge needs 1 Moonbell and 1 Bone Dust.') end
  for _,q in ipairs(R.DUST) do G.take(q[1],q[2]*n) end
  b.charge=(b.charge or 0)+n
  G.sound('spell') G.say('The book takes '..n..(n==1 and ' charge.' or ' charges.'),GREEN)
  return n
end
-- Take the rune with the number i out of the book.
function R.takeOut(b,i)
  local p=b.runes[i]
  if not p then return false end
  if not G.add(G.item('rune_marked',1,{place=p})) then return deny('Your pack is full.') end
  table.remove(b.runes,i) G.sound('equip')
  return true
end
-- Put a rune or a waystone of the pack into the book.
function R.putIn(b,it)
  if #b.runes>=R.ROOM then return deny('The book is full.') end
  for i,q in ipairs(G.hero.pack) do if q==it then
    table.remove(G.hero.pack,i) b.runes[#b.runes+1]=it.place
    G.weigh() G.sound('equip') G.say(it.place.name..' is in your book now.',GREEN)
    return true
  end end
  return false
end

-- Travel ------------------------------------------------------------------------------------------
local spells={travel='homeward',gate='worldgate'}
local prices={travel=R.TRAVEL,gate=R.GATE}
-- Find the way to use a place: 'spell' for a hero who can cast it now, 'charge' for one with a book, or nil and the reason.
function R.way(kind,book)
  local s=X.spell[spells[kind]]
  if G.canCast(s) and G.spellChance(s)>=.5 then return 'spell' end
  if not book then book=R.books()[1] for _,b in ipairs(R.books()) do if (b.charge or 0)>(book.charge or 0) then book=b end end end
  if book and (book.charge or 0)>=prices[kind] then return 'charge',book end
  if G.canCast(s) then return 'spell' end
  return nil,book and 'The book needs '..prices[kind]..(prices[kind]==1 and ' charge' or ' charges')..', or you need the spell '..s.name..'.' or 'You need the spell '..s.name..', or a Rune Book with charges.'
end
-- The work of a charge. It has the words of the spell and no price in mana, and it never fails.
local free={}
for kind,id in pairs(spells) do
  local s=X.spell[id]
  free[kind]={id=id,name=s.name,words=s.words,circle=2,mana=0,parts={},aim=s.aim,free=true}
end
function R.go(kind,place,book)
  local h=G.hero
  if h.casting or h.shade then return false end
  if kind=='gate' and (h.boat or h.ship) then return deny('A gate needs firm ground.') end
  if kind=='gate' and h.wings then return deny('A gate needs firm ground. Land first.') end
  local way,b=R.way(kind,book)
  if not way then return deny(b) end
  if way=='spell' then G.way={place=place} G.cast(spells[kind]) return true end
  local s=free[kind]
  s.done=function()
    -- The hero can lose the charges before the words end, for example when he drops the book.
    if (b.charge or 0)<prices[kind] then return end
    b.charge=b.charge-prices[kind]
    if kind=='gate' then R.open(place) else G.travel(place.x,place.y) G.say('You arrive at '..place.name..'.') end
  end
  return G.chant(s)
end
function R.spellGate() local w=G.way G.way=nil if w then R.open(w.place) end end

-- The gates ------------------------------------------------------------------------------------------
-- A gate has two ends, and the hero walks through it in both directions. A new gate closes the old one.
R.gate=nil
local function free_(x,y) local a,b=G.place(x,y) if not World.clear(a,b,.26) then local u,v=World.shore(a,b) a,b=u or a,v or b end return a,b end
local function ending(x,y,name) x,y=free_(x,y) return {x=x,y=y,z=World.z(x,y),name=name} end
function R.close(quiet)
  local q=R.gate
  if not q then return end
  R.gate=nil
  if not quiet then for i=1,2 do if G.dist(q[i],G.hero)<14 then G.sound('gate_close',q[i]) G.burst(q[i].x,q[i].y,q[i].z+20,16,120,160,255,1.6) end end end
end
function R.open(place,time)
  local h=G.hero
  R.close(true)
  local fx,fy=h.fx,h.fy
  local a=ending(h.x+fx*1.9,h.y+fy*1.9,G.where or 'here')
  R.gate={a,ending(place.x,place.y,place.name),t=0,left=time or R.OPEN,ready=false}
  G.sound('gate_open',a) G.burst(a.x,a.y,a.z+22,26,120,170,255,2.2)
  G.say('A gate opens to '..place.name..'. Walk into it.',GOLD)
  return R.gate
end
local function pass(q,i)
  local to=q[3-i]
  local h=G.hero
  q.ready=false
  G.sound('gate_pass')
  -- He comes out in front of the gate, on the side that the viewer sees.
  G.travel(to.x+1,to.y+1,true)
  G.say('You arrive at '..to.name..'.')
end
function R.update(dt)
  local q=R.gate
  if not q then return end
  q.t,q.left=q.t+dt,q.left-dt
  if q.left<=0 then return R.close() end
  local h=G.hero
  local i=G.dist(q[1],h)<=G.dist(q[2],h) and 1 or 2
  local d=G.dist(q[i],h)
  if d>1.25 then q.ready=true end
  if q.t>.5 and q.ready and d<.8 and not (h.shade or h.boat or h.ship or h.wings or h.rollX) then pass(q,i) end
end

function R.game(g,kit)
  G=g
  local function away() R.gate=nil end
  G.on('new',away) G.on('load',away)
  G.on('update',function(dt) R.update(dt) end)
  G.ways=R.places
  -- One line tells an older hero about the books.
  local news
  G.on('load',function(h) news=not h.flags.runes_news and 6 or nil end)
  G.on('new',function() news=90 end)
  G.on('update',function(dt)
    if not news then return end
    news=news-dt
    if news<=0 and (G.quiet or 0)>6 then news=nil G.hero.flags.runes_news=true G.say('Each mage sells runes and Rune Books now. Mark a place, and return to it at any time.',GOLD) end
  end)
end
function R.deeds(m,kit) M=m end
return R
