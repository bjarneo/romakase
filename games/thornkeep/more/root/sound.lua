-- The voices of the grub, of Nidhogg, of the hydra and of the serpent with eight heads, the sounds of this pack, and its music.
-- synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
local wood={1,1,1.62,.8,2.5,.7,3.7,.5,5.2,.3}
local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
local metal={1,1,1.52,.8,2.33,.7,3.18,.5,4.42,.4,5.9,.25}
local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24}
local cry={0,0,.06,1,.5,.7,1,0}
function S.voices(specs,families)
  -- A grub has a wet mouth and no throat.
  families.grub={size=2,step='step_bug',
    call={rate=8000,len=.42,{'knock',rate={0,34,1,60},hz={500,1300},bend=1.6,fall=.008,loose=.6,env={0,.3,.6,1,1,0}},{'air',vol=.5,hz={0,900,1,2100},wide=.6,flutter={38,.7},env=cry}},
    hurt={rate=8000,len=.26,{'air',hz={0,2300,1,900},wide=.5,flutter={52,.7},env=cry}},
    blow={rate=8000,len=.24,{'knock',count=2,rate=12,hz={380,620},bend=1.7,fall=.02,snap=1.4}},
    fall={rate=8000,len=.6,{'air',hz={0,1800,1,320},wide=.8,flutter={{0,40,1,9},.7},env=cry}}}
  -- Nidhogg speaks through wood. His call grinds, and it never opens fully.
  families.gnawer={size=6,loud=1.4,step='step_giant',
    call={rate=8000,len=1.9,tail=.3,far=44,
      {'throat',tones={1,.9,.7,.6},hz={0,44,.2,74,.45,56,.65,86,1,38},mouth={0,'m',.2,'u',.45,'a',.7,'u',1,'m'},long=2.3,damp=1.2,bright=.66,rough=.6,half=.3,breath=.5,flutter={13,.5},drive=2,env={0,0,.12,.9,.45,.65,.66,1,1,0}},
      {'knock',vol=.6,rate={0,9,.5,26,1,6},hz={160,520},fall=.014,over=wood,snap=1.6,loose=.8,env={0,.2,.5,1,1,.1}}},
    hurt={rate=8000,len=.7,tail=.15,{'throat',tones={1,.9,.7,.5},hz={0,70,.2,126,1,44},mouth={0,'o',.3,'a',1,'u'},long=2.2,bright=.55,rough=.6,half=.3,breath=.3,drive=2.8,env=cry},{'knock',vol=.5,rate=30,hz={300,900},fall=.008,over=wood,loose=.9,env=cry}},
    blow={rate=8000,len=.85,{'throat',tones={1,.8,.6,.5},hz={0,36,.6,92,1,46},mouth={0,'m',.5,'o',.7,'a',1,'u'},long=2.3,bright=.5,rough=.5,half=.35,breath=.3,drive=2.6,env={0,0,.3,.4,.68,1,1,0}},{'air',vol=.6,hz={0,300,.7,1700,1,500},wide=.7,env={0,0,.65,1,1,0}}},
    fall={rate=8000,len=2.2,tail=.4,{'throat',tones={1,.9,.7,.6},hz={0,104,.12,92,.5,48,1,19},mouth={0,'a',.35,'o',.75,'u',1,'m'},long=2.3,bright=.5,rough={0,.4,1,.8},half=.35,breath=.3,flutter={{0,16,1,5},.5},drive=2.8,env={0,0,.04,1,.55,.7,1,0}},{'knock',at=1.4,len=.9,vol=.8,rate={0,20,1,3},hz={90,300},fall=.04,over=wood,loose=.8,env={0,1,1,.1}}}}
  -- Many throats that do not agree. Two of them hiss and one of them speaks.
  families.hydra={size=6,loud=1.25,step='step_giant',
    call={rate=8000,len=1.6,tail=.2,far=40,{'throat',tones={1,.8,.6,.4},hz={0,72,.25,128,.6,96,1,58},mouth={0,'h',.2,'a',.6,'e',1,'h'},long=1.8,rough=.4,half=.3,breath=.5,drive=2,env={0,0,.15,1,.6,.8,1,0}},
      {'throat',vol=.6,at=.18,len=1.3,tones={1,.7,.4,.3},hz={0,154,.3,236,.6,180,1,120},mouth={0,'h',.3,'e',.7,'i',1,'h'},long=1.5,rough=.4,breath=.5,env={0,0,.2,1,.6,.6,1,0}},{'air',vol=.8,hz={0,2400,.5,3300,1,1900},wide=.5,flutter={9,.4},env={0,0,.3,1,.8,.8,1,0}}},
    hurt={rate=8000,len=.55,{'throat',tones={1,.8,.5,.4},hz={0,190,.2,290,1,120},mouth={0,'h',.3,'a',1,'h'},long=1.6,rough=.5,breath=.6,drive=2,env=cry},{'air',vol=.7,hz={0,3300,1,1500},wide=.5,env=cry}},
    blow={rate=8000,len=.5,{'air',hz={0,1500,.6,3400,1,2000},wide=.6,flutter={24,.5},env={0,0,.6,1,.8,.3,1,0}},{'throat',vol=.7,hz={0,90,.6,150,1,80},mouth={0,'h',.6,'a',1,'h'},long=1.7,rough=.4,breath=.5,env={0,0,.5,1,1,0}}},
    fall={rate=8000,len=1.9,{'throat',tones={1,.8,.6,.4},hz={0,170,.15,190,.5,96,1,38},mouth={0,'a',.4,'e',.7,'o',1,'h'},long=1.8,rough={0,.4,1,.8},half=.3,breath={0,.5,1,1.2},drive=2,env=cry},{'air',vol=.7,hz={0,2800,1,420},wide=.7,env={0,0,.2,1,1,0}}}}
  -- A hill that breathes in, and eight necks that sing one low chord.
  families.eightfold={size=6,loud=1.5,step='step_giant',
    call={rate=8000,len=2.1,tail=.4,far=52,{'throat',tones={1,.9,.7,.5},hz={0,42,.25,64,.6,58,1,40},mouth={0,'m',.25,'o',.6,'a',1,'u'},long=2.6,damp=1.3,bright=.62,rough=.3,half=.25,breath=.2,drive=1.8,env={0,0,.2,1,.7,.85,1,0}},
      {'throat',vol=.6,at=.15,len=1.8,tones={1,.6,.4,.2},hz={0,74,.3,98,.7,88,1,60},mouth={0,'u',.4,'o',1,'u'},long=2.2,shake={3,.03},env={0,0,.3,1,1,0}},{'throat',vol=.45,at=.3,len=1.6,tones={1,.5,.3,.2},hz={0,111,.3,147,.7,131,1,92},mouth={0,'u',.5,'a',1,'u'},long=2,shake={3.6,.03},env={0,0,.3,1,1,0}}},
    hurt={rate=8000,len=.7,{'throat',tones={.8,.9,.7,.5},hz={0,104,.2,170,1,72},mouth={0,'o',.3,'a',1,'u'},long=2.3,rough=.4,half=.2,breath=.3,drive=1.8,env=cry}},
    blow={rate=8000,len=.8,{'throat',tones={1,.8,.6,.4},hz={0,44,.6,86,1,48},mouth={0,'m',.6,'a',1,'o'},long=2.4,rough=.3,half=.2,breath=.4,drive=2.4,env={0,0,.6,1,1,0}},{'air',vol=.6,hz={0,360,.6,1500,1,500},wide=.7,env={0,0,.6,1,1,0}}},
    fall={rate=8000,len=2.2,tail=.25,{'throat',tones={.8,.9,.7,.5},hz={0,124,.15,112,.5,66,1,30},mouth={0,'a',.3,'o',.7,'u',1,'m'},long=2.6,bright=.62,rough={0,.3,1,.5},half=.25,breath=.3,drive=1.8,env={0,0,.05,1,.6,.7,1,0}},{'knock',at=1.3,len=1,vol=.8,rate={0,14,1,3},hz={50,170},fall=.07,over=rock,loose=.8,env={0,1,1,.1}}}}
  families.root={loud=1,
    open={rate=8000,len=0.5,loud=.7,{'knock',rate={0,18,.4,40,1,6},hz={240,700},fall=.012,over=wood,snap=1.4,loose=.9,env={0,.5,.4,1,1,0}},{'air',vol=.5,hz={0,500,.5,1300,1,600},wide=1,env={0,0,.4,1,1,0}}},
    shut={rate=8000,len=0.4,loud=.5,{'knock',rate={0,12,1,34},hz={420,180},fall=.014,over=wood,snap=1.2,loose=.8,env={0,.3,.8,1,1,0}}},
    cap={rate=8000,len=0.6,loud=.6,{'knock',count=1,hz={523,523},fall=.3,over={1,1,2.76,.3},snap=.2},{'knock',at=.12,vol=.8,count=1,hz={784,784},fall=.3,over={1,1,2.76,.3},snap=.2}},
    hold={rate=6000,len=0.3,loud=.6,{'knock',count=2,rate=6,hz={210,330},bend=1.9,fall=.05}},
    scratch={rate=8000,len=0.4,loud=.6,{'knock',rate={0,16,1,38},hz={700,1500},fall=.006,over=wood,loose=.9,env={0,.4,.7,1,1,0}}},
    grub={rate=8000,len=0.3,loud=.7,{'knock',rate=40,hz={300,900},fall=.012,over=wood,loose=.9,env={0,1,1,0}}},
    ['break']={rate=8000,len=.7,loud=1.1,{'knock',rate={0,70,.3,34,1,7},hz={260,1500},fall=.024,over=wood,loose=.9,snap=2,env={0,1,.3,.7,1,.05}},{'knock',count=1,vol=.9,hz={84,84},bend=1.6,fall=.14,over=wood,snap=1}},
    grow={rate=8000,len=0.45,loud=.7,{'knock',rate={0,10,.7,46,1,20},hz={170,560},fall=.014,over=wood,loose=.7,env={0,.3,.7,1,1,0}}},
    quake={rate=6000,len=1,loud=1,{'air',hz={0,70,.5,140,1,60},wide=1.2,grit={30,.8},env={0,0,.4,1,1,0}},{'knock',vol=.6,rate={0,5,.5,16,1,4},hz={80,260},fall=.05,over=wood,loose=.9}},
    flare={rate=8000,len=0.6,loud=.9,{'air',hz={0,260,.15,1500,1,420},wide=1.4,flutter={17,.4},env={0,0,.08,1,.5,.5,1,0}}},
    bite={rate=8000,len=0.35,loud=.8,{'knock',rate={0,26,1,60},hz={320,1200},fall=.01,over=wood,snap=2,loose=.7,env={0,1,1,.1}}},
    bloom={rate=8000,len=1.2,loud=.8,{'knock',count=1,hz={392,392},fall=.5,over=bell,snap=.2},{'knock',at=.2,count=1,hz={494,494},fall=.5,over=bell,snap=.2},{'knock',at=.4,count=1,hz={587,587},fall=.5,over=bell,snap=.2},{'knock',at=.6,count=1,hz={784,784},fall=.4,over=bell,snap=.2}},
    door={rate=6000,len=0.9,loud=.8,{'air',hz={0,190,.6,120,1,90},wide=.8,grit={26,.9},env={0,0,.1,1,.8,.8,1,0}},{'knock',at=.66,count=1,vol=.9,hz={96,96},fall=.12,over=rock}},
    sear={rate=8000,len=0.45,loud=.8,{'air',hz={0,3200,1,1700},wide=1,grit={70,.6},env={0,0,.05,1,.4,.5,1,0}}},
    cut={rate=6000,len=0.4,loud=.9,{'air',len=.2,hz={0,2600,1,900},wide=.8,env={0,1,1,0}},{'knock',at=.14,count=2,rate=8,hz={120,190},bend=1.5,fall=.05}},
    gold={rate=8000,len=0.45,loud=.8,{'knock',count=1,hz={740,740},fall=.16,over=metal,snap=1.6}},
    rope={rate=8000,len=0.35,loud=.7,{'air',len=.2,hz={0,600,1,2400},wide=.5,env={0,0,.6,1,1,0}},{'knock',at=.12,rate=24,hz={200,420},fall=.02,over=wood,loose=.5,env={0,1,1,0}}},
    rock={rate=6000,len=0.8,loud=1.2,{'knock',count=1,hz={52,52},bend=1.7,fall=.24,over=rock,snap=1.4},{'knock',vol=.7,rate={0,40,1,4},hz={150,620},fall=.03,over=rock,loose=.9,env={0,1,1,0}}},
    pour={rate=8000,len=0.8,loud=.6,{'knock',rate={0,14,1,26},hz={300,640},tune={0,1,1,1.8},bend=1.5,fall=.02,loose=.8,env={0,.6,.8,1,1,0}},{'air',vol=.4,hz={0,900,1,1500},wide=.8,env={0,0,.1,1,1,0}}},
    gulp={rate=6000,len=1.0,loud=.9,{'knock',count=4,rate=4.2,hz={90,170},bend=2.2,fall=.07}},
    snore={rate=6000,len=1.0,loud=.7,{'throat',tones={1,.7,.5,.3},hz={0,46,.5,58,1,40},mouth={0,'h',.5,'o',1,'m'},long=2.2,rough=.5,half=.3,breath=.7,flutter={18,.6},env={0,0,.4,1,.8,.5,1,0}}},
    blade={rate=8000,len=1.0,loud=.8,{'knock',count=1,hz={1175,1175},fall=.5,over=metal,snap=.4},{'knock',at=.1,vol=.6,count=1,hz={880,880},fall=.5,over=bell,snap=.2}}}
