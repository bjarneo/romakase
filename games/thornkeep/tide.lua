-- The Gloam Tide: in some nights the sky turns violet and a crack opens in the ground. Three waves of the gloom come out of it.
-- The tide ends when the last wave is dead, at sunrise, or when the hero goes 40 tiles away. Only the first way leaves a chest.
-- In a region of danger 4 or more the last wave has a Gloam Seer or a Balewing. In a region of danger 2 or 3 only Gloamlings come.
--   G.tide            {x=,y=,z=,small=,wave=,waves=3,t=}: the tide of this moment, or nil.
--   G.openTide(small,x,y)   Open a crack, at x,y or near the hero. Return the tide, or nil without room.
--   G.on('tide',fn)   fn(what,tide) with what: open, wave, won, dawn or left.
local D,X,World=require 'defs',require 'data',require 'world'
local T={}
local floor,min,max,abs,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.pi
local rnd=math.random
local LAND=D.LAND
local P=World.places
local G,kit,Shades
T.FAR=40                   -- The distance in tiles that ends a tide.
T.OMEN,T.PAUSE,T.LATE=5,4,80   -- Seconds before the first wave, between two waves, and until the next wave comes anyway.
-- The chance of a tide in one night, by the danger of the region.
T.chance={[2]=.35,[3]=.4,[4]=.6,[5]=.6}
local SKY={.4,.2,.62}
local smoke,shard={up=46,life=1.2,fall=-14,size=3},{up=90,life=.8,fall=90}

local function count() local n=0 for _,m in ipairs(G.mobs) do if m.tide and not m.dead then n=n+1 end end return n end
-- The creatures of a wave.
local function wave(q,n)
  if q.small then return {{'gloamling',2+n}} end
  if n==1 then return {{'gloamling',4}} end
  if n==2 then return {{'gloam_daemon',q.danger>=5 and 2 or 1},{'gloamling',2}} end
  if q.lord=='balewing' then return {{'balewing',1},{'gloamling',2}} end
  return {{'gloam_seer',1},{'gloam_daemon',1},{'gloamling',2}}
end
local ordinal={'The first wave comes.','The second wave comes.','The last wave comes.'}
local passing={passing=true,days=0,title='It came through the crack'}
local function come(q)
  q.wave,q.s,q.t=q.wave+1,'fight',0
  G.say(ordinal[q.wave],'c89aff') G.sound('tide_wave',q)
  G.shake=min(1,G.shake+.3)
  local k=0
  q.pack={}
  for _,r in ipairs(wave(q,q.wave)) do for _=1,r[2] do
    k=k+1
    local a=k*2.4+rnd()*.6
    local big=X.creatures[r[1]].body
    local x,y=G.place(q.x+cos(a)*(big and .3 or 1.7),q.y+sin(a)*(big and .3 or 1.7),big)
    local m=G.spawn(r[1],x,y,{tide=q,target=not G.hero.shade and G.hero or nil,alert=30,hunt=G.time+40})
    if r[1]=='balewing' then m.boss=passing m.heart=44 end
    q.pack[k]=m
    kit.face(m,G.hero.x,G.hero.y)
    G.act(m,require('more.gloam').act(r[1],r[1]=='balewing' and 'roar' or 'rise'),r[1]=='balewing' and 1.6 or .8)
    G.burst(x,y,m.z+4,14,150,96,230,1.7,smoke)
  end end
  G.tell('tide','wave',q)
end
-- A free place for the chest, near the crack. The wide wings of a dead Balewing must not hide it, so it stands in front of a large corpse.
local function open(q)
  local best,bx,by=1e9
  for k=0,40 do
    local a,l=k*pi/4,k==0 and 0 or 1.2+floor((k-1)/8)*.9
    local x,y=q.x+cos(a)*l,q.y+sin(a)*l
    if l<best and World.clear(x,y,.4) and World.together(x,y,q.x,q.y) then
      local free=(x-G.hero.x)^2+(y-G.hero.y)^2>.9
      for _,b in ipairs(G.bodies) do if b.look then
        local dx,dy=x-b.x,y-b.y
        local wide=(b.wide or 0)>0
        if wide and dx+dy<2.4 and dx+dy>-7 and abs(dx-dy)<7 or dx*dx+dy*dy<.8 then free=false break end
      end end
      if free then best,bx,by=l,x,y end
    end
  end
  if bx then return bx,by end
  return G.place(q.x,q.y)
