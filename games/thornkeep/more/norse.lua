-- Old Tales of the north. This file holds the things, the looks and the hooks of the pack. The rules are in the folder norse:
--   core.lua    Flags, learned names, gifts and the actions at the things of the map.
--   draugr.lua  The dead who stand up again, in the Old Barrow and in the grave fields.
--   dwarf.lua   The night watch of Copper Pass and the smith who works only at night.
--   giant.lua   The rime giant, his look, his head of ice and the pillars.
--   troll.lua   The troll with three heads, the bell, the nose and the dawn.
--   horse.lua   The water horse, its name and its one day of service.
--   words.lua   Rune stones, talk, news and the pages of the books.
--   show.lua    What the scene draws: a pillar that falls and the light of the forge.
--   sound.lua   Voices, sounds and music.
-- For other packs: G.learnName(id,name) and G.knowsName(id) hold the names that the hero learned. The item troll_bell and
-- the function ring in troll.lua stop each creature with the field troll.
local P={}
local function part(name) return require('more.norse.'..name) end

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  T('runestone',solid{}) T('trollbell',solid{tall=true}) T('icepillar',solid{tall=true})
  if not D.things.blocker then T('blocker',solid{low=true}) end
end
function P.data(X,kit)
  if X.creatures.troll then X.creatures.troll.troll=true end
  for _,name in ipairs{'troll','draugr','dwarf','giant','horse'} do part(name).data(X,kit) end
  part 'words'.data(X)
end
function P.game(G,kit)
  if not require('world').places.norse then return end
  local C=part 'core'
  C.game(G,kit)
  local words=part 'words'
  for _,name in ipairs{'draugr','dwarf','giant','troll','horse'} do part(name).game(G,kit) end
  C.finds()
  part 'show'.game(G)
  G.on('update',function(dt) if not G.hero.shade then words.look(dt) end end)
  P.on=true
end
function P.deeds(M,kit)
  if not P.on then return end
  part 'core'.deeds(M,kit)
  for _,name in ipairs{'draugr','dwarf','troll','horse'} do part(name).deeds(M,kit) end
end
function P.ui(U,kit) if P.on then part 'words'.ui(U,kit) end end
function P.voices(specs,families) part 'sound'.voices(specs,families) end
function P.music(themes,lands) part 'sound'.music(themes,lands) end

-- Speed. The heaviest fight of the pack: the troll with three heads, two rime giants and three draugr at the pass at night.
function P.trial(T)
  T.scene('norse','the troll with three heads, two rime giants and three draugr on Copper Pass at night',function()
    local G=require 'game'
    local q=require('places').norse.passes[1]
    T.go(q.x,q.y) T.hour(23) T.weather 'clear' T.alone()
    T.creatures('three_troll') T.creatures('rime_giant',2) T.creatures('draugr',3)
    return T.fight()
  end)
end
return P
