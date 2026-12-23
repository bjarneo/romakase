-- The list of the keeper, the end of the trial, and the clock of the trial on the screen.
return function(U,kit,P)
  local G,X,World=require 'game',require 'data',require 'world'
  local A=P.air
  local make=U.make
  local color,width,text,wrap,panel,hint=kit.color,kit.width,kit.text,kit.wrap,kit.panel,kit.hint
  local g=love and love.graphics
  local floor,min,max,abs,sin=math.floor,math.min,math.max,math.abs,math.sin
  local gold,white,dim,green,red='ffdb87','fff3ce','a8977c','aade78','ff6a7a'

  make.wings_roost=function(m)
    local w={title='The Roost',width=380,height=190,split=.5}
    w.status=function() return G.hero.gold..' gold' end
    w.rows=function()
      local h=G.hero
      local f=h.flags
      local l={}
      local best=f.wings_best and {('Your best time is %.1f seconds.'):format(f.wings_best),green} or nil
      l[1]={text='Fly the trial',right='Free',rc=green,id='trial',lines={{'The Twelve Rings',white},{('Fly through twelve rings around Rowanmere in %d seconds. The clock starts at the first ring.'):format(A.LIMIT)},{'She lends you a gryphon.'},
        f.wings_ring and {'You have her ring.',green} or {('Her own time is %d seconds. A faster hero wins a prize.'):format(A.OWN),gold},best}}
      local own=h.steeds.gryphon
      l[2]={text=own and 'You have a gryphon' or 'Buy a gryphon',right=not own and ''..A.PRICE or nil,rc=h.gold>=A.PRICE and gold or red,c=(own or not f.wings_trial) and dim or nil,id='buy',lines={{'A gryphon',white},
        own and {'It is yours. Feed it well.'} or not f.wings_trial and {'She sells no gryphon to a hero who falls off. Pass the trial first.',red} or {'It carries you over walls, over water and over most of your problems.'},
        {G.key('r2')..' takes off and lands. '..G.key('b')..' gives a burst. '..G.key('a')..' strikes with the claws. '..G.key('l2')..' ends the ride.'}}}
      for _,q in ipairs(A.caves()) do
        l[#l+1]={text=q.name,right=''..q.cost,rc=h.gold>=q.cost and gold or red,c=q.why and dim or nil,id='cave',cave=q,lines={{q.name,white},{'Hild sends you to the door of this cave. The gryphon does not wait for you.'},q.why and {q.why,red} or nil}}
      end
      return l
    end
    w.paint=function(r,x,y,wide)
      if not A.figure then A.figure=G.look('gryphon_saddled') end
      return require('book').picture('wings',A.figure,x,y,wide,66)
    end
    w.lively=1/20
    w.detail=function(r) local l={} for i=1,6 do if r.lines[i] then l[#l+1]=r.lines[i] end end return l end
    w.hints=function(r) return {{'a',r.id=='trial' and 'Fly' or r.id=='buy' and 'Buy' or 'Fly there'},{'b','Close'}} end
    w.act=function(r,b)
      if b~='a' then return end
      if r.id=='trial' then U.stack={} A.startTrial()
      elseif r.id=='buy' then
        if G.hero.steeds.gryphon then G.say('You have a gryphon already.') return end
        if not G.hero.flags.wings_trial then G.say('Pass the trial first.',red) G.sound('deny') return end
        if A.buy() then return 'close' end
      elseif r.cave then
        if r.cave.why then G.say(r.cave.why,red) G.sound('deny') return end
        if G.hero.gold<r.cave.cost then G.say('You need '..r.cave.cost..' gold.',red) G.sound('deny') return end
        U.stack={} A.carry(r.cave)
      end
    end
    return w
  end

  -- The words of the keeper after the trial.
  make.wings_result=function(a)
    local T=a.trial
    local h=G.hero
    local l
    if T.over=='won' then
      l={('%.1f seconds.%s'):format(T.time,T.first and ' You are still on her back. That is more than most.' or T.record and ' That is your best time.' or ' You were faster before.')}
      if T.first and not h.steeds.gryphon then l[#l+1]='You can buy one now. '..A.PRICE..' gold, and you clean the stall on your own.' end
      if a.ring then l[#l+1]='That is faster than me. I do not like it. Take my ring, and do not tell the others.'
      elseif not h.flags.wings_ring and T.time>A.OWN then l[#l+1]=('My own time is %d seconds. I only say it.'):format(A.OWN) end
    else l={'The time is over. She was bored, so she came home.','Do not chase the ring. Look at the one after it.'} end
    return make.say{who='Hild Skarrow',text=l,done=function()
      if a.ring then h.flags.wings_ring=true A.hand(G.relic('ring_wind')) end
    end}
  end

  -- The clock of the trial -----------------------------------------------------------------------------
  if not g then return end
  local hud=U.hud
  local shown,line=-1,''
  function U.hud(...)
    hud(...)
    local T=A.trial
    local h=G.hero
    if not T or not h.wings then return end
    -- The clock stands between the bars of the hero and the compass, above the flyer.
    local x,y=floor((U.w+38)/2),5
    local n=min(T.n,#A.rings)
    local left=max(0,A.LIMIT-T.t)
    local t=floor((T.over=='won' and T.time or T.t)*10+.5)
    if t~=shown then shown=t line=('%d.%d'):format(floor(t/10),t%10) end
    local w=92
    color('14101e',.72) g.rectangle('fill',x-w/2,y-3,w,31)
    color('ffdb87',.9) g.rectangle('fill',x-w/2,y+27,w*(T.over and 1 or left/A.LIMIT),1)
    g.push() g.scale(2) text(line,x/2,(y-1)/2,T.over=='late' and red or left<10 and not T.over and red or white,'c') g.pop()
    text(T.over and (T.over=='won' and 'Twelve of twelve' or 'Too late') or T.n==1 and 'To the first ring' or 'Ring '..n..' of '..#A.rings,x,y+17,gold,'c')
    if T.over then return end
    -- An arrow at the edge of the picture shows the way to a ring that is out of sight.
    local q=A.rings[n]
    local dx,dy=((q.x-h.x)-(q.y-h.y))*16,((q.x-h.x)+(q.y-h.y))*8
    local l=math.sqrt(dx*dx+dy*dy)
    if l>70 then
      local ux,uy=dx/l,dy/l
      local cx,cy=U.w/2,U.h/2+4
      local r=min((U.w/2-24)/max(.01,abs(ux)),(U.h/2-60)/max(.01,abs(uy)),l-24)
      local px,py=cx+ux*r,cy+uy*r
      local k=1+.14*sin(G.time*7)
      local function arrow(s,c,a) color(c,a) g.polygon('fill',px+ux*11*s,py+uy*11*s,px-ux*6*s-uy*7*s,py-uy*6*s+ux*7*s,px-ux*2.5*s,py-uy*2.5*s,px-ux*6*s+uy*7*s,py-uy*6*s-ux*7*s) end
      arrow(1.32*k,'14101e',.85) arrow(k,'ffdb87',1)
    end
  end
  -- The letter in the bottle and the trial have a mark on the map.
  local goals=U.goals
  function U.goals(...)
    local l=goals(...)
    local f=G.hero.flags
    local PL=World.places.wings
    if not PL then return l end
    if f.wings_letter and not f.wings_box then l[#l+1]={x=PL.box.x,y=PL.box.y,name='The strongbox of Tam Farrow',c='9adcf4'} end
    if G.count('gryphon_egg')>0 then l[#l+1]={x=A.wild.white.x,y=A.wild.white.y,name='The white nest',c='9adcf4'} end
    return l
  end
end
