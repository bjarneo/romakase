-- Hrym of the Ice: a captain of the frost giants. His helm is the skull of a walrus, his coat has scales of ice, and his beard is one
-- frozen block. He fights with the steering oar of his ship and a round shield of ice that is nearly as high as he is.
-- Movements: guard is a pose that stays, behind the shield. slam drives the edge of the shield into the ground. breath is a storm of
-- snow. break is the end of the shield: the rules set e.extra=1 when they start it, and the ice flies apart at the blow. With
-- e.extra=1 only the iron boss and three pieces are left. kneel is a pose that stays.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
local HIP,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,GUARD=1,3,4,6,8,10,12,14,16,18,19
local SKIRT,EYE,MOUTH,JAW,ICE,FINGER,CAPE,SHARD,BACKING,BALL,CHIP,SNOW,GALE,BUTT=24,44,46,47,48,52,60,72,83,84,86,94,120,126
local COLS,WEDGES,CHIPS,PUFFS,FLAKES,VEIL=8,10,6,10,6,6

return function(M,B,K)
  local Poses=require 'poses'
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond,cloth=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond,Rig.cloth
  local joint,aim,spot,stretch,Z,V=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z,Rig.weave
  local also,keep,block=K.also,K.keep,K.block
  local R=14.6                    -- The radius of the shield.
  local left={[4]=true,[5]=true,[6]=true}  -- The pieces of ice that stay at the boss.
  local function draw(s,o,m)
    local arm=m.arm
    local skin,pale=o.skin or 0x86b4cc,o.pale or 0xaed4e2
    local ice,ice2,white=o.ice or 0xa6dcee,o.ice2 or 0x74b4d4,0xf2fcff
    local coat,edge,fur,fur2=o.coat or 0x2f5f86,o.edge or 0x8fd0e6,o.fur or 0xe6dfd2,o.fur2 or 0xb3a694
    local iron,iron2,gold,rope,wood,wood2=0x57606e,0x8b97a6,0xd8a040,0xc49a5c,0x7a5236,0x9a6c44
    local bone,tusk,ink=0xe9ddc0,0xfff4d6,0x161224
    local red,sail=o.sail or 0xa33a3c,0xe9e0cc
    -- Sea boots with fur and iron toes.
    for i=0,1 do
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.7,2.4,0x3a3f58)
      bond(s,SHIN+i,-.2,0,-.6,FOOT+i,0,0,1.4,2.7,2.5,0x4a3c40)
      s.node=SHIN+i egg(s,0,0,-1,3.2,3.2,1.5,fur)
      s.node=FOOT+i egg(s,1.3,0,-.3,3.8,2.5,1.7,0x4a3c40) egg(s,3.6,0,-.4,1.9,2.1,1.5,iron) limb(s,-1.8,0,1.4,2.2,0,1.8,2.2,1.6,rope)
    end
    -- The coat of ice scales: a skirt of eight panels and a body of three rings.
    s.node=HIP egg(s,-.4,0,-.4,4,6.2,3,0x24344e)
    K.skirt(s,{n=SKIRT,count=COLS,top=HIP,z=2,ax=6.3,ay=7.9,c={coat,K.tone(coat,1.12)},trim=edge,first=V.leaf,weave=0,edge=V.leaf+V.tips})
    s.node=CHEST
    block(s,{sides=8,seed=3,rough=.02,turn=.5,c=coat,trim=edge,weave=V.leaf,at={HIP,CHEST,CHEST,CHEST},rings={{1.4,.2,0,6.4,8},{-6.6,.2,0,7,8.8},{-.8,-.4,0,6.8,9.6},{3.2,-1,0,4.6,6.6}}})
    -- The belt is a rope of the ship with an anchor of gold.
    s.node=HIP egg(s,.2,0,2,6.8,8.5,1.4,rope) egg(s,.2,0,3,6.7,8.4,.9,wood2)
    limb(s,7.2,0,3.4,7.6,0,-1.6,.75,.75,gold) limb(s,7.7,0,-1.8,7.2,2.3,-.2,.8,.5,gold) limb(s,7.7,0,-1.8,7.2,-2.3,-.2,.8,.5,gold) limb(s,7.3,-1.4,2,7.3,1.4,2,.6,.6,gold)
    -- The collar of fur, and the sail of a ship as a cloak.
    s.node=CHEST
    for i=0,6 do local a=(i+.5)*TAU/7 egg(s,-1.2+cos(a)*4.4,sin(a)*6.9,2.8+.5*(i%2)-.6*cos(a),2.6,2.9,2.1,i%2==0 and fur or fur2) end
    for j=0,2 do for i=0,1 do
      local a,b=CAPE+j*3+i,CAPE+j*3+i+1
      cloth(s,{0,0,0,b},{0,0,0,a},{0,0,0,a+3},{0,0,0,b+3},sail,V.stripes+V.lined+(j==2 and V.torn or 0),red,0)
    end end
    -- The arms: sleeves of scales, spikes of ice on the shoulders, bare hands with bands of iron.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,.3,0,.2,4.3,4.2,4.2,K.tone(coat,1.15)) egg(s,-.6,d*.6,1.6,3.6,3.8,3.1,edge)
      for j=0,2 do limb(s,-1.4+j*.3,d*(1.6+j*.8),(j==1 and 3.4 or 2.8),-3.4+j*1.1,d*(3.2+j*2.2),7.6-j*1.4,1.35,.25,j==1 and white or ice) end
      bond(s,ARM+i,1,0,0,FORE+i,0,0,0,3.4,2.9,coat)
      bond(s,FORE+i,-.1,0,0,HAND+i,-.6,0,0,2.9,2.3,skin)
      s.node=FORE+i limb(s,arm*.2,0,0,arm*.66,0,0,3.35,3,iron) limb(s,arm*.66,0,0,arm*.74,0,0,3.3,3.2,iron2) limb(s,arm*.1,0,0,arm*.18,0,0,3.4,3.4,fur)
      s.node=HAND+i ball(s,.2,0,0,2.3,skin)
      for j=0,2 do bond(s,FORE+i,arm+1,(j-1)*1.45,0,FINGER+i*4+j,0,0,0,1.05,.85,pale) end
      bond(s,FORE+i,arm-.2,-d*1.6,0,FINGER+i*4+3,0,0,0,1.1,.9,pale)
    end
    -- The face under the skull.
    s.node=HEAD
    egg(s,.9,0,-.2,4,3.9,4.2,skin) egg(s,4.8,0,-.8,1.6,1.3,1.4,pale)
    for d=-1,1,2 do egg(s,3.8,d*1.9,-1.6,1.4,1.6,1.4,pale) limb(s,5,d*.7,1.1,3.7,d*3,2,.8,.6,white) end
    for i=0,1 do s.node=EYE+i egg(s,0,0,0,.7,1.1,.75,0xdff8ff,true) dot(s,.5,0,0,0x1c5a86,2,2,2) end
    s.node=MOUTH egg(s,0,0,0,1,1.8,1,0x2a1830)
    -- The beard is one block of ice, with the lines of the hair in it.
    block(s,{sides=6,seed=22,turn=0,rough=.1,c=ice,trim=white,weave=V.stripes+V.fold1,at={ICE+1,ICE,JAW},rings={{-1.2,0,0,1.6,2.2},{0,.2,0,2.7,4.2},{-.2,1.4,0,2.4,3.8}}})
    for j=-1,1 do bond(s,ICE+1,.2+.3*abs(j),j*1.4,-.4,ICE+1,.5,j*1.8,-4-(j==0 and 1.4 or 0),1.1,.25,j==0 and white or ice2) end
    s.node=JAW for d=-1,1,2 do limb(s,3.6,d*.4,1,2.8,d*3.6,-.6,1,.6,white) end
    -- The helm: the skull of a walrus. Its long teeth hang down beside the beard.
    s.node=HEAD
    egg(s,-1.4,0,4,4.8,4.7,3.4,bone) egg(s,1.2,0,5.2,3.6,3.8,2.5,bone)
    for d=-1,1,2 do
      egg(s,3.5,d*1.6,5.4,2,1.8,1.8,bone) egg(s,1.3,d*3.1,5.7,1.3,1.1,1.2,ink) ball(s,1.6,d*3.4,5.7,.6,0x6fd8ff,true)
      bond(s,HEAD,3.8,d*2.9,4.4,HEAD,5.4,d*4.6,-1,1.4,1.25,tusk) bond(s,HEAD,5.4,d*4.6,-1,HEAD,7,d*4.3,-7.4,1.25,.35,tusk)
      limb(s,-1.4,d*4.4,3.4,-1.8,d*5.4,-1.4,1.5,1.1,fur2)
    end
    dot(s,5.4,.7,6.2,ink,1,2,2) dot(s,5.4,-.7,6.2,ink,1,2,2)
    limb(s,3.4,-3.4,2.9,3.4,3.4,2.9,.8,.8,iron2)
    -- The steering oar.
    s.node=TOOL
    bond(s,TOOL,13,0,0,BUTT,0,0,0,1.25,1.15,wood) s.node=BUTT+1 limb(s,-1.4,0,0,.6,0,0,1.6,1.4,iron2) s.node=TOOL limb(s,-2.4,0,0,2.4,0,0,1.45,1.45,rope)
    limb(s,9.4,0,0,11.4,0,0,1.8,1.8,iron2)
    for d=-1,1,2 do
      quad(s,{12,0,0},{15.4,0,d*4.4},{26,0,d*4.8},{26.8,0,0},d==1 and wood2 or wood,.5)
      limb(s,15.4,0,d*4.4,26,0,d*4.8,.8,.8,ice) limb(s,12,0,d*.6,15.4,0,d*4.4,.9,.8,wood) limb(s,26,0,d*4.8,27,0,0,.8,1,white)
    end
    limb(s,17,0,-4.4,17,0,4.4,1.05,1.05,iron) limb(s,23,0,-4.6,23,0,4.6,1.05,1.05,iron)
    for j=0,2 do limb(s,16.5+j*3.6,0,-4.6,16.5+j*3.6,0,-7.2+j%2*1.2,.8,.2,white) end
    -- The shield: ten pieces of ice with a rim, and a boss of iron.
    for i=0,WEDGES-1 do
      local a,b=(i-.5)*TAU/WEDGES,(i+.5)*TAU/WEDGES
      local n=SHARD+i
      -- The corners lie on the axes of the shield, around the middle of the piece.
      local mx,my=cos((a+b)/2)*R*.6,sin((a+b)/2)*R*.6
      local function at(v,r,x) return {x,-sin(v)*r+my,cos(v)*r-mx,n} end
      s.node=n
      cloth(s,at(b,R,0),at(a,R,0),at(a,3,1.6),at(b,3,1.6),i%2==0 and ice or ice2,V.left,white,.2)
      bond(s,n,0,-sin(a)*R+my,cos(a)*R-mx,n,0,-sin(b)*R+my,cos(b)*R-mx,1.2,1.2,i%2==0 and white or ice)
    end
    s.node=BACKING egg(s,-1,0,0,.9,R-1.2,R-1.2,K.tone(ice2,.82))
    s.node=GUARD egg(s,1.2,0,0,1.5,5,5,iron) egg(s,2.4,0,0,1.5,3.2,3.2,iron2) ball(s,3.6,0,0,1.3,gold) limb(s,-1.8,0,-3.4,-1.8,0,3.4,.9,.9,wood)
    -- A ball of ice for a throw, chips of ice, and a cloud of snow.
    s.node=BALL ball(s,0,0,0,4.4,ice) for j=0,3 do local a=j*TAU/4+.4 limb(s,0,0,0,cos(a)*6.4,sin(a)*4.4,sin(a+1)*5.2,2.4,.2,j%2==0 and white or ice2) end
    for i=0,CHIPS-1 do s.node=CHIP+i limb(s,-1.1,0,0,1.1,0,0,1,.4,i%2==0 and white or ice) end
    -- The cold light of his eyes and of the eyes of the skull.
    s.m.lamps={{HEAD,5,0,2,24,{150,214,255}}}
    B.cloud(s,SNOW,PUFFS,0xeaf6fc)
    for i=0,VEIL-1 do s.node=GALE+i Rig.mist(s,0,0,0,1,1,0xdcf0fa) end
    for i=0,FLAKES-1 do s.node=SNOW+PUFFS+i ball(s,0,0,0,.8,white,true) end
  end
  local blade={{27,4.8},{27,-4.8},{15.4,-4.8},{15.4,4.8}}  -- The ends of the oar on its own axes.
  -- The place of each puff in the storm: beside the way, above it, and its size.
  local puffs={{0,0,2.8},{-.6,.35,2.4},{.65,-.2,2.5},{-.3,-.6,2.1},{.35,.65,2.2},{-.85,-.1,1.9},{.9,.4,2}}
  local function place(s,p,C,D)
    local m=s.m
    local G=B.GROUND
    local arm,clock,step=m.arm,TAU*p.time,TAU*p.step
    local fall=p.fall
    local gait=min(1,p.pace)*(1-fall)
    local heave=C[W.heave]
    if heave~=0 then stretch(CHEST,1+.05*heave,1+.04*heave,1+.02*heave) end
    -- The coat.
    local hx,hy,hz=B.where(HIP)
    local lx,ly,lz=B.where(SHIN) local rx,ry,rz=B.where(SHIN+1)
    local fx,fy,fz=B.where(FOOT) local gx,gy,gz=B.where(FOOT+1)
    local kz=max(2.6,hz-3.4)
    K.clear() K.part((lx+hx)/2,(ly+hy)/2,3.4) K.part((rx+hx)/2,(ry+hy)/2,3.4)
    K.ring(SKIRT,COLS,hx-.2,hy,kz,7.6,9.4,.3*gait,step*2,.2*gait,fall>0 and 1 or nil)
    K.clear() K.part(lx,ly,3.7) K.part(rx,ry,3.7)
    local low=max(1.6,hz-8.6)
    if fz>low-1 then K.part(fx-.4,fy,2.9) end if gz>low-1 then K.part(gx-.4,gy,2.9) end
    K.ring(SKIRT+COLS,COLS,hx*.5+(lx+rx)*.25-.4,hy,low,8,10,.5+.8*gait,step*2+1,.45*gait+.1,.9)
    -- The knee of a leg that goes high lifts the front of the coat.
    for i=0,1 do
      local x,y,z=lx,ly,lz if i==1 then x,y,z=rx,ry,rz end
      local up=max(0,z-hz+5.4)*(1-fall)
      if up>0 then for j=0,COLS-1 do
        local a=(j-.5)*TAU/COLS
        local w=max(0,cos(a)*.7+.5+(i==0 and 1 or -1)*sin(a)*.6)
        B.shift(SKIRT+j,0,0,0,min(1,w)*up*.8) B.shift(SKIRT+COLS+j,0,0,0,min(1,w)*up)
      end end
    end
    -- The face.
    local lid,jaw,brow=keep(C[W.lid],0,1),max(0,C[W.jaw]),C[W.brow]
    for i=0,1 do
      spot(EYE+i,HEAD,4.5,(1-2*i)*1.75,.3) stretch(EYE+i,1,1+.12*max(0,brow),max(.15,1-lid)*(1+.25*max(0,brow))) Z[EYE+i]=(lid>.88 or fall>.8) and 0 or 1
    end
    s.fire=.6*(1+.4*max(0,brow))*(1-lid)*(1-ease((fall-.5)/.2))
    joint(JAW,HEAD,1.4-.4*jaw,0,-2.6-1.5*jaw,0,.18*jaw,0)
    spot(MOUTH,HEAD,4.1,0,-2.5-.6*jaw) stretch(MOUTH,1,1,.3+1.3*jaw) Z[MOUTH]=jaw>.08 and 1 or 0
    -- The frozen beard is heavy. It moves as one piece, and only a little.
    local bx=keep((D[W.lean]-C[W.lean]+D[W.nod]-C[W.nod])*1.6+(D[W.fore]-C[W.fore])*.05,-.5,.5)
    local by=keep((D[W.turn]-C[W.turn]+D[W.gaze]-C[W.gaze])*1.2,-.4,.4)+.05*sin(step)*gait
    local nod=-.75*(C[W.lean]+C[W.nod])
    joint(ICE,JAW,2.4,0,-3.2,0,keep(nod+bx,-1.1,.35),by) joint(ICE+1,ICE,.4,0,-4.4,0,.3*bx,.3*by)
    -- The fingers.
    for i=0,1 do
      local d=1-2*i
      local close=keep(i==0 and 1+C[W.palm] or 1+C[W.fist],-.2,1)
      for j=0,2 do spot(FINGER+i*4+j,FORE+i,arm+4.4-2.4*close,(j-1)*(2-.6*close),-2.2*close) end
      spot(FINGER+i*4+3,FORE+i,arm+2.4-.2*close,-d*(3.5-2*close),-2.1*close)
    end
    -- The sail on his back. It follows him slowly and flies out behind a runner.
    local ux,uy,uz=B.along(CHEST,0,0)
    local vx,vy,vz=B.along(CHEST,1,0)
    local cx,cy,cz=B.where(CHEST)
    local pull=.9*gait+max(0,p.run*gait)*1.3
    local sway=keep((D[W.turn]-C[W.turn]+D[W.yaw]-C[W.yaw])*9,-6,6)
    local deep=keep((D[W.hip]-C[W.hip])*.5+(D[W.lean]-C[W.lean])*7,-4,4)
    local flat=ease((fall-.55)/.2)
    -- The way of the back from the shoulders to the hips. The sail stays behind it, also when he leans far forward.
    local level=1/max(.3,sqrt(ux*ux+uy*uy))
    local tall=max(1,cz-hz)
    local thick=min(1.8,sqrt((cx-hx)*(cx-hx)+(cy-hy)*(cy-hy)+tall*tall)/tall)
    for i=0,2 do
      local y=(i-1)*(6.4)
      spot(CAPE+i,CHEST,-4.6+.6*abs(i-1),y,2.4)
      for j=1,3 do
        local n=CAPE+j*3+i
        local t=j/3
        local wind=(.25+.6*gait+.5*(p.gust or 0))*sin(clock*1.25-j*1.1+i*.8)
        local back=5.6+1.2*j+pull*j*1.6+wind*(j*.6)-deep*t
        local down=7.6*j*(1-.1*min(1,pull))-max(0,deep)*t
        local wide=y*(1+.14*j)
        local x,y,z=cx-ux*back+vx*wide-2.2*abs(uz)*j,cy-uy*back+vy*wide+sway*t*t+wind*.5,max(cz+2-down,1.1)
        local part=keep((cz-z)/tall,0,1)
        local gap=(x-cx-(hx-cx)*part)*ux*level+(y-cy-(hy-cy)*part)*uy*level+(8+1.2*part)*(i==1 and 1 or .84)*thick
        if gap>0 and fall<.45 then x,y=x-gap*ux*level,y-gap*uy*level end
        spot(n,0,x,y,z)
        if flat>0 then local a,b=B.where(n,G) K.toward(n,flat,a,b,.9+.2*j) end
      end
    end
    -- The oar.
    local x,y,z
    local stow=C[W.stow]
    if stow>0 then
      -- It stands in the ground beside him.
      local k=ease(stow)
      x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      aim(TOOL,G,x+(1-x)*k,y+(-15.5-y)*k,z+(11-z)*k,u*(1-k)-.06*k,v*(1-k)-.1*k,q+(1-q)*k)
    end
    if fall==0 then B.raise(TOOL,blade,.7-(p.act=='heavy' and B.landed() and 2.6*p.k or 0)) end
    if fall==0 then K.butt(BUTT,TOOL,10.6) end
    -- The shield keeps its own direction and stays above the ground.
    local sa,sb,sc=C[W.sa],C[W.sb],C[W.sc]
    x,y,z=B.where(HAND)
    x,y,z=x+2.2*cos(sa)*cos(sb),y+2.2*sin(sa),z-C[W.sag]
    local deepest=p.act=='slam' and B.landed() and 3.4*p.k or 0
    if fall==0 then z=max(z,(R+1)*abs(cos(sb))+1.4*abs(sin(sb))-deepest) end
    joint(GUARD,0,x,y,z,sa,sb,sc)
    if fall>0 then
      local a=ease((fall-.16)/.2)
      x,y,z=B.where(GUARD,G)
      joint(GUARD,G,x+(4-x)*a,y+(22-y)*a,z+(1.6-z)*a+3*a*(1-a),sa+(.4-sa)*a,sb+(-1.52-sb)*a,sc+(1-sc)*a)
      -- The oar falls beside him on the other side.
      x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      a=ease((fall-.3)/.22)
      aim(TOOL,G,x+(-2-x)*a,y+(-19-y)*a,z+(1.4-z)*a+5*a*(1-a),u+(.96-u)*a,v+(-.28-v)*a,q*(1-a)+.02) joint(TOOL,TOOL,0,0,0,0,0,1.5*a) K.butt(BUTT,TOOL,10.6)
    end
    -- The pieces of the shield. In break they fly away from the boss and fall.
    local broken=(p.extra or 0)>=1
    local gone=0
    if p.act=='break' then
      local at=p.at or 1
      if at>=1 or p.free then at=.42 end
      gone=max(.0001,(p.u-at)/.3)
      broken=p.u>=at
    end
    for i=0,WEDGES-1 do
      local n,a=SHARD+i,i*TAU/WEDGES
      local my,mz=-sin(a)*R*.6,cos(a)*R*.6
      spot(n,GUARD,0,my,mz)
      if broken and not left[i] then
        if gone>=1 or gone<=0 then Z[n]=0
        else
          local t=gone
          local x,y,z=B.where(n,G)
          local ox,oy=B.along(GUARD,0,G)
          local qx,qy=x-hx,y-hy
          local far=(9+4*(i%3))*(1-(1-t)*(1-t))
          joint(n,G,x+ox*far+qx*.25*t,y+oy*far+qy*.9*t,max(1.2,z+(10+3*(i%4))*t-(z+22)*t*t),sa+t*(3+i%3),sb+t*(4+i%2*3),sc+t*2)
          local k=1-ease((t-.72)/.28)
          stretch(n,k,k,k)
        end
      elseif broken then
        -- The three pieces that stay are a little loose.
        joint(n,GUARD,0,my,mz,0,.06*(i-5),.05*(i-5))
      end
    end
    spot(BACKING,GUARD,0,0,0) Z[BACKING]=broken and 0 or 1
    -- The ball of ice grows in the right hand.
    local rock=C[W.rock]
    if p.act=='throw' and B.landed() then rock=0 end
    x,y,z=B.where(HAND+1)
    joint(BALL,FORE+1,arm+4.6,0,-1.6,clock*.5,.4,0) stretch(BALL,rock,rock,rock) Z[BALL]=rock>.05 and 1 or 0
    -- Chips of ice jump where the oar, the shield or a foot lands.
    local t,cx1,cy1,start=0,0,0,3
    if fall>0 then t,start=(fall-.6)/.2,13 cx1,cy1=-6,0
    elseif p.act=='heavy' then t=K.after(p,.55,.2) x,y=B.where(TOOL,G) local u,v=B.along(TOOL,0,G) cx1,cy1=x+u*20,y+v*20
    elseif p.act=='slam' then t=K.after(p,.55,.2) cx1,cy1=B.where(GUARD,G)
    elseif p.act=='stomp' then t=K.after(p,.55,.2) cx1,cy1=B.where(FOOT+1,G) end
    K.burst(CHIP,CHIPS,t,cx1,cy1,start,1.9,9)
    for i=0,CHIPS-1 do if Z[CHIP+i]>0 then local k=Z[CHIP+i] local a,b,c=B.where(CHIP+i,G) joint(CHIP+i,G,a,b,c,i*2,t*9+i,0) Z[CHIP+i]=k end end
    -- The storm of snow goes out of the mouth in one stream.
    local storm=keep(C[W.puff],0,1)
    if storm>.03 then
      local mx,my,mz=B.where(MOUTH)
      local u,v,q=B.along(HEAD,0)
      local run=p.act=='breath' and p.u*7 or p.time*2
      for i=0,PUFFS+FLAKES-1 do
        local f=puffs[i%7+1]
        local snow=i>=PUFFS
        local t=(run+i*(snow and .41 or 1/PUFFS))%1
        local far,wide=2+(snow and 27 or 28)*t,1+8.5*t
        spot(SNOW+i,0,mx+u*far-v*f[1]*wide,my+v*far+u*f[1]*wide,max(1.5,mz+q*far+f[2]*wide*.7+1.5*t))
        -- A puff starts and ends without a size, so nobody sees its way back to the mouth.
        local soft=min(1,(1-t)*3,t*9)
        Z[SNOW+i]=storm*(snow and 1.3 or f[3]*(.45+1.7*t))*soft*soft
      end
      -- A veil of fine snow goes farther than the puffs and gets wide.
      for i=0,VEIL-1 do
        local t=(run*.8+i/VEIL)%1
        local far,side=5+37*t,((i*.618)%1-.5)*16*t
        spot(GALE+i,0,mx+u*far-v*side,my+v*far+u*side,max(5,mz+q*far-7*t+((i*.38)%1)*7*t))
        local r=(6+15*t)*Rig.k
        Poses.puff(GALE+i,r,0,r*.72,storm*.6*min(1,(1-t)*2.4,t*6))
      end
    else
      for i=0,PUFFS+FLAKES-1 do Z[SNOW+i]=0 end
      for i=0,VEIL-1 do Z[GALE+i]=0 end
    end
  end
  local base={hip=-.6,fore=0,lean=.1,nod=-.16,r={-1.02,.7,-1.75,.4},tool={1.5,-.05,0},l={-.95,.72,1.7,.3},shield={.42,.06,0},fl={2.4,.9},fr={-2.4,1}}
  local function moves(o)
    local function roll(hip,side,arm) return {hip=hip,left=1.6*side,roll=-.07*side,side=-.04*side,cock=.07*side,turn=.08*arm,lean=.16,nod=-.06,r={-1.02+.2*arm,.72,-1.75,.4},tool={1.46,-.05},l={-.95-.12*arm,.72,1.7,.3},shield={.4+.06*arm,.08,.03*side}} end
    local function charge(hip,side,arm) return {hip=hip,left=1.2*side,roll=-.05*side,turn=.1*arm,lean=.36,nod=-.2,brow=1,r={-.8+.16*arm,.8,-1.9,.5},tool={1.05,-.1},l={-.6,.8,1.05,.4},shield={.12,.12,.04*side}} end
    local behind={hip=-3,fore=.4,lean=.2,turn=-.3,yaw=-.12,nod=.06,brow=1,l={-.42,.72,.32,.4},shield={.05,-.06,0},r={-.4,.72,-2,.7},tool={.5,.2},fl={4,1.2},fr={-3.2,1.5}}
    local down={hip=-6.6,fore=.4,lean=.46,nod=.16,lid=.4,jaw=.25,r={-.5,.78,-.8,.5},tool={1.5,0},l={-1.05,.8,1.5,.3},shield={.6,.1,.1},fl={4.4,1.6},fr={-5,1.4,1.1}}
    local free={stow=1,fist=-.4}
    return {
      rest={{0,{}},{.24,{hip=-1,heave=1,lean=.08}},{.4,{gaze=.22,nod=-.05}},{.5,{gaze=.24,heave=.2}},{.66,{lid=.1}},{.7,{lid=1}},{.75,{gaze=-.12,heave=1,hip=-1}},{.9,{gaze=-.16}}},
      alert={{hip=-1.8,fore=.4,lean=.2,nod=-.08,brow=1,r={-.62,.72,-1.8,.6},tool={1,-.1},l={-.62,.76,1,.35},shield={.15,.05,0},fl={3.6,1.1},fr={-3,1.3}}},
      walk={{0,roll(-1,0,-1)},{1/4,roll(.4,1,0)},{2/4,roll(-1,0,1)},{3/4,roll(.4,-1,0)}},
      run={{0,charge(-1.6,0,-1)},{1/4,charge(.2,1,0)},{2/4,charge(-1.6,0,1)},{3/4,charge(.2,-1,0)}},
      blow={{
        {hip=0,fore=-1.2,lean=-.06,turn=-.6,yaw=-.15,brow=1,r={1.35,.85,-1.5,.8},tool={2.1,-.3},l={-.6,.78,1.1,.35},shield={.3,0,0},fl={3.8,1.1},fr={-3,1.3}},
        {hip=-2.8,fore=1.9,lean=.36,turn=.4,yaw=.1,brow=1,jaw=.5,r={-.55,.78,-.4,.4},tool={-.24,.1},l={-1,.8,1.7,.35},shield={.8,.1,0},fl={5.4,1.2},fr={-3.6,1.3,.4}},
        {hip=-2.4,fore=2.2,lean=.38,turn=.6,yaw=.15,brow=.8,r={-.75,.92,.2,.4},tool={-.3,.6},l={-1,.8,1.8,.35},shield={.9,.1,0},fl={5.2,1.2},fr={-3.4,1.3,.3}}},{
        -- The second blow is a push with the shield.
        {hip=-1.6,fore=-1.4,lean=.02,turn=.5,yaw=.2,brow=1,l={-.5,.5,1.2,.4},shield={.4,0,0},r={-.9,.72,-1.8,.5},tool={1.3,-.2},fl={3,1.1},fr={-3,1.3}},
        {hip=-2.6,fore=3.2,lean=.34,turn=-.35,yaw=-.1,brow=1,jaw=.5,l={-.2,1,.4,.4},shield={0,-.12,0},r={-1.1,.8,-2,.5},tool={1.2,-.4},fl={5.6,1.2},fr={-3.8,1.3,.5}},
        {hip=-2.2,fore=2.4,lean=.28,turn=-.3,yaw=-.1,brow=.8,l={-.35,.9,.6,.4},shield={.1,-.05,0},r={-1.1,.8,-2,.5},tool={1.25,-.3},fl={5.2,1.2},fr={-3.4,1.3,.3}}}},
      -- Both hands bring the oar down. The shield hangs on the left arm.
      heavy={up={{.55,{hip=1,fore=-1.4,lean=-.2,nod=.02,brow=1,r={1.6,.9,-.7,.8},tool={2.35,0},l={.1,.72,1.7,.6},shield={.7,-.1,.1},jaw=.2,fl={3.4,1.2},fr={-3,1.3}},0,0},{1,{hip=1.2,fore=-1.2,lean=-.22,nod=.04,brow=1,r={1.8,.86,-.6,.8},tool={2.5,0},l={.2,.74,1.9,.6},shield={.8,-.15,.12},jaw=.35,fl={3.4,1.2,.3},fr={-3,1.3,.4}}}},
        hit={hip=-4.6,fore=2.8,lean=.84,nod=-.36,brow=1,jaw=.9,r={-.7,.88,-.4,.3},tool={-.5,0},l={-1.1,.85,2,.4},shield={1.1,.2,.1},fl={5.8,1.6},fr={-4.4,1.4,.7}},
        back={{0,{hip=-5.2,fore=3,lean=.92,nod=-.36,brow=1,jaw=.7,r={-.78,.9,-.4,.3},tool={-.55,0},l={-1.1,.85,2,.4},shield={1.1,.2,.1},fl={5.8,1.6},fr={-4.4,1.4,.7}},0,0},{.18,{hip=-4.4,fore=3.4,lean=.82,nod=-.34,brow=1,jaw=.3,r={-.72,.9,-.4,.3},tool={-.48,0},l={-1.05,.84,1.9,.4},shield={1.05,.2,.1},fl={5.8,1.6},fr={-4.4,1.4,.6}}},{.44,{hip=-4.4,fore=3,lean=.76,nod=-.28,brow=.7,heave=1,r={-.8,.9,-.5,.3},tool={-.42,0},l={-1,.8,1.8,.35},shield={.9,.15,.05},fl={5.6,1.4},fr={-4.2,1.4,.5}},0,0},{.78,{hip=-1.8,fore=.6,lean=.24,r={-.8,.8,-1.4,.5},tool={.8,-.1},fl={3.4,1},fr={-2.8,1.2}}}}},
      sweep={up={{.6,{hip=-2,lean=.12,turn=-1,yaw=-.5,brow=1,r={-.55,.92,-2.2,.5},tool={.02,-1.1},l={-.6,.7,.7,.4},shield={-.1,0,0},fl={4,1.3},fr={-3.2,1.5}},0,0},{1,{hip=-2.6,lean=.16,turn=-1.2,yaw=-.6,brow=1,r={-.55,.95,-2.3,.5},tool={.02,-1.3},l={-.6,.7,.6,.4},shield={-.15,0,0},fl={4,1.3},fr={-3.2,1.5}}}},
        hit={hip=-3.2,fore=1.6,lean=.3,nod=-.1,turn=.05,brow=1,jaw=.8,r={-.5,1,-.5,.4},tool={-.12,.05},l={-1,.85,2,.4},shield={.9,.1,.1},fl={4.6,1.3},fr={-3.4,1.5,.3}},
        back={{0,{hip=-2.8,fore=1.2,lean=.24,turn=1.1,yaw=.5,brow=1,jaw=.5,r={-.5,.96,.4,.4},tool={-.05,1.1},l={-1.1,.85,2.3,.4},shield={1.3,.1,.1},fl={4.6,1.3},fr={-3.4,1.5,.5}},0,0},{.44,{hip=-2.2,fore=.7,lean=.2,turn=.6,yaw=.25,brow=.6,heave=.8,r={-.7,.82,-.4,.4},tool={.5,.5},l={-1,.8,1.9,.35},shield={.8,.1,0},fl={4,1.1},fr={-3,1.3,.2}}}}},
      -- The shield goes up over the head, and its edge comes down in front of him.
      slam={up={{.55,{hip=.6,fore=-1,lean=-.16,turn=.25,brow=1,l={1.3,.9,.9,.8},shield={.3,-.5,.1},r={-.8,.72,-2,.5},tool={1.5,-.3},jaw=.2,fl={3,1.2},fr={-3,1.3}},0,0},{1,{hip=1.4,fore=-1.8,lean=-.26,turn=.3,brow=1,l={1.6,.96,.8,.8},shield={.3,-.75,.1},r={-.7,.72,-2.1,.5},tool={1.55,-.35},jaw=.4,fl={3,1.2,.3},fr={-3,1.3,.4}}}},
        hit={hip=-4.6,fore=3,lean=.66,turn=-.1,nod=-.3,brow=1,jaw=.9,l={-.72,1,.5,.3},shield={.1,.1,0},r={-1,.75,-2,.4},tool={1.15,-.4},fl={5.2,1.6},fr={-4,1.4,.6}},
        back={{0,{hip=-5,fore=3,lean=.72,turn=-.1,nod=-.3,brow=1,jaw=.7,l={-.78,1,.5,.3},shield={.1,.12,0},r={-1,.75,-2,.4},tool={1.1,-.4},fl={5.2,1.6},fr={-4,1.4,.6}},0,0},{.18,{hip=-4,fore=2.8,lean=.6,nod=-.26,brow=1,jaw=.3,l={-.72,1,.55,.3},shield={.12,.08,0},r={-.95,.75,-1.9,.4},tool={1.2,-.4},fl={5.2,1.6},fr={-4,1.4,.5}}},{.45,{hip=-4,fore=2.4,lean=.56,nod=-.2,brow=.6,heave=1,l={-.78,.95,.7,.3},shield={.2,.06,0},r={-.95,.75,-1.9,.4},tool={1.2,-.3},fl={5,1.4},fr={-3.8,1.4,.4}},0,0}}},
      -- The oar goes into the snow beside him. Ice grows in the right hand, and he throws it.
      throw={up={{.24,also(free,{hip=-1.6,lean=.12,turn=-.2,brow=.6,rock=.05,r={-.35,.62,-.5,.6},l={-.6,.76,1.4,.35},shield={.4,.05,0},fl={3,1.1},fr={-3,1.3}}),0,0},{.58,also(free,{hip=-2,lean=.2,nod=.12,turn=-.25,brow=1,rock=.9,r={-.3,.66,-.7,.6},l={-.6,.76,1.4,.35},shield={.4,.05,0},fl={3,1.1},fr={-3,1.3}}),0,0},{1,also(free,{hip=.2,fore=-2,lean=-.2,turn=-.8,yaw=-.25,brow=1,rock=1,jaw=.3,r={1.25,.92,-1.9,.8},l={-.3,.82,1,.4},shield={.2,0,0},fl={3.6,1.2,.2},fr={-3.4,1.4}})}},
        hit=also(free,{hip=-2.6,fore=3,lean=.38,turn=.5,yaw=.15,nod=-.1,brow=1,jaw=.8,rock=1,fist=-1.1,r={.1,1,-.3,.4},l={-1,.8,1.9,.35},shield={.8,.1,0},fl={5.6,1.4},fr={-3.8,1.4,.6}}),
        back={{0,also(free,{hip=-3,fore=2.8,lean=.46,turn=.75,yaw=.2,nod=-.1,brow=1,jaw=.5,rock=1,fist=-1.1,r={-.7,.96,.4,.4},l={-1,.8,1.9,.35},shield={.9,.1,0},fl={5.6,1.4},fr={-3.8,1.4,.6}}),0,0},{.4,also(free,{hip=-2,fore=1.2,lean=.24,turn=.3,brow=.5,rock=.5,r={-.9,.85,-.8,.4},l={-.95,.76,1.8,.3},shield={.6,.08,0},fl={4,1.2},fr={-3,1.3,.2}})},{.62,{hip=-1.4,lean=.18,stow=.8,rock=0,r={-.75,.85,-2.2,.4}}},{.78,{hip=-1,lean=.14,r={-.9,.75,-1.9,.4}}}}},
      -- A deep breath, and then a storm of snow for as long as the pose stays.
      breath={mark=.42,{.2,{hip=-.6,fore=-1.4,lean=-.14,nod=-.2,heave=1.8,brow=.8,r={-1.05,.75,-2.1,.5},tool={1.4,-.3},l={-.95,.8,2.1,.45},shield={.8,.05,0},fl={3,1.1},fr={-3,1.3}},0,0},{.36,{hip=0,fore=-2,lean=-.28,nod=-.4,heave=2.8,brow=1,jaw=.3,r={-1,.78,-2.2,.55},tool={1.4,-.35},l={-.9,.82,2.2,.5},shield={.9,.05,0},fl={3,1.1},fr={-3,1.3}}},{.42,{hip=-2,fore=1.4,lean=.24,nod=-.12,heave=1.6,brow=1,jaw=1.1,puff=1,r={-1.1,.8,-2.2,.5},tool={1.3,-.4},l={-1.3,.96,3.3,.45},shield={1.5,.1,0},fl={4.8,1.3},fr={-3.6,1.4,.3}},1.8,0},{.84,{hip=-2.8,fore=2,lean=.38,nod=-.18,heave=-.8,brow=1,jaw=1,puff=.95,r={-1.15,.8,-2.2,.5},tool={1.25,-.4},l={-1.35,.96,3.3,.45},shield={1.5,.1,0},fl={4.8,1.3},fr={-3.6,1.4,.35}},0,0},{.92,{hip=-2.2,fore=1,lean=.3,nod=0,jaw=.2,puff=0,r={-1.1,.76,-2,.45},tool={1.35,-.2},l={-1,.76,1.9,.4},shield={.7,.08,0},fl={4,1.1},fr={-3,1.3,.2}}},
        more=function(C,u,g) local k=g*ease((u-.42)/.04)*ease((.86-u)/.04) C[W.gaze]=C[W.gaze]+.3*k*sin((u-.42)*15) C[W.turn]=C[W.turn]+.12*k*sin((u-.42)*15) C[W.jaw]=C[W.jaw]-.1*k*(1+sin(u*120)) end},
      stomp={up={{.6,{hip=.4,left=2.4,lean=-.1,side=-.14,roll=-.05,brow=1,r={-.6,.76,-2.1,.6},tool={1.5,-.4},l={-.4,.85,2,.5},shield={.7,0,-.1},fl={1,.8},fr={4.6,1,-.35,8}},0,0},{1,{hip=.9,left=2.8,lean=-.18,side=-.18,roll=-.06,brow=1,jaw=.3,r={-.5,.78,-2.2,.6},tool={1.5,-.45},l={-.3,.88,2.1,.5},shield={.8,0,-.12},fl={1,.8},fr={4.6,1,-.4,9.4}}}},
        hit={hip=-3.8,fore=1.2,lean=.4,nod=-.2,brow=1,jaw=.9,r={-1.1,.8,-2.1,.5},tool={1.1,-.5},l={-1,.85,2,.4},shield={.8,.15,.1},fl={-1.2,1.2},fr={5.4,1.4}},
        back={{0,{hip=-4.2,fore=1.2,lean=.44,nod=-.2,brow=1,jaw=.7,r={-1.1,.8,-2.1,.5},tool={1.1,-.5},l={-1,.85,2,.4},shield={.8,.15,.1},fl={-1.2,1.2},fr={5.4,1.4}},0,0},{.18,{hip=-3,fore=1,lean=.34,nod=-.15,brow=1,jaw=.3,r={-1.05,.8,-2,.5},tool={1.2,-.4},l={-.98,.82,1.9,.4},shield={.7,.1,.05},fl={-1.2,1.2},fr={5.4,1.4}}},{.4,{hip=-3.2,fore=.8,lean=.34,brow=.6,heave=.8,fl={-1,1.2},fr={5,1.3}},0,0}}},
      roar={{.2,{hip=-2.6,lean=.42,nod=.3,brow=1,lid=.5,heave=1,r={-.9,.62,-1.6,.5},tool={1.6,-.1},l={-.8,.62,1.2,.4},shield={.5,.1,0},fl={3.6,1.2},fr={-3,1.3}},0,0},{.36,{hip=.6,fore=.4,lean=-.22,nod=-.46,brow=1,jaw=1.1,r={.4,.84,-2.1,.7},tool={1.6,-.34},l={.1,.92,2.2,.6},shield={1.1,-.25,.2},fl={3.6,1.5},fr={-3,1.6}},1.8,0},{.8,{hip=.2,fore=.7,lean=-.16,nod=-.4,brow=1,jaw=1,r={.3,.84,-2.1,.7},tool={1.55,-.34},l={.05,.92,2.2,.6},shield={1.1,-.2,.2},fl={3.6,1.5},fr={-3,1.6}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.03*k*sin(u*86) C[W.cock]=C[W.cock]+.05*k*sin(u*86+1) C[W.jaw]=C[W.jaw]-.14*k*(1+sin(u*86)) end},
      guard={enter={{1,behind}},stay={{0,behind},{.3,also(behind,{hip=-3.4,heave=1})},{.6,also(behind,{gaze=.2,shield={.12,-.06,.03}})},{.85,also(behind,{hip=-3.4,gaze=-.1,heave=1})}},
        go={{0,also(behind,{hip=-3.6,turn=-.36})},{1/4,also(behind,{hip=-2.4,left=1.2,roll=-.04})},{2/4,also(behind,{hip=-3.6,turn=-.24})},{3/4,also(behind,{hip=-2.4,left=-1.2,roll=.04})}},
        blow={{hip=-2,fore=-.6,lean=.06,turn=-.7,yaw=-.2,brow=1,l={-.42,.72,.4,.4},shield={.1,-.06,0},r={1.1,.85,-1.6,.8},tool={1.7,-.3},fl={4,1.2},fr={-3.2,1.5}},{hip=-3,fore=1.8,lean=.34,turn=.3,yaw=.1,brow=1,jaw=.5,l={-.6,.8,1.3,.4},shield={.6,0,0},r={-.4,.8,-.4,.4},tool={-.2,.05},fl={5.4,1.2},fr={-3.6,1.5,.4}},{hip=-2.8,fore=2,lean=.34,turn=.5,yaw=.1,brow=1,l={-.6,.8,1.3,.4},shield={.6,0,0},r={-.7,.92,.1,.4},tool={-.2,.5},fl={5.2,1.2},fr={-3.4,1.5,.3}}}},
      -- A blow hits the shield, and the ice flies apart. He looks at the boss that is left.
      ['break']={mark=.42,{.16,{hip=-2.6,fore=-.4,lean=.12,brow=1,l={-.3,.75,.5,.45},shield={0,-.1,0},r={-.8,.75,-2,.5},tool={1.1,-.3},fl={3.6,1.2},fr={-3.2,1.4}},0,0},{.42,{hip=-2.4,fore=-1.4,lean=-.04,nod=-.1,brow=1,jaw=.4,l={-.1,.7,.6,.5},shield={0,-.2,.1},r={-.7,.78,-2.1,.5},tool={1.2,-.4},fl={3.4,1.2},fr={-3.4,1.4}},1.4,1.8},{.52,{hip=-2,fore=-3.2,lean=-.34,turn=.4,nod=-.3,brow=-1,jaw=1,l={.5,.8,1.9,.7},shield={.9,-.5,.6},r={-.2,.85,-2.2,.7},tool={1.6,-.6},fl={1.4,1.2,-.2},fr={-4.6,1.5}},0,0},{.72,{hip=-2,fore=-.8,lean=.2,turn=.15,gaze=.3,nod=.24,brow=-.6,jaw=.2,l={-.3,.6,.9,.5},shield={.3,-.5,.3},r={-1,.75,-1.9,.5},tool={1.4,-.2},fl={2.6,1.1},fr={-3.2,1.3}},0,0},{.86,{hip=-1.8,lean=.18,gaze=.25,nod=.2,brow=1,l={-.35,.62,.9,.5},shield={.3,-.45,.3},fl={2.6,1.1},fr={-3,1.3}}}},
      kneel={enter={{.45,{hip=-3,fore=-.4,lean=.36,nod=.1,jaw=.4,r={-.6,.8,-1.2,.5},tool={1.5,0},l={-1,.76,1.6,.3},shield={.5,.1,0},fl={4,1.4},fr={-3.6,1.3,.4}}},{1,down}},stay={{0,down},{.3,also(down,{heave=1.8,lean=.4,nod=.06})},{.55,also(down,{lean=.5,nod=.22,lid=.7})},{.8,also(down,{heave=1.8,lean=.4,nod=.04,lid=.2})}}},
      flinch={{.16,{hip=-1.6,fore=-2.6,lean=-.22,turn=.3,side=.08,nod=-.2,cock=.1,brow=-.8,lid=.7,jaw=.6,r={-.6,.8,-2.2,.6},tool={1.7,-.5},l={-.2,.75,1.4,.6},shield={.4,-.2,.2},fl={1,1,-.2,1},fr={-4.2,1.3}},0,0},{.6,{hip=-1.8,fore=-.6,lean=.22,nod=.1,brow=.8,l={-.7,.76,1.3,.4},shield={.3,.05,0}}}},
      look={{.2,{gaze=.6,turn=.12,left=.8},0,0},{.42,{gaze=.65,turn=.13,left=.8,lid=.2},0,0},{.62,{gaze=-.6,turn=-.12,left=-.8},0,0},{.85,{gaze=-.65,turn=-.13,left=-.8},0,0}},
      -- He beats the oar on the rim of the shield, three times.
      drum={{.16,{hip=-1,turn=.25,brow=.6,r={-.35,.78,-.9,.6},tool={1.5,.35},l={-.6,.7,.9,.35},shield={.25,0,0}}},{.26,{hip=-1.4,turn=.35,brow=.6,r={-.35,.76,-.5,.6},tool={1.35,.7},l={-.6,.7,.9,.35},shield={.3,0,.05}},1.6,0},{.38,{hip=-.8,turn=.2,brow=.6,r={-.3,.8,-1,.6},tool={1.55,.2},l={-.6,.7,.9,.35},shield={.25,0,0}}},{.48,{hip=-1.4,turn=.35,brow=.8,r={-.35,.76,-.5,.6},tool={1.35,.7},l={-.6,.7,.9,.35},shield={.3,0,.05}},1.6,0},{.6,{hip=-.6,turn=.2,brow=.8,r={-.25,.8,-1,.6},tool={1.6,.15},l={-.6,.7,.9,.35},shield={.25,0,0}}},{.7,{hip=-1.6,turn=.38,brow=1,jaw=.7,r={-.35,.76,-.45,.6},tool={1.3,.75},l={-.6,.7,.9,.35},shield={.32,0,.07}},1.8,0}},
      -- He breathes out a cloud and wipes the ice from his brow.
      huff={{.24,{hip=-.4,lean=0,nod=-.2,heave=2},0,0},{.46,{hip=-1.2,lean=.18,nod=.04,heave=-.4,jaw=.6,puff=.32},0,0},{.62,{hip=-1.2,lean=.16,puff=0}},{.8,{gaze=.12,cock=.08}}},
      -- He sinks on his knees, holds himself on the oar for a last breath, and falls on his back. The ground jumps.
      fall={{0,{}},{.1,{hip=-.4,fore=-2,lean=-.3,nod=-.4,brow=-1,jaw=1,r={-.1,.85,-2.1,.6},tool={1.7,-.4},l={-.2,.8,1.8,.6},shield={.8,-.2,.2},fl={1.4,1.1},fr={-3.6,1.4}}},{.26,{hip=-6.8,fore=.6,lean=.5,nod=.2,brow=-.6,jaw=.4,lid=.5,r={-.45,.8,-.8,.5},tool={1.5,0},l={-1.1,.85,1.6,.3},fl={4.4,1.6},fr={-5,1.4,1.1}},1.4,0},{.4,{hip=-6.2,fore=.2,lean=.1,nod=-.3,brow=-.6,jaw=.6,r={-.4,.82,-.9,.5},tool={1.5,0},l={-1.1,.85,1.8,.3},fl={4.4,1.6},fr={-5,1.4,1.1},puff=.2},0,0},{.48,{hip=-5.6,fore=-1,lean=-.14,nod=-.36,jaw=.8,lid=.5,r={0,.9,-1.6,.5},l={-.4,.9,2,.5},fl={4,1.6},fr={-3.6,1.6,.8}}},
        {.6,{hip=0,lean=-.05,nod=-.2,pitch=-1.5,px=11,pz=6.6,jaw=.7,lid=.6,r={-.5,.96,-2.5,.3},l={-.6,.96,2.6,.3},fist=-.6,palm=-.6,fl={1.4,2,.2,1.6},fr={-.6,2.2,.4,.8}},2.2,0},{.655,{hip=0,lean=-.04,nod=-.05,pitch=-1.42,px=11,pz=7.4,lid=1,jaw=.4,r={-.7,.96,-2.6,.3},l={-.8,.96,2.7,.3},fist=-.5,palm=-.5,fl={1.2,2,.2,1},fr={-.6,2.2,.4,.5}}},{.72,{hip=0,lean=-.04,nod=-.02,gaze=.2,pitch=-1.55,px=11,pz=6.2,lid=1,jaw=.3,r={-1,.96,-2.6,.3},l={-1,.96,2.7,.3},fist=-.4,palm=-.4,fl={1,2.1,.3,.4},fr={-.6,2.3,.4,.2}},0,0},{1,{hip=0,lean=-.04,nod=-.02,gaze=.26,pitch=-1.56,px=11,pz=6.1,lid=1,jaw=.25,r={-1.05,.96,-2.6,.3},l={-1.05,.96,2.7,.3},fist=-.4,palm=-.4,fl={1,2.1,.3,.4},fr={-.6,2.3,.4,.2}},0,0}}
    }
  end
  M.hrym=B.plan{acts={'flinch','roar','heavy','sweep','slam','throw','breath','stomp','guard','break','kneel','look','drum','huff'},
    idle={{'look',3.4},{'drum',2.6},{'huff',3}},held=.7,
    base=base,moves=moves,draw=draw,place=place,falls=3,anger=true,fine=true,gait={34,60,1.1},fast=.6,face=.26,
    measure=function(m,o) return {step=1.2,armed=true,long=20,hip=13.2,sh=26,shin=5.7,arm=7.2,w=1.6} end}
end
