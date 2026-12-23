-- The Wyrm Stair: what happens on its first four levels.
--   1  The door of ice melts when fire burns in both bowls. The roof behind it drops ice at marked places.
--   2  Orm goes through the tunnels, down into the well. The ground trembles before he comes, and stones fall after him.
--   3  White ice breaks below a body that stops on it. The bell on the isle calls Orm to the hole in the ice.
--   4  The bowls of the bone field, the captain and his book.
-- Everything that the hero opened stays open: hero.flags holds it. hero.flags.wyrms_fuel1 and wyrms_fuel2 are the logs in the two bowls.
local T={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
local MELT=3.4             -- The seconds that the door needs to melt.
local HOLD=1.15            -- The seconds that white ice holds a body that stands on it.
local HOLE=26              -- The seconds until the water is ice again.
T.HOLD,T.HOLE,T.MELT=HOLD,HOLE,MELT
function T.game(G,P,S,L)
  local World,X,D=require 'world',require 'data',require 'defs'
  local W=G.wyrm
  local q=World.places.wyrms
  if not q or not q.level then return end
  local F=D.f
  local cave=World.places.dungeons[q.cave]
  local GW=D.W
  local function flags() return G.hero.flags end
  local function here() local h=G.hero local d,l=World.level(h.x,h.y) return d==cave and l or nil end
  T.here=here
  local function local_(l,x,y) return q.level[l][1]+x,q.level[l][2]+y end
  T.at=local_
  local function thing(x,y) local t=World.thing[y*GW+x] return t>0 and D.things[t].name or nil end
  local function far(x,y) local h=G.hero return sqrt((h.x-x)^2+(h.y-y)^2) end
  local dust,flake={up=30,life=.9,fall=60},{up=10,life=1.2,fall=40}

  -- Falling stones and ice ------------------------------------------------------------------
  -- The mark shows where it lands. ice=true is a spike of ice.
  function T.fall(x,y,o)
    o=o or {}
    if not World.free(x,y) then return false end
    local time=o.time or 1.25
    G.mark('circle',x,y,{r=o.r or 1.15,time=time,dmg=o.dmg or 24,kind=o.ice and 'frost' or 'slam',hit=o.ice and {slow=1.6} or {push=.7},source=o.source,fn=function(m)
      G.burst(x,y,World.z(x,y)+4,9,o.ice and 200 or 150,o.ice and 236 or 146,o.ice and 255 or 150,1.7,dust)
      if o.ice then G.sound('stair_crack',m) end
    end})
    S.falls[#S.falls+1]={x=x,y=y,t=time,time=time,high=190,v=rnd(3),scale=(o.r or 1.15)>1.4 and 1.4 or 1}
    -- Dust falls before the stone does.
    G.burst(x,y,World.z(x,y)+70,3,170,176,190,.4,flake)
    return true
  end

  -- 1. The door of ice --------------------------------------------------------------------------
  local door=q.door
  local function bowls() local n=0 for i=1,2 do if thing(door.bowls[i][1],door.bowls[i][2])=='wyrm_bowl_lit' then n=n+1 end end return n end
  T.bowls=bowls
  local melt,told
  local function settle()
    local f=flags()
    local open=f.wyrms_door
    S.door=open and not melt and 0 or melt and max(0,1-melt/MELT) or 1
    for x=door.x,door.x+door.n-1 do
      local now=thing(x,door.y)
      if open and not melt then if now then World.set(x,door.y,0) end elseif now~='wyrm_block' then World.set(x,door.y,'wyrm_block') end
    end
    for i=1,2 do
      local b=door.bowls[i]
      local now=thing(b[1],b[2])
      if open then if now~='wyrm_bowl_lit' then World.set(b[1],b[2],'wyrm_bowl_lit') end
      elseif now~='wyrm_bowl_lit' then
        local want=f['wyrms_fuel'..i] and 'wyrm_bowl' or 'wyrm_bowl_dry'
        if now~=want then World.set(b[1],b[2],want) end
      end
    end
  end
  T.settle=settle
  function T.fuel(x,y)
    for i=1,2 do
      local b=door.bowls[i]
      if b[1]==x and b[2]==y then
        if G.count('log')<1 then return false,'The bowl is empty. It needs a log, and then a flame.' end
        G.take('log',1)
        flags()['wyrms_fuel'..i]=true
        World.set(x,y,'wyrm_bowl') G.sound('chop',{x=x+.5,y=y+.5}) G.focusT=0
        G.say('The log lies in the bowl. Now it needs a flame.','c8d0e0')
        return true
      end
    end
    return false,'This bowl takes no log.'
  end
  local function warrior()
    -- The man in the ice comes free. He carried good arms.
    local x,y=door.x+1.5,door.y+.6
    local items={G.prize(5,2),G.prize(4,1),G.item('gold',140),G.item('heal_potion',2)}
    G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),look=G.look('knight'),fx=.7,fy=.7,age=9,t=900,name='The man in the ice',items=items,tall=-8,lift=0,raised=true,prize='wyrms'}
  end
  local function open()
    melt=0
    flags().wyrms_door=true
    G.say('Fire burns on both sides. The door of ice cries.','ffda48') G.sound('stair_crack',{x=door.x+1,y=door.y})
  end
  local iceT=1
  -- The roofs that drop ice. Each one is a circle: the middle and the radius.
  local roofs={{1,14,13,7},{1,50,13,7}}
  local function level1(dt)
    settle()
    if melt then
      local before=melt
      melt=melt+dt
      for i=0,2 do if rnd()<dt*16 then G.burst(door.x+i+rnd(),door.y+rnd(),World.z(door.x+1.5,door.y+.5)+rnd()*34,1,186,226,255,.7,dust) end end
      if rnd()<dt*9 then G.burst(door.x+rnd()*3,door.y+.5,World.z(door.x+1.5,door.y+.5)+20,1,220,226,236,.5,{up=40,life=1.3,fall=-8,size=3}) end
      if floor(before)~=floor(melt) then G.sound('stair_crack',{x=door.x+1,y=door.y}) end
      if melt>=MELT then
        melt=nil
        settle() warrior()
        G.shake=min(1,G.shake+.35) G.sound('stair_shatter',{x=door.x+1,y=door.y})
        for i=0,20 do G.burst(door.x+rnd()*3,door.y+rnd(),World.z(door.x+1.5,door.y+.5)+rnd()*26,2,196,234,255,2,dust) end
        G.say('The door is open. A man falls out of the ice.','ffda48')
      end
    elseif not flags().wyrms_door then
      if bowls()==2 then open()
      elseif not told and far(door.x+1.5,door.y+1)<6 then told=true G.say('A door of ice, and two bowls of stone. Someone stands in the ice.','c8d0e0') end
    end
    -- Ice falls from the old roof. The hero who goes on is faster than the ice.
    iceT=iceT-dt
    if iceT<=0 then
      iceT=1.1+rnd()*.7
      local h=G.hero
      for _,r in ipairs(roofs) do
        local x,y=local_(r[1],r[2],r[3])
        local d=far(x,y)
        if d<r[4]+1.5 then
          if not flags().wyrms_roof then flags().wyrms_roof=true G.say('The old roof cracks. A mark shows where the ice lands.','ffda48') end
          T.fall(h.x+(rnd()-.5)*.6,h.y+(rnd()-.5)*.6,{ice=true,dmg=22,time=1.2})
          local a=rnd()*2*pi
          T.fall(h.x+cos(a)*(2.3+rnd()),h.y+sin(a)*(2.3+rnd()),{ice=true,dmg=22,time=1.35})
        end
      end
    end
  end

  X.creatures.orm_passing.update=function() return true end
  X.creatures.orm_passing.harm=function() return 0 end
  -- 2. The tunnels ------------------------------------------------------------------------------------
  -- The state of the pass: t counts down to the next one, and pass holds the wyrm that is on its way.
  local wait,pass=14,nil
  -- The bore is a list of points. Return the place after d tiles and the direction there.
  local function along(b,d)
    for i=1,#b-1 do
      local dx,dy=b[i+1][1]-b[i][1],b[i+1][2]-b[i][2]
      local l=sqrt(dx*dx+dy*dy)
      if d<=l then return b[i][1]+dx*d/l,b[i][2]+dy*d/l,dx/l,dy/l end
      d=d-l
    end
  end
  local paths={}
  for i,b in ipairs(q.bores) do
    -- A smooth line through the points, in tiles of the map.
    local p={}
    for k=1,#b-1 do
      local a,c,d,e=b[max(1,k-1)],b[k],b[k+1],b[min(#b,k+2)]
      for j=0,7 do
        local t=j/8
        local function m(n) return .5*(2*c[n]+(d[n]-a[n])*t+(2*a[n]-5*c[n]+4*d[n]-e[n])*t*t+(3*c[n]-a[n]-3*d[n]+e[n])*t*t*t) end
        local x,y=local_(2,m(1),m(2)) p[#p+1]={x,y}
      end
    end
    local x,y=local_(2,b[#b][1],b[#b][2]) p[#p+1]={x,y}
    paths[i]=p
  end
  T.paths=paths
  local function slain() return flags().wyrms_orm or not G.bossReady('orm') end
  -- Start a pass through the bore i. The head comes out of the ground at its far end.
  function T.pass(i)
    local p=paths[i]
    local x,y=p[5][1],p[5][2]
    local m=G.spawn('orm_passing',x,y,{noDrop=true})
    W.bury(m)
    pass={m=m,p=p,d=0,i=i,t=2.6}
    G.sound('stair_rumble',{x=x,y=y})
    if not flags().wyrms_pass then G.say('The ground trembles. Something large is on its way.','ffda48') end
    return pass
  end
  local function level2(dt)
    local h=G.hero
    if pass then
      local m=pass.m
      if m.dead or m.gone then pass=nil return end
      if pass.t>0 then
        -- The tremble before him: dust falls from the roof along the bore.
        pass.t=pass.t-dt
        G.shake=max(G.shake,.16+.1*(1-pass.t/2.6))
        if rnd()<dt*26 then local k=rnd(#pass.p) G.burst(pass.p[k][1]+rnd()*3-1.5,pass.p[k][2]+rnd()*3-1.5,World.z(pass.p[k][1],pass.p[k][2])+60,1,176,186,204,.3,flake) end
        if pass.t<=0 then W.burst(m,m.x,m.y,{time=.5,slide=2,dx=pass.p[7][1]-pass.p[5][1],dy=pass.p[7][2]-pass.p[5][2]}) end
      elseif pass.stage~='out' and not m.wyrm.mode then
        if pass.stage~='go' then
          pass.stage='go'
          -- He goes on from the closest place of the bore.
          local best=1e9 for d=0,40,.25 do local x,y=along(pass.p,d) if x then local s=(x-m.x)^2+(y-m.y)^2 if s<best then best,pass.d=s,d end end end
        end
        pass.d=pass.d+m.def.speed*dt
        local x,y,dx,dy=along(pass.p,pass.d)
        if x then m.x,m.y,m.fx,m.fy,m.moving,m.z=x,y,dx,dy,.12,World.z(x,y) G.shake=max(G.shake,.22*max(0,1-far(x,y)/14))
          if rnd()<dt*14 then G.burst(x,y,m.z+4,2,150,160,180,1.2,dust) end
        else pass.stage='out' W.dig(m,m.x+m.fx*2,m.y+m.fy*2,{speed=6}) end
      elseif pass.stage=='out' and m.under then
        G.drop(m)
        for i=#G.mobs,1,-1 do if G.mobs[i]==m then table.remove(G.mobs,i) end end
        pass=nil
        wait=55+rnd()*40
        if not flags().wyrms_pass then flags().wyrms_pass=true G.say('He did not look at you. He goes down, and so does the stair.','ffda48') end
        T.after=2.2
      end
      return
    end
    -- Stones come loose where he went.
    if T.after then
      T.after=T.after-dt
      if T.afterN==nil then T.afterN=0 end
      if T.after<2.2-T.afterN*.45 then
        T.afterN=T.afterN+1
        local a,l=rnd()*2*pi,T.afterN==1 and 0 or 1.6+rnd()*3.4
        T.fall(h.x+cos(a)*l,h.y+sin(a)*l,{dmg=26,r=1.25,time=1.3})
      end
      if T.after<=0 then T.after,T.afterN=nil,nil end
    end
    if slain() then return end
    wait=wait-dt
    if wait<=0 then
      -- He takes the bore that the hero sees best: its crossing with the ring lies 4 to 13 tiles away.
      local best,pick=1e9,nil
      for i,p in ipairs(paths) do
        for k=6,#p-6 do local d=far(p[k][1],p[k][2]) if d>3.4 and d<best then best,pick=d,i end end
      end
      if pick and best<11 then T.pass(pick) else wait=2 end
    end
  end

  -- 3. The black lake ------------------------------------------------------------------------------------
  local lake=q.lake
  local load,broken,pool={},{},{}
  local solid={x=0,y=0}
  local WHITE=F.whiteice
  function T.white(x,y) return World.floor[floor(y)*GW+floor(x)]==WHITE end
  local function melt3(i,x,y)
    if World.floor[i]~=WHITE then return false end
    -- The ice stays below another creature, so nobody stands in a wall of water.
    for k=1,#G.mobs do local m=G.mobs[k] if not (m.boat or m.wyrm or m.dead) and max(x-m.x,m.x-x-1,y-m.y,m.y-y-1)<m.r+.05 then return false end end
    broken[#broken+1]={i=i,x=x,y=y,t=HOLE+rnd()*4}
    World.floor[i]=0 World.refresh(x,y)
    load[i]=nil
    G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+3,6,214,238,250,1.8,dust)
    return true
  end
  -- Open a hole in the white ice.
  function T.hole(x,y,r)
    local n=0
    for b=floor(y-r),floor(y+r) do for a=floor(x-r),floor(x+r) do
      if (a+.5-x)^2+(b+.5-y)^2<=r*r and melt3(b*GW+a,a,b) then n=n+1 end
    end end
    if n>0 then G.sound('stair_shatter',{x=x,y=y}) G.sound('splash',{x=x,y=y}) end
    return n
  end
  local function heal(all)
    for k=#broken,1,-1 do
      local b=broken[k]
      if all or b.t<=0 and far(b.x+.5,b.y+.5)>1.6 then World.floor[b.i]=WHITE World.refresh(b.x,b.y) table.remove(broken,k) end
    end
  end
  T.heal=heal
  -- A firm place has no white ice below any part of the hero, so it stays free when the ice beside it breaks.
  local function firm(x,y)
    return World.floor[floor(y)*GW+floor(x)]~=0 and World.clear(x,y,.3) and not (T.white(x-.3,y-.3) or T.white(x+.3,y-.3) or T.white(x-.3,y+.3) or T.white(x+.3,y+.3))
  end
  -- Keep the closest firm place to x,y. A saved game can start on white ice.
  local function stand(x,y)
    solid.x,solid.y=x,y
    if firm(x,y) then return end
    for r=.5,16,.5 do for a=0,31 do
      local u,v=x+cos(a*pi/16)*r,y+sin(a*pi/16)*r
      if firm(u,v) and World.together(x,y,u,v) then solid.x,solid.y=u,v return end
    end end
  end
  -- The ice breaks below the hero. He climbs out on the last firm place.
  local function plunge(h)
    T.hole(h.x,h.y,1.3)
    G.sound('splash',h)
    if G.hurt(h,h.max*.14,nil,{pure=true,cold=0})>0 then h.slow=max(h.slow or 0,3.2) end
    if h.hp<=0 then return end
    if h.mount then G.getOff('thrown') end
    h.x,h.y=solid.x,solid.y
    if not World.clear(h.x,h.y,.26) then stand(h.x,h.y) h.x,h.y=solid.x,solid.y end
    h.z=World.z(h.x,h.y) h.rollX,h.shove=nil,nil
    G.burst(h.x,h.y,h.z+10,16,170,214,240,1.4,dust)
    G.say('The water is so cold that it burns.','ff6a7a')
  end
  local bellT
  local ringOffer={kind='wyrm_ring',label='Ring the bell',name='The Bell on the Isle'}
  local shade={p={},n=0,a=0}
  function T.ring()
    if bellT then return end
    S.ring=4.2 G.sound('stair_bell',q.bell)
    bellT={t=0,a=(rnd(2)-1)*pi/2-2*pi*1.08}
    if slain() then bellT.none=true end
  end
  local function level3(dt)
    local h=G.hero
    -- White ice below the feet of the hero.
    local i=floor(h.y)*GW+floor(h.x)
    local down=not (h.shade or h.fling) and (h.air or 0)<=0
    local white=down and World.floor[i]==WHITE
    -- Orm can break the ice below the hero.
    if down and World.floor[i]==0 then for k=1,#broken do if broken[k].i==i then plunge(h) return end end end
    if down and not white and firm(h.x,h.y) then solid.x,solid.y=h.x,h.y end
    if white then
      if not flags().wyrms_ice3 then flags().wyrms_ice3=true G.say('The white ice cracks. Do not stop on it. Dark ice is old, and it holds.','ffda48') end
      local was=load[i] or 0
      local now=was+dt*(h.mount and 1.5 or 1)
      load[i]=now
      if was<HOLD*.38 and now>=HOLD*.38 or was<HOLD*.72 and now>=HOLD*.72 then G.sound('stair_crack',h) G.burst(h.x,h.y,h.z+2,4,226,246,255,1,dust) end
      if now>=HOLD then plunge(h) end
    end
    local l,n=S.cracks,0
    for k,v in pairs(load) do
      if k~=i then v=v-dt*.12 if v<=0 then load[k]=nil else load[k]=v end end
      if load[k] and v>HOLD*.2 then
        n=n+1
        local c=pool[n] or {}
        pool[n],l[n]=c,c
        c.x,c.y,c.n=k%GW,floor(k/GW),v>HOLD*.68 and 2 or 1
      end
    end
    for k=#l,n+1,-1 do l[k]=nil end
    for k=1,#broken do broken[k].t=broken[k].t-dt end
    heal()
    -- The bell. A long shadow comes through the dark water, goes around the isle and breaks the ice.
    local b=bellT
    if not b then S.shade=nil return end
    b.t=b.t+dt
    if b.none then if b.t>4 then bellT=nil G.say('The bell fades. Nothing comes.','c8d0e0') end return end
    if b.t<2.4 then return end
    if not b.m then
      local u=min(1,(b.t-2.4)/6.6)
      S.shade=shade
      shade.a=min(1,(b.t-2.4)*.8)
      -- He swims once around the isle, closer and closer.
      local n=26
      shade.n=n
      for k=0,n-1 do
        local v=u-k*.0125
        local a=b.a+v*2*pi*1.08
        local r=11.2-3.8*min(1,max(0,v)*1.8)+.4*sin(v*40)
        shade.p[k*2+1],shade.p[k*2+2]=lake.x+cos(a)*r*1.06,lake.y+sin(a)*r*.95
      end
      if rnd()<dt*5 then G.sound('stair_rumble',{x=shade.p[1],y=shade.p[2]}) G.shake=max(G.shake,.12) end
      if u>=1 then
        local x,y=shade.p[1],shade.p[2]
        T.hole(x,y,2.4)
        local m=G.spawn('orm_passing',x,y)
        W.bury(m)
        m.boat=true
        b.m,b.x,b.y,b.t2=m,x,y,0
        W.burst(m,x,y,{time=.35,slide=.8,dx=h.x-x,dy=h.y-y,fn=function() T.hole(x,y,3) end})
        S.shade=nil
      end
      return
    end
    local m=b.m
    if m.dead or m.gone then bellT=nil return end
    if m.wyrm.mode=='dig' and not b.up then return end
    if not b.up then b.up=true G.face(m,h.x,h.y) end
    b.t2=b.t2+dt
    if b.t2<6 then
      -- He leans over the isle, looks at the hero and roars.
      G.face(m,h.x,h.y)
      if b.t2>1.8 and not b.roar then b.roar=true G.act(m,'roar',1.4,.5) G.shake=min(1,G.shake+.5) end
      if b.t2>1.1 and not b.gave then
        b.gave=true
        -- Loose scales fly from his neck onto the isle.
        if not flags().wyrms_bell then
          flags().wyrms_bell=true
          local x,y=lake.x+.5,lake.y+1.6
          G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),icon=X.items.wyrm_scale.icon,t=900,age=0,name='Loose scales',items={G.item('wyrm_scale',4)},tall=-10,lift=0,small=true,raised=true,prize='wyrms'}
          G.burst(x,y,World.z(x,y)+20,14,120,230,210,1.6,dust)
          G.say('Orm the Elder looks at you. Scales fall from his neck.','ffda48')
        else G.say('Orm the Elder looks at you. He knows your steps now.','c8d0e0') end
      end
    elseif not b.down then b.down=true m.hold=nil W.free(m) W.dig(m,b.x,b.y,{speed=5}) G.sound('splash',m)
    elseif m.under or b.t2>12 then
      G.drop(m) for k=#G.mobs,1,-1 do if G.mobs[k]==m then table.remove(G.mobs,k) end end
      bellT=nil
    end
  end

  -- What the hero finds -----------------------------------------------------------------------------------------
  local pages={'We left Gullhaven with 31 men and a full hold. A fog took us on the ninth day.','The fog did not end. Then the sea did. We lie on dry ground, below a roof of stone, and we hear water above us.',
    'The bones here are of giants. Orm carried them down, and he carried us. He builds a nest, and he likes tall things.','Six men went to look for a stair. The bell rang. No man came back.',
    'I write this for the next one. He closes a ring, and one link of the ring is old and red. Strike it. I was too slow.'}
  local finds={}
  finds.wyrm_sledge={flag='wyrms_logs',text='Two logs are still dry. A blanket and a bag lie below them.',empty='Only wet wood is left.',give=function() return {G.item('log',3),G.item('torch',2),G.item('bandage',4),G.item('roast',2)} end}
  finds.wyrm_slough={flag='wyrms_skin',text='A wyrm left its old skin here. The best scales are still on it.',empty='The skin is as thin as paper now.',give=function() return {G.item('wyrm_scale',3)} end}
  finds.wyrm_captain={flag='wyrms_ship',text=nil,empty=nil,give=function() return {G.item('gold',260),G.prize(5,2),G.item('sapphire',2)} end}
  function T.find(name,x,y)
    local f=finds[name]
    local h=G.hero
    local fl=flags()
    local function take()
      if fl[f.flag] then return end
      fl[f.flag]=true
      local l=f.give()
      local list={} for _,it in ipairs(l) do if X.items[it.id] then list[#list+1]=it end end
      local a,b=h.x+h.fx*-.1,h.y+h.fy*-.1
      G.bodies[#G.bodies+1]={body=true,x=a,y=b,z=World.z(a,b),thing='chest_open',name=name=='wyrm_captain' and 'The chest of the captain' or 'What is left',items=list,t=900,lift=0,tall=-8,raised=true,prize='wyrms'}
      G.sound('chest') G.focusT=0
    end
    if name=='wyrm_captain' then G.open('say',{who='The last captain',text=pages,done=take}) return true end
    if fl[f.flag] then G.say(f.empty,'c8d0e0') return true end
    G.say(f.text,'ffda48') take()
    return true
  end

  -- Moments ----------------------------------------------------------------------------------------------------------
  local was
  local function reset()
    heal(true)
    for k in pairs(load) do load[k]=nil end
    for _,l in ipairs{S.falls,S.cracks} do for k=#l,1,-1 do l[k]=nil end end
    melt,pass,bellT,S.shade,T.after,T.afterN,wait,was,told=nil,nil,nil,nil,nil,nil,14,nil,nil
    S.ring,S.door=0,1
    for i=1,2 do local b=door.bowls[i] World.set(b[1],b[2],'wyrm_bowl_dry') end
  end
  T.reset=reset
  G.on('new',reset) G.on('load',reset)
  local soundT=6
  G.on('update',function(dt)
    local falls=S.falls
    for k=#falls,1,-1 do local f=falls[k] f.t=f.t-dt if f.t<=0 then table.remove(falls,k) end end
    if S.ring>0 then S.ring=max(0,S.ring-dt) end
    local l=here()
    if l~=was then
      -- The hero came or left. What he disturbed is quiet again.
      if was then heal(true) for k in pairs(load) do load[k]=nil end S.shade,pass,T.after,T.afterN=nil,nil,nil,nil bellT=nil S.ring=0 for k=#S.cracks,1,-1 do S.cracks[k]=nil end end
      if l==2 then wait=min(wait,9+rnd()*4) end
      if l==3 then stand(G.hero.x,G.hero.y) end
      was=l
      if l==1 then settle() end
    end
    if not l or G.hero.hp<=0 then return end
    if l==1 then level1(dt) elseif l==2 then level2(dt) elseif l==3 then level3(dt) end
    -- The deeper the hero is, the more he hears of Orm.
    soundT=soundT-dt
    if soundT<=0 then soundT=18+rnd()*22 if l<5 and l>1 and not pass and not slain() then G.sound('stair_rumble',{x=G.hero.x+rnd(-9,9),y=G.hero.y+rnd(-9,9)}) G.shake=max(G.shake,.06) end end
  end)
  G.on('focus',function(h,offer)
    if h.shade or h.y<D.LAND or not q.bell then return end
    local d=far(q.bell.x,q.bell.y)
    if d<2.5 and not bellT and here()==3 then ringOffer.x,ringOffer.y=q.bell.x,q.bell.y offer(d-.8,q.bell.x,q.bell.y,ringOffer) end
  end)
end
return T
