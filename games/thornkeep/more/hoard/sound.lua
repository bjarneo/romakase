-- The voices of the dwarfs, of Fafnir and of the Omukade.
-- The sounds of the road and of the isle, and what a place sounds like at rest.
-- synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
-- The sounds at rest use random numbers of their own, so they do not change the luck of the rules.
local luck=29
local function rnd(a,b) luck=luck*16807%2147483647 local u=luck/2147483647 return a and a+u*(b-a) or u end
local dry={1,1,1.31,.9,1.67,.9,2.21,.8,2.77,.8,3.4,.7,4.3,.6}
local metal={1,1,1.52,.8,2.33,.7,3.18,.5,4.42,.4,5.9,.25}
local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24,4.05,.14}
local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
local cry={0,0,.06,1,.5,.7,1,0}
function S.voices(specs,families)
  -- A dwarf speaks deep and short, with a chest like a barrel.
  families.dwarf={size=2,step='step_heavy',
    call={len=.55,{'throat',hz={0,92,.2,134,.45,112,.6,146,1,78},mouth={0,'h',.15,'o',.4,'m',.6,'o',1,'h'},long=1.22,rough=.28,half=.2,breath=.25,drive=1.6,env={0,0,.08,1,.38,.4,.46,.3,.6,1,1,0}}},
    hurt={rate=11025,len=.3,{'throat',hz={0,128,.2,172,1,88},mouth={0,'h',.25,'a',1,'h'},long=1.2,rough=.35,half=.2,breath=.4,drive=1.6,env=cry}},
    blow={rate=11025,len=.42,{'throat',hz={0,84,.55,96,.7,158,1,100},mouth={0,'m',.5,'m',.7,'a',1,'h'},long=1.22,rough=.35,half=.25,breath=.4,drive=1.8,env={0,0,.3,.4,.6,.5,.72,1,1,0}}},
    fall={rate=8000,len=1,{'throat',hz={0,150,.12,178,.5,110,1,52},mouth={0,'a',.4,'o',1,'m'},long=1.24,rough={0,.2,1,.5},half=.25,breath={0,.3,1,.8},drive=1.5,env=cry},{'knock',at=.62,len=.3,vol=.5,count=2,rate=11,hz={300,460},fall=.05,over=metal,snap=2}}}
  -- Fafnir was a person, so a word almost hides in his voice.
  families.fafnir={size=5,loud=1.15,step='step_giant',
    call={rate=8000,len=2.1,tail=.3,far=40,{'throat',hz={0,38,.18,62,.4,54,.6,74,.8,58,1,30},mouth={0,'m',.2,'a',.4,'o',.55,'i',.75,'a',1,'u'},long=2.3,bright=.62,rough=.55,half=.4,breath=.8,flutter={19,.35},drive=2.4,env={0,0,.1,1,.45,.75,.6,1,1,0}},{'air',vol=.35,hz={0,900,.5,2100,1,700},wide=1.3,flutter={19,.5},env={0,0,.2,1,1,0}}},
    hurt={rate=8000,len=.7,{'throat',hz={0,76,.2,132,.5,104,1,48},mouth={0,'o',.3,'a',1,'u'},long=2.2,bright=.66,rough=.6,half=.3,breath=.7,drive=2.6,env=cry}},
    blow={rate=8000,len=.75,{'throat',hz={0,40,.6,58,.8,86,1,54},mouth={0,'m',.6,'o',.8,'a',1,'o'},long=2.3,bright=.6,rough=.5,half=.4,breath=1,flutter={23,.4},drive=2.2,env={0,0,.25,.5,.7,1,1,0}}},
    fall={rate=8000,len=2.5,{'throat',hz={0,96,.1,118,.4,64,.7,46,1,24},mouth={0,'a',.3,'o',.6,'m',1,'h'},long=2.3,bright=.6,rough={0,.4,1,.8},half=.4,breath={0,.5,1,1.4},flutter={{0,22,1,7},{0,.2,1,.8}},drive=2,env=cry},{'knock',at=1.1,len=1.6,vol=.4,rate={0,16,1,3},hz={1400,3200},fall=.06,over=metal,loose=.9,env={0,1,1,.1}}}}
  -- A hundred feet on stone, and jaws that clap.
  families.omukade={size=5,loud=1,step='step_bug',
    call={rate=11025,len=1.5,far=40,{'knock',rate={0,30,.3,62,.7,74,1,26},hz={700,1900},fall=.004,over=dry,snap=1.6,loose=.4,env={0,.2,.3,1,.8,.9,1,.1}},{'throat',vol=.7,hz={0,210,.25,430,.6,360,1,170},mouth={0,'i',.5,'e',1,'i'},open=.4,long=1.5,bright=.9,rough=.8,breath=.8,flutter={46,.7},env={0,0,.2,1,.7,.7,1,0}}},
    hurt={rate=11025,len=.42,{'throat',hz={0,420,.2,760,1,330},mouth={0,'i',1,'e'},open=.4,long=1.4,bright=.92,rough=.7,breath=.6,flutter={58,.7},env=cry},{'knock',rate=70,hz={900,1500},fall=.004,over=dry,snap=1.6,env={0,1,1,0}}},
    blow={rate=11025,len=.5,{'air',hz={0,1800,.7,4200,1,3000},wide=.8,flutter={40,.6},env={0,0,.7,1,.8,0,1,0}},{'knock',at=.36,len=.12,count=2,rate=26,hz={420,640},fall=.008,over=dry,snap=3,vol=1.3}},
    fall={rate=11025,len=1.9,{'knock',rate={0,76,.4,30,1,4},hz={600,1800},tune={0,1.1,1,.5},fall=.005,over=dry,snap=1.6,env={0,1,1,.3}},{'throat',vol=.7,hz={0,520,.3,340,1,110},mouth={0,'i',.5,'e',1,'u'},open=.4,long=1.5,bright=.9,rough={0,.6,1,.9},breath=.9,flutter={{0,50,1,12},.7},env=cry}}}
  -- The road and its wyrm.
  families.hoard={loud=1,
    cart={rate=8000,len=.52,loud=.42,{'air',hz={0,190,.5,260,1,180},wide=.7,grit={90,.7},env={0,0,.1,1,.8,1,1,0}},{'knock',vol=.55,count=2,rate=5.6,hz={620,780},fall=.02,over=metal,snap=1.2,loose=.1}},
    clank={rate=11025,len=.5,loud=.7,{'knock',count=1,hz={540,620},fall=.07,over=metal,snap=2.4},{'knock',at=.09,vol=.5,count=1,hz={820,900},fall=.05,over=metal,snap=1.6}},
    lever={rate=11025,len=.6,loud=.8,{'air',len=.3,hz={0,900,1,1700},wide=.4,flutter={34,.8},env={0,0,.3,1,1,0}},{'knock',at=.34,count=1,hz={260,300},fall=.05,over=metal,snap=2.4}},
    jump={rate=11025,len=.62,loud=.7,{'air',hz={0,500,.5,1600,1,700},wide=1,env={0,0,.4,1,1,0}},{'throat',vol=.25,tones={1,.4,.2,0},hz={0,1800,1,900},bright=.3,rough=.3,env={0,1,.3,0,1,0}}},
    plate={rate=16000,len=.26,loud=.62,{'knock',count=1,hz={880,1060},fall=.035,over=metal,snap=2.6},{'air',vol=.35,len=.08,hz={0,4200,1,2400},wide=.8,env={0,1,1,0}}},
    petrify={rate=8000,len=1.3,loud=.75,{'air',hz={0,900,.6,380,1,160},wide=1,grit={60,.95},env={0,0,.15,1,.7,.8,1,0}},{'knock',vol=.8,rate={0,22,.7,9,1,3},hz={240,520},fall=.016,over=rock,snap=2,loose=.7,env={0,.4,.6,1,1,.3}}},
    hum={rate=8000,len=1.5,loud=.95,{'throat',tones={1,.6,.45,.3},hz={0,96,.7,118,1,164},bright=.6,rough=.12,shake={9,.02},flutter={{0,7,1,19},.5},env={0,0,.75,.8,.95,1,1,0}},{'knock',vol=.45,count=1,hz={392,392},fall=.5,over=bell,snap=.6}},
    howl={rate=8000,len=1,loud=1,{'air',hz={0,1500,.2,520,1,180},wide=1.2,flutter={17,.4},env={0,0,.04,1,.4,.6,1,0}},{'knock',vol=.9,count=1,hz={196,196},fall=.3,over=bell,snap=2}},
    gold={rate=11025,len=1.2,loud=.7,{'knock',rate={0,14,.4,46,1,20},hz={1500,3600},fall=.05,over=metal,loose=.9,env={0,.3,.4,1,1,.1}}},
    wound={rate=8000,len=.8,loud=1,{'air',hz={0,1300,.2,600,1,160},wide=1.2,env={0,0,.04,1,.3,.7,1,0}},{'knock',vol=.9,count=2,rate=9,hz={90,130},bend=.6,fall=.09,over={1,1,2.2,.6},snap=.7}},
    heart={rate=8000,len=.42,loud=.75,{'knock',count=2,rate=5.4,hz={96,104},bend=1,fall=.08,over={1,1,2,.4},snap=.3}},
    coins={rate=11025,len=.8,loud=.28,{'knock',rate={0,9,.3,16,1,3},hz={2100,4100},fall=.05,over=metal,loose=.9,env={0,1,1,.2}}},
    drip={rate=11025,len=.42,loud=.3,{'knock',count=2,rate=4.6,hz={700,1100},bend=1.7,fall=.03}}}
  -- The isle and the cave above it.
  families.lamps={loud=1,
    bell={rate=8000,len=1.5,loud=1,{'knock',count=1,hz={294,294},fall=.42,over=bell,snap=1.6}},
    crack={rate=11025,len=.34,loud=.85,{'knock',count=1,hz={520,520},fall=.05,over=rock,snap=3},{'knock',at=.05,vol=.6,rate=44,hz={900,2100},fall=.004,over=dry,snap=2,loose=.8,env={0,1,1,0}}},
    pillar={rate=8000,len=1.7,loud=1,{'air',hz={0,700,.3,320,1,110},wide=1.2,grit={46,.95},env={0,0,.3,.7,.36,1,1,0}},{'knock',vol=1,rate={0,4,.3,16,1,5},hz={70,210},fall=.05,over=rock,snap=1.4,loose=.6,env={0,.3,.34,1,1,.15}}},
    rattle={rate=11025,len=1.1,loud=.7,{'knock',rate={0,26,.5,58,1,34},hz={1100,2600},fall=.004,over=dry,snap=1.4,loose=.6,env={0,0,.4,1,1,0}}},
    knock={rate=8000,len=.3,loud=.8,{'knock',count=1,hz={210,210},fall=.045,over=rock,snap=1.8}},
    chime={rate=8000,len=1.5,loud=.45,{'knock',count=1,hz={660,660},fall=.36,over={1,1,2.76,.4,5.4,.14},snap=.3}},
    surf={rate=8000,len=1.8,loud=.4,{'air',hz={0,420,.4,900,1,300},wide=1.2,env={0,0,.35,1,.6,.7,1,0}}},
    gull={rate=8000,len=1,loud=.34,{'throat',tones={1,.6,.3,0},hz={0,1300,.12,1760,.3,1300,.36,0,.44,0,.5,1680,.7,1240,1,1100},bright=.3,rough=.2,breath=.1,env={0,0,.08,1,.3,.5,.37,0,.44,0,.52,1,1,0}}},
    owl={rate=8000,len=1.1,loud=.42,{'throat',tones={1,.12,0,0},hz={0,300,.2,322,.34,310,.35,0,.5,0,.55,316,.8,322,1,288},bright=.2,breath=.08,env={0,0,.1,1,.3,.6,.36,0,.5,0,.6,1,.85,.7,1,0}}},
    pines={rate=8000,len=1.7,loud=.34,{'air',hz={0,340,.45,720,1,320},wide=.6,env={0,0,.45,1,1,0}}}}
