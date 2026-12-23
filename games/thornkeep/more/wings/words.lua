-- The things and the creatures of the flight, the high nests, and what people say about it.
local W={}
-- The high nests. text is the way to it in the Book of Deeds, sees is what the hero finds, and gift is its reward.
-- The places of the nests are in places.lua. id names a nest in both lists and in hero.flags.
W.nests={
  {id='quill',name='The Magpie Stone',icon='i_long_quill',text='A lone rock stands in the north east of Briar Vale. Something shines on it.',
    sees={'A magpie lives here. It has three spoons, a door key and a good opinion of itself.','Below the spoons lies a very long feather. You tie it to the bridle.'},gift='A burst in the air costs a third less stamina.'},
  {id='hawk',name='Hawk Stack',icon='i_hawk_egg',text='A tall rock stands in the sea west of the Elder Weald. Hawks circle it.',
    sees={'One egg is left, and nobody sits on it. The moss around it is cold.','You put it into your pack, next to the bread. Keep it there for one day.'},gift='The egg hatches in your pack. A Cliff Hawk also fights beside you in the air.'},
  {id='bottle',name='Gannet Stack',icon='i_bottle_message',text='A white rock stands in the sea south east of Gullhaven. The gannets do not share it.',
    sees={'The gannets built their nest with rope, a boot and a green bottle.','A letter is in the bottle. The boot is empty.'},gift='The letter of a sailor marks his strongbox on your map.'},
  {id='acorn',name='The Old Crown',icon='i_golden_acorn',text='A rock in the west of the Elder Weald stands as high as the trees around it.',
    sees={'Forty acorns lie here in rows of ten. One of them is gold.','A squirrel looks at you. It counts them again.'},gift='Eat the acorn. It adds 2 to Might, to Grace and to Wit.'},
  {id='dye',name='The Moon Shelf',icon='i_dye_moon_silver',text='A red rock stands alone in the Amber Reach. It shines on clear nights.',
    sees={'An old vulture collects pots. Most of them are empty, and all of them are in a line.','One pot still holds a paint as bright as the moon.'},gift='Moon Silver is a rare dye. A weaver knows what to do with it.'},
  {id='map',name='The Ash Perch',icon='i_map',text='A black rock stands above the Ash Wall. No soldier has climbed it twice.',
    sees={'Ravens made this nest from ribs, wire and paper.','One of the papers has a red cross. The ravens could not read it.'},gift='A map leads to a treasure.'},
  {id='eye',name='The White Ledge',icon='i_north_eye',text='A rock at the west coast of Frostmark holds a light that is not a star.',
    sees={'The nest is empty and very old. The ice kept it.','A blue eye lies in the middle. It turns to you.'},gift='The Eye of the North is a charm that nobody else has.'},
  {id='storm',name='The Lightning Rock',icon='i_squall_scale',text='On the highest rock of Copper Pass stands a dead tree with copper wire.',
    sees={'Somebody wound copper wire around this tree, all the way to the top. The lightning liked it.','The nest below it is as wide as a cart. Its edge is glass. One blue scale lies in it, and it hums.'},gift='Keep the scale. What lost it comes back with a storm.'}
}
W.letter={'To the one who can read this.','The sea took my ship, and the gannets took my boot. My strongbox is safe. It stands on the small rock in the north sea, above Copper Pass.','No boat lands there. I had a friend with wings. If you are here, then you have one too.','I also saw the thing that sleeps on the high rock of Copper Pass. It is blue, and it came with the rain. Do not go there in bad weather. Or do, and tell me about it.','Tam Farrow, sailor'}

