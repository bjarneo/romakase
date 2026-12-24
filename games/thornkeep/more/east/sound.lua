-- The voices of the old tales, the sounds of their homes and their music. synth.lua explains the layers.
-- The sound thread loads this file too, so it has no other module at the top.
local S={}
local cry={0,0,.06,1,.5,.7,1,0}
local skin={1,1,1.59,.7,2.14,.5,2.65,.3}
local wood={1,1,2.4,.6,3.9,.3}
local stone={1,1,1.46,.8,2.2,.7,3.4,.5}
local bell={1,1,2.01,.7,2.99,.5,4.2,.35,5.4,.2}
function S.voices(specs,families)
  -- The stiff man: dry air through a throat that did not speak for 200 years.
  families.jiangshi={size=2,step='step_heavy',
    call={rate=8000,len=1,{'throat',hz={0,86,.4,104,1,62},mouth={0,'h',.3,'u',.8,'o',1,'h'},long=1.3,bright=.5,rough=.5,half=.4,breath=1.3,drive=1.3,env={0,0,.3,1,.7,.8,1,0}},{'knock',at=.1,len=.7,vol=.3,rate={0,20,1,7},hz={300,700},fall=.012,over=wood,snap=1.2,loose=.7}},
    hurt={rate=8000,len=.4,{'throat',hz={0,120,.2,150,1,80},mouth={0,'h',.3,'a',1,'h'},long=1.3,rough=.6,half=.4,breath=1,env=cry},{'knock',vol=.5,count=2,rate=14,hz={260,420},fall=.05,over=wood}},
    blow={rate=8000,len=.42,{'throat',hz={0,90,.6,128,1,80},mouth={0,'h',.6,'e',1,'h'},long=1.3,rough=.4,half=.4,breath=1.2,env={0,0,.4,.5,.7,1,1,0}}},
    fall={rate=8000,len=1.4,{'throat',hz={0,130,.3,96,1,40},mouth={0,'a',.5,'o',1,'h'},long=1.35,rough=.5,half=.4,breath={0,.8,1,2},env=cry},{'knock',at=.8,len=.5,vol=.9,count=1,hz={90,90},fall=.16,over=wood,snap=2}}}
  -- The dog of the tree: a bark with wood in it.
  families.penghou={size=3,step='step_paw',
    call={rate=11025,len=.9,{'throat',hz={0,180,.12,320,.3,140,.45,190,.56,340,1,120},mouth={0,'u',.12,'a',.3,'m',.45,'u',.56,'a',1,'o'},long=1.25,rough=.4,half=.2,breath=.4,drive=1.6,env={0,0,.1,1,.3,.05,.45,.2,.56,1,1,0}},{'knock',vol=.4,count=3,rate=6,hz={240,460},fall=.06,over=wood}},
    hurt={rate=11025,len=.4,{'throat',hz={0,400,.3,560,1,300},mouth={0,'i',.5,'e',1,'m'},long=1.1,rough=.2,breath=.4,env=cry}},
    blow={rate=11025,len=.34,{'throat',hz={0,150,.5,220,1,130},mouth={0,'m',.6,'a',1,'o'},long=1.25,rough=.6,half=.3,breath=.4,drive=1.8,env={0,.3,.5,.7,.7,1,1,0}}},
    fall={rate=8000,len=1.2,{'throat',hz={0,420,.3,300,1,120},mouth={0,'e',.5,'u',1,'m'},long=1.2,rough=.2,breath=.6,env=cry},{'knock',at=.55,len=.6,vol=.6,rate={0,20,1,6},hz={160,420},fall=.03,over=wood,loose=.6}}}
  -- The ram of the law: a clear and deep call.
  families.xiezhi={size=4,step='hoof',
    call={rate=11025,len=1,far=30,{'throat',hz={0,170,.2,230,.7,215,1,150},mouth={0,'m',.2,'e',.8,'a',1,'m'},long=1.5,rough=.15,half=.1,breath=.2,flutter={9,.3},drive=1.4,env={0,0,.1,1,.8,.8,1,0}},{'knock',at=.1,len=.85,vol=.3,count=1,hz={880,880},fall=.5,over=bell}},
    hurt={rate=11025,len=.45,{'throat',hz={0,260,.2,320,1,190},mouth={0,'e',.5,'a',1,'m'},long=1.4,flutter={12,.4},breath=.3,env=cry}},
    blow={rate=11025,len=.4,{'air',len=.3,hz={0,900,1,500},wide=.9,env={0,0,.3,1,1,0}},{'throat',at=.1,len=.3,hz={0,150,1,120},mouth={0,'m',1,'o'},long=1.5,breath=.7,env=cry}},
    fall={rate=8000,len=1.2,{'throat',hz={0,240,.4,180,1,80},mouth={0,'e',.6,'o',1,'m'},long=1.5,flutter={8,.4},breath=.4,env=cry}}}
  -- The kappa: a frog with an opinion.
  families.kappa={size=2,step='step_paw',
    call={rate=11025,len=.6,{'throat',hz={0,240,.2,420,.4,260,.55,460,1,300},mouth={0,'o',.2,'e',.4,'o',.55,'a',1,'u'},long=.8,rough=.35,half=.3,breath=.2,flutter={26,.5},drive=1.5,env={0,0,.08,1,.38,.3,.5,1,1,0}}},
    hurt={rate=11025,len=.3,{'throat',hz={0,420,.3,640,1,340},mouth={0,'e',.4,'a',1,'u'},long=.8,rough=.4,flutter={30,.5},env=cry}},
    blow={rate=11025,len=.34,{'throat',hz={0,240,.6,380,1,260},mouth={0,'u',.6,'a',1,'o'},long=.85,rough=.4,half=.3,drive=1.6,env={0,0,.3,.4,.7,1,1,0}}},
    fall={rate=11025,len=.8,{'throat',hz={0,460,.4,300,1,130},mouth={0,'a',.5,'o',1,'u'},long=.9,rough=.4,flutter={{0,30,1,8},.6},env=cry}}}
  -- The oni: a large chest, and a laugh that shakes the jars.
  families.oni={size=5,loud=1.1,step='step_giant',
    call={rate=8000,len=1.2,far=36,{'throat',hz={0,84,.12,130,.24,88,.36,136,.48,90,.62,128,1,60},mouth={0,'h',.12,'a',.24,'h',.36,'a',.48,'h',.62,'o',1,'h'},long=1.75,bright=.62,rough=.4,half=.3,breath=.35,drive=2,env={0,0,.1,1,.23,.35,.35,1,.47,.35,.6,1,1,0}}},
    hurt={rate=8000,len=.5,{'throat',hz={0,120,.2,170,1,84},mouth={0,'o',.3,'a',1,'h'},long=1.75,rough=.5,half=.3,breath=.4,drive=2,env=cry}},
    blow={rate=8000,len=.6,{'throat',hz={0,76,.5,92,.72,142,1,80},mouth={0,'h',.5,'o',.74,'a',1,'h'},long=1.75,rough=.45,half=.3,breath=.5,drive=2.1,env={0,0,.3,.4,.6,.5,.74,1,1,0}}},
    fall={rate=8000,len=1.7,{'throat',hz={0,150,.2,130,.6,80,1,36},mouth={0,'a',.4,'o',.8,'u',1,'m'},long=1.8,rough={0,.4,1,.7},half=.3,breath={0,.3,1,1.1},drive=1.9,env=cry},{'knock',at=1,len=.7,vol=.8,count=1,hz={64,64},fall=.2,over=skin,snap=2}}}
  -- The ushi-oni: an ox with a wet mouth, and claws on the stones.
  families.ushi_oni={size=4,loud=1.05,step='step_heavy',
    call={rate=8000,len=1.2,far=34,{'throat',hz={0,70,.3,108,.8,96,1,60},mouth={0,'m',.3,'u',.7,'o',1,'m'},long=1.9,rough=.45,half=.4,breath=.5,flutter={19,.4},drive=2,env={0,0,.15,1,.75,.9,1,0}},{'knock',vol=.3,rate={0,9,.5,16,1,6},hz={900,1700},fall=.01,over=stone,snap=1.5,loose=.6}},
    hurt={rate=8000,len=.45,{'throat',hz={0,120,.2,190,1,90},mouth={0,'o',.3,'e',1,'u'},long=1.85,rough=.6,half=.4,breath=.5,drive=2,env=cry}},
    blow={rate=8000,len=.5,{'throat',hz={0,72,.6,118,1,66},mouth={0,'m',.6,'a',1,'o'},long=1.9,rough=.5,half=.4,breath=.8,flutter={22,.4},drive=2,env={0,0,.4,.6,.7,1,1,0}}},
    fall={rate=8000,len=1.6,{'throat',hz={0,160,.2,130,1,40},mouth={0,'a',.4,'u',1,'m'},long=1.9,rough=.6,half=.4,breath={0,.4,1,1.2},flutter={{0,20,1,5},.6},drive=1.9,env=cry}}}
  -- The umbrella: dry wood and a mouth that likes to laugh.
  families.karakasa={size=2,step='step_paw',
    call={rate=11025,len=.6,{'throat',hz={0,320,.15,520,.3,340,.45,560,.6,360,1,640},mouth={0,'h',.15,'a',.3,'h',.45,'a',.6,'h',1,'i'},long=.7,rough=.15,breath=.3,drive=1.3,env={0,0,.12,1,.28,.2,.42,1,.58,.2,.8,1,1,0}},{'knock',vol=.35,count=2,rate=8,hz={600,900},fall=.03,over=wood}},
    hurt={rate=11025,len=.32,{'knock',vol=.7,count=2,rate=16,hz={500,800},fall=.03,over=wood,snap=1.4},{'throat',hz={0,560,.3,760,1,420},mouth={0,'a',1,'u'},long=.7,breath=.4,env=cry}},
    blow={rate=11025,len=.3,{'throat',hz={0,340,.6,560,1,380},mouth={0,'e',.6,'a',1,'e'},long=.7,breath=.4,env={0,0,.4,.6,.7,1,1,0}}},
    fall={rate=11025,len=.8,{'throat',hz={0,620,.4,420,1,180},mouth={0,'a',.5,'o',1,'u'},long=.75,breath=.6,env=cry},{'knock',at=.4,len=.35,vol=.7,count=3,rate=11,hz={420,900},fall=.03,over=wood}}}
  families.east={loud=1,
    thud={rate=8000,len=.26,loud=.8,{'knock',count=1,hz={96,96},bend=.7,fall=.07,over=wood,snap=1.6}},
    lid={rate=8000,len=.9,loud=1,{'air',len=.45,hz={0,200,1,420},wide=1,grit={34,.9},env={0,0,.3,1,1,.3}},{'knock',at=.45,len=.42,vol=1,count=1,hz={110,110},fall=.14,over=wood,snap=2.2}},
    rest={rate=8000,len=1.15,loud=.9,{'throat',hz={0,110,.3,92,1,48},mouth={0,'a',.4,'o',1,'h'},long=1.4,rough=.2,breath={0,.6,1,2},env={0,0,.2,1,1,0}},{'air',vol=.3,hz={0,500,1,1600},wide=.6,env={0,0,.6,1,1,0}}},
    breath={rate=8000,len=0.35,loud=.6,{'air',hz={0,1500,1,600},wide=.5,env={0,0,.6,1,1,0}},{'throat',vol=.3,hz={0,220,1,160},mouth={0,'h',1,'u'},breath=2,env={0,0,.5,1,1,0}}},
    sniff={rate=8000,len=.7,loud=.6,{'air',len=.22,hz={0,900,1,1900},wide=.6,env={0,0,.6,1,1,0}},{'air',at=.3,len=.3,hz={0,900,1,2100},wide=.6,env={0,0,.6,1,1,0}}},
    scratch={rate=8000,len=0.5,loud=.6,{'air',hz={0,1500,1,900},wide=.7,grit={16,.95},env={0,0,.2,1,.5,.3,.7,1,1,0}}},
    rooster={rate=8000,len=1.45,loud=1.1,{'throat',tones={1,.9,.7,.6,.4,.3,.2},hz={0,520,.1,760,.16,600,.24,880,.32,700,.42,1020,.7,960,1,560},mouth={0,'o',.12,'a',.2,'o',.3,'e',.42,'i',.8,'e',1,'u'},long=.6,rough=.12,breath=.15,drive=1.5,env={0,0,.05,1,.15,.3,.2,1,.3,.35,.4,1,.8,.8,1,0}}},
    sigh={rate=8000,len=1,loud=.9,{'throat',hz={0,150,.3,180,1,80},mouth={0,'h',.3,'a',.7,'o',1,'h'},long=1.6,rough=.15,breath=1.4,env={0,0,.25,1,1,0}},{'knock',vol=.35,rate={0,6,1,14},hz={120,300},fall=.05,over=wood,loose=.7}},
    bark={rate=8000,len=0.55,loud=.8,{'knock',rate={0,26,1,8},hz={200,620},fall=.02,over=wood,snap=1.6,loose=.7,env={0,.3,.3,1,1,.2}},{'air',vol=.4,hz={0,500,1,1400},wide=1,grit={30,.8},env={0,0,.3,1,1,0}}},
    horn={rate=8000,len=0.8,loud=.75,{'knock',count=1,hz={660,660},fall=.7,over=bell},{'knock',at=.08,vol=.6,count=1,hz={990,990},fall=.6,over=bell}},
    scrape={rate=8000,len=.9,loud=1,{'air',len=.36,hz={0,300,1,900},wide=.9,grit={44,.9},env={0,0,.5,1,1,0}},{'air',at=.42,len=.4,hz={0,300,1,1000},wide=.9,grit={44,.9},env={0,0,.5,1,1,0}}},
    wood={rate=11025,len=.22,loud=.6,{'knock',count=1,hz={520,560},fall=.03,over=wood,snap=1.6}},
    creak={rate=8000,len=0.45,loud=.7,{'knock',rate={0,12,1,44},hz={420,700},fall=.012,over=wood,loose=.2,env={0,.2,1,1}}},
    snap={rate=11025,len=.4,loud=1,{'air',len=.2,hz={0,2600,1,700},wide=1.1,env={0,1,.2,.8,1,0}},{'knock',vol=.8,count=1,hz={210,210},fall=.06,over=skin,snap=2.4}},
    stamp={rate=8000,len=.7,loud=1.1,{'knock',count=1,hz={84,84},bend=.6,fall=.14,over=skin,snap=2},{'knock',at=.32,vol=.9,count=1,hz={76,76},bend=.6,fall=.16,over=skin,snap=2}},
    drip={rate=8000,len=0.5,loud=.6,{'knock',count=4,rate=9,hz={700,1500},bend=1.7,fall=.03,snap=.3,loose=.4}},
    lick={rate=8000,len=0.6,loud=.9,{'air',hz={0,500,.7,1500,1,700},wide=.7,grit={24,.5},env={0,0,.6,1,1,0}},{'throat',vol=.4,hz={0,90,1,130},mouth={0,'u',1,'e'},long=1.8,rough=.4,breath=.8,env={0,0,.6,1,1,0}}},
    fever={rate=8000,len=0.65,loud=.7,{'throat',tones={1,.5,.3},hz={0,300,.5,260,1,220},mouth={0,'u',1,'o'},breath=.9,flutter={7,.5},env={0,0,.3,1,1,0}}},
    cloth={rate=8000,len=0.3,loud=.4,{'air',hz={0,700,.5,1300,1,600},wide=.9,env={0,0,.4,1,1,0}}}}
