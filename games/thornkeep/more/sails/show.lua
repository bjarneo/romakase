-- What the player sees of Black Sails: the pages of a harbour master and of a shipwright, the choice at the wheel of a beaten ship,
-- marks on the map, the board of a fight, and the things that stand on the sea.
local V={}
local floor,ceil,min,max,abs,sqrt,sin,cos,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local L=require 'more.sails.lanes'
local W=require 'more.sails.wares'
local R=require 'more.sails.seaways'
local K=require 'more.sails.deep'
local B=require 'more.sails.wreck'
local N=require 'more.sails.words'
local G,S
local gold,white,dim,green,red,pale='ffdb87','fff3ce','c7b599','aade78','ff9582','9ad8e0'
local rnd=math.random

-- What stands on the sea ----------------------------------------------------------------------------
local ids
local function sprite(draw,name,x,y,z,depth) local id=ids[name] if not id then return end local e=draw.temp() e.x,e.y,e.z,e.sprite,e.depth2=x,y,z,id,depth draw.push(e) return e end
local gloom={x=0,y=0,r=1,k=0,t=0}
local fire={255,150,70,56,fire=true}
local puffs={} for i=1,26 do puffs[i]={t=9} end
local next_,puffT=0,0
local spot={x=0,y=0}
-- Small fish swim around the hero in the wreck. They turn away when he comes close, and the ones that he leaves behind come back before him.
local shoal={} for i=1,14 do shoal[i]={x=0,y=0,a=0,go=false} end
local shoalT=0
local function swim(draw)
  local h,World=G.hero,require 'world'
  local dt=max(0,min(.1,G.time-shoalT))
  shoalT=G.time
  for i=1,#shoal do
    local q=shoal[i]
    local dx,dy=q.x-h.x,q.y-h.y
    local d=dx*dx+dy*dy
    if d>150 then
      -- Two or three fish of a group start side by side.
      local a=floor(i/3)*1.7+floor(G.time/5)
      q.x,q.y,q.a=h.x+cos(a)*(8+i%3*.6),h.y+sin(a)*(8+i%3*.9),a+2.4
    elseif d<5 then q.a,q.go=math.atan2(dy,dx),G.time+1.2 end
    local v=(q.go or 0)>G.time and 3.6 or .9
    q.a=q.a+sin(G.time*.7+floor(i/3)*2)*.5*dt
    q.x,q.y=q.x+cos(q.a)*v*dt,q.y+sin(q.a)*v*dt
    if World.block[World.at(q.x,q.y)]==0 then
      local e=sprite(draw,sin(G.time*1.3+i)>0 and 'sea_fish_1' or 'sea_fish_2',q.x,q.y,World.z(q.x,q.y)+20+i%4*7+sin(G.time*1.6+i)*2,q.x+q.y+.3)
      if e then e.scale,e.flip=i%3==0 and 1.3 or .9,cos(q.a)-sin(q.a)<0 or nil end
    end
  end
