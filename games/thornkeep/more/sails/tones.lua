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
  themes.sails_kraken={'minor',38,.31,'horn',401,{0,1,0,4,0,5,3,4},fight=true}
  themes.sails_deep={'minor',35,.44,'bell',409,{0,0,1,0,5,0,1,4},fight=true}
  themes.sails_wreck={'minor',40,.42,'harp',419,{0,5,3,0,1,0,4,0}}
end
return T
