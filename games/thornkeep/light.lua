-- The rule of light: how bright a place is, the torch in the hand, and lamps that go out and burn again.
-- The rule uses the numbers of the light map, so a creature stands in the light when the player sees it there.
--   G.lightAt(x,y,calm) The light of a place from 0 to 1. G.LIT and more is light, and G.STRONG is strong light.
--                       It adds the sky, the lamps and the fires of the map, burning ground, creatures that shine, the Lantern spell and
--                       what the hero holds. The small glow around the hero does not count, and a night potion gives no light.
--                       calm=true leaves out the creatures and the burning ground, because their light frightens nobody.
--   G.lampOf(m)         The lamp of a creature, or nil. m.shine replaces it, and m.shine=false takes it away.
--   G.torch()           What gives light in the shield hand, or nil. Each shield with the field light={r,g,b,radius} can do that.
--   G.flame()           True when the hero holds something that burns.
--   G.snuff(x,y,r,t)    Put out the lamps and the fires within r tiles for t seconds. Return their number.
--   G.douse()           Put out the torch in the hand. Return true when it did burn.
--   G.kindle(x,y,t)     Light the cold thing on this tile. What was cold from the start burns for t seconds, or 900.
--   G.spark(x,y,z,e,time,c,fn)   A small light flies from a place to the body e, and fn(e) runs when it arrives.
-- The moments kindle(x,y) and snuff(n,x,y,r) tell it to the packs. hero.gloom is the time in seconds in which the light of the hero is weak.
-- A thing that can go out has the name of its cold form in the field out, and the cold form has the field lit. coals=true: it still glows inside.
local D,X,World,Sky,Marks=require 'defs',require 'data',require 'world',require 'sky',require 'marks'
local L={}
local floor,min,max,sqrt,ceil=math.floor,math.min,math.max,math.sqrt,math.ceil
local rnd=math.random
local W,H,LAND=D.W,D.H,D.LAND
local P=World.places
local K=D.things
L.BURN=240                 -- The seconds of one torch.
local LIT,STRONG=.5,.85

