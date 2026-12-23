-- The pirates of Pearl Cay and the people of the sea around them. A look with a number at its end is another person of the same work.
return function(add,C)
  local light,fair,warm,brown,dark=0xf0c8a4,0xe0a87c,0xc98a5e,0x8f5a3c,0x5f3a28
  local function pirate(name,o,w,h) if C[name] then C[name].others=nil end add(name,'pirate',o,w or 48,h or 50) return o end
  local function other(name,as,o)
    local c=C[name]
    add(as,'pirate',o,c.w,c.h)
    c.others=c.others or {}
    c.others[#c.others+1]=as
  end
  pirate('pirate_deckhand',{man=true,skin=warm,hair=0x2a1c18,style='short',whiskers='stubble',armor='seashirt',armorc=0xf4eedc,armorf=0xc8343c,shins='slops',shinsc=0x3f5a86,shinsf=0xe8dfc8,over='waistsash',overc=0xe0a83a,overf=0xb8323a,helm='bandana',helmc=0xc8343c,ring=true,weapon='sword',shape='cutlass',load='keg'})
  other('pirate_deckhand','pirate_deckhand_2',{woman=true,breast=true,skin=dark,hair=0x1c1418,style='braids',lips=0x8a3a34,armor='openvest',armorc=0x3f7a5a,armorf=0xe0b04a,shirt=0xf0e4c4,sleeve=dark,shins='slops',shinsc=0xe8dcc0,shinsf=0xa8323a,over='waistsash',overc=0xa8323a,overf=0xe8b93a,helm='headwrap',helmc=0xe8b93a,ring=true,ink=0x9ad4d8,weapon='axe',shape='boarding_axe',load='keg'})
  other('pirate_deckhand','pirate_deckhand_3',{man=true,skin=light,hair=0xc8622a,style='long',whiskers='braided',beard=0xc8622a,armor='openvest',armorc=0x5a3a5e,armorf=0xd8a040,shins='trousers',shinsc=0x7a5a3a,over='waistsash',overc=0x2f7a8a,overf=0xf0e4c4,helm='bandana',helmc=0x2f5a96,patch=true,peg=true,ink=0x2f5a86,weapon='sword',shape='cutlass',load='sack'})
  other('pirate_deckhand','pirate_deckhand_4',{woman=true,breast=true,skin=fair,hair=0xe0b060,style='rope',lips=0xb0483f,armor='seashirt',armorc=0xe8f0f4,armorf=0x2f7a8a,shins='trousers',shinsc=0x5a3428,feet='seaboots',over='waistsash',overc=0xd8643a,overf=0xf0e4c4,helm='tricorn',helmc=0x6a4a34,helmf=0xe8dcc0,ring=true,weapon='sword',shape='cutlass',load='keg'})
  -- The other name of the brief for the second deckhand.
  add('pirate_deckhand2','pirate',C.pirate_deckhand_2.o,48,50)
  pirate('pirate_gunner',{man=true,skin=brown,hair=0x1c1418,style='tied',whiskers='full',beard=0x1c1418,armor='openvest',armorc=0x7a2a34,armorf=0xe0a83c,shirt=0xe8dcc0,sleeve=0xe8dcc0,shins='trousers',shinsc=0x3a3440,feet='seaboots',feetc=0x3a2a28,over='waistsash',overc=0x2f8a8a,overf=0xe0a83c,helm='tricorn',helmc=0x3a2c3a,helmf=0xe0a83c,weapon='cross',shape='hand_cannon',metal=0x8a94a8,fit=0xe0a03c,wide=1.05,load='keg'})
  other('pirate_gunner','pirate_gunner_2',{woman=true,breast=true,skin=warm,hair=0x5a2a1c,style='rope',lips=0x9a3a34,armor='openvest',armorc=0x34607a,armorf=0xf0ead8,shirt=0xf0ead8,sleeve=0xf0ead8,shins='slops',shinsc=0x8a4a34,shinsf=0xe8b93a,over='waistsash',overc=0xc8343c,overf=0xe8b93a,helm='bandana',helmc=0x2a2a36,helmf=0xf0ead8,patch=true,weapon='cross',shape='hand_cannon',metal=0x8a94a8,fit=0xe0a03c,load='keg'})
  -- The bosun is wide and loud. His leg is of oak.
  pirate('pirate_bosun',{man=true,skin=fair,hair=0x3a2218,style='bald',whiskers='braided',beard=0x5a2a18,belly=true,armor='openvest',armorc=0x8a3a2a,armorf=0xe0b04a,shins='slops',shinsc=0x4a4458,shinsf=0xc8b890,over='waistsash',overc=0x2a2a36,overf=0xd8343c,ring=true,peg=true,ink=0x2f4a7a,wide=1.28,arm=1.3,k=1.12,weapon='mace',shape='chain_hook',metal=0xc4ccd8,load='keg'},54,56)
  pirate('pirate_cook',{man=true,skin=light,hair=0x8a3a1e,style='bald',whiskers='moustache',beard=0x8a3a1e,nose=0xe0907a,belly=true,armor='seashirt',armorc=0xf4eedc,armorf=0x3a8a8a,apron=0xf0e4c4,shins='trousers',shinsc=0x5a4632,helm='bandana',helmc=0xf4f0e4,helmf=0xc8343c,hook=true,peg=true,ladle=true,wide=1.2,glass=false,load='keg'})
  local boy=pirate('pirate_boy',{skin=warm,hair=0x2a1c18,style='short',armor='seashirt',armorc=0xf4eedc,armorf=0x2f7a8a,shins='slops',shinsc=0xb8523a,shinsf=0xf0e4c4,helm='tricorn',helmc=0x3a3448,helmf=0xf0c040,age=2,head=1.2,k=.76},40,40)
  other('pirate_boy','pirate_boy_2',{woman=true,skin=dark,hair=0x1c1418,style='braids',armor='openvest',armorc=0xe0a83a,armorf=0xf4eedc,shirt=0xf4eedc,sleeve=dark,shins='slops',shinsc=0x3f7a5a,shinsf=0xf0e4c4,helm='bandana',helmc=0xc8343c,ring=true,age=1,head=1.3,k=.68})
  other('pirate_boy','pirate_boy_3',{skin=light,hair=0xd8893a,style='curls',armor='seashirt',armorc=0xe8f0f4,armorf=0xc8343c,shins='trousers',shinsc=0x5a4a3a,over='waistsash',overc=0x2f5a96,overf=0xf0e4c4,patch=true,age=3,head=1.08,k=.87})
  pirate('pirate_captain',{man=true,skin=brown,hair=0x201820,style='locks',whiskers='braided',beard=0x201820,armor='captaincoat',armorc=0x2f3f6a,armorf=0xe8c050,shirt=0xf0ead8,legs=0x3a3040,feet='seaboots',feetc=0x2a2024,helm='captainhat',helmc=0x2a2636,helmf=0xe8c050,plume=0xd8343c,hook=0x3a2a28,weapon='sword',shape='cutlass',metal=0xe8f0f8,bird=0xd8443a,wing=0x3a7ad0,k=1.06},58,60)
  -- Red Orla Marr. Red hair in a thick braid, a dark red coat with gold, a black feather and a grin.
  local orla=pirate('orla_marr',{woman=true,breast=true,skin=light,hair=0xd8501e,style='rope',long=15,ribbon=0xf0c040,lips=0xb03838,grin=true,armor='captaincoat',armorc=0x9a1c2c,armorf=0xf0c040,shirt=0xf6f0e2,legs=0x2f2833,feet='seaboots',feetc=0x3a2620,feetf=0x9a6a40,helm='captainhat',helmc=0x2a2030,helmf=0xf0c040,plume=0x17131f,ring=true,pistol=true,weapon='sword',shape='gullbite',metal=0xe4f4ff,k=1.1},60,62)
  local guest={}
  for k,v in pairs(orla) do guest[k]=v end
  guest.weapon,guest.shape,guest.pistol=nil,nil,nil
  pirate('orla_guest',guest,60,62)
  -- People of the sea around them.
  pirate('pirate_lookout',{skin=warm,hair=0x3a2418,style='short',armor='seashirt',armorc=0xe0d4b0,armorf=0x6a8a3a,shins='slops',shinsc=0x7a5a3a,shinsf=0xe0d4b0,helm='bandana',helmc=0x6a8a3a,ring=true,weapon='knife',load='sack',k=.96})
  pirate('navigator',{woman=true,breast=true,skin=brown,hair=0x181218,style='rope',lips=0x8a3a34,armor='openvest',armorc=0x2f5a8a,armorf=0xf0c850,shirt=0xf4f0e4,sleeve=0xf4f0e4,shins='trousers',shinsc=0x5a4a3a,feet='seaboots',over='waistsash',overc=0xe0a83c,overf=0xf4f0e4,ring=true})
  pirate('ship_gunner',{man=true,skin=fair,hair=0xb8b0a8,style='short',whiskers='full',beard=0xb8b0a8,armor='openvest',armorc=0x4a5a44,armorf=0xc8b890,shirt=0x9aa87a,sleeve=fair,shins='trousers',shinsc=0x4a4238,feet='seaboots',over='waistsash',overc=0x8a2a34,overf=0xe0b04a,ink=0x2f5a86,wide=1.12,load='keg'})
  pirate('ship_cook',{man=true,skin=dark,hair=0x1c1418,style='bald',whiskers='moustache',beard=0x1c1418,belly=true,armor='seashirt',armorc=0xf4eedc,armorf=0x3a7a8a,apron=0xf0e4c4,shins='trousers',shinsc=0x5a4632,helm='bandana',helmc=0xf4f0e4,helmf=0x3a7a8a,ladle=true,wide=1.16,peg=true,glass=false})
  pirate('old_salt',{man=true,skin=warm,hair=0xe8e8f0,style='locks',whiskers='full',beard=0xe8e8f0,armor='seashirt',armorc=0x5a7a9a,armorf=0xf0ead8,shins='trousers',shinsc=0x4a4238,helm='bandana',helmc=0x8a3a34,over='waistsash',overc=0x6a5a4a,overf=0xc8b890,peg=true,patch=true,bird=0x3aa84a,wing=0xf0c33a,tail=0xd8443a})
  add('parrot','parrot',{bird=0xd8343c,wing=0x2f7ad0,tail=0xf0c33a},26,26)
  add('parrot_fly','parrot',{bird=0xd8343c,wing=0x2f7ad0,tail=0xf0c33a,fly=true},30,34)
end
