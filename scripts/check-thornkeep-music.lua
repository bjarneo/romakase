-- Read the music of Thornkeep as a teacher of harmony does, play it without a speaker, and measure it.
-- Run from the repository root:
--   luajit scripts/check-thornkeep-music.lua [FOLDER] [NAME[,NAME...]]
-- With a folder, the script writes each piece as a WAV file. To name pieces without a folder, write '' in its place.
local ffi=require 'ffi'
package.path='games/thornkeep/?.lua;'..package.path
local floor,min,max,abs,log,exp,sqrt,pi=math.floor,math.min,math.max,math.abs,math.log,math.exp,math.sqrt,math.pi
love=love or {math={random=math.random}}
local folder,wanted=arg[1]~='' and arg[1] or nil,arg[2]
local Band,I=require 'band',require 'instruments'
local names={}
for name in pairs(Band.themes) do
  local ok=not wanted
  if wanted then for q in wanted:gmatch('[^,]+') do ok=ok or name:find('^'..q:gsub('%*','.*')..'$')~=nil end end
  if ok then names[#names+1]=name end
end
table.sort(names)
local failed,hints=0,0
local function fail(name,text,...) failed=failed+1 print(('FAILED: %s: '..text):format(name,...)) end
local letters={[0]='C','C#','D','Eb','E','F','F#','G','Ab','A','Bb','B'}
local function say(n) return letters[n%12]..floor(n/12)-1 end

-- Limits -----------------------------------------------------------------------
-- The lowest and the highest note of each instrument.
local range={lute={38,81},harp={36,89},psaltery={52,91},virginal={40,84},bass={28,62},bell={45,86},glass={60,96},recorder={65,91},whistle={62,88},fiddle={55,88},viol={34,72},strings={43,86},gurdy={36,81},pipe={57,84},horn={43,74},choir={48,81},men={34,62},organ={36,84}}
local LONG,SHORT=175,38      -- The seconds of a piece.
local LOUD,EVEN=-21,1.6      -- The loudness of each piece in decibels, and how far one piece can be from it.
local CLASH=.06              -- The part of the strong beats that may hold a note outside the chord.
local ROOM=4*1024            -- Kilobytes of the recordings of one piece.
local WORK=.05               -- The part of one second that this computer needs for one second of music.

-- The score --------------------------------------------------------------------
local function read(name)
  local def=Band.themes[name]
  local ok,p=pcall(Band.compile,name,def,0)
  if not ok then fail(name,'%s',p) return end
  for _,r in ipairs(p.read or {}) do
    for i,n in ipairs(r.bars) do if abs(n-r.want)>1e-6 then fail(name,'bar %d of %s in section %s has %.2f steps, not %d',i,r.part,r.section,n,r.want) end end
    if abs(r.total-r.long)>1e-6 then fail(name,'%s in section %s has %.2f steps, not %d',r.part,r.section,r.total,r.long) end
  end
  local strong,wrong,seen=0,0,{}
  for _,q in ipairs(p.notes) do
    local limit=range[q.as]
    if limit and (q.n<limit[1] or q.n>limit[2]) and not seen[q.part..q.n] then seen[q.part..q.n]=true fail(name,'%s plays %s in bar %d, which the %s does not have',q.part,say(q.n),q.bar,q.as) end
    local bar=p.bars[q.bar]
    if limit and q.strong and not q.def.fierce then
      local c=bar.chords[min(#bar.chords,floor((q.t-bar.t)/bar.len*#bar.chords+1e-6)+1)]
      strong=strong+1
      -- An open fifth takes either third.
      local third=#c.tones==2 and ((q.n-c.root)%12==3 or (q.n-c.root)%12==4)
      if not c.has[q.n%12] and q.n%12~=c.bass and not third then
        wrong=wrong+1
        local key='x'..bar.section..q.part..(q.t-bar.t)..q.n..c.name
        if not seen[key] then seen[key]=true hints=hints+1 print(('  %s: %s plays %s over %s in bar %d, section %s'):format(name,q.part,say(q.n),c.name,q.bar,bar.section)) end
      end
    end
  end
  if wrong>strong*CLASH then fail(name,'%d of %d strong notes do not belong to their chord',wrong,strong) end
  -- Two voices that start together must not lie a half tone or a small ninth apart, and they must not move in octaves or fifths.
  local rows,times={},{}
  for _,q in ipairs(p.notes) do if range[q.as] and not q.def.fierce then
    local t=floor(q.t*12+.5)
    if not rows[t] then rows[t]={} times[#times+1]=t end
    table.insert(rows[t],q)
  end end
  for _,t in ipairs(times) do
    local row=rows[t]
    for a=1,#row do for b=a+1,#row do
      local x,y=row[a],row[b]
      local gap=abs(x.n-y.n)
      if x.part~=y.part and (gap==1 or gap==13) and not x.pass and not y.pass and (x.strong or min(x.d,y.d)>=2) then
        local key='h'..x.part..y.part..x.n..y.n..p.bars[x.bar].section
        if not seen[key] then seen[key]=true fail(name,'%s and %s play %s and %s in bar %d, section %s',x.part,y.part,say(x.n),say(y.n),x.bar,p.bars[x.bar].section) end
      end
    end end
  end
  local function voice(part)
    local q={}
    for _,n in ipairs(p.notes) do if n.part==part then q[#q+1]=n end end
    return q
  end
  local function moves(one,two)
    local a,b=voice(one),voice(two)
    local at={} for i,q in ipairs(b) do at[floor(q.t*12+.5)]=i end
    for i=2,#a do
      local j=at[floor(a[i].t*12+.5)]
      if j and j>1 and at[floor(a[i-1].t*12+.5)]==j-1 and a[i].n~=a[i-1].n and p.bars[a[i].bar].section==p.bars[a[i-1].bar].section then
        local g1,g2=a[i-1].n-b[j-1].n,a[i].n-b[j].n
        if g1==g2 and (g1%12==0 or abs(g1)%12==7) and g1~=0 and not b[j-1].pass and not b[j].pass then
          local key='p'..one..two..a[i].bar%8
          if not seen[key] then seen[key]=true fail(name,'%s and %s move in %s in bar %d, section %s',one,two,g1%12==0 and 'octaves' or 'fifths',a[i].bar,p.bars[a[i].bar].section) end
        end
      end
    end
  end
  moves('tune','second') moves('tune','bass') moves('second','bass')
  -- A piece ends on its first tone.
  local last=p.bars[#p.bars]
  local c=last.chords[#last.chords]
  if not def.loop and not def.open then
    if c.root~=last.tonic then fail(name,'the last chord is %s',c.name) end
    local tune for _,q in ipairs(p.notes) do if (q.part=='tune' or q.part=='second') and q.bar==#p.bars then tune=q end end
    if tune and not c.has[tune.n%12] then fail(name,'the last note is %s',say(tune.n)) end
  end
  return p
end

-- The sound --------------------------------------------------------------------
local function wav(path,rows,count)
  local bytes=count*Band.BLOCK*4
  local head=ffi.new('uint32_t[11]',0x46464952,36+bytes,0x45564157,0x20746d66,16,0x20001,Band.RATE,Band.RATE*4,0x100004,0x61746164,bytes)
  local f=assert(io.open(path,'wb'))
  f:write(ffi.string(head,44)) for i=1,count do f:write(rows[i]) end f:close()
end
-- The loudness follows the ear: a filter takes away the low tones, and quiet parts of a piece do not count.
local function gauge()
  local hop=floor(Band.RATE*.4)
  local q={sum=0,n=0,rows={}}
  local x1,y1,lift=0,0,0
  local k=exp(-2*pi*90/Band.RATE)
  function q.add(l,r)
    local v=(l+r)/65536
    y1=k*(y1+v-x1) x1=v
    lift=lift+(y1-lift)*.35
    local w=y1+(y1-lift)*.58
    q.sum,q.n=q.sum+w*w,q.n+1
    if q.n==hop then q.rows[#q.rows+1]=q.sum/hop q.sum,q.n=0,0 end
  end
  function q.result()
    local function mean(limit) local s,n=0,0 for _,v in ipairs(q.rows) do if v>limit then s,n=s+v,n+1 end end return s/max(1,n) end
    return 10*math.log10(mean(mean(1e-7)*.1)+1e-12)
  end
  return q
end
if folder then os.execute(('mkdir -p %q'):format(folder)) end
print(('%-20s %6s %6s %6s %6s %6s %6s %6s %6s'):format('piece','sec','steps','notes','loud','peak','KB','ms/s','worst'))
local out=ffi.new('int16_t[?]',Band.BLOCK*2)
local all,slowest,total=0,0,0
for _,name in ipairs(names) do
  local p=read(name)
  if p then
    local def=Band.themes[name]
    local before=Band.held()
    -- Only the recordings of this piece count.
    Band.forget()
    local player=Band.player()
    player:play(name,0)
    local meter=gauge()
    local peak,rows,n,time,worst=0,{},0,0,0
    local last=0
    local most=def.loop and floor(60*Band.RATE/Band.BLOCK) or floor(240*Band.RATE/Band.BLOCK)
    local over=false
    while not over and n<most do
      local t=os.clock()
      over=player:render(out)
      t=os.clock()-t
      time,worst=time+t,max(worst,t)
      n=n+1
      for i=0,Band.BLOCK-1 do
        local l,r=out[i*2],out[i*2+1]
        peak=max(peak,abs(l),abs(r))
        meter.add(l,r)
      end
      if folder then rows[n]=ffi.string(out,Band.BLOCK*4) end
      last=max(abs(out[Band.BLOCK*2-1]),abs(out[Band.BLOCK*2-2]))
    end
    local seconds=n*Band.BLOCK/Band.RATE
    local loud=meter.result()
    local held=Band.held()/1024
    all,total,slowest=all+seconds,total+time,max(slowest,worst)
    print(('%-20s %6.1f %6d %6d %6.1f %6.2f %6.0f %6.1f %6.1f'):format(name,seconds,p.steps,#p.notes,loud,peak/32768,held,time/seconds*1000,worst*1000))
    if abs(loud-LOUD)>EVEN then fail(name,'the loudness is %.1f dB, not %d. Set loud=%.2f',loud,LOUD,(def.loud or 1)*10^((LOUD-loud)/20)) end
    if peak/32768>.93 then fail(name,'the peak is %.2f',peak/32768) end
    if not def.loop and (seconds>LONG or seconds<SHORT) then fail(name,'the piece has %.0f seconds',seconds) end
    if not def.loop and last>60 then fail(name,'the end is not silent: %d',last) end
    if held>ROOM then fail(name,'the recordings take %.0f KB',held) end
    if folder then wav(folder..'/'..name..'.wav',rows,n) end
  end
end
print(('%d pieces, %.0f seconds. One second of music takes %.1f ms, and the slowest part %.1f ms. %s'):format(#names,all,total/max(1,all)*1000,slowest*1000,failed==0 and 'The music keeps the limits.' or failed..' checks failed.'))
if total/max(1,all)>WORK then fail('all','the work is %.3f of the time',total/all) end
os.exit(failed==0 and 0 or 1)