end
-- What the crack leaves behind.
local function chest(q)
  local d=q.danger
  local items={G.item('gold',90*d+rnd(60*d)),G.item('gloam_shard',q.small and 1 or rnd(2,3)+(q.lord=='balewing' and 2 or 0)),G.item('torch',rnd(1,3)),G.prize(min(6,d+(q.small and 0 or 1)),q.small and 1 or 2)}
  if not q.small and rnd()<.5 then items[#items+1]=G.item(({'ruby','sapphire','emerald'})[rnd(3)]) end
  local x,y=open(q)
  G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name='Chest of the gloom',items=items,t=600,lift=0,tall=-8,shine=true}
end
local ends={
  won={'The crack closes. The night is only a night again.','ffda48','tide_close'},
  dawn={'The sun rises, and the crack closes.','ffe9a0','tide_close'},
  left={'Behind you, the crack closes.','a99cb8','tide_close'}
}
local function close(q,how)
  local e=ends[how]
  G.say(e[1],e[2]) G.sound(e[3],q)
  if how=='won' then
    chest(q)
    local h=G.hero
    h.flags.gloam_tides=(h.flags.gloam_tides or 0)+1
    h.fame=h.fame+(q.small and 8 or 30)
    h.cheer=true
    G.sound('triumph')
    G.burst(q.x,q.y,q.z+6,40,190,130,255,4,shard)
  else
    -- What is left of the wave goes away with the crack.
    for _,m in ipairs(G.mobs) do if m.tide==q and not m.dead then
      if how=='dawn' then G.burst(m.x,m.y,m.z+16,16,255,226,160,1.8,smoke) end
      if m.deed then G.stopDeed(m) end
      m.dead,m.gone=true,true
    end end
  end
  q.s,q.t='closing',0
  T.old,G.tide=q,nil
  G.tell('tide',how,q)
end
-- True when each creature of the wave is dead. The land forgets a creature that is far away, and that is no victory.
local function beaten(q) for _,m in ipairs(q.pack or {}) do if m.gone and not m.killed then return false end end return true end
-- Find open ground for a crack, 9 to 11 tiles from the hero and in his sight.
local function room()
  local h=G.hero
  local best,bx,by=-1
  for k=0,31 do
    local a,l=k*pi/16+rnd()*.1,9+k%3
    local x,y=floor(h.x+cos(a)*l)+.5,floor(h.y+sin(a)*l)+.5
    if x>3 and y>3 and x<D.W-3 and y<LAND-3 and World.region[World.at(x,y)]<100 and World.build[World.at(x,y)]==0 and World.clear(x,y,1.2) then
      local n=World.sight(h.x,h.y,x,y) and 6 or 0
      for j=0,7 do if World.clear(x+cos(j*pi/4)*2.4,y+sin(j*pi/4)*2.4,.3) then n=n+1 end end
      if n>best then best,bx,by=n,x,y end
    end
  end
  if best>=5 then return bx,by end
end
local function openTide(small,x,y)
  if G.tide then return end
  local h=G.hero
  if not x then x,y=room() end
  if not x then return end
  local d=G.danger(x,y)
  if small==nil then small=d<4 end
  d=max(small and 2 or 4,d)
  local q={x=x,y=y,z=World.z(x,y),small=small,danger=d,wave=0,waves=3,s='omen',t=0,seed=rnd()*6,lord=not small and rnd()<(d>=5 and .4 or .2) and 'balewing' or nil}
  G.tide=q
  h.flags.gloam_night=T.night()
  G.say('The sky turns violet. The ground breaks open.','c89aff') G.sound('tide_open',q,1,1,40)
  G.shake=min(1,G.shake+.5)
  Shades.teach('tide','Close the crack: end its three waves. The flames over it show how many are left.')
  G.tell('tide','open',q)
  return q
end
-- The number of this night. It changes at noon.
function T.night() return floor((G.clock-720)/1440) end
local due
local function wait(dt)
  local h=G.hero
  if T.askT>0 then T.askT=T.askT-dt return end
  T.askT=1.5
  local hour=G.hour()
  if hour<21.4 and hour>3 or h.y>=LAND or h.shade then due=nil return end
  local r=World.region[World.at(h.x,h.y)]
  if r<1 or r>=100 or h.boat then return end
  local d=(P.regions[r] or {}).danger or 0
  if d<2 then return end
  if h.flags.gloam_night~=T.night() then
    -- One look at each night. The flag goes into the save, so a night has at most one tide.
    h.flags.gloam_night=T.night()
    due=rnd()<(T.chance[d] or .5) and G.time+6+rnd()*50 or nil
    if due then G.near 'tide' end
  end
  if due and G.time>=due and #G.mobs<26 and G.quiet>4 and World.build[World.at(h.x,h.y)]==0 and (h.air or 0)==0 then
    if openTide() then due=nil else due=G.time+6 end
  end
