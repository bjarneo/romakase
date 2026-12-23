-- What the people, the stones and the books say about the old tales of the dry land.
-- Each creature has a rule. A player can see each rule in the creature, and a stone or a person near its home says it in words.
local N={}
local C=require 'more.greek.core'
local GOLD,GOOD,PALE=C.GOLD,C.GOOD,C.PALE
-- The stones with a text. The key is the field text of the find.
N.slabs={
  teeth={'Here he put the teeth of a great snake into the ground, as a farmer puts corn.','They came up in bronze, one beside the other, and nothing went through their line.','He threw one small stone. Each of them looked at his neighbour, and then they had no time for him.'},
  bull={'Below this court live the halls that have no end.','The one who lives there has a head too heavy for thoughts and horns too long for doors.','Go down with a thread, or do not go down.'},
  horns={'He lowers his horns. Dust falls. Then he runs, and he runs in a straight line.','He cannot stop before a pillar.','Somebody scratched below it: THREE BREATHS. HIT HIM FROM BEHIND.'},
  eye={'A shepherd lives here. He has one eye and forty sheep, and he counts them each day.','He threw his club at me. When he lifts a rock, his eye is wide open.','Without his eye he hears the grass. I took off my boots.','He drinks each jar that he finds. He opens the door for his ram, and he never looks below it.'},
  drum={'He lost his head, and he still dances.','One, two, three on the shield. On four he turns, and the grass falls.','Roll on four. After four, his shield is open.'}}
local talk={
  greek_reader={'The red paint is made from earth. The blue paint is made from money.','Every picture down there has a bull in it. In the early ones he jumps. In the late ones nobody jumps.','I read walls. Walls do not laugh at my hat.','Teeth in a row on the floor? Leave them. I mean it. Walk around.'},
  greek_spinner={'Red wool. Grey gets lost in the dark.','I held the thread for eleven people. Nine came back. Two let go of it.','He never comes into my candles. I think that he remembers light.','My knees do not like stairs, so I stay where the stairs are.'}}
local rumours={
  'Old teeth lie in rows below The Sunken Court. When you come close, they shake, and then they stand up.',
  'Men who grow from teeth have no brothers. Throw a stone between them and look what they do.',
  'A shepherd with one eye lives south of The Sunken Court, in the Amber Reach. He is kind to sheep.',
  'An old jar of strong wine is worth more than a sword when a giant lives next to you. Inns sell it.',
  'Something walks below The Sunken Court. An old woman at the last stair sells nothing and gives you a thread.',
  'The great ram of the shepherd is so large that a person can hang below its belly. Do not ask me how I know.',
  'On the Bonewind Steppe a man without a head beats time on his shield. He looks for somebody who can dance.',
  'The harpies left the old ruins. They have nests on a high rock now, right above the maze.'}
local town={
  goods={'Strong wine? Two jars left. The last man who bought one wanted it for a giant. He came back with a whole giant axe.'},
  adventurer={'I hit the shields for an hour. Then I fell over a stone, the stone rolled, and they hit each other. I tell people that it was a plan.','His steps come through the wall. When they stop, stop too.'},
  folk={'A shepherd in the south makes the best cheese of the realm. Nobody goes there to buy it.'}}

