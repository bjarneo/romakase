-- The Gold Road: the dwarfs and the sun, the smith, the carts on the rails, the hidden things and the thieves of the last ring.
local C=require 'more.hoard.core'
local R={}
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
local G,World,X,P,kit,M

-- The dwarfs --------------------------------------------------------------------------
-- A dwarf of the road lives in the dark. A strong light blinds him for 1.8 seconds, and then his eyes know it for 7 seconds.
-- The sun turns him to stone. No blow hurts the stone, and at night he wakes. A friend of the road can walk past all of them.
local BLIND,USED=1.8,7
local shout,said=0,0
local cries={'My eyes!','Put that out!','Too bright!','Who opened the roof?'}
local function stone(m,on)
  local name=m.def.look
  m.look=G.look(on and name..'_stone' or name)
end
-- He covers his eyes, the stone climbs from his feet to his hat, and then he stands still.
local function petrify(m)
  m.turning,m.covers,m.hold,m.wind,m.target,m.wx=1.5,nil,nil,nil,nil,nil
  G.act(m,'petrify',1.7,1.3)
  G.sound('hoard_petrify',m) G.speak(m,'The sun!')
end
local function hard(m)
  m.turning,m.petrified,m.was,m.side,m.shine=nil,true,m.side,'calm',false
  m.angry,m.angryT,m.target,m.hunt=nil,nil,nil,nil
  stone(m,true)
  G.burst(m.x,m.y,m.z+12,10,170,166,160,1.1)
end
function R.wake(m)
  m.petrified,m.side,m.was,m.shine=nil,m.was or m.def.side,nil,nil
  stone(m,false)
  G.burst(m.x,m.y,m.z+12,16,150,146,140,1.6) G.sound('hoard_petrify',m,.7,1.4)
end
local function dwarf(m,dt)
  if m.turning then
    m.turning=m.turning-dt
    if m.turning<=0 then hard(m) end
    return true
  end
  m.seeT=(m.seeT or rnd()*.3)-dt
  if m.petrified then
    if m.seeT<=0 then m.seeT=.6 if not C.sun(m.x,m.y) then R.wake(m) return end end
    return true
  end
  if m.covers then
    m.covers=m.covers-dt
    if m.covers>0 then return true end
    m.covers,m.hold=nil,nil
  end
  if m.seeT>0 then return end
  m.seeT=.25
  if C.sun(m.x,m.y) then petrify(m) return true end
  if (m.used or 0)<G.time and C.dazzle(m.x,m.y) then
    m.covers,m.used,m.wind,m.hold=BLIND,G.time+BLIND+USED,nil,'cover'
    G.act(m,'cover',BLIND)
    -- One dwarf cries out for all of them.
    if m.side=='foe' and shout<G.time then shout,said=G.time+2.5,said%#cries+1 G.speak(m,cries[said]) end
    G.voice(m,'hurt',.7)
    return true
  end
end
local function harm(t,n,source,o)
  if t.petrified and n<C.BREAK then
    if (t.clinkT or 0)<G.time then t.clinkT=G.time+.35 G.sound('hoard_plate',t,.7,1.25) if source==G.hero and not t.told then t.told=true G.say('He is stone. Your blow leaves no mark. The night wakes him.') end end
    return C.stop(o)
  end
  if t.covers or t.turning then if source==G.hero then o.tone='ffb060' end return n*1.5 end
  return n
end

-- One band of the hoard buys the trust of the road.
function R.befriend()
  C.set('friend',true)
  G.hero.honour,G.hero.fame=G.hero.honour+20,G.hero.fame+10
  for _,m in ipairs(G.mobs) do if m.def.dwarf and not m.npc then m.angry,m.target,m.extra=nil,nil,1 if m.petrified then m.was='calm' else m.side='calm' end end end
  G.say('The dwarfs of the Gold Road know you now. No hammer waits for you.',GOLD) G.sound('triumph')
end

