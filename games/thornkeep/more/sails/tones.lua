-- The sounds of Black Sails and its music. synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local T={}
local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24,4.05,.14}
function T.voices(specs,families)
  if not families then return end
  families.sails={loud=1,
    -- A ship bell below water: one slow stroke with a tail.
    bell={rate=8000,len=1.7,loud=.85,far=40,{'knock',count=1,hz={247,247},fall=.5,over=bell,snap=.8},{'air',vol=.18,hz={0,300,.5,520,1,200},wide=.6,env={0,0,.3,1,1,0}}},
    -- The horn of the Hungry Tooth: a cow horn with a throat of orcs behind it.
    horn={rate=8000,len=1.9,loud=1.1,tail=.2,far=60,{'throat',tones={1,.8,.62,.5,.3},hz={0,68,.12,96,.7,98,.86,122,1,74},bright=.7,rough=.18,half=.2,breath=.35,drive=2.2,flutter={9,.12},env={0,0,.1,1,.8,.9,1,0}}},
    -- A word that goes down through the water.
    name={rate=8000,len=1.6,loud=.9,{'throat',hz={0,110,.3,146,.6,98,1,62},mouth={0,'h',.2,'a',.45,'u',.7,'a',1,'m'},long=1.5,rough=.1,half=.3,breath=.4,shake={5,.02},env={0,0,.12,1,.7,.7,1,0}},{'knock',vol=.5,at=.5,count=1,hz={165,165},fall=.5,over=bell,snap=.4}},
    -- A cough as large as a house.
    cough={rate=8000,len=.9,loud=1,{'throat',hz={0,70,.1,120,.35,60,.5,110,1,44},mouth={0,'h',.12,'o',.4,'h',.55,'o',1,'h'},long=2.1,rough=.6,half=.3,breath=1.2,drive=2,env={0,0,.05,1,.35,.05,.5,.9,1,0}}},
  }
end
function T.music(themes)
  themes.sails_kraken={like='boss',fight=true,key='F min',bpm=124,
    I={chords='Fm | Fm'},
    A={chords='Fm | Bbm | Fm | C | Db | Ab | Bbm | C',
      tune='F3G A2c2 | B3A F2D2 | C3D C2A,2 | =E4 G4 | F3E D2A,2 | E3F A2c2 | D3E F2B2 | G6z2',
      second='a4 c4 | d4 b4 | a4 f4 | g4 c4 | a4 f4 | c4 e4 | f4 d4 | =e6z2'},
    B={chords='Db | Ab | Eb | Fm | Db | Eb | C | C',
      tune='A3B A2F2 | c3B A2E2 | B3A G2B2 | F6z2 | D3E F2A2 | G3A B2G2 | G3F =E2C2 | G6z2',
      second='f4 d4 | e4 c4 | g4 b4 | c6z2 | f4 a4 | b4 e4 | =e4 g4 | =e6z2'}}
  themes.sails_deep={like='boss',fight=true,key='C phr',bpm=104,hall=1.8,
    parts={run={'strings',vol=1.2,pan=.1,low=48,room=.4,pick='1-2-1-3-|1-2-3-1-',fall=.6}},
    I={chords='Cm | Db'},
    A={chords='Cm | Db | Cm | Db | Fm | Cm | Db | Cm',
      tune='G4 C4 | A4 F4 | G3A G2E2 | F4 D4 | c4 A4 | G4 E4 | F3E D2A,2 | C6z2',
      second='e4 g4 | f4 d4 | c8 | a4 f4 | f4 c4 | e4 c4 | a4 f4 | g6z2'},
    B={chords='Ab | Bbm | Db | Cm | Ab | Bbm | Db | Cm',
      tune='E4 A4 | D4 F4 | A4 F4 | G6z2 | c4 A4 | B4 F4 | A3G F2D2 | E6z2',
      second='c4 e4 | b4 d4 | f4 a4 | e6z2 | e4 c4 | d4 b4 | f4 a4 | c6z2'}}
  themes.sails_wreck={like='weald',key='B min',bpm=60,rest=22,hall=3,
    parts={drum={'kettle',vol=.3,beat='b.....|......|...b..|......',room=.7}},
    A={chords='Bm | G | D | A | Bm | Em | F# | Bm',
      tune='F2B2c2 | d4 B2 | A3G F2 | E4 A2 | F2B2d2 | e3d B2 | c3B ^A2 | B6',
      second='D4 B,2 | G,4 D2 | F4 D2 | C4 E2 | D4 F2 | E4 G2 | F4 C2 | D6'},
    B={chords='D | A | Bm | F#m | G | D | Em | F#',
      tune='f3e d2 | e3d c2 | d3c B2 | c6 | B3c d2 | A3B d2 | g3f e2 | ^A6',
      second='A,4 D2 | C4 A,2 | B,4 F2 | A,6 | D4 G,2 | F,4 A,2 | B,4 G,2 | C6'},
    C={chords='Bm | Bm | F#m | F#m | G | G | F# | F#',
      tune=false,
      second='B,3C D2 | F6 | A3G F2 | C6 | B,3C D2 | G4 B,2 | ^A,6 | F6',harp={pick='1.....|3.....'}}}
end
return T
