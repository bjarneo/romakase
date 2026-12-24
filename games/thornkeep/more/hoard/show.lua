-- What the scene draws for the pack: the large pictures, the shafts of sun, the carts and the green track.
-- The marks on plates and the lamps of the isle are here too.
local C=require 'more.hoard.core'
local V={}
local floor,min,max,sin,cos,pi=math.floor,math.min,math.max,math.sin,math.cos,math.pi
local COL=16                   -- The art script cuts a large picture into columns of 16 pixels.

-- The depth of each column of a large picture is the depth of the closest tile of its foot that this column covers.
function V.columns(b)
  local n,out,f=b.w/COL,{},b.foot
  for k=1,n do
    local x0=(k-1)*COL-b.left
    for j=f[2],f[4] do for i=f[1],f[3] do
      local c=(i-j)*16
      if c-16<x0+COL and c+16>x0 then out[k]=max(out[k] or -99,i+j+1) end
    end end
  end
  for k=1,n do if not out[k] then for d=1,n do local q=out[k+d] or k>d and out[k-d] if q then out[k]=q break end end end end
  return out
end
local G,World,P,R,ids
local cells
-- The pictures that change with a number. build fills the lists, so no frame makes a string.
local slime,crack,falling={},{},{}
local function build(big)
  R=require 'render' ids=R.sprites
  for k=1,3 do slime[k],crack[k],falling[k]=ids['hoard_slime_'..k],ids['hoard_crack_'..k],ids['oldpillar_fall_'..k] end
  cells={}
  for _,q in ipairs(P.props) do
    local b=big[q.s]
    local c=floor(q.y/16)*64+floor(q.x/16)
    cells[c]=cells[c] or {}
    local z=World.base(World.at(q.x,q.y))
    local p={x=q.x,y=q.y,z=z,b=b,id=q.id or q.s}
    local depth=V.columns(b)
    -- A picture in the ground lies below everything. low tells the scene how far it goes below its place, so the ground comes first.
    for k=1,b.flat and 1 or b.w/COL do
      local e={x=q.x,y=q.y,z=z,depth2=b.flat and q.x+q.y-.9 or q.x+q.y+depth[k]-.02,low=b.flat and b.h-b.up,pics={}}
      for f=1,b.frames or 1 do e.pics[f]=ids[q.s..'_'..k..(b.frames and '_'..f or '')] end
      e.sprite=e.pics[1]
      if e.sprite then p[#p+1]=e end
    end
    cells[c][#cells[c]+1]=p
  end
end
local function props(draw,h)
  local cx,cy=floor(h.x/16),floor(h.y/16)
  for b=cy-1,cy+1 do for a=cx-1,cx+1 do
    local l=cells[b*64+a]
    if l then for i=1,#l do
      local p=l[i]
      if not (p.id=='valegate' and C.state.valley) then
        local f=p.b.frames and (C.state[p.id] or 1)
        for k=1,#p do local e=p[k] if f then e.sprite=e.pics[f] end draw.push(e) end
        if p.b.light then draw.lamp(p.x+.5,p.y+.5,p.z+p.b.lampUp,p.b.light) end
      end
    end end
  end end
end
local function sprite(draw,x,y,id,depth,lift,alpha)
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.lift,e.alpha=x,y,World.z(x,y),id,x+y+depth,lift,alpha
  draw.push(e)
  return e
end

local sunlight,moonlight={255,236,186,124},{120,150,220,52}
local headlight,green={255,206,132,70},{120,255,90,34}
local pit={150,240,70,64}
local gatelight,paperlight,relief={255,186,104,44},{255,206,128,66},{255,210,120,40}
-- Shafts of sun fall into the first level, and by night there is weak light of the moon.
local function shafts(draw,h,time)
  local sun=C.sunny()
  for i=1,#P.sun do local q=P.sun[i]
    if (q[1]-h.x)^2+(q[2]-h.y)^2<320 then
      sprite(draw,q[1],q[2],ids.hoard_sunspot,-2,0,sun and 235 or 60)
      sprite(draw,q[1],q[2],ids.hoard_sunshaft,.9,0,(sun and 190 or 44)+floor(14*sin(time*.8+i*2)))
      draw.lamp(q[1],q[2],World.z(q[1],q[2])+4,sun and sunlight or moonlight)
      if sun and math.random()<.12 then G.burst(q[1],q[2],World.z(q[1],q[2])+10+math.random()*40,1,255,240,190,.4,V.dust) end
    end
  end
end
V.dust={up=4,life=2.4,fall=2}
local function wagons(draw,h)
  local Road=require 'more.hoard.road'
  local ride=Road.riding()
  for i=1,3 do
    local c=Road.carts[i]
    if (c.x-h.x)^2+(c.y-h.y)^2<420 then
      local side=c.dx~=0
      local z=World.z(min(c.x,P.siding.gap[1]-.2),c.y)
      if c.x>P.siding.gap[2] then z=World.z(c.x,c.y) end
      local shake=c.mode~='wait' and sin(c.s*7)*.6 or 0
      local a=sprite(draw,c.x,c.y,ids[side and 'railcart_x_1' or 'railcart_y_1'],-.16,c.hop+shake) a.z=z
      if c~=ride then local b=sprite(draw,c.x,c.y,ids.cartload,-.02,c.hop+6+shake) b.z=z end
      local b=sprite(draw,c.x,c.y,ids[side and 'railcart_x_2' or 'railcart_y_2'],.16,c.hop+shake) b.z=z
      draw.lamp(c.x+c.dx*.9,c.y+c.dy*.9,z+10+c.hop,headlight)
      if c.mode=='loop' and math.random()<.18 then G.burst(c.x-c.dx*.5,c.y-c.dy*.5,z+2,1,255,200,110,.8) end
    end
  end
end
-- The track shines when he passed a short time ago. It never goes out.
local function track(draw,h,time)
  local F=require 'more.hoard.fafnir'
  local a,b=P.water,P.bed
  local fresh=max(0,1-(G.time-F.track)/45)
  local n=floor(b[1]-a[1])
  for i=0,n do
    local x,y=a[1]+i+.3,a[2]
    if (x-h.x)^2+(y-h.y)^2<260 and not F.inside(x,y) then
      sprite(draw,x,y,slime[i%3+1],-1.4,0,110+floor(130*fresh))
      if i%4==1 then green[4]=24+16*fresh+3*sin(time*2+i) draw.lamp(x,y,World.z(x,y),green) end
    end
  end
  local t=P.trench
  local pool=F.pool()
  if pool>0 then
    pit[4]=50+30*pool
    for k=1,2 do draw.lamp(t.x+1,t.y+k*1.7,World.z(t.x+1,t.y+2)-6,pit) end
    if math.random()<.5 then G.burst(t.x+.4+math.random()*1.2,t.y+.4+math.random()*(t.h-.8),World.z(t.x+1,t.y+2)-6,1,170,240,80,.7,V.bubble) end
  end
  -- A hero in the trench stands lower, and a body above him covers him.
  local low=F.depth(h.x,h.y)
  if low>0 then
    h.lift=(h.lift or 0)-9*low
    h.shadow=nil
    if F.live and F.above(F.live) then h.depth=h.depth-1.2 end
  end
end
V.bubble={up=26,life=.7,fall=30,size=3}
local function mark(draw,m)
  local f=m and m.omu
  if not f or m.under or not m.links then return end
  if f.count>0 and f.countT>G.time or f.openT>G.time then
    local l=m.links
    local left=f.openT>G.time and 1 or max(0,min(1,(f.countT-G.time)/3))
    local x,y=l[0]+m.fx*.2,l[1]+m.fy*.2
    local e=sprite(draw,x,y,crack[f.openT>G.time and 3 or min(2,f.count)],1.8,max(0,l[2])+10,80+floor(175*left))
    e.z=World.z(l[0],l[1])
    draw.lamp(l[0],l[1],e.z+max(0,l[2])+12,relief)
  end
end
-- Two rows of lights: one at each foot. A foot in the air gives less light.
local foot={255,206,110,30}
local function feet(draw,h,m,time)
  if not m or m.under or not m.links or (m.x-h.x)^2+(m.y-h.y)^2>420 then return end
  local l=m.links
  for i=1,14 do
    local a,b,c=i*3,i*3-3,i*3+3
    if l[a+2]>-2 and l[a+2]<14 then
      local dx,dy=l[b]-l[c],l[b+1]-l[c+1]
      local d=math.sqrt(dx*dx+dy*dy)
      if d>.05 then
        dx,dy=dx/d*.98,dy/d*.98
        for side=-1,1,2 do
          local x,y=l[a]-dy*side,l[a+1]+dx*side
          local step=.5+.5*sin(time*9-i*1.1+side*1.57)
          sprite(draw,x,y,ids.hoard_footlight,-.6,0,130+floor(110*step))
          foot[4]=17+9*step draw.lamp(x,y,World.z(x,y)+2,foot)
        end
      end
    end
  end
end
local function stones(draw,h,time)
  local I=require 'more.hoard.isle'
  feet(draw,h,I.live,time) mark(draw,I.live)
  for i=1,#I.pillars do
    local p=I.pillars[i]
    if p.fall and (p.x-h.x)^2+(p.y-h.y)^2<300 then
      local t=(G.time-p.fall)/.5
      if t<1.6 then
        local e=sprite(draw,p.x,p.y,falling[t<.4 and 1 or t<.8 and 2 or 3],.6,0,t<1 and 255 or floor(255*(1.6-t)/.6))
        e.flip=(p.dx or 0)-(p.dy or 0)<0
      else p.fall=nil end
    elseif p.blows>0 and not p.down then
      for k=1,min(2,p.blows) do sprite(draw,p.x,p.y,crack[k+1],.9,8+k*16,230) end
    end
  end
end
local function isle(draw,h,time)
  local I=require 'more.hoard.isle'
  feet(draw,h,I.live,time) mark(draw,I.live)
  if I.gates.n>0 then
    for i=1,I.gates.n do local q=P.gates[i]
      if (q[1]-h.x)^2+(q[2]-h.y)^2<300 then
        local z=36+sin(time*1.7+i)*1.2
        sprite(draw,q[1],q[2],ids.hoard_paperlamp,1.2,z) draw.lamp(q[1],q[2],World.z(q[1],q[2])+z,gatelight)
      end
    end
  end
  local p=I.paper
  if p.on then
    local e=sprite(draw,p.x,p.y,ids.hoard_paperlamp,.5,p.high+sin(time*1.3)*2) e.shadow=p.high<30 and 1 or nil
    draw.lamp(p.x,p.y,e.z+p.high+6,paperlight)
  end
end

function V.game(game,big)
  G,World,P=game,require 'world',C.P
  -- The rules test has no screen, so it does not draw.
  if not love then return end
  G.on('scene',function(scene,draw)
    if not cells then build(big) end
    local h=G.hero
    props(draw,h)
    if h.y>=C.LAND then
      local l=C.level(P.road)
      if l==1 then shafts(draw,h,scene.time)
      elseif l==2 then wagons(draw,h)
      elseif l==3 then
        local w=require('more.hoard.road').weight
        if C.carry then sprite(draw,h.x,h.y,ids.hoard_weight,.1,36) elseif w.x then sprite(draw,w.x,w.y,ids.hoard_weight,0,0).shadow=1 end
      elseif l==4 then track(draw,h,scene.time)
      elseif C.level(P.lamps)==3 then stones(draw,h,scene.time) end
    elseif h.x<90 and h.y>330 then isle(draw,h,scene.time) end
  end,0.2)
end
return V
