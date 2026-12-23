-- The floors and the walls of The Winterway. A floor repeats after four tiles, and x and y are the place in tiles.
local T={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2

-- The distance from x,y to a line. The pattern repeats, so the line shows on all sides.
local function line(x,y,q)
  local best=9
  for i=-4,4,4 do for j=-4,4,4 do
    local ax,ay=q[1]+i,q[2]+j
    local dx,dy=q[3]-q[1],q[4]-q[2]
    local u=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)))
    best=min(best,(x-ax-dx*u)^2+(y-ay-dy*u)^2)
  end end
  return sqrt(best)
end

function T.floors(kit)
  local tiles,tones,hash,mix,mul,grain=kit.floorTiles,kit.tones,kit.hash,kit.mix,kit.mul,kit.grain
  local function some(n,seed,long)
    local l={}
    for i=1,n do local x,y,a=hash(i,seed,1)*4,hash(i,seed,2)*4,hash(i,seed,3)*2*pi local r=long*(.5+hash(i,seed,4)) l[i]={x,y,x+cos(a)*r,y+sin(a)*r} end
    return l
  end
  local function near(x,y,list) local d=9 for _,q in ipairs(list) do d=min(d,line(x,y,q)) end return d end

  -- The old road: broad stones that many feet wore round. Green copper lies in some joints.
  local cracks=some(13,931,.6)
  tiles('winter_road',function(x,y,gx,gy)
    local row=floor(y*1.5)
    local u=(x+(row%2)*.5+hash(row%6,1,932)*.3)%4
    local col=floor(u)
    local a,b=u%1,y*1.5%1
    local e=min(a,1-a,b/1.5,(1-b)/1.5)
    local r=hash(col,row%6,933)
    if e<.035+.02*grain(x,y) then return r>.62 and mix(0x2f6d62,0x57a48e,hash(gx,gy,3)) or 0x241f27 end
    if near(x,y,cracks)<.014 then return 0x2c2630 end
    local c=mix(0x5b5560,0x77707a,r*.7+grain(x,y)*.3)
    if r>.8 then c=mix(c,0x6a7a72,.45) end
    return e<.08 and mul(c,a<.5 and b<.6 and 1.24 or .82) or mul(c,.9+.2*hash(floor(gx/2),floor(gy/2),7))
  end,2)
  -- The bridge: long slabs of pale stone across the way. A clamp of copper holds each joint.
  local worn=some(17,941,.5)
  tiles('winter_bridge',function(x,y,gx,gy)
    local i=floor(x*1.25)%5
    local u=x*1.25%1
    local v=(y+(i%2)*1)%2
    local e=min(u/1.25,(1-u)/1.25,v,2-v)
    if (v<.16 or v>1.84) and abs(u-.5)<.11 then return (abs(u-.5)<.05) and 0xd99a52 or 0x9a5f34 end
    if e<.03 then return 0x2b2c38 end
    if near(x,y,worn)<.016 then return 0x565766 end
    local r=hash(i,floor((y+(i%2)*1)/2)%2,942)
    local c=mix(0x7b7d8c,0xa3a4b0,r*.6+grain(x,y)*.4)
    return e<.07 and mul(c,(u<.5 and v<1) and 1.2 or .84) or c
  end,2)
  -- The camp of the spider people: dark stone below threads that many legs stretched.
  local thread,loose=some(16,951,1.7),some(12,952,.5)
  local night=tones({0x322c3a,0x3d3646,0x493f52,0x554a5e},953,6,19)
  tiles('winter_silk',function(x,y,gx,gy)
    local d=near(x,y,thread)
    if d<.02 then return hash(gx,gy,4)>.2 and 0xd6cfe2 or 0x9d94ae end
    if near(x,y,loose)<.02 then return 0x8e849e end
    local c=night(x,y,gx,gy)
    return d<.06 and mul(c,.74) or hash(gx%128,gy%64,8)>.99 and 0x8a2c40 or c
  end,2)
  -- The camp of the snake people: warm clay. Their bodies leave long smooth waves in it.
  local clay=tones({0x7c5836,0x8f6740,0xa3784b,0xb58a57},961,5,17)
  tiles('winter_clay',function(x,y,gx,gy)
    local w=y+.26*sin(x*pi)+.1*sin(x*pi*1.5+1)
    local u=w*2%1
    local k=floor(w*2)%8
    local c=clay(x,y,gx,gy)
    if hash(k,3,962)>.5 then
      if u<.12 then return mul(c,.66) elseif u<.24 then return mul(c,1.2) end
      -- The scales of a belly press fine ribs into the wave.
      if u>.3 and u<.8 and (x*9)%1<.24 then return mul(c,.86) end
    end
    return hash(gx%128,gy%64,8)>.985 and 0xd6b27a or c
  end,2)
  -- The place of the Coil Mother: scales of green stone with gold between them.
  tiles('winter_scale',function(x,y,gx,gy)
    local row=floor(y*4)
    local u,v=(x*2+(row%2)*.5)%1-.5,y*4%1
    local best=0
    -- Each scale covers a part of the row behind it.
    local d=sqrt((u/.5)^2+((v)/1.05)^2)
    local own=d<1
    local r,c=own and row or row+1
    local i=floor(x*2+(r%2)*.5)
    local h=hash(i%8,r%16,971)
    if d>.88 and d<1.02 then return h>.5 and 0xe0b24e or 0xa87a30 end
    c=h>.86 and 0xd8b45a or h>.5 and mix(0x2f7a58,0x47986a,grain(x,y)) or mix(0x23604c,0x347a5c,grain(x,y))
    return own and mul(c,1.16-.4*d+.1*best) or mul(c,.72)
  end,2)
end

