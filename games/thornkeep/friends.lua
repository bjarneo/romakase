-- The windows of the beasts that follow the hero: the list of his steeds and pets, the commands of one beast, the cloths of the stable,
-- and the bars beside a beast during play. taming.lua and riding.lua hold the rules.
local X,G,M,H,Book=require 'data',require 'game',require 'deeds',require 'hero',require 'book'
local floor,ceil,min,max,sin=math.floor,math.ceil,math.min,math.max,math.sin
return function(U,kit)
local bar,color=kit.bar,kit.color
local white,gold,green,red,dim,plain='fff3ce','ffdb87','aade78','ff9582','c7b599','d8cce4'
local g=love.graphics
local make=U.make
local function def(p) return X.creatures[p.mob] end
local function mountOf(p) return def(p).ride and X.mounts[def(p).ride] end
local function wide(n) return n==1 and '1 place' or n..' places' end
local function lookOf(p,steed) return (steed or p.mob=='horse') and G.steedLook(p) or G.look(def(p).look) end
-- The health of a beast: its creature in the realm, or its record.
local function health(p)
  local m=G.findPet(p)
  local top=m and m.max or def(p).hp
  return floor(max(1,m and m.hp or p.hp or top)),floor(top)
end

-- The list ------------------------------------------------------------------------------------
-- What the journal tells about the beasts.
function U.beastLines()
  local h=G.hero
  local n=0 for _ in pairs(h.steeds) do n=n+1 end
  local _,p=G.nextSteed()
  return {{'Your beasts',white},{n==0 and 'You have no steed.' or n==1 and 'You have one steed.' or 'You have '..n..' steeds.'},{p and G.steedName(p)..' comes when you press '..U.key('r2')..'.' or n>0 and (n==1 and 'It rests' or 'They rest')..' after a fall. Your sleep helps.' or 'Tame a beast that can carry you, or buy a horse at a stable.',p and green or nil},
    {#h.pets==0 and 'No pet follows you.' or #h.pets==1 and 'One pet follows you.' or #h.pets..' pets follow you.'},{'They use '..G.placesUsed()..' of '..G.PLACES..' places.'}}
end
-- The speed of a steed in words. A hero on foot has the speed 1.
local function pace(v) return ('%d percent faster than you'):format(floor((v-1)*100+.5)) end
make.beasts=function(first)
  local w={title='Your beasts',width=430,height=236,split=.45}
  w.status=function() return 'Pets: '..G.placesUsed()..' of '..G.PLACES..' places' end
  w.rows=function()
    local h,l=G.hero,{{text='Steeds',head=true}}
    for _,q in ipairs(X.mounts) do
      local p=q.mob and h.steeds[q.mob]
      if p then
        local best=h.steed==p.mob
        l[#l+1]={text=p.name,beast=p,steed=true,c=p.rest and dim or best and gold or white,right=p.rest and 'rests '..G.restLeft(p) or h.mountPet==p and 'below you' or best and 'chosen' or nil,rc=p.rest and red or gold}
      end
    end
    if #l==1 then l[2]={text='None yet',c=dim} end
    l[#l+1]={text='Pets',head=true}
    for _,p in ipairs(h.pets) do l[#l+1]={text=p.name,beast=p,right=wide(G.placesOf(p.mob)),rc=dim} end
    if #h.pets==0 then l[#l+1]={text='None yet',c=dim} end
    l[#l+1]={text='Taming',head=true}
    l[#l+1]={text='Beaten beasts kneel',right=h.flags.steeds_hunter and 'No' or 'Yes',rc=h.flags.steeds_hunter and red or green,switch=true}
    if first then for i,r in ipairs(l) do if r.beast==first then w.sel=i end end first=nil end
    return l
  end
  w.detail=function(r)
    local h,p=G.hero,r.beast
    if r.switch then return {{'Beaten beasts kneel',white},{'A beast that you can tame kneels when it is almost beaten.'},{'Choose No when you hunt for meat and hides.'}} end
    if not p then return {{r.text,dim},{'A beast that can carry you is a steed. It needs no place.'},{'Pets fight beside you. They share '..G.PLACES..' places.'}} end
    local q,now,top=mountOf(p),health(p)
    local l={{p.name,h.steed==p.mob and r.steed and gold or white}}
    if r.steed then
      l[#l+1]={p.rest and 'It rests for '..G.restLeft(p)..'. Your sleep counts.' or 'Health '..now..' of '..top,p.rest and red or now<top*.4 and red or nil}
      l[#l+1]={pace(q.speed)}
      if q.gift then l[#l+1]={q.gift,green} end
      if p.cloth and X.cloths[p.cloth] then l[#l+1]={X.cloths[p.cloth].name..' saddle cloth'} end
    else
      l[#l+1]={'Health '..now..' of '..top,now<top*.4 and red or nil}
      l[#l+1]={'It takes '..wide(G.placesOf(p.mob))..'.'}
      if q then l[#l+1]={h.steeds[p.mob] and 'You ride another one of its kind.' or 'It can carry you.',not h.steeds[p.mob] and green or nil} end
    end
    return l
  end
  w.paint=function(r,x,y,wide)
    if not r.beast then return 0 end
    return Book.picture('beast',lookOf(r.beast,r.steed),x,y,wide,64,r.beast.rest and {still=true} or nil)
  end
  w.lively=1/20
  w.hints=function(r)
    local h,p=G.hero,r.beast
    if r.switch then return {{'a','Change'},{'b','Close'}} end
    if not p then return {{'b','Close'}} end
    if r.steed then return {{'a',h.steed==p.mob and 'Call' or 'Choose'},{'x','Make it a pet'},{'y','Set free'},{'b','Close'}} end
    local m=G.findPet(p)
    local l={}
    if m then l[1]={'a',m.stay and 'Follow' or 'Stay'} end
    if mountOf(p) and not h.steeds[p.mob] then l[#l+1]={'x','Make it a steed'} end
    l[#l+1]={'y','Set free'} l[#l+1]={'b','Close'}
    return l
  end
  w.act=function(r,b)
    local h,p=G.hero,r.beast
    if r.switch then if b=='a' then h.flags.steeds_hunter=not h.flags.steeds_hunter or nil G.sound('select') end return end
    if not p then return end
    if b=='y' then
      U.open('say',{who=p.name,text={'Do you want to set '..p.name..' free? It goes its own way.'},yes='Set it free',ask=function() M.setFree(p) w.list=nil end})
    elseif r.steed and b=='a' then
      if h.steed~=p.mob then h.steed=p.mob G.sound('equip') G.say(G.steedName(p)..' is your steed now.',gold)
      elseif h.mountPet==p then G.say('You ride it already.')
      else U.stack={} G.callSteed(p) end
    elseif r.steed and b=='x' then if G.toPet(p) then G.sound('equip') G.say(p.name..' fights beside you now.',gold) end
    elseif b=='x' and mountOf(p) then if G.toSteed(p) then G.sound('equip') G.say(G.steedName(p)..' is your steed now.',gold) end
    elseif b=='a' then local m=G.findPet(p) if m then m.stay=not m.stay m.target=nil G.sound('select') end end
  end
  return w
end
-- The commands for the beast m beside the hero.
make.pet=function(m)
  local w={title=m.name,width=230,height=140}
  w.status=function() return floor(m.hp)..'/'..m.max end
  w.rows=function()
    local l={{text=m.stay and 'Follow me' or 'Stay here',id='stay'}}
    if m.def.ride then l[#l+1]={text='Ride',right=U.key('r2'),id='ride'} end
    l[#l+1]={text='Feed',right=G.count('meat')..' meat',id='feed'}
    l[#l+1]={text='All your beasts',id='all'}
    l[#l+1]={text='Set free',id='free',c=red}
    return l
  end
  w.act=function(r)
    if r.id=='stay' then m.stay=not m.stay m.target=nil
    elseif r.id=='ride' then G.ride(m)
    elseif r.id=='feed' then
      if G.count('meat')<1 then G.say('You have no raw meat.',red) return end
      G.take('meat',1) m.hp=min(m.max,m.hp+m.max*.4) G.sound('eat') return
    elseif r.id=='all' then U.open('beasts',m.pet)
    else M.release(m) end
    return 'close'
  end
  return w
end

-- The cloths of the stable ----------------------------------------------------------------------
-- A tab of the shop. Its rows are the colours, and side changes the steed that wears them.
local dressed
local function customer()
  local h=G.hero
  if dressed and h.steeds[dressed.mob]==dressed then return dressed end
  dressed=h.steed and h.steeds[h.steed]
  return dressed
end
function U.clothRows()
  local l,p={},customer()
  if not p then return l end
  for i,c in ipairs(X.cloths) do
    local worn=p.cloth==i
    l[i]={text=c.name..' cloth',cloth=i,right=worn and 'worn' or ''..c.price,rc=worn and green or c.price<=G.hero.gold and gold or red,c=worn and green or white,
      lines={{c.name..' saddle cloth',white},{'For '..G.steedName(p):gsub('^The','the')..'.'},{worn and 'It wears this one.' or 'It costs '..c.price..' gold.',worn and green or nil}}}
  end
  if p.cloth then l[#l+1]={text='No cloth',cloth=0,lines={{'No cloth',white},{'The stable takes the cloth back. It pays nothing for it.'}}} end
  return l
end
local try={}
function U.clothPicture(r,x,y,wide)
  local p=customer()
  if not p or not r.cloth then return 0 end
  local cloth=r.cloth>0 and r.cloth or nil
  if try.mob~=p.mob or try.cloth~=cloth then try={mob=p.mob,cloth=cloth} end
  return Book.picture('cloth',G.steedLook(try),x,y,wide,74,{go=2.4})
end
-- The next steed of the hero in the order of the mounts.
function U.nextCustomer()
  local h,p,first=G.hero,customer(),nil
  local after
  for _,q in ipairs(X.mounts) do
    local s=q.mob and h.steeds[q.mob]
    if s then if after then dressed=s return end first=first or s if s==p then after=true end end
  end
  dressed=first
end
function U.buyCloth(i) local p=customer() if p then M.buyCloth(p,i>0 and i or nil) end end

-- During play -----------------------------------------------------------------------------------------
-- at(e) returns the place of a creature on the screen. The time of a beast that kneels runs down in a bar over its head, and a red bar
-- fills while the hero holds the button to strike it. The health of a steed stands below its rider after a blow.
function U.beastSigns(at)
  local h=G.hero
  for _,m in ipairs(G.mobs) do
    if m.yield and not m.dead and G.dist(m,h)<13 then
      local x,y=at(m)
      x,y=floor(x),floor(y-30-(m.tall or 0))
      local held=G.insists() and h.insist>.12 and G.focus and G.focus.mob==m
      local v=m.yield/(m.bowed or 12)
      bar(x-13,y,26,2,held and h.insist or v,held and 'ff6a4a' or v<.3 and (sin(G.time*12)>0 and 'fff0a0' or 'd8b048') or 'b6f08a')
    end
  end
  local p=h.mountPet
  if p and p.hp and not h.shade then
    local v=p.hp/def(p).hp
    local since=G.time-(h.steedT or -99)
    if since<5 or v<.5 then
      local x,y=at(h)
      bar(floor(x)-14,floor(y)+7,28,2,v,since<.25 and 'ffffff' or v<.3 and 'ff6a4a' or 'e8a04a')
    end
  end
end
end
