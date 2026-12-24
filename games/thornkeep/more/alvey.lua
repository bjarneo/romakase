-- Alvey, the Elf Isle, and its town Lindenhall. scripts/thornkeep/alvey.lua draws the sprites, builds the isle and tests the rules.
-- alvey/view.lua draws the great linden, the houses, the bridges and the lights of the night. alvey/rules.lua has the letter, the mist,
-- the ferry, the Star Pool, the secrets and the life of the town. alvey/words.lua has the texts.
local A={}
local sin,cos,pi,floor,max,min=math.sin,math.cos,math.pi,math.floor,math.max,math.min

-- The great linden. The art script and the scene share these places. All numbers are pixels of the view from the middle of its foot.
A.tree={
  clumps={                   -- The clumps of the crown from the back to the front: x, height, half the width, half the height, more light.
    {{0,113,38,18,-.05},{-40,104,34,17,-.05}},{{44,102,34,17,-.06},{76,84,28,17,-.05}},
    {{-74,86,28,17,-.03},{-88,64,20,13,-.03}},{{-20,95,38,20,0},{28,93,36,20,-.02}},
    {{88,62,20,13,-.05},{53,71,36,19,0}},{{-50,73,36,19,.02},{2,78,38,18,.02}},
    {{-66,52,28,12,0},{-27,61,26,10,0}},{{67,50,28,12,-.03},{31,60,26,10,-.02}}}
}
-- The lights of the houses: x, y, size and kind, in pixels of the view from the middle of the house. The art script checks them.
A.lights={
  bowyer={{-58,-24,5,'warm'},{-39,-16,5,'warm'},{28,-1,7,'warm'},{46,-8,7,'warm'},{-44,-20,3,'lantern'},{-14,-5,3,'lantern'},{17,-4,3,'lantern'}},
  hall={{-72,-20,5,'warm'},{-93,-25,5,'warm'},{7,10,8,'warm'},{34,6,8,'warm'},{52,16,5,'warm'},{69,12,5,'warm'},{-77,-23,3,'lantern'},{-35,-2,3,'lantern'},{-84,-42,3,'lantern'},{16,0,3,'lantern'},{50,-7,3,'lantern'}},
  herbs={{-14,10,7,'green'},{-41,4,7,'warm'}},
  home_a={{-8,3,6,'warm'},{-31,-4,6,'warm'}},
  home_b={{8,2,6,'warm'},{28,-3,6,'warm'}},
  inn={{-6,12,7,'warm'},{-31,6,7,'warm'},{34,5,3,'lantern'},{69,-12,3,'lantern'},{6,7,3,'lantern'},{-24,4,3,'lantern'},{75,-29,3,'lantern'},{68,-42,3,'lantern'}},
  library={{37,-11,5,'warm'},{54,-18,5,'warm'},{-35,-23,5,'warm'},{-19,-24,5,'blue'},{-2,-28,5,'warm'},{15,-36,5,'blue'},{28,-48,5,'warm'},{-5,8,5,'warm'},{-27,5,5,'warm'},{-6,-129,6,'star'},{-35,-43,3,'lantern'},{3,-39,3,'lantern'},{37,-50,3,'lantern'},{44,-69,3,'lantern'}},
  smith={{-4,16,13,'forge'},{30,7,6,'forge'},{49,-2,6,'warm'}},
  stable={{3,17,14,'warm'},{-39,10,14,'warm'}},
  weaver={{-9,10,7,'warm'},{20,9,7,'warm'},{45,1,7,'warm'}}}

