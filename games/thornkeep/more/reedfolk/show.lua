-- What the scene draws for the pack: spears, ropes, the weapon on the ground, rings on the water, fireflies, notes, tracks and gates.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T=require 'more.reedfolk.trust'
local Q=require 'more.reedfolk.games'
local War=require 'more.reedfolk.warriors'
local V={}
local floor,min,max,sin,cos,pi,abs,sqrt=math.floor,math.min,math.max,math.sin,math.cos,math.pi,math.abs,math.sqrt
local G,World,R,pic
local function build()
  local ids=require('render').sprites
  pic={warn=ids.reed_warn,laid=ids.reed_laid,stuck=ids.reed_stuck,loop=ids.reed_loop,dart=ids.reed_dart,note=ids.reed_note,bubble=ids.reed_bubble,foot=ids.reed_footprint,sign=ids.reed_sign,halo=ids.halo,spear={}}
  for i=0,15 do pic.spear[i]=ids['reed_spear_'..i] end
  V.pic=pic
  R=require 'render'
end
local function sprite(draw,x,y,id,depth,lift,alpha)
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.lift,e.alpha=x,y,World.z(x,y),id,x+y+depth,lift,alpha
  draw.push(e)
  return e
end
-- The number of the picture for a direction on the ground. Picture 0 flies to the right on the screen.
local function turn(dx,dy) return floor((math.atan2(dy,dx)+pi/4)/(pi/8)+.5)%16 end
V.turn=turn
local function near(a,h,r) return (a.x-h.x)^2+(a.y-h.y)^2<r end
local cordc={236,214,160}
local function flights(draw,h)
  for i=1,#goods.spears do
    local s=goods.spears[i]
    if near(s,h,400) then
      if s.dart then if not s.stuck then sprite(draw,s.x,s.y,pic.dart,.2,18) end
      elseif s.stuck and not (s.back and s.source.reedpull) then sprite(draw,s.x,s.y,pic.stuck,0,0).shadow=1
      else
        local a=s.back and s.back[1]
        sprite(draw,s.x,s.y,pic.spear[turn(a and s.x-a.x or s.dx,a and s.y-a.y or s.dy)],.3,s.lift).shadow=1
      end
      -- The cord between the hunter and his spear shows the line of its way back.
      local m=s.source
      if not s.mine and not s.dart and s.stuck and m and not m.dead and not s.gone then
        local n=min(22,floor(sqrt((m.x-s.x)^2+(m.y-s.y)^2)*3))
        for k=1,n-1 do local u=k/n local e=sprite(draw,s.x+(m.x-s.x)*u,s.y+(m.y-s.y)*u,pic.bubble,-.4,5+14*u-9*sin(u*pi),240) e.scale=.6 e.tint=cordc end
      end
    end
  end
  for i=1,#goods.loops do
    local s=goods.loops[i]
    if near(s,h,400) then
      local e=sprite(draw,s.x,s.y,pic.loop,.3,22+sin(s.t*20)*2) e.shadow=1
      local m=s.source
      local n=min(22,floor(sqrt((m.x-s.x)^2+(m.y-s.y)^2)*3))
      for k=1,n-1 do local u=k/n local q=sprite(draw,s.x+(m.x-s.x)*u,s.y+(m.y-s.y)*u,pic.bubble,.1,20-4*sin(u*pi),240) q.scale=.6 q.tint=cordc end
    end
  end
end
local gold={255,214,120,40}
local function warning(draw,h,time)
  local w=T.warn
  if w then
    if w.fly>0 then
      local u=1-w.fly/T.FLY
      sprite(draw,w.x0+(w.x-w.x0)*u,w.y0+(w.y-w.y0)*u,pic.spear[turn(w.x-w.x0,w.y-w.y0)],.3,20+26*sin(u*pi)).shadow=1
    elseif w.landed then
      sprite(draw,w.x,w.y,pic.warn,0,0).shadow=1
      -- The spear shakes for a moment. The feathers stay in the light, so the player sees it at night.
      draw.lamp(w.x,w.y,World.z(w.x,w.y)+20,gold)
    end
  end
  local r=h.reed
  if r and r.weapon and r.x and near(r,h,400) then sprite(draw,r.x+.35,r.y+.35,pic.laid,-.2,0) if not (w and w.landed) then sprite(draw,r.x,r.y,pic.warn,0,0).shadow=1 end end
