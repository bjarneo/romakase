-- The pictures of a flight: the shadow and the landing ring on top of roofs and trees, the marks in the sky, the line of a foe that
-- is about to strike, the bolts of a ballista and the rings of the trial.
-- Each entry of the scene draws itself with the function paint, so render.lua needs no code for a flight.
local World,D=require 'world',require 'defs'
local ffi=require 'ffi'
local floor,max,min,abs,sqrt,sin,cos,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.pi
local TAU=pi*2
-- The order of the picture: the marks and the shadow lie on top of the land, and the flyers come after them.
local GROUND,SKY=5e5,1e6
local GREEN,RED={128,236,120},{255,92,74}
return function(G,kit,P)
local R,S,U,V                -- The module of the picture and the place of the plain colour in the atlas. The rules test has no picture.
local function ready()
  if R then return true end
  R=require 'render'
  S=R.S
  local s=S[R.sprites.white]
  U,V=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  return true
end
local ARC=24
local arc=ffi.new('float[?]',(ARC+1)*2)
for i=0,ARC do arc[i*2],arc[i*2+1]=cos(i*TAU/ARC),sin(i*TAU/ARC) end
-- A band between two ellipses on a level plane. r1 and r2 are radii in pixels across the screen, and a1 and a2 their alpha.
-- cut leaves out each second part of the ring.
local function band(x,y,r1,r2,r,g,b,a1,a2,cut,turn)
  local ax,ay,bx,by
  for i=0,ARC do
    local c,s=arc[i*2],arc[i*2+1]
    if turn then c,s=c*turn[1]-s*turn[2],c*turn[2]+s*turn[1] end
    local px,py,qx,qy=x+c*r1,y+s*r1*.5,x+c*r2,y+s*r2*.5
    if ax and not (cut and i%cut==0) then R.corners(ax,ay,U,V,px,py,U,V,qx,qy,U,V,bx,by,U,V,r,g,b,a1,a2) end
    ax,ay,bx,by=px,py,qx,qy
  end
end
P.band=band
-- A straight line of the width w between two points of the screen, with an alpha for each end.
local function line(x0,y0,x1,y1,w,r,g,b,a0,a1)
  local dx,dy=x1-x0,y1-y0
  local l=sqrt(dx*dx+dy*dy)
  if l<.01 then return end
  dx,dy=dx/l*w*.5,dy/l*w*.5
  R.corners(x0-dy,y0+dx,U,V,x0+dy,y0-dx,U,V,x1+dy,y1-dx,U,V,x1-dy,y1+dx,U,V,r,g,b,a0,a1)
end
P.line=line

-- The height of the things at x,y above the ground, in pixels: a roof, a wall or the crown of a tree.
local function cover(x,y)
  if x<1 or y<1 or x>D.W-2 or y>D.LAND-2 then return 0 end
  local i=World.at(x,y)
  local b=World.build[i]
  if b>0 then
    local r=World.places.buildings[b]
    local t=r.tiles and r.tiles[(floor(y)-r.y0)*(r.x1-r.x0+1)+floor(x)-r.x0]
    return t and t.lift or D.WALL
  end
  local th=World.thing[i]
  if th==0 then return 0 end
  local d=D.things[th]
  return d.wall and D.WALL or d.solid and d.tall and 24 or 0
end
P.cover=cover

-- The shadow is the figure of the flyer itself, flat on the land, so it beats its wings too.
local flat=ffi.new('float[16]')
local function shade(e,ox,oy)
  local sx,sy=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local a=e.of.figure
  local id=a and a.cell and a.cell.id
  local k=e.scale
  band(sx,sy,26*k,1,14,8,22,0,e.alpha*.55)
  if not id then band(sx,sy,18*k,1,14,8,22,e.alpha*.8,e.alpha) return end
  local s=S[id]
  local w,h,cx,cy=s.w,s.h,s.ox,s.oy
  -- The body stands above its feet, so the flat picture starts a little below them.
  local x0,x1,y0,y1=sx-cx*k,sx+(w-cx)*k,sy-(cy-14)*.5*k,sy+(h-cy+14)*.5*k
  flat[0],flat[1],flat[2],flat[3]=x0,y0,0,0
  flat[4],flat[5],flat[6],flat[7]=x1,y0,w,0
  flat[8],flat[9],flat[10],flat[11]=x1,y1,w,h
  flat[12],flat[13],flat[14],flat[15]=x0,y1,0,h
  R.patch(id,flat,0,0,0,e.alpha)
