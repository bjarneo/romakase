-- The Weaver: 24 clothes with a use of their own, four sets of cloth, pots of dye, the weavers of the towns, the loom and two saved outfits.
-- more/cloth.lua holds the dyes and clothes.lua the forms. An item with the field dye has a colour, and guise names the item that it looks like.
--   weaver/rules.lua    what clothes do, the pots of rare dye, the dress jobs, the outfits, and what people say about clothes.
--   weaver/windows.lua  the pages Dye and Look of a weaver, and the window with the two outfits.
--   weaver/words.lua    the texts.
-- scripts/thornkeep/weaver.lua draws the sprites, builds the houses and the fields, and tests the rules.
local A={}

-- Id, name, slot, value, armour, weight, properties, difficulty at the loom and parts. The form of each piece has the name of the item.
local pieces={
  -- The body.
  {'tunic','Tunic','body',36,2,2,{hide=6},8,{{'fabric',3}}},
  {'doublet','Doublet','body',120,3,3,{deal=4},36,{{'fabric',5},{'hide',2}}},
  {'longdress','Long Dress','body',95,1,2,{mana=8,deal=2},28,{{'fabric',6}}},
  {'finerobe','Fine Robe','body',260,2,3,{deal=6},56,{{'fabric',7},{'silk',8},{'feather',10}}},
  {'magecoat','Mage Coat','body',300,3,3,{mana=26},60,{{'fabric',7},{'silk',8},{'moonbell',6}}},
  -- The legs, the hands and the feet.
  {'kilt','Kilt','legs',44,.6,1,{carry=20},16,{{'fabric',3},{'wool',1}}},
  {'skirt','Skirt','legs',38,.3,1,{mana=5},12,{{'fabric',3}}},
  {'trousers','Trousers','legs',40,.7,1,{hide=5},14,{{'fabric',3}},plural=true},
  {'softgloves','Soft Gloves','hands',48,.3,1,{picks=10},24,{{'hide',2},{'fabric',1}},plural=true},
  {'highboots','High Boots','feet',74,.9,2,{frostproof=12},30,{{'hide',5},{'fabric',1}},plural=true},
  {'sandals','Sandals','feet',26,.2,1,{flow=10},6,{{'hide',2}},plural=true},
  -- Over the shirt. This place is new, and plate lets it show.
  {'apron','Apron','over',30,.4,1,{craft=4},6,{{'fabric',2}}},
  {'tabard','Tabard','over',92,.6,2,{pay=15},34,{{'fabric',5}}},
  {'surcoat','Surcoat','over',112,1,3,{frostproof=15},42,{{'fabric',7},{'wool',2}}},
  {'sash','Sash','over',52,.2,1,{mana=8},22,{{'fabric',2},{'silk',2}}},
  -- Cloaks.
  {'shortcape','Short Cape','cloak',82,1,1,{deal=3},32,{{'fabric',4},{'silk',1}}},
  {'hoodcloak','Hooded Cloak','cloak',130,2,2,{hide=8},44,{{'fabric',7},{'silk',2}}},
  {'furcloak','Fur Cloak','cloak',215,3,3,{frostproof=30},52,{{'fabric',5},{'hide',8},{'wool',4}}},
  -- Hats. The hood, the cap and the older wide hat of the first version stay what they are.
  {'strawhat','Straw Hat','head',18,.8,1,{reap=1},4,{{'grain',5}}},
  {'flowercrown','Flower Crown','head',24,.4,1,{calm=10},10,{{'moonbell',2},{'redcap',1},{'emberbloom',1}}},
  {'featherhat','Feather Hat','head',66,1,1,{deal=3},26,{{'fabric',4},{'feather',6}}},
  {'tricorn','Tricorn','head',74,1.5,1,{hook=12},28,{{'fabric',3},{'hide',3}},text='Pirates trust it.'},
  {'widehat','Mage Hat','head',96,1,1,{mana=14},38,{{'fabric',5},{'silk',3}}},
  {'circlet','Circlet','head',240,.8,1,{power=5},58,{{'silver',3},{'sapphire',1}}}
}
-- The full sets of cloth. Each one is a trade: magic, stealth, money and work.
local sets={
  {id='scholar',name='Scholar',pieces={'magecoat','widehat','sash','sandals'},[2]={mana=10},[4]={mana=30,flow=40},glow={150,190,255},
    full='All 4 pieces of the Scholar. Your thoughts run like water.',source='Mage Coat, Mage Hat, Sash and Sandals.'},
  {id='footpad',name='Footpad',pieces={'tunic','trousers','softgloves','hoodcloak'},[2]={hide=5},[4]={hide=15,ambush=30},glow={150,170,150},
    full='All 4 pieces of the Footpad. Not even your shadow hears you.',source='Tunic, Trousers, Soft Gloves and Hooded Cloak.'},
  {id='market',name='Market',pieces={'finerobe','featherhat','shortcape','highboots'},[2]={deal=2},[4]={deal=7,carry=25},glow={255,214,110},
    full='All 4 pieces of the Market. Each trader sees a friend in you.',source='Fine Robe, Feather Hat, Short Cape and High Boots.'},
  {id='workday',name='Workday',pieces={'apron','strawhat','kilt'},[2]={craft=3},[3]={craft=6,thrift=20},glow={214,196,140},
    full='All 3 pieces of the Workday. Good hands waste nothing.',source='Apron, Straw Hat and Kilt.'}
}
A.pieces,A.sets=pieces,sets

