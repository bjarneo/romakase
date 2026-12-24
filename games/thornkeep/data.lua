-- Items, recipes, skills, spells, creatures, shops and story text.
local X={}
-- Skills -------------------------------------------------------------------
X.skills={
  {'blades','Blades','Swords and knives','might'},{'hafted','Hafted','Axes, maces and hammers','might'},{'spears','Spears','Spears and long reach','grace'},
  {'archery','Archery','Bows and crossbows','grace'},{'shields','Shields','Block blows with a shield','grace'},{'sorcery','Sorcery','Cast stronger spells','wit'},
  {'focus','Focus','Recover mana faster','wit'},{'healing','Healing','Bind wounds, cure poison','wit'},{'mining','Mining','Break ore from stone','might'},
  {'forestry','Forestry','Fell trees for logs','might'},{'fishing','Fishing','Catch fish and odd finds','grace'},{'smithing','Smithing','Forge metal at an anvil','might'},
  {'carpentry','Carpentry','Shape wood and hide','grace'},{'alchemy','Alchemy','Brew potions','wit'},{'cooking','Cooking','Cook food that restores','wit'},
  {'taming','Taming','Win the trust of beasts','wit'},{'stealth','Stealth','Move unseen, strike first','grace'},{'locks','Locks','Open locks, dig treasure','grace'}
}
X.skill={}
-- The property of worn clothes that adds to a skill, such as X.helps.fishing='hook'. A pack fills it. The property craft helps with all recipes.
X.helps={}
for i,s in ipairs(X.skills) do s.id,s.name,s.text,s.stat,s.n=s[1],s[2],s[3],s[4],i X.skill[s.id]=s end
X.SKILLCAP,X.STATCAP=900,225
X.ranks={{0,'Untried'},{20,'Novice'},{35,'Apprentice'},{50,'Journeyman'},{65,'Expert'},{80,'Adept'},{90,'Master'},{99,'Grandmaster'}}
X.callings={
  {name='Warrior',text='Blade, shield and mail',might=35,grace=20,wit=10,skills={blades=35,shields=30,healing=20,hafted=15},gear={'broadsword','buckler','leather'},pack={{'bandage',12},{'bread',3}}},
  {name='Ranger',text='Bow, beasts and woods',might=20,grace=35,wit=10,skills={archery=35,taming=30,stealth=15,forestry=20},gear={'bow','leather','hood'},pack={{'arrow',120},{'bandage',10},{'dagger',1},{'bread',3}}},
  {name='Mage',text='Spells and herbs',might=12,grace=13,wit=40,skills={sorcery=35,focus=30,alchemy=25,healing=10},gear={'staff','robe','hat'},pack={{'redcap',14},{'moonbell',14},{'frostfern',8},{'emberbloom',30},{'mana_potion',2},{'bandage',8}}},
  {name='Artisan',text='Ore, wood and steel',might=30,grace=20,wit=15,skills={mining=30,smithing=35,carpentry=20,forestry=15},gear={'warhammer','leather'},pack={{'iron',14},{'board',10},{'bandage',6},{'bread',3}}},
  {name='Wanderer',text='A little of everything',might=24,grace=23,wit=18,skills={blades=20,fishing=20,cooking=20,locks=20,stealth=20},gear={'dagger','leather','cloak'},pack={{'lockpick',8},{'bandage',10},{'fish_stew',3}}}
}
-- Items --------------------------------------------------------------------
local I={}
X.items=I
-- An item without the name of an icon shows a bundle.
local function add(id,name,icon,kind,value,weight,o) o=o or {} o.id,o.name,o.icon,o.kind,o.value,o.weight=id,name,'i_'..(icon or 'bundle'),kind,value,weight I[id]=o return o end
-- Damage, seconds for one swing, reach in tiles, skill, hands, might.
local function weapon(id,name,icon,value,lo,hi,time,reach,skill,o) o=o or {} o.lo,o.hi,o.time,o.reach,o.skill=lo,hi,time,reach,skill o.slot='weapon' add(id,name,icon,'weapon',value,o.w or 5,o) end
weapon('dagger','Dagger','dagger',22,5,9,.62,1.5,'blades',{w=2,style='knife',stab=true}) weapon('scimitar','Scimitar','scimitar',58,8,14,.86,1.7,'blades',{style='sword',might=16})
weapon('broadsword','Broadsword','broadsword',72,10,16,1,1.75,'blades',{style='sword',might=20}) weapon('longsword','Longsword','longsword',140,13,20,1.12,1.9,'blades',{style='sword',might=30})
weapon('mace','Mace','mace',64,10,17,1.06,1.65,'hafted',{style='mace',might=20,stun=.12}) weapon('axe','Axe','axe',60,11,18,1.12,1.65,'hafted',{style='axe',might=20,chop=true})
weapon('greataxe','Great Axe','greataxe',160,18,30,1.5,1.85,'hafted',{style='double',might=40,hands=2,w=9,chop=true}) weapon('warhammer','War Hammer','warhammer',150,19,31,1.6,1.8,'hafted',{style='hammer',might=30,hands=2,w=10,stun=.22})
weapon('spear','Spear','spear',66,10,17,1.1,2.5,'spears',{style='spear',hands=2,might=15}) weapon('pike','Pike','pike',150,15,24,1.3,2.9,'spears',{style='spear',hands=2,might=30,w=8})
weapon('bow','Bow','bow',80,9,16,1.2,8,'archery',{style='bow',hands=2,ammo=true,ranged=true}) weapon('longbow','Longbow','longbow',190,13,21,1.35,9.5,'archery',{style='bow',hands=2,ammo=true,ranged=true,might=25})
weapon('crossbow','Crossbow','crossbow',170,17,29,1.85,8.5,'archery',{style='cross',hands=2,ammo=true,ranged=true,w=8,might=20}) weapon('staff','Staff','staff',90,7,12,1.05,1.9,'hafted',{style='staff',hands=2,power=12})
weapon('runestaff','Rune Staff','runestaff',320,9,15,1.05,1.9,'hafted',{style='staff',hands=2,power=28,wit=35})
local function armour(id,name,icon,slot,value,ar,w,o) o=o or {} o.slot,o.ar=slot,ar add(id,name,icon,'armor',value,w,o) end
armour('cloth','Cloth Shirt','cloth','body',10,2,2) armour('robe','Robe','robe','body',40,3,2,{mana=12}) armour('leather','Leather Coat','leather','body',45,7,5) armour('studded','Studded Coat','studded','body',90,10,6)
armour('ringmail','Ringmail','mail','body',150,14,10,{might=25,metal=true}) armour('chainmail','Chainmail','chain','body',240,18,13,{might=35,metal=true}) armour('plate','Plate Armour','plate','body',520,25,20,{might=55,metal=true,slow=.06}) armour('drakescale','Drakescale Coat','scale','body',900,29,12,{might=40})
armour('cap','Leather Cap','cap','head',15,2,1) armour('hood','Hood','hood','head',18,1,1,{hide=8}) armour('hat','Wide Hat','hat','head',30,1,1,{mana=8}) armour('helm','Iron Helm','helm','head',60,4,4,{might=20,metal=true}) armour('greathelm','Great Helm','great','head',130,6,6,{might=40,metal=true}) armour('drakehelm','Drake Helm','dragonhelm','head',380,8,5,{might=35})
armour('buckler','Buckler','buckler','shield',35,3,4,{block=.14}) armour('kite','Kite Shield','kite','shield',110,5,8,{block=.22,might=25,metal=true})
armour('cloak','Cloak','cloak','cloak',28,1,2) add('ring','Ring','ring','jewel',60,.1,{slot='ring'}) add('charm','Charm','charm','jewel',80,.1,{slot='charm'})
-- Tools.
add('pickaxe','Pickaxe','pick','tool',25,6,{text='Break ore rocks. Keep it in your pack.'}) add('hatchet','Hatchet','hatchet','tool',20,4,{text='Fell trees. Keep it in your pack.',chop=true}) add('rod','Fishing Rod','rod','tool',22,3,{text='Use it beside water.'}) add('shovel','Shovel','shovel','tool',20,5,{text='Dig at the mark on a treasure map.'})
add('lockpick','Lockpick','picklock','tool',6,.1,{stack=true,text='Opens locked chests.'}) add('waystone','Waystone','waystone','tool',120,1,{blessed=true,text='The Bind spell stores a place in it.'}) add('tome','Spell Tome','tome','key',0,1,{text='It holds each spell you know.'})
add('cabin_deed','Cabin Deed','deed','deed',1200,.1,{house=1,text='Use it on open ground to build a cabin.'}) add('lodge_deed','Lodge Deed','deed','deed',3600,.1,{house=2,text='Use it on open ground to build a lodge.'}) add('manor_deed','Manor Deed','deed','deed',9000,.1,{house=3,text='Use it on open ground to build a manor.'})
add('boat','Boat Kit','boatkit','tool',650,12,{text='Use it beside water to launch a boat.'}) add('treasure_map','Treasure Map','map','map',60,.1,{text='Use it to mark the place on your map.'}) add('letter','Sealed Letter','letter','key',0,.1,{text='Take it to the person named in your journal.'})
-- Supplies.
local function supply(id,name,icon,value,w,o) o=o or {} o.stack=true add(id,name,icon,o.kind or 'use',value,w,o) end
supply('gold','Gold','gold',1,0,{kind='gold'}) supply('arrow','Arrow','arrows',1,.05,{kind='ammo'}) supply('bandage','Bandage','bandage',3,.1,{heal='bandage',text='Restores health over a short time.'})
supply('heal_potion','Red Potion','heal',28,.4,{potion='heal',text='Restores 45 health.'}) supply('mana_potion','Blue Potion','mana',32,.4,{potion='mana',text='Restores 40 mana.'}) supply('cure_potion','Gold Potion','cure',24,.4,{potion='cure',text='Cures poison.'}) supply('vigor_potion','Green Potion','vigor',20,.4,{potion='vigor',text='Restores all stamina.'})
supply('swift_potion','Swift Potion','swift',45,.4,{potion='swift',text='Move faster for 40 seconds.'}) supply('night_potion','Night Potion','night',20,.4,{potion='night',text='See in the dark for 4 minutes.'}) supply('venom_flask','Venom Flask','poison',34,.4,{potion='venom',text='Coats your weapon with poison for 12 hits.'})
supply('bread','Bread','bread',4,.3,{food=22}) supply('berries','Berries','berries',2,.1,{food=8}) supply('cabbage','Cabbage','cabbage',2,.3,{food=6}) supply('roast','Roast Meat','roast',8,.4,{food=34}) supply('cooked_fish','Cooked Fish','fish_cooked',7,.4,{food=30}) supply('fish_stew','Fish Stew','stew',16,.6,{food=55,boost={'might',5}}) supply('berry_pie','Berry Pie','pie',18,.6,{food=50,boost={'wit',5}})
for _,r in ipairs({{'redcap','Redcap','redcap',4},{'moonbell','Moonbell','moonbell',4},{'frostfern','Frostfern','frostfern',5},{'emberbloom','Emberbloom','emberbloom',5},{'bonedust','Bone Dust','bonedust',5},{'silk','Spider Silk','silk',6}}) do supply(r[1],r[2],r[3],r[4],.05,{kind='herb'}) end
for _,r in ipairs({{'stone','Stone','stone',1,1},{'copper_ore','Copper Ore','copper_ore',3,1},{'iron_ore','Iron Ore','iron_ore',5,1},{'silver_ore','Silver Ore','silver_ore',12,1},{'ember_ore','Ember Ore','ember_ore',22,1},{'frost_ore','Frost Ore','frost_ore',22,1},{'copper','Copper Ingot','copper',7,.5},{'iron','Iron Ingot','iron',11,.5},{'silver','Silver Ingot','silver',26,.5},{'ember','Ember Ingot','ember',48,.5},{'frost','Frost Ingot','frost',48,.5},
  {'log','Log','log',3,1},{'board','Board','board',4,.4},{'hide','Hide','hide',6,.6},{'wool','Wool','wool',5,.4},{'fabric','Fabric','clothroll',9,.3},{'feather','Feather','feather',1,.01},{'scale','Drake Scale','scale_drake',45,.5},{'meat','Raw Meat','meat',3,.4},{'grain','Grain','grain',2,.2},{'fish','River Fish','fish',4,.5},{'redfin','Redfin','fish_red',9,.5},{'goldfin','Goldfin','fish_gold',30,.5},{'horn','Horn','horn',12,.4},{'trophy','Trophy Skull','trophy',25,1},{'ruby','Ruby','gem_red',90,.05},{'sapphire','Sapphire','gem_blue',90,.05},{'emerald','Emerald','gem_green',90,.05},{'pearl','Pearl','pearl',120,.05}}) do supply(r[1],r[2],r[3],r[4],r[5],{kind='good'}) end
