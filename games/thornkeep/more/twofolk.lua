-- The spider people, the snake people, the Deep Eye and four elementals. Each file beside this one holds one family of bodies.
local P={}

function P.models(M,kit)
  local F=require 'more.folk'(kit)
  require 'more.silkfolk'(M,kit,F)
  require 'more.coilfolk'(M,kit,F)
  require 'more.deepeye'(M,kit,F)
  require 'more.spirits'(M,kit,F)
  require 'more.salamander'(M,kit,F)
end

function P.cast(add,C)
  add('silk_drone','silkfolk',{kind='drone',k=.86,tall=8.6,long=1,spread=.94,torso=9.6,shoulder=4.2,arm=5.9,neck=4.4,spike=false,plates=5,waist=3.4,net=16,
    c=0x70492c,rc=0x7d5534,leg=0x83593a,knee=0xa9794c,tip=0x4a2e20,skin=0xb58a62,cloth=0x5b4636,skirt=0x9b7a50,skirt2=0x7d5f3e,sleeve=0x6b523e,
    silk=0xe9e2d0,silk2=0xd8cfba,cord=0x9c6b3c,eye=0xffe16a,glow=0xffe9a0,wood=0x5a3a24,steel=0xb9c4d6,rear={-6.6,1.6,6.6,5.4,5}},90,80)
  add('silk_blade','silkfolk',{kind='blade',k=1.06,tall=11,long=1.2,torso=11.4,shoulder=4.3,arm=6.7,plates=6,
    c=0x8a8ca2,rc=0xd2d2dc,leg=0x8587a0,knee=0xdcdae0,tip=0x43455e,skin=0x8d8fa4,cloth=0x55566e,skirt=0xd9d9e2,skirt2=0xa3a5b8,sleeve=0x6a6c86,glove=0xd9d9e2,
    plate=0xd9d9e2,dark=0x4a4b64,eye=0xff4a4a,glow=0xbfe0ff,hair=0xf0eee8,sash=0xb02c40,steel=0xaebfe0,rear={-7,1.6,7,4.3,4.1}},100,90)
  add('silk_matron','silkfolk',{kind='matron',k=1.3,tall=11.4,long=1.24,spread=1.06,waist=4.6,torso=12.4,shoulder=4.4,arm=6.8,neck=5.4,plates=8,
    c=0x34202f,rc=0x261724,leg=0x3a2234,knee=0xb0283c,tip=0x8c2036,skin=0xe2cfd2,cloth=0x8c2036,skirt=0xa82840,skirt2=0x4a1828,sleeve=0x7a1c30,glove=0x2c1a2a,hand=0xd9c4c8,
    red=0xa82840,red2=0x7a1c30,dark=0x2a1826,hair=0x171018,gold=0xf0b93a,silk=0xeef0fa,horn=0xc9a878,mark=0xe8d6c0,eye=0xff3a3a,glow=0xff6a7a,rear={-9.2,3.4,9.6,7.6,7.2}},130,120)
  add('coil_spear','coilfolk',{kind='spear',k=1.04,hoodSize=1.1,c=0x3f8a4a,band=0x2f6e40,back=0xe0b040,belly=0xe6d48a,belly2=0xd0b866,hood=0xf0c040,eye=0xffe14a,
    metal=0xe8b840,metal2=0xb8862c,belt=0xb8862c,bracer=0xe8b840,wood=0x7a4a2c,steel=0xd0d8e6,cloth2=0xb03a3a},100,90)
  add('coil_seer','coilfolk',{kind='seer',k=1,plates=5,marks=13,gap=4,c=0x2c5a44,band=0x214a3a,back=0x5fae5a,belly=0xb8c888,belly2=0x9cb070,hood=0x9adf6a,eye=0xb8ff6a,
    robe=0x5c4684,robe2=0x47366a,belt=0xc89a3a,wood=0x6a4a30,stone=0x6aff9a,glow=0x8affa0},100,90)
  add('coil_mother','coilfolk',{kind='mother',k=1.3,tall=12.4,torso=11.8,hoodSize=1.4,links=26,marks=21,c=0xa8cce6,band=0xcfe2f0,back=0x5b8fc6,belly=0xf6f4ee,belly2=0xdfe8ee,hood=0x3a68b0,mark=0xdcecf6,eye=0x5ad0ff,brow=0x5b8fc6,
    metal=0xf0b93a,stone=0x4ac8ff,nail=0xf0c850,veil=0x5b8fc6,veil2=0x4a78b4,glow=0xaee8ff},130,120)
  add('deep_eye','deepeye',{k=1.2,rock=0x59627c,rock2=0x4a526b,edge=0x687290,root=0x5d4a3e,crystal=0x7a5cff,ball=0xefe6d0,vein=0xc8586a,iris=0xc47aff,iris2=0x5a2aa0,
    lid=0x6a4a66,lid2=0x5a3e58,light=0xe2b8ff},100,100)
  add('earth_spirit','earthspirit',{k=1,c=0x7a5638,dark=0x553a28,rock=0x8f8a80,rock2=0x757068,grass=0x6fa03c,grass2=0x8cba4c,core=0xf6e07a,eye=0xf6ff9a,root=0x6a4a30,
    leaf=0x4f8a3a,leaf2=0x6aa648,bloom=0xf4a6c4,bloom2=0xffe0ec,cap=0xc8463c},90,100)
  add('ice_spirit','icespirit',{k=1.18,c=0x84c6f4,c2=0x4c8cd8,edge=0xb6e8ff,deep=0x14285c,mask=0xa6d6f2,mask2=0x84badf,eye=0x7af4ff,glow=0x5ae0ff,mist=0xd8ecfa},80,100)
  add('ember_spirit','emberspirit',{k=1.2,c=0x46343a,c2=0x35272e,claw=0xcfa878,eye=0xfff2a0},100,80)
  add('storm_spirit','stormspirit',{k=1.18,c=0x6e7fa6,c2=0x4c5a80,light=0xb4c2dc,bolt=0xffe25a,eye=0xfff6b0,rain=0x5f92cc,pool=0x3f6496,pool2=0x5a86b4},90,100)
end

function P.motion(T)
  local o,c=T.others,T.clocks
  c.silkfolk,c.coilfolk,c.deepeye=.5,.55,.34
  o.earthspirit,o.icespirit,o.stormspirit=o.golem,o.ghost,o.ghost
  -- Ice moves slower than a ghost, and a storm moves as fast as one.
  c.earthspirit,c.icespirit,c.stormspirit,c.emberspirit=c.golem,1,c.ghost,.8
end
return P
