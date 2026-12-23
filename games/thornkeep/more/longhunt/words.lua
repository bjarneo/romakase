-- The words of the long hunt: the trace of each rare creature with its story, the posts beside the beds of the great foes, the rumours, the
-- criers, the page in the Book of Names, the journal and the map.
-- A trace has a story in three lines. The first line comes from people, and each look at the trace gives the next one. The last line of
-- each story tells the rule of the creature.
local V={}
local floor,min,max,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local C=require 'more.longhunt.core'
-- label: the word on the button. trace: what the hero sees. story: three lines. after: what grows at the place of the last victory.
V.rares={
  old_bramble={many=2,label='Look at the roses',clue='Wild roses grow over night where he sleeps, in the grass of Briar Vale.',trace='Roses, and nobody planted them. Between them are the prints of a heavy boar.',after='roses',done='The roses stay. Bees come to them.',
    story={'A boar in Briar Vale lay in a rose hedge for a whole winter. In spring the hedge got up and went with him.','A gardener of Rowanmere followed him for a year, for cuttings. She never got one. She got a story.','When he shakes himself, the thorns fly in a ring. Close to his side, none of them hits you.'},rest='Here fell Old Bramble.'},
  slagtooth={many=2,label='Look at the stone',clue='Copper Pass has rocks with bites in them. Slagtooth had his breakfast there.',trace='A rock with a bite in it. The edge is melted, and it is still warm.',after='ore',done='Ore lies open here now, as if somebody had peeled the ground.',
    story={'A lizard in Copper Pass eats ore. The miners call him Slagtooth, and they call him thief.','He ate forty years of silver. A merchant has the sum in a book, with the date of each bite.','Hot slag does not like cold. A blade with frost makes him stiff, and then he hisses.'},rest='Here fell Slagtooth.'},
  mother_murk={many=2,label='Look at the foam',clue='In Night Fen, foam with small dark eyes lies beside the pools of Mother Murk.',trace='Foam, and in it a hundred dark eyes. All of them look at you.',after='caps',done='Small frogs sit here in the evening and sing out of tune.',
    story={'All frogs of the Night Fen stop when one voice begins. That is the mother of them.','She carries her children in her back. A fisher counted them once, and then he moved to a town.','When she throws her children out, her back is soft for a moment. Do not look at the children.'},rest='Here fell Mother Murk.'},
  hoarback={many=2,label='Look at the ice',clue='Ice with fur in it lies in Frostmark, in the shape of a bear that slept.',trace='A bed in the snow, as long as a boat. Ice stands around it, and white fur is in the ice.',after='frost',done='Frostferns grow in the old bed. Snow falls everywhere but here.',
    story={'In Frostmark, a hill of snow stood up behind two hunters. They still run.','She slept through one spring by mistake. The ice on her back never went away again.','She shakes the ice off, and it falls in a ring around her. Below it she is only a bear. Fire takes the ice at once.'},rest='Here fell Hoarback.'},
  old_soot={many=2,label='Look at the ash',clue='Black prints without a beginning cross the Ash Wall. That is Old Soot.',trace='Black prints of a hyena start in the middle of nowhere, and they end there too.',after='ember',done='The ash is only ash now. It is almost a pity.',
    story={'A guard of Cinderford chased a laugh along the Ash Wall. He found only smoke, and then the smoke bit him.','She slept in an oven once. The baker opened it, and she thanked him. He is not a baker any more.','She becomes smoke and comes out where you stand. No blade cuts smoke, so walk on and wait.'},rest='Here fell Old Soot.'},
  pale_knight={label='Look at the prints',clue='In each third night he rides through The Blight. White hoof prints show his way.',trace='White hoof prints. The grass in them is dead, and it is very well cut.',after='pale',done='No horse walks here at night now. Somebody planted a white flower.',
    story={'A knight in The Blight still rides to a battle. It ended before the oldest tree was a seed.','He greets with his lance before he comes. He was a polite man.','He comes in a straight line. One step to the side, and he has to turn his horse.'},rest='Here fell the Pale Knight.'},
  greywhisker={many=3,label='Look at the bark',clue='Deep cuts in the bark, higher than a man, show the way of Greywhisker through the Elder Weald.',trace='Five cuts in the bark, higher than your head. One grey whisker hangs in the wood.',after='fern',done='Deer lie down in the fern here, all of them on one side.',
    story={'In the Elder Weald the fern looks back at you. The hunters of Alderglen leave a fish for it.','Seven hunters say that they shot him. He has seven scars and seven arrows in his bed.','He leaps two times. After the second leap he looks for you, and that is your moment.'},rest='Here fell Greywhisker.'},
  glasstail={label='Look at the glass',clue='The sand of the Amber Reach has melted into glass where Glasstail fought.',trace='The sand is glass here, in three straight lines that meet at one point.',after='glass',done='The glass sings when the wind comes from the sea.',
    story={'A caravan in the Amber Reach saw a small sun on the ground at noon. It had legs.','Her tail is clear glass. A jeweller of Saltmarket went to buy it. She did not sell.','Her tail breaks the light into three beams. At night it is dark, and she has only a sting.'},rest='Here fell Glasstail.'},
  old_skrik={label='Look into the nest',clue='Old Skrik builds with spoons and rings. His nests on the Gull Shore shine.',trace='A nest of twigs, spoons, two buckles and a door key. An egg made of wood lies in the middle.',after='gold',done='The people of Gullhaven came for their spoons. They left one, out of respect.',
    story={'Gullhaven has no spoons. Ask why, and people point at the sky.','He stole the bell rope of the harbour, and then he came back for the bell.','He takes gold with a dive. With gold in his beak he is slow, and you get it back with a little more.'},rest='Here fell Old Skrik.'},
  aska_red={label='Look at the lines',clue='Two burnt lines cross each other on Sunder Isle. Aska the Red signs her work.',trace='Two black lines cross each other on the ground. No other fire on this isle is so straight.',after='scales',done='The lines fill with red poppies.',
    story={'Sailors near Sunder Isle see a red line in the sky in the evening. It is not the sun.','Old arrows stand in her back, with the marks of three kingdoms. Two of them are gone.','She burns one line from the air, and then a second one across it. Leave the first, but not along the second.'},rest='Here fell Aska the Red.'},
  lampwing={label='Look at the moths',clue='At the shore of the Lantern Isles, a hundred moths dance around no light at all.',trace='A hundred white moths turn around one place in the air. Nothing is there. Not any more.',after='moths',done='The moths found a street lamp. They tell everybody about her.',
    story={'Three ships of the Lantern Isles followed a lamp home. It was not a lamp, and it was not home.','She is a bat with a light in her chest. The children say that she ate a star, and that she is sorry.','Before the flash her lamp grows. Go away from it. After the flash it is out, and she is blind.'},rest='Here fell Lampwing.'},
  pearlback={label='Look at the shells',clue='On Pearl Cay, a wide furrow in the sand and broken shells lead to Pearlback.',trace='A furrow in the sand, as wide as a cart. Broken shells lie on both sides, and one half pearl.',after='pearls',done='The tide brings a pearl here on each morning. Somebody is quicker than you.',
    story={'A rock on Pearl Cay was not there last week. Next week it is not there either.','He is a hundred years old, and he makes one pearl in each winter. He knows all their names.','When he closes his shell, wait. A ring of water comes, and then he opens it to breathe. Strike then.'},rest='Here fell Pearlback.'},
  thornhorn={many=2,label='Look at the thorns',clue='On the isle of the elves, thorns grow in rows where Thornhorn walks without sleep.',trace='Thorns in three straight rows, and hair of a stag on them. The leaves around them hang down.',after='leaves',done='Clover grows here. A stag sleeps in it on some mornings.',
    story={'Far in the west, elves hear a stag at night. He walks, and he does not lie down.','A thorn of the dead wood grew into his head. It keeps him awake for forty years.','Three rows of thorns come out of the ground when he stamps. Stand between two of them.'},rest='Here a stag woke up.'}}
