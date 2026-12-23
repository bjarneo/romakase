-- The sounds of the pack elves. The game holds only the families that it needs, so all of them stand in one family.
return function(specs,families)
  local soft,quick={0,0,.3,1,.6,.8,1,0},{0,0,.06,1,.5,.5,1,0}
  local silver={1,1,2.76,.28,5.4,.08}
  local function bell(at,hz,vol,fall) return {'knock',at=at,vol=vol,count=1,loose=0,hz={hz,hz},fall=fall,over=silver} end
  families.elves={
    -- A handful of dry leaves, with a small bell.
    leaf={rate=16000,len=.6,loud=.5,{'air',len=.4,hz={0,2400,.4,4200,1,2600},wide=1.2,grit={60,.5},env=quick},bell(.08,1568,.5,.12),bell(.2,2093,.6,.14)},
    page={rate=11025,len=.6,loud=.5,{'air',hz={0,900,.25,2600,.5,1400,.75,2800,1,1200},wide=1.3,flutter={19,.7},env=quick}},
    light={rate=11025,len=1,loud=.55,{'throat',tones={1,.1,0,0},bright=0,hz={0,587,1,880},env=soft},bell(.3,1760,.5,.2),bell(.52,2349,.45,.22)},
    snap={len=.42,loud=.8,{'knock',count=3,loose=.4,len=.2,hz={420,900},fall=.03},{'air',len=.24,vol=.7,hz={0,1800,1,500},wide=1.2,env=quick}},
    grow={rate=8000,len=1,loud=.4,{'throat',tones={1,.3,.1,0},bright=0,hz={0,294,.5,392,1,440},env=soft},{'air',vol=.5,hz={0,700,1,1900},wide=1.2,grit={24,.4},env=soft}},
    knit={rate=8000,len=.8,loud=.5,{'throat',tones={1,.5,.3,0},bright=.1,hz={0,92,.5,110,1,84},rough=.3,env=soft},{'knock',count=4,loose=.5,len=.6,vol=.5,hz={160,320},fall=.04}},
    beans={len=.6,loud=.6,{'knock',count=11,loose=.7,len=.5,hz={700,1900},fall=.014}},
    breath={rate=8000,len=1,loud=.45,{'air',hz={0,380,.4,760,.6,420,1,300},wide=1.4,env=soft},{'throat',vol=.3,hz={0,96,1,74},mouth={0,'m',1,'u'},long=1.6,breath=.6,env=soft}},
    -- A name that something old does not want to hear.
    name={rate=8000,len=1.5,tail=.15,loud=.8,{'throat',tones={1,.5,.3,.15},hz={0,150,.3,196,.6,175,1,98},mouth={0,'e',.35,'e',.6,'i',1,'u'},long=1.2,rough=.12,breath=.3,env=soft},bell(.1,784,.4,.4)},
    stag={rate=8000,len=1.15,tail=.15,loud=.85,{'throat',tones={1,.7,.4,.2},hz={0,190,.15,340,.4,410,.7,360,1,210},mouth={0,'o',.3,'a',1,'o'},long=1.5,rough=.35,half=.15,breath=.4,env=quick}},
    foal={rate=11025,len=.7,loud=.6,{'throat',tones={1,.5,.25,.1},hz={0,900,.1,1500,.35,1250,.5,1650,.8,1150,1,900},mouth={0,'i',.5,'e',1,'i'},long=.7,rough=.2,shake={18,.04},env=quick}},
    giggle={rate=11025,len=.75,loud=.55,{'throat',hz={0,620,.08,760,.16,600,.3,800,.38,640,.52,820,.6,660,.74,780,1,560},mouth={0,'i',1,'i'},long=.72,bright=.4,breath=.25,env={0,0,.05,1,.15,.1,.25,1,.36,.1,.46,1,.57,.1,.68,.9,.85,.1,1,0}}}}
end
