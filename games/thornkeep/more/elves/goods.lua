-- What the elves make and sell: the Linden Leaf, the gear of Alvey, wine, beans and dyes, and the rows of their shops.
-- favour.lua has the prices, and windows.lua shows the shops.
local Z={}

-- The hero pays with leaves. need is the favour level of a row: 1 Stranger, 2 Guest, 3 Friend, 4 Kin. n is the number of items for one price.
Z.shops={
  elf_smith={
    {'leaf_blade',18,need=2},{'moon_glaive',30,need=3},{'leafsteel_plate',28,need=3},{'leafsteel_helm',14,need=3},{'leafsteel_greaves',11,need=3},{'leafsteel_gauntlets',9,need=3},
    services={'mend'},teach={'blades','spears'}},
  elf_bowyer={{'arrow',1,n=25},{'elf_bow',20,need=2},teach={'archery','forestry'}},
  elf_weaver={{'dye_spring_green',4},{'fabric',1,n=4},{'dye_moon_silver',9,need=2},{'leaf_cloak',14,need=2},{'elf_gown',18,need=3},{'leaf_circlet',12,need=3},services={'dye'},teach={'stealth','carpentry'}},
  elf_herbalist={{'heal_potion',2},{'mana_potion',2},{'cure_potion',2},{'bandage',1,n=6},{'night_potion',1},{'swift_potion',3,need=2},services={'heal'},teach={'healing','alchemy'}},
  elf_innkeeper={{'honey_cake',1,n=2},{'red_beans',1,n=3},{'bread',1,n=4},{'strong_wine',3,need=2},services={'rest','rumour'},teach={'cooking'}},
  elf_stable={{'cooked_fish',1,n=3},{'cabbage',1,n=8},services={'beasts'},teach={'taming'}},
  elf_scholar={{'mana_potion',2},services={'names'},teach={'focus','sorcery'}}
}
-- The set of leafsteel.
Z.set={id='leafsteel',name='Leafsteel',[2]={breath=15},[4]={breath=30,leafy=30,nimble=4},glow={176,255,150},show='thorns',
  full='All 4 pieces of Leafsteel. The wood takes you for a tree.',source='The smith of Lindenhall sells it to a friend of the elves.'}