V.great={
  old_scree='A hill in Copper Pass has a tree on its shoulder, and it does not lie where it lay last year.',hrym='A giant with a shield of ice stands on the ice of Frostmark.',drowned_queen='A queen sings at night in a black pool of Night Fen.',
  thunder_ox='It comes out of the sea to the Gull Shore, but only in heavy rain.'}
-- A post beside the bed of each great foe, with words of people who were there. The last line tells the rule.
V.posts={
  old_scree={who='A board of the miners of Copperholt',text={'DANGER. This hill moves. Do not dig. Do not picnic.','He is all plates. A pick only rings on him.','But after his great blow he has to kneel. Then hit his back, and shout. We come.'}},
  hrym={who='Words, cut into a whale bone',text={'Hrym lies here when he lies. When he stands, run.','His shield stops each blow from the front. It is ice, and ice hates fire.','No fire? Then go around him. He is slow to turn.'}},
  drowned_queen={who='A board of the lantern wardens',text={'She sings from dusk until dawn. She had a ship, a crown and a bad map.','In the dark she is mist, and your blade goes through her. In the light she has a body.','Keep the four fires burning. She puts them out, and you light them again.'}},
  thunder_ox={who='A plank on the beach',text={'If the rain is heavy and the sea jumps, count the thunder.','It has ONE leg. When it lands, the ground makes rings. Roll through each ring as it comes to you.','After three leaps it has no breath. My brother told me that. He runs a drum shop now.'}}}
