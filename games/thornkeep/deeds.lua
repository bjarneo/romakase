-- Everything the hero does outside combat: gather, craft, trade, tame, build, travel, take jobs and save.
local D,X,World,G,Sky=require 'defs',require 'data',require 'world',require 'game',require 'sky'
local M={}
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
local rnd=math.random
local P=World.places
local W,LAND=D.W,D.LAND
local function hero() return G.hero end
local function pick(t) return t[rnd(#t)] end
local function deny(s) G.say(s,'ff6a7a') G.sound('deny') return false end

-- Focus --------------------------------------------------------------------
-- Find the one thing that button A acts on.
local labels={chop='Chop',mine='Mine',pick='Gather',forge='Forge',bench='Craft',cook='Cook',brew='Brew',bed='Sleep',chest='Open',bank='Bank',altar='Pray',board='Read jobs',arch='Travel',enter='Enter',rope='Climb',dig='Dig',seal='Touch',sign='Manage',train='Train'}
function G.findFocus()
  local h=hero()
  G.focus=nil
  -- Nothing on the ground is in reach of a hero in the air.
  if h.wings then return end
  if h.boat then
    local f
    for k=1,3 do local x,y=h.x+h.fx*k*.7,h.y+h.fy*k*.7 if not f and World.clear(x,y,.28) then f={kind='land',label='Land',x=x,y=y} end end
    for a=0,7 do local x,y=h.x+math.cos(a*.785)*1.5,h.y+math.sin(a*.785)*1.5 if not f and World.clear(x,y,.28) then f={kind='land',label='Land',x=x,y=y} end end
    if not f and G.count('rod')>0 then f={kind='fish',label='Fish',x=h.x+h.fx*2,y=h.y+h.fy*2} end
    -- A pack offers its own focus in a boat here, such as a gate in the sea. offer(distance,x,y,item) keeps the best one.
    local best=1e9
    G.tell('sail',h,function(d,x,y,item) if d<best then best,f=d,item end end,f)
    G.focus=f
    return
  end
  local best,f=1e9
  local function offer(d,x,y,item) local dot=d>.05 and ((x-h.x)*h.fx+(y-h.y)*h.fy)/d or 1 local s=d-dot*.7 if s<best then best,f=s,item end end
  if not h.shade then
    -- Beside the body of a lord or a champion, the bodies of its small ones come later.
    local prize for _,b in ipairs(G.bodies) do if b.prize and not b.empty and #b.items>0 and G.dist(b,h)-(b.wide or 0)*.7<1.7 then prize=true end end
    for _,b in ipairs(G.bodies) do if not b.empty and #b.items>0 then local d=G.dist(b,h)-(b.wide or 0)*.7 if d<1.7 then offer(d-((b.prize or not prize) and .6 or 0),b.x,b.y,{kind='body',label=b.small and 'Take' or 'Search',body=b,x=b.x,y=b.y,name=b.name}) end end end
  end
  -- A pet takes no commands from the action button while a foe is near.
  local fight=not h.shade and G.aim(5)
  for _,m in ipairs(G.mobs) do
    if m.yield then
      -- A beast that kneels comes before the things around it.
      local d=G.dist(m,h)-(m.wide or 0)
      if d<2.4 and not h.shade and not m.dead then offer(d-1.6,m.x,m.y,{kind='tame',label=G.tameLabel(m),mob=m,x=m.x,y=m.y,name=m.name}) end
    elseif m.npc or m.pet and not fight and not m.comes then
      local d=G.dist(m,h)-(m.wide or 0)
      if d<(m.npc and (m.npc.role~='folk' and 2.8 or 2) or 1.8) then offer(d+(m.pet and .8 or -.2),m.x,m.y,{kind='talk',label=m.pet and 'Command' or 'Talk',mob=m,x=m.x,y=m.y,name=m.name}) end
    elseif m.def.tame and m.side=='prey' and not (m.angry or m.dead or h.shade) and h.y<LAND and G.canTame(m.mob) and G.canKeep(m.mob) then
      -- A calm beast that the hero can have comes before a tree at the same distance.
      local d=G.dist(m,h)-(m.wide or 0)
      if d<2.2 then offer(d-.4,m.x,m.y,{kind='tame',label=G.tameLabel(m),mob=m,x=m.x,y=m.y,name=m.name}) end
    end
  end
  -- A rider who gallops past trees, rocks, herbs and water gets no offer for them.
  local fast=h.mount and (h.pace or 0)>5
  local cx,cy=floor(h.x),floor(h.y)
  for y=cy-3,cy+3 do for x=cx-3,cx+3 do
    if x>0 and y>0 and x<W and y<D.H then
      local t=World.thing[y*W+x]
      if t>0 then
        local def=D.things[t]
        local use=def.use
        if use and (not h.shade or use=='altar' or use=='enter' or use=='rope') and not (use=='chest' and G.openChests[y*W+x]) and not (fast and (use=='chop' or use=='mine' or use=='pick')) then
          local d=sqrt((x+.5-h.x)^2+(y+.5-h.y)^2)
          if d<(def.far or def.name=='cavemouth' and 2.6 or def.name=='arch' and 3.2 or use=='board' and 2.2 or 1.7) then offer(d+((use=='chop' or use=='mine') and .25 or 0),x+.5,y+.5,{kind=use,label=labels[use],x=x+.5,y=y+.5,tx=x,ty=y,thing=def}) end
        end
      end
    end
  end end
  if not h.shade then
    for _,b in ipairs(G.boats) do local d=G.dist(b,h) if d<2.4 then offer(d-.4,b.x,b.y,{kind='board_boat',label='Board',boat=b,x=b.x,y=b.y}) end end
    if h.dig then local q=P.digs[h.dig.dig] if q and (q[1]+.5-h.x)^2+(q[2]+.5-h.y)^2<5 then offer(-1,h.x,h.y,{kind='treasure',label='Dig',x=q[1]+.5,y=q[2]+.5}) end end
    if G.count('rod')>0 and not f and not fast then
      for k=2,5 do local x,y=h.x+h.fx*k*.6,h.y+h.fy*k*.6 if World.block[World.at(x,y)]>=2 then f={kind='fish',label='Fish',x=h.x+h.fx*(k*.6+.8),y=h.y+h.fy*(k*.6+.8)} break end end
    end
    if not f and h.y<LAND then
      -- A calm beast that the hero cannot have yet shows its name.
      for _,m in ipairs(G.mobs) do if m.def.tame and not m.pet and not m.npc and G.dist(m,h)-(m.wide or 0)<2.2 and (m.side=='prey' and not m.angry) then f={kind='tame',label=G.tameLabel(m),mob=m,x=m.x,y=m.y,name=m.name} end end
    end
  end
  -- A pack offers its own focus here. offer(distance,x,y,item) keeps the best one.
  G.tell('focus',h,offer,f)
  G.focus=f
end

-- Button A -----------------------------------------------------------------
-- A foe in reach takes the button, but not when it is farther than this number of tiles and the hero can do one of these things.
local first={talk=4,kindle=1.9,ignite=1.9,silk_tip=1.5,elves_name=0}
-- A pack adds its own kinds here. A number below 0 always gives the button to the thing.
M.first=first
function M.act(held)
  local h=hero()
  if h.casting then if not held then h.pressT=G.time end return end
  -- The button that throws the line is still down in the next frames.
  if h.fishing then if not held then M.hook() end return end
  -- A held button strikes again when the hero is ready. Only a new press waits for that moment.
  local free=not held or h.cool<=0 and not h.rollX and not h.want
  if not h.shade and not h.boat then
    local d=X.items[G.weapon().id]
    local foe=G.aim(d.reach+(d.ranged and 0 or .6))
    if foe and not (G.focus and G.dist(foe,h)-(foe.wide or 0)>(first[G.focus.kind] or 1e9)) then if free then G.attack() end return end
  end
  if G.insist(held) then return end
  if held and not (G.focus and (G.focus.kind=='chop' or G.focus.kind=='mine' or G.focus.kind=='pick' or G.focus.kind=='train')) then if not G.focus and not h.shade and free then G.attack() end return end
  local f=G.focus
  if not f then
    -- A hero who sneaks and has nobody before him bows. more/east/bow.lua has the bow. The blow or the shot from hiding comes first, also
    -- at a deer that does not see him.
    local d=X.items[G.weapon().id]
    if not held and h.sneak and G.salute and not (h.shade or h.mount or h.boat) and not G.aim(7) and not G.aim(max(2.6,d.reach+(d.ranged and .6 or 1)),true) then G.salute() elseif not h.shade then G.attack() end
    return
  end
  -- A beast does not kneel for long, so the hand does not wait for the weapon.
  if h.gather or h.cool>0 and f.kind~='talk' and not (f.kind=='tame' and f.mob.yield) then return end
  local dx,dy=f.x-h.x,f.y-h.y
  if dx*dx+dy*dy>.02 then G.face(h,f.x,f.y) end
  M.do_[f.kind](f)
end
local A={}
M.do_=A
local function work(time,fn,o)
  local h=hero()
  h.gather={t=time*.7,time=time,fn=fn}
  if o then for k,v in pairs(o) do h.gather[k]=v end end
  -- The first blow with a tool comes quickly, but a short step does not make the work faster.
  if not h.gather.still then h.gather.lead=min(h.gather.t,.32) h.gather.t=max(h.gather.lead,min(time,(h.nextBlow or 0)-G.time)) end
  h.sneak,h.lunge=nil,0
end
local nodes={}
local Sheds=require 'sheds'
local chip,splinter=Sheds.part('chip',3.4),Sheds.part('splinter',3.4)
local function chips(f,r,g,b,part) G.burst(f.x,f.y,World.z(f.x,f.y)+10,6,r,g,b,3,part) end
function A.chop(f)
  local h=hero()
  local d=X.items[G.weapon().id]
  if not d.chop and G.count('hatchet')==0 and G.count('axe')==0 then return deny('You need a hatchet or an axe.') end
  work(.85,function()
    local i=f.ty*W+f.tx
    if World.thing[i]~=f.thing.id then return false end
    nodes[i]=nodes[i] or rnd(4,7)
    G.sound('chop') chips(f,214,168,106,splinter) G.train('forestry',25+h.skills.forestry*.6)
    if rnd()<.38+h.skills.forestry*.006 then
      if not G.give('log',1+(rnd()<h.skills.forestry*.006 and 1 or 0)) then return deny('Your pack is full.') end
      G.float(h,'+ Log','e0bc8c') nodes[i]=nodes[i]-1
      if rnd()<.02+h.skills.forestry*.0004 then G.give('silk',1) end
      if nodes[i]<=0 then nodes[i]=nil World.swap(f.tx,f.ty,'stump',260+rnd(120)) G.topple(f.x,f.y,f.thing,f.x-h.x,f.y-h.y) G.sound('fall') G.tell('fell',f.thing,f.tx,f.ty) return false end
    end
    return true
  end)
end
function A.mine(f)
  local h=hero()
  if G.count('pickaxe')==0 then return deny('You need a pickaxe.') end
  local ore=f.thing.ore
  local need=X.items[ore].mining or 0
  if h.skills.mining<need-12 then return deny(X.items[ore].name..' needs about '..need..' Mining.') end
  work(.95,function()
    local i=f.ty*W+f.tx
    if World.thing[i]~=f.thing.id then return false end
    nodes[i]=nodes[i] or rnd(4,8)
    G.sound('mine') chips(f,176,176,192,chip) G.train('mining',need+18)
    if rnd()<.34+(h.skills.mining-need)*.007 then
      if not G.give(ore,1) then return deny('Your pack is full.') end
      G.float(h,'+ '..X.items[ore].name,'c8d0e8') nodes[i]=nodes[i]-1
      G.tell('mine',ore)
      if rnd()<.012+h.skills.mining*.0003 then local g=pick{'ruby','sapphire','emerald'} G.give(g,1) G.say('You find a '..X.items[g].name..'.','ffda48') end
      if nodes[i]<=0 then nodes[i]=nil World.swap(f.tx,f.ty,'rubble',420+rnd(200)) G.sound('fall') return false end
    end
    return true
  end)
end
function A.pick(f)
  work(.5,function()
    local id=f.thing.gives
    local n=((id=='grain' or id=='berries') and rnd(2,4) or rnd(1,3))+(hero().worn.reap or 0)
    if World.thing[f.ty*W+f.tx]~=f.thing.id then return false end
    if not G.give(id,n) then return deny('Your pack is full.') end
    G.float(hero(),'+'..n..' '..X.items[id].name,'9ae05a') G.sound('pick') G.train('alchemy',12,.4)
    World.swap(f.tx,f.ty,nil,300+rnd(200)) G.focusT=0
    -- The next plant does not wait for the last one.
    hero().nextBlow=nil
    return false
  end)
end
function A.train(f)
  local h=hero()
  local d=X.items[G.weapon().id]
  work(.9,function()
    G.sound('hit') chips(f,220,180,100,splinter)
    if h.skills[d.skill]<25 then G.train(d.skill,24,.8) else G.say('The dummy has nothing more to teach.') return false end
    return true
  end)
end
function A.fish(f)
  local h=hero()
  if h.mount then return deny('Dismount first.') end
  h.fishing={t=1.6+rnd()*4.5-h.skills.fishing*.015,x=f.x,y=f.y,wait=true}
  G.sound('cast_line') G.burst(f.x,f.y,World.z(f.x,f.y),6,190,220,255,1,{up=26})
end
function M.updateFishing(dt)
  local h=hero()
  local f=h.fishing
  if not f then return end
  if h.moving or h.swingT or h.roll and h.roll>0 then h.fishing=nil return end
  f.t=f.t-dt
  if f.t<=0 then
    if f.wait then f.wait=false f.t=.75+h.skills.fishing*.004 G.sound('bite') G.float(h,'!','ffda48') G.burst(f.x,f.y,World.z(f.x,f.y),8,200,230,255,1.2,{up=36})
    else h.fishing=nil G.say('It got away.') end
  end
end
function M.hook()
  local h=hero()
  local f=h.fishing
  h.fishing=nil
  if f.wait then G.say('Too soon.') return end
  G.train('fishing',20+h.skills.fishing*.7,1.8)
  if rnd()>.55+M.points('fishing')*.0045 then G.say('The line comes back empty.') return end
  local r=rnd()*100-h.skills.fishing*.16
  local id=r<-6 and pick{'pearl','treasure_map','goldfin'} or r<9 and 'goldfin' or r<32 and 'redfin' or 'fish'
  -- A region can have a fish of its own, such as the eels of a mire.
  local own=X.fish[World.land(h.x,h.y)] if own and h.y<LAND and rnd()<.6 then id=own end
  local it=G.item(id) if id=='treasure_map' then it.dig=rnd(#P.digs) end
  if G.add(it) then G.say('You catch: '..X.items[id].name..'.','65faff') G.float(h,X.items[id].name,'65faff') G.sound('splash') else deny('Your pack is full.') end
  if h.boat and rnd()<.05 then local x,y=h.x+3,h.y+3 if World.block[World.at(x,y)]>=2 then G.spawn('sea_serpent',x,y,{target=h,alert=20}) G.say('Something large rises.','ff6a7a') end end
end
function A.body(f)
  if f.body.small then
    local l=f.body.items
    for i=#l,1,-1 do if G.add(l[i]) then table.remove(l,i) end end
    if #l>0 then return deny('Your pack is full.') end
    f.body.empty=true f.body.t=0 G.sound('pick') return
  end
  if f.body.hero then M.takeAll(f.body) G.say('You recover your things.','ffda48') return end
  G.open('loot',f.body)
end
function M.takeAll(b)
  for i=#b.items,1,-1 do local it=b.items[i] if G.add(it) then table.remove(b.items,i) G.say('You take '..G.itemName(it)..'.') M.got(it) else deny('Your pack is full.') break end end
  if #b.items==0 then b.empty=true b.t=min(b.t,6) end
  G.sound('coin')
end
function M.gotSeal(id)
  local n=tonumber(id:match('%d'))
  local h=hero()
  if h.seals[n] then return end
  h.seals[n]=true
  G.say(n==6 and 'You hold the sixth seal, the seal of the Hollow King.' or G.seals()==5 and 'You hold the five seals that open Thornkeep.' or 'You hold '..G.seals()..' of the 5 seals that open Thornkeep.','ffda48') G.sound('triumph')
  if #M.gifts()>0 then G.say('The Warden of Rowanmere keeps a gift for you.','ffda48') end
end
-- Call this when the hero takes an item. The first time that he holds the seal or the weapon of a lord is a great moment.
-- hero.named lists the weapons that he has held.
function M.got(it)
  local h=hero()
  local seal=it.id:find('^seal_')
  if not seal and not X.items[it.id].named then return end
  -- There is only one of them, so no second one stays in the lair.
  for _,b in ipairs(G.bodies) do for k=#(b.items or {}),1,-1 do if b.items[k].id==it.id then table.remove(b.items,k) end end end
  if seal then M.gotSeal(it.id) return end
  if h.named and h.named[it.id] then return end
  h.named=h.named or {}
  h.named[it.id]=true
  G.say(X.items[it.id].name..(X.items[it.id].plural and ' are' or ' is')..' yours.','ffda48') G.sound('triumph')
end
-- The treasures of the fallen lords that the hero never held. The scouts of the Warden bring them to her.
-- A save from before the named weapons has a seal without its weapon.
function M.owed()
  local h,l=hero(),{}
  for i,b in ipairs(X.lords) do
    if h.seals[i] or h.lords and h.lords[b.id] then
      if not h.seals[i] then l[#l+1]='seal_'..i end
      if b.weapon and not (h.named and h.named[b.weapon]) then l[#l+1]=b.weapon end
    end
  end
  return l
end
function M.giveOwed()
  for _,id in ipairs(M.owed()) do
    local it=X.items[id].named and G.relic(id) or G.item(id)
    if not G.add(it) then return deny('Your pack is full. The Warden keeps the rest for you.') end
    M.got(it)
  end
  if #M.gifts()>0 then G.say('Talk to the Warden again. She keeps a gift for you.','ffda48') end
end
-- The gifts of the Warden that the hero earned with his seals and never held.
function M.gifts()
  local h,l,n=hero(),{},0
  for i=1,5 do if h.seals[i] then n=n+1 end end
  for _,q in ipairs(X.gifts) do if n>=q.seals and not (h.named and h.named[q.id]) then l[#l+1]=q end end
  return l
end
function M.giveGifts()
  for _,q in ipairs(M.gifts()) do
    local it=G.relic(q.id)
    if not G.add(it) then return deny('Your pack is full. The Warden keeps the rest for you.') end
    M.got(it)
  end
end
local chestOf={}
for _,c in ipairs(P.chests) do chestOf[c.y*W+c.x]=c end
function A.chest(f)
  local i=f.ty*W+f.tx
  local h=hero()
  local house=World.build[i]>0 and P.buildings[World.build[i]].house
  if house then G.open('store',house) return end
  local c=chestOf[i] or f.chest or {tier=1}
  local hard=c.tier*13-6
  if not c.open and h.skills.locks<100 then
    if G.count('lockpick')==0 then return deny('The chest is locked. You need a lockpick.') end
    G.train('locks',hard+8,1.6)
    if rnd()>.32+(M.points('locks')-hard)*.02 then
      if rnd()<.45 then G.take('lockpick',1) G.say('The lockpick breaks.') else G.say('The lock holds.') end
      G.sound('deny') h.cool=.6 return
    end
  end
  G.openChests[i]=true
  World.swap(f.tx,f.ty,'chest_open',900)
  G.sound('chest')
  local items={G.item('gold',floor((25+rnd(40))*c.tier*(1+(h.sum.luck or 0)/100)))}
  for _=1,1+floor(c.tier/2) do items[#items+1]=G.loot(c.tier+rnd(0,1),c.tier>2 and 1 or 0) end
  for _=1,2 do local s=pick{'heal_potion','mana_potion','bandage','arrow','lockpick','redcap','moonbell','cure_potion'} items[#items+1]=G.item(s,s=='arrow' and rnd(10,30) or s=='bandage' and rnd(3,9) or rnd(1,3)) end
  if rnd()<c.tier*.12 then items[#items+1]=G.item(pick{'ruby','sapphire','emerald','pearl'}) end
  local b={body=true,x=f.x,y=f.y,z=World.z(f.x,f.y),name='Chest',items=items,t=500,hidden=true,lift=0}
  G.bodies[#G.bodies+1]=b
  G.open('loot',b)
end
function A.treasure(f)
  local h=hero()
  if G.count('shovel')==0 then return deny('You need a shovel.') end
  work(.9,function(a)
    a.n=(a.n or 0)+1
    G.sound('dig') G.burst(h.x,h.y,h.z+4,8,150,110,70,1.6)
    if a.n<4 then return true end
    local map=h.dig
    for i,it in ipairs(h.pack) do if it==map then table.remove(h.pack,i) break end end
    h.dig=nil
    local danger=P.digs[map.dig][3]
    local tier=min(6,danger+1)
    local items={G.item('gold',tier*rnd(90,170))}
    for _=1,2+floor(tier/2) do items[#items+1]=G.loot(tier,1) end
    items[#items+1]=G.item(pick{'ruby','sapphire','emerald','pearl'},rnd(1,3))
    G.tell('treasure',items,danger)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.7,y=h.y+h.fy*.7,z=h.z,thing='chest_open',name='Buried chest',items=items,t=500,lift=0,tall=-8}
    local kinds=({{'skeleton','drowned'},{'skeleton','orc'},{'wraith','drowned'},{'skeleton_archer','gargoyle'},{'daemon','lich'}})[danger]
    for _=1,2+floor(danger/2) do local x,y=G.place(h.x+rnd(-4,4),h.y+rnd(-4,4)) G.spawn(pick(kinds),x,y,{target=h,alert=20}) G.burst(x,y,World.z(x,y)+8,12,150,110,70,2) end
    G.say('You uncover a chest. Its guardians wake!','ffda48') G.sound('triumph') G.train('locks',tier*14,3)
    return false
  end)
end
function A.dig() G.say('Loose earth. Nothing more.') end
function A.seal() G.say('The pedestal is empty. The seal is gone.') end
function A.altar()
  local h=hero()
  if h.shade then G.revive(.6) return end
  if (h.prayed or -999)>G.time-90 then G.say('The altar is quiet.') return end
  G.act(h,'kneel',1.7)
  h.prayed=G.time h.hp=min(h.max,h.hp+h.max*.4) h.poison,h.poisonT,h.bleed=nil,0,nil G.burst(h.x,h.y,h.z+14,18,255,240,170,2) G.sound('heal') G.say('A calm warmth fills you.','ffda48')
end
function A.enter(f) G.enter(f.tx,f.ty) end
A.rope=A.enter
function A.arch() G.open('arches') end
function A.forge() G.open('craft','forge') end
function A.bench() G.open('craft','bench') end
function A.cook() G.open('craft','cook') end
function A.brew() G.open('craft','brew') end
function A.bank() G.open('bank') end
function A.board() G.open('jobs') end
function A.sign(f) for _,q in ipairs(G.houses) do if q.sx==f.tx and q.sy==f.ty then G.open('house',q) return end end end
function M.sleep(free)
  local h=hero()
  if G.quiet<6 then return deny('You cannot rest with foes near.') end
  -- Sleep for 4 hours in the day, and until the sun is up in the night.
  local hour,rise,set=G.hour(),Sky.sun(G.clock)
  local up=max(6,rise)
  G.clock=G.clock+(hour>=up and hour<min(19,set) and 4 or (up-hour)%24)*60
  Sky.pass(G.weather)
  h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam h.poison,h.poisonT,h.bleed=nil,0,nil
  G.fade=1 G.sound('heal') G.say('You wake rested. It is '..M.clock()..'.')
  M.save()
end
function A.bed(f)
  local b=World.build[f.ty*W+f.tx]
  local r=b>0 and P.buildings[b]
  if r and (r.house or r.kind=='home') then M.sleep() else G.say('Rent a room from the innkeeper.') end
end
function A.land(f) local h=hero() G.boats[#G.boats+1]={x=h.x,y=h.y} h.boat=nil h.x,h.y=f.x,f.y h.z=World.z(h.x,h.y) G.sound('splash') h.dirty=true end
function A.board_boat(f)
  local h=hero()
  G.getOff('boat')
  for i,b in ipairs(G.boats) do if b==f.boat then table.remove(G.boats,i) end end
  h.boat=true h.x,h.y=f.boat.x,f.boat.y h.sneak=nil G.sound('splash') h.dirty=true
end
local function an(name) return (name:find('^[AEIOU]') and 'An ' or 'A ')..name end
function A.tame(f)
  local h=hero()
  local m=f.mob
  local c=m.def
  local knelt=m.yield
  if not G.canKeep(m.mob) then return deny(G.noPlace(m.mob)) end
  if not m.free and not G.canTame(m.mob) then return deny(an(c.name)..' needs about '..c.tame..' Taming.') end
  G.speak(h,pick(m.free and (c.greets or {'You are free now.','Easy. The fight is over.'}) or {'Easy now.','Come here, friend.','Good. Stay calm.'}))
  local long=m.free and 1 or 1.5
  work(long,function(a)
    -- A button that stays down can become a blow, so the try waits for it.
    a.time=long
    if knelt and m.yield and G.insists() then a.time=.05 return true end
    if m.dead or G.dist(m,h)-(m.wide or 0)>4 then G.say('It moves away.') return false end
    -- The time of a beast that kneels is over.
    if knelt and not m.yield then return false end
    m.root=1.8 G.face(m,h.x,h.y)
    a.n=(a.n or 0)+1
    -- The beast stands still, but nothing binds its feet.
    m.bind=nil
    G.burst(m.x,m.y,m.z+18,4,255,160,190,1)
    if not m.free then G.train('taming',c.tame+6,1.6) end
    if m.free or rnd()<G.tameChance(m.mob) then
      local steed=c.ride and not h.steeds[m.mob]
      local p=G.adopt(m)
      G.burst(m.x,m.y,m.z+18,14,255,170,200,1.5) G.sound('rank')
      G.say(c.accepts or G.steedName(p)..(steed and ' is your steed now. ' or ' trusts you.')..(steed and 'Press '..G.key('r2')..' to call it.' or ''),'ffda48')
      return false
    end
    h.tries[m.mob]=(h.tries[m.mob] or 0)+1
    G.focusT=0
    if knelt then G.word(m,'Not yet','c8d0e0') return true end
    if a.n>6 then if c.lo>3 and rnd()<.5 then m.angry,m.angryT=h,12 G.say('It turns on you!','ff6a7a') else G.say('It loses interest.') end return false end
    return true
  end,{still=true,beast=m})
end
-- A pack adds the persons of its own here. M.roles.weaver=function(m) ... end runs when the hero talks to a weaver.
M.roles={}
function A.talk(f)
  local m=f.mob
  local h=hero()
  G.face(m,h.x,h.y) m.ai=5 m.wx=nil
  if m.pet then G.open('pet',m) return end
  -- A person of a pack does the work of an old role, unless the pack gives this person a shop.
  local own=m.npc.role
  local r=m.talk or X.shops[own] and own or X.roles[own] or own
  if h.shade then if r=='heal' or X.roles[own]=='heal' then G.revive(.6) else G.speak(m,'A shade! Keep away!') end return end
  for _,q in ipairs(h.quests) do if q.kind=='deliver' and q.to==m.npc.name and G.count('letter')>0 then M.finish(q,m) return end end
  if M.roles[r] then M.roles[r](m)
  elseif r=='warden' then G.open('story',m)
  elseif X.shops[r] then G.open('shop',{mob=m,role=r}) G.speak(m,pick{'Welcome, '..h.name..'.','What do you need?','Look around.'})
  elseif r=='bank' then G.open('bank')
  elseif r=='folk' then
    -- A villager may ask for an escort.
    if not m.npc.asked and rnd()<.3 and #h.quests<6 then m.npc.asked=true G.open('escort',m) else G.speak(m,pick(X.talk.folk)) end
  else G.speak(m,pick(X.talk[own] or X.talk[r] or X.talk.folk)) end
end

-- Items in use -------------------------------------------------------------
function M.equip(it)
  local h=hero()
  local d=X.items[it.id]
  if not d.slot then return end
  for i,q in ipairs(h.pack) do if q==it then table.remove(h.pack,i) break end end
  -- A full pack takes one item more here, so that nothing gets lost when a two-handed weapon frees both hands.
  local function stow(slot) local q=h.gear[slot] h.gear[slot]=nil if q then G.add(q,nil,G.SLOTS+1) end end
  stow(d.slot)
  h.gear[d.slot]=it
  local w=h.gear.weapon
  if d.slot=='weapon' and d.hands==2 then stow('shield') end
  if d.slot=='shield' and w and X.items[w.id].hands==2 then stow('weapon') end
  G.sound('equip') G.recalc() G.tell('gear',d.slot,it)
end
function M.unequip(slot) local h=hero() local it=h.gear[slot] if not it then return end if #h.pack>=G.SLOTS then return deny('Your pack is full.') end h.gear[slot]=nil G.add(it) G.sound('equip') G.recalc() G.tell('gear',slot) end
-- The items of the pack for one slot, the strongest first.
local function worth(it)
  local d=X.items[it.id]
  if d.kind=='weapon' then local a,b=G.damage(it) return (a+b)/d.time end
  return d.ar and G.armour(it) or d.kind=='jewel' and G.value(it) or 0
end
function M.fitting(slot)
  local l={}
  for _,it in ipairs(hero().pack) do if X.items[it.id].slot==slot then l[#l+1]=it end end
  table.sort(l,function(a,b) local p,q=worth(a),worth(b) if p~=q then return p>q end return G.itemName(a)<G.itemName(b) end)
  return l
end
function M.use(it)
  local h=hero()
  local d=X.items[it.id]
  if h.shade then return deny('The dead cannot use that.') end
  if d.slot then M.equip(it) return true end
  if h.wings and (d.house or it.id=='boat' or it.id=='rod') then return deny('Land first.') end
  -- An item of a pack can have its own use.
  if d.use then return d.use(it,h) end
  if d.heal=='bandage' then
    if h.bandage then return false end
    if h.hp>=h.max and not h.poison and not h.bleed then return deny('You have no wounds.') end
    h.bleed=nil
    G.take(it.id,1) h.bandage,h.loose=3.4-h.stat.grace*.014,0 G.sound('equip') G.say('You bind your wounds.') return true
  elseif d.potion then
    if (h.potionT or 0)>G.time then return deny('You must wait before the next potion.') end
    local p=d.potion
    if p=='heal' then if h.hp>=h.max then return deny('You have no wounds.') end G.heal(45+h.skills.alchemy*.3) elseif p=='mana' then h.mana=min(h.maxMana,h.mana+40+h.skills.alchemy*.3) elseif p=='cure' then h.poison,h.poisonT=nil,0 elseif p=='vigor' then h.stam=h.maxStam elseif p=='swift' then h.swift=40 elseif p=='night' then h.night=240 elseif p=='venom' then h.venom=12 end
    h.potionT=G.time+4 G.take(it.id,1) G.act(h,'drink',1.1) G.sound('drink') return true
  elseif d.food then
    if (h.foodT or 0)>G.time then return deny('You are full for now.') end
    h.foodT=G.time+3 h.fed=min(160,(h.fed or 0)+d.food) G.heal(d.food*.35) h.stam=min(h.maxStam,h.stam+d.food*.5)
    if d.boost then h.boost={stat=d.boost[1],n=d.boost[2],t=300} G.recalc() G.say('You feel strong. +'..d.boost[2]..' '..X.markNames[d.boost[1]]..'.') end
    G.take(it.id,1) G.sound('eat') return true
  elseif it.id=='treasure_map' then
    if not it.dig then it.dig=rnd(#P.digs) end
    h.dig=it G.say('A red cross marks the place on your map.','ffda48') G.open('map') return true
  elseif it.id=='boat' then
    if h.y>=LAND then return deny('There is no open water here.') end
    for k=2,6 do for a=0,7 do local x,y=h.x+math.cos(a*.785)*k*.6,h.y+math.sin(a*.785)*k*.6 if World.clear(x,y,.28,true) then G.boats[#G.boats+1]={x=x,y=y} for i,q in ipairs(h.pack) do if q==it then table.remove(h.pack,i) break end end G.weigh() G.sound('splash') G.say('Your boat floats beside you.','ffda48') return true end end end
    return deny('Stand beside open water.')
  elseif d.house then G.open('build',{item=it,plan=d.house}) return true
  elseif it.id=='rod' then return deny('Face open water and press the action button.')
  elseif it.id=='waystone' then if it.place then G.way=it G.cast('homeward') return true end return deny('Bind it with the Bind spell first.')
  elseif it.id=='tome' then G.open('menu',4) return true
  end
  return deny(d.text or 'Nothing happens.')
end
M.quickList={'bandage','heal_potion','mana_potion','cure_potion','vigor_potion','swift_potion','night_potion','venom_flask','roast','cooked_fish','fish_stew','berry_pie','bread','berries'}
function M.quick()
  local h=hero()
  if h.shade then return end
  if G.count(h.quick)==0 then M.nextQuick() end
  for _,it in ipairs(h.pack) do if it.id==h.quick then M.use(it) return end end
  deny('Your quick items are gone.')
end
function M.nextQuick(back)
  local h=hero()
  local at=1 for i,id in ipairs(M.quickList) do if id==h.quick then at=i end end
  for k=1,#M.quickList do local id=M.quickList[(at-1+(back and -k or k))%#M.quickList+1] if G.count(id)>0 then h.quick=id return end end
end
function M.nextSpell(back)
  local h=hero()
  local at=X.spell[h.spell] and X.spell[h.spell].n or 1
  for k=1,#X.spells do local s=X.spells[(at-1+(back and -k or k))%#X.spells+1] if h.spells[s.id] then h.spell=s.id return end end
end

-- Craft --------------------------------------------------------------------
-- A rare metal shows in the forge after the hero has held its ore or its ingot.
function M.knowsMetal(id)
  local h,flag=hero(),'armoury_'..id
  if not X.metal[id].rare or h.flags[flag] then return true end
  if G.count(id)+G.count(id..'_ore')==0 then return false end
  h.flags[flag]=true
  return true
end
function M.recipes(station) local l={} for _,r in ipairs(X.recipes) do if r.station==station and (not r.rare or M.knowsMetal(r.rare)) then l[#l+1]=r end end return l end
function M.partsFor(r,metal)
  local l={}
  for _,p in ipairs(r.parts) do l[#l+1]={p[1]=='metal' and metal or p[1],p[2],p[1]} end
  return l
end
function M.canMake(r,metal)
  for _,p in ipairs(M.partsFor(r,metal)) do if G.count(p[1])<p[2] then return false end end
  return true
end
-- The points of a skill with the help of the worn clothes. X.helps names the property of the clothes for a skill.
function M.points(id) local h=hero() return h.skills[id]+(h.worn[X.helps[id]] or 0) end
function M.chance(r,metal)
  local hard=r.diff
  for _,p in ipairs(r.parts) do if p[1]=='metal' then hard=max(hard,X.metal[metal].skill+r.diff*.3) end end
  return math.max(.05,min(1,.55+(hero().skills[r.skill]+(hero().worn.craft or 0)-hard)*.025)),hard
end
-- The part of a recipe that a failure does not waste, or nil. The row of the item has the field safe.
function M.safePart(r) for _,p in ipairs(r.parts) do if X.items[p[1]] and X.items[p[1]].safe then return p[1] end end end
-- How hard a recipe is as a lesson. The hardest recipe of each skill teaches up to 100, also when the kitchen and the kettle know nothing that
-- is as hard as a plate of ember.
local top
function M.lesson(r,hard)
  if not top then top={} for _,q in ipairs(X.recipes) do top[q.skill]=max(top[q.skill] or 1,q.diff) end end
  return max(hard+6,min(hero().skills[r.skill],hard+6+max(0,94-top[r.skill])*r.diff/top[r.skill]))
end
function M.make(r,metal)
  local h=hero()
  if not M.canMake(r,metal) then return deny('You do not have the parts.') end
  if #h.pack>=G.SLOTS then return deny('Your pack is full.') end
  local chance,hard=M.chance(r,metal)
  G.train(r.skill,M.lesson(r,hard),1.9)
  G.sound(({forge='anvil',bench='saw',brew='brew',cook='sizzle',weave='loom'})[r.station] or 'saw')
  if rnd()>chance then
    -- A failure wastes about half of the parts. The trophy of a great foe stays whole.
    local whole=M.safePart(r)
    for _,p in ipairs(M.partsFor(r,metal)) do if p[1]~=whole then G.take(p[1],max(1,floor(p[2]/2))) end end
    G.say('You fail to make the '..X.items[r.id].name..'.'..(whole and ' The '..X.items[whole].name..' is still whole.' or ''),'ff6a7a') return false
  end
  -- Good clothes for work save the parts now and then. A part that nobody can buy never comes back.
  if rnd()*100<(h.worn.thrift or 0) and not M.safePart(r) then G.say('You waste nothing. The parts stay in your pack.','aade78')
  else for _,p in ipairs(M.partsFor(r,metal)) do G.take(p[1],p[2]) end end
  local it
  local d=X.items[r.id]
  -- A jewel of the deep has marks of its own.
  if d.fixed then it=G.relic(r.id)
  elseif r.magic then it=G.loot(4,2) it.id=r.id it.mat=nil local ok={} for k,v in pairs(it.marks or {}) do for _,w in ipairs(X.mark[k][5]) do if w=='jewel' then ok[k]=v end end end if not next(ok) then ok.luck=10 end it.marks=ok it.q=nil
  else
    it=G.item(r.id,r.n)
    if d.slot then
      if metal and r.parts[1][1]=='metal' then it.mat=metal end
      local fine=(h.skills[r.skill]-hard)*.012
      if rnd()<fine*.35 then it.q=2 elseif rnd()<fine+.08 then it.q=1 end
      if it.q==2 then G.say('A masterwork!','ffda48') G.sound('rank') it.maker=h.name end
    end
  end
  if not d.stack then it.made=r.magic and 'magic' or true end
  G.add(it)
  G.say('You make '..G.itemName(it)..'.','65faff')
  return it
end
function M.repairCost() local c,l=0,{} for _,s in ipairs(X.slots) do local it=hero().gear[s.id] if it and (it.wear or 0)>0 then c=c+G.value(it)*it.wear/260+2 l[#l+1]=it end end return floor(c),l end

-- Trade --------------------------------------------------------------------
-- What the shops ask for all parts of an item, or nil when a part comes only from the land. A part can have parts of its own.
local sold
local function parts(it,h)
  if not sold then sold={} for _,s in pairs(X.shops) do for _,list in ipairs{s.sell or {},s.more or {}} do for _,id in ipairs(list) do sold[id]=true end end end end
  if h>3 then return end
  local best
  for _,r in ipairs(X.recipes) do if r.id==it.id then
    local sum=0
    for _,p in ipairs(r.parts) do
      local least
      for _,id in ipairs(p[1]=='metal' and {it.mat or 'iron'} or X.groups[p[1]] or {p[1]}) do
        local c=sold[id] and M.price{id=id,n=1} or parts({id=id},h+1)
        if c and (not least or c<least) then least=c end
      end
      if not least then sum=nil break end
      sum=sum+least*p[2]
    end
    if sum then sum=sum/(r.n or 1) best=best and min(best,sum) or sum end
  end end
  return best
end
function M.partsPrice(it) return parts(it,1) end
function M.price(it,selling)
  local h=hero()
  local k=1-math.max(-.15,min(.15,h.honour/2500))
  local v=G.value(it)
  -- Fine clothes make a better price, up to a fifth. A trader still never pays more than he asks.
  local deal=min(20,h.worn.deal or 0)/100
  if selling then
    local rate=.45*(2-k)*(1+deal)
    -- A trader knows what the parts of a thing cost. When all of them lie in the shops, he never pays that much, also
    -- when the hero wears clothes that save parts and money. So nobody gets rich between two shops, and wood, ore and hides from the land keep
    -- their worth. The marks of a find keep their price.
    if it.made or X.items[it.id].stack then
      local cost=M.partsPrice(it)
      if cost then
        local plain=v
        if it.marks and it.made~='magic' then plain=G.value{id=it.id,mat=it.mat,q=it.q,wear=it.wear} end
        v=v-max(0,plain-cost/(1-deal)*.63/rate)
      end
    end
    return max(0,floor(v*rate))
  end
  return max(1,math.ceil(v*k*1.1*(1-deal)))
end
function M.stock(role,mob)
  -- Each shop keeps its stock for one day.
  local day=floor(G.clock/G.DAY)
  local n=mob.npc
  if n.stockDay~=day then
    n.stockDay,n.stock=day,{}
    -- A shop has rows that it always sells. more holds goods that change, and show is their number for one day. They come first.
    local list,more={unpack(X.shops[role].sell)},{unpack(X.shops[role].more or {})}
    for k=1,min(#more,X.shops[role].show or #more) do table.insert(list,k,table.remove(more,rnd(#more))) end
    for _,id in ipairs(list) do
      local d=X.items[id]
      local it=G.item(id,d.stack and (d.kind=='ammo' and 100 or 20) or 1)
      if (d.kind=='weapon' or d.metal) and d.style~='staff' and d.skill~='archery' then it.mat='iron' end
      if id=='treasure_map' then it.dig=rnd(#P.digs) end
      n.stock[#n.stock+1]=it
    end
    if role=='smith' or role=='bow' or role=='goods' then for _=1,2 do local it=G.loot(rnd(1,3),1) n.stock[#n.stock+1]=it end end
    G.tell('stock',role,n.stock)
  end
  return n.stock
end
-- A shop buys the kinds of items in its list, and each single item that the list names.
function M.buys(role,it)
  local d=X.items[it.id]
  if d.kind=='key' or d.named then return false end
  for _,q in ipairs(X.shops[role].buy) do if q==d.kind or q==d.id then return true end end
  return false
end
function M.buy(it,n,stock)
  local h=hero()
  local one=G.copy(it)
  local cost=M.price(one)*n
  if h.gold<cost then return deny('You need '..cost..' gold.') end
  one.n=n
  if not G.add(one) then return deny('Your pack is full.') end
  h.gold=h.gold-cost G.sound('coin')
  if it.marks or it.dye then for i,q in ipairs(stock) do if q==it then table.remove(stock,i) end end end
  return true
end
function M.sell(it,n)
  local h=hero()
  local one=G.copy(it)
  h.gold=h.gold+M.price(one,true)*n
  it.n=it.n-n
  if it.n<=0 then for i,q in ipairs(h.pack) do if q==it then table.remove(h.pack,i) end end end
  G.weigh() G.sound('coin')
end
function M.teachCost(id) return 40+floor(hero().skills[id]*9) end
function M.teach(id)
  local h=hero()
  if h.skills[id]>=30 then return deny('Only practice can teach you more.') end
  local c=M.teachCost(id)
  if h.gold<c then return deny('You need '..c..' gold.') end
  if G.skillTotal()+5>X.SKILLCAP then return deny('You cannot learn more. Let a skill fade first.') end
  h.gold=h.gold-c h.skills[id]=min(30,h.skills[id]+5) G.sound('rank') G.say(X.skill[id].name..' rises to '..floor(h.skills[id])..'.','65faff')
end
function M.spellCost(s) return ({60,240,700,1600})[s.circle]+s.n*5 end
function M.learn(s) local h=hero() local c=M.spellCost(s) if h.spells[s.id] then return deny('You know that spell.') end if h.gold<c then return deny('You need '..c..' gold.') end h.gold=h.gold-c h.spells[s.id]=true G.sound('rank') G.say('You learn '..s.name..'.','ffda48') end

-- Jobs ---------------------------------------------------------------------
local huntable={{'orc','wolf','rat','slime','bandit'},{'orc','ogre','bear','troll','orc_archer'},{'spider','drowned','snake','slime','wraith'},{'frost_wolf','skeleton','troll','ice_golem','ettin'},{'imp','ember_slime','scorpion','ember_golem','gargoyle'},{'spider','wolf','boar','bear','treant'},{'scorpion','sand_snake','bandit','harpy','golem'},{'slime','bandit','harpy','snake','orc'}}
local wanted={{'log',12},{'iron',8},{'hide',10},{'redcap',12},{'wool',8},{'cooked_fish',6},{'board',14},{'moonbell',10},{'copper',10},{'silk',8},{'roast',8},{'heal_potion',4}}
-- Nobody sends the hero to a hidden town before the hero finds it.
local function known(t) return not P.towns[t].hidden or hero().towns[t] end
function M.townHere() local r=World.region[World.at(hero().x,hero().y)] return r>100 and r<200 and r-100 or 1 end
function M.jobs(t)
  local day=floor(G.clock/G.DAY)
  local key=day..':'..t
  if not G.jobs[key] then
    local l={}
    for k=1,5 do
      local kind=k<=2 and 'hunt' or k==3 and 'bring' or k==4 and 'deliver' or pick{'hunt','bring'}
      local q={kind=kind,town=t,have=0}
      if kind=='hunt' then local id=pick(huntable[t] or P.towns[t].hunts or huntable[1]) local c=X.creatures[id] q.mob,q.n=id,c.xp>40 and rnd(2,3) or c.xp>20 and rnd(3,5) or rnd(5,8) q.gold=floor((c.xp*2.6+14)*q.n*.8) q.title='Hunt '..q.n..' '..c.name q.text='Kill '..q.n..' of these: '..c.name..'.'
      elseif kind=='bring' then local w=pick(wanted) q.item,q.n=w[1],w[2] q.gold=floor(X.items[w[1]].value*w[2]*1.7+30) q.title='Bring '..w[2]..' '..X.items[w[1]].name q.text='Bring the goods back to this board.'
      else local list={} for _,p in ipairs(P.people) do if p.town and p.town~=t and p.title and p.role~='guard' and known(p.town) then list[#list+1]=p end end local p=pick(list) q.to,q.toTown=p.name,p.town local a,b=P.towns[t],P.towns[p.town] q.gold=60+floor(sqrt((a.x-b.x)^2+(a.y-b.y)^2)*.9) q.title='Letter to '..P.towns[p.town].name q.text='Take a letter to '..p.name..', '..p.title..' in '..P.towns[p.town].name..'.' end
      l[k]=q
    end
    G.jobs[key]=l
  end
  return G.jobs[key]
end
function M.accept(q)
  local h=hero()
  for _,k in ipairs(h.quests) do if k==q then return deny('You have this job.') end end
  if #h.quests>=6 then return deny('You carry six jobs already.') end
  if q.taken then return deny('Someone has taken that job.') end
  q.taken=true h.quests[#h.quests+1]=q
  if q.kind=='deliver' then G.give('letter') end
  G.sound('rank') G.say('New job: '..q.title..'.','ffda48')
end
-- The goods of a job in the pack. A job with the field dye asks for a colour, and dye is the family of the colour.
local function asked(q,it) local d=it.dye and X.dyes[it.dye] return it.id==q.item and d and d.family==q.dye end
function M.gathered(q)
  if not q.dye then return G.count(q.item) end
  local n=0 for _,it in ipairs(hero().pack) do if asked(q,it) then n=n+1 end end
  return n
end
local function handOver(q)
  if not q.dye then return G.take(q.item,q.n) end
  -- The cheapest piece goes first, so a piece with marks stays with the hero.
  local pack=hero().pack
  for _=1,q.n do
    local at for i,it in ipairs(pack) do if asked(q,it) and (not at or G.value(it)<G.value(pack[at])) then at=i end end
    if at then table.remove(pack,at) end
  end
  G.weigh()
end
function M.ready(q) if q.kind=='hunt' then return q.have>=q.n elseif q.kind=='bring' then return M.gathered(q)>=q.n end return false end
function M.finish(q,m)
  local h=hero()
  -- A tabard in the colours of a town makes a job pay more.
  local pay=floor(q.gold*(100+(h.worn.pay or 0))/100)
  if q.kind=='bring' then handOver(q) elseif q.kind=='deliver' then G.take('letter',1) if m then G.speak(m,'At last. Thank you.') end end
  for i,k in ipairs(h.quests) do if k==q then table.remove(h.quests,i) end end
  h.gold=h.gold+pay h.fame=h.fame+6+q.gold/40 h.honour=h.honour+8+q.gold/50 h.done=h.done+1
  if m and m.escort then m.escort=nil end
  G.tell('job',q,m)
  G.sound('triumph') G.say('Job done: '..q.title..'. You earn '..pay..' gold.','ffda48')
  if h.done%4==0 then local it=G.loot(min(6,1+floor(h.done/4)),1) if G.add(it) then G.say('A grateful town adds '..G.itemName(it)..'.','ffda48') end end
end
function M.drop(q) local h=hero() for i,k in ipairs(h.quests) do if k==q then table.remove(h.quests,i) end end if q.kind=='deliver' then G.take('letter',1) end q.taken=nil for _,m in ipairs(G.mobs) do if m.escort==q then m.escort=nil end end end
function M.escort(m)
  local here=M.townHere()
  local t repeat t=rnd(#P.towns) until t~=here and known(t)
  local a,b=P.towns[here],P.towns[t]
  return {kind='escort',town=here,toTown=t,have=0,title='Escort to '..b.name,gold=110+floor(sqrt((a.x-b.x)^2+(a.y-b.y)^2)*1.5),text='Bring '..m.name..' to '..b.name..'.',who=m.name}
end
function M.startEscort(m,q) local h=hero() h.quests[#h.quests+1]=q m.escort=q m.def.hp=160 m.max,m.hp=160,160 G.speak(m,'Lead on. I will keep close.') G.sound('rank') end
function M.watchEscort()
  local h=hero()
  local r=World.region[World.at(h.x,h.y)]
  for _,m in ipairs(G.mobs) do if m.escort and r==100+m.escort.toTown and G.dist(m,h)<6 then G.speak(m,'We made it!') m.hx,m.hy=m.x,m.y M.finish(m.escort,m) end end
end

-- Pets ---------------------------------------------------------------------
-- Take the record of a creature out of the pets or the steeds.
local function forget(p) for i,q in ipairs(hero().pets) do if q==p then table.remove(hero().pets,i) return end end if hero().steeds[p.mob]==p then G.lose(p) end end
-- Set the beast of this record free. It can be far from the hero, or below him.
function M.setFree(p)
  local h=hero()
  local name=G.steedName(p)
  forget(p)
  local m=G.findPet(p)
  if m then
    m.pet,m.steed,m.calm,m.comes=nil,nil,nil,nil
    m.side,m.fighter,m.stay,m.angry,m.meek=X.creatures[m.mob].side,nil,nil,nil,60
    G.saddle(m)
  end
  G.focus=nil
  G.say('You set '..name:gsub('^The','the')..' free.') h.honour=h.honour+3
end
function M.release(m) M.setFree(m.pet) end
function M.board(m)
  local h=hero()
  if m.steed then return deny('A steed needs no place here. It waits for your call.') end
  if #h.stable>=8 then return deny('The stable is full.') end
  forget(m.pet)
  m.pet.hp=nil h.stable[#h.stable+1]=m.pet m.dead=true G.say('The stable takes the '..m.name..'.') G.sound('coin')
end
-- A beast from the stable that can carry a rider is a steed again, when the hero has none of its kind.
function M.claim(i)
  local h=hero()
  local p=h.stable[i]
  local steed=X.creatures[p.mob].ride and not h.steeds[p.mob]
  if not steed and not G.hasPlace(p.mob) then return deny(G.noPlace(p.mob)) end
  table.remove(h.stable,i)
  if steed then h.steeds[p.mob],h.steed=p,p.mob G.say(G.steedName(p)..' is your steed.') else h.pets[#h.pets+1]=p end
  G.callPet(p,G.place(h.x+1,h.y+1)) G.sound('coin')
end
function M.buyHorse()
  local h=hero()
  if h.steeds.horse then return deny('You have a horse already.') end
  if h.gold<450 then return deny('You need 450 gold.') end
  h.gold=h.gold-450
  G.callPet(G.win('horse'),G.place(h.x+1,h.y+1))
  G.sound('coin') G.say('The horse is yours. Press '..G.key('r2')..' to call it.','ffda48')
end
-- Buy the cloth i of X.cloths for the steed p. Without i, the steed gives its cloth back.
function M.buyCloth(p,i)
  local h,c=hero(),i and X.cloths[i]
  if p.cloth==i then return deny(i and 'It wears this cloth already.' or 'It wears no cloth.') end
  if c and h.gold<c.price then return deny('You need '..c.price..' gold.') end
  if c then h.gold=h.gold-c.price end
  p.cloth,h.dirty=i,true
  local m=G.findPet(p)
  if m then G.saddle(m) end
  G.sound(c and 'coin' or 'equip') G.say(c and p.name..' wears the '..c.name:lower()..' cloth with pride.' or p.name..' feels the wind again.','ffda48')
  return true
end

-- Houses -------------------------------------------------------------------
function M.siteFor(plan)
  local h=hero()
  local p=X.houses[plan]
  local cx,cy=floor(h.x+h.fx*(p.w/2+2)),floor(h.y+h.fy*(p.h/2+2))
  return cx-floor(p.w/2),cy-floor(p.h/2)
end
-- A later version of the map can change the ground of a new place, so nobody builds there. A place with homes=true is open.
local function taken(x0,y0,x1,y1)
  local list=P.late
  if list then for i=1,#list do local r=list[i] if not r.homes and x0<=r.x1 and x1>=r.x0 and y0<=r.y1 and y1>=r.y0 then return r end end end
end
function M.canBuild(plan,x0,y0)
  local p=X.houses[plan]
  if y0+p.h+2>=LAND or x0<4 or y0<4 or x0+p.w+4>=W then return false,'The ground is not suitable.' end
  if taken(x0-1,y0-1,x0+p.w+1,y0+p.h+1) then return false,'Nobody may build here.' end
  if not World.number() then return false,'The realm has no room for one more house.' end
  local lo,hi=999,0
  for y=y0-1,y0+p.h+1 do for x=x0-1,x0+p.w+1 do
    local i=y*W+x
    local r=World.region[i]
    if r==0 or r>=100 then return false,'You cannot build in a town.' end
    if World.floor[i]>0 or World.build[i]>0 or World.block[i]>=2 then return false,'Something is in the way.' end
    local t=World.thing[i]
    if t>0 and D.things[t].solid then return false,'Clear the trees and stones first.' end
    lo,hi=min(lo,World.height[i]),max(hi,World.height[i])
    if World.terrain[i]<=D.t.lava then return false,'The ground is too wet.' end
  end end
  if hi-lo>7 then return false,'The ground is too steep.' end
  for _,q in ipairs(P.spawns) do if q.lord and (q.x-x0)^2+(q.y-y0)^2<200 then return false,'This land belongs to a lord.' end end
  return true
end
local function raise(q)
  local p=X.houses[q.plan]
  local things={}
  for _,t in ipairs(p.things) do things[#things+1]={t[1],t[2],t[3]} end
  for i,s in ipairs(q.add) do local at=p.slots[i] if at then things[#things+1]={s,at[1],at[2]} end end
  local b={x0=q.x,y0=q.y,x1=q.x+p.w-1,y1=q.y+p.h-1,roof=p.roof,wall=p.wall,floor=p.floor,dx=q.x+floor(p.w/2),dy=q.y+p.h-1,things=things,house=q,kind='house'}
  q.build=World.raise(b)
  q.sx,q.sy=b.dx+2,q.y+p.h
  for x=q.x,q.x+p.w-1 do local i=(q.y+p.h)*W+x if World.thing[i]>0 then World.set(x,q.y+p.h,nil) end end
  World.set(q.sx,q.sy,'houseplot')
end
-- A new place can stand on the ground of a house in an old save. The hero gets the deed back, and the bank takes what the house held.
-- This changes the table of the save before the game reads it, and it returns the lines for the hero.
local function moveOut(s)
  local h,lines=s.hero,{}
  if type(s.houses)~='table' then return lines end
  for i=#s.houses,1,-1 do
    local q=s.houses[i]
    local p=type(q)=='table' and X.houses[q.plan]
    if p and tonumber(q.x) and tonumber(q.y) and taken(q.x,q.y,q.x+p.w,q.y+p.h) then
      table.remove(s.houses,i)
      for _,k in ipairs{'pack','bank'} do if type(h[k])~='table' then h[k]={} end end
      local items,gold=0,0
      local deed for id,d in pairs(X.items) do if d.house==q.plan then deed=id end end
      local l=#h.pack<G.SLOTS and h.pack or h.bank
      l[#l+1]=G.item(deed)
      for _,t in ipairs(type(q.store)=='table' and q.store or {}) do
        local n,same=t.n or 1
        items=items+n
        if X.items[t.id] and X.items[t.id].stack and not t.marks then for _,b in ipairs(h.bank) do if b.id==t.id then same=b end end end
        if same then same.n=(same.n or 1)+n else h.bank[#h.bank+1]=t end
      end
      for _,a in ipairs(type(q.add)=='table' and q.add or {}) do for _,t in pairs(X.stationThings) do if t[1]==a then gold=gold+t[2] end end end
      h.bankGold=(tonumber(h.bankGold) or 0)+gold
      lines[#lines+1]='A new place stands where your '..p.name..' was. You have its deed again.'
      if items>0 or gold>0 then lines[#lines+1]='The bank keeps '..(items>0 and items..' items' or '')..(items>0 and gold>0 and ' and ' or '')..(gold>0 and gold..' gold' or '')..' from the house.' end
    end
  end
  return lines
end
function M.build(it,plan,x0,y0)
  local ok,why=M.canBuild(plan,x0,y0)
  if not ok then return deny(why) end
  local h=hero()
  for i,q in ipairs(h.pack) do if q==it then table.remove(h.pack,i) break end end
  local q={plan=plan,x=x0,y=y0,store={},add={}}
  G.houses[#G.houses+1]=q
  raise(q)
  G.sound('triumph') G.say('Your '..X.houses[plan].name..' stands. The sign manages it.','ffda48')
  M.save()
  return true
end
function M.addStation(q,k)
  local h=hero()
  local s=X.stationThings[k]
  if #q.add>=#X.houses[q.plan].slots then return deny('The house has no more room.') end
  if h.gold<s[2] then return deny('You need '..s[2]..' gold.') end
  h.gold=h.gold-s[2] q.add[#q.add+1]=s[1]
  local at=X.houses[q.plan].slots[#q.add]
  World.set(q.x+at[1],q.y+at[2],s[1]) G.sound('anvil') G.say('The house gains a new station.')
end
function M.raze(q)
  local h=hero()
  for _,it in ipairs(q.store) do if not G.add(it) then return deny('Empty the chest first.') end end
  q.store={}
  World.raze(q.build) World.set(q.sx,q.sy,nil)
  for i,k in ipairs(G.houses) do if k==q then table.remove(G.houses,i) end end
  h.gold=h.gold+floor(X.houses[q.plan].price*.7) G.sound('fallbig') G.say('You sell the house for '..floor(X.houses[q.plan].price*.7)..' gold.')
end

-- Clock and saves ----------------------------------------------------------
local clockAt,clockText
-- The lairs of the lords and the bosses that the hero knows. He knows the lords of the story after his talk with the Warden, and another
-- lord or a boss after he found the lair or met its owner. A lair in a cave has its sign at the door on the land.
-- left is the time of play until the return, 0 for an owner at home, and nil for one who never returns.
function M.lairs()
  local h,l=hero(),{}
  local function cave(d) for i,q in ipairs(P.dungeons) do if q==d then return i end end end
  for _,s in ipairs(P.spawns) do
    local c=X.creatures[s.k]
    if c and (c.lord and s.lord or c.boss and (s.lord or not c.boss.lair)) then
      local x,y,d=s.x,s.y
      for _=1,4 do if y>=LAND then d=World.level(x,y) if d then x,y=d.ex,d.ey end end end
      local b=not c.lord and h.bosses[s.k]
      if y<LAND and (b or c.lord and (h.story>=2 or h.lords and h.lords[s.k]) or d and h.found and h.found[cave(d)]) then
        local name=b and c.boss.name or (b or c.lord) and c.name or 'A great foe'
        local left if not c.lord then left=max(0,(b and b.back or 0)-h.play) elseif not G.gone(s) then left=0 end
        l[#l+1]={x=x,y=y,name=name,left=left,news=not left and 'fallen' or left>0 and G.returns(left) or nil}
      end
    end
  end
  return l
end
function M.clock() local t=floor(G.clock%G.DAY) if t~=clockAt then clockAt,clockText=t,('%02d:%02d'):format(floor(t/60),t%60) end return clockText end
function M.day() return floor(G.clock/G.DAY)+1 end
function M.sun() local a,b=Sky.sun(G.clock) return ('Sun %02d:%02d to %02d:%02d'):format(floor(a),floor(a%1*60),floor(b),floor(b%1*60)) end
local function dump(v,out)
  local t=type(v)
  if t=='table' then
    out[#out+1]='{'
    for k,x in pairs(v) do local tk=type(k) if (tk=='number' or tk=='string') and type(x)~='function' and type(x)~='cdata' and type(x)~='userdata' then out[#out+1]=tk=='number' and '['..k..']=' or ('[%q]='):format(k) dump(x,out) out[#out+1]=',' end end
    out[#out+1]='}'
  elseif t=='string' then out[#out+1]=('%q'):format(v)
  elseif t=='number' then out[#out+1]=(v~=v or v==math.huge or v==-math.huge) and '0' or v==floor(v) and ('%d'):format(v) or ('%.3f'):format(v)
  else out[#out+1]=tostring(v) end
end
local keep={'x','y','name','style','calling','hp','mana','stam','base','skills','mode','pack','gear','bank','bankGold','gold','fame','honour','spells','spell','quick','arches','towns','story','seals','quests','done','kills','pets','stable','deaths','play','lords','won','shade','boat','mount','lamp','fed','paid','found','bosses','champions','flags','rep'}
keep[#keep+1]='warned'      -- The hero has read the hint about the marks on the ground.
for _,k in ipairs{'steeds','steed','tries'} do keep[#keep+1]=k end
function M.pack()
  local h=hero()
  local s={version=2,clock=G.clock,sky=Sky.save(G.weather),hero={},houses={},boats=G.boats}
  for _,k in ipairs(keep) do s.hero[k]=h[k] end
  for _,m in ipairs(G.mobs) do if m.pet then m.pet.hp=floor(m.hp) end end
  for i,it in ipairs(h.pack) do if it==h.dig then s.hero.digIndex=i end end
  for i,q in ipairs(G.houses) do s.houses[i]={plan=q.plan,x=q.x,y=q.y,store=q.store,add=q.add} end
  s.hero.ropes=h.ropes
  s.escorts=nil
  local quests={} for _,q in ipairs(h.quests) do if q.kind~='escort' then quests[#quests+1]=q end end
  s.hero.quests=quests
  G.tell('save',s,h)
  local out={'return '} dump(s,out)
  return table.concat(out)
end
-- A number inside its limits, or else.
local function num(v,lo,hi,other)
  v=tonumber(v)
  if not v or v~=v then return other end
  return max(lo,min(hi,v))
end
local BIG=1e9
-- The title page shows these three fields.
local function label(s)
  local h=s.hero
  h.name,h.calling,s.clock=tostring(h.name or 'Wanderer'),tostring(h.calling or X.callings[1].name),num(s.clock,0,BIG,8*60)
  return s
end
function M.parse(text)
  if not text or #text<20 or text:sub(1,8)~='return {' then return nil end
  local fn=(loadstring or load)(text)
  if not fn then return nil end
  setfenv(fn,{})
  local ok,s=pcall(fn)
  if ok and type(s)=='table' and (s.version==1 or s.version==2) and type(s.hero)=='table' and s.hero.x then return label(s) end
end
-- A save can hold content of another version of the game. Remove what this realm does not know, and return the names.
-- A table or a number that is absent or damaged gets its first value.
local tables={'base','skills','mode','pack','gear','bank','spells','arches','towns','seals','quests','pets','stable','lords','found','bosses','flags','steeds','tries','rep'}
local numbers={hp=1,mana=0,stam=0,bankGold=0,gold=0,fame=0,honour=0,story=1,done=0,kills=0,deaths=0,play=0,champions=0}
local modes={raise=true,hold=true,fade=true}
local function sift(s)
  local h,gone,named=label(s).hero,{},{}
  for _,k in ipairs(tables) do if type(h[k])~='table' then h[k]={} end end
  for k,v in pairs(numbers) do h[k]=num(h[k],k=='honour' and -BIG or 0,BIG,v) end
  for _,k in ipairs{'lamp','fed','paid'} do h[k]=num(h[k],0,BIG) end
  for _,k in ipairs{'might','grace','wit'} do h.base[k]=num(h.base[k],1,200,25) end
  h.hp,h.story=h.shade and 0 or max(1,h.hp),max(1,min(4,floor(h.story)))
  if type(h.style)~='table' then h.style={} end
  local looks=require 'hero'
  for k,list in pairs{skin=looks.skins,face=looks.faces,eye=looks.eyes,cut=looks.cuts,hair=looks.hairs,shirt=looks.shirts} do h.style[k]=floor(num(h.style[k],1,#list,1)) end
  -- A realm from before the beards had their own row has the beard in the number of the hair.
  h.style.cut,h.style.beard=looks.hair(h.style)
  h.style.beard=floor(num(h.style.beard,1,#looks.beards,1))
  -- hue is the dye of the hair, and tint the one of the shirt.
  for _,k in ipairs{'hue','tint'} do if not (X.dyes or {})[h.style[k] or ''] then h.style[k]=nil end end
  -- An older save has no voice, so the hair gives one.
  if h.style.voice~=1 and h.style.voice~=2 then h.style.voice=nil end
  for _,k in ipairs{'houses','boats'} do if type(s[k])~='table' then s[k]={} end end
  local function lose(name)
    name=tostring(name):gsub('_',' ')
    if not named[name] then named[name]=true gone[#gone+1]=name end
    return false
  end
  local function item(it)
    local d=type(it)=='table' and X.items[it.id]
    if not d then return lose(type(it)=='table' and (it.name or it.id) or 'item') end
    it.n,it.q,it.wear=max(1,floor(num(it.n,1,BIG,1))),num(it.q,0,2),num(it.wear,0,100)
    if it.q then it.q=floor(it.q) end
    if it.mat and not X.metal[it.mat] then it.mat=(d.metal or d.kind=='weapon') and 'iron' or nil end
    if type(it.marks)~='table' then it.marks=nil else
      for k,v in pairs(it.marks) do it.marks[k]=X.mark[k] and num(v,0,1000) or nil end
      if not next(it.marks) then it.marks=nil end
    end
    -- An unknown dye goes away, and so does the form of an item for another slot. The item itself stays.
    if it.dye and not (X.dyes or {})[it.dye] then it.dye=nil end
    if it.guise and (X.items[it.guise] or {}).slot~=d.slot then it.guise=nil end
    -- suit tells to which saved outfits an item belongs: 1 is the first, 2 the second and 3 both.
    if it.suit~=1 and it.suit~=2 and it.suit~=3 or not d.slot then it.suit=nil end
    -- A marked place needs a point inside the world.
    local function point(p) return type(p)=='table' and p.name and p.x and p.y and num(p.x,1,W-2)==p.x and num(p.y,1,D.H-2)==p.y end
    if point(it.place) then it.place.name=tostring(it.place.name) else it.place=nil end
    -- An item of a pack can check its own fields.
    if d.fair then d.fair(it,point,num) end
    if it.name then it.name=tostring(it.name) end
    if it.maker then it.maker=tostring(it.maker) end
    if it.dig and not P.digs[it.dig] then it.dig=nil end
    return true
  end
  local function beast(p)
    if type(p)~='table' or not X.creatures[p.mob] then return lose(type(p)=='table' and (p.name or p.mob) or 'beast') end
    p.name,p.hp=tostring(p.name or X.creatures[p.mob].name),num(p.hp,1,BIG)
    return true
  end
  local function job(q)
    if type(q)~='table' then return lose('job') end
    q.title,q.text,q.gold,q.have=tostring(q.title or 'Job'),tostring(q.text or ''),num(q.gold,0,BIG,0),num(q.have,0,BIG,0)
    local known=P.towns[q.town] and (q.kind=='deliver' and P.towns[q.toTown] and q.to or num(q.n,1,BIG) and (q.kind=='hunt' and X.creatures[q.mob] or q.kind=='bring' and (X.items[q.item] or X.groups[q.item]) and (not q.dye or X.family[q.dye])))
    return known and true or lose(q.title)
  end
  -- Remove the wrong entries of a list and close the gaps.
  local function keepGood(list,good)
    local keys,new={},{}
    for k in pairs(list) do if type(k)=='number' then keys[#keys+1]=k end end
    table.sort(keys)
    for _,k in ipairs(keys) do if good(list[k]) then new[#new+1]=list[k] end end
    for k in pairs(list) do list[k]=nil end
    for i,v in ipairs(new) do list[i]=v end
  end
  -- The numbers of the map and the mount count in the lists before anything goes away.
  h.dig,h.mountPet=h.digIndex and h.pack[h.digIndex],h.mountIndex and h.pets[h.mountIndex]
  keepGood(h.pack,item) keepGood(h.bank,item) keepGood(h.pets,beast) keepGood(h.stable,beast) keepGood(h.quests,job)
  -- An item without its slot goes to the pack.
  for slot,it in pairs(h.gear) do if not item(it) then h.gear[slot]=nil elseif not X.slot[slot] or X.items[it.id].slot~=slot then h.gear[slot]=nil h.pack[#h.pack+1]=it end end
  if not (type(h.dig)=='table' and X.items[h.dig.id] and h.dig.dig) then h.dig=nil end
  for id,v in pairs(h.skills) do if not X.skill[id] then h.skills[id]=nil lose(id) else h.skills[id]=num(v,0,100,0) end end
  for id,v in pairs(h.mode) do if not X.skill[id] or not modes[v] then h.mode[id]=nil end end
  for id in pairs(h.spells) do if not X.spell[id] then h.spells[id]=nil lose(id) end end
  if not X.spell[h.spell] then h.spell='spark' end
  if not X.items[h.quick] then h.quick='bandage' end
  for i in pairs(h.arches) do if not P.arches[i] then h.arches[i]=nil lose('arch '..i) end end
  for i in pairs(h.towns) do if not P.towns[i] then h.towns[i]=nil lose('town '..i) end end
  for i in pairs(h.found) do if not P.dungeons[i] then h.found[i]=nil lose('cave '..i) end end
  for id,b in pairs(h.bosses) do if type(b)~='table' then h.bosses[id]=nil else b.n,b.back=num(b.n,0,BIG,0),num(b.back,0,BIG,0) end end
  -- A mount without a kind in this game, or without its beast, leaves the hero on foot. The beast stands beside him.
  if not (h.mount and X.mounts[h.mount]) then if h.mount then lose('saddle') end h.mount=nil end
  -- The steeds have a list of their own. In an older save, the beast below the hero and his first horse are among the pets.
  local steeds,first={},nil
  for mob,p in pairs(h.steeds) do
    local c=X.creatures[mob]
    if type(p)=='table' then p.mob=mob end
    if c and c.ride and X.mounts[c.ride] and beast(p) then
      -- fled is a time of the last play.
      p.fled,p.rest=nil,num(p.rest,0,s.clock+1440)
      steeds[mob],first=p,first or mob
    elseif not c or not c.ride then lose(type(p)=='table' and p.name or mob) end
  end
  h.steeds=steeds
  local function promote(p)
    if steeds[p.mob] or not X.creatures[p.mob].ride then return end
    for i,q in ipairs(h.pets) do if q==p then table.remove(h.pets,i) steeds[p.mob],first=p,first or p.mob return end end
  end
  if h.mount and type(h.mountPet)=='table' and X.creatures[h.mountPet.mob] then promote(h.mountPet) end
  for _,p in ipairs(h.pets) do if p.mob=='horse' then promote(p) break end end
  if not steeds[h.steed] then h.steed=first end
  -- An older version called a tame horse a Wild Horse.
  for mob,p in pairs(steeds) do if p.name==X.creatures[mob].name then p.name=G.tameName(mob) end end
  if h.mount then h.mountPet=steeds[X.mounts[h.mount].mob] end
  if not (h.mount and h.mountPet) then h.mount,h.mountPet=nil,nil end
  for mob,n in pairs(h.tries) do h.tries[mob]=X.creatures[mob] and num(n,0,99) or nil end
  keepGood(s.houses,function(q)
    if type(q)~='table' then return lose('house') end
    q.store,q.add=type(q.store)=='table' and q.store or {},type(q.add)=='table' and q.add or {}
    keepGood(q.store,item) keepGood(q.add,function(k) return D.things[k] and true or lose(k) end)
    local p,x,y=X.houses[q.plan],num(q.x,0,BIG),num(q.y,0,BIG)
    local fits=p and x and y and x>=4 and y>=4 and x+p.w+4<W and y+p.h+2<LAND
    if fits then
      q.x,q.y=floor(x),floor(y)
      -- A town or a tower of this version can stand on the place of the house.
      for j=q.y,q.y+p.h-1 do for i=q.x,q.x+p.w-1 do local b=World.build[j*W+i] if b>0 and b<=(World.stock or 0) then fits=false end end end
    end
    if fits then return true end
    -- The bank keeps the goods of a house without a place, and the price of the house.
    for _,it in ipairs(q.store) do h.bank[#h.bank+1]=it end
    if p then h.bankGold=h.bankGold+p.price end
    return lose(p and p.name or 'house')
  end)
  keepGood(s.boats,function(b) return type(b)=='table' and b.x and b.y and num(b.x,2,W-3)==b.x and num(b.y,2,LAND-3)==b.y end)
  return gone
end
-- Bring the hero to open ground when the place of the save is a wall, water or outside the world.
local function settle(h)
  h.x,h.y=num(h.x,0,W,P.start[1]),num(h.y,0,D.H,P.start[2])
  if h.x>2 and h.y>2 and h.x<W-3 and h.y<D.H-3 then
    if World.clear(h.x,h.y,.26,h.boat) then return end
    h.boat=nil
    local x,y,open=G.place(h.x,h.y)
    if open then h.x,h.y=x,y return end
  end
  local t=G.nearestTown()
  h.x,h.y=G.place(t.x,t.y+3)
end
function M.unpack(s)
  local moved=moveOut(s)
  local h=s.hero
  local gone=sift(s)
  h.stat={might=h.base.might,grace=h.base.grace,wit=h.base.wit}
  h.z,h.fx,h.fy,h.look,h.shadow,h.hero,h.side,h.cool=0,.7,.7,true,2,true,'hero',0
  for _,sk in ipairs(X.skills) do h.skills[sk.id]=h.skills[sk.id] or 0 h.mode[sk.id]=h.mode[sk.id] or 'raise' end
  G.hero=h
  G.houses={}
  G.bind(h)
  G.reset()
  G.clock=s.clock
  if type(s.sky)=='table' then Sky.load(G.weather,s.sky) end
  for _,q in ipairs(s.houses) do G.houses[#G.houses+1]=q raise(q) end
  G.boats=s.boats or {}
  -- The ropes that the hero knows hang in their shafts again.
  if type(h.ropes)~='table' then h.ropes=nil end
  if h.ropes then for _,d in ipairs(P.dungeons) do for _,q in ipairs(d.ropes or {}) do if h.ropes[q.key] then World.set(q.tx,q.ty,'shaft_open') end end end end
  -- The map can differ from the map of the save, so bring the boats and the hero to free places.
  local function free(e,boat)
    if World.clear(e.x,e.y,.26,boat) then return true end
    local x,y=World.shore(e.x,e.y,boat)
    if x then e.x,e.y=x,y return true end
  end
  for i=#G.boats,1,-1 do if not free(G.boats[i],true) then table.remove(G.boats,i) end end
  if not free(h,h.boat) then h.x,h.y,h.boat=P.start[1],P.start[2],nil end
  if h.shade then h.alpha=120 end
  settle(h)
  local hp,mana,stam=h.hp,h.mana,h.stam
  G.recalc()
  h.hp,h.mana,h.stam=min(hp,h.max),min(mana,h.maxMana),min(stam,h.maxStam)
  h.z=World.z(h.x,h.y)
  for _,text in ipairs(moved) do G.say(text,'ffda48') end
  for _,p in ipairs(h.pets) do local x,y=G.place(h.x+1,h.y+1) G.callPet(p,x,y) end
  G.waits()
  G.tell('load',h,s)
  G.jump=true
  G.populate(true) G.visit()
  G.say('Welcome back, '..h.name..'.','ffda48')
  if #gone>0 then G.say('This realm does not know these things, so they are gone: '..table.concat(gone,', ',1,min(8,#gone))..(#gone>8 and ' and '..#gone-8 ..' more.' or '.'),'ffb0a0') end
end
-- Characters -----------------------------------------------------------------------------
-- Each hero has a realm of his own in a save of his own. The first one keeps the file name of the versions with one hero.
-- A small card beside the save holds what the title screen shows, so the list does not read the large files.
M.SLOTS,M.slot=8,1
local function file(n,kind) return (n>1 and 'realm'..n or 'realm')..'.'..kind end
M.file=file
local function card(s)
  local h=s.hero
  local gear={}
  for slot,it in pairs(type(h.gear)=='table' and h.gear or {}) do if type(it)=='table' then gear[slot]={id=it.id,mat=it.mat,dye=it.dye,guise=it.guise,n=1} end end
  return {name=h.name,calling=h.calling,day=floor(s.clock/1440)+1,play=floor(tonumber(h.play) or 0),shade=h.shade and true or nil,style=h.style,gear=gear}
end
-- Remove from a card what this version does not know, so that its figure can be drawn.
local function fair(c)
  if type(c)~='table' or type(c.name)~='string' or type(c.style)~='table' or type(c.gear)~='table' then return end
  local s={version=2,clock=0,hero={name=c.name,calling=c.calling,style=c.style,gear=c.gear}}
  sift(s)
  c.name,c.calling,c.style,c.gear,c.day=s.hero.name,s.hero.calling,s.hero.style,s.hero.gear,num(c.day,1,BIG,1)
  return c
end
local function read(text)
  if not text or text:sub(1,8)~='return {' then return end
  local fn=(loadstring or load)(text)
  if not fn then return end
  setfenv(fn,{})
  local ok,c=pcall(fn)
  return ok and c or nil
end
-- Return the heroes in the order of their numbers, and the first free number or nil. A save that this version cannot read has the field broken.
function M.heroes()
  local fs=love.filesystem
  local l,free={},nil
  for n=1,M.SLOTS do
    if fs.getInfo(file(n,'sav')) or fs.getInfo(file(n,'bak')) then
      local c=fair(read(fs.read(file(n,'card'))))
      if not c then
        local s=M.load(n)
        c=s and fair(card(s)) or {broken=true,name='A save that this version cannot read',calling=''}
      end
      c.slot,l[#l+1]=n,c
    else free=free or n end
  end
  M.saved=nil
  return l,free
end
-- Delete a hero. The last deleted save stays as gone.sav, so that a mistake is not the end of a realm.
function M.forget(n)
  local fs=love.filesystem
  local text=fs.read(file(n,'sav')) or fs.read(file(n,'bak'))
  if text and not fs.write('gone.sav',text) then return false end
  for _,kind in ipairs{'sav','bak','card'} do fs.remove(file(n,kind)) end
  return true
end
-- Keep the last good save as a backup before a new one replaces it.
function M.save()
  if not love or not G.hero or M.locked then return true end
  local fs=love.filesystem
  local text=M.pack()
  if M.saved then fs.write(file(M.slot,'bak'),M.saved) end
  local ok=fs.write(file(M.slot,'sav'),text)
  if ok then
    M.saved=text
    local out={'return '} dump(card{clock=G.clock,hero=G.hero},out) fs.write(file(M.slot,'card'),table.concat(out))
  end
  if not ok then G.say('The save failed.','ff6a7a') end
  G.savedAt=G.time
  return ok
end
-- Read the hero with this number. The next save goes to the same number.
function M.load(n)
  M.slot=n or 1
  local fs=love.filesystem
  for _,name in ipairs{file(M.slot,'sav'),file(M.slot,'bak')} do
    local text=fs.read(name)
    local s=M.parse(text)
    if s then M.saved=text return s end
    -- Keep a save that this version cannot read. A new realm writes over the file.
    if text and #text>20 then fs.write(name..'.old',text) end
  end
  M.saved=nil
end
function M.update(dt)
  M.updateFishing(dt)
  M.watchEscort()
  if G.time-(G.savedAt or 0)>90 and G.quiet>8 then M.save() end
end
-- labels holds the word on button A for each use of a thing, and keep holds the fields of the hero in a save.
M.kit={labels=labels,keep=keep,hero=hero,pick=pick,deny=deny,work=work,chips=chips}
require('more').each('deeds',M,M.kit)
return M
