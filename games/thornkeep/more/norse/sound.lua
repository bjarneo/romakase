-- The voices of the draugr, of the rime giant and of the troll with three heads, and the sounds of the bell, the ice and the lake.
-- synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
local metal={1,1,1.52,.8,2.33,.7,3.18,.5,4.42,.4,5.9,.25}
local bell={.5,.6,1,1,1.19,.7,1.5,.5,2,.8,2.51,.35,3,.3,4.05,.18}
local ice={1,1,2.32,.8,3.77,.6,5.1,.5,7.3,.3}
local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
local cry={0,0,.06,1,.5,.7,1,0}
function S.voices(specs,families)
  -- A dead man with earth in his throat.
  families.draugr={size=3,step='step_heavy',
    call={rate=8000,len=1.1,{'throat',hz={0,58,.25,84,.6,72,1,44},mouth={0,'m',.3,'o',.7,'a',1,'h'},long=1.3,bright=.6,rough=.75,half=.35,breath=.9,flutter={15,.35},drive=2,env={0,0,.15,1,.6,.8,1,0}}},
    hurt={rate=8000,len=.36,{'throat',hz={0,96,.2,124,1,62},mouth={0,'o',.4,'a',1,'h'},long=1.3,rough=.75,half=.3,breath=.8,drive=1.9,env=cry}},
    blow={rate=8000,len=.5,{'throat',hz={0,62,.6,78,.75,112,1,66},mouth={0,'m',.6,'o',.75,'a',1,'h'},long=1.3,rough=.7,half=.3,breath=.8,drive=2,env={0,0,.3,.3,.65,.5,.75,1,1,0}}},
    fall={rate=8000,len=1.1,{'throat',hz={0,104,.2,88,.6,58,1,30},mouth={0,'a',.4,'o',1,'m'},long=1.3,bright=.6,rough={0,.6,1,.9},half=.3,breath={0,.6,1,1.4},drive=1.8,env=cry},{'knock',at=.62,len=.35,vol=.5,count=3,rate=13,hz={160,260},fall=.05,over=rock,snap=1,loose=.5}}}
  -- A man of a mountain. Ice cracks in his chest.
  families.rime_giant={size=5,loud=1.1,step='step_giant',
    call={rate=8000,len=1.7,tail=.3,far=32,{'throat',hz={0,42,.25,68,.6,58,1,34},mouth={0,'m',.25,'o',.6,'a',1,'u'},long=1.9,bright=.7,rough=.4,half=.35,breath=.6,drive=2.1,env={0,0,.12,1,.7,.8,1,0}},{'knock',vol=.25,rate={0,6,1,16},hz={1500,2900},fall=.03,over=ice,snap=1.4,loose=.8,env={0,0,.5,1,1,0}}},
    hurt={rate=8000,len=.6,{'throat',hz={0,74,.2,112,1,48},mouth={0,'o',.4,'a',1,'u'},long=1.9,bright=.7,rough=.5,half=.3,breath=.6,drive=2.1,env=cry}},
    blow={rate=8000,len=.7,{'throat',hz={0,44,.6,58,.8,88,1,52},mouth={0,'m',.6,'o',.8,'a',1,'o'},long=1.9,rough=.45,half=.3,breath=.8,drive=2.1,env={0,0,.3,.4,.7,1,1,0}}},
    fall={rate=8000,len=2.1,{'throat',hz={0,92,.2,78,.6,52,1,24},mouth={0,'a',.3,'o',1,'m'},long=2,bright=.65,rough={0,.4,1,.8},half=.35,breath={0,.5,1,1.3},drive=1.9,env=cry},{'knock',at=1.2,len=.7,vol=.8,count=5,rate=11,hz={300,900},fall=.08,over=ice,snap=1.6,loose=.7}}}
  -- Three throats with three heights, and they never start at the same moment.
  families.three_troll={size=5,loud=1.15,step='step_giant',
    call={rate=8000,len=1.6,tail=.2,far=36,{'throat',hz={0,58,.3,88,.6,70,1,46},mouth={0,'o',.3,'a',1,'o'},long=1.8,bright=.7,rough=.6,half=.3,breath=.5,drive=2.2,env={0,0,.1,1,.6,.7,1,0}},{'throat',vol=.7,at=.18,len=1.1,hz={0,96,.4,136,1,82},mouth={0,'e',.4,'a',1,'o'},long=1.6,rough=.5,half=.25,breath=.4,drive=1.8,env=cry},{'throat',vol=.55,at=.42,len=1,hz={0,140,.5,182,1,110},mouth={0,'m',.4,'i',1,'e'},long=1.4,rough=.5,breath=.5,drive=1.6,env=cry}},
    hurt={rate=8000,len=.6,{'throat',hz={0,88,.2,138,1,60},mouth={0,'o',.3,'a',1,'o'},long=1.8,rough=.6,half=.3,breath=.5,drive=2.2,env=cry},{'throat',vol=.5,at=.1,len=.4,hz={0,170,.3,230,1,120},mouth={0,'e',1,'i'},long=1.4,rough=.5,drive=1.6,env=cry}},
    blow={rate=8000,len=.7,{'throat',hz={0,60,.6,72,.8,120,1,66},mouth={0,'m',.6,'o',.8,'a',1,'o'},long=1.8,rough=.6,half=.3,breath=.6,drive=2.2,env={0,0,.3,.4,.7,1,1,0}}},
    fall={rate=8000,len=2.2,{'throat',hz={0,112,.15,132,.5,72,1,30},mouth={0,'a',.3,'o',1,'m'},long=1.9,rough={0,.5,1,.9},half=.35,breath={0,.5,1,1.3},drive=2.1,env=cry},{'throat',vol=.6,at=.3,len=1.4,hz={0,190,.3,160,1,70},mouth={0,'e',.5,'o',1,'m'},long=1.5,rough=.6,drive=1.7,env=cry}}}
  families.norse={loud=1,
    -- The bell of the passes is small and high. It hangs long in the air.
    bell={rate=11025,len=1.6,loud=1,{'knock',count=2,rate=3.4,hz={784,784},fall=.5,over=bell,snap=1.8}},
    rattle={rate=11025,len=1.2,loud=.95,{'knock',rate={0,14,.4,34,1,58},hz={1900,3400},fall=.02,over=ice,snap=1.8,loose=.7,env={0,.5,.6,1,1,.8}}},
    ice={rate=11025,len=.7,loud=.95,{'air',len=.3,hz={0,5200,.4,2600,1,900},wide=1.1,env={0,1,.3,.7,1,0}},{'knock',rate={0,46,1,9},hz={1200,3600},fall=.03,over=ice,snap=2,loose=.8,env={0,1,.4,.7,1,0}}},
    pillar={rate=8000,len=1.5,loud=1,{'air',hz={0,900,.3,380,1,110},wide=1.2,grit={46,.95},env={0,0,.2,.7,.3,1,1,0}},{'knock',rate={0,6,.3,18,1,5},hz={80,240},fall=.05,over=rock,snap=1.5,loose=.6,env={0,.4,.3,1,1,.1}}},
    clink={rate=11025,len=.24,loud=.6,{'knock',count=1,hz={1560,1560},fall=.05,over=ice,snap=2.4}},
    hammer={rate=11025,len=.5,loud=.7,{'knock',count=1,hz={980,1040},fall=.12,over=metal,snap=2.4},{'knock',at=.22,vol=.4,count=1,hz={1240,1240},fall=.06,over=metal,snap=1.4}},
    eyes={rate=8000,len=.9,loud=.4,{'throat',tones={1,.3,.1,0},hz={0,210,.5,330,1,196},bright=.3,breath=.3,shake={11,.03},env={0,0,.5,1,1,0}}},
    sniff={rate=11025,len=1.6,loud=.8,{'air',len=.45,hz={0,900,1,2400},wide=.7,flutter={26,.5},env={0,0,.7,1,1,0}},{'air',at=.55,len=.8,hz={0,800,1,3000},wide=.7,flutter={26,.6},env={0,0,.8,1,1,0}}},
    mane={rate=8000,len=.7,loud=.6,{'air',hz={0,600,.5,1500,1,400},wide=.6,flutter={18,.6},env={0,0,.3,1,1,0}}},
    under={rate=8000,len=1.15,loud=1,{'air',hz={0,1600,.15,500,1,120},wide=1.1,env={0,1,.3,.7,1,0}},{'knock',vol=.6,rate={0,8,.5,16,1,6},hz={240,620},bend=1.6,fall=.05,env={0,0,.3,1,1,.2}}},
    swim={rate=8000,len=.4,loud=.3,{'air',hz={0,500,.4,1200,1,400},wide=.9,env={0,0,.3,1,1,0}}}}
end
function S.music(themes)
  themes.norse_troll={like='boss',fight=true,key='B min',bpm=126,
    I={chords='Bm | Bm'},
    A={chords='Bm | Bm | A | Bm | G | D | Em | F#',
      tune='.B,2.B,2 D2.B,2 | .F2.F2 D2B,2 | .E2.E2 C2A,2 | D4 B,4 | .G2.G2 B2.G2 | .F2.F2 A2F2 | G3F E2G2 | F4 ^A,4',
      second='z4 b4 | z4 b4 | z4 e4 | f4 d4 | z4 d4 | z4 d4 | b4 g4 | c4 f4'},
    B={chords='Em | Bm | Em | Bm | G | A | F# | F#',
      tune='E3F G2B2 | F3E D2B,2 | G3A B2G2 | F6z2 | B3A G2D2 | c3B A2E2 | ^A3B c2A2 | F6z2',
      second='g4 e4 | d4 f4 | b4 e4 | d6z2 | d4 b4 | e4 c4 | c4 f4 | c6z2'}}
end
return S