end
-- The ring of the landing: green above ground that is free, and red above all other places.
local still={1,0}
local function ring(e,ox,oy)
  local sx,sy=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local c,r=e.color,e.r*22.6
  local t=e.time
  still[1],still[2]=cos(t),sin(t)
  band(sx,sy+1,r+1.6,r-2.4,16,10,24,e.alpha*.5,e.alpha*.5,e.cut,still)
  band(sx,sy,r+.6,r-1.4,c[1],c[2],c[3],e.alpha,e.alpha,e.cut,still)
  if e.fill then band(sx,sy,r-1.4,r*.45,c[1],c[2],c[3],e.alpha*.28,0) end
  if e.cross then
    -- A cross says that this is no place to land, also for an eye that does not see red.
    local u,v=r*.42,r*.21
    line(sx-u,sy-v,sx+u,sy+v,2.2,c[1],c[2],c[3],e.alpha,e.alpha) line(sx-u,sy+v,sx+u,sy-v,2.2,c[1],c[2],c[3],e.alpha,e.alpha)
  end
end
-- A mark in the sky, on top of the land. The inner disc grows, and it touches the rim at the blow.
local function threat(e,ox,oy)
  local q=e.mark
  local sx,sy=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local c,k=q.look,e.alpha
  local r,u=q.r*22.6,e.part
  local body,hot=c.color,c.hot
  band(sx,sy,r,1,body[1],body[2],body[3],110*k,60*k)
  band(sx,sy,r*u,1,hot[1],hot[2],hot[3],120*k,30*k)
  band(sx,sy,r+1.5,r-3,16,10,24,150*k,150*k)
  band(sx,sy,r+.4,r-1.8,hot[1],hot[2],hot[3],250*k,250*k)
end
local top,topT=0,0
local tilt={0}
-- The spear of a ballista on its way up to the flyer.
local function spear(e,ox,oy)
  local x0,y0=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local x1,y1=e.x1+ox,e.y1+oy
  local dx,dy=x1-x0,y1-y0
  local l=max(1,sqrt(dx*dx+dy*dy))
  dx,dy=dx/l,dy/l
  line(x0-dx*70,y0-dy*70,x0-dx*14,y0-dy*14,3,255,240,210,0,130)
  line(x0-dx*19,y0-dy*19,x0+dx*13,y0+dy*13,5,24,14,30,255,255)
  line(x0-dx*18,y0-dy*18,x0+dx*6,y0+dy*6,2.6,176,120,70,255,255)
  line(x0-dx*18,y0-dy*18,x0-dx*11,y0-dy*11,4.4,206,62,52,255,255)
  line(x0+dx*4,y0+dy*4,x0+dx*13,y0+dy*13,3.4,214,222,236,255,255)
end
-- The way of a foe in the sky that is about to strike: chevrons that run along the line.
local function path(e,ox,oy)
  local x0,y0=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local dx,dy=(e.dx-e.dy)*16,(e.dx+e.dy)*8
  local l=sqrt(dx*dx+dy*dy)
  local ux,uy=dx/l,dy/l
  local n=floor(e.r*l/13)
  for i=1,n do
    local d=i*13+(e.time*70)%13
    local a=e.alpha*(1-.65*i/n)
    local px,py=x0+ux*d,y0+uy*d
    for s=-1,1,2 do
      local qx,qy=px-ux*5-uy*6*s,py-uy*5+ux*6*s
      line(px,py,qx,qy,3.4,30,12,26,a*.6,a*.5) line(px,py,qx,qy,1.8,255,96,72,a,a*.8)
    end
  end
