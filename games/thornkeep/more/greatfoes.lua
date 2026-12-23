-- The great foes of the land: Medusa, Old Scree, Hrym of the Ice, the Drowned Queen and her sailors.
-- Each of them has a file of its own in the folder greatfoes. The body plans use the tools and the poses of southfolk.lua.
local sin,cos,pi=math.sin,math.cos,math.pi
local P={}
function P.models(M,kit)
  local B=require('more.southfolk').kit
  local K=require 'more.greatfoes.kit'(M,B)
  for _,name in ipairs{'medusa','scree','hrym','queen','sailor'} do require('more.greatfoes.'..name)(M,B,K) end
  -- The shield with the face of Medusa: a bright disc that her face fills, 4 snakes on its rim, and two eyes that still have their light.
  kit.Arms.shield('medusa_shield',0xd8923c,function(q)
    local s,limb,ball,egg,skin,snake=q.s,q.limb,q.ball,q.egg,0xeee6cc,0x23584a
    egg(s,-.35,0,0,.55,6.4,6.4,0x4a3222) egg(s,0,0,0,.85,7.7,7.7,q.c) egg(s,.5,0,0,.95,6.6,6.6,q.p)
    -- Dark hair, a narrow face with cheeks, and the nose.
    egg(s,1.2,0,1,1.2,4.3,4.4,snake) egg(s,1.8,0,.3,1.7,3,3,skin) egg(s,1.8,0,-2.2,1.6,1.9,2.6,skin) limb(s,3.5,0,.2,3.7,0,-1.3,.45,.7,0xfffbe6)
    for k=-1,1,2 do
      egg(s,3.2,k*1.5,.35,.5,1.05,.7,0x58f0a0,true) limb(s,3.6,k*.5,1.05,3,k*2.7,2.05,.5,.45,0x3a2028)
      -- One snake rises over her brow, and one curls beside her cheek.
      limb(s,2,k*1.2,3.8,2,k*3.9,5.6,1.1,.95,0x3f9a5c) ball(s,2.3,k*5,4.8,1.3,0x8ad47c)
      limb(s,1.7,k*3.7,2,1.8,k*5.2,-1.6,1.1,.9,0x3f9a5c) ball(s,2.2,k*4.5,-3.1,1.3,0x8ad47c)
    end
    egg(s,3.1,0,-2.9,.5,1.1,.62,0x7a2430)
  end,{ring={7,7,0}})
end
-- The moments of the blows. The rules give G.act the length of a movement and the time of its blow. For heavy, sweep, slam, stomp, throw,
-- shot and wing the body follows the time that the rules give. Each other movement has a blow at a fixed part of its length:
--   medusa         gaze .62, cast .55, raise .6, leap .78 when she lands, and volley .4, .56 and .72, one arrow at each part
--   old_scree      crack .5
--   hrym           breath from .42 to .84, break .42
--   drowned_queen  cast .55, raise .5, grab .5
--   the sailors    grab .5
-- These poses stay as long as the field hold of the creature names them: sit, sleep, kneel, guard, sing and sink. wake leads out of sleep,
-- and rise leads out of sink.
-- e.extra is one number. For old_scree it is the number of lost plates, from 0 to 4, and for hrym it is 1 after the shield broke. The rules
-- raise it when they start crack or break, and the part falls at the blow.
function P.cast(add,C)
  add('medusa','medusa',{k=1.45},120,110)
  add('old_scree','scree',{k=2.6},190,190)
  add('hrym','hrym',{k=2.3},180,180)
  add('drowned_queen','sea_queen',{k=1.7},150,140)
  add('drowned_sailor','sailor',{kind='lantern',k=1.05},72,72)
  add('drowned_sailor_anchor','sailor',{kind='anchor',k=1.16,skin=0x86a48c,pale=0xb4cda4,shirt=0xc9b48a,stripe=0x7a3e3a,coat=0x33384f,legs=0x4a3c38},72,72)
  add('drowned_sailor_harpoon','sailor',{kind='harpoon',k=1.08,skin=0x8a9cb0,pale=0xb8c8d2,shirt=0x9fb7a0,stripe=0x4d6a4c,coat=0x5a4a34,legs=0x2f4652},72,72)
  -- The sailors take the three looks in turn. All of them need the same size here.
  C.drowned_sailor.others={'drowned_sailor_anchor','drowned_sailor_harpoon'}
  -- The shadow and the rings follow the hips of these bodies, also on the ground.
  local trunks=require'models'.trunks
  if trunks then for _,plan in ipairs{'medusa','scree','hrym','sea_queen','sailor'} do trunks[plan]=1 end end
end
function P.motion(T)
  T.clocks.medusa,T.clocks.scree,T.clocks.hrym,T.clocks.sea_queen,T.clocks.sailor=1,1,1,1,1
end
return P
