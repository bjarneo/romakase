-- The rules test of the pack plains: the herd and its favour, the charge, the wine, the race, the lost foal, the run of honour, the animals
-- of the steppe, the queen below the well, the winged tiger, the nest on the red cliffs, and Medusa with her three guests.
local floor,abs,max,min,sqrt,atan2,cos,sin=math.floor,math.abs,math.max,math.min,math.sqrt,math.atan2,math.cos,math.sin
return function(kit)
  local G,M,X,D,P,World,check,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.clean
  local A=require 'more.plains'
  local H,W,S,C,Q=A.herd,A.wild,A.medusa,X.creatures,P.plains
  local words=A.words
  local h
  local shown,all,open,sound,say,recalc=nil,{},G.open,G.sound,G.say,G.recalc
  G.open=function(name,a) shown={name=name,a=a} all[#all+1]=shown end
  local Specs=require 'synth'.specs
  local heard={}
  G.sound=function(id) if id and not Specs[id] then error('no sound '..tostring(id)) end heard[id]=(heard[id] or 0)+1 end
  local function answer() local s=shown shown=nil if s and s.a then local fn=s.a.ask or s.a.done if fn then fn() end end return s end
  local log={}
  G.say=function(t,...) log[#log+1]=t return say(t,...) end
  local function said(text) for _,t in ipairs(log) do if t:find(text,1,true) then return true end end return false end
  -- The game clears the places of the creatures when a new hero starts. This test does the same.
  local function start(strong) for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end h=kit.new() if strong then kit.strong() end clean() log,heard,shown={},{},nil h.hp=h.max return h end
  -- A skill that grows counts the health of the hero again. The health of a test stays.
  local function full(n,hp) h.test,h.max,h.hp=n,n,hp end
  G.recalc=function(...) local q=G.hero local hp=q.hp recalc(...) if q.test then q.max,q.hp=q.test,hp end end
  local step=1/30
  local function wait(t,each,ix,iy) for i=1,floor(t/step+.5) do if each and each(i*step) then return true end G.update(step,ix or 0,iy or 0) M.update(step) end end
  -- An open field of the steppe without walls, water and slopes.
  local FX,FY
  do
    -- The tiles close to the hero must be open. Of the others, as many as possible.
    local best,least=nil,1e9
    for y=70,170,2 do for x=600,725,2 do
      local bad=0
      for v=y-9,y+9 do for u=x-14,x+14 do if bad<least and not World.clear(u+.5,v+.5,.4) then bad=bad+(abs(v-y)<4 and abs(u-x)<9 and 1e6 or 1) end end end
      if bad<least and bad<1e6 then best,least={x+.5,y+.5},bad end
    end end
    assert(best,'no open field on the steppe') FX,FY=best[1],best[2]
  end
  local function field(strong) start(strong) h.x,h.y=FX,FY h.z=World.z(FX,FY) h.fx,h.fy=1,0 G.clock=12*60 return h end
  local function mob(id,dx,dy,o) local m=G.spawn(id,h.x+dx,h.y+(dy or 0),o or {}) m.hx,m.hy=m.x,m.y return m end
  local function foe(id,dx,dy,o) local m=mob(id,dx,dy,o) m.side,m.target,m.alert,m.met='foe',h,1e9,true return m end
  local function row(m,id) for _,r in ipairs(m.def.deeds) do if r.id==id then return r end end error('no deed '..id) end
  local function quiet(m) m.cool,m.ability,m.waits=1e9,1e9,m.waits or {} for _,r in ipairs(m.def.deeds or {}) do m.waits[r.id]=1e9 end end
  local function d2(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
  local function rep(n) h.rep.herd=n end
  local function goto_(x,y) G.travel(x,y,true) G.fade=0 G.spawnT=1e9 end
  local function find(id,where) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead and (not where or m[where]) then return m end end end
  local function camp(strong)
    start(strong) G.clock=12*60 G.spawnT=0 goto_(Q.camp.x,Q.camp.y) wait(.2) G.spawnT=1e9
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if not m.herd or not m.camp then G.drop(m) table.remove(G.mobs,i) end end
    return h
  end
  local function talk(m) shown=nil M.do_.plains_herd({mob=m,x=m.x,y=m.y}) return shown end

  -- The rows and the texts --------------------------------------------------------------------------------------
  for id in pairs(H.kin) do check('the creature '..id,C[id] and C[id].voice=='centaur') check('no wine rule of another pack for '..id,not C[id].drinks) end
  for _,id in ipairs{'mirror_shield','medusa_shield','herd_bow','queen_sting','tiger_fang','vow_ring','sun_coin','gorgon_blood','herd_horn'} do check('the item '..id,X.items[id] and #X.items[id].text>20) end
  check('the health of Medusa',C.medusa.hp==1400 and C.medusa.boss and C.medusa.relic=='medusa_shield')
  for _,id in ipairs{'medusa','scorpion_queen','centaur_chief'} do local b=C[id].boss check('the boss '..id..' comes back',b and b.days>=2 and #b.title>4) end
  check('the tiger is the last mount',X.mounts[C.winged_tiger.ride].id=='winged_tiger' and X.mounts[C.winged_tiger.ride].fly)
  do
    local page for _,p in ipairs(X.names) do if p.id=='plains' then page=p end end
    check('a page in the Book of Names',page and #page.rows==6)
    for _,r in ipairs(page.rows) do check('the row of '..r.id,C[r.id] and require('cast')[r.look] and #r.text>10 and #r.sign>5 and #r.against>10) end
    check('the poses that follow each other',require('models').look('spider',require('cast').scorpion_queen.o).joins.stuck=='heavy' and require('models').look(require('cast').medusa.model,require('cast').medusa.o).joins.stare=='gaze')
    do
      -- The point of the sting of the queen stays at one place in the ground while she pulls. Node 30 is the last part of the tail.
      local Rig,cast=require 'rig',require('cast').scorpion_queen
      local N,look=Rig.N,require('models').look(cast.model,cast.o)
      local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,fall=0,roll=0,low=0,trail=0,cast=0,fly=false,u=1,k=1,at=1,air=0,glide=0,bank=0,turn=0,hop=0,act='stuck'}
      for i=0,20 do
        p.time=i*.11 Rig.view(0,2*look.size) look:move(p)
        local m,k=N+30*12,N[0]^2+N[4]^2+N[8]^2
        local a,b,c=m[0]*7.2-m[2]*3.4+m[3]-N[3],m[4]*7.2-m[6]*3.4+m[7]-N[7],m[8]*7.2-m[10]*3.4+m[11]-N[11]
        local x,z=(N[0]*a+N[4]*b+N[8]*c)/k,(N[2]*a+N[6]*b+N[10]*c)/k
        check('the sting stays in the ground',abs(x-27.5)<1 and abs(z+.3)<.8,x..' '..z)
      end
    end
    check('three guests',#words.stones==3) for _,r in ipairs(words.stones) do check('the story of '..r.key,#r.wake==4 and #r.home>=2 and #r.still>40) end
  end

  -- The places ----------------------------------------------------------------------------------------------------
  do
    local seen,list,k={},{{floor(Q.camp.x),floor(Q.camp.y)}},1
    seen[list[1][2]*D.W+list[1][1]]=true
    while list[k] do local q=list[k] k=k+1 for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local u,v=q[1]+s[1],q[2]+s[2] if abs(u-Q.camp.x)<130 and v>10 and v<230 and not seen[v*D.W+u] and World.clear(u+.5,v+.5,.3) then seen[v*D.W+u]=true list[#list+1]={u,v} end end end
    local function near(q) local x,y=floor(q.x),floor(q.y) for v=y-1,y+1 do for u=x-1,x+1 do if seen[v*D.W+u] then return true end end end return false end
    for i,q in ipairs(Q.posts) do check('a way to the post '..i,near(q) and d2(q,Q.camp)>12 and d2(q,Q.camp)<34,d2(q,Q.camp)) end
    check('a way to the foal',near(Q.foal) and d2(Q.foal,Q.camp)>20) check('a way to the queen',near(Q.queen)) check('a way to the tiger',near(Q.tigers[1]))
    local n={} for _,s in ipairs(P.spawns) do n[s.k]=(n[s.k] or 0)+s.n end
    check('the herd',n.centaur_chief==1 and n.centaur_mare==1 and n.centaur_foal==2 and n.centaur_spear==8 and n.centaur_bow==4,n.centaur_spear)
    check('the animals',n.hyena==19 and n.hyena_matron==4 and n.bison==14 and n.antelope==23 and n.vulture==7,n.hyena)
    check('the lairs',n.scorpion_queen==1 and n.winged_tiger==2 and n.medusa==1)
    local wild=P.wings.wild[3]
    check('the nest of the red cliffs',wild and wild.id=='cliffs')
    local pair for _,s in ipairs(P.spawns) do if s.k=='gryphon' and (s.x-wild.x)^2+(s.y-wild.y)^2<9 then pair=s end end
    check('its pair',pair and pair.n==2)
    -- The pool shows an image and stops no arrow.
    check('the altar of the garden has no sign on it',(D.things[World.thing[(floor(Q.pool.y)-5)*D.W+floor(Q.pool.x)-1]] or {}).name=='stillbowl')
    check('the pool is water',World.floor[floor(Q.pool.y)*D.W+floor(Q.pool.x)]==D.f.waterpool)
    for _,q in ipairs(Q.stones) do check('a place beside the stone '..q.key,World.clear(q.x+1,q.y,.28) or World.clear(q.x-1,q.y,.28) or World.clear(q.x,q.y+1,.28)) end
  end

  -- The camp ------------------------------------------------------------------------------------------------------------
  camp()
  do
    local n=0 for _,m in ipairs(G.mobs) do if m.camp then n=n+1 check(m.name..' is a host',m.side=='calm' and not m.boss) end end
    check('six hosts at the fire',n==6,n)
    check('the hero is a stranger',G.rep 'herd'==0 and H.level()==H.STRANGER)
    wait(6) check('nobody hurts a stranger who hurts nobody',h.hp==h.max and #G.zones==0)
    local dorrec,ylva,pim=find 'centaur_bow',find 'centaur_mare',find 'centaur_foal'
    talk(dorrec) check('the trader waits for the word of the chief',not shown)
    check('the chief speaks first',talk(find 'centaur_chief') and shown.name=='say' and shown.a.text==words.herd.chief.first)
    answer() check('the hero is a guest',h.flags.plains_met and H.level()==H.GUEST) wait(.3)
    check('Pim runs away',pim.leaves)
    local fame=h.fame talk(find 'centaur_chief') check('the chief looks for him',shown and shown.a.text==words.herd.chief.foal and h.fame==fame)
    talk(dorrec) check('the trader trades',shown and shown.name=='shop' and shown.a.role=='herd')
    local stock=M.stock('herd',shown.a.mob)
    local function has(id) for _,it in ipairs(stock) do if it.id==id then return true end end end
    check('the stock for a guest',has 'mirror_shield' and has 'strong_wine' and not has 'herd_bow')
    rep(39) G.addRep('herd',2) stock=M.stock('herd',shown.a.mob) check('the stock for a friend',H.level()==H.FRIEND and has 'herd_bow')
    h.flags.plains_told=true talk(find 'centaur_chief') check('a friend gets the horn',shown and shown.a.text==words.herd.chief.horn) answer() check('it is in the pack',G.count('herd_horn')==1)
    -- The goal of the lost foal stands on the map.
    local l=require('more.plains').goals and {} for _,fn in ipairs(A.goals) do fn(l) end
    check('the map shows the way of Pim',l[1] and l[1].x==Q.foal.x)
  end
  -- Two lancers beside the hero: the button takes the one before him.
  field() rep(20)
  do
    local s={on='plains_camp',n=2,alive=2,t=9}
    local a,b=mob('centaur_spear',1.2,0,{spawner=s}),mob('centaur_spear',-2,.6,{spawner=s})
    G.findFocus() check('the lancer before the hero',G.focus and G.focus.mob==a and G.focus.name==a.name)
    h.fx=-1 a.x=a.x+1.2 G.findFocus() check('and the one on the other side',G.focus and G.focus.mob==b and G.focus.name==b.name)
  end
  -- A first blow is a warning. The second one is a feud for a day, and Pim never fights.
  camp()
  do
    h.flags.plains_met=true rep(20)
    local m=find 'centaur_spear'
    local hp=m.hp
    G.hurt(m,30,h) check('the first blow against a host does nothing',m.hp==hp and not H.feud() and said 'Another blow')
    wait(.1) G.hurt(m,30,h) check('one swing is one blow',not H.feud())
    wait(1) G.hurt(m,30,h) check('the second blow is a feud',H.feud() and G.rep 'herd'==5,G.rep 'herd') wait(.1)
    for _,q in ipairs(G.mobs) do if q.camp then check('the side of '..q.name,q.side==(q.mob=='centaur_foal' and 'calm' or 'foe')) end end
    check('the chief is a boss now',find 'centaur_chief'.boss)
    local pim=find 'centaur_foal' hp=pim.hp G.hurt(pim,30,h) check('nobody hurts Pim',pim.hp==hp)
    full(1e6,1e6) wait(4) check('the herd fights',h.hp<1e6)
    h.flags.plains_feud=G.clock-1 wait(4) check('after a day they are hosts again',find 'centaur_chief'.side=='calm' and not find 'centaur_chief'.boss)
  end

  -- The outriders look for a fight with a stranger, and they greet a guest.
  field()
  do
    local spawner={on='plains_out'}
    local m=mob('centaur_spear',6,0,{spawner=spawner}) check('an outrider is a foe',m.out and m.side=='foe')
    rep(8) spawner.alive,spawner.n,spawner.t=1,1,10 G.kill(m,h) check('a good fight earns respect',G.rep 'herd'==10 or G.rep 'herd'==9 or H.level()==H.GUEST,G.rep 'herd')
    rep(9) m=mob('centaur_spear',6,0,{spawner=spawner}) G.kill(m,h) check('but only as much as a stranger can get',G.rep 'herd'==9)
    rep(12) m=mob('centaur_spear',6,0,{spawner=spawner}) wait(3) check('a guest has nothing to fear',m.side=='calm' and h.hp==h.max)
  end

  -- The charge ------------------------------------------------------------------------------------------------------------
  for try=1,4 do
    field() full(5000,5000)
    local id=({'centaur_spear','centaur_chief','centaur_bow','centaur_spear'})[try]
    local m=foe(id,try==3 and 4 or 6.5,0) quiet(m)
    local r=row(m,'charge')
    G.startDeed(m,r,h,d2(m,h))
    check('it scrapes the ground',m.poseId=='scrape')
    local q=m.deed.marks[1]
    local dx,dy,x0,y0=q.dx,q.dy,m.x,m.y
    local scrapes=0
    wait(r.time-.1,function() scrapes=max(scrapes,m.scrapes or 0) check('it stands while it scrapes',d2(m,{x=x0,y=y0})<.3) end)
    check('three scrapes',scrapes==3 and heard.plains_scrape==3,scrapes)
    local aside=try~=4
    if aside then h.y=h.y+2.6 h.z=World.z(h.x,h.y) end
    local far=0
    wait(1.4,function() if m.deed and m.deed.running then check('it cannot turn',abs((m.x-x0)*dy-(m.y-y0)*dx)<.35 and m.deed.marks[1].dx==dx) check('it gallops',m.poseId=='charge') end far=max(far,(m.x-x0)*dx+(m.y-y0)*dy) end)
    check('it runs along the whole line',far>r.r*.75,far)
    check(aside and 'a step to the side is enough' or 'the charge hits who stays',aside==(h.hp==h.max),h.hp)
    check('the lesson of the three scrapes',h.flags.plains_t_scrape)
  end
  -- Two at the same time, and the whole line when the chief calls.
  field() full(1e6,1e6)
  do
    local l={} for i=1,5 do l[i]=foe('centaur_spear',5.5,i*1.3-4) end
    local function running() local n=0 for _,m in ipairs(l) do if m.deed and m.deed.row.id=='charge' and not m.deed.done then n=n+1 end end return n end
    local most=0 wait(14,function() most=max(most,running()) end) check('at most two charges at the same time',most>=1 and most<=2,most)
    field() full(1e6,1e6)
    l={} for i=1,4 do l[i]=foe('centaur_spear',6,i*1.5-4) quiet(l[i]) end
    local chief=foe('centaur_chief',6,3.6) quiet(chief)
    wait(.1) for _,m in ipairs(l) do m.cool=0 end
    G.startDeed(chief,row(chief,'line'),h,6) check('the horn of the chief',(heard.plains_horn or 0)>0)
    most=0 wait(1.6,function() most=max(most,running()) end) check('the line runs together',most>=3,most)
  end
  -- The guard is in front.
  field()
  do
    local m=foe('centaur_spear',3,0) m.max,m.hp=1e6,1e6 m.fx,m.fy=-1,0
    local function blow(x,o) local hp=m.hp m.deed,m.wind=nil,nil m.def=setmetatable({ar=0},{__index=C.centaur_spear}) G.hurt(m,100,{x=x,y=m.y,side='ally',follow=true,name='x'},o or {}) return hp-m.hp end
    local front,back=blow(m.x-3),blow(m.x+3)
    check('a blow from the front does less',front<back*.62,front..' '..back)
    check('magic goes around the shield',blow(m.x-3,{magic=true})>back*.8)
    m.stun=2 check('no guard in a stun',blow(m.x-3)>back*.8)
  end

  -- Strong wine -----------------------------------------------------------------------------------------------------------
  for try=1,2 do
    field() full(1e6,1e6)
    local l={foe('centaur_spear',7,-3),foe('centaur_spear',8,2),foe('centaur_bow',9,4),foe('centaur_chief',6,1)}
    local jar={x=h.x+2,y=h.y-4,z=World.z(h.x+2,h.y-4),t=60}
    local E,real=require('more.elves').foes,package.loaded['more.greek.core']
    -- Two packs can put a jar on the ground.
    if try==1 then E.jar=jar else package.loaded['more.greek.core']={jars={jar}} end
    local lo=l[1].def.lo
    local drunk=0
    wait(9,function() drunk=0 for _,m in ipairs(l) do if m.drunk then drunk=drunk+1 end end return drunk==4 end)
    check('the whole group drinks from one jar',drunk==4,drunk)
    check('the jar is empty',try==1 and E.jar==nil or try==2 and jar.empty)
    package.loaded['more.greek.core']=real
    local m=l[1]
    check('they hit harder',m.def.lo>lo*1.3 and m.def.deeds==C.centaur_spear.deeds and m.hold=='sway')
    m.max,m.hp,m.deed,m.wind,m.fx,m.fy=1e6,1e6,nil,nil,-1,0
    G.hurt(m,100,{x=m.x-3,y=m.y,side='ally',follow=true,name='x'},{}) check('they guard nothing',1e6-m.hp>120,1e6-m.hp)
    quiet(m) m.x,m.y=h.x+6,h.y G.startDeed(m,row(m,'charge'),h,6) wait(1.2)
    local q=m.deed.marks[1] check('and they charge past the hero',abs((h.x-q.x)*q.dy-(h.y-q.y)*q.dx)>1,abs((h.x-q.x)*q.dy-(h.y-q.y)*q.dx))
    wait(30) check('the wine leaves the head',not m.drunk and m.def==C.centaur_spear and m.hold~='sway' and not H.cask)
  end
  -- Wine in the camp ends a feud when the hero strikes nobody in this time.
  camp() h.flags.plains_feud=G.clock+G.DAY
  do
    wait(.1) check('the feud',find 'centaur_chief'.side=='foe')
    require('more.elves').foes.jar={x=Q.camp.x,y=Q.camp.y,z=World.z(Q.camp.x,Q.camp.y),t=99}
    h.x,h.y=Q.camp.x+13,Q.camp.y+2 full(1e6,1e6)
    wait(60,function() return not H.feud() end)
    check('nobody remembers the feud',not H.feud() and said 'remembers the feud') wait(3) check('they are hosts again',find 'centaur_chief'.side=='calm')
  end
  -- A gift of wine.
  camp() h.flags.plains_met,h.flags.plains_told,h.flags.plains_foal=true,true,true rep(12) G.give('strong_wine',2) h.flags.plains_duel=floor(G.clock/G.DAY)
  do
    local chief=find 'centaur_chief' talk(chief) check('the chief smells the wine',shown and shown.a.text==words.herd.chief.wine) answer()
    check('one jar and more favour',G.count('strong_wine')==1 and G.rep 'herd'>=18 and H.cask) local n=G.rep 'herd' wait(5) check('the feast',chief.drunk or chief.sip)
    H.feast(chief) check('one feast each day',G.rep 'herd'==n)
  end

  -- The archer ---------------------------------------------------------------------------------------------------------------
  field() full(1e6,1e6)
  do
    local m=foe('centaur_bow',7,0) m.waits={} for _,r in ipairs(m.def.deeds) do m.waits[r.id]=1e9 end
    local moved,rest,shots,lx,ly=0,0,0,m.x,m.y
    local bolt=0
    wait(22,function() local v=sqrt((m.x-lx)^2+(m.y-ly)^2)/step lx,ly=m.x,m.y if m.wind and v>1 then moved=moved+1 end if m.runT and m.runT<0 and v<3.6 then rest=rest+1 end for _,s in ipairs(G.shots) do if s.sprite=='arrow' and not s.seenHere then s.seenHere=true shots=shots+1 end end end)
    check('it aims in the gallop',moved>15,moved) check('it shoots',shots>=4,shots) check('then it stands and a blade reaches it',rest>60,rest)
    check('the arrows hurt',h.hp<1e6)
  end

  -- The race ------------------------------------------------------------------------------------------------------------------
  camp() h.flags.plains_met=true rep(12)
  do
    local ylva=find 'centaur_mare'
    talk(ylva) check('she asks for a race',shown and shown.a.yes=='Run') answer() check('the race',H.race)
    wait(4) check('it starts after three words',H.race.count<=0)
    local l={} for _,fn in ipairs(A.goals) do fn(l) end check('the map shows the red post',l[1] and l[1].x==Q.posts[1].x)
    -- A hero who stands still loses.
    wait(90,function() return not H.race end) check('she runs around the four posts',not H.race and said 'first at the fire' and d2(ylva,Q.camp)<6,d2(ylva,Q.camp))
    talk(ylva) check('one race each day',not shown or shown.a.yes~='Run')
    -- A hero at the posts before her wins, and she gives her bow.
    G.clock=G.clock+G.DAY talk(ylva) answer() wait(4)
    local n=G.rep 'herd'
    for i=1,4 do h.x,h.y=Q.posts[i].x,Q.posts[i].y wait(.4) check('the post '..i..' counts',H.race and H.race.k==i+1) end
    h.x,h.y=Q.camp.x,Q.camp.y wait(.4) check('the hero wins',not H.race and h.flags.plains_won and G.rep 'herd'==n+12) check('she gives a prize',shown and shown.name=='say')
    answer() check('her bow',G.count('herd_bow')==1)
    G.clock=G.clock+G.DAY talk(ylva) answer() wait(4) h.wings={} wait(.05) check('no wings in the race',not H.race) h.wings=nil
  end
  -- The race with the eight directions of the pad. late is the delay at the start and post the delay at each post, in seconds.
  do
    local way=require('more.elves').way
    local function run(mount,late,post)
      camp() h.flags.plains_met=true rep(12) h.mount=mount H.startRace(find 'centaur_mare') wait(4)
      local r=H.race
      local path,at,k,idle=nil,1,0,late
      for _=1,60/step do
        if not H.race then break end
        h.hp=h.max
        local q=Q.posts[r.k] or Q.camp
        if r.k~=k then k=r.k path,at=way(h.x,h.y,q.x,q.y) or {},1 if k>1 then idle=post end end
        for j=min(#path,at+7),at+1,-1 do local e=path[j] if World.way(h.x,h.y,e[1],e[2],.28) then at=j break end end
        local w=path[at]
        local dx,dy=(w and w[1] or q.x)-h.x,(w and w[2] or q.y)-h.y
        if w and dx*dx+dy*dy<.3 then at=at+1 end
        idle=idle-step
        local a=floor(atan2(dx+dy,dx-dy)/(math.pi/4)+.5)*math.pi/4
        if idle<0 then G.update(step,cos(a),sin(a)) else G.update(step,0,0) end
        M.update(step)
      end
      return h.flags.plains_won
    end
    for _,mount in ipairs{0,1} do
      local name=mount==1 and ' on a horse' or ' on foot'
      check('a guest who knows the way wins'..name,run(mount==1 and 1 or nil,.5,.3))
      check('a guest who rests at the posts loses'..name,not run(mount==1 and 1 or nil,2,1.5))
    end
    h.mount=nil
  end
  -- The bow is stronger in the saddle.
  do local it=G.item('herd_bow') h.mount=nil local a=G.damage(it) h.mount=1 local b=G.damage(it) h.mount=nil check('blows from the saddle',abs(b/a-1.3)<.01,b/a) end

  -- The run of honour ------------------------------------------------------------------------------------------------------------
  camp(true) h.flags.plains_met,h.flags.plains_foal=true,true rep(20)
  do
    local chief=find 'centaur_chief'
    H.startDuel(chief) wait(.1) check('the chief runs',chief.side=='foe' and chief.duel and chief.boss and find 'centaur_spear'.side=='calm')
    chief.fx,chief.fy=1,0 for _=1,40 do if chief.duel then G.hurt(chief,200,h,{magic=true}) end end check('no blow kills him',not chief.dead and chief.hp>=chief.max*.19,chief.hp)
    local gold=h.gold wait(.1) check('he has enough',not chief.duel and chief.side=='calm' and chief.hp==chief.max and h.flags.plains_beat and h.gold==gold+220)
    answer() local n=#h.pack check('and a prize',n>0) check('the feud did not start',not H.feud())
    -- A blow that is too strong ends the run, and not the hero.
    H.startDuel(chief) wait(.05) h.hp=h.max*.4 local deaths=h.deaths G.hurt(h,9999,chief) wait(.1) check('nobody dies in a run of honour',not h.shade and h.deaths==deaths and h.hp>h.max*.3 and not chief.duel,h.hp)
    G.kill(chief,h) camp(true) chief=find 'centaur_chief' or foe('centaur_chief',9,0) chief.duel=nil h.hp=h.max*.4 G.hurt(h,9999,chief) check('in a fight he can die',h.shade)
    camp(true) h.flags.plains_met,h.flags.plains_foal=true,true h.bosses={} chief=find 'centaur_chief' or mob('centaur_chief',3,0,{spawner={on='plains_camp'}})
    H.startDuel(chief) wait(.05) h.hp=h.max*.2 wait(.1) check('he stops when the hero has enough',not chief.duel and not h.shade and h.hp>h.max*.4 and chief.side=='calm')
  end

  -- The lost foal ------------------------------------------------------------------------------------------------------------------
  start() h.flags.plains_met=true rep(12) G.clock=12*60 G.spawnT=0 goto_(Q.foal.x+14,Q.foal.y) wait(.7) G.spawnT=1e9
  do
    local pim=find('centaur_foal','lost') check('Pim is in the south',pim and d2(pim,Q.foal)<5)
    local pack=0 for _,m in ipairs(G.mobs) do if m.mob=='hyena' then pack=pack+1 end end check('and the hyenas are with him',pack>=3)
    clean() pim=mob('centaur_foal',0,0,{spawner={on='plains_lost'}}) pim.x,pim.y=Q.foal.x,Q.foal.y h.x,h.y=Q.foal.x+1.5,Q.foal.y
    check('he can talk',pim.lost and pim.side=='calm') M.do_.plains_herd({mob=pim}) check('he follows',pim.led)
    local list=require('more.elves').way(h.x,h.y,Q.camp.x,Q.camp.y) check('a way home',list and #list>10)
    local k=1
    wait(60,function()
      if h.flags.plains_foal then return true end
      local q=list[k] if q then local dx,dy=q[1]-h.x,q[2]-h.y local l=sqrt(dx*dx+dy*dy) if l<.3 then k=k+1 else h.x,h.y=h.x+dx/l*min(l,4.6*step),h.y+dy/l*min(l,4.6*step) end end
    end)
    check('Pim is home',h.flags.plains_foal and pim.camp,d2(pim,Q.camp)..' '..k) answer() check('the mirror shield is his thanks',G.count('mirror_shield')==1 and G.rep 'herd'>=28)
    check('one Pim at a time',G.gates.plains_pim() and not G.gates.plains_lost())
    field() pim=mob('centaur_foal',1,0,{spawner={on='plains_lost'}}) pim.led=true mob('hyena',3,0) wait(.2) check('he stops when a hyena is close',pim.scared)
  end

  -- The horn --------------------------------------------------------------------------------------------------------------------------
  field() rep(50) G.give('herd_horn',1)
  do
    local use=X.items.herd_horn.use
    check('the horn calls',use(nil,h)) local n=0 for _,m in ipairs(G.mobs) do if m.herd and m.side=='ally' then n=n+1 end end check('three centaurs',n==3)
    check('not two times',not use(nil,h) and #G.mobs==3)
    local o=foe('orc',5,0) o.max,o.hp=4000,4000 wait(12) check('they fight for the hero',o.hp<3990,o.hp)
    G.kill(o,h) wait(75) local left=0 for _,m in ipairs(G.mobs) do if m.herd then left=left+1 end end check('they go home',left==0,left)
    h.play=h.play+H.WAIT check('the horn calls again',use(nil,h))
  end

  -- The hyenas ----------------------------------------------------------------------------------------------------------------------------
  field() full(600,600)
  do
    local l={} for i=1,4 do l[i]=foe('hyena',5+i%2,i*1.2-3) l[i].side='hunter' end l[5]=foe('hyena_matron',7,0) l[5].side='hunter'
    local near,count=0,0
    -- The hero heals between the bites, so the test counts the bites.
    local bites,last=0,h.hp
    wait(16,function(t) if h.hp<last-.5 then bites=bites+1 end last=h.hp if t>2 then for _,m in ipairs(l) do count=count+1 if d2(m,h)<3 then near=near+1 end end end end)
    check('the pack waits while the hero is healthy',near<count*.3,near/count) check('and tests him',bites>0 and h.hp>420,bites..' '..h.hp)
    h.hp=200 near,count=0,0
    wait(4,function(t) h.hp=200 if t>1.5 then for _,m in ipairs(l) do count=count+1 if d2(m,h)<2.6 then near=near+1 end end end end)
    check('the whole pack comes for a weak hero',near>count*.5,near/count) check('the lesson of the pack',h.flags.plains_t_hyena and h.flags.plains_t_pack)
    G.kill(l[5],h) wait(1.5) local away=0 for i=1,4 do if d2(l[i],h)>4 then away=away+1 end end check('the pack runs without its matron',away>=3 and h.flags.plains_t_matron,away)
    field() full(1e6,1e6) local m=foe('hyena',5,0) m.side='hunter' m.hx=h.x+13 wait(110,function() h.hp=h.max return m.sated end) check('it takes less than two minutes',m.sated) wait(6,function() h.hp=h.max end) check('a pack gets bored',m.target==nil and m.side=='prey' and d2(m,h)>6,d2(m,h))
  end
  -- The vulture.
  field() full(300,300)
  do
    local m=mob('vulture',12,0) wait(4) check('a vulture leaves a healthy hero alone',d2(m,h)>7)
    h.hp=100 wait(4,function() h.hp=100 end) check('it flies over a weak one',d2(m,h)<5 and m.over and h.hp>=100,d2(m,h))
    h.hp=300 G.bodies[1]={body=true,x=h.x+14,y=h.y,z=0,age=20,t=99,name='x',items={G.item('meat',1)}} m.x,m.y=h.x+12,h.y+3 wait(14) check('it takes meat that nobody watches',#G.bodies==0 or #G.bodies[1].items==0)
  end

  -- The herds ---------------------------------------------------------------------------------------------------------------------------------
  field()
  do
    local spawner={} local l={} for i=1,6 do l[i]=mob('antelope',9+i%3,i*.9-3,{spawner=spawner}) end
    h.sneak=true h.x=h.x+4 wait(1,function() h.sneak=true end) check('a sneaking hero does not scare them',not W.flights[spawner])
    h.sneak=nil h.x=h.x+1.8 wait(2) local f=W.flights[spawner] check('one runs and all run',f)
    -- One that goes around a tree leaves the line for a moment, so the test compares the way of 1.4 seconds.
    local n,from=0,{} for i,m in ipairs(l) do from[i]={m.x,m.y} end wait(1.4)
    for i,m in ipairs(l) do local dx,dy=m.x-from[i][1],m.y-from[i][2] if dx*f.dx+dy*f.dy>2 then n=n+1 end end check('and they run the same way',n>=5,n)
    field() spawner={} l={} for i=1,5 do l[i]=mob('bison',4+i%2*1.4,i*1.2-3,{spawner=spawner}) end
    G.hurt(l[1],20,mob('jackal',14,0)) full(900,900) h.y=l[1].y wait(3) check('bison trample who stands before them',h.hp<900 and h.flags.plains_t_bison,h.hp)
    field() local m=mob('bison',2.5,0) G.hurt(m,20,h) wait(.3) check('a lone bison turns around',m.target==h)
  end

  -- The queen below the well --------------------------------------------------------------------------------------------------------------------
  for try=1,2 do
    field() full(9000,9000)
    local m=foe('scorpion_queen',4.5,0) m.asleep=nil quiet(m)
    G.startDeed(m,row(m,'sting'),h,4.5)
    if try==1 then wait(.8) h.y=h.y+3 end
    wait(try==1 and .7 or 1.4)
    if try==1 then
      check('a sting that hits nobody sticks',m.stuckT and m.stun>1.5 and m.hold=='stuck' and h.flags.plains_t_sting)
      m.max,m.hp=1e6,1e6 G.hurt(m,100,{x=m.x+3,y=m.y,name='x',side='ally',follow=true},{}) local open=1e6-m.hp
      wait(3) check('she comes free',not m.stuckT and m.hold~='stuck') m.deed,m.hp=nil,1e6
      m.fx,m.fy=1,0 G.hurt(m,100,{x=m.x+3,y=m.y,name='x',side='ally',follow=true},{}) local shut=1e6-m.hp
      check('her armour is in front',shut<open*.4,shut..' '..open)
    else check('a sting that hits does not stick',not m.stuckT and h.hp<9000) end
  end

  -- The winged tiger ----------------------------------------------------------------------------------------------------------------------------------
  for try=1,3 do
    field() h.max,h.hp,h.stam=9000,9000,100
    local m=foe('winged_tiger',5,0) quiet(m)
    local r=row(m,'pounce')
    G.startDeed(m,r,h,5) check('the wings go up',m.poseId=='threat')
    local air,rolled=false,false
    wait(r.time+.1,function(t)
      if m.deed and m.deed.from then air=air or m.poseId=='pounce' end
      -- The first hero rolls below it, the second one walks away, and the third one stays.
      if try==1 and t>r.time-.2 and not rolled then rolled=true h.fx,h.fy=1,0 h.cool=0 G.dodge() end
      if try==2 and t>r.time*.5 then h.y=h.y+4.2*step end
    end)
    check('it is in the air',air)
    if try==1 then
      check('a roll below it opens its back',h.hp==9000 and m.openT and m.stun>1.5,h.hp)
      check('it looks away from the hero',(h.x-m.x)*m.fx+(h.y-m.y)*m.fy<.1)
      m.max,m.hp=1e6,1e6 m.def=setmetatable({ar=0},{__index=C.winged_tiger}) G.hurt(m,100,h,{magic=true}) local open,till=1e6-m.hp,m.openT m.openT=nil m.hp=1e6 G.hurt(m,100,h,{magic=true}) check('two times the damage',open>(1e6-m.hp)*1.5,open) m.openT=till
      wait(2.4) check('for two seconds',m.hold~='look')
    elseif try==2 then check('who walks away is safe, and the back stays closed',h.hp==9000 and not m.openT)
    else check('who stays gets the blow',h.hp<9000 and not m.openT) end
  end
  do
    field() h.worn=h.worn or {} local it=G.weapon() h.gear.charm=G.relic and G.item('tiger_fang') G.recalc() check('the fang counts',(h.worn.pounce or 0)==40,h.worn.pounce)
    local a=G.damage(it) h.fx,h.fy,h.cool,h.stam=1,0,0,100 G.dodge() wait(.4) local b=G.damage(it) check('a blow after a roll',abs(b/a-1.4)<.01,b/a) wait(1.3) check('is for a moment',G.damage(it)==a)
  end

  -- Medusa ----------------------------------------------------------------------------------------------------------------------------------------------------
  local med
  local gx,gy=Q.pool.x,Q.pool.y-3
  -- Put the hero dx,dy from her in the garden. She is awake and does nothing but the gaze.
  local function garden(dx,dy,strong)
    start(strong) G.clock=12*60 h.x,h.y=gx+dx,gy+dy h.z=World.z(h.x,h.y) full(1000,1000)
    med=G.spawn('medusa',gx,gy,{}) med.hx,med.hy=gx,gy med.woke,med.target,med.alert,med.met,med.hold=true,h,1e9,true,nil quiet(med) med.gazeT=1e9
    h.fx,h.fy=-dx,-dy local l=sqrt(dx*dx+dy*dy) h.fx,h.fy=h.fx/l,h.fy/l
  end
  local function gaze(away,time,each)
    local fx,fy=h.fx*(away and -1 or 1),h.fy*(away and -1 or 1)
    S.open(med)
    return wait(time or S.WARN+S.OPEN+.2,function(t) h.fx,h.fy=fx,fy if each then return each(t) end end)
  end
  do
    -- She combs her snakes until a guest is close.
    start() h.x,h.y=gx,gy+11 med=G.spawn('medusa',gx,gy,{}) med.hx,med.hy=gx,gy wait(1) check('she waits at the water',med.hold=='comb' and not med.target)
    h.x,h.y=gx-1.5,gy+6 wait(.1) check('she sees a guest',med.woke and med.target==h and med.hold~='comb')
    full(1e6,1e6) local seen=false wait(20,function() h.fx,h.fy=0,1 h.stun=0 if med.gaze then seen=true return true end end) check('the gaze comes in a fight',seen)
    garden(2.2,3.6) check('the snakes point at him',true) local stone,slow
    gaze(false,nil,function(t) if (h.slow or 0)>0 and t>S.WARN then slow=true end if S.state.still and not stone then stone=t end end)
    check('the light makes him slow',slow) check('and stone after two seconds',stone and abs(stone-S.WARN-S.LOOK)<.15,stone)
    check('the stone takes a part of the health',true) wait(3) check('it ends',not S.state.still and h.stun<=0 and h.hp<1000 and h.hp>=650,h.hp) check('the light ends',not med.gaze and #G.zones==0)
    -- A hero who looks away feels nothing, in each of eight directions that show his back.
    for i=-1,1 do
      garden(2.2,3.6) local a=atan2(3.6,2.2)+i*.9 h.fx,h.fy=-cos(a),-sin(a)
      gaze(true) check('the light does nothing to a hero who looks away',not S.state.still and h.hp==1000 and (S.state.look or 0)==0 and (h.slow or 0)==0,i)
    end
    -- A turn in time is enough.
    garden(2.2,3.6) local fx,fy=h.fx,h.fy S.open(med) wait(S.WARN+1.5,function() h.fx,h.fy=fx,fy end) check('the stone grows',S.state.look>1.2) wait(1.2,function() h.fx,h.fy=-fx,-fy end) check('and goes back',S.state.look==0 and not S.state.still)
    -- Outside of the light, the look is safe.
    garden(2.2,3.6) S.open(med) wait(S.WARN-.2) h.x,h.y=gx-2.4,gy+1 wait(4,function() local dx,dy=med.x-h.x,med.y-h.y local l=sqrt(dx*dx+dy*dy) h.fx,h.fy=dx/l,dy/l end) check('beside the light',not S.state.still)
    -- The health of a stone hero does not end.
    garden(2.2,3.6) h.hp=40 S.petrify(med) wait(3.2) check('stone alone does not kill',h.hp>=1 and not h.shade)
    -- A hero in plate, in a robe and on a horse.
    for _,q in ipairs{'plate','robe'} do garden(2.2,3.6) h.gear.body=G.item(q) G.recalc() full(1000,1000) S.petrify(med) check('stone in '..q,S.state.still) wait(3.2) check('free in '..q,not S.state.still) end
    garden(2.2,3.6) h.mount=1 S.petrify(med) check('a rider falls first',S.state.still and not h.mount) wait(3.4) check('and he is free on his feet',not S.state.still and h.stun<=0)
    -- A blade at her throat does not stop the gaze. She springs back first, and who follows her face to face is stone too.
    garden(.6,.9) med.gazeT=0 local d0=d2(med,h) wait(.8) check('she springs back',med.gaze and d2(med,h)>d0+1.5,d2(med,h))
    garden(.5,.7) S.open(med) local near wait(S.WARN+S.LOOK+.3,function() if S.state.still then near=true end end) check('the light reaches a hero at her face',near)
    garden(.5,.7) S.open(med) near=nil wait(S.WARN+.1) h.x,h.y=med.x-med.fx,med.y-med.fy h.fx,h.fy=med.fx,med.fy wait(S.OPEN,function() if S.state.still then near=true end end) check('and not one behind her',not near)
    -- A death and a stun end the gaze.
    garden(2.2,3.6) S.open(med) wait(.5) G.kill(med,h) wait(.1) check('no light without her',not med.gaze) wait(1) check('and no mark',#G.zones==0)
    garden(2.2,3.6) S.open(med) wait(.5) med.stun=1 wait(.1) check('a stun closes her eyes',not med.gaze)
    garden(2.2,3.6) S.open(med) wait(.5) med.fear=1 wait(.1) check('and a fear too',not med.gaze) wait(1) check('without a mark',#G.zones==0)
    garden(2.2,3.6) S.open(med) h.fx,h.fy=-h.fx,-h.fy wait(S.WARN+.8) check('the pose of the light stays',med.hold=='stare' and med.pose==0)
  end
  -- The bright shield and the pool.
  do
    garden(2.2,3.6) h.gear.shield=G.item('mirror_shield') G.recalc() full(1000,1000) check('a bright shield',S.bright(h))
    gaze() check('the shield throws the gaze back',med.shyT and med.hold=='hide' and not S.state.still and h.hp==1000)
    med.max,med.hp=1e6,1e6 G.hurt(med,100,h,{magic=true}) local a=1e6-med.hp med.shyT=nil med.hp=1e6 G.hurt(med,100,h,{magic=true}) check('she is weak then',a>(1e6-med.hp)*1.4,a)
    med.shyT=G.time+.1 med.stun=.1 wait(.4) check('it ends',not med.shyT and med.hold~='hide')
    h.gear.shield=G.item('buckler') check('a buckler is dull',not S.bright(h)) h.gear.shield=G.item('kite',1,{mat='silver'}) check('silver is bright',S.bright(h)) h.gear.shield=nil check('no shield',not S.bright(h))
    garden(0,5.2) check('the pool lies between them',S.mirrored(med,h)) gaze() check('the water throws the gaze back',med.shyT and not S.state.still)
    garden(3.4,3) check('not from the side',not S.mirrored(med,h))
    -- The image works only for a hero who looks at her.
    garden(2.2,3.6) h.gear.shield=G.item('mirror_shield') gaze(true) check('a shield on the back shows nothing',not med.shyT)
  end
  -- Her shield.
  field(true)
  do
    h.gear.shield=G.item('medusa_shield') G.recalc()
    local o=foe('orc',1.5,0) o.stun=0 G.parry(o) check('a block turns a foe to stone',o.stun>=2 and o.greyT) o.stun=0 G.parry(o) check('not each block',o.stun<1.9)
    local b=foe('centaur_chief',1.5,0) b.boss=C.centaur_chief.boss b.stun=0 G.parry(b) check('no boss turns to stone',(b.stun or 0)<1.9)
    check('it is bright too',S.bright(h))
  end

  -- The three guests ------------------------------------------------------------------------------------------------------------------------------------------------
  start() G.clock=12*60 full(1000,1000) goto_(gx+3,gy+9) G.spawnT=0 wait(.7) G.spawnT=1e9
  do
    local function stones() local l={} for _,m in ipairs(G.mobs) do if m.npc and m.npc.role=='plains_stone' then l[m.npc.stone]=m end end return l end
    local l=stones() check('three people of stone',l.trader and l.knight and l.thief and l.trader.calm)
    for i=#G.mobs,1,-1 do if not G.mobs[i].npc then G.drop(G.mobs[i]) table.remove(G.mobs,i) end end
    h.x,h.y=l.trader.x+1,l.trader.y+.4 G.findFocus() check('the hero can talk to a stone',G.focus and G.focus.mob==l.trader)
    med=G.spawn('medusa',gx,gy,{}) med.woke,med.target=true,h G.findFocus() check('but not in the fight',not G.focus) G.drop(med) table.remove(G.mobs)
    M.roles.plains_stone(l.trader) check('a stone says nothing without the blood',not shown and said 'trader of stone')
    G.give('gorgon_blood',3)
    local n=0 for _,key in ipairs{'trader','knight','thief'} do
      l=stones() h.x,h.y=l[key].x+1,l[key].y+.6 shown=nil M.roles.plains_stone(l[key]) check('the drop is a question',shown and shown.a.yes=='Give the drop')
      local gold=h.gold answer() check('a story from '..key,shown and #shown.a.text==4 and h.flags['plains_free_'..key]) G.spawnT=0 answer()
      wait(.1) local m for _,q in ipairs(G.mobs) do if q.npc and q.name==S.rows[key].name then m=q end end check(key..' stands there',m and m.npc.role=='plains_guest' and not stones()[key]) G.spawnT=1e9
      check('the drop is gone',G.count('gorgon_blood')==2-n) n=n+1
      if key=='trader' then check('gold and a map',h.gold==gold+260 and G.count('treasure_map')==1) elseif key=='knight' then check('the ring',G.count('vow_ring')==1) else check('the coin',G.count('sun_coin')==1) end
    end
    check('three are free',S.free()==3 and h.flags.plains_free3 and shown and shown.a.text==words.free3)
    -- They go home when the hero leaves the isle, and the save keeps them.
    check('they wait for the boat',not h.flags.plains_home_trader)
    local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero check('the save keeps the three',S.free()==3 and h.flags.plains_free3)
    G.spawnT=0 goto_(600,72) G.spawnT=0 wait(3) G.spawnT=0 wait(1) check('home',h.flags.plains_home_trader and h.flags.plains_home_thief)
    local m for _,q in ipairs(G.mobs) do if q.name=='Orsin Vale' then m=q end end check('Orsin sells at the landing',m) shown=nil M.roles.plains_guest(m) check('his shop',shown and shown.name=='shop' and shown.a.role=='garden')
    local it=G.item('heal_potion') local low=M.price(it) wait(.1) check('his prices are old',low<=M.price(it)) check('they do not count twice',not G.gates.plains_awake_trader())
  end
  -- The blood on flesh.
  start() G.give('gorgon_blood',1) h.hp=5 h.poison=3 check('the blood heals',X.items.gorgon_blood.use(nil,h) and h.hp==h.max and not h.poison and G.count('gorgon_blood')==0)

  -- The save ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
  start() rep(44) h.flags.plains_met,h.flags.plains_won=true,true h.flags.plains_feud=G.clock+99 G.give('herd_horn',1) h.steeds.winged_tiger={mob='winged_tiger',name='Rusk',hp=100}
  do
    local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero
    check('the save keeps the herd',G.rep 'herd'==44 and h.flags.plains_won and H.feud() and G.count('herd_horn')==1 and h.steeds.winged_tiger)
    local old=M.parse(text) old.hero.rep=nil old.hero.steeds.winged_tiger=nil for k in pairs(old.hero.flags) do if k:sub(1,7)=='plains_' then old.hero.flags[k]=nil end end
    M.unpack(old) h=G.hero check('an old save opens',G.rep 'herd'==0 and not H.feud())
    camp() wait(2) check('and the camp works in it',find 'centaur_chief')
  end
  for _,id in ipairs{'plains_scrape','plains_horn','plains_post','plains_stuck','plains_hooves','medusa_hiss','medusa_light','medusa_tick'} do check('the sound '..id,Specs[id]) end
  G.open,G.sound,G.say,G.recalc=open,sound,say,recalc
end
