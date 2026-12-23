-- The seven jobs of the elves. They pay in Linden Leaves, and each one comes back after a time, except the five lindens.
-- hero.flags holds the state of a job: elves_j_ID is 1 for a job that runs and 2 for one that waits for its reward, elves_c_ID is a count,
-- elves_d_ID is the day on which the job comes back, and elves_n_ID tells how often the hero did it.
--   J.state(q)     'level', 'later', 'done', 'open', 'runs' or 'ready', and a number for the first two.
--   J.accept(q)    Start a job.   J.pay(q,m)   End it.   J.goals(list)   Add its marks to the map.   J.note(q)   What to do now.
return function(A,G,kit)
  local X,World,D,P,Sky=require 'data',require 'world',require 'defs',require 'places',require 'sky'
  local floor,min,max,abs,sqrt,sin,pi,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.pi,math.random
  local W=D.W
  local F,words,spots,isle=A.favour,A.words,P.elves,P.alvey
  local face,speak,pick,walk,dist=kit.face,kit.speak,kit.pick,kit.walk,kit.dist
  local GOLD,GOOD,BAD,BLUE='ffda48','9ae05a','ff6a7a','9ad0ff'
  local deny=A.deny
  local J={}
  A.jobs=J
  local function dist2(a,b,x,y) return (a-x)^2+(b-y)^2 end
  local function day() return floor(G.clock/G.DAY) end
  -- The names of the flags are strings that exist already, because frame code reads them.
  J.list={
    {id='page',who='Linnet Rill',need=1,pay=8,days=2},{id='child',who='Pip Rushlight',need=1,pay=5,days=1},{id='riddle',who='Quillon Moss',need=1,pay=7,days=2},{id='saplings',who='Sorrel Fernhand',need=1,pay=12},
    {id='stag',who='Ash Longstep',need=2,pay=10,days=3},{id='light',who='Larke Greave',need=2,pay=12,days=3},{id='beetles',who='Alder Greave',need=2,pay=14,days=2,n=5}}
  local by,giver={},{}
  for _,q in ipairs(J.list) do
    q.name=words.jobs[q.id].name
    q.run,q.count,q.back,q.times='elves_j_'..q.id,'elves_c_'..q.id,'elves_d_'..q.id,'elves_n_'..q.id
    by[q.id],giver[q.who]=q,q
  end
  J.by=by
  local function flags() return G.hero.flags end
  local function runs(id) return flags()[by[id].run]==1 end
  local function count(id) return flags()[by[id].count] or 0 end
  J.runs,J.count=runs,count
  function J.state(q)
    local f=flags()
    if f[q.run]==2 then return 'ready' elseif f[q.run]==1 then return 'runs' end
    if not q.days and f[q.times] then return 'done' end
    if (f[q.back] or 0)>day() then return 'later',f[q.back]-day() end
    if F.level()<q.need then return 'level',q.need end
    return 'open'
  end
  local start,finish={},{}
  function J.accept(q)
    if J.state(q)~='open' then return false end
    local f=flags()
    f[q.run],f[q.count]=1,0
    if start[q.id] then start[q.id](q) end
    G.say('New job: '..q.name..'.',GOLD) G.sound('rank')
    G.tell('elves_job',q,'start')
    return true
  end
  function J.ready(id)
    local f=flags()
    if f[by[id].run]~=1 then return end
    f[by[id].run]=2
    local t=words.jobs[id].ready
    if t~='' then G.say(t,GOLD) end
    G.sound('rank')
  end
  function J.pay(q,m)
    local h,f=G.hero,flags()
    if f[q.run]~=2 then return end
    local n=q.pay
    if q.id=='beetles' then n=max(4,n-2*(f.elves_trees or 0)) end
    f[q.run],f[q.back],f[q.times]=nil,q.days and day()+q.days or nil,(f[q.times] or 0)+1
    if finish[q.id] then finish[q.id](q) end
    f[q.count]=nil
    h.fame,h.honour,h.done,h.dirty=h.fame+8,h.honour+8,h.done+1,true
    F.pay(n,'Job done: '..q.name..'.')
    G.sound('triumph')
    G.tell('elves_job',q,'done')
    if not f.elves_t_leaf then f.elves_t_leaf=true G.say('The shops of Lindenhall take leaves. Each leaf that you spend raises your favour.','c8d8e8') end
  end
  function J.drop(q)
    local f=flags()
    if f[q.run]~=1 then return end
    if q.id=='saplings' then deny('The saplings trust you. You keep this job.') return end
    f[q.run],f[q.count]=nil,nil
    if finish[q.id] then finish[q.id](q) end
    G.say('You give the job back.') G.sound('move')
  end
  -- The talk of a giver. Return true when the talk belongs to a job.
  local ASK=60                       -- Seconds until a person asks again.
  function J.offer(q,who)
    G.open('say',{who=who or q.who,text=words.jobs[q.id].ask,yes='I do it',ask=function() J.accept(q) if q.id=='riddle' then J.askRiddle(q) end end})
  end
  function J.talk(m)
    local q=giver[m.npc.name]
    if not q then return false end
    local s=J.state(q)
    if s=='ready' then G.open('say',{who=m.name,text=words.jobs[q.id].thanks,done=function() J.pay(q,m) end}) return true end
    -- After a no, the person talks about other things for a time, and the scholar shows his goods.
    if s=='open' then
      if (m.askT or -99)>G.time-ASK then return false end
      m.askT=G.time J.offer(q,m.name) return true
    end
    if s=='runs' and q.id=='riddle' then G.open('elfanswer',{mob=m,role=m.npc.role}) return true end
    -- A full pack drops the saplings, and a journey leaves them behind. Nobody can give this job back, so Sorrel has more of them.
    if s=='runs' and q.id=='saplings' then
      local n=5-count 'saplings'-G.count 'sapling'
      if n>0 then speak(m,n==1 and 'You lost one? Here is another.' or 'You lost '..n..'? Here are others.') A.gift('sapling',n) return true end
    end
    if s=='runs' and (m.jobT or -99)<G.time-20 then m.jobT=G.time speak(m,J.short(q)) return q.id~='riddle' and not A.goods.shops[m.npc.role] end
    return false
  end
  function J.short(q)
    local n=count(q.id)
    if q.id=='saplings' then return n..' of 5 stand. The beds wait at the edge of the wood.' elseif q.id=='beetles' then return n..' of 5 beetles. I count from here.'
    elseif q.id=='light' then return n==0 and 'The pool gives its light only at night.' or n..' of 4 lamps burn. Go on.' elseif q.id=='stag' then return 'Slow feet. It lies in the west wood.'
    elseif q.id=='child' then return 'Did you look low? She likes low places.' end
    return 'Did you see my page? It likes the wind.'
  end
  function J.note(q)
    local w,f=words.jobs[q.id],flags()
    if f[q.run]==2 then return w.ready~='' and w.ready or 'Go back to '..q.who..'.' end
    if q.id=='riddle' then return f[q.run] and w.text..J.riddle()[1] or 'Quillon Moss asks a riddle, and you bring him the answer as a thing.' end
    local n=count(q.id)
    if q.id=='saplings' then return w.text..(f[q.run] and ' You planted '..n..'.' or '') elseif q.id=='beetles' then return w.text..(f[q.run] and ' You have '..n..'.' or '')
    elseif q.id=='light' then return w.text..(f[q.run] and ' '..n..' of 4 burn.' or '') elseif q.id=='stag' then return w.text..(f[q.run] and n>0 and ' '..n..' of 3 roots are cut.' or '') end
    return w.text
  end

  -- The third verse ------------------------------------------------------------------------------
  -- The page lies on the ground, and it flies to another place when somebody comes close without care.
  local TIRED=6
  J.page=nil
  local function land(k) local q=spots.pages[k] J.page.k,J.page.x,J.page.y,J.page.t,J.page.air=k,q.x+.5,q.y+.5,0,0 J.page.z=World.z(J.page.x,J.page.y) end
  function start.page() flags().elves_page=1+rnd(#spots.pages-1) J.page=nil end
  local function page(dt)
    if not runs 'page' then J.page=nil return end
    local h=G.hero
    local p=J.page
    if not p then J.page={n=0} p=J.page land(max(1,min(#spots.pages,flags().elves_page or 1))) end
    p.t=p.t+dt
    if p.to then
      -- It flies in a bow and turns over in the wind.
      local u=min(1,p.t/p.time)
      local k=u*u*(3-2*u)
      p.x,p.y=p.x0+(p.x1-p.x0)*k,p.y0+(p.y1-p.y0)*k
      p.z=World.z(p.x,p.y) p.air=sin(u*pi)*34
      if rnd()<dt*8 then G.burst(p.x,p.y,p.z+p.air+4,1,250,240,200,.5,{up=4,life=.7,fall=10}) end
      if u>=1 then local k2=p.to p.to=nil land(k2) flags().elves_page=k2 end
      return
    end
    local d=sqrt(dist2(h.x,h.y,p.x,p.y))
    -- A tired page only trembles. A hero in the air is too high for it.
    if d<3.1 and not h.sneak and not h.wings and p.n<TIRED and not h.shade and p.t>.5 then
      local best,to=-1
      for k,q in ipairs(spots.pages) do if k~=p.k then
        local a,b=q.x+.5-h.x,q.y+.5-h.y
        local s=(a*(p.x-h.x)+b*(p.y-h.y))/max(1,sqrt(a*a+b*b))-abs(sqrt(dist2(q.x,q.y,p.x,p.y))-11)*.25+rnd()*1.6
        if s>best or not to then best,to=s,k end
      end end
      local q=spots.pages[to]
      p.n=p.n+1
      p.to,p.x0,p.y0,p.x1,p.y1,p.t=to,p.x,p.y,q.x+.5,q.y+.5,0
      p.time=max(1.2,sqrt(dist2(p.x,p.y,p.x1,p.y1))/7)
      G.sound('elves_page',p)
      if p.n==1 then G.say('The page flies off. Sneak to it, or chase it until it is tired.',BLUE) elseif p.n==TIRED then G.say('The page sinks lower. It is tired.',BLUE) end
    end
  end
  function J.catch()
    local p=J.page
    if not p or p.to then return end
    G.act(G.hero,'gather',.5) G.sound('pick') G.burst(p.x,p.y,p.z+6,10,250,240,200,1)
    A.gift('song_page',1)
    J.page=nil
    J.ready 'page'
  end
  function finish.page() G.take('song_page',99) J.page=nil end

  -- Five lindens ----------------------------------------------------------------------------------
  -- elves_bed_1 to elves_bed_5 hold the day on which the hero planted the bed. After two days a tree stands there.
  local GROW=2
  local bed={} for i=1,5 do bed[i]='elves_bed_'..i end
  function start.saplings() A.gift('sapling',5) end
  function finish.saplings() G.take('sapling',99) end
  local function put(x,y,name) if World.name(y*W+x)~=name and World.name(y*W+x)~='stump' then World.set(x,y,name) end end
  function J.beds()
    local f,t,h=flags(),day(),G.hero
    for i,q in ipairs(spots.beds) do
      local n=f[bed[i]]
      local name=not n and 'seedbed' or t-n<GROW and 'seedling' or 'younglinden'
      -- No tree grows below the feet of a body.
      if name~='younglinden' or dist2(q.x+.5,q.y+.5,h.x,h.y)>4 then put(q.x,q.y,name) end
    end
  end
  function J.plant(f)
    local h,fl=G.hero,flags()
    local i for k,q in ipairs(spots.beds) do if q.x==f.tx and q.y==f.ty then i=k end end
    if not i then return end
    if G.count('sapling')==0 then return deny(runs 'saplings' and 'You have no sapling.' or 'A bed for a tree. Sorrel Fernhand on the square knows more about it.') end
    G.act(h,'kneel',1.1)
    h.gather={t=.9,time=.9,still=true,fn=function()
      if fl[bed[i]] then return false end
      G.take('sapling',1)
      fl[bed[i]]=day() fl[by.saplings.count]=count 'saplings'+1
      J.beds()
      G.sound('dig') G.sound('elves_grow') G.burst(f.x,f.y,World.z(f.x,f.y)+6,16,150,220,110,1.4,{up=30})
      G.float(h,count 'saplings'..' of 5',GOOD)
      if count 'saplings'>=5 then J.ready 'saplings' end
      return false
    end}
  end

  -- The held stag -----------------------------------------------------------------------------------
  local CUTS=3
  function start.stag() J.beast=nil end
  local function snared(on) local q=spots.snare local name=on and 'snare' or nil if World.name(q.y*W+q.x)~=name then World.set(q.x,q.y,name) end end
  local calmT=0
  local function stag(dt)
    local h,q=G.hero,spots.snare
    local m=J.beast
    if m and (m.dead or m.gone) then m,J.beast=nil,nil end
    if not runs 'stag' then
      -- The free stag walks away and is gone when nobody looks.
      if m and m.freeT and (dist(m,h)>16 or G.time>m.freeT) then G.burst(m.x,m.y,m.z+14,20,226,234,255,1.8,{up=46}) m.gone=true for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end J.beast=nil end
      if not m or not m.freeT then snared(false) end
      return
    end
    snared(true)
    if not m then
      if dist2(h.x,h.y,q.x,q.y)>900 then return end
      m=G.spawn('snared_stag',q.x+.5-.35,q.y+.5-.75) m.trust,m.r=0,.2 J.beast=m
    end
    m.x,m.y,m.hx,m.hy,m.wx,m.root=q.x+.15,q.y-.25,m.x,m.y,nil,1
    m.ai=2
    local d=h.wings and 99 or dist(m,h)
    if d>9 then m.trust=max(0,m.trust-dt*.1) m.hold=nil if d<16 and rnd()<dt*.25 then G.act(m,'look',1.4) end return end
    local v=h.moving and not h.sneak and (h.mount and 2.5 or 1) or 0
    if h.gather then v=0 end
    m.trust=max(0,min(1,m.trust+(v>0 and -.5*v or d<5.5 and .27 or .1)*dt))
    face(m,h.x,h.y)
    -- It lies down when it is calm. In fear it rears and kicks at each body near it.
    local calm=m.trust>(m.serene and .3 or .62)
    if calm~=(m.serene or false) then
      m.serene=calm
      if calm then G.word(m,'Calm','c8f0a0') G.sound('elves_breath',m) if count 'stag'==0 then G.say('The stag lies calm. Cut a root now.',GOOD) end else G.word(m,'Afraid',BAD) end
    end
    m.hold=calm and 'kneel' or nil
    m.kickT=(m.kickT or 1)-dt
    if not calm and d<2.3 and m.kickT<=0 and v>0 then
      m.kickT=3.2
      G.act(m,'rear',1.5,.95) G.sound('elves_stag',m)
      G.mark('circle',m.x,m.y,{r=2.1,time=.95,dmg=9,kind='slam'})
    end
    calmT=calmT-dt
    if calmT<=0 then calmT=.8 if not calm and d<6 and v>0 then G.word(m,'...','d8ccc0') end end
  end
  function J.cut()
    local h,m=G.hero,J.beast
    if not m or not runs 'stag' then return end
    if not m.serene then return deny('It is afraid. Stand still, or sneak, until it lies down.') end
    h.gather={t=1.1,time=1.1,still=true,fn=function()
      if not m.serene or m.dead then return false end
      local n=count 'stag'+1
      flags()[by.stag.count]=n
      G.sound('elves_snap',m) G.burst(m.x,m.y,m.z+8,16,150,90,190,2,{up=30}) G.word(h,n..' of '..CUTS,GOOD)
      if n>=CUTS then
        m.freeT,m.hold,m.serene=G.time+9,nil,nil
        snared(false)
        G.act(m,'roar',1.1) G.sound('elves_stag',m) m.root=0
        G.burst(m.x,m.y,m.z+16,28,226,234,255,2.4,{up=60})
        m.wx,m.wy,m.ai,m.run=m.x+12,m.y-12,9,true
        J.ready 'stag'
      else m.trust=.12 end
      return false
    end}
  end

  -- Light for the west path ------------------------------------------------------------------------
  -- The hero carries a light in his hand. It is the lamp of the Lantern spell, so the rule of light knows it.
  local lampFlag={} for i=1,4 do lampFlag[i]='elves_lamp_'..i end
  J.carry=nil
  function start.light() for i=1,4 do flags()[lampFlag[i]]=nil end J.lamps() end
  function J.lamps()
    local f=flags()
    for i,q in ipairs(spots.lamps) do put(q.x,q.y,(f[lampFlag[i]] and (f[by.light.run] or G.night())) and 'watchlamp_lit' or 'watchlamp') end
  end
  function J.take()
    if J.carry then return end
    if not G.night() then return deny('The pool gives its light only at night.') end
    J.carry=true
    G.act(G.hero,'raise',.8) G.sound('elves_light') G.burst(isle.pool.x,isle.pool.y,World.z(isle.pool.x,isle.pool.y)+8,22,150,205,255,1.8,{up=50})
    G.say('You hold a light of the pool. A blow or a roll puts it out.',BLUE)
  end
  function J.lose(why)
    if not J.carry then return end
    J.carry=nil
    local h=G.hero
    G.sound('flame_snuff') G.burst(h.x,h.y,h.z+18,14,140,170,200,1.2,{up=30,life=.9,fall=-8})
    if why then G.say(why,BAD) end
  end
  function J.lamp(f)
    local fl,i=flags() for k,q in ipairs(spots.lamps) do if q.x==f.tx and q.y==f.ty then i=k end end
    if not i then return end
    if f.thing and f.thing.name=='watchlamp_lit' then
      if J.carry or not runs 'light' then G.say('The lamp burns with a quiet light.',BLUE) return end
      if not G.night() then return deny('By day the light does not leave the lamp.') end
      J.carry=true G.sound('elves_light') G.say('The lamp gives you its light.',BLUE) return
    end
    if not J.carry then return deny(runs 'light' and 'The lamp is cold. Bring a light from the Star Pool at night.' or 'The lamp is cold. Larke Greave on the ring street knows more about it.') end
    fl[lampFlag[i]]=true fl[by.light.count]=count 'light'+1
    J.lamps()
    G.act(G.hero,'raise',.7) G.sound('elves_light') G.burst(f.x,f.y,World.z(f.x,f.y)+30,26,255,224,140,2.2,{up=44})
    G.word(G.hero,count 'light'..' of 4',GOLD)
    if count 'light'>=4 then J.carry=nil J.ready 'light' end
  end
  local function light(dt)
    local h=G.hero
    if not J.carry then return end
    if not runs 'light' or h.shade then J.carry=nil return end
    if h.rollX then J.lose('The light goes out in the roll. A burning lamp or the pool gives a new one.') return end
    if h.wings then J.lose('The wind of the flight blows out your light. Walk with it.') return end
    if h.boat or h.y>=D.LAND or not A.near(h) then J.lose('The light stays on the isle.') return end
    if not G.night() then J.lose('The sun is up, and the light fades.') return end
    -- A short time keeps the lamp on until the next frame.
    if (h.lamp or 0)<.4 then h.lamp=.4 end
  end
  G.on('hit',function(_,amount) if J.carry and (amount or 0)>0 then J.lose('The blow puts out your light. A burning lamp or the pool gives a new one.') end end)

  -- The one who hides --------------------------------------------------------------------------------
  local wren for _,p in ipairs(P.people) do if p.name=='Wren Rushlight' and p.town==isle.town then wren=p end end
  if wren then wren.on='elves_wren' G.gates.elves_wren=function() return not runs 'child' end end
  local shy
  function start.child()
    flags().elves_hide=1+(((flags().elves_hide or rnd(#spots.hides))+rnd(#spots.hides-2))%#spots.hides)
    local m=wren and G.live[wren]
    if m then G.drop(m) for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end end
  end
  local giggleT=2
  local function child(dt)
    local h,m=G.hero,J.kid
    if m and (m.gone or m.dead) then m,J.kid=nil,nil end
    if not runs 'child' then
      if m and dist(m,h)>14 then m.gone=true for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end J.kid=nil end
      return
    end
    local q=spots.hides[flags().elves_hide or 1] or spots.hides[1]
    if not m then
      if dist2(h.x,h.y,q.x,q.y)>700 then return end
      shy=shy or {role='elfhidden',look='elf_child',name='Wren Rushlight',title='a child of the town',town=isle.town}
      shy.x,shy.y=q.x+.5,q.y+.5
      m=G.person(shy) G.live[shy]=nil J.kid=m
    end
    m.ai,m.wx=2,nil
    m.x,m.y=q.x+.5,q.y+.5
    local d=dist(m,h)
    if (m.pose or 0)<=0 then face(m,m.x*2-h.x,m.y*2-h.y) A.people.show(m,'hide','kneel',5) end
    giggleT=giggleT-dt
    if giggleT<=0 and d<17 then
      giggleT=2.4+rnd()*2.6
      G.sound('elves_giggle',m,max(.35,1-d/22),.95+rnd()*.15,20)
      if d<5 then G.word(m,'Hihi','ffd0e0') end
    end
  end
  function J.found()
    local m=J.kid
    if not m or not runs 'child' then return end
    m.pose=0 face(m,G.hero.x,G.hero.y) A.people.show(m,'laugh','cheer',1.8)
    speak(m,pick{'You found me. That was a good place too.','Not fair. You have long legs.','I almost slept. Finally.'})
    G.sound('elves_giggle',m)
    J.ready 'child'
  end
  A.people.kidTalk=function() if runs 'child' then J.found() elseif J.kid then speak(J.kid,'I go home. After one more look at the swan.') end return true end
  require 'more.alvey'.people.elfhidden=A.people.kidTalk

  -- An answer to hold ---------------------------------------------------------------------------------
  function J.riddle() return words.riddles[(flags().elves_n_riddle or 0)%#words.riddles+1] end
  function J.askRiddle() local r=J.riddle() G.open('say',{who='Quillon Moss',text={r[1]}}) end
  function J.answer(id)
    local r,f=J.riddle(),flags()
    if not runs 'riddle' then return false end
    if id~=r[2] and not (r[2]=='iron' and id=='iron_ore') then
      f[by.riddle.count]=count 'riddle'+1
      G.sound('deny')
      G.open('say',{who='Quillon Moss',text={pick{'No. But it is a fine thing.','No. The table is not amused.','No. You are close. No, you are not.'},count 'riddle'>=2 and r[3] or 'Think of it again: '..r[1]}})
      return false
    end
    G.take(id,1)
    f[by.riddle.run]=2
    G.open('say',{who='Quillon Moss',text=words.jobs.riddle.thanks,done=function() J.pay(by.riddle) end})
    return true
  end

  -- Five beetles ----------------------------------------------------------------------------------------
  function start.beetles() flags().elves_trees=nil end
  function finish.beetles() flags().elves_trees=nil end
  G.on('kill',function(m,_,mine)
    if not mine or m.mob~='blight_beetle' or not runs 'beetles' then return end
    local n=count 'beetles'+1
    flags()[by.beetles.count]=n
    G.float(G.hero,n..' of '..by.beetles.n,GOOD)
    if n>=by.beetles.n then J.ready 'beetles' end
  end)
  G.on('elves_tree',function() if runs 'beetles' then flags().elves_trees=(flags().elves_trees or 0)+1 G.word(G.hero,'-2 leaves',BAD) end end)

  -- What the action button finds -----------------------------------------------------------------------------
  local fPage={kind='elves_page',label='Catch',x=0,y=0,name='Song Page'}
  local fKid={kind='elves_found',label='Found you',x=0,y=0}
  local fRoot={kind='elves_snare',label='Cut the root',x=spots.snare.x+.5,y=spots.snare.y+.5}
  local fLight={kind='elves_light',label='Take light',x=isle.pool.x,y=isle.pool.y}
  G.on('focus',function(h,offer)
    if h.shade or not A.near(h) then return end
    local p=J.page
    if p and not p.to then local d=sqrt(dist2(h.x,h.y,p.x,p.y)) if d<1.7 then fPage.x,fPage.y=p.x,p.y offer(d-1,p.x,p.y,fPage) end end
    if J.kid and runs 'child' then local d=dist(J.kid,h) if d<2 then fKid.x,fKid.y=J.kid.x,J.kid.y offer(d-1,J.kid.x,J.kid.y,fKid) end end
    -- The root comes before a tree beside it.
    if J.beast and runs 'stag' then local d=dist(J.beast,h) if d<2.4 then offer(d-1.6,fRoot.x,fRoot.y,fRoot) end end
    if runs 'light' and not J.carry and count 'light'<4 and G.night() then local d=sqrt(dist2(h.x,h.y,isle.pool.x,isle.pool.y)) if d<3 then offer(-2,isle.pool.x,isle.pool.y,fLight) end end
  end)

  -- The map ------------------------------------------------------------------------------------------------------
  local people={} for _,p in ipairs(P.people) do people[p.name]=p end
  J.people=people
  -- Where the giver of a job is now.
  function J.where(q) local p=people[q.who] local m=p and G.live[p] if m then return m.x,m.y end return p.x+.5,p.y+.5 end
  function J.goals(l)
    local h,f=G.hero,flags()
    if not f.alvey_found or h.y>=D.LAND then return end
    local function goal(x,y,name) l[#l+1]={x=x,y=y,name=name,c=GOLD} end
    for _,q in ipairs(J.list) do
      if f[q.run]==2 then local x,y=J.where(q) goal(x,y,q.who)
      elseif f[q.run]==1 then
        if q.id=='page' and J.page then goal(J.page.x,J.page.y,'The song page') elseif q.id=='page' then local s=spots.pages[f.elves_page or 1] if s then goal(s.x+.5,s.y+.5,'The song page') end
        elseif q.id=='saplings' then for i,s in ipairs(spots.beds) do if not f[bed[i]] then goal(s.x+.5,s.y+.5,'A bed for a sapling') end end
        elseif q.id=='stag' then goal(spots.snare.x+.5,spots.snare.y+.5,'The held stag')
        elseif q.id=='light' then
          if J.carry then for i,s in ipairs(spots.lamps) do if not f[lampFlag[i]] then goal(s.x+.5,s.y+.5,'A cold lamp') end end else goal(isle.pool.x,isle.pool.y,'The light of the pool') end
        elseif q.id=='beetles' then goal(27.5,71.5,'Blight beetles') end
      end
    end
  end

  -- The clock ------------------------------------------------------------------------------------------------------
  local dayAt,away=-1,true
  G.on('update',function(dt)
    local h=G.hero
    if not A.near(h) then away=true if J.carry then J.lose() end return end
    local t=day()*2+(G.night() and 1 or 0)
    if away or t~=dayAt then away,dayAt=false,t J.beds() J.lamps() end
    page(dt) stag(dt) child(dt) light(dt)
  end)
  local function clear() J.page,J.beast,J.kid,J.carry,dayAt,away=nil,nil,nil,nil,-1,true J.beds() J.lamps() snared(false) end
  G.on('new',clear) G.on('load',clear) G.on('reset',function() J.page,J.beast,J.kid,J.carry=nil,nil,nil,nil end)
  A.onDeeds[#A.onDeeds+1]=function(M,o)
    local L,do_=o.labels,M.do_
    L.elves_bed,L.elves_lamp,L.elves_snare,L.elves_page,L.elves_found,L.elves_light='Plant','Light','Cut the root','Catch','Found you','Take light'
    do_.elves_bed,do_.elves_lamp,do_.elves_snare,do_.elves_page,do_.elves_found,do_.elves_light=J.plant,J.lamp,J.cut,J.catch,J.found,J.take
    -- The board of Lindenhall shows the jobs of the elves first.
    local board=do_.board
    do_.board=function(f) if f and f.x and dist2(f.x,f.y,isle.lake.x,isle.lake.y)<900 and A.near(G.hero) then G.open('elfjobs') return end return board(f) end
  end
end