end

function S.music(themes,lands)
  themes.hoard_road={like='ash',key='E min',bpm=78,hall=2.6,
    parts={clap={'rim',vol=.16,pan=.4,beat='....R.r.|....R...',room=.7}},
    A={chords='Em | D | C | Bm | Em | G | Am B | Em',
      tune='E3F G2E2 | D3E F2A2 | G3F E2C2 | D4 B,4 | E3F G2B2 | B3A G2D2 | E2A2 F2^D2 | E6z2',
      second='z8 | z4 a4 | e4 g4 | f6z2 | z4 e4 | d4 b4 | c4 b4 | g6z2'},
    B={chords='G | D | Em | C | G | D | Am | B',
      tune='D4 B,4 | F4 A4 | B,4 G4 | C4 E4 | B,4 D4 | F4 A4 | C4 E4 | ^D6z2',
      second='b3a g2d2 | a3g f2d2 | g3f e2B2 | e4 c4 | d3e g2b2 | a3f d2f2 | e3c A2c2 | B6z2'}}
  themes.hoard_bed={like='boss',fight=true,key='F# min',bpm=138,
    I={chords='F#m | F#m'},
    A={chords='F#m | D | Bm | C# | F#m | A | Bm | C#',
      tune='F3G A2c2 | D3E F2A2 | B3A F2D2 | ^E4 C4 | A3G F2A2 | E3F A2c2 | d3c B2F2 | ^E4 G4',
      second="a4 c'4 | f4 d4 | d4 b4 | g4 ^e4 | c4 a4 | c4 e4 | f4 d4 | g4 c4"},
    B={chords='D | A | E | F#m | D | A | Bm | C#',
      tune='F3G A2F2 | E3D C2A,2 | G3F E2G2 | C6z2 | A3B A2F2 | c3B A2E2 | d3c B2F2 | ^E6z2',
      second='a4 f4 | c4 e4 | b4 g4 | a6z2 | f4 d4 | e4 c4 | b4 d4 | g6z2'}}
  themes.hoard_isle={like='vale',key='B min',bpm=56,
    parts={tune={'whistle',vol=.76,pan=-.2,room=.6},harp={'psaltery',vol=.4,pan=.25,low=54,room=.5,pick='1..35.|1.4.3.'}},
    I={chords='Bm | A | Bm | F#m'},
    A={chords='Bm | A | Bm | F#m | D | A | F#m | Bm',
      tune='f2e d2B | c2e A3 | d2e f2a | f3 c3 | a2f d2f | e2c A2c | f2e c2A | B3-B2z',
      second='d3 B3 | E3 c3 | B3 d3 | c3 F3 | f3 A3 | c3 E3 | A3 F3 | F3-F2z'},
    B={chords='G | D | Em | Bm | G | A | F#m | Bm',
      tune='b2a g2d | f2e d2A | e2f g2b | f3 d3 | d2e g2b | a2e c2e | f2c A2c | B3-B2z',
      second='d3 B3 | A3 F3 | B3 e3 | d3 B3 | B3 d3 | c3 A3 | A3 F3 | F3-F2z'},
    C={chords='Bm | G | D | A | Em | Bm | F#m | F#',
      tune=false,
      second='f2e d2B | d2B G3 | A2d f2d | e3-e2z | g2f e2B | d2c B2F | A2F C3 | ^A3-A2z',harp={pick='1-3-5-|1-4-3-'}}}
  themes.hoard_lamps={like='deep',key='E min',bpm=56,
    parts={tune={'bell',vol=.6,pan=-.3,room=.8},harp={'psaltery',vol=.3,pan=.35,low=52,room=.6,pick='1...3...|1...4...'}},
    A={chords='Em | C | Am | B | Em | Am | B | Em',
      tune='z4 e4 | g6z2 | z4 c4 | ^d6z2 | z4 g2b2 | a4 e4 | f4 ^d4 | e6z2',
      second=false},
    B={chords='Em | D | C | B | Am | Em | B | Em',
      tune='z8 | z4 d4 | e6z2 | z4 b4 | z8 | z4 e4 | ^d4 b4 | g6z2',
      second='E,4 G,4 | F,4 A,4 | G,4 E,4 | ^D,6z2 | C4 A,4 | B,4 G,4 | F,4 ^D,4 | E,6z2'}}
