-- The voices of the old tales, the sounds of their places and their music.
-- synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
-- The sounds at rest use random numbers of their own, so they do not change the luck of the rules.
local luck=41
local function rnd(a,b) luck=luck*16807%2147483647 local u=luck/2147483647 return a and a+u*(b-a) or u end
local dry={1,1,1.31,.9,1.67,.9,2.21,.8,2.77,.8,3.4,.7}
local bronze={1,1,1.48,.8,2.09,.8,2.9,.6,3.96,.5,5.2,.3}
local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
local skin={1,1,1.59,.7,2.14,.5,2.65,.3}
local cry={0,0,.06,1,.5,.7,1,0}
function S.voices(specs,families)
  -- The shepherd: slow and deep, like a man in a barrel.
  families.cyclops={size=5,loud=1.1,step='step_giant',
    call={rate=8000,len=1.25,far=34,{'throat',hz={0,64,.2,92,.5,78,.7,96,1,48},mouth={0,'h',.15,'o',.45,'u',.65,'a',1,'o'},long=1.9,bright=.6,rough=.35,half=.3,breath=.4,drive=1.8,env={0,0,.1,1,.45,.6,.6,1,1,0}}},
    hurt={rate=8000,len=.6,{'throat',hz={0,110,.2,150,1,74},mouth={0,'a',.4,'o',1,'h'},long=1.85,bright=.65,rough=.5,half=.2,breath=.5,drive=2,env=cry}},
    blow={rate=8000,len=.7,{'throat',hz={0,58,.55,72,.72,112,1,62},mouth={0,'m',.55,'o',.75,'a',1,'h'},long=1.9,bright=.6,rough=.45,half=.3,breath=.6,drive=2,env={0,0,.3,.4,.62,.5,.74,1,1,0}}},
    fall={rate=8000,len=1.9,{'throat',hz={0,120,.15,140,.5,84,1,34},mouth={0,'a',.4,'o',.8,'u',1,'m'},long=1.95,bright=.6,rough={0,.3,1,.6},half=.3,breath={0,.3,1,1},drive=1.8,env=cry},{'knock',at=1.1,len=.7,vol=.7,count=2,rate=6,hz={60,90},fall=.12,over=skin,snap=1}}}
  -- The bull: air in a large nose, and a low call.
  families.minotaur={size=5,loud=1.15,step='step_giant',
    call={rate=8000,len=1.5,far=40,{'throat',hz={0,58,.2,84,.7,108,.85,92,1,54},mouth={0,'m',.3,'o',.75,'a',1,'u'},long=2.1,bright=.6,rough=.5,half=.35,breath=.5,flutter={15,.25},drive=2.2,env={0,0,.12,.8,.7,1,1,0}}},
    hurt={rate=8000,len=.55,{'throat',hz={0,98,.25,168,1,70},mouth={0,'o',.3,'a',1,'u'},long=2.05,bright=.65,rough=.6,half=.3,breath=.6,drive=2.4,env=cry}},
    blow={rate=8000,len=.6,{'air',len=.3,hz={0,900,1,420},wide=1,env={0,0,.2,1,1,0}},{'throat',at=.16,len=.44,hz={0,62,.6,94,1,58},mouth={0,'m',.6,'a',1,'o'},long=2.1,bright=.6,rough=.5,half=.3,breath=.8,drive=2.2,env={0,0,.5,1,1,0}}},
    fall={rate=8000,len=2.1,{'throat',hz={0,130,.12,150,.5,76,1,30},mouth={0,'a',.4,'o',.8,'m',1,'h'},long=2.15,bright=.6,rough={0,.4,1,.8},half=.35,breath={0,.4,1,1.3},flutter={{0,18,1,6},.6},drive=2,env=cry},{'knock',at=1.25,len=.8,vol=.7,count=2,rate=5,hz={54,80},fall=.14,over=skin,snap=1}}}
  -- The dancer: a laugh from a belly.
  families.headless={size=5,loud=1.05,step='step_giant',
    call={rate=8000,len=1,far=34,{'throat',hz={0,96,.2,130,.45,104,.65,140,1,86},mouth={0,'h',.2,'a',.45,'h',.65,'o',1,'h'},long=1.6,bright=.66,rough=.3,half=.2,breath=.35,drive=1.8,env={0,0,.12,1,.42,.2,.58,1,1,0}}},
    hurt={rate=8000,len=.42,{'throat',hz={0,140,.2,180,1,104},mouth={0,'u',.4,'o',1,'h'},long=1.6,rough=.4,half=.2,breath=.4,drive=1.8,env=cry}},
    blow={rate=8000,len=.56,{'throat',hz={0,92,.5,108,.72,170,1,110},mouth={0,'h',.5,'e',.74,'a',1,'h'},long=1.6,rough=.35,half=.25,breath=.4,drive=1.9,env={0,0,.3,.4,.6,.5,.74,1,1,0}}},
    fall={rate=8000,len=1.3,{'throat',hz={0,140,.2,120,1,66},mouth={0,'o',.5,'m',1,'h'},long=1.65,rough=.3,half=.2,breath=.5,drive=1.6,env=cry}}}
  -- The men from the ground: a word inside a helmet of bronze.
  families.sown={size=2,step='step_heavy',
    call={rate=11025,len=.42,{'throat',hz={0,120,.3,158,1,112},mouth={0,'h',.2,'a',.7,'o',1,'h'},long=1.05,rough=.3,half=.2,breath=.25,drive=1.5,env={0,0,.12,1,.6,.7,1,0}},{'knock',vol=.35,count=1,hz={460,460},fall=.09,over=bronze,snap=.6}},
    hurt={rate=11025,len=.3,{'throat',hz={0,150,.2,190,1,110},mouth={0,'h',.3,'a',1,'h'},long=1.05,rough=.35,half=.2,breath=.35,drive=1.5,env=cry}},
    blow={rate=11025,len=.36,{'throat',hz={0,110,.55,130,.72,190,1,130},mouth={0,'h',.6,'e',.76,'a',1,'h'},long=1.05,rough=.35,half=.2,breath=.4,drive=1.6,env={0,0,.3,.4,.6,.5,.74,1,1,0}}},
    fall={rate=8000,len=.9,{'throat',hz={0,150,.15,170,.6,100,1,60},mouth={0,'a',.4,'o',1,'m'},long=1.1,rough={0,.2,1,.5},half=.2,breath={0,.3,1,.8},drive=1.5,env=cry},{'knock',at=.45,len=.42,vol=.6,count=3,rate=12,hz={360,700},fall=.07,over=bronze,snap=1.6}}}
  families.greek={loud=1,
    teeth={rate=8000,len=.9,loud=.8,{'knock',rate={0,18,.6,34,1,48},hz={700,1500},fall=.006,over=dry,snap=1.8,loose=.7,env={0,.3,.7,1,1,.6}},{'air',vol=.4,hz={0,140,1,260},wide=.8,grit={40,.9},env={0,0,.5,.7,1,1}}},
    grow={rate=8000,len=1,loud=1,{'air',hz={0,180,.4,420,1,140},wide=1.1,grit={52,.95},env={0,0,.12,1,.6,.8,1,0}},{'knock',at=.4,len=.6,vol=.7,count=4,rate=10,hz={380,820},fall=.09,over=bronze,snap=1.6,loose=.5}},
    clang={rate=11025,len=.42,loud=.85,{'knock',count=1,hz={430,470},fall=.12,over=bronze,snap=2.4},{'air',vol=.3,len=.06,hz={0,3800,1,2000},wide=.8,env={0,1,1,0}}},
    spear={rate=11025,len=.4,loud=.5,{'knock',count=1,hz={560,600},fall=.05,over=bronze,snap=1.2},{'air',at=.1,len=.28,vol=.5,hz={0,700,1,1500},wide=.6,env={0,0,.7,1,1,0}}},
    pebble={rate=11025,len=.3,loud=.75,{'knock',count=3,rate=13,hz={900,1300},bend=.8,fall=.02,over=rock,snap=2.4,loose=.3}},
    jar={rate=8000,len=.4,loud=.7,{'knock',count=2,rate=11,hz={260,330},fall=.07,over=rock,snap=1.2}},
    gulp={rate=8000,len=.45,loud=.9,{'knock',count=1,hz={150,190},bend=1.7,fall=.09,snap=.4},{'throat',vol=.4,hz={0,70,1,60},mouth={0,'m',1,'u'},long=1.9,breath=.8,env={0,0,.2,.5,.8,.5,1,0}}},
    snore={rate=8000,len=1,loud=.8,{'throat',hz={0,46,.45,62,.5,40,1,34},mouth={0,'o',.45,'a',.55,'m',1,'h'},long=2,bright=.5,rough=.6,half=.4,breath=1.1,flutter={24,.6},env={0,0,.35,1,.48,.1,.6,.6,1,0}}},
    boulder={rate=8000,len=1.2,loud=1.1,{'air',hz={0,110,.5,170,1,90},wide=1.2,grit={26,.95},env={0,0,.1,1,.75,1,1,0}},{'knock',at=.78,len=.42,vol=1,count=1,hz={62,62},fall=.18,over=skin,snap=2}},
    hoof={rate=8000,len=.34,loud=1,{'knock',count=1,hz={88,88},bend=.6,fall=.09,over=skin,snap=2.2},{'knock',at=.03,vol=.45,count=1,hz={320,320},fall=.03,over=rock,snap=2}},
    scrape={rate=8000,len=1.1,loud=1,{'air',len=.5,hz={0,300,1,900},wide=.9,grit={44,.9},env={0,0,.5,1,1,0}},{'air',at=.45,len=.45,hz={0,300,1,1000},wide=.9,grit={44,.9},env={0,0,.5,1,1,0}},{'air',at=.85,len=.25,vol=.8,hz={0,1200,1,500},wide=1,env={0,0,.2,1,1,0}}},
    crack={rate=8000,len=.7,loud=1.2,{'knock',count=1,hz={110,110},fall=.12,over=rock,snap=3},{'knock',at=.06,vol=.7,rate={0,30,1,5},hz={300,900},fall=.012,over=rock,snap=2,loose=.8,env={0,1,.4,.6,1,0}}},
    horn={rate=8000,len=1.3,loud=1.1,{'throat',tones={1,.8,.6,.45,.3,.2},hz={0,70,.12,98,.75,104,1,74},bright=.6,rough=.12,breath=.1,drive=1.8,env={0,0,.12,1,.7,1,1,0}}},
    drum={rate=8000,len=.7,loud=1.2,{'knock',count=1,hz={74,74},bend=.7,fall=.24,over=skin,snap=1.8},{'knock',vol=.35,count=1,hz={430,430},fall=.08,over=bronze,snap=1.2}},
    turn={rate=8000,len=.8,loud=1.1,{'air',hz={0,260,.4,900,1,220},wide=.9,env={0,0,.35,1,1,0}},{'knock',at=.02,vol=1,count=1,hz={58,58},bend=.6,fall=.24,over=skin,snap=2}},
    laugh={rate=8000,len=1,loud=1.05,{'throat',hz={0,150,.1,190,.16,120,.26,180,.34,116,.44,168,.52,108,.64,150,.74,96,1,78},mouth={0,'h',.08,'a',.17,'h',.26,'a',.35,'h',.44,'o',.54,'h',.64,'o',.8,'h',1,'h'},long=1.65,rough=.3,half=.2,breath=.35,drive=1.8,env={0,0,.08,1,.17,.15,.26,1,.35,.15,.44,.9,.53,.12,.64,.7,.76,.1,1,0}}}}
