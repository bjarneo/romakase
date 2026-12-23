-- The figures of this pack: the bow of the hero, the masks of the market, and the people of the market with their dance, their drum,
-- their pots and one tail.
local P={}
local sin,cos,pi,max,min,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.sqrt
local TAU=2*pi
local function masks()
  local Clothes=require 'clothes'
  local form=Clothes.form
  if not form then return end
  local before={} for i,v in ipairs(Clothes.order.head or {}) do before[i]=v end
  -- A mask is a thin shell before the face. The hair stays visible.
  local function shell(orb,c) orb(1.7,0,-.1,1.75,3.05,3.25,c) end
  -- A rider with the largest gear has room for six shapes on his head, so each mask has six.
  form('head','foxmask',function(k)
    k.head() shell(k.orb,k.c)
    for y=-1,1,2 do k.bar(1.7,y*1.9,2.2,1.5,y*2.5,5.3,1.2,.25,k.f) k.bar(3.25,y*.8,.4,2.8,y*2.3,1.2,.55,.25,0x241a28) end
    k.bar(2.8,0,-1,5.1,0,-1.6,1.3,.5,k.c)
  end,{c=0xf6f0e4,f=0xd8402c,hair='full',up=3})
  form('head','onimask',function(k)
    k.head() shell(k.orb,k.c)
    k.orb(3.05,0,.7,.55,2.1,.6,0xffe06a)
    for y=-1,1,2 do k.bar(2,y*1.5,2.6,2.3,y*2.2,5.6,.95,.2,k.f) k.bar(3.3,y*1.3,-2.3,3.6,y*1.4,-.7,.45,.15,0xfff4dc) end
  end,{c=0xc83a2e,f=0xf0d060,hair='full',up=3})
  form('head','frogmask',function(k)
    k.head() shell(k.orb,k.c)
    k.orb(3.2,0,-.9,1.4,2.1,.9,k.f) k.orb(-.1,0,3.4,2.9,2.9,.6,0x2c3a2a) k.orb(-.1,0,3.7,2.1,2.1,.4,0x9adcea)
    for y=-1,1,2 do k.orb(3.2,y*1.4,.9,.65,.8,.85,0x201828) end
  end,{c=0x6aa84e,f=0xe8b84a,hair='full',up=2})
  -- No list gives a mask to a person by chance. The market is the place for them.
  Clothes.order.head=before
