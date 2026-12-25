-- Many heads on one body: the hydra, its young and the serpent with eight heads.
-- The state of the heads is one number, m.extra. Its lower part has one digit with 3 values for each head:
--   0 awake, 1 a stump, 2 asleep.
-- The upper part has one digit with 8 values for each head. 0 is always the normal case, so a rule can leave it out:
--   awake    0 grown, 1 to 6 still small, 7 no neck at this place
--   a stump  0 a fresh wound, 1 to 6 it swells and glows, 7 burnt
-- m.which is the head that acts in bite, look, quarrel, drink and wake. Without it, each bite takes the next head,
-- and all heads drink or wake. The blows of a creature that has no movement of its own are bites too.
-- m.goal is the barrel of the head that drinks. G.necks.drink sets both fields.
-- A bite and a movement keep the head that they start with, also when a rule changes m.which or cuts this head.
-- Options of a look, beside its colours:
--   heads  2 to 9              head   snake or dragon     gold    the number of a gold head that falls last
--   k      size of the figure  skull  size of a head      neck,r  length and radius of a neck    fan    angle of the outer necks
--   rise   the height of the fan, less than 1 for a body so large that its heads leave the view of the player
--   long, wide, high, stand    the body and its height    leg     thickness of the legs          claws  on each foot
--   tails  1, or up to 8 thin  links  parts of a tail     tailStep  length of a part             shift  moves the body forward
--   plates, scutes, thorns     rows on the belly, on the front of a neck and on its back         ring   a second colour of the necks
--   spikes=false  no spikes and no dark stripe on the back
--   moss   the colour of a back like a hill, with rocks and pines
--   burn   a black scar on a burnt stump
--   skin   the name of its meshes in skins.bin: one for the body, one for a neck with its head, and one for the gold neck. With it, the
--          options of the shape describe only the skeleton. scripts/thornkeep/skins/make.py models the meshes in Blender.
--   snout  the length of a head            room  the least way between two heads
--   eyes   the place of an eye on the head: forward, to the side, up, and its size
local P={}
local sin,cos,pi,max,min,abs,floor,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt,math.atan2
local TAU=2*pi
local PLAIN=3^9                              -- The first number of the upper part.
local bone=0xf1e6c8
local function ease(t) if t<=0 then return 0 elseif t>=1 then return 1 end return t*t*(3-2*t) end

-- The heads fill a fan: the outer ones are low and the middle ones are high. All numbers start at the chest.
local fans=setmetatable({},{__mode='k'})
local function fan(o)
  local m=fans[o]
  if m then return m end
  m={}
  fans[o]=m
  local n,wide,len,W=o.heads,o.fan or min(1.48,o.heads*.3),o.neck or 30,o.wide or 7.8
  m.len,m.fore,m.shift=len,(o.long or 11)*.58,o.shift or 0
  m.top=len*(o.rise or 1)                    -- The measure for the height of the heads.
  for _,k in ipairs{'f','bx','by','bz','al','ca','sa','F','S','H','X','Y','yaw','ph','bow','n1','n2','gx','gy','gF','gS','px','py','wx','wy','rank','side','order','next','last'} do m[k]={} end
  for i=1,n do
    local f=n>1 and (i-(n+1)/2)/((n-1)/2) or 0
    -- q is different for neighbours and also for the two sides, so the heads do not stand in one line from any direction.
    local a,q=f*wide,(i*.618034)%1-.5
    m.f[i],m.side[i],m.ph[i],m.order[i]=f,i%2*2-1,i*2.399,i
    -- The base of the neck, the place of its head, and the direction in which the neck leaves the chest.
    -- The low heads reach forward and the high ones stand back, so the heads form an arc from the side too.
    m.bx[i],m.by[i],m.bz[i]=3.4-abs(f)*1.5+q*7,f*W*.74,2.9-abs(f)*2.6-q
    m.X[i],m.Y[i],m.H[i]=7+(1-cos(a))*10+q*22,sin(a)*len*1.04,cos(a)*m.top*1.08+1.5+q*4+(o.gold==i and 5 or 0)
    local x,y=m.X[i]-m.bx[i],m.Y[i]-m.by[i]
    m.al[i]=a*.8
    local ca,sa=cos(m.al[i]),sin(m.al[i])
    -- The same place in the axes of the neck: forward and to the side.
    m.ca[i],m.sa[i],m.F[i],m.S[i]=ca,sa,x*ca+y*sa,y*ca-x*sa
    m.yaw[i]=-m.al[i]*.6+q*.3
    -- The necks of one side bow in the same direction, so they stay apart. The middle ones bow most, because the player sees them from the front.
    m.bow[i]=(f>0 and 1 or f<0 and -1 or m.side[i])*(2+4*ca)*len/30
    m.n1[i],m.n2[i]=1+i%2,1+(i+1)%3
    -- The place of the head on the ground when it sleeps, and in front of it the place of a barrel.
    local R,w=len*.92+i%2*5,f*1.5
    m.gx[i],m.gy[i]=R*cos(w),R*sin(w)
    R=R+(o.snout and o.snout+.5 or o.head=='dragon' and 9 or 7)*(o.skull or 1)+7/(o.k or 1)
    m.px[i],m.py[i]=R*cos(w),R*sin(w)
    x,y=m.gx[i]-m.bx[i],m.gy[i]-m.by[i]
    m.gF[i],m.gS[i]=x*ca+y*sa,y*ca-x*sa
    -- In the wave of bites, the heads strike along an arc.
    m.wx[i],m.wy[i]=cos(f*.9),sin(f*.9)
  end
  -- The middle heads bite first. In the death the outer necks fall first, and the gold head falls last.
  table.sort(m.order,function(a,b)
    local u,v=o.gold==a and -1 or abs(m.f[a]),o.gold==b and -1 or abs(m.f[b])
    if u==v then return a<b end
    return u<v
  end)
  for k,i in ipairs(m.order) do m.rank[i]=(n-k)/max(1,n-1) end
  -- The turn of a head that looks at the next head or at the last one.
  for i=1,n do
    if i<n then m.next[i]=atan2(m.Y[i+1]-m.Y[i],m.X[i+1]-m.X[i])-m.al[i] end
    if i>1 then m.last[i]=atan2(m.Y[i-1]-m.Y[i],m.X[i-1]-m.X[i])-m.al[i] end
  end
  return m
end

