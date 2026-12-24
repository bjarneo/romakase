-- The pictures of the dragons: the shadow of wings on the land, the streams of a breath in the air, clouds and ice on the ground,
-- the thing on the gold with the eye of its dragon, the ice below a Frost Drake and the copper wire.
local World,D=require 'world',require 'defs'
local floor,max,min,abs,sqrt,sin,cos,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.pi
local GROUND,SKY=5e5,1e6
local STREAM=.38           -- The seconds from the mouth to the ground.
return function(G,kit,A,F,L,T,V)
local R,U0,V0,ids
local function ready()
  if R then return ids.white~=nil end
  R=require 'render' ids=R.sprites
  local s=R.S[ids.white]
  U0,V0=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  return true
end

-- The shadow of a dragon in the air: a body, a tail and two wings that beat. It lies flat on the land. k is its size in tiles.
local pen={}
local function at(a,b) return pen.x+(a*pen.ux-b*pen.vx),pen.y+(a*pen.uy-b*pen.vy) end
local function quad(a,b,c,d,e,f,g,h,alpha)
  local x0,y0=at(a,b) local x1,y1=at(c,d) local x2,y2=at(e,f) local x3,y3=at(g,h)
  R.corners(x0,y0,U0,V0,x1,y1,U0,V0,x2,y2,U0,V0,x3,y3,U0,V0,10,6,20,alpha,alpha)
end
-- The corners of one wing: wrist, tip, notch, second finger, notch, third finger, notch, back and shoulder. The skin has a notch between
-- two fingers. A corner has its way ahead, its way to the side, and the way that it goes back while the wings go up.
local WING={.8,.82,.3, .06,1.86,1, -.06,1.4,.8, -.52,1.34,.7, -.38,.98,.5, -.72,.76,.4, -.44,.46,.2, -.55,.09,0, .55,.108,0}
local ahead,side={},{}       -- The corners of the wing in this frame.
local function wings(e,ox,oy)
  local k,a=e.k,e.alpha
  -- u runs ahead of the dragon, and v to its left, both on the ground of the picture.
  pen.x,pen.y=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  pen.ux,pen.uy=(e.fx-e.fy)*16*k,(e.fx+e.fy)*8*k
  pen.vx,pen.vy=-(e.fy+e.fx)*16*k,(e.fx-e.fy)*8*k
  local beat=sin(e.time*7)
  local sway=.16*sin(e.time*3.1)
  quad(-.62,.09,.62,.11,.62,-.11,-.62,-.09,a)
  quad(.62,.1,1.24,.05,1.24,-.05,.62,-.1,a) quad(1.24,.12,1.66,.035,1.66,-.035,1.24,-.12,a)
  quad(-.62,.085,-1.35,.04+sway*.5,-1.35,-.04+sway*.5,-.62,-.085,a) quad(-1.35,.04+sway*.5,-2.05,sway,-2.05,sway,-1.35,-.04+sway*.5,a)
  -- The tips go in and back while the wings go up.
  local wide,back=.84+.16*beat,.13*(1-beat)
  for t=-1,1,2 do
    for i=1,9 do local n=i*3-2 ahead[i],side[i]=WING[n]-WING[n+2]*back,WING[n+1]*t*(i<8 and wide or 1) end
    for i=2,6,2 do quad(ahead[1],side[1],ahead[i],side[i],ahead[i+1],side[i+1],ahead[i+2],side[i+2],a) end
    quad(ahead[1],side[1],ahead[8],side[8],ahead[9],side[9],ahead[9],side[9],a)
  end
end
local function shade(draw,x,y,fx,fy,k,alpha,top)
  local e=draw.temp()
  e.x,e.y,e.z=x,y,World.z(x,y)+(top and A.cover(x,y) or 0)
  e.fx,e.fy,e.k,e.alpha,e.time=fx,fy,k,alpha,G.time
  e.depth2,e.paint=(top and GROUND or -1)+x+y,wings
  draw.push(e)
end

-- An eye over a dragon that sleeps. It opens with what the dragon hears.
local function eye(e,ox,oy)
  local x,y=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local u,k=e.u,e.alpha
  local open=max(.08,u)*8
  local r,g,b=255,u>=.5 and 176 or 226,u>=.5 and 60 or 150
  A.band(x,y,20,1,14,8,22,k*.25,k*.6)
  local px,py,qy
  for i=0,10 do
    local s=i/5-1
    local h=(1-s*s)*open
    local cx=x+s*13
    if px then
      R.corners(px,py,U0,V0,cx,y-h,U0,V0,cx,y+h*.8,U0,V0,px,qy,U0,V0,r,g,b,k,k)
      A.line(px,py,cx,y-h,2,40,20,30,k,k) A.line(px,qy,cx,y+h*.8,1.6,40,20,30,k,k)
    end
    px,py,qy=cx,y-h,y+h*.8
  end
  if u>.12 then A.line(x,y-open*.8,x,y+open*.6,2.4,30,12,24,k,k) end
