-- The sprites of the runes and the gates, and the rules test of the pack runes.
local T={}
local floor,sin,cos,pi,min,max,sqrt,atan2=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.sqrt,math.atan2

function T.art(k)
  local S,thing,icon,put,mul,mix,hash=k.S,k.thing,k.icon,k.put,k.mul,k.mix,k.hash
  local limb,ball,egg,box=S.limb,S.ball,S.egg,S.box
  -- A gate: an upright oval of blue light. Three arms of light turn into its middle, and the rim burns like a cold flame.
  -- The colours go in steps, so that the picture stays clear pixel art.
  local steps={0x101a52,0x1b2f86,0x2a4cc0,0x3f74ea,0x68a4ff,0xa4d0ff,0xe6f6ff}
  for f=0,11 do
    local turn=f/12*2*pi
    thing('rune_gate_'..f,40,66,function(s)
      local cx,cy,rx,ry=s.w/2,s.h-20-52,27,52
      for y=0,s.h-1 do for x=0,s.w-1 do
        local u,v=(x+.5-cx)/rx,(y+.5-cy)/ry
        local r,a=sqrt(u*u+v*v),atan2(v,u)
        -- Tongues of light leave the rim and turn slowly.
        local rim=1+.05*sin(a*5-turn)+.035*sin(a*9+turn*2)
        if r<rim then
          local edge=r/rim
          local swirl=sin(a*3+edge*7.5-turn)*.5+.5
          local fine=sin(a*5-edge*11-turn*2)*.5+.5
          local b=.16+.52*swirl*(1-edge*.45)+.16*fine
          -- The middle is bright, and so is the rim.
          b=b+max(0,.34-edge)*1.9
          if edge>.8 then b=b+(edge-.8)*3.1 end
          -- An ordered pattern makes a soft step between two colours.
          local d=((x%2)*2+(y%2)*3+(x+y)%2)/5-.5
          local n=max(1,min(#steps,floor(b*#steps+d*.55+.75)))
          put(s,x,y,steps[n])
        end
      end end
      -- Sparks around the rim.
      for i=0,8 do
        local t=(f/12+hash(i,3,77))%1
        local a=hash(i,1,77)*2*pi
        local q=1.08+t*.24
        local x,y=floor(cx+cos(a)*rx*q),floor(cy+sin(a)*ry*q-t*7)
        if t<.8 then put(s,x,y,t<.4 and 0xe6f6ff or 0x68a4ff) if t<.3 then put(s,x+1,y,0xa4d0ff) put(s,x,y+1,0xa4d0ff) end end
      end
    end,{density=2,outline=false,foot=10})
  end
  -- Icons. A blank rune is a flat stone with a groove, and a marked one shines. The book has a cover with a rune of gold.
  local function stone(s,c) S.face(s,0) egg(s,0,0,0,1.8,5.6,7,c) egg(s,.9,-.8,1,1.2,4,5,mix(c,0xffffff,.16)) end
  icon('rune',function(s)
    stone(s,0x8a8f9c)
    limb(s,2.1,-1.6,3.6,2.1,-1.6,-3.6,.5,.5,0x565b68) limb(s,2.1,-1.6,3.4,2.1,2,1.2,.5,.5,0x565b68) limb(s,2.1,-1.6,.6,2.1,2,-1.4,.5,.5,0x565b68)
  end)
  icon('rune_marked',function(s)
    stone(s,0x5d6a92)
    limb(s,2.2,-1.6,3.8,2.2,-1.6,-3.8,.85,.85,0x9ed4ff,true) limb(s,2.2,-1.6,3.6,2.2,2.2,1.2,.85,.85,0x9ed4ff,true) limb(s,2.2,-1.6,.6,2.2,2.2,-1.6,.85,.85,0x9ed4ff,true)
    ball(s,2.6,-1.6,.6,.8,0xffffff,true)
  end)
  icon('runebook',function(s)
    S.face(s,math.rad(16))
    box(s,-.4,0,0,3.6,10,12.4,0x1f3f86) box(s,.2,-.8,0,2.4,9.6,11.2,0xf0e8d0) box(s,1.9,0,0,.9,10,12.4,0x2c57b4)
    limb(s,1.9,4.7,-6,1.9,4.7,6,.9,.9,0x16295c)
    for i=-1,1,2 do box(s,2.3,-3.9,i*5.2,.5,2,1.8,0xffc93c) end
    limb(s,2.8,-1.2,3.4,2.8,-1.2,-3.4,.75,.75,0xffd86a,true) limb(s,2.8,-1.2,3.2,2.8,2.2,1.2,.75,.75,0xffd86a,true) limb(s,2.8,-1.2,.6,2.8,2.2,-1.4,.75,.75,0xffd86a,true)
  end)
  k.rune('worldgate',0x7ab0ff,function(_,l)
    for i=0,11 do local a,b=i*pi/6,(i+1)*pi/6 l(cos(a)*3.6,sin(a)*5.6,cos(b)*3.6,sin(b)*5.6,.9) end
    l(-1.2,-1.6,1.2,1.6,.8) l(1.2,-1.6,-1.2,1.6,.8)
  end)
end

function T.test(kit)
  local G,M,X,D,P,World,check,run=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run
  local R=require 'more.runes.core'
  local h
  local town=P.towns[1]
  local function start(calling) kit.new(calling) kit.clean() h=kit.hero() h.pack={} h.gold=5000 G.quiet=60 G.bodies={} h.x,h.y=G.place(town.x+.5,town.y+4.5) h.flags.runes_news=true end
  local function again(change) local s=assert(M.parse(M.pack())) if change then change(s) end M.unpack(s) h=G.hero kit.clean() end
  local function said(text) for _,l in ipairs(G.log) do if l[1]:find(text,1,true) then return true end end return false end
  local function clear() for i=#G.log,1,-1 do G.log[i]=nil end end
  local function book(n) local b=G.item('runebook') b.charge=n or 0 G.add(b) b.runes={} return b end
  local function near(x,y,d) return (h.x-x)^2+(h.y-y)^2<(d or 3)^2 end
  local far=P.towns[2]
  local there={x=far.x+.5,y=far.y+4.5,name='Far'}

  -- The items: blessed, in the shop of a mage, and made at a workbench.
  for _,id in ipairs{'rune','rune_marked','runebook','waystone'} do check(id..' is blessed',X.items[id].blessed) end
  local sold={} for _,it in ipairs(M.stock('mage',{npc={}})) do sold[it.id]=it.n end check('a mage sells them',sold.rune==20 and sold.runebook==1)
  start() for role in pairs(X.shops) do for _,id in ipairs{'rune','rune_marked','runebook'} do check('no shop buys '..id..': '..role,not M.buys(role,G.item(id))) end end
  local n=0 for _,r in ipairs(X.recipes) do if r.id=='rune' or r.id=='runebook' then n=n+1 end end check('two recipes',n==2)

  -- Carve a rune by hand. The hero needs no spell.
  start() h.spells={} check('no rune, no mark',not R.carve()) G.give('rune',3)
  check('carve',R.carve()) run(3) local marked for _,it in ipairs(h.pack) do if it.id=='rune_marked' then marked=it end end
  check('a marked rune',marked and marked.n==1 and near(marked.place.x,marked.place.y,.5) and marked.place.name==town.name and G.count('rune')==2,marked and marked.place.name)
  R.carve() run(.5) run(1.5,1,0) check('a step breaks it off',G.count('rune')==2) run(3) check('it stays off',G.count('rune')==2)
  h.x,h.y=h.x+2,h.y R.carve() run(3) check('names differ',h.pack[#h.pack].place and h.pack[#h.pack].place.name==town.name..' 2',h.pack[#h.pack].place and h.pack[#h.pack].place.name)
  -- Places that a rune refuses.
  local y=h.y h.y=D.LAND+20 check('not below the ground',not R.canMark()) h.y=y h.boat=true check('not on the water',not R.canMark()) h.boat=nil h.shade=true check('not as a shade',not R.canMark()) h.shade=nil h.wings={} check('not in the air',not R.canMark()) h.wings=nil
  G.quiet=0 check('not beside a foe',not R.carve()) G.quiet=60

  -- The book takes the new marks, up to its limit. Then they stay loose.
  start() local b=book() G.give('rune',40)
  for i=1,R.ROOM do check('mark '..i,R.mark()) end check('a full book',#b.runes==R.ROOM and G.count('rune_marked')==0) R.mark() check('the next one is loose',#b.runes==R.ROOM and G.count('rune_marked')==1)
  local names={} for _,q in ipairs(R.places()) do check('each name is new: '..q.place.name,not names[q.place.name]) names[q.place.name]=true end
  local loose for _,it in ipairs(h.pack) do if it.id=='rune_marked' then loose=it end end
  check('no room for it',not R.putIn(b,loose)) local first=b.runes[1] check('take one out',R.takeOut(b,1) and #b.runes==R.ROOM-1 and G.count('rune_marked')==2) check('put one in',R.putIn(b,loose) and #b.runes==R.ROOM and b.runes[R.ROOM]==loose.place and G.count('rune_marked')==1)
  local stone=G.item('waystone',1,{place={x=300,y=300,name='Old'}}) G.add(stone) table.remove(b.runes) check('a waystone goes in too',R.putIn(b,stone) and b.runes[R.ROOM].name=='Old')
  check('the weight stays right',(function() local w=h.load G.weigh() return math.abs(w-h.load)<.001 end)())

  -- Death takes the pack, and leaves the runes and the books.
  b.charge=7 G.give('bandage',5) G.add(G.item 'robe') G.die()
  check('blessed',G.count('runebook')==1 and G.count('rune')>0 and G.count('rune_marked')==1 and G.count('bandage')==0 and G.count('robe')==0)
  for _,it in ipairs(h.pack) do if it.id=='runebook' then check('the book is whole',#it.runes==R.ROOM and it.charge==7) end end
  for _,q in ipairs(G.bodies) do for _,it in ipairs(q.items or {}) do check('no rune in the remains',X.items[it.id].kind~='rune') end end

  -- Save and load, also with a damaged book.
  start() b=book(4) b.runes[1]={x=there.x,y=there.y,name='Far away'} G.add(G.item('rune_marked',1,{place={x=310.25,y=300.5,name='Here'}})) again()
  b=R.books()[1] check('a saved book',b and #b.runes==1 and b.runes[1].name=='Far away' and b.charge==4) check('a saved rune',#R.places()==2 and R.places()[2].place.x==310.25)
  again(function(s) for _,it in ipairs(s.hero.pack) do if it.id=='runebook' then it.runes={{x=1e9,y=2,name='x'},'bad',{x=300,y=300,name=7},{y=3}} it.charge='many' else it.place={} end end end)
  b=R.books()[1] check('a damaged book',b and #b.runes==1 and b.runes[1].name=='7' and b.charge==0) check('a damaged rune is blank',G.count('rune')==1 and G.count('rune_marked')==0)
  again(function(s) for _,it in ipairs(s.hero.pack) do it.runes=nil it.charge=1e9 end end) check('a book without a list',#R.books()[1].runes==0 and R.books()[1].charge==R.CHARGES)

  -- The charges.
  start() b=book(0) check('no herbs, no charge',not R.fill(b)) G.give('moonbell',4) G.give('bonedust',3) check('three charges',R.fill(b)==3 and b.charge==3 and G.count('moonbell')==1 and G.count('bonedust')==0)
  G.give('moonbell',30) G.give('bonedust',30) check('up to the limit',R.fill(b)==R.CHARGES-3 and b.charge==R.CHARGES and not R.fill(b))

  -- Travel with a charge, without a spell.
  start() h.spells={} b=book(1) b.runes[1]=there local x0,y0=h.x,h.y
  check('travel',R.go('travel',there,b) and h.casting) run(.2) check('the words take time',near(x0,y0,1) and b.charge==1) run(1) check('there',near(there.x,there.y) and b.charge==0,h.x..' '..h.y)
  h.x,h.y=x0,y0 check('no charge, no way',not R.go('travel',there,b)) run(1) check('he stays',near(x0,y0,1))
  -- A blow breaks the words, and the charge stays.
  b.charge=5 h.skills.focus=0 R.go('travel',there,b) h.casting=nil run(1) check('broken words cost nothing',b.charge==5 and near(x0,y0,1))
  -- A hero with the spell keeps his charges.
  kit.strong() h=G.hero h.spells={homeward=true,worldgate=true} h.skills.sorcery=100 h.mana=h.maxMana G.give('moonbell',9) G.give('bonedust',9)
  R.go('travel',there,b) run(1.5) check('the spell takes him',near(there.x,there.y) and b.charge==5) check('the spell costs mana',h.mana<h.maxMana)
  -- Homeward asks for the place, and World Gate too.
  h.x,h.y=x0,y0 b.runes[2]={x=x0,y=y0,name='Start'} h.mana=h.maxMana h.cool=0 local asked local open=G.open G.open=function(name,fn) asked=name=='waystones' and fn end
  G.cast('homeward') check('a question with two places',asked and #G.wayList==2 and not h.casting) asked(G.wayList[1]) G.open=open run(1.5) check('to the chosen place',near(there.x,there.y))
  -- A failed start forgets the place.
  h.mana=0 G.way={place=there} G.cast('homeward') check('no place stays behind',G.way==nil) h.mana=h.maxMana
  G.way=nil h.pack={} h.x,h.y=x0,y0 clear() h.cool=0 G.cast('worldgate') check('a gate needs herbs and a rune',not h.casting)

  -- A gate has two ends, and the hero walks through both.
  start() h.spells={} b=book(R.GATE) b.runes[1]=there x0,y0=h.x,h.y h.fx,h.fy=.7,.7
  check('a gate for charges',R.go('gate',there,b)) run(1) local q=R.gate check('it is open',q and b.charge==0 and G.dist(q[1],h)>1.2 and (q[2].x-there.x)^2+(q[2].y-there.y)^2<9)
  h.pets[1]={mob='wolf',name='Rex',hp=20} G.callPet(h.pets[1],h.x+1,h.y) local dog for _,m in ipairs(G.mobs) do if m.pet==h.pets[1] then dog=m end end check('a beast',dog)
  h.x,h.y=q[1].x,q[1].y run(.4) check('through the gate',near(q[2].x,q[2].y,3) and R.gate==q,h.x..' '..h.y) check('his beast follows',(function() for _,m in ipairs(G.mobs) do if m==dog then return G.dist(m,h)<5 end end end)())
  run(1) check('he does not fall back',near(q[2].x,q[2].y,3)) h.x,h.y=q[2].x+2.5,q[2].y run(.2) h.x,h.y=q[2].x,q[2].y run(.4) check('and back',near(q[1].x,q[1].y,3))
  run(R.OPEN) check('it closes',R.gate==nil) h.x,h.y=q[1].x,q[1].y run(1) check('a closed gate is gone',near(q[1].x,q[1].y,2))
  -- One gate at a time, no gate for a shade, and none after a load.
  R.open(there) q=R.gate R.open({x=x0,y=y0+6,name='Near'}) check('a new gate closes the old one',R.gate~=q) again() check('no gate after a load',not R.gate)
  h=G.hero R.open(there) q=R.gate run(1) h.shade=true h.x,h.y=q[1].x,q[1].y run(.5) check('a shade stays',near(q[1].x,q[1].y,2)) h.shade=nil R.close(true)
  h.boat=true check('no gate on a boat',not R.go('gate',there,book(9))) h.boat=nil
  -- The spell opens a gate too.
  kit.strong() h=G.hero h.pack={} h.x,h.y=x0,y0 h.spells.worldgate=true h.skills.sorcery=100 h.mana=999 h.cool=0 G.add(G.item('rune_marked',1,{place=there})) G.give('moonbell',9) G.give('bonedust',9)
  G.cast('worldgate') run(1.5) check('the spell World Gate',R.gate and near(x0,y0,1) and not G.way) R.close(true)
  -- Bind marks a blank rune first.
  h.spells.bind=true h.skills.sorcery=100 h.mana=999 h.cool=0 G.give('rune',1) G.give('waystone',1) G.cast('bind') run(1.5) check('Bind marks a rune',G.count('rune')==0 and G.count('rune_marked')==2)
  h.mana=999 h.cool=0 G.cast('bind') run(1.5) check('Bind still marks a waystone',(function() for _,it in ipairs(h.pack) do if it.id=='waystone' then return it.place end end end)())

  -- The windows.
  do
    local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
    local old=love love=setmetatable({keyboard={}},{__index=function() return stub end})
    local U,Pen=require 'ui',require 'pen'
    require('folio').font={hasGlyphs=function(_,ch) return #ch==1 end}
    local gopen=G.open G.open=U.open
    start() h.spells={} b=book(9) G.give('rune',3) b.runes[1],b.runes[2]=there,{x=x0,y=y0,name='Start'} G.add(G.item('rune_marked',1,{place={x=x0+9,y=y0,name='Loose'}})) U.stack={}
    M.use(b) local w=U.top() check('the book opens',w and w.name=='runebook' and w.sel==2)
    local rows=w.rows(w) for _,r in ipairs(rows) do local d=w.detail(r) check('words for '..r.text,#d>=2) for _,l in ipairs(d) do check('a line',type(l[1])=='string') end check('hints',#w.hints(r)>=2) end check('rows of the book',#rows==5,#rows)
    U.press 'y' check('change a rune',U.top().name=='runechange') U.press 'a' check('the sheet of letters',U.top().name=='runename' and Pen.now) Pen.key 'x' for _=1,30 do Pen.key 'backspace' end for c in ('2 towers'):gmatch '.' do Pen.type(c) end Pen.key 'return' U.top().update(0) check('a new name',there.name=='2 towers' and U.top().name=='runechange',there.name)
    U.press 'b' U.press 'down' U.press 'y' U.press 'down' U.press 'a' check('to the top',b.runes[1].name=='Start' and U.top().name=='runebook')
    U.top().sel=4 U.press 'a' check('put the loose one in',#b.runes==3 and G.count('rune_marked')==0) U.top().sel=4 U.press 'y' U.press 'down' U.press 'down' U.press 'down' U.press 'a' check('rub it out',#b.runes==2 and G.count('rune')==4)
    U.top().sel=3 U.press 'a' check('travel closes the windows',#U.stack==0 and h.casting) run(1) check('from the window',near(there.x,there.y) and b.charge==8)
    M.use(b) U.top().sel=2 U.press 'x' run(1) check('a gate from the window',R.gate and b.charge==8-R.GATE) R.close(true)
    M.use(b) U.top().sel=1 U.press 'a' check('mark from the window',#U.stack==0) run(3) check('the name comes at once',#b.runes==3 and U.top() and U.top().name=='runename') Pen.key 'escape' U.top().update(0) check('escape keeps the first name',#U.stack==0 and #b.runes==3)
    R.takeOut(b,1) local one for _,it in ipairs(h.pack) do if it.id=='rune_marked' then one=it end end M.use(one) check('one rune',U.top().name=='rune' and #U.top().rows(U.top())==5 and #U.top().detail({})>=4) U.press 'down' U.press 'down' U.press 'a' check('into the book',#b.runes==3 and #U.stack==0)
    check('the lines of the book',(function() local s='' for _,l in ipairs(U.itemLines(b)) do s=s..l[1]..'|' end return s:find('Runes 3 of 16',1,true) and s:find('Blessed',1,true) end)())
    local marks=U.marks() check('blue marks on the map',#marks==3 and marks[1].c)
    h.quick='runebook' M.quick() check('the quick button opens the book',U.top() and U.top().name=='runebook') U.stack={}
    G.open=gopen love=old Pen.now=nil
  end
  -- An older hero hears about the books once.
  start() h.flags.runes_news=nil again() clear() G.quiet=60 run(8) check('the news',said 'Rune Books' and h.flags.runes_news) again() clear() run(8) check('only once',not said 'Rune Books')
end
return T
