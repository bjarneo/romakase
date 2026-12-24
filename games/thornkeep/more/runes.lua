-- The runes: the hero marks a place on a rune, and the rune takes him back there or opens a gate to it. A Rune Book holds 16 runes and
-- 10 charges, so that a hero without spells travels too. Runes and books are blessed, and death never takes them.
-- The folder runes holds the parts:
--   core.lua     the places, the book, the charges, the spells and the two gates      window.lua   the windows of a rune and of the book
--   show.lua     the picture and the light of a gate
-- An item keeps a place as place={x,y,name}. A book keeps its places in runes and its charges in charge.
-- scripts/thornkeep/runes.lua draws the sprites and tests the rules.
local P={}
local function core() return require 'more.runes.core' end
function P.data(X,kit)
  kit.supply('rune','Blank Rune','rune',20,.2,{kind='rune',blessed=true,text='Use it to mark the place where you stand. It then leads back there.',use=function(it) return core().carve() end})
  kit.add('rune_marked','Rune','rune_marked','rune',24,.2,{blessed=true,text='It leads to the place that you marked.',use=function(it) return core().hold(it) end,fair=function(it) if not it.place then it.id='rune' end end})
  kit.add('runebook','Rune Book','runebook','rune',240,1,{blessed=true,text='It holds 16 runes and 10 charges. With it you travel and open gates without a spell.',
    use=function(it) return core().read(it) end,fair=function(it,point,num) core().fair(it,point,num) end,notes=function(it) return core().notes(it) end})
  kit.make('rune',2,'bench','carpentry',8,{{'stone',2},{'moonbell',1}})
  kit.make('runebook',1,'bench','carpentry',32,{{'hide',3},{'board',2},{'rune',2}})
  kit.spell{id='worldgate',name='World Gate',words='Verd port opne',circle=4,mana=40,parts={{'moonbell',2},{'bonedust',2}},text='Open a gate to a marked place for 40 seconds.',aim='gate',done=function() core().spellGate() end}
  for _,role in ipairs{'mage','elf_mage'} do
    local s=X.shops[role]
    if s then table.insert(s.sell,1,'runebook') table.insert(s.sell,1,'rune') end
  end
end
function P.game(G,kit) core().game(G,kit) require('more.runes.show').game(G) end
function P.deeds(M,kit)
  core().deeds(M,kit)
  M.quickList[#M.quickList+1]='runebook'
end
function P.ui(U,kit) require('more.runes.window').ui(U,kit) end
-- Sounds: a blade cuts a sign into stone and the sign rings, two doors of air open, a body passes, and the air closes again.
function P.voices(specs)
  local stone,bar='stone','bar'
  specs.rune_carve={rate=11025,len=1.1,loud=.52,{'air',len=.12,hz={0,1500,1,2900},wide=.7,grit={420,.9},env={0,0,.3,1,1,0}},{'air',at=.17,len=.14,hz={0,2700,1,1400},wide=.7,grit={420,.9},env={0,0,.3,1,1,0}},
    {'body',at=.33,hz=690,modes=stone,fall=.016,hard=.0005,vol=.5},{'body',at=.36,hz=988,modes=bar,fall=.24,hard=.0009,vol=.4},{'body',at=.45,hz=1482,modes=bar,fall=.2,hard=.0009,vol=.25}}
  specs.gate_open={rate=11025,len=1.4,loud=.62,{'air',hz={0,190,.6,900,1,420},wide=.4,env={0,0,.5,1,.75,.6,1,0}},{'throat',tones={1,.4,.15,.05},hz={0,98,.7,196,1,196},mouth={0,'u',1,'o'},breath=.3,shake={4,.02},env={0,0,.55,1,.8,.6,1,0}},
    {'body',at=.55,hz=587,modes=bar,fall=.3,hard=.0012,vol=.3},{'body',at=.68,hz=880,modes=bar,fall=.26,hard=.0012,vol=.22}}
  specs.gate_pass={rate=11025,len=.6,loud=.66,{'air',hz={0,2400,.4,900,1,300},wide=.5,env={0,0,.25,1,.5,.6,1,0}},{'throat',tones={1,.3,.1,0},hz={0,392,1,130},mouth={0,'o',1,'u'},breath=.5,env={0,0,.2,1,1,0},vol=.5}}
  specs.gate_close={rate=8000,len=.8,loud=.62,{'air',hz={0,700,1,160},wide=.5,env={0,0,.2,1,1,0}},{'throat',tones={1,.4,.15,.05},hz={0,196,1,73},mouth={0,'o',1,'u'},breath=.3,env={0,0,.15,1,.7,.6,1,0}},{'knock',at=.62,len=.16,hz={64,78},count=1,fall=.04,bend=.6,vol=.24}}
end
-- The heaviest view of the pack: a gate at night in the middle of Rowanmere.
function P.trial(T)
  T.scene('gate','a gate at night among the people of Rowanmere',function()
    local G=require 'game'
    local t=require 'places'.towns[1]
    T.go(t.x+.5,t.y+4.5) T.hour(23) T.weather 'clear'
    core().open({x=t.x+6,y=t.y+9,name='Rowanmere'},1e6)
    return T.walk()
  end)
end
return P
