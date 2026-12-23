-- The grounds, floors, walls, roofs and rock faces of the Long Land.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
-- A pixel of a ground tile as a place in tiles.
local function world(gx,gy) return (gx/16+gy/8)/2,(gy/8-gx/16)/2 end

function A.ground(k)
  local texture,tiles,tones,lattice,scatter,tufts,pebbles,cracks,hash,mix,mul,N=k.texture,k.tiles,k.tones,k.lattice,k.scatter,k.tufts,k.pebbles,k.cracks,k.hash,k.mix,k.mul,k.N
  -- Bleached grass with straw that the wind laid down.
  local t=texture(tones({0x87774a,0xa39058,0xbba768,0xcfbd7e,0xdfcf97},301,5,21),2)
  scatter(t,303,74,function(x,y,r,i)
    local c=mix(0xf0e4ba,0xb39c5c,hash(i,2,303))
    local s=r>.5 and 1 or -1
    for j=0,5+floor(r*7) do t.set(x+j*s,y+floor(j*.45),c) if j%3==0 then t.set(x+j*s,y+floor(j*.45)+1,0x7c6b40) end end
  end)
  tufts(t,302,128,0x6f6036,0xf4eabf) pebbles(t,304,22,0xece4ca,0x86774f)
  tiles('steppe',t)
  -- Clay that dried in the sun. The plates have dark joints and pale edges that curl up.
  local count,pts=9,{}
  for i=0,count*count-1 do local row=floor(i/count) pts[i]={i%count+.5+(hash(i,1,311)-.5)*.9,row+.5+(hash(i,2,311)-.5)*.9,hash(i,3,311)} end
  local fine=lattice(312,26)
  t=texture(function(x,y,gx,gy)
    local a,b,r,sx,sy=9,9,0,0,0
    local u,v=x*count/N,y*count/N
    local cx,cy=floor(u),floor(v)
    for j=-1,1 do for i=-1,1 do
      local p=pts[(cx+i)%count+(cy+j)%count*count]
      local dx,dy=u-(p[1]+floor((cx+i)/count)*count),v-(p[2]+floor((cy+j)/count)*count)
      local d=sqrt(dx*dx+dy*dy)
      if d<a then b,a,r,sx,sy=a,d,p[3],dx,dy elseif d<b then b=d end
    end end
    local e=b-a+(fine(x,y)-.5)*.07
    local g=hash(gx,gy,313)
    if e<.075 then return mix(0x4c2218,0x6a3324,g) end
    local c=mix(mix(0xa8583a,0xc67c50,r),0xd99a68,fine(x,y)*.45)
    if e<.12 then c=(sx+sy)<0 and mul(c,1.2) or mul(c,.8) end
    return mul(c,.88+g*.2)
  end)
  pebbles(t,314,16,0xe2b48a,0x7a3e2a)
  tiles('claypan',t)
  -- Peat, moss and small holes with dark water.
  local wet=lattice(321,7)
  local moss=tones({0x232a22,0x303827,0x3f472d,0x505a35,0x646f3c},322,5,22)
  t=texture(function(x,y,gx,gy)
    local w=wet(x,y)
    if w<.2 then return w<.165 and ((sin((x+y)*9+wet(y,x)*7)>.95) and 0x46605f or mix(0x18221f,0x222f2c,hash(gx,gy,3))) or 0x1a1e17 end
    return w<.27 and mul(moss(x,y,gx,gy),.72+(w-.2)*4) or moss(x,y,gx,gy)
  end,2)
  tufts(t,323,120,0x1c2418,0x93a94c) tufts(t,324,40,0x2a2a1a,0xb4a456)
  scatter(t,325,30,function(x,y,r) t.set(x,y,0xc86a4a) t.set(x+1,y,0x8a3c30) end)
  tiles('bog',t)
  -- Red rock. The layers of the stone run over the ground in thin lines.
  local n1,n2=lattice(331,5),lattice(332,19)
  t=texture(function(x,y,gx,gy)
    local v=n1(x,y)*.62+n2(x,y)*.38
    local band=(v*9)%1
    local c=mix(0x96503a,0xcb7f56,v)
    if band<.13 then c=mul(c,.72) elseif band<.24 then c=mul(c,1.17) end
    return mul(c,.88+hash(gx,gy,333)*.22)
  end)
  cracks(t,334,22,0x5e2c20) pebbles(t,335,34,0xe4a274,0x6c3526)
  tiles('redrock',t)
  -- Grey rock with moss in its hollows.
  n1,n2=lattice(341,6),lattice(342,17)
  local green=lattice(343,9)
  t=texture(function(x,y,gx,gy)
    local v=n1(x,y)*.55+n2(x,y)*.45
    local c=mix(0x5f686c,0xa7adaa,v)
    local plate=(n1(x,y)*5+n2(y,x)*1.4)%1
    if plate<.07 then c=mul(c,.62) elseif plate<.14 then c=mul(c,1.16) end
    local m=green(x,y)*.7+n2(x,y)*.3
    if m>.6 then c=mix(c,m>.7 and 0x6d8a48 or 0x4f6c40,.72) end
    return mul(c,.87+hash(gx,gy,344)*.24)
  end)
  cracks(t,345,30,0x3d454a) pebbles(t,346,26,0xc0c5c0,0x4c5458)
  tiles('greyrock',t)
  -- The deep grass of the hills with narrow leaves that fell from the bamboo.
  t=texture(tones({0x1c4030,0x28563a,0x377142,0x4d8a49,0x74a858},351,5,23),2)
  tufts(t,352,150,0x17352a,0xc2ea86)
  scatter(t,353,120,function(x,y,r,i)
    local c=r>.72 and 0xe9da8a or r>.4 and 0xb6c566 or 0x90a84e
    local s=i%2==0 and 1 or -1
    for j=0,3+floor(r*3) do t.set(x+j*s,y+floor(j*.4),c) end
    t.set(x+s,y+1,0x1c3a2a)
  end)
  scatter(t,354,26,function(x,y,r) local c=r>.5 and 0xfbf6e4 or 0xf4c4d4 t.set(x,y,c) t.set(x+1,y,c) t.set(x,y-1,c) t.set(x+1,y+1,0x1c4030) end)
  tiles('jade',t)
