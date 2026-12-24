-- The rules of the weaver: rare dyes, dyes and looks for gold, the loom, the shears, the dress jobs, the outfits, and people who notice clothes.
-- The hero keeps these flags:
--   weaver_<dye>       true after the first pot of this rare dye      weaver_try_<dye>  the tries without a pot, 0 to 3
--   weaver_met         true after the first talk with a weaver        weaver_suit<n>    the number of items in the saved outfit n
--   weaver_hood        the day of the last question of a guard        weaver_noble      the day of the last bow of a noble
local R={}
local X,World=require 'data',require 'world'
local floor,max,min,sqrt=math.floor,math.max,math.min,math.sqrt
local rnd=math.random
local G,M,A,W
local GOLD,GREEN,RED='ffda48','aade78','ff6a7a'
R.DYE,R.POT,R.LOUD,R.LOOK=15,20,32,100   -- The price of the work, of a pot and of a bright pot from the shelf of the weaver, and of a new look.
local function pick(t) return t[rnd(#t)] end
local function say(s) return (s:gsub('{name}',G.hero.name)) end
-- Tell if a shop has the page of the dyes. Shops of other packs have other pages.
local function dyes(role) local s=X.shops[role] for _,k in ipairs(s and s.pages or {}) do if k=='Dye' then return true end end return false end

-- What people see -----------------------------------------------------------------------
-- The item that the piece in a slot looks like, or nil.
function R.seen(h,slot) local it=h.gear[slot] return it and (it.guise or it.id) end
local dark={ash1=true,ash2=true,woad1=true,deep_night=true}
function R.blackHood(h)
  local a,b=h.gear.head,h.gear.cloak
  return a and R.seen(h,'head')=='hood' and dark[a.dye] or b and R.seen(h,'cloak')=='hoodcloak' and dark[b.dye] or false
end
function R.fine(h) return R.seen(h,'body')=='finerobe' end

-- Rare dyes ------------------------------------------------------------------------------
-- One try for a rare dye. Three tries without a pot make the fourth one certain.
function R.try(dye)
  local f=G.hero.flags
  local key='weaver_try_'..dye
  local n=(f[key] or 0)+1
  if n<4 and rnd()>=.25 then f[key]=n return end
  f[key]=nil
  if not f['weaver_'..dye] then f['weaver_'..dye]=true G.hero.fame=G.hero.fame+10 end
  G.say('Something shines between the finds: '..X.dyes[dye].name..'.',GOLD) G.sound('rank')
  return G.item('dye_'..dye)
end

function R.game(a,g,kit)
  A,G=a,g
  W=A.words
  local of,tide,dig={},nil,nil
  for _,q in ipairs(A.rare) do if q.of then of[q.of]=q.id elseif q.tide then tide=q.id elseif q.dig then dig=q.id end end
  R.of,R.way=of,{}
  for _,q in ipairs(A.rare) do R.way[q.id]=q.way end
  local loot=G.lootOf
  function G.lootOf(m,first)
    local l=loot(m,first)
    local dye=m.mob and of[m.mob]
    if dye then l[#l+1]=R.try(dye) end
    return l
  end
  -- The Gloam Tide tells about its end after it has put the chest on the ground.
  G.on('tide',function(what)
    if what~='won' then return end
    for i=#G.bodies,1,-1 do local b=G.bodies[i] if b.name=='Chest of the gloom' then b.items[#b.items+1]=R.try(tide) return end end
  end)
  G.on('treasure',function(items) items[#items+1]=R.try(dig) end)
  -- Clothes among the finds. A strong creature carries the better cloth.
  local finds={{'tunic','trousers','strawhat','sandals','apron'},{'tunic','kilt','skirt','sash','tricorn','featherhat'},{'doublet','longdress','highboots','softgloves','shortcape'},{'magecoat','widehat','hoodcloak','surcoat','tabard'},{'finerobe','circlet','furcloak'},{'circlet','furcloak'}}
  for tier,l in ipairs(finds) do for _,id in ipairs(l) do if X.items[id] then table.insert(G.pools[tier],id) end end end
  -- Half of the cloth in a shop has a colour already.
  G.on('stock',function(role,list)
    if not dyes(role) then return end
    for _,it in ipairs(list) do local d=X.items[it.id]
      if d.sewn and it.id~='circlet' and rnd()<.55 then local f=X.dyeing[rnd(#X.dyeing-1)] it.dye=f.shades[rnd(#f.shades)] end
    end
  end)

  -- A guard asks a black hood once a day. He speaks first, and then he waits for an answer. Whoever shows his hair is honest,
  -- and whoever walks away is not.
  local wait,asker=0,nil
  local function forget() asker=nil end
  G.on('new',forget) G.on('load',forget)
  G.on('update',function(dt)
    wait=wait-dt
    if wait>0 then return end
    wait=.5
    local h=G.hero
    if asker then
      local m=asker
      if not m.asks or m.dead or m.gone or m.target or h.shade then m.asks,asker=nil,nil return end
      local far=G.dist(m,h)>9
      if R.blackHood(h) and not far then return end
      m.asks,asker=nil,nil
      h.flags.weaver_hood=floor(G.clock/G.DAY)
      if far then h.honour=h.honour-2 G.say('The guard remembers your black hood.',RED) else kit.speak(m,W.better) end
      return
    end
    if h.shade or h.y>=require('defs').LAND or not R.blackHood(h) or h.flags.weaver_hood==floor(G.clock/G.DAY) or (G.quiet or 0)<6 then return end
    for _,m in ipairs(G.mobs) do
      if m.npc and m.npc.role=='guard' and not m.target and not m.dead and G.dist(m,h)<4.2 then
        m.asks,asker=true,m G.face(m,h.x,h.y) m.ai=6 m.wx=nil
        kit.speak(m,pick(W.halt)) return
      end
    end
  end)
end

-- The work of the weaver -----------------------------------------------------------------
-- These places can take a dye. A ring is too small, and a steed does not stand still.
local cloth={head=true,body=true,hands=true,legs=true,feet=true,over=true,cloak=true,shield=true,weapon=true}
-- An item without a form, such as the Red Sash of the pirates, shows no colour on the figure, so it takes no dye.
local function shown(it)
  local H=require 'hero'
  local d=X.items[it.id]
  return d.slot=='weapon' and d.style or d.slot=='shield' and not d.burns or H.form(it) or H.cloth(it)
end
function R.takes(it) local d=X.items[it.id] return cloth[d.slot] and not d.burns and shown(it) and true or false end
-- Return the price of a dye and the pot that the hero gives for it, or nil. A rare dye needs a pot of the hero.
function R.cost(dye)
  local pot=X.potOf[dye]
  if G.count(pot)>0 then return R.DYE,pot end
  local q=X.dyes[dye]
  if not q.rare then return R.DYE+(q.bright and R.LOUD or R.POT) end
end
-- The parts of a pot in words, such as 2 Emberbloom and 1 Frostfern.
function R.herbs(id)
  for _,r in ipairs(X.recipes) do if r.id==id then
    local l={}
    for i,p in ipairs(r.parts) do l[i]=p[2]..' '..X.items[p[1]].name end
    return #l>1 and table.concat(l,', ',1,#l-1)..' and '..l[#l] or l[1]
  end end
end
-- The hair ----------------------------------------------------------------------------------
R.CUT,R.BEARD,R.SHADE=15,10,10   -- The price of a cut, of a beard and of a natural hair colour.
-- Return the price of the style want and the pot that the hero gives for it. Without a price, it needs a pot that he does not have.
function R.hairCost(want)
  local st=G.hero.style
  local cut,beard=require('hero').hair(st)
  local sum,pot=0,nil
  if want.cut~=cut then sum=sum+R.CUT end
  if want.beard~=beard then sum=sum+R.BEARD end
  if want.hue~=st.hue or not want.hue and want.hair~=(st.hair or 1) then
    if want.hue then
      local cost cost,pot=R.cost(want.hue)
      if not cost then return end
      sum=sum+cost
    else sum=sum+R.SHADE end
  end
  return sum,pot
end
-- Cut and dye the hair of the hero.
function R.hair(want)
  local h=G.hero
  local cost,pot=R.hairCost(want)
  if not cost then return R.deny('You need a pot of '..X.dyes[want.hue].name..'.') end
  if cost==0 then return R.deny('Your hair looks like this already.') end
  if h.gold<cost then return R.deny('You need '..cost..' gold.') end
  h.gold=h.gold-cost
  if pot then G.take(pot,1) end
  h.style.cut,h.style.beard,h.style.hair,h.style.hue=want.cut,want.beard,want.hair,want.hue
  h.dirty=true
  G.sound(pot and 'dye' or 'sew') G.say('Your hair has a new look.',GREEN)
  return true
end
local function tell(it) if G.hero.gear[X.items[it.id].slot]==it then G.recalc() end G.hero.dirty=true end
function R.deny(s) G.say(s,RED) G.sound('deny') return false end
-- Give the item a dye. Without a dye, the weaver washes it, and that costs nothing.
function R.dye(it,dye)
  local h=G.hero
  if it.dye==dye then return R.deny('It has this colour already.') end
  if dye then
    local cost,pot=R.cost(dye)
    if not cost then return R.deny('You need a pot of '..X.dyes[dye].name..'.') end
    if h.gold<cost then return R.deny('You need '..cost..' gold.') end
    h.gold=h.gold-cost
    if pot then G.take(pot,1) end
  end
  it.dye=dye tell(it)
  h.flags.weaver_dyed=true
  G.sound('dye') G.say(dye and 'Your '..X.items[it.id].name:lower()..' has a new colour: '..X.dyes[dye].name..'.' or 'The water takes the colour away.',GREEN)
  return true
end
-- The name of the shape that an item shows now.
local function shape(it) local id=it.guise or it.id local d=X.items[id] return d.form or d.shape or id end
-- Return true when the item it can look like the item other. A weapon keeps its way to fight, so both need one style.
function R.fits(it,other)
  local d,e=X.items[it.id],X.items[other.id]
  if it==other or not cloth[d.slot] or d.slot~=e.slot or d.burns or e.burns or e.named or shape(other)==shape(it) then return false end
  if d.slot=='weapon' and d.style~=e.style then return false end
  return shown(it) and shown(other) and true or false
end
-- The items in the pack that can give their look to the item it.
function R.donors(it) local l={} for _,q in ipairs(G.hero.pack) do if R.fits(it,q) then l[#l+1]=q end end return l end
-- Use up the item other, and give its look to the item it.
function R.look(it,other)
  local h=G.hero
  if not R.fits(it,other) then return R.deny('These two do not fit together.') end
  if h.gold<R.LOOK then return R.deny('You need '..R.LOOK..' gold.') end
  local at for i,q in ipairs(h.pack) do if q==other then at=i end end
  if not at then return R.deny('Put it in your pack first.') end
  h.gold=h.gold-R.LOOK
  if (other.n or 1)>1 then other.n=other.n-1 else table.remove(h.pack,at) end
  local form=other.guise or other.id
  it.guise=form~=it.id and form or nil
  G.weigh() tell(it)
  h.flags.weaver_look=true
  G.sound('sew') G.say('Your '..X.items[it.id].name:lower()..' looks like this now: '..X.items[form].name..'. It works as before.',GREEN)
  return true
end
-- Take the look back. This costs nothing.
function R.plain(it) if not it.guise then return false end it.guise=nil tell(it) G.sound('sew') G.say('The '..X.items[it.id].name:lower()..' has its own look again.',GREEN) return true end

-- Outfits -----------------------------------------------------------------------------------
-- The field suit of an item tells to which outfits it belongs: 1 is the first, 2 the second and 3 both. The armour of the steed stays on
-- the steed, and a torch burns down, so an outfit has neither of them.
local function part(it,n) local s=it.suit or 0 return n==1 and s%2==1 or n==2 and s>=2 end
local function counts(slot,it) return slot~='steed' and not (it and X.items[it.id].stack) end
function R.suit(n)
  local h,l,k=G.hero,{},0
  for slot,it in pairs(h.gear) do if part(it,n) then l[slot]=it k=k+1 end end
  for _,it in ipairs(h.pack) do local s=X.items[it.id].slot if part(it,n) and not l[s] then l[s]=it k=k+1 end end
  return l,k
end
-- Return the number of the outfit that the hero wears now, or nil.
function R.wears()
  local h=G.hero
  for n=1,2 do if h.flags['weaver_suit'..n] then
    local l,same=R.suit(n),true
    for _,s in ipairs(X.slots) do if counts(s.id,h.gear[s.id]) and h.gear[s.id]~=l[s.id] then same=false end end
    if same and next(l) then return n end
  end end
end
function R.save(n)
  local h=G.hero
  local function off(it) if part(it,n) then local s=it.suit-n it.suit=s>0 and s or nil end end
  for _,list in ipairs{h.pack,h.bank} do for _,it in ipairs(list) do off(it) end end
  for _,q in ipairs(G.houses or {}) do for _,it in ipairs(q.store or {}) do off(it) end end
  local k=0
  for slot,it in pairs(h.gear) do off(it) if counts(slot,it) then it.suit=(it.suit or 0)+n k=k+1 end end
  if k==0 then return R.deny('You wear nothing.') end
  h.flags['weaver_suit'..n]=k
  G.sound('sew') G.say('Outfit '..n..' is what you wear now.',GREEN)
  return true
end
function R.wear(n)
  local h=G.hero
  local want=h.flags['weaver_suit'..n]
  if not want then return R.deny('You did not save this outfit yet.') end
  if h.shade then return R.deny('The dead do not change.') end
  if (G.quiet or 0)<6 then return R.deny('Not in a fight.') end
  if R.wears()==n then return R.deny('You wear it already.') end
  local l,k=R.suit(n)
  if k==0 then return R.deny('No piece of this outfit is in your pack.') end
  local pack,out={},{}
  for _,it in ipairs(h.pack) do if l[X.items[it.id].slot]~=it then pack[#pack+1]=it end end
  for _,s in ipairs(X.slots) do local it=h.gear[s.id] if it and it~=l[s.id] and (counts(s.id,it) or l[s.id]) then out[#out+1]=it end end
  if #pack+#out>G.SLOTS then return R.deny('Your pack is full.') end
  h.pack=pack
  for _,s in ipairs(X.slots) do
    local old=h.gear[s.id]
    if counts(s.id,old) or l[s.id] then h.gear[s.id]=l[s.id] end
  end
  -- A weapon for two hands leaves no hand for a torch.
  local w,s=h.gear.weapon,h.gear.shield
  if w and s and X.items[w.id].hands==2 then h.gear.shield=nil out[#out+1]=s end
  for _,it in ipairs(out) do G.add(it,nil,G.SLOTS+1) end
  G.sound('equip') G.recalc()
  for _,q in ipairs(X.slots) do if counts(q.id,h.gear[q.id]) then G.tell('gear',q.id,h.gear[q.id]) end end
  G.say('You change your clothes. This is outfit '..n..'.',GREEN)
  if k<want then G.say((want-k==1 and 'One piece is' or (want-k)..' pieces are')..' not in your pack.',GOLD) end
  return true
end
-- Change to the other outfit.
function R.swap()
  local f=G.hero.flags
  local n=R.wears()
  n=n and 3-n or f.weaver_suit1 and 1 or 2
  if not (f.weaver_suit1 or f.weaver_suit2) then return R.deny('Save an outfit first.') end
  return R.wear(n)
end

-- Deeds --------------------------------------------------------------------------------------
-- The towns with a weaver ask for clothes in a colour: one job each day, and it takes the place of the last job on the board.
R.towns={}
local dresses={'longdress','tunic','doublet','shortcape','sash','skirt','tabard','kilt'}
function R.offer(town)
  local f,id=X.dyeing[rnd(#X.dyeing-1)],pick(dresses)
  local d=X.items[id]
  -- The widow wants no black, and ash has a black shade.
  local why=pick(W.jobs) while f.id=='ash' and why:find('black',1,true) do why=pick(W.jobs) end
  return {kind='bring',town=town,have=0,item=id,n=1,dye=f.id,gold=floor(d.value*1.5+85+rnd(3)*5),title=d.name..' in '..f.name,
    text=why..' Bring one '..d.name..' in any shade of '..f.name..'. '..W.hues[f.id]}
end
function R.deeds(m,kit)
  M=m
  kit.labels.weave='Weave'
  M.do_.weave=function() G.open('craft','weave') end
  for _,p in ipairs(World.places.people) do if p.town and dyes(p.role) then R.towns[p.town]=true end end
  local jobs=M.jobs
  function M.jobs(t)
    local l=jobs(t)
    if R.towns[t] and not l.dress then l.dress=true l[#l]=R.offer(t) end
    return l
  end
  G.on('job',function(q) if q.dye then G.hero.flags.weaver_job=true G.say('The colour is right to the last thread.',GREEN) end end)

  -- Shears. A sheep gives wool and stays alive.
  M.do_.weaver_shear=function(f)
    local q,h=f.mob,G.hero
    kit.work(.8,function(a)
      if q.dead or G.dist(q,h)-(q.wide or 0)>2.6 then return false end
      a.n=(a.n or 0)+1
      q.root,q.bind=1.4,nil G.face(h,q.x,q.y) G.sound('sew')
      if a.n<3 then return true end
      q.shorn=G.time+420
      if not q.champion then q.fleece,q.look=q.look,G.look(q.mob..'_shorn') end
      local n=rnd(2,3)
      if not G.give('wool',n) then kit.deny('Your pack is full.') return false end
      G.float(h,'+'..n..' Wool','fffaf0') G.train('taming',12,.6) G.focusT=0
      return false
    end,{still=true})
  end
  G.on('focus',function(h,offer)
    if h.shade or h.y>=require('defs').LAND then return end
    local have
    for _,q in ipairs(G.mobs) do
      if q.fleece and q.shorn<=G.time then q.look,q.fleece=q.fleece,nil end
      if (q.mob=='sheep' or q.mob=='ram') and not q.pet and not q.angry and not q.dead and (q.shorn or 0)<=G.time then
        local d=G.dist(q,h)-(q.wide or 0)
        if d<1.9 then
          if have==nil then have=G.count('shears')>0 end
          if not have then return end
          local o=q.offer or {kind='weaver_shear',label='Shear',mob=q,name=q.name}
          q.offer,o.x,o.y=o,q.x,q.y
          offer(d-.6,q.x,q.y,o)
        end
      end
    end
  end)

  -- Talk. A weaver greets a new guest, a guard looks below a black hood, and people say what they think of the clothes.
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local q,h=f.mob,G.hero
    local role=q.npc and not q.pet and not h.shade and q.npc.role
    if not role then return talk(f) end
    local day,today=h.flags,floor(G.clock/G.DAY)
    local shop=X.shops[role]
    -- A letter comes first.
    for _,j in ipairs(h.quests) do if j.kind=='deliver' and j.to==q.npc.name then return talk(f) end end
    if role=='weaver' and not day.weaver_met then
      day.weaver_met=true
      G.face(q,h.x,h.y) q.ai=5 q.wx=nil
      return G.open('say',{who=q.name,text=W.first,done=function() M.do_.talk(f) end})
    end
    if q.asks or role=='guard' and R.blackHood(h) and day.weaver_hood~=today then
      q.asks=nil
      if R.blackHood(h) and day.weaver_hood~=today then
        day.weaver_hood=today
        G.face(q,h.x,h.y) q.ai=6 q.wx=nil
        return G.open('say',{who=q.name,text={pick(W.hood)},yes='Show my face',ask=function()
          if h.honour<0 then local n=min(15,h.gold) h.gold=h.gold-n if n>0 then G.sound('coin') end G.speak(q,W.fine2) G.say('You pay '..n..' gold.',RED)
          else h.honour=h.honour+3 G.speak(q,say(pick(W.face))) end
        end,no=function() h.honour=h.honour-2 G.speak(q,W.refuse) end})
      end
    end
    local out=talk(f)
    if shop and dyes(role) then if role=='weaver' then G.speak(q,say(pick(W.again))) end return out end
    if role=='noble' then
      if R.fine(h) then
        G.speak(q,say(pick(W.fine)))
        if day.weaver_noble~=today then day.weaver_noble=today h.honour=h.honour+6 h.fame=h.fame+2 G.say('The noble bows. People see it.',GOLD) G.sound('rank') end
      elseif not h.gear.body or R.seen(h,'body')=='cloth' then if rnd()<.5 then G.speak(q,pick(W.plain)) end end
    elseif not shop and not M.roles[role] and role~='warden' and rnd()<.4 then
      local s=R.remark(h) if s then G.speak(q,s) end
    end
    return out
  end
end
-- A line about the clothes of the hero, or nil. A rare dye comes first.
function R.remark(h)
  local l={}
  for _,it in pairs(h.gear) do local s=W.dyes[it.dye or ''] if s then for i=1,#s do l[#l+1]=s[i] end end end
  if #l==0 then for slot in pairs(h.gear) do local s=W.notice[R.seen(h,slot)] if s then for i=1,#s do l[#l+1]=s[i] end end end end
  table.sort(l)
  return l[1] and pick(l)
end
return R
