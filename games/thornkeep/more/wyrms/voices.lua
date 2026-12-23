-- The voice of Orm the Elder, and the sounds of his cave. voices.lua explains the numbers.
return function(specs,families)
  local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24,4.05,.14}
  local rise,cry={0,0,.65,1,1,0},{0,0,.06,1,.5,.7,1,0}
  -- He is older than the stair. His call is two songs in one throat, and the stone answers.
  families.elder={size=6,loud=1.45,step='step_giant',
    call={rate=8000,len=2.15,tail=.4,wet=.9,far=46,
      {'throat',tones={1,.9,.75,.6},hz={0,38,.18,74,.4,58,.62,104,1,31},mouth={0,'m',.15,'u',.4,'o',.64,'a',1,'u'},long=2.1,damp=1.3,bright=.45,rough=.22,half=.3,breath=.12,shake={2.4,.03},drive=2.8,env={0,0,.14,.9,.42,.6,.64,1,1,0}},
      {'throat',vol=.5,tones={1,.5,.3,.2},hz={0,152,.18,296,.4,232,.62,416,1,124},mouth={0,'u',.62,'o',1,'u'},long=1.5,bright=.4,breath=.2,shake={2.4,.03},env={0,0,.2,.7,.42,.4,.66,1,1,0}},
      {'knock',at=1.5,len=1,vol=.35,rate={0,13,1,4},hz={90,190},fall=.05,over={1,1,1.6,.4},loose=.8,env={0,1,1,.2}}},
    hurt={rate=8000,len=.75,tail=.2,{'throat',tones={1,.9,.7,.5},hz={0,84,.22,148,1,60},mouth={0,'o',.3,'a',1,'u'},long=2.1,damp=1.2,bright=.5,rough=.4,half=.3,breath=.25,drive=2.8,env=cry},{'air',vol=.6,hz={0,900,.2,2300,1,600},wide=.6,env=cry}},
    blow={rate=8000,len=1.2,tail=.2,{'throat',tones={1,.9,.7,.5},hz={0,40,.65,118,1,52},mouth={0,'m',.4,'u',.65,'a',1,'o'},long=2.1,damp=1.2,bright=.5,rough=.3,half=.3,breath=.2,drive=2.8,env=rise},{'air',vol=.7,hz={0,420,.65,2400,1,800},wide=.6,flutter={9,.3},env=rise}},
    fall={rate=8000,len=2.1,tail=.45,wet=1,{'throat',tones={1,.9,.75,.6},hz={0,132,.1,118,.5,56,1,22},mouth={0,'a',.35,'o',.75,'u',1,'m'},long=2.1,damp=1.2,bright=.45,rough={0,.2,1,.5},half=.3,breath=.2,shake={2,{0,.02,1,.09}},drive=2.8,env={0,0,.04,1,.55,.75,1,0}},
      {'knock',at=1.7,len=1.1,vol=.7,rate={0,22,1,3},hz={70,260},fall=.06,over={1,1,1.7,.5,2.6,.3},loose=.9,snap=1,env={0,1,1,.1}}}}
  families.stair={loud=1,
    -- The stone hums when a great body goes through it.
    rumble={rate=8000,len=2.3,loud=.9,{'air',hz={0,60,.5,120,1,55},wide=1.2,grit={34,.7},env={0,0,.45,1,.8,.8,1,0}},{'throat',vol=.5,hz={0,27,.5,38,1,25},mouth={0,'u',1,'u'},long=2.4,rough=.5,env={0,0,.4,1,1,0}},{'knock',vol=.4,rate={0,4,.5,15,1,5},hz={120,420},fall=.03,over={1,1,1.7,.5},loose=.9,env={0,.2,.5,1,1,.2}}},
    crack={rate=16000,len=.5,loud=.8,{'knock',rate={0,46,.3,20,1,8},hz={900,3400},fall=.018,over={1,1,2.3,.5,4.1,.3},loose=.9,snap=1.2,bend=.7,env={0,1,.3,.6,1,.1}},{'knock',count=1,vol=.7,hz={310,310},fall=.09,bend=2.2,over={1,1,1.5,.4},snap=1.5}},
    shatter={rate=16000,len=1,loud=1,{'knock',rate={0,90,.3,42,1,10},hz={700,4600},fall=.03,over={1,1,2.76,.5,5.4,.2},loose=.9,snap=.8,env={0,1,.3,.7,1,.1}},{'air',vol=.8,hz={0,2600,1,500},wide=1.6,env={0,0,.02,1,.3,.5,1,0}},{'knock',count=1,hz={96,96},fall=.2,bend=1.8,over={1,1,1.6,.5},snap=1}},
    bell={rate=8000,len=2.55,loud=1.1,far=60,{'knock',count=1,len=2.55,hz={131,131},fall=.75,over=bell,snap=.8},{'knock',count=1,at=.02,len=2,vol=.3,hz={786,786},fall=.4,over={1,1,2.76,.4},snap=.2}},
    -- The hum of the ground close to a trail.
    hum={rate=8000,len=1.8,loud=.4,{'throat',tones={.6,1,.4,.1},hz={0,74,.5,82,1,70},mouth={0,'u',.5,'o',1,'u'},long=2,bright=.45,shake={3,.04},env={0,0,.4,1,1,0}}}}
end
