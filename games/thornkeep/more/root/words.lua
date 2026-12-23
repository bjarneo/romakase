-- What people say about the three great ones of this pack, the finds with an action, the journal, the map and the window that names the sword.
local V={}
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
local rnd=math.random
local C=require 'more.root.core'
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
local rumours={
  'A pedlar saw a great old tree that drops its leaves in spring. Leaves should not fall in spring.',
  'Somewhere below an old tree lies a round door. Knock on it, and it knocks back.',
  'A hunter came back from the Lantern Mire. He said that he cut off nine heads, and that he counted eleven.',
  'Old rocks hang on ropes in the Lantern Mire, south of the Drum Isle. Nobody remembers what they are for. They hang well.',
  'On Redgate Isle there is a hill that nobody climbs. It snores.',
  'Strong wine and giants do not mix. That is why some people mix them.'}
local after={
  elf={'The linden blooms. I had forgotten that it could.','You smell of old wood and smoke. It suits you, kin.','I put my hand on the bark this morning. It was warm.','The bees came back before the birds did.'},
  wood={'The west wood gets green from below. Go and look at it.','No beetle for a whole day. I counted twice.','We plant nothing there. It comes back without us.'}}
function V.lines(X,speak,P)
  local T=X.talk or {}
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  speak(T.reed_folk,'The frogs south of the Drum Isle are quiet. Frogs are never quiet.','Wick Fenn sits at his fire and waits for a fool with a sword.')
  speak(T.elf_guard,'A slow sound comes out of the ground at night. Like teeth.')
  speak(T.elf_gardener,'I water the great linden, and still its leaves are dry. Something drinks before it does.')
  speak(T.hoard_nets,'A jar of wine for the valley? I sell it. I do not carry it.')
  speak(T.hoard_child,'The hill has pines on its back. A hill has no back. I told them.')
  if X.shops and X.shops.hoard_nets then local l=X.shops.hoard_nets.sell l[#l+1]='strong_wine' end
  -- The Book of Deeds.
  X.book=X.book or {}
  local function has(k) return function() return C.flag and C.flag(k) and true or false end end
  X.book[#X.book+1]={id='root',name='The Root and the Many Heads',rows={
    {id='root_door',name='The last verse',icon='i_linden_seed',text='The door below the great linden opened for you.',have=has 'door'},
    {id='root_nid',name='The Hunger at the Root',look='nidhogg',text='Nidhogg eats no more. The great linden blooms.',have=has 'nid'},
    {id='root_garden',name='A tree of your own',icon='i_linden_seed',text='You planted the seed of the great linden.',have=has 'seed'},
    {id='root_hydra',name='Nine ways to bite',look='hydra',text='The gold head lies below a rock in the Lantern Mire.',have=has 'hydra'},
    {id='root_eight',name='The hill that drinks',look='eight_heads',text='The serpent with eight heads drank too much.',have=has 'eight'},
    {id='root_named',name='A name for a blade',icon='i_nameless_sword',text='You gave a name to a sword that never had one.',have=has 'named'},
    {id='root_s1',name='The last verse of the song',icon='i_map',text='A secret of the Hollow Root.',have=has 'song'},{id='root_s2',name='The nest of the listener',icon='i_map',text='A secret of the Hollow Root.',have=has 'nest'},
    {id='root_s3',name='A boat that knows the way',icon='i_map',text='A secret of the Hollow Root.',have=has 'sails'},{id='root_s4',name='Nothing woke',icon='i_map',text='A secret of the Hollow Root.',have=has 'silent'}}}
  -- The Book of Names in the library of Lindenhall.
  X.names=X.names or {}
  X.names[#X.names+1]={id='root',name='Tales of the Great Ones',rows={
    {id='nidhogg',name='Nidhogg',look='nidhogg',price=4,text='It eats, and it is never full. It does not hate the tree. That makes it worse.',sign='Leaves that fall in spring',against='A wall of roots between you and his head. When he eats, the end of his tail, or burning sap.'},
    {id='hydra',name='The Hydra',look='hydra',price=3,text='Cut one, and count again.',sign='Frogs that are quiet',against='Fire on each stump. A rock for the gold head.'},
    {id='eight_serpent',name='The Serpent with Eight Heads',look='eight_heads',price=4,text='It lies so long in one place that pines grow on it.',sign='A hill that snores',against='Eight barrels of strong wine. Strike the heads that sleep.'},
    {id='root_grub',name='Wood Grub',look='root_grub',text='It eats what the great one leaves.',sign='A field of holes and no sound',against='Quiet feet.'}}}
