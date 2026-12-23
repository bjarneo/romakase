-- The captives of the Chain Works: people in rags with iron on their necks, hands and feet. They have the body and the walk of people, and
-- movements of their own. e.extra=1 is a captive without chains.
local P={}
local sin,cos,pi,max,min,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.sqrt
local TAU=2*pi
function P.models(M,kit)
  local Rig,Poses,Fire,ROOT=kit.Rig,require 'poses',require 'more.firstflame.fire',kit.ROOT
  local bump,mix,place=Poses.bump,Poses.mix,Poses.place
  local function ease(u) return Poses.ease(0,1,u) end
  local limb,egg,tri=Rig.limb,Rig.egg,Rig.tri
  local joint,spot,aim,stretch,N,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.N,Rig.Z
  -- The nodes of a person, as in models.lua. The nodes from CUFF on belong to this file.
  local HIP,CHEST,THIGH,SHIN,FOOT,FORE,HAND=1,3,6,8,10,14,16
  local CUFF,ANKLE,DRAG,HAUL,TAIL,RING,PILE,COLLAR=160,162,164,168,175,178,179,180
  local DRAGS,HAULS,TAILS=4,7,3
  local LINK=2.2                                 -- The length of a link.
  local AHEAD,LOW=19,3                           -- The ring in the ground, to which the chain of the work goes.

  -- The movements of the arms, the legs and the back. models.lua tells what the fields of a key pose mean.
  -- They take hold of the chain far ahead, and then the whole back pulls.
  local function phase(u,p) return TAU*(u<1 and u*2 or p.time*.5) end
  function M.gestures.chain_work(m,o,pose)
    return {curve=function(u,p)
      local a=phase(u,p)
      local v=.5-.5*cos(a) v=v*v*(3-2*v)
      return 1-v,v,0,max(0,sin(a))*.6 end,
      pose{hip=-1.6,fore=2.4,lean=.62,nod=-.25,r={-.35,.97,-.2},l={-.35,.86,.2},fl={5,.6},fr={-4.6,.6,.55}},
      pose{hip=-3.2,fore=-3.4,lean=-.34,nod=.3,r={-1.25,.5,-.2},l={-1.15,.6,.25},fl={5,.6,-.18},fr={-4.6,.6,.1},jaw=.35},
      nil,
      pose{side=.05,turn=.12}}
  end
  -- They lift both hands and look at them, then the arms go up, and they turn to the way out.
  function M.gestures.chain_free(m,o,pose)
    return {curve=function(u) return ease(u/.16)*(1-ease((u-.56)/.12)),bump(.56,.68,.8,.96,u),bump(.24,.3,.36,.48,u),bump(.8,.9,.93,1,u) end,
      pose{hip=-.6,lean=.12,nod=.42,r={-.3,.6,-.5,.1},l={-.3,.6,.5,.1}},
      pose{hip=.8,lean=-.16,nod=-.4,r={1.3,.95,-1.6,.6},l={1.3,.95,1.6,.6},fl={0,.4},fr={0,.4},jaw=1},
      pose{hip=-.5,r={.1,.1,-.35},l={.1,.1,.35},nod=.1},
      pose{hip=-1.4,fore=2,lean=.3,turn=-.3,gaze=.3,r={-.2,.7,-.4},l={-1.9,.6,.8},fl={4,.2},fr={-4,.2,.6}}}
  end
  -- They are small on the ground, with the arms over the head.
  function M.gestures.chain_cower(m,o,pose)
    return {curve=function(u,p) return 1,sin(u<1 and u*190 or TAU*p.time*8)*.7+.3*sin(TAU*p.time*3) end,
      pose{hip=(m.thigh+1.6-m.hip)/m.leg,fore=-1,lean=.78,nod=.75,fl={4.2,.4,.1},fr={-5.6,.2,1.25},r={2.05,.5,-.6,.9},l={2.15,.48,.6,.9}},
      pose{side=.02,turn=.03,cock=.04,hip=.12}}
  end
  local names={work='chain_work',free='chain_free',cower='chain_cower'}

  -- The options of a look are those of a person, and those of the chains and of the torn cloth: iron, iron2, torn, torn2
  -- and rope. long2 is the length of the torn cloth. With strap, the chest is bare below one band of cloth.
  local function build(s,o)
    M.human.build(s,o)
    local m,iron,lite=s.m,o.iron,o.iron2
    s.fine=true
    -- The steps of a person: the way of one cycle in a walk and in a run, the speeds of both, and the most cycles in one second.
    m.stride={27*m.leg,60*m.leg,23,112,4.5}
    -- Torn cloth hangs from the hips, longer on one side.
    s.node=HIP
    local w=m.w
    for i=0,7 do
      local a,b=i*TAU/8,(i+1)*TAU/8
      local c=(a+b)*.5+.12*(i%3-1)
      local l=(i%3==0 and 6.8 or i%3==1 and 4.6 or 5.6)*(o.long2 or 1)
      tri(s,{3.5*w*cos(a),4.2*w*sin(a),1.6},{3.5*w*cos(b),4.2*w*sin(b),1.6},{4.6*w*cos(c),5.2*w*sin(c),1.6-l},i%2==0 and o.torn or o.torn2)
    end
    egg(s,0,0,1.7,3.7*w,4.4*w,.8,o.rope)
    s.node=CHEST
    if o.strap then
      -- The band goes over the left shoulder, on the front and on the back, and a torn end hangs from it.
      egg(s,0,0,1.5,2.75,2.95,2.2,o.skin)
      for d=-1,1,2 do limb(s,.6*d,3.6*w,1.4,2.7*d*w,-1.6*w,-4.2,1.5,2.2,o.torn) end
      tri(s,{3.7*w,1.2*w,-1.6},{4.6*w,-2.2*w,-4},{4.4*w,1.9*w,-6.4},o.torn2,1)
    else
      -- The shirt has a dark patch, and a corner of it hangs down.
      tri(s,{3.9*w,.4*w,-.4},{3.7*w,3*w,-1.2},{4.3*w,1*w,-4.2},o.torn2,1.2)
      tri(s,{-3.7*w,-.6*w,-.6},{-3.5*w,2.6*w,-2},{-4.2*w,-1*w,-4.6},o.torn2,1.2)
    end
    -- A ring of iron around the neck, with two links that hang from it.
    s.node=COLLAR egg(s,0,0,0,2.95,3.1,.85,iron) limb(s,2.8,0,-.4,3.9,0,-1.9,.62,.62,lite) limb(s,3.9,0,-1.9,4.2,0,-3.7,.5,.5,iron)
    -- Iron on the hands and the feet, and a chain between the feet.
    for i=0,1 do
      s.node=CUFF+i limb(s,-.45,0,0,.45,0,0,1.85,1.85,iron)
      s.node=ANKLE+i limb(s,-.45,0,0,.45,0,0,1.95,1.95,iron)
    end
    local function links(n,count) for i=0,count-1 do s.node=n+i if i%2==0 then limb(s,0,0,0,LINK,0,0,.72,.72,iron) else limb(s,.1,-.5,0,LINK-.1,.5,0,.62,.62,lite) end end end
    links(DRAG,DRAGS) links(HAUL,HAULS) links(TAIL,TAILS)
    s.node=RING limb(s,0,0,0,0,0,3.4,1.1,.8,iron) limb(s,0,-1.6,3.4,0,1.6,3.4,.8,.8,lite)
    -- The iron that lies on the ground after it opens.
    s.node=PILE for i=0,3 do local a=i*1.9 limb(s,1.2*cos(a),1.8*sin(a),.7,2.6*cos(a+.9),3*sin(a+.9),.7,.72,.72,i%2==0 and iron or lite) end
  end
  -- Lay count links from one place to another one, with a sag.
  local function span(n,count,x,y,z,a,b,c,sag)
    local px,py,pz=x,y,z
    for i=1,count do
      local v=i/count
      local qx,qy,qz=mix(x,a,v),mix(y,b,v),mix(z,c,v)-sag*sin(pi*v)
      if z>=0 then qz=max(.6,qz) end
      local dx,dy,dz=qx-px,qy-py,qz-pz
      local l=max(.05,sqrt(dx*dx+dy*dy+dz*dz))
      aim(n+i-1,ROOT,px,py,pz,dx/l,dy/l,dz/l) stretch(n+i-1,l/LINK,1,1)
      px,py,pz=qx,qy,qz
    end
  end
  local function move(s,p)
    local act,u,k,fall=p.act,p.u or 0,p.k or 0,p.fall
    local freed=(p.extra or 0)%2>=1
    p.act=names[act] or act
    M.human.move(s,p)
    p.act=act
    -- The iron opens in the movement free and falls to the ground.
    local drop=0
    if act=='free' and k>0 then freed,drop=u>.26,u end
    local on=freed and 0 or 1
    spot(COLLAR,CHEST,.1,0,3) Z[COLLAR]=on
    for i=0,1 do
      local x,y,z=place(FORE+i,0,0,0)
      local a,b,c=place(HAND+i,0,0,0)
      local dx,dy,dz=a-x,b-y,c-z
      local l=max(.1,sqrt(dx*dx+dy*dy+dz*dz))
      aim(CUFF+i,ROOT,mix(x,a,.74),mix(y,b,.74),mix(z,c,.74),dx/l,dy/l,dz/l) Z[CUFF+i]=on
      x,y,z=place(SHIN+i,0,0,0) a,b,c=place(FOOT+i,0,0,0)
      dx,dy,dz=x-a,y-b,z-c
      l=max(.1,sqrt(dx*dx+dy*dy+dz*dz))
      aim(ANKLE+i,ROOT,a+dx/l*1.7,b+dy/l*1.7,c+dz/l*1.7,dx/l,dy/l,dz/l) Z[ANKLE+i]=on
    end
    if freed then for i=0,DRAGS-1 do Z[DRAG+i]=0 end
    else
      local x,y,z=place(ANKLE,0,-1.8,0) local a,b,c=place(ANKLE+1,0,1.8,0)
      local way=sqrt((a-x)^2+(b-y)^2+(c-z)^2)
      span(DRAG,DRAGS,x,y,z,a,b,c,fall>.3 and 0 or max(0,3.4-way*.16))
    end
    -- The chain of the work goes from a ring in the ground through both hands, and its end hangs down.
    local hold=act=='work' and (u<1 and k*ease(u/.1)*(1-ease((u-.9)/.1)) or k) or 0
    local size=hold>.35 and 1 or 0
    if size>0 then
      local a,b,c=place(HAND,0,0,0) local x,y,z=place(HAND+1,0,0,0)
      local gx,gy=AHEAD,0
      if p.goal then local tile=22.63/s.m.size gx,gy=p.goal[1]*tile,p.goal[2]*tile end
      -- The hand that is farther ahead takes the chain first.
      if x>a then a,b,c,x,y,z=x,y,z,a,b,c end
      spot(RING,ROOT,gx,gy,0)
      local v=TAU*(u<1 and u*2 or p.time*.5)
      span(HAUL,HAULS-1,gx-.6,gy,LOW+.4,a,b,c,.5+1.1*max(0,cos(v)))
      span(HAUL+HAULS-1,1,a,b,c,x,y,z,0)
      span(TAIL,TAILS,x,y,z,x-3.4+1*sin(v),y-1.4,.7,-.4)
    end
    for i=0,HAULS+TAILS do Z[HAUL+i]=size end
    -- The pile falls from the hands and stays until the captive runs.
    local lie=drop>.26 and 1 or 0
    if lie>0 then
      local z=mix(14,0,min(1,((drop-.26)/.1)^2))
      joint(PILE,ROOT,5.4,.4,z+.9*bump(.36,.39,.4,.44,drop),drop<.36 and drop*20 or 7.2,0,0)
    end
    Z[PILE]=lie*(1-ease((drop-.9)/.1))
    -- The rules can place the ring of the chain far away with e.goal.
    Fire.closer(COLLAR,150,.2)
  end
  M.captive={build=build,move=move,acts={'flinch','work','free','cheer','cower','kneel','sit','look','shift','scratch','fold'}}
