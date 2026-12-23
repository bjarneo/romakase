-- Medusa: a proud woman in the robe of an old temple, with bronze scales on her arms, bronze wings, a bow, and nine living snakes
-- in place of hair. Each snake moves in its own time, until all of them stop and point at the foe.
-- Movements: gaze is the look that turns a hero to stone. Its light comes at the blow, and the snakes stop at a third of the way to it.
-- shot sends one arrow and volley sends three from the air, at the parts in the field beats of the body plan. hide is for the moment in
-- which she sees her own image. sit is a pose that stays, on a step of her temple that is 9 units of the figure high and ends behind her feet.
local sin,cos,pi,max,min,abs,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt
local TAU=2*pi
local HIP,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,BOW=1,3,4,6,8,10,12,14,16,19
local SKIRT,EYE,LIP,STAR,WIRE,ARROW,ORB,FINGER,SNAKE,WING=24,40,42,44,46,47,48,50,64,100
local COLS,SNAKES=8,9
local beats={.4,.56,.72}

return function(M,B,K)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond
  local joint,aim,spot,stretch,Z,V=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z,Rig.weave
  local Wings=require 'wings'
  local also,keep=K.also,K.keep
  -- The snakes: the root on the head, the way out, high for a snake that rises, the length, the speed, and the moment of the fall at
  -- which it dies.
  local snakes={
    {1.7,1.3,2.8,.75,.55,true,1,3,.88},{1.7,-1.3,2.8,.7,-.6,true,.94,4,.8},{-.3,0,3.5,.1,.1,true,1.2,2,.93},
    {.1,2.5,1.9,.25,1,true,1,3,.84},{.1,-2.5,1.9,.2,-1,true,1.04,4,.9},{-.6,2.6,0,.1,1,false,1,4,.76},{-.6,-2.6,0,.1,-1,false,1,3,.87},
    {-2.3,1.2,1.2,-.9,.6,true,1.1,2,.72},{-2.3,-1.2,1.2,-.9,-.6,true,1.04,3,.79}}
  -- The way of a snake in three links: out from the head, up, and out again with the head level. A low snake hangs down and looks up.
  local rising={{.75,.8},{.05,1},{1,-.05}}
  local hanging={{1,-.25},{.35,-1},{.95,.35}}
  local function draw(s,o,m)
    local arm=m.arm
    local skin,pale=o.skin or 0xaebf94,o.pale or 0xc6d2a8
    local robe,robe2,wine,trim=o.robe or 0xf0e8d8,0xe2d6c0,o.sash or 0x8c2c48,o.trim or 0x2f7d7c
    local bronze,bronze2,gold,shine=0xc98840,0x9a5c2a,0xe8b048,0xffe08a
    local green,green2,belly=o.snake or 0x57a04c,o.snake2 or 0x2f7f62,0xe0dc8c
    local ink=0x1a1026
    -- Sandals. The robe covers the rest of the legs.
    for i=0,1 do
      bond(s,SHIN+i,0,0,-1,FOOT+i,0,0,.4,1.7,1.25,skin)
      s.node=FOOT+i egg(s,1.4,0,-.5,2.7,1.35,1.1,skin) egg(s,1.6,0,-1.2,2.8,1.5,.6,gold)
    end
    -- The robe: eight long panels. The one in front is a band with a row of diamonds.
    local fold=V.fold2+V.top
    local cols={wine,robe,robe2,robe,robe2,robe,robe2,robe}
    for i=0,COLS-1 do
      local a,b=(i-.5)*TAU/COLS,(i+.5)*TAU/COLS
      local j=(i+1)%COLS
      local c,edge=cols[i+1],i==0 and gold or trim
      local w=i==0 and V.motif+V.left+V.right or V.fold2
      Rig.cloth(s,{cos(a)*3.1,sin(a)*3.7,2.6,HIP},{cos(b)*3.1,sin(b)*3.7,2.6,HIP},{0,0,0,SKIRT+j},{0,0,0,SKIRT+i},c,i==0 and w or fold,edge,i==0 and .2 or 0)
      Rig.cloth(s,{0,0,0,SKIRT+i},{0,0,0,SKIRT+j},{0,0,0,SKIRT+COLS+j},{0,0,0,SKIRT+COLS+i},c,w+V.wide,edge,i==0 and .2 or 0)
    end
    -- The waist, the belt with a snake of gold, and the breast.
    bond(s,HIP,0,0,2.4,CHEST,-.1,0,-4.6,3,2.8,robe)
    s.node=HIP egg(s,.1,0,3,3.35,3.95,.95,gold) ball(s,3.2,0,3,1.2,shine) dot(s,4,0,3,0xc02c40,1.6,3,3)
    s.node=CHEST
    egg(s,-.2,0,-2.7,3,4.2,3.7,robe)
    for d=-1,1,2 do egg(s,1.7,d*1.75,-3,1.9,2,2,robe) end
    limb(s,2.9,-2.6,-5.4,2.4,2.9,.4,.75,.85,wine) limb(s,-2.6,-2.6,-5.2,-1.8,2.9,.5,.8,.85,wine)
    egg(s,.2,0,.5,2.5,3.5,.9,gold) egg(s,2.2,0,-.4,.9,1.2,1.1,shine)
    bond(s,CHEST,0,0,.8,HEAD,-.2,0,-2.4,1.35,1.25,skin)
    for d=-1,1,2 do ball(s,.4,d*4.1,.6,1.1,shine) end
    -- The arms: skin above, and scales of bronze from the elbow to the claws.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i ball(s,.1,0,0,1.95,skin) limb(s,arm*.5,0,0,arm*.68,0,0,1.8,1.75,gold)
      bond(s,ARM+i,.3,0,0,FORE+i,0,0,0,1.65,1.4,skin)
      s.node=FORE+i
      for j=0,3 do limb(s,arm*(.02+j*.24),0,0,arm*(.2+j*.24),0,0,1.75-j*.1,1.35-j*.08,K.finish(j%2==0 and bronze or bronze2,'gold')) end
      for j=0,2 do bond(s,FORE+i,arm+.7,(j-1)*.75,0,FINGER+i*4+j,0,0,0,.7,.22,j==1 and shine or gold) end
      bond(s,FORE+i,arm+.2,-d*.9,0,FINGER+i*4+3,0,0,0,.7,.25,gold)
    end
    -- The face.
    s.node=HEAD
    egg(s,-.1,0,.5,3.1,2.85,3.3,skin) egg(s,1.1,0,-1.5,1.9,1.9,1.8,skin)
    for d=-1,1,2 do egg(s,1.8,d*1.5,-.7,1.3,1.1,1.1,pale) end
    limb(s,2.8,0,1.1,3.35,0,-.5,.5,.62,pale)
    for d=-1,1,2 do limb(s,3.05,d*.5,.95,2.1,d*2.5,1.6,.42,.3,ink) end
    limb(s,2.7,-1.6,2.5,2.7,1.6,2.5,.65,.65,gold) for d=-1,1,2 do limb(s,2.7,d*1.6,2.5,.4,d*2.9,2.3,.65,.6,gold) end
    egg(s,3.3,0,2.7,.7,.8,.95,0xc02c40)
    egg(s,-1.1,0,1.5,2.9,3,3.1,green2)
    s.node=LIP egg(s,0,0,0,.6,1,1,0x5a1428) dot(s,.4,.55,.55,0xfff4dc,2,1,2) dot(s,.4,-.55,.55,0xfff4dc,2,1,2)
    s.node=LIP+1 limb(s,0,-.6,0,0,.6,0,.42,.42,0x7a2338)
    -- The eyes, and the star of light that stands before each of them in a gaze.
    for i=0,1 do
      s.node=EYE+i egg(s,0,0,0,.6,.95,.6,0xf2ffd8,true) dot(s,.4,0,0,0x2c6a4a,2,1,2)
      s.node=STAR+i egg(s,0,0,0,1.7,.5,.5,0xd8ff9a,true) egg(s,0,0,0,.5,2.4,.5,0xf6ffe0,true)
    end
    -- The snakes. The links of one snake share a number, so no ink divides them.
    for i=1,SNAKES do
      local q,n=snakes[i],SNAKE+(i-1)*4
      local c,c2=i%2==1 and green or green2,i%2==1 and 0x7cc25e or 0x4fa27a
      s.n=60+i*4
      local id=s.n
      bond(s,HEAD,q[1],q[2],q[3],n,0,0,0,1.3,1.15,c) s.n=id bond(s,n,0,0,0,n+1,0,0,0,1.15,1,c) s.n=id bond(s,n+1,0,0,0,n+2,0,0,0,1,.8,c)
      s.node=n+2 egg(s,.5,0,.1,1.5,1.65,1.15,c2) egg(s,1.9,0,-.1,1.7,1.05,.85,i<6 and belly or c2)
      for d=-1,1,2 do dot(s,1.3,d*1.1,.75,0xffe23a,1.5,1,1) end
      if i<6 then s.node=n+3 limb(s,0,0,0,1.7,0,0,.32,.24,0xe0344a,true) end
    end
    -- The wings of bronze. The feathers shine like metal.
    local first,from=#s.eggs+1,#s.limbs+1
    Wings.build(s,{wings=o.wingc or 0xd89a4c,wingKind='feather',wingBone=o.bone or 0xe8b048,wingSpan=o.span or 1.06,k=o.k},{n=WING,fingers=3,at=CHEST,x=-2.4,y=1.8,z=-.6,hip=HIP,hx=-2,hy=1.4,hz=2})
    for i=first,#s.eggs do s.eggs[i].a=s.eggs[i].a+Rig.finish.gold end
    for i=from,#s.limbs do s.limbs[i].a=s.limbs[i].a+Rig.finish.gold end
    -- The bow: two long horns with the heads of snakes, on a grip of leather.
    s.node=BOW
    limb(s,0,0,-1.8,0,0,1.8,.85,.85,0x5a2a24)
    for d=-1,1,2 do
      limb(s,0,0,d*1.8,1.9,0,d*6.4,.95,.95,bronze) limb(s,1.9,0,d*6.4,.4,0,d*10.6,.95,.7,bronze) limb(s,.4,0,d*10.6,-1.8,0,d*12.8,.7,.5,gold)
      limb(s,-1.8,0,d*12.8,-.4,0,d*14,.85,.5,shine) egg(s,.1,0,d*2.4,1.1,1.1,.6,shine)
      bond(s,BOW,-1.8,0,d*12.6,WIRE,0,0,0,.24,.24,0xf4ead0)
    end
    -- A drawn string lies 15 units behind the grip, so the head of the arrow still shows before the hand.
    s.node=ARROW limb(s,-1,0,0,18.6,0,0,.42,.42,0x8a5a34) limb(s,18.2,0,0,22.6,0,0,1.15,.1,shine,true) limb(s,-1.6,0,0,1.6,0,0,.95,.5,0x7fd86a)
    s.m.lamps={{HEAD,4,0,0,46,{222,255,190}}}
    s.node=ORB ball(s,0,0,0,1,0xb4ff8a,true) ball(s,.4,.3,.5,.62,0xf4ffe0,true)
  end
  local function place(s,p,C,D)
    local m=s.m
    local G=B.GROUND
    local arm=m.arm
    local step,clock,gait=TAU*p.step,TAU*p.time,min(1,p.pace)*(1-p.fall)
    local fall=p.fall
    -- The robe hangs over the knees and the ankles, and the train follows behind.
    local hx,hy,hz=B.where(HIP)
    local lx,ly,lz=B.where(SHIN) local rx,ry,rz=B.where(SHIN+1)
    local fx,fy,fz=B.where(FOOT) local gx,gy,gz=B.where(FOOT+1)
    local kz=max(1.6,hz*.47)
    local high=max(lz,rz)
    -- A body on the ground bends its knees more, so the robe needs more room there.
    local knee=2.3+1.3*ease(fall*3)
    K.clear() K.part(lx,ly,knee) K.part(rx,ry,knee) K.part((lx+hx)/2,(ly+hy)/2,2.6) K.part((rx+hx)/2,(ry+hy)/2,2.6)
    -- A foot that goes up behind her stays below the cloth.
    if fz>3 then K.part(fx-.5,fy,1.9*min(1,(fz-3)/3)) end
    if gz>3 then K.part(gx-.5,gy,1.9*min(1,(gz-3)/3)) end
    if high<kz+1 then K.part((lx+fx)/2,(ly+fy)/2,1.8) K.part((rx+gx)/2,(ry+gy)/2,1.8) end
    local flow=C[W.puff]
    K.ring(SKIRT,COLS,hx-.2,hy,kz,4.1+1.2*flow,4.7+1.4*flow,.3*gait,step*2,.25*gait,fall>0 and .8 or nil)
    if high>kz+.5 then for i=0,COLS-1 do local u=cos((i-.5)*TAU/COLS) if u>0 then B.shift(SKIRT+i,0,0,0,(high+1.4-kz)*u) end end end
    K.clear() K.part(fx-.4,fy,1.9) K.part(gx-.4,gy,1.9)
    local mx=(fx+gx)/2*.5+hx*.5
    K.ring(SKIRT+COLS,COLS,mx-.3,(fy+gy)/2,fall>0 and .6 or max(1.1,min(fz,gz)-.4),4.4+2.6*flow,5.2+2.8*flow,1.2+1.4*gait,step*2+1,.5*gait+.12,.7)
    -- The face.
    local lid,jaw,flare=keep(C[W.lid],0,1),max(0,C[W.jaw]),max(0,C[W.flare])
    for i=0,1 do
      local d=1-2*i
      spot(EYE+i,HEAD,2.75,d*1.35,.55)
      stretch(EYE+i,1+.3*flare,1+.45*flare,max(.12,1-lid)+.9*flare)
      Z[EYE+i]=lid>.85 and 0 or 1
      K.flat(STAR+i,EYE+i,.6,0,0,.6)
      Z[STAR+i]=flare>.08 and Z[EYE+i] or 0
      -- Her eyes have a weak light, and the gaze lights the ground before her.
      s.fire=max(.28*(1-lid),min(1.5,flare))*(1-ease((fall-.55)/.2))
      stretch(STAR+i,flare,flare,1)
    end
    spot(LIP,HEAD,2.85,0,-1.95-.35*jaw) stretch(LIP,1,.7+.5*jaw,.3+1.15*jaw) Z[LIP]=jaw>.06 and 1 or 0
    spot(LIP+1,HEAD,2.95,0,-1.75) Z[LIP+1]=jaw>.06 and 0 or 1
    -- The fingers.
    for i=0,1 do
      local d=1-2*i
      local close=keep(i==0 and .9+C[W.palm] or .45+C[W.fist],-.3,1)
      for j=0,2 do spot(FINGER+i*4+j,FORE+i,arm+4.2-2*close,(j-1)*(1.7-.8*close),-2*close) end
      spot(FINGER+i*4+3,FORE+i,arm+2.4-.4*close,-d*(2.6-1.3*close),-1.6*close)
    end
    -- The bow stands in the left hand. While she needs both hands it hangs on the back, and it gets small on the way.
    local stow=C[W.stow]
    local x,y,z=B.where(HAND)
    joint(BOW,0,x,y,z,C[W.sa],C[W.sb],C[W.sc])
    if stow>0 then
      if stow>.5 then joint(BOW,CHEST,-4.4,0,-3,0,-.2,.55) end
      local k=abs(2*min(1,stow)-1)
      stretch(BOW,k,k,k) Z[BOW]=k
    elseif fall==0 then B.above(BOW,13.4*max(.2,abs(cos(C[W.sb])*cos(C[W.sc])))) end
    if fall>.1 then
      -- The bow falls out of the hand and lies beside her.
      local a=ease((fall-.12)/.2)
      local x,y,z=B.where(BOW,G)
      joint(BOW,G,x+(4-x)*a,y+(17-y)*a,z+(1.2-z)*a,C[W.sa]+(.4-C[W.sa])*a,C[W.sb]-.1*a,C[W.sc]+(1.5-C[W.sc])*a)
    end
    -- The string follows the right hand until the shot.
    local pull=C[W.pull]
    if p.act=='shot' and B.landed() then pull=0 end
    spot(WIRE,BOW,-1.8,0,0)
    Z[ARROW]=0
    if pull>.02 and stow<=0 then
      local ax,ay,az=B.where(FINGER+5)
      local bx,by,bz=B.where(WIRE)
      local k=min(1,pull)
      ax,ay,az=bx+(ax-bx)*k,by+(ay-by)*k,bz+(az-bz)*k
      spot(WIRE,0,ax,ay,az)
      bx,by,bz=B.where(BOW)
      if pull>.12 then aim(ARROW,0,ax,ay,az,bx-ax,by-ay,bz+.6-az) Z[ARROW]=1 end
    elseif Z[BOW]<.4 then Z[WIRE]=0 end
    -- A light in the hand that casts.
    local orb=C[W.jar]
    spot(ORB,FORE+1,arm+3.6,0,-1.4) stretch(ORB,orb*2.3,orb*2.3,orb*2.3) Z[ORB]=orb>.1 and 1 or 0
    -- The wings follow the breath and the steps, and they stand half open against a foe.
    local rage=(p.anger or 0)*(1-fall)
    local slow=sin(clock)
    for i=0,1 do
      local wide=max(.05+.02*slow+gait*(.07+.03*sin(step*2)),.46*rage*(1-.4*gait))
      local rise,late=.1*slow*.4+.22*rage+gait*.06*sin(step*2),.06*slow+.16*rage
      local w=keep(C[W.wing],0,1)
      wide=wide+(1-wide)*w
      rise=rise+(.32-rise)*w+C[W.flap]*.8
      late=late+(.24-late)*w+D[W.flap]*1.05-.2*C[W.flap]
      if w>.5 then late=late+.03*sin(clock*3+i) end
      local ahead,cup=.12*w+C[W.sail]*.95,max(0,C[W.sail])*.4
      if fall>0 then
        local a=ease(fall/.3)
        wide,rise,late,ahead,cup=wide+(.9-wide)*a,rise+(.12-rise)*a,late+(-.1-late)*a,ahead+(.2-ahead)*a,cup*(1-a)
      end
      Wings.place(m.wing,i,wide,rise,late,ahead,cup,true,(.16+.7*max(0,C[W.lean]))*wide*(1-fall))
    end
    -- The snakes. stare turns them to the foe and stops them, a number above 1 stretches them to a bite, and one below 0 lays them back.
    -- lift lets them stand straight up.
    local stare,up=C[W.stare],keep(C[W.lift],0,1)
    local fwd,back,reach=keep(stare,0,1),keep(-stare,0,1),max(0,stare-1)
    local vx=keep((D[W.lean]-C[W.lean]+D[W.nod]-C[W.nod]+C[W.pitch]*.2)*1.6+(D[W.fore]-C[W.fore])*.07,-.8,.8)-.16*gait
    local vy=keep((D[W.turn]-C[W.turn]+D[W.gaze]-C[W.gaze])*1.5,-.7,.7)
    local vz=keep((D[W.hip]-C[W.hip])*.12,-.5,.5)
    local wild=1+.8*(p.anger or 0)
    if fall>0 then wild=1.9 end
    for i=1,SNAKES do
      local q,n=snakes[i],SNAKE+(i-1)*4
      local limp=fall>0 and ease((fall-q[9])/.045) or 0
      local r,ph=clock*q[8]*.25,i*2.4
      if fall>0 then r=TAU*fall*3.4*(1+q[8]*.12) end
      -- The clock of a figure stands still in a movement, so the movement moves the snakes then.
      local r2,k=p.act and p.u<1 and fall==0 and TAU*p.u*(1.2+.25*q[8]),keep(p.k,0,1)
      local x,y,z=q[1],q[2],q[3]
      local len=3.1*q[7]*(1+.85*reach)
      local calm=(1-fwd*.97)*(1-limp)*(1-.6*up)
      local dx,dy,dz
      for j=0,2 do
        local g=j/2
        local w1,w2=sin(r+ph-j*1.5),cos(r+ph*1.7-j*1.3)
        if r2 then w1,w2=w1+(sin(r2+ph-j*1.5)-w1)*k,w2+(cos(r2+ph*1.7-j*1.3)-w2)*k end
        w1,w2=w1*.75*wild*calm*(.5+.5*g),w2*.4*wild*calm*(.5+.5*g)
        local way=(q[6] and rising or hanging)[j+1]
        local h,v=way[1],way[2]
        dx,dy,dz=q[4]*h+(j==2 and .35 or 0)-q[5]*w1*.7+vx*(1+g),q[5]*h*(j==2 and .8 or 1)+q[4]*w1+(abs(q[4])<.3 and w1*.6 or 0)+vy*(1+g),v+w2+vz*(1+g)
        if fwd>0 then
          local o=1-g
          local a,b,c=.4+.8*g,q[5]*.95*o,(q[6] and .75 or -.2)*o
          dx,dy,dz=dx+(a-dx)*fwd,dy+(b-dy)*fwd,dz+(c-dz)*fwd
        end
        if back>0 then dx,dy,dz=dx+(-1-dx)*back,dy+(q[5]*.5+w1*.4-dy)*back,dz+((q[6] and .25 or -.2)*(1-g)+w2*.3-dz)*back end
        if up>0 then dx,dy,dz=dx+(.05-dx)*up,dy+(q[5]*.32*(1-g)+w1*.35-dy)*up,dz+(1-dz)*up end
        local l=len/max(.2,sqrt(dx*dx+dy*dy+dz*dz))
        x,y,z=x+dx*l,y+dy*l,z+dz*l
        if j<2 then spot(n+j,HEAD,x,y,z) else aim(n+2,HEAD,x,y,z,dx,dy,dz) end
      end
      -- In comb, the snake at the right side comes to the hand.
      local pet=i==5 and keep(C[W.point],0,1) or 0
      if pet>0 then
        local a,b,c=B.where(FINGER+5,HEAD)
        aim(n+2,HEAD,x+(a-x)*pet,y+(b+.6-y)*pet,z+(c+1-z)*pet,dx,dy-.4*pet,dz)
      end
      if fall>0 or fwd<1 then
        -- A dead snake lies on the ground.
        for j=0,2 do
          if limp>0 then local a,b,c=B.where(n+j,G) K.toward(n+j,limp,a,b,.95) end
          if fall>0 then B.above(n+j,.95) end
        end
      end
      local tongue=(sin(r*3+i*1.9)>.35 or fwd>.7) and limp==0
      if i<6 then spot(n+3,n+2,3.3,0,-.1) Z[n+3]=tongue and 1 or 0 end
    end
  end
  local base={hip=-.3,left=.7,yaw=-.06,lean=-.07,turn=-.08,nod=.02,gaze=.04,r={-1.42,.8,-1.5,.55},l={-1.18,.9,1.75,.25},shield={.3,.12,.04},fl={1,.1},fr={-.6,.9,.12},fist=.35}
  local function moves(o)
    -- She walks slowly and upright. The hips sway, and the head stays still.
    local function pace(hip,side,arm) return {hip=hip,left=.9*side,roll=-.02*side,side=.05*side,cock=-.04*side,yaw=.1*arm,turn=-.12*arm,gaze=.08*arm,lean=.0,nod=.03,r={-1.36+.3*arm,.88,-1.5,.25},l={-1.2-.12*arm,.9,1.75,.25},shield={.2-.1*arm,.16,.04},fist=.1} end
    local function rush(hip,side,arm) return {hip=hip,left=.5*side,roll=-.03*side,yaw=.12*arm,turn=-.14*arm,lean=.3,nod=-.16,stare=.35,puff=.1,wing=.12,r={-1.1+.55*arm,.8,-1.6,.4},l={-1.3-.2*arm,.92,1.9,.3},shield={.1,.5,.1},fist=-.2} end
    local seated={hip=-7,fore=-1.4,left=0,lean=.12,turn=-.16,nod=.05,gaze=.1,r={-.05,.5,-.55,.35},l={-1.05,.72,1.1,.2},stow=1,fist=.3,palm=-.3,fl={6.6,.5,-.05},fr={8.4,.2,-.1}}
    local shy={hip=-2.4,fore=-1.6,lean=.12,turn=.5,yaw=.2,side=.06,nod=.3,gaze=.42,lid=1,stare=-.95,stow=1,wing=.42,sail=.5,flap=.1,palm=-.9,fist=-.5,r={.92,.56,-.12,.9},l={1,.56,.3,.9},fl={1.4,.3},fr={-3.4,.8,.3}}
    local aimed={hip=-.8,turn=-.95,yaw=-.5,lean=-.04,gaze=.62,nod=0,stare=.55,brow=1,r={.62,.27,-.02,1},l={.1,.64,3.5,.25},shield={0,.02,.14},pull=1,fist=.55,fl={3.4,.2},fr={-3,1.2}}
    local open={hip=.6,fore=.6,lean=0,nod=-.08,stare=1.1,flare=1.1,wing=1,flap=.22,jaw=.15,r={-.78,.86,-2.3,.6},l={-.78,.94,2.4,.6},fl={1.6,.2},fr={-1.6,.8,.1},puff=.15}
    local loosed=also(aimed,{pull=0,r={.35,.42,-1.3,1},fist=-.5,stare=.8,turn=-1.02})
    local float={pz=6.4,hip=.4,wing=1,fl={-1,.1,.7,0},fr={-3.4,.4,.95,.6},puff=.5}
    local function hover(flap,t) return also(also(t,float),{flap=flap,pz=6.4+1.3*-flap}) end
    return {
      rest={{0,{}},{.2,{hip=-.5,lean=-.05}},{.34,{gaze=.3,cock=.05,nod=-.02}},{.48,{gaze=.32,cock=.05,hip=-.5}},{.6,{gaze=-.1}},{.7,{lid=.1}},{.73,{lid=1}},{.77,{gaze=-.22}},{.9,{gaze=-.2,cock=-.05,hip=-.5}}},
      alert={{hip=-1.6,fore=.4,left=0,lean=.12,nod=-.05,stare=.42,puff=.1,r={-.5,.62,-1.5,.5},l={-.7,.85,1.7,.35},shield={.1,.3,.12},fist=-.25,fl={2.8,.3},fr={-2.4,1.1}}},
      walk={{0,pace(-.5,0,-1)},{1/4,pace(.2,1,0)},{2/4,pace(-.5,0,1)},{3/4,pace(.2,-1,0)}},
      run={{0,rush(-1.2,0,-1)},{1/4,rush(.2,1,0)},{2/4,rush(-1.2,0,1)},{3/4,rush(.2,-1,0)}},
      -- A cut with the claws, and a bite with all snakes.
      blow={{
        {hip=-.4,fore=-1.2,lean=-.12,turn=-.7,yaw=-.2,stare=.3,wing=.5,flap=.2,r={1.15,.82,-1.7,.8},l={-.6,.75,1.6,.4},shield={.4,.3,.2},fist=-.5,fl={3,.3},fr={-2.6,1}},
        {hip=-2.2,fore=2.6,lean=.34,turn=.4,yaw=.1,stare=1.1,wing=.5,flap=-.3,jaw=.4,r={-.25,1,-.1,.4},l={-1,.85,1.9,.4},shield={.6,.4,.2},fist=-.3,fl={5,.4},fr={-3.4,1,.4}},
        {hip=-2,fore=2,lean=.3,turn=.75,yaw=.2,stare=.7,wing=.3,flap=-.2,r={-.6,.9,.9,.4},l={-1.1,.85,2,.4},shield={.7,.4,.2},fist=-.1,fl={4.6,.4},fr={-3.4,1,.3}}},{
        {hip=.2,fore=-1.8,lean=-.24,nod=-.3,stare=-.7,wing=.55,flap=.3,r={-.9,.7,-1.9,.6},l={-1,.85,1.9,.5},shield={.3,.3,.2},fist=-.5,fl={3,.3},fr={-3,1}},
        {hip=-2.2,fore=2.8,lean=.62,nod=.02,stare=1.95,jaw=1,wing=.45,flap=-.2,r={-1.6,.8,-2,.6},l={-1.7,.85,2.1,.5},shield={.3,.7,.2},fist=-.5,fl={5,.4},fr={-3.6,1,.5}},
        {hip=-1.8,fore=2,lean=.42,nod=-.02,stare=1.2,jaw=.5,wing=.3,r={-1.4,.8,-1.9,.5},l={-1.4,.85,2,.4},shield={.3,.5,.2},fist=-.3,fl={4.4,.4},fr={-3.2,1,.3}}}},
      -- The snakes turn to the foe and stop. The head goes down, and the eyes shut. Then it goes up, and the eyes open.
      gaze={mark=.62,{.1,{hip=0,lean=-.08,stare=.3,wing=.35,flap=.1,nod=-.05,l={-1.1,.9,2,.4}}},{.24,{hip=.2,lean=-.06,stare=1,wing=.55,flap=.12,nod=.05,r={-1,.8,-1.9,.5},l={-1,.9,2.1,.5},fl={1.6,.2},fr={-1.6,.8}},0,0},
        {.42,{hip=-1,fore=.4,lean=.24,nod=.62,lid=1,stare=1,wing=.5,flap=.05,r={-.95,.8,-1.9,.5},l={-.95,.9,2.1,.5},fl={1.6,.2},fr={-1.6,.8}},0,0},{.54,{hip=-1.1,fore=.4,lean=.26,nod=.66,lid=1,stare=1,wing=.55,flap=.05,r={-.95,.8,-1.9,.5},l={-.95,.9,2.1,.5},fl={1.6,.2},fr={-1.6,.8}},0,0},
        {.62,{hip=.7,fore=.6,lean=-.02,nod=-.1,stare=1.12,flare=1.35,wing=1,flap=.3,jaw=.3,r={-.75,.86,-2.3,.6},l={-.75,.94,2.4,.6},fl={1.6,.2},fr={-1.6,.8,.1},puff=.2},2.6,0},{.86,{hip=.6,fore=.6,lean=0,nod=-.08,stare=1.08,flare=1.05,wing=1,flap=.22,jaw=.15,r={-.78,.86,-2.3,.6},l={-.78,.94,2.4,.6},fl={1.6,.2},fr={-1.6,.8,.1},puff=.15},0,0},
        more=function(C,u,g) local k=g*ease((u-.62)/.03)*ease((.9-u)/.06) C[W.flare]=C[W.flare]+.16*k*sin(u*110) end},
      shot={up={{.4,{hip=-.6,turn=-.7,yaw=-.35,gaze=.5,stare=.4,r={-.35,.62,.6,.7},l={-.35,.62,2.8,.3},shield={.1,.1,.2},pull=.15,fist=.5,fl={3.4,.2},fr={-3,1.2}}},{.74,aimed,0,0},{1,also(aimed,{r={.68,.24,-.12,1},turn=-1})}},
        hit=loosed,back={{0,loosed,0,0},{.35,also(loosed,{l={.02,.62,3.2,.25},stare=.7})},{.7,{turn=-.4,yaw=-.2,gaze=.25,r={-.9,.7,-1.4,.5},l={-.8,.85,2,.3},shield={.2,.1,.1},fl={2.4,.1},fr={-2,1}}}}},
      -- Three arrows from the air. The wings beat once for each arrow.
      volley={{.1,{hip=-3.4,lean=.24,nod=-.1,wing=.9,flap=.9,stare=.4,r={-.8,.7,-1.2,.5},l={-.9,.8,1.8,.3},fl={1.4,.3},fr={-1.4,.8}},0,0},
        {.24,hover(-.7,{turn=-.7,yaw=-.35,gaze=.5,stare=.5,pull=.15,r={-.3,.5,.3,.8},l={0,.64,3.2,.25},shield={0,.1,.12}})},{.35,hover(.7,aimed)},{beats[1],hover(.2,aimed),0,8},{beats[1]+.015,hover(0,loosed)},
        {.47,hover(-.6,also(aimed,{pull=.15,r={-.3,.5,.3,.8}}))},{.52,hover(.7,aimed)},{beats[2],hover(.2,aimed),0,8},{beats[2]+.015,hover(0,loosed)},
        {.63,hover(-.6,also(aimed,{pull=.15,r={-.3,.5,.3,.8}}))},{.68,hover(.7,aimed)},{beats[3],hover(.2,aimed),0,8},{beats[3]+.015,hover(0,loosed)},
        {.83,hover(.3,also(loosed,{pz=3})),2},{.9,{hip=-3.4,lean=.2,nod=-.1,wing=.8,flap=.4,stare=.3,turn=-.4,r={-.9,.7,-1.4,.5},l={-.8,.85,2,.3},shield={.2,.1,.1},fl={1.8,.3},fr={-1.6,.9}}}},
      -- Both claws come down, and the snakes bite with them.
      heavy={up={{.55,{hip=1,fore=-1.8,lean=-.24,nod=-.12,stare=-.6,stow=1,wing=1,flap=.6,palm=-1.1,fist=-.6,r={1.5,.95,-1.2,.8},l={1.5,.95,1.2,.8},fl={3,.4},fr={-2.6,1}},0,0},{1,{hip=1.8,fore=-2.4,lean=-.34,nod=-.16,stare=-.9,stow=1,wing=1,flap=.85,palm=-1.1,fist=-.6,r={1.75,.98,-1.1,.8},l={1.75,.98,1.1,.8},fl={3,.4,.3},fr={-2.6,1,.4}}}},
        hit={hip=-4,fore=3.4,lean=.72,nod=-.2,stare=1.8,stow=1,jaw=1,wing=1,flap=-.8,sail=.5,palm=-.8,fist=-.3,r={-.5,1,-.6,.3},l={-.5,1,.6,.3},fl={6.4,.8},fr={-4,1.1,.6}},
        back={{0,{hip=-4.4,fore=3.4,lean=.8,nod=-.2,stare=1.6,stow=1,jaw=.8,wing=.8,flap=-.8,sail=.4,palm=-.6,fist=-.1,r={-.75,.98,-.4,.3},l={-.75,.98,.4,.3},fl={6.4,.8},fr={-4,1.1,.6}},0,0},{.4,{hip=-3.6,fore=2.6,lean=.62,nod=-.16,stare=.8,stow=1,jaw=.2,wing=.4,flap=-.3,r={-.85,.92,-.6,.3},l={-.85,.92,.6,.3},fl={6,.6},fr={-3.6,1,.5}}},{.75,{hip=-1.4,fore=.6,lean=.16,stare=.3,stow=1,r={-1,.8,-1.3,.4},l={-1,.85,1.4,.4},fl={3.4,.3},fr={-2.4,1,.2}}}}},
      -- The bow is hard bronze. She swings it from her left side to the right.
      sweep={up={{.6,{hip=-1.6,lean=.06,turn=.95,yaw=.4,gaze=-.5,stare=.5,wing=.5,l={-.35,.92,2.4,.5},shield={1.2,.2,1.35},r={-.6,.6,.3,.4},fist=-.3,fl={3.6,.5},fr={-3,1.2}},0,0},{1,{hip=-2,lean=.08,turn=1.2,yaw=.5,gaze=-.6,stare=.6,wing=.6,l={-.3,.95,2.6,.5},shield={1.5,.2,1.4},r={-.6,.6,.4,.4},fist=-.3,fl={3.6,.5},fr={-3,1.2}}}},
        hit={hip=-2.6,fore=1.4,lean=.2,turn=-.1,yaw=0,stare=.9,wing=.7,flap=-.2,jaw=.5,l={-.3,1,.9,.4},shield={.1,.1,1.4},r={-.9,.8,-2,.4},fist=-.3,fl={4,.5},fr={-3.2,1.2,.3}},
        back={{0,{hip=-2.4,fore=1,lean=.14,turn=-1.1,yaw=-.4,gaze=.5,stare=.6,wing=.6,l={-.35,.96,-.4,.4},shield={-1.2,.1,1.35},r={-1,.8,-2.1,.4},fist=-.3,fl={4,.5},fr={-3.2,1.2,.4}},0,0},{.42,{hip=-1.6,fore=.4,lean=.06,turn=-.6,yaw=-.2,gaze=.3,stare=.3,wing=.3,l={-.7,.88,.8,.3},shield={-.5,.1,.8},r={-1.1,.8,-1.8,.4},fl={3.2,.4},fr={-2.8,1.1,.2}}}}},
      -- The wings go back, and then they beat forward together.
      wing={up={{.6,{hip=-1,fore=-1,lean=-.1,nod=.06,wing=1,flap=.45,sail=-.75,stare=-.3,stow=1,r={-1.1,.8,-2.1,.6},l={-1.1,.85,2.1,.6},fl={2.8,.4},fr={-2.6,1}},0,0},{1,{hip=-1.4,fore=-1.6,lean=-.16,nod=.08,wing=1,flap=.6,sail=-1,stare=-.4,stow=1,r={-1.2,.8,-2.2,.6},l={-1.2,.85,2.2,.6},fl={2.8,.4},fr={-2.6,1}}}},
        hit={hip=-2,fore=2,lean=.3,nod=-.1,wing=1,flap=-.35,sail=1,stare=.9,stow=1,jaw=.5,r={-1.4,.85,-2.2,.5},l={-1.4,.9,2.2,.5},fl={4.8,.5},fr={-3.2,1,.4},puff=.4},
        back={{0,{hip=-2,fore=2,lean=.3,nod=-.1,wing=1,flap=-.5,sail=1.1,stare=.8,stow=1,jaw=.3,r={-1.4,.85,-2.2,.5},l={-1.4,.9,2.2,.5},fl={4.8,.5},fr={-3.2,1,.4},puff=.5},0,0},{.4,{hip=-1.4,fore=1,lean=.14,wing=.8,flap=-.1,sail=.4,stare=.4,stow=1,fl={3.6,.4},fr={-2.6,1,.2},puff=.2}},{.76,{wing=.3,stow=1,stare=.1}}}},
      cast={mark=.55,{.2,{hip=-.4,lean=-.06,turn=-.4,stare=.4,lift=.4,jar=.35,r={.1,.45,-1.2,.8},l={-1,.9,2,.4},shield={.4,.3,.2},fist=-.5,fl={2.2,.3},fr={-2.2,1}}},{.42,{hip=.3,lean=-.16,turn=-.6,nod=-.12,stare=.2,lift=.8,jar=1,wing=.6,flap=.3,r={.95,.7,-1.5,.9},l={-.9,.9,2.2,.5},shield={.5,.4,.3},fist=-.7,fl={2.2,.3},fr={-2.2,1}},0,0},
        {.55,{hip=-1.6,fore=2,lean=.26,turn=.35,stare=1.2,jar=1.15,wing=.6,flap=-.2,jaw=.6,r={.05,1,-.4,.5},l={-1,.9,2.2,.5},shield={.6,.5,.3},fist=-.7,fl={4.2,.3},fr={-3,1,.4}},2.4,0},{.72,{hip=-1.4,fore=1.8,lean=.22,turn=.3,stare=1,jar=.3,wing=.4,r={.02,.96,-.4,.5},l={-1,.9,2,.4},shield={.5,.4,.2},fist=-.6,fl={4,.3},fr={-2.8,1,.3}}}},
      -- She calls the people of stone. Both hands go up, and all snakes stand.
      raise={mark=.6,{.22,{hip=-2,lean=.3,nod=.24,lid=.6,stow=1,stare=.2,palm=-1,fist=-.5,r={-1,.88,-1.4,.3},l={-1,.88,1.4,.3},fl={1.8,.3},fr={-1.8,.9}},0,0},{.6,{hip=.8,lean=-.16,nod=-.26,stow=1,lift=1,wing=1,flap=.5,jar=.7,jaw=.4,palm=-1.1,fist=-.6,flare=.35,r={.95,.96,-2.1,.8},l={.95,.96,2.1,.8},fl={1.8,.3},fr={-1.8,.9,.2}},1.6,0},{.82,{hip=.6,lean=-.14,nod=-.24,stow=1,lift=1,wing=1,flap=.35,jar=.8,jaw=.2,palm=-1.1,fist=-.6,flare=.3,r={.9,.95,-2.1,.8},l={.9,.95,2.1,.8},fl={1.8,.3},fr={-1.8,.9,.2}},0,0}},
      -- The rules lift the body in the middle of this movement.
      leap={mark=.78,{.2,{hip=-5,lean=.4,nod=-.3,stare=.4,stow=1,wing=.8,flap=.8,r={-1.5,.85,-1.7,.5},l={-1.5,.85,1.7,.5},fl={1.8,.4},fr={-1.8,.9,.3}},0,0},{.34,{hip=1.4,fore=1,lean=.2,nod=-.1,stare=.2,stow=1,wing=1,flap=-.8,r={.6,.9,-1.6,.7},l={.6,.9,1.6,.7},fl={-.6,.3,.8},fr={-3,.6,.9,1}}},{.56,{hip=1,fore=1,lean=.36,nod=-.3,stare=.8,stow=1,wing=1,flap=.6,fist=-.7,palm=-1.1,r={1.3,.95,-1.6,.8},l={1.3,.95,1.6,.8},fl={1,.3,.2,3},fr={-2,.6,.7,4},puff=.3}},
        {.78,{hip=-5.4,fore=2,lean=.7,nod=-.3,stare=1.5,stow=1,jaw=1,wing=1,flap=-.7,fist=-.5,palm=-.9,r={-.8,1,-.8,.4},l={-.8,1,.8,.4},fl={3.4,.8},fr={-3.4,1.2,.6},puff=.5},2.4,0},{.88,{hip=-4,fore=1.4,lean=.5,nod=-.2,stare=.8,stow=1,wing=.5,flap=-.3,r={-1,.9,-1.1,.4},l={-1,.9,1.1,.4},fl={3.2,.6},fr={-3,1.1,.5}}}},
      hiss={{.25,{hip=-.8,fore=-1,lean=-.12,nod=-.2,stare=-.6,wing=.5,flap=.3,r={-1,.75,-1.9,.6},l={-1.1,.9,2,.4},shield={.3,.3,.2},fist=-.5}},{.42,{hip=-2.2,fore=2.2,lean=.5,nod=-.24,stare=1.35,jaw=1,wing=.8,flap=.5,r={-1.6,.8,-2.1,.7},l={-1.7,.9,2.1,.5},shield={.2,.6,.2},fist=-.6,fl={4.4,.4},fr={-3,1,.3}},1.8,0},{.8,{hip=-2,fore=2,lean=.46,nod=-.22,stare=1.2,jaw=.9,wing=.75,flap=.45,r={-1.6,.8,-2.1,.7},l={-1.7,.9,2.1,.5},shield={.2,.6,.2},fist=-.6,fl={4.4,.4},fr={-3,1,.3}},0,0},
        more=function(C,u,g) local k=g*ease((u-.4)/.05)*ease((.84-u)/.08) C[W.stare]=C[W.stare]+.16*k*sin(u*80) C[W.cock]=C[W.cock]+.05*k*sin(u*47) end},
      -- The gaze that lasts: the eyes stay open, and the snakes stay still while the light is there.
      stare={enter={{1,open}},stay={{0,open},{1/4,also(open,{flare=1.2,flap=.24})},{2/4,open},{3/4,also(open,{flare=1.24,flap=.2})}}},
      -- She sees her own image. The hands and the wings go before the face, and the snakes hide behind the head.
      hide={enter={{.4,{hip=.4,fore=-1.6,lean=-.24,turn=.2,nod=-.3,jaw=1,stare=-.4,stow=.6,wing=.4,palm=-1,fist=-.6,r={.3,.7,-.9,.6},l={.3,.7,.9,.6},fl={1,.3},fr={-3.4,.8,.2}}},{1,shy}},
        stay={{0,shy},{1/4,also(shy,{lean=.16,cock=.06,turn=.54})},{2/4,shy},{3/4,also(shy,{lean=.15,cock=-.06,turn=.46})}}},
      roar={{.2,{hip=-2,lean=.36,nod=.34,lid=.7,stare=-.5,stow=1,wing=.4,flap=-.4,r={-.9,.5,-.7,.4},l={-.9,.5,.7,.4},fl={2.4,.3},fr={-2.2,1}},0,0},{.36,{hip=.8,fore=.4,lean=-.24,nod=-.42,jaw=1.1,flare=.4,lift=.75,stow=1,wing=1,flap=.55,palm=-1.1,fist=-.7,r={.3,.95,-2.5,.7},l={.3,.95,2.5,.7},fl={2.4,.3},fr={-2.2,1,.1},puff=.3},1.8,0},{.8,{hip=.5,fore=.6,lean=-.18,nod=-.36,jaw=1,flare=.3,lift=.6,stow=1,wing=1,flap=.4,palm=-1.1,fist=-.7,r={.2,.95,-2.5,.7},l={.2,.95,2.5,.7},fl={2.4,.3},fr={-2.2,1,.1},puff=.2},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.03*k*sin(u*92) C[W.jaw]=C[W.jaw]-.12*k*(1+sin(u*92)) C[W.flap]=C[W.flap]+.05*k*sin(u*70) end},
      flinch={{.16,{hip=-1.4,fore=-2.4,lean=-.28,turn=.35,side=.08,nod=-.25,cock=.12,lid=1,jaw=.6,stare=-1,wing=.7,flap=.4,r={-.3,.7,-1.8,.6},l={-.8,.85,2.1,.5},shield={.5,-.2,.3},fist=-.6,fl={.6,.4,-.2,1},fr={-4,.9}},0,0},{.55,{hip=-1.4,fore=-.8,lean=.12,nod=.06,lid=.2,stare=.2,wing=.3,l={-.9,.88,1.8,.3},shield={.3,.2,.1},fr={-2.6,1}}}},
      sit={enter={{.4,{hip=-1.4,fore=-.6,lean=.3,nod=.1,stow=1,wing=.15,r={-1.2,.8,-1.3,.3},l={-1.2,.8,1.3,.3},fl={3,.4},fr={3,.3}}},{.8,{hip=-6.8,fore=-1.6,lean=.24,nod=0,stow=1,r={-.8,.6,-.9,.3},l={-1.1,.76,1.2,.2},fl={6.2,.5},fr={7.6,.3}}},{1,seated}},
        stay={{0,seated},{.2,also(seated,{lean=.09,gaze=.4,cock=.08})},{.42,also(seated,{gaze=.42,cock=.08})},{.5,also(seated,{lid=1,gaze=.1})},{.56,also(seated,{gaze=-.1})},{.8,also(seated,{lean=.09,gaze=-.34,cock=-.06,palm=.2})}}},
      -- She strokes the snake at the right side of the head, and it leans into the hand.
      comb={{.16,{gaze=-.2,cock=-.14,nod=.04,lid=.3,point=.6,fist=-.6,r={.5,.62,-1.3,1}},0,0},{.3,{gaze=-.25,cock=-.18,nod=.05,lid=.6,point=1,fist=-.3,r={.72,.66,-1.25,1}}},{.42,{gaze=-.25,cock=-.18,nod=.05,lid=.6,point=1,fist=-.1,r={.42,.72,-1.6,1}}},{.52,{gaze=-.25,cock=-.18,nod=.05,lid=.5,point=1,fist=-.4,r={.74,.66,-1.25,1}}},{.64,{gaze=-.25,cock=-.18,nod=.05,lid=.6,point=1,fist=-.1,r={.42,.72,-1.6,1}}},{.74,{gaze=-.25,cock=-.18,nod=.05,lid=.5,point=1,fist=-.4,r={.72,.66,-1.25,1}}},{.86,{gaze=-.12,cock=-.08,point=.4,r={-.1,.7,-1.6,.8}}}},
      look={{.16,{gaze=.7,nod=-.06,turn=.1,stare=.3},0,0},{.4,{gaze=.74,nod=-.06,turn=.1,stare=.5},0,0},{.52,{gaze=0,lid=1}},{.62,{gaze=-.72,turn=-.2,nod=-.04,stare=.3},0,0},{.86,{gaze=-.76,turn=-.2,nod=-.04,stare=.5},0,0}},
      -- The wings open, shake and close again.
      stretch={{.25,{lean=-.12,nod=-.1,wing=.85,flap=.25,side=.03},0,0},{.42,{lean=-.14,nod=-.12,wing=1,flap=.4,side=.03},0,0},{.7,{lean=-.1,nod=-.06,wing=.9,flap=.2},0,0},more=function(C,u,g) local k=g*ease((u-.4)/.06)*ease((.72-u)/.06) C[W.flap]=C[W.flap]+.12*k*sin(u*75) end},
      -- She sinks to her knees and looks for a last foe. Then she falls back on her wings, and the snakes die one after the other.
      fall={{0,{}},{.07,{hip=-1,fore=-1.4,lean=-.26,nod=-.4,jaw=1,stare=-.5,r={-.2,.75,-1.6,.6},l={-.9,.88,2.1,.5},shield={.4,.1,.2},fist=-.6,fl={1.4,.4},fr={-3,.9}}},{.2,{hip=-8.4,fore=.8,lean=.34,nod=.3,jaw=.3,lid=.5,r={-.7,.5,-.4,.3},l={-1.2,.86,1.3,.2},shield={.4,.3,.2},fl={.6,.4,1.1},fr={-5.4,.7,1.3}},1.6,0},{.34,{hip=-8.6,fore=.8,lean=.12,nod=-.25,jaw=.2,flare=.5,r={-.1,.9,-.9,.4},l={-1.25,.84,1.4,.2},fl={.6,.4,1.1},fr={-5.4,.7,1.3},stare=.8},0,0},{.42,{hip=-8.6,fore=.4,lean=-.02,nod=-.3,jaw=.4,r={-.5,.86,-1.2,.4},l={-1.2,.84,1.6,.2},fl={.6,.4,1.1},fr={-5.4,.7,1.3},stare=.2}},
        {.56,{hip=0,lean=-.06,nod=-.2,pitch=-1.55,px=14,pz=4.4,jaw=.3,lid=.6,r={-.7,.96,-2.4,.2},l={-.9,.95,2.6,.2},palm=-.8,fist=-.4,fl={.4,.3,.3,1.2},fr={-1,.4,.4,.4}},2,0},{.61,{hip=0,lean=-.06,nod=-.1,pitch=-1.5,px=14,pz=5,lid=1,jaw=.2,r={-1,.96,-2.5,.2},l={-1,.95,2.7,.2},palm=-.6,fist=-.3,fl={.4,.3,.3,.8},fr={-1,.4,.4,.2}}},{.68,{hip=0,lean=-.05,nod=-.08,gaze=.25,pitch=-1.56,px=14,pz=3.7,lid=1,jaw=.12,r={-1.2,.96,-2.5,.2},l={-1.2,.95,2.7,.2},palm=-.6,fist=-.3,fl={.2,.4,.5,.2},fr={-1.2,.5,.6,0}},0,0},{1,{hip=0,lean=-.05,nod=-.08,gaze=.32,pitch=-1.57,px=14,pz=3.6,lid=1,jaw=.1,r={-1.25,.96,-2.5,.2},l={-1.25,.95,2.7,.2},palm=-.6,fist=-.3,fl={.2,.4,.5,.2},fr={-1.2,.5,.6,0}},0,0}}
    }
  end
  M.medusa=B.plan{acts={'flinch','roar','heavy','sweep','shot','volley','gaze','stare','cast','raise','wing','leap','hiss','hide','sit','comb','look','stretch'},joins={stare='gaze'},
    idle={{'comb',4.2},{'look',3},{'stretch',2},{'comb',4.2}},held=.6,
    base=base,moves=moves,draw=draw,place=place,falls=3.2,anger=true,fine=true,gait={34,60,1.9},fast=.8,face=.26,
    measure=function(m,o) return {step=.86,hip=17,sh=28.4,shin=7.3,arm=6.9,w=.8} end}
  M.medusa.beats=beats
end
