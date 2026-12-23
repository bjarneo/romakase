-- The life of the elves: talk by the level of the favour, the doors of their homes, the way home at night, the guards who walk between
-- the trees, and what follows a felled linden or a blow.
--   A.talk(m)          The hero talks to the elf m. Return true.        A.near(h)   True on the isle Alvey.
--   A.way(x,y,u,v)     The way on foot between two places as a list of points, or nil.
--   A.walk(m,list,fn)  The person m walks along the list, and fn(m) runs at its end.
--   A.offend(m)        A blow against an elf. A quarrel lasts for a minute and lowers the favour one time.
return function(A,G,kit)
  local X,World,D,P,Sky=require 'data',require 'world',require 'defs',require 'places',require 'sky'
  local floor,min,max,abs,sqrt,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.random
  local W,LAND=D.W,D.LAND
  local Isle,F,words=require 'more.alvey',A.favour,A.words
  local isle,spots=P.alvey,P.elves
  local face,speak,pick=kit.face,kit.speak,kit.pick
  local GOLD,GOOD,BAD='ffda48','9ae05a','ff6a7a'
  local L={}
  A.people=L
  local function dist2(a,b,x,y) return (a-x)^2+(b-y)^2 end
  local function deny(s) G.say(s,BAD) G.sound('deny') return false end
  A.deny=deny
  function A.near(h) return h.y<LAND and dist2(h.x,h.y,52,52)<48*48 end
  function A.elf(m) return Isle.rules and m.npc and m.npc.role and m.npc.role:sub(1,4)=='elf_' end
  -- Give an item. A full pack drops it at the feet, and it stays there for a long time.
  function A.gift(id,n,o)
    local h,it=G.hero,G.item(id,n,o)
    if G.add(it) then return end
    local x,y=G.place(h.x+.6,h.y+.6)
    G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),name=G.itemName(it),items={it},t=9999,age=9,icon=X.items[id].icon}
    G.say('Your pack is full. The '..X.items[id].name..' lies at your feet.',BAD)
  end

  -- Ways --------------------------------------------------------------------------------------
  -- A search over the open tiles of the isle. It runs only when a person starts to walk.
  local steps={{1,0,1},{-1,0,1},{0,1,1},{0,-1,1},{1,1,1.4},{-1,1,1.4},{1,-1,1.4},{-1,-1,1.4}}
  function A.way(x0,y0,x1,y1)
    local a,b,u,v=floor(x0),floor(y0),floor(x1),floor(y1)
    if a==u and b==v then return {{x1,y1}} end
    local free=World.free
    -- The search starts at the goal, so each tile knows the next one.
    local next_,l,k={[v*W+u]=0},{v*W+u},1
    local goal=b*W+a
    while l[k] and not next_[goal] and k<9000 do
      local i=l[k] k=k+1
      local x,y=i%W,floor(i/W)
      for n=1,8 do
        local s=steps[n]
        local p,q=x+s[1],y+s[2]
        local j=q*W+p
        if not next_[j] and (j==goal or free(p,q)) and (n<5 or free(x+s[1],y) and free(x,y+s[2])) then next_[j]=i l[#l+1]=j end
      end
    end
    if not next_[goal] then return end
    local r,i={},goal
    while next_[i]~=0 do i=next_[i] r[#r+1]={i%W+.5,floor(i/W)+.5} end
    r[#r]={x1,y1}
    return r
  end
  local walkers={}
  function A.walk(m,list,fn) m.elflist,m.elfstep,m.elfstuck,m.elfdone=list,1,0,fn walkers[m]=true end
  function A.halt(m) m.elflist,m.elfdone=nil,nil walkers[m]=nil end
  local function lead(dt)
    for m in pairs(walkers) do
      local q=m.elflist and m.elflist[m.elfstep]
      if not q or m.dead or m.gone or m.target or m.road or m.sat then m.elflist=nil walkers[m]=nil
      elseif (m.elfwait or 0)>0 then m.elfwait=m.elfwait-dt m.ai,m.wx=2,nil
      else
        m.ai,m.wx,m.wy,m.hx,m.hy=2,q[1],q[2],m.x,m.y
        local d=dist2(m.x,m.y,q[1],q[2])
        m.elfstuck=m.elflast and abs(m.elflast-d)<.0004 and m.elfstuck+dt or max(0,m.elfstuck-dt) m.elflast=d
        if d<.4 or m.elfstuck>2.5 then
          if m.elfstuck>2.5 then m.x,m.y=q[1],q[2] m.z=World.z(m.x,m.y) end
          m.elfstep,m.elfstuck,m.elflast=m.elfstep+1,0,nil
          if m.elfstep>#m.elflist then
            local fn=m.elfdone
            m.elflist,m.elfdone,m.wx=nil,nil,nil walkers[m]=nil
            m.hx,m.hy=m.x,m.y
            if fn then fn(m) end
          end
        end
      end
    end
  end

  -- Doors -------------------------------------------------------------------------------------
  -- The homes open for a friend, and the house in the north-west opens for the kin.
  local homes={}
  for b,r in ipairs(P.buildings) do if r.town==isle.town and r.kind=='home' then homes[#homes+1]={b=b,r=r,x=r.dx,y=r.dy,ox=r.ox,oy=r.oy,cx=floor(r.cx),cy=floor(r.cy),need=spots and floor(r.cx)+1==spots.house.x and floor(r.cy)-1==spots.house.y and F.KIN or F.FRIEND} end end
  L.homes=homes
  function L.doors()
    local lv,h=F.level(),G.hero
    local inside=World.build[World.at(h.x,h.y)]
    for _,q in ipairs(homes) do
      -- No door closes behind the hero.
      local shut=lv<q.need and inside~=q.b and not (floor(h.x)==q.x and floor(h.y)==q.y)
      if shut~=(World.name(q.y*W+q.x)=='leafdoor') then World.set(q.x,q.y,shut and 'leafdoor' or nil) G.focusT,G.flow=0,nil end
    end
  end
  local function homeOf(x,y) for _,q in ipairs(homes) do if q.x==x and q.y==y then return q end end end
  local knocks={'Nobody opens. A curtain moves.','A voice says: "We do not know you yet."','You hear steps, and then you hear no steps.','A small voice says: "Nobody is at home." It giggles.'}
  function L.knock(f)
    local q=homeOf(f.tx,f.ty)
    G.sound('hit',G.hero,.35)
    if q and q.need==F.KIN then G.say('The house is empty, and it is swept. It waits for a new kin of the elves.','c8d8e8') return end
    G.say(pick(knocks),'c8d8e8')
    if not G.hero.flags.elves_t_door then G.hero.flags.elves_t_door=true G.say('The homes of the elves open for a friend.','c8d8e8') end
  end

  -- Hours -------------------------------------------------------------------------------------
  -- Who sleeps where: the middle of the house and the place beside it.
  local live={['Sorrel Fernhand']={30,63,-1,0},['Fennel Fernhand']={30,63,0,1},['Pip Rushlight']={42,79,0,1},['Wren Rushlight']={42,79,-1,0},['Ash Longstep']={34,41,0,1},['Hazel Threadlight']={66,27,1,0},['Caro Rill']={80,46,0,1}}
  L.live=live
  local rows={}
  for _,p in ipairs(P.people) do
    local q=p.town==isle.town and live[p.name]
    if q then for _,o in ipairs(homes) do if o.cx==q[1] and o.cy==q[2] then rows[#rows+1]={p=p,home=o,x=q[1]+q[3]+.5,y=q[2]+q[4]+.5} end end end
  end
  L.rows=rows
  local function hour() return Sky.solar(G.clock) end
  function L.asleep() local s=hour() return s>23.6 or s<5 end
  local function put(m,x,y) m.x,m.y,m.wx=x,y,nil m.z=World.z(x,y) m.hx,m.hy=x,y m.elflist=nil walkers[m]=nil end
  local function seen(x,y) local h=G.hero return dist2(h.x,h.y,x,y)<200 end
  local function show(m,name,other,time) local l=type(m.look)=='table' and m.look.acts G.act(m,l and l[name] and name or other,time) end
  L.show=show
  local bedT=0
  local function nights(dt)
    bedT=bedT-dt
    if bedT>0 then return end
    bedT=.6
    local late=L.asleep()
    for _,r in ipairs(rows) do
      local m=G.live[r.p]
      if m and not m.dead and not m.target and not m.sat and not m.road then
        if late and not m.abed then
          local fresh=not m.elfup
          -- Who is out of sight is in bed at once.
          if fresh or not seen(m.x,m.y) then put(m,r.x,r.y) m.abed=true
          elseif not m.elflist then
            local list=A.way(m.x,m.y,r.home.ox+.5,r.home.oy+.5)
            if list then A.walk(m,list,function(e) put(e,r.x,r.y) e.abed=true end) else put(m,r.x,r.y) m.abed=true end
            -- One search in a frame is enough. The next person goes a moment later.
            bedT=.1 break
          end
        elseif not late and m.abed then
          m.abed,m.hold=nil,nil
          put(m,r.home.ox+.5,r.home.oy+.5)
          if seen(m.x,m.y) or seen(r.p.x,r.p.y) then local list=A.way(m.x,m.y,r.p.x+.5,r.p.y+.5) if list then A.walk(m,list,function(e) e.hx,e.hy=r.p.x,r.p.y end) end else put(m,r.p.x,r.p.y) end
        end
        if m.abed then
          m.ai,m.wx=3,nil
          m.napT=(m.napT or 0)-.6
          if m.napT<=0 then m.napT=6 face(m,m.x+.7,m.y+.7) show(m,'sit','kneel',6.4) if seen(m.x,m.y) and rnd()<.4 then speak(m,'Zzz.') end end
        end
        m.elfup=true
      end
    end
  end

  -- The guards walk between the trees. Larke stays on the ring, and Alder goes around the town.
  local ring={}
  for k=0,7 do local a=k*math.pi/4+.3 ring[k+1]={x=isle.lake.x+math.cos(a)*11.7,y=isle.lake.y+math.sin(a)*11.7} end
  local rounds={['Larke Greave']=ring,['Alder Greave']=spots and spots.patrol or ring}
  local beatT=0
  local function rounds_(dt)
    beatT=beatT-dt
    if beatT>0 then return end
    beatT=.7
    for _,m in ipairs(G.mobs) do
      local r=m.npc and m.npc.town==isle.town and rounds[m.npc.name]
      if r and not m.dead and not m.target and not m.elflist and (m.ai or 0)<1.4 then
        local near,at=1e9
        if not m.beat then for i,q in ipairs(r) do local d=dist2(m.x,m.y,q.x,q.y) if d<near then near,at=d,i end end m.beat=at end
        m.beat=m.beat%#r+1
        local q=r[m.beat]
        local list=A.way(m.x,m.y,floor(q.x)+.5,floor(q.y)+.5)
        if list then A.walk(m,list,function(e) e.ai=4+rnd()*3 show(e,'look','look',2) end) else m.x,m.y=q.x,q.y m.z=World.z(q.x,q.y) end
      end
    end
  end
  -- The keepers work when nobody talks to them.
  local work={elf_smith='gather',elf_bowyer='gather',elf_weaver='gather',elf_herbalist='gather',elf_scholar='read',elf_innkeeper='gather',elf_gardener='gather',elf_child='dance',elf_elder='sit',elf_singer='sing'}
  local workT=2
  local function works(dt)
    workT=workT-dt
    if workT>0 then return end
    workT=2.4
    local h=G.hero
    for _,m in ipairs(G.mobs) do
      local id=m.npc and work[m.npc.role]
      if id and A.elf(m) and not m.sat and not m.road and not m.elflist and not m.abed and not m.target and not m.wx and (m.pose or 0)<=0 and rnd()<.4 and dist2(m.x,m.y,h.x,h.y)<300 and dist2(m.x,m.y,h.x,h.y)>5 then show(m,id,'look',2.2) end
    end
  end

  -- Talk --------------------------------------------------------------------------------------
  function L.line(m)
    local q,lv=words.people[m.npc.name],F.level()
    if not q then return pick(X.talk[m.npc.role] or X.talk.folk) end
    if G.night() and q.night and rnd()<.34 then return pick(q.night) end
    if q.west and (G.hero.flags.elves_n_light or G.hero.flags.elves_n_saplings) and rnd()<.25 then return q.west end
    -- The newest level speaks most of the time, and no line comes twice in a row.
    local k=lv
    while k>1 and rnd()<.42 do k=k-1 end
    local l=q[k]
    local s=pick(l)
    if s==m.lastLine then s=pick(q[max(1,k-1)]) end
    m.lastLine=s
    return s
  end
  function A.talk(m)
    local r,h=m.npc.role,G.hero
    if (m.wrath or 0)>G.time then speak(m,pick{'Go away.','Put that down first.','I have nothing to say to you.'}) return true end
    if A.jobs and A.jobs.talk(m) then return true end
    if r=='elf_elder' then return Isle.trust(m) end
    if r=='elf_stable' and A.foal and A.foal.talk(m) then return true end
    if A.goods.shops[r] and G.live[m.npc]==m and m.npc.town==isle.town and World.build[World.at(m.x,m.y)]>0 and m.npc.name~='Hazel Threadlight' then
      G.open('elfshop',{mob=m,role=r}) speak(m,L.line(m)) return true
    end
    speak(m,L.line(m))
    if r=='elf_singer' then show(m,'sing','cheer',2) elseif r=='elf_child' then show(m,'laugh','cheer',1.4) end
    return true
  end
  for role in pairs{elf_smith=1,elf_bowyer=1,elf_weaver=1,elf_herbalist=1,elf_scholar=1,elf_innkeeper=1,elf_stable=1,elf_guard=1,elf_child=1,elf_singer=1,elf_gardener=1,elf_hunter=1} do Isle.people[role]=A.talk end
  Isle.people.elf_elder=A.talk

  -- The elder opens the arch for a guest. An old save keeps its open arch.
  local old=Isle.trust
  function Isle.trust(m)
    local h,f=G.hero,G.hero.flags
    local e=words.elder
    if not f.elves_elder and not f.alvey_arch then
      G.open('say',{who=m.name,text=e.first,done=function()
        if f.elves_elder then return end
        f.elves_elder=true
        if G.count('star_vial')==0 then A.gift('star_vial',1,{full=true}) G.say('The elder gives you a Star Vial.',GOLD) end
        h.fame,h.honour=h.fame+25,h.honour+10
        G.sound('rank')
      end}) return true
    end
    if not f.alvey_arch then
      if F.level()<F.GUEST then speak(m,pick(e.wait)) return true end
      G.open('say',{who=m.name,text=e.guest,done=function()
        if f.alvey_arch then return end
        f.alvey_arch=true
        h.arches[isle.arch.n]=true
        G.say('The Alvey Arch now knows you.',GOLD) G.sound('rank')
      end}) return true
    end
    if F.level()>=F.FRIEND and not f.elves_door then
      G.open('say',{who=m.name,text=e.door,done=function() if not f.elves_door then f.elves_door=true h.fame=h.fame+15 end end}) return true
    end
    -- The vial, the charm and the places of the isle belong to the pack alvey.
    if G.count('star_vial')==0 or not f.alvey_charm and rnd()<.6 or not f.alvey_charm and Isle.rules and not select(2,Isle.rules.seen()) then return old(m) end
    speak(m,L.line(m)) return true
  end
  -- The map shows the elder only while she has something to give.
  function Isle.wants(h) return not h.flags.alvey_arch and (not h.flags.elves_elder or F.level()>=F.GUEST) end

  function L.mood()
    local g=words.greet[F.level()]
    local to=Isle.words.greet
    to.other,to.elf_guard,to.elf_child=g.other,g.elf_guard,g.elf_child
    -- The other roles greet like everybody else, except the messenger and the elder.
    to.elf_singer,to.elf_gardener,to.elf_hunter,to.elf_ferry=nil,nil,nil,nil
  end

  -- Wrong acts --------------------------------------------------------------------------------
  G.on('fell',function(thing,x,y)
    if (thing.name=='linden' or thing.name=='younglinden') and A.near{x=x,y=y} then
      G.addRep('elf',-3,'A linden of the elves falls. They hear it in the whole town.')
      for _,m in ipairs(G.mobs) do if A.elf(m) and dist2(m.x,m.y,x,y)<120 then face(m,x,y) speak(m,pick{'What have you done?','That tree had a name.','Stop. Please.'}) break end end
    end
  end)
  local axe,axeT=-99,-99        -- The last press on a linden, and the time of the warning.
  function L.chop(f,chop)
    local t=f.thing
    if not (t and (t.name=='linden' or t.name=='younglinden') and A.near{x=f.x,y=f.y}) then return chop(f) end
    local held=G.time-axe<.3
    axe=G.time
    if G.time-axeT<25 and not (held and L.warned) then L.warned=nil return chop(f) end
    if held then return end
    axeT,L.warned=G.time,true
    G.say('The elves love each linden. Press again to cut it. Your favour falls.',BAD) G.sound('deny')
  end
  local QUARREL=60
  function A.offend(m)
    local h=G.hero
    m.wrath=G.time+20
    if (L.quarrelT or -1)<G.time then L.quarrelT,L.blows=G.time+QUARREL,0 G.addRep('elf',-5,'You strike at an elf. The town turns quiet.') end
    L.blows=L.blows+1
    A.halt(m) face(m,h.x,h.y) show(m,'flinch','flinch',.5) m.ai=3 m.wx=nil
    speak(m,pick{'Stop.','Are you out of your mind?','I had better guests.'})
    if L.blows<3 then return end
    -- After the third blow the guards bring the hero to the boat.
    L.blows=0
    G.fade=1
    G.travel(isle.pier.x+.5,isle.pier.y+.5,true)
    G.say('The guards take your arms and walk you to the pier. They say nothing at all.',BAD) G.sound('deny')
  end
  -- No blade and no arrow of the hero hurts an elf, but the elves see each try. A blow in a fight does not count.
  local function peaceful() local h=G.hero for _,m in ipairs(G.mobs) do if not m.dead and not m.npc and (m.target==h or m.side~='calm' and kit.threat(m) and dist2(m.x,m.y,h.x,h.y)<49) then return false end end return true end
  local function facing(r,half)
    local h=G.hero
    local best,to
    for _,m in ipairs(G.mobs) do
      if A.elf(m) and not m.dead and not m.under then
        local dx,dy=m.x-h.x,m.y-h.y
        local d=sqrt(dx*dx+dy*dy)
        if d<r and d<(best or 99) and (d<.4 or (dx*h.fx+dy*h.fy)/d>half) and World.sight(h.x,h.y,m.x,m.y) then best,to=d,m end
      end
    end
    return to,best
  end
  G.on('swing',function(d) if A.near(G.hero) and peaceful() then local m=facing((d.reach or 1.5)-.2,.6) if m then A.offend(m) end end end)
  G.on('shoot',function(s) if s and not s.target and s.source==G.hero and A.near(G.hero) and peaceful() then local m,d=facing(9,.985) if m then s.elf,s.life=m,min(s.life,max(.02,(d-.3)/max(1,s.speed))) end end end)
  G.on('shot',function(s,hit) local m=s.elf if m and not hit and not m.dead and dist2(s.x,s.y,m.x,m.y)<2 then G.word(m,'Caught','d8ffe4') show(m,'raise','raise',.5) A.offend(m) end end)
  -- The old beasts of the isle are guests of the elves too.
  local dear={unicorn=true,fox_nine=true,gryphon=true,water_horse=true,snared_stag=true}
  G.on('kill',function(m,_,mine) if mine and m.mob and dear[m.mob] and not m.pet and A.near(m) then G.addRep('elf',-8,'The elves knew this beast by its name.') end end)

  -- The clock ---------------------------------------------------------------------------------
  local away=true
  G.on('update',function(dt)
    if not A.near(G.hero) then away=true return end
    if away then away=false L.doors() L.mood() end
    lead(dt) nights(dt) rounds_(dt) works(dt)
  end)
  G.on('rep',function(key) if key=='elf' then L.doors() L.mood() end end)
  local function clear() walkers={} away=true L.quarrelT,L.blows=nil,0 axe,axeT=-99,-99 L.doors() L.mood() end
  G.on('new',clear) G.on('load',clear)
  A.onDeeds[#A.onDeeds+1]=function(M,o)
    o.labels.elves_door='Knock'
    M.do_.elves_door=L.knock
    local chop=M.do_.chop
    M.do_.chop=function(f) return L.chop(f,chop) end
  end
end
