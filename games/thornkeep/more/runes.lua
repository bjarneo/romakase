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
function P.voices(specs)
  specs.rune_carve={{'noise',0,0,.07,.2,0,.7},{'noise',0,0,.09,.22,.16,.6},{'noise',0,0,.07,.2,.34,.75},{'sine',988,988,.5,.07,.42},{'sine',1482,1482,.6,.05,.5}}
  specs.gate_open={{'sine',98,196,1.3,.22,0},{'sine',147,294,1.3,.14,.06},{'noise',0,0,1.1,.14,0,.2,'swell'},{'sine',587,1174,.9,.08,.35},{'sine',880,1760,.9,.05,.5}}
  specs.gate_pass={{'sine',660,165,.6,.2},{'noise',0,0,.5,.18,0,.45,'swell'},{'sine',990,495,.5,.08,.08}}
  specs.gate_close={{'sine',294,73,.8,.2},{'noise',0,0,.5,.12,0,.18}}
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
