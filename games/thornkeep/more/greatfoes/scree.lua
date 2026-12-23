-- Old Scree: a part of the mountain that stands up. His plates have layers like a cliff, a pine grows on his left shoulder, water runs
-- out of a crack on his right side, and two fires burn deep in his head.
-- Movements: sleep is a pose that stays, in which he is only a hill with a tree, and wake leads out of it. crack breaks a plate off his
-- chest. e.extra is the number of lost plates, from 0 to 4. The rules raise it when they start crack, and that plate falls at the blow.
-- kneel is a pose that stays. He sinks on one arm, and the light in his chest is open for a blow.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
local HIP,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND=1,3,4,6,8,10,12,14,16
local CORE,PLATE,PINE,WATER,STONE,DUST,ROCK,FIRE,JAW,FINGER,SPRAY,FOAM=22,24,30,36,44,54,62,64,66,68,76,78
local PEBBLES,CLODS=8,6

return function(M,B,K)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond,cloth=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond,Rig.cloth
  local joint,aim,spot,stretch,Z,V=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z,Rig.weave
  local also,keep,block=K.also,K.keep,K.block
  -- The four plates of the chest: the middle of each one on the axes of the chest, its half width and height, and its turn.
  local plates={{8.6,4.6,-2.4,4.1,3.5,.34},{8.7,-4.4,-2.8,4.2,3.6,-.34},{8.2,3.6,-9,3.5,3.2,.28},{8.3,-3.8,-9.2,3.6,3,-.3}}
  local function draw(s,o,m)
    local arm=m.arm
    local stone,dark,layer,light=o.stone or 0x90897f,o.dark or 0x5f5a5e,o.layer or 0x9a7f6c,o.pale or 0xb2ab9c
    local moss,moss2,green=o.moss or 0x6f9440,0x4d7434,0x3fb48c
    local ember,flame=o.eye or 0xff8a2a,0xffe08a
    local seam=o.seam or 0x746d6a
    local bands=V.bands
    -- The legs: two short pillars on wide feet.
    for i=0,1 do
      local d=1-2*i
      s.node=FOOT+i
      block(s,{sides=5,seed=11+i,c=dark,rings={{-1.6,1.2,0,5.4,4.6},{2.6,.4,0,4,3.8}}})
      block(s,{sides=5,seed=21+i,c=stone,trim=seam,weave=bands,at={FOOT+i,SHIN+i,THIGH+i},rings={{1.8,0,0,3.4,3.4},{0,.4,0,4.1,4},{-.6,-.4,0,3.6,3.6}}})
      egg(s,2.8,d*.6,2.2,1.9,2.2,.9,moss)
    end
    -- The body: a hill of layers, wide at the shoulders, with crags on the back.
    s.node=CHEST
    block(s,{sides=6,seed=3,turn=0,c=stone,trim=layer,weave=bands,rough=.1,at={HIP,HIP,CHEST,CHEST,CHEST},
      rings={{-2.4,-.4,0,5.2,6.2},{3,0,0,6.6,8.2},{-7,-.2,0,8,10.6},{.6,-1,0,8.6,12},{5.6,-3,0,6,8}},lid=moss2})
    block(s,{sides=5,seed=5,c=light,trim=stone,weave=bands,rough=.2,rings={{2,-5,-3.4,4.6,5.2},{8.4,-5.6,-3.6,3.2,3.6},{13.4,-5,-3,.7,.8}}})
    block(s,{sides=5,seed=8,c=stone,trim=layer,weave=bands,rough=.2,rings={{2,-5,4,3.6,4.4},{8,-6,3.6,.8,1}}})
    egg(s,-4.6,2,6.6,2.8,3.4,1.3,moss2) egg(s,-6.8,-5.4,4.4,2.4,2.8,1.4,moss)
    -- Behind the plates burns the heart of the mountain.
    s.node=CORE egg(s,0,0,0,1.7,7.4,6.6,0x3c1a20) egg(s,.9,.3,-1.2,1.4,5.4,4.4,0xc8401c,true) egg(s,1.5,-.6,-2,1.2,3.6,2.7,ember,true) egg(s,2,.4,-2.6,1,1.9,1.4,flame,true)
    limb(s,1.4,-5.4,4.4,2.6,-3.4,-.6,1.1,.4,dark)
    for i,q in ipairs(plates) do
      s.node=PLATE+i-1
      local c=i%2==0 and light or K.tone(stone,1.12)
      local w,h=q[4],q[5]
      -- The front has an uneven edge. Three sides show how thick the plate is.
      cloth(s,{0,-w*.8,h},{0,w,h*.8},{0,w*.9,-h},{0,-w,-h*.8},c,bands,i%2==0 and stone or seam,.8)
      cloth(s,{-2.4,-w*.9,-h*.8},{-2.4,-w*.7,h},{0,-w*.8,h},{0,-w,-h*.8},dark,0,dark,.8) cloth(s,{0,w,h*.8},{-2.4,w*.95,h*.7},{-2.4,w*.8,-h*.9},{0,w*.9,-h},dark,0,dark,.8)
      cloth(s,{-2.4,-w*.7,h},{-2.4,w*.95,h*.8},{0,w,h*.8},{0,-w*.8,h},light,0,light,.8)
    end
    -- The arms are heavier than the legs. The fists are boulders.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i
      block(s,{sides=5,seed=31+i,c=light,trim=seam,weave=bands,rings={{-4.6,0,0,4.6,4.4},{1.4,.2,d*.6,5.6,5.4},{5.2,0,d*.6,3.4,3.2}},lid=i==1 and moss or stone})
      bond(s,ARM+i,1,0,-1,FORE+i,0,0,0,3.3,3,dark)
      s.node=FORE+i
      block(s,{sides=6,seed=41+i,along=true,c=stone,trim=layer,weave=bands,rings={{-1.8,0,0,3.4,3.4},{arm*.5,0,0,5.2,5},{arm*.95,0,0,4,4}}})
      for j=0,2 do limb(s,arm*(.25+j*.2),d*3.2,3,arm*(.12+j*.24),d*(5.4+j%2*1.2),6.2-j%2*1.6,1.15,.25,j==1 and 0x86dcae or green) end
      s.node=HAND+i egg(s,1.4,0,0,3.6,4,3.8,dark)
      for j=0,2 do bond(s,HAND+i,3,(j-1)*2.5,.4,FINGER+i*4+j,0,0,0,1.8,1.5,stone) end
    end
    -- The head: a low boulder with a deep crack, in which the two fires are.
    s.node=HEAD
    block(s,{sides=6,seed=51,turn=0,c=light,trim=layer,weave=bands,rough=.12,rings={{-5.6,2.6,0,4.2,4.4},{-1.4,2.8,0,5,5.4},{3.4,1.6,0,3.6,4}},lid=moss})
    egg(s,5.6,0,-1.7,2.4,4.5,1.7,0x1c1018)
    -- A slab of rock hangs over the eyes. Moss grows on it and hangs over its edge.
    cloth(s,{8.6,-5.2,2.9},{8.4,4.8,3.4},{8.9,4.4,.1},{9,-4.8,-.3},stone,0,stone,.6) cloth(s,{3,-4.6,4.6},{3,4.2,4.8},{8.4,4.8,3.4},{8.6,-5.2,2.9},light,0,light,.6)
    egg(s,4.8,-2.4,4.5,3.3,3.3,1.3,K.finish(moss2,'strand')) egg(s,6,1.9,4.1,3.1,2.7,1.2,K.finish(moss,'strand')) egg(s,8.3,-1.6,2.8,.9,1.9,1.3,K.finish(moss,'strand'))
    cloth(s,{8.4,4.8,3.4},{3,4.2,4.8},{3.4,5,.6},{8.9,4.4,.1},dark,0,dark,.6) cloth(s,{3,-4.6,4.6},{8.6,-5.2,2.9},{9,-4.8,-.3},{3.4,-5.4,.6},dark,0,dark,.6)
    for i=0,1 do s.node=FIRE+i ball(s,0,0,0,1.25,ember,true) ball(s,.6,0,.1,.75,flame,true) end
    s.node=JAW block(s,{sides=5,seed=57,turn=0,c=dark,rings={{-1.8,0,0,2.6,3.4},{1,.4,0,3.4,4.2}}}) for d=-1,1,2 do egg(s,3,d*1.7,1.4,.9,1,1.3,light) end
    -- The pine leans with the wind.
    bond(s,PINE,0,0,0,PINE+1,0,0,0,1.2,.9,0x6a4630)
    local needle,needle2=o.pine or 0x2f6b45,0x4b8c50
    s.node=PINE+1 limb(s,0,0,-2,0,0,4.4,4.6,.8,needle) limb(s,0,0,2.2,0,0,7.4,3.7,.6,needle2)
    s.node=PINE+2 limb(s,0,0,-1.4,0,0,3.4,3,.5,needle) limb(s,0,0,1.6,0,0,6.4,2.1,.2,needle2)
    -- The water: a ribbon with bright streaks that gets wider on its way down, a ring of foam where it lands, and spray.
    local wide={.7,1.25,1.7,2.3}
    for i=0,2 do
      local a,b=wide[i+1],wide[i+2]
      cloth(s,{-a,0,0,WATER+i},{a,0,0,WATER+i},{b,0,0,WATER+i+1},{-b,0,0,WATER+i+1},i==2 and 0xa9e0f0 or i==1 and 0x7cc4e2 or 0x62aad2,V.stripes+(i==2 and V.torn or 0),0xeefbff,.6)
    end
    s.node=FOAM Rig.wave(s,0,0,.1,1.6,1.6,2.2,0xe8fbff)
    for i=0,1 do s.node=SPRAY+i ball(s,0,0,0,.95,0xe8fbff,Rig.SHEEN) end
    -- Stones that fall, dust, and the rock that he throws.
    for i=0,PEBBLES-1 do s.node=STONE+i egg(s,0,0,0,1.1,.95,.85,i%3==0 and light or i%3==1 and stone or layer) end
    for i=0,CLODS-1 do s.node=DUST+i egg(s,0,0,0,1.3,1.4,1,i%3==0 and 0x857a66 or K.finish(i%2==0 and 0x62803e or moss2,'strand')) end
    s.node=ROCK block(s,{sides=5,seed=71,c=light,trim=layer,weave=bands,rings={{-4,0,0,3.4,3.6},{0,0,0,5,5},{4,0,0,3,3}},lid=stone})
    s.m.lamps={{HEAD,7,0,-1.5,26,{255,150,76}}}
  end
  local function place(s,p,C,D)
    local m=s.m
    local G=B.GROUND
    local arm,clock=m.arm,TAU*p.time
    local fall=p.fall
    local dead=ease((fall-.62)/.2)
    -- At the end the arms and the head break off and roll away from the body, so a heap of stones stays.
    local apart=ease((fall-.55)/.14)
    if apart>0 then
      for i=0,1 do
        local d=1-2*i
        local x,y,z=B.where(FORE+i,G)
        joint(FORE+i,G,x+(6-x+3*i)*apart,y+(d*(18-2*i)-y)*apart,max(4.4,z+(4.4-z)*apart),d*(.5+.9*i),.12*apart,d*.5*apart)
        x,y,z=B.where(HAND+i,G)
        joint(HAND+i,G,x+(16-5*i-x)*apart,y+(d*(17+5*i)-y)*apart,max(3.4,z+(3.4-z)*apart),d*.8,.5*apart,0)
      end
      local x,y,z=B.where(HEAD,G)
      joint(HEAD,G,x+(15-x)*apart,y+(1-y)*apart,z+(6-z)*apart+5*apart*(1-apart),C[W.gaze]-.5*apart,C[W.lean]+C[W.nod]+(.2-C[W.lean]-C[W.nod])*apart,-.42*apart)
    end
    -- The fires.
    local lid=max(keep(C[W.lid],0,1),dead)
    local jaw=max(0,C[W.jaw])
    local glow=(1+.08*sin(clock*3)+.05*sin(clock*5+1))*(1-lid)*(1+.35*max(0,C[W.brow]))
    for i=0,1 do
      local d=1-2*i
      spot(FIRE+i,HEAD,6.5,d*2.1,-1.5) stretch(FIRE+i,glow,glow,glow) Z[FIRE+i]=glow>.12 and 1 or 0
    end
    joint(JAW,HEAD,4,0,-5.2-1.8*jaw,0,.45*jaw,0)
    s.fire=(1-lid)*(1+.5*jaw)
    -- The plates. A lost plate is gone, and the one that breaks now turns over and falls.
    local lost=floor(keep(p.extra or 0,0,4))
    local open=p.act=='crack'
    local gone=0
    if open then
      lost=max(1,lost)
      local at=p.at or 1
      if at>=1 or p.free then at=.5 end
      gone=max(0,(p.u-at)/.3)
    end
    for i,q in ipairs(plates) do
      local n=PLATE+i-1
      if i<lost or i==lost and not open or gone>=1 and i==lost then Z[n]=0
      else
        local shake=0
        if i==lost and gone==0 then shake=C[W.pull] end
        joint(n,CHEST,q[1]+shake*(.7+.3*sin(clock*17)),q[2],q[3],q[6]+.1*shake*sin(clock*13),.06-(i>2 and .02 or .34)+shake*.2,0)
        if i==lost and gone>0 then
          -- The plate falls in front of the feet and lies there for a moment.
          local x,y,z=B.where(n,G)
          local t=min(1,gone*2)
          local g=t*t
          joint(n,G,x+9*t,y*1.2,max(1.3,z+7*t*(1-t)-(z-1.3)*g),q[6],.1+1.45*min(1,t*1.1),0)
          local k=1-ease((gone-.8)/.2)
          stretch(n,k,k,k) Z[n]=k>.02 and 1 or 0
        end
      end
    end
    local heart=(.9+.1*sin(clock*2.25))*(1-.75*dead)
    if open and gone>0 then heart=heart+.35*(1-min(1,gone)) end
    spot(CORE,CHEST,6.4,0,-5.6) stretch(CORE,1,heart,heart)
    Z[CORE]=(lost>0 or open) and 1 or 0
    -- The fingers close with the words fist and palm.
    for i=0,1 do
      local close=keep(.75+C[i==0 and W.palm or W.fist],0,1)
      for j=0,2 do spot(FINGER+i*4+j,HAND+i,5.6-2.6*close,(j-1)*(2.8-.5*close),-3.2*close-.2) Z[FINGER+i*4+j]=1-apart end
    end
    -- The pine stands upright, but it bends with the wind and with each step.
    local x,y,z=B.where(ARM)
    local ux,uy,uz=B.along(CHEST,2,0)
    spot(PINE,CHEST,-2.6,10.4,3.4)
    x,y,z=B.where(PINE)
    local sway=.05*sin(clock*.5)+.03*sin(clock*1.25+1)+.16*(p.gust or 0)
    local up=1-.75*ease((fall-.3)/.3)
    local gait=min(1,p.pace)*(1-fall)
    local own=.22+.5*ease((fall-.3)/.3)
    local dx=ux*own+keep((D[W.lean]-C[W.lean])*2.4+(D[W.pitch]-C[W.pitch])*2,-.6,.6)-.07*gait+sway*.5
    local dy=uy*own+keep((D[W.side]-C[W.side]+D[W.roll]-C[W.roll])*2,-.6,.6)+sway
    local jolt=keep((D[W.hip]-C[W.hip])*.03,-.2,.2)
    for j=1,2 do
      local n,bend,l=PINE+j,j==1 and 1 or 1.6,j==1 and 4.4 or 6.4
      local a,b,c=dx*bend,dy*bend,uz*own+(1-own)*up
      local q=1/max(.2,sqrt(a*a+b*b+c*c))
      a,b,c=a*q,b*q,c*q
      local px,py,pz=B.where(n-1)
      -- The node turns its axis z to the direction of the stem.
      aim(n,0,px+a*l,py+b*l,pz+c*l*(1-jolt),c,0,-a)
      joint(n,n,0,0,0,0,0,-b)
    end
    if fall>0 then B.above(PINE+1,2.6) B.above(PINE+2,2.4) end
    -- The water falls straight down from the crack in the right side.
    local flow=1-dead
    s.tide=p.time
    spot(WATER,CHEST,4.6,-9.6,1.2)
    x,y,z=B.where(WATER,G)
    local low=max(0,B.height(WATER,0,0,0))
    -- The ribbon shows its broad side to the player from each direction.
    for i=0,3 do
      local t=i/3
      local drop=low*t*(.4+.6*t)
      K.flat(WATER+i,G,x+2.6*t^.5+.4*t*sin(clock*1.5-i),y-2.8*t^.5+.5*t*sin(clock*2-i*1.7),max(.5,z-drop),0)
      Z[WATER+i]=flow>.05 and 1 or 0
      stretch(WATER+i,flow*(1+.12*sin(clock*2.5-i*2)),1,1)
    end
    local a,b=B.where(WATER+3,G)
    spot(FOAM,G,a,b,0) Z[FOAM]=flow
    for i=0,1 do
      local t=(p.time*1.75+i*.5)%1
      spot(SPRAY+i,G,a+(i==0 and 2.6 or -1.6)*t,b-(i==0 and 1.4 or 2.8)*t,.6+7*t*(1-t))
      Z[SPRAY+i]=flow*(1.15-.4*t)*min(1,t*6,(1-t)*5)
    end
    -- Stones fall off him while he moves hard. jar is their number and size.
    local rain=C[W.jar]
    for i=0,PEBBLES-1 do
      local n=STONE+i
      local land=(fall-.52-.014*i)/.09
      if land>0 then
        -- In the fall, boulders come down one after the other and stay. The first two cover the fists.
        local a,d=i*TAU/6+.5,i==0 and 1 or -1
        local x,y=-1+cos(a)*(13+3*K.chance(i,2)),sin(a)*(15+3*K.chance(i,3))
        if i<2 then x,y=i==0 and 18 or 13,d*(i==0 and 15 or 21) end
        local size=2.9+1.5*K.chance(i,6)
        land=min(1,land)
        spot(n,G,x,y,size*.55+17*(1-land*land)) Z[n]=size*min(1,land*3)
      elseif rain>.05 then
        local rate=p.act and p.u<1 and p.u*(p.act=='wake' and 7 or p.act=='flinch' and 1 or 4) or p.time*1.5
        if fall>0 then rate=fall*8 end
        local t=(rate+i*.37)%1
        local a=i*2.4
        local tall=B.height(CHEST,0,0,4)*(.6+.4*K.chance(i,4))
        local cx,cy=B.where(CHEST,G)
        local r=9+5*K.chance(i,2)+4*t
        local z=tall*(1-t*t*1.35)
        if z<.8 then z=.8+3*(t-.86)*(1-t)*8 end
        spot(n,G,cx+cos(a)*r,cy+sin(a)*r*1.15,max(.8,z))
        -- A stone starts and ends without a size, so nobody sees its way back up.
        Z[n]=min(1.5,rain*(1+.5*K.chance(i,6)))*min(1,(1-t)*5,t*9)^2
        -- In the fall it is gone before the boulder with the same number comes down.
        if fall>0 then Z[n]=Z[n]*keep(-.3-land*.7,0,1) end
        if Z[n]<.45 then Z[n]=0 end
      else Z[n]=0 end
    end
    -- Dust where a foot or a fist lands.
    local t,cx,cy,start=0,0,0,5
    if fall>0 then t,start=(fall-.56)/.2,10 cx,cy=B.where(CHEST,G)
    elseif p.act=='stomp' then t=K.after(p,.55,.22) cx,cy=B.where(FOOT+1,G)
    elseif p.act=='heavy' then t=K.after(p,.55,.22) local a,b=B.where(HAND,G) cx,cy=B.where(HAND+1,G) cx,cy=(a+cx)/2,(b+cy)/2
    end
    K.burst(DUST,CLODS,t,cx,cy,start,1.5,9)
    -- In his sleep the turf and a boulder lie against him, so no hand and no foot shows. sink is their size. After the fall, turf lies
    -- between the stones.
    local turf=C[W.sink]
    if fall>0 then turf=.72*ease((fall-.77)/.12) end
    if turf>.02 then
      local hx,hy=B.where(CHEST,G)
      for i=0,CLODS-1 do
        local a=(i+.5)*TAU/CLODS
        local k=turf*(3.9+1.3*K.chance(i,9))
        spot(DUST+i,G,hx-3+cos(a)*12.5,sin(a)*14.5,.4) stretch(DUST+i,k,k,k*.62) Z[DUST+i]=1
      end
    end
    -- The rock lies between both hands until he lets it go.
    local rock=C[W.rock]
    if p.act=='throw' and B.landed() then rock=0 end
    if turf>.02 and p.act~='throw' and fall==0 then
      joint(ROCK,G,13.5,-2,3.4*turf,.5,.1,.1) stretch(ROCK,turf*1.1,turf*1.5,turf*1.15)
    elseif rock>.04 then
      local ax,ay,az=B.where(HAND) local bx,by,bz=B.where(HAND+1)
      joint(ROCK,0,(ax+bx)/2+1.5,(ay+by)/2,(az+bz)/2,.4,C[W.lean],0)
      stretch(ROCK,rock,rock,rock)
    else Z[ROCK]=0 end
  end
  local base={hip=-1.4,fore=.4,lean=.2,nod=.06,r={-1.05,.86,-1.5,.35},l={-1.05,.86,1.5,.35},fl={2.4,2.2,0},fr={-1.6,2.2,0}}
  local function moves(o)
    local function tread(hip,side,arm) return {hip=hip,left=2.4*side,roll=-.09*side,side=-.04*side,turn=.16*arm,yaw=.05*arm,lean=.24,nod=.02,r={-1.1+.42*arm,.88,-1.5,.35},l={-1.1-.42*arm,.88,1.5,.35}} end
    local function charge(hip,side,arm) return {hip=hip,left=2*side,roll=-.08*side,turn=.2*arm,lean=.46,nod=-.12,brow=1,jaw=.4,r={-1+.6*arm,.9,-1.5,.35},l={-1-.6*arm,.9,1.5,.35}} end
    -- A hill: the hips are on the ground, the arms lie around the head, and the head hangs down.
    local hill={hip=-8.4,fore=-2,lean=1,nod=.62,lid=1,sink=1,fist=.2,palm=.2,r={-1.1,.52,-.45,.3},l={-1.1,.52,.45,.3},fl={3.2,4},fr={3.2,4}}
    local down={hip=-6.4,fore=.6,lean=.62,turn=.22,nod=.2,lid=.3,fist=.1,r={-1.25,.98,-1.1,.3},l={-.9,.7,.6,.35},fl={5,3},fr={-4.4,2.6,.8}}
    return {
      rest={{0,{}},{.25,{hip=-2,lean=.24,heave=1}},{.45,{gaze=.18,nod=.02}},{.55,{hip=-2,gaze=.2,lean=.24}},{.8,{gaze=-.16}}},
      alert={{hip=-2.4,fore=.8,lean=.36,nod=-.12,brow=1,r={-.8,.8,-1.5,.5},l={-.8,.8,1.5,.5},fl={3.2,2.6},fr={-2.6,2.8}}},
      walk={{0,tread(-2.2,0,-1)},{1/4,tread(-.4,1,0)},{2/4,tread(-2.2,0,1)},{3/4,tread(-.4,-1,0)}},
      run={{0,charge(-2.6,0,-1)},{1/4,charge(-.6,1,0)},{2/4,charge(-2.6,0,1)},{3/4,charge(-.6,-1,0)}},
      blow={{
        {hip=-1.6,fore=-1.4,lean=.02,turn=-.75,yaw=-.2,brow=1,r={.5,.9,-2,.7},l={-.9,.8,1.4,.4},fl={3.4,2.4},fr={-3,2.6}},
        {hip=-3.4,fore=3.4,lean=.5,turn=.45,yaw=.15,brow=1,jaw=.5,r={-.35,1,-.3,.4},l={-1.2,.8,1.6,.4},fl={5.4,2.6},fr={-3.6,2.6,.3}},
        {hip=-3,fore=2.6,lean=.44,turn=.7,yaw=.2,brow=1,r={-.7,.95,.5,.4},l={-1.2,.8,1.6,.4},fl={5,2.6},fr={-3.4,2.6,.2}}},{
        {hip=-1.6,fore=-1.4,lean=.02,turn=.75,yaw=.2,brow=1,l={.5,.9,2,.7},r={-.9,.8,-1.4,.4},fl={3.4,2.4},fr={-3,2.6}},
        {hip=-3.4,fore=3.4,lean=.5,turn=-.45,yaw=-.15,brow=1,jaw=.5,l={-.35,1,.3,.4},r={-1.2,.8,-1.6,.4},fl={5.4,2.6},fr={-3.6,2.6,.3}},
        {hip=-3,fore=2.6,lean=.44,turn=-.7,yaw=-.2,brow=1,l={-.7,.95,-.5,.4},r={-1.2,.8,-1.6,.4},fl={5,2.6},fr={-3.4,2.6,.2}}}},
      heavy={up={{.55,{hip=.4,fore=-1.4,lean=-.16,nod=-.02,brow=1,jar=.4,r={1.2,.97,-.8,.7},l={1.2,.97,.8,.7},fl={3,2.6},fr={-2.8,2.8}},0,0},{1,{hip=1,fore=-2.2,lean=-.28,nod=-.04,brow=1,jaw=.3,jar=.5,r={1.55,1,-.7,.7},l={1.55,1,.7,.7},fl={3,2.6,.2},fr={-2.8,2.8,.4}}}},
        hit={hip=-6,fore=4,lean=.92,nod=-.3,brow=1,jaw=.9,jar=.9,r={-1.05,1,-.5,.3},l={-1.05,1,.5,.3},fl={5.6,3},fr={-4,3,.6}},
        back={{0,{hip=-6.4,fore=4,lean=1,nod=-.3,brow=1,jaw=.7,jar=.9,r={-1.15,.98,-.5,.3},l={-1.15,.98,.5,.3},fl={5.6,3},fr={-4,3,.6}},0,0},{.16,{hip=-5.6,fore=3.8,lean=.9,nod=-.28,brow=1,jaw=.4,jar=.6,r={-1.05,.98,-.6,.3},l={-1.05,.98,.6,.3},fl={5.6,3},fr={-4,3,.5}}},{.45,{hip=-5.6,fore=3.2,lean=.86,nod=-.2,brow=.6,r={-1.15,.95,-.8,.3},l={-1.15,.95,.8,.3},fl={5.6,2.8},fr={-4,3,.4}},0,0},{.78,{hip=-2.6,fore=.8,lean=.36,r={-1.1,.88,-1.4,.35},l={-1.1,.88,1.4,.35},fl={3.4,2.4},fr={-2.4,2.6}}}}},
      sweep={up={{.6,{hip=-2.6,lean=.24,turn=-1,yaw=-.45,brow=1,jar=.3,r={-.6,.95,-2.5,.6},l={-.8,.6,.2,.4},fl={4,2.6},fr={-3,3}},0,0},{1,{hip=-3.2,lean=.28,turn=-1.25,yaw=-.55,brow=1,jar=.4,r={-.6,1,-2.7,.6},l={-.8,.6,.1,.4},fl={4,2.6},fr={-3,3}}}},
        hit={hip=-4,fore=2,lean=.46,nod=-.1,turn=.1,brow=1,jaw=.8,jar=.5,r={-.75,1,-.5,.4},l={-1,.85,1.8,.5},fl={4.6,2.6},fr={-3.4,3,.3}},
        back={{0,{hip=-3.6,fore=1.6,lean=.38,turn=1.15,yaw=.5,brow=1,jaw=.5,jar=.4,r={-.7,1,.7,.4},l={-1.2,.9,2.2,.5},fl={4.6,2.6},fr={-3.4,3,.5}},0,0},{.45,{hip=-3,fore=.8,lean=.3,turn=.6,yaw=.25,brow=.6,r={-.95,.9,-.5,.35},l={-1.15,.88,1.8,.4},fl={3.8,2.4},fr={-2.8,2.8,.2}}}}},
      stomp={up={{.6,{hip=0,left=3,lean=.04,side=-.14,roll=-.1,brow=1,jar=.3,r={-.4,.9,-2.2,.6},l={-.1,.9,2.2,.6},fl={.6,2},fr={4.2,2.4,-.3,7}},0,0},{1,{hip=.6,left=3.4,lean=-.04,side=-.18,roll=-.13,brow=1,jaw=.3,jar=.5,r={-.2,.95,-2.3,.7},l={.1,.95,2.3,.7},fl={.6,2},fr={4.4,2.4,-.35,8.6}}}},
        hit={hip=-4.6,left=-1.4,fore=1.6,lean=.5,nod=-.15,brow=1,jaw=.9,jar=1,r={-1,.95,-2,.5},l={-1,.95,2,.5},fl={-1.6,2.6},fr={5.4,3}},
        back={{0,{hip=-5,left=-1.4,fore=1.6,lean=.54,nod=-.15,brow=1,jaw=.7,jar=1,r={-1.05,.95,-2,.5},l={-1.05,.95,2,.5},fl={-1.6,2.6},fr={5.4,3}},0,0},{.18,{hip=-3.8,left=-1,fore=1.4,lean=.42,nod=-.1,brow=1,jaw=.3,jar=.6,r={-1,.92,-1.9,.45},l={-1,.92,1.9,.45},fl={-1.6,2.6},fr={5.4,3}}},{.4,{hip=-4,fore=1,lean=.42,brow=.6,r={-1.05,.9,-1.7,.4},l={-1.05,.9,1.7,.4},fl={-1.6,2.6},fr={5,2.8}},0,0}}},
      -- He tears a rock out of the ground, lifts it above the head and throws it.
      throw={up={{.22,{hip=-6,fore=2.2,lean=1,nod=-.2,rock=.2,fist=-.7,palm=-.7,jar=.3,r={-1.25,.97,-.7,.3},l={-1.25,.97,.7,.3},fl={4,3},fr={-2,3}},0,0},{.38,{hip=-5.4,fore=1.6,lean=.9,nod=-.16,rock=.9,fist=-.5,palm=-.5,jar=.8,brow=1,r={-1.1,.92,-.7,.3},l={-1.1,.92,.7,.3},fl={4,3},fr={-2,3}}},{.74,{hip=.2,fore=-1.4,lean=-.16,nod=-.05,rock=1,fist=-.5,palm=-.5,brow=1,jaw=.3,r={1.3,.94,-.75,.7},l={1.3,.94,.75,.7},fl={3,2.4},fr={-3,2.8}},0,0},{1,{hip=.6,fore=-2.4,lean=-.28,nod=-.05,rock=1,fist=-.5,palm=-.5,brow=1,jaw=.4,r={1.7,.95,-.75,.7},l={1.7,.95,.75,.7},fl={3,2.4},fr={-3,2.8,.3}}}},
        hit={hip=-3,fore=3,lean=.44,nod=-.12,rock=1,fist=-.9,palm=-.9,brow=1,jaw=.9,jar=.5,r={.3,1,-.7,.5},l={.3,1,.7,.5},fl={5.6,2.6},fr={-3.8,2.8,.5}},
        back={{0,{hip=-4,fore=3.2,lean=.66,nod=-.16,rock=1,fist=-.9,palm=-.9,brow=1,jaw=.6,jar=.4,r={-.6,1,-.8,.4},l={-.6,1,.8,.4},fl={5.6,2.6},fr={-3.8,2.8,.6}},0,0},{.45,{hip=-3,fore=1.4,lean=.42,brow=.5,fist=-.3,palm=-.3,rock=.6,r={-1,.9,-1.2,.35},l={-1,.9,1.2,.35},fl={4.4,2.4},fr={-3,2.8,.2}}},{.62,{hip=-2.4,fore=1,lean=.34,rock=0,r={-1.05,.88,-1.3,.35},l={-1.05,.88,1.3,.35},fl={3.6,2.4},fr={-2.6,2.6}}}}},
      roar={{.2,{hip=-4,lean=.62,nod=.3,brow=1,lid=.5,r={-1,.7,-1.1,.45},l={-1,.7,1.1,.45},fl={3.4,2.6},fr={-2.6,2.8}},0,0},{.38,{hip=.4,fore=.6,lean=-.14,nod=-.46,brow=1,jaw=1.2,jar=.8,fist=-.6,palm=-.6,r={-.05,.98,-2.3,.7},l={-.05,.98,2.3,.7},fl={3.4,2.8},fr={-2.6,3}},1.6,0},{.8,{hip=0,fore=.8,lean=-.08,nod=-.4,brow=1,jaw=1.1,jar=.8,fist=-.6,palm=-.6,r={-.12,.98,-2.35,.7},l={-.12,.98,2.35,.7},fl={3.4,2.8},fr={-2.6,3}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.025*k*sin(u*80) C[W.jaw]=C[W.jaw]-.14*k*(1+sin(u*80)) end},
      -- The plate shakes and breaks off. He bends over it, and the light inside is open.
      crack={mark=.5,{.18,{hip=-2.4,fore=-1.4,lean=.02,nod=-.2,brow=-1,jaw=.5,pull=.4,jar=.4,r={-.4,.6,-.7,.5},l={-.5,.6,.7,.5},fl={2,2.4},fr={-3,2.6}},0,0},{.42,{hip=-3,fore=-1.8,lean=-.08,nod=-.36,brow=-1,jaw=1,pull=1,jar=.7,fist=-.5,palm=-.5,r={-.2,.8,-1.9,.6},l={-.3,.8,1.9,.6},fl={2,2.4},fr={-3.4,2.8}}},{.5,{hip=-3.8,fore=-1,lean=-.12,nod=-.4,brow=-1,jaw=1.2,pull=1.2,jar=1,fist=-.7,palm=-.7,r={-.1,.9,-2.2,.7},l={-.2,.9,2.2,.7},fl={2,2.6},fr={-3.4,2.8}},1.6,0},{.72,{hip=-4.6,fore=0,lean=.5,nod=.3,brow=-.6,jaw=.4,jar=.4,r={-1.05,.7,-.8,.4},l={-1,.72,.9,.4},fl={2.4,2.8},fr={-3.2,2.8}},0,0},{.86,{hip=-3.6,lean=.4,nod=.16,brow=.6,r={-1.05,.8,-1.2,.4},l={-1.05,.8,1.2,.4},fl={2.4,2.4},fr={-2.6,2.6}}},
        more=function(C,u,g) local k=g*ease((u-.14)/.1)*ease((.52-u)/.04) C[W.side]=C[W.side]+.03*k*sin(u*110) C[W.turn]=C[W.turn]+.04*k*sin(u*90) end},
      kneel={enter={{.4,{hip=-3.4,fore=.4,lean=.36,nod=.1,jar=.4,r={-1,.95,-1.2,.35},l={-.95,.8,1,.35},fl={4,2.6},fr={-3.2,2.6,.3}}},{.8,{hip=-6.8,fore=.8,lean=.7,turn=.24,nod=.26,lid=.2,jar=.7,r={-1.3,1,-1.1,.3},l={-.9,.7,.6,.35},fl={5,3},fr={-4.4,2.6,.8}},0},{1,down}},
        stay={{0,down},{.3,also(down,{hip=-7,lean=.7,nod=.26})},{.5,also(down,{hip=-6.8,lean=.68,nod=.24,lid=.5})},{.8,also(down,{hip=-6.2,lean=.58,nod=.12,lid=.1})}}},
      sleep={enter={{.5,{hip=-4.6,fore=-.6,lean=.6,nod=.3,lid=.6,r={-1.2,.95,-1.1,.4},l={-1.2,.95,1.1,.4},fl={3.4,3},fr={-.4,3}}},{1,hill}},
        stay={{0,hill},{.45,also(hill,{hip=-7.3,lean=.83})}}},
      -- The fires light up. One arm goes to the ground, he pushes, he stands, and he shakes off what grew on him.
      wake={{0,hill,0,0},{.12,also(hill,{lid=.55,jar=.2})},{.2,also(hill,{lid=0,nod=.2,lean=.9,sink=.8,jar=.4})},{.3,also(hill,{hip=-7.6,sink=.3,lid=0,nod=-.05,lean=.72,turn=.3,jar=.7,r={-.5,.8,-1.6,.6},brow=.5})},
        {.38,also(hill,{hip=-7,fore=0,sink=0,lean=.84,turn=.35,nod=-.1,lid=0,jar=1,r={-1.2,1,-1.3,.4},brow=.6}),1.8,0},{.5,also(hill,{hip=-6.6,fore=.4,sink=0,lean=.86,turn=.3,nod=-.05,lid=0,jar=.6,r={-1.24,.98,-1.3,.4},brow=.8,fl={4.4,3},fr={-1,3.4,.4}})},
        {.68,{hip=-3.6,fore=.6,lean=.6,turn=.1,nod=.05,jar=1.1,brow=.6,r={-1.2,.95,-1.4,.35},l={-1.1,.9,1.5,.35},fl={3.6,2.6},fr={-2,2.8,.1}}},{.8,{hip=-.4,fore=0,lean=.04,nod=-.2,jar=1,brow=1,jaw=.5,r={-.8,.95,-2,.5},l={-.8,.95,2,.5},fl={3,2.4},fr={-2,2.6}},0,0},{.9,{hip=-1.6,lean=.2,nod=0,jar=.6,r={-1,.88,-1.7,.4},l={-1,.88,1.7,.4}}},
        more=function(C,u,g) local k=g*ease((u-.72)/.06)*ease((.95-u)/.08) C[W.turn]=C[W.turn]+.16*k*sin(u*62) C[W.cock]=C[W.cock]+.1*k*sin(u*62+.8) end},
      flinch={{.18,{hip=-2.4,fore=-2,lean=0,turn=.3,side=.08,nod=-.15,cock=.12,lid=.5,brow=-1,jar=.9,jaw=.4,r={-.6,.8,-1.9,.5},l={-.4,.8,1.7,.6},fl={1.4,2.2},fr={-3.8,2.6}},0,0},{.6,{hip=-2.6,fore=-.6,lean=.3,nod=.12,brow=.6,jar=.3,r={-1,.85,-1.6,.4},l={-.95,.85,1.5,.4}}}},
      look={{.2,{gaze=.5,turn=.14,nod=-.04},0,0},{.42,{gaze=.55,turn=.15,nod=-.04,lid=.1},0,0},{.62,{gaze=-.5,turn=-.14,nod=-.04},0,0},{.84,{gaze=-.55,turn=-.15,nod=-.04},0,0}},
      -- He shrugs, and stones roll off his shoulders.
      shrug={{.2,{hip=-2.4,lean=.3,nod=.12,r={-1.1,.8,-1.4,.3},l={-1.1,.8,1.4,.3}},0,0},{.36,{hip=-.4,lean=.08,nod=-.08,jar=.8,r={-.95,.9,-1.9,.55},l={-.95,.9,1.9,.55}},0,0},{.6,{hip=-1.8,lean=.22,jar=.5}},more=function(C,u,g) local k=g*ease((u-.3)/.05)*ease((.66-u)/.1) C[W.turn]=C[W.turn]+.12*k*sin(u*56) end},
      -- He knocks with a fist on the ground and hears how deep it is.
      knock={{.3,{hip=-4.6,fore=1,lean=.76,turn=.24,nod=-.06,r={-1.02,.85,-1,.3},l={-1,.7,1,.3},fl={3.6,2.6},fr={-2.2,2.8}},0,0},{.38,{hip=-5,fore=1,lean=.82,turn=.26,nod=-.04,r={-1.22,1,-1,.3},l={-1,.7,1,.3},fl={3.6,2.6},fr={-2.2,2.8}},2,0},{.48,{hip=-4.6,fore=1,lean=.76,turn=.24,r={-1.02,.85,-1,.3},l={-1,.7,1,.3},fl={3.6,2.6},fr={-2.2,2.8}},0,0},{.55,{hip=-5,fore=1,lean=.82,turn=.26,r={-1.22,1,-1,.3},l={-1,.7,1,.3},fl={3.6,2.6},fr={-2.2,2.8}},2,0},{.8,{hip=-4.8,fore=1,lean=.8,turn=.2,cock=.24,nod=.14,r={-1.2,.98,-1,.3},l={-1,.7,1,.3},fl={3.6,2.6},fr={-2.2,2.8}},0,0}},
      -- He sinks, holds himself with one arm, and falls into a hill of stones. The pine tips over.
      fall={{0,{}},{.12,{hip=-1,fore=-1.4,lean=-.14,nod=-.4,brow=-1,jaw=1.1,jar=1,fist=-.6,palm=-.6,r={0,.9,-2.2,.6},l={-.2,.9,2.1,.6},fl={2,2.4},fr={-3,2.6}}},{.3,{hip=-6,fore=.6,lean=.6,turn=.2,nod=.1,jaw=.4,brow=-1,jar=.8,r={-1.2,1,-1.2,.35},l={-.9,.8,1,.4},fl={4.4,3},fr={-4,2.8,.8}},1.4,0},{.42,{hip=-6.4,fore=.8,lean=.5,turn=.2,nod=-.3,jaw=.7,brow=-1,jar=.5,r={-1.2,1,-1.2,.35},l={-.5,.9,1.2,.4},fl={4.4,3},fr={-4,2.8,.8}},0,0},{.58,{hip=-8.6,fore=-1,lean=1.12,nod=.6,jaw=.2,lid=.5,jar=1.4,fist=-.3,palm=-.3,r={-1.4,.9,-1.7,.6},l={-1.4,.9,1.7,.6},fl={3.6,5},fr={3,5}},2.2,0},{.66,{hip=-8.2,fore=-1,lean=1.06,nod=.55,lid=.8,jar=.8,r={-1.4,.88,-1.7,.6},l={-1.4,.88,1.7,.6},fl={3.6,5},fr={3,5}}},{.8,{hip=-9,fore=-1,lean=1.16,nod=.66,lid=1,jar=.3,r={-1.44,.9,-1.8,.6},l={-1.44,.9,1.8,.6},fl={3.6,5.2},fr={3,5.2}},0,0},{1,{hip=-9,fore=-1,lean=1.16,nod=.66,lid=1,r={-1.44,.9,-1.8,.6},l={-1.44,.9,1.8,.6},fl={3.6,5.2},fr={3,5.2}},0,0}}
    }
  end
  M.scree=B.plan{acts={'flinch','roar','heavy','sweep','stomp','throw','crack','kneel','sleep','wake','look','shrug','knock'},
    idle={{'look',4},{'shrug',2.6},{'knock',3.4}},held=1.1,joins={wake='sleep'},
    base=base,moves=moves,draw=draw,place=place,falls=3,anger=true,gait={30,62,.75},fast=.4,face=.2,
    measure=function(m,o) return {step=1.35,hip=11.5,sh=25.5,shin=4.8,arm=8.6,w=2.1} end}
end
