-- Movements with a name, on a trial figure and its rider.
return function(kit)
  local G,check=kit.G,kit.check
  local motion=require 'motion'
  local Models=require 'models'
  local Rig=Models.kit.Rig
  Models.trial={acts={'roar','rear'},build=function(s) s.node=1 Rig.ball(s,0,0,5,4,0x808080) end,move=function(s,p) s.seen=p.act Rig.spot(1,0,0,0,5) end}
  local look=Models.look('trial',{})
  local e={x=300,y=300,fx=1,fy=0,def={time=1}}
  local now,keys,most=0,{},0
  local a
  local function go(t) for _=1,math.floor(t*60+.5) do now=now+1/60 e.pose=math.max(0,(e.pose or 0)-1/60) a=motion.update(e,look,now) keys[a.key]=true check('the key of a picture is exact',a.key%1==0 and a.key<2^53) most=math.max(most,a.pose.k) end end
  go(.1) check('no movement at first',not a.pose.act and a.pose.k==0)
  G.act(e,'roar',1,.5) go(.4) check('a movement shows',a.pose.act=='roar' and a.pose.k==1 and math.abs(a.pose.u-.4)<.03 and a.pose.wind>.5)
  go(.12) check('its blow lands',a.pose.hit>.8 or a.pose.follow>.5) go(.6) check('it ends in the normal pose',not a.pose.act and a.pose.k==0 and a.pose.hit==0)
  G.act(e,'roar',2) go(.5) check('a movement without a blow',a.pose.act=='roar' and a.pose.wind==0)
  G.act(e,'rear',1) go(.03) check('the last movement fades first',a.pose.act=='roar' and a.pose.k<1) go(.2) check('the next movement follows',a.pose.act=='rear')
  G.act(e,'unknown',1,.5) go(.3) check('an unknown movement shows a normal blow',not a.pose.act and a.pose.wind>.5) go(1)
  e.hold='rear' go(1) check('a pose stays',a.pose.act=='rear' and a.pose.k==1) e.hold=nil go(.3) check('the pose ends',not a.pose.act)
  e.air=60 go(.5) check('in the air',a.pose.air==1 and a.pose.pace==0) local beat=a.step go(.2) check('the wings beat',a.step~=beat)
  e.glide,e.bank=1,-1 go(1.5) check('a glide',a.pose.glide==1 and a.pose.bank==-1) G.act(e,'roar',1) go(.4) check('a movement in the air',a.pose.act=='roar' and a.pose.air==1)
  e.air=nil go(1) check('back on the ground',a.pose.air==0)
  local old=a.key e.extra=3 go(1/60) check('a new state needs a new picture',a.key~=old and a.pose.extra==3) e.extra=nil go(.1) check('most',most==1)
  -- The rider and the mount share one list. A movement that the rider does not know belongs to the mount.
  local own=Models.human.acts Models.human.acts={'roar'}
  local pair=Models.look('human',{weapon='sword',tip=17,mount={model='trial'}}) Models.human.acts=own
  check('a rider on another body plan',pair.body=='trial' and pair.acts.own==1 and #pair.acts==2)
  local out=require('ffi').new('tk_shape[?]',pair.shapes+4)
  local pose=a.pose
  pair.mount.m.seat={1,0,0,4}
  pose.act,pose.hit,pose.trail='rear',1,1 Models.trace(pair,0,pose,out,0) check('the mount rears',pair.mount.seen=='rear' and pose.act=='rear')
  check('a rider who sits still leaves no streak',Rig.Z[110]==0 and pose.hit==1 and pose.trail==1) pose.hit,pose.trail=0,0
  pose.act='roar' Models.trace(pair,0,pose,out,0) check('the rider and the mount roar',pair.mount.seen=='roar' and pose.act=='roar')
  -- The rider sits still while his mount kneels.
  Models.low={acts={'kneel'},build=Models.trial.build,move=Models.trial.move}
  local low=Models.look('human',{mount={model='low'}}) low.mount.m.seat={1,0,0,4} Models.low=nil
  pose.act='kneel' Models.trace(low,0,pose,out,0) check('the mount kneels',low.mount.seen=='kneel' and low.acts.shared.kneel==2 and pose.act=='kneel')
  check('a node above the limit',not pcall(Models.look,'trial2',{}) and not pcall(Rig.record,{build=function(s) s.node=192 Rig.ball(s,0,0,0,1,0) end},{}))
  -- A body plan shows the part 1-k of a blow as the normal blow. No part of it shows at the start of a movement with a blow of its own,
  -- also after a flinch, and nothing of the blow is left at the end of a short movement.
  for _,fps in ipairs{30,60} do for _,first in ipairs{false,'rear'} do for _,at in ipairs{.3,.5,.7,1.2} do for _,rest in ipairs{.2,.3,.6} do
    e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local time,worst,hit=0,0,0
    local function step() time=time+1/fps e.pose=math.max(0,(e.pose or 0)-1/fps) return motion.update(e,look,time) end
    for _=1,3 do step() end
    if first then G.act(e,first,.3) for _=1,fps*.2 do step() end end
    G.act(e,'roar',at+rest,at)
    for i=1,math.floor(fps*(at+rest)+.5) do
      a=step()
      if i/fps<at-.02 then worst=math.max(worst,(1-(a.pose.act=='roar' and a.pose.k or 0))*a.pose.wind) end
      hit=math.max(hit,a.pose.hit)
    end
    local name=at..'/'..rest..(first and ' after a rear' or '')..' at '..fps
    check('no trace of the normal blow in '..name,worst<=.08,worst)
    check('the blow of '..name,hit>.9)
    check('the end of '..name,a.pose.k<.3 and a.pose.follow<.12,a.pose.follow)
  end end end end
  -- The top of the rise comes before the cut, and the rise has no jump.
  e={x=300,y=300,fx=1,fy=0,def={time=1}} motion.update(e,look,0) G.act(e,'roar',1.2,.7)
  local last,jump,top=0,0,0
  for i=1,42 do e.pose=e.pose-1/60 a=motion.update(e,look,i/60) if a.pose.hit==0 then jump=math.max(jump,math.abs(a.wind-last)) last=a.wind top=math.max(top,last) end end
  check('the rise of a movement',top==1 and jump<.13,top..' '..jump)
  -- A figure that comes into view in the middle of a movement shows it at once.
  e={x=300,y=300,fx=1,fy=0,def={time=1}} G.act(e,'roar',1.2,.7) e.pose=.8 a=motion.update(e,look,0) check('a movement that has begun',a.pose.act=='roar' and a.pose.k==1)
  e={x=300,y=300,fx=1,fy=0,def={time=1}} G.act(e,'roar',1.2,.7) a=motion.update(e,look,0) check('a movement that begins',a.pose.k==0)
  -- A figure that comes back into the picture in the middle of a blow shows that blow, and a pose never leaves its range.
  local inside,at=true,0
  e={x=300,y=300,fx=1,fy=0,def={time=1}}
  for turn=1,12 do
    for i=0,2 do
      e.wind=(turn%2==1 and .1 or .38)-i/60 a=motion.update(e,look,at+i/60)
      for _,n in ipairs{'wind','hit','follow'} do inside=inside and a.pose[n]>=0 and a.pose[n]<=1 end
    end
    at=at+1.7
  end
  check('a figure comes back in the middle of a blow',inside)
  Models.trial=nil
end
