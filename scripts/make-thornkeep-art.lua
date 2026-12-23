-- Draw the world sprites and pack the texture atlas. The interface uses separate bitmap fonts.
-- Run from the repository root: luajit scripts/make-thornkeep-art.lua
-- ImageMagick reads the painted sheets and writes the atlas.
local ffi=require 'ffi'
local dir='games/thornkeep/'
package.path=dir..'?.lua;'..package.path
local S,M,D,Arms,Plates=require 'sculpt',require 'models',require 'defs',require 'arms',require 'plates'
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local ink=0x1a1026
local packs=dofile('scripts/thornkeep/packs.lua')
local function hash(a,b,c)
  local n=sin(a*127.1+b*311.7+(c or 0)*74.7)*43758.5453
  return n-floor(n)
end
local function clamp(v) return v<0 and 0 or v>255 and 255 or floor(v+.5) end
local function mul(c,f,g,b)
  local r1,g1,b1=S.rgb(c)
  return clamp(r1*f)*65536+clamp(g1*(g or f))*256+clamp(b1*(b or f))
end
local function mix(a,b,u)
  local r1,g1,b1=S.rgb(a) local r2,g2,b2=S.rgb(b)
  return clamp(r1+(r2-r1)*u)*65536+clamp(g1+(g2-g1)*u)*256+clamp(b1+(b2-b1)*u)
end