V.crier={
  old_scree='Hear me! The hill in Copper Pass stands up again! Dagna Holt looks for somebody with a strong arm!',hrym='Hear me! Hrym stands on the ice of Frostmark! Bring fire! Bring a lot of it!',drowned_queen='Hear me! The Drowned Queen sings in Night Fen! The wardens light their lamps tonight!'}
local G,X,World
function V.clue(id) return V.rares[id] and V.rares[id].clue or V.great[id] or '' end
function V.data(X_,P)
  X=X_
  for _,q in ipairs(P.part 'rares'.list) do local r=V.rares[q.id] X.rumours[#X.rumours+1]=r.story[1] X.rumours[#X.rumours+1]=r.story[2] end
  for _,s in ipairs{'The boards pay for one great hunt on each day. Look at the first line.','A black egg of a dragon is not dead. It is cold. That is a difference.','In heavy rain, stay away from the beaches of the Gull Shore. Or go there, if you want to own a drum.',
    'The bowyer carves heads for a wall. He needs to know that the owner does not need it any more.'} do X.rumours[#X.rumours+1]=s end
  local T=X.talk
  local function speak(l,...) if l then for _,s in ipairs{...} do l[#l+1]=s end end end
  speak(T.folk,'My cousin has the head of a boar on her wall. It has roses on it. She waters it.','A young dragon eats berry pie. I did not ask how they know that.')
  speak(T.adventurer,'Thirteen creatures of this realm have a name and no friends. I met two. I met them once.','Read the trace first. The trace always tells how it fights.')
  speak(T.stable,'A dragon grows on five days with food. Not five meals. Five days. They think about it.')
  X.names=X.names or {}
  local rows={
    {id='thunder_ox',name='The Thunder Ox',look='thunder_ox',price=4,text='One leg, no horns and the voice of a storm. It comes out of the sea with the heavy rain.',sign='Something jumps from wave to wave in heavy rain',against='Roll through each ring. After three leaps it needs its breath'},
    {id='old_scree',name='Old Scree',look='old_scree',price=4,text='A mountain that got tired of lying. The tree on his shoulder is older than Copperholt.',sign='A hill that was not there last year',against='His great blow makes him kneel, and then his back is soft'},
    {id='hrym',name='Hrym of the Ice',look='hrym',price=4,text='He holds the ice of the north like a gate, and he lets nobody through.',sign='The lake rings with slow steps',against='Fire breaks his shield. His back has none'},
    {id='drowned_queen',name='The Drowned Queen',look='drowned_queen',price=4,text='She sank with her ship, and she never took the crown off.',sign='A song from a black pool at night',against='Light gives her a body. Keep the four fires burning'}}
  for _,q in ipairs(P.part 'rares'.list) do local r=V.rares[q.id] local c=X.creatures[q.id]
    if c then rows[#rows+1]={id=q.id,name=c.name,look=c.look or q.id,price=2,text=r.story[1],sign=r.clue,against=r.story[3]} end end
  X.names[#X.names+1]={id='longhunt',name='Tales of the Long Hunt',tab='Hunt',rows=rows}
end

-- The traces in the world --------------------------------------------------------------------------------------------
local function dist(a,x,y) return sqrt((a.x-x)^2+(a.y-y)^2) end
-- Good places around a point: a fixed ring of offsets, without those that stand on a tree, in water or on a road.
local rings={}
local function ring(x,y,n,r0)
  local key=floor(x*10)..','..floor(y*10)..','..n
  local l=rings[key]
  if l then return l end
  l={} rings[key]=l
  for k=0,17 do
    if #l>=n then break end
    local a,r=k*2.4+x,r0+k*.16
    local u,v=x+cos(a)*r,y+sin(a)*r
    local i=floor(v)*C.D.W+floor(u)
    if World.clear(u,v,.35) and World.thing[i]==0 and World.floor[i]==0 then l[#l+1]={u,v,k} end
  end
  return l
end
V.ring=ring
-- The trace lies 3 tiles beside the bed, so it does not hide its creature.
function V.beside(p) local q=ring(p[1]+.5,p[2]+.5,1,3)[1] if q then return q[1],q[2] end return p[1]+.5,p[2]+.5 end
function V.game(g,kit,P)
  G,X,World=g,require 'data',require 'world'
  local R
  local list=P.part 'rares'.list
  local near,nearT={},0
  local offers={}
  local function offer(id,kind) local k=id..kind local f=offers[k] if not f then f={kind='longhunt_look',label=kind=='trace' and V.rares[id].label or kind=='rest' and 'Read the stone' or 'Read the board',of=id,what=kind} offers[k]=f end return f end
  -- The traces within the view. The list changes two times in each second, so the scene makes no tables.
  local pool={}
  local function put(n,id,what,x,y)
    local q=pool[n] or {} pool[n]=q
    q.id,q.what,q.x,q.y,q.offer=id,what,x,y,offer(id,what)
    q.ring=what=='rest' and ring(x,y,6,1.1) or what=='trace' and ring(x,y,V.rares[id].many or 1,.5) or nil
    near[n]=q
    return n
  end
  local rides={}
  for _,s in ipairs(World.places.spawns) do if s.k=='pale_knight' then rides[#rides+1]=s end end
  local function look()
    local h,n=G.hero,0
    for i=#near,1,-1 do near[i]=nil end
    if h.y>=C.D.LAND then return end
    local s=h.longhunt
    for _,q in ipairs(list) do
      local x,y
      if q.id=='pale_knight' then for _,r in ipairs(rides) do if dist(h,r.x,r.y)<26 then x,y=r.x+1.4,r.y+1.4 end end
      else local p=C.spot(q.id) if p then x,y=V.beside(p) end end
      if x and dist(h,x,y)<26 then n=put(n+1,q.id,'trace',x,y) end
      local r=s and s.rest and s.rest[q.id]
      if r and dist(h,r[1],r[2])<26 then n=put(n+1,q.id,'rest',r[1],r[2]) end
    end
    for id,p in pairs(C.places.posts or {}) do if dist(h,p[1],p[2])<26 then n=put(n+1,id,'post',p[1]+.5,p[2]+.5) end end
  end
  V.lookAgain=look
  G.on('update',function(dt) nearT=nearT-dt if nearT<=0 then nearT=.5 look() end end)
  for _,name in ipairs{'reset','new','load','visit'} do G.on(name,function() nearT=0 for i=#near,1,-1 do near[i]=nil end end) end
  local function push(draw,x,y,sprite,flip,lift,shadow)
    R=R or package.loaded.render
    local s=R and R.sprites[sprite]
    if not s then return end
    local e=draw.temp()
    e.x,e.y,e.z,e.sprite,e.flip,e.lift,e.shadow=x,y,World.z(x,y),s,flip,lift,shadow
    draw.push(e)
  end
  local names={}
  local function name(a,b) local t=names[a] if not t then t={} names[a]=t end local s=t[b] if not s then s=a..b t[b]=s end return s end
  local moth={200,214,255,54}
  G.on('scene',function(_,draw)
    R=R or package.loaded.render
    for i=1,#near do
      local q=near[i]
      if q.what=='post' then push(draw,q.x,q.y,'lh_post',false,0,2)
      elseif q.what=='rest' then
        push(draw,q.x,q.y,'lh_cairn',false,0,3)
        local l=q.ring
        for k=1,#l do push(draw,l[k][1],l[k][2],name('lh_after_',V.rares[q.id].after),l[k][3]%2==0,0) end
      elseif q.id=='lampwing' then
        for k=0,8 do local a=G.time*(.7+k%3*.3)+k*2.1 local r=.5+k%4*.22 push(draw,q.x+cos(a)*r,q.y+sin(a)*r,name('lh_moth_',floor(G.time*9+k)%2+1),k%2==0,18+sin(G.time*1.7+k*1.3)*9+k%3*5) end
        push(draw,q.x,q.y,'lh_trace_lampwing',false,0,2)
        draw.lamp(q.x,q.y,World.z(q.x,q.y)+20,moth)
      else
        local l=q.ring
        for k=1,#l do push(draw,l[k][1],l[k][2],name('lh_trace_',q.id),l[k][3]%2==1,0,k==1 and 1 or nil) end
      end
    end
  end)
  G.on('focus',function(h,give)
    for i=1,#near do
      local q=near[i]
      local d=dist(h,q.x,q.y)
      if d<2 then local f=q.offer f.x,f.y=q.x,q.y give(d+.2,q.x,q.y,f) end
    end
  end)
  function V.look(f)
    local id=f.of
    if f.what=='post' then local q=V.posts[id] C.set('told_'..id,true) G.sound('select') G.open('say',{who=q.who,text=q.text}) return end
    local q=V.rares[id]
    local s=C.state()
    local name=X.creatures[id].name
    if f.what=='rest' then G.sound('select') G.open('say',{who='A small stone',text={q.rest..' '..C.won(id)..(C.won(id)==1 and ' victory.' or ' victories.'),q.done}}) return end
    -- Each look tells the next line of the story. A trace in another place is a new one.
    local at=s.heard[id] or 0
    local n=max(2,min(3,at+1))
    s.heard[id]=max(at,n)
    local t={q.trace}
    for k=at==0 and 1 or n,n do t[#t+1]=q.story[k] end
    local back=C.back(id)
    if back>0 then t[#t+1]='The trace is old. '..name..' comes back after about '..max(1,math.ceil(back/60))..(back<=60 and ' minute.' or ' minutes.') end
    G.sound('select') G.open('say',{who=name,text=t})
    G.hero.dirty=true
  end
  -- The creature comes out of its trace. This names it one time.
  local seenT=0
  G.on('update',function(dt)
    seenT=seenT-dt
    if seenT>0 then return end
    seenT=.6
    local h=G.hero
    for i=1,#G.mobs do local m=G.mobs[i]
      if P.prey[m.mob] and not m.dead and not m.secret and not m.named and dist(h,m.x,m.y)<9 then
        m.named=true
        local r=V.rares[m.mob]
        if r and m.mob~='pale_knight' then G.say(m.def.name..' is here.',C.HUNT) end
        G.voice(m,'call',1)
      end
    end
  end)
end

-- People ------------------------------------------------------------------------------------------------------------------
-- A crier names the great foe that is awake now, and he puts a mark on the map. The crier of the closest town speaks first about his own land.
function V.awake()
  local l={}
  for _,q in ipairs(C.pack.part 'great'.list) do if G.bossReady(q.id) and C.places.arenas[q.arena] then l[#l+1]=q end end
  return l
end
function V.cry(m)
  local l=V.awake()
  if #l==0 then return false end
  local t=m.npc.town and World.places.towns[m.npc.town]
  local q
  for _,k in ipairs(l) do if t and t.name==k.town then q=k end end
  q=q or l[C.day()%#l+1]
  C.set('told_'..q.id,true)
  G.open('say',{who=m.name,text={V.crier[q.id],V.great[q.id]..' I put a mark on your map.'}})
  return true
end
function V.deeds(M,kit)
  kit.labels.longhunt_look,kit.labels.longhunt_knock='Look','Knock'
  M.first.longhunt_look,M.first.longhunt_knock=.6,1
  function M.do_.longhunt_look(f) V.look(f) end
  function M.do_.longhunt_knock(f) C.pack.part 'great'.knock(f) end
  local talk=M.do_.talk
  function M.do_.talk(f,...)
    local m,h=f.mob,G.hero
    if m and m.npc and m.npc.role=='crier' and not m.pet and not h.shade then
      local letter for _,q in ipairs(h.quests) do if q.to==m.npc.name and G.count('letter')>0 then letter=true end end
      m.cries=(m.cries or 0)+1
      if not letter and m.cries%2==1 then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if V.cry(m) then return end end
    end
    return talk(f,...)
  end
end

-- Journal and map -------------------------------------------------------------------------------------------------------------
-- The creatures that the hero heard of or defeated: a list of {id,name,region,story,won,wait}.
function V.known()
  local s,l=C.state(),{}
  for _,q in ipairs(C.pack.part 'rares'.list) do
    local won,heard=C.won(q.id),s.heard[q.id] or 0
    if won>0 or heard>0 then l[#l+1]={id=q.id,name=X.creatures[q.id].name,region=q.region,story=V.rares[q.id].story,heard=won>0 and #V.rares[q.id].story or heard,won=won,wait=C.back(q.id)} end
  end
  for _,q in ipairs(C.pack.part 'great'.list) do if C.flag('told_'..q.id) or C.won(q.id)>0 then
    l[#l+1]={id=q.id,name=X.creatures[q.id].name,region=q.region,story={V.great[q.id]},heard=1,won=C.won(q.id),wait=C.back(q.id),great=true}
  end end
  return l
end
-- The short form for the journal. The window lh_hunt has the rest.
function V.page()
  local s=C.state()
  local l,n,back={{'The long hunt',C.GOLD}},0,0
  local known=V.known()
  for _,q in ipairs(known) do if q.won>0 then if not q.great then n=n+1 end if q.wait<=0 then back=back+1 end end end
  l[2]={'Rare creatures defeated: '..n..' of 13',n==13 and C.GOOD or 'a89cc0'}
  if #known>0 then l[#l+1]={'You know of '..#known..(#known==1 and ' creature.' or ' creatures.')} end
  if back>0 then l[#l+1]={back==1 and 'One of them is back.' or back..' of them are back.',C.GOOD} end
  local d=s.dragon
  if d and d.stage==0 then local left=d.open-G.clock l[#l+1]={left>0 and 'The egg opens in about '..C.pack.part 'dragon'.hours(left)..'.' or 'The egg wants to open. Put it down on firm ground.',C.GOLD}
  elseif not d and G.count('dragon_egg')>0 then l[#l+1]={'The egg of Eldorm is cold. Warm it beside lava, at a fire in the snow, at a hearth, or in the sun on a ship.',C.GOLD} end
  return l
end
function V.ui(U,kit,P)
  local menu,goals=U.make.menu,U.goals
  local function open() local s=G.hero.longhunt if type(s)~='table' then return G.count('dragon_egg')>0 end return s.dragon or s.heard and next(s.heard) or s.won and next(s.won) or C.flag 'told_old_scree' or C.flag 'told_hrym' or C.flag 'told_drowned_queen' or G.count('dragon_egg')>0 end
  U.make.menu=function(tab,...)
    local w=menu(tab,...)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t,...)
      local l=rows(a,t,...)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The long hunt',huntpage=V.page,c=C.HUNT})
      end
      return l
    end
    w.detail=function(r,...) if r.huntpage then return r.huntpage() end return detail(r,...) end
    local hints,act=w.hints,w.act
    w.hints=function(r,...) if r and r.huntpage then return {{'a','Open'},{'b','Close'}} end return hints(r,...) end
    w.act=function(r,b,...) if r.huntpage then if b=='a' then U.open('lh_hunt') end return end return act(r,b,...) end
    return w
  end
  U.make.lh_hunt=function()
    local w={title='The long hunt',width=338,height=226,split=.62,empty='Nobody told you of a rare creature yet. Listen to the people in the towns.'}
    w.status=function() local n=0 for _,q in ipairs(C.pack.part 'rares'.list) do if C.won(q.id)>0 then n=n+1 end end return n..' of 13 defeated' end
    w.rows=function()
      local l={}
      for i,q in ipairs(V.known()) do l[i]={text=q.name,hunt=q,c=q.won<1 and 'f0e8f8' or q.wait<=0 and C.GOOD or 'a89cc0',right=q.won>0 and (q.wait<=0 and 'Back' or math.ceil(q.wait/60)..' min') or nil,rc=q.wait<=0 and C.GOOD or 'a89cc0'} end
      return l
    end
    w.detail=function(r)
      local q=r.hunt
      local l={{q.name,C.GOLD},{q.region..(q.won>0 and (q.won==1 and '. 1 victory.' or '. '..q.won..' victories.') or ''),'a89cc0'}}
      if q.won>0 then l[3]={q.wait>0 and 'It comes back in '..math.ceil(q.wait/60)..(q.wait<=60 and ' minute.' or ' minutes.') or 'It is back.',q.wait>0 and 'a89cc0' or C.GOOD} end
      for i=1,q.heard do l[#l+1]={q.story[i]} end
      if q.heard<#q.story then l[#l+1]={'The people know more of it.','a89cc0'} end
      return l
    end
    w.lively=1/20
    w.paint=function(r,x,y,wide) return require 'book'.picture('longhunt',G.look(X.creatures[r.hunt.id].look or r.hunt.id),x,y,wide,64,{dark=r.hunt.won<1,still=r.hunt.won<1}) end
    w.hints={{'b','Back'}}
    return w
  end
  function U.goals(...)
    local l,h=goals(...),G.hero
    for _,q in ipairs(C.pack.part 'great'.list) do
      local a=C.places.arenas[q.arena]
      if a and C.flag('told_'..q.id) and G.bossReady(q.id) and World.together(a.x,a.y,h.x,h.y) then l[#l+1]={x=a.x,y=a.y,name=X.creatures[q.id].name,c=C.HUNT} end
    end
    return l
  end
end
return V
