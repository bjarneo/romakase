-- The tests of the wyrms: the beds and the trails, the rule of each wyrm, the events of The Wyrm Stair, the fight with Orm and the rewards.
return function(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local floor,min,max,abs,sqrt,sin,cos,pi,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.random
  local Pack=require 'more.wyrms'
  local L,T,O,S=Pack.rules.lair,Pack.rules.stair,Pack.rules.orm,Pack.rules.scene
  local W,q=G.wyrm,P.wyrms
  local GW,LAND=D.W,D.LAND
  local h
  local step=1/30
  local function new() h=kit.new() kit.strong() h.max,h.hp=1e5,1e5 return h end
  local function put(x,y) h.x,h.y=x,y h.z=World.z(x,y) h.stun,h.root,h.slow,h.shove,h.rollX,h.poison,h.passes=0,0,0,nil,nil,nil,nil end
  local function wait(seconds,fn,ix,iy) for _=1,seconds/step do G.update(step,ix or 0,iy or 0) M.update(step) if fn and fn() then return true end end end
  -- Play with a hero who walks. steer gives his direction for the next frame, and done ends the wait.
  local function drive(seconds,steer,done) for i=1,seconds/step do local ix,iy=steer(i*step) G.update(step,ix or 0,iy or 0) M.update(step) if done and done() then return true end end end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function find(id) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then return m end end end
  local function walk(gx,gy) local dx,dy=gx-h.x,gy-h.y return (dx-dy)*16,(dx+dy)*8 end
  -- Count the wounds of the hero.
  local real,wounds=G.hurt,0
  G.hurt=function(e,...) local a=real(e,...) if e==h and a and a>0 then wounds=wounds+1 end return a end
  new()

  -- The beds and the trails -------------------------------------------------------------------------------
  local kinds={rime_wyrm=4,blind_wyrm=6,gloam_wyrm=8}
  local lists={rime_wyrm={},blind_wyrm={},gloam_wyrm={}}
  for _,b in ipairs(q.beds) do table.insert(lists[b.k],b) end
  local doors={}
  for _,s in ipairs(P.spawns) do if s.on=='wyrm_bed' then doors[s.bed]=s end end
  for _,b in ipairs(q.beds) do G.clock=720 for day=0,2 do G.clock=day*1440+720 if L.bed(b.k)==b then put(b.x,b.y) L.trails() end end end
  for id in pairs(kinds) do
    check('three beds of '..id,#lists[id]==3)
    for i,b in ipairs(lists[id]) do
      local name=id..' '..i
      local s=doors[b.id]
      check('the bed of '..name,s and s.k==id and s.lord and World.clear(b.x+.5,b.y+.5,.5))
      local n=#b.trail/2
      check('the trail of '..name,n>=15 and abs(b.trail[1]-b.x)+abs(b.trail[2]-b.y)<6,n)
      for k=1,n do
        local x,y=b.trail[k*2-1],b.trail[k*2]
        check('a step of the trail of '..name,World.free(x,y),k)
        if k>1 then check('no hole in the trail of '..name,(x-b.trail[k*2-3])^2+(y-b.trail[k*2-2])^2<3.4,k) end
      end
    end
  end
  local open=G.gates.wyrm_bed
  local before={}
  for day=0,8 do for _,hour in ipairs{12,23.5} do
    G.clock=day*1440+hour*60
    for id,l in pairs(lists) do
      local n=0 for _,b in ipairs(l) do if open(doors[b.id]) then n=n+1 check('the open bed',L.bed(id)==b) end end
      check(id..' has one bed on day '..day,n==(id=='gloam_wyrm' and not G.night() and 0 or 1),n)
      if hour==12 then check(id..' moves on day '..day,before[id]~=L.bed(id)) before[id]=L.bed(id) end
      check('yesterday',day==0 or L.bed(id,1)~=L.bed(id))
    end
  end end
  G.clock=720
  do
    local b=L.bed 'rime_wyrm'
    clean() put(b.x+6,b.y+6) G.spawnT=0 wait(1.5)
    local fresh,old=0,0 for _,t in ipairs(S.tracks) do if t.old then old=old+1 else fresh=fresh+1 end end
    check('a fresh trail and an old one',fresh>=1 and old>=1)
    h.bosses.rime_wyrm={n=1,back=1e9} L.trails() local any for _,t in ipairs(S.tracks) do if t.trail==b.trail and not t.old then any=true end end check('no fresh trail of a dead wyrm',not any)
    h.bosses.rime_wyrm=nil
    local x,y=T.at(3,20,20) put(x,y) L.trails() check('no trail in a cave',#S.tracks==0)
  end

  -- The Rime Wyrm --------------------------------------------------------------------------------------------
  local field=lists.rime_wyrm[1]
  local function meet(id,b,dx) clean() put(b.x+.5+(dx or 4),b.y+.5) local m=G.spawn(id,b.x+.5,b.y+.5) m.target,m.alert,m.ability,m.digT=h,1e9,1e9,1e9 return m end
  new() G.clock=720
  do
    local m=meet('rime_wyrm',field)
    m.edge=0 m.def=setmetatable({},{__index=m.def}) m.def.armor=0
    local a=G.hurt(m,100,h,{pure=true})
    check('the ice takes half',abs(a-50)<1,a)
    local n=0 while not m.bare and n<20 do n=n+1 G.hurt(m,20,h,{pure=true,fire=6}) end
    check('fire breaks the ice',m.bare and n>=3 and n<=5,n)
    a=G.hurt(m,100,h,{pure=true}) check('the skin is soft',abs(a-130)<1,a)
    m.hp=m.max wait(L.BARE+.5) check('the ice grows again',not m.bare and m.tint==nil and G.hurt(m,100,h,{pure=true})<60)
    -- It goes below the snow, and the mark ends with the head.
    m.digT=0 m.hp=m.max
    local marked,hit
    local up=wait(14,function() put(field.x+4.5,field.y+.5) h.hp=h.max for _,z in ipairs(G.zones) do if z.source==m and z.heavy then marked=z end end if marked and not m.under then return true end end)
    check('it comes up under a mark',up and marked and marked.time>=1 and marked.r<=2.2)
    -- A sleeper: the first blow is hard, and a quiet hero comes close.
    clean() local s=doors[field.id] put(field.x+20,field.y)
    m=G.spawn('rime_wyrm',field.x+.5,field.y+.5,{spawner=s}) check('it sleeps in its bed',m.asleep and m.hold=='sleep')
    wait(2) check('it sleeps on',m.asleep)
    h.sneak=true put(field.x+4.4,field.y+.5) wait(.3) check('a quiet hero does not wake it',m.asleep)
    a=G.hurt(m,40,h,{pure=true}) check('the blow on a sleeper',a>=39,a) wait(.1) check('it wakes',not m.asleep and m.target==h) h.sneak=nil
  end

  -- The Blind Wyrm ----------------------------------------------------------------------------------------------
  do
    local b=lists.blind_wyrm[1]
    local s=doors[b.id]
    local function below(dx) clean() put(b.x+.5+dx,b.y+.5) local m=G.spawn('blind_wyrm',b.x+.5,b.y+.5,{spawner=s}) wait(.2) return m end
    local m=below(5) check('it waits below the sand',m.under)
    -- Stand still, and sneak past it.
    local found wait(20,function() found=found or not m.under or #G.zones>0 end) check('a hero who stands is safe',not found)
    local left=1 h.sneak=true
    wait(20,function() found=found or #G.zones>0 h.sneak=true end,0,0)
    for i=1,20 do left=-left wait(1,function() h.sneak=true found=found or #G.zones>0 end,left*16,0) end
    check('a hero who sneaks is safe',not found) h.sneak=nil
    -- A walk brings it.
    m=below(5) local came for i=1,16 do left=-left if wait(1,function() for _,z in ipairs(G.zones) do if z.source==m then came=true return true end end end,left*16,0) then break end end
    check('steps draw it',came)
    -- A stone draws it away, and it lies there without a plan.
    m=below(6) h.fx,h.fy=0,1 local offer for _=1,8 do G.update(step,0,0) end
    check('the hero can throw a stone',L.throw() and L.stone)
    local sx,sy=L.stone.x,L.stone.y local spot
    wait(12,function() for _,z in ipairs(G.zones) do if z.source==m then spot=z end end return (m.stun or 0)>1 end)
    check('it bites the stone',spot and (spot.x-sx)^2+(spot.y-sy)^2<2 and (m.stun or 0)>1)
    m.hp=m.max check('the moment after it',G.hurt(m,100,h,{pure=true})>=134)
    -- It goes home when it hears nothing.
    m=below(5) L.hear(m,h.x,h.y) wait(12,function() return not m.under end) put(b.x+12,b.y+.5) if not World.clear(h.x,h.y,.3) then h.x,h.y=G.place(h.x,h.y) end
    check('it goes below again',wait(16,function() return m.under end))
  end

  -- The Gloam Wyrm -----------------------------------------------------------------------------------------------------
  do
    local b=lists.gloam_wyrm[1]
    G.clock=23.5*60
    local m=meet('gloam_wyrm',b)
    wait(1) check('it is almost gone in the dark',not m.inLamp and m.alpha<130,m.alpha)
    local a=G.hurt(m,100,h,{pure=true}) check('the dark takes the blow',a<36,a)
    -- A gloamling steps through the dark inside the body. Both creatures keep their own fields.
    if X.creatures.gloamling then
      local s=G.spawn('gloamling',m.links[12],m.links[13]) require 'shades'.slip(s,s.x,s.y) wait(.3)
      check('a shade steps through the dark beside a wyrm',type(s.slip)=='table' and not s.dead) s.gone=true for i=#G.mobs,1,-1 do if G.mobs[i]==s then table.remove(G.mobs,i) end end m.target,m.ability,m.digT=h,1e9,1e9
    end
    local x,y=floor(m.x)+1,floor(m.y)-2 for j=-1,1 do for i=-1,1 do World.set(x+i,y+j,0) end end
    World.set(x,y,'wyrm_bowl_lit') m.eatT=1e9 wait(1.2)
    check('a fire shows it',m.inLamp and m.alpha>250,m.alpha) a=G.hurt(m,100,h,{pure=true}) check('the light gives the blow back',a>=99,a)
    if G.snuff then m.eatT=0 wait(3) check('it eats the fire',World.thing[y*GW+x]>0 and D.things[World.thing[y*GW+x]].name=='wyrm_bowl') end
    -- It leaves the land with the night.
    clean() m=G.spawn('gloam_wyrm',b.x+.5,b.y+.5,{spawner=doors[b.id]}) put(b.x+4,b.y+.5) wait(1) G.clock=12*60 check('it goes with the night',wait(16,function() return count('gloam_wyrm')==0 end))
    World.set(x,y,0)
  end

  -- The Wyrm Stair -----------------------------------------------------------------------------------------------------------
  local cave=P.dungeons[q.cave]
  check('the cave has five levels',cave.name=='The Wyrm Stair' and #cave.levels==5)
  new()
  -- Walk through each level on foot, without the white ice and with a closed door. Return the length of the way.
  local function way(l,x0,y0,x1,y1,shut)
    local v=cave.levels[l]
    local goal=floor(y1)*GW+floor(x1)
    local list,seen,at={floor(y0)*GW+floor(x0)},{},1
    seen[list[1]]=0
    while at<=#list do
      local i=list[at] at=at+1
      if i==goal then return seen[i] end
      for _,d in ipairs{1,-1,GW,-GW} do
        local k=i+d
        local x,y=k%GW,floor(k/GW)
        if not seen[k] and World.free(x+.5,y+.5) and not T.white(x+.5,y+.5) and abs(World.base(k)-World.base(i))<20 then
          local gap=World.clear(x+.5,y+.5,.26) or k==goal
          if gap and not (shut and l==1 and y==q.door.y and x>=q.door.x and x<q.door.x+q.door.n) then seen[k]=seen[i]+1 list[#list+1]=k end
        end
      end
    end
  end
  local sum=0
  local function near(x,y) return G.place(x,y) end
  for l,v in ipairs(cave.levels) do
    local ax,ay=near(v.ux+1,v.uy+1)
    local bx,by
    if v.dx and l<5 then bx,by=near(v.dx+1,v.dy+1) else bx,by=q.ring.x,q.ring.y end
    local there,back=way(l,ax,ay,bx,by,l==1),way(l,bx,by,ax,ay,l==1)
    check('a way through level '..l..' and back',there and back,('%s %s'):format(tostring(there),tostring(back)))
    sum=sum+there
    if l==1 then local short=way(l,ax,ay,bx,by) check('the door is the short way',short<there-12,short..' of '..there) end
  end
  print(('wyrms: the way from the door to Orm has %d tiles'):format(sum))

  -- Level 1: the door of ice.
  local d=q.door
  local function name(x,y) local t=World.thing[y*GW+x] return t>0 and D.things[t].name or nil end
  local function shut() for i=0,d.n-1 do if name(d.x+i,d.y)~='wyrm_block' then return false end end return true end
  clean() put(d.x+1.5,d.y+4.5) wait(.3)
  check('the door is closed',shut() and S.door==1 and name(d.bowls[1][1],d.bowls[1][2])=='wyrm_bowl_dry')
  local function use(kind,x,y) return M.do_[kind]{kind=kind,x=x+.5,y=y+.5,tx=x,ty=y,thing=D.things[World.thing[y*GW+x]]} end
  h.pack={} use('wyrm_fuel',d.bowls[1][1],d.bowls[1][2]) check('a bowl needs a log',not h.flags.wyrms_fuel1)
  G.give('log',2) for i=1,2 do use('wyrm_fuel',d.bowls[i][1],d.bowls[i][2]) end
  check('both bowls have a log',h.flags.wyrms_fuel1 and h.flags.wyrms_fuel2 and G.count 'log'==0 and name(d.bowls[2][1],d.bowls[2][2])=='wyrm_bowl')
  local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero clean() h.max,h.hp=1e5,1e5 put(d.x+1.5,d.y+4.5) wait(.3)
  check('the logs are in the save',name(d.bowls[1][1],d.bowls[1][2])=='wyrm_bowl' and shut())
  World.swap(d.bowls[1][1],d.bowls[1][2],'wyrm_bowl_lit',900) wait(1) check('one fire is not enough',shut())
  World.swap(d.bowls[2][1],d.bowls[2][2],'wyrm_bowl_lit',900) wait(1) check('the door melts',shut() and S.door<1 and S.door>.4,S.door)
  wait(T.MELT) check('the door is open',World.free(d.x+1.5,d.y+.5) and name(d.x,d.y)==nil and S.door==0)
  local man for _,b in ipairs(G.bodies) do if b.prize=='wyrms' then man=b end end check('the man in the ice has good arms',man and #man.items>=4 and World.clear(man.x,man.y,.2))
  M.unpack(assert(M.parse(M.pack()))) h=G.hero clean() h.max,h.hp=1e5,1e5 put(d.x+1.5,d.y+4.5) wait(.3) check('it stays open in the save',World.free(d.x+1.5,d.y+.5) and S.door==0 and #G.bodies==0)
  new() clean() put(d.x+1.5,d.y+4.5) wait(.3) check('a new game has a closed door',shut() and S.door==1)
  -- The ice that falls: each mark gives the hero time, and a hero who goes on is not hit.
  do
    local x,y=T.at(1,14,13) clean() put(x+.5,y+.5)
    local n,fair=0,true
    local seen={}
    wait(12,function() put(x+.5,y+.5) for _,z in ipairs(G.zones) do if not seen[z] then seen[z]=true n=n+1 if z.time<1.1 then fair=false end end end end)
    check('ice falls from the roof',n>=8 and fair,n)
    check('no list of stones without an end',#S.falls<12)
  end

  -- Level 2: Orm goes past.
  for i in ipairs(q.bores) do
    clean() local p=T.paths[i] local k=floor(#p*.5)
    put(near(p[k][1],p[k][2])) h.flags.wyrms_orm=nil wait(.2)
    wounds=0
    local pass=T.pass(i)
    local seen,wall
    local done=wait(30,function() local m=find 'orm_passing' if m then if not m.under then seen=max(seen or 0,m.wyrm.speed or 0) end for _,o in ipairs(G.mobs) do if o==m and not m.under and not m.wyrm.mode and World.block[World.at(m.x,m.y)]>0 and not World.free(m.x,m.y) then wall=true end end end return not m end)
    check('Orm goes through bore '..i,done and seen and not wall,tostring(done)..' '..tostring(seen)..' '..tostring(wall))
    check('and he does not hurt the hero in bore '..i,wounds==0,wounds)
    wait(5) G.zones,S.falls[1]={},nil
  end
  h.flags.wyrms_orm=true put(near(T.paths[1][20][1],T.paths[1][20][2])) wait(60) check('a dead Orm does not pass',count('orm_passing')==0) h.flags.wyrms_orm=nil

  -- Skysilver grows in the levels 3 to 5, and the hero can stand beside each rock.
  do
    local id=0 for i,t in ipairs(D.things) do if t.name=='skysilver_rock' then id=i end end
    for l=3,5 do
      local v,n=q.level[l],0
      for y=v[2],v[2]+63 do for x=v[1],v[1]+63 do if World.thing[y*GW+x]==id then n=n+1 check('a way to the skysilver of level '..l,World.free(x-.5,y+.5) or World.free(x+1.5,y+.5) or World.free(x+.5,y-.5) or World.free(x+.5,y+1.5)) end end end
      check('skysilver in level '..l,n>0)
    end
  end
  -- Level 3: the lake.
  do
    clean()
    local lake=q.lake
    -- A row of 5 white tiles.
    local rx,ry for y=floor(lake.y-14),floor(lake.y+14) do for x=floor(lake.x-14),floor(lake.x+14) do if not rx then local ok=true for i=0,4 do if not T.white(x+i+.5,y+.5) or not World.clear(x+i+.5,y+.5,.3) then ok=false end end if ok then rx,ry=x,y end end end end
    check('there is white ice',rx)
    local fx,fy local function firm() for r=1,12 do for a=0,31 do local x,y=rx+cos(a*pi/16)*r,ry+sin(a*pi/16)*r if World.clear(x,y,.3) and not (T.white(x,y) or T.white(x-.3,y-.3) or T.white(x+.3,y-.3) or T.white(x-.3,y+.3) or T.white(x+.3,y+.3)) and not fx then fx,fy=x,y end end end end firm()
    put(fx,fy) wait(.2) put(rx+.5,ry+.5)
    check('white ice holds for a moment',not wait(T.HOLD-.15,function() return not T.white(rx+.5,ry+.5) end))
    local was=h.hp check('and then it breaks',wait(.5,function() return (h.x-rx-.5)^2+(h.y-ry-.5)^2>.5 end))
    check('the water costs blood, and the hero stands on firm ground',h.hp<was and h.hp>was*.8 and abs(h.x-fx)<.1 and World.clear(h.x,h.y,.26) and (h.slow or 0)>1)
    check('there is a hole',not World.free(rx+.5,ry+.5))
    put(near(q.bell.x,q.bell.y+2)) wait(T.HOLE+6) check('the hole freezes again',T.white(rx+.5,ry+.5) and World.clear(rx+.5,ry+.5,.3))
    -- A walk across the white ice is safe.
    put(rx+.5,ry+.5) h.flags.wyrms_ice3=true local fell
    drive(6,function() return walk(rx+4.6,ry+.5) end,function() if (h.slow or 0)>1 then fell=true end return abs(h.x-rx-4.6)<.3 end) check('a walk across the white ice',not fell)
    -- A hole closes when the hero leaves the level, and in a new game.
    T.hole(rx+.5,ry+.5,1.2) check('a hole',not T.white(rx+.5,ry+.5)) put(P.towns[1].x,P.towns[1].y+3) wait(.2) check('no hole stays behind',T.white(rx+.5,ry+.5))
    -- A hero who falls in beside the isle comes back to the isle, and the ice does not break below him again and again.
    do
      local n=0
      for a=0,63 do
        local u,v=cos(a*pi/32),sin(a*pi/32)
        h.hp=h.max put(near(lake.x+.7,lake.y+.9)) wait(.1)
        if drive(3,function() return walk(lake.x+.7+u*9,lake.y+.9+v*9) end,function() return T.white(h.x,h.y) end) then
          n=n+1
          local falls,was=0,h.hp wait(4,function() if h.hp<was then falls=falls+1 end was=h.hp end)
          check('the hero falls in once at the edge of the isle',falls==1 and not T.white(h.x,h.y) and World.clear(h.x,h.y,.26),a)
        end
        T.heal(true)
      end
      check('the isle has an edge',n>30,n)
    end
    -- A game that starts on white ice: the hero falls in once and comes to firm ground.
    do
      h.hp=h.max put(P.towns[1].x,P.towns[1].y+3) wait(.2) put(rx+2.5,ry+.5) local falls,was=0,h.hp
      wait(5,function() if h.hp<was then falls=falls+1 end was=h.hp end) check('a start on white ice',falls==1 and not T.white(h.x,h.y) and World.clear(h.x,h.y,.26),falls) T.heal(true)
    end
    -- Orm breaks the ice below the hero, and the hero climbs out at once.
    put(fx,fy) wait(.2) put(rx+2.5,ry+.5) h.slow=0 T.hole(h.x,h.y,2) check('the hero is above a hole',not World.clear(h.x,h.y,.1))
    wait(.1) check('the hero climbs out of the hole',World.clear(h.x,h.y,.26) and (h.slow or 0)>1) T.heal(true)
    -- The bell calls Orm once for the scales.
    clean() put(near(q.bell.x+.8,q.bell.y+1.6)) h.flags.wyrms_bell=nil wait(.2)
    local offer for _=1,3 do local best=99 G.tell('focus',h,function(l,x,y,f) if f.kind=='wyrm_ring' and l<best then best,offer=l,f end end) end
    check('the bell offers itself',offer and offer.label=='Ring the bell')
    M.do_.wyrm_ring(offer) local shade,head
    wounds=0
    local over=wait(40,function() shade=shade or S.shade and S.shade.n>10 local m=find 'orm_passing' head=head or m and not m.under return head and not m end)
    check('the shadow, the head and the way back',shade and head and over)
    local got for _,b in ipairs(G.bodies) do if b.prize=='wyrms' then for _,it in ipairs(b.items) do if it.id=='wyrm_scale' then got=it.n end end check('the scales lie on firm ground',World.clear(b.x,b.y,.2)) end end
    check('he leaves 4 scales and no wound',got==4 and wounds==0 and h.flags.wyrms_bell)
    G.bodies={} T.ring() wait(30) check('he gives his scales once',#G.bodies==0 and count('orm_passing')==0)
    h.flags.wyrms_orm=true T.ring() local came wait(14,function() came=came or S.shade or find 'orm_passing' end) check('nothing comes after his death',not came) h.flags.wyrms_orm=nil
  end
  -- What the hero finds, once each.
  for _,f in ipairs(q.finds) do
    local x,y=floor(f.x),floor(f.y)
    local id=f.id or f[1]
    check('the find '..id,name(x,y)==id,name(x,y)) clean() put(near(x+.5,y+1.6))
    local said G.open=function(n,o) if n=='say' and o.done then o.done() end end
    use('wyrm_find',x,y) local b=G.bodies[1] check(id..' has a reward',#G.bodies==1 and #b.items>0 and World.clear(b.x,b.y,.2)) G.bodies={} use('wyrm_find',x,y) check(id..' gives it once',#G.bodies==0)
  end
  G.open=function() end

  -- Orm ----------------------------------------------------------------------------------------------------------------------------
  new() G.clock=720
  local c=q.ring
  local function rise(phase,x,y) clean() put(near(x or c.x+4,y or c.y+4)) local m=G.spawn('orm',c.x+.5,c.y-3.5) m.target,m.alert,m.phase=h,1e9,phase m.hp=m.max*({1,.6,.3})[phase]*.99 return m end
  do
    local s for _,v in ipairs(P.spawns) do if v.k=='orm' then s=v end end
    check('Orm has a place in the hall',s and s.lord and (s.x-c.x)^2+(s.y-c.y)^2<49,s and (s.x-c.x)..' '..(s.y-c.y))
    clean() put(near(c.x,c.y-14)) local m=G.spawn('orm',s.x+.5,s.y+.5,{spawner=s}) wait(3) check('he sleeps while the hero stands on the gallery',m.act2=='rest' and m.hold=='coil')
    put(near(c.x,c.y+6)) wait(.5) check('he wakes in the hall',m.act2~='rest' and m.target==h)
  end
  -- The ring: at many places of the hall it closes, it shows a soft link that the hero reaches, and three real blows open it.
  local tried,rings,gaps,least=0,0,0,1e9
  math.randomseed(7)
  h.gear.shield=nil h.gear.weapon=G.item('longsword',1,{mat='iron',q=1}) G.recalc()
  while rings<24 and tried<60 do
    tried=tried+1
    local a,r=rnd()*2*pi,rnd()*(c.r-1.5)
    local m=rise(2,c.x+cos(a)*r,c.y+sin(a)*r) m.ringWait,m.actT,m.ability=0,0,1e9
    h.max,h.hp=1e5,1e5
    local x0,y0=h.x,h.y
    local closed=wait(16,function() h.hp=h.max if not m.closed then put(x0,y0) end return m.closed end)
    if closed then
      rings=rings+1
      check('the soft link',m.soft and m.wyrm.body.soft==m.soft)
      if rings%3==0 then
        -- Run out through the gap between the head and the tail.
        wounds=0
        local out=drive(5,function()
          local l=m.links
          local gx,gy=(l[0]+l[48])/2-m.ringX,(l[1]+l[49])/2-m.ringY
          local k=(O.WIDE+2)/max(.1,sqrt(gx*gx+gy*gy))
          h.stam=h.maxStam
          return walk(m.ringX+gx*k,m.ringY+gy*k)
        end,function() return m.act2~='ring' end)
        if out and wounds==0 and not m.shut then gaps=gaps+1 end
      else
        -- Go to the soft link and strike with the button. The ring opens before it presses.
        if rings%3==2 then wait(O.SHRINK*.8) end
        local hp=h.hp
        local t=0
        local free=drive(14,function()
          t=t+step
          local l,i=m.links,m.soft*3
          local dx,dy=l[i]-h.x,l[i+1]-h.y
          local far=sqrt(dx*dx+dy*dy)
          G.face(h,l[i],l[i+1]) h.stam=h.maxStam
          if far>1.25 then return walk(l[i],l[i+1]) end
          G.attack()
        end,function() return m.act2~='ring' end)
        check('three blows open the ring',free and (m.stun or 0)>2 and t<9.5,('%.1f s, ring %d at %.1f,%.1f'):format(t,rings,x0-c.x,y0-c.y))
      end
      check('no soft link after the ring',m.wyrm.body.soft==nil and S.soft==nil and m.wyrm.mode~='ring')
      check('the hero stands on free ground',World.clear(h.x,h.y,.2))
    end
  end
  check('he closes his ring',rings>=24,rings..' of '..tried) check('a fast hero runs out',gaps>=6,gaps..' of 8')
  -- A hero who does nothing: the ring presses three times and opens, and it does not kill him.
  do
    local m=rise(2,c.x,c.y) m.ringWait,m.actT,m.ability=0,0,1e9
    h.max,h.hp=1000,1000 wait(16,function() return m.closed end) h.hp=1000
    check('the ring opens by itself',wait(20,function() return m.act2~='ring' end)) check('it does not kill a healthy hero',h.hp>=450 and h.hp<800,h.hp)
    h.max,h.hp=1e5,1e5
  end
  -- The last phase: the hall falls in, and there is always free ground.
  do
    local m=rise(3) local most,blocked,stones=0,0,{}
    local below,up
    wait(60,function()
      h.hp=h.max m.hp=m.max*.3
      if m.act2=='below' then below=true end
      local free=false
      for _,z in ipairs(G.zones) do if z.source==m then stones[z]=true end end
      -- The lash of the tail reaches 3.7 tiles, and the hero walks 4.7 tiles in each second.
      for r=0,4.5,.5 do for k=0,15 do local x,y=h.x+cos(k*pi/8)*r,h.y+sin(k*pi/8)*r if World.clear(x,y,.26) then local in_ for _,z in ipairs(G.zones) do if G.inMark(z,x,y,.2) then in_=true break end end if not in_ then free=true end end end end
      if not free then blocked=blocked+1 end
    end)
    local n=0 for z in pairs(stones) do n=n+1 end
    check('the hall falls in and leaves free ground',n>20 and blocked==0,n..' '..blocked) check('he goes below the floor',below)
  end
  -- He gives his reward with certainty, and one ember is enough.
  do
    local function fall() local m=rise(3) m.boss=m.def.boss G.bodies={} G.hurt(m,1e9,h,{pure=true}) local t={} for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items) do t[it.id]=(t[it.id] or 0)+(it.n or 1) end end return t end
    h.pack={} h.named=nil h.flags.wyrms_orm=nil
    local t=fall() check('the third ember',t.ember_3==1) check('his scales',(t.wyrm_scale or 0)>=9,t.wyrm_scale) check('his axe',t.ringhew==1) check('the story knows it',h.flags.wyrms_orm)
    G.give('ember_3',1) h.named={ringhew=true} t=fall() check('one ember is enough',not t.ember_3 and not t.ringhew and (t.wyrm_scale or 0)>=9)
    for id,arm in pairs(Pack.gives) do if id~='orm' then h.named=nil clean() local m=G.spawn(id,h.x+3,h.y) m.boss=m.def.boss G.bodies={} G.hurt(m,1e9,h,{pure=true}) local got for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items) do if it.id==arm then got=true end end end check('the prize of '..id,got) end end
  end

  -- 10 minutes of random play with each wyrm in each place. No wyrm gets stuck, and no part of the hero either.
  local function play(name_,id,x,y,reach,o)
    math.randomseed(31)
    clean() put(near(x+3,y+3)) h.max=1e5 h.flags.wyrms_orm=nil
    local m=G.spawn(id,x+.5,y+.5,{target=h,alert=1e9})
    if o then for k,v in pairs(o) do m[k]=v end end
    local gx,gy,t2=h.x,h.y,0
    local longest,lx,ly,lt,wall,walls,held,deeds,last=0,m.x,m.y,0,0,0,0,0,nil
    for i=1,600/step do
      h.hp,h.poison=h.max,nil m.hp=m.max*(o and o.phase==3 and .3 or .9)
      t2=t2-step
      if t2<=0 or (h.x-gx)^2+(h.y-gy)^2<.2 then t2=2+rnd()*3 for _=1,20 do gx,gy=x+rnd()*2*reach-reach,y+rnd()*2*reach-reach if World.clear(gx,gy,.3) and not (T.white and T.white(gx,gy)) then break end end end
      local ix,iy=walk(gx,gy)
      G.update(step,ix,iy)
      if i%90==0 then G.face(h,m.x,m.y) G.attack() end
      if m.dead or m.gone then break end
      -- A wyrm that sleeps, listens or fights in its place is not stuck. It is stuck when it has a target and does nothing.
      if (m.x-lx)^2+(m.y-ly)^2>.5 or not m.target or m.wind or m.deed or m.hold or (m.stun or 0)>0 or (m.pose or 0)>0 or m.under then lx,ly,lt=m.x,m.y,0 else lt=lt+step longest=max(longest,lt) end
      if m.deed and m.deed~=last then deeds,last=deeds+1,m.deed end
      if not m.under and not m.wyrm.mode and not World.free(m.x,m.y) then wall=wall+step walls=max(walls,wall) else wall=0 end
      if not World.clear(h.x,h.y,.18) then held=held+1 end
      if h.y>=LAND and not World.together(h.x,h.y,x,y) then put(near(x,y)) end
    end
    check(name_..' lives through 10 minutes',not m.dead and not m.gone)
    check(name_..' fights',deeds>=40,deeds) check(name_..' does not get stuck',longest<6,longest) check(name_..' leaves a wall at once',walls<.8,walls) check('the hero never stands in a wall beside '..name_,held==0,held)
    return longest
  end
  local most=0
  for phase=1,3 do most=max(most,play('Orm in phase '..phase,'orm',c.x,c.y,10,{phase=phase})) end
  G.clock=720
  for i,b in ipairs(lists.rime_wyrm) do most=max(most,play('the Rime Wyrm '..i,'rime_wyrm',b.x,b.y,8)) end
  for i,b in ipairs(lists.blind_wyrm) do most=max(most,play('the Blind Wyrm '..i,'blind_wyrm',b.x,b.y,8)) end
  most=max(most,play('the Gloam Wyrm in the cave','gloam_wyrm',q.gloam[1],q.gloam[2],9))
  for l=1,5 do local v=cave.levels[l] local x,y=near((v.ux+(v.dx or v.ux))/2,(v.uy+(v.dy or v.uy))/2) most=max(most,play('a Rime Wyrm in level '..l,'rime_wyrm',floor(x),floor(y),9)) end
  -- On the land, the Gloam Wyrm fights at night, and shades walk beside it.
  for i,b in ipairs(lists.gloam_wyrm) do G.clock=22*60 most=max(most,play('the Gloam Wyrm '..i,'gloam_wyrm',b.x,b.y,8)) end
  G.clock=720
  print(('wyrms: 18 fights of 10 minutes, the longest rest without a step is %.1f s'):format(most))

  -- The set, the talk, the map and the sea ----------------------------------------------------------------------------------------------
  new()
  do
    local function breath() h.hp=h.max h.roll=0 return G.hurt(h,100,nil,{breath=true}) end
    h.gear.shield,h.gear.weapon=nil,nil
    for slot in pairs{body=1,head=1,hands=1,legs=1,feet=1,cloak=1} do h.gear[slot]=nil end G.recalc() h.max=1e4
    local pieces={body='wyrmscale_plate',head='wyrmscale_helm',hands='wyrmscale_gauntlets',legs='wyrmscale_greaves'}
    for slot,id in pairs(pieces) do local def=X.items[id] check('the piece '..id,def and def.slot==slot) h.gear[slot]=G.item(id) end
    G.recalc() h.max=1e4 local four=breath() local plain=(function() h.hp=h.max return G.hurt(h,100,nil,{}) end)()
    check('4 pieces hold back 40 percent of a breath',abs(four/plain-.6)<.02,four/plain)
    h.gear.legs=nil G.recalc() h.max=1e4 four=breath() plain=(function() h.hp=h.max return G.hurt(h,100,nil,{}) end)() check('3 pieces hold back 15 percent',abs(four/plain-.85)<.02,four/plain)
    -- The breath of each wyrm and of each dragon is a breath for this rule.
    local n=0 for id,cr in pairs(X.creatures) do for _,row in ipairs(cr.deeds or {}) do if row.mouth then n=n+1 end end end check('breaths in the game',n>=6,n)
  end
  local people={} for _,p in ipairs(P.people) do if p.role=='wyrm_hunter' then people[#people+1]=p end end
  check('two hunters',#people==2)
  for i,p in ipairs(people) do
    clean() h.flags.wyrms_met=nil put(near(p.x+1,p.y+1)) G.clock=720
    local m={npc=p,name=p.name,x=p.x,y=p.y} local said G.open=function(n,o) if n=='say' then said=o end end
    M.do_.talk{mob=m,x=p.x,y=p.y} check('the talk of hunter '..i,said and #said.text>=4 and said.who==p.name)
    for _,line in ipairs(said.text) do check('a line of hunter '..i,#line<330 and not line:find('nil'),line) end
    local id=p.x<260 and 'rime_wyrm' or 'blind_wyrm'
    check('the sign of the day',h.flags['wyrms_day_'..id]==L.day())
  end
  G.open=function() end
  check('the Sea Serpent has the long body',X.creatures.sea_serpent.look=='sea_wyrm' and (function() clean() local m for _,s in ipairs(P.spawns) do if s.k=='sea_serpent' and s.y<LAND then put(s.x,s.y) m=G.spawn('sea_serpent',s.x+.5,s.y+.5) break end end return m and m.wyrm and m.boat end)())
  G.hurt=real
  clean()
end
