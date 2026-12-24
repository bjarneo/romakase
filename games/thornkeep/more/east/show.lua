-- What the scene draws for the pack: the ring of beans, the shadow of the hero near an ushi-oni, the light of the horn, the tears of
-- the old tree, the light of the umbrellas and the glow of the open market.
local V={}
local C=require 'more.east.core'
local sin,cos,pi,min,max,floor,abs,sqrt=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.abs,math.sqrt
local G,World,pic
local function sprite(draw,x,y,id,depth,lift,alpha)
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.lift,e.alpha=x,y,World.z(x,y),id,x+y+depth,lift,alpha
  draw.push(e)
  return e
end
local J,U,X,T
local bean={214,46,40,22}
local function beans(draw,h)
  for i=1,#J.coffins do
    local c=J.coffins[i]
    if c.beans and C.far(c,h)<260 then
      local n=min(30,floor((G.time-(c.beanT or -9))*46))
      for k=0,n-1 do
        local a=k*pi/15
        local r=1.72+.13*sin(k*2.4)
        sprite(draw,c.x+cos(a)*r,c.y+sin(a)*r,pic.bean[k%3+1],-1.4,0)
      end
    end
  end
end
-- The head of the shadow. The long shadow lies on the ground from the feet to it.
local function shadow(draw,h)
  if h.shade or h.wings or h.mount then return end
  local near
  for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='ushi_oni' and not m.dead and m.side=='foe' and (m.x-h.x)^2+(m.y-h.y)^2<81 then near=m break end end
  if not near then return end
  local s=C.shadow(near)
  local on=near.deed and near.deed.row.id=='tongue' and near.deed.marks[1] and G.inMark(near.deed.marks[1],s.x,s.y,.22)
  for k=1,6 do
    local u=k/6
    local e=sprite(draw,h.x+(s.x-h.x)*u,h.y+(s.y-h.y)*u,pic.shade[k==6 and 2 or 1],-2.6,0,on and 210+floor(40*sin(G.time*20)) or 150)
    if on then e.tint=V.hot end
  end
end
V.hot={255,96,72}
-- The light of an umbrella hangs at its paper and not at the ground below it.
local glow={255,206,132,58}
local function paper(draw)
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.hold=='float' and (m.hop or 0)>8 and not m.dead and (m.mob=='karakasa' or m.mob=='karakasa_friend') then draw.lamp(m.x,m.y,m.z+m.hop+22,glow) end
  end
end
local function market(draw,h,time)
  if not T.open or (T.P.x-h.x)^2+(T.P.y-h.y)^2>700 then return end
  -- Sparks and warm air over the square.
  for k=1,#T.P.lamps do
    local q=T.P.lamps[k]
    local e=sprite(draw,q[1]+.5,q[2]+.5,pic.glow,.6,30+1.5*sin(time*1.3+k),70+floor(20*sin(time*2.1+k*2)))
    e.scale=1+.06*sin(time*3+k)
  end
end
function V.game(game)
  G,World=game,C.World
  J,T=require 'more.east.jiangshi',require 'more.east.market'
  if not love then return end
  G.on('scene',function(scene,draw)
    if not pic then
      local ids=require('render').sprites
      pic={bean={ids.east_bean_1,ids.east_bean_2,ids.east_bean_3},shade={ids.east_shade_1,ids.east_shade_2},glow=ids.east_glow}
    end
    local h=G.hero
    beans(draw,h) shadow(draw,h) paper(draw)
    if h.y<C.LAND then market(draw,h,scene.time) end
  end,.1)
end
return V
