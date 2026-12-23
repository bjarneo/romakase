-- The voices of creatures and the sounds of their bodies. synth.lua explains the layers and their numbers.
-- A voice has the parts call, when it sees the hero, hurt at a hard hit, blow at a heavy deed, and fall at its death.
-- size is the size of the body that sounds as written, because a larger body sounds lower. step and wing name
-- the sounds of its feet and wings, and far is the distance in tiles that a sound reaches.
-- loud changes the whole family, or one sound of it. A shy family does not call at rest.
local V={}
-- The loudness of a cry, a roar and a voice that gathers strength for a blow.
local cry,roar,rise={0,0,.06,1,.5,.7,1,0},{0,0,.12,1,.65,.85,1,0},{0,0,.3,.5,.65,1,.8,.8,1,0}
-- The overtones of teeth, claws and bones. They fade at once, so no clear tone stays in the ear.
local dry={1,1,1.31,.9,1.67,.9,2.21,.8,2.77,.8,3.4,.7,4.3,.6}
-- A howl from far away, a yelp, a growl with a bite, and a whine.
V.wolf={size=2,step='step_paw',
  call={rate=8000,len=1.7,tail=.35,loud=.9,far=30,{'throat',tones={1,.5,.28,.14},hz={0,280,.04,370,.1,520,.13,610,.3,640,.5,605,.62,620,.78,540,1,300},mouth={0,'u',.2,'o',.75,'o',1,'u'},long=1.1,damp=2.2,bright=.4,rough=.03,breath=.03,shake={5,{0,0,.35,.004,.8,.016}},env={0,0,.04,.45,.14,1,.6,.9,.82,.5,1,0}}},
  hurt={rate=16000,len=.22,{'throat',hz={0,680,.2,1290,.4,1180,1,600},mouth={0,'e',.4,'a',1,'o'},long=1.05,rough=.15,breath=.12,env=cry}},
  blow={len=.58,{'throat',len=.54,hz={0,64,.5,90,.85,116,1,82},mouth={0,'m',.35,'u',.8,'o',1,'u'},long=1.4,bright=.6,rough=.5,half=.35,breath=.5,flutter={27,.6},drive=2,env={0,0,.12,.6,.75,1,1,0}},{'knock',at=.5,len=.08,count=1,hz={520,600},fall=.004,over=dry,snap=2.5,vol=.6}},
  fall={len=.8,{'throat',tones={1,.7,.4,.2},hz={0,880,.1,1060,.3,830,.6,640,1,330},mouth={0,'e',.4,'o',1,'u'},long=1.1,bright=.5,rough=.08,breath=.06,shake={7,{0,0,.4,.03,1,.05}},env=cry}}}
-- A rough roar that opens and closes.
V.bear={size=3,loud=1.1,step='step_paw',
  call={len=1.4,tail=.15,{'throat',hz={0,78,.2,110,.45,136,.75,112,1,62},mouth={0,'u',.2,'o',.45,'a',.75,'o',1,'u'},long=1.95,bright=.75,rough={0,.4,.35,.6,1,.5},half=.35,breath={0,.6,.4,1.1,1,.8},flutter={27,.4},drive=2.6,env={0,0,.12,.7,.4,1,.75,.8,1,0}}},
  hurt={len=.34,{'throat',hz={0,112,.2,150,1,86},mouth={0,'o',.3,'a',1,'o'},long=1.8,bright=.6,rough=.45,half=.2,breath=.8,drive=2.2,env=cry}},
  blow={len=.62,{'throat',hz={0,60,.2,84,.3,56,.62,122,.8,134,1,80},mouth={0,'u',.2,'o',.3,'m',.65,'a',1,'o'},long=1.95,bright=.6,rough=.5,half=.35,breath=1,flutter={25,.45},drive=2.2,env={0,0,.06,.6,.18,.3,.26,0,.32,.2,.65,1,.82,.8,1,0}}},
  fall={len=1,{'throat',hz={0,126,.15,112,.6,76,1,44},mouth={0,'a',.3,'o',1,'m'},long=1.85,bright=.6,rough=.35,half=.3,breath=.7,flutter={{0,24,1,13},{0,.2,1,.6}},drive=2,env=cry}}}
-- A whinny, a squeal and a snort. The resonances and the quaver of the whinny follow a recording of a horse.
local nose={520,1700,2500,3500,4600}
V.horse={size=3,loud=.8,step='hoof',
  call={len=1.5,tail=.1,{'throat',hz={0,520,.06,620,.3,740,.7,690,.88,560,1,400},mouth={0,nose,.8,nose,1,'o'},open=.45,bright=.95,rough={0,.1,.5,.2,1,.4},breath={0,.3,.5,.35,1,.6},shake={7.5,{0,0,.25,.01,.38,.06,.8,.08,1,.1}},flutter={7.5,{0,0,.25,.2,.4,.7,.8,.8,1,.95}},env={0,0,.03,.9,.15,1,.75,.85,.88,.6,1,0}}},
  hurt={rate=16000,len=.32,{'throat',hz={0,760,.2,1240,.6,1120,1,700},mouth={0,nose,1,'e'},open=.45,bright=.97,rough=.2,breath=.25,env=cry}},
  blow={len=.5,{'air',hz={0,600,.25,1100,1,420},wide=1.6,flutter={{0,30,1,17},{0,.6,1,.95}},env={0,0,.06,1,.4,.8,1,0}},{'air',vol=.5,hz={0,2300,1,1300},wide=.8,flutter={{0,30,1,17},{0,.6,1,.95}},env={0,0,.05,1,.6,.3,1,0}}},
  fall={len=1,{'throat',hz={0,740,.15,690,.6,470,1,220},mouth={0,nose,.6,'e',1,'o'},open=.45,bright=.95,rough={0,.1,1,.35},breath={0,.2,1,.7},shake={8,{0,.02,1,.09}},flutter={8,{0,.2,1,.85}},env=cry}}}
-- Three grunts, a squeal, one hard grunt, and a long squeal that ends in a groan.
V.boar={size=2,step='hoof',
  call={len=.62,{'throat',hz={0,52,.15,74,.35,50,.5,80,.7,54,.85,88,1,56},mouth={0,'h',.2,'o',.4,'h',.55,'o',.75,'a',1,'o'},long=1.3,rough=.5,half=.25,breath=.8,drive=1.8,env={0,0,.04,1,.2,.6,.27,0,.38,0,.42,1,.55,.6,.62,0,.7,0,.74,1,.9,.6,1,0}}},
  hurt={rate=16000,len=.32,loud=.8,{'throat',hz={0,820,.2,1520,.55,1380,.7,1560,1,950},mouth={0,'e',.5,'i',1,'e'},long=1.05,open=.45,bright=.95,rough=.25,breath=.2,env=cry}},
  blow={len=.42,{'throat',hz={0,58,.35,104,1,60},mouth={0,'h',.3,'o',.6,'a',1,'o'},long=1.3,rough=.55,half=.3,breath=1.1,drive=2.2,flutter={24,.35},env={0,0,.08,1,.5,.9,1,0}},{'air',vol=.35,hz={0,900,.4,1500,1,700},wide=1.4,flutter={24,.5},env={0,0,.1,1,1,0}}},
  fall={rate=16000,len=.8,loud=.85,{'throat',hz={0,1300,.12,1500,.5,1020,.72,540,.85,150,1,70},mouth={0,'i',.5,'e',.8,'o',1,'u'},long=1.05,open=.45,bright=.93,rough={0,.2,1,.5},breath=.25,shake={9,.04},env={0,0,.04,1,.5,.7,.85,.5,1,0}}}}
