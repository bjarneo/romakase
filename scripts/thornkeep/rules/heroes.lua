-- The heroes before play: the list with a save for each one, the name that the player writes, the colours and the first clothes.
return function(kit)
  local G,M,X,check=kit.G,kit.M,kit.X,kit.check
  local files={}
  local fs={read=function(n) return files[n] end,write=function(n,t) files[n]=t return true end,remove=function(n) files[n]=nil return true end,getInfo=function(n) return files[n] and {type='file'} or nil end}
  local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
  local old=love
  love=setmetatable({filesystem=fs,math={random=math.random},keyboard={}},{__index=function() return stub end})
  local H=require 'hero'
  local U,L=require 'ui',require 'lobby'
  require('folio').font={hasGlyphs=function(_,ch) return #ch==1 and ch:byte()>31 and ch:byte()<127 or ch=='×' end}
  local begun
  L.start(function(save,calling,style) begun={save=save,calling=calling,style=style} if save then M.unpack(save) else G.new(calling,style) end M.save() end)
  local function press(...) for _,b in ipairs{...} do L.press(b) end end
  local function state() return L.state() end
  local function row(n) while state().new.sel~=n do press 'down' end end

  -- The first hero.
  L.open() check('an empty list',#state().list==0 and state().free==1)
  press 'a' check('the screen of a new hero',L.mode=='create' and state().new.style.name~='')
  press 'a' check('the sheet of letters',L.writes())
  for _=1,20 do L.key 'backspace' end check('an empty name',state().pen.text=='')
  press 'start' check('a name needs a letter',L.writes())

  L.text '-' L.text ' ' L.text '7' check('a name starts with a letter',state().pen.text=='')
  for c in ('torunn  of 2 Rowanmere'):gmatch '.' do L.text(c) end
  check('at most 14 letters and one space',state().pen.text=='torunn of 2 Ro',state().pen.text)
  L.text '\195\134' L.key 'backspace' L.text '\195\134' check('no letter without a picture',state().pen.text=='torunn of 2 R',state().pen.text)
  for _=1,30 do L.key 'backspace' end
  -- The gamepad writes B, then b, and the wide keys close the sheet.
  press('right','a') check('a capital first',state().pen.text=='B',state().pen.text)
  press 'a' check('small letters follow',state().pen.text=='Bb') press('x','a') check('capitals again',state().pen.text=='BbB')
  press 'b' check('B deletes',state().pen.text=='Bb')
  press('up','a') check('the space key',state().pen.text=='Bb ') press('right','right','a') check('the key Done',not L.writes() and state().new.style.name=='Bb',state().new.style.name)
  press 'a' press 'y' check('another name',#state().pen.text>1) L.key 'escape' check('escape keeps the name',state().new.style.name=='Bb')

  -- Each row changes the hero, and a full round brings him back.
  local function same(a,b) for k,v in pairs(a) do if b[k]~=v then return false end end for k in pairs(b) do if a[k]==nil then return false end end return true end
  local function copy() local s={} for k,v in pairs(state().new.style) do s[k]=v end return s end
  state().new.style.hue,state().new.style.tint=nil,nil
  for i,n in ipairs{false,#X.callings,#H.skins,#H.faces,#H.eyes,#H.cuts,#H.hairs,#H.beards,#H.shirts,2} do if n then
    row(i) local s,c,look=copy(),state().new.calling,state().new.look press 'right' check('row '..i,not same(s,copy()) or c~=state().new.calling)
    for _=2,n do press 'right' end check('a round in row '..i,same(s,copy()) and c==state().new.calling) press('left','right') check('and back in row '..i,same(s,copy()))
  end end
  -- The boards of colours.
  for i,k in pairs{[7]='hue',[9]='tint'} do
    row(i) press 'a' local b=state().picker.board check('the board '..k,b)
    local seen={}
    for _=1,#b.columns do for _=1,#b.columns[b.col] do local c=b:cell() check('no rare dye for a new hero',not c.rare) seen[c.id or c.name]=true
      press 'down' check('the colour of the cell',b:cell().plain and not state().new.style[k] or state().new.style[k]==b:cell().id) end press 'right' end
    local n=0 for _ in pairs(seen) do n=n+1 end check('all colours of '..k,n>=95+6,n)
    b:find(function(c) return c.id=='azure3' end) press('up','down') local s=copy() press('right','b') check('B brings the old colour back',state().new.style[k]==nil)
    press 'a' b=state().picker.board b:find(function(c) return c.id=='azure3' end) press('up','down','a') check('take a colour',state().new.style[k]==s[k] and s[k]=='azure3')
  end
  local look=H.options({style=state().new.style,gear={}},nil,true)
  check('the colours on the figure',look.hair==X.dyes.azure3.c)

  row(11) press 'a'
  check('the journey starts',begun and not begun.save and G.hero.name=='Bb' and G.hero.style.hue=='azure3' and G.hero.style.tint=='azure3')
  check('the first save',files['realm.sav'] and files['realm.card'] and not files['realm.bak'])
  -- The first clothes have the colour of the hero, and metal and wood keep their own.
  for i=1,#X.callings do
    G.new(i,{name='x',tint='rose3'}) local n=0
    for slot,it in pairs(G.hero.gear) do local d=X.items[it.id] local plain=slot=='weapon' or slot=='shield' or slot=='charm' or d.metal check('the colour of '..it.id,plain and not it.dye or it.dye=='rose3') if it.dye then n=n+1 end end
    check(X.callings[i].name..' wears the colour',n>0)
  end

  -- More heroes. Each one has a save of his own.
  local first=files['realm.sav']
  for n=2,M.SLOTS do
    L.open() local s=state() check('hero '..n,#s.list==n-1 and s.free==n) for _=1,n-1 do press 'down' end press 'a' check('make hero '..n,L.mode=='create')
    press 'a' for _=1,20 do L.key 'backspace' end for c in ('hero '..n):gmatch '.' do L.text(c) end press 'start' row(11) press 'a'
    check('the save of hero '..n,G.hero.name=='Hero '..n and files['realm'..n..'.sav'] and not files['realm'..n..'.bak'],G.hero.name)
  end
  check('the first save stays',files['realm.sav']==first)
  L.open() check('a full list',#state().list==M.SLOTS and not state().free) for _=1,M.SLOTS do press 'down' end press 'a' check('no place for one more',L.mode=='title')

  -- Continue the third one. His next save goes to his own file.
  L.open() press('down','down','a') check('continue hero 3',begun.save and G.hero.name=='Hero 3' and M.slot==3)
  local others={} for k,v in pairs(files) do others[k]=v end
  G.hero.gold=4321 M.save()
  for k,v in pairs(files) do check('only his files change: '..k,others[k]==v or k:find '^realm3%.') end
  check('his backup',files['realm3.bak']==others['realm3.sav'] and files['realm3.sav']:find 'gold=?')
  -- Delete one, with a question before it.
  L.open() press('down','x') check('a question',state().ask and state().ask.name=='Hero 2') press 'b' check('no keeps him',files['realm2.sav'] and not state().ask)
  local lost=files['realm2.sav'] press('x','a') check('deleted',not files['realm2.sav'] and not files['realm2.card'] and files['gone.sav']==lost and #state().list==M.SLOTS-1 and state().free==2)
  -- A new hero in this place does not touch the others.
  for _=1,M.SLOTS do if state().sel<=#state().list then press 'down' end end press('a','start') check('the free place',M.slot==2 and files['realm2.sav'] and not files['realm2.bak'])

  -- An old game has one save without a card.
  local keep=files['realm.sav'] files={} files['realm.sav']=keep
  L.open() check('the hero of an old game',#state().list==1 and state().list[1].name=='Bb' and state().list[1].slot==1 and state().free==2) press 'a' check('he plays on',G.hero.name=='Bb' and M.slot==1)
  -- A damaged card, a damaged save with a backup, and a save that nobody can read.
  files['realm.card']='return {name=1' L.open() check('a damaged card',state().list[1].name=='Bb')
  files['realm.card'],files['realm.bak'],files['realm.sav']=nil,keep,'return {version=2,hero=' L.open() check('the backup',state().list[1].name=='Bb' and not state().list[1].broken)
  files={['realm.sav']='nothing that a game could read'} L.open() check('a save without a hero',state().list[1].broken) press 'a' check('it does not start',L.mode=='title') check('it stays',files['realm.sav.old'])
  press('x','a') check('it can go',#state().list==0)
  -- A card cannot run code.
  files['realm.sav']=keep files['realm.card']='return {name=os.exit()}' L.open() check('a card without rights',state().list[1].name=='Bb')
  love=old
end