end

-- A stream of fire from one point to another one. The height is in pixels above the ground of its place.
local function stream(draw,kind,x0,y0,z0,x1,y1,z1,t,size,sky)
  for i=1,22 do
    local p=(t-i*.014)/STREAM
    if p>0 and p<1 then
      local w=(i*.618034%1-.5)*size*1.5*p
      local v=(i*.381966%1-.5)*size*1.5*p
      local x,y=x0+(x1-x0)*p+w,y0+(y1-y0)*p+v
      local z=z0+(z1-z0)*p
      local e=draw.orb(x,y,z-World.z(x,y),kind,.36+p*(.26+size*.14),floor(236*min(1,(1-p)*3)),floor(t*20)+i)
      if sky then e.depth2=SKY-1+(x+y)*.001 end
    end
  end
end
-- The mouth of a dragon on the map and its height above the sea.
local Models
local function mouth(m)
  Models=Models or require 'models'
  local a=m.figure
  local z=m.z+(m.air or 0)+(m.hop or 0)
  if a and a.look and Models.mouth and m~=G.hero then
    local u,v,h=Models.mouth(a.look,a.angle,a.pose)
    if u then return m.x+u,m.y+v,z+h end
  end
  local s=m==G.hero and 1.7 or (m.def.size or 4)*.42
  return m.x+m.fx*s,m.y+m.fy*s,z+(m==G.hero and 16 or 14)
end

local function put(draw,id,x,y,z,depth,scale,alpha)
  if not id then return end
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.scale,e.alpha=x,y,z,id,depth,scale,alpha
  draw.push(e)
  return e