function R.data(X,kit)
  local mob=kit.mob
  local common={dwarf=true,dark=true,folk=true,voice='dwarf',drops={{'copper_ore',1,3,.5},{'iron',1,2,.3}}}
  local function row(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,o) for k,v in pairs(common) do if o[k]==nil then o[k]=v end end mob(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,'foe',o) X.creatures[id].update,X.creatures[id].harm=dwarf,harm end
  row('stone_dwarf','Stone Dwarf',112,11,18,10,2.9,1.45,1.7,8,46,{fire=2,gear=.3,xp=44,look='stone_dwarf'})
  row('stone_dwarf_guard','Door Guard',178,15,24,16,2.6,1.6,1.8,9,72,{size=3,gear=.4,xp=68,look='stone_dwarf_guard',pitch=.88})
  X.creatures.stone_dwarf.deeds={
    {id='forge',act='heavy',form='circle',from='ahead',r=1.25,kind='fire',time=1.1,rest=.75,wait=6,far=2.2,dmg=1.9,push=.6,words={'Hot iron!','This is our road.','Hold still.'}},
    {id='coal',act='throw',form='circle',from='target',r=1.05,kind='fire',cast='bolt_fire',time=1.05,rest=.5,wait=8,near=2.4,far=6.5,dmg=1.4}}
  X.creatures.stone_dwarf_guard.deeds={
    {id='swing',act='sweep',form='cone',r=2.6,half=1.05,cut=1,time=1.1,rest=.8,wait=6,far=2.4,dmg=1.8,push=1.4,words={'Nobody passes!','The gold comes back. All of it.'}},
    {id='stamp',act='stomp',form='ring',r=3.4,r0=1.1,kind='slam',time=1.2,rest=.9,wait=9,far=3.2,dmg=1.6,hit={stun=.4}}}
  -- The thieves of the last ring. One grabs a part of the gold and runs.
  mob('ring_thief','Ring Thief',74,7,12,4,4.3,1,1.5,16,0,'foe',{look='ring_thief',xp=26,folk=true,voice='man',pitch=1.06,drops={{'lockpick',1,1,.3}}})
  X.creatures.ring_thief.update=R.thief
  X.creatures.ring_thief.deeds={{id='dart',act='heavy',form='line',r=3.4,half=.4,charge=11,time=.8,rest=.5,wait=7,near=1.8,far=3.6,dmg=1.3}}
end