-- A snarl that opens into a yowl, a short yowl, and a hiss.
V.cat={size=2,step='step_paw',
  call={rate=16000,len=.95,{'throat',hz={0,320,.12,560,.4,610,.7,480,1,260},mouth={0,'i',.15,'e',.4,'a',.75,'o',1,'u'},long=.92,bright=.9,open=.5,rough={0,.45,.3,.3,1,.45},breath={0,.7,.4,.3,1,.5},flutter={29,{0,.6,.3,.3,.6,.25,1,.6}},drive=1.8,env={0,0,.08,.8,.35,1,.7,.8,1,0}},{'air',len=.36,vol=.7,hz={0,2600,.4,4200,1,2400},wide=1,flutter={29,.4},env={0,0,.2,1,1,0}}},
  hurt={rate=16000,len=.28,{'throat',hz={0,410,.25,800,.6,690,1,400},mouth={0,'i',.3,'a',1,'o'},long=1.15,bright=.85,rough=.25,breath=.25,env=cry}},
  blow={rate=16000,len=.45,loud=.9,{'air',pass='high',hz={0,1700,.1,2600,1,2000},wide=1.2,env={0,0,.03,1,.15,.8,.6,.55,1,0}},{'air',vol=.8,len=.3,hz={0,1500,1,1100},wide=1.4,env={0,0,.04,1,.4,.5,1,0}}},
  fall={rate=16000,len=.8,{'throat',hz={0,470,.12,590,.5,380,1,140},mouth={0,'a',.5,'o',1,'u'},long=1.2,bright=.85,rough={0,.15,1,.5},breath=.25,shake={6,{0,0,1,.05}},flutter={22,{0,0,.4,.1,1,.7}},env=cry}}}
-- The screech of a hunting bird. The harpy has it too.
V.bird={size=2,loud=.75,wing='wing_soft',
  call={rate=22050,len=.72,{'throat',tones={1,.6,.35,0},hz={0,2400,.06,3150,.3,3000,.6,2600,1,1850},bright=.3,rough={0,.2,.3,.5,1,.6},breath=.18,flutter={78,.55},env={0,0,.04,1,.6,.8,1,0}}},
  hurt={rate=16000,len=.16,{'throat',tones={1,.7,.35,0},hz={0,2200,.25,3000,1,1800},bright=.3,rough=.5,breath=.18,flutter={85,.4},env=cry}},
  blow={rate=16000,len=.38,{'throat',tones={1,.6,.35,0},hz={0,2400,.1,3300,.42,2500,.5,2500,.58,3500,1,2200},bright=.3,rough=.45,breath=.18,flutter={80,.5},env={0,0,.05,1,.36,.5,.43,0,.5,0,.55,1,1,0}}},
  fall={rate=16000,len=.55,{'throat',tones={1,.5,.3,0},hz={0,2900,.3,2350,.7,1700,1,1200},bright=.3,rough=.55,breath=.2,shake={11,.06},flutter={55,.6},env=cry}}}
-- Jaws that chatter, and a hiss. Spiders and scorpions.
V.bug={size=2,loud=.7,step='step_bug',
  call={rate=16000,len=.62,{'knock',rate={0,58,.2,70,.33,60,.5,74,.7,60,1,82},hz={1400,2700},fall=.002,over=dry,snap=1.5,loose=.35,env={0,.3,.12,1,.22,.8,.26,0,.34,0,.38,1,.5,.8,.55,0,.62,0,.66,1,.9,.8,1,.1}},{'air',vol=.35,hz=5200,wide=.5,env={0,0,.6,.5,.8,1,1,0}}},
  hurt={rate=16000,len=.22,{'knock',rate=80,hz={1200,2200},fall=.002,over=dry,snap=1.5,env={0,1,1,0}},{'throat',vol=.8,hz={0,1500,.25,2300,1,1150},mouth={0,'i'},open=.4,bright=.95,rough=.5,breath=.5,flutter={64,.7},env=cry}},
  blow={rate=16000,len=.38,{'air',hz={0,2800,.7,6000,1,5000},wide=.6,flutter={42,.5},env={0,0,.7,1,.78,0,1,0}},{'knock',at=.28,len=.1,count=2,rate=32,hz={900,1300},fall=.003,over=dry,snap=3,vol=1.2}},
  fall={rate=16000,len=.8,{'knock',rate={0,75,.4,34,1,6},hz={1000,2200},tune={0,1.1,1,.6},fall=.0025,over=dry,snap=1.5,env={0,1,1,.35}},{'air',vol=.5,hz={0,5800,1,1500},wide=.6,flutter={{0,40,1,12},.6},env={0,1,1,0}}}}
V.snake={size=2,loud=.65,step='step_slide',
  call={rate=16000,len=.9,{'air',hz={0,3000,.15,5400,.6,5000,1,3600},wide=.8,flutter={13,.25},env={0,0,.1,1,.35,.6,.55,1,1,0}},{'air',vol=.3,hz={0,1100,.2,1900,1,1300},wide=.5,env={0,0,.1,1,.35,.5,.55,.9,1,0}}},
  hurt={rate=16000,len=.2,{'air',hz={0,6200,1,2800},wide=.8,env={0,0,.08,1,1,0}}},
  blow={rate=16000,len=.36,{'air',pass='high',hz={0,2200,.8,3600,1,3000},wide=1.3,env={0,0,.5,.4,.8,1,.9,0,1,0}},{'air',at=.27,len=.09,vol=.9,hz={0,1800,1,600},wide=1.8,env={0,0,.06,1,.4,.4,1,0}}},
  fall={rate=16000,len=.7,{'air',hz={0,5400,.5,3000,1,800},wide=1.4,flutter={{0,16,1,7},{0,.1,1,.8}},env={0,0,.05,1,.6,.6,1,0}}}}
-- Bubbles. Their pitch rises as they reach the air.
V.slime={size=2,loud=.8,step='step_slime',
  call={len=.6,{'knock',rate={0,11,1,20},hz={190,560},bend=2,fall=.035,loose=.8},{'air',vol=.35,hz={0,400,.5,1100,1,400},wide=.5,flutter={12,.8}}},
  hurt={len=.2,{'air',hz={0,500,.3,1900,1,450},wide=.7,env={0,0,.08,1,1,0}},{'knock',vol=.9,count=2,rate=13,hz={420,760},bend=2.2,fall=.03}},
  blow={len=.45,{'throat',tones={1,.5,.2,0},hz={0,105,.65,460,.75,300,1,240},bright=.3,breath=.1,env={0,0,.6,1,.7,.4,1,0}},{'knock',vol=.8,rate=18,hz={220,640},bend=2,fall=.03},{'air',at=.3,len=.15,vol=.8,hz={0,1600,1,500},wide=.8,env={0,0,.1,1,1,0}}},
  fall={len=.8,{'air',len=.3,vol=.9,hz={0,1700,1,350},wide=.9,env={0,0,.03,1,1,0}},{'knock',rate={0,30,.4,22,1,6},hz={220,900},tune={0,1.2,1,.5},bend=1.9,fall=.04,loose=.8,env={0,.8,1,.45}}}}