-- Walls ------------------------------------------------------------------------
-- face(u,v,side,k) gives the colour of a face: u runs from 0 to 31 and v from 0 at the top to 59. roof(x,y) gives the colour of the top.
function T.walls(kit)
  local S,put,world,grain,hash,mix,mul,WH=kit.S,kit.put,kit.world,kit.grain,kit.hash,kit.mix,kit.mul,kit.WH
  local function wall(name,face,roof)
    kit.styles[name]={top=0x504858,whole=function(H,_,variant)
      local h=H*2
      local s=S.new(64,32+h,32,h+16) s.density=2
      for x=0,63 do
        local side,u=x<32 and 1 or 2,x%32
        local ridge=floor(min(x,63-x)/2)
        for y=15-ridge,16+ridge do
          local px,py=world((x-31.5)/2,(y+.5)/2)
          local edge=min(px,py,1-px,1-py)
          put(s,x,y,mul(roof(px,py,x,y),(edge<.05 and .55 or .9)+hash(x,y,3)*.2))
        end
        for v=0,h-1 do
          local c=face(side==1 and u or 31-u,H<WH and v+(WH-H)*2 or v,side,variant or 1)
          local l=side==1 and .98 or .66
          l=l*(v<2 and 1.25 or v<5 and .8 or v>h-7 and .62 or 1)*(.86+hash(u,v,21+side)*.26)
          put(s,x,16+ridge+v,side==2 and mul(c,l,l*1.02,l*1.14) or mul(c,l))
        end
      end
      return s
    end}
  end
  -- Rock in broken blocks. seed changes the blocks, and a and b are its colours.
  local function rock(u,v,seed,a,b)
    local n=v+sin(u*.31+seed)*2.4
    local row=floor(n/10)
    local x=(u+hash(row,seed,1)*17)
    local col=floor(x/11)
    local e=min(x%11,n%10)
    local c=mix(a,b,hash(col,row,seed+2))
    if e<1 then return mul(c,.46) elseif e<2 then return mul(c,1.24) end
    return mul(c,.9+.2*hash(floor(u/3),floor(v/3),seed+5))
  end
  -- 1. The old mine: brown rock with veins of copper. The air made the metal green.
  wall('winter_copper',function(u,v,side,k)
    local vein=abs(v-(k==1 and 14 or k==2 and 40 or 27)-u*(k==2 and -.55 or .5)-sin(u*.5+k)*2.6)
    if vein<1.6 then return hash(u,v,k)>.45 and 0xd98a4a or 0xa85c30 elseif vein<3.4 then return mix(0x2f7a6a,0x62b89a,hash(floor(u/2),floor(v/2),k)) end
    if vein<6+hash(floor(u/3),v,4)*7 and v>vein and hash(u,floor(v/6),k+3)>.72 then return 0x3f8472 end
    if k==3 and u>12 and u<19 then
      -- A prop of the miners.
      return (u==13 or u==18) and 0x2c1c18 or mix(0x6c4a30,0x8a6240,hash(u,floor(v/5),6))
    end
    return rock(u,v,k*7+1,0x4c4046,0x6b5a58)
  end,function(x,y) return mix(0x4b3f45,0x685860,grain(x,y)) end)
  -- 2. Rock behind sheets of silk. The spider people close each draft.
  wall('winter_silkwall',function(u,v,side,k)
    local hem=k==1 and 34+sin(u*.5)*7+hash(u,1,2)*6 or k==2 and 18+sin(u*.33+2)*9+hash(u,2,2)*7 or 46+sin(u*.7)*4+hash(u,3,2)*7
    if v<hem then
      local fold=sin(u*.8+k*1.7+sin(v*.09)*1.5)
      local c=mix(0x8d849c,0xd9d3e4,.5+.5*fold)
      if v>hem-2.5 then return 0xefeaf6 end
      if k==1 and abs(u-16)+abs(v-14)<7 then
        -- The sign of the camp: a red spindle.
        return abs(u-16)+abs(v-14)<5 and (abs(u-16)<1 and 0xf0dca8 or 0xa8283e) or 0x4a1a2a
      end
      return v<3 and mul(c,1.15) or mul(c,.7+.3*min(1,v/14))
    end
    if hash(u,floor(v/9),k+11)>.86 and v<hem+16 then return 0xb9b0c8 end
    return rock(u,v,k*5+2,0x342b3a,0x4b4052)
  end,function(x,y) return mix(0x3a3042,0x6b6078,grain(x*1.6,y*1.6)) end)
  -- 3. Smooth clay with a long snake in relief. Its body goes on from wall to wall.
  wall('winter_coilwall',function(u,v,side,k)
    if v<5 then return v<1 and 0xe8c070 or v>3 and 0x3a2416 or 0xb98a3e end
    local y=24+sin(u/32*2*pi)*7
    local d=abs(v-y)
    if d<6.4 then
      if d>5 then return 0x2c2016 end
      if d<1.6 then return u%4<2 and 0xf0c95a or 0xc89a3a end
      return (u+floor(v))%5<1 and 0x1e5a42 or mix(0x2f8258,0x4fa86e,hash(floor(u/2),floor(v/2),k))
    end
    if k==2 and v>44 and u>6 and u<26 then local w=(u-6)%7 return w<1 and 0x4a2c1a or v<46 and 0xd89a5a or 0x2a1a14 end
    if k==3 and hash(floor(u/6),floor(v/7),9)>.84 then return 0xd8b078 end
    local c=mix(0x8a5c36,0xa87446,hash(floor(u/5),floor((v+sin(u*.4)*2)/6),k+side))
    return v>50 and mul(c,.78) or mul(c,.92+.16*grain(u/9,v/9))
  end,function(x,y) return mix(0x7e5534,0xa67648,grain(x,y)) end)
end
return T
