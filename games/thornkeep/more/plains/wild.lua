-- The animals of the steppe and the cliffs. Each one has one rule.
--   Hyena          The pack runs around a healthy hero and only tests him. It comes for good when he has half of his health left.
--                  Without the matron, the pack runs.
--   Vulture        It flies over a weak hero, so the player sees the danger from far away. It takes meat from bodies that nobody watches.
--   Antelope       One sees the hero and stands still. Then all of them run the same way.
--   Bison          The herd runs together when one is hurt, and it tramples what stands before it.
--   Queen Below    Her armour is in front. Her sting stays in the ground when it hits nobody.
--   Winged tiger   It raises its wings, its shadow grows, and it leaps at the head. Who rolls below it finds its back open.
--   Gryphons       The nest on the red cliffs follows the rules of more/wings/nests.lua: they fight only for their eggs.
return function(A,G,kit)
  local X,World,D=require 'data',require 'world',require 'defs'
  local Marks=require 'marks'
  local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
  local rnd=math.random
  local C,LAND=X.creatures,D.LAND
  local dist,walk,face,pick,speak=kit.dist,kit.walk,kit.face,kit.pick,kit.speak
  local GOLD,GOOD,BAD,WARM='ffda48','9ae05a','ff6a7a','f0c878'
  local teach=A.teach
  local W={}
  A.wild=W
  local dust={up=26,life=.6,fall=30}

  -- The hyenas -------------------------------------------------------------------------------------------
  local WEAK=.5              -- The part of the health below which the pack comes.
  local BORED=48             -- Seconds until the pack goes home from a hero who stays healthy.
  local function weak(h) return h.hp<h.max*WEAK or (h.stun or 0)>.3 or (h.root or 0)>.3 end
  W.weak=weak
  local function hyena(m) return m.mob=='hyena' or m.mob=='hyena_matron' end
  local seat=0
  local function circle(m,dt)
    local h=G.hero
    if m.pet or m.yield or m.target~=h or h.shade then m.pack=nil return false end
    if G.aloft(h) then return false end
    local p=m.pack
    if not p then seat=seat+1 p={side=seat%2*2-1,ring=4.6+seat%3*.55,test=2.5+rnd()*5,time=0} m.pack=p end
    if weak(h) then
      if not p.bold then
        p.bold=true
        if (W.laughT or 0)<G.time then W.laughT=G.time+9 G.voice(m,'call',1,true) G.act(m,'laugh',.8) end
        teach('hyena','The hyenas see that you are weak. The whole pack comes now.',BAD)
      end
      -- The pack stays brave until the hero is well again.
      if h.hp>=h.max*.7 then p.bold=nil else return false end
    elseif p.bold and h.hp<h.max*.7 then return false
    else p.bold=nil end
    if (m.snapT or 0)>G.time then m.snaps=true return false end
    -- After its bite it stands and laughs for a moment. This is the moment for a blow.
    if m.snaps then m.snaps=nil if dist(m,h)<4 then m.glee=G.time+1.5 m.wind=nil G.act(m,'laugh',1.3) face(m,h.x,h.y) G.voice(m,'call',.8) end end
    if (m.glee or 0)>G.time then p.time=p.time+dt return true end
    p.time=p.time+dt
    if p.time>BORED then
      m.target,m.alert,m.hunt,m.pack=nil,nil,nil,nil
      m.sated=G.time+60 m.wx,m.wy,m.run=m.hx,m.hy,true m.ai=9
      G.word(m,'...','c8c0b0')
      return true
    end
    local d=dist(m,h)
    if d>17 then m.target,m.pack=nil,nil return false end
    -- One of them runs in from time to time. This is the moment for a blow.
    p.test=p.test-dt
    if p.test<=0 and d<7 then
      p.test=7+rnd()*7
      if (W.testT or 0)<G.time and World.sight(m.x,m.y,h.x,h.y) then W.testT=G.time+2.2 m.snapT=G.time+2.6 m.ability=0 return false end
    end
    if m.wind then m.wind=nil end
    if d<3 then
      -- It springs back from a hero who comes.
      walk(m,m.x-h.x,m.y-h.y,m.def.speed*1.12,dt)
      return true
    end
    if (m.pose or 0)>0 and not m.poseMove then return true end
    -- Two of them do not run in one place: the later one of the list waits.
    p.lookT=(p.lookT or 0)-dt
    if p.lookT<=0 then
      p.lookT=.3 p.pace=2.7
      for i=1,#G.mobs do local q=G.mobs[i] if q==m then break end if q.pack and dist(q,m)<1.9 then p.pace=.9 if q.pack.side~=p.side and dist(q,m)<1.2 then p.side=q.pack.side end break end end
    end
    local a=atan2(m.y-h.y,m.x-h.x)+p.side*.5
    if not walk(m,h.x+cos(a)*p.ring-m.x,h.y+sin(a)*p.ring-m.y,d>7 and m.def.speed or p.pace,dt) then p.side=-p.side end
    if rnd()<dt*.12 then G.act(m,rnd()<.6 and 'laugh' or 'look',.9) face(m,h.x,h.y) G.voice(m,'call',.6) end
    teach('pack','Hyenas wait until you are weak. They run around you and test you. Strike one when it stops to laugh.')
    return true
  end
  C.hyena.update=function(m,dt)
    -- A pack that has enough of the hero does not look for him.
    if m.sated and not m.pet and m.side~='ally' then
      if m.sated>G.time then m.side='prey' if m.target==G.hero then m.target=nil end return false end
      m.side,m.sated='hunter',nil
    end
    return circle(m,dt)
  end
  C.hyena_matron.update=C.hyena.update
  local function struck(m,amount,source)
    -- A pack that gets a blow springs back, and then one of them pays it back.
    if source==G.hero and m.pack and not m.pack.bold then m.pack.time=0 m.snapT=G.time+1.6 m.pack.test=min(m.pack.test,2) end
    if m.sated and m.side=='prey' then m.side='hunter' end
    m.sated=nil
    return amount
  end
  C.hyena.harm,C.hyena_matron.harm=struck,struck
  G.on('kill',function(m)
    if m.mob~='hyena_matron' then return end
    local n=0
    for _,q in ipairs(G.mobs) do if q.mob=='hyena' and not q.dead and not q.pet and dist(q,m)<18 then q.fear,q.target,q.pack=5+rnd()*2,nil,nil q.sated=G.time+40 n=n+1 G.word(q,'!','c8d8ff') end end
    if n>0 then teach('matron','The matron is dead, and the pack runs.',GOOD) end
  end)

  -- The vultures ---------------------------------------------------------------------------------------------
  C.vulture.update=function(m,dt)
    local h=G.hero
    if m.angry or m.pet then return false end
    m.side='prey'
    if h.hp<h.max*WEAK and not h.shade and h.y<LAND and dist(m,h)<24 and World.build[World.at(h.x,h.y)]==0 then
      m.over=true
      m.turnT=(m.turnT or rnd()*6.28)+dt*1.1
      local x,y=h.x+cos(m.turnT)*3.4,h.y+sin(m.turnT)*3.4
      walk(m,x-m.x,y-m.y,dist(m,h)>6 and 6.4 or 4.4,dt)
      m.target=nil
      if rnd()<dt*.2 then G.voice(m,'call',.7) end
      teach('vulture','A vulture flies over you. It knows how much health you have left.',BAD)
      return true
    end
    m.over=nil
    -- Meat that nobody watches.
    m.eyeT=(m.eyeT or rnd()*2)-dt
    if m.eyeT<=0 then
      m.eyeT=2
      m.prize=nil
      for _,b in ipairs(G.bodies) do
        if not b.hero and not b.empty and (b.age or 0)>14 and dist(b,m)<13 and dist(b,h)>4.5 then
          for _,it in ipairs(b.items) do if it.id=='meat' then m.prize=b end end
        end
      end
    end
    local b=m.prize
    if b and dist(b,h)>4 then
      local d=dist(b,m)
      if d>.7 then walk(m,b.x-m.x,b.y-m.y,4.6,dt) m.hop=nil return true end
      m.hop=-min(11,-(m.hop or 0)+dt*30)
      m.gnaw=(m.gnaw or 0)+dt
      if m.gnaw>3 then
        m.gnaw,m.prize,m.hop=0,nil,nil
        for i,it in ipairs(b.items) do if it.id=='meat' then table.remove(b.items,i) break end end
        if #b.items==0 then b.empty=true end
      end
      return true
    end
    m.hop=nil
    return false
  end

  -- The herds that run together -----------------------------------------------------------------------------------
  -- A flight belongs to all animals of one spawner, or to the ones close by without a spawner.
  local flights={}
  W.flights=flights
  local function key(m) return m.spawner or m.mob end
  local function same(a,b) return a.mob==b.mob and (a.spawner==b.spawner) and not b.pet end
  function W.flee(m,from,time)
    local k=key(m)
    local dx,dy=m.x-from.x,m.y-from.y
    local l=max(.01,sqrt(dx*dx+dy*dy))
    local f=flights[k]
    if f and f.t>G.time and f.t-f.time*.5>G.time then return f end
    f={dx=dx/l,dy=dy/l,t=G.time+time,time=time,by=from}
    flights[k]=f
    -- They leave one after the other, and the closest one starts.
    for _,q in ipairs(G.mobs) do if same(m,q) and not q.dead and dist(q,m)<20 then q.goT=G.time+min(.9,dist(q,m)*.09) q.wind=nil end end
    if m.mob=='bison' then G.sound('plains_hooves',m,1,1,34) G.shake=max(G.shake,min(.35,3/max(3,dist(m,G.hero)))) else G.voice(m,'call',1,true) end
    return f
  end
  local function runs(m,dt,pace)
    local f=flights[key(m)]
    if not f then return false end
    if f.t<G.time then
      if (m.goT or 0)>0 then m.goT=0 m.hx,m.hy=m.x,m.y m.dodge=nil m.target=nil end
      return false
    end
    if (m.goT or 0)<=0 then return false end
    if m.goT>G.time then return true end
    m.target,m.angry=nil,nil
    -- Each one keeps its own line, and it goes around a rock.
    local dx,dy=f.dx,f.dy
    if m.dodge and m.dodge>G.time then dx,dy=dx*.35-dy*m.bend,dy*.35+dx*m.bend end
    local v,x,y=m.def.speed*pace,m.x,m.y
    walk(m,dx,dy,v,dt)
    -- An animal can creep along a rock with almost no way. That counts as a stop too.
    if (m.x-x)*dx+(m.y-y)*dy<v*dt*((m.slow or 0)>0 and .15 or .3) and (m.stun or 0)<=0 and (m.root or 0)<=0 then m.dodge=G.time+.5 m.bend=-(m.bend or rnd(0,1)*2-1) end
    return true
  end
  C.antelope.update=function(m,dt)
    if m.pet then return false end
    if runs(m,dt,1) then
      if rnd()<dt*.5 and (m.pose or 0)<=0 then G.act(m,'stott',.7,nil,{move=true}) end
      return true
    end
    local h=G.hero
    m.watchT=(m.watchT or rnd()*.3)-dt
    if m.watchT>0 then return m.alerted or false end
    m.watchT=.3
    local near=h.sneak and 2.6 or h.mount and 8 or 6
    local d=dist(m,h)
    local by=not h.shade and not G.aloft(h) and d<near and World.sight(m.x,m.y,h.x,h.y) and h
    if not by then for i=1,#G.mobs do local q=G.mobs[i] if q.side=='hunter' and not q.dead and dist(q,m)<5 then by=q break end end end
    if by then
      m.alerted=nil
      teach('antelope','One antelope runs, and all of them run. Sneak when you want to come close.')
      W.flee(m,by,4.5) return true
    end
    if not h.shade and not h.sneak and d<near+3.5 then
      if not m.alerted then m.alerted=true m.wx=nil G.act(m,'alarm',1.4) end
      face(m,h.x,h.y)
      return true
    end
    m.alerted=nil
    return false
  end
  C.antelope.harm=function(m,amount,source) if source and not m.pet then W.flee(m,source,5.5) end return amount end

  local TRAMPLE=1.1          -- Seconds until the same bison tramples again.
  local function trample(m)
    if (m.stampT or 0)>G.time then return end
    local f=flights[key(m)]
    local h=G.hero
    local function hits(e)
      if e.dead or e==m or e.mob=='bison' or e.under or G.aloft(e) then return false end
      local dx,dy=e.x-m.x,e.y-m.y
      return dx*dx+dy*dy<1 and dx*f.dx+dy*f.dy>.1
    end
    local e
    if not h.shade and not h.rollX and hits(h) then e=h else for i=1,#G.mobs do if hits(G.mobs[i]) then e=G.mobs[i] break end end end
    if not e then return end
    m.stampT=G.time+TRAMPLE
    if e==h and h.mount and rnd()<.5 then G.throwRider(f.dx,f.dy) end
    G.hurt(e,14+rnd()*8,m) G.shove(e,f.dx-f.dy*.6,f.dy+f.dx*.6,1.4)
    if e==h then teach('bison','The herd runs over everything. Do not stand before it.') end
  end
  C.bison.update=function(m,dt)
    if m.pet then return false end
    if runs(m,dt,1.12) then
      trample(m)
      if rnd()<dt*9 then G.burst(m.x-m.fx*.4,m.y-m.fy*.4,m.z+2,2,196,172,132,1,dust) end
      return true
    end
    return false
  end
  C.bison.harm=function(m,amount,source)
    if source and not m.pet then
      -- The one that takes the blows turns around when it has enough. The others run.
      local alone=true
      for i=1,#G.mobs do local q=G.mobs[i] if q~=m and same(m,q) and not q.dead and dist(q,m)<16 then alone=false break end end
      if not alone and m.hp-amount>m.max*.55 then W.flee(m,source,4.5) end
      if alone or m.hp-amount<=m.max*.55 then m.goT=0 m.target=source end
    end
    return amount
  end

  -- Hits of a creature on the hero, so a rule knows whether a blow missed him ---------------------------------------------
  G.on('hit',function(source) if source then source.hitT=G.time end end)

  -- The queen below the well --------------------------------------------------------------------------------------------------
  -- FANG is the way from the queen to the point of her sting, in tiles. PULL is the time between two pulls at it.
  local STUCK,FANG,PULL=2.4,2.3,.66
  W.stuck=STUCK
  G.on('blow',function(q)
    local m=q.source
    if not m or m.dead or not m.deed or m.deed.marks[1]~=q then return end
    local id=m.deed.row.id
    if m.mob=='scorpion_queen' and id=='sting' and not m.pet then
      if m.hitT==G.time then return end
      local h=G.hero
      -- A pet or a guard in the line stops the sting as well as the hero.
      for i=1,#G.mobs do local e=G.mobs[i] if e~=m and e.side=='ally' and not e.dead and Marks.inside(q,e.x,e.y) then return end end
      m.stun,m.stuckT=STUCK,G.time+STUCK
      m.hold='stuck' m.pose=0
      G.word(m,'Stuck','ffda48') G.sound('plains_stuck',m)
      m.pullT=PULL
      G.burst(m.x+m.fx*FANG,m.y+m.fy*FANG,m.z+3,12,224,190,130,1.8,dust)
      if dist(m,h)<14 then teach('sting','The sting of the queen sticks in the ground. Strike her now.',GOLD) end
    elseif m.mob=='winged_tiger' and id=='pounce' then
      local below=m.below
      m.below=nil
      if not below or m.hitT==G.time or m.pet then return end
      local h=G.hero
      -- It looks for the hero where he was, so its back is before him.
      if dist(m,h)>.3 then face(m,2*m.x-h.x,2*m.y-h.y) end
      m.stun,m.openT=2,G.time+2
      m.hold,m.pose='look',0
      G.word(m,'Open back','ffda48') G.sound('tiger_hurt',m)
      teach('tiger','You rolled below it, and it finds nobody. Its back is open for a moment.',GOLD)
    end
  end)
  C.scorpion_queen.update=function(m)
    if m.stuckT and m.stuckT<=G.time then m.stuckT=nil if m.hold=='stuck' then m.hold=nil end G.act(m,'flinch',.5) end
    return false
  end
  C.scorpion_queen.harm=function(m,amount,source,o)
    if m.asleep or not source then return amount end
    if m.stuckT and m.stuckT>G.time then if not o.soft then o.tone='ffe08a' end return amount*1.7 end
    if o.magic or o.soft then return amount end
    local dx,dy=source.x-m.x,source.y-m.y
    if (dx*m.fx+dy*m.fy)/max(.01,sqrt(dx*dx+dy*dy))>.5 then
      if (m.guardT or 0)<G.time then m.guardT=G.time+.9 G.word(m,'Armour','b8d0f0') G.sound('block',m,.8) end
      if source==G.hero then teach('claws','Her claws and her plates are in front. Go to her side, or wait for her sting.') end
      return amount*.5
    end
    return amount
  end

  -- The winged tiger --------------------------------------------------------------------------------------------------------------
  -- The wings go up while the mark follows the hero. In the second half the mark stands still, and the tiger is in the air.
  function W.rise(m,row) if type(m.look)~='table' or not m.look.acts or m.look.acts.threat then G.act(m,'threat',m.deed.t) end end
  C.winged_tiger.update=function(m)
    if m.openT and m.openT<=G.time then m.openT=nil if m.hold=='look' then m.hold=nil end end
    return false
  end
  C.winged_tiger.harm=function(m,amount,source,o)
    if m.openT and m.openT>G.time and source and not o.soft then o.crit=true return amount*2 end
    return amount
  end
  local function leaps(m)
    local deed=m.deed
    if deed.row.id~='pounce' or deed.done or not deed.from then return end
    if m.poseId=='threat' then G.act(m,'pounce',deed.t+deed.rest,deed.t) end
    local h,q=G.hero,deed.marks[1]
    if q and h.rollX and Marks.inside(q,h.x,h.y,.15) then m.below=true end
  end

  G.on('update',function(dt)
    local work=false
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.stuckT or m.mob=='winged_tiger' then work=true end
      if m.stuckT and m.pullT and not m.dead then
        -- Sand flies up at her sting each time she pulls.
        m.pullT=m.pullT-dt
        if m.pullT<=0 and m.stuckT>G.time then m.pullT=PULL G.burst(m.x+m.fx*FANG,m.y+m.fy*FANG,m.z+3,5,224,190,130,1.3,dust) G.sound('plains_scrape',m,.5,.7) end
      end
      if m.mob=='winged_tiger' then
        if m.deed then leaps(m) elseif m.below then m.below=nil end
        if m.openT and m.stun<=0 and m.hold=='look' then m.hold,m.openT=nil,nil end
      end
    end
    return work
  end,0.1)

  -- The fang of the tiger: the first blow after a roll -----------------------------------------------------------------------------------
  local rolled=-9
  G.on('update',function() local h=G.hero if h.rollX then rolled=G.time end end)
  local damage=G.damage
  function G.damage(it)
    local a,b=damage(it)
    local n=G.hero and G.hero.worn and G.hero.worn.pounce or 0
    if n>0 and G.time-rolled<1.1 then local k=1+n/100 return a*k,b*k end
    return a,b
  end
  G.on('strike',function(t,amount) if G.time-rolled<1.1 and (G.hero.worn.pounce or 0)>0 and rolled>0 then rolled=-9 G.word(G.hero,'Pounce','ffb45a') end end)

  local function clear() for k in pairs(flights) do flights[k]=nil end rolled=-9 W.laughT,W.testT=nil,nil end
  G.on('new',clear) G.on('load',clear)
end