function N.data(X)
  local T=X.talk
  local function more(role,l) T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  for role,l in pairs(talk) do more(role,l) end
  for role,l in pairs(town) do if T[role] then more(role,l) end end
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  local function has(k,n) return function() return C.flag and ((C.flag(k) or 0)>=(n or 1)) end end
  -- The Book of Names. The job elves builds its window. Until then these rows are data, and the tests read them.
  X.names=X.names or {}
  X.names[#X.names+1]={id='greek',name='Old Tales of the Dry Land',rows={
    {id='sown_man',name='The Sown Men',look='sown_captain',mob={'sown_man','sown_captain'},have=has 'seen_sown',
      text='They grow from the teeth of a great snake, in bronze, 3 to 7 in a row. They know their shields, and they do not know each other.',
      sign='White teeth in a row shake in the ground.',against='A stone that falls between them. Each man thinks that his neighbour threw it.',source='An old Greek tale. The bag of teeth is ours.'},
    {id='cyclops',name='The Cyclops',look='cyclops',have=has 'seen_cyclops',
      text='A shepherd as high as a house. He has one eye, good cheese and no guests who stay.',
      sign='A rock as large as a door, and a very long bed.',against='Strong wine. A hit on the eye, when he lifts a rock or lowers his head. Then soft feet for 10 seconds.',source='An old Greek tale. His eye gets well here.'},
    {id='minotaur',name='The Minotaur',look='minotaur',have=has 'seen_bull',
      text='The head of a bull on the body of a man. He lives in halls that somebody built to forget him.',
      sign='Steps behind the wall. Dust that falls.',against='A pillar. His horns stick in it for 3 seconds. A thread leads you out.',source='An old Greek tale. The candles are ours.'},
    {id='headless_giant',name='The Headless Dancer',look='headless_giant',have=has 'seen_giant',
      text='His eyes are in his chest and his mouth is in his belly. He lost his head long ago, and he did not stop.',
      sign='Three beats on a shield.',against='Roll on the fourth beat. Then his shield is open.',source='An old Chinese tale. The dance is ours.'}}}
  -- The Book of Deeds.
  X.book=X.book or {}
  X.book[#X.book+1]={id='greek',name='Old Tales of the Dry Land',rows={
    {id='greek_stone',name='He threw it',icon='i_stone',text='You made the sown men fight each other.',have=has 'quarrels'},
    {id='greek_bag',name='A small farmer',icon='i_tooth_bag',text='You sowed teeth, and three men stood up.',have=has 'sowed'},
    {id='greek_eye',name='Soft feet',icon='i_strong_wine',text='You blinded a cyclops.',have=has 'blinded'},
    {id='greek_wine',name='A gift for the host',icon='i_strong_wine',text='A cyclops sleeps because of your wine.',have=has 'know_wine'},
    {id='greek_under',name='The last sheep',icon='i_ram_fleece',text='You left the cave below the great ram, and he counted you.',have=has 'under'},
    {id='greek_stuck',name='Three breaths',icon='i_bull_horn',text='His horns were in a pillar because of you.',have=has 'stuck'},
    {id='greek_bull',name='The end of the thread',icon='i_maze_axe',text='The Minotaur lies still, and you found the way out.',have=function() return C.flag and C.flag 'bull' and C.flag 'back' and true or false end},
    {id='greek_dance',name='Partner of the Fourth Beat',icon='i_headless_axe',text='You danced with a giant who has no head.',have=has 'danced'},
    {id='greek_nests',name='Three nests',icon='i_feather',text='You looked into each nest on the rock of the harpies.',have=function() return C.flag and C.flag 'nest1' and C.flag 'nest2' and C.flag 'nest3' and true or false end}}}
end

function N.game(G,kit)
  local X,P=C.X,C.P
  C.acts.slab={r=1.9,wide=.6,label='Read the stone',use=function(f)
    C.set('read_'..f.find.text,true)
    G.sound('book')
    G.open('say',{who='An old stone',text=N.slabs[f.find.text]})
  end}
  C.acts.stones={r=1.6,label='Take small stones',use=function()
    local n=G.count('stone')
    if n>=12 then G.say('You have enough stones.',PALE) G.sound('deny') return end
    G.give('stone',4) G.sound('mine') G.act(G.hero,'kneel',.5)
    -- The stones become the quick item, so a throw is one button.
    G.hero.quick='stone'
    G.say('You take 4 small stones. Button '..G.key('y')..' throws one.',PALE)
  end}
  -- The nests. The first look has a find, and the owners do not like it.
  local gifts={nest1=function() return G.item('gold',140) end,nest2=function() return G.prize(3,1) end,nest3=function() return G.relic 'harpy_comb' end}
  C.acts.nest={r=1.7,label='Look into the nest',able=function(h,q) return not C.flag(q.key) end,use=function(f)
    local k=f.find.key
    C.set(k,true)
    C.hand(gifts[k]())
    G.give('feather',4)
    local h=G.hero
    for i=1,2 do
      local x,y=G.place(f.find.x+(i==1 and -1.5 or 1.5),f.find.y+1.5)
      local m=G.spawn('harpy',x,y,{target=h,alert=20})
      m.lift=m.def.fly or 0
      G.voice(m,'call',1,true)
    end
    G.say('Two shadows fall on the nest. Its owners are home.',C.BAD)
  end}

  -- People -------------------------------------------------------------------------------
  C.folk['Old Adna']=function(m,h)
    local n=C.flag 'bull' or 0
    if not C.flag 'yarn' then
      return C.say(m,{'Stop. One more step and you do not know where you came from. It happens to everybody.','No map works in there. The halls look like each other, and he likes that.','Here is a ball of red thread. I hold this end. You carry the other one, and it lies behind you on the ground.','Listen for his steps. When he lowers his horns, stand before a pillar, and then do not stand there.','And if you are tired, come to my candles. He never comes into the light.'},
        {yes='Take it',ask=function() require('more.greek.minotaur').give() G.sound('equip') G.say('The red thread lies behind you now. It shows the way back, also tomorrow.',GOLD) end})
    elseif n>0 and not C.flag 'back' then
      return C.say(m,{'It is so quiet. You did it? And the thread is not even cut.','I sat here for thirty years. I think that I will learn to bake.','Keep the thread. And take this. I made it for number twelve.'},{done=function() C.set('back',true) h.honour=h.honour+20 h.fame=h.fame+30 C.hand(G.relic 'thread_ring') end})
    end
  end
  C.folk['Teo Marsh']=function(m,h)
    if C.flag 'teo' then return end
    return C.say(m,{'Look at this wall! A bull, a rope of red thread and a woman with candles. Three hundred years old!','And an old woman with candles went down there this spring. I do not like it when walls are right.','You go down? Then take stones. Small ones. The floor has rows of teeth, and I read what that means.','He throws one stone, it says here, and the men in bronze forget him.'},
      {done=function() C.set('teo',true) G.give('stone',4) G.say('You get 4 small stones.',GOLD) end})
  end
