-- The voices of the animals of the mire, and the sounds of the village.
-- synth.lua explains the layers. The sound thread loads this file too, so it has no other module at the top.
local S={}
local skin={1,1,1.59,.7,2.14,.5,2.65,.3}
local wood={1,1,2.7,.5,5.1,.25}
local cry={0,0,.06,1,.5,.7,1,0}
function S.voices(specs,families)
  -- The crocodile: a hiss, then a low roll in the throat.
  families.crocodile={size=4,loud=1.05,step='step_heavy',
    call={rate=8000,len=1.2,far=30,{'throat',hz={0,38,.3,52,1,34},mouth={0,'m',.4,'o',1,'u'},long=2.2,bright=.5,rough=.6,half=.4,breath=.5,flutter={21,.7},drive=2,env={0,0,.2,1,.7,.9,1,0}}},
    hurt={rate=8000,len=.45,{'air',hz={0,1800,1,700},wide=1,env=cry},{'throat',vol=.7,hz={0,70,.3,92,1,46},mouth={0,'a',1,'h'},long=2,rough=.6,half=.3,breath=.6,drive=2,env=cry}},
    blow={rate=8000,len=.5,{'air',len=.34,hz={0,900,1,2200},wide=.9,env={0,0,.6,1,1,0}},{'knock',at=.3,vol=1,count=1,hz={210,210},fall=.03,over=wood,snap=3}},
    fall={rate=8000,len=1.4,{'throat',hz={0,86,.2,96,1,28},mouth={0,'a',.5,'o',1,'m'},long=2.2,rough={0,.4,1,.8},half=.4,breath={0,.4,1,1.2},drive=1.8,env=cry},{'knock',at=.9,len=.5,vol=.8,count=1,hz={64,64},fall=.12,over=skin,snap=1.4}}}
  -- The frog: a bag of air and a cheerful bass.
  families.giantfrog={size=3,loud=1,step='step_heavy',
    call={rate=8000,len=.9,far=30,{'throat',hz={0,72,.4,88,.5,0,.56,0,.6,96,1,70},mouth={0,'o',.45,'u',.6,'a',1,'o'},long=1.7,bright=.55,rough=.5,flutter={34,.8},drive=1.8,env={0,0,.08,1,.44,.9,.5,0,.56,0,.64,1,.92,.8,1,0}}},
    hurt={rate=8000,len=.35,{'throat',hz={0,190,.3,250,1,120},mouth={0,'e',.5,'a',1,'u'},long=1.4,rough=.4,flutter={40,.5},drive=1.6,env=cry}},
    blow={rate=8000,len=.4,{'throat',len=.3,hz={0,84,.6,150,1,96},mouth={0,'m',.7,'o',1,'a'},long=1.6,rough=.4,drive=1.6,env={0,0,.5,1,1,0}},{'air',at=.2,len=.2,vol=.5,hz={0,600,1,1800},wide=.7,env={0,0,.3,1,1,0}}},
    fall={rate=8000,len=1,{'throat',hz={0,130,.2,140,1,40},mouth={0,'a',.4,'o',1,'u'},long=1.8,rough=.5,flutter={{0,34,1,9},.8},breath={0,.2,1,.9},drive=1.6,env=cry}}}
  families.marshheron={size=2,loud=.9,
    call={rate=11025,len=.6,far=30,{'throat',hz={0,320,.3,420,1,260},mouth={0,'a',.5,'e',1,'a'},long=.8,rough=.75,breath=.6,flutter={46,.6},env={0,0,.06,1,.7,.8,1,0}}},
    hurt={rate=11025,len=.3,{'throat',hz={0,480,.3,560,1,300},mouth={0,'a',1,'e'},long=.75,rough=.7,breath=.6,env=cry}},
    fall={rate=11025,len=.6,{'throat',hz={0,460,.2,500,1,190},mouth={0,'a',1,'u'},long=.8,rough=.8,breath=.8,flutter={30,.6},env=cry}}}
  -- The ridge lizard: a chuckle with the mouth closed.
  families.ridgelizard={size=4,loud=.95,step='step_heavy',
    call={rate=8000,len=.9,far=26,{'throat',hz={0,120,.2,170,.45,130,.6,190,1,110},mouth={0,'m',.3,'o',.5,'m',.7,'a',1,'m'},long=1.7,rough=.35,flutter={16,.7},breath=.3,drive=1.5,env={0,0,.1,1,.45,.5,.6,1,1,0}}},
    hurt={rate=8000,len=.4,{'throat',hz={0,210,.25,280,1,140},mouth={0,'a',1,'u'},long=1.6,rough=.45,breath=.4,drive=1.8,env=cry}},
    blow={rate=8000,len=.45,{'throat',hz={0,96,.6,150,1,90},mouth={0,'m',.6,'a',1,'o'},long=1.7,rough=.4,half=.2,breath=.5,drive=1.8,env={0,0,.5,1,1,0}}},
    fall={rate=8000,len=1.2,{'throat',hz={0,200,.2,220,1,54},mouth={0,'a',.5,'o',1,'m'},long=1.8,rough={0,.3,1,.6},breath={0,.3,1,1},drive=1.6,env=cry}}}
  families.reed={loud=1,
    throw={rate=8000,len=0.28,loud=.7,{'air',hz={0,700,.4,1900,1,600},wide=.6,env={0,0,.3,1,1,0}}},
    stick={rate=8000,len=0.45,loud=1,{'knock',count=1,hz={180,180},fall=.05,over=wood,snap=2.4},{'knock',at=.04,vol=.6,rate={0,30,1,20},hz={330,360},fall=.05,over=wood,snap=.4,env={0,1,1,0}}},
    rope={rate=8000,len=0.5,loud=.6,{'air',hz={0,500,.25,1100,.5,500,.75,1200,1,600},wide=.5,env={0,0,.2,1,.45,.3,.7,1,1,0}}},
    catch={rate=8000,len=0.3,loud=.8,{'knock',count=3,rate=22,hz={300,460},fall=.03,over=wood,snap=1.6,loose=.4},{'air',vol=.5,hz={0,1400,1,500},wide=.8,env={0,1,1,0}}},
    pipe={rate=8000,len=0.2,loud=.6,{'air',hz={0,2400,1,900},wide=.4,env={0,0,.08,1,1,0}},{'knock',vol=.5,count=1,hz={520,520},fall=.02,over=wood,snap=1}},
    sleep={rate=8000,len=0.6,loud=.5,{'throat',tones={1,.2,.1,0},hz={0,440,.5,330,1,247},bright=.2,breath=.1,env={0,0,.1,1,1,0}}},
    broken={rate=8000,len=0.45,loud=.8,{'throat',tones={1,.6,.4,.2},hz={0,392,.2,370,1,180},bright=.4,rough=.5,breath=.2,env=cry}},
    song={rate=8000,len=0.85,loud=.6,{'throat',tones={1,.4,.25,.1},hz={0,294,.12,330,.5,330,.62,392,1,370},bright=.3,rough=.04,breath=.12,shake={5.5,.012},env={0,0,.1,1,.8,.8,1,0}},{'throat',vol=.45,tones={1,.3,.1,0},hz={0,220,1,220},bright=.2,breath=.1,env={0,0,.1,1,.8,.8,1,0}}},
    shout={rate=8000,len=0.45,loud=.9,{'throat',tones={1,.7,.5,.3},hz={0,392,.2,523,1,392},bright=.5,rough=.15,breath=.2,env={0,0,.1,1,.7,.7,1,0}}},
    drum={rate=8000,len=0.75,loud=1.1,{'knock',count=1,hz={82,82},bend=.7,fall=.22,over=skin,snap=1.6},{'knock',at=.28,vol=.6,count=1,hz={110,110},bend=.8,fall=.12,over=skin,snap=1.2}},
    beat={rate=8000,len=.42,loud=.95,{'knock',count=1,hz={98,98},bend=.75,fall=.12,over=skin,snap=1.8},{'knock',at=.02,vol=.3,count=1,hz={420,420},fall=.03,over=wood,snap=1.4}},
    step={rate=8000,len=0.18,loud=.7,{'knock',count=2,rate=16,hz={620,820},fall=.03,over=wood,snap=1}},
    calm={rate=8000,len=1.1,loud=.7,{'throat',tones={1,.3,.1,0},hz={0,330,.3,330,.32,392,.6,392,.62,494,1,494},bright=.25,breath=.2,env={0,0,.06,1,.3,.7,.34,1,.6,.7,.66,1,1,0}}},
    horn={rate=8000,len=0.8,loud=.9,{'throat',tones={1,.7,.5,.3},hz={0,130,.15,175,.8,175,1,150},bright=.5,rough=.1,breath=.15,drive=1.5,env={0,0,.1,1,.8,.9,1,0}}},
    paint={rate=8000,len=0.35,loud=.5,{'air',hz={0,900,.5,1500,1,700},wide=1.1,grit={70,.6},env={0,0,.3,1,1,0}}},
    rustle={rate=9600,len=0.45,loud=.6,{'air',hz={0,1800,.5,3200,1,1500},wide=1.2,grit={55,.8},env={0,0,.2,1,.6,.6,1,0}}},
    ripple={rate=8000,len=0.7,loud=.8,{'knock',rate={0,9,.6,16,1,24},hz={200,420},bend=1.5,fall=.03,snap=.2,loose=.6,env={0,.5,.7,1,1,.6}}},
    tongue={rate=8000,len=0.32,loud=.8,{'air',len=.2,hz={0,500,1,2200},wide=.6,env={0,0,.6,1,1,0}},{'knock',at=.16,count=1,hz={260,260},bend=1.8,fall=.05,snap=1.4}},
    stamp={rate=8000,len=0.35,loud=1,{'knock',count=1,hz={74,74},bend=.6,fall=.1,over=skin,snap=2}},
    lizard={rate=8000,len=0.5,loud=.9,{'throat',hz={0,110,.3,160,1,90},mouth={0,'m',.4,'o',1,'m'},long=1.7,rough=.4,flutter={18,.7},breath=.3,drive=1.6,env={0,0,.15,1,1,0}}},
    wade={rate=8000,len=.3,loud=.6,{'air',hz={0,400,.4,900,1,300},wide=1.2,grit={40,.5},env={0,0,.2,1,1,0}}},
    carve={rate=8000,len=0.35,loud=.45,{'knock',count=3,rate=9,hz={700,900},fall=.02,over=wood,snap=2,loose=.3}},
    pour={rate=8000,len=0.45,loud=.7,{'knock',rate={0,14,1,26},hz={260,520},bend=1.4,fall=.03,snap=.3,loose=.7,env={0,.4,.3,1,1,.2}}},
    flies={rate=8000,len=0.5,loud=.35,{'throat',tones={1,.1,0,0},hz={0,1568,.3,1760,.6,1568,1,1976},bright=.1,breath=.2,shake={9,.03},env={0,0,.2,1,1,0}}},
    night={rate=9600,len=0.7,loud=.3,{'air',hz={0,4400,1,4300},wide=.18,flutter={{0,22,.5,30,1,20},.9},env={0,0,.3,1,.7,1,1,0}}}}
end
return S
