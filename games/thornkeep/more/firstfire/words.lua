-- The texts of the pack: the talks of the Warden, the rumours, the pages of the book, the signs on the map and the last text.
local V={}
local floor,min,max=math.floor,math.min,math.max
local GOLD,GOOD='ffda48','9ae05a'
function V.data(X,kit,P)
  for _,s in ipairs{'Below The Ember Stair stands a ring of cold iron with three sockets. No key fits.','The miners say that a chain moves below The Ember Stair. Nobody pulls at it, and nobody stops it.',
    'Three embers left the first fire. Spiders, queens and a wyrm took one each.','A guard with a shield like a door is still a guard with a back.'} do X.rumours[#X.rumours+1]=s end
  if not X.book then return end
  local function flag(k) return function(h) return h.flags and h.flags['firstfire_'..k] and true or false end end
  local function killed(id) return flag('kill_'..id) end
  X.book[#X.book+1]={id='firstfire',name='The First Fire',rows={
    {id='ff_open',name='The stair of the embers',icon='i_ember_1',text='Three embers open the ring of iron below The Ember Stair.',have=flag 'open'},
    {id='ff_guard',name='Bale Guard',look='bale_guard',text='His shield stops each blow from the front. After his own blow it is down for a moment.',have=killed 'bale_guard'},
    {id='ff_nine',name='Nine without a chain',look='captive_woman',text='You broke the chains of all nine captives of The Chain Works.',have=function(h) local n=0 for i=1,9 do if h.flags and h.flags['firstfire_free'..i] then n=n+1 end end return n==9 end},
    {id='ff_lord',name='Gloam Lord',look='gloam_lord',text='The dark takes the blow for him. Fight him beside a burning bowl.',have=killed 'gloam_lord'},
    {id='ff_doors',name='Three doors',icon='i_torch',text='The doors of The Dark Gallery lead to the caves of the embers, and back.',have=function(h) local f=h.flags return f and f.firstfire_door1 and f.firstfire_door2 and f.firstfire_door3 and true or false end},
    {id='ff_priest',name='Ash Priest',look='ash_priest',text='He calls each dead daemon back one time. A hard hit ends his prayer.',have=killed 'ash_priest'},
    {id='ff_wing',name='Old Wing',look='balewing',text='The first of the balewings of the hall. Its pillars are its trees.',have=killed 'balewing_old'},
    {id='ff_steed',name='Ash Gryphon',look='gryphon_ash',text='It flies below the roof of The Hall of Wings, and nowhere else.',have=flag 'steed'},
    {id='ff_won',name='Surtar, the First Fire',look='surtar',text='Bind both arms at the winches, and push him back to the hearth.',have=flag 'won'}}}
end

-- The Warden ----------------------------------------------------------------------------------------------------
-- hero.flags.firstfire_told1 to 3 are the talks about each ember, told0 is the talk after the Hollow King, told4 the one about all embers and
-- told5 the one after the fall of Surtar. Isolde gives one talk at a time, and her older duties come first.
local told={
  [0]={'You ended a king. I hoped that this is the end of it.','It is not. Below The Ember Stair stands a ring of cold iron with three sockets. My mother knew a name for what lies there. She did not say it at night.',
    'Three embers open the ring. Old Spindle keeps one in The Silk Deeps. A queen of The Winterway keeps one. Orm lies on the last one, below The Wyrm Stair.',
    'I do not order you. The seals were my duty, and you did it for me. This one belongs to all of us.'},
  {'Hold it closer to the lamp. Look, the lamp bends to it.','This is the ember of Old Spindle. She wrapped it in silk for a hundred years, because it whispers.','Do not answer it.'},
  {'So a queen let it go. Then the war below the mountains has a new page.','It is warm, and there is snow on your coat, and the snow does not melt. This fire chooses what it burns.','Keep it away from the thatch.'},
  {'Orm the Elder is dead, or he sleeps so deep that it is the same.','He did not guard this ember. He lay on it, so that it did not call. Now it calls.','I hear it in the hall at night. It says one word again and again, and the word is a name.'},
  {'Three embers on my table. I put a bowl of water beside them, and the water was gone.','The name is Surtar. He was here before the first hearth, and each fire is a small piece of him.','Go down The Ember Stair to its last level. The ring opens for you now.',
    'He has a sword and a chain, and he has wings. People built that hall to hold him, so look at what they left there. The winches bind his arms. The ballistas were made for the wings.','Come back. That one is an order.'}}
local after={'I saw the smoke stop. I stood at the window, and I did not breathe until the sun was up.','You went to the end of the last stair, and you came home over the hills with ash in your hair.',
  'I had a speech. My mother wrote it, and her mother before her. It is for the day when nobody has to guard anything.','It is one line long. It says: thank you, and sit down, the food gets cold.',
  'A piece of your ember burns in my hall. It needs no wood. We keep it for each child who fears the dark.','I am the Warden of a town that needs none. I think that I learn to bake.'}