-- Sprites collect here before the packer places them.
local sprites,order={},{}
local function keep(name,s,exact)
  assert(not sprites[name],'Duplicate sprite: '..name)
  local x0,y0,x1,y1=s.w,s.h,-1,-1
  for y=0,s.h-1 do for x=0,s.w-1 do if s.px[(y*s.w+x)*4+3]>0 then x0,y0,x1,y1=min(x0,x),min(y0,y),max(x1,x),max(y1,y) end end end
  if x1<0 then x0,y0,x1,y1=0,0,0,0 end
  if exact then x0,y0,x1,y1=0,0,s.w-1,s.h-1 end
  local w,h=x1-x0+1,y1-y0+1
  local px=ffi.new('uint8_t[?]',w*h*4)
  for y=0,h-1 do ffi.copy(px+y*w*4,s.px+((y+y0)*s.w+x0)*4,w*4) end
  local r={name=name,w=w,h=h,px=px,ox=s.ox-x0,oy=s.oy-y0,density=s.density}
  sprites[name]=r order[#order+1]=r
  return r
end
local function put(s,x,y,c,a)
  if x<0 or y<0 or x>=s.w or y>=s.h then return end
  local i=(y*s.w+x)*4
  s.px[i],s.px[i+1],s.px[i+2]=S.rgb(c) s.px[i+3]=a or 255
end

-- Terrain. A texture covers four by four tiles and repeats without a seam.
local N=4
local function lattice(seed,cells)
  local t={}
  for i=0,cells*cells-1 do t[i]=hash(i%cells,floor(i/cells),seed) end
  return function(x,y)
    x,y=x/N*cells,y/N*cells
    local xi,yi=floor(x),floor(y)
    local u,v=x-xi,y-yi
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    local function at(a,b) return t[a%cells+b%cells*cells] end
    local a,b=at(xi,yi)+(at(xi+1,yi)-at(xi,yi))*u,at(xi,yi+1)+(at(xi+1,yi+1)-at(xi,yi+1))*u
    return a+(b-a)*v
  end
end
local function world(gx,gy) return (gx/16+gy/8)/2,(gy/8-gx/16)/2 end
local function texture(paint,density)
  local k=density or 1
  local t={}
  local function key(x,y)
    local tx,ty=world((x+.5)/k,(y+.5)/k)
    local a,b=floor(tx/N),floor(ty/N)
    return (x-(a-b)*64*k)*1000+y-(a+b)*32*k
  end
  local tex={density=k}
  function tex.set(x,y,c) t[key(x,y)]=c end
  function tex.get(x,y) return t[key(x,y)] end
  for gy=0,64*k-1 do for gx=-64*k,64*k-1 do
    local tx,ty=world((gx+.5)/k,(gy+.5)/k)
    if tx>=0 and ty>=0 and tx<N and ty<N then t[key(gx,gy)]=paint(tx,ty,gx,gy) end
  end end
  return tex
end
local edge1,edge2=lattice(901,16),lattice(902,32)
local function tiles(name,tex,flat)
  local k=tex.density
  for j=0,N-1 do for i=0,N-1 do
    local s=S.new(34*k,18*k,17*k,k)
    s.density=k
    for y=0,s.h-1 do for x=0,s.w-1 do
      local gx,gy=(i-j)*16*k+x-s.ox,(i+j)*8*k+y-s.oy
      local c=tex.get(gx,gy)
      assert(c~=nil,name)
      local tx,ty=world((gx+.5)/k,(gy+.5)/k)
      local a=flat and 255 or 28+clamp(200*(edge1(tx,ty)*.42+edge2(tx,ty)*.25+hash(gx%(64*k),gy%(32*k),5)*.33))
      if c then put(s,x,y,c,min(a,flat and 255 or 226)) end
    end end
    keep(name..'_'..(j*N+i),s,true)
  end end
end
local function tones(list,seed,a,b)
  local n1,n2=lattice(seed,a or 6),lattice(seed+1,b or 23)
  return function(x,y,gx,gy)
    local v=n1(x,y)*.48+n2(x,y)*.32+hash(gx,gy,seed)*.2
    local k=max(1,min(#list,floor((v-.17)/.66*#list)+1))
    return mul(list[k],.91+hash(gx,gy,seed+3)*.18)
  end
end
local function scatter(tex,seed,count,fn)
  for i=1,count do
    local a,b=hash(i,seed,1)*N,hash(i,seed,2)*N
    fn(floor((a-b)*16*tex.density),floor((a+b)*8*tex.density),hash(i,seed,3),i)
  end
end
local function tufts(tex,seed,count,dark,light)
  scatter(tex,seed,count,function(x,y,r,i)
    -- Each blade catches the light on one side and casts a short shadow.
    local n=1+floor(r*3)
    local tip=mul(light,.71+.35*hash(i,0,seed))
    for j=0,n do
      local u,v=x+2*j,y-floor(hash(i,j,seed)*2)
      local lean=j<n*.5 and -1 or 1
      tex.set(u,v,dark) tex.set(u+1,v,dark)
      tex.set(u,v-1,mix(dark,tip,.7))
      tex.set(u+lean,v-2,tip)
    end
  end)
end
local function leaves(tex,seed,count)
  scatter(tex,seed,count,function(x,y,r,i)
    local c=r>.8 and 0xffdb75 or r>.38 and 0xd07729 or 0x9f5021
    tex.set(x,y,c) tex.set(x+1,y,c)
    tex.set(x+1,y+1,0x52341e)
    if i%3==0 then tex.set(x+2,y-1,0xfba536) end
  end)
end
local function pebbles(tex,seed,count,top,shade)
  scatter(tex,seed,count,function(x,y,r)
    local w=r>.6 and 3 or 2
    for i=0,w-1 do tex.set(x+i,y,top) tex.set(x+i,y+1,shade) end
    if w==3 then tex.set(x+1,y-1,top) end
  end)
end
local function cracks(tex,seed,count,c)
  scatter(tex,seed,count,function(x,y,r,i)
    for k=0,5+floor(r*6) do tex.set(x,y,c) x=x+(hash(i,k,seed)>.35 and 1 or 0)*(r>.5 and 1 or -1) y=y+(hash(i,k,seed+1)>.6 and 1 or 0) end
  end)
end
local function terrain()
  local t=texture(tones({0x364f3c,0x55784d,0x72914e,0x95aa54,0xc3b762},11,4,23),2)
  tufts(t,12,134,0x263a20,0xe6eb85)
  leaves(t,13,92)
  tiles('grass',t)
  t=texture(tones({0x293b31,0x3d5237,0x486538,0x5c733f,0x7b883b},21),2)
  tufts(t,22,105,0x1f2c17,0xc2d573)
  leaves(t,23,164)
  tiles('forest',t)
  t=texture(tones({0x826233,0xab763a,0xc49348,0xceac65},31),2) tufts(t,32,127,0x5d5124,0xefd586) tiles('dry',t)
  t=texture(tones({0x714328,0xa16330,0xbc7e43,0xcf964a,0xe9af62},41),2)
  pebbles(t,42,72,0xf4c67f,0x653621)
  scatter(t,44,46,function(x,y,r)
    local c=r<.45 and 0x83542f or 0xb28636
    for i=0,4 do t.set(x+i,y,c) end
  end)
  tiles('dirt',t)
  t=texture(tones({0xd0b072,0xdaba7c,0xe2c588,0xebd096},51,6,16))
  scatter(t,52,26,function(x,y,r) for i=0,5+floor(r*5) do t.set(x+i,y+floor(sin(i*.8)*.9),0xc6a468) end end) tiles('sand',t)
  t=texture(tones({0x5b4c42,0x655549,0x6f5f50,0x5f5a48},61)) scatter(t,62,20,function(x,y,r) for i=0,6 do t.set(x+i,y,0x7c8470) if i>0 and i<6 then t.set(x+i,y+1,0x4a4a44) end end end) tufts(t,63,16,0x4c5636,0x7f8a4a) tiles('mud',t)
  t=texture(tones({0x6c6a78,0x777584,0x83818f,0x8f8d9a},71)) cracks(t,72,26,0x575565) pebbles(t,73,16,0xa3a1ac,0x5d5b6a) tiles('rock',t)
  t=texture(tones({0x443c46,0x4d444d,0x574d55,0x61565c},81)) cracks(t,82,16,0x352e39) scatter(t,83,14,function(x,y,r) t.set(x,y,r>.5 and 0xd8683a or 0x8a4a3a) end) tiles('ash',t)
  t=texture(tones({0x4a4250,0x534a58,0x5d5260,0x584a52},91)) cracks(t,92,22,0x3a3242) tufts(t,93,18,0x3a2e40,0x8a5a6e) tiles('blight',t)
  t=texture(tones({0xcfdcea,0xdce7f2,0xe8f0f8,0xf4f9fd},101,6,14)) scatter(t,102,18,function(x,y,r) for i=0,5 do t.set(x+i,y,0xbfd0e4) end end)
  scatter(t,103,20,function(x,y) t.set(x,y,0xffffff) end) tiles('snow',t)
  t=texture(tones({0x9cc4de,0xa8d0e8,0xb4daee,0xc4e4f4},111,6,14)) cracks(t,112,22,0xe4f6ff) cracks(t,113,10,0x84aecc) tiles('ice',t)
  -- Offset each course and vary the bevel on each cobble.
  local pts={}
  local count=17
  for i=0,count*count-1 do
    local row=floor(i/count)
    pts[i]={i%count+.33+row%2*.34+(hash(i,1,7)-.5)*.62,row+.5+(hash(i,2,7)-.5)*.55,hash(i,3,7)}
  end
  t=texture(function(x,y,gx,gy)
    local a,b,r,slope=9,9,0,0
    x,y=x*count/N,y*count/N
    local cx,cy=floor(x),floor(y)
    for j=-1,1 do for i=-1,1 do
      local p=pts[(cx+i)%count+(cy+j)%count*count]
      local dx=x-(p[1]+floor((cx+i)/count)*count) local dy=y-(p[2]+floor((cy+j)/count)*count)
      local d=max(abs(dx),abs(dy))*.55+sqrt(dx*dx+dy*dy)*.45
      if d<a then a,b,r,slope=d,a,p[3],-dx elseif d<b then b=d end
    end end
    local e=b-a
    local grain=hash(gx,gy,74)
    if e<.08+grain*.1 then return mix(0x433130,0x8e7968,r) end
    local stone=mix(0x937e70,0xdac4ac,r)
    return mul(stone,.85+grain*.32+slope*(e<.37 and 1.16 or .12))
  end,2) tiles('cobble',t)
  -- Liquids move through four frames.
  local function liquid(name,list,crest,spots)
    for f=0,3 do
      local n1,n2=lattice(121,6),lattice(122,14)
      local t2=texture(function(x,y,gx,gy)
        local w=sin((x+y)*pi*1.5+n1(x,y)*5+f*pi/2)*.5+sin((x-y*.5)*pi*2+n2(x,y)*4-f*pi/2)*.35
        local v=max(0,min(.999,.5+w*.42))
        if w>.71 then return crest end
        return list[floor(v*#list)+1]
      end)
      if spots then scatter(t2,124+f,spots[1],function(x,y,r) for i=0,1 do t2.set(x+i,y,spots[2]) end end) end
      tiles(name..f,t2)
    end
  end
  liquid('water',{0x214962,0x255c73,0x2e7386,0x428e9c},0x90c8c8)
  liquid('murk',{0x3c4a3e,0x434f40,0x4a5744,0x515e48},0x6f7d58,{9,0x8fa05a})
  liquid('lava',{0x9a2a1e,0xc23f20,0xe25a24,0xf4802c},0xffd45a,{8,0xffef9a})
  -- The content packs add their terrain, one texture for each name in D.terrain.
  packs('ground',{D=D,texture=texture,tiles=tiles,tones=tones,lattice=lattice,scatter=scatter,tufts=tufts,leaves=leaves,pebbles=pebbles,cracks=cracks,liquid=liquid,hash=hash,mix=mix,mul=mul,N=N})
end
terrain()

-- Floors sit on single tiles, so their joints follow the tile grid.
local grain=lattice(131,32)
-- fn returns a colour, or false for a hole, as in a net. With the density 2 the floor has fine pixels.
local function floorTiles(name,fn,density)
  local t=texture(function(x,y,gx,gy)
    local c=fn(x%4,y%4,gx,gy)
    return c and mul(c,.82+hash(gx,gy,211)*.19+grain(x,y)*.16)
  end,density)
  tiles('f_'..name,t,true)
end
local function boards(a,b,joint)
  return function(x,y,gx,gy)
    local k=floor(y*4)
    if y*4%1<.13 then return joint end
    if (x+k*1.37)%2<.05 then return joint end
    local c=mix(a,b,hash(k,floor((x+k*1.37)%4/2),3)*.65+grain(x*.3,y*2)*.35)
    return mul(c,y*4%1<.27 and 1.20 or .84+.29*grain(x*.24,y*3))
  end
end
local function slabs(a,b,joint,n,hi)
  return function(x,y)
    local k=floor(y*n) local ox=k%2*.5/n
    local u,v=(x+ox)*n%1,y*n%1
    local edge=math.min(u,v)
    if edge<.06*n or edge<.16 and grain(x,y)>.82 then return joint end
    if edge<.12*n then return hi or mul(b,1.14) end
    return mix(a,b,hash(floor((x+ox)*n)%(4*n),k,9)*.56+grain(x,y)*.44)
  end
end
floorTiles('planks',boards(0x8a5c38,0xa87448,0x5c3a28))
floorTiles('dock',boards(0x7a6a58,0x9a8a72,0x4a3e38))
floorTiles('flag',slabs(0x8f8a94,0xaba6ac,0x68636f,1,0xbab5ba))
floorTiles('dungeon',slabs(0x565468,0x6a687c,0x3a384a,1,0x777589))
floorTiles('crypt',slabs(0x6e6470,0x82778a,0x443c4c,2))
floorTiles('frost',slabs(0x8ab4d4,0xa8cee6,0x6a94ba,1,0xcceaf8))
floorTiles('basalt',slabs(0x443842,0x584650,0x8a3a2a,1,0x665058))
floorTiles('keep',function(x,y)
  local u,v=x%1,y%1
  if u<.07 or v<.07 then return 0x241c34 end
  local d=abs(u-.53)+abs(v-.53)
  if d<.2 then return (floor(x)+floor(y))%2==0 and 0x7a2a44 or 0x5a4a72 end
  return (floor(x)+floor(y))%2==0 and mix(0x443c5c,0x504868,grain(x,y)) or mix(0x383050,0x423a5a,grain(x,y))
end)
floorTiles('marble',function(x,y)
  local k=(floor(x*2)+floor(y*2))%2
  if x*2%1<.06 or y*2%1<.06 then return 0x8f8c9c end
  return k==0 and mix(0xd8d4dc,0xeae6ec,grain(x,y)) or mix(0x8a94ac,0xa0aabe,grain(x,y))
end)
floorTiles('carpet',function(x,y)
  local u,v=x%1,y%1
  local d=abs(u-.5)+abs(v-.5)
  if d<.13 then return 0xf0c860 elseif d<.22 then return 0x7a1f38 end
  return (floor(x*16)+floor(y*16))%2==0 and 0xa83248 or 0x9c2c42
end)
local cavef=tones({0x4c4550,0x56505c,0x605968,0x6b6372},141)
floorTiles('cave',function(x,y,gx,gy) return hash(gx%64,gy%32,8)>.97 and 0x7d7484 or cavef(x,y,gx,gy) end)
local miref=tones({0x3c4238,0x464c3c,0x505442,0x4a4a3e},151)
floorTiles('mire',function(x,y,gx,gy) return hash(gx%64,gy%32,9)>.965 and 0x78864e or miref(x,y,gx,gy) end)
floorTiles('field',function(x,y) local v=x*3%1 return v<.3 and 0x5e4230 or v<.45 and 0x6d4d37 or mix(0x7d5a3e,0x8c6848,grain(x,y)) end)
packs('floors',{D=D,floorTiles=floorTiles,texture=texture,tiles=tiles,boards=boards,slabs=slabs,tones=tones,grain=grain,hash=hash,mix=mix,mul=mul})

-- Wall blocks. Each face gets its colour from u, v and the side.
local WH=D.WALL
local function brickwork(a,b,joint,bw,bh,moss)
  return function(u,v,side)
    local k=floor(v/bh) local o=k%2*floor(bw/2)
    local x,y=(u+o)%bw,v%bh
    local r=hash(u,v,side)
    if y==0 or x==0 or x==1 and y==1 and r>.65 then return joint end
    local c=mix(a,b,hash(floor((u+o)/bw),k,side))
    if y==1 or x==1 then c=mul(c,1.19) elseif y==bh-1 then c=mul(c,.78) end
    if moss and hash(floor(u/3),floor(v/3),side+4)>.86 then c=mix(c,moss,.55) end
    return mul(c,.84+.29*r)
  end
end
local function rough(a,b,seed)
  return function(u,v,side)
    local n=sin(u*.7+side*3+seed)*2+sin(v*.45+u*.3+seed*2)*2
    local r=hash(floor((u+n)/4),floor((v+n)/5),seed+side)
    return (floor(v+n)%5==0 or floor(u+n)%6==0) and mul(a,.72) or mix(a,b,r)
  end
end
local styles={
  timber={face=function(u,v,side)
    if u<2 or u>13 or v<3 or v>WH-4 then return (u==0 or v==0) and 0x8a5f3c or 0x6d4529 end
    local d=side==1 and u-1 or 14-u
    if abs(v-(WH-4)+d*1.6)<1.4 and v>6 then return 0x6d4529 end
    return mix(0xe4d3ac,0xf0e2c0,hash(u,floor(v/2),side))
  end,top=0x7d5433},
  stone={face=brickwork(0x786960,0xb3a89b,0x453931,8,5,0x6c6d3f),top=0xb1a28e},
  log={face=function(u,v) local k=v%6 if k==5 then return 0x3f2a20 end return ({0xa57448,0x96683f,0x8a5d38,0x7a5030,0x68432a})[k+1] end,top=0x9a6c44},
  sand={face=function(u,v,side) if v<3 then return 0xf0d8a4 end return hash(floor(u/3),floor(v/4),side)>.88 and 0xc49c66 or mix(0xd9b67c,0xe4c48c,hash(u,floor(v/3),side)) end,top=0xeed6a2},
  frostwall={face=brickwork(0xa8c8e0,0xc8e0f0,0x7aa0c4,10,6),top=0xecf6fd},
  brick={face=brickwork(0x5c5a70,0x716f86,0x3a384a,8,5),top=0x7c7a90},
  cavewall={face=rough(0x5c5462,0x746a78,3),top=0x544c5a},
  cryptwall={face=brickwork(0x776c7c,0x8e8292,0x4a4254,8,6,0x6a8a5a),top=0x9a8e9e},
  basaltwall={face=function(u,v,side) if u%5==0 then return 0x2a2028 end if hash(floor(u/5),floor(v/3),side)>.93 then return 0xe0602a end return mix(0x4c3e48,0x60505a,hash(floor(u/5),floor(v/8),side)) end,top=0x6a5862},
  mirewall={face=function(u,v,side) local n=floor(sin(v*.35+u*.2+side)*2.5) if (u+n)%5==0 then return 0x2a2c22 end return (u+n)%5==1 and 0x7a7a4e or mix(0x4e4c38,0x5e5a42,hash(floor((u+n)/5),floor(v/4),side)) end,top=0x5a6a3c},
  keepwall={face=brickwork(0x4a4164,0x5c5278,0x292240,8,6,0x7a2a4a),top=0x6d628a},
  palisade={face=function(u,v) local k=u%5 if k==0 then return 0x3a261c end return ({0xa87a4c,0x96683f,0x845a36,0x70492c})[k] end,top=0x8a6038}
}
packs('walls',{D=D,S=S,styles=styles,brickwork=brickwork,rough=rough,put=put,world=world,grain=grain,hash=hash,mix=mix,mul=mul,WH=WH})
-- Large coping stones cap the town walls. Stagger the smaller courses below them.
local masonry=brickwork(0x715951,0xb2a08f,0x382b28,15,9,0x535834)
local function stoneBlock()
  local s=S.new(64,32+WH*2,32,WH*2+16)
  s.density=2
  for x=0,63 do
    local side=x<32 and 1 or 2
    local u=x%32
    local ridge=floor(min(x,63-x)/2)
    for y=15-ridge,16+ridge do
      local px,py=world((x-31.5)/2,(y+.5)/2)
      local d=min(px,py,1-px,1-py)
      local r=hash(x,y,101)
      local l=.56+.31*grain(px,py)+r*.49
      if d<.066+.057*r then l=l*(d<.036 and .46 or (px>.9 or py>.9) and 1.24 or .77) end
      if abs(px-.5)<.03 then l=l*(px<.5 and .61 or 1.26) end
      put(s,x,y,mul(0xb59d85,l))
    end
    for v=0,WH*2-1 do
      local c=masonry(u,v-8,side)
      local light=side==1 and .96 or .66
      if v<9 then
        c=v==8 and 0x302524 or u<2 and 0x544336 or 0x927963
        light=light*(v==0 and 1.49 or v<6 and 1 or .7)
      elseif v<13 or v>53 then light=light*.71 end
      put(s,x,16+ridge+v,mul(c,light*(.73+hash(u,v,21)*.54)))
    end
  end
  return s
end
local function block(st,H,kind,variant)
  if st==styles.stone and H==WH and not kind then return stoneBlock() end
  -- The function whole of a style draws each form of the wall, the tall one and the low one.
  if st.whole then return st.whole(H,kind,variant) end
  -- A style can draw its whole wall itself, for example one with a top that is not flat.
  if st.block and H==WH and not kind then return st.block(S,put) end
  local s=S.new(32,16+H,16,H+8)
  for px=0,31 do
    local side=px<16 and 1 or 2
    local u=px<16 and px or px-16
    local top=8+floor((px<16 and px or 31-px)/2)
    for v=0,H-1 do
      local vv=H<WH and v+(WH-H) or v
      local c=st.face(u,vv,side)
      local lit=false
      local d=abs(u-7.5)
      local arch=floor(d*d*.11)
      if kind=='win' and d<5 and v>=6+arch and v<=21 then
        lit=d<3 and v>=9+arch and v<19
        if lit then
          c=(u==7 or v==13) and 0x493129 or mix(0xffed99,0xe78232,(v-9)/11)
        elseif d<4 and v>7+arch and v<20 then c=0x291c19
        else c=mul(st.top,v==20 and 1.18 or .64+hash(u,v,2)*.3) end
      elseif kind=='door' and d<7 and v>=3+arch then
        if d>5 or v<6+arch then c=mul(st.top,d<6 and v>=5+arch and .26 or .72+hash(u,v,3)*.36)
        else
          c=u%3==0 and 0x41281c or mul(0x98582d,.73+.3*hash(u,1,1)+.13*hash(u,v,1))
          if u==10 and v>WH-12 and v<WH-9 then c=0xffc650 end
          if v==WH-18 or v==WH-6 then c=u%4==0 and 0xb99f67 or 0x352f31 end
        end
      end
      if side==2 and not lit then c=mul(c,.68,.69,.79) end
      if st==styles.stone and v<3 then
        local f=v==0 and 1.14 or v==1 and .74 or .49
        c=mul(st.top,f*(side==1 and 1 or .8)*(.75+hash(u,v,side)*.45))
      elseif v==0 then c=mul(st.top,side==1 and 1.08 or .9)
      elseif v<4 or v>=H-2 then c=mul(c,.61) end
      put(s,px,top+v,c)
    end
    for y=0,15 do
      if abs(px+.5-16)/16+abs(y+.5-8)/8<=1 then
        local x0,y0=world(px-15.5,y+.5)
        local u,v=x0%1,y0%1
        local edge=min(u,v)
        local f=edge<.05 and .47 or .81+hash(px,y,3)*.26+grain(x0,y0)*.12
        if st==styles.stone then
          local bevel=min(edge,1-u,1-v)
          local r=hash(px,y,H)
          f=(.61+r*.32+grain(x0,y0)*.22)*(bevel<.07+r*.06 and (edge<.12 and .49 or 1.2) or 1)
          if r>.82 and bevel<.18 then f=f*.6 end
        end
        put(s,px,y,mul(st.top,f))
      end
    end
  end
  return s
end
for _,w in ipairs(D.walls) do
  local st=styles[w]
  -- A wall with the field v has so many pictures.
  local many=D.things['wall_'..w].v
  if many then for k=1,many do keep('wall_'..w..'_'..k,block(st,WH,nil,k)) end else keep('wall_'..w,block(st,WH)) end
  keep('low_'..w,block(st,7)) if D.things['door_'..w] then keep('door_'..w,block(st,WH,'door')) end
  if D.things['win_'..w] then keep('win_'..w,block(st,WH,'win')) end
  -- A pane is a window without a lamp, for the back of a house.
  if D.things['pane_'..w] then keep('pane_'..w,block(st,WH,'win')) end
end

-- Half-timbered facades have a stone sill, oak braces and leaded glass.
-- Each storey fits the same two exposed faces as the stone wall below it.
do
  local sill=brickwork(0x75655e,0xbbafa2,0x392f2c,11,6,0x65713c)
  local function beam(t,u,v)
    if t<1 or t>=5 then return 0x30201b end
    return mul(t<2 and 0xc79c6a or 0x835433,.67+hash(u,floor(v/7),3)*.63)
  end
  for _,kind in ipairs{'plaster','brace','pane','entry','upper','upperpane','upperbrace','uppercross'} do
    local s=S.new(64,92,32,76) s.density=2
    local upper=kind:sub(1,5)=='upper'
    for x=0,63 do
      local u=x%32
      local side=x<32 and 1 or 2
      local top=16+floor(min(x,63-x)/2)
      for v=0,59 do
        local c=mix(0xc3b4a4,0xfff8dc,hash(u,floor(v/2),side))
        local post=(u+3)%32
        local diagonal=(side==1 and u or 31-u)-v*.6+2
        if kind=='uppercross' then diagonal=32-(side==1 and u or 31-u)-v*.6+2 end
        if v>=58 then c=0x34251c
        elseif not upper and v>=43 and kind~='entry' then c=sill(u,v-43,side)
        elseif v<6 then c=beam(v,u,v)
        elseif post<6 and kind~='plaster' then c=beam(post,u,v)
        elseif upper and v>=52 then c=beam(v-52,u,v)
        elseif (kind=='brace' or kind=='upperbrace' or kind=='uppercross') and abs(diagonal)<3.5 then c=beam(diagonal+3,u,v)
        elseif (kind=='pane' or kind=='upperpane') and u>=2 and u<30 and v>=7 and v<=42 then
          local edge=min(u-2,29-u,v-7,42-v)
          if edge<=4 then c=beam(edge,u,v)
          elseif edge==5 or u==15 or u==16 then c=0x241915
          elseif (u+v)%7==0 or (u-v)%7==0 then c=0x9a8a72
          else c=mix(0x181b26,0x534c42,hash(u,v,9)) end
          if v==41 then c=0xbd8b53 end
        elseif kind=='entry' and u>=3 and u<=28 then
          if v<10 or u<6 or u>25 then c=beam(min(u-3,28-u,v-5),u,v)
          elseif v>=56 then c=v==56 and 0xc2b5a6 or 0x77665c
          elseif abs(u-22)+abs(v-34)<3 then c=(u==21 or v==33 and u<23) and 0xffcd69 or 0x231616
          elseif v==19 or v==44 then c=0x171619
          elseif v==18 or v==43 then c=u%5==2 and 0xdec189 or 0x716863
          elseif u%4==1 then c=0x342119
          else c=mul(0x99592d,.67+.32*hash(u,1,1)+.14*hash(u,v,1)) end
        elseif post<8 and kind~='plaster' or v<10 then c=mul(c,.74) end
        local l=.83+.34*hash(x,v,21)
        if v<16 then l=l*(.59+v*.025) end
        if not upper and v>33 then l=l*(1-.28*(v-33)/26) end
        if side==2 then c=mul(c,.67,.69,.79) end
        put(s,x,top+v,mul(c,l))
      end
    end
    keep(kind,s)
  end
end

-- Ivy follows the two exposed faces of the stone wall. The arch gates carry the thorn crest.
do
  local function vine(s,x,y,length,seed)
    for j=0,length do
      x=max(1,min(62,x+floor(hash(j,x,seed)*3)-1))
      local c=mix(0x1a291d,0x95ae56,hash(j,seed,2))
      put(s,x,y+j,0x292218)
      local u=x+(j%2==0 and 2 or -2)
      put(s,u,y+j,c) put(s,u+1,y+j,mul(c,.78)) put(s,u,y+j+1,mul(c,.4))
      if j%3==0 then put(s,u-1,y+j,mul(c,1.21)) put(s,u-2,y+j+1,mul(c,.66)) end
    end
  end
  for variant=1,3 do
    local s=block(styles.stone,WH)
    for side=0,1 do
      for j=1,8 do
        local x=side*32+4+floor(hash(j,side,variant)*24)
        local y=16+floor(min(x,63-x)/2)
        vine(s,x,y-8,floor(hash(j,variant,side)*43)+10,j+variant)
        vine(s,x,y+38,18,j)
      end
      if variant==3 then
        for u=2,29 do
          local x=side*32+u
          local y=16+floor(min(x,63-x)/2)
          local h=52-floor(abs(u-15.5)*.65)
          for j=1,h do
            local c=j<=2 and 0xc29854 or j==h and 0xc57a39 or mul(0x9d1f28,.78+.18*sin(u*.7)+hash(u,j,2)*.15)
            local d=abs(u-15.5)
            if d<1 and j>12 and j<39 or abs(d+j%10-8)<1 and j>10 and j<30 then c=0xe6ae56 end
            put(s,x,y+j,c)
          end
        end
      end
    end
    keep('ivy_'..variant,s)
  end
end

-- Roof tiles. The name holds one bit for each raised corner: north, east, south, west.
local P=D.PITCH
local function shingles(a,b)
  return function(u,h,l,far)
    -- The far slope has only 14 pixels per tile for its courses of shingles.
    local v=h*(far and 2 or 4)
    local row=floor(v)
    local x=u*2+row%2*.5
    local c=mix(a,b,hash(floor(x),row,3))
    local edge=min(x%1,1-x%1)
    local lip=v%1-(edge<.12 and .08 or 0)
    local f=lip<.11 and .48 or lip<.22 and 1.39 or .82+.25*lip
    return mul(c,l*f*(x%1<.07 and .56 or x%1>.91 and 1.18 or 1.04))
  end
end
local roofs={
  thatch=function(u,h,l) local k=floor(h*6+hash(floor(u*16),0,1)*1.4) return mul(k%2==0 and 0xd8ae58 or 0xc49a4a,l*(.92+hash(floor(u*20),k,2)*.16)) end,
  tile=shingles(0x84402c,0xc56941),
  slate=shingles(0x434b61,0x818b99),
  snowroof=function(u,h,l) return h*4%1<.14 and mul(0xb8cce2,l) or mul(mix(0xe2ecf6,0xf8fcff,hash(floor(u*8),floor(h*4),4)),l) end,
  adobe=function(u,h,l) return h*2%1<.1 and mul(0xb08a58,l) or mul(mix(0xd2ac72,0xe0bc82,hash(floor(u*12),floor(h*9),4)),l) end,
  dark=shingles(0x342939,0x605469)
}
local fine={}              -- The roofs of the packs with fine pixels.
packs('roofs',{D=D,roofs=roofs,fine=fine,shingles=shingles,hash=hash,mix=mix,mul=mul})
for _,name in ipairs(D.roofs) do
  local fn=roofs[name]
  local P=D.pitch[name] or P
  for bits=0,15 do
    local h={N=bits%2,E=floor(bits/2)%2,S=floor(bits/4)%2,W=floor(bits/8)%2}
    local k=(name=='slate' or name=='tile' or fine[name]) and 2 or 1
    local s=S.new(32*k,(16+P+1)*k,16*k,(P+9)*k)
    s.density=k
    local n=h.N+h.E+h.S+h.W
    local ns=n==1 and (h.N==1 or h.S==1) or n==3 and (h.N==0 or h.S==0) or n==2 and h.N==h.S and h.N==1
    local at={N={0,0,h.N},E={1,0,h.E},S={1,1,h.S},W={0,1,h.W}}
    for _,t in ipairs(ns and {{'N','E','S'},{'N','S','W'}} or {{'N','E','W'},{'E','S','W'}}) do
      local a,b,c=at[t[1]],at[t[2]],at[t[3]]
      local function scr(p) return (p[1]-p[2])*16+16,(p[1]+p[2])*8+P+1-p[3]*P end
      local ax,ay=scr(a) local bx,by=scr(b) local cx,cy=scr(c)
      local det=(bx-ax)*(cy-ay)-(by-ay)*(cx-ax)
      if abs(det)>.1 then
        -- The slope of the plane gives the light.
        local d2=(b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1])
        local gx=((b[3]-a[3])*(c[2]-a[2])-(c[3]-a[3])*(b[2]-a[2]))/d2
        local gy=((c[3]-a[3])*(b[1]-a[1])-(b[3]-a[3])*(c[1]-a[1]))/d2
        local l=gx==0 and gy==0 and 1.02 or .86-gy*.2+gx*.12+(gy<0 and .08 or 0)
        if gx<0 then l=.72 elseif gx>0 then l=1.1 end
        if gy<0 then l=1.0 elseif gy>0 then l=1.16 end
        for y=0,s.h-1 do for x=0,s.w-1 do
          local qx,qy=(x+.5)/k-ax,(y+.5)/k-ay
          local p=(qx*(cy-ay)-qy*(cx-ax))/det local q=((bx-ax)*qy-(by-ay)*qx)/det
          if p>=-.03 and q>=-.03 and p+q<=1.03 then
            local tx=a[1]+p*(b[1]-a[1])+q*(c[1]-a[1]) local ty=a[2]+p*(b[2]-a[2])+q*(c[2]-a[2])
            local z=a[3]+p*(b[3]-a[3])+q*(c[3]-a[3])
            local c=fn(gx~=0 and ty or tx,(gx==0 and gy==0) and ty or z,l*(.77+hash(x,y,16)*.46),gx>0 or gy>0)
            put(s,x,y,c)
          end
        end end
      end
    end
    keep('roof_'..name..'_'..bits,s)
  end
end

-- Things. The model axes follow the tile grid here. U is one tile.
local U=22.627
local ISO=math.rad(315)
local function thing(name,w,h,fn,o)
  o=o or {}
  local k=o.density or 1
  w,h=w*k,h*k
  local s=S.new(w,h,w/2,h-(o.foot or 10)*k) S.clear(s) S.face(s,o.face or ISO)
  s.k,s.density=k,o.density
  fn(s)
  local seed=o.grain or D.things[name:gsub('_%d+$','')] and 17
  if seed then
    for y=0,h-1 do for x=0,w-1 do local i=(y*w+x)*4 if s.px[i+3]>0 then
      local r=hash(x,y,seed) local f=.77+r*.4
      for b=0,2 do s.px[i+b]=clamp(s.px[i+b]*f) end
    end end end
  end
  if o.outline~=false then S.outline(s,o.ink or ink) end
  return keep(name,s)
end
local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
-- Draw a person of stone at rest, with the feet at x,y,z.
local function figure(s,o,x,y,z)
  local pose={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0}
  o.k=s.k/2
  local look=M.look('human',o)
  local list=ffi.new('tk_shape[?]',look.shapes)
  local n=M.trace(look,ISO,pose,list,0)
  local px,py,depth=S.project(s,x,y,z)
  px,py=floor(px+.5),floor(py+.5)
  for i=0,n-1 do
    local p=list[i]
    local kind=floor(p.a/32)
    p.ax,p.ay=p.ax+px,p.ay+py
    if kind==0 then p.az,p.bx,p.by,p.bz=p.az+depth,p.bx+px,p.by+py,p.bz+depth
    elseif kind==1 then p.az=p.az+depth
    elseif kind==2 then p.az,p.aw,p.bx,p.by=p.az+px,p.aw+py,p.bx+px,p.by+py p.bz,p.bw,p.cy=p.bz+depth,p.bw+depth,p.cy+depth
    elseif kind==3 then p.bx=p.bx+depth
    elseif kind==6 then
      -- Two numbers of a panel hold the depth of two corners each. See the function deep in rig.lua. The hem has the colour of the stone too.
      local d=floor(depth*8+.5)*(1/32+1/131072)
      p.az,p.aw,p.bx,p.by,p.cz,p.cw,p.bz,p.bw=p.az+px,p.aw+py,p.bx+px,p.by+py,p.cz+px,p.cw+py,p.bz+d,p.bw+d
      p.cy=0x8c8896/131072
    end
    local l=(p.r*.3+p.g*.59+p.b*.11)*.75+44
    p.r,p.g,p.b=l*.98,l*.96,min(255,l*1.05)
  end
  S.paint(s,list,0,n)
end
local wood,wood2,stone,iron,gold,cloth=0x8a5a34,0xa87448,0x9a95a0,0x7d8498,0xf0b93a,0xe8dcc0
-- The shader reserves partial alpha for terrain and light.
local function painted(file,width,height)
  local src=assert(io.popen('magick assets/thornkeep/'..file..' -format "%wx%h\\n" -write info:- -depth 8 rgba:-'))
  local size,raw=src:read('*l'),src:read('*a')
  assert(src:close() and size==width..'x'..height and #raw==width*height*4,'Check the dimensions of '..file)
  -- FFI copies the zero at the end of the string too. The extra byte gives it room.
  local sheet=ffi.new('uint8_t[?]',#raw+1,raw)
  for i=3,#raw-1,4 do assert(sheet[i]==0 or sheet[i]==255,file..' needs binary alpha') end
  return function(name,x,y,w,h,ox,oy,density)
    local s=S.new(w,h,ox,oy)
    s.density=density
    for j=0,h-1 do ffi.copy(s.px+j*w*4,sheet+((y+j)*width+x)*4,w*4) end
    keep(name,s)
  end
end
do
  local tree=painted('woodland.png',320,352)
  tree('birch_2',0,88,80,88,40,75)
  tree('willow_1',80,88,80,88,40,75)
  tree('willow_2',160,88,80,88,40,75)
  tree('berries',80,176,80,88,40,75)
  tree('archlamp',240,264,80,88,40,75)
  local prop=painted('market.png',512,640)
  for i=1,3 do prop('stall_'..i,(i-1)*128,0,128,112,64,78,2) end
  prop('arch',0,112,160,176,80,163,2)
  prop('ghostlamp',172,210,40,84,12,80,2)
  prop('lamp',213,175,42,112,21,107,2)
  prop('steps',260,154,49,40,34,16,2)
  prop('vine',319,133,24,62,12,61,2)
  prop('fountain',392,113,74,66,37,50,2)
  prop('board',464,112,48,72,24,60,2)
  prop('casks',256,216,68,54,34,43,2)
  prop('timberpile',334,216,56,52,28,39,2)
  prop('tavern',416,184,52,74,44,76,2)
  prop('oak_1',0,480,160,160,83,151,2)
  prop('oak_2',0,320,160,160,87,151,2)
  prop('oak_3',160,320,160,160,81,151,2)
  prop('oak_4',320,320,160,160,54,139,2)
  prop('birch_1',160,480,112,160,62,151,2)
  prop('birch_3',272,480,160,160,90,151,2)
  for i=1,3 do prop('bush_'..i,432,480+(i-1)*48,64,48,32,41,2) end
end
local function conifer(name,seed,H,c1,c2,snow)
  thing(name,54,96,function(s)
    limb(s,0,0,0,0,0,14,2.6,2,0x5a3d2a)
    local n=8
    for i=0,n do
      local u=i/n
      local r=(1-u)*17+2.5
      for k=0,12 do
        local a=k*2.4+i*.4+seed
        local len=r*(.7+hash(i,k,seed)*.44)
        local x,y,z=cos(a)*len,sin(a)*len,12+u*H
        local c=mul(k%3==0 and c1 or c2,.59+u*.39+hash(k,i,seed)*.27)
        limb(s,0,0,z+7,x,y,z-1,2.7,.55,c)
        for j=1,6 do
          local t=j/7 local h=z+7-t*8
          local q=snow and j%3~=0 and 0xe2e9ea or mul(c,.8+hash(k,j,seed)*.52)
          limb(s,x*t,y*t,h,x*t+cos(k+j)*2.6,y*t+sin(k+j)*2.6,h+3.2,1.6,.45,q)
        end
      end
    end
    limb(s,0,0,12+H,0,0,22+H,2.4,.4,snow and 0xf0f6fc or c1)
  end,{grain=seed+20,outline=false})
end
conifer('pine_1',1,46,0x3f7a4c,0x2f6340) conifer('pine_2',2,56,0x44804a,0x33683e) conifer('pine_3',3,38,0x4a8650,0x386e44)
conifer('snowpine_1',4,46,0x4a7a70,0x3a6462,true) conifer('snowpine_2',5,56,0x4a7a70,0x3a6462,true)
local function bare(name,seed,c,extra)
  thing(name,64,76,function(s)
    limb(s,0,0,0,1,0,24,3,2,c)
    for i=1,6 do
      local a=i*1.05+seed local z=12+i*3
      local x,y,h=cos(a)*(9+i%3*3),sin(a)*(9+i%2*4),z+12+i%3*4
      limb(s,.6,0,z,x,y,h,1.6,1,c) limb(s,x,y,h,x*1.5,y*1.4,h+6,.9,.4,c) limb(s,x*.7,y*.7,z+8,x*.9-3,y*.9+3,h+7,.8,.4,c)
      if extra then extra(s,i,x,y,h) end
    end
  end,{grain=seed+30})
end
bare('deadtree_1',1,0x7a6656) bare('deadtree_2',2.4,0x6d5a50)
for v=1,3 do bare('blightthorn_'..v,v*1.7,0x4a3048,function(s,i,x,y,h)
  for k=0,2 do limb(s,x*(.6+k*.3),y*(.6+k*.3),h-6+k*5,x*(.6+k*.3)+3,y*(.6+k*.3)-3,h-2+k*5,.8,.2,0x8a5a7a) end
  if i%2==0 then ball(s,x*1.4,y*1.3,h+5,2,0xb03a5a) end
end) end
for v=1,2 do bare('ashtree_'..v,v*2.2+.5,0x3a3036,function(s,i,x,y,h) if i%2==v%2 then ball(s,x*1.5,y*1.4,h+6,1.3,0xff8a3a,true) end end) end
for v=1,2 do thing('palm_'..v,72,80,function(s)
  local px,pz=0,0
  for i=1,8 do local x=(v==1 and 1 or -1)*i*i*.13 limb(s,px,0,pz,x,0,i*5.2,2.2-i*.1,2.1-i*.1,i%2==0 and 0xa87c50 or 0x8f683f) px,pz=x,i*5.2 end
  for i=0,8 do local a=i*.698+v local lx,ly,lz=px,0,pz
    for k=1,5 do local u=k/5 local x,y,z=px+cos(a)*u*18,sin(a)*u*18,pz+7*sin(u*2.4)-u*9 limb(s,lx,ly,lz,x,y,z,1.7,1.3-u*.7,k%2==0 and 0x5a9a48 or 0x6cae52) lx,ly,lz=x,y,z end end
  for i=0,2 do ball(s,px+cos(i*2)*2,sin(i*2)*2,pz-1.6,1.7,0x7a4a2c) end
end) end
for v=1,2 do thing('cactus_'..v,36,46,function(s)
  limb(s,0,0,1,0,0,24+v*3,3.6,3,0x5a9a5a) limb(s,0,0,11,0,8,13,1.9,2,0x5a9a5a) limb(s,0,8,13,0,8,21,2.1,1.8,0x5a9a5a)
  if v==1 then limb(s,0,0,15,0,-7,16,1.9,2,0x5a9a5a) limb(s,0,-7,16,0,-7,23,2,1.7,0x5a9a5a) else ball(s,0,0,31,1.8,0xf07aa0) end
end,{grain=50}) end
for v=1,2 do thing('giantcap_'..v,56,60,function(s)
  limb(s,0,0,0,1,0,22+v*5,3.4,2.4,0xd8d0e0) egg(s,1,0,24+v*5,13,13,6.5,v==1 and 0x4a8ac8 or 0x8a5ac8)
  for i=1,8 do local a=i*2.4 dot(s,1+cos(a)*8,sin(a)*8,30+v*5-(i%3),0xc8f4ff,6,2,2) end
end) end
thing('stump',26,20,function(s) limb(s,0,0,0,0,0,5,4.6,4.2,0x7a5236) egg(s,0,0,6,4,4,.8,0xd8b080) end)
-- Stone.
local function rocks(name,seed,c,extra,sz)
  thing(name,44,42,function(s)
    local z=sz or 1
    for i=0,12 do
      local a=i*2.4+seed local r=z*sqrt(i)*2.8
      local x,y=cos(a)*r,sin(a)*r
      local w=z*(7-i*.35) local h=w*(.6+hash(i,seed,7)*.56)
      local tint=mul(c,.67+hash(i,seed,3)*.38)
      egg(s,x,y,h*.68,w,w*.87,h,tint)
      tri(s,{x-w,y,h*.85},{x,y-w,h},{x+w*.3,y,h*1.8},tint,1)
    end
    if extra then extra(s) end
  end,{grain=floor(seed*10)+60})
end
rocks('boulder_1',.3,0x8d8a98) rocks('boulder_2',1.2,0x85828f,nil,.75) rocks('boulder_3',2.2,0x969290,nil,1.12)
rocks('snowrock_1',.5,0x8a94a8,function(s) egg(s,1,1,14.6,6,6,2,0xf4f9fd) egg(s,5,-6,8.4,5,5,1.6,0xf4f9fd) end) rocks('snowrock_2',1.7,0x8a94a8,function(s) egg(s,1,1,14.6,6,6,2,0xf4f9fd) end)
local function ore(name,seed,c,glow)
  rocks(name,seed,0x74717f,function(s) for i=1,11 do
    local a,z=i*2.4,3+i%4*3.4 local r=8.6-z*.2
    ball(s,cos(a)*r,sin(a)*r,z,1.9,c,glow)
  end ball(s,3,1,15,2.1,c,glow) end)
end
ore('copper_rock',.4,0xe08a4a) ore('iron_rock',1.1,0xb06a5a) ore('silver_rock',.8,0xe4ecff) ore('ember_rock',1.5,0xff7a2a,true) ore('frost_rock',2,0x8ae4ff,true)
for v=1,2 do thing('crystal_'..v,40,48,function(s)
  local c=v==1 and 0xa884ff or 0x74d8ff
  for i=1,6 do local a=i*1.05+v local t=.25+i%3*.18 local L=13+i%4*5 limb(s,cos(a)*3,sin(a)*3,0,cos(a)*(3+L*t),sin(a)*(3+L*t),L,2.9,.5,c,i%2==0) end limb(s,0,0,0,0,0,26,3.4,.5,c)
end) end
-- Plants.
-- Break up the repeating grass tiles with small groups of wildflowers and loose stones.
for v=1,3 do
  local s=S.new(48,28,24,18) s.density=2
  for i=1,48 do
    local x=6+floor(hash(i,v,3)*34)
    local y=12+floor(hash(i,v,4)*10)
    local h=2+floor(hash(i,v,5)*8)
    local lean=hash(i,v,6)-.5
    put(s,x,y,0x3b4022)
    for j=1,h do
      local c=mix(0x304220,0xe1d757,j/h*hash(x,y,i))
      put(s,x+floor(j*lean),y-j,c)
    end
    if v<3 and i%4==0 then
      x=x+floor(h*lean)
      put(s,x-1,y-h-1,v==1 and 0xffed5e or 0xfffbee)
      put(s,x,y-h-1,v==1 and 0xffb237 or 0xffeac5)
      put(s,x+1,y-h,v==1 and 0xdc5827 or 0xebb570)
    end
  end
  keep('meadow_'..v,s)
end
thing('meadow_4',24,18,function(s)
  egg(s,2,1,1.6,3.5,3.3,2.8,0x93795a)
  egg(s,-2,-1,1.1,2.1,1.8,1.6,0x69544a)
  egg(s,2,-7,.55,1.3,1.6,.8,0xa78c6e)
end,{ink=0x272119,grain=33,density=2})
local function stems(name,w,h,n,fn,o)
  o=o or {}
  o.density=2
  thing(name,w,h,function(s)
    for i=1,n do fn(s,i,cos(i*2.4)*sqrt(i/n),sin(i*2.4)*sqrt(i/n)) end
  end,o)
end
for v=1,4 do
  local c=({0xffb72e,0xeb7592,0x8894ef,0xf8f2db})[v]
  stems('flowers_'..v,28,24,13,function(s,i,a,b)
    local x,y,z=a*8,b*8,2.5+hash(i,v,1)*5
    limb(s,x,y,0,x+a,y+b,z,.42,.24,0x5f8233)
    limb(s,x,y,1,x-1,y+1,z*.6,.65,.22,0x829832)
    x,y=x+a,y+b
    for j=1,4 do ball(s,x+cos(j*pi/2),y+sin(j*pi/2),z,.69,c) end
    dot(s,x,y,z+.4,v==1 and 0xd64f22 or 0xffdc69,2)
  end,{outline=false})
end
for v=1,2 do stems('fern_'..v,32,24,9,function(s,i) local a=i*.7+v limb(s,0,0,1,cos(a)*5,sin(a)*5,8,.8,.8,0x5a9246) limb(s,cos(a)*5,sin(a)*5,8,cos(a)*10,sin(a)*10,4,.9,.4,0x74aa54) end) end
for v=1,2 do stems('reeds_'..v,30,36,11,function(s,i,a,b) local z=12+hash(i,v,3)*9 limb(s,a*8,b*8,0,a*9,b*9,z,.7,.5,i%2==0 and 0x7a8c4a or 0x94a05a) if i%3==0 then limb(s,a*9,b*9,z-1,a*9,b*9,z+3,1.2,1.1,0x7a4a2c) end end) end
for v=1,2 do stems('tallgrass_'..v,28,24,31,function(s,i,a,b)
  local z=3+hash(i,v,5)*7
  limb(s,a*7,b*7,0,a*8,b*8,z*.7,.65,.49,0x52692d)
  limb(s,a*8,b*8,z*.7,a*10,b*10,z,.5,.22,i%2==0 and 0x96b14c or 0xd6c469)
end,{outline=false}) end
stems('redcap',28,24,4,function(s,i,a,b)
  local x,y=a*7,b*7
  local z=({6,4,3,2})[i]
  limb(s,x,y,0,x,y,z,.95,.75,0xd2c29f)
  egg(s,x,y,z,3.5-i*.42,3.5-i*.42,1.7,0xc93826)
  dot(s,x+1,y,z+1,0xffd99e,4)
end)
stems('moonbell',28,28,4,function(s,i,a,b) limb(s,a*7,b*7,0,a*7,b*7,10+i*1.4,.7,.6,0x4a6a5a) ball(s,a*7+1,b*7,10+i*1.4,2.1,0xb0a4ff,true) dot(s,a*7+1.6,b*7,9+i*1.4,0xffffff,4) end)
stems('frostfern',30,26,8,function(s,i) local a=i*.8 limb(s,0,0,1,cos(a)*6,sin(a)*6,9,.9,.8,0x8ad4ec) limb(s,cos(a)*6,sin(a)*6,9,cos(a)*10,sin(a)*10,6,.8,.3,0xd4f6ff) end)
stems('emberbloom',28,26,4,function(s,i,a,b) limb(s,a*7,b*7,0,a*7,b*7,8+i,.8,.6,0x5a3a34) for k=0,3 do limb(s,a*7,b*7,8+i,a*7+cos(k*1.57)*2.4,b*7+sin(k*1.57)*2.4,11+i,1.2,.5,0xff8a3a,true) end end)
for v=1,2 do stems('wheat_'..v,32,30,16,function(s,i,a,b) local z=10+hash(i,v,6)*4 limb(s,a*9,b*9,0,a*9.6,b*9.6,z,.6,.5,0xc8a44a) limb(s,a*9.6,b*9.6,z-1,a*10,b*10,z+4,1.1,.7,0xecca62) end) end
thing('cabbage',28,20,function(s) for i=0,2 do local x,y=({-5,5,0})[i+1],({-4,-2,5})[i+1] ball(s,x,y,3,3.6,0x7aae5a) ball(s,x+1,y,4,2.6,0xa8d080) end end,{grain=80})
-- Town.
thing('well',44,50,function(s) for i=0,11 do local a=i*.5236 box(s,cos(a)*8,sin(a)*8,4,5,5,8,i%2==0 and stone or 0x86818e,a) end egg(s,0,0,7,6,6,1,0x2a4a7a) for d=-1,1,2 do limb(s,0,d*8,6,0,d*8,25,1.2,1.2,wood) end
  quad(s,{-8,-11,24},{0,-11,31},{0,11,31},{-8,11,24},0xb5483a) quad(s,{8,-11,24},{0,-11,31},{0,11,31},{8,11,24},0xb5483a) limb(s,0,-8,20,0,8,20,.9,.9,wood2) limb(s,0,1,20,0,1,13,.5,.5,cloth) box(s,0,1,11,4,4,4,wood2) end)
thing('barrel',24,28,function(s) for i=0,8 do local u=i/8 egg(s,0,0,1.6+u*12,5+sin(u*pi)*1.3,5+sin(u*pi)*1.3,1.5,(i==2 or i==6) and iron or wood2) end egg(s,0,0,14.4,4.6,4.6,.8,wood) end)
thing('crate',30,32,function(s) box(s,0,0,6.5,13,13,13,wood2) for d=-1,1,2 do limb(s,6.8,d*5.6,1,6.8,d*5.6,12.4,.8,.8,wood) limb(s,d*5.6,-6.8,1,d*5.6,-6.8,12.4,.8,.8,wood) end limb(s,6.8,-5.6,1.4,6.8,5.6,12,.7,.7,wood) limb(s,-5.6,-6.8,1.4,5.6,-6.8,12,.7,.7,wood) end)
thing('table',40,34,function(s) for d=-1,1,2 do for e=-1,1,2 do limb(s,d*7,e*7,0,d*7,e*7,9,1.1,1.1,wood) end end box(s,0,0,10,19,19,2,wood2) egg(s,3,-3,12,2.6,2.6,.7,0xe8e0d0) limb(s,-4,4,11,-4,4,14.4,1.4,1.2,0xb8c0d0) ball(s,2.6,-3,12.8,1.3,0xb06a3a) end)
thing('chair',24,30,function(s) for d=-1,1,2 do for e=-1,1,2 do limb(s,d*3.4,e*3.4,0,d*3.4,e*3.4,6,.8,.8,wood) end end box(s,0,0,6.6,9,9,1.6,wood2) box(s,0,4,12.4,8.4,1.4,10,wood2) end)
thing('bed',50,42,function(s) box(s,0,0,3.5,24,15,5,wood) box(s,0,0,7,22,13.6,3,0xf0e8dc) box(s,3.5,0,8.4,15,14,2.4,0x4a6ab0) egg(s,-7.6,0,9.4,3,4.6,1.7,0xffffff) box(s,-12,0,8,1.6,15,13,wood2) end)
for v=1,2 do thing('shelf_'..v,34,50,function(s) box(s,0,3,16,17,8,32,wood) for k=0,3 do box(s,0,-1.2,5+k*7.4,15,2,6,0x3a2620) for i=0,5 do local c=v==1 and ({0xb03a3a,0x3a6ab0,0x4a9a5a,0xd0a040,0x7a4a9a,0xd8d0c0})[(i+k*2)%6+1] or ({0x7ac8e8,0xe07a5a,0x9ad06a,0xd8d0c0,0xc88ae0,0xf0d060})[(i+k)%6+1]
  if v==1 then box(s,-6+i*2.4,-2,5+k*7.4,2,2,4+hash(i,k,1)*1.6,c) elseif i%2==0 then ball(s,-6+i*2.6,-2,4+k*7.4,1.7,c) limb(s,-6+i*2.6,-2,5+k*7.4,-6+i*2.6,-2,7+k*7.4,.6,.6,c) end end end end) end
thing('counter',42,36,function(s)
  box(s,0,0,6,U,U*.62,12,0x593623)
  for i=-2,2 do box(s,i*4.5,0,6,4,14.6,9,wood) end
  for i=-1,1 do box(s,0,i*5.4,12.6,U,5.2,1.8,i==0 and 0x976236 or wood2) end
end)
thing('hearth',46,58,function(s) box(s,0,2,10,19,14,20,stone) box(s,0,3,28,11,9,18,0x86818e) box(s,0,-4.6,7,11,2,11,0x241820) for i=-2,2 do ball(s,i*2,-5.4,2.6,1.2,i%2==0 and 0xffb03a or 0xe8541c,true) end limb(s,-4,-6,2,4,-6,2,1.2,1.2,0x5a3a28) end)
thing('forge',50,56,function(s) box(s,0,1,6,21,17,12,stone) box(s,0,1,12.4,16,12,1.6,0x3a2a30) for i=1,12 do ball(s,cos(i*2.4)*6,1+sin(i*2.4)*4,13.2,1.6,i%3==0 and 0xffe27a or 0xff7a2a,true) end box(s,-3,6,24,11,6,24,0x86818e) limb(s,10,2,10,15,2,9,2.6,1,0x7a4a2c) end)
thing('anvil',32,28,function(s) limb(s,0,0,0,0,0,5,5,4.6,wood) box(s,0,0,7,6,5,4,iron) box(s,0,0,10.6,12,6,4,0x9aa4b8) limb(s,6,0,11,11,0,11.4,2,.6,0x9aa4b8) end)
thing('bench',42,38,function(s) for d=-1,1,2 do for e=-1,1,2 do limb(s,d*8,e*6,0,d*8,e*6,9,1.3,1.3,wood) end end box(s,0,0,10,21,16,2.6,wood2) limb(s,-6,-3,12.4,5,-1,12.4,.8,.7,0x9aa4b8) box(s,5,3,12.6,5,4,2,0xb9c4d6) limb(s,-5,4,12.4,2,5,12.4,1,1,0xd8b080) end)
thing('cauldron',36,38,function(s) for i=0,2 do local a=i*2.1 limb(s,cos(a)*5,sin(a)*5,4,cos(a)*7,sin(a)*7,0,1.1,1,0x3a3a48) end egg(s,0,0,9,8,8,7,0x454556) egg(s,0,0,14.6,6.4,6.4,1.2,0x7aff9a,true) ball(s,2,2,15.6,1.4,0xc8ffd4,true) ball(s,-2,-1,16,1,0xc8ffd4,true) for i=1,5 do ball(s,cos(i*1.25)*3,sin(i*1.25)*3,.6,1.2,i%2==0 and 0xffb03a or 0xe8541c,true) end end)
local function chestBody(s,open,c,m) box(s,0,0,4.4,17,11,8.6,c) for d=-1,1 do box(s,d*7,0,4.4,1.8,11.6,8.8,m) end
  if open then box(s,0,0,8.4,14.6,9,1,0x201420) for i=1,6 do ball(s,cos(i*2.4)*4,sin(i*2.4)*2.4,8.6,1.2,0xf0c040) end box(s,0,6.6,12,17,2.6,8.6,c) else limb(s,-7.6,0,9,7.6,0,9,5.4,5.4,c) for d=-1,1 do limb(s,d*7-.6,0,9,d*7+.6,0,9,5.8,5.8,m) end box(s,0,-6,7.6,3.4,1.4,4,0xf0c040) end end
thing('chest',36,34,function(s) chestBody(s,false,0x96603a,iron) end) thing('chest_open',36,38,function(s) chestBody(s,true,0x96603a,iron) end) thing('strongbox',36,34,function(s) chestBody(s,false,0x5a6a84,0xe0b040) end)
thing('hay',42,36,function(s) for i=0,3 do egg(s,0,0,3+i*4,10-i*2,10-i*2,4,0xd8b04a) end for i=1,18 do local a=i*2.4 limb(s,cos(a)*8,sin(a)*8,3+i%4*3,cos(a)*10,sin(a)*10,1+i%4*3,.5,.4,i%2==0 and 0xf0d070 or 0xb88f38) end end,{grain=90})
local function fence(name,ax) thing(name,40,32,function(s) local function p(a,z) if ax then return a,0,z end return 0,a,z end
  for d=-1,1,2 do local x,y=p(d*6,0) limb(s,x,y,0,x,y,13,1.3,1.1,wood) end for k=0,1 do local x,y,z=p(-U/2,5+k*5) local a,b,c=p(U/2,5+k*5) limb(s,x,y,z,a,b,c,.95,.95,wood2) end end) end
fence('fence_x',true) fence('fence_y',false)
for v=1,3 do thing('grave_'..v,30,34,function(s) egg(s,3,0,.8,9,5.4,1.6,0x6a5442) if v==1 then box(s,-5,0,7,3,9,13,stone) limb(s,-6,0,13.6,-4,0,13.6,4.6,4.6,stone) elseif v==2 then box(s,-5,0,9,2.6,3,18,stone) box(s,-5,0,12,2.6,10,3,stone) else box(s,-5,1,5,3,9,9,0x86818e,.2) end end,{grain=93+v}) end
thing('statue',42,72,function(s) box(s,0,0,4,17,17,8,stone) box(s,0,0,9,13,13,3,0xb4afb8) local k={skin=0xb8b4c0,shirt=0xa8a4b0,legs=0xa8a4b0,boots=0x9894a0,cloak=0x9894a0,helm='helm',helmc=0xb8b4c0,weapon='sword',shape='longsword',metal=0xc8c4d0,fit=0xa8a4b0,shield=0x9894a0,board='kite',rim=0xc8c4d0,crest=0xc8c4d0,sleeve=0xa8a4b0,eye=0x6a6674}
  figure(s,k,0,0,10) end,{grain=97})
-- The cloth of a banner hangs from its rod, so the wave grows toward the lower end. Frame 0 also serves as the still picture.
for v=1,2 do for f=0,5 do thing('banner_'..v..(f>0 and '_wave'..f or ''),30,58,function(s)
  limb(s,0,0,0,0,0,46,1.1,1,wood) limb(s,0,-7,42,0,7,42,.9,.9,wood) ball(s,0,0,47.6,1.7,gold)
  local c=v==1 and 0x2f7a6a or 0x7a1a3a
  local function wave(i) return 1.4+sin(i*.9-f*pi/3)*(.35+i*.2) end
  for i=0,5 do quad(s,{wave(i),-6,41-i*4},{wave(i),6,41-i*4},{wave(i+1),6,37-i*4},{wave(i+1),-6,37-i*4},c) end
  local d=wave(2.4)-wave(0)
  for i=0,2 do limb(s,2.6+d,-2+i*2,33,2.6+d,-2+i*2,27+abs(i-1)*2,.8,.6,gold) end limb(s,2.6+d,-3,29,2.6+d,3,29,.7,.7,gold)
end,{grain=17}) end end
-- The embers of a fire. The game draws the moving flames above them.
local function embers(s,z,r) for i=1,9 do local a,q=i*2.4,r*sqrt(i/9) ball(s,cos(a)*q,sin(a)*q,z+(9-i)*.12,1.5,i%3==0 and 0xffb03a or i%3==1 and 0xe8541c or 0x9c2a18,true) end end
thing('campfire',34,34,function(s) for i=0,7 do local a=i*.785 ball(s,cos(a)*8,sin(a)*8,1.4,2,stone) end for i=0,2 do local a=i*1.047 limb(s,cos(a)*6,sin(a)*6,1.6,-cos(a)*6,-sin(a)*6,3,1.2,1.2,0x5a3a28) end embers(s,2.6,3.6) end)
thing('tent',70,56,function(s) quad(s,{-15,-13,0},{-15,0,24},{15,0,24},{15,-13,0},0xc8b088) quad(s,{-15,13,0},{-15,0,24},{15,0,24},{15,13,0},0xa89068) tri(s,{15,-13,0},{15,13,0},{15,0,24},0x9a8460) tri(s,{15.4,-5,0},{15.4,5,0},{15.4,0,17},0x2a1e20) limb(s,-17,0,24.6,17,0,24.6,.9,.9,wood) end)
thing('cart',56,42,function(s) box(s,0,0,9,20,14,2,wood2) for d=-1,1,2 do box(s,0,d*7,12,20,1.4,6,wood) for i=0,9 do local a=i*.628 limb(s,cos(a)*6-2,d*8.6,6+sin(a)*6,cos(a+.63)*6-2,d*8.6,6+sin(a+.63)*6,1,1,wood) end for i=0,2 do local a=i*1.047 limb(s,cos(a)*6-2,d*8.6,6+sin(a)*6,-cos(a)*6-2,d*8.6,6-sin(a)*6,.6,.6,wood2) end limb(s,10,d*5,9,20,d*4,3,.9,.8,wood) end for i=1,7 do ball(s,cos(i*2.4)*5,sin(i*2.4)*4,12,3,i%2==0 and 0xd8b04a or 0xb8d06a) end end)
thing('dummy',30,44,function(s) limb(s,0,0,0,0,0,12,1.3,1.3,wood) limb(s,0,0,12,0,0,24,4.4,4,0xd0a860) limb(s,0,-9,22,0,9,22,1.5,1.5,wood) ball(s,0,0,30,4,0xdcb870) dot(s,4,0,18,0xc83a3a,2,2,2) end,{grain=99})
thing('altar',46,44,function(s) box(s,0,0,2,22,22,4,0xc8c4cc) box(s,0,0,9,14,14,10,0xdad6de) box(s,0,0,15,18,18,2,0xe8e4ea) for d=-1,1,2 do limb(s,5,d*6,16,5,d*6,21,1,1,0xfff4e0) end limb(s,-2,0,16,-2,0,28,1.3,1,gold) limb(s,-2,-4,24,-2,4,24,1,1,gold) ball(s,-2,0,30,2,0xfff4b0,true) end)
local signs={
  smith=function(s) box(s,1,1.6,27,7,1.4,2.6,0xc8d0e0) box(s,1,1.8,24.6,4,1.2,2.6,0xc8d0e0) end,
  bow=function(s) for i=-3,2 do limb(s,2-i*i*.3,1.8,25+i*1.4,2-(i+1)^2*.3,1.8,25+(i+1)*1.4,.7,.7,0xf0c060) end end,
  mage=function(s) for i=0,3 do local a=i*pi/4 limb(s,cos(a)*4,1.8,25+sin(a)*4,-cos(a)*4,1.8,25-sin(a)*4,.7,.7,0xffe07a) end end,
  heal=function(s) box(s,0,1.8,25,8,1.2,2.6,0xf46a6a) box(s,0,1.8,25,2.6,1.2,8,0xf46a6a) end,
  inn=function(s) box(s,-.4,1.8,24.6,5,1.2,6,0xf0c050) box(s,-.4,2,28,5.6,1.2,2,0xffffff) limb(s,3,1.8,26.6,3,1.8,23,.8,.8,0xf0c050) end,
  bank=function(s) for i=0,2 do ball(s,i*2.6-2.6,1.4,24+i%2*2.6,2,0xf4c840) end end,
  stable=function(s) for i=0,6 do local a=pi*(-.1+i*.2) limb(s,cos(a)*3.4,1.8,24.6+sin(a)*3.4,cos(a+.5)*3.4,1.8,24.6+sin(a+.5)*3.4,.8,.8,0xd8dce8) end end,
  goods=function(s) ball(s,0,1.4,24,3.2,0xd8b080) limb(s,0,1.4,26,0,1.4,28.6,1,1.6,0xd8b080) end}
local function sign(name,fn)
  thing('sign_'..name,34,46,function(s)
    limb(s,-8,3.6,0,-8,3.6,34,1.2,1.1,wood)
    limb(s,-8,3.6,32,7,3.6,32,.9,.9,wood)
    box(s,0,3.6,25,13,1.6,12,0x3f5a52)
    fn(s)
  end)
end
-- The packs draw the signs of their shops.
for _,t in ipairs(D.things) do local k=t.name:match('^sign_(.+)') if k and signs[k] then sign(k,signs[k]) end end
thing('bones',28,18,function(s) for i=0,3 do limb(s,i*3-6,-4,1,i*3-5,4,1,.8,.8,0xe8dcc0) end limb(s,-7,0,1,6,0,1,.8,.8,0xe8dcc0) ball(s,8,2,2.4,2.6,0xf1e6c8) dot(s,10.4,1.4,2.6,ink,1) end)
for v=1,2 do thing('web_'..v,36,36,function(s) for i=0,6 do local a=i*.45+v limb(s,0,0,14,cos(a)*13,sin(a)*4,14+sin(a*2)*13,.4,.4,0xdcd8e8) end for k=1,3 do for i=0,5 do local a=i*.45+v local r=k*3.6 limb(s,cos(a)*r,sin(a)*r*.3,14+sin(a*2)*r,cos(a+.45)*r,sin(a+.45)*r*.3,14+sin(a*2+.9)*r,.35,.35,0xc8c4dc) end end end,{outline=false}) end
thing('candles',24,22,function(s) for i=0,3 do local x,y,z=cos(i*2)*4,sin(i*2)*4,5+i%3*2 limb(s,x,y,0,x,y,z,1.2,1.1,0xf4ecd8) end end)
thing('pillar',36,62,function(s) box(s,0,0,2,14,14,4,0x86818e) for i=0,10 do egg(s,0,0,5+i*3.4,4.8,4.8,2.4,i%5==0 and 0xa8a3ae or stone) end box(s,0,0,43,13,13,3.4,0xb4afb8) end,{grain=101})
for v=1,2 do thing('rubble_'..v,34,22,function(s) for i=1,7 do box(s,cos(i*2.4+v)*8,sin(i*2.4+v)*7,1.8,4,4,3.6,i%2==0 and stone or 0x74707e,i) end end,{grain=102+v}) end
thing('sarcophagus',52,42,function(s) box(s,0,0,5,26,13,10,stone) box(s,0,0,11,27.6,14.6,2.4,0xb4afb8) limb(s,-6,0,13,6,0,13,2.4,2,0xc4c0c8) ball(s,-9,0,13.6,2.6,0xc4c0c8) end,{grain=105})
thing('brazier',26,42,function(s) for i=0,2 do local a=i*2.1 limb(s,cos(a)*4.6,sin(a)*4.6,0,0,0,14,1,1,0x4a4a5c) end egg(s,0,0,16,6,6,3,0x5a5a6c) embers(s,18,3.6) end)
thing('throne',44,66,function(s) box(s,0,0,2,20,20,4,0x4a4164) box(s,0,1,8,13,12,8,0x5c5278) box(s,0,7,22,13,3,34,0x4a4164) box(s,0,5.2,21,8,1,26,0x8a2444) for d=-1,1,2 do box(s,d*7,0,13,2.4,12,4,0x6d628a) limb(s,d*6,7,38,d*8,7,48,1.6,.4,gold) end limb(s,0,7,39,0,7,50,1.7,.4,gold) end)
thing('cavemouth',92,78,function(s)
  for i=0,9 do local a=pi*i/9 local x,z=cos(a)*24,sin(a)*32 box(s,x,4+sin(i*2)*2,z*.8+4,15,16,14,i%2==0 and 0x74707e or 0x827e8c,i*.7) end
  box(s,0,12,16,40,12,34,0x6a6674) egg(s,0,1,8,13,5,19,0x0e0a16) for d=-1,1,2 do limb(s,d*15,-9,0,d*15,-9,16,1.1,1,wood) limb(s,d*15,-9,16,d*15,-9,18,1.7,1.9,0x3a2a30) ball(s,d*15,-9,18.8,1.3,0xffb03a,true) end
end,{foot=16,grain=110})
thing('down',40,30,function(s) box(s,0,0,.6,21,21,1.2,stone) for i=0,4 do box(s,-7+i*3.4,0,1.4-i*.02,3.4,16,1,mul(0x86818e,1-i*.19)) end box(s,8.6,0,1.6,3,16,.6,0x0e0a16) end)
thing('up',46,46,function(s) for i=0,5 do box(s,8-i*3.4,0,(i+1)*1.7,3.4,18,(i+1)*3.4,mix(0x7a7584,0xc4c0c8,i/5)) end end)
thing('mound',34,22,function(s) egg(s,0,0,1,9,7,4,0x8a6444) limb(s,-5,-5,6,5,5,6,1,1,0xc83a3a) limb(s,-5,5,6,5,-5,6,1,1,0xc83a3a) end,{grain=112})
thing('pedestal',32,40,function(s) box(s,0,0,1.6,15,15,3.2,stone) limb(s,0,0,3,0,0,15,4,3.4,0xb4afb8) box(s,0,0,17,11,11,3,0xc4c0c8) end)
thing('boat',64,44,function(s) for i=-6,6 do local w=6.4*(1-(i/7)^2) local z=2+abs(i)^2*.09 for d=-1,1,2 do limb(s,i*2.3,d*w,z,i*2.3,d*(w+1),z+4.4,1.5,1.1,i%2==0 and wood or 0x7d5230) end egg(s,i*2.3,0,z,1.6,max(1,w),1,0x6d4529) end for d=-1,1,2 do box(s,d*5,0,5.6,2.6,12,1,wood2) limb(s,0,d*6,6,-4,d*15,2,.8,.8,wood2) end end)
thing('trough',36,26,function(s) box(s,0,0,3.4,20,9,6.6,wood) box(s,0,0,6.8,17,6.4,.6,0x5ab0e0) end)
thing('logs',40,30,function(s) for i=0,5 do local y,z=({-6,0,6,-3,3,0})[i+1],({3,3,3,8,8,13})[i+1] limb(s,-9,y,z,9,y,z,2.9,2.9,0x8a5f3c) egg(s,11,y,z,.8,2.5,2.5,0xe0bc8c) end end)
thing('houseplot',30,38,function(s) limb(s,0,0,0,0,0,22,1.2,1.1,wood) box(s,0,0,18,1.8,14,9,wood2) box(s,1.2,0,18,.6,8,1,0x4a2c1e) box(s,1.2,0,20.6,.6,9,1,0x4a2c1e) end)
-- Things of the caves. The rope ends in the dark above, and daylight falls beside it.
thing('rope',34,104,function(s)
  egg(s,0,0,.3,8,8,.6,0x6e6a7c)
  for i=0,15 do local z=4+i*6 local x=sin(i*.5)*.9*(1-i/16) limb(s,x,0,z,sin((i+1)*.5)*.9*(1-(i+1)/16),0,z+6,1.25,1.25,mul(i%2==0 and 0xd8b478 or 0xb48c52,1-max(0,i-7)*.095)) end
  for _,z in ipairs{15,33,51} do ball(s,0,0,z,2.2,0xe0bc80) end
  for i=0,8 do local a=i*.7 limb(s,cos(a)*5,sin(a)*4.4,1.4+i*.12,cos(a+.7)*5,sin(a+.7)*4.4,1.5+i*.12,1.2,1.2,i%2==0 and 0xc8a066 or 0xa88048) end
end,{grain=120})
for _,name in ipairs{'shaft','shaft_open'} do thing(name,58,66,function(s)
  egg(s,0,0,.5,11,11,.7,0x0b0812)
  for i=0,13 do local a=i*.4488 box(s,cos(a)*11.4,sin(a)*11.4,2,5.4,4.6,3+i%3,i%2==0 and stone or 0x7c7886,a) end
  for i=0,2 do local a=i*2.094+.5 limb(s,cos(a)*12,sin(a)*12,1,0,0,41,1.5,1.2,i==1 and wood2 or wood) end
  for i=0,3 do ball(s,0,0,39+i*.9,2.2,0xb48c52) end
  egg(s,0,0,35,2.7,1.3,2.7,0x5c5a6c)
  if name=='shaft_open' then
    for i=0,5 do limb(s,2,0,35-i*6,2,0,29-i*6,1.1,1.1,i%2==0 and 0xe0bc80 or 0xb48c52) end
    for i=0,5 do local a=i*1.05 limb(s,14+cos(a)*2.6,-4+sin(a)*2.6,1.4+i*.3,14+cos(a+1.05)*2.6,-4+sin(a+1.05)*2.6,1.5+i*.3,1,1,0xc8a066) end
  end
end,{grain=121}) end
for v=1,2 do thing('stalagmite_'..v,44,58,function(s)
  for i,q in ipairs(v==1 and {{-6,4,19,3.6},{0,0,38,5.2},{6,5,13,3},{4,-7,24,3.6}} or {{-7,-4,30,4.4},{1,0,25,4.8},{7,4,17,3.4},{-1,8,10,2.8}}) do
    local x,y,h,r=q[1],q[2],q[3],q[4]
    egg(s,x,y,.8,r*1.5,r*1.4,1.6,0x5f586c)
    limb(s,x,y,0,x+.6,y,h,r,.5,mul(0x857d92,.78+i*.07))
    -- Water left lighter lines on the stone.
    for k=0,2 do local w=k*1.3+i limb(s,x+cos(w)*r*.8,y+sin(w)*r*.8,1,x+.6+cos(w)*.4,y+sin(w)*.4,h*(.55+k*.13),r*.34,.3,k==0 and 0xa9a2b4 or 0x6a6278) end
  end
end,{grain=122+v}) end
for v=1,2 do thing('icespike_'..v,42,56,function(s)
  for i=0,6 do
    local a=i*2.4+v local r=i==0 and 0 or 3+i*.8 local L=i==0 and 33 or 11+(i*7+v*5)%14
    local x,y=cos(a)*r,sin(a)*r
    limb(s,x,y,0,x*1.5,y*1.5,L,3.6-i*.22,.35,i%3==0 and 0xb8e8ff or i%3==1 and 0x84c4ee or 0x6aa8dc,i%2==0)
    limb(s,x+1,y-1,1,x*1.45+.6,y*1.45-.6,L*.72,1.1,.3,0xf0fbff,true)
  end
  egg(s,0,0,.8,9,8,1.4,0xa8cfe8)
end,{grain=125+v}) end
for v=1,2 do thing('roots_'..v,60,52,function(s)
  -- Each row is an arch: its two ends, its height and its width at the thick end.
  for i,q in ipairs(v==1 and {{-11,-3,9,4,17,3.4},{-4,10,8,-8,11,2.7},{-10,6,0,-10,7,2.1},{2,9,13,-1,8,1.8}} or {{-9,7,10,-6,14,3.2},{-12,-2,3,9,9,2.5},{0,-10,11,3,18,2.8},{-6,-9,-1,4,6,1.8}}) do
    local px,py,pz=q[1],q[2],-1
    for k=1,12 do
      local u=k/12
      local x=q[1]+(q[3]-q[1])*u+sin(u*7+i)*1.3 local y=q[2]+(q[4]-q[2])*u+cos(u*6+i*2)*1.3
      local z=sin(u*pi)^.8*q[5]-1
      local r=q[6]*(1-u*.55)
      limb(s,px,py,pz,x,y,z,r+.1,r,mul(i%2==0 and 0x8a6344 or 0x6e4c34,.74+max(0,z)*.026))
      if k%4==2 then local w=i*2+k limb(s,x,y,z,x+cos(w)*5,y+sin(w)*5,max(-1,z-5-i),r*.42,.3,0x94704e) end
      if k%5==3 then ball(s,x,y,z+r*.7,r*.6,0x6f8a48) end
      px,py,pz=x,y,z
    end
  end
end,{grain=128+v}) end
-- Flames in fine pixels. The noise rises by one full period in the loop, so the frames repeat without a jump.
local function flames(name,w,h,count,seed)
  local n1,n2=lattice(seed,5),lattice(seed+1,13)
  for f=0,count-1 do
    local s=S.new(w,h,w/2,h-1) s.density=2
    local rise=f/count*N
    for y=0,h-1 do for x=0,w-1 do
      local u,v=(x+.5)/w*2-1,(h-y-.5)/h                 -- v is 0 at the foot and 1 at the tip.
      local bend=(n1(1.3,v*1.6-rise+N)-.5)*1.5*v
      local wide=(1-v)^.8*(.3+.7*min(1,v*5+.2))
      local heat=1-abs(u+bend)/max(.05,wide)+(n2(u*1.4+N,v*2.6-rise+N)-.5)*(.5+1.1*v)-v*.22
      local c=heat>.74 and 0xfff4c0 or heat>.5 and 0xffd24a or heat>.27 and 0xff9a2a or heat>.1 and 0xe8541c or heat>.02 and 0x9c2a18
      if c then put(s,x,y,c) end
    end end
    keep(name..'_'..f,s,true)
  end
end
flames('blaze',22,34,8,711) flames('flame',14,20,8,723) flames('wick',6,10,8,737)
-- A chimney stands on a roof.
thing('chimney',24,34,function(s) box(s,0,0,8,6.6,6.6,16,stone) box(s,0,0,16.4,8,8,2,0x86818e) box(s,0,0,17.5,4.4,4.4,.6,0x1c1420) end,{grain=119})
-- Effects.
thing('bolt_fire',16,16,function(s) ball(s,0,0,0,4.4,0xff7a2a,true) ball(s,1,0,1,2.6,0xffe27a,true) end,{foot=8,outline=false})
thing('bolt_frost',16,16,function(s) ball(s,0,0,0,4,0x6ac8ff,true) ball(s,1,0,1,2.2,0xffffff,true) end,{foot=8,outline=false})
thing('bolt_venom',16,16,function(s) ball(s,0,0,0,3.8,0x7ad84a,true) ball(s,1,0,1,2,0xe4ffb0,true) end,{foot=8,outline=false})
thing('bolt_star',18,18,function(s) for i=0,3 do local a=i*pi/4 limb(s,0,cos(a)*7,sin(a)*7,0,-cos(a)*7,-sin(a)*7,.9,.9,0xffe9a0,true) end ball(s,0,0,0,3,0xffffff,true) end,{foot=9,outline=false})
thing('arrow',30,30,function(s) limb(s,-9,0,0,7,0,0,.7,.7,0xd8b080) limb(s,7,0,0,11,0,0,1.5,.3,0xd8e0f0) for d=-1,1,2 do limb(s,-9,0,0,-12,d*2,0,.8,.5,0xf0f0f0) end end,{foot=15})
thing('web_shot',20,20,function(s) for i=0,5 do local a=i*1.05 limb(s,0,0,0,0,cos(a)*6,sin(a)*6,.6,.4,0xf0ecff) end ball(s,0,0,0,2.6,0xffffff) end,{foot=10,outline=false})
thing('hook',10,10,function(s) ball(s,0,0,0,2,0xe04a3a) end,{foot=5})
do -- Alpha values 1 to 12 hold falloff for the light and shadow sprites.
  local function soft(name,w,h,ox,oy)
    local s=S.new(w,h,ox,oy)
    for y=0,h-1 do for x=0,w-1 do
      local d=((x+.5)*2/w-1)^2+((y+.5)*2/h-1)^2
      if d<1 then put(s,x,y,0xffffff,floor(12*(1-d)^2+.5)) end
    end end
    keep(name,s)
  end
  for i,r in ipairs({10,16,23,33}) do soft('shadow_'..i,r*2,r,r-2,floor(r/2)-1) end
  soft('halo',32,32,16,16)
  soft('lamplight',112,52,56,26)
  local s=S.new(4,4,2,2) for i=0,15 do put(s,i%4,floor(i/4),0xffffff) end keep('white',s,true)
  s=S.new(32,16,16,8) for y=0,15 do for x=0,31 do local d=abs(x+.5-16)/16+abs(y+.5-8)/8 if d<=1 and d>.86 then put(s,x,y,0xffffff) end end end keep('cursor',s,true)
  s=S.new(32,16,16,8) for y=0,15 do for x=0,31 do if abs(x+.5-16)/16+abs(y+.5-8)/8<=1 then put(s,x,y,0xffffff) end end end keep('diamond',s,true)
  -- The stone edge of a pool below the far right side of its tile. The left side uses the mirror image.
  s=S.new(32,26,0,0) s.density=2
  for x=0,31 do for k=0,9 do
    local row=floor((k-2)/4)
    local joint=k>1 and ((k-2)%4==3 or (x+row*7)%11==0)
    local c=k==0 and 0xd6d0da or k==1 and 0xa8a2b0 or joint and 0x35303e or mul(0x7c7688,(k<6 and .92 or .66)+hash(x,k,77)*.16)
    put(s,x,floor(x/2)+k,c)
  end end
  keep('poolrim',s,true)
end

-- Signs for the sky beside the clock, 10 by 10 logical pixels in fine pixels.
do
  local function sign(name,fn)
    local s=S.new(20,20,10,10) s.density=2
    local function disc(x,y,r,c) for j=0,19 do for i=0,19 do if (i+.5-x)^2+(j+.5-y)^2<=r*r then put(s,i,j,c) end end end end
    local function cloud(y,c,light) disc(6,y+2,3.6,c) disc(14,y+2.4,3.4,c) disc(10,y,4.6,c) for i=4,15 do put(s,i,y+5,c) end disc(9,y-1.4,2.6,light) end
    fn(disc,cloud,function(x,y,c,a) put(s,x,y,c,a) end)
    -- A dark edge keeps the sign clear on snow and on sand.
    local edge={}
    for y=0,19 do for x=0,19 do if s.px[(y*20+x)*4+3]==0 then
      for d=0,3 do local a,b=x+({1,-1,0,0})[d+1],y+({0,0,1,-1})[d+1] if a>=0 and b>=0 and a<20 and b<20 and s.px[(b*20+a)*4+3]>0 then edge[#edge+1]={x,y} break end end
    end end end
    for _,q in ipairs(edge) do put(s,q[1],q[2],ink) end
    keep('sky_'..name,s,true)
  end
  local pale,white2,grey,dark=0xc8d2e6,0xf4f8ff,0x9aa4bc,0x6a7088
  local function sun(disc,p,x,y,r) for i=0,7 do local a=i*pi/4 for k=r+1.6,r+3.4,.5 do p(floor(x+cos(a)*k),floor(y+sin(a)*k),0xffc23a) end end disc(x,y,r,0xffd24a) disc(x-.8,y-.8,r*.55,0xfff2b0) end
  sign('sun',function(disc,_,p) sun(disc,p,10,10,4.6) end)
  sign('moon',function(disc,_,p) disc(10,10,7,0xdfe6ff) disc(8,8,3,0xffffff) for j=0,19 do for i=0,19 do if (i+.5-13.4)^2+(j+.5-7.6)^2<=5.6^2 then p(i,j,0,0) end end end end)
  sign('cloudy',function(disc,cloud,p) sun(disc,p,13,6.4,3.2) cloud(11,pale,white2) end)
  sign('dim',function(_,cloud) cloud(9,grey,pale) end)
  sign('rain',function(_,cloud,p) cloud(6,grey,pale) for i=0,2 do for k=0,3 do p(5+i*4-floor(k/2),14+k+i%2,0x6ab8ff) end end end)
  sign('storm',function(_,cloud,p) cloud(6,dark,grey) for i,q in ipairs{{11,11},{10,12},{10,13},{9,14},{10,14},{11,14},{10,15},{9,16},{9,17},{8,18}} do p(q[1],q[2],0xffe04a) p(q[1]+1,q[2],0xffe04a) end end)
  sign('snow',function(_,cloud,p) cloud(6,pale,white2) for i=0,2 do local x,y=5+i*4,15+i%2*2 p(x,y,white2) p(x+1,y,white2) p(x,y+1,white2) p(x+1,y+1,white2) end end)
  sign('mist',function(_,_,p) for k=0,2 do for i=1+k%2*2,16+k%2*2 do local y=floor(4.5+k*5+sin(i*.75)*1.3) p(i,y,white2) p(i,y+1,pale) end end end)
  sign('ash',function(_,cloud,p) cloud(6,0x5c5866,0x847e90) for i,q in ipairs{{5,14},{9,16},{13,14},{7,18},{12,18}} do p(q[1],q[2],i%2==0 and 0xff8a3a or grey) p(q[1]+1,q[2],i%2==0 and 0xffb04a or grey) end end)
  sign('dust',function(_,_,p) for k=0,2 do local y=5+k*5 for i=k%2*3+1,14 do p(i,y,0xf6d894) p(i,y+1,0xd8a858) end for j=0,9 do local a=pi/2-j*.42 p(floor(14.5+cos(a)*2.6),floor(y-1.6+sin(a)*2.4),0xf6d894) end end end)
end
-- The icons share the figure scale. The interface fits the trimmed sprite to its slot.
local function icon(name,fn,o)
  thing('i_'..name,52,52,function(s) s.oy,s.k,s.density=26,2,2 fn(s) end,{face=(o or {}).face or math.rad(300),grain=(o or {}).grain})
end
-- A weapon or a shield in two sizes, from the same model as the figures. The slots of the screen show the small one, and the pack shows the big one.
-- as gives the icon another name.
local function arm(kind,name,as)
  for _,size in ipairs{32,48} do
    keep('i_'..(as or name)..(size>32 and '_big' or ''),(Arms.picture(kind,name,{},Arms.scale(kind,name,size),size+2,size+2)))
  end
end
-- A piece of armour in two sizes, from the same model. part is its place on the body, such as head, and as is the name of the icon.
local function piece(part,form,as)
  for _,size in ipairs{32,48} do
    local o={[Plates.option[part]..'f']=0xc8963c}
    keep('i_'..(as or form)..(size>32 and '_big' or ''),(Plates.picture(part,form,o,Plates.scale(part,form,size),size+2,size+2)))
  end
end
for _,name in ipairs(Arms.order) do arm('weapon',name) end
for _,name in ipairs(Arms.shieldOrder) do arm('shield',name) end
arm('weapon','pick') arm('weapon','rod') arm('weapon','forge_hammer','hammer')
icon('shovel',function(s) S.face(s,math.rad(270)) limb(s,5,0,6,-2,0,-2,.9,.9,wood) egg(s,-4,0,-4,3,1.4,3.4,0x9aa4b4) end)
local function vest(name,c,t) icon(name,function(s) S.face(s,math.rad(20)) limb(s,0,0,-4,0,0,2,4,4.4,c) for d=-1,1,2 do limb(s,0,d*4,3,0,d*7,0,2.2,1.8,c) end dot(s,4,-.5,2,t,3,2,2) dot(s,4,-.5,-1,t,3,2,2) end) end
piece('body','leather') piece('body','studded') piece('body','ringmail','mail') piece('body','chainmail','chain') piece('body','plate') piece('body','drakescale','scale')
piece('body','fluted','fluted_plate') piece('hands','iron','gauntlets') piece('shins','iron','greaves') piece('feet','iron','warboots') piece('barding','steel','barding')
piece('head','helm') piece('head','great') piece('head','dragon','dragonhelm') piece('head','visored','visored_helm') piece('head','winged','winged_helm') piece('head','horned','horned_helm')
for _,set in ipairs{'warden','dusk','bale','rime','bone','leafsteel','firstfire','wyrmscale'} do
  piece('body',set,set..'_plate') piece('head',set,set..'_helm') piece('hands',set,set..'_gauntlets') piece('shins',set,set..'_greaves')
end
local function helm(name,c,p) icon(name,function(s) S.face(s,math.rad(25)) egg(s,0,0,0,5.6,5.4,5.8,c) for d=-1,1,2 do dot(s,5.6,d*2,-.6,ink,3,2,1) end if p then for i=0,3 do ball(s,-1-i,0,5.6-i*.3,1.4,p) end end end) end
icon('ring',function(s) S.face(s,math.rad(30)) for i=0,11 do local a=i*.5236 ball(s,0,cos(a)*4,sin(a)*4-1,1.2,gold) end ball(s,1,0,4,2,0x65e0ff,true) end) icon('charm',function(s) S.face(s,0) for i=0,9 do local a=i*.628 ball(s,0,cos(a)*4.6,sin(a)*3.6+3,.7,gold) end ball(s,1,0,-2.4,3,0xe8506a,true) end)
local function flask(name,c) icon(name,function(s) ball(s,0,0,-2,4.6,c) limb(s,0,0,1,0,0,5,1.5,1.5,0xd8e8f0) limb(s,0,0,5,0,0,6.6,1.7,1.5,0xa87448) dot(s,3,-1,0,0xffffff,4,1,2) end) end
flask('heal',0xe0405a) flask('mana',0x4a7af0) flask('cure',0xf0c040) flask('vigor',0x5ac86a) flask('poison',0x9a5ad8) flask('swift',0x5ad8e0) flask('night',0xf4ecc0)
local function herb(name,c,g) icon(name,function(s) for i=-1,1 do limb(s,0,i,-6,0,i*4,1,.8,.6,0x5a8c44) ball(s,.6,i*4,2.4-abs(i),2.2,c,g) end end) end
herb('redcap',0xd8403a) herb('moonbell',0xb0a4ff,true) herb('frostfern',0x9ae4ff) herb('emberbloom',0xff8a3a,true)
icon('bonedust',function(s) egg(s,0,0,-3,6,6,3,0xe8dcc0) ball(s,1,1,0,2.4,0xf4ecd8) end) icon('berries',function(s) for i=0,5 do ball(s,cos(i*2.4)*3,sin(i*2.4)*3,i-3,2.3,i%2==0 and 0xe0405a or 0xf46a7a) end end)
icon('grain',function(s) for i=-2,2 do limb(s,0,i*.6,-6,0,i*2.2,3,.6,.5,0xc8a44a) limb(s,0,i*2.2,2,0,i*2.7,6,1.2,.7,0xecca62) end end) icon('cabbage',function(s) ball(s,0,0,0,5.4,0x7aae5a) ball(s,1.6,-1,1,3.8,0xa8d080) end,{grain=120})
local function lump(name,c,g) icon(name,function(s) box(s,0,0,-2,8,7,6,0x74717f,.5) for i=1,6 do ball(s,cos(i*2.4)*4,sin(i*2.4)*4,i%3*2-2,1.6,c,g) end end) end
lump('stone',0x8d8a98) lump('copper_ore',0xe08a4a) lump('iron_ore',0xb06a5a) lump('silver_ore',0xe4ecff) lump('ember_ore',0xff7a2a,true) lump('frost_ore',0x8ae4ff,true)
local function bar(name,c,g) icon(name,function(s) box(s,-1.6,2,-3,11,4.6,3.4,c,.3,g) box(s,1.6,-2.4,-3,11,4.6,3.4,c,.3,g) box(s,0,0,.6,11,4.6,3.4,c,.3,g) end) end
bar('copper',0xd8824a) bar('iron',0x9aa2b4) bar('silver',0xe4ecff) bar('ember',0xff7a2a,true) bar('frost',0x8ae4ff,true)
icon('log',function(s) limb(s,-5,2,-3,5,2,-3,2.4,2.4,0x8a5f3c) limb(s,-5,-3,-3,5,-3,-3,2.4,2.4,0x8a5f3c) limb(s,-5,0,1,5,0,1,2.4,2.4,0x9a6c44) end) icon('board',function(s) for i=0,2 do box(s,0,0,-4+i*3,13,5,2,i%2==0 and wood2 or 0xb88452,.2*i) end end)
icon('hide',function(s) S.face(s,0) egg(s,0,0,0,1.4,5,6,0xa87448) for d=-1,1,2 do limb(s,0,d*3,4,0,d*6.6,6,1.6,1,0xa87448) limb(s,0,d*3,-4,0,d*6.6,-6,1.6,1,0xa87448) end end) icon('wool',function(s) for i=1,8 do ball(s,cos(i*2.4)*3.6,sin(i*2.4)*3.6,i%3*2-2,2.8,0xf4efe2) end end) icon('clothroll',function(s) limb(s,-5,0,-1,5,0,-1,3.6,3.6,0xd8c8e0) egg(s,5,0,-1,.8,2,2,0x8a6a9a) end)
icon('scale_drake',function(s) S.face(s,0) for i=0,4 do egg(s,i*.4,(i%2)*4-2+(i>2 and 1 or 0),4-i*2,1.4,3,3,i%2==0 and 0xd8403a or 0xf07a3a) end end) icon('silk',function(s) for i=0,8 do local a=i*.7 limb(s,0,cos(a)*4.4,sin(a)*4.4,0,cos(a+2.4)*4.4,sin(a+2.4)*4.4,.7,.7,0xf0ecff) end end) icon('feather',function(s) S.face(s,0) limb(s,0,-5,-6,0,4,6,.6,.5,0xd8c8b0) for i=0,5 do limb(s,0,-2+i*1.1,-2+i*1.5,0,1.4+i*1.1,-3+i*1.5,.9,.5,0xf4f0e8) limb(s,0,-2+i*1.1,-2+i*1.5,0,-4+i*1.1,0+i*1.5,.9,.5,0xe0d8cc) end end)
icon('meat',function(s) limb(s,-3,0,-3,2,0,2,3.8,3,0xb8503a) limb(s,3,0,3,6,0,6,1,1,0xf1e6c8) ball(s,6,0,6.4,1.6,0xf1e6c8) end) icon('roast',function(s) limb(s,-3,0,-3,2,0,2,3.8,3,0x9a5a2c) limb(s,3,0,3,6,0,6,1,1,0xf1e6c8) ball(s,6,0,6.4,1.6,0xf1e6c8) end)
local function fish(name,c,b) icon(name,function(s) S.face(s,math.rad(270)) egg(s,-1,0,0,5.4,1.8,3,c) egg(s,-1,-.4,-1,4.4,1.8,1.8,b) tri(s,{4,0,0},{8,0,4},{8,0,-4},c) dot(s,-4,-1.6,.8,ink,2) end) end
fish('fish',0x6a9ac8,0xd8e8f0) fish('fish_red',0xe06a5a,0xf4d0b0) fish('fish_gold',0xf0b83a,0xfff0b0) fish('fish_cooked',0xb87a3a,0xe0b070)
icon('bread',function(s) egg(s,0,0,-1,6.4,4.4,4,0xc88a44) for i=-1,1 do limb(s,i*3,-2,2,i*3+1,2,2.6,.7,.7,0xf0cc88) end end) icon('stew',function(s) egg(s,0,0,-2,6,6,4.4,0x8a5a34) egg(s,0,0,1,5,5,1,0xd8823a) ball(s,1,1,1.6,1.4,0xf0d090) end) icon('pie',function(s) egg(s,0,0,-2,6.4,6.4,2.6,0xb0b8c8) egg(s,0,0,0,5.8,5.8,2.6,0xd89a4a) for i=0,2 do dot(s,i*2-2,0,2.6,0x8a2a3a,3) end end)
icon('gold',function(s) for i=1,9 do egg(s,cos(i*2.4)*4,sin(i*2.4)*4,-4+i*.8,2.6,2.6,.9,i%2==0 and 0xf4c840 or 0xe0a830) end end) icon('bandage',function(s) limb(s,0,-3,-1,0,3,-1,4,4,0xf0e8dc) egg(s,0,-3.6,-1,2,.8,2,0xc8b8a8) end) icon('arrows',function(s) S.face(s,math.rad(270)) for i=-1,1 do limb(s,-5+i,0,-6,3+i*3,0,5,.6,.6,0xd8b080) limb(s,3+i*3,0,5,4+i*3,0,7,1.2,.3,0xd8e0f0) limb(s,-5+i,0,-6,-6+i,0,-7,1,.8,0xe04a3a) end end)
icon('map',function(s) S.face(s,0) quad(s,{0,-6,-5},{0,6,-5},{0,6,5},{0,-6,5},0xe8cf98) limb(s,.4,-6,5,.4,6,5,1.2,1.2,0xd8b878) limb(s,.4,-6,-5,.4,6,-5,1.2,1.2,0xd8b878) for i=-1,1,2 do limb(s,.6,1,i*1.6,.6,4,-i*1.6,.5,.5,0xc83a3a) end limb(s,.6,-4,3,.6,-1,-1,.4,.4,0x7a5a3a) end)
icon('letter',function(s) S.face(s,0) quad(s,{0,-6,-4},{0,6,-4},{0,6,4},{0,-6,4},0xf4f0e4) limb(s,.4,-6,4,.4,0,0,.4,.4,0xb8a890) limb(s,.4,6,4,.4,0,0,.4,.4,0xb8a890) ball(s,.6,0,0,1.6,0xc83a3a) end) icon('waystone',function(s) egg(s,0,0,0,5,4.4,6,0x7a7f94) limb(s,4,-1,2,4,1,-2,.7,.7,0xffc93c,true) limb(s,4,1,2,4,0,0,.7,.7,0xffc93c,true) end) icon('tome',function(s) S.face(s,math.rad(20)) box(s,0,0,0,3.4,9,11,0x5a3a8a) box(s,.4,-.6,0,2,8.6,10,0xf0e8d0) box(s,1.6,0,0,.8,9,11,0x5a3a8a) ball(s,2,0,0,1.8,0xffd34a,true) end)
icon('deed',function(s) S.face(s,0) limb(s,0,-6,0,0,6,0,2.8,2.8,0xf0e0b8) limb(s,.6,-1,0,.6,1,0,3.1,3.1,0xc83a3a) end) icon('picklock',function(s) S.face(s,math.rad(270)) for i=0,1 do limb(s,-6+i*3,0,-5,2+i*3,0,4,.7,.6,0xb9c4d6) limb(s,2+i*3,0,4,4.4+i*3,0,2.4,.7,.5,0xb9c4d6) end end) icon('boatkit',function(s) for i=-3,3 do egg(s,i*1.9,0,-1+i*i*.24,1.6,3.4*(1-(i/4.4)^2),2,i%2==0 and wood or wood2) end end)
icon('gem_red',function(s) box(s,0,0,0,6,6,8,0xe0405a,.6) dot(s,2,-1,3,0xffffff,4) end) icon('gem_blue',function(s) box(s,0,0,0,6,6,8,0x4a8af0,.6) dot(s,2,-1,3,0xffffff,4) end) icon('gem_green',function(s) box(s,0,0,0,6,6,8,0x4ac878,.6) dot(s,2,-1,3,0xffffff,4) end) icon('pearl',function(s) ball(s,0,0,0,4.6,0xf4ecf4) dot(s,3,-1,2,0xffffff,3,2,2) end)
icon('horn',function(s) limb(s,-5,0,-3,0,0,-4,2.6,1.9,0xe8dcc0) limb(s,0,0,-4,5,0,2,1.9,.8,0xd8c49a) end) icon('trophy',function(s) S.face(s,math.rad(25)) egg(s,0,0,1,4.4,4,4.6,0xf1e6c8) for d=-1,1,2 do dot(s,4.4,d*1.8,1.4,ink,3,2,2) end limb(s,2,0,-3.6,3,0,-4.4,2.4,1.8,0xe4d8b8) end) icon('leash',function(s) S.face(s,0) for i=0,12 do local a=i*.5 ball(s,0,cos(a)*(5-i*.2),sin(a)*(5-i*.2),.9,0x9a6238) end end)
for i,c in ipairs({0x9ae05a,0xff8a3a,0xc88aff,0x8ae4ff,0xff5a3a,0xffd34a}) do icon('seal_'..i,function(s) S.face(s,0) egg(s,0,0,0,1.8,6.4,6.4,0xc09a4a) egg(s,1.4,0,0,1.2,4.6,4.6,0x5a4030) for k=0,i+1 do local a=k*2*pi/(i+2)+pi/2 limb(s,2.4,0,0,2.4,cos(a)*3.4,sin(a)*3.4,.9,.7,c,true) end end) end
-- A bundle stands for an item that has no picture yet.
icon('bundle',function(s) S.face(s,math.rad(25)) egg(s,0,0,-2,5.6,5.4,4.4,0xb08a5a) egg(s,0,0,1.6,3,3,1.8,0xc49c68) limb(s,0,0,2.6,0,0,4,1.5,1.7,0xb08a5a) for d=-1,1,2 do limb(s,0,0,4,.6,d*3.4,6.2,1.2,.7,0xc49c68) end egg(s,0,0,3,1.9,1.9,.6,0x8a3a34) end)
icon('training',function(s) S.face(s,math.rad(20)) box(s,0,0,0,3.4,9,11,0x8a3a3a) box(s,.4,-.6,0,2,8.6,10,0xf0e8d0) box(s,1.6,0,0,.8,9,11,0x8a3a3a) end)
-- Spell signs.
local function rune(name,c,fn) icon('s_'..name,function(s) S.face(s,0) egg(s,-1,0,0,1,8,8,mul(c,.34)) fn(s,function(a,b,d,e,r) limb(s,1,a,b,1,d,e,r or 1,(r or 1)*.7,c,true) end) end) end
rune('spark',0xffe27a,function(s,l) l(2,6,-2,1) l(-2,1,2,-1) l(2,-1,-2,-6) end) rune('mend',0x7aff9a,function(s,l) l(0,5,0,-5,1.4) l(-5,0,5,0,1.4) end) rune('lantern',0xfff0a0,function(s,l) for i=0,7 do local a=i*.785 l(cos(a)*3,sin(a)*3,cos(a)*6,sin(a)*6,.7) end ball(s,1,0,0,2,0xffffff,true) end) rune('ward',0x7ab8ff,function(s,l) l(-4,4,4,4) l(-4,4,-3,-2) l(4,4,3,-2) l(-3,-2,0,-6) l(3,-2,0,-6) end)
rune('ember',0xff7a2a,function(s,l) l(0,-5,-3,0,1.6) l(-3,0,0,6,1.2) l(0,-5,3,-1,1.6) l(3,-1,1,3) end) rune('venom',0x9ae05a,function(s,l) l(0,6,0,0,1) ball(s,1,0,-2,3.4,0x9ae05a,true) end) rune('swift',0x7af0e8,function(s,l) for i=-1,1 do l(-5,i*3.4,3+i,i*3.4,.8) end l(3,0,6,0,1.2) end) rune('cure',0xf8e07a,function(s,l) l(-4,-1,-1,-4,1.2) l(-1,-4,5,4,1.2) end)
rune('blink',0xc89aff,function(s,l) l(-5,-4,-1,-4) l(1,4,5,4) l(-3,-4,-3,1,.8) l(3,4,3,-1,.8) l(-2,1,2,-1,.6) end) rune('thorns',0x6acc5a,function(s,l) l(-5,-5,5,5) l(-2,-2,-4,2) l(1,1,4,-1) l(-3,5,2,-5) end) rune('homeward',0xffc060,function(s,l) l(-5,0,0,5) l(0,5,5,0) l(-3.4,0,-3.4,-5) l(3.4,0,3.4,-5) l(-3.4,-5,3.4,-5) end) rune('bind',0xffc93c,function(s,l) l(0,6,0,-1) l(-4,-1,4,-1) l(-4,-1,0,-6) l(4,-1,0,-6) end)
rune('storm',0xa0c8ff,function(s,l) l(-5,3,5,3,1.8) l(-1,1,-3,-3) l(-3,-3,0,-3) l(0,-3,-2,-7) l(4,1,2,-4,.8) end) rune('rime',0x9ae8ff,function(s,l) for i=0,2 do local a=i*1.047 l(cos(a)*6,sin(a)*6,-cos(a)*6,-sin(a)*6,.9) end end) rune('wisp',0xc8f4ff,function(s,l) ball(s,1,0,1,3.4,0xc8f4ff,true) l(-2,-2,-4,-6,1.2) l(1,-3,0,-6,1) end) rune('archway',0xffab3a,function(s,l) for i=0,7 do local a=i*.449 local b=(i+1)*.449 if i<7 then l(cos(a)*4.6,sin(a)*4.6,cos(b)*4.6,sin(b)*4.6) end end l(-4.6,0,-4.6,-5) l(4.6,0,4.6,-5) end)

-- The content packs draw their own sprites and icons.
packs('art',{S=S,M=M,D=D,keep=keep,put=put,thing=thing,icon=icon,arm=arm,piece=piece,vest=vest,helm=helm,flask=flask,figure=figure,rune=rune,sign=sign,have=function(name) return sprites[name]~=nil end,hash=hash,mul=mul,mix=mix,ink=ink,ISO=ISO})

-- Pack the sprites, tallest first. Equal sprites share one place.
-- The file holds only the used rows. With more than 2048 rows, the graphics chip must take a larger texture than OpenGL ES 3.1 promises.
local AW,AH=2048,4096
-- LuaJIT's file:close does not report the exit code of a pipe.
ffi.cdef[[
  void *popen(const char *command, const char *mode);
  size_t fwrite(const void *data, size_t size, size_t count, void *stream);
  int pclose(void *stream);
]]
local function writePNG(path,data,w,h)
  local cmd=('magick -size %dx%d -depth 8 rgba:- -define png:compression-filter=0 -define png:compression-level=9 -define png:exclude-chunks=date,time -strip PNG32:%s'):format(w,h,path)
  local pipe=ffi.C.popen(cmd,'w')
  assert(pipe~=nil,'Could not start ImageMagick')
  local count=ffi.C.fwrite(data,4,w*h,pipe)
  assert(ffi.C.pclose(pipe)==0 and count==w*h,'Could not write '..path)
end
local unique,list={},{}
for _,r in ipairs(order) do
  local k=r.w..'x'..r.h..ffi.string(r.px,r.w*r.h*4)
  if unique[k] then r.same=unique[k] else unique[k]=r list[#list+1]=r end
end
table.sort(list,function(a,b) if a.h~=b.h then return a.h>b.h end if a.w~=b.w then return a.w>b.w end return a.name<b.name end)
local buf=ffi.new('uint8_t[?]',AW*AH*4)
-- line is the lower edge of all sprites so far, from the left to the right. Each part has x, y and its width.
-- A sprite goes to the highest place below this edge.
local line={{0,0,AW}}
local used=0
for _,r in ipairs(list) do
  local w=min(AW,r.w+1)
  for i,q in ipairs(line) do
    if q[1]+w>AW then break end
    local y,k,left=0,i,w
    while left>0 do y,left,k=max(y,line[k][2]),left-line[k][3],k+1 end
    if not r.y or y<r.y then r.x,r.y=q[1],y end
  end
  assert(r.y+r.h<=AH,'The atlas is full at '..r.name)
  local x,e,new=r.x,r.x+w,{}
  for _,q in ipairs(line) do
    local from,to=q[1],q[1]+q[3]
    if from<x then new[#new+1]={from,q[2],min(to,x)-from} end
    if from==x then new[#new+1]={x,r.y+r.h+1,w} end
    if to>e then local a=max(from,e) new[#new+1]={a,q[2],to-a} end
  end
  line=new
  used=max(used,r.y+r.h+1)
  for j=0,r.h-1 do ffi.copy(buf+((r.y+j)*AW+r.x)*4,r.px+j*r.w*4,r.w*4) end
end
used=min(AH,used)
-- Round colours to 6 bits and the ground noise to 16 levels. The eye sees no change and the file shrinks.
for i=0,AW*used-1 do
  local p=buf+i*4
  local a=p[3]
  if a==0 then p[0],p[1],p[2]=0,0,0
  else
    for k=0,2 do local v=min(63,floor(p[k]/4+.5)) p[k]=v*4+floor(v/16) end
    if a>12 and a<242 then p[3]=floor(a/16)*16+8 end
  end
end
writePNG(dir..'atlas.png',buf,AW,used)
local out={}
for _,r in ipairs(order) do
  local q=r.same or r
  out[#out+1]=('%s%s %d %d %d %d %d %d\n'):format(r.density==2 and '@' or '',r.name,q.x,q.y,r.w,r.h,floor(r.ox+.5),floor(r.oy+.5))
end
local f=assert(io.open(dir..'atlas.lua','w'))
f:write('-- Generated by scripts/make-thornkeep-art.lua. Do not edit this file.\nlocal A={}\nA.w,A.h=',AW,',',used,'\nA.data=[[\n',table.concat(out),']]\nreturn A\n')
f:close()
print(('atlas.png: %d sprites, %d unique, height %d of %d'):format(#out,#list,used,AH))