function L.game(G,kit)
  L.G=G
  G.LIT,G.STRONG=LIT,STRONG
  -- The light of a place ----------------------------------------------------
  -- One lamp of the light map. Its circle is flat, because the camera looks down at the land.
  local function shine(x,y,z,lx,ly,lz,l,k)
    local a,b=(x-lx-y+ly)*16,(x-lx+y-ly)*8-z+lz
    local r=l[4]*k
    local d=(a*a+b*b*1.929)/(r*r)
    if d>=1 then return 0 end
    local v=1-sqrt(d)
    return v*v*(3-2*v)*(l[1]+l[2]+l[3])*.00124
  end
  local out={1,1,1}
  local sky,skyAt=0,-1
  local function ambient(x,y)
    if y>=LAND then
      local d,l=World.level(x,y)
      d=d or P.dungeons[1]
      local q=l and d.levels[l].dark or d.dark
      return (q[1]+q[2]+q[3])/3+.093
    end
    if G.clock~=skyAt then skyAt=G.clock Sky.light(G.clock,G.weather,out) sky=(out[1]+out[2]+out[3])/3 end
    return sky
  end
  -- The creatures that shine. The list follows each frame.
  local bright,brights={},0
  local fireglow={255,120,50,60}
  local lights=X.lights
  function G.lampOf(m)
    if m.shine~=nil then return m.shine end
    local c=m.def
    return c.light or m.look and m.look.light or c.fire and (c.size or 2)>3 and fireglow or nil
  end
  local hot={fire=true,holy=true,storm=true}
  local function burning(l,x,y)
    local sum=0
    for i=1,#l do
      local q=l[i]
      if hot[q.kind] and q.age<.8 and not q.out then
        local d=Marks.edge(q,x,y)
        if d<1 then sum=max(sum,(d<0 and 1 or 1-d)*(q.age<0 and .2+.35*(1-max(0,q.t)/q.time) or .5*(1-q.age/.8))) end
      end
    end
    return sum
  end
  function G.lightAt(x,y,calm)
    if G.flash>0 and y<LAND then return 1 end
    local sum=ambient(x,y)
    local z=World.z(x,y)
    local home=World.build[World.at(x,y)]
    local x0,y0,x1,y1=World.bounds(x,y)
    -- The widest lamp reaches 9 tiles.
    for j=floor(max(y0,y-9)/16),floor(min(y1,y+9)/16) do for i=floor(max(x0,x-9)/16),floor(min(x1,x+9)/16) do
      local c=World.lights[j*64+i]
      if c then for k=1,#c do
        local q=c[k]
        local at=floor(q.y)*W+floor(q.x)
        local b=World.build[at]
        if b==0 or b==home or K[q.id].win then sum=sum+shine(x,y,z,q.x,q.y,World.height[at]*D.HEIGHT,q.l,1) end
      end end
    end end
    local h=G.hero
    if not h.shade and World.together(x,y,h.x,h.y) then
      local weak=(h.gloom or 0)>0 and .5 or 1
      if (h.lamp or 0)>0 then sum=sum+shine(x,y,z,h.x,h.y,h.z,lights.lantern,weak) end
      local it=G.torch()
      if it then sum=sum+shine(x,y,z,h.x,h.y,h.z,X.items[it.id].light,weak) end
      local blade=G.blade()
      if blade then sum=sum+shine(x,y,z,h.x+h.fx*.7,h.y+h.fy*.7,h.z,blade,1) end
    end
    if not calm then
      for i=1,brights do local m=bright[i] sum=sum+shine(x,y,z,m.x,m.y,m.z,G.lampOf(m),1) end
      sum=sum+burning(G.zones,x,y)+burning(G.traces,x,y)
    end
    return max(0,min(1,(sum-.34)*2))
  end
  -- Tell whether the air is cold: snow falls, the ground of the place is snow or ice, or the land is Frostmark. It is colder below the ice too.
  local cold={}
  for _,name in ipairs{'snow','ice'} do if D.t[name] then cold[D.t[name]]=true end end
  local icy={}
  for _,name in ipairs{'frost','whiteice','blackice','tunnelfloor','bonefloor'} do if D.f[name] then icy[D.f[name]]=true end end
  local frost for i,r in ipairs(World.places.regions) do if r.name=='Frostmark' then frost=i end end
  function G.cold(x,y)
    local i=World.at(x,y)
    if y<LAND and G.weather.show=='snow' then return true end
    if cold[World.terrain[i]] or icy[World.floor[i]] then return true end
    if y>=LAND then return false end
    -- The land of snow is cold also on its roads, its rocks and its piers.
    return World.region[i]==frost
  end
  -- What the hero holds.
  function G.torch()
    local it=G.hero.gear.shield
    if it and not it.out and X.items[it.id].light then return it end
  end
  -- The light of a burning or a cold weapon.
  function G.blade()
    local h=G.hero
    local it=h.gear.weapon
    if not it or h.boat then return end
    local a,b,c=X.items[it.id],it.mat and X.metal[it.mat],it.marks
    if a.light then return a.light end
    if a.fire or b and b.fire or c and c.fire then return lights.flame elseif a.cold or b and b.cold or c and c.cold then return lights.mist end
  end
  function G.flame()
    local it,blade=G.torch(),G.blade()
    return it and X.items[it.id].burns and true or blade and blade.fire and true or false
  end

  -- Lamps go out and burn again ------------------------------------------------
  local smoke,puff={up=34,life=1.1,fall=-6,size=3},{up=70,life=.6}
  function G.snuff(x,y,r,t)
    local n=0
    local home=World.build[World.at(x,y)]
    local x0,y0,x1,y1=World.bounds(x,y)
    for j=max(y0+1,floor(y-r)),min(y1-1,floor(y+r)) do for i=max(x0+1,floor(x-r)),min(x1-1,floor(x+r)) do
      local k=j*W+i
      local th=World.thing[k]
      local cold=th>0 and K[th].out
      if cold and (i+.5-x)^2+(j+.5-y)^2<=r*r and (World.build[k]==0 or World.build[k]==home) then
        n=n+1
        World.swap(i,j,cold,t or 240)
        G.burst(i+.5,j+.5,World.z(i+.5,j+.5)+(K[th].name=='lamp' and 30 or 18),9,120,112,130,.7,smoke)
      end
    end end
    if n>0 then G.sound('flame_snuff',{x=x,y=y}) G.focusT=0 end
    G.tell('snuff',n,x,y,r)
    return n
  end
  function G.kindle(x,y,t)
    local k=y*W+x
    local th=World.thing[k]
    local lit=th>0 and K[th].lit
    if not lit then return false end
    local q=World.timed[k]
    -- A lamp of the town burns on. What was cold from the start goes out again.
    if q and q.old==K[lit].id then World.set(x,y,lit) else World.swap(x,y,lit,t or 900) end
    local z=World.z(x+.5,y+.5)+(lit=='lamp' and 32 or lit=='brazier' and 18 or 6)
    G.burst(x+.5,y+.5,z,16,255,196,90,1.3,puff) G.sound('flame_kindle',{x=x+.5,y=y+.5})
    G.focusT=0
    G.tell('kindle',x,y)
    return true
  end
  -- A blow of fire lights what is cold in its mark, also when a foe made it.
  G.on('blow',function(q)
    if q.kind~='fire' or q.shape==false then return end
    for i=0,q.count-1 do
      local k=q.tiles[i]
      local th=World.thing[k]
      if th>0 and K[th].lit then
        local x,y=k%W,floor(k/W)
        if Marks.inside(q,x+.5,y+.5,.3) then G.kindle(x,y) end
      end
    end
  end)
  -- Emberfall lights what is cold around its hit.
  G.on('shot',function(s)
    if not (s.burst and s.sprite=='bolt_fire') then return end
    local x0,y0=floor(s.x),floor(s.y)
    for y=y0-2,y0+2 do for x=x0-2,x0+2 do
      if (x+.5-s.x)^2+(y+.5-s.y)^2<=s.burst*s.burst and x>0 and y>0 and x<W and y<H then
        local th=World.thing[y*W+x]
        if th>0 and K[th].lit then G.kindle(x,y) end
      end
    end end
  end)

  -- The torch -----------------------------------------------------------------
  function G.douse()
    local it=G.torch()
    if not it or not X.items[it.id].burns then return false end
    local h=G.hero
    it.out,h.dirty=true,true
    G.burst(h.x+h.fx*.3,h.y+h.fy*.3,h.z+24,10,120,112,130,.7,smoke) G.sound('flame_snuff')
    return true
  end
  -- The light of the hero. main.lua asks for it in each frame. In the gloom of a seer, it has half its size.
  local weak={}
  function G.glow(h,own)
    if (h.gloom or 0)<=0 then return own end
    local q=weak[own]
    if not q then q={0,0,0,0} weak[own]=q end
    -- The light comes back in the last second.
    local k=1-.5*min(1,h.gloom)
    q[1],q[2],q[3],q[4]=own[1]*k,own[2]*k,own[3]*k,own[4]*k
    return q
  end
  -- Small lights that fly to a body ---------------------------------------------
  G.sparks={}
  function G.spark(x,y,z,e,time,c,fn)
    if #G.sparks>=36 then if fn then fn(e) end return end
    G.sparks[#G.sparks+1]={x0=x,y0=y,z0=z,x=x,y=y,z=z,e=e,t=0,time=time,c=c,fn=fn,side=(rnd()-.5)*1.6,high=14+rnd()*26}
  end
  G.on('reset',function() G.sparks={} end)
  local function flySparks(dt)
    local l=G.sparks
    for i=#l,1,-1 do
      local q=l[i]
      q.t=q.t+dt
      local u=min(1,q.t/q.time)
      local e=q.e
      -- It starts slowly, takes a bow and falls into the body.
      local k=u*u*(3-2*u)
      local dx,dy=e.x-q.x0,e.y-q.y0
      local w=u*(1-u)*4
      q.x,q.y=q.x0+dx*k-dy*q.side*w*.25,q.y0+dy*k+dx*q.side*w*.25
      q.z=q.z0+((e.z or 0)+(e.lift or 0)+(e.heart or 26)-q.z0)*k+q.high*w
      if u>=1 then table.remove(l,i) if q.fn then q.fn(e) end end
    end
  end
  G.on('update',function()
    brights=0
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if not m.dead and G.lampOf(m) then brights=brights+1 bright[brights]=m end
    end
    for i=#bright,brights+1,-1 do bright[i]=nil end
  end,.1)
  local ember={up=26,life=.55,fall=-14}
  G.on('update',function(dt)
    flySparks(dt)
    local h=G.hero
    if (h.gloom or 0)>0 then h.gloom=h.gloom-dt end
    local it=h.gear.shield
    local d=it and X.items[it.id]
    if not d or not d.burns or h.shade then return end
    if it.out then return end
    local left=it.burn or L.BURN
    it.burn=left-dt
    if left>30 and it.burn<=30 then G.say('Your torch burns low.','ffb46a') end
    if rnd()<dt*5 then G.burst(h.x+h.fy*.2,h.y-h.fx*.2,h.z+(h.lift or 0)+30,1,255,170+rnd(60),70,.25,ember) end
    if it.burn<=0 and L.burnt then L.burnt(h,it) end
  end)
  -- A save from another version, or a damaged one, can hold a torch with wrong numbers.
  G.on('load',function(h)
    local function mend(it)
      if it.burn~=nil then
        local n=tonumber(it.burn)
        it.burn=X.items[it.id].burns and n and n==n and n<L.BURN and max(1,n) or nil
      end
      if it.out~=nil and not X.items[it.id].burns then it.out=nil end
      if it.aside~=nil then it.aside=it.aside and true or nil end
    end
    -- Each flag of this pack is a number, but a hint and the news from the stair are true.
    for k,v in pairs(h.flags or {}) do
      if type(k)=='string' and k:sub(1,6)=='gloam_' and k:sub(1,11)~='gloam_hint_' and k~='gloam_told' then v=tonumber(v) h.flags[k]=v==v and v or nil end
    end
    for _,it in ipairs(h.pack) do mend(it) end
    for _,it in ipairs(h.bank) do mend(it) end
    for _,it in pairs(h.gear) do mend(it) end
  end)
end

-- What the hero does with a torch and with cold lamps -----------------------------
function L.deeds(M,kit)
  local G=L.G
  local hero,deny,work=kit.hero,kit.deny,kit.work
  kit.labels.kindle='Light'
  M.quickList[#M.quickList+1]='torch'
  local function burns(it) return it and X.items[it.id].burns end
  -- The torch takes the place of a shield or of a two-handed weapon. aside marks what comes back into the hand after it.
  local equip=M.equip
  function M.equip(it)
    local h=hero()
    local d=X.items[it.id]
    if d.slot~='shield' and d.slot~='weapon' then return equip(it) end
    -- The hand takes one torch of a stack.
    if d.burns and it.n>1 then it.n=it.n-1 it=G.item(it.id,1) end
    local s,w=h.gear.shield,h.gear.weapon
    equip(it)
    if burns(h.gear.shield) and d.slot=='shield' then
      if s and not burns(s) then s.aside=true end
      if w and h.gear.weapon~=w then w.aside=true end
      it=h.gear.shield
      it.burn,it.out=it.burn or L.BURN,(h.gloom or 0)>0 and true or nil
      if it.out then G.say('The dark eats the spark.','c89aff') else G.sound('flame_kindle') end
    elseif d.slot=='shield' or d.hands==2 then for _,q in ipairs(h.pack) do q.aside=nil end end
  end
  -- Give the shield or the weapon back that the torch replaced.
  local function restore(h)
    for i=1,#h.pack do
      local it=h.pack[i]
      if it and it.aside then
        it.aside=nil
        local d=X.items[it.id]
        if d.slot=='shield' and not h.gear.shield or d.slot=='weapon' and d.hands==2 then equip(it) return end
      end
    end
  end
  -- The next torch: one that did burn before, then a new one.
  local function nextTorch(h)
    local best
    for _,it in ipairs(h.pack) do if burns(it) and (not best or (it.burn or 1e9)<(best.burn or 1e9)) then best=it end end
    return best
  end
  function L.burnt(h,it)
    h.gear.shield=nil
    local q=nextTorch(h)
    if q then
      -- The shield stays in the pack until the last torch is gone.
      local kept
      for _,p in ipairs(h.pack) do if p.aside then kept=p end end
      M.equip(q)
      if kept then kept.aside=true end
      G.say('You light another torch.','ffb46a')
    else
      G.say('Your torch burns out.','ffb46a') G.sound('flame_snuff') restore(h) G.recalc()
    end
  end
  -- Put the torch away. The flame goes out, and the rest of the torch stays.
  function L.stow(h)
    local it=h.gear.shield
    h.gear.shield,it.out=nil,nil
    if (it.burn or L.BURN)>=L.BURN-1 then it.burn=nil end
    -- The shield leaves the pack first, so a full pack has room for the torch.
    restore(h)
    G.add(it,nil,G.SLOTS+1)
    G.sound('equip') G.recalc()
  end
  -- A torch that the hero takes off in the menu also gives the hand back.
  local unequip=M.unequip
  function M.unequip(slot)
    local h=hero()
    if slot=='shield' and burns(h.gear.shield) then return L.stow(h) end
    return unequip(slot)
  end
  -- Strike sparks until the torch burns again. In the gloom of a seer no spark lives.
  function L.strike(h)
    if (h.gloom or 0)>0 then G.say('The dark eats the spark.','c89aff') G.sound('deny') return end
    local n=0
    work(.34,function()
      n=n+1
      local it=h.gear.shield
      if not burns(it) or not it.out then return false end
      G.burst(h.x+h.fx*.4,h.y+h.fy*.4,h.z+22,7,255,226,150,1.6) G.sound('flame_flint')
      if n<3 then return true end
      it.out,h.dirty=nil,true G.sound('flame_kindle')
      return false
    end,{still=true})
  end
  local quick=M.quick
  function M.quick()
    local h=hero()
    if h.shade or h.quick~='torch' then return quick() end
    local it=h.gear.shield
    if burns(it) then if it.out then L.strike(h) else L.stow(h) end return end
    it=nextTorch(h)
    if it then M.equip(it) else quick() end
  end
  function M.do_.kindle(f)
    local h=hero()
    local x,y=f.tx,f.ty
    -- The Book of Deeds counts the lamps that the hero lights.
    local function light() if G.kindle(x,y) then h.flags.gloam_lit=(h.flags.gloam_lit or 0)+1 end end
    if G.flame() then
      work(.45,function() light() return false end,{still=true})
    elseif f.thing.coals then
      -- Without a flame, the hero blows on the coals.
      local n=0
      work(.5,function()
        n=n+1
        G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+16,6+n*3,255,120+n*30,60,.9) G.sound('flame_coals')
        if n<3 then return true end
        light()
        return false
      end,{still=true})
    else return deny('This needs a flame. The general store sells torches.') end
  end
  -- A torch that is out takes the fire of a lamp or a brazier.
  local function fire(t) return t.out~=nil or t.light and t.light.fire end
  G.on('focus',function(h,offer)
    local it=h.gear.shield
    if h.shade or not burns(it) or not it.out or (h.gloom or 0)>0 then return end
    local x,y=World.near(h.x,h.y,1.8,fire)
    if x then offer(sqrt((x+.5-h.x)^2+(y+.5-h.y)^2)-.6,x+.5,y+.5,{kind='ignite',label='Light the torch',x=x+.5,y=y+.5}) end
  end)
  function M.do_.ignite()
    local h=hero()
    work(.3,function() local it=h.gear.shield if burns(it) then it.out,h.dirty=nil,true G.sound('flame_kindle') end return false end,{still=true})
  end
end

-- What the player sees -------------------------------------------------------------
-- The lamp of a torch stands at its flame.
local white={255,255,240}
function L.scene(scene,draw)
  local G=L.G
  local h=G.hero
  local ids=require('render').sprites
  for i=1,#G.sparks do
    local q=G.sparks[i]
    if draw.visible(q) then
      local c=q.c
      for k=0,1 do
        local e=draw.temp()
        e.x,e.y,e.z,e.lift,e.sprite,e.tint,e.alpha,e.scale=q.x,q.y,q.z,0,ids.halo,k==1 and white or c,k==0 and 200 or 235,k==0 and .5 or .16
        e.depth2=q.x+q.y+1+k*.01
        draw.push(e)
      end
      if c.lamp then draw.lamp(q.x,q.y,q.z-10,c.lamp) end
    end
  end
  if h.shade then return end
  local it=G.torch()
  if not it then return end
  local l=X.items[it.id].light
  if (h.gloom or 0)>0 then l=G.glow(h,l) end
  draw.lamp(h.x+h.fx*.2+h.fy*.3,h.y+h.fy*.2-h.fx*.3,h.z+(h.lift or 0)+18,l)
end
return L