end

-- The picture on the square of Dustwall ----------------------------------------------
-- The two warriors stand upright on the screen. p goes to the right and q goes down, and the centre of the 8 by 8 tiles is 0,0.
local function duel(hash,mix,mul)
  local shapes={}
  local function cap(c,ax,ay,bx,by,r1,r2) shapes[#shapes+1]={c,ax,ay,bx,by,r1,r2 or r1} end
  local function line(c,r1,r2,...) local l={...} local n=#l/2 for i=1,n-1 do cap(c,l[i*2-1],l[i*2],l[i*2+1],l[i*2+2],r1+(r2-r1)*(i-1)/(n-1),r1+(r2-r1)*i/(n-1)) end end
  -- The snake warrior on the left: two rings of its tail, the pale belly, the hood and a curved sword.
  local green,dark,belly,gold=0x2f8f6a,0x1d5a4c,0xe8dc9a,0xf0b83a
  line(dark,.2,.62,-.55,2.75,-1.2,3.25,-2.35,3.05,-3.0,2.3,-2.55,1.62,-1.75,1.6)
  line(green,.62,.56,-3.0,2.3,-2.55,1.62,-1.75,1.6,-1.35,2.05,-1.75,2.4,-2.2,2.15)
  line(green,.56,.4,-2.3,2.05,-2.45,1.0,-2.0,.2,-1.75,-.7)
  line(belly,.26,.2,-2.05,1.7,-2.2,.95,-1.76,.2,-1.52,-.6)
  cap(green,-1.75,-.75,-1.7,-1.35,.52,.34) cap(dark,-1.72,-1.75,-1.72,-2.25,.86,.5) cap(green,-1.66,-1.7,-1.6,-2.2,.52,.42) cap(belly,-1.5,-1.55,-1.5,-1.9,.24)
  cap(gold,-2.15,-2.62,-1.15,-2.62,.13) cap(gold,-1.65,-2.65,-1.65,-2.95,.13,.06) cap(0xd83a2a,-1.36,-2.12,-1.36,-2.12,.12)
  line(green,.23,.17,-1.4,-.8,-.85,-.35,-.6,-.95) cap(gold,-.72,-.72,-.5,-.9,.16)
  line(0xf4f6ee,.13,.05,-.6,-.95,-.42,-1.7,-.62,-2.5,-1.05,-3.0)
  line(green,.23,.17,-2.1,-.75,-2.85,-.35,-2.9,.45) cap(gold,-2.95,.55,-2.95,.55,.44) cap(0xb4422e,-2.95,.55,-2.95,.55,.24)
  -- The spider warrior on the right: eight legs, the round body with its mark, four arms and two blades.
  local black,violet,silver=0x3a2a4c,0x6a4488,0xdfe4f0
  for _,l in ipairs{{1.9,1.2,.95,.75,.55,2.9},{2.1,1.4,1.45,1.6,1.1,3.35},{2.3,1.5,2.2,2.5,1.85,3.55},{2.6,1.4,3.3,2.2,2.85,3.1},{2.6,1.2,3.6,1.3,3.7,2.2},{2.5,1.0,3.5,.35,3.85,.95}} do line(black,.17,.07,l[1],l[2],l[3],l[4],l[5],l[6]) end
  cap(violet,2.45,1.35,2.45,1.35,1.0) cap(black,2.45,1.35,2.45,1.35,.74) cap(0xe0483a,2.45,.95,2.45,1.3,.34,.05) cap(0xe0483a,2.45,1.4,2.45,1.76,.05,.34)
  cap(violet,1.72,.45,1.62,-.7,.4,.52) cap(black,1.62,-.65,1.62,-.65,.36) cap(violet,1.58,-1.5,1.58,-1.72,.4) cap(black,1.72,-1.95,2.1,-1.6,.34,.3)
  cap(0xe0483a,1.34,-1.6,1.34,-1.6,.1) cap(0xe0483a,1.6,-1.56,1.6,-1.56,.1)
  line(violet,.19,.14,1.35,-.75,.8,-.3,.62,-1.05) line(violet,.17,.13,1.4,-.35,.85,.35,.5,.1) line(violet,.19,.14,1.95,-.8,2.75,-.75,3.05,-1.45) line(violet,.17,.13,1.95,-.35,2.8,-.05,3.25,-.5)
  line(silver,.12,.04,.62,-1.05,.5,-2.0,.72,-2.9) line(silver,.12,.04,3.05,-1.45,3.1,-2.2,2.75,-2.9)
  return function(x,y)
    -- Small stones, 12 to a tile, with dark joints.
    local a,b=floor(x*12),floor(y*12)
    local r=hash(a,b,371)
    local joint=(x*12%1<.13 or y*12%1<.13) and .8 or 1
    x,y=(a+.5)/12-4,(b+.5)/12-4
    local p,q=(x-y)/1.4142,(x+y)/1.4142
    local d=sqrt(x*x+y*y)
    local c
    if d>3.98 then c=max(abs(x),abs(y))>3.8 and 0x8b5a3c or ((a+b)%6<3 and 0xcbbd9c or 0xb9a987)
      -- A leaf in each corner.
      local u,v=abs(x)-3.35,abs(y)-3.35 if u*u+v*v<.16 then c=0x7c8f50 end
    elseif d>3.78 then c=0x4a3040 elseif d>3.38 then c=floor(math.atan2(y,x)/pi*24+.5)%2==0 and 0xd9a441 or 0xa33e2e elseif d>3.24 then c=0x4a3040
    else
      c=p<0 and mix(0xe9dfc4,0xd9c9a2,r) or mix(0xb9c3cc,0x9fadb9,r)
      if abs(p)<.12 then c=0xd9a441 end
      for _,s in ipairs(shapes) do
        local bx,by=s[4]-s[2],s[5]-s[3]
        local l=bx*bx+by*by
        local u=l>0 and max(0,min(1,((p-s[2])*bx+(q-s[3])*by)/l)) or 0
        local ex,ey=p-s[2]-bx*u,q-s[3]-by*u
        local w=s[6]+(s[7]-s[6])*u
        local e=sqrt(ex*ex+ey*ey)
        if e<w then c=mul(s[1],ex+ey<-.1*w and 1.16 or .94) elseif e<w+.09 then c=0x241a28 end
      end
    end
    return mul(c,(.86+r*.28)*joint)
  end
end

function A.floors(k)
  local texture,tiles,grain,hash,mix,mul=k.texture,k.tiles,k.grain,k.hash,k.mix,k.mul
  local function fine(name,fn,plain) tiles('f_'..name,texture(function(x,y,gx,gy) return mul(fn(x,y,gx,gy),.84+hash(gx,gy,211)*.17+grain(x,y)*.15) end,not plain and 2 or nil),true) end
  -- Wet planks with nails. Some are newer than the others. The quay has the same planks without a rail.
  for _,name in ipairs{'stilt','quay'} do fine(name,function(x,y)
    local row=floor(y*4)
    local v=y*4%1
    local joint=(x+row*1.37)%2
    if v<.11 then return 0x1d1814 end
    if joint<.045 then return 0x231c17 end
    local r=hash(row,floor((x+row*1.37)%4/2),381)
    local c=mix(0x5a4a3a,0x8d7458,r*.7+grain(x*.3,y*2)*.3)
    if r>.8 then c=mix(c,0xb29468,.6) elseif r<.16 then c=mix(c,0x4c5a40,.5) end
    if v<.24 then c=mul(c,1.24) elseif v>.88 then c=mul(c,.76) end
    local e=joint<1 and joint-.1 or 1.9-joint
    if abs(e)<.03 and (abs(v-.35)<.1 or abs(v-.72)<.1) then return 0x18130f end
    return mul(c,.86+.26*grain(x*.24,y*3))
  end) end
  -- A mat of woven reeds.
  fine('stiltmat',function(x,y)
    local a,b=floor(x*5),floor(y*5)
    local u,v=x*5%1,y*5%1
    local over=(a+b)%2==0
    local e=over and v or u
    local c=mix(over and 0xb59a5c or 0xa2874c,over and 0xcdb576 or 0xbb9f60,hash(a,b,383))
    if e<.13 then return mul(c,.5) elseif e>.86 then return mul(c,.7) end
    if x*1%4<.14 or y*1%4<.14 then c=mul(c,.78) end
    return mul(c,.92+.2*sin((over and u or v)*pi))
  end,true)
  -- Pale slabs. Grass grows in the joints.
  fine('palestone',function(x,y,gx,gy)
    local row=floor(y*2)
    local ox=row%2*.5
    local u,v=(x+ox)%1,y*2%1
    local id=hash(floor(x+ox)%4,row,391)
    local e=min(u,1-u)*1 local f=min(v,1-v)*.5
    local edge=min(e,f)+(grain(x*1.5,y*1.5)-.5)*.05
    if edge<.045 then return hash(gx,gy,5)>.45 and 0x5f7a3c or 0x5d5540 end
    local c=mix(0xbdb196,0xe4dac0,id*.55+grain(x,y)*.45)
    if edge<.085 then c=(u<.5 or v<.5) and mul(c,1.12) or mul(c,.82) end
    if id>.8 and abs(u-.5+(v-.5)*.4+(grain(y,x)-.5)*.3)<.02 then return 0x75694f end
    return grain(x*.7,y*.7)>.78 and mix(c,0x8f9a62,.45) or c
  end)
  local pic=duel(hash,mix,mul)
  for q=0,3 do fine('mosaic'..(q+1),function(x,y) return pic(x%4+q%2*4,y%4+floor(q/2)*4) end) end
  -- The star of the mage of Reedholm: a ring of signs on dark boards, and a star with seven points of brass like the rose of a chart.
  fine('starfloor',function(x,y)
    local u,v=x%4-2,y%4-2
    local p,q=(u-v)/1.4142,(u+v)/1.4142
    local d=sqrt(u*u+v*v)
    if d<.2 then return d<.13 and 0xf4f8ff or 0x5a4420 end
    -- Seven long points of brass, and seven short points of silver between them. Each point has a light side and a dark one.
    for i=0,13 do
      local a=-pi/2+i*pi/7
      local long=i%2==0
      local l,w=p*cos(a)+q*sin(a),q*cos(a)-p*sin(a)
      local reach,wide=long and 1.5 or .95,long and .25 or .17
      local at=long and .42 or .5
      local half=l<at and wide*l/at or wide*(reach-l)/(reach-at)
      if l>0 and l<reach and abs(w)<half then
        if abs(w)>half-.035 then return 0x241c30 end
        if long then return w<0 and mix(0xf6d98a,0xe9bd5a,l) or mix(0xb07c34,0x8c5c28,l) end
        return w<0 and 0xc8dcf0 or 0x6f8fb8
      end
    end
    if abs(d-1.56)<.035 or abs(d-1.92)<.035 then return 0xe9c25a end
    if d>1.6 and d<1.88 then
      local a=math.atan2(q,p)/pi*10
      local s,e=floor(a),a%1
      local r=(d-1.6)/.28
      if hash(s,floor(e*4),393)>.42 and hash(s,floor(r*4)+7,393)>.36 and e>.12 and e<.88 then return 0x9fd0f4 end
      return 0x1f2440
    end
    if d<1.52 then return mix(0x262a4c,0x34386a,grain(x*2,y*2)) end
    local row=floor(y*4)
    if y*4%1<.12 then return 0x1f1a26 end
    return mix(0x4c4054,0x635468,hash(row,floor(x/2),395))
  end)
end

function A.walls(k)
  local styles,hash,mix,mul,WH=k.styles,k.hash,k.mix,k.mul,k.WH
  styles.palewall={face=k.brickwork(0xc4b799,0xe8dec4,0x857a5f,10,6,0x7f8c55),top=0xddd3b8}
  -- Bundles of reed between posts. Two bands of rope hold them.
  styles.reedwall={face=function(u,v,side)
    if u<2 or u>14 then return (u==0 or u==15) and 0x6b4a30 or 0x50361f end
    if v<3 then return v==0 and 0x8c6a42 or 0x5f4228 end
    if v==10 or v==21 then return u%2==0 and 0xcaa76a or 0x7d5f38 end
    if v==11 or v==22 or v>=WH-2 then return 0x3f2f1c end
    local a,b=floor((u-2)/2),floor(v/3)
    local c=mix(0xa8894e,0xd6bb7c,hash(a+floor(v/11)*7,side,397))
    if (a+b)%2==0 then c=mul(c,.8) end
    return u%2==0 and mul(c,1.08) or mul(c,.82)
  end,top=0x7c5c38}
  -- The walls of the hills: white paper and plaster in frames of dark wood, on a foot of grey stone.
  styles.paperwall={face=function(u,v,side)
    if v>=WH-5 then
      if v==WH-5 then return 0x3c4644 end
      return ((u+(v%4<2 and 4 or 0))%8==0) and 0x59635f or mix(0x8a948e,0xa9b1a8,hash(floor((u+(v%4<2 and 4 or 0))/8),floor(v/2),side+471))
    end
    if u<1 or u>14 then return u==0 and 0x5a3a2c or 0x3a2520 end
    if v<2 then return v==0 and 0x6e4836 or 0x472d24 end
    if v==9 or v==10 or v>=WH-7 then return v==9 and 0x64412f or 0x40291f end
    -- A lattice stands above the rail, and plain panels stand below it.
    if v<9 and (u==5 or u==10 or v==5) then return 0x5a3a2c end
    if v>10 and u==7 then return 0x40291f end
    return mul(mix(0xe6dcc2,0xf6eeda,hash(u,v,side+473)),v<4 and .8 or v>10 and v<13 and .86 or 1)
  end,top=0x4b3027}
end

function A.roofs(k)
  local roofs,hash,mix,mul=k.roofs,k.hash,k.mix,k.mul
  k.fine.reed=true
  -- Long bundles of reed in thick layers. The weather made the lower ends grey.
  roofs.reed=function(u,h,l)
    local s=floor(u*22)
    local v=h*2.4+hash(s,3,401)*.34
    local row,e=floor(v),v%1
    local c=mix(0x8d7544,0xd0b478,hash(s,row,402)*.7+(1-e)*.3)
    if e<.1 then c=mix(c,0x3c2f1e,.72) elseif e<.24 then c=mix(c,0x9b9078,.5) elseif e>.86 then c=mul(c,1.12) end
    if hash(floor(u*5),row,403)>.83 then c=mix(c,0x66793e,.42) end
    return mul(c,l*(.86+.2*(s%2)))
  end
  -- The flat roof of the keep: slabs of the same pale stone. The merlons are the pictures fringe_battlement.
  k.fine.battlement=true
  roofs.battlement=function(u,h,l)
    local row=floor(h*3)
    local x,y=(u*1.5+row*.37)%1,h*3%1
    if x<.05 or y<.09 then return mul(0x4c4638,l) end
    return mul(mix(0x776f5d,0x9c927a,hash(floor(u*1.5+row*.37),row,405)*.7+hash(floor(u*14),floor(h*14),406)*.3),l*((x<.12 or y<.2) and 1.12 or 1))
  end
  -- Round tiles of green clay in rows that run down the roof.
  k.fine.jadetile=true
  roofs.jadetile=function(u,h,l)
    local a=u*7%1
    local row=h*3.2
    local e=row%1
    local c=mix(0x3f6e64,0x68a08e,hash(floor(u*7),floor(row),407))
    if a<.12 or a>.9 then return mul(0x1c332f,l) end
    c=mul(c,a<.42 and 1.22 or a>.7 and .74 or 1)
    if e<.12 then c=mul(c,.55) elseif e>.86 then c=mul(c,1.16) end
    if hash(floor(u*7),floor(row),408)>.93 then c=mix(c,0x9a7a4c,.5) end
    return mul(c,l)
  end
  -- Grey boards of split wood.
  roofs.shake=k.shingles(0x66564a,0xa18d74)
end

-- Rock faces, the sides of decks and the plants at an edge --------------------------------
function A.sides(k)
  local S,keep,put,hash,mix,mul,D=k.S,k.keep,k.put,k.hash,k.mix,k.mul,k.D
  -- A rock face covers 64 pixels of the width of the screen and then repeats. Its last 16 pixels are its first ones.
  local function face(name,fn)
    local high=D.cliffs[name].top*2
    local s=S.new(160,high*2,0,0) s.density=2
    for y=0,high*2-1 do for x=0,159 do put(s,x,y,fn(x%128,high*2-1-y)) end end
    keep('cliff_'..name,s,true)
  end
  local function wave(x,cells,seed)
    local u=x/128*cells
    local i,f=floor(u),u%1
    f=f*f*(3-2*f)
    local a,b=hash(i%cells,seed,411),hash((i+1)%cells,seed,411)
    return a+(b-a)*f
  end
  -- Return the layer at the height h: its number, the way from its lower edge and its thickness. A layer is 7 to 20 pixels thick.
  local function layers(seed,least,more,most)
    local at={0}
    while at[#at]<most+60 do at[#at+1]=at[#at]+least+floor(hash(#at,seed,412)*more) end
    return function(h) local i=1 while at[i+1]<=h do i=i+1 end return i,h-at[i],at[i+1]-at[i] end
  end
  -- Red layers. Each one has blocks of its own width, and a soft layer lies deep below a hard one.
  local red=layers(3,8,15,400)
  local bands={0x7d3526,0xa84e30,0xc96f42,0xe09a62,0xb65a36,0x92402c,0xd58450,0xecb983}
  face('redrock',function(x,h)
    local i,e,t=red(h+wave(x,5,1)*13+wave(x,17,2)*4)
    local c=bands[(i*5+floor(i/3))%8+1]
    local cells=5+floor(hash(i,2,413)*9)
    local u=(x/128*cells+hash(i,4,413)+(wave(x,31,i)-.5)*.35)%cells
    local r=hash(floor(u),i,414)
    local w=128/cells
    local d=u%1*w
    c=mul(c,.82+r*.34)
    if d<1.6 then c=mul(c,.42) elseif d<4 then c=mul(c,1.2) elseif d>w-3 then c=mul(c,.72) end
    if e<2 then c=mul(c,.4) elseif e<4 then c=mul(c,.72) elseif e>t-2 then c=mul(c,1.36) elseif e>t-4 then c=mul(c,1.14) end
    return mul(c,.86+hash(x,h,415)*.26)
  end)
  -- Grey blocks with slanting joints, and moss on the ledges.
  local grey=layers(9,16,26,500)
  face('greyrock',function(x,h)
    local skew=x+h*.22
    local i,e,t=grey(h+wave(x,4,5)*22+wave(x,13,6)*7)
    local cells=4+floor(hash(i,3,423)*6)
    local u=((skew%128)/128*cells+hash(i,5,423)+(wave(x,29,i+3)-.5)*.4)%cells
    local r=hash(floor(u),i,424)
    local w=128/cells
    local d=u%1*w
    local c=mix(0x525b61,0xa9afab,r*.6+hash(floor(x/3),floor(h/9),425)*.25+.08)
    if d<1.5 then c=mul(c,.4) elseif d<4.5 then c=mul(c,1.2) elseif d>w-4 then c=mul(c,.74) end
    -- A second, thin joint splits the large blocks.
    if r>.55 and abs(e-t*.5-(d-w*.5)*.3)<.9 then c=mul(c,.55) end
    if e<2.4 then c=mul(c,.36) elseif e<5 then c=mul(c,.7) elseif e>t-2 then c=mul(c,1.3) end
    local m=wave(x,23,i+40)*6
    if e>t-3-m and wave(x,7,i+60)>.42 then c=mix(c,hash(x,h,426)>.5 and 0x6f9048 or 0x486a3a,.8) end
    -- Water left dark stripes.
    if wave(x,19,77)>.8 then c=mul(c,.8) end
    return mul(c,.86+hash(x,h,427)*.26)
  end)
  -- Pictures along the edge of a tile: 1 goes from its upper end to the lower left, and 2 goes to the lower right.
  -- fn(put,x) draws one column. x counts from the upper end, and y=0 is the edge.
  local function edge(name,up,down,fn)
    for way=1,2 do
      local s=S.new(36,up+down+20,way==1 and 34 or 2,up) s.density=2
      for x=0,33 do
        local base=floor(x/2)
        fn(function(y,c,a) if y>=-up and y<down then put(s,way==1 and 33-x or x+2,up+base+y,way==1 and mul(c,.84,.84,.9) or c,a) end end,x,way)
      end
      keep(name..'_'..way,s)
    end
  end
  for _,c in ipairs{{0xd9c98f,0x7a6838,'steppe'},{0x86bd5e,0x1d4a34,'jade'}} do
    local name=c[3]
    local function hang(p,x,way)
      local long=3+floor((hash(floor(x/3),way,430)*.6+hash(x,way,431)*.4)^2*17)
      local up=floor(hash(x,way,432)^3*4)
      for y=-up,long do p(y,mul(mix(c[1],c[2],max(0,min(1,(y+2)/12))),.82+hash(x,floor(y/3),433)*.34)) end
      if hash(x,way,434)>.5 then p(long+1,0x241c22) end
    end
    edge('lip_'..name,6,26,hang)
    -- The third one is level. It joins the two sides of a corner.
    local s=S.new(66,34,33,6) s.density=2
    for x=0,65 do hang(function(y,q,a) if y>=-6 and y<27 then put(s,x,6+y,q,a) end end,x,3) end
    keep('lip_'..name..'_3',s)
  end
  -- The near side of the decks of Reedholm: a rail of rope, the edge of the planks, and posts that stand in the dark water.
  local function rope(p,x,high,sag,c)
    local u=x/32
    local y=-high+floor(sag*4*u*(1-u)+.5)
    p(y,mul(c,1.18)) p(y+1,mul(c,.7))
    if x%3==0 then p(y,mul(c,.8)) end
  end
  local function post(p,x,x0,wide,from,to,c)
    local d=x-x0
    if d<0 or d>=wide then return end
    for y=from,to do p(y,mul(c,(d==0 and .66 or d<wide*.5 and 1.2 or .86)*(.86+hash(d,y,441)*.26))) end
    p(from,mul(c,1.4)) p(from-1,mul(c,.5))
  end
  edge('side_stilt',30,26,function(p,x)
    -- Planks end here, so each one shows its cut.
    for y=0,5 do local r=hash(floor(x/8),1,442) p(y,x%8==0 and 0x201812 or mul(mix(0x7a6248,0xa98a62,r),y<1 and 1.3 or y>4 and .6 or .9)) end
    for y=6,25 do
      -- The dark below the deck, with a weak light on the water.
      local c=y>20 and mix(0x1c2a2e,0x31474a,hash(floor(x/5),y,443)) or mix(0x0e0d12,0x1a1a1f,hash(x,y,444))
      if y==6 then c=0x0b090d end
      local brace=abs((x-6)*.62-(y-7))<1.6 and x>5 and x<30
      p(y,brace and 0x3d3126 or c)
    end
    post(p,x,1,5,-24,23,0x8a6c48)
    if x>=1 and x<6 then p(24,0x4f6a6a) p(-19,0xd8c08a) p(-20,0xa88c58) p(-9,0xd8c08a) p(-10,0xa88c58) end
    if x>=5 or x<1 then rope(p,x,20,6,0xc8ab72) rope(p,x,10,4,0xb0945e) end
  end)
  -- The quay has no rail. Thick beams carry it.
  edge('side_quay',10,26,function(p,x)
    for y=0,6 do local r=hash(floor(x/16),2,442) p(y,x%16==0 and 0x201812 or mul(mix(0x6a5440,0x9a7c58,r),y<1 and 1.35 or y>5 and .55 or .92)) end
    for y=7,25 do p(y,y==7 and 0x0b090d or y>20 and mix(0x1c2a2e,0x31474a,hash(floor(x/5),y,443)) or mix(0x0e0d12,0x1a1a1f,hash(x,y,444))) end
    post(p,x,3,8,-6,23,0x7a5f42) post(p,x,20,5,7,23,0x5c4836)
    if x>=3 and x<11 then p(-4,0xd8c08a) p(-3,0xa88c58) p(24,0x4f6a6a) end
  end)
  edge('rail_rope',30,4,function(p,x)
    post(p,x,1,5,-24,2,0x8a6c48)
    if x>=1 and x<6 then p(-19,0xd8c08a) p(-20,0xa88c58) p(-9,0xd8c08a) p(-10,0xa88c58) end
    if x>=5 or x<1 then rope(p,x,20,6,0xc8ab72) rope(p,x,10,4,0xb0945e) end
  end)
  -- The bridge above the gorge hangs on ropes. Thin cords hold its planks.
  local function net(p,x)
    rope(p,x,22,3,0xd9bd84) rope(p,x,11,3,0xb89a62)
    if x%8==2 or x%8==3 then for y=-20,1 do p(y,mul(0xc2a56c,x%8==2 and 1 or .6)) end end
  end
  edge('side_bridge',26,10,function(p,x) for y=0,3 do p(y,mul(0x9a7a52,y==0 and 1.2 or y==3 and .5 or .8)) end net(p,x) end)
  edge('rail_bridge',26,4,function(p,x) net(p,x) p(0,0xb89a62) p(1,0x6e5536) end)
  -- Its planks have gaps, and the gorge shows below them.
  for j=0,3 do for i=0,3 do
    local s=S.new(68,36,34,2) s.density=2
    for y=0,35 do for x=0,67 do
      local gx,gy=x-34,y-2
      local tx,ty=world((gx+.5)/2,(gy+.5)/2)
      if tx>=0 and ty>=0 and tx<1 and ty<1 then
        local row=floor(ty*4)+j*4
        local v,r=ty*4%1,hash(row,2,451)
        local gap=.2+hash(row,3,451)*.12
        if v>gap then
          local c=mix(0x6f5a42,0xb1946a,r*.6+hash(floor(tx*9),row,452)*.4)
          c=mul(c,(v<gap+.16 and 1.25 or v>.9 and .68 or 1)*(.86+hash(x,y,453)*.26))
          if abs(tx-.12)<.035 or abs(tx-.88)<.035 then c=0x4b3a28 end
          put(s,x,y,c)
        elseif abs(tx-.12)<.05 or abs(tx-.88)<.05 then put(s,x,y,0xa98a58) end
      end
    end end
    keep('f_ropewalk_'..(j*4+i),s,true)
  end end
  -- The merlons of the keep. Each one is as wide as half a tile and has a cap.
  edge('fringe_battlement',26,8,function(p,x,way)
    local u=x%16
    local merlon=u<10
    local top=merlon and -21 or -7
    for y=top,6 do
      local row=floor((y+42)/6)
      local r=hash(floor((x+row%2*4)/8),row,way+463)
      local c=mix(0xb9ad90,0xe6dcc2,r)
      if (y+42)%6==0 or (x+row%2*4)%8==0 then c=mul(c,.62) end
      if y<top+4 then c=y==top and 0xf6eed8 or y==top+3 and 0x7d735c or 0xd9cfb4 end
      if merlon and (u==0 or u==9) and y<-7 then c=0x3c3529 end
      if y>4 then c=mul(c,.6) end
      p(y,mul(c,.9+hash(x,y,464)*.18))
    end
    p(top-1,0x3c3529)
  end)
  -- The lower edge of a roof of green clay: a dark beam, and the round end of each row of tiles.
  edge('fringe_jadetile',5,14,function(p,x,way)
    local u=x%5
    local lift=x<4 and way==1 and 4-x or x>29 and way==2 and x-29 or 0
    for y=-3,2 do
      local c=y<-1 and 0x7fb8a4 or 0x4f8076
      if u==0 then c=0x1c332f elseif u==2 and y>-2 and y<2 then c=0xd8b45a elseif u==1 then c=mul(c,1.2) end
      p(y-lift,c)
    end
    for y=3,8 do p(y,y==3 and 0x1a1412 or y<7 and mul(0x6e4030,x%7==0 and .6 or 1) or 0x1a1210,y==8 and 140 or 255) end
  end)
  -- The thick lower edge of a roof of reed.
  edge('fringe_reed',4,30,function(p,x,way)
    local long=11+floor(hash(floor(x/2),way,461)*7)
    for y=-2,long do
      local c=mix(0xcdb27a,0x6d5a3a,max(0,y/long))
      p(y,mul(c,(x%2==0 and 1 or .78)*(.84+hash(x,floor(y/4),462)*.3)))
    end
    p(long+1,0x1a1210) p(long+2,0x1a1210,150)
  end)
end
return A
