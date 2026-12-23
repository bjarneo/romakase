-- What the scene draws for the road: the waterfall, the gaze of a Deep Eye, the spark on a copper rod and the mist in the gorge.
local C=require 'more.winterway.core'
local B=require 'more.winterway.beasts'
local V={}
local floor,min,max,sin,cos,sqrt=math.floor,math.min,math.max,math.sin,math.cos,math.sqrt
function V.game(G)
  -- The rules test has no renderer.
  if not love then return end
  local R=require 'render'
  local World,D,P=C.World,C.D,C.P
  local falls={}
  local now=0
  local corner={} for i=0,15 do corner[i]=0 end
  -- Each tile shows the same water, moved by its place, so that no seam runs through the fall. At both ends the water gets thin.
  local function water(x,y,seed,from,to)
    local ids=R.sprites
    if not falls[1] then for i=0,5 do falls[i+1]=ids['winter_fall_'..i] end end
    local id=falls[floor(now*13)%6+1]
    if from==to then return R.sprite(id,x,y+40,240,246,255,255) end
    local s=R.S[id]
    x,y=x-s.ox,y+40-s.oy
    for k=0,7 do
      corner[0],corner[1],corner[2],corner[3]=x+k*4,y,k*4,0
      corner[4],corner[5],corner[6],corner[7]=x+k*4+4,y,k*4+4,0
      corner[8],corner[9],corner[10],corner[11]=x+k*4+4,y+s.h,k*4+4,s.h
      corner[12],corner[13],corner[14],corner[15]=x+k*4,y+s.h,k*4,s.h
      local t=(from+(to-from)*k/7+sin(now*2.3+k*2.1)*.12)
      R.patch(id,corner,240,246,255,floor(255*max(0,min(1,t))))
    end
  end
  R.stirs.winter_fall=function(x,y,seed) water(x,y,seed,1,1) end
  R.stirs.winter_fall_l=function(x,y,seed) water(x,y,seed,-.2,1) end
  R.stirs.winter_fall_r=function(x,y,seed) water(x,y,seed,1,-.25) end
  -- A band of light between two places on the screen, soft at both sides. w1 and w2 are half of its width at its ends.
  local function band(x1,y1,x2,y2,w1,w2,r,g,b,a)
    local id=R.sprites.halo
    local s=R.S[id]
    local dx,dy=x2-x1,y2-y1
    local l=max(.01,sqrt(dx*dx+dy*dy))
    dx,dy=dx/l,dy/l
    local m=s.w/2
    corner[0],corner[1],corner[2],corner[3]=x1-dy*w1,y1+dx*w1,m,0
    corner[4],corner[5],corner[6],corner[7]=x2-dy*w2,y2+dx*w2,m,0
    corner[8],corner[9],corner[10],corner[11]=x2+dy*w2,y2-dx*w2,m,s.h
    corner[12],corner[13],corner[14],corner[15]=x1+dy*w1,y1-dx*w1,m,s.h
    R.patch(id,corner,r,g,b,a)
  end
  local function glow(scene,ox,oy)
    local ids=R.sprites
    for i=1,#B.eyes do
      local m=B.eyes[i]
      if m.gazeT then
        local x,y=(m.x-m.y)*16+ox,(m.x+m.y)*8-m.z-20+oy
        local ex,ey=m.x+m.fx*m.far,m.y+m.fy*m.far
        local tx,ty=(ex-ey)*16+ox,(ex+ey)*8-World.z(ex,ey)-12+oy
        -- An eye that looks away from the player hides the start of its gaze with its body.
        local back=max(0,-(m.fx+m.fy)*.7)
        x,y=x+(m.fx-m.fy)*(5+back*8),y+(m.fx+m.fy)*(2.5+back*11)
        local k=min(1,(B.GAZE-m.gazeT)*6,m.gazeT*5)
        local beat=.85+.15*sin(now*24)
        -- The last part gets narrow, so the light has no hard edge.
        local l=max(1,sqrt((tx-x)^2+(ty-y)^2))
        local q=max(.3,1-16/l)
        local nx,ny=x+(tx-x)*q,y+(ty-y)*q
        band(x,y,nx,ny,4*beat,10,150,70,255,floor(150*k)) band(nx,ny,tx,ty,10,2,150,70,255,floor(150*k))
        band(x,y,nx,ny,2.2,5*beat,214,160,255,floor(210*k)) band(nx,ny,tx,ty,5*beat,1,214,160,255,floor(210*k))
        band(x,y,tx,ty,1,1.6,255,244,255,floor(255*k))
        R.sprite(ids.halo,x,y,190,120,255,floor(230*k*(1-back*.45)),false,.9*beat) R.sprite(ids.halo,tx,ty,190,120,255,floor(220*k),false,1.5*beat)
        -- Drops of mana run back to the eye.
        for j=0,4 do local t=(now*1.7+j*.2)%1 R.sprite(ids.halo,tx+(x-tx)*t,ty+(y-ty)*t+sin(t*9+j)*3,150,200,255,floor(200*k),false,.22) end
      end
    end
    local s=B.spark
    if s then
      local x,y=(s.x-s.y)*16+ox,(s.x+s.y)*8-World.z(s.x,s.y)+oy
      local k=s.t/.7
      R.sprite(ids.halo,x,y-46,255,236,150,floor(255*k),false,1.6) R.sprite(ids.halo,x,y-4,200,220,255,floor(170*k),false,2)
      -- The bolt runs down the rod in jumps.
      local px,py=x,y-46
      for j=1,6 do
        local qx,qy=x+(j<6 and sin(floor(now*22)*7.3+j*2.9)*5 or 0),y-46+j*7.4
        band(px,py,qx,qy,2.4,2.4,190,214,255,floor(255*k)) band(px,py,qx,qy,.9,.9,255,255,255,floor(255*k))
        px,py=qx,qy
      end
    end
  end
  local lens={176,120,255,60}
  -- Mist rises from the dark where the water is lost.
  local mist={}
  for i=1,min(6,#P.fall) do mist[i]={x=0,y=0,z=0,sprite=R.sprites.halo,tint={196,222,244},alpha=0,scale=1,seed=i*.37,at=P.fall[(i-1)%#P.fall+1]} end
  G.on('scene',function(scene,draw)
    if G.hero.y<D.LAND then return end
    now=G.time
    if C.level(G.hero)==3 then
      for i=1,#mist do
        local e=mist[i]
        local t=(now*.13+e.seed)%1
        e.x,e.y=e.at[1]+.5+sin(now*.3+i)*.5,e.at[2]+2.6+t*1.6
        e.z=-14+t*46
        e.scale,e.alpha=2.4+t*2.8,floor(150*sin(t*3.1416))
        draw.push(e)
      end
    end
    if #B.eyes>0 or B.spark then scene.glows[#scene.glows+1]=glow end
    for i=1,#B.eyes do local m=B.eyes[i] if m.gazeT then lens[4]=60+8*sin(now*9) draw.lamp(m.x+m.fx*2,m.y+m.fy*2,m.z+8,lens) end end
  end)
end
return V