-- The smith gives a weapon one more mark for a band and 250 gold. Each weapon gets it once.
local SMITH,PRICE='Sindra Coldtongs',250
local function room(it)
  local l={}
  if not it or it.id=='fists' or it.maker==SMITH then return l end
  local kind=X.items[it.id].kind
  for _,m in ipairs(X.marks) do
    if not (it.marks and it.marks[m[1]]) then for _,k in ipairs(m[5]) do if k==kind then l[#l+1]=m end end end
  end
  return l
end
R.room=room
function R.temper(it)
  local l=room(it)
  if #l==0 then return end
  local m=l[rnd(#l)]
  -- Her work reaches the upper half of a mark.
  local v=floor(m[3]+(m[4]-m[3])*(.5+rnd()*.5)+.5)
  it.marks=it.marks or {}
  it.marks[m[1]],it.maker=v,SMITH
  G.recalc()
  return m,v
end

C.folk['Orri Lastlamp']=function(m,h)
  local say=C.say
  if C.flag 'fafnir' and not C.flag 'orri_done' then
    return say(m,{'The road is quiet. I put my ear on the rail, and there is nothing.','He spoke, they tell me. Yes. He was a person first. The gold did the rest.','Take this. It is the pay of a dwarf for one year. I do not need the change.'},{done=function() C.set('orri_done',true) C.pay(500,'Orri gives you the pay of one year.') end})
  end
  if not C.flag 'friend' and G.count('hoard_band')>0 then
    return say(m,{'Stop. What do you carry there?','That is a band of the hoard. My brother made it. Look, his mark.','Give it back, and the road knows you.'},{yes='Give it back',ask=function() if G.take('hoard_band',1) then R.befriend() end end})
  end
  if not C.flag 'orri' then
    return say(m,{'Speak low. The others strike first and ask later. They want the gold back, and they think that you want it too.','We cut this road. We filled a hall with gold at its end. Then a man came for the gold. He lay down on it. Now he is long, and he has plates.','I counted the hammers that broke on his back. But his belly is soft, as it was before.','He crawls to the water, always the same way. You see the way, it is green. Somebody dug a trench across it. I never dared to lie down in it.'},{done=function() C.set('orri',1) G.say('Orri knows the belly of Fafnir. Your journal keeps his words.',GOLD) end})
  end
end
C.folk[SMITH]=function(m,h)
  local say=C.say
  if not C.flag 'friend' then
    return say(m,{'My forge is cold for strangers.','Bring back one band of the hoard and show it to Orri. Then I light the fire.'})
  end
  local it=h.gear.weapon
  if G.count('hoard_band')>0 and it and (m.askedT or -99)<G.time-25 then
    m.askedT=G.time
    if #room(it)==0 then G.speak(m,it.maker==SMITH and 'I worked on that one. Iron forgets if you hit it too much.' or 'That one is full. No room for one more mark.') return true end
    local name=G.itemName(it)
    return say(m,{'A band of the hoard. Gold like that remembers things.','I melt it into your weapon, and '..name..' gets one more mark. Which one? The gold decides.','One band and '..PRICE..' gold. Or ask me again, and I show you my shelf.'},{yes='Do it',ask=function()
      if h.gold<PRICE then G.say('You need '..PRICE..' gold.',BAD) G.sound('deny') return end
      if h.gear.weapon~=it or not G.take('hoard_band',1) then return end
      h.gold=h.gold-PRICE
      local k,v=R.temper(it)
      G.act(m,'forge',1.8) G.sound('anvil') G.burst(m.x+m.fx*.6,m.y+m.fy*.6,m.z+14,26,255,190,80,2.2)
      G.say('Sindra gives your weapon one more mark: '..X.markNames[k[1]]..' +'..v..'.',GOLD) G.sound('rank')
    end})
  end
end

-- The carts -------------------------------------------------------------------------------
-- Three carts run around the hall. The lever sends the next cart straight on at the north-east corner. That cart jumps the gap.
local SPEED,AIR,HIT=5.4,.62,24
local carts={}
R.carts=carts
local rail,spur
local ride                     -- The cart that carries the hero.
local loop=1
local top,right,down=1,1,1     -- The way along the loop at which each corner lies.
function R.riding() return ride end
-- The place and the direction of a cart on the loop.
local function lay(c)
  local s=c.s%loop
  if s<top then c.x,c.y,c.dx,c.dy=rail.x0+s,rail.y0,1,0
  elseif s<right then c.x,c.y,c.dx,c.dy=rail.x1,rail.y0+s-top,0,1
  elseif s<down then c.x,c.y,c.dx,c.dy=rail.x1-(s-right),rail.y1,-1,0
  else c.x,c.y,c.dx,c.dy=rail.x0,rail.y1-(s-down),0,-1 end
end
local function start()
  rail,spur=P.rails,P.siding
  top=rail.x1-rail.x0 right=top+rail.y1-rail.y0 down=right+top loop=down+rail.y1-rail.y0
  for i=1,3 do
    local c=carts[i] or {} carts[i]=c
    c.i,c.s,c.mode,c.v,c.hitT,c.t,c.hop,c.beat=i,(i-1)*loop/3+4,'loop',SPEED,0,0,0,0
    lay(c)
  end
  ride,C.state.lever=nil,1
end
local function leave(why)
  local h,c=G.hero,ride
  if not c then return end
  ride=nil
  h.hop,h.root=nil,0
  -- He lands beside the rail on the side that has room.
  for k=1,4 do
    local a=(k%2==0 and -1 or 1)*(k>2 and 1.7 or 1.15)
    local x,y=c.x-c.dy*a,c.y+c.dx*a
    if World.clear(x,y,.26) then h.x,h.y=x,y break end
    if k==4 then h.x,h.y=G.place(c.x,c.y,.26) end
  end
  h.z=World.z(h.x,h.y) c.hitT=G.time+1.2
  G.sound('step') G.burst(h.x,h.y,h.z+2,6,180,160,130,1.2)
  if why then G.say(why) end
end
R.leave=leave
local function board(c)
  local h=G.hero
  if h.mount then G.say('Your mount does not fit into a cart.',BAD) G.sound('deny') return end
  if C.carry then G.say('The weight breaks the floor of the cart. Put it down first.',BAD) return end
  ride=c h.sneak,h.rollX,h.roll,h.want=nil,nil,0,nil
  h.x,h.y=c.x,c.y
  G.sound('hoard_cart',c,1,1.2) G.shake=max(G.shake,.25)
  if not C.flag 'rode' then C.set('rode',true) G.say('The cart takes you along. Roll to jump off.') end
end
R.board=board
local function bump(c,e,n)
  local h=G.hero
  local side=(e.x-c.x)*-c.dy+(e.y-c.y)*c.dx
  local s=side<0 and -1 or 1
  local done=G.hurt(e,n,nil,{})
  if done<=0 and e==h then return end
  G.shove(e,-c.dy*s+c.dx*.5,c.dx*s+c.dy*.5,1.5)
  if e~=h and (e.def.size or 2)<4 then e.stun=max(e.stun or 0,.8) end
  c.hitT=G.time+.5
  G.sound('hoard_clank',c) G.burst(e.x,e.y,(e.z or 0)+10,8,255,200,120,1.8)
end
local function roll(c,dt)
  local h=G.hero
  c.beat=c.beat-dt
  if c.mode=='loop' then
    local before=c.s%loop
    c.s=c.s+c.v*dt
    local now=c.s%loop
    if C.state.lever==2 and before<top and now>=top then
      -- The switch is open, so the cart runs straight on.
      c.mode,c.x,c.y,c.dx,c.dy=  'spur',rail.x1,rail.y0,1,0
      C.state.lever=1 G.sound('hoard_lever',c,.6)
    else
      lay(c)
      if now<before or (before<top)~=(now<top) or (before<right)~=(now<right) or (before<down)~=(now<down) then G.sound('hoard_clank',c,.35,1.3) G.burst(c.x,c.y,World.z(c.x,c.y)+2,5,255,210,120,1.5) end
    end
  elseif c.mode=='spur' then
    c.v=min(9,c.v+dt*6) c.x=c.x+c.v*dt
    if c.x>=spur.gap[1]+.4 then c.mode,c.t='air',0 G.sound('hoard_jump',c) if c==ride then G.shake=max(G.shake,.3) end end
  elseif c.mode=='air' then
    c.t=c.t+dt
    local a,b=spur.gap[1]+.4,spur.gap[2]+.3
    local u=min(1,c.t/AIR)
    c.x,c.hop=a+(b-a)*u,sin(u*pi)*26
    if u>=1 then c.mode,c.hop,c.v='stop',0,5 G.sound('hoard_clank',c) G.burst(c.x,c.y,World.z(a,c.y)+4,16,255,210,120,2.2) if c==ride then G.shake=max(G.shake,.6) end end
  elseif c.mode=='stop' then
    c.v=max(0,c.v-dt*8) c.x=min(spur.x1-.2,c.x+c.v*dt)
    if c.v<=0 or c.x>=spur.x1-.25 then
      c.mode,c.t='wait',40 G.sound('hoard_clank',c,.8,.8)
      if c==ride then leave('The cart stops. Behind you is the gap.') end
    end
  elseif c.mode=='wait' then
    -- Somebody brings the cart back when the hero is away.
    c.t=c.t-dt
    if c.t<=0 and (h.x-c.x)^2+(h.y-c.y)^2>150 and not World.sight(h.x,h.y,c.x,c.y) then c.mode,c.v,c.s='loop',SPEED,0 for k=1,3 do local q=carts[k] if q~=c and q.mode=='loop' then c.s=q.s+loop/3 end end lay(c) end
    return
  end
  if c.beat<=0 then c.beat=.42 G.sound('hoard_cart',c,c==ride and .5 or .8,c.mode=='spur' and 1.25 or 1,13) end
  if c.hitT<G.time and c.hop<6 then
    if c~=ride and (h.x-c.x)^2+(h.y-c.y)^2<.62 and not h.shade and not (h.hop and h.hop>8) then bump(c,h,HIT)
    else for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and not m.pet and (m.x-c.x)^2+(m.y-c.y)^2<.62+(m.wide or 0) and (m.def.fly or 0)<14 then bump(c,m,HIT*1.6) break end end end
  end
  -- A cart does not run into the one before it.
end
local function carry(dt)
  local h,c=G.hero,ride
  if h.shade or h.hp<=0 or h.mount then ride=nil h.hop=nil return end
  h.x,h.y,h.z,h.hop,h.root=c.x,c.y,World.z(min(c.x,spur.gap[1]-.2),c.y),7+c.hop,.12
  h.sneak=nil
end

-- The hidden things ---------------------------------------------------------------------------
local acts=C.acts
acts.lever={label='Pull the lever',r=1.9,use=function()
  local s=C.state
  s.lever=s.lever==1 and 2 or 1
  G.sound('hoard_lever') G.act(G.hero,'heavy',.6,.3)
  G.say(s.lever==2 and 'The switch at the corner moves. The next cart runs straight on.' or 'The switch goes back.')
end}
acts.ledge={label='Open',r=2.1,able=function() return not C.flag 'ledge' end,use=function(h,q)
  G.say('The last shift hid its pay here. Nobody came back for it.') C.take(q)
  C.trove(q.x+.5,q.y+.5,'The pay of the last shift',{G.item('gold',420+rnd(120)),G.item('hoard_band',1),G.prize(4,2),G.item('ruby',2)},true)
  C.found 'ledge'
end}
local function open() for i=1,#P.bolt,2 do World.set(P.bolt[i],P.bolt[i+1]) end end
acts.bolt={label='Draw the bolt',r=2.2,able=function() return not C.flag 'bolt' end,use=function(h,q)
  C.set('bolt',true) open()
  G.sound('hoard_lever',nil,1,.7) G.shake=max(G.shake,.4)
  for i=1,#P.bolt,2 do local x,y=P.bolt[i]+.5,P.bolt[i+1]+.5 G.burst(x,y,World.z(x,y)+10,10,160,140,120,1.8) end
  G.say('The wall swings aside. This way was a door from your side only.')
end}
-- The hero carries the weight in both hands. He is slow, and he puts it down to fight.
local weight={}
R.weight=weight
local function place() local q=C.weight weight.x,weight.y=q.x+.5,q.y+.5 C.carry=nil weight.offer=weight.offer or {kind='hoard_lift',label='Lift the weight'} end
function R.drop()
  if not C.carry then return end
  local h=G.hero
  C.carry=nil
  local x,y=h.x+h.fx*.6,h.y+h.fy*.6
  if not World.clear(x,y,.3) then x,y=h.x,h.y end
  weight.x,weight.y=x,y
  G.sound('hoard_clank',nil,.8,.6) G.shake=max(G.shake,.2) G.burst(x,y,World.z(x,y)+2,6,180,160,130,1.2)
end
acts.scale={label='Set the weight',r=2.4,wide=1,able=function() return not C.flag 'scale' end,use=function(h,q)
  if not C.carry then G.say(C.flag 'seen_scale' and 'One pan lies on the ground. The other one hangs high and empty.' or 'A great scale. One pan is full of gold, and the other one is empty.') C.set('seen_scale',true) return end
  C.carry=nil weight.x=nil C.state.scale=2
  G.sound('hoard_lever',nil,1,.6) G.sound('triumph') G.shake=max(G.shake,.4)
  G.say('The pans move. The beam comes to rest. Below the scale a drawer opens.',GOLD)
  C.trove(q.x+.5,q.y+1.6,'The drawer of the counters',{G.item('gold',300+rnd(100)),G.item('hoard_band',1),G.prize(5,2),G.item('emerald',2)},true)
  C.found 'scale'
end}
-- A dwarf of stone has a beard, and a beard has room for small things.
local function beard(m)
  local h=G.hero
  m.combed=true
  G.sound('coin') G.burst(m.x,m.y,m.z+16,8,200,196,190,1)
  if not C.flag 'beard' then
    G.say('Behind the beard of stone sits a small key, a comb and a band of gold.')
    C.hand(G.item('hoard_band',1)) C.found 'beard'
    return
  end
  local k=rnd()
  if k<.55 then local n=10+rnd(22) h.gold=h.gold+n G.float(h,'+'..n..' gold','ffda48') elseif k<.8 then C.hand(G.item('copper_ore',2)) elseif k<.93 then C.hand(G.item('bread',1)) G.say('He keeps his bread there. It is stone too. No, it is only old.') else C.hand(G.item(rnd()<.5 and 'ruby' or 'emerald',1)) end
end

-- The thieves of the last ring ---------------------------------------------------------------------
-- Who wears the ring gets visitors. They come every few minutes, outside of the towns.
local function worn() for _,it in pairs(G.hero.gear) do if it.id=='last_ring' then return true end end end
R.worn=worn
local FIRST,EACH=70,250
local calls={'There. That one wears it.','Gold! I smell it.','You do not need ten fingers.','Hand over the ring, friend.'}
function R.thief(m,dt)
  local h=G.hero
  if m.loot then
    m.away=(m.away or 0)+dt
    m.fear=max(m.fear or 0,.4)
    if m.away>13 or m.away>4 and (m.x-h.x)^2+(m.y-h.y)^2>170 then
      G.say('The thief gets away with '..m.loot..' gold.',BAD) m.dead=true
    end
    return
  end
  local d=(m.x-h.x)^2+(m.y-h.y)^2
  if m.sent and d<1.6 and m.cool<=0 and not h.shade and (h.roll or 0)<=0 and h.gold>=20 then
    local n=max(15,min(260,floor(h.gold*.06)))
    h.gold,m.loot,m.away=h.gold-n,n,0
    G.act(m,'heavy',.5,.2) G.float(h,'-'..n..' gold',BAD) G.sound('coin') G.speak(m,'Mine!')
    G.say('A thief takes '..n..' gold. Catch him, and you get it back.',BAD)
    return true
  end
end
local function visit(dt)
  local h=G.hero
  if not worn() or h.shade then return end
  R.wait=(R.wait or FIRST)-dt
  if R.wait>0 then return end
  local r=World.region[World.at(h.x,h.y)]
  if r>100 and r<200 or h.boat or h.ship or h.y>=C.LAND or World.build[World.at(h.x,h.y)]>0 or G.boss then R.wait=20 return end
  R.wait=EACH+rnd(110)
  local a=rnd()*2*pi
  local n=h.fame>400 and 3 or 2
  for i=1,n do
    local x,y=G.place(h.x+cos(a+i*.3)*8.5,h.y+sin(a+i*.3)*8.5)
    local m=G.spawn('ring_thief',x,y,{target=h,alert=30,sent=true})
    if i==1 then G.speak(m,calls[rnd(#calls)]) G.voice(m,'call') end
  end
  G.say('Gold draws thieves. They know the ring on your hand.',BAD)
end
R.visit=visit

-- Rules ----------------------------------------------------------------------------------------------
function R.game(game,k)
  G,World,X,P,kit=game,require 'world',require 'data',C.P,k
  start() place()
  local lootOf=G.lootOf
  function G.lootOf(m,first)
    local items=lootOf(m,first)
    if m.loot then items[#items+1]=G.item('gold',m.loot) end
    -- A lord of a lair leaves its relic as long as the hero does not have it.
    local id=m.boss and m.def.relic
    if id and not (G.hero.named and G.hero.named[id]) then
      local has for _,it in ipairs(items) do if it.id==id then has=true end end
      if not has then items[#items+1]=G.relic(id) end
    end
    return items
  end
  local dodge=G.dodge
  function G.dodge(...) if ride then if ride.mode~='air' then leave() end return end if C.carry then R.drop() end return dodge(...) end
  local attack=G.attack
  function G.attack(...) if C.carry then R.drop() end return attack(...) end
  G.on('spawn',function(m) if m.def.dwarf and not m.npc and C.flag 'friend' then m.side,m.extra='calm',1 end end)
  G.on('update',function(dt)
    local h=G.hero
    visit(dt)
    if h.y<C.LAND then if ride then ride=nil h.hop=nil end if C.carry then place() end return end
    if World.together(h.x,h.y,rail.x0,rail.y0) then
      for i=1,3 do roll(carts[i],dt) end
      if ride then carry(dt) end
    elseif ride then ride=nil h.hop=nil end
    if C.carry then
      h.slow=max(h.slow or 0,.12)
      if h.shade or h.mount or not World.together(h.x,h.y,C.weight.x,C.weight.y) then place() end
    end
  end)
end
function R.fresh()
  start() place() R.wait,shout=nil,0
  C.state.scale=C.flag 'scale' and 2 or 1
  if C.flag 'scale' then weight.x=nil end
  if C.flag 'bolt' then open() end
  if C.flag 'ledge' then C.take(C.ledge) end
end
function R.deeds(deeds,kit)
  M=deeds
  local jump,comb={kind='hoard_leave',label='Jump off'},nil
  M.do_.hoard_leave=function() leave() end
  M.do_.hoard_ride=function(f) board(f.cart) G.focusT=0 end
  M.do_.hoard_lift=function() C.carry=true weight.x=nil G.sound('hoard_clank',nil,.5,.7) G.act(G.hero,'raise',.6) G.say('It is heavy. A fight makes you drop it.') G.focusT=0 end
  M.do_.hoard_beard=function(f) beard(f.mob) G.focusT=0 end
  G.on('focus',function(h,offer)
    if h.shade or h.y<C.LAND and not C.sunny() then return end
    if ride then if ride.mode~='air' then jump.x,jump.y=h.x,h.y offer(.01,h.x,h.y,jump) end return end
    if h.y>=C.LAND and World.together(h.x,h.y,rail.x0,rail.y0) then
      for i=1,3 do local c=carts[i] if c.hop<4 then local d=(c.x-h.x)^2+(c.y-h.y)^2 if d<4.6 then
        local o=c.offer or {kind='hoard_ride',label='Ride',cart=c} c.offer,o.x,o.y=o,c.x,c.y
        offer(max(.05,sqrt(d)-1),c.x,c.y,o)
      end end end
    end
    if weight.x and not C.carry and World.together(h.x,h.y,weight.x,weight.y) then local d=(weight.x-h.x)^2+(weight.y-h.y)^2 if d<2.6 then local o=weight.offer o.x,o.y=weight.x,weight.y offer(sqrt(d),weight.x,weight.y,o) end end
    for i=1,#G.mobs do local m=G.mobs[i] if m.petrified and not m.combed and not m.npc then
      local d=(m.x-h.x)^2+(m.y-h.y)^2
      if d<2.6 then local o=m.offer or {kind='hoard_beard',label='Search the beard',mob=m} m.offer,o.x,o.y=o,m.x,m.y offer(sqrt(d),m.x,m.y,o) end
    end end
  end)
end
return R