end
function S.music(themes,lands)
  themes.greek_court={like='sand',key='D dor',bpm=80,hall=2.2,
    parts={tune={'harp',vol=.9,pan=-.15,room=.4},drum={'drum',vol=.3,beat='D...t...|D...t.t.',room=.5}},
    A={chords='Dm | Dm | C | Dm | F | C | G | Dm',
      tune='d2ef a2f2 | d2A2 d4 | e2dc g2e2 | d6z2 | c2fg a2f2 | g2ec e2c2 | B2cd g2d2 | d6z2',
      second='z8 | z4 f4 | g4 c4 | a6z2 | z4 c4 | e4 g4 | d4 b4 | f6z2'},
    B={chords='Am | G | F | C | Dm | Am | G | Dm',
      tune='C4 A4 | D4 B4 | F4 A4 | E6z2 | A4 F4 | E4 C4 | B4 G4 | F6z2',
      second='a3g e2c2 | b3a g2d2 | a3g f2c2 | g6z2 | f3e d2A2 | c3d e2a2 | g3e d2B2 | A6z2'}}
  themes.greek_maze={like='blight',key='C min',bpm=60,hall=2.6,
    A={chords='Cm | Db | Cm | G | Cm | Ab | G | Cm',
      tune="g4 e2c2 | _d6A2 | c4 e2g2 | =B6z2 | e4 g2c'2 | c'4 a2e2 | d4 =B2G2 | c6z2",
      second='C,4 E,4 | F,4 _D,4 | G,4 C,4 | D,4 G,4 | C4 G,4 | A,4 E,4 | G,4 =B,,4 | E,6z2'},
    B={chords='Fm | Cm | Db | Ab | Fm | Cm | Ddim | G',
      tune="a4 f2c2 | g4 e2c2 | f4 _d2A2 | e6z2 | c'4 a2f2 | e4 c2G2 | f4 a2f2 | g6z2",
      second='F,4 A,4 | E,4 C,4 | _D,4 F,4 | C4 A,4 | A,4 F,4 | G,4 E,4 | D4 A,4 | =B,6z2'}}
  themes.greek_hollow={like='vale',key='A dor',bpm=64,
    parts={tune={'pipe',vol=.5,pan=-.2,room=.5}},
    I={chords='Am | G | Am | Em'},
    A={chords='Am | D | Am | Em | C | D | Em | Am',
      tune="e2c A2c | d2f a2f | e2c e2a | g3 e3 | e2g c'2g | f2d a2f | g2e B2G | A3-A2z",
      second='A3 E3 | A3 d3 | c3 A3 | B3 G3 | g3 e3 | d6 | B3 G3 | E3-E2z'},
    B={chords='C | G | D | Em | C | G | D | Am',
      tune="c'2g e2g | b2g d2g | a2f d2f | e3 B3 | g2e c2e | d2B G2B | A2d f2d | e3-e2z",
      second='e3 c3 | d3 B3 | f3 A3 | G3 E3 | e3 G3 | B3 D3 | F3 A3 | c3-c2z'},
    C={chords='Am | Em | D | Am | C | G | Em | E',
      tune=false,
      second='e2d c2A | B2G E3 | F2A d2A | c3-c2z | g2e c2e | d2B G2B | B2e g2e | ^g3-g2z',harp={pick='1-3-5-|1-4-3-'}}}
end
-- The sounds at rest: where, the name and how often.
local wait,at=5,{x=0,y=0}
function S.rest(C,dt)
  wait=wait-dt
  if wait>0 then return end
  wait=6+rnd()*9
  local G,P=C.G,C.P
  local h=G.hero
  local name
  if h.y>=C.LAND then
    local l=C.level(P.court)
    if l then name=l==3 and rnd()<.5 and 'greek_pebble' or 'longland_wind' elseif C.level(P.hollow) then name=rnd()<.6 and 'sheep_call' or 'longland_wind' end
  elseif P.pasture and (h.x-P.pasture[1])^2+(h.y-P.pasture[2])^2<500 or P.camp and (h.x-P.camp[1])^2+(h.y-P.camp[2])^2<400 then name='sheep_call'
  elseif P.ring and (h.x-P.ring[1])^2+(h.y-P.ring[2])^2<900 then name='longland_wind' end
  if name then at.x,at.y=h.x+rnd(-7,7),h.y+rnd(-7,7) G.sound(name,at,.8,.88+rnd()*.24,18) end
end
return S
