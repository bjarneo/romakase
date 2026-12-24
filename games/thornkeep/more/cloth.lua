-- Cloth and Dye: the dyes, and the forms of clothes that the people of the towns wear.
-- clothes.lua holds the shapes, and wardrobe.lua chooses the clothes of each person.
local P={}
-- The families of the dyes, with a name for each of the 5 shades from dark to light.
local families={
  {'madder','Madder',{'Wine Red',0x5c1a26},{'Madder',0x9c2430},{'Rosehip',0xd6433a},{'Coral',0xee8264},{'Blush',0xf4b8ae}},
  {'walnut','Walnut',{'Peat',0x3a2418},{'Walnut',0x6a4226},{'Chestnut',0x985a30},{'Fawn',0xc08c5c},{'Oat',0xe2c8a0}},
  {'saffron','Saffron',{'Ochre',0x8a5c10},{'Amber',0xc8820e},{'Saffron',0xf0a818},{'Straw',0xf4cc58},{'Butter',0xfaeaa0}},
  {'moss','Moss',{'Pine',0x1c3a24},{'Moss',0x3e6a2c},{'Fern',0x68983a},{'Lichen',0x9cbc5c},{'Willow',0xcfe09c}},
  {'lagoon','Lagoon',{'Deep Water',0x0e4048},{'Lagoon',0x14727a},{'Teal',0x22a498},{'Shallows',0x6cd0c0},{'Sea Foam',0xb6ecdc}},
  {'woad','Woad',{'Midnight',0x1c2654},{'Woad',0x2c4c96},{'Cornflower',0x4a7cd6},{'Sky',0x86b4ee},{'Rain',0xc0d8f4}},
  {'heather','Heather',{'Plum',0x3e1c4e},{'Heather',0x6e3888},{'Violet',0xa058c4},{'Lilac',0xc694de},{'Thistle',0xe4c8ee}},
  {'ash','Ash',{'Soot',0x26222c},{'Slate',0x4c4a58},{'Ash',0x7c7a86},{'Dove',0xb0aeb6},{'Linen',0xe8e4dc}},
}
-- The bright dyes. They are loud, and each one stands apart from all others by day and in a cave. The families go around the circle of
-- the colours.
local bright={
  {'scarlet','Scarlet',{'Oxblood',0x80000b},{'Scarlet',0xc70011},{'Poppy',0xfa1427},{'Salmon',0xfa5f6c},{'Rose Milk',0xfaa5ac}},
  {'flame','Flame',{'Rust Fire',0x802a00},{'Flame',0xc74200},{'Tangerine',0xfa6114},{'Apricot',0xfa935f},{'Peach',0xfabb9b}},
  {'sun','Sun',{'Old Brass',0x806f00},{'Mustard',0xc7ac00},{'Sunflower',0xfadb14},{'Lemon',0xfae55f},{'Primrose',0xfaf3c3}},
  {'lime','Lime',{'Cactus',0x4d8000},{'Grasshopper',0x77c700},{'Lime',0x9efa14},{'Young Leaf',0xbcfa5f},{'Pear',0xd8faa5}},
  {'emerald','Emerald',{'Malachite',0x00802b},{'Emerald',0x00c742},{'Clover',0x14fa61},{'Mint',0x5ffa93},{'Mint Milk',0xa5fac1}},
  {'aqua','Aqua',{'Deep Reef',0x008a8a},{'Turquoise',0x00c7c7},{'Aqua',0x14fafa},{'Glacier',0x7dfafa},{'Breath of Ice',0xb3ffff}},
  {'azure','Azure',{'Harbour',0x004680},{'Cobalt',0x0062b3},{'Azure',0x1492fa},{'Summer Sky',0x55b0fa},{'Morning Air',0x9bcffa}},
  {'royal','Royal',{'Ink Blue',0x001180},{'Royal Blue',0x001bc7},{'Ultramarine',0x1433fa},{'Iris',0x5f74fa},{'Periwinkle',0xa5b0fa}},
  {'violet','Orchid',{'Grape',0x4a0080},{'Amethyst',0x7400c7},{'Wild Violet',0x9a14fa},{'Orchid',0xb95ffa},{'Lavender',0xd29bfa}},
  {'magenta','Magenta',{'Mulberry',0x800066},{'Magenta',0xc7009f},{'Fuchsia',0xfa14cc},{'Candy',0xfa5fdb},{'Petal',0xfaa5e9}},
  {'rose','Rose',{'Beetroot',0x800033},{'Raspberry',0xc70050},{'Hot Rose',0xfa1470},{'Flamingo',0xfa5f9d},{'Cherry Blossom',0xfaa5c7}},
}
-- The rare dyes. The finish is the effect on the cloth: rig.lua names it, and the shaders draw it.
local rare={
  {'ember_glow','Ember Glow',0x4a1c1e,'ember'},{'deep_night','Deep Night',0x1a1634,'night'},{'old_gold','Old Gold',0xb8801e,'gold'},
  {'frost_white','Frost White',0xdcecf8,'frost'},{'moon_silver','Moon Silver',0xa8b2ca,'silver'},{'spring_green','Spring Green',0x7cc850,'spring'},
}
function P.data(X)
  -- An item with the field dye has one of these colours. An item with the field guise has the form of another item.
  X.dyes,X.dyeing={}, {}
  for _,l in ipairs{families,bright} do for _,q in ipairs(l) do
    local list={}
    for i=3,#q do
      local id=q[1]..(i-2)
      X.dyes[id]={id=id,name=q[i][1],c=q[i][2],family=q[1],shade=i-2,bright=l==bright or nil}
      list[i-2]=id
    end
    X.dyeing[#X.dyeing+1]={id=q[1],name=q[2],shades=list,bright=l==bright or nil}
  end end
  local list={}
  for i,q in ipairs(rare) do
    X.dyes[q[1]]={id=q[1],name=q[2],c=q[3],finish=q[4],rare=true,shade=i}
    list[i]=q[1]
  end
  X.dyeing[#X.dyeing+1]={id='rare',name='Rare Dyes',rare=true,shades=list}
end
-- The heaviest case for loose cloth: a crowd in random clothes runs and fights in the wind of a storm.
function P.trial(T)
  T.scene('cloth','24 people in loose clothes around a rider in a storm',function()
    local h=T.go(238,212) T.alone() T.hour(12) T.weather 'storm'
    T.wear 'robe' T.wear 'cloak' h.mount=1
    T.creatures('bandit',24)
    local G,M,W=require 'game',require 'models',require 'wardrobe'
    for i,o in ipairs(W.chance(24,'trial')) do G.mobs[i].look=M.measure(M.look('human',o)) end
    return T.fight()
  end)
end
return P