function Z.data(A,X,kit)
  local function has(id) return X.items[id] end
  X.powers.leafy='part'
  X.traits[#X.traits+1]={'leafy','Trees hide you %d%% better','9ae05a'}
  X.traits[#X.traits+1]={'mute','Its blow makes no sound','9ae05a'}
  X.traits[#X.traits+1]={'moonlit','At night its blows are %d%% harder','c8d8ff'}
  kit.add('leaf','Linden Leaf','leaf','key',0,0,{stack=true,text='The money of the elves. They give it for help, and never for gold.'})
  -- Weapons. A bow of the elves draws fast and reaches far. The glaive takes the light of the night.
  kit.weapon('elf_bow','Elf Bow','elf_bow',520,11,17,1.02,11.5,'archery',{style='bow',hands=2,w=3,might=16,ammo=true,ranged=true,flight=24,shape='elven_bow',text='Yew, silk and a long evening. It shoots fast and far.'})
  kit.weapon('leaf_blade','Leaf Blade','leaf_blade',480,11,18,.92,1.85,'blades',{style='sword',w=3,might=16,mute=true,text='It weighs as much as an excuse, and it cuts without a word.'})
  kit.weapon('moon_glaive','Moon Glaive','moon_glaive',900,18,28,1.26,2.45,'spears',{style='double',hands=2,w=6,might=26,moonlit=20,text='Two moons on one shaft. It wakes when the sun goes.'})
  -- Clothes.
  kit.armour('leaf_cloak','Leaf Cloak','leaf_cloak','cloak',260,1.6,1,{form='leafcloak',leafy=40,text='It moves when the leaves move.'})
  kit.armour('elf_gown','Elf Gown','elf_gown','body',420,4,1.5,{form='elfgown',mana=30,breath=10,text='Woven from the mist of one spring.'})
  kit.armour('leaf_circlet','Leaf Circlet','leaf_circlet','head',300,1.6,.4,{form='leafband',mana=12,power=8,text='The leaves on it do not fade.'})
  -- Leafsteel.
  local q=Z.set
  q.pieces={}
  for _,r in ipairs{{'plate','Plate','body',26,8,1700},{'helm','Helm','head',8.2,2,760},{'gauntlets','Gauntlets','hands',1.9,1.2,520,true},{'greaves','Greaves','legs',2.7,2,600,true}} do
    local id='leafsteel_'..r[1]
    q.pieces[#q.pieces+1]=id
    kit.armour(id,'Leafsteel '..r[2],id,r[3],r[6],r[4],r[5],{form='leafsteel',plural=r[7]})
  end
  X.sets[#X.sets+1]=q
  for _,p in ipairs(X.book or {}) do if p.id=='armour' then p.rows[#p.rows+1]={id='leafsteel',name='Leafsteel',icon='i_leafsteel_plate',text=q.source,have=function(h) return h.flags.elves_leafsteel and true or false end} end end
  -- Food, and three things for the creatures of the old tales.
  kit.supply('honey_cake','Honey Cake','honey_cake',14,.3,{food=40,boost={'grace',5},text='Bryony counts them each evening. One is always missing.'})
  if not has 'strong_wine' then
    kit.supply('strong_wine','Strong Wine','strong_wine',34,1,{text='Put it down before a giant that drinks. It cannot walk past.'})
    kit.make('strong_wine',1,'brew','cooking',34,{{'berries',10},{'grain',2}})
  end
  if not has 'red_beans' then
    kit.supply('red_beans','Red Beans','red_beans',9,.2,{text='Throw them. Small daemons fear them, and no scholar can say why.'})
  end
  for _,r in ipairs{{'dye_spring_green','Spring Green',90},{'dye_moon_silver','Moon Silver',240}} do
    if not has(r[1]) then kit.supply(r[1],'Pot of '..r[2],r[1],r[3],.4,{kind='good',text='It colours one piece that you wear. Meriel Threadlight knows how.'}) end
  end
  kit.add('song_page','Song Page','song_page','key',0,.1,{text='The third verse. The ink runs a little, like its owner.'})
  kit.supply('sapling','Linden Sapling','sapling',0,.3,{kind='key',text='Plant it in one of the beds at the edge of the west wood.'})

  -- Gold buys a part of it in the towns.
  local function more(role,...) local s=X.shops[role] if s then for _,id in ipairs{...} do s.sell[#s.sell+1]=id end end end
  if not has('strong_wine').sold then more('inn','strong_wine') X.items.strong_wine.sold=true end
  if not X.items.red_beans.sold then more('goods','red_beans') X.items.red_beans.sold=true end
  -- She also wakes a shade.
  X.roles.elf_herbalist='heal'

  -- The giants that cannot pass a cup, and the small daemons that fear a bean. A later pack writes the same fields into its rows.
  local C=X.creatures
  for _,id in ipairs{'ogre','ettin','troll'} do if C[id] then C[id].drinks=true end end
  for _,id in ipairs{'imp','gloamling'} do if C[id] then C[id].beans=true end end
end

function Z.game(A,G,kit)
  local X,World,D=require 'data',require 'world',require 'defs'
  -- The Moon Glaive wakes at night, and only below the open sky.
  local damage=G.damage
  function G.damage(it)
    local a,b=damage(it)
    local n=X.items[it.id].moonlit
    if n and G.night() then local h=G.hero if h and h.y<D.LAND and World.build[World.at(h.x,h.y)]==0 then local k=1+n/100 return a*k,b*k end end
    return a,b
  end
  G.on('gear',function(slot,it) if it and Z.set.pieces and X.setOf[it.id]==Z.set then G.hero.flags.elves_leafsteel=true end end)
  -- A dye without the weavers of the other towns: one pot colours one piece that the hero wears.
  function A.potOf(d) return X.potOf and X.potOf[d] or 'dye_'..d end
  function A.dyes()
    local l={}
    for id,q in pairs(X.dyes or {}) do local pot=A.potOf(id) if X.items[pot] and G.count(pot)>0 then l[#l+1]={id=id,name=q.name,pot=pot} end end
    table.sort(l,function(a,b) return a.name<b.name end)
    return l
  end
  local H
  function A.takesDye(it)
    H=H or require 'hero'
    local d=X.items[it.id]
    if d.burns or not d.slot or d.kind=='jewel' or d.slot=='steed' or d.slot=='barding' then return false end
    return d.slot=='weapon' and d.style or d.slot=='shield' or H.form(it) or H.cloth and H.cloth(it) and true or false
  end
  function A.dyeItem(it,q)
    if it.dye==q.id then return A.deny('It has this colour already.') end
    if G.count(q.pot)<1 or not A.favour.spend(A.favour.price(1)) then return false end
    G.take(q.pot,1)
    it.dye=q.id
    G.recalc() G.hero.dirty=true
    G.sound('equip') G.say('Your '..X.items[it.id].name..' is '..q.name..' now.','ffda48')
    return true
  end
end
return Z
