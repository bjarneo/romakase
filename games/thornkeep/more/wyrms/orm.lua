-- Orm the Elder in The Ring Hall. The fight has three phases.
--   1  He glides in rings around the hall and bites.
--   2  He also lays a ring around the hero, and the ring becomes smaller. For four seconds a gap stays open between the head and the tail,
--      and a fast hero runs out there. One old link is red and soft, and three blows on it break the ring at each time.
--   3  He also goes below the floor and comes up under a mark, and the hall falls in at marked places.
-- m.act2 is the name of the part that he does now: rest, glide, fight, ring or below. m.actT is its time.
local O={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
local WIDE,TIGHT,SHRINK=3,1.75,6.5   -- The first and the last radius of the ring in tiles, and the seconds between them.
local SHUT=2.1                         -- The radius at which the head reaches the tail.
local BLOWS=3                          -- The blows on the soft link that break the ring.
O.WIDE,O.TIGHT,O.SHRINK,O.SHUT,O.BLOWS=WIDE,TIGHT,SHRINK,SHUT,BLOWS
function O.game(G,P,S,L,T)
  local World,X,D=require 'world',require 'data',require 'defs'
  local W,C=G.wyrm,X.creatures
  local q=World.places.wyrms or {}
  local hall=q.ring or {x=0,y=0,r=12.4}
  local cx,cy=hall.x,hall.y
  local def=C.orm
  local function away(m,x,y) return sqrt((m.x-x)^2+(m.y-y)^2) end
  local function pose(m) return (m.pose or 0)>0 or m.wind or m.deed end
  -- The hall that he fights in: the great hall, or the open ground around him in a trial.
  local function middle(m) if (m.hx-cx)^2+(m.hy-cy)^2<18^2 then return cx,cy,hall.r-1.2 end return m.hx,m.hy,10 end
  O.middle=middle
  local function set(m,act,time) m.act2,m.actT=act,time end

  -- The ring -----------------------------------------------------------------------------------
  -- Return a middle for the ring close to x,y where the whole circle lies on free ground.
  local function room(m,x,y,r)
    local a,b,far=middle(m)
    local dx,dy=x-a,y-b
    local l=sqrt(dx*dx+dy*dy)
    if l>far-r then local k=max(0,far-r)/l x,y=a+dx*k,b+dy*k end
    local bad=0
    for i=0,15 do if not World.clear(x+cos(i*pi/8)*r,y+sin(i*pi/8)*r,.2) then bad=bad+1 end end
    return x,y,bad
  end
  local function soft(m)
    -- The link that lies far from the head, and in front of the hero when there is a choice. Its place must be free on the inner side.
    local h,l=G.hero,m.links
    local best,pick=-1e9,nil
    for i=5,13 do
      local x,y=l[i*3],l[i*3+1]
      local dx,dy=x-m.ringX,y-m.ringY
      local d=max(.01,sqrt(dx*dx+dy*dy))
      -- The hero stands on this place when he strikes.
      local u,v=m.ringX+dx/d*(d-.9),m.ringY+dy/d*(d-.9)
      if l[i*3+2]>-2 and World.clear(u,v,.26) then
        local s=((x-h.x)*h.fx+(y-h.y)*h.fy)*.3-abs(i-9)*.25
        if s>best then best,pick=s,i end
      end
    end
    return pick
  end
  function O.squeeze(m)
    local h=G.hero
    local x,y,bad=room(m,h.x,h.y,WIDE)
    if bad>3 then return false end
    if not W.ring(m,x,y,WIDE,{speed=8.4,close=3,fn=function()
      -- The ring lies around the hero, or he was faster.
      -- W.ring calls this again for each new radius. Only the first call counts.
      if m.act2~='ring' or m.closed then return end
      if sqrt((h.x-m.ringX)^2+(h.y-m.ringY)^2)>WIDE+.2 or h.hp<=0 then O.open(m,1.6,'He bites his own tail.') return end
      m.closed,m.shrinkT=true,0
      -- From here on the body slides only as fast as the ring becomes smaller, so the soft link and the gap stay close to their places.
      m.wyrm.fast=1.3
      m.soft=soft(m)
      W.soft(m,m.soft)
      S.soft=m
      m.need=BLOWS
      if not h.flags.wyrms_ring then h.flags.wyrms_ring=true G.say('The ring closes. Run out through the gap, or strike the red link.','ffda48') end
      G.voice(m,'call',1,true)
    end}) then return false end
    m.ringX,m.ringY,m.closed=x,y,nil
    set(m,'ring',26)
    m.ringT=G.time
    G.say('Orm draws a ring around you.','ffb46a')
    return true
  end
  -- End the ring. stun is the time in which he cannot move.
  function O.open(m,stun,text)
    W.soft(m,nil) W.free(m)
    m.soft,m.closed,m.need,m.shut=nil,nil,nil,nil
    S.soft=nil
    if stun then m.stun=max(m.stun or 0,stun) end
    if text then G.say(text,'ffda48') end
    set(m,'fight',2.6)
    m.ringWait=7+rnd()*3
  end
  local function ring(m,dt)
    local h=G.hero
    if not m.closed then
      -- The body runs around the hero. He can still leave through the gap in front of the head.
      if m.actT<=16 or m.wyrm.mode~='ring' then O.open(m) end
      return true
    end
    m.shrinkT=m.shrinkT+dt
    local u=min(1,m.shrinkT/SHRINK)
    local r=WIDE+(TIGHT-WIDE)*u
    W.ring(m,m.ringX,m.ringY,r)
    if r<=SHUT and not m.shut then
      -- The head lies on the tail now. Only the soft link is left.
      m.shut=true
      G.shake=min(1,G.shake+.35) G.sound('stair_rumble',h) G.voice(m,'blow',1)
    end
    -- The hero can be out of the ring, because a link lets him through after a moment.
    if sqrt((h.x-m.ringX)^2+(h.y-m.ringY)^2)>r+.75 then O.open(m,2.2,'He bites his own tail.') return true end
    if rnd()<dt*8*u then G.burst(m.ringX+rnd()*4-2,m.ringY+rnd()*4-2,m.z+3,2,150,160,176,.8) end
    if u>=1 then
      -- He presses three times, and then the ring opens.
      m.press=(m.press or .5)-dt
      if m.press<=0 then
        m.press=1
        m.pressN=(m.pressN or 0)+1
        G.shake=min(1,G.shake+.4) G.sound('stair_rumble',h)
        G.hurt(h,h.max*.16,m,{pure=true})
        if m.pressN>=3 or h.hp<=0 then m.press,m.pressN=nil,nil O.open(m) end
      end
    end
    return true
  end
  -- A blow on the soft link. It needs no strong arm, only the right place.
  def.harm=function(m,amount,source,o)
    if m.act2=='rest' and source==G.hero then O.wake(m) return amount*1.5 end
    if m.soft and o.link and m.links then
      local l=m.links
      local x,y=l[m.soft*3]-l[o.link*3],l[m.soft*3+1]-l[o.link*3+1]
      if o.link==m.soft or x*x+y*y<.5 and source==G.hero then
        m.need=(m.need or BLOWS)-(o.crit and 2 or 1)
        for _=1,3 do G.burst(l[m.soft*3],l[m.soft*3+1],m.z+10,5,255,120,90,2) end
        if m.need<=0 then
          m.press,m.pressN=nil,nil
          O.open(m,3.6,'The ring breaks!')
          G.word(m,'Broken','ffda48') G.sound('fallbig',m) G.voice(m,'hurt',1,true) G.shake=min(1,G.shake+.5)
          G.hero.flags.wyrms_broke=true
        else G.word(m,m.need==1 and 'Once more' or 'Twice more','ff8a7a') end
        return amount*1.5+m.max*.012
      end
      return amount*.6
    end
    if (m.stun or 0)>0 then return amount*1.3 end
    return amount
  end

  -- The glide -------------------------------------------------------------------------------------
  local function glide(m,dt)
    local a,b,far=middle(m)
    local h=G.hero
    -- The ring that he glides on goes around the hall. The hero stands inside of it or beside it.
    m.ang=m.ang or atan2(m.y-b,m.x-a)
    local r=min(far-1.6,8.6)
    local v=m.phase==1 and 6.2 or 7.2
    for k=1,2 do
      local n=m.ang+m.side2*(v*dt+.35)/r
      local x,y=a+cos(n)*r,b+sin(n)*r
      local dx,dy=x-m.x,y-m.y
      local l=sqrt(dx*dx+dy*dy)
      if l<.02 then break end
      local px,py=m.x,m.y
      local s=min(l,v*dt)
      World.move(m,dx/l*s,dy/l*s,m.r)
      m.fx,m.fy,m.moving,m.z=dx/l,dy/l,.12,World.z(m.x,m.y)
      local went=sqrt((m.x-px)^2+(m.y-py)^2)
      m.ang=atan2(m.y-b,m.x-a)
      if went>=s*.4 then m.jam=0 break end
      m.jam=(m.jam or 0)+dt
      -- Something stands in the way. He turns around.
      if m.jam>.35 then m.side2=-m.side2 m.jam=0 end
    end
    -- He bites from the glide when the head comes close.
    m.snapT=(m.snapT or .8)-dt
    if m.snapT<=0 and away(m,h.x,h.y)<3.8 and h.hp>0 then
      m.snapT=1.7
      G.startDeed(m,def.deeds[1],h,away(m,h.x,h.y))
      m.target=h
    end
    return true
  end

  -- The hall falls in -----------------------------------------------------------------------------------
  -- Stones never land on more than one third of the ground around the hero, so there is always a free place beside each mark.
  function O.rain(m,n)
    local h=G.hero
    local a,b,far=middle(m)
    local list={}
    for i=1,n do
      for _=1,12 do
        local t,l=rnd()*2*pi,i==1 and rnd()*.5 or 2.9+rnd()*3.6
        local x,y=h.x+cos(t)*l,h.y+sin(t)*l
        local ok=(x-a)^2+(y-b)^2<(far+.6)^2 and World.free(x,y)
        for _,p in ipairs(list) do if (p[1]-x)^2+(p[2]-y)^2<2.9^2 then ok=false end end
        for _,z in ipairs(G.zones) do if not z.mine and (z.x-x)^2+(z.y-y)^2<(1.4+(z.r or 1))^2 then ok=false end end
        if ok then list[#list+1]={x,y} T.fall(x,y,{r=1.35,time=1.35+i*.12,dmg=(def.lo+def.hi)/2*1.35,source=m}) break end
      end
    end
    return #list
  end

  -- His blow from below. A frame makes no table of its own.
  local rising={r=2.2,dmg=2.1,time=1.25,slide=3,rest=0}
  function O.wake(m)
    if m.act2~='rest' then return end
    m.hold=nil W.free(m)
    set(m,'fight',3.5)
    m.side2=rnd()<.5 and 1 or -1
    m.target,m.alert,m.met=G.hero,9,true
    G.face(m,G.hero.x,G.hero.y)
    G.act(m,'roar',1.9,.7) G.voice(m,'call',1,true)
    G.shake=min(1,G.shake+.6)
    local h=G.hero
    G.say(h.flags.wyrms_bell and 'Orm: You rang. I came. Now you came.' or 'Orm: Small steps, on my back.','c6fff0')
  end
  def.update=function(m,dt)
    local h=G.hero
    local a,b,far=middle(m)
    m.act2=m.act2 or 'fight'
    m.actT=(m.actT or 3)-dt
    m.side2=m.side2 or 1
    if m.act2=='rest' then
      -- He lies in a ring in the middle of his picture and sleeps. The hero wakes him in the ring, and not on the gallery.
      local d=sqrt((h.x-a)^2+(h.y-b)^2)
      if h.hp>0 and not h.shade and World.together(m.x,m.y,h.x,h.y) and d<(h.sneak and 5.2 or 9.6) then O.wake(m) else m.hold='coil' m.target=nil end
      return true
    end
    if m.act2=='ring' then return ring(m,dt) end
    if m.champion then return false end
    m.ringWait=(m.ringWait or 3)-dt
    local dig=m.wyrm.mode=='dig'
    if m.act2=='below' then
      if dig then
        if h.hp<=0 then if m.under and not m.wyrm.up then L.strike(m,a,b) end return true end
        L.chase(m,h,6.9,rising)
        return true
      end
      -- He comes up two or three times, and the roof loses stones each time he goes down. They lie on the ground before he comes up.
      m.dives=(m.dives or 1)-1
      if m.dives>0 and h.hp>0 then W.dig(m,h.x,h.y,{speed=6.9}) O.rain(m,3) return true end
      m.stun=max(m.stun or 0,1.5)
      set(m,'fight',3.6+rnd()*1.4)
      return true
    end
    if dig then return true end
    -- The hero left the hall or fell. Orm goes back to his place and sleeps.
    local gone=h.hp<=0 or h.shade or not World.together(m.x,m.y,h.x,h.y) or sqrt((h.x-a)^2+(h.y-b)^2)>far+9
    if gone then
      m.goneT=(m.goneT or 0)+dt
      if m.goneT>4 then
        m.target=nil
        if away(m,a,b)<1.4 then m.act2,m.goneT='rest',nil m.hp=min(m.max,m.hp+m.max*.25) m.hold='coil' return true end
        local l=away(m,a,b) World.move(m,(a-m.x)/l*4*dt,(b-m.y)/l*4*dt,m.r) m.fx,m.fy,m.moving,m.z=(a-m.x)/l,(b-m.y)/l,.12,World.z(m.x,m.y)
        return true
      end
    else m.goneT=nil m.target,m.alert=h,6 end
    -- A stone falls into each mark of the deed that brings down the roof.
    local deed=m.deed
    if deed and deed.row.id=='fall' and deed~=m.fell then
      m.fell=deed
      for i,z in ipairs(deed.marks) do S.falls[#S.falls+1]={x=z.x,y=z.y,t=z.time,time=z.time,high=200,v=i%3+1,scale=1.4} end
    end
    if m.phase>=3 and not (deed and deed.row.id=='fall') then
      m.rainT=(m.rainT or 1.5)-dt
      if m.rainT<=0 and not gone and not deed then
        m.rainT=2.4+rnd()*.8
        O.rain(m,2+rnd(2))
        -- No deed starts before the stones lie on the ground, so there is always a free place.
        m.ability=max(m.ability or 0,1.75)
      end
    end
    -- The time of this part is over: no new deed starts, and the next part follows the present one.
    if m.actT<=0 and not gone then m.ability=max(m.ability or 0,.3) end
    if pose(m) then return false end
    if m.act2=='glide' then
      if m.actT<=0 then set(m,'fight',3+rnd()*1.5) m.ability=.1 return false end
      return glide(m,dt)
    end
    if m.actT<=0 and not gone then
      -- What comes next: the ring when its time came, the floor in the last phase, and a glide in all other cases.
      if m.phase>=2 and m.ringWait<=0 and h.hp>0 and O.squeeze(m) then return true end
      if m.phase>=3 and m.lastAct~='below' then
        m.lastAct='below' m.dives=1+rnd(2)
        set(m,'below',20)
        if W.dig(m,h.x,h.y,{speed=6.9}) then O.rain(m,3) else set(m,'glide',3) end
        return true
      end
      m.lastAct='glide'
      m.side2=rnd()<.5 and 1 or -1 m.ang=nil
      set(m,'glide',3.4+rnd()*1.6)
      return true
    end
    return false
  end

  -- Moments --------------------------------------------------------------------------------------------------------
  G.on('spawn',function(m)
    if m.mob~='orm' then return end
    m.act2,m.side2='fight',1
    if m.spawner then m.act2,m.hold='rest','coil' end
  end)
  G.on('phase',function(m,n)
    if m.mob~='orm' then return end
    G.voice(m,'call',1,true) G.shake=min(1,G.shake+.6)
    if m.act2=='ring' then O.open(m) elseif m.act2=='below' then return end
    -- The deed that opens the phase comes first. Then the new part of the fight follows.
    set(m,'fight',1)
    m.lastAct,m.ringWait=nil,n==2 and 0 or 7
  end)
  local loot=G.lootOf
  function G.lootOf(m,first)
    local l=loot(m,first)
    local h=G.hero
    local relic=m.boss and P.gives[m.mob]
    if relic and not (h.named and h.named[relic]) then
      local there for _,it in ipairs(l) do if it.id==relic then there=true end end
      if not there then l[#l+1]=G.relic(relic) end
    end
    -- One third ember is enough.
    if m.mob=='orm' and G.count('ember_3')==0 then table.insert(l,1,G.item('ember_3')) end
    return l
  end
  G.on('kill',function(m,source,mine)
    if m.mob~='orm' then return end
    W.soft(m,nil)
    S.soft=nil
    if mine then
      G.hero.flags.wyrms_orm=true
      G.say('The hall is still. The mountain breathes out.','c6fff0')
      T.after=nil
    end
  end)
end
return O