end
function S.music(themes,lands)
  themes.east_market={like='sand',key='D maj',bpm=80,hall=1.8,
    parts={tune={'psaltery',vol=.95,pan=-.15,room=.45},second={'whistle',vol=.7,pan=.3,room=.55},drum={'drum',vol=.3,beat='D.......|D.....t.',room=.4}},
    A={chords='D5 | A | Bm | D | G | D | A | D',
      tune='d3e f2a2 | e3f a2e2 | f3e d2B2 | A6z2 | d3B d2e2 | f3e d2A2 | e3f e2B2 | d6z2',
      second='z8 | z4 a4 | b4 f4 | d4 f4 | g4 b4 | a4 f4 | c4 a4 | f6z2'},
    B={chords='Bm | A | G | D | Bm | Em | A | D',
      tune='F4 B4 | A4 c4 | B4 G4 | F6z2 | d4 B4 | B4 g4 | c4 A4 | F6z2',
      second='b3a f2d2 | e3f a2e2 | d3e d2B2 | A4 f2a2 | b3a f2b2 | g3f e2B2 | a3f e2c2 | d6z2'}}
  themes.east_cave={like='deep',key='E min',bpm=52,
    parts={tune={'glass',vol=.75,pan=-.3,room=.8}},
    A={chords='Em | Em | G | D | Em | C | D | Em',
      tune='z4 b4 | g6z2 | z4 d4 | a6z2 | z4 e2g2 | g4 e4 | f4 d4 | e6z2',
      second=false},
    B={chords='Em | G | D | Em | C | G | D | Em',
      tune='z8 | z4 g4 | f6z2 | z4 b4 | z8 | z4 d4 | f4 a4 | e6z2',
      second='E,4 G,4 | B,4 D4 | A,4 F,4 | G,6z2 | G,4 E,4 | D4 B,4 | A,4 D,4 | E,6z2'}}
end
return S
