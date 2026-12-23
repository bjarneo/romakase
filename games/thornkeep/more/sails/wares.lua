-- Trade at sea: the items of the pack, the cargo of a ship, the prices of each harbour, contracts, and what a shipwright can fit.
local W={}
local floor,ceil,min,max,abs,sqrt,sin=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin
local rnd=math.random
local L=require 'more.sails.lanes'
local GOLD,GOOD,BAD='ffda48','aade78','ff6a7a'

-- Goods --------------------------------------------------------------------------------------
-- base is the price of one load. The table at tells how much a harbour pays: below 1 it makes the thing, and above 1 it needs it.
W.goods={
  {id='salt',name='Salt',base=14,text='Fish stays good in it.',at={gull=.62,pike=1.08,reed=1.42,tide=1.3,oakes=1}},
  {id='grain',name='Grain',base=18,text='Sacks of barley and rice.',at={gull=.84,pike=1.4,reed=.64,tide=1.1,oakes=1.22}},
  {id='timber',name='Timber',base=24,text='Long pine from the cold coast.',at={gull=1.08,pike=.62,reed=1.3,tide=1.46,oakes=1.12}},
  {id='iron',name='Iron',base=38,text='Bars from the hills behind Whitepike.',at={gull=1.3,pike=.66,reed=1.44,tide=1.12,oakes=1.24}},
  {id='cloth',name='Cloth',base=34,text='Bales of blue and red cloth.',at={gull=1.06,pike=1.42,reed=1.12,tide=1.2,oakes=.64}},
  {id='glass',name='Glass',base=52,text='It breaks when you look at it.',at={gull=1.18,pike=1.24,reed=1.36,tide=.68,oakes=1.02}},
  {id='spice',name='Spice',base=70,text='The whole hold smells of it for a year.',at={gull=1.28,pike=1.48,reed=.64,tide=1.08,oakes=1.16}},
  {id='silk',name='Silk',base=96,text='One bale is worth a cow.',at={gull=1.26,pike=1.36,reed=1.14,tide=.7,oakes=.86}},
}
W.good={}
for i,q in ipairs(W.goods) do q.n=i W.good[q.id]=q end
local ROOM={cutter=16,brig=28,pirate=38,trader=56,royal=40,ghost=30,own=40}

-- Fittings. need is a flag that the hero must have, and cost is the price at a shipwright.
W.heads={
  {id='stag',name='Stag',cost=60,text='The old sign of the Vale.'},
  {id='swan',name='Swan',cost=240,swift=.04,text='The ship is 4% faster.'},
  {id='lion',name='Lion',cost=420,power=.06,text='The cannons do 6% more damage.'},
  {id='skull',name='Skull',cost=180,need='sails_flag',hint='Take the flag of a pirate first.',quick=.05,text='The crew loads 5% faster.'},
  {id='widow',name='Red Veil',cost=300,need='sails_won_widow',hint='The Red Widow wears it.',swift=.07,text='The ship is 7% faster.'},
  {id='jaw',name='Iron Jaw',cost=300,need='sails_won_tooth',hint='The Hungry Tooth wears it.',ram=.5,text='A ram hits 50% harder.'},
  {id='maid',name='Pale Maid',cost=300,need='sails_won_lantern',hint='The Pale Lantern wears it.',guard=.06,text='The hull takes 6% less damage.'},
  {id='kraken',name='Kraken',cost=500,need='sails_won_kraken',hint='Something in the open sea wears it.',guard=.1,power=.05,text='The hull takes 10% less damage, and the cannons do 5% more.'},
}
W.fits={
  {id='sails',name='Storm sails',cost=700,swift=.1,cloth=.35,text='Tight cloth. The ship is 10% faster, and chain shot tears it less.'},
  {id='plates',name='Iron plates',cost=1100,hull=90,text='Bands of iron over the oak. The hull is stronger by 90.'},
  {id='long',name='Long cannons',cost=900,range=.16,text='The balls fly 16% farther.'},
  {id='brass',name='Brass cannons',cost=1300,power=.18,text='The cannons do 18% more damage.'},
  {id='tackle',name='Quick tackle',cost=650,quick=.16,text='The crew loads 16% faster.'},
  {id='beak',name='Iron beak',cost=800,need='sails_won_tooth',hint='The Hungry Tooth carries one.',ram=1,text='A ram for the bow. It hits twice as hard, and your own bow stays whole.'},
}
W.head,W.fit={},{}
for _,q in ipairs(W.heads) do W.head[q.id]=q end
for _,q in ipairs(W.fits) do W.fit[q.id]=q end
-- The hero can buy these ships.
W.hulls={{kind='cutter',style='own',name='Cutter',cost=900,k=.78,hp=170,top=6,guns=2,cloth=.8,text='One mast, two cannons on each side and room for 18 loads. It is quick.'},
  {kind='own',style='own',name='Tall ship',cost=2800,text='Three masts, four cannons on each side and room for 40 loads.'}}

