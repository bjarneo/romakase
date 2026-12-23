-- The voices of the creatures and the sounds of the pack plains. synth.lua explains the layers.
return function(specs,families)
  local cry,soft,quick={0,0,.06,1,.5,.7,1,0},{0,0,.3,1,.6,.8,1,0},{0,0,.05,1,.5,.5,1,0}
  local rise={0,0,.3,.5,.65,1,.8,.8,1,0}
  -- A deep voice of a person with the breath of a horse behind it.
  families.centaur={size=3,step='hoof',
    call={rate=11025,len=.95,{'throat',hz={0,150,.15,232,.5,206,.8,170,1,112},mouth={0,'h',.12,'e',.4,'o',.8,'a',1,'h'},long=1.18,rough=.2,breath=.25,env=cry},{'air',at=.62,len=.33,vol=.5,hz={0,700,.3,1200,1,420},wide=1.5,flutter={26,.7},env=quick}},
    hurt={rate=11025,len=.32,{'throat',hz={0,190,.15,262,.5,220,1,120},mouth={0,'h',.25,'a',1,'h'},long=1.15,rough=.32,breath=.3,env=cry}},
    blow={rate=11025,len=.46,{'throat',hz={0,128,.25,196,.6,232,1,126},mouth={0,'h',.3,'a',1,'o'},long=1.18,rough=.35,half=.15,breath=.5,drive=1.6,env=rise},{'air',vol=.4,hz={0,520,.3,1000,1,380},wide=1.4,flutter={28,.6},env=quick}},
    fall={rate=11025,len=1.1,{'throat',hz={0,236,.1,300,.4,214,.8,120,1,78},mouth={0,'a',.5,'o',1,'u'},long=1.2,rough={0,.15,1,.4},breath=.3,shake={6,{0,.01,1,.06}},env=cry}}}
  -- A laugh in short steps that climbs, a yelp, a growl and a whine.
  local laugh={0,0,.04,1,.1,.15,.14,1,.21,.15,.25,1,.32,.12,.36,1,.44,.12,.48,1,.58,.12,.63,.9,.8,.1,.86,.6,1,0}
  families.hyena={size=2,step='step_paw',loud=.9,
    call={rate=11025,len=1.15,far=26,{'throat',hz={0,420,.05,620,.12,470,.16,720,.24,500,.28,800,.36,520,.4,860,.5,560,.66,780,.86,640,1,380},mouth={0,'i',.5,'e',1,'i'},long=.95,open=.45,bright=.85,rough=.3,breath=.2,env=laugh}},
    hurt={rate=11025,len=.26,{'throat',hz={0,620,.2,1180,.5,980,1,520},mouth={0,'e',.4,'i',1,'e'},long=1,rough=.25,breath=.2,env=cry}},
    blow={rate=8000,len=.5,{'throat',hz={0,84,.5,124,1,88},mouth={0,'m',.4,'e',1,'a'},long=1.25,bright=.7,rough=.6,half=.25,breath=.5,flutter={30,.5},drive=1.8,env=rise}},
    fall={rate=11025,len=.85,{'throat',hz={0,760,.15,980,.5,620,1,260},mouth={0,'i',.5,'e',1,'u'},long=1.05,rough={0,.2,1,.5},breath=.25,shake={9,.05},env=cry}}}
  families.bison={size=3,step='step_heavy',
    call={rate=8000,len=1.1,{'throat',hz={0,58,.3,82,.7,70,1,46},mouth={0,'m',.3,'u',.7,'o',1,'m'},long=1.9,rough=.45,half=.3,breath=.8,flutter={18,.3},env=soft}},
    hurt={rate=8000,len=.45,{'throat',hz={0,96,.2,140,1,74},mouth={0,'o',.4,'a',1,'o'},long=1.7,rough=.4,breath=.7,drive=1.6,env=cry}},
    blow={rate=8000,len=.6,{'air',hz={0,420,.3,900,1,300},wide=1.7,flutter={{0,28,1,16},.8},env=quick},{'throat',vol=.6,hz={0,54,.5,78,1,50},mouth={0,'m',.5,'o',1,'m'},long=1.9,rough=.5,half=.3,breath=.8,env=rise}},
    fall={rate=8000,len=1.2,{'throat',hz={0,112,.2,96,.7,62,1,36},mouth={0,'a',.5,'o',1,'m'},long=1.9,rough=.4,breath=.8,env=cry}}}
  -- A short bark through the nose warns the herd.
  families.antelope={size=2,step='hoof',loud=.7,
    call={rate=11025,len=.24,{'throat',hz={0,480,.2,720,1,420},mouth={0,'i',1,'e'},long=.9,rough=.4,breath=.7,env=quick},{'air',vol=.7,hz={0,1400,1,2400},wide=1,env=quick}},
    hurt={rate=11025,len=.3,{'throat',hz={0,620,.3,900,1,480},mouth={0,'e',1,'a'},long=.95,rough=.3,breath=.3,env=cry}},
    blow={rate=11025,len=.24,{'air',hz={0,900,.4,2000,1,900},wide=1.4,env=quick}},
    fall={rate=11025,len=.55,{'throat',hz={0,720,.2,820,1,300},mouth={0,'e',.5,'a',1,'o'},long=.95,rough=.3,breath=.4,shake={9,.05},env=cry}}}
  families.vulture={size=2,wing='wing_soft',loud=.55,
    call={rate=11025,len=.8,{'throat',tones={1,.6,.3,0},hz={0,860,.2,1180,.6,940,1,560},bright=.3,rough=.6,breath=.4,flutter={36,.5},env=quick}},
    hurt={rate=11025,len=.2,{'throat',tones={1,.6,.3,0},hz={0,1100,.3,1500,1,700},bright=.3,rough=.6,breath=.4,env=quick}},
    blow={rate=11025,len=.3,{'air',hz={0,900,.5,1900,1,800},wide=1.4,flutter={34,.6},env=quick}},
    fall={rate=11025,len=.5,{'throat',tones={1,.6,.3,0},hz={0,1200,1,420},bright=.3,rough=.6,breath=.4,env=quick}}}
  -- A roar with the scream of a bird above it.
  families.tiger={size=3,step='step_paw',loud=1.05,wing='wing_large',
    call={rate=11025,len=1.4,tail=.15,far=30,{'throat',hz={0,92,.2,148,.5,164,.8,118,1,66},mouth={0,'u',.2,'a',.6,'a',.85,'o',1,'u'},long=1.75,bright=.8,rough=.5,half=.3,breath=.8,flutter={24,.4},drive=2,env=cry},{'throat',vol=.28,at=.1,len=.9,tones={1,.5,.2,0},hz={0,1200,.3,1700,1,900},rough=.5,breath=.3,env=quick}},
    hurt={rate=11025,len=.4,{'throat',hz={0,170,.2,260,1,120},mouth={0,'e',.3,'a',1,'o'},long=1.55,rough=.45,breath=.6,drive=1.8,env=cry}},
    blow={rate=8000,len=1,{'throat',hz={0,60,.4,92,.8,150,1,96},mouth={0,'m',.4,'u',.8,'a',1,'o'},long=1.8,rough=.55,half=.35,breath=.8,flutter={26,.45},drive=2,env={0,0,.2,.5,.6,.7,.85,1,1,0}}},
    fall={rate=8000,len=1.3,{'throat',hz={0,210,.15,180,.5,104,1,48},mouth={0,'a',.4,'o',1,'u'},long=1.8,rough=.4,breath=.7,drive=1.6,env=cry}}}
  -- Many thin breaths together, and below them the voice of a woman who does not speak loudly.
  families.medusa={size=3,step='step',
    call={rate=11025,len=1.5,tail=.15,far=28,{'air',hz={0,2600,.2,4600,.6,4100,1,2200},wide=.9,flutter={17,.4},env=soft},{'throat',vol=.6,at=.15,len=1.15,hz={0,232,.3,294,.7,262,1,174},mouth={0,'h',.3,'a',.7,'o',1,'u'},long=1.02,breath=.5,rough=.08,shake={5,.02},env=soft}},
    hurt={rate=11025,len=.42,{'throat',hz={0,392,.2,520,1,300},mouth={0,'h',.3,'a',1,'e'},long=.95,rough=.2,breath=.35,env=cry},{'air',vol=.6,hz={0,4800,1,2400},wide=.8,env=quick}},
    blow={rate=11025,len=.5,{'air',hz={0,1800,.7,4400,1,3200},wide=1,flutter={24,.4},env=rise},{'throat',vol=.5,hz={0,262,.6,370,1,262},mouth={0,'h',.5,'a',1,'e'},long=.98,breath=.4,rough=.15,env=rise}},
    fall={rate=11025,len=1.8,tail=.15,{'throat',hz={0,440,.12,494,.45,330,.8,220,1,147},mouth={0,'a',.5,'o',1,'u'},long=1,breath={0,.3,1,.9},rough={0,.08,1,.25},shake={5,{0,.01,1,.05}},env=cry},{'air',vol=.6,at=.3,len=1.4,hz={0,4600,1,900},wide=.9,flutter={{0,20,1,7},.5},env=soft}},
    -- The snakes, the light that opens, and the small sound of stone that grows.
    hiss={rate=11025,len=1.5,loud=.8,{'air',hz={0,3200,.5,5000,1,4300},wide=.8,flutter={{0,9,1,26},.6},env={0,0,.25,.6,.9,1,1,0}}},
    light={rate=8000,len=1.8,loud=.7,{'throat',tones={1,.2,.4,.1},bright=0,hz={0,392,.2,784,1,740},env={0,0,.12,1,.6,.7,1,0}},{'throat',vol=.7,tones={1,.1,.3,0},bright=0,hz={0,554,.2,1108,1,1046},env={0,0,.12,1,.6,.5,1,0}}},
    tick={rate=11025,len=.18,loud=.8,{'knock',count=3,loose=.5,len=.12,hz={900,1700},fall=.01,over={1,1,2.3,.6,3.7,.4}}}}
  families.plains={
    -- A hoof over dry ground.
    scrape={rate=11025,len=.34,loud=1,{'air',hz={0,900,.5,1700,1,600},wide=1.4,grit={90,.7},env={0,0,.2,1,.7,.6,1,0}},{'knock',at=.2,vol=.8,count=1,hz={170,240},fall=.03}},
    hooves={rate=8000,len=2.2,loud=1,{'knock',rate={0,13,.5,19,1,11},hz={66,120},fall=.045,over={1,1,1.7,.5},loose=.6,env={0,.3,.2,1,.7,1,1,0}},{'air',vol=.3,hz={0,300,1,240},wide=1.5,env=soft}},
    -- Two notes of a horn made of horn.
    horn={rate=11025,len=1.9,tail=.2,loud=1,far=40,{'throat',tones={1,.7,.5,.3},bright=.4,hz={0,140,.05,146,.4,147,.45,196,.9,196,1,185},rough=.06,breath=.12,env={0,0,.05,1,.4,.8,.44,.5,.5,1,.85,.8,1,0}}},
    post={rate=11025,len=.8,loud=.6,{'knock',count=1,hz={523,523},fall=.2,over={1,1,2.76,.4,5.4,.1}},{'knock',at=.12,count=1,hz={784,784},fall=.25,over={1,1,2.76,.4,5.4,.1}}},
    stuck={rate=8000,len=.5,loud=.9,{'knock',count=1,hz={92,92},fall=.09,over={1,1,1.6,.6,2.8,.3},snap=2},{'air',vol=.8,hz={0,1600,1,300},wide=1.5,grit={60,.5},env=quick}}}
end
