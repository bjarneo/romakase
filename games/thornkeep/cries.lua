-- The voices of the daemons of the deep, and the sounds of light, fire and gloom. voices.lua explains the fields, and synth.lua the layers.
-- The families flame, deep, gloom and tide have no size, because they are no voices. Their sounds have names such as flame_kindle and deep_chain.
local cry,roar,rise={0,0,.06,1,.5,.7,1,0},{0,0,.12,1,.65,.85,1,0},{0,0,.3,.5,.65,1,.8,.8,1,0}
local crackle={1,1,1.7,.9,2.9,.8}
local iron={1,1,2.41,.7,4.13,.5,6.2,.3}
local glass={1,1,2.76,.4,5.4,.15}
return {
-- A furnace that opens: a roar from far below, a horn of brass above it, and fire that cracks.
bale={size=5,loud=1.5,step='step_giant',wing='wing_large',
  call={rate=8000,len=2.05,tail=.5,far=40,
    {'throat',hz={0,33,.12,47,.34,66,.65,58,1,27},mouth={0,'m',.1,'o',.3,'a',.65,'o',1,'u'},long=1.95,open=.5,rough={0,.35,.3,.45,1,.55},half=.4,breath={0,.3,.3,.8,1,.5},flutter={{0,13,.3,19,1,9},{0,.7,.25,.25,.7,.35,1,.85}},drive=2.8,env={0,0,.12,.55,.3,1,.68,.85,1,0}},
    {'throat',at=.3,len=1.55,vol=.62,tones={1,.9,.75,.6},hz={0,98,.2,147,.5,139,.8,117,1,78},mouth={0,'u',.25,'a',.7,'o',1,'u'},long=1.5,damp=1.1,bright=.5,rough=.22,shake={5.5,{0,.01,1,.03}},drive=2.6,env=roar},
    {'air',at=.1,vol=.42,hz={0,300,.3,1500,.7,900,1,260},wide=1.3,flutter={17,.45},env=roar}},
  hurt={len=.6,tail=.12,
    {'throat',hz={0,62,.2,90,1,46},mouth={0,'o',.25,'a',1,'o'},long=1.95,rough=.5,half=.4,breath=.7,drive=2.8,env=cry},
    {'throat',vol=.6,tones={1,.9,.75,.6},hz={0,185,.2,262,1,124},mouth={0,'a',1,'o'},long=1.4,rough=.35,breath=.2,drive=2.4,env=cry},
    {'air',vol=.4,hz={0,2200,1,600},wide=1.2,flutter={24,.5},env=cry}},
  blow={len=1,tail=.2,
    {'throat',hz={0,36,.62,80,1,42},mouth={0,'u',.5,'a',1,'o'},long=1.95,rough=.5,half=.4,breath=.8,flutter={20,.4},drive=2.8,env=rise},
    {'throat',at=.2,len=.8,vol=.55,tones={1,.9,.75,.6},hz={0,92,.6,196,1,131},mouth={0,'u',.55,'a',1,'o'},long=1.5,rough=.25,drive=2.6,env=rise},
    {'air',vol=.55,hz={0,260,.65,2200,1,600},wide=1.2,flutter={19,.4},env=rise}},
  fall={rate=8000,len=2.1,tail=.4,
    {'throat',hz={0,88,.08,78,.45,46,1,19},mouth={0,'a',.35,'o',1,'m'},long=1.95,rough={0,.4,1,.65},half=.4,breath=.7,flutter={{0,18,1,6},{0,.2,1,.9}},drive=2.6,env={0,0,.03,1,.5,.75,1,0}},
    {'throat',len=1.5,vol=.6,tones={1,.9,.75,.6},hz={0,262,.1,233,.5,147,1,62},mouth={0,'a',.5,'o',1,'u'},long=1.4,rough={0,.2,1,.6},shake={4,{0,.01,1,.07}},drive=2.4,env=cry},
    {'air',vol=.45,hz={0,1800,.4,700,1,140},wide=1.3,flutter={{0,22,1,8},{0,.3,1,.8}},env=cry}}},
-- Two low voices that do not fit together, and a whisper over them. The echo of a room that is not there stays.
gloam={size=3,loud=1.05,step='step_slide',
  call={rate=8000,len=1.45,tail=.55,wet=1,far=20,
    {'throat',tones={1,.6,.35,.15},hz={0,87,.3,98,.6,92,1,58},mouth={0,'u',.4,'o',1,'u'},long=1.7,damp=1,bright=.4,breath=.25,shake={4.4,.025},env={0,0,.35,1,.7,.8,1,0}},
    {'throat',vol=.75,tones={1,.6,.35,.15},hz={0,123,.3,139,.6,131,1,82},mouth={0,'u',.4,'o',1,'u'},long=1.5,damp=1,bright=.4,breath=.2,shake={3.6,.03},env={0,0,.4,1,.7,.7,1,0}},
    {'air',vol=.7,hz={0,700,.4,2300,.6,1500,1,520},wide=.22,flutter={9,.75},env={0,0,.3,1,.8,.7,1,0}}},
  hurt={rate=16000,len=.42,tail=.12,wet=.8,
    {'throat',tones={1,.7,.5,.3},hz={0,520,.15,880,1,310},shake={13,.06},bright=.6,breath=.45,rough=.3,env=cry},
    {'throat',vol=.7,tones={1,.7,.5,.3},hz={0,735,.15,1240,1,440},shake={11,.06},bright=.6,breath=.45,env=cry},
    {'air',vol=.8,hz={0,3400,1,1100},wide=.5,env=cry}},
  blow={len=.72,tail=.15,wet=.8,
    {'throat',tones={1,.7,.4,.2},hz={0,73,.7,165,1,104},mouth={0,'u',.6,'a',1,'o'},long=1.6,bright=.5,rough=.25,breath=.35,drive=2.2,env={0,0,.7,1,1,0}},
    {'air',vol=.9,hz={0,360,.72,2900,1,900},wide=.35,flutter={12,.3},env={0,0,.72,1,1,0}}},
  fall={rate=8000,len=1.5,tail=.45,wet=1,
    {'throat',tones={1,.6,.35,.15},hz={0,196,.12,185,.5,98,1,36},mouth={0,'a',.4,'o',1,'u'},long=1.6,bright=.4,breath=.3,shake={5,{0,.02,1,.12}},env=cry},
    {'throat',vol=.75,tones={1,.6,.35,.15},hz={0,277,.12,262,.5,139,1,51},mouth={0,'a',.4,'o',1,'u'},long=1.5,bright=.4,breath=.3,shake={4,{0,.02,1,.12}},env=cry},
    {'air',vol=.8,hz={0,2600,.5,1100,1,260},wide=.3,env={0,0,.3,.7,.6,1,1,0}}}},
-- A giggle, a squeal and a hiss.
gloamling={size=1,loud=.75,step='step_paw',
  call={rate=16000,len=.72,
    {'throat',hz={0,560,.16,690,.2,520,.4,760,.45,590,.7,880,1,640},mouth={0,'h',.15,'i',.3,'h',.5,'i',.7,'e',1,'i'},long=.72,open=.45,bright=.85,rough=.3,half=.2,breath=.35,flutter={13,.95},env={0,0,.05,.8,.5,1,.8,.9,1,0}},
    {'air',vol=.35,hz={0,2800,.6,4400,1,3000},wide=.5,flutter={13,.9},env={0,0,.1,1,.8,.8,1,0}}},
  hurt={rate=16000,len=.24,{'throat',hz={0,980,.2,1720,1,820},mouth={0,'i',.4,'e',1,'i'},long=.7,open=.45,bright=.9,rough=.35,breath=.3,flutter={48,.4},env=cry}},
  blow={rate=16000,len=.42,{'air',vol=.8,hz={0,1700,.7,4800,1,3000},wide=.6,env={0,0,.7,1,1,0}},{'throat',hz={0,410,.7,1180,1,900},mouth={0,'e',.6,'i',1,'i'},long=.72,open=.45,bright=.85,rough=.4,breath=.5,flutter={37,.5},env=rise}},
  fall={rate=16000,len=.62,{'throat',hz={0,1650,.12,1400,.6,620,1,260},mouth={0,'i',.4,'e',1,'o'},long=.75,open=.45,bright=.85,rough={0,.3,1,.6},breath=.4,shake={15,.07},flutter={{0,40,1,14},{0,.3,1,.9}},env=cry},{'air',vol=.5,hz={0,4600,1,900},wide=.6,env=cry}}},
-- A choir of one: two clean voices, a half tone apart.
seer={size=2,loud=.95,step='step_slide',
  call={rate=8000,len=1.7,tail=.6,wet=1,far=20,
    {'throat',tones={1,.35,.15,.05},hz={0,392,.2,415,.55,415,.8,330,1,294},mouth={0,'m',.2,'u',.6,'o',1,'u'},damp=2,shake={5.2,{0,0,.4,.012,1,.02}},bright=.2,breath=.04,env={0,0,.25,1,.75,.8,1,0}},
    {'throat',vol=.85,tones={1,.35,.15,.05},hz={0,415,.2,440,.55,392,.8,349,1,311},mouth={0,'m',.2,'u',.6,'o',1,'u'},damp=2,shake={4.6,{0,0,.4,.012,1,.02}},bright=.2,env={0,0,.3,1,.75,.7,1,0}},
    {'air',vol=.35,hz={0,900,.4,1800,1,600},wide=.2,env={0,0,.4,1,1,0}}},
  hurt={rate=16000,len=.4,tail=.15,wet=.9,{'throat',tones={1,.5,.3,.1},hz={0,830,.2,1108,1,523},shake={12,.05},bright=.5,breath=.2,env=cry},{'throat',vol=.8,tones={1,.5,.3,.1},hz={0,880,.2,1175,1,554},shake={11,.05},bright=.5,breath=.2,env=cry}},
  blow={rate=11025,len=.75,tail=.2,wet=.9,{'throat',tones={1,.5,.3,.1},hz={0,262,.7,587,1,494},mouth={0,'m',.5,'o',.8,'a',1,'o'},damp=2,shake={7,.02},bright=.4,breath=.08,env={0,0,.7,1,1,0}},{'throat',vol=.85,tones={1,.5,.3,.1},hz={0,277,.7,622,1,523},mouth={0,'m',.5,'o',.8,'a',1,'o'},damp=2,shake={6,.02},bright=.4,env={0,0,.7,1,1,0}}},
  fall={rate=8000,len=1.6,tail=.5,wet=1,{'throat',tones={1,.4,.2,.05},hz={0,740,.1,698,.5,392,1,165},shake={5,{0,.01,1,.07}},mouth={0,'a',.4,'o',1,'u'},damp=2,bright=.3,breath=.1,env=cry},{'throat',vol=.85,tones={1,.4,.2,.05},hz={0,784,.1,740,.5,415,1,175},shake={4.2,{0,.01,1,.07}},mouth={0,'a',.4,'o',1,'u'},damp=2,bright=.3,env=cry}}},
-- Three barks with embers in the throat.
hound={size=2,loud=1.05,step='step_paw',
  call={len=1.15,tail=.15,far=26,
    {'throat',hz={0,118,.1,196,.2,120,.32,122,.42,208,.54,118,.64,126,.76,232,1,120},mouth={0,'u',.1,'a',.2,'o',.42,'a',.54,'o',.76,'a',1,'u'},long=1.3,rough=.42,half=.3,breath=.55,flutter={29,.35},drive=2.4,env={0,0,.04,1,.17,.6,.23,0,.33,0,.37,1,.5,.6,.56,0,.66,0,.7,1,.86,.7,1,0}},
    {'air',vol=.5,hz={0,900,.1,2600,.23,800,.42,2800,.56,800,.76,3200,1,700},wide=1.1,flutter={29,.6},env={0,0,.04,1,.22,0,.33,0,.37,1,.55,0,.66,0,.7,1,1,0}}},
  hurt={rate=16000,len=.26,{'throat',hz={0,520,.2,980,.45,880,1,430},mouth={0,'e',.4,'a',1,'o'},long=1.1,rough=.25,breath=.2,env=cry},{'air',vol=.4,hz={0,3400,1,1500},wide=.8,flutter={40,.6},env=cry}},
  blow={len=.6,{'throat',hz={0,58,.5,84,.85,132,1,80},mouth={0,'m',.35,'u',.8,'a',1,'u'},long=1.35,bright=.65,rough=.55,half=.35,breath=.7,flutter={26,.6},drive=2.4,env={0,0,.12,.6,.78,1,1,0}},{'air',vol=.5,hz={0,500,.8,2400,1,1100},wide=1.1,flutter={26,.6},env={0,0,.78,1,1,0}}},
  fall={len=.95,{'throat',tones={1,.7,.45,.25},hz={0,720,.1,860,.35,560,.7,320,1,150},mouth={0,'e',.4,'o',1,'u'},long=1.15,bright=.5,rough=.2,breath=.15,shake={7,{0,0,1,.06}},env=cry},{'air',at=.3,vol=.6,hz={0,3000,1,900},wide=.8,flutter={33,.6},env=cry}}},

-- The hand of the hero: a torch, a lamp and a brazier.
flame={
  kindle={rate=11025,len=.6,loud=.8,{'air',hz={0,260,.2,1300,.5,760,1,320},wide=1.3,flutter={16,.35},env={0,0,.12,1,.4,.6,1,0}},{'knock',at=.06,vol=.45,rate={0,44,.4,24,1,9},hz={800,3000},fall=.0015,over=crackle,snap=2.6,loose=1,env={0,1,1,.3}}},
  snuff={rate=16000,len=.5,loud=.6,{'air',pass='high',hz={0,5200,.3,2600,1,1500},wide=.9,flutter={34,.35},env={0,0,.03,1,.35,.4,1,0}},{'air',vol=.8,hz={0,420,1,120},wide=1.2,env={0,0,.06,1,.5,.3,1,0}}},
  flint={rate=16000,len=.12,loud=.5,{'knock',count=2,rate=26,hz={2300,3300},fall=.006,over=iron,snap=2.4}},
  coals={rate=11025,len=.5,loud=.45,{'air',hz={0,420,.45,900,1,380},wide=1.1,env={0,0,.35,1,.7,.7,1,0}},{'knock',at=.15,vol=.4,rate=22,hz={900,2600},fall=.0015,over=crackle,snap=2.4,loose=1}},
  ignite={rate=11025,len=.75,loud=1,{'air',hz={0,180,.12,900,.4,520,1,240},wide=1.4,flutter={15,.45},env={0,0,.08,1,.35,.7,1,0}},{'air',vol=.5,hz={0,1400,.15,3000,1,1300},wide=1.2,flutter={23,.4},env={0,0,.1,1,.5,.5,1,0}}},
  sizzle={rate=16000,len=.6,loud=.7,{'air',pass='high',hz={0,4600,.3,3000,1,2200},wide=.8,flutter={37,.45},env={0,0,.04,1,.4,.55,1,0}},{'air',vol=.5,hz={0,1300,1,2600},wide=.7,env={0,0,.3,1,1,0}}},
  lit={rate=16000,len=.34,loud=.85,{'knock',count=1,hz={1310,1330},fall=.05,over={1,1,1.5,.6,2.01,.5,3.02,.25},snap=1},{'air',vol=.7,hz={0,2600,1,900},wide=1,env={0,0,.04,1,.4,.4,1,0}}},
  dark={len=.3,loud=.75,{'knock',count=1,hz={84,92},bend=.6,fall=.045,over={1,1,1.9,.5},snap=.3},{'air',vol=.6,hz={0,520,1,150},wide=.8,env={0,0,.08,1,1,0}}},
  burn={rate=16000,len=.6,tail=.1,loud=.8,{'air',pass='high',hz={0,3600,.4,2400,1,1600},wide=.8,flutter={31,.5},env={0,0,.05,1,.4,.6,1,0}},{'throat',vol=.55,tones={1,.6,.4,.2},hz={0,740,.2,980,1,300},shake={12,.07},breath=.4,bright=.5,env=cry}}},
-- What the great daemons and the cold ones do.
deep={
  swing={rate=11025,len=.62,loud=1.1,{'air',hz={0,160,.4,820,1,170},wide=1.2,flutter={27,.4},env={0,0,.35,1,.6,.5,1,0}},{'air',vol=.5,hz={0,1500,.4,3600,1,1300},wide=.9,grit={150,.85},env={0,0,.35,1,1,0}}},
  chain={rate=16000,len=.85,loud=1,{'knock',rate={0,15,.4,34,1,18},hz={1500,3100},fall=.012,over=iron,snap=1.2,loose=.7,env={0,.3,.45,1,1,.4}},{'air',vol=.55,hz={0,260,.5,1200,1,300},wide=1.1,env={0,0,.5,1,1,0}}},
  gale={len=1.15,loud=1.25,{'air',hz={0,110,.35,620,.6,430,1,120},wide=1.3,env={0,0,.3,1,.6,.65,1,0}},{'air',vol=.55,hz={0,700,.35,2300,1,600},wide=.8,flutter={14,.5},env={0,0,.35,1,.6,.5,1,0}}},
  drink={rate=8000,len=2.1,loud=1.15,far=22,{'air',hz={0,140,.8,1100,.97,1900,1,500},wide=1.2,flutter={{0,9,.9,26},.5},env={0,0,.3,.4,.93,1,1,0}},{'throat',vol=.7,hz={0,36,.9,74,1,50},mouth={0,'u',.6,'o',.95,'a',1,'o'},long=1.95,rough=.3,half=.3,breath=.5,drive=2.6,env={0,0,.3,.5,.92,1,1,0}}},
  chill={rate=16000,len=.6,loud=.65,{'knock',rate={0,30,1,8},hz={2300,4800},fall=.03,over=glass,env={0,1,1,.2}},{'air',vol=.5,hz={0,3800,1,2300},wide=.5,env={0,0,.2,1,1,0}}}},
-- What the creatures of the gloom do.
gloom={
  reach={len=.8,loud=.9,{'air',hz={0,420,.7,2600,1,900},wide=.28,flutter={8,.4},env={0,0,.75,1,1,0}},{'throat',vol=.7,tones={1,.6,.35,.15},hz={0,82,.75,156,1,98},mouth={0,'u',.7,'o',1,'u'},long=1.6,breath=.2,env={0,0,.75,1,1,0}}},
  call={rate=8000,len=1.8,tail=.4,wet=1,loud=1.05,far=22,{'air',hz={0,300,.85,3000,1,500},wide=.3,flutter={{0,5,.85,15,1,4},.5},env={0,0,.2,.3,.88,1,1,0}},{'throat',vol=.7,tones={1,.4,.2,.05},hz={0,622,.85,208,1,104},mouth={0,'o',.8,'u',1,'m'},damp=2,shake={5,.02},bright=.2,env={0,0,.2,.6,.85,1,1,0}}},
  step={rate=11025,len=.8,tail=.15,wet=.8,loud=.8,{'air',hz={0,240,.8,1900,1,2600},wide=.35,env={0,0,.75,1,.9,.7,1,0}},{'throat',vol=.55,tones={1,.4,.2,0},hz={0,196,.8,73,1,60},breath=.2,bright=.2,env={0,0,.3,1,1,0}}},
  rise={rate=8000,len=.75,tail=.15,wet=.7,loud=.95,{'throat',tones={1,.6,.35,.15},hz={0,52,.5,104,1,65},mouth={0,'m',.5,'o',1,'u'},long=1.7,breath=.2,rough=.2,env={0,0,.35,1,1,0}},{'air',vol=.8,hz={0,1800,.3,700,1,240},wide=.5,env={0,0,.2,1,1,0}}},
  lie={rate=8000,len=1.3,tail=.3,wet=.9,loud=1,{'throat',tones={1,.6,.35,.15},hz={0,123,1,87},mouth={0,'o',1,'u'},long=1.6,shake={3,.03},breath=.1,env={0,0,.12,1,1,0}},{'throat',vol=.8,tones={1,.6,.35,.15},hz={0,175,1,123},mouth={0,'o',1,'u'},long=1.6,shake={3.7,.03},env={0,0,.15,1,1,0}},{'knock',vol=.7,rate=3.2,count=4,hz={72,76},bend=.85,fall=.05,over={1,1,2,.4},loose=0}}},
-- A crack opens in the ground, sends its waves and closes.
tide={
  open={rate=8000,len=2.2,tail=.4,wet=.9,loud=1.4,far=44,{'knock',rate={0,26,.3,12,1,3},hz={46,190},fall=.05,over={1,1,1.7,.7,2.9,.5},bend=.7,snap=1.6,loose=.9,env={0,1,1,.35}},{'air',vol=.8,hz={0,900,.25,300,1,90},wide=1.4,grit={45,.7},env={0,0,.03,1,.3,.5,1,0}},{'throat',at=.5,vol=.6,tones={1,.5,.3,.1},hz={0,73,.4,110,1,104},mouth={0,'m',.5,'o',1,'u'},long=1.6,shake={4,.02},breath=.1,env={0,0,.5,1,1,0}}},
  wave={rate=8000,len=1.7,tail=.4,wet=.9,loud=1.2,far=30,{'throat',tones={1,.9,.7,.5},hz={0,65,.25,98,.7,98,1,73},mouth={0,'u',.3,'o',.7,'a',1,'u'},long=1.6,rough=.12,shake={4,.012},drive=2.4,env={0,0,.2,1,.7,.8,1,0}},{'throat',vol=.7,tones={1,.9,.7,.5},hz={0,92,.25,139,.7,139,1,104},mouth={0,'u',.3,'o',.7,'a',1,'u'},long=1.5,rough=.12,shake={4.6,.012},drive=2.4,env={0,0,.25,1,.7,.8,1,0}}},
  close={rate=11025,len=1.5,tail=.4,wet=.9,loud=1.05,far=30,{'air',hz={0,2600,.6,300,1,110},wide=.6,env={0,0,.1,.6,.55,1,1,0}},{'knock',at=.75,vol=.9,count=1,hz={58,62},bend=.6,fall=.12,over={1,1,2.1,.6},snap=1.2},{'knock',at=.8,vol=.55,rate={0,26,1,7},hz={900,2600},fall=.05,over=glass,env={0,1,1,.3}}}}
}
