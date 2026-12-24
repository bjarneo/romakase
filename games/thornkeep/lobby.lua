-- The screens before play: the list of the heroes, and the making of a new one with a name that the player writes.
local L={mode='title'}
local g=love.graphics
local floor,min,max,abs=math.floor,math.min,math.max,math.abs
local X,G,M,H,A,U,F,Board=require 'data',require 'game',require 'deeds',require 'hero',require 'audio',require 'ui',require 'folio',require 'board'
local gold,white,dim,cream,red,green='ffdb87','fff3ce','a8977c','ffe8a0','ff8a7a','9ae05a'
local rnd=love.math.random
local begin                  -- Start the realm. It gets a save, or the calling and the style of a new hero.
local clock=0
local function sound(s) G.sound(s) end

-- Figures. body shows the whole person, and face the head from near.
local body={x=0,y=0,side=7,card={camera=12}}
local face={x=0,y=0,side=7.5,card={camera=12}}
local function stage(x,y,w,h)
  g.setColor(.04,.025,.015,.6) g.rectangle('fill',x,y,w,h,3)
  g.setColor(.6,.48,.36,.28) g.rectangle('fill',x+1,y+1,w-2,h-2,2.5)
  g.setColor(1,.86,.6,.07) g.ellipse('fill',x+w/2,y+h*.5,w*.42,h*.44)
end
local function whole(look,x,y,w,h,k,pale)
  stage(x,y,w,h)
  g.setColor(.02,.01,.01,.45) g.ellipse('fill',x+w/2,y+h*.905,w*.27,w*.09)
  if pale then g.setColor(.6,.72,.86) else g.setColor(1,1,1) end
  F.figure(body,look,x+2,y+2,w-4,h-4,.92,k,clock)
end

-- The list of the heroes -----------------------------------------------------------------
local list,free,sel,ask={},nil,1,nil
local looks={}
local function rows() return #list+2 end
function L.open(keep)
  list,free=M.heroes()
  looks,ask={},nil
  sel=min(keep and sel or 1,rows())
  L.mode='title'
end
local function lookOf(c)
  if not c or c.broken then return end
  if not looks[c.slot] then looks[c.slot]=H.fallen{style=c.style,gear=c.gear} end
  return looks[c.slot]
end

-- A new hero -----------------------------------------------------------------------------
local names={'Alva','Bryn','Corin','Dagny','Eskil','Freya','Gorm','Hedda','Ivar','Juna','Kaia','Leif','Mira','Njord','Oda','Perrin','Runa','Sten','Tove','Ulf','Vera','Ylva','Aslaug','Brage','Eira','Frode','Gyda','Halvard','Idunn','Jorunn','Ketil','Liv','Magnhild','Orm','Ragna','Sindre','Torvald','Vigdis'}
local fields={{'name','Name'},{'calling','Calling'},{'skin','Skin'},{'face','Face'},{'eye','Eyes'},{'cut','Hair'},{'hair','Hair colour',board=true},{'beard','Beard'},{'shirt','Clothes',board=true},{'voice','Voice'},{'begin','Begin the journey'}}
local new                    -- The hero in work. style holds what goes into the realm.
local skins                  -- The numbers of the skins from light to dark.
local picker                 -- The open board of colours.
local pen                    -- The open sheet for the name.
local function bright(c) return floor(c/65536)*.3+floor(c/256)%256*.59+c%256*.11 end
local function dress()
  local gear=G.clad(new.calling,new.style)
  new.look=H.fallen{style=new.style,gear=gear}
  -- The picture of the head shows the hair, so it has no hat.
  gear.head=nil
  new.bare=H.fallen{style=new.style,gear=gear}
