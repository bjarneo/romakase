-- Medusa, and the three people of stone in her garden.
--   Gaze     Her snakes turn to the hero and stop. Then a cone of pale light opens. Who stands in it and looks at her becomes slow, and he is
--            stone after LOOK seconds. A hero who looks away feels nothing, and a statue between the two stops the light.
--   Image    A bright shield before the hero, or the still pool between the two, shows her own face to her. She hides behind her wings then.
--   Blood    A drop of her blood wakes a person of stone.
-- A.medusa.looks(m,h) tells whether the gaze reaches the hero h, and A.medusa.bright(h) whether his shield throws it back.
return function(A,G,kit)
  local X,World,D,P=require 'data',require 'world',require 'defs',require 'places'
  local Marks=require 'marks'
  local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
  local rnd=math.random
  local C,LAND=X.creatures,D.LAND
  local dist,walk,face,speak,pick=kit.dist,kit.walk,kit.face,kit.speak,kit.pick
  local GOLD,GOOD,BAD,PALE='ffda48','9ae05a','ff6a7a','d8f0c8'
  local words,teach=A.words.medusa,A.teach
  local S={}
  A.medusa=S
  local place=P.plains or {}
  local pool=place.pool
  -- LOOK is the time in the light until the hero is stone, and STILL the time that he stays stone. WARN is the time of the sign, and
  -- OPEN the time of the light. BACK is the time that a bright shield needs, and SHY the time that she hides.
  local LOOK,STILL,WARN,OPEN,BACK,SHY=2,2.8,1.7,3.3,.6,4
  local FAR,HALF,FRONT=8,.48,.25
  S.LOOK,S.STILL,S.WARN,S.OPEN,S.SHY,S.FAR=LOOK,STILL,WARN,OPEN,SHY,FAR
  local function flags() return G.hero.flags end
  local time={}              -- The state of the hero in this fight. It is not in the save.
  S.state=time

  -- Bright things ------------------------------------------------------------------------------------------
  function S.bright(h)
    local it=h.gear and h.gear.shield
    local d=it and X.items[it.id]
    return d and (d.bright or d.metal and it.mat=='silver') and true or false
  end
  -- True when the still pool lies between two points, so that one sees the image of the other in the water.
  function S.mirrored(m,h)
    if not pool then return false end
    local dx,dy=h.x-m.x,h.y-m.y
    local l=dx*dx+dy*dy
    if l<1 then return false end
    local u=((pool.x-m.x)*dx+(pool.y-m.y)*dy)/l
    if u<.12 or u>.92 then return false end
    return (m.x+dx*u-pool.x)^2+(m.y+dy*u-pool.y)^2<(pool.r or 1.15)^2
  end
  -- True when the hero h looks at m.
  function S.faces(m,h)
    local dx,dy=m.x-h.x,m.y-h.y
    local d=max(.01,sqrt(dx*dx+dy*dy))
    return (dx*h.fx+dy*h.fy)/d>FRONT
  end
  function S.inside(m,h)
    local q=m.gaze and m.gaze.mark
    if not q then return false end
    -- The cone is thin at her face, so the light reaches everybody who stands close before her.
    local dx,dy=h.x-m.x,h.y-m.y
    local d=dx*dx+dy*dy
    local close=d<2 and (dx*m.fx+dy*m.fy>.3*sqrt(d) or d<.16)
    return (close or Marks.inside(q,h.x,h.y)) and World.sight(m.x,m.y,h.x,h.y) and not G.aloft(h) and not h.shade and h.hp>0 or false
  end
  function S.looks(m,h) return S.inside(m,h) and S.faces(m,h) end

  -- Stone -------------------------------------------------------------------------------------------------------
  function S.petrify(m)
    local h=G.hero
    if time.still then return end
    if h.mount then G.throwRider(h.x-(m and m.x or h.x+h.fx),h.y-(m and m.y or h.y+h.fy),true) end
    h.rollX,h.rollT,h.gather,h.swingT,h.casting,h.want,h.fishing,h.bandage,h.sneak=nil,nil,nil,nil,nil,nil,nil,nil,nil
    h.pose,h.cheer=0,nil
    time.still,time.look=STILL,0
    h.stun=max(h.stun or 0,.2)
    G.word(h,'Stone','c8c8d0') G.sound('hoard_petrify') G.shake=max(G.shake,.4)
    G.burst(h.x,h.y,h.z+14,18,176,176,182,1.6,{up=30,life=.8,fall=50})
    G.say('You are stone. It lasts for a moment.',BAD)
    if m then speak(m,pick(words.stone)) end
  end
  local function crack()
    local h=G.hero
    time.still=nil
    h.stun=0
    G.sound('boom',h,.8) G.shake=max(G.shake,.5)
    G.burst(h.x,h.y,h.z+14,26,176,176,182,2.4,{up=60,life=.9,fall=90})
    if h.shade or h.hp<=0 then return end
    -- The stone takes a part of the health with it, but it does not kill.
    local n=min(h.max*.3,h.hp-1)
    if n>.5 then G.hurt(h,n,nil,{pure=true}) end
    h.slow=max(h.slow or 0,1.2)
  end
  G.on('update',function(dt)
    local h=G.hero
    if time.still then
      time.still=time.still-dt
      if h.shade or h.hp<=0 then time.still=nil
      elseif time.still<=0 then crack()
      else h.stun=max(h.stun or 0,.12) h.want=nil h.pose=0 h.moving=0 end
    end
    local seen
    for i=1,#G.mobs do
      local m=G.mobs[i]
      -- The time until the next gaze runs in her other deeds too.
      if m.mob=='medusa' and m.gazeT and m.woke and not m.gaze and not m.shyT then m.gazeT=m.gazeT-dt end
      if m.mob=='medusa' and m.gaze then
        -- A stun, a fear and a death end the gaze.
        if m.dead or m.gone or (m.stun or 0)>0 or (m.fear or 0)>0 or m.pet then S.close(m) elseif S.looks(m,h) and m.gaze.t>=WARN then seen=true end
      end
    end
    if not seen then time.look=max(0,(time.look or 0)-dt*2) time.back=max(0,(time.back or 0)-dt) end
  end)

  G.on('kill',function(m) if m.gaze then S.close(m) end end)

  -- The gaze ---------------------------------------------------------------------------------------------------------
  function S.close(m)
    local g=m.gaze
    if not g then return end
    if g.mark then g.mark.held=nil g.mark.out=true end
    m.gaze=nil
    if m.hold=='stare' then m.hold=nil end
    m.gazeT=(m.phase or 1)>1 and 7+rnd()*2 or 10+rnd()*3
    m.cool=max(m.cool,.4) m.ability=max(m.ability or 0,.8)
  end
  function S.open(m)
    local h=G.hero
    face(m,h.x,h.y)
    G.stopDeed(m)
    m.wind=nil
    local q=G.mark('cone',m.x,m.y,{r=FAR,half=HALF,dx=m.fx,dy=m.fy,time=WARN,dmg=0,source=m,kind='wind',shape=false})
    q.held=true
    m.gaze={t=0,mark=q}
    G.act(m,'gaze',WARN/.62,WARN)
    G.sound('medusa_hiss',m) speak(m,pick(words.gaze))
    teach('gaze','All her snakes point at you. Turn away from her before the light comes.',BAD)
  end
  -- She sees her own face.
  function S.shy(m,why)
    S.close(m)
    m.shyT=G.time+SHY
    m.stun,m.hold,m.pose=SHY,'hide',0
    m.gazeT=13
    time.look,time.back=0,0
    G.stopDeed(m)
    G.word(m,'Her own face','fff0a0') G.sound('medusa_hurt',m) speak(m,pick(words.shy))
    G.burst(m.x,m.y,m.z+44,20,236,250,224,1.8,{up=30,life=.7})
    G.flash=max(G.flash,.12)
    teach('image',why=='pool' and 'She sees her face in the still pool. Strike now.' or 'Your shield shows her own face to her. Strike now.',GOLD)
  end
  local function gazing(m,dt)
    local g,h=m.gaze,G.hero
    local q=g.mark
    local last=g.t
    g.t=g.t+dt
    m.target,m.wind=h,nil
    -- She turns with the hero until the light comes. In the second half of the fight the light follows him slowly.
    local want=atan2(h.y-m.y,h.x-m.x)
    local a=atan2(m.fy,m.fx)
    local d=(want-a+pi)%(2*pi)-pi
    local k=(g.t<WARN*.75 and 4 or g.t<WARN and 0 or (m.phase or 1)>1 and .42 or .16)*dt
    if k>0 and abs(d)>1e-3 then
      a=a+max(-k,min(k,d))
      m.fx,m.fy=cos(a),sin(a)
      Marks.aim(q,m.fx,m.fy) Marks.cover(q)
    end
    if g.t<WARN then return true end
    if last<WARN then G.sound('medusa_light',m) G.flash=max(G.flash,.06) q.t=min(q.t,0) end
    -- The pose that stays starts in the last pose of the movement, so her wings and her arms do not go down between the two.
    if g.t>WARN+.66 and m.hold~='stare' then m.hold,m.pose='stare',0 end
    if g.t>WARN+OPEN or h.shade then S.close(m) return true end
    if S.looks(m,h) then
      if S.bright(h) or S.mirrored(m,h) then
        time.back,time.pool=(time.back or 0)+dt,not S.bright(h) and pool or nil
        if time.back>BACK then S.shy(m,S.bright(h) and 'shield' or 'pool') return true end
      elseif not time.still then
        h.slow=max(h.slow or 0,.35)
        if (time.wordT or 0)<G.time then time.wordT=G.time+.7 G.word(h,'Look away!','e8f4d8') G.sound('medusa_tick',h,.6+.4*(time.look or 0)/LOOK) end
        time.look=(time.look or 0)+dt
        if time.look>=LOOK then S.petrify(m) end
      end
    end
    return true
  end

  -- She stands at the water and combs her snakes until a guest comes close.
  C.medusa.update=function(m,dt)
    local h=G.hero
    if m.pet then return false end
    if m.shyT then
      if m.shyT<=G.time then m.shyT=nil if m.hold=='hide' then m.hold=nil end G.act(m,'roar',1) return true end
      return true
    end
    if m.gaze then return gazing(m,dt) end
    if not m.woke then
      local d=dist(m,h)
      if (m.alert or 0)>0 and (m.tagged or m.target) or not h.shade and d<(h.sneak and 4 or 7.5) and World.sight(m.x,m.y,h.x,h.y) and not G.aloft(h) then
        m.woke,m.hold,m.met=true,nil,true
        m.target,m.alert=h,8
        face(m,h.x,h.y) G.act(m,'roar',1.3) m.cool=max(m.cool,1.3) m.gazeT=4.5
        speak(m,words.wake[flags().plains_seen and 2 or 1]) flags().plains_seen=true
        return true
      end
      m.hold='comb' m.target,m.wx=nil,nil
      if pool then face(m,pool.x,pool.y) end
      return true
    end
    -- Without a guest she goes back to her water.
    if not m.target and not m.alert and dist(m,h)>14 then m.woke=nil m.homeT=nil m.wx,m.wy=m.hx,m.hy return false end
    m.gazeT=m.gazeT or 5
    -- A blade at her throat does not stop the gaze. She springs back with her wings, and then her snakes turn.
    if m.springT then
      m.springT=m.springT-dt
      local dx,dy=m.x-h.x,m.y-h.y
      if dx*dx+dy*dy<.04 then dx,dy=-m.fx,-m.fy end
      if m.springT<=0 or dx*dx+dy*dy>16 then m.springT=nil face(m,h.x,h.y) if not h.shade and World.sight(m.x,m.y,h.x,h.y) then S.open(m) end return true end
      if not walk(m,dx,dy,8.5,dt) and not walk(m,-dy*m.bend,dx*m.bend,8.5,dt) then m.bend=-m.bend end
      face(m,h.x,h.y)
      return true
    end
    if m.gazeT<=0 and m.target==h and not h.shade and not time.still and not m.wind and (m.pose or 0)<=0 and not m.turns then
      local d=dist(m,h)
      if d<FAR-.8 and World.sight(m.x,m.y,h.x,h.y) then
        if d>2.6 then S.open(m) return true end
        m.springT,m.bend=.5,rnd(0,1)*2-1
        G.act(m,'wing',.5) G.sound('wing_large',m) G.burst(m.x,m.y,m.z+6,12,206,200,186,1.8,{up=20,life=.5})
        return true
      end
    end
    return false
  end
  C.medusa.harm=function(m,amount,source,o)
    if not source then return amount end
    m.alert=max(m.alert or 0,6)
    if m.shyT and not o.soft then o.tone='ffe08a' return amount*1.6 end
    return amount
  end

  -- The shield with her face ------------------------------------------------------------------------------------------------
  local parry=G.parry
  function G.parry(m)
    parry(m)
    local it=G.hero.gear.shield
    local n=it and X.items[it.id].stare
    if not n or not m or not m.def or m.dead or dist(m,G.hero)>3.4 then return end
    if m.boss or m.def.lord or (m.stareT or 0)>G.time then return end
    m.stareT=G.time+7
    m.stun,m.greyT=max(m.stun or 0,n),G.time+n
    G.word(m,'Stone','bfe8c0') G.sound('hoard_petrify',m,.8,1.2)
    G.burst(m.x,m.y,m.z+14,14,176,176,182,1.5,{up=24,life=.7,fall=50})
  end

  -- The people of stone -------------------------------------------------------------------------------------------------------------
  local rows={}
  S.rows=rows
  for _,r in ipairs(A.words.stones) do
    rows[r.key]=r rows[r.name]=r
    G.gates['plains_stone_'..r.key]=function() return not flags()['plains_free_'..r.key] end
    G.gates['plains_awake_'..r.key]=function() local f=flags() return f['plains_free_'..r.key] and not f['plains_home_'..r.key] and true or false end
    G.gates['plains_home_'..r.key]=function() return flags()['plains_home_'..r.key] and true or false end
  end
  local function rowOf(m)
    local role=m.npc and m.npc.role
    return role and role:sub(1,7)=='plains_' and rows[m.npc.stone or m.npc.name] or nil
  end
  G.on('spawn',function(m) if m.npc and rowOf(m) then m.calm=true if m.npc.role=='plains_stone' then m.fx,m.fy=m.npc.fx or .7,m.npc.fy or .7 m.fighter=nil end end end)
  function S.free() local f,n=flags(),0 for _,r in ipairs(A.words.stones) do if f['plains_free_'..r.key] then n=n+1 end end return n end
  local gifts={
    trader=function(h) h.gold=h.gold+260 G.say('Orsin Vale pays you 260 gold. The price is from last spring.',GOLD) G.sound('coin') local it=G.item('treasure_map') it.dig=rnd(#P.digs) A.gift(it) end,
    knight=function() A.gift(G.relic('vow_ring')) end,
    thief=function() A.gift(G.relic('sun_coin')) end}
  function S.wake(m)
    local r,h=rowOf(m),G.hero
    if not r or flags()['plains_free_'..r.key] then return false end
    if G.count('gorgon_blood')<1 then return false end
    G.take('gorgon_blood',1)
    flags()['plains_free_'..r.key]=true
    h.fame,h.honour=h.fame+20,h.honour+15
    G.sound('hoard_petrify',m,.8,1.4) G.sound('heal')
    G.burst(m.x,m.y,m.z+16,30,190,188,186,2.2,{up=50,life=.9,fall=90}) G.burst(m.x,m.y,m.z+20,16,214,255,206,1.4)
    -- The living person comes at the same place at once.
    for i=#G.mobs,1,-1 do if G.mobs[i]==m then G.drop(m) table.remove(G.mobs,i) end end
    G.spawnT=0
    G.open('say',{who=r.name,text=r.wake,done=function()
      if h.flags['plains_gift_'..r.key] then return end
      h.flags['plains_gift_'..r.key]=true
      gifts[r.key](h)
      if S.free()==3 and not h.flags.plains_free3 then
        h.flags.plains_free3=true
        h.fame,h.honour=h.fame+60,h.honour+30
        G.sound('triumph')
        G.open('say',{who='The Still Garden',text=A.words.free3})
      end
    end})
    return true
  end
  local function stoneTalk(m)
    local r=rowOf(m)
    if not r then return end
    if G.count('gorgon_blood')>0 then
      G.open('say',{who='A person of stone',text={r.still,'You hold a drop of pale blood. It is warm, and it pulls your hand to the stone.'},yes='Give the drop',ask=function() S.wake(m) end})
    else G.say(r.still) teach('blood','They are no statues. Only she who made them can end it.',PALE) end
  end
  X.shops.garden={sell={'heal_potion','cure_potion','night_potion','lockpick','strong_wine','fabric','silver','honey_cake','arrow'},buy={'good','use','jewel','gem'},teach={}}
  function S.talk(m)
    local r=rowOf(m)
    if not r then return end
    if flags()['plains_home_'..r.key] and r.key=='trader' then S.saleT=G.time G.open('shop',{mob=m,role='garden'}) speak(m,pick(r.home)) return end
    if flags()['plains_home_'..r.key] then speak(m,pick(r.home)) else speak(m,r.key=='trader' and 'The boat is small. I sit on my bag.' or r.key=='knight' and 'I count to three, and then we row.' or 'Do not worry. I steal only the good seat.') end
  end
  -- The three row home when the hero has left the isle.
  local homeT=0
  G.on('update',function(dt)
    S.saleT=nil
    homeT=homeT-dt
    if homeT>0 then return end
    homeT=1.5
    local h,f=G.hero,flags()
    if pool and (h.x-pool.x)^2+(h.y-pool.y)^2<900 and h.y<LAND then return end
    for _,r in ipairs(A.words.stones) do if f['plains_gift_'..r.key] and not f['plains_home_'..r.key] then f['plains_home_'..r.key]=true G.spawnT=0 end end
  end)

  -- The blood on flesh -------------------------------------------------------------------------------------------------------------------
  X.items.gorgon_blood.use=function(_,h)
    local f=flags()
    local left=0 for _,r in ipairs(A.words.stones) do if not f['plains_free_'..r.key] then left=left+1 end end
    if h.hp>=h.max and not h.poison and not h.bleed then G.say(left>0 and 'It is warm. Somebody of stone needs it more than you.' or 'You have no wound.') return false end
    G.take('gorgon_blood',1)
    h.poison,h.poisonT,h.bleed=nil,0,nil
    G.heal(h.max) G.sound('heal') G.burst(h.x,h.y,h.z+14,20,214,255,206,1.6)
    G.say('The wound closes. It leaves a line as thin as a hair.',GOOD)
    return true
  end
  A.goals[#A.goals+1]=function(l)
    if G.count('gorgon_blood')<1 or G.hero.y>=LAND then return end
    for _,p in ipairs(P.people) do if p.role=='plains_stone' and G.gates[p.on](p) then l[#l+1]={x=p.x+.5,y=p.y+.5,name='A person of stone',c=PALE} end end
  end
  A.onDeeds[#A.onDeeds+1]=function(M)
    M.roles.plains_stone=stoneTalk
    -- In the fight, the button strikes. A person of stone offers no talk then, and no name stands in the light.
    local find=G.findFocus
    function G.findFocus()
      find()
      local f=G.focus
      local m=f and f.kind=='talk' and f.mob
      if not (m and m.npc and m.npc.role=='plains_stone') then return end
      for i=1,#G.mobs do local q=G.mobs[i] if q.mob=='medusa' and q.woke and not q.dead and q.target==G.hero then G.focus=nil return end end
    end
    M.roles.plains_guest=S.talk
    -- Orsin does not know the new prices.
    local price=M.price
    function M.price(it,selling) local n=price(it,selling) return S.saleT and not selling and max(1,floor(n*.8)) or n end
    M.quickList[#M.quickList+1]='gorgon_blood'
  end
  local function clear() for k in pairs(time) do time[k]=nil end end
  G.on('new',clear) G.on('load',clear)
end
