-- The developer mode: gifts and switches to test the game. The System tab turns it on, and then the row Cheats below it opens this list.
-- options.txt holds the switches, so they count for each realm. A gift changes the realm, and the save keeps it.
local C={on=false,safe=false,endless=false}
local min=math.min
local G,M,X=require 'game',require 'deeds',require 'data'
C.GOLD,C.MOST=1e7,1e9                      -- The gold of one gift, and the most that a save can hold.
C.WORTH=500                                -- The bank gets each weapon and shield with a name or with this value.
C.kit={'firstfire_helm','firstfire_plate','firstfire_gauntlets','firstfire_greaves','warboots','hoarback_cloak','ring_morning','heart_of_scree','bale_sword'}
-- An item in its best form: the marks of its name, a metal that fits the armour, and the best quality.
local function best(id)
  local d=X.items[id]
  local it=d.named and G.relic(id) or G.item(id)
  if d.metal then it.mat='ember' end
  if not d.named then it.q=2 end
  return it
end
-- Tell if the hero has this item: on his body, in his pack or in the bank.
local function owns(id)
  local h=G.hero
  for _,it in pairs(h.gear) do if it.id==id then return true end end
  for _,l in ipairs{h.pack,h.bank} do for _,it in ipairs(l) do if it.id==id then return true end end end
end
function C.arms()
  local l={}
  for id,d in pairs(X.items) do if (d.slot=='weapon' or d.slot=='shield') and (d.named or d.value>=C.WORTH) then l[#l+1]=id end end
  table.sort(l,function(a,b) local p,q=X.items[a],X.items[b] if p.slot~=q.slot then return p.slot=='weapon' end if p.value~=q.value then return p.value>q.value end return a<b end)
  return l
end

-- Each gift returns the line that tells what happened.
C.gifts={}
function C.gifts.gold() local h=G.hero h.gold=min(C.MOST,h.gold+C.GOLD) return 'You have 10 million gold more.' end
function C.gifts.skills()
  local h=G.hero
  for _,s in ipairs(X.skills) do h.skills[s.id]=100 end
  for _,s in ipairs(X.spells) do h.spells[s.id]=true end
  for k in pairs(h.base) do h.base[k]=math.max(100,h.base[k]) end
  G.recalc()
  h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
  return 'All skills are at 100, and you know each spell.'
end
function C.gifts.dragon() return require('more.longhunt.dragon').gift() end
function C.gifts.kit()
  local h=G.hero
  for _,id in ipairs(C.kit) do
    local slot=X.items[id].slot
    local old=h.gear[slot]
    if not old or old.id~=id then
      h.gear[slot]=best(id)
      -- The old gear goes to the bank, so a full pack loses nothing.
      if old then h.bank[#h.bank+1]=old end
      if slot=='weapon' and h.gear.shield then h.bank[#h.bank+1],h.gear.shield=h.gear.shield,nil end
      G.tell('gear',slot,h.gear[slot])
    end
  end
  G.recalc()
  h.hp=h.max
  return 'You wear the Firstfire armour and hold the Bale Sword. Your old gear is in the bank.'
end
function C.gifts.arms()
  local n=0
  for _,id in ipairs(C.arms()) do if not owns(id) then G.hero.bank[#G.hero.bank+1]=best(id) n=n+1 end end
  return n==0 and 'You have all of these weapons and shields.' or n..(n==1 and ' piece is' or ' weapons and shields are')..' in your bank.'
end
local order={'gold','skills','dragon','kit','arms'}
function C.gifts.all() for _,id in ipairs(order) do C.gifts[id]() end return 'You have everything. The weapons are in your bank.' end
function C.give(id)
  if G.hero.shade then G.say('The dead cannot use that.','ff6a7a') G.sound('deny') return false end
  G.say(C.gifts[id](),'ffda48') G.sound('triumph')
  return true
end

-- Switches ----------------------------------------------------------------------
-- game.lua reads G.safe before each blow.
local function apply() G.safe=C.on and C.safe or nil end
function C.turn(id) C[id]=not C[id] apply() end
function C.text() return (C.on and 1 or 0)..' '..(C.safe and 1 or 0)..' '..(C.endless and 1 or 0) end
function C.read(on,safe,endless) C.on,C.safe,C.endless=on=='1',safe=='1',endless=='1' apply() end
G.on('update',function()
  if not C.on then return end
  local h=G.hero
  if h.shade or h.hp<=0 then return end
  if C.safe then h.hp,h.poison,h.poisonT,h.bleed=h.max,nil,0,nil end
  if C.endless then h.mana,h.stam=h.maxMana,h.maxStam end
end)

-- The window ----------------------------------------------------------------------
C.rows={
  {id='all',text='All five gifts',lines='The gold, the skills, the dragon, the armour and the weapons at the same time.'},
  {id='gold',text='10 million gold',lines='The gold goes to your purse. Death takes half of the gold that you carry, so take it to a bank.'},
  {id='skills',text='Full skills',lines='All skills go to 100. You learn each spell. Might, grace and wit go to 100.'},
  {id='dragon',text='Flying dragon',lines='A large dragon that knows each trick. It is your steed, and it flies. If you have a small dragon, that one grows.'},
  {id='kit',text='Warrior armour',lines='You wear the full Firstfire set, a cloak, boots, a ring, a charm and the Bale Sword. Your old gear goes to the bank.'},
  {id='arms',text='Weapons in the bank',lines='The best weapons and shields of the realm go to your bank. A second press adds only what you do not have.'},
  {id='safe',text='No damage',switch=true,lines='Nothing hurts you.'},
  {id='endless',text='Endless mana and stamina',switch=true,lines='You never get tired, and spells cost nothing but their herbs.'}}
function C.ui(U)
  U.make.cheats=function()
    local w={title='Cheats',width=380,height=204,split=.5}
    w.rows=function()
      local l={}
      for i,q in ipairs(C.rows) do l[i]={text=q.text,cheat=q,right=q.switch and (C[q.id] and 'On' or 'Off') or nil,rc=C[q.id] and 'aade78' or nil} end
      return l
    end
    w.detail=function(r) return {{r.cheat.text,'ffdb87'},{r.cheat.lines},{'You carry '..G.hero.gold..' gold.','c7b599'}} end
    w.hints=function(r) return {{'a',r.cheat.switch and (C[r.cheat.id] and 'Turn off' or 'Turn on') or 'Get it'},{'b','Close'}} end
    w.act=function(r,b)
      if b~='a' then return end
      if r.cheat.switch then C.turn(r.cheat.id) U.saveOptions() G.sound('select') else C.give(r.cheat.id) end
    end
    w.onclose=M.save
    return w
  end
end
return C
