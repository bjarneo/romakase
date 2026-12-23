-- The parts of a movement that the large bodies of the court share: the steps of the feet from one pose to the next one, and a blow
-- of three poses. A pose has the places a0 and a1 of the feet ahead of the hips, and their heights h0 and h1.
local Poses=require 'poses'
local B={}
local sin,pi,min,abs=math.sin,math.pi,math.min,math.abs
local ease,mix=Poses.ease,Poses.mix
-- Let a foot go from one place to another one. w goes from 0 to 1. The left foot goes first, and each one leaves the ground.
function B.foot(i,from,goal,w)
  local g=ease(.35*i,.65+.35*i,w)
  return mix(from,goal,g),min(1,abs(goal-from)/3)*2.2*sin(pi*g)
end
-- Return the function that blends the three poses of a blow with the weight k. The feet step from the stance of one pose to the stance
-- of the next one. to is the function of the poser.
function B.blow(to)
  return function(q,set,w,h,f,k)
    local a0,a1=q.a0,q.a1
    Poses.strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
    local from,goal,g
    if f>0 and h<=0 then from,goal,g=set[3],nil,1-f elseif f>0 then from,goal,g=set[2],set[3],f
    elseif h>0 then from,goal,g=set[1],set[2],h else from,goal,g=nil,set[1],w end
    local x,z=B.foot(0,from and from.a0 or a0,goal and goal.a0 or a0,g) q.a0,q.h0=mix(a0,x,k),q.h0+z*k
    x,z=B.foot(1,from and from.a1 or a1,goal and goal.a1 or a1,g) q.a1,q.h1=mix(a1,x,k),q.h1+z*k
  end
end
return B