end
-- The times of the movements: free 3, cheer 2, flinch .5. The chains open after a quarter of free, so set e.extra=1 at its end.
-- The holds are work and cower. In work, the chain comes from e.goal, or from a ring in the ground .8 tiles ahead.
function P.motion(T) T.clocks.captive=.95 end
function P.cast(add)
  local iron={iron=0x6e6a78,iron2=0x8a8694,rope=0x5a4632}
  local function person(name,o)
    for k,v in pairs(iron) do o[k]=v end
    o.boots,o.sleeve,o.fore=o.skin,o.skin,o.skin
    add(name,'captive',o,60,56)
  end
  person('captive',{skin=0xc98a5e,shirt=0x7a6650,legs=0x4c4038,hair=0x3a2a22,beard=0x3a2a22,torn=0x8a7356,torn2=0x655442,wide=.95,strap=true,chest=0xc98a5e})
  person('captive_woman',{skin=0xe6b088,woman=true,shirt=0x66746e,legs=0x54605c,hair=0x9a5a32,style='long',torn=0x66746e,torn2=0x54605c,wide=.92,long2=1.35})
  person('captive_elder',{skin=0xf0c8a4,shirt=0x8c7a5c,legs=0x5c4c3c,hair=0xd8d4cc,beard=0xe0dcd4,lean=1.8,torn=0x9a8a6c,torn2=0x74644a,wide=.92,long2=1.15,strap=true,chest=0xf0c8a4})
end
return P
