-- The everyday sounds: steps, blows, spells, crafts and things in the hand. synth.lua explains the layers and their numbers.
-- takes is the number of versions of a sound. The game plays another one each time, so no two steps or blows are the same.
-- The rules call a sound by its plain name, such as step or hit. The tables at the end choose the version for the ground, the body,
-- the weapon and the spell.
local F={}
local floor=math.floor
-- The overtones of a struck thing: pairs of a pitch above the lowest one and a level.
local wood={1,1,1.58,.7,2.24,.5,2.92,.35,3.6,.25,4.6,.15}
local stone={1,1,1.83,.75,2.71,.55,3.9,.4,5.2,.25}
local plate={1,.55,1.47,.8,2.09,1,2.76,.9,3.41,.7,4.63,.55,5.4,.4,6.9,.25}
local bar={1,1,2.76,.55,5.4,.35,8.9,.15}
local bell={.5,.2,1,1,1.19,.5,1.5,.4,2,.8,2.74,.6,3.76,.4,5.1,.25}
local flesh={1,1,1.6,.6,2.3,.35,3.1,.2}
local string={1,1,2,.65,3,.5,4,.35,5,.25,6,.15}
local coin={1,1,1.52,.7,2.31,.5,3.05,.3}
local clink={1,1,1.51,.6,2.3,.3}
-- A pack writes the name of one of these rows, such as modes='wood'.
F.modes={wood=wood,stone=stone,plate=plate,bar=bar,bell=bell,flesh=flesh,string=string,coin=coin,clink=clink}
-- The strength in time: a stroke that fades, a stroke that fades slowly, a movement in the air, and a rise to a strong end.
local hit,long,pass,rise={0,0,.04,1,.25,.35,1,0},{0,0,.05,1,.4,.5,1,0},{0,0,.42,1,.6,.7,1,0},{0,0,.5,.3,.85,1,.95,.8,1,0}
F.specs={
  -- The windows: small pieces of wood, and a dull one for a refusal.
  move={rate=16000,len=.05,loud=.15,{'body',hz=1150,modes=wood,fall=.009,hard=.0003}},
  select={rate=16000,len=.12,loud=.22,{'body',hz=820,modes=wood,fall=.014,hard=.00033,hits={0,.6,.045,1}},{'body',at=.045,hz=2350,modes=bar,fall=.02,vol=.25}},
  deny={rate=11025,len=.2,loud=.24,{'body',hz=262,modes=wood,fall=.03,hard=.0018,hits={0,1,.085,.8},vol=.6}},
  -- Steps. The plain one is for grass.
  step={rate=11025,len=.15,loud=.17,takes=4,{'air',len=.1,hz={0,2500,1,1500},wide=1.3,grit={800,.8},env=hit},{'air',at=.055,len=.09,hz=3000,wide=1.2,grit={600,.9},env=hit,vol=.6},{'knock',len=.08,hz={88,104},count=1,fall=.018,bend=.6,vol=.1}},
  foot_leaf={rate=11025,len=.17,loud=.18,takes=3,{'air',len=.12,hz={0,3400,1,2100},wide=1.1,grit={260,.97},env=long},{'air',at=.06,len=.1,hz=3900,wide=1,grit={180,1},env=hit,vol=.7},{'knock',len=.08,hz={86,100},count=1,fall=.016,bend=.6,vol=.1}},
  foot_dirt={rate=11025,len=.14,loud=.18,takes=3,{'knock',len=.09,hz={96,118},count=1,fall=.022,bend=.55,snap=.25,vol=.24},{'air',len=.09,hz={0,1500,1,800},wide=1.3,grit={500,.7},env=hit,vol=.7},{'air',at=.06,len=.07,hz=1900,wide=1.2,grit={350,.9},env=hit,vol=.4}},
  foot_stone={rate=16000,len=.13,loud=.2,takes=4,{'body',hz=520,modes=stone,fall=.012,hard=.00072,hits={0,1,.058,.45},loose=.07},{'air',at=.004,len=.05,hz=2800,wide=1.2,env=hit,vol=.3},{'knock',len=.06,hz={120,150},count=1,fall=.014,bend=.6,vol=.15}},
  foot_wood={rate=11025,len=.17,loud=.21,takes=4,{'body',hz=232,modes=wood,fall=.034,hard=.00168,hits={0,1,.062,.5},loose=.07,vol=.45},{'knock',len=.08,hz={82,96},count=1,fall=.026,bend=.7,vol=.14},{'air',len=.04,hz=1700,wide=1.3,env=hit,vol=.35}},
  foot_sand={rate=11025,len=.17,loud=.16,takes=3,{'air',len=.17,hz={0,1500,.4,2300,1,1300},wide=1.2,grit={1500,.5},env={0,0,.2,1,.5,.5,1,0}},{'knock',len=.07,hz={78,90},count=1,fall=.016,bend=.6,vol=.07}},
  foot_snow={rate=11025,len=.19,loud=.2,takes=4,{'air',len=.17,hz={0,1700,.6,2900,1,2200},wide=.8,grit={210,.98},env={0,0,.15,.8,.6,1,1,0}},{'air',len=.12,hz={0,700,1,1100},wide=1,grit={120,.9},env=long,vol=.6},{'knock',len=.08,hz={80,95},count=1,fall=.02,bend=.6,vol=.1}},
  foot_water={rate=11025,len=.26,loud=.27,takes=3,{'air',len=.2,hz={0,1900,.4,1100,1,700},wide=1.1,env=long},{'knock',at=.03,len=.2,hz={420,1300},rate={0,38,1,14},fall=.014,bend=1.5,env={0,1,1,.3},vol=.5}},
  foot_mud={rate=11025,len=.22,loud=.23,takes=3,{'air',len=.13,hz={0,420,1,260},wide=.8,env=hit},{'air',at=.08,len=.13,hz={0,380,.7,1050,1,1250},wide=.35,grit={90,.8},env={0,0,.6,1,1,0},vol=.8},{'knock',at=.15,len=.06,hz={340,520},count=1,fall=.012,bend=1.7,vol=.4}},
  foot_soft={rate=8000,len=.12,loud=.14,takes=3,{'knock',len=.09,hz={92,110},count=1,fall=.02,bend=.55,vol=.24},{'air',len=.1,hz=900,wide=1.4,env=hit,vol=.5}},
  -- The armour moves with each step: rings of mail, and plates on their straps.
  gear_mail={rate=22050,len=.14,loud=.085,takes=4,{'knock',hz={2900,4700},over=clink,rate={0,110,1,40},fall=.013,env={0,.4,.25,1,1,.2},loose=.9}},
  gear_plate={rate=16000,len=.16,loud=.1,takes=3,{'body',hz=870,modes=plate,fall=.022,hard=.0003,hits={0,1,.05,.5,.082,.3},loose=.1},{'knock',len=.12,hz={2600,3900},over=clink,rate=45,fall=.012,vol=.4}},
  hoof={rate=11025,len=.16,loud=.26,takes=3,{'knock',len=.1,hz={104,126},count=1,fall=.026,bend=.55,snap=.3,vol=.3},{'body',hz=410,modes={1,1,1.9,.5,2.8,.2},fall=.013,hard=.00108,hits={0,1,.07,.6},vol=.6},{'air',len=.1,hz=1600,wide=1.3,grit={500,.8},env=hit,vol=.4}},
  hoof_stone={rate=16000,len=.15,loud=.3,takes=3,{'body',hz=690,modes={1,1,1.93,.5,2.85,.25,4.1,.12},fall=.018,hard=.00042,hits={0,1,.072,.7},loose=.08},{'knock',len=.08,hz={130,160},count=1,fall=.018,bend=.6,vol=.15}},
  hoof_wood={rate=11025,len=.19,loud=.3,takes=3,{'body',hz=310,modes=wood,fall=.036,hard=.00081,hits={0,1,.074,.7},loose=.08,vol=.6},{'knock',len=.09,hz={84,100},count=1,fall=.028,bend=.7,vol=.14}},
  -- A weapon in the air: a blade, a stab, a staff and a heavy head.
  swing={rate=16000,len=.24,loud=.55,takes=4,{'air',hz={0,480,.45,2000,1,650},wide=.55,env=pass},{'air',hz={0,1700,.45,4300,1,2000},wide=.2,env=pass,vol=.25}},
  stab={rate=16000,len=.16,loud=.5,takes=3,{'air',hz={0,900,.35,2700,1,1200},wide=.5,env={0,0,.3,1,1,0}},{'air',hz={0,2400,.35,4600,1,2600},wide=.25,env=pass,vol=.25}},
  staff={rate=11025,len=.27,loud=.5,takes=2,{'air',hz={0,330,.45,1050,1,380},wide=.4,env=pass},{'air',hz={0,900,.45,2300,1,900},wide=.8,env=pass,vol=.3}},
  heavy={rate=11025,len=.36,loud=.62,takes=3,{'air',hz={0,190,.5,760,1,230},wide=.6,env=pass},{'air',hz={0,800,.5,1900,1,700},wide=.7,env=pass,vol=.3}},
  dodge={rate=11025,len=.3,loud=.42,takes=2,{'air',len=.24,hz={0,500,.4,1300,1,500},wide=.9,env=pass},{'air',at=.16,len=.14,hz={0,2200,1,1300},wide=1.2,grit={500,.85},env=hit,vol=.5},{'knock',at=.18,len=.1,hz={84,100},count=1,fall=.024,bend=.6,vol=.12}},
  -- A blow that lands. The plain one is a blunt weapon on a body.
  hit={rate=11025,len=.2,loud=.92,takes=4,{'knock',len=.16,hz={92,116},count=1,fall=.034,bend=.5,snap=.35,vol=.24},{'body',hz=245,modes=flesh,fall=.02,hard=.0021,vol=.48},{'air',len=.12,hz={0,1500,1,500},wide=1.1,env=hit,vol=.7}},
  hit_cut={rate=16000,len=.22,loud=.88,takes=4,{'air',len=.07,hz={0,4200,1,1900},wide=.7,env=hit,vol=.8},{'air',at=.02,len=.15,hz={0,850,.5,1500,1,700},wide=.5,grit={240,.75},env=long,vol=.8},{'knock',at=.008,len=.14,hz={104,126},count=1,fall=.03,bend=.5,vol=.24}},
  hit_arrow={rate=16000,len=.18,loud=.82,takes=3,{'body',hz=330,modes=wood,fall=.018,hard=.00063,loose=.08},{'knock',len=.1,hz={120,150},count=1,fall=.024,bend=.55,snap=.5,vol=.3},{'air',at=.01,len=.09,hz={0,2600,1,1200},wide=.9,env=hit,vol=.4}},
  hit_mail={rate=16000,len=.26,loud=.9,takes=3,{'knock',len=.24,hz={2300,4300},over=clink,rate={0,190,1,40},fall=.02,env={0,1,.3,.6,1,.1},loose=.8,vol=.7},{'body',hz=560,modes=plate,fall=.026,hard=.00042,vol=.6},{'knock',len=.13,hz={100,124},count=1,fall=.03,bend=.5,vol=.27}},
  hit_plate={rate=22050,len=.34,loud=.9,takes=3,{'body',hz=610,modes=plate,fall=.06,hard=.00024,hits={0,1,.034,.25},loose=.07},{'body',hz=2350,modes=bar,fall=.05,vol=.25},{'knock',len=.12,hz={120,150},count=1,fall=.024,bend=.5,snap=.3,vol=.21}},
  hit_bone={rate=16000,len=.24,loud=.85,takes=3,{'body',hz=720,modes=wood,fall=.012,hard=.0003,hits={0,1,.03,.55,.066,.35,.112,.2},loose=.1},{'body',at=.012,hz=1130,modes=wood,fall=.01,hard=.00027,hits={0,.7,.041,.4,.09,.25},loose=.1,vol=.6},{'knock',len=.1,hz={130,160},count=1,fall=.02,bend=.6,vol=.15}},
  hit_stone={rate=16000,len=.3,loud=.9,takes=3,{'body',hz=880,modes=stone,fall=.018,hard=.00027,loose=.09},{'air',at=.02,len=.26,hz={0,2700,1,1500},wide=1.2,grit={130,.98},env=long,vol=.5},{'knock',len=.12,hz={96,120},count=1,fall=.03,bend=.6,vol=.17}},
  hit_wood={rate=11025,len=.24,loud=.88,takes=3,{'body',hz=265,modes=wood,fall=.034,hard=.00084,loose=.08,vol=.6},{'air',at=.004,len=.13,hz={0,3300,1,1700},wide=1,grit={170,.97},env=hit,vol=.5},{'knock',len=.1,hz={104,130},count=1,fall=.024,bend=.6,vol=.15}},
  hit_slime={rate=11025,len=.26,loud=.85,takes=3,{'air',len=.18,hz={0,460,.4,800,1,330},wide=.4,grit={130,.6},env=long},{'knock',at=.05,len=.2,hz={260,620},count=4,rate=26,fall=.018,bend=1.7,vol=.6},{'knock',len=.1,hz={90,110},count=1,fall=.028,bend=.6,vol=.14}},
  hit_shell={rate=16000,len=.24,loud=.86,takes=2,{'body',hz=980,modes=wood,fall=.01,hard=.00027,hits={0,1,.016,.5},loose=.1},{'air',at=.012,len=.2,hz={0,1700,1,700},wide=.7,grit={210,.85},env=long,vol=.8},{'knock',len=.1,hz={110,140},count=1,fall=.022,bend=.6,vol=.2}},
  hit_mist={rate=11025,len=.34,loud=.6,takes=2,{'air',hz={0,900,.4,1500,1,600},wide=.3,env=long},{'throat',tones={1,.3,.1,0},hz={0,430,1,310},breath=.5,shake={7,.03},env=long,vol=.35}},
  hit_ice={rate=22050,len=.32,loud=.8,takes=3,{'body',hz=1650,modes=bar,fall=.03,hard=.00018,hits={0,1,.02,.4,.055,.3},loose=.1},{'knock',at=.02,len=.28,hz={2400,4600},over=clink,rate={0,60,1,14},fall=.018,env={0,1,1,.2},vol=.45},{'knock',len=.1,hz={120,150},count=1,fall=.024,bend=.6,vol=.21}},
  hit_fire={rate=11025,len=.55,loud=1,takes=2,{'air',pass='low',hz={0,1700,.3,800,1,260},wide=1.1,grit={60,.5},env=long},{'air',at=.05,len=.5,hz={0,3200,1,1700},wide=1.1,grit={70,.98},env=long,vol=.4},{'knock',len=.26,hz={62,76},count=1,fall=.07,bend=.6,vol=.16}},
  hit_spark={rate=16000,len=.34,loud=.8,takes=2,{'air',len=.24,hz={0,4300,1,1900},wide=.8,grit={95,.99},env=long},{'throat',len=.2,hz={0,170,1,90},rough=.7,bright=.9,env=hit,vol=.4},{'knock',len=.12,hz={120,150},count=1,fall=.024,bend=.5,snap=.6,vol=.21}},
  hit_venom={rate=11025,len=.44,loud=.75,takes=2,{'air',len=.4,hz={0,2700,1,3900},wide=.9,grit={220,.6},env=long,vol=.6},{'air',len=.16,hz={0,600,1,300},wide=.6,env=hit},{'knock',at=.06,len=.34,hz={300,900},rate={0,34,1,10},fall=.012,bend=1.6,env={0,1,1,.2},vol=.5}},
  -- A shield of wood with an iron rim.
  block={rate=16000,len=.3,loud=.92,takes=4,{'body',hz=236,modes=wood,fall=.036,hard=.00084,loose=.07,vol=.45},{'body',hz=790,modes=plate,fall=.05,hard=.00024,hits={0,1,.028,.3},loose=.08,vol=.55},{'knock',len=.12,hz={96,118},count=1,fall=.03,bend=.6,snap=.4,vol=.14}},
  -- A blow on the hero: his coat takes it.
  hurt={rate=11025,len=.22,loud=.8,takes=4,{'knock',len=.18,hz={76,92},count=1,fall=.042,bend=.5,snap=.25,vol=.24},{'body',hz=190,modes=flesh,fall=.024,hard=.0027,vol=.32},{'air',len=.16,hz={0,950,1,420},wide=1.1,env=hit,vol=.7}},
  hurt_mail={rate=16000,len=.28,loud=.85,takes=3,{'knock',len=.18,hz={76,92},count=1,fall=.042,bend=.5,snap=.25,vol=.24},{'body',hz=480,modes=plate,fall=.032,hard=.00063,loose=.08,vol=.6},{'knock',len=.26,hz={2100,3900},over=clink,rate={0,150,1,30},fall=.02,env={0,1,.3,.5,1,.1},loose=.8,vol=.5}},
  fall={rate=11025,len=.5,loud=.7,takes=3,{'knock',len=.24,hz={62,76},count=1,fall=.06,bend=.6,snap=.2,vol=.2},{'air',len=.34,hz={0,900,1,380},wide=1.2,env=long,vol=.6},{'knock',at=.13,len=.22,hz={84,110},count=1,fall=.04,bend=.6,vol=.14},{'body',at=.22,hz=230,modes=flesh,fall=.02,hard=.0024,hits={0,1,.07,.5},vol=.24}},
  fallbig={rate=11025,len=1.1,loud=1.05,{'knock',len=.7,hz={38,46},count=1,fall=.16,bend=.7,snap=.3,vol=.2},{'air',pass='low',len=.8,hz={0,900,.3,400,1,140},wide=1.2,env=long,vol=.8},{'knock',at=.2,len=.5,hz={54,70},count=1,fall=.1,bend=.7,vol=.14},{'air',at=.1,len=.95,hz={0,2400,1,1300},wide=1.2,grit={80,.98},env=long,vol=.4}},
  -- The string beats, and the arrow leaves. The crossbow has a latch and a thick string.
  shoot={rate=16000,len=.32,loud=.68,takes=3,{'body',hz=176,modes=string,fall=.045,hard=.0006,loose=.05,vol=.45},{'air',at=.012,len=.26,hz={0,3300,.3,2400,1,1100},wide=.45,env={0,0,.1,1,.5,.4,1,0},vol=.8},{'body',hz=540,modes=wood,fall=.01,hard=.00054,vol=.4}},
  shoot_cross={rate=16000,len=.36,loud=.8,takes=2,{'body',hz=1450,modes=plate,fall=.012,hard=.00021,hits={0,.8,.022,.5},vol=.5},{'body',at=.024,hz=98,modes=string,fall=.05,hard=.0006,loose=.05,vol=.45},{'body',at=.026,hz=290,modes=wood,fall=.026,hard=.00072,vol=.54},{'air',at=.034,len=.28,hz={0,3000,.3,2100,1,900},wide=.45,env={0,0,.08,1,.5,.35,1,0},vol=.7}},
  web_shot={rate=11025,len=.34,loud=.6,{'air',hz={0,700,.3,2100,1,900},wide=.4,grit={300,.5},env={0,0,.12,1,.5,.4,1,0}},{'knock',len=.12,hz={240,420},count=2,rate=20,fall=.02,bend=1.6,vol=.6}},
  -- A spell gathers its strength while the hero speaks. Each element has a sound of its own. Then the spell leaves the hand.
  cast={rate=11025,len=1,loud=.4,{'knock',hz={880,2640},over=bar,rate={0,7,1,30},fall=.09,env=rise,vol=.7},{'throat',tones={1,.35,.12,.05},hz={0,196,1,220},mouth={0,'u',1,'o'},breath=.25,shake={5,.012},env=rise,vol=.8},{'air',hz={0,700,1,2600},wide=.25,env=rise,vol=.4}},
  cast_fire={rate=11025,len=1,loud=.5,{'air',pass='low',hz={0,260,1,1300},wide=.9,grit={34,.6},env=rise},{'air',hz={0,1800,1,3300},wide=1,grit={60,.98},env=rise,vol=.5},{'throat',hz={0,73,1,98},mouth={0,'u',1,'a'},rough=.4,breath=.8,env=rise,vol=.4}},
  cast_cold={rate=16000,len=1,loud=.4,{'air',hz={0,1500,.6,2300,1,3700},wide=.14,env=rise,vol=.7},{'knock',hz={1760,4400},over=bar,rate={0,6,1,44},fall=.05,env=rise},{'throat',tones={1,.2,.05,0},hz={0,330,1,294},breath=.3,shake={4,.01},env=rise,vol=.35}},
  cast_shock={rate=16000,len=1.1,loud=.42,{'throat',hz={0,98,1,196},rough={0,.3,1,.7},bright=.9,flutter={{0,9,1,34},.6},env=rise,vol=.8},{'air',pass='high',hz={0,2300,1,3600},wide=.9,grit={70,.99},env=rise},{'air',hz={0,300,1,900},wide=.3,env=rise,vol=.6}},
  cast_heal={rate=11025,len=1,loud=.4,{'throat',tones={1,.3,.12,.04},hz={0,294,.5,330,1,392},mouth={0,'u',.6,'o',1,'a'},breath=.2,shake={5,.012},env=rise},{'throat',tones={1,.25,.08,0},hz={0,440,1,587},mouth={0,'u',1,'a'},breath=.2,shake={5.4,.012},env=rise,vol=.7},{'knock',hz={1175,2350},over=bar,rate={0,4,1,16},fall=.12,env=rise,vol=.35}},
  cast_shadow={rate=11025,len=1,loud=.46,{'throat',hz={0,82,1,69},mouth={0,'u',.5,'o',1,'h'},long=1.3,rough=.3,half=.4,breath=.7,shake={3.3,.03},env=rise},{'air',hz={0,2300,.5,1300,1,3100},wide=.3,flutter={{0,6,1,13},.8},env=rise,vol=.6},{'throat',hz={0,116,1,97},mouth={0,'o',1,'u'},long=1.2,rough=.3,breath=.6,env=rise,vol=.6}},
  bolt={rate=16000,len=.5,loud=.68,takes=2,{'air',hz={0,900,.15,3300,1,1100},wide=.35,env={0,0,.06,1,.4,.45,1,0}},{'knock',len=.4,hz={1320,3520},over=bar,rate={0,60,1,16},fall=.05,env={0,1,1,.15},vol=.5},{'knock',len=.14,hz={150,190},count=1,fall=.03,bend=.5,snap=.5,vol=.21}},
  bolt_fire={rate=11025,len=.7,loud=.85,takes=2,{'air',pass='low',hz={0,500,.15,1900,1,420},wide=.8,grit={44,.5},env={0,0,.1,1,.45,.5,1,0}},{'air',hz={0,2600,1,1500},wide=1.1,grit={90,.97},env=long,vol=.45},{'knock',len=.2,hz={84,100},count=1,fall=.05,bend=.6,vol=.17}},
  bolt_frost={rate=16000,len=.6,loud=.68,takes=2,{'air',hz={0,1500,.12,4200,1,2300},wide=.2,env={0,0,.08,1,.45,.4,1,0}},{'knock',hz={2100,4700},over=bar,rate={0,70,1,12},fall=.035,env={0,1,1,.15},vol=.7},{'air',hz={0,700,1,400},wide=.6,env=hit,vol=.5}},
  bolt_venom={rate=11025,len=.5,loud=.66,takes=2,{'air',hz={0,600,.2,1700,1,700},wide=.35,grit={150,.6},env={0,0,.08,1,.5,.4,1,0}},{'knock',len=.4,hz={280,800},rate={0,44,1,12},fall=.014,bend=1.7,env={0,1,1,.2},vol=.7}},
  bolt_gloam={rate=11025,len=.7,loud=.7,{'throat',hz={0,140,.2,98,1,58},mouth={0,'o',1,'u'},long=1.4,rough=.35,half=.3,breath=.9,env={0,0,.08,1,.5,.4,1,0}},{'air',hz={0,2300,1,700},wide=.3,env={0,0,.08,1,.5,.4,1,0},vol=.7}},
  spell={rate=11025,len=.8,tail=.4,loud=.56,{'knock',len=.6,hz={1175,3520},over=bar,rate={0,26,1,9},fall=.12,env={0,1,1,.2}},{'throat',tones={1,.3,.1,0},hz={0,392,.3,587,1,587},mouth={0,'o',.3,'a',1,'u'},breath=.2,shake={5,.012},env=long,vol=.7},{'air',hz={0,3300,1,1100},wide=.3,env=long,vol=.4}},
  spell_ward={rate=11025,len=.9,tail=.4,loud=.58,{'body',hz=294,modes=bell,fall=.4,hard=.0018,vol=.6},{'throat',tones={1,.4,.2,.1},hz={0,147,.3,196,1,196},mouth={0,'u',.4,'o',1,'u'},breath=.15,env=long,vol=.8},{'air',hz={0,500,.3,1900,1,700},wide=.25,env=long,vol=.4}},
  spell_swift={rate=11025,len=.8,loud=.58,{'air',hz={0,500,.35,2300,.6,1200,1,3100},wide=.3,env={0,0,.2,1,.5,.5,.7,.9,1,0}},{'air',hz={0,300,1,900},wide=.8,env=pass,vol=.6}},
  spell_thorns={rate=11025,len=.9,loud=.72,{'throat',hz={0,18,.4,46,1,24},mouth={0,'h',1,'o'},rough=.8,bright=.8,env=long,vol=.8},{'air',hz={0,900,1,2300},wide=.9,grit={70,.98},env={0,0,.15,1,.6,.6,1,0}},{'body',at=.1,hz=290,modes=wood,fall=.02,hard=.00072,hits={0,1,.11,.7,.19,.8,.33,.5,.41,.6},loose=.15,vol=.42}},
  spell_rime={rate=16000,len=1.1,loud=.85,{'air',hz={0,900,.1,3700,.5,2100,1,1300},wide=.5,env={0,0,.05,1,.4,.45,1,0}},{'knock',hz={1700,4600},over=bar,rate={0,90,1,10},fall=.045,env={0,1,1,.15},vol=.8},{'knock',len=.3,hz={74,90},count=1,fall=.07,bend=.6,snap=.5,vol=.19}},
  heal={rate=11025,len=1.5,loud=.62,{'tune',key='D lyd',bar=8,bpm=300,slow=0,hall=1.6,parts={tune={'harp',vol=1,room=.6},pad={'choir',vol=.45,hold=3,low=57,high=74,room=.6}},A={chords='D',tune='DFAdfa3'}}},
  blink={rate=16000,len=.6,loud=.55,{'air',len=.28,hz={0,500,1,4300},wide=.2,env={0,0,.9,1,1,0}},{'air',at=.27,len=.33,hz={0,3900,1,500},wide=.25,env={0,0,.05,1,.3,.4,1,0},vol=.9},{'knock',at=.27,len=.14,hz={150,190},count=1,fall=.03,bend=.45,vol=.24},{'knock',at=.28,len=.3,hz={1760,3520},over=bar,rate=30,fall=.05,env={0,1,1,.1},vol=.3}},
  fizzle={rate=11025,len=.6,loud=.6,{'air',hz={0,3300,1,900},wide=.9,grit={70,.98},env=long},{'throat',len=.4,hz={0,330,1,82},tones={1,.4,.2,.1},breath=.4,flutter={24,.7},env=long,vol=.5},{'air',at=.2,len=.4,hz={0,900,1,300},wide=.8,env=long,vol=.5}},
  -- The crack of the lightning, and then the thunder rolls away.
  thunder={rate=11025,len=2.5,loud=1.55,{'air',len=.3,hz={0,4300,1,1500},wide=1.3,grit={90,.95},env=hit},{'air',pass='low',hz={0,700,.2,330,.5,210,1,120},wide=.9,grit={9,.6},env={0,0,.03,1,.15,.6,.24,.9,.36,.4,.48,.6,.62,.25,.74,.35,1,0}},{'knock',at=.02,len=.9,hz={36,44},count=2,rate=3,fall=.2,bend=.7,vol=.14}},
  burst={rate=11025,len=.45,loud=.93,takes=2,{'air',pass='low',hz={0,2300,.3,900,1,300},wide=1.1,env=hit},{'knock',len=.3,hz={70,84},count=1,fall=.07,bend=.5,snap=.5,vol=.22},{'air',at=.04,len=.4,hz=2700,wide=1.2,grit={90,.98},env=long,vol=.35}},
  boom={rate=11025,len=1.3,loud=1.3,{'knock',len=.8,hz={36,42},count=1,fall=.2,bend=.6,snap=.6,vol=.2},{'air',pass='low',hz={0,2300,.1,900,.4,300,1,110},wide=1.1,env={0,0,.02,1,.2,.6,1,0},vol=.9},{'air',at=.15,len=1.1,hz={0,2300,1,1200},wide=1.2,grit={60,.98},env=long,vol=.35}},
  growl={len=.6,loud=.6,{'throat',hz={0,64,.4,88,1,58},mouth={0,'m',.4,'o',1,'u'},long=1.6,rough=.5,half=.3,breath=.7,flutter={25,.5},drive=2,env=long}},
  breath={rate=11025,len=1.1,loud=1,{'air',pass='low',hz={0,500,.3,1500,1,420},wide=.9,grit={40,.5},env={0,0,.18,1,.65,.8,1,0}},{'air',hz={0,2600,1,1700},wide=1.1,grit={110,.9},env={0,0,.2,1,.7,.7,1,0},vol=.5}},
  -- Work with the hands.
  chop={rate=16000,len=.26,loud=.76,takes=3,{'body',hz=330,modes=wood,fall=.026,hard=.00045,loose=.07},{'knock',len=.14,hz={120,145},count=1,fall=.034,bend=.6,snap=.6,vol=.24},{'air',at=.01,len=.16,hz={0,3300,1,1900},wide=1.1,grit={120,.98},env=hit,vol=.45}},
  mine={rate=22050,len=.36,loud=.74,takes=3,{'body',hz=1980,modes=bar,fall=.05,hard=.00015,loose=.05,vol=.6},{'body',hz=760,modes=stone,fall=.018,hard=.00027,loose=.08},{'air',at=.04,len=.3,hz={0,2600,1,1500},wide=1.2,grit={90,.98},env=long,vol=.4},{'knock',len=.1,hz={110,140},count=1,fall=.022,bend=.6,vol=.15}},
  pick={rate=16000,len=.3,loud=.46,takes=2,{'air',len=.22,hz={0,2600,.5,3900,1,2400},wide=.9,grit={300,.9},env=pass},{'body',at=.19,hz=1250,modes=wood,fall=.007,hard=.00024,vol=.6}},
  dig={rate=11025,len=.5,loud=.55,takes=2,{'air',len=.26,hz={0,2300,.6,3300,1,1700},wide=.9,grit={420,.85},env=pass},{'knock',at=.02,len=.12,hz={110,140},count=1,fall=.026,bend=.6,vol=.18},{'air',at=.3,len=.2,hz={0,1300,1,700},wide=1.2,grit={260,.9},env=hit,vol=.7},{'knock',at=.3,len=.12,hz={80,96},count=1,fall=.026,bend=.6,vol=.14}},
  saw={rate=11025,len=.95,loud=.58,{'air',len=.4,hz={0,1500,.7,2500,1,2100},wide=.5,grit={95,.85},env={0,0,.15,1,.8,.9,1,0}},{'air',at=.46,len=.46,hz={0,2300,1,1300},wide=.5,grit={80,.85},env={0,0,.12,.9,.8,.7,1,0},vol=.9},{'throat',len=.9,hz={0,210,.42,260,.5,230,1,180},rough=.5,breath=1,bright=.9,env={0,0,.08,1,.38,.8,.45,0,.52,.8,.9,.5,1,0},vol=.35}},
  anvil={rate=16000,len=1.2,loud=.78,{'body',hz=1120,modes=bell,fall=.2,hard=.00018,hits={0,1,.31,.35,.4,.2},loose=.01},{'body',hz=2890,modes=bar,fall=.12,hard=.00015,hits={0,1,.31,.35,.4,.2},loose=.01,vol=.35},{'knock',len=.16,hz={130,150},count=1,fall=.03,bend=.6,snap=.5,vol=.18},{'body',at=.72,hz=1120,modes=bell,fall=.16,hard=.00018,loose=.01,vol=.85},{'knock',at=.72,len=.16,hz={130,150},count=1,fall=.03,bend=.6,snap=.5,vol=.15}},
  brew={rate=11025,len=1,loud=.46,{'knock',hz={240,720},rate={0,14,.6,30,1,16},fall=.018,bend=1.6,env={0,.4,.5,1,1,.2}},{'air',pass='low',hz=420,wide=.9,env=pass,vol=.35},{'body',at=.68,hz=2050,modes=bar,fall=.05,hard=.00018,hits={0,1,.09,.7},vol=.4}},
  sizzle={rate=16000,len=1.1,loud=.52,{'air',hz={0,4600,.2,3900,1,4300},wide=1,grit={500,.7},env={0,0,.06,1,.3,.6,1,0}},{'air',hz=2300,wide=1,grit={40,.99},env=long,vol=.6}},
  loom={rate=11025,len=.8,loud=.58,{'body',hz=215,modes=wood,fall=.04,hard=.0012,hits={0,1,.46,.9},vol=.45},{'air',at=.12,len=.28,hz={0,1300,.5,2300,1,1500},wide=.6,env=pass,vol=.5},{'body',at=.4,hz=430,modes=wood,fall=.018,hard=.00054,hits={0,.8,.06,1,.2,.5}},{'body',at=.62,hz=430,modes=wood,fall=.018,hard=.00054,vol=.5}},
  dye={rate=11025,len=.95,loud=.5,{'air',len=.4,hz={0,900,.5,1500,1,600},wide=.6,grit={90,.5},env=pass},{'knock',at=.3,len=.6,hz={420,1250},rate={0,18,1,7},fall=.02,bend=1.5,env={0,1,1,.4}}},
  sew={rate=16000,len=.85,loud=.36,{'air',len=.16,hz={0,2300,1,3700},wide=.4,env=pass},{'air',at=.26,len=.16,hz={0,2500,1,3900},wide=.4,env=pass},{'air',at=.5,len=.18,hz={0,2200,1,3600},wide=.4,env=pass},{'body',at=.72,hz=2700,modes=bar,fall=.02,hard=.00018,hits={0,1,.05,.8},vol=.7}},
  coin={rate=22050,len=.42,loud=.5,takes=3,{'body',hz=2520,modes=coin,fall=.05,hard=.00015,hits={0,1,.12,.6}},{'body',at=.045,hz=2960,modes=coin,fall=.045,hard=.00015,hits={0,.8,.13,.5},loose=.06},{'body',at=.085,hz=2240,modes=coin,fall=.05,hard=.00015,hits={0,.9,.15,.35},loose=.06}},
  chest={rate=11025,len=.95,loud=.55,{'body',hz=1050,modes=plate,fall=.016,hard=.0003,hits={0,1,.05,.6},vol=.7},{'throat',at=.12,len=.5,hz={0,38,.4,72,.8,112,1,70},mouth={0,'o',.6,'e',1,'a'},long=.8,rough=.35,bright=.9,env={0,0,.1,.7,.7,1,1,0},vol=.55},{'body',at=.66,hz=210,modes=wood,fall=.045,hard=.00144,hits={0,1,.07,.35},vol=.45}},
  door={rate=11025,len=.75,loud=.36,takes=2,{'body',hz=940,modes=plate,fall=.012,hard=.0003,hits={0,1,.04,.6},vol=.5},{'throat',at=.08,len=.42,hz={0,52,.5,96,1,64},mouth={0,'o',.6,'e',1,'o'},long=.85,rough=.4,bright=.9,env={0,0,.15,.8,.7,1,1,0},vol=.45},{'body',at=.52,hz=205,modes=wood,fall=.045,hard=.0018,vol=.45}},
  -- Clothes and gear: cloth, leather with a buckle, rings and plates, a blade that leaves its sheath, and a piece of wood.
  equip={rate=11025,len=.36,loud=.42,takes=2,{'air',len=.2,hz={0,900,.5,1900,1,1000},wide=1,grit={600,.4},env=pass},{'air',at=.15,len=.2,hz={0,1200,.5,2500,1,1300},wide=1,grit={600,.4},env=pass,vol=.8}},
  equip_leather={rate=11025,len=.46,loud=.44,{'throat',len=.26,hz={0,42,.5,88,1,56},mouth={0,'o',1,'e'},long=.7,rough=.6,breath=.4,env=pass,vol=.5},{'air',len=.24,hz={0,700,.5,1500,1,800},wide=1,env=pass},{'body',at=.32,hz=1700,modes=plate,fall=.013,hard=.00027,hits={0,1,.05,.7},vol=.6}},
  equip_metal={rate=16000,len=.6,loud=.5,{'body',hz=640,modes=plate,fall=.04,hard=.0003,hits={0,1,.16,.6},loose=.08},{'knock',hz={2300,4300},over=clink,rate={0,70,.4,40,1,14},fall=.018,env={0,1,.5,.7,1,.2},loose=.9,vol=.6},{'body',at=.42,hz=1700,modes=plate,fall=.014,hard=.00027,hits={0,1,.05,.7},vol=.5}},
  equip_blade={rate=16000,len=.62,loud=.46,{'air',len=.34,hz={0,2700,1,4700},wide=.35,env={0,0,.2,.6,.9,1,1,0}},{'body',at=.3,hz=1870,modes=bar,fall=.12,hard=.00021},{'body',at=.3,hz=2330,modes=bar,fall=.09,hard=.00021,vol=.5}},
  equip_wood={rate=11025,len=.36,loud=.46,{'body',hz=300,modes=wood,fall=.03,hard=.00081,hits={0,.7,.12,1},loose=.05},{'air',len=.2,hz={0,900,1,1500},wide=1,env=pass,vol=.4}},
  drink={rate=11025,len=.85,loud=.48,{'body',hz=1250,modes=wood,fall=.012,hard=.0003,vol=.5},{'throat',at=.1,len=.14,hz={0,150,.6,240,1,120},mouth={0,'u',.6,'o',1,'m'},breath=.6,env=pass},{'throat',at=.36,len=.14,hz={0,160,.6,260,1,125},mouth={0,'u',.6,'o',1,'m'},breath=.6,env=pass},{'throat',at=.62,len=.15,hz={0,150,.6,230,1,110},mouth={0,'u',.6,'o',1,'m'},breath=.6,env=pass},{'knock',at=.1,len=.7,hz={380,700},rate=7,fall=.02,bend=1.5,vol=.5}},
  eat={rate=11025,len=.8,loud=.46,{'air',len=.13,hz={0,2600,1,1300},wide=1,grit={170,.97},env=hit},{'air',at=.25,len=.13,hz={0,2300,1,1100},wide=1,grit={150,.97},env=hit,vol=.8},{'air',at=.47,len=.13,hz={0,2000,1,900},wide=1,grit={130,.95},env=hit,vol=.6},{'air',at=.02,len=.7,hz=520,wide=.6,grit={12,.8},env=long,vol=.4}},
  mount={rate=11025,len=.75,loud=.46,{'air',len=.2,hz={0,700,.5,1500,1,800},wide=1,env=pass,vol=.7},{'throat',at=.14,len=.36,hz={0,36,.5,82,1,50},mouth={0,'o',1,'e'},long=.7,rough=.55,breath=.3,env=pass,vol=.5},{'knock',at=.3,len=.14,hz={84,100},count=1,fall=.036,bend=.6,vol=.17},{'body',at=.4,hz=1850,modes=plate,fall=.025,hard=.00024,hits={0,.8,.08,.6,.19,.4},vol=.5}},
  splash={rate=11025,len=.95,loud=.76,takes=2,{'air',len=.55,hz={0,600,.08,1700,.4,1100,1,600},wide=1.1,env={0,0,.05,1,.35,.45,1,0}},{'knock',at=.1,len=.8,hz={360,1500},rate={0,50,1,8},fall=.018,bend=1.5,env={0,1,1,.2},vol=.6},{'knock',len=.2,hz={90,110},count=1,fall=.05,bend=.6,vol=.12}},
  cast_line={rate=11025,len=1,loud=.46,{'air',len=.3,hz={0,900,.5,3300,1,1200},wide=.35,env=pass},{'body',at=.26,hz=1900,modes=wood,fall=.006,hard=.00024,hits={0,.6,.05,.55,.1,.5,.16,.42,.23,.35,.32,.28},vol=.5},{'knock',at=.74,len=.2,hz={520,620},count=1,fall=.035,bend=1.7},{'air',at=.74,len=.24,hz={0,1700,1,900},wide=1,env=hit,vol=.6}},
  bite={rate=11025,len=.55,loud=.55,{'knock',len=.16,hz={460,540},count=1,fall=.035,bend=1.8},{'knock',at=.17,len=.16,hz={560,640},count=1,fall=.035,bend=1.8},{'air',at=.16,len=.36,hz={0,1700,1,800},wide=1,env=long,vol=.6}},
  -- Magic that carries the hero away.
  travel={rate=11025,len=1.7,tail=.5,loud=.66,{'air',hz={0,300,.6,2300,.8,3700,1,900},wide=.2,env={0,0,.6,.8,.78,1,1,0}},{'throat',tones={1,.4,.2,.08},hz={0,196,.7,294,1,392},mouth={0,'u',.6,'o',1,'a'},breath=.25,shake={5,.015},env={0,0,.6,.8,.8,1,1,0},vol=.8},{'knock',hz={1175,3520},over=bar,rate={0,6,.75,40,1,14},fall=.09,env={0,.1,.75,1,1,.2},vol=.5}},
  -- News, played by the instruments of the music.
  rank={rate=16000,len=1.3,loud=.62,{'tune',key='D maj',bar=8,bpm=290,slow=0,hall=1.3,parts={tune={'harp',vol=1.1,room=.5},second={'glass',vol=.5,room=.6}},A={chords='D',tune='DFAd[Adf]4',second='z4f4'}}},
  triumph={rate=16000,len=2.5,loud=.8,{'tune',key='D maj',bar=16,bpm=250,slow=0,hall=1.4,parts={tune={'horn',vol=1,room=.4},second={'horn',vol=.7,room=.4},harp={'harp',vol=.7,low=50,room=.4,pick='X.......X.......'},drum={'kettle',vol=.5,beat='K.kkK...K.......',room=.4}},A={chords='G D',tune='B2BB B2c2 d8',second='G2GG G2A2 F8'}}},
  death={rate=11025,len=2.6,loud=.75,{'tune',key='D min',bar=8,bpm=200,slow=1,hall=2.4,parts={tune={'viol',vol=1.1,room=.6},low={'bell',vol=.8,low=50,room=.7,pick='1.......|1.......'},pad={'men',vol=.5,hold=2,low=41,high=58,room=.7}},A={chords='Gm | Dm',tune='B,2A,2G,2A,2 | D,8'}}},
  horn={rate=11025,len=2,loud=.74,{'tune',key='D dor',bar=12,bpm=230,slow=0,hall=2,parts={tune={'horn',vol=1,room=.6},second={'horn',vol=.6,room=.7}},A={chords='D5',tune='D3 D A8',second='z4 D8'}}},
  -- The properties of weapons: a cut that bleeds, armour that breaks, a planted shield, a dull blow, a noose, a flash and a fear.
  wound={rate=11025,len=.34,loud=.56,{'air',len=.12,hz={0,3300,1,1400},wide=.6,env=hit},{'knock',at=.09,len=.24,hz={420,760},count=3,rate=14,fall=.018,bend=1.6,vol=.6}},
  crack={rate=16000,len=.36,loud=.76,{'body',hz=700,modes=plate,fall=.02,hard=.00021,hits={0,1,.03,.5},loose=.1},{'air',len=.2,hz={0,3700,1,1700},wide=1,grit={110,.98},env=hit,vol=.8},{'body',at=.05,hz=1500,modes=plate,fall=.02,hits={0,.6,.09,.4,.17,.25},vol=.4}},
  brace={rate=11025,len=.4,loud=.8,{'body',hz=215,modes=wood,fall=.05,hard=.00132,vol=.45},{'knock',len=.24,hz={66,80},count=1,fall=.06,bend=.6,snap=.4,vol=.2},{'body',hz=720,modes=plate,fall=.045,hard=.0003,vol=.4}},
  thump={rate=11025,len=.5,loud=.78,{'knock',len=.3,hz={70,84},count=1,fall=.07,bend=.5,snap=.3,vol=.24},{'body',hz=330,modes=flesh,fall=.03,hard=.0018,vol=.36},{'throat',at=.05,len=.42,tones={1,.2,0,0},hz={0,1500,1,1420},shake={9,.01},env=long,vol=.1}},
  snare={rate=11025,len=.42,loud=.66,{'air',len=.2,hz={0,900,.8,3300,1,2300},wide=.35,env={0,0,.8,1,1,0}},{'body',at=.18,hz=240,modes=string,fall=.04,hard=.0006,vol=.6},{'air',at=.18,len=.22,hz={0,1500,1,800},wide=1,grit={200,.9},env=hit,vol=.6}},
  dazzle={rate=16000,len=.7,loud=.52,{'knock',hz={1760,4400},over=bar,rate={0,60,1,12},fall=.06,env={0,1,1,.1}},{'air',hz={0,4300,1,1900},wide=.25,env=long,vol=.5}},
  fear={rate=11025,len=.9,loud=.5,{'throat',hz={0,233,.5,185,1,139},mouth={0,'o',1,'u'},rough=.2,breath=.9,shake={6,.05},env=pass},{'throat',hz={0,247,.5,196,1,147},mouth={0,'o',1,'u'},rough=.2,breath=.9,shake={5.3,.05},env=pass},{'air',hz={0,1500,.5,2500,1,900},wide=.3,flutter={11,.8},env=pass,vol=.6}},
  -- Sets of armour, and what their marks do.
  set_part={rate=16000,len=1,loud=.52,{'body',hz=1250,modes=plate,fall=.014,hard=.00027,hits={0,1,.05,.6},vol=.5},{'tune',at=.06,key='D maj',bar=8,bpm=300,slow=0,hall=1.2,parts={tune={'harp',vol=1,room=.5}},A={chords='D',tune='A2d6'}}},
  set_full={rate=11025,len=1.9,loud=.66,{'body',hz=640,modes=plate,fall=.035,hard=.0003,hits={0,1,.12,.6},loose=.05,vol=.6},{'tune',at=.12,key='D maj',bar=16,bpm=290,slow=0,hall=1.5,parts={tune={'harp',vol=1,room=.5},pad={'horn',vol=.35,hold=3,low=50,high=69,room=.5}},A={chords='G D',tune='G2B2d2g2 [FAdf]8'}}},
  singe={rate=11025,len=.5,loud=.5,{'air',hz={0,1500,1,2700},wide=.9,grit={120,.9},env=long},{'air',pass='low',hz={0,900,1,300},wide=.9,env=long,vol=.6}},
  numb={rate=16000,len=.45,loud=.5,{'body',hz=1480,modes=bar,fall=.07,hard=.00018,hits={0,1,.06,.6,.13,.4},loose=.08},{'air',hz={0,3700,1,1900},wide=.25,env=long,vol=.5}},
  -- Two fingers and one breath, and a click of the tongue.
  whistle={rate=16000,len=.62,loud=.5,{'throat',len=.22,tones={1,.12,0,0},hz={0,1320,.7,2050,1,2150},breath=.12,env={0,0,.15,1,.85,.9,1,0}},{'throat',at=.25,len=.36,tones={1,.12,0,0},hz={0,2100,.3,2200,1,1480},breath=.12,shake={6,.01},env={0,0,.1,1,.7,.7,1,0}},{'air',len=.6,hz=2300,wide=.5,env=long,vol=.15}},
  click={rate=16000,len=.22,loud=.42,{'body',hz=1150,modes={1,1,1.9,.5,2.6,.3},fall=.008,hard=.00024,hits={0,1,.14,.9}}}
}
-- These sounds stand here in place of the ones of a pack.
F.keep={'loom','dye','sew'}
-- The ground of a step, by the name of the terrain or the floor. A terrain that is not here has the plain step on grass, and a floor is stone.
-- Life around the hero. life.lua chooses these sounds.
-- Return a layer with the notes of a bird. Each note has a start, a length, a pitch at its start and at its end, and a level.
local function sing(len,l,list)
  local hz,env={},{}
  for _,q in ipairs(list) do
    local a,b=q[1]/len,(q[1]+q[2])/len
    for _,v in ipairs{a,q[3],b,q[4]} do hz[#hz+1]=v end
    for _,v in ipairs{a,0,a+(b-a)*.18,q[5] or 1,a+(b-a)*.7,(q[5] or 1)*.8,b,0} do env[#env+1]=v end
  end
  l[1],l.hz,l.env='throat',hz,env
  return l
end
local function bird(t) return {rate=t.rate or 16000,len=t.len,loud=t.loud or .3,sing(t.len,{tones=t.tones or {1,.1,.02,0},bright=0,breath=t.breath or .03},t)} end
local trill={}
for i=0,8 do trill[i+1]={i*.058,.045,i%2==0 and 3900 or 3300,i%2==0 and 3600 or 3500,.5+i*.05} end
trill[10]={.55,.13,3100,2500}
local L={
  robin=bird{len=.66,{0,.09,2900,2500},{.12,.07,3300,3420,.8},{.21,.13,2550,2950},{.37,.06,3500,3100,.7},{.46,.17,2400,2200}},
  finch=bird{len=.6,{0,.05,3500,3300,.6},{.08,.05,3400,3200,.7},{.16,.05,3300,3100,.8},{.24,.06,3000,2800,.9},{.33,.06,2700,2550},{.42,.16,3000,2300}},
  wren=bird{len=.7,loud=.25,unpack(trill)},
  thrush=bird{len=.86,{0,.15,2100,2300},{.18,.1,2700,2650,.8},{.31,.15,2050,1850},{.52,.11,2500,2950,.9},{.66,.17,2200,2150}},
  dove=bird{rate=8000,len=1.2,loud=.32,tones={1,.16,.04,0},breath=.08,{0,.17,470,520,.7},{.24,.4,545,475},{.76,.18,480,465,.6},{1,.18,475,455,.5}},
  cuckoo=bird{rate=8000,len=.62,loud=.32,tones={1,.12,.03,0},breath=.05,{0,.19,668,650},{.3,.28,532,520,.9}},
  owl=bird{rate=8000,len=1.75,loud=.35,tones={1,.12,.05,0},breath=.07,{0,.3,372,356},{.62,.12,366,372,.6},{.8,.12,372,366,.7},{1.02,.62,384,345}},
  crow={rate=11025,len=.95,loud=.32,sing(.95,{mouth={0,'e',.12,'a',.3,'o',.55,'e',.66,'a',1,'o'},long=.62,rough=.65,breath=.35,bright=.8},{{0,.3,390,320},{.5,.36,380,295}})},
  gull={rate=11025,len=1.35,loud=.29,sing(1.35,{mouth={0,'i',.2,'e',.4,'a',1,'e'},long=.5,rough=.2,breath=.12,bright=.6},{{0,.38,840,690},{.46,.26,980,760,.9},{.76,.2,960,740,.8},{1,.2,920,700,.6}})},
  frog={rate=8000,len=.62,loud=.29,takes=2,sing(.62,{mouth={0,'o',.4,'a',1,'u'},long=.62,rough=.4,breath=.12},{{0,.2,62,86},{.3,.28,58,92}})},
  cock={rate=11025,len=1.75,loud=.35,tail=.25,wet=.3,sing(1.75,{mouth={0,'e',.2,'i',.5,'a',1,'o'},long=.55,rough=.22,breath=.12,bright=.8},{{0,.16,430,520,.7},{.22,.13,560,590,.8},{.4,.26,620,760},{.7,.98,740,470}})},
  dog={rate=8000,len=.75,loud=.32,tail=.35,wet=.5,sing(.75,{mouth={0,'o',.1,'a',.2,'o',.6,'a',1,'u'},long=.85,rough=.4,breath=.3,bright=.6},{{0,.14,310,235},{.38,.17,325,215}})},
  -- The guests of an inn: a mug on the table, and a man who laughs.
  mug={rate=11025,len=.3,loud=.29,takes=2,{'body',hz=340,modes=wood,fall=.026,hard=.001,hits={0,1,.13,.5},loose=.15},{'body',hz=1900,modes=clink,fall=.02,hard=.0004,hits={0,.5,.13,1},vol=.35}},
  laugh={rate=8000,len=1.05,loud=.29,tail=.2,wet=.4,sing(1.05,{mouth={0,'h',.05,'a',.5,'a',1,'o'},long=1,rough=.18,breath=.25,open=.6},{{0,.13,176,160},{.18,.13,184,158},{.36,.13,172,150,.9},{.54,.13,158,138,.7},{.72,.24,146,112,.5}})}}
for name,v in pairs(L) do F.specs[name]=v end
-- The loops around the hero. The last seconds of a loop, its fold, blend into its start, so it has no gap.
-- Return a number from 0 to 1. The row of numbers is the same in each start of the game.
local seed=7
local function dice() seed=seed*16807%2147483647 return seed/2147483647 end
-- One guest talks: words of 2 to 6 syllables with a rest behind each of them.
local function guest(len,hz,long)
  local t,list,mouth=dice()*.3,{},{0,'a'}
  while t<len-.4 do
    for _=1,2+floor(dice()*4) do
      local d,p=.1+dice()*.12,hz*(.88+.26*dice())
      if t+d<len then
        list[#list+1]={t,d*.92,p,p*(.86+.16*dice()),.5+.5*dice()}
        mouth[#mouth+1],mouth[#mouth+2]=(t+d*.5)/len,('aoeuih'):sub(1+floor(dice()*6)):sub(1,1)
      end
      t=t+d
    end
    t=t+.15+dice()*.7
  end
  return sing(len,{mouth=mouth,long=long,rough=.2,breath=.2,bright=.45,damp=1.8},list)
end
-- One cricket: groups of 3 short pulses.
local function cricket(len,hz,every,vol)
  local t,list=dice()*every,{}
  while t<len-.2 do
    for i=0,2 do list[#list+1]={t+i*.042,.03,hz,hz*.99,.7+.15*i} end
    t=t+every*(.92+.16*dice())
  end
  return sing(len,{tones={1,.12,0,0},bright=0,breath=.05,vol=vol},list)
end
local flat={0,1,1,1}
F.loops={
  -- Wood burns: a low breath, a dry crackle, and a loud snap at times.
  fire={rate=11025,len=3.4,fold=.5,loud=.48,{'air',pass='low',hz={0,300,.3,420,.6,280,1,360},wide=1.2,env={0,.8,.2,1,.45,.7,.7,1,1,.8},vol=.26},{'air',hz=2300,wide=1.2,grit={24,.99},env=flat,vol=.8},{'knock',hz={700,2900},rate={0,7,.4,12,.7,5,1,9},fall=.0035,snap=.8,loose=1,env=flat,vol=.7}},
  -- The sea: two waves that roll in, break and run back over the sand.
  surf={rate=8000,len=7,fold=1,loud=.56,{'air',hz={0,340,.16,760,.26,900,.45,420,.58,360,.72,820,.8,980,1,340},wide=1.2,env={0,.25,.16,.8,.24,1,.42,.35,.56,.25,.7,.75,.78,.95,1,.25}},{'air',at=.6,hz={0,1700,.3,2500,.5,1600,.75,2700,1,1700},wide=1.1,grit={420,.7},env={0,0,.14,.2,.26,1,.48,.15,.62,.1,.78,.9,1,.05},vol=.5}},
  -- A river or a fountain: small bubbles over a soft run of water.
  brook={rate=8000,len=3.6,fold=.5,loud=.5,{'air',hz={0,620,.3,800,.6,560,1,700},wide=1.1,env={0,.8,.3,1,.6,.75,1,.9}},{'knock',hz={380,1250},rate=26,fall=.017,bend=1.45,loose=1,env=flat,vol=.8}},
  -- Three crickets at three distances.
  crickets={rate=11025,len=4.2,fold=.3,loud=.62,cricket(4.5,3950,.62,1),cricket(4.5,4250,.81,.55),cricket(4.5,3700,.53,.35)},
  -- Six guests talk at the same time, so nobody can hear a word.
  tavern={rate=8000,len=5.2,fold=.6,loud=.45,guest(5.8,112,1.04),guest(5.8,128,1),guest(5.8,98,1.08),guest(5.8,196,.86),guest(5.8,142,.98),guest(5.8,218,.84),{'air',pass='low',hz=420,wide=1.3,env=flat,vol=.13}}}
F.ground={cobble='foot_stone',rock='foot_stone',lava='foot_stone',basalt='foot_stone',flag='foot_stone',marble='foot_stone',dungeon='foot_stone',cave='foot_stone',crypt='foot_stone',keep='foot_stone',lavapool='foot_stone',
  ice='foot_snow',snow='foot_snow',frost='foot_snow',dirt='foot_dirt',dry='foot_dirt',blight='foot_dirt',field='foot_dirt',sand='foot_sand',ash='foot_sand',mud='foot_mud',mire='foot_mud',murk='foot_water',water='foot_water',waterpool='foot_water',
  forest='foot_leaf',planks='foot_wood',dock='foot_wood',carpet='foot_soft',
  -- The grounds and floors of the packs. A number at the end of a name does not count.
  palestone='foot_stone',greyrock='foot_stone',redrock='foot_stone',jade='foot_stone',claypan='foot_dirt',rootsoil='foot_dirt',tunnelfloor='foot_dirt',winter_road='foot_dirt',winter_clay='foot_dirt',glade='foot_leaf',goldfall='foot_leaf',bog='foot_mud',sap='foot_mud',sapford='foot_water',blackice='foot_snow',whiteice='foot_snow',
  rootway='foot_wood',ringwood='foot_wood',stilt='foot_wood',ropewalk='foot_wood',winter_bridge='foot_wood',rootfloor='foot_wood',deadwood='foot_wood',gnawed='foot_wood',quay='foot_wood',
  stiltmat='foot_soft',silkbridge='foot_soft',silknet='foot_soft',silkfelt='foot_soft',weavefloor='foot_soft',loomfloor='foot_soft',loomrose='foot_soft',winter_silk='foot_soft',nestdust='foot_sand',delvegold='foot_sand'}
F.hoof={foot_stone='hoof_stone',foot_wood='hoof_wood'}
-- The sound of a weapon in the air, by its style.
F.swing={hammer='heavy',double='heavy',knife='stab',spear='stab',staff='staff'}
-- The sound of a blow, by the kind of the body in sheds.lua. A body that is not here is flesh.
F.body={bone='hit_bone',stone='hit_stone',ember='hit_stone',ice='hit_ice',wood='hit_wood',ichor='hit_shell',mist='hit_mist',light='hit_mist',gloom='hit_mist'}
-- The styles of the weapons with an edge.
F.edge={sword=true,knife=true,axe=true,double=true,spear=true}
-- The sound of a spell while the hero speaks. Each other spell has the sound cast.
F.cast={ember='cast_fire',rime='cast_cold',storm='cast_shock',spark='cast_shock',mend='cast_heal',cure='cast_heal',ward='cast_heal',venom='cast_shadow',thorns='cast_shadow'}
-- These sounds are always in the memory. The thread builds each other one when the game asks for it the first time.
F.core={}
for name in ('move select deny step foot_leaf foot_dirt foot_stone foot_wood foot_sand foot_snow foot_water foot_mud foot_soft gear_mail gear_plate hoof hoof_stone hoof_wood swing stab staff heavy dodge hit hit_cut hit_arrow block hurt hurt_mail fall shoot coin pick door equip equip_leather equip_metal equip_blade equip_wood'):gmatch('%S+') do F.core[name]=true end

-- What the body of a creature wears or is made of. The list keeps the answer for each kind of creature.
local coats=setmetatable({},{__mode='k'})
local function coat(m)
  local c=m.def
  if not c then return false end
  if coats[c]==nil then
    local look=type(m.look)=='table' and m.look or nil
    local o=look and look.o or {}
    local kind=require 'sheds'.kind(c,look)
    coats[c]=(o.plate or o.pauldron and type(o.chest)=='number') and 'hit_plate' or o.mail and 'hit_mail' or look and look.model=='slime' and 'hit_slime' or F.body[kind] or false
  end
  return coats[c]
end
-- Return the sound of a blow on the creature m. o holds the properties of the blow, and d is the weapon of the hero if he strikes.
function F.blow(m,o,d)
  if o.magic then return o.fire and 'hit_fire' or o.cold and 'hit_ice' or o.poison and 'hit_venom' or 'hit_spark' end
  local s=coat(m)
  if s then return s end
  return (o.arrow or d and d.ranged) and 'hit_arrow' or d and F.edge[d.style] and 'hit_cut' or 'hit'
end
-- Return true for armour of rings, scales or plates.
function F.mailed(d) return d and (d.metal or d.id:find 'plate' or d.id:find 'mail' or d.id:find 'scale') and true or false end
-- Return the sound of a piece of gear in the hands.
function F.gear(d)
  local slot,id=d.slot,d.id
  if slot=='weapon' then return (d.style=='staff' or d.style=='bow' or d.style=='cross') and 'equip_wood' or 'equip_blade' end
  if slot=='shield' then return d.metal and 'equip_metal' or 'equip_wood' end
  if F.mailed(d) or id:find 'helm' or id:find 'gauntlet' or id:find 'greave' or id:find 'warboot' then return 'equip_metal' end
  if id:find 'leather' or id:find 'studded' or id:find 'boot' or id:find 'glove' or id=='cap' then return 'equip_leather' end
  return 'equip'
end
return F
