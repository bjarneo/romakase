-- The floors and the walls of The Sunken Court and of the maze, and the floor of the drum ring.
local A={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
-- A line of waves that roll to the right, as on the walls of old palaces. u counts from 0 to 1 for one wave, and v from 0 at the top to 1.
local function wave(u,v)
  u=u%1
  local dx,dy=(u-.52)*1.15,v-.46
  local d=sqrt(dx*dx+dy*dy)
  local a=math.atan2(dy,dx)
  if d<.36 then
    -- A spiral with one and a half turns.
    local t=(d-.05)/.36-((a+pi)/(2*pi))*.42
    return (t*2.35)%1<.5 and d>.06
  end
  -- The crest falls into the next wave.
  return v>.72-.22*sin(u*2*pi+.6)
end
-- The key pattern: one line that turns back and forth. The grid has 8 by 6 cells.
local key={'11111111','10000001','10111101','10100101','10110101','00010101'}
local function meander(u,v) local x,y=floor(u%1*8)+1,floor(v*6)+1 return y>=1 and y<=6 and key[y]:sub(x,x)=='1' end
A.wave,A.meander=wave,meander

function A.floors(k)
  local hash,mix,mul,grain=k.hash,k.mix,k.mul,k.grain
  local function fine(name,fn)
    if k.texture then k.tiles('f_'..name,k.texture(function(x,y,gx,gy) return mul(fn(x,y,gx,gy),.86+hash(gx,gy,231)*.15+grain(x,y)*.14) end,2),true)
    else k.floorTiles(name,fn) end
  end
  -- Pale slabs with red joints. Feet and water took the corners.
  local function pave(x,y)
    local k0=floor(y)
    local u,v=(x+k0%2*.5)%1,y%1
    local id=hash(floor(x+k0%2*.5)%4,k0%4,2201)
    local e=min(u,1-u,v,1-v)
    if e<.03+(grain(x*2,y*2)-.5)*.03 then return hash(floor(x*20),floor(y*20),2202)>.6 and 0x8a4434 or 0x6a4a3c end
    local c=mix(0xa89a80,0xc8bb9c,id*.55+grain(x,y)*.45)
    if e<.07 then c=(u<.5 and v>.5 or v<.5 and u<v) and mul(c,1.1) or mul(c,.86) end
    -- Cracks run through a part of the slabs.
    if id>.7 and abs(u-.5+(v-.5)*.8+(grain(y*1.3,x*1.3)-.5)*.7)<.014 then return 0x7a6a56 end
    if id<.16 and u+v<.42+grain(x*2,y)*.2 then return mix(0x8a7458,0x9c8564,grain(x*3,y*3)) end
    return c
  end
  fine('courtpave',pave)
  fine('courtband',function(x,y)
    local u,v=x%1,y%1
    local e=min(u,1-u,v,1-v)
    if e<.04 then return 0x5a3a30 end
    if e<.11 then return hash(floor(x*12),floor(y*12),2203)>.12 and 0xa8432e or 0x8a6a54 end
    if e<.14 then return 0xd8c8a2 end
    -- A flower with eight leaves in the middle of each tile.
    local p,q=u-.5,v-.5
    local d,a=sqrt(p*p+q*q),math.atan2(q,p)
    if d<.06 then return 0xd8a03a end
    if d<.13+.13*abs(cos(a*4)) then return hash(floor(x*14),floor(y*14),2204)>.1 and (cos(a*4)>0 and 0x3f6a8c or 0x4c7a9a) or 0x9a8c74 end
    if d>.3 and d<.33 then return 0xa8432e end
    return mix(0xc4b592,0xd6c8a6,grain(x,y))
  end)
  -- Grey stones that hands put into the ground without a plan. The maze has the same floor in each hall.
  fine('mazepave',function(x,y)
    local sx,sy=x*2,y*2
    local k0=floor(sy)
    local ox=(k0%2)*.5+hash(k0%8,3,2205)*.3
    local u,v=(sx+ox)%1,sy%1
    local id=hash(floor(sx+ox)%8,k0%8,2206)
    local e=min(u,1-u,v,1-v)
    if e<.06+(grain(x*3,y*3)-.5)*.05 then return 0x26222c end
    local c=mix(0x4a4650,0x6c6670,id*.6+grain(x,y)*.4)
    if e<.12 then c=(u<.5 or v<.5) and mul(c,1.16) or mul(c,.78) end
    -- The scratches of hooves.
    if id>.86 and abs((u-.5)*.9-(v-.5)*.5)<.04 and abs(v-.5)<.3 then return 0x34303a end
    return c
  end)
  -- Earth that many feet made hard, with ash in the marks of the heels.
  fine('duelring',function(x,y,gx,gy)
    local g=grain(x*.8,y*.8)
    local c=mix(0x8a6a48,0xa9855c,g)
    local a=(x*.7+y*.7)%1
    local arc=abs(sin((x*x+y*y)*.35+grain(x,y)*2.2))
    if arc<.05 and g>.42 then c=mul(c,.8) elseif arc<.1 and g>.42 then c=mul(c,1.12) end
    if hash(gx,gy,2207)>.965 then c=0x6a5038 elseif hash(gx,gy,2208)>.975 then c=0xc8a87c end
    if a<.02 and g>.62 then c=0x74583c end
    return c
  end)
end

function A.walls(k)
  local hash,mix,mul,WH,S=k.hash,k.mix,k.mul,k.WH,k.S
  -- The colours of one point of a painted wall. u goes from 0 to 1 along the wall and v from 0 at the top to 1.
  local function fresco(u,v,r,r2)
    if v<.1 then
      local d=(u*4%1-.5)^2*2+((v-.05)/.1)^2*.9
      return d<.17 and 0xe8dcb8 or 0x9c3426
    elseif v<.13 then return 0x2e2430
    elseif v<.36 then
      local w=(v-.13)/.23
      if w<.07 or w>.93 then return 0xd8a03a end
      return wave(u*2,(w-.07)/.86) and 0x33648a or 0xe6d9b6
    elseif v<.39 then return 0x2e2430
    elseif v<.76 then
      -- Lilies stand on the plaster. The plaster fell off in some places.
      local p=u*2%1-.5
      local h=(.76-v)/.37
      if r2>.9 and r>.25 then return mix(0x8a745c,0x9c866a,r) end
      if abs(p+sin(h*4)*.05)<.035 and h<.72 then return 0x5a7a4a end
      if h>.6 and h<.95 then local q=(h-.6)/.35 local s=abs(p+sin(h*4)*.05) if abs(s-q*q*.24)<.05 or s<.04 then return 0xb8452e end end
      if h<.3 and abs(abs(p)-h*.5)<.04 then return 0x5a7a4a end
      return mix(0xd6c69c,0xe4d6b0,r)
    elseif v<.79 then return 0x2e2430
    end
    return mix(0x8c3024,0xa43c2a,r)
  end
  -- The large pixels are for low walls, and the whole wall has fine ones.
  local function wall(paint,top,cap)
    local H=WH
    return {face=function(u,v,side) return paint((u+.5)/16,(v+.5)/H,hash(u,v,side),hash(floor(u/3),floor(v/3),side+4)) end,top=top,block=function(Sheet,put)
      local s=Sheet.new(64,32+H*2,32,H*2+16) s.density=2
      for x=0,63 do
        local side=x<32 and 1 or 2
        local u=x%32
        local ridge=floor(min(x,63-x)/2)
        for y=15-ridge,16+ridge do
          local px,py=(x-31.5)/32,(y+.5-16)/16
          local a,b=(px+py)/2+.5,(py-px)/2+.5
          local d=min(a,b,1-a,1-b)
          local r=hash(x,y,2211)
          local l=.74+r*.3
          if d<.06 then l=l*((a>.9 or b>.9) and .8 or 1.18) end
          put(s,x,y,cap and cap(a,b,r) or mul(top,l))
        end
        for v=0,H*2-1 do
          local c=paint((u+.5)/32,(v+.5)/(H*2),hash(u,v,side+2211),hash(floor(u/5),floor(v/5),side+2212))
          local light=(side==1 and 1 or .7)*(v<2 and 1.25 or v>H*2-5 and .62 or 1)
          if u==0 and side==2 then light=light*1.1 end
          put(s,x,16+ridge+v,mul(c,light*(.86+hash(u,v,2213)*.24)))
        end
      end
      return s
    end}
  end
  k.styles.frescowall=wall(fresco,0xb8a88a)
  -- The wall of the maze: tall stones without paint, and one line that turns back into itself.
  local function maze(u,v,r,r2)
    if v<.06 then return 0x7a7280 end
    if v>.16 and v<.4 then
      local w=(v-.16)/.24
      if w<.06 or w>.94 then return 0x2a2430 end
      return meander(u,(w-.06)/.88) and 0x9a8a78 or 0x332c3a
    end
    local row=v<.16 and 0 or v<.7 and 1 or 2
    local y0,y1=({.06,.4,.7})[row+1],({.16,.7,1})[row+1]
    local q=(u+(row%2)*.5)%1
    local e=min(q,1-q)
    if e<.03 or v-y0<.02 then return 0x221d28 end
    local c=mix(0x524a58,0x6e6672,hash(row,floor(u+(row%2)*.5),2214)*.5+r*.35)
    if e<.07 then c=mul(c,q<.5 and 1.2 or .78) end
    if y1-v<.03 then c=mul(c,.75) end
    -- Long scratches of horns.
    if row==1 and abs((v-.4)-(u-.2)*.42-.03)<.012 and u>.2 and u<.75 then return 0xa89a88 end
    if r2>.93 then c=mix(c,0x5a6a44,.4) end
    return c
  end
  k.styles.mazewall=wall(maze,0x6a6270)
end
return A
