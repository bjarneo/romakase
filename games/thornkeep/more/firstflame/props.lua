-- The great sword and the chain of Surtar as bodies of their own. They have the shapes that he holds in his hands, so one of them can
-- leave his hand and become a body on the ground or in the air.
-- surtar_sword
--   On the ground, it stands with its point in the floor and burns. In the air, it turns around itself. With a glide of 1, it flies with
--   its point ahead. The movement land lets it come down from above, and shake makes it tremble before it flies back.
--   In its fall the fire goes out, and black iron stays.
-- surtar_chain and works_chain
--   Without a movement, the chain lies in a ring. The pose taut holds it tight from its place to e.goal, which counts tiles forward and
--   to the left. lash throws it to e.goal and pulls it back. With e.extra=1 the far end is at the height of the wrists of Surtar.
local P={}
local sin,cos,pi,max,min,sqrt,floor,atan=math.sin,math.cos,math.pi,math.max,math.min,math.sqrt,math.floor,math.atan2
local TAU=2*pi
function P.models(M,kit)
  local Rig,Poses,Fire,ROOT=kit.Rig,require 'poses',require 'more.firstflame.fire',kit.ROOT
  local ease,bump,mix,place=Poses.ease,Poses.bump,Poses.mix,Poses.place
  local limb,egg,tri,dot=Rig.limb,Rig.egg,Rig.tri,Rig.dot
  local joint,spot,aim,stretch,N,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.N,Rig.Z
  local tongue,lick,closer=Fire.tongue,Fire.lick,Fire.closer

  do
    local SWORD,EDGE,SPINE,BURN,FOOT,CRACK,ROCK,SPARK,SMOKE,GLOW=1,2,3,4,16,24,27,31,34,36
    local BURNS,FEET,ROCKS=6,4,4
    local LEAN,HIGH=.2,29                        -- The lean of the blade in the floor, and the height of the hand.
    local rocks={{3.4,1.2,1.5},{-2.8,2.6,1.2},{1.2,-3.6,1.35},{-3.2,-1.6,1}}
    local feet={{1.8,1.6,8.6},{-1.8,1.4,7.4},{.6,-2,8},{-1.6,-1.6,6.4}}
    local function build(s,o)
      local m=s.m
      m.size,m.stride,m.tread,m.leg=o.k or 1,{30,30,30,30,1},5,1
      m.falls,m.flap,m.rate=1.6,1.6,30
      m.lamps={{EDGE,.6,0,0,54}}
      s.fine=true
      Fire.sword(s,SWORD,EDGE,SPINE,o)
      for i=0,BURNS-1 do tongue(s,BURN+2*i,i%2==0 and o.fire2 or o.fire,i%2==0 and o.fire3 or nil) end
      for i=0,FEET-1 do tongue(s,FOOT+2*i,i%2==0 and o.fire or o.fire2,i%2==0 and o.fire2 or nil) end
      for i=0,2 do s.node=CRACK+i limb(s,.1,0,0,.62,.08,0,.95,.6,o.fire2,true) limb(s,.62,.08,0,1,-.05,0,.6,.1,o.fire,true) end
      for i=0,ROCKS-1 do s.node=ROCK+i egg(s,0,0,0,1.25,1,.85,i%2==0 and o.plate or o.c) end
      for i=0,2 do s.node=SPARK+i dot(s,0,0,0,i==1 and o.fire3 or o.fire2,1,3-i%2,3-i%2) end
      for i=0,1 do s.node=SMOKE+i Rig.mist(s,0,0,0,1,1,o.smoke) end
      s.node=GLOW Rig.pool(s,0,0,0,1,1,o.fire2)
    end
    local function move(s,p)
      local act,u,at,fall=p.act,p.u or 0,max(.01,p.at or 1),p.fall
      local slow,air=TAU*p.time*.25,(p.air or 0)*(1-fall)
      local t=TAU*u*3
      local lift,burst,wild=0,0,0
      if act=='land' then
        -- It falls out of the air. At the blow the floor breaks, and the fire jumps up.
        if at>=1 then at=.4 end
        lift=u<at and 70*(1-(u/at)^2) or 0
        burst=u<at and 0 or 1-ease(0,.8,(u-at)/(1-at))
      elseif act=='shake' then wild=(p.k or 0)*ease(0,.6,u) lift=2.6*wild end
      -- The fire stays small in the last part of the fall, and then it goes out.
      local heat=(1+.7*burst+.45*wild)*(1-ease(.1,.85,fall))
      s.fire=min(1.4,heat)
      local ground=lift<4 and 1-air or 0
      local yaw,rise=.5,-(pi/2-LEAN)
      local shiver=wild*.09*sin(u*170)+.16*burst*sin(u*60)
      local x,y,z=-HIGH*sin(LEAN),0,HIGH+lift-6
      -- In the air the sword turns end over end around its middle. In a glide the point is ahead.
      if air>0 then
        local spin,glide=(1-(p.glide or 0))*TAU*p.step,p.glide or 0
        local e=-spin
        local g=14*(1-glide)+20*glide
        x,y,z=mix(x,-g*cos(e),air),0,mix(z,24-g*sin(e),air)
        yaw,rise=mix(yaw,0,air),air<1 and mix(rise,e,air) or e
      end
      -- In the floor, only the part above the ground is visible.
      local long=ground>0 and lift<7 and air==0 and min(Fire.TIP-Fire.GRIP,(z+.6)/cos(LEAN)-Fire.GRIP) or Fire.TIP-Fire.GRIP
      Fire.hang(SWORD,x,y,z,yaw+shiver,rise+shiver*.5)
      -- The turn to the camera needs the place of the point in the axes of the root.
      spot(EDGE,SWORD,Fire.GRIP,0,0) stretch(EDGE,long,1,1) Z[EDGE]=heat>.03 and min(1,heat*1.6) or 0
      spot(SPINE,SWORD,Fire.GRIP,0,0) local bare=ease(.45,.85,fall) stretch(SPINE,long*(1+.5*bare),1.05,1.05+.9*bare)
      local bx,by,bz=cos(yaw)*cos(rise),sin(yaw)*cos(rise),sin(rise)
      local back=N[EDGE*12+9]>0 and -1 or 1
      for i=0,BURNS-1 do
        local v=.1+.155*i
        local side=(i%2==0 and 1 or -1)*1.5
        local wx,wy,wz=.1*sin(slow+i),0,1
        -- In the air the flames stay behind the way of the point.
        if air>0 then local g=p.glide or 0 wx,wy,wz=mix(wx,mix(-bz*1.4,-1.6,g),air),0,mix(wz,mix(bx*1.4,.35,g),air) end
        lick(BURN+2*i,EDGE,v,0,back*side,(9.6-.5*i)*(.35+.65*heat),(1.5-.08*i)*min(1,heat*2),wx,wy,wz,wx*.7,wy,wz+.3,slow*(9+i%3*2)+i*2.1+t*(3+i%2))
      end
      for i,e in ipairs(feet) do
        local g=ground*heat
        lick(FOOT+2*i-2,ROOT,e[1],e[2],.2,e[3]*(.3+.7*g)*(1+.6*burst),1.35*min(1,g*2),e[1]*.16*(1+2*burst),e[2]*.16*(1+2*burst),1,0,0,1,slow*(8+i%3*2)+i*1.7+t*(3+i%2))
      end
      for i=0,2 do
        local a=i*2.1+.5
        joint(CRACK+i,ROOT,1.2*cos(a),1.2*sin(a),.15,a,0,0) stretch(CRACK+i,(8.5-i)*(1+.35*burst),1,.3) Z[CRACK+i]=ground*min(1,heat)
      end
      for i,e in ipairs(rocks) do
        local h=burst*(1-burst)*30*(1+.3*i)
        joint(ROCK+i-1,ROOT,e[1]*(1+1.2*burst),e[2]*(1+1.2*burst),.5+h,i*1.3+burst*4,burst*5,0) Z[ROCK+i-1]=ground*e[3]
      end
      for i=0,2 do
        local v=p.time*.75+u*.9+i*.35
        v=v-floor(v)
        spot(SPARK+i,ROOT,(1+burst*8*(i-1))*2*sin(v*7+i*2)-10*air*v,3*cos(v*6+i),z*.5+4+20*v) Z[SPARK+i]=heat>.3 and v<.9 and 1 or 0
      end
      for i=0,1 do
        local v=p.time*.5+u*.4+i*.5
        v=v-floor(v)
        spot(SMOKE+i,ROOT,-1.5-4*v-16*air*v,2*sin(v*5+i*3),10+lift+24*v)
        Poses.puff(SMOKE+i,(2.6+3*v)*Rig.k,0,(3.4+4.4*v)*Rig.k,(.55+.4*fall)*sin(pi*min(1,v*1.15+.08))*(1-ease(.85,1,fall)*.7))
      end
      spot(GLOW,ROOT,0,0,.1)
      local r=13*(1+.05*sin(slow*6)+.4*burst)
      stretch(GLOW,r,r,1) Z[GLOW]=.75*min(1.4,heat)*max(ground,.4*(1-ease(6,60,lift)))
      -- A picture has a depth of 250 to both sides. The sword falls from a great height, so all its parts move back to the middle.
      local far=N[SWORD*12+11]
      far=far>90 and far-90 or far<-90 and far+90 or 0
      if far~=0 then for i=0,GLOW do N[i*12+11]=N[i*12+11]-far end end
    end
    M.great_sword={build=build,move=move,acts={'land','shake'}}
  end

  do
    -- The iron links stay when the fire goes out.
    local LINKS=16
    local LINK,IRON,HOOK,PEG,SPARK,GLOW=1,17,33,34,35,37
    local WRIST=28                               -- The height of the wrists of Surtar in his pose bound.
    local function build(s,o)
      local m=s.m
      m.size,m.stride,m.tread,m.leg=o.k or 1,{30,30,30,30,1},5,1
      m.falls,m.rate=1.4,30
      s.fine=true
      for i=0,LINKS-1 do
        if o.iron then
          s.node=IRON+i
          if i%2==0 then for d=-1,1,2 do limb(s,.2,d,0,Fire.LINK-.2,d,0,.6,.6,o.c) end else limb(s,-.4,0,0,Fire.LINK+.4,0,0,.76,.76,o.plate) end
        else
          Fire.link(s,LINK+i,i,o)
          s.node=IRON+i limb(s,-.3,0,0,Fire.LINK+.3,0,0,.5,.5,o.c)
        end
      end
      Fire.hook(s,HOOK,o.horn)
      s.node=PEG egg(s,0,0,.6,2.2,2.2,1.4,o.horn) limb(s,0,-1.8,1.4,0,1.8,1.4,.7,.7,o.edge)
      if not o.iron then
        m.lamps={{LINK+8,0,0,1,30}}
        for i=0,1 do s.node=SPARK+i dot(s,0,0,0,i==1 and o.fire3 or o.fire2,1,3-i,3-i) end
        s.node=GLOW Rig.pool(s,0,0,0,1,1,o.fire2)
      end
    end
    -- Return the place of the end of link i while the chain lies in a ring.
    local function ring(i)
      local a=i*.92
      local r=5.6-.1*i
      return r*cos(a),r*sin(a),1+(i>6 and .9 or 0)+(i>12 and .8 or 0)
    end
    -- These numbers belong to one picture, and move sets them: the place of the far end, the way to the left of the chain, how far the
    -- chain is on its line, the size and the phase of its wave, the number of the waves, and whether it flies.
    local gx,gy,gz,wx,wy,go,wave,phase,waves,whip=0,0,0,0,0,0,0,0,1,false
    -- The point i of the chain is between its place in the ring and its place on the line.
    local function point(i)
      local v=i/LINKS
      local a,b,c=ring(i)
      if go<=0 then return a,b,c end
      local w=sin(v*pi*waves+phase)*wave*sin(pi*v)
      -- The far links leave the ring first.
      local e=whip and min(1,go*(.35+.65*v)/(1-.65*(1-v)*go+1e-3)) or go
      local z=1.6+(gz-1.6)*v
      if gz>2 then z=z-(1.6-.4*wave)*sin(pi*v) end
      if whip then z=z+14*go*(1-go)*sin(pi*min(1,v*1.2)) end
      return mix(a,gx*v+wx*w,e),mix(b,gy*v+wy*w,e),max(1,mix(c,z,e))
    end
    local function move(s,p)
      local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
      local slow=TAU*p.time*.25
      local heat=1-ease(.1,.9,fall)
      s.fire=heat
      local tile=22.63/s.m.size
      local g=p.goal
      gx,gy=g and g[1]*tile or 4*tile,g and g[2]*tile or 0
      gz=(p.extra or 0)%2>=1 and WRIST or 1.6
      go,wave,phase,waves,whip=0,0,0,1,act=='lash'
      if act=='taut' then
        go=k
        if u<1 then go=k*ease(0,.16,u)*(1-ease(.84,1,u)) end
        wave=.5*sin(slow*3)
      elseif act=='lash' then
        if at>=1 then at=.4 end
        go=u<at and ease(at-.14,at,u)*.999 or 1-ease(.45,.95,(u-at)/(1-at))
        wave=u<at and 5*(1-go) or 4*bump(.45,.6,.8,1,(u-at)/(1-at))
        phase,waves=u*20,3
      end
      local far=sqrt(gx*gx+gy*gy)
      wx,wy=-gy/max(.1,far),gx/max(.1,far)
      local x,y,z=point(0)
      for i=0,LINKS do
        local a,b,c=point(i+1)
        local dx,dy,dz=a-x,b-y,c-z
        local l=max(.05,sqrt(dx*dx+dy*dy+dz*dz))
        if i<LINKS then
          for j=0,1 do
            local n=(j==0 and LINK or IRON)+i
            aim(n,ROOT,x,y,z,dx/l,dy/l,dz/l) stretch(n,l/Fire.LINK,1,1)
            if j==0 then Z[n]=min(1,max(0,heat*LINKS*1.3-i*1.3)) end
          end
          x,y,z=a,b,c
        else aim(HOOK,ROOT,x,y,z,dx/l,dy/l,min(0,dz/l)) end
      end
      local a,b,c=point(0)
      spot(PEG,ROOT,mix(a,0,go),mix(b,0,go),0) Z[PEG]=go>.02 and min(1,go*3) or 0
      if s.m.lamps then
        for i=0,1 do
          local v=p.time*.75+u*.9+i*.5
          v=v-floor(v)
          local a,b,c=point(3+9*i)
          spot(SPARK+i,ROOT,a,b+2*sin(v*7),c+12*v) Z[SPARK+i]=heat>.3 and v<.9 and 1 or 0
        end
        joint(GLOW,ROOT,gx*.5*go,gy*.5*go,.1,atan(gy,gx),0,0)
        local r=9*(1+.05*sin(slow*6))
        stretch(GLOW,r+far*.42*go,r*(1-.35*go),1) Z[GLOW]=.6*heat
      end
      closer(s.m.lamps and GLOW or PEG,150,.16)
    end
    M.great_chain={build=build,move=move,acts={'taut','lash'}}
  end
end
-- The times of the movements, as in surtar.lua. A sword on the ground stands in it and burns, and a sword with e.air flies.
--   surtar_sword: land 1.6@.6 falls from above, and the blow is the impact. shake 1 comes before the sword leaves the ground.
--                 With e.glide=1, the sword flies with its point ahead. Without it, the sword turns like a wheel.
--   surtar_chain and works_chain: lash 1.4@.6. The hold taut draws the chain from its place to e.goal, and e.extra=1 lifts that end
--                 to the wrists of Surtar.
-- A death takes 1.6 seconds for the sword, whose fire goes out, and 1.4 seconds for a chain, which falls to the ground.
function P.cast(add)
  local fire={c=0x2c262e,plate=0x3f3740,edge=0x9a5a2c,horn=0x3a3036,fire=0xec4a18,fire2=0xff8c24,fire3=0xffcf58,smoke=0x8a7c80,k=2.5}
  add('surtar_sword','great_sword',fire,120,90)
  add('surtar_chain','great_chain',fire,110,60)
  add('works_chain','great_chain',{iron=1,c=0x6a6670,plate=0x837e88,edge=0x9a6a3c,horn=0x4e4a56,k=2.2},110,60)
end
return P
