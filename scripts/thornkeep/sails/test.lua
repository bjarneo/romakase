-- The rules test of Black Sails: 40 sea fights with a scripted captain, the choice after a victory, trade, contracts, the escort, the black flag,
-- the three ships with a name, the kraken, the black head, the wreck and the save.
local sin,cos,pi,abs,sqrt,floor,min,max,atan2=math.sin,math.cos,math.pi,math.abs,math.sqrt,math.floor,math.min,math.max,math.atan2
local rnd=math.random
local STEP=1/30
local X0,Y0=500,205                    -- Open sea with room on each side.
return function(kit)
  local G,M,X,D,World,check,run=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.run
  local S=require 'ship'
  local Pack=require 'more.sails'
  local L,W,R,K,B,N=Pack.part 'lanes',Pack.part 'wares',Pack.part 'seaways',Pack.part 'deep',Pack.part 'wreck',Pack.part 'words'
  local h
  local said={}
  do local say=G.say G.say=function(t,...) said[#said+1]=t return say(t,...) end end
  local function told(word) for i=#said,1,-1 do if said[i]:find(word,1,true) then return said[i] end end end
  -- kit.new starts with the same numbers of chance each time, so each realm of this test gets its own. SEED=2 runs the test with others.
  local seed=(tonumber(os.getenv 'SEED') or 0)*1000
  -- Start a realm with the hero on the deck of his ship. The sea stays empty until a test wants company.
  local function start(o)
    o=o or {}
    Pack.empty=not o.life
    h=kit.new() kit.strong() kit.clean() S.clear() said={}
    seed=seed+1 math.randomseed(seed)
    local x,y=o.x or X0,o.y or Y0
    h.boat=true h.x,h.y=x,y
    local s=S.new(o.kind or 'own',x,y,{a=(o.a or 0)*pi/8,mine=true,hp=o.hp})
    h.boat=nil
    S.aboard(s,h,.1,.9)
    if o.helm then S.helm(h) end
    return s
  end
  local function whole() h.hp,h.stam,h.mana,h.poison=h.max,h.maxStam,h.maxMana,nil end
  local function dry() return h.ship or h.cross or h.boat or World.block[World.at(h.x,h.y)]<2 end
  local function wait(limit,test,ix,iy,each) for i=1,limit*30 do if each then each() end run(STEP,ix,iy) if test() then return i*STEP end end end
  local function focus(kind) h.sx,h.sy=h.x,h.y G.findFocus() return G.focus and G.focus.kind==kind and G.focus end
  local function far(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
  local function stand(s,u,v) S.aboard(s,h,S.spot(s,u,v)) h.sx,h.sy=h.x,h.y end

  -- The scripted captain ------------------------------------------------------------------------------------
  -- He tears the sails with chain, comes alongside, throws the hooks, crosses the plank and beats the crew with his sword.
  local function steer(s,e,want)
    local dx,dy=e.x-s.x,e.y-s.y
    local d=max(.01,sqrt(dx*dx+dy*dy))
    dx,dy=dx/d,dy/d
    local side=s.fx*dy-s.fy*dx>0 and 1 or -1
    local k=max(-.8,min(.8,(d-want)*.35))
    return S.steer(s,dy*side+dx*k,-dx*side+dy*k,d>want+2.5 and e or nil)
  end
  local function deckfight(s,e)
    local best,foe=1e9
    for _,m in ipairs(G.mobs) do if not m.dead and m.side=='foe' and m.ship==h.ship then local d=far(m,h) if d<best then best,foe=d,m end end end
    if foe then
      G.target=foe G.face(h,foe.x,foe.y)
      if best<1.5 then if h.cool<=0 then G.attack() end return 0,0 end
      -- A mast stands in his way, so he goes around it.
      local x,y=(foe.x-h.x)/best,(foe.y-h.y)/best
      if G.time-(h.stuckT or 0)>.4 then h.stuck=h.stuckX and (h.stuckX-h.x)^2+(h.stuckY-h.y)^2<.01 and G.time+.7 or h.stuck h.stuckT,h.stuckX,h.stuckY=G.time,h.x,h.y end
      if (h.stuck or 0)>G.time then return x*.2-y,y*.2+x end
      return x,y
    end
    if h.ship==s and s.plank and s.plank.t>=1 and not h.cross then S.cross(h) end
    return 0,0
  end
  local function duel(n,kind,o)
    local s=start{helm=true,a=n%16}
    local a=n*2.4
    local e=R.raise(R.patrol[kind] or {id='test',kind=kind,name='Test '..n},X0+cos(a)*13,Y0+sin(a)*13,a+n)
    check('a ship for fight '..n,e) e.lane=e.lane or 'middle'
    if o and o.board==false then s.shot='iron' else s.shot='chain' end
    local wet,ix,iy=nil,0,0
    local names=e.name
    local function think()
      whole()
      if not dry() then wet=G.time end
      if s.sunk or e.sunk or e.won then return true end
      ix,iy=0,0
      if s.lash==e and o and o.board==false then S.part(s) end
      if s.lash or h.ship~=s or h.cross then
        if h.steers then S.unhelm(h) end
        if h.ship then ix,iy=deckfight(s,e) end
      else
        if not h.steers then S.helm(h) end
        if (e.rig or 1)<S.BROKEN and not (o and o.board==false) then
          if S.gap and far(s,e)<9 and not s.lash then G.button('a',h) end
          s.wx,s.wy=steer(s,e,4)
        else
          if s.aims and s.load[s.aims]<=0 then G.button('x',h) end
          s.wx,s.wy=steer(s,e,6)
        end
        World.move(h,s.wx,s.wy)
      end
      return false
    end
    local time for i=1,300*30 do if think() then time=i*STEP break end run(STEP,ix,iy) end
    return time,s,e,wet
  end
  local function same(a,b) return abs(a-b)<1e-6 end
  -- Give a hero what a real game gives him over time.
  local function reload() M.unpack(M.parse(M.pack())) h=G.hero run(STEP) return S.mine(true) end

  -- 40 fights at sea ------------------------------------------------------------------------------------------
  -- Four of five fights end with hooks and swords. In the others the hero shoots the hull with iron.
  do
    local list={'strait','south','pearl','middle','strait','pearl','middle','widow','tooth','cold'}
    local won,sunk,lost,open,total=0,0,0,0,0
    for n=1,40 do
      local iron=n%5==0
      local time,s,e,wet=duel(n,list[(n-1)%#list+1],iron and {board=false} or nil)
      check('the hero is never on the sea in fight '..n,not wet,wet)
      check('the ships take damage in fight '..n,e.hp<e.max or e.rig<1 or #e.crew<3)
      if not time then open=open+1 else
        total=total+time
        if e.won then won=won+1 check('a beaten ship is calm '..n,e.beaten and not e.foe and e.hp>0) for _,m in ipairs(e.crew) do check('the crew lays down its blades '..n,m.side=='calm') end
        elseif e.sunk then sunk=sunk+1 check('a ship that sinks wins no deck '..n,not e.won)
        else
          lost=lost+1
          check('a small boat for the hero '..n,wait(5,function() whole() return h.boat or h.ship==e end) and (h.ship==e or not S.at(h.x,h.y)),tostring(h.boat)..tostring(h.ship==e)..tostring(h.cross))
        end
      end
    end
    kit.report=('40 sea fights: %d decks won, %d ships sunk, %d lost and %d without an end, %.0f s each'):format(won,sunk,lost,open,total/max(1,40-open))
    check('fights end',open<=6,open) check('the hero wins decks',won>=24,won) check('iron sinks ships',sunk>=3,sunk)
  end
  -- The hero loses his ship again and again, on his own deck, on the deck of the enemy and on the plank. The boat is always there.
  for n=1,12 do
    local s=start{helm=n%3==0,a=n}
    local e=R.raise(R.patrol.pearl,X0,Y0-5.4,n*pi/8) check('a ship beside the hero '..n,e) S.board(s,e)
    if n%3==1 then wait(14,function() whole() return s.plank and s.plank.t>=1 end) S.cross(h) run(n%2==0 and .4 or 4) end
    local wet
    S.sink(s,e)
    if h.ship==e then S.sink(e,h) end
    wait(9,function() whole() if not dry() then wet=true end return false end)
    check('a boat after a loss '..n,h.boat and not h.ship and not wet and not S.at(h.x,h.y),tostring(h.boat)..' '..tostring(wet))
  end

  -- The three shots ----------------------------------------------------------------------------------------------
  do
    local out={}
    for _,shot in ipairs{'iron','chain','grape'} do
      local hull,rig,crew=0,0,0
      for n=1,12 do
        local s=start{helm=true}
        local e=R.raise(R.patrol.middle,X0,Y0-4.4,0) e.plan='hold' e.truce=1e9
        s.shot=shot s.load[1],s.load[-1]=0,0
        local hp=0 for _,m in ipairs(e.crew) do hp=hp+m.hp end
        S.fire(s,-1,shot) S.fire(s,1,shot) run(1.6)
        local left=0 for _,m in ipairs(e.crew) do left=left+m.hp end
        hull,rig,crew=hull+e.max-e.hp,rig+1-e.rig,crew+hp-left
      end
      out[shot]={hull/12,rig/12,crew/12}
    end
    check('iron is best against the hull',out.iron[1]>out.chain[1]*2 and out.iron[1]>out.grape[1]*2,('%.0f %.0f %.0f'):format(out.iron[1],out.chain[1],out.grape[1]))
    check('chain is best against the sails',out.chain[2]>out.iron[2]*2 and out.chain[2]>out.grape[2]*2,('%.2f %.2f %.2f'):format(out.iron[2],out.chain[2],out.grape[2]))
    check('grape is best against the crew',out.grape[3]>out.iron[3]*2 and out.grape[3]>out.chain[3]*2,('%.0f %.0f %.0f'):format(out.iron[3],out.chain[3],out.grape[3]))
  end

  -- The choice after a victory -------------------------------------------------------------------------------------
  -- Beat a ship without a long fight. The hero stands at her wheel afterwards.
  local function beat(id)
    local s=start()
    local q=R.patrol[id]
    local e=R.raise(q,X0,Y0-5.4,0)
    S.board(s,e) check('a plank to '..id,wait(14,function() whole() return s.plank and s.plank.t>=1 end))
    S.aboard(e,h,S.HELM+.9,.3)
    G.kill(e.captain,h) run(STEP)
    check('the ship of '..id..' gives up',e.beaten and e.won and e.hp>0)
    run(.5) stand(e,S.HELM+.6,.4)
    return s,e
  end
  do
    local s,e=beat 'pearl'
    local f=focus 'verdict' check('the choice at the wheel',f and f.ship==e,G.focus and G.focus.kind)
    local gold=0 e.cargo={salt=6,silk=30}
    check('the goods go over',R.haul(e) and s.cargo.salt==6 and s.cargo.silk==30 and #e.goods==0 and #s.store>=2 and not next(e.cargo))
    check('nothing is left',not R.haul(e))
    check('the flag comes down',R.flag(e) and G.count('black_flag')==1 and e.struck and not R.flag(e))
    local n=#e.crew
    local honour=h.honour
    check('part of the crew lives',n>=1,n)
    R.free(e) run(1)
    check('the hero is back on his ship',h.ship==s and not s.lash and not h.cross) check('mercy brings honour',h.honour>honour)
    check('the ship goes away',wait(20,function() whole() return far(e,s)>16 end) and not e.mine and not e.foe)
    check('the sailor tells a secret',wait(4,function() return h.flags.sails_hint_widow or h.flags.sails_hint_tooth or h.flags.sails_hint_lantern end))
    check('the patrol is away for days',not R.ready 'pearl') h.play=h.play+R.DAYS*G.DAYTIME+1 check('and it returns',R.ready 'pearl')
  end
  do
    local s,e=beat 'middle'
    R.scuttle(e) check('no crew stays on a ship that sinks',#e.crew==0)
    local ok=wait(20,function() whole() return e.sunk end) check('the fuse sinks the ship',ok and ok>10,ok)
    check('the hero is not in the water',wait(8,function() whole() return dry() and h.ship~=e end) and (h.ship==s or h.boat))
    run(9) check('the wreck is gone',e.gone and (h.ship==s or h.boat))
    s,e=beat 'south'
    R.keep(e) run(1) check('the hero keeps the ship',e.mine and e.kind=='cutter' and not e.lane and #e.crew==0 and h.ship==e)
    check('the prize sails under him',not e.foe and not e.mind and e.keep~=true)
    local q=reload() check('the prize is in the save',#S.list==2 and S.list[1].mine and S.list[2].mine)
  end

  -- Trade -------------------------------------------------------------------------------------------------------------
  local function dock(id,o) local q=L.harbour[id] local s=start{x=q.road[1],y=q.road[2],life=o and o.life} S.leave(h) h.x,h.y=G.place(q.dock[1]+.5,q.dock[2]+1) h.z=World.z(h.x,h.y) h.gold=5000 return s,q end
  do
    for _,q in ipairs(L.harbours) do
      local s=dock(q.id) check('a ship lies in '..q.name,W.docked(q.id)==s) check('the hero is in '..q.name,W.here()==q)
      local master for _,p in ipairs(require 'places'.people) do if p.role=='harbour' and (p.x-q.dock[1])^2+(p.y-q.dock[2])^2<9 then master=p end end
      check('a master in '..q.name,master and World.clear(master.x,master.y,.2)) check('news in '..q.name,#N.news[q.id]>=2)
    end
    -- No way to earn gold in one harbour, and a good way from one harbour to another.
    local spread=0
    for day=0,20 do
      for _,q in ipairs(L.harbours) do for _,g in ipairs(W.goods) do check('the price of '..g.id,W.ask(q.id,g.id)>W.bid(q.id,g.id)) end end
      local best=0 for _,g in ipairs(W.goods) do local lo,hi=1e9,0 for _,q in ipairs(L.harbours) do lo,hi=min(lo,W.ask(q.id,g.id)),max(hi,W.bid(q.id,g.id)) end best=max(best,hi/lo) end
      check('trade is worth it on day '..day,best>1.35 and best<3.2,best) spread=max(spread,best) h.play=h.play+G.DAYTIME
    end
    local s=dock 'gull'
    local gold=h.gold local n=W.buy('gull','salt',10) check('the hero buys salt',n==10 and s.cargo.salt==10 and h.gold<gold-60)
    local last=W.price('gull','salt') W.buy('gull','salt',10) check('the price goes up',W.price('gull','salt')>last)
    local a=W.sell('gull','salt',99) check('a loss in the same harbour',a==20 and h.gold<gold and not s.cargo.salt)
    W.buy('gull','salt',99) check('the hold is full',W.space(s)==0 and W.load(s)==W.room(s))
    h.gold=0 check('no gold, no goods',W.buy('gull','salt',1)==0) h.gold=5000
    local paid=5000 local load_=s.cargo.salt
    s.x,s.y=L.harbour.reed.road[1],L.harbour.reed.road[2] h.x,h.y=G.place(L.harbour.reed.dock[1],L.harbour.reed.dock[2]+1)
    local _,sum=W.sell('reed','salt',99) check('Reedholm pays for salt',sum>load_*14 and sum<load_*22,sum)
    -- The cargo is part of the save.
    s.cargo={silk=4,iron=2} s=reload() check('the save keeps the cargo',s and s.cargo.silk==4 and s.cargo.iron==2)
  end
  -- A contract to bring a load.
  do
    local s=dock 'gull'
    local l=W.offers 'gull' check('three offers',#l==3 and l[3].kind=='escort' and l[1].pay>60)
    local again=W.offers 'gull' for i=1,3 do check('the offers stay for the day',again[i].id==l[i].id and again[i].pay==l[i].pay) end
    local q=W.accept('gull',l[1]) check('the contract',q and #W.state().jobs==1 and #W.offers 'gull'==2 and W.load(s)==q.n)
    s=reload() q=W.state().jobs[1] check('the save keeps the contract',q and q.kind=='load' and q.n==l[1].n)
    check('not in this harbour',not W.deliver('gull',q))
    local to=L.harbour[q.to] s.x,s.y=to.road[1],to.road[2] h.x,h.y=G.place(to.dock[1]+.5,to.dock[2]+1)
    local gold=h.gold check('the load arrives',W.deliver(q.to,q) and h.gold==gold+q.pay and #W.state().jobs==0 and W.load(s)==0)
    q=W.accept(q.to,W.offers(q.to)[1]) h.play=q.ends+1 run(1.2) check('a contract that comes too late',#W.state().jobs==0 and told 'too late')
    q=W.accept(to.id,W.offers(to.id)[1]) S.sink(s) run(1) check('the goods sink with the ship',#W.state().jobs==0 and told 'bottom of the sea')
  end
  -- A far crew does not sail a full hold. The hero goes to her, or loses the loads.
  do
    local s,gull=dock 'gull'
    local reed=L.harbour.reed
    local open,name=G.open,nil
    G.open=function(n,...) name=n return open(n,...) end
    local function call(x) name=nil M.do_.hail(x or {}) return name end
    s.cargo={salt=4} check('a near ship comes with her loads',call()~='sails_hail' and s.cargo.salt==4)
    W.accept('gull',W.offers 'gull'[1]) s.x,s.y=reed.road[1],reed.road[2]
    check('a far ship with loads asks first',call()=='sails_hail' and far(s,h)>W.ALONE and s.cargo.salt==4)
    local honour=h.honour W.dump(s) check('the loads are lost',W.load(s)==0 and #W.state().jobs==0 and h.honour<honour)
    check('an empty ship comes',call()~='sails_hail' and far(s,h)<W.ALONE,far(s,h))
    G.open=open
    -- The hero can give each contract back.
    s=dock 'gull' local q=W.accept('gull',W.offers 'gull'[1]) honour=h.honour W.giveUp(q) check('a load goes back',#W.state().jobs==0 and W.load(s)==0 and h.honour==honour-6)
    s=dock('gull',{life=true}) R.quiet=1e18 q=W.accept('gull',{id='e2',kind='escort',from='gull',to='reed',pay=200,time=9999}) S.aboard(s,h,.1,.5) S.helm(h) run(2)
    local t=R.jobShip(q) W.giveUp(q) check('a trader goes on alone',t and not t.contract and not t.sunk and #W.state().jobs==0 and not R.jobShip(q)) run(5)
    check('a new escort is possible',W.accept('gull',{id='e3',kind='escort',from='gull',to='reed',pay=200,time=9999}))
  end
  -- Shipyard.
  do
    local s=dock 'gull' S.remove(s)
    local a=W.build(W.hulls[1],L.harbour.gull.road[1],L.harbour.gull.road[2]) check('a new cutter',a and a.mine and a.guns==2 and W.room(a)==18 and #a.crew==2 and abs(a.top-6)<.01,a and #a.crew)
    local top,hp=a.top,a.max
    h.flags.sails_won_kraken=true
    for _,q in ipairs(W.fits) do W.fitOn(a,q) end W.fitOn(a,W.head.kraken)
    check('the parts work',a.top>top and a.max==hp+90 and a.power>1.2 and a.quick<.9 and a.long>1.1 and a.beak and a.ramming>1.5 and a.sturdy<.95)
    local P=require 'more.ship' local style=P.styles[P.styleOf(a)] check('the parts show',style.head=='kraken' and style.plates and style.beak and style.brass)
    h.x,h.y=G.place(413,403) local b=reload() check('the save keeps the parts',b and b.gear.head=='kraken' and b.gear.beak and b.guns==2 and b.masts==1 and abs(b.top-a.top)<.01 and b.max==a.max and W.room(b)==18,b and b.max)
    for _,q in ipairs(W.heads) do check('a head for the bow: '..q.id,P.heads[q.id]) end
  end
  -- An escort. The trader sails by itself, and the hero stays beside it. Two attacks come.
  do
    local s=dock('gull',{life=true})
    R.quiet=1e18
    local o={id='e1',kind='escort',from='gull',to='reed',pay=200,time=9999}
    local q=W.accept('gull',o) check('an escort',q)
    S.aboard(s,h,.1,.5) S.helm(h) run(2)
    local t=R.jobShip(q) check('the trader waits',t and far(t,s)<30 and t.contract==q,t and far(t,s))
    local met=0
    local long=wait(420,function()
      whole()
      t=R.jobShip(q)
      if not t then return true end
      for _,e in ipairs(S.list) do if e.raid and not e.sunk then e.seen=e.seen or (function() met=met+1 return true end)() if (e.x-t.x)^2+(e.y-t.y)^2<40 then S.sink(e,h) end end end
      -- The hero follows the trader.
      local dx,dy=t.x-s.x,t.y-s.y local d=sqrt(dx*dx+dy*dy)
      if d>11 then s.wx,s.wy=S.steer(s,dx/d,dy/d) World.move(h,s.wx,s.wy) else s.wx,s.wy=0,0 end
      return #W.state().jobs==0
    end)
    check('the trader reaches Reedholm',long and #W.state().jobs==0 and h.flags.sails_contract and W.count('escort')==1,('%s %.0f of %.0f'):format(tostring(long),q.d,q.long or 0))
    check('two attacks',met==2,met) check('the reward',h.gold>=5200,h.gold)
    kit.report=kit.report..(('. The escort took %.0f s'):format(long))
  end
  -- Hooks bring two hulls side by side from each place, also from the bow, and both ships are free after it.
  do
    local slow,stuck=0,0
    for _,kind in ipairs{'pirate','brig'} do for _,ang in ipairs{0,4,8,9,15} do
      local s=start{helm=true} local a,e=ang*pi/8,nil
      for d=6,12,.4 do e=S.new(kind,X0+cos(a)*d,Y0+sin(a)*d,{a=(ang+2)*pi/4,crew={},reach=.3}) if e then break end end
      e.rig,e.foe=0,true check('hooks reach a ship without sails',S.beside(s)==e) S.board(s,e)
      if not wait(17,function() whole() return s.plank end) then slow=slow+1 end
      S.part(s) local x,y,c=s.x,s.y,s.a+.4 wait(16,function() whole() s.wx,s.wy=cos(c),sin(c) World.move(h,s.wx,s.wy) return false end)
      if (s.x-x)^2+(s.y-y)^2<49 then stuck=stuck+1 end
    end end
    check('a plank from each side',slow==0,slow) check('no ship sticks after a fight',stuck==0,stuck)
    -- Two ships meet bow to bow, and the hero does not turn. The foe backs off.
    local s=start{helm=true} local e=R.raise(R.patrol.middle,X0+13,Y0,pi) local rest,most,x,y=0,0,e.x,e.y
    wait(60,function() whole() s.hp=max(s.hp,100) local d=far(s,e) World.move(h,(e.x-s.x)/d,(e.y-s.y)/d)
      if (e.x-x)^2+(e.y-y)^2<.1 then rest=rest+STEP most=max(most,rest) else rest,x,y=0,e.x,e.y end return s.lash end)
    check('a foe backs off from a bow',most<25,most)
  end
  -- The black flag.
  do
    local s=dock 'gull'
    local m local places=require 'places'
    G.populate(true) for _,q in ipairs(G.mobs) do if q.npc and q.npc.role=='harbour' then m=q end end
    check('the master is on the pier',m)
    local opened local open=G.open G.open=function(w) opened=w end
    local function visit() opened=nil h.x,h.y=m.x+.8,m.y M.do_.talk{mob=m,x=m.x,y=m.y} return opened end
    check('the harbour is open',visit()) s.black=true check('a black flag closes it',not visit() and W.closed(m.x,m.y)==s)
    s.black=nil check('and it opens again',visit()) G.open=open
    s=start{helm=true} s.black=true
    local e=R.raise(R.patrol.middle,X0+11,Y0+5,pi) run(6,0,0) check('a pirate lets the black flag pass',s.hp==s.max and not s.lash and not e.lash and told 'lets you pass',s.hp..tostring(s.lash)..tostring(told 'lets you pass')..far(e,s))
    S.remove(e) local r=R.raise(R.patrol.crown,X0-10,Y0+4,0) check('a royal ship attacks the black flag',wait(90,function() whole() return s.hp<s.max end),('%.0f %s %s'):format(far(r,s),tostring(r.enemy==s),tostring(r.volley and r.volley.shot)))
    s=start{helm=true} s.black=true e=R.raise(R.patrol.middle,X0+9,Y0,pi) S.hurt(e,20,h) check('a shot ends the friendship',wait(25,function() whole() return s.hp<s.max or s.lash end))
  end

  -- Patrols and the ships with a name ------------------------------------------------------------------------------------
  do
    local s=start{helm=true,life=true}
    for _=1,40 do run(.5) end
    for _,q in ipairs(R.patrols) do check('a way for '..q.id,q.way and q.long>40,q.long) for d=0,q.long*2,4 do local x,y=R.place(q,d) check('deep water on the way of '..q.id,World.block[World.at(x,y)]>=2,floor(x)..','..floor(y)) end end
    -- A hero who sails from Gullhaven to Whitepike meets ships, and never many of them at one time.
    local way=W.way('gull','pike')
    local seen,near,most={},{},0
    local wait_=K.WAIT K.WAIT=1e9
    for d=0,L.long(way),1.4 do
      local x,y=L.at(way,d)
      whole() s.hp,s.rig,s.burn,s.v=s.max,1,0,0 if S.sea(x,y) then s.x,s.y=x,y end if s.lash then S.part(s) end
      for _=1,8 do run(STEP) end
      for _,e in ipairs(S.list) do if e.lane then seen[e.lane]=true if far(e,s)<14 then near[e.lane]=true end end end
      most=max(most,#S.list)
    end
    K.WAIT=wait_
    local n,c=0,0 for _ in pairs(seen) do n=n+1 end for _ in pairs(near) do c=c+1 end
    check('ships on the sea ways',n>=3 and c>=2,n..' '..c) check('at most 4 ships at one time',most<=5,most)
    -- Each named ship comes when the hero knows it, goes down, and comes back after some days.
    for _,id in ipairs{'widow','tooth'} do
      s=start{helm=true,life=true} run(1)
      local q=R.patrol[id] check(id..' waits for a sign',not R.sails(q))
      h.flags['sails_hint_'..id]=true check(id..' sails',R.sails(q))
      h.flags['sails_hint_'..id]=nil W.count('beaten',R.fames[id].need) check(id..' looks for a strong hero',R.sails(q))
      for round=1,2 do
        local e=R.raise(q,X0+12,Y0,pi) check(id..' is at sea, round '..round,e and e.name==R.fames[id].name and e.fame==id and e.captain)
        S.sink(e,h) run(10) check(id..' is gone',e.gone and not R.ready(id) and h.flags['sails_won_'..id])
        h.play=h.play+(q.days-1)*G.DAYTIME check(id..' needs time',not R.ready(id)) h.play=h.play+G.DAYTIME+1 check(id..' returns',R.ready(id) and R.sails(q))
      end
    end
    check('fire shot is known',(function() local s=start{helm=true} h.flags.sails_won_widow=nil local e=R.raise(R.patrol.widow,X0+12,Y0,pi) S.sink(e,h) run(1) return h.flags.ship_fire end)())
    -- The Red Widow burns a ship. The Hungry Tooth blows her horn, shows her line and bites a ship that stays on it.
    s=start{helm=true} local e=R.raise(R.patrol.widow,X0+10,Y0,pi) check('fire on the deck',wait(240,function() whole() s.hp=max(s.hp,60) return s.burn>0 end) and not s.lash and e.aloof)
    local hits,runs=0,0
    for n=1,8 do
      s=start{helm=true} e=R.raise(R.patrol.tooth,X0+12,Y0,pi)
      local aim=wait(40,function() whole() return e.run and e.run.stage=='aim' end)
      if aim then runs=runs+1
        local z=wait(3,function() for _,q in ipairs(G.zones) do if q.source==e.captain and q.form=='line' then return true end end end) check('her line on the water',z)
        local hp=s.hp
        if n%2==0 then local q=e.run wait(4.2,function() whole() s.wx,s.wy=-q.dy,q.dx World.move(h,s.wx,s.wy) s.v=max(s.v,4) return false end) else wait(4.2,function() whole() return false end) end
        if n%2==1 and s.hp<hp-25 then hits=hits+1 end
        if n%2==0 and s.hp>hp-25 then hits=hits+1 end
        check('she is slow after the run',e.run and e.run.stage=='rest' or not e.run or s.lash,e.run and e.run.stage)
      end
    end
    check('The Hungry Tooth runs',runs>=7,runs) check('a turn saves the ship, and a ship that stays is hit',hits>=6,hits)
  end
  -- The Pale Lantern.
  do
    local function meet() local s=start{helm=true} G.clock=60*floor(G.clock/60) while not G.night() do G.clock=G.clock+60 end check('the ghost ship comes',R.call()) local ok=wait(60,function() whole() s.v=0 return R.pale() and R.pale().stage=='ask' end) check('the dead ask',ok and h.flags.sails_met_lantern) check('the fog stays',G.weather.kind=='mist' and G.weather.t>5) return s,R.pale().s end
    local s,e=meet() local hp=s.hp h.pack={} G.give('ladle',1)
    check('the ladle loses its bottom',M.use(h.pack[1])~=false and G.count('ladle')==0 and G.count('ladle_open')==1)
    R.answer 'dry' wait(8,function() whole() return not R.pale() end) check('the ship stays dry',s.hp==hp and h.flags.sails_ladle and G.count('ladle_open')==0 and not R.pale()) check('the charm of breath',G.count('breath_charm')==1) check('they return later',not R.ready 'lantern')
    s,e=meet() hp=s.hp h.pack={} G.give('ladle',1) R.answer 'wet' wait(8,function() whole() return not R.pale() end) check('a whole ladle fills the ship',s.hp<hp*.7 and s.hp>0 and not s.sunk,s.hp)
    s,e=meet() R.answer 'no' check('the dead attack',e.foe and wait(40,function() whole() return s.hp<s.max or s.lash end))
    s,e=meet() check('the dead do not wait for ever',wait(60,function() whole() return R.pale() and R.pale().stage=='war' end))
    s,e=meet() while G.night() do G.clock=G.clock+60 end run(1) check('the first light ends it',not R.pale() and e.gone)
    check('no question without a ship',not R.answer 'dry')
  end

  -- The kraken --------------------------------------------------------------------------------------------------------------
  -- The hero strikes an arm. The blows of the arms and of the head stay real.
  local function strike(m,n) G.hurt(m,n,h,{pure=true}) end
  local function rises() local s=start{helm=true} check('dark water',K.omen(s)) check('fish jump',wait(4,function() return #K.state().fish>0 end)) check('six arms',wait(9,function() whole() s.v=0 K.state().x,K.state().y=s.x,s.y return K.state() and K.state().stage=='arms' end) and #K.state().arms==6) return s,K.state() end
  do
    -- It comes by itself on the way to the southern land, and a ship that leaves the dark water meets nothing.
    local s=start{helm=true,life=true,a=12} R.quiet=1e18 run(.2) R.quiet=1e18
    local came=wait(K.WAIT*4,function() whole() s.v=2 return K.state() end) check('the kraken waits in the open sea',came and K.state().kind=='kraken',came)
    local a=atan2(s.fy,s.fx) wait(12,function() whole() s.wx,s.wy=cos(a),sin(a) World.move(h,s.wx,s.wy) return not K.state() end) check('a ship can leave the dark water',not K.state() and told 'closes behind you',K.state() and K.state().stage)
    run(20) check('it does not come again at once',not K.state())
    -- The arms.
    local f s,f=rises() S.hire(s,{name='Sailor',look='sailor',role='guard'}) S.hire(s,{name='Mate',look='sailor',role='guard'})
    S.unhelm(h) local did={} local held
    local hp,rig=s.hp,s.rig
    wait(300,function() whole() s.hp=max(s.hp,120) s.rig=max(s.rig,.5) for _,m in ipairs(s.crew) do m.hp=m.max end for _,m in ipairs(f.arms) do m.hp=m.max if m.doing then did[m.doing]=true end if m.holds and not m.holds.dead then held=m end end return did.slam and did.sweep and did.wrap and held and held.holds and not held.holds.dead end)
    check('an arm strikes, sweeps, wraps a mast and takes a sailor',did.slam and did.sweep and did.wrap and held,(did.slam and 'slam ' or '')..(did.sweep and 'sweep ' or '')..(did.wrap and 'wrap ' or '')..(held and 'grab' or ''))
    check('the hull takes damage',s.hp<hp)
    local e=held.holds check('the sailor hangs over the sea',e and e.gripped and not e.ship,e and tostring(e.gripped)..tostring(e.ship==s)..tostring(e.dead)) local up=wait(2,function() return (e.air or 0)>0 end) check('he is in the air',up or e.ship==s,tostring(e.air)..tostring(e.ship==s)..tostring(e.dead))
    strike(held,held.max*.2) check('a blow frees him',wait(2,function() whole() return e.ship==s and not e.gripped end) and not e.dead) check('he has some seconds of peace',e.freeT>G.time+5)
    run(1) check('he is back on the deck',e.ship==s and S.open(e.u,e.v),tostring(e.ship==s)..tostring(e.gripped)..tostring(e.dead)..(' %.2f %.2f'):format(e.u or 0,e.v or 0))
    -- A sailor whom nobody helps comes back hurt, and never stays in the sea.
    held=nil wait(90,function() whole() s.hp=max(s.hp,120) for _,m in ipairs(f.arms) do if m.holds then held=m end end return held end)
    if held then e=held.holds local was=e.hp wait(12,function() whole() return not e.gripped end) check('the arm drops him on the deck',e.dead or e.ship==s,tostring(e.ship==s)..tostring(e.gripped)..tostring(e.dead)..e.hp) end
    -- An arm on a mast tears the sails until somebody strikes it.
    s,f=rises() local wrap wait(90,function() whole() s.hp=max(s.hp,120) for _,m in ipairs(f.arms) do if m.doing=='wrap' then wrap=m end end return wrap end) check('an arm holds a mast',wrap)
    rig=s.rig run(2) check('the sails tear',s.rig<rig) strike(wrap,wrap.max*.2) run(.4) check('it lets go',wrap.doing~='wrap')
    -- Four arms, and then the head.
    for i=1,4 do for _,m in ipairs(f.arms) do if not m.dead then strike(m,1e5) break end end run(.3) whole() end
    check('four arms',f.dead==4 and f.stage=='head') check('the head comes up',wait(8,function() whole() return f.head and f.head.stage=='pull' end))
    local d=far(f.head,s) wait(5,function() whole() return false end) check('it pulls the ship to its beak',far(f.head,s)<d-1.5,('%.1f %.1f'):format(d,far(f.head,s)))
    hp=s.hp check('the beak bites',wait(30,function() whole() return s.hp<hp-12 end))
    -- The cannons reach the head, and it goes down after enough hits.
    s.hp=s.max local m=f.head local mh=m.hp
    S.aboard(s,h,.1,.5) S.helm(h)
    local side=m.slot[2] S.fire(s,side,'iron') run(1.5) check('a broadside hits the head',m.hp<mh-60,mh-m.hp)
    wait(40,function() whole() s.hp=max(s.hp,100) return f.head and f.head.stage=='below' end) check('it dives and comes up again',wait(12,function() whole() s.hp=max(s.hp,100) return f.head.stage=='pull' or f.head.stage=='bite' end))
    strike(f.head,1e6) run(3) check('the kraken is dead',not K.state() and h.flags.sails_won_kraken and not G.bossReady 'kraken_head')
    local chest for _,b in ipairs(G.bodies) do if b.name=='Kraken chest' then chest=b end end check('its treasure',chest and #chest.items>=3 and (chest.ship==s or S.sea(chest.x,chest.y))) check('the ship is free',not s.drag)
    local n=0 for _,q in ipairs(G.mobs) do if q.sails and not q.dead then n=n+1 end end check('no arm stays',n==0,n)
    -- Its name.
    s,f=rises() check('nobody knows the name',not G.knowsName 'kraken') local q for _,r in ipairs(N.news.oakes) do if r.learn then q=r end end h.gold=q.price N.hear(q) check('Redcliff sells the name',G.knowsName 'kraken' and h.gold==0)
    local x,fame=0,h.fame G.on('sail',function() end) K.call() run(3) check('the name sends it down',not K.state() and not h.flags.sails_won_kraken and h.flags.sails_named_kraken and h.fame==fame and s.hp>0)
    -- The ship sinks in the fight.
    s,f=rises() S.sink(s) local wet wait(8,function() whole() if not dry() then wet=true end return false end) check('a boat after the kraken',h.boat and not wet and not K.state(),tostring(h.boat)..tostring(wet))
  end
  -- How long the fight takes with a crew of cannons and a hero who strikes with 40 for each second.
  do
    local lost=0
    for n=1,6 do
      local s,f=rises() S.unhelm(h) for i=1,3 do S.hire(s,{name='Sailor',look='sailor',role='guard'}) end
      local t=wait(400,function() whole()
        if s.sunk then return true end
        local f=K.state() if not f then return true end
        local best for _,m in ipairs(f.stage=='arms' and f.arms or {f.head}) do if not m.dead and not m.leaving and not G.sea.deep(m) then best=best or m if m.doing=='wrap' or m.holds then best=m end end end
        if best then strike(best,40*STEP) end
        if f.head and f.head.stage and f.head.stage~='below' and f.head.stage~='rise' then local side=f.head.slot[2] if (s.load[side] or 0)<=0 then S.fire(s,side,'iron') end end
        return false
      end)
      if s.sunk then lost=lost+1 end
      kit.report=kit.report..(n==1 and '. The kraken took' or ',')..(' %.0f s with a hull of %.0f'):format(t or -1,max(0,s.hp))
    end
    check('the hero can beat the kraken',lost<=3,lost)
  end

  -- The black head ----------------------------------------------------------------------------------------------------------------
  do
    local function night() while not G.night() do G.clock=G.clock+60 end end
    local s=start{helm=true,x=99,y=429,life=true} night() R.quiet=1e18 run(.2) R.quiet=1e18
    local came=wait(60,function() whole() night() s.v=min(s.v,1) return K.state() end) check('the sea is still',came and K.state().kind=='black' and G.hush>G.time+2,came)
    check('the black head rises',wait(9,function() whole() return K.state() and K.state().head and K.state().head.stage=='wait' end))
    local m,hp=K.state().head,s.hp check('its hand hits the hull',wait(12,function() whole() return s.hp<hp end))
    -- Each mark of the hand is on the deck, and the hero can leave it.
    local z=wait(12,function() whole() for _,q in ipairs(G.zones) do if q.source==m then return true end end end) check('a mark on the deck',z)
    check('no leaves, no smoke',not K.smoke(s)) G.give('wet_leaves',5) S.unhelm(h) S.aboard(s,h,S.spot(s,K.BASKET[1]-.6,K.BASKET[2]+.3)) check('the fire basket',focus 'smoke',G.focus and G.focus.kind)
    M.do_.smoke(G.focus) run(.3) check('smoke',K.state().smoke>10 and G.count 'wet_leaves'==4)
    local before=m.hp G.hurt(m,50,h,{pure=true}) check('a blind head takes twice the damage',before-m.hp>=99,before-m.hp)
    hp=s.hp h.hp=h.max wait(10,function() return false end) check('a blind head misses',h.hp>h.max*.7 and s.hp>hp-20,h.hp/h.max)
    for _=1,3 do s.smokes=0 K.smoke(s) run(.5) end check('four fires send it home',wait(3,function() return not K.state() end) and h.flags.sails_smoked and not h.flags.sails_won_black)
    s=start{helm=true,x=99,y=429} night() K.still(s) wait(9,function() whole() return K.state().head and K.state().head.stage=='wait' end) strike(K.state().head,1e6) run(3) check('the hero beats it',h.flags.sails_won_black and not K.state())
    s=start{helm=true,x=99,y=429} night() K.still(s) wait(9,function() whole() return K.state().head end) S.sink(s) run(8) check('a boat after the black head',h.boat and not K.state())
  end

  -- The wreck -----------------------------------------------------------------------------------------------------------------------
  do
    local q=B.place check('the place of the wreck',q and World.thing[World.at(q.sea[1],q.sea[2])]>0 and World.block[World.at(q.sea[1],q.sea[2])]~=2)
    local s=start{helm=true,x=q.sea[1]-7,y=q.sea[2]+3} run(.2)
    check('nobody dives without the charm',not B.dive() and h.ship==s)
    G.wear=G.wear local it=G.relic 'breath_charm' h.gear.charm=it G.recalc() check('the charm',B.breathes(h))
    local shown for _=1,10 do run(.1) G.findFocus() end
    check('the hero dives',B.dive() and B.down() and not h.ship and not h.boat and World.clear(h.x,h.y,.26))
    kit.clean() whole() run(5) check('he breathes',h.hp>=h.max*.99) h.gear.charm=nil G.recalc() run(4) check('no breath without the charm',h.hp<h.max*.9 and h.hp>0) h.gear.charm=it G.recalc() whole()
    local cave=require 'places'.dungeons[q.cave] check('two levels',cave.name=='Wreck of the Drowned Queen' and #cave.levels==2)
    -- The save in the wreck.
    M.unpack(M.parse(M.pack())) h=G.hero run(.2) check('the save in the wreck',B.down() and B.breathes(h)) s=S.mine(true) check('the ship waits',s)
    -- The purser and his prize.
    kit.clean() local m=G.spawn('drowned_purser',h.x+2,h.y) G.kill(m,h) run(.2) check('the Tidefork',G.count 'tidefork'==1 or (function() for _,b in ipairs(G.bodies) do for _,i in ipairs(b.items or {}) do if i.id=='tidefork' then return true end end end end)())
    B.surface() check('the hero comes up on his ship',h.ship==s and dry()) check('the deck is free',S.open(h.u,h.v))
    B.dive() S.remove(s) B.surface() check('a boat without a ship',h.boat and dry() and far(h,{x=q.sea[1],y=q.sea[2]})<12)
  end

  -- The small boat at the wreck, and a shade that leaves it.
  do
    local q=B.place local s=start{} S.clear() h.boat=true h.x,h.y=q.sea[1]+2,q.sea[2]+2 h.gear.charm=nil G.recalc()
    check('the small boat near the wreck',pcall(run,1)) h.gear.charm=G.relic 'breath_charm' G.recalc() run(.2)
    check('the boat can dive',focus 'dive') check('he dives from the boat',B.dive() and not h.boat) h.shade=true B.surface() check('a shade gets no boat',not h.boat and not h.ship) run(1)
    check('a shade does not dive',not B.dive()) h.shade=nil
  end
  -- The Red Widow is as fast under the hero, and only one of her sails.
  do
    local s=start{} local e=R.raise(R.patrol.widow,X0,Y0-5.4,0) local top=e.top
    e.won=true S.leave(h) S.aboard(e,h,.1,.5) R.keep(e) run(1) check('a kept Red Widow stays fast',e.mine and abs(e.top-top)<.05,('%.2f %.2f'):format(e.top,top))
    check('there is one Red Widow',not R.sails(R.patrol.widow)) s=reload()
    for _,k in ipairs(S.list) do if k.style==e.style then e=k end end check('the save keeps her speed',abs(e.top-top)<.05,e.top)
  end

  -- The save ------------------------------------------------------------------------------------------------------------------------------
  do
    -- The hero saves in the middle of a fight on two decks.
    local s=start{helm=true,life=true} R.quiet=1e18 local e=R.raise(R.patrol.widow,X0,Y0-5.4,0) S.board(s,e) wait(14,function() whole() return s.plank and s.plank.t>=1 end)
    s.scars,e.scars=s.scars,e.scars S.hurt(s,120,e,X0+1,Y0-1.5) S.tear(s,.4) S.hurt(e,90,h,e.x,e.y+1.5) S.tear(e,.8) S.scar(s) S.scar(e)
    local a,b={s.hp,s.rig,#(s.holes or {})},{e.hp,e.rig}
    M.unpack(M.parse(M.pack())) h=G.hero s=S.mine(true) e=R.of 'widow'
    check('both ships are in the save',s and e and #S.list==2) check('the damage stays',abs(s.hp-a[1])<1.5 and abs(s.rig-a[2])<.02 and abs(e.hp-b[1])<1.5 and abs(e.rig-b[2])<.02,('%.1f %.1f'):format(s.hp,a[1]))
    check('the hero stands on a deck',h.ship and dry()) run(1.2) check('the fight goes on',s.lash==e and e.captain and e.fame=='widow' and e.shotFor and #e.crew>=4,#e.crew)
    -- In the fight against the kraken, and while the dead ask.
    s=rises() M.unpack(M.parse(M.pack())) h=G.hero run(1) check('a save in the fight against the kraken',h.ship and dry() and not K.state()) local n=0 for _,q in ipairs(G.mobs) do if q.sails then n=n+1 end end check('no arm comes from the save',n==0,n)
    s=start{helm=true} while not G.night() do G.clock=G.clock+60 end R.call() wait(60,function() whole() s.v=0 return R.pale() and R.pale().stage=='ask' end) M.unpack(M.parse(M.pack())) h=G.hero run(2) check('a save with the ghost ship',h.ship and dry() and not R.pale())
    -- On the plank, in the small boat, and with a fuse that burns.
    s=start{} e=R.raise(R.patrol.pearl,X0,Y0-5.4,0) S.board(s,e) wait(14,function() whole() return s.plank and s.plank.t>=1 end) S.cross(h) run(.4) M.unpack(M.parse(M.pack())) h=G.hero run(2) check('a save on the plank',dry() and (h.ship or h.boat or h.cross))
    s,e=beat 'middle' R.scuttle(e) run(2) M.unpack(M.parse(M.pack())) h=G.hero check('a save with a fuse',wait(24,function() whole() return h.boat or h.ship and h.ship.mine end) and dry()) run(14) check('nobody is in the water',dry())
    -- A damaged save loses only the wrong part.
    s=start{} h.sails={back={widow='x',tooth=-4},stock={gull={salt='a',silk=9},moon={}},seen=7,jobs={{kind='load',from='gull',to='nowhere'},{kind='escort',from='gull',to='reed',pay=9,ends=1e9,id=3}},count={beaten='no'}}
    s.cargo={salt=1e9,moon=4} s=reload() local st=W.state() check('a damaged save',s and not next(st.back) and not (st.stock.gull or {}).salt and #st.jobs==1 and not st.count.beaten and not s.cargo.moon and (s.cargo.salt or 0)<=99)
    run(3) for i=1,#st.jobs do st.jobs[i]=nil end
    -- A new game after an old one starts without the state of the old one.
    h=kit.new() check('a new game',not next(W.state().back) and #W.state().jobs==0 and not K.state() and not R.pale())
  end

  -- The two books and the talk ----------------------------------------------------------------------------------------------------------------
  do
    local rows=0 for _,p in ipairs(X.book) do if p.id=='sails' then for _,q in ipairs(p.rows) do rows=rows+1 check('the page '..q.id,#q.name>0 and #q.text>0 and pcall(q.have,h) and (not q.look or require 'cast'[q.look])) end end end check('the Book of Deeds',rows>=12,rows)
    local names for _,p in ipairs(X.names) do if p.id=='sails' then names=p end end check('the Book of Names',names and #names.rows==4)
    for _,q in ipairs(names.rows) do check('the rule of '..q.id,q.sign and q.against and #q.against>8 and require 'cast'[q.look]) end
    for id,l in pairs(N.news) do check('a harbour for the news of '..id,L.harbour[id]) for _,q in ipairs(l) do check('the news '..q.id,#q.title>0 and #q.text>20 and (not q.hint or R.fames[q.hint])) end end
    for _,id in ipairs{'tidefork','kraken_hide','breath_charm','still_eye','ladle','ladle_open','black_flag','wet_leaves','widow_flag','tooth_flag','lantern_flag'} do check('the item '..id,X.items[id]) end
  end
  print(kit.report)
end
