-- Large ships: how they look and what the hero does on board. ship.lua holds the rules, and fleet.lua draws the ships.
local P={}
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt

-- Looks --------------------------------------------------------------------------
-- c and c2 are the planks, wale the dark planks, band the painted board, trim the gilded lines and keel the hull below the water.
-- sail, sail2 and sail3 colour the cloth, and ink the sign on it. flag is the field of the flag, flagink its sign and fringe its edge. Without flag, the flag has the colour of the stripes.
P.styles={
  cutter={c=0x6a4a34,c2=0x76553c,wale=0x2c2020,keel=0x2e2626,band=0x4c3a34,lid=0x8a3a2a,trim=0x9a6c34,deck=0xa07c54,seam=0x66492f,rail=0x5e4030,glass=0xffc860,metal=0x3a3640,
    sail=0xb8a684,sail2=0x8e3a2c,sail3=0xa8977a,ink=0x2a2026,ink2=0x8e1c22,flag=0x241e28,flagink=0xe8dcc0,mark='skull',head='skull',masts=1,set={2},lone=113,guns=2,size=.72},
  brig={c=0x57382c,c2=0x634234,wale=0x281c1c,keel=0x2a2024,band=0x4a2630,lid=0x7d2230,trim=0xa8783a,deck=0x9a7650,seam=0x5f4632,rail=0x6a4834,glass=0xffc860,metal=0x3a3640,
    sail=0x5c2430,sail2=0x38202c,sail3=0x662a36,ink=0xe8dcc0,ink2=0xd08a34,flag=0x241e28,mark='skull',head='skull',masts=2,guns=3,size=.86},
  pirate={c=0x4a3228,c2=0x553a2c,wale=0x241a1c,keel=0x2a2024,band=0x7d1f22,lid=0x9c2a2a,trim=0xb07a34,deck=0x9a7650,seam=0x5f4632,rail=0x5e4030,glass=0xffc860,metal=0x3a3640,
    sail=0x2b2630,sail2=0x8e1c22,sail3=0x322c38,ink=0xe8dcc0,ink2=0xd08a34,flag=0x241e28,mark='skull',head='skull',masts=3},
  trader={c=0xa87444,c2=0xb78150,wale=0x5f3d28,keel=0x6a3a2c,band=0x2c6e78,lid=0x2c6e78,trim=0xe8c46a,deck=0xbf9764,seam=0x86643e,rail=0x8a5c38,glass=0xffd884,metal=0x4a4650,
    sail=0xefe3c4,sail2=0xe0cfa4,sail3=0xe8dab8,ink=0xb8702a,flag=0x2c6e78,flagink=0xf0e4c4,mark='wheat',head='swan',masts=2},
  royal={c=0x7c4c30,c2=0x8a5636,wale=0x33241f,keel=0x3a2a2a,band=0x27468c,lid=0x27468c,trim=0xf0b93a,deck=0xc6a06c,seam=0x8a683f,rail=0xe8dcc0,glass=0xffe09a,metal=0x55525e,
    sail=0xf0ead8,sail2=0x2f55a4,sail3=0xe6deca,ink=0xe0a92e,fringe=0xf0b93a,mark='crown',head='lion',masts=3},
  ghost={c=0x4d5b57,c2=0x57665f,wale=0x2b3536,keel=0x2c3a38,band=0x35534e,lid=0x35534e,trim=0x7f9a86,deck=0x6e7a6c,seam=0x3f4a46,rail=0x5c6c62,glass=0x8dffc0,metal=0x39433f,
    sail=0x93ab9c,sail2=0x7d9487,sail3=0x8aa294,ink=0x33423c,ink2=0x33423c,mark='skull',head='maid',masts=3,torn=true,box=0x66746a,frame=0x46544e,sack=0x7a8878},
  own={c=0x8a5a36,c2=0x996640,wale=0x3e2a20,keel=0x4a2c26,band=0x2f7a4a,lid=0x2f7a4a,trim=0xe6b04a,deck=0xb48c5a,seam=0x7c5c38,rail=0x6e4830,glass=0xffd884,metal=0x46424c,
    sail=0xe9dcbc,sail2=0x2f7a4a,sail3=0xe2d3b0,ink=0x2f7a4a,flag=0x2f7a4a,flagink=0xf0e4c4,mark='knot',head='stag',masts=3},
}
-- The colours that the hero can choose for the sail: name, cloth, stripes and sign.
P.sails={{'Cream and green',0xe9dcbc,0x2f7a4a,0x2f7a4a},{'White and red',0xf0ead8,0xb8322e,0xb8322e},{'Forest green',0x3f7a44,0x2f5f38,0xf0dc98},{'Deep blue',0x2f55a4,0x26407e,0xf0c860},
  {'Crimson',0xa82a30,0x7c1c26,0xf4e2b0},{'Violet',0x7446a4,0x583480,0xf0dc98},{'Gold',0xe0a93a,0xb87c28,0x5c2f1c},{'Night black',0x2b2832,0x3c3846,0xd8dce8}}

