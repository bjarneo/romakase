-- The windows of the elves: elfshop for the keepers of the town, elfjobs for the board of Lindenhall, elfnames for the Book of Names,
-- elfanswer for the riddle and elfdye for a pot of dye. The journal gets one row about the elves, and the maps show the jobs.
return function(A,U,o)
  local G,X,World=require 'game',require 'data',require 'world'
  local M=A.M
  local g=love.graphics
  local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
  local F,J,B,foal=A.favour,A.jobs,A.names,A.foal
  local K,make=U.kit,U.make
  local gold,white,green,red,dim,leaf,pale='ffda48','fff8df','9ae05a','ff6a7a','8f86a0','f0d060','d8cce4'
  local names=F.names
  local function leaves(n) return n..(n==1 and ' leaf' or ' leaves') end
  -- The favour of the hero stands in the head of each window, with a bar to the next level.
  local function status()
    local n=G.rep 'elf'
    local _,name,more=G.repLevel 'elf'
    return name..'  '..leaves(F.leaves())
  end
  local function frame(w)
    w.status=status
    local function draw(self)
      self.draw=nil U.drawWindow(self) self.draw=draw
      local pw,ph=min(U.w-8,w.width or 440),min(U.h-8,w.height or 300)
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      local n=G.rep 'elf'
      local at,_,more=G.repLevel 'elf'
      local from=at>1 and G.reps.elf.levels[at][1] or 0
      local v=more and max(0,min(1,(n-from)/(more[1]-from))) or 1
      K.color('2c3a22') g.rectangle('fill',x+7,y+15,pw-14,1.5)
      K.color(leaf) g.rectangle('fill',x+7,y+15,(pw-14)*v,1.5)
    end
    w.draw=draw
    return w
  end
  local function level(n) return n>F.STRANGER and 'For a '..names[n]..'.' or nil end

  -- Shops -------------------------------------------------------------------------------------
  local function repair() local cost,l=M.repairCost() return #l>0 and F.price(max(1,ceil(cost/40))) or 0,l end
  local lesson=4
  make.elfshop=function(arg)
    local role,mob=arg.role,arg.mob
    local shop=A.goods.shops[role]
    local tabs={'Goods'}
    local serves={} for _,id in ipairs(shop.services or {}) do serves[id]=true end
    if shop.services then tabs[#tabs+1]='Service' end
    if shop.teach then tabs[#tabs+1]='Lessons' end
    local w=frame{title=mob.name..', '..(mob.npc.title or ''),tabs=tabs,split=.46}
    local function row(text,cost,id,lines,extra)
      local r={text=text,right=cost==0 and 'Free' or leaves(cost),rc=cost==0 and green or F.leaves()>=cost and leaf or red,id=id,cost=cost,lines=lines}
      for k,v in pairs(extra or {}) do r[k]=v end
      return r
    end
    w.rows=function(_,t)
      local l,h,lv={},G.hero,F.level()
      local k=tabs[t]
      if k=='Goods' then
        for i,q in ipairs(shop) do
          local d=X.items[q[1]]
          if d then
            local cost,open=F.price(q[2]),lv>=(q.need or 1)
            local n=q.n or 1
            l[#l+1]={icon=d.icon,text=(n>1 and n..' ' or '')..d.name,c=open and white or dim,right=open and leaves(cost) or names[q.need],rc=open and (F.leaves()>=cost and leaf or red) or dim,item=G.item(q[1],n),cost=cost,open=open,need=q.need,buy=q,
              price=open and 'Price '..leaves(cost) or 'Only for a '..names[q.need]..' of the elves.'}
          end
        end
      elseif k=='Lessons' then
        for _,id in ipairs(shop.teach) do
          local v=h.skills[id]
          local cost=F.price(lesson)
          local open=lv>=F.FRIEND
          local r=row(X.skill[id].name,cost,'teach',{{X.skill[id].name..' '..floor(v),white},{X.skill[id].text},{'One lesson adds 5, up to 40.'},not open and {'The elves teach a Friend.',red} or nil},{teach=id})
          if v>=40 then r.right,r.rc='Done',green elseif not open then r.right,r.rc,r.c='Friend',dim,dim end
          l[#l+1]=r
        end
      else
        if serves.mend then local c,q=repair() l[#l+1]=row('Mend all worn gear',c,'mend',{{'Mend all worn gear',white},{#q==0 and 'Your gear is sound.' or #q==1 and '1 piece needs work.' or #q..' pieces need work.'}}) if #q==0 then l[#l].right,l[#l].c=nil,dim end end
        if serves.heal then
          local c=lv>=F.FRIEND and 0 or lv>=F.GUEST and h.flags.elves_healed~=M.day() and 0 or F.price(1)
          l[#l+1]=row('Close my wounds',c,'heal',{{'Close my wounds',white},{'Tansy restores your health and takes the poison away.'},{lv>=F.FRIEND and 'A friend pays nothing.' or lv>=F.GUEST and 'One time each day is free for a guest.' or 'A guest gets this free one time each day.',green}})
        end
        if serves.rest then l[#l+1]=row('Sleep in the leaves',lv>=F.FRIEND and 0 or F.price(2),'rest',{{'Sleep in the leaves',white},{'You sleep until the sun is up, or for 4 hours of the day. This also saves the realm.'},{lv>=F.FRIEND and 'A friend pays nothing.' or 'A friend sleeps here for free.',green}}) end
        if serves.rumour then l[#l+1]=row('Hear a story',F.price(1),'rumour',{{'Hear a story',white},{'Bryony hears everything twice, and she tells it once.'}}) end
        if serves.dye then l[#l+1]=row('Dye a piece',F.price(1),'dye',{{'Dye a piece',white},{'Bring a pot of dye. Meriel colours one piece that you wear.'},{#A.dyes()==0 and 'You have no pot of dye.' or 'You have '..#A.dyes()..(#A.dyes()==1 and ' colour.' or ' colours.'),#A.dyes()==0 and red or green}}) end
        if serves.names then local n,all=B.count() l[#l+1]={text='Read the Book of Names',right=n..' of '..all,rc=leaf,id='names',lines={{'The Book of Names',white},{'A page for each creature of the old tales. It lies on the desk of Quillon Moss.'},{lv>=F.GUEST and 'It is open for you.' or 'It opens for a Guest.',lv>=F.GUEST and green or red}}} end
        if serves.beasts then
          for _,m in ipairs(G.mobs) do if m.pet and not m.steed and not m.dead and G.dist(m,h)<14 then l[#l+1]={text='Board: '..m.name,id='board',mob=m,lines={{'Leave '..m.name..' here.',white},{'Every stable can return it to you.'}}} end end
          for i,p in ipairs(h.stable) do l[#l+1]={text='Claim: '..p.name,id='claim',i=i,c=green,lines={{'Claim '..p.name,white}}} end
          if #l==0 then l[1]={text='No beast to board',c=dim,id='none',lines={{'No beast to board',white},{'Rowan keeps the beasts that walk with you, for nothing.'}}} end
        end
      end
      return l
    end
    w.detail=function(r) if r.item then local l=U.itemLines(r.item,r.price) if r.need and not r.open then l[#l][2]=red end return l end return r.lines end
    w.hints=function(r) local k=tabs[w.tab] return {{'a',k=='Goods' and 'Buy' or k=='Lessons' and 'Learn' or 'Select'},{'b','Close'}} end
    w.act=function(r,b)
      local h=G.hero
      if b~='a' then return end
      if r.buy then
        if not r.open then return A.deny('The elves sell this to a '..names[r.need]..'.') and nil end
        local it=G.item(r.buy[1],r.buy.n or 1)
        local same=false if X.items[it.id].stack then for _,q in ipairs(h.pack) do if q.id==it.id then same=true end end end
        if #h.pack>=G.SLOTS and not same then A.deny('Your pack is full.') return end
        if F.spend(r.cost) then G.add(it) G.say('You buy '..G.itemName(it)..'.',gold) end
      elseif r.teach then
        if F.level()<F.FRIEND then A.deny('The elves teach a Friend.') return end
        if h.skills[r.teach]>=40 then A.deny('Only practice can teach you more.') return end
        if G.skillTotal()+5>X.SKILLCAP then A.deny('You cannot learn more. Let a skill fade first.') return end
        if F.spend(r.cost) then h.skills[r.teach]=min(40,h.skills[r.teach]+5) G.sound('rank') G.say(X.skill[r.teach].name..' rises to '..floor(h.skills[r.teach])..'.','65faff') G.recalc() end
      elseif r.id=='board' then M.board(r.mob) elseif r.id=='claim' then M.claim(r.i)
      elseif r.id=='names' then M.do_.elves_names()
      elseif r.id=='dye' then if #A.dyes()==0 then A.deny('You have no pot of dye.') else U.open('elfdye') end
      elseif r.id=='mend' then
        local c,q=repair()
        if #q==0 then A.deny('Your gear is sound.') return end
        if F.spend(c) then for _,it in ipairs(q) do it.wear=nil end G.recalc() G.sound('anvil') G.say('Your gear is sound again.') end
      elseif r.id=='heal' then
        if h.hp>=h.max and (h.poisonT or 0)<=0 and not h.bleed then A.deny('You have no wounds.') return end
        if r.cost>0 and not F.spend(r.cost) then return end
        if r.cost==0 then h.flags.elves_healed=M.day() end
        h.hp=h.max h.poison,h.poisonT,h.bleed=nil,0,nil G.sound('heal') G.say('Your wounds close.',green)
      elseif r.id=='rest' then
        if G.quiet<6 then M.sleep() return end
        if r.cost>0 and not F.spend(r.cost) then return end
        M.sleep() return 'close'
      elseif r.id=='rumour' then
        if F.spend(r.cost) then U.open('say',{who=mob.name,text={X.rumours[math.random(#X.rumours)]}}) end
      end
    end
    return w
  end

  -- A pot of dye ----------------------------------------------------------------------------------
  make.elfdye=function()
    local at,tried=1,{}
    local w=frame{title='A pot of dye',split=.46}
    w.rows=function()
      local l,h={},G.hero
      local dyes=A.dyes()
      at=max(1,min(at,#dyes))
      w.empty=#dyes==0 and 'You have no pot of dye.' or 'You wear nothing that takes a colour.'
      if #dyes>0 then for _,s in ipairs(X.slots) do local it=h.gear[s.id] if it and A.takesDye(it) then l[#l+1]={icon=X.items[it.id].icon,item=it,text=X.items[it.id].name,right=it.dye and X.dyes[it.dye] and X.dyes[it.dye].name or nil,dye=dyes[at]} end end end
      return l
    end
    w.side=function(d) local n=#A.dyes() if n>0 then at=(at-1+d)%n+1 end end
    w.detail=function(r) return {{r.text,white},{'New colour: '..r.dye.name,('%06x'):format(X.dyes[r.dye.id].c)},{'Left and right change the colour.',dim},{'Price '..leaves(F.price(1)),leaf}} end
    -- The hero shows the new colour before he pays for it.
    w.paint=function(r,x,y,wide)
      local h=G.hero
      local l=tried[r.item] or {}
      tried[r.item]=l
      local look=l[r.dye.id]
      if not look then
        -- A new colour needs a new look, and the look of the world must not keep it.
        local old=r.item.dye
        r.item.dye,h.dirty=r.dye.id,true
        look=require 'hero'.look(h)
        r.item.dye,h.dirty=old,true
        l[r.dye.id]=look
      end
      return require 'book'.picture('elfdye',look,x,y,wide,104)
    end
    w.hints={{'a','Dye it'},{'b','Close'}}
    w.act=function(r,b) if b=='a' then tried={} A.dyeItem(r.item,r.dye) end end
    return w
  end

  -- The board of Lindenhall ----------------------------------------------------------------------------
  make.elfjobs=function()
    local w=frame{title='The board of Lindenhall',split=.52}
    w.rows=function()
      local l={{text='Work for leaves',head=true}}
      for _,q in ipairs(J.list) do
        local s,n=J.state(q)
        local right,rc,c=leaves(q.pay),leaf,white
        if s=='ready' then right,rc,c='Go to '..q.who:match '^%S+',green,green elseif s=='runs' then right,rc,c='Taken',gold,gold
        elseif s=='later' then right,rc,c=n==1 and 'Tomorrow' or 'In '..n..' days',dim,dim elseif s=='done' then right,rc,c='Done',green,dim elseif s=='level' then right,rc,c=names[n],dim,dim end
        l[#l+1]={text=q.name,right=right,rc=rc,c=c,job=q,state=s,n=n}
      end
      l[#l+1]={text='Notes of other towns',head=true}
      l[#l+1]={text='Read the other jobs',other=true,right='For gold',rc=gold}
      return l
    end
    w.detail=function(r)
      if r.other then return {{'Notes of other towns',white},{'Travellers pin their own notes here. They pay in gold, and the elves do not count that.'}} end
      if not r.job then return {} end
      local q,s=r.job,r.state
      local l={{q.name,white},{'From '..q.who..'.',dim},{J.note(q)},{'Pays '..leaves(q.pay)..'.',leaf}}
      if s=='level' then l[#l+1]={'Only for a '..names[r.n]..' of the elves.',red} elseif s=='later' then l[#l+1]={'This job comes back.',dim} elseif s=='done' then l[#l+1]={'The five lindens stand.',green} elseif s=='runs' then l[#l+1]={'Your map shows the way.',green} end
      return l
    end
    w.hints=function(r) local s=r.state return {r.other and {'a','Read'} or s=='open' and {'a','Take the job'} or nil,s=='runs' and {'x','Give up'} or {'b','Close'},s=='runs' and {'b','Close'} or nil} end
    w.act=function(r,b)
      if r.other and b=='a' then U.open('jobs') return end
      if not r.job then return end
      if b=='a' and r.state=='open' then J.offer(r.job)
      elseif b=='a' and r.state=='ready' then G.say(J.note(r.job),gold)
      elseif b=='x' and r.state=='runs' then J.drop(r.job) end
    end
    return w
  end

  -- The answer to a riddle ------------------------------------------------------------------------------
  make.elfanswer=function(arg)
    local w=frame{title='The table of Quillon Moss',split=.5}
    w.empty='Your pack is empty. Air is not an answer.'
    w.rows=function()
      local l,seen={},{}
      for _,it in ipairs(G.hero.pack) do
        local d=X.items[it.id]
        if not seen[it.id] and d.kind~='key' and not d.slot then seen[it.id]=true l[#l+1]={icon=d.icon,text=d.name,id=it.id} end
      end
      table.sort(l,function(a,b) return a.text<b.text end)
      -- The riddle must not stand between the hero and the goods of the scholar.
      if arg and arg.mob then l[#l+1]={text='See his goods and lessons',shop=true,c=gold} end
      return l
    end
    w.detail=function(r) if r.shop then return {{'The riddle',gold},{J.riddle()[1]},{'Quillon also sells, teaches and shows the Book of Names.',white}} end return {{'The riddle',gold},{J.riddle()[1]},{'Put the '..r.text..' on the table?',white}} end
    w.hints=function(r) return {{'a',r.shop and 'See' or 'Put it down'},{'b','Close'}} end
    w.act=function(r,b) if r.shop then if b=='a' then U.open('elfshop',arg) end elseif b=='a' then for i=#U.stack,1,-1 do if U.stack[i]==w then table.remove(U.stack,i) end end J.answer(r.id) end end
    return w
  end

  -- The Book of Names --------------------------------------------------------------------------------------
  make.elfnames=function()
    local pages=B.pages()
    local tabs={} for i,p in ipairs(pages) do tabs[i]=p.name end
    local w=frame{title='The Book of Names',tabs=tabs,split=.56}
    -- Two pages have room for their full names, and more pages get short ones.
    if #tabs>2 then for i,p in ipairs(pages) do tabs[i]=p.tab or p.name:gsub('^Tales of the ',''):gsub('^Old Tales of the ',''):gsub('^Tales of ','') end end
    w.rows=function(_,t)
      local l={}
      for _,r in ipairs(pages[t].rows) do
        local known,write=B.knows(r),B.canWrite(r)
        l[#l+1]={text=r.name,row=r,known=known,write=write,c=known and white or dim,right=write and 'Write' or known and '' or B.free()>0 and 'Free' or leaves(B.price(r)),rc=write and green or B.free()>0 and green or leaf}
      end
      return l
    end
    w.paint=function(r,x,y,wide)
      local q=r.row
      local h=min(84,floor((min(U.h-8,300)-60)*.42))
      return require 'book'.picture('elfnames',G.look(q.look or X.creatures[q.id].look),x,y,wide,h,{dark=not r.known,still=not r.known,most=2.1})
    end
    w.detail=function(r)
      local q=r.row
      local l={{q.name,gold}}
      if r.known then
        l[2]={q.text} l[3]={'Sign: '..q.sign,'c8d8e8'} l[4]={'Against it: '..q.against,green}
        local name=B.trueName(q)
        if name then l[#l+1]={'Its name: '..name,'c89aff'} end
        if r.write then l[#l+1]={'You defeated it. Write your own line.',gold} elseif B.wrote(q) then l[#l+1]={'Your line stands below, with your name.',dim} end
      else
        l[2]={'Sign: '..q.sign,'c8d8e8'}
        l[3]=F.level()<F.GUEST and {'The book opens for a Guest of the elves.',red} or {'The rest of the page is under a ribbon.',dim}
        if r.write then l[#l+1]={'You defeated it. Write what you know.',gold} end
      end
      return l
    end
    w.hints=function(r) return {r.write and {'a','Write'} or not r.known and {'a','Read'} or {'b','Close'},(r.write or not r.known) and {'b','Close'} or nil} end
    w.act=function(r,b) if b=='a' then if r.write then B.write(r.row) elseif not r.known then B.read(r.row) end end end
    return w
  end

  -- The journal ------------------------------------------------------------------------------------------------
  local function page()
    local n=G.rep 'elf'
    local _,name,more=G.repLevel 'elf'
    local l={{'The elves of Alvey',gold},{'You are a '..name..'. Favour '..floor(n)..(more and ', '..more[2]..' at '..more[1] or '')..'.',leaf},{'You have '..leaves(F.leaves())..'.'}}
    local any
    for _,q in ipairs(J.list) do local s=J.state(q) if s=='runs' or s=='ready' then any=true l[#l+1]={q.name..': '..J.note(q),s=='ready' and green or white} end end
    if not any then l[#l+1]={'The board on the square has work for you.',dim} end
    if foal.stage()>0 and not foal.won() then l[#l+1]={'The young hippogriff: day '..foal.stage()..' of 3 is done.',leaf} end
    local a,b=B.count()
    l[#l+1]={'Book of Names: '..a..' of '..b..(B.free()>0 and ', '..B.free()..' free' or ''),dim}
    return l
  end
  A.page=page
  local menu=make.menu
  make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and G.hero.flags.alvey_found then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The elves of Alvey',elves=true,right=F.leaves()>0 and leaves(F.leaves()) or nil,rc=leaf,c=gold})
      end
      return l
    end
    w.detail=function(r,...) if r.elves then return page() end return detail(r,...) end
    return w
  end
  local goals=U.goals
  function U.goals(...)
    local l=goals(...)
    if A.near(G.hero) then J.goals(l) foal.goals(l) end
    return l
  end
end
