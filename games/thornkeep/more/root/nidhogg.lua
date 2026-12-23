-- Nidhogg in The Eaten Hall. He does not hunt the hero. He is hungry, and the hero stands between him and the root.
--   Walls   Roots stand in the hall. No breath and no blow passes them, so the hero hides there. A charge breaks a wall, and then splinters
--           hold his teeth for some seconds. That is the best time to strike.
--   Meals   At three limits of his health he goes to the great root and eats, and his wounds close. The hero stops him with fire in a basin
--           of sap beside the root, or with two blows on the last link of his tail. A meal without an end heals a fifth of his health.
--   Roots   After each meal the tree grows new roots, and the hall has another plan.
-- m.act2 is the name of the part that he does now: rest, fight, aim, charge, go, eat or stuck. m.actT is its time.
local N={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
N.MEALS={.72,.46,.2}         -- The parts of his health at which he goes to eat.
N.EAT,N.HEAL=12,.0165        -- The longest meal in seconds, and the part of his health for each second.
N.BLOWS=2                    -- The blows on the last link that end a meal.
N.STUCK=3.4                  -- The seconds with splinters in his teeth.
N.SPEED=13                   -- Tiles for each second of a charge.
function N.game(G,C)
  local World,X,D=C.World,C.X,C.D
  local W,def=G.wyrm,X.creatures.nidhogg
  local q=C.places.nid
  if not q then return end
  local signs=require 'more.wyrms.scene'
  local LAST=16
  local w=D.W
  N.def=def
  -- The walls -----------------------------------------------------------------------------------
  local walls={plan=1}
  N.walls=walls
  local at={}                -- The wall of a tile.
  local function lay(p,name) for _,t in ipairs(p.tiles) do World.set(t[1],t[2],name) at[t[2]*w+t[1]]=name=='nid_wall' and p or nil end G.flow=nil end
  -- Lay a plan at once. No root stands where the hero stands.
  function N.plan(n)
    for _,p in ipairs(walls) do lay(p,nil) end
    for i=#walls,1,-1 do walls[i]=nil end
    walls.plan=n
    for i,t in ipairs(q.plans[n]) do
      local x,y=0,0
      local h,own=G.hero,{}
      for _,k in ipairs(t) do x,y=x+k[1]+.5,y+k[2]+.5 if abs(h.x-k[1]-.5)>.9 or abs(h.y-k[2]-.5)>.9 then own[#own+1]=k end end
      walls[i]={tiles=own,x=x/#t,y=y/#t,up=#own>0}
      lay(walls[i],'nid_wall')
    end
  end
  function N.standing() local n=0 for _,p in ipairs(walls) do if p.up then n=n+1 end end return n end
  function N.smash(p)
    if not p.up then return end
    p.up=false
    lay(p,'nid_broken')
    G.sound('root_break',p) G.shake=min(1,G.shake+.45)
    for _,t in ipairs(p.tiles) do
      local x,y=t[1]+.5,t[2]+.5
      for i=1,3 do G.burst(x,y,World.z(x,y)+i*10,7,i==2 and 236 or 150,i==2 and 214 or 112,i==2 and 170 or 74,2.6) end
    end
  end
  -- New roots grow out of the ground at the places of the next plan. A mark shows each place first, and no root grows below a body.
  local function clear(x,y)
    local h=G.hero
    if abs(h.x-x)<.9 and abs(h.y-y)<.9 then return false end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.links then
        for k=0,16 do if m.links[k*3+2]>-2 and abs(m.links[k*3]-x)<1 and abs(m.links[k*3+1]-y)<1 then return false end end
        if abs(m.x-x)<1.2 and abs(m.y-y)<1.2 then return false end
      elseif abs(m.x-x)<.8 and abs(m.y-y)<.8 then return false end
    end
    return true
  end
  function N.grow(m,n)
    for _,p in ipairs(walls) do lay(p,nil) end
    for i=#walls,1,-1 do walls[i]=nil end
    walls.plan=n
    G.sound('root_quake',m) G.shake=min(1,G.shake+.4)
    for i,t in ipairs(q.plans[n]) do
      local x,y=0,0
      for _,k in ipairs(t) do x,y=x+k[1]+.5,y+k[2]+.5 end
      local p={tiles=t,x=x/#t,y=y/#t,up=false,late=1.5+i*.12}
      walls[i]=p
      -- The mark belongs to nobody, so its blow only pushes the hero out of the way.
      G.mark('circle',p.x,p.y,{r=1.5,time=p.late,dmg=0,kind='thorns',hit={push=1.9},fn=function()
        -- After his fall no root grows.
        if walls[i]~=p or N.freeT or N.fallen then return end
        local free={}
        for _,k in ipairs(t) do if clear(k[1]+.5,k[2]+.5) then free[#free+1]=k end end
        if #free<2 then return end
        p.tiles,p.up=free,true
        lay(p,'nid_wall') G.sound('root_grow',p)
        for _,k in ipairs(free) do G.burst(k[1]+.5,k[2]+.5,World.z(k[1]+.5,k[2]+.5)+10,9,150,122,84,2) end
      end})
    end
  end
  -- The parts of the fight --------------------------------------------------------------------------
  local function set(m,act,t) m.act2,m.actT=act,t end
  N.set=set
  local function head(m,x,y) local dx,dy=x-m.x,y-m.y local l=max(.01,sqrt(dx*dx+dy*dy)) return dx/l,dy/l,l end
  local function calm(m) m.soft=nil W.soft(m,nil) if signs.soft==m then signs.soft=nil end end
  -- Go one step in a direction. Return what stops him: a wall of roots, true for all other things, or nil.
  local function go(m,dx,dy,l)
    while l>0 do
      local s=min(.2,l)
      l=l-s
      for k=-1,1 do
        local x,y=m.x+dx*(.75+s)-dy*k*.55,m.y+dy*(.75+s)+dx*k*.55
        local p=at[World.at(x,y)]
        if p and p.up then return p end
      end
      local x,y=m.x,m.y
      World.move(m,dx*s,dy*s,m.r)
      m.fx,m.fy,m.moving,m.z=dx,dy,.12,World.z(m.x,m.y)
      if (m.x-x)^2+(m.y-y)^2<(s*.35)^2 then return true end
    end
  end
  -- The charge. A line shows the way, and it ends at the first wall behind the hero.
  local LONG=11.5
  function N.charge(m)
    local h=G.hero
    local dx,dy=head(m,h.x,h.y)
    m.wind=nil G.stopDeed(m)
    m.fx,m.fy,m.goX,m.goY=dx,dy,dx,dy
    set(m,'aim',m.phase>=3 and 1.05 or 1.3)
    G.act(m,'heavy',m.actT+.5,(m.actT)/(m.actT+.5)) G.voice(m,'blow',1,true)
    -- The mark goes on behind a wall, because he goes through it.
    local z=G.mark('line',m.x,m.y,{r=LONG,half=1.15,dx=dx,dy=dy,time=m.actT,dmg=(def.lo+def.hi)/2*1.7,source=m,kind='slam',hit={push=2.4,throw=true}})
    z.heavy=true
    C.once('t_charge','He lowers his head. Let him strike a wall of roots, and not you.')
  end
  local function crash(m,p)
    N.smash(p)
    m.moving=0
    set(m,'stuck',N.STUCK)
    m.stuckT=G.time+N.STUCK
    G.act(m,'shake',N.STUCK) G.voice(m,'hurt',1,true)
    G.word(m,'Splinters',C.GOLD)
    C.once('t_stuck','Splinters hold his teeth. Strike now.')
    m.charges=nil
  end
  -- The meal --------------------------------------------------------------------------------------------
  local bowls={}
  N.bowls=bowls
  for i,b in ipairs(q.bowls) do bowls[i]={x=b[1]+.5,y=b[2]+.5,tx=b[1],ty=b[2],t=0} end
  function N.hungry(m)
    m.wind=nil G.stopDeed(m) W.free(m)
    set(m,'go',9)
    G.voice(m,'call',1,true)
    if m.meals==1 then G.say('Nidhogg turns to the root. He wants to eat.',C.SAP) end
  end
  local function eat(m)
    set(m,'eat',N.EAT)
    m.x,m.y=q.meal[1],q.meal[2]
    m.fx,m.fy=-.707,-.707
    m.hold='gnaw'
    m.need,m.soft=N.BLOWS,LAST
    W.soft(m,LAST) signs.soft=m
    m.biteT=.4
    C.once('t_eat','He eats, and his wounds close. Strike the last link of his tail, or burn the sap beside the root.')
  end
  -- End the meal. how is fire, tail or nil.
  function N.stop(m,how)
    if m.act2~='eat' then return false end
    calm(m) W.free(m) m.hold=nil
    if how then
      set(m,'stuck',how=='fire' and 4.4 or 3)
      m.stuckT=G.time+m.actT
      G.act(m,'shake',m.actT) G.voice(m,'hurt',1.1,true) G.shake=min(1,G.shake+.5)
      G.word(m,how=='fire' and 'Burning sap' or 'He lets go',C.GOLD)
      C.set('stopped',(C.flag 'stopped' or 0)+1)
    else
      set(m,'fight',2.4)
      G.act(m,'roar',1.2) G.voice(m,'call',1,true)
      G.say('He ate as much as he wanted. The root groans.',C.BAD)
    end
    m.nextPlan=walls.plan%3+1
    return true
  end
  -- Sap in a basin burns with a high flame, and what stands beside it burns too.
  function N.flare(b)
    if b.t>0 then return false end
    b.t=9
    World.swap(b.tx,b.ty,'sap_bowl_lit',9)
    G.sound('root_flare',b) G.shake=min(1,G.shake+.3)
    for i=0,3 do G.burst(b.x,b.y,World.z(b.x,b.y)+16+i*8,14,255,150+i*30,60,2.4,{up=70,life=.9}) end
    for i=#G.mobs,1,-1 do
      local m=G.mobs[i]
      if m and m.mob=='nidhogg' and not m.dead and m.act2=='eat' then
        N.stop(m,'fire')
        G.hurt(m,m.max*.07,G.hero,{fire=1,pure=true,root=true,link=0})
      elseif m and not m.dead and m.side=='foe' and (m.x-b.x)^2+(m.y-b.y)^2<6.5 then G.hurt(m,30,G.hero,{fire=6,pure=true,root=true}) end
    end
    return true
  end
  function N.bowlAt(x,y) for _,b in ipairs(bowls) do if b.tx==x and b.ty==y then return b end end end
  G.on('kindle',function(x,y) local b=N.bowlAt(x,y) if b then N.flare(b) end end)
  G.on('fire',function(x,y,r) if y>=D.LAND then for _,b in ipairs(bowls) do if (b.x-x)^2+(b.y-y)^2<(r+.5)^2 then N.flare(b) end end end end)
  G.on('swing',function(_,hot)
    local h=G.hero
    if h.y<D.LAND or not (hot or G.flame()) then return end
    for _,b in ipairs(bowls) do if (b.x-h.x-h.fx*.9)^2+(b.y-h.y-h.fy*.9)^2<1.7 then N.flare(b) end end
  end)
  -- The blows on him --------------------------------------------------------------------------------------
  def.harm=function(m,amount,source,o)
    if o.root==true then return amount end
    if m.act2=='rest' then if source==G.hero then N.wake(m) return amount*1.5 end return 0 end
    if m.act2=='eat' then
      local l=o.link
      if source==G.hero and l and l>=LAST-1 or l==LAST then
        m.need=m.need-(o.crit and 2 or 1)
        local a,b=m.links[LAST*3],m.links[LAST*3+1]
        for _=1,3 do G.burst(a,b,World.z(a,b)+8,6,255,120,90,2) end
        if m.need<=0 then N.stop(m,'tail') else C.word(m,'Once more','ff8a7a',a,b,World.z(a,b)+34) end
        return amount*1.6
      end
      -- He feels nothing while he eats, apart from his tail.
      if (m.dullT or 0)<G.time then m.dullT=G.time+1.6 if l then local a,b=m.links[l*3],m.links[l*3+1] C.word(m,'He eats on','c8c0b8',a,b,World.z(a,b)+38) else G.word(m,'He eats on','c8c0b8') end end
      return amount*.3
    end
    if m.act2=='stuck' then return amount*1.5 end
    return amount*.8
  end
  function N.wake(m)
    if m.act2~='rest' then return end
    m.hold=nil W.free(m) calm(m)
    set(m,'fight',3)
    m.target,m.alert,m.met=G.hero,9,true
    G.face(m,G.hero.x,G.hero.y)
    G.act(m,'roar',1.9,.7) G.voice(m,'call',1,true)
    G.shake=min(1,G.shake+.6)
    m.meals=m.meals or 0
    N.freeT,N.fallen=nil,nil
    -- The hall can be empty after his last fall. Then new roots grow, and a mark shows the place of each one.
    if N.standing()<4 then m.nextPlan=1 end
    G.say(C.flag 'met' and 'Nidhogg: You again. I am still hungry.' or 'Nidhogg: This tree is old, and I am older. Go away. I eat.','d8ff4a')
    C.set('met',true)
  end
  def.update=function(m,dt)
    local h=G.hero
    m.act2=m.act2 or 'fight'
    m.actT=(m.actT or 3)-dt
    m.meals=m.meals or 0
    local dHero=sqrt((h.x-m.x)^2+(h.y-m.y)^2)
    if m.act2=='rest' then
      m.hold='gnaw' m.target=nil
      local d=sqrt((h.x-q.x)^2+(h.y-q.y)^2)
      if C.here(m) and d<(h.sneak and 5 or 9.4) then N.wake(m) end
      return true
    end
    if m.champion then return false end
    -- In a trial he has no hall, and then he only fights.
    local home=(m.x-q.x)^2+(m.y-q.y)^2<20^2
    if not home then return false end
    -- The hero left or fell. He goes back to the root and eats in peace.
    if not C.here(m) or (h.x-q.x)^2+(h.y-q.y)^2>(q.r+7)^2 then
      m.goneT=(m.goneT or 0)+dt
      if m.goneT>4 then
        calm(m) m.target,m.hold=nil,nil
        if m.act2~='rest' then set(m,'fight',2) end
        local dx,dy,l=head(m,q.meal[1],q.meal[2])
        if l<.7 then m.x,m.y,m.fx,m.fy=q.meal[1],q.meal[2],-.707,-.707 set(m,'rest',0) m.goneT,m.charges=nil,nil m.hp=min(m.max,m.hp+m.max*.25) return true end
        local p=go(m,dx,dy,min(l,5*dt))
        if p and p~=true then N.smash(p) end
        return true
      end
    else m.goneT=nil m.target,m.alert=h,6 end
    if m.nextPlan and m.act2~='eat' and m.act2~='go' and m.act2~='aim' and m.act2~='charge' then N.grow(m,m.nextPlan) m.nextPlan=nil if m.meals>=2 then N.grubs(m) end end
    if m.act2=='stuck' then
      m.target=nil m.wind=nil
      if m.actT<=0 then set(m,'fight',2.4) m.target=h m.ability=.4 end
      if rnd()<dt*7 then local a,b,z=W.mouth(m) G.burst(a,b,(m.z or 0)+z,2,240,220,180,1.2) end
      return true
    end
    if m.act2=='aim' then
      if m.actT<=0 then set(m,'charge',LONG/N.SPEED) end
      return true
    end
    if m.act2=='charge' then
      local p=go(m,m.goX,m.goY,N.SPEED*dt)
      G.shake=max(G.shake,.18)
      if rnd()<dt*30 then G.burst(m.x,m.y,m.z+4,2,206,190,160,1.4) end
      if p and p~=true then crash(m,p) return true end
      if p or m.actT<=0 then
        m.charges=(m.charges or 1)-1
        if m.charges>0 and h.hp>0 then N.charge(m) else m.charges=nil set(m,'fight',3+rnd()*1.4) m.ability=.5 end
      end
      return true
    end
    if m.act2=='go' then
      local dx,dy,l=head(m,q.meal[1],q.meal[2])
      if l<.5 or m.actT<=0 then eat(m) return true end
      -- The way to the root goes through everything, and he feels no splinter now.
      local p=go(m,dx,dy,min(l,7.4*dt))
      if p and p~=true then N.smash(p) elseif p==true then m.jamT=(m.jamT or 0)+dt if m.jamT>.5 then m.jamT=0 World.move(m,-dy*.6,dx*.6,m.r) end end
      return true
    end
    if m.act2=='eat' then
      m.hold='gnaw' m.wind,m.target=nil,nil
      m.hp=min(m.max,m.hp+m.max*N.HEAL*dt)
      m.biteT=m.biteT-dt
      if m.biteT<=0 then
        m.biteT=.9
        local a,b,z=W.mouth(m)
        G.sound('root_bite',m,.8) G.burst(a,b,m.z+z,6,240,226,196,1.8) G.burst(a,b,m.z+z,4,255,200,90,1.4,{up=20})
        G.burst(m.x,m.y,m.z+16,5,150,240,130,.9,{up=36,life=1})
        G.float(m,'+'..floor(m.max*N.HEAL*.9+.5),'9ae05a')
      end
      if m.actT<=0 then N.stop(m) end
      return true
    end
    -- He looks for his next meal, for a charge, or he fights with his teeth and his tail.
    if (m.pose or 0)>0 or m.wind or m.deed then return false end
    local limit=N.MEALS[m.meals+1]
    if limit and m.hp<=m.max*limit then m.meals=m.meals+1 N.hungry(m) return true end
    if m.actT<=0 and h.hp>0 and dHero>2 and dHero<11 then
      if N.standing()<=2 and not m.nextPlan then m.nextPlan=walls.plan%3+1 set(m,'fight',2.6) return false end
      m.charges=m.phase>=3 and 2 or 1
      N.charge(m) return true
    end
    return false
  end
  function N.grubs(m)
    for k=-1,1,2 do
      local x,y=G.place(q.x+k*7,q.y+6*k,.3)
      G.spawn('root_grub',x,y,{target=G.hero,alert=12,caller=m}) G.burst(x,y,World.z(x,y)+6,14,226,214,190,2)
    end
  end
  -- After his fall the roots have nobody to hold. They go back into the ground, one after the other.
  local function release(dt)
    N.freeT=N.freeT-dt
    if N.freeT>0 then return end
    N.freeT=.35
    for _,p in ipairs(walls) do if p.up then
      p.up=false
      lay(p,'root_stub')
      G.sound('root_open',p,.8)
      for _,t in ipairs(p.tiles) do G.burst(t[1]+.5,t[2]+.5,World.z(t[1]+.5,t[2]+.5)+18,6,150,215,120,1.5,{up=16,life=1}) end
      return
    end end
    N.freeT=nil
  end
  -- Moments --------------------------------------------------------------------------------------------------
  G.on('spawn',function(m)
    if m.mob~='nidhogg' then return end
    m.act2,m.actT,m.meals='fight',2,0
    if m.spawner then
      m.act2='rest' m.x,m.y=q.meal[1],q.meal[2] m.z=World.z(m.x,m.y) m.hx,m.hy=m.x,m.y m.fx,m.fy=-.707,-.707 m.hold='gnaw'
    end
  end)
  G.on('phase',function(m,n) if m.mob=='nidhogg' then G.voice(m,'call',1,true) G.shake=min(1,G.shake+.5) if m.act2=='fight' then m.actT=max(m.actT,2.6) end end end)
  G.on('update',function(dt)
    if G.hero.y<D.LAND then return end
    for _,b in ipairs(bowls) do if b.t>0 then b.t=b.t-dt if b.t<=0 then b.t=0 end end end
    if N.freeT then release(dt) end
  end)
  G.on('kill',function(m,source,mine)
    if m.mob~='nidhogg' then return end
    calm(m)
    N.freeT,N.fallen=1.6,true
    if mine then C.pack.rules.after.fall(m) end
  end)
  -- The roots that hold the hall stand only while he lives there.
  local function fresh() N.freeT=nil N.fallen=not G.bossReady 'nidhogg' N.plan(1) if N.fallen then for _,p in ipairs(walls) do p.up=false lay(p,'root_stub') end end for _,b in ipairs(bowls) do b.t=0 World.set(b.tx,b.ty,'sap_bowl') end signs.soft=nil end
  G.on('new',fresh) G.on('load',fresh)
end
return N