-- The parts of each pot. Red, gold, blue and violet herbs mix like colours: gold and blue make green, and all of them make brown.
local pots={
  madder={6,{{'redcap',3}}},saffron={6,{{'emberbloom',3}}},woad={8,{{'frostfern',3}}},heather={8,{{'moonbell',3}}},
  moss={14,{{'emberbloom',2},{'frostfern',1}}},lagoon={14,{{'frostfern',2},{'emberbloom',1}}},
  walnut={16,{{'redcap',1},{'emberbloom',1},{'frostfern',1}}},ash={12,{{'moonbell',2},{'log',1}}}
}
-- A bright pot comes from two natural pots, or from one pot and a thing that makes it bright. The first number is the count of the pots.
local loud={
  scarlet={1,'madder','bonedust',2},flame={2,'madder','dye_saffron',1},sun={1,'saffron','bonedust',2},lime={2,'saffron','dye_moss',1},emerald={1,'moss','bonedust',2},
  aqua={1,'lagoon','bonedust',2},azure={2,'lagoon','dye_woad',1},royal={1,'woad','bonedust',2},violet={1,'heather','bonedust',2},magenta={2,'heather','dye_madder',1},rose={1,'madder','moonbell',2}
}
-- The rare dyes, and where they come from. of is the creature that leaves the dye. Each chance is one of four, and the fourth one is certain.
local rare={
  {id='ember_glow',of='grimbrand',text='It glows like the last coal of a fire.',way='Grimbrand keeps it on the Ember Stair.'},
  {id='deep_night',tide=true,text='Small stars swim in it.',way='Close the crack of a Gloam Tide.'},
  {id='old_gold',dig=true,text='Gold that kings wore, ground to dust.',way='Dig up the chests that treasure maps show.'},
  {id='frost_white',of='rime_fiend',text='The pot is cold, and it stays cold.',way='A Rime Fiend leaves it behind.'},
  {id='moon_silver',of='pale_knight',text='It shines when nobody holds a light.',way='The Pale Knight rides with it.'},
  {id='spring_green',of='blight',text='It smells of rain on young leaves.',way='A Blightwood hides its last spring below the bark.'}
}
A.pots,A.rare=pots,rare

-- The map -----------------------------------------------------------------------------
function A.defs(D,kit)
  local thing,solid=kit.thing,kit.solid
  thing('flax',{v=2,use='pick',gives='flax',bend=.8})
  -- A tub of dye and a line with wet cloth stand beside the house of a weaver. An older town has a sign for the tailor already.
  thing('dye_tub',solid{v=3}) thing('cloth_line',solid{v=2}) thing('cloth_rack',solid{v=2})
  if not D.things.loom then thing('loom',solid{}) end
  if not D.things.sign_tailor then thing('sign_tailor',solid{}) end
  for _,name in ipairs{'loom','elfloom'} do if D.things[name] then D.things[name].use='weave' end end
end