-- Hey, ugh, hah and a long cry.
V.man={size=2,step='step',
  call={len=.42,{'air',vol=.3,len=.1,hz={0,1300,1,1900},wide=1.2},{'throat',at=.05,len=.37,hz={0,165,.3,255,.65,225,1,140},mouth={0,'h',.25,'e',.7,'e',1,'i'},rough=.1,breath=.12,env={0,0,.1,1,.7,.7,1,0}}},
  hurt={rate=16000,len=.3,{'throat',hz={0,210,.12,275,.4,230,1,130},mouth={0,'h',.2,'a',.7,'a',1,'h'},long=.97,rough=.2,half=.1,breath={0,.5,.15,.15,1,.5},open=.5,bright=.88,env={0,0,.05,1,.4,.7,1,0}}},
  blow={rate=16000,len=.3,{'throat',hz={0,190,.15,265,.45,235,1,150},mouth={0,'h',.2,'a',.7,'a',1,'h'},long=.97,rough=.18,half=.08,breath={0,.9,.18,.15,1,.6},open=.5,bright=.88,env={0,0,.1,1,.45,.75,1,0}}},
  fall={len=.95,{'throat',hz={0,260,.08,335,.35,265,.75,150,1,95},mouth={0,'a',.45,'a',.8,'h',1,'u'},rough={0,.06,1,.3},breath={0,.12,.6,.25,1,.8},bright=.8,shake={5.5,{0,0,.3,.01,1,.04}},env=cry}}}
V.woman={size=2,step='step',
  call={rate=16000,len=.4,{'throat',hz={0,320,.2,480,.65,430,1,280},mouth={0,'h',.2,'e',.6,'e',1,'i'},long=.86,rough=.08,breath={0,.7,.15,.12,1,.3},open=.55,bright=.85,env={0,0,.12,1,.7,.7,1,0}}},
  hurt={len=.23,{'throat',hz={0,330,.25,350,1,205},mouth={0,'h',.5,'a',1,'h'},long=.86,rough=.12,breath=.25,env=cry}},
  blow={rate=16000,len=.28,{'throat',hz={0,300,.3,470,1,310},mouth={0,'h',.3,'a',1,'e'},long=.86,rough=.1,breath={0,.6,.25,.12,1,.4},open=.55,bright=.85,env={0,0,.12,.8,.35,1,1,0}}},
  fall={len=.8,{'throat',hz={0,400,.1,510,.5,340,1,170},mouth={0,'a',.5,'h',1,'o'},long=.86,rough={0,.08,1,.25},breath={0,.15,1,.5},shake={6,{0,0,1,.03}},env=cry}}}
-- The voice of the hero: a low one and a high one. G.cry in game.lua plays these parts. blow and hurt have two sounds each, roll is a breath,
-- and low is the hard breath of a hero with little health. They are quieter than the voices of others, because the player hears them often.
V.hero_low={size=2,loud=.56,hero=true,
  blow={rate=16000,len=.27,{'throat',hz={0,140,.18,196,.5,172,1,108},mouth={0,'h',.2,'a',.65,'a',1,'h'},long=1.03,rough=.16,half=.1,breath={0,.9,.2,.18,.6,.3,1,.8},open=.5,bright=.86,env={0,0,.12,1,.45,.7,1,0}}},
  blow2={rate=16000,len=.24,{'throat',hz={0,120,.2,168,.6,150,1,104},mouth={0,'h',.25,'o',.6,'u',1,'m'},long=1.05,rough=.2,half=.12,breath={0,.8,.25,.2,1,.7},open=.5,bright=.88,env={0,0,.15,1,.5,.65,1,0}}},
  hurt={rate=16000,len=.3,{'throat',hz={0,172,.12,232,.4,184,1,104},mouth={0,'h',.15,'a',.5,'o',1,'m'},long=1.02,rough=.24,half=.12,breath={0,.6,.15,.15,1,.6},open=.5,bright=.88,env={0,0,.06,1,.4,.65,1,0}}},
  hurt2={rate=16000,len=.26,{'throat',hz={0,150,.15,206,.5,190,1,120},mouth={0,'m',.2,'e',.7,'e',1,'h'},long=1.02,rough=.3,half=.15,breath={0,.3,.3,.25,1,.8},open=.45,bright=.9,env={0,0,.1,1,.5,.7,1,0}}},
  roll={rate=16000,len=.24,loud=.92,{'air',hz={0,820,.35,1500,1,700},wide=1.1,env={0,0,.25,1,.6,.6,1,0}},{'throat',vol=.45,hz={0,118,.4,142,1,98},mouth={0,'h',1,'u'},long=1.05,rough=.2,breath=.6,bright=.8,env={0,0,.3,1,1,0}}},
  fall={len=.95,loud=1.35,{'throat',hz={0,206,.1,258,.35,204,.75,122,1,78},mouth={0,'a',.4,'o',.8,'h',1,'u'},long=1.03,rough={0,.1,1,.35},breath={0,.15,.6,.3,1,.9},bright=.82,shake={5,{0,0,.3,.012,1,.04}},env=cry}},
  low={len=1.15,loud=.92,{'air',len=.42,hz={0,900,.5,1700,1,1300},wide=.9,env={0,0,.55,1,1,0}},{'air',at=.5,len=.65,hz={0,1300,.3,1000,1,520},wide=1,env={0,0,.2,1,.5,.6,1,0}},{'throat',at=.52,len=.5,vol=.5,hz={0,116,.3,128,1,84},mouth={0,'h',.4,'a',1,'h'},long=1.04,rough=.35,breath=.7,bright=.7,env={0,0,.2,1,1,0}}}}
V.hero_high={size=2,loud=.56,hero=true,
  blow={rate=16000,len=.25,{'throat',hz={0,262,.25,372,.6,330,1,232},mouth={0,'h',.22,'a',.65,'a',1,'h'},long=.87,rough=.09,breath={0,.8,.2,.14,.6,.25,1,.7},open=.56,bright=.85,env={0,0,.13,1,.45,.7,1,0}}},
  blow2={rate=16000,len=.22,{'throat',hz={0,240,.25,322,.6,300,1,226},mouth={0,'h',.25,'e',.7,'i',1,'h'},long=.87,rough=.1,breath={0,.8,.25,.16,1,.7},open=.56,bright=.86,env={0,0,.15,1,.5,.65,1,0}}},
  hurt={rate=16000,len=.27,{'throat',hz={0,330,.14,425,.45,350,1,214},mouth={0,'h',.15,'a',.55,'a',1,'h'},long=.86,rough=.13,breath={0,.5,.15,.13,1,.6},open=.55,bright=.86,env={0,0,.07,1,.4,.65,1,0}}},
  hurt2={rate=16000,len=.24,{'throat',hz={0,290,.2,372,.55,345,1,240},mouth={0,'m',.2,'e',.7,'e',1,'h'},long=.87,rough=.16,half=.06,breath={0,.3,.3,.2,1,.7},open=.5,bright=.87,env={0,0,.1,1,.5,.7,1,0}}},
  roll={rate=16000,len=.22,loud=.92,{'air',hz={0,1150,.35,2100,1,950},wide=1.1,env={0,0,.25,1,.6,.6,1,0}},{'throat',vol=.4,hz={0,222,.4,262,1,190},mouth={0,'h',1,'e'},long=.87,rough=.12,breath=.6,bright=.8,env={0,0,.3,1,1,0}}},
  fall={len=.85,loud=1.35,{'throat',hz={0,372,.1,462,.4,350,.75,226,1,160},mouth={0,'a',.45,'a',.8,'h',1,'o'},long=.86,rough={0,.07,1,.25},breath={0,.13,.6,.25,1,.8},bright=.82,shake={5.5,{0,0,.3,.012,1,.035}},env=cry}},
  low={len=1.05,loud=.92,{'air',len=.38,hz={0,1250,.5,2300,1,1800},wide=.9,env={0,0,.55,1,1,0}},{'air',at=.45,len=.6,hz={0,1800,.3,1400,1,760},wide=1,env={0,0,.2,1,.5,.6,1,0}},{'throat',at=.47,len=.45,vol=.45,hz={0,216,.3,236,1,168},mouth={0,'h',.4,'e',1,'h'},long=.87,rough=.22,breath=.7,bright=.7,env={0,0,.2,1,1,0}}}}
