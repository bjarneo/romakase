-- Trophies for the house of the hero: heads on boards, banners and small statues. The bowyer makes heads and statues of foes that the
-- hero defeated. A full page of the Book of Deeds gives a banner. The sign of a house hangs them on its places.
-- hero.longhunt.trophies.own[id]=true for each piece, and trophies.at['x,y'] is a list of the pieces in the house at this place, '' for empty.
-- A piece hangs in one house at a time.
local V={}
local floor=math.floor
local C=require 'more.longhunt.core'
-- kind head hangs on a wall, kind banner too, and kind statue stands before the wall. mob is the foe, and n the victories that it needs.
V.list={}
V.of={}
local function add(id,q) q.id=id q.sprite='lh_'..id V.list[#V.list+1]=q V.of[id]=q end
for _,q in ipairs{{'old_bramble',160},{'slagtooth',220},{'mother_murk',260},{'hoarback',280},{'old_soot',300},{'pale_knight',340},{'greywhisker',220},{'glasstail',280},{'old_skrik',180},{'aska_red',520},{'lampwing',240},{'pearlback',260},{'thornhorn',160},
  {'thunder_ox',480},{'great_wolf',200},{'white_elder',560},{'eldorm',900},{'hydra',620}} do add('head_'..q[1],{kind='head',mob=q[1],price=q[2]}) end
for _,q in ipairs{{'old_scree',520},{'hrym',540},{'drowned_queen',540},{'orm',700},{'nidhogg',620},{'fafnir',620},{'medusa',520},{'eight_serpent',760},{'surtar',760},{'cyclops',260},{'dragon',400}} do add('statue_'..q[1],{kind='statue',mob=q[1],price=q[2]}) end
add('statue_whelp',{kind='statue',price=300,whelp=true,name='Your small dragon'})
V.banners={hunt='The Long Hunt',linden='The Linden',pirates='The Broken Flag',wyrms='The Wyrms',sky='The Sky',dragons='The Dragons',steppe='The Steppe',lanterns='The Lanterns',sails='The Black Sails'}
for _,id in ipairs{'hunt','linden','pirates','wyrms','sky','dragons','steppe','lanterns','sails'} do add('banner_'..id,{kind='banner',name='Banner of '..V.banners[id]:gsub('^The ','the ')}) end
local G,X,World
function V.state() local s=C.state().trophies s.own=s.own or {} s.at=s.at or {} return s end
function V.name(id)
  local q=V.of[id]
  if q.name then return q.name end
  local n=X.creatures[q.mob].name
  return (q.kind=='head' and 'Head of ' or 'Statue of ')..n:gsub('^The ','the ')
end
function V.can(q)
  local h=G.hero
  if q.whelp then local s=h.longhunt return s and s.dragon and (s.dragon.stage or 0)>0 or false end
  if not q.mob then return false end
  local s=h.longhunt
  return s and s.kills and (s.kills[q.mob] or 0)>0 or h.bosses[q.mob]~=nil and (h.bosses[q.mob].n or 0)>0
end
-- The places in a house: {x,y,side}. side 1 is the wall on the right of the picture, side 2 the wall on the left. A shelf or a hearth takes
-- its place. The two walls near the viewer stay free, because the open front does not show them.
local high={shelf=true,hearth=true,banner=true,statue=true,brazier=true,forge=true,altar=true,cauldron=true,loom=true}
local plans={}
function V.places(plan)
  local l=plans[plan]
  if l then return l end
  l={} plans[plan]=l
  local p=X.houses[plan]
  local full={}
  for _,t in ipairs(p.things) do if high[t[1]] then full[t[2]..','..t[3]]=true end end
  -- A station can come later, so its place stays free too.
  for _,t in ipairs(p.slots) do full[t[1]..','..t[2]]=true end
  local last=-9
  for i=1,p.w-2 do if not full[i..',1'] and i-last>=2 then l[#l+1]={i,1,1} last=i end end
  last=-9
  for j=2,p.h-2 do if not full['1,'..j] and j-last>=2 then l[#l+1]={1,j,2} last=j end end
  return l
end
function V.key(q) return q.x..','..q.y end
function V.set(q,i,id)
  local s=V.state()
  if id then for _,l in pairs(s.at) do for k,v in pairs(l) do if v==id then l[k]='' end end end end
  local l=s.at[V.key(q)] or {}
  s.at[V.key(q)]=l
  for k=1,#V.places(q.plan) do l[k]=l[k] or '' end
  l[i]=id or ''
end
function V.buy(id)
  local q,h=V.of[id],G.hero
  local s=V.state()
  if s.own[id] or not q.price then G.sound('deny') return false end
  if not V.can(q) then G.say(q.whelp and 'Come back with a small dragon that sits still.' or 'Bring me something to work from. Defeat it first.',C.BAD) G.sound('deny') return false end
  if h.gold<q.price then G.say('You need '..q.price..' gold.',C.BAD) G.sound('deny') return false end
  h.gold=h.gold-q.price
  s.own[id]=true
  G.sound('buy') G.say('The '..V.name(id):sub(1,1):lower()..V.name(id):sub(2)..' is yours. The sign of your house gives it a place.',C.GOLD)
  return true
end

function V.game(g,kit,P)
  G,X,World=g,require 'data',require 'world'
  local R
  -- A house that the hero sells gives its pieces back, because nothing shows them any more.
  G.on('load',function()
    local s=G.hero.longhunt
    s=type(s)=='table' and s.trophies
    if type(s)~='table' then return end
    s.own=type(s.own)=='table' and s.own or {} s.at=type(s.at)=='table' and s.at or {}
    for id in pairs(s.own) do if not V.of[id] then s.own[id]=nil end end
    for k,l in pairs(s.at) do if type(l)~='table' then s.at[k]=nil else for i,v in pairs(l) do if v~='' and not s.own[v] then l[i]='' end end end end
  end)
  -- The key of each house, so the scene makes no strings.
  local keys=setmetatable({},{__mode='k'})
  G.on('scene',function(_,draw)
    local h=G.hero
    local s=h.longhunt and h.longhunt.trophies
    if not s or not s.at then return end
    for _,q in ipairs(G.houses) do
      local b=q.build
      -- Only the house around the hero is open.
      if b and h.x>=q.x and h.x<=q.x+X.houses[q.plan].w and h.y>=q.y and h.y<=q.y+X.houses[q.plan].h then
        local key=keys[q] if not key then key=V.key(q) keys[q]=key end
        local l=s.at[key]
        if l then
          R=R or package.loaded.render
          for i,p in ipairs(V.places(q.plan)) do
            local id=l[i]
            local t=id and V.of[id]
            local sp=t and R.sprites[t.sprite]
            if sp then
              local e=draw.temp()
              e.sprite,e.flip=sp,p[3]==2
              if t.kind=='statue' then e.x,e.y=q.x+p[1]+.5,q.y+p[2]+.5 e.shadow=3
              elseif p[3]==1 then e.x,e.y,e.lift=q.x+p[1]+.5,q.y+p[2]+.06,t.kind=='banner' and 4 or 15
              else e.x,e.y,e.lift=q.x+p[1]+.06,q.y+p[2]+.5,t.kind=='banner' and 4 or 15 end
              e.z=World.z(e.x,e.y)
              draw.push(e)
            end
          end
        end
      end
    end
  end,0.15)
end
function V.ui(U,kit)
  local make=U.make
  local white,dim,gold,good='f0e8f8','a89cc0','ffda48','9ae05a'
  local function lines(id,q)
    local own=V.state().own[id]
    return {{V.name(id),gold},{own and 'It is yours.' or q.price and 'Price '..q.price..' gold',own and good or gold},{q.kind=='head' and 'It hangs on a wall of your house.' or q.kind=='statue' and 'It stands before a wall of your house.' or 'It hangs on a wall of your house.'}}
  end
  -- The piece on a plate, large. paint returns the height that it takes.
  local function paint(r,x,y,wide)
    local id=r.trophy or r.id
    if not id or not V.of[id] then return 0 end
    love.graphics.setColor(0,0,0,.34) love.graphics.rectangle('fill',x,y,wide,70,3) love.graphics.setColor(1,1,1)
    U.icon(V.of[id].sprite,x+wide/2,y+35,2)
    return 76
  end
  U.pages.Trophies={empty='Defeat a rare creature or a great foe. Then I can carve something for you.',hints={{'a','Buy'},{'b','Close'}},
    rows=function()
      local l={}
      for _,q in ipairs(V.list) do if q.price and (V.can(q) or V.state().own[q.id]) then
        local own=V.state().own[q.id]
        local r={text=V.name(q.id),icon=q.sprite,trophy=q.id,right=own and 'Yours' or q.price..'',rc=own and good or G.hero.gold>=q.price and gold or C.BAD,lines=lines(q.id,q)}
        r.lines[#r.lines+1]=#G.houses==0 and {'You need a house for it. A deed is not cheap.',C.BAD} or nil
        l[#l+1]=r
      end end
      return l
    end,
    act=function(r,b,w) if b=='a' and V.buy(r.trophy) then w.list=nil end end}
  local store=make.shop
  make.shop=function(a,...)
    local w=store(a,...)
    local old=w.paint
    w.paint=function(r,...) if r.trophy then return paint(r,...) end return old and old(r,...) or 0 end
    return w
  end
  local shop=require('data').shops.bow
  if shop then shop.pages=shop.pages or {} shop.pages[#shop.pages+1]='Trophies' end
  -- The walls of a house.
  make.lh_walls=function(q)
    local w={title='Your walls',width=320,height=196,split=.5}
    w.rows=function()
      local l,at={},V.state().at[V.key(q)] or {}
      for i,p in ipairs(V.places(q.plan)) do
        local id=at[i]
        id=id and id~='' and V.of[id] and id
        l[i]={text=id and V.name(id) or 'Free place',c=id and white or dim,icon=id and V.of[id].sprite or nil,i=i,id=id,lines={{p[3]==1 and 'Back wall, place '..p[1] or 'Side wall, place '..p[2],gold},{id and V.name(id) or 'Nothing hangs here.'}}}
      end
      return l
    end
    w.detail=function(r) return r.lines end
    w.paint=paint
    w.hints=function(r) return r.id and {{'a','Change'},{'x','Take down'},{'b','Back'}} or {{'a','Choose'},{'b','Back'}} end
    w.act=function(r,b)
      if b=='x' and r.id then V.set(q,r.i,nil) w.list=nil G.sound('equip') elseif b=='a' then U.open('lh_piece',{q=q,i=r.i,back=w}) end
    end
    return w
  end
  make.lh_piece=function(a)
    local w={title='Choose a piece',width=320,height=196,split=.5,empty='You own no trophy. The bowyer makes heads and statues of your foes. A full page of the Book of Deeds gives a banner.'}
    w.rows=function()
      local l,s={},V.state()
      local used={} for _,at in pairs(s.at) do for _,id in pairs(at) do used[id]=true end end
      for _,q in ipairs(V.list) do if s.own[q.id] then l[#l+1]={text=V.name(q.id),icon=q.sprite,id=q.id,right=used[q.id] and 'Hangs' or nil,rc=dim,lines=lines(q.id,q)} end end
      return l
    end
    w.detail=function(r) return r.lines end
    w.paint=paint
    w.act=function(r,b) if b=='a' then V.set(a.q,a.i,r.id) a.back.list=nil G.sound('equip') return 'close' end end
    return w
  end
  local house=make.house
  make.house=function(q,...)
    local w=house(q,...)
    local rows,act=w.rows,w.act
    w.rows=function(...)
      local l=rows(...)
      local at,n=V.state().at[V.key(q)] or {},0
      for _,id in pairs(at) do if id~='' then n=n+1 end end
      table.insert(l,2,{text='Trophies on the walls',id='lh_walls',right=n..' of '..#V.places(q.plan),lines={{'Trophies on the walls',white},{'Heads, banners and small statues.'},{'The bowyer makes heads and statues of your foes.',dim}}})
      return l
    end
    w.act=function(r,...) if r.id=='lh_walls' then U.open('lh_walls',q) return end return act(r,...) end
    return w
  end
end
return V
