-- The sounds of the long hunt: the deeds of the rare creatures, the egg, the drum, and the voice of a young dragon. synth.lua explains the
-- layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
local wood={1,1,1.62,.8,2.5,.7,3.7,.5,5.2,.3}
local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
local glass={1,1,2.76,.6,5.4,.3,8.9,.15}
local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24}
local cry={0,0,.06,1,.5,.7,1,0}
local one={0,0,.05,1,.6,.6,1,0}
function S.voices(specs,families)
  -- A young dragon: a chirp that breaks, a sniff and a small growl that nobody fears.
  families.whelp={size=2,step='step_paw',
    call={rate=8000,len=.5,tail=.06,{'throat',tones={1,.6,.35,.15},hz={0,420,.18,760,.4,560,.62,840,1,470},mouth={0,'i',.3,'e',.6,'a',1,'u'},long=.75,rough=.12,breath=.25,shake={9,.04},env=cry},{'air',vol=.25,hz={0,2600,1,1500},wide=.6,env=cry}},
    hurt={rate=8000,len=.3,{'throat',tones={1,.6,.3,.1},hz={0,900,.2,1150,1,520},mouth={0,'i',1,'e'},long=.7,rough=.25,breath=.3,env=cry}},
    blow={rate=8000,len=.32,{'throat',tones={1,.7,.4,.2},hz={0,240,.6,330,1,250},mouth={0,'m',.5,'e',1,'a'},long=.85,rough=.4,half=.2,breath=.4,flutter={28,.4},drive=1.6,env={0,0,.5,1,1,0}},{'knock',vol=.6,at=.18,count=1,hz={700,700},fall=.02,over=wood,snap=1.5}},
    fall={rate=8000,len=.8,{'throat',tones={1,.6,.3,.1},hz={0,720,.3,600,1,230},mouth={0,'e',.5,'u',1,'m'},long=.8,rough=.15,breath=.4,shake={7,.05},env=cry}},
    warm={rate=8000,len=1.4,loud=.55,{'knock',count=4,rate=3.4,hz={262,262},tune={0,1,.35,1.25,.7,1.5,1,2},fall=.45,over={1,1,2,.35,3,.15},snap=.1},{'air',vol=.2,hz={0,300,1,900},wide=.6,env=one}},
    knock={rate=8000,len=.6,loud=.7,{'knock',count=3,rate=6,hz={420,420},bend=1.2,fall=.035,over=wood,snap=1.2}},
    crack={rate=16000,len=.45,loud=.7,{'knock',rate={0,50,.5,24,1,8},hz={900,3200},fall=.012,over=wood,loose=.9,snap=1.8,env={0,1,.4,.6,1,.1}}},
    hatch={rate=8000,len=1.6,loud=.7,{'knock',count=5,rate=5,hz={392,392},tune={0,1,.25,1.25,.5,1.5,.75,2,1,2.5},fall=.4,over={1,1,2,.4,3,.2},snap=.2},{'knock',vol=.6,rate={0,40,.3,10,1,1},hz={900,2600},fall=.014,over=wood,loose=.9,env={0,1,.3,.3,1,0}}},
    trick={rate=8000,len=.7,loud=.6,{'knock',count=3,rate=8,hz={523,523},tune={0,1,.5,1.5,1,2},fall=.22,over={1,1,2,.4,3,.2},snap=.2}},
    grow={rate=8000,len=1.3,loud=.8,{'throat',tones={1,.7,.4,.2},hz={0,300,.4,520,.7,210,1,120},mouth={0,'i',.4,'a',1,'o'},long=1.3,rough=.3,breath=.3,drive=1.6,env=one},{'air',vol=.4,hz={0,400,.5,2200,1,700},wide=.9,env=one}},
    sneeze={rate=16000,len=.34,loud=.6,{'air',hz={0,1800,.35,4600,1,1200},wide=.8,env={0,.2,.35,.1,.4,1,1,0}},{'throat',vol=.5,hz={0,500,.4,900,1,400},mouth={0,'i',1,'u'},long=.7,breath=.5,env={0,.3,.35,.1,.42,1,1,0}}}}
  families.lh={loud=1,
    -- Thorns that leave a back, like a handful of dry sticks.
    thorn={rate=8000,len=.5,loud=.9,{'knock',rate={0,70,.4,40,1,8},hz={500,2200},fall=.012,over=wood,loose=.9,snap=1.8,env={0,1,.4,.7,1,.05}},{'air',vol=.5,hz={0,900,.3,2600,1,1200},wide=.7,env={0,0,.12,1,1,0}}},
    slag={rate=8000,len=.7,loud=.8,{'air',hz={0,500,.3,1500,1,3200},wide=1,flutter={22,.5},env={0,0,.12,1,.4,.6,1,0}},{'knock',vol=.6,rate={0,12,1,30},hz={160,420},bend=1.8,fall=.03,loose=.9,env={0,1,.6,.6,1,0}}},
    brood={rate=6000,len=.8,loud=.9,{'knock',count=7,rate=11,hz={180,520},bend=1.9,fall=.035,loose=.7},{'throat',vol=.5,tones={1,.7,.4,.2},hz={0,66,.6,96,1,60},mouth={0,'m',.6,'o',1,'m'},long=2,rough=.4,breath=.4,env=one}},
    ice={rate=11025,len=.7,loud=.7,{'knock',rate={0,60,.4,30,1,7},hz={1400,5200},fall=.024,over=glass,loose=.9,snap=.7,env={0,1,.3,.8,1,.1}},{'knock',vol=.8,count=1,hz={130,130},bend=1.5,fall=.09,over=rock,snap=1}},
    smoke={rate=8000,len=.7,loud=.7,{'air',hz={0,2600,.4,900,1,300},wide=1.2,flutter={13,.4},env={0,0,.1,1,.6,.5,1,0}}},
    laugh={rate=6000,len=1.1,loud=1,far=34,{'throat',tones={1,.7,.4,.3},hz={0,230,.12,420,.2,260,.32,470,.4,270,.55,520,.62,280,1,170},mouth={0,'a',.2,'e',.5,'a',1,'o'},long=1.2,rough=.35,breath=.35,flutter={9,.7},drive=1.6,env=one}},
    glass={rate=11025,len=.9,loud=.6,{'knock',count=3,rate=7,hz={1320,1320},tune={0,1,.4,1.26,1,1.5},fall=.32,over=glass,snap=.3},{'air',vol=.3,hz={0,2400,1,6200},wide=.4,env={0,0,.8,1,1,0}}},
    skrik={rate=8000,len=.45,loud=.9,far=32,{'throat',tones={1,.8,.6,.4},hz={0,720,.2,1040,1,610},mouth={0,'a',.4,'e',1,'a'},long=.8,rough=.6,half=.25,breath=.4,drive=2,env=cry}},
    flash={rate=11025,len=.75,loud=.6,{'air',hz={0,900,.2,5200,1,2400},wide=.6,env={0,0,.12,1,1,0}},{'knock',vol=.7,count=1,hz={880,880},fall=.3,over=bell,snap=.3}},
    tide={rate=8000,len=.95,loud=.8,{'air',hz={0,260,.3,1500,1,420},wide=1.3,flutter={5,.4},env={0,0,.25,1,.6,.6,1,0}},{'knock',vol=.5,rate={0,6,.4,24,1,9},hz={300,900},bend=1.7,fall=.02,loose=.9,env={0,.4,.4,1,1,0}}},
    rocks={rate=6000,len=1.1,loud=1.3,far=40,{'knock',count=1,hz={48,48},bend=1.7,fall=.28,over=rock,snap=1.4},{'knock',vol=.8,rate={0,44,1,5},hz={120,560},fall=.035,over=rock,loose=.9,env={0,1,1,.05}}},
    -- One long note that falls below the water.
    song={rate=6000,len=2.1,tail=.5,loud=.8,far=42,{'throat',tones={1,.45,.2,.1},hz={0,330,.2,392,.45,370,.7,294,1,247},mouth={0,'u',.3,'o',.6,'a',1,'u'},long=1,breath=.3,shake={5,.03},env={0,0,.2,1,.7,.8,1,0}},{'throat',vol=.5,at=.1,len=1.8,tones={1,.3,.1,.1},hz={0,196,.4,220,1,147},mouth={0,'u',1,'m'},long=1.2,breath=.3,env=one}},
    -- A drum that a valley hears.
    drum={rate=6000,len=1.6,loud=1.5,far=60,{'knock',count=1,hz={62,62},bend=1.8,fall=.5,over={1,1,1.59,.6,2.14,.4,2.65,.25},snap=.8},{'knock',at=.22,vol=.7,count=1,hz={74,74},bend=1.6,fall=.4,over={1,1,1.59,.6,2.14,.4},snap=.6},{'air',vol=.35,hz={0,120,.3,300,1,90},wide=1.2,grit={26,.8},env={0,1,.4,.6,1,0}}},
    hoof={rate=6000,len=.7,loud=1.4,far=44,{'knock',count=1,hz={58,58},bend=2,fall=.2,over=rock,snap=1.5},{'air',vol=.6,hz={0,1400,.3,500,1,180},wide=1.3,grit={32,.6},env={0,1,.3,.6,1,0}}}}
