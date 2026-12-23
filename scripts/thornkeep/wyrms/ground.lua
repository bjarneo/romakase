-- The floors and the walls of The Wyrm Stair: ice over black water, tunnels that a wyrm made smooth, old bones, and the ring of The Ring Hall.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt,atan2=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt,math.atan2

-- The picture in the floor of The Ring Hall -------------------------------------------------
-- It has 16 by 16 tiles, so 16 floors with 4 by 4 tiles each hold it. x and y are tiles from its centre. A wyrm bites its own tail
-- around a star, and small signs fill the outer band. The signs are only lines. They belong to no writing.
A.RING=8
function A.ring(k)
  local hash,mix,mul,lattice=k.hash,k.mix,k.mul,k.lattice
  local stone,fine=lattice(941,9),lattice(942,31)
  local silver,deep,scale,scale2,groove=0x9fe8dc,0x1b2436,0x35506e,0x4a6d8c,0x131a28
  -- A curved band: the radius of the body at the angle a. It breathes a little, so the wyrm looks alive.
  local function body(a) return 5.35+.16*sin(a*8) end
  local HEAD=pi/2                 -- The head lies at the lower end of the picture on the screen.
  return function(x,y,gx,gy)
    -- p goes to the right on the screen and q goes down.
    local p,q=(x-y)/1.41421,(x+y)/1.41421
    local d,a=sqrt(x*x+y*y),atan2(q,p)
    local v=stone(x%4,y%4)*.6+fine(x%4,y%4)*.4
    local base=mix(0x3b4660,0x5e6d88,v)
    -- Slabs in rings, with joints that move from ring to ring.
    local row=floor(d/1.12)
    local n=max(6,row*6)
    local joint=(a/pi/2*n+row*.37)%1
    if d%1.12<.07 or joint<.05*n/max(6,n) and d>1 then base=mul(base,.62) else base=mul(base,.9+.2*hash(floor(a/pi/2*n+row*.37),row,943)) end
    if d>7.86 then return mul(mix(0x39435a,0x56647e,v),abs(d-7.92)<.05 and .55 or 1) end
    -- The outer band with its signs.
    if d>6.72 then
      if d<6.84 or d>7.74 then return mix(silver,0x5fa7a4,v*.8) end
      local s=a/pi/2*40
      local i,u=floor(s),(s%1)-.5
      local w=(d-7.29)/.36
      local kind=floor(hash(i,1,944)*5)
      local on=abs(u)<.09 and abs(w)<.9
      if kind==0 then on=on or abs(u-w*.3)<.09 and w>-.1 and w<.9 elseif kind==1 then on=on or abs(abs(u)-(.36-abs(w)*.36))<.08
      elseif kind==2 then on=on or abs(w-u*1.6)<.2 and abs(u)<.36 elseif kind==3 then on=abs(abs(u)-.22)<.08 and abs(w)<.8 or abs(w)<.16 and abs(u)<.24
      else on=on or abs(w+.5)<.16 and abs(u)<.32 end
      return on and mul(silver,.78+.3*v) or mul(deep,.9+.4*v)
    end
    -- The wyrm. The tail starts in the mouth, becomes thicker and comes back to the head.
    local r=body(a)
    local far=(HEAD-a)/(pi*2)%1       -- 0 behind the head, and 1 at the tip of the tail.
    local wide=.86*min(1,.16+(1-far)*1.5)
    if far<.06 then wide=.72+far*2.4 end
    local e=(d-r)/wide
    if abs(e)<1 and far<.985 then
      local back=abs(e)
      if back>.88 then return groove end
      -- Rows of scales, with a line of bright metal along the belly.
      if e<-.52 then return (far*96)%1<.16 and mul(silver,.5) or mul(silver,.72+.25*v) end
      local t=far*74
      local c=((t+floor((e+1)*3)*.5)%1)
      local l=(e+1)*3%1
      local s=c*c+l*l<.34 and scale2 or scale
      if e>.6 then s=(t%2<1) and mul(silver,.6) or scale end
      return mul(s,(1.12-back*.36)*(.86+.26*v))
    end
    -- The head: a wedge with jaws around the tail.
    local hp,hq=p-.34,q-5.35
    if hp>-1.15 and hp<1.25 then
      local u=(hp+1.15)/2.4
      local w=.98*sqrt(max(0,sin(min(1,u*1.06)*pi*.86+.22)))
      if abs(hq)<w then
        if abs(hq)>w-.1 then return groove end
        local gap=.1+.34*max(0,.55-u)
        if u<.56 and abs(hq+.02)<gap then return abs(hq)>gap-.12 and floor(hp*7)%2==0 and 0xe8f2ec or 0x5e2036 end
        if (hp-.42)^2+(hq+.42)^2<.034 then return 0xffc24a end
        if (hp-.42)^2+(hq+.42)^2<.075 then return groove end
        return mul(mix(scale2,silver,.16+.2*u),.86+.3*v)
      end
    end
    if hp>1 and hp<2.5 and abs(abs(hq)-.62-(hp-1)*.42)<.15*(2.5-hp)/1.5+.03 then return mul(silver,.9) end
    -- The star in the middle, with a spiral around its heart.
    if d<4.02 and d>3.9 or d>4.34 and d<4.42 then return mul(silver,.7+.2*v) end
    if d<3.9 then
      local t=(a/pi*4)%1-.5
      local reach=3.7*(1-abs(t)*1.72)
      local long=floor(a/pi*4)%2==0 and 1 or .7
      if d<reach*long and d>1.24 then
        if d>reach*long-.12 or abs(t)<.02 then return mul(silver,.92) end
        return t<0 and mul(0x46618a,.8+.34*v) or mul(0x2a3a5a,.8+.34*v)
      end
      if d<1.24 then
        if d>1.12 then return silver end
        local s=(a/pi/2+d*1.35)%1
        return s<.3 and mul(silver,.95) or mul(deep,.9+.5*v)
      end
    end
    return base
  end
