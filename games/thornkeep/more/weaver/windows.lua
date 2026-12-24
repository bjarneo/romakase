-- The windows of the weaver: the pages Dye and Look of the shop, a window for one item beside the live figure, and the window of the outfits.
-- The figure wears the item with the colour or the form of the selected row. It is the same figure as in the world.
local V={}
local g=love.graphics
local floor,min,max,ceil=math.floor,math.min,math.max,math.ceil
local X,G,H,M,F=require 'data',require 'game',require 'hero',require 'models',require 'folio'
local R=require 'more.weaver.rules'
local Board=require 'board'
local gold,white,dim,green,red,cream='ffdb87','fff3ce','a8977c','aade78','ff9582','d8cce4'
local U,K

-- Figures --------------------------------------------------------------------------------
local function person(side) return {x=0,y=0,side=side or 7,card={camera=12}} end
-- Return the look of the hero with these items. gear can hold an item for one slot, or the items of a whole outfit.
local function lookOf(gear)
  return M.look('human',H.options({style=G.hero.style,gear=gear},0))
end
local function with(it)
  local q={}
  for k,v in pairs(G.hero.gear) do q[k]=v end
  local d=X.items[it.id]
  q[d.slot]=it
  local other=d.slot=='shield' and q.weapon and X.items[q.weapon.id].hands==2 and 'weapon' or d.slot=='weapon' and d.hands==2 and 'shield'
  if other then q[other]=nil end
  -- The hero shows the whole piece. A tabard hides a coat, and a cloak hides the back of both.
  if d.slot=='body' then q.over=nil end
  return q
end
-- Draw the figure e on a dark plate. The units are those of the window.
local function stage(e,look,x,y,w,h,k)
  g.push() g.scale(.5)
  x,y,w,h=x*2,y*2,w*2,h*2
  g.setColor(.04,.025,.015,.6) g.rectangle('fill',x,y,w,h,6)
  g.setColor(.6,.48,.36,.3) g.rectangle('fill',x+2,y+2,w-4,h-4,5)
  g.setColor(1,.86,.6,.07) g.ellipse('fill',x+w/2,y+h*.5,w*.42,h*.44)
  g.setColor(.02,.01,.01,.45) g.ellipse('fill',x+w/2,y+h*.9,min(w*.34,70),min(w*.34,70)*.32)
  g.setColor(1,1,1)
  F.figure(e,look,x+4,y+4,w-8,h-8,.905,k or min(3,h/100),U.clock)
  g.pop()
end
-- Draw the head and the shoulders of the figure e on the same plate.
local function head(e,look,x,y,w,h)
  g.setColor(.04,.025,.015,.6) g.rectangle('fill',x,y,w,h,3)
  g.setColor(.6,.48,.36,.3) g.rectangle('fill',x+1,y+1,w-2,h-2,2.5)
  g.setColor(1,.86,.6,.07) g.ellipse('fill',x+w/2,y+h*.4,w*.42,h*.36)
  g.setColor(1,1,1)
  -- The legs lie below the plate, so the face and the hair are large.
  local k=w/30
  F.figure(e,look,x+2,y+2,w-4,h-4,(14+74*k)/h,k,U.clock)
end
local function frame(title,right,pw,ph)
  local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
  U.panel(x,y,pw,ph)
  U.text(title,x+8,y+6,gold)
  if right then U.text(right,x+pw-8,y+6,cream,'r') end
  return x,y
end
local function purse() return G.hero.gold..' gold' end
local function low(it) return X.items[it.id].name end
local function hints(l,x,y) for _,q in ipairs(l) do x=U.hint(q[1],q[2],x,y) end end

-- The window for the colour of one item ---------------------------------------------------
-- The board shows each dye. A dye that the hero can not pay with a pot or with gold is pale.
local function closed(c) return c.rare and G.count(X.potOf[c.id])==0 end
-- Write lines from ty down to the hints.
local function write(l,x,ty,w,bottom)
  for _,q in ipairs(l) do for _,t in ipairs(K.wrap(q[1],w)) do if ty<bottom then U.text(t,x,ty,q[2]) ty=ty+11 end end end
