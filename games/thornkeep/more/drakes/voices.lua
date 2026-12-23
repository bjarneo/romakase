-- The sounds of the dragons: a snore, a snort, a cloud that hisses, ice that grows and the wire on the rock. voices.lua explains the
-- numbers. The dragons themselves have the voices drake and dragon.
return function(specs,families)
  families.drakes={loud=1,
    -- A large chest that sleeps: a slow breath in, and a longer one out with a rattle in the throat.
    snore={rate=8000,len=2.3,loud=.75,{'throat',hz={0,38,.35,52,.45,40,1,29},mouth={0,'m',.35,'o',.5,'u',1,'m'},long=2,rough={0,.25,.4,.5,1,.3},half=.3,breath=.5,flutter={{0,11,.4,17,1,8},{0,.3,.4,.6,1,.8}},drive=2,env={0,0,.3,.7,.42,.1,.6,1,1,0}},
      {'air',vol=.35,hz={0,300,.35,900,.45,500,1,220},wide=.8,flutter={9,.4},env={0,0,.3,.8,.42,.1,.6,1,1,0}}},
    snort={rate=16000,len=.42,loud=.7,{'air',hz={0,700,.2,1900,1,400},wide=.9,flutter={38,.5},env={0,0,.08,1,.4,.5,1,0}},{'throat',vol=.6,hz={0,70,.3,110,1,48},mouth={0,'u',.3,'o',1,'m'},long=1.8,rough=.5,breath=.6,drive=2,env={0,0,.1,1,1,0}}},
    hiss={rate=16000,len=1.3,loud=.45,{'air',hz={0,3400,.3,5200,1,1900},wide=.8,flutter={7,.3},env={0,0,.12,1,.5,.5,1,0}},{'knock',vol=.3,rate={0,20,1,5},hz={300,900},bend=1.8,fall=.02,loose=.9,env={0,1,1,.2}}},
    ice={rate=16000,len=.6,loud=.55,{'knock',rate={0,70,.4,34,1,8},hz={1800,5600},fall=.022,over={1,1,2.76,.5,5.4,.2},loose=.9,snap=.6,bend=.8,env={0,.6,.3,1,1,.1}},{'air',vol=.35,hz={0,4800,1,2400},wide=.5,env={0,0,.2,1,1,0}}},
    -- The copper wire sings in the wind of a storm.
    wire={rate=8000,len=2.4,loud=.8,far=30,{'knock',count=3,rate=2.4,len=2.2,hz={196,196},tune={0,1,.3,1.5,.6,2,1,2},fall=.8,over={1,1,2,.6,3.01,.5,4.03,.3,5.1,.2},snap=.3},{'air',vol=.3,hz={0,700,.5,1500,1,600},wide=.3,shake={5,.05},env={0,0,.3,1,1,0}}}}
end