end

-- The journal ------------------------------------------------------------------------------
function N.tasks()
  local l,P={},C.P
  local function add(done,text,q,name) l[#l+1]={done=done,text=text,x=q and q[1],y=q and q[2],name=name} end
  if C.flag 'yarn' and not C.flag 'bull' then add(false,'A bull walks through the maze below The Sunken Court. He runs in a straight line, and pillars are hard.',P.maze.up,'The maze') end
  if C.flag 'bull' and not C.flag 'back' then add(true,'Follow the red thread back to Old Adna.',P.maze.up,'Old Adna') end
  if C.flag 'teo' and not C.flag 'quarrels' then add(false,'Rows of teeth lie below The Sunken Court. Take small stones with you.') end
  if (C.flag 'read_eye' or C.flag 'seen_cyclops') and not C.flag 'under' then add(false,'A shepherd with one eye lives south of The Sunken Court. His great ram is very large.',P.mouth,'The Shepherd\'s Hollow') end
  if P.ring and (C.flag 'read_drum' or C.flag 'seen_giant') and not C.flag 'danced' then add(false,'A giant without a head dances on the Bonewind Steppe. The fourth beat is the turn.',P.ring,'The Drum Ring') end
  return l
end
function N.ui(U)
  local white='f0e8f8'
  -- The page of the map stays empty in the maze. It shows the ball of thread and the length of the way back.
  local map=U.make.map
  if map then U.make.map=function(...)
    local w=map(...)
    local l=C.World.nomap(C.G.hero.x,C.G.hero.y) and require('more.greek.minotaur').thread()
    if l then
      local draw,line=w.draw,#l<2 and 'The thread begins here.' or 'The thread behind you is '..#l..' steps long.'
      w.draw=function(...) draw(...) U.kit.icon('greek_yarn',U.w/2,U.h/2-34,2.6) U.kit.text(line,U.w/2,U.h/2+10,'ff9a84','c') end
    end
    return w
  end end
  local menu,goals=U.make.menu,U.goals
  local rules={{'know_sown','Sown men: a stone between them, and they fight each other.'},{'know_eye','Cyclops: hit the eye, then walk softly.'},{'know_wine','Cyclops, ogre, ettin and troll: strong wine makes them sleep.'},{'know_bull','Minotaur: his horns stick in a pillar for 3 seconds.'},{'danced','Headless Dancer: roll on the fourth beat.'}}
  local function open()
    if #N.tasks()>0 then return true end
    for _,q in ipairs(rules) do if C.flag(q[1]) then return true end end
  end
  function N.page()
    local l={{'Old tales of the dry land',GOLD}}
    for _,t in ipairs(N.tasks()) do l[#l+1]={t.text,t.done and GOOD or white} end
    for _,q in ipairs(rules) do if C.flag(q[1]) then l[#l+1]={q[2],'c8a0ff'} end end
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
        table.insert(l,at,{text='Old tales of the dry land',greek=N.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.greek then return r.greek() end return detail(r) end
    return w
  end end
  -- The door on the land of the cave of a place. In a cave, only a goal of the same level shows, and none in the maze.
  if goals then function U.goals()
    local l,h=goals(),C.G.hero
    for _,t in ipairs(N.tasks()) do
      local x,y=t.x,t.y
      if x and y>=C.LAND and h.y>=C.LAND then if not C.World.together(x,y,h.x,h.y) or C.World.nomap(h.x,h.y) then x=nil end
      elseif x and y>=C.LAND then x,y=C.World.door(x,y)
      elseif x and h.y>=C.LAND then x=nil end
      if x then l[#l+1]={x=x,y=y,name=t.name,c=t.done and GOOD or 'ffb060'} end
    end
    return l
  end end
end
return N
