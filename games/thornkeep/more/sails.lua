-- Black Sails: the pirates on the sea ways, trade between the harbours, three ships with a name, the kraken, the black head of the sea,
-- and the wreck of the Drowned Queen. The parts are in the folder sails:
--   lanes.lua     Where a ship has room, the harbours, and the way from one place to another.
--   kin.lua       People, monsters, weapons, figureheads and the looks of the named ships.
--   wares.lua     Items, the cargo of a ship, prices, fittings and contracts.
--   seaways.lua   Patrols, captains at the wheel, the choice after a victory, and the named ships.
--   deep.lua      The kraken and the black head.
--   wreck.lua     The hold below the water and the charm of breath.
--   words.lua     Talk, rumours, the pages of the Book of Deeds and the Book of Names.
--   show.lua      Windows, marks on the map, and what stands on the sea.
--   tones.lua     Sounds and music.
-- hero.sails is the state of this pack in a save. The flags of the pack start with sails_.
-- P.empty=true keeps the sea free of patrols, escorts and monsters. The rules test uses it.
local P={}
local function part(name) return require('more.sails.'..name) end
P.part=part
function P.defs(D,kit) part 'wreck'.defs(D,kit) end
function P.models(M,kit)
  part 'kin'.arms(kit.Arms)
  local Ship=require 'more.ship'
  part 'kin'.heads(Ship.heads) part 'kin'.marks(Ship.marks)
  for name,style in pairs(part 'kin'.styles) do Ship.styles[name]=style end
end
function P.cast(add,C) part 'kin'.cast(add,C) end
function P.data(X,kit)
  P.X=X
  part 'kin'.data(X,kit) part 'wares'.data(X,kit) part 'words'.data(X,kit)
end
function P.game(G,kit)
  P.G,P.kit=G,kit
  for _,name in ipairs{'kin','wares','seaways','deep','wreck','words','show'} do local q=part(name) q.G=G if q.game then q.game(G,kit) end end
end
function P.deeds(M,kit)
  P.M=M
  kit.keep[#kit.keep+1]='sails'
  for _,name in ipairs{'wares','seaways','deep','wreck'} do part(name).deeds(M,kit) end
end
function P.ui(U,kit) part 'show'.ui(U,kit) end
function P.voices(specs,families) part 'tones'.voices(specs,families) end
function P.music(themes) part 'tones'.music(themes) end
function P.trial(T) part 'show'.trial(T) end
return P