end
P.path,P.spear=path,spear
-- Fast wings leave two lines in the air. Each line keeps the last places of the tip of a wing in a ring of numbers.
local TIPS,STEP=9,.03
local tips=ffi.new('float[?]',TIPS*7)
local tipAt,tipT,tipOn=0,0,0
local function trail(W,h,dt)
  local fast=W.s=='air' and max(W.burst>0 and 1 or 0,min(1,abs(W.om)/2.6-.35),W.v>14 and .7 or 0) or W.s=='dive' and 1 or 0
  tipOn=tipOn+(max(0,fast)-tipOn)*min(1,dt*7)
  if G.time-tipT<STEP and G.time>=tipT then return end
  tipT=G.time
  tipAt=(tipAt+1)%TIPS
  local p=tips+tipAt*7
  local lean=(h.lean or 0)*13
  local x,y=-h.fy*1.36,h.fx*1.36
  p[0],p[1],p[2],p[3],p[4],p[5],p[6]=h.x+x-h.fx*.3,h.y+y-h.fy*.3,h.air+World.z(h.x,h.y)+17+lean,h.x-x-h.fx*.3,h.y-y-h.fy*.3,h.air+World.z(h.x,h.y)+17-lean,tipOn
end
local function streaks(e,ox,oy)
  for s=0,1 do
    local ax,ay
    for i=0,TIPS-1 do
      local p=tips+((tipAt-i)%TIPS)*7
      if p[6]<=.02 then break end
      local x,y,z=p[s*3],p[s*3+1],p[s*3+2]
      local px,py=(x-y)*16+ox,(x+y)*8-z+oy
      if ax then
        local a=150*p[6]*(1-i/TIPS)
        P.line(ax,ay,px,py,1.7*(1-i/TIPS)+.5,240,246,255,a,a*(1-1/TIPS))
      end
      ax,ay=px,py
    end
  end
end
-- A lightning that comes down on its mark: a crooked line from the clouds to the land, with two short branches.
local BOLT=11
local crook=ffi.new('float[?]',BOLT+1)
local flash={t=0}
G.on('blow',function(q)
  if not q.lightning then return end
  flash.t,flash.x,flash.y=.34,q.x,q.y
  for i=0,BOLT do crook[i]=(math.random()-.5)*44 end
  crook[BOLT]=0
end)
local function lightning(e,ox,oy)
  local sx,sy=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local a=e.alpha
  local ax,ay=sx+crook[0]+30,sy-420
  for i=1,BOLT do
    local bx,by=sx+crook[i]*(1-i/BOLT*.5)+30*(1-i/BOLT),sy-420*(1-i/BOLT)
    line(ax,ay,bx,by,15,120,170,255,a*.16,a*.16)
    line(ax,ay,bx,by,6,160,204,255,a*.5,a*.5)
    line(ax,ay,bx,by,2.4,255,255,255,a,a)
    if i%4==2 then
      local d=crook[i]>0 and 1 or -1
      local cx,cy=bx+26*d,by+24
      line(bx,by,cx,cy,3,160,204,255,a*.6,a*.4) line(bx,by,cx,cy,1.2,255,255,255,a,a*.6)
      line(cx,cy,cx+8*d,cy+22,1.2,220,238,255,a*.6,0)
    end
    ax,ay=bx,by
  end
end
local flashT=0
local function shadowOf(m,draw,lift,scale)
  local e=draw.temp()
  local z=World.z(m.x,m.y)
  e.x,e.y,e.z,e.of,e.scale=m.x,m.y,z+lift,m,scale
  e.alpha=150-min(70,(m.air or 0)*.6)
  e.depth2,e.paint=((m.air or 0)>10 and GROUND or -1)+m.x+m.y,shade
  draw.push(e)
