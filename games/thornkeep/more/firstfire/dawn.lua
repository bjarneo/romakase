-- What comes after the fall of Surtar: the quiet way up, the morning, the names of the helpers, the feast in Rowanmere, and the fire that stays.
local N={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
N.TITLE='Firebreaker'
N.square={262,262}         -- The market square of Rowanmere, with its fountain.
N.floor={262.5,256}        -- The middle of the dance floor, between the fountain and the hall.
N.most=16                  -- So many guests come to the feast at the same time.
N.fire={262,243}           -- The fire that never goes out, in the hall of the town.
N.tables={{255,262},{256,262},{257,262},{267,262},{268,262},{269,262},{262,267},{262,268},{262,269}}

function N.game(G,kit,P)
  local C,W=P.rules.core,P.rules.works
  local World,X,D,q=C.World,require 'data',require 'defs',C.q
  local flag,set=C.flag,C.set
  local people=World.places.people
  local function fell(id) local b=G.hero.bosses and G.hero.bosses[id] return b and (b.n or 0)>0 end
  local function did(k) local f=G.hero.flags return f and f[k] end
  -- Who helped, and whom the hero helped. Each row: the name, the figure, the test, the line at the feast and the words of the last text.
  -- woman gives the voice. A row with act is on the dance floor: act is the pose that stays, and at is the place from the middle of the floor.
  local freed=function(n) return function() return flag('free'..n) end end
  local function sailors() return did 'captain_won' or fell 'orla_marr' or fell 'bell_warden' end
  local function reeds() return did 'southland_knell'==3 or did 'southland_tolly'==3 or did 'southland_hunt'==2 end
  N.friends={
    {'Marit','weaver_woman',function() return did 'silk_weaver' end,'Nine days in silk, and now a feast. I wove the cloths of these tables.','Marit of the Weald',woman=true},
    {'Linnet Rill','elf_singer',function() return did 'alvey_charm' or did 'alvey_harp' or did 'alvey_ring' end,'I have a new song. It has your name in it, and I asked nobody.','Linnet Rill of the elves',woman=true,act='sing',at={1.6,-2.4}},
    {'Orri Lastlamp','stone_dwarf',function() return did 'hoard_friend' or did 'hoard_fafnir' end,'I put my ear on the ground. It is quiet, friend. It is quiet all the way down.','Orri Lastlamp of the Gold Road'},
    {'Pip Halyard','weaver',function() return did 'hoard_pip' or fell 'omukade' end,'I came with the boat! Is it true that he had wings?','Pip Halyard of Redgate Isle'},
    {'Tikri','silk_drone',function() local e=did 'winterway_end' return e=='silk' or e=='peace' end,'So much light, and nobody hides from it.','Tikri of the spider people'},
    {'Hessik','coil_seer',function() local e=did 'winterway_end' return e=='coil' or e=='peace' end,'Warm stones, warm food. We stay until the spring.','Hessik of the snake people'},
    {'Sigga Longspear','wyrm_hunter',function() return did 'wyrms_orm' or did 'wyrms_met' end,'He was larger than a wyrm, they say. I want to hear each step of it.','Sigga Longspear of the hunters',woman=true},
    {'Cass Merrow','sailor',sailors,'We saw the smoke stop from the sea. I turned the ship around for this.','Cass Merrow of the south coast'},
    {'Jinny','pirate_deckhand_2',sailors,'Come in! The floor is firm. I am not used to that.',woman=true,act='dance',at={-1.7,.9}},
    {'Keld','pirate_deckhand',sailors,'I danced on three ships, and two of them sank.',act='dance',at={.3,2}},
    {'Junia Osier','reed_woman_3',reeds,'At home we dance until the drum sleeps. This drum does not sleep.','Junia Osier of Reedholm',woman=true,act='dance1',at={1.9,.4}},
    {'Nesta','ashkai_singer',reeds,'Four beats for the reeds, and four for you.',woman=true,act='drum',at={-1,-2.4}}}
  -- The captives of The Chain Works in the order of works.lua.
  for i,line in ipairs{'No chain. I looked at my hands all morning.','They kept a plate for me for two years. It was still warm, they say.','I sit at a table. I sat on a floor for two years.',
    'I pulled his chains. Tonight I pull bread apart.','Both arms! I tell everybody that it was my advice.','We mended that floor often. Now it can stay broken.','I slept for a whole night, and my hands were still.',
    'I saw his fallen stand up. Here everybody stands up to dance.','The children ask me about the big ones. I tell them what is behind the shield.'} do
    N.friends[#N.friends+1]={W.names[i],W.looks[(i-1)%3+1],freed(i),line,W.names[i],woman=i%3==2}
  end
  -- The names for the last text. Isolde is always there.
  function N.names()
    local l={'Isolde Thorne, Warden of Rowanmere'}
    for _,f in ipairs(N.friends) do if f[3]() then l[#l+1]=f[5] end end
    return l
  end

  -- The curtain before the way up ----------------------------------------------------------------------------------
  C.curtain={}
  do
    local p=q.path
    local ux,uy=cos(p.a0),sin(p.a0)
    for y=floor(p.y),floor(p.y)+20 do for x=floor(p.x),floor(p.x)+20 do
      local a,b=x+.5-p.x,y+.5-p.y
      local far,side=a*ux+b*uy,abs(b*ux-a*uy)
      if far>14.4 and far<16 and side<3.4 and World.floor[World.at(x,y)]>0 and World.thing[World.at(x,y)]==0 then C.curtain[#C.curtain+1]={x=x,y=y} end
    end end
  end
  local function curtain()
    for _,p in ipairs(C.curtain) do
      local name=World.name(World.at(p.x,p.y))
      if flag 'won' then if name=='ff_block' then World.set(p.x,p.y,nil) end elseif name~='ff_block' then World.set(p.x,p.y,'ff_block') end
    end
  end
  -- The row of Surtar holds the test ff_hearth, so he does not come back.
  G.gates.ff_hearth=function() return not flag 'won' end

  -- Surtar fell -----------------------------------------------------------------------------------------------------------
  N.quiet=0
  function N.fallen(m)
    set('won',max(1,floor(G.clock)))
    N.quiet=7
    G.hero.fame=G.hero.fame+1500 G.hero.honour=G.hero.honour+100
    G.sound('ff_end',m) G.shake=1
    G.say('Surtar falls, and the first fire has no lord. The curtain in the south east goes out.',C.GOLD)
    curtain() C.camp(6,'The wood in the hall before the hearth burns now.')
  end
  local title=G.title
  function G.title() if flag 'won' then return N.TITLE end return title() end
  -- The way up has the tune of the morning, and the feast has the tune of a dance.
  local tune=World.tune
  function World.tune(x,y)
    if x and C.levelOf(x,y)==6 and flag 'won' and (x-q.hearth.x)^2+(y-q.hearth.y)^2>16^2 then return 'ff_dawn' end
    if N.on and x and (x-N.square[1])^2+(y-N.square[2])^2<676 then return 'ff_feast' end
    return tune(x,y)
  end
  -- The morning gets brighter from the foot of the path to the door. k is 0 in the hall and 1 at the door.
  local dawnK=0
  function N.dawn(x,y)
    local p=q.path
    if C.levelOf(x,y)~=6 then return 0 end
    local u,v=x-p.x,y-p.y
    local d=sqrt(u*u+v*v)
    if d<17.5 or v>9 and abs(u)<9.4 or v>23 and abs(u)<17 then return 0 end
    local a=math.atan2(v,u) if a>p.a0+.35 then a=a-2*pi end
    local k=d<23.3 and (p.a0-a)/(p.a0-p.a1)*.45 or .45+(a-p.a1)/(p.a2-p.a1)*.55
    return max(0,min(1,k))
  end
  local ambient=G.ambient
  function G.ambient(out)
    ambient(out)
    if dawnK>.003 then local k=dawnK out[1],out[2],out[3]=out[1]+(.98-out[1])*k,out[2]+(.92-out[2])*k,out[3]+(.86-out[3])*k end
  end
  G.on('update',function(dt)
    local want=G.hero.y>=D.LAND and flag 'won' and N.dawn(G.hero.x,G.hero.y)*.94 or 0
    dawnK=dawnK+(want-dawnK)*min(1,dt*(want==0 and G.hero.y<D.LAND and 99 or 2))
  end)
  -- The free captives go up before the hero, and they wait beside the path.
  local cheerers={'Hold the wall, there is a step missing.','I smell grass.','Look. That is not fire. That is the sun.'}
  local function onPath()
    local p,n=q.path,0
    for i=1,9 do
      if flag('free'..i) and n<5 then
        n=n+1
        local u=n/5.6
        local r=u<.5 and p.inner or p.outer
        local a=u<.5 and p.a0+(p.a1-p.a0)*u*2 or p.a1+(p.a2-p.a1)*(u*2-1)
        local x,y=G.place(p.x+cos(a)*(r+1.1),p.y+sin(a)*(r+1.1))
        local e=C.actor(W.looks[(i-1)%3+1],x,y,{extra=1,cheers=n,fx=-cos(a),fy=-sin(a)})
        e.step=function(e)
          local h=G.hero
          if not e.said and G.dist(e,h)<5 then e.said=true G.face(e,h.x,h.y) G.act(e,'cheer',2) if cheerers[(n+1)/2] and n%2==1 then G.word(e,cheerers[(n+1)/2],'ffe6b0') end end
        end
      end
    end
  end
  G.on('ff_level',function(l) if l==6 and flag 'won' then onPath() end end)

  -- The door in the hills --------------------------------------------------------------------------------------------------------------
  function N.outside()
    if flag 'ended' then return end
    set('ended',true)
    -- The hero comes out at the first light of the next day.
    local Sky=require 'sky'
    local day=G.DAY or 1440
    local rise=max(5.5,(Sky.sun(G.clock)))
    local now=G.hour()
    G.clock=G.clock+((rise+.35-now)%24)*60
    -- The sky is clear on this morning.
    Sky.load(G.weather,{kind='clear',t=290,land=G.weather.land})
    set('feast',floor(G.clock/day)+1)
    G.fade=1
    N.town()
    G.open('ff_ending')
  end

  -- The town ------------------------------------------------------------------------------------------------------------------------------------
  local warden
  for _,p in ipairs(people) do if p.role=='warden' then warden=p break end end
  local home=warden and {warden.x,warden.y,warden.roam}
  local guests={}
  function N.feasting() local d=flag 'feast' return d and floor(G.clock/(G.DAY or 1440))<=d or false end
  local function put(x,y,name) local i=World.at(x,y) if World.thing[i]==0 then World.set(x,y,name) end end
  local function take(x,y,name) if World.name(World.at(x,y))==name then World.set(x,y,nil) end end
  function N.town()
    local on=N.feasting()
    N.on=on
    if flag 'won' then put(N.fire[1],N.fire[2],'ff_eternal') else take(N.fire[1],N.fire[2],'ff_eternal') end
    for _,p in ipairs(N.tables) do if on then put(p[1],p[2],'ff_table') else take(p[1],p[2],'ff_table') end end
    if warden then
      local x,y,r=home[1],home[2],home[3]
      if on then x,y,r=N.square[1]+2.5,N.square[2]+3.5,2 end
      if warden.x~=x or warden.y~=y then
        warden.x,warden.y,warden.roam=x,y,r
        local m=G.live[warden]
        if m then G.drop(m) for i=#G.mobs,1,-1 do if G.mobs[i]==m then table.remove(G.mobs,i) end end end
      end
    end
    for i=#guests,1,-1 do
      local p=guests[i]
      if not on then local m=G.live[p] if m then G.drop(m) for k=#G.mobs,1,-1 do if G.mobs[k]==m then table.remove(G.mobs,k) end end end end
      guests[i]=nil
    end
    if on then
      local n=0
      for _,f in ipairs(N.friends) do
        if n<N.most and f[3]() then
          n=n+1
          local a=n*2.4
          local x,y
          if f.at then x,y=G.place(N.floor[1]+f.at[1],N.floor[2]+f.at[2]) else x,y=G.place(N.square[1]+.5+cos(a)*(3.4+n%3),N.square[2]+.5+sin(a)*(3+n%3*.9)) end
          guests[n]={role='ff_guest',look=f[2],name=f[1],line=f[4],x=x,y=y,roam=f.at and 0 or 2,act=f.act,voice=f.woman and 'woman' or 'man'}
        end
      end
    end
    local h=G.hero
    -- A table can stand on the place of a hero of the town. A hero on a ship or in the air stays where he is.
    if (h.x-N.square[1])^2+(h.y-N.square[2])^2<900 and not (h.ship or h.boat or h.wings) and World.block[World.at(h.x,h.y)]~=0 then h.x,h.y=G.place(h.x,h.y) h.z=World.z(h.x,h.y) end
  end
  N.guests=guests
  G.on('ff_start',function() curtain() N.quiet=0 N.town() end)
  local seeT,partyT,comeT=0,0,0
  -- The guests come one after the other, because the first picture of a new figure costs time. A dancer goes on after each talk.
  local function party(dt)
    comeT=comeT-dt
    for i=1,#guests do
      local p=guests[i]
      local m=G.live[p]
      if not m then if comeT<=0 and (p.back or 0)<=G.time then comeT=.12 m=G.person(p) G.live[p]=m m.fx,m.fy=.7,.7 end
      elseif p.act and m.hold~=p.act and (m.pose or 0)<=0 and not m.wx then m.hold=p.act m.fx,m.fy=.7,.7 end
    end
  end
  G.on('update',function(dt)
    if N.on and G.hero.y<D.LAND and (G.hero.x-N.square[1])^2+(G.hero.y-N.square[2])^2<900 then party(dt) end
    if N.quiet>0 then N.quiet=N.quiet-dt if N.quiet<=0 and C.levelOf(G.hero.x,G.hero.y)==6 then onPath() end end
    seeT=seeT-dt
    if seeT>0 then return end
    seeT=.5
    if not flag 'won' then return end
    if N.on~=N.feasting() then N.town() if not N.on then G.say('The tables go back into the houses. The fire in the hall stays.',C.GOLD) end end
    if not N.on then return end
    local h=G.hero
    if h.y>=D.LAND or (h.x-N.square[1])^2+(h.y-N.square[2])^2>900 then return end
    if not flag 'hint_feast' and (h.x-N.square[1])^2+(h.y-N.square[2])^2<200 then
      C.hint('feast','Tables stand on the square of Rowanmere. They wait for you.') G.sound('triumph')
    end
    partyT=partyT-.5
    if partyT<=0 and #guests>0 then
      partyT=2.5+rnd()*3
      local m=G.live[guests[rnd(#guests)]]
      if m and not m.hold and (m.pose or 0)<=0 then G.act(m,'cheer',1.4) end
    end
  end)

  -- The pictures of this file. put, burn and lamp are the functions of show.lua.
  local fire,party={255,190,96,150},{255,200,120,70}
  function N.scene(show,burn,draw,ids)
    local h=G.hero
    if h.y>=D.LAND then return end
    if not flag 'won' then return end
    local x,y=N.fire[1]+.5,N.fire[2]+.5
    if abs(x-h.x)+abs(y-h.y)<34 then
      local z=World.z(x,y)
      for k=0,4 do burn(x+cos(k*1.256)*.22,y+sin(k*1.256)*.22,z,k*3,1.25,10,x+y+1.1) end
      burn(x,y,z,5,1.8,13,x+y+1.2)
      show(ids.halo,x,y,z,24,90,2.2+.1*sin(G.time*3),nil,party,x+y+1.3)
      if rnd()<.12 then G.burst(x,y,z+26,1,255,200,110,.5) end
    end
    if N.on then for i=1,#N.tables,3 do local t=N.tables[i+1] if abs(t[1]-h.x)+abs(t[2]-h.y)<34 then local z=World.z(t[1]+.5,t[2]+.5) burn(t[1]+.5,t[2]+.5,z,i,.42,15,t[1]+t[2]+2.1) draw.lamp(t[1]+.5,t[2]+.5,z+20,party) end end end
  end
end
return N
