-- The Ashkai of the Lantern Mire: hunters, singers and boat builders in a village on the Drum Isle.
--   core.lua       Flags, gifts, walks along a way, and the talk of the people.
--   goods.lua      The items, what each stall sells, and what the paint and the masks do.
--   trust.lua      hero.rep.reed, the spear of the warning, the weapon on the ground, gifts, and what a blow costs.
--   warriors.lua   The hunter, the scout, the singer and the rider with the ridge lizard.
--   beasts.lua     The crocodile, the giant frog, the marsh heron, the ridge lizard and the fireflies.
--   village.lua    The people, their hours and their works.
--   games.lua      The daily hunt, the race with lizards and the feast.
--   mate.lua       The hunter who walks beside a hero of the kin.
--   words.lua      What the people say.  windows.lua  The stalls and the page in the journal.
--   show.lua       What the scene draws. sound.lua    The voices and the sounds.
-- The looks of the people come from the pack peoples, and the animals from the pack herds.
-- The flags of the hero start with reedfolk_.
local P={}
local function part(name) return require('more.reedfolk.'..name) end
P.part=part

-- A large picture. southland.lua draws all large pictures of the open land from this list.
P.big={storywall={w=144,h=128,left=16,up=62,foot={0,0,5,0}}}

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  for name,b in pairs(P.big) do require('more.southland').big[name]=b end
  T('carvedpost',solid{v=3,tall=true}) T('reeddrum',solid{v=2,use='reed_drum',low=true}) T('fishrack',solid{v=2})
  local fire={255,150,60,96,fire=true}
  T('feastpot',solid{use='reed_pot',light=fire}) T('feastpot_half',solid{use='reed_pot',light=fire}) T('feastpot_full',solid{use='reed_pot',light=fire})
  T('maskrack',solid{}) T('paintbowls',{use='reed_paint'}) T('reedskiff',solid{low=true}) T('racepost',solid{v=2,tall=true}) T('reedmat',{use='bed'})
  T('crocnest',{}) T('netpole',solid{})
  if not D.things.sign_boat then T('sign_boat',solid{}) end
  T('sign_mask',solid{})
end
function P.models(M,kit) part 'goods'.models(M,kit) end
function P.data(X,kit)
  part 'goods'.data(X,kit) part 'beasts'.data(X,kit) part 'warriors'.data(X,kit) part 'mate'.data(X,kit)
end
function P.cast(add,C) part 'warriors'.cast(add,C) part 'mate'.cast(add,C) end
function P.game(G,kit)
  part 'core'.game(G,kit)
  -- trust comes before the rules that ask for it.
  for _,name in ipairs{'goods','trust','beasts','warriors','games','mate','village','show'} do part(name).game(G,kit) end
  local C=part 'core'
  local function fresh() for i=1,#C.onFresh do C.onFresh[i]() end end
  G.on('new',fresh) G.on('load',fresh)
end
function P.deeds(M,o)
  if not M.hasRep then for _,k in ipairs(o.keep) do if k=='rep' then M.hasRep=true end end end
  if not M.hasRep then o.keep[#o.keep+1]='rep' M.hasRep=true end
  -- The weapon that lies beside the spear stays in the save.
  o.keep[#o.keep+1]='reed'
  part 'core'.deeds(M,o) part 'village'.deeds(M,o)
  M.quickList[#M.quickList+1]='hunting_spear' M.quickList[#M.quickList+1]='throw_rope' M.quickList[#M.quickList+1]='reed_stew' M.quickList[#M.quickList+1]='dried_fish'
end
function P.ui(U,o) part 'goods'.ui() part 'windows'(U,o) end
function P.trial(T)
  T.scene('reedfeast','the feast of the Ashkai at night with 16 people',function()
    local C,Q=part 'core',part 'games'
    require('game').hero.rep={reed=60}
    T.go(C.P.fire[1]-3,C.P.fire[2]+2) T.hour(21) C.set('pot',Q.FULL)
    Q.startFeast()
    return function() if not Q.feast then C.set('pot',Q.FULL) Q.startFeast() end end
  end)
  T.scene('reedfight','6 Ashkai and 3 beasts of the mire in a fight',function()
    local G,C=require 'game',part 'core'
    T.go(C.P.fire[1]-3,C.P.fire[2]+2) T.alone()
    G.hero.rep={reed=-60}
    T.creatures('ashkai_rider_mob',2) T.creatures('ashkai_hunter',2) T.creatures('ashkai_scout') T.creatures('ashkai_singer_mob') T.creatures('giant_frog',2) T.creatures('crocodile_old')
    return T.fight()
  end)
end
function P.voices(specs,families) part 'sound'.voices(specs,families) end
return P
