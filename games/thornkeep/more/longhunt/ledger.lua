-- The Book of Deeds, complete: a contents page, a page for the creatures of each part of the realm, the rare creatures, the great foes, the
-- old tales, the sets and the dyes. A full page gives one title, one pot of dye or one banner, one time.
-- V.build runs when all packs are loaded. It takes its rows from the data, so a creature of a later pack gets its place by itself.
-- hero.longhunt holds:  kills[id] victories   seen[id] calm animals that the hero stood beside   dyes[id], sets[id]   full[page]=true
--                       title  the title that the hero wears
local V={}
local floor,min,max=math.floor,math.min,math.max
local C=require 'more.longhunt.core'
-- The reward of each page: a title, a pot of dye, or a banner for the wall. trophies.lua has the banners.
V.rewards={
  mounts={title='Friend of All Beasts'},armour={title='The Well Dressed'},lh_green={title='Warden of the Green Lands'},lh_hard={title='Warden of the Hard Lands'},
  lh_far={title='Walker of the Far Lands'},lh_deep={title='Lamp of the Deep'},lh_rares={title='Master of the Long Hunt'},lh_great={banner='hunt'},lh_tales={title='Keeper of Old Tales'},
  lh_dyes={title='The Bright One'},alvey={banner='linden'},daemons={dye='deep_night'},captain={banner='pirates'},silk={dye='moon_silver'},wyrms={banner='wyrms'},hoard={dye='old_gold'},
  weaver={title='Thread and Colour'},winterway={dye='frost_white'},sky={banner='sky'},norse={title='Friend of the North'},greek={title='Guest of the Dry Land'},firstfire={dye='ember_glow'},
  drakes={banner='dragons'},plains={banner='steppe'},east={banner='lanterns'},root={dye='spring_green'},sails={banner='sails'}}
local green={['Briar Vale']=1,['Copper Pass']=1,['Elder Weald']=1,['Gull Shore']=1,['Pearl Cay']=1,['Lantern Isles']=1}
local hard={['Night Fen']=1,Frostmark=1,['Ash Wall']=1,['The Blight']=1,['Amber Reach']=1,['Sunder Isle']=1}
local lands={lh_green='Green Lands',lh_hard='Hard Lands',lh_far='Far Lands',lh_deep='Under the Earth'}
-- The foes that have no place on the map of the creatures.
local homes={silk_matron='Home: The Winterway, on the side of the spiders.',coil_mother='Home: The Winterway, on the side of the snakes.',widow_captain='She sails the Red Widow on the open sea.',tooth_captain='He sails the Hungry Tooth on the open sea.',
  pale_captain='He sails the Pale Lantern on the open sea at night.',orla_marr='She is the captain of the Black Gull.',black_head='It rises at night from the open sea.',kraken_head='It sleeps below the open sea.'}
local G,X,World
-- Calm animals, and those that run away, count when the hero stood beside them. The others count when they fall.
local function gentle(c) return c.side=='calm' or c.side=='prey' end
-- A foe that the story of a hero can end without a blow. After the flag it is gone or it is a friend, so the row counts then too.
local peace={centaur_chief='plains_beat',jiangshi_old='east_coffin1',jiangshi='east_coffin2',centaur_spear='plains_met',centaur_bow='plains_met',blight_beetle='root_nid',rotten_treant='root_nid',silk_matron='winterway_trust_silk',coil_mother='winterway_trust_coil',
  widow_captain='sails_won_widow',tooth_captain='sails_won_tooth',pale_captain='sails_won_lantern',kraken_head='sails_won_kraken',black_head='sails_won_black',orla_marr='captain_won'}
-- The older saves have no list of victories. The Book of Names and the seals of the lords know some of them.
local function known(h,id)
  local f=h.flags
  local c=X.creatures[id]
  return f and (f['elves_k_'..id] or peace[id] and f[peace[id]]) or c and c.lord and (h.seals[c.lord] or h.lords and h.lords[id]) or h.bosses[id] and (h.bosses[id].n or 0)>0