function P.models(M,kit)
  local ffi=require 'ffi'
  local Rig=kit.Rig
  local limb,egg,bond=Rig.limb,Rig.egg,Rig.bond
  local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
  local curve,paws,beats,bend=kit.curve,kit.paws,kit.beats,kit.bend
  -- Nodes. The legs follow the order hind left, hind right, front left, front right.
  local ROOT,BODY,CHEST,RUMP,THIGH,SHIN,FOOT,TAIL,NECK=0,1,2,3,4,8,12,16,56
  -- Each neck has 12 nodes: six links, the head, the jaw, the eyes, the mouth, the glow and the scar.
  local EACH,HEAD,JAW,EYE,MOUTH,GLOW,SCAR=12,6,7,8,9,10,11

  -- Shapes ---------------------------------------------------------------------
  -- The colours of a look that does not name its own ones.
  local normal={belly=0xd0c060,mouth=0xd0403a,eye=0xffe14a,horn=0xc08a4a,mane=0x8a3a2a,glow=0x9aff5a,goldc=0xe8c050,goldc2=0xa8742a,goldeye=0xff4a2a,
    moss2=0x688640,bush=0x3f6236,rock=0x8a8a90,pine=0x2f5a3a}
  -- One head on the nodes that start at b. g is its size. Return the place and the size of the mouth.
  local function snake(s,o,b,g,c,horn,eye)
    s.node=b+HEAD
    egg(s,.6*g,0,.4*g,3.5*g,3*g,2.1*g,c)
    limb(s,2.4*g,0,.5*g,6.6*g,0,.1*g,2*g,1.3*g,c)
    for d=-1,1,2 do
      -- The horn starts as a brow, which gives the head an angry look.
      limb(s,4.2*g,d*1.2*g,1.6*g,-2.6*g,d*3.5*g,3.1*g,1.15*g,.25*g,horn)
      limb(s,5.7*g,d*.95*g,-.5*g,5.9*g,d*1*g,-2.7*g,.5*g,.14*g,bone)
    end
    s.node=b+EYE
    for d=-1,1,2 do limb(s,3.9*g,d*1.55*g,1.2*g,5.2*g,d*1.5*g,.7*g,.65*g,.45*g,eye,true) end
    s.node=b+JAW
    limb(s,0,0,-.5*g,5.3*g,0,-.5*g,1.7*g,1*g,o.belly)
    return 2.9*g,.45*g,2.7*g,1.35*g,.55*g
  end
  local function dragon(s,o,b,g,c,horn,eye)
    s.node=b+HEAD
    egg(s,0,0,.6*g,3.6*g,3*g,2.6*g,c)
    limb(s,2.4*g,0,.4*g,8*g,0,-.2*g,2.1*g,1.5*g,c)
    egg(s,8.4*g,0,.6*g,1.3*g,1.9*g,1.1*g,o.nose or c)
    limb(s,-1*g,0,1.8*g,-6.5*g,0,1.6*g,2.3*g,.3*g,o.mane)
    for d=-1,1,2 do
      limb(s,1.4*g,d*1.5*g,2.2*g,-5.4*g,d*3.8*g,6*g,1.05*g,.25*g,horn)
      limb(s,7.4*g,d*1.1*g,-.8*g,7.6*g,d*1.15*g,-3.3*g,.55*g,.14*g,bone)
    end
    s.node=b+EYE
    for d=-1,1,2 do limb(s,3*g,d*1.9*g,1.35*g,4.4*g,d*1.75*g,1*g,.6*g,.4*g,eye,true) end
    s.node=b+JAW
    limb(s,0,0,-.6*g,6.8*g,0,-.7*g,1.8*g,1.1*g,o.belly)
    return 4*g,.4*g,3.2*g,1.4*g,.6*g
  end
  -- The eyes of a head that is a mesh. They glow, and they go away when the head sleeps.
  local function eyes(s,o,b,g,c,horn,eye)
    local x,y,z,r=unpack(o.eyes)
    s.node=b+EYE
    for d=-1,1,2 do limb(s,(x-.7)*g,d*(y+.1)*g,(z+.1)*g,(x+.7)*g,d*(y-.1)*g,(z-.1)*g,r*g,r*.75*g,eye,true) end
    return 3.4*g,.5*g,2.9*g,1.1*g,.4*g
  end
  -- A back like a hill, with moss, rocks and small pines.
  local function hill(s,o,L,W,H)
    s.node=RUMP
    egg(s,0,0,H*.24,L*.72,W*.88,H*.84,o.moss)
    egg(s,-L*.2,W*.26,H*.7,L*.4,W*.46,H*.46,o.moss2)
    s.node=CHEST
    egg(s,-.4,0,H*.3,L*.69,W*1.05,H*.97,o.moss)
    egg(s,L*.1,W*.34,H*.86,L*.4,W*.5,H*.46,o.moss2)
    egg(s,L*.22,-W*.36,H*1.02,2.9,2.7,2.5,o.bush)
    egg(s,L*.06,-W*.56,H*.95,2.2,2.1,1.9,o.bush)
    egg(s,L*.3,W*.62,H*.72,3,2.6,2.6,o.rock)
    s.node=BODY
    egg(s,-1,0,H*.34,L*.9,W*.93,H*.86,o.moss)
    egg(s,-L*.3,-W*.34,H*.76,L*.4,W*.44,H*.46,o.moss2)
    egg(s,-L*.2,W*.64,H*.76,2.8,2.4,2.4,o.rock)
    egg(s,L*.16,-W*.68,H*.74,3.4,2.6,2.6,o.rock)
    for i,q in ipairs{{-.62,.28,1.1},{-.1,-.1,1.45},{-.7,-.36,.9},{.3,.4,1}} do
      local x,y,z,g=q[1]*L,q[2]*W,H*(1.2-.42*(q[1]*q[1]+q[2]*q[2])),q[3]
      limb(s,x,y,z+2.6*g,x,y,z+6.4*g,2.8*g,1*g,o.pine)
      limb(s,x,y,z+6.4*g,x,y,z+10.6*g,1.9*g,.15*g,o.pine)
    end
  end

  -- With a skin, only the eyes, the mouth, the light and the scar are shapes.
  local function none() end
  local function build(s,own)
    local limb,egg,bond=limb,egg,bond
    if own.skin then limb,egg,bond=none,none,none end
    -- A look needs only its number of heads and the colour c.
    local o=setmetatable({},{__index=function(_,k) local v=own[k] if v==nil then v=normal[k] end return v end})
    local m,n=s.m,o.heads
    assert(n>1 and n<10 and (o.tails or 1)*(o.links or 8)<=NECK-TAIL,'A body with 2 to 9 heads has at most 40 parts of tails.')
    m.size,m.four,m.trot=o.k or 1,true,true
    s.fine=m.size>1.2                        -- The sway of long necks needs twice as many pictures.
    local c,c2,belly,belly2=o.c,o.c2 or o.c,o.belly,o.belly2 or o.belly
    local L,W,H=o.long or 11,o.wide or 7.8,o.high or 6.2
    local r,big=o.r or 2.6,H/6.2
    m.n,m.L,m.W,m.z,m.flat,m.big=n,L,W,o.stand or 10,H*.86,big
    m.reach=9.4*m.z/10                       -- The length of a leg.
    m.leg,m.falls,m.spit=m.reach/13.6,1.1+.17*n,min(17,26/m.size)
    -- A bite hits the side of a person: this far from the middle of the body, and this high above the ground.
    m.flank,m.chest=min((o.neck or 30)*.3,11/m.size),min(14,22/m.size)
    -- Trunk.
    s.node=RUMP egg(s,0,0,0,7.6*big,W*.9,H*.94,c)
    s.node=BODY egg(s,0,0,-.3,L*.92,W,H,c)
    -- The back is a hill, or it is darker than the sides.
    if o.moss then if not o.skin then hill(s,o,L,W,H) end else
      egg(s,-1,0,1.3,L*.86,W*.72,H*.92,c2)
      if o.spikes~=false then s.node=RUMP egg(s,-.6,0,1.1,7*big,W*.6,H*.86,c2) s.node=CHEST egg(s,-1.6,0,1.6,6.6*big,W*.74,H*1.02,c2) end
    end
    s.node=CHEST egg(s,0,0,.4,7.4*big,W*1.1,H*1.12,c)
    for i=0,(o.plates or 3)-1 do egg(s,3.8*big-i*1.3,0,-1.2-i*1.9*big,4.4*big,W*(.82-i*.04),2.1*big,i%2==0 and belly or belly2) end
    -- Legs.
    local g=o.leg or 1
    m.foot,m.out=1.5*g,3.4*g
    local skin=o.skin
    if skin then
      -- One skin for the trunk, the legs and the tails.
      local list={{at=BODY},{at=CHEST},{at=RUMP}}
      for l=0,3 do
        list[#list+1]={at=THIGH+l,aim=SHIN+l,side=true} list[#list+1]={at=SHIN+l,aim=FOOT+l,side=true} list[#list+1]={at=FOOT+l}
      end
      local n=o.links or 8
      for t=1,o.tails or 1 do
        local node=TAIL+(t-1)*n
        for i=0,n-1 do list[#list+1]=i<n-1 and {at=node+i,aim=node+i+1} or {at=node+i,away=node+i-1} end
      end
      Rig.skin(s,skin..'_body',list)
    end
    m.seat={BODY,-L*.24,0,H*(o.moss and 1.2 or 1.02)}  -- The place of a rider, behind the necks.
    m.tread=sqrt((L*.62)^2+(W*.72+m.out)^2)  -- The way from the middle of the body to a foot.
    local claws=o.claws or 3
    for l=0,3 do
      bond(s,THIGH+l,0,0,0,SHIN+l,0,0,0,3.7*g,2.7*g,c)
      bond(s,SHIN+l,0,0,0,FOOT+l,0,0,.6,2.5*g,2*g,c)
      s.node=FOOT+l
      egg(s,.9*g,0,0,2.9*g,2.6*g,1.4*g,c2)
      for j=1,claws do local y=j-(claws+1)/2 limb(s,2.6*g,y*1.5*g,-.1,4.6*g,y*1.9*g,-.8,.8*g,.25,bone) end
    end
    -- Tails. One tail is thick and carries spikes. Many tails are thin and fill a fan.
    local tails,links=o.tails or 1,o.links or 8
    m.tails,m.links,m.step,m.tail=tails,links,o.tailStep or 4.3,{}
    -- Thin tails bend more. Every second one stands up from the ground, so the player can count them.
    m.coil,m.wave,m.tip,m.spread=tails>1 and .17 or .09,tails>1 and 1.4 or .8,tails>1 and .3 or 0,tails>1 and 1.1 or .9
    for t=1,tails do
      local q0=tails>1 and 3.6 or 4.5
      local pr=tails>1 and 4.6 or 5
      local v=tails>1 and (t-(tails+1)/2)/((tails-1)/2) or 0
      m.tail[t]=v
      local node=TAIL+(t-1)*links
      for i=0,links-1 do
        local q=q0*(1-i/(tails>1 and links-.7 or links+.6))
        local k=(tails>1 and t%2==0 or tails==1 and i%2==1 and o.spikes~=false) and c2 or c
        if i==0 then bond(s,RUMP,-3.6*big,v*W*.6,0,node,0,0,0,pr,q*.94,k) else bond(s,node+i-1,0,0,0,node+i,0,0,0,pr,q*.94,k) end
        if tails==1 and o.spikes~=false and i<links-1 and i%2==0 then s.node=node+i limb(s,0,0,q*.7,-1.8,0,q+2.4,1,.2,o.horn) end
        pr=q
      end
    end
    if tails==1 and o.spikes~=false then
      for i=0,3 do
        s.node=i<1 and CHEST or i<3 and BODY or RUMP
        local x,z=({-3,1.5,-4.5,-2.5})[i+1],({H*1.1,H*1.1,H*1.12,H*.9})[i+1]
        limb(s,x,0,z-1,x-2,0,z+2.6,1.2,.25,o.horn)
      end
    end
    -- Necks.
    local q=fan(own)
    for k,v in pairs(q) do m[k]=v end
    m.mx,m.my,m.mz,m.mf,m.mh,m.nose={},{},{},{},{},{}
    m.room,m.clear=(o.room or 6.2)*(o.skull or 1),7+6*(o.skull or 1)
    if skin then
      -- Equal necks follow each other, so the graphics chip draws them at once.
      for q=0,o.gold and 1 or 0 do
        for i=1,n do
          if (q>0)==(o.gold==i) then
            local b=NECK+(i-1)*EACH
            local list={{at=b,turn=b+1,tube=true}}
            for j=1,5 do list[j+1]={at=b+j,tube=true} end
            list[7],list[8]={at=b+HEAD},{at=b+JAW}
            Rig.skin(s,skin..(q>0 and '_gold' or '_neck'),list)
          end
        end
      end
      limb,egg=Rig.limb,Rig.egg
    end
    for i=1,n do
      local b,gold=NECK+(i-1)*EACH,o.gold==i
      local g=(gold and 1.3 or skin and 1 or 1+.1*sin(i*2.4))*(o.skull or 1)
      -- The tube.
      local k1,k2=gold and o.goldc or c,gold and o.goldc2 or o.horn
      for j=0,skin and -1 or 5 do
        local r1,r2=r*(1.3-j*.115),r*(1.185-j*.115)
        local own=gold and j>=3
        bond(s,b+j,0,0,0,b+j+1,0,0,0,r1,r2*.95,own and k1 or o.ring and j%2==1 and o.ring or c)
        if j>0 and j<=(o.scutes or 3) then bond(s,b+j,0,0,-r1*.42,b+j+1,0,0,-r2*.42,r1*.74,r2*.74,j%2==0 and belly or belly2) end
        if j==2 and (o.thorns or 2)>1 or j==4 and (o.thorns or 2)>0 then s.node=b+j limb(s,1,0,r1*.6,-1.6,0,r1+2.2,1.1,.2,own and o.goldc2 or o.horn) end
      end
      local x,z,rx,ry,rz=(skin and eyes or o.head=='dragon' and dragon or snake)(s,o,b,g,gold and k1 or o.face or c,k2,gold and o.goldeye or o.eye)
      -- The inside of the mouth is also the wound of a stump, because a neck shows only one of them.
      s.node=b+MOUTH egg(s,x,0,z,rx,ry,rz,o.mouth)
      m.nose[i]=(o.snout or o.head=='dragon' and 8.4 or 6.6)*g
      m.mx[i],m.my[i],m.mz[i],m.mf[i],m.mh[i]=r*.62/rx,r*1.02/ry,r*1.02/rz,x*r*.62/rx,z*r*1.02/rz
      -- The light of a stump and of the breath. Its tail points into the neck or shows the way of a drop.
      s.node=b+GLOW limb(s,0,0,0,-2.4*r,0,0,r,.3*r,o.glow,true)
      if o.burn then s.node=b+SCAR egg(s,0,0,0,1.5,r*1.08,r*1.08,0x241a1c) end
    end
  end

  -- Poses ------------------------------------------------------------------------
  -- The weights of the three points that shape a neck and of its bow to the side, for the five inner joints and for the head.
  -- The joints lie closer together near the head, where a neck bends most.
  local W=ffi.new('float[24]')
  for j,u in ipairs{.2,.39,.57,.74,.88,1} do
    local v=1-u
    W[j*4-4],W[j*4-3],W[j*4-2],W[j*4-1]=3*u*v*v,3*u*u*v,u*u*u,({.3,.95,.7,-.3,-.65,0})[j]
  end
  local function tube(b,x1,y1,z1,x2,y2,z2,x3,y3,z3,bow)
    local px,py,pz=0,0,0
    local x,y,z=W[0]*x1+W[1]*x2+W[2]*x3,W[0]*y1+W[1]*y2+W[2]*y3+W[3]*bow,W[0]*z1+W[1]*z2+W[2]*z3
    for j=1,5 do
      local q=j*4
      local u,v,w=W[q],W[q+1],W[q+2]
      local nx,ny,nz=u*x1+v*x2+w*x3,u*y1+v*y2+w*y3+W[q+3]*bow,u*z1+v*z2+w*z3
      aim(b+j,b,x,y,z,nx-px,ny-py,nz-pz)
      px,py,pz,x,y,z=x,y,z,nx,ny,nz
    end
  end
  local kinds,mores,downs={},{},{}           -- The state of each head of the present figure, and how far it is down.
  local placed=ffi.new('float[27]')          -- The heads that have their place already, from the chest.
  -- The swing of a tail around the time 0 of its blow: to one side, fast to the other side, and slowly back.
  local function swish(t)
    if t<-.1 then return ease((t+.45)/.3) end
    if t<.07 then return 1-2*ease((t+.1)/.17) end
    return -1+ease((t-.12)/.42)
  end
  -- Return true when the body lies in the state code: a head sleeps, and no head is awake.
  local function lies(code,n)
    local low,high,sleeps=code%PLAIN,floor(code/PLAIN),false
    for _=1,n do
      local a,b=low%3,high%8
      low,high=(low-a)/3,(high-b)/8
      if a==0 and b<7 then return false end
      sleeps=sleeps or a==2
    end
    return sleeps
  end
  -- The head that acts: the one that the rules name, or the next one from the middle outward. It is awake in the state code.
  local function turn(m,code,blows,own)
    local low,high,n=code%PLAIN,floor(code/PLAIN),m.n
    for q=own and own>0 and own<=n and 0 or 1,n do
      local i=q==0 and own or m.order[(blows+q-1)%n+1]
      if floor(low/3^(i-1))%3==0 and floor(high/8^(i-1))%8==0 then return i end
    end
    return 0
  end

  local function move(s,p)
    local m,n=s.m,s.m.n
    local act,k,u,at=p.act,p.k or 0,p.u or 0,p.at or 1
    -- The high heads are close to the camera. The figure stands back, so that its depth stays inside the limits of a picture.
    -- A head that reaches for a barrel needs the same in the direction of the body.
    Rig.N[11]=-7.5*Rig.k-(p.goal and 5*Rig.N[8] or 0)
    if not act then k,u=0,0 end
    local fall=p.fall
    local w,h,f=p.wind,p.hit,p.follow
    -- A bite that is on its way ends slowly when another movement starts. A movement with a blow of its own takes over the numbers of the blow.
    local q=act and act~='bite' and at<.95 and 1-k or 1
    local bw,bh,bf=w*q,h*q,f*q
    -- A turn on the spot has steps too. swing is the length of a step and gait its height.
    local phase,gait=p.step,p.pace*(1-fall)
    local swing=gait
    local on,round=cos(p.turn or 0),sin(p.turn or 0)
    if act=='turn' and gait<.1 then phase,gait,swing=u*2%1,1.1*k,.35*k end
    local go=min(1,gait)
    local still=(1-go)*(1-fall)
    go=go*(1-fall)
    local T,step=TAU*p.time/4,TAU*phase

    -- Read the heads.
    local code=p.extra or 0
    local low,high=code%PLAIN,floor(code/PLAIN)
    local awake,asleep=0,0
    for i=1,n do
      local a,b=low%3,high%8
      low,high=(low-a)/3,(high-b)/8
      kinds[i],mores[i]=a,b
      if a==0 and b<7 then awake=awake+1 elseif a==2 then asleep=asleep+1 end
    end
    local chosen=p.which
    local which=turn(m,code,p.blows or 0,chosen)
    -- The head that bites keeps its turn until the next blow. When it is cut, no other head finishes the bite.
    local biter=bw+bh+bf>0 and turn(m,p.before or code,p.blows or 0,p.striker or chosen) or 0
    -- The small movements at rest need heads that are awake. Two of them that stand side by side quarrel.
    local first=0
    if act=='quarrel' and which>0 then
      if which<n and kinds[which+1]==0 and mores[which+1]==0 then first=which
      elseif which>1 and kinds[which-1]==0 and mores[which-1]==0 then first=which-1 end
    end
    if awake==0 and (act=='look' or act=='shake') then act,k=nil,0 end

    -- Body.
    -- It lies down when all heads sleep. The last head that drinks takes the body with it, and the first that wakes lifts it.
    local down=awake==0 and asleep>0 and fall==0 and 1 or 0
    local began=act=='wake' and (p.start or code) or 0
    if act=='sleep' then down=max(down,k)
    elseif act=='wake' and (down>0 or p.joined or lies(began,n)) then
      local v=ease(u*2.2-.5)
      down=down>0 and 1-k*v or k*(1-v)
    elseif act=='drink' and down>0 then down=1-k*(1-ease(u*4.5-3)) end
    local z=m.z+(m.flat-m.z)*down+.85*(sin(2*step)-1)*gait+.3*sin(T)*still
    local x,yaw,pitch,roll=m.shift+.4*sin(2*step+1)*go,.05*sin(step)*go,.025*sin(2*step)*go,.075*sin(step+.5)*go
    local rear,whip,dead=0,0,0
    x,pitch=x-3*bw+4*bh+2*bf,pitch-.07*bw+.07*bh
    if act=='heavy' then x,pitch=x+(-4*w+4*h+3*f)*k,pitch+(-.15*w+.1*h+.05*f)*k
    elseif act=='roar' then
      local e=ease(u*6)*ease(5-5*u)*k
      x,pitch,roll=x-3*e,pitch-.2*e,roll+.03*sin(u*64)*e
    elseif act=='breath' then x,pitch=x+(-4*w+3*h+2*f)*k,pitch+(-.11*w+.06*(h+f))*k
    elseif act=='sweep' then
      whip=k
      yaw=yaw+.42*swish(u-at)*k
      x=x+2*(h+f)*k
    elseif act=='flinch' then
      local e=sin(pi*min(1,u*1.25))*k
      x,pitch,roll=x-3.5*e,pitch-.1*e,roll+.08*e
    elseif act=='stomp' then
      rear=w*k
      x,z,pitch=x-4*rear+2*h*k,z+4*rear-1.8*h*k,pitch-.5*rear+.09*h*k
    elseif act=='shake' then
      local e=sin(pi*u)*k
      roll,yaw,z=roll+.2*sin(u*TAU*5)*e,yaw+.05*sin(u*TAU*5+1)*e,z-.8*e
    elseif act=='turn' then roll,yaw,z=roll+.09*sin(step)*k,yaw-.08*cos(step)*k,z+.5*sin(2*step)*k
    elseif act=='look' then z=z-.8*sin(pi*u)*k yaw=yaw+.05*sin(u*TAU)*k end
    if fall>0 then
      dead=ease((fall-.44)/.36)
      z,roll=z+(m.flat*.92-z)*dead,roll+.16*dead
      x=x+.7*sin(fall*44)*(1-dead)*min(1,fall*6)
    end
    joint(BODY,ROOT,x,0,z,yaw,pitch,roll)
    joint(CHEST,BODY,m.fore,0,1,.05*sin(step+.4)*go,0,0)
    joint(RUMP,BODY,-m.L*.62,0,-.4,-.08*sin(step)*go,0,0)

    -- Legs. The feet stay in their places when the body turns or leans.
    -- p.turn tells the part of a step that turns the body: 0 is a step ahead, and a quarter circle is a turn on the spot.
    local walk,trot,run=paws[0],paws[1],min(1,p.run)
    local cy,sy,sp,sr,foot=cos(yaw),sin(yaw),sin(pitch),sin(roll),m.foot
    for l=0,3 do
      local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
      local v=phase-(beats[0][l+1]+(beats[1][l+1]-beats[0][l+1])*run)
      local ax=(curve(walk.x,v)*(1-run)+curve(trot.x,v)*run)*m.reach*swing
      local az=max(0,curve(walk.z,v)*(1-run)+curve(trot.z,v)*run)*m.reach*gait
      local hx,hy=i*m.L*.62,d*m.W*.72
      local fx,fy=m.shift+hx+(i<0 and -1.4 or 1.6)-i*d*.9*still+i*2*dead,d*(m.W*.72+m.out+2*(down+dead))
      if round~=0 then ax,fy=ax*(on+round*fy/m.tread),fy-ax*round*fx/m.tread end
      if rear>0 and i>0 then fx,az=fx+3.5*rear,az+(9+d*2)*rear end
      hx,hy=x+hx*cy-hy*sy,hx*sy+hy*cy
      local hz=z+.3-hx*sp+hy*roll
      local kx,kz
      kx,kz,ax,az=bend(hx,hz,fx+ax,foot+az,m.reach*.617,m.reach*.532,i<0 and -1 or 1)
      spot(THIGH+l,ROOT,hx,hy,hz)
      spot(SHIN+l,ROOT,kx,(hy+fy)*.5+d*m.out*.6,max(kz,foot+.5))
      joint(FOOT+l,ROOT,ax,fy,az,d*.25,min(.5,(az-foot)*.2)*max(go,rear),0)
    end

    -- Tails. In a sweep the end of a tail follows later than its root, like a whip.
    local calm,links,far=(1-fall)*(1-whip),m.links,m.L*.62+3.6*m.big
    for t=1,m.tails do
      local v,node=m.tail[t],TAIL+(t-1)*links
      local ty,ph=v*m.W*.6,t*2.1
      local tx,th=x-far*cy-ty*sy,pi+yaw-v*m.spread+.35*round*go
      ty=ty*cy-far*sy
      for i=0,links-1 do
        th=th+((.13*sin(i*.7-T+ph)*still+.12*sin(i*.7-step+ph)*go+m.coil*sin(i*m.wave+.4+ph))*calm+(.05*fall+.14*down)*(1-whip)*(1-abs(v)))*8/links
        if whip>0 then th=th+2.5/links*swish(u-at-i*.1/links-abs(v)*.03)*whip end
        tx,ty=tx+cos(th)*m.step,ty+sin(th)*m.step
        local q=i*8/links
        spot(node+i,ROOT,tx,ty,max(m.tails>1 and .4+3.4*(1-i/(links-.7)) or 4.6*(1-i/8.6),z-1-q*1.7+q*q*.12+whip*q*.3)+m.tip*(t%2+.12)*q*q*(1+.3*sin(T+ph-q*.5)*still)*(1-fall)*(1-down))
      end
    end

    -- Necks. A strike ends at the place of the target, or at a normal distance when the rules name no target.
    local ground=sp*m.fore-z-1
    local tile=22.63/(s.size or m.size)
    local far=min(m.len*1.15,max(m.len*.45,(p.far and p.far*tile or m.len*.86+16)-m.fore-x-6))
    if at>.95 then at=.5 end
    for i=1,n do
      local d=0
      if kinds[i]==1 or mores[i]==7 then d=0
      elseif act=='sleep' then d=max(k,kinds[i]==2 and 1 or 0)
      elseif chosen and chosen~=i then d=kinds[i]==2 and 1 or 0
      elseif act=='drink' then d=kinds[i]==2 and 1 or ease(u*3.6)*ease((1-u)*6)*k
      elseif act=='wake' then
        -- The heads that lay at the start rise one after the other.
        local v=ease(u*1.9-(chosen and 0 or .75*(1-m.rank[i])))
        d=kinds[i]==2 and 1-k*v or (p.joined or floor(began%PLAIN/3^(i-1))%3==2) and k*(1-v) or 0
      elseif kinds[i]==2 then d=1 end
      downs[i]=d
    end
    -- The head that acts comes first, and the heads near its way give way. After it, the middle heads come before the outer ones.
    local count,lead=0,biter>0 and biter or which
    for q=0,n do
      local i=q==0 and lead or m.order[q]
      if q>0 and i==lead then i=0 end
      if i>0 then
      local b,kind,more=NECK+(i-1)*EACH,kinds[i],mores[i]
      if kind==0 and more==7 then for j=b,b+EACH-1 do Z[j]=0 end
      else
        local ph,side,al=m.ph[i],m.side[i],m.al[i]
        -- The height of the ground from the base of this neck, and the same at the place where its head lies.
        -- The body can lean, so this height changes from side to side.
        local base=ground-m.bz[i]
        local bed=base+sp*m.gx[i]-sr*m.gy[i]
        local mine=i==which
        -- Each head sways, bows and looks around in its own time.
        local a,c=T*m.n1[i]+ph,T*m.n2[i]+ph*1.7
        local s1=sin(a)*still+sin(step+ph)*go
        local s2=sin(c)*still+sin(step+ph*1.7)*go
        local s3=sin(a-.9)*still+sin(step+ph-.9)*go
        local F,S,H=m.F[i]+1.2*s2+3*run*go,m.S[i]+2.4*s1,m.H[i]+1.1*s2+1.2*sin(2*step-.8+.4*ph)*go-3*run*go
        local hy,hp,hr,open=m.yaw[i]+.3*s2*(1.5-.5*s2*s2)-.4*round*go,.18+.1*s1,.08*s1,.08
        local x1,y1,z1=.74*m.len,-1.5*s3,8-5*abs(m.f[i])
        local curl,arch,wide,bow=.71*m.len,8,2*s3,m.bow[i]
        local size,lie,back,glow,gulp=1,0,0,0,0
        -- draw pulls the head back before a strike. reach throws it at the point tF,tS at the height tH, and inward turns it there.
        local draw,reach,tF,tS,tH,inward,wave=0,0,0,0,8,0,0

        if kind==0 and more>0 then size=more/7 end
        -- The outer necks are low. One that is awake rises above its neighbour on the ground.
        local inner=m.f[i]>0 and i-1 or m.f[i]<0 and i+1 or 0
        if inner>0 and downs[inner]>0 then
          local v=downs[inner]*(1-downs[i])
          F,H=F-4*v,H+max(0,m.clear-H)*v
        end
        if bw+bh+bf>0 then
          -- The head comes from its own side and bites into the flank, so the target does not hide it.
          if i==biter then
            local d=m.f[i]>0 and 1 or m.f[i]<0 and -1 or side
            if kind==0 and more==0 then draw,reach,tF,tS,tH,inward=bw,bh+.55*bf,far-m.bx[i],d*m.flank-m.by[i],m.chest,.8*d end
          else
            -- The other heads duck, draw back and lean away, so the biting head stands alone above them.
            F,H=F-5*bw-8*bh-4*bf,H-(1.5+.24*H)*bw-bh
            S=S+(biter>0 and 6/(i-biter) or 0)*(bw+.4*bh)
            hy,open=hy+(-al*.9-hy)*.6*(bw+bh),open+.25*bw+.3*bh
          end
        end
        if act=='heavy' then
          -- The heads strike one after the other, from one side to the other side.
          local t,d,q=u-at-(i-(n+1)/2)*.45/n,0,0
          if t<-.08 then d=ease(u*1.5/at)
          elseif t<0 then q=(1+t/.08)^2 d=1-q
          elseif t<.06 then q=1
          else q=1-ease((t-.06)*3.4) end
          -- A bite can still be on its way when the wave starts, so the wave takes over with its weight.
          draw,reach,tF,tS=draw+d*k,reach+q*k,tF+((far+3)*m.wx[i]-m.bx[i]-tF)*k,tS+((far+3)*m.wy[i]-m.by[i]-tS)*k
          tH,inward,wave=tH+(8-tH)*k,inward*(1-k),k
        elseif act=='roar' then
          local e=ease(u*6-.6*m.rank[i])*ease(5-5*u)*k
          F,H,S=F-.2*F*e,H+(5+.5*max(0,m.top-H))*e,S+(1.3*sin(u*60+ph)+4*m.f[i])*e
          hy,hp,open,bow=hy+.1*sin(u*52+ph)*e,hp-.45*e,open+.95*e,bow*(1-.5*e)
        elseif act=='breath' then
          local e,v=w*k,ease((u-at)*20)*ease((.92-u)*12)*k
          -- The fan spreads and leans back, and light gathers in the mouths. Then all heads push forward.
          F,H,S=F-(4+.22*F)*e+3*v,H+(5+.12*max(0,m.top-H))*e-1*v,S+6*m.f[i]*e
          hy=hy+(-al*.85-hy)*(.7*e+v)+.25*sin((u-at)*17+i*.9)*v
          hp,open=hp-.5*e+.2*v,open+.5*e+.85*v
          glow=e
          if v>0 then glow=-v end
        elseif act=='sweep' then
          local q=swish(u-at)
          F,H,hy=F-3*k,H+(2-3*m.f[i]*q)*k,hy+.4*q*k
          S,open=S+4*q*k,open+.4*(w+h)*k
        elseif act=='flinch' then
          local e=sin(pi*min(1,u*1.25-.1*m.rank[i]))*k
          if e<0 then e=0 end
          F,H,S=F-6*e,H+3*e,S+4*side*e
          hp,hr,open=hp-.5*e,hr+.3*side*e,open+(mine and 1 or .4)*e
        elseif act=='drink' then
          if i==chosen or not chosen then
            -- The rules change the state to asleep after two thirds of the time, when the head is still in the barrel.
            -- The head leaves the barrel first, and then it sinks to the ground.
            local v=downs[i]
            if kind==2 then back,lie=1-k*(1-ease(u*4.5-3)),1-k*(1-ease(u*4.5-3.4)) end
            gulp=v*(1-back)
            -- The snout goes into the top of the barrel, which is .62 tiles high.
            local X,Y=m.px[i],m.py[i]
            if p.goal then X,Y=p.goal[1]*tile-m.shift-m.fore,p.goal[2]*tile end
            local top=base+sp*X-sr*Y+.62*tile
            X,Y=X-m.bx[i],Y-m.by[i]
            X,Y=X*m.ca[i]+Y*m.sa[i],Y*m.ca[i]-X*m.sa[i]
            local a,d=atan2(Y,X),m.nose[i]
            F,S,H=F+(X-.45*d*cos(a)-F)*v,S+(Y-.45*d*sin(a)-S)*v,H+(top+.72*d+.8*sin(u*40+ph)-H)*v
            arch,curl,x1=arch+3*v,curl+(4-curl)*v,x1+(10-x1)*v
            hy,hp,open=hy+(a-hy)*gulp,hp+(1.1-hp)*gulp,open+.25*gulp
          else
            hy=hy+((i<chosen and m.next[i] or m.last[i])-hy)*.35*k
            if kind==2 then lie=1 end
          end
        elseif act=='sleep' then lie=k
        elseif act=='wake' then
          lie=downs[i]
          if (p.joined or floor(began%PLAIN/3^(i-1))%3==2) and (not chosen or i==chosen) then
            -- A head shakes while it rises.
            local e=ease(u*1.9-(chosen and 0 or .75*(1-m.rank[i]))-.35)*ease((1-u)*6)*k
            open,hp,hr=open+.75*e,hp-.35*e,hr+.3*sin(u*42)*e
          end
        elseif act=='turn' then
          -- The heads lead a turn, and they swing with each step.
          S,H,hy=S+(3.5*sin(step-.6-.5*m.f[i])-3*round)*k,H+1.6*sin(2*step+ph)*k,hy+(.3*sin(step-1.1)-.5*round)*k
        elseif act=='grow' then
          if kind==0 and more>0 then
            local q=ease(u*1.15)*k
            size=size+(1-size)*q
            S,open=S+3*sin(u*24+ph)*(1-u)*q,open+.8*sin(pi*u)*k
            hp=hp-.4*sin(pi*u)*k
          end
        elseif act=='stomp' then
          F,H,hp=F+(-3*w+4*h)*k,H+(3*w-7*h)*k,hp+(.1*w+.3*h)*k
          open=open+(.5*w+.6*h)*k
        elseif act=='look' then
          local e=sin(pi*u)*k
          local q=sin(u*TAU*1.5+ph)
          hy,hp,H=hy+.75*q*(1.5-.5*q*q)*e,hp-.12*e,H+2*e*side
          if mine then local v=sin(pi*min(1,max(0,u*2-.6)))*k open,hp=open+.95*v,hp-.5*v end
        elseif first>0 then
          -- Two heads snap at each other, and the other heads look at them.
          local e=ease(u*7)*ease((1-u)*6)*k
          if i==first or i==first+1 then
            local d=i==first and 1 or -1
            local v=sin(u*TAU*3+(d>0 and 0 or 1.9))
            local q=d>0 and m.next[i] or m.last[i]
            -- One of them pushes forward while the other one draws back.
            F,S,H=F+cos(q)*(2.6*v-1.4)*e,S+sin(q)*(2.6*v-1.4)*e,H+(.8-1.4*v)*e
            hy,open,hr=hy+(q-hy)*.85*e,open+(.45+.45*v)*e,hr+.15*d*e
          else
            local q=i<first and m.next[i] or m.last[i]
            hy=hy+(q-hy)*.45*e
          end
        elseif act=='shake' then
          local e=sin(pi*u)*k
          -- The shake runs from the body along the neck to the head.
          S,hr,hp=S+5.5*sin(u*TAU*5-1.4)*e,hr+.85*sin(u*TAU*5-2.4)*e,hp-.15*e
          wide,F,open=wide-7*sin(u*TAU*5-.6)*e,F-2*e,open+.35*e
        end
        if kind==1 then
          -- A stump holds half of the neck. It stands up while it swells.
          local q=more>0 and more<7 and more/6 or 0
          F,S,H=F*.55+1,S*.4,H*(.42+.12*q)+1
          curl,arch,wide,x1,z1,bow=5,-1,wide*.4,9,6,bow*.3
          -- A dead stump hangs down.
          local v=ease((fall-.3)/.4)
          F,H,hr,lie=F+2*v,H+(base*.75-H)*v,0,0
          z1,arch=z1-3*v,arch+4*v
        elseif size<1 then
          F,S,H=F*(.4+.6*size),S*size,H*(.4+.6*size)
          x1,z1,curl,arch,wide,bow=x1*(.4+.6*size),z1*(.5+.5*size),curl*(.3+.7*size),arch*size,wide*size,bow*size
        elseif draw+reach>0 then
          tH=tH+base+sp*(tF+m.bx[i])-sr*(tS+m.by[i])
          tF,tS=tF*m.ca[i]+tS*m.sa[i],tS*m.ca[i]-tF*m.sa[i]
          -- A head that bites draws back and rises above all others. In the wave all heads rise to one height and lean over,
          -- so that the player sees them.
          F=F+(m.F[i]*.45-3+8*wave-F)*draw+(tF-F)*reach
          S=S+(tS-S)*reach
          H=H+max(6-3*wave,m.top*(1.34-.16*wave)-H)*draw+(tH-H)*reach
          hy,hp=hy+(-al-inward*reach-hy)*min(1,draw+reach),hp-.5*draw+.25*reach
          open=.08+.95*draw+3*reach*(1-reach)+.12*reach
          curl,x1,wide,bow=curl+6*draw+(8-curl)*reach,x1+5*draw+(13-x1)*reach,wide*(1-min(1,reach)),bow*(1+.5*draw)*(1-.8*min(1,reach))
        end
        -- A head that sleeps does not take part in the other movements.
        if kind==2 then if act=='drink' or act=='wake' then hr=hr*(1-lie) else lie,hr,open=1,0,.08 end end
        if fall>0 and kind~=1 then
          -- The necks fall one after the other. A neck gains speed as it falls, and its head bounces once.
          local q=(fall-m.rank[i]*.5)/.3
          local v=q<=0 and 0 or q<.72 and (q/.72)^2.4 or q<1 and 1-.07*sin((q-.72)/.28*pi) or 1
          local pain=min(1,fall*8)*(1-v)*(1-lie)
          S,H=S+3*sin(fall*36+ph)*pain,H+3*pain
          hp,hr,open=hp-.5*pain,hr+side*.8*v,open+.7*pain+.25*v
          lie=max(lie,v)
        end
        if back<lie then back=lie end
        if back>0 then
          F,S,H=F+(m.gF[i]-F)*back,S+(m.gS[i]-S)*back,H+(bed+2.2+.25*sin(T+ph)*(1-fall)-H)*lie
          hy,hp=hy*(1-.4*lie),hp*(1-lie)
          x1,z1,arch,curl=x1+(11-x1)*lie,z1+(1-z1)*lie,arch+(.4-arch)*lie,curl+(12-curl)*lie
        end
        local ca,sa=m.ca[i],m.sa[i]
        if kind~=1 then
          -- Heads do not go through each other. The later one moves aside.
          local room=m.room*size
          local hx,hz=.4*room*cos(hy),m.bz[i]+H
          local hh=.4*room*sin(hy)
          local cx,cy=m.bx[i]+(F+hx)*ca-(S+hh)*sa,m.by[i]+(F+hx)*sa+(S+hh)*ca
          local dx,dy,dz=0,0,0
          for q=0,count-3,3 do
            local ex,ey,ez=cx+dx-placed[q],cy+dy-placed[q+1],hz+dz-placed[q+2]
            local d=ex*ex+ey*ey+ez*ez
            if d<room*room then d=room/(sqrt(d)+.01)-1 dx,dy,dz=dx+ex*d,dy+ey*d,dz+ez*d*(1-lie) end
          end
          F,S,H=F+dx*ca+dy*sa,S+dy*ca-dx*sa,max(H+dz,min(H,bed+2))
          placed[count],placed[count+1],placed[count+2]=cx+dx,cy+dy,m.bz[i]+H
          count=count+3
        end
        joint(b,CHEST,m.bx[i],m.by[i],m.bz[i],al,0,0)
        -- The neck ends in the direction of the head. It bends less when the head looks to the side.
        local q=max(-1.1,min(1.1,hy))
        local ch,sh=cos(q),sin(q)
        curl=curl*(1-.4*abs(sh))
        tube(b,x1,y1,z1,F-ch*curl,S-sh*curl-wide,H+arch,F,S,H,bow)
        Z[b+SCAR],Z[b+GLOW]=0,0
        if kind==1 then
          Z[b+HEAD],Z[b+JAW],Z[b+EYE]=0,0,0
          spot(b+HEAD,b+5,0,0,0) spot(b+JAW,b+5,0,0,0) spot(b+SCAR,b+5,1.5,0,0)
          spot(b+MOUTH,b+5,1.2-m.mf[i],0,-m.mh[i]) stretch(b+MOUTH,m.mx[i],m.my[i],m.mz[i])
          Z[b+4]=1.15
          if more==7 then Z[b+5],Z[b+SCAR]=1.35,1
          else
            -- The wound swells to a bud, and light breaks out of its tip.
            local q=more/6
            Z[b+4],Z[b+5],Z[b+MOUTH]=1.15+.2*q,1.35+.35*q,1+.6*q+.05*q*sin(3*T+ph)
            spot(b+GLOW,b+5,1.7+1.6*q,0,0)
            Z[b+GLOW]=(.5+.32*q+(.05+.08*q)*sin(3*T+ph))*(1-fall)
          end
        else
          joint(b+HEAD,b,F,S,H,hy,hp-open*.3,hr)
          joint(b+JAW,b+HEAD,.4,0,-.7,0,open,0)
          spot(b+MOUTH,b+JAW,0,0,0)
          if size<1 then
            -- A young head. The nodes scale the places of its shapes, and Z scales their size.
            local q=.3+.7*size
            stretch(b+HEAD,q,q,q) stretch(b+JAW,q,q,q) stretch(b+MOUTH,q,q,q)
            q=sqrt(q)
            for j=0,MOUTH do Z[b+j]=q end
            spot(b+GLOW,b+HEAD,0,0,0)
            Z[b+GLOW]=max(0,1.15-1.6*size)
          elseif gulp>0 then
            -- A gulp runs along the neck from the head to the body.
            for j=1,5 do Z[b+j]=1+.4*gulp*max(0,sin(u*36+j)) end
          elseif glow>0 then
            spot(b+GLOW,b+HEAD,4.8,0,-1.9)
            Z[b+GLOW]=.8*glow
          elseif glow<0 then
            -- The breath leaves the mouth in drops.
            local v=(u*13+i*.37)%1
            spot(b+GLOW,b+HEAD,5+v*m.spit,0,-.8-v*v*5)
            Z[b+GLOW]=-glow*(.95-.6*v)
          end
          spot(b+EYE,b+HEAD,0,0,0)
          if lie>.5 then Z[b+EYE]=0 end
        end
      end
      end
    end
  end
  M.necks={build=build,move=move,acts={'bite','heavy','roar','breath','sweep','flinch','drink','sleep','turn','wake','grow','stomp','look','quarrel','shake'},
    idle={{'look',2.8},{'quarrel',1.7},{'look',2.8},{'shake',1.1}},held=1.1,joins={wake='sleep'}}
end

function P.cast(add,C)
  add('hydra','necks',{heads=9,gold=5,k=1.55,skull=1.1,c=0x35683f,c2=0x234c36,face=0x478a4e,belly2=0xb09a48,burn=true,
    skin='hydra',eyes={4.2,1.72,1.5,.5},snout=8.6,room=7},160,130)
  add('hydra_young','necks',{heads=3,k=.8,skull=1.28,c=0x4a8a4a,c2=0x3a7646,face=0x62a854,belly=0xdccf7a,belly2=0xc4b05c,horn=0xd09a58,plates=1,claws=2,links=5,tailStep=5.6,spikes=false,thorns=1,scutes=2,fan=.8,neck=20,
    skin='young',eyes={4.2,1.72,1.5,.62},snout=8.6,room=6},72,64)
  add('eight_heads','necks',{heads=8,head='dragon',tails=8,links=5,tailStep=6.6,k=1.9,skull=1.2,neck=36,rise=.85,long=17,wide=13,high=10.4,stand=12.6,shift=-2,leg=1.6,r=3.3,claws=2,plates=2,thorns=0,
    c=0x5e5038,c2=0x4c5c34,face=0x6a7a42,ring=0x55683a,nose=0x4c5c34,belly=0xb0a888,belly2=0x958c6c,horn=0xe0d4b8,mane=0x46602c,moss=0x52703a,eye=0xff3a2a,mouth=0xb0302e,glow=0xb48aff,
    skin='eight',eyes={4.9,1.72,1.5,.5},snout=10.2,room=7.4},220,170)
end
function P.motion(T) T.clocks.necks=1 end

-- Rules ------------------------------------------------------------------------
-- G.necks reads and writes the state of the heads, and it plays the movements between two states.
-- A creature that uses it calls G.necks.update in its own update. The heads have the numbers 1 to the number of heads,
-- from the right side of the creature to its left side.
-- cut, burn, grow, drink and wake return true when they start, and false when the head is not in the right state.
-- grow, drink and wake also return false while one of these three plays, so a rule can ask again in the next frame.
-- A creature that sleeps because of m.hold does not grow heads and does not drink.
function P.game(G,kit)
  local N={swell=5,limit=9,reach=1}          -- The seconds from a cut to two new heads, the most necks, and the way of a head to a barrel in tiles.
  G.necks=N
  local Cast
  local function options(m) Cast=Cast or require 'cast' return Cast[m.def.look].o end
  -- The rules keep their own values in the table m.necks, so that these names never meet a field of the engine:
  --   due    the change that waits for its moment       wounds  the seconds since the cut of each stump
  --   known  the state that the rules read last         small   true while a head is small
  local function own(m)
    local q=m.necks
    if not q then q={wounds={}} m.necks=q end
    return q
  end
  -- The digits of one head in the lower part and in the upper part of the number.
  local function digits(m,i) local e=m.extra or 0 return floor(e%PLAIN/3^(i-1))%3,floor(e/PLAIN/8^(i-1))%8 end
  local codes={awake={0,0},small={0,1},none={0,7},stump={1,0},burnt={1,7},asleep={2,0}}
  -- Return awake, small, none, stump, burnt or asleep, and the level of a small head or of a stump that swells.
  function N.state(m,i)
    local a,b=digits(m,i)
    return a==2 and 'asleep' or a==1 and (b==7 and 'burnt' or 'stump') or b==7 and 'none' or b>0 and 'small' or 'awake',b
  end
  function N.set(m,i,state,level)
    local a,b=digits(m,i)
    local q=codes[state]
    m.extra=(m.extra or 0)+(q[1]-a)*3^(i-1)+((level or q[2])-b)*8^(i-1)*PLAIN
  end
  -- Count the heads in one state, or all necks.
  function N.count(m,state)
    local k=0
    for i=1,options(m).heads do local s=N.state(m,i) if s==state or not state and s~='none' then k=k+1 end end
    return k
  end
  -- Begin with fewer necks than the body has places for. They stand at equal distances, and the gold head is one of them.
  function N.start(m,k)
    local n,gold=options(m).heads,options(m).gold
    m.necks,m.which,m.goal=nil,nil,nil
    k=max(1,min(n,k))
    for i=1,n do N.set(m,i,'none') end
    local near
    for j=1,k do
      local i=k>1 and floor(1.5+(j-1)*(n-1)/(k-1)) or floor((n+1)/2)
      N.set(m,i,'awake')
      if gold and (not near or abs(i-gold)<abs(near-gold)) then near=i end
    end
    if gold and near~=gold then N.set(m,near,'none') N.set(m,gold,'awake') end
  end
  -- The size of the figure on the screen, which is larger for a champion.
  local function size(m,o) return m.look.size or o.k or 1 end
  local function world(m,o,q,x,y)
    local k=size(m,o)/22.63
    x,y=(q.shift+q.fore+x)*k,y*k
    return m.x+x*m.fx+y*m.fy,m.y+x*m.fy-y*m.fx
  end
  -- The place in the world where a head drinks. A barrel for this head stands there, and the head sleeps in front of it.
  function N.place(m,i)
    local o=options(m)
    local q=fan(o)
    return world(m,o,q,q.px[i],q.py[i])
  end
  -- The place in the world of a head that lies on the ground.
  function N.bed(m,i)
    local o=options(m)
    local q=fan(o)
    return world(m,o,q,q.gx[i],q.gy[i])
  end
  -- The middle of a neck, for blood and light. The third number is its height in pixels.
  function N.middle(m,i)
    local o=options(m)
    local q=fan(o)
    local x,y=world(m,o,q,q.X[i]*.6,q.Y[i]*.6)
    return x,y,(m.z or 0)+((o.stand or 10)+q.H[i]*.55)*size(m,o)
  end
  function N.gold(m) return options(m).gold end
  -- The head in one state whose N.place is nearest to a point, such as the hero or a barrel, and the distance in tiles.
  -- skip is a head to leave out, such as the gold one.
  function N.near(m,x,y,state,skip)
    local best,far
    for i=1,options(m).heads do
      local s=N.state(m,i)
      if i~=skip and (s==state or not state and s~='none') then
        local a,b=N.place(m,i)
        local d=(a-x)^2+(b-y)^2
        if not far or d<far then best,far=i,d end
      end
    end
    return best,far and sqrt(far)
  end
  -- One movement at a time changes the state of heads. The change comes after the seconds at, and only while the movement plays.
  -- Without i, the change is for all heads in the state from. A bite that has not landed stops.
  local function begin(m,id,time,at,i,from,to)
    own(m).due={id=id,at=at,head=i,from=from,to=to}
    m.which,m.wind,m.goal=i,nil,nil
    G.act(m,id,time)
    return true
  end
  local function finish(m) own(m).due,m.which,m.goal=nil,nil,nil end
  -- Another rule stops the movement q. A head that grows keeps its size, and a head that is more than half up stays awake.
  local function leave(m,q)
    local o,u=options(m),q.u or 0
    local rank=fan(o).rank
    for i=1,o.heads do
      local s,level=N.state(m,i)
      if q.id=='grow' and s=='small' then N.set(m,i,s,min(6,floor(level+(7-level)*ease(u*1.15)+.5)))
      elseif q.id=='wake' and s=='asleep' and (not q.head or q.head==i) and u*1.9-(q.head and 0 or .75*(1-rank[i]))>.5 then N.set(m,i,'awake') end
    end
    finish(m)
  end
  local function busy(m) return own(m).due or m.hold=='sleep' end
  local function change(m,q)
    q.done=true
    for i=1,options(m).heads do if (not q.head or q.head==i) and N.state(m,i)==q.from then N.set(m,i,q.to) end end
  end
  -- Cut one head off. The stump swells, and two heads grow after N.swell seconds. Fire on the stump stops it.
  -- Nobody can cut the gold head.
  function N.cut(m,i)
    local s,q=N.state(m,i),own(m)
    if i==options(m).gold or not (s=='awake' or s=='small' or s=='asleep') then return false end
    N.set(m,i,'stump')
    q.wounds[i]=0
    local x,y,z=N.middle(m,i)
    G.burst(x,y,z,26,190,40,46,2.4)
    -- The creature wakes up or starts, unless other heads still drink, wake or grow.
    if q.due and q.due.head==i then finish(m) end
    if m.hold=='sleep' then N.wake(m) elseif not q.due then m.wind=nil G.act(m,'flinch',.5) end
    return true
  end
  function N.burn(m,i)
    if N.state(m,i)~='stump' then return false end
    N.set(m,i,'burnt')
    own(m).wounds[i]=nil
    local x,y,z=N.middle(m,i)
    G.burst(x,y,z,18,255,150,60,1.6)
    return true
  end
  -- The head grows again, and a second one grows at the nearest free place.
  function N.grow(m,i)
    if busy(m) or N.state(m,i)~='stump' then return false end
    local n,free=options(m).heads
    if N.count(m)<min(n,N.limit) then
      for j=1,n do if N.state(m,j)=='none' and (not free or abs(j-i)<abs(free-i)) then free=j end end
    end
    own(m).wounds[i]=nil
    N.set(m,i,'small')
    if free then N.set(m,free,'small') end
    return begin(m,'grow',1.4,1.2,nil,'small','awake')
  end
  -- A head drinks for some seconds and falls asleep. Without i, all heads drink.
  -- x,y is the barrel in the world, at most N.reach tiles from N.place. Without it, the head drinks at N.place.
  -- The change comes after two thirds of the time, when the head is still in the barrel.
  function N.drink(m,i,time,x,y)
    time=time or 3
    if busy(m) or i and N.state(m,i)~='awake' or N.count(m,'awake')==0 then return false end
    local goal
    if i and x then
      local a,b=N.place(m,i)
      if (a-x)^2+(b-y)^2>N.reach^2 then return false end
      x,y=x-m.x,y-m.y
      goal={x*m.fx+y*m.fy,x*m.fy-y*m.fx}
    end
    begin(m,'drink',time,time*.68,i,'awake','asleep')
    m.goal=goal
    return true
  end
  -- A head wakes and rises. Without i, all heads wake. A creature that sleeps because of m.hold wakes with all heads.
  function N.wake(m,i,time)
    time=time or 2.4
    if own(m).due or i and N.state(m,i)~='asleep' or not i and m.hold~='sleep' and N.count(m,'asleep')==0 then return false end
    if m.hold=='sleep' then m.hold,i=nil,nil end
    return begin(m,'wake',time,max(time-.2,time*.92),i,'asleep','awake')
  end
  function N.update(m,dt)
    local o,left=own(m),m.pose or 0
    local q,wounds=o.due,o.wounds
    if q then
      if m.poseId~=q.id then leave(m,q)
      else
        -- A stun can hide the end of a movement. Then a head that drinks stays awake, a head that wakes rises again, and small heads grow later.
        local hidden=not q.done and G.time-(q.seen or G.time)>.25
        if left>0 then
          q.u,q.seen=1-left/m.poseT,G.time
          if not q.done and m.poseT-left>=q.at then change(m,q) end
        elseif q.done or hidden then finish(m) else leave(m,q) end
        if hidden and left<=0 and q.id=='wake' then N.wake(m,q.head,m.poseT) end
      end
    end
    if m.extra~=o.known then
      -- The state can come from a rule or from a save. A wound that has no time yet starts at its level.
      o.known,o.small=m.extra,false
      for i=1,options(m).heads do
        local s,level=N.state(m,i)
        wounds[i]=s=='stump' and (wounds[i] or level/7*N.swell) or nil
        o.small=o.small or s=='small'
      end
    end
    -- A creature first ends a bite or a movement that it began. Then its small heads grow on.
    local calm=not busy(m)
    local free=calm and left<=0 and not m.wind
    if o.small and free then free=not begin(m,'grow',1.4,1.2,nil,'small','awake') end
    for i=1,9 do
      local t=wounds[i]
      if t then
        t=t+dt
        wounds[i]=t
        local _,old=N.state(m,i)
        local level=min(6,floor(t/N.swell*6.99))
        if level~=old then N.set(m,i,'stump',level) end
        -- One pair of heads grows at a time.
        if t>=N.swell and (free or calm and t>=N.swell+2) then N.grow(m,i) break end
      end
    end
  end
end
return P
