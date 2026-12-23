-- The rules test of the old tales of the dry land.
return function(kit)
  local G,M,X,D,World,check,new,clean=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.new,kit.clean
  local C,S,B,Y,J,N=require 'more.greek.core',require 'more.greek.sown',require 'more.greek.minotaur',require 'more.greek.cyclops',require 'more.greek.giant',require 'more.greek.words'
  local floor,min,max,abs,sqrt,pi,cos,sin=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi,math.cos,math.sin
  local places=World.places
  local P=places.greek
  local W,LAND=D.W,D.LAND
  local court,hollow=places.dungeons[P.court],places.dungeons[P.hollow]
  local h
  local STEP=1/30
  local function step(ix,iy) h.hp,h.stam,h.poison=h.max,h.maxStam,nil G.spawnT=1e9 G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  local function run(t,each) for i=1,floor(t*30+.5) do step() if each and each(i*STEP) then return i*STEP end end end
  local function put(e,x,y) e.x,e.y=x,y e.z=World.z(x,y) end
  local function go(x,y,hour)
    G.clock=floor(G.clock/G.DAY)*G.DAY+(hour or 12)*60
    G.travel(x,y,true) clean() put(h,x,y) h.cool,h.roll,h.root,h.gather,h.sneak=0,0,0,nil,nil
  end
  local function fresh() h=new() kit.strong() clean() h.base.might=60 G.recalc() h.max,h.hp=1e5,1e5 end
  local function far(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
  local window,arg
  local open=G.open
  G.open=function(name,a) window,arg=name,a end
  local function hit(m,n,o) local a=m.hp G.hurt(m,n,h,o or {}) return a-m.hp end
  local function toward(m,e,d) local l=far(m,e) put(h,m.x+(e.x-m.x)/l*d,m.y+(e.y-m.y)/l*d) end

  -- Rows -----------------------------------------------------------------------------------
  fresh()
  local cast=require 'cast'
  local page for _,p in ipairs(X.names) do if p.id=='greek' then page=p end end
  check('the page of names',page and #page.rows==4)
  for _,r in ipairs(page.rows) do
    check('the name '..r.id,X.creatures[r.id] and cast[r.look] and #r.text<150 and #r.sign>8 and #r.against>8 and type(r.have)=='function')
    check('nobody knows '..r.id..' at first',not r.have())
  end
  for _,id in ipairs{'strong_wine','goat_cheese','sown_tooth','tooth_bag','bull_horn','sown_spear','maze_axe','headless_axe','tooth_shield','ram_fleece','thread_ring','harpy_comb'} do
    local it=X.items[id] check('the item '..id,it and it.text and #it.text<100 and it.value>0) end
  check('the health of the bull',X.creatures.minotaur.hp==1000 and X.creatures.minotaur.boss)
  check('the inns sell wine',(function() for _,id in ipairs(X.shops.inn.sell) do if id=='strong_wine' then return true end end end)())
  check('the light of the looks',cast.minotaur and cast.sown_man and cast.sown_captain and cast.cyclops and cast.headless_giant)
  for _,q in ipairs(P.finds) do check('the action at '..q.key,q.run and q.offer and q.offer.run) end
  for key in pairs(N.slabs) do local n=0 for _,q in ipairs(P.finds) do if q.text==key then n=n+1 end end check('one stone with the text '..key,n==1) end
  local rows={} for _,r in ipairs(P.teeth) do rows[r.n]=true check('men in a row',r.n>=3 and r.n<=7) end
  check('rows of 3, 5 and 7',rows[3] and rows[5] and rows[7])
  -- Each man of a row has free ground.
  for i,r in ipairs(S.rows) do
    local ok=0 for k=1,r.n do local x,y=S.slot(r.x,r.y,r.fx,r.fy,k,r.n) if World.clear(x,y,.26) then ok=ok+1 end end
    check('ground for the row '..i,ok>=r.n-1,ok..' of '..r.n..' at '..r.x..','..r.y)
  end

  -- The maze --------------------------------------------------------------------------------
  local q=P.maze
  local function flood(x,y,r)
    local seen,list={},{{floor(x),floor(y)}} seen[floor(y)*W+floor(x)]=true
    local at=1
    while list[at] do
      local a=list[at] at=at+1
      for k=1,4 do local u,v=a[1]+(k==1 and 1 or k==2 and -1 or 0),a[2]+(k==3 and 1 or k==4 and -1 or 0)
        if not seen[v*W+u] and World.clear(u+.5,v+.5,r) then seen[v*W+u]=true list[#list+1]={u,v} end end
    end
    return seen,#list
  end
  local seen,count=flood(q.up[1]+1,q.up[2]+1,.28)
  check('the maze is large',count>900,count)
  check('rooms in the maze',#P.rooms>=7)
  local function reaches(x,y) for b=-2,2 do for a=-2,2 do if seen[(floor(y)+b)*W+floor(x)+a] then return true end end end end
  for i,r in ipairs(P.rooms) do check('a way to the room '..i,reaches(r[1],r[2])) end
  check('a way to the hall',reaches(q.hall[1],q.hall[2]) and reaches(q.boss[1],q.boss[2]))
  local chests=0
  for _,c in ipairs(places.chests) do if B.inside(c.x,c.y) then chests=chests+1 check('a way to a chest of the maze',reaches(c.x,c.y)) end end
  check('chests in the maze',chests>=3,chests)
  check('pillars in the maze',#P.pillars>=4,#P.pillars)
  check('the maze has no map',World.nomap(q.up[1],q.up[2]) and not World.nomap(court.levels[1].ux,court.levels[1].uy) and not World.nomap(h.x,h.y))
  -- The large body of the bull reaches each room, and it stays out of the first one.
  B.flow(q.hall[1],q.hall[2])
  for i,r in ipairs(P.rooms) do check('the bull finds a way to the room '..i,(function() for b=-2,2 do for a=-2,2 do if B.steps(r[1]+a,r[2]+b) then return true end end end end)()) end
  check('no way for the bull into the first room',not B.steps((q.start[1]+q.start[3])/2,(q.start[2]+q.start[4])/2))

  -- The run ----------------------------------------------------------------------------------
  local function bull(x,y) clean() local m=G.spawn('minotaur',x,y) put(m,x,y) m.met=true return m end
  local charge=X.creatures.minotaur.deeds[1]
  check('the run is the first deed',charge.id=='charge')
  local tiles={}
  for y=0,63 do for x=0,63 do local u,v=q.x0+x+.5,q.y0+y+.5 if B.steps(u,v) then tiles[#tiles+1]={u,v} end end end
  go(q.hall[1],q.hall[2])
  for n=1,60 do
    local t=tiles[(n*7919)%#tiles+1]
    local a=n*2.4
    local m=bull(t[1],t[2])
    put(h,t[1]+cos(a)*2,t[2]+sin(a)*2) if not World.clear(h.x,h.y,.28) then put(h,t[1],t[2]) end
    G.startDeed(m,charge,{x=t[1]+cos(a)*7,y=t[2]+sin(a)*7,edge=.3},7)
    local bad
    run(4.4,function() if not B.inside(m.x,m.y) or B.safe(m.x,m.y) or not World.clear(m.x,m.y,.3) then bad=('%.1f %.1f'):format(m.x-q.x0,m.y-q.y0) return true end return not m.deed and (m.stun or 0)<=0 end)
    check('the run stays in the halls',not bad,bad)
  end
  -- At a pillar the horns stick for 3 seconds. At a wall it is shorter.
  local p,best=nil,1e9 for _,e in ipairs(P.pillars) do local d=(e[1]-q.hall[1])^2+(e[2]-q.hall[2])^2 if d<best then p,best=e,d end end
  local l=sqrt(best) local dx,dy=(p[1]-q.hall[1])/l,(p[2]-q.hall[2])/l
  local function crash()
    fresh() go(q.hall[1],q.hall[2])
    local m=bull(p[1]-dx*6,p[2]-dy*6) put(h,m.x-dy*3,m.y+dx*3)
    G.startDeed(m,charge,{x=p[1]-dx*2,y=p[2]-dy*2,edge=.3},4)
    local t=run(4,function() return m.hold=='stuck' end)
    return m,t
  end
  local m,t=crash()
  check('his horns stick in a pillar',t and m.stuckT and m.stun>2.8 and m.stun<=3,m.stun)
  check('the first time has a line',C.flag 'stuck'==1 and C.flag 'know_bull')
  check('the marks stay on the pillar',p.hit and abs(G.time-p.hit)<.1)
  local free=run(5,function() return m.hold~='stuck' end) check('he is free after 3 seconds',free and free>2.7 and free<3.4,free)
  m=crash() m.crit=nil
  put(h,m.x-m.fx*1.6,m.y-m.fy*1.6) local back=hit(m,50,{pure=true}) put(h,m.x+m.fy*1.6,m.y-m.fx*1.6) local side=hit(m,50,{pure=true})
  check('a blow from behind is harder',back>side*1.2 and side>50,back..' '..side)
  -- He does not see a hero in the light of the candles.
  fresh() go(q.up[1]+1.5,q.up[2]+1.5) m=bull(tiles[1][1],tiles[1][2])
  local near=1e9 for _,o in ipairs(tiles) do local d=(o[1]-h.x)^2+(o[2]-h.y)^2 if d<near then near=d put(m,o[1],o[2]) end end
  m.target=h local in_ run(20,function() if B.safe(m.x,m.y) then in_=true end end)
  check('he stays out of the light',not in_ and m.target~=h)
  -- A shot from the light sends him away, and his wounds close in the dark. A beast in the light is safe too.
  h.cool=0 m.hp=600 hit(m,20,{arrow=true}) check('a shot from the light',m.hideT and m.hp<600) local low=m.hp run(12)
  check('he heals in the dark',m.hp>low+100 and not World.sight(m.x,m.y,h.x,h.y),m.hp) run(4) check('he comes back',not m.hideT)
  local pet=G.spawn('wolf',h.x,h.y,{side='ally',fighter=true}) pet.stun=99 m.target=pet run(.1) check('a beast in the light',m.target~=pet) clean() m=bull(m.x,m.y) m.coldT=G.time+5
  -- He walks, and he goes to a sound.
  local x0,y0,way=m.x,m.y,0 run(20,function() way=way+sqrt((m.x-x0)^2+(m.y-y0)^2) x0,y0=m.x,m.y end)
  check('he walks through the halls',way>8,way)
  m.pose=0 G.noise(q.hall[1],q.hall[2],60,'stone') m.heard=-9 run(3) check('he goes to a sound',m.goX and far(m,{x=m.goX,y=m.goY})>=0 and abs(m.goX-q.hall[1])+abs(m.goY-q.hall[2])<.1)
  -- He hunts through the halls.
  fresh() go(q.hall[1],q.hall[2]) m=bull(P.rooms[1][1]+.5,P.rooms[1][2]+.5) h.max,h.hp=1e6,1e6
  G.noise(h.x,h.y,90,'stone') local d0=far(m,h) local got=run(60,function() if not m.goX or m.goX~=h.x then m.goX,m.goY,m.goT=h.x,h.y,G.time+20 end return far(m,h)<8 end) check('he finds the way to the hero',got,d0)
  -- The reward.
  fresh() go(q.hall[1],q.hall[2]) m=bull(q.hall[1]+3,q.hall[2]) G.hurt(m,1e6,h,{pure=true}) run(.2)
  local axe,horn for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='maze_axe' then axe=true elseif it.id=='bull_horn' then horn=true end end end
  check('the axe and the horn',axe and horn and C.flag 'bull'==1)
  G.give('bull_horn') go(371,228) local foe=G.spawn('bandit',h.x+3,h.y) foe.target=h
  check('the horn scares',B.blow(nil,h) and (foe.fear or 0)>4) check('the horn needs time',not B.blow(nil,h))

  -- The thread --------------------------------------------------------------------------------
  fresh() go(q.up[1]+1.5,q.up[2]+1.5)
  check('no thread without the woman',not B.thread())
  local adna={name='Old Adna'}
  window=nil check('she talks',C.folk['Old Adna'](adna,h) and window=='say' and arg.ask) arg.ask()
  check('she gives the thread',B.thread() and C.flag 'yarn')
  local function connected(l) for k=2,#l do local a,b=l[k-1],l[k] if abs(a%W-b%W)+abs(floor(a/W)-floor(b/W))~=1 then return false end if not World.free(b%W+.5,floor(b/W)+.5) then return false end end return true end
  B.flow(q.hall[1],q.hall[2])
  local start,sb=nil,1e9 for _,o in ipairs(tiles) do local d=(o[1]-h.x)^2+(o[2]-h.y)^2 if d<sb then start,sb=o,d end end
  run(.2) put(h,start[1],start[2]) run(.1)
  local body={r=.55}
  local function walk(x,y,n) for _=1,n or 4000 do B.flow(x,y) body.x,body.y=h.x,h.y local a,b=B.lead(body) if not a or (h.x-x)^2+(h.y-y)^2<1 then return true end local v=sqrt(a*a+b*b) put(h,h.x+a/v*.12,h.y+b/v*.12) clean() step() end end
  check('a walk to the hall',walk(q.hall[1],q.hall[2]))
  local line=B.thread()
  check('the thread lies behind the hero',#line>40 and connected(line),#line)
  check('it begins in the first room',B.safe(line[1]%W+.5,floor(line[1]/W)+.5))
  check('it ends at the hero',line[#line]==World.at(h.x,h.y))
  local n=#line
  M.unpack(assert(M.parse(M.pack()))) h=G.hero clean() h.max,h.hp=1e5,1e5
  line=B.thread() check('the thread is in the save',line and #line==n and connected(line) and line[n]==World.at(h.x,h.y),line and #line)
  run(.5) check('the thread stays after the save',#B.thread()==n)
  -- Follow it back. The thread that he follows goes back on the ball, so it always ends at the hero.
  for k=n,1,-1 do local i=line[k] if i then put(h,i%W+.5,floor(i/W)+.5) step() end end
  check('the way back leads to the stair',B.safe(h.x,h.y) and #B.thread()<=2,#B.thread())
  -- A loop costs no thread.
  put(h,start[1],start[2]) run(.1)   walk(q.hall[1],q.hall[2],300) n=#B.thread() check('the ball works again',n>5 and connected(B.thread()))
  -- A damaged save.
  for _,bad in ipairs{'x',{1,2,3},{B.thread()[1],B.thread()[1]+9}} do
    h.flags.greek_thread=bad M.unpack(assert(M.parse(M.pack()))) h=G.hero clean() run(.2)
    check('a damaged thread',type(B.thread())=='table' and connected(B.thread())) end
  local long=B.LONG B.LONG=20 B.give() put(h,q.up[1]+1.5,q.up[2]+1.5) run(.1) put(h,start[1],start[2]) run(.1) walk(q.hall[1],q.hall[2],900)
  check('the ball has an end',#B.thread()<=20 and connected(B.thread())) B.LONG=long

  -- The sown men ----------------------------------------------------------------------------------
  local function row(n) for _,r in ipairs(S.rows) do if r.n==n and r.y>LAND and (n<5 or r.captain) then return r end end end
  local function grown(n,side)
    fresh() local r=row(n) go(r.x+r.fx*3.4,r.y+r.fy*3.4) if side then put(h,r.x+r.fx*side,r.y+r.fy*side) end
    local t=run(4,function() return r.state=='up' end)
    return r,t
  end
  local r,t2=grown(3)
  check('the teeth shake first',t2 and t2>=S.STIR-.1,t2) check('three men',#r.men==3)
  run(2.4) for _,e in ipairs(r.men) do check('a man stands',not e.bornT and not e.dead) end
  -- A hero who sneaks does not wake them.
  -- A hero on a gryphon is far above the teeth. Nobody hears him there.
  fresh() r=row(5) go(r.x+r.fx*3.4,r.y+r.fy*3.4) h.air=90 run(2,function() h.air=90 end) check('a hero in the air wakes no teeth',r.state=='sleep') h.air=nil
  fresh() r=row(5) go(r.x+r.fx*3.4,r.y+r.fy*3.4) h.sneak=true run(2,function() h.sneak=true end) check('a quiet hero passes',r.state=='sleep') h.sneak=nil
  -- The line stands, and the front does not let a blow through.
  r=grown(5) run(3.4) local wall for _,e in ipairs(r.men) do if e.hold=='wall' then wall=e end end
  check('they stand behind their shields',wall and wall.mob:sub(1,4)=='sown')
  put(h,wall.x+wall.fx*1.4,wall.y+wall.fy*1.4) check('the shield holds',hit(wall,30)==0)
  put(h,wall.x-wall.fx*1.4,wall.y-wall.fy*1.4) check('the back is open',hit(wall,12,{pure=true})>=14)
  -- A stone.
  r=grown(5) run(3) local hp=0 for _,e in ipairs(r.men) do hp=hp+e.hp end
  check('a stone far away does nothing',not S.stone(r.cx+9,r.cy)) check('the captain stands in the middle',r.men[3].mob=='sown_captain')
  check('a stone starts the quarrel',S.stone(r.cx,r.cy) and r.quarrel) local gone,hurt=nil,0
  local over=run(6,function() for _,e in ipairs(r.men) do if e.deed then hurt=hurt+1 end end return not r.quarrel end)
  check('the quarrel has 4 seconds',over and abs(over-4)<.2,over) check('nobody looks at the hero',hurt==0)
  local left=0 for _,e in ipairs(r.men) do if not e.dead then left=left+e.hp end end check('they hurt each other',left<hp-60,hp-left)
  -- The hand of the hero throws it.
  r=grown(3) run(3) G.give('stone',3) local have=G.count('stone') G.face(h,r.x,r.y) h.cool=0 check('the item throws',X.items.stone.use(nil,h) and G.count('stone')==have-1)
  check('the stone that falls between them',run(2,function() return r.quarrel end))
  -- They go when the hero leaves.
  r=grown(3) run(3) go(371,240) run(.5) check('the row sleeps again',r.state=='sleep')
  -- The fallen row rests, and the captain has the bag.
  r=grown(5) run(3) for _,e in ipairs(r.men) do e.hold=nil G.hurt(e,1e5,h,{pure=true}) end run(.4) check('the row rests',r.state=='sleep' and not S.ready(r))
  local bag for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='tooth_bag' then bag=it end end end check('the first captain has the bag',bag)
  go(371,228) check('he sows',S.sow(bag,h)) check('not two times',not S.sow(bag,h))
  local mine=0 for _,e in ipairs(G.mobs) do if e.mob=='sown_man' and e.side=='ally' then mine=mine+1 end end check('three men help',mine==3,mine)
  foe=G.spawn('ogre',h.x+4,h.y) hp=foe.hp h.meek=true run(14) h.meek=nil check('they fight',foe.hp<hp or foe.dead)
  run(S.HELP) mine=0 for _,e in ipairs(G.mobs) do if e.mob=='sown_man' and not e.dead then mine=mine+1 end end check('they leave',mine==0,mine)

  -- The cyclops --------------------------------------------------------------------------------------
  local v=hollow.levels[1] local cx,cy=floor(v.ux/64)*64,LAND+floor((v.uy-LAND)/64)*64
  local function giant(x,y,u,w)
    fresh() go(cx+u,cy+w,23) local e=G.spawn('cyclops',cx+x,cy+y) put(e,cx+x,cy+y) return e
  end
  local rock=X.creatures.cyclops.deeds[1]
  local e=giant(39,31,33,31) e.target,e.stamped=h,true Y.shut() G.startDeed(e,rock,h,6) run(.6)
  check('his eye is open while he lifts the rock',Y.bare(e,true) and not Y.bare(e,false)) hit(e,10,{arrow=true})
  check('a hit makes him blind',e.blindT and e.blindT>9.9 and e.extra==1 and not e.deed)
  -- A quiet hero is safe.
  local threw h.sneak=true run(4,function() h.sneak=true if e.deed then threw=true end end) check('nobody hears a quiet hero',not threw)
  G.noise(h.x+3,h.y+5,13,'stone') local deed run(4,function() if e.deed then deed=e.deed return true end end)
  check('he throws at a sound',deed and (deed.row.id=='guess' or deed.row.id=='grope') and abs(deed.marks[1].x-h.x-3)<.6)
  run(9,function() h.sneak=true return not e.blindT end) check('his eye gets well',not e.blindT and not e.extra and e.eyeT>G.time) check('he does not go blind at once again',not Y.blind(e))
  e=giant(39,31,33,31) Y.blind(e) run(.1) e.pose=0 G.noise(h.x,h.y,9,'hero') run(2,function() return e.deed end) check('he hears feet',e.deed)
  -- The ram wraps G.travel. It must pass on each value, because a flight gives four of them.
  do
    local n,old=1 while true do local name,v=debug.getupvalue(G.travel,n) if name=='travel' then old=v break end n=n+1 assert(name,'no travel') end
    local got debug.setupvalue(G.travel,n,function(...) got={select('#',...),...} return 7,8,9 end)
    local a,b,c=G.travel(1,2,true,'sky') debug.setupvalue(G.travel,n,old)
    check('the ram passes on each value of a travel',got[1]==4 and got[5]=='sky' and a==7 and b==8 and c==9)
  end
  -- The club.
  e=giant(39,31,36,31) e.target=h G.startDeed(e,X.creatures.cyclops.deeds[2],h,3) check('a club that rises covers the eye',not Y.bare(e,false)) run(1.6) check('his head is low after the club',Y.bare(e,false)) hit(e,5) check('a sword finds the eye then',e.blindT)
  -- Wine.
  e=giant(39,31,34,36) h.sneak=true C.jar(cx+36,cy+33) local slept=run(12,function() h.sneak=true return e.wine and e.wine.state=='sleep' end) check('the wine makes him sleep',slept and e.asleep)
  hp=e.hp hit(e,40,{pure=true}) check('a blow at a sleeper is hard',hp-e.hp>=80 and not e.wine and not e.asleep,hp-e.hp) check('and it finds the eye',e.blindT) check('he is not thirsty at once',e.dryT>G.time+15)
  for _,id in ipairs{'ogre','ettin','troll'} do fresh() go(371,228) e=G.spawn(id,h.x+5,h.y) h.meek=true C.jar(h.x+3,h.y+2) check('wine for '..id,run(14,function() return e.wine and e.wine.state=='sleep' end)) h.meek=nil end
  -- A helper of the hero does not beat him while he sits. When he falls, his other home is empty too.
  e=giant(39,31,14,31) e.hold='sit' h.meek=true local ally=G.spawn('ogre',e.x+2,e.y,{side='ally',fighter=true}) ally.max,ally.hp=1e4,1e4 run(9) h.meek=nil check('he fights a helper',ally.hp<1e4)
  fresh() local a1,a2 for _,s in ipairs(places.spawns) do if s.k=='cyclops' and s.on=='greek_day' then a1=s elseif s.k=='cyclops' and s.on=='greek_night' then a2=s end end
  go(a1.x,a1.y+11,12) a1.alive,a1.ready=0,nil G.populate(true) e=nil for _,o in ipairs(G.mobs) do if o.mob=='cyclops' then e=o end end check('he is on the pasture by day',e and e.spawner==a1)
  G.hurt(e,1e6,h,{pure=true}) check('both homes are empty',a1.ready and a2.ready and a2.ready>G.time+300) a1.ready,a2.ready=nil,nil
  -- The door.
  e=giant(39,31,33,31) e.stamped=nil Y.door.open=true e.target=h run(3) check('he shuts the door',not Y.door.open) local yy=h.y
  put(h,P.door.x+1.2,P.door.y+1.2) G.enter(P.door.x,P.door.y) check('the rock holds the hero',h.y>=LAND)
  h.meek=true e.target=nil check('he opens it again',run(40,function() return Y.door.open end) and e.day=='count') h.meek=nil
  -- Without an owner the way is free.
  e=giant(39,31,33,31) Y.shut() run(.2) G.hurt(e,1e6,h,{pure=true}) run(.4) check('nobody holds the rock',Y.door.open)
  -- The ram.
  e=giant(15.6,33.4,20,40) local ram=G.spawn('great_ram',cx+20.8,cy+40.8) G.findFocus() check('the offer of the ram',G.focus and G.focus.run==Y.climb) M.do_.greek(G.focus)
  check('he hangs below it',C.ride and h.meek) check('no foe sees him',not G.hostile(e,h)) e.day,e.countT,Y.door.open='count',G.time+60,true
  h.cool=0 G.attack() check('no hand is free',not h.swingT) put(h,P.door.x+1.3,P.door.y+1.3) run(.5) check('he counts the ram',C.ride.counted and e.target~=h)
  G.enter(P.door.x,P.door.y) check('they go out together',h.y<LAND and not C.ride and not h.meek and C.flag 'under')
  local fleece for _,it in ipairs(h.pack) do if it.id=='ram_fleece' then fleece=it end end check('the wool',fleece)
  local k=0 for _,o in ipairs(G.mobs) do if o.mob=='great_ram' then k=k+1 end end check('one ram',k==1,k)
  Y.climb({mob=(function() for _,o in ipairs(G.mobs) do if o.mob=='great_ram' then return o end end end)()}) check('button B lets go',C.ride and G.button('b',h) and not C.ride and not h.meek)

  -- The dancer --------------------------------------------------------------------------------------
  local function dance() fresh() go(P.ring[1]+2.2,P.ring[2]+2.2) local o=G.spawn('headless_giant',P.ring[1],P.ring[2]) put(o,P.ring[1],P.ring[2]) o.fx,o.fy=.7,.7 run(.1) return o end
  local o=dance() check('the first dance starts',o.dance and o.dance.state=='salute')
  check('the beats',run(3,function() return o.dance.state=='beat' end)) run(1) check('his shield is up',hit(o,30)==0)
  local function turn(at) local x=dance() run(3,function() return x.dance.state=='beat' end) run(3,function() return x.dance.t>=at end) G.dodge() local hurt h.roll=max(h.roll,.26) run(.6,function() if h.lastHurt then hurt=true end end) return x end
  local function lost(when) local x=dance() run(3,function() return x.dance.state=='beat' end) local a
    for _=1,130 do h.hp=5e4 if when and not a and x.dance.t>=when then a=true h.stam=h.maxStam G.dodge() h.rollX,h.rollY=0,0 end G.spawnT=1e9 G.update(STEP,0,0) M.update(STEP) if h.hp<4.99e4+99 and h.hp<5e4-3 then return true,x end if x.dance.state=='open' then return false,x end end return false,x end
  check('the turn hits a hero who stands',(lost(nil))) check('a roll on the beat is safe',not (lost(J.TURN))) check('a roll just before the beat is safe',not (lost(J.TURN-.1))) check('an early roll in the ring is not safe',(lost(2)))
  local _,open_=lost(J.TURN) check('his shield opens',open_.dance.state=='open') hp=open_.hp local a=hit(open_,20,{pure=true}) check('two times the damage',a>=39,a)
  open_.hp=open_.max*.12 hit(open_,300,{pure=true}) check('the dance ends and nobody dies',not open_.dead and not open_.dance and C.flag 'danced'==1)
  local got_ for _,it in ipairs(h.pack) do if it.id=='headless_axe' then got_=true end end check('his axe',got_)
  run(12) check('he stands again',o and open_.hold=='guard' and open_.side=='still') check('he does not start again',not open_.dance)
  o=dance() run(3) put(h,P.ring[1]+14,P.ring[2]) run(6) check('a hero who leaves ends it',not o.dance and o.side=='still')

  -- Finds -----------------------------------------------------------------------------------------------
  fresh() local z=C.nest1 go(z.x+.5,z.y+1.7) z.offer.run(z.offer) k=0 for _,b in ipairs(G.mobs) do if b.mob=='harpy' then k=k+1 end end check('the owners of the nest',k==2 and C.flag 'nest1' and not z.run.able(h,z))
  local up=0 for _,s in ipairs(places.spawns) do if s.k=='harpy' and (s.x-P.crag[1])^2+(s.y-P.crag[2])^2<9 then up=up+1 end end check('the harpies live on the rock',up>0)
  -- The hero can walk up to the nests.
  seen=flood(383.5,220.5,.28) check('a way up to the nests',seen[floor(P.crag[2])*W+floor(P.crag[1])])
  for _,s in ipairs{'teeth','eye'} do local f for _,g in ipairs(P.finds) do if g.text==s then f=g end end window=nil f.offer.run(f.offer) check('the text of '..s,window=='say' and arg.text==N.slabs[s] and C.flag('read_'..s)) end
  check('the journal',#N.tasks()>0)
  M.unpack(assert(M.parse(M.pack()))) h=G.hero check('the flags are in the save',C.flag 'nest1' and C.flag 'read_eye')
  h.flags.greek_nest1='x' h.flags.greek_sowT=0/0 M.unpack(assert(M.parse(M.pack()))) h=G.hero check('a damaged flag',C.flag 'nest1'==nil and not C.flag 'sowT',tostring(C.flag 'nest1')..' '..tostring(C.flag 'sowT'))
  G.open=open
end
