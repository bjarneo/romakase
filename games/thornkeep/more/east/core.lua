-- What the files of the pack share: flags, gifts, blows that do nothing, the actions at the things of the map, red beans, cucumbers,
-- the breath of the hero and the place of his shadow.
-- hero.flags holds what the hero did here. Each name starts with east_, and each value is a number.
local C={}
local floor,min,max,sqrt,abs,sin,cos,atan2,pi=math.floor,math.min,math.max,math.sqrt,math.abs,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
C.GOLD,C.GOOD,C.BAD,C.PALE='ffda48','9ae05a','ff6a7a','b8d8f0'
C.acts={}                      -- The actions at the finds of the map, by the field act of the find.
C.folk={}                      -- People with a talk of their own, by their name.
-- The names of the flags in the save. Each name is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='east_'..k t[k]=v return v end})
C.HOLD=.9                      -- After this time without a step, nobody hears the breath of the hero.
C.shade={x=0,y=0,r=.3,edge=.3,wide=0,hero=true}   -- The head of the shadow of the hero.
C.REACH=1.25                   -- The length of his shadow in tiles.

function C.data(X,kit)
  local supply=kit.supply
  if not X.items.red_beans then supply('red_beans','Red Beans','red_beans',9,.2,{text='Throw them. Some creatures fear them, and no scholar can say why.'}) end
  if not X.items.cucumber then supply('cucumber','Cucumber','cucumber',6,.3,{food=18,text='Cool and green. Use it near a stream, and somebody comes for it.'}) end
  X.items.red_beans.use=function(_,h) return C.beans(h) end
  X.items.cucumber.use=function(it,h) return C.cucumber(it,h) end
  local function more(shop,id) local l=X.shops[shop] and X.shops[shop].sell if not l then return end for _,k in ipairs(l) do if k==id then return end end l[#l+1]=id end
  more('goods','red_beans') more('goods','cucumber') more('inn','cucumber')
end

function C.game(G,kit)
  local World,X=require 'world',require 'data'
  C.G,C.World,C.X,C.kit,C.P=G,World,X,kit,World.places.east
  C.Sky=require 'sky'
  C.LAND=require('defs').LAND
  -- crowd.lua gives each creature one layout. Its table gets room for the fields of this pack too.
  local crowd=require 'crowd'
  crowd.fields[#crowd.fields+1]='east eastHop eastRest eastRestT eastCover eastBeanT eastKey eastLick eastWine eastTree eastGift eastSit eastGo'
  local LAND=C.LAND
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v==true and 1 or v or nil end
  -- Tell something one time only. Return true at that time.
  function C.once(k,text,c) if C.flag(k) then return false end C.set(k,true) if text then G.say(text,c or C.GOLD) end return true end
  function C.day() return floor(G.clock/G.DAY) end
  -- The number of this day for a flag. It starts at 1, because a flag with the value 0 does not come back from a save.
  function C.today() return C.day()+1 end
  -- The hour of the sun. The night begins at 20:30 and ends at 05:30 of this clock in each season.
  function C.hour() return C.Sky.solar(G.clock) end
  function C.far(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
  function C.near(x,y,r) local h=G.hero return (h.x-x)^2+(h.y-y)^2<r*r end

  -- Gifts -----------------------------------------------------------------------------
  function C.hand(it)
    local h=G.hero
    if G.add(it) then G.say('You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='east'}
  end
  function C.trove(x,y,name,items)
    local b={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name=name,items=items,t=900,age=0,lift=0,tall=-8,raised=true,prize='east'}
    G.bodies[#G.bodies+1]=b
    G.burst(x,y,b.z+8,16,255,220,120,2)
    return b
  end
  function C.say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
  -- The base game gives each blow at least one point. This makes a blow that does nothing quiet, and it leaves no wound.
  function C.stop(o) if o then o.quiet,o.soft,o.pure,o.poison,o.bleed,o.sunder,o.ignite=true,true,true,nil,nil,nil,nil end return 0 end
  -- The part of the look of a body that points at a place, from -1 behind it to 1 before it.
  function C.front(m,x,y) local dx,dy=x-m.x,y-m.y local l=sqrt(dx*dx+dy*dy) return l<.01 and 1 or (dx*m.fx+dy*m.fy)/l end
  -- Take a creature out of the realm without a body.
  function C.remove(m)
    if G.target==m then G.target=nil end
    G.stopDeed(m)
    for i=#G.mobs,1,-1 do if G.mobs[i]==m then G.drop(m) table.remove(G.mobs,i) return end end
  end
  -- Walk to a place. It returns the distance that is left.
  local spot={x=0,y=0,edge=.1}
  function C.walk(m,x,y,speed,dt)
    local dx,dy=x-m.x,y-m.y
    local d=sqrt(dx*dx+dy*dy)
    if d<.05 then return d end
    if m.r>=.5 and not World.way(m.x,m.y,x,y,m.r,m.boat,m.force) then
      spot.x,spot.y=x,y
      local a,b=kit.flowStep(m,spot)
      if a then dx,dy=a,b end
    end
    kit.walk(m,dx,dy,min(speed,sqrt(dx*dx+dy*dy)/dt),dt)
    return d
  end

  -- Hops ------------------------------------------------------------------------------
  -- Find the end of a hop to tx,ty. far is the longest way in tiles. The whole way and the end are free for the body, so a hop never
  -- ends in a wall or in water. With a wall ahead, the hop goes to its side. It returns nil when there is no way.
  -- ok(x,y) can refuse a place.
  function C.landing(m,tx,ty,far,ok)
    local a0,d=atan2(ty-m.y,tx-m.x),sqrt((tx-m.x)^2+(ty-m.y)^2)
    local l=min(far,d)
    if l<.25 then return end
    for k=0,8 do
      local a=a0+(k%2==0 and 1 or -1)*floor((k+1)/2)*.42
      for j=1,2 do
        local r=l*(j==1 and 1 or .55)
        local x,y=m.x+cos(a)*r,m.y+sin(a)*r
        if World.clear(x,y,m.r+.04,m.boat) and World.way(m.x,m.y,x,y,m.r,m.boat) and abs(World.z(x,y)-World.z(m.x,m.y))<34 and (not ok or ok(x,y)) then return x,y,r end
      end
    end
    -- No way on the ground. A longer hop goes over a stone, a bush or a step in the ground, but never over a wall or a tree.
    for k=0,6 do
      local a=a0+(k%2==0 and 1 or -1)*floor((k+1)/2)*.4
      local x,y=m.x+cos(a)*far,m.y+sin(a)*far
      if World.clear(x,y,m.r+.04,m.boat) and World.sight(m.x,m.y,x,y) and abs(World.z(x,y)-World.z(m.x,m.y))<60 and (not ok or ok(x,y)) then return x,y,far,true end
    end
  end
  -- Start a hop. crouch is the time in which the body bends low, and fly is the time in the air.
  function C.hop(m,tx,ty,far,crouch,fly,high,ok)
    if (m.root or 0)>0 or m.jump then return false end
    local x,y,_,over=C.landing(m,tx,ty,far,ok)
    if not x then return false end
    G.face(m,x,y)
    G.act(m,'leap',crouch+fly+.22,crouch+fly)
    -- The jump of the game bends the knees in its first 3 tenths, so this time counts for the crouch.
    local time=fly/.7
    m.eastHop={x=x,y=y,t=G.time+max(0,crouch-time*.3),time=time,high=over and high+12 or high,ok=ok,over=over}
    return true
  end
  -- Go on with a hop that bends its knees. Return true until the body is on the ground again.
  function C.hopping(m,dt)
    local q=m.eastHop
    if not q then return false end
    if q.air then
      if q.u then
        -- A push or a fear took him off his way. He lands where he is.
        if (m.x-q.px)^2+(m.y-q.py)^2>.02 then m.hop,m.eastHop=nil,nil m.x,m.y=G.place(m.x,m.y,m.r,m.boat) m.z=World.z(m.x,m.y) return false,true end
        -- The hop over a stone.
        q.u=min(1,q.u+(dt or 1/60)/(q.time*.7))
        local u=q.u
        m.x,m.y,m.z=q.x0+(q.x-q.x0)*u,q.y0+(q.y-q.y0)*u,q.z0+(World.z(q.x,q.y)-q.z0)*u
        q.px,q.py=m.x,m.y
        m.hop=sin(u*pi)*q.high
        if u<1 then return true end
        m.hop=nil
      elseif m.jump then return true end
      m.eastHop=nil
      return false,true
    end
    if G.time<q.t then return true end
    if q.over then q.air,q.u,q.x0,q.y0,q.z0,q.px,q.py=true,0,m.x,m.y,m.z,m.x,m.y return true end
    -- Something can stand on the way since the start of the crouch, such as a door that closed.
    if not World.way(m.x,m.y,q.x,q.y,m.r,m.boat) then
      local x,y=C.landing(m,q.x,q.y,sqrt((q.x-m.x)^2+(q.y-m.y)^2),q.ok)
      if not x then m.eastHop=nil return false end
      q.x,q.y=x,y
    end
    q.air=true
    m.jump={x0=m.x,y0=m.y,x1=q.x,y1=q.y,t=0,time=q.time,high=q.high}
    return true
  end

  -- The breath of the hero ------------------------------------------------------------------
  -- The time since his last step or blow. A jiangshi finds him by his breath, and a hero who stands still holds it.
  C.stillT=0
  G.on('update',function(dt)
    local h=G.hero
    if h.moving or h.swingT or h.casting or h.mount or (h.roll or 0)>0 or h.wings then C.stillT=0 else C.stillT=C.stillT+dt end
  end)
  function C.hushed() return C.stillT>=C.HOLD end

  -- The shadow of the hero --------------------------------------------------------------------
  -- It lies on the side away from the sun or the moon. In a cave it lies away from the creature m, because its eyes give the light.
  function C.shadow(m)
    local h,q=G.hero,C.shade
    local a
    if h.y>=LAND then a=m and atan2(h.y-m.y,h.x-m.x) or .6
    else local s=C.hour() local day=s>5.5 and s<20.5 local u=day and (s-5.5)/15 or ((s-20.5)%24)/9 a=pi*(.95-.9*u) end
    q.x,q.y=h.x+cos(a)*C.REACH,h.y+sin(a)*C.REACH
    return q
  end

  -- Red beans -----------------------------------------------------------------------------------
  -- The field beans of a creature is true when it runs from them. A function gives it an answer of its own.
  -- The other packs hear the moment beans.
  function C.beans(h)
    if (h.beanT or 0)>G.time then return false end
    local J=require 'more.east.jiangshi'
    local c=J.coffin(h)
    if c then return J.lay(c) end
    h.beanT=G.time+.8
    G.take('red_beans',1)
    G.act(h,'throw',.5)
    G.sound('elves_beans')
    local some
    for _=1,14 do local a=(rnd()-.5)*1.5 local r=1+rnd()*3.4 local c1,s=cos(a),sin(a) G.burst(h.x+(h.fx*c1-h.fy*s)*r,h.y+(h.fy*c1+h.fx*s)*r,h.z+14,1,214,40,44,.6,{up=16,life=.7}) end
    for _,m in ipairs(G.mobs) do
      local f=m.def.beans
      if f and not (m.dead or m.pet or m.npc or m.side=='ally') then
        local d=max(0,G.dist(m,h)-(m.wide or 0))
        if d<5 and (d<1.2 or C.front(h,m.x,m.y)>.45) and World.sight(h.x,h.y,m.x,m.y) then
          some=some or f
          if type(f)=='function' then f(m,h) else
            G.stopDeed(m) G.word(m,'Beans','ff8a7a')
            G.hurt(m,8,h,{pure=true,quiet=true})
            m.fear,m.target=(m.def.size or 2)>2 and 2.5 or 5,nil
          end
        end
      end
    end
    G.tell('beans',h)
    local f=h.flags
    if some and not f.elves_t_beans then f.elves_t_beans=true G.say(some==true and 'A daemon runs from red beans.' or 'Red beans! It does not like them at all.',C.GOLD)
    elseif not some and not f.elves_t_beans then G.say('The beans roll away. Nobody here fears them.','c8c0b0') end
    return true
  end
  -- A cucumber is food, but near a kappa it is a peace offer.
  function C.cucumber(it,h)
    local K=require 'more.east.kappa'
    if K.offer(h) then return true end
    if (h.foodT or 0)>G.time then G.sound('deny') G.say('You are full for now.',C.BAD) return false end
    h.foodT=G.time+3 h.fed=min(160,(h.fed or 0)+18) G.heal(6) h.stam=min(h.maxStam,h.stam+30)
    G.take('cucumber',1) G.sound('eat')
    return true
  end

  -- A save from another version, or a damaged one, can hold a wrong value.
  G.on('load',function(h)
    if type(h.flags)~='table' then h.flags={} end
    for k,v in pairs(h.flags) do
      if type(k)=='string' and k:sub(1,5)=='east_' then
        v=v==true and 1 or tonumber(v)
        h.flags[k]=v and v==v and v~=0 and v>-1e9 and v<1e9 and v or nil
      end
    end
  end)
end
function C.fresh() C.stillT=0 end

-- The finds of the map that have an action, and the row that the focus needs for each one.
function C.finds()
  local l={}
  for _,q in ipairs(C.P.finds) do
    local a=C.acts[q.act]
    if a then q.run,q.offer=a,{kind='east',label=a.label,run=a.use,find=q,x=q.x+.5,y=q.y+.5} l[#l+1]=q end
    C[q.key]=q
  end
  C.list=l
end
function C.deeds(M,kit)
  local G=C.G
  C.M,C.mkit=M,kit
  M.do_.east=function(f) f.run(f) G.focusT=0 end
  -- An action with the field soon comes before the blow at a foe in reach, such as the bow before a kappa that greets.
  local act=M.act
  function M.act(held)
    local f,h=G.focus,G.hero
    if not held and f and f.kind=='east' and f.soon and not (h.casting or h.gather or h.shade or h.fishing or h.boat) and f.soon(f) then
      if f.x then G.face(h,f.x,f.y) end
      M.do_.east(f)
      return
    end
    return act(held)
  end
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    local fn=m.npc and not m.pet and not h.shade and C.folk[m.npc.name]
    if fn then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
    return talk(f)
  end
  local list=C.list
  G.on('focus',function(h,offer)
    if h.shade then return end
    for i=1,#list do
      local q=list[i]
      local a=q.run
      local dx,dy=q.x+.5-h.x,q.y+.5-h.y
      local d=dx*dx+dy*dy
      if d<a.r*a.r and (not a.able or a.able(h,q)) then offer(max(.1,sqrt(d)-(a.wide or .3)),q.x+.5,q.y+.5,q.offer) end
    end
  end)
  local has={} for _,id in ipairs(M.quickList) do has[id]=true end
  for _,id in ipairs{'red_beans','cucumber','rooster_whistle'} do if not has[id] then M.quickList[#M.quickList+1]=id end end
end
return C
