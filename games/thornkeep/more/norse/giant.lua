-- The rime giant. He stops and lowers his head, his icicles rattle, and then his look breaks what stands in a line before him.
-- A pillar stops the look and falls toward him. When he stands below it, it holds him down for 4 seconds.
-- His head is ice, so a blow or a shot at his head does nothing. His legs and his back are not ice.
local C=require 'more.norse.core'
local R={}
local floor,min,max,sqrt,cos=math.floor,math.min,math.max,math.sqrt,math.cos
local FAR,HALF=9,.6            -- The length of the look and half of its width.
local FALLS,SHARE,CRUSH=3.6,.22,4 -- A pillar reaches this far, takes this part of his health, and holds him this long.
local SHUT=.42                 -- The part of the look that goes through a shield.
local BREAK=55                 -- What one look wears a shield down. A shield is worn out at 100.
R.CRUSH,R.SHARE,R.BREAK,R.FALLS=CRUSH,SHARE,BREAK,FALLS
local G,X,World,D
local pillars={}               -- The things that stop his look, by their number.
local frost,ice={up=30,life=.7,fall=60},{up=50,life=.9,fall=120}
-- The place of the first pillar on the line from the giant, and the way to it.
local function first(m,dx,dy,far)
  for k=2,floor(far*4) do
    local l=k*.25
    -- The line is as wide as the look, so a pillar at its edge counts too.
    for s=-1,1 do
      local x,y=floor(m.x+dx*l-dy*s*HALF*.7),floor(m.y+dy*l+dx*s*HALF*.7)
      local t=World.thing[World.at(x,y)]
      if t>0 and pillars[t] then return x,y,l end
    end
  end
end
R.first=first
-- The look: its line ends at the first pillar, and a shield before the hero takes the most of it.
local function aim(m)
  local deed=m.deed
  if not deed or deed.row.id~='gaze' or deed.done then return end
  local q=deed.marks[1]
  if not q then return end
  local x,y,l=first(m,q.dx,q.dy,FAR)
  deed.pillar=x and y*D.W+x or nil
  require('marks').stretch(q,x and max(1,l+.1) or FAR)
  local h=G.hero
  local it=h.gear.shield
  local d=it and X.items[it.id]
  deed.shield=d and d.block and (it.wear or 0)<100 and (m.x-h.x)*h.fx+(m.y-h.y)*h.fy>0 or false
  q.dmg=deed.dmg*(deed.shield and SHUT or 1)
end
local breaker
local function shatter(x,y,t)
  local z=World.z(x,y)
  G.burst(x,y,z+12,14,196,228,250,3,ice) G.burst(x,y,z+4,6,240,248,255,1.6,frost)
  if t.tall then G.topple(x,y,t,x-breaker.x,y-breaker.y) end
  G.focusT,G.flow=0,nil
end
function R.crush(m)
  local q=m.norse or {} m.norse=q
  G.stopDeed(m)
  m.wind,m.after,m.wx,m.stun=nil,0,nil,0
  q.down=G.time+CRUSH q.shrug=nil
  m.hold='crushed'
  G.act(m,'crushed',.8)
  G.hurt(m,m.max*SHARE,G.hero,{pure=true,quiet=false,pillar=true})
  if m.dead then return end
  G.voice(m,'hurt',1.2,true)
  G.word(m,'Crushed','ffda48')
  C.once('giant_crushed','The pillar lies on his back. Each blow hurts him more now.',C.GOLD)
