-- The people of the plain and the animals of the mire: centaurs, the ridge lizard and its rider, crocodiles, a giant frog, hyenas,
-- six birds, a scorpion queen, beetles, bison and antelopes. Each file beside this one holds one family of bodies.
local P={}

function P.models(M,kit)
  local H=require 'more.herds_kit'(M,kit)
  require 'more.herds_centaur'(M,kit,H)
  require 'more.herds_plain'(M,kit,H)
  require 'more.herds_lizard'(M,kit,H)
  require 'more.herds_mire'(M,kit,H)
  require 'more.herds_birds'(M,kit,H)
  require 'more.herds_beetle'(M,kit,H)
end

function P.cast(add,C)
  local brown,leather,copper,tooth=0x7d4327,0x5c3522,0xd08a4a,0xf1e6c8
  add('centaur_spear','centaur',{k=1.1,mane=0x33201c,mane2=0x4a2e24,leather=leather,copper=copper,chestk=0xe8ac7c,strap=true,girth=true,collar=tooth,rings=copper,carry={y=-8.4,dy=-.2},
    horse={c=brown,belly=0x663722,sock=0xe4d8c4,crest=0x33201c,mane2=0x33201c},
    man={skin=0xd6966a,ear=1.5,hair=0x33201c,long=true,beard=0x33201c,bracer=leather,weapon='spear',shape='spear',metal=0xd8c8a0,shield=0x9a6238,board='hide_shield',rim=copper,crest=0xe4d2a6}},100,96)
  add('centaur_bow','centaur',{k=1.08,mane=0x2a2c38,mane2=0x454a5c,leather=0x6a3f2a,copper=copper,chestk=0xd49a72,belt=true,girth=true,wreath=0x4f7a34,wreath2=0x86ab4a,spots=0xd2d6dc,
    horse={c=0x8d939f,belly=0x747a88,legs=0x5b606e,shin=0x43475a,sock=0x363a4a,crest=0x2a2c38,mane2=0x2a2c38,len=10,leg=12.2},
    man={skin=0xbf835c,ear=1.5,hair=0x2a2c38,long=true,wide=1.2,arm=1.15,bracer=0x6a3f2a,weapon='bow',shape='horn_bow',metal=0x9a6a3a,fit=copper,quiver=true}},100,96)
  add('centaur_mare','centaur',{k=1.04,mane=0xf4e2b4,mane2=0xdcc084,manek=.9,leather=0x7a3a2a,copper=copper,top=0x2f7f78,trim=0xf0dca8,belt=true,girth=true,rings=copper,braids=0xf0d898,
    horse={c=0xd9b57c,belly=0xeed7a8,sock=0xf6ecd4,crest=0xf4e2b4,mane2=0xf4e2b4,len=9.8,girth=3.8,leg=12.4,lr=1.08},
    man={skin=0xc98458,ear=1.5,hair=0xf0d898,long=true,wide=1,arm=.98,head=.98,bracer=0x7a3a2a,weapon='bow',shape='longbow',metal=0xb07a44,fit=copper,quiver=true}},100,96)
  add('centaur_chief','centaur',{k=1.32,mane=0x1c1822,mane2=0x5b5866,manek=1.25,locks=9,leather=0x6a2a24,copper=0xe0a050,chestk=0xa9714f,strap=true,belt=true,girth=true,rings=0xe0a050,trophy=true,askew=-.66,paint=0xd8c8a8,paint2=0xd8c8a8,mohawk=0x1c1822,plait=true,both=true,
    carry={x=4.4,y=-6.6,z=-4.4,dx=-.62,dy=-.28,dz=.74},
    horse={c=0x38313d,belly=0x2b2530,sock=0x211d27,crest=0x1c1822,mane2=0x1c1822,len=10.6,girth=4.4,leg=12,lr=1.36},
    man={skin=0x96603f,ear=1.6,hair=0x1c1822,beard=0x4a4652,wide=1.5,arm=1.5,bracer=0x6a2a24,weapon='mace',shape='young_tree'}},130,120)
  add('centaur_foal','centaur',{k=.92,up=.74,sz=2.6,sx=1.5,mane=0x5a3626,mane2=0x7a4c34,manek=.7,locks=7,leather=leather,copper=copper,top=0xc0562f,trim=0xf0d49a,tuft=0x5a3626,spots=0xe6c49c,spotk=.72,idle={{'look',2.2},{'cheer',1.5},{'shake',1.1},{'shift',2.6,.21,.81},{'kick',1}},
    horse={c=0xa8683e,belly=0xd9b48c,sock=0xf0e4d0,crest=0x5a3626,mane2=0x5a3626,len=7.4,girth=3.1,leg=11,lr=1.02},
    man={skin=0xe2a67c,hair=0x5a3626,wide=.98,arm=.92,head=1.42,ear=1.3}},76,80)
  add('hyena','hyena',{c=0xb9945c,back=0x967044,belly=0xdac298,face=0xa8855a,muzzle=0x51403a,bridge=0x5e4a3e,jawc=0x51403a,sock=0x6e543e,legs=0xa8855a,crest=0x5c4030,ridgec=0x5c4030,ridge2=0x43302a,spots=0x4e382c,earc=0x5a4032,inner=0xd0a07c,eye=0xffb43a,tip=0x2c2022,k=1.02},56,46)
  add('hyena_matron','hyena',{c=0x9c8a72,back=0x6e5c4c,belly=0xc8b494,face=0x84705c,muzzle=0x3c3034,bridge=0x4c3e3e,jawc=0x3c3034,sock=0x4e4038,legs=0x84705c,crest=0x3a2a2c,ridgec=0x3a2a2c,ridge2=0x5c4640,spots=0x3c2c2c,earc=0x463638,inner=0xb48c78,eye=0xff8a2a,tip=0x221a20,
    girth=4.3,ridge=2.1,nr=3.1,head=3.6,scar=true,teeth=tooth,k=1.32},72,60)
  add('bison','bison',{c=0x7a5438,back=0x8a6242,belly=0x5c3e2c,coat=0x4e3328,coat2=0x64432f,cape=0xa87a4c,cape2=0x87603c,face=0x2c1e26,muzzle=0x6e5550,jawc=0x3a282c,curl=0x3a2726,curl2=0x7a5640,legs=0x4a3230,sock=0x3a2a2c,haunch=0x7a5438,crest=0x2c1e22,earc=0x4a3230,tailc=0x5c3e2c,tailEnd=0x2c1e22,mane=0x3c2926,eye=0xd86a2a,k=1.3},84,70)
  add('antelope','antelope',{c=0xc48a4c,back=0xa86c38,belly=0xf6ecd8,bib=0xe8cfa6,flank=0x54302a,legs=0xd8a468,sock=0xf0e2c6,face=0xc48a4c,muzzle=0xf0e2c6,line=0x54302a,patch=0xf6ecd8,tailc=0x3a2428,inner=0xe8c8b0,hornc=0x4a3a3c,horn2=0x7a6658},48,60)
  -- The ridge lizard, its saddle and its rider. The hero can ride it too, so the saddle has a row in the mounts.
  local lizard={model='ridge_lizard',c=0x76964a,back=0x4c6a34,belly=0xd8c488,rust=0xb05a2c,shin=0x5a7a3c,web=0x6d9a3e,web2=0x86b04c,heart=0xc9602c,rib=0x7c3a20,dome=0xb08a5c,domec=0xe8d2a0,claw=0x33262a,eye=0xffb42e,k=1.12}
  add('ridge_lizard','ridge_lizard',lizard,96,72)
  local ridden={} for k,v in pairs(lizard) do ridden[k]=v end
  ridden.saddle,ridden.weave,ridden.strap=0xcaa252,0x8a6230,0x5a3524
  C.mounts.ridge_lizard=ridden
  add('reed_rider','reedfolk',{skin=0xa06c46,hair=0x2a2420,shirt=0xbf9c50,sleeve=0xa06c46,legs=0xa06c46,belt=0x5a3524,reeds=0xc8b060,reeds2=0x7f9240,bracer=0xb8582c,collar=0x6d8c38,mask=0x86a044,maskRim=0xb8582c,maskMark=0xf0dc9a,maskLeaf=0x55762f,weapon='spear',shape='spear',metal=0xe8dcc0,mount=ridden},100,96)
  add('crocodile','crocodile',{c=0x6c7a44,back=0x47552f,belly=0xd6ca92,shin=0x5a6839,eye=0xf4c22e,k=1.18},120,60)
  add('crocodile_old','crocodile',{c=0x575c40,back=0x363c2c,belly=0xb0a47c,shin=0x454a34,moss=0x7fa03c,moss2=0x5f8234,scar=0xd0b496,eye=0xff8a2a,k=1.62},160,80)
  add('giant_frog','giant_frog',{c=0x74b03c,dark=0x202c26,belly=0xf4e8b8,web=0xc8d060,eye=0xffb62e,tongue=0xe8657f,k=1.2},84,64)
  -- The birds. A gull and a crow bow when they call. A vulture hops with half open wings, an owl keeps to the air, and a rooster calls the sun.
  add('gull','fowl',{flap=3.1,c=0xf4f6fa,wing=0xaab8c8,tip=0x3a4050,fan=0xf4f6fa,beak=0xf0b02a,leg=0xf0a03a,tail=5,arm=6.4,hand=10.4,neck=2,k=.86,idle={{'call',2.2},{'look',1.8},{'preen',2.4},{'peck',1.7}}},40,32)
  add('crow','fowl',{flap=3.4,c=0x343248,wing=0x3e3e5a,tip=0x1e1c2c,beak=0x8a86a0,leg=0x5a566a,eye=0xe8ecf8,tail=6,neck=2,k=.9,hops=true,steps={9,15,30,75,5},idle={{'call',2},{'peck',1.7},{'look',1.8},{'preen',2.4},{'hop',.7}}},38,32)
  add('vulture','fowl',{flap=1.9,c=0x4a3a34,wing=0x5e4a3e,tip=0x2a2224,belly=0x3c302e,thigh=0x5e4a3e,head=0xe0988a,bare=0xd88478,ruff=0xf0e4d0,ruff2=0xd4c2a6,small=.84,beak=0xe8cf96,cere=0xc0a898,leg=0xb8a898,eye=0x2a1a1a,hook=true,neck=3.2,arm=8.4,hand=12,k=1.35,hops=true,steps={12,22,30,80,4},
    idle={{'feed',4.2},{'look',1.8},{'sun',5,.21,.83},{'hop',.8},{'preen',2.4}}},72,56)
  add('owl','fowl',{c=0x9a7a58,wing=0x86684a,tip=0x5a4434,belly=0xe8d8bc,bars=0x9a7a58,beak=0x3a3440,cere=0x5a5048,leg=0xc8a878,eye=0xffa82a,hook=true,disc=0xf0e2c4,tuft=0x6a4e3a,neck=1,fly=14,k=1.1},48,44)
  add('rooster','fowl',{c=0xa8502a,wing=0x3a5a4a,tip=0x2a3a5a,belly=0x5a2a22,head=0xe08a2e,hackle=0xf0b040,hackle2=0xd8702a,sickle=0x2f7a68,sickle2=0x2c4a78,comb=0xf03c34,neck=4,tent=true,arm=4,hand=5.4,k=1.12,idle={{'crow',3},{'peck',1.7},{'look',1.8},{'scratch',1.6},{'preen',2.4}}},40,40)
  add('marsh_heron','heron',{c=0x8c9ab0,wing=0x7888a0,tip=0x343a4a,belly=0xdce2ea,thigh=0xdce2ea,fan=0x7888a0,head=0xf4f6f8,neckc=0xe6eaf0,streak=0x4a5060,crest=0x262838,plume=0xf4f6fa,beak=0xf0a83a,leg=0xb89a4a,eye=0xffd84a,neck=2.4,tail=4.6,arm=7.4,hand=11.4,flap=1.7,k=1.1},60,56)
  -- A scorpion as large as a horse, which carries its young, and beetles in three colours. The one with the violet lights lives on dead land.
  add('scorpion_queen','spider',{sting=true,c=0x6a2c30,rim=0x3a1a24,mark=0xff8a3a,tip=0x1a0e14,eye=0xffd34a,brood=0xd8b494,k=1.9},130,110)
  add('beetle','beetle',{shell=0x3f9a52,shell2=0x2f7a48,c=0x2a4a34,rim=0x1f3a2c,tip=0x14241a,mark=0xc2de58,club=0x86a860,eye=0xffc040,wing=0xf0dca0,k=1},56,44)
  add('beetle_copper','beetle',{shell=0xc06a2c,shell2=0x9a4a26,c=0x5a3020,rim=0x43221a,tip=0x2a140e,mark=0xffc060,club=0xb8824e,eye=0xffe08a,wing=0xf4e0b0,horns='spear',k=1.08},60,48)
  add('beetle_blight','beetle',{shell=0x4c3a64,shell2=0x3a2c50,c=0x2a2036,rim=0x20182c,tip=0x120e1a,mark=0xc06aff,eye=0xe0a0ff,wing=0xa878d8,glow=1,k=1.12},64,48)
  -- The shadow and the rings follow this node of a body, also in a leap and on the ground. The horse of a centaur starts at 31.
  local trunks=require'models'.trunks
  if trunks then
    for _,plan in ipairs{'ridge_lizard','crocodile','giant_frog','hyena','bison','antelope','fowl','heron','beetle'} do trunks[plan]=1 end
    trunks.centaur=31
  end
end

function P.motion(T)
  local c=T.clocks
  c.centaur,c.hyena,c.bison,c.antelope=.33,.36,.27,.36
  c.ridge_lizard,c.crocodile,c.giant_frog=.33,.25,.33
  c.fowl,c.heron,c.beetle,c.reedfolk=.3,.27,.5,.3
end
return P
