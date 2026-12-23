-- The floors and the wall of The First Fire: plates of iron, a grate over the gorge, the smooth stone of the galleries, the floor of The
-- Hearth with fire in its joints, and black glass.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
function A.floors(k)
  local texture,tiles,lattice,cracks,scatter,hash,mix,mul=k.texture,k.tiles,k.lattice,k.cracks,k.scatter,k.hash,k.mix,k.mul
  -- Plates of two by two tiles with rivets in their corners. Rust lies in the joints.
  local a,b=lattice(1011,6),lattice(1012,23)
  local t=texture(function(x,y,gx,gy)
    local v=a(x,y)*.55+b(x,y)*.45
    local u,w=x%2,y%2
    local id=hash(floor(x/2),floor(y/2),1013)
    local c=mix(0x3c3a44,0x65616c,v)
    c=mul(c,.88+id*.24)
    local e=min(u,w,2-u,2-w)
    if e<.05 then return mul(0x2a1e20,.9+.3*v) end
    if min(u,w)<.12 then c=mul(c,1.28) elseif e<.14 then c=mix(c,0x8a4a2a,.35*b(y,x)) end
    local ru,rw=abs(abs(u-1)-.78),abs(abs(w-1)-.78)
    local r=sqrt(ru*ru+rw*rw)
    if r<.06 then c=0x9a94a0 elseif r<.1 then c=0x28242c end
    if v>.7 then c=mix(c,0x9a5a34,(v-.7)*1.6) end
    return mul(c,.93+hash(gx,gy,1014)*.13)
  end)
  tiles('f_ff_iron',t,true)
  -- Bars of iron over the dark. The hero sees the deep between them.
  t=texture(function(x,y,gx,gy)
    local u,w=(x*4)%1,(y*2)%1
    local c=0x16121a
    if u<.52 then c=u<.14 and 0x9a93a0 or u>.4 and 0x3a353e or 0x6b6570 end
    if w<.16 then c=w<.05 and 0xa39ca8 or 0x57515c end
    if min(x%1,y%1)<.05 then c=0x7a4c34 end
    return mul(c,.88+hash(gx,gy,1024)*.2)
  end)
  tiles('f_ff_grate',t,true)
  -- Long slabs that many feet made smooth. The light of a torch lies on them in soft bands.
  local n1,n2=lattice(1031,5),lattice(1032,19)
  t=texture(function(x,y,gx,gy)
    local v=n1(x,y)*.6+n2(x,y)*.4
    local row=floor(y)
    local u,w=(x+row*.5)%2,y%1
    local c=mix(0x4a4458,0x716a82,v)
    c=mul(c,.86+.3*hash(floor((x+row*.5)/2)%2,row,1033))
    if min(u,w)<.045 then return mul(0x231f2e,.9+v*.4) end
    if min(u,w)<.1 then c=mul(c,1.2) end
    if sin((x-y)*1.57+v*3)>.82 then c=mix(c,0xa49cc0,.28) end
    return mul(c,.94+hash(gx,gy,1034)*.11)
  end)
  cracks(t,1035,7,0x2e293a)
  tiles('f_ff_gallery',t,true)
  -- Black stone with fire in its joints. The fire is bright in the middle of a joint and dark red at its edge.
  local m1,m2,m3=lattice(1041,6),lattice(1042,21),lattice(1043,4)
  local pts,count={},5
  for i=0,count*count-1 do pts[i]={i%count+.5+(hash(i,1,1044)-.5)*.8,floor(i/count)+.5+(hash(i,2,1044)-.5)*.8,hash(i,3,1044)} end
  t=texture(function(x,y,gx,gy)
    local p,q,r=9,9,0
    local u,v=x*count/4,y*count/4
    local cx,cy=floor(u),floor(v)
    for j=-1,1 do for i=-1,1 do
      local o=pts[(cx+i)%count+(cy+j)%count*count]
      local dx,dy=u-(o[1]+floor((cx+i)/count)*count),v-(o[2]+floor((cy+j)/count)*count)
      local d=sqrt(dx*dx+dy*dy)
      if d<p then q,p,r=p,d,o[3] elseif d<q then q=d end
    end end
    local e=q-p+(m2(x,y)-.5)*.09
    local w=m1(x,y)*.5+m2(x,y)*.5
    local hot=m3(x,y)
    if e<.055 and hot>.34 then return mix(0xe8541c,0xffc258,min(1,(hot-.34)*2.2)) end
    if e<.11 then return hot>.34 and mix(0x6a1e14,0xb03a18,hot) or 0x1e161c end
    local c=mul(mix(0x37303a,0x5b515c,w),.84+r*.32)
    if e<.2 then c=mix(c,hot>.34 and 0x8a3a24 or 0x6e6470,.4) end
    return mul(c,.94+hash(gx,gy,1045)*.12)
  end)
  tiles('f_ff_hearth',t,true)
end

function A.walls(k)
  local styles,hash,mix,mul,WH=k.styles,k.hash,k.mix,k.mul,k.WH
  -- Black glass: tall blades with sharp light edges. A dull red glow stands in its foot.
  styles.blackglass={face=function(u,v,side)
    local x=side==1 and u or u+16
    local slant=x+v*.28
    local blade=floor(slant/5.4)
    local e=(slant/5.4)%1
    local r=hash(blade,side,1051)
    local c=mix(0x1a1624,0x3a3450,r*.7+hash(u,v,1052)*.18)
    if e<.16 then c=mix(c,0xb8aede,.62-.3*r) elseif e<.3 then c=mix(c,0x6a5f92,.5) elseif e>.86 then c=mul(c,.6) end
    if hash(blade,floor(v/6),1053)>.86 and e>.3 and e<.7 then c=mix(c,0x8a80b8,.4) end
    local low=max(0,(v-(WH-12))/12)
    if low>0 then c=mix(c,0xa8341c,low*.42*(.5+r)) end
    if v>=WH-2 then c=mul(c,.6) end
    return c
  end,top=0x4c4562}
end
return A