end
local function brew(id) return 'Brew a pot from '..R.herbs(X.potOf[id])..' at a cauldron.' end
local function refresh() for _,q in ipairs(U.stack) do q.list=nil end end
local function dyeWindow(it)
  local w={name='dye',lively=1/20}
  local columns=Board.dyes(true)
  table.insert(columns,1,{name='No dye',{none=true,name='The natural colour'}})
  local board=Board.new(columns)
  board.col,board.row=2,3
  if it.dye then board:find(function(c) return c.id==it.dye end) end
  local e,looks=person(7),{}
  local function dye() return board:cell().id end
  w.dye,w.board=dye,board
  function w.press(b)
    if board:press(b) then G.sound('move')
    elseif b=='x' then e.side=(e.side+1)%8 G.sound('move')
    elseif b=='a' then R.dye(it,dye()) refresh()
    elseif b=='b' or b=='start' then U.close() end
    return true
  end
  function w.draw()
    local pw,ph=min(U.w-8,400),min(U.h-8,232)
    local x,y=frame('Dye: '..low(it),purse(),pw,ph)
    local side=max(84,floor(pw*.27))
    local wide=pw-side-18
    local top=y+22
    local k=min(13,floor(wide/#columns))
    local _,bh=board:size(k,14)
    board:draw(x+9,top,k,14,true,closed)
    local id=dye()
    local key=id or 'none'
    if not looks[key] then local q={} for n,v in pairs(it) do q[n]=v end q.dye=id looks[key]=lookOf(with(q)) end
    stage(e,looks[key],x+pw-side-7,top-3,side,ph-38)
    local cell=board:cell()
    local ty=top+bh+6
    if id then Board.swatch(cell.c,x+9,ty,26,14,cell.finish) end
    U.text(cell.name,x+(id and 41 or 9),ty+3,cell.rare and 'd1a4ff' or gold)
    U.text(columns[board.col].name,x+9+wide-4,ty+3,dim,'r')
    local cost,pot if id then cost,pot=R.cost(id) end
    local s
    if it.dye==id then s={{'It has this colour now.',green}}
    elseif not id then s={{'The weaver washes the dye out. This is free.',cream}}
    elseif not cost then s={{'You need a pot of this dye. '..R.way[id],red}}
    elseif pot then s={{'Price '..cost..' gold and one pot. You carry '..G.count(pot)..'.',G.hero.gold>=cost and green or red}}
    else s={{'Price '..cost..' gold. With a pot of your own: '..R.DYE..'.',G.hero.gold>=cost and cream or red},{brew(id),dim}} end
    write(s,x+9,ty+22,wide,y+ph-24)
    hints({{'a',id and 'Dye' or 'Wash'},{'x','Turn'},{'b','Back'}},x+8,y+ph-14)
  end
  return w
end

-- The window for the hair of the hero ------------------------------------------------------
local function hairWindow()
  local w={name='hair',lively=1/20}
  local st=G.hero.style
  local columns=Board.plain(H.hairs,'Shade')
  for _,q in ipairs(Board.dyes(true)) do columns[#columns+1]=q end
  local board=Board.new(columns)
  local cut,beard=H.hair(st)
  local want={cut=cut,beard=beard,hair=st.hair or 1,hue=st.hue}
  board:find(function(c) if want.hue then return c.id==want.hue end return c.plain==want.hair end)
  local row,e,looks=1,person(7.5),{}
  w.board,w.want=board,want
  function w.press(b)
    if row==3 and board:press(b,true) then
      local c=board:cell()
      if c.plain then want.hair,want.hue=c.plain,nil else want.hue=c.id end
      G.sound('move')
    elseif b=='up' or b=='down' then row=(row-1+(b=='up' and -1 or 1))%3+1 G.sound('move')
    elseif b=='left' or b=='right' or b=='l1' or b=='r1' then
      local id,list=row==1 and 'cut' or 'beard',row==1 and H.cuts or H.beards
      want[id]=(want[id]-1+((b=='left' or b=='l1') and -1 or 1))%#list+1 G.sound('move')
    elseif b=='x' then e.side=(e.side+1)%8 G.sound('move')
    elseif b=='a' then R.hair(want) refresh()
    elseif b=='b' or b=='start' then U.close() end
    return true
  end
  function w.draw()
    local pw,ph=min(U.w-8,400),min(U.h-8,232)
    local x,y=frame('Hair and beard',purse(),pw,ph)
    local side=max(84,floor(pw*.27))
    local wide=pw-side-18
    for i,q in ipairs{{'Hair',H.cuts[want.cut]},{'Beard',H.beards[want.beard]}} do
      local ry=y+21+(i-1)*13
      if i==row then U.color('78502a') g.rectangle('fill',x+7,ry-2,wide,13) U.color(gold) g.rectangle('fill',x+7,ry-2,2,13) end
      U.text(q[1],x+13,ry,white)
      U.text((i==row and '< ' or '')..q[2]..(i==row and ' >' or ''),x+wide,ry,cream,'r')
    end
    local top=y+51
    local k=min(13,floor(wide/#columns))
    local _,bh=board:size(k,12)
    board:draw(x+9,top,k,12,row==3,closed)
    local key=want.cut..':'..want.beard..':'..(want.hue or want.hair)
    if not looks[key] then
      local q={} for n,v in pairs(st) do q[n]=v end
      q.cut,q.beard,q.hair,q.hue=want.cut,want.beard,want.hair,want.hue
      local gear={} for slot,it in pairs(G.hero.gear) do if slot~='head' and slot~='weapon' and slot~='shield' then gear[slot]=it end end
      looks[key]=M.look('human',H.options({style=q,gear=gear},0))
    end
    head(e,looks[key],x+pw-side-7,y+19,side,ph-38)
    local cell=board:cell()
    local ty=top+bh+5
    Board.swatch(cell.c,x+9,ty,26,12,cell.finish)
    U.text(cell.name,x+41,ty+2,cell.rare and 'd1a4ff' or gold)
    U.text(cell.plain and '' or columns[board.col].name,x+9+wide-4,ty+2,dim,'r')
    local cost,pot=R.hairCost(want)
    local s
    if cost==0 then s={{'Your hair looks like this now.',green}}
    elseif not cost then s={{'You need a pot of this dye. '..R.way[want.hue],red}}
    else
      s={{'Price '..cost..' gold'..(pot and ' and one pot.' or '.'),G.hero.gold>=cost and cream or red}}
      if want.hue and want.hue~=st.hue and not pot then s[2]={brew(want.hue),dim} end
    end
    write(s,x+9,ty+17,wide,y+ph-24)
    hints({{'a','Pay'},{'x','Turn'},{'b','Back'}},x+8,y+ph-14)
  end
  return w
end

-- The window for the look of one item -------------------------------------------------------
local function lookWindow(it)
  local w={name='look',lively=1/20}
  local e,rows,looks,sel,ask=person(7),nil,{},1,nil
  local function list()
    rows={}
    if it.guise then rows[1]={own=true,text='Its own look',icon=X.items[it.id].icon,item=G.copy(it)} rows[1].item.guise=nil end
    for _,q in ipairs(R.donors(it)) do
      local item=G.copy(it) item.guise=q.guise or q.id if item.guise==it.id then item.guise=nil end
      rows[#rows+1]={text=G.itemName(q),icon=X.items[q.id].icon,from=q,item=item}
    end
    sel=min(sel,max(1,#rows)) looks={}
  end
  list()
  w.rows_=function() return rows end
  function w.press(b)
    local r=rows[sel]
    if ask then
      if b=='a' then ask=nil if R.look(it,r.from) then list() sel=1 end for _,q in ipairs(U.stack) do q.list=nil end elseif b=='b' then ask=nil G.sound('move') end
      return true
    end
    if (b=='up' or b=='down') and #rows>0 then sel=(sel-1+(b=='up' and -1 or 1))%#rows+1 G.sound('move')
    elseif b=='x' then e.side=(e.side+1)%8 G.sound('move')
    elseif b=='a' and r then
      if r.own then R.plain(it) list() for _,q in ipairs(U.stack) do q.list=nil end
      elseif G.hero.gold<R.LOOK then R.deny('You need '..R.LOOK..' gold.')
      else ask=true G.sound('select') end
    elseif b=='b' or b=='start' then U.close() end
    return true
  end
  function w.draw()
    local pw,ph=min(U.w-8,400),min(U.h-8,232)
    local x,y=frame('A new look: '..low(it),purse(),pw,ph)
    local top,line,wide=y+22,15,154
    local n=9
    local fh=n*line+4
    g.setColor(.09,.06,.035,.8) g.rectangle('fill',x+5,top-3,wide,fh)
    local from=max(0,min(sel-ceil(n/2),#rows-n))
    for k=1,n do
      local r=rows[k+from]
      if not r then break end
      local ry=top+(k-1)*line
      if k+from==sel then U.color('78502a') g.rectangle('fill',x+6,ry-1,wide-2,line-1) U.color(gold) g.rectangle('fill',x+6,ry-1,2,line-1) end
      U.icon(r.icon,x+17,ry+6,1,1,r.from or r.item)
      U.text(K.fit(r.text,wide-32),x+29,ry+2,r.own and green or white)
    end
    if #rows==0 then local ly=top+4 for _,t in ipairs(K.wrap('Bring another piece for the same place in your pack. The weaver takes its look and uses it up.',wide-14)) do U.text(t,x+12,ly,dim) ly=ly+11 end end
    local r=rows[sel]
    local key=r and sel or 0
    if not looks[key] then looks[key]=lookOf(with(r and r.item or it)) end
    stage(e,looks[key],x+wide+10,top-3,pw-wide-16,fh)
    local ty=top+fh+2
    local words=not r and {'It looks like this now.',cream} or r.own and {'Take the change back. This is free.',green}
      or ask and {'The weaver uses up this piece: '..G.itemName(r.from)..'. Do you agree?',gold}
      or {'Price '..R.LOOK..' gold and this piece: '..G.itemName(r.from)..'. Your '..low(it):lower()..' keeps its own values.',G.hero.gold>=R.LOOK and cream or red}
    for _,t in ipairs(K.wrap(words[1],pw-20)) do if ty<y+ph-24 then U.text(t,x+10,ty,words[2]) ty=ty+11 end end
    hints(ask and {{'a','Yes'},{'b','No'}} or r and {{'a',r.own and 'Take back' or 'Change'},{'x','Turn'},{'b','Back'}} or {{'x','Turn'},{'b','Back'}},x+8,y+ph-14)
  end
  return w
end

-- The outfits --------------------------------------------------------------------------------
-- The armour of an outfit, and the names of its sets.
local function sums(l)
  local ar,sets=0,{}
  for _,it in pairs(l) do if X.items[it.id].ar then ar=ar+G.armour(it) end ar=ar+(it.marks and it.marks.ward or 0) end
  for _,q in ipairs(X.sets) do local n=0 for _,id in ipairs(q.pieces) do local it=l[X.items[id].slot] if it and it.id==id then n=n+1 end end if G.setStep(q,n) then sets[#sets+1]=q.name..' '..n end end
  return ar,table.concat(sets,', ')
end
local function outfits()
  local w={name='outfits',lively=1/20,sel=R.wears() or 1}
  local cards={}
  local function fill() for n=1,2 do local l,k=R.suit(n) local want=G.hero.flags['weaver_suit'..n] cards[n]={e=cards[n] and cards[n].e or person(n==1 and 7 or 7),l=l,k=k,want=want,look=want and k>0 and lookOf(l) or nil} if cards[n].look then cards[n].ar,cards[n].sets=sums(l) end end w.on=R.wears() end
  fill()
  w.cards=cards
  local quick='Quick change: '..U.key('r2')..' on the page Worn'
  function w.press(b)
    if b=='left' or b=='right' or b=='up' or b=='down' or b=='l1' or b=='r1' then w.sel=3-w.sel G.sound('move')
    elseif b=='x' then R.save(w.sel) fill()
    elseif b=='y' then cards[w.sel].e.side=(cards[w.sel].e.side+1)%8 G.sound('move')
    elseif b=='a' then
      if not cards[w.sel].want then R.save(w.sel) else R.wear(w.sel) end
      fill() for _,q in ipairs(U.stack) do q.list=nil end
    elseif b=='b' or b=='start' or b=='l2' then U.close() end
    return true
  end
  function w.draw()
    local pw,ph=min(U.w-8,340),min(U.h-8,232)
    local x,y=frame('Your outfits',quick,pw,ph)
    local cw=floor((pw-18)/2)
    local ch=ph-92
    for n=1,2 do
      local c=cards[n]
      local cx,cy=x+6+(n-1)*(cw+6),y+22
      if n==w.sel then U.color(gold) g.rectangle('fill',cx-1,cy-1,cw+2,ph-40) U.color('2a1c18') g.rectangle('fill',cx,cy,cw,ph-42) else U.color('1c1214',.8) g.rectangle('fill',cx,cy,cw,ph-42) end
      U.text('Outfit '..n,cx+7,cy+5,n==w.sel and gold or cream)
      if w.on==n then U.text('worn',cx+cw-7,cy+5,green,'r') end
      if c.look then stage(c.e,c.look,cx+4,cy+18,cw-8,ch)
      else
        g.setColor(.04,.025,.015,.6) g.rectangle('fill',cx+4,cy+18,cw-8,ch,3)
        local ly=cy+18+ch/2-16
        for _,t in ipairs(K.wrap(c.want and 'None of its pieces is in your pack.' or 'Nothing is saved here. Save what you wear now.',cw-24)) do U.text(t,cx+cw/2,ly,dim,'c') ly=ly+11 end
      end
      local ty=cy+ch+22
      if c.look then
        U.text(('%d pieces, armour %.0f'):format(c.k,c.ar),cx+7,ty,cream)
        if c.k<c.want then U.text((c.want-c.k)..' not in your pack',cx+7,ty+11,red) elseif c.sets~='' then U.text(K.fit(c.sets,cw-14),cx+7,ty+11,green) end
      end
    end
    local c=cards[w.sel]
    hints(c.want and {{'a','Wear'},{'x','Save worn gear'},{'y','Turn'},{'b','Back'}} or {{'a','Save worn gear'},{'b','Back'}},x+8,y+ph-14)
  end
  return w
end

-- The pages of the shop -----------------------------------------------------------------------
-- The worn items come first, in the order of the slots, and then the pack.
local function items(good,right)
  local l,h={},G.hero
  for _,s in ipairs(X.slots) do local it=h.gear[s.id] if it and good(it) then l[#l+1]=it end end
  local worn=#l
  local rows=K.itemRows(h.pack,right)
  local out={}
  for i=1,worn do local r=K.itemRows({l[i]},right)[1] r.worn,r.c=true,gold out[i]=r end
  for _,r in ipairs(rows) do if good(r.item) then out[#out+1]=r end end
  return out
end
local function colourOf(it) local q=it.dye and X.dyes[it.dye] return q and q.name or '' end
function V.ui(ui,kit)
  U,K=ui,kit
  local make=U.make
  make.dye,make.look,make.outfits,make.hair=dyeWindow,lookWindow,outfits,hairWindow
  U.pages.Dye={hints={{'a','Choose a colour'},{'b','Close'}},
    rows=function() local l=items(R.takes,colourOf) table.insert(l,1,{text='Your hair and beard',c=gold,hair=true,right=G.hero.style.hue and X.dyes[G.hero.style.hue].name or ''}) for _,r in ipairs(l) do local q=r.item and X.dyes[r.item.dye or ''] if q then r.rc=q.rare and 'd1a4ff' or cream end end return l end,
    act=function(r,b) if b~='a' then return end if r.hair then U.open('hair') else U.open('dye',r.item) end end}
  U.pages.Look={empty='Two pieces for the same place are necessary, such as two hats. One gives its look and is gone.',hints={{'a','Choose a look'},{'b','Close'}},
    rows=function() return items(function(it) return it.guise or #R.donors(it)>0 end,function(it) return it.guise and 'as '..X.items[it.guise].name or '' end) end,
    act=function(r,b) if b=='a' then U.open('look',r.item) end end}
  -- The Worn page of the menu: L2 shows the outfits, and R2 changes to the other one at once.
  function U.dressing(b,w)
    if b=='l2' then U.open('outfits') return true end
    if b=='r2' then R.swap() w.list=nil return true end
  end
end
return V