end
local function scene(sc,draw)
  ids=ids or package.loaded.render and package.loaded.render.sprites
  if not ids then return end
  if G.hero.y>=512 then package.loaded.render.dark=nil if B.down() then swim(draw) end return end
  local t=G.time
  -- The fire basket on the deck of the ship of the hero.
  for i=1,#S.list do
    local s=S.list[i]
    if s.mine and not s.sunk and not s.away and draw.visible(s) then
      local u,v=K.BASKET[1],K.BASKET[2]
      local x,y=S.world(s,u,v)
      local z=S.SEA+S.deckAt(s,u,v)+(s.heave or 0)
      local e=sprite(draw,'sea_basket',x,y,z,s.x+s.y+(x-s.x+y-s.y)+.1)
      if (s.smokes or 0)>t then
        draw.lamp(x,y,z+14,fire)
        if puffT<t then
          puffT=t+.09
          next_=next_%#puffs+1
          local p=puffs[next_] p.t,p.at,p.x,p.y,p.z,p.k=0,t,x+rnd()*.4-.2,y+rnd()*.4-.2,z+16,.8+rnd()*.7
        end
      end
    end
  end
  for i=1,#puffs do
    local p=puffs[i]
    local a=p.at and t-p.at or 9
    if a<3 and a>=0 then
      local e=sprite(draw,'sea_smoke',p.x-a*.55,p.y+a*.55,p.z+a*26,p.x+p.y+2)
      if e then e.scale=p.k*(.7+a*1.1) e.alpha=floor(150*min(1,a*4)*(1-a/3)) end
    end
  end
  local f=K.state()
  -- Dark water. It grows below the ship before a monster comes, and it stays while the monster is there.
  local render=package.loaded.render
  render.dark=nil
  if f then
    local s=f.s
    local k,r=.62,K.R
    gloom.x,gloom.y,gloom.t=s.x,s.y,t
    if f.stage=='omen' then k=.68*min(1,(K.OMEN-f.t)/2.5) r=K.R*(.45+.55*min(1,(K.OMEN-f.t)/3)) gloom.x,gloom.y=f.x,f.y
    elseif f.kind=='black' then
      r=6.4
      if f.head then gloom.x,gloom.y=f.head.x,f.head.y
      else
        local side=s.fx-s.fy>0 and 1 or -1
        gloom.x,gloom.y=S.world(s,0,side*4)
        r,k=1+5.4*min(1,(3.4-f.t)/3),.7*min(1,(3.4-f.t)/2)
      end
    end
    if f.stage=='end' then k=k*max(0,f.t/2.2) end
    if k>.02 then gloom.r,gloom.k,render.dark=r,k,gloom end
  end
  if f and f.stage=='omen' then
    for i=1,#f.fish do
      local q=f.fish[i]
      local u=q.t/.8
      e=sprite(draw,u<.5 and 'sea_fish_1' or 'sea_fish_2',q.x,q.y,S.SEA+44*u*(1-u)*2.2,q.x+q.y+.5)
      if e then e.scale,e.flip=1.7,cos(q.a)-sin(q.a)<0 or nil end
    end
  end
  if B.place then
    -- Bubbles show the place of the wreck.
    local x,y=B.place.sea[1],B.place.sea[2]
    spot.x,spot.y=x,y
    if draw.visible(spot) and (V.bub or 0)<t then V.bub=t+.12 G.burst(x+rnd()*5-2,y+rnd()*5-2,S.SEA+1,1,210,240,255,.4,{up=16,life=.7}) end
  end
  if f and f.kind=='black' and f.head and f.smoke and f.smoke>0 and not f.head.leaving then
    -- Smoke lies over its eyes.
    local m=f.head
    for i=0,2 do local e=sprite(draw,'sea_smoke',m.x+m.fx*1.2,m.y+m.fy*1.2,(m.z or 16)+12+i*9+sin(t*2+i)*3,m.x+m.y+9) if e then e.scale,e.alpha=2.1,120 end end
  end