end
local function step(q,dt)
  local h=G.hero
  q.t=q.t+dt
  G.nightT=max(G.nightT,12)
  if (h.x-q.x)^2+(h.y-q.y)^2>T.FAR*T.FAR or h.y>=LAND then close(q,'left') return end
  if not G.night() then close(q,'dawn') return end
  if rnd()<dt*16 then local a=rnd()*6.283 G.burst(q.x+cos(a)*rnd()*1.6,q.y+sin(a)*rnd()*1.6,q.z+2,1,130,80,220,.5,smoke) end
  if q.s=='omen' then if q.t>=T.OMEN then come(q) end return end
  if q.s=='pause' then if q.t>=T.PAUSE and not h.shade then come(q) end return end
  -- The wave is over when its last creature is dead. After a long time, the next wave comes anyway.
  local n=count()
  if n==0 or q.t>T.LATE and n<4 and q.wave<q.waves then
    if q.wave>=q.waves then close(q,beaten(q) and 'won' or 'left') else q.s,q.t='pause',0 G.sound('gloom_rise',q) end
  end
end
-- What walks at night burns away in the sun.
local function melt(m,dt)
  m.hp=m.hp-m.max*.07*dt
  if rnd()<dt*14 then G.burst(m.x,m.y,m.z+8+rnd()*22,1,255,224,150,.5,smoke) end
  if m.hp<=0 then G.kill(m) end
end
function T.game(g,k)
  G,kit=g,k
  Shades=require 'shades'
  G.openTide=openTide
  T.askT=2
  G.on('reset',function() G.tide,T.old,due,T.askT=nil,nil,nil,2 end)
  G.on('update',function(dt)
    local q=G.tide
    if q then step(q,dt) else wait(dt) end
    -- The violet of the sky comes and goes slowly.
    local now=G.veil and G.veil[4] or 0
    local want=G.tide and (G.tide.small and .34 or .5) or 0
    if want>0 or now>0 then
      now=want>now and min(want,now+dt*.16) or max(want,now-dt*.22)
      if now<=0 then G.veil=nil else local v=G.veil or {SKY[1],SKY[2],SKY[3],0} v[4]=now G.veil=v end
    end
    if T.old then T.old.t=T.old.t+dt if T.old.t>1.6 then T.old=nil end end
    if G.hero.y<LAND and not G.night() then
      for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and m.def.gloam and not m.pet and m.spawner and m.spawner.on=='night' then melt(m,dt) end end
    end
    return G.tide~=nil or G.veil~=nil or T.old~=nil
  end,0.1)
end

-- The picture -------------------------------------------------------------------------------
local ball={5,0,0}
local lamp={150,86,255,128}
local small={170,110,255,40}
local balls
local shine={170,120,255,54}
function T.scene(scene,draw)
  -- A chest of the gloom shines until it is empty.
  for _,b in ipairs(G.bodies) do if b.shine and not b.empty and draw.visible(b) then draw.lamp(b.x,b.y,b.z+8,shine) end end
  local q=G.tide or T.old
  if not q then return end
  local ids=require('render').sprites
  local time=G.time
  -- The crack opens in the first second and closes in the last one.
  local k=q.s=='omen' and min(1,q.t/1.1) or q.s=='closing' and max(0,1-q.t/1.4) or 1
  if k<=0 or not draw.visible(q) then return end
  k=k*k*(3-2*k)
  for i=0,1 do
    local e=draw.temp()
    e.x,e.y,e.z,e.sprite,e.scale=q.x,q.y,q.z,i==0 and ids.gloam_crack or ids.gloam_glow,k*(q.small and .8 or 1)
    e.alpha=i==0 and 255 or floor(150+70*sin(time*3+q.seed))
    e.depth2,e.low=q.x+q.y-2.4+i*.01,58
    draw.push(e)
  end
  local a=.8+.2*sin(time*2.6)
  lamp[1],lamp[2],lamp[3]=150*k*a,86*k*a,255*k*a
  draw.lamp(q.x,q.y,q.z,lamp)
  -- Each ball of fire over the crack is one wave that is still to end.
  if q.s=='closing' then return end
  local left=q.waves-q.wave+(q.s=='fight' and 1 or 0)
  scene.sheet=true
  if not balls then balls={} for i=0,3 do balls[i]=ids['mark_ball_'..i+1] end end
  for i=1,left do
    local a=time*1.1+i*2*pi/3
    local e=draw.temp()
    e.x,e.y,e.z=q.x+cos(a)*.55,q.y+sin(a)*.55,q.z
    e.lift,e.sprite,e.tint,e.scale=(34+4*sin(time*2+i*2))*k,balls[floor(time*9+i)%4],ball,.8*k
    e.depth2=q.x+q.y+.4+i*.01
    draw.push(e)
    draw.lamp(e.x,e.y,q.z+e.lift-8,small)
  end
end
return T