end
-- Rings and bubbles over a crocodile that waits. They run faster when it is close to its prey.
local ringc={222,246,232}
local function rings(draw,h,time)
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.croc=='lurk' and not m.dead and near(m,h,330) then
      local fast=m.stalks and 1.5 or .55
      for k=0,1 do
        local u=(time*fast+k*.5+m.poolx*.37)%1
        for j=0,11 do
          local a=j*pi/6+k*.4
          local r=.35+u*.95
          local e=sprite(draw,m.x+cos(a)*r,m.y+sin(a)*r,pic.bubble,-2.4,1,floor((m.stalks and 255 or 190)*(1-u)))
          e.scale=.8 e.tint=ringc
        end
      end
    elseif m.reedsleep and m.reedsleep>G.time and near(m,h,330) then
      sprite(draw,m.x,m.y,pic.note,.6,40+(m.tall or 0)+sin(time*3)*2,170)
    end
  end
end
-- The water around a lizard that wades: a ring of small waves, and two lines behind it while it runs.
local function wake(draw,e,time)
  local x,y=e.x,e.y
  for j=0,9 do
    local a=j*pi/5+.3
    local q=sprite(draw,x+cos(a)*(.62+.05*sin(time*5+j)),y+sin(a)*(.62+.05*sin(time*5+j)),pic.bubble,cos(a)+sin(a)>0 and .5 or -1.2,1,170)
    q.scale=.8 q.tint=ringc
  end
  if e.racer or (e.pace or 0)>1 then
    for s=-1,1,2 do for j=1,4 do
      local u=(time*2.2+j*.25)%1
      local far,side=.6+u*1.5,s*(.3+u*.55)
      local q=sprite(draw,x-e.fx*far-e.fy*side,y-e.fy*far+e.fx*side,pic.bubble,-1.6,1,floor(200*(1-u)))
      q.scale=.8 q.tint=ringc
    end end
  end
end
local function wakes(draw,h,time)
  if h.mount and h.reedlow and h.reedlow>.5 then wake(draw,h,time) end
  local r=Q.race
  if r then for i=1,#r.riders do local m=r.riders[i].m if (m.reedlow or 0)>.5 and not m.dead and near(m,h,330) then wake(draw,m,time) end end end
end
local blue={150,225,255,54}
local function songs(draw,h,time)
  for i=1,#War.songs do
    local m=War.songs[i]
    if m.song and near(m,h,330) then
      -- Notes rise from the singer, and a ring of notes shows how far the song reaches.
      for k=0,3 do local u=(time*.7+k*.25)%1 sprite(draw,m.x+sin(time*2+k*1.7)*.4,m.y+cos(time*2+k*1.7)*.4,pic.note,.5,34+u*30,floor(230*(1-u))) end
      for k=0,13 do local a=k*2*pi/14+time*.35 local e=sprite(draw,m.x+cos(a)*War.RING,m.y+sin(a)*War.RING,pic.note,0,4+abs(sin(time*4+k))*5,235) end
      draw.lamp(m.x,m.y,m.z+16,blue)
    end
  end
  for i=1,#G.mobs do local m=G.mobs[i] if m.reedsong and m.reedsong>G.time and not m.song and near(m,h,330) then sprite(draw,m.x,m.y,pic.note,.6,46+(m.tall or 0)+sin(time*6)*2,200).scale=.8 end end
  -- The songs of the feast and of the evening rise from the drums.
  if Q.feast then local d=C.P.drums for k=0,5 do local u=(time*.5+k/6)%1 sprite(draw,d[1]+sin(k*2.1)*2.4,d[2]+cos(k*3.3)*.6,pic.note,.5,24+u*50,floor(230*(1-u))) end end
end
-- Fireflies fly at night over the isle and around a hero with a jar. The pack southland has the flies of the rest of the mire.
-- Each fly has a way of its own, so no list is necessary. The night does not dim them.
local fly={214,255,140,26}
local spots,swarm={},0
local function shine(_,ox,oy)
  for i=0,swarm-1 do
    local x,y,a=spots[i*3+1]+ox,spots[i*3+2]+oy,spots[i*3+3]
    R.sprite(pic.halo,x,y,150,190,40,floor(150*a),false,.26)
    R.rect(x-.75,y-.75,1.5,1.5,240,255,150,floor(255*a))
  end