function W.data(X,kit,P)
  local C,mob,add=X.creatures,kit.mob,kit.add
  local function copy(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q or {}) do t[k]=v end return t end
  -- A ballista is a thing with health. It cannot walk, it does not bleed, and only a flyer has to fear it.
  local engine={lifeless=true,skyward=true,size=3,dry=true,voice=false,sheds='wood',drops={{'board',3,7},{'iron',2,5}},xp=26}
  mob('ballista','Sky Ballista',95,1,1,6,0,1,.1,0,0,'foe',copy(engine))
  mob('ballista_bandit','Sky Ballista',95,1,1,6,0,1,.1,0,0,'foe',copy(engine))
  -- The hawk from the egg. It is the only pet that follows a flyer.
  mob('cliff_hawk','Cliff Hawk',72,8,15,3,5,.9,1.3,8,0,'prey',{fly=16,tame=40,voice='bird',pitch=1.12,sheds={'feather',0xd8c8a0},xp=8,deeds={{id='dive',act='dive',form='line',r=5,half=.35,charge=14,time=.7,rest=.4,wait=5,near=1.6,far=5,dmg=2}}})

  add('gryphon_egg','White Egg','gryphon_egg','key',0,2,{text='It is warm, and something taps in it. Its nest lies in Frostmark.'})
  add('hawk_egg','Hawk Egg','hawk_egg','key',0,.2,{text='It hatches in your pack after one day.'})
  add('golden_acorn','Golden Acorn','golden_acorn','key',0,.1,{text='Use it to eat it. It adds 2 to Might, to Grace and to Wit.',use=function(it,h)
    local G=require 'game'
    for _,k in ipairs{'might','grace','wit'} do h.base[k]=h.base[k]+2 end
    G.take('golden_acorn',1) G.recalc() G.sound('rank') G.sound('eat')
    G.say('It tastes of honey and of trouble. Might, Grace and Wit rise by 2.','ffda48')
    return true
  end})
  add('squall_scale','Humming Scale','squall_scale','key',0,.3,{text='A blue scale as large as a hand. It hums before the rain.'})
  -- The pack of the weavers can have this pot already.
  if not X.items.dye_moon_silver then add('dye_moon_silver','Pot of Moon Silver','dye_moon_silver','key',0,.4,{dye='moon_silver',text='A rare dye. A weaver knows what to do with it.'}) end
  add('sky_letter','Letter of a Sailor','bottle_message','key',0,.1,{text='Tam Farrow wrote it. Use it to read it again.',use=function() require('game').open('say',{who='A letter in a bottle',text=W.letter}) return true end})
  add('north_eye','Eye of the North','north_eye','jewel',850,.1,{slot='charm',named=true,fixed={wit=7,mana=22,ward=5},text='It always looks north. It also looks at you.'})
  add('ring_wind','Ring of the Twelve','ring_wind','jewel',800,.1,{slot='ring',named=true,fixed={grace=7,haste=9,luck=15},text='Hild Skarrow lost it to a faster hero. She is still angry about the ninth ring.'})

  local function say(list,...) for _,s in ipairs{...} do list[#list+1]=s end end
  X.talk.roost={'She likes you. She has not bitten you yet, so I think she likes you.','Lean into the turn. Do not look down. Everybody looks down.','She comes down only above a green ring. She has better taste than most riders.','A gryphon needs open ground, a full belly and no advice.',
    'The camps have ballistas now. Watch the ring on the ground, and turn.','My best time is 22 seconds. The ninth ring is badly placed. I placed it.','She does not fly over a land that she does not know. Find its arch first.','In a storm, stay low. The lowest place is the ground.'}
  say(X.rumours,'Hild Skarrow keeps gryphons beside the east gate of Rowanmere. She sells one to a hero who passes her trial.',
    'A gryphon does not cross a border that you have not opened. Find the arch of a land first.',
    'The poachers of the Elder Weald have a white egg. They argue about the size of the pan.',
    'The gryphons of Copper Pass let you look at the nest. Look from far away.',
    'Harpies scream before they strike. In the air, turn away from the scream.',
    'A ballista needs somebody to load it. Without its crew it is firewood.',
    'Eight nests lie on rocks that nobody can climb. A magpie has the closest one.',
    'A dead tree with copper wire stands on the highest rock of Copper Pass. Nobody knows who put the wire there.')
  say(X.talk.folk,'Something with wings took my hat. It gave it back. It did not like the hat.','My sister saw a rider above the roof. She closed the window, to be safe.','A feather fell into my soup. It was longer than the spoon.')
  say(X.talk.guard,'We do not shoot at gryphons. The last man who did still walks home.','No landing on the roofs. I do not make the rules, I only look up.')
  say(X.talk.adventurer,'You can shoot from the saddle up there. Try a bow. Do not try to roll.','I flew into a storm once. I came out of it without eyebrows.')

  -- The page of the high nests in the Book of Deeds.
  X.book=X.book or {}
  local rows={}
  for i,q in ipairs(W.nests) do
    rows[i]={id='nest_'..q.id,name=q.name,icon=q.icon,text=q.text,gift=q.gift,have=function(h) return h.flags['wings_nest_'..q.id] end,own=function() return 'You were here.' end}
  end
  rows[#rows+1]={id='nest_trial',name='The Twelve Rings',icon='i_ring_wind',text='Hild Skarrow keeps the roost beside Rowanmere. Her trial leads through twelve rings.',gift='A hero who passes it can buy a gryphon. The fastest one wins her ring.',
    have=function(h) return h.flags.wings_trial end,own=function(h) return ('Your best time is %.1f seconds.'):format(h.flags.wings_best or 0) end}
  X.book[#X.book+1]={id='sky',name='The Sky',rows=rows}
end
return W
