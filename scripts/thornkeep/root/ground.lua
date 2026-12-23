-- The ground of The Hollow Root: earth between living roots, golden sap that flows, shallow sap that holds the feet, and dead white wood.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt

-- The lines of roots that cross a floor. The result is the distance to the closest root and its side, for a tile field that repeats.
local function strands(hash,N,seed,count,wild)
  local list={}
  for i=1,count do list[i]={hash(i,1,seed)*N,hash(i,2,seed)*N,hash(i,3,seed)<.5 and 1 or -1,hash(i,4,seed)*6.28,.05+hash(i,5,seed)*.09,hash(i,6,seed)} end
  return function(x,y)
    local best,side,tone,along=9,0,0,0
    for i=1,count do
      local q=list[i]
      -- A root goes along one axis of the field and bends twice on its way, so it meets itself at the edge.
      local a,b=q[3]>0 and x or y,q[3]>0 and y or x
      local c=q[1]+wild*sin(a/N*2*pi+q[4])+wild*.4*sin(a/N*4*pi+q[4]*2)
      local d=(b-c+N/2)%N-N/2
      local w=q[5]*(1+.35*sin(a/N*2*pi*3+q[4]))
      if abs(d)/w<best then best,side,tone,along=abs(d)/w,d/w,q[6],a end
    end
    return best,side,tone,along
  end
end

function A.floors(k)
  local texture,tiles,tones,lattice,cracks,pebbles,scatter,hash,mix,mul,N=k.texture,k.tiles,k.tones,k.lattice,k.cracks,k.pebbles,k.scatter,k.hash,k.mix,k.mul,k.N
  -- Golden sap flows through four frames. It is thick, so its waves are long and its light is soft.
  k.liquid('sap',{0x9a5a14,0xb8741c,0xd69226,0xeaae3a},0xffe08a,{7,0xfff2b8})
  -- The cellar: dark earth with roots of the linden in it.
  local soil=tones({0x2f2620,0x3a2e26,0x46382c,0x524434},1911,5,19)
  local net=strands(hash,N,1912,7,.55)
  local t=texture(function(x,y,gx,gy)
    local c=soil(x,y,gx,gy)
    local d,s,q,a=net(x,y)
    if d<1 then
      c=mix(0x6e5238,0xa07c52,q)
      c=mul(c,(1.12-.42*d*d)*(s>0 and .78 or 1.12)*(.9+.2*sin(a*31+q*9)))
    elseif d<1.6 then c=mul(c,.68) end
    return mul(c,.9+hash(gx,gy,1913)*.18)
  end)
  pebbles(t,1914,14,0x6a5c4a,0x241c18)
  scatter(t,1915,20,function(x,y,r) t.set(x,y,r>.5 and 0x7d9a4a or 0x5a7a3c) t.set(x+1,y,0x4a6634) end)
  tiles('f_rootfloor',t,true) tiles('rootsoil',t)
  -- Shallow sap over wood. The hero sees the wood through it.
  local n1,n2=lattice(1921,5),lattice(1922,16)
  t=texture(function(x,y,gx,gy)
    local v=n1(x,y)*.65+n2(x,y)*.35
    local c=mix(0xa86a1c,0xe6b048,v)
    local ring=(v*7)%1
    if ring<.12 then c=mix(c,0xffe9a0,.7) elseif ring<.2 then c=mul(c,.82) end
    local wood=(y*4+sin(x*2)*.3)%1
    if wood<.1 and v<.5 then c=mul(c,.72) end
    return mul(c,.95+hash(gx,gy,1923)*.1)
  end)
  scatter(t,1924,16,function(x,y,r) t.set(x,y,0xfff6cc) if r>.5 then t.set(x+1,y,0xfff0b0) t.set(x,y-1,0xffe48a) end end)
  tiles('sapford',t)
  -- Dead wood: white, with a long grain, holes of worms and dust.
  local g1,g2=lattice(1931,4),lattice(1932,23)
  t=texture(function(x,y,gx,gy)
    local bend=g1(x,y)*2.2
    local line=((x-y)*3.5+bend*2.4)%1
    local v=g2(x,y)
    local c=mix(0xa9a298,0xd8d2c4,v*.7+.2)
    if line<.12 then c=mul(c,.7) elseif line<.3 then c=mul(c,.9) elseif line>.86 then c=mix(c,0xf4f0e4,.6) end
    return mul(c,.92+hash(gx,gy,1933)*.13)
  end)
  -- A worm hole is a dark spot with a pale rim.
  scatter(t,1934,30,function(x,y,r) local c=r>.6 and 0x3e3a3e or 0x5a5454 t.set(x,y,c) t.set(x+1,y,c) t.set(x,y+1,c) t.set(x+1,y+1,0x4a4548) t.set(x-1,y-1,0xf0ebdf) t.set(x+2,y-1,0xf0ebdf) t.set(x,y-1,0xf0ebdf) end)
  cracks(t,1935,11,0x7a746e)
  tiles('f_deadwood',t,true)
  -- The path of the wyrm: the same wood, but his belly ground it to grey dust.
  local w1,w2=lattice(1941,6),lattice(1942,21)
  t=texture(function(x,y,gx,gy)
    local v=w1(x,y)*.6+w2(x,y)*.4
    local c=mix(0x6f6a72,0xa49c9c,v)
    if (v*9)%1<.13 then c=mul(c,.8) end
    return mul(c,.9+hash(gx,gy,1943)*.17)
  end)
  pebbles(t,1944,30,0xd4ccbc,0x545058)
  scatter(t,1945,26,function(x,y,r,i) local s=hash(i,4,1946)>.5 and 1 or -1 for j=0,2+floor(r*4) do t.set(x+j*s,y+floor(j*.5),0xe2dccc) t.set(x+j*s,y+floor(j*.5)+1,0x5c5860) end end)
  tiles('f_gnawed',t,true)
