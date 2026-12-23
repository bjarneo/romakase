-- The voice of the gryphon and the sounds of a flight: a scream of an eagle above the breath of a lion, wings of an arm's length and more,
-- and the air that a flyer cuts. The game loads the family before the first take-off.
return function(specs,families)
  local cry={0,0,.05,1,.5,.75,1,0}
  families.gryphon={size=4,loud=.95,step='step_paw',wing='gryphon_stroke',
    -- The scream falls, and a growl from the chest carries it.
    call={rate=16000,len=1.15,tail=.25,far=26,
      {'throat',tones={1,.62,.4,.2},hz={0,1050,.07,1980,.2,2160,.5,1840,.8,1420,1,980},bright=.45,rough={0,.2,.3,.4,1,.6},breath=.22,flutter={52,.5},env={0,0,.05,1,.55,.85,1,0}},
      {'throat',at=.05,vol=.5,hz={0,96,.25,150,1,78},mouth={0,'o',.3,'a',1,'o'},long=1.7,bright=.7,rough=.5,half=.3,breath=.8,flutter={27,.5},drive=2.2,env=cry}},
    hurt={rate=16000,len=.3,
      {'throat',tones={1,.6,.35,.1},hz={0,1500,.2,2280,1,1180},bright=.4,rough=.55,breath=.22,flutter={64,.45},env=cry},
      {'throat',vol=.55,hz={0,118,.25,140,1,82},mouth={0,'a',1,'o'},long=1.7,rough=.4,breath=.6,drive=2,env=cry}},
    blow={rate=16000,len=.55,
      {'throat',vol=.9,hz={0,70,.45,132,.8,118,1,70},mouth={0,'m',.35,'o',.7,'a',1,'o'},long=1.75,bright=.7,rough=.5,half=.3,breath=1,flutter={26,.45},drive=2.4,env={0,0,.12,.6,.6,1,1,0}},
      {'throat',at=.22,len=.3,vol=.7,tones={1,.6,.4,.1},hz={0,1300,.3,2100,1,1500},bright=.4,rough=.5,breath=.2,flutter={58,.5},env=cry}},
    fall={rate=11025,len=1.2,
      {'throat',tones={1,.6,.35,.1},hz={0,2050,.2,1700,.6,1080,1,560},bright=.4,rough={0,.3,1,.7},breath={0,.2,1,.6},shake={8,.05},flutter={40,.6},env=cry},
      {'throat',vol=.6,hz={0,120,.3,96,1,46},mouth={0,'a',.5,'o',1,'u'},long=1.8,rough=.45,half=.3,breath=.8,drive=2,env=cry}},
    -- One soft beat of the wings, the hard beat of a take-off, the landing, and the wings that open for a glide.
    stroke={rate=11025,len=.42,loud=.5,{'air',hz={0,190,.35,520,.6,380,1,150},wide=1.3,env={0,0,.3,1,.55,.5,1,0}},{'air',vol=.4,at=.05,len=.3,hz={0,1300,.5,2100,1,900},wide=1,grit={210,.6},env={0,0,.4,1,1,0}}},
    beat={rate=11025,len=.62,loud=.95,{'air',hz={0,130,.25,420,.5,300,1,90},wide=1.6,env={0,0,.18,1,.45,.6,1,0}},{'air',vol=.55,at=.04,len=.45,hz={0,900,.3,2300,1,700},wide=1.2,grit={160,.6},env={0,0,.25,1,1,0}},
      {'knock',vol=.5,at=.1,len=.2,count=1,hz={74,62},fall=.07,snap=.4}},
    glide={rate=8000,len=.95,loud=.5,{'air',hz={0,520,.3,1500,.65,1100,1,420},wide=.7,env={0,0,.3,1,.6,.7,1,0}},{'air',vol=.35,hz={0,2600,.4,3600,1,1900},wide=.8,grit={120,.5},env={0,0,.35,1,1,0}}},
    land={rate=11025,len=.6,loud=.9,{'knock',count=1,hz={92,58},fall=.09,snap=1.2},{'knock',at=.09,len=.3,vol=.8,count=1,hz={80,54},fall=.08,snap=1.2},{'air',vol=.8,hz={0,900,.3,500,1,200},wide=1.6,grit={260,.7},env={0,0,.06,1,.4,.5,1,0}}},
    -- A ring of the trial, a bell of the end, and a ballista: the arms that bend and the cord that lets go.
    ring={rate=11025,len=.8,loud=.6,{'knock',count=1,hz={784,784},fall=.22,over={1,1,2,.5,3.01,.3,5.2,.1},snap=.3},{'air',vol=.2,len=.3,hz={0,1200,1,3400},wide=.6,env={0,0,.4,1,1,0}}},
    crank={rate=11025,len=.7,loud=.7,{'knock',rate={0,9,1,17},hz={420,700},fall=.006,over={1,1,1.9,.8,3.1,.6},snap=2.4,loose=.3,env={0,.5,1,1}},{'knock',vol=.35,rate={0,40,1,72},hz={260,300},fall=.006,over={1,1,2.4,.6},snap=.8,loose=.2}},
    twang={rate=11025,len=.6,loud=.95,{'knock',count=1,hz={128,96},fall=.12,over={1,1,2.02,.7,3.1,.4,4.2,.3},snap=2.2},{'air',vol=.7,len=.35,hz={0,700,.3,2400,1,900},wide=1,env={0,0,.12,1,1,0}},{'knock',at=.03,len=.2,vol=.8,count=1,hz={320,260},fall=.02,snap=3}},
  }
end
