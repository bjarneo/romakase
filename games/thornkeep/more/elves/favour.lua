-- The favour of a people, and the money of the elves.
-- hero.rep[key] holds the favour of the hero with one people: elf, reed, silk or coil. Another pack can write its own numbers there.
-- These functions work for each people that has a row in G.reps:
--   G.reps[key]={name='the elves',lo=-20,hi=200,levels={{0,'Stranger'},{10,'Guest'}},colour='f0d060'}  word is the name of the points, and favour without it.
--   G.rep(key)            The favour as a number. It is 0 for a new hero.
--   G.addRep(key,n,why)   Add n inside the limits of the row, and tell the player. why is a short text for the message. Return the change.
--   G.raiseRep(key,least) Give at least this favour, for example after a great help. The player reads the same messages.
--   G.repLevel(key)       The number of the level, its name, and the row of the next level or nil.
-- The moment rep comes after each change: G.on('rep',function(key,now,old) end).
return function(A,G,kit)
  local X=require 'data'
  local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
  local GOLD,GOOD,BAD='ffda48','9ae05a','ff6a7a'
  local F={}
  A.favour=F

  -- Each people ---------------------------------------------------------------------------
  G.reps=G.reps or {}
  local function reps() local h=G.hero if type(h.rep)~='table' then h.rep={} end return h.rep end
  function G.rep(key) return tonumber(reps()[key]) or 0 end
  function G.repLevel(key,n)
    local l=G.reps[key].levels
    n=n or G.rep(key)
    local at=1
    for i,q in ipairs(l) do if n>=q[1] then at=i end end
    return at,l[at][2],l[at+1]
  end
  function G.addRep(key,n,why)
    local row=G.reps[key]
    local old=G.rep(key)
    local now=max(row.lo or -100,min(row.hi or 100,old+n))
    if now==old then return 0 end
    reps()[key]=now
    local h,d=G.hero,now-old
    h.dirty=true
    G.word(h,(d>0 and '+' or '')..floor(d)..' '..(row.word or 'favour'),d>0 and (row.colour or 'f0d060') or BAD)
    if why then G.say(why,d>0 and GOOD or BAD) end
    if row.levels then
      local a,b=G.repLevel(key,old),G.repLevel(key,now)
      if a~=b then
        local name=row.levels[b][2]
        G.say(b>a and 'You are now a '..name..' of '..row.name..'.' or 'For '..row.name..' you are only a '..name..' now.',b>a and GOLD or BAD)
        G.sound(b>a and 'triumph' or 'deny')
      end
    end
    G.tell('rep',key,now,old)
    return d
  end
  function G.raiseRep(key,least) local n=least-G.rep(key) return n>0 and G.addRep(key,n) or 0 end

  -- The elves -----------------------------------------------------------------------------
  G.reps.elf={name='the elves',lo=-20,hi=200,levels={{-20,'Stranger'},{10,'Guest'},{40,'Friend'},{100,'Kin'}},colour='f0d060'}
  F.STRANGER,F.GUEST,F.FRIEND,F.KIN=1,2,3,4
  F.names={'Stranger','Guest','Friend','Kin'}
  local rate={1.25,1,.85,.7}
  function F.level() return (G.repLevel 'elf') end
  -- The price of n leaves for this hero.
  function F.price(n) return max(1,ceil(n*rate[F.level()]-1e-6)) end
  function F.leaves() return G.count 'leaf' end
  -- A full pack still takes a leaf, because a leaf has no weight.
  function F.pay(n,why)
    G.add(G.item('leaf',n),nil,G.SLOTS+1)
    G.float(G.hero,'+'..n..(n==1 and ' leaf' or ' leaves'),'f0d060')
    G.say((why and why..' ' or '')..'You get '..n..' Linden '..(n==1 and 'Leaf' or 'Leaves')..'.',GOLD)
    G.sound('elves_leaf')
  end
  -- Spend leaves. The favour rises by the leaves that the hero gives, and this is the way to a higher level.
  function F.spend(n)
    if F.leaves()<n then G.say('You need '..n..' Linden '..(n==1 and 'Leaf' or 'Leaves')..'. The elves give them for help.',BAD) G.sound('deny') return false end
    G.take('leaf',n)
    G.sound('elves_leaf')
    G.addRep('elf',n)
    return true
  end

  -- What a new level opens. The player reads it when no window is open.
  local news={
    [2]={'You are a Guest of the elves now.','Speak with Ithrene Goldbough in the hall. A guest may use the arch.','The smith, the bowyer and the weaver show you more. The scholar opens the Book of Names, and the board has three more jobs.'},
    [3]={'You are a Friend of the elves now.','The doors of their homes are open to you. A bed there costs nothing.','Leafsteel, the Moon Glaive, the Elf Gown and the Leaf Circlet are for sale, and the elves teach what they know.'},
    [4]={'You are Kin of the elves now. There is no higher word.','A house in the north-west of Lindenhall is yours. Its bed is made.','Rowan Fleetfoot waits at the stable. A young hippogriff there has nobody yet.'}}
  G.on('rep',function(key,now,old)
    if key~='elf' then return end
    local a,b=G.repLevel('elf',old),G.repLevel('elf',now)
    local h=G.hero
    -- The words of a level come one time for each hero.
    for k=a+1,b do if not h.flags['elves_level'..k] then h.flags['elves_level'..k]=true F.news=news[k] h.fame=h.fame+10*k end end
  end)
  G.on('update',function()
    if F.news and G.quiet>2 then local t=F.news F.news=nil G.open('say',{who='The favour of the elves',text=t}) end
  end)

  -- A new hero starts at 0. An old save has no favour, and a damaged one gets a number inside the limits.
  G.on('new',function() F.news=nil reps() end)
  G.on('load',function()
    F.news=nil
    local r,q=reps(),G.reps.elf
    local n=tonumber(r.elf)
    if r.elf~=nil then r.elf=n and n==n and max(q.lo,min(q.hi,n)) or 0 end
  end)
  return F
end