end

function A.walls(k)
  local styles,hash,mix,mul,WH=k.styles,k.hash,k.mix,k.mul,k.WH
  -- Roots as thick as a man stand side by side and hold the earth back.
  local function roots(a,b,gap,seed,dust)
    return function(u,v,side)
      local x=(side==1 and u or u+16)
      local bend=1.6*sin(v*.13+seed)+.8*sin(v*.31+x*.1)
      local p=(x+bend)/6.4
      local i,f=floor(p),p%1
      local d=abs(f-.5)*2
      if d>.9 then return mul(gap,.8+.4*hash(u,v,seed)) end
      local c=mix(a,b,hash(i%5,side,seed)*.7+.15)
      c=mul(c,(1.18-.55*d*d)*(f<.5 and 1.06 or .88))
      local grain=(v*.5+3*sin(x*1.7+i))%4
      if grain<.7 then c=mul(c,.8) end
      if dust and hash(floor(u/2),floor(v/3),seed+3)>.86 then c=mul(gap,1.3) end
      if v<4 then c=mul(c,1.14) elseif v>WH-4 then c=mul(c,.7) end
      return mul(c,.92+.15*hash(u,v,seed+1))
    end
  end
  styles.rootwall={face=roots(0x5a4430,0x86684a,0x1e1814,2.1),top=0x4a3a2a}
  styles.sapwall={face=function(u,v,side)
    local c=roots(0x6a4c2c,0x9a7446,0x2a1c10,5.3)(u,v,side)
    -- Sap runs down in thin threads.
    local x=side==1 and u or u+16
    local run=hash(floor(x/2),7,1951)
    if run>.68 and v>WH*(.1+.3*hash(floor(x/2),8,1951)) and v<WH*(.55+.45*run) then c=mix(c,0xffc04a,x%2<1 and .85 or .6) end
    return c
  end,top=0x5c4428}
  styles.deadwall={face=roots(0xa8a094,0xd6cebe,0x4a444a,8.7,true),top=0xb9b2a6}
end
return A
