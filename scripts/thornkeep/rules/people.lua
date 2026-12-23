-- The movements of a person, with many kinds of gear, on foot and on a horse.
return function(kit)
  local G,check,run,strong,clean,shapes,rest=kit.G,kit.check,kit.run,kit.strong,kit.clean,kit.shapes,kit.rest
  local models,motion,hero,rig=require 'models',require 'motion',require 'hero',require 'rig'
  -- h is the hero of the test. new starts a new game with another one.
  local h
  local function new(calling) h=kit.new(calling) return h end
  new() strong()
  local human,N=models.human,rig.N
  local CHEST,HEAD,FOOT,HAND,TOOL,TRAIL=3,4,10,16,18,110
  -- The time of each movement and the moment of its blow.
  local times={flinch={.3},roar={1.1},heavy={1.3,.8},sweep={1.2,.7},stomp={1.1,.6},throw={1.1,.6},raise={1.4,.4},leap={1.5,.9},cast={1.4,.9},breath={1.6,.6},charge={1},kneel={1.7},sit={2},drink={1.1},cheer={1.8},whistle={1.2},look={2.6},shift={3.2},scratch={2.2},fold={4.4},mount={.45},dismount={.35},thrown={.9},wing={1.2,.55},takeoff={1},land={1},dive={1.1,.6},shake={1.3}}
  local function gear(t,mount)
    local g={} for slot,id in pairs(t) do g[slot]=G.item(id,1) end
    return models.look('human',hero.options({style={skin=1,cut=2,hair=3,shirt=2},gear=g},mount))
  end
  local sets={{},{weapon='broadsword',shield='kite',body='plate',cloak='cloak'},{weapon='greataxe',body='plate',cloak='cloak'},{weapon='staff',body='robe',head='hat'},{weapon='spear',shield='buckler',body='robe'},{weapon='longbow',body='leather'},{weapon='dagger'},{weapon='mace'}}
  -- Hair shows below each hat that leaves a part of the head free. Long hair falls out of a hood and of a helm with a free neck.
  -- short and long tell whether such hair shows.
  for h,want in pairs{none={true,true},crown={true,true},circlet={true,true},cap={true,true},hat={true,true},brim={true,true},helm={false,true},dragon={false,true},hood={false,true},great={false,false}} do
    local function count(hair,long) return models.look('human',{hair=hair,long=long,helm=h~='none' and h or nil}).shapes end
    local bare,short,long=count(),count(0x6a3a1e),count(0x6a3a1e,true)
    check('hair and the hat '..h,(short>bare)==want[1] and (long>bare)==want[2] and (long~=short or not want[2]),bare..' '..short..' '..long)
  end
  local isolde=G.look('warden').o check('the Warden is a woman with long hair',not isolde.beard and isolde.long and isolde.helm=='circlet' and isolde.chest and isolde.pauldron)
  local people={} for _,name in ipairs{'orc','skeleton','ogre','daemon','farmer'} do people[#people+1]={name,G.look(name)} end
  for i,t in ipairs(sets) do people[#people+1]={'hero '..i,gear(t)} people[#people+1]={'rider '..i,gear(t,1)} end
  people[#people+1]={'warden',G.look('warden')}
  -- A point of a node in pixels of the model, measured from the ground or from the seat. q can name another node for the axes.
  local function at(n,x,y,z,q)
    n,y,z,q=n*12,y or 0,z or 0,N+(q or 0)*12
    local a,b,c=N[n]*x+N[n+1]*y+N[n+2]*z+N[n+3]-q[3],N[n+4]*x+N[n+5]*y+N[n+6]*z+N[n+7]-q[7],N[n+8]*x+N[n+9]*y+N[n+10]*z+N[n+11]-q[11]
    local k=q[0]*q[0]+q[4]*q[4]+q[8]*q[8]
    return (q[0]*a+q[4]*b+q[8]*c)/k,(q[1]*a+q[5]*b+q[9]*c)/k,(q[2]*a+q[6]*b+q[10]*c)/k
  end
  local function gap(n,x,m,y) local a,b,c=at(n,x) local d,e,f=at(m,y) return math.sqrt((a-d)^2+(b-e)^2+(c-f)^2) end
  -- Draw a pose. Tell whether it stays inside the limits of a picture.
  local function draw(look,pose,angle)
    local n=models.trace(look,angle,pose,shapes,0)
    local x0,y0,x1,y1=rig.bounds()
    local deep=0
    for i=0,n-1 do local p=shapes[i] if p.a<32 then deep=math.max(deep,math.abs(p.az)+p.aw,math.abs(p.bz)+p.bw) end end
    -- A look does not count the 5 shapes of the mouth, the stone and the flask.
    return n<=look.shapes+5 and x1-x0<=1024 and y1-y0<=512 and deep<250,n
  end
  -- The places that make the outline of a person, and the longest way that one of them is from its last place.
  local marks={{CHEST,0},{HEAD,5},{HAND,0},{HAND+1,0},{FOOT,0},{FOOT+1,0},{TOOL,12}}
  local function outline(look) local l={} for i,q in ipairs(marks) do if q[1]~=TOOL or look.o.weapon then l[i]={at(q[1],q[2])} end end return l end
  local function way(a,b) local d=0 for i=1,#a do d=math.max(d,math.sqrt((a[i][1]-b[i][1])^2+(a[i][2]-b[i][2])^2+(a[i][3]-b[i][3])^2)) end return d end
  check('the movements of a person',#human.acts>=16 and #human.acts<=23)
  for _,q in ipairs(people) do
    local name,look=q[1],q[2]
    -- A person with wings has 5 movements of the wings in place of 5 others.
    for i=1,look.acts.own do
      local act=look.acts[i]
      local t,what=times[act] or {1},act..' of '..name
      -- A movement without weight is the normal pose. A pose needs no field that only the new movements use.
      local pose=rest()
      local _,n=draw(look,pose,.7)
      local base,first=outline(look),{}
      -- A rider has his feet in the stirrups, which follow the full turn of the back. On the way into the saddle and over its side, the
      -- feet leave their places.
      local function stirrup(f) return at(FOOT+f,0,0,0,models.kit.SADDLE) end
      local moves=act=='mount' or act=='dismount' or act=='thrown'
      local seat={{0,0,0},{0,0,0}}
      if look.mount then seat={{stirrup(0)},{stirrup(1)}} end
      for i=0,n-1 do local p=shapes[i] first[i]={p.ax,p.ay,p.az,p.bx,p.by,p.bz} end
      pose.act,pose.u,pose.k=act,.4,0
      local _,m=draw(look,pose,.7)
      local same=n==m
      for i=0,n-1 do local p=shapes[i] for j,v in ipairs{p.ax,p.ay,p.az,p.bx,p.by,p.bz} do same=same and math.abs(v-first[i][j])<.01 end end
      check('the start of '..what,same)
      -- It changes the outline and stays inside the limits. The feet stand on the ground or in the stirrups.
      local e={x=0,y=0,fx=1,fy=0,hero=true,def={time=1},poseId=act,poseT=t[1],pose=t[1],poseAt=t[2]}
      local most,low,slide,fit,last=0,9,0,true,nil
      motion.update(e,look,0)
      for i=1,math.floor(t[1]*30) do
        e.pose=math.max(0,e.pose-1/30)
        local u=(i/30-.35)/.55
        e.hop=act=='leap' and u>0 and u<1 and 80*u*(1-u) or nil
        local a=motion.update(e,look,i/30)
        fit=draw(look,a.pose,i%8*math.pi/4) and draw(look,a.pose,.7) and fit
        local now=outline(look)
        most=math.max(most,way(now,base))
        for f=5,6 do
          if look.mount then local x,y,z=stirrup(f-5) local q=seat[f-4] slide=math.max(slide,math.abs(x-q[1])+math.abs(y-q[2])+math.abs(z-q[3])) end
          low=math.min(low,now[f][3])
          if last and not look.mount and math.max(now[f][3],last[f][3])<2.2 then slide=math.max(slide,math.sqrt((now[f][1]-last[f][1])^2+(now[f][2]-last[f][2])^2)) end
        end
        last=now
      end
      -- The rider sits still when only the mount moves.
      check(what..' shows',most>(act=='shift' and 1 or (act=='look' or act=='dismount') and 2 or 3.5) or look.acts.shared[act]==2,most)
      check(what..' stays inside the limits',fit)
      if act~='thrown' and not (moves and look.mount) then check('the feet in '..what,look.mount and slide<.3 or not look.mount and low>1.6 and slide<1.3,low..' '..slide) end
      e.pose=0 local a=motion.update(e,look,t[1]+.2) check('the end of '..what,not a.pose.act and a.pose.k==0)
    end
  end
  -- The wings open in a roar and beat down with a heavy blow. The numbers are the way between the tips and their height.
  do
    local look,p=people[4][2],rest()
    -- The first tip of each wing.
    local left,right=149,160
    local function wings() draw(look,p,.7) local _,a,h=at(left,0) local _,b=at(right,0) return a-b,h end
    local wide,high=wings()
    p.act,p.k,p.u='roar',1,.5 local w,h=wings() check('the wings open in a roar',w>wide and h>high+6,w..' '..h)
    p.act,p.free,p.u='heavy',true,.45 w,h=wings() check('the wings rise before a heavy blow',w>wide and h>high+6,w..' '..h)
    p.u=.62 local _,down=wings() check('the wings beat down with a heavy blow',down<h-15,down..' '..h)
  end
  -- A pose that stays: a person who kneels or sits is low. In the air, the legs come together.
  for _,name in ipairs{'kneel','sit'} do
    for _,q in ipairs{people[1],people[5],people[6],people[8]} do
      local look,e=q[2],{x=0,y=0,fx=1,fy=0,def={time=1}}
      draw(look,motion.update(e,look,0).pose,0) local _,_,high=at(HEAD,0)
      e.hold=name for i=1,40 do motion.update(e,look,i/30) end
      local p=e.figure.pose draw(look,p,0) local _,_,low=at(HEAD,0)
      check(q[1]..' stays in '..name,p.act==name and p.u==1 and p.k==1 and low<high-4,high-low)
    end
  end
  do
    local look,e=people[1][2],{x=0,y=0,fx=1,fy=0,def={time=1},poseId='leap',poseT=1.5,pose=1.5,poseAt=.9}
    local wide={}
    motion.update(e,look,0)
    for i=1,45 do e.pose=e.pose-1/30 e.hop=i>10 and i<27 and 20 or nil local p=motion.update(e,look,i/30).pose draw(look,p,0) local a,_,u=at(FOOT,0) local b,_,v=at(FOOT+1,0) wide[i]={math.abs(a-b),math.min(u,v),p.hop} end
    check('the legs in the air',wide[20][3]==1 and wide[20][1]<4 and wide[20][2]>4 and wide[30][3]==0 and wide[30][1]>5,table.concat(wide[20],' ')..' | '..table.concat(wide[30],' '))
  end
  -- The hero changes the form of the blow. The time of the contact stays the same, and the streak starts at the blade.
  for id,want in pairs{broadsword={1,2,3,1},mace={1,2,3,1},axe={1,2,3,1},dagger={1,2,3,1},greataxe={1,2,1},warhammer={1,2,1},staff={1,2,1},spear={1,2,1},longbow={1,1},none={1,2,3,1}} do
    new() strong() clean()
    h.gear={weapon=id~='none' and G.item(id,1) or nil} G.recalc() G.give('arrow',9)
    local look,now=hero.look(h),0
    check('the length of '..id..' for the streak',(look.o.tip~=nil)==(id~='none' and id~='longbow'))
    local shown={}
    for i,form in ipairs(want) do
      h.stam=h.maxStam
      G.attack() check('form '..i..' of '..id,h.form==form and h.swingAt==h.swingT*motion.contact,h.form)
      motion.update(h,look,now)
      local best=0
      while h.swingT do
        G.update(1/60,0,0) now=now+1/60
        local p=motion.update(h,look,now).pose
        if p.wind+p.hit+p.follow>0 then check('the pose has the form',p.form==form) end
        if p.wind>best then best=p.wind draw(look,p,.7) shown[i]=outline(look) end
        if p.trail>0 and look.o.tip then
          -- A spear and a dagger go straight forward in the first form, so they need no streak.
          draw(look,p,.7)
          local straight=form==1 and (id=='spear' or id=='dagger')
          local a,b,c=at(TRAIL+4,0) local d,e,f=at(TRAIL+5,0) local x,y,z=at(TOOL,look.o.tip)
          local far=math.min(gap(TRAIL,0,TOOL,look.o.tip),math.sqrt(((a+d)/2-x)^2+((b+e)/2-y)^2+((c+f)/2-z)^2))
          check('the streak of '..id..' '..form,straight or rig.Z[TRAIL]>0 and far<2,far)
        end
      end
    end
    for i=2,#want-1 do for j=1,i-1 do check('the rise of the forms of '..id,want[i]==want[j] or way(shown[i],shown[j])>6,way(shown[i],shown[j])) end end
    run(2) h.stam=h.maxStam G.attack() check('a pause starts with the first form of '..id,h.form==1)
    -- The large movements leave a streak too, and a throw does not.
    if look.o.tip then
      for _,act in ipairs{'heavy','sweep','leap','throw'} do
        local t=times[act]
        local e={x=0,y=0,fx=1,fy=0,hero=true,def={time=1},poseId=act,poseT=t[1],pose=t[1],poseAt=t[2]}
        local seen=0
        motion.update(e,look,0)
        for i=1,math.floor(t[1]*60) do
          e.pose=math.max(0,e.pose-1/60)
          local p=motion.update(e,look,i/60).pose
          if p.trail>0 and p.k==1 then draw(look,p,.7) if rig.Z[TRAIL]>0 then seen=seen+1 check('the streak of '..act..' with '..id,gap(TRAIL,0,TOOL,look.o.tip)<2,gap(TRAIL,0,TOOL,look.o.tip)) end end
        end
        check('streak in '..act..' with '..id,act=='throw' and seen==0 or act~='throw' and seen>5)
      end
    end
  end
  -- The weapon of a pack can have a new kind. Its blows change too.
  do
    local o,p,shown={weapon='mace'},rest(),{}
    local look=models.look('human',o) o.weapon='flail'
    for form=1,3 do p.wind,p.form=1,form draw(look,p,.7) shown[form]=outline(look) end
    check('the forms of a new kind of weapon',way(shown[1],shown[2])>6 and way(shown[1],shown[3])>4 and way(shown[2],shown[3])>6,way(shown[1],shown[2])..' '..way(shown[1],shown[3])..' '..way(shown[2],shown[3]))
  end
  -- Play a movement in 60 pictures for each second. see gets the time and the pose of each one.
  local function play(look,e,seconds,see)
    e.x,e.y,e.fx,e.fy=e.x or 0,0,1,0 e.def=e.def or {time=1}
    for i=1,math.floor(seconds*60+.5) do
      for _,q in ipairs{'pose','wind','swingT','swingAt'} do if e[q] then e[q]=e[q]-1/60 end end
      if e.pose and e.pose<0 then e.pose=0 end
      if e.wind and e.wind<=0 then e.wind=nil end
      e.clock=(e.clock or 0)+1/60
      local p=motion.update(e,look,e.clock).pose
      draw(look,p,.7) see(i/60,p)
    end
  end
  local function act(e,id,time,blow) e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,blow end
  -- A stone and a spear stay in the hand until the blow, and the next spear is there at the end.
  local ROCK=142
  local function size(n) n=n*12 return math.sqrt((N[n]^2+N[n+4]^2+N[n+8]^2)/(N[0]^2+N[4]^2+N[8]^2)) end
  for _,at_ in ipairs{.3,.6,1} do
    local e,big={},0
    act(e,'throw',at_+.5,at_)
    play(people[1][2],e,at_+.5,function(t,p)
      if t>.12 and t<at_-.03 then big=math.max(big,size(ROCK)) check('the stone keeps its size',rig.Z[ROCK]==1 and size(ROCK)>big*.99 and big>1.5,size(ROCK)) end
      if t>at_+.05 then check('the stone is gone',rig.Z[ROCK]==0 or size(ROCK)<.1) end
    end)
    e={} act(e,'throw',at_+.5,at_)
    play(gear{weapon='spear'},e,at_+.5,function(t,p)
      if t<at_-.03 then check('the spear is in the hand',rig.Z[TOOL]>.99,rig.Z[TOOL]) elseif t>at_+.04 and t<at_+.25 then check('the spear is gone',rig.Z[TOOL]<.1,t..' '..rig.Z[TOOL]) end
    end)
    check('the next spear',rig.Z[TOOL]>.9,rig.Z[TOOL])
  end
  -- The mouth, the stone and the flask show only in their movements. The ettin has two mouths.
  for name,most in pairs{farmer={roar=1,throw=3,drink=2},orc={roar=1,throw=3,drink=2},skeleton={roar=1,throw=3,drink=2},ettin={roar=2}} do
    local look=G.look(name)
    local _,still=draw(look,rest(),.7)
    check('the shapes of '..name,still<=look.shapes,still)
    for id,extra in pairs(most) do
      local e,n={},0 act(e,id,1.2,id=='throw' and .7 or nil)
      play(look,e,1,function(_,p) n=math.max(n,(select(2,draw(look,p,.7)))) end)
      check(name..' shows more in a '..id,n==still+extra,n-still)
    end
  end
  -- A sweep without a weapon reaches far to both sides.
  for _,q in ipairs{people[5],people[6]} do
    local e,right,left={},0,0 act(e,'sweep',1.2,.7)
    play(q[2],e,1.2,function() local _,a=at(HAND+1,0) local _,b=at(HAND,0) right,left=math.max(right,-a),math.max(left,b) end)
    check('the empty hands of '..q[1],right>11 and left>11,right..' '..left)
  end
  -- One movement passes into the next one without a jump, also over a light swing and when it starts again.
  do
    local orc,sword=people[1][2],gear{weapon='broadsword'}
    local function smooth(name,look,e,first,change,most)
      local last,far,low,from=nil,0,99,nil
      local function see()
        local a={at(HEAD,0)}
        if last then far=math.max(far,math.sqrt((a[1]-last[1])^2+(a[2]-last[2])^2+(a[3]-last[3])^2)) end
        last,low=a,math.min(low,a[3])
      end
      play(look,e,first,see) from=last[3] change(e) far,low=0,99 play(look,e,.3,see)
      check(name,far<most,far)
      return from-low
    end
    smooth('from a swing to a heavy blow',orc,{def={time=1.2},wind=1.2*motion.wind},.4,function(e) act(e,'heavy',1.3,.8) end,6)
    local down=smooth('a heavy blow after a light blow',sword,{hero=true,swingT=.7,swingAt=.7*motion.contact,form=1},.2,function(e) act(e,'heavy',1.3) end,4)
    check('a heavy blow starts with the rise',down<1,down)
    smooth('a heavy blow after one without a moment',orc,{poseId='heavy',poseT=1.3,pose=1.3},.9,function(e) act(e,'heavy',1.3,.8) end,6)
    smooth('a roar that starts again',orc,{poseId='roar',poseT=1.1,pose=1.1},.6,function(e) act(e,'roar',1.1) end,4)
    smooth('a person who sits down again',sword,{hero=true,poseId='sit',poseT=2,pose=2},.9,function(e) act(e,'sit',2) end,4)
    -- A new action shows as soon as the last blow has landed.
    local e={hero=true,swingT=.8,swingAt=.8*motion.contact,form=2}
    play(sword,e,.3,function() end) act(e,'sweep',1.2,.7) play(sword,e,.4,function() end)
    check('the rise of a movement after a blow',e.figure.pose.wind>.9 and e.figure.pose.form==1 and e.figure.pose.k==1,e.figure.pose.wind)
  end
end
