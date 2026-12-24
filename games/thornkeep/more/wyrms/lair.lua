-- The wyrms of the land and their trails.
-- A wyrm has three beds, and each day of the game it lies in another one. A trail leads from a road to the bed of today.
--   Rime Wyrm    It wears ice, and the ice takes half of each blow. Fire breaks the ice, and the red skin below it is soft for a time.
--   Blind Wyrm   It is below the sand and hears steps. A hero who sneaks or stands still is safe. It goes to a stone that lands on the sand.
--   Gloam Wyrm   The dark takes two thirds of each blow, and light shows the wyrm. It puts the fires around it out from time to time.
local L={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
local BARE,HUSH=12,3       -- The seconds without ice, and the seconds of silence after which the Blind Wyrm loses the hero.
L.BARE,L.HUSH=BARE,HUSH
local turnOf={rime_wyrm=0,blind_wyrm=1,gloam_wyrm=2}
function L.game(G,P,S)
  local World,X,D=require 'world',require 'data',require 'defs'
  local W,C=G.wyrm,X.creatures
  local q=World.places.wyrms or {beds={}}
  local LAND=D.LAND

  -- Beds and trails ------------------------------------------------------------------------
  function L.day() return floor((G.clock or 0)/1440) end
  local lists={}
  -- The trail gets a soft line with a step of 1.1 tiles, so the furrow has no holes.
  local function smooth(p)
    if p.soft then return p end
    local n=#p/2
    local l,left={soft=true},0
    local function at(k) k=max(1,min(n,k)) return p[k*2-1],p[k*2] end
    for k=1,n-1 do
      local ax,ay=at(k-1) local bx,by=at(k) local cx,cy=at(k+1) local ex,ey=at(k+2)
      local long=sqrt((cx-bx)^2+(cy-by)^2)
      while left<long do
        local t=left/long
        local function m(a,b,c,d) return .5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t*t*t) end
        local x,y=m(ax,bx,cx,ex),m(ay,by,cy,ey)
        if not World.free(x,y) then x,y=bx,by end
        l[#l+1]=x l[#l+1]=y
        left=left+1.1
      end
      left=left-long
    end
    return l
  end
  for i,b in ipairs(q.beds) do b.id=i lists[b.k]=lists[b.k] or {} table.insert(lists[b.k],b) end
  -- Return the bed of a wyrm on a day. back=1 is yesterday.
  function L.bed(id,back)
    local l=lists[id]
    if l then return l[(L.day()-(back or 0)+turnOf[id])%#l+1] end
  end
  G.gates.wyrm_bed=function(s) local b=q.beds[s.bed] return b~=nil and L.bed(b.k)==b and (b.k~='gloam_wyrm' or G.night()) end
  local trailT,seenX,seenY=0,0,0
  local function trails()
    local l=S.tracks
    for i=#l,1,-1 do l[i]=nil end
    local h=G.hero
    if h.y>=LAND then return end
    for _,id in ipairs{'rime_wyrm','blind_wyrm','gloam_wyrm'} do
      for back=0,1 do
        local b=L.bed(id,back)
        if b and (b.x-h.x)^2+(b.y-h.y)^2<90^2 then
          b.trail=smooth(b.trail)
          b.show=b.show or {{soil=b.soil,trail=b.trail},{soil=b.soil,trail=b.trail,old=true}}
          l[#l+1]=b.show[(back==1 or not G.bossReady(id)) and 2 or 1]
        end
      end
    end
  end
  L.trails=trails

  -- Helpers ---------------------------------------------------------------------------------------
  local function mode(m) return m.wyrm and m.wyrm.mode end
  local function away(m,x,y) return sqrt((m.x-x)^2+(m.y-y)^2) end
  local function mean(m) return (m.def.lo+m.def.hi)/2 end
  -- The blow from below of each wyrm, and the speeds of the Blind Wyrm below the sand. A frame makes no table of its own.
  local rime,gloam={kind='frost',dmg=1.75,r=1.9},{kind='shadow',dmg=1.7}
  local hunt,roam={speed=6.2},{speed=2.1}
  -- Come out of the ground at x,y below a mark. The mark ends at the moment when the head breaks the ground.
  function L.strike(m,x,y,o)
    o=o or {}
    local a,b,ok=G.place(x,y,.5)
    if not ok and not World.clear(a,b,.3) then return false end
    return W.burst(m,a,b,{time=o.time or 1.15,slide=o.slide or 4.4,dx=o.dx,dy=o.dy,warn=function(_,u,v,time)
      m.markT=time
      G.mark('circle',u,v,{r=o.r or 1.9,time=time,dmg=mean(m)*(o.dmg or 1.9),source=m,kind=o.kind or 'slam',hit=o.hit or {push=1.7,throw=true}}).heavy=true
      if G.voice then G.voice(m,'call',.7) end
    end,fn=function(_,u,v) m.tired=o.rest or 1.6 if o.fn then o.fn(m,u,v) end end})
  end
  -- Go below the hero. Return true while the wyrm is on its way.
  local function chase(m,t,speed,o)
    local w=m.wyrm
    if w.mode~='dig' then return W.dig(m,t.x,t.y,{speed=speed}) end
    if w.phase=='under' or w.phase=='wait' then
      if not w.up then
        W.dig(m,t.x,t.y)
        if m.under and (w.x-t.x)^2+(w.y-t.y)^2<1.7 then L.strike(m,t.x,t.y,o) end
      end
    end
    return true
  end
  L.chase=chase
  -- A head that landed on something firm goes below again and comes up in another place.
  local function wedged(m,t)
    if mode(m) or m.under or (m.stun or 0)>0 or (m.root or 0)>0 or World.free(m.x,m.y) then return false end
    m.tired=nil
    if t then return chase(m,t,6) end
    return W.dig(m,m.hx,m.hy,{speed=6})
  end
  -- Trees or a wall can stand between a wyrm and its target. A wyrm that waits there for a moment goes below the ground.
  local function barred(m,dt)
    if m.tired or m.back or (m.moving or 0)>0 or m.cool>0 or m.wind or m.deed or (m.pose or 0)>0 or (m.stun or 0)>0 then m.barT=0 return false end
    m.barT=(m.barT or 0)+dt
    if m.barT<1.3 then return false end
    m.barT=0
    return true
  end
  -- A wyrm that sleeps wakes when the hero comes close or strikes it. A quiet hero comes much closer, and his first blow is hard.
  local function asleep(m,far)
    if not m.asleep then return false end
    local h=G.hero
    local _,d=W.near(m,h.x,h.y)
    local near=h.hp>0 and not h.shade and World.together(m.x,m.y,h.x,h.y) and (d or 99)<(h.sneak and 1.6 or (h.worn and h.worn.hush or 0)>0 and far*.6 or far)
    if near or m.hp<m.max then
      m.asleep=nil
      W.free(m) m.hold=nil
      m.target,m.alert,m.met,m.think=h,8,true,.3
      G.act(m,'roar',1.25)
      return true
    end
    m.hold='sleep'
    return true
  end
  local function caught(m,amount,source)
    if m.asleep and source==G.hero then G.word(m,'Asleep','ffda48') return amount*2 end
    return amount
  end

  -- A wyrm that lost the hero goes below, comes up at its bed and sleeps again. Its wounds close in this sleep.
  local function homeward(m,dt)
    if m.target or m.champion or mode(m) or m.asleep then m.idleT=nil return false end
    m.idleT=(m.idleT or 0)+dt
    if m.idleT<4 then return false end
    m.idleT,m.tired=nil,nil
    if away(m,m.hx,m.hy)>2.5 then return W.dig(m,m.hx,m.hy,{speed=5}) end
    if m.spawner then m.asleep,m.hp,m.bare,m.tint,m.ice=true,m.max,nil,nil,1 return true end
    return false
  end

  -- The Rime Wyrm ---------------------------------------------------------------------------------
  local pale,sore={60,1,1},{255,150,132}
  C.rime_wyrm.update=function(m,dt)
    if asleep(m,6.4) then return true end
    m.ice=m.ice or 1
    if m.bare then
      m.bare=m.bare-dt
      if m.bare<=0 then
        m.bare,m.ice,m.tint=nil,1,nil
        G.word(m,'Ice','9fdcff') G.sound('blade_frost',m)
        for i=0,16,2 do local l=m.links if l[i*3+2]>-2 then G.burst(l[i*3],l[i*3+1],m.z+10,5,190,235,255,1.2) end end
      else m.tint=sore end
    end
    m.digT=(m.digT or 5)-dt
    if m.tired and not mode(m) then m.tired=m.tired-dt if m.tired<=0 then m.tired=nil end end
    local t=m.target
    if wedged(m,t) or homeward(m,dt) then return true end
    if mode(m)=='dig' then if t and not m.wyrm.up then chase(m,t,6.4,rime) elseif not t and m.under and not m.wyrm.up then L.strike(m,m.hx,m.hy) end return true end
    if t and (m.digT<=0 or barred(m,dt)) and not m.champion and (m.pose or 0)<=0 and not m.wind and (m.root or 0)<=0 and away(m,t.x,t.y)<16 then
      m.digT=10+rnd()*4
      if not t.def and rnd()<.5 then G.say('The snow closes over the wyrm. Keep moving.','9fdcff') end
      return chase(m,t,6.4)
    end
    return m.tired and true or false
  end
  C.rime_wyrm.harm=function(m,amount,source,o)
    amount=caught(m,amount,source)
    if m.bare then return amount*1.3 end
    if o.fire and o.fire>0 or o.ignite then
      m.ice=(m.ice or 1)-min(.5,.16+(o.fire or 4)*.022)
      if m.ice<=0 then
        m.bare,m.tint=BARE,sore
        G.word(m,'Ice breaks','ffb46a') G.sound('mark_frost',m) G.shake=min(1,G.shake+.2)
        for i=0,16 do local l=m.links if l[i*3+2]>-2 then G.burst(l[i*3],l[i*3+1],m.z+12,6,214,242,255,2.4) end end
        if not G.hero.flags.wyrms_ice then G.hero.flags.wyrms_ice=true G.say('The fire breaks the ice. The red skin below it is soft.','ffda48') end
        return amount*1.3
      end
      return amount
    end
    return amount*.5
  end

  -- The Blind Wyrm ---------------------------------------------------------------------------------
  -- How far a wyrm below the sand hears the hero, in tiles.
  function L.noise(h)
    if h.shade or h.hp<=0 then return 0 end
    local n=0
    if h.swingT or h.casting or (h.pose or 0)>0 and h.poseAt then n=6.5 end
    if h.moving then n=max(n,h.sneak and 0 or h.mount and 13 or 9) end
    if (h.roll or 0)>0 then n=max(n,8) end
    if (h.worn and h.worn.hush or 0)>0 then n=n*.55 end
    return n
  end
  local function hear(m,x,y,stone)
    if m.stoneT and m.stoneT>0 and not stone then return end
    m.heard,m.hx2,m.hy2,m.quiet=true,x,y,0
    if stone then m.stoneT=4 end
  end
  L.hear=hear
  C.blind_wyrm.update=function(m,dt)
    local h,w=G.hero,m.wyrm
    m.quiet=(m.quiet or 9)+dt
    m.stoneT=max(0,(m.stoneT or 0)-dt)
    local together=World.together(m.x,m.y,h.x,h.y)
    local d=m.under and away(m,h.x,h.y) or select(2,W.near(m,h.x,h.y)) or away(m,h.x,h.y)
    if together and d<L.noise(h) then
      if m.quiet>HUSH and m.under and not h.flags.wyrms_ear then h.flags.wyrms_ear=true G.say('The sand moves toward your steps. Stand still, or sneak.','ffda48') end
      hear(m,h.x,h.y)
    end
    if m.champion then
      -- A champion does not hide. It comes up once, and it stays above the sand.
      if w.mode=='dig' then if m.under and not w.up then L.strike(m,h.x,h.y,{r=1.8}) end return true end
      return false
    end
    if w.mode=='dig' then
      if not m.under or w.up then return true end
      if m.heard and m.quiet<=HUSH then
        m.lost=nil
        W.dig(m,m.hx2,m.hy2,hunt)
        if (w.x-m.hx2)^2+(w.y-m.hy2)^2<.9 then
          local stone=(m.stoneT or 0)>0
          L.strike(m,m.hx2,m.hy2,{time=1.05,r=1.8,dmg=1.8,slide=stone and 2.4 or 4,rest=.6,fn=function()
            m.upT,m.heard=stone and 9 or 6.5+rnd()*2,nil
            if stone then m.dazeT=3.6 G.word(m,'Fooled','ffda48') end
          end})
        end
      else
        if m.heard then m.heard=nil if together and d<14 then G.say('The sand is still again.','c8d0e0') end end
        -- It roams around its bed and listens.
        if not m.roamX or (w.x-m.roamX)^2+(w.y-m.roamY)^2<.5 or (m.roamT or 0)<=0 then
          local a=rnd()*2*pi
          m.roamX,m.roamY=G.place(m.hx+cos(a)*(2+rnd()*4),m.hy+sin(a)*(2+rnd()*4),.5) m.roamT=4+rnd()*3
        end
        m.roamT=m.roamT-dt
        W.dig(m,m.roamX,m.roamY,roam)
      end
      m.target=nil
      return true
    end
    if m.dazeT and not w.mode then m.stun=max(m.stun or 0,m.dazeT) m.dazeT=nil return true end
    if wedged(m) then return true end
    -- Above the sand, it fights what it hears. Then it goes down again.
    m.upT=(m.upT or 6)-dt
    if m.pose and m.pose>0 or m.wind then return false end
    if m.upT<=0 or m.quiet>2.6 and d>1.6 then m.target,m.heard=nil,nil W.dig(m,m.hx,m.hy,{speed=5}) return true end
    if m.quiet<2.6 or d<1.6 then m.target,m.alert=h,4 return false end
    m.target=nil
    m.hold='rise'
    return true
  end
  C.blind_wyrm.harm=function(m,amount,source,o)
    if source==G.hero then hear(m,source.x,source.y) end
    if (m.stun or 0)>0 then return amount*1.35 end
    return amount
  end

  -- The Gloam Wyrm -----------------------------------------------------------------------------------
  -- Without the rule of light, only a fire close to the wyrm counts.
  local function hot(t) return t.light and t.light.fire end
  function L.lit(m)
    local e=W.head(m)
    if G.lightAt then return max(G.lightAt(e.x,e.y),G.lightAt(m.x,m.y))>=(G.LIT or .5) end
    if World.near(e.x,e.y,5,hot) then return true end
    local h=G.hero
    return not G.night() and m.y<LAND or ((h.lamp or 0)>0 or false) and G.dist(m,h)<5
  end
  C.gloam_wyrm.update=function(m,dt)
    if asleep(m,5.8) then m.alpha=110 return true end
    m.lookT=(m.lookT or 0)-dt
    if m.lookT<=0 then m.lookT=.2 m.inLamp=L.lit(m) end
    -- In the dark the body almost disappears, and only its stars stay.
    local want=m.inLamp and 255 or 120
    local a=m.alpha or 255
    m.alpha=a+max(-dt*260,min(dt*420,want-a))
    if mode(m)=='dig' then
      if m.leaves2 and m.under then m.gone2=true end
      if m.target and not m.wyrm.up and not m.leaves2 then chase(m,m.target,6,gloam) elseif not m.target and not m.leaves2 and m.under and not m.wyrm.up then L.strike(m,m.hx,m.hy) end
      return true
    end
    -- On the land it goes below with the last dark.
    if m.spawner and m.y<LAND and not G.night() and not m.champion then m.leaves2=true W.dig(m,m.x,m.y,{speed=5}) G.say('The Gloam Wyrm goes below with the last dark.','c89aff') return true end
    if wedged(m,m.target) or homeward(m,dt) then return true end
    if m.tired then m.tired=m.tired-dt if m.tired<=0 then m.tired=nil end return true end
    m.eatT=(m.eatT or 14)-dt
    if m.target and m.eatT<=0 and G.snuff and (m.pose or 0)<=0 and not m.wind then
      m.eatT=2
      if World.near(m.x,m.y,6.5,hot) then
        m.eatT=26
        G.act(m,'roar',1.5,1.1)
        G.say('The Gloam Wyrm draws the light in.','c89aff')
        m.eats=1.1
      end
    end
    if m.eats then m.eats=m.eats-dt if m.eats<=0 then m.eats=nil G.snuff(m.x,m.y,7,200) if G.hero.flags.wyrms_eat==nil then G.hero.flags.wyrms_eat=true G.say('It ate the fires. Light them again.','ffda48') end end end
    m.digT=(m.digT or 11)-dt
    if m.target and (m.digT<=0 or barred(m,dt)) and not m.champion and (m.pose or 0)<=0 and not m.wind and (m.root or 0)<=0 then m.digT=15+rnd()*5 return chase(m,m.target,6) end
    return false
  end
  C.gloam_wyrm.harm=function(m,amount,source,o)
    amount=caught(m,amount,source)
    if o.holy or L.lit(m) then return amount*(o.holy and 1.25 or 1) end
    if source==G.hero and (m.toldT or 0)<G.time then
      m.toldT=G.time+7
      G.word(m,'Dark','b48aff')
      if not G.hero.flags.wyrms_dark then G.hero.flags.wyrms_dark=true G.say('The dark takes the blow. Fight it beside a fire, or hold a torch.','ffda48') end
    end
    return amount*.35
  end

  -- Moments ---------------------------------------------------------------------------------------------
  G.on('spawn',function(m)
    local id=m.mob
    if not turnOf[id] or not m.wyrm then return end
    if id=='blind_wyrm' and m.spawner then
      -- It waits below the sand.
      W.bury(m)
    elseif m.spawner and not m.target then
      m.asleep,m.hold=true,'sleep'
    end
  end)
  G.on('update',function(dt)
    trailT=trailT-dt
    -- After a long step, such as a door or a gate, the trails come at once.
    local h=G.hero
    if trailT<=0 or abs(h.x-seenX)+abs(h.y-seenY)>12 then trailT,seenX,seenY=1,h.x,h.y trails() end
    for i=#G.mobs,1,-1 do
      local m=G.mobs[i]
      if m.gone2 then G.drop(m) table.remove(G.mobs,i) end
    end
    -- A stone in the air.
    local s=L.stone
    if s then
      s.t=s.t-dt
      if s.t<=0 then
        L.stone=nil
        G.burst(s.x,s.y,World.z(s.x,s.y)+2,8,206,186,150,1.2) G.sound('dig',s)
        for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='blind_wyrm' and away(m,s.x,s.y)<16 then hear(m,s.x,s.y,true) end end
      end
    end
    return L.stone~=nil
  end,0.1)
  local function drop() L.stone=nil trailT=0 end
  G.on('new',drop) G.on('load',drop)

  -- The stone: a hero near a Blind Wyrm can throw one. It takes no item, because sand has enough of them.
  local offer={kind='wyrm_stone',label='Throw a stone'}
  G.on('focus',function(h,give)
    if h.shade or h.boat or h.mount or L.stone then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='blind_wyrm' and not m.dead and m.under and away(m,h.x,h.y)<13 then
        offer.x,offer.y=h.x+h.fx*2,h.y+h.fy*2
        give(1.4,offer.x,offer.y,offer)
        return
      end
    end
  end)
  function L.throw()
    local h=G.hero
    local x,y=h.x,h.y
    -- The stone lands on the last open tile in front of the hero, at most 6 tiles away.
    for k=4,12 do local a,b=h.x+h.fx*k*.5,h.y+h.fy*k*.5 if not World.free(a,b) then break end x,y=a,b end
    L.stone={x=x,y=y,x0=h.x,y0=h.y,t=.55,time=.55}
    G.act(h,'throw',.35) G.sound('swing')
    return true
  end
end
return L