end
function V.game(game,kit)
  G,S=game,require 'ship'
  G.on('scene',scene)
  G.on('new',function() for i=1,#puffs do puffs[i].at=nil end end)
end

-- Windows --------------------------------------------------------------------------------------------------
function V.ui(U,kit)
  local make=U.make
  local color,text,bar,hint,panel,width=kit.color,kit.text,kit.bar,kit.hint,kit.panel,kit.width
  local g=love.graphics
  local X=require 'data'
  local function harbour() return W.here() end
  local function far(n) return floor(n+.5)..' tiles' end
  -- The goods. The list shows what the hero has on board, and the details show the prices that he remembers.
  U.pages.Cargo={empty='Nothing to trade.',
    rows=function(w)
      local q=harbour()
      if not q then return {} end
      if w.noted~=q.id then w.noted=q.id W.note(q.id) end
      local s=W.docked(q.id)
      w.lively=nil
      local l={}
      for _,good in ipairs(W.goods) do
        local n=s and (s.cargo or {})[good.id] or 0
        local ask,bid=W.ask(q.id,good.id),W.bid(q.id,good.id)
        local r={text=good.name..(n>0 and ' x'..n or ''),c=n>0 and green or white,right=ask..'  '..bid,rc=gold,good=good,lines={{good.name,white},{good.text},{'Buy '..ask..', sell '..bid..' gold.',gold},{'Mean price '..good.base..'.',dim}}}
        for _,h in ipairs(L.harbours) do
          local seen=W.state().seen[h.id]
          if h.id~=q.id and seen and seen[good.id] then r.lines[#r.lines+1]={h.name..': '..seen[good.id],seen[good.id]>ask*1.15 and green or dim} end
        end
        l[#l+1]=r
      end
      if s then l[#l+1]={text='Hold of the '..s.name,right=W.load(s)..'/'..W.room(s),rc=W.space(s)>0 and gold or red,c=dim,lines={{'The '..s.name,white},{'The hold has room for '..W.room(s)..' loads.'},{W.space(s)..' are free.',W.space(s)>0 and green or red}}}
      else l[#l+1]={text='No ship of yours is here',c=red,lines={{'You need a ship.',white},{'Bring your ship before the pier of '..q.name..'. A shipwright sells ships.'}}} end
      return l
    end,
    act=function(r,b)
      local q=harbour()
      if not r.good or not q then return end
      if b=='a' then W.buy(q.id,r.good.id,1) elseif b=='x' then local n,sum=W.sell(q.id,r.good.id,5) if n>0 then G.say('You sell '..n..' for '..sum..' gold.',green) end end
    end,
    hints={{'a','Buy'},{'x','Sell 5'},{'b','Close'}}}
  local function about(q)
    local to=L.harbour[q.to].name
    if q.kind=='escort' then return {{'Escort to '..to,white},{'A trader sails to '..to..'. Stay near it, and keep the pirates off its deck.'},{'The way is '..far(W.far(q.from,q.to))..' long.',dim},{'Pay: '..q.pay..' gold.',gold}} end
    return {{W.good[q.good].name..' for '..to,white},{q.n..' loads. They belong to the harbour, and you pay with your name when they sink.'},{'The way is '..far(W.far(q.from,q.to))..' long.',dim},{'Pay: '..q.pay..' gold.',gold}}
  end
  U.pages.Contracts={empty='No contracts today. Come back tomorrow.',
    rows=function()
      local q=harbour()
      local l={}
      if not q then return l end
      for _,j in ipairs(W.state().jobs) do
        local here=j.to==q.id and j.kind=='load'
        local lines=about(j)
        if j.kind=='load' then lines[#lines+1]={'Time left: '..max(0,ceil((j.ends-G.hero.play)/60))..' minutes.',here and green or dim} end
        l[#l+1]={text=(j.kind=='load' and W.good[j.good].name or 'Escort')..' to '..L.harbour[j.to].name,right=here and 'Deliver' or 'Yours',rc=here and gold or green,c=green,job=j,here=here,lines=lines}
      end
      for _,o in ipairs(W.offers(q.id)) do l[#l+1]={text=(o.kind=='load' and o.n..' '..W.good[o.good].name or 'Escort')..' to '..L.harbour[o.to].name,right=''..o.pay,rc=gold,offer=o,lines=about(o)} end
      return l
    end,
    act=function(r,b)
      local q=harbour()
      if b=='x' and r.job then W.giveUp(r.job) return end
      if b~='a' or not q then return end
      if r.offer then W.accept(q.id,r.offer) elseif r.here then W.deliver(q.id,r.job) end
    end,
    hints=function(r) return r.offer and {{'a','Accept'},{'b','Close'}} or r.here and {{'a','Deliver'},{'x','Give up'},{'b','Close'}} or r.job and {{'x','Give up'},{'b','Close'}} or {{'b','Close'}} end}
  U.pages.News={empty='No news.',
    rows=function()
      local q=harbour()
      local l={}
      for _,n in ipairs(q and N.news[q.id] or {}) do
        local known=not n.price or G.hero.flags['sails_news_'..n.id]
        l[#l+1]={text=n.title,right=not known and ''..n.price or nil,rc=n.price and G.hero.gold>=n.price and gold or red,news=n,lines={{n.title,white},{known and G.hero.flags['sails_news_'..n.id] and n.text or 'Ask the harbour master about it.'}}}
      end
      return l
    end,
    act=function(r,b,w,mob) if b=='a' and r.news then local n=N.hear(r.news) if n then G.open('say',{who=mob.name,text={n.text}}) end end end,
    hints={{'a','Ask'},{'b','Close'}}}
  -- The shipyard: a ship for a hero without one, a head for the bow, and parts for the hull and the cannons.
  U.pages.Shipyard={empty='No work today.',
    rows=function()
      local h=G.hero
      local l={}
      local s=S.mine(true)
      local close=s and (s.x-h.x)^2+(s.y-h.y)^2<44*44
      for _,q in ipairs(W.hulls) do
        local k=S.kinds[q.kind]
        l[#l+1]={text='Build a '..q.name:lower(),right=''..q.cost,rc=h.gold>=q.cost and gold or red,hull=q,lines={{q.name,white},{q.text},{'Hull '..(q.hp or k.hp)..'.',dim},{'Two sailors come with it.',dim}}}
      end
      if not s then return l end
      if not close then l[#l+1]={text='The '..s.name..' is not here',c=dim,lines={{'Bring the '..s.name..' to this pier. The page Harbour does it.',white}}} return l end
      local gear=s.gear or {}
      local function row(q,on,what)
        local locked=q.need and not h.flags[q.need]
        l[#l+1]={text=q.name,right=on and 'On board' or locked and 'Locked' or ''..q.cost,rc=on and green or locked and dim or h.gold>=q.cost and gold or red,c=locked and dim or nil,ship=s,part=q,on=on,locked=locked,
          lines={{what..q.name,white},{q.text,green},{locked and q.hint or on and 'The '..s.name..' has it.' or 'The work takes one night.',locked and red or dim}}}
      end
      for _,q in ipairs(W.fits) do if not (q.id=='long' and s.guns<2) then row(q,gear[q.id],'') end end
      for _,q in ipairs(W.heads) do row(q,gear.head==q.id,'Figurehead: ') end
      return l
    end,
    act=function(r,b,w)
      if b~='a' then return end
      local h=G.hero
      local function pay(n) if h.gold<n then G.say('You need '..n..' gold.','ff6a7a') G.sound('deny') return false end h.gold=h.gold-n h.dirty=true return true end
      if r.hull then
        if #S.list>5 then G.say('The harbour is full of ships.','ff6a7a') G.sound('deny') return end
        local q=harbour()
        local s=h.gold>=r.hull.cost and W.build(r.hull,q and q.road[1] or h.x,q and q.road[2] or h.y)
        if not pay(r.hull.cost) then return end
        if not s then h.gold=h.gold+r.hull.cost G.say('A ship blocks the slip. Try it later.','ff6a7a') return end
        G.sound('triumph') U.close() require('deeds').do_.hail{ship=s}
        G.say('Your new ship lies at the pier. Go aboard and take the wheel.',gold)
      elseif r.part then
        if r.on then G.say('It is on board.') return end
        if r.locked then G.say(r.part.hint,'ff6a7a') G.sound('deny') return end
        if pay(r.part.cost) then W.fitOn(r.ship,r.part) G.sound('chop') G.sound('ship_plank') G.say(r.part.name..': it fits the '..r.ship.name..' well.',green) end
      end
    end,
    hints={{'a','Pay'},{'b','Close'}}}
  -- The choice at the wheel of a beaten ship.
  make.sails_verdict=function(s)
    local function crew() return #s.crew>0 end
    local function rows()
      local n=0 for _,v in pairs(s.cargo or {}) do n=n+v end
      local l={}
      local q=R.own(s)
      if n+#s.goods>0 then l[#l+1]={text='Take the goods',right=n>0 and n..' loads' or 'Chest',fn=function() R.haul(s) G.open('sails_verdict',s) end} end
      if not s.struck then l[#l+1]={text='Take the flag',fn=function() R.flag(s) G.open('sails_verdict',s) end} end
      if s.lane~='lantern' then l[#l+1]={text='Keep the ship',right='Hull '..ceil(s.hp),fn=function() R.keep(s) end} end
      if crew() then l[#l+1]={text='Let the ship go',right='Honour',fn=function() R.free(s) end} end
      l[#l+1]={text='Sink the ship',right=R.FUSE..' seconds',fn=function() if not R.own(s) and not G.hero.boat then G.say('Your own ship is not near. You would swim.',red) G.sound('deny') return end R.scuttle(s) end}
      l[#l+1]={text='Not now',fn=function() end}
      return l
    end
    return make.captain_choice{who=s.name,text=crew() and 'The crew stands by the masts and looks at its boots. '..(#s.crew>1 and #s.crew..' of them wait' or 'One of them waits')..' for your word.' or 'Nobody is left on this deck. The ship creaks and waits for a captain.',rows=rows()}
  end
  make.sails_ladle=function()
    local p=R.pale()
    if not p or p.stage~='ask' then return end
    local l={}
    if G.count('ladle_open')>0 then l[#l+1]={text='Give the ladle without a bottom',fn=function() R.answer('dry') end} end
    if G.count('ladle')>0 then l[#l+1]={text='Give a ladle',fn=function() R.answer('wet') end} l[#l+1]={text='Knock the bottom out of your ladle first',fn=function() for _,it in ipairs(G.hero.pack) do if it.id=='ladle' then W.knock(it,G.hero) break end end G.open('sails_ladle') end} end
    l[#l+1]={text=#l==0 and 'You have no ladle. Draw your blade' or 'Refuse',fn=function() R.answer('no') end}
    l[#l+1]={text='Wait',fn=function() end}
    return make.captain_choice{who='The Pale Captain',text='Water runs out of his sleeves. "A ladle, sailor. We only want a ladle." Behind him, forty hands are already wet.',rows=l}
  end
  -- The ship is far away, and her hold is full.
  make.sails_hail=function(s)
    return make.captain_choice{who='The '..s.name,text='She is far away and has '..W.load(s)..' loads on board. Without you, her crew does not sail a full hold past the pirates.',rows={
      {text='Leave her there. I go to her',fn=function() end},
      {text='Throw the loads over the rail and come',right='Lose all',fn=function() W.dump(s) require('deeds').do_.hail{ship=s,empty=true} end}}}
  end
  -- The cabin knows the hold and the black flag.
  local cabin=make.cabin
  make.cabin=function(s)
    local w=cabin(s)
    local rows,act=w.rows,w.act
    w.rows=function(...)
      local l=rows(...)
      local lines={{'The hold',white},{W.load(s)..' of '..W.room(s)..' loads.'}}
      for _,q in ipairs(W.goods) do local n=(s.cargo or {})[q.id] if n then lines[#lines+1]={n..' '..q.name,gold} end end
      for _,j in ipairs(W.state().jobs) do if j.kind=='load' then lines[#lines+1]={j.n..' '..W.good[j.good].name..' for '..L.harbour[j.to].name,green} end end
      l[#l+1]={text='Hold',right=W.load(s)..'/'..W.room(s),rc=dim,id='hold',lines=lines}
      if s.black or G.count('black_flag')>0 then l[#l+1]={text='Black flag',right=s.black and 'Up' or 'Down',rc=s.black and red or dim,id='black',lines={{'The black flag',white},{'Pirates let you pass. Harbours close their shops, and royal ships attack you.'}}} end
      return l
    end
    w.act=function(r,b,...)
      if r.id=='hold' then return end
      if r.id=='black' then if b=='a' then s.black=not s.black or nil G.sound('ship_rip') G.say(s.black and 'The black flag goes up.' or 'The black flag comes down.',s.black and red or green) G.hero.dirty=true end return end
      return act(r,b,...)
    end
    return w
  end
  -- The map shows contracts, a named ship that somebody told the hero about, and the wreck.
  local open
  local map,goals=make.map,U.goals
  make.map=function(...)
    local w=map(...)
    local draw=w.draw
    w.draw=function(...) open=true draw(...) open=nil end
    return w
  end
  function U.goals(...)
    local l=goals(...)
    if not open then return l end
    local f=G.hero.flags
    for _,j in ipairs(W.state().jobs) do
      local q=L.harbour[j.to]
      l[#l+1]={x=q.dock[1],y=q.dock[2],name=(j.kind=='load' and W.good[j.good].name or 'Escort')..': '..q.name,c='ffdb87'}
      if j.kind=='escort' then local s=R.jobShip(j) if s then l[#l+1]={x=s.x,y=s.y,name='Trader',c='fff3ce'} end end
    end
    for _,q in ipairs(R.patrols) do if q.fame and f['sails_hint_'..q.fame] and R.ready(q.id) and q.way then local s=R.of(q.id) local x,y if s then x,y=s.x,s.y else x,y=R.place(q) end l[#l+1]={x=x,y=y,name=q.name,c='ff9582'} end end
    if B.place and (f.sails_news_wreck or f.sails_dived) then l[#l+1]={x=B.place.sea[1],y=B.place.sea[2],name='Wreck of the Drowned Queen',c='9ad8e0'} end
    return l
  end
  -- The board of a fight: the fuse, the arms that are left, the smoke, and the trader below the escort.
  -- Each line has a number that changes slowly, so the text is made again only after a change.
  local hud=U.hud
  local y=0
  local made={}
  local function line(id,c,k,n,a,b)
    local q=made[id]
    if not q then q={} made[id]=q end
    if q.n~=n or q.b~=b then q.n,q.b,q.s=n,b,b and a..n..b or n and a..n or a end
    text(q.s,U.w/2+15,y,c,'c')
    if k then bar(U.w/2-25,y+11,80,3,k,c) y=y+4 end
    y=y+12
  end
  function U.hud(...)
    hud(...)
    local h=G.hero
    if h.y>=512 then return end
    y=G.boss and 48 or 38
    for i=1,#S.list do local s=S.list[i] if s.fuse and (h.ship==s or S.near(s)>0) then line('fuse',s.fuse<5 and red or gold,s.fuse/R.FUSE,ceil(s.fuse),'The fuse: ') end end
    local f=K.state()
    if f and f.stage=='arms' then line('arms',pale,nil,6-f.dead,'Arms of the Kraken: ')
    elseif f and f.kind=='black' and f.smoke and f.smoke>0 and f.head then line('smoke',green,f.smoke/K.SMOKE,ceil(f.smoke),'Its eyes are shut: ') end
    local p=R.pale()
    if p and p.stage=='ask' then line('ladle',pale,p.t/R.ASK,nil,'The dead wait for a ladle') end
    for _,j in ipairs(W.state().jobs) do if j.kind=='escort' then
      local s=R.jobShip(j)
      if s and h.ship then
        local d=sqrt((s.x-h.x)^2+(s.y-h.y)^2)
        if d<40 then
          if d>26 then line('waits',red,s.hp/s.max,nil,'The trader waits for you') else line('trader',white,s.hp/s.max,max(0,floor(j.long-j.d)),'Trader: ',L.harbour[j.to].there) end
        end
      end
    end end
  end
end

-- Trial scenes for scripts/measure-thornkeep.sh -----------------------------------------------------------------------------
function V.trial(T)
  T.scene('sea','two ships side by side, 18 people, and the kraken with its arms',function()
    local h=T.go(500.5,200.5)
    T.alone() T.hour(13) T.weather 'clear'
    S.clear()
    local s=S.new('own',500,200,{mine=true,a=0,reach=20})
    S.aboard(s,h,-1,.4)
    for i=1,4 do S.hire(s,{name='Sailor',look='sailor',role='guard'}) end
    local crew={'sea_captain'} for i=2,13 do crew[i]='pirate_deckhand' end
    local e=S.new('pirate',500,206,{a=0,crew=crew,reach=20})
    S.board(s,e)
    h.hp,h.max=1e6,1e6
    K.omen(s) K.state().t=0 K.state().x,K.state().y=s.x,s.y
    local felled=0
    return function(t)
      h.hp=h.max
      s.hp,e.hp,s.rig=s.max,e.max,1
      for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and m.hp<m.max*.5 then m.hp=m.max end end
      local f=K.state()
      if not f then return end
      -- Six arms fight for four seconds. Then one falls each second, and the head comes up beside the last two.
      if f.stage=='arms' and t>4+felled and felled<4 then felled=felled+1 G.kill(f.arms[felled],h) end
    end
  end)
end
return V