-- A hoarse shout with a hard start.
V.orc={size=2,loud=1.05,step='step',
  call={len=.88,{'air',vol=.45,len=.09,hz={0,1000,1,1700},wide=1},{'throat',at=.03,len=.85,hz={0,60,.18,104,.6,92,1,54},mouth={0,'u',.16,'a',.7,'a',1,'o'},long=1.35,rough={0,.5,.3,.35,1,.5},half=.4,breath=.45,flutter={25,{0,.7,.2,.3,1,.5}},drive=2.6,env=roar}},
  hurt={len=.28,{'throat',hz={0,124,.25,110,1,66},mouth={0,'h',.6,'o',1,'u'},long=1.35,rough=.4,half=.3,breath=.4,drive=2.2,env=cry}},
  blow={len=.48,{'air',vol=.5,len=.12,hz={0,800,1,1600},wide=1},{'throat',at=.04,len=.44,hz={0,70,.45,136,1,76},mouth={0,'h',.4,'a',1,'h'},long=1.35,rough=.4,half=.35,breath=.55,drive=2.6,env={0,0,.2,.7,.5,1,1,0}}},
  fall={len=1,{'throat',hz={0,126,.12,116,.6,68,1,40},mouth={0,'a',.4,'o',1,'u'},long=1.35,rough={0,.35,1,.6},half=.35,breath=.6,flutter={{0,22,1,11},{0,.1,.45,.6,1,.9}},drive=2.2,env=cry}}}
-- A very deep man who bellows. One hears each beat of the throat, and the mouth opens and closes slowly.
V.giant={size=3,loud=1.25,step='step_heavy',
  call={rate=8000,len=1.35,tail=.25,{'throat',hz={0,38,.2,58,.6,52,1,34},mouth={0,'u',.22,'u',.42,'a',.6,'a',.85,'o',1,'u'},long=1.9,damp=.9,open=.5,bright=.5,rough=.12,half=.12,breath=.12,shake={4,.02},drive=2,env={0,0,.1,.8,.4,1,.7,.85,1,0}}},
  hurt={len=.42,{'throat',hz={0,68,.25,76,1,42},mouth={0,'h',.4,'a',1,'o'},long=1.9,damp=.9,open=.5,bright=.5,rough=.2,half=.15,breath=.25,drive=2,env=cry}},
  blow={len=.7,{'throat',hz={0,40,.6,72,1,40},mouth={0,'m',.3,'u',.62,'a',1,'o'},long=1.9,damp=.9,open=.5,bright=.5,rough=.2,half=.2,breath=.25,drive=2.2,env=rise}},
  fall={rate=8000,len=1.45,{'throat',hz={0,72,.12,64,.6,42,1,25},mouth={0,'a',.35,'o',.7,'u',1,'m'},long=1.9,damp=.9,open=.5,bright=.5,rough={0,.15,1,.4},half=.2,breath=.3,flutter={{0,14,1,8},{0,0,1,.7}},drive=2,env=cry}}}
-- Two voices that are nearly the same, so they beat slowly, and the wind that follows them.
V.ghost={size=2,
  call={rate=8000,len=1.5,tail=.4,wet=.9,{'throat',tones={1,.3,.08,0},hz={0,290,.35,640,.6,600,1,250},shake={4.2,.035},bright=.2,breath=.05,env={0,0,.3,1,.7,.8,1,0}},{'throat',vol=.7,tones={1,.35,.1,0},hz={0,293,.35,648,.6,611,1,249},shake={3.4,.04},bright=.2,env={0,0,.35,1,.7,.7,1,0}},{'air',vol=.55,hz={0,580,.35,1300,.6,1210,1,500},wide=.2,env={0,0,.3,1,1,0}}},
  hurt={len=.36,tail=.15,wet=.7,{'throat',tones={1,.6,.3,.15},hz={0,760,.2,1340,1,600},shake={11,.05},bright=.6,breath=.15,env=cry},{'air',vol=.6,hz={0,1500,.2,2700,1,1200},wide=.3,env=cry}},
  blow={len=.6,tail=.2,wet=.7,{'throat',tones={1,.5,.2,.1},hz={0,240,.7,900,1,640},shake={6,.04},bright=.4,breath=.08,env={0,0,.7,1,1,0}},{'air',vol=.8,hz={0,480,.7,2300,1,900},wide=.35,env={0,0,.7,1,1,0}}},
  fall={rate=8000,len=1.35,tail=.35,wet=.9,{'throat',tones={1,.35,.1,0},hz={0,680,.1,760,.5,420,1,120},shake={5,{0,.02,1,.1}},bright=.2,breath=.04,env=cry},{'air',vol=.6,hz={0,1500,.5,860,1,240},wide=.25,env={0,0,.3,.6,.7,1,1,0}}}}
-- Hollow bones that rattle in groups, with a dry noise around them. The jaw closes at the end of the call.
V.bone={size=2,loud=.8,step='step_bone',
  call={rate=16000,len=.8,{'knock',len=.72,rate={0,20,.3,30,.45,14,.6,32,1,22},hz={420,900},fall=.003,over=dry,snap=2.5,loose=.9,env={0,.8,.3,1,.42,.3,.55,.4,.7,1,1,.6}},{'knock',at=.7,len=.1,count=1,hz={360,380},fall=.005,over=dry,snap=2.5,vol=1.2},{'air',len=.72,vol=.3,hz=1200,wide=1.6,grit={60,.95},env={0,.8,.3,1,.42,.2,.55,.3,.7,1,1,.3}}},
  hurt={rate=16000,len=.24,{'knock',count=5,rate=28,hz={420,820},fall=.003,over=dry,snap=2.5,loose=.9,env={0,1,1,.4}},{'air',vol=.35,hz={0,1500,1,900},wide=1.6,grit={60,.95},env={0,1,1,0}}},
  blow={rate=16000,len=.45,{'knock',rate={0,12,1,38},hz={420,820},tune={0,.8,1,1.2},fall=.003,over=dry,snap=2.5,loose=.8,env={0,.35,.8,1,1,.2}},{'air',vol=.3,hz=1300,wide=1.6,grit={60,.95},env={0,.35,.8,1,1,0}}},
  fall={rate=16000,len=.95,{'knock',rate={0,46,.3,20,1,5},hz={380,900},tune={0,1.2,1,.7},fall=.0035,over=dry,snap=2.5,loose=.9,env={0,1,1,.4}},{'air',vol=.35,hz={0,1600,1,800},wide=1.6,grit={60,.95},env={0,1,.4,.6,1,0}}}}
-- Stones that grind on each other and break. rock is one stone that falls, and grain a small one between two large ones.
local rock,grain={1,1,1.73,.7,2.9,.4},{1,1,1.6,.8,2.3,.7,3.7,.6,5.3,.5}
V.stone={size=3,step='step_stone',wing='wing_large',
  call={len=1.1,{'air',hz={0,500,.4,1100,.7,850,1,420},wide=1.8,grit={240,.85},flutter={6,{0,.3,1,.5}},env={0,0,.15,.8,.5,1,1,0}},{'air',vol=.7,hz={0,260,.5,420,1,200},wide=1,grit={45,.9}},{'air',vol=.1,pass='low',hz=80,grit={18,.6}},{'knock',vol=.3,rate=5,hz={200,420},fall=.006,over=grain,snap=2,loose=.9}},
  hurt={len=.34,{'knock',count=1,hz={130,150},fall=.012,over=grain,snap=4},{'air',vol=.9,len=.2,hz={0,1700,1,500},wide=1.8,grit={420,.8},env={0,0,.02,1,.25,.45,1,0}},{'knock',at=.07,len=.27,vol=.4,rate={0,30,1,10},hz={380,900},fall=.004,over=grain,snap=2.5,loose=1,env={0,1,1,.3}}},
  blow={len=.68,{'air',hz={0,420,.75,1500,1,700},wide=1.8,grit={240,.85},env={0,0,.75,1,1,0}},{'air',vol=.8,hz={0,180,.75,620,1,300},wide=1,grit={75,.9},env={0,0,.75,1,1,0}},{'knock',vol=.4,rate={0,6,1,24},hz={300,900},fall=.007,over=grain,snap=1.6}},
  fall={len=1.25,{'knock',rate={0,26,1,5},hz={130,520},fall=.012,over=grain,snap=2.4,loose=.9,env={0,1,1,.4}},{'air',vol=.9,hz={0,900,.3,420,1,150},wide=1.6,grit={120,.85},env={0,0,.04,1,.4,.6,1,0}}}}