end

-- The talk ----------------------------------------------------------------------------------------
function V.deeds(M,kit,P)
  local World,G,X,D=require 'world',require 'game',require 'data',require 'defs'
  local R,do_,labels=P.rules,M.do_,kit.labels
  C.M=M
  local cave=World.places.dungeons[C.places.cave or 0]
  labels.root_cap,labels.root_find,labels.rope_post,labels.garden_linden='Touch','Read','Cut the rope','Rest below it'
  function do_.root_cap(f) R.cellar.wake(f.tx,f.ty) end
  function do_.root_find(f) R.cellar.find(f.thing.name) end
  function do_.root_spring() R.cellar.spring() end
  function do_.garden_linden() R.after.rest() end
  function do_.root_wick() R.hydra.talk() end
  function do_.root_fill(f) R.serpent.pour(f.tub) end
  function do_.rope_post(f)
    for _,r in ipairs(R.hydra.rocks or {}) do if r.tx==f.tx and r.ty==f.ty then G.act(G.hero,'chop',.4) R.hydra.drop(r) return end end
  end
  -- The door below the linden.
  local knock=do_.hollowdoor
  function do_.hollowdoor(f)
    if C.flag 'door' and cave then G.sound('root_door') return G.enter(cave.ex,cave.ey) end
    return knock(f)
  end
  local function say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
  V.say=say
  local Isle=require 'more.alvey'
  if Isle.trust then
    local trust=Isle.trust
    function Isle.trust(m)
      local h=G.hero
      if h.flags.elves_door and not C.flag 'door' then
        return say(m,{'You are here. Good. Last night I woke up, and the last verse was in my mouth like a seed.','The door has no lock. It has a song. My mother sang it, and I forgot the end for a hundred years.','Below it are the cellar, where we kept bread, and the well, where the sap comes up. And below the well, something eats.','Its name is Nidhogg. It is older than the tree. Take a light with you, because the roots down there do not like light.','I open the door now. I do not shut it again before you are back.'},{done=function()
          if C.flag 'door' then return end
          C.set('door',true)
          G.sound('root_door') G.say('The door below the great linden is open.',GOLD) G.sound('rank') h.fame=h.fame+10
          V.shown()
        end})
      end
      if C.flag 'nid' and not C.flag 'thanks' then
        return say(m,{'I heard it end. I sat below the tree, and the bark became warm under my hand.','A hundred years I told the children that leaves fall in spring because the tree is sad. Now I have to think of a new story. I am glad about it.',C.flag 'seed' and 'You planted its seed. Then it has a sister now.' or 'The tree gave you a seed. Plant it beside a house of yours. In three days it is taller than you.','Walk through the west wood tomorrow, and on the day after. You did that.'},{done=function() C.set('thanks',true) h.fame=h.fame+20 C.hand(G.item('leaf',12)) end})
      end
      return trust(m)
    end
  end
  -- People of the mire and of the isle.
  local folk={}
  V.folk=folk
  folk['Old Nessa Fenn']=function(m,h)
    -- Her bell comes first.
    local bell=h.flags.southland_knell
    if not bell or bell==0 or bell==2 or C.flag 'told_hydra' or C.flag 'hydra' then return end
    return say(m,{'South of the Drum Isle lies a bed of reeds that breathes. My sons went there with swords. One came back, and he is not my clever one.','She has many heads, and two grow for each that falls. Only fire keeps a neck closed. And one head is gold, and no blade bites it.','Wick, my grandson, sits at the first tussock with a torch. He helps who asks. Bring him home, and yourself too.'},{done=function() C.set('told_hydra',true) G.say('The isle of the hydra is on your map now.',GOLD) end})
  end
  -- The wine of Tidewick. Each of them needs something first.
  local function wine(m,k,id,n,ask,thanks,jars)
    if not C.flag 'valley' or C.flag 'eight' or C.flag('wine_'..k) then return end
    if G.count(id)>=n then
      return say(m,thanks,{done=function() if C.flag('wine_'..k) or G.count(id)<n then return end G.take(id,n) C.set('wine_'..k,true) C.hand(G.item('strong_wine',jars)) G.hero.honour=G.hero.honour+4 end})
    end
    if C.flag('ask_'..k) and rnd()<.5 then return end
    return say(m,ask,{done=function() C.set('ask_'..k,true) end})
  end
  folk['Mother Osa']=function(m,h)
    local n=h.flags.hoard_lamps or 0
    if n<3 or C.flag 'eight' then return end
    if not C.flag 'valley' then
      return say(m,{'You put out the lights of the mountain. So I tell you about the other thing. Behind the gate with eight knots lies a hill.','It is not a hill. It has eight heads, and it sleeps since the time of the grandmother of my grandmother. When it wakes, it eats an island.','She did not fight it. She set eight barrels around it and filled them with strong wine. It drank and slept. Only she had no sword that was good enough for the rest.','A head that sleeps is soft. A head that is awake is a wall. Fill the barrels, one jar for each. You can fill them again while it fights.','I untie the knots. Here are two jars. Renn, Tamsa and Dorn have more, if you are kind to them. The inns sell it too.'},{yes='I go',ask=function()
        if C.flag 'valley' then return end
        C.set('valley',true) R.serpent.settle()
        C.hand(G.item('strong_wine',2))
        G.say('The gate of the closed valley is open. Fill the eight barrels with strong wine.',GOLD) G.sound('rank')
      end})
    end
  end
  folk['Renn Gull']=function(m) return wine(m,'renn','log',6,{'You want my wine? I want a warm stove. Bring me 6 logs, and I look below my bed.'},{'Good dry logs. My bed was too high anyway. Take the jars that stood below it.'},2) end
  folk['Tamsa Weir']=function(m) return wine(m,'tamsa','fabric',3,{'I keep a jar for weddings. Nobody here marries. Bring me 3 pieces of fabric for my nets, and it is yours.'},{'That is good cloth. Here, for a wedding with a hill.'},1) end
  folk['Dorn Halyard']=function(m) return wine(m,'dorn','board',5,{'Wine? In my boats? Yes, one jar, below the third plank. Bring 5 boards, and I open the hull for you.'},{'Five straight boards. Now I need the third plank no more. Drink it with care. Better, do not drink it.'},1) end
  local keeps={elf_smith=1,elf_bowyer=1,elf_weaver=1,elf_herbalist=1,elf_innkeeper=1,elf_stable=1,elf_scholar=1}
  local talk=do_.talk
  do_.talk=function(f)
    local m,h=f.mob,G.hero
    if m.npc and not m.pet and not h.shade then
      -- A letter and the task of another person come first.
      local letter
      for _,q in ipairs(h.quests) do if q.to==m.npc.name and G.count('letter')>0 then letter=true end end
      local fn=not letter and folk[m.npc.name]
      if fn then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
      local s=R.after.stage and R.after.stage() or 0
      local role=m.npc.role or ''
      -- A keeper says a line, and then the window of the shop opens. The others only say the line.
      if s>0 and role:sub(1,4)=='elf_' and role~='elf_elder' and not letter and rnd()<.35 then
        local l=s>1 and rnd()<.5 and after.wood or after.elf
        G.face(m,h.x,h.y) G.speak(m,l[rnd(#l)])
        if not keeps[role] then return end
      end
    end
    return talk(f)
  end
end

-- The journal, the map and the window for the name ------------------------------------------------------
local wants={{'renn','Renn Gull needs 6 logs for his wine.'},{'tamsa','Tamsa Weir needs 3 pieces of fabric for her wine.'},{'dorn','Dorn Halyard needs 5 boards for his wine.'}}
-- The tasks of this pack: done, text, x, y and name.
function V.tasks()
  local G,q,l=C.G,C.places,{}
  local h=G.hero
  local f=h.flags or {}
  local P=C.World.places
  local function add(done,text,x,y,name) l[#l+1]={done=done,text=text,x=x,y=y,name=name} end
  local door=P.alvey and P.alvey.root
  if door and f.elves_door and not C.flag 'door' then add(true,'The elder of Lindenhall remembers the last verse. Speak with her.',nil,nil,'Ithrene') end
  if door and C.flag 'door' and not C.flag 'nid' then add(false,'Something eats the root of the great linden. The door below the tree is open.',door.x+.5,door.y+.5,'The Hollow Root') end
  if C.flag 'nid' and not C.flag 'thanks' then add(true,'Tell the elder of Lindenhall that the root is safe.',nil,nil,'Ithrene') end
  if G.count('linden_seed')>0 then add(false,'Plant the linden seed beside a house of yours.') end
  if q.hydra and (C.flag 'told_hydra' or C.flag 'wick') and not C.flag 'hydra' then add(false,'The hydra sleeps south of the Drum Isle. Wick Fenn waits there with a torch.',q.hydra.wait[1],q.hydra.wait[2],'Wick Fenn') end
  local v=P.eight_valley
  if v and (f.hoard_lamps or 0)>=3 and not C.flag 'valley' and not C.flag 'eight' then add(true,'Mother Osa knows what lies behind the gate with eight knots.',42.5,392.5,'Mother Osa') end
  if v and C.flag 'valley' and not C.flag 'eight' then
    local n=C.pack.rules.serpent.count()
    add(false,'Fill the eight barrels in the closed valley with strong wine. '..n..' of 8 are full.',v.cx,v.cy,'The closed valley')
    for _,k in ipairs(wants) do if C.flag('ask_'..k[1]) and not C.flag('wine_'..k[1]) then add(false,k[2]) end end
  end
  return l
end
-- The place in the book changes when the door is open.
function V.shown()
  local X=C.X
  for _,p in ipairs(X.book or {}) do if p.id=='alvey' then for _,r in ipairs(p.rows) do if r.id=='root' then
    r.old=r.old or r.text
    r.text=C.flag 'nid' and 'A round door of stone lies below the great linden. It is open, and the air in it is fresh.' or C.flag 'door' and 'A round door of stone lies below the great linden. It is open.' or r.old
  end end end end
end
function V.ui(U,kit,P)
  local World,G,X=require 'world',require 'game',require 'data'
  local white,dim='f0e8f8','a89cc0'
  local menu,goals=U.make.menu,U.goals
  G.on('load',V.shown) G.on('new',V.shown)
  local function open() if #V.tasks()>0 then return true end for _,k in ipairs{'nid','hydra','eight','wick'} do if C.flag(k) then return true end end end
  function V.page()
    local l={{'The root and the many heads',GOLD}}
    for _,t in ipairs(V.tasks()) do l[#l+1]={t.text,t.done and GOOD or white} end
    if C.flag 't_stuck' or C.flag 'nest' then l[#l+1]={'Nidhogg: he breaks a wall of roots with his head, and then he stands still. When he eats, strike the last link of his tail or burn the sap.','c8a0ff'} end
    if C.flag 't_neck' or C.flag 'told_hydra' then l[#l+1]={'The hydra: close each stump with fire within 5 seconds. A rock is for the gold head.','c8a0ff'} end
    if C.flag 'valley' then l[#l+1]={'The serpent: a head that drinks falls asleep, and only a head that sleeps is soft.','c8a0ff'} end
    local s=P.rules.after.stage()
    if s>0 then l[#l+1]={s>=4 and 'The west wood of Alvey is green again.' or 'The west wood of Alvey gets green, day by day.',GOOD} end
    local n=0 for _,k in ipairs(C.secrets) do if C.flag(k) then n=n+1 end end
    if C.flag 'door' then l[#l+1]={'Secrets of the Hollow Root: '..n..' of '..#C.secrets,n==#C.secrets and GOOD or dim} end
    return l
  end
  if menu then U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The root and the many heads',rootpage=V.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.rootpage then return r.rootpage() end return detail(r) end
    return w
  end end
  if goals then function U.goals(...)
    local l,h=goals(...),G.hero
    for _,t in ipairs(V.tasks()) do if t.x and World.together(t.x,t.y,h.x,h.y) then l[#l+1]={x=t.x,y=t.y,name=t.name,c=t.done and GOOD or 'ffc24e'} end end
    return l
  end end
  -- The names for the sword.
  U.make.root_name=function(it)
    local w={title='A sword without a name',width=300,height=196,split=.44}
    w.rows=function() local l={} for i,n in ipairs(P.names) do l[i]={text=n,name=n,icon='i_nameless_sword'} end return l end
    local why={'It fell where pines stood.','It came out of a feast with eight guests.','Seven mornings had other names.','The sky became dark when the hill stood up.','Someone has to leave last.','A hill can sing. You heard it.','It makes a low sound when it moves.','The last thing that eight heads heard.'}
    w.detail=function(r) local text for i,n in ipairs(P.names) do if n==r.name then text=why[i] end end return {{r.name,GOLD},{text or ''},{'The name stays for ever. You find it on the blade.',dim}} end
    w.hints={{'a','Give this name'},{'b','Later'}}
    w.act=function(r,b) if b=='a' then P.rules.serpent.name(it,r.name) return 'close' end end
    return w
  end
end
return V