end
local function met(id) return function(h) local s=h.longhunt return s and (s.kills and s.kills[id] or s.seen and s.seen[id]) and true or h.steeds[id]~=nil or known(h,id) and true or false end end
local function beaten(id) return function(h) local s=h.longhunt return s and s.kills and s.kills[id] and true or known(h,id) and true or false end end
V.met,V.beaten=met,beaten
local function count(id) local s=G.hero.longhunt local n=max(s and s.kills and s.kills[id] or 0,G.hero.bosses[id] and G.hero.bosses[id].n or 0) if n<1 then return 'It is in your story.' end return n==1 and '1 victory.' or n..' victories.' end
local function page(id,name,rows,text) local p={id=id,name=name,rows=rows,empty=text or 'Nothing here.'} X.book[#X.book+1]=p return p end
local function find(id) for _,p in ipairs(X.book) do if p.id==id then return p end end end
V.find=find

function V.build(P)
  local rares,great=require 'more.longhunt.rares',require 'more.longhunt.great'
  local CR=X.creatures
  local taken={}
  -- Rare creatures and great foes have pages of their own.
  local rows={}
  for _,q in ipairs(rares.list) do
    taken[q.id]=true
    rows[#rows+1]={id=q.id,name=CR[q.id].name,look=CR[q.id].look or q.id,go=1.6,text=P.words and P.words.clue(q.id) or q.region..'.',have=beaten(q.id),
      gift=X.items[q.item].name..(q.id=='pale_knight' and '' or ', from the first victory'),own=function() return q.region..'. '..count(q.id) end}
  end
  taken.murk_child,taken.queen_sailor,taken.dead_mate=true,true,true
  page('lh_rares','Rare Creatures',rows)
  local list={}
  for id,c in pairs(CR) do if not taken[id] and (c.boss or c.lord) and not c.rare and c.side~='ally' then list[#list+1]=id end end
  table.sort(list,function(a,b) local p,q=CR[a],CR[b] if (p.xp or 0)~=(q.xp or 0) then return (p.xp or 0)<(q.xp or 0) end return a<b end)
  rows={}
  local where={}
  for _,s in ipairs(World.places.spawns) do if not where[s.k] then where[s.k]=C.land(s.x,s.y) end end
  V.where=where
  for _,id in ipairs(list) do
    taken[id]=true
    local c=CR[id]
    if G.look(c.look or id) then
      local place=where[id]
      rows[#rows+1]={id=id,name=c.name,look=c.look or id,go=0,have=beaten(id),gift=c.boss and c.boss.title or nil,own=function() return count(id) end,
        text=P.words and P.words.great[id] or homes[id] or type(place)=='string' and 'Home: '..(place=='Alvey' and 'the isle of the elves' or place)..'.' or 'The old tales know its place.'}
    end
  end
  page('lh_great','Great Foes',rows)
  -- The other creatures, by the first land in which they live.
  local home={}
  for _,s in ipairs(World.places.spawns) do
    local at
    if s.y>=C.D.LAND then at='lh_deep' else local n=C.land(s.x,s.y) at=green[n] and 'lh_green' or hard[n] and 'lh_hard' or 'lh_far' end
    local rank={lh_green=1,lh_hard=2,lh_far=3,lh_deep=4}
    if not home[s.k] or rank[at]<rank[home[s.k][1]] then home[s.k]={at,C.land(s.x,s.y)} end
  end
  local lists={lh_green={},lh_hard={},lh_far={},lh_deep={}}
  for id,q in pairs(home) do
    local c=CR[id]
    if c and not taken[id] and c.side~='ally' and c.side~='still' and not c.own and G.look(c.look or id) then local l=lists[q[1]] l[#l+1]=id end
  end
  for _,k in ipairs{'lh_green','lh_hard','lh_far','lh_deep'} do
    local l=lists[k]
    table.sort(l,function(a,b) local p,q=CR[a],CR[b] if (p.xp or 0)~=(q.xp or 0) then return (p.xp or 0)<(q.xp or 0) end return a<b end)
    rows={}
    for _,id in ipairs(l) do
      local c,land=CR[id],home[id][2]
      local soft=gentle(c)
      V.gentle[id]=soft or nil
      rows[#rows+1]={id=id,name=c.name,look=c.look or id,have=met(id),text='Home: '..(land=='Alvey' and 'the isle of the elves' or tostring(land))..'.'..(soft and ' Stand beside it.' or ''),own=function() return soft and 'You stood beside it.' or count(id) end}
    end
    page(k,lands[k],rows)
  end
  -- The old tales: each creature that a book of names knows.
  rows={}
  local done={}
  -- A page that the hero read in the Book of Names counts too.
  for _,p in ipairs(X.names or {}) do for _,r in ipairs(p.rows) do
    local mobs=type(r.mob)=='table' and r.mob or {r.mob or r.id}
    local id=mobs[1]
    if not done[r.id] and CR[id] and (r.look and G.look(r.look) or G.look(CR[id].look or id)) then
      done[r.id]=true
      if gentle(CR[id]) then V.gentle[id]=true end
      rows[#rows+1]={id=r.id,name=r.name,look=r.look or CR[id].look or id,text=r.sign and 'Its sign: '..r.sign:sub(1,1):lower()..r.sign:sub(2):gsub('%.$','')..'.' or r.text,own=function() return r.against and 'Against it: '..r.against:gsub('%.$','')..'.' or r.text end,
        have=function(h) for _,k in ipairs(mobs) do if met(k)(h) or beaten(k)(h) then return true end end return h.flags['elves_r_'..r.id] and true or G.knowsName and G.knowsName(r.id) or false end}
    end
  end end
  page('lh_tales','Old Tales',rows)
  -- One hero has one egg, so the four large dragons share one row. It shows the dragon of the hero.
  local mounts=find 'mounts'
  if mounts then
    local mine,l={},{}
    for _,r in ipairs(mounts.rows) do if r.id:sub(1,13)=='dragon_mount_' then mine[#mine+1]=r else l[#l+1]=r end end
    local function own(h) for _,r in ipairs(mine) do if h.steeds[r.id] then return r end end end
    if #mine>0 then
      local row={id='dragon_mount',name='Your Dragon',mount=mine[1].mount,text='The egg of Eldorm. The place of the warming gives it a colour. Feed the young one on 5 days.',gift='It flies, and it breathes.'}
      function row.have(h) local r=own(h) row.mount=(r or mine[1]).mount return r~=nil end
      for _,k in ipairs{'own','verb','act','mark'} do row[k]=function(h) local r=own(h) if r then return r[k](h) end end end
      l[#l+1]=row mounts.rows=l
    end
  end
  -- Each set, also the ones without a row of their own.
  local armour=find 'armour'
  if armour then
    local has={} for _,r in ipairs(armour.rows) do has[r.id]=true end
    for _,q in ipairs(X.sets) do if not has[q.id] and X.items[q.pieces[1]] then
      local body=q.pieces[1] for _,id in ipairs(q.pieces) do if X.items[id].slot=='body' then body=id end end
      armour.rows[#armour.rows+1]={id=q.id,name=q.name,icon=X.items[body].icon,item={id=body,n=1},text=q.source or 'A smith knows the way to it.',gift=q.full,have=function(h) local s=h.longhunt return s and s.sets and s.sets[q.id] or false end,own=function() return 'You wore all '..#q.pieces..' pieces.' end}
    end end
    armour.name='Armour and Sets'
  end
  rows={}
  local l={} for id,d in pairs(X.dyes) do l[#l+1]=d d.id=d.id or id end
  table.sort(l,function(a,b) if (a.rare and 1 or 0)~=(b.rare and 1 or 0) then return not a.rare end if (a.family or '')~=(b.family or '') then return (a.family or '')<(b.family or '') end if (a.shade or 0)~=(b.shade or 0) then return (a.shade or 0)<(b.shade or 0) end return a.id<b.id end)
  for _,d in ipairs(l) do
    local pot=X.potOf and X.potOf[d.id]
    rows[#rows+1]={id=d.id,name=d.name,icon=X.items.cloak and X.items.cloak.icon or 'i_cloak',item={id='cloak',dye=d.id,n=1},have=function(h) local s=h.longhunt return s and s.dyes and s.dyes[d.id] or false end,
      text=d.rare and 'A rare dye. The page Cloth and Dye tells the way to it.' or 'Ask a weaver for '..(pot and X.items[pot] and X.items[pot].name:lower() or 'this colour')..', and wear it.',own=function() return 'You wore this colour, or you own the pot.' end}
  end
  page('lh_dyes','Dyes',rows)
  -- The contents come first. Each page has a row there.
  rows={}
  for i,p in ipairs(X.book) do rows[i]={id=p.id,name=p.name,icon='i_letter',page=p,n=i+1,text=V.word(p.id) and 'A full page gives: '..V.word(p.id)..'.' or 'The pages of this book.',own=function() return V.word(p.id) and (V.full(p.id) and 'Yours: ' or 'A full page gives: ')..V.word(p.id)..'.' or 'The pages of this book.' end,have=function() return true end,verb=function() return 'Open' end,act=function() require 'book'.turn(i+1) V.open=true G.sound('move') end} end
  table.insert(X.book,1,{id='lh_contents',name='Book of Deeds',home=true,rows=rows,sum=V.sum,draw=V.draw,press=V.press,hint=function() for _,q in ipairs(X.book) do local r=V.rewards[q.id] if r and r.title and V.full(q.id) then return 'Title' end end end})
  V.home=X.book[1]
end
-- The rows that the hero has on a page.
function V.count(p) local n=0 for _,r in ipairs(p.rows) do if r.have(G.hero) then n=n+1 end end return n,#p.rows end
-- The pages that are full.
function V.sum(p) local n=0 for _,r in ipairs(p.rows) do local have,all=V.count(r.page) if have==all and all>0 then n=n+1 end end return n end
function V.word(id) local q=V.rewards[id] if not q then return end return q.title and 'the title "'..q.title..'"' or q.dye and 'a pot of '..X.dyes[q.dye].name or 'a banner for your house' end
function V.full(id) local s=G.hero and G.hero.longhunt return s and s.full and s.full[id] or false end

-- The contents ----------------------------------------------------------------------------------------------
-- One list of names that scrolls, with a bar and a number for the state of each page.
function V.draw(w,list,x,y,width,height)
  local U,F=require 'ui',require 'folio'
  local g=love.graphics
  local top,step=y+36,23
  local shown=max(3,min(#list,floor((height-44)/step)))
  local first=max(0,min(#list-shown,w.sel-1-floor(shown/2)))
  w.cols=1
  local ax,aw=x+12,width-30
  for k=1,shown do
    local i=first+k
    local r=list[i]
    local ay=top+(k-1)*step
    local have,all=V.count(r.book.page)
    local done=have==all and all>0
    local on=i==w.sel
    if on then g.setColor(1,.75,.36,.2) g.rectangle('fill',ax,ay,aw,step-2,3) g.setColor(1,.92,.66,.9) g.setLineWidth(1.5) g.rectangle('line',ax,ay,aw,step-2,3) g.setLineWidth(1) end
    F.label(r.book.name,ax+8,ay+step/2-1,done and 'aade78' or on and 'ffdb87' or 'fff3ce',nil,'l')
    F.label(have..' / '..all,ax+aw-8,ay+step/2-1,done and 'aade78' or on and 'ffdb87' or 'c9b48c',nil,'r')
    -- The line at the foot of the row grows with the page.
    if not on then
      g.setColor(.08,.05,.03,.7) g.rectangle('fill',ax+8,ay+step-3,aw-16,1.5)
      if have>0 then g.setColor(done and .67 or .93,done and .87 or .74,done and .47 or .4,.9) g.rectangle('fill',ax+8,ay+step-3,(aw-16)*have/all,1.5) end
    end
  end
  if shown<#list then
    local h=shown*step-2
    g.setColor(.08,.05,.03,.8) g.rectangle('fill',x+width-13,top,4,h,2)
    g.setColor(.93,.74,.4,.95) g.rectangle('fill',x+width-13,top+h*first/#list,4,h*shown/#list,2)
  end
end
function V.press(b,w,p)
  if b=='y' then
    -- The titles that the hero earned. The first choice is the usual title.
    local l={false}
    for _,q in ipairs(X.book) do local r=V.rewards[q.id] if r and r.title and V.full(q.id) then l[#l+1]=r.title end end
    if #l==1 then G.say('A full page can give you a title.') G.sound('deny') return true end
    local s=C.state()
    local at=1 for i,t in ipairs(l) do if t==s.title then at=i end end
    s.title=l[at%#l+1] or nil
    G.say('People call you: '..G.title()..'.',C.GOLD) G.sound('equip')
    return true
  end
  if b=='up' or b=='down' then w.sel=(w.sel-1+(b=='down' and 1 or -1))%#p.rows+1 G.sound('move') return true end
end

-- The rules ----------------------------------------------------------------------------------------------------
V.gentle={}
function V.look()
  -- Read the pack and the clothes. A dye counts when the hero wears it or owns the pot.
  local h=G.hero
  local s=C.state()
  s.dyes,s.sets,s.seen=s.dyes or {},s.sets or {},s.seen or {}
  local function dye(it)
    if not it then return end
    if it.dye and X.dyes[it.dye] then s.dyes[it.dye]=true end
    if V.pots[it.id] then for _,id in ipairs(V.pots[it.id]) do s.dyes[id]=true end end
  end
  for _,it in ipairs(h.pack) do dye(it) end
  for _,q in ipairs(X.slots) do dye(h.gear[q.id]) end
  for _,q in ipairs(X.sets) do if (h.sets[q.id] or 0)>=#q.pieces then s.sets[q.id]=true end end
end
-- Give the reward of each page that is full now.
function V.check()
  local h=G.hero
  local s=C.state()
  for _,p in ipairs(X.book) do
    local q=V.rewards[p.id]
    if q and not s.full[p.id] and #p.rows>0 then
      local all=true
      for _,r in ipairs(p.rows) do if not r.have(h) then all=false break end end
      if all then
        s.full[p.id]=true
        G.say('The page "'..p.name..'" is full.',C.GOLD) G.sound('triumph')
        h.fame=h.fame+25
        if q.title then s.title=q.title G.say('People call you '..q.title..' now.',C.GOLD)
        elseif q.dye then C.hand(G.item('dye_'..q.dye))
        elseif q.banner then s.trophies.own=s.trophies.own or {} s.trophies.own['banner_'..q.banner]=true G.say('A banner for your house is yours. The sign of your house can hang it on a wall.',C.GOLD) end
        return true
      end
    end
  end
end
function V.game(g,kit,P)
  G,X,World=g,require 'data',require 'world'
  X.book=X.book or {}
  V.pots={}
  -- The pot of a family holds five shades, and the hero sees all of them. A rare pot holds one.
  for id,pot in pairs(X.potOf or {}) do V.pots[pot]=V.pots[pot] or {} table.insert(V.pots[pot],id) end
  V.build(P)
  local title=G.title
  function G.title(...) local s=G.hero and G.hero.longhunt local t=type(s)=='table' and s.title return t or title(...) end
  local t,k=0,0
  G.on('update',function(dt)
    t=t-dt
    if t>0 then return end
    t=1
    local h=G.hero
    if h.shade or h.hp<=0 then return end
    k=k+1
    -- A calm animal near the hero gets its row.
    local s=h.longhunt
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if V.gentle[m.mob] and not m.dead and not (s and s.seen and s.seen[m.mob]) and (m.x-h.x)^2+(m.y-h.y)^2<4.5^2 and not m.under then s=C.state() s.seen=s.seen or {} s.seen[m.mob]=true end
    end
    if k%4==0 then V.look() end
    if k%6==0 and G.quiet>3 then V.check() end
  end)
  G.on('kneel',function(m) if m and m.mob then local s=C.state() s.seen=s.seen or {} s.seen[m.mob]=true end end)
end
return V