-- A trunk that creaks, twigs that break, and leaves. A creak is a row of quick hits on one plank, and their number in a second is its pitch.
local plank,trunk={1,1,1.93,1,3.1,1,4.6,.9,6.9,.7,9.4,.5},{360,830,1650,2700,3900}
V.wood={size=3,step='step_wood',
  call={rate=16000,len=1.2,{'knock',rate={0,18,.2,34,.42,88,.55,52,.78,120,1,24},hz={540,540},fall=.004,over=plank,snap=1.6,loose=.1,env={0,0,.08,.7,.42,1,.55,.6,.78,1,1,0}},{'air',vol=.25,hz=3600,wide=1.2,grit={70,.95}}},
  hurt={rate=16000,len=.26,{'knock',count=2,rate=16,hz={700,1100},fall=.0035,over=plank,snap=3,loose=.6,env={0,1,1,.6}},{'knock',vol=.5,at=.05,len=.2,rate={0,120,1,45},hz={900,900},fall=.003,over=plank,snap=1,loose=.15,env={0,0,.2,1,1,0}}},
  blow={rate=16000,len=.6,{'knock',rate={0,18,.5,60,.75,130,1,50},hz={540,540},fall=.004,over=plank,snap=2,loose=.12,env={0,0,.5,.8,.7,1,1,0}},{'air',vol=.35,hz={0,900,.7,3600,1,1800},wide=1.2,grit={80,.8},env={0,0,.7,1,1,0}}},
  fall={len=1.25,{'knock',rate={0,8,.35,26,.5,14,1,6},hz={480,1500},fall=.009,over={1,1,1.9,.7,3.3,.5},snap=2.2,loose=.8,env={0,.6,.35,1,1,.3}},{'knock',vol=.5,rate={0,130,.45,56,1,12},hz={520,520},fall=.005,over=plank,snap=1.2,loose=.15,env={0,0,.1,1,1,0}},{'air',at=.5,len=.75,vol=.7,hz={0,2800,1,800},wide=1.3,grit={60,.8},env={0,0,.15,1,1,0}}}}
-- Two throats, one octave apart, that swell and break off. The echo stays.
V.daemon={size=4,loud=1.25,step='step_heavy',wing='wing_large',
  call={rate=8000,len=1.15,tail=.5,wet=.9,{'throat',hz={0,104,.6,140,.85,147,1,98},mouth={0,'m',.35,'o',.8,'a',1,'o'},long=1.3,damp=.9,bright=.8,rough=.1,half=.15,breath=.12,shake={6,.015},drive=2.4,env={0,0,.35,.4,.82,1,.93,.8,1,0}},{'throat',vol=.9,hz={0,51.5,.6,69.5,.85,73,1,48.5},mouth={0,'u',.4,'o',.8,'a',1,'o'},long=1.9,rough=.12,breath=.15,shake={4.6,.02},drive=2.4,env={0,0,.35,.5,.82,1,.93,.8,1,0}}},
  hurt={len=.38,tail=.15,wet=.8,{'throat',hz={0,150,.25,186,1,104},mouth={0,'o',.3,'a',1,'o'},long=1.3,damp=.9,bright=.8,rough=.2,half=.2,breath=.2,drive=2.4,env=cry},{'throat',at=.02,vol=.8,hz={0,74,.25,92,1,51},mouth={0,'o'},long=1.9,rough=.2,env=cry}},
  blow={len=.7,tail=.25,wet=.8,{'throat',hz={0,92,.75,176,1,110},mouth={0,'u',.5,'o',.8,'a',1,'o'},long=1.3,damp=.9,bright=.8,rough=.15,half=.2,breath=.2,shake={7,.015},drive=2.6,env={0,0,.3,.35,.75,1,.9,.8,1,0}},{'throat',vol=.9,hz={0,45.5,.75,87,1,54},mouth={0,'u',.6,'a',1,'o'},long=1.9,rough=.2,drive=2.4,env={0,0,.3,.45,.75,1,.9,.8,1,0}}},
  fall={rate=8000,len=1.3,tail=.4,wet=.9,{'throat',hz={0,176,.12,164,.6,92,1,46},mouth={0,'a',.4,'o',1,'u'},long=1.3,damp=.9,bright=.8,rough={0,.15,1,.45},half=.25,breath=.25,shake={6,{0,.01,1,.05}},drive=2.4,env=cry},{'throat',at=.03,vol=.8,hz={0,87,.12,81,.6,45.5,1,23},mouth={0,'o',1,'u'},long=1.9,rough=.25,drive=2,env=cry}}}
-- A rasp in a tight throat, with a roar one octave below it.
V.drake={size=4,loud=1.15,step='step_claw',wing='wing_large',
  call={rate=16000,len=1,tail=.1,{'throat',hz={0,88,.18,172,.6,150,1,76},mouth={0,'o',.22,'a',.7,'a',1,'o'},long=1.4,open=.45,bright=.85,rough=.55,half=.35,breath=1,flutter={47,.7},drive=2.4,env=roar},{'throat',vol=.7,hz={0,44,.18,86,.6,75,1,38},mouth={0,'u',.22,'a',.7,'o',1,'u'},long=2,open=.5,rough=.35,half=.2,breath=.4,flutter={23,.35},drive=2.4,env=roar},{'air',vol=.45,hz={0,1300,.3,2900,1,1200},wide=.7,flutter={47,.75},env=roar}},
  hurt={rate=16000,len=.34,{'throat',hz={0,190,.25,280,1,150},mouth={0,'e',.4,'a',1,'o'},long=1.3,open=.45,bright=.85,rough=.5,breath=.8,flutter={52,.5},drive=2.2,env=cry}},
  blow={rate=16000,len=.62,{'throat',hz={0,84,.65,194,1,116},mouth={0,'o',.5,'a',.8,'e',1,'o'},long=1.4,open=.45,bright=.85,rough=.55,half=.35,breath=1,flutter={49,.7},drive=2.4,env=rise},{'throat',vol=.7,hz={0,42,.65,97,1,58},mouth={0,'u',.5,'a',1,'o'},long=2,open=.5,rough=.35,half=.2,breath=.4,flutter={24,.35},drive=2.4,env=rise},{'air',vol=.5,hz={0,900,.7,3100,1,1600},wide=.7,flutter={49,.7},env=rise}},
  fall={len=1.1,{'throat',hz={0,250,.1,228,.5,132,1,60},mouth={0,'e',.4,'a',1,'o'},long=1.35,open=.45,bright=.85,rough=.6,half=.3,breath=.9,flutter={{0,46,1,20},{0,.4,1,.95}},drive=2.2,env=cry},{'air',vol=.45,hz={0,3000,1,900},wide=.7,flutter={{0,46,1,20},{0,.5,1,.95}},env=cry}}}