end
function S.music(themes)
  themes.lh_hunt={like='root_necks',fight=true,key='G mix',bpm=120,
    I={chords='G | G'},
    A={chords='G | G | C | G | F | C | Dm | G',
      tune='G,2B, D2G | B2G D3 | E2G c2G | D3 B,3 | F2A c2A | G2E C3 | D2F A2F | G3-G2z',
      second='b3 d3 | g3 b3 | g3 e3 | b3 g3 | a3 f3 | e3 g3 | f3 d3 | b3-b2z'},
    B={chords='F | C | G | G | F | C | Dm | D',
      tune='A2F C2F | G2E C2E | B2G D2G | d3 B3 | c2A F2A | G2E G2c | A2F D2F | ^F3 D3',
      second='c3 a3 | e3 g3 | d3 b3 | g3 d3 | a3 c3 | c3 e3 | f3 a3 | a3-a2z'},
    C={chords='G | G | Dm | C | G | F | D | D',
      tune='z6 | G,2B, D3 | z6 | E2D C3 | z3 D3 | F3 A3 | D6 | ^F3 A3',
      second=false,run={pick='112313'}}}
  themes.lh_great={like='boss',fight=true,key='E min',bpm=136,
    I={chords='Em | Em'},
    A={chords='Em | C | Am | B | Em | G | Am | B',
      tune='E3F G2E2 | G3F E2C2 | A3G E2C2 | ^D4 F4 | B3A G2E2 | D3E G2B2 | c3B A2E2 | ^D6z2',
      second='g4 b4 | e4 c4 | c4 a4 | f4 b4 | g4 e4 | b4 d4 | e4 c4 | f6z2'},
    B={chords='C | D | Em | Em | C | D | Am | B',
      tune='c3B G2E2 | A3G F2D2 | G3F E2B,2 | E6z2 | E3F G2c2 | F3G A2d2 | c3B A2c2 | F6z2',
      second='e4 c4 | f4 a4 | b4 g4 | g6z2 | g4 e4 | a4 f4 | e4 c4 | b6z2'}}
  themes.lh_queen={like='wyrm_fight',fight=true,key='G min',bpm=118,
    I={chords='Gm | Gm'},
    A={chords='Gm | Cm | Gm | D | Eb | Cm | D | Gm',
      tune='D3C B,2 | E3D C2 | D3E D2 | ^F4 A2 | G3F E2 | G3F E2 | A3G ^F2 | G6',
      second='b4 g2 | g4 e2 | b4 d2 | a4 ^f2 | b4 g2 | e4 c2 | d4 a2 | b6'},
    B={chords='Bb | F | Eb | Bb | Cm | Gm | D | D',
      tune='F3G F2 | A3G F2 | G3F E2 | D6 | E3F G2 | D3E D2 | ^F3G A2 | ^F6',
      second='d4 b2 | c4 a2 | b4 g2 | f6 | c4 e2 | b4 g2 | a4 d2 | a6'}}
end
return S
