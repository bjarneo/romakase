-- What the hero does at the roost and at the nests.
return function(M,kit,P)
  local G,X=require 'game',require 'data'
  local A=P.air
  M.roles.roost=function(m)
    G.speak(m,X.talk.roost[math.random(#X.talk.roost)])
    G.open('wings_roost',m)
  end
  local act=M.do_
  function act.wings_nest(f) A.look(f.nest) end
  function act.wings_down() A.descend() end
  function act.wings_steal(f)
    local h=G.hero
    local it=G.item('gryphon_egg')
    if not G.add(it) then G.say('Your pack is full.',A.bad) G.sound('deny') return end
    G.sound('pick') h.fame=h.fame+4
    G.say('The egg is warm. Something taps in it. Its nest lies in Frostmark, and the parents are white.',A.gold)
    -- The poachers want their supper back.
    for _,m in ipairs(G.mobs) do if (m.mob=='bandit' or m.mob=='brigand') and not m.dead and G.dist(m,h)<12 then m.angry,m.angryT,m.target,m.alert=h,20,h,8 end end
  end
  function act.wings_lay() A.layEgg() end
end
