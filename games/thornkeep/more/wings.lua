-- Flight: the gryphon as a mount, the way through the sky, the fights up there, the roost beside Rowanmere, the high nests and the
-- eggs of the wild gryphons. The parts stand in the folder wings:
--   flight   The rules of the flight.                 rings    The rings of the trial.
--   sky      Weather, foes and blows in the air.      nests    The high nests, the wild gryphons and the hawk.
--   show     The pictures.                            words    Items, creatures and texts.
--   roost    The keeper, the trial, the way to caves. window   The lists and the clock.
--   engine   The figure of the ballista.              trial    The scenes of the speed test.
--
-- For a pack with another steed that flies. Its row in X.mounts gets the table fly:
--   speed, burst   Tiles in one second with a direction, and after a press of B.      turn    The turn in radians in one second.
--   glide          The speed without a direction.                                   cost    The stamina of a burst.
--   strike(h,W)    Button A without a bow, in place of the dive of the claws. It returns true when it used the press.
--   claws          The factor for the blow of the dive.
-- The row also needs air=true, so that the tests of the walking steeds leave it out. Its body needs the movements takeoff and land, and
-- it can have dive and claw. G.flyStep moves the pair, G.flyIn brings the steed to its hero, and R2, B and A work without more code.
--
-- Functions, all in G or in require('more.wings').air:
--   hero.wings       The state of the flight, or nil on the ground. hero.air is the height above the ground in pixels.
--   G.aloft(m)       True for a body above 20 pixels. No blade, no charge and no mark on the ground reaches it.
--   G.reaches(m)     True when the creature m can do something against the hero now. skyward=true in the row of a creature says so.
--   G.sees(a,b)      The sight between two bodies. Nothing hides a body in the air.
--   G.mark(form,x,y,{sky=true,...})   A mark in the sky. It shows on top of trees and roofs, and it reaches only what flies.
--   G.skyShot(s,a,b) Give a shot the height of a flight. The shots of G.kit.bolt have it already.
--   G.sink(h,why)    The soft fall to the closest free ground.      G.grounded(h)   The end of a flight at once.
--   air.takeoff(h,quiet)   air.land(h)   air.landing(h)   The place of the landing, or nil and the reason.
--   air.closed(x,y)  Why nobody can fly at this place, or nil.      air.skies[region]=function(hero) return open,text end
--   air.fall=function(x,y) return x,y end   The place for the next body that falls from the sky, when the hero is on the ground.
--   air.climb(m,dt,alt)    Move a creature with m.sky up or down.   air.skyMob       The flight of a harpy, as an example.
--   Moments          takeoff(hero), land(hero,why), sink(hero,why) and dive(hero,x,y).
local P={}
P.air={}                     -- The functions of the flight. The part game fills it.
local GOLD,GOOD,BAD='ffda48','9cde66','ff6a7a'

-- Rows ----------------------------------------------------------------------------------------------
function P.data(X,kit)
  local C,mob,add=X.creatures,kit.mob,kit.add
  local function mount(id,name,speed,o) o.id,o.name,o.speed=id,name,speed X.mounts[#X.mounts+1]=o return #X.mounts end
  local function wings(o) local f={speed=12,burst=18,glide=4,turn=3.3,cost=14,claws=1} for k,v in pairs(o or {}) do f[k]=v end return f end
  P.fly=wings
  local deeds={
    {id='pounce',act='pounce',form='circle',from='target',track=true,r=1.7,leap=40,time=1.25,rest=.9,wait=6,near=2,far=6.5,dmg=2.3,push=1.2,throw=true,sound='gryphon_blow'},
    {id='claws',act='claw',form='cone',r=2.6,half=.95,time=1.05,rest=.6,wait=5,far=2.6,cut=-3,shape=false,dmg=2},
    {id='scream',act='scream',form='cone',r=4.2,half=.6,kind='wind',time=1.2,rest=.8,wait=10,near=1.5,far=4.5,dmg=1,push=2.4,sound='gryphon_call'}}
  local body={size=4,body=.45,xp=90,voice='gryphon',step='step_paw',places=3,drops={{'feather',20,40}},deeds=deeds,sheds={'feather',0xb0763a}}
  local function copy(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  mob('gryphon','Gryphon',240,15,26,8,4.8,1.2,2,9,0,'calm',copy(body,{accept='Touch the beak',greets={'It looks at your hands. Then it looks at your lunch.','It turns its head as an owl does.'},accepts='The Gryphon carries you from now on.'}))
  mob('gryphon_white','White Gryphon',260,16,28,8,4.8,1.2,2,9,0,'calm',copy(body,{pitch=1.08,sheds={'feather',0xe8ecf2},accept='Touch the beak',
    greets={'It breathes on your face. Its breath is cold.','It lays its beak on your shoulder.'},accepts='The White Gryphon carries you from now on.'}))
  C.gryphon.ride=mount('gryphon','Gryphon',1.6,{air=true,fly=wings(),step='step_paw',gift='It flies.',from='The roost beside Rowanmere sells one to a hero who passes its trial.'})
  C.gryphon_white.ride=mount('gryphon_white','White Gryphon',1.6,{air=true,steady=true,fly=wings{cost=11},step='step_paw',gift='It flies. The cold does not slow it.',
    from='Somebody stole an egg from the white nest in the north of Frostmark. Bring it back.'})
  C.harpy.skyward,C.gargoyle.skyward=true,true
  require 'more.wings.words'.data(X,kit,P)
end
function P.voices(specs,families) require 'more.wings.sounds'(specs,families) end
function P.models(M,kit) require 'more.wings.engine'(M,kit) end
function P.cast(add,C) add('ballista','ballista',{},48,40) add('ballista_bandit','ballista',{wood=0x6a4a30,wood2=0x54381f,iron=0x8a8e9a,cloth=0x8a2a2c},48,40)
  -- The keeper of the roost: a coat of leather, a long glove for the claws and a scarf against the wind.
  add('roost_keeper','human',{skin=0xe0a878,shirt=0x7a4c2c,sleeve=0x5a3820,legs=0x3f3a46,hair=0xc8682c,long=true,belt=0xd8b45a,cloak=0x2f5f94,pauldron=0x8a5a34,trim=0xf0c860})
  -- The hawk from the egg is larger and paler than a hawk of the woods.
  add('cliff_hawk','bird',{c=0x8c8078,wing=0xd8cdb4,tip=0x4a4048,belly=0xf6efdc,bars=0xa8987c,crown=0xf2ead6,fan=0xc8b088,beak=0x3a3440,cere=0xf0b83a,leg=0xf0b83a,eye=0xffb03a,hook=true,fly=14,k=1.12},50,44)
end

function P.game(G,kit)
  local A=P.air
  A.gold,A.good,A.bad=GOLD,GOOD,BAD
  require 'more.wings.flight'(G,kit,A)
  G.flyButton,G.flyIn,G.wingBurst=A.button,A.come,A.burst
  require 'more.wings.sky'(G,kit,A)
  require 'more.wings.show'(G,kit,A)
  require 'more.wings.roost'(G,kit,A,P)
  require 'more.wings.nests'(G,kit,A,P)
  require 'more.wings.rings'(G,A)
end
function P.deeds(M,kit) require 'more.wings.roost_talk'(M,kit,P) end
function P.ui(U,kit) require 'more.wings.window'(U,kit,P) end
function P.trial(T) require 'more.wings.trial'(T,P) end
return P