end
-- Break a pillar. It falls to the side of the giant.
function R.topple(m,x,y)
  local cx,cy=x+.5,y+.5
  World.swap(x,y,'rubble',300)
  G.focusT,G.flow=0,nil
  local dx,dy=m.x-cx,m.y-cy
  local d=sqrt(dx*dx+dy*dy)
  local ux,uy=dx/max(.01,d),dy/max(.01,d)
  C.fallen=C.fallen or {}
  local f={x=cx,y=cy,dx=ux,dy=uy,t=G.time}
  C.fallen[#C.fallen+1]=f
  G.sound('norse_pillar',{x=cx,y=cy}) G.shake=min(1,G.shake+.6)
  for k=0,3 do local u,v=cx+ux*k*.8,cy+uy*k*.8 G.burst(u,v,World.z(u,v)+6,7,206,226,240,2.4,ice) end
  if d<=FALLS+(m.wide or 0)*.5 and not m.dead then f.on=m R.crush(m)
  else C.once('giant_pillar','The pillar breaks and falls toward him. He stands too far away.',C.PALE) end
end
local function look(m,t,row)
  local deed=m.deed
  local q=deed.marks[1]
  if not q then return end
  breaker=m
  for k=1,floor(q.r*2) do World.trample(q.x+q.dx*k*.5,q.y+q.dy*k*.5,HALF,shatter) end
  G.sound('norse_ice',m)
  if deed.pillar then R.topple(m,deed.pillar%D.W,floor(deed.pillar/D.W)) end
end
function R.update(m,dt)
  local q=m.norse
  if not q or not q.down then return end
  if q.down>G.time then return true end
  if not q.shrug then
    q.shrug,q.down,m.hold=true,G.time+1.3,nil
    G.act(m,'shrug',1.3) G.voice(m,'call',.9)
    return true
  end
  q.down,q.shrug,m.cool=nil,nil,.3
end
function R.crushed(m) local q=m.norse return q and q.down and not q.shrug or false end
-- Tell if a blow from a place hits the head: each shot from the front, and each blow from the front while he looks.
function R.head(m,source,o)
  if not source or source==m or R.crushed(m) or o.pillar then return false end
  local dx,dy=source.x-m.x,source.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  if d<.05 or (dx*m.fx+dy*m.fy)/d<.45 then return false end
  if m.deed and m.deed.row.id=='gaze' and not m.deed.done then return true end
  return (o.arrow or o.magic) and d>m.wide+1.4 or false
end
function R.harm(m,n,source,o)
  if R.head(m,source,o) then
    local q=m.norse or {} m.norse=q
    if (q.clink or 0)<G.time then
      q.clink=G.time+.45
      G.word(m,'Head',C.PALE) G.sound('norse_clink',m) G.burst(m.x+m.fx*.4,m.y+m.fy*.4,m.z+52,6,214,236,250,1.6,ice)
      C.once('giant_head','His head is ice. Strike his legs or his back.',C.PALE)
    end
    return C.stop(o)
  end
  if R.crushed(m) and not o.pillar then o.tone='ffda48' return n*1.5 end
  return n
end
function R.data(X,kit)
  kit.mob('rime_giant','Rime Giant',900,66,102,12,2.2,2.1,2.3,9,190,'foe',{size=4,body=.8,cold=3,xp=190,folk=true,voice='rime_giant',step='step_giant',light={186,220,255,88},gear=1,gifts=2,
    carries={'warhammer','greataxe','kite'},drops={{'frost_ore',2,5},{'hide',2,4},{'sapphire',1,1,.4}},update=R.update,harm=R.harm,deeds={
      {id='gaze',act='gaze',form='line',r=FAR,half=HALF,kind='frost',time=1.45,rest=1,wait=6.5,near=1.6,far=8.6,share=3,dmg=1.45,push=.8,throw=true,sound='norse_rattle',hit={cold=8,slow=2.4},land=look},
      {id='club',act='heavy',form='circle',from='ahead',r=1.6,time=1.35,rest=.9,wait=6,far=3,dmg=1.4,push=1.4,throw=true},
      {id='swing',act='sweep',form='cone',r=3.6,half=1.15,cut=1,time=1.25,rest=.9,wait=7,far=3.2,dmg=1.5,push=2},
      {id='stamp',act='stomp',form='ring',r=4.4,r0=1.7,kind='frost',time=1.3,rest=.9,wait=11,far=4.4,dmg=1.3,hit={slow=2}},
      {id='block',act='throw',form='circle',from='target',r=1.3,kind='frost',cast='rock',track=true,time=1.4,rest=.8,wait=9,near=4.5,far=10,dmg=1.4}}})
end
function R.game(g)
  G,X,World,D=g,C.X,C.World,require 'defs'
  for _,name in ipairs{'icepillar','pillar'} do local t=D.things[name] if t then pillars[t.id]=true end end
  R.pillars=pillars
  G.on('update',function()
    local work=false
    for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='rime_giant' then work=true if m.deed then aim(m) end end end
    local l=C.fallen
    if l then for i=#l,1,-1 do local f=l[i]
      if f.on and (f.on.dead or not R.crushed(f.on)) then
        -- He throws the pillar off his back, and it breaks.
        G.burst(f.on.x,f.on.y,f.on.z+26,22,206,226,240,3,ice) G.sound('norse_ice',f.on)
        f.on,f.t=nil,-9
      end
      if not f.on and G.time-f.t>2.2 then table.remove(l,i) end
    end end
    return work or l~=nil and #l>0
  end,0.1)
  G.on('hit',function(source,amount,o)
    local deed=source.mob=='rime_giant' and source.deed
    if not deed or deed.row.id~='gaze' then return end
    local h=G.hero
    local it=h.gear.shield
    if not it or not deed.shield then return end
    deed.shield=false
    it.wear=min(100,(it.wear or 0)+BREAK)
    G.word(h,'Shield cracked',C.PALE) G.sound('norse_ice',h,.8,1.3)
    G.burst(h.x+h.fx*.4,h.y+h.fy*.4,h.z+16,12,214,236,250,2,ice)
    if it.wear>=100 then G.say(G.itemName(it)..' breaks in the cold. A smith can mend it.',C.BAD) else C.once('giant_shield','The look goes into your shield. It cannot bear a second one.',C.PALE) end
    G.recalc()
  end)
  G.on('new',function() C.fallen=nil end) G.on('load',function() C.fallen=nil end)
end
return R
