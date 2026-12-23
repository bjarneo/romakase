-- The people of Alvey, their favour and their gear. The pack alvey builds the isle and places the people, and this pack gives them their life.
--   goods.lua    The items, the set of leafsteel, and what each shop sells for leaves.
--   arms.lua     The forms of the Elf Bow and the Moon Glaive.
--   favour.lua   hero.rep, the levels of the favour, and the Linden Leaf. Other peoples use the same functions.
--   people.lua   What the elves do and say, their hours, their doors, and what follows a blow or a felled linden.
--   jobs.lua     The seven jobs of the board of Lindenhall.
--   foes.lua     The west wood: the blight beetle, the rotten treant and the dark stag. Wine and beans for the creatures of the old tales.
--   foal.lua     The young hippogriff and its three days.
--   names.lua    The Book of Names: its pages, its price and what the hero writes into it.
--   windows.lua  The windows for the shops, the board and the book.
--   words.lua    What the people say.
--   show.lua     What the scene draws: light, tracks and signs.
--   sound.lua    The sounds.
-- hero.rep.elf is the favour. The flags of the hero start with elves_.
local A={}
local function part(name) return require('more.elves.'..name) end

-- Things ------------------------------------------------------------------------------------
function A.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  -- A bed of earth for a sapling, and what stands in it later. The lectern holds the Book of Names.
  T('seedbed',{use='elves_bed',v=2}) T('seedling') T('younglinden',solid{v=2,tall=true})
  T('namebook',solid{use='elves_names',light={150,220,255,60}})
  -- The lamps of the watch are dark until somebody brings a light.
  T('watchlamp',solid{use='elves_lamp'}) T('watchlamp_lit',solid{use='elves_lamp',light={255,214,120,110}})
  T('snare',solid{use='elves_snare'})
  -- A closed tile in a door. The house shows its door itself, so this thing has an empty picture.
  T('leafdoor',solid{use='elves_door',shadow=0,low=true})
  T('foalnest',{shadow=0})
end
function A.data(X,kit)
  part 'goods'.data(A,X,kit)
  part 'foes'.data(A,X,kit)
  part 'foal'.data(A,X,kit)
  part 'words'(A,X)
  part 'names'.data(A,X,kit)
end
function A.models(M,kit) part 'arms'(M,kit) end
function A.cast(add,C) part 'foes'.cast(add,C) part 'foal'.cast(add,C) end
function A.game(G,kit)
  A.G=G
  A.goods=part 'goods'
  part 'favour'(A,G,kit)
  A.goods.game(A,G,kit)
  part 'people'(A,G,kit)
  part 'foes'.game(A,G,kit)
  part 'jobs'(A,G,kit)
  part 'foal'.game(A,G,kit)
  part 'names'.game(A,G,kit)
  part 'show'(A,G,kit)
end
function A.deeds(M,o)
  A.M,A.o=M,o
  if not M.hasRep then for _,k in ipairs(o.keep) do if k=='rep' then M.hasRep=true end end end
  if not M.hasRep then o.keep[#o.keep+1]='rep' M.hasRep=true end
  for _,name in ipairs{'red_beans','strong_wine','honey_cake'} do M.quickList[#M.quickList+1]=name end
  for _,fn in ipairs(A.onDeeds) do fn(M,o) end
end
function A.ui(U,o) A.U=U part 'windows'(A,U,o) end
function A.voices(specs,families) part 'sound'(specs,families) end
A.onDeeds={}
return A
