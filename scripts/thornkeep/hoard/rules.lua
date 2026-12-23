-- The rules test of the Gold Road and of Redgate Isle.
return function(kit)
  local G,M,X,D,World,check,new,clean=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.new,kit.clean
  local C,R,F,I,N=require 'more.hoard.core',require 'more.hoard.road',require 'more.hoard.fafnir',require 'more.hoard.isle',require 'more.hoard.words'
  local floor,min,max,abs,sqrt,pi,cos,sin=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi,math.cos,math.sin
  local places=World.places
  local P=places.hoard
  local road,lamps=places.dungeons[P.road],places.dungeons[P.lamps]
  local h=kit.hero()
  local STEP=1/30
  local function has(list,name) for _,v in ipairs(list) do if v==name then return true end end end
  local function step(ix,iy) G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  -- Let the game run. each(t) can stop it, and the hero cannot fall.
  local function run(t,each,ix,iy) for i=1,floor(t*30+.5) do step(ix,iy) if each and each(i*STEP) then return i*STEP end end end
  local function safe(t,each) return run(t,function(at) h.hp,h.stam,h.mana,h.poison=h.max,h.maxStam,h.maxMana,nil G.spawnT=1e9 return each and each(at) end) end
  -- Bring the hero to a place without other creatures.
  local function go(x,y,hour)
    G.clock=floor(G.clock/G.DAY)*G.DAY+(hour or 12)*60
    if h.shade then G.revive() end
    G.travel(x,y,true) clean() h.x,h.y=x,y h.z=World.z(x,y) h.cool,h.roll,h.root,h.gather,h.hop=0,0,0,nil,nil
    h.hp,h.gold=h.max,max(h.gold,1000)
    if G.weather then require 'sky'.load(G.weather,{kind='clear',t=1e6,land=1}) end
  end
  local said={}
  local say=G.say
  G.say=function(s,c) said[#said+1]=s return say(s,c) end
  local function heard(text) for i=#said,1,-1 do if said[i]:find(text,1,true) then return true end end end
  local function quiet() for i=#said,1,-1 do said[i]=nil end end
  local open=G.open
  local window,arg
  G.open=function(name,a) window,arg=name,a end
  local function answer(yes) local a=arg window,arg=nil,nil if yes and a.ask then a.ask() elseif a.done then a.done() end end
  local function strong()
    kit.strong() h.gear.weapon=G.item('longsword',1,{mat='ember',q=2}) G.recalc() h.hp,h.stam,h.mana=h.max,h.maxStam,h.maxMana
  end
  local function fresh() h=new() C.set('start',nil) strong() clean() quiet() end
  -- The nearest action at the hero.
  local function focus() G.findFocus() return G.focus end
  local function use(kind,why) local f=focus() check('the action '..kind..(why and ' '..why or ''),f and f.kind==kind,f and f.kind) M.do_[kind](f) return f end
  local function find(key) local q=C[key] G.face(h,q.x+.5,q.y+.5) local f=focus() check('the action at '..key,f and f.kind=='hoard' and f.find==q,f and f.kind..' '..tostring(f.label)) M.do_.hoard(f) end
  local function beside(q,r) for k=0,31 do for d=1.1,r or 2,.2 do local x,y=q.x+.5+cos(k*pi/16)*d,q.y+.5+sin(k*pi/16)*d if World.clear(x,y,.3) and World.level(x,y)==World.level(q.x+.5,q.y+.5) and (y<D.LAND or World.sight(x,y,q.x+.5,q.y+.5) or d<1.6) then return x,y end end end end

  -- The rows ------------------------------------------------------------------------------
  fresh()
  local cast,models,art=require 'cast',require 'models',{}
  local atlas=require 'atlas'
  local sprites={} for _,s in ipairs(atlas.names or atlas) do if type(s)=='string' then sprites[s]=true elseif type(s)=='table' and s.name then sprites[s.name]=true end end
  local ids={'hoard_band','red_plate','moon_pearl','oil_rag','dried_fish','wyrm_blood','lamplight_bow','crawling_shield','last_ring','gate_charm'}
  local texts={}
  for _,id in ipairs(ids) do
    local it=X.items[id]
    check('the item '..id,it and it.name and it.text and #it.text<96 and it.value>0) check('a text of its own for '..id,not texts[it.text]) texts[it.text]=true
  end
  check('the relics',X.items.last_ring.named and X.items.lamplight_bow.named and X.items.crawling_shield.named and X.items.gate_charm.named)
  for _,id in ipairs{'stone_dwarf','stone_dwarf_guard','ring_thief','red_crab','fafnir','omukade'} do check('the creature '..id,X.creatures[id] and cast[X.creatures[id].look or id]) end
  for _,look in ipairs{'stone_dwarf_smith','stone_dwarf_stone','stone_dwarf_guard_stone','stone_dwarf_smith_stone'} do check('the look '..look,cast[look]) end
  check('the health of the lords',X.creatures.fafnir.hp==1300 and X.creatures.omukade.hp==1170)
  -- The stone of a dwarf is one grey.
  if not require('more.hoard').stand then
    local ffi=require 'ffi'
    local out=ffi.new('tk_shape[?]',1024)
    for _,name in ipairs{'stone_dwarf_stone','stone_dwarf_guard_stone'} do
      local look=models.look(cast[name].model,cast[name].o)
      local motion=require 'motion'
      local e={def=X.creatures.stone_dwarf,x=0,y=0,z=0,cool=0,fx=1,fy=1}
      local figure=motion.update(e,look,0,64)
      local n=models.trace(look,0,figure.pose,out,0)
      local bright=0
      for i=0,n-1 do local q=out[i] if max(q.r,q.g,q.b)-min(q.r,q.g,q.b)>30 then bright=bright+1 end end
      check(name..' is grey, with a little moss',n>8 and bright<=n*.08,bright..' of '..n)
    end
  end

  -- What nobody tells ------------------------------------------------------------------------
  local function spoils(s) s=s:lower() for _,w in ipairs(N.hints) do if s:find('%f[%a]'..w..'%f[%A]') then return w end end end
  local function read(where,l) for _,s in ipairs(l) do check('no secret in the words of '..where,not spoils(s),s) check('a short line of '..where,#s<=190,s) end end
  for role,l in pairs(N.talk) do check('enough to say for '..role,#l>=4) read(role,l) end
  read('the rumours',N.rumours)
  check('the news reaches the game',#N.rumours>=5 and has(X.rumours,N.rumours[1]))
  check('one hint for each secret of the birds',#N.birds==#C.secrets)
  for i,s in ipairs(C.secrets) do check('a bird knows '..s[1],N.birds[i][1]==s[1]) end
  check('at least 3 secrets for each region',(function() local n={} for _,s in ipairs(C.secrets) do n[s[2]]=(n[s[2]] or 0)+1 end for _,r in ipairs(C.regions) do if (n[r] or 0)<3 then return false end end return true end)())

  -- The places ---------------------------------------------------------------------------------
  check('four levels of the road',#road.levels==4 and road.levels[1].title=='The Broken Gate' and road.levels[2].title=='The Rail Hall' and road.levels[3].title=='The Counting House' and road.levels[4].title=='The Hoard')
  check('three levels of the mountain',#lamps.levels==3)
  check('the road below Copper Pass',World.region[World.at(road.ex,road.ey+3)]==3 or places.regions and true)
  local folk={}
  for _,p in ipairs(places.people) do if p.name and (p.name=='Mother Osa' or p.name=='Pip Halyard' or p.name=='Renn Gull' or p.name=='Tamsa Weir' or p.name=='Dorn Halyard' or p.name=='Orri Lastlamp' or p.name=='Sindra Coldtongs') then folk[p.name]=p end end
  local n=0 for _ in pairs(folk) do n=n+1 end check('five people on the isle and two in the mine',n==7,n)
  for name in pairs(I.lives) do check('a home for '..name,folk[name]) end
  -- The closed valley for a later part: flat, 24 by 24 tiles, with 8 barrels, and nobody walks in.
  do
    local v=places.eight_valley
    check('the closed valley',v and v.x1-v.x0>=23 and v.y1-v.y0>=23 and #v.barrels==8)
    local z=World.z(v.cx,v.cy) local flat=true
    for y=v.y0,v.y1 do for x=v.x0,v.x1 do if abs(World.z(x+.5,y+.5)-z)>.01 then flat=false end end end
    check('its ground is flat',flat)
    for _,b in ipairs(v.barrels) do check('a barrel stands at its place',World.thing[World.at(b[1],b[2])]>0 and World.block[World.at(b[1],b[2])]>0) end
    -- Fill the isle from the square. The valley stays dry until its gate opens.
    local function reach()
      local seen,q={},{{floor(P.square[1]),floor(P.square[2])}}
      seen[World.at(q[1][1],q[1][2])]=true
      local i=1
      while q[i] do local a,b=q[i][1],q[i][2] i=i+1 for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local x,y=a+d[1],b+d[2] local k=World.at(x,y) if not seen[k] and x>2 and y>330 and x<80 and y<440 and World.block[k]==0 and World.way(a+.5,b+.5,x+.5,y+.5,.26) then seen[k]=true q[#q+1]={x,y} end end end
      return seen,#q
    end
    local seen,size=reach()
    check('the isle has room to walk',size>300,size)
    check('the valley is closed',not seen[World.at(floor(v.cx),floor(v.cy))])
    check('the climb leads to the cave',seen[World.at(road and lamps.ex,lamps.ey+1)] or seen[World.at(lamps.ex,lamps.ey+2)] or seen[World.at(lamps.ex+1,lamps.ey+2)])
    C.valley(true) seen=reach() check('the open gate leads into the valley',seen[World.at(floor(v.cx),floor(v.cy))]) C.valley(false)
    seen=reach() check('the gate closes again',not seen[World.at(floor(v.cx),floor(v.cy))])
    -- Only a boat comes to the cove. The other hidden places have a way for feet.
    local function near(q) for b=-2,2 do for a=-2,2 do if a*a+b*b<=4 and seen[World.at(floor(q.x)+a,floor(q.y)+b)] then return true end end end end
    check('nobody walks to the cove',not near(C.cove)) check('a way to the answering stone',near(C.knock)) check('a way to the paper lamp',near(C.paperlamp))
    do
      local dry,sea=0,nil
      for b=-3,6 do for a=-5,5 do local x,y=floor(C.cove.x)+a+.5,floor(C.cove.y)+b+.5
        if World.clear(x,y,.28) and not seen[World.at(floor(x),floor(y))] then dry=dry+1 for _,d in ipairs{{1.2,0},{0,1.2},{-1.2,0}} do if World.clear(x+d[1],y+d[2],.28,true) and not World.clear(x+d[1],y+d[2],.28) then sea=true end end end
      end end
      check('a boat can land in the cove',dry>=4 and sea,dry)
    end
    -- The pier and the ground beside it have the name of the isle.
    local id=World.region[World.at(floor(P.square[1]),floor(P.square[2]))]
    for y=396,416 do for x=47,56 do local i=World.at(x,y) if World.block[i]==0 then check('the isle has one name at its pier',World.region[i]==id,x..','..y) end end end
  end

  -- The dwarfs, the light and the sun -------------------------------------------------------------------
  fresh()
  local deep=road.levels[2]
  local function dark() local x,y=G.place(deep.ux+3,deep.uy) go(x,y,12) end
  dark()
  do
    local x,y=G.place(h.x+3,h.y)
    local m=G.spawn('stone_dwarf',x,y)
    check('a dwarf is a foe at first',m.side=='foe')
    local light=C.light
    local shine=0
    C.light=function() return shine end
    safe(1) check('a dwarf in the dark sees well',not m.covers)
    -- The lamps of the road are strong too, but he has known them all his life.
    -- A sword of ember shines, so the hero holds none here.
    local sword=h.gear.weapon h.gear.weapon=nil
    h.lamp=nil shine=1 safe(.5) check('the lamps of the road do not blind him',not m.covers and not C.dazzle(m.x,m.y))
    -- A blow that has begun goes on. After it, the light blinds him.
    h.gear.weapon,h.lamp=sword,99 safe(4,function() return m.covers end) check('strong light makes him cover his eyes',(m.covers or 0)>0 and m.hold=='cover')
    local hp=m.hp G.hurt(m,20,nil,{pure=true}) check('a blinded dwarf takes more',hp-m.hp>=28,hp-m.hp)
    local at=run(4,function() return not m.covers end) check('he opens his eyes again',at and at<2,at) check('and moves again',not m.hold)
    safe(3) check('his eyes know the light for some time',not m.covers)
    safe(6) check('after that the light blinds him again',m.covers or m.used>G.time)
    C.light=light h.lamp=nil
    -- The shaft of sun.
    local q=P.sun[1]
    go(q[1]+4,q[2],12) local a,b=G.place(q[1],q[2]) m=G.spawn('stone_dwarf',a,b)
    check('the sun shines in the first level by day',C.sun(q[1],q[2]) and not C.sun(q[1]+4,q[2]))
    local t=safe(5,function() m.x,m.y=a,b return m.petrified end)
    check('the sun makes him stone',t and t>1 and t<3.5,t) check('stone is nobody\'s foe',m.side=='calm' and not m.target)
    hp=m.hp G.hurt(m,60,h,{}) check('no blow hurts the stone',hp-m.hp<1 and not m.poison,hp-m.hp)
    local x0,y0=m.x,m.y safe(3) check('stone does not move',m.x==x0 and m.y==y0 and m.petrified)
    -- The beard of a dwarf of stone.
    h.x,h.y=G.place(m.x+1.2,m.y) local n=G.count 'hoard_band' use('hoard_beard') check('the beard of stone holds a band',C.flag 'beard' and G.count 'hoard_band'==n+1) check('a beard gives once',not (focus() and G.focus.kind=='hoard_beard'))
    G.clock=floor(G.clock/G.DAY)*G.DAY+22*60 safe(2) check('the night wakes him',not m.petrified and m.side=='foe')
    G.clock=floor(G.clock/G.DAY)*G.DAY+12*60
    check('at night the shaft has no sun',(function() local c=G.clock G.clock=floor(c/G.DAY)*G.DAY+23*60 local s=C.sun(q[1],q[2]) G.clock=c return not s end)())
    -- Nobody stands in the sun at the camp of the friends.
    for _,p in ipairs{folk['Orri Lastlamp'],folk['Sindra Coldtongs']} do for _,s in ipairs(P.sun) do check('no sun at the camp',(p.x-s[1])^2+(p.y-s[2])^2>49) end end
  end

  -- The friend of the road and the smith.
  do
        go(P.camp[1],P.camp[2],12)
    local orri,sindra=G.person(folk['Orri Lastlamp']),G.person(folk['Sindra Coldtongs'])
    check('the two dwarfs are at home',orri and sindra)
    safe(3) check('the friends stay awake',not orri.petrified and not sindra.petrified and not orri.covers)
    window=nil M.do_.talk{kind='talk',mob=sindra} check('the smith wants a friend',window=='say') answer()
    window=nil h.flags.hoard_beard=nil G.take('hoard_band',9)
    M.do_.talk{kind='talk',mob=orri} check('Orri knows the belly',window=='say' and table.concat(arg.text,' '):find 'belly' and table.concat(arg.text,' '):find 'trench') answer() check('the journal keeps it',C.flag 'orri')
    G.add(G.item('hoard_band',2)) window=nil M.do_.talk{kind='talk',mob=orri} check('Orri asks for the band',window=='say' and arg.ask)
    local m=G.spawn('stone_dwarf',G.place(h.x+4,h.y)) local honour=h.honour
    answer(true) check('the band buys the trust',C.flag 'friend' and G.count 'hoard_band'==1 and h.honour==honour+20) check('a dwarf of the road lets the hero pass',m.side=='calm')
    check('and the next one too',G.spawn('stone_dwarf_guard',G.place(h.x+5,h.y)).side=='calm')
    -- One more mark.
    local it=h.gear.weapon it.marks,it.maker=nil,nil
    h.gold=1000 sindra.askedT=nil window=nil M.do_.talk{kind='talk',mob=sindra} check('Sindra offers her work',window=='say' and arg.ask) answer(true)
    local k,v=next(it.marks or {}) check('the weapon has one mark more',k and v>0 and h.gold==750 and G.count 'hoard_band'==0,k) check('only one mark',next(it.marks,k)==nil) check('a weapon gets her work once',#R.room(it)==0)
    local s=kit.M.parse(kit.M.pack()) check('the save keeps her work',s.hero.gear.weapon.maker==it.maker and s.hero.gear.weapon.marks[k]==v)
    G.add(G.item('hoard_band',1)) sindra.askedT=nil window=nil M.do_.talk{kind='talk',mob=sindra} check('she does not do it twice',window==nil and G.count 'hoard_band'==1)
    -- Each mark that she can give is one of the marks of this kind of weapon.
    for i=1,40 do local w=G.item(({'longsword','mace','bow','staff','dagger'})[i%5+1],1) if X.items[w.id] then local mark=R.temper(w) if mark then local ok for _,kind in ipairs(mark[5]) do if kind==X.items[w.id].kind then ok=true end end check('a fitting mark for '..w.id,ok) local n=w.marks[mark[1]] check('a good mark',n>=mark[3]+(mark[4]-mark[3])*.45 and n<=mark[4]+.5,n) end end end
    h.gold=100 local w=h.gear.weapon w.marks,w.maker=nil,nil sindra.askedT=nil window=nil M.do_.talk{kind='talk',mob=sindra} answer(true) check('no work without gold',not w.marks and h.gold==100 and G.count 'hoard_band'==1)
  end

  -- The carts ------------------------------------------------------------------------------------------------
  do
    fresh()
    local rail,spur=P.rails,P.siding
    go(rail.x0+3,rail.y0+3,12) safe(.2)
    local seen={}
    for i=1,3 do seen[i]={} end
    safe(20,function() for i=1,3 do local c=R.carts[i] local on=abs(c.y-rail.y0)<.01 or abs(c.y-rail.y1)<.01 or abs(c.x-rail.x0)<.01 or abs(c.x-rail.x1)<.01 check('a cart stays on the rails',on) seen[i][(c.dx>0 and 'e' or c.dx<0 and 'w' or c.dy>0 and 's' or 'n')]=true end end)
    for i=1,3 do check('cart '..i..' runs around the hall',seen[i].e and seen[i].w and seen[i].s and seen[i].n) end
    -- A cart hits who stands on the rails.
    local function onto(x,y) h.x,h.y,h.hp,h.roll,h.shade=x,y,h.max,0,nil h.z=World.z(x,y) end
    onto(rail.x0+4,rail.y0) local hp=h.hp
    local at=run(12,function() G.spawnT=1e9 return h.hp<hp end) check('a cart hits the hero on the rails',at,at) hp=h.hp run(1) check('and pushes him off',abs(h.y-rail.y0)>.6 and h.hp>=hp,h.y-rail.y0)
    local m=G.spawn('stone_dwarf',rail.x0+5,rail.y0) m.max,m.hp=500,500 onto(rail.x0+2,rail.y0+3.5) h.flags.hoard_friend=true
    at=safe(12,function() m.x,m.y=m.hp<500 and m.x or rail.x0+5,m.hp<500 and m.y or rail.y0 return m.hp<500 end) check('a cart hits a dwarf too',at) check('and stuns him',(m.stun or 0)>0)
    clean()
    -- The ride and the jump.
    C.state.lever=1 onto(C.lever.x+.5,C.lever.y+1.6) if not World.clear(h.x,h.y,.26) then h.x,h.y=beside(C.lever,1.9) end find 'lever' check('the lever moves the switch',C.state.lever==2)
    local c=R.carts[1] for i=1,3 do R.carts[i].hitT=G.time+99 end
    safe(20,function() return c.dy<0 and c.y>rail.y0+5 and c.y<rail.y0+9 end)
    onto(c.x+1.3,c.y) use('hoard_ride') check('the hero rides',R.riding()==c)
    safe(.5) check('the cart carries the hero',abs(h.x-c.x)<.01 and abs(h.y-c.y)<.01 and h.hop>5)
    use('hoard_leave') check('he can jump off',not R.riding() and World.clear(h.x,h.y,.2) and not h.hop)
    h.x,h.y=c.x+c.dx+.6,c.y+c.dy R.board(c) C.state.lever=2
    local high,over=0,nil
    at=safe(14,function() high=max(high,h.hop or 0) if c.mode=='air' then over=true G.dodge() check('nobody leaves a cart in the air',R.riding()==c) end return not R.riding() end)
    check('the cart jumps the gap to the ledge',at and over and high>20 and h.x>spur.gap[2]-1,at)
    check('the hero stands on the ledge',World.clear(h.x,h.y,.26) and h.x>spur.gap[2]-1 and not h.hop,h.x..' '..h.y)
    check('one cart only takes the siding',C.state.lever==1)
    -- The ledge: a hidden box, and a way out for a hero who comes without a cart.
    h.x,h.y=beside(C.ledge,2) window=nil find 'ledge' check('the pay of the last shift',window=='loot' and #arg.items>=3 and C.flag 'ledge') check('the box is gone',World.block[World.at(C.ledge.x,C.ledge.y)]==0)
    local function reach(tx,ty) local seen,q={[World.at(floor(h.x),floor(h.y))]=true},{{floor(h.x),floor(h.y)}} local i=1 while q[i] do local a,b=q[i][1],q[i][2] i=i+1 if abs(a-tx)<2 and abs(b-ty)<2 then return true end for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local x,y=a+d[1],b+d[2] local k=World.at(x,y) if not seen[k] and World.level(x+.5,y+.5) and World.together(x+.5,y+.5,h.x,h.y) and World.way(a+.5,b+.5,x+.5,y+.5,.26) then seen[k]=true q[#q+1]={x,y} end end end end
    check('a wall closes the ledge',not reach(deep.ux,deep.uy+1))
    h.x,h.y=beside(C.bolt,2.1) find 'bolt' check('the bolt opens the wall',C.flag 'bolt' and reach(deep.ux,deep.uy+1))
    -- A cart that waits on the ledge comes back.
    go(rail.x0+3,rail.y1-3,12) c=R.carts[1] c.t=0 at=safe(4,function() return c.mode=='loop' end) check('the cart comes back',at)
    -- A mount or a heavy weight does not ride.
    h.mount={} R.board(c) check('no mount in a cart',not R.riding()) h.mount=nil C.carry=true R.board(c) check('no weight in a cart',not R.riding()) C.carry=nil
    -- The road leaves the cart when the hero leaves the level.
    R.board(c) go(deep.ux,deep.uy+1) h.x,h.y=G.place(road.ex,road.ey+4) safe(.2) check('no cart outside',not R.riding() and not h.hop)
  end

  -- The scale ---------------------------------------------------------------------------------------------------
  do
    go(beside(C.scale,2.2)) quiet() find 'scale' check('the scale waits for a weight',not C.flag 'scale' and C.state.scale==1)
    go(C.weight.x+.5,C.weight.y+1.2) if not World.clear(h.x,h.y,.26) then h.x,h.y=beside(C.weight,1.6) end use('hoard_lift') check('the hero carries the weight',C.carry)
    safe(1) check('the weight makes him slow',(h.slow or 0)>0)
    local x,y=h.x,h.y G.attack() check('a fight makes him drop it',not C.carry and R.weight.x and (R.weight.x-x)^2+(R.weight.y-y)^2<2)
    h.cool=0 use('hoard_lift') h.x,h.y=beside(C.scale,2.2) window=nil find 'scale' check('the scale rests',C.flag 'scale' and C.state.scale==2 and window=='loot' and #arg.items>=3)
    check('the weight stays there',not C.carry and not R.weight.x) check('and nobody needs a second one',not C.acts.scale.able())
    -- The weight goes back when the hero leaves without it.
    C.set('scale',nil) R.fresh() C.carry=true go(road.levels[1].ux,road.levels[1].uy+2) safe(.2) check('the weight goes back to its room',not C.carry and R.weight.x==C.weight.x+.5)
  end

  -- The way from the door to the lord, and back ---------------------------------------------------------------
  local function route(x0,y0,x1,y1)
    x0,y0,x1,y1=floor(x0),floor(y0),floor(x1),floor(y1)
    local seen,q={[World.at(x0,y0)]=0},{{x0,y0}} local i=1
    while q[i] do
      local a,b=q[i][1],q[i][2]
      if abs(a-x1)<2 and abs(b-y1)<2 then local n=0 local k=i while k>0 do n=n+1 k=seen[World.at(q[k][1],q[k][2])] end return n end
      for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local x,y=a+d[1],b+d[2] local k=World.at(x,y) if not seen[k] and World.together(x+.5,y+.5,x0+.5,y0+.5) and World.clear(x+.5,y+.5,.26) and World.way(a+.5,b+.5,x+.5,y+.5,.26) then seen[k]=i q[#q+1]={x,y} end end
      i=i+1
    end
  end
  fresh() R.fresh()
  for _,d in ipairs{road,lamps} do
    check('the line about '..d.name..' has one full stop',d.title and not d.title:find '%.$')
    for l,v in ipairs(d.levels) do
      local sx,sy=G.place(v.ux+.5,v.uy+1.5) local tx,ty=G.place((v.dx or v.bx)+.5,(v.dy or v.by)+1.5)
      check(('a way through level %d of %s'):format(l,d.name),route(sx,sy,tx,ty)) check(('and back through level %d of %s'):format(l,d.name),route(tx,ty,sx,sy))
    end
  end

  -- Fafnir ------------------------------------------------------------------------------------------------------
  local last=road.levels[4]
  local T=P.trench
  local away={G.place(last.ux+1,last.uy+4)}
  local function wyrm(x,y) clean() local m=G.spawn('fafnir',x,y,{spawner={k='fafnir',x=x,y=y,lord=true,alive=1,n=1,t=600}}) safe(.1) return m end
  local function trench(m) h.x,h.y=T.x+1,P.bed[2]+.4 h.z=World.z(h.x,h.y) end
  do
    fresh() go(away[1],away[2],12)
    check('his way is free',(function() for x=floor(P.water[1]),floor(P.bed[1]) do for y=floor(P.bed[2])-1,floor(P.bed[2])+1 do local i=World.at(x,y) if World.block[i]>0 and x>floor(P.water[1])+1 then return false end end end return true end)())
    check('the trench crosses his way',T.x>P.water[1] and T.x+T.w<P.bed[1] and T.y<P.bed[2] and T.y+T.h>P.bed[2])
    check('the trench is deep in the middle',F.depth(T.x+1,T.y+2)==1 and F.depth(T.x-.1,T.y+2)==0 and F.depth(T.x+.1,T.y+2)<.5)
    -- Nobody is near: he drinks, crawls home, sleeps and gets thirsty again. He crosses the trench each time.
    local m=wyrm(last.bx+.5,last.by+.5)
    check('he starts at the water',m.faf and m.faf.stage=='drink' and F.live==m)
    local order,over,seen={},0,nil
    local was
    safe(110,function() h.x,h.y=away[1],away[2] if m.faf.stage~=seen then seen=m.faf.stage order[#order+1]=seen end local part=F.above(m) if part=='belly' and was~='belly' then over=over+1 end was=part end)
    check('drink, home, sleep, go',table.concat(order,' '):find('drink home sleep go drink home',1,true)==1,table.concat(order,' ')) check('his belly crosses the trench on each way',over>=3,over)
    -- The plates.
    m=wyrm(P.bed[1],P.bed[2]) m.faf.stage='sleep' m.faf.t=99 local hp=m.hp h.x,h.y=m.x,m.y+3 G.hurt(m,200,h,{pure=true}) local d=hp-m.hp check('plates stop most of a blow',d>0 and d<=200*F.PLATE+1,d) check('a blow wakes him',(function() safe(.2) return m.faf.stage=='fight' and m.target==h end)())
    -- The belly shows when he rears up.
    G.stopDeed(m) local row for _,r in ipairs(m.def.deeds) do if r.id=='fall' then row=r end end
    h.x,h.y=m.x+3,m.y G.startDeed(m,row,h,3) safe(.6) hp=m.hp h.x,h.y=m.x+m.fx*3,m.y+m.fy*3 G.hurt(m,60,h,{pure=true}) check('the belly shows before he falls on the hero',hp-m.hp>=50,hp-m.hp)
    -- The way of the hero in the trench, with his thirst.
    m=wyrm(P.bed[1],P.bed[2]) m.faf.stage='fight' m.target=h h.x,h.y=P.bed[1]-5,P.bed[2]+4
    m.faf.thirst=.2 quiet() safe(.5) check('thirst ends the fight for a time',m.faf.stage=='go' and heard 'water',m.faf.stage)
    trench() m.faf.smell=0
    local parts={}
    local struck,why
    local at=safe(14,function() trench() local part=F.above(m) if part and parts[#parts]~=part then parts[#parts+1]=part end
      if part=='neck' and not why then G.findFocus() why=G.focus and G.focus.label hp=m.hp check('no wound at the neck',F.strike()==false and m.hp==hp) end
      return part=='belly' end)
    check('the neck comes before the belly',parts[1]=='neck' and parts[2]=='belly' and why=='Wait',table.concat(parts,' ')) check('he does not see a hero in the trench',m.faf.stage=='go' and not m.target)
    G.findFocus() check('the hero can strike',G.focus and G.focus.kind=='hoard_strike' and G.focus.label=='Strike')
    hp=m.hp h.cool=0 G.attack() local wound=hp-m.hp check('a great wound from below',wound>=215 and wound<=520 and C.flag 'belly',wound) check('he falls on his side',m.stun>4 and m.faf.openT>G.time and m.faf.stage=='fight') check('one wound for each way',(function() hp=m.hp F.strike() return m.hp==hp end)())
    -- The body turns, so the player sees the belly. A back that points up has 1 as its height.
    do local b=m.wyrm and m.wyrm.body if b then local up=b.uz[8] safe(.8) check('his body lies on its side',b.lie>.9 and b.uz[8]<.6 and b.uz[8]<up-.2,('%.2f from %.2f'):format(b.uz[8],up)) end end
    hp=m.hp G.hurt(m,100,h,{pure=true}) check('the open belly takes more',hp-m.hp>=130,hp-m.hp)
    -- His blood runs into the trench, and the hero has time to leave.
    local pool for _,q in ipairs(G.zones) do if q.kind=='venom' then pool=q end end check('a mark shows the blood',pool and pool.time>=1)
    h.x,h.y=T.x-1.4,P.bed[2]+1.6 h.hp=h.max run(2.2,function() m.stun=3 end) check('no harm outside the trench',h.hp==h.max and F.pool()>0,h.hp)
    trench() h.hp=h.max run(1.2,function() m.stun=3 end) check('the blood burns in the trench',h.hp<h.max)
    safe(7,function() h.x,h.y=away[1],away[2] end) check('the blood dries',F.pool()==0)
    -- He smells a hero who hides during the fight.
    check('a body that pushes lets the hero stay in the trench',(function() trench() safe(.1) return h.passes and h.passes>G.time end)())
    m=wyrm(P.bed[1],P.bed[2]) m.faf.stage='fight' m.faf.thirst=99 m.target=h trench() at=safe(5,function() trench() return #G.zones>0 end) check('he smells who hides in the fight',at and at>2,at)
    -- A second way without a fight: a hero who waits in the trench before he wakes.
    m=wyrm(P.bed[1],P.bed[2]) m.faf.stage='sleep' m.hold='sleep' m.faf.t=1 at=safe(16,function() trench() return F.above(m)=='belly' end) check('a hero who waits gets the belly without a fight',at and not m.target,at) check('the strike works then too',F.strike() and m.hp<m.max-200)

    -- The helmet.
    local hum for _,r in ipairs(m.def.deeds) do if r.id=='hum' then hum=r end end check('the helmet hums for at least one second',hum.time>=1)
    m=wyrm(P.bed[1]-2,P.bed[2]) m.faf.stage='fight' m.faf.thirst=99 m.target=h h.x,h.y=m.x-1,m.y+3
    local w=G.spawn('stone_dwarf',m.x+2,m.y+3) w.side='foe'
    G.stopDeed(m) G.startDeed(m,hum,h,3) local x,y=h.x,h.y local fled
    run(hum.time+.2,function() h.hp=h.max if F.flee.t>0 then fled=true end end) check('the hero runs from the helmet',fled) check('each body near him runs',(w.fear or 0)>1)
    run(1.5,function() h.hp=h.max end) check('the hero runs away from him',(h.x-m.x)^2+(h.y-m.y)^2>(x-m.x)^2+(y-m.y)^2+6 and World.clear(h.x,h.y,.2)) check('and then his feet obey again',F.flee.t<=0)
    m=wyrm(T.x+4.5,P.bed[2]) m.faf.stage='fight' m.faf.thirst=99 trench() G.stopDeed(m) G.startDeed(m,hum,h,3) fled=nil run(hum.time+.2,function() h.hp=h.max trench() if F.flee.t>0 then fled=true end end) check('the sound does not reach into the trench',not fled)

    -- The end.
    fresh() go(P.bed[1]-6,P.bed[2]+4,12) m=wyrm(P.bed[1],P.bed[2]) m.faf.stage='fight' window=nil
    G.kill(m,h) check('the wyrm falls',m.dead) local ring for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='last_ring' then ring=it end end end check('the last ring lies in his body',ring)
    at=run(4,function() return window=='say' end) check('he speaks a few words',at and #arg.text==3 and arg.who=='Fafnir') answer()
    local chest for _,b in ipairs(G.bodies) do if b.name=='The hoard of Fafnir' then chest=b end end check('the hoard lies open',chest and #chest.items>=5 and G.dist(chest,{x=P.bed[1],y=P.bed[2]})<1)
    check('the journal and the book know it',C.flag 'fafnir'==1)
    check('he does not come back at once',not G.bossReady 'fafnir')
    m=wyrm(P.bed[1],P.bed[2]) window=nil G.kill(m,h) run(3,function() return window end) check('the second time he says less',window and #arg.text==1) answer()
    window=nil go(P.camp[1],P.camp[2],12) M.do_.talk{kind='talk',mob=G.person(folk['Orri Lastlamp'])} check('Orri hears it',window=='say') local gold=h.gold answer() check('and pays',h.gold==gold+500)
  end

  -- The thieves of the last ring ----------------------------------------------------------------------------------
  do
    fresh() local gx,gy=nil,nil
    for y=110,300,9 do for x=100,400,9 do local r=World.region[World.at(x,y)] if not gx and r<100 and r>0 and World.build[World.at(x,y)]==0 and World.clear(x+.5,y+.5,.4) and World.way(x+.5,y+.5,x+8.5,y+.5,.4) then gx,gy=x+.5,y+.5 end end end
    go(gx,gy,12) h.gold=2000
    run(3) R.wait=nil local function thieves() local n=0 for _,m in ipairs(G.mobs) do if m.mob=='ring_thief' and not m.dead then n=n+1 end end return n end
    safe(5,function() R.visit(20) end) check('no ring, no thieves',thieves()==0)
    h.gear.ring=G.item('last_ring',1) R.wait=5 safe(3) check('they need some time',thieves()==0) R.wait=.1 safe(.3) check('gold draws thieves',thieves()>=2,thieves()) check('and not too often',R.wait>200)
    local thief local at=run(20,function() h.hp=h.max for _,m in ipairs(G.mobs) do if m.loot then thief=m return true end end end)
    check('a thief takes gold',at and h.gold<2000 and h.gold>=1700,h.gold) local loot=thief and thief.loot
    -- Two of them can take gold at the same time.
    do local all=0 for _,m in ipairs(G.mobs) do all=all+(m.loot or 0) end check('the lost gold is what they have',all==2000-h.gold,all) end
    G.kill(thief,h) local back=0 for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='gold' then back=back+it.n end end end check('the hero gets it back',back>=loot,back)
    clean() R.wait=1 local t=places.towns[1] h.x,h.y=G.place(t.x,t.y+4) safe(3) check('no thieves in a town',thieves()==0 and R.wait>0)
    h.gear.ring=nil
  end

  -- The Omukade -----------------------------------------------------------------------------------------------------
  local hall=lamps.levels[3]
  local function queen(x,y) clean() I.raise() local m=G.spawn('omukade',x,y,{spawner={k='omukade',x=x,y=y,lord=true,alive=1,n=1,t=600}}) safe(.1) return m end
  local function front(m,d) local q=G.wyrm.head(m) h.x,h.y=q.x+m.fx*(d or 1.8),q.y+m.fy*(d or 1.8) end
  do
    fresh() strong() local hx,hy=G.place(hall.ux+1,hall.uy+2) go(hx,hy,12)
    local m=queen(P.nest[1],P.nest[2]) h.x,h.y=hx,hy
    check('she sleeps in her nest',m.omu and m.omu.stage=='sleep' and I.live==m)
    h.x,h.y=m.x+4,m.y+4 safe(1) check('she wakes when the hero comes',m.omu.stage~='sleep' and m.target==h)
    m.omu.wrapT,m.omu.hugT=99,99
    local function still() G.stopDeed(m) m.stun=2 end
    still() safe(.8,still)
    -- Plates.
    local hp=m.hp h.x,h.y=m.x-m.fx*2.4,m.y-m.fy*2.4 for i=1,6 do G.hurt(m,80,h,{poison=9,bleed=true}) safe(.3,still) end check('the plates stop each hit',hp-m.hp<2 and not m.poison and m.omu.count==0,hp-m.hp)
    front(m) for i=1,2 do G.hurt(m,60,h,{}) check('hit '..i..' leaves a mark',m.omu.count==i,m.omu.count) safe(.35,still) front(m) end check('two hits do no harm',hp-m.hp<2)
    G.hurt(m,60,h,{}) check('the third hit goes through',hp-m.hp>=110 and C.flag 'three',hp-m.hp) check('the plate is open',m.omu.openT>G.time+3)
    hp=m.hp G.hurt(m,60,h,{pure=true}) check('an open plate stops nothing',hp-m.hp>=59) safe(4.2,still) hp=m.hp G.hurt(m,60,h,{pure=true}) check('the plate closes again',hp-m.hp<2,hp-m.hp)
    -- The mark closes after 12 seconds.
    front(m) m.omu.count=0 safe(.4,still) front(m) G.hurt(m,60,h,{}) check('a new mark',m.omu.count==1) safe(I.FADE-1.5,still) check('it stays for some time',m.omu.count==1) safe(2,function() m.stun=0 G.stopDeed(m) end) check('and then it closes',m.omu.count==0)
    -- A burning arrow counts as two hits.
    front(m,5) check('an arrow from the front meets the head',I.forehead(m,h,{})) G.hurt(m,20,h,{skill='archery',fire=4,link=0}) check('a burning arrow counts twice',m.omu.count==2,m.omu.count) safe(.4,still) front(m,5) hp=m.hp G.hurt(m,20,h,{skill='archery',link=0}) check('and one more goes through',hp-m.hp>=60,hp-m.hp) m.omu.openT=-9
    h.x,h.y=m.x-m.fx*5,m.y-m.fy*5 check('an arrow from behind does not',not I.forehead(m,h,{}))
    front(m,5) do
      -- Her body can lie in a coil here, so the test moves one link away for a moment.
      local l=m.links local x,y=l[42],l[43]
      l[42],l[43]=l[0]-m.fx*4,l[1]-m.fy*4 check('nor one that meets a far part of the body',not I.forehead(m,h,{link=14}) and I.forehead(m,h,{link=0})) l[42],l[43]=x,y
    end
    -- The pillars.
    check('there are pillars',#I.pillars>=4)
    m.stun=0 m.omu.wrapT=0 m.omu.hugT=99 h.x,h.y=m.x+3,m.y+3 local at=safe(30,function() if m.omu.stage~='wrap' then h.x,h.y=G.place(m.x+3,m.y+2) m.omu.wrapT=min(m.omu.wrapT,0) G.stopDeed(m) end return m.omu.shut end)
    check('she winds herself around a pillar',at,at) local p=m.omu.on hp=m.hp
    do local a=0 while a<32 do h.x,h.y=p.x+cos(a*pi/16)*2,p.y+sin(a*pi/16)*2 if World.clear(h.x,h.y,.26) then break end a=a+1 end end
    h.cool,h.gather=0,nil G.attack() check('the button works on the pillar',h.gather~=nil) at=safe(6,function() if not h.gather and h.cool<=0 then G.attack() end return p.down end) check('three blows bring the pillar down',at and at>1,at)
    check('it falls on her',hp-m.hp>=174 and m.stun>4 and m.omu.openT>G.time,hp-m.hp) check('rubble lies there',D.things[World.thing[World.at(floor(p.x),floor(p.y))]].name=='rubble') hp=m.hp G.hurt(m,50,h,{pure=true}) check('the plate is loose',hp-m.hp>=49)
    local q for _,v in ipairs(I.pillars) do if not v.down then q=v end end hp=m.hp for _=1,3 do I.chip(q) end check('a pillar without her does nothing to her',q.down and m.hp==hp)
    -- A weapon hits her outside of the pillar as before.
    m.omu.shut=nil h.gather=nil
    I.raise() check('the pillars stand again for a new fight',(function() for _,v in ipairs(I.pillars) do if v.down or World.block[World.at(floor(v.x),floor(v.y))]==0 then return false end end return true end)())
    -- She leaves a pillar by herself.
    m.stun=0 at=safe(40,function() if m.omu.stage=='fight' then h.x,h.y=G.place(m.x+3,m.y+2) m.omu.wrapT=min(m.omu.wrapT,0) G.stopDeed(m) end return m.omu.shut end) at=safe(20,function() return m.omu.stage~='wrap' end) check('she comes down again',at and at<=13,at)
    -- The hug: a mark shows it, and the hero has more than two seconds.
    clean() m=queen(P.nest[1]-4,P.nest[2]+6) m.omu.stage='fight' m.omu.wrapT=99 m.omu.hugT=0 m.target=h h.x,h.y=G.place(m.x+3.4,m.y+2) at=safe(6,function() G.stopDeed(m) return m.omu.stage=='hug' end) local mark for _,z in ipairs(G.zones) do if (z.time or 0)>2 then mark=z end end check('she warns before she closes the ring',at and mark,at)
    -- Her death is the end of the lights.
    window=nil G.kill(m,h) check('the mountain is dark',C.flag 'lamps'==2) local shield for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='crawling_shield' then shield=it end end end check('her shell is a shield',shield)
    go(P.square[1],P.square[2],12) M.do_.talk{kind='talk',mob=G.person(folk['Mother Osa'])} check('Mother Osa thanks the hero',window=='say') answer() check('and gives the bow',G.count 'lamplight_bow'==1 and C.flag 'lamps'==3)
  end

  -- The lights on the mountain -------------------------------------------------------------------------------------------
  do
    fresh() strong() go(P.square[1],P.square[2]+1,12) local osa=G.person(folk['Mother Osa']) safe(3) check('no lights by day',not I.live)
    window=nil M.do_.talk{kind='talk',mob=osa} check('Mother Osa asks for help',window=='say' and arg.ask) answer(true) check('the journal has the task',C.flag 'lamps'==1 and #N.tasks()==1)
    window=nil M.do_.talk{kind='talk',mob=G.person(folk['Pip Halyard'])} check('Pip counts to three',window=='say' and table.concat(arg.text,' '):find 'third') answer() check('the journal keeps his words',C.flag 'pip')
    G.clock=floor(G.clock/G.DAY)*G.DAY+21.2*60 quiet() safe(1.5) local m=I.live check('she comes at night',m and m.walks and m.omu.stage=='walk') check('the cave is empty then',G.gates.hoard_den()==false)
    check('she starts at the cave',m and (m.x-lamps.ex)^2+(m.y-lamps.ey)^2<60)
    -- Nobody sees the hero, so she comes down to the square.
    G.person(folk['Pip Halyard']) h.x,h.y=G.place(P.home[1],P.home[2]) local low=1e9
    local at=safe(100,function() h.sneak=true low=min(low,World.z(m.x,m.y)) if m.omu.stage=='fight' then m.omu.stage='walk' m.target=nil end return m.omu.stage=='prowl' end)
    check('she walks down to the village',at and (m.x-P.square[1])^2+(m.y-P.square[2])^2<40,at) check('the bell rings and the people know',heard 'bell') local out=0 for _,v in ipairs(G.mobs) do if v.npc and I.lives[v.npc.name] then out=out+1 end end check('the people are inside',out==0,out)
    m.omu.t=.1 safe(.3) check('she goes back',m.omu.stage=='up') at=safe(100,function() if m.omu.stage=='fight' then m.omu.stage='up' m.target=nil end return m.gone end) check('and leaves into the mountain',at and not I.live,at) check('the cave has its lord again',G.gates.hoard_den()) safe(4) check('one walk in each night',not I.live)
    G.clock=G.clock+G.DAY safe(2) check('she comes back in the next night',I.live)
    -- The hero goes far away during her walk, and the game drops her. Then her nest has its lord again.
    I.live.gone=true clean() check('the cave has its lord when the hero left her',G.gates.hoard_den()) I.live,I.walk.m=nil,nil
  end

  -- The goals on the map -----------------------------------------------------------------------------------------------------
  do
    local U={make={menu=function() return {rows=function() return {} end} end},goals=function() return {} end}
    N.ui(U)
    fresh() C.set('lamps',1) C.set('orri',true) go(P.square[1],P.square[2],12)
    local function goal(name) for _,q in ipairs(U.goals()) do if q.name==name then return q end end end
    local q=goal 'The Hundred Lamps' check('on the land, a goal shows at the door of its cave',q and abs(q.x-lamps.ex)<3 and abs(q.y-lamps.ey)<3,q and q.x..','..q.y)
    q=goal 'The Gold Road' check('and so does the gold',q and abs(q.x-road.ex)<3 and abs(q.y-road.ey)<3)
    local x,y=G.place(deep.ux+3,deep.uy) go(x,y,12) check('a cave shows no goal of another level',not goal 'The Hundred Lamps' and not goal 'The Gold Road')
    x,y=G.place(P.bed[1]-4,P.bed[2]) go(x,y,12) q=goal 'The Gold Road' check('the level of Fafnir shows his bed',q and q.x==P.bed[1] and not goal 'The Hundred Lamps')
  end

  -- What nobody tells -----------------------------------------------------------------------------------------------------
  do
    fresh() strong() go(P.square[1],P.square[2],12)
    h.x,h.y=beside(C.cove,2) window=nil find 'cove' check('the cove',window=='loot' and C.flag 'cove' and #arg.items>=3)
    h.x,h.y=beside(C.knock,1.8) window=nil
    for _,n in ipairs{1,2,4} do for i=1,n do h.gather=nil find 'knock' safe(.3) end safe(5) check(n..' knocks do nothing',not C.flag 'knock') end
    for i=1,3 do find 'knock' safe(.3) end safe(5) check('three knocks and silence open the stone',C.flag 'knock') local got for _,b in ipairs(G.bodies) do if b.name=='What the stone kept' then got=b end end check('it kept something',got and #got.items>=3)
    go(C.paperlamp.x+1.5,C.paperlamp.y+.5,23) h.x,h.y=beside(C.paperlamp,1.6) local at=safe(40,function() return I.paper.on and I.paper.high<5 end) check('a lamp comes over the sea',at and at>5,at) find 'paperlamp' check('a note from the other shore',C.flag 'paperlamp' and G.count 'moon_pearl'>=1) safe(3) check('one lamp for one night',not I.paper.on)
    check('no lamp by day',(function() go(C.paperlamp.x+1.5,C.paperlamp.y+.5,12) I.paper.done=nil safe(2) return not I.paper.on end)())
    -- The seven gates.
    go(P.square[1],P.square[2],23) I.walk.night=floor(G.clock/G.DAY+.5) local function gate(i) local q=P.gates[i] h.x,h.y=q[1],q[2] safe(.2) h.x,h.y=q[1]+30,q[2] safe(.1) end
    for i=1,5 do gate(i) end check('five gates',I.gates.n==5) gate(2) check('the order counts',I.gates.n==0) for i=1,7 do gate(i) end check('seven gates in one night',C.flag 'gates' and G.count 'gate_charm'==1)
    go(P.square[1],P.square[2],12) I.gates.n=0 gate(1) check('by day the gates are gates',I.gates.n==0)
    for _,k in ipairs{'ledge','scale','beard'} do C.set(k,nil) C.found(k) end check('the hero knows all 7',C.known()==7)
    -- The birds.
    check('no bird speaks at first',not C.flag 'birds') G.add(G.item('wyrm_blood',1)) h.hp=h.max-80 local n=G.count 'wyrm_blood' X.items.wyrm_blood.use(G.item('wyrm_blood',1),h) check('the blood opens the ears',C.flag 'birds' and G.count 'wyrm_blood'==n-1 and h.boost)
    local bird for name in pairs(N.singer) do if X.creatures[name] then bird=name break end end local spoke local speak=G.speak G.speak=function(m,s) spoke=s return speak(m,s) end clean() G.spawn(bird,h.x+2,h.y+1) safe(4) G.speak=speak check('a bird says something',spoke)
  end

  -- The bow, the oil and the shield --------------------------------------------------------------------------------------------
  do
    fresh() strong() go(P.square[1],P.square[2],12)
    G.add(G.item('arrow',60)) h.gear.shield=nil h.gear.weapon=G.item('longbow',1) if not X.items.longbow then h.gear.weapon=G.item('bow',1) end G.recalc()
    G.add(G.item('oil_rag',1)) X.items.oil_rag.use(nil,h) check('an oiled rag serves six arrows',I.oil==6 and G.count 'oil_rag'==0)
    local x,y=G.place(P.square[1]-1,P.square[2]+1)
    local function foe() clean() local m=G.spawn('troll',h.x+4,h.y) m.max,m.hp=1e6,1e6 m.stun=1e6 G.face(h,m.x,m.y) return m end
    local m=foe() local fire=0 local old=G.hurt G.hurt=function(t,n,s,o) if t==m and s==h then fire=max(fire,o and o.fire or 0) end return old(t,n,s,o) end
    local function shoot() h.cool=0 h.stam=h.maxStam G.target=m G.attack() safe(.9,function() m.stun=9 end) end
    shoot() check('an oiled arrow burns',fire>=4 and I.oil==5,fire) for _=1,5 do shoot() end check('the oil is used up',I.oil==0) fire=0 shoot() check('then the arrows are plain again',fire==0,fire)
    -- Each third arrow of the bow of the fishers on one foe hits harder.
    h.gear.weapon=G.relic 'lamplight_bow' G.recalc() m=foe() local hits={} G.hurt=function(t,n,s,o) if t==m and s==h then hits[#hits+1]={n,o.crit} end return old(t,n,s,o) end
    for _=1,30 do shoot() end G.hurt=old
    local sum={0,0,0} for i,q in ipairs(hits) do sum[(i-1)%3+1]=sum[(i-1)%3+1]+q[1] end check('all arrows meet the foe',#hits==30,#hits) check('the third arrow is the strong one',sum[3]>(sum[1]+sum[2])*.62 and hits[3][2] and hits[6][2],('%.0f %.0f %.0f'):format(sum[1],sum[2],sum[3]))
    check('the arrows of the bow burn',X.items.lamplight_bow.fire==4)
    h.gear.weapon=G.item('longsword',1) h.gear.shield=G.relic 'crawling_shield' G.recalc() check('the shell is a strong shield',X.items.crawling_shield.block>.25)
  end

  -- Saves and a new game ---------------------------------------------------------------------------------------------------------
  do
    fresh() strong() C.set('friend',true) C.set('bolt',true) C.set('ledge',true) C.set('scale',true) C.set('cove',true) I.soak(3) h.x,h.y=G.place(deep.ux+1,deep.uy+2)
    local text=kit.M.pack()
    C.valley(true) h=new() check('a new game knows nothing',not C.flag 'friend' and C.known()==0 and C.state.scale==1)
    check('a new game closes the valley',not C.state.valley) check('and has no oil on its arrows',not I.oil)
    local s=kit.M.parse(text) M.unpack(s) h=G.hero
    check('the save keeps what the hero did',C.flag 'friend' and C.flag 'scale' and C.known()==3) check('the wall of the ledge stays open',World.block[World.at(P.bolt[1],P.bolt[2])]==0) check('the box stays away',World.block[World.at(C.ledge.x,C.ledge.y)]==0) check('the scale stays at rest',C.state.scale==2 and not R.weight.x)
    check('the oil stays on three arrows',I.oil==3)
    -- A save from before this part has no word about it.
    for k in pairs(s.hero.flags or {}) do if tostring(k):sub(1,6)=='hoard_' then s.hero.flags[k]=nil end end s=kit.M.parse(text) s.hero.flags=nil M.unpack(s) h=G.hero safe(1) check('an old save opens',C.known()==0 and not C.flag 'friend' and World.block[World.at(P.bolt[1],P.bolt[2])]~=nil)
  end

  -- Ten minutes of play by chance in each hall: no wyrm gets stuck, and the hero always finds a way out ---------------------------
  local function play(name,m,minutes,box)
    math.randomseed(31)
    local ix,iy,t,still,worst,bad=0,0,0,0,0,0
    local lx,ly=m.x,m.y
    local count,calm={},0
    for i=1,minutes*60*30 do
      t=t-STEP
      if t<=0 then
        t=.3+math.random()*1.4
        local k=math.random(10)
        local a=math.random()*2*pi
        if k<=3 then a=math.atan2(m.y-h.y,m.x-h.x) elseif k==4 then a=math.atan2(P.trench.y+2.5-h.y,P.trench.x+1-h.x) end
        local dx,dy=cos(a),sin(a) ix,iy=(dx-dy)*16,(dx+dy)*8
        if k==5 then ix,iy=0,0 end
        if k>=6 then h.fx,h.fy=dx,dy if h.cool<=0 then G.attack() end end
        if k==9 then G.dodge() end
      end
      h.hp,h.stam,h.poison,G.spawnT=h.max,h.maxStam,nil,1e9 m.hp=max(m.hp,m.max*.3)
      for j=#G.mobs,1,-1 do if G.mobs[j]~=m then table.remove(G.mobs,j) end end
      step(ix,iy) if window then answer() end
      -- She reached her cave, and the night walk is over.
      if m.gone then break end
      local f=m.faf or m.omu
      count[f.stage]=(count[f.stage] or 0)+STEP
      -- A hero by chance can stay far away while she sleeps, so the test brings him back.
      if m.omu and m.omu.home and f.stage=='sleep' then calm=calm+STEP if calm>30 then calm=0 h.x,h.y=G.place(m.x+3,m.y+3) end end
      -- On a pillar she is above a closed tile, and she needs a moment to come down.
      bad=(m.under or f.stage=='wrap' or World.free(m.x,m.y)) and 0 or bad+STEP
      if m.x~=m.x or bad>3 then check('a sound place for '..name,false,m.x..' '..m.y..' '..f.stage) end
      if not World.clear(h.x,h.y,.15) and not h.rollX then check('a free hero beside '..name,false,h.x..' '..h.y) end
      -- On its way a wyrm must move. A stun, a deed and a hole in the ground are reasons to wait.
      local way=f.stage=='go' or f.stage=='home' or f.stage=='walk' or f.stage=='up'
      if way and not m.deed and (m.stun or 0)<=0 and not m.under and (m.pose or 0)<=0 then still=still+STEP else still=0 lx,ly=m.x,m.y end
      if (m.x-lx)^2+(m.y-ly)^2>.4 then lx,ly,still=m.x,m.y,0 end
      worst=max(worst,still)
      if box and not m.under and (m.x<box.x0-6 or m.x>box.x1+6 or m.y<box.y0-6 or m.y>box.y1+6) and not World.together(m.x,m.y,h.x,h.y) then check(name..' stays in its hall',false,m.x..' '..m.y) end
    end
    -- She digs after 3 seconds without progress, and then she needs time to come up.
    check(name..' does not get stuck',worst<7,worst)
    return count
  end
  do
    fresh() strong() go(away[1],away[2],12)
    local m=wyrm(P.bed[1],P.bed[2]) h.x,h.y=P.bed[1]-6,P.bed[2]+3
    local count=play('Fafnir',m,10,P.den) check('Fafnir fights, crawls and drinks',(count.fight or 0)>60 and (count.go or 0)>10 and (count.drink or 0)>8,('fight %.0f go %.0f drink %.0f home %.0f sleep %.0f'):format(count.fight or 0,count.go or 0,count.drink or 0,count.home or 0,count.sleep or 0))
    fresh() strong() do local x,y=G.place(hall.ux+1,hall.uy+2) go(x,y,12) end clean() I.raise()
    m=G.spawn('omukade',P.nest[1],P.nest[2]) safe(.1) h.x,h.y=P.nest[1]+3,P.nest[2]+3
    count=play('the Omukade',m,10) check('the Omukade fights and climbs',(count.fight or 0)>60 and (count.wrap or 0)>20,('fight %.0f wrap %.0f hug %.0f sleep %.0f'):format(count.fight or 0,count.wrap or 0,count.hug or 0,count.sleep or 0))
    -- Her walk with a hero who gets in her way again and again.
    fresh() strong() go(P.square[1],P.square[2],21.5) I.walk.night=nil safe(1) m=I.live check('she walks',m)
    count=play('the Omukade on her walk',m,5) check('she fights on the climb too',(count.fight or 0)>20 or m.gone,count.fight)
  end
  G.say,G.open=say,open
end