end
function P.models(M,kit)
  local Rig,Poses,ROOT=kit.Rig,require 'poses',kit.ROOT
  local bump,mix,place=Poses.bump,Poses.mix,Poses.place
  local function ease(u) return Poses.ease(0,1,u) end
  local limb,egg=Rig.limb,Rig.egg
  local aim,stretch,Z=Rig.aim,Rig.stretch,Rig.Z
  local HIP=1
  local TAIL,TAILS=160,5
  masks()
  -- The bow: the back is straight, the hands lie on the legs, and the head goes down last.
  function M.gestures.bow(m,o,pose)
    return {curve=function(u) return ease(u/.34)*(1-ease((u-.68)/.32)),ease((u-.18)/.22)*(1-ease((u-.6)/.24)) end,
      pose{hip=-.7,fore=-2.4,lean=.98,nod=-.1,r={-.75,.92,-.35,.1},l={-.75,.92,.35,.1},tool={-1.2,0},fl={.4,.3},fr={-.4,.3}},
      pose{nod=.55}}
  end
  local acts=M.human.acts
  local has for _,v in ipairs(acts) do if v=='bow' then has=true end end
  if not has then acts[#acts+1]='bow' end

  -- The dance of the market: two steps to the left, two to the right, and the hands clap over the head.
  local function beat(u,p,n,rate) return TAU*(u<1 and u*n or p.time*rate) end
  function M.gestures.fair_dance(m,o,pose)
    return {curve=function(u,p)
      local a=beat(u,p,3,.62)
      local v=.5-.5*cos(a) v=v*v*(3-2*v)
      return 1-v,v,max(0,sin(a*2))*.8,max(0,-sin(a*2))*.5 end,
      pose{hip=-1.4,lean=-.06,turn=.5,side=.14,nod=-.12,r={1.5,.9,-.9,.4},l={.35,.85,1.2,.3},fl={1.4,.4},fr={-1.4,2.6,.5}},
      pose{hip=-1.4,lean=-.06,turn=-.5,side=-.14,nod=-.12,r={.35,.85,-1.2,.3},l={1.5,.9,.9,.4},fl={-1.4,2.6,.5},fr={1.4,.4}},
      pose{hip=1.5,nod=-.1},pose{hip=-1.2,lean=.08}}
  end
  function M.gestures.fair_drum(m,o,pose)
    return {curve=function(u,p)
      local a=beat(u,p,4,1.24)
      local v=.5-.5*cos(a) v=v*v
      return 1-v,v,.4+.4*sin(a*.5) end,
      pose{hip=-1,lean=.12,nod=.1,r={1.25,.8,-.6,.7},l={-.35,.75,.5,.6},fl={1.4,.2},fr={-1.4,.2}},
      pose{hip=-1.5,lean=.2,nod=.2,r={-.35,.75,-.5,.6},l={1.25,.8,.6,.7},fl={1.4,.2},fr={-1.4,.2}},
      pose{turn=.16,side=.05}}
  end
  function M.gestures.fair_stir(m,o,pose)
    return {curve=function(u,p) local a=beat(u,p,2,.55) return 1,.5+.5*cos(a),.5+.5*sin(a) end,
      pose{hip=-.6,lean=.24,nod=.28,r={-.5,.7,-.5,.5},l={-.7,.6,.7,.6},fl={1.6,.2},fr={-1.2,.2}},
      pose{turn=.18,side=.06},pose{lean=.08}}
  end
  local names={dance='fair_dance',drum='fair_drum',stir='fair_stir'}
  local function build(s,o)
    M.human.build(s,o)
    if not o.tail then return end
    -- The tail of a fox below the coat, with a white end.
    for i=0,TAILS-1 do
      s.node=TAIL+i
      local a,b=({1.1,2,2.7,2.5,1.5})[i+1],({2,2.7,2.5,1.5,.3})[i+1]
      limb(s,0,0,0,3.4,0,0,a,b,Rig.finish and (i>2 and 0xfff2dc or o.tail)+Rig.finish.strand*16777216 or o.tail)
    end
  end
  local function move(s,p)
    local act=p.act
    p.act=names[act] or act
    M.human.move(s,p)
    p.act=act
    if not s.o.tail then return end
    local on=p.fall<.6 and 1 or 0
    local x,y,z=place(HIP,-3,0,-.5)
    local t=p.time
    for i=0,TAILS-1 do
      local u=i/(TAILS-1)
      local yaw=.75*sin(t*1.7-u*1.6)*(.4+u)+.3*sin(t*.63)
      local rise=mix(-.75,.85,u*u)+.12*sin(t*2.1-u)
      local a,b,c=-cos(rise)*cos(yaw),sin(yaw)*cos(rise),sin(rise)
      aim(TAIL+i,ROOT,x,y,z,a,b,c) Z[TAIL+i]=on
      x,y,z=x+a*3.1,y+b*3.1,max(1.6,z+c*3.1)
    end
  end
  M.fair={build=build,move=move,acts={'flinch','dance','drum','stir','bow','cheer','sit','look','shift','scratch'},idle={{'look',2.2},{'shift',2},{'scratch',2}}}
end
function P.cast(add)
  -- The chief of Drum Rock: larger, darker and with white hair.
  add('oni_chief','oni',{c=0x8a2030,front=0xa8383c,hair=0xd8d2c8,hair2=0xf4f0e6,horns=2,eye=0xffb02a,beard=true,strap=0xe0aa3c,k=1.95},84,90)
  local function person(name,o) add(name,'fair',o,60,56) end
  person('east_cook',{skin=0xd8a07a,woman=true,shirt=0xe8dcc0,robe=0x3a5a8a,trim=0xe8dcc0,hair=0x3a2a2a,style='topknot',apron=0xf0e4c8,belt=0xc8483a,wide=1.05})
  person('east_lampman',{skin=0xe0b088,shirt=0x4a6a52,legs=0x3a3a4a,hair=0xc8c4bc,beard=0xd8d4cc,belt=0xd8a03a,over='waistsash',overc=0xc8483a,lean=.6})
  person('east_farmer',{skin=0xb87a50,shirt=0x7a9a4a,legs=0x5a4a3a,hair=0x2a2226,helm='strawhat',belt=0x4a3426,wide=1.05})
  person('east_stranger',{skin=0xf0d0b0,woman=true,shirt=0x5a2a4a,robe=0x6a2f58,trim=0xe8b84a,hair=0xc86a34,style='long',helm='foxmask',belt=0xe8b84a,tail=0xd8743a})
  person('east_drummer',{skin=0xd09870,shirt=0xc8483a,legs=0x2a3a5a,hair=0x2a2226,style='tied',belt=0xf0e4c8,k=.8})
  person('east_dancer1',{skin=0xe0b088,woman=true,shirt=0xd85a4a,robe=0xd85a4a,trim=0xf4e4b8,hair=0x2a2226,style='topknot',helm='foxmask',belt=0x3a5a8a})
  person('east_dancer2',{skin=0xb87a50,shirt=0x3a5a8a,legs=0x2a2f42,hair=0x3a2a22,helm='onimask',belt=0xf0e4c8,over='waistsash',overc=0xe8b84a})
  person('east_dancer3',{skin=0xf0c8a4,woman=true,shirt=0x4a8a6a,robe=0x4a8a6a,trim=0xf4e4b8,hair=0x6a3a22,style='tied',helm='frogmask',belt=0xd85a4a})
  person('east_dancer4',{skin=0xd8a07a,shirt=0x7a4a7a,legs=0x3a2a42,hair=0x2a2226,style='tied',helm='foxmask',helmc=0x4a4a5a,helmf=0xf0d060,belt=0xe8b84a,over='waistsash',overc=0x3a5a8a})
end
return P
