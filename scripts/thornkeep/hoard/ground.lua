-- The floors and the wall of the Gold Road.
local A={}
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt

function A.floors(k)
  local hash,mix,mul,grain=k.hash,k.mix,k.mul,k.grain
  -- Fine pixels need the function texture. An older art script draws the same floor with large pixels.
  local function fine(name,fn)
    if k.texture then k.tiles('f_'..name,k.texture(function(x,y,gx,gy) return mul(fn(x,y,gx,gy),.84+hash(gx,gy,211)*.17+grain(x,y)*.15) end,2),true)
    else k.floorTiles(name,fn) end
  end
  -- Dark slabs that the dwarfs cut by hand. A thin line of bronze runs through each second joint.
  local function slab(x,y)
    local row=floor(y)
    local ox=row%2*.5
    local u,v=(x+ox)%1,y%1
    local id=hash(floor(x+ox)%4,row%4,1601)
    local e=min(u,1-u,v,1-v)
    if v<.045 and row%2==0 then return hash(floor(x*18),row%4,1602)>.22 and 0xb98236 or 0x5c4022 end
    if e<.035+(grain(x*2,y*2)-.5)*.03 then return 0x201a22 end
    local c=mix(0x4b434e,0x6a606a,id*.6+grain(x,y)*.4)
    if e<.075 then c=(u<.5 or v<.5) and mul(c,1.2) or mul(c,.76) end
    -- The marks of the chisel.
    if (floor(u*30+v*13))%7==0 and id>.45 then c=mul(c,.88) end
    if id>.86 and abs(u-.5+(v-.5)*.6+(grain(y,x)-.5)*.4)<.018 then return 0x2c2430 end
    return c
  end
  fine('delve',slab)
  -- A border of gold bands. Sharp signs of the masons stand between them.
  fine('delvegold',function(x,y)
    local u,v=x%1,y%1
    local e=min(u,1-u,v,1-v)
    if e<.03 then return 0x1e1720 end
    if e>.09 and e<.17 then return hash(floor(x*9),floor(y*9),1603)>.16 and (u+v<1 and 0xe8b548 or 0xb07a28) or 0x6a4a22 end
    if e>.17 and e<.2 then return 0x2a2028 end
    local p,q=u-.5,v-.5
    local i=(floor(x)+floor(y)*3)%4
    local on
    if i==0 then on=abs(abs(p)+abs(q)-.17)<.028 or abs(p)<.022 and abs(q)<.2
    elseif i==1 then on=abs(p+q)<.03 and abs(p-q)<.3 or abs(p-q-.12)<.03 and abs(p+q)<.16
    elseif i==2 then on=abs(p)<.025 and abs(q)<.22 or abs(q+.1-abs(p))<.03 and abs(p)<.16
    else on=abs(q)<.025 and abs(p)<.22 or abs(p-.1)<.025 and abs(q)<.16 end
    if on then return 0xd09a3c end
    return mix(0x463c48,0x5e5460,grain(x,y))
  end)
  -- Rails on dark gravel. along and side are the places on the tile along the way and across it.
  local STEEL,SHADE=0xb9c2d0,0x3a3238
  local function bed(x,y) return hash(floor(x*14),floor(y*14),1604)>.8 and 0x6a6068 or mix(0x37303a,0x4e4650,grain(x*1.6,y*1.6)) end
  local function rail(along,side,x,y)
    for _,p in ipairs{.27,.73} do
      local d=side-p
      if abs(d)<.034 then return d<0 and STEEL or 0x7d8696 end
      if d>0 and d<.075 then return SHADE end
    end
    local t=along*3%1
    if side>.1 and side<.9 and t>.22 and t<.62 then
      if t<.28 then return 0x8a6240 elseif t>.57 then return 0x33241c end
      return mix(0x5a3f2b,0x76533a,hash(floor(along*3)+floor(x)*3,floor(side*9)+floor(y)*5,1605))
    end
    return bed(x,y)
  end
  fine('rail_x',function(x,y) return rail(x%1,y%1,x,y) end)
  fine('rail_y',function(x,y) return rail(y%1,x%1,x,y) end)
  -- Corners. The name holds the two sides that the rails leave by: e is +x, w is -x, s is +y and n is -y.
  local function corner(cx,cy)
    return function(x,y)
      local u,v=x%1-cx,y%1-cy
      local d=sqrt(u*u+v*v)
      local a=math.atan2(abs(v),abs(u))/(math.pi/2)
      for _,p in ipairs{.27,.73} do local e=d-p if abs(e)<.036 then return e<0 and STEEL or 0x7d8696 elseif e>0 and e<.08 then return SHADE end end
      local t=(a*2+.15)%1
      if d>.1 and d<.92 and t>.3 and t<.62 then return t<.36 and 0x8a6240 or t>.57 and 0x33241c or 0x66482f end
      return bed(x,y)
    end
  end
  fine('rail_es',corner(1,1)) fine('rail_ws',corner(0,1)) fine('rail_en',corner(1,0)) fine('rail_wn',corner(0,0))
end

-- Dressed stone with a band of gold below its cap.
function A.walls(k)
  local hash,mix,mul=k.hash,k.mix,k.mul
  local face=k.brickwork(0x4a424e,0x685e6a,0x231c26,8,7)
  k.styles.delvewall={face=function(u,v,side)
    if v==5 or v==9 then return hash(u,side,1611)>.2 and 0xc8923a or 0x6e4e24 end
    if v>5 and v<9 then
      local a=(u+side*3)%8
      return (v==6 and (a==1 or a==5) or v==7 and (a==2 or a==4 or a==6) or v==8 and a==3) and 0xb07a2c or 0x2c242e
    end
    return face(u,v,side)
  end,top=0x5e5460}
end
return A
