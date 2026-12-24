-- Read the pieces of score.lua and play them. The sound thread runs this file, so no frame waits for it.
-- M.compile turns a piece into a list of notes. A player gives the next part of the sound each time the game asks for it, so the time
-- between two notes does not depend on the frames of the game.
local ffi=require 'ffi'
local I=require 'instruments'
local score=require 'score'
local M={RATE=I.RATE,BLOCK=2048}
local floor,ceil,min,max,abs,exp,log,sin,cos,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.exp,math.log,math.sin,math.cos,math.pi
local RATE,BLOCK=M.RATE,M.BLOCK
M.themes=score.themes

-- Notation -------------------------------------------------------------------
local steps={C=0,D=2,E=4,F=5,G=7,A=9,B=11}
local fifths={C=0,G=1,D=2,A=3,E=4,B=5,['F#']=6,['C#']=7,F=-1,Bb=-2,Eb=-3,Ab=-4,Db=-5,Gb=-6}
local modes={maj=0,mix=-1,dor=-2,min=-3,phr=-4,loc=-5,lyd=1}
-- Return the sharps and flats of a key, such as 'D dor', and its lowest note from 0 to 11.
function M.key(text)
  local tonic,mode,more=text:match('^(%u[#b]?) (%l+)(.*)$')
  local n=fifths[tonic]+modes[mode]
  local sign={C=0,D=0,E=0,F=0,G=0,A=0,B=0}
  local order='FCGDAEB'
  for i=1,abs(n) do local c=n>0 and order:sub(i,i) or order:sub(8-i,8-i) sign[c]=sign[c]+(n>0 and 1 or -1) end
  for s,c in more:gmatch('([%^_=])(%a)') do sign[c:upper()]=s=='^' and 1 or s=='_' and -1 or 0 end
  return sign,(steps[tonic:sub(1,1)]+(tonic:sub(2)=='#' and 1 or tonic:sub(2)=='b' and -1 or 0))%12
end
local kinds={['']={0,4,7},m={0,3,7},['5']={0,7},sus4={0,5,7},sus2={0,2,7},['7']={0,4,7,10},m7={0,3,7,10},maj7={0,4,7,11},dim={0,3,6},add9={0,4,7,14},m9={0,3,7,14},['6']={0,4,7,9},m6={0,3,7,9},aug={0,4,8}}
local function class(text) return (steps[text:sub(1,1)]+(text:sub(2)=='#' and 1 or text:sub(2)=='b' and -1 or 0))%12 end
-- Return a chord: its root and its bass from 0 to 11, and its tones above the root.
function M.chord(text)
  local name,low=text:match('^([^/]+)/?(.*)$')
  local root,kind=name:match('^(%u[#b]?)(.*)$')
  local tones=kinds[kind]
  if not tones then error('unknown chord '..text) end
  root=class(root)
  local c={name=text,root=root,bass=low~='' and class(low) or root,tones=tones,has={}}
  for _,t in ipairs(tones) do c.has[(root+t)%12]=true end
  return c