-- Rows ----------------------------------------------------------------------------------
function A.data(X,kit)
  local supply,make,armour,add=kit.supply,kit.make,kit.armour,kit.add
  table.insert(X.slots,3,{id='over',name='Over',side=1,wears=true,small=true,like='tabard'})
  for id,how in pairs{deal='sum',pay='sum',carry='sum',flow='sum',craft='sum',thrift='sum',reap='sum',picks='sum',hook='sum',calm='sum',ambush='sum'} do X.powers[id]=how end
  X.helps.locks,X.helps.fishing,X.helps.taming='picks','hook','calm'
  for _,t in ipairs{
    {'deal','Traders give you %d%% better prices'},{'pay','Jobs pay you %d%% more'},{'carry','You carry %d more'},{'flow','Mana comes back %d%% faster'},
    {'craft','You make things as if you had %d more skill'},{'thrift','%d%% of what you make costs no parts'},{'reap','You gather %d more from each plant'},
    {'picks','Locks +%d'},{'hook','Fishing +%d'},{'calm','Taming +%d'},{'ambush','A blow from hiding hurts %d%% more'}
  } do X.traits[#X.traits+1]=t end
  X.stations.weave='Loom'
  X.stationThings.weave={'loom',260}

  -- Clothes. The atlas has an icon for each form.
  for _,r in ipairs(pieces) do
    local o={form=r[1],sewn=true,plural=r.plural,text=r.text}
    for k,v in pairs(r[7]) do o[k]=v end
    armour(r[1],r[2],r[1],r[3],r[4],r[5],r[6],o)
    make(r[1],1,'weave','carpentry',r[8],r[9])
  end
  for _,id in ipairs{'cloth','robe','hood','hat','cloak'} do X.items[id].sewn=true end
  -- The hats of Dustwall and Reedholm had an icon only. With a form, the hero wears them and they take a dye.
  for id,form in pairs{drover_hat='ranchhat',reed_hat='strawhat'} do local d=X.items[id] if d then d.form,d.sewn=d.form or form,true end end
  for _,q in ipairs(sets) do X.sets[#X.sets+1]=q end
  -- The older clothes come from the loom too, and the loom wastes less wool than a bench.
  make('fabric',2,'weave','carpentry',2,{{'wool',3}},{from='Wool'}) make('fabric',2,'weave','carpentry',2,{{'cotton',4}},{from='Cotton'}) make('fabric',2,'weave','carpentry',2,{{'flax',4}},{from='Flax'})
  make('cloth',1,'weave','carpentry',4,{{'fabric',2}}) make('hood',1,'weave','carpentry',8,{{'fabric',2}}) make('hat',1,'weave','carpentry',14,{{'fabric',3}})
  make('cloak',1,'weave','carpentry',12,{{'fabric',4}}) make('robe',1,'weave','carpentry',16,{{'fabric',5}})
  make('fabric',1,'bench','carpentry',4,{{'flax',3}},{from='Flax'})
  supply('flax','Flax','flax',3,.2,{kind='good',text='4 flax make 2 fabric at a loom.'})
  add('shears','Shears','shears','tool',14,.5,{text='A sheep gives its wool to calm hands with shears. It keeps its life.'})
  make('shears',1,'forge','smithing',12,{{'iron',1}})

  -- Pots of dye. X.family gives the row of a family by its id, and X.potOf the item that holds a dye.
  X.family,X.potOf={},{}
  for _,f in ipairs(X.dyeing) do
    X.family[f.id]=f
    local q=pots[f.id]
    if q then
      local id='dye_'..f.id
      local names={} for i,s in ipairs(f.shades) do names[i]=X.dyes[s].name X.potOf[s]=id end
      supply(id,'Pot of '..f.name,id,14,.4,{kind='good',text='One pot colours one item at a weaver. Its shades: '..table.concat(names,', ')..'.'})
      make(id,1,'brew','alchemy',q[1],q[2])
    end
    local b=loud[f.id]
    if b then
      local id='dye_'..f.id
      local names={} for i,s in ipairs(f.shades) do names[i]=X.dyes[s].name X.potOf[s]=id end
      supply(id,'Pot of '..f.name,id,22,.4,{kind='good',text='A bright dye. One pot colours one item or your hair at a weaver. Its shades: '..table.concat(names,', ')..'.'})
      make(id,b[1],'brew','alchemy',22,{{'dye_'..b[2],1},{b[3],b[4]}})
    end
  end
  for _,q in ipairs(rare) do
    local id='dye_'..q.id
    X.potOf[q.id]=id
    supply(id,'Pot of '..X.dyes[q.id].name,id,240,.4,{kind='good',text=q.text..' It colours one item at a weaver.'})
  end

  -- Shops. The weaver has 6 of the clothes each day, and the wares of every day.
  local wares={} for _,r in ipairs(pieces) do if r[1]~='circlet' then wares[#wares+1]=r[1] end end
  X.shops.weaver={sell={'fabric','wool','cloth','hood','cloak','shears','dye_madder','dye_woad','dye_saffron','dye_ash'},more=wares,show=6,buy={'good','armor'},teach={'carpentry','alchemy'},pages={'Dye','Look'}}
  for _,role in ipairs{'tailor','elf_weaver'} do
    local s=X.shops[role]
    if s then
      s.pages,s.show=s.pages or {'Dye','Look'},5
      s.more=s.more or role=='tailor' and {'trousers','kilt','skirt','strawhat','apron','highboots','sandals','tricorn','longdress','doublet','shortcape'} or {'magecoat','widehat','sash','sandals','flowercrown','longdress','hoodcloak','finerobe'}
      for _,id in ipairs{'dye_madder','dye_moss','dye_woad'} do s.sell[#s.sell+1]=id end
    end
  end
  require 'more.weaver.words'(X,A)
end
-- A sheep without its wool is thin and pale until the wool grows back.
function A.cast(add,C)
  for id,c in pairs{sheep=0xe2c8b4,ram=0xcbb096} do
    local q,o=C[id],{}
    for k,v in pairs(q.o) do o[k]=v end
    o.wool,o.c,o.tailc,o.girth,o.lr=nil,c,c,o.girth*.74,o.lr*.9
    add(id..'_shorn',q.model,o,q.w,q.h)
  end
end
local rules,windows
function A.game(G,kit) rules=require 'more.weaver.rules' rules.game(A,G,kit) end
function A.deeds(M,kit) rules.deeds(M,kit) end
function A.ui(U,kit) windows=require 'more.weaver.windows' windows.ui(U,kit) end

-- Sounds: the wood of a loom beats twice, a cloth drips, and a brush goes over cloth.
function A.voices(specs)
  specs.loom={{'square',210,150,.05,.16},{'noise',0,0,.06,.3,0,.5},{'noise',0,0,.16,.1,.12,.3,'swell'},{'square',180,130,.06,.18,.3},{'noise',0,0,.07,.34,.3,.55}}
  specs.dye={{'noise',0,0,.4,.22,0,.3,'swell'},{'sine',420,720,.09,.14,.22},{'sine',360,640,.08,.12,.36},{'sine',500,840,.08,.1,.47}}
  specs.sew={{'noise',0,0,.09,.16,0,.75,'swell'},{'noise',0,0,.09,.16,.15,.8,'swell'},{'noise',0,0,.1,.17,.3,.75,'swell'},{'sine',988,988,.2,.08,.42}}
end
-- The heaviest view of the pack: the market of a town at noon with a hero in the most loose cloth, and dyes with an effect.
function A.trial(T)
  T.scene('weaver','a hero in 7 pieces of loose cloth among 20 people of Rowanmere',function()
    local G=require 'game'
    local t=require 'places'.towns[1]
    T.go(t.x+.5,t.y+3.5) T.alone() T.hour(12) T.weather 'clear'
    for _,id in ipairs{'finerobe','surcoat','furcloak','featherhat','highboots','softgloves'} do T.wear(id) end
    local dyes={'ember_glow','deep_night','old_gold','frost_white'}
    local n=0 for _,s in ipairs{'body','over','cloak','head'} do n=n+1 G.hero.gear[s].dye=dyes[n] end
    G.recalc()
    local k=0
    for _,p in ipairs(require 'places'.people) do if p.town==1 and not p.on and k<20 then
      k=k+1
      local a=k*.62
      local m=G.person(p) m.x,m.y=G.place(t.x+.5+math.cos(a)*(2.4+k%3),t.y+3.5+math.sin(a)*(2.4+k%3)) m.hx,m.hy=m.x,m.y
    end end
    return T.walk()
  end)
end
return A