-- A deep roar with a scream above it, a rumble below and the echo of a valley.
V.dragon={size=5,loud=1.5,step='step_giant',wing='wing_large',
  call={len=2,tail=.45,far=40,{'throat',hz={0,36,.12,52,.3,74,.6,64,1,30},mouth={0,'m',.1,'o',.28,'a',.62,'o',1,'u'},long=1.95,open=.5,rough={0,.3,.3,.45,1,.5},half=.4,breath={0,.3,.3,.7,1,.5},flutter={{0,15,.3,21,1,11},{0,.7,.25,.3,.7,.4,1,.8}},drive=2.8,env={0,0,.1,.5,.28,1,.65,.85,1,0}},{'throat',at=.25,len=1.35,vol=.5,hz={0,210,.18,420,.5,350,1,150},mouth={0,'o',.2,'a',1,'o'},long=1.35,open=.45,bright=.85,rough=.6,half=.3,breath=1,flutter={43,.55},drive=2.2,env=roar},{'air',at=.15,vol=.3,hz={0,500,.25,1900,1,420},wide=.9,flutter={21,.3},env=roar},{'air',vol=.07,pass='low',hz=75,grit={16,.5}}},
  hurt={len=.58,tail=.1,{'throat',hz={0,68,.2,96,1,52},mouth={0,'o',.25,'a',1,'o'},long=1.95,rough=.5,half=.4,breath=.7,drive=2.8,env=cry},{'throat',vol=.6,hz={0,300,.2,460,1,220},mouth={0,'a',1,'o'},long=1.35,open=.45,rough=.6,breath=1,flutter={44,.5},env=cry}},
  blow={len=1.05,tail=.2,{'throat',hz={0,40,.6,84,1,46},mouth={0,'u',.5,'a',1,'o'},long=1.95,rough=.5,half=.4,breath=.8,flutter={22,.4},drive=2.8,env=rise},{'throat',at=.35,len=.7,vol=.45,hz={0,190,.4,400,1,220},mouth={0,'o',.4,'a',1,'o'},long=1.35,open=.45,bright=.85,rough=.6,breath=1,flutter={43,.5},env=roar},{'air',vol=.5,hz={0,400,.65,2400,1,700},wide=.9,flutter={22,.4},env=rise}},
  fall={rate=8000,len=2,tail=.35,{'throat',hz={0,92,.08,82,.45,52,1,24},mouth={0,'a',.35,'o',1,'m'},long=1.95,rough={0,.4,1,.6},half=.4,breath=.7,flutter={{0,20,1,8},{0,.2,1,.85}},drive=2.6,env={0,0,.03,1,.5,.75,1,0}},{'throat',len=1.1,vol=.55,hz={0,440,.1,400,1,130},mouth={0,'a',1,'o'},long=1.35,open=.45,rough=.6,breath=1,flutter={40,.6},env=cry},{'air',vol=.35,hz={0,1200,1,200},wide=.9,flutter={17,.5}}}}
-- A deep song as from a hollow pipe, and the hiss of a long body.
V.wyrm={size=5,loud=1.3,
  call={rate=8000,len=1.75,tail=.45,wet=.8,far=34,{'throat',tones={1,.9,.7,.5},hz={0,62,.2,128,.42,96,.62,168,1,52},mouth={0,'u',.2,'o',.42,'u',.64,'a',1,'u'},long=1.7,damp=1.2,bright=.5,rough=.12,half=.1,breath=.1,shake={3.1,.03},drive=2.6,env={0,0,.16,.9,.42,.55,.62,1,1,0}},{'air',vol=.5,hz={0,900,.2,2300,.42,1300,.62,3000,1,800},wide=.4,flutter={11,.35},env={0,0,.2,.8,.42,.4,.62,1,1,0}}},
  hurt={len=.5,tail=.1,{'throat',tones={1,.9,.7,.5},hz={0,130,.25,214,1,96},mouth={0,'o',.3,'a',1,'u'},long=1.7,damp=1.2,bright=.5,rough=.3,half=.2,breath=.25,drive=2.6,env=cry},{'air',vol=.7,hz={0,1500,.2,3200,1,900},wide=.45,env=cry}},
  blow={len=1,tail=.15,{'throat',tones={1,.9,.7,.5},hz={0,58,.65,176,1,84},mouth={0,'u',.6,'a',1,'o'},long=1.7,damp=1.2,bright=.5,rough=.25,half=.2,breath=.2,drive=2.6,env=rise},{'air',vol=.8,hz={0,700,.65,3400,1,1200},wide=.45,flutter={13,.3},env=rise}},
  fall={rate=8000,len=1.7,tail=.4,wet=.8,{'throat',tones={1,.9,.7,.5},hz={0,190,.1,172,.55,88,1,38},mouth={0,'a',.4,'o',1,'u'},long=1.7,damp=1.2,bright=.5,rough={0,.2,1,.4},half=.2,breath=.2,shake={2.6,{0,.02,1,.08}},drive=2.6,env=cry},{'air',vol=.5,hz={0,2600,1,260},wide=.45,flutter={{0,12,1,5},.5},env=cry}}}
-- Glass that rings, cracks and breaks.
local glass={1,1,2.76,.4,5.4,.15}
V.wisp={size=2,loud=.65,
  call={rate=16000,len=.72,{'knock',count=4,rate=9.5,loose=.12,hz={1175,1175},tune={0,1,.12,1,.13,1.26,.26,1.26,.27,1.5,.4,1.5,.41,2,1,2},fall=.13,over=glass}},
  hurt={rate=16000,len=.26,{'knock',rate=52,hz={2300,5200},fall=.025,over={1,1,2.3,.4},snap=.4,env={0,1,1,.2}}},
  blow={rate=16000,len=.46,{'throat',tones={1,.15,.25,0},hz={0,780,.8,2450,1,2600},bright=0,shake={9,.02},env={0,0,.75,1,1,0}},{'knock',at=.3,len=.16,count=2,rate=15,hz={2350,2350},tune={0,1,.4,1,.41,1.26},fall=.045,over=glass}},
  fall={rate=16000,len=.75,{'knock',rate={0,75,.35,30,1,6},hz={1800,5200},tune={0,1.2,1,.6},fall=.05,over=glass,snap=.3,env={0,1,1,.3}}}}
-- The dead who still have flesh. The breath goes out over a throat that only cracks, and water stands in it.
V.dead={size=2,step='step',
  call={rate=8000,len=1.15,{'throat',hz={0,30,.3,43,.7,38,1,22},open=.16,mouth={0,'m',.3,'h',.7,'o',1,'m'},long=1.2,damp=.9,rough=.5,breath=.05,drive=1.5,env={0,0,.2,1,.7,.8,1,0}},{'air',vol=.75,hz={0,420,.35,820,1,380},wide=.35,flutter={{0,6,1,11},{0,.2,1,.6}},env={0,0,.3,1,.7,.8,1,0}},{'knock',vol=.4,rate=12,hz={240,620},bend=1.8,fall=.022,loose=.8}},
  hurt={len=.34,{'throat',hz={0,64,.3,56,1,34},open=.2,mouth={0,'h',1,'o'},long=1.2,damp=.9,rough=.5,breath=.1,drive=1.5,env=cry},{'air',vol=.9,hz={0,1200,1,500},wide=.5,env=cry}},
  blow={len=.55,{'throat',hz={0,32,.6,66,1,40},open=.2,mouth={0,'o',.6,'a',1,'o'},long=1.2,damp=.9,rough=.5,breath=.1,drive=1.5,env=rise},{'air',vol=.9,hz={0,400,.65,1300,1,500},wide=.45,env=rise}},
  fall={rate=8000,len=1.2,{'throat',hz={0,58,.15,46,.6,24,1,9},open=.16,mouth={0,'h',.4,'o',1,'m'},long=1.2,damp=.9,rough=.5,breath=.05,drive=1.5,env={0,0,.05,1,.7,.7,1,0}},{'air',vol=.8,hz={0,1100,1,260},wide=.4,env=cry},{'knock',at=.4,vol=.5,rate={0,16,1,6},hz={220,560},bend=1.8,fall=.025,loose=.8}}}
