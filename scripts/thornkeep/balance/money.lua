-- The trades and the gains of Norn as lists. No player and no rules test loads this file.
-- Run from the repository root:
--   luajit scripts/thornkeep/balance/money.lua            All lists.
--   luajit scripts/thornkeep/balance/money.lua trades     One list: trades, items, loot, services or skills.
package.path='games/thornkeep/?.lua;scripts/?.lua;'..package.path
local World,D,X=require 'world',require 'defs',require 'data'
local f=assert(io.open('games/thornkeep/world.bin','rb'))
World.load(f:read '*a') f:close()
local G,M=require 'game',require 'deeds'
local P=World.places
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
G.open=function() end
require('more.sails').empty=true
math.randomseed(4)
G.new(1,{name='Test'})
local h=G.hero
for _,s in ipairs(X.skills) do h.mode[s.id]='hold' end
local L={}
local function sorted(t) local l={} for k in pairs(t) do l[#l+1]=k end table.sort(l) return l end

-- Who sells an item ------------------------------------------------------------------------
local sold={}
for role,s in pairs(X.shops) do for _,list in ipairs{s.sell or {},s.more or {}} do for _,id in ipairs(list) do sold[id]=sold[id] or role end end end
-- The members of a group such as gem.
local function members(id) return X.groups[id] or {id} end
-- A smith pays attention to the honour and to fine clothes. best is the hero with the best price.
local function deal(best) h.honour=best and 375 or 0 h.worn.deal=best and 20 or 0 h.worn.thrift=best and (tonumber(os.getenv 'TK_THRIFT') or 0) or 0 end
local function buyable(id)
  local best,who
  -- The shops sell the ore of a metal, and the forge makes the metal from it.
  if not sold[id] and not X.groups[id] then for _,r in ipairs(X.recipes) do if r.id==id and #r.parts==1 and sold[r.parts[1][1]] then return M.price(G.item(r.parts[1][1]))*r.parts[1][2]/(r.n or 1),id end end end
  for _,k in ipairs(members(id)) do if sold[k] then local c=M.price(G.item(k,1,(X.items[k].metal or X.items[k].kind=='weapon') and {mat='iron'} or nil)) if not best or c<best then best,who=c,k end end end
  return best,who
end
-- The most uses that a recipe skill needs from 60 to 99 with the best recipe that the hero can make.
local function work(id)
  h.mode[id]='raise' h.skills[id]=60 math.randomseed(3)
  local n=0
  while h.skills[id]<99 and n<20000 do
    local best for _,r in ipairs(X.recipes) do if r.skill==id and r.diff<=h.skills[id]+14 and (not best or r.diff>best.diff) then best=r end end
    if not best then break end
    n=n+1 G.train(id,M.lesson and M.lesson(best,best.diff) or best.diff+6,1.9)
  end
  h.mode[id]='hold' return n
end
local function buyer(it) for role,s in pairs(X.shops) do if s.buy and M.buys(role,it) then return role end end end

-- Make goods from parts of the shops and sell them ----------------------------------------------
function L.trades()
  print('== A hero with skill 100 buys all parts, makes the item and sells it. Gold for each item, for a plain hero and for one with the best price.')
  local rows={}
  for _,r in ipairs(X.recipes) do for _,mat in ipairs(r.parts[1][1]=='metal' and {'iron','copper','silver','ember','frost'} or {'none'}) do
    local metal
    local cost={0,0}
    local ok=true
    for _,p in ipairs(r.parts) do
      for n=1,2 do
        deal(n==2)
        local c,who=buyable(p[1]=='metal' and mat or p[1])
        if not c then ok=false break end
        cost[n]=cost[n]+c*p[2]
        if p[1]=='metal' then metal=who end
      end
    end
    if ok then
      for id in pairs(h.skills) do h.skills[id]=100 end
      local gain={}
      for n=1,2 do
        deal(n==2)
        local sum,count=0,60
        for _=1,count do
          h.pack={} h.gold=0
          for _,p in ipairs(r.parts) do local _,who=buyable(p[1]=='metal' and mat or p[1]) G.give(who,p[2]) end
          local it=M.make(r,metal)
          if type(it)=='table' and it.id and buyer(it) then sum=sum+M.price(it,true)*(it.n or 1) end
          deal(n==2)
        end
        gain[n]=sum/count
      end
      rows[#rows+1]={r.id..(mat~='none' and mat~='iron' and ' '..mat or ''),r.station,cost[1],gain[1],cost[2],gain[2]}
    end
  end end
  table.sort(rows,function(a,b) return a[6]-a[5]>b[6]-b[5] end)
  print('item                 station   buys  sells  | best price: buys  sells  gain')
  for _,r in ipairs(rows) do print(('%-20s %-8s %5d %6.1f  | %5d %6.1f %6.1f %s'):format(r[1],r[2],r[3],r[4],r[5],r[6],r[6]-r[5],r[4]>r[3] and 'FREE GOLD' or r[6]>r[5] and 'free gold with the best price' or '')) end
end

-- Sources and uses -----------------------------------------------------------------------------------
-- The text of all files of the game tells which names a pack gives or takes in its rules.
local text
local function source()
  if text then return text end
  local l={}
  for file in io.popen("find games/thornkeep -name '*.lua' ! -name atlas.lua ! -name places.lua"):lines() do local q=io.open(file) l[#l+1]=q:read '*a' q:close() end
  text=table.concat(l,'\n') return text
end
local function mentions(id) local n=0 for _ in source():gmatch("'"..id.."'") do n=n+1 end return n end
function L.items()
  local from,used={},{}
  local function get(id,why) from[id]=from[id] or why end
  for id,role in pairs(sold) do get(id,'shop '..role) end
  for _,r in ipairs(X.recipes) do get(r.id,'recipe') for _,p in ipairs(r.parts) do for _,k in ipairs(members(p[1])) do used[k]=used[k] or 'recipe '..r.id end end end
  for id,c in pairs(X.creatures) do for _,d in ipairs(c.drops or {}) do get(d[1],'drop of '..id) end if c.relic then get(c.relic,'relic of '..id) end end
  for _,b in ipairs(X.lords) do get(b.weapon,'lord') end
  for _,s in ipairs(X.spells) do for _,p in ipairs(s.parts or {}) do used[p[1]]=used[p[1]] or 'spell' end end
  -- What the land gives: rocks, plants and trees.
  for _,k in ipairs(D.things) do if k.ore then get(k.ore,'rock') end if k.gives then get(k.gives,'plant') end end
  -- What the hero finds by chance.
  math.randomseed(9) for tier=1,6 do for _=1,4000 do get(G.loot(tier).id,'loot') end end
  print('== Recipes with a part that no shop sells, no creature drops, no recipe makes, and no other file names')
  for _,r in ipairs(X.recipes) do for _,p in ipairs(r.parts) do
    local ok for _,k in ipairs(members(p[1])) do if from[k] or mentions(k)>=3 then ok=true end end
    if not ok then print('  '..r.id..' needs '..p[1]) end
  end end
  print('== Items without a shop, a recipe, a creature or a find. The number counts how often the files name them.')
  for _,id in ipairs(sorted(X.items)) do if not from[id] then print(('  %-22s %d'):format(id,mentions(id))) end end
  print('== Things with a price that nobody buys. Named things and keys are not here.')
  for _,id in ipairs(sorted(X.items)) do local d=X.items[id] if (d.value or 0)>1 and d.kind~='key' and d.kind~='gold' and not d.named and not buyer{id=id} then print(('  %-22s %-8s value %4d'):format(id,d.kind or '?',d.value)) end end
  print('== Goods without a use: no recipe, no spell, nobody wears, eats, drinks or uses them. They still have a price.')
  local wanted=source()
  for _,id in ipairs(sorted(X.items)) do local d=X.items[id]
    if not (used[id] or d.slot or d.use or d.food or d.potion or d.heal or d.house or d.kind=='key' or d.kind=='ammo' or d.kind=='map') then print(('  %-22s %-8s value %4d named %d times, from %s'):format(id,d.kind or '?',d.value or 0,mentions(id),from[id] or 'nowhere')) end end
end

-- Gold for each minute ----------------------------------------------------------------------------------
function L.loot()
  print('== The gold and the goods of one creature, and the price of the goods in a shop. The hero has no luck and a plain price.')
  deal(false)
  local rows={}
  for id,c in pairs(X.creatures) do if c.xp and c.xp>0 and (c.side=='foe' or c.side=='hunter' or c.side=='prey') then
    math.randomseed(5)
    local gold,goods=0,0
    local n=200
    for _=1,n do for _,it in ipairs(G.lootOf({def=c,mob=id,boss=c.boss},false)) do if it.id=='gold' then gold=gold+it.n elseif not X.items[it.id].named then goods=goods+M.price(it,true)*(it.n or 1) end end end
    rows[#rows+1]={id,c.hp,gold/n,goods/n,(gold+goods)/n/(c.hp/22+4)*60}
  end end
  table.sort(rows,function(a,b) return a[5]>b[5] end)
  print('creature             health   gold  goods  gold for a minute of fights with 22 damage for a second')
  for i,r in ipairs(rows) do if i<=40 or i%10==0 then print(('%-20s %6d %6.0f %6.0f %6.0f'):format(unpack(r))) end end
end
function L.services()
  print('== Services')
  h.skills.blades=0 h.fame,h.honour=0,0
  local sum=0 for v=0,25,5 do h.skills.blades=v sum=sum+M.teachCost('blades') end
  print('lessons from 0 to 30 in one skill: '..sum..' gold')
  for c=1,4 do local lo,hi=1e9,0 for _,s in ipairs(X.spells) do if s.circle==c then lo,hi=min(lo,M.spellCost(s)),max(hi,M.spellCost(s)) end end print('a spell of circle '..c..': '..lo..' to '..hi..' gold') end
  for _,q in ipairs(X.houses) do print('house '..q.name..': '..q.price..' gold') end
  print('== Jobs of the boards: the mean gold for each kind over 60 days in 8 towns')
  local pay={}
  for t=1,8 do h.towns[t]=true end
  for day=1,60 do G.clock=day*G.DAY for t=1,8 do for _,q in ipairs(M.jobs(t)) do local p=pay[q.kind] or {0,0,0} pay[q.kind]=p p[1],p[2],p[3]=p[1]+1,p[2]+q.gold,max(p[3],q.gold) end end end
  for k,p in pairs(pay) do print(('  %-8s mean %4.0f most %4.0f'):format(k,p[2]/p[1],p[3])) end
  print('== A bring job with goods from a shop')
  deal(false)
  local seen={}
  for day=1,60 do G.clock=day*G.DAY for t=1,8 do for _,q in ipairs(M.jobs(t)) do if q.kind=='bring' and not seen[q.item] then seen[q.item]=true local c=buyable(q.item) print(('  %-12s pays %4d, the shop asks %s'):format(q.n..' '..q.item,q.gold,c and c*q.n..' gold' or 'nothing, because nobody sells it')) end end end end
end

-- Skills --------------------------------------------------------------------------------------------------
-- Each line of the game that trains a skill has its difficulty. The list shows how many good uses a skill needs from 30 to 60 and to 100.
function L.skills()
  print('== Skills: who teaches them, how many places in the files train them, and the uses from 30 to 60 and from 60 to 100 with a fitting task')
  for _,s in ipairs(X.skills) do
    local who={} for _,role in ipairs(sorted(X.shops)) do for _,id in ipairs(X.shops[role].teach or {}) do if id==s.id then who[#who+1]=role end end end
    local n=0 for _ in source():gmatch("train%('"..s.id.."'") do n=n+1 end
    local weapon=0 for _,d in pairs(X.items) do if d.skill==s.id then weapon=weapon+1 end end
    local recipes,hard=0,0 for _,r in ipairs(X.recipes) do if r.skill==s.id then recipes=recipes+1 hard=max(hard,r.diff) end end
    local use={}
    for i,q in ipairs{{30,60},{60,99}} do
      h.mode[s.id]='raise' for id in pairs(h.skills) do h.skills[id]=0 end h.skills[s.id]=q[1]
      math.randomseed(3) local k=0 while h.skills[s.id]<q[2] and k<1e5 do k=k+1 G.train(s.id,h.skills[s.id]+6) end use[i]=k h.mode[s.id]='hold'
    end
    local n2=recipes>0 and work(s.id) or 0
    print(('%-12s lines %d weapons %2d recipes %2d (hardest %3d) uses %4d and %4d, with recipes %4d from 60 to 99, teachers %s%s'):format(s.id,n,weapon,recipes,hard,use[1],use[2],n2,table.concat(who,' '),n+weapon+recipes==0 and '  NOTHING TRAINS IT' or #who==0 and '  NOBODY TEACHES IT' or ''))
  end
end

local what=...
for _,name in ipairs{'trades','items','loot','services','skills'} do if not what or what==name then L[name]() end end
