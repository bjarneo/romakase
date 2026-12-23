-- The oni: 1.7 times a person, with horns, tusks and an iron club. He lifts the club with both hands and stamps, and a crack runs
-- 4 tiles forward. Red beans in his face make him cover his eyes for 2 seconds.
-- A band of them lives on Drum Rock. It raids the harbours of Gullhaven and Reedholm, and it fights the pirates who land on the rock.
local C=require 'more.east.core'
local R={}
local floor,min,max,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local G,World
local COVER,STUBBORN=2,5
R.COVER=COVER
-- The harbours that the band knows. x and y are the beach where it lands. Reedholm stands above the water, so there the band takes one
-- of the entries of the town. town is the number of the town in places.lua.
local harbours={{name='Gullhaven',x=413.5,y=404.5},{name='Reedholm'}}
R.harbours=harbours
R.raid=nil

function R.beans(m)
  if (m.eastCover or 0)>G.time or (m.eastBeanT or 0)>G.time then G.word(m,'Again?','c8c0b0') return end
  G.stopDeed(m)
  m.wind,m.stun=nil,0
  m.eastCover,m.eastBeanT=G.time+COVER,G.time+COVER+STUBBORN
  m.pose=0 m.hold='cover'
  G.word(m,'Beans','ff8a7a')
  G.voice(m,'hurt',1,true)
  C.set('beaned',(C.flag 'beaned' or 0)+1)
  C.once('beans_oni','He covers his eyes with both hands. Strike now.')