-- Farm and forest. A family without the part blow uses hurt.
V.sheep={size=2,loud=.7,step='hoof',
  call={len=.72,{'throat',hz={0,182,.15,214,.7,200,1,160},mouth={0,'m',.12,'e',.4,'a',1,'e'},long=1.05,bright=.85,rough=.1,breath=.15,shake={9,{0,0,.2,.05,1,.07}},flutter={9,{0,0,.2,.5,1,.75}},env={0,0,.08,.7,.2,1,.75,.8,1,0}}},
  hurt={len=.26,{'throat',hz={0,230,.25,300,1,200},mouth={0,'e',.4,'a',1,'e'},long=1.05,bright=.85,rough=.15,breath=.2,shake={11,.05},env=cry}},
  fall={len=.65,{'throat',hz={0,260,.15,270,1,120},mouth={0,'a',1,'o'},long=1.05,bright=.85,rough=.2,breath=.3,shake={8,.07},flutter={8,.6},env=cry}}}
V.ox={size=3,loud=.9,step='hoof',
  call={len=1.15,{'throat',hz={0,92,.12,108,.65,113,1,94},mouth={0,'m',.15,'o',.45,'a',.85,'o',1,'m'},long=1.05,open=.45,bright=.97,rough=.12,breath=.22,env={0,0,.1,.8,.5,1,.85,.7,1,0}}},
  hurt={len=.4,{'throat',hz={0,130,.3,165,1,104},mouth={0,'o',.4,'a',1,'o'},long=1.05,open=.45,bright=.97,rough=.2,breath=.2,env=cry}},
  fall={len=1,{'throat',hz={0,146,.12,150,.6,96,1,58},mouth={0,'a',.4,'o',1,'m'},long=1.05,open=.45,bright=.97,rough={0,.15,1,.4},breath=.3,env=cry}}}
-- A long hoarse groan.
V.stag={size=3,step='hoof',
  call={rate=8000,len=1.5,tail=.2,{'throat',hz={0,120,.15,190,.5,240,.75,205,1,120},mouth={0,'u',.2,'o',.55,'a',.8,'o',1,'u'},long=1.45,open=.5,bright=.8,rough={0,.35,.5,.45,1,.6},half=.3,breath={0,.5,.5,.8,1,.7},flutter={21,{0,.45,.5,.25,1,.6}},drive=2.2,env={0,0,.1,.7,.45,1,.8,.7,1,0}}},
  hurt={len=.3,{'throat',hz={0,210,.25,290,1,170},mouth={0,'e',.4,'a',1,'o'},long=1.2,rough=.25,breath=.3,env=cry}},
  blow={len=.5,{'throat',hz={0,84,.6,152,1,96},mouth={0,'u',.6,'a',1,'o'},long=1.3,rough=.4,half=.25,breath=.6,flutter={19,.4},drive=1.8,env=rise}},
  fall={len=.95,{'throat',hz={0,190,.12,180,1,60},mouth={0,'a',.5,'o',1,'m'},long=1.3,rough={0,.2,1,.5},half=.2,breath=.5,env=cry}}}
V.hen={size=1,loud=.6,
  call={rate=16000,len=.62,{'throat',hz={0,520,.08,440,.2,500,.28,430,.42,480,.6,860,.8,980,1,620},mouth={0,'h',.4,'h',.6,'e',1,'a'},long=.62,bright=.85,rough=.15,breath=.2,env={0,0,.02,1,.09,0,.18,0,.2,1,.28,0,.38,0,.42,.9,.65,1,1,0}}},
  hurt={rate=16000,len=.2,{'throat',hz={0,880,.3,1300,1,760},mouth={0,'e'},long=.62,bright=.85,rough=.3,breath=.3,env=cry}},
  fall={rate=16000,len=.45,{'throat',hz={0,1200,.2,1050,1,420},mouth={0,'e',1,'h'},long=.62,bright=.85,rough=.3,breath=.35,shake={14,.08},flutter={14,.6},env=cry}}}
V.rat={size=2,loud=.45,step='step_paw',wing='wing_small',shy=true,
  call={rate=16000,len=.3,{'throat',tones={1,.3,0,0},hz={0,2700,.12,3600,.3,2900,.4,2900,.5,3900,.7,3000,1,2600},bright=0,rough=.1,breath=.05,env={0,0,.06,1,.3,0,.42,0,.46,1,.7,.6,1,0}}},
  hurt={rate=16000,len=.12,{'throat',tones={1,.4,0,0},hz={0,3000,.3,4000,1,2800},bright=0,rough=.2,breath=.1,env=cry}},
  fall={rate=16000,len=.32,{'throat',tones={1,.4,0,0},hz={0,4000,.2,3700,1,1900},bright=0,rough=.2,breath=.1,shake={18,.06},env=cry}}}

-- Bodies ---------------------------------------------------------------------
-- These families have no size and no voice. The first sound of a step is a thump, and the rest tells what the foot is made of.
V.step={
  paw={len=.09,loud=.15,{'air',hz={0,800,1,260},wide=1.4,env={0,0,.12,1,1,0}},{'knock',vol=.6,count=1,hz={120,130},fall=.016}},
  claw={size=4,len=.24,loud=.7,{'knock',count=1,hz={86,92},bend=.6,fall=.045,over={1,1,2.2,.6,3.7,.3},snap=.4},{'knock',at=.015,vol=.85,count=4,rate=46,loose=.6,hz={900,1600},fall=.003,over=dry,snap=2,env={0,1,1,.5}},{'air',vol=.6,hz={0,820,1,260},wide=1.2,env={0,0,.05,1,.4,.35,1,0}}},
  heavy={size=3,len=.32,loud=.75,{'knock',count=1,hz={74,78},bend=.55,fall=.06,over={1,1,2.2,.6,3.7,.3},snap=.6},{'air',vol=.7,hz={0,620,1,150},wide=1.2,env={0,0,.04,1,.3,.35,1,0}}},
  giant={size=5,len=.62,tail=.15,loud=1.15,{'knock',count=1,hz={52,56},bend=.55,fall=.11,over={1,1,2.1,.7,3.4,.4},snap=.8},{'air',vol=.8,hz={0,480,.4,200,1,90},wide=1.1,grit={60,.6},env={0,0,.03,1,.3,.45,1,0}},{'knock',at=.12,vol=.25,rate={0,30,1,9},hz={300,1100},fall=.004,over=grain,snap=2,loose=.9,env={0,1,1,.2}}},
  stone={size=3,len=.26,loud=.6,{'knock',count=1,hz={170,210},fall=.012,over=grain,snap=2.5},{'air',vol=.7,hz={0,700,1,260},wide=1,grit={70,.85},env={0,0,.06,1,1,0}}},
  bone={rate=16000,len=.08,loud=.22,{'knock',count=2,rate=34,hz={700,1300},fall=.003,over=dry,snap=2}},
  bug={rate=16000,len=.1,loud=.16,{'knock',count=4,rate=52,hz={2000,3600},fall=.003,snap=.6,loose=.8}},
  slime={len=.17,loud=.3,{'air',hz={0,300,.4,1300,1,500},wide=.7,env={0,0,.2,1,1,0}},{'knock',at=.07,vol=.8,count=1,hz={330,380},bend=1.9,fall=.025}},
  slide={rate=16000,len=.24,loud=.16,{'air',hz={0,2400,.5,3600,1,2200},wide=.9,flutter={26,.5},env={0,0,.35,1,1,0}}},
  wood={size=3,len=.26,loud=.6,{'knock',count=1,hz={180,210},fall=.022,over={1,1,2.1,.7,3.6,.4},snap=.8},{'throat',at=.03,vol=.5,hz={0,62,1,34},open=.1,mouth={0,trunk},damp=.45,bright=.6,rough=.4}}}
