-- The windows of the village: the answer to the spear, the talk, the pot, the paint, the story wall and Taru. The journal gets a page.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T=require 'more.reedfolk.trust'
local Q=require 'more.reedfolk.games'
local Mate=require 'more.reedfolk.mate'
local words=require 'more.reedfolk.words'
return function(U,o)
  local G,X,World=require 'game',require 'data',require 'world'
  local g=love and love.graphics
  local floor,min,max=math.floor,math.min,math.max
  local K,make=U.kit,U.make
  local gold,white,green,red,dim,reed='ffda48','fff8df','9ae05a','ff6a7a','8f86a0','8fd6e8'
  -- Trust from the lowest to the highest value stands in the head of each window. The mark in the middle is 0.
  local function status() local _,name=G.repLevel 'reed' return name..'  '..floor(T.rep()) end
  local function frame(w)
    w.status=w.status or status
    local function draw(self)
      self.draw=nil U.drawWindow(self) self.draw=draw
      local pw,ph=min(U.w-8,self.width or 440),min(U.h-8,self.height or 300)
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      local mid=x+pw/2
      local half=(pw-14)/2
      local n=T.rep()/100
      K.color('1e3038') g.rectangle('fill',x+7,y+15,pw-14,1.5)
      K.color(n<0 and red or reed)
      if n<0 then g.rectangle('fill',mid+half*n,y+15,-half*n,1.5) else g.rectangle('fill',mid,y+15,half*n,1.5) end
      K.color('fff8df') g.rectangle('fill',mid-.5,y+14,1,3.5)
      for _,v in ipairs{20,50,80} do K.color(T.rep()>=v and gold or '5a6a70') g.rectangle('fill',mid+half*v/100-.5,y+14,1,3.5) end
    end
    w.draw=draw
    return w
  end
  make.reedanswer=function()
    local w=frame{title='The spear before your feet',width=400,height=190,split=.5}
    w.rows=function() return T.answers() end
    w.detail=function(r) return {{r.text,white},{r.note},{'They wait '..math.ceil(max(0,T.warn and T.warn.t or 0))..' seconds.',dim}} end
    w.hints={{'a','Do it'},{'b','Close'}}
    w.act=function(r,b) if b=='a' then U.close() T.answer(r) end end
    return w
  end
  make.reedtalk=function(a)
    local m=a.mob
    local w=frame{title=m.npc.name..', '..(m.npc.title or ''),width=430,height=240,split=.56}
    w.rows=function()
      local l,lv={},T.level()
      for _,r in ipairs(C.village.actions(m)) do r.c=r.fn and gold or dim l[#l+1]=r end
      for _,t in ipairs(words.topics[a.first] or {}) do if (t[3] or 0)<=lv then l[#l+1]={text=t[1],topic=t[2]} end end
      return l
    end
    w.paint=function(_,x,y,wide)
      require('book').picture('reedtalk',m.look,x,y,wide,82)
      return 86
    end
    w.detail=function(r) return {{a.hello,reed},{r.topic or r.note or ''},r.why and {r.why,red} or nil} end
    w.hints=function(r) return {r.fn and {'a','Do it'} or {'b','Close'},r.fn and {'b','Close'} or nil} end
    w.act=function(r,b)
      if b~='a' then return end
      if r.fn then U.close() C.dealer=r.text=='Trade' or nil r.fn() elseif r.why then G.sound('deny') end
    end
    return w
  end
  -- The prices of a friend count only while the shop of the village is open.
  local shop=make.shop
  make.shop=function(a) C.dealer=a.mob and a.mob.npc and C.ashkai(a.mob) or nil return shop(a) end
  make.reedpot=function()
    local w=frame{title='The pot of Mesha',width=400,height=220,split=.5}
    w.empty='You have no food in your pack.'
    w.rows=function()
      local l,seen={},{}
      if Q.canFeast() then l[1]={text='Call the village to the feast',feast=true,c=gold} end
      for _,it in ipairs(G.hero.pack) do local v=goods.meats[it.id] if v and not seen[it.id] then seen[it.id]=true l[#l+1]={icon=X.items[it.id].icon,item=it,text=X.items[it.id].name,right='+'..min(4,floor(v/2+.5)),rc=green} end end
      return l
    end
    w.detail=function(r)
      local n=Q.pot()
      return {{'In the pot: '..n..' of '..Q.FULL,gold},{r.feast and 'Everybody dances for a minute. Press the button on the beat of the drum and dance along.' or n>=Q.FULL and 'The pot is full. It is ready for the feast.' or 'When the pot is full, the feast begins.'},C.today 'feasted' and {'The last feast was today.',dim} or nil}
    end
    w.paint=function(_,x,y,wide) K.bar(x,y+3,wide,4,Q.pot()/Q.FULL,'d8843a') return 12 end
    w.hints=function(r) return {{'a',r.feast and 'Begin' or 'Give one'},{'b','Close'}} end
    w.act=function(r,b)
      if b~='a' then return end
      if r.feast then U.close() Q.startFeast() elseif Q.pot()>=Q.FULL then G.say('The pot is full.',C.PALE) G.sound('deny') elseif r.item then Q.give(r.item) end
    end
    return w
  end
  make.reedpaint=function()
    local w=frame{title='The bowls of Dorro',width=400,height=200,split=.5}
    w.rows=function() local l={} for i,q in ipairs(goods.paints) do l[i]={icon=X.items[q.id].icon,text=q.name,right=q.text,rc=('%06x'):format(q.c),q=q} end return l end
    w.detail=function(r) return {{r.text,white},{X.items[r.q.id].text},{C.today 'painted' and 'You took paint today. Dorro sells more.' or 'One time each day is free for a guest.',C.today 'painted' and red or green}} end
    w.hints={{'a','Wear it'},{'b','Close'}}
    w.act=function(r,b) if b=='a' then if C.today 'painted' then G.sound('deny') return end C.mark 'painted' U.close() goods.wear(r.q) end end
    return w
  end
  -- The story wall. The window shows the whole wall from the front, with a frame around one picture.
  local A=require 'atlas'
  local R=require 'render'
  local columns
  -- The place of the pictures in the front view: the width of one field, the first field, the top and the height, in pixels of the wall.
  local PART,LEFT,TOP,HIGH=15.65,-10.3,-32,42
  local fields={{0,1},{1,1},{2,2},{4,1},{5,1}}
  local function mural(i,x,y,wide)
    if not columns then
      columns={}
      for k=1,9 do
        local id=R.sprites['storywall_'..k]
        local s=id and R.S[id]
        if s then columns[#columns+1]={g.newQuad(s.u0*A.w,s.v0*A.h,s.w*2,s.h*2,A.w,A.h),s} end
      end
    end
    local k=(wide-4)/(PART*6)
    local h=HIGH*k
    local dx,dy=g.transformPoint(x,y)
    local ex,ey=g.transformPoint(x+wide,y+h)
    local a,b,c,d=g.getScissor()
    g.setScissor(dx,dy,ex-dx,ey-dy)
    g.push() g.translate(x+2-LEFT*k,y-TOP*k) g.scale(k) g.shear(0,-.5)
    g.setColor(1,1,1)
    for _,q in ipairs(columns) do g.draw(R.image,q[1],-q[2].ox,-q[2].oy,0,.5,.5) end
    g.pop()
    local f=fields[i]
    local u,w=x+2+f[1]*PART*k,f[2]*PART*k
    K.color('120a0c',.55) g.rectangle('fill',x,y,u-x,h) g.rectangle('fill',u+w,y,x+wide-u-w,h)
    K.color(gold) g.setLineWidth(1) g.rectangle('line',u+.5,y+.5,w-1,h-1)
    if a then g.setScissor(a,b,c,d) else g.setScissor() end
    return h+5
  end
  C.wallPicture=mural
  local seen={}
  make.reedwall=function()
    local w=frame{title='The story wall',width=440,height=236,split=.62}
    w.rows=function() local l={} for i,q in ipairs(words.wall) do l[i]={text=q[1],i=i} end return l end
    w.paint=function(r,x,y,wide)
      seen[r.i]=true
      local all=true for i=1,5 do all=all and seen[i] end
      if all then T.gain('wall',C.once 'wall' and 5 or 0,nil,1) end
      return C.wallPicture and C.wallPicture(r.i,x,y,wide) or 0
    end
    w.detail=function(r) return {{words.wall[r.i][1],gold},{r.i==5 and C.flag 'kin' and words.wallKin or words.wall[r.i][2]}} end
    w.hints={{'a','Next picture'},{'b','Close'}}
    w.act=function(r,b) if b=='a' then w.sel=r.i%5+1 end end
    return w
  end
  make.reedmate=function()
    local w=frame{title='Taru, hunter of the Ashkai',width=360,height=210,split=.55}
    w.paint=function(_,x,y,wide) if not Mate.body() then return 0 end require('book').picture('reedmate',Mate.body().look,x,y,wide,96) return 100 end
    w.rows=function() return {{text='Walk on',note='She follows you, also into caves and on a ship.'},{text='Wait in the village',note='She goes to the fire. Tavren calls her when you want.',go=true},{text='How are you?',say=true}} end
    w.detail=function(r) local m=Mate.body() return {{r.note or ('Her health is %d of %d. "%s"'):format(m and m.hp or 0,m and m.max or 0,m and m.hp<m.max*.6 and 'I had better days, and this one is not over.' or 'I am well. You are loud.')}} end
    w.hints={{'a','Select'},{'b','Close'}}
    w.act=function(r,b) if b=='a' then U.close() if r.go then Mate.wait() end end end
    return w
  end

  -- The journal -----------------------------------------------------------------------------------------
  local function page()
    local n=T.rep()
    local _,name,more=G.repLevel 'reed'
    local l={{'The Ashkai',gold},{'You are '..(name=='Kin' and '' or 'a ')..name..(C.village.name() and ', and your name is '..C.village.name() or '')..'. Trust '..floor(n)..(more and ', '..more[2]..' at '..more[1] or '')..'.',reed}}
    local k,s=Q.hunt()
    if k then l[#l+1]={'The hunt: '..Q.hunts[k].name..'. '..(s<4 and 'Read sign '..s..' of 3.' or s==4 and 'Go to the place on the map.' or 'Go back to Tavren.'),white} end
    if n<20 then l[#l+1]={'They trust a hero who lays down his weapon, brings food, wears a mask or their paint, or stands beside them against a crocodile.'}
    elseif n<50 then l[#l+1]={'Fill the pot, ride the race of Haskel, play the drum and help them in a fight.'}
    elseif n<80 then l[#l+1]={'Join the hunt of Tavren and the feast. A friend can sleep in the guest hut.'} end
    l[#l+1]={'The pot has '..Q.pot()..' of '..Q.FULL..'.'..(C.flag 'hunts' and ' Hunts: '..C.flag 'hunts'..'.' or ''),dim}
    if C.flag 'races' then l[#l+1]={('Races %d, won %d, best time %.1f seconds.'):format(C.flag 'races',C.flag 'won' or 0,C.flag 'best' or 0),dim} end
    if Mate.state() then l[#l+1]={Mate.state()==1 and 'Taru walks with you.' or 'Taru waits in the village.',dim} end
    return l
  end
  C.page=page
  local menu=make.menu
  make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and (C.flag 'saw_spear' or T.rep()~=0) then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The Ashkai',reedfolk=true,right=(select(2,G.repLevel 'reed')),rc=reed,c=gold})
      end
      return l
    end
    w.detail=function(r,...) if r.reedfolk then return page() end return detail(r,...) end
    return w
  end
  local goals=U.goals
  function U.goals(...)
    local l=goals(...)
    local h=G.hero
    if h.y>=C.LAND then return l end
    local k,n=Q.hunt()
    if k then
      local q=Q.place()
      if n<4 then local s=q.signs[n] l[#l+1]={x=s[1],y=s[2],name='A sign',c=reed} elseif n==4 then l[#l+1]={x=q.x,y=q.y,name=Q.hunts[k].name,c=reed}
      else l[#l+1]={x=C.P.fire[1]-6,y=C.P.fire[2],name='Tavren',c=reed} end
    end
    if Q.race then local p=Q.gateAt(Q.race.gate) l[#l+1]={x=p[1],y=p[2],name='Gate '..Q.race.gate,c=gold} end
    return l
  end

  -- On the screen: the time for an answer, the race, and the beat of the feast.
  local hud=U.hud
  local text,bar=K.text,K.bar
  function U.hud()
    hud()
    local w=T.warn
    -- A dark plate keeps the lines clear on the bright sand of the village.
    if w and w.landed then K.color('1e1420',.55) g.rectangle('fill',U.w/2-51,19,102,20) bar(U.w/2-30,34,60,2,w.t/T.WAIT,w.t<5 and 'ff6a7a' or reed) text('They wait for your answer',U.w/2,22,white,'c') end
    local r=Q.race
    if r then
      -- The two lines are new only when a number changes.
      local tenth,at=floor(max(0,r.t)*10),r.gate*4+Q.ranking()
      if tenth~=r.tenth then r.tenth=tenth r.clock=('%.1f'):format(tenth/10) end
      if at~=r.at then r.at=at r.line='Gate '..min(Q.gates(),r.gate)..' of '..Q.gates()..'    Place '..Q.ranking()..' of 3' end
      local top=r.t>=0 and 17 or 29
      K.color('1e1420',.55) g.rectangle('fill',U.w/2-51,top,102,43-top)
      if r.t>=0 then text(r.clock,U.w/2,20,gold,'c') end
      text(r.line,U.w/2,31,white,'c')
    end
    local f=Q.feast
    if f and f.joined then
      -- The ring closes on the beat. The light in the middle shows when to press.
      local u=f.beat/Q.BEAT
      local x,y=U.w/2,U.h-64
      K.color('1e1420',.7) g.circle('fill',x,y,15)
      K.color((u<.34 or u>.82) and '9ae05a' or 'c8b8a0') g.circle('fill',x,y,5)
      K.color(gold) g.setLineWidth(1) g.circle('line',x,y,5+(1-u)*10)
      text(f.score..'',x,y+17,gold,'c')
    elseif f then text('Go to the fire and dance.',U.w/2,22,gold,'c') end
  end
  if U.signs then
    U.signs[#U.signs+1]={icon='i_paint_white',c='f4ecd8',of=function() local q=goods.paint() if q and q.id=='paint_white' then return min(1,((C.flag 'paint_end')-G.clock)/1440) end end}
    U.signs[#U.signs+1]={icon='i_paint_ochre',c='e0922c',of=function() local q=goods.paint() if q and q.id=='paint_ochre' then return min(1,((C.flag 'paint_end')-G.clock)/1440) end end}
    U.signs[#U.signs+1]={icon='i_paint_blue',c='3f8ad0',of=function() local q=goods.paint() if q and q.id=='paint_blue' then return min(1,((C.flag 'paint_end')-G.clock)/1440) end end}
  end
end
