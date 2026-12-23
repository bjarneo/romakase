-- The voice of Surtar, and the sounds of his cave. voices.lua explains the numbers.
return function(specs,families)
  local iron={1,1,1.52,.8,2.33,.7,3.18,.5,4.42,.4,5.9,.25}
  local rock={1,1,1.46,.8,2.2,.7,3.4,.5}
  local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24,4.05,.14}
  local rise,cry={0,0,.65,1,1,0},{0,0,.06,1,.5,.7,1,0}
  -- He speaks with the breath of a furnace. Below the voice, a fire flutters.
  families.surtar={size=7,loud=1.4,step='step_giant',
    call={rate=8000,len=2.1,tail=.35,wet=.8,far=46,
      {'throat',tones={1,.95,.8,.6},hz={0,30,.12,52,.3,44,.55,82,.8,66,1,24},mouth={0,'m',.15,'o',.4,'u',.55,'a',.85,'a',1,'u'},long=2.4,damp=1.2,bright=.55,rough=.5,half=.4,breath=.5,flutter={17,.3},drive=3,env={0,0,.12,.8,.34,.5,.56,1,.85,.8,1,0}},
      {'air',vol=.6,hz={0,240,.55,1500,1,300},wide=1.3,flutter={19,.5},env={0,0,.3,.3,.56,1,1,0}}},
    hurt={rate=8000,len=.7,tail=.15,{'throat',tones={1,.9,.7,.5},hz={0,66,.2,112,1,44},mouth={0,'o',.3,'a',1,'u'},long=2.4,bright=.6,rough=.6,half=.4,breath=.5,drive=3,env=cry},{'knock',vol=.6,count=1,hz={380,380},fall=.09,over=iron,snap=1.6}},
    blow={rate=8000,len=1.1,tail=.15,{'throat',tones={1,.9,.7,.5},hz={0,34,.65,92,1,46},mouth={0,'m',.4,'u',.65,'a',1,'o'},long=2.4,bright=.6,rough=.5,half=.4,breath=.4,drive=3,env=rise},{'air',vol=.8,hz={0,300,.65,2100,1,700},wide=1,flutter={21,.4},env=rise}},
    fall={rate=8000,len=2.15,tail=.35,wet=1,{'throat',tones={1,.9,.75,.6},hz={0,104,.1,92,.5,46,1,18},mouth={0,'a',.35,'o',.75,'u',1,'m'},long=2.4,bright=.5,rough={0,.4,1,.8},half=.4,breath={0,.3,1,1.2},flutter={{0,20,1,6},.4},drive=3,env={0,0,.04,1,.55,.7,1,0}},
      {'knock',at=1.6,len=.8,vol=.8,rate={0,20,1,4},hz={90,380},fall=.06,over=rock,loose=.9,snap=1,env={0,1,1,.1}}}}
  families.ff={loud=1,
    -- Chains, wheels and iron.
    chain={rate=11025,len=.5,loud=.8,{'knock',rate={0,34,.6,52,1,20},hz={520,1300},fall=.02,over=iron,snap=1.8,loose=.6,env={0,.4,.6,1,1,.1}},{'knock',vol=.8,at=.34,count=1,hz={160,160},fall=.09,over=iron,snap=2}},
    link={rate=11025,len=.22,loud=.65,{'knock',count=1,hz={1150,1320},fall=.05,over=iron,snap=2.6}},
    wheel={rate=8000,len=.45,loud=.6,{'air',hz={0,420,1,560},wide=.5,flutter={17,.8},grit={60,.8},env={0,0,.1,1,.85,.9,1,0}},{'knock',vol=.7,rate=9,hz={300,340},fall=.03,over=iron,snap=1.6}},
    lift={rate=8000,len=.45,loud=.5,{'knock',count=2,rate=6,hz={240,300},fall=.05,over=iron,snap=1.4},{'air',vol=.6,hz={0,160,1,240},wide=.8,grit={40,.7},env={0,0,.2,1,1,0}}},
    dock={rate=8000,len=.32,loud=.55,{'knock',count=1,hz={130,130},fall=.09,over=rock,snap=2},{'knock',at=.07,vol=.5,count=1,hz={620,700},fall=.05,over=iron,snap=1.4}},
    gate={rate=8000,len=.8,loud=1,{'air',hz={0,90,.6,160,1,70},wide=1.1,grit={26,.8},env={0,0,.15,1,.8,.9,1,0}},{'knock',vol=.6,rate={0,7,1,13},hz={150,420},fall=.04,over=iron,snap=1.6,loose=.6}},
    door={rate=8000,len=.5,loud=.8,{'air',hz={0,110,1,190},wide=1,grit={30,.8},env={0,0,.2,1,1,0}},{'throat',vol=.5,tones={1,.4,.3,.1},hz={0,196,1,294},bright=.3,shake={5,.01},env={0,0,.5,1,1,0}}},
    shield={rate=11025,len=.32,loud=.9,{'knock',count=1,hz={310,330},fall=.12,over=iron,snap=2.8},{'air',vol=.4,len=.06,hz={0,3600,1,1800},wide=1,env={0,1,1,0}}},
    plate={rate=8000,len=.4,loud=1,{'knock',rate={0,40,.3,18,1,5},hz={360,1500},fall=.04,over=iron,loose=.9,snap=2.2,env={0,1,1,.1}},{'knock',count=1,hz={82,82},fall=.16,over=rock,snap=2.4}},
    sword={rate=11025,len=.45,loud=.9,{'air',hz={0,380,.6,2400,1,900},wide=.8,flutter={24,.35},env={0,0,.6,1,1,0}},{'knock',vol=.35,at=.02,count=1,hz={410,410},fall=.2,over=iron,snap=.6}},
    shot={rate=11025,len=.28,loud=.95,{'knock',count=1,hz={180,180},fall=.06,over=rock,snap=3},{'air',at=.03,len=.24,vol=.7,hz={0,3200,1,900},wide=.6,env={0,1,1,0}}},
    -- Fire, ash and dark.
    ash={rate=8000,len=.3,loud=.5,{'air',hz={0,1500,1,600},wide=1.4,grit={70,.6},env={0,0,.2,1,1,0}}},
    burn={rate=8000,len=.7,loud=.95,{'air',hz={0,200,.2,900,1,260},wide=1.5,flutter={15,.5},env={0,0,.12,1,.5,.7,1,0}},{'knock',vol=.4,rate=22,hz={500,1700},fall=.008,over=rock,loose=.9,snap=1.4}},
    hiss={rate=11025,len=.4,loud=.7,{'air',hz={0,4200,1,2200},wide=1.2,flutter={30,.4},env={0,0,.08,1,1,0}}},
    glow={rate=8000,len=.45,loud=.6,{'throat',tones={1,.3,.5,.1},hz={0,392,.4,587,1,587},bright=.4,shake={6,.01},env={0,0,.2,1,1,0}}},
    snuff={rate=8000,len=.55,loud=.8,{'air',hz={0,2200,.8,220,1,120},wide=.9,env={0,0,.75,1,.86,.1,1,0}},{'throat',vol=.4,hz={0,120,.8,52,1,40},mouth={0,'o',1,'u'},long=1.9,rough=.4,env={0,0,.7,1,1,0}}},
    pray={rate=8000,len=.6,loud=.65,{'throat',tones={1,.8,.4,.2},hz={0,98,.3,104,.6,92,1,98},mouth={0,'m',.25,'o',.45,'m',.7,'a',1,'m'},long=1.6,rough=.3,half=.3,breath=.5,env={0,0,.15,1,.9,.8,1,0}}},
    rise={rate=8000,len=.85,loud=1,{'air',hz={0,70,.6,240,1,120},wide=1.3,grit={28,.7},env={0,0,.5,1,1,0}},{'knock',vol=.6,rate={0,6,1,18},hz={120,460},fall=.05,over=iron,loose=.8,snap=1.6}},
    -- Wings, beasts and the lake.
    wings={rate=8000,len=.42,loud=.8,{'air',hz={0,130,.35,420,1,110},wide=1.3,flutter={14,.2},env={0,0,.35,1,1,0}},{'air',vol=.35,at=.12,len=.2,hz={0,1500,1,800},wide=.8,env={0,0,.3,1,1,0}}},
    gryphon={rate=8000,len=.4,loud=.75,{'throat',hz={0,680,.15,1150,.6,980,1,560},mouth={0,'e',.3,'a',1,'o'},long=1.05,rough=.35,half=.2,breath=.3,env=cry}},
    ferry={rate=8000,len=.45,loud=.55,{'knock',rate={0,9,1,6},hz={700,1300},fall=.02,over=rock,snap=1.6,loose=.6},{'air',vol=.6,hz={0,200,1,300},wide=1,env={0,0,.4,1,1,0}}},
    bell={rate=8000,len=1.1,loud=1,far=60,{'knock',count=1,len=1.1,hz={174,174},fall=.42,over=bell,snap=.8}},
    ['end']={rate=8000,len=.9,loud=1.1,{'air',hz={0,300,.2,900,1,60},wide=1.6,env={0,0,.05,1,.4,.5,1,0}},{'throat',vol=.5,tones={1,.5,.3,.2},hz={0,147,.4,196,1,196},bright=.3,shake={4,.01},env={0,0,.5,1,1,0}}}}
end