-- Body plans ---------------------------------------------------------------------
-- One unit is one pixel. A tile is 22.6 units long on the ground, and UP units of height give one pixel on the screen.
local T,UP=16*sqrt(2),1/cos(pi/6)
local function smooth(x) x=max(0,min(1,x)) return x*x*(3-2*x) end
local function shade(c,k) return floor(floor(c/65536)*k)*65536+floor(floor(c/256)%256*k)*256+floor(c%256*k) end
-- Parts of the hull that show from some directions only, and the seven places that can break.
local STERN,FRONT,HOLE,RIG,SCAR=7,8,10,20,21
local YARD,GRID,TOP,BACK,MARK,ROLL,TIE,JIB=1,10,40,60,130,131,133,140   -- BACK is the way from a point of the cloth to its twin on the rear side.
P.heads,P.marks={},{}
function P.models(M,kit)
  local S=require 'ship'
  local Rig,ROOT=kit.Rig,kit.ROOT
  local limb,ball,egg,tri,quad,box,dot=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.box,Rig.dot
  local joint,spot,Z,N=Rig.joint,Rig.spot,Rig.Z,Rig.N
  local U,beam=S.ribU,S.beam
  local DECK,CASTLE,FORE=S.DECK*UP,S.CASTLE*UP,S.FORE*UP
  local HIGH=DECK+CASTLE
  -- The side is narrow at the keel and widest a little above the water.
  local zs,fs={-14,-8,-2,4,10,17,29,38,48},{.62,.72,.82,.92,1,1.01,.975,.94,.91}
  local function wide(z)
    if z<=zs[1] then return fs[1] end
    for i=2,#zs do if z<=zs[i] then return fs[i-1]+(fs[i]-fs[i-1])*(z-zs[i-1])/(zs[i]-zs[i-1]) end end
    return fs[#fs]
  end
  -- The planks rise toward the bow. The stem leans forward and the stern leans back.
  local function lift(u) return FORE*smooth((u-1.9)/1.1)+4.5*max(0,(u-2.6)/1.9)^1.7 end
  local function side(u,d,z,k,out)
    local h=z+(k or 0)*lift(u)
    local x=u*T
    if u>2.4 then x=x+(h-29)*.42*((u-2.4)/2.1)^1.5 end
    if u<-3.2 then x=x-(z-20)*.14*((-3.2-u)/1.3) end
    return x,d*(beam(u)*T*wide(z)+(out or 0)),h
  end
  P.side=side
  -- The hull. Nodes 1 to 6 hold the sides below the deck: stern, middle and bow, with the port side first.
  M.hull={build=function(s,o)
    s.m.size=o.size or 1
    -- A row of planks at one height. The low rows of the bow have fewer pieces.
    local function chain(node,d,i0,i1,z,k,r,c,out,glow,coarse)
      s.node=node
      local i=i0
      while i<=i1 do
        local j=coarse and i==i0+1 and i+2 or i+1
        local a,b,e=side(U[i],d,z,k,out) local x,y,w=side(U[j],d,z,k,out)
        limb(s,a,b,e,x,y,w,r,r,c,glow)
        i=j
      end
    end
    for j=0,1 do
      local d=1-2*j
      for sec=0,2 do
        local i0,i1=sec==0 and 1 or sec==1 and 2 or 5,sec==0 and 1 or sec==1 and 4 or 8
        local n=1+sec*2+j
        chain(n,d,i0,i1,-6.2,0,4.7,o.keel,-1,nil,sec==2)
        chain(n,d,i0,i1,1.8,.1,3.2,o.c2,0,nil,sec==2)
        chain(n,d,i0,i1,6.4,.25,3.2,o.c,0,nil,sec==2)
        chain(n,d,i0,i1,10.8,.4,3.1,o.wale,.8)
        -- The two upper rows of the middle also show when the ship points at the viewer.
        n=sec==1 and RIG+j or n
        chain(n,d,i0,i1,15.4,.6,3.3,o.c2)
        chain(n,d,i0,i1,19.8,.8,1.4,o.trim,2)
      end
      -- The bulwark above the deck and the side of the high deck show from both sides.
      chain(ROOT,d,1,8,23.6,.95,3,o.band)
      chain(ROOT,d,2,8,28.2,1,1.7,o.rail,.6)
      chain(ROOT,d,1,1,28,1,1.3,o.trim,1.6)
      chain(ROOT,d,1,1,32.4,1,3.2,o.c2,.2)
      chain(ROOT,d,1,1,36.8,1,1.3,o.trim,1.6)
      chain(ROOT,d,1,1,41,1,3,o.band)
      chain(ROOT,d,1,1,45.4,1,1.8,o.rail,.5)
      -- A carved board leads from the high rail down to the main deck.
      s.node=ROOT
      local x,y,z=side(-2.2,d,45.4,1,.5) local a,b,c=side(-1.75,d,29,1,.6)
      limb(s,x,y,z,x+3,y,z-9,1.8,2.2,o.trim) limb(s,x+3,y,z-9,a,b,c,2.2,1.6,o.trim)
      -- Ports with raised lids and the mouths of the cannons.
      for k,u in ipairs(S.ports) do
        s.node=u>1.7 and 5+j or RIG+j
        local a,b,z=side(u,d,15.6,.6,3.4)
        local function q(dx,dz,out) return {a+dx,b+d*(out or 0),z+dz} end
        quad(s,q(-4,-3.2),q(4,-3.2),q(4,3.4),q(-4,3.4),0x16121c,1)
        quad(s,q(-4.4,4),q(4.4,4),q(4.4,7.4,5.5),q(-4.4,7.4,5.5),o.lid,1.2)
        local guns=o.guns or o.masts>2 and 4 or 2
        if guns>3 or k==2 or k==3 or guns==3 and k==1 then
          limb(s,a,b-d*2,z-.4,a,b+d*7.2,z-.2,1.8,2.4,o.metal)
          -- Long cannons have a ring of brass at the mouth.
          if o.brass then limb(s,a,b+d*6,z-.2,a,b+d*8.2,z-.1,2.9,2.9,o.brass) end
        end
      end
      -- Ribs strengthen the side.
      for _,u in ipairs{-2.2,-.85,.35,1.45,2.6} do
        s.node=u>1.7 and 5+j or 3+j
        local a,b,z=side(u,d,-3,.1,2.2) local x,y,w=side(u,d,26,1,2.8)
        limb(s,a,b,z,x,y,w,o.plates and 2 or 1.3,o.plates and 2 or 1.3,o.plates or o.wale)
      end
      -- Plates of iron lie over the widest planks of a strong hull.
      if o.plates then
        chain(1+j,d,1,1,6.4,.25,3.5,o.plates,.5) chain(3+j,d,2,4,6.4,.25,3.5,o.plates,.5) chain(5+j,d,5,7,6.4,.25,3.5,o.plates,.5)
      end
      if o.torn then
        -- Weed hangs from the planks of a ship that was under the sea.
        for k,u in ipairs{-1.9,-.5,.6,2.3} do
          s.node=u>1.7 and 5+j or 3+j
          local a,b,z=side(u,d,11,.4,3.6) limb(s,a,b,z,a+1,b,z-6-k*7%5,1.1,.4,0x3f6b46)
        end
      else
        -- An anchor hangs at the bow.
        s.node=5+j
        local a,b,z=side(3.05,d,15,.8,3.6)
        limb(s,a,b,z+5,a,b+d,z-4,.7,.7,o.metal) limb(s,a-3.4,b+d,z-2.6,a,b+d,z-5,.5,.9,o.metal) limb(s,a+3.4,b+d,z-2.6,a,b+d,z-5,.5,.9,o.metal)
      end
    end
    -- The deck reaches the inner side of the bulwark.
    s.node=ROOT
    for i=2,8 do
      local z=U[i]>=2.7 and DECK+FORE or DECK
      local a,b=U[i],U[i+1]
      local p,q=beam(a)*T,beam(b)*T
      quad(s,{a*T,p,z},{b*T,q,z},{b*T,-q,z},{a*T,-p,z},o.deck)
    end
    quad(s,{2.75*T,1.5*T,DECK+FORE},{2.75*T,-1.5*T,DECK+FORE},{2.75*T,-1.5*T,DECK},{2.75*T,1.5*T,DECK},o.c2)
    limb(s,2.75*T,1.5*T,DECK+FORE,2.75*T,-1.5*T,DECK+FORE,1,1,o.trim)
    for i=-2,2 do limb(s,-2.2*T,i*.66*T,DECK,2.75*T,i*(abs(i)==2 and .62 or .66)*T,DECK,.5,.5,o.seam) end
    for d=-1,1,2 do limb(s,2.75*T,d*.6*T,DECK+FORE,3.55*T,d*.5*T,DECK+FORE,.5,.5,o.seam) end
    -- A hatch with a grating.
    quad(s,{-.75*T,.5*T,DECK+1},{-.05*T,.5*T,DECK+1},{-.05*T,-.5*T,DECK+1},{-.75*T,-.5*T,DECK+1},0x1c1618,1)
    for k=0,2 do local y=(-.5+k/2)*T limb(s,-.78*T,y,DECK+1.8,-.02*T,y,DECK+1.8,1,1,o.rail) end
    for k=0,2 do local x=(-.76+.36*k)*T limb(s,x,-.52*T,DECK+1.9,x,.52*T,DECK+1.9,1,1,o.rail) end
    -- The high deck.
    local x,y=side(-4.5,1,HIGH) local a,b=side(-2.2,1,HIGH)
    quad(s,{x,y,HIGH},{a,b,HIGH},{a,-b,HIGH},{x,-y,HIGH},o.deck)
    for i=-2,2 do limb(s,x+1,i*.5*T,HIGH,-2.2*T,i*.62*T,HIGH,.5,.5,o.seam) end
    -- The front wall of the cabin with a door and two windows.
    s.node=FRONT
    local w,x=1.74*T,-2.2*T
    quad(s,{x,w,DECK},{x,-w,DECK},{x,-w,HIGH},{x,w,HIGH},o.c)
    limb(s,x+1,w,HIGH-.4,x+1,-w,HIGH-.4,1.3,1.3,o.trim)
    quad(s,{x+.8,6,DECK},{x+.8,-6,DECK},{x+.8,-6,DECK+13.5},{x+.8,6,DECK+13.5},o.wale)
    for d=-1,1,2 do
      limb(s,x+1.4,d*6.4,DECK,x+1.4,d*6.4,DECK+13,1,1,o.trim)
      quad(s,{x+.9,d*9.6,DECK+6},{x+.9,d*15.6,DECK+6},{x+.9,d*15.6,DECK+12.4},{x+.9,d*9.6,DECK+12.4},o.glass,0,true)
    end
    limb(s,x+1.4,6,DECK+13.4,x+1.4,-6,DECK+13.4,1.2,1.2,o.trim)
    -- Two stairs lead up.
    s.node=ROOT
    for d=-1,1,2 do
      for k=0,3 do
        local x,z=(-1.5-.18*k)*T,DECK+2.6+k*3.7
        limb(s,x,d*.86*T,z,x,d*1.5*T,z,2.1,2.1,k%2==0 and o.deck or o.c2)
      end
      for e=0,1 do limb(s,-1.42*T,d*(.82+.72*e)*T,DECK+1.5,-2.2*T,d*(.82+.72*e)*T,HIGH+1,1.2,1.2,o.rail) end
    end
    -- The stern.
    s.node=STERN
    local function across(z,r,c,out,f)
      local x,y=side(-4.5,1,z)
      limb(s,x-(out or 0),y*(f or 1),z,x-(out or 0),-y*(f or 1),z,r,r,c)
    end
    across(-6.2,4.7,o.keel,-1) across(1.8,3.2,o.c2) across(6.4,3.2,o.c) across(10.8,3.1,o.wale,.8) across(15.4,3.2,o.c2)
    across(20.4,1.8,o.trim,3.4,1.04)
    -- The gallery is a row of windows above a small balcony.
    local x,y=side(-4.5,1,28)
    quad(s,{x-1,y,21},{x-1,-y,21},{x-2,-y,37},{x-2,y,37},o.wale)
    for k=0,3 do
      local a=-y+3+(2*y-6)*k/4 local b=a+(2*y-6)/4
      quad(s,{x-2.2,a+1.6,24.4},{x-2.2,b-1.6,24.4},{x-2.8,b-1.6,33.6},{x-2.8,a+1.6,33.6},o.glass,0,true)
      limb(s,x-2.8,(a+b)/2,24.4,x-3.2,(a+b)/2,33.6,.5,.5,o.wale)
    end
    for k=0,4 do local a=-y+3+(2*y-6)*k/4 limb(s,x-2.6,a,22,x-3.2,a,36,1.2,1.2,o.trim) end
    limb(s,x-2.8,y-2,29.2,x-2.8,-y+2,29.2,.5,.5,o.wale)
    limb(s,x-3.6,y,37,x-3.6,-y,37,1.8,1.8,o.trim)
    -- The arch above the gallery shows from both sides.
    s.node=ROOT
    local x,y=side(-4.5,1,44)
    quad(s,{x-1.5,y,34},{x-1.5,-y,34},{x-2,-y,45},{x-2,y,45},o.band)
    tri(s,{x-2,y*.8,45},{x-2,-y*.8,45},{x-2.4,0,52},o.band)
    limb(s,x-2,y,45.4,x-2.4,y*.45,50,1.6,1.6,o.trim) limb(s,x-2.4,y*.45,50,x-2.4,-y*.45,50,1.6,1.6,o.trim) limb(s,x-2,-y,45.4,x-2.4,-y*.45,50,1.6,1.6,o.trim)
    s.node=STERN
    egg(s,x-3,0,43.6,1.2,4.6,4.6,o.trim) egg(s,x-4,0,43.6,1,3,3,o.band)
    -- Three lanterns.
    s.node=ROOT
    for k=-1,1 do
      local y,z=k*y*.86,k==0 and 50 or 46
      limb(s,x-1,y,z,x-2,y,z+11,.8,.8,o.metal) ball(s,x-2,y,z+8,2.8,o.glass,true) egg(s,x-2,y,z+11.4,2.3,2.3,1.3,o.trim)
    end
    s.node=STERN
    local x=side(-4.5,1,0) limb(s,x-3.5,0,-9,x-4,0,13,2,1.6,o.wale)
    -- The stem, the rails of the head and the figurehead.
    s.node=ROOT
    local px,pz
    for _,q in ipairs{-9,4,14,24,34} do local a,_,c=side(4.5,1,q,max(0,q/29)) a=a+1.5 if px then limb(s,px,0,pz,a,0,c,2.4,2.4,o.wale) end px,pz=a,c end
    limb(s,px,0,pz,px+9,0,pz+2,2.4,1.6,o.wale)
    for d=-1,1,2 do
      local a,b,c=side(3.5,d,24,1,2.5) limb(s,a,b,c,px+4,d*2,pz-2,1.2,1.2,o.trim)
      a,b,c=side(3.7,d,17,1,2.5) limb(s,a,b,c,px+2,d*2,pz-9,1.2,1.2,o.trim)
    end
    P.heads[o.head](s,px+9,pz+3,o,Rig)
    limb(s,3.6*T,0,DECK+FORE+6,5.6*T,0,DECK+FORE+24,2.3,1.2,o.rail)
    -- A ram of iron below the bow.
    if o.beak then
      s.node=ROOT
      local a,_,c=side(4.5,1,6,.2)
      limb(s,a-9,0,c,a+4,0,c-.5,6.4,5,o.beak) limb(s,a+4,0,c-.5,a+17,0,c+.5,5,.6,o.beak) limb(s,a-4,0,c+5,a+7,0,c+2,2.2,1,0x8a8f9c)
      for d=-1,1,2 do limb(s,a-6,d*5,c+1,a+9,d*2,c+.6,2.2,.5,0x6e7280) end
    end
    -- Broken planks on the deck.
    for k,q in ipairs(S.scars) do
      s.node=SCAR+k
      local x,y,z=q[1]*T,q[2]*T,DECK+1.1
      egg(s,x,y,z,8.6,5.2,.7,0x140e16)
      limb(s,x-10,y+1.6,z+.4,x-3,y+.6,z+3.4,1.6,.4,0xd0a368) limb(s,x+10,y-1.8,z+.4,x+3.4,y-.4,z+4.2,1.6,.3,0xbf8f58) limb(s,x+2,y+5.6,z+.6,x+4,y+2,z+3.6,1.4,.3,0xd0a368)
      limb(s,x-13,y-4+k*2,z+.4,x-9,y-6+k*2,z+.6,1,.7,o.rail)
    end
    -- Broken planks. The rules open them one after another.
    for k,q in ipairs(S.wounds) do
      s.node=HOLE+k
      if q[2]~=0 then
        local d=q[2]
        local a,b,z=side(q[1],d,14.6,.6,3)
        egg(s,a,b,z,8.4,2,7,0x120d16)
        limb(s,a-9,b+d*1.2,z+3,a-1.6,b+d*2.6,z+1.4,1.9,.3,0xd0a368) limb(s,a+9,b+d*1.2,z-1.4,a+2.4,b+d*2.8,z-3.4,1.9,.3,0xbf8f58)
        limb(s,a+2.4,b+d*1.4,z+7.6,a+4.4,b+d*2.6,z+2.2,1.5,.2,0xd0a368)
      else
        local x=side(-4.5,1,9)
        egg(s,x-2.8,9,10.4,2,7.6,6.4,0x120d16) limb(s,x-4,1,12.8,x-5.2,8,11,1.9,.3,0xd0a368) limb(s,x-4,17,8.8,x-5.2,11,7,1.9,.3,0xbf8f58)
      end
    end
  end,move=function(s,p)
    -- A picture holds 256 pixels of depth on each side of the origin. The bow reaches beyond them, so the hull moves back.
    N[11]=N[11]-20*Rig.k
    -- A side that faces away has no pixels, so its shapes stay out. The down axis of the root tells which side faces the viewer.
    local a,b=N[4],N[5]
    for n=1,6 do
      spot(n,ROOT,0,0,0)
      local d=n%2==1 and 1 or -1
      Z[n]=(n==3 or n==4) and (b*d>.05 and 1 or 0) or a*(n<3 and -.3 or .75)+b*d>-.05 and 1 or 0
    end
    for j=0,1 do spot(RIG+j,ROOT,0,0,0) Z[RIG+j]=b*(1-2*j)>-.05 and 1 or 0 end
    spot(STERN,ROOT,0,0,0) spot(FRONT,ROOT,0,0,0)
    Z[STERN],Z[FRONT]=a<.05 and 1 or 0,a>-.05 and 1 or 0
    local holes=p.holes or 0
    for k,q in ipairs(S.wounds) do
      spot(HOLE+k,ROOT,0,0,0)
      Z[HOLE+k]=floor(holes/2^(k-1))%2==1 and (q[2]==0 and a<.05 or q[2]*b>-.05) and 1 or 0
    end
    for k=1,#S.scars do spot(SCAR+k,ROOT,0,0,0) Z[SCAR+k]=k<=(p.scars or 0) and 1 or 0 end
  end}

  -- The hero at the wheel holds two of its handles. The option steer asks for this pose, and it changes only the arms.
  local human,aim=M.human,Rig.aim
  local pose=human.move
  local CHEST,ARM,FORE,HAND=3,12,14,16
  function human.move(s,p)
    pose(s,p)
    if not s.o.steer or p.fall>0 then return end
    local m=s.m
    local a=m.arm
    for i=0,1 do
      local d=1-2*i
      local sy=d*5.3*m.w
      -- The place of the hand from the shoulder. The elbow hangs down and to the side.
      local x,y,z=9.2,d*6.3-sy,18.6-m.sh
      local l=max(.1,sqrt(x*x+y*y+z*z))
      if l>2*a*.99 then local k=2*a*.99/l x,y,z,l=x*k,y*k,z*k,2*a*.99 end
      local u,v,w=-.25,d*.7,-.8
      local k=(u*x+v*y+w*z)/(l*l)
      u,v,w=u-k*x,v-k*y,w-k*z
      k=sqrt(max(0,a*a-l*l/4))/max(.05,sqrt(u*u+v*v+w*w))
      u,v,w=x/2+u*k,y/2+v*k,z/2+w*k
      aim(ARM+i,CHEST,0,sy,-.6,u,v,w)
      aim(FORE+i,CHEST,u,sy+v,w-.6,x-u,y-v,z-w)
      spot(HAND+i,CHEST,x,sy+y,z-.6)
    end
  end

  -- The helmsman of another ship also holds the wheel, and the weapon is away.
  local dressed=setmetatable({},{__mode='k'})
  function S.dress(m,on)
    local l=m.look
    if not on then if m.ownLook then m.look,m.ownLook=m.ownLook,nil end return end
    if type(l)~='table' or not (l.model=='human' or l.model=='pirate') then return end
    local q=dressed[l]
    if not q then
      local o={}
      for k,v in pairs(l.o) do o[k]=v end
      o.weapon,o.shield,o.steer=nil,nil,true
      q=M.look(l.model,o)
      dressed[l]=q
    end
    m.ownLook,m.look=l,q
  end

  -- A mast. Its origin is the foot of the mast on the deck. brace turns the yards, set opens the sails, and fill is the push of the wind.
  M.mast={build=function(s,o)
    s.m.size=o.size or 1
    local rip=o.rip or 0
    s.node=ROOT
    local H=o.h
    local top=o.nest or H*.72
    limb(s,0,0,0,0,0,H*.7,2.7,2.1,o.rail) limb(s,0,0,H*.7,0,0,H,1.7,1,o.rail) limb(s,0,0,13,0,0,14.6,3.1,3.1,o.metal)
    if o.nest then
      -- The crow's nest is an open tub.
      limb(s,0,0,top,0,0,top+4.6,4.6,5.8,o.c2) egg(s,0,0,top+7.6,7,7,1.9,o.trim) egg(s,0,0,top+8.9,5.6,5.6,1.2,0x1c1618)
    end
    -- Ropes hold the mast at both sides, and a rung joins each pair.
    for d=-1,1,2 do
      for k=0,1 do limb(s,0,0,top-1,-2-9*k,d*o.beam,8.5,.5,.5,o.rope) end
      limb(s,-1.1,d*o.beam*.55,top*.45+4.8,-6.05,d*o.beam*.55,top*.45+4.8,.4,.4,o.rope)
    end
    if o.lateen then
      -- A long yard leans over the mast and carries one sail along the ship.
      s.node=YARD
      limb(s,20,2.4,H*.36,-30,2.4,H*1.04,1.6,1.1,o.rail)
      s.node=ROLL limb(s,17,3,H*.36,-4,3.2,H*.64,1.6,3,o.sail) limb(s,-4,3.2,H*.64,-26,3,H*.94,3,1.5,o.sail2)
      s.node=TIE for k=1,4 do local t=k/5 egg(s,17-43*t,3.1,H*(.36+.58*t),.9,3.2-abs(k-2.5)*.4,3.8-abs(k-2.5)*.5,o.rope) end
      -- The light also shines through this cloth. So it has flat colours when the side in view is dark.
      local n=3
      for dark=0,1 do for j=0,n-1 do for i=0,n-1-j do
        local function v(i,j) return {0,0,0,GRID+j*5+i+dark*BACK} end
        local c=j==1 and o.sail2 or o.sail
        if dark==1 then c=shade(c,.74-.05*j) end
        if rip>2 and i+j~=2 or rip==2 and (i==1 and j==0 or i==0 and j==1) or rip==1 and i==0 and j==1 then
        elseif not (o.torn and j==0 and i==1) then tri(s,v(i,j),v(i+1,j),v(i,j+1),c,0,dark==1) end
        if i<n-1-j and rip<2 and not (o.torn and j==1) then tri(s,v(i+1,j),v(i+1,j+1),v(i,j+1),c,0,dark==1) end
      end end end
      return
    end
    for k,q in ipairs(o.sails) do
      s.node=YARD
      limb(s,2,-q.w1-3,q.z1+1.5,2,q.w1+3,q.z1+1.5,1.5,1.5,o.rail)
      -- A sail that nobody needs is a roll below its yard. The roll is thick at the mast, and bands of rope hold it.
      s.node=ROLL+k-1 for d=-1,1,2 do limb(s,3.6,0,q.z1-1.8,3.6,d*(q.w1-1),q.z1-1,3.6,1.9,d>0 and o.sail or shade(o.sail,.94)) end
      s.node=TIE+k-1 for i=-2,2 do egg(s,3.6,i*q.w1*.36,q.z1-1.7+abs(i)*.3,3.9-abs(i)*.55,.75,3.9-abs(i)*.55,o.rope) end
      local base,cols,rows=k==1 and GRID or TOP,q.cols,q.rows
      for j=0,rows-1 do for i=0,cols-1 do
        local c=(i==0 or i==cols-1) and o.sail2 or i%2==0 and o.sail3 or o.sail
        local hole=(o.torn or rip>0) and (i*3+j*5+k)%7
        -- Chain shot opens the cloth: first a hole or two, then the lower half, and at last only rags hang on the yard.
        if rip==1 and not o.torn then hole=hole==1 and 1 or hole==5 and 2 or 3
        elseif rip==2 then hole=(j==rows-1 and i%2==0 or j==1 and i==1) and 6 or j==rows-1 and 2 or hole==1 and 1 or 3
        elseif rip>2 then hole=(j>1 or i==cols-2 or j==1 and i%2~=k%2) and 6 or j==1 and 2 or i%2==k%2 and 3 or 1 end
        -- The light shines through the cloth, so its rear side has flat colours that grow darker to the foot.
        for rear=0,1 do
          local c=rear==1 and shade(c,.8-.12*j-.04*i) or c
          local function v(i,j) return {0,0,0,base+j*6+i+rear*BACK} end
          local function piece(a,b,x,y,m,n) tri(s,v(a,b),v(x,y),v(m,n),c,0,rear==1) end
          if hole==1 or hole==4 and j==rows-1 then piece(i,j,i+1,j,i+hole%2,j+1)
          elseif hole==2 and j==rows-1 then piece(i,j,i+1,j,i+1,j+1)
          elseif hole~=6 or j==0 and rip<3 then
            -- Mirrored halves give an even shade.
            if i*2<cols then piece(i,j,i+1,j,i,j+1) piece(i+1,j,i+1,j+1,i,j+1)
            else piece(i,j,i+1,j,i+1,j+1) piece(i,j,i+1,j+1,i,j+1) end
          end
        end
      end end
    end
    if o.sign and rip<2 then s.node=MARK P.marks[o.mark](s,o.ink,Rig,o.ink2) end
    -- A sail with three corners in front of the first mast.
    if o.jib then
      s.node=ROOT limb(s,1,0,H*.8,o.jib,0,28,.45,.45,o.rope)
      for dark=0,1 do
        local function v(i) return {0,0,0,JIB+i+dark*6} end
        local function piece(a,b,d,c) tri(s,v(a),v(b),v(d),dark==1 and shade(c,.72) or c,0,dark==1) end
        piece(0,3,5,o.sail2) if rip<3 then piece(3,1,4,o.sail) end if rip<2 then piece(3,4,5,o.sail) end if not o.torn and rip<1 then piece(5,4,2,o.sail2) end
      end
    end
  end,move=function(s,p)
    local o=s.o
    local fill,set,brace=p.fill or 1,p.set or 1,p.brace or 0
    -- Tell if the side of a cloth along the ship that the viewer sees points to the right, away from the light.
    local function shaded(node) return N[node*12+1]*(N[node*12+5]>0 and 1 or -1)>.45 and 1 or 0 end
    local lee=p.lee or 1
    if o.lateen then
      -- The yard swings to the lee side. The cloth hangs between its two ends and one free corner.
      joint(YARD,ROOT,0,0,0,-.16*lee,0,0)
      spot(ROLL,YARD,0,0,0) spot(TIE,YARD,0,0,0)
      Z[ROLL],Z[TIE]=set<.99 and 1-.75*set or 0,set>.05 and 0 or 1
      local H=o.h
      local ax,az,bx,bz=19,H*.36,-28,H*1.0
      local cx,cz=-24,H*1.0-(H*.72)*set
      local dark=shaded(YARD)
      for j=0,3 do for i=0,3-j do
        local a,b,c=i/3,j/3,1-(i+j)/3
        local belly=27*a*b*c+4*(a*c+b*c+a*b)*.4
        for k=0,1 do
          local n=GRID+j*5+i+k*BACK
          spot(n,YARD,cx*c+bx*a+ax*b,lee*(2+7*fill*belly),cz*c+bz*a+az*b)
          Z[n]=set>.05 and k==dark and 1 or 0
        end
      end end
      return
    end
    -- A yard without its ropes hangs down on one side.
    joint(YARD,ROOT,0,0,0,brace,0,(p.rip or 0)>2 and .3 or 0)
    -- The flat colours of the rear side also show on a front that points away from the light. Without them this side of the sails is almost black.
    local y=YARD*12
    local front=N[y+8]>0
    local lit=front and .64*N[y+8]-.46*N[y]-.62*N[y+4]>.6
    for k,q in ipairs(o.sails) do
      local base,cols,rows=k==1 and GRID or TOP,q.cols,q.rows
      local size=set>.05 and 1 or 0
      for j=0,rows do
        local t=j/rows
        -- The depth is a sum of a part for the height and a part for the width, so each piece of cloth stays flat.
        local w=q.w1+(q.w0-q.w1)*t
        local d=q.deep*fill*(rows==3 and (j==0 and 0 or j==1 and .78 or j==2 and 1 or .62) or j==0 and 0 or j==1 and 1 or .7)
        local z=q.z1+(q.z0-q.z1)*t*set
        for i=0,cols do
          local v=i/cols*2-1
          local n=base+j*6+i
          local x,h=3.2+d-q.deep*.42*fill*v*v*w/q.w1,z
          local back=x
          if j==rows then
            -- The lower edge is an arch. The piece only gets shorter, so its shade does not change.
            local cut=(1-v*v)*q.arch
            local rise=q.deep*fill*(rows==3 and .38 or .3)
            x,h=x+rise*cut,z+(q.z1-q.z0)/rows*set*cut
            -- The foot of the rear side hangs straight down. A foot that points up catches too much light for a flat colour.
            back=back+rise
          end
          spot(n,YARD,x,v*w,h) spot(n+BACK,YARD,front and x or back,v*w,h)
          Z[n],Z[n+BACK]=lit and size or 0,lit and 0 or size
        end
      end
      spot(ROLL+k-1,YARD,0,0,0) spot(TIE+k-1,YARD,0,0,0)
      Z[ROLL+k-1],Z[TIE+k-1]=set<.99 and 1-.7*set or 0,set>.05 and 0 or 1
    end
    if o.sign and (p.rip or 0)<2 then
      -- The sign shows on the side of the cloth that the viewer sees.
      local q=o.sails[1]
      joint(MARK,YARD,3.2+q.deep*fill*(front and .93 or .8)+(front and .6 or -.6),0,q.z1+(q.z0-q.z1)*.53,front and 0 or pi,front and -.04 or .04,0)
      Z[MARK]=set>.9 and 1 or 0
    end
    if o.jib then
      local H=o.h
      -- The sail hangs on the rope in front of the square sails, so the two never cut each other.
      local x0,z0,x1,z1,x2,z2=14,H*.71,o.jib-3,31,25,21+(1-set)*26
      local b=lee*7*fill
      local dark=shaded(ROOT)
      for k=0,6,6 do
        local n=JIB+k
        spot(n,ROOT,x0,0,z0) spot(n+1,ROOT,x1,0,z1) spot(n+2,ROOT,x2,b*.7,z2)
        spot(n+3,ROOT,(x0+x1)/2,b*.3,(z0+z1)/2) spot(n+4,ROOT,(x1+x2)/2,b,(z1+z2)/2) spot(n+5,ROOT,(x0+x2)/2,b,(z0+z2)/2)
        for i=n,n+5 do Z[i]=set>.4 and k==dark*6 and 1 or 0 end
      end
    end
  end}

  -- Things on the deck. Each one stands at its own place, so that people walk around it.
  M.shipthing={build=function(s,o)
    s.m.size=o.size or 1
    s.node=ROOT
    local c,c2=o.c2,o.rail
    local wood,light,frame=o.box or 0x8a5a34,o.box or 0xb07c48,o.frame or 0x6e4a2c
    local function cask(x,y,z,k)
      limb(s,x,y,z+3.4*k,x,y,z+8*k,4*k,4*k,wood) limb(s,x,y,z+2.4*k,x,y,z+2.8*k,4*k,4*k,o.metal) limb(s,x,y,z+8.6*k,x,y,z+9*k,4*k,4*k,o.metal) egg(s,x,y,z+11.8*k,3.2*k,3.2*k,.8*k,light)
    end
    local function crate(x,y,z,a,yaw)
      box(s,x,y,z+a/2,a,a,a,o.box or 0xa87848,yaw)
      local k,q=cos(yaw or 0)*a*.5,sin(yaw or 0)*a*.5
      for i=0,3 do
        local b,d=i%2==0 and 1 or -1,i<2 and 1 or -1
        limb(s,x+k*b-q*d,y+q*b+k*d,z+.6,x+k*b-q*d,y+q*b+k*d,z+a-.4,.8,.8,frame)
      end
      limb(s,x-k,y-q,z+a,x+k,y+q,z+a,.7,.7,frame)
    end
    if o.part=='wheel' then
      for d=-1,1,2 do limb(s,-3,d*3.4,0,-1.6,d*3.2,12.4,1.3,1.1,c) end
      limb(s,-2,-3.4,12.6,-2,3.4,12.6,1.5,1.5,c2)
      -- Eight handles stand out of the ring.
      s.node=1
      ball(s,1.2,0,0,1.7,o.trim)
      for k=0,3 do local a=k*pi/4 limb(s,.6,cos(a)*10.4,sin(a)*10.4,.6,-cos(a)*10.4,-sin(a)*10.4,.7,.7,c2) end
      for k=0,7 do local a,b=k*pi/4,(k+1)*pi/4 limb(s,.8,cos(a)*7.4,sin(a)*7.4,.8,cos(b)*7.4,sin(b)*7.4,1.1,1.1,o.trim) end
    elseif o.part=='rail' then
      limb(s,0,-.82*T,8.6,0,.82*T,8.6,1.5,1.5,o.rail) limb(s,0,-.82*T,1,0,.82*T,1,.9,.9,o.rail)
      for k=0,6 do local y=(-.82+1.64*k/6)*T limb(s,0,y,0,0,y,7.4,.95,.95,k%6==0 and o.trim or c) end
      for d=-1,1,2 do ball(s,0,d*.82*T,10.6,1.8,o.trim) end
    elseif o.part=='casks' then
      cask(-4.6,1.4,0,1) cask(4,4.4,0,1) crate(3.6,-4.4,0,8.4,.3) cask(-1,2.6,11,.62)
    elseif o.part=='crates' then
      crate(-2.6,1.6,0,10,.15) crate(6,-3,0,7,-.4) crate(-2,1,10,6.4,.6)
      egg(s,-3,-6.4,2.6,4.4,3.6,3,o.sack or 0xc8b088) egg(s,2.6,5.6,2.4,4,3.4,2.7,o.sack or 0xb89c70)
    elseif o.part=='salvage' then
      -- Goods of a wreck: a crate, a cask and a sack on a plank.
      box(s,1,1,.8,9,22,1.6,light,.35) crate(-1.4,-4,1.4,10,.25) cask(2.6,5.2,1.4,1.02) egg(s,-5,4.4,3.8,3.6,3.2,2.8,o.sack or 0xc8b088)
    elseif o.part=='coil' then
      for k=0,2 do for i=0,5 do local a,b=i*pi/3,(i+1)*pi/3 local r=5.6-k*.5 limb(s,cos(a)*r,sin(a)*r,1.2+k*1.9,cos(b)*r,sin(b)*r,1.2+k*1.9,1.1,1.1,k%2==0 and 0xb89c68 or 0xa88a58) end end
    elseif o.part=='chest' then
      box(s,0,0,3.4,8,13,6.8,o.frame or 0x7a4a2a)
      for k=-2,2 do limb(s,k*1.75,-6.2,6.9+(2.2-abs(k)*.7),k*1.75,6.2,6.9+(2.2-abs(k)*.7),1.2,1.2,o.box or 0x8f5a32) end
      for d=-1,1 do limb(s,4.3,d*4.8,.4,4.3,d*4.8,8,.8,.8,o.trim) limb(s,4.3,d*4.8,8,0,d*4.8,10.4,.8,.8,o.trim) end
      egg(s,4.8,0,6.4,.9,1.6,1.9,o.trim)
    elseif o.phase then
      P[o.part](s,o.phase,Rig)
    elseif o.part=='flag' then
      -- The flag hangs to the left of its pole. The painter lets it wave.
      quad(s,{0,0,0},{0,-25,0},{0,-25,-14},{0,0,-14},o.field,0,true)
      if o.fringe then limb(s,.4,0,-.6,.4,-25,-.6,.7,.7,o.fringe,true) limb(s,.4,0,-13.4,.4,-25,-13.4,.7,.7,o.fringe,true) end
      joint(2,ROOT,0,0,0,0,0,0)
      s.node=2 P.marks[o.mark](s,o.ink,Rig,o.ink2)
    end
  end,move=function(s,p)
    if s.o.part=='wheel' then joint(1,ROOT,-.6,0,12.6,0,0,p.turn or 0) end
    if s.o.part=='flag' then joint(2,ROOT,.6,-12.5,-7.2,0,0,0) Rig.stretch(2,.48,.48,.48) Z[2]=.48 end
  end}
end

-- The six pictures of a puff of smoke: the number of balls, the radius of the heap, its height, and the radius of a ball.
local heaps={{4,2.4,2,3.6},{8,5,6,4.6},{12,8,10,5},{15,10.6,13,4.7},{15,12.6,16,3.9},{13,14.4,19,2.7}}
local function smoke(s,k,Rig)
  local n,wide,high,size=unpack(heaps[k])
  for i=1,n do
    -- The golden angle spreads the balls evenly. The middle of the heap is the highest part.
    local a,r=i*2.4+k,sqrt((i-.5)/n)
    local v=i*.618%1
    local z=2+k*.8+high*(1-r*r)*(.35+.65*v)
    Rig.ball(s,cos(a)*r*wide,sin(a)*r*wide,z,size*(.72+.5*(1-v)),k==1 and 0xffe2a0 or k==2 and i%3==0 and 0xf6dcb4 or i%2==0 and 0xe6e2e0 or 0xd2cfd4)
  end
end
-- The six pictures of a splash: the height of the column, its radius, the way of the drops, their height, and the radius and the height of the crown.
local TAU=2*pi
local jets={{9,3,0,0,4,6},{22,3.1,3,20,6.6,9},{29,2.6,6,27,8.6,8},{19,2,9,24,10.4,5},{7,2.2,11.6,15,12,2.4},{1.6,1.6,13.6,5,13.4,1}}
local function splash(s,k,Rig)
  local high,wide,out,top,ring,crown=unpack(jets[k])
  local c,c2=0xd6ecf8,0xa9d2ea
  Rig.limb(s,0,0,0,0,0,high*.55,wide*1.35,wide,c) Rig.limb(s,0,0,high*.5,.4,.6,high,wide*.9,wide*.4,c)
  Rig.limb(s,-1,1.6,0,-1.4,2.6,high*.62,wide*.9,wide*.35,c2) Rig.limb(s,1,-1.6,0,1.6,-2.4,high*.48,wide*.9,wide*.35,c)
  for i=0,8 do
    local a=i*TAU/9+k*.3
    local v=.6+.8*(i*.618%1)
    local x,y=cos(a),sin(a)
    if crown>2 then Rig.limb(s,x*ring*.6,y*ring*.6,0,x*ring,y*ring,crown*v*.8,1.7,.5,i%2==0 and c or c2) end
    Rig.ball(s,x*ring*1.04,y*ring*1.04,crown*v*.85,k>4 and 1 or 1.25,c)
    if out>0 and i<7 then Rig.ball(s,cos(a*2)*out*v,sin(a*2)*out*v,top*(.55+.5*v),1.25-.08*k,c) end
  end
end

P.puff,P.splash=smoke,splash

-- Figureheads. x and z are the end of the stem.
local skin=0xe4d8b4
function P.heads.skull(s,x,z,o,Rig)
  Rig.egg(s,x+1,0,z+1,4.6,4,4.2,skin) Rig.egg(s,x+4,0,z-2.6,2.4,2.4,1.7,0xd8caa4)
  for d=-1,1,2 do Rig.dot(s,x+5,d*1.6,z+1.2,0x1a1026,2,2,2) Rig.limb(s,x-1,d*3,z+3,x+2,d*7.4,z+9,1.4,.4,skin) end
end
function P.heads.swan(s,x,z,o,Rig)
  Rig.limb(s,x-3,0,z-3,x+2,0,z+3,2.6,2,0xf4efe2) Rig.limb(s,x+2,0,z+3,x+1,0,z+10,2,1.7,0xf4efe2) Rig.egg(s,x+3,0,z+12,3,2.1,2.1,0xf4efe2) Rig.limb(s,x+5,0,z+11.6,x+8,0,z+10.6,1.1,.4,0xe08a2e)
  Rig.dot(s,x+4,1.6,z+12.6,0x1a1026,1.5,1,1) Rig.dot(s,x+4,-1.6,z+12.6,0x1a1026,1.5,1,1)
  for d=-1,1,2 do Rig.limb(s,x-1,d*2,z-1,x-10,d*5,z+4,1.8,.6,0xe6dfce) end
end
function P.heads.lion(s,x,z,o,Rig)
  local c=0xf0b93a
  Rig.egg(s,x-1,0,z+3,4.4,5.4,5.6,0xc98a26) Rig.egg(s,x+2,0,z+4,3.4,3.2,3.4,c) Rig.egg(s,x+5,0,z+2.6,2,1.9,1.6,c)
  for d=-1,1,2 do Rig.dot(s,x+5,d*1.5,z+5,0x1a1026,1.6,1,2) Rig.limb(s,x-1,d*2.6,z-3,x+6,d*2.6,z-4,1.6,1.3,c) end
end
function P.heads.maid(s,x,z,o,Rig)
  local c=0xb8cabc
  Rig.limb(s,x-4,0,z-6,x,0,z+2,2.4,2,c) Rig.egg(s,x+2.4,0,z+6,2.4,2.2,2.8,c) Rig.egg(s,x+.6,0,z+7,2.9,2.9,2.9,0x4a6058)
  for d=-1,1,2 do Rig.limb(s,x,d*2,z+6,x-8,d*4,z-1,1.4,.5,0x4a6058) Rig.limb(s,x,d*1.6,z+1,x+6,d*2.4,z-1,1,.7,c) Rig.dot(s,x+4.6,d,z+6.4,0x8dffc0,1.5,1,1) end
end
function P.heads.stag(s,x,z,o,Rig)
  local c,h=0xa8713c,0xf0dca8
  Rig.limb(s,x-4,0,z-4,x+1,0,z+4,2.8,2.2,c) Rig.limb(s,x+1,0,z+5,x+6,0,z+3,2.2,1.3,c)
  for d=-1,1,2 do
    Rig.limb(s,x,d*1.2,z+7,x-3,d*4.6,z+12,.9,.6,h) Rig.limb(s,x-3,d*4.6,z+12,x-1,d*7.4,z+18,.6,.3,h) Rig.limb(s,x-2.6,d*4.6,z+12,x+2.4,d*4.8,z+16,.6,.3,h)
    Rig.dot(s,x+3.4,d*1.6,z+5.6,0x1a1026,1.6,1,1)
  end
end
-- Signs on a sail and a flag. They face forward, and they glow so that the shade of the cloth does not hide them.
-- A skull with a band and three thorns.
function P.marks.skull(s,c,Rig,c2)
  local dark=0x1a1420
  Rig.egg(s,0,0,1.6,1.6,8.6,7.6,c,true) Rig.egg(s,.2,0,-6.4,1.6,5.2,4.4,c,true)
  for d=-1,1,2 do Rig.egg(s,1.7,d*3.5,.2,.9,2.3,2.7,dark) end
  Rig.limb(s,1.9,0,-4.6,1.9,0,-3.2,.9,.4,dark)
  Rig.limb(s,1.6,-7.6,5.2,1.6,7.6,5.2,1.5,1.5,c2 or c,true)
  for k=-1,1 do Rig.limb(s,1.2,k*5.4,6,1.2,k*7,13.4-abs(k)*1.6,1.6,.2,c2 or c,true) end
end
function P.marks.crown(s,c,Rig)
  Rig.limb(s,0,-9,-6,0,9,-6,2,2,c,true)
  Rig.quad(s,{0,-9,-5},{0,9,-5},{0,10,1},{0,-10,1},c,0,true)
  for k=-1,1 do Rig.limb(s,0,k*8.4,0,0,k*10,9-abs(k)*1.6,3,.3,c,true) Rig.ball(s,.4,k*10.2,10.4-abs(k)*1.6,1.6,c,true) end
end
-- An ear of wheat.
function P.marks.wheat(s,c,Rig)
  Rig.limb(s,0,0,-13,0,0,10,.9,.9,c,true) Rig.egg(s,.3,0,12,1,1.9,3.4,c,true)
  for k=0,2 do for d=-1,1,2 do Rig.limb(s,.3,d*1.4,-2+k*5,.3,d*5.4,3+k*5,1.9,.9,c,true) end end
end
-- A ring of thorns.
function P.marks.knot(s,c,Rig)
  for k=0,5 do
    local a,b=k*pi/3,(k+1)*pi/3
    Rig.limb(s,0,cos(a)*8.4,sin(a)*8.4,0,cos(b)*8.4,sin(b)*8.4,1.5,1.5,c,true)
    if k%2==0 then Rig.limb(s,.2,cos(a)*8.4,sin(a)*8.4,.2,cos(a+.24)*14,sin(a+.24)*14,1.4,.2,c,true) end
  end
end

-- Masts from the bow to the stern. u is the place on the keel.
local masts={
  {u=2.3,h=99,beam=1.66*T,jib=74,sails={{z0=27,z1=63,w0=36,w1=31,deep=12,arch=.3,cols=4,rows=3},{z0=67,z1=91,w0=29,w1=22,deep=8,arch=.3,cols=3,rows=2}}},
  {u=.55,h=125,nest=73,beam=1.93*T,sign=true,sails={{z0=27,z1=70,w0=42,w1=36,deep=15,arch=.32,cols=4,rows=3},{z0=84,z1=110,w0=33,w1=25,deep=9,arch=.3,cols=3,rows=2}}},
  {u=-3.86,h=68,beam=1.36*T,lateen=true},
}
P.masts=masts
-- The masts of a style from the bow to the stern. The field set of a style lists them, for example only the main mast.
local first={{1},{1,2},{1,2,3}}
function P.mastsOf(style) return style.set or first[style.masts or 3] end
-- Return the name of the look of a ship. The field style of a ship can name another look than its kind, and a pack can add a row to P.styles.
-- An unknown name gives the look of the ship of the hero.
-- A ship that carries fittings or a black flag gets a style of its own, which the function makes from the plain one.
-- fit is a table of looks for the style, such as {head='kraken',plates=0x5a5e6c}, and fitted counts its changes.
function P.styleOf(s)
  local name=P.styles[s.style] and s.style or P.styles[s.kind] and s.kind or 'own'
  if not s.fit and not s.black and (s.k or 1)==(P.styles[name].size or 1) then return name end
  if s.dressKey and s.dressOf==name and s.dressN==s.fitted and s.dressB==s.black then return s.dressKey end
  local l={}
  for k,v in pairs(s.fit or {}) do l[#l+1]=k..'='..(type(v)=='table' and table.concat(v,' ') or tostring(v)) end
  table.sort(l)
  local key=name..'+'..table.concat(l,',')..(s.black and '!' or '')..('@%.2f'):format(s.k or 1)
  if not P.styles[key] then
    local q={}
    for k,v in pairs(P.styles[name]) do q[k]=v end
    for k,v in pairs(s.fit or {}) do q[k]=v end
    if s.black then q.flag,q.flagink,q.ink2,q.flagmark=0x201a24,0xf0e8d8,0xd08a34,'skull' end
    q.size=s.k or 1
    P.styles[key]=q
  end
  s.dressKey,s.dressOf,s.dressN,s.dressB=key,name,s.fitted,s.black
  return key
end
-- Return the options of a part of a ship. sail is the number of the colour that the hero chose.
function P.options(kind,part,sail)
  local o={}
  for k,v in pairs(P.styles[kind] or P.styles.own) do o[k]=v end
  local c=sail and P.sails[sail]
  if c then o.sail,o.sail2,o.sail3,o.ink=c[2],c[3],c[2],c[4] end
  o.rope=o.torn and 0x3c4a44 or 0x3a2c26
  -- A part above 10 is a mast with torn sails: 10 times the step of the damage from 1 to 3, and the number of the mast.
  if type(part)=='number' then
    o.rip=floor(part/10)
    part=part%10
    for k,v in pairs(masts[part]) do o[k]=v end
    if o.lone and part==2 then o.jib=o.lone end
  else
    -- A name with a number is one picture of a row, such as puff3.
    local name,phase=part:match('^(%a+)(%d)$')
    o.part,o.phase=name or part,tonumber(phase)
  end
  if part=='flag' then o.field,o.ink,o.mark=kind=='own' and c and c[3] or o.flag or o.sail2,o.flagink or o.ink,o.flagmark or o.mark else o.fringe=nil end
  return o
end

-- The lines of the people in a crew.
function P.data(X)
  X.talk.sailor={'The wind turns. Hold on to a rope.','Gulls tell you that land is near.','I counted the barrels twice. One is missing.','Stay away from the rail when the sea is high.','I saw a light under the water last night.','Salt gets into the bread, the boots and the bunks.'}
end

-- Rules ------------------------------------------------------------------------------
local good,bad='ffda48','ff6a7a'
-- Return a ship of an enemy near a ship, and its distance.
local function rival(S,s,reach)
  local best,t=reach*reach
  for i=1,#S.list do
    local q=S.list[i]
    if q~=s and not q.sunk and not q.away and (q.foe or q.angry) then local d=(q.x-s.x)^2+(q.y-s.y)^2 if d<best then best,t=d,q end end
  end
  return t,t and sqrt(best)
end
function P.game(G,kit)
  local S,World=require 'ship',require 'world'
  S.bind(G,kit)
  S.SAILS=#P.sails
  P.G=G
  local F
  local function fleet() if not F then F=require 'fleet' F.bind(G) end return F end
  -- Another pack can use the same slots of the game, so the function that was there before still works.
  local carry,button=G.carry,G.button
  -- The smoke and the goods of a lost ship stay for a time.
  G.carry=function(e) return (#S.list>0 or e.afloat) and fleet().carry(e) or carry and carry(e) end
  G.on('scene',function(scene,draw) if #S.list>0 or S.awake>G.time or F and F.waits() then fleet().scene(scene,draw) end end)
  -- The ships of the old realm go away first, so that they do not cover the ground of the new one.
  local reset=G.reset
  function G.reset() S.clear() return reset() end
  G.on('load',S.restore) G.on('save',S.save)

  -- The deck is ground, and a hull stops the small boats.
  local move,height,clear,free=World.move,World.z,World.clear,World.free
  function World.move(e,dx,dy,r,boat)
    if e.cross then return false end
    local s=e.ship
    if s and s.ship then
      if not e.steers then return S.walk(e,dx,dy) end
      -- Only the hero steers with the pad.
      if e~=G.hero then return false end
      local l=sqrt(dx*dx+dy*dy)
      if l>0 then s.wx,s.wy=dx/l,dy/l end
      return false
    end
    if #S.list==0 then return move(e,dx,dy,r,boat) end
    if e.def and e.target and e.target.ship then
      dx,dy=S.lead(e,dx,dy)
      if not dx then return true end
    end
    local moved=move(e,dx,dy,r,boat)
    if boat then S.ward(e) end
    return moved
  end
  function World.z(x,y)
    local s=#S.list>0 and S.at(x,y)
    if s and not (s.sunk and s.sunk>2.4) then return S.SEA+S.deckAt(s,S.localOf(s,x,y)) end
    return height(x,y)
  end
  function World.clear(x,y,r,boat,force)
    -- A larger body does not fit on a deck.
    local s=#S.list>0 and r<=.35 and S.at(x,y)
    if s then return not boat and not s.sunk and S.open(S.localOf(s,x,y)) end
    return clear(x,y,r,boat,force)
  end
  -- A blow finds the planks while the hero is on board. From the shore, a deck is no way for a creature.
  function World.free(x,y,boat,force)
    local s=not boat and G.hero and G.hero.ship and S.at(x,y)
    if s then return not s.sunk and S.open(S.localOf(s,x,y)) end
    return free(x,y,boat,force)
  end
  -- A leap asks for a whole way at once. On a deck, it lies on the planks from the first place to the last one.
  local way=World.way
  if way then
    function World.way(x0,y0,x1,y1,r,boat,force)
      local s=#S.list>0 and not boat and r<=.35 and S.at(x0,y0)
      if not s then return way(x0,y0,x1,y1,r,boat,force) end
      if s.sunk or S.at(x1,y1)~=s then return false end
      local u,v=S.localOf(s,x0,y0)
      local a,b=S.localOf(s,x1,y1)
      return S.open(a,b) and S.straight(u,v,a,b)
    end
  end
  local travel,ride,cast=G.travel,G.ride,G.cast
  function G.travel(...) if #S.list>0 then S.depart() end return travel(...) end
  function G.ride(m)
    if G.hero.ship and not G.hero.mount then G.say('A deck has no room for a rider.',bad) G.sound('deny') return end
    return ride(m)
  end
  function G.cast(id)
    if G.hero.ship and (id or G.hero.spell)=='bind' then G.say('The stone needs firm ground.',bad) G.sound('deny') return end
    return cast(id)
  end

  -- At the wheel, the camera shows the water in front of the ship and the enemy.
  local eye,ox,oy,oz={x=0,y=0,z=0},0,0,0
  local function look(dt)
    if G.eye and G.eye~=eye then return end
    local h=G.hero
    local s=h.steers and h.ship
    local x,y,z,rate=0,0,0,3.4
    if s then
      local lead=max(0,s.v)/s.top*2.2
      x,y,z,rate=s.x+s.fx*lead-h.x,s.y+s.fy*lead-h.y,S.SEA+22-h.z,1.7
      local q,d=rival(S,s,13)
      if q then local k=min(.42,4.6/d) x,y=x+(q.x-s.x)*k,y+(q.y-s.y)*k end
    end
    local k=1-math.exp(-rate*dt)
    ox,oy,oz=ox+(x-ox)*k,oy+(y-oy)*k,oz+(z-oz)*k
    if not s and abs(ox)+abs(oy)<.02 or G.jump then ox,oy,oz=0,0,0 G.eye=nil return end
    eye.x,eye.y,eye.z=h.x+ox,h.y+oy,h.z+oz
    G.eye=eye
  end
  -- The cones on the water show the side that can hit an enemy.
  local function aim()
    local s=G.hero.steers and G.hero.ship
    if P.aimed and P.aimed~=s then P.aimed.aims,P.aimed.showBoth=nil,nil end
    P.aimed=s
    if not s then return end
    s.aims,s.showBoth=nil,nil
    local best=1e9
    for i=1,#S.list do
      local q=S.list[i]
      if q~=s and not q.sunk and not q.away and (q.foe or q.angry) and (q.x-s.x)^2+(q.y-s.y)^2<196 then
        s.showBoth=true
        local u,v=S.localOf(s,q.x,q.y)
        local d=abs(v)*(s.k or 1)
        if d<S.rangeOf(s)+1.6 and abs(u)<2.4+d*.3 and d<best then best,s.aims,s.prey=d,v>0 and 1 or -1,q end
      end
    end
  end
  -- The hero steers, and the crew fires while the button stays down: the side that shows to the enemy, when its cannons bear.
  local function volley()
    local h=G.hero
    local s=h.steers and h.ship
    local q=s and s.aims and G.held and G.held.x and s.prey
    if not q or q.sunk or h.cross or s.load[s.aims]>0 or s.lash then return end
    local u,v=S.localOf(s,q.x+(q.mx or 0)*18,q.y+(q.my or 0)*18)
    if abs(u)<1.5+abs(v)*.12 and abs(v)*(s.k or 1)<S.rangeOf(s)+.7 then S.fire(s,s.aims) end
  end
  G.on('update',function(dt)
    S.update(dt)
    look(dt) aim() volley()
  end)
  -- The kinds of shot that the crew can load. A pack can teach another one.
  function P.knows(id) local f=G.hero.flags return id~='fire' or f and f.ship_fire end
  local function reload(s,way)
    local at=1
    for i,id in ipairs(S.order) do if id==s.shot then at=i end end
    repeat at=(at-1+way)%#S.order+1 until P.knows(S.order[at])
    s.shot=S.order[at]
    P.shotT=G.time
    G.sound('move')
    P.shown=P.shown or {}
    if not P.shown[s.shot] then P.shown[s.shot]=true G.say(S.shots[s.shot].name..' shot. '..S.shots[s.shot].text) end
  end

  -- The hooks hold a ship with broken sails, and each ship that is slow.
  function P.holds(q) return q.rig<S.BROKEN or abs(q.v)<2.3 or #q.crew==0 end
  -- The buttons at the wheel. L1 fires to the port side and R1 to the starboard side. L2 and R2 choose the shot.
  function G.button(b,h)
    if button and button(b,h) then return true end
    local s=h.ship
    -- Nobody fights or casts on the way over a plank. The menu and the map still open.
    if h.cross then return b~='start' and b~='back' end
    if not s or not h.steers then return false end
    if b=='l1' or b=='r1' or b=='x' then
      local side=b=='l1' and 1 or b=='r1' and -1 or s.aims
      if not side then
        local q=rival(S,s,30)
        if q then local _,v=S.localOf(s,q.x,q.y) side=v>0 and 1 or -1 else side=s.load[1]<=s.load[-1] and 1 or -1 end
      end
      if not S.fire(s,side) then G.sound('deny') end
    elseif b=='a' then
      if G.aim(1.9) then return false end
      local q=not s.lash and S.beside(s)
      if q and (q.foe or q.angry) and not P.holds(q) then
        -- A ship with whole sails tears itself free.
        G.say('The hooks slip off. The '..q.name..' is too fast. Chain shot tears its sails.',bad) G.sound('deny')
      elseif q and (q.foe or q.angry) then S.board(s,q) S.unhelm(h) G.say('The hooks fly over to the '..q.name..'.',good)
      -- A pack offered something here, such as the word for a gate in the sea. The normal action uses it.
      elseif G.focus then return false
      elseif s.berth and S.moor(s) then G.say('You bring the '..s.name..' to the shore.') G.sound('ship_plank')
      else S.unhelm(h) G.sound('move') end
    elseif b=='l2' or b=='r2' then reload(s,b=='r2' and 1 or -1)
    elseif b=='b' then S.unhelm(h) G.sound('move')
    elseif b=='y' or b=='start' or b=='back' then return false end
    return true
  end
end

-- What the hero can use on board, on a pier and in the small boat.
function P.deeds(M,kit)
  local G,S,World,D=P.G,require 'ship',require 'world',require 'defs'
  local A,deny=M.do_,kit.deny
  local function here(s,u,v,kind,label,o) o=o or {} o.kind,o.label,o.ship=kind,label,s o.x,o.y=S.world(s,u,v) return o end
  G.on('focus',function(h,offer,f)
    if h.shade or h.cross then return end
    local s=h.ship
    if s then
      if s.sunk then return end
      local function near(u,v,r) local d=sqrt((h.u-u)^2+(h.v-v)^2) return d<r and d end
      local own,free=s.mine,s.mine or s.beaten
      local d=free and near(S.HELM,0,1.15)
      if d then local x=here(s,S.WHEEL,0,'helm',own and 'Take the wheel' or 'Take the ship') offer(d-.4,x.x,x.y,x) end
      d=free and near(S.CHEST[1],S.CHEST[2],1.15)
      if d then local x=here(s,S.CHEST[1],S.CHEST[2],'seachest','Open') offer(d-.3,x.x,x.y,x) end
      d=own and h.u>S.BREAK and near(-1.86,0,.95)
      if d then local x=here(s,S.DOOR,0,'cabin','Enter the cabin') offer(d-.2,x.x,x.y,x) end
      local p=s.plank
      d=p and p.t>=1 and near(p.u,p.v,1.3)
      if d then local x=here(s,p.u+p.du*1.5,p.v+p.dv*1.5,'gangway',p.to and 'Board the '..p.to.name or 'Go ashore') offer(d-.35,x.x,x.y,x) end
      -- Hooks reach another ship from the bulwark.
      if not s.lash and not p and own and abs(h.v)>S.beam(h.u)-.9 then
        local q,far=S.beside(s)
        if q then local u,v=S.localOf(s,q.x,q.y) if v*h.v>0 then local x=here(s,h.u,h.v*1.6,'hooks','Throw the hooks',{to=q}) offer(.6,x.x,x.y,x) end end
      end
      return
    end
    for i=1,#S.list do
      local q=S.list[i]
      local p=q.plank
      if p and p.t>=1 and not p.to then
        local d=sqrt((p.x-h.x)^2+(p.y-h.y)^2)
        if d<2 then
          -- The offer lies in the direction of the ship, at the distance of the plank.
          local dx,dy=q.x-h.x,q.y-h.y
          local l=max(.01,sqrt(dx*dx+dy*dy))
          d=max(.2,d-.6)
          offer(d,h.x+dx/l*d,h.y+dy/l*d,{kind='gangway',label='Go aboard',ship=q,x=p.x+(q.x-p.x)*.2,y=p.y+(q.y-p.y)*.2})
        end
      end
    end
    -- The ship of the hero comes to a pier. A look at the water puts this before the companions and the fishing rod.
    s=S.mine(true)
    if s and (s.x-h.x)^2+(s.y-h.y)^2>196 and D.floors[World.floor[World.at(h.x,h.y)]]=='dock' then
      local d=World.block[World.at(h.x+h.fx*1.8,h.y+h.fy*1.8)]>=2 and 1.6 or 3
      offer(d,h.x+h.fx*d,h.y+h.fy*d,{kind='hail',label='Call the '..s.name,ship=s,x=h.x+h.fx,y=h.y+h.fy})
    end
  end)
  -- The sea lies under each deck, so the hero can fish only at the bulwark. In the small boat, the hero can climb on board and pick up goods.
  local find=G.findFocus
  -- At the wheel, only the packs offer something, as they do for the small boat.
  local bestD
  local function sail(d,x,y,item) if d<bestD then bestD,G.focus=d,item end end
  function G.findFocus()
    local h=G.hero
    find()
    if #S.list==0 and not h.boat then return end
    if h.steers or h.cross then G.focus=nil bestD=1e9 if h.steers then G.tell('sail',h,sail) end return end
    local f=G.focus
    if h.boat then
      local best=2.1
      for _,b in ipairs(G.bodies) do if b.afloat and not b.empty and #b.items>0 then local d=G.dist(b,h) if d<best then best=d G.focus={kind='body',label='Search',body=b,x=b.x,y=b.y,name=b.name} end end end
      for i=1,#S.list do
        local s=S.list[i]
        local d,u,v=S.reach(s,h.x,h.y)
        if not s.sunk and not s.away and d<best and abs(s.v)<2.4 then best=d G.focus={kind='climb',label='Climb on board',ship=s,x=s.x,y=s.y,u=u,v=v} end
      end
    elseif h.ship then
      if f and f.kind=='fish' and S.at(h.x+h.fx*1.1,h.y+h.fy*1.1) then G.focus=nil end
    end
  end
  function A.helm(f)
    local s,h=f.ship,G.hero
    if not s.mine then S.take(s) end
    S.stroll(h,S.HELM,0,function()
      S.helm(h) G.sound('equip')
      if not P.told then P.told=true G.say('The pad steers. The ship speeds up slowly.') G.say('Hold X, and the crew fires the side that shows to the enemy.') G.say('L1 and R1 fire one side. L2 and R2 change the shot.') end
    end)
  end
  function A.seachest(f)
    local s=f.ship
    G.sound('chest')
    if s.mine then G.open('seachest',s)
    elseif #s.goods==0 then G.say('The sea chest is empty.')
    else G.open('loot',{name='Sea chest',items=s.goods,t=99}) end
  end
  function A.cabin(f) G.open('cabin',f.ship) end
  function A.gangway(f) S.cross(G.hero,f.ship) end
  function A.hooks(f)
    if (f.to.foe or f.to.angry) and not P.holds(f.to) then return deny('The '..f.to.name..' is too fast for the hooks. Chain shot tears its sails.') end
    if S.board(f.ship,f.to) then G.say('The hooks fly over to the '..f.to.name..'.',good) end
  end
  function A.climb(f)
    local h=G.hero
    h.boat=nil
    S.aboard(f.ship,h,S.spot(f.ship,f.u,f.v*.8)) S.arrive(f.ship) G.sound('step')
  end
  function A.hail(f)
    local s=S.call(G.hero.x,G.hero.y)
    if not s then return deny('No open water reaches this place.') end
    G.fade=1 G.sound('horn') G.say('The '..s.name..' comes in.',good) G.focusT=0
  end
  -- The small boat of the ship. The companions have no room in it, so they come back at the next shore or on the next deck.
  function P.launch(s)
    local h=G.hero
    if #s.crew>0 and s.v>1 then return deny('The ship is too fast.') end
    S.launch(s) G.sound('splash') G.say('You sit in the small boat.')
    h.dirty=true
  end
  -- Boards close the holes. One board gives this much health.
  P.BOARD=16
  function P.mend(s)
    if s.hp>=s.max and s.burn<=0 then return deny('The hull is sound.') end
    if s.burn>0 then s.burn=0 G.sound('splash') G.say('You put out the fire.') return true end
    if G.count('board')<1 then return deny('You need boards. A saw bench makes them from logs.') end
    local n=min(5,G.count('board'),math.ceil((s.max-s.hp)/P.BOARD))
    G.take('board',n) S.mend(s,n*P.BOARD) G.sound('chop') G.train('carpentry',25)
    return true
  end
end

-- The sounds of a ship are one family. When no ship is near, a sound module that limits its memory can use their room.
function P.voices(specs,families)
  local v={
    -- A plank on the rail, a gun, a ball in the hull, small shot, a torn sail, two hulls, the end of a ship, old timber and a bow wave.
    plank={rate=11025,len=.4,loud=.6,{'body',hz=205,modes='wood',fall=.045,hard=.0014,hits={0,1,.13,.8},loose=.05},{'body',at=.02,hz=520,modes='wood',fall=.018,hard=.0006,hits={0,.7,.14,.6},vol=.5},{'air',len=.24,hz={0,900,1,1500},wide=1,env={0,0,.3,1,1,0},vol=.3}},
    cannon={rate=11025,len=1.5,loud=1.25,{'air',pass='low',hz={0,2600,.06,1300,.3,420,1,140},wide=1.1,env={0,0,.015,1,.2,.55,.5,.25,1,0}},{'knock',len=.8,hz={44,52},count=1,fall=.18,bend=.6,snap=.7,vol=.22},{'air',at=.25,len=1.2,pass='low',hz={0,520,1,160},wide=.9,grit={7,.5},env={0,0,.2,1,.6,.5,1,0},vol=.4}},
    crack={rate=11025,len=.7,loud=.95,{'body',hz=240,modes='wood',fall=.04,hard=.0005,hits={0,1,.05,.6,.11,.4},loose=.12},{'air',len=.6,hz={0,3300,1,1500},wide=1.1,grit={110,.97},env={0,0,.03,1,.3,.5,1,0},vol=.8},{'knock',len=.3,hz={74,92},count=1,fall=.06,bend=.6,snap=.4,vol=.24}},
    hail={rate=11025,len=.5,loud=.8,{'body',hz=430,modes='wood',fall=.016,hard=.0005,hits={0,1,.04,.8,.09,.9,.15,.6,.2,.7,.29,.4},loose=.1},{'air',len=.45,hz={0,3000,1,1700},wide=1,grit={90,.97},env={0,0,.05,1,.5,.6,1,0},vol=.6}},
    rip={rate=11025,len=.4,level=1.05,{'air',hz={0,900,.6,2600,.75,1500,1,3400},wide=1.6,flutter={{0,34,1,60},{0,.5,1,.8}},env={0,0,.12,.7,.6,1,.68,.35,.76,1,1,0}}},
    crash={rate=11025,len=1.2,loud=1.1,{'knock',len=.6,hz={48,58},count=1,fall=.13,bend=.6,snap=.4,vol=.22},{'body',hz=170,modes='wood',fall=.07,hard=.001,hits={0,1,.12,.6,.27,.7,.41,.4},loose=.12},{'throat',at=.08,len=.8,hz={0,42,.4,74,1,36},mouth={0,'o',.5,'a',1,'o'},rough=.6,bright=.8,env={0,0,.2,1,.7,.6,1,0},vol=.4},{'air',at=.05,len=1.1,hz={0,2300,1,1100},wide=1.1,grit={80,.98},env={0,0,.05,1,.4,.5,1,0},vol=.4}},
    sinking={rate=8000,len=2.4,loud=1,{'throat',hz={0,34,.3,58,.6,40,1,28},mouth={0,'u',.4,'o',1,'u'},long=1.5,rough=.5,breath=.5,env={0,0,.15,1,.6,.7,1,0},vol=.7},{'air',pass='low',hz={0,420,.6,700,1,260},wide=.9,env={0,0,.4,1,1,0}},{'knock',at=.7,len=1.6,hz={170,620},rate={0,12,.5,30,1,9},fall=.03,bend=1.6,env={0,.3,.5,1,1,.2},vol=.6}},
    creak={rate=11025,len=.8,loud=.4,{'throat',len=.42,hz={0,26,.5,62,1,38},mouth={0,'o',.6,'a',1,'o'},long=.9,rough=.45,bright=.9,env={0,0,.2,.8,.7,1,1,0}},{'throat',at=.44,len=.34,hz={0,44,.4,33,1,22},mouth={0,'a',1,'o'},long=.95,rough=.5,bright=.9,env={0,0,.2,1,1,0},vol=.8}},
    wave={rate=8000,len=1.6,loud=.46,{'air',hz={0,420,.35,1100,1,480},wide=1,env={0,0,.3,1,.55,.5,1,0}},{'air',at=.4,len=1.2,hz={0,2300,1,1500},wide=1.1,grit={260,.8},env={0,0,.2,1,1,0},vol=.5}}
  }
  if families then families.ship=v else for name,layers in pairs(v) do specs['ship_'..name]=layers end end
end

-- Windows and signs ----------------------------------------------------------------------
P.titles={'Sea Briar','Grey Heron','Long Road','Kind Wind','Fair Rowan','Night Otter','Old Friend','Salt Thorn'}
function P.ui(U,kit)
  local G,S,make=P.G,require 'ship',U.make
  local g=love.graphics
  local color,text,bar,hint,panel,width=kit.color,kit.text,kit.bar,kit.hint,kit.panel,kit.width
  local M,H,Models,LAND=require 'deeds',require 'hero',require 'models',require('defs').LAND
  -- At the wheel, the weapon and the shield are away. A blow or a spell brings them back.
  local look,plain,hands=H.look
  function H.look(h,mount)
    local l=look(h,mount)
    if not h.steers or h.swingT or h.casting or mount or h.mount then return l end
    if plain~=l then
      local g=h.gear
      local w,s=g.weapon,g.shield
      g.weapon,g.shield=nil,nil
      local o=H.options(h)
      g.weapon,g.shield=w,s
      o.steer=true
      plain,hands=l,Models.look('human',o)
    end
    return hands
  end
  local gold,white,dim,green,red='ffdb87','fff3ce','c7b599','aade78','ff9582'
  make.seachest=function(s) local w=make.store(s) w.title='Sea chest' return w end
  -- A small sail in the chosen colours. x is its middle and y its yard.
  local cloth={0,0,0,0,0,0,0,0}
  local function sailcard(x,y,c,mark)
    local function hex(n,k) return ('%06x'):format(shade(n,k or 1)) end
    color('2a1a16') g.rectangle('fill',x-3,y-8,6,62) color('7a5236') g.rectangle('fill',x-2,y-7,3,60)
    for i=0,3 do
      -- The lower edge is an arch, and the light falls from the left.
      local a,b=x-34+17*i,x-34+17*(i+1)
      local function low(p) local v=(p-x)/34 return y+48-9*(1-v*v)+3*v end
      cloth[1],cloth[2],cloth[3],cloth[4],cloth[5],cloth[6],cloth[7],cloth[8]=a+3-i*.5,y+3,b+2.5-i*.5,y+3,b,low(b),a,low(a)
      color(hex((i==0 or i==3) and c[3] or c[2],1-.07*i)) g.polygon('fill',cloth)
    end
    color(hex(c[4]))
    if mark=='knot' then
      g.setLineWidth(3) g.circle('line',x,y+22,8) g.setLineWidth(1)
      for k=0,2 do local a=k*2*pi/3-.4 g.polygon('fill',x+cos(a-.3)*8,y+22+sin(a-.3)*8,x+cos(a+.3)*8,y+22+sin(a+.3)*8,x+cos(a+.2)*15,y+22+sin(a+.2)*15) end
    elseif mark=='skull' then
      g.ellipse('fill',x,y+21,9,8) g.rectangle('fill',x-5,y+25,10,8)
      for k=-1,1 do g.polygon('fill',x+k*6-2.5,y+15,x+k*6+2.5,y+15,x+k*7.4,y+6+abs(k)*2) end
      color('1a1420') g.ellipse('fill',x-3.6,y+21,2.4,2.8) g.ellipse('fill',x+3.6,y+21,2.4,2.8)
    end
    color('2a1a16') g.rectangle('fill',x-38,y-1,76,5) color('8a5c38') g.rectangle('fill',x-37,y,74,2)
  end
  make.cabin=function(s)
    local w={title=function() return s.name end,width=290,height=150,split=.46}
    -- A ship that the hero won keeps its old sails until the hero chooses other ones.
    local first=P.styleOf(s)=='own' and 1 or 0
    local function sails()
      local n=s.sail or first
      if n>0 then return P.sails[n] end
      local q=P.styles[P.styleOf(s)]
      return {'The old sails',q.sail,q.sail2,q.ink}
    end
    w.draw=function()
      w.draw,w.frame=nil,w.draw
      U.drawWindow(w)
      w.draw=w.frame
      local r=w.list and w.list[w.sel or 1]
      if r and r.id=='sail' then sailcard(floor((U.w-290)/2)+216,floor((U.h-150)/2)+66,sails(),P.styles[P.styleOf(s)].mark) end
    end
    w.status=function() return 'Hull '..math.ceil(s.hp)..'/'..s.max end
    w.rows=function()
      local l={{text='Rest in the bunk',id='rest',lines={{'Rest in the bunk',white},{'Sleep, and save the realm.'}}},
        {text=s.burn>0 and 'Put out the fire' or 'Mend the hull',right=s.burn<=0 and G.count('board')..' boards' or nil,rc=G.count('board')>0 and green or dim,id='mend',c=s.burn>0 and red or nil,lines={{'Mend the hull',white},{'One board gives '..P.BOARD..' health and helps to close the holes.'}}},
        {text='Sail',right=sails()[1],rc=gold,id='sail',lines={{'The colour of the sails',white},{'Left and right change it.'}}},
        {text='Name',right=s.name,rc=gold,id='name',lines={{'The name of the ship',white},{'Left and right change it.'}}}}
      if not s.plank and not s.lash then l[5]={text='Lower the small boat',id='boat',lines={{'Lower the small boat',white},{'You leave the ship. It waits here for you.'}}} end
      return l
    end
    w.detail=function(r) return r.lines end
    w.hints=function(r) return (r.id=='sail' or r.id=='name') and {{'a','Next'},{'b','Close'}} or {{'a','Select'},{'b','Close'}} end
    w.side=function(d,r)
      if r.id=='sail' then
        local n=((s.sail or first)-first+d)%(#P.sails+1-first)+first
        s.sail=n>0 and n or nil
      elseif r.id=='name' then
        local at=0
        for i,n in ipairs(P.titles) do if n==s.name then at=i end end
        s.name=P.titles[(at-1+d)%#P.titles+1]
      end
    end
    w.act=function(r,b)
      if b~='a' then return end
      if r.id=='rest' then
        if s.burn>0 or rival(S,s,24) then G.say(s.burn>0 and 'You cannot rest while the ship burns.' or 'You cannot rest with an enemy ship near.',red) G.sound('deny') return end
        M.sleep() return 'close'
      elseif r.id=='mend' then P.mend(s)
      elseif r.id=='boat' then P.launch(s) return 'close'
      else w.side(1,r) G.sound('move') end
    end
    return w
  end
  -- The arch knows the ship of the hero.
  local arches=make.arches
  make.arches=function(...)
    local w=arches(...)
    local rows,act=w.rows,w.act
    w.rows=function(...)
      local l=rows(...)
      if G.hero.y>=LAND then return l end
      -- The ships come after the wild bloom of the night.
      local at=l[1] and l[1].wild and 2 or 1
      for i=#S.list,1,-1 do
        local s=S.list[i]
        if s.mine and not s.sunk then table.insert(l,at,{text=s.name,c=green,ship=s,lines={{s.name,green},{s.back and 'Your ship waits at sea. The arch opens on its deck.' or 'The arch opens on the deck of your ship.'}}}) end
      end
      return l
    end
    w.act=function(r,b,...)
      if not r.ship then return act(r,b,...) end
      if b=='a' then S.embark(r.ship) return 'close' end
    end
    return w
  end
  -- The map shows the ship of the hero.
  local open
  local map,goals=make.map,U.goals
  make.map=function(...)
    local w=map(...)
    local draw=w.draw
    w.draw=function(...) open=true draw(...) open=nil end
    return w
  end
  function U.goals(...)
    local l=goals(...)
    if open then for i=1,#S.list do local s=S.list[i] if s.mine and not s.sunk and G.hero.ship~=s then l[#l+1]={x=s.x,y=s.y,name=s.name,c='aade78'} end end end
    return l
  end
  -- A small hull that points along its heading. k is half of its length.
  local shape={0,0,0,0,0,0,0,0,0,0,0,0}
  local outline={1,0,.45,.36,-.85,.3,-1,0,-.85,-.3,.45,-.36}
  local function hull(x,y,k,c,s,a)
    for i=1,11,2 do shape[i],shape[i+1]=x+(outline[i]*c-outline[i+1]*s)*k,y+(outline[i]*s+outline[i+1]*c)*k*a end
    g.polygon('fill',shape)
  end
  local function radar(h)
    local x0,y0=U.w-36,36
    for i=1,#S.list do
      local s=S.list[i]
      if not s.sunk then
        local dx,dy=s.x-h.x,s.y-h.y
        local u,v=(dx-dy)*.725,(dx+dy)*.725
        if u*u+v*v<23*23 then
          local c,n=(s.fx-s.fy)*.707,(s.fx+s.fy)*.707
          g.setColor(.04,.02,.07,1) hull(x0+u,y0+v,5.4,c,n,1)
          color(s.mine and 'aade78' or (s.foe or s.angry) and 'ff6a5a' or 'fff3ce') hull(x0+u,y0+v,4,c,n,1)
        end
      end
    end
  end
  -- The board at the wheel covers the slots for the items: the hull from above, its cannons and its health.
  local function wheel(s)
    local w,h=92,48
    local x,y=U.w-w-4,U.h-h-4
    panel(x,y,w,h)
    -- The shot that the crew loads. It shines for a moment after a change.
    text(S.shots[s.shot].name,x+w/2,y+3,G.time-(P.shotT or -9)<1.2 and 'fff3ce' or gold,'c')
    hint('l2','',x+4,y+4) hint('r2','',x+w-8-width(U.key('r2')),y+4)
    local cx,cy=x+w/2,y+29
    color('3a2618') hull(cx,cy,14,0,-1,1.0)
    color(s.hp<s.max*.3 and 'd8543c' or 'b07c48') hull(cx,cy,12.4,0,-1,1)
    local first,last=S.gunsOf(s)
    for side=-1,1,2 do
      local ready=max(0,1-s.load[side]/S.RELOAD)
      for i=first,last do
        local py=cy+5-(i-first)*3.4
        g.setColor(.05,.03,.08,.8) g.rectangle('fill',cx-side*7-(side>0 and 9 or 0),py,9,2)
        color(ready>=1 and gold or '8a6a4a') g.rectangle('fill',cx-side*7-(side>0 and 9*ready or 0),py,9*ready,2)
      end
    end
    hint('l1','',x+4,y+23) local k=width(U.key('r1'))+4 hint('r1','',x+w-4-k,y+23)
    bar(x+6,y+h-9,w-12,2,s.hp/s.max,s.burn>0 and 'ff8a3a' or '78b64a')
    bar(x+6,y+h-5,w-12,2,s.rig,s.rig<S.BROKEN and 'c93027' or 'e8dcb8')
    local q=not s.lash and S.beside(s)
    if s.moored then return end
    local label=q and (q.foe or q.angry) and 'Throw the hooks' or G.focus and G.focus.label or s.berth and 'Moor the ship' or 'Leave the wheel'
    hint('a',label,U.w-10-width(label)-width(U.key('a'))-4,y-13)
  end
  -- The enemy ship has a bar at the top, as a lord has.
  local function enemy(h)
    if G.boss or G.target and G.target.def.lord then return end
    local t=rival(S,h.ship or h,15)
    if not t or not (h.ship or h.boat) then return end
    local w=min(140,U.w-190)
    bar((U.w-w)/2+15,25,w,4,t.hp/t.max,t.burn>0 and 'ff8a3a' or 'c93027')
    -- The second line shows the sails. Below the limit, the hooks hold.
    bar((U.w-w)/2+15,31,w,2,t.rig,t.rig<S.BROKEN and '65e0ff' or 'e8dcb8')
    text(t.name,U.w/2+15,13,'ff9582','c')
  end
  -- The name of the ship shows for a time when the hero comes on board.
  local seen,seenT
  local hud=U.hud
  function U.hud(...)
    hud(...)
    if #S.list==0 then seen=nil return end
    local h=G.hero
    radar(h) enemy(h)
    if h.steers and h.ship then wheel(h.ship) end
    if h.ship~=seen then seen,seenT=h.ship,G.time end
    local t=seen and G.time-seenT or 9
    if t<3 and not G.whereT then g.push() g.scale(2) text(seen.name,U.w/4,27,'ffe8a0','c',min(1,3-t,t*2)) g.pop() end
  end
end

-- Scenes for the measurement of the speed ----------------------------------------------------
function P.trial(T)
  local S,G=require 'ship',P.G
  -- Put the hero at the wheel of a ship.
  local function launch(x,y,a)
    local h=T.go(413.5,399.5)
    T.alone()
    local s=S.new('own',x,y,{a=a,mine=true})
    S.aboard(s,h,S.HELM,0) S.helm(h)
    G.jump=true
    return s
  end
  T.scene('ships','3 burning ships with all cannons and 8 sailors, at night in a storm',function()
    local s=launch(396,470,0)
    T.hour(23) T.weather 'storm'
    local list={s}
    for i=0,1 do
      list[i+2]=S.new(i==0 and 'pirate' or 'royal',393+i*7,463+i*3,{a=i,angry=i==1,crew={'bandit','bandit','bandit','bandit'}})
      S.course(list[i+2],'circle',s)
    end
    return function(t)
      -- No ship sinks, and each cannon fires when it is loaded.
      for _,q in ipairs(list) do q.hp,q.burn=q.max*.5,.8 S.fire(q,1) S.fire(q,-1) end
      T.walk(floor(t/4)%8)
    end
  end)
  T.scene('voyage','a voyage with a crew along the coast of Gull Shore',function()
    local s=launch(426,386,pi/2)
    T.hour(12) T.weather 'clear'
    for i=1,4 do S.hire(s,'bandit',i+1) end
    for _,m in ipairs(s.crew) do m.side='ally' end
    local way,k,on={{426,386},{421,414},{408,432},{396,446}},2,1
    return function()
      local x,y=way[k][1]-s.x,way[k][2]-s.y
      if x*x+y*y<30 then if not way[k+on] then on=-on end k=k+on end
      s.wx,s.wy=S.steer(s,x,y)
    end
  end)
end
return P