-- The skill Mining that a miner needs for an ore. Without it, a miner breaks only stone and copper.
for id,n in pairs{iron_ore=10,silver_ore=40,ember_ore=60,frost_ore=60} do I[id].mining=n end
X.lords={{id='the_stag',name='The Stag',seal='Seal of Antler'},{id='cinder_maul',name='Cinder Maul',seal='Seal of Slag'},{id='widow_wind',name='Widow Wind',seal='Seal of Silk'},{id='white_pike',name='The White Pike',seal='Seal of Rime'},{id='ember_fang',name='Ember Fang',seal='Seal of Flame'},{id='hollow_king',name='The Hollow King',seal='Seal of Thorns'}}
-- Six seals bound the briar around Thornkeep. The five lords hold one each, and these five open its door. The Hollow King holds the sixth.
-- Each text follows this rule. G.seals counts the five.
for i,l in ipairs(X.lords) do add('seal_'..i,l.seal,'seal_'..i,'key',0,.1,{text=i<6 and 'One of the five seals that open Thornkeep.' or 'The sixth seal. The Hollow King kept it himself.'}) end
-- Metals change a forged item. Damage, armour, value.
X.metals={{id='copper',name='Copper',dmg=.92,ar=.9,value=.8,skill=0,tint={255,190,150}},{id='iron',name='',dmg=1,ar=1,value=1,skill=10},{id='silver',name='Silver',dmg=1.08,ar=1.08,value=1.9,skill=45,holy=1.5,tint={225,238,255}},{id='ember',name='Ember',dmg=1.22,ar=1.16,value=3,skill=68,fire=5,tint={255,150,90}},{id='frost',name='Frost',dmg=1.22,ar=1.22,value=3,skill=68,cold=5,tint={150,225,255}}}
X.metal={} for i,m in ipairs(X.metals) do m.n=i X.metal[m.id]=m end
X.quality={[0]='','Fine','Masterwork'}
-- Slots -----------------------------------------------------------------------
-- The places for gear, in the order of the Worn tab. The rules, the repair, the saves and the menu read this list, so a pack adds a slot with one row.
--   side    The column in the Worn tab: 1 holds the pieces on the body, and 2 holds the others.
--   wears   A blow on the hero can wear this piece down.
--   small   A find for this slot has at most one magic mark, and the mark has half of its strength.
--   apart   A beast wears the piece, so it changes no number of the hero. text then replaces the line of the armour.
--   shown   A function of the hero. The tab shows the empty slot only when it returns true.
--   like    An empty slot shows a pale picture of this item.
X.slots={
  {id='head',name='Head',side=1,wears=true,like='helm'},
  {id='body',name='Body',side=1,wears=true,like='plate'},
  {id='hands',name='Hands',side=1,wears=true,small=true,like='gauntlets'},
  {id='legs',name='Legs',side=1,wears=true,small=true,like='greaves'},
  {id='feet',name='Feet',side=1,wears=true,small=true,like='warboots'},
  {id='weapon',name='Weapon',side=2,like='broadsword'},
  {id='shield',name='Shield',side=2,wears=true,like='buckler'},
  {id='cloak',name='Cloak',side=2,wears=true,like='cloak'},
  {id='ring',name='Ring',side=2,like='ring'},
  {id='charm',name='Charm',side=2,like='charm'}
}
-- The properties that count for the hero from each worn piece and from each set. hero.worn holds the result.
-- The values of sum add up. A value of part takes that percentage away, so 2 pieces with 40 stop 64 percent and never all.
X.powers={mana='sum',haste='sum',power='sum',slow='sum',block='sum',guard='sum',nimble='sum',hide='sum',fireproof='part'}
-- The property that lowers each kind of damage. A blow names its kind, such as {fire=5}.
X.proofs={fire='fireproof'}
-- Sets of armour. A row is {id='rime',name='Rime',pieces={'rime_helm','rime_plate'},[2]={frostproof=15},[4]={frostproof=40}}.
-- A number is a count of worn pieces, and its table holds properties from X.powers. Only the highest step that the hero reaches counts.
-- Three fields shape the moment of the last piece. full is the line of text, and glow is the colour of the sparks.
-- show is the kind of the mark that rises around the hero, such as 'frost'.
X.sets={}
-- Magic marks on found items.
X.marks={
  {'might','of the Bull',2,8,{'jewel','armor'}},{'grace','of the Hare',2,8,{'jewel','armor'}},{'wit','of the Owl',2,8,{'jewel','armor'}},{'hp','of Oak',5,30,{'jewel','armor'}},{'mana','of Moonlight',5,30,{'jewel','armor'}},
  {'crit','of the Hawk',3,14,{'weapon','jewel'}},{'leech','of Thirst',2,9,{'weapon'}},{'haste','of Swiftness',4,18,{'weapon','jewel'}},{'dmg','of Ruin',6,40,{'weapon'}},{'fire','of Embers',2,10,{'weapon'}},{'cold','of Rime',2,10,{'weapon'}},
  {'ward','of Warding',1,7,{'armor','jewel'}},{'regen','of Moss',1,5,{'armor','jewel'}},{'luck','of Fortune',5,40,{'jewel','armor'}},{'power','of Sorcery',4,24,{'weapon','jewel'}}
}
X.mark={} for _,m in ipairs(X.marks) do X.mark[m[1]]=m end
X.markNames={might='Might',grace='Grace',wit='Wit',hp='Health',mana='Mana',crit='Critical %',leech='Leech %',haste='Haste %',dmg='Damage %',fire='Fire damage',cold='Cold damage',ward='Ward',regen='Regeneration',luck='Luck',power='Spell power %'}
-- One line of text for each property of a weapon or a shield. The value of the property goes in the place of %d.
X.traits={
  {'stun','May stun'},{'power','Spell power +%d%%'},{'mana','Mana +%d'},{'stab','Deadly from hiding'},{'fire','Burns: +%d','ffa040'},{'bleed','Bleeds %d a second for 5 seconds'},{'venom','May poison: %d a second'},
  {'pierce','Ignores half of the armour'},{'through','The bolt goes through one foe'},{'flight','Its arrows fly faster'},{'cleave','Hits 5 foes with full force'},{'sunder','Each hit breaks %d armour, 5 times'},{'brace','Double damage to a foe that charges'},{'guard','Blocks %d%% of the blows'},{'drain','+%d mana for each kill'},{'chop','Can fell trees'},{'hide','Harder to see when you sneak: %d%%'},
  {'bash','A block pushes the foe back'},{'spikes','Spikes return %d damage'},{'nimble','A roll costs %d less stamina'},{'snare','A block holds the foe for %d seconds'},{'wall','Stops each arrow from the front'},{'haste','Blows are %d%% faster'},{'feast','+%d health for each kill'},
  {'blind','A block blinds the dead'},{'dread','A block frightens a small foe'},{'bolts','Can block bolts of magic'},{'fireproof','Fire hurts you %d%% less'}
}
-- The lines for the properties of an item or of a step of a set. Each line is {text,colour}.
function X.traitLines(d)
  local l={}
  for _,q in ipairs(X.traits) do local v=d[q[1]] if v then l[#l+1]={q[2]:format(v==true and 0 or v),q[3]} end end
  return l
end
-- Recipes ------------------------------------------------------------------
-- Result, count, station, skill, difficulty, parts. "metal" stands for any ingot.
X.recipes={}
local function make(id,n,station,skill,diff,parts,o) o=o or {} o.id,o.n,o.station,o.skill,o.diff,o.parts=id,n,station,skill,diff,parts X.recipes[#X.recipes+1]=o end
for _,o in ipairs({'copper','iron','silver','ember','frost'}) do make(o,1,'forge','mining',({copper=0,iron=12,silver=42,ember=64,frost=64})[o],{{o..'_ore',2}}) end
make('dagger',1,'forge','smithing',5,{{'metal',3}}) make('scimitar',1,'forge','smithing',22,{{'metal',7}}) make('broadsword',1,'forge','smithing',28,{{'metal',9}}) make('longsword',1,'forge','smithing',48,{{'metal',13}}) make('mace',1,'forge','smithing',20,{{'metal',7},{'board',1}}) make('axe',1,'forge','smithing',24,{{'metal',8},{'board',1}}) make('greataxe',1,'forge','smithing',52,{{'metal',15},{'board',2}}) make('warhammer',1,'forge','smithing',50,{{'metal',15},{'board',2}}) make('spear',1,'forge','smithing',26,{{'metal',5},{'board',3}}) make('pike',1,'forge','smithing',54,{{'metal',9},{'board',5}})
make('ringmail',1,'forge','smithing',34,{{'metal',14}}) make('chainmail',1,'forge','smithing',52,{{'metal',18}}) make('plate',1,'forge','smithing',74,{{'metal',28}}) make('helm',1,'forge','smithing',26,{{'metal',7}}) make('greathelm',1,'forge','smithing',58,{{'metal',12}}) make('kite',1,'forge','smithing',44,{{'metal',10},{'board',2}}) make('pickaxe',1,'forge','smithing',8,{{'iron',3},{'board',1}}) make('hatchet',1,'forge','smithing',8,{{'iron',3},{'board',1}}) make('shovel',1,'forge','smithing',8,{{'iron',3},{'board',1}}) make('lockpick',4,'forge','smithing',12,{{'iron',1}}) make('drakescale',1,'forge','smithing',85,{{'scale',14},{'silver',6}}) make('drakehelm',1,'forge','smithing',80,{{'scale',6},{'silver',3}}) make('ring',1,'forge','smithing',60,{{'silver',2},{'gem',1}},{magic=true}) make('charm',1,'forge','smithing',66,{{'silver',2},{'gem',1},{'horn',1}},{magic=true})
make('board',2,'bench','carpentry',0,{{'log',1}}) make('arrow',15,'bench','carpentry',5,{{'board',1},{'feather',3}}) make('buckler',1,'bench','carpentry',12,{{'board',5}}) make('bow',1,'bench','carpentry',26,{{'board',7}}) make('longbow',1,'bench','carpentry',56,{{'board',12},{'silk',2}}) make('crossbow',1,'bench','carpentry',50,{{'board',8},{'iron',4}}) make('staff',1,'bench','carpentry',24,{{'board',6},{'moonbell',2}}) make('runestaff',1,'bench','carpentry',74,{{'board',10},{'sapphire',1},{'silver',3}}) make('rod',1,'bench','carpentry',10,{{'board',3},{'silk',1}}) make('boat',1,'bench','carpentry',55,{{'board',50},{'fabric',6}})
make('fabric',1,'bench','carpentry',4,{{'wool',2}}) make('bandage',6,'bench','carpentry',0,{{'fabric',1}}) make('cloth',1,'bench','carpentry',6,{{'fabric',2}}) make('robe',1,'bench','carpentry',18,{{'fabric',5}}) make('cloak',1,'bench','carpentry',14,{{'fabric',4}}) make('hood',1,'bench','carpentry',10,{{'fabric',2}}) make('hat',1,'bench','carpentry',16,{{'fabric',3}}) make('cap',1,'bench','carpentry',10,{{'hide',2}}) make('leather',1,'bench','carpentry',20,{{'hide',8}}) make('studded',1,'bench','carpentry',38,{{'hide',10},{'iron',3}})
make('heal_potion',1,'brew','alchemy',14,{{'redcap',3}}) make('mana_potion',1,'brew','alchemy',26,{{'moonbell',3}}) make('cure_potion',1,'brew','alchemy',10,{{'redcap',1},{'moonbell',1}}) make('vigor_potion',1,'brew','alchemy',8,{{'emberbloom',2}}) make('night_potion',1,'brew','alchemy',6,{{'moonbell',1},{'silk',1}}) make('swift_potion',1,'brew','alchemy',44,{{'frostfern',2},{'emberbloom',2}}) make('venom_flask',1,'brew','alchemy',40,{{'silk',2},{'redcap',2},{'bonedust',1}})
make('bread',2,'cook','cooking',0,{{'grain',3}}) make('roast',1,'cook','cooking',4,{{'meat',1}}) make('cooked_fish',1,'cook','cooking',6,{{'anyfish',1}}) make('fish_stew',1,'cook','cooking',34,{{'anyfish',2},{'cabbage',1}}) make('berry_pie',1,'cook','cooking',42,{{'grain',3},{'berries',5}})
X.groups={metal={'iron','copper','silver','ember','frost'},gem={'ruby','sapphire','emerald','pearl'},anyfish={'fish','redfin','goldfin'}}
X.stations={forge='Forge',bench='Workbench',brew='Cauldron',cook='Fire'}
-- Spells -------------------------------------------------------------------
X.spells={
  {id='spark',name='Spark',words='Gnist eld',circle=1,mana=5,parts={{'emberbloom',1}},text='A quick bolt of light.',aim='foe',dmg={9,15},bolt='bolt_star'},
  {id='mend',name='Mend',words='Gro helan',circle=1,mana=8,parts={{'redcap',1}},text='Close wounds.',aim='self'},
  {id='lantern',name='Lantern',words='Lys vaka',circle=1,mana=5,parts={{'moonbell',1}},text='A light follows you for 5 minutes.',aim='self'},
  {id='ward',name='Ward',words='Skjol um',circle=1,mana=9,parts={{'moonbell',1},{'silk',1}},text='Absorbs damage for a minute.',aim='self'},
  {id='ember',name='Emberfall',words='Brann falle',circle=2,mana=13,parts={{'emberbloom',2}},text='A bolt that bursts among foes.',aim='foe',dmg={18,28},bolt='bolt_fire',burst=1.7},
  {id='venom',name='Venom',words='Eiter bit',circle=2,mana=11,parts={{'redcap',1},{'silk',1}},text='Poisons a foe.',aim='foe',dmg={5,9},bolt='bolt_venom',poison=4},
  {id='swift',name='Fleetfoot',words='Rask fot',circle=2,mana=10,parts={{'frostfern',1}},text='Move faster for 40 seconds.',aim='self'},
  {id='cure',name='Cleanse',words='Rein blod',circle=2,mana=8,parts={{'redcap',1},{'moonbell',1}},text='Removes poison.',aim='self'},
  {id='blink',name='Blink',words='Hopp bort',circle=3,mana=13,parts={{'frostfern',1},{'moonbell',1}},text='Jump 6 tiles forward.',aim='dir'},
  {id='thorns',name='Briar Snare',words='Klunger ris',circle=3,mana=17,parts={{'silk',1},{'redcap',2}},text='Thorns hold nearby foes.',aim='area'},
  {id='homeward',name='Homeward',words='Heim no',circle=3,mana=18,parts={{'moonbell',2},{'bonedust',1}},text='Travel to a marked rune or waystone.',aim='travel'},
  {id='bind',name='Bind',words='Merk stad',circle=3,mana=22,parts={{'bonedust',2},{'moonbell',1}},text='Mark a blank rune or a waystone with this place.',aim='bind'},
  {id='storm',name='Stormcall',words='Toren slaa',circle=4,mana=26,parts={{'emberbloom',2},{'moonbell',2}},text='Lightning strikes up to 5 foes.',aim='area',dmg={30,46}},
  {id='rime',name='Rimeburst',words='Rim taker',circle=4,mana=22,parts={{'frostfern',3}},text='Frost hurts and slows all near you.',aim='area',dmg={22,34}},
  {id='wisp',name='Call Wisp',words='Vette kom',circle=4,mana=30,parts={{'moonbell',2},{'bonedust',2}},text='A wisp fights beside you.',aim='self'},
  {id='archway',name='Open Arch',words='Port opne',circle=4,mana=36,parts={{'moonbell',2},{'silk',2},{'bonedust',2}},text='Travel to any arch you know.',aim='arch'}
}
X.spell={} for i,s in ipairs(X.spells) do s.n=i X.spell[s.id]=s end
X.circleSkill={0,25,48,70}
-- Creatures ----------------------------------------------------------------
-- Health, damage low and high, armour, speed, swing time, reach, sight, gold, side, extra values.
-- Extra values of a large creature:
--   body    The radius in tiles, up to 1.6. The reach then counts from the edge of the body.
--   tall    The height in pixels for the name and the bar. Without it, the game measures the figure.
--   force   A body of .9 and more breaks trees and boulders on its way to a foe. The value false stops that.
-- Extra values of a boss:
--   boss    {days=3,title='...',name='...',lair=true}: a bar, a good item and a saved time of the return. The days count the time of play.
--           name replaces the name of the kind. With lair, only the creature in the lair of a cave is the boss.
--           away and again are the two lines for a boss without a lair: after its fall, with %s for the time, and at its return.
--   phases  {.66,.33}: marks on the bar. m.phase starts at 1 and rises at each mark, and G.on('phase',fn) tells it.
--           The deeds of a phase have the fields phase, till and opens, see blows.lua. words={[2]='...'} is the line of a lord or a boss
--           at the start of phase 2, and looks={[2]='...'} is its look from then on, a name in cast.lua.
--   title   The line below the name of a lord in the bar.
local C={}
X.creatures=C
local kind=require('crowd').kind
-- A creature without the field xp teaches nothing.
local function mob(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,side,o) o=o or {} o.xp=o.xp or 0 o.id,o.name,o.hp,o.lo,o.hi,o.ar,o.speed,o.time,o.reach,o.sight,o.gold,o.side=id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,side o.look=o.look or id C[id]=kind(o) end
mob('hen','Hen',5,1,1,0,2.2,1,1,3,0,'prey',{drops={{'feather',4,12},{'meat',1,1}},size=1,tame=0,xp=1}) mob('rabbit','Rabbit',6,1,1,0,4.4,1,1,5,0,'prey',{drops={{'meat',1,1},{'hide',1,1,.4}},size=1,tame=5,xp=1}) mob('sheep','Sheep',16,1,2,0,2,1.3,1,3,0,'prey',{drops={{'wool',2,4},{'meat',1,2}},tame=8,xp=2}) mob('ox','Ox',46,4,8,2,2.2,1.6,1.4,3,0,'prey',{drops={{'hide',3,5},{'meat',3,5}},tame=20,size=3,xp=5}) mob('ram','Ram',32,3,6,2,3,1.3,1.3,4,0,'prey',{drops={{'wool',1,3},{'horn',1,1,.5},{'meat',1,2}},tame=18,xp=4}) mob('deer','Deer',24,2,4,0,4.8,1.2,1.2,7,0,'prey',{drops={{'hide',2,3},{'meat',2,3}},tame=22,xp=3}) mob('stag','Great Stag',48,5,9,2,5,1.2,1.4,7,0,'prey',{drops={{'hide',3,5},{'meat',2,4},{'horn',1,2}},tame=38,size=3,xp=8})
mob('horse','Wild Horse',52,4,8,1,5.4,1.3,1.4,6,0,'prey',{drops={{'hide',3,5},{'meat',2,3}},tame=30,size=3,ride=1,xp=5})
mob('rat','Giant Rat',16,2,5,0,2.7,1,1.2,5,3,'foe',{drops={{'hide',1,1,.4}},tame=12,xp=4}) mob('bat','Cave Bat',14,2,5,0,3.6,.9,1.2,6,0,'foe',{fly=14,xp=4}) mob('hawk','Hawk',18,3,6,0,4.2,1,1.2,5,0,'prey',{fly=14,drops={{'feather',8,20}},tame=34,xp=4}) mob('snake','Adder',18,2,5,0,2.6,1.1,1.3,4,0,'foe',{poison=2,drops={{'hide',1,1,.5}},tame=28,xp=6}) mob('sand_snake','Sand Viper',34,4,9,2,3,1.1,1.4,5,0,'foe',{poison=3,drops={{'hide',1,2}},tame=45,xp=12})
mob('boar','Boar',34,4,8,2,3.4,1.2,1.3,4,0,'foe',{drops={{'hide',2,3},{'meat',2,3}},tame=26,shy=true,xp=8}) mob('wolf','Wolf',34,4,9,1,4,1,1.4,7,0,'hunter',{drops={{'hide',2,3},{'meat',1,1}},tame=36,xp=10}) mob('panther','Panther',44,6,12,2,4.8,.9,1.4,7,0,'hunter',{drops={{'hide',2,4}},tame=50,xp=15}) mob('bear','Bear',78,8,15,4,3.2,1.4,1.5,5,0,'foe',{drops={{'hide',4,6},{'meat',3,5}},tame=52,size=3,shy=true,xp=18}) mob('white_bear','White Bear',120,11,20,6,3.2,1.4,1.6,6,0,'foe',{drops={{'hide',5,8},{'meat',3,5}},tame=68,size=3,xp=30}) mob('frost_wolf','Frost Wolf',58,7,14,3,4.2,1,1.4,8,0,'hunter',{drops={{'hide',2,4}},tame=58,cold=2,xp=20})
mob('dire_wolf','Dire Wolf',90,9,17,4,4.6,1,1.5,7,0,'hunter',{drops={{'hide',3,6}},tame=62,ride=2,size=3,xp=26}) mob('war_boar','War Boar',110,10,18,8,3.8,1.3,1.5,5,0,'foe',{drops={{'hide',4,6},{'horn',1,2}},tame=66,ride=3,size=3,shy=true,xp=28}) mob('nightmare','Nightmare',190,14,26,10,5,1.1,1.6,8,0,'foe',{fire=6,tame=90,ride=4,size=3,xp=70,drops={{'emberbloom',3,8}}})
mob('slime','Slime',28,3,6,0,2,1.3,1.2,5,4,'foe',{split='slime_small',poison=1,drops={{'moonbell',1,2,.3}},xp=7}) mob('slime_small','Slimeling',10,1,3,0,2.6,1.1,1.1,5,0,'foe',{size=1,xp=2}) mob('ember_slime','Ember Slime',52,6,12,2,2.2,1.2,1.3,5,8,'foe',{fire=3,drops={{'emberbloom',1,3,.6}},xp=17})
mob('spider','Giant Spider',36,4,9,1,3.4,1,1.4,7,5,'foe',{poison=3,drops={{'silk',1,3}},tame=48,xp=13}) mob('widow','Brood Widow',170,12,22,6,3.2,1.2,1.9,8,60,'foe',{poison=5,size=4,drops={{'silk',6,10}},xp=60}) mob('scorpion','Scorpion',60,7,14,7,2.8,1.2,1.6,6,6,'foe',{poison=4,tame=56,size=3,xp=20})
mob('bandit','Bandit',48,5,11,3,3.5,1,1.4,7,28,'foe',{folk=true,drops={{'bandage',1,4,.5},{'lockpick',1,3,.3}},gear=.14,xp=14}) mob('brigand','Brigand',42,6,12,2,3,1.7,7,8,28,'foe',{folk=true,shot='arrow',drops={{'arrow',5,15}},gear=.14,xp=15})
mob('orc','Orc',54,6,13,4,3.2,1.15,1.6,7,20,'foe',{gear=.12,drops={{'meat',1,1,.3}},xp=16}) mob('orc_archer','Orc Archer',42,5,11,2,3,1.6,7,8,22,'foe',{shot='arrow',drops={{'arrow',6,18}},gear=.1,xp=17}) mob('orc_shaman','Orc Shaman',50,9,17,2,2.8,2.1,6.5,8,38,'foe',{shot='bolt_venom',drops={{'redcap',2,5},{'bonedust',1,3}},gear=.18,xp=24})
mob('ogre','Ogre',130,13,25,6,2.5,1.7,1.9,6,55,'foe',{size=3,gear=.16,drops={{'trophy',1,1,.1}},xp=36}) mob('ettin','Ettin',180,15,29,8,2.6,1.6,2,6,80,'foe',{size=4,gear=.2,drops={{'trophy',1,1,.15}},xp=50}) mob('troll','Troll',140,11,22,6,3.2,1.2,1.8,7,60,'foe',{size=3,regen=5,gear=.18,drops={{'trophy',1,1,.12}},xp=42})
mob('skeleton','Skeleton',44,5,12,3,2.9,1.1,1.6,7,14,'foe',{dead=true,gear=.1,drops={{'bonedust',1,3}},xp=13}) mob('skeleton_archer','Bone Archer',38,6,12,2,2.7,1.6,7,8,16,'foe',{dead=true,shot='arrow',gear=.1,drops={{'bonedust',1,3},{'arrow',5,12}},xp=15}) mob('drowned','Drowned',62,6,13,1,1.9,1.4,1.5,6,12,'foe',{dead=true,sheds={'slime',0x5f7f6c},poison=1,gear=.08,drops={{'bonedust',1,2}},xp=15}) mob('wraith','Wraith',66,9,17,2,3.4,1.2,1.5,8,30,'foe',{dead=true,ghost=true,leech=.5,gear=.16,drops={{'moonbell',1,4}},xp=26}) mob('lich','Lich',160,16,28,6,2.5,1.9,7.5,9,140,'foe',{dead=true,shot='bolt_frost',gear=.5,drops={{'bonedust',4,8},{'sapphire',1,1,.3}},xp=75})
mob('golem','Stone Golem',150,14,24,14,2.1,1.7,1.7,6,0,'foe',{size=3,stone=true,drops={{'iron_ore',2,6},{'silver_ore',1,3,.5},{'emerald',1,1,.12}},xp=40}) mob('ice_golem','Ice Golem',170,14,25,13,2.1,1.7,1.7,6,0,'foe',{size=3,cold=4,stone=true,drops={{'frost_ore',2,5},{'sapphire',1,1,.12}},xp=46}) mob('ember_golem','Ember Golem',180,16,28,13,2.2,1.6,1.7,6,0,'foe',{size=3,fire=5,stone=true,drops={{'ember_ore',2,5},{'ruby',1,1,.12}},xp=50})
mob('treant','Treant',150,12,22,9,1.9,1.6,1.9,5,0,'foe',{size=3,drops={{'log',4,9},{'redcap',1,4}},xp=36}) mob('blight','Blightwood',190,15,27,10,2.1,1.5,1.9,6,0,'foe',{size=3,poison=3,drops={{'log',3,6},{'moonbell',2,5}},xp=48}) mob('wisp','Wisp',40,8,14,0,3.8,1.7,6,6,0,'calm',{shot='bolt_star',fly=6,light={150,225,255,60},drops={{'moonbell',2,4}},xp=16})
mob('imp','Imp',46,7,13,2,3.7,1.5,6,8,20,'foe',{shot='bolt_fire',fire=2,drops={{'emberbloom',1,3}},gear=.08,xp=22}) mob('gargoyle','Gargoyle',120,12,22,12,3.3,1.2,1.7,7,48,'foe',{size=3,stone=true,gear=.2,drops={{'silver_ore',1,4}},xp=44}) mob('harpy','Harpy',52,6,12,1,3.8,1.2,1.5,8,32,'foe',{fly=8,sheds={'feather',0xb08a5e},gear=.12,drops={{'feather',10,25}},xp=24}) mob('daemon','Daemon',280,20,36,14,3.4,1.4,2,8,180,'foe',{size=4,fire=8,gear=.55,drops={{'ruby',1,1,.4}},xp=120})
mob('drake','Drake',190,15,27,12,3.3,1.4,2,8,90,'foe',{size=4,body=.45,fire=4,tame=84,gear=.3,drops={{'scale',2,5},{'meat',3,5}},xp=75}) mob('frost_drake','Frost Drake',200,15,28,12,3.3,1.4,2,8,95,'foe',{size=4,body=.45,cold=4,tame=88,gear=.3,drops={{'scale',2,5}},xp=80}) mob('dragon','Dragon',1150,80,134,20,3.5,1.5,2.5,10,700,'foe',{size=5,body=.8,fire=10,gear=1,gifts=3,drops={{'scale',8,14},{'ruby',1,3},{'emerald',1,2}},boss={days=3,name='Old Hraun',title='Terror of Sunder Isle',lair=true},xp=400}) mob('sea_serpent','Sea Serpent',150,14,26,8,3.4,1.5,2.4,9,60,'foe',{size=4,swim=true,gear=.25,drops={{'scale',1,3},{'pearl',1,1,.35},{'treasure_map',1,1,.3}},xp=55})
-- The lords.
mob('the_stag','The Stag',420,18,31,8,3.5,1.3,2.4,9,260,'foe',{lord=1,title='Lord of Stag Hollow',size=4,sheds='wood',gear=1,gifts=2,xp=220}) mob('cinder_maul','Cinder Maul',540,16,29,14,2.9,1.6,2.2,9,360,'foe',{lord=2,title='Smith of the Maul Deeps',size=4,fire=5,gear=1,gifts=2,xp=280}) mob('widow_wind','Widow Wind',570,29,51,8,3.6,1.5,6.5,10,380,'foe',{lord=3,title='Weaver of Widow Mire',size=4,ghost=true,shot='web_shot',poison=4,leech=.4,gear=1,gifts=2,xp=320}) mob('white_pike','The White Pike',750,22,38,17,3.4,1.2,2.8,10,460,'foe',{lord=4,title='Warden of the Rime Vault',size=4,cold=8,dead=true,gear=1,gifts=2,xp=380}) mob('ember_fang','Ember Fang',880,46,74,18,3.4,1.5,2.6,10,620,'foe',{lord=5,title='Flame of the Ember Stair',size=5,body=.8,fire=12,gear=1,gifts=3,drops={{'scale',10,16}},xp=480}) mob('hollow_king','The Hollow King',1870,35,62,22,3.6,1.2,2.4,12,1500,'foe',{lord=6,title='Lord of Thornkeep',size=5,dead=true,sheds='shade',leech=.25,gear=1,gifts=4,xp=900})
-- Deeds --------------------------------------------------------------------
-- The blows that a creature shows first. blows.lua explains the fields of a row.
-- A creature of size 3 or more has a heavy deed. It rests after that blow, and the hero can hit it then.
-- A mark needs a fair time. Marks.least gives it, and the rules test checks each row.
-- act is a movement of the body plan. The movement blow is the normal blow, such as the shot of a bow or the thrust of a pike.
local function deeds(id,...) C[id].deeds={...} end
local shout={'Rise!','To me!','Tear them down!'}
-- Farm and wild animals.
deeds('hen',{id='peck',act='blow',form='cone',r=1.1,half=.6,time=.75,rest=.2,wait=6,far=1.2,dmg=1.8})
deeds('rabbit',{id='kick',act='kick',back=true,form='line',r=1.3,half=.35,time=.7,rest=.2,wait=6,far=1.3,dmg=1.9})
deeds('sheep',{id='butt',act='heavy',form='line',r=1.9,half=.4,time=.75,rest=.4,wait=6,far=1.7,dmg=1.8,push=.6})
deeds('ram',{id='charge',act='charge',form='line',r=5.5,half=.45,charge=11,time=.85,rest=.7,wait=8,near=2,far=5.5,dmg=2,push=1.2,sound='growl'},
  {id='butt',act='heavy',form='line',r=1.9,half=.45,time=.75,rest=.4,wait=5,far=1.7,dmg=1.6,push=.8})
deeds('ox',{id='charge',act='charge',form='line',r=6,half=.65,charge=10,time=.95,rest=1,wait=8,near=2,far=6,dmg=2.1,push=1.6,throw=true,sound='growl'},
  {id='stomp',act='stomp',form='circle',r=1.7,time=.8,rest=.6,wait=6,far=1.9,dmg=1.5})
deeds('deer',{id='kick',act='kick',back=true,form='cone',r=1.7,half=.6,time=.8,rest=.3,wait=6,far=1.6,dmg=1.8})
deeds('stag',{id='charge',act='charge',form='line',r=6.5,half=.55,charge=12,time=.9,rest=.9,wait=8,near=2,far=6.5,dmg=2.5,push=1.4,sound='growl'},
  {id='antlers',act='sweep',form='cone',r=2.2,half=.9,time=1,rest=.5,wait=5,far=2.1,cut=-3,shape=false,dmg=1.9,push=.8})
deeds('horse',{id='hooves',act='rear',form='circle',from='ahead',r=1.3,time=1.1,rest=.7,wait=6,far=2.1,dmg=2,push=.8},
  {id='kick',act='kick',back=true,form='cone',r=1.8,half=.7,time=.9,rest=.3,wait=6,far=1.7,shape=false,dmg=1.5,push=1})
deeds('rat',{id='gnaw',act='pounce',form='circle',from='target',track=true,r=.7,leap=10,time=.85,rest=.4,wait=6,near=1.2,far=3.2,dmg=2.5})
deeds('bat',{id='dive',act='dive',form='line',r=4,half=.3,kind='blood',charge=10,time=.7,rest=.4,wait=6,near=1.4,far=4,dmg=2.6})
deeds('hawk',{id='dive',act='dive',form='line',r=5,half=.35,charge=13,time=.75,rest=.4,wait=6,near=1.6,far=5,dmg=1.9})
deeds('snake',{id='strike',act='heavy',form='line',r=2.3,half=.3,kind='venom',time=.7,rest=.45,wait=5,far=2.2,dmg=1.7,sound='growl'})
deeds('sand_snake',{id='strike',act='heavy',form='line',r=2.7,half=.32,kind='venom',time=.72,rest=.5,wait=5,far=2.6,dmg=1.8},
  {id='spit',act='spit',form='circle',from='target',r=1.2,kind='venom',cast='bolt_venom',time=.95,rest=.35,wait=7,near=2,far=5.5,dmg=.8})
-- Beasts of prey.
deeds('boar',{id='charge',act='charge',form='line',r=6,half=.5,charge=11,time=.85,rest=.8,wait=7,near=2,far=6,dmg=2.6,push=1.1,sound='growl'})
deeds('wolf',{id='pounce',act='pounce',form='circle',from='target',track=true,r=.95,leap=14,time=.95,rest=.5,wait=6,near=1.7,far=4.5,dmg=2.5,push=.4})
deeds('panther',{id='pounce',act='pounce',form='circle',from='target',track=true,r=1,leap=18,time=.97,rest=.5,wait=5,near=1.8,far=6,dmg=2.6,push=.4},
  {id='rake',act='sweep',form='cone',r=1.8,half=.9,time=.9,rest=.3,wait=5,far=1.8,cut=-3,shape=false,dmg=2.3})
deeds('bear',{id='maul',act='heavy',form='circle',from='ahead',r=1.5,time=1.2,rest=1,wait=6,far=2.4,dmg=2.5,push=.9,sound='growl'},
  {id='swipe',act='sweep',form='cone',r=2.2,half=1,time=1,rest=.5,wait=5,far=2.1,cut=-3,shape=false,dmg=1.7,push=.6})
deeds('white_bear',{id='maul',act='heavy',form='circle',from='ahead',r=1.7,kind='frost',time=1.3,rest=1,wait=6,far=2.6,dmg=2,push=1,sound='growl'},
  {id='charge',act='charge',form='line',r=6,half=.6,charge=10,time=.95,rest=.9,wait=9,near=2.5,far=6,dmg=2,push=1.4,throw=true,sound='growl'},
  {id='swipe',act='sweep',form='cone',r=2.3,half=1,time=1,rest=.5,wait=5,far=2.2,cut=-3,shape=false,dmg=1.5,push=.6})
deeds('frost_wolf',{id='pounce',act='pounce',form='circle',from='target',track=true,r=1.1,kind='frost',leap=15,time=1,rest=.5,wait=6,near=1.8,far=5,dmg=1.6},
  {id='breath',act='breath',mouth={.7,6},form='cone',r=3.2,half=.38,kind='frost',time=.95,rest=.5,wait=8,near=1.2,far=3.2,dmg=1.1,sound='breath'})
deeds('dire_wolf',{id='pounce',act='pounce',form='circle',from='target',track=true,r=1.35,leap=20,time=1.15,rest=.8,wait=6,near=2,far=5.5,dmg=2.6,push=1,throw=true,sound='growl'},
  {id='rend',act='sweep',form='cone',r=2.1,half=.9,time=.95,rest=.5,wait=5,far=2,cut=-3,shape=false,dmg=2.1},
  {id='howl',act='howl',call='wolf',n=2,away=8,most=1,below=.6,time=.8,rest=.6,wait=30,sound='growl'})
deeds('war_boar',{id='charge',act='charge',form='line',r=8,half=.7,charge=12,time=.95,rest=1.1,wait=7,near=2,far=8,dmg=2.6,push=2,throw=true,sound='growl'},
  {id='gore',act='heavy',form='cone',r=2.1,half=.8,time=1,rest=.6,wait=5,far=2.1,shape=false,dmg=2.2,push=1})
deeds('nightmare',{id='charge',act='charge',form='line',r=8,half=.6,kind='fire',charge=15,time=.95,rest=1,wait=7,near=2,far=8,dmg=2.6,push=1.8,throw=true,sound='growl'},
  {id='hooves',act='rear',form='circle',r=2.3,kind='fire',time=.95,rest=.8,wait=6,far=2.5,dmg=2.3,push=1})
-- Slimes, spiders and what crawls with them.
deeds('slime',{id='hop',act='leap',form='circle',from='target',track=true,r=1.1,kind='venom',leap=26,time=1.05,rest=.9,wait=5,near=1,far=4.2,dmg=1.8})
deeds('slime_small',{id='hop',act='leap',form='circle',from='target',track=true,r=.7,leap=14,time=.85,rest=.5,wait=5,near=1,far=3,dmg=2.6})
deeds('ember_slime',{id='hop',act='leap',form='circle',from='target',track=true,r=1.3,kind='fire',leap=30,time=1.15,rest=.9,wait=5,near=1,far=4.5,dmg=2.6},
  {id='spit',act='spit',form='circle',from='target',r=1.1,kind='fire',cast='bolt_fire',time=.95,rest=.4,wait=7,near=2.5,far=6,dmg=1.5})
deeds('spider',{id='web',act='web',bolts={sprite='web_shot',dmg=.45,hit={web=true}},time=.45,rest=.3,wait=7,near=1.5,far=6},
  {id='pounce',act='leap',form='circle',from='target',track=true,r=.95,kind='venom',leap=20,time=.95,rest=.5,wait=6,near=1.7,far=4.2,dmg=1.8})
deeds('widow',{id='web',act='web',form='cone',r=5,half=.5,kind='silk',time=1.3,rest=.7,wait=8,near=1.5,far=5.5,dmg=.5,hit={root=1.4}},
  {id='pounce',act='leap',form='circle',from='target',track=true,r=2,kind='venom',leap=34,time=1.45,rest=1,wait=7,near=2.5,far=7,dmg=2.6,throw=true},
  {id='stab',act='heavy',form='circle',from='ahead',r=1.4,time=1.15,rest=.8,wait=5,far=2.8,dmg=2.6,push=.8},
  {id='brood',act='roar',call='spider',n=2,most=2,below=.65,time=.8,rest=.6,wait=18})
deeds('scorpion',{id='sting',act='heavy',form='line',r=3,half=.4,kind='venom',time=.8,rest=.8,wait=6,far=3,dmg=2},
  {id='claws',act='sweep',form='cone',r=2.1,half=1.1,time=1,rest=.5,wait=5,far=2.1,cut=-3,shape=false,dmg=1.2})
-- People and orcs.
deeds('bandit',{id='lunge',act='heavy',form='line',r=3.2,half=.4,charge=12,time=.75,rest=.6,wait=7,near=1.3,far=3.2,dmg=2.6,push=.5},
  {id='dust',act='cast',form='cone',r=2.4,half=.5,time=.95,rest=.4,wait=14,far=2.3,share=.5,dmg=.3,hit={slow=1.8,push=0},shape=false,words='Eat dust!'})
deeds('brigand',{id='aim',act='blow',form='line',r=8,half=.28,time=1,rest=.6,wait=7,near=2.5,far=8,dmg=2,shape=false,streak='arrow',life=.5},
  {id='volley',act='blow',bolts={sprite='arrow',n=3,spread=.17,dmg=.8,speed=11},time=.6,rest=.4,wait=9,near=2,far=7})
deeds('orc',{id='cleave',act='sweep',form='cone',r=2.2,half=.8,time=.95,rest=.6,wait=6,far=2.2,cut=2,shape=false,dmg=1.8,push=.6},
  {id='chop',act='heavy',form='circle',from='ahead',r=1.1,time=1.02,rest=.7,wait=8,far=2,dmg=2.2})
deeds('orc_archer',{id='rain',act='blow',form='circle',from='target',r=1.6,time=1.1,rest=.5,wait=8,near=3,far=8,dmg=1.6,cast='arrows'})
deeds('orc_shaman',{id='mend',act='raise',mend=.35,time=.7,rest=.4,wait=7,share=3,words='Grosh nak!'},
  {id='bog',act='raise',form='circle',from='target',r=1.6,kind='venom',cast='bolt_venom',time=1,rest=.5,wait=8,near=1.5,far=7,dmg=1.4,sound='cast'})
-- Giants.
deeds('ogre',{id='slam',act='heavy',form='circle',r=2.2,time=.95,rest=1.1,wait=6,far=2.4,dmg=2.5,push=1.1,throw=true,sound='growl'},
  {id='sweep',act='sweep',form='cone',r=2.7,half=1,time=1.1,rest=.7,wait=6,far=2.6,cut=1,dmg=2.2,push=1.2},
  {id='rock',act='throw',form='circle',from='target',r=1.4,cast='rock',time=1.1,rest=.6,wait=8,near=3,far=8,dmg=2})
deeds('ettin',{id='slam',act='heavy',form='circle',from='ahead',r=1.8,time=1.35,rest=1.2,wait=6,far=2.8,dmg=2.6,push=1.2,throw=true,sound='growl'},
  {id='stomp',act='stomp',form='ring',r=3.7,r0=1.5,time=1.05,rest=.8,wait=8,far=4,dmg=2.3,push=1.4,throw=true},
  {id='sweep',act='sweep',form='cone',r=3,half=1.2,time=1.2,rest=.7,wait=6,far=2.9,cut=1,dmg=2.5,push=1.2})
deeds('troll',{id='smash',act='heavy',form='circle',from='ahead',r=1.6,time=1.25,rest=1,wait=6,far=2.6,dmg=2.6,push=1,sound='growl'},
  {id='sweep',act='sweep',form='cone',r=2.8,half=1.1,time=1.15,rest=.6,wait=5,far=2.7,cut=1,dmg=2.5,push=1.2,throw=true},
  {id='rock',act='throw',form='circle',from='target',r=1.4,cast='rock',time=1.1,rest=.6,wait=8,near=3,far=8,dmg=2.3})
-- The dead.
deeds('skeleton',{id='cleave',act='heavy',form='cone',r=2,half=.6,time=.9,rest=.6,wait=7,far=2,cut=2,shape=false,dmg=2.6})
deeds('skeleton_archer',{id='rain',act='blow',form='circle',from='target',r=1.5,time=1.05,rest=.5,wait=8,near=3,far=8,dmg=2.3,cast='arrows'})
deeds('drowned',{id='grasp',act='raise',form='circle',from='target',r=1.3,kind='water',time=.95,rest=.6,wait=8,near=1.2,far=6,dmg=.9,hit={root=1,push=0}},
  {id='claw',act='heavy',form='cone',r=1.8,half=.7,time=.9,rest=.5,wait=6,far=1.8,cut=3,shape=false,dmg=1.7})
deeds('wraith',{id='reach',act='reach',form='line',r=4,half=.45,kind='shadow',time=.85,rest=.6,wait=6,far=4,dmg=1.7,hit={leech=.5}},
  {id='drift',act='fade',form='circle',from='target',track=true,r=1.4,kind='shadow',leap=0,fade=true,time=1.15,rest=.7,wait=8,near=.8,far=7,dmg=1.7})
deeds('lich',{id='raise',act='raise',raise='skeleton',time=.9,rest=.5,wait=9,share=2,words='Stand again.'},
  {id='rime',act='raise',form='circle',n=4,spread=2.9,each=.22,r=1.3,kind='frost',time=1,rest=.7,wait=8,near=1.5,far=9,dmg=1.9,sound='cast'},
  {id='ring',act='heavy',form='ring',r=3.5,r0=1.3,kind='shadow',time=1,rest=.8,wait=8,far=3.4,dmg=2.1,push=1})
-- Stone and wood.
deeds('golem',{id='slam',act='heavy',form='circle',r=2.3,time=1.05,rest=1.3,wait=6,far=2.4,dmg=2.6,push=1.3,throw=true},
  {id='sweep',act='sweep',form='cone',r=2.5,half=1,time=1.1,rest=.8,wait=6,far=2.4,cut=1,dmg=2.2,push=1.4},
  {id='rock',act='throw',form='circle',from='target',r=1.4,cast='rock',time=1.15,rest=.7,wait=7,near=2.8,far=7,dmg=2.1})
deeds('ice_golem',{id='slam',act='heavy',form='circle',r=2.3,kind='frost',time=1.05,rest=1.3,wait=6,far=2.4,dmg=2.2,push=1.1,throw=true},
  {id='spikes',act='stomp',form='circle',n=5,step=1.45,ahead=1.2,each=.12,r=.95,kind='frost',time=.9,rest=1,wait=7,near=2,far=7.5,dmg=1.9})
deeds('ember_golem',{id='slam',act='heavy',form='circle',r=2.4,kind='fire',time=1.05,rest=1.3,wait=6,far=2.5,dmg=2,push=1.1,throw=true},
  {id='rock',act='throw',form='circle',from='target',r=1.5,kind='fire',cast='rock',time=1.15,rest=.7,wait=7,near=2.8,far=7,dmg=1.6})
deeds('treant',{id='roots',act='root',form='circle',from='target',r=1.6,kind='thorns',time=1,rest=.8,wait=7,near=1.5,far=6.5,dmg=1.4,hit={root=1.2}},
  {id='sweep',act='sweep',form='cone',r=2.8,half=1.1,time=1.2,rest=.9,wait=5,far=2.7,cut=1,dmg=2,push=1.4,throw=true})
deeds('blight',{id='spores',act='heavy',form='circle',r=2.6,kind='venom',time=1.05,rest=1,wait=6,far=2.8,dmg=2},
  {id='roots',act='root',form='circle',n=5,step=1.45,ahead=1.2,each=.12,r=.95,kind='thorns',time=.9,rest=.9,wait=7,near=2,far=7.5,dmg=1.7},
  {id='sweep',act='sweep',form='cone',r=2.8,half=1.1,time=1.2,rest=.8,wait=6,far=2.7,cut=1,dmg=2.1,push=1.4,throw=true})
-- Spirits, daemons and what flies.
deeds('wisp',{id='spark',act='heavy',form='circle',from='target',r=1.25,kind='storm',time=.95,rest=.6,wait=6,near=1.4,far=7,dmg=1.5},
  {id='flare',act='heavy',form='circle',r=1.7,kind='storm',time=.8,rest=.7,wait=7,far=2,dmg=1.7})
deeds('imp',{id='cinder',act='cast',form='circle',from='target',r=1.2,kind='fire',cast='bolt_fire',time=.95,rest=.4,wait=6,near=1.8,far=6.5,dmg=1.2},
  {id='hop',act='leap',form='circle',from='target',track=true,r=1,kind='fire',leap=24,time=1,rest=.5,wait=8,near=2,far=5,dmg=1.4})
deeds('gargoyle',{id='leap',act='leap',form='circle',from='target',track=true,r=1.9,leap=46,time=1.4,rest=1,wait=7,near=2.5,far=7,dmg=2.6,push=1.3,throw=true,sound='growl'},
  {id='claws',act='sweep',form='cone',r=2.3,half=1,time=1.05,rest=.6,wait=5,far=2.2,cut=3,shape=false,dmg=2.5,push=.8})
deeds('harpy',{id='dive',act='heavy',form='line',r=5.5,half=.42,charge=13,time=.85,rest=.6,wait=6,near=1.8,far=5.5,dmg=2.3,push=.6},
  {id='screech',act='roar',form='cone',r=3.4,half=.5,kind='shadow',time=1.05,rest=.5,wait=10,near=1,far=3.4,shape=false,dmg=1.1,hit={stun=.5,slow=1},sound='growl'})
deeds('daemon',{id='fan',act='cast',bolts={sprite='bolt_fire',n=3,spread=.28,dmg=.7,hit={fire=3}},time=.55,rest=.4,wait=5,near=2.5,far=8},
  {id='slam',act='stomp',form='circle',r=2.8,kind='fire',time=1.1,rest=1.1,wait=7,far=3,dmg=2.1,push=1.4,throw=true,sound='growl'},
  {id='lash',act='heavy',form='line',r=5.5,half=.55,kind='fire',time=.95,rest=.7,wait=6,near=1.5,far=5.5,dmg=1.8},
  {id='cinders',act='raise',form='circle',n=7,spread=2.9,each=.16,r=1.3,kind='fire',time=1,rest=.9,wait=12,below=.5,near=1,far=9,dmg=1.2,sound='breath'})
deeds('drake',{id='breath',act='breath',mouth={1.6,6},form='cone',r=5.5,half=.42,kind='fire',time=1.3,rest=1,wait=7,near=1.3,far=6,dmg=2.6,sound='breath'},
  {id='tail',act='sweep',form='circle',r=2.6,time=.95,rest=.9,wait=6,far=2.7,dmg=2.3,push=1.6,throw=true},
  {id='wing',act='wing',form='cone',r=3.4,half=.9,time=1.35,rest=.5,wait=9,far=3.2,share=.6,dmg=.5,push=2.6,throw=true,shape=false,life=.6})
deeds('frost_drake',{id='breath',act='breath',mouth={1.6,6},form='cone',r=5.5,half=.42,kind='frost',time=1.3,rest=1,wait=7,near=1.3,far=6,dmg=2.5,sound='breath'},
  {id='tail',act='sweep',form='circle',r=2.6,time=.95,rest=.9,wait=6,far=2.7,dmg=1.9,push=1.6,throw=true},
  {id='rime',act='stomp',form='ring',r=3.8,r0=1.5,kind='frost',time=1.1,rest=.7,wait=9,far=4,dmg=1.7})
-- Each side of a dragon has a danger of its own: the breath and the claws in front, the wings at both sides and the tail behind.
-- It leaps in the first phase. In the second one it flies and falls on its mark. In the last one fire rains from the sky.
deeds('dragon',{id='breath',act='breath',till=2,mouth={2.1,9},form='cone',r=8,half=.4,kind='fire',time=1.7,rest=1.3,wait=7,near=2,far=9,dmg=2.1,sound='breath'},
  {id='tail',act='sweep',form='cone',turn=math.pi,r=4.2,half=1,time=1.35,rest=1,wait=5,far=4.2,dmg=1.8,push=2,throw=true},
  {id='wings',act='wing',form='cone',turn=math.pi/2,n=2,r=4,half=.6,time=1.2,rest=.8,wait=6,far=4,dmg=1.2,push=2.6,throw=true},
  {id='claw',act='heavy',form='circle',from='ahead',r=2.1,time=1.45,rest=1,wait=5,far=4,dmg=2.1,push=1.4,throw=true},
  {id='crash',act='leap',till=1,form='circle',from='target',track=true,r=3,kind='slam',leap=90,time=1.9,rest=1.4,wait=12,near=1.5,far=10,dmg=2.1,push=2,throw=true,sound='growl'},
  {id='gale',act='wing',phase=2,opens=2,form='circle',r=3.6,time=1.1,rest=.6,wait=14,far=3.4,share=.5,dmg=.8,push=3,throw=true,shape=false,life=.8,sound='growl'},
  {id='stoop',act='dive',phase=2,till=2,opens=2,fly=48,aloft=2.3,form='circle',from='target',track=true,r=3.2,time=1.9,rest=2,wait=14,far=12,dmg=2.25,push=2,throw=true,after='pant'},
  {id='inferno',act='breath',phase=3,mouth={2.1,9},form='cone',r=8.8,half=.58,kind='fire',time=1.95,rest=1.5,wait=7,near=2,far=9.5,dmg=2.25,sound='breath'},
  {id='rain',act='roar',phase=3,opens=3,form='circle',n=7,spread=3.3,each=.17,r=1.5,kind='fire',time=1.1,rest=.9,wait=12,near=1,far=10,dmg=1.9,sound='growl'},
  {id='firefall',act='dive',phase=3,opens=3,fly=48,aloft=2.9,burn={each=.34,r=1.35,time=1.05,dmg=1.5,kind='fire',cast='bolt_fire'},form='circle',from='target',track=true,r=3.2,kind='fire',time=1.9,rest=2.2,wait=15,far=12,dmg=2.2,push=2,throw=true,after='pant'})
deeds('sea_serpent',{id='surge',act='dive',form='line',r=7,half=.8,kind='water',time=1,rest=1,wait=7,near=1.5,far=7,dmg=1.9,push=2},
  {id='spout',act='spit',form='circle',from='target',r=1.7,kind='water',cast='bolt_frost',time=1,rest=.5,wait=6,near=2,far=9,dmg=1.2})
-- The lords.
deeds('the_stag',{id='briar',act='stomp',form='cone',r=6.5,half=.42,kind='thorns',time=1.45,rest=1,wait=6,near=1.5,far=7.5,dmg=2.7,sound='breath'},
  {id='charge',act='charge',form='line',r=10,half=.9,charge=14,time=1.05,rest=1.2,wait=8,near=3,far=10,dmg=3,push=2,throw=true,sound='growl'},
  {id='ring',act='roar',phase=2,opens=2,form='ring',r=4.5,r0=1.7,kind='thorns',time=1.2,rest=.9,wait=9,far=4.5,dmg=2.3,sound='growl'},
  {id='call',act='roar',call='treant',n=1,crowd=1,time=.9,rest=.6,wait=14,far=12,words=shout,sound='growl'})
deeds('cinder_maul',{id='slam',act='heavy',form='circle',r=3.1,time=1.1,rest=1.3,wait=6,far=3.2,dmg=2.4,push=1.7,throw=true,sound='growl'},
  {id='sweep',act='sweep',form='cone',r=3.6,half=1.1,kind='fire',time=1.4,rest=.9,wait=6,far=3.4,cut=1,dmg=1.9,push=1.4},
  {id='cinders',act='stomp',phase=2,opens=2,form='circle',n=7,spread=3.1,each=.16,r=1.4,kind='fire',time=1,rest=1,wait=9,near=1,far=9,dmg=1.6},
  {id='call',act='roar',call='orc',away=7,time=.9,rest=.6,wait=14,far=12,words=shout,sound='growl'})
deeds('widow_wind',{id='web',act='web',form='cone',r=6,half=.5,kind='silk',time=1.5,rest=.8,wait=7,near=1.5,far=6.5,dmg=.5,hit={root=1.5}},
  {id='wail',act='roar',opens=2,form='ring',r=4.6,r0=1.6,kind='shadow',time=1.2,rest=1,wait=7,far=4.8,dmg=2.2,sound='growl'},
  {id='drift',act='fade',form='circle',from='target',track=true,r=2,kind='shadow',leap=0,fade=true,time=1.45,rest=1,wait=8,near=1,far=9,dmg=2.5},
  {id='call',act='raise',opens=2,call='spider',time=.9,rest=.6,wait=14,far=12,words=shout})
deeds('white_pike',{id='pike',act='blow',form='line',r=8,half=.55,kind='frost',time=.95,rest=1.1,wait=5,near=1.5,far=8,dmg=3},
  {id='rime',act='stomp',opens=2,form='ring',r=4.6,r0=1.5,kind='frost',time=1.15,rest=1,wait=7,far=4.6,dmg=2.3},
  {id='breath',act='breath',mouth={.7,27},form='cone',r=6,half=.45,kind='frost',time=1.4,rest=1,wait=7,near=1.5,far=6.5,dmg=2.5,sound='breath'},
  {id='call',act='raise',opens=2,call='skeleton',time=.9,rest=.6,wait=14,far=12,words=shout})
deeds('ember_fang',{id='breath',act='breath',mouth={2.1,9},form='cone',r=8.5,half=.42,kind='fire',time=1.8,rest=1.3,wait=6,near=2,far=9.5,dmg=2.8,sound='breath'},
  {id='tail',act='sweep',form='circle',r=3.8,time=1.15,rest=1.1,wait=6,far=3.8,dmg=2.3,push=2,throw=true},
  {id='rain',act='roar',phase=2,opens=2,form='circle',n=7,spread=3.3,each=.16,r=1.5,kind='fire',time=1.1,rest=1,wait=11,near=1,far=10,dmg=1.9,sound='growl'},
  {id='call',act='raise',call='imp',time=.9,rest=.6,wait=14,far=12,words=shout,sound='growl'})
deeds('hollow_king',{id='briar',act='raise',opens=3,form='cone',r=7,half=.45,kind='thorns',time=1.55,rest=1,wait=6,near=1.5,far=8,dmg=1.8,sound='breath'},
  {id='doom',act='heavy',form='circle',r=3.4,kind='shadow',time=1.2,rest=1.2,wait=6,far=3.5,dmg=2.4,push=1.6,throw=true,sound='growl'},
  {id='fan',act='cast',bolts={sprite='bolt_venom',n=5,spread=.22,dmg=.6,hit={poison=4}},time=.6,rest=.5,wait=5,near=2.5,far=10},
  {id='call',act='raise',opens=2,call='lich',n=1,time=1,rest=.8,wait=16,far=14,words=shout,sound='growl'})
-- The phases of the lords and of Old Hraun. The marks on their bars show them, and the pauses between their deeds get shorter.
C.the_stag.phases={.7,words={[2]='The Stag stamps. Briars close around you.'}}
C.cinder_maul.phases={.75,words={[2]='Cinder Maul strikes the ground. Embers fall from the roof.'}}
C.widow_wind.phases={.5,words={[2]='Widow Wind cries out for her brood.'}}
C.white_pike.phases={.5,words={[2]='The White Pike calls the dead of the vault.'}}
C.ember_fang.phases={.65,words={[2]='Ember Fang opens its wings. Fire falls from the roof.'}}
C.hollow_king.phases={.66,.33,words={[2]='The Hollow King calls his court.',[3]='The crown of the Hollow King burns. His blows come faster now.'}}
C.dragon.phases={.66,.33,looks={[3]='dragon_hot'},words={[2]='Old Hraun spreads his wings. No blade reaches him in the air.',[3]='The fire in the chest of Old Hraun burns white.'}}
-- The mounts. A save holds the number of a row, so a new one goes to the end. The field ride of a creature is its number.
-- id is the name of the body in C.mounts of cast.lua. The head of riding.lua explains the other fields. gift tells the player what is special.
X.mounts={
  {id='horse',speed=1.55,name='Horse',tireless=true,gift='A gallop takes little of your stamina.'},
  {id='wolf',speed=1.68,name='Dire Wolf',quiet=true,gift='It is quiet. Creatures see you later.'},
  {id='boar',speed=1.45,name='War Boar',push=2,gift='Its charge throws a foe back.'},
  {id='nightmare',speed=1.85,name='Nightmare',fire=true,gift='Its hoofs leave fire that burns foes.'}}
-- The places that a pet takes beside the hero. The others take one.
for id,n in pairs{bear=2,white_bear=2,dire_wolf=2,war_boar=2,nightmare=3,drake=3,frost_drake=3} do C[id].places=n end
-- Shops --------------------------------------------------------------------
X.shops={
  smith={sell={'dagger','scimitar','broadsword','longsword','mace','axe','greataxe','warhammer','spear','pike','ringmail','chainmail','plate','helm','greathelm','kite','pickaxe','hatchet','shovel','iron'},buy={'weapon','armor','tool','good'},teach={'smithing','mining','hafted','blades','shields'}},
  bow={sell={'arrow','bow','longbow','crossbow','leather','studded','cap','hood','buckler','board','feather','hide'},buy={'weapon','armor','good','ammo'},teach={'archery','carpentry','forestry','spears'}},
  mage={sell={'redcap','moonbell','frostfern','emberbloom','bonedust','silk','waystone','staff','robe','hat','mana_potion','night_potion'},buy={'herb','jewel','good','use'},teach={'sorcery','focus','alchemy'},spells=true},
  heal={sell={'bandage','heal_potion','cure_potion','vigor_potion','redcap','moonbell'},buy={'herb','use'},teach={'healing','alchemy'},heals=true},
  inn={sell={'bread','roast','cooked_fish','fish_stew','berry_pie','berries'},buy={'use','good'},teach={'cooking'},rest=true},
  goods={sell={'bandage','bread','arrow','pickaxe','hatchet','rod','shovel','lockpick','cloth','cloak','fabric','cabin_deed','lodge_deed','manor_deed','treasure_map'},buy={'tool','good','herb','use','weapon','armor','jewel','map','ammo'},teach={'fishing','locks','stealth'}},
  stable={sell={},buy={},teach={'taming'},stable=true},
  boat={sell={'boat','rod'},buy={'good','tool'},teach={'fishing'}}
}
-- A person with a role of a pack can do the work of an old role, such as X.roles.elf_smith='smith'.
X.roles={}
-- The number of a region gives the fish that lives only there. A pack adds it in the function game.
X.fish={}
-- Talk ---------------------------------------------------------------------
X.talk={
  goods={'Look around.','Fresh bread today.','Need supplies for the road?'},
  folk={'Keep to the road after dark.','The arches open again. My mother never believed it.','I heard singing in the Elder Weald. Nobody lives there.','Bandits wear hoods. So do honest folk in the rain.','A good hatchet feeds a family.','The Warden wants fighters. Have you seen her in the hall?','Six seals held the thorns back. Five lords took them, and their king has the sixth.','The bloom on the arch glows amber when a storm comes.','My cousin tamed a bear. My cousin has nine fingers.','Fish bite best where the river meets the sea.'},
  crier={'Hear me! The Hollow King stirs in Thornkeep!','Work waits on the notice board!','The Warden of Rowanmere pays for each seal of the five lords!','Beware of raiders on the roads tonight!'},
  guard={'Move along, and keep your blade sheathed.','No trouble in my town.','Orcs again last night. We held the gate.','If you see smoke on the road, run toward the town.'},
  noble={'The hall is cold since the king fell silent.','Do you know what a deed costs? Land is the only honest wealth.','The Warden sleeps less than the guards do.'},
  adventurer={'Watch my left side, friend.','I cleared a barrow once. Bring bandages.','Golems hate a hammer.','Skeletons fear silver. So do I, at these prices.','I will reach Sunder Isle one day.','A wolf with a ring of gold? Strike hard or run.'}
}
X.rumours={'The Old Barrow lies west of Rowanmere. New fighters start there.','The Stag sleeps in a hollow in the Elder Weald.','Cinder Maul forges in the deeps above Copperholt.','Follow the ghost lamps in the Night Fen to find Widow Mire.','Bring fire to the Rime Vault. The White Pike hates it.','The Ember Stair goes down from the Ash Wall. Drink before you go.','Old Hraun keeps its cradle on Sunder Isle. You need a boat or a lucky arch.','At night an arch blooms wild. It may take you to an isle.','Silver bites the dead. Ember and frost bite everything.','A rider on a nightmare outruns every wolf.','A ring of silver or gold marks a champion. Step aside when the ring burns bright.','A great beast comes back to its lair three days after its fall.'}
-- The first quest names stay the same as the lords and regions in the older game.
X.story={
  {'So you are the new blood. I am Isolde Thorne, Warden of Rowanmere.','Six seals bound the briar around Thornkeep. Five lords stole them, and they gave the sixth to the Hollow King.','Now the thorns spread, and he wakes under his keep.','Bring me the five seals of the lords. They open his door.'},
  {'The seals call to each other. I can feel them from here.','The Stag, Cinder Maul, Widow Wind, the White Pike and Ember Fang hold one seal each.','Your map shows each lair. Train, trade and choose your own order.'},
  {'Five seals. I did not dare to hope for this.','The door of Thornkeep opens for you now. It stands in the Blight, to the west.','End the Hollow King, and take the sixth seal from him. Then come home.'},
  {'All six seals are back, and the thorns loosen their grip. You did it.','The realm is yours to walk in peace, or in whatever trouble you prefer.','There is always work, and there is always a wilder road.'}
}
-- The Warden gives an item for a number of seals of the first 5 lords. A row is {seals=2,id='warden_gauntlets',text={...}}, and text holds her words.
-- The hero gets each gift once. An old save gets its gifts at the next talk.
X.gifts={}
X.titles={{0,'Unknown'},{60,'Known'},{180,'Noted'},{420,'Famous'},{900,'Renowned'},{1800,'Legendary'}}
X.houses={
  {name='Cabin',w=6,h=6,wall='log',roof='thatch',price=1200,things={{'bed',1,1},{'chest',3,1},{'hearth',4,1}},slots={{1,3}}},
  {name='Lodge',w=8,h=8,wall='timber',roof='tile',price=3600,things={{'bed',1,1},{'shelf',2,1},{'chest',4,1},{'hearth',6,1},{'table',1,6},{'chair',2,6}},slots={{1,3},{6,3},{6,6}}},
  {name='Manor',w=11,h=10,wall='stone',roof='slate',floor='marble',price=9000,things={{'bed',1,1},{'shelf',2,1},{'chest',4,1},{'chest',5,1},{'hearth',9,1},{'shelf',7,1},{'table',2,8},{'chair',3,8},{'banner',6,1},{'brazier',9,8},{'statue',1,8}},slots={{1,3},{9,3},{9,5},{1,5}}}
}
X.stationThings={forge={'forge',450},bench={'bench',250},brew={'cauldron',300},anvil={'altar',800}}
-- Add a spell to the end of the list.
local function spell(o) o.n=#X.spells+1 X.spells[o.n],X.spell[o.id]=o,o end
-- Voices --------------------------------------------------------------------
-- voices.lua holds the families. pitch above 1 is higher than the family, and step names other feet.
for voice,list in pairs{
  wolf='wolf frost_wolf dire_wolf',bear='bear white_bear',cat='panther',horse='horse nightmare',boar='boar war_boar',ox='ox',sheep='sheep ram',stag='deer stag the_stag',hen='hen',rat='rat rabbit bat',bird='hawk harpy',
  snake='snake sand_snake',wyrm='sea_serpent',slime='slime slime_small ember_slime',bug='spider widow scorpion',man='bandit brigand',orc='orc orc_archer orc_shaman',giant='ogre ettin troll cinder_maul',
  bone='skeleton skeleton_archer',dead='drowned',ghost='wraith widow_wind',daemon='daemon imp lich white_pike hollow_king',stone='golem ice_golem ember_golem gargoyle',wood='treant blight',wisp='wisp',drake='drake frost_drake',dragon='dragon ember_fang'
} do for id in list:gmatch('%S+') do C[id].voice=voice end end
for id,pitch in pairs{white_bear=.92,nightmare=.76,ram=.86,deer=1.1,the_stag=.8,rabbit=.8,bat=1.35,harpy=.72,sand_snake=.9,ember_slime=.85,scorpion=.85,brigand=.9,orc_archer=1.08,orc_shaman=1.16,troll=1.14,ettin=.95,skeleton_archer=1.1,imp=1.25,lich=.8,white_pike=1.12,ice_golem=1.15,ember_golem=.88,gargoyle=1.2,blight=.85,frost_drake=1.1,ember_fang=1.08} do C[id].pitch=pitch end
for id,step in pairs{the_stag='step_heavy',imp='step',lich='step'} do C[id].step=step end
for i,step in ipairs{'hoof','step_paw','hoof','hoof'} do X.mounts[i].step=step end
require('more').each('data',X,{add=add,weapon=weapon,armour=armour,supply=supply,make=make,mob=mob,spell=spell})
-- Each mount knows its creature.
for id,c in pairs(X.creatures) do if c.ride and X.mounts[c.ride] then X.mounts[c.ride].mob=id end end
-- Find a slot by its name, and the set of a piece.
X.slot,X.setOf={},{}
for i,s in ipairs(X.slots) do s.n=i X.slot[s.id]=s end
for i,q in ipairs(X.sets) do q.n=i for _,id in ipairs(q.pieces) do X.setOf[id]=q end end
return X
