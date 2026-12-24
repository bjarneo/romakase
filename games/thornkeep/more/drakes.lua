-- The dragons: four places around each of them, two flights in a fight, lairs with gold, three drakes that carry a rider, the armour of
-- their scales, and a shadow over a town. The rules are in the folder drakes:
--   rows.lua    The creatures with their blows, the scales, the armour and the mounts.
--   fight.lua   What a breath leaves on the ground, the rest after a landing, and the fight with a hero in the air.
--   lairs.lua   The dragons that sleep on their gold.
--   riders.lua  The breath, the ice and the storm of a steed.
--   towns.lua   The rock of the Squall Drake and the drake that visits a town.
--   words.lua   The named things, the talk, the page of the book and the signs on the map.
--   show.lua    Shadows, streams of fire, clouds, ice and the thing on the gold.
-- The figures of the dragons are in the pack dragon. The places are in World.places.drakes, which scripts/thornkeep/drakes/world.lua writes.
local P={}
local function part(name) return require('more.drakes.'..name) end

function P.data(X,kit)
  local R=part 'rows'
  R.creatures(X,kit) R.items(X,kit) R.mounts(X)
  part 'words'.data(X,kit,R)
  P.waits=R.waits
end
function P.cast(add,C)
  part 'words'.cast(add)
  -- A Drake lights the night around its rider.
  if C.mounts and C.mounts.drake then C.mounts.drake.light={255,158,84,120} end
end
function P.models(M,kit) part 'arms'(M,kit) end
function P.game(G,kit)
  local A=require('more.wings').air
  local R,F,L,V,T,W=part 'rows',part 'fight',part 'lairs',part 'riders',part 'towns',part 'words'
  P.rows,P.fight,P.lairs,P.riders,P.towns,P.words,P.air=R,F,L,V,T,W,A
  L.game(G,kit,F) F.game(G,kit,A,R,L,T) V.game(G,kit,A,F) T.game(G,kit,A,F) W.game(G)
  part 'show'(G,kit,A,F,L,T,V)
end
function P.deeds(M,kit) part 'words'.deeds(M,kit,P) end
function P.ui(U,kit) part 'words'.ui(U,kit,P) end
function P.voices(specs,families) part 'voices'(specs,families) end
-- The fight with a great dragon: drums that walk, and a horn above them.
function P.music(themes)
  themes.drakes_fight={like='boss',fight=true,key='E phr',bpm=156,
    I={chords='Em | Em'},
    A={chords='Em | F | Em | Dm | Em | F | G | F',
      tune='E3F G2E2 | A3G F2C2 | B3A G2E2 | F4 D4 | E3F B2G2 | c3B A2F2 | B2G2 D2B2 | F6z2',
      second="b8 | c'4 a4 | g4 b4 | a4 f4 | g4 e4 | a4 f4 | d4 b4 | c'6z2"},
    B={chords='C | G | Am | Em | C | G | F | F',
      tune='G3A G2E2 | D3E D2B,2 | C3D E2A2 | G4 E4 | c3B G2E2 | B3A G2D2 | A2F2 C2F2 | A6z2',
      second="e4 c4 | b4 g4 | a4 c'4 | b6z2 | e4 c'4 | d4 b4 | c'4 a4 | f6z2"}}
end
function P.trial(T) part 'trial'(T,P) end
return P