-- State ----------------------------------------------------------------------------------------------
local G,S
local function flags() return G.hero.flags end
local function num(v,lo,hi,other) if type(v)=='number' and v>=lo and v<=hi then return v end return other end
-- The state of the hero. A damaged save loses only the wrong part.
function W.state()
  local h=G.hero
  local s=h.sails
  if type(s)~='table' then s={} h.sails=s end
  for _,k in ipairs{'back','stock','seen','jobs','count'} do if type(s[k])~='table' then s[k]={} end end
  return s
end
local function mend()
  local s=W.state()
  for id,t in pairs(s.back) do if not num(t,0,(G.hero.play or 0)+30*G.DAYTIME) then s.back[id]=nil end end
  for id,n in pairs(s.count) do if not num(n,0,1e6) then s.count[id]=nil end end
  for h,l in pairs(s.stock) do if not L.harbour[h] or type(l)~='table' then s.stock[h]=nil else for g,v in pairs(l) do if not (W.good[g] and num(v,-2,2)) then l[g]=nil end end end end
  for h,l in pairs(s.seen) do if not L.harbour[h] or type(l)~='table' then s.seen[h]=nil else for g,v in pairs(l) do if not (W.good[g] and num(v,0,1e5)) then l[g]=nil end end end end
  local jobs={}
  for _,q in ipairs(s.jobs) do
    if type(q)=='table' and L.harbour[q.from] and L.harbour[q.to] and num(q.pay,0,1e5) and num(q.ends,0,1e12) and (q.kind=='escort' or q.kind=='load' and W.good[q.good] and num(q.n,1,99)) and #jobs<2 then
      q.d=num(q.d,0,1e4,0) q.hits=num(q.hits,0,9,0) q.id=tostring(q.id) jobs[#jobs+1]=q
    end
  end
  s.jobs,s.stockT=jobs,num(s.stockT,0,1e12,G.hero.play or 0)
end
function W.count(id,n) local c=W.state().count c[id]=(c[id] or 0)+(n or 0) return c[id] end

-- Cargo ----------------------------------------------------------------------------------------------
function W.room(s) return s.hold or ROOM[s.kind] or 30 end
function W.load(s)
  local n=0
  for _,v in pairs(s.cargo or {}) do n=n+v end
  if s.mine then for _,q in ipairs(W.state().jobs) do if q.kind=='load' then n=n+q.n end end end
  return n
end
function W.space(s) return max(0,W.room(s)-W.load(s)) end
-- Put loads into a ship, or take them out with a negative number. Return the number that moved.
function W.stow(s,id,n)
  s.cargo=s.cargo or {}
  local have=s.cargo[id] or 0
  n=n>0 and min(n,W.space(s)) or max(n,-have)
  s.cargo[id]=have+n>0 and have+n or nil
  return n
end
-- The ship of the hero that lies in a harbour.
function W.docked(id)
  local q=L.harbour[id]
  local best,t=42*42
  for i=1,#S.list do local s=S.list[i] if s.mine and not s.sunk then
    local d=min((s.x-q.dock[1])^2+(s.y-q.dock[2])^2,(s.x-q.road[1])^2+(s.y-q.road[2])^2)
    if d<best then best,t=d,s end
  end end
  return t
end
function W.here(x,y)
  local h=G.hero
  x,y=x or h.x,y or h.y
  local best,t=40*40
  for _,q in ipairs(L.harbours) do local d=(q.dock[1]-x)^2+(q.dock[2]-y)^2 if d<best then best,t=d,q end end
  return t
end

-- Prices ---------------------------------------------------------------------------------------------
local function day() return (G.hero.play or 0)/G.DAYTIME end
-- What the hero bought or sold changes the price of a harbour. The change goes away in three days.
local function settle()
  local s,t=W.state(),G.hero.play or 0
  local k=max(0,1-(t-(s.stockT or t))/(3*G.DAYTIME))
  if k>=.999 then return s end
  for _,l in pairs(s.stock) do for g,v in pairs(l) do v=v*k l[g]=abs(v)>.004 and v or nil end end
  s.stockT=t
  return s
end
function W.price(harbour,id)
  local q,g=L.harbour[harbour],W.good[id]
  local s=settle()
  local d=day()
  local drift=1+.09*sin(d*2.1+q.n*2.7+g.n*1.9)+.05*sin(d*4.7+q.n*5.1+g.n*3.3)
  return g.base*g.at[harbour]*drift*(1+((s.stock[harbour] or {})[id] or 0))
end
function W.ask(harbour,id) return max(1,ceil(W.price(harbour,id)*1.05)) end
function W.bid(harbour,id) return max(1,floor(W.price(harbour,id)*.95)) end
-- The master of the harbour tells each price once, and the hero keeps it in mind.
function W.note(harbour)
  local l={}
  for _,g in ipairs(W.goods) do l[g.id]=floor(W.price(harbour,g.id)+.5) end
  W.state().seen[harbour]=l
end
local function press(harbour,id,k) local s=W.state() local l=s.stock[harbour] or {} s.stock[harbour]=l l[id]=max(-.6,min(.8,(l[id] or 0)+k)) end
function W.buy(harbour,id,n)
  local s,h=W.docked(harbour),G.hero
  if not s then G.say('Your ship does not lie in this harbour.',BAD) G.sound('deny') return 0 end
  local done=0
  while done<n and W.space(s)>0 do
    local p=W.ask(harbour,id)
    if h.gold<p then break end
    h.gold=h.gold-p W.stow(s,id,1) press(harbour,id,.006) done=done+1
  end
  if done==0 then G.say(W.space(s)<1 and 'The hold is full.' or 'You need '..W.ask(harbour,id)..' gold.',BAD) G.sound('deny') else G.sound('coin') h.dirty=true end
  return done
end
function W.sell(harbour,id,n)
  local s,h=W.docked(harbour),G.hero
  local have=s and (s.cargo or {})[id] or 0
  local done,sum=0,0
  while done<n and have-done>0 do
    local p=W.bid(harbour,id)
    h.gold=h.gold+p sum=sum+p W.stow(s,id,-1) press(harbour,id,-.007) done=done+1
  end
  if done==0 then G.sound('deny') return 0,0 end
  G.sound('coin') W.count('sold',done) h.dirty=true
  if W.count('earned',sum)>=2000 then flags().sails_trader=true end
  return done,sum
end

-- Contracts ---------------------------------------------------------------------------------------------
-- A harbour offers two loads and one escort. They depend on the day, so they stay the same until the morning.
local function dice(seed) return function(n) seed=(seed*16807+11)%2147483647 return floor(seed/2147483647*n)+1 end end
local ways={}
function W.way(a,b)
  local k=a..b
  if not ways[k] then
    local p,q=L.harbour[a].road,L.harbour[b].road
    ways[k]=L.way(p[1],p[2],q[1],q[2]) or {{p[1],p[2]},{q[1],q[2]}}
  end
  return ways[k]
end
W.far=function(a,b) return L.long(W.way(a,b)) end
function W.offers(harbour)
  local d=floor(day())
  local r=dice(7+d*131+L.harbour[harbour].n*977)
  for _=1,3 do r(9) end
  local out={}
  local function other() local q repeat q=L.harbours[r(#L.harbours)] until q.id~=harbour return q.id end
  for k=1,2 do
    local good,to
    -- The harbour sends what it makes to a harbour that needs it.
    for _=1,12 do good,to=W.goods[r(#W.goods)],other() if good.at[harbour]<1 and good.at[to]>1.05 then break end end
    local n=6+r(3)*3
    local far=W.far(harbour,to)
    out[k]={id=d..harbour..k,kind='load',from=harbour,to=to,good=good.id,n=n,pay=floor(n*good.base*.42+far*.55),time=floor(520+far*1.1)}
  end
  local to=other()
  out[3]={id=d..harbour..3,kind='escort',from=harbour,to=to,pay=floor(140+W.far(harbour,to)*.95),time=9999}
  local s=W.state()
  for i=#out,1,-1 do if s.taken and s.taken[out[i].id] then table.remove(out,i) else for _,q in ipairs(s.jobs) do if q.id==out[i].id then table.remove(out,i) break end end end end
  return out
end
function W.accept(harbour,o)
  local s=W.docked(harbour)
  local st=W.state()
  if not s then G.say('Bring your ship to this harbour first.',BAD) G.sound('deny') return false end
  if #st.jobs>=2 then G.say('You carry two contracts already.',BAD) G.sound('deny') return false end
  if o.kind=='escort' then for _,q in ipairs(st.jobs) do if q.kind=='escort' then G.say('One trader already waits for you.',BAD) G.sound('deny') return false end end end
  if o.kind=='load' and W.space(s)<o.n then G.say('The hold has no room for '..o.n..' loads.',BAD) G.sound('deny') return false end
  local q={id=o.id,kind=o.kind,from=o.from,to=o.to,good=o.good,n=o.n,pay=o.pay,ends=G.hero.play+o.time,d=0,hits=0}
  st.jobs[#st.jobs+1]=q
  st.taken=type(st.taken)=='table' and st.taken or {}
  for id in pairs(st.taken) do if tonumber(id:match'^%d+') and tonumber(id:match'^%d+')<floor(day()) then st.taken[id]=nil end end
  st.taken[o.id]=1
  G.sound('ship_plank') G.hero.dirty=true
  if o.kind=='load' then G.say('The crew stows '..o.n..' loads of '..W.good[o.good].name:lower()..' for '..L.harbour[o.to].name..'.',GOOD) else G.say('A trader waits before the pier. Stay near it.',GOOD) end
  return q
end
local function close(q) local l=W.state().jobs for i=#l,1,-1 do if l[i]==q then table.remove(l,i) end end end
W.close=close
function W.pay(q,line)
  local h=G.hero
  close(q)
  h.gold,h.fame,h.done=h.gold+q.pay,h.fame+8,(h.done or 0)+1
  h.honour=h.honour+4
  W.count(q.kind,1) flags().sails_contract=true
  G.sound('triumph') G.say(line..' You get '..q.pay..' gold.',GOLD) h.dirty=true
end
function W.fail(q,line) close(q) G.hero.honour=G.hero.honour-6 G.sound('deny') G.say(line,BAD) end
-- The hero gives a contract back. A trader without an escort goes on alone.
function W.giveUp(q)
  for i=1,#S.list do local s=S.list[i] if s.contract==q then s.contract,s.job,s.mind,s.leaves=nil,nil,nil,G.time+50 end end
  W.fail(q,q.kind=='load' and 'The loads go back to the harbour.' or 'The trader looks for another escort.')
end
-- The tiles that a crew sails with a full hold when its captain is not on board.
W.ALONE=70
-- Empty a hold. The contracts for a load are lost with it.
function W.dump(s)
  s.cargo={}
  local l=W.state().jobs
  for i=#l,1,-1 do if l[i].kind=='load' then W.fail(l[i],'The goods for '..L.harbour[l[i].to].name..' are gone.') end end
end
function W.deliver(harbour,q)
  if q.kind~='load' or q.to~=harbour then return false end
  if not W.docked(harbour) then G.say('Your ship does not lie in this harbour.',BAD) G.sound('deny') return false end
  W.pay(q,'The '..W.good[q.good].name:lower()..' is dry and complete.')
  return true
end

-- Fittings ------------------------------------------------------------------------------------------------
-- s.gear names the parts. The function gives the ship their look and their effect.
function W.dress(s)
  local g=s.gear or {}
  local fit,power,quick,range,swift,ram,guard,cloth={},1,1,1,1,1,1,1
  local any
  local function add(q)
    if not q then return end
    any=true
    power,quick,range,swift,ram,guard,cloth=power+(q.power or 0),quick-(q.quick or 0),range+(q.range or 0),swift+(q.swift or 0),ram+(q.ram or 0),guard-(q.guard or 0),cloth+(q.cloth or 0)
  end
  if g.head and W.head[g.head] then add(W.head[g.head]) fit.head=g.head end
  for _,q in ipairs(W.fits) do if g[q.id] then add(q) end end
  if g.plates then fit.plates=0x5a5e6c end
  if g.brass then fit.brass=0xe8b04a elseif g.long then fit.brass=0x6a6e7c end
  if g.beak then fit.beak=0x7a7e8c end
  if s.masts then fit.masts,fit.set,fit.lone,fit.guns=s.masts,s.masts==1 and {2} or nil,s.masts==1 and 113 or nil,s.guns any=true end
  s.fit=any and fit or nil
  s.fitted=(s.fitted or 0)+1
  s.power,s.quick,s.long,s.swift,s.beak,s.ramming,s.sturdy=power,quick,range,swift,g.beak and true or nil,ram,guard
  s.cloth=(s.cloth0 or S.kinds[s.kind].cloth or 1)*cloth
  if s.mine then s.top=(s.pace or S.kinds[s.kind].top)*swift end
end
function W.fitOn(s,q)
  s.gear=s.gear or {}
  if W.head[q.id]==q then s.gear.head=q.id else s.gear[q.id]=true end
  if q.hull then s.max,s.hp=s.max+q.hull,s.hp+q.hull end
  W.dress(s)
end
-- Build a new ship for the hero in the water near a place.
function W.build(row,x,y)
  local s=S.new(row.kind,x,y,{mine=true,style=row.style,k=row.k,max=row.hp,name='Sea Briar',reach=26})
  if not s then return end
  s.pace,s.guns,s.cloth0=row.top,row.guns or s.guns,row.cloth
  if row.guns==2 then s.masts,s.hold=1,18 end
  W.dress(s)
  for i=1,2 do S.hire(s,{role='sailor',name='Sailor',look='sailor'}) end
  return s
end

-- Items --------------------------------------------------------------------------------------------------------
function W.data(X,kit)
  local add=kit.add
  X.powers.gills='sum'
  X.traits[#X.traits+1]={'gills','You breathe below the water','8ff0ff'}
  kit.weapon('tidefork','Tidefork','tidefork',2600,28,43,1.2,2.7,'spears',{style='spear',hands=2,w=7,might=48,brace=true,pierce=true,named=true,fixed={cold=6,haste=8,hp=24},text='The Drowned Queen dropped it when her ship went down. The tide still pulls at it.'})
  kit.armour('kraken_hide','Kraken Hide','kraken_hide','shield',1900,9,6,{block=.3,might=36,named=true,snare=1.2,fixed={hp=30,ward=4},text='The suckers still hold on to a blade.'})
  add('breath_charm','Charm of Breath','breath_charm','jewel',1200,.1,{slot='charm',gills=1,text='A shell with a sound like a sleeping child. With it, you breathe below the water.'})
  add('still_eye','The Still Eye','still_eye','jewel',1100,.1,{slot='charm',named=true,fixed={wit=9,crit=6,ward=6},text='The black head looked at you with it. Now you look back.'})
  add('ladle','Ladle','ladle','tool',6,.4,{text='A long spoon for soup and for water. Use it to knock its bottom out.',use=function(it,h) return W.knock(it,h) end})
  add('ladle_open','Ladle without a Bottom','ladle_open','tool',2,.3,{text='Nobody can fill a boat with it. The dead do not see that.'})
  add('black_flag','Black Flag','black_flag','good',70,.6,{stack=true,text='Raise it in the cabin of your ship. Pirates let you pass, and the harbours close.'})
  kit.supply('wet_leaves','Wet Leaves','wet_leaves',3,.2,{text='They make more smoke than fire. Sailors keep a bundle for the fire basket.'})
  kit.make('wet_leaves',3,'brew','alchemy',4,{{'frostfern',1}})
  add('widow_flag','Flag of the Red Widow','widow_flag','key',0,.5,{text='A torn heart on black cloth. It smells of smoke.'})
  add('tooth_flag','Flag of the Hungry Tooth','tooth_flag','key',0,.5,{text='Two rows of teeth. Some of them are real.'})
  add('lantern_flag','Flag of the Pale Lantern','lantern_flag','key',0,.5,{text='It is always wet, and it moves without a wind.'})
  local function more(role,...) local s=X.shops[role] if s then s.more=s.more or {} for _,id in ipairs{...} do s.more[#s.more+1]=id end end end
  more('goods','ladle') more('inn','ladle') more('heal','wet_leaves')
  X.shops.harbour={sell={'ladle','wet_leaves','lead_shot','boat','rod'},buy={'good','jewel','map','tool'},teach={},pages={'Cargo','Contracts','News'}}
  X.shops.boat.pages=X.shops.boat.pages or {} table.insert(X.shops.boat.pages,'Shipyard')
end
-- One blow, and the ladle has no bottom.
function W.knock(it,h)
  for i,q in ipairs(h.pack) do if q==it then
    if (it.n or 1)>1 then it.n=it.n-1 else table.remove(h.pack,i) end
    G.add(G.item('ladle_open')) G.sound('anvil') G.say('You knock the bottom out of the ladle.',GOOD) h.dirty=true
    return true
  end end
end

function W.game(game,kit)
  G,S=game,require 'ship'
  W.S=S
  -- The save keeps the cargo, the parts and the flag of a ship.
  S.keeps[#S.keeps+1]={
    save=function(s,q) q.cargo,q.gear,q.black=s.cargo and next(s.cargo) and s.cargo or nil,s.gear and next(s.gear) and s.gear or nil,s.black and true or nil q.pace,q.guns,q.cloth0,q.masts,q.hold=s.pace,s.guns~=S.kinds[s.kind].guns and s.guns or nil,s.cloth0,s.masts,s.hold end,
    load=function(s,q)
      s.cargo={}
      if type(q.cargo)=='table' then for id,n in pairs(q.cargo) do if W.good[id] and num(n,1,99) then s.cargo[id]=floor(n) end end end
      s.gear={}
      if type(q.gear)=='table' then for id,v in pairs(q.gear) do if id=='head' and W.head[v] then s.gear.head=v elseif W.fit[id] and v==true then s.gear[id]=true end end end
      s.black=q.black==true or nil
      s.pace,s.cloth0,s.hold=num(q.pace,1,9),num(q.cloth0,.2,3),num(q.hold,4,99)
      if num(q.guns,2,4) then s.guns=floor(q.guns) end
      if q.masts==1 or q.masts==2 then s.masts=q.masts end
      W.dress(s)
    end}
  G.on('new',function() G.hero.sails=nil W.state() end)
  G.on('load',mend)
  -- A prize keeps its own kind, and the hero can fit it later. The goods in its hold stay.
  G.on('ship_taken',function(s) W.dress(s) end)
  G.on('ship_sunk',function(s)
    if not s.mine then return end
    local l=W.state().jobs
    for i=#l,1,-1 do if l[i].kind=='load' then W.fail(l[i],'The goods for '..L.harbour[l[i].to].name..' lie at the bottom of the sea.') end end
  end)
  local slow=0
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=1
    local l=W.state().jobs
    for i=#l,1,-1 do if G.hero.play>l[i].ends and l[i].kind=='load' then W.fail(l[i],'The contract for '..L.harbour[l[i].to].name..' came too late. The goods stay with the harbour.') end end
  end)
end
function W.deeds(M,kit)
  local G=W.G
  for _,p in ipairs(require 'places'.people) do if p.role=='harbour' then for _,q in ipairs(L.harbours) do if (q.dock[1]-p.x)^2+(q.dock[2]-p.y)^2<9 then q.master=p.name end end end end
  -- A black flag before the pier closes the shops of a harbour.
  local talk=M.do_.talk
  function W.closed(x,y)
    for i=1,#S.list do local s=S.list[i] if s.mine and s.black and not s.sunk and (s.x-x)^2+(s.y-y)^2<48*48 then return s end end
  end
  M.do_.talk=function(f)
    local m=f.mob
    local own=m and m.npc and not m.pet and m.npc.role
    if own and not G.hero.shade and not m.crew and G.hero.y<require 'defs'.LAND and (require 'data'.shops[own] or own=='bank') and W.closed(m.x,m.y) then
      G.face(m,G.hero.x,G.hero.y) G.speak(m,own=='harbour' and 'A black flag lies before my pier. Take it down, or sail on.' or 'We do not sell to pirates. Take that flag down.') G.sound('deny')
      return
    end
    return talk(f)
  end
  -- A ship that comes when the hero calls has no captain on board. Her crew does not take a full hold past the pirates,
  -- so trade needs a voyage. The hero can still get his ship, and the window tells him the price.
  local hail=M.do_.hail
  M.do_.hail=function(f)
    local s=S.mine()
    if s and not f.empty and W.load(s)>0 and (s.x-G.hero.x)^2+(s.y-G.hero.y)^2>W.ALONE^2 then G.open('sails_hail',s) return end
    return hail(f)
  end
  -- Only the master of Tidewick has a charm of breath.
  G.on('stock',function(role,stock) if role=='harbour' then local q=W.here() if q and q.id=='tide' then table.insert(stock,1,G.relic('breath_charm')) end end end)
end
return W