-- One beat of a wing: skin on fingers, feathers, and the small wings of a bat.
V.wing={
  large={len=.44,loud=.75,{'air',hz={0,170,.35,560,1,150},wide=1.1,env={0,0,.3,1,.55,.45,1,0}},{'air',vol=.5,hz={0,900,.35,1900,1,700},wide=.8,flutter={27,.6},env={0,0,.32,1,.5,.3,1,0}}},
  soft={len=.2,loud=.3,{'air',hz={0,480,.4,1300,1,500},wide=1,env={0,0,.35,1,1,0}}},
  small={rate=16000,len=.08,loud=.14,{'air',hz={0,900,.4,2300,1,1000},wide=1,env={0,0,.35,1,1,0}}}}
-- A blade that burns and a blade of ice, in addition to the sound of the swing.
V.blade={
  fire={rate=16000,len=.42,loud=.8,{'air',hz={0,320,.35,1000,1,260},wide=1.1,flutter={31,.45},env={0,0,.25,1,.6,.5,1,0}},{'air',vol=.45,hz={0,2400,.35,4200,1,2000},wide=.9,grit={140,.9},env={0,0,.25,1,1,0}},{'knock',vol=.35,rate={0,30,1,12},hz={1400,3800},fall=.003,snap=1.2,env={0,.2,.3,1,1,.3}}},
  frost={rate=16000,len=.4,loud=.6,{'air',hz={0,1800,.35,4600,1,2600},wide=.7,env={0,0,.25,1,1,0}},{'knock',vol=.5,rate={0,34,1,14},hz={2300,4600},fall=.03,over=glass,env={0,.2,.35,1,1,.2}}}}
-- Water in a cave: a drop on wet stone, and a drop into deep water. The pitch of a drop rises while its hollow closes.
V.cave={
  drip={rate=16000,len=.2,loud=.34,{'knock',count=1,hz={1050,1100},bend=2.1,fall=.022,over={1,1,2.3,.25}},{'knock',at=.055,vol=.35,count=1,hz={2300,2400},bend=1.3,fall=.012}},
  plop={len=.24,loud=.34,{'knock',count=1,hz={430,450},bend=2.4,fall=.032},{'air',vol=.25,hz={0,1500,1,700},wide=1,env={0,0,.08,1,.4,.2,1,0}}}}
-- The end of a mark on the ground. Each kind of mark has a sound.
V.mark={
  slam={len=.75,loud=1.5,{'knock',count=1,hz={62,66},bend=.5,fall=.12,over={1,1,2.1,.8,3.3,.5},snap=1.4},{'air',vol=.9,hz={0,800,.3,320,1,120},wide=1.3,grit={60,.7},env={0,0,.02,1,.25,.45,1,0}},{'knock',at=.08,vol=.4,rate={0,38,1,8},hz={300,1200},fall=.012,over=rock,snap=.8,env={0,1,1,.2}}},
  fire={rate=16000,len=.75,loud=1.2,{'air',hz={0,160,.1,700,.3,420,1,180},wide=1.4,flutter={13,.5},env={0,0,.06,1,.3,.7,1,0}},{'air',vol=.5,hz={0,1200,.12,3200,1,1200},wide=1.3,flutter={21,.4},env={0,0,.08,1,.4,.5,1,0}},{'knock',vol=.5,rate={0,60,.3,34,1,10},hz={600,2400},fall=.0015,over={1,1,1.7,.9,2.9,.8},snap=3,loose=1,env={0,.4,.12,1,1,.3}}},
  frost={rate=16000,len=.6,loud=1.05,{'knock',rate={0,70,.3,30,1,9},hz={1700,4600},tune={0,1.15,1,.75},fall=.028,over=glass,snap=.5,env={0,1,1,.25}},{'air',vol=.6,hz={0,5000,1,2400},wide=.8,env={0,0,.04,1,.4,.4,1,0}},{'knock',vol=.9,count=2,rate=18,hz={700,1000},fall=.012,over={1,1,2.3,.7},snap=1.6}},
  thorns={len=.55,loud=1.1,{'knock',rate={0,42,.5,22,1,10},hz={600,1900},fall=.007,over={1,1,1.9,.7,3.3,.4},snap=1.5,env={0,1,1,.3}},{'air',vol=.6,hz={0,1800,1,3400},wide=1.2,grit={90,.9},env={0,0,.1,1,1,0}},{'throat',vol=.5,hz={0,44,1,110},open=.1,mouth={0,trunk},damp=.5,bright=.6,rough=.5}},
  venom={len=.6,{'knock',rate={0,34,1,16},hz={300,1000},bend=1.9,fall=.025,loose=.8,env={0,1,1,.3}},{'air',vol=.7,hz={0,3000,1,1400},wide=.8,flutter={19,.4},env={0,0,.06,1,1,0}}},
  shadow={rate=8000,len=.85,tail=.3,wet=.8,loud=1.1,{'throat',tones={1,.5,.3,.2},hz={0,262,.4,131,1,65},shake={7,.05},bright=0,env={0,0,.05,1,1,0}},{'throat',vol=.8,tones={1,.5,.3,.2},hz={0,277,.4,139,1,62},shake={5,.05},bright=0,env={0,0,.05,1,1,0}},{'air',vol=.6,hz={0,2400,.4,900,1,300},wide=.3,env={0,0,.05,1,1,0}}},
  storm={rate=16000,len=.5,loud=1.3,{'knock',count=1,hz={2200,2300},fall=.004,over={1,1,.41,1.5,2.7,.8},snap=3},{'air',pass='high',hz=1300,grit={260,1},env={0,0,.01,1,.15,.35,.3,.7,.35,.2,1,0}},{'air',vol=.6,hz={0,900,1,160},wide=1.2,env={0,0,.02,1,1,0}}},
  holy={len=1,loud=.95,{'knock',count=1,hz={784,784},fall=.24,over={1,1,1.26,.7,1.5,.8,2,.5,3,.2}},{'throat',vol=.5,tones={1,.5,.25,.12},hz=392,mouth={0,'o',.4,'a',1,'o'},damp=2,shake={5,.006},bright=.3,breath=.05,env={0,0,.2,1,1,0}},{'throat',vol=.35,tones={1,.5,.25,.12},hz=589,mouth={0,'o',.4,'a',1,'o'},damp=2,shake={5.6,.006},bright=.3,env={0,0,.3,1,1,0}}},
  water={rate=16000,len=.65,{'air',hz={0,500,.1,1800,1,500},wide=1.3,env={0,0,.04,1,.3,.6,1,0}},{'knock',at=.1,vol=.5,rate={0,38,1,12},hz={450,1500},bend=1.8,fall=.014,loose=.8,env={0,1,1,.2}}},
  blood={len=.4,loud=.95,{'air',hz={0,900,.2,500,1,250},wide=.9,env={0,0,.03,1,.4,.4,1,0}},{'knock',vol=.8,count=3,rate=24,hz={260,520},bend=1.7,fall=.018,loose=.8}},
  silk={rate=16000,len=.35,loud=.7,{'air',hz={0,1200,.4,3800,1,2200},wide=.6,flutter={38,.5},env={0,0,.3,1,1,0}},{'knock',at=.2,vol=.5,count=3,rate=30,hz={1700,2600},fall=.01,over={1,1,2.1,.4},snap=.5}}}
return V
