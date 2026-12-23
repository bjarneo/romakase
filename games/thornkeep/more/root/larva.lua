-- The body of the wood grub: seven soft rings, a hard dark head with two jaws, and six short legs below the front.
-- A wave of humps carries it. Before it bites, its front rises and the jaws open. When it dies, it curls up on its side.
return function(M,kit)
  local R,TAU=kit.Rig,kit.TAU
  local sin,cos,max,min=math.sin,math.cos,math.max,math.min
  local egg,limb,dot=R.egg,R.limb,R.dot
  local joint,stretch=R.joint,R.stretch
  local RING,HEAD,JAW,LEG=1,8,9,11
  local thick={[0]=2.4,3.3,3.9,4.2,4.1,3.8,3.3}
  M.larva={acts={'flinch','heavy'},build=function(s,o)
    local m,c,fold,belly,hard=s.m,o.c,o.band,o.belly,o.hard or 0x5a3420
    m.size,m.stride=o.k or 1,{13,13,0,1,3}
    for i=0,6 do
      local r=thick[i]
      s.node=RING+i
      -- A dark fold lies between two rings, and a pale back catches the light.
      egg(s,-1.7,0,r*.94,1.1,r*.9,r*.88,fold) egg(s,0,0,r,2.35,r,r*.98,c) egg(s,.1,0,r*1.34,1.75,r*.66,r*.66,belly)
      for d=-1,1,2 do dot(s,.2,d*r*.93,r*1.02,fold,1.6) end
    end
    for d=-1,1,2 do limb(s,1.4,d*.9,3.4,2.4,d*1.2,4.4,.3,.1,fold) end
    s.node=HEAD
    egg(s,1.5,0,0,2.5,2.7,2.5,hard) egg(s,2.1,0,.9,1.8,2,1.4,o.shine or 0x8a5630)
    for d=-1,1,2 do dot(s,3,d*1.7,.5,0x140c0a,1.8) end
    for i=0,1 do local d=i==0 and 1 or -1 s.node=JAW+i limb(s,0,0,0,2.1,d*.7,-.2,.85,.6,hard) limb(s,2.1,d*.7,-.2,3.7,-d*.5,-.3,.6,.12,0x1c100c) end
    for i=0,5 do s.node=LEG+i limb(s,0,0,0,.5,(i%2==0 and 1 or -1)*1.7,-1.6,.62,.2,hard) end
  end,move=function(s,p)
    local act,k,u=p.act,p.act and p.k or 0,p.u or 0
    local wind,hit,follow,fall=p.wind,p.hit,p.follow,p.fall
    local a,slow=TAU*p.step,TAU*p.time
    local pace,run=p.pace,p.run
    local flinch=act=='flinch' and k or 0
    if act=='heavy' then wind=max(wind,k*max(0,1-u*1.4)) end
    local up=(wind*1.05-hit*.35-follow*.1+flinch*.35)*(1-fall)
    local live=1-fall
    local curl=1.02*fall
    -- The rings follow each other from the middle to the head and from the middle to the tail.
    local side=fall*1.45
    local base=RING+3
    local breath=.02*sin(slow*1.5)*live
    local function hump(i) return pace*(1.1+.5*run)*max(0,sin(a-i*.95)) end
    joint(base,0,-1.4-wind*1.6*live+hit*2.6,0,hump(3)*1.6*live+fall*1,0,0,side)
    stretch(base,1,1+breath,1-breath)
    local turn=.13*sin(slow*.5)*live*(1-pace)
    for i=4,6 do
      local w=hump(i)-hump(i-1)
      joint(RING+i,RING+i-1,3.25+hit*.4,0,w*.9*live,turn*.7+curl*.62,-up*.42-w*.12+(hit*.12),0)
    end
    for i=2,0,-1 do
      local w=hump(i)-hump(i+1)
      joint(RING+i,RING+i+1,-3.05,0,w*.9*live,(-turn-.1*pace*sin(a-i))-curl*.62,.05*w,0)
    end
    joint(HEAD,RING+6,2.2,0,3.1,turn*1.6+fall*.5,.22+wind*.55-hit*.5+.08*sin(slow*2)*live,0)
    local open=.12+.62*wind*live-.12*hit+.1*max(0,sin(slow*3))*live
    joint(JAW,HEAD,3.1,.9,-.6,open,.12,0) joint(JAW+1,HEAD,3.1,-.9,-.6,-open,.12,0)
    for i=0,5 do
      local ring,d=6-(i-i%2)/2,i%2==0 and 1 or -1
      joint(LEG+i,RING+ring,.6,d*1.8,1.4,.3*sin(a*2+i*1.3)*(pace+wind),0,0)
    end
  end}
end
