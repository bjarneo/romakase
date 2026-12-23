-- The creatures of the steppe and the cliffs, and the garden of Medusa. The figures come from the packs herds, gryphon and greatfoes.
-- Each creature has one rule, and its body shows the rule before it hurts.
--   data.lua     The rows of the creatures, their deeds, the items, and the page in the Book of Names.
--   herd.lua     The centaurs: the camp, the favour, the charge, the wine, the horn, the race and the lost foal.
--   wild.lua     Hyenas, vultures, bison, antelopes, the queen of the scorpions, the winged tiger and the gryphons of the red cliffs.
--   medusa.lua   Medusa, her gaze, bright shields, the pool, and the three people of stone.
--   words.lua    What the people say.
--   show.lua     What the scene draws.
--   sound.lua    The voices and the sounds.
-- hero.rep.herd is the favour of the herd. The flags of the hero start with plains_.
local A={}
local function part(name) return require('more.plains.'..name) end

function A.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  -- The four posts of the race, and the jars and the hides of the camp.
  T('herdpost',solid{tall=true}) T('herdpost2',solid{tall=true}) T('herdpost3',solid{tall=true}) T('herdpost4',solid{tall=true})
  T('herdjars',solid{v=2}) T('herdskins',solid{tall=true})
  -- The altar of the Still Garden is a bowl of water with a snake of bronze around its foot.
  T('stillbowl',solid{light={190,240,190,70},use='altar'})
end
function A.data(X,kit)
  part 'words'.data(A,X,kit)
  part 'data'.data(A,X,kit)
end
function A.models(M,kit) part 'data'.models(M,kit) end
function A.cast(add,C) part 'data'.cast(add,C) end
function A.motion(T) part 'data'.motion(T) end
function A.game(G,kit)
  A.G=G
  A.onDeeds={}
  part 'herd'(A,G,kit)
  part 'wild'(A,G,kit)
  part 'medusa'(A,G,kit)
  part 'show'.game(A,G,kit)
end
function A.deeds(M,o) A.M,A.o=M,o for _,fn in ipairs(A.onDeeds) do fn(M,o) end end
-- The map shows the next post of the race, the foal and the people who wait in the garden.
function A.ui(U)
  A.U=U
  local goals=U.goals
  function U.goals(...) local l=goals(...) for _,fn in ipairs(A.goals) do fn(l) end return l end
end
A.goals={}
function A.voices(specs,families) part 'sound'(specs,families) end
function A.trial(T) part 'show'.trial(A,T) end
return A
