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
-- The rare dyes. The finish is the effect on the cloth: rig.lua names it, and the shaders draw it.
local rare={
  {'ember_glow','Ember Glow',0x4a1c1e,'ember'},{'deep_night','Deep Night',0x1a1634,'night'},{'old_gold','Old Gold',0xb8801e,'gold'},
  {'frost_white','Frost White',0xdcecf8,'frost'},{'moon_silver','Moon Silver',0xa8b2ca,'silver'},{'spring_green','Spring Green',0x7cc850,'spring'},
}
function P.data(X)
  -- An item with the field dye has one of these colours. An item with the field guise has the form of another item.
  X.dyes,X.dyeing={}, {}
  for _,q in ipairs(families) do
    local list={}
    for i=3,#q do
      local id=q[1]..(i-2)
      X.dyes[id]={id=id,name=q[i][1],c=q[i][2],family=q[1],shade=i-2}
      list[i-2]=id
    end
    X.dyeing[#X.dyeing+1]={id=q[1],name=q[2],shades=list}
  end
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