end

function A.floors(k)
  local texture,tiles,tones,lattice,cracks,pebbles,scatter,hash,mix,mul,N=k.texture,k.tiles,k.tones,k.lattice,k.cracks,k.pebbles,k.scatter,k.hash,k.mix,k.mul,k.N
  -- Black ice. The hero looks into deep water. Old cracks are white, and air stands in the ice as small rings.
  local n1,n2=lattice(911,5),lattice(912,17)
  local t=texture(function(x,y,gx,gy)
    local v=n1(x,y)*.7+n2(x,y)*.3
    local c=mix(0x28506e,0x5594b2,v*v*1.3)
    -- A soft light from above lies in bands.
    local s=sin((x-y)*1.57+n1(y,x)*2.4)
    if s>.74 then c=mix(c,0x8cc6da,(s-.74)*1.9) end
    -- Thin snow lies on it in patches, so it reads as a floor.
    local d=n2(y+31,x+7)*.6+n1(x+50,y)*.4
    if d>.6 and hash(gx,gy,917)<(d-.6)*4.2 then c=mix(c,0xd8eef6,.62) end
    return mul(c,.94+hash(gx,gy,913)*.12)
  end)
  cracks(t,914,13,0x93c8da) cracks(t,915,9,0xdaf2f8)
  scatter(t,916,26,function(x,y,r) local c=r>.5 and 0x5d9db4 or 0x3f7690 t.set(x,y,c) t.set(x+1,y,c) if r>.7 then t.set(x-1,y+1,c) t.set(x+2,y+1,c) t.set(x,y+2,c) t.set(x+1,y+2,c) end end)
  tiles('f_blackice',t,true)
  -- White ice is thin. It is full of cracks, and the dark water shows in them.
  local pts,count={},7
  for i=0,count*count-1 do pts[i]={i%count+.5+(hash(i,1,921)-.5)*.95,floor(i/count)+.5+(hash(i,2,921)-.5)*.95,hash(i,3,921)} end
  local fine=lattice(922,24)
  t=texture(function(x,y,gx,gy)
    local a,b,r=9,9,0
    local u,v=x*count/N,y*count/N
    local cx,cy=floor(u),floor(v)
    for j=-1,1 do for i=-1,1 do
      local p=pts[(cx+i)%count+(cy+j)%count*count]
      local dx,dy=u-(p[1]+floor((cx+i)/count)*count),v-(p[2]+floor((cy+j)/count)*count)
      local d=sqrt(dx*dx+dy*dy)
      if d<a then b,a,r=a,d,p[3] elseif d<b then b=d end
    end end
    local e=b-a+(fine(x,y)-.5)*.1
    if e<.045 then return mix(0x5f9ab4,0x86bcd0,hash(gx,gy,923)) end
    local c=mix(0xcfe8f1,0xf8feff,r*.6+fine(x,y)*.4)
    if e<.13 then c=mix(c,0xa9d2e2,.6) end
    return mul(c,.95+hash(gx,gy,924)*.08)
  end)
  tiles('f_whiteice',t,true)
  -- A wyrm went through the tunnels for a thousand years. The stone is smooth, and its scales left long lines.
  local wave,grain=lattice(931,4),lattice(932,20)
  t=texture(function(x,y,gx,gy)
    local w=wave(x,y)
    local v=w*.55+grain(x,y)*.45
    local line=(w*5.4+(x+y)*.5)%1
    local c=mix(0x46566e,0x7f94ad,v)
    if line<.07 then c=mul(c,.68) elseif line<.15 then c=mul(c,1.18) end
    if v>.68 then c=mix(c,0xc2dcea,(v-.68)*1.7) end
    return mul(c,.92+hash(gx,gy,933)*.14)
  end)
  pebbles(t,934,10,0xaec4d6,0x323e52)
  tiles('f_tunnelfloor',t,true)
  -- Grey silt with splinters of bones.
  local soil=tones({0x3f3a48,0x4d4653,0x5c5360,0x6c616a,0x7d7074},951,6,21)
  t=texture(function(x,y,gx,gy) return soil(x,y,gx,gy) end)
  cracks(t,952,16,0x2e2937)
  scatter(t,953,46,function(x,y,r,i)
    local s=hash(i,4,953)>.5 and 1 or -1
    for j=0,2+floor(r*5) do local px,py=x+j*s,y+floor(j*.5) t.set(px,py,mix(0xe8dcc0,0xb9a98e,hash(i,j,954))) t.set(px,py+1,0x2c2734) end
  end)
  pebbles(t,955,22,0xcabfa8,0x35303f)
  tiles('f_bonefloor',t,true)
  -- The floor of the hall around the ring.
  local m1,m2=lattice(961,7),lattice(962,25)
  local function floorTiles(name,fn) tiles('f_'..name,texture(function(x,y,gx,gy) return mul(fn(x%4,y%4,gx,gy),.92+hash(gx,gy,211)*.14) end),true) end
  floorTiles('ringfloor',function(x,y,gx,gy)
    local v=m1(x,y)*.55+m2(x,y)*.45
    local c=mix(0x39435a,0x5a6880,v)
    local u,w=x%2,(y+floor(x/2)%2)%2
    if min(u,w)<.06 then return mul(c,.55) end
    if min(u,w)<.13 then return mul(c,1.2) end
    return mul(c,.9+.22*hash(floor(x/2),floor((y+floor(x/2)%2)/2),963))
  end)
  local ring=A.ring(k)
  for j=0,3 do for i=0,3 do floorTiles('ringfloor'..(j*4+i+1),function(x,y,gx,gy) return ring(i*4+x-8,j*4+y-8,gx,gy) end) end end
end

function A.walls(k)
  local styles,hash,mix,mul,WH=k.styles,k.hash,k.mix,k.mul,k.WH
  -- Smooth rock with the lines of scales, and ice that ran down from the edge.
  styles.tunnelwall={face=function(u,v,side)
    local x=side==1 and u or u+16
    local line=(v+2.2*sin(x*.39+1)+1.1*sin(x*.93))/5.2
    local e=line%1
    local c=mix(0x3c4b63,0x6f86a1,hash(floor(line),side,971)*.6+hash(u,v,972)*.25)
    if e<.2 then c=mul(c,.66) elseif e<.42 then c=mul(c,1.2) end
    local run=4+6*hash(floor(x/3),1,973)
    if v<run then c=mix(c,0xcfeaf5,.75-v/run*.5) end
    if v>=WH-3 then c=mul(c,.7) end
    return c
  end,top=0x8fa8bf}
end
return A
