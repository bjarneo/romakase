-- The look of every baked figure. Each row holds the model, its options and the cell size.
local C={}
local function add(name,model,o,w,h) C[#C+1]={name=name,model=model,o=o,w=w or 44,h=h or 48} C[name]=C[#C] end
-- Add one more look for a row. It changes some options, and the creatures take the looks in turn.
local function other(name,as,o)
  local c=C[name]
  for k,v in pairs(c.o) do if o[k]==nil then o[k]=v end end
  add(as,c.model,o,c.w,c.h)
  c.others=c.others or {}
  c.others[#c.others+1]=as
end
-- People. wardrobe.lua gives the people of the towns clothes of their own, and these rows are for all others.
local skins={0xe6b088,0xc98a5e,0x8f5a3c,0xf0c8a4}
add('farmer','human',{skin=skins[2],shirt=0xb98a4a,legs=0x5b4a3a,hair=0x5a3a22,armor='tunic',armorc=0xb98a4a,shins='trousers',shinsc=0x5b4a3a,helm='strawhat'})
add('weaver','human',{skin=skins[1],woman=true,hair=0xa8562c,style='braids',armor='longdress',armorc=0x5b7fa8,over='sash',overc=0xe8b050,wide=.94})
add('merchant','human',{skin=skins[4],hair=0x3a2a22,beard=0x3a2a22,armor='doublet',armorc=0x803f2c,shins='trousers',shinsc=0x4a3a34,over='waistsash',overc=0xdab478,helm='cap',helmc=0x5d3926,wide=1.12})
add('smith','human',{skin=skins[3],shirt=0x6a5a52,sleeve=skins[3],legs=0x3f3a44,hair=0x201820,style='tied',beard=0x201820,over='apron',overc=0x7a4a2c,overf=0x3a2418,hands='softgloves',handsc=0x5a3a28,wide=1.15,weapon='mace',shape='forge_hammer',metal=0x9aa4b4})
add('healer','human',{skin=skins[1],woman=true,hair=0xc9a45a,style='long',armor='longdress',armorc=0xe4dcca,armorf=0x4d9a6a,over='sash',overc=0x4d9a6a,overf=0xf0e6cc,wide=.94})
add('mage','human',{skin=skins[4],hair=0xd8d8e4,style='long',beard=0xe4e4ee,armor='magecoat',armorc=0x3c3c82,helm='widehat',helmc=0x4a4a9a,weapon='staff',shape='runestaff',metal=0x74e2ff,cast=true})
add('banker','human',{skin=skins[2],hair=0x8a8a92,whiskers='moustache',beard=0x8a8a92,armor='finerobe',armorc=0x28403f,armorf=0xe0b040})
add('keeper','human',{skin=skins[3],woman=true,hair=0x2a1a1a,style='tied',shirt=0xe8dfc8,fore=skins[3],shins='skirt',shinsc=0x934335,shinsf=0xe0c080,over='apron',overc=0xe4d8c0,overf=0x934335,wide=.96})
add('ranger','human',{skin=skins[2],legs=0x5a4a34,armor='tunic',armorc=0x4a6a3a,shins='trousers',shinsc=0x5a4a34,feet='highboots',mantle='hoodcloak',mantlec=0x3d5a32,mantlef=0x2c4226,weapon='bow',metal=0x9a6a3a,quiver=true})
add('sailor','human',{skin=skins[1],hair=0x6a3a1e,beard=0x6a3a1e,armor='striped',armorc=0xe4e0d4,armorf=0x34507a,shins='trousers',shinsc=0x34507a,over='waistsash',overc=0xb03a3a,helm='bandana',helmc=0xb03a3a})
add('noble','human',{skin=skins[4],woman=true,hair=0xd9a34a,style='long',armor='finerobe',armorc=0x7d2440,armorf=0xf0c850,mantle='furcloak',mantlec=0x4a2050,helm='circlet',wide=.94})
-- Isolde Thorne, about 50 years old: long grey hair, a circlet, and white plate over a green gown.
add('warden','human',{skin=0xa86c48,woman=true,shirt=0x2f6b49,sleeve=0x2f6b49,robe=0x2f6b49,chest=0xeef0e6,pauldron=0xeef0e6,bracer=0xe2e6da,glove=0x4a3a2c,trim=0xeef0e6,cloak=0x24583c,hair=0xa2a6b2,strand=0xc9cdd6,long='waist',helm='circlet',helmc=0xf0c850,wide=.94,weapon='staff',shape='runestaff',metal=0x7af0a0})
add('guard','human',{skin=skins[1],shirt=0x7a8498,sleeve=0x7a8498,legs=0x3f4658,boots=0x3a3440,glove=0x5a4638,feet='highboots',feetc=0x4a4048,over='tabard',overc=0x2f7a6a,overf=0xf0c850,sign='sun',helm='helm',helmc=0xa9b6cc,weapon='spear',shape='halberd',metal=0xdfe8fa,shield=0x2f7a6a,board='round_shield'})
add('knight','human',{skin=skins[2],shirt=0x8a94a8,legs=0x5a6478,greave=0x9aa6bc,cloak=0xa83a4a,helm='great',helmc=0xb4c0d6,pauldron=0xb4c0d6,weapon='sword',shape='longsword',metal=0xdfe8fa,shield=0xa83a4a,board='kite',rim=0xdfe8fa,chest=0xb4c0d6})
add('huntress','human',{skin=skins[3],woman=true,legs=0x4a3a2e,hair=0x1e1620,style='braids',armor='tunic',armorc=0x7a4a2e,shins='trousers',shinsc=0x4a3a2e,feet='highboots',mantle='shortcape',mantlec=0x6a5a34,weapon='bow',shape='longbow',metal=0xb07a44,quiver=true,wide=.94})
add('adept','human',{skin=skins[1],woman=true,hair=0xc04a2a,style='topknot',armor='magecoat',armorc=0x5f3070,armorf=0xffa040,mantle='shortcape',mantlec=0x43224f,mantlef=0xc8783a,weapon='staff',shape='shard_staff',metal=0xff9a3a,cast=true,wide=.94})
add('bandit','human',{skin=skins[2],shirt=0x5a4a44,legs=0x3a3236,helm='hood',helmc=0x6a2f2f,weapon='knife',belt=0x2a1a1a,cloak=0x4a2424,tatter=true})
other('bandit','bandit_cutlass',{helmc=0x4a5a44,cloak=0x33402f,weapon='sword',shape='scimitar',fit=0x9a6a3a})
add('brigand','human',{skin=skins[1],shirt=0x6a5240,legs=0x3f3630,helm='hood',helmc=0x4a4a3a,weapon='cross',quiver=true,belt=0x2a1a1a})
-- Raiders.
local moss,moss2=0x97a443,0x768e3c
add('orc','human',{skin=moss,shirt=0x654127,legs=0x4a3426,sleeve=moss,head=1.24,wide=1.29,lean=2,arm=1.49,tusk=true,ear=2.6,eye=0xffe04a,weapon='axe',shape='cleaver',metal=0x9aa2b0,belt=0x3a2418,pauldron=0x7a5238,bracer=0x7c5030,k=1.1},56,54)
other('orc','orc_axe',{shirt=0x5a4a3a,pauldron=0x6a5a62,bracer=0x5a4a4a,shape='crude_axe',metal=0xa8a4b0})
add('orc_archer','human',{skin=moss2,shirt=0x54603a,legs=0x3e3a28,sleeve=moss2,head=1.1,lean=1,tusk=true,ear=2.6,eye=0xffe04a,weapon='bow',shape='horn_bow',metal=0x7a4a2a,fit=0x6a5a62,quiver=true,helm='cap',helmc=0x6a4a30})
add('orc_shaman','human',{skin=0x8fb45a,shirt=0x7a3a3a,robe=0x6a3030,head=1.12,lean=1.6,tusk=true,ear=2.8,eye=0xff8a3a,weapon='staff',shape='skull_staff',metal=0x9aff5a,cast=true,cloak=0xa88a5a})
add('ogre','human',{skin=0xd0905a,shirt=0xc4844e,legs=0x6a4a34,sleeve=0xd0905a,belly=0xd89a64,head=1.02,wide=1.45,arm=1.7,k=1.28,lean=1.4,tusk=true,weapon='mace',shape='spiked_club',metal=0xa8a4b0,belt=0x4a2e20},60,64)
add('ettin','human',{skin=0xc0785a,shirt=0x7a5a48,legs=0x54402f,sleeve=0xc0785a,head=.95,wide=1.5,arm=1.6,k=1.34,twin=true,tusk=true,weapon='hammer',shape='boulder_maul',metal=0x7a7280,belt=0x3a2418},64,68)
add('troll','human',{skin=0x4a9a8a,shirt=0x3f8878,legs=0x5a4a3a,sleeve=0x4a9a8a,head=1.05,arm=1.45,wide=1.1,k=1.22,lean=2.6,ear=3.4,snout=0x5aae9c,tusk=true,eye=0xffb03a,hair=0x9a4a2a,weapon='mace',shape='bone_club',metal=0xe8dcc0},60,64)
-- The dead.
add('skeleton','human',{skin=0xf1e6c8,shirt=0xe4d8b8,legs=0xe4d8b8,boots=0xd4c6a4,bones=true,thin=true,weapon='sword',shape='worn_sword',metal=0xa89a8a})
other('skeleton','skeleton_shield',{shield=0x6a4a34,board='buckler',rim=0x9a8a7a,crest=0x7a6a4a})
add('skeleton_archer','human',{skin=0xf1e6c8,shirt=0xe4d8b8,legs=0xe4d8b8,boots=0xd4c6a4,bones=true,thin=true,weapon='bow',metal=0x6a5a4a,fit=0x4a3a34,quiver=true,eye=0x7ae8ff})
add('drowned','human',{skin=0x8aa88a,shirt=0x5a6a5a,legs=0x3e4a44,sleeve=0x7a9a80,lean=2.2,reach=4,eye=0xe8ffe0,sockets=true,hair=0x4a5a40,long=true})
add('wraith','ghost',{c=0x8aa8c8,hood=0x6a84a8,eye=0x8ff7ff})
add('lich','human',{skin=0xe8dcc0,shirt=0x4a2a6a,robe=0x3c2058,bones=false,sockets=true,eye=0x5affa0,thin=true,helm='crown',helmc=0xd0a030,weapon='staff',shape='skull_staff',metal=0x5affa0,cast=true,cloak=0x2a1440,tatter=true,k=1.08},52,56)
-- Beasts of the wild.
add('hen','bird',{c=0xe8ddc8,wing=0xd4c4a4,tip=0xa88a64,fan=0xc8b088,comb=0xe04a3a,neck=3.6,tent=true,tail=4.6,arm=4,hand=5.4,k=.85},28,28)
add('rabbit','beast',{kind='hare',c=0xb89a78,belly=0xe8dcc8,len=3.2,girth=2.2,leg=2.4,lr=.9,head=1.9,snout=1.2,neck=1.6,neckz=1.4,hind=1.15,inner=0xd89a90},28,28)
add('sheep','beast',{kind='sheep',c=0xe8e2d2,wool=0xf4efe2,len=7,girth=4,leg=5.4,lr=1.1,legs=0x4a4048,head=2.5,face=0x4a4048,snout=1.6,neck=2,neckz=1.4,earc=0x5a4e56,tailc=0xe8e2d2},40,36)
add('ram','beast',{kind='sheep',c=0xd2c6b0,wool=0xdcd2be,len=7.6,girth=4.2,leg=5.6,lr=1.2,legs=0x6a5848,head=2.8,face=0x6a5848,neck=2.4,neckz=1.8,horn='ram',hornc=0xd2bd92,earc=0x7a6856,tailc=0xd2c6b0},44,40)
add('ox','beast',{kind='ox',c=0x7a4e34,back=0x5c3828,belly=0x9a6a4a,len=9.5,girth=5.2,leg=7,lr=1.7,sock=0xd8c8b0,head=3.4,snout=1.5,muzzle=0xd8b8a0,neck=2.8,neckz=1,horn='bull',hump=1.1,crest=0x3a2420},52,46)
add('deer','beast',{kind='deer',c=0xb4804a,belly=0xe0c49a,len=7.4,girth=3.1,leg=9,lr=.95,head=2.3,snout=1.9,neck=3,neckz=6,nr=1.6,muzzle=0xd2a878,bib=0xc89a66,patch=0xf0e0c0,back=0x946438},48,48)
add('stag','beast',{kind='deer',c=0xa06a3a,belly=0xd8b888,len=8,girth=3.4,leg=9.6,lr=1.05,head=2.5,snout=1.9,neck=3.2,neckz=6.4,nr=1.9,horn='antler',hornc=0xeadfc6,muzzle=0xc09468,patch=0xe6cfa4,back=0x7c4e2c,mane=0x7a4c2c,ruff=0x623c24,ruff2=0x4c2e1c,ruffk=1.15},54,58)
local horse={kind='horse',c=0x955834,belly=0x76452c,len=10.8,girth=4.2,leg=13.4,lr=1.16,sock=0xe0d0b8,head=2.9,snout=2.1,neck=4.4,neckz=7.4,nr=2.3,crest=0x33221c,crest2=0x4a3226,bridge=0xe0d0b8,k=1.29}
local saddled={saddle=0x60321f,pack=0x5e3826,flap=0x8a5a38,reins=0x2c1a18}
for k,v in pairs(horse) do saddled[k]=v end
local dire={kind='wolf',c=0x6d7690,belly=0xb8bed0,len=10,girth=4,leg=8.4,lr=1.35,head=3.5,snout=2,neck=4,neckz=3.4,crest=0x2e3044,back=0x343850,bridge=0x484e66,muzzle=0xb0b6c8,cheek=0xa4abc0,sock=0x9aa2b8,ruff=0x868fa8,ruff2=0x343850,ruffk=1.2,bib=0xb8bed0,fur=1,ridge=2.6,eye=0xffc93c,front=1.14,hind=.9,k=1.08}
local boar={kind='boar',c=0x5e4238,belly=0x7a5a4c,len=9.4,girth=5,leg=6,lr=1.5,legs=0x44302c,head=3.7,snout=1.8,muzzle=0x86645a,disc=0xc09080,neck=2.6,neckz=-.4,hump=1.6,crest=0x2a1e28,ridge=3.4,fur=.6,tusk=1.35,eye=0xff8a3a,k=1.08}
local mare={kind='horse',c=0x2c2238,belly=0x241c30,len=10.4,girth=4,leg=10.4,lr=1.3,sock=0x1c1626,head=3,snout=2.1,neck=4.4,neckz=7.6,nr=2.2,crest=0xff5a2a,mane2=0xff7a2a,nose=0x1c1626,eye=0xff5a2a,flame=true,idle={{'scratch',1.6},{'look',2.6},{'shake',1.1},{'sniff',2.6}}}
C.mounts={horse=saddled,wolf=dire,boar=boar,nightmare=mare}
add('saddled','beast',saddled,56,56)
add('horse','beast',horse,56,56) add('dire_wolf','beast',dire,56,48) add('war_boar','beast',boar,52,46) add('nightmare','beast',mare,58,60)
add('wolf','beast',{kind='wolf',c=0x868796,belly=0xd6cebe,len=9,girth=3.65,leg=7.7,lr=1.15,head=3.15,snout=2,neck=3.9,neckz=2.8,crest=0x443e4a,back=0x544d5a,bridge=0x6e6a76,muzzle=0xd0c6b6,cheek=0xd2c9ba,sock=0xc2b8aa,ruff=0x9c9ba6,ruff2=0x544d5a,bib=0xd6cebe,fur=.8,eye=0xffc93c},52,42)
add('frost_wolf','beast',{kind='wolf',c=0xd4e0f0,belly=0xf4f8ff,len=8.6,girth=3.4,leg=7,lr=1.15,head=3,snout=2,neck=3.4,neckz=2.6,crest=0x86a8d0,back=0x9cb8da,bridge=0xa8c0de,muzzle=0xf0f5fc,cheek=0xf0f5fc,ruff=0xeaf1fb,ruff2=0x9cb8da,bib=0xf4f8ff,fur=.85,ridge=1.7,ridge2=0xb8e6ff,inner=0x7a92b8,eye=0x2ab0ff},50,42)
add('boar','beast',{kind='boar',c=0x7a5644,belly=0x9a7460,len=7.6,girth=4.2,leg=4.6,lr=1.2,legs=0x553a30,head=3.2,snout=1.8,muzzle=0x9c7564,disc=0xcc9c88,neck=2.2,neckz=-.4,hump=1.2,crest=0x3a2a2c,ridge=2.4,fur=.55,tusk=true},44,36)
add('bear','beast',{kind='bear',c=0x6e4a30,belly=0x5c3d28,len=9.4,girth=5.5,leg=6.4,lr=2.15,legs=0x5e3f2a,sock=0x553826,head=4,snout=1.6,muzzle=0xb48a62,cheek=0x7a5438,humpc=0x7e5838,neck=3.2,neckz=1.2,hump=2.6,rump=-.5,front=1.04,hind=.95,inner=0x4a2f24,k=1.08},56,50)
add('white_bear','beast',{kind='bear',c=0xe4e6ea,belly=0xf4f4f2,len=10,girth=5.7,leg=7,lr=2.2,head=3.7,snout=1.85,muzzle=0xf2f0ea,neck=5,neckz=1.7,nr=3.1,hump=.5,ear=.86,inner=0x8a8694,claws=0x4a4450,k=1.16},60,54)
add('rat','beast',{kind='rat',c=0x7a6a66,belly=0xa89488,len=6,girth=3,leg=2.8,lr=.8,sock=0xc88a84,head=2.4,snout=2,neck=2.4,neckz=.4,nose=0xe88a8a,inner=0xd09a92,ear=1.15,tailc=0xc88a84},44,32)
add('panther','beast',{kind='cat',c=0x3a3450,belly=0x4e4668,len=8.6,girth=3,leg=6.4,lr=1.15,head=2.7,snout=1.4,neck=3,neckz=2,back=0x2c2740,cheek=0x463f5e,inner=0x6a5a7c,eye=0x8aff6a},50,40)
add('snake','serpent',{c=0x7a9a3a,band=0x3e5426,belly=0xc8cc8a,sign='diamonds',k=.8},44,36)
add('sand_snake','serpent',{c=0xd8a85a,band=0x9a5a34,belly=0xf0dcae,hood=0x5a2c1c,k=.95},50,42)
add('sea_serpent','serpent',{c=0x3a8a9a,band=0x2a6a84,belly=0xb8dcc0,fin=0x74d8c8,horn=0xe0d8b0,swim=true,rise=5,k=1.5},84,78)
add('bat','bat',{c=0x4a3858,wing=0x8a5a78,belly=0x7a6088},44,40)
add('hawk','bird',{c=0x8a5a34,wing=0xa87444,tip=0x4a3028,belly=0xe8d4ac,bars=0x9a6a40,crown=0x6a4228,fan=0xc08a54,beak=0x3a3440,cere=0xf0b83a,leg=0xf0b83a,eye=0xffd34a,hook=true,fly=14},44,40)
-- Monsters.
add('slime','slime',{c=0x58c04a,rim=0x3f9a3e,prey=true},32,30) add('slime_small','slime',{c=0x7ad860,rim=0x58b048,kind=true,k=.62},24,22)
add('ember_slime','slime',{c=0xf07a2a,rim=0xc8481e,core=0xffe49a,crust=0x4a2c30,flame=0xffa030},32,30)
add('spider','spider',{c=0x5a3a6a,mark=0xd94f7a,hair=0x7a5a88,knee=0xd9708a,tip=0x3c2a4c},52,44)
add('widow','spider',{c=0x2e2438,mark=0xf04a4a,sign='glass',long=1.12,knee=0x9a2a3a,brood=0x8a5a6a,k=1.7,eye=0x9aff6a},84,68)
add('scorpion','spider',{c=0xc88a3a,rim=0x9a5a2a,mark=0x8a2f1e,tip=0x5a2c1c,sting=true,eye=0x1a1026},60,56)
add('golem','golem',{c=0x8a8698,moss=0x6f8f3a},56,60)
add('ember_golem','golem',{c=0x54383c,core=0xffc04a,vein=0xf06a24,flame=true},56,64)
add('ice_golem','golem',{c=0x8fbfe0,core=0xe8fdff,spike=0xe0f6ff,vein=0x5fd0ee},56,64)
add('treant','treant',{},56,64)
add('blight','treant',{c=0x4a3a44,leaf=0x8a3450,leaf2=0x6a2a48,leaf3=0xb04a5a,beard=0x7a3a54,eye=0xff6a8a,bare=true},56,64)
add('wisp','wisp',{c=0x78d0ff,c2=0x3f7ae6},32,40)
add('imp','human',{skin=0xd84a3a,shirt=0xc03e34,legs=0x9a2e2c,boots=0x5a1c22,horn=0xf1e6c8,wings=0xa83a34,wingBone=0x6e1c26,wingSpan=.92,tail=0xc03e34,k=.72,eye=0xffe14a,ear=2.4},48,40)
add('gargoyle','human',{skin=0x8a94a8,shirt=0x7a8498,legs=0x6a7488,boots=0x5a6478,horn=0xc8d0e0,wings=0x66708a,wingKind='stone',wingBone=0x8a94a8,tail=0x6a7488,wide=1.1,arm=1.2,eye=0xffb03a,ear=2.6},68,60)
add('daemon','human',{skin=0xb02e4a,shirt=0x9a2440,legs=0x6a1a34,boots=0x2a1020,horn=0xf1e6c8,wings=0x7a2038,wingBone=0x4a1430,wingSpan=1.12,tail=0x9a2440,wide=1.25,arm=1.4,k=1.32,eye=0xffe14a,tusk=true,weapon='sword',shape='hell_blade',metal=0xff8a3a,glow=true,tip=true,streak=0xff8420},84,80)
add('harpy','human',{skin=0xe0b090,shirt=0x9a7a5a,legs=0xb8925e,boots=0xe0a030,hair=0x5a3a6a,long=true,wings=0x8a6242,wingKind='feather',wingBone=0xc09a6a,wingSpan=1.05,k=.92,eye=0xffe14a},64,56)
-- Dragons. The number k is the size. The drakes are smaller, and the larger ones have more horns, teeth and scales.
add('drake','dragon',{c=0xc8542e,belly=0xf0b050,wing=0xe07a3a,back=0xf0c070,k=1.2},84,72)
add('frost_drake','dragon',{c=0x5a94cc,belly=0xe4f4ff,wing=0x9ad0f4,back=0xe4f6ff,bone=0xf4fbff,horns='crown',tailEnd='spikes',fire=0xbfeeff,smoke=0xa8bccc,eye=0xe8fbff,k=1.22},84,72)
add('bog_drake','dragon',{c=0x5f7a34,belly=0xd0b468,wing=0x8a5a3a,arm=0x54682e,back=0x8a4a2e,bone=0xd8c890,horns='curled',crest='plates',ridge=1.3,tailEnd='club',fire=0xa8e04a,smoke=0x9cb46c,eye=0xffb03a,girth=1.1,neck=.92,tail=.94,k=1.24},84,72)
add('squall_drake','dragon',{c=0x5a6c92,belly=0xd4e2ee,wing=0x58b4e4,arm=0x46587e,back=0x46587e,bone=0xffe9a0,horns='antler',crest='sail',tailEnd='fin',fire=0xe4f6ff,smoke=0xa0aebe,eye=0xfff08a,ridge=1.15,girth=.94,neck=1.06,k=1.24},84,72)
add('wyvern','dragon',{c=0x6a5a8a,belly=0xd8b8a8,wing=0x9a5a7a,arm=0x584a74,back=0xc8a8c0,bone=0xe8dcc0,legs=2,horns='back',horn=.8,tailEnd='sting',fire=0xa8f04a,eye=0xb8ff5a,girth=.92,neck=1.05,k=1.25},84,72)
add('dragon','dragon',{c=0x9c2630,belly=0xe8a848,wing=0xb02e20,back=0xe0b060,rich=true,k=1.85},128,108)
-- The same dragon in its last phase. The fire shows through its throat and its belly.
add('dragon_hot','dragon',{c=0x9c2630,belly=0xffb43c,wing=0xd2401e,back=0xffcf6a,rich=true,hot=true,eye=0xfff2b0,k=1.85},128,108)
add('white_wyrm','dragon',{c=0xbcd8f4,belly=0x84bcec,wing=0x6cb0ea,arm=0xa4c4e8,back=0x5aa4e0,bone=0x8ac8f0,scales=0xa4ccf4,horns='crown',tailEnd='spikes',frill=0x9ad4f4,fire=0xc8f2ff,smoke=0xa8bccc,eye=0x5ad0ff,rich=true,neck=1.1,tail=1.05,k=2.1},128,108)
add('great_dragon','dragon',{c=0x2e2a34,belly=0xb88a3a,wing=0x862818,arm=0x3a3440,back=0xc89a44,bone=0xd8b060,horns='crown',horn=1.15,crest='plates',ridge=1.25,tailEnd='spikes',frill=0x8a2a1c,fire=0xffb03a,eye=0xff9a2a,scales=0x4a4452,rich=true,girth=1.08,k=2.4},128,108)
-- The drakes that carry a rider. The cloth of the saddle and its trim have their own colours.
for name,q in pairs{drake={0x1f5058,0xe8b84a},frost_drake={0x8a2c3c,0xf4e0b0},squall_drake={0xa8702a,0xffe9a0}} do
  local o={model='dragon',saddle=q[1],trim=q[2]}
  for k,v in pairs(C[name].o) do o[k]=v end
  C.mounts[name]=o
end
-- The six lords.
add('the_stag','human',{skin=0xd8c4a0,shirt=0x4a5a34,legs=0x3a4228,skull=0xe8dcc0,snout=0xe0d2b0,sockets=true,eye=0xa0ff5a,antler=0xe8d8b0,cloak=0x5a7a3a,wide=1.25,arm=1.35,k=1.34,weapon='spear',shape='antlerfall',metal=0xa0e05a,tip=true,streak=0xa0e05a,pauldron=0x6a8a44},76,88)
add('cinder_maul','human',{skin=0xb06a4a,shirt=0x5a4a4e,sleeve=0xb06a4a,legs=0x3a3036,helm='great',helmc=0x6a5458,plume=0xff7a2a,pauldron=0x7a5a54,chest=0x6a5458,wide=1.5,arm=1.7,k=1.36,weapon='hammer',shape='slagheart',metal=0xff8a3a,glow=true,tip=true,streak=0xff8420,belt=0x2a1a1a},76,80)
add('widow_wind','ghost',{c=0x7a5a9a,hood=0x4a3268,eye=0xff5a8a,claw=0xf0e0ff,face=0xe9dcf2,hair=0xbfb0dc,crown=0xc8a0f0,k=1.5},64,72)
add('white_pike','human',{skin=0xe4ecf8,shirt=0xa8bcd4,legs=0x7a90b0,greave=0xc8d8ec,helm='great',helmc=0xd8e6f8,plume=0x6ac8ff,pauldron=0xd8e6f8,chest=0xd0e0f4,cloak=0x4a7ab0,wide=1.22,arm=1.25,k=1.34,weapon='spear',shape='rimepike',metal=0xa0e8ff,glow=true,tip=true,streak=0x6ad4ff,eye=0x6ac8ff},76,80)
add('ember_fang','dragon',{c=0x4a2430,belly=0xff9a3a,wing=0xf0602a,arm=0x5a2a30,back=0xffc060,bone=0xdcae6c,horns='curled',tailEnd='spade',eye=0xffe14a,fire=0xffd84a,hot=true,flame=true,scales=0x6a2c34,rich=true,k=1.9},120,100)
add('hollow_king','human',{skin=0x3a3048,shirt=0x3a3450,legs=0x2a2438,greave=0x5a5478,sockets=true,eye=0xff4a6a,helm='crown',helmc=0xe0b030,crownGlow=true,pauldron=0x6a5f8a,chest=0x544c74,cloak=0x7a1a3a,wide=1.3,arm=1.35,k=1.42,weapon='sword',shape='thornreign',metal=0xb8b0d8,tip=true,streak=0xff4a6a,shield=0x4a3a5a,board='dread_shield',rim=0xa89ad0,crest=0xe0b030},84,88)
require('more').each('cast',add,C)
return C
