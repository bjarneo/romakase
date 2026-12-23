-- The speed of the rules: the numbers of crowd.lua and ways.lua give the same fight as a plain loop over the tables, the trial fight
-- leaves nothing behind, and a real fight leaves little garbage.
return function(kit)
  local G,M,X,D,P,World,check,strong,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.strong,kit.clean
  local ffi=require 'ffi'
  local Crowd,Ways,Warm=require 'crowd',require 'ways',require 'warm'
  local rnd,floor,min,max,abs,sqrt,cos,sin=math.random,math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin
  local hostile,threat=G.kit.hostile,G.kit.threat
  local h=kit.new() strong()
  local step=1/60

  -- One layout ---------------------------------------------------------------------
  do
    local names={}
    for _,list in ipairs(Crowd.fields) do for name in list:gmatch '%S+' do check('one name of a field',not names[name],name) names[name]=true end end
    names={}
    for _,list in ipairs(Crowd.traits) do for name in list:gmatch '%S+' do check('one name of a trait',not names[name],name) names[name]=true end end
    local m=Crowd.body{x=3,name='A',later=5}
    check('a body keeps its fields',m.x==3 and m.name=='A' and m.later==5 and m.y==nil)
    check('each body is a table of its own',Crowd.body{x=4}~=m and m.x==3)
  end

  -- The numbers of the bodies ----------------------------------------------------------
  -- These loops are the rules in their plain form. The module must give the same result to the last bit.
  local function nearest(m,r,best,t)
    for _,q in ipairs(G.mobs) do
      if q~=m then
        local a,b=G.touch(q,m.x,m.y)
        a,b=m.x-a,m.y-b
        local d=sqrt(a*a+b*b)
        if d<=r and d<best and hostile(m,q) and not (q.def.shy and not q.target and not m.pet) then best,t=d,q end
      end
    end
    return best,t
  end
  local function apart(m,dx,dy)
    local length=sqrt(dx*dx+dy*dy)
    for _,q in ipairs(G.mobs) do if q~=m and not q.dead then
      local ax,ay=m.x-q.x,m.y-q.y
      local s=ax*ax+ay*ay
      if (m.wide or 0)+(q.wide or 0)==0 then if s<.7 and s>.0001 then local k=.55/s dx,dy=dx+ax*k,dy+ay*k end
      elseif m.r<=q.r and length>0 then
        local room=m.r+q.r+.3
        if s<room*room and s>.0001 then local d=sqrt(s) local k=3*length*(1-d/room)/d dx,dy=dx+ax*k,dy+ay*k end
      end
    end end
    return dx,dy
  end
  local function hit(s)
    for _,m in ipairs(G.mobs) do
      local x,y,r,link=G.touch(m,s.x,s.y)
      if (x-s.x)^2+(y-s.y)^2<(r+.28)^2 then
        if not s.friend then if hostile(s.source,m) then return m,link end
        elseif not m.dead and m~=s.passed and not m.pet and m.side~='ally' and (threat(m) or m==s.target) then return m,link end
      end
    end
  end
  local function crowd(n,wide)
    clean() G.travel(238,212,true) clean()
    local ids={'orc','skeleton','wolf','ogre','troll','dragon','deer','slime','drake','spider','bat','ettin'}
    for i=1,n do
      local m=G.spawn(ids[i%#ids+1],h.x+(rnd()-.5)*wide,h.y+(rnd()-.5)*wide)
      if i%7==0 then m.side,m.fighter='ally',true end
      if i%11==0 then m.dead=true end
    end
  end
  -- The last crowd needs larger arrays than the others.
  for round=1,13 do
    crowd(round<13 and round*7 or 300,round<13 and 5+round or 30)
    local good,far=0,0
    for _,m in ipairs(G.mobs) do
      local r=2+rnd()*8
      local a,b=nearest(m,r,1e9)
      local c,d=Crowd.nearest(m,r,1e9)
      if a==c and b==d then good=good+1 end
      -- A body that already has a target only wants a closer one.
      a,b=nearest(m,r,2.5,h) c,d=Crowd.nearest(m,r,2.5,h)
      if a==c and b==d then good=good+1 end
      local u,v=rnd()*2-1,rnd()*2-1
      a,b=apart(m,u,v) c,d=Crowd.apart(m,u,v)
      if a==c and b==d then good=good+1 end
      if a~=u then far=far+1 end
      local s={x=m.x+rnd()-.5,y=m.y+rnd()-.5,source=m,friend=rnd()<.5}
      a,b=hit(s) c,d=Crowd.hit(s)
      if a==c and b==d then good=good+1 end
    end
    check('the numbers of a crowd give the plain result',good==#G.mobs*4,good..' of '..#G.mobs*4)
    check('a dense crowd spreads out',round<3 or far>0)
  end
  -- The place of a wyrm is only its head. A blow and a shot also find the links far behind it.
  do
    local good,all,struck,close=0,0,0,0
    for round=1,6 do
      crowd(20,8)
      local m=G.spawn('rime_wyrm',h.x+6,h.y) m.side=round%2==0 and 'ally' or m.side m.fighter=round%2==0
      G.wyrm.follow(m,step)
      for k=1,120 do
        local i=rnd(0,16)*3
        local x,y=m.links[i]+rnd()-.5,m.links[i+1]+rnd()-.5
        local source=G.mobs[rnd(#G.mobs)]
        local s={x=x,y=y,source=source,friend=rnd()<.5}
        local a,b=hit(s) local c,d=Crowd.hit(s)
        all=all+2 if a==c and b==d then good=good+1 end
        if a==m and b and b>3 then struck=struck+1 end
        source.x,source.y=x,y
        a,b=nearest(source,3,1e9) c,d=Crowd.nearest(source,3,1e9)
        if a==c and b==d then good=good+1 end
        if b==m and (m.x-x)^2+(m.y-y)^2>9 then close=close+1 end
      end
    end
    check('the numbers find the links of a wyrm',good==all,good..' of '..all) check('a shot meets the links behind the head',struck>0 and close>0,struck..' '..close)
  end
  -- A large body pushes each smaller one in its circle, in the order of the list, and nobody else.
  do
    local m
    local plain,pushed={},{}
    -- The places of the bodies come from chance, so in one crowd nobody can stand beside the large one.
    for _=1,20 do
      crowd(40,6) m=nil
      for _,q in ipairs(G.mobs) do if not q.dead and (not m or q.r>m.r) then m=q end end
      for _,q in ipairs(G.mobs) do
        if q~=m and not q.dead and q.r<m.r and (q.lift or 0)<=0 and not q.air and not q.jump and (q.x-m.x)^2+(q.y-m.y)^2<(m.r+(q.r or .26))^2 then plain[#plain+1]=q end
      end
      if #plain>0 then break end
    end
    Crowd.shove(m,function(a,q) if (q.x-m.x)^2+(q.y-m.y)^2<(m.r+(q.r or .26))^2 then pushed[#pushed+1]=q end end,4,step)
    local same=#plain==#pushed
    for i=1,#plain do same=same and plain[i]==pushed[i] end
    check('a large body pushes the bodies in its circle',#plain>0 and same,#plain..' and '..#pushed)
  end
  -- In a frame, a body that moves or appears counts at once.
  do
    crowd(3,4) clean()
    local a=G.spawn('orc',h.x+2,h.y) local b=G.spawn('skeleton',h.x+9,h.y)
    a.side,a.fighter='ally',true
    local seen
    local update=G.updateMob
    G.updateMob=function(m)
      if m==a then a.x=h.x+8.2 G.spawn('skeleton',a.x+.4,h.y).name='late'
      else local _,t=Crowd.nearest(a,3,1e9) seen=t end
    end
    Crowd.step(step) Crowd.rest()
    G.updateMob=update
    check('a new body counts in the same frame',seen and seen.name=='late',seen and seen.name)
    check('a new body waits for its first turn',#G.mobs==3)
    a.dead=true G.updateMob=function() end Crowd.step(step) Crowd.rest() G.updateMob=update
    check('a dead body leaves the list',#G.mobs==2 and G.mobs[1]==b)
    -- One body goes and another one comes in the same turn, so the list keeps its length.
    clean() a=G.spawn('orc',h.x+2,h.y) G.spawn('skeleton',h.x+9,h.y) G.spawn('skeleton',h.x-9,h.y)
    a.side,a.fighter='ally',true
    G.updateMob=function(m) if m==a then
      Crowd.nearest(a,3,1e9)
      table.remove(G.mobs,2) G.spawn('skeleton',a.x+.5,h.y).name='new'
      local _,t=Crowd.nearest(a,3,1e9) seen=t
    end end
    Crowd.step(step) Crowd.rest() G.updateMob=update
    check('a body that leaves the list moves the numbers of the others',seen and seen.name=='new',seen and seen.name)
    -- A ship moves the marks and the friends on its deck without Marks.cover.
    clean()
    local foe,friend=G.spawn('ogre',h.x+6,h.y),G.spawn('wolf',h.x-4,h.y,{side='ally',fighter=true})
    local q=G.mark('circle',h.x+1,h.y,{r=1.5,time=3,source=foe,dmg=1})
    G.heed(friend,step) check('a friend far from a mark stays',not q.minds)
    q.x,q.y,friend.x,friend.y=q.x+9,q.y+2,q.x+9,q.y+2
    G.time=G.time+step G.heed(friend,step)
    check('a friend sees a mark that a ship carries',q.minds and q.minds[friend]~=nil)
    clean()
  end

  -- The clear places and the way to the hero -------------------------------------------------
  do
    local free=World.free
    local function clear(x,y,r,boat,force)
      if r<.5 then return free(x-r,y-r,boat,force) and free(x+r,y-r,boat,force) and free(x-r,y+r,boat,force) and free(x+r,y+r,boat,force) end
      for j=floor(y-r),floor(y+r) do for i=floor(x-r),floor(x+r) do
        local u,v=max(i-x,x-i-1,0),max(j-y,y-j-1,0)
        if u*u+v*v<r*r and not free(i,j,boat,force) then return false end
      end end
      return true
    end
    local good,n,open=0,0,0
    local spots={{262,266},{152,360},{238,212},{32,392},{1.4,1.4},{D.W-1.6,D.H-1.6},{P.dungeons[1].levels[1].ux,P.dungeons[1].levels[1].uy}}
    for _,p in ipairs(spots) do for _=1,600 do
      local x,y=p[1]+(rnd()-.5)*20,p[2]+(rnd()-.5)*20
      local r,boat,force=({.26,.3,.34,.6,.9,1.4})[rnd(6)],rnd()<.2,rnd()<.3
      if r<.5 then force=nil end
      local a,b=clear(x,y,r,boat,force) and true or false,World.clear(x,y,r,boat,force) and true or false
      n=n+1 if a==b then good=good+1 end if a then open=open+1 end
    end end
    check('a clear place is clear in the plain form too',good==n and open>200 and open<n-200,good..' of '..n..', '..open..' open')

    -- The plain search goes from tile to tile. The field of ways.lua must have the same number on each tile.
    local FR,FN,field=Ways.FR,Ways.FN,Ways.field
    local block=World.block
    local function plain(cx,cy,reach)
      local steps,list,a={},{{cx,cy}},1
      steps[cy*D.W+cx]=0
      while list[a] do
        local x,y=list[a][1],list[a][2] a=a+1
        for k=0,3 do
          local u,v=x+(k==0 and 1 or k==1 and -1 or 0),y+(k==2 and 1 or k==3 and -1 or 0)
          local i=v*D.W+u
          if abs(u-cx)<=reach and abs(v-cy)<=reach and u>0 and v>0 and u<D.W and v<D.H and not steps[i] and block[i]==0 then steps[i]=steps[y*D.W+x]+1 list[#list+1]={u,v} end
        end
      end
      return steps,#list
    end
    local most=0
    for _,p in ipairs(spots) do for _,reach in ipairs{15,FR} do
      local cx,cy=floor(p[1]),floor(p[2])
      Ways.flood(cx,cy,reach)
      local steps,count=plain(cx,cy,reach)
      local wrong=0
      for y=0,FN-1 do for x=0,FN-1 do
        local u,v=cx-FR+x,cy-FR+y
        if field[y*FN+x]~=(u>=0 and u<D.W and v>=0 and steps[v*D.W+u] or -1) then wrong=wrong+1 end
      end end
      check('the way to the hero at '..cx..','..cy,wrong==0,wrong) most=max(most,count)
    end end
    check('a field of a town covers its streets',most>1500,most)
  end

  -- The trial fight ---------------------------------------------------------------------
  do
    local old=love
    love={timer={getTime=os.clock}}
    -- A sum of the map, of the spawns and of the people.
    local function state()
      local s=0
      for _,name in ipairs{'thing','block','shade','build','floor'} do local l=World[name] for i=0,D.W*D.H-1 do s=(s*31+l[i])%2147483647 end end
      local n=0
      for _,p in ipairs(P.spawns) do if p.alive or p.ready then n=n+1 end end
      for _,p in ipairs(P.people) do if p.back then n=n+1 end end
      local lamps=0
      for _,l in pairs(World.lights) do for _,q in ipairs(l) do lamps=lamps+q.x*q.y end end
      return s..' '..n..' '..lamps
    end
    -- The title has no hero.
    clean() G.reset() G.bind(nil) G.hero=nil
    for _,p in ipairs(P.spawns) do p.alive,p.ready=nil,nil end
    for _,p in ipairs(P.people) do p.back=nil end
    World.timed={}
    -- The rules get their sounds and windows one time, when the game starts. The trial must bring them back.
    local sounds,sound,open,near=0,G.sound,G.open,G.near
    local function loud() sounds=sounds+1 end
    G.sound,G.open,G.near=loud,function() loud() end,function() loud() end
    local before,sum={},state()
    for k,v in pairs(G) do before[k]=v end
    -- Count the frames of each part in which the hero lives, and the frames in the saddle.
    local update,lives,rides,frames=G.update,0,0,0
    G.update=function(dt,x,y) update(dt,x,y) frames=frames+1 if G.hero.hp>0 and not G.hero.shade then lives=lives+1 end if G.hero.mount then rides=rides+1 end end
    before.update=G.update
    local steps,middle=0,true
    while Warm.step(.02) do
      steps=steps+1
      -- A real game can start after each step, so the sounds and the windows are there between two steps too.
      for _,k in ipairs{'sound','open','near','die','update'} do middle=middle and G[k]==before[k] end
      middle=middle and G.hero==nil
    end
    G.update=update before.update=update
    check('the trial fight has no mistake',not Warm.why,Warm.why)
    check('the trial fight takes many steps',steps>0)
    check('the trial fight makes no sound',sounds==0,sounds)
    -- A rule can bring his health down to its normal limit, so a blow can stop him for one frame.
    check('the hero lives in the whole trial fight',frames>3000 and lives>=frames*.99,lives..' of '..frames)
    check('the hero rides in the trial fight',rides>60 or not G.toSteed,rides)
    check('the sounds and the windows are there between two steps',middle)
    local other={} for k,v in pairs(before) do if type(v)=='function' and G[k]~=v then other[#other+1]=k end end
    check('the trial fight brings each function back',#other==0,table.concat(other,' '))
    check('the trial fight keeps the map, the spawns and the people',state()==sum)
    check('the trial fight ends without trees that grow again',next(World.timed)==nil)
    -- The fields that G.reset makes again are new tables, and all others stay.
    local gone,new={},{}
    for k in pairs(before) do if G[k]==nil then gone[#gone+1]=k end end
    for k in pairs(G) do if before[k]==nil then new[#new+1]=k end end
    check('the trial fight leaves the fields of the game',#gone==0 and #new==0,table.concat(gone,' ')..' / '..table.concat(new,' '))
    check('the trial fight leaves no body',#G.mobs==0 and #G.shots==0 and #G.zones==0 and G.hero==before.hero)
    check('the trial fight comes once',not Warm.step(.05))
    G.sound,G.open,G.near,love=sound,open,near,old
    h=kit.new() strong()
  end

  -- The garbage of a fight ----------------------------------------------------------------
  do
    clean() G.travel(262,266,true) clean() G.clock=23*60
    local n=0
    for _,q in ipairs{{'orc',12},{'orc_shaman',4},{'orc_archer',8},{'troll',4},{'ogre',4}} do for _=1,q[2] do
      n=n+1
      local x,y=G.place(h.x+cos(n*2.4)*(1.4+.95*sqrt(n)),h.y+sin(n*2.4)*(1.4+.95*sqrt(n)))
      G.spawn(q[1],x,y,{alert=1e9,target=h,hp=1e6,max=1e6})
    end end
    collectgarbage() collectgarbage() collectgarbage 'stop'
    local bytes={}
    for i=1,2400 do
      h.hp,h.stam,G.raidT,G.nightT=h.max,h.maxStam,1e9,1e9
      if i%42==0 then G.attack() end
      local a=collectgarbage 'count'
      G.update(step,0,0) M.update(step)
      if i>1200 then bytes[#bytes+1]=(collectgarbage 'count'-a)*1024 end
    end
    collectgarbage 'restart' collectgarbage()
    table.sort(bytes)
    -- The rules, the scene and the interface have 4 KB together for each frame.
    check('the garbage of the rules in a raid',not jit.status() or bytes[600]<2048,bytes[600])
    print(('the rules of a raid with %d creatures leave %d bytes in a frame, and %d in 9 of 10 frames'):format(n,bytes[600],bytes[1080]))
  end
end