end
local idle={'laugh','drink','scratch','yawn','look','tap'}
local rest={'sit','dance'}
function R.update(m,dt)
  if m.eastCover then
    if G.time<m.eastCover then m.hold='cover' m.target=m.target or G.hero m.root=.1 return true end
    m.eastCover,m.hold=nil,nil
    m.cool=.4
    return true
  end
  -- The band at rest: it sits at the fire, drinks, laughs and dances to its drum.
  if not m.target and not m.raid and not m.clan then
    if m.eastRest==nil then m.eastRest=rnd()<.6 and rest[rnd(2)] or false m.eastRestT=G.time+6+rnd()*8 end
    if G.time>m.eastRestT then
      -- After one idle movement he sits or dances again.
      local idled=m.eastRest==false
      m.eastRest=nil m.hold=nil
      if idled then m.eastRest=rest[rnd(2)] m.eastRestT=G.time+6+rnd()*8
      elseif rnd()<.6 then G.act(m,idle[rnd(#idle)],2) m.eastRest=false m.eastRestT=G.time+2.5+rnd()*2 end
    elseif m.eastRest then
      local r=C.P.rock
      if (m.x-m.hx)^2+(m.y-m.hy)^2<2.5 then
        G.face(m,r.camp[1],r.camp[2]) m.hold=m.eastRest
        if m.eastRest=='dance' and rnd()<dt*1.1 and C.near(m.x,m.y,16) then G.sound('greek_drum',r.drum or m,.5) end
        -- It still looks around.
        m.think=m.think-dt
        if m.think<=0 then m.think=.4 local t=G.eastChoose(m) if t then m.target,m.hold,m.eastRest=t,nil,nil G.act(m,'laugh',1.1) end end
        return true
      end
      C.walk(m,m.hx,m.hy,m.def.speed*.5,dt)
      return true
    end
  elseif m.hold and m.hold~='carry' then m.hold,m.eastRest=nil,nil end
end
function R.harm(m,n) if m.eastCover then return n*1.5 end return n end

-- The raid on the harbour ----------------------------------------------------------------------
local cry={'Drums on the water!','They have horns! Real ones!','Beans! Who has beans?','Hold the pier!','Not my boat!'}
-- Return the harbour where the hero is, and the place where the band lands.
local function landing(h)
  local r=World.region[World.at(h.x,h.y)]
  for i=1,#harbours do
    local q=harbours[i]
    if q.x then if (h.x-q.x)^2+(h.y-q.y)^2<560 then return q,q.x,q.y end
    elseif r==100+q.town then
      -- They come through the closest entry that is not beside the hero.
      local best,x,y=1e9
      local l=require('places').towns[q.town].entries
      for k=1,#l do local d=(l[k][1]-h.x)^2+(l[k][2]-h.y)^2 if d>64 and d<best then best,x,y=d,l[k][1],l[k][2] end end
      if x then return q,x,y end
    end
  end
end
R.landing=landing
function R.start()
  if R.raid or G.raidOn then return false end
  local q,u,v=landing(G.hero)
  if not q then return false end
  local t=require('places').towns[q.town]
  R.raid={next=2,town=q.town,down=0,n=5}
  C.set('raid_next',G.hero.play+5*G.DAYTIME+rnd(0,960))
  C.set('raids',(C.flag 'raids' or 0)+1)
  for k=1,5 do
    local x,y=G.place(u+rnd()*3-1.5,v+(k%3)*1.4-1,.66)
    -- They come out of the water one after the other, so they do not hide each other. In Gullhaven they look for the bell.
    local m=G.spawn(k%2==0 and 'oni_blue' or 'oni_red',x,y,{alert=60,hx=t.x+(q.x and 9 or 0),hy=t.y+(q.x and 6 or 0),raid=true,seek=true})
    m.root=k*1.9-1.1
    G.burst(x,y,m.z+6,16,170,220,236,2.4)
  end
  G.raidOn={town=q.town,n=5,band=true}
  G.say('Drums on the water. Oni wade out of the '..(q.x and 'sea' or 'water')..' at '..q.name..'!',C.BAD) G.sound('greek_drum') G.sound('horn')
  return true
end
function R.game(g)
  G,World=g,C.World
  local kit=C.kit
  local crowd=require 'crowd'
  -- The closest foe that a creature sees within its sight.
  function G.eastChoose(m)
    local h=G.hero
    local far=m.def.sight or 9
    local _,t=crowd.nearest(m,far,1e9)
    if kit.hostile(m,h) and not h.shade and not (h.wings and G.aloft(h)) and G.dist(m,h)<far*(h.sneak and .5 or 1) and World.sight(m.x,m.y,h.x,h.y) and (not t or t==h or G.dist(m,h)<G.dist(m,t)) then return h end
    return t~=h and t or nil
  end
  for i,t in ipairs(require('places').towns) do for _,q in ipairs(harbours) do if t.name==q.name then q.town=i end end end
  C.P.rock.drum={x=C.P.rock.x+3.5,y=C.P.rock.y+3.5}
  -- The pirates land on the rock on each third day. The two bands have a clan for this fight only.
  G.gates.east_pirates=function() return C.day()%3==1 and C.hour()>7 and C.hour()<20 end
  local slow=0
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=.5
    local h=G.hero
    local r=C.P.rock
    local near=(h.x-r.x)^2+(h.y-r.y)^2
    if near<3000 then
      local pirates
      for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and m.spawner and m.spawner.on=='east_pirates' then pirates=true break end end
      for i=1,#G.mobs do
        local m=G.mobs[i]
        local oni=m.def.oni and not m.raid
        if oni or m.spawner and m.spawner.on=='east_pirates' then
          m.clan=pirates and near<900 and (oni and 'oni' or 'pirates') or nil
          if m.clan and not oni and not m.target then m.target=G.eastChoose(m) if not m.target then m.ai=2 m.wx,m.wy=r.x,r.y end end
        end
      end
    end
    -- The raid. The band comes to a harbour that knows the name of the hero.
    if R.raid then
      if not G.raidOn then
        local won,mine=R.raid.down>=R.raid.n,R.raid.mine
        R.raid=nil
        -- The raid also ends when the hero leaves the town. Then nobody thanks him.
        if won and mine then
          C.set('raid_won',(C.flag 'raid_won' or 0)+1)
          C.hand(G.item('red_beans',5))
          G.say('The last horn sinks behind the pier. A child gives you a bag of beans for the next time.',C.GOLD)
        elseif not won then G.say('The drums go away over the water. The band took what it wanted.',C.BAD) end
      else
        R.raid.next=R.raid.next-.5
        if R.raid.next<=0 then
          R.raid.next=4+rnd()*3
          local n,m=0
          for i=1,#G.mobs do local q=G.mobs[i] if q.npc and q.npc.town==R.raid.town and not q.dead and G.dist(q,h)<9 then n=n+1 if rnd(n)==1 then m=q end end end
          if m then G.speak(m,cry[rnd(#cry)]) end
        end
      end
      return
    end
    if G.raidOn or G.boss or h.shade or h.boat or h.ship or h.wings or h.y>=C.LAND or h.fame<120 then return end
    if h.play>=(C.flag 'raid_next' or 0) and landing(h) then
      local P=package.loaded['more.captain']
      if P and P.raiding and P.raiding() then return end
      if not C.flag 'raid_next' then C.set('raid_next',h.play+240+rnd(0,240)) return end
      if G.quiet>6 then R.start() end
    end
  end)
  G.on('kill',function(m,_,mine)
    if R.raid and m.raid and m.def.oni then R.raid.down,R.raid.mine=R.raid.down+1,R.raid.mine or mine end
    if m.mob=='oni_chief' then C.set('chief',(C.flag 'chief' or 0)+1) G.say('The drum on the rock is silent. The harbours will sleep well for some days.',C.GOLD) C.set('raid_next',G.hero.play+9*G.DAYTIME) end
  end)
end
function R.data(X,kit)
  local mob=kit.mob
  local crack={id='crack',act='heavy',form='line',r=4.6,half=.55,time=1.15,rest=.8,wait=5,near=1,far=4.8,dmg=1.7,push=1.4,sound='east_stamp',share=1.6}
  local sweep={id='sweep',act='sweep',form='cone',r=3,half=1.05,cut=1,time=1.1,rest=.55,wait=5,far=2.8,dmg=1.15,push=1.6}
  local stomp={id='stomp',act='stomp',form='circle',r=2.5,time=1.05,rest=.6,wait=9,far=2.3,dmg=1,push=2,share=.7}
  local rock={id='rock',act='throw',form='circle',from='target',r=1.4,time=1.3,rest=.6,wait=9,near=4,far=9,dmg=1.2,cast='rock',push=1}
  local function row(id,name,look,hp,lo,hi,gold,o)
    o.size,o.body,o.tall,o.voice,o.look,o.update,o.harm,o.beans,o.drinks,o.oni=4,.66,62,'oni',look,R.update,R.harm,R.beans,24,true
    o.deeds=o.deeds or {crack,sweep,stomp,rock}
    mob(id,name,hp,lo,hi,12,3.1,1.5,1.9,11,gold,'foe',o)
  end
  row('oni_red','Red Oni','oni_red',310,18,28,64,{xp=150,drops={{'iron',2,5},{'hide',1,3},{'strong_wine',1,1,.25}},gear=.16})
  row('oni_blue','Blue Oni','oni_blue',350,17,26,70,{xp=160,drops={{'iron',2,5},{'strong_wine',1,1,.5}},gear=.16})
  row('oni_chief','Oni Chief','oni_chief',1050,42,61,240,{xp=520,phases={.5},boss={days=3,title='The one who beats the drum',name='Old Ironclub'},drops={{'oni_club',1,1},{'gold',160,260},{'ruby',1,2}},gear=1,
    deeds={crack,sweep,stomp,rock,
      {id='cracks',phase=2,opens=2,act='heavy',form='line',r=6,half=.55,time=1.3,rest=.5,wait=9,far=6,dmg=1.8,push=1.6,sound='east_stamp'},
      {id='ring',phase=2,act='stomp',form='ring',r=4.6,r0=1.7,time=1.25,rest=.7,wait=10,far=4.6,dmg=1.2,push=1.8}}})
  X.creatures.oni_chief.drinks,X.creatures.oni_chief.tall=8,70
  kit.weapon('oni_club','Old Ironclub','oni_club',2100,30,44,1.6,1.95,'hafted',{style='hammer',hands=2,might=52,w=10,named=true,sunder=3,fixed={might=8,hp=30},text='He counted the studs each evening. There are 41. One is a tooth.'})
end
function R.fresh() R.raid=nil end
return R