end
local function length(a,slash,b)
  local n=a~='' and tonumber(a) or 1
  if slash~='' then n=n/(b~='' and tonumber(b) or 2^#slash) end
  return n
end
-- Read one voice. The notes stand as in the ABC notation: C is the middle C, c is one octave higher, a comma goes down and a quote goes up,
-- a number is the length in steps, z is a rest, and - ties a note to the next one. ~ adds a turn, . makes a short note, ! a strong one,
-- {a} is a fast note before the next one, and [ceg] are notes together.
-- Return a list of notes {t=,d=,n=,...} and the length of each bar.
function M.read(text,sign)
  local out,bars={},{}
  local t,from,i=0,0,1
  local local_={}
  local tie,grace,turn,short,strong,triplet,left=nil,nil,false,false,false,1,0
  local swing=nil
  local function pitch(acc,letter,marks)
    local up=letter:upper()
    local n=60+steps[up]+(letter~=up and 12 or 0)
    for c in marks:gmatch('.') do n=n+(c=="'" and 12 or -12) end
    if acc~='' then local a=0 for c in acc:gmatch('.') do a=a+(c=='^' and 1 or c=='_' and -1 or 0) end local_[up]=a end
    return n+(local_[up] or sign[up])
  end
  local function put(list,len)
    if left>0 then len=len*2/3 left=left-1 end
    if swing then len,swing=len*swing,nil end
    local after=text:match('^%s*([<>])',i)
    if after then i=text:find('[<>]',i)+1 len,swing=len*(after=='>' and 1.5 or .5),after=='>' and .5 or 1.5 end
    local joined=text:sub(i,i)=='-'
    if joined then i=i+1 end
    if list then
      if tie then for k=1,#tie do tie[k].d=tie[k].d+len end if not joined then tie=nil end
      else
        local fresh={}
        for k,n in ipairs(list) do
          local note={t=t,d=len,n=n,turn=turn or nil,short=short or nil,strong=strong or nil,grace=k==#list and grace or nil}
          fresh[k],out[#out+1]=note,note
        end
        if joined then tie=fresh end
      end
      grace,turn,short,strong=nil,false,false,false
    end
    t=t+len
  end
  while i<=#text do
    local c=text:sub(i,i)
    if c:find('%s') then i=i+1
    elseif c=='|' then bars[#bars+1]=t-from from=t local_={} i=i+1
    elseif c=='~' then turn=true i=i+1
    elseif c=='.' then short=true i=i+1
    elseif c=='!' then strong=true i=i+1
    elseif c=='(' then left=tonumber(text:sub(i+1,i+1)) i=i+2
    elseif c=='{' then local a,l,m,e=text:match('^{([%^_=]*)(%a)([,\']*)}()',i) grace=pitch(a,l,m) i=e
    elseif c=='z' then local a,s,b,e=text:match('^z(%d*)(/*)(%d*)()',i) i=e put(nil,length(a,s,b))
    elseif c=='[' then
      local inner,a,s,b,e=text:match('^%[([^%]]*)%](%d*)(/*)(%d*)()',i)
      local list={}
      for x,l,m in inner:gmatch("([%^_=]*)(%a)([,']*)") do list[#list+1]=pitch(x,l,m) end
      i=e put(list,length(a,s,b))
    else
      local x,l,m,a,s,b,e=text:match("^([%^_=]*)([A-Ga-g])([,']*)(%d*)(/*)(%d*)()",i)
      if not x then error('cannot read "'..text:sub(i,i+12)..'"') end
      i=e put({pitch(x,l,m)},length(a,s,b))
    end
  end
  if t>from+1e-6 then bars[#bars+1]=t-from end
  return out,bars,t
end

-- From a piece to its notes ----------------------------------------------------
local function seeded(text) local s=7 for i=1,#text do s=(s*31+text:byte(i))%2147483646+1 end return function() s=(s*16807)%2147483647 return s/2147483647 end end
local function split(text,mark) local q={} for v in (text..mark):gmatch('(.-)%'..mark) do if v:find('%S') then q[#q+1]=v end end return q end
-- Return the notes of a chord from the note low upwards.
local function ladder(c,low,count)
  local q,n={},low
  while #q<count do if c.has[n%12] then q[#q+1]=n end n=n+1 end
  return q
end
M.ladder=ladder
-- The tones of a chord that lie nearest to the last ones, so that each voice moves by small steps.
local function lead(c,last,low,high,count)
  local best,cost
  local all={}
  for n=low,high do if c.has[n%12] then all[#all+1]=n end end
  for i=1,max(1,#all-count+1) do
    local q,sum,full={},0,{}
    for k=1,count do q[k]=all[min(#all,i+k-1)] full[q[k]%12]=true sum=sum+(last and abs(q[k]-(last[k] or q[k])) or abs(q[k]-(low+high)/2)) end
    local missing=0 for tone in pairs(c.has) do if not full[tone] then missing=missing+1 end end
    sum=sum+missing*3
    if not cost or sum<cost then best,cost=q,sum end
  end
  return best
end
-- A chord of a bar, or the chord at a step of it.
local function chordAt(bar,t) local c=bar.chords return c[min(#c,floor(t/bar.len*#c+1e-6)+1)] end
local drums={D={'drum',48,1},d={'drum',50,.6},t={'drum',62,.5},T={'drum',60,.8},K={'kettle',38,1},k={'kettle',38,.55},H={'kettle',45,.9},h={'kettle',45,.5},r={'rim',74,.5},R={'rim',72,.9},j={'jingle',60,.4},J={'jingle',60,.8},s={'shaker',60,.45},S={'shaker',60,.8},B={'kettle',31,1},b={'kettle',31,.55}}
M.drums=drums
-- Write the notes of one part of one section. pick is a row of signs for each bar: a digit is a tone of the chord from below, x the whole
-- chord, - holds the last note, and . is a rest. walk does the same for the bass: 1 is the bass of the chord, 3 and 5 its tones, 8 the octave,
-- and a is a step to the next chord. hold lets that number of voices sing the chords. beat strikes the drums.
local function pattern(def,bars,put,dice)
  if def.hold then
    local last
    local low,high=def.low or 52,def.high or 74
    for b,bar in ipairs(bars) do
      local n=#bar.chords
      for i,c in ipairs(bar.chords) do
        local q=lead(c,last,low,high,def.hold)
        local before=i>1 and bar.chords[i-1] or b>1 and bars[b-1].chords[#bars[b-1].chords]
        if last and before and before.name==c.name and not (def.renew and i==1) then for k=1,#last do last.notes[k].d=last.notes[k].d+bar.len/n end
        else
          local fresh={}
          for k=1,#q do fresh[k]=put(bar.t+(i-1)*bar.len/n,bar.len/n,q[k],.9) end
          q.notes=fresh last=q
        end
      end
    end
    return
  end
  local rows=split(def.pick or def.walk or def.beat,'|')
  local low=def.low or def.walk and 38 or 45
  for b,bar in ipairs(bars) do
    local row=rows[(b-1)%#rows+1]:gsub('%s','')
    local size=bar.len/#row
    local last,struck={},nil
    for i=1,#row do
      local s,t=row:sub(i,i),(i-1)*size
      if s=='-' then for k=1,#last do last[k].d=last[k].d+size end
      elseif s=='.' then last={}
      elseif def.beat then
        local d=drums[s]
        last={put(bar.t+t,size,d[2],d[3],nil,d[1])}
      else
        local c=chordAt(bar,t)
        last={}
        if def.walk then
          local n=low+(c.bass-low)%12
          if s=='3' or s=='5' or s=='7' then
            local w=s=='3' and (c.tones[2]<=5 and c.tones[2] or 0) or s=='5' and 7 or c.tones[4] or 10
            if s=='5' and c.has[(c.root+6)%12] and not c.has[(c.root+7)%12] then w=6 end
            n=low+(c.root-low)%12+w
            if n>low+15 then n=n-12 end
          elseif s=='8' then n=n+12
          elseif s=='a' then
            -- One step below or above the next bass, on the side where the line comes from.
            local after=t+size<bar.len-1e-6 and chordAt(bar,t+size) or bars[b+1] and bars[b+1].chords[1] or c
            local goal=low+(after.bass-low)%12
            local sign=bar.sign
            n=(struck or n)<goal and goal-1 or goal+1
            if (struck or n)==goal then n=goal-1 end
            if not sign[n%12] then n=n+(n<goal and -1 or 1) end
          end
          struck=n
          last={put(bar.t+t,size,n,s=='1' and 1 or .8)} last[1].pass=s=='a' or nil
        else
          local q=ladder(c,low,s=='x' and (def.wide or 4) or 9)
          if s=='x' or s=='X' then
            local up=i%2==0
            for k=1,def.wide or 4 do last[k]=put(bar.t+t,size,q[up and (def.wide or 4)+1-k or k],(s=='X' and 1 or .7)*(k==1 and 1 or .8),(k-1)*(up and .009 or .014)) end
          else last={put(bar.t+t,size,q[tonumber(s)],i==1 and 1 or .8)} end
        end
      end
    end
  end
end
-- The player of the old time fills a leap of a third with the note between, and he plays a long note as two. That is a varied repeat.
local function vary(list,sign,dice)
  local out={}
  for i,q in ipairs(list) do
    out[#out+1]=q
    local b=list[i+1]
    if b and q.d>=2 and not q.short and abs(b.t-q.t-q.d)<.01 then
      local gap=b.n-q.n
      local step=q.d>=3 and 1 or q.d/2
      local mid
      if abs(gap)==3 or abs(gap)==4 then
        for n=min(q.n,b.n)+1,max(q.n,b.n)-1 do if sign[n%12] then mid=mid or n if abs(n-(q.n+b.n)/2)<abs(mid-(q.n+b.n)/2) then mid=n end end end
      elseif gap==0 and dice()<.7 then for n=q.n+1,q.n+2 do if sign[n%12] and not mid then mid=n end end
      elseif abs(gap)<=2 and gap~=0 and q.d>=3 and dice()<.5 then mid=q.n+(gap>0 and -1 or 1) if not sign[mid%12] then mid=mid+(gap>0 and -1 or 1) end end
      if mid then q.d=q.d-step out[#out+1]={t=q.t+q.d,d=step,n=mid,soft=true} end
    elseif q.d>=3 and not q.turn and dice()<.35 then q.turn=true end
  end
  return out
end
-- Return all notes of a piece in the order of their time. t and d are in steps from the start. round is the number of times that the game
-- played this piece, so a repeat sounds a little different.
local alone={'A'}
function M.compile(name,p,round)
  local dice=seeded(name..(round or 0))
  local out,bars={},{}
  local piece={notes=out,bars=bars,name=name,steps=0,marks={}}
  local key=p.key
  for _,entry in ipairs(p.form or alone) do
    local id,star,volume,parts=entry:match('^(%w+)(%*?)@?([%d.]*):?%s*(.*)$')
    local s=p[id]
    if not s then error(name..' has no part '..tostring(id)) end
    local sign,tonic=M.key(s.key or key)
    local scale={} for c,n in pairs(steps) do scale[(n+sign[c])%12]=true end
    volume=volume~='' and tonumber(volume) or 1
    local only,without
    for w in parts:gmatch('%S+') do if w:sub(1,1)=='-' then without=without or {} without[w:sub(2)]=true else only=only or {} only[w]=true end end
    local from=#bars+1
    local here={}
    local last=nil
    piece.marks[#piece.marks+1]={id=id,t=piece.steps,bar=from}
    for i,text in ipairs(split(s.chords,'|')) do
      local bar={t=0,len=s.bar or p.bar,chords={},sign=scale,tonic=tonic}
      for w in text:gmatch('%S+') do last=w~='%' and M.chord(w) or last bar.chords[#bar.chords+1]=last end
      bar.t=(i-1)*bar.len
      here[i]=bar
    end
    local start=piece.steps
    local long=#here*(s.bar or p.bar)
    local names={} for part in pairs(p.parts) do names[#names+1]=part end
    table.sort(names)
    for _,part in ipairs(names) do
      local def=p.parts[part]
      local own=s[part]
      local on=own~=false and (not only or only[part]) and not (without and without[part])
      if on and (own or def.pick or def.walk or def.beat or def.hold) then
        local rule=def
        local text=own
        if type(own)=='table' then rule=setmetatable(own,{__index=def}) text=own.abc end
        local list={}
        local function put(t,d,n,v,late,instrument) local q={t=t,d=d,n=n,v=v,late=late,as=instrument} list[#list+1]=q return q end
        if type(text)=='string' then
          local count,total
          list,count,total=M.read(text,sign)
          piece.read=piece.read or {}
          piece.read[#piece.read+1]={part=part,section=id,bars=count,want=s.bar or p.bar,total=total,long=long}
          if star=='*' and (part=='tune' or rule.varies) then list=vary(list,scale,dice) end
        else pattern(rule,here,put,dice) end
        local before
        for _,q in ipairs(list) do
          -- The first note of a bar is strong, the middle is less strong, and a phrase of four bars rises and falls.
          local len=s.bar or p.bar
          local place=q.t%len
          local bar=floor(q.t/len+1e-6)
          local middle=len/2%(p.beat or 2)==0 and abs(place-len/2)<.01
          local weight=place<.01 and 1.06 or middle and .97 or place%(p.beat or 2)<.01 and .92 or place%1<.01 and .87 or .8
          local arc=.9+.14*sin(pi*((q.t%(len*4))/(len*4)))
          local note={t=start+q.t,d=q.d,n=q.n+(rule.up or 0),part=part,def=rule,as=q.as or rule[1],late=q.late or 0,
            v=(q.v or 1)*weight*arc*volume*(rule.vol or 1)*(q.strong and 1.25 or 1)*(q.soft and .8 or 1)*(.94+.12*dice()),
            swing=(dice()-.5)*(rule.loose or p.loose or .014),turn=q.turn,short=q.short,grace=q.grace and q.grace+(rule.up or 0),bar=from+bar,strong=place<.01 or middle or nil,pass=q.pass}
          -- A note that follows without a gap is joined to the last one.
          if before and abs(before.t+before.d-note.t)<.01 and not before.short and before.n~=note.n then note.joined=true end
          before=note
          out[#out+1]=note
        end
      end
    end
    for _,bar in ipairs(here) do bar.t=bar.t+start bar.section=id bars[#bars+1]=bar end
    piece.steps=start+long
  end
  for i,q in ipairs(out) do q.order=i end
  table.sort(out,function(a,b) if a.t~=b.t then return a.t<b.t end return a.order<b.order end)
  return piece
end

-- Recordings ---------------------------------------------------------------------
-- The thread keeps the recordings of the pieces that it played last. room is the limit in bytes.
M.room=3584*1024
local tapes,waves,held,clock={},{},0,0
M.built=0                  -- The number of recordings that the thread made.
local function tape(name,note)
  local o=I.struck[name]
  -- A drum has one recording for each height, and a string one for three half tones.
  local base=o.kind=='string' and floor(note/3+.5)*3 or o.kind=='bar' and floor(note/4+.5)*4 or note
  local row=tapes[name]
  if not row then row={} tapes[name]=row end
  local q=row[base]
  clock=clock+1
  if not q then
    local data,n=I.record(name,base)
    q={data=data,n=n,bytes=n*2,name=name,base=base}
    row[base]=q
    held,M.built=held+q.bytes,M.built+1
    while held>M.room do
      local old
      for _,r in pairs(tapes) do for _,x in pairs(r) do if x~=q and (not old or x.used<old.used) then old=x end end end
      if not old then break end
      tapes[old.name][old.base]=nil held=held-old.bytes
    end
  end
  q.used=clock
  return q,2^((note-base)/12)
end
local function pair(name,note)
  local row=waves[name]
  if not row then row={} waves[name]=row end
  local q=row[note]
  if not q then local a,b=I.waves(name,note) q={a,b} row[note]=q end
  return q[1],q[2]
end
function M.held() return held end
function M.forget() tapes,waves,held={},{},0 end
-- Make the recordings of a piece before the game needs it.
function M.warm(name)
  local p=M.themes[name]
  if not p then return end
  for _,q in ipairs(M.piece(name,0).notes) do if I.struck[q.as] then tape(q.as,q.n) else pair(q.as,q.n) end end
end
-- The thread keeps the notes of the last pieces.
local books,order={},{}
function M.piece(name,round)
  local id=name..(round or 0)
  if not books[id] then
    books[id]=M.compile(name,M.themes[name],round) order[#order+1]=id
    if #order>6 then books[table.remove(order,1)]=nil end
  end
  return books[id]
end

-- The room -------------------------------------------------------------------
-- Eight loops of different length share their sound, as the walls of a room do. No loop is shorter than one part of the work.
local PART=512
local loops={613,719,839,947,1063,1187,1327,1499}
local RING=2048
local function newRoom()
  local r={at=0,low=ffi.new('float[8]'),out={},rings={}}
  for j=1,8 do r.rings[j]=ffi.new('float[?]',RING) r.out[j]=ffi.new('float[?]',PART) end
  r.sum=ffi.new('float[?]',PART)
  return r
end
local band=bit.band
local function room(r,send,left,right,time,damp)
  local sum=r.sum
  for from=0,BLOCK-1,PART do
    ffi.fill(sum,PART*4)
    for j=1,8 do
      local ring,out,d=r.rings[j],r.out[j],loops[j]
      local g=10^(-3*d/RATE/time)
      local low,at=r.low[j-1],r.at-d+RING*2
      for i=0,PART-1 do
        low=low+(ring[band(at+i,RING-1)]-low)*damp
        local v=low*g
        out[i]=v
        sum[i]=sum[i]+v
      end
      r.low[j-1]=low
    end
    for j=1,8 do
      local ring,out,at=r.rings[j],r.out[j],r.at
      local a,b=j%2==0 and .42 or 0,j%2==1 and .42 or 0
      if j>6 then a,b=.3,-.3 end
      local flip=j%4<2 and 1 or -1
      a,b=a*flip,b*flip
      for i=0,PART-1 do
        ring[band(at+i,RING-1)]=send[from+i]+out[i]-sum[i]*.25
        left[from+i]=left[from+i]+out[i]*a
        right[from+i]=right[from+i]+out[i]*b
      end
    end
    r.at=band(r.at+PART,RING-1)
  end
end

-- The player -------------------------------------------------------------------
local VOICES=40
local SLICE=64             -- The strength and the pitch change once in this many numbers.
local hiss=ffi.new('float[?]',16384)
do local s=77 for i=0,16383 do s=(s*16807)%2147483647 hiss[i]=s/1073741823.5-1 end end
local function newVoice() return {on=false,at=0,p=0,g=0,l1=0,l2=0} end
local Player={}
Player.__index=Player
function M.player()
  local q=setmetatable({voices={},left=ffi.new('float[?]',BLOCK),right=ffi.new('float[?]',BLOCK),send=ffi.new('float[?]',BLOCK),room=newRoom()},Player)
  for i=1,VOICES do q.voices[i]=newVoice() end
  return q
end
-- Start a piece. from is the step at which it starts, and round makes a repeat a little different. A piece that is not in the score
-- comes in def, and it starts at once.
function Player:play(name,round,from,def)
  self.def,self.name,self.piece=def or M.themes[name],name,def and M.compile(name,def,0) or M.piece(name,(round or 0)%3)
  self.pos,self.next,self.wait,self.fierce,self.wild,self.leave,self.over=from or 0,1,def and 0 or RATE*.09,false,false,nil,nil
  self.time=0
  local notes=self.piece.notes
  while notes[self.next] and notes[self.next].t<self.pos-1e-6 do self.next=self.next+1 end
  for _,v in ipairs(self.voices) do v.on=false end
  local r=self.room
  for j=1,8 do ffi.fill(r.rings[j],RING*4) r.low[j-1]=0 end
  self.dc1,self.dc2,self.dx1,self.dx2=0,0,0,0
end
-- The lord is in his last phase: from the next bar on, the tune is faster and two half tones higher, and more drums strike.
function Player:rage(on) self.wild=on end
-- The fight is over: the drums stop, and the rest becomes slower. The game fades the sound.
function Player:part(on) self.leave=on and (self.leave or 0) or nil end
-- Return the start of the section that plays now, so that a tune can go on there later.
function Player:place()
  local at=0
  for _,m in ipairs(self.piece.marks) do if m.t<=self.pos+.01 then at=m.t end end
  return at
end
local function free(voices)
  local old,age
  for i=1,VOICES do
    local v=voices[i]
    if not v.on then return v end
    -- The voice that is the most quiet goes first.
    local a=v.level*(v.gone and .2 or 1)
    if not old or a<age then old,age=v,a end
  end
  return old
end
local drumset={drum=true,kettle=true,rim=true,jingle=true,shaker=true}
function Player:strike(q,wait,sps,up,volume,note,long,bend)
  local def,name=q.def,q.as
  local v=free(self.voices)
  local n=(note or q.n)+(drumset[name] and 0 or up)
  v.on,v.wait,v.gone,v.level,v.age,v.part=true,floor(wait),false,volume,0,q.part
  local pan=def.pan or 0
  v.left,v.right,v.send=cos((pan+1)*pi/4)*1.2,sin((pan+1)*pi/4)*1.2,def.room or .3
  v.vol=volume
  local held=(long or q.d*(q.short and .5 or 1))/sps
  if I.struck[name] then
    local t,speed=tape(name,n)
    v.tape,v.size,v.step,v.p,v.shake=t.data,t.n-1,speed,0,nil
    -- A string rings on until the hand touches it.
    v.stay=drumset[name] and 1e9 or held+(def.ring or .5)*RATE
    v.fall=exp(-1/((def.ring and def.ring*.25 or .09)*RATE))
    v.g=volume*(I.struck[name].loud or 1)
  else
    local o=I.held[name]
    v.tape=nil
    v.a,v.b=pair(name,n)
    v.step=I.hertz(n)*I.TURN/RATE
    v.p,v.p2,v.p3=0,340,711
    v.g,v.kind=0,o
    local soft=q.joined and not long
    v.rise=1/(max(.012,o.rise*(soft and .45 or 1)*(def.rise or 1))*RATE)
    v.fall=exp(-SLICE/(o.fall*(def.fall or 1)*.35*RATE))
    v.stay=max(held-(soft and 0 or 0)-o.fall*.2*RATE,RATE*.05)
    v.env,v.phase=0,self.time*.7+n
    v.chiff=(o.chiff or 0)*(soft and .3 or 1)
    v.scoop=(o.scoop or 0)*(soft and .35 or 1)
    v.l1,v.l2,v.noise=0,0,floor(n*977+self.time*811)%16384
    v.swell=q.d>=3 and not long
    v.hz=I.hertz(n)
  end
  return v
end
-- Add the notes of a time to the voices.
function Player:start(q,wait,sps)
  local def=q.def
  if def.drums~=nil or drumset[q.as] then if self.leave then return end end
  if def.fierce and not self.fierce then return end
  if self.leave and q.t%2>.01 and def.pick then return end
  local up=self.fierce and 2 or 0
  local volume=q.v*(self.fierce and 1.06 or 1)
  wait=max(0,wait+(q.late+q.swing)*RATE-(I.held[q.as] and I.held[q.as].rise*.35*RATE or 0))
  if q.grace then
    self:strike(q,wait-.05*RATE,sps,up,volume*.6,q.grace,.055*RATE*sps)
    self:strike(q,wait+.012*RATE,sps,up,volume)
  elseif q.turn and q.d/sps>RATE*.22 then
    -- A turn: the note, the one above it, and the note again.
    local sign=self.piece.bars[q.bar].sign
    local above=q.n+(sign[(q.n+1)%12] and 1 or 2)
    self:strike(q,wait,sps,up,volume,q.n,.075*RATE*sps)
    self:strike(q,wait+.07*RATE,sps,up,volume*.75,above,.065*RATE*sps)
    local v=self:strike(q,wait+.135*RATE,sps,up,volume*.95)
    v.stay=v.stay-.135*RATE
  else self:strike(q,wait,sps,up,volume) end
end
local function plucked(v,left,right,send,from,to)
  local data,p,step,g,size=v.tape,v.p,v.step,v.g,v.size
  local l,r,e=v.left/32768,v.right/32768,v.send/32768
  local k=v.age>=v.stay and v.fall or 1
  for i=from,to-1 do
    local a=floor(p)
    if a>=size then v.on=false break end
    local s=(data[a]+(data[a+1]-data[a])*(p-a))*g
    left[i]=left[i]+s*l right[i]=right[i]+s*r send[i]=send[i]+s*e
    p=p+step
    g=g*k
  end
  v.p,v.g=p,g
  if k<1 and g<.0008 then v.on=false end
end
-- Read the soft and the loud wave of a tone and mix them.
local function turning(w1,w2,out,from,to,p,step,mix,dmix,g,dg)
  for i=from,to-1 do
    local a=floor(p)
    local f=p-a
    local x=w1[a]+(w1[a+1]-w1[a])*f
    local y=w2[a]+(w2[a+1]-w2[a])*f
    out[i]=out[i]+(x+(y-x)*mix)*g
    g,mix=g+dg,mix+dmix
    p=p+step
    if p>=1024 then p=p-1024 end
  end
  return p
end
local line=ffi.new('float[?]',BLOCK)
local function blown(v,left,right,send,from,to)
  local o=v.kind
  local age=v.age
  for i=from,to-1 do line[i]=0 end
  local at=from
  while at<to do
    local stop=min(to,at+SLICE)
    local n=stop-at
    local t=age/RATE
    if age>=v.stay then v.gone=true v.env=v.env*v.fall else v.env=min(1,v.env+n*v.rise) end
    local env=v.env
    -- A long note grows and fades, and its vibrato starts late.
    local body=env*env*(3-2*env)
    if v.swell then local u=min(1,age/v.stay) body=body*(.86+.2*sin(pi*min(1,u*1.15))) end
    local sh=o.shake
    local depth=sh[2]*min(1,max(0,(t-sh[3])*3.2))
    local wave=sin(v.phase+t*sh[1]*2*pi)
    local bend=depth*wave+.025*sin(t*2.3+v.phase*3)-v.scoop*exp(-t*38)
    local step=v.step*2^(bend/12)
    local g=body*v.vol*(1+depth*.5*wave)
    local mix=min(1,max(0,body*(.35+.75*min(1.1,v.vol))-.15+.2*wave*depth))
    local dg,dmix=(g-v.g)/n,(mix-(v.mix or 0))/n
    if age==0 then dmix=0 v.mix=mix end
    if o.many then
      local d=o.apart/12
      local sing=sin(t*3.1+v.phase)*.02/12
      v.p=turning(v.a,v.b,line,at,stop,v.p,step,v.mix,dmix,v.g*.6,dg*.6)
      v.p2=turning(v.a,v.b,line,at,stop,v.p2,v.step*2^(d*.5+sing+depth*sin(v.phase*2+t*sh[1]*5.7)/12),v.mix,dmix,v.g*.28,dg*.28)
      v.p3=turning(v.a,v.b,line,at,stop,v.p3,v.step*2^(-d*.5-sing+depth*sin(v.phase*3+t*sh[1]*6.8)/12),v.mix,dmix,v.g*.28,dg*.28)
    else v.p=turning(v.a,v.b,line,at,stop,v.p,step,v.mix,dmix,v.g,dg) end
    -- The breath sounds around the pitch, and it is loud at the start of a note.
    local air=o.breath*g+v.chiff*exp(-t*42)*v.vol*min(1,t*220)
    if air>.0004 then
      local w=2*sin(pi*min(v.hz*1.5,RATE*.16)/RATE)
      local low,mid,k=v.l1,v.l2,v.noise
      air=air*.34
      for i=at,stop-1 do
        k=band(k+1,16383)
        low=low+w*mid
        mid=mid+w*(hiss[k]*air-low-.5*mid)
        line[i]=line[i]+mid
      end
      v.l1,v.l2,v.noise=low,mid,k
    end
    v.g,v.mix=g,mix
    age,at=age+n,stop
    if v.gone and env<.002 then v.on=false break end
  end
  local l,r,e=v.left,v.right,v.send
  for i=from,at-1 do local s=line[i] left[i]=left[i]+s*l right[i]=right[i]+s*r send[i]=send[i]+s*e end
end
-- Write the next part of the piece into out, left and right in turn. Return true after the last sound of a piece.
function Player:render(out)
  local left,right,send=self.left,self.right,self.send
  ffi.fill(left,BLOCK*4) ffi.fill(right,BLOCK*4) ffi.fill(send,BLOCK*4)
  local p,piece=self.def,self.piece
  local notes=piece.notes
  local first=0
  -- One block can hold more than one bar line, so the tempo changes in parts of 256 numbers.
  for part=0,BLOCK-1,256 do
    local bar=piece.bars[min(#piece.bars,self.bar or 1)]
    local n=1
    -- The last bars of a piece become slower, and each phrase breathes.
    local sps=p.bpm*(p.beat or 2)/60/RATE
    local here=min(self.pos,piece.steps-.001)
    local len=p.bar
    local slow=not p.loop and max(0,1-(piece.steps-here)/(len*(p.slow or 2))) or 0
    sps=sps*(1-.34*slow*slow)*(1+(p.breath or .012)*sin(2*pi*here/(len*4)))
    if self.fierce then sps=sps/.84 end
    if self.leave then self.leave=self.leave+256/RATE sps=sps/(1+.12*self.leave) end
    if not self.over then
      local goal=self.pos+256*sps
      -- The last phase starts with a bar.
      if self.wild~=self.fierce and floor(goal/len)~=floor(self.pos/len) then self.fierce=self.wild end
      while notes[self.next] and notes[self.next].t<goal do
        local q=notes[self.next]
        self:start(q,self.wait+part+max(0,(q.t-self.pos)/sps),sps)
        self.next=self.next+1
      end
      self.pos=goal
      if goal>=piece.steps then
        if p.loop then
          -- A fight goes on from the bar that the piece names.
          local back=0
          if p.back then for _,m in ipairs(piece.marks) do if m.id==p.back then back=m.t break end end end
          self.pos,self.next=back+goal-piece.steps,1
          while notes[self.next] and notes[self.next].t<back-1e-6 do self.next=self.next+1 end
        else self.over=0 end
      end
    end
  end
  local busy=false
  for i=1,VOICES do
    local v=self.voices[i]
    if v.on then
      busy=true
      local from=0
      if v.wait>0 then from=min(BLOCK,v.wait) v.wait=v.wait-from end
      if from<BLOCK then
        if v.tape then plucked(v,left,right,send,from,BLOCK) else blown(v,left,right,send,from,BLOCK) end
        v.age=v.age+BLOCK-from
        v.level=v.g
      end
    end
  end
  local hall=p.hall or 1.3
  room(self.room,send,left,right,hall,p.damp or .5)
  -- A slow filter takes away what no speaker plays, and a peak bends before the limit.
  local loud=p.loud or 1
  local k=exp(-2*pi*45/RATE)
  local y1,y2,x1,x2=self.dc1,self.dc2,self.dx1,self.dx2
  for i=0,BLOCK-1 do
    local a,b=left[i]*loud,right[i]*loud
    y1=k*(y1+a-x1) x1=a
    y2=k*(y2+b-x2) x2=b
    local u,w=y1,y2
    if u>2.4 then u=2.4 elseif u<-2.4 then u=-2.4 end
    if w>2.4 then w=2.4 elseif w<-2.4 then w=-2.4 end
    out[i*2]=u*(27+u*u)/(27+9*u*u)*31000
    out[i*2+1]=w*(27+w*w)/(27+9*w*w)*31000
  end
  self.dc1,self.dc2,self.dx1,self.dx2=y1,y2,x1,x2
  self.time=self.time+BLOCK/RATE
  if self.over then
    self.over=self.over+BLOCK/RATE
    return self.over>1.5+hall*.8 and (not busy or self.over>6)
  end
  return false
end
-- Add the short piece def to the n numbers of x, for the sounds of foley.lua.
local soloist,page
function M.write(def,x,n,rate)
  soloist,page=soloist or M.player(),page or ffi.new('int16_t[?]',BLOCK*2)
  soloist:play('tune',0,0,def)
  local step,at,last,i=RATE/rate,0,0,0
  -- Read the sound at another rate: at is the place of the next number in this block.
  while i<n do
    soloist:render(page)
    while at<BLOCK and i<n do
      local k=floor(at)
      local a=k>0 and page[k*2-2]+page[k*2-1] or last
      x[i]=x[i]+(a+(page[k*2]+page[k*2+1]-a)*(at-k))/65536
      i,at=i+1,at+step
    end
    at,last=at-BLOCK,page[BLOCK*2-2]+page[BLOCK*2-1]
  end
end
return M