-- The map ----------------------------------------------------------------------
function A.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  for name,c in pairs{palestone={214,204,186},glade={132,176,88},goldfall={206,176,84}} do D.tints[name]=c end
  for _,n in ipairs{'palestone','glade','goldfall'} do D.terrain[#D.terrain+1]=n end
  for _,n in ipairs{'rootway','ringwood'} do D.floors[#D.floors+1]=n end
  D.raised.rootway=2
  -- bend is the way of the top of a plant in the wind, in pixels. stir names a function of the scene that moves the thing.
  T('linden',solid{v=4,tall=true,use='chop'}) T('silverbirch',solid{v=3,tall=true,use='chop'})
  T('bluebells',{v=3,bend=.8}) T('goldfern',{v=2,bend=.9}) T('lilies',{v=3})
  T('bellflower',solid{v=2,light={255,206,120,84},stir='bellflower'})
  -- A pane is a window at the back of a house. Its light would shine on the roof, so it has no lamp.
  D.wall('living',true,kit.lit) T('pane_living',solid{wall=#D.walls})
  D.roofs[#D.roofs+1]='leaf'
  T('whitestone',solid{v=3,light={130,180,255,34},stir='whitestone'}) T('fairyring',{use='fairyring',light={150,220,255,40},stir='fairyring'}) T('eyrie',solid{})
  T('drownedbell',solid{use='drownedbell',stir='drownedbell'}) T('hollowdoor',solid{use='hollowdoor',light={255,206,110,40},stir='hollowdoor'}) T('stoneseat',{use='stoneseat'})
  T('harp',solid{use='elfharp'}) T('elfloom',solid{}) T('leafbed',{use='bed'}) T('roundtable',solid{})
  -- The trunk of the great linden and the Star Pool have a picture that the scene draws. These things only close their tiles.
  T('trunk',solid{shadow=0}) T('starpool',solid{use='starpool',shadow=0})
end

-- Creatures, items and words ---------------------------------------------------
-- The jobs peoples, elves, wildtales, mounts and steeds bring the true rows. These rows stand in for them until then.
function A.data(X,kit)
  local C=X.creatures
  local hooves={id='hooves',act='rear',form='circle',from='ahead',r=1.4,time=1.1,rest=.7,wait=6,far=2.2,dmg=1.9,push=.8}
  local blows={
    unicorn={{id='horn',act='charge',form='line',r=6,half=.5,charge=13,time=.9,rest=.9,wait=8,near=2,far=6,dmg=2.2,push=1.2},hooves},
    water_horse={{id='charge',act='charge',form='line',r=6,half=.55,kind='water',charge=12,time=.9,rest=.9,wait=8,near=2,far=6,dmg=2,push=1.3},hooves},
    fox_nine={{id='pounce',act='leap',form='circle',from='target',track=true,r=1,leap=16,time=.95,rest=.5,wait=6,near=1.7,far=5,dmg=2.2,push=.4}},
    gryphon={{id='claws',act='heavy',form='circle',from='ahead',r=1.6,time=1.25,rest=.8,wait=6,far=2.6,dmg=2.2,push=.9}}}
  -- Only a hero who strikes a calm creature sees these blows.
  local function beast(id,...) if not C[id] then kit.mob(id,...) C[id].deeds=blows[id] end end
  beast('unicorn','Unicorn',140,10,18,3,5.6,1.2,1.5,7,0,'calm',{look='alvey_unicorn',size=3,xp=6,voice='horse',step='hoof',light={200,220,255,46}})
  beast('fox_nine','Fox with Nine Tails',120,8,16,2,4.4,1,1.4,6,0,'calm',{look='fox_nine',size=2,xp=6,voice='wolf',light={255,190,110,44}})
  beast('gryphon','Gryphon',240,14,26,6,4.6,1.2,1.8,7,0,'calm',{look='gryphon',size=3,xp=10,voice='bird'})
  beast('water_horse','Water Horse',200,12,20,4,4.8,1.3,1.6,6,0,'calm',{look='water_horse',size=3,xp=8,voice='horse',step='hoof'})
  kit.add('alvey_letter','Leaf Letter','alvey_letter','key',0,.1,{text='A letter from Lindenhall. The mist around the isle knows it.',use=function(it,h) return A.rules.read() end})
  kit.add('star_vial','Star Vial','star_vial','key',0,.2,{text='It holds the light of the Star Pool. The light restores health and mana and cures poison. Fill it at the pool.',use=function(it,h) return A.rules.sip(it,h) end})
  -- An elf does the work of an old role until the pack of the elves brings its own shops.
  for own,role in pairs{elf_smith='smith',elf_bowyer='bow',elf_herbalist='heal',elf_innkeeper='inn',elf_stable='stable'} do X.roles[own]=X.roles[own] or role end
  X.shops.elf_weaver=X.shops.elf_weaver or {sell={'fabric','cloth','silk','cloak','robe','hat','hood','leather','bandage'},buy={'good','armor'},teach={'stealth','focus'}}
  require 'more.alvey.words'(X,A)
end
function A.cast(add,C)
  local pale,warm,brown,fair=0xf4d6b4,0xe2b48c,0xb07a52,0xf8e2cc
  local function elf(name,o) if not C[name] then o.ear,o.k=o.ear or 2.1,o.k or 1.08 add(name,'human',o) end end
  elf('elf_elder',{skin=fair,shirt=0xeef0e0,robe=0xe4ead6,trim=0xdcb850,hair=0xe8eaf0,long=true,helm='crown',helmc=0xe6c25a,weapon='staff',shape='runestaff',metal=0x9af4c4})
  elf('elf_smith',{skin=brown,shirt=0x5a6a4a,sleeve=brown,legs=0x4a4238,hair=0x2a1c1a,apron=0x7a5232,belt=0x3a2a1c,weapon='mace',shape='forge_hammer',metal=0xb8c4d4})
  elf('elf_bowyer',{skin=pale,shirt=0x5a7a3a,legs=0x5a4a34,hair=0xb86a32,long=true,belt=0x4a321c,quiver=true,weapon='bow',shape='longbow',metal=0xc89a5a})
  elf('elf_weaver',{skin=warm,shirt=0x7ab0b0,robe=0x5a94a0,trim=0xf0e2b0,hair=0xe8c878,long=true,belt=0xf0e2b0})
  elf('elf_herbalist',{skin=fair,shirt=0xf0f0e2,robe=0xa8c890,trim=0x5a8a4a,hair=0xc85a32,long=true,belt=0x5a8a4a,apron=0xf0ead2})
  elf('elf_scholar',{skin=warm,shirt=0x4a62a4,robe=0x3c5290,trim=0xd8b450,belt=0xd8b450,hair=0xd8dce8,long=true})
  elf('elf_innkeeper',{skin=pale,shirt=0xd88a4a,robe=0xb8683a,trim=0xf4dc9a,belt=0x6a3a20,hair=0x6a3a1e,long=true,apron=0xf4ead0})
  elf('elf_stable',{skin=brown,shirt=0x8a7a4a,legs=0x5a4a30,hair=0x3a2418,long=true,belt=0x3a2a1a})
  elf('elf_ferry',{skin=warm,shirt=0xe8ecf0,legs=0x3a5a7a,hair=0xc8ccd8,long=true,cloak=0x3a6a94,belt=0xc8a04a})
  elf('elf_guard',{skin=pale,shirt=0xb8c8b8,sleeve=0x4a7a52,legs=0x4a5a48,greave=0xb8c8b8,cloak=0x2f7048,hair=0xf0dca0,long=true,helm='cap',helmc=0xc8d8c4,pauldron=0xc8d8c4,weapon='bow',shape='longbow',metal=0xe0c070,quiver=true})
  elf('elf_child',{skin=fair,shirt=0x9ac85a,legs=0x6a5a3a,hair=0xf0c860,long=true,k=.74,ear=2.3})
  elf('elf_singer',{skin=fair,shirt=0xf4f4f8,robe=0x9ab4e0,trim=0xf4e0a0,hair=0xf4e4b0,long=true,belt=0xe8c868})
  elf('elf_gardener',{skin=brown,shirt=0x7ab04a,legs=0x6a5434,hair=0x4a2a1a,long=true,apron=0xd8c48a,belt=0x5a3a20})
  elf('elf_hunter',{skin=warm,shirt=0x4a6a34,legs=0x4a4030,helm='hood',helmc=0x3a6038,cloak=0x3a6038,hair=0xa8562c,weapon='bow',shape='longbow',metal=0xa8743a,quiver=true})
  local white={c=0xf4f6fa,belly=0xe2e6f0,len=9.2,girth=4,leg=10.4,lr=1.25,head=2.9,snout=2,neck=4.4,neckz=6.6,tail='horse',ears='up',crest=0xd6e4ff,mane=0xe8f0ff,mane2=0xc8dcff,sock=0xe8c878,muzzle=0xe4dce4,eye=0x3a4a8a,hoof=0xe8c060,hoofs=0xe8c060}
  -- The animals of the game can have a kind. Then the horse gives the form, and the unicorn has the horn of its kind.
  local new=C.horse.o.kind
  if new then for k in ('len girth leg lr head snout neck neckz tail ears hoof'):gmatch('%S+') do white[k]=nil end white.bridge,white.crest2=white.muzzle,0xc8dcff end
  for k,v in pairs(C.horse.o) do if white[k]==nil then white[k]=v end end
  local function with(o,p) local r={} for k,v in pairs(o) do r[k]=v end for k,v in pairs(p) do r[k]=v end return r end
  add('alvey_unicorn','alvey_beast',with(white,new and {horn='spire',hornc=0xfff2c0,horn2=0xe8c860} or {spike=0xfff2c0}),64,68)
end
-- The plan of a beast with one horn.
function A.models(M,kit)
  local Rig=kit.Rig
  local limb=Rig.limb
  local SKULL=5
  local plan={} for k,v in pairs(M.beast) do plan[k]=v end
  M.alvey_beast=plan
  plan.build=function(s,o)
    M.beast.build(s,o)
    if o.spike then s.node=SKULL limb(s,2,0,2,5.4,0,8.6,.75,.12,o.spike) end
  end
end

-- Tunes, voices and the sky ------------------------------------------------------
function A.music(themes,lands)
  local q=require 'places'.alvey
  themes.lindenhall={like='town_green',key='D lyd',bpm=94,hall=1.8,
    parts={glass={'glass',vol=.3,pan=-.35,low=74,room=.6,pick='....1.|..3...'}},
    A={chords='D | E/D | D | Bm | E | A | E | D',
      tune='f3 e d2 | e2 g2 b2 | a4 f2 | d3 e f2 | g3 f e2 | c3 d e2 | B2 e2 g2 | f6',
      second='A4 F2 | G4 B2 | F4 A2 | B4 D2 | B4 G2 | A4 E2 | G4 E2 | A6'},
    B={chords='Bm | F#m | E | A | Bm | D | E | E',
      tune='b3 a f2 | a4 c2 | b3 g e2 | e4 c2 | d2 f2 b2 | a3 f d2 | e2 g2 b2 | g4 z2',
      second='d4 B2 | c4 A2 | g4 B2 | c4 E2 | B4 d2 | f4 A2 | G4 B2 | B4 z2'},
    C={chords='D | E/D | A | F#m | Bm | D | E | D',
      second='a3 g f2 | e4 g2 | c3 d e2 | c4 A2 | d3 c B2 | A4 d2 | e3 d B2 | A6',harp={pick='135356|146564'}}}
  themes.alvey={like='frost',key='G lyd',bpm=70,rest=20,
    parts={tune={'whistle',vol=.62,pan=-.25,room=.7}},
    I={chords='G | A/G'},
    A={chords='G | A/G | Bm | D | Em | G | A | G',
      tune='d4 B2d2 | e4 c2e2 | f6d2 | a6z2 | g4 e2B2 | d4 g2b2 | a4 e2c2 | d6z2',
      second='G,4 D4 | A,4 E4 | B,4 D4 | F4 D4 | E4 G,4 | B,4 D4 | C4 A,4 | B,6z2'},
    B={chords='Em | Bm | A | D | Em | G | A | A',
      tune='b4 g2e2 | f4 d2B2 | c4 e2a2 | a6z2 | g4 b2g2 | d4 B2d2 | e4 c2A2 | e6z2',
      second='E4 B,4 | D4 F,4 | A,4 C4 | D6z2 | E4 G,4 | G,4 B,4 | C4 E4 | A,6z2'},
    E={chords='A/G | G'}}
  themes.westwood={like='weald',key='E dor',bpm=70,
    A={chords='Em | D | A | Em | G | D | A | Em',
      tune='E2F2G2 | F4 D2 | E3F A2 | G6 | B3A G2 | A4 F2 | c3B A2 | B6',
      second='G,4 B,2 | A,4 F,2 | C4 E2 | G,6 | D4 B,2 | F4 D2 | E4 A,2 | G,6'},
    B={chords='G | D | Em | Bm | G | A | D | Em',
      tune='d3e d2 | f3e d2 | g3f e2 | f6 | B3c d2 | c3d e2 | d2A2F2 | E6',
      second='B,4 G,2 | A,4 D2 | E4 G2 | D6 | G,4 B,2 | E4 C2 | F4 A,2 | G,6'},
    C={chords='Em | Em | Bm | Bm | A | A | B5 | B5',
      tune=false,
      second='E,3F, G,2 | B,6 | D3C B,2 | F,6 | E,3F, A,2 | C4 E2 | F,6 | B,6',harp={pick='1.....|3.....'}}}
  lands[q.region],lands[q.wood]='alvey','westwood'
end
function A.voices(specs,families)
  -- The game holds only the families that it needs now, so each group of sounds is a family without a voice.
  local soft={0,0,.35,1,.6,.8,1,0}
  local function bell(at,hz,vol,fall,over) return {'knock',at=at,vol=vol,count=1,loose=0,hz={hz,hz},fall=fall,over=over} end
  local silver,string={1,1,2.76,.28,5.4,.08},{1,1,2,.42,3,.2,4,.09}
  families.alvey={
    bell={len=2.5,{'knock',count=1,loose=0,hz={174,174},fall=.62,over={1,1,.5,.5,2,.55,2.76,.34,4.1,.12},snap=.15}},
    harp={len=2.3,loud=.7,bell(0,392,.8,.2,string),bell(.16,494,.8,.2,string),bell(.32,587,.85,.2,string),bell(.48,740,.85,.2,string),bell(.64,988,.9,.22,string),bell(.96,784,1,.26,string)},
    pool={len=2,loud=.8,{'throat',len=1.3,tones={1,.12,0,0},bright=0,hz={0,523,1,784},env=soft},{'throat',at=.2,len=1.3,vol=.8,tones={1,.1,0,0},bright=0,hz={0,784,1,1175},env=soft},bell(.6,1568,.5,.2,silver),bell(.8,2093,.45,.2,silver),bell(1,2637,.4,.22,silver)},
    chime={len=1.4,loud=.34,bell(0,1568,1,.18,silver),bell(.17,2093,.9,.2,silver),bell(.36,2349,.75,.2,silver),bell(.5,3136,.55,.2,silver)}}
  families.elfboat={
    sail={len=1.5,loud=.65,{'air',hz={0,260,.4,900,1,240},wide=1.3,env=soft},{'air',at=1,len=.34,vol=.8,hz={0,1500,.3,2400,1,700},wide=1.2,flutter={16,.7},env={0,0,.1,1,1,0}}},
    mist={rate=8000,len=2,loud=.42,{'air',hz={0,170,.5,420,1,150},wide=1.3,env=soft},{'throat',vol=.45,tones={1,.2,0,0},bright=0,hz={0,220,1,207},env=soft}}}
  local breath={0,0,.3,1,.45,.55,.7,.9,1,0}
  local function call(rate,len,loud,tones,hz,env) return {rate=rate,len=len,loud=loud,{'throat',tones=tones,bright=0,breath=.03,hz=hz,env=env}} end
  families.elfwood={
    robin=call(16000,.6,.26,{1,.1,0,0},{0,2500,.11,3100,.16,3300,.3,2600,.4,2700,.5,3400,.55,3500,.75,3000,.86,2400,1,2900},{0,0,.03,1,.1,.9,.13,0,.17,1,.29,.9,.32,0,.4,1,.49,.9,.52,0,.56,1,.73,.8,.77,0,.86,1,.97,.6,1,0}),
    finch=call(16000,.45,.26,{1,.1,0,0},{0,3600,.35,3500,.4,3300,.55,3200,.62,3000,1,2300},{0,0,.02,1,.1,.8,.13,0,.2,0,.22,1,.31,.8,.34,0,.4,0,.42,1,.5,.8,.54,0,.62,0,.65,1,.9,.7,1,0}),
    dove=call(8000,1.15,.45,{1,.16,.04,0},{0,470,.16,520,.24,540,.55,470,.76,470,1,455},{0,0,.08,1,.17,0,.23,0,.4,1,.6,0,.75,0,.86,.7,1,0}),
    owl=call(8000,1.35,.42,{1,.12,.05,0},{0,392,.19,372,.38,392,.48,380,.54,400,1,350},{0,0,.09,1,.19,0,.37,0,.42,.8,.47,0,.53,0,.68,1,.85,.5,1,0}),
    cricket=call(16000,.45,.17,{1,.2,0,0},4300,{0,0,.03,1,.05,0,.11,0,.14,1,.16,0,.22,0,.25,1,.27,0,.66,0,.69,.8,.71,0,.77,0,.8,.8,.82,0,.88,0,.91,.8,1,0}),
    frog={len=.3,loud=.2,{'throat',hz={0,104,.35,74,.55,110,1,82},mouth={0,'o',1,'u'},long=.6,rough=.5,half=.3,env={0,0,.08,1,.3,.7,.36,0,.55,0,.62,1,.9,.7,1,0}}},
    leaves={len=1.9,loud=.5,{'air',hz={0,1900,.35,3300,.55,2400,.75,3100,1,2000},wide=1.2,grit={46,.35},env=breath}},
    water={len=1.2,loud=.28,{'air',hz={0,420,.5,800,1,460},wide=1.2,env=soft},{'knock',at=.3,len=.7,vol=.45,rate=4,hz={520,860},bend=1.9,fall=.022}}}
  -- One elf sings three short lines. The mouth forms open vowels, and a slow shake carries each note.
  local function line(hz,mouth,env) return {len=2.15,tail=.4,wet=.5,{'throat',tones={1,.42,.2,.1},hz=hz,mouth=mouth,damp=1.6,shake={5.2,.009},bright=.34,breath=.05,env=env}} end
  families.elf_song={loud=.7,
    verse=line({0,392,.28,392,.32,494,.58,494,.62,587,1,587},{0,'o',.32,'a',.62,'e',.85,'a',1,'o'},{0,0,.06,1,.27,.7,.32,1,.56,.75,.62,1,.85,.85,1,0}),
    refrain=line({0,587,.27,587,.31,740,.54,740,.58,659,.72,659,.76,587,1,587},{0,'a',.31,'o',.58,'a',.76,'o',1,'o'},{0,0,.06,1,.26,.7,.31,1,.53,.8,.58,.9,.76,1,1,0}),
    close=line({0,494,.22,494,.26,440,.47,440,.51,392,1,392},{0,'e',.26,'a',.51,'o',1,'o'},{0,0,.06,1,.21,.75,.26,1,.46,.75,.51,1,.8,.7,1,0})}
end
function A.sky(S,lands,towns)
  local q=require 'places'.alvey
  S.kinds.petals={sky=1,grey=0,cloud=.1,mist=0,wind=.5,fall='petals',power=1,sign='clear',last={120,260},text='Petals of the lindens drift through the air.'}
  S.kinds.sunrain={sky=.96,grey=.1,cloud=.1,mist=.06,wind=.35,fall='sunrain',power=1,sign='rain',last={60,120},text='A light rain falls through the sun, and each drop shines.',ends='The shining rain stops.'}
  lands[q.region]={'petals',6,'clear',2,'sunrain',2,'mist',1}
  lands[q.wood]={'clear',2,'mist',3,'sunrain',1,'cloudy',3}
  -- The day is a little warm, and the night is blue and not dark. The west wood is green and dim.
  S.tones[q.region]={1.02,1,.95,.92,1.1,1.24}
  S.tones[q.wood]={.88,.96,.84,.8,1.02,1.04}
  local colours={{255,214,104},{255,226,234},{250,196,72},{255,206,222},{222,226,110}}
  S.falls.petals=function(rect,w,h,power,t,x,y,wind)
    for i=1,floor(w*h/1250*power) do
      -- The petals fall in 4 layers, and each layer fills the view. A petal with a speed of its own would meet the other ones in one line at some hours.
      local layer,k=i%4,floor(i/4)
      local a,b,deep,fast=(k*.61803+layer*.17)%1,(k*.75488+layer*.41)%1,.9+layer*.06,layer*.33
      local c=colours[i%5+1]
      local s=t*(.8+fast*.7)+i
      -- A petal turns while it falls, so it looks wide and then narrow. A light part and a dark part give it a form.
      local turn=sin(s*1.9)
      local wide,skew=1.2+1.8*math.abs(turn),turn>0 and .5 or -.5
      local u,v=(a*w+sin(s)*9+x*deep-t*(6+8*fast))%(w+16)-8,(b*h+t*(9+fast*9)+cos(s*1.3)*4+y*deep)%(h+12)-6
      rect(u,v,wide,1,c[1],c[2],c[3],235) rect(u+skew,v+1,wide*.8,.5+(i%2)*.5,c[1]*.82,c[2]*.76,c[3]*.76,235)
    end
  end
  S.falls.sunrain=function(rect,w,h,power,t,x,y,wind)
    for i=1,floor(w*h/1500*power) do
      local a,b=(i*.61803)%1,(i*.75488)%1
      local gold=i%3==0
      rect((a*w+x*1.1)%(w+12)-6,(b*h+t*(190+i%5*22)+y)%(h+14)-10,.5,6+i%4,gold and 255 or 214,gold and 236 or 236,gold and 160 or 255,gold and 190 or 130)
      -- A drop breaks on the ground and gives one spark.
      if i%2==0 then
        local u=(t*1.6+a*9)%1
        if u<.3 then rect((b*w+x)%w,(a*h+y)%h,1+u*4,.5,255,246,200,200*(1-u/.3)) end
      end
    end
  end
end

-- Rules --------------------------------------------------------------------------
function A.game(G,kit) A.rules=require 'more.alvey.rules'(A,G,kit) end
function A.deeds(M,kit) A.rules.deeds(M,kit) end
function A.ui(U,kit) A.rules.ui(U,kit) end
function A.trial(T)
  -- The people of the town stand at the pool, so the whole view is full.
  local G=require 'game'
  -- Without the letter, the mist sends the hero back to the pier.
  local function guest() for _,k in ipairs{'letter','found','vista'} do G.hero.flags['alvey_'..k]=true end if A.unveil then A.unveil() end end
  T.scene('lindenhall','the lake of Lindenhall at night with 12 elves',function()
    guest() T.go(55.5,56.5) T.alone() T.hour(22) T.weather('petals')
    local n=0
    for _,p in ipairs(require 'places'.people) do if p.role:sub(1,4)=='elf_' and p.role~='elf_ferry' and n<12 then n=n+1 local a=n*.52 local m=G.person(p) m.x,m.y=G.place(55.5+math.cos(a)*(2+n%3),56+math.sin(a)*(2+n%3)) m.hx,m.hy=m.x,m.y end end
    return T.walk()
  end)
  T.scene('alvey_wood','a walk through the golden wood in the morning',function() guest() T.go(77.5,33.5) T.alone() T.hour(8) T.weather('petals') return T.walk() end)
end
return A