end
function S.music(themes)
  themes.root_deep={like='weald',key='G dor',bpm=64,hall=2.8,
    A={chords='Gm | F | C | Gm | Bb | F | Dm | Gm',
      tune='D2G2A2 | A4 F2 | G3F E2 | D6 | D3F B2 | c3B A2 | A3G F2 | G6',
      second='B,4 G,2 | C4 A,2 | E4 C2 | B,6 | D4 B,2 | A,4 C2 | F,4 D,2 | B,6'},
    B={chords='Bb | F | Gm | C | Bb | F | Dm | Gm',
      tune='f3e d2 | c3d f2 | d3c B2 | G6 | d3e f2 | a3g f2 | d2A2F2 | G6',
      second='D4 B,2 | A,4 C2 | G,4 D2 | E6 | B,4 D2 | C4 F2 | F4 A,2 | D6'},
    C={chords='Gm | Gm | Dm | Dm | Bb | F | C | D',
      tune=false,
      second='G,3A, B,2 | D6 | F3E D2 | A,6 | B,3C D2 | C6 | E3D C2 | D6',harp={pick='1.....|3.....'}}}
  -- The Eaten Hall has almost no music: one note in a long time.
  themes.root_still={like='deep',key='E phr',bpm=42,hall=4,rest=45,loud=1.92,
    parts={tune={'glass',vol=.6,pan=-.2,room=1}},form={'A: tune drone'},
    A={chords='E5 | F | E5 | E5 | E5 | F | E5 | E5',
      tune="z4 b4 | z8 | z6 g2 | e6z2 | z8 | c'6z2 | z8 | b6z2",
      second=false}}
  themes.root_gnaw={like='boss',fight=true,key='C phr',bpm=148,
    I={chords='Cm | Db'},
    A={chords='Cm | Db | Cm | Bbm | Cm | Ab | Db | Cm',
      tune='C3D C2G,2 | F3E D2A,2 | G3F E2C2 | D4 B,2F,2 | E3F G2c2 | c3B A2E2 | A3G F2D2 | E6z2',
      second='g4 e4 | a4 f4 | e4 g4 | f4 d4 | g4 e4 | e4 c4 | f4 a4 | g6z2'},
    B={chords='Ab | Eb | Fm | Cm | Ab | Bbm | Db | Cm',
      tune='A3B A2E2 | G3F E2B,2 | A3G F2C2 | E6z2 | c3B A2E2 | B3A F2D2 | F3E D2A,2 | G6z2',
      second='c4 e4 | b4 g4 | c4 a4 | g6z2 | e4 c4 | d4 b4 | a4 f4 | e6z2'}}
  themes.root_necks={like='battle',fight=true,key='A min',bar=6,beat=3,bpm=116,
    parts={run={'strings',vol=1.2,pan=.15,low=52,room=.2,pick='1.1231|1.1321',rise=.35,fall=.5},bass={'bass',vol=.5,walk='1..5..|1..5.a',room=.15},drum={'kettle',vol=.55,beat='K.kK.k|K.kKhh',room=.3},snare={'drum',vol=.32,pan=-.3,beat='..T..t'}},
    I={chords='Am | Am'},
    A={chords='Am | G | Am | Em | F | G | Dm | E',
      tune='A,2E E2C | D2B, G,3 | A,2E A2E | G3 E3 | F2A c2A | B2G D3 | F2D A2F | ^G3 E3',
      second='e3 a3 | d3 b3 | c3 e3 | b3 g3 | a3 f3 | g3 b3 | d3 f3 | b3 e3'},
    B={chords='C | G | Dm | Am | C | G | F | E',
      tune='E2G c2G | D2G B2G | F2A d2A | E3 A3 | c2B G2E | B2A G2D | A2F C2F | E3-E2z',
      second='g3 e3 | b3 d3 | a3 f3 | c3 e3 | e3 c3 | d3 b3 | f3 a3 | b3-b2z'},
    C={chords='Am | Am | Dm | Am | F | G | E | E',
      tune='z6 | A,2C E3 | z6 | E2D C3 | z3 A3 | B3 G3 | E6 | ^G3 B3',
      second=false,run={pick='112313'}}}
  themes.root_eight={like='boss',fight=true,key='G min',bpm=140,
    I={chords='Gm | Gm'},
    A={chords='Gm | Eb | Cm | D | Gm | Bb | Cm D | Gm',
      tune='G,3A, B,2G,2 | E3D B,2G,2 | C3D E2G2 | ^F4 D4 | G3A B2G2 | F3D B,2D2 | E4 ^F4 | G6z2',
      second='d4 b4 | g4 e4 | e4 c4 | a4 ^f4 | b4 d4 | d4 f4 | g4 a4 | b6z2'},
    B={chords='Eb | Bb | F | Cm | Eb | Bb | D | D',
      tune='G3A G2E2 | F3E D2B,2 | A3G F2C2 | E6z2 | B3A G2E2 | d3c B2F2 | A3G ^F2D2 | A6z2',
      second='b8 | d4 b4 | c4 a4 | g4 e4 | e8 | f4 d4 | ^f4 a4 | d6z2'}}
end
return S
