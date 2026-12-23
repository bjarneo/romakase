-- The rules of the Long Land: the ways, the towns, the raids, the tasks, the secret things and the bosses.
-- Run it from the repository root: luajit scripts/test-thornkeep.lua southland
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
return function(kit,B)
  local G,M,X,D,P,World,check,run,new,strong,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.new,kit.strong,kit.clean
  local Q=require('more.southland').play
  local W,LAND=D.W,D.LAND
  local h=new()
  local opened,arg
  G.open=function(name,a) opened,arg=name,a end
  local at=World.at
  local place={} for _,q in ipairs(P.southland) do place[q.key]=q end
  local id for i,r in ipairs(P.regions) do if r.name=='Bonewind Steppe' then id=i end end
  local town={} for i,t in ipairs(P.towns) do town[t.name]=i end
  local dust,reed=P.towns[town.Dustwall],P.towns[town.Reedholm]
  local function said(text) for _,q in ipairs(G.log) do if tostring(type(q)=='table' and (q.text or q[1]) or q):find(text,1,true) then return true end end end
  local function go(x,y) clean() G.log={} G.travel(x,y,true) clean() end
  -- The stick gives a direction of the screen. This gives the stick for a direction of the map.
  local function stick(wx,wy) local x,y=wx-wy,(wx+wy)*.5 local n=sqrt(x*x+y*y) return x/n,y/n end
  -- Walk or sail to a place in a straight line. Return the time, or nil after the most seconds.
  local function walk(x,y,seconds)
    for t=1,seconds*30 do
      local dx,dy=x-h.x,y-h.y
      local n=sqrt(dx*dx+dy*dy)
      if n<.5 then return t/30 end
      G.update(1/30,stick(dx/n,dy/n)) clean()
    end
  end
  -- Let the hero use the thing at his place, as the button A does.
  local function press(kind,label)
    G.findFocus()
    local f=G.focus
    check(('the offer %s'):format(label or kind),f and f.kind==kind and (not label or f.label==label),f and f.kind..' '..tostring(f.label) or 'nothing')
    M.do_[kind](f)
    return f
  end

  -- The land ------------------------------------------------------------------------
  do
    check('four regions with danger 2 to 5',id and P.regions[id].danger==3 and P.regions[id+1].name=='Cloudstair' and P.regions[id+1].danger==5 and P.regions[id+2].name=='Lantern Mire' and P.regions[id+2].danger==4 and P.regions[id+3].name=='Redpan' and P.regions[id+3].danger==2)
    local tunes,skies={},{}
    local themes={} require('more.southland').music(themes)
    for k=0,3 do tunes[k+1]=P.regions[id+k].tune check('a tune of its own',themes[tunes[k+1]],tunes[k+1]) for j=1,k do check('two regions have two tunes',tunes[j]~=tunes[k+1]) end end
    local Sky=require 'sky'
    for k=0,3 do check('a light of its own',Sky.tones[id+k] and #Sky.tones[id+k]==6) end
    -- The effects in the air use colours from 0 to 255, and they need few quads.
    for _,kind in ipairs{'heat','leaves'} do
      local n,bright=0,0
      for t=0,8 do Sky.falls[kind](function(x,y,w,hh,r,g,b,a) n=n+1 bright=max(bright,r) check('a colour of '..kind,r>=0 and r<=255 and g<=255 and b<=255 and a>=0 and a<=255 and w>0 and hh>0,r..' '..a) end,320,240,1,t*1.7,t*31,t*17,.6) end
      check('the effect '..kind..' shows',n/9>20 and n/9<130 and bright>150,n/9)
    end
    -- Each ground of the regions is on the map, and each region has land.
    local tiles={} for i=0,LAND*W-1 do local r=World.region[i] if r>=id and r<=id+3 and World.block[i]==0 then tiles[r-id+1]=(tiles[r-id+1] or 0)+1 end end
    for y=2,LAND-3 do for x=528,W-3 do local i=at(x,y) check('each tile to walk on has a region',World.block[i]~=0 or World.region[i]>0,x..','..y) end end
    for k=1,4 do check('room to walk in '..P.regions[id+k-1].name,(tiles[k] or 0)>4000,tiles[k]) end
  end
  -- The sea between the two lands is open. A ship crosses it at 80 rows.
  do
    local rows=0
    for k=0,79 do
      local y=16+k*6
      local open=true
      for x=500,527 do if not World.clear(x+.5,y+.5,.45,true) then open=false break end end
      if open then rows=rows+1 end
    end
    check('a ship crosses at 80 rows',rows==80,rows)
    for y=2,LAND-3 do for x=505,527 do local i=at(x,y) check('open sea at the old edge of the map',World.terrain[i]==D.t.water and World.thing[i]==0 and World.floor[i]==0 and World.clear(x+.5,y+.5,.28,true),x..','..y) end end
  end
  -- A boat sails from the east of the old land to the landing below the red cliffs.
  do
    h=new() strong() clean()
    h.x,h.y=500.5,69.5 h.boat=true h.z=World.z(h.x,h.y)
    local t=walk(580,69.5,120)
    check('the boat crosses the sea',t and h.boat,h.x..','..h.y)
    check('the way over the sea is not too long',t<45,t)
    for _=1,200 do G.findFocus() if G.focus and G.focus.kind=='land' then break end G.update(1/30,stick(1,0)) clean() end
    check('the hero can land',G.focus and G.focus.kind=='land',h.x..','..h.y)
    M.do_.land(G.focus)
    check('the hero stands in the new land',not h.boat and World.land(h.x,h.y)==id,h.x..','..h.y..' '..tostring(World.land(h.x,h.y))..' '..tostring(id))
  end

  -- The ways on foot ------------------------------------------------------------------
  local walked={}
  do
    local list,a={},1
    local function reach(x,y) local k=y*W+x if not walked[k] and x>0 and y>0 and x<W-1 and y<LAND-1 and World.clear(x+.5,y+.5,.26) then walked[k]=true list[#list+1]=k end end
    local l=place.landing for y=l.y-2,l.y+2 do for x=l.x-2,l.x+2 do reach(x,y) end end
    while list[a] do local k=list[a] a=a+1 local x,y=k%W,floor(k/W) reach(x+1,y) reach(x-1,y) reach(x,y+1) reach(x,y-1) end
    local function near(x,y,r) x,y=floor(x),floor(y) for v=y-r,y+r do for u=x-r,x+r do if walked[v*W+u] then return true end end end end
    check('a large land to walk',#list>15000,#list)
    -- Two places lie on isles, and one lies on an isle in the bay.
    local isle={medusa_isle=true}
    for _,q in ipairs(P.southland) do check('a way to '..q.name,(near(q.x,q.y,4) or false)==not isle[q.key]) check('a text about '..q.name,#q.text>10 and q.r>=5) end
    for _,key in ipairs{'landing','light','red_cliffs','bones','city','hunting_ground','quiet_well','centaur_camp','bridge','tea','fox_glade','roundgate','grave_hill','broken_field','spring','medusa_isle','reed_village','ranch','rustlers','belfry'} do check('the place '..key,place[key]) end
    for _,t in ipairs{dust,reed} do for _,job in ipairs{'smith','stable','tailor','bank','inn','heal','mage','boat','bow','cook','herbs','hall'} do local q=t[job] if type(q)=='table' then check(('a way to the %s of %s'):format(job,t.name),near(q[1],q[2],1)) end end end
    for _,job in ipairs{'smith','stable','tailor','inn','heal','bank','mage','hall'} do check('Dustwall has the shop '..job,dust[job]) end
    for _,job in ipairs{'herbs','bow','cook','boat','bank','inn','mage'} do check('Reedholm has the shop '..job,reed[job]) end
    for i,q in ipairs(P.arches) do if q.x>520 then check('a way to the '..q.name,near(q.x,q.y,3)) end end
    -- A person on an isle needs a boat too, as the place does.
    local function apart(q) for _,l in ipairs(P.southland) do if isle[l.key] and (q.x-l.x)^2+(q.y-l.y)^2<(l.r+3)^2 then return true end end end
    for _,q in ipairs(P.people) do if q.x>520 and q.y<LAND and not apart(q) then check('a way to '..q.name,near(q.x,q.y,2),q.x..','..q.y) end end
    local boat={} for _,q in ipairs(P.finds) do if q.key=='tree' or q.key=='wreck' or q.key=='cove' then boat[q.key]=q check('only a boat reaches the '..q.key,not near(q.x,q.y,2)) end end
    -- The sea or the dark water leads to the three places without a path.
    for key,q in pairs(boat) do
      local seen,l={},{}
      for v=floor(q.y)-9,floor(q.y)+9 do for u=floor(q.x)-9,floor(q.x)+9 do if #l==0 and World.clear(u+.5,v+.5,.28,true) then l[1]=v*W+u seen[l[1]]=true end end end
      local k,out=1
      while l[k] and k<60000 do local x,y=l[k]%W,floor(l[k]/W) k=k+1 if x<520 or walked[l[k-1]] then out=true break end for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local u,v=x+s[1],y+s[2] local j=v*W+u if not seen[j] and u>0 and v>0 and u<W-1 and v<LAND-1 and World.clear(u+.5,v+.5,.28,true) then seen[j]=true l[#l+1]=j end end
        if not out then for _,s in ipairs{{2,0},{-2,0},{0,2},{0,-2}} do if walked[(y+s[2])*W+x+s[1]] then out=true end end end if out then break end end
      check('a boat reaches the '..key,out)
    end
  end
  -- Decks have a height, and the water runs below them.
  do
    local i=at(606,372)
    check('the square of Reedholm is a deck',D.decks[D.floors[World.floor[i]]] and World.terrain[i]==D.t.murk and World.z(606.5,372.5)>World.height[i]*D.HEIGHT+8)
    local middle,rim=World.z(651,189),World.z(651,181.2)
    check('the rope bridge hangs over the gorge',middle>9*D.HEIGHT*2 and middle<rim and World.terrain[at(651,189)]==D.t.water,middle..' '..rim)
    go(630.5,370) h.x,h.y=630.5,369.5
    check('the hero walks over the decks to the square',walk(611,370.5,40) and h.z>20,h.x..','..h.y..' '..h.z)
    h.x,h.y=651,178.5 h.z=World.z(h.x,h.y)
    walk(651,199.5,40)
    check('the hero walks over the bridge',h.y>198,h.y)
  end
  -- The Low Road joins the two lands. Its stair leads to the Bell Halls.
  do
    local cave={} for _,d in ipairs(P.dungeons) do cave[d.name]=d end
    local low,halls,mine=cave['The Low Road'],cave['The Bell Halls'],cave['The Singing Mine']
    check('three new caves',low and halls and mine and #halls.levels==4 and #mine.levels==3)
    h=new() strong() clean()
    G.travel(low.ex,low.ey+3,true) clean()
    check('the west door lies in the old land',h.x<512)
    G.enter(low.ex,low.ey) clean()
    local v=low.levels[1]
    check('the hero is below the sea',h.y>=LAND)
    local far=low.doors[1]
    check('the hero can walk the road below the sea',(function() local x,y=G.place(far.tx+.5,far.ty+1.5) local seen,l,k={},{floor(h.y)*W+floor(h.x)},1 while l[k] do local i=l[k] k=k+1 if i==floor(y)*W+floor(x) then return true end for _,j in ipairs{i+1,i-1,i+W,i-W} do if not seen[j] and World.block[j]==0 then seen[j]=true l[#l+1]=j end end end end)())
    G.enter(far.tx,far.ty) clean()
    check('the east door opens in the valley',h.y<LAND and h.x>560 and World.land(h.x,h.y)==id+3,h.x..','..h.y)
    check('no creature lives on the Low Road',(function() for _,s in ipairs(P.spawns) do if World.together(s.x,s.y,v.ux,v.uy) then return false end end return true end)())
    G.enter(far.x,far.y) clean()
    check('the way back',h.y>=LAND and World.together(h.x,h.y,v.ux,v.uy))
    h.x,h.y=halls.ex+.5,halls.ey+2.5
    check('the broken stair lies on the Low Road',World.together(halls.ex,halls.ey,v.ux,v.uy))
    G.enter(halls.ex,halls.ey) clean()
    check('the first level of the Bell Halls',World.together(h.x,h.y,halls.levels[1].ux,halls.levels[1].uy))
  end

  -- Creatures ------------------------------------------------------------------------
  do
    -- Each region has animals of its own, and the boards of the towns ask for creatures that live near them.
    local n={{},{},{},{}}
    for _,q in ipairs(P.spawns) do
      local r=q.y<LAND and World.region[at(floor(q.x),floor(q.y))]-id+1
      if r and n[r] then n[r][q.k]=(n[r][q.k] or 0)+1 end
    end
    for r,list in ipairs{{'jackal','dust_hare','goat','scorpion'},{'silk_deer','pheasant','moon_bear'},{'mire_viper','bog_slime','otter'},{'cow','calf','goat','boar'}} do
      for _,k in ipairs(list) do check(k..' lives in '..P.regions[id+r-1].name,(n[r][k] or 0)>=(k=='calf' and 1 or 4),n[r][k] or 0) end
    end
    for _,t in ipairs{dust,reed} do for _,k in ipairs(t.hunts) do
      local all=0
      for _,q in ipairs(P.spawns) do if q.k==k and q.y<LAND and (q.x-t.x)^2+(q.y-t.y)^2<90^2 then all=all+q.n end end
      check('the board of '..t.name..' asks for a '..k..' of the land around it',all>=4,all)
    end end
    -- A shop has a sign beside its door. The walks of Reedholm are laid after the houses, and a walk clears its tiles.
    local signs={}
    for _,b in ipairs(P.buildings) do
      local kind
      for y=b.oy-2,b.oy+2 do for x=b.ox-2,b.ox+2 do local name=World.name(at(x,y)) if name and name:find('^sign_') then kind=name end end end
      if kind then signs[kind..' '..tostring(b.town)]=true end
    end
    for t,list in pairs{Dustwall='inn smith bank',Reedholm='inn mage herbs bank cook bow'} do
      for k in list:gmatch('%a+') do check('the sign of the shop '..k..' in '..t,signs['sign_'..k..' '..town[t]]) end
    end
  end

  -- Raids ----------------------------------------------------------------------------
  for _,t in ipairs{dust,reed} do
    h=new() strong()
    for try=1,3 do
      clean() G.travel(t.x,t.y+3,true) clean()
      h.max,h.hp=1e6,1e6
      check('a raid on '..t.name,G.raid(true) and G.raidOn and G.raidOn.n>=5,G.raidOn and G.raidOn.n)
      local start,came={},{} for _,m in ipairs(G.mobs) do if m.raid then start[#start+1]=m check('a raider starts on open ground',World.clear(m.x,m.y,.26)) end end
      -- An archer stays 7 tiles away.
      local n=0
      for _=1,60 do run(1) h.hp=1e6 for _,m in ipairs(start) do if not came[m] and (m.dead or G.dist(m,h)<9) then came[m]=true n=n+1 end end if n==#start then break end end
      check('each raider finds a way into '..t.name,n==#start,n..' of '..#start)
      G.raidOn=nil
    end
  end

  -- Houses -----------------------------------------------------------------------------
  do
    local n={0,0,0,0}
    for y=12,498,3 do for x=534,750,3 do if M.canBuild(1,x,y) then local r=World.region[at(x,y)]-id+1 n[r]=(n[r] or 0)+1 end end end
    check('houses on the steppe and in the valley only',n[1]>40 and n[4]>8 and n[2]==0 and n[3]==0,table.concat(n,' '))
    check('a manor in the valley',M.canBuild(3,664,484) or M.canBuild(3,668,484))
    local ok,why=M.canBuild(1,place.centaur_camp.x+1,place.centaur_camp.y+2) check('a named place stays free',not ok,why)
  end

  -- Go to the lair of a boss. The lair makes the boss, as it does for the player.
  local function lair(id)
    for _,q in ipairs(P.spawns) do if q.k==id then
      clean() G.bodies={} q.alive,q.ready=nil,nil
      h.x,h.y=G.place(q.x+4,q.y+3) h.z=World.z(h.x,h.y)
      G.populate(true)
      local boss for _,m in ipairs(G.mobs) do if m.mob==id then boss=m end end
      check('the lair of '..id,boss and boss.boss,boss and 'no boss' or 'nobody')
      G.mobs={boss}
      return boss,q
    end end
    error('no lair of '..id)
  end
  local function slay(m) m.hp=1 G.hurt(m,99,h,{pure=true}) run(.2) end

  -- Tasks ----------------------------------------------------------------------------------
  local function person(name) for _,q in ipairs(P.people) do if q.name==name then return {npc=q,name=name,x=q.x,y=q.y,look=q.look,def={}} end end error('no person '..name) end
  local function talk(name,answer)
    opened,arg=nil,nil
    local m=person(name)
    h.x,h.y=m.x+1,m.y
    M.do_.talk{mob=m}
    if opened=='say' and answer then
      check(name..' has something to say',type(arg.text)=='table' and #arg.text>0)
      if arg.ask then arg.ask() elseif arg.done then arg.done() end
      return true
    end
    return opened=='say'
  end
  -- The word of the serpents.
  do
    h=new() strong() clean()
    check('the page of the land is closed for a new hero',#Q.tasks()==0)
    check('Ansel asks',talk('Ansel Gannet',true) and Q.flag 'gate'==1 and #Q.tasks()==1)
    check('Ansel waits for the logs',not talk('Ansel Gannet') and Q.flag 'gate'==1)
    local gate=P.seagates[1]
    h.x,h.y,h.boat=gate.x+2,gate.y+1,true
    press('southland_gate','Speak')
    check('without the word the serpents stay still',h.x<500)
    h.boat=nil
    G.give('log',12)
    check('Ansel tells the word',talk('Ansel Gannet',true) and Q.flag 'gate'==2 and G.count('log')==0)
    for k=1,2 do
      local q=P.seagates[k]
      h.x,h.y,h.boat=q.x-1,q.y+1,true
      press('southland_gate')
      check('the serpents carry the boat',h.boat and World.clear(h.x,h.y,.28,true) and abs(h.x-P.seagates[3-k].x)<9 and abs(h.y-P.seagates[3-k].y)<9,h.x..','..h.y)
    end
    -- A ship keeps its people on the deck. Its middle stays in the open water.
    h.boat=nil
    local ship={x=gate.x,y=gate.y,v=2}
    h.ship,h.x,h.y=ship,gate.x+.8,gate.y-.6
    G.mobs[#G.mobs+1]={x=ship.x-1,y=ship.y,ship=ship,def={},mob='deck hand',hp=1,max=1}
    G.findFocus()
    Q.pass(gate)
    check('the hero keeps his place on the ship',abs(h.x-ship.x-.8)<.01 and abs(h.y-ship.y+.6)<.01 and ship.x>520)
    for _,r in ipairs{0,3,6} do for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do check('room for a ship at the serpents',World.clear(ship.x+s[1]*r*.8,ship.y+s[2]*r*.8,.45,true)) end end
    h.ship=nil clean()
    -- With the pack of the large ship, the captain says the word at the wheel and keeps it.
    local with,S=pcall(require,'ship')
    if with and S.helm then
      h=new() strong() clean() h.flags=h.flags or {} h.flags.southland_gate=2
      S.clear() h.x,h.y=gate.x,gate.y
      local own=S.new('own',h.x,h.y,{a=0,mine=true,reach=6})
      S.aboard(own,h,.1,.9) S.helm(h) S.update(1/30)
      G.findFocus()
      local f=G.focus
      check('the wheel offers the word',h.steers and f and f.kind=='southland_gate',f and f.kind)
      check('button A at the wheel uses the word',not G.button('a',h))
      M.do_[f.kind](f) S.update(1/30)
      check('the captain keeps the wheel behind the gate',h.steers and h.ship==own and own.x>520,own.x)
      S.clear() h.ship=nil clean()
    end
  end
  -- The star of the mage.
  do
    h=new() strong() clean()
    local star for _,q in ipairs(P.finds) do if q.key=='star' then star=q end end
    h.x,h.y=star.x+.5,star.y+.5 h.z=World.z(h.x,h.y)
    press('southland','Say the word') check('the star waits for its word',h.x>520 and said 'brass')
    check('Calix asks',talk('Calix Orrery',true) and Q.flag 'star'==1)
    G.give('moonbell',5)
    check('Calix tells the word',talk('Calix Orrery',true) and Q.flag 'star'==2 and G.count('moonbell')==0)
    h.x,h.y=star.x+.5,star.y+.5
    press('southland','Say the word')
    check('the star leads to Rowanmere',abs(h.x-P.towns[1].x)<12 and abs(h.y-P.towns[1].y)<12,h.x..','..h.y)
    check('the mage trades after the task',(function() talk('Calix Orrery') return opened=='shop' and arg.role=='mage' end)())
  end
  -- The Marshal, the old woman and the hunter.
  do
    h=new() strong() clean()
    go(656,460)
    check('Ida asks',talk('Ida Redfern',true) and Q.flag 'tolly'==1)
    slay(lair('red_tolly'))
    check('Red Tolly falls',Q.flag 'tolly'==2,Q.flag 'tolly')
    local gold=h.gold
    check('Ida pays',talk('Ida Redfern',true) and Q.flag 'tolly'==3 and h.gold==gold+600 and G.count('marshal_star')==1)
    clean()
    check('Nessa asks',talk('Old Nessa Fenn',true) and Q.flag 'knell'==1)
    slay(lair('bell_warden'))
    check('the bell is quiet',Q.flag 'knell'==2)
    local found for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='knell' then found=true end end end
    check('the Bellwarden leaves his hammer',found)
    check('Nessa pays',talk('Old Nessa Fenn',true) and Q.flag 'knell'==3 and G.count('last_watch')==1)
    clean()
    check('Harrow asks',talk('Harrow Vane',true) and Q.flag 'hunt'==1 and #Q.tasks()==4)
    for _,b in ipairs(Q.beasts) do
      go(b.x+14,b.y)
      h.x,h.y=b.x+12,b.y
      run(1.2)
      local m for _,q in ipairs(G.mobs) do if q.beast==b.key then m=q end end
      check(b.name..' waits at its place',m and m.name==b.name and m.max==b.hp and World.clear(m.x,m.y,.25),m and m.x)
      local pack=0 for _,q in ipairs(G.mobs) do if q.mob==b.mob and q~=m then pack=pack+1 end end check('the pack of '..b.name,pack==b.pack,pack)
      check('the normal kind stays the same',X.creatures[b.mob].hp~=b.hp)
      m.hp=1 G.hurt(m,99,h,{pure=true}) run(.2)
      check(b.name..' falls',Q.flag(b.key))
    end
    clean()
    check('Harrow gives his bow',talk('Harrow Vane',true) and Q.flag 'hunt'==2 and G.count('farwhistle')==1 and #Q.tasks()==0)
  end

  -- Secret things ----------------------------------------------------------------------------
  do
    h=new() strong()
    local find={} for _,q in ipairs(P.finds) do find[q.key]=q end
    local function stand(q) clean() G.log={} h.x,h.y=G.place(q.x+.5,q.y+1.4) h.z=World.z(h.x,h.y) local dx,dy=q.x+.5-h.x,q.y+.5-h.y local n=sqrt(dx*dx+dy*dy) h.fx,h.fy=dx/n,dy/n end
    local function chest(name) for _,b in ipairs(G.bodies) do if b.name==name then return b end end end
    check('twelve secrets, three in each region',#Q.secrets==12 and Q.known()==0)
    -- The bell of the city: three times.
    stand(find.bell)
    for k=1,3 do press('southland','Ring') check('the bell counts to three',(Q.flag 'bell' or false)==(k==3)) end
    check('the watch rises',#G.mobs==4 and G.mobs[4].champion and chest 'The pay of the last watch')
    -- The skull.
    stand(find.skull) press('southland','Look inside') check('the eye of the skull',Q.flag 'skull' and #chest('The eye of the skull').items==4)
    -- The beach and the hut need only a visit.
    clean() h.x,h.y=find.cove.x+.5,find.cove.y+.5 run(1) check('the beach without a path',Q.flag 'cove')
    clean() h.x,h.y=find.hut.x+.5,find.hut.y+.5 run(1) check('the hut in the bamboo',Q.flag 'hut')
    local s=h.skills.stealth h.skills.stealth=20 check('Quill teaches',talk('Quill',true) and h.skills.stealth==28 and not talk('Quill')) h.skills.stealth=s
    -- The warm pool heals once in a day.
    stand(find.pool) h.x,h.y=G.place(find.pool.x-4,find.pool.y+3) h.hp=5
    press('southland','Bathe') check('the bath heals',h.hp==h.max and Q.flag 'pool')
    G.findFocus() check('one bath in a day',not (G.focus and G.focus.label=='Bathe'))
    -- The four lamps burn at night.
    stand(Q.lamps[1]) G.clock=floor(G.clock/G.DAY)*G.DAY+12*60 press('southland','Light') check('no lamp burns by day',said 'before dark')
    G.clock=floor(G.clock/G.DAY)*G.DAY+23*60
    for k,l in ipairs(Q.lamps) do stand(l) press('southland','Light') check('a lamp burns',D.things[World.thing[at(l.x,l.y)]].name=='stonelamp') end
    check('the names of the dead',Q.flag 'names' and G.count('nameday_lamp')==1)
    -- The tree of the lost boats and the wreck.
    clean() h.x,h.y=G.place(find.tree.x+.5,find.tree.y+2) press('southland','Hang a lantern') check('the tree of lanterns',Q.flag 'tree' and h.boost and h.boost.stat=='luck')
    clean() h.x,h.y=G.place(find.wreck.x+.5,find.wreck.y+1) press('southland','Search the wreck') check('the wreck',Q.flag 'wreck' and #G.mobs==2)
    -- The green lights lead the hero at night.
    clean()
    local way=find.flies.way
    h.x,h.y=G.place(way[1][1]+.5,way[1][2]+3)
    for t=1,260 do
      G.clock=floor(G.clock/G.DAY)*G.DAY+23*60 clean()
      h.x,h.y,h.z=Q.trail.x,Q.trail.y,20 if not Q.trail.on then h.x,h.y=way[1][1]+.5,way[1][2]+.5 end
      G.update(.1,0,0) if Q.flag 'flies' then break end
    end
    check('the green lights',Q.flag 'flies')
    for _,q in ipairs(way) do check('the hero can follow the green lights on foot',walked[q[2]*W+q[1]],q[1]..','..q[2]) end
    -- The loose stone at noon.
    stand(find.floor) h.x,h.y=find.floor.x+.5,find.floor.y+1.5
    G.clock=floor(G.clock/G.DAY)*G.DAY+9*60 G.findFocus() check('no loose stone in the morning',not (G.focus and G.focus.label=='Lift the stone'))
    G.clock=floor(G.clock/G.DAY)*G.DAY+12*60 press('southland','Lift the stone') check('the loose stone',Q.flag 'floor')
    -- The key and the cellar.
    stand(find.cellar) press('southland','Open') check('the hatch is shut',not Q.flag 'cellar' and said 'key')
    stand(find.scarecrow) press('southland','Search') check('the key of the scarecrow',Q.flag 'key')
    stand(find.cellar) press('southland','Open') check('the cellar',Q.flag 'cellar' and #G.mobs==3)
    -- The five stones sing a verse of 3, 4 and 5 notes.
    clean() h.x,h.y=Q.hall.x+.5,Q.hall.y+1.5 h.z=World.z(h.x,h.y)
    run(1.1) check('the stones sing',Q.song.on and #Q.song.list==3)
    local function wait() for _=1,600 do if Q.song.at==0 then return end G.update(1/30,0,0) clean() end error 'the song does not end' end
    wait()
    local wrong=Q.song.list[1]%5+1
    Q.stones[wrong].act.use(h,Q.stones[wrong]) check('a wrong note starts again',Q.song.bad==1 and #G.zones==1 and Q.song.at==1)
    for verse=1,3 do wait() check('verse '..verse,#Q.song.list==verse+2) local l=Q.song.list for i=1,#l do Q.stones[l[i]].act.use(h,Q.stones[l[i]]) end end
    check('the choir',Q.flag 'choir' and chest 'The gift of the stones')
    check('all secrets',Q.known()==12 and G.count('choirstone')+#G.bodies>0)
    -- A save keeps the tasks and the secrets.
    Q.flag('at_ranch') h.flags.southland_gate=2
    local text=M.pack()
    check('a save is a text',type(text)=='string' and #text>500)
    new() check('a new hero knows no secret',Q.known()==0)
    M.unpack(assert(M.parse(text))) h=G.hero
    check('a save keeps the secrets and the word',Q.known()==12 and Q.flag 'gate'==2 and G.count('nameday_lamp')==1)
    -- The beast of the last game does not block the same beast of the next one.
    local sal=Q.beasts[1]
    for try=1,2 do
      h=new() strong() Q.flag 'hunt' h.flags=h.flags or {} h.flags.southland_hunt=1
      go(sal.x+14,sal.y) h.x,h.y=sal.x+12,sal.y run(1.2)
      local n=0 for _,q in ipairs(G.mobs) do if q.beast==sal.key then n=n+1 end end check('the beast of game '..try,n==1,n)
    end
    -- A save from the time before the land has none of its fields.
    local s=M.parse(text) s.hero.flags,s.hero.found=nil,nil
    M.unpack(s) h=G.hero run(1)
    check('a save without the fields of the land',Q.known()==0 and #Q.tasks()==0 and h.hp>0)
  end

  -- No talk and no rumour leads to a secret thing.
  do
    local hints={'three times|bell','skull','beach|gorge','pool','cold lamp','four lamps','lantern|tree','green light','scarecrow','loose stone','cellar','five stones','same order','hut|bamboo'}
    local function quiet(who,text)
      local low=text:lower()
      for _,hint in ipairs(hints) do
        local all=true for word in hint:gmatch('[^|]+') do all=all and low:find(word,1,true) end
        check(who..' keeps the secret',not all,text)
      end
    end
    local own={talk={dust_folk=X.talk.dust_folk,reed_folk=X.talk.reed_folk},rumours={}}
    local n={#own.talk.dust_folk,#own.talk.reed_folk}
    Q.words(own)
    check('the towns have their talk',n[1]>5 and n[2]>5 and #own.rumours>8)
    for role,l in pairs(own.talk) do for _,s in ipairs(l) do quiet(role,s) end end
    for _,s in ipairs(own.rumours) do quiet('a rumour',s) end
  end

  -- Life in the land ------------------------------------------------------------------------------
  do
    h=new() strong() go(610,456)
    local m=G.spawn('cow',h.x+1.2,h.y,{}) m.side='prey'
    G.findFocus()
    check('a calm cow gives milk',G.focus and G.focus.kind=='southland_milk')
    M.do_.southland_milk(G.focus) for _=1,200 do run(.05) if G.count('milk')>0 then break end end
    check('one bucket of milk',G.count('milk')==1 and m.milked>G.time)
    G.findFocus() check('the cow needs a rest',not (G.focus and G.focus.kind=='southland_milk'))
    check('the eel lives in the mire',X.fish[id+2]=='eel')
    for _,name in ipairs{'cotton','turnip','milk','turnip_stew','eel','smoked_eel','hill_tea'} do check('the item '..name,X.items[name]) end
    G.give('hill_tea',1) h.hp=10 X.items.hill_tea.use(G.item('hill_tea'),h) check('the tea mends',h.hp>10 and G.count('hill_tea')==0 and h.boost.stat=='regen')
    -- The bite of a viper can kill a hero who walks. The shade walks on.
    h=new() strong() go(600,332) h.hp,h.poison,h.poisonT,h.poisonN=1,9,5,.99
    for _=1,10 do G.update(1/30,.7,.7) end
    check('a poisoned hero dies on his feet',h.shade and h.stun==0 and h.root==0)
    -- The hero finds the named places and both towns.
    h=new() strong()
    for _,q in ipairs(P.southland) do go(q.x,q.y) run(.6) check('the hero finds '..q.name,Q.flag('at_'..q.key) or q.key=='medusa_isle',h.x..','..h.y) end
    go(dust.x,dust.y) G.visit() go(reed.x,reed.y) G.visit() check('both towns are known',h.towns[town.Dustwall] and h.towns[town.Reedholm])
    -- An inn, a healer, a bank and a stable work in the new towns.
    for _,q in ipairs{{'Pell Garrick','inn'},{'Nima Dorn','heal'},{'Orsen Pike','bank'},{'Juno Marr','stable'},{'Sella Voss','tailor'},{'Brannoc Hale','smith'},{'Vey Ashlock','mage'},{'Ysolde Marsh','inn'},{'Tobin Lark','bank'},{'Maeve Sallow','herbs'},{'Ilka Heron','bow'},{'Big Osric','cook'},{'Dorrek Umber','boat'},{'Osme Tarn','tea'}} do
      talk(q[1]) check(q[1]..' does the work of the shop',opened==q[2] or arg and arg.role==q[2],tostring(opened)..' '..tostring(arg and arg.role))
    end
  end
  -- The bosses ----------------------------------------------------------------------------------------
  do
    for _,id in ipairs{'bell_warden','red_tolly'} do
      local c=X.creatures[id]
      check(id..' is a boss with a home',c.boss and c.boss.days==3 and c.boss.title and #c.deeds>=4)
    end
    h=new() strong()
    local m=lair('bell_warden')
    h.max,h.hp=1e6,1e6
    m.target,m.alert=h,60
    local seen,rings,most={},0,0
    local hx,hy=h.x,h.y
    for t=1,120*30 do
      -- The hero steps away and comes back, so that each deed gets its distance.
      if t%240==0 then local k=t%480==0 and 0 or 6 h.x,h.y=G.place(m.x+(hx>m.x and k or -k),m.y+1) end
      G.update(1/30,0,0) M.update(1/30) h.hp=1e6 m.hp=m.max*.6
      if m.deed and m.deed.row then seen[m.deed.row.id]=true end
      local n=0 for _,z in ipairs(G.zones) do if z.form=='ring' then n=n+1 end end rings=max(rings,n) most=max(most,#G.mobs)
    end
    check('the Bellwarden uses each deed',seen.toll and seen.peal and seen.watch and seen.tide,(function() local l={} for k in pairs(seen) do l[#l+1]=k end return table.concat(l,' ') end)())
    check('the sound runs outward in rings',rings>=2,rings)
    check('the watch is small',most<=9,most)
  end
  -- The large pictures -----------------------------------------------------------------------------------
  do
    local ids={} for _,name in require('atlas').data:gmatch('(@?)(%S+) %d+ %d+ %d+ %d+ %-?%d+ %-?%d+\n') do ids[name]=true end
    local columns=require('more.southland').columns
    for _,q in ipairs(P.props) do local b=B[q.s] check('a large picture '..q.s,b) local depth=columns(b) for k=1,b.w/16 do check('a depth for each column',depth[k] and depth[k]>=b.foot[1]+b.foot[2]-b.foot[4]) end end
    -- The art script leaves out the empty columns at the sides, so the rest is one run without a gap.
    for name,b in pairs(B) do
      local runs,n,last=0,0,false
      for k=1,b.w/16 do local here=ids[name..'_'..k..(b.frames and '_1' or '')] or false if here then n=n+1 if not last then runs=runs+1 end end last=here end
      check('the columns of '..name,runs==1 and n>=3,runs..' '..n)
    end
  end
  clean()
end