end
G.on('scene',function(scene,draw)
  -- The rules test has no screen.
  if not love or not draw.push or not ready() then return end
  local h=G.hero
  local W=h.wings
  if W and h.air and h.air>0 then
    -- The shadow climbs and falls softly over roofs and trees.
    local c=cover(h.x,h.y)
    local dt=max(0,min(.1,G.time-topT)) topT=G.time
    top=top+(c-top)*min(1,dt*14)
    local lift=max(top,0)
    shadowOf(h,draw,lift,1)
    if h.air>10 and not P.quiet and (W.s=='air' or W.s=='up' or W.s=='down') then
      local x,y,why=P.landing(h)
      if W.goal and W.s=='down' then x,y=W.goal[1],W.goal[2] end
      local e=draw.temp()
      e.x,e.y,e.z=h.x,h.y,World.z(h.x,h.y)+lift
      e.r,e.time,e.alpha=1.22+.05*sin(G.time*3),G.time*.5,min(1,h.air/60)*220
      e.color,e.cut,e.cross=x and GREEN or RED,x and 6 or nil,not x
      e.depth2,e.paint=GROUND+.5+h.x+h.y,ring
      draw.push(e)
      -- A slow flyer sees the tile on which he comes down.
      if x and ((x-h.x)^2+(y-h.y)^2>.5 or W.s=='down') and W.v<8 then
        local q=draw.temp()
        q.x,q.y,q.z=x,y,World.z(x,y)
        q.r,q.time,q.alpha,q.color,q.fill,q.cut=.5,0,min(1,h.air/60)*210,GREEN,true,nil
        q.depth2,q.paint=GROUND+.4+x+y,ring
        draw.push(q)
      end
    end
    trail(W,h,dt)
    if tipOn>.03 then
      local e=draw.temp()
      e.x,e.y,e.z=h.x,h.y,h.z+h.air
      e.depth2,e.paint=SKY+h.x+h.y-.3,streaks
      draw.push(e)
    end
    if scene.lampPower>0 then draw.lamp(h.x,h.y,h.z+lift+4,G.glow(h,(h.lamp or 0)>0 and P.lantern or P.lamp)) end
  end
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if (m.sky or m.comes and m.comes.sky) and (m.air or 0)>6 and not m.dead then
      shadowOf(m,draw,cover(m.x,m.y),m.sky and 1 or 1)
      local s=m.sky
      if s and s.s=='warn' and s.dx then
        local e=draw.temp()
        e.x,e.y,e.z=m.x,m.y,m.z+m.air+16
        e.dx,e.dy,e.r,e.time,e.alpha=s.dx,s.dy,s.reach,G.time,min(1,s.t/.2)*230
        e.depth2,e.paint=SKY-1,path
        draw.push(e)
      end
    end
  end
  for i=1,#G.zones do
    local q=G.zones[i]
    if q.sky and q.strength>0 then
      local e=draw.temp()
      -- The mark climbs softly over roofs and trees.
      local top=World.z(q.x,q.y)+cover(q.x,q.y)
      q.top=q.top and q.top+(top-q.top)*min(1,love.timer.getDelta()*14) or top
      e.x,e.y,e.z=q.x,q.y,q.top
      e.mark,e.alpha,e.part=q,q.strength,1-max(0,q.t)/q.time
      e.depth2,e.paint=GROUND+.2+q.x+q.y,threat
      draw.push(e)
      local s=q.shot
      if s and e.part>s.at then
        local u=(e.part-s.at)/(1-s.at)
        local p=draw.temp()
        local x,y,z=q.x,q.y,World.z(q.x,q.y)+P.HIGH*.92+10
        p.x,p.y,p.z=s.x+(x-s.x)*u,s.y+(y-s.y)*u,s.z+(z-s.z)*u+sin(u*pi)*10
        p.x1,p.y1=(x-y)*16,(x+y)*8-z
        if u>.96 then p.x1,p.y1=p.x1+(p.x1-(s.x-s.y)*16)*.2,p.y1+(p.y1-((s.x+s.y)*8-s.z))*.2 end
        p.depth2,p.paint=SKY-2,spear
        draw.push(p)
      end
    end
  end
  -- The lightning shows for a third of a second, and it flickers.
  local dt=max(0,min(.1,G.time-flashT)) flashT=G.time
  if flash.t>0 then
    flash.t=flash.t-dt
    local e=draw.temp()
    e.x,e.y,e.z=flash.x,flash.y,World.z(flash.x,flash.y)+cover(flash.x,flash.y)
    e.alpha=255*max(0,min(1,flash.t/.2))*(floor(flash.t*24)%3==1 and .45 or 1)
    e.depth2,e.paint=SKY-3,lightning
    draw.push(e)
  end
  if P.showTrial then P.showTrial(scene,draw,SKY) end
end,0.1)
P.lamp,P.lantern={255,214,160,72},{255,226,170,118}
P.GROUND,P.SKY=GROUND,SKY
-- The wings beat. A sharp turn and a climb are louder.
function G.wingbeat(h)
  local W=h.wings
  G.sound('gryphon_stroke',nil,.55+.45*min(1,abs(W.vz)/60+W.burst))
end
end