end
local star={255,226,140,46}
local cold={150,220,255,40}
local spark={up=20,life=.3,fall=40}
local gloom={.36,.1,.07,0}  -- The sky in the last part of the fight with Eldorm.
local floe,sheet,icons={},{},{}
G.on('scene',function(scene,draw)
  if not love or not draw.push or not draw.orb or not ready() then return end
  if not floe[1] then for i=1,3 do floe[i],sheet[i]=ids['drakes_floe_'..i],ids['drakes_ice_'..i] end end
  local h=G.hero
  -- Dragons in the air.
  local dark=0
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.def.dragon and not m.dead then
      if not m.sky and (m.air or 0)>18 then
        local k=(m.def.size or 4)*.36
        shade(draw,m.x,m.y,m.fx,m.fy,k*(1+min(1,m.air/150)*.35),max(60,150-m.air*.5),m.come~=nil)
      end
      if m.asleep and m.lair and (m.x-h.x)^2+(m.y-h.y)^2<150 and h.hp>0 and not h.shade then
        local e=draw.temp()
        e.x,e.y,e.z=m.x,m.y,m.z+20+(m.def.size or 5)*1.6
        e.u,e.alpha=m.ear or 0,(m.ear or 0)>.02 and 235 or 120
        e.depth2,e.paint=SKY,eye
        draw.push(e)
      end
      -- The fire of a flight along a line.
      local d=m.deed
      if d and d.running and d.row.strafe then
        local q=d.marks[1]
        local x,y,z=mouth(m)
        for k=0,2 do
          local l=min(q.r,d.far+.9-k*.5)
          local gx,gy=q.x+q.dx*l,q.y+q.dy*l
          stream(draw,q.kind,x,y,z,gx,gy,World.z(gx,gy)+6,(G.time*1.7+k*.13)%STREAM+.05,q.half,false)
        end
        draw.lamp(x,y,World.z(x,y)+8,star)
      end
      if m.mob=='eldorm' and (m.phase or 1)>=2 and m.target then dark=1 end
    end
  end
  gloom[4]=max(0,min(.42,gloom[4]+(dark>0 and .006 or -.008)))
  if gloom[4]>0 and (not G.veil or G.veil==gloom) then G.veil=gloom elseif G.veil==gloom then G.veil=nil end
  -- The shadow over a town.
  local v=T.visit
  if v and v.s=='shadow' then
    local r=4.2+2.4*max(0,1-v.t/T.SHADOW)
    local x,y=v.x+cos(v.a)*r,v.y+sin(v.a)*r
    shade(draw,x,y,-sin(v.a),cos(v.a),2.1,min(1,v.t/1.2)*min(1,(T.SHADOW-v.t)/.6)*150,true)
  end
  -- The breath in the air: up to a flyer, or down from one.
  for k=1,2 do
    local l=k==1 and G.zones or G.traces
    for i=1,#l do
      local q=l[i]
      local s=q.stream
      if s and not s.dead then
        local t=k==1 and STREAM-q.t or STREAM+q.age
        if t>0 and t<STREAM*2 then
          local x,y,z=mouth(s)
          if q.sky then
            stream(draw,q.kind,x,y,z,q.x,q.y,World.z(q.x,q.y)+A.HIGH*.92+8,t,1.1,true)
          else
            for n=-1,1 do
              local a=n*q.half*.62
              local c,b=cos(a),sin(a)
              local gx,gy=q.x+(q.dx*c-q.dy*b)*q.r*.72,q.y+(q.dy*c+q.dx*b)*q.r*.72
              stream(draw,q.kind,x,y,z,gx,gy,World.z(gx,gy)+8,t-.02*abs(n),1.5,true)
            end
          end
        end
      end
    end
  end
  -- Poison that stays: slow puffs over the marked ground.
  local g=G.time
  for i=1,#F.clouds do
    local q=F.clouds[i]
    local n=min(1,q.stays/.7)*min(1,(F.CLOUD-q.stays)/.4)
    for k=1,6 do
      local a,l=k*2.4+g*(.3+k%3*.09)+i,q.r*(.25+.6*(k*.381966%1))
      local x,y=q.x+cos(a)*l,q.y+sin(a)*l
      draw.orb(x,y,7+4*sin(g*1.3+k*1.9)+k%3*3,'venom',.55+q.r*.26,floor(104*n),k).shadow=nil
    end
  end
  for i=1,#F.ice do
    local q=F.ice[i]
    local id=sheet[(floor(q.x*3)+floor(q.y*5))%3+1]
    put(draw,id,q.x,q.y,World.z(q.x,q.y),q.x+q.y-q.r*1.5,q.r*.86,floor(230*min(1,q.stays/.8)*min(1,(F.ICE-q.stays)/.25+.25)))
  end
  for i=1,#V.floes do
    local q=V.floes[i]
    put(draw,floe[q.v],q.x+.5,q.y+.5,q.z,q.x+q.y-.6,nil,q.t>0 and floor(255*max(0,1-q.t/4)) or 255)
  end
  -- The lairs.
  for i=1,#L.rows do
    local q=L.rows[i]
    if abs(q.px-h.x)+abs(q.py-h.y)<44 and World.together(q.px,q.py,h.x,h.y) then
      local id=L.prize(q)
      if id then
        local z=World.z(q.px,q.py)
        icons[id]=icons[id] or ids[require('data').items[id].icon]
        local lift=22
        -- It lies on a heap of gold, away from the body.
        put(draw,ids.goldheap or ids.t_goldheap,q.px,q.py,z,q.px+q.py+.5,.8)
        local dark=draw.temp()
        dark.x,dark.y,dark.z,dark.alpha=q.px,q.py,z+lift+7,150
        dark.depth2,dark.paint=q.px+q.py+.55,T.halo
        draw.push(dark)
        put(draw,icons[id],q.px,q.py,z+lift,q.px+q.py+.6,.92)
        -- A ring of light and a star that turns call the eye from the entrance.
        local e=draw.temp()
        e.x,e.y,e.z,e.u,e.alpha=q.px,q.py,z+lift+6,g,170+60*sin(g*2.2)
        e.depth2,e.paint=q.px+q.py+.7,T.glint
        draw.push(e)
        draw.lamp(q.px,q.py,z+lift,star)
      end
    end
  end
  local w=T.wire()
  if w and abs(w.x-h.x)+abs(w.y-h.y)<40 then
    put(draw,ids.drakes_wire,w.x,w.y,World.z(w.x,w.y))
    if T.storm or G.weather.kind=='storm' then draw.lamp(w.x,w.y,World.z(w.x,w.y)+16,cold) if math.random()<.08 then G.burst(w.x,w.y,World.z(w.x,w.y)+14+math.random()*20,1,190,226,255,.8,spark) end end
  end
  return gloom[4]>0
end,0.1)
-- A dark ground behind the thing, so that it shows on snow and on gold.
function T.halo(e,ox,oy)
  local x,y=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  A.band(x,y,19,1,30,16,34,0,e.alpha) A.band(x,y-3,13,1,30,16,34,0,e.alpha*.7)
end
-- Four thin rays that grow and shrink.
function T.glint(e,ox,oy)
  local x,y=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local k=max(0,sin(e.u*1.4))^4
  if k<.02 then return end
  local l=5+13*k
  for i=0,1 do
    local a=i*pi/2+.5*sin(e.u*.5)
    local c,s=cos(a)*l,sin(a)*l
    A.line(x,y,x+c,y+s,2.2,255,244,200,e.alpha,0) A.line(x,y,x-c,y-s,2.2,255,244,200,e.alpha,0)
  end
end
end
