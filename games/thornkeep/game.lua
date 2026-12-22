-- The simulation: hero, creatures, combat, magic, loot and travel. This module draws nothing.
local ffi=require 'ffi'
local D,X,World=require 'defs',require 'data',require 'world'
local motion,Sky=require 'motion',require 'sky'
local G={}
local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local W,LAND=D.W,D.LAND
local P=World.places
G.look=function(name) return name end      -- The renderer replaces this.
G.sound=function() end
G.open=function() end                      -- The interface replaces this.
local function pick(t) return t[rnd(#t)] end
local function clamp(v,a,b) return v<a and a or v>b and b or v end
local function dist(a,b) local dx,dy=a.x-b.x,a.y-b.y return sqrt(dx*dx+dy*dy) end
G.dist=dist
local hero
-- Moments of the game. A pack asks for a moment with G.on('kill',fn), and G.tell calls each function in order.
local calls={}
function G.on(name,fn) local l=calls[name] if not l then l={} calls[name]=l end l[#l+1]=fn end
function G.tell(name,...) local l=calls[name] if l then for i=1,#l do l[i](...) end end end

function G.say(s,c) local l=G.log l[#l+1]={s,G.time,c or 'fff8df'} if #l>60 then table.remove(l,1) end end
function G.float(e,s,c) G.floats[#G.floats+1]={dx=(#G.floats%3-1)*11,x=e.x,y=e.y,z=(e.z or 0)+30+(e.tall or 0),s=tostring(s),c=c or 'fff8df',t=0} if #G.floats>40 then table.remove(G.floats,1) end end
local function speak(e,s) e.words,e.wordsT=s,3.6 end
G.speak=speak
-- Particles use a fixed pool to avoid garbage.
local pool={}
function G.burst(x,y,z,n,r,g,b,power,o)
  for _=1,n do
    if #G.particles>=220 then return end
    local p=table.remove(pool) or {}
    local a,q=rnd()*6.283,(.3+rnd()*.7)*(power or 2)
    p.x,p.y,p.z,p.vx,p.vy,p.vz=x,y,z,cos(a)*q,sin(a)*q,(o and o.up or 40)*(.4+rnd()*.8)
    p.r,p.g,p.b,p.t,p.life,p.size,p.fall=r,g,b,0,(o and o.life or .5)*(.6+rnd()*.6),rnd(1,o and o.size or 2),o and o.fall or 130
    G.particles[#G.particles+1]=p
  end
end
local function face(e,x,y) local dx,dy=x-e.x,y-e.y if dx*dx+dy*dy>.0001 then local l=sqrt(dx*dx+dy*dy) e.fx,e.fy=dx/l,dy/l end end
G.face=face

-- Items --------------------------------------------------------------------
function G.item(id,n,o) local it={id=id,n=n or 1} if o then for k,v in pairs(o) do it[k]=v end end return it end
function G.def(it) return X.items[it.id] end
function G.itemName(it)
  local d=X.items[it.id]
  if it.name then return it.name end
  local s=d.name
  local m=it.mat and X.metal[it.mat]
  if m and m.name~='' then s=m.name..' '..s end
  if it.q and it.q>0 then s=X.quality[it.q]..' '..s end
  if it.marks then local best for k,v in pairs(it.marks) do if not best or v/X.mark[k][4]>it.marks[best]/X.mark[best][4] or v/X.mark[k][4]==it.marks[best]/X.mark[best][4] and k<best then best=k end end if best then s=s..' '..X.mark[best][2] end end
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
  return max(d.value>0 and 1 or 0,floor(v))
end
function G.damage(it)
  local d=X.items[it.id]
  local k=(it.mat and X.metal[it.mat].dmg or 1)*(1+(it.q or 0)*.1)*(it.wear and it.wear>=100 and .5 or 1)*(1+((it.marks or {}).dmg or 0)/100)
  return d.lo*k,d.hi*k
end
function G.armour(it)
  local d=X.items[it.id]
  return d.ar*(it.mat and X.metal[it.mat].ar or 1)*(1+(it.q or 0)*.12)*(it.wear and it.wear>=100 and .4 or 1)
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
  if X.items[it.id].stack and not it.marks then for _,q in ipairs(list) do if q.id==it.id then q.n=q.n+it.n if list==hero.pack then G.weigh() end return true end end end
  if #list>=(limit or G.SLOTS) then return false end
  list[#list+1]=it
  if list==hero.pack then G.weigh() end
  return true
end
function G.give(id,n,o) return G.add(G.item(id,n,o)) end
function G.weigh()
  local w=0
  for _,it in ipairs(hero.pack) do w=w+X.items[it.id].weight*it.n end
  for _,it in pairs(hero.gear) do w=w+X.items[it.id].weight*.5 end
  hero.load=w
  hero.maxLoad=70+(hero.stat.might)*4
end
-- Make random gear for loot. Tier runs from 1 to 6.
local pools={{'dagger','scimitar','mace','axe','spear','bow','leather','cap','hood','buckler','cloth','robe','cloak','staff'},{'broadsword','scimitar','mace','axe','spear','bow','studded','helm','buckler','cloak','staff','ring','crossbow'},{'broadsword','longsword','greataxe','warhammer','pike','longbow','crossbow','ringmail','helm','kite','ring','charm','robe'},{'longsword','greataxe','warhammer','pike','longbow','crossbow','chainmail','greathelm','kite','ring','charm','runestaff'},{'longsword','greataxe','warhammer','pike','longbow','plate','greathelm','kite','ring','charm','runestaff','cloak'},{'plate','drakehelm','drakescale','longsword','greataxe','runestaff','longbow','ring','charm','kite'}}
function G.loot(tier,forced)
  tier=clamp(tier,1,6)
  local id=pick(pools[tier])
  local d=X.items[id]
  local it=G.item(id)
  if (d.kind=='weapon' or d.metal) and d.skill~='archery' and d.style~='staff' then
    local r=rnd()+tier*.045 it.mat=r>1.13 and pick{'ember','frost'} or r>.93 and 'silver' or r<.3 and 'copper' or 'iron'
  end
  local luck=(hero.sum and hero.sum.luck or 0)/100
  if rnd()<.1+tier*.03 then it.q=rnd()<.25 and 2 or 1 end
  local n=forced or d.kind=='jewel' and 1 or 0
  if rnd()<.18+tier*.07+luck then n=n+1 end if rnd()<tier*.05+luck then n=n+1 end if rnd()<tier*.025 then n=n+1 end
  if n>0 then
    it.marks={}
    for _=1,n*3 do
      if n<=0 then break end
      local m=pick(X.marks)
      local ok=false
      for _,k in ipairs(m[5]) do if k==d.kind then ok=true end end
      if ok and not it.marks[m[1]] then it.marks[m[1]]=max(1,floor(m[3]+(m[4]-m[3])*clamp((tier-1)/5*.7+rnd()*.45,0,1)+.5)) n=n-1 end
    end
    if not next(it.marks) then it.marks=nil end
  end
  return it
end

-- Hero statistics ----------------------------------------------------------
function G.recalc()
  local s={}
  for _,it in pairs(hero.gear) do for k,v in pairs(it.marks or {}) do s[k]=(s[k] or 0)+v end end
  local ar=s.ward or 0
  local slow=0
  local block=0
  for _,it in pairs(hero.gear) do
    local d=X.items[it.id]
    if d.ar then ar=ar+G.armour(it) end
    if d.mana then s.mana=(s.mana or 0)+d.mana end
    if d.slow then slow=slow+d.slow end
    if d.block then block=d.block end
    if d.power then s.power=(s.power or 0)+d.power end
  end
  hero.sum=s
  if hero.boost then s[hero.boost.stat]=(s[hero.boost.stat] or 0)+hero.boost.n end
  local st=hero.stat
  st.might,st.grace,st.wit=hero.base.might+(s.might or 0),hero.base.grace+(s.grace or 0),hero.base.wit+(s.wit or 0)
  hero.ar,hero.slowBy,hero.block=ar,slow,block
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
  G.lights,G.flow,G.spawnT,G.focusT,G.raidT,G.nightT,G.chatT=G.lights or {},nil,0,0,420,20,6
  G.weather,G.thunder=Sky.new(),nil
  G.shake,G.fade,G.flash=0,0,0
  G.target,G.focus,G.quiet=nil,nil,0
  G.live,G.jobs,G.openChests={},{},{}
  G.houses,G.boats=G.houses or {},{}
end
function G.new(calling,style)
  local c=X.callings[calling]
  hero={x=P.start[1],y=P.start[2],z=0,fx=.7,fy=.7,look=true,shadow=2,hero=true,side='hero',name=style.name,style=style,calling=c.name,
    hp=999,mana=999,stam=999,base={might=c.might,grace=c.grace,wit=c.wit},stat={might=c.might,grace=c.grace,wit=c.wit},skills={},mode={},pack={},gear={},bank={},bankGold=0,gold=120,
    fame=0,honour=0,spells={spark=true,mend=true},spell='spark',quick='bandage',arches={},towns={},story=1,seals={},quests={},done=0,kills=0,pets={},stable={},cool=0,deaths=0,play=0}
  for _,s in ipairs(X.skills) do hero.skills[s.id],hero.mode[s.id]=c.skills[s.id] or 0,'raise' end
  G.hero=hero
  G.houses={}
  G.reset()
  G.add(G.item('tome'))
  for _,id in ipairs(c.gear) do local it=G.item(id) local d=X.items[id] if (d.kind=='weapon' or d.metal) and d.style~='staff' and d.skill~='archery' then it.mat='iron' end hero.gear[d.slot]=it end
  for _,q in ipairs(c.pack) do local d=X.items[q[1]] if d.stack then G.add(G.item(q[1],q[2])) else for _=1,q[2] do G.add(G.item(q[1])) end end end
  G.recalc()
  hero.hp,hero.mana,hero.stam=hero.max,hero.maxMana,hero.maxStam
  hero.z=World.z(hero.x,hero.y)
  G.say('Welcome to Rowanmere, '..hero.name..'.','ffda48')
  G.say('The Warden waits in the hall, north of the fountain.')
  G.tell('new',hero)
  G.visit()
end

-- Travel -------------------------------------------------------------------
function G.place(x,y)
  -- Find an open spot near a point.
  for r=0,8 do for k=0,max(0,r*8-1) do
    local a=r==0 and 0 or k/(r*8)*2*pi
    local nx,ny=floor(x+cos(a)*r)+.5,floor(y+sin(a)*r)+.5
    if World.clear(nx,ny,.3) and D.floors[World.floor[World.at(nx,ny)]]~='lavapool' then return nx,ny end
  end end
  return x,y
end
function G.travel(x,y,quiet)
  local nx,ny=G.place(x,y)
  G.burst(hero.x,hero.y,hero.z+14,18,255,190,90,2)
  hero.x,hero.y,hero.z=nx,ny,World.z(nx,ny)
  hero.boat=nil
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.pet or m.escort then local a,b=G.place(nx+1,ny+1) m.x,m.y,m.target,m.path=a,b,nil,nil else G.drop(m) table.remove(G.mobs,i) end end
  for i=#G.bodies,1,-1 do if not G.bodies[i].hero then table.remove(G.bodies,i) end end
  G.shots,G.zones={},{}
  G.target,G.focus,G.flow=nil,nil,nil
  G.spawnT,G.fade=0,1
  G.jump=true
  Sky.arrive(G.weather,World.region[World.at(nx,ny)])
  G.populate(true)
  if not quiet then G.sound('travel') end
  G.burst(nx,ny,hero.z+14,18,255,190,90,2)
  G.visit()
end
function G.visit()
  local name,r=World.regionName(hero.x,hero.y)
  if name~=G.where then
    G.where=name G.whereT=3.2
    if r>100 and r<200 and not hero.towns[r-100] then hero.towns[r-100]=true G.say('You found '..name..'. '..P.towns[r-100].blurb..'.','ffda48') end
  end
  hero.found=hero.found or {}
  for i,d in ipairs(P.dungeons) do if not hero.found[i] and (d.ex-hero.x)^2+(d.ey-hero.y)^2<120 then hero.found[i]=true G.say('You found '..d.name..'.','ffda48') end end
  for i,a in ipairs(P.arches) do if not hero.arches[i] and (a.x-hero.x)^2+(a.y-hero.y)^2<30 then hero.arches[i]=true G.say('The '..a.name..' now knows you.','ffda48') G.sound('rank') end end
  G.tell('visit',r)
end
function G.enter(x,y)
  for i,d in ipairs(P.dungeons) do
    if x==d.ex and y==d.ey then
      if d.seal==6 and not hero.won then local n=0 for k=1,5 do if hero.seals[k] then n=n+1 end end if n<5 then G.say('Thorns hold the stair shut. You carry '..n..' of 5 seals.','ff6a7a') G.sound('deny') return end end
      G.travel(d.levels[1].ux+1,d.levels[1].uy+1) G.say(d.name..', level 1.') return
    end
    for l,v in ipairs(d.levels) do
      if x==v.dx and y==v.dy then G.travel(d.levels[l+1].ux+1,d.levels[l+1].uy+1) G.say(d.name..', level '..(l+1)..'.') return end
      if x==v.ux and y==v.uy then if l==1 then G.travel(d.ex,d.ey+3) else G.travel(d.levels[l-1].dx+1,d.levels[l-1].dy+1) end return end
    end
  end
end

-- Creatures ----------------------------------------------------------------
function G.spawn(id,x,y,o)
  local c=X.creatures[id]
  local a=rnd(0,7)*pi/4
  local m={mob=id,def=c,name=c.name,x=x,y=y,z=World.z(x,y),hx=x,hy=y,hp=c.hp,max=c.hp,fx=cos(a),fy=sin(a),look=G.look(c.look),side=c.side,cool=rnd(),think=rnd()*.4,ai=rnd()*3,lift=c.fly or 0,shadow=min(4,(c.size or 2)),tall=(c.size or 2)>3 and 26 or (c.size or 2)>2 and 12 or (c.size or 2)<2 and -14 or 0,r=(c.size or 2)>2 and .34 or .26,boat=c.swim}
  if c.ghost then m.alpha=170 end
  if o then for k,v in pairs(o) do m[k]=v end end
  G.mobs[#G.mobs+1]=m
  G.tell('spawn',m)
  return m
end
function G.person(p)
  local guard=p.role=='guard' or p.role=='adventurer'
  local m={npc=p,def={name=p.name,hp=guard and 320 or 90,lo=16,hi=28,ar=12,speed=guard and 3.6 or 2.4,time=1.1,reach=(p.look=='huntress' or p.look=='ranger') and 7 or p.look=='adept' and 6.5 or 1.9,sight=guard and 9 or 0,gold=0,side='ally',shot=(p.look=='huntress' or p.look=='ranger') and 'arrow' or p.look=='adept' and 'bolt_fire' or nil,xp=0,folk=true},
    name=p.name,x=p.x,y=p.y,z=World.z(p.x,p.y),hx=p.x,hy=p.y,fx=.7,fy=.7,look=G.look(p.look),side='ally',fighter=guard,cool=0,think=rnd(),ai=rnd()*4,lift=0,shadow=2,tall=0,r=.26}
  m.hp,m.max=m.def.hp,m.def.hp
  -- Face the market square before the first walk through town.
  if p.roam and p.town then
    local t=P.towns[p.town]
    face(m,t.x+.5,t.y+.5)
  end
  G.mobs[#G.mobs+1]=m
  return m
end
function G.drop(m) if m.spawner then m.spawner.alive=max(0,(m.spawner.alive or 0)-1) if m.spawner.alive==0 and not m.killed then m.spawner.ready=nil end end if m.npc then G.live[m.npc]=nil end end
-- A place with the field on has creatures only while its test is true, such as at night.
G.gates={night=function() return G.night() end,day=function() return not G.night() end}
-- Keep creatures and people only near the hero.
function G.populate(first)
  local hx,hy=hero.x,hero.y
  local under=hy>=LAND
  local lo=under and 7 or first and 9 or 15
  for _,s in ipairs(P.spawns) do
    local dx,dy=s.x+.5-hx,s.y+.5-hy
    local d=dx*dx+dy*dy
    if d<900 and d>(s.lord and first and 2 or lo*lo) and (s.alive or 0)==0 and (not s.ready or s.ready<=G.time) and not (s.lord and (hero.lords or {})[s.k]) and (s.y>=LAND)==under and (not s.on or G.gates[s.on](s)) then
      s.alive=s.n
      for _=1,s.n do
        local x,y=s.x+.5+(rnd()-.5)*s.r,s.y+.5+(rnd()-.5)*s.r
        local c=X.creatures[s.k]
        if not c.swim and not World.clear(x,y,.3) then x,y=G.place(s.x,s.y) end
        G.spawn(s.k,x,y,{spawner=s})
      end
    end
  end
  for _,p in ipairs(P.people) do
    local d=(p.x-hx)^2+(p.y-hy)^2
    if d<1000 and not G.live[p] and (p.back or 0)<=G.time then G.live[p]=G.person(p) end
  end
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if not m.pet and not m.escort and (m.x-hx)^2+(m.y-hy)^2>1800 then G.drop(m) table.remove(G.mobs,i) end end
end

local function hostile(a,b)
  local s,t=a.side,b.side
  if a.dead or b.dead then return false end
  if t=='hero' then return hero.hp>0 and not hero.shade and (s=='foe' or s=='hunter' or a.angry) end
  if s=='foe' then return t=='ally' and not b.calm end
  if s=='hunter' then return t=='prey' or t=='ally' and not b.calm end
  if s=='ally' then return a.fighter and (t=='foe' or t=='hunter') or b.angry==a end
  return a.angry==b
end
G.hostile=hostile

-- Damage -------------------------------------------------------------------
local function reward(m)
  local c=m.def
  local first=c.lord and not (hero.lords or {})[m.mob]
  hero.kills=hero.kills+1
  hero.fame=hero.fame+c.xp/12*(hero.fame>1200 and .4 or 1)
  if c.side=='foe' then hero.honour=hero.honour+c.xp/40 elseif c.side=='calm' then hero.honour=hero.honour-12 G.say('The wild remembers that.','ff6a7a') end
  for _,q in ipairs(hero.quests) do if q.kind=='hunt' and q.mob==m.mob and q.have<q.n then q.have=q.have+1 G.say(('%s: %d of %d.'):format(c.name,q.have,q.n),'65faff') if q.have==q.n then G.sound('rank') G.say('The job is done. Return to '..P.towns[q.town].name..'.','ffda48') end end end
  if first then hero.lords=hero.lords or {} hero.lords[m.mob]=true end
  return first
end
function G.lootOf(m,first)
  local c=m.def
  local items={}
  local luck=1+(hero.sum.luck or 0)/100
  if c.gold>0 then items[#items+1]=G.item('gold',max(1,floor(c.gold*(.6+rnd()*.8)*luck))) end
  for _,d in ipairs(c.drops or {}) do if rnd()<(d[4] or 1)*luck then local it=G.item(d[1],rnd(d[2],d[3])) if d[1]=='treasure_map' then it.dig=rnd(#P.digs) end items[#items+1]=it end end
  if m.arrows then items[#items+1]=G.item('arrow',m.arrows) end
  local tier=clamp(floor(sqrt(c.xp)/2.6+rnd()*1.4),1,6)
  if c.gear and rnd()<c.gear*luck then for _=1,c.gifts or 1 do items[#items+1]=G.loot(tier,c.gear==1 and 1 or 0) end end
  if c.side=='foe' and c.xp>14 and rnd()<.035*luck then items[#items+1]=G.item('treasure_map',1,{dig=rnd(#P.digs)}) end
  if c.dead and rnd()<.1 then items[#items+1]=G.item(pick{'ruby','sapphire','emerald'}) end
  if first then items[#items+1]=G.item('seal_'..c.lord) end
  return items
end
function G.kill(m,source)
  if m.dead then return end
  m.dead,m.killed=true,true
  local mine=source and (source==hero or source.pet) or m.tagged and G.time-m.tagged<20
  G.sound(m.def.size and m.def.size>3 and 'fallbig' or 'fall',m)
  G.burst(m.x,m.y,m.z+10,m.def.ghost and 20 or 9,m.def.dead and 220 or 190,m.def.dead and 210 or 40,m.def.dead and 180 or 50,1.8)
  if m.spawner then m.spawner.alive=m.spawner.alive-1 if m.spawner.alive<=0 then m.spawner.ready=G.time+m.spawner.t*(.8+rnd()*.5) end end
  if m.npc then G.live[m.npc]=nil m.npc.back=G.time+90 end
  if m.pet then G.say(m.name..' has died.','ff6a7a') for i,p in ipairs(hero.pets) do if p==m.pet then table.remove(hero.pets,i) break end end end
  if m.escort then for i,q in ipairs(hero.quests) do if q==m.escort then table.remove(hero.quests,i) G.say('You failed to protect '..m.name..'.','ff6a7a') break end end end
  local first
  if mine and m.mob then first=reward(m) end
  G.tell('kill',m,source,mine,first)
  if m.def.split then for k=-1,1,2 do local x,y=G.place(m.x+k*.7,m.y) G.spawn(m.def.split,x,y,{angry=m.angry}) end end
  -- The body takes over the figure, so the fall starts from the last pose.
  local body={body=true,x=m.x,y=m.y,z=m.z,look=m.look,figure=m.figure,fx=m.fx,fy=m.fy,age=0,drop=m.lift,t=m.def.lord and 600 or 110,name=m.name,items=(m.mob and not m.pet and mine) and G.lootOf(m,first) or {},alpha=m.alpha,tall=-8,lift=0}
  body.tint={200,185,190}
  G.bodies[#G.bodies+1]=body
  if m.def.lord and mine then
    G.say(m.name..' falls!','ffda48') G.sound('triumph') G.shake=1
    if m.def.lord==6 and not hero.won then hero.won=true hero.fame=hero.fame+800 hero.story=4 G.open('ending') end
  end
  if G.target==m then G.target=nil end
end
-- Reduce damage by armour, apply elements and return the final value.
function G.hurt(t,amount,source,o)
  o=o or {}
  if t.dead or t.hp<=0 then return 0 end
  local isHero=t==hero
  if isHero and (hero.shade or (hero.roll or 0)>0) then return 0 end
  local ar=isHero and hero.ar or t.def.ar
  if not o.pure then amount=amount*46/(46+ar*(o.magic and .8 or 1.6)) end
  local c=t.def
  if c then
    if o.fire then if c.fire then o.fire=o.fire*.2 elseif c.cold or c.id=='treant' or c.id=='blight' then o.fire=o.fire*1.7 end amount=amount+o.fire end
    if o.cold then if c.cold then o.cold=o.cold*.2 elseif c.fire then o.cold=o.cold*1.7 end amount=amount+o.cold t.slow=max(t.slow or 0,1.6) end
    if o.holy and c.dead then amount=amount*o.holy end
    if c.stone and o.skill then amount=amount*(o.skill=='hafted' and 1.35 or .8) end
    -- A creature can have a rule of its own, such as a weakness to light.
    if c.harm then amount=c.harm(t,amount,source,o) end
  else amount=amount+(o.fire or 0)+(o.cold or 0) if o.cold then hero.slow=max(hero.slow or 0,1.2) end end
  if isHero then
    if hero.block>0 and not o.magic and source and hero.cool<=.2 then
      local chance=hero.block+hero.skills.shields*.0032
      G.train('shields',source.def and min(100,sqrt(source.def.xp)*9) or 30,.6)
      if rnd()<chance then amount=amount*.2 G.float(hero,'Block','b8d0f0') G.sound('block') end
    end
    if hero.wardT and hero.wardT>0 then local k=min(hero.wardHP,amount) hero.wardHP=hero.wardHP-k amount=amount-k if hero.wardHP<=0 then hero.wardT=0 end G.burst(hero.x,hero.y,hero.z+14,5,120,180,255,2) end
    if o.pure==nil and rnd()<.05 then local slot=pick{'body','head','shield','cloak'} local g=hero.gear[slot] if g and X.items[g.id].ar then g.wear=min(100,(g.wear or 0)+1) if g.wear==100 then G.say(G.itemName(g)..' is worn out.','ff6a7a') G.recalc() end end end
  end
  amount=max(o.pure and .2 or 1,amount)
  t.hp=t.hp-amount
  t.flash=motion.flash
  -- The recoil moves the picture only. Keep collision and aim on the same tile.
  t.recoilX,t.recoilY,t.pushX,t.pushY=0,0,0,0
  if source and not o.quiet then
    local dx,dy=t.x-source.x,t.y-source.y
    local k=(o.crit and 3.5 or 2)/max(.1,sqrt(dx*dx+dy*dy))
    t.recoilX,t.recoilY=(dx-dy)*k,(dx+dy)*k*.5
  end
  if not o.quiet then G.float(t,floor(amount+.5),isHero and 'ff6a7a' or o.crit and 'ffda48' or 'fff8df') G.burst(t.x,t.y,t.z+14,o.crit and 9 or 4,t.def and t.def.dead and 230 or 200,t.def and t.def.dead and 220 or 40,t.def and t.def.dead and 200 or 50,2) end
  if source and source~=t then
    if source==hero or source.pet then t.tagged=G.time end
    if not isHero then
      if t.side=='prey' or t.side=='calm' then t.angry=source if source==hero then t.angryT=14 end
      elseif not t.target or rnd()<.25 then t.target=source end
      t.alert=6
    else
      hero.lastFoe=source
    end
  end
  if o.poison and rnd()<.35 then t.poison=max(t.poison or 0,o.poison) t.poisonT=9 if isHero then G.say('Poison burns in your blood.','9ae05a') end end
  if isHero then
    G.quiet=0
    G.shake=min(1,G.shake+amount/60) G.sound('hurt')
    if hero.casting and amount>6 and rnd()<.45-hero.skills.focus*.003 then hero.casting=nil G.say('The spell slips away.','ff6a7a') end
    if hero.hp<=0 then G.die(source) end
  elseif t.hp<=0 then G.kill(t,source) else G.sound('hit',t) end
  return amount
end
function G.die(source)
  -- The mount stays on the map beside the body.
  if hero.mount then G.ride() end
  hero.hp,hero.shade,hero.deaths=0,true,hero.deaths+1
  hero.mount,hero.sneak,hero.casting,hero.boat,hero.poison=nil,nil,nil,nil,nil
  hero.gather,hero.fishing,hero.swingT,hero.bandage=nil,nil,nil,nil
  local kept,lost={},{}
  for _,it in ipairs(hero.pack) do local k=X.items[it.id].kind if k=='key' or k=='deed' or it.id=='waystone' then kept[#kept+1]=it else lost[#lost+1]=it end end
  local gold=floor(hero.gold/2)
  if gold>0 then lost[#lost+1]=G.item('gold',gold) end
  hero.gold,hero.pack=hero.gold-gold,kept
  G.bodies[#G.bodies+1]={body=true,hero=true,x=hero.x,y=hero.y,z=hero.z,look=true,fx=hero.fx,fy=hero.fy,age=0,t=900,name='Your remains',items=lost,tall=-8,lift=0}
  hero.alpha=120
  G.target=nil G.shots={}
  G.weigh() hero.dirty=true
  G.say('You are dead.'..(source and ' '..(source.name or '')..' struck you down.' or ''),'ff6a7a')
  G.say('Find an altar or a healer to live again.')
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
local function threat(m) return hostile(m,hero) or m.angry==hero or (m.side=='foe' or m.side=='hunter') and not m.pet end
-- Choose the foe that fits the facing and the distance best.
function G.aim(range,any)
  local best,t=1e9
  for _,m in ipairs(G.mobs) do
    if not m.dead and not m.pet and not m.npc and (threat(m) or any and m.side~='ally') then
      local dx,dy=m.x-hero.x,m.y-hero.y
      local d=sqrt(dx*dx+dy*dy)
      if d<=range+(m.def.size and m.def.size>3 and .5 or 0) then
        local dot=d>.01 and (dx*hero.fx+dy*hero.fy)/d or 1
        local score=d-dot*1.6-(m==G.target and .8 or 0)+(threat(m) and 0 or 3)
        if score<best and (d<2.4 or World.sight(hero.x,hero.y,m.x,m.y)) then best,t=score,m end
      end
    end
  end
  return t
end
local function strike()
  local it=G.weapon()
  local d=X.items[it.id]
  local skill=hero.skills[d.skill]
  local lo,hi
  if it.id=='fists' then lo,hi=d.lo,d.hi else lo,hi=G.damage(it) end
  local st=hero.stat
  local power=(.7+skill*.0075)*(1+(d.skill=='archery' and st.grace or d.skill=='spears' and (st.grace+st.might)/2 or st.might)*.004)
  if d.might and st.might<d.might then power=power*.7 end
  local marks=it.marks or {}
  local metal=it.mat and X.metal[it.mat]
  local crit=.04+skill*.0008+(hero.sum.crit or 0)/100
  local hidden=hero.sneak
  local function roll(m)
    local dmg=(lo+rnd()*(hi-lo))*power
    local o={skill=d.skill,fire=((metal and metal.fire or 0)+(marks.fire or 0)),cold=((metal and metal.cold or 0)+(marks.cold or 0)),holy=metal and metal.holy}
    if o.fire==0 then o.fire=nil end if o.cold==0 then o.cold=nil end
    if rnd()<crit then dmg=dmg*1.8 o.crit=true end
    if hidden and not m.target then dmg=dmg*(1.6+hero.skills.stealth*.012)*(d.stab and 1.4 or 1) o.crit=true G.say('You strike from hiding.','c89aff') G.train('stealth',60) end
    if (hero.venom or 0)>0 then o.poison=5 hero.venom=hero.venom-1 end
    return dmg,o
  end
  hero.sneak=nil
  G.train(d.skill,G.target and min(100,sqrt(G.target.def.xp)*9) or 5,G.target and 1 or .1)
  if d.ranged then
    if not G.take('arrow',1) then G.say('You have no arrows.','ff6a7a') G.sound('deny') hero.cool=.8 return end
    local t=G.target
    local dx,dy=hero.fx,hero.fy
    if t then dx,dy=t.x-hero.x,t.y-hero.y end
    local l=max(.01,sqrt(dx*dx+dy*dy))
    G.shots[#G.shots+1]={x=hero.x+dx/l*.5,y=hero.y+dy/l*.5,z=hero.z+18,dx=dx/l,dy=dy/l,speed=15,life=d.reach/15+.15,friend=true,source=hero,roll=roll,sprite='arrow',keep=.35,target=t}
    G.sound('shoot') return
  end
  local hits=0
  local reach=d.reach
  for _,m in ipairs(G.mobs) do
    if not m.dead and not m.pet and not m.npc and (threat(m) or m==G.target) then
      local dx,dy=m.x-hero.x,m.y-hero.y
      local q=sqrt(dx*dx+dy*dy)
      local size=(m.def.size or 2)>2 and .35 or 0
      if q<=reach+size+.15 then
        local dot=q>.01 and (dx*hero.fx+dy*hero.fy)/q or 1
        if m==G.target or dot>(d.hands==2 and .1 or .55) and hits<(d.hands==2 and 4 or 2) then
          local dmg,o=roll(m)
          if m~=G.target then dmg=dmg*.6 end
          hits=hits+1 hero.lastHit=G.time
          local done=G.hurt(m,dmg,hero,o)
          local leech=(marks.leech or 0)/100
          if leech>0 then hero.hp=min(hero.max,hero.hp+done*leech) end
          if d.stun and rnd()<d.stun then m.stun=.9 G.float(m,'Stun','65faff') end
          if not m.dead and (m.def.size or 2)<4 then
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
  if hero.cool>0 or hero.rollX then want('attack') return end
  local d=X.items[G.weapon().id]
  G.target=G.aim(d.reach+(d.ranged and 0 or .7),true) or G.target
  if G.target and (G.target.dead or dist(G.target,hero)>d.reach+1.2) then G.target=nil end
  if G.target then face(hero,G.target.x,G.target.y) end
  local distance=G.target and dist(G.target,hero) or d.reach*.8
  local reach=reachPixels[d.style] or (d.id=='fists' and 17 or 27)
  hero.lunge=d.ranged and 0 or clamp(distance*16*sqrt(2)-reach,3,10)
  local time=d.time*(1-min(.45,hero.stat.grace*.0022+(hero.sum.haste or 0)/100))
  if hero.stam<4 then time=time*1.5 else hero.stam=hero.stam-(d.hands==2 and 3.2 or 2) end
  hero.cool,hero.swingT,hero.swingAt,hero.struck,hero.swung=time,time,time*motion.contact,false,d.ranged
  hero.gather,hero.want=nil,nil
end
function G.dodge()
  if hero.shade or hero.boat then return end
  if hero.mount then G.ride() return end
  if hero.rollX then want('dodge') return end
  if hero.stam<14 then G.sound('deny') return end
  hero.stam=hero.stam-14
  hero.roll,hero.rollT,hero.rollX,hero.rollY=.26,.26,hero.fx,hero.fy
  -- A roll breaks off a swing and a spell.
  hero.gather,hero.swingT,hero.casting,hero.want=nil,nil,nil,nil
  hero.cool=min(hero.cool,.05)
  G.burst(hero.x,hero.y,hero.z+2,6,200,190,170,1.5,{up=14}) G.sound('dodge')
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
  if hero.cool>0 or hero.rollX then want('cast',id) return end
  local ok,why=G.canCast(s)
  if not ok then G.say(why,'ff6a7a') G.sound('deny') return end
  if s.aim=='foe' then
    G.target=G.aim(9,false) or G.aim(9,true)
    if not G.target then G.say('No target in sight.','ff6a7a') G.sound('deny') return end
    face(hero,G.target.x,G.target.y)
  elseif s.aim=='travel' then
    local list={} for _,it in ipairs(hero.pack) do if it.place then list[#list+1]=it end end
    if #list==0 then G.say('You have no bound waystone. Homeward takes you to the nearest town.') end
    G.wayList=list
    if #list>1 and not G.way then G.open('waystones',function(it) G.way=it G.cast('homeward') end) return end
    G.way=G.way or list[1]
  elseif s.aim=='bind' then
    if G.count('waystone')==0 then G.say('You need a waystone.','ff6a7a') G.sound('deny') return end
    if hero.y>=LAND then G.say('The stone stays silent below ground.','ff6a7a') return end
  end
  hero.sneak,hero.gather,hero.want,hero.lunge=nil,nil,nil,0
  local time=.2+s.circle*.14
  hero.casting={spell=s,t=time,total=time}
  speak(hero,s.words..'!')
  G.sound('cast')
end
local function bolt(source,s,target,friend,dmg,o)
  local dx,dy=target.x-source.x,target.y-source.y
  local l=max(.01,sqrt(dx*dx+dy*dy))
  local shot={x=source.x+dx/l*.4,y=source.y+dy/l*.4,z=(source.z or 0)+16+(source.lift or 0)*.6,dx=dx/l,dy=dy/l,speed=friend and 11 or 7.5,life=friend and 1.2 or 1.6,friend=friend,source=source,dmg=dmg,o=o,sprite=s,target=friend and target or nil,light=s~='arrow' and s~='web_shot' and ({bolt_fire={255,140,60,56},bolt_frost={130,210,255,56},bolt_venom={140,230,90,48},bolt_star={255,235,170,56}})[s] or nil}
  G.shots[#G.shots+1]=shot
  return shot
end
function G.release(s)
  local fail=rnd()>G.spellChance(s)
  hero.mana=hero.mana-(fail and s.mana/2 or s.mana)
  G.train('sorcery',X.circleSkill[s.circle]+22,1.3)
  if fail then G.say('The spell fails.','ff6a7a') G.sound('fizzle') G.burst(hero.x,hero.y,hero.z+20,8,150,140,160,1.4) return end
  for _,p in ipairs(s.parts) do if rnd()>.15+hero.skills.sorcery*.004 then G.take(p[1],p[2]) end end
  local power=(.75+hero.skills.sorcery*.0085+hero.stat.wit*.004)*(1+(hero.sum.power or 0)/100)
  local id=s.id
  if s.aim=='foe' then
    local t=G.target
    if not t or t.dead then t=G.aim(10,true) end
    if t then
      local o={magic=true,fire=id=='ember' and 5 or nil,poison=s.poison}
      local shot=bolt(hero,s.bolt,t,true,(s.dmg[1]+rnd()*(s.dmg[2]-s.dmg[1]))*power,o)
      shot.burst=s.burst G.sound('bolt')
    end
  elseif id=='mend' then G.heal((16+rnd()*8)*power+hero.skills.healing*.15) G.burst(hero.x,hero.y,hero.z+12,14,130,255,160,1.6) G.sound('heal')
  elseif id=='lantern' then hero.lamp=300 G.sound('spell')
  elseif id=='ward' then hero.wardT,hero.wardHP,hero.wardMax=60,22*power,22*power G.sound('spell')
  elseif id=='swift' then hero.swift=40 G.sound('spell')
  elseif id=='cure' then hero.poison=nil G.sound('heal') G.say('The poison leaves you.')
  elseif id=='blink' then
    G.burst(hero.x,hero.y,hero.z+12,14,200,150,255,2)
    for k=24,2,-1 do local x,y=hero.x+hero.fx*k*.25,hero.y+hero.fy*k*.25 if World.clear(x,y,.3) and World.sight(hero.x,hero.y,x,y) then hero.x,hero.y=x,y break end end
    hero.z=World.z(hero.x,hero.y) hero.roll,hero.rollT=.15,nil hero.rollX,hero.rollY=0,0
    G.burst(hero.x,hero.y,hero.z+12,14,200,150,255,2) G.sound('blink')
  elseif id=='thorns' or id=='storm' or id=='rime' then
    local n,range=0,id=='storm' and 7 or 4
    for _,m in ipairs(G.mobs) do
      if n<(id=='storm' and 5 or 12) and not m.dead and not m.pet and not m.npc and (threat(m)) and dist(m,hero)<=range then
        n=n+1
        if id=='thorns' then m.root=5 G.burst(m.x,m.y,m.z+4,10,110,200,90,1.2,{up=26}) G.hurt(m,6*power,hero,{magic=true})
        else
          if id=='storm' then G.burst(m.x,m.y,m.z+30,18,170,205,255,1.4,{up=60}) else G.burst(m.x,m.y,m.z+10,14,160,230,255,1.8) end
          G.hurt(m,(s.dmg[1]+rnd()*(s.dmg[2]-s.dmg[1]))*power,hero,{magic=true,cold=id=='rime' and 4 or nil})
          if id=='rime' then m.slow=5 end
        end
      end
    end
    if id=='storm' then G.flash=.25 end
    G.sound(id=='storm' and 'thunder' or 'spell')
  elseif id=='homeward' then
    local w=G.way G.way=nil
    if w then G.travel(w.place.x,w.place.y) G.say('You arrive at '..w.place.name..'.') else local t=G.nearestTown() G.travel(t.x+3,t.y+5) end
  elseif id=='bind' then
    for _,it in ipairs(hero.pack) do if it.id=='waystone' and not it.place then it.place={x=hero.x,y=hero.y,name=G.where..' '..(rnd(10,99))} G.say('The waystone holds '..it.place.name..'.','ffda48') G.sound('spell') return end end
    for _,it in ipairs(hero.pack) do if it.id=='waystone' then it.place={x=hero.x,y=hero.y,name=G.where..' '..(rnd(10,99))} G.say('The waystone now holds '..it.place.name..'.','ffda48') G.sound('spell') return end end
  elseif id=='wisp' then
    for i=#G.mobs,1,-1 do if G.mobs[i].summon then table.remove(G.mobs,i) end end
    local x,y=G.place(hero.x+1,hero.y) local m=G.spawn('wisp',x,y,{side='ally',fighter=true,pet={},summon=70+hero.skills.sorcery*.6}) m.pet=nil m.follow=true m.hp,m.max=70*power,70*power G.sound('spell')
  elseif id=='archway' then G.open('arches') end
end

-- Hero update --------------------------------------------------------------
function G.ride(m)
  if hero.shade then return end
  if hero.mount then
    local x,y=G.place(hero.x+1,hero.y)
    if hero.mountPet then G.callPet(hero.mountPet,x,y) end
    hero.mount,hero.mountPet=nil,nil G.sound('mount') return
  end
  if hero.boat or hero.y>=LAND and false then return end
  local best
  if m then best=m else for _,q in ipairs(G.mobs) do if q.pet and q.def.ride and dist(q,hero)<4 and (not best or q.def.ride>best.def.ride) then best=q end end end
  if not best then G.say('You need a tame mount near you.','ff6a7a') G.sound('deny') return end
  best.pet.hp=best.hp
  hero.mount,hero.mountPet=best.def.ride,best.pet
  best.dead=true hero.sneak=nil G.sound('mount')
end
-- A tame horse wears a saddle.
function G.saddle(m) m.look=G.look(m.pet and m.mob=='horse' and 'saddled' or m.def.look) end
function G.callPet(p,x,y)
  local m=G.spawn(p.mob,x,y,{pet=p,side='ally',fighter=true,name=p.name})
  G.saddle(m)
  m.hp=min(m.max,p.hp or m.max)
  return m
end
function G.poisonTick(e,dt)
  if not e.poison then e.poisonT=0 return end
  if (e.poisonT or 0)>0 then
    e.poisonT=e.poisonT-dt e.poisonN=(e.poisonN or 0)+dt
    if e.poisonN>=1 then e.poisonN=0 G.hurt(e,e.poison,nil,{pure=true,magic=true,quiet=e~=hero}) end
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
  h.wordsT=max(0,(h.wordsT or 0)-dt)
  h.pose=max(0,(h.pose or 0)-dt)
  h.play=h.play+dt
  if h.lamp then h.lamp=h.lamp-dt end if h.wardT then h.wardT=h.wardT-dt end if h.swift then h.swift=h.swift-dt end if h.night then h.night=h.night-dt end
  if h.boost then h.boost.t=h.boost.t-dt if h.boost.t<=0 then h.boost=nil G.recalc() end end
  if not h.shade then
    G.poisonTick(h,dt)
    G.quiet=G.quiet+dt
    local calm=G.quiet>5 and 1 or .25
    if (h.poisonT or 0)<=0 then h.hp=min(h.max,h.hp+dt*(.35+(h.sum.regen or 0)*.4+(h.fed or 0)*.02)*(.4+calm)) end
    h.fed=max(0,(h.fed or 0)-dt*.5)
    h.stam=min(h.maxStam,h.stam+dt*((h.cool>0 or (h.roll or 0)>0) and 3 or 13))
    h.mana=min(h.maxMana,h.mana+dt*(.5+h.stat.wit*.012+h.skills.focus*.022)*(.5+calm*.8))
    if h.mana<h.maxMana*.95 and rnd()<dt*.5 then G.train('focus',h.skills.focus+5,.6) end
    if h.bandage then
      h.bandage=h.bandage-dt
      if h.bandage<=0 then h.bandage=nil G.heal(16+h.skills.healing*.55+h.stat.wit*.1) if h.poison and rnd()*100<h.skills.healing then h.poison,h.poisonT=nil,0 G.say('You draw out the poison.') end G.train('healing',30+h.skills.healing*.6,1.5) G.sound('heal') end
    end
  end
  -- Movement.
  local speed=h.shade and 7 or 4.7+h.stat.grace*.008
  if h.mount then speed=speed*X.mounts[h.mount].speed end
  if (h.swift or 0)>0 then speed=speed*1.3 end
  if h.sneak then speed=speed*.52 end
  if h.slow>0 then speed=speed*.55 end
  if h.load>h.maxLoad then speed=speed*.5 end
  speed=speed*(1-h.slowBy)
  if h.boat then speed=6.4 end
  local moving=ix~=0 or iy~=0
  -- Change the screen direction to a world direction.
  local wx,wy=ix/32+iy/16,iy/16-ix/32
  if moving then local l=sqrt(wx*wx+wy*wy) wx,wy=wx/l,wy/l end
  if h.want then
    h.wantT=h.wantT-dt
    local kind,id=h.want,h.wantId
    if h.wantT<=0 then h.want=nil
    elseif not h.rollX and (kind=='dodge' or h.cool<=0) then
      h.want=nil
      -- The player can hold another direction than at the press.
      if moving then h.fx,h.fy=wx,wy end
      if kind=='dodge' then G.dodge() elseif kind=='cast' then G.cast(id) else G.attack() end
    end
  end
  -- A swing holds the hero until just after the blow. Then the hero can turn and move on.
  local held=h.swingT and h.swingAt>-.1
  if held then speed=speed*.5 elseif h.swingT then speed=speed*.85 end
  if h.casting then speed=speed*.4 end
  if (h.roll or 0)>0 then h.roll=h.roll-dt end
  if h.rollX then
    -- The roll starts fast and slows down.
    local k=h.rollT and 11*(1.35-.7*(1-max(0,h.roll)/h.rollT)) or 0
    World.move(h,h.rollX*k*dt,h.rollY*k*dt,.26)
    if h.roll<=0 then h.rollX,h.rollT=nil,nil end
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
    if not h.swung and h.swingAt<=.1 then h.swung=true G.sound(X.items[G.weapon().id].style=='hammer' and 'heavy' or 'swing') end
    if not h.struck and h.swingAt<=0 then h.struck=true strike() end
    if h.cool<=0 then h.swingT=nil end
  end
  if h.casting then h.casting.t=h.casting.t-dt if h.casting.t<=0 then local s=h.casting.spell h.casting=nil h.cool=.2 G.release(s) end end
  gatherStep(dt)
  h.moving=moving
end

-- A breadth-first field leads creatures around walls to the hero.
local FR=15
local FN=FR*2+1
local field=ffi.new('int16_t[?]',FN*FN)
local queue=ffi.new('int32_t[?]',FN*FN)
local function updateField()
  local cx,cy=floor(hero.x),floor(hero.y)
  ffi.fill(field,FN*FN*2,255)
  G.flow={x=cx-FR,y=cy-FR}
  local a,b=0,1
  queue[0]=FR*FN+FR field[queue[0]]=0
  local block=World.block
  local bx,by=cx-FR,cy-FR
  while a<b do
    local i=queue[a] a=a+1
    local x,y=i%FN,floor(i/FN)
    local d=field[i]+1
    for k=0,3 do
      local nx,ny=x+(k==0 and 1 or k==1 and -1 or 0),y+(k==2 and 1 or k==3 and -1 or 0)
      if nx>=0 and ny>=0 and nx<FN and ny<FN then
        local j=ny*FN+nx
        local wx,wy=bx+nx,by+ny
        if field[j]<0 and wx>0 and wy>0 and wx<W and wy<D.H and block[wy*W+wx]==0 then field[j]=d queue[b]=j b=b+1 end
      end
    end
  end
end
local flowAt=-1
local function flowStep(m)
  -- Compute the field only when a creature needs it, at most four times per second.
  if not G.flow or G.time-flowAt>.25 or G.time<flowAt then flowAt=G.time updateField() end
  local f=G.flow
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

-- Creature behaviour -------------------------------------------------------
local function walk(m,dx,dy,speed,dt)
  local l=sqrt(dx*dx+dy*dy)
  if l<.01 or (m.root or 0)>0 or (m.stun or 0)>0 then return false end
  if (m.slow or 0)>0 then speed=speed*.5 end
  dx,dy=dx/l,dy/l
  local ox,oy=m.x,m.y
  local moved=World.move(m,dx*speed*dt,dy*speed*dt,m.r,m.boat)
  if not moved then
    m.side2=m.side2 or (rnd()<.5 and 1 or -1)
    moved=World.move(m,-dy*m.side2*speed*dt,dx*m.side2*speed*dt,m.r,m.boat)
    if rnd()<dt*2 then m.side2=-m.side2 end
  end
  local d=sqrt((m.x-ox)^2+(m.y-oy)^2)
  if d>0 then m.moving=.12 m.fx,m.fy=dx,dy m.z=World.z(m.x,m.y) end
  return moved
end
G.walk=walk
local function zone(x,y,r,delay,dmg,source,kind,o) G.zones[#G.zones+1]={x=x,y=y,r=r,t=delay,delay=delay,dmg=dmg,source=source,kind=kind,o=o or {}} end
-- Start a movement that the figure shows, such as roar. time is its length, and at is the moment of its blow or nil.
-- A creature stands still until the end. With the option move, it can walk on. The field hold keeps a pose, such as kneel.
function G.act(e,id,time,at,o) e.pose,e.poseT,e.poseAt,e.poseId,e.poseMove=time,time,at,id,o and o.move end
-- Hold a creature in place for a special deed. The figure shows a normal blow.
local function deed(m,time,at) G.act(m,nil,time,at) end
local zoneOption={fire={magic=true,fire=6},frost={magic=true,cold=6},thorns={magic=true,poison=3},slam={}}
local function special(m,t,d)
  local c=m.def
  m.ability=(m.ability or 3)
  if m.ability>0 then return false end
  local dmg=(c.lo+c.hi)/2
  if c.mend then for _,q in ipairs(G.mobs) do if q~=m and q.side=='foe' and not q.dead and q.hp<q.max*.6 and dist(q,m)<7 then q.hp=min(q.max,q.hp+q.max*.35) G.float(q,'+'..floor(q.max*.35),'9ae05a') G.burst(q.x,q.y,q.z+14,10,140,240,120,1.5) speak(m,'Grosh nak!') m.ability=7 return true end end end
  if c.breath and d<7 and World.sight(m.x,m.y,t.x,t.y) then
    local dx,dy=(t.x-m.x)/max(.1,d),(t.y-m.y)/max(.1,d)
    for k=1,5 do zone(m.x+dx*k*1.35,m.y+dy*k*1.35,.55+k*.17,.62+k*.09,dmg*.85,m,c.breath,zoneOption[c.breath]) end
    m.ability,m.cool=c.lord and 5 or 7,1.1 deed(m,.75,.55) face(m,t.x,t.y) G.sound('breath',m) return true
  end
  if c.call and (m.calls or 0)<6 then
    local n=0 for _,q in ipairs(G.mobs) do if q.caller==m and not q.dead then n=n+1 end end
    if n<2 then for k=1,c.lord==6 and 1 or 2 do local x,y=G.place(m.x+rnd(-3,3),m.y+rnd(-3,3)) local q=G.spawn(c.call,x,y,{caller=m,target=t,alert=20}) G.burst(x,y,q.z+10,14,200,120,220,1.8) end m.calls=(m.calls or 0)+1 m.ability=6 speak(m,pick{'Rise!','To me!','Tear them down!'}) return true end
  end
  if c.raise then for i,b in ipairs(G.bodies) do if not b.hero and dist(b,m)<6 and not b.raised then b.raised=true table.remove(G.bodies,i) G.spawn(c.raise,b.x,b.y,{caller=m,target=t,alert=20}) G.burst(b.x,b.y,b.z+8,14,120,255,170,1.8) speak(m,'Stand again.') m.ability=9 return true end end end
  if c.slam and d<2.6 then zone(m.x,m.y,c.slam+.5,.75,dmg*1.25,m,'slam',zoneOption.slam) m.ability,m.cool=6,1.2 deed(m,.75,.75) return true end
  if c.shot2 and d>2.5 and World.sight(m.x,m.y,t.x,t.y) then for k=-1,1 do local s=bolt(m,c.shot2,t,false,dmg*.7,{magic=true,fire=c.shot2=='bolt_fire' and 3 or nil,poison=c.shot2=='bolt_venom' and 4 or nil}) local a=atan2(s.dy,s.dx)+k*.28 s.dx,s.dy=cos(a),sin(a) end m.ability,m.cool=5,.9 deed(m,.4,0) G.sound('bolt',m) return true end
  if c.web and d>1.5 and d<6 and World.sight(m.x,m.y,t.x,t.y) then bolt(m,'web_shot',t,false,3,{magic=true,web=true}) m.ability,m.cool=6,.7 deed(m,.3,0) return true end
  m.ability=1
  return false
end
local function detect(m)
  -- Sneaking and distance lower the chance that a creature sees the hero.
  local r=m.def.sight
  if hero.sneak then r=r*(1-min(.85,.35+hero.skills.stealth*.005+(X.items[(hero.gear.head or {}).id or 'cap'].hide or 0)*.01)) end
  if m.def.shy and not m.angry then r=min(r,2.4) end
  if m.def.swim and not hero.boat then r=min(r,4) end
  if m.alert and m.alert>0 then r=r+6 end
  return r
end
local function choose(m)
  local best,t=1e9
  if hostile(m,hero) then
    local d=dist(m,hero)
    if d<=detect(m) and (m.target==hero or World.sight(m.x,m.y,hero.x,hero.y)) then best,t=d-(m.target==hero and 1 or 0),hero end
  end
  local r=m.def.sight+(m.alert and m.alert>0 and 3 or 0)
  if m.pet or m.follow or m.escort then r=7 end
  if r>0 then for _,q in ipairs(G.mobs) do
    if q~=m and hostile(m,q) then
      local d=dist(m,q)
      if d<=r and d<best and not (q.def.shy and not q.target and not m.pet) then best,t=d,q end
    end
  end end
  if (m.pet or m.follow) and not m.stay and G.target and not G.target.dead and hero.lastHit and G.time-hero.lastHit<6 and dist(m,G.target)<9 then t=G.target end
  if m.angry and not m.angry.dead and dist(m,m.angry)<12 and not (m.angry==hero and hero.shade) then t=m.angry end
  return t
end
local function hitBy(m,t)
  local c=m.def
  local dmg=c.lo+rnd()*(c.hi-c.lo)
  if m.pet then dmg=dmg*(.8+hero.skills.taming*.006) end
  local o={fire=c.fire,cold=c.cold,poison=c.poison}
  local done=G.hurt(t,dmg,m,o)
  if c.leech and done>0 then m.hp=min(m.max,m.hp+done*c.leech) end
end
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
  if m.dead then return end
  if m.stun>0 then m.wind=nil return end
  -- A creature with a behaviour of its own returns true when this frame needs nothing more.
  if c.update and c.update(m,dt) then return end
  -- Finish a swing that has started.
  if m.wind then
    m.wind=m.wind-dt
    if m.wind<=0 then
      m.wind=nil m.after=motion.recovery m.cool=c.time*(m.slow>0 and 1 or .55)
      local t=m.target
      if t and not t.dead then
        if c.shot and not (c.shot=='web_shot' and rnd()<.4) then
          local s=bolt(m,c.shot,t,m.side=='ally',c.lo+rnd()*(c.hi-c.lo),{magic=c.shot~='arrow',fire=c.fire,cold=c.cold or c.shot=='bolt_frost' and 3 or nil,poison=c.poison or c.shot=='bolt_venom' and 2 or nil,web=c.shot=='web_shot'})
          s.sprite=c.shot if c.shot=='arrow' then s.speed=11 end G.sound(c.shot=='arrow' and 'shoot' or 'bolt',m)
        elseif dist(m,t)<=c.reach+.55+(t.r or .26) then hitBy(m,t) end
      end
    end
    return
  end
  m.after=max(0,(m.after or 0)-dt)
  m.think=m.think-dt
  if m.think<=0 then
    m.think=.25+rnd()*.2
    local old=m.target
    m.target=choose(m)
    if m.target==hero and old~=hero and not m.pet then m.alert=6 if c.xp>10 and rnd()<.4 then G.sound('growl',m) end end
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
    if m.pet and m.stay and d>c.reach+.4 then t=nil
    elseif m.cool<=0 and special(m,t,d) then
    elseif d<=c.reach+(t.r or .26) and (c.reach<3 or World.sight(m.x,m.y,t.x,t.y)) then
      if m.cool<=0 then face(m,t.x,t.y) m.wind=c.time*motion.wind
      elseif c.reach>4 and d<3 then walk(m,m.x-t.x,m.y-t.y,c.speed*.8,dt)
      else face(m,t.x,t.y) end
    else
      local dx,dy=t.x-m.x,t.y-m.y
      if t==hero and not m.boat and d>1.6 and not (d<9 and m.straight) then
        m.look2=(m.look2 or 0)-dt
        if m.look2<=0 then m.look2=.4 m.direct=World.sight(m.x,m.y,t.x,t.y) and World.free(m.x+dx/d,m.y+dy/d) end
        if not m.direct then local a,b=flowStep(m) if a then dx,dy=a,b end end
      end
      -- Spread out around the target.
      for _,q in ipairs(G.mobs) do if q~=m and not q.dead then local ax,ay=m.x-q.x,m.y-q.y local s=ax*ax+ay*ay if s<.7 and s>.0001 then local k=.55/s dx,dy=dx+ax*k,dy+ay*k end end end
      walk(m,dx,dy,c.speed,dt)
      if d>c.sight+8 and not m.pet then m.target=nil end
    end
  elseif not busy then
    local f=(m.pet and not m.stay or m.follow or m.escort) and hero
    if f then
      local d=dist(m,f)
      if d>16 then local x,y=G.place(f.x+1,f.y+1) m.x,m.y=x,y m.z=World.z(x,y)
      elseif d>2.2 then
        local dx,dy=f.x-m.x,f.y-m.y
        local a,b=flowStep(m) if a and d>3 then dx,dy=a,b end
        walk(m,dx,dy,max(c.speed,d>5 and 7.5 or 4.6),dt)
      end
    else
      m.ai=m.ai-dt
      if c.side=='prey' and not hero.sneak and not hero.shade and (c.id=='deer' or c.id=='stag' or c.id=='rabbit') and dist(m,hero)<4 then m.wx,m.wy,m.ai=m.x+(m.x-hero.x)*2,m.y+(m.y-hero.y)*2,1.2 m.run=true end
      if m.ai<=0 then
        m.ai=1.5+rnd()*4 m.run=nil
        local roam=m.npc and (m.npc.roam or 0) or 5
        if m.npc and m.npc.role=='adventurer' and rnd()<.12 then speak(m,pick(X.talk.adventurer)) end
        if roam>0 then local r=min(roam,7) m.wx,m.wy=m.x+rnd(-r,r),m.y+rnd(-r,r) if (m.wx-m.hx)^2+(m.wy-m.hy)^2>roam*roam then m.wx,m.wy=m.hx+rnd(-1,1),m.hy+rnd(-1,1) end
          -- Townsfolk stay on the ground they know.
        else m.wx=nil end
      end
      if m.wx then
        local dx,dy=m.wx-m.x,m.wy-m.y
        -- An animal that grazes walks slowly.
        local speed=m.run and c.speed or min(c.speed*.42,c.side=='prey' and 1.1 or 9)
        if dx*dx+dy*dy>.3 then if not walk(m,dx,dy,speed,dt) then m.wx=nil end else m.wx=nil end
      end
    end
  end
end

-- Shots, zones, floats and particles ----------------------------------------
function G.updateShots(dt)
  for i=#G.shots,1,-1 do
    local s=G.shots[i]
    -- The death of the hero removes all shots.
    if not s then break end
    s.life=s.life-dt
    if s.target and not s.target.dead then local dx,dy=s.target.x-s.x,s.target.y-s.y local l=sqrt(dx*dx+dy*dy) if l>.2 then s.dx,s.dy=dx/l,dy/l end end
    s.x,s.y=s.x+s.dx*s.speed*dt,s.y+s.dy*s.speed*dt
    local gone=s.life<=0
    local i2=World.at(s.x,s.y)
    local th=World.thing[i2]
    if th>0 and World.solid[th]==1 and World.low[th]==0 and (D.things[th].wall or D.things[th].tall) then gone=true end
    local hit
    if s.friend then for _,m in ipairs(G.mobs) do if not m.dead and not m.pet and m.side~='ally' and (threat(m) or m==s.target) and (m.x-s.x)^2+(m.y-s.y)^2<((m.def.size or 2)>3 and .7 or .4) then hit=m break end end
    else
      if hostile(s.source,hero) and (hero.x-s.x)^2+(hero.y-s.y)^2<.28 and (hero.roll or 0)<=0 then hit=hero end
      if not hit then for _,m in ipairs(G.mobs) do if hostile(s.source,m) and (m.x-s.x)^2+(m.y-s.y)^2<.3 then hit=m break end end end
    end
    if hit then
      gone=true
      if s.o and s.o.web then hit.slow=3 if hit==hero then G.say('A web slows you.') end end
      local dmg,o=s.dmg,s.o
      if s.roll then dmg,o=s.roll(hit) end
      local copy={} for k,v in pairs(o or {}) do copy[k]=v end
      if s.source==hero then hero.lastHit=G.time end
      G.hurt(hit,dmg,s.source,copy)
      -- A creature may carry an arrow that struck it.
      if s.source==hero and s.sprite=='arrow' and hit~=hero and rnd()<.5 then hit.arrows=(hit.arrows or 0)+1 end
      if s.burst then for _,m in ipairs(G.mobs) do if m~=hit and not m.dead and threat(m) and (m.x-s.x)^2+(m.y-s.y)^2<s.burst^2 then G.hurt(m,dmg*.6,s.source,{magic=true,fire=3}) end end G.burst(s.x,s.y,s.z-6,24,255,150,60,3.4) G.sound('boom') end
    elseif gone and s.sprite=='arrow' and s.friend and rnd()<.6 then G.bodies[#G.bodies+1]={body=true,x=s.x-s.dx*.5,y=s.y-s.dy*.5,z=World.z(s.x,s.y),icon='i_arrows',t=60,name='Arrow',items={G.item('arrow')},tall=-10,lift=0,small=true} end
    if s.light and rnd()<dt*40 then G.burst(s.x,s.y,s.z,1,s.light[1],s.light[2],s.light[3],.3,{up=6,life=.3,fall=10}) end
    if gone then table.remove(G.shots,i) end
  end
  for i=#G.zones,1,-1 do
    local z=G.zones[i]
    z.t=z.t-dt
    if z.t<=0 then
      table.remove(G.zones,i)
      local c=z.kind=='fire' and {255,140,50} or z.kind=='frost' and {160,225,255} or z.kind=='thorns' and {130,200,90} or {200,180,150}
      G.burst(z.x,z.y,World.z(z.x,z.y)+3,14,c[1],c[2],c[3],z.r*2,{up=70}) G.shake=min(1,G.shake+.12) G.sound(z.kind=='slam' and 'boom' or 'burst',z)
      local function try(e) if hostile(z.source,e) and (e.x-z.x)^2+(e.y-z.y)^2<=(z.r+.15)^2 then local o={} for k,v in pairs(z.o) do o[k]=v end G.hurt(e,z.dmg,z.source,o) end end
      try(hero) for k=#G.mobs,1,-1 do if G.mobs[k] then try(G.mobs[k]) end end
    end
  end
  for i=#G.floats,1,-1 do local f=G.floats[i] f.t=f.t+dt if f.t>1 then table.remove(G.floats,i) end end
  local parts=G.particles
  for i=#parts,1,-1 do
    local p=parts[i]
    p.t=p.t+dt
    if p.t>p.life then parts[i]=parts[#parts] parts[#parts]=nil pool[#pool+1]=p
    else p.x,p.y,p.z,p.vz=p.x+p.vx*dt,p.y+p.vy*dt,p.z+p.vz*dt,p.vz-p.fall*dt p.a=255*(1-p.t/p.life) end
  end
end

-- The world clock, weather and events ---------------------------------------
G.DAY=Sky.DAY
function G.hour() return (G.clock/60)%24 end
function G.night() return Sky.night(G.clock) end
function G.ambient(out)
  if hero.y>=LAND then
    local d=P.dungeons[max(1,World.region[World.at(hero.x,hero.y)]-200)]
    local k=(hero.night or 0)>0 and .3 or 0
    out[1],out[2],out[3]=d.dark[1]+k+.09,d.dark[2]+k+.09,d.dark[3]+k+.1 return
  end
  Sky.light(G.clock,G.weather,out)
  if (hero.night or 0)>0 then for i=1,3 do out[i]=min(1,out[i]+.35) end end
  if G.flash>0 then out[1],out[2],out[3]=1,1,1 end
end
local function weather(dt)
  local w=G.weather
  local text=Sky.update(w,dt,World.region[World.at(hero.x,hero.y)])
  if hero.y>=LAND then G.thunder=nil return end
  if text then G.say(text,'b4c4ea') end
  -- The thunder comes a moment after its lightning.
  if G.thunder then G.thunder=G.thunder-dt if G.thunder<=0 then G.thunder=nil G.sound('thunder') end end
  if w.show=='rain' and w.power>1.4 and not G.thunder and rnd()<dt*.12 then G.flash,G.thunder=.12,.15+rnd()*1.3 end
end
G.raiders={}               -- The packs add the raiders of their towns here.
function G.raid(force)
  -- Raiders attack the town where the hero stands.
  local r=World.region[World.at(hero.x,hero.y)]
  if r<=100 or r>200 then return false end
  local t=P.towns[r-100]
  local a=rnd()*2*pi
  local kinds=({[1]={'orc','orc_archer','orc'},[2]={'orc','ogre','orc_shaman'},[3]={'drowned','skeleton','skeleton_archer'},[4]={'skeleton','frost_wolf','skeleton_archer'},[5]={'imp','ember_slime','orc'},[6]={'wolf','spider','orc'},[7]={'bandit','brigand','bandit'},[8]={'bandit','orc','brigand'}})[r-100] or G.raiders[r-100]
  if not kinds then return false end
  local n=0
  for k=1,7+floor(hero.fame/250) do
    if n>=12 then break end
    local x,y=G.place(t.x+cos(a+k*.12)*(t.r-6),t.y+sin(a+k*.12)*(t.r-6))
    if dist({x=x,y=y},hero)>6 then G.spawn(pick(kinds),x,y,{alert=60,hx=t.x,hy=t.y,raid=true}) n=n+1 end
  end
  G.raidOn={town=r-100,n=n}
  G.say('Raiders attack '..t.name..'!','ff6a7a') G.sound('horn')
  return true
end
local function events(dt)
  G.raidT=G.raidT-dt
  if G.raidT<=0 then if G.raid() then G.raidT=700+rnd(0,500) else G.raidT=30 end end
  if G.raidOn then
    local n=0 for _,m in ipairs(G.mobs) do if m.raid and not m.dead then n=n+1 end end
    if n==0 then local pay=120+floor(hero.fame*.2) G.raidOn=nil hero.gold=hero.gold+pay hero.fame=hero.fame+15 hero.honour=hero.honour+15 G.say('The raid is broken. The town pays you '..pay..' gold.','ffda48') G.sound('triumph') end
  end
  G.nightT=G.nightT-dt
  if G.nightT<=0 then
    G.nightT=22+rnd()*20
    local r=World.region[World.at(hero.x,hero.y)]
    if G.night() and hero.y<LAND and r<100 and r>0 and not hero.shade and #G.mobs<34 then
      local a=rnd()*2*pi local x,y=hero.x+cos(a)*15,hero.y+sin(a)*15
      if World.clear(x,y,.4) then for _=1,rnd(1,2) do G.spawn(pick(P.regions[r].danger>2 and {'wraith','skeleton','drowned','skeleton_archer'} or {'skeleton','wolf','bat','drowned'}),x+rnd()-.5,y+rnd()-.5,{alert=10}) end end
    end
  end
  G.chatT=G.chatT-dt
  if G.chatT<=0 then
    G.chatT=4+rnd()*6
    local list={}
    local here=World.build[World.at(hero.x,hero.y)]
    for _,m in ipairs(G.mobs) do
      if m.npc and X.talk[m.npc.role] and dist(m,hero)<10 and (m.wordsT or 0)<=0
        and World.build[World.at(m.x,m.y)]==here then list[#list+1]=m end
    end
    if #list>0 then local m=pick(list) speak(m,pick(X.talk[m.npc.role])) end
  end
end

function G.update(dt,ix,iy)
  G.time=G.time+dt
  G.clock=G.clock+dt*1.5
  G.shake=max(0,G.shake-dt*2.4) G.fade=max(0,G.fade-dt*2.2) G.flash=max(0,G.flash-dt)
  G.updateHero(dt,ix,iy)
  for i=1,#G.mobs do local m=G.mobs[i] if m and not m.dead then G.updateMob(m,dt) end end
  for i=#G.mobs,1,-1 do if G.mobs[i].dead then table.remove(G.mobs,i) end end
  for i=#G.bodies,1,-1 do local b=G.bodies[i] b.t,b.age=b.t-dt,(b.age or 9)+dt if b.t<=0 or b.empty and b.t<100 then if b.empty and b.t>6 then b.t=6 end if b.t<=0 then table.remove(G.bodies,i) elseif b.t<3 then b.alpha=floor(85*b.t) end end end
  G.updateShots(dt)
  World.update(dt,hero.x,hero.y)
  weather(dt) events(dt)
  G.spawnT=G.spawnT-dt
  if G.spawnT<=0 then G.spawnT=.6 G.populate() G.visit() end
  if G.whereT then G.whereT=G.whereT-dt if G.whereT<=0 then G.whereT=nil end end
  G.focusT=G.focusT-dt
  if G.focusT<=0 then G.focusT=.1 if G.findFocus then G.findFocus() end end
  if G.target and (G.target.dead or dist(G.target,hero)>12) then G.target=nil end
  G.tell('update',dt)
end
G.kit={pick=pick,clamp=clamp,dist=dist,speak=speak,face=face,hostile=hostile,threat=threat,walk=walk,flowStep=flowStep,zone=zone,deed=deed,bolt=bolt,hitBy=hitBy}
require('more').each('game',G,G.kit)
return G