end

-- The sounds at rest: the name, when it comes, and how often.
local calm={
  isle={{'lamps_pines',nil,3},{'lamps_surf','shore',3},{'lamps_gull','day',2},{'lamps_owl','night',3},{'lamps_chime','night',1}},
  road={{'hoard_drip',nil,3},{'hoard_clank',nil,1},{'hoard_coins','deep',3},{'hoard_petrify',nil,.6}},
  lamps={{'hoard_drip',nil,3},{'lamps_rattle',nil,2},{'lamps_pillar',nil,.3}}}
S.calm=calm
local wait,at=4,{x=0,y=0}
function S.rest(C,dt)
  wait=wait-dt
  if wait>0 then return end
  wait=5+rnd()*8
  local G=C.G
  local h=G.hero
  if h.shade then return end
  local l,deep
  if h.y<C.LAND then if C.on(C.P.region) and C.World.build[C.World.at(h.x,h.y)]==0 then l=calm.isle end
  else local a=C.level(C.P.road) if a then l,deep=calm.road,a>2 elseif C.level(C.P.lamps) then l=calm.lamps end end
  if not l then return end
  local night=G.night()
  local sum,best=0
  for i=1,#l do
    local q=l[i]
    local w=q[2]
    if not w or w=='night' and night or w=='day' and not night or w=='shore' and (h.x>46 or h.y>404) or w=='deep' and deep then sum=sum+q[3] if rnd()*sum<q[3] then best=q[1] end end
  end
  if best then at.x,at.y=h.x+rnd(-7,7),h.y+rnd(-7,7) G.sound(best,at,best=='lamps_pillar' and .25 or .9,.9+rnd()*.2,18) end
end
return S
