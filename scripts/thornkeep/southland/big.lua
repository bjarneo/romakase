-- The large pictures of the Long Land: the lighthouse, the serpent pillars, the arches of rock, the bones, the ship on its slip and more.
-- P.big in games/thornkeep/more/southland.lua holds their sizes and their tiles. This file draws them and cuts them into columns.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local U=22.627              -- One tile.
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k,B)
  local S,keep,put,hash,mix,mul=k.S,k.keep,k.put,k.hash,k.mix,k.mul
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local wood,wood2,dark,rope,iron=0x7d5735,0xa07548,0x4c3524,0xcdb078,0x5a5f70
  local ISO=math.rad(315)
  -- Paint a finished picture by the place of each pixel in the model. fn(x,y,z,color) returns a new color or nil.
  local function skin(s,fn)
    local q=s.k
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.px[i*4+3]>0 then
        local sx,sy,d=(x+.5-s.ox)/q,(y+.5-s.oy)/q,s.z[i]/q
        local wy,z=sy*SE+d*CE,d*SE-sy*CE
        local c=fn(.70711*(wy+sx),.70711*(sx-wy),z,s.px[i*4]*65536+s.px[i*4+1]*256+s.px[i*4+2],x,y)
        if c then s.px[i*4],s.px[i*4+1],s.px[i*4+2]=S.rgb(c) end
      end
    end end
  end
  local function big(name,fn,frame,o)
    o=o or {}
    local b=assert(B[name],name)
    local left=b.left or b.w/2
    local s=S.new(b.w*2,b.h*2,left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    fn(s,frame)
    if o.grain~=false then skin(s,function(x,y,z,c,px,py) return mul(c,.8+.32*hash(px,py,17)) end) end
    if o.outline~=false then S.outline(s,0x1a1026) end
    for c=1,b.w/16 do
      local q=S.new(32,b.h*2,left*2-(c-1)*32,b.up*2) q.density=2
      local any
      for y=0,b.h*2-1 do for x=0,31 do
        local i,j=(y*s.w+(c-1)*32+x)*4,(y*32+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep(name..'_'..c..(b.frames and '_'..frame or ''),q) end
    end
  end
  -- Stones in layers around a round tower at cx,cy.
  local function courses(cx,cy,high,stones,seed)
    return function(x,y,z)
      local a=math.atan2(y-cy,x-cx)/pi/2+.5
      local row=floor(z/high)
      local u,v=(a*stones+row%2*.5)%stones,z/high%1
      return hash(floor(u),row,seed),u%1,v
    end
  end
  -- The lighthouse on Gannet Cape ---------------------------------------------------------
  big('lighthouse',function(s)
    local c,d=1.5*U,-1.5*U
    -- A foot of dark rock.
    for i=0,52 do local a=i*2.4 local r=17+hash(i,1,601)*18 egg(s,c+cos(a)*r,d+sin(a)*r,1+hash(i,2,601)*4,4+hash(i,3,601)*4,3+hash(i,4,601)*4,2.6+hash(i,5,601)*4,i%3==0 and 0x80858c or i%3==1 and 0x62666f or 0x716a64) end
    for z=0,8 do egg(s,c,d,z,28-z*.2,28-z*.2,1.6,0x8d9096) end
    limb(s,c,d,8,c,d,136,22,14.4,0xf2ecdf)
    local stone=courses(c,d,5.4,18,602)
    skin(s,function(x,y,z,q)
      local r=sqrt((x-c)^2+(y-d)^2)
      if z<9 then return mul(q,.8+.4*hash(floor(x/5),floor(z/4)+floor(y/5)*9,603)) end
      if r>26 then return end
      local id,u,v=stone(x,y,z)
      -- Two red bands. The salt took a part of the paint.
      local red=z>54 and z<78 or z>104 and z<120
      local t=red and mul(q,.78,.3,.26) or z<24 and mul(q,.62,.6,.62) or q
      if hash(floor(u*4)+floor(id*90),floor(z*.7),604)>.93 then t=mul(q,.7,.68,.66) end
      t=mul(t,.9+id*.16)
      if v<.14 or u<.05 then t=mul(t,.8) end
      return t
    end)
    -- The door and the windows look to the lower left.
    box(s,c,d-21.6,16,11,2.4,19,0x55402e) box(s,c,d-22.4,15.4,8,2,16.6,0x7d5735) for i=-1,1 do limb(s,c+i*2.4,d-23.6,8,c+i*2.4,d-23.6,23,.3,.3,0x4c3524) end ball(s,c+2.8,d-24.2,14.6,.9,0xe8c060) box(s,c,d-22,26.6,13,3,2.2,0x9a9ea6)
    for i,z in ipairs{44,88,112} do local r=22-z*.052 box(s,c-3+i*3,d-r+.6,z,5,2.4,8.4,0x55402e) box(s,c-3+i*3,d-r-.2,z,3.4,2,6.4,i==2 and 0xffd98a or 0x2f3d55,0,i==2) end
    -- The gallery with its rail, the lamp and the roof.
    for z=0,4 do egg(s,c,d,133+z*1.3,15+z*1.6,15+z*1.6,1.4,0xa8aab0) end
    for i=0,15 do local a=i*pi/8 limb(s,c+cos(a)*20,d+sin(a)*20,139,c+cos(a)*20,d+sin(a)*20,149,.6,.6,iron) for _,z in ipairs{144.5,149} do limb(s,c+cos(a)*20,d+sin(a)*20,z,c+cos(a+pi/8)*20,d+sin(a+pi/8)*20,z,.55,.55,iron) end end
    limb(s,c,d,140,c,d,158,10.4,10.4,0xffe9a8,true)
    for i=0,11 do local a=i*pi/6 limb(s,c+cos(a)*11,d+sin(a)*11,138,c+cos(a)*11,d+sin(a)*11,164,.7,.7,0x3e4252) end
    for _,z in ipairs{150,164} do for i=0,23 do local a=i*pi/12 limb(s,c+cos(a)*11.2,d+sin(a)*11.2,z,c+cos(a+pi/12)*11.2,d+sin(a+pi/12)*11.2,z,.8,.8,0x3e4252) end end
    for i=0,17 do local r=15.4*(1-i/18)^.8 egg(s,c,d,165+i*1.05,r,r,1.2,i%4==0 and 0x8a2f2a or 0xb8443a) end
    limb(s,c,d,183,c,d,194,.8,.5,iron) ball(s,c,d,185,2.4,0xe8c060) limb(s,c-5,d-3,191,c+6,d+4,191,.5,.5,0xe8c060) tri(s,{c+3,d+2,191},{c+8,d+6,194},{c+8,d+6,188},0xe8c060)
  end)
  -- A pillar with a serpent. It looks to the other pillar of the gate, along the screen.
  for _,name in ipairs{'serpent_a','serpent_b'} do
    local w=name=='serpent_a' and 1 or -1
    big(name,function(s)
      local c,d=.5*U,-.5*U
      for i=0,17 do local a=i*2.4 local r=8+hash(i,1,611)*8 egg(s,c+cos(a)*r,d+sin(a)*r,-2+hash(i,2,611)*4,6,5,5,0x59675f) end
      for i=0,20 do local a=i*pi*2/21 egg(s,c+cos(a)*(17+i%3),d+sin(a)*(17+i%3),-4,3.4,2.4,.8,0xb8dcdc) end
      limb(s,c,d,-4,c,d,86,9.4,7.4,0xaeb09c) for z=0,3 do egg(s,c,d,86+z*1.7,9+z*1.6,9+z*1.6,1.8,0xc4c4ac) end
      local flute=courses(c,d,7,12,612)
      skin(s,function(x,y,z,q)
        if z<2 then return end
        local id,u,v=flute(x,y,z)
        local t=mul(q,.84+id*.26)
        if v<.13 then t=mul(t,.66) end
        if hash(floor(x),floor(z*.5),613)>.9-max(0,.35-z*.012) then t=mix(t,0x5d7a44,.6) end
        return t
      end)
      -- The body climbs in three turns.
      local px,py,pz
      for i=0,130 do
        local u=i/130
        local a=u*pi*6+.6
        local r=11.6-u*1.2
        local x,y,z=c+cos(a)*r,d+sin(a)*r,-3+u*92
        if px then limb(s,px,py,pz,x,y,z,5-u*.8,5-u*.8,i%9<2 and 0x2f6a5c or i%9<4 and 0xd9c98a or 0x4c9680) end
        px,py,pz=x,y,z
      end
      -- The neck, the hood and the open mouth. On the screen a move by (1,1) goes to the right.
      local hx,hy=c+w*13,d+w*13
      for i=0,16 do local u=i/16 local x,y,z=px+(c-px)*min(1,u*2),py+(d-py)*min(1,u*2),pz+u*26 if u>.5 then x,y=c+(hx-c)*(u-.5)*1.1,d+(hy-d)*(u-.5)*1.1 end egg(s,x,y,z,5+sin(u*pi)*3.4,5+sin(u*pi)*3.4,4,i%4==0 and 0xd9c98a or 0x4c9680) end
      for i=0,14 do local u=i/14 local r=(1-abs(u-.5)*2)^.6*11 local z=93+u*20 for e=-1,1,2 do limb(s,c+w*2,d+w*2,z,c+w*2+e*r*.7,d+w*2-e*r*.7,z,2.6,1.2,u>.4 and u<.6 and 0xd9c98a or 0x3f8470) end end
      limb(s,c+w*4,d+w*4,113,hx,hy,117,5.6,3.8,0x4c9680) limb(s,hx-w*2,hy-w*2,117,hx+w*5,hy+w*5,116,3.8,1.9,0x57a890) limb(s,c+w*5,d+w*5,109,hx+w*3.4,hy+w*3.4,107.6,2.9,1.3,0x3f8470)
      limb(s,hx-w*3,hy-w*3,112.6,hx+w*3,hy+w*3,112,1.9,1.1,0x8e2f34) for e=-1,1,2 do limb(s,hx+w*2.6+e,hy+w*2.6-e,114.6,hx+w*2.8+e,hy+w*2.8-e,109.6,.7,.2,0xfff4d8) ball(s,hx-w*2+e*2.7,hy-w*2-e*2.7,119.4,1.35,0x9dffd8,true) limb(s,c+w*6+e*3.4,d+w*6-e*3.4,118,c+w*2+e*5,d+w*2-e*5,125,1.3,.3,0xd9c98a) end
    end)
  end
  -- The colours of the red rock in layers, as on the cliffs.
  local bands={0x7d3526,0xa84e30,0xc96f42,0xe09a62,0xb65a36,0x92402c,0xd58450,0xecb983}
  local function strata(s,seed,size)
    skin(s,function(x,y,z,q,px,py)
      local h=z+sin(x*.13+seed)*2.4+sin(y*.17+x*.05)*1.6
      local v=h/size+hash(floor(h/size),seed,621)*.3
      local row,e=floor(v),v%1
      local cell=floor((x+y*.7)/(6+hash(row,seed,622)*7)+hash(row,seed,623)*5)
      local light=(floor(q/65536)*.3+floor(q/256)%256*.59+q%256*.11)/170
      local c=mul(bands[(row*5+floor(row/3))%8+1],light*(.86+.3*hash(cell,row,624)))
      if e<.14 then c=mul(c,.52) elseif e>.84 then c=mul(c,1.22) end
      return c
    end)
  end
  big('rockarch',function(s)
    local d=-1*U
    for i=0,40 do
      local u=i/40
      local a=pi*u
      local x,z=3*U-cos(a)*2.2*U,(sin(a))^.72*62
      local r=16.5-7.5*sin(a)^2+hash(i,1,625)*4
      for q=0,2 do local b=q*2.1+i egg(s,x+cos(b)*4,d+sin(b)*5,z+hash(i,q,626)*4,r*.86,r*.8,r*.72,0xc8c8c8) end
    end
    for i=0,22 do local a=i*2.4 local e=i%2 local r=12+hash(i,3,625)*13 egg(s,(e==0 and .8 or 5.2)*U+cos(a)*r,d+sin(a)*r*.8,2,6+i%3*2,5,5+i%4,0xb8b8b8) end
    strata(s,3,8.6)
    for i=0,40 do local u=i/40 local a=pi*u if u>.2 and u<.8 then for q=0,1 do limb(s,3*U-cos(a)*2.2*U+q*3,d-2+q*5,sin(a)^.72*62+9,3*U-cos(a)*2.2*U+q*3+hash(i,q,627)*3-1,d-2+q*5,sin(a)^.72*62+14+hash(i,q,628)*4,.7,.2,q==0 and 0xe8d9a2 or 0xb39c5c) end end end
  end)
  big('rockneedle',function(s)
    local c,d=1*U,-1*U
    for i=0,30 do local u=i/30 local r=15*(1-u*.62)+hash(i,1,631)*3.4-(i%8<2 and 3 or 0) for q=0,2 do local b=q*2.1+i*.4 egg(s,c+cos(b)*3+u*u*6,d+sin(b)*3,u*92,r*.9,r*.84,4.4,0xc8c8c8) end end
    egg(s,c+7,d,99,13,12,7,0xd0d0d0) for i=0,14 do local a=i*2.4 egg(s,c+cos(a)*17,d+sin(a)*17,2,6,5,4+i%3*2,0xb8b8b8) end
    strata(s,5,7.4)
  end)
  -- The bones of a giant beast. The far part and the near part are two pictures, so the hero can walk between the ribs.
  local bone,bone2,bone3=0xeadfc2,0xd6c8a4,0xb3a27c
  local function rib(s,x,side,wide,high,lean)
    local px,py,pz=x,-1.5*U,high
    for i=1,12 do
      local u=i/12
      local a=u*pi*.62
      local y,z=-1.5*U+side*sin(a)*wide,high*(1-(u^1.7))
      local nx=x+lean*u*u
      limb(s,px,py,pz,nx,y,max(-1,z),2.7-u*.9,2.7-u*1,u>.8 and bone3 or i%2==0 and bone or bone2)
      px,py,pz=nx,y,max(-1,z)
    end
  end
  big('ribs_far',function(s)
    for i=0,5 do local u=i/5 rib(s,(1.2+i*.86)*U,1,27+sin(u*pi)*8,36+sin(u*pi)*14,-7) end
    for i=0,20 do local u=i/20 local x=(.2+u*6)*U local z=10+sin(min(1,u*1.15)*pi)^.7*40 egg(s,x,-1.5*U,z,5.4,3.9,4,i%2==0 and bone or bone2) limb(s,x,-1.5*U,z+2,x-3,-1.5*U,z+9-abs(u-.5)*6,1.8,.6,bone2) end
  end)
  big('ribs_near',function(s)
    for i=0,5 do local u=i/5 if i~=3 then rib(s,(1.2+i*.86)*U,-1,27+sin(u*pi)*8,36+sin(u*pi)*14,-7) end end
    limb(s,3.6*U,-3*U,1.6,4.7*U,-3.2*U,2,2.6,1.9,bone2)
    for i=0,9 do local a=i*2.4 egg(s,(3+cos(a)*2.4)*U,-2.6*U+sin(a)*6,.8,5,3,1.6,0xc3ae70) end
  end)
  big('greatskull',function(s)
    local c,d=1.1*U,-1*U
    -- The skull looks to the lower right. Its horns lie to both sides.
    egg(s,c-4,d,17,20,16.5,14,bone) egg(s,c+15,d,12,17,11,9,bone) egg(s,c+27,d,9.4,9,9,6.6,bone2) limb(s,c-6,d,3,c+27,d,2.6,7,5,bone2)
    for e=-1,1,2 do
      egg(s,c+11,d+e*10.4,18,6,4.2,5.4,0x2a1c1c) egg(s,c+30.6,d+e*4,11.6,2.8,2,2.4,0x2a1c1c) limb(s,c-2,d+e*11,25,c+17,d+e*9.6,24.6,3.2,2.6,bone)
      for i=0,5 do limb(s,c+8+i*4.6,d+e*(9.4-i*.7),7.4,c+8.6+i*4.6,d+e*(9.6-i*.7),2.6,1.5,.5,0xfff8e4) end
      local px,py,pz=c-10,d+e*12,24
      for i=1,14 do local u=i/14 local x,y,z=c-10-sin(u*2.4)*17+u*u*26,d+e*(12+sin(u*pi*.9)*22),24+u*18-u*u*12 limb(s,px,py,pz,x,y,z,5*(1-u*.75),5*(1-u*.8),i%2==0 and 0x9a8a68 or 0xb8a57c) px,py,pz=x,y,z end
    end
    skin(s,function(x,y,z,q) if hash(floor(x/2),floor(y/2)+floor(z/3)*7,641)>.88 then return mul(q,.82) end if z<4 then return mix(q,0xb39c5c,.35) end end)
    for i=0,14 do local a=i*2.4 local r=24+i%4*3 limb(s,c+cos(a)*r,d+sin(a)*r*.8,0,c+cos(a)*(r+1),d+sin(a)*r*.8,5+i%3*2,.7,.2,i%2==0 and 0xe8d9a2 or 0xb39c5c) end
  end)
  -- The gate of the bridge: two thick posts and a beam with a lamp.
  -- Gates of the palisade of Dustwall. axis is x or y, the direction of the fence.
  for _,axis in ipairs{'x','y'} do big('ranchgate_'..axis,function(s)
    local function at(u,w,z) if axis=='x' then return u*U,-.5*U-w,z end return .5*U+w,-u*U,z end
    local function beam(u,w,z,u2,w2,z2,r,r2,c) local x,y,q=at(u,w,z) local a,b,t=at(u2,w2,z2) limb(s,x,y,q,a,b,t,r,r2,c) end
    for _,u in ipairs{.5,4.5} do
      beam(u,0,0,u,0,60,5.4,4.6,0x6f5036) beam(u,0,60,u,0,66,4.8,1,0x9a7450) for i=0,3 do local x,y,z=at(u,0,38+i*2.2) egg(s,x,y,z,5.8,5.8,1.1,i%2==0 and rope or 0xa88c58) end
      for i=0,5 do local x,y=at(u,0,0) local a=i*2.4 egg(s,x+cos(a)*7,y+sin(a)*7,1.4,4,4,3,0x9a948a) end
    end
    beam(-.1,0,52,5.1,0,52,3.6,3.6,0x7d5b3c) beam(.3,0,45,4.7,0,45,2,2,0x6b4a30) for i=0,7 do beam(.7+i*.5,0,45,.7+i*.5,0,52,1,1,0x6b4a30) end
    -- The horns of a bull in the middle, and two cloths.
    local x,y=at(2.5,axis=='x' and 3.4 or 3.4,0)
    egg(s,x,y,53,3.4,3.4,5,0xeadfc2) egg(s,x+(axis=='y' and 1.6 or 0),y-(axis=='x' and 1.6 or 0),48.6,2.3,2.3,3.4,0xd6c8a4) for e=-1,1,2 do beam(2.5+e*.12,3.6,56,2.5+e*.42,3.8,57,1.8,1.6,0xd6c8a4) beam(2.5+e*.42,3.8,57,2.5+e*.56,3.8,64,1.6,.4,0x8a7858) ball(s,select(1,at(2.5+e*.06,axis=='x' and 6.4 or 6.4,54)),select(2,at(2.5+e*.06,6.4,54)),54,.9,0x2a1c1c) end
    for _,u in ipairs{1.3,3.7} do local ax,ay=at(u-.28,2.6,44) local bx,by=at(u+.28,2.6,44) quad(s,{ax,ay,45},{bx,by,45},{bx,by,28},{ax,ay,28},0xb8442e) tri(s,{ax,ay,28},{bx,by,28},{(ax+bx)/2,(ay+by)/2,22},0xb8442e) local cx,cy=at(u,3.2,38) for i=0,7 do local a=i*pi/4 limb(s,cx+(axis=='x' and cos(a)*3 or 0),cy+(axis=='y' and cos(a)*3 or 0),37+sin(a)*3,cx+(axis=='x' and cos(a+.78)*3 or 0),cy+(axis=='y' and cos(a+.78)*3 or 0),37+sin(a+.78)*3,.6,.6,0xf0c860) end end
  end) end
  -- A watch tower of round posts with a roof of split boards.
  big('watchtower',function(s)
    local c,d=1*U,-1*U
    for a=-1,1,2 do for b=-1,1,2 do limb(s,c+a*15,d+b*15,0,c+a*11,d+b*11,76,2.7,2.1,0x6f5036) end end
    for i=0,2 do local z,z2=6+i*18,24+i*18 local r,r2=15-z*.052,15-z2*.052 for e=-1,1,2 do limb(s,c-r,d+e*r,z,c+r2,d+e*r2,z2,1.1,1.1,0x8f6844) limb(s,c+e*r,d-r,z,c+e*r2,d+r2,z2,1.1,1.1,0x8f6844) end end
    for i=0,8 do limb(s,c-3,d-16.4+i*.42,6+i*6,c+3,d-16.4+i*.42,6+i*6,.7,.7,wood2) end for e=-1,1,2 do limb(s,c+e*3.2,d-17,0,c+e*3.2,d-13,58,.9,.9,wood2) end
    box(s,c,d,58,32,32,3,wood2) for i=-3,3 do box(s,c+i*4.6,d,60,.7,32,.6,0x4c3524) end
    for e=-1,1,2 do for _,z in ipairs{65,71} do limb(s,c-15,d+e*15,z,c+15,d+e*15,z,1.2,1.2,0x8f6844) limb(s,c+e*15,d-15,z,c+e*15,d+15,z,1.2,1.2,0x8f6844) end end
    for i=-4,4 do limb(s,c+i*3.6,d-15.4,60,c+i*3.6,d-15.4,72,1.1,1.1,i%2==0 and 0x7a5638 or 0x8f6844) limb(s,c+15.4,d+i*3.6,60,c+15.4,d+i*3.6,72,1.1,1.1,i%2==0 and 0x7a5638 or 0x8f6844) end
    ball(s,c,d-2,80,3.2,0xffc060,true)
    local e=21
    quad(s,{c-e,d-e,84},{c+e,d-e,84},{c,d,104},{c,d,104},0x8a7560) quad(s,{c+e,d-e,84},{c+e,d+e,84},{c,d,104},{c,d,104},0x786552) quad(s,{c-e,d-e,84},{c-e,d+e,84},{c,d,104},{c,d,104},0x8a7560) quad(s,{c-e,d+e,84},{c+e,d+e,84},{c,d,104},{c,d,104},0x786552)
    skin(s,function(x,y,z,q) if z>83.4 then local v=(z-84)/20*7 local r=max(abs(x-c),abs(y-d)) local u=(abs(x-c)>abs(y-d) and y or x)/3.4 local row=floor(v) if v%1<.16 then return mul(q,.55) end return mul(q,.8+.36*hash(floor(u+row%2*.5),row,651)) end end)
    limb(s,c,d,103,c,d,112,.7,.5,iron) tri(s,{c,d,112},{c,d,106},{c+9,d+3,109},0xb8442e)
  end)
  -- The mast on the square of Reedholm: three rings of lanterns, and a white heron above them.
  big('lanternmast',function(s)
    local c,d=.5*U,-.5*U
    for i=0,2 do egg(s,c,d,1+i*2.2,15-i*2.6,15-i*2.6,2,i%2==0 and 0x6f5036 or 0x8f6844) end
    for i=0,7 do local a=i*pi/4 limb(s,c+cos(a)*12,d+sin(a)*12,0,c+cos(a)*3,d+sin(a)*3,17,1.5,1.1,0x5e4430) end
    limb(s,c,d,0,c,d,116,3.3,1.7,0x7d5b3c)
    for i=0,16 do local z=8+i*6.2 for j=0,7 do local a=j*pi/4+i*.4 egg(s,c+cos(a)*(3.3-z*.012),d+sin(a)*(3.3-z*.012),z,.8,.8,.7,i%4==0 and 0xcdb078 or 0x6a4a30) end end
    local rings={{46,34,11},{72,25,9},{95,15,6}}
    for n,q in ipairs(rings) do
      local z,r,m=q[1],q[2],q[3]
      -- The hoop hangs on ropes from the mast.
      for i=0,35 do local a,b=i*pi/18,(i+1)*pi/18 limb(s,c+cos(a)*r,d+sin(a)*r,z,c+cos(b)*r,d+sin(b)*r,z,1,1,i%3==0 and 0xcdb078 or 0x8f6844) end
      for i=0,3 do local a=i*pi/2+pi/4 limb(s,c+cos(a)*r,d+sin(a)*r,z,c,d,z+17,.5,.5,0xcdb078) end
      for i=0,m-1 do
        local a=(i+n*.4)/m*2*pi
        local x,y=c+cos(a)*r,d+sin(a)*r
        local l=6+i%3*3
        limb(s,x,y,z,x,y,z-l,.35,.35,0x4c3524)
        local hue=({0xffd76a,0xffb85a,0xf2f08a})[(i+n)%3+1]
        egg(s,x,y,z-l-3.6,2.7,2.7,3.5,hue,true) egg(s,x,y,z-l-.4,1.8,1.8,.7,0x5a3f28) egg(s,x,y,z-l-7,1.5,1.5,.6,0x5a3f28)
        for j=0,1 do ball(s,x+1.6,y-1.2+j*2,z-l-3+j*-1.4,.7,0xfffbe0,true) end
      end
    end
    -- The heron spreads its wings.
    local z=118
    limb(s,c,d,z-2,c,d,z+5,.7,.7,0x4a4a50) egg(s,c,d,z+7,4.2,2.4,2.6,0xf4f4ee)
    limb(s,c+2.6,d,z+8.4,c+4,d,z+13,1.2,.8,0xf4f4ee) limb(s,c+4,d,z+13,c+3,d,z+16,.8,.8,0xf4f4ee) ball(s,c+3.4,d,z+16.8,1.3,0xf4f4ee) limb(s,c+4.4,d,z+16.8,c+8.6,d-.4,z+16,.6,.2,0xe0a040) limb(s,c+2.6,d,z+17.4,c-1.6,d,z+17.8,.5,.2,0x2a2e40)
    for e=-1,1,2 do for i=0,6 do local u=i/6 limb(s,c+1.4-u*2.6,d+e*(2+u*13),z+8+u*7,c-3-u*4.6,d+e*(3+u*14),z+5+u*3.6,1,.5,i>3 and 0x5a6a80 or 0xeef0ec) end limb(s,c+1.6,d+e*2,z+8.6,c-.8,d+e*15,z+15.4,1.1,.6,0xffffff) end
  end)
  -- An old tree in the mire. The people of Reedholm hung a lantern in it for each boat that did not come home.
  big('lanterntree',function(s)
    local c,d=U,-U
    local bark,bark2,moss={0x54443a,0x65523f,0x453730},0x7a644c,{0x4f7040,0x648a4c,0x3f5c38}
    local lamps={}
    -- Roots that stand in the mud.
    for i=0,10 do
      local a=i*2*pi/11+hash(i,1,711)*.5
      local r=15+hash(i,2,711)*11
      local x,y,z=c+cos(a)*5,d+sin(a)*5,24+hash(i,3,711)*12
      for q=1,6 do local u=q/6 local nx,ny,nz=c+cos(a)*(5+r*u^1.2),d+sin(a)*(5+r*u^1.2),z*(1-u)^1.25 limb(s,x,y,z*(1-(q-1)/6)^1.25,nx,ny,nz,2.7-u*1.2,2.5-u*1.3,bark[i%3+1]) x,y=nx,ny end
    end
    -- The trunk turns around itself.
    for k=0,4 do local px,py,pz for q=0,16 do local u=q/16 local a=k*1.257+u*2.4 local r=5.6*(1-u*.55) local x,y,z=c+cos(a)*r+sin(u*3)*3,d+sin(a)*r-u*4,16+u*66 if px then limb(s,px,py,pz,x,y,z,3.6-u*1.6,3.5-u*1.6,k%2==0 and bark[2] or bark[1]) end px,py,pz=x,y,z end end
    -- The branches. Each one bends up, and its thin ends hang.
    local function branch(x,y,z,a,l,r,rise,n)
      local px,py,pz=x,y,z
      for q=1,7 do
        local u=q/7
        local nx,ny,nz=x+cos(a)*l*u,y+sin(a)*l*u,z+rise*sin(u*2.1)+hash(q,floor(l),n)*3
        limb(s,px,py,pz,nx,ny,nz,r*(1-(q-1)/9),r*(1-q/9),bark[(q+n)%3+1])
        if q%2==0 then limb(s,nx,ny,nz,nx+cos(a+.9)*6,ny+sin(a+.9)*6,nz+5,.9,.4,bark2) end
        if q>2 then lamps[#lamps+1]={nx,ny,nz,q+n} end
        for i=0,5 do local e,f=(hash(i,q,n)-.5)*7,(hash(i,q,n+1)-.5)*7 egg(s,nx+e,ny+f,nz+2+hash(i,q,n+2)*4,4.4,4.4,2.3,moss[(i+q)%3+1]) if i%2==0 then local v=6+hash(i,q,n+3)*11 limb(s,nx+e,ny+f,nz+2,nx+e,ny+f,nz-v,.8,.2,moss[(i+n)%3+1]) end end
        px,py,pz=nx,ny,nz
      end
    end
    for i=0,8 do branch(c+1.6,d-3,58+i*3.6,i*2.4+.3,30-i%3*5,2.9,17-i,720+i*7) end
    for i=0,16 do local a=i*2.4 local r=sqrt(i)*3.2 egg(s,c+1+cos(a)*r,d-4+sin(a)*r,92+hash(i,4,712)*7-r*.4,6,6,3.4,moss[i%3+1]) end
    -- Small leaves on the crown and on the moss that hangs.
    skin(s,function(x,y,z,q,px,py)
      local r,g,b=floor(q/65536),floor(q/256)%256,q%256
      if g<=r*1.08 or g<=b then return end
      local u,v=floor((px+py*.6)/3.4),floor((py-px*.3)/2.6)
      local n=hash(u,v,714)
      if hash(px,py,715)>.95 and n<.4 then return mul(q,.45) end
      return mul(q,.62+n*.72,.66+n*.66,.6+n*.5)
    end)
    -- The lanterns in three colours.
    for i,q in ipairs(lamps) do
      local l=9+hash(i,5,713)*15
      local x,y,z=q[1]+(hash(i,6,713)-.5)*5,q[2]+(hash(i,7,713)-.5)*5,q[3]-l
      limb(s,x,y,q[3],x,y,z,.3,.3,0x3a2a20)
      local hue=({0xffd070,0xffa850,0xfff0a0,0x9ae0ff})[i%4+1]
      egg(s,x,y,z-3.2,2.5,2.5,3.1,hue,true) egg(s,x,y,z-.3,1.6,1.6,.6,0x4a3626) egg(s,x,y,z-6.2,1.3,1.3,.5,0x4a3626) ball(s,x+1.3,y-1.3,z-2.6,.7,0xfffff0,true)
    end
  end)
  -- The wheel of the wind pump turns in 4 pictures.
  for f=1,4 do big('windpump',function(s)
    local c,d=1*U,-1*U
    for a=-1,1,2 do for b=-1,1,2 do limb(s,c+a*13,d+b*13,0,c+a*3,d+b*3,74,1.9,1.3,0x7d5b3c) end end
    for i=0,3 do local z=8+i*16 local r=13-z*.135 local r2=13-(z+16)*.135 for e=-1,1,2 do limb(s,c-r,d+e*r,z,c+r,d+e*r,z,.9,.9,0x8f6844) limb(s,c+e*r,d-r,z,c+e*r,d+r,z,.9,.9,0x8f6844) limb(s,c-r,d+e*r,z,c+r2,d+e*r2,z+16,.6,.6,0x6b4a30) end end
    limb(s,c,d,0,c,d,74,.8,.8,iron) limb(s,c,d-9,78,c,d+13,78,1.5,1.2,iron)
    quad(s,{c,d+10,74},{c,d+24,71},{c,d+24,87},{c,d+10,82},0xb8442e)
    for i=0,11 do local a=i*pi/6+(f-1)*pi/24 local ca,sa=cos(a),sin(a) limb(s,c,d-9.6,78,c+ca*20,d-9.6,78+sa*20,.4,.4,0x4a4e5c)
      quad(s,{c+ca*8-sa*1.2,d-10,78+sa*8+ca*1.2},{c+ca*20-sa*3.6,d-11.4,78+sa*20+ca*3.6},{c+ca*20+sa*2.6,d-9.4,78+sa*20-ca*2.6},{c+ca*8+sa*1.2,d-9.6,78+sa*8-ca*1.2},i%3==0 and 0xe8dcc0 or 0xcbbd9c) end
    for i=0,23 do local a=i*pi/12 limb(s,c+cos(a)*14,d-10.4,78+sin(a)*14,c+cos(a+pi/12)*14,d-10.4,78+sin(a+pi/12)*14,.5,.5,0x4a4e5c) end ball(s,c,d-11.6,78,2.4,0xd0a050)
    -- The pump fills a trough.
    box(s,c-1,d-19,5,24,8,8,0x7d5b3c) box(s,c-1,d-19,9.2,21,5.4,.8,0x4a90a8) limb(s,c,d,12,c,d-14,14,1.1,1,iron) limb(s,c,d-14,14,c,d-17,10,.9,.9,0x9fd4e4)
  end,f) end
  -- The ship on its slip at Reedholm. The stem is on the right.
  big('halfship',function(s)
    local d=-1.5*U
    local x0,x1=.35*U,7.4*U
    for i=0,5 do local x=(1+i*1.2)*U box(s,x,d,2,5,30,4,0x5b4630) box(s,x,d,6,6,8,5,0x6b5238) end
    limb(s,x0+6,d,11,x1-16,d,11,3,3,0x8a6a48)
    local function half(u) return (u<.12 and 13+u*40 or u<.62 and 18+sin((u-.12)*pi)*3 or 21*sqrt(max(0,1-((u-.62)/.4)^2)))*1.05 end
    local function low(u) return 11+max(0,u-.72)^2*150+max(0,.12-u)*60 end
    local function top(u) return 44+((u-.45)*2)^2*13 end
    -- Planks close the lower part of the hull on both sides. The near side is still open above them.
    for side=-1,1,2 do for i=0,46 do
      local u,v=i/47,(i+1)/47
      local rows=side==1 and 9 or (u<.5 and 5 or 4)
      for r=0,rows-1 do
        local function pt(t,q) local h=half(t) local a=q/9 local z=low(t)+(top(t)-low(t))*a^1.25 return {x0+(x1-x0)*t,d+side*h*sin(min(1,a*1.5+.12)*pi/2),z} end
        local keepit=side==1 or r<rows-1 or hash(floor(i/6),r,661)>.4
        if keepit then local c=mix(0x8f6a42,0xc09a64,hash(floor(i/7)+r*3,r+side,662)) quad(s,pt(u,r),pt(v,r),pt(v,r+.86),pt(u,r+.86),c) end
      end
    end end
    -- Frames stand like ribs.
    for i=0,11 do local u=.04+i*.077 local h=half(u) for side=-1,1,2 do local px,py,pz for q=0,8 do local a=q/8 local z=low(u)+(top(u)+4-low(u))*a^1.25 local x,y=x0+(x1-x0)*u,d+side*(h-1.6)*sin(min(1,a*1.5+.12)*pi/2) if px then limb(s,px,py,pz,x,y,z,1.7,1.5,i%2==0 and 0xa8824e or 0x97713f) end px,py,pz=x,y,z end end end
    local px,pz=x1-30,low(.86) for i=1,9 do local q=i/9 local x,z=x1-30+q*36-q*q*3,low(.86)+q*q*62 limb(s,px,d,pz,x,d,z,2.7,2.3,0x7d5b3c) px,pz=x,z end
    limb(s,x0+2,d,11,x0-3,d,62,2.6,2.2,0x7d5b3c)
    for i=0,3 do local u=.16+i*.17 limb(s,x0+(x1-x0)*u,d-half(u)+2,36,x0+(x1-x0)*u,d+half(u)-2,36,1.2,1.2,0x8a6a48) end
    for i=0,4 do limb(s,x0+30+i*5,d-2,38,x0+98+i*4,d+4+i*1.4,38.4,1.7,1.7,i%2==0 and 0xc8a470 or 0xb0905c) end
    -- The scaffold and a ladder.
    for i=0,3 do local x=(1.2+i*1.7)*U limb(s,x,d-29,0,x,d-27,50,1.2,1,0x9a7a50) limb(s,x,d-28,30,x,d-14,30,.9,.9,0x8a6a48) end limb(s,1*U,d-28,30,6.6*U,d-28,30,1,1,0x9a7a50) for i=0,2 do limb(s,1.1*U,d-21-i*3,31,6.4*U,d-21-i*3,31,1.3,1.3,i==1 and 0xb0905c or 0xa08050) end
    for e=0,1 do limb(s,(5.4+e*.3)*U,d-36,0,(5.4+e*.3)*U,d-27,33,.8,.8,wood2) end for i=1,6 do limb(s,5.4*U,d-36+i*1.4,i*4.8,5.7*U,d-36+i*1.4,i*4.8,.6,.6,wood2) end
  end)
  -- A round gate in a wall, on the road to the graves.
  big('roundgate',function(s)
    local d=-.5*U
    box(s,2.5*U,d,3,5.6*U,14,6,0x8f9890)
    box(s,2.5*U,d,33,5*U,9,56,0xe6e0d0)
    -- Cut the round way.
    local cx,cz,r=2.5*U,30,25
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.px[i*4+3]>0 then
        local sx,sy,q=(x+.5-s.ox)/2,(y+.5-s.oy)/2,s.z[i]/2
        local wy,z=sy*SE+q*CE,q*SE-sy*CE
        local mx=.70711*(wy+sx)
        if (mx-cx)^2+(z-cz)^2<r*r and z>1 or abs(mx-cx)<17 and z<cz and z>1 then s.px[i*4+3]=0 s.z[i]=-1e9 end
      end
    end end
    -- The thickness of the wall shows at the far side of the hole.
    for i=0,40 do local a=-pi*.28+i/40*pi*.85 for q=0,3 do local x,z=cx+cos(a)*(r+.6),cz+sin(a)*(r+.6) if z>4 then egg(s,x,d-3+q*2.4,z,1.5,1.7,1.5,0xb8b4a4) end end end
    for i=0,46 do local a=-pi*.24+i/46*pi*1.48 local x,z=cx+cos(a)*(r+1.6),cz+sin(a)*(r+1.6) if z>4 then egg(s,x,d-5,z,2.4,1.2,2.4,i%2==0 and 0x98a39c or 0x86918b) end end
    skin(s,function(x,y,z,q) if z>8 and z<20+3*sin(x*.2) and hash(floor(x/2),floor(z/2),671)>.55 then return mix(q,0x6d8450,.5) end if z>50 and hash(floor(x/3),1,672)>.7 and z>61-hash(floor(x/3),2,672)*12 then return mul(q,.86) end end)
    -- The roof with tiles.
    for i=0,28 do local x=(-.1+i*.186)*U local lift=max(0,abs(i-14)-9)^2*.32 for e=-1,1,2 do for j=0,4 do limb(s,x,d+e*(2+j*2.4),70+lift-j*2.2,x,d+e*(4.4+j*2.4),67.8+lift-j*2.2,1.7,1.7,(i+j)%2==0 and 0x3f6a62 or 0x4f8076) end end egg(s,x,d,71.4+lift,2.8,2.2,2.4,0x2f524c) end
    for e=-1,1,2 do local x=(2.5+e*2.05)*U egg(s,x,d-7,44,3,3,4.2,0xffb060,true) limb(s,x,d-7,48,x,d-6,58,.4,.4,dark) for j=0,1 do egg(s,x,d-7,40+j*8,2.4,2.4,.9,0x4c3524) end end
  end)
  -- The bell of the dead city.
  big('oldbell',function(s)
    local d=-.5*U
    local pale=0xd2c7a9
    for _,x in ipairs{.45*U,2.55*U} do box(s,x,d,2,13,15,4,mul(pale,.9)) for i=0,8 do box(s,x,d,6.6+i*5.4,10-i*.2,11,5.2,mul(pale,.88+hash(i,floor(x),681)*.2),(hash(i,2,681)-.5)*.06) end end
    box(s,1.5*U,d,56,3*U,12,6,pale) box(s,1.5*U,d,60.4,2.5*U,9,3,mul(pale,1.08))
    limb(s,1.5*U,d,54,1.5*U,d,46,1.3,1.3,iron)
    for i=0,16 do local u=i/16 local r=4.5+u^2.4*8.5+(u>.9 and 1.6 or 0) egg(s,1.5*U,d,45-u*24,r,r,1.5,(i==4 or i==12) and 0xe0b45c or 0xa87a3c) end egg(s,1.5*U,d,21,10,10,1,0x3a2618) ball(s,1.5*U,d,20,3,0x6a4c28)
    skin(s,function(x,y,z,q) if z>18 and z<46 and abs(x-1.5*U)<16 and hash(floor(x/2),floor(z/2),682)>.8 then return mix(q,0x5f9a80,.3) end if hash(floor(x/3),floor(z/3),683)>.9 then return mix(q,0x7f8c55,.6) end end)
    for i=0,15 do ball(s,.2*U+sin(i)*2,d-6,58-i*2.6,1.3,i%2==0 and 0x567a38 or 0x86a552) end
  end)
  -- The rack of the hunter Harrow with his trophies.
  big('trophies',function(s)
    local d=-.5*U
    for _,x in ipairs{.3*U,2.7*U} do limb(s,x,d,0,x,d,46,2.2,1.9,0x6f5036) limb(s,x,d-8,0,x,d,24,1.2,1.1,0x6f5036) end
    limb(s,0,d,42,3*U,d,42,2,2,0x7d5b3c) limb(s,.2*U,d,24,2.8*U,d,24,1.5,1.5,0x7d5b3c)
    -- A skin with stripes, two skulls with horns, and claws on a line.
    quad(s,{.45*U,d-2.6,41},{1.15*U,d-2.6,41},{1.1*U,d-3.4,14},{.5*U,d-3.4,14},0xc8924e) for i=0,5 do limb(s,.5*U,d-3.6,37-i*4,.76*U,d-3.6,35-i*4,.9,.3,0x4a2c1c) limb(s,1.1*U,d-3.6,37-i*4,.86*U,d-3.6,35-i*4,.9,.3,0x4a2c1c) end
    for i,x in ipairs{1.55*U,2.25*U} do egg(s,x,d-3.4,35,3.6,3,5,0xeadfc2) egg(s,x,d-5,30,2.4,2.2,3.6,0xd6c8a4) for e=-1,1,2 do ball(s,x+e*1.7,d-6,35.6,1,0x2a1c1c) limb(s,x+e*2,d-3.4,38,x+e*7,d-3.4,40+i,1.5,1.2,0x9a8a68) limb(s,x+e*7,d-3.4,40+i,x+e*(i==1 and 9 or 5),d-3.4,49,1.2,.3,0x8a7858) end end
    for i=0,8 do limb(s,(1.35+i*.15)*U,d-2,23,(1.36+i*.15)*U,d-2.4,17+i%2*2,.9,.2,i%3==0 and 0xf6eed8 or 0xd6c8a4) end
  end)
end