end
local function light(x,y,lift,a)
  local i=swarm*3
  spots[i+1],spots[i+2],spots[i+3]=(x-y)*16,(x+y)*8-World.z(x,y)-lift,a
  swarm=swarm+1
end
local function flies(scene,draw,h,time)
  swarm=0
  local dark=G.night() and scene.inside==0
  if dark and h.y<C.LAND and C.near(h,14) then
    for k=0,35 do
      local u,v=(k*.6180339)%1,(k*.7548776)%1
      local x,y=C.P.village[1]+(u-.5)*36+sin(time*.31+k*1.9)*1.3,C.P.village[2]+(v-.5)*30+cos(time*.27+k*2.3)*1.3
      if (x-h.x)^2+(y-h.y)^2<200 then
        local a=max(0,sin(time*(.8+u*.7)+k*2.7))
        if a>.08 then light(x,y,14+10*sin(time*.6+k)+v*18,a) if k%4==0 then draw.lamp(x,y,World.z(x,y)+16,fly) end end
      end
    end
  end
  if goods.flies then
    for k=0,8 do
      local a=time*(.5+k*.07)+k*.9
      local r=.7+.35*sin(time*.7+k)
      light(h.x+cos(a)*r,h.y+sin(a)*r,14+k*3.4+3*sin(time*1.3+k)+(h.z or 0)-World.z(h.x,h.y),.6+.4*sin(time*2+k*2))
    end
    draw.lamp(h.x,h.y,h.z+18,gold)
  end
  if swarm>0 then scene.glows[#scene.glows+1]=shine end
end
local pale={150,235,255,60}
local function works(draw,h,time)
  local k,n=Q.hunt()
  if k and n<4 then
    -- The sign is a row of prints. A light over it shows where to kneel.
    local s=Q.place().signs[n]
    if (s[1]-h.x)^2+(s[2]-h.y)^2<330 then
      for j=-2,2 do sprite(draw,s[1]+j*.42,s[2]+j*.2+(j%2)*.24,pic.foot,-2.6,0,210) end
      sprite(draw,s[1],s[2],pic.sign,.4,30+sin(time*3)*2) draw.lamp(s[1],s[2],World.z(s[1],s[2])+12,pale)
    end
  end
  local r=Q.race
  if r then
    for j=0,1 do
      local p=r.gate+j<=Q.gates() and Q.gateAt(r.gate+j)
      if p and (p[1]-h.x)^2+(p[2]-h.y)^2<700 then
        -- The next gate has a ring of lights, and the one after it has a small sign.
        if j==0 then for q=0,11 do local a=q*pi/6+time local e=sprite(draw,p[1]+cos(a)*2.2,p[2]+sin(a)*2.2,pic.bubble,-.5,5+3*sin(time*5+q),230) e.tint=gold end draw.lamp(p[1],p[2],World.z(p[1],p[2])+14,gold) end
        sprite(draw,p[1],p[2],pic.sign,.4,(j==0 and 44 or 36)+sin(time*4)*3,j==0 and 255 or 130).scale=j==0 and 1.5 or .9
      end
    end
  end
  -- A person with news has a sign above the head: Tavren after the hunt, and Maruk for the kin.
  local need=n==5 and 'Tavren' or T.level()>=C.KIN and not C.flag 'kin' and 'Maruk'
  if need then for i=1,#G.mobs do local m=G.mobs[i] if m.npc and m.npc.name==need and not m.dead then sprite(draw,m.x,m.y,pic.sign,.6,58+sin(time*3)*3) end end end
  local d=goods.rings
  if d then for q=0,2 do local u=(d.t-q*.18)/1.2 if u>0 and u<1 then for j=0,17 do local a=j*pi/9 local e=sprite(draw,d.x+cos(a)*u*8,d.y+sin(a)*u*8,pic.bubble,-2,2,floor(230*(1-u))) e.scale=.7 end end end end
end
function V.game(g)
  G,World=g,C.World
  if not love then return end
  G.on('scene',function(scene,draw)
    if not pic then build() end
    local h=G.hero
    local time=scene.time
    flights(draw,h) rings(draw,h,time) wakes(draw,h,time) songs(draw,h,time)
    if h.y<C.LAND then warning(draw,h,time) flies(scene,draw,h,time) works(draw,h,time) elseif goods.flies then flies(scene,draw,h,time) end
  end,.1)
end
return V