function V.talk(C)
  local h=C.G.hero
  if not h.won then return end
  if C.flag 'won' then if not C.flag 'told5' then return after,'told5' end return end
  if not C.flag 'told0' then return told[0],'told0' end
  for i=1,3 do if C.has(i) and not C.flag('told'..i) then return told[i],'told'..i end end
  if C.count()==3 and not C.flag 'told4' then return told[4],'told4' end
end
function V.deeds(M,kit,P)
  local C=P.rules.core
  local G=C.G
  P.rules.works.deeds(M,kit)
  local story=M.roles.warden
  M.roles.warden=function(m)
    local h=G.hero
    -- Seals, treasures and gifts of the old story come first.
    if #M.owed()>0 or #M.gifts()>0 or h.story~=4 then if story then return story(m) end return G.open('story',m) end
    local lost=false
    for i=1,3 do if not C.has(i) and C.earned(i) and not C.flag 'open' then lost=true end end
    if lost then
      return G.open('say',{who=m.name,text={'You lost an ember. It came to my door in the night and burned a line into the wood.','Take it, and sew your pocket.'},done=function() C.restore() G.say('The Warden gives you the lost ember.',GOLD) G.sound('rank') end})
    end
    local text,key=V.talk(C)
    if text then
      return G.open('say',{who=m.name,text=text,done=function()
        C.set(key,true)
        if key=='told0' then G.say('Your map shows the ways to the three embers.',GOLD)
        elseif key=='told4' then h.fame=h.fame+100 G.give('heal_potion',5) G.say('The Warden gives you 5 red potions for the last stair.',GOLD) G.sound('rank')
        elseif key=='told5' then h.gold=h.gold+5000 G.say('The town gives you 5000 gold and a place at each table.',GOLD) G.sound('triumph') end
      end})
    end
    if C.flag 'won' then return G.speak(m,({'Sit. The fire keeps itself.','I burned the first bread. The second one is better.','The hall is warm, and I still count the guards at night.'})[math.random(3)]) end
    if C.flag 'open' then return G.speak(m,'The ring is open. Take potions, a torch and somebody whom you trust.') end
    if C.flag 'told0' then
      local l={}
      for i,e in ipairs(C.embers) do if not C.has(i) then l[#l+1]=e.at end end
      if #l>0 then return G.open('say',{who=m.name,text={'You have '..C.count()..' of the three embers.',unpack(l)}}) end
      return G.speak(m,'The ring below The Ember Stair waits for the three embers.')
    end
    if story then return story(m) end
    G.open('story',m)
  end
  M.roles.ff_guest=function(m)
    m.def.talked=true m.hold=nil
    G.act(m,'cheer',1.4) G.speak(m,m.npc.line or 'To the hero!')
    local f=G.hero
    if not C.flag 'hint_fed' then C.set('hint_fed',true) f.fed=max(f.fed or 0,30) G.say('You sit down and eat. It is the best meal of the realm.',GOOD) end
  end
end

-- The pages and the signs ---------------------------------------------------------------------------------------------
function V.tasks(C)
  local l,q={},C.q
  local h=C.G.hero
  local function add(done,text,p,name) l[#l+1]={done=done,text=text,x=p and p.x+.5,y=p and p.y+.5,name=name} end
  if not h.won or not C.flag 'told0' and C.count()==0 and not C.flag 'open' then return l end
  if not C.flag 'open' then
    for i,e in ipairs(C.embers) do if not C.has(i) then add(false,(C.earned(i) and 'The Warden has the lost ember of ' or 'Find the ember of ')..e.cave..'.',V.doors(C)[i],e.cave) end end
    if C.count()==3 then add(true,'Open the ring below The Ember Stair.',q.gate,'The First Fire') end
  elseif not C.flag 'won' then
    local at=C.level
    if at==1 and not C.flag 'port' then add(false,'The port of The Ash Gate is shut. Its wheel stands behind the wall, and the west has a way around.',q.portWheel,'The wheel') end
    if at==2 then
      local n=C.P.rules.works.freed()
      if not C.flag 'wheel1' and not C.flag 'wheel2' then add(false,'Turn a wheel, so that a platform carries you over the gorge.',q.wheels[1],'A wheel') end
      add(n==9,'Free the captives: '..n..' of 9.')
    end
    if at==5 and not C.flag 'steed' then
      if C.flag 'wheel3' then add(false,'The platform beside the entry goes to the ledge in the middle of the hall.',q.perch,'The perch')
      else add(false,'Something moves on the ledge in the middle of the hall. The wheel of its platform stands on the ledge in the north.',q.wheels[3],'The wheel') end
    end
    add(false,'End Surtar, the First Fire.',q.hearth,'The Hearth')
    if not at then l[#l].x,l[#l].y=q.gate.x+.5,q.gate.y+.5 end
  elseif not C.flag 'ended' then add(true,'Walk up to the light.',{x=q.top[1],y=q.top[2]},'The way up')
  elseif not C.flag 'told5' then add(true,'Speak with Isolde Thorne at the feast in Rowanmere.',{x=264,y=265},'The feast') end
  return l
end
local doors
function V.doors(C)
  if doors then return doors end
  doors={}
  for i,e in ipairs(C.embers) do for _,d in ipairs(C.World.places.dungeons) do if d.name==e.cave then doors[i]={x=d.ex or d.x,y=d.ey or d.y} end end end
  return doors
end
function V.ui(U,kit,P)
  local C=P.rules.core
  local G=C.G
  local menu,goals=U.make.menu,U.goals
  function V.page()
    local l={{'The First Fire',GOLD}}
    for _,t in ipairs(V.tasks(C)) do l[#l+1]={t.text,t.done and GOOD or 'f0e8f8'} end
    if C.flag 'open' and not C.flag 'won' then for _,s in ipairs{'The winches of The Hearth bind his arms. The ballistas bring him down.','The pillars show where the floor stays cold.'} do l[#l+1]={s,'c8a0ff'} end end
    if C.flag 'won' then l[#l+1]={'Surtar fell. A piece of his fire burns in the hall of Rowanmere.',GOOD} end
    return l
  end
  if menu then U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and G.hero.won and #V.page()>1 then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The First Fire',firstfire=V.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.firstfire then return r.firstfire() end return detail(r) end
    return w
  end end
  local function door(x,y,h)
    if h.y>=require('defs').LAND then return end
    if C.World.door then return C.World.door(x,y) end
    local d=C.World.level(x,y)
    if d then return d.ex,d.ey end
  end
  if goals then function U.goals(...)
    local l,h=goals(...),G.hero
    for _,t in ipairs(V.tasks(C)) do
      local x,y=t.x,t.y
      if x and not C.World.together(x,y,h.x,h.y) then x,y=door(x,y,h) end
      if x then l[#l+1]={x=x,y=y,name=t.name,c=t.done and GOOD or 'ffb060'} end
    end
    return l
  end end
  -- The last text. The first page is the story, and the second one names who helped.
  U.make.ff_ending=function()
    local t,page,out=0,1,false
    local names=P.rules.dawn.names()
    local g=love and love.graphics
    local lines={'The first fire has no lord. It is only a fire now.','You come out of the hill at the first light, and the grass is wet.','Below you, smoke stands over Rowanmere. It is the smoke of ovens.','Somebody on the wall sees you, and somebody else runs to the bell.'}
    local M=require 'deeds'
    return {lively=0,press=function(b)
        if (b=='a' or b=='b') and t>1.2 then if page==1 then page,t=2,0 else U.close() M.save() G.say('Tables stand on the square of Rowanmere. Isolde Thorne waits there.',GOLD) end end
        return true
      end,update=function(dt) t=t+dt end,draw=function()
        -- The dark of the cave gives way to a morning sky.
        local n=10
        for i=0,n-1 do
          local k=i/(n-1)
          g.setColor(.1+.5*k,.07+.24*k,.16+.1*k,.93) g.rectangle('fill',0,floor(U.h*i/n),U.w,math.ceil(U.h/n)+1)
        end
        local cx,cy=U.w/2,U.h/2
        if page==1 then
          g.push() g.scale(2) U.text('THE FIRST FIRE SLEEPS',cx/2,(cy-78)/2,GOLD,'c') g.pop()
          for i,s in ipairs(lines) do
            local a=min(1,max(0,t*1.4-i*.5+.4))
            if a>0 then for k,r in ipairs(U.wrap(s,min(U.w-24,330))) do U.text(r,cx,cy-46+(i-1)*24+(k-1)*11,i==1 and 'ffe6b0' or 'f6eef8','c') end end
          end
        else
          U.text('THESE NAMES STAND ON THE WALL OF THE HALL',cx,cy-92,GOLD,'c')
          U.text(G.hero.name..', '..G.title(),cx,cy-76,'ffe6b0','c')
          local two=#names>9
          for i,s in ipairs(names) do
            local col=two and (i-1)%2 or 0
            local row=two and floor((i-1)/2) or i-1
            U.text(s,two and cx+(col==0 and -76 or 76) or cx,cy-58+row*12,'f6eef8','c')
          end
          U.text('Without them, nobody comes back up.',cx,cy+66,'ffe6b0','c')
        end
        if t>1.2 then U.hint('a',page==1 and 'Next' or 'Go home',cx-24,U.h-20) end
      end}
  end
end
return V
