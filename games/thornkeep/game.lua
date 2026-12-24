-- The simulation: hero, creatures, combat, magic, loot and travel. This module draws nothing.
local ffi=require 'ffi'
local D,X,World=require 'defs',require 'data',require 'world'
local motion,Sky,Sheds=require 'motion',require 'sky',require 'sheds'
local G={}
local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local W,LAND=D.W,D.LAND
local P=World.places
local Crowd,Ways=require 'crowd',require 'ways'
G.look=function(name) return name end      -- The renderer replaces this.
G.sound=function() end                     -- The sound module replaces this. It returns false when the sound does not play.
G.open=function() end                      -- The interface replaces this.
G.view=function() return 320,240 end       -- The size of the picture in pixels. main.lua replaces this.
G.knows=function() return false end        -- G.knows(id,mount) tells if the figure of the hero has the movement id. main.lua replaces this.
G.key=function(b) return b:upper() end     -- The name of a button for the player. main.lua replaces this.
local function pick(t) return t[rnd(#t)] end
local function clamp(v,a,b) return v<a and a or v>b and b or v end
local function dist(a,b) local dx,dy=a.x-b.x,a.y-b.y return sqrt(dx*dx+dy*dy) end
G.dist=dist
-- A body has an edge around its place, in tiles. def.body is the radius of a large body. Other creatures have an edge by their size.
local function edgeOf(c) local n=c.size or 2 return c.body or n>3 and .62 or n>2 and .45 or .26 end
-- A wyrm lies in links behind its place, and a blow meets the closest one. Return the place, the radius and the number of this link.
-- Each other body has one place. A pack can give a body more places with c.limbs(c,x,y), such as a head that lies on the ground.
-- It returns the place and the radius of the closest one.
local function touch(c,x,y)
  if c.links then
    local link,_,a,b,r=G.wyrm.near(c,x,y)
    if link then return a,b,r,link end
  end
  if c.limbs then return c.limbs(c,x,y) end
  return c.x,c.y,c.edge or .26
end
G.touch=touch
-- The distance between the edges of two bodies. The rules for reach use it, so a large body needs no rule of its own.
-- a strikes from its place, and each link of b counts.
local function gap(a,b)
  local x,y,r=touch(b,a.x,a.y)
  local dx,dy=a.x-x,a.y-y
  return sqrt(dx*dx+dy*dy)-(a.edge or .26)-r
end
G.gap=gap
local hero
-- The part of a body that a blow of the hero meets. Inside the ring of a wyrm, he strikes the link that he looks at.
local function before(m,reach)
  if m.links then
    local link,_,x,y,r=G.wyrm.aim(m,hero.x,hero.y,hero.fx,hero.fy,reach)
    if link then return x,y,r,link end
  end
  if m.limbs then return m.limbs(m,hero.x,hero.y) end
  return m.x,m.y,m.edge or .26
end
-- Moments of the game. A pack asks for a moment with G.on('kill',fn), and G.tell calls each function in order.
-- The moment spawn also comes for a person of a town. Such a body has m.npc and no m.mob, and its m.def is a row of its own.
-- About 150 packs listen to the moments scene and update, and most of them have nothing to do in most frames. With the value rest, such a
-- listener comes again only after this number of seconds. It stays awake while it returns true, and in the scene also while it adds
-- something. An update gets the time since its last call.
local calls={}
local ROOM=512
function G.on(name,fn,rest)
  local l=calls[name]
  if not l then l={now=0} calls[name]=l end
  l[#l+1]=fn
  if rest then
    assert(#l<ROOM and (name=='scene' or name=='update'),'only a scene and an update can rest')
    if not l.rest then l.rest,l.at,l.last=ffi.new('double[?]',ROOM),ffi.new('double[?]',ROOM),ffi.new('double[?]',ROOM) end
    -- The listeners do not all come back in the same frame.
    l.rest[#l]=rest*(.75+.5*(#l*.618%1))
  end
end
-- Each listener comes again in the next frame, because the hero is in another place.
function G.wake() for _,name in ipairs{'scene','update'} do local l=calls[name] if l and l.at then ffi.fill(l.at,ROOM*8) end end end
local function turns(l,a,b)
  local rest,at,last=l.rest,l.at,l.last
  local now=b and G.time or l.now+a
  l.now=now
  -- A hero who is suddenly in another place wakes all of them.
  local h=G.hero
  if h then
    if abs(h.x-(l.x or h.x))+abs(h.y-(l.y or h.y))>3 then ffi.fill(at,ROOM*8) end
    l.x,l.y=h.x,h.y
  end
  local sum=b and b.sum
  for i=1,#l do
    local r=rest[i]
    if r==0 then l[i](a,b)
    elseif at[i]<=now or at[i]>now+r then
      local old=sum and sum()
      local awake
      if b then awake=l[i](a,b) or not sum or sum()~=old else awake=l[i](now-last[i]) end
      at[i],last[i]=awake and 0 or now+r,now
    end
  end
end
-- The compiler cannot work on a call with an open list of values, so a moment has at most five.
function G.tell(name,a,b,c,d,e)
  local l=calls[name]
  if not l then return end
  if l.rest then return turns(l,a,b) end
  for i=1,#l do l[i](a,b,c,d,e) end
end
for _,name in ipairs{'new','load','reset','visit'} do G.on(name,G.wake) end

-- The same line does not come again within 3 seconds. It stays longer instead, so a button that stays down does not push the other lines away.
function G.say(s,c) local l=G.log local q=l[#l] if q and q[1]==s and G.time-q[2]<3 then q[2]=G.time return end l[#l+1]={s,G.time,c or 'fff8df'} if #l>60 then table.remove(l,1) end end
function G.float(e,s,c) G.floats[#G.floats+1]={dx=(#G.floats%3-1)*11,x=e.x,y=e.y,z=(e.z or 0)+30+(e.tall or 0)+(e.air or 0),s=tostring(s),c=c or 'fff8df',t=0} if #G.floats>40 then table.remove(G.floats,1) end end
-- A word goes with its figure. It stands above the numbers of the hero.
-- Beside a foe, it stands on the side away from the hero, so it covers no face, name or sign.
function G.word(e,s,c)
  G.float(e,s,c)
  local f=G.floats[#G.floats]
  f.on=e
  if e==hero then f.dx,f.z=0,f.z+11 else f.dx,f.z=e.x-e.y<hero.x-hero.y and -34 or 34,f.z-15 end
end
local function speak(e,s) e.words,e.wordsT=s,3.6 end
G.speak=speak
-- Particles use a fixed pool to avoid garbage. o.form gives a particle one of the forms in sheds.lua.
local pool={}
-- o can change the speed up, the life, the fall and the size. dx and dy move all of them one way, as a wind does.
local function piece(x,y,z,r,g,b,power,o)
  local list=G.particles
  if #list>=220 then return end
  local p=table.remove(pool) or Sheds.piece()
  local a,q=rnd()*6.283,(.3+rnd()*.7)*power
  p.x,p.y,p.z,p.vx,p.vy,p.vz=x,y,z,cos(a)*q+(o and o.dx or 0),sin(a)*q+(o and o.dy or 0),(o and o.up or 40)*(.4+rnd()*.8)
  p.r,p.g,p.b,p.t,p.life,p.fall,p.form=r,g,b,0,(o and o.life or .5)*(.6+rnd()*.6),o and o.fall or 130,0
  p.a,p.down=255,0
  if o and o.form then Sheds.shape(p,o,World.z(x,y)) else p.size=rnd(1,o and o.size or 2) end
  list[#list+1]=p
  return p
end
function G.burst(x,y,z,n,r,g,b,power,o)
  for _=1,n do if not piece(x,y,z,r,g,b,power or 2,o) then return end end
end
-- Knock n pieces from a body. list holds the parts of its kind. A blow throws them away from its source.
-- The pieces of a large body start at the edge that the blow meets. whole=true takes them from the whole body.
local function shed(list,t,n,power,source,whole)
  local wide,tall,size=t.wide or 0,t.tall or 0,t.def and t.def.size or 2
  local x,y,z,dx,dy=t.x,t.y,t.z+(t.lift or 0)*.8+14+tall*.35,0,0
  if source and source~=t then
    dx,dy=t.x-source.x,t.y-source.y
    local l=max(.1,sqrt(dx*dx+dy*dy))
    dx,dy=dx/l,dy/l
    x,y=x-dx*wide*.7,y-dy*wide*.7
  end
  for _=1,n do
    local o,c=Sheds.pick(list)
    local a,b,h=0,0,o.high or 0
    if whole then a,b,h=(rnd()-.5)*(.5+wide*1.4),(rnd()-.5)*(.5+wide*1.4),(rnd()-.55)*(20+tall*.7) end
    local p=piece(x+a,y+b,max(t.z+2,z+h),c[1],c[2],c[3],o.power*power,o)
    if not p then return end
    local k=o.power*power*(.35+rnd()*.5)
    p.vx,p.vy,p.size=p.vx+dx*k,p.vy+dy*k,p.size*(1+.2*max(0,size-2))
  end
end
function G.shed(t,n,power,source,whole) shed(Sheds.parts(t),t,n,power or 1,source,whole) end
-- A tree that breaks falls over in the direction dx,dy. The map already shows its stump. The tree lands after time and goes away after life.
function G.topple(x,y,t,dx,dy)
  if not t.tall or #G.falls>=16 then return end
  local l=sqrt(dx*dx+dy*dy)
  if l<.01 then dx,dy,l=1,-1,1.414 end
  -- a and b give the place of the tip on the screen when the tree lies. It lies to one side, so the ground in front does not cover it.
  local a=(dx-dy)/l*.707
  if abs(a)<.72 then a=((a>0 or a==0 and (floor(x)+floor(y))%2==0) and 1 or -1)*.72 end
  G.falls[#G.falls+1]={x=x,y=y,z=World.z(x,y),thing=t.id,a=a,b=clamp((dx+dy)/l*.354,-.3,.1),t=0,time=.8,life=2.6,topple=true}
end
local leaves,splinters=Sheds.part('leaf',3.4),Sheds.part('splinter',3.6)
local function updateFalls(dt)
  for i=#G.falls,1,-1 do
    local f=G.falls[i]
    f.t=f.t+dt
    if f.t>=f.time and not f.down then
      -- Leaves and dust rise along the trunk when it lands.
      f.down=true
      for k=1,3 do local s=f.a*k*22 if k==1 then G.burst(f.x+s/32,f.y-s/32,f.z+3,5,150,118,66,2,{up=36,life=.7}) else G.burst(f.x+s/32,f.y-s/32,f.z+3,5,104,136,66,2,leaves) end end
      if dist(f,hero)<14 then G.shake=min(1,G.shake+.1) end
    end
    if f.t>f.life then table.remove(G.falls,i) end
  end
end
local function face(e,x,y) local dx,dy=x-e.x,y-e.y if dx*dx+dy*dy>.0001 then local l=sqrt(dx*dx+dy*dy) e.fx,e.fy=dx/l,dy/l end end
G.face=face

-- Items --------------------------------------------------------------------
function G.item(id,n,o) local it={id=id,n=n or 1} if o then for k,v in pairs(o) do it[k]=v end end return it end
function G.def(it) return X.items[it.id] end
-- Return a new item with n pieces that is like the item it: its metal, its marks, its dye and its form. The place in an outfit stays behind.
function G.copy(it,n) local q={} for k,v in pairs(it) do q[k]=v end q.n,q.suit=n or 1,nil return q end
function G.itemName(it)
  local d=X.items[it.id]
  if it.name or d.named then return it.name or d.name end
  local s=d.name
  local m=it.mat and X.metal[it.mat]
  if m and m.name~='' then s=m.name..' '..s end
  if it.q and it.q>0 then s=X.quality[it.q]..' '..s end
  if it.marks and not d.fixed then local best for k,v in pairs(it.marks) do if not best or v/X.mark[k][4]>it.marks[best]/X.mark[best][4] or v/X.mark[k][4]==it.marks[best]/X.mark[best][4] and k<best then best=k end end if best then s=s..' '..X.mark[best][2] end end
  if it.place then s=s..': '..it.place.name end
  if it.n>1 then s=s..' x'..it.n end
  return s
end
function G.value(it)
  local d=X.items[it.id]
  local v=d.value
  if it.mat then v=v*X.metal[it.mat].value end
  if it.q then v=v*(1+it.q*.5) end
  if it.marks then for k,q in pairs(it.marks) do v=v+30+160*q/X.mark[k][4] end end
  if it.wear then v=v*(1-it.wear/140) end
  if it.burn then v=v*.5 end
  return max(d.value>0 and 1 or 0,floor(v))
end
function G.damage(it)
  local d=X.items[it.id]
  local k=(it.mat and X.metal[it.mat].dmg or 1)*(1+(it.q or 0)*.1)*(it.wear and it.wear>=100 and .5 or 1)*(1+((it.marks or {}).dmg or 0)/100)
  return d.lo*k,d.hi*k
end
function G.armour(it)
  local d=X.items[it.id]
  -- A torch has the place of a shield, and it has no armour.
  return (d.ar or 0)*(it.mat and X.metal[it.mat].ar or 1)*(1+(it.q or 0)*.12)*(it.wear and it.wear>=100 and .4 or 1)
end
function G.count(id)
  local n=0
  local group=X.groups[id]
  for _,it in ipairs(hero.pack) do if it.id==id then n=n+it.n elseif group then for _,q in ipairs(group) do if it.id==q then n=n+it.n end end end end
  return n
end
function G.take(id,n)
  local group=X.groups[id]
  for i=#hero.pack,1,-1 do
    local it=hero.pack[i]
    local hit=it.id==id
    if group then for _,q in ipairs(group) do if it.id==q then hit=true end end end
    if hit then local k=min(n,it.n) it.n=it.n-k n=n-k if it.n<=0 then table.remove(hero.pack,i) end if n<=0 then break end end
  end
  G.weigh()
  return n<=0
end
G.SLOTS=56
function G.add(it,list,limit)
  list=list or hero.pack
  if it.id=='gold' then hero.gold=hero.gold+it.n return true end
  -- A torch that did burn keeps its own place.
  if X.items[it.id].stack and not it.marks and not it.burn then for _,q in ipairs(list) do if q.id==it.id and not q.burn then q.n=q.n+it.n if list==hero.pack then G.weigh() end return true end end end
  if #list>=(limit or G.SLOTS) then return false end
  list[#list+1]=it
  if list==hero.pack then G.weigh() end
  return true
end
function G.give(id,n,o) return G.add(G.item(id,n,o)) end
function G.weigh()
  local w=0
  for _,it in ipairs(hero.pack) do w=w+X.items[it.id].weight*it.n end
  for _,q in ipairs(X.slots) do local it=hero.gear[q.id] if it and not q.apart then w=w+X.items[it.id].weight*.5 end end
  hero.load=w
  hero.maxLoad=70+(hero.stat.might)*4+(hero.worn and hero.worn.carry or 0)
end
-- Make random gear for loot. Tier runs from 1 to 6.
local pools={{'dagger','scimitar','mace','axe','spear','bow','leather','cap','hood','buckler','cloth','robe','cloak','staff'},{'broadsword','scimitar','mace','axe','spear','bow','studded','helm','buckler','cloak','staff','ring','crossbow'},{'broadsword','longsword','greataxe','warhammer','pike','longbow','crossbow','ringmail','helm','kite','ring','charm','robe'},{'longsword','greataxe','warhammer','pike','longbow','crossbow','chainmail','greathelm','kite','ring','charm','runestaff'},{'longsword','greataxe','warhammer','pike','longbow','plate','greathelm','kite','ring','charm','runestaff','cloak'},{'plate','drakehelm','drakescale','longsword','greataxe','runestaff','longbow','ring','charm','kite'}}
G.pools=pools                                -- The packs add their items.
-- id asks for an item of this kind.
function G.loot(tier,forced,id)
  tier=clamp(tier,1,6)
  -- A small piece holds one weak mark, so a find with 2 marks or more is another piece.
  while not id do id=pick(pools[tier]) if (forced or 0)>1 and X.slot[X.items[id].slot].small then id=nil end end
  local d=X.items[id]
  local it=G.item(id)
  if (d.kind=='weapon' or d.metal) and d.skill~='archery' and d.style~='staff' then
    local r=rnd()+tier*.045 it.mat=r>1.13 and pick{'ember','frost'} or r>.93 and 'silver' or r<.3 and 'copper' or 'iron'
  end
  local luck=(hero.sum and hero.sum.luck or 0)/100
  if rnd()<.1+tier*.03 then it.q=rnd()<.25 and 2 or 1 end
  local n=forced or d.kind=='jewel' and 1 or 0
  if rnd()<.18+tier*.07+luck then n=n+1 end if rnd()<tier*.05+luck then n=n+1 end if rnd()<tier*.025 then n=n+1 end
  -- Three more pieces with full marks would change each fight, so a small piece has one mark of half the strength.
  local small=X.slot[d.slot].small
  if small then n=min(1,n) end
  if n>0 then
    it.marks={}
    for _=1,n*3 do
      if n<=0 then break end
      local m=pick(X.marks)
      local ok=false
      for _,k in ipairs(m[5]) do if k==d.kind then ok=true end end
      if ok and not it.marks[m[1]] then
        local v=floor(m[3]+(m[4]-m[3])*clamp((tier-1)/5*.7+rnd()*.45,0,1)+.5)
        it.marks[m[1]]=max(1,small and floor(v/2) or v) n=n-1
      end
    end
    if not next(it.marks) then it.marks=nil end
  end
  return it
end
-- A named item with its fixed marks.
function G.relic(id)
  local marks={}
  for k,v in pairs(X.items[id].fixed or {}) do marks[k]=v end
  return G.item(id,1,{marks=next(marks) and marks})
end

-- Hero statistics ----------------------------------------------------------
-- Add the properties of a piece or of a set to hero.worn. X.powers tells how. Armour of a light metal does not slow the hero.
local function wear(w,d,light)
  for k,how in pairs(X.powers) do
    local v=d[k]
    if v and not (light and k=='slow') then w[k]=how=='part' and 100-(100-(w[k] or 0))*(100-v)/100 or (w[k] or 0)+v end
  end
end
-- The properties that n pieces of the set q give, or nil.
function G.setStep(q,n) for k=min(n,#q.pieces),1,-1 do if q[k] then return q[k],k end end end
function G.recalc()
  local s,w,sets={},{},{}
  local ar=0
  for _,q in ipairs(X.slots) do
    local it=hero.gear[q.id]
    if it and not q.apart then
      local d=X.items[it.id]
      for k,v in pairs(it.marks or {}) do s[k]=(s[k] or 0)+v end
      if d.ar then ar=ar+G.armour(it) end
      local metal=it.mat and X.metal[it.mat]
      wear(w,d,metal and metal.light)
      if metal and d.slot=='weapon' then wear(w,metal) end
    end
  end
  for _,q in ipairs(X.sets) do
    local n=0
    for _,id in ipairs(q.pieces) do local it=hero.gear[X.items[id].slot] if it and it.id==id then n=n+1 end end
    if n>0 then sets[q.id]=n wear(w,G.setStep(q,n) or {}) end
  end
  ar=ar+(s.ward or 0)
  for _,k in ipairs{'mana','haste','power'} do if w[k] then s[k]=(s[k] or 0)+w[k] end end
  -- hero.sets counts the worn pieces of each set.
  hero.worn,hero.sets=w,sets
  hero.nimble,hero.fireproof=w.nimble,w.fireproof
  hero.sum=s
  if hero.boost then s[hero.boost.stat]=(s[hero.boost.stat] or 0)+hero.boost.n end
  local st=hero.stat
  st.might,st.grace,st.wit=hero.base.might+(s.might or 0),hero.base.grace+(s.grace or 0),hero.base.wit+(s.wit or 0)
  hero.ar,hero.slowBy,hero.block=ar,w.slow or 0,(w.block or 0)+(w.guard or 0)/100
  -- Whoever has gear with the field climb goes down a shaft without a rope.
  hero.climber=nil
  for _,it in pairs(hero.gear) do if X.items[it.id].climb then hero.climber=true end end
  hero.max=floor(56+st.might*.9+(s.hp or 0))
  hero.maxMana=floor(18+st.wit*1.25+(s.mana or 0))
  hero.maxStam=floor(50+st.grace*.7)
  hero.hp,hero.mana,hero.stam=min(hero.hp,hero.max),min(hero.mana,hero.maxMana),min(hero.stam,hero.maxStam)
  G.weigh()
  hero.dirty=true
end
function G.skillTotal() local n=0 for _,v in pairs(hero.skills) do n=n+v end return n end
function G.rank(v) local r for _,q in ipairs(X.ranks) do if v>=q[1] then r=q[2] end end return r end
-- Skills grow with use. A task near the current skill teaches the most.
function G.train(id,diff,scale)
  local v=hero.skills[id]
  if hero.mode[id]~='raise' or v>=100 then return end
  local gap=diff-v
  local chance=gap>35 and .3 or gap>-8 and .5 or gap>-28 and .16 or .03
  if rnd()>chance*(scale or 1) then return end
  local gain=(.2+rnd()*.5)*(1-v/125)
  local room=X.SKILLCAP-G.skillTotal()
  if room<gain then
    -- At the cap, a skill that is set to fade makes room.
    local fade
    for _,s in ipairs(X.skills) do if hero.mode[s.id]=='fade' and hero.skills[s.id]>0 and s.id~=id and (not fade or hero.skills[s.id]>hero.skills[fade]) then fade=s.id end end
    if not fade then return end
    hero.skills[fade]=max(0,hero.skills[fade]-gain)
  end
  local before=floor(v)
  hero.skills[id]=min(100,v+gain)
  local now=floor(hero.skills[id])
  if now>before then
    G.say(('%s rises to %d.'):format(X.skill[id].name,now),'65faff')
    if G.rank(now)~=G.rank(before) then G.say(('You are now %s in %s.'):format(G.rank(now),X.skill[id].name),'ffda48') G.sound('rank') end
  end
  local stat=X.skill[id].stat
  if rnd()<.1 and hero.base[stat]<100 and hero.base.might+hero.base.grace+hero.base.wit<X.STATCAP then
    hero.base[stat]=hero.base[stat]+1 G.say('Your '..stat..' grows.','9ae05a') G.recalc()
  end
end
function G.title()
  local t for _,q in ipairs(X.titles) do if hero.fame>=q[1] then t=q[2] end end
  local best for _,s in ipairs(X.skills) do if not best or hero.skills[s.id]>hero.skills[best.id] then best=s end end
  local h=hero.honour>400 and 'and Noble ' or hero.honour>120 and 'and Kind ' or hero.honour<-60 and 'and Feared ' or ''
  if hero.won then return 'Thornbreaker' end
  return t..' '..h..G.rank(hero.skills[best.id])..' of '..best.name
end

-- Start --------------------------------------------------------------------
function G.bind(h) hero=h end
function G.reset()
  G.time,G.clock,G.mobs,G.bodies,G.shots,G.zones,G.floats,G.particles,G.log=0,8*60,{},{},{},{},{},{},{}
  G.traces={}                -- The marks that have struck. Their traces fade on the ground.
  G.wide=0
  G.lights,G.flow,G.spawnT,G.focusT,G.raidT,G.nightT,G.chatT=G.lights or {},nil,0,0,420,20,6
  G.falls={}
  G.weather,G.thunder=Sky.new(),nil
  G.callT,G.restT=0,6
  G.shake,G.fade,G.flash=0,0,0
  G.target,G.focus,G.quiet,G.boss=nil,nil,0,nil
  G.live,G.jobs,G.openChests={},{},{}
  G.houses,G.boats=G.houses or {},{}
  G.veil=nil
  -- A person who fell in another realm waits by the clock of that realm.
  for _,p in ipairs(P.people or {}) do p.back=nil end
  G.tell('reset')
end
-- The first clothes and weapons of a hero with this calling. The colour of the clothes, style.tint, also dyes leather and cloth.
function G.clad(calling,style)
  local gear={}
  for _,id in ipairs(X.callings[calling].gear) do
    local it=G.item(id)
    local d=X.items[id]
    if (d.kind=='weapon' or d.metal) and d.style~='staff' and d.skill~='archery' then it.mat='iron'
    elseif d.slot~='weapon' and d.slot~='shield' and d.slot~='charm' then it.dye=style.tint end
    gear[d.slot]=it
  end
  return gear
end
function G.new(calling,style)
  local c=X.callings[calling]
  hero=Crowd.body{x=P.start[1],y=P.start[2],z=0,fx=.7,fy=.7,look=true,shadow=2,hero=true,side='hero',name=style.name,style=style,calling=c.name,
    hp=999,mana=999,stam=999,base={might=c.might,grace=c.grace,wit=c.wit},stat={might=c.might,grace=c.grace,wit=c.wit},skills={},mode={},pack={},gear={},bank={},bankGold=0,gold=120,
    fame=0,honour=0,spells={spark=true,mend=true},spell='spark',quick='bandage',arches={},towns={},story=1,seals={},quests={},done=0,kills=0,pets={},steeds={},tries={},stable={},cool=0,deaths=0,play=0,bosses={},flags={},champions=0}
  for _,s in ipairs(X.skills) do hero.skills[s.id],hero.mode[s.id]=c.skills[s.id] or 0,'raise' end
  G.hero=hero
  G.houses={}
  G.reset()
  G.add(G.item('tome'))
  hero.gear=G.clad(calling,style)
  for _,q in ipairs(c.pack) do local d=X.items[q[1]] if d.stack then G.add(G.item(q[1],q[2])) else for _=1,q[2] do G.add(G.item(q[1])) end end end
  G.recalc()
  hero.hp,hero.mana,hero.stam=hero.max,hero.maxMana,hero.maxStam
  hero.z=World.z(hero.x,hero.y)
  -- He knows the first town, so the game starts with one line less.
  hero.towns[1]=true
  G.say('Welcome to Rowanmere, '..hero.name..'. '..P.towns[1].blurb..'.','ffda48')
  G.say('The Warden waits in the hall, north of the fountain.')
  G.tell('new',hero)
  G.visit()
end

-- Travel -------------------------------------------------------------------
function G.place(x,y,r,boat)
  -- Find an open spot near a point. r is the radius of a large body, which can need a longer search.
  -- The third result is false when there is no such spot.
  r=max(.3,r or 0)
  for q=0,r<.5 and 8 or 16 do for k=0,max(0,q*8-1) do
    local a=q==0 and 0 or k/(q*8)*2*pi
    local nx,ny=floor(x+cos(a)*q)+.5,floor(y+sin(a)*q)+.5
    -- The caves lie side by side, so a large body must not come out in the next one.
    if World.clear(nx,ny,r,boat) and (r<.5 or y<LAND or floor(nx/64)==floor(x/64) and floor(ny/64)==floor(y/64)) then return nx,ny,true end
  end end
  return x,y,false
end
-- The boat stays on the water when the hero leaves it by magic or by death.
local function moor() if hero.boat then G.boats[#G.boats+1]={x=hero.x,y=hero.y} end end
-- With sky, a hero in the air goes on with his flight above x,y.
function G.travel(x,y,quiet,sky)
  G.settleRide()
  sky=sky and hero.wings
  if hero.wings and not sky then G.grounded(hero) end
  local nx,ny=x,y
  if not sky then nx,ny=G.place(x,y) end
  -- A place that an old waystone knows can be deep in rock or water now.
  if not sky and not World.clear(nx,ny,.26) then local a,b=World.shore(x,y) nx,ny=a or nx,b or ny end
  if not sky then G.burst(hero.x,hero.y,hero.z+14,18,255,190,90,2) end
  moor()
  hero.x,hero.y,hero.z=nx,ny,World.z(nx,ny)
  hero.boat=nil
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.pet or m.escort then local a,b=G.place(nx+1,ny+1,m.r) G.stopDeed(m) m.x,m.y,m.target,m.path=a,b,nil,nil else G.drop(m) table.remove(G.mobs,i) end end
  for i=#G.bodies,1,-1 do local b=G.bodies[i] if not b.hero and not (b.prize and #b.items>0) then table.remove(G.bodies,i) end end
  G.shots,G.zones,G.traces={},{},{}
  G.target,G.focus,G.flow,G.boss=nil,nil,nil,nil
  G.spawnT,G.fade=0,1
  G.jump=true
  Sky.arrive(G.weather,World.land(nx,ny))
  G.populate(true)
  if not quiet then G.sound('travel') end
  if not sky then G.burst(nx,ny,hero.z+14,18,255,190,90,2) end
  G.visit()
end
function G.visit()
  local name,r=World.regionName(hero.x,hero.y)
  -- A hero in the air sees where he is, but he finds nothing and nobody notes him.
  if hero.wings then
    if name~=G.where and (r<100 or r<200 and hero.towns[r-100]) then G.where,G.level,G.part,G.whereT=name,nil,nil,3.2 end
    return
  end
  local d,l=World.level(hero.x,hero.y)
  if name~=G.where or l~=G.level then
    -- G.part is the second line of the banner. It names the level of a cave.
    G.where,G.level,G.part=name,l,d and G.levelName(d,l) or nil G.whereT=3.2
    if r>100 and r<200 and not hero.towns[r-100] then hero.towns[r-100]=true G.say('You found '..name..'. '..P.towns[r-100].blurb..'.','ffda48') end
  end
  hero.found=hero.found or {}
  -- A cave with the field secret shows only after the hero has the flag of that name.
  for i,d in ipairs(P.dungeons) do if not hero.found[i] and (not d.secret or hero.flags[d.secret]) then
    local near=(d.ex-hero.x)^2+(d.ey-hero.y)^2<120 and World.together(d.ex,d.ey,hero.x,hero.y)
    if d.doors then for k=1,#d.doors do local q=d.doors[k] near=near or (q.x-hero.x)^2+(q.y-hero.y)^2<120 end end
    if near then hero.found[i]=true G.say('You found '..d.name..'.'..(d.title and ' '..d.title..'.' or ''),'ffda48') end
  end end
  -- An arch with the field locked stays closed until the hero has the flag of that name.
  for i,a in ipairs(P.arches) do if not hero.arches[i] and (not a.locked or hero.flags[a.locked]) and (a.x-hero.x)^2+(a.y-hero.y)^2<30 then hero.arches[i]=true G.say('The '..a.name..' now knows you.','ffda48') G.sound('rank') end end
  G.tell('visit',r)
end
function G.levelName(d,l)
  local v=d.levels[l]
  if #d.levels==1 then return v.title end
  return 'Level '..l..' of '..#d.levels..(v.title and ': '..v.title or '')
end
-- The ways through a cave: doors, stairs and ropes. Each one leads from a tile to a place beside its other end.
-- A rope hangs in its shaft only after the hero climbs it from below once. From then on it is a short way in both directions.
local ways={}
function G.passage(x,y) return ways[y*W+x] end
do
  -- The end of a way at the door x,y. The door of a cave can lie in another cave.
  local function way(x,y,tx,ty,seal) local w={x=tx+1,y=ty+1,seal=seal} ways[y*W+x]=w return w end
  local function out(x,y,tx,ty) local w=way(x,y,tx,ty) if ty<LAND then w.x,w.y=tx,ty+3 end end
  for _,d in ipairs(P.dungeons) do
    local n=#d.levels
    way(d.ex,d.ey,d.levels[1].ux,d.levels[1].uy,d.seal)
    for l,v in ipairs(d.levels) do
      if l==1 then out(v.ux,v.uy,d.ex,d.ey) else way(v.ux,v.uy,d.levels[l-1].dx,d.levels[l-1].dy) end
      if l<n then way(v.dx,v.dy,d.levels[l+1].ux,d.levels[l+1].uy) end
    end
    -- A second door joins the land at x,y with the stair at tx,ty of its level.
    for _,q in ipairs(d.doors or {}) do way(q.x,q.y,q.tx,q.ty,d.seal) out(q.tx,q.ty,q.x,q.y) end
    for _,q in ipairs(d.ropes or {}) do
      local low,top=way(q.x,q.y,q.tx,q.ty),way(q.tx,q.ty,q.x,q.y)
      low.rope,top.rope,top.shaft=q,q,true
      q.key=d.name..':'..q.level
    end
  end
  for _,q in ipairs(P.links or {}) do way(q[1],q[2],q[3],q[4]) way(q[3],q[4],q[1],q[2]) end
end
-- Hang a rope that stays, so that it leads down too. A lever can call this. cave is the name of the cave, and level is the lower end.
function G.hangRope(cave,level)
  for _,d in ipairs(P.dungeons) do if d.name==cave then for _,q in ipairs(d.ropes or {}) do if q.level==level then
    hero.ropes=hero.ropes or {}
    hero.ropes[q.key]=true
    World.set(q.tx,q.ty,'shaft_open')
    return true
  end end end end
end
-- The seals of the five lords that the hero holds. All five open Thornkeep.
function G.seals() local n=0 for k=1,5 do if hero.seals[k] then n=n+1 end end return n end
function G.enter(x,y)
  local w=ways[y*W+x]
  if not w then return end
  if w.seal==6 and not hero.won and G.seals()<5 then G.say('Thorns hold the stair shut. You hold '..G.seals()..' of the 5 seals that open it.','ff6a7a') G.sound('deny') return end
  if w.rope and not (hero.ropes or {})[w.rope.key] then
    if w.shaft and not hero.climber then G.say('A deep shaft. No rope hangs here. Look for its lower end.','ff6a7a') G.sound('deny') return end
    -- A shaft in the open land belongs to the cave at its lower end.
    local d=World.level(x,y) or World.level(w.x,w.y)
    G.hangRope(d.name,w.rope.level) G.say(w.shaft and 'You let yourself down on a thread. It stays there as a short way.' or 'You leave the rope in the shaft. It is a short way back.','ffda48')
  end
  G.travel(w.x,w.y)
  local d,l=World.level(hero.x,hero.y)
  if d then G.say(d.name..(#d.levels>1 and ', level '..l..' of '..#d.levels or '')..'.') end
end

-- Creatures ----------------------------------------------------------------
-- The place of the name and the bar above a figure: its height at rest, less the 30 pixels of a small person.
local function above(c,look)
  local h=c and c.tall or type(look)=='table' and look.tall
  if h then return floor(h+.5)-30 end
  local n=c and c.size or 2
  return n>3 and 26 or n>2 and 12 or n<2 and -14 or 0
end
function G.spawn(id,x,y,o)
  local c=X.creatures[id]
  local size,edge=c.size or 2,edgeOf(c)
  local r=c.body or size>2 and .34 or .26
  -- A large body never starts in a wall. Where no place is wide enough, it gets the radius of a small one.
  if r>=.5 and not World.clear(x,y,r,c.swim) then
    local fits
    x,y,fits=G.place(x,y,r,c.swim)
    if not fits then r=.34 x,y=G.place(x,y,r,c.swim) end
  end
  local a=rnd(0,7)*pi/4
  local look=G.look(c.look)
  -- r is the radius for walls, edge the radius for reach, and arm the reach from the edge. wide is more than 0 for a large body only.
  -- broad is the radius of the shadow and the ring when the sprites for them are too small. A body with force breaks trees.
  local m=Crowd.body{tall=above(c,look),broad=c.body and max(.5,c.body) or size>5 and min(1.8,size*.2) or nil,force=r>=.9 and c.force~=false and not c.swim or nil,
    mob=id,def=c,name=c.name,x=x,y=y,z=World.z(x,y),hx=x,hy=y,hp=c.hp,max=c.hp,fx=cos(a),fy=sin(a),look=look,side=c.side,cool=rnd(),think=rnd()*.4,ai=rnd()*3,lift=c.fly or 0,shadow=min(4,size),r=r,edge=edge,arm=c.body and c.reach or c.reach-edge,wide=c.body or 0,boat=c.swim}
  if c.ghost then m.alpha=170 end
  if c.phases then m.phase=1 end
  m.clan=c.clan
  -- A call such as G.spawn(id,G.place(x,y)) also passes the third result of G.place.
  if type(o)=='table' then for k,v in pairs(o) do m[k]=v end end
  if c.boss and (not c.boss.lair or m.spawner and m.spawner.lord) then m.boss=c.boss m.name=c.boss.name or m.name end
  G.mobs[#G.mobs+1]=m
  G.tell('spawn',m)
  return m
end
-- Bosses and champions -------------------------------------------------------
-- A boss has def.boss={days=3,title='...'} and no seal. With lair=true, only the creature of a lair is the boss.
-- hero.bosses[id] holds n, the number of victories, and back, the second of play at which the boss returns.
local DAYTIME=960          -- The seconds of play in one day of the realm.
G.DAYTIME=DAYTIME
function G.bossReady(id) local b=hero.bosses and hero.bosses[id] return not b or hero.play>=(b.back or 0) end
-- The danger of a place from 1 to 5. A town has 0.
function G.danger(x,y)
  local r=World.region[World.at(x,y)]
  if r>200 then return P.dungeons[r-200].tier elseif r>100 then return 0 end
  return (P.regions[r] or {}).danger or 0
end
-- The scene replaces this function with one that returns a larger look.
G.grow=function(look) return look end
-- The metal of a champion: the colour of its ring, the light on the ground, the deep tone inside the ring and the colour of its name.
-- The deep tone keeps a silver ring clear on snow and a golden one on sand.
local metals={silver={208,224,242,glow={150,172,205,44},deep={58,96,186},hex='dbe6f6'},gold={255,204,92,glow={225,170,80,44},deep={214,104,16},hex='ffd35e'}}
local epithets={folk={'Ruthless','Grim','One-Eyed'},dead={'Restless','Cursed','Dread'},stone={'Ancient','Riven','Grim'},beast={'Scarred','Fierce','Grim','Dread'}}
-- Make a creature a champion: larger, stronger, with a name, a ring and one more deed. A def of its own refers to the def of its kind.
function G.crown(m,danger)
  local c=m.def
  local body=c.body and min(1.6,c.body*1.2)
  local q=setmetatable({hp=c.hp*2,lo=c.lo*1.3,hi=c.hi*1.3,xp=c.xp*2.2,gold=c.gold*3+danger*8,tame=false,ride=false,shy=false,body=body,tall=c.tall and c.tall*1.2},{__index=c})
  m.def,m.champion,m.danger,m.hp,m.max=q,true,danger,q.hp,q.hp
  m.name=pick(epithets[c.folk and 'folk' or c.dead and 'dead' or c.stone and 'stone' or 'beast'])..' '..c.name
  m.metal=danger>=4 and metals.gold or metals.silver
  m.look=G.grow(m.look,1.2)
  m.tall=above(q,m.look)
  m.edge=body or m.edge*1.2
  if body then m.wide,m.broad=body,max(.5,body) if World.clear(m.x,m.y,body,m.boat) then m.r=body end end
  m.arm=body and c.reach or c.reach*(c.reach<3 and 1.1 or 1)-m.edge
  -- halo is the radius of its ring. heat rises to 1 while it prepares its deed, and the ring burns brighter.
  m.halo,m.heat=m.broad or m.edge+.55,0
  local human=type(m.look)=='table' and (m.look.body=='human' or m.look.m and m.look.m.human)
  local heavy=c.stone or c.id=='ogre' or c.id=='ettin' or c.id=='treant' or c.id=='blight'
  -- A large body does not leap. It sends a wave over the ground.
  m.feat=c.shot and 'volley' or not body and c.side=='hunter' and 'leap' or heavy and 'wave' or (human or c.dead or (c.size or 2)>2) and 'whirl' or body and 'wave' or 'leap'
  m.featT=0
  G.tell('champion',m)
  return m
end
-- One of 30 wild foes is a champion. Call it for each wild creature after G.spawn.
function G.wild(m)
  local c=m.def
  if rnd(30)>1 or c.side~='foe' and c.side~='hunter' or c.lord or c.boss or c.lifeless or c.xp>=300 then return end
  local danger=G.danger(m.x,m.y)
  if danger>1 then G.crown(m,danger) end
end
-- The roles that fight. The packs add the guards of their towns.
G.fighters={guard=true,adventurer=true}
function G.person(p)
  local guard=G.fighters[p.role]
  local m={npc=p,def={name=p.name,hp=guard and 320 or 90,lo=16,hi=28,ar=12,speed=guard and 3.6 or 2.4,time=1.1,reach=(p.look=='huntress' or p.look=='ranger') and 7 or p.look=='adept' and 6.5 or 1.9,sight=guard and 9 or 0,gold=0,side='ally',shot=(p.look=='huntress' or p.look=='ranger') and 'arrow' or p.look=='adept' and 'bolt_fire' or nil,xp=0,folk=true},
    name=p.name,x=p.x,y=p.y,z=World.z(p.x,p.y),hx=p.x,hy=p.y,fx=.7,fy=.7,look=G.look(p.look,p),side='ally',fighter=guard,cool=0,think=rnd(),ai=rnd()*4,lift=0,shadow=2,r=.26,edge=.26,wide=0}
  m.tall=above(nil,m.look)
  m.arm,m.hp,m.max=m.def.reach-m.edge,m.def.hp,m.def.hp
  -- Face the market square before the first walk through town.
  if p.roam and p.town then
    local t=P.towns[p.town]
    face(m,t.x+.5,t.y+.5)
  end
  -- The Warden is a woman in each look.
  m.def.voice=p.voice or p.role=='warden' and 'woman' or nil
  m.def,m=Crowd.kind(m.def),Crowd.body(m)
  G.mobs[#G.mobs+1]=m
  G.tell('spawn',m)
  return m
end
-- Take a creature out of the realm. It did not die, so its place can have a new one.
function G.drop(m) m.gone=true if m.spawner then m.spawner.alive=max(0,(m.spawner.alive or 0)-1) if m.spawner.alive==0 and not m.killed then m.spawner.ready=nil end end if m.npc then G.live[m.npc]=nil end end
-- A place or a person with the field on is there only while its test is true, such as at night.
G.gates={night=function() return G.night() end,day=function() return not G.night() end}
-- A boss that fell stays away from its lair until its time comes. A lord stays away for good when the hero holds its seal.
-- When the seal stayed behind and its body is gone, the lord comes back with it.
local function gone(s)
  local c=X.creatures[s.k]
  if s.lord and c.lord and (hero.lords or {})[s.k] then
    if hero.seals[c.lord] then return true end
    for _,b in ipairs(G.bodies) do if b.prize==s.k then return true end end
    return false
  end
  return c.boss and (s.lord or not c.boss.lair) and not G.bossReady(s.k)
end
G.gone=gone
-- Tell if the figure of a person is ready. render.lua knows it.
G.drawn=function() return true end
-- Tell if a creature stands on a tile or beside it.
local function taken(x,y)
  for _,m in ipairs(G.mobs) do
    local r=max(.4,m.r or 0)
    if m.x>x-r and m.x<x+1+r and m.y>y-r and m.y<y+1+r then return true end
  end
  return false
end
-- Keep creatures and people only near the hero. The fighters of a clan stay on the whole level of a cave, because their war goes on there.
function G.populate(first)
  local hx,hy=hero.x,hero.y
  local under=hy>=LAND
  local lo=under and 7 or first and 9 or 15
  for _,s in ipairs(P.spawns) do
    -- A creature of another cave level is out of reach. A place can also name a creature that a later pack brings.
    local dx,dy=World.together(s.x,s.y,hx,hy) and s.x+.5-hx or 99,s.y+.5-hy
    local d=dx*dx+dy*dy
    if d<900 and d>(s.lord and first and 2 or lo*lo) and (s.alive or 0)==0 and (not s.ready or s.ready<=G.time) and (s.y>=LAND)==under and (not s.on or G.gates[s.on](s)) and X.creatures[s.k] and not gone(s) then
      s.alive=s.n
      for _=1,s.n do
        local x,y=s.x+.5+(rnd()-.5)*s.r,s.y+.5+(rnd()-.5)*s.r
        local c=X.creatures[s.k]
        local r=max(.3,c.body or 0)
        if not c.swim and not World.clear(x,y,r) then x,y=G.place(s.x,s.y,r) end
        G.wild(G.spawn(s.k,x,y,{spawner=s}))
      end
    end
  end
  -- A new figure can take 10 ms. When a fast hero comes near a town, only one is new in each step, and the next one follows soon.
  local new=false
  for _,p in ipairs(P.people) do
    local d=(p.x-hx)^2+(p.y-hy)^2
    if d<1000 and not G.live[p] and (p.back or 0)<=G.time and (not p.on or G.gates[p.on](p)) and World.together(p.x,p.y,hx,hy) then
      local ready=first or G.drawn(p)
      if ready or not new then G.live[p]=G.person(p) else G.spawnT=.04 end
      new=new or not ready
    end
  end
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if not m.pet and not m.escort and (m.x-hx)^2+(m.y-hy)^2>1800 and not (m.clan and World.together(m.x,m.y,hx,hy)) then G.drop(m) table.remove(G.mobs,i) end end
end

-- Nobody can reach a creature with the field under, such as a wyrm below the ground.
local function hostile(a,b)
  -- Nobody fights a beast that kneels, and one that the hero let go stays calm for a time. taming.lua sets both fields.
  if a.yield or b.yield or a.meek or b.meek then return false end
  local s,t=a.side,b.side
  if a.dead or b.dead or b.under then return false end
  -- A people with the field clan has a war of its own. Its fighters attack those of each other clan, whatever the hero does. With the side
  -- calm it leaves the hero alone, and it can be angry with somebody else.
  if t=='hero' then return hero.hp>0 and not hero.shade and (s=='foe' or s=='hunter' or a.angry and (not a.clan or a.angry==hero)) end
  if a.clan and b.clan then return a.clan~=b.clan end
  if s=='foe' then return t=='ally' and not b.calm end
  if s=='hunter' then return t=='prey' or t=='ally' and not b.calm end
  -- A pet leaves a foe that sleeps alone, so it does not wake a dragon beside a thief. G.target still sends it into the fight.
  if s=='ally' then return a.fighter and (t=='foe' or t=='hunter') and not b.asleep or b.angry==a end
  return a.angry==b
end
G.hostile=hostile

-- Voices -------------------------------------------------------------------
-- def.voice names the family of a voice in voices.lua, and false keeps a creature silent. def.pitch makes it higher or lower.
-- A creature without the field gets the voice of its body plan. A pack can add its plans to this list.
G.voiceOf={beast='wolf',bird='hen',bat='bird',slime='slime',spider='bug',serpent='snake',ghost='ghost',golem='stone',treant='wood',dragon='drake',wisp='wisp',gryphon='bird',wyrm='wyrm',necks='dragon',arm='wyrm',dome='wyrm'}
local Synth=require 'synth'
local none={}
local function family(m)
  local c=m.def
  if c.voice==nil then
    local look=type(m.look)=='table' and m.look or none
    local o=look.o or none
    c.voice=G.voiceOf[look.model] or o.bones and 'bone' or o.sockets and 'dead' or o.tusk and ((c.size or 2)>2 and 'giant' or 'orc') or o.wings and 'daemon' or (o.woman or o.woman==nil and o.long and not o.beard) and 'woman' or 'man'
  end
  return Synth.families[c.voice] or none
end
-- The name of the family of a creature, or false for a silent one.
function G.family(m) family(m) return m.def.voice end
-- A family of sounds must be ready soon. main.lua gives this work to the sound module.
function G.near() end
-- The voices use random numbers of their own, so they do not change the luck of the rules.
local luck=11
local function chance() luck=luck*16807%2147483647 return luck/2147483647 end
-- A large body sounds lower than a small one.
local function pitch(m,size)
  return max(.5,min(2,((size or 2)/(m.def.size or 2))^.5*(m.def.pitch or 1)*(m.champion and .88 or 1)))*(.96+.08*chance())
end
-- The field of a creature that holds the time when it can use a part again, and the seconds until then.
local again,waits={call='callT',hurt='hurtT',blow='blowT',fall='fallT'},{call=8,hurt=1.2,blow=2.5,fall=0}
-- Play a part of the voice of a creature: call, hurt, blow or fall. now=true is for the start of a deed, so the creature does not wait.
-- One creature calls at a time, so a crowd does not shout. Return true when the sound plays.
function G.voice(m,part,volume,now)
  local v=family(m)
  local s=v[part] or part=='blow' and v.hurt
  if not s or part=='call' and G.time<G.callT then return false end
  -- A throat makes one sound at a time. Only pain comes before the end of the last sound.
  if not now and G.time<max(m[again[part]] or 0,(part=='call' or part=='blow') and m.throatT or 0) then return false end
  local p=pitch(m,v.size)
  if G.sound(s.name,m,volume,p,s.far or max(14,6+4*(m.def.size or 2)))==false then return false end
  m[again[part]],m.throatT=G.time+waits[part],G.time+s.len/p
  if part=='call' then G.callT=G.time+.4 end
  return true
end
-- The family of the hero: a voice that the player chose, or the one that fits the hair. Long hair without a beard gives the high voice.
function G.heroVoice(style) return ((style.voice or style.cut==2 and 2 or 1)==2) and 'hero_high' or 'hero_low' end
-- A sound of the hero: blow, hurt, roll, fall or low. He makes at most one in a second, so a long fight stays quiet. Only his death
-- does not wait, and it breaks off the last sound. share is the part of the times in which he makes the sound.
function G.cry(part,share)
  if hero.shade or part~='fall' and G.time<(hero.cryT or 0) or share and chance()>share then return false end
  local v=Synth.families[G.heroVoice(hero.style)]
  local s=v[part..'2'] and chance()<.5 and v[part..'2'] or v[part]
  local p=.96+.08*chance()
  if G.sound(s.name,hero,1,p)==false then return false end
  hero.cryT=G.time+max(1,s.len/p)
  return true
end
-- The sound of the feet and the wings. The picture tells when a foot meets the ground and when a wing beats.
-- far=true is for a body outside the picture. The scene asks only for the largest bodies, so the player hears a dragon before it comes.
function G.tread(m,far)
  local c,v,a=m.def,family(m),m.figure
  local size=c.size or 2
  if not far and a.wing then local s=c.wing or v.wing if s then G.sound(s,m,1,pitch(m),3*size+4) end return end
  local s=c.step or v.step
  if not s or c.fly or (m.air or 0)>0 or G.time<(m.treadT or 0) then return end
  -- A walk is quiet, and an animal that grazes makes no sound. The feet of the largest bodies fall slowly.
  local run=far and 1 or a.spin and 0 or min(1,a.run)
  if c.side=='prey' and run<.5 then return end
  m.treadT=G.time+(far and .6 or size>3 and .1*size-.08 or .1)
  G.sound(s,m,size>2 and 1 or .5+.5*run,pitch(m,(Synth.specs[s] or none).size),4*size-1)
  -- The ground trembles near them.
  if size>4 then G.shake=max(G.shake,.7-.09*dist(m,hero)) end
end
-- A blade that burns or freezes sounds with each swing.
local function blade(it)
  local a,b,c=X.items[it.id],it.mat and X.metal[it.mat] or none,it.marks or none
  return (a.fire or b.fire or c.fire) and 'blade_fire' or (a.cold or b.cold or c.cold) and 'blade_frost'
end
-- Properties of weapons and shields ----------------------------------------
-- The rows of the items name them, and X.traits holds their texts. A creature can have bleed and sunder too.
-- The dead, ghosts, stone and dry things have no blood.
function G.bleeds(t) local c=t.def return not (c and (c.dead or c.ghost or c.stone or c.dry)) end
-- A wound takes n health in each second for 5 seconds. A new blow starts the time again.
function G.wound(t,n)
  if not G.bleeds(t) then return end
  if not t.bleed then
    t.bleedN=0 G.sound('wound',t)
    -- One hint in a minute is enough in a long fight.
    if t==hero and G.time>=(hero.hintT or 0) then hero.hintT=G.time+60 G.say('Your wound bleeds. A bandage closes it.','ff6a7a') end
  end
  t.bleed,t.bleedT=max(t.bleed or 0,n),5
end
-- Each blow takes n armour, at most 5 times. The armour is whole again 8 seconds after the last blow.
local spark={form=Sheds.forms.spark,size=1.4,up=40,life=.35,fall=160}
function G.dent(t,n)
  local lost,ar=t.sunder or 0,t==hero and hero.ar or t.def.ar
  if lost>=n*5 or lost>=ar then if lost>0 then t.sunderT=8 end return end
  t.sunder,t.sunderT=min(lost+n,ar),8
  t.sunderWord='-'..floor(t.sunder+.5)
  G.burst(t.x,t.y,t.z+16,5,214,220,232,1.8,spark) G.sound('crack',t)
end
local drop,soft={up=12,life=.8,size=2,fall=150},{pure=true,magic=true,quiet=true,soft=true}
-- A wound or a poison takes n health. A roll, a ward or a rule of the creature can prevent it, and then no number shows.
-- A poison has a colour. A wound sheds what the body holds.
local function drain(e,n,c,r,g,b)
  n=G.hurt(e,n,nil,soft)
  if n<.5 then return end
  G.float(e,floor(n+.5),c)
  if r then G.burst(e.x,e.y,e.z+12,3,r,g,b,.7,drop) else G.shed(e,3,.5) end
end
function G.woundTick(e,dt)
  if e.sunderT then e.sunderT=e.sunderT-dt if e.sunderT<=0 then e.sunder,e.sunderT=nil,nil end end
  if not e.bleed then return end
  local old=e.bleedN
  e.bleedT,e.bleedN=e.bleedT-dt,old+dt
  if floor(old*4)~=floor(e.bleedN*4) then G.shed(e,1,.3) end
  if e.bleedN>=1 or e.bleedT<=0 and e.bleedN>.5 then
    e.bleedN=e.bleedN-1
    drain(e,e.bleed,'e2505c')
  end
  if e.bleedT and e.bleedT<=0 then e.bleed,e.bleedT=nil,nil end
end
-- True while a foe runs at the hero. A spear with brace then strikes with double force.
function G.rushes(m)
  if (m.moving or 0)<=0 or m.target~=hero then return false end
  local dx,dy=hero.x-m.x,hero.y-m.y
  return dx*m.fx+dy*m.fy>.7*sqrt(dx*dx+dy*dy)
end
-- The blow carries the properties of its weapon.
local function edge(d,o,metal) o.pierce,o.bleed,o.sunder,o.keen=d.pierce,d.bleed,d.sunder,metal and metal.keen if d.venom then o.poison=max(o.poison or 0,d.venom) end end
local function shield() local it=hero.gear.shield return it and X.items[it.id] end
-- What the shield does to the foe m after a block. A boss and a wide body stand firm, but light blinds them too.
local leaf,light={form=Sheds.forms.leaf,size=3,up=50,fall=60,life=1.4},{up=50,life=.4}
function G.parry(m)
  local d,c=shield(),m.def
  if not d or not c or m.dead then return end
  local size=(m.boss or (m.wide or 0)>0) and 9 or c.size or 2
  if dist(m,hero)<3.2 then
    if d.bash and size<4 then
      local x,y,q=m.x,m.y,max(.1,dist(m,hero))
      for _=1,4 do World.move(m,(x-hero.x)/q*.2,(y-hero.y)/q*.2,m.r,m.boat) end
      m.pushX,m.pushY=(x-m.x-y+m.y)*16,(x-m.x+y-m.y)*8 G.sound('thump',m)
    end
    if d.snare and size<5 then m.root,m.bind=max(m.root or 0,d.snare),1 G.burst(m.x,m.y,m.z+4,10,110,200,90,1.2,leaf) G.sound('snare',m) end
  end
  if d.blind and (c.dead or c.gloam) then m.stun=max(m.stun or 0,d.blind) G.word(m,'Blind','fff0a0') G.burst(m.x,m.y,m.z+20,12,255,236,150,1.6,light) G.sound('dazzle',m) end
  if d.dread and size<3 and not c.lord then m.fear=d.dread G.word(m,'Fear','d1a4ff') G.sound('fear',m) end
end
-- True when the shield stops the shot s. A tower shield stops each arrow from the front. A rune shield stops a bolt with the block chance.
function G.stops(s)
  local d=shield()
  if not d then return false end
  if s.o and s.o.magic then if not d.bolts or hero.cool>.2 or rnd()>=hero.block+hero.skills.shields*.0032 then return false end
  elseif not d.wall or -(s.dx*hero.fx+s.dy*hero.fy)<.3 then return false end
  G.train('shields',s.source and s.source.def and min(100,sqrt(s.source.def.xp)*9) or 30,.6)
  G.word(hero,'Block','b8d0f0') G.sound('block') G.quiet=0
  if d.bolts then G.burst(s.x,s.y,s.z,12,130,180,255,2,light) G.sound('dazzle') else G.burst(s.x,s.y,s.z,5,200,170,120,1.6,spark) end
  return true
end
-- A kill can feed the hero.
G.on('kill',function(_,source,mine)
  if not mine or source and source~=hero then return end
  local mana,d=X.items[G.weapon().id].drain,shield()
  if mana and hero.mana<hero.maxMana then hero.mana=min(hero.maxMana,hero.mana+mana) G.word(hero,'+'..mana,'8beafd') end
  if d and d.feast then G.heal(d.feast) end
end)

-- Damage -------------------------------------------------------------------
-- One creature less for the jobs of the hero: he killed it, or he tamed it.
function G.hunted(m)
  for _,q in ipairs(hero.quests) do if q.kind=='hunt' and q.mob==m.mob and q.have<q.n then q.have=q.have+1 G.say(('%s: %d of %d.'):format(X.creatures[m.mob].name,q.have,q.n),'65faff') if q.have==q.n then G.sound('rank') G.say('The job is done. Return to '..P.towns[q.town].name..'.','ffda48') end end end
end
local function reward(m)
  local c=m.def
  local first=c.lord and not hero.seals[c.lord]
  hero.kills=hero.kills+1
  hero.fame=hero.fame+c.xp/12*(hero.fame>1200 and .4 or 1)
  if c.side=='foe' then hero.honour=hero.honour+c.xp/40 elseif c.side=='calm' then hero.honour=hero.honour-12 G.say('The wild remembers that.','ff6a7a') end
  G.hunted(m)
  if first then hero.lords=hero.lords or {} hero.lords[m.mob]=true end
  if m.boss then
    local b=hero.bosses[m.mob] or {n=0}
    hero.bosses[m.mob]=b
    first=b.n==0
    b.n=b.n+1
    -- A boss that comes out of a crack has no lair, so the one in the lair stays as it was.
    if not m.boss.passing then b.back,b.told=hero.play+(m.boss.days or 3)*DAYTIME,nil elseif (b.back or 0)==0 then b.back,b.told=0,true end
    hero.fame=hero.fame+(first and 20+c.xp/6 or c.xp/12)
  elseif m.champion then hero.champions,hero.fame=(hero.champions or 0)+1,hero.fame+3+(m.danger or 2)*2 end
  return first
end
-- A good item. It is fine or better, and it has n magic marks or more.
function G.prize(tier,n)
  local it,k
  -- A small piece holds only one weak mark, so it is no prize. A find can also miss a mark, because not each mark fits each item.
  repeat it,k=G.loot(tier,n),0 for _ in pairs(it.marks or {}) do k=k+1 end until k>=n and not X.slot[X.items[it.id].slot].small
  it.q=max(it.q or 0,rnd()<.3 and 2 or 1)
  return it
end
function G.lootOf(m,first)
  local c=m.def
  local items={}
  local luck=1+(hero.sum.luck or 0)/100
  if c.gold>0 then items[#items+1]=G.item('gold',max(1,floor(c.gold*(.6+rnd()*.8)*luck))) end
  for _,d in ipairs(c.drops or {}) do if rnd()<(d[4] or 1)*luck then local it=G.item(d[1],rnd(d[2],d[3])) if d[1]=='treasure_map' then it.dig=rnd(#P.digs) end items[#items+1]=it end end
  if m.arrows then items[#items+1]=G.item('arrow',m.arrows) end
  local tier=clamp(floor(sqrt(c.xp)/2.6+rnd()*1.4),1,6)
  -- carries lists the arms of this kind of creature. One of three finds comes from this list.
  if c.gear and rnd()<c.gear*luck then for _=1,c.gifts or 1 do items[#items+1]=G.loot(tier,c.gear==1 and 1 or 0,c.carries and rnd()<.33 and pick(c.carries) or nil) end end
  if c.side=='foe' and c.xp>14 and rnd()<.035*luck then items[#items+1]=G.item('treasure_map',1,{dig=rnd(#P.digs)}) end
  if c.dead and rnd()<.1 then items[#items+1]=G.item(pick{'ruby','sapphire','emerald'}) end
  if m.boss then items[#items+1]=G.prize(max(3,tier),first and 2 or 1) elseif m.champion then items[#items+1]=G.prize(tier+1,1) end
  if first and c.lord then items[#items+1]=G.item('seal_'..c.lord) local id=X.lords[c.lord].weapon if id and not (hero.named and hero.named[id]) then items[#items+1]=G.relic(id) end end
  -- A boss without a seal can hold a named weapon too. It leaves the weapon until the hero has it.
  if m.boss and c.relic and not (hero.named and hero.named[c.relic]) then items[#items+1]=G.relic(c.relic) end
  return items
end
function G.kill(m,source)
  if m.dead then return end
  m.dead,m.killed=true,true
  -- A creature that dies in a leap or in a fade leaves a body with its full look, within the reach of the hero.
  G.stopDeed(m)
  local mine=source and (source==hero or source.pet) or m.tagged and G.time-m.tagged<20
  G.sound(m.def.size and m.def.size>3 and 'fallbig' or 'fall',m)
  G.voice(m,'fall')
  G.shed(m,8+4*(m.def.size or 2),1,source,true)
  if m.spawner then m.spawner.alive=m.spawner.alive-1 if m.spawner.alive<=0 then m.spawner.ready=G.time+m.spawner.t*(.8+rnd()*.5) end end
  if m.npc then G.live[m.npc]=nil m.npc.back=G.time+90 end
  if m.pet and not m.steed then G.say(m.name..' has died.','ff6a7a') for i,p in ipairs(hero.pets) do if p==m.pet then table.remove(hero.pets,i) break end end end
  if m.escort then for i,q in ipairs(hero.quests) do if q==m.escort then table.remove(hero.quests,i) G.say('You failed to protect '..m.name..'.','ff6a7a') break end end end
  local first
  if mine and m.mob then first=reward(m) end
  G.tell('kill',m,source,mine,first)
  if m.def.split then for k=-1,1,2 do local x,y=G.place(m.x+k*.7,m.y) G.spawn(m.def.split,x,y,{angry=m.angry}) end end
  -- The body takes over the figure, so the fall starts from the last pose. A body with a prize stays for 10 minutes, and no lich can raise it.
  local prize=mine and (m.def.lord or m.boss or m.champion) and m.mob or nil
  -- The look of a phase ends with the life.
  local body={body=true,x=m.x,y=m.y,z=m.z,look=m.def.phases and G.look(m.def.look) or m.look,figure=m.figure,fx=m.fx,fy=m.fy,age=0,drop=m.lift,t=prize and 600 or 110,prize=prize,raised=prize and true,name=m.name,items=(m.mob and not m.pet and mine) and G.lootOf(m,first) or {},alpha=m.alpha,tall=-8,lift=0,wide=m.wide}
  body.tint={200,185,190}
  G.bodies[#G.bodies+1]=body
  if (m.def.lord or m.boss) and mine then
    G.say(m.name..' falls!','ffda48') G.sound('triumph') G.shake=1
    if m.boss and not m.boss.passing then G.say((m.boss.away or 'The lair stays empty for %s of play.'):format(G.span((m.boss.days or 3)*DAYTIME))) end
    hero.cheer=true
    if m.def.lord==6 and not hero.won then hero.won=true hero.fame=hero.fame+800 hero.story=4 G.open('ending') end
  end
  if m.champion and mine then G.say(m.name..' falls. Word of this fight spreads.','ffda48') G.sound('rank') end
  if G.target==m then G.target=nil end
end
-- A time of play as a text for the player.
function G.span(s)
  local n=max(1,floor(s/60+.5))
  if n<120 then return n==1 and '1 minute' or n..' minutes' end
  return ('%d hours'):format(floor(n/60+.5))
end
-- Write the time until a return in days of the realm. A day that has begun counts.
function G.returns(s)
  local n=-floor(-s/DAYTIME)
  return n<=1 and 'back within a day' or 'back in '..n..' days'
end
-- A hard hit throws the body back for a moment, but not twice in 1.2 seconds. It breaks off a light swing and not a deed.
-- Large creatures and lords stand firm. The hero keeps control.
local function flinch(t,amount,crit)
  if G.time<(t.firm or 0) or not crit and amount<t.max*.14 then return end
  local c=t.def
  if c then
    if (c.size or 2)>3 or c.lord or c.boss or (t.pose or 0)>0 then return end
    t.wind=nil
  elseif (t.pose or 0)>0 and t.poseAt then return end
  t.firm=G.time+1.2
  G.act(t,'flinch',.3)
end
-- One of 80 blows wears a piece of armour down. A piece loses most of its use when it is worn out.
local wears
local function wearDown(it)
  if not it or not X.items[it.id].ar then return end
  it.wear=min(100,(it.wear or 0)+1)
  if it.wear==100 then G.say(G.itemName(it)..' is worn out.','ff6a7a') G.recalc() end
end
local function wearGear()
  if not wears then wears={} for _,q in ipairs(X.slots) do if q.wears then wears[#wears+1]=q.id end end end
  if rnd()<.0125*#wears then wearDown(hero.gear[pick(wears)]) end
end
-- True for a beast of the hero that carries him.
function G.isSteed(m) return m.pet and m.def.ride and (not hero.steed or m.mob==hero.steed) and true or false end
-- What the steed wears: the row of the item, and the part of its work that it still does. A better metal does more, and a worn piece does less.
function G.barding()
  local it=hero.gear.steed
  if it then return X.items[it.id],G.armour(it)/X.items[it.id].ar,it end
end
-- The part of a blow that goes through the armour of the steed. The blow can wear the armour down.
function G.guardSteed(amount,o)
  local d,k,it=G.barding()
  if not d then return amount end
  if not (o and o.pure) and rnd()<.0125 then wearDown(it) end
  return amount*(1-min(.5,d.ar*k/100))
end
-- True when the armour of the steed keeps the rider in the saddle at a heavy blow.
function G.firmSeat()
  local d,k=G.barding()
  if not d or rnd()*100>=(d.seat or 0)*min(1,k) then return false end
  G.word(hero,'Firm seat','b8d0f0') G.sound('block')
  return true
end
-- What a bandage heals. Each hard blow of a lord or a boss during the work halves it. A hard blow takes this part of the health.
G.HARD=.1
function G.binding() return (16+hero.skills.healing*.55+hero.stat.wit*.1)*.5^(hero.loose or 0) end
-- Reduce damage by armour, apply elements and return the final value.
-- o.arrow marks an arrow, o.skill a weapon of the hero, and o.hidden a blow from hiding. X.proofs lists what armour can stop.
local spot={wide=.4}       -- The place of a blow at a link of a wyrm.
function G.hurt(t,amount,source,o)
  o=o or {}
  if t.dead or t.hp<=0 or t.under and source then return 0 end
  local isHero=t==hero
  -- o.link is the link of a wyrm that takes the blow. The blood and the number show there.
  local tx,ty,tz,links,at=t.x,t.y,t.z,t.links
  if links then
    if not o.link and source then local _,_,_,i=touch(t,source.x,source.y) o.link=i end
    if o.link then at,tx,ty=true,links[o.link*3],links[o.link*3+1] tz=World.z(tx,ty) spot.x,spot.y,spot.z,spot.def=tx,ty,tz,t.def end
  end
  -- The developer mode can stop all damage.
  if isHero and (hero.shade or (hero.roll or 0)>0 or G.safe) then return 0 end
  -- No blow from the ground reaches a hero in the air. A shot, a mark in the sky and a creature in the sky do.
  if isHero and hero.wings and source and source~=hero and G.aloft(hero) and not (o.sky or source.sky) then return 0 end
  -- Only the hero can strike a beast that kneels. It has no guard, so the blow is hard.
  if t.yield or t.meek then
    if t.yield and source~=hero then return 0 end
    if source and (source==hero or source.pet) then if t.yield then amount=amount*2.5 end G.defy(t) end
  end
  local blocked
  local ar=max(0,(isHero and hero.ar or t.def.ar)-(t.sunder or 0))*(o.pierce and .5 or 1)*(1-(o.keen or 0)/100)
  if not o.pure then amount=amount*46/(46+ar*(o.magic and .8 or 1.6)) end
  local c=t.def
  if c then
    if o.fire then if c.fire then o.fire=o.fire*.2 elseif c.cold or c.id=='treant' or c.id=='blight' then o.fire=o.fire*1.7 end amount=amount+o.fire end
    if o.cold then if c.cold then o.cold=o.cold*.2 elseif c.fire then o.cold=o.cold*1.7 end amount=amount+o.cold t.slow=max(t.slow or 0,1.6) end
    if o.holy and (c.dead or c.daemon) then amount=amount*o.holy end
    if c.stone and o.skill then amount=amount*(o.skill=='hafted' and 1.35 or .8) end
    -- A creature can have a rule of its own, such as a weakness to light. The value 0 means that the blow does nothing.
    -- It can also return the place of the wound, such as one head of many. The blood and the number show there.
    if c.harm then
      local x,y
      amount,x,y=c.harm(t,amount,source,o)
      if amount<=0 then return 0 end
      if x and not links then at,tx,ty,tz=true,x,y,World.z(x,y) spot.x,spot.y,spot.z,spot.def=tx,ty,tz,c end
    end
    if hero.gear.steed and G.isSteed(t) then amount=G.guardSteed(amount,o) end
  else
    amount=amount+(o.fire or 0)+(o.cold or 0)
    if o.cold then hero.slow=max(hero.slow or 0,1.2*(1-(hero.worn.frostproof or 0)/100)) end
    for kind,proof in pairs(X.proofs) do if o[kind] and hero.worn[proof] then amount=amount*(1-hero.worn[proof]/100) end end
  end
  if isHero then
    if hero.block>0 and not o.magic and source and hero.cool<=.2 then
      -- The skill helps a shield. A weapon that guards has only its own chance.
      local chance=hero.block
      if hero.gear.shield and shield().block then chance=chance+hero.skills.shields*.0032 G.train('shields',source.def and min(100,sqrt(source.def.xp)*9) or 30,.6) end
      if rnd()<chance then amount,blocked=amount*.2,true G.word(hero,'Block','b8d0f0') G.sound('block') G.parry(source) end
    end
    if hero.wardT and hero.wardT>0 then local k=min(hero.wardHP,amount) hero.wardHP=hero.wardHP-k amount=amount-k if hero.wardHP<=0 then hero.wardT=0 end G.burst(hero.x,hero.y,hero.z+14,5,120,180,255,2) end
    if o.pure==nil then wearGear() end
  end
  amount=max(o.pure and .2 or 1,amount)
  t.hp=t.hp-amount
  -- A hard blow of a lord or a boss makes the bandage slip, and then it heals less. So a hero steps back before he binds a wound.
  if isHero and t.bandage and source and (source.boss or source.def and source.def.lord) and not o.quiet and amount>=t.max*G.HARD then
    t.loose=(t.loose or 0)+1
    G.word(t,'The bandage slips','ffb84a')
    if G.time>=(t.looseT or 0) then t.looseT=G.time+240 G.say('The blow of a lord pulls at the bandage, and it heals only half. Step back, and then bind your wounds.','ffb84a') end
  end
  -- A hero in the air does not die there. His steed brings him down.
  if isHero and hero.wings and hero.hp<1 then hero.hp=1 end
  -- A beast that the hero can tame kneels instead of a fight to the end.
  local kneels=c and c.tame and t.hp<t.max*.4 and G.yields(t,source)
  -- The recoil moves the picture only. Keep collision and aim on the same tile. A wound that bleeds does not move the body.
  if not o.soft then t.flash,t.recoilX,t.recoilY,t.pushX,t.pushY=motion.flash,0,0,0,0 end
  if source and not o.quiet then
    local dx,dy=tx-source.x,ty-source.y
    -- A blow moves a heavy body less.
    local k=(o.crit and 3.5 or 2)/max(.1,sqrt(dx*dx+dy*dy))/(1+(links and .8 or t.wide or 0)*1.6)
    t.recoilX,t.recoilY=(dx-dy)*k,(dx+dy)*k*.5
  end
  if not o.quiet then
    G.float(t,floor(amount+.5),isHero and 'ff6a7a' or o.tone or o.crit and 'ffda48' or 'fff8df')
    if at then local f=G.floats[#G.floats] f.x,f.y,f.z=tx,ty,tz+24 end
    -- A blocked blow strikes sparks from the shield. A critical hit and a heavy blow knock more from the body.
    if blocked then shed(Sheds.metal,t,6,1,source) else shed(Sheds.parts(t),at and spot or t,(o.crit and 12 or 5)+floor(min(5,amount/t.max*15)),o.crit and 1.35 or 1,source) end
  end
  -- A beast that kneels can still have an arrow or a mark on its way. Nobody becomes angry with it for that.
  if source and source~=t and not source.yield then
    if source==hero or source.pet then t.tagged=G.time end
    if not isHero then
      if t.side=='prey' or t.side=='calm' then t.angry=source if source==hero then t.angryT=14 end
      elseif not t.target or rnd()<.25 then t.target=source end
      t.alert=6
    else
      hero.lastFoe=source
    end
  end
  if kneels then t.angry,t.angryT,t.target,t.alert=nil,nil,nil,nil elseif source and not o.quiet and t.hp>0 then flinch(t,amount,o.crit) end
  -- A block keeps the poison and the wound away, and a dead body takes none.
  if not blocked and t.hp>0 and not kneels then
    if o.poison and rnd()<.35 then local new=not t.poison t.poison=max(t.poison or 0,o.poison) t.poisonT=9 if isHero and new then G.say('Poison burns in your blood.','9ae05a') end end
    if o.bleed then G.wound(t,o.bleed) end
    if o.sunder then G.dent(t,o.sunder) end
    if o.ignite and G.ignite then G.ignite(t,o.ignite) end
  end
  if isHero then
    G.quiet=0
    G.shake=min(1,G.shake+amount/60) if not blocked then G.sound(hero.gear.body and Synth.foley.mailed(X.items[hero.gear.body.id]) and 'hurt_mail' or 'hurt') end
    if hero.casting and amount>6 and rnd()<.45-hero.skills.focus*.003 then hero.casting=nil G.say('The spell slips away.','ff6a7a') end
    if hero.hp<=0 then G.die(source) elseif not blocked and not o.soft and (amount>=t.max*.1 or o.crit) then G.cry('hurt') end
    if hero.hp>0 and hero.mount and source and source~=hero then G.steedHurt(amount,source) end
  elseif t.hp<=0 then G.kill(t,source) elseif not o.soft then G.sound(Synth.foley.blow(t,o,source==hero and X.items[G.weapon().id]),t) end
  -- The packs hear of each blow that the hero takes and lives through, and of each blow of his weapon.
  if isHero and source and hero.hp>0 then G.tell('hit',source,amount,o) end
  if o.skill and source==hero then G.tell('strike',t,amount,o) end
  -- A creature cries at a hard hit.
  if t.def and not o.soft and t.hp>0 and (amount>=t.max*.14 or o.crit) then G.voice(t,'hurt') end
  return amount
end
function G.die(source)
  G.cry('fall')
  if hero.wings then
    local a,b=World.shore(hero.x,hero.y)
    hero.x,hero.y=a or hero.x,b or hero.y
    G.grounded(hero)
  end
  -- The mount stays on the map beside the body.
  G.getOff('death')
  -- Nobody can search the deep water, so the sea carries the remains to the closest shore.
  local bx,by,drift=hero.x,hero.y,hero.boat
  if drift then local a,b=World.shore(bx,by) bx,by=a or bx,b or by moor() end
  hero.hp,hero.shade,hero.deaths=0,true,hero.deaths+1
  hero.mount,hero.sneak,hero.casting,hero.boat,hero.poison=nil,nil,nil,nil,nil
  -- Poison and wounds can kill the hero in the middle of G.updateHero, so these two stay numbers.
  hero.root,hero.stun=0,0
  hero.bleed,hero.sunder,hero.sunderT=nil,nil,nil
  hero.gather,hero.fishing,hero.swingT,hero.bandage=nil,nil,nil,nil
  hero.pose,hero.cheer=0,nil
  local kept,lost={},{}
  for _,it in ipairs(hero.pack) do local k=X.items[it.id].kind if k=='key' or k=='deed' or X.items[it.id].blessed or X.items[it.id].named then kept[#kept+1]=it else lost[#lost+1]=it end end
  local gold=floor(hero.gold/2)
  if gold>0 then lost[#lost+1]=G.item('gold',gold) end
  hero.gold,hero.pack=hero.gold-gold,kept
  G.bodies[#G.bodies+1]={body=true,hero=true,x=bx,y=by,z=World.z(bx,by),look=true,fx=hero.fx,fy=hero.fy,age=0,t=900,name='Your remains',items=lost,tall=-8,lift=0}
  hero.alpha=120
  G.target=nil G.shots={}
  G.weigh() hero.dirty=true
  G.say('You are dead.'..(source and ' '..(source.name or '')..' struck you down.' or ''),'ff6a7a')
  G.say(drift and 'The sea carries your remains to the closest shore.' or 'Find an altar or a healer to live again.')
  G.sound('death')
  G.open('death')
end
function G.revive(share)
  hero.shade,hero.alpha=nil,nil
  hero.hp,hero.mana,hero.stam=max(1,floor(hero.max*(share or .5))),floor(hero.maxMana*.4),hero.maxStam
  hero.dirty=true hero.poison=nil
  -- No blow lands in the first moment of the new life.
  hero.roll,hero.rollT,hero.rollX=1.4,nil,nil
  G.burst(hero.x,hero.y,hero.z+14,26,255,240,170,2.4) G.sound('heal') G.say('Life returns to you.','ffda48')
end
function G.nearestTown()
  local best,t=1e9
  for i,q in ipairs(P.towns) do local d=(q.x-hero.x)^2+(q.y-hero.y)^2 if hero.towns[i] and d<best then best,t=d,q end end
  return t or P.towns[1]
end

-- Hero combat --------------------------------------------------------------
function G.weapon() return hero.gear.weapon or {id='fists'} end
X.items.fists=X.items.fists or {id='fists',name='Fists',icon='i_leash',kind='none',value=0,weight=0,lo=3,hi=6,time=.8,reach=1.4,skill='hafted'}
function G.reach() local d=X.items[G.weapon().id] return d.reach end
-- Tell if a body flies so high that no blade reaches it. Arrows, bolts and spells do.
function G.aloft(m) return (m.air or 0)>20 end
-- The number of the house around the hero. Its roof opens. A hero in the air is above all roofs.
function G.inside() return hero.wings and 0 or World.build[World.at(hero.x,hero.y)] end
-- Nothing on the ground hides a body in the air, and nothing hides the ground from it.
function G.sees(a,b) return G.aloft(a) or G.aloft(b) or World.sight(a.x,a.y,b.x,b.y) end
-- Tell if the creature m can do something against a hero in the air: a shooter, a caster of bolts, a creature that flies up to him
-- with sky=true, and one with the field skyward in its row. No other creature hears him.
function G.reaches(m) local s=m.def.shot return not G.aloft(hero) or m.sky or m.def.skyward or s and s~='web_shot' or false end
local function threat(m) return not (m.under or m.yield or m.meek) and (hostile(m,hero) or m.angry==hero or (m.side=='foe' or m.side=='hunter') and not m.pet) end
Crowd.rules(G,hostile,threat)
-- Choose the foe that fits the facing and the distance best. The range is the distance to the middle of a small creature.
-- A beast that kneels is a target only when the hero means it. hero.mean is true then.
function G.aim(range,any)
  local best,t=1e9
  for _,m in ipairs(G.mobs) do
    if not m.dead and not m.under and not m.pet and not m.npc and (threat(m) or any and m.side~='ally' and (not m.yield or hero.mean and G.time-m.bowedAt>1)) then
      local x,y=touch(m,hero.x,hero.y)
      local dx,dy=x-hero.x,y-hero.y
      local d=sqrt(dx*dx+dy*dy)
      if gap(hero,m)<=range-.55 and (range>4.5 or not G.aloft(m)) then
        local dot=d>.01 and (dx*hero.fx+dy*hero.fy)/d or 1
        d=d-(m.wide or 0)
        local score=d-dot*1.6-(m==G.target and .8 or 0)+(threat(m) and 0 or 3)
        if score<best and (d<2.4 or G.aloft(hero) or G.aloft(m) or World.sight(hero.x,hero.y,x,y)) then best,t=score,m end
      end
    end
  end
  return t
end
local bow={ammo='arrow',sprite='arrow',sound='shoot',none='You have no arrows.'}
local function strike()
  local it=G.weapon()
  local d=X.items[it.id]
  local skill=hero.skills[d.skill]
  local lo,hi
  if it.id=='fists' then lo,hi=d.lo,d.hi else lo,hi=G.damage(it) end
  local st=hero.stat
  local power=(.7+skill*.0075)*(1+(d.skill=='archery' and st.grace or d.skill=='spears' and (st.grace+st.might)/2 or st.might)*.004)
  if d.might and st.might<d.might then power=power*.7 end
  if hero.worn.fury and hero.hp<hero.max*.5 then power=power*(1+hero.worn.fury/100) end
  local marks=it.marks or {}
  local metal=it.mat and X.metal[it.mat]
  local crit=.04+skill*.0008+(hero.sum.crit or 0)/100
  local hidden=hero.sneak
  local function roll(m)
    local dmg=(lo+rnd()*(hi-lo))*power
    local o={skill=d.skill,fire=((metal and metal.fire or 0)+(marks.fire or 0)+(d.fire or 0)),cold=((metal and metal.cold or 0)+(marks.cold or 0)),holy=metal and metal.holy}
    if o.fire==0 then o.fire=nil end if o.cold==0 then o.cold=nil end
    if rnd()<crit then dmg=dmg*1.8 o.crit=true end
    if hidden and not m.target then dmg=dmg*(1.6+hero.skills.stealth*.012)*(d.stab and 1.4 or 1)*(1+(hero.worn.ambush or 0)/100) o.crit,o.hidden=true,true G.say('You strike from hiding.','c89aff') G.train('stealth',60) end
    if (hero.venom or 0)>0 then o.poison=5 hero.venom=hero.venom-1 end
    edge(d,o,metal)
    return dmg,o
  end
  hero.sneak=nil
  G.train(d.skill,G.target and min(100,sqrt(G.target.def.xp)*9) or 5,G.target and 1 or .1)
  -- What burns in the hand or on the string can light the things on the ground.
  local hot=(metal and metal.fire or 0)+(marks.fire or 0)+(d.fire or 0)>0 or nil
  if not d.ranged then G.tell('swing',d,hot) end
  if d.ranged then
    -- A weapon with the field shoots has its own ammunition, picture and sound.
    local gun=d.shoots or bow
    if not G.take(gun.ammo,1) then G.say(gun.none,'ff6a7a') G.sound('deny') hero.cool=.8 return end
    local t=G.target
    local dx,dy,link=hero.fx,hero.fy,nil
    if t then local x,y,_,i=before(t,d.reach) dx,dy,link=x-hero.x,y-hero.y,i end
    local l=max(.01,sqrt(dx*dx+dy*dy))
    local v=d.flight or 15
    G.shots[#G.shots+1]={x=hero.x+dx/l*.5,y=hero.y+dy/l*.5,z=hero.z+18,dx=dx/l,dy=dy/l,speed=v,life=d.reach/v+.15,friend=true,source=hero,roll=roll,sprite=gun.sprite,keep=.35,target=t,link=link,through=d.through,stun=gun~=bow and d.stun or nil,hot=hot}
    G.tell('shoot',G.shots[#G.shots],d)
    if t and G.aloft(t) or G.aloft(hero) then G.skyShot(G.shots[#G.shots],hero,t) end
    if gun.fn then gun.fn(G,hero,dx/l,dy/l) end
    G.sound(gun==bow and d.style=='cross' and 'shoot_cross' or gun.sound) return
  end
  -- The target takes the full blow. The others take a part of it, and all of it from a weapon with cleave.
  local hits=0
  local most,share=d.cleave and 5 or d.hands==2 and 4 or 2,d.cleave and 1 or .6
  -- A rider reaches a little farther. He passes his target fast, so he takes the best one at the moment of the blow.
  local ride=hero.mount and X.mounts[hero.mount]
  local reach=d.reach+(ride and .3 or 0)
  local function near(m) return gap(hero,m)<=reach-.3 and not G.aloft(m) end
  if ride and not (G.target and not G.target.dead and near(G.target)) then G.target=G.aim(reach+.25) or G.target end
  local rush=ride and (hero.run or 0)>=G.RUSH
  -- The target has a place in the swing only when the weapon reaches it.
  if G.target and near(G.target) then most=most-1 end
  for _,m in ipairs(G.mobs) do
    if not m.dead and not m.pet and not m.npc and (threat(m) or m==G.target) then
      local x,y,_,link=before(m,reach-.3)
      local dx,dy=x-hero.x,y-hero.y
      local q=sqrt(dx*dx+dy*dy)
      if near(m) then
        local dot=q>.01 and (dx*hero.fx+dy*hero.fy)/q or 1
        if m==G.target or dot>(d.hands==2 and .1 or .55) and hits<most then
          local dmg,o=roll(m)
          o.link=link
          if m~=G.target then dmg=dmg*share hits=hits+1 end
          if rush then dmg=dmg*1.5 end
          hero.lastHit=G.time
          if d.brace and G.rushes(m) then dmg=dmg*2 o.crit=true G.word(m,'Braced','ffda48') G.sound('brace',m) end
          local done=G.hurt(m,dmg,hero,o)
          local leech=(marks.leech or 0)/100
          if leech>0 then hero.hp=min(hero.max,hero.hp+done*leech) end
          if d.stun and not m.dead and not m.yield and rnd()<d.stun then m.stun=.9 G.word(m,'Stun','65faff') end
          if rush then G.rushHit(m,ride,dx,dy) end
          if not m.dead and (m.def.size or 2)<4 and (m.wide or 0)==0 then
            local x,y=m.x,m.y
            local push=d.hands==2 and .3 or .14
            World.move(m,dx/max(.1,q)*push,dy/max(.1,q)*push,m.r,m.boat)
            -- Resolve collision now. Ease the picture from the point of contact.
            m.pushX,m.pushY=(x-m.x-y+m.y)*16,(x-m.x+y-m.y)*8
          end
          if rnd()<.045 and it.id~='fists' then it.wear=min(100,(it.wear or 0)+1) if it.wear==100 then G.say(G.itemName(it)..' is worn out. A smith can mend it.','ff6a7a') end end
        end
      end
    end
  end
end
-- Distance from the hero to the end of each weapon, including the edge of the target.
local reachPixels={spear=36,sword=31,knife=23}
-- Keep a press that comes a moment too early, and act on it when the hero is free.
local function want(kind,id) hero.want,hero.wantT,hero.wantId=kind,.35,id end
function G.attack()
  if hero.shade or hero.casting or hero.boat then return end
  if hero.cool>0 or hero.rollX or (hero.stun or 0)>0 then want('attack') return end
  local d=X.items[G.weapon().id]
  -- No blade reaches the ground from the air, so the steed strikes.
  if hero.wings and not d.ranged then G.skyAttack(hero) return end
  -- A rider starts his swing before he is there. The mount keeps its way.
  local ahead=hero.mount and not d.ranged and min(3,(hero.pace or 0)*.3) or 0
  G.target=G.aim(d.reach+ahead+(d.ranged and 0 or .7),true) or G.target
  if G.target and (G.target.dead or gap(hero,G.target)>d.reach+ahead+.68 or not d.ranged and G.aloft(G.target)) then G.target=nil end
  if G.target and not (hero.mount and (hero.pace or 0)>2) then face(hero,before(G.target,d.reach)) end
  -- The step of the hero ends at the edge of the target.
  local distance=G.target and gap(hero,G.target)+.52 or d.reach*.8
  local reach=reachPixels[d.style] or (d.id=='fists' and 17 or 27)
  hero.lunge=d.ranged and 0 or clamp(distance*16*sqrt(2)-reach,3,10)
  local time=d.time*(1-min(.45,hero.stat.grace*.0022+(hero.sum.haste or 0)/100))
  if hero.stam<4 then time=time*1.5 else hero.stam=hero.stam-(d.hands==2 and 3.2 or 2) end
  -- A blow that follows the last one within 1.2 seconds takes the next form. A slow weapon gets more time.
  hero.form=(G.time<(hero.chain or 0) and hero.form or 0)%(motion.forms[d.style] or 3)+1
  hero.chain=G.time+max(time*motion.contact+1.2,time+.4)
  hero.cool,hero.swingT,hero.swingAt,hero.struck,hero.swung=time,time,time*motion.contact,false,d.ranged
  hero.gather,hero.want=nil,nil
end
function G.dodge()
  if hero.shade or hero.boat or hero.fling then return end
  -- In the saddle, the same button starts a gallop.
  if hero.mount then G.gallop() return end
  if hero.rollX or (hero.stun or 0)>0 then want('dodge') return end
  local cost=14-(hero.nimble or 0)
  if hero.stam<cost then G.sound('deny') return end
  hero.stam=hero.stam-cost
  hero.roll,hero.rollT,hero.rollX,hero.rollY=.26,.26,hero.fx,hero.fy
  hero.root=0
  -- A roll breaks off a swing and a spell.
  hero.gather,hero.swingT,hero.casting,hero.want=nil,nil,nil,nil
  hero.cool=min(hero.cool,.05)
  G.burst(hero.x,hero.y,hero.z+2,6,200,190,170,1.5,{up=14}) G.sound('dodge') G.cry('roll')
end
function G.heal(n) local k=min(n,hero.max-hero.hp) if k>.5 then hero.hp=hero.hp+k G.float(hero,'+'..floor(k+.5),'9ae05a') end end

-- Magic --------------------------------------------------------------------
function G.canCast(s)
  if hero.shade then return false,'The dead cannot cast.' end
  if not hero.spells[s.id] then return false,'You do not know '..s.name..'.' end
  if hero.mana<s.mana then return false,'You need '..s.mana..' mana.' end
  for _,p in ipairs(s.parts) do if G.count(p[1])<p[2] then return false,'You need '..p[2]..' '..X.items[p[1]].name..'.' end end
  return true
end
function G.spellChance(s) return clamp((hero.skills.sorcery-X.circleSkill[s.circle]+28)/48,.1,1) end
function G.cast(id)
  local s=X.spell[id or hero.spell]
  if not s or hero.casting or hero.boat and s.aim=='bind' then return end
  if hero.cool>0 or hero.rollX or (hero.stun or 0)>0 then want('cast',id) return end
  local ok,why=G.canCast(s)
  if not ok then G.way=nil G.say(why,'ff6a7a') G.sound('deny') return end
  if s.aim=='foe' then
    hero.mean=true
    G.target=G.aim(9,false) or G.aim(9,true)
    hero.mean=nil
    if not G.target then G.say('No target in sight.','ff6a7a') G.sound('deny') return end
    face(hero,before(G.target,9))
  elseif s.aim=='travel' or s.aim=='gate' then
    if s.aim=='gate' and (hero.wings or hero.boat or hero.ship) then G.way=nil G.say('A gate needs firm ground.','ff6a7a') G.sound('deny') return end
    if not G.way then
      local list=G.ways()
      if #list==0 then
        if s.aim=='gate' then G.say('Mark a rune with a place first.','ff6a7a') G.sound('deny') return end
        G.say('You have no marked rune. Homeward takes you to the nearest town.')
      end
      G.wayList=list
      if #list>1 then G.open('waystones',function(it) G.way=it G.cast(s.id) end) return end
      G.way=list[1]
    end
  elseif s.aim=='bind' then
    if G.count('waystone')==0 and G.count('rune')==0 then G.say('You need a blank rune or a waystone.','ff6a7a') G.sound('deny') return end
    if hero.y>=LAND then G.say('The stone stays silent below ground.','ff6a7a') return end
    if hero.wings then G.say('A waystone holds a place on the ground. Land first.','ff6a7a') G.sound('deny') return end
  elseif hero.wings and (s.id=='wisp' or s.id=='thorns') then
    G.say(s.id=='wisp' and 'A wisp does not climb so high. Land first.' or 'Thorns do not grow in the air. Land first.','ff6a7a') G.sound('deny') return
  end
  G.chant(s)
end
-- Speak the words of a spell. A blow can break them off. The place of G.way belongs to this spell only. A spell of a pack with free=true
-- costs nothing and never fails, and its function done does the work.
function G.chant(s)
  local time=.2+s.circle*.14
  hero.sneak,hero.gather,hero.want,hero.lunge=nil,nil,nil,0
  hero.casting={spell=s,t=time,total=time,way=G.way}
  G.way=nil
  speak(hero,s.words..'!')
  G.sound(Synth.foley.cast[s.id] or 'cast')
  return true
end
-- The marked places that the hero carries, as items with the field place.
function G.ways() local l={} for _,it in ipairs(hero.pack) do if it.place then l[#l+1]=it end end return l end
-- The light of each bolt of magic: its colour, and its radius in pixels.
local glints={bolt_fire={255,140,60,56},bolt_frost={130,210,255,56},bolt_venom={140,230,90,48},bolt_star={255,235,170,56}}
G.glints=glints
-- A shot from the body a to the body b, one of which is in the air. It flies above walls, trees and hills. s.alt is its height above
-- the sea, and s.climb is its way up in pixels for one tile. A foe aims at the place that the flyer reaches, so a turn makes him miss.
function G.skyShot(s,a,b)
  s.sky,s.alt,s.climb=true,World.z(a.x,a.y)+(a.air or 0),0
  if not b then return s end
  local x,y=b.x,b.y
  if not s.friend then
    s.speed=max(s.speed,15)
    local t=min(1.1,dist(a,b)/s.speed)
    x,y=x+(b.vx or 0)*t,y+(b.vy or 0)*t
    s.life=min(s.life,1.5)
  end
  local dx,dy=x-s.x,y-s.y
  local l=max(.5,sqrt(dx*dx+dy*dy))
  s.dx,s.dy,s.climb=dx/l,dy/l,(World.z(b.x,b.y)+(b.air or 0)-s.alt)/l
  return s
end
local function bolt(source,s,target,friend,dmg,o)
  local x,y,_,link=touch(target,source.x,source.y)
  if source==hero then x,y,_,link=before(target,9) end
  local dx,dy=x-source.x,y-source.y
  local l=max(.01,sqrt(dx*dx+dy*dy))
  local near=.4+(source.wide or 0)*.8
  local shot={x=source.x+dx/l*near,y=source.y+dy/l*near,z=(source.z or 0)+16+(source.lift or 0)*.6,dx=dx/l,dy=dy/l,speed=friend and 11 or 7.5,life=friend and 1.2 or 1.6,friend=friend,source=source,dmg=dmg,o=o,sprite=s,target=friend and target or nil,link=link,light=glints[s]}
  G.shots[#G.shots+1]=shot
  if G.aloft(source) or G.aloft(target) then G.skyShot(shot,source,target) end
  return shot
end
-- Tell if a spell around the hero reaches the creature m. The frost of a hero in the air does not come down to the ground.
local function reaches(id,m) return id~='rime' or not G.aloft(hero) or G.aloft(m) end
function G.release(s)
  if s.free then return s.done() end
  local fail=rnd()>G.spellChance(s)
  hero.mana=hero.mana-(fail and s.mana/2 or s.mana)
  G.train('sorcery',X.circleSkill[s.circle]+22,1.3)
  if fail then G.way=nil G.say('The spell fails.','ff6a7a') G.sound('fizzle') G.burst(hero.x,hero.y,hero.z+20,8,150,140,160,1.4) return end
  for _,p in ipairs(s.parts) do if rnd()>.15+hero.skills.sorcery*.004 then G.take(p[1],p[2]) end end
  local power=(.75+hero.skills.sorcery*.0085+hero.stat.wit*.004)*(1+(hero.sum.power or 0)/100)
  local id=s.id
  if s.aim=='foe' then
    local t=G.target
    if not t or t.dead then t=G.aim(10,true) end
    if t then
      local o={magic=true,fire=id=='ember' and 5 or nil,poison=s.poison}
      local shot=bolt(hero,s.bolt,t,true,(s.dmg[1]+rnd()*(s.dmg[2]-s.dmg[1]))*power,o)
      shot.burst=s.burst G.sound(Synth.specs[s.bolt] and s.bolt or 'bolt')
    end
  elseif id=='mend' then hero.bleed=nil G.heal((16+rnd()*8)*power+hero.skills.healing*.15) G.burst(hero.x,hero.y,hero.z+12,14,130,255,160,1.6) G.sound('heal')
  elseif id=='lantern' then hero.lamp=300 G.sound('spell')
  elseif id=='ward' then hero.wardT,hero.wardHP,hero.wardMax=60,22*power,22*power G.sound('spell_ward')
  elseif id=='swift' then hero.swift=40 G.sound('spell_swift')
  elseif id=='cure' then hero.poison=nil G.sound('heal') G.say('The poison leaves you.')
  elseif id=='blink' and hero.wings then G.skyBlink(hero)
  elseif id=='blink' then
    G.burst(hero.x,hero.y,hero.z+12,14,200,150,255,2)
    for k=24,2,-1 do
      local x,y=hero.x+hero.fx*k*.25,hero.y+hero.fy*k*.25
      local land=World.clear(x,y,.3)
      if (land or hero.boat and World.clear(x,y,.3,true)) and World.sight(hero.x,hero.y,x,y) then
        -- A hero who blinks to the land leaves the boat behind.
        if land and hero.boat then moor() hero.boat=nil end
        hero.x,hero.y=x,y break
      end
    end
    hero.z=World.z(hero.x,hero.y) hero.roll,hero.rollT=.15,nil hero.rollX,hero.rollY=0,0
    G.burst(hero.x,hero.y,hero.z+12,14,200,150,255,2) G.sound('blink')
  elseif id=='thorns' or id=='storm' or id=='rime' then
    local n,range=0,id=='storm' and 7 or 4
    for _,m in ipairs(G.mobs) do
      local x,y=touch(m,hero.x,hero.y)
      if n<(id=='storm' and 5 or 12) and not m.dead and not m.pet and not m.npc and (threat(m)) and sqrt((x-hero.x)^2+(y-hero.y)^2)<=range+(m.wide or 0) and reaches(id,m) then
        n=n+1
        if id=='thorns' then m.root,m.bind=5,1 G.burst(x,y,m.z+4,10,110,200,90,1.2,{up=26}) G.hurt(m,6*power,hero,{magic=true})
        else
          if id=='storm' then G.burst(x,y,m.z+30,18,170,205,255,1.4,{up=60}) else G.burst(x,y,m.z+10,14,160,230,255,1.8) end
          G.hurt(m,(s.dmg[1]+rnd()*(s.dmg[2]-s.dmg[1]))*power,hero,{magic=true,cold=id=='rime' and 4 or nil})
          if id=='rime' then m.slow=5 end
        end
      end
    end
    if id=='storm' then G.flash=.25 end
    G.sound(id=='storm' and 'thunder' or 'spell_'..id)
  elseif id=='homeward' then
    local w=G.way G.way=nil
    if w then G.travel(w.place.x,w.place.y) G.say('You arrive at '..w.place.name..'.') else local t=G.nearestTown() G.travel(t.x+3,t.y+5) end
  elseif id=='bind' and G.count('rune')>0 then require('more.runes.core').mark()
  elseif id=='bind' then
    for _,it in ipairs(hero.pack) do if it.id=='waystone' and not it.place then it.place={x=hero.x,y=hero.y,name=G.where..' '..(rnd(10,99))} G.say('The waystone holds '..it.place.name..'.','ffda48') G.sound('spell') return end end
    for _,it in ipairs(hero.pack) do if it.id=='waystone' then it.place={x=hero.x,y=hero.y,name=G.where..' '..(rnd(10,99))} G.say('The waystone now holds '..it.place.name..'.','ffda48') G.sound('spell') return end end
  elseif id=='wisp' then
    for i=#G.mobs,1,-1 do if G.mobs[i].summon then table.remove(G.mobs,i) end end
    local x,y=G.place(hero.x+1,hero.y) local m=G.spawn('wisp',x,y,{side='ally',fighter=true,pet={},summon=70+hero.skills.sorcery*.6}) m.pet=nil m.follow=true m.hp,m.max=70*power,70*power G.sound('spell')
  elseif id=='archway' then G.open('arches')
  elseif s.done then s.done() end
end

-- Hero update --------------------------------------------------------------
function G.poisonTick(e,dt)
  if not e.poison then e.poisonT=0 return end
  if (e.poisonT or 0)>0 then
    e.poisonT=e.poisonT-dt e.poisonN=(e.poisonN or 0)+dt
    if e.poisonN>=1 then e.poisonN=0 if e==hero then G.hurt(e,e.poison,nil,{pure=true,magic=true}) else drain(e,e.poison,'a9d24a',120,190,50) end end
    if e.poisonT<=0 then e.poison,e.poisonT=nil,0 end
  end
end
local function gatherStep(dt)
  local a=hero.gather
  if not a then return end
  a.t=a.t-dt
  if a.t<=0 then
    a.lead,hero.nextBlow=nil,G.time+a.time
    if a.fn(a) then a.t=a.time else hero.gather=nil end
  end
end
function G.updateHero(dt,ix,iy)
  local h=hero
  h.cool=max(0,h.cool-dt)
  h.flash=max(0,(h.flash or 0)-dt)
  h.slow=max(0,(h.slow or 0)-dt)
  h.root,h.stun=max(0,(h.root or 0)-dt),max(0,(h.stun or 0)-dt)
  h.wordsT=max(0,(h.wordsT or 0)-dt)
  h.pose=max(0,(h.pose or 0)-dt)
  h.play=h.play+dt
  if h.lamp then h.lamp=h.lamp-dt end if h.wardT then h.wardT=h.wardT-dt end if h.swift then h.swift=h.swift-dt end if h.night then h.night=h.night-dt end
  if h.boost then h.boost.t=h.boost.t-dt if h.boost.t<=0 then h.boost=nil G.recalc() end end
  if not h.shade then G.poisonTick(h,dt) end
  if not h.shade then G.woundTick(h,dt) end
  -- The poison or the wound can end the life of the hero in this moment.
  if not h.shade then
    G.quiet=G.quiet+dt
    local calm=G.quiet>5 and 1 or .25
    -- Below a quarter of the health, the hero breathes hard in a fight.
    if h.hp<h.max*.25 and G.quiet<9 then h.pantT=(h.pantT or 1.2)-dt if h.pantT<=0 then h.pantT=G.cry('low') and 4+chance()*2 or .4 end else h.pantT=nil end
    if (h.poisonT or 0)<=0 then h.hp=min(h.max,h.hp+dt*(.35+(h.sum.regen or 0)*.4+(h.fed or 0)*.02)*(.4+calm)) end
    h.fed=max(0,(h.fed or 0)-dt*.5)
    h.stam=min(h.maxStam,h.stam+dt*((h.cool>0 or (h.roll or 0)>0 or h.dash) and 3 or 13)*(1+(h.worn.breath or 0)/100))
    h.mana=min(h.maxMana,h.mana+dt*(.5+h.stat.wit*.012+h.skills.focus*.022)*(.5+calm*.8)*(1+(h.worn.flow or 0)/100))
    if h.mana<h.maxMana*.95 and rnd()<dt*.5 then G.train('focus',h.skills.focus+5,.6) end
    if h.bandage then
      h.bandage=h.bandage-dt
      if h.bandage<=0 then h.bandage=nil G.heal(G.binding()) if h.poison and rnd()*100<h.skills.healing then h.poison,h.poisonT=nil,0 G.say('You draw out the poison.') end G.train('healing',30+h.skills.healing*.6,1.5) G.sound('heal') end
    end
  end
  -- Movement.
  local speed=h.shade and 7 or 4.7+h.stat.grace*.008
  local ride=h.mount and X.mounts[h.mount]
  if ride then speed=G.ridePace(h,ride,speed,dt) end
  if (h.swift or 0)>0 then speed=speed*1.3 end
  if h.sneak then speed=speed*.52 end
  -- A steady mount carries its rider through the cold and with a heavy pack.
  if h.slow>0 and not (ride and ride.steady) then speed=speed*.55 end
  if h.load>h.maxLoad and not (ride and ride.steady) then speed=speed*.5 end
  speed=speed*(1-h.slowBy)
  if h.boat then speed=6.4 end
  if h.fling then
    -- The hero falls 1.5 tiles from the saddle to the ground.
    local f=h.fling
    local step=min(dt,.3-f.t)
    f.t=f.t+step
    World.move(h,f.x*5*step,f.y*5*step,.26)
    local u=f.t/.3
    h.hop=14*(1-u)+sin(u*pi)*9
    if f.t>=.2999 then h.fling,h.hop=nil,nil G.burst(h.x,h.y,h.z+2,8,190,170,140,1.6,{up=16}) end
    ix,iy=0,0
  end
  -- On the way into the saddle or out of it, the hero cannot steer.
  if h.seat then
    if G.seatStep(h,dt) then ix,iy=0,0 end
    if not h.mount then ride=nil end
  end
  local moving=(ix~=0 or iy~=0) and h.stun<=0
  -- Change the screen direction to a world direction.
  local wx,wy=ix/32+iy/16,iy/16-ix/32
  if moving then local l=sqrt(wx*wx+wy*wy) wx,wy=wx/l,wy/l end
  -- A step, a roll, a blow or a spell ends a prayer. The hero cheers when the arm is back from the last blow.
  if h.pose>0 and (h.poseId=='kneel' or h.poseId=='sit') and (moving or h.rollX or h.swingT or h.casting) then h.pose=0 end
  if h.cheer and h.pose==0 and not (h.casting or h.swingT and h.swingAt>-.3) then h.cheer=nil if not h.shade then G.act(h,'cheer',1.8) end end
  if h.want then
    h.wantT=h.wantT-dt
    local kind,id=h.want,h.wantId
    if h.wantT<=0 then h.want=nil
    elseif not h.rollX and h.stun<=0 and (kind=='dodge' or h.cool<=0) then
      h.want=nil
      -- The player can hold another direction than at the press.
      if moving then h.fx,h.fy=wx,wy end
      if kind=='dodge' then G.dodge() elseif kind=='cast' then G.cast(id) else G.attack() end
    end
  end
  -- A swing holds the hero until just after the blow. Then the hero can turn and move on.
  local held=h.swingT and h.swingAt>-.1
  if ride then if held or h.casting then speed=speed*.88 end
  else
    if held then speed=speed*.5 elseif h.swingT then speed=speed*.85 end
    if h.casting then speed=speed*.4 end
  end
  if (h.roll or 0)>0 then h.roll=h.roll-dt end
  if h.rollX then
    -- The roll starts fast and slows down.
    local k=h.rollT and 11*(1.35-.7*(1-max(0,h.roll)/h.rollT)) or 0
    World.move(h,h.rollX*k*dt,h.rollY*k*dt,.26,h.boat)
    if h.roll<=0 then h.rollX,h.rollT=nil,nil end
  elseif ride and h.wings then G.flyStep(h,ride,moving and wx or 0,moving and wy or 0,dt)
  elseif ride then G.rideStep(h,ride,moving and wx or 0,moving and wy or 0,speed,dt)
  elseif moving and h.root>0 then
    -- Something holds the feet. The hero can turn, and a roll breaks free.
    if not held then h.fx,h.fy=wx,wy end
  elseif moving then
    local ox,oy=h.x,h.y
    World.move(h,wx*speed*dt,wy*speed*dt,.26,h.boat)
    if not held then h.fx,h.fy=wx,wy end
    local d=sqrt((h.x-ox)^2+(h.y-oy)^2)
    if d>0 then h.gather=nil h.step=(h.step or 0)+d if h.step>1.05 then h.step=0 if h.sneak then G.train('stealth',h.skills.stealth+10,.4) end end end
  end
  if moving and h.step==0 and h.load>h.maxLoad then G.train('forestry',0,0) end
  h.z=World.z(h.x,h.y)
  -- Swing and cast timers.
  if h.swingT then
    h.swingAt=h.swingAt-dt
    if not h.swung and h.swingAt<=.1 then
      h.swung=true
      local it=G.weapon()
      local d=X.items[it.id]
      G.sound(Synth.foley.swing[d.style] or 'swing')
      local s=blade(it) if s then G.sound(s) end
      -- The last blow of a row is heavy, and so is each blow with two hands.
      if h.form==(motion.forms[d.style] or 3) then G.cry('blow') elseif d.hands==2 then G.cry('blow',.4) end
    end
    if not h.struck and (h.swingAt<=0 or h.mount and h.swingAt<.24 and G.passes(h)) then h.struck=true strike() end
    if h.cool<=0 then h.swingT=nil end
  end
  if h.casting then h.casting.t=h.casting.t-dt if h.casting.t<=0 then local q=h.casting h.casting=nil h.cool=.2 G.way=q.way G.release(q.spell) end end
  gatherStep(dt)
  h.moving=moving
end

-- A breadth-first field leads creatures around walls to the hero. It covers a whole cave level, because the way around a gorge is long.
local FR,FN,field=Ways.FR,Ways.FN,Ways.field
local function updateField()
  local cx,cy=floor(hero.x),floor(hero.y)
  G.flow={x=cx-FR,y=cy-FR}
  -- A steed that comes from outside the picture needs a wide field on land too. G.wide is the time until then.
  -- During a raid the field covers the land up to the gates of the town.
  Ways.flood(cx,cy,(cy>=LAND or G.raidOn or G.time<(G.wide or 0)) and FR or 15)
end
local flowAt=-1
-- Compute the field only when a creature needs it, at most four times per second.
local function flow()
  if not G.flow or G.time-flowAt>.25 or G.time<flowAt then flowAt=G.time updateField() end
  return G.flow
end
-- The number of steps from a tile to the hero, or nil where no way leads to him.
local function steps(x,y)
  local f=flow()
  local i,j=floor(x)-f.x,floor(y)-f.y
  if i<0 or j<0 or i>=FN or j>=FN then return end
  local v=field[j*FN+i]
  return v>=0 and v or nil
end
-- A large body needs a clear circle at each step, so it finds a way of its own. The search starts at the body and goes over
-- the tiles on which it can stand. It ends at the tile with the shortest way to the target.
-- The window has a rim of RIM tiles, because a circle at its edge still touches the tiles outside.
local SR,RIM=23,2
local SN=(SR+RIM)*2+1
local from,trail,line=ffi.new('int32_t[?]',SN*SN),ffi.new('int32_t[?]',SN*SN),ffi.new('int32_t[?]',SN*SN)
local full=ffi.new('uint8_t[?]',SN*SN)
local turns=ffi.new('int32_t[8]',{1,-1,SN,-SN,SN+1,SN-1,1-SN,-SN-1})
-- The tiles that a circle in the middle of a tile touches, as steps in the window. Each radius keeps its list.
local circles={}
local function circle(r)
  local l=circles[r]
  if not l then
    l={at=ffi.new('int32_t[25]'),n=0}
    for j=-RIM,RIM do for i=-RIM,RIM do
      local u,v=max(0,abs(i)-.5),max(0,abs(j)-.5)
      if u*u+v*v<r*r then l.at[l.n]=j*SN+i l.n=l.n+1 end
    end end
    circles[r]=l
  end
  return l.at,l.n
end
-- Return the next place of the way, or nil when no better place is in reach.
local function seek(m,t)
  local r,boat,force=m.r,m.boat,m.force
  local bx,by=floor(m.x)-SR-RIM,floor(m.y)-SR-RIM
  -- The field of the hero knows the way around the walls. Another target counts the straight distance.
  local own=t==hero and not boat and flow()
  local tx,ty=t.x-bx-.5,t.y-by-.5
  -- A blocked tile takes the room from each place whose circle touches it.
  local free,at,count=World.free,circle(r)
  ffi.fill(from,SN*SN*4,255) ffi.fill(full,SN*SN)
  local block=World.block
  for y=0,SN-1 do
    -- Most tiles are open, so only the others need the exact test.
    local safe,row=by+y>=1 and by+y<D.H-1 and bx>=1 and bx+SN<W and not boat,(by+y)*W+bx
    for x=0,SN-1 do
      if (not safe or block[row+x]~=0) and not free(bx+x,by+y,boat,force) then
        local k=y*SN+x
        for i=0,count-1 do local q=k+at[i] if q>=0 and q<SN*SN then full[q]=1 end end
      end
    end
  end
  local a,b=0,0
  for y=SR+RIM-1,SR+RIM+1 do for x=SR+RIM-1,SR+RIM+1 do
    local k=y*SN+x
    if full[k]==0 and World.way(m.x,m.y,bx+x+.5,by+y+.5,r,boat,force) then from[k]=k line[b]=k b=b+1 end
  end end
  -- The first tile from which the body can strike ends the search. Without such a tile, the closest one is the goal.
  local far=max(.6,m.arm+m.edge+(t.edge or .26)-.6)^2
  local best,goal=1e9
  local low,high=RIM,SN-1-RIM
  while a<b do
    local k=line[a] a=a+1
    local x,y=k%SN,floor(k/SN)
    local v=(x-tx)^2+(y-ty)^2
    if v<far and World.sight(bx+x+.5,by+y+.5,t.x,t.y) then goal=k break end
    if own then
      local i,j=x+bx-own.x,y+by-own.y
      local steps=i>=0 and j>=0 and i<FN and j<FN and field[j*FN+i] or -1
      v=steps<0 and 1e6+v or steps
    end
    if v<best then best,goal=v,k end
    if x>low and y>low and x<high and y<high then
      for i=0,7 do
        local q=k+turns[i]
        -- A step across a corner needs room on both sides.
        if from[q]<0 and full[q]==0 and (i<4 or full[y*SN+q%SN]==0 and full[floor(q/SN)*SN+x]==0) then from[q]=k line[b]=q b=b+1 end
      end
    end
  end
  if not goal then return end
  local n=0
  while from[goal]~=goal do trail[n]=goal n=n+1 goal=from[goal] end
  if n==0 then
    -- The goal is the tile below the body or one beside it. Its middle is the last step of the way.
    local x,y=bx+goal%SN+.5,by+floor(goal/SN)+.5
    if (x-m.x)^2+(y-m.y)^2>.02 then return x,y end
    return
  end
  -- Go straight to the farthest tile of the way that a straight line reaches.
  for i=0,n-1,max(1,floor(n/8)) do
    local x,y=bx+trail[i]%SN+.5,by+floor(trail[i]/SN)+.5
    if World.way(m.x,m.y,x,y,r,boat,force) then return x,y end
  end
  local x,y=bx+trail[n-1]%SN+.5,by+floor(trail[n-1]/SN)+.5
  if World.way(m.x,m.y,x,y,r,boat,force) then return x,y end
  return bx+goal%SN+.5,by+floor(goal/SN)+.5
end
-- Return the direction in which a large body walks to a target, or nil when it already stands as close as it can.
local function stride(m,t)
  local dx,dy=t.x-m.x,t.y-m.y
  -- A tame beast walks around the trees.
  if m.pet then m.force=nil end
  if G.time>=(m.wayT or 0) or m.wayX and (m.wayX-m.x)^2+(m.wayY-m.y)^2<.03 then
    m.wayT=G.time+.3
    -- The straight way must be clear up to the place from which the body can strike.
    local k=max(0,1-(m.arm+m.edge)/max(.1,sqrt(dx*dx+dy*dy)))
    m.wayX,m.wayY,m.open=nil,nil,World.way(m.x,m.y,m.x+dx*k,m.y+dy*k,m.r,m.boat,m.force) and World.sight(m.x,m.y,t.x,t.y)
    -- A search without a result holds for 2 seconds, or until the target moves.
    if not m.open and not (G.time<(m.lostT or 0) and (m.lostX-t.x)^2+(m.lostY-t.y)^2<.4) then
      m.wayX,m.wayY=seek(m,t)
      if not m.wayX then m.lostX,m.lostY,m.lostT=t.x,t.y,G.time+2 end
    end
  end
  if m.open then return dx,dy end
  if m.wayX then return m.wayX-m.x,m.wayY-m.y end
end
local function flowStep(m,t)
  if m.r>=.5 then return stride(m,t or hero) end
  local f=flow()
  local x,y=floor(m.x)-f.x,floor(m.y)-f.y
  if x<1 or y<1 or x>=FN-1 or y>=FN-1 then return end
  local here=field[y*FN+x]
  if here<=0 then return end
  local best,bx,by=here
  for j=-1,1 do for i=-1,1 do
    local v=field[(y+j)*FN+x+i]
    if v>=0 and v<best and (i==0 or j==0 or field[y*FN+x+i]>=0 and field[(y+j)*FN+x]>=0) then best,bx,by=v,i,j end
  end end
  if bx then return f.x+x+bx+.5-m.x,f.y+y+by+.5-m.y end
end
-- A creature can see the hero across a gorge or a pool. It then follows the field around it, so m.direct stays false.
-- In a cave this way is long, so the hunt goes on for 40 seconds.
local function across(m,dt)
  m.look3=(m.look3 or 0)-dt
  if m.look3>0 then return end
  m.look3=.4
  if World.sight(m.x,m.y,hero.x,hero.y) and not World.straight(m.x,m.y,hero.x,hero.y) then
    m.direct,m.look2=false,.5
    if m.y>=LAND then m.hunt=G.time+40 end
  end
end

-- Creature behaviour -------------------------------------------------------
local walk,bolted
-- A large body is solid. It pushes a smaller one out of its circle, and the hero can still slip past. A pet leaves the people at their posts.
local function push(m,e,pace,dt)
  local dx,dy=e.x-m.x,e.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  local deep=m.r+(e.r or .26)-d
  if deep<=.05 then return end
  if d<.01 then dx,dy,d=m.fx,m.fy,1 end
  local k=min(deep,pace*dt*min(1,.3+deep*2))/d
  World.move(e,dx*k,dy*k,e.r or .26,e.boat)
  e.z=World.z(e.x,e.y)
end
local function shove(m,dt)
  if (m.lift or 0)>0 or (m.air or 0)>0 or m.jump then return end
  Crowd.shove(m,push,4,dt)
  if hostile(m,hero) and not (hero.rollX or hero.boat or hero.air or hero.fling) then push(m,hero,2.6,dt) end
end
-- Put a large body that has no room, for example after a tree grew again below it, back on clear ground.
local function rescue(m,dt)
  if World.clear(m.x,m.y,m.r,m.boat) then m.trapped=nil return end
  m.trapped=(m.trapped or 0)+dt
  if World.move(m,m.def.speed*dt,0,m.r,m.boat) then m.z=World.z(m.x,m.y) m.moving=.12
  elseif m.trapped>2 then
    local x,y,fits=G.place(m.x,m.y,m.r,m.boat)
    if not fits then m.r=.34 x,y=G.place(m.x,m.y,m.r,m.boat) end
    m.x,m.y,m.trapped=x,y,nil
  end
end
-- A great body in a fight goes through trees and boulders. def.force=false keeps them safe.
local breaker
local function broken(x,y,t)
  local z=World.z(x,y)
  G.burst(x,y,z+10,10,176,138,92,3.4,splinters)
  if t.tall then G.burst(x,y,z+34,8,104,146,64,2.6,leaves) G.topple(x,y,t,x-breaker.x,y-breaker.y) end
  if G.time>=(breaker.crashT or 0) then breaker.crashT=G.time+.22 G.sound('fallbig',breaker) G.shake=min(1,G.shake+.16) end
  G.focusT,G.flow=0,nil
end
local function trample(m,dx,dy) breaker=m World.trample(m.x+dx*.3,m.y+dy*.3,m.r+.02,broken) end
-- Return false when the body cannot move, and also when it only creeps along an obstacle for half a second. The caller then takes another way.
function walk(m,dx,dy,speed,dt)
  local l=sqrt(dx*dx+dy*dy)
  if l<.01 or (m.root or 0)>0 or (m.stun or 0)>0 then return false end
  if (m.slow or 0)>0 then speed=speed*.5 end
  dx,dy=dx/l,dy/l
  local ox,oy=m.x,m.y
  if m.force and m.target then trample(m,dx,dy) end
  local moved=World.move(m,dx*speed*dt,dy*speed*dt,m.r,m.boat)
  if not moved then
    m.side2=m.side2 or (rnd()<.5 and 1 or -1)
    moved=World.move(m,-dy*m.side2*speed*dt,dx*m.side2*speed*dt,m.r,m.boat)
    if rnd()<dt*2 then m.side2=-m.side2 end
  end
  local d=sqrt((m.x-ox)^2+(m.y-oy)^2)
  if d>0 then m.moving=.12 m.fx,m.fy=dx,dy m.z=World.z(m.x,m.y) end
  if (m.x-ox)*dx+(m.y-oy)*dy>.25*speed*dt then m.creepT=nil return true end
  m.creepT=(m.creepT or 0)+dt
  return moved and m.creepT<.5
end
G.walk=walk
-- A mount that lost its rider runs to its place and waits there.
function bolted(m,dt)
  m.bolted=m.bolted-dt
  m.target,m.wind=nil,nil
  if m.bolted<=0 then m.bolted=nil return end
  local dx,dy=m.runX-m.x,m.runY-m.y
  local s=dx*dx+dy*dy
  -- A journey of the hero takes the mount along and ends its run.
  if s>100 then m.bolted=nil return end
  if s>.2 and not walk(m,dx,dy,8.5,dt) then m.runX,m.runY=m.x,m.y end
end
-- Start a movement that the figure shows, such as roar. time is its length, and at is the moment of its blow or nil.
-- A creature stands still until the end. With the option move, it can walk on. The field hold keeps a pose, such as kneel.
-- A creature uses its voice with the movement. cries names the part for each movement.
local cries={flinch='hurt'}
for id in ('roar howl screech scream rear wake burst rattle'):gmatch('%a+') do cries[id]='call' end
for id in ('heavy sweep stomp leap pounce charge throw breath dive kick bite spit swoop grab claw raise reach root wing web cast split grow'):gmatch('%a+') do cries[id]='blow' end
G.cries=cries
function G.act(e,id,time,at,o)
  e.pose,e.poseT,e.poseAt,e.poseId,e.poseMove=time,time,at,id,o and o.move
  local part=id and cries[id] or not id and 'blow'
  if part and e.def then G.voice(e,part,1,true) end
end
-- Hold a creature in place for a special deed. The figure shows a normal blow.
local function deed(m,time,at) G.act(m,nil,time,at) end
local zoneOption={fire={magic=true,fire=6},frost={magic=true,cold=6},thorns={magic=true,poison=3},slam={}}
-- Too close for a leap, the champion springs back first, and its leap follows at once.
-- When the hero comes after it, the champion fights on and does not spring again for 3 seconds.
local function springBack(m,t,dx,dy)
  for k=0,m.sprung and -1 or 4 do
    local a=(k%2==0 and 1 or -1)*floor((k+1)/2)*.6
    local x,y=m.x-(dx*cos(a)-dy*sin(a))*2.4,m.y-(dx*sin(a)+dy*cos(a))*2.4
    if World.way(m.x,m.y,x,y,m.r,m.boat) then
      m.jump={x0=m.x,y0=m.y,x1=x,y1=y,t=0,time=.5,high=15}
      face(m,t.x,t.y) G.act(m,nil,.5)
      m.sprung,m.featT,m.flare=true,G.time+.5,.6
      return true
    end
  end
  m.sprung,m.featT=nil,G.time+3
  return false
end
-- The one more deed of a champion. Its ring burns bright until the blow, and the deed marks the ground or shows a long draw.
local function feat(m,t,d)
  local c=m.def
  local g=gap(m,t)
  local dmg=(c.lo+c.hi)*.5
  local kind=c.fire and 'fire' or c.cold and 'frost' or c.poison and 'thorns' or 'slam'
  local dx,dy=(t.x-m.x)/max(.1,d),(t.y-m.y)/max(.1,d)
  local time=.7
  if m.feat=='whirl' then
    if g>m.arm+.1 then return false end
    -- The hero has time to react and to walk out of the ring.
    local r=m.edge+min(2.2,m.arm)+.4
    time=max(.85,.3+r/4.7)
    G.kit.zone(m.x,m.y,r,time,dmg*1.2,m,kind,zoneOption[kind]) G.act(m,'sweep',time+.35,time)
  elseif not G.sees(m,t) then return false
  elseif m.feat=='wave' then
    if g>5 then return false end
    for k=1,4 do G.kit.zone(m.x+dx*(m.edge+k*1.45-.4),m.y+dy*(m.edge+k*1.45-.4),.7+k*.14,.7+k*.12,dmg*1.1,m,kind,zoneOption[kind]) end
    G.act(m,'heavy',1.15,time)
  elseif m.feat=='volley' then
    if g<1.5 then return false end
    time=.65
    m.volley=time G.act(m,nil,1.05,time)
  else
    -- A leap to the target. It lands at the distance of a normal blow, so the hero stays in view. The landing is the blow.
    local short=.8*(m.arm+m.edge+(t.edge or .26))
    if d<short+.6 then return springBack(m,t,dx,dy) end
    if d>6.5 or not World.way(m.x,m.y,t.x,t.y,m.r,m.boat) then return false end
    time=.75
    m.sprung=nil G.kit.zone(t.x,t.y,1.1,time,dmg*1.2,m,kind,zoneOption[kind])
    m.jump={x0=m.x,y0=m.y,x1=t.x-dx*short,y1=t.y-dy*short,t=0,time=time}
    G.act(m,'leap',.95,time)
  end
  face(m,t.x,t.y)
  m.featT,m.cool,m.flare=G.time+6+rnd()*2,1,time
  return true
end
-- Five shots leave after a long draw. The champion follows its target in the first half, so a step aside in the second half helps.
local ahead={}
local function volley(m,dt)
  local c,t=m.def,m.target
  m.volley=m.volley-dt
  if m.volley>.3 and t and not t.dead then face(m,t.x,t.y) end
  if m.volley>0 then return end
  m.volley=nil
  ahead.x,ahead.y,ahead.air=m.x+m.fx,m.y+m.fy,nil
  local up=t and G.aloft(t) and dist(m,t)
  if up then ahead.x,ahead.y,ahead.air=t.x,t.y,t.air end
  for k=-2,2 do
    local s=bolt(m,c.shot,ahead,false,(c.lo+c.hi)*.4,{magic=c.shot~='arrow',fire=c.fire,cold=c.cold or c.shot=='bolt_frost' and 3 or nil,poison=c.poison or c.shot=='bolt_venom' and 2 or nil,web=c.shot=='web_shot'})
    local a=atan2(s.dy,s.dx)+k*.2
    s.dx,s.dy=cos(a),sin(a)
    if c.shot=='arrow' then s.speed=10 end
  end
  G.sound(c.shot=='arrow' and 'shoot' or Synth.specs[c.shot] and c.shot or 'bolt',m)
end
-- A creature in a jump follows its arc to the end.
local function jump(m,dt)
  local j=m.jump
  j.t=j.t+dt
  local u=min(1,j.t/j.time)
  -- It gathers its strength in the first part.
  local k=clamp((u-.3)/.7,0,1)
  World.move(m,j.x0+(j.x1-j.x0)*k-m.x,j.y0+(j.y1-j.y0)*k-m.y,m.r,m.boat)
  m.z,m.hop=World.z(m.x,m.y),k>0 and sin(k*pi)*(j.high or 26) or 0
  if u>=1 then m.jump,m.hop=nil,nil end
end
-- The phase of a creature rises when its health falls to a limit in def.phases, such as {.66,.33}. It never goes back.
local function phase(m)
  local n=1
  for _,v in ipairs(m.def.phases) do if m.hp<=m.max*v then n=n+1 end end
  if n>(m.phase or 1) then m.phase=n G.tell('phase',m,n) end
end
-- True when the hero stands in the dark: at night, or in a cave. Where G.lightAt measures the light of a place, a lamp ends the dark too.
-- Each creature asks, so an answer counts for half a second.
local dark,darkT=false,0
function G.dark()
  if G.time>=darkT or G.time<darkT-1 then
    darkT=G.time+.5
    if G.lightAt then dark=G.lightAt(hero.x,hero.y)<(G.LIT or .5) else dark=hero.y>=LAND or G.night() end
  end
  return dark
end
-- What the gear leaves of the sight of the creature m. dim counts in the dark, veil counts for the dead, and leafy counts between trees.
-- A pack that knows the trees gives G.wooded.
local function unseen(m)
  local w=hero.worn
  return (w.dim and G.dark() and 1-w.dim/100 or 1)*(w.veil and m.def.dead and 1-w.veil/100 or 1)*(w.leafy and G.wooded and G.wooded() and 1-w.leafy/100 or 1)
end
local function detect(m)
  -- Sneaking and distance lower the chance that a creature sees the hero.
  local r=m.def.sight*unseen(m)
  if hero.sneak then
    -- A master of stealth reaches the limit without help. Clothes that hide him move the limit, so they help him too.
    local cloth=hero.worn.hide or 0
    r=r*(1-min(.85+min(.09,cloth*.002),.35+hero.skills.stealth*.005+cloth*.01))
  end
  -- A quiet mount comes closer before a creature sees its rider.
  if hero.mount and X.mounts[hero.mount].quiet then r=r*.6 end
  if m.def.shy and not m.angry then r=min(r,2.4) end
  if m.def.swim and not hero.boat then r=min(r,4) end
  if m.alert and m.alert>0 then r=r+6 end
  return r
end
-- The distance from the place of a creature to the closest part of a body.
local function far(m,q) local x,y=touch(q,m.x,m.y) return sqrt((x-m.x)^2+(y-m.y)^2) end
local function choose(m)
  local best,t=1e9
  local reach=G.reaches(m)
  if reach and hostile(m,hero) then
    local d=dist(m,hero)
    if d<=detect(m) and (m.target==hero or G.sees(m,hero)) then
      best,t=d-(m.target==hero and 1 or 0),hero
    elseif m.target==hero and not hero.sneak and (m.hunt or 0)>G.time then best,t=d,hero end
  end
  local r=m.def.sight+(m.alert and m.alert>0 and 3 or 0)
  if m.pet or m.follow or m.escort then r=7 end
  if r>0 then best,t=Crowd.nearest(m,r,best,t) end
  if (m.pet or m.follow) and not m.stay and G.target and not (G.target.dead or G.target.yield) and hero.lastHit and G.time-hero.lastHit<6 and far(m,G.target)<9 then t=G.target end
  if m.angry and not m.angry.dead and dist(m,m.angry)<12 and not (m.angry==hero and (hero.shade or not reach)) then t=m.angry end
  return t
end
-- A great foe that cannot reach the hero does not stand still below his arrows. After 5 seconds without a step or a blow
-- it goes home and heals for 12 seconds. When nobody shoots at it, it waits for 12 seconds first.
local function stuck(m)
  -- Between two blows this function does not run, so a pause means that the foe did strike.
  if G.time-(m.vainAt or -9)>.25 then m.vain,m.markX,m.markY,m.markT=0,m.x,m.y,G.time+1 end
  m.vainAt=G.time
  if G.time<m.markT then return end
  local dx,dy=m.x-m.markX,m.y-m.markY
  -- Roots hold it in place, and that is fair.
  m.vain=dx*dx+dy*dy<.3 and m.root<=0 and m.vain+1 or 0
  m.markX,m.markY,m.markT=m.x,m.y,G.time+1
  local shot=m.tagged and G.time-m.tagged<4
  if m.vain<(shot and 5 or 12) then return end
  m.vain,m.homeT,m.vainX,m.vainY,m.target,m.wayT,m.lostT=0,G.time+12,hero.x,hero.y,nil,nil,nil
  if shot then G.say(m.name..' turns away and heals its wounds.','f0c0ff') end
end
local home,healing={},{up=34,life=1,fall=6,size=3}
-- It turns back early when the hero is in reach, or after 4 seconds when the hero left his place.
local function goHome(m,dt)
  local u,v=hero.x-m.vainX,hero.y-m.vainY
  if G.time>=m.homeT or G.time>m.homeT-8 and u*u+v*v>9 or gap(m,hero)<=m.arm and World.sight(m.x,m.y,hero.x,hero.y) then m.homeT,m.wayT,m.lostT=nil,nil,nil return false end
  m.target=nil
  if m.hp<m.max then
    m.hp=min(m.max,m.hp+m.max*.06*dt)
    if rnd()<dt*14 then G.burst(m.x,m.y,m.z+m.lift+rnd()*(m.tall+30)*.7,1,150,240,130,.6+m.edge*.8,healing) end
  end
  local dx,dy=m.hx-m.x,m.hy-m.y
  if dx*dx+dy*dy>.8 then
    if m.r>=.5 then home.x,home.y=m.hx,m.hy dx,dy=stride(m,home) end
    if dx then walk(m,dx,dy,m.def.speed,dt) end
  end
  return true
end
-- The factor for the blows of a pet at the target t. The leader of a pack makes the others brave. A lord shakes off a part of each bite,
-- so no group of pets beats him without the hero.
function G.petPower(t)
  local ride=hero.mount and X.mounts[hero.mount]
  return (.8+hero.skills.taming*.006)*(ride and ride.pack or 1)*(t and t.def and t.def.lord and .66 or 1)
end
local function hitBy(m,t)
  local c=m.def
  local dmg=c.lo+rnd()*(c.hi-c.lo)
  if m.pet then dmg=dmg*G.petPower(t) end
  local o={fire=c.fire,cold=c.cold,poison=c.poison}
  if c.bleed and rnd()<.35 then o.bleed=c.bleed end
  if c.sunder and rnd()<.35 then o.sunder=c.sunder end
  if c.ignite and rnd()<.6 then o.ignite=c.ignite end
  local done=G.hurt(t,dmg,m,o)
  local d=t==hero and done>0 and not m.dead and shield()
  if d and d.spikes then G.hurt(m,d.spikes,hero,{pure=true}) end
  if c.leech and done>0 then m.hp=min(m.max,m.hp+done*c.leech) end
end
local link={}              -- The place of the link that a large body walks to.
function G.updateMob(m,dt)
  local c=m.def
  m.cool=max(0,m.cool-dt) m.flash=max(0,(m.flash or 0)-dt) m.moving=max(0,(m.moving or 0)-dt)
  m.root,m.stun,m.slow=max(0,(m.root or 0)-dt),max(0,(m.stun or 0)-dt),max(0,(m.slow or 0)-dt)
  m.wordsT=max(0,(m.wordsT or 0)-dt) m.pose=max(0,(m.pose or 0)-dt)
  if m.alert then m.alert=m.alert-dt end
  if m.ability then m.ability=m.ability-dt end
  if m.angryT then m.angryT=m.angryT-dt if m.angryT<=0 then m.angry,m.angryT=nil,nil end end
  if c.regen and m.hp<m.max then m.hp=min(m.max,m.hp+c.regen*dt) end
  if (m.pet or m.npc) and m.hp<m.max and not m.target then m.hp=min(m.max,m.hp+m.max*.02*dt) end
  if m.summon and m.follow then m.summon=m.summon-dt if m.summon<=0 then m.dead=true G.burst(m.x,m.y,m.z+12,12,150,225,255,1.4) return end end
  G.poisonTick(m,dt)
  G.woundTick(m,dt)
  if m.dead then return end
  if c.phases then phase(m) end
  if m.champion then
    -- The ring heats up fast and cools down slowly.
    m.flare=max(0,(m.flare or 0)-dt)
    m.heat=clamp((m.heat or 0)+(m.flare>0 and 6 or -2.5)*dt,0,1)
  end
  if m.meek then m.meek=m.meek-dt if m.meek<=0 then m.meek=nil end end
  if m.jump then jump(m,dt) return end
  -- A creature in the leap of a deed is above the others. It does not push them, and a stun waits for its landing.
  local leap=m.deed and m.deed.from and not m.deed.done
  if m.r>=.5 and not leap and not m.sky then rescue(m,dt) shove(m,dt) end
  if m.yield and G.kneel(m,dt) then return end
  -- A stun breaks off a blow and a deed.
  if m.stun>0 and not leap then
    m.wind=nil
    if m.deed then G.stopDeed(m) end
    -- A stun breaks off the draw.
    if m.volley then m.volley,m.flare,m.pose=nil,0,0 end
    return
  end
  -- A foe in fear runs away from the hero. A creature in the air lands first.
  if (m.fear or 0)>0 and not (m.deed and m.deed.from and not m.deed.done) then
    if m.deed then G.stopDeed(m) end
    if m.volley then m.volley,m.flare,m.pose=nil,0,0 end
    m.fear,m.wind=m.fear-dt,nil
    walk(m,m.x-hero.x,m.y-hero.y,m.def.speed*1.15,dt)
    return
  end
  if m.deed then G.stepDeed(m,dt) return end
  if m.volley then volley(m,dt) return end
  if m.bolted then bolted(m,dt) return end
  if m.steed then G.steedStep(m,dt) return end
  if m.leaves then G.depart(m,dt) return end
  if m.side=='ally' and #G.zones>0 and G.heed(m,dt) then return end
  if m.homeT and goHome(m,dt) then return end
  -- A creature with a behaviour of its own returns true when this frame needs nothing more.
  if c.update then
    -- A creature on the ground does not see a hero in the air. The rules of the packs already leave a shade alone, so he is one here.
    local blind=not hero.shade and not m.pet and not m.npc and G.aloft(hero) and not G.reaches(m)
    if blind then hero.shade=true end
    local done=c.update(m,dt)
    if blind then hero.shade=nil end
    if done then return end
  end
  -- Finish a swing that has started.
  if m.wind then
    m.wind=m.wind-dt
    if m.wind<=0 then
      m.wind=nil m.after=motion.recovery m.cool=c.time*(m.slow>0 and 1 or .55)
      local t=m.target
      if not c.shot then if (c.fire or 0)>3 then G.sound('blade_fire',m) elseif (c.cold or 0)>3 then G.sound('blade_frost',m) end end
      if t and not t.dead then
        if c.shot and not (c.shot=='web_shot' and rnd()<.4) then
          local s=bolt(m,c.shot,t,m.side=='ally',c.lo+rnd()*(c.hi-c.lo),{magic=c.shot~='arrow',fire=c.fire,cold=c.cold or c.shot=='bolt_frost' and 3 or nil,poison=c.poison or c.shot=='bolt_venom' and 2 or nil,web=c.shot=='web_shot'})
          s.sprite=c.shot if c.shot=='arrow' then s.speed=11 end G.sound(c.shot=='arrow' and 'shoot' or Synth.specs[c.shot] and c.shot or 'bolt',m)
        elseif gap(m,t)<=m.arm+.55 and not G.aloft(t) then hitBy(m,t) end
      end
    end
    return
  end
  m.after=max(0,(m.after or 0)-dt)
  -- On the way around a gorge the creature can be far from the hero. The hunt goes on until the hero sneaks away.
  if m.hunt and not m.target then
    if m.hunt>G.time and not hero.sneak and hostile(m,hero) and G.reaches(m) then m.target=hero else m.hunt=nil end
  end
  m.think=m.think-dt
  if m.think<=0 then
    m.think=.25+rnd()*.2
    local old=m.target
    m.target=choose(m)
    -- An arrow or a blow can make the hero the target before the creature sees him.
    if m.target==hero and not m.pet and (old~=hero or not m.met) then
      m.alert=6
      -- A large creature can roar when it sees the hero for the first time. A lord always does. It stands still until the end.
      local first=not m.met and (c.lord or (c.size or 2)>=3)
      m.met=true
      if m.champion and not m.known then
        -- A champion names itself before its first fight.
        m.known,m.featT=true,G.time+2.5
        G.say(m.name..' challenges you!','ffb46a') G.act(m,'roar',.9) face(m,hero.x,hero.y)
      elseif first and (c.lord or rnd()<.35) then face(m,hero.x,hero.y) G.act(m,'roar',1.1)
      -- The others call. In a crowd a creature waits for its turn, at most 4 times.
      else m.hail=((c.size or 2)>2 or c.lord or chance()<.6) and 4 or nil end
    elseif m.target and not old then
      if m.npc then G.voice(m,'call',.8) elseif m.pet then G.voice(m,'blow',.7) end
    end
    if m.hail then m.hail=m.target==hero and not G.voice(m,'call') and m.hail>1 and m.hail-1 or nil end
  end
  local t=m.target
  if t and (t.dead or t==hero and hero.shade) then t,m.target=nil,nil end
  local busy=m.after>0 or m.pose>0 and not m.poseMove
  if t and m.side=='prey' and not m.angry then t=nil end
  if t and m.side=='prey' and (c.size or 2)<3 then
    -- Small prey runs away.
    walk(m,m.x-t.x,m.y-t.y,c.speed,dt)
  elseif t and not busy then
    local d=dist(m,t)
    -- A creature bites the closest link of a wyrm. The mark of a deed lies at its place.
    local tx,ty=touch(t,m.x,m.y)
    if m.pet and m.stay and gap(m,t)>m.arm+.14 then t=nil
    elseif m.feat and m.cool<=0 and G.time>=m.featT and (m.feat=='volley' or not G.aloft(t)) and feat(m,t,d) then
    elseif m.cool<=0 and G.wantDeed(m,t,d,dt) then
    elseif gap(m,t)<=m.arm and (c.reach<3 and m.wide==0 or G.aloft(m) or G.aloft(t) or World.sight(m.x,m.y,tx,ty)) then
      if m.cool<=0 then face(m,tx,ty) m.wind=c.time*motion.wind if chance()<.3 then G.voice(m,'blow',.75) end
      elseif c.reach>4 and d<3 then walk(m,m.x-tx,m.y-ty,c.speed*.8,dt)
      else face(m,tx,ty) end
    else
      if t==hero and not m.boat then across(m,dt) end
      local dx,dy=tx-m.x,ty-m.y
      local pace=c.speed
      if m.r>=.5 then
        -- A large body that can come no closer waits and looks at its target.
        if t.links then link.x,link.y=tx,ty end
        local a,b=stride(m,t.links and link or t)
        if a then dx,dy=a,b else dx,dy=0,0 face(m,tx,ty) end
        -- Between two trees only the middle of a tile has room for the body. It stops there and does not tremble around the place.
        if a and not m.open then pace=min(pace,sqrt(a*a+b*b)/dt) end
      elseif t==hero and not m.boat and d>1.6 and not (d<9 and m.straight) then
        m.look2=(m.look2 or 0)-dt
        -- The next step must be clear for the whole body. Otherwise the creature trembles at a corner.
        if m.look2<=0 then m.look2=.4 m.direct=World.sight(m.x,m.y,t.x,t.y) and World.way(m.x,m.y,m.x+dx/d,m.y+dy/d,m.r) end
        if not m.direct then local a,b=flowStep(m) if a then dx,dy=a,b end end
      end
      -- Spread out around the target.
      dx,dy=Crowd.apart(m,dx,dy)
      if dx~=0 or dy~=0 then walk(m,dx,dy,pace,dt) end
      if t==hero and not m.pet and (m.wide>0 or m.boss or c.lord) then stuck(m) end
      if (t.links and far(m,t) or d)>c.sight+8 and not m.pet then m.target=nil end
    end
  elseif not busy then
    -- Nobody on the ground follows a flyer. His pets come when he lands.
    local f=(m.pet and not m.stay or m.follow or m.escort) and not hero.wings and hero
    if f then
      local d=dist(m,f)
      if d>16 then local x,y=G.place(f.x+1,f.y+1,m.r) m.x,m.y=x,y m.z=World.z(x,y)
      elseif d-m.wide>2.2 then
        local dx,dy=f.x-m.x,f.y-m.y
        local a,b=flowStep(m) if a and d>3 then dx,dy=a,b end
        walk(m,dx,dy,max(c.speed,d>5 and 7.5 or 4.6),dt)
      end
    elseif m.seek and flowStep(m) then
      -- A raider from the gate of a town goes around the walls to the hero until he sees a foe.
      local a,b=flowStep(m)
      walk(m,a,b,c.speed*.7,dt)
    else
      m.ai=m.ai-dt
      if c.side=='prey' and not hero.sneak and not hero.shade and (c.id=='deer' or c.id=='stag' or c.id=='rabbit') and not (hero.mount and X.mounts[hero.mount].gentle) and dist(m,hero)<4 and not G.aloft(hero) then m.wx,m.wy,m.ai=m.x+(m.x-hero.x)*2,m.y+(m.y-hero.y)*2,1.2 m.run=true end
      if m.ai<=0 then
        m.ai=m.npc and 1.5+rnd()*4 or 8 m.run=nil
        local roam=m.npc and (m.npc.roam or 0) or 5
        if m.npc and m.npc.role=='adventurer' and rnd()<.12 then speak(m,pick(X.talk.adventurer)) end
        if roam>0 then local r=min(roam,7) m.wx,m.wy=m.x+rnd(-r,r),m.y+rnd(-r,r) if (m.wx-m.hx)^2+(m.wy-m.hy)^2>roam*roam then m.wx,m.wy=m.hx+rnd(-1,1),m.hy+rnd(-1,1) end
          -- Townsfolk stay on the ground they know. A person who had to leave a post goes back to it.
        elseif m.npc and (m.x-m.hx)^2+(m.y-m.hy)^2>.6 then m.wx,m.wy=m.hx,m.hy
        else m.wx=nil end
      end
      if m.wx then
        local dx,dy=m.wx-m.x,m.wy-m.y
        -- An animal that grazes walks slowly.
        -- run is true for the full speed, or a speed in tiles for one second.
        local speed=m.run and (m.run==true and c.speed or m.run) or min(c.speed*.42,c.side=='prey' and 1.1 or 9)
        local far=sqrt(dx*dx+dy*dy)
        if far<.55 or not walk(m,dx,dy,speed,dt) or not (m.npc or m.run) and sqrt((m.wx-m.x)^2+(m.wy-m.y)^2)>far-.3*speed*dt then
          m.wx=nil
          -- A creature rests after a walk and in front of an obstacle, so that its small movements have time to show.
          if not m.npc then m.ai=3+rnd()*6 end
        end
      end
    end
  end
end

-- Shots, marks, floats and particles ----------------------------------------
-- A shot flies to the link that it started for. When this link is below the ground, the shot turns to the closest one.
local function goal(s)
  local t,i=s.target,s.link
  local l=t.links
  if not l then return t.x,t.y end
  if not i or l[i*3+2]<=-2 then
    local x,y,_,k=touch(t,s.x,s.y)
    s.link=k
    return x,y
  end
  return l[i*3],l[i*3+1]
end
-- Tell if a shot has the height of a body. A shot passes below a flyer, and the shot of a flyer passes above the ground.
local function level(s,m) return m==s.target or abs((m.air or 0)-(s.up or 0))<34 end
G.meets=level
function G.updateShots(dt)
  for i=#G.shots,1,-1 do
    local s=G.shots[i]
    -- The death of the hero removes all shots.
    if not s then break end
    s.life=s.life-dt
    if s.target and not s.target.dead then
      local x,y=goal(s)
      local dx,dy=x-s.x,y-s.y
      local l=sqrt(dx*dx+dy*dy)
      if l>.2 then s.dx,s.dy=dx/l,dy/l end
      -- The picture of the shot rises to a target in the air and arrives with it.
      if s.sky then s.climb=(World.z(s.target.x,s.target.y)+(s.target.air or 0)-s.alt)/max(.3,l)
      else s.up=(s.up or 0)+((s.target.air or 0)-(s.up or 0))*min(1,s.speed*dt/max(.1,l)) end
    end
    s.x,s.y=s.x+s.dx*s.speed*dt,s.y+s.dy*s.speed*dt
    local gone=s.life<=0
    if s.sky then
      s.alt=s.alt+s.climb*s.speed*dt
      s.up=s.alt-World.z(s.x,s.y)
      s.z=s.alt+16
      if s.up<-8 then gone=true end
    end
    local i2=World.at(s.x,s.y)
    local th=World.thing[i2]
    if not s.sky and th>0 and World.solid[th]==1 and World.low[th]==0 and (D.things[th].wall or D.things[th].tall) then gone=true end
    -- Fire burns the webs on its way.
    local hot=s.hot or s.o and s.o.fire
    if hot and th>0 and D.things[th].web and (s.up or 0)<20 then G.tell('fire',s.x,s.y,.5,s.source) end
    local hit,link
    if not s.friend and hostile(s.source,hero) and (hero.x-s.x)^2+(hero.y-s.y)^2<.29 and (hero.roll or 0)<=0 and level(s,hero) then hit=hero end
    if not hit then hit,link=Crowd.hit(s) end
    if hit==hero and G.stops(s) then hit,gone=nil,true end
    if hit then
      gone=true
      -- A bolt of an arbalest flies on through one foe.
      if (s.through or 0)>0 then s.through,s.passed,s.target,gone=s.through-1,hit,nil,false end
      if s.o and s.o.web then hit.slow=3 if hit==hero then G.say('A web slows you.') end end
      local dmg,o=s.dmg,s.o
      if s.roll then dmg,o=s.roll(hit) end
      local copy={} for k,v in pairs(o or {}) do copy[k]=v end
      copy.arrow,copy.sky=s.sprite=='arrow' or nil,s.sky
      copy.link=hit~=hero and link or nil
      if s.source==hero then hero.lastHit=G.time end
      G.hurt(hit,dmg,s.source,copy)
      if s.stun and not hit.dead and rnd()<s.stun then hit.stun=.9 G.word(hit,'Stun','65faff') end
      -- A pack can give an arrow of the hero one more effect in the moment shoot.
      if s.land and hit~=hero then s.land(hit,s) end
      -- A creature may carry an arrow that struck it.
      if s.source==hero and s.sprite=='arrow' and hit~=hero and rnd()<.5 then hit.arrows=(hit.arrows or 0)+1 end
      if s.burst then for _,m in ipairs(G.mobs) do local x,y,_,i=touch(m,s.x,s.y) if m~=hit and not m.dead and threat(m) and (x-s.x)^2+(y-s.y)^2<(s.burst+(m.wide or 0))^2 then G.hurt(m,dmg*.6,s.source,{magic=true,fire=3,link=i}) end end G.burst(s.x,s.y,s.z-6,24,255,150,60,3.4) G.sound('boom') end
    elseif gone and s.sprite=='arrow' and s.friend and rnd()<.6 and not (s.sky and not World.free(s.x-s.dx*.5,s.y-s.dy*.5)) then G.bodies[#G.bodies+1]={body=true,x=s.x-s.dx*.5,y=s.y-s.dy*.5,z=World.z(s.x,s.y),icon='i_arrows',t=60,name='Arrow',items={G.item('arrow')},tall=-10,lift=0,small=true} end
    if s.light and rnd()<dt*40 then G.burst(s.x,s.y,s.z,1,s.light[1],s.light[2],s.light[3],.3,{up=6,life=.3,fall=10}) end
    if gone then table.remove(G.shots,i) G.tell('shot',s,hit) if hot then G.tell('fire',s.x,s.y,s.burst or .8,s.source) end end
  end
  G.updateMarks(dt)
  for i=#G.floats,1,-1 do local f=G.floats[i] f.t=f.t+dt if f.t>1 then table.remove(G.floats,i) end end
  updateFalls(dt)
  local parts=G.particles
  for i=#parts,1,-1 do
    local p=parts[i]
    p.t=p.t+dt
    if p.t>p.life then parts[i]=parts[#parts] parts[#parts]=nil pool[#pool+1]=p
    else
      p.x,p.y,p.z,p.vz=p.x+p.vx*dt,p.y+p.vy*dt,p.z+p.vz*dt,p.vz-p.fall*dt
      if p.form>0 then Sheds.move(p,dt,#parts>140) else p.a=255*(1-p.t/p.life) end
    end
  end
end

-- The world clock, weather and events ---------------------------------------
G.DAY=Sky.DAY
function G.hour() return (G.clock/60)%24 end
function G.night() return Sky.night(G.clock) end
function G.ambient(out)
  if hero.y>=LAND then
    -- A level can have a light of its own. A place without a level takes the light of the first cave.
    local d,l=World.level(hero.x,hero.y)
    d=d or P.dungeons[1]
    local dark=l and d.levels[l].dark or d.dark
    local k=(hero.night or 0)>0 and .3 or 0
    out[1],out[2],out[3]=dark[1]+k+.09,dark[2]+k+.09,dark[3]+k+.1 return
  end
  Sky.light(G.clock,G.weather,out)
  -- An event can colour the sky: red, green, blue and its strength from 0 to 1.
  local q=G.veil
  if q and q[4]>0 then for i=1,3 do out[i]=out[i]+(q[i]-out[i])*q[4] end end
  if (hero.night or 0)>0 then for i=1,3 do out[i]=min(1,out[i]+.35) end end
  if G.flash>0 then out[1],out[2],out[3]=1,1,1 end
end
local function weather(dt)
  local w=G.weather
  local text=Sky.update(w,dt,World.land(hero.x,hero.y))
  if hero.y>=LAND then G.thunder=nil return end
  if text then G.say(text,'b4c4ea') end
  -- The thunder comes a moment after its lightning.
  if G.thunder then G.thunder=G.thunder-dt if G.thunder<=0 then G.thunder=nil G.sound('thunder') end end
  if w.show=='rain' and w.power>1.4 and not G.thunder and rnd()<dt*.12 then G.flash,G.thunder=.12,.15+rnd()*1.3 end
end
G.raiders={}               -- The packs add the raiders of their towns here.
function G.raid(force)
  -- Raiders attack the town where the hero stands.
  if hero.wings then return false end
  local r=World.region[World.at(hero.x,hero.y)]
  if r<=100 or r>200 then return false end
  local t=P.towns[r-100]
  local a=rnd()*2*pi
  local kinds=({[1]={'orc','orc_archer','orc'},[2]={'orc','ogre','orc_shaman'},[3]={'drowned','skeleton','skeleton_archer'},[4]={'skeleton','frost_wolf','skeleton_archer'},[5]={'imp','ember_slime','orc'},[6]={'wolf','spider','orc'},[7]={'bandit','brigand','bandit'},[8]={'bandit','orc','brigand'}})[r-100] or G.raiders[r-100] or t.raiders
  if not kinds then return false end
  local n=0
  -- A town behind a wall or above water has entries. The raiders come through one that is not beside the hero. Within 28 tiles they
  -- find their way to him, so a closer entry comes before one at the far end of the town.
  local e=t.entries
  if e then
    local from,best,far=rnd(#e),nil,nil
    for k=1,#e do local q=e[(from+k)%#e+1] local d=dist({x=q[1],y=q[2]},hero) if d>9 and (not best or far>28 and d<far) then best,far=q,d end end
    e=best or e[from]
  end
  for k=1,7+floor(hero.fame/250) do
    if n>=12 then break end
    local x,y
    if e then x,y=G.place(e[1]+rnd()*5-2.5,e[2]+rnd()*5-2.5) else x,y=G.place(t.x+cos(a+k*.12)*(t.r-6),t.y+sin(a+k*.12)*(t.r-6)) end
    if dist({x=x,y=y},hero)>6 then G.spawn(pick(kinds),x,y,{alert=60,hx=t.x,hy=t.y,raid=true,seek=e and true}) n=n+1 end
  end
  G.raidOn={town=r-100,n=n}
  G.say('Raiders attack '..t.name..'!','ff6a7a') G.sound('horn')
  return true
end
-- The danger of a foe for this hero, from its largest blow through his armour. 0 is a normal foe. 1 takes half of his health with one
-- blow, and 2 takes four fifths of it. The interface gives the name of the foe another colour, so a new hero sees it in time.
function G.peril(m)
  local c,ar=m.def,hero.ar
  if not c or not c.hi or c.hi<=0 then return 0 end
  local guard=46/(46+ar*1.6)
  local worst,mean=c.hi*guard,(c.lo+c.hi)/2
  local rows=m.deeds or c.deeds
  if rows then for i=1,#rows do
    local d=rows[i]
    if d.form or d.bolts then
      local magic=d.bolts or d.kind and d.kind~='slam'
      worst=max(worst,mean*(d.dmg or 1)*(d.bolts and d.bolts.dmg or 1)*(magic and 46/(46+ar*.8) or guard)+((d.kind=='fire' or d.kind=='frost') and 6 or 0))
    end
  end end
  worst=worst/hero.max
  return worst>=.8 and 2 or worst>=.5 and 1 or 0
end
-- One hint for each kind of such a foe, when the hero can still turn around. Two hints never come together.
-- Outside, the player sees a close foe over a tree, so only a cave asks for a free line of sight there.
local perilT=0
local perilKey=setmetatable({},{__index=function(t,k) local s='peril_'..k t[k]=s return s end})
local function perils(dt)
  perilT=perilT-dt
  if perilT>0 or hero.shade or hero.wings then return end
  perilT=.5
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if (m.side=='foe' or m.side=='hunter') and m.mob and dist(m,hero)<13 and not (m.dead or m.under or m.pet or m.npc or m.secret or m.yield) and not hero.flags[perilKey[m.mob]] and G.peril(m)==2 and (not G.level and dist(m,hero)<9 or World.sight(hero.x,hero.y,m.x,m.y)) then
      hero.flags[perilKey[m.mob]]=true
      G.say('Danger: '..m.name..'. One heavy blow of this foe can end your life. Turn around, and come back later.','dca0ff') G.sound('deny')
      perilT=20
      return
    end
  end
end
-- A town pays for the raiders that fell by the hand of the hero, and the full sum for half of the band. Who ran away gets nothing.
G.on('kill',function(m,_,mine)
  local q=G.raidOn
  if q and m.raid then q.fell=(q.fell or 0)+1 if mine then q.mine=(q.mine or 0)+1 end end
end)
function G.raidEnds(q)
  local part=min(1,2*(q.mine or 0)/max(1,q.n))
  if part<=0 then
    -- A band with words of its own says them when it leaves. more/east/oni.lua has one.
    local broken=(q.fell or 0)*2>=q.n
    if broken or not q.band then G.say(broken and 'The raid is broken. The town thanks its guards.' or 'The raiders leave with what they wanted. Nobody pays you for it.','c8d8e8') end
    return
  end
  local pay=floor((120+hero.fame*.2)*part)
  hero.gold,hero.fame,hero.honour=hero.gold+pay,hero.fame+floor(15*part),hero.honour+floor(15*part)
  G.say('The raid is broken. The town pays you '..pay..' gold.','ffda48') G.sound('triumph')
end
local function events(dt)
  perils(dt)
  G.raidT=G.raidT-dt
  if G.raidT<=0 then if G.raid() then G.raidT=700+rnd(0,500) else G.raidT=30 end end
  if G.raidOn then
    local n=0 for _,m in ipairs(G.mobs) do if m.raid and not m.dead then n=n+1 end end
    if n==0 then G.raidEnds(G.raidOn) G.raidOn=nil end
  end
  G.nightT=G.nightT-dt
  if G.nightT<=0 then
    G.nightT=22+rnd()*20
    local r=World.region[World.at(hero.x,hero.y)]
    if G.night() and hero.y<LAND and r<100 and r>0 and not P.regions[r].calm and not hero.shade and not hero.wings and #G.mobs<34 then
      local a=rnd()*2*pi local x,y=hero.x+cos(a)*15,hero.y+sin(a)*15
      if World.clear(x,y,.4) then for _=1,rnd(1,2) do G.wild(G.spawn(pick(P.regions[r].danger>2 and {'wraith','skeleton','drowned','skeleton_archer'} or {'skeleton','wolf','bat','drowned'}),x+rnd()-.5,y+rnd()-.5,{alert=10})) end end
    end
  end
  G.chatT=G.chatT-dt
  if G.chatT<=0 then
    G.chatT=4+rnd()*6
    local list={}
    local here=hero.wings and 0 or World.build[World.at(hero.x,hero.y)]
    for _,m in ipairs(G.mobs) do
      -- The field talk names other lines than those of the role.
      if m.npc and X.talk[m.talk or m.npc.role] and dist(m,hero)<10 and (m.wordsT or 0)<=0
        and World.build[World.at(m.x,m.y)]==here then list[#list+1]=m end
    end
    if #list>0 then local m=pick(list) speak(m,pick(X.talk[m.talk or m.npc.role])) end
  end
  -- An animal at rest calls from time to time, and wolves howl in the night. A shy one stays silent.
  G.restT=G.restT-dt
  if G.restT<=0 then
    G.restT=5+chance()*8
    local best,near=nil,1e9
    for _,m in ipairs(G.mobs) do
      if not m.target and not m.pet and (m.def.side=='prey' or m.def.side=='hunter' and G.night()) and not family(m).shy then
        local d=dist(m,hero)*(.4+chance())
        if d<near then best,near=m,d end
      end
    end
    if best then G.voice(best,'call',.55) end
  end
end

-- Return the lord or the boss whose bar shows at the top: the closest one that fights near the hero.
-- The first sight writes the boss into the journal, and a line tells when a fallen boss is back.
local function watch()
  for id,b in pairs(hero.bosses) do
    if b.n>0 and not b.told and hero.play>=b.back then
      b.told=true
      local c=X.creatures[id]
      if c then G.say(c.boss and c.boss.again or (c.boss and c.boss.name or c.name)..' is back in its lair.','f0c0ff') end
    end
  end
  if hero.shade then return end
  local best,t=20
  for _,m in ipairs(G.mobs) do
    -- m.secret marks a boss that still hides, such as a hill that sleeps.
    if (m.boss or m.def.lord) and not m.dead and not m.pet and not m.secret then
      local d=gap(hero,m)
      local fights=m.target==hero or m==G.target or m.tagged and G.time-m.tagged<12
      -- The bar stays until the hero is well away.
      if d<best and (fights or not hero.wings and d<(m==G.boss and 11 or 7) and World.sight(m.x,m.y,hero.x,hero.y)) then best,t=d-(m==G.boss and 2 or 0),m end
    end
  end
  if t and t.boss and not hero.bosses[t.mob] then hero.bosses[t.mob]={n=0,back=0} end
  if t and t~=G.boss then G.tell('boss',t) end
  return t
end
function G.update(dt,ix,iy)
  G.time=G.time+dt
  G.clock=G.clock+dt*1.5
  G.shake=max(0,G.shake-dt*2.4) G.fade=max(0,G.fade-dt*2.2) G.flash=max(0,G.flash-dt)
  G.updateHero(dt,ix,iy)
  Crowd.step(dt)
  for i=#G.bodies,1,-1 do local b=G.bodies[i] b.t,b.age=b.t-dt,(b.age or 9)+dt if b.t<=0 or b.empty and b.t<100 then if b.empty and b.t>6 then b.t=6 end if b.t<=0 then table.remove(G.bodies,i) elseif b.t<3 then b.alpha=floor(85*b.t) end end end
  G.updateShots(dt)
  Crowd.rest()
  World.update(dt,hero.x,hero.y,taken)
  weather(dt) events(dt)
  G.spawnT=G.spawnT-dt
  if G.spawnT<=0 then G.spawnT=.6 G.populate() G.visit() end
  if G.whereT then G.whereT=G.whereT-dt if G.whereT<=0 then G.whereT=nil end end
  G.focusT=G.focusT-dt
  if G.focusT<=0 then G.focusT=.1 if G.findFocus then G.findFocus() end end
  if G.target and (G.target.dead or gap(hero,G.target)>11.5) then G.target=nil end
  G.bossT=(G.bossT or 0)-dt
  if G.bossT<=0 or G.boss and G.boss.dead then G.bossT=.2 G.boss=watch() end
  G.tell('update',dt)
end
G.kit={pick=pick,clamp=clamp,dist=dist,gap=gap,place=G.place,speak=speak,face=face,hostile=hostile,threat=threat,walk=walk,flowStep=flowStep,steps=steps,deed=deed,bolt=bolt,hitBy=hitBy}
require 'blows'(G,G.kit)
require 'taming'(G,G.kit)
require 'riding'(G,G.kit)
require('more').each('game',G,G.kit)
return G
