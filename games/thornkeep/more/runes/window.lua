-- The windows of the runes: the book, one rune, and the sheet for the name of a place.
local V={}
function V.ui(U,K)
  local G,M,X,World,Pen=require 'game',require 'deeds',require 'data',require 'world',require 'pen'
  local R=require 'more.runes.core'
  local floor,sqrt,min=math.floor,math.sqrt,math.min
  local gold,white,dim,green,red,cream,blue='ffdb87','fff3ce','c7b599','aade78','ff9582','d8cce4','9ec4ff'
  local make=U.make
  -- Close all windows and start. The hero stands in the world again when he speaks the words.
  local function start(kind,place,book) U.stack={} if not R.go(kind,place,book) then return end end
  local winds={'east','south-east','south','south-west','west','north-west','north','north-east'}
  -- Say how far a place is and in which direction, as the map shows it.
  local function where(p)
    local h=G.hero
    if h.y>=require('defs').LAND then return nil end
    local dx,dy=p.x-h.x,p.y-h.y
    local d=floor(sqrt(dx*dx+dy*dy)+.5)
    if d<3 then return 'You stand here' end
    return d..' tiles '..winds[floor(math.atan2((dx+dy)/2,dx-dy)/(math.pi/4)+.5)%8+1]
  end
  local function price(kind,book)
    local way,why=R.way(kind,book)
    local label=kind=='gate' and 'Gate: ' or 'Travel: '
    if way=='spell' then return {label..'your spell '..X.spell[kind=='gate' and 'worldgate' or 'homeward'].name,green} end
    if way then local n=kind=='gate' and R.GATE or R.TRAVEL return {label..n..(n==1 and ' charge' or ' charges'),green} end
    return {why,red}
  end
  local function about(p,book)
    local l={{p.name,white},{(World.regionName(p.x,p.y))}}
    local s=where(p) if s then l[#l+1]={s,dim} end
    l[#l+1]=price('travel',book) l[#l+1]=price('gate',book)
    return l
  end
  -- The sheet of letters for the name of the place p.
  make.runename=function(p)
    Pen.open{title='Name this place',text=p.name,long=22,digits=true,done=function(s) p.name=s end}
    local w={width=250,lively=.1}
    local function leave() if not Pen.now then for i=#U.stack,1,-1 do if U.stack[i]==w then table.remove(U.stack,i) end end for _,q in ipairs(U.stack) do q.list=nil end end end
    w.press=function() leave() return true end
    w.update=leave
    w.draw=function()
      if not Pen.now then return end
      local pw,ph=min(U.w-8,264),166
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      U.panel(x,y,pw,ph)
      Pen.draw(x,y,pw,U.clock)
      local hx=x+8 for _,q in ipairs(Pen.hints()) do hx=U.hint(q[1],q[2],hx,y+ph-14) end
    end
    return w
  end
  make.runebook=function(b)
    local w={width=420,height=236,split=.4,title='Rune Book'}
    w.status=function() return 'Runes '..#b.runes..'/'..R.ROOM..'   Charges '..(b.charge or 0)..'/'..R.CHARGES end
    w.rows=function()
      local l={{text='Mark this place',right=G.count('rune')..' blank',icon='i_rune',c=R.canMark() and G.count('rune')>0 and green or dim,id='mark'}}
      for i,p in ipairs(b.runes) do l[#l+1]={text=p.name,icon='i_rune_marked',place=p,n=i} end
      local loose=0 for _,it in ipairs(G.hero.pack) do if it.place then loose=loose+1 end end
      if loose>0 then l[#l+1]={text='Put '..(loose==1 and 'your loose rune' or loose..' loose runes')..' in',icon='i_rune_marked',c=blue,id='put'} end
      l[#l+1]={text='Fill the charges',right=(b.charge or 0)..'/'..R.CHARGES,icon='i_s_worldgate',c=(b.charge or 0)<R.CHARGES and blue or dim,id='fill'}
      return l
    end
    w.sel=#b.runes>0 and 2 or 1
    w.detail=function(r)
      if r.place then return about(r.place,b) end
      if r.id=='mark' then
        local ok,why=R.canMark()
        return {{'Mark this place',white},{'You kneel for a moment and carve a blank rune. It goes into this book.'},ok and {'Blank runes: '..G.count('rune'),G.count('rune')>0 and green or red} or {why,red},{'A mage sells blank runes.',dim},{'The book and its runes stay with you when you die.',blue}}
      end
      if r.id=='put' then return {{'Loose runes',white},{'Put the marked runes and waystones of your pack into the book.'}} end
      return {{'Charges',white},{'One charge takes you to a rune. '..R.GATE..' charges open a gate. The words of a charge never fail.'},{'One charge needs:',dim},{'Moonbell '..G.count('moonbell')..'/1',G.count('moonbell')>0 and green or red},{'Bone Dust '..G.count('bonedust')..'/1',G.count('bonedust')>0 and green or red}}
    end
    w.hints=function(r)
      if r.place then return {{'a','Travel'},{'x','Gate'},{'y','Change'},{'b','Close'}} end
      return {{'a',r.id=='fill' and 'Fill' or r.id=='put' and 'Put in' or 'Mark'},{'b','Close'}}
    end
    w.act=function(r,k)
      if r.place then
        if k=='a' then start('travel',r.place,b) elseif k=='x' then start('gate',r.place,b) elseif k=='y' then U.open('runechange',{book=b,n=r.n}) end
        return
      end
      if k~='a' then return end
      if r.id=='mark' then U.stack={} R.carve()
      elseif r.id=='put' then
        local l={} for _,it in ipairs(G.hero.pack) do if it.place then l[#l+1]=it end end
        for _,it in ipairs(l) do if not R.putIn(b,it) then break end end
      else R.fill(b) end
    end
    return w
  end
  -- Change one rune of a book.
  make.runechange=function(o)
    local b=o.book
    local p=b.runes[o.n]
    local w={width=240,height=112,title=function() return p.name end}
    w.rows=function() return {{text='Write another name',id='name'},{text='Move it to the top',id='top'},{text='Take it out of the book',id='out'},{text='Rub it out',id='rub',right='gives a blank rune',rc=dim}} end
    w.act=function(r,k)
      if k~='a' then return end
      local at for i,q in ipairs(b.runes) do if q==p then at=i end end
      if not at then return 'close' end
      if r.id=='name' then U.open('runename',p) return end
      if r.id=='top' then table.remove(b.runes,at) table.insert(b.runes,1,p) G.sound('move')
      elseif r.id=='out' then if not R.takeOut(b,at) then return end
      else table.remove(b.runes,at) G.add(G.item('rune')) G.sound('sew') end
      return 'close'
    end
    return w
  end
  -- One loose rune.
  make.rune=function(it)
    local p=it.place
    local w={width=360,height=150,split=.46,title='Rune'}
    w.rows=function()
      local l={{text='Travel there',id='travel'},{text='Open a gate',id='gate'}}
      if R.books()[1] then l[#l+1]={text='Put it into the Rune Book',id='put'} end
      l[#l+1]={text='Write another name',id='name'}
      l[#l+1]={text='Rub it out',id='rub'}
      return l
    end
    w.detail=function() return about(p) end
    w.act=function(r,k)
      if k~='a' then return end
      if r.id=='travel' or r.id=='gate' then start(r.id,p)
      elseif r.id=='put' then for _,b in ipairs(R.books()) do if #b.runes<R.ROOM then R.putIn(b,it) return 'close' end end G.say('Your books are full.','ff6a7a') G.sound('deny')
      elseif r.id=='name' then U.open('runename',p)
      else for i,q in ipairs(G.hero.pack) do if q==it then table.remove(G.hero.pack,i) break end end G.add(G.item('rune')) G.weigh() G.sound('sew') return 'close' end
    end
    return w
  end
  -- The realm map shows each marked place in blue.
  local marks=U.marks
  function U.marks() local l=marks() for _,q in ipairs(R.places()) do if q.place.y<require('defs').LAND then l[#l+1]={x=q.place.x,y=q.place.y,name=q.place.name,c='7fb0ff'} end end return l end
end
return V