end
local function chance()
  local s=new.style
  local tones=#H.skins
  s.skin,s.face,s.eye,s.cut,s.hair,s.shirt=rnd(tones),rnd(#H.faces),rnd(#H.eyes),rnd(#H.cuts),rnd(#H.hairs),rnd(#H.shirts)
  s.beard=max(1,rnd(-#H.beards,#H.beards))
  s.hue,s.tint=nil,nil
  local dyes=Board.dyes()
  local function any() local q=dyes[rnd(#dyes)] return q[rnd(#q)].id end
  if rnd(4)==1 then s.hue=any() end
  if rnd(2)==1 then s.tint=any() end
  dress()
end
local function create()
  if not skins then skins={} for i=1,#H.skins do skins[i]=i end table.sort(skins,function(a,b) return bright(H.skins[a])>bright(H.skins[b]) end) end
  new={sel=1,calling=1,style={name=names[rnd(#names)],voice=rnd(2)}}
  chance()
  for i=1,2 do A.near(G.heroVoice{voice=i}) end
  body.side,face.side=7,7.5
  picker,pen=nil,nil
  L.mode='create'
end
local function place(t,v) for i,q in ipairs(t) do if q==v then return i end end return 1 end
local function step(n,d,count) return (n-1+d)%count+1 end
-- Change one row by one step.
local function turn(id,d)
  local s=new.style
  if id=='name' then s.name=names[step(place(names,s.name),d,#names)]
  elseif id=='calling' then new.calling=step(new.calling,d,#X.callings)
  elseif id=='skin' then s.skin=skins[step(place(skins,s.skin),d,#skins)]
  elseif id=='face' then s.face=step(s.face,d,#H.faces)
  elseif id=='eye' then s.eye=step(s.eye,d,#H.eyes)
  elseif id=='cut' then s.cut=step(s.cut,d,#H.cuts)
  elseif id=='beard' then s.beard=step(s.beard,d,#H.beards)
  -- Left and right go through the natural colours. The board holds the dyes.
  elseif id=='hair' then s.hair=s.hue and s.hair or step(s.hair,d,#H.hairs) s.hue=nil
  elseif id=='shirt' then s.shirt=s.tint and s.shirt or step(s.shirt,d,#H.shirts) s.tint=nil
  elseif id=='voice' then s.voice=3-(s.voice or 1) sound(G.heroVoice(s)..'_blow') return
  else return end
  sound 'move'
  dress()
end
local function openBoard(id)
  local s=new.style
  local hair=id=='hair'
  local columns=Board.plain(hair and H.hairs or H.shirts,hair and 'Shade' or 'Plain')
  for _,q in ipairs(Board.dyes()) do columns[#columns+1]=q end
  local dye,plain=hair and 'hue' or 'tint',hair and 'hair' or 'shirt'
  picker={board=Board.new(columns),dye=dye,plain=plain,old={s[dye],s[plain]},name=hair and 'Hair colour' or 'Colour of the clothes'}
  picker.board:find(function(c) if s[dye] then return c.id==s[dye] end return c.plain==s[plain] end)
end
local function choose()
  local c,s=picker.board:cell(),new.style
  if c.plain then s[picker.dye],s[picker.plain]=nil,c.plain else s[picker.dye]=c.id end
  dress()
end

-- The name. A gamepad writes with a sheet of letters, and a keyboard writes at once.
local sheet={'ABCDEFGHIJ','KLMNOPQRST','UVWXYZ\'-.',' '}
local LONG=14
local function letters(s) local l={} for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do l[#l+1]=ch end return l end
local function tidy(s) return (s:gsub('%s+',' '):gsub('^ ',''):gsub(' $','')) end
-- The key that opens the sheet also sends its letter, and that letter does not count. The next key ends this.
local function openPen() pen={text=new.style.name,col=1,row=1,low=true,fresh=true} if love.keyboard.setTextInput then love.keyboard.setTextInput(true) end end
local function closePen(keep)
  local s=tidy(pen.text)
  -- The first letter of a name is a capital, also from a keyboard.
  if keep and s:find('%a') then new.style.name=s:gsub('^%l',string.upper) elseif keep then sound 'deny' return end
  if love.keyboard.setTextInput then love.keyboard.setTextInput(false) end
  pen=nil
  sound(keep and 'select' or 'move')
end
local function add(ch)
  local l=letters(pen.text)
  -- A name starts with a letter, and two spaces never follow each other.
  if #l>=LONG or not F.font:hasGlyphs(ch) or ch=='%' or #l==0 and not ch:find('%a') or ch==' ' and l[#l]==' ' then sound 'deny' return end
  pen.text=pen.text..ch
  sound 'move'
end
local function erase() local l=letters(pen.text) if #l==0 then sound 'deny' return end l[#l]=nil pen.text=table.concat(l) sound 'move' end
-- The sheet shows small letters after the first one of a word.
local function small() local l=letters(pen.text) return pen.low and #l>0 and l[#l]~=' ' and l[#l]~='-' end
local keys={{'Space',function() add ' ' end},{'Delete',erase},{'Done',function() closePen(true) end}}
local function penPress(b)
  local last=#sheet
  if b=='up' or b=='down' then
    local from=pen.row
    pen.row=(pen.row-1+(b=='up' and -1 or 1))%last+1
    -- The last row has three wide keys below ten letters.
    if pen.row==last and from~=last then pen.col=min(3,floor((pen.col-1)/3.4)+1) elseif from==last and pen.row~=last then pen.col=({2,5,9})[pen.col] end
    pen.col=min(pen.col,pen.row==last and 3 or #sheet[pen.row])
    sound 'move'
  elseif b=='left' or b=='right' then
    pen.col=step(pen.col,b=='left' and -1 or 1,pen.row==last and 3 or #sheet[pen.row]) sound 'move'
  elseif b=='a' then
    if pen.row==last then keys[pen.col][2]() else local ch=sheet[pen.row]:sub(pen.col,pen.col) add(small() and ch:lower() or ch) end
  elseif b=='b' then if pen.text=='' then closePen(false) else erase() end
  elseif b=='x' then pen.low=not pen.low sound 'move'
  elseif b=='y' then pen.text=names[rnd(#names)] sound 'move'
  elseif b=='start' then closePen(true) end
end
-- A keyboard writes into the open sheet. Return true when the key is used.
function L.key(k)
  if not pen then return false end
  pen.fresh=nil
  if k=='backspace' then erase() elseif k=='return' or k=='kpenter' then closePen(true) elseif k=='escape' then closePen(false)
  elseif k=='up' or k=='down' or k=='left' or k=='right' then penPress(k) end
  return true
end
function L.text(t) if pen and not pen.fresh then add(t) end end

-- Buttons -----------------------------------------------------------------------------------
local function pressTitle(b)
  local n=rows()
  if ask then
    if b=='a' then
      if M.forget(ask.slot) then sound 'fizzle' else sound 'deny' end
      L.open(true)
    elseif b=='b' then ask=nil sound 'move' end
    return
  end
  local c=list[sel]
  if b=='up' or b=='down' then sel=step(sel,b=='up' and -1 or 1,n) body.side=7 sound 'move'
  elseif (b=='left' or b=='right') and c then body.side=(body.side+(b=='left' and 1 or -1))%8 sound 'move'
  elseif b=='x' and c then ask=c sound 'select'
  elseif b=='a' or b=='start' then
    if c then
      local save=not c.broken and M.load(c.slot)
      if save then sound 'select' begin(save) else sound 'deny' end
    elseif sel==n then sound 'select' love.event.quit()
    elseif free then sound 'select' create()
    else sound 'deny' end
  end
end
local function finish()
  local s={} for k,v in pairs(new.style) do s[k]=v end
  -- The first save of the new hero must not become the backup of another one.
  M.slot,M.saved=free,nil
  begin(nil,new.calling,s)
end
local function pressCreate(b)
  if pen then return penPress(b) end
  if picker then
    if picker.board:press(b) then sound 'move' choose()
    elseif b=='x' then body.side,face.side=(body.side+1)%8,(face.side+1)%8 sound 'move'
    elseif b=='a' or b=='start' then picker=nil sound 'select'
    elseif b=='b' then new.style[picker.dye],new.style[picker.plain]=picker.old[1],picker.old[2] picker=nil dress() sound 'move' end
    return
  end
  local f=fields[new.sel]
  if b=='up' or b=='down' then new.sel=step(new.sel,b=='up' and -1 or 1,#fields) sound 'move'
  elseif b=='left' or b=='right' then turn(f[1],b=='left' and -1 or 1)
  elseif b=='x' then body.side,face.side=(body.side+1)%8,(face.side+1)%8 sound 'move'
  elseif b=='y' then chance() sound 'move'
  elseif b=='start' or b=='a' and f[1]=='begin' then finish()
  elseif b=='a' then
    if f[1]=='name' then openPen() sound 'select' elseif f.board then openBoard(f[1]) sound 'select' else new.sel=new.sel+1 sound 'move' end
  elseif b=='b' then L.open(true) sound 'move' end
end
function L.press(b) if L.mode=='title' then pressTitle(b) else pressCreate(b) end end
-- True while the sheet for the name is open, so that the letters of a keyboard are no buttons.
function L.writes() return pen~=nil end

-- Pictures ----------------------------------------------------------------------------------
local function button(s,on,x,y,w)
  g.push() g.scale(.5)
  F.draw(on and 'active' or 'tab',2*x-w,2*y,w*2,35)
  F.label(s,2*x,2*y+17,on and 'ffdb87' or 'fff3ce',F.gilt)
  g.pop()
end
local function hints(l,x,y) for _,q in ipairs(l) do x=U.hint(q[1],q[2],x,y) end end
local function drawTitle(vw,vh)
  g.setColor(.06,.035,.02,.46) g.rectangle('fill',0,0,vw,vh)
  local few=#list==0
  -- The list needs the room below the logo.
  local tag=few and floor(vh*.4) or floor(vh*.27)
  g.push() g.scale(.5)
  F.logo(vw,2*tag-12,2*tag-22)
  F.label('An open realm of steel, spells and fate',vw,2*tag,'fff3ce',F.gilt)
  g.pop()
  if few then
    button('New hero',sel==1,vw/2,floor(vh*.51)+21,84) button('Quit',sel==2,vw/2,floor(vh*.51)+42,84)
    U.hint('a','Select',6,vh-13)
    return
  end
  local tw=min(vw-16,344)
  local x,y=floor((vw-tw)/2),tag+14
  local h=min(vh-y-18,max(140,rows()*17+14))
  local box=min(108,floor(tw*.34))
  local wide=tw-box-6
  U.panel(x,y,wide,h)
  local line=17
  local fits=floor((h-12)/line)
  local from=max(0,min(sel-math.ceil(fits/2),rows()-fits))
  for k=1,fits do
    local i=k+from
    if i>rows() then break end
    local ry=y+7+(k-1)*line
    local on=i==sel
    if on then U.color('78502a') g.rectangle('fill',x+6,ry-1,wide-12,line-2) U.color(gold) g.rectangle('fill',x+6,ry-1,2,line-2) end
    local c=list[i]
    if c then
      local right=c.broken and '' or c.calling..', day '..c.day
      U.text(U.kit.fit(c.name,wide-26-U.width(right)),x+13,ry+3,on and white or cream)
      U.text(right,x+wide-12,ry+3,on and cream or dim,'r')
    elseif i==rows() then U.text('Quit',x+13,ry+3,on and white or cream)
    else U.text('New hero',x+13,ry+3,free and green or dim) if not free then U.text('The list is full',x+wide-12,ry+3,dim,'r') end end
  end
  local c=list[sel]
  if c and not c.broken then whole(lookOf(c),x+wide+6,y,box,h,min(1.7,h/82),c.shade) else stage(x+wide+6,y,box,h) end
  if ask then
    local pw=min(vw-20,280)
    local px,py=floor((vw-pw)/2),floor(vh/2-26)
    U.panel(px,py,pw,52)
    U.text(ask.broken and 'Delete this save?' or 'Delete '..ask.name..' and the realm of this hero?',vw/2,py+10,gold,'c')
    U.text('Nobody can undo this in the game.',vw/2,py+22,cream,'c')
    hints({{'a','Delete'},{'b','Keep'}},px+pw/2-48,py+36)
  else hints(c and {{'a',c.broken and 'Select' or 'Play'},{'x','Delete'}} or {{'a','Select'}},6,vh-13) end
end
local function colourOf(id)
  local s=new.style
  if id=='skin' then return H.skins[s.skin] elseif id=='eye' then return H.eyes[s.eye][2] elseif id=='hair' then return H.hairOf(s) elseif id=='shirt' then return H.shirtOf(s) end
end
local function wordOf(id)
  local s=new.style
  if id=='name' then return s.name elseif id=='calling' then return X.callings[new.calling].name
  elseif id=='skin' then return 'Tone '..place(skins,s.skin) elseif id=='face' then return H.faces[s.face].name elseif id=='eye' then return H.eyes[s.eye][1]
  elseif id=='cut' then return H.cuts[s.cut] elseif id=='beard' then return H.beards[s.beard]
  elseif id=='hair' then return s.hue and X.dyes[s.hue].name or 'Shade '..s.hair elseif id=='shirt' then return s.tint and X.dyes[s.tint].name or 'Plain '..s.shirt
  elseif id=='voice' then return s.voice==2 and 'High' or 'Low' end
end
local function drawPen(x,y,w)
  U.text('Write the name',x+10,y+8,gold)
  U.color('1c1214') g.rectangle('fill',x+10,y+22,w-20,16,2)
  U.color(gold,.5) g.rectangle('line',x+10.5,y+22.5,w-21,15,2)
  local s=pen.text
  U.text(s,x+16,y+27,white)
  if clock%1<.6 then U.color(gold) g.rectangle('fill',x+17+U.width(s),y+26,1,9) end
  local l=letters(s)
  U.text(#l..'/'..LONG,x+w-15,y+27,dim,'r')
  local k=floor((w-20)/10)
  local low=small()
  for r,row in ipairs(sheet) do
    local ry=y+46+(r-1)*17
    if r==#sheet then
      local kw=floor((w-20)/3)
      for i,q in ipairs(keys) do
        local kx=x+10+(i-1)*kw
        local on=pen.row==r and pen.col==i
        U.color(on and '78502a' or '3a2618') g.rectangle('fill',kx,ry,kw-2,15,2)
        U.text(q[1],kx+(kw-2)/2,ry+4,on and white or cream,'c')
      end
    else
      for i=1,#row do
        local ch=row:sub(i,i)
        local kx=x+10+(i-1)*k
        local on=pen.row==r and pen.col==i
        U.color(on and '78502a' or '2a1c18') g.rectangle('fill',kx,ry,k-2,15,2)
        U.text(low and ch:lower() or ch,kx+(k-2)/2,ry+4,on and white or cream,'c')
      end
    end
  end
  U.text('A keyboard writes here too.',x+10,y+120,dim)
end
local function drawCreate(vw,vh)
  g.setColor(.06,.035,.02,.5) g.rectangle('fill',0,0,vw,vh)
  local pw,ph=min(vw-8,380),min(vh-4,236)
  local x,y=floor((vw-pw)/2),floor((vh-ph)/2)
  U.panel(x,y,pw,ph)
  local side=max(96,floor(pw*.32))
  local wide=pw-side-14
  local c=X.callings[new.calling]
  local fx=x+wide+8
  if pen then drawPen(x,y,wide)
  elseif picker then
    U.text(picker.name,x+10,y+8,gold)
    local b=picker.board
    local k=min(13,floor((wide-14)/#b.columns))
    b:draw(x+10,y+26,k,13,true)
    local _,bh=b:size(k,13)
    local cell=b:cell()
    Board.swatch(cell.c,x+10,y+34+bh,26,14)
    U.text(cell.name,x+42,y+37+bh,white)
    U.text(b.columns[b.col].name,x+10,y+56+bh,dim)
    for i,t in ipairs(U.wrap(picker.dye=='hue' and 'A weaver can dye your hair again later, also with a rare dye.' or 'A weaver can dye each piece of your clothes later.',wide-16)) do U.text(t,x+10,y+60+bh+i*11,dim) end
  else
    U.text('Who walks into Rowanmere?',x+10,y+8,gold)
    for i,f in ipairs(fields) do
      local ry=y+10+i*12
      local on=i==new.sel
      if on then U.color('78502a') g.rectangle('fill',x+7,ry-2,wide-4,12) U.color(gold) g.rectangle('fill',x+7,ry-2,2,12) end
      U.text(f[2],x+13,ry,f[1]=='begin' and green or 'fff8df')
      local s,q=wordOf(f[1]),colourOf(f[1])
      if s then
        local more=f[1]=='name' or f.board
        s=(on and '< ' or '')..s..(on and (more and ' > '..U.key('a') or ' >') or '')
        U.text(s,x+wide-2,ry,cream,'r')
        if q then Board.swatch(q,x+wide-14-U.width(s),ry,9,8) end
      end
    end
    local ty=y+158
    U.text(c.text,x+10,ty,green)
    U.text(('Might %d   Grace %d   Wit %d'):format(c.might,c.grace,c.wit),x+10,ty+11,'d8cce4')
    local s={} for _,k in ipairs(X.skills) do if c.skills[k.id] then s[#s+1]=k.name..' '..c.skills[k.id] end end
    U.lines({{table.concat(s,', ')},{'You can learn every skill later.','a89cb8'}},x+10,ty+23,wide-6,34)
  end
  -- The head from near, and the whole person below it.
  local fh=floor((ph-26)*.4)
  stage(fx,y+8,side-2,fh)
  g.setColor(1,1,1)
  F.figure(face,new.bare,fx+2,y+10,side-6,fh-4,2.18,2.2,clock)
  whole(new.look,fx,y+12+fh,side-2,ph-32-fh,1.35)
  hints(pen and {{'a','Write'},{'b','Delete'},{'x',pen.low and 'Capitals' or 'Small'},{'y','Other name'},{'start','Done'}} or picker and {{'a','Take'},{'x','Turn'},{'b','Back'}}
    or {{'a',(fields[new.sel][1]=='name' and 'Write') or fields[new.sel].board and 'Colours' or 'Next'},{'x','Turn'},{'y','Chance'},{'b','Back'}},x+8,y+ph-13)
end
function L.draw(vw,vh,t) clock=t if L.mode=='title' then drawTitle(vw,vh) else drawCreate(vw,vh) end end
function L.start(fn) begin=fn end
-- Read the state for a test.
function L.state() return {list=list,free=free,sel=sel,ask=ask,new=new,picker=picker,pen=pen} end
return L
