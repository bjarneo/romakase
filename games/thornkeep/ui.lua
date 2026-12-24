-- The interface: text, panels, the display during play and every window.
local ffi=require 'ffi'
local D,X,World,G,M,R,F,Sky=require 'defs',require 'data',require 'world',require 'game',require 'deeds',require 'render',require 'folio',require 'sky'
local A,Meter,Book,Cheats=require 'atlas',require 'meter',require 'book',require 'cheats'
local U={stack={},pad=false,w=320,h=240}
local g=love.graphics
local floor,ceil,min,max,sin,abs=math.floor,math.ceil,math.min,math.max,math.sin,math.abs
local P=World.places
local W,LAND,SLOT=D.W,D.LAND,D.SLOT
local font
local ink,gold,ice,red,white,green,dim,violet='23160f','ffdb87','8beafd','ff9582','fff3ce','aade78','c7b599','d1a4ff'
local cache={}
local function rgb(c) local t=cache[c] if not t then local n=tonumber(c,16) t={floor(n/65536)/255,floor(n/256)%256/255,n%256/255} cache[c]=t end return t end
local function color(c,a) local t=rgb(c) g.setColor(t[1],t[2],t[3],a or 1) end
U.color=color
-- Each logical unit spans two pixels in the bitmap fonts.
function U.load()
  F.load(U)
  Book.load(U)
  font=F.font
  g.setFont(font)
end
local function width(s) return ceil(font:getWidth(s)*.5) end
U.width=width
local function dark(s,x,y,a) color(ink,a) g.print(s,F.vellum,floor(x),floor(y),0,.5) end
local function text(s,x,y,c,align,a)
  s=tostring(s)
  if align=='c' then x=x-floor(width(s)/2) elseif align=='r' then x=x-width(s) end
  color(c or white,a) g.print(s,font,floor(x),floor(y),0,.5)
end
U.text=text
-- Cut text that is too wide for its place.
local function fit(s,w)
  if width(s)<=w then return s end
  -- A letter such as Æ has two bytes, and both go away together.
  while #s>1 and width(s..'..')>w do s=s:gsub('[%z\1-\127\194-\244][\128-\191]*$','') end
  return s..'..'
end
local wraps,wrapCount={},0
local function wrap(s,w)
  local k=w..s
  local t=wraps[k]
  if not t then local _,l=font:getWrap(s,w*2) t=l if wrapCount>200 then wraps,wrapCount={},0 end wraps[k]=t wrapCount=wrapCount+1 end
  return t
end
U.wrap=wrap
local quads={}
-- Weapons and shields have a second icon for the large cells of the pack.
local big=setmetatable({},{__index=function(t,id) t[id]=R.sprites[id..'_big'] or false return t[id] end})
-- An icon that is near its own size keeps its pixels, so that no line gets lost. dot is the number of pixels for one unit.
local function crisp(k,dot,large) return k*dot>(large and .7 or .8) and k*dot<(large and 1.25 or 1.1) and 1/dot or k end
-- item gives the icon the look of its metal and of its marks.
local function icon(id,x,y,k,a,item)
  k=k or 1
  -- An item with the form of another item shows the icon of that one.
  local guise=item and item.guise and X.items[item.guise]
  if guise then id=guise.icon end
  local dot=g.transformPoint(1,0)-g.transformPoint(0,0)
  local wide=k*15*dot>34
  local own=item and F.own(item,wide)
  if own then
    k=crisp(15*k/own.size,dot,wide)
    g.setColor(1,1,1,a or 1)
    g.draw(own.image,floor(x),floor(y),0,k,k,own.x,own.y)
    return
  end
  if F.icon(id,x,y,15*k,a,item) then return end
  local large=wide and type(id)=='string' and big[id]
  -- An item without a picture shows a bundle.
  if type(id)=='string' or item and not id then id=large or R.sprites[id] or R.sprites.i_bundle end
  if not id then return end
  local s=R.S[id]
  local q=quads[id]
  if not q then q=g.newQuad(s.u0*A.w,s.v0*A.h,s.w*2,s.h*2,A.w,A.h) quads[id]=q end
  k=crisp(7.5*k/max(s.w,s.h),dot,large)
  F.paint(item,a)
  g.draw(R.image,q,floor(x-s.w*k),floor(y-s.h*k),0,k,k)
end
U.icon=icon
local function panel(x,y,w,h)
  g.setColor(.05,.025,.01,.52) g.rectangle('fill',x+2,y+2,w,h)
  g.push() g.scale(.5) F.frame('stone',x*2,y*2,w*2,h*2) g.pop()
end
U.panel=panel
local padNames={a='A',b='B',x='X',y='Y',l1='L1',r1='R1',l2='L2',r2='R2',start='START',back='BACK'}
local keyNames={a='Z',b='X',x='S',y='C',l1='A',r1='D',l2='Q',r2='E',start='P',back='TAB'}
function U.key(b) return (U.pad and padNames or keyNames)[b] end
local function hint(b,label,x,y,a)
  local k=U.key(b)
  local w=width(k)+4
  color(gold,a) g.rectangle('fill',x,y,w,10)
  dark(k,x+2,y,a)
  text(label,x+w+3,y,white,nil,a)
  return x+w+width(label)+9
end
U.hint=hint
local function bar(x,y,w,h,v,c,back) g.setColor(.05,.03,.08,.85) g.rectangle('fill',x-1,y-1,w+2,h+2) color(back or '2c2238') g.rectangle('fill',x,y,w,h) color(c) g.rectangle('fill',x,y,floor(w*max(0,min(1,v))+.5),h) g.setColor(1,1,1,.22) g.rectangle('fill',x,y,floor(w*max(0,min(1,v))+.5),1) end

-- The pips of the magic marks, with 2 pixels for each logical unit.
local function pips(n,x,y,c) g.push() g.scale(.5) F.pips(n,x*2,y*2,c) g.pop() end
U.pips=pips

-- Item text ----------------------------------------------------------------
local function markCount(it) local n=0 for _ in pairs(it.marks or {}) do n=n+1 end return n end
local function rarity(it) local n=markCount(it) return n>=3 and 'ffa040' or n==2 and violet or n==1 and ice or (it.q or 0)>0 and green or white end
-- The set of a piece: how many the hero wears, which ones, what they give now, and what the next step gives. whole asks for each step.
function U.setLines(q,whole)
  local l={}
  local n,names=G.hero.sets[q.id] or 0,{}
  for _,id in ipairs(q.pieces) do
    local d=X.items[id]
    local it=G.hero.gear[d.slot]
    if it and it.id==id then names[#names+1]=X.slot[d.slot].name end
  end
  l[1]={q.name..' set: '..n..' of '..#q.pieces..' worn',gold}
  if n>0 and n<#q.pieces then l[2]={'Worn: '..table.concat(names,', '),'d8cce4'} end
  local step,at=G.setStep(q,n)
  if step then for _,t in ipairs(X.traitLines(step)) do l[#l+1]={t[1],green} end end
  for k=(at or 0)+1,#q.pieces do if q[k] then
    for _,t in ipairs(X.traitLines(q[k])) do l[#l+1]={'With '..k..': '..t[1],'d8cce4'} end
    if not whole then break end
  end end
  return l
end
function U.itemLines(it,price,whole)
  local d=X.items[it.id]
  local l={{G.itemName(it),rarity(it),pips=markCount(it)}}
  local function add(s,c) l[#l+1]={s,c or 'd8cce4'} end
  local worn=d.slot and G.hero.gear[d.slot]
  if worn==it then worn=nil end
  local place=X.slot[d.slot] or {}
  local metal=it.mat and X.metal[it.mat] or {}
  if d.kind=='weapon' then
    local a,b=G.damage(it)
    local rate=(a+b)/2/d.time
    local c
    if worn then local wd=X.items[worn.id] local p,q=G.damage(worn) local r=(p+q)/2/wd.time c=rate>r+.2 and green or rate<r-.2 and red end
    add(('Damage %d-%d'):format(a,b),c) add(('%.2fs swing, %.1f reach'):format(d.time,d.reach))
    add(X.skill[d.skill].name..(d.hands==2 and ', two hands' or ', one hand'))
    if d.might then add('Needs '..d.might..' might',G.hero.stat.might<d.might and red) end
    if metal.holy then add('Harms the dead',ice) end if metal.fire then add('Burns: +'..metal.fire,'ffa040') end if metal.cold then add('Chills: +'..metal.cold,ice) end
    if metal.keen then add('Cuts '..metal.keen..'% of the armour away',violet) end if metal.haste then add('Light: blows are '..metal.haste..'% faster',ice) end
  elseif d.ar then
    -- A small piece has a small number, so it shows a decimal, and a smaller difference counts.
    local v,small=G.armour(it),place.small
    local other,margin=worn and G.armour(worn),small and .05 or .4
    add((place.text or small and 'Armour %.1f' or 'Armour %.0f'):format(v),worn and (v>other+margin and green or v<other-margin and red) or nil)
    if d.block then add(('Blocks %d%% and more'):format(d.block*100)) end
    if d.slow then if metal.light then add('Light: it does not slow you',ice) else add('Slows you a little') end end
    if d.might then add('Best with '..d.might..' might') end
  end
  if d.slot then for _,q in ipairs(X.traitLines(d)) do add(q[1],q[2] or gold) end end
  if it.dye and X.dyes[it.dye] then add('Dye: '..X.dyes[it.dye].name,X.dyes[it.dye].rare and violet or nil) end
  if it.guise and X.items[it.guise] then add('It looks like: '..X.items[it.guise].name) end
  if d.food then add('Restores hunger and wounds') end
  if d.boost then add('+'..d.boost[2]..' '..X.markNames[d.boost[1]]..' for 5 minutes') end
  if d.text then add(d.text) end
  if d.notes then for _,q in ipairs(d.notes(it)) do add(q[1],q[2]) end end
  if d.blessed then add('Blessed: death does not take it',ice) end
  -- Two marks share a line, so that the text of a rich item stays large on the parchment.
  local first
  for _,m in ipairs(X.marks) do
    local v=it.marks and it.marks[m[1]]
    if v then
      local mark='+'..v..' '..X.markNames[m[1]]
      if first then add(first..', '..mark,ice) first=nil else first=mark end
    end
  end
  if first then add(first,ice) end
  if X.setOf[d.id] then for _,q in ipairs(U.setLines(X.setOf[d.id],whole)) do l[#l+1]=q end end
  if d.slot and (it.wear or 0)>0 then add('Condition '..(100-it.wear)..'%',it.wear>70 and red or nil) end
  if it.maker then add('Made by '..it.maker) end
  if worn then add('Worn: '..G.itemName(worn),dim) end
  add(('Weight %.1f'):format(d.weight*it.n)..(price and '' or ', value '..G.value(it)),dim)
  if price then add(price,gold) end
  return l
end
local kinds={weapon=1,armor=2,jewel=3,ammo=4,use=5,tool=6,rune=6,herb=7,map=8,deed=9,good=10,key=11}
local function itemRow(it,right) return {icon=X.items[it.id].icon,text=G.itemName(it),c=rarity(it),pips=markCount(it),item=it,right=right} end
local function itemRows(list,right)
  local rows={}
  for i,it in ipairs(list) do rows[i]=itemRow(it,right and right(it) or nil) end
  -- The weapon of a lord stands on top.
  table.sort(rows,function(a,b) local c,d=X.items[a.item.id],X.items[b.item.id] local p,q=c.named and 0 or kinds[c.kind] or 12,d.named and 0 or kinds[d.kind] or 12 if p~=q then return p<q end if c~=d then return c.name<d.name end return a.text<b.text end)
  return rows
end
local function itemDetail(row) return row.item and U.itemLines(row.item) or row.lines end

-- Windows ------------------------------------------------------------------
local make={}
function U.open(name,arg)
  if not make[name] then return end
  local w=make[name](arg)
  if not w then return end
  -- All packs have put their pages into the journal here.
  if name=='menu' then local rows=w.rows w.rows=function(a,t) local l=rows(a,t) return t==6 and U.journal(l) or l end end
  w.name,w.tab,w.sel,w.scroll=name,w.tab or 1,w.sel or 1,0
  U.stack[#U.stack+1]=w
  G.sound('select')
  return w
end
function U.close() local w=table.remove(U.stack) if w and w.onclose then w.onclose() end G.sound('move') end
function U.top() return U.stack[#U.stack] end
local function rowsOf(w) if not w.list then w.list=w.rows(w,w.tab) or {} w.sel=max(1,min(w.sel,#w.list)) while w.list[w.sel] and w.list[w.sel].head and w.sel<#w.list do w.sel=w.sel+1 end end return w.list end
-- Rows with a side stand in two columns. Left and right step between the columns, and at the outer edge they change the tab.
local function across(w,list,b)
  local r,to=list[w.sel],b=='left' and 1 or b=='right' and 2
  if not to or not r or not r.side or r.side==to then return false end
  local n,last=0
  for i=1,w.sel do if list[i].side==r.side then n=n+1 end end
  for i,q in ipairs(list) do if q.side==to and n>0 then last,n=i,n-1 end end
  if last then w.sel=last end
  return last
end
function U.press(b)
  local w=U.top()
  if not w then return end
  if w.press and w.press(b,w) then return end
  if not w.rows then if b=='a' or b=='b' or b=='start' then U.close() end return end
  local list=rowsOf(w)
  if b=='up' or b=='down' then
    local d=b=='up' and -1 or 1
    for _=1,#list do w.sel=(w.sel-1+d)%#list+1 if not list[w.sel].head then break end end
    G.sound('move')
  elseif across(w,list,b) then G.sound('move')
  elseif (b=='l1' or b=='r1' or (b=='left' or b=='right') and not w.side) and w.tabs then
    w.tab=(w.tab-1+((b=='l1' or b=='left') and -1 or 1))%#w.tabs+1 w.sel,w.scroll,w.list=1,0,nil G.sound('move')
  elseif (b=='left' or b=='right') and w.side then w.side(b=='left' and -1 or 1,list[w.sel],w) w.list=nil G.sound('move')
  elseif b=='b' or b=='start' or b=='back' then U.close()
  else
    local row=list[w.sel]
    if row and not row.head then
      local stay=w.act(row,b,w)
      -- The windows below show the change too.
      w.list=nil for _,q in ipairs(U.stack) do q.list=nil end
      if stay=='close' then for i=#U.stack,1,-1 do if U.stack[i]==w then table.remove(U.stack,i) end end end
    end
  end
end
local function lines(l,x,y,w,h)
  local bottom=y+h
  for i,q in ipairs(l or {}) do
    local l=wrap(q[1],w-(q.pips or 0)*5)
    for k,s in ipairs(l) do
      if y+9>bottom then return y end
      text(s,x,y,q[2] or 'd8cce4') y=y+10
      if k==#l and (q.pips or 0)>0 then U.pips(q.pips,x+width(s)+5,y-4.5,q[2]) end
    end
    if i==1 then y=y+2 end
  end
  return y
end
U.lines=lines
function U.drawWindow(w)
  if w.draw then w.draw(w) return end
  if w.name=='menu' then F.menu(w,rowsOf(w)) return end
  local pw,ph=min(U.w-8,w.width or 440),min(U.h-8,w.height or 300)
  local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
  panel(x,y,pw,ph)
  text(type(w.title)=='function' and w.title(w) or w.title,x+7,y+5,gold)
  if w.status then text(w.status(w),x+pw-7,y+5,'d8cce4','r') end
  local top=y+18
  if w.tabs then
    local tx=x+6
    local total=0 for _,t in ipairs(w.tabs) do total=total+width(t) end
    local gap=min(14,floor((pw-12-total)/#w.tabs))
    for i,t in ipairs(w.tabs) do
      local tw=width(t)
      if i==w.tab then color(gold) g.rectangle('fill',tx-1,top-1,tw+gap-2,11) dark(t,tx+floor((gap-4)/2),top) else text(t,tx+floor((gap-4)/2),top,dim) end
      tx=tx+tw+gap
    end
    top=top+14
  end
  local bottom=y+ph-16
  local list=rowsOf(w)
  local dw=w.detail and floor(pw*(w.split or .42)) or 0
  local lw=pw-dw-12
  local rh=w.rowHeight or 15
  local shown=floor((bottom-top)/rh)
  if w.sel<=w.scroll then w.scroll=w.sel-1 elseif w.sel>w.scroll+shown then w.scroll=w.sel-shown end
  if w.scroll==1 and list[1] and list[1].head then w.scroll=0 end
  g.setColor(.09,.06,.035,.8) g.rectangle('fill',x+5,top-2,lw,bottom-top+2)
  if #list>0 and not list[w.sel].head then color('78502a') g.rectangle('fill',x+6,top+(w.sel-1-w.scroll)*rh-1,lw-2,rh-1) color(gold) g.rectangle('fill',x+6,top+(w.sel-1-w.scroll)*rh-1,2,rh-1) end
  for k=1,shown do local r=list[k+w.scroll] if not r then break end if r.icon then icon(r.icon,x+17,top+(k-1)*rh+6,1,1,r.item) end if r.bar then bar(x+lw-46,top+(k-1)*rh+9,44,1,r.bar,green) end end
  for k=1,shown do
    local r=list[k+w.scroll]
    if not r then break end
    local ry=top+(k-1)*rh+2
    local tx=x+(r.icon and 29 or 11)
    local rw=r.right and width(r.right)+6 or 0
    local n=r.pips or 0
    local s=fit(r.text,lw-(tx-x)-rw-n*5)
    text(s,tx,ry,r.head and gold or r.c or white)
    if n>0 then pips(n,tx+width(s)+5,ry+5.5,r.c) end
    if r.right then text(r.right,x+lw,ry,r.rc or 'd8cce4','r') end
  end
  if #list==0 then for i,s in ipairs(wrap(w.empty or 'Nothing here.',lw-14)) do text(s,x+12,top+3+(i-1)*11,dim) end end
  if #list>shown then local th=bottom-top color(gold) g.rectangle('fill',x+lw+3,top+floor(th*w.scroll/#list),2,max(6,floor(th*shown/#list))) end
  if w.detail and list[w.sel] then
    -- A window can paint a picture above the words, and paint returns its height.
    local r=list[w.sel]
    local high=w.paint and w.paint(r,x+lw+11,top,dw-10,w) or 0
    lines(w.detail(r,w),x+lw+11,top+high,dw-10,bottom-top-high)
  end
  local hx=x+6
  for _,q in ipairs(type(w.hints)=='function' and w.hints(list[w.sel] or {},w) or w.hints or {{'a','Select'},{'b','Close'}}) do hx=hint(q[1],q[2],hx,y+ph-13) end
end

-- The main menu ------------------------------------------------------------
local modes={raise='hold',hold='fade',fade='raise'}
local stationTabs={'forge','bench','weave','brew','cook'}
local function carried() return ('%d/%d'):format(G.hero.load,G.hero.maxLoad) end
-- wide asks for a free line between the parts and the numbers.
local function partLines(r,metal,wide)
  local l={{X.items[r.id].name..(r.n>1 and ' x'..r.n or ''),white}}
  local chance,hard=M.chance(r,metal)
  l[#l+1]={X.skill[r.skill].name..' '..floor(hard)..' (you: '..floor(G.hero.skills[r.skill]+(G.hero.worn.craft or 0))..')'}
  l[#l+1]={'Chance '..floor(chance*100)..'%',chance>.8 and green or chance>.4 and gold or red}
  for _,p in ipairs(M.partsFor(r,metal)) do
    local have=G.count(p[1])
    local name=p[1]=='gem' and 'Any gem' or p[1]=='anyfish' and 'Any fish' or X.items[p[1]].name
    l[#l+1]={name..' '..have..'/'..p[2],have>=p[2] and green or red}
  end
  local whole=M.safePart(r)
  if wide and whole and chance<1 then l[#l+1]={'A failure does not break the '..X.items[whole].name..'.','d8cce4'} end
  -- The numbers and the properties of a weapon or an armour.
  local d=X.items[r.id]
  if d.slot and not r.magic then
    -- A thing with marks of its own shows them.
    local it=d.fixed and G.relic(r.id) or G.item(r.id,1,{mat=r.parts[1][1]=='metal' and metal or nil})
    if wide then l[#l+1]={' '} end
    for i,q in ipairs(U.itemLines(it,nil,wide)) do if i>1 and q[2]~=dim then l[#l+1]=q end end
  end
  return l
end
-- The recipes of a station by kind. The forge has too many for one list.
local craftKinds={'Goods','Blades','Hafted','Spears','Bows','Staffs','Shields','Helms','Armour','Sets','Clothes','Hats','Cloaks'}
local kindOf={blades='Blades',hafted='Hafted',spears='Spears',archery='Bows'}
local function craftKind(r)
  local d=X.items[r.id]
  -- The loom makes its sets among the other clothes.
  if d.sewn then return d.slot=='head' and 'Hats' or d.slot=='cloak' and 'Cloaks' or 'Clothes' end
  return d.kind=='weapon' and (d.style=='staff' and 'Staffs' or kindOf[d.skill]) or X.setOf[r.id] and 'Sets' or d.slot=='shield' and 'Shields' or d.slot=='head' and 'Helms' or d.slot and 'Armour' or 'Goods'
end
function U.craftList(station)
  local l={}
  for _,k in ipairs(craftKinds) do
    local rows={}
    for _,r in ipairs(M.recipes(station)) do if craftKind(r)==k then rows[#rows+1]=r end end
    -- The pieces of a set stand together.
    local function order(r) local q=not X.items[r.id].sewn and X.setOf[r.id] return (q and q.n or 0)*1000+r.diff end
    if k~='Goods' then table.sort(rows,function(a,b) local p,q=order(a),order(b) if p~=q then return p<q end return a.id<b.id end) end
    if #rows>0 then l[#l+1]={name=k,rows=rows} end
  end
  return l
end
local function goalLines()
  local h,n=G.hero,G.seals()
  if h.story==1 then return 'Speak with the Warden in the hall of Rowanmere.' elseif h.story==2 then return n>=5 and 'Return to the Warden with the five seals.' or 'Recover the seals from the five lords. You hold '..n..' of 5.' elseif h.story==3 then return 'Enter Thornkeep in the Blight and end the Hollow King. He holds the sixth seal.' end
  return 'The realm is free. Walk where you like.'
end
-- One row in the journal for each boss that the hero knows, the ones that wait first, and then the weakest first.
local function foes(l)
  local h,ids=G.hero,{}
  for id in pairs(h.bosses) do local c=X.creatures[id] if c and c.boss then ids[#ids+1]=id end end
  if #ids==0 then return end
  -- A foe that still waits comes before a foe that fell.
  local function won(id) return h.bosses[id].n>0 and 1 or 0 end
  table.sort(ids,function(a,b) local p,q=won(a),won(b) if p~=q then return p<q end a,b=X.creatures[a],X.creatures[b] return a.xp<b.xp or a.xp==b.xp and a.id<b.id end)
  l[#l+1]={text='Great foes',head=true}
  for _,id in ipairs(ids) do
    local n=h.bosses[id].n
    l[#l+1]={text=X.creatures[id].boss.name or X.creatures[id].name,right=n==0 and 'not beaten' or n==1 and 'beaten once' or 'beaten '..n..' times',rc=n>0 and green or red,foe=id}
  end
end
-- The journal in groups: the way of the hero and his jobs, then a page for each land, then his life, then the great foes. Each pack adds the
-- page of its land in front of the rumours, so the groups come from the whole list. A short list needs no groups.
function U.journal(l)
  local own,lands,life={},{},{}
  local rest
  for i,r in ipairs(l) do
    if r.head then rest=i break end
    local q=(r.goal or r.quest) and own or (r.beasts or r.rumour or r.deeds or r.log) and life or lands
    -- Only the names of the groups are gold.
    if q==lands then r.c=white end
    q[#q+1]=r
  end
  if #lands==0 then return l end
  local all={}
  local function group(name,q) if name then all[#all+1]={text=name,head=true} end for _,r in ipairs(q) do all[#all+1]=r end end
  group(nil,own) group('Tales of the lands',lands) group('Your days',life)
  for i=rest or #l+1,#l do all[#all+1]=l[i] end
  return all
end
local function foeLines(id)
  local c,b=X.creatures[id],G.hero.bosses[id]
  local wait=b.back-G.hero.play
  local l={{c.boss.name or c.name,gold}}
  if c.boss.title then l[2]={c.boss.title} end
  if b.n==0 then l[#l+1]={'It still waits for you.',red}
  elseif wait>0 then l[#l+1]={'It returns after '..G.span(wait)..' of play.',dim}
  else l[#l+1]={c.boss.again or 'It is back in its lair.',red} end
  return l
end
-- The numbers of the last tabs of the menu.
U.book,U.system=7,8
make.menu=function(tab)
  local w
  F.worn.side=7
  w={title=function() return G.hero.name..', '..G.title() end,status=function() return G.hero.gold..' gold' end,tabs={'Pack','Worn','Skills','Spells','Recipes','Journal','Book','System'},tab=tab or U.lastTab or 1,split=.44}
  w.rows=function(_,t)
    local h=G.hero
    U.lastTab=t
    if t==1 then w.empty='Your pack is empty.' return itemRows(h.pack)
    elseif t==2 then
      -- side tells folio.lua to draw the two columns. The rows follow them from the top of the first column to the end of the second one.
      local l={}
      for side=1,2 do for _,s in ipairs(X.slots) do
        local it=h.gear[s.id]
        if s.side==side and (it or not s.shown or s.shown(h)) then
          local r=it and itemRow(it) or {text=s.name..': none',c=dim}
          r.side,r.slot,r.short,r.like=side,s.id,it and X.items[it.id].name or s.name,X.items[s.like] and X.items[s.like].icon
          l[#l+1]=r
        end
      end end
      return l
    elseif t==3 then local l={} for _,s in ipairs(X.skills) do l[#l+1]={text=s.name,right=('%.1f %s'):format(h.skills[s.id],h.mode[s.id]=='raise' and '+' or h.mode[s.id]=='hold' and '=' or '-'),skill=s,rc=h.mode[s.id]=='raise' and green or h.mode[s.id]=='hold' and gold or red,bar=h.skills[s.id]/100} end return l
    elseif t==4 then local l={} for _,s in ipairs(X.spells) do local k=h.spells[s.id] l[#l+1]={icon='i_s_'..s.id,text=s.name,right=k and s.mana..'' or '?',c=k and (h.spell==s.id and gold or white) or dim,spell=s} end return l
    elseif t==5 then local l={} for _,k in ipairs(stationTabs) do for _,kind in ipairs(U.craftList(k)) do l[#l+1]={text=X.stations[k]..(kind.name~='Goods' and ': '..kind.name or ''),head=true} for _,r in ipairs(kind.rows) do l[#l+1]={icon=X.items[r.id].icon,text=X.items[r.id].name,right=''..r.diff,recipe=r,c=M.canMake(r,'iron') and green or white} end end end return l
    elseif t==6 then
      local l={{text='The six seals',goal=true,c=gold}}
      for _,q in ipairs(h.quests) do l[#l+1]={text=q.title,right=q.kind=='hunt' and q.have..'/'..q.n or q.kind=='bring' and min(q.n,M.gathered(q))..'/'..q.n or nil,quest=q,c=M.ready(q) and green or white} end
      l[#l+1]={text='Your beasts',right=G.placesUsed()..' of '..G.PLACES..' places',beasts=true}
      l[#l+1]={text='Rumours',rumour=true} l[#l+1]={text='Deeds and fame',deeds=true} l[#l+1]={text='Recent events',log=true}
      foes(l)
      return l
    elseif t==U.book then return Book.rows() end
    local A=U.audio
    local l={{text='Save now',id='save'},{text='How to play',id='help'},{text='Sound',right=floor(A.volume*10+.5)..'',id='sound'},{text='Music',right=floor(A.music*10+.5)..'',id='music'},{text='Frame rate',right=U.slow and '30, saves power' or '60',id='rate'},{text='Frame meter',right=Meter.on and 'On' or 'Off',id='meter'},{text='Developer mode',right=Cheats.on and 'On' or 'Off',id='dev'},{text='World map',id='map'},{text='Save and return to title',id='title'},{text='Save and quit',id='quit'}}
    if Cheats.on then for i,q in ipairs(l) do if q.id=='dev' then table.insert(l,i+1,{text='Cheats',id='cheats',c=gold}) break end end end
    return l
  end
  w.detail=function(r)
    local h=G.hero
    if r.item then return U.itemLines(r.item) end
    if r.slot then
      local n=#M.fitting(r.slot)
      return {{X.slot[r.slot].name,dim},{'Nothing worn'},{n==0 and 'Nothing in your pack fits here.' or n==1 and 'One item in your pack fits here.' or n..' items in your pack fit here.',n>0 and green or nil}}
    end
    if r.skill then
      local s=r.skill
      return {{s.name,white},{s.text},{G.rank(h.skills[s.id]),gold},{'Trains '..s.stat},{({raise='Use raises this skill.',hold='This skill stays as it is.',fade='This skill fades to make room for others.'})[h.mode[s.id]],({raise=green,hold=gold,fade=red})[h.mode[s.id]]},{('Total %.0f of %d'):format(G.skillTotal(),X.SKILLCAP),dim},{('Might %d  Grace %d  Wit %d'):format(h.stat.might,h.stat.grace,h.stat.wit),dim}}
    end
    if r.spell then
      local s=r.spell
      local l={{s.name,white},{'"'..s.words..'"',violet},{s.text},{'Mana '..s.mana},{'Chance '..floor(G.spellChance(s)*100)..'%'}}
      for _,p in ipairs(s.parts) do l[#l+1]={X.items[p[1]].name..' '..G.count(p[1])..'/'..p[2],G.count(p[1])>=p[2] and green or red} end
      if not h.spells[s.id] then l[#l+1]={'A mage in any town teaches this.',dim} end
      return l
    end
    if r.recipe then local l=partLines(r.recipe,'iron') l[#l+1]={'Made at: '..X.stations[r.recipe.station],dim} return l end
    if r.quest then local q=r.quest local l={{q.title,white},{q.text},{'Pays '..q.gold..' gold',gold}} if M.ready(q) then l[#l+1]={'Return to the board in '..P.towns[q.town].name..'.',green} elseif q.toTown then l[#l+1]={'Go to '..P.towns[q.toTown].name..'.'} elseif q.place then l[#l+1]={'Your map shows the place: '..q.place..'.'} end return l end
    if r.book then return Book.lines(r) end
    if r.beasts then return U.beastLines() end
    if r.goal then local l={{goalLines(),white},{'Five seals open Thornkeep:',dim}} for i,b in ipairs(X.lords) do if i==6 then l[#l+1]={'The Hollow King '..(h.seals[6] and 'held' or 'holds')..' the sixth:',dim} end l[#l+1]={(h.seals[i] and '* ' or '- ')..b.seal..(h.named and h.named[b.weapon] and ' and '..X.items[b.weapon].name or ''),h.seals[i] and green or dim} end if #M.owed()>0 then l[#l+1]={'The Warden holds a treasure for you.',gold} end return l end
    if r.rumour then local l={} local day=floor(G.clock/G.DAY) for i=0,3 do l[#l+1]={X.rumours[(day*3+i)%#X.rumours+1]} end return l end
    if r.foe then return foeLines(r.foe) end
    if r.deeds then return {{G.title(),gold},{'Day '..M.day()..', '..M.clock()},{M.sun()},{'Fame '..floor(h.fame)},{'Honour '..floor(h.honour)},{'Kills '..h.kills..(h.champions>0 and ', champions '..h.champions or '')},{'Jobs done '..h.done},{'Deaths '..h.deaths},{('Played %dh %02dm'):format(floor(h.play/3600),floor(h.play/60)%60)},{('Armour %.0f'):format(h.ar)}} end
    if r.log then local l={} for i=max(1,#G.log-12),#G.log do l[#l+1]={G.log[i][1],G.log[i][3]} end return l end
    if r.id=='meter' then return {{'Frame meter',gold},{'Shows the speed in a corner.'},{'Frame: ms from picture to picture'},{'Work: ms that the game needs'},{'Late: late frames of the last 600'},{'Other numbers: load of a frame'}} end
    if r.id=='dev' then return {{'Developer mode',gold},{'Shows the row Cheats below this one. It has gifts and switches to test the game.'}} end
    if r.id=='cheats' then return {{'Cheats',gold},{'Gold, skills, a flying dragon, armour, weapons and switches.'}} end
    return {{'Norn',gold},{'Day '..M.day()..', '..M.clock()},{M.sun()},{G.where or ''}}
  end
  w.press=function(b)
    if w.tab==2 and U.dressing and U.dressing(b,w) then return true end
    return w.tab==U.book and Book.press(b,w)
  end
  w.hints=function(r)
    if w.tab==U.book then return Book.hints(r) end
    local t=w.tab
    if t==1 then return {{'a',r.item and X.items[r.item.id].slot and 'Wear' or 'Use'},{'x','Drop'},{'y','Quick'},{'b','Close'}} elseif t==2 then local l=r.item and {{'a','Take off'},{'y','Change'},{'x','Turn'},{'b','Close'}} or {{'a','Choose'},{'x','Turn'},{'b','Close'}} if U.dressing then if #l>3 then l[3]={'l2','Outfits'} else table.insert(l,#l,{'l2','Outfits'}) end end return l elseif t==3 then return {{'a','Raise, hold or fade'},{'b','Close'}} elseif t==4 then return {{'a','Cast'},{'x','Make ready'},{'b','Close'}} end
    return (t==U.system or r.beasts) and {{'a','Select'},{'b','Close'}} or t==6 and r.quest and {{'x','Give up'},{'b','Close'}} or {{'b','Close'}}
  end
  w.act=function(r,b)
    local h=G.hero
    if w.tab==1 and r.item then
      if b=='a' then local d=X.items[r.item.id] local n=#U.stack if M.use(r.item) and (d.house or d.id=='boat' or d.id=='waystone' or d.id=='treasure_map') then for i=n,1,-1 do if U.stack[i]==w then return 'close' end end end
      elseif b=='x' then
        if X.items[r.item.id].kind=='key' or X.items[r.item.id].named or r.item.runes and #r.item.runes>0 then G.say('You keep that.') G.sound('deny') return end
        for i,q in ipairs(h.pack) do if q==r.item then table.remove(h.pack,i) break end end
        -- An item is not a dead body, so no creature can raise it.
        local look=require'hero'.lying(r.item)
        G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,fx=h.fx,fy=h.fy,age=0,look=look,icon=not look and (X.items[r.item.id].icon or 'i_bundle') or nil,t=240,name=G.itemName(r.item),items={r.item},tall=-10,lift=0,small=true,raised=true} G.weigh() G.sound('equip')
      elseif b=='y' then for _,id in ipairs(M.quickList) do if id==r.item.id then h.quick=id G.say(X.items[id].name..' is ready on '..U.key('y')..'.') G.sound('equip') return end end G.sound('deny') end
    elseif w.tab==2 then
      if r.item and b=='a' then M.unequip(r.slot)
      elseif b=='x' then F.worn.side=(F.worn.side+1)%8 G.sound('move')
      elseif b=='a' or b=='y' then if #M.fitting(r.slot)>0 then U.open('slot',r.slot) else G.say('Nothing in your pack fits here.') G.sound('deny') end end
    elseif w.tab==3 and b=='a' then h.mode[r.skill.id]=modes[h.mode[r.skill.id]] G.sound('move')
    elseif w.tab==4 and h.spells[r.spell.id] then
      h.spell=r.spell.id
      if b=='a' then U.stack={} G.cast(r.spell.id) else G.sound('equip') end
    elseif w.tab==6 and r.quest and b=='x' then M.drop(r.quest)
    elseif r.beasts and b=='a' then U.open('beasts')
    elseif r.book then if b=='a' then Book.act(r) end
    elseif w.tab==U.system and b=='a' then
      if r.id=='rate' then U.slow=not U.slow U.pace() U.saveOptions() G.sound('select')
      elseif r.id=='meter' then Meter.turn(not Meter.on) U.saveOptions() G.sound('select')
      elseif r.id=='dev' then Cheats.turn 'on' U.saveOptions() G.sound('select')
      elseif r.id=='cheats' then U.open('cheats')
      elseif r.id=='save' then G.say(M.save() and 'The realm is saved.' or 'The save failed.','ffda48') G.sound('rank')
      elseif r.id=='map' then U.open('map') elseif r.id=='help' then U.open('help') elseif r.id=='title' then M.save() U.stack={} U.toTitle() elseif r.id=='quit' then love.event.quit()
      else local A=U.audio local k=r.id=='sound' and 'volume' or 'music' A[k]=floor(((A[k]*10+1.5)%11))/10 U.saveOptions() G.sound('select') end
    end
  end
  return w
end
-- The sums of the worn gear for the Worn tab. Each row is {text,right text,colour,right colour}.
function U.sums()
  local h=G.hero
  local shield=h.gear.shield and X.items[h.gear.shield.id]
  local block=h.block+(shield and shield.block and h.skills.shields*.0032 or 0)
  local l={{('Armour %.0f'):format(h.ar),('Blocks %d%%'):format(block*100+.5),gold,gold}}
  l[#l+1]={('Weight %.0f of %.0f'):format(h.load,h.maxLoad),h.slowBy>0 and ('Slower %.0f%%'):format(h.slowBy*100) or nil,dim,dim}
  -- The plate has room for 2 to 4 rows. The sets that give something come first, and single pieces of a set come last.
  for step=1,2 do for _,q in ipairs(X.sets) do local n=h.sets[q.id] if n and (G.setStep(q,n) and 1 or 2)==step then l[#l+1]={q.name..' set',n..' of '..#q.pieces,nil,step==1 and green or dim} end end end
  return l
end
-- The items of the pack for one slot, in a window of their own.
make.slot=function(slot)
  local s=X.slot[slot]
  local w={title=s.name..': what fits',width=400,height=200,split=.42}
  w.status=carried
  w.rows=function()
    local l,it={},G.hero.gear[slot]
    if it then l[1]=itemRow(it,'worn') l[1].worn,l[1].rc=true,dim end
    for _,q in ipairs(M.fitting(slot)) do l[#l+1]=itemRow(q) end
    return l
  end
  w.detail=itemDetail
  w.hints=function(r) return {{'a',r.worn and 'Take off' or 'Wear'},{'b','Close'}} end
  w.act=function(r,b) if b=='a' then if r.worn then M.unequip(slot) else M.use(r.item) end return 'close' end end
  return w
end
make.help=function()
  local pages={
    {'Move and fight',{'Move with the D-pad or the stick. {a} acts: it strikes a foe, talks, opens, chops, mines and gathers.','Hold {a} to keep fighting or working. {b} rolls away from a blow. {l2} sneaks, and a strike from hiding hurts more. {a} makes a bow while you sneak and no foe is near.','{x} casts the ready spell and {l1} changes it. {y} uses the quick item and {r1} changes it. {r2} calls your steed, and {r2} again lets you get off.'}},
    {'Arms and wounds',{'The gold lines of a weapon or a shield tell what it can do. An axe breaks armour, a toothed blade makes a deep wound, and a spear hurts a foe that runs at you twice as much.','A drop beside a bar means that a wound bleeds. A broken shield means that armour is lost. A block keeps wounds and poison away, and a bandage closes your own wound. A hard blow of a lord halves what it heals, so step back first.','Stars above a head mean that a foe is stunned or blind. Thorns hold its feet, and a skull means that it runs away in fear.','Each lord carries a weapon that nobody can make. It stays with you when you die.'}},
    {'Armour',{'The page Worn of the menu shows each place for your gear. Press {y} there to change a piece.','A small diamond beside a name stands for one magic mark. The colour of the name tells the same.','Two pieces of one set give a small bonus, and four pieces give the full one. The text of a piece shows the next bonus.','A beast that carries you can wear armour too. It often keeps you in the saddle.','A piece in poor condition still helps. A worn-out piece does little, so visit a smith.'}},
    {'Clothes and dyes',{'Cloth has a use too. A Mage Coat holds mana, a Tunic hides you, and a Fine Robe makes a trader friendly. The gold lines of an item tell what it does.','Brew a pot of dye from herbs at a cauldron. A weaver in a town puts it on your gear, and gives one piece the look of another.','Press {l2} on the page Worn to save two outfits. {r2} on that page changes your clothes at once.'}},
    {'Heavy blows',{'A mark on the ground shows where a blow lands. It fills until the blow. Walk out of it, or roll with {b} at the last moment.','A creature rests after a heavy blow. Strike it then.','The colour of a name tells the danger. An orange foe takes half of your health with one blow, and a violet foe takes almost all of it.','Stand in front of a wall when a beast charges, and step aside. The wall stuns the beast.','Briars, silk and the drowned can hold your feet. A roll frees them, and a rider can leave the saddle.'}},
    {'Grow',{'There are no levels. Each skill rises when you use it, from the anvil to the bow.','All skills share one limit. Set a skill to fade when you want room for another.','Trainers in shops teach the first 30 points. Hard tasks teach more than easy ones.'}},
    {'Live in the realm',{'Mine ore, fell trees, gather herbs and cook what you catch. Make goods at forges, benches, cauldrons and fires.','Notice boards pay for hunts, goods and letters. A deed raises your own house on open ground.','A thorn arch, a steed and a good pair of boots all lead to the same places.'}},
    {'Beasts and steeds',{'A beast that is almost beaten kneels. Press {a} beside it to tame it. Each try makes it more sure of you, and the twelfth never fails. Hold {a} to strike on.','Pets fight beside you and share 3 places. A beast that can carry you is a steed. It needs no place, and it does not fight.','{r2} calls your steed on land and in caves. {b} is a gallop. The first blow after a run hurts half as much again.','A hard blow throws you from the saddle. A steed that falls rests for one day, and your sleep counts.'}},
    {'Travel',{'Thorn arches link the realm. An arch must know you before you can travel to it.','At night a wild bloom may take you to an arch that you have not found.','When you die you walk as a shade. Find an altar or a healer, then return to your remains.'}}}
  local n=1
  return {press=function(b) if b=='left' or b=='l1' or b=='up' then n=max(1,n-1) G.sound('move') return true elseif b=='right' or b=='r1' or b=='down' or b=='a' and n<#pages then n=min(#pages,n+1) G.sound('move') return true end end,
    draw=function()
      local pw,ph=min(U.w-16,360),190
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      panel(x,y,pw,ph) text(pages[n][1],x+pw/2,y+8,gold,'c')
      local ty=y+26
      for _,s in ipairs(pages[n][2]) do for _,q in ipairs(wrap(s:gsub('{(%w+)}',U.key),pw-24)) do text(q,x+12,ty,'e8e0f0') ty=ty+11 end ty=ty+6 end
      text(n..' of '..#pages,x+pw-10,y+ph-13,dim,'r') hint('a',n<#pages and 'Next' or 'Close',x+8,y+ph-14)
    end}
end

-- Loot, bank and stores ------------------------------------------------------
make.loot=function(b)
  local w={title=b.name,width=300,height=200,split=.46}
  w.rows=function() return itemRows(b.items) end
  w.empty='It is empty.'
  w.detail=itemDetail
  w.hints={{'a','Take'},{'x','Take all'},{'b','Close'}}
  w.act=function(r,k)
    if k=='x' or k=='y' then M.takeAll(b) if #b.items==0 then return 'close' end return end
    if k~='a' then return end
    for i,it in ipairs(b.items) do if it==r.item then if G.add(it) then table.remove(b.items,i) G.say('You take '..G.itemName(it)..'.') G.sound('coin') M.got(it) else G.say('Your pack is full.',red) end break end end
    if #b.items==0 then b.empty=true b.t=min(b.t,6) return 'close' end
  end
  return w
end
local function storage(title,list,limit,gold2)
  local w={title=title,tabs={'Store','Take'},split=.42}
  w.status=function() return #list..'/'..limit..'  '..carried() end
  w.rows=function(_,t)
    local rows=itemRows(t==1 and G.hero.pack or list)
    if gold2 then table.insert(rows,1,{icon='i_gold',text='Gold',right=''..(t==1 and G.hero.gold or G.hero.bankGold),coins=true,lines={{'Gold',gold},{'You carry '..G.hero.gold..'.'},{'The bank holds '..G.hero.bankGold..'.'},{'Death takes half of the gold you carry.',dim}}}) end
    return rows
  end
  w.detail=itemDetail
  w.hints={{'a','Move'},{'x','Move one'},{'b','Close'}}
  w.act=function(r,b)
    local h=G.hero
    local from,to=w.tab==1 and h.pack or list,w.tab==1 and list or h.pack
    if r.coins then
      local n=b=='x' and 100 or 1e9
      if w.tab==1 then n=min(n,h.gold) h.gold,h.bankGold=h.gold-n,h.bankGold+n else n=min(n,h.bankGold) h.gold,h.bankGold=h.gold+n,h.bankGold-n end
      G.sound('coin') return
    end
    local it=r.item
    if X.items[it.id].kind=='key' and w.tab==1 then G.say('You keep that.') G.sound('deny') return end
    if b=='x' and it.n>1 then if G.add(G.item(it.id,1),to,w.tab==1 and limit or nil) then it.n=it.n-1 end
    elseif G.add(it,to,w.tab==1 and limit or nil) then for i,q in ipairs(from) do if q==it then table.remove(from,i) break end end
    else G.say('There is no room.',red) G.sound('deny') return end
    G.weigh() G.sound('coin')
  end
  w.onclose=M.save
  return w
end
make.bank=function() return storage('Bank',G.hero.bank,100,true) end
make.store=function(q) return storage('House chest',q.store,60) end

-- Craft ----------------------------------------------------------------------
make.craft=function(station)
  local metal='iron'
  for i=#X.metals,1,-1 do local m=X.metals[i] if G.count(m.id)>0 and G.hero.skills.smithing>=m.skill then metal=m.id break end end
  local list=U.craftList(station)
  local w={title=X.stations[station],split=.45}
  -- The window opens at the kind that the hero made last.
  U.craftTab=U.craftTab or {}
  if #list>1 then
    w.tabs,w.tab={},min(#list,U.craftTab[station] or 1)
    for i,k in ipairs(list) do w.tabs[i]=k.name end
  end
  w.status=function() return station=='forge' and 'Metal: '..X.items[metal].name or carried() end
  w.rows=function(_,t)
    local l={}
    U.craftTab[station]=t
    if station=='forge' and list[t].name=='Goods' then l[1]={icon='i_forge_hammer',text='Mend worn gear',mend=true,lines={{'Mend worn gear',white},{'Uses 1 iron ingot for each worn item. Smithing decides how well it goes.'}}} end
    for _,r in ipairs(list[t].rows) do l[#l+1]={icon=X.items[r.id].icon,text=X.items[r.id].name..(r.n>1 and ' x'..r.n or '')..(r.from and ' from '..r.from or ''),recipe=r,c=M.canMake(r,metal) and white or dim,right=M.canMake(r,metal) and floor(M.chance(r,metal)*100)..'%' or nil} end
    return l
  end
  w.detail=function(r) return r.recipe and partLines(r.recipe,metal,true) or r.lines end
  w.hints=function() local l={{'a','Make'},{'x','Make 5'},{'b','Close'}} if station=='forge' then table.insert(l,3,{'r1','Metal'}) end return l end
  local function turn(d)
    local i=X.metal[metal].n
    repeat i=(i-1+d)%#X.metals+1 until M.knowsMetal(X.metals[i].id)
    metal=X.metals[i].id
    w.list=nil G.sound('move')
  end
  w.press=function(b) if station=='forge' and (b=='l1' or b=='r1') then turn(b=='l1' and -1 or 1) return true end end
  w.act=function(r,b)
    if r.mend then
      local _,l=M.repairCost()
      if #l==0 then G.say('Your gear is sound.') return end
      for _,it in ipairs(l) do if G.count('iron')<1 then G.say('You need more iron ingots.',red) break end G.take('iron',1) it.wear=max(0,it.wear-floor(30+G.hero.skills.smithing*.7)) G.train('smithing',30) end
      G.sound('anvil') G.recalc() G.say('You mend your gear.') return
    end
    for _=1,b=='x' and 5 or b=='a' and 1 or 0 do if not M.canMake(r.recipe,metal) then if b=='a' then M.make(r.recipe,metal) end break end M.make(r.recipe,metal) end
  end
  -- The icon of a piece of gear shows the metal that the player selects.
  local rows=w.rows
  w.rows=function(...)
    local l=rows(...)
    for _,q in ipairs(l) do local r=q.recipe if r and X.items[r.id].slot then q.item={id=r.id,mat=r.parts[1][1]=='metal' and metal or nil} end end
    return l
  end
  return w
end

-- Shops ----------------------------------------------------------------------
U.pages={}
make.shop=function(arg)
  local role,mob=arg.role,arg.mob
  local shop=X.shops[role]
  local tabs={}
  if #shop.sell>0 then tabs[#tabs+1]='Buy' end if #shop.buy>0 then tabs[#tabs+1]='Sell' end
  if shop.spells then tabs[#tabs+1]='Spells' end if #shop.teach>0 then tabs[#tabs+1]='Train' end
  if shop.heals or shop.rest or role=='smith' or shop.stable then tabs[#tabs+1]='Service' end
  if shop.stable then tabs[#tabs+1]='Cloth' end
  -- A pack can give a shop pages of its own: U.pages.Dye={rows=,act=,hints=,empty=}, and the shop names them in its field pages.
  for _,k in ipairs(shop.pages or {}) do tabs[#tabs+1]=k end
  local w={title=mob.name..', '..(mob.npc.title or ''),tabs=tabs,split=.44}
  w.status=function() return G.hero.gold..' gold  '..carried() end
  w.rows=function(_,t)
    local k=tabs[t]
    local h=G.hero
    w.empty,w.lively=nil,nil
    local page=U.pages[k]
    if page then w.empty=page.empty return page.rows(w) end
    if k=='Cloth' then w.empty,w.lively='You have no steed to dress.',1/20 return U.clothRows() end
    if k=='Buy' then local l={} for _,it in ipairs(M.stock(role,mob)) do local one=G.copy(it) local p=M.price(one) l[#l+1]={icon=X.items[it.id].icon,text=G.itemName(one),c=rarity(it),pips=markCount(it),right=''..p,rc=p<=h.gold and gold or red,item=one,stock=it} end return l
    elseif k=='Sell' then local l={} for _,it in ipairs(h.pack) do if M.buys(role,it) and it.id~='tome' then l[#l+1]=it end end return itemRows(l,function(it) return ''..M.price(G.copy(it),true) end)
    elseif k=='Spells' then local l={} for _,s in ipairs(X.spells) do l[#l+1]={icon='i_s_'..s.id,text=s.name,right=h.spells[s.id] and 'Known' or ''..M.spellCost(s),rc=h.spells[s.id] and green or gold,spell=s,lines={{s.name,white},{s.text},{'Circle '..s.circle..', mana '..s.mana},{'Best with Sorcery '..X.circleSkill[s.circle]+20},{'Your chance '..floor(G.spellChance(s)*100)..'%',gold}}} end return l
    elseif k=='Train' then local l={} for _,id in ipairs(shop.teach) do l[#l+1]={text=X.skill[id].name,right=h.skills[id]>=30 and 'Done' or ''..M.teachCost(id),teach=id,lines={{X.skill[id].name..' '..floor(h.skills[id]),white},{X.skill[id].text},{'One lesson adds 5, up to 30.'}}} end return l end
    local l={}
    if role=='smith' then local c,q=M.repairCost() l[#l+1]={text='Mend all worn gear',right=''..c,id='mend',cost=c,lines={{'Mend all worn gear',white},{#q..' items need work.'}}} end
    if shop.heals then l[#l+1]={text='Heal my wounds',right='20',id='heal',cost=20,lines={{'Heal my wounds',white},{'Restores health, closes a wound and removes poison.'}}} end
    if shop.rest then l[#l+1]={text='Rent a room',right='12',id='rest',cost=12,lines={{'Rent a room',white},{'Sleep until morning, or through the afternoon. This also saves the realm.'}}} l[#l+1]={text='Hear a rumour',right='3',id='rumour',cost=3,lines={{'Hear a rumour',white},{'A small coin loosens the tongue.'}}} end
    if shop.stable then
      if h.steeds.horse then l[#l+1]={text='Buy a riding horse',c=dim,right='Yours',rc=green,id='horse',lines={{'Riding horse',white},{'You have a horse already.'}}}
      else l[#l+1]={text='Buy a riding horse',right='450',id='horse',cost=450,rc=h.gold>=450 and gold or red,lines={{'Riding horse',white},{'It carries you, and it needs no place among your pets.'},{'Press '..U.key('r2')..' to call it.'}}} end
      l[#l+1]={text='Ask about steeds',id='advice',lines={{'Ask about steeds',white},{'Words of a person who has fallen from each of them.'}}}
      for _,m in ipairs(G.mobs) do if m.pet and not m.steed and not m.dead and G.dist(m,h)<14 then l[#l+1]={text='Board: '..m.name,id='board',mob=m,lines={{'Leave '..m.name..' here.',white},{'Every stable can return it to you.'}}} end end
      for i,p in ipairs(h.stable) do l[#l+1]={text='Claim: '..p.name,id='claim',i=i,c=green,lines={{'Claim '..p.name,white}}} end
    end
    return l
  end
  w.detail=itemDetail
  w.paint=function(r,x,y,wide) return r.cloth and U.clothPicture(r,x,y,wide) or 0 end
  w.hints=function() local k=tabs[w.tab] if U.pages[k] then local q=U.pages[k].hints return type(q)=='function' and q(rowsOf(w)[w.sel] or {},w) or q elseif k=='Cloth' then return {{'a','Buy'},{'x','Next steed'},{'b','Close'}} elseif k=='Buy' then return {{'a','Buy'},{'x','Buy 10'},{'b','Close'}} elseif k=='Sell' then return {{'a','Sell'},{'x','Sell all'},{'b','Close'}} end return {{'a','Pay'},{'b','Close'}} end
  w.act=function(r,b)
    local h=G.hero
    local page=U.pages[tabs[w.tab]]
    if page then return page.act(r,b,w,mob) end
    if r.cloth then if b=='a' then U.buyCloth(r.cloth) elseif b=='x' then U.nextCustomer() G.sound('move') end
    elseif r.stock then local n=b=='x' and X.items[r.item.id].stack and 10 or 1 if b=='a' or b=='x' then M.buy(r.stock,n,mob.npc.stock) end
    elseif r.item then if b=='a' or b=='x' then if r.item.marks and b=='x' then return end M.sell(r.item,b=='x' and r.item.n or 1) end
    elseif r.spell then M.learn(r.spell) elseif r.teach then M.teach(r.teach)
    elseif r.id=='advice' then local l={} for i,s in ipairs(X.talk.stable) do l[i]=s:gsub('{(%w+)}',U.key) end U.open('say',{who=mob.name,text=l})
    elseif r.id=='horse' then M.buyHorse() elseif r.id=='board' then M.board(r.mob) elseif r.id=='claim' then M.claim(r.i)
    elseif r.cost then
      if h.gold<r.cost then G.say('You need '..r.cost..' gold.',red) G.sound('deny') return end
      if r.id=='mend' then local _,q=M.repairCost() if #q==0 then return end for _,it in ipairs(q) do it.wear=nil end G.recalc() G.sound('anvil') G.say('Your gear is sound again.')
      elseif r.id=='heal' then h.hp=h.max h.poison,h.poisonT,h.bleed=nil,0,nil G.sound('heal') G.say('Your wounds close.')
      elseif r.id=='rest' then if G.quiet>=6 then h.gold=h.gold-r.cost end M.sleep() return 'close'
      elseif r.id=='rumour' then h.gold=h.gold-3 local s=X.rumours[math.random(#X.rumours)] U.open('say',{who=mob.name,text={s}}) G.sound('coin') return end
      h.gold=h.gold-r.cost
    end
  end
  return w
end

-- Jobs, talk, pets, houses -----------------------------------------------------
make.jobs=function()
  local t=M.townHere()
  local w={title='Notice board of '..P.towns[t].name,split=.5}
  w.rows=function()
    local l={}
    for _,q in ipairs(G.hero.quests) do if q.town==t and M.ready(q) then l[#l+1]={text=q.title,right='Paid '..q.gold,rc=gold,quest=q,done=true,c=green} end end
    for _,q in ipairs(M.jobs(t)) do if not q.taken then l[#l+1]={text=q.title,right=''..q.gold,rc=gold,quest=q} end end
    return l
  end
  w.detail=function(r) return {{r.quest.title,white},{r.quest.text},{'Pays '..r.quest.gold..' gold.',gold},{r.done and 'You have done this job.' or 'New jobs come each day.',r.done and green or dim}} end
  w.hints={{'a','Accept or finish'},{'b','Close'}}
  w.act=function(r,b) if b=='a' then if r.done then M.finish(r.quest) else M.accept(r.quest) end end end
  return w
end
-- A person speaks. Buttons turn the pages and the last page may ask a question.
make.say=function(a)
  local n=1
  return {press=function(b)
      if b=='a' or b=='b' then
        if n<#a.text then n=n+1 G.sound('move') elseif a.ask then U.close() if b=='a' then a.ask() elseif a.no then a.no() end else U.close() if a.done then a.done() end end
      end
      return true
    end,
    draw=function()
      local pw=min(U.w-12,380) local l=wrap(a.text[n],pw-24)
      local ph=34+#l*11 local x,y=floor((U.w-pw)/2),U.h-ph-8
      panel(x,y,pw,ph) text(a.who,x+9,y+6,gold)
      for i,s in ipairs(l) do text(s,x+12,y+8+i*11,'f0e8f8') end
      local hx=hint('a',n<#a.text and 'Next' or a.ask and (a.yes or 'Yes') or 'Close',x+9,y+ph-13) if a.ask and n==#a.text then hint('b','No',hx,y+ph-13) end
    end}
end
-- The words of the Warden when she gives these treasures of the lords.
function U.owedText(l)
  local names,lords,who={},0,nil
  for i,b in ipairs(X.lords) do
    local some
    for _,id in ipairs(l) do if id==b.weapon or id=='seal_'..i then names[#names+1]=(id==b.weapon and '' or 'the ')..X.items[id].name some=true end end
    if some then lords,who=lords+1,b.name end
  end
  local last=table.remove(names)
  local one=#names==0
  return {
    lords==1 and who..' fell by your hand, but you left a treasure in the lair.' or ({'','Two','Three','Four','Five','Six'})[lords]..' lords fell by your hand, but you left their treasures in the lairs.',
    'My scouts went back and found '..(one and '' or table.concat(names,', ')..' and ')..last..'.',
    'Nobody has a better right to '..(one and 'it' or 'them')..'. Take what you won.'
  }
end
-- The words of the Warden with her gifts. An old save can get more than one of them.
function U.giftText(l)
  if #l==1 then return l[1].text end
  local names={}
  for i,q in ipairs(l) do names[i]=X.items[q.id].name end
  local last=table.remove(names)
  return {
    'I counted your seals, and then I counted my debts. My list is longer.',
    'Take these parts of my own armour: '..table.concat(names,', ')..' and '..last..'.',
    'The armour knows its parts. Wear all of them, and few blows find you.'
  }
end
make.story=function(m)
  local h,n=G.hero,G.seals()
  h.paid=h.paid or 0
  if h.story==1 then return make.say{who=m.name,text=X.story[1],done=function() h.story=2 h.gold=h.gold+100 G.give('heal_potion',3) G.say('The Warden gives you 100 gold and 3 red potions.',gold) G.sound('rank') end} end
  -- The treasures come first, and the next talk continues the story.
  local owed=M.owed()
  if #owed>0 then return make.say{who=m.name,text=U.owedText(owed),done=M.giveOwed} end
  local gifts=M.gifts()
  if #gifts>0 then return make.say{who=m.name,text=U.giftText(gifts),done=M.giveGifts} end
  if h.story==2 and n>=5 then return make.say{who=m.name,text=X.story[3],done=function() h.story=3 h.gold=h.gold+1500 G.say('The Warden gives you 1500 gold.',gold) G.sound('triumph') end} end
  if h.story==2 and n>h.paid then h.paid=n return make.say{who=m.name,text={'You carry another seal. The hall breathes easier.','Take this, and rest before the next road.'},done=function() h.gold=h.gold+300 local it=G.loot(n+1,2) G.add(it) G.say('The Warden gives you 300 gold and '..G.itemName(it)..'.',gold) G.sound('rank') end} end
  return make.say{who=m.name,text=h.story==2 and X.story[2] or h.story==3 and {'Thornkeep waits in the Blight. Bring potions and a good blade.'} or X.story[4]}
end
make.escort=function(m) local q=M.escort(m) return make.say{who=m.name,text={'The roads are not safe. Will you take me to '..P.towns[q.toTown].name..'? I can pay '..q.gold..' gold.'},ask=function() M.startEscort(m,q) end,yes='Lead the way'} end
make.house=function(q)
  local p=X.houses[q.plan]
  local w={title='Your '..p.name,width=300,height=180,split=.45}
  w.rows=function()
    local l={{text='Rest',id='rest',lines={{'Rest',white},{'Sleep and save the realm.'}}}}
    for _,k in ipairs({'forge','bench','brew','anvil','weave'}) do local s=X.stationThings[k] l[#l+1]={text='Add: '..s[1],right=''..s[2],rc=gold,id='add',k=k,lines={{'Add a '..s[1],white},{#q.add..' of '..#p.slots..' places used.'}}} end
    l[#l+1]={text='Sell this house',right=''..floor(p.price*.7),id='sell',c=red,lines={{'Sell this house',white},{'You get '..floor(p.price*.7)..' gold. The chest moves to your pack.'}}}
    return l
  end
  w.detail=function(r) return r.lines end
  w.act=function(r) if r.id=='rest' then M.sleep() return 'close' elseif r.id=='add' then M.addStation(q,r.k) else U.open('say',{who='Your '..p.name,text={'Do you want to sell this house?'},yes='Sell it',ask=function() M.raze(q) U.stack={} end}) end end
  return w
end
make.build=function(a) G.placing=a return nil end
make.waystones=function(fn)
  local w={title='Choose a place',width=240,height=180}
  w.rows=function() local l={} for _,it in ipairs(G.wayList) do l[#l+1]={icon=X.items[it.id].icon,text=it.place.name,item=it} end return l end
  w.act=function(r) U.stack={} fn(r.item) return 'close' end
  return w
end
make.arches=function()
  local h=G.hero
  local w={title='The thorn arch',width=300,height=220,split=.44}
  w.rows=function()
    local l={}
    if G.night() and h.y<LAND then l[1]={text='Wild bloom',c=violet,wild=true,lines={{'Wild bloom',violet},{'Tonight the bloom opens on an arch that you do not know. Nobody can say which one.'}}} end
    -- A hidden arch has no row until it knows the hero.
    for i,a in ipairs(P.arches) do if h.arches[i] or not a.hidden then
      l[#l+1]={text=h.arches[i] and a.name or 'Unknown arch',c=h.arches[i] and white or dim,arch=i,lines=h.arches[i] and {{a.name,white},{(World.regionName(a.x,a.y+3))},{floor(math.sqrt((a.x-h.x)^2+(a.y-h.y)^2))..' paces away',dim}} or {{'Unknown arch',dim},{'Walk to an arch once and it knows you.'}}}
    end end
    return l
  end
  w.detail=function(r) return r.lines end
  w.hints={{'a','Travel'},{'b','Close'}}
  w.act=function(r,b)
    if b~='a' then return end
    local i=r.arch
    if r.wild then local u,all={},{} for k,a in ipairs(P.arches) do if h.arches[k] then all[#all+1]=k elseif not a.hidden then u[#u+1]=k end end if #u==0 then u=all end i=u[math.random(#u)] elseif not h.arches[i] then G.sound('deny') return end
    G.travel(P.arches[i].x+1,P.arches[i].y+3)
    return 'close'
  end
  return w
end
make.death=function()
  local w={title='You are dead',width=290,height=130,split=.5}
  w.rows=function() return {{text='Walk as a shade',id='walk',lines={{'Walk as a shade',white},{'Find an altar or a healer. Your remains lie here for 15 minutes.'}}},{text='Drift to a town',id='drift',lines={{'Drift to a town',white},{'Wake near a healer in the closest town you know.'}}}} end
  w.detail=function(r) return r.lines end
  w.hints={{'a','Choose'}}
  w.press=function(b) return b=='b' or b=='start' or b=='back' end
  w.act=function(r) if r.id=='drift' then local bodies=G.bodies local mine for _,b in ipairs(bodies) do if b.hero then mine=b end end local t=G.nearestTown() local at=t.heal or {t.x,t.y+5} G.travel(at[1]+1,at[2]+2) end return 'close' end
  return w
end
make.ending=function()
  local h=G.hero
  local n,t=0,0
  return {lively=0,press=function(b) if b=='a' and t>1.5 then U.close() M.save() end return true end,update=function(dt) t=t+dt end,draw=function()
    g.setColor(.03,.02,.06,.86) g.rectangle('fill',0,0,U.w,U.h)
    local cy=U.h/2
    g.push() g.scale(2) text('THE THORNS WITHER',U.w/4,(cy-70)/2,gold,'c') g.pop()
    for i,s in ipairs({'The Hollow King is gone, and the last of the six seals is free.','The briar lets go of Thornkeep, one stem at a time.','In Rowanmere they ring the bell until the rope breaks.','They call you Thornbreaker, '..h.name..'.','The realm stays open. Go where you like.'}) do text(s,U.w/2,cy-34+i*14,'f0e8f8','c',min(1,max(0,t*1.2-i*.5))) end
    if t>1.5 then hint('a','Continue',U.w/2-30,cy+62) end
  end}
end

-- Maps -------------------------------------------------------------------------
local tones={water={42,88,138},murk={58,92,78},lava={226,92,44},ice={176,214,240},cobble={156,148,164},dirt={166,130,90},sand={226,198,142},mud={110,94,70},rock={134,130,144},ash={94,86,98},blight={96,66,102},dry={178,164,92},grass={106,154,72},forest={66,116,58},snow={228,236,246}}
-- The ground of a pack has its colour in D.tints. Without one it gets the colour of rock.
setmetatable(tones,{__index=function(t,name) if name then t[name]=D.tints[name] or t.rock return t[name] end end})
local mapImage,mapData,radarImage,radarShader,radarVersion
local charted,fresh=0,false  -- The finished rows of the realm map. The second value is true when the image shows them.
local landMap
-- The realm map turns the land by 45 degrees. MX is the column of its north corner.
local MW,MH,MX=(W+LAND)/2,(W+LAND)/4,LAND/2
for name,c in pairs(D.tints) do tones[name]=c end
-- A land with the field veil stays below mist on the maps until the hero has the flag of that name.
local veils,veiled={},false
for i,r in ipairs(P.regions) do if r.veil then veils[i],veiled=r.veil,true end end
for i,t in ipairs(P.towns) do if t.veil then veils[100+i]=t.veil end end
-- Return true when mist hides the tile i.
local function hidden(i) local v=veils[World.region[i]] return v and not (G.hero and G.hero.flags[v]) end
-- Draw both maps again after a land comes out of its mist.
-- A pack can add its own marks to the realm map: x, y, name and colour.
function U.marks() return {} end
function U.unveil() World.changed={} World.mapVersion=World.mapVersion+1 end
-- Draw the tile x,y on the realm map. The map shows one of four tiles.
local function plot(x,y)
  local u,v=(x-y-1)/2+MX,(x+y-1)/4
  if x<0 or y<0 or x>=W or y>=LAND or v%1~=0 or u%1~=0 then return end
  local px=ffi.cast('uint8_t*',mapData:getFFIPointer())+(v*MW+u)*4
  local i=y*W+x
  local t=World.terrain[i]
  if veiled and t>0 and hidden(i) then
    -- Bands of mist over the sea.
    local k=.5+.5*sin(x*.31+y*.17+2*sin((x-y)*.13))
    px[0],px[1],px[2],px[3]=58+64*k,92+58*k,128+48*k,255
  elseif t>0 then
    local c=tones[D.terrain[t]]
    local s=World.shade[i]/226
    local th=World.thing[i]
    if th>0 and D.things[th].tall then s=s*.78 end
    local r,gg,bb=c[1],c[2],c[3]
    if World.build[i]>0 then r,gg,bb=186,92,64 elseif World.floor[i]>0 then r,gg,bb=176,166,170 end
    px[0],px[1],px[2],px[3]=min(255,r*s),min(255,gg*s),min(255,bb*s),255
  else px[0],px[1],px[2],px[3]=29,62,97,255 end
end
-- Draw the next rows of the realm map. Return true when there was work. The whole map takes longer than one frame.
function U.chart(rows)
  if charted>=MH then return false end
  mapData=mapData or love.image.newImageData(MW,MH)
  -- Only the part between the west corner and the east corner of the land has tiles in this row.
  for v=charted,min(MH-1,charted+rows-1) do
    for u=max(0,MX-1-2*v,MX+1+2*v-LAND),min(MW-1,MX+2*v,MX+W-2-2*v) do plot(u-MX+1+2*v,2*v-u+MX) end
  end
  charted,fresh=min(MH,charted+rows),false
  return true
end
function U.map()
  landMap()
  U.chart(MH)
  if not mapImage then mapImage=g.newImage(mapData) mapImage:setFilter('linear','nearest') elseif not fresh then mapImage:replacePixels(mapData) end
  fresh=true
  return mapImage
end
-- Each dungeon level draws its own map as the hero explores.
World.seen=ffi.new('uint8_t[?]',W*(D.H-LAND))
local level={data=nil,image=nil}
local function drawCell(x,y)
  -- x and y count from the corner of the level.
  local i=(level.sy+y)*W+level.sx+x
  if World.seen[i-LAND*W]==0 or World.floor[i]==0 and World.terrain[i]==0 then return end
  local th,f=World.thing[i],World.floor[i]
  local k=th>0 and D.things[th]
  local r,gg,b=132,118,140
  if k and k.wall then r,gg,b=66,56,82 elseif f==D.f.lavapool then r,gg,b=226,92,44 elseif f==D.f.waterpool then r,gg,b=52,100,150
  elseif D.lift[f]>0 or D.decks[D.floors[f]] then r,gg,b=150,112,74
  elseif f==0 and World.height[i]==0 then r,gg,b=30,30,58
  elseif f==0 then local c=tones[D.terrain[World.terrain[i]]] local s=D.wet[D.terrain[World.terrain[i]]] and 1 or .8 r,gg,b=c[1]*s,c[2]*s,c[3]*s end
  if k and (k.use=='enter' or k.use=='rope') then r,gg,b=255,218,72 elseif k and k.use=='chest' and not G.openChests[i] then r,gg,b=101,250,255 elseif k and k.use=='altar' then r,gg,b=154,224,90 end
  local o=(floor((x+y)/2)*2*SLOT+x-y+SLOT-1)*4
  local px=level.px
  px[o],px[o+1],px[o+2],px[o+3]=r,gg,b,255
  px[o+4],px[o+5],px[o+6],px[o+7]=r,gg,b,255
end
local function levelMap()
  local h=G.hero
  local sx,sy=World.bounds(h.x,h.y)
  if not level.data then level.data=love.image.newImageData(2*SLOT,SLOT) level.px=ffi.cast('uint8_t*',level.data:getFFIPointer()) level.image=g.newImage(level.data) level.image:setFilter('nearest','nearest') end
  -- An open chest, a new rope or a gate of a pack changes the map of the level.
  if level.sx~=sx or level.sy~=sy or level.version~=World.caveVersion then
    level.sx,level.sy,level.version,level.dirty=sx,sy,World.caveVersion,true
    ffi.fill(level.px,2*SLOT*SLOT*4)
    level.marks={}
    for y=0,SLOT-1 do for x=0,SLOT-1 do
      drawCell(x,y)
      local k=D.things[World.thing[(sy+y)*W+sx+x]]
      if k and (k.use=='enter' or k.use=='rope' or k.use=='chest' or k.use=='altar') then level.marks[#level.marks+1]={x,y} end
    end end
  end
  if level.dirty then
    -- The cells of a row overlap, so the ways and the chests come last.
    for i=1,#level.marks do local q=level.marks[i] drawCell(q[1],q[2]) end
    level.dirty=false level.image:replacePixels(level.data)
  end
  return level.image,sx,sy
end
function U.explore()
  local h=G.hero
  if not h or h.y<LAND then return end
  local cx,cy=floor(h.x),floor(h.y)
  if cx==level.cx and cy==level.cy then return end
  level.cx,level.cy=cx,cy
  if not level.sx then levelMap() end
  -- A level without a map stays dark.
  if World.nomap(h.x,h.y) then return end
  local sx,sy=level.sx,level.sy
  -- Draw only the cells that are new. The next cave place stays dark.
  local x0,y0,x1,y1=World.bounds(h.x,h.y)
  for y=max(y0,cy-8),min(y1,cy+8) do for x=max(x0,cx-8),min(x1,cx+8) do
    local i=(y-LAND)*W+x
    if World.seen[i]==0 and (x-cx)^2+(y-cy)^2<68 then
      World.seen[i]=1
      if sx==x0 and sy==y0 then drawCell(x-sx,y-sy) level.dirty=true end
    end
  end end
end
function U.forget() level.sx=nil level.cx=nil U.goalList=nil end
-- The places that the current goals point at. On the land, a goal in a cave shows at the door of the cave.
-- In a cave, the maps show only the goals in the same level.
function U.goals()
  local h=G.hero
  local l={}
  local function add(x,y,name,c)
    if not World.together(x,y,h.x,h.y) then
      if h.y>=LAND then return end
      x,y=World.door(x,y)
    end
    if x then l[#l+1]={x=x,y=y,name=name,c=c} end
  end
  local n=G.seals()
  local hall=P.towns[1].hall
  if h.story==1 or h.story==2 and n>=5 or #M.owed()+#M.gifts()>0 then add(hall[1],hall[2],'The Warden',gold) end
  if (h.story==2 and n<5 or h.story>2) and not h.won then for _,d in ipairs(P.dungeons) do if d.seal and not h.seals[d.seal] and (h.story==3 or d.seal<6) then add(d.ex,d.ey,d.name,gold) end end end
  for _,q in ipairs(h.quests) do
    local t=(M.ready(q)) and q.town or q.toTown
    if t then local b=P.towns[t].board add(b[1],b[2],P.towns[t].name,green) end
    if q.x and not M.ready(q) then add(q.x,q.y,q.place or q.title,green) end
  end
  if h.dig then local q=P.digs[h.dig.dig] add(q[1],q[2],'Treasure',red) end
  for _,b in ipairs(G.bodies) do if b.hero then add(b.x,b.y,'Your remains',violet) end end
  return l
end
-- A skull of 7 by 7 pixels with a dark edge.
local skull
local function sign(x,y,c)
  if not skull then
    local rows={'.#####.','#######','#..#..#','#..#..#','###.###','.#####.','.#.#.#.'}
    local function on(i,j) return j>0 and j<8 and rows[j]:sub(i,i)=='#' end
    local data=love.image.newImageData(9,9)
    for j=0,8 do for i=0,8 do
      if on(i,j) then data:setPixel(i,j,1,1,1,1)
      elseif on(i-1,j) or on(i+1,j) or on(i,j-1) or on(i,j+1) then data:setPixel(i,j,.04,.02,.07,1) end
    end end
    skull=g.newImage(data) skull:setFilter('nearest','nearest') data:release()
  end
  color(c) g.draw(skull,floor(x)-4,floor(y)-4)
end
local function marker(x,y,c,s) g.setColor(.04,.02,.07,1) g.rectangle('fill',x-s-1,y-s-1,s*2+2,s*2+2) color(c) g.rectangle('fill',x-s,y-s,s*2,s*2) end
-- Write the name of a place beside its mark on the realm map. A name that covers another one moves above, below or beside the mark.
-- Without room it waits for a closer view. dy is the first place of the name, in pixels below the mark.
local names={n=0,s={},x=ffi.new('float[96]'),y=ffi.new('float[96]'),w=ffi.new('float[96]')}
local function label(s,x,y,c,dy)
  -- A place outside the window has no name. A name at the edge moves inwards, so that the player can read all of it.
  if x<0 or x>U.w or y<14 or y>U.h-15 then return end
  local w,n=width(s),names.n
  for k=1,5 do
    local u=max(w/2+4,min(U.w-w/2-4,k==4 and x+w/2+5 or k==5 and x-w/2-5 or x))
    local v=max(16,min(U.h-26,y+(k==1 and dy or k==2 and 4 or k==3 and -13 or -5)))
    local free=n<96
    for i=0,n-1 do
      local p,q=abs(u-names.x[i]),abs(v-names.y[i])
      -- A goal can have the name of its place. The name then shows once.
      if names.s[i]==s and s~='?' and p<40 and q<20 then return end
      if p<(w+names.w[i])/2+3 and q<9 then free=false end
    end
    if free then
      names.s[n],names.x[n],names.y[n],names.w[n],names.n=s,u,v,w,n+1
      return text(s,u,v,c,'c')
    end
  end
end
-- Return true when the realm map shows the door of the cave i.
local function known(i,d) local h=G.hero return h.found and h.found[i] or d.seal and h.story>=2 end
make.map=function()
  local h=G.hero
  local under=h.y>=LAND
  local zoom=under and 3 or 1
  local cx,cy
  if under then local _,sx,sy=levelMap() cx,cy=(h.x-sx)-(h.y-sy)+SLOT,((h.x-sx)+(h.y-sy))/2 else cx,cy=(h.x-h.y)/2+MX,(h.x+h.y)/4 end
  local cave,depth=World.level(h.x,h.y)
  local none=World.nomap(h.x,h.y)
  local lairs=under and {} or M.lairs()
  local title=fit(under and G.where..(cave and #cave.levels>1 and ', level '..depth..' of '..#cave.levels or '') or 'The realm of Norn',U.w-90)
  return {press=function(b)
      if b=='x' or b=='y' then if under then zoom=zoom==2 and 3 or 2 else zoom=zoom==1 and 2 or zoom==2 and .5 or 1 end G.sound('move')
      elseif b=='b' or b=='back' or b=='start' or b=='a' then U.close() end
      return true
    end,
    pan=function(dx,dy,dt) cx,cy=max(0,min(under and 2*SLOT or MW,cx+dx*150*dt/zoom)),max(0,min(under and SLOT or MH,cy+dy*110*dt/zoom)) end,
    draw=function()
      if under then g.setColor(.05,.04,.09,1) else g.setColor(29/255,62/255,97/255,1) end g.rectangle('fill',0,0,U.w,U.h)
      local ox,oy=floor(U.w/2-cx*zoom),floor(U.h/2-cy*zoom)
      if zoom==.5 then ox,oy=floor((U.w-MW/2)/2),floor((U.h-MH/2)/2) end
      g.setColor(1,1,1)
      if none then text(none,U.w/2,U.h/2-6,white,'c')
      elseif under then
        local img,sx,sy=levelMap()
        g.draw(img,ox,oy,0,zoom,zoom)
        names.n=0
        for _,q in ipairs(U.goals()) do
          local x,y=ox+(q.x-sx-q.y+sy+SLOT)*zoom,oy+(q.x-sx+q.y-sy)/2*zoom
          marker(x,y,q.c,2) label(q.name,x,y,q.c,4)
        end
        local x,y=h.x-sx,h.y-sy
        if floor(love.timer.getTime()*3)%2==0 then marker(ox+(x-y+SLOT)*zoom,oy+(x+y)/2*zoom,white,2) end
      else
        g.draw(U.map(),ox,oy,0,zoom,zoom)
        local function at(x,y) return ox+((x-y)/2+MX)*zoom,oy+(x+y)/4*zoom end
        local goals=U.goals()
        -- The marks come first, so that no mark covers a name. The most important names get the best places.
        for i,a in ipairs(P.arches) do if h.arches[i] then local x,y=at(a.x,a.y) marker(x,y,'ffa040',1) end end
        -- A cave below another cave has no door on the land.
        for i,d in ipairs(P.dungeons) do if known(i,d) then
          if d.ey<LAND then local x,y=at(d.ex,d.ey) marker(x,y,red,1) end
          for _,q in ipairs(d.doors or {}) do local x,y=at(q.x,q.y) marker(x,y,red,1) end
        end end
        for _,q in ipairs(G.houses) do local x,y=at(q.x+3,q.y+3) marker(x,y,ice,1) end
        local marks=U.marks()
        for _,q in ipairs(marks) do local x,y=at(q.x,q.y) marker(x,y,q.c,1) end
        for _,q in ipairs(goals) do local x,y=at(q.x,q.y) marker(x,y,q.c,2) end
        -- The skull is red while the owner is at home, and grey while he is away. A lair that is a goal keeps the colour of the goal.
        for _,q in ipairs(lairs) do
          local x,y=at(q.x,q.y)
          local c=q.news and 'a79bb8' or 'ff6a5a'
          for _,o in ipairs(goals) do if o.x==q.x and o.y==q.y then c=o.c end end
          sign(x,y,c)
        end
        -- No name covers the hero.
        local hx,hy=at(h.x,h.y)
        names.n,names.s[0],names.x[0],names.y[0],names.w[0]=1,'',hx,hy-5,4
        if zoom==2 then for _,q in ipairs(goals) do local x,y=at(q.x,q.y) label(q.name,x,y,q.c,5) end end
        for i,t in ipairs(P.towns) do local x,y=at(t.x,t.y) if h.towns[i] or zoom>.5 and not t.hidden then label(h.towns[i] and t.name or '?',x,y,h.towns[i] and white or dim,-5) end end
        if zoom>.5 then
          for _,q in ipairs(G.houses) do local x,y=at(q.x+3,q.y+3) label('Home',x,y,ice,4) end
          for i,d in ipairs(P.dungeons) do if d.ey<LAND and known(i,d) then local x,y=at(d.ex,d.ey) label(d.name,x,y,'ffb0b8',5) end end
        end
        if zoom>=1 then for _,q in ipairs(marks) do local x,y=at(q.x,q.y) label(q.name,x,y,q.c,4) end end
        -- The view from near also names the owner of a lair.
        if zoom>=1 then for _,q in ipairs(lairs) do
          local x,y=at(q.x,q.y)
          if zoom==2 then label(q.news and q.name..', '..q.news or q.name,x,y,q.news and dim or red,14) elseif q.left and q.news then label(q.news,x,y,dim,14) end
        end end
        if floor(love.timer.getTime()*3)%2==0 then marker(hx,hy,white,2) end
      end
      g.setColor(.05,.03,.08,.82) g.rectangle('fill',0,0,U.w,14) g.rectangle('fill',0,U.h-15,U.w,15)
      text(title,6,3,gold) text('Day '..M.day()..', '..M.clock(),U.w-6,3,'d8cce4','r')
      hint('b','Close',none and 6 or hint('x','Zoom',6,U.h-13),U.h-13) text(none and '' or under and 'Gold: ways  Blue: chests' or 'White: you  Gold: story  Green: jobs  Skull: lair',U.w-6,U.h-12,dim,'r')
    end}
end

-- The display during play --------------------------------------------------------
-- The compass rotates the surface map and clips it to the brass rim.
local mini={center={0,0,0,0}}
-- Draw the tiles from x,y into a block of w by h pixels.
local function survey(x,y,w,h)
  local data=love.image.newImageData(w,h)
  local px=ffi.cast('uint8_t*',data:getFFIPointer())
  for k=0,w*h-1 do
    local u=k%w
    local i=(y+(k-u)/w)*W+x+u
    local t=World.terrain[i]
    local c=tones[D.terrain[t]] or tones.water
    local r,v,b=c[1],c[2],c[3]
    local th,house=World.thing[i],World.build[i]
    if veiled and t>0 and hidden(i) then r,v,b,th,house=104,132,158,0,0
    elseif th>0 and D.things[th].wall then r,v,b=75,65,49
    elseif house>0 then
      if P.buildings[house].roof=='slate' then r,v,b=88,94,110 else r,v,b=154,78,50 end
    elseif World.floor[i]>0 then r,v,b=150,137,108
    elseif th>0 and D.things[th].tall then r,v,b=55,78,32
    elseif t==D.t.grass then r,v,b=132,150,85
    elseif t==D.t.cobble then r,v,b=182,163,132 end
    local s=max(.72,World.shade[i]/223)
    local o=k*4
    px[o],px[o+1],px[o+2],px[o+3]=min(255,r*s),min(255,v*s),min(255,b*s),255
  end
  return data
end
-- The whole realm takes longer than one frame, so a felled tree changes only its own tiles.
local surveyed
function landMap()
  if radarVersion==World.mapVersion then return radarImage end
  local list=World.changed
  if surveyed~=list or #list>400 then
    World.changed={}
    surveyed,charted=World.changed,0
    local data=survey(0,0,W,LAND)
    if radarImage then radarImage:replacePixels(data) else radarImage=g.newImage(data) end
    data:release()
  else
    -- A tree or a wall also throws a shade over two tiles.
    for k=#list,1,-1 do
      local x,y=min(W-3,list[k]%W),min(LAND-2,floor(list[k]/W))
      local data=survey(x,y,3,2)
      radarImage:replacePixels(data,1,1,x,y)
      data:release()
      if mapData then for v=y,y+1 do for u=x,x+2 do plot(u,v) end end fresh=false end
      list[k]=nil
    end
  end
  radarVersion=World.mapVersion
  return radarImage
end
local function dot(px,py,c,s,clamp)
  local dx,dy=px-G.hero.x,py-G.hero.y
  local u,v=(dx-dy)*mini.k,(dx+dy)*mini.k
  local d=u*u+v*v
  if d>24*24 then
    if not clamp then return end
    local k=24/math.sqrt(d) u,v=u*k,v*k
  end
  local x,y=mini.x+floor(u+.5),mini.y+floor(v+.5)
  g.setColor(.04,.02,.07,1) g.rectangle('fill',x-s*.5-.5,y-s*.5-.5,s+1,s+1)
  color(c) g.rectangle('fill',x-s*.5,y-s*.5,s,s)
end
local skySigns=setmetatable({blizzard='sky_snow'},{__index=function(t,k) local name='sky_'..k t[k]=name return name end})
local function minimap()
  local h=G.hero
  local x,y=U.w-36,36
  local under=h.y>=LAND
  if not radarShader then
    radarShader=g.newShader([[
      // The first two numbers are the centre, and the last two are the size in both directions.
      // The map of a cave is turned already. Its last number is negative.
      extern LOVE_HIGHP_OR_MEDIUMP vec4 area;
      vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        LOVE_HIGHP_OR_MEDIUMP vec2 p=VaryingTexCoord.xy*2.0-1.0;
        if (dot(p,p)>1.0) discard;
        LOVE_HIGHP_OR_MEDIUMP vec2 at=area.xy+(area.w<0.0 ? p : vec2(p.x+p.y,p.y-p.x))*abs(area.zw);
        vec4 ground=Texel(t,at);
        // The open sea lies around the land, and darkness lies around a cave.
        if (ground.a<0.5 || min(at.x,at.y)<0.0 || max(at.x,at.y)>1.0) return area.w<0.0 ? vec4(0.08,0.06,0.04,1.0) : vec4(0.118,0.247,0.388,1.0);
        return ground;
      }]])
  end
  local img,sx,sy
  local a=mini.center
  mini.x,mini.y,mini.k=x,y,under and 1.5 or .725
  if under then
    img,sx,sy=levelMap()
    a[1],a[2],a[3]=(h.x-sx-h.y+sy+SLOT)/(2*SLOT),(h.x-sx+h.y-sy)/(2*SLOT),27/(2*SLOT*mini.k) a[4]=-a[3]
  else
    img=landMap()
    a[1],a[2],a[3],a[4]=h.x/W,h.y/LAND,27/(2*mini.k*W),27/(2*mini.k*LAND)
  end
  g.setShader(radarShader) radarShader:send('area',a)
  g.draw(img,x-27,y-27,0,54/img:getWidth(),54/img:getHeight())
  g.setShader(R.plain)
  if not under then for i,a in ipairs(P.arches) do if h.arches[i] then dot(a.x,a.y,'ffa040',2) end end end
  local dark=under and World.nomap(h.x,h.y)
  for _,m in ipairs(G.mobs) do if m.pet then dot(m.x,m.y,green,1) elseif not dark and not m.npc and (m.side=='foe' or m.side=='hunter') and G.dist(m,h)<13 then if m.boss or m.def.lord then dot(m.x,m.y,'ff6a4a',3) elseif m.metal then dot(m.x,m.y,m.metal.hex,2) else dot(m.x,m.y,red,1) end end end
  if not under then
    sx,sy=0,0
  end
  -- The land and each cave level have goals of their own.
  U.goalT=(U.goalT or 0)-1
  if U.goalT<=0 or not U.goalList or U.goalX~=sx or U.goalY~=sy then
    U.goalT,U.goalX,U.goalY,U.goalList,U.goalNear=40,sx,sy,U.goals(),nil
    local d=1e9 for _,q in ipairs(U.goalList) do local e=(q.x-h.x)^2+(q.y-h.y)^2 if e<d then U.goalNear,d=q,e end end
  end
  for _,q in ipairs(U.goalList) do dot(q.x,q.y,q.c,q==U.goalNear and 3 or 2,q==U.goalNear) end
  g.push() g.translate(x,y) g.rotate(math.pi/4) marker(0,0,white,1) g.pop()
  F.draw('compass',x-33,y-33,66,74)
  text(M.clock(),x,y+26,G.night() and 'd2dbff' or gold,'c')
  if not under then icon(skySigns[Sky.sign(G.weather,G.clock)],x-24,y+32,2/3) end
end
local function at(e) return (e.x-e.y)*16+R.ox,(e.x+e.y)*8+R.oy-(e.z or 0)-(e.lift or 0) end
local function slot(x,y,id,key,count,disabled,item)
  F.draw('slot',x,y,25,25)
  if id then icon(id,x+12.5,y+12.5,1.08,disabled and .45 or 1,item) end
  if count then text(count,x+23,y+15,disabled and red or white,'r') end
  text(key,x,y-4,gold)
end
-- The bar of a lord or a boss ------------------------------------------------
local crown,none={at=0,show=0},{}
-- The light, the middle and the dark tone of the health, by the element of the creature.
local tones={fire={'ffb35c','e2622a','8f2a1a'},cold={'b8ecff','56a8e0','2a5590'},poison={'c4ec7a','74b03c','39641f'},ghost={'dcc4ff','9a6ae0','543090'},blood={'ff8f78','cc3428','741a20'}}
local function toneOf(c) return tones[c.fire and 'fire' or c.cold and 'cold' or c.poison and 'poison' or (c.ghost or c.dead) and 'ghost' or 'blood'] end
local function gem(x,y,r,c)
  color('120a10') g.polygon('fill',x-r-2,y,x,y-r-2,x+r+2,y,x,y+r+2)
  color('e0b45c') g.polygon('fill',x-r,y,x,y-r,x+r,y,x,y+r)
  color('8a5a24') g.polygon('fill',x-r,y,x,y+r,x+r,y)
  r=r-3
  color(c[2]) g.polygon('fill',x-r,y,x,y-r,x+r,y,x,y+r)
  color(c[1]) g.polygon('fill',x-r,y,x,y-r,x,y)
end
-- Return the title of a lord or a boss, or nil when the name says it all.
function U.bossTitle(m)
  local t=m.boss and m.boss.title or m.def.title
  return t~=m.name and t or nil
end
-- The bar opens from its middle and fills. Each blow leaves a pale part that follows slowly. The gold marks show the limits of the phases.
-- After the fall, the empty bar stays for a moment.
-- The signs beside the bar of a foe: poison, a wound that bleeds, and the armour that it has lost.
local function wounds(t,x,y)
  if t.poison then icon('i_poison',x,y,.6) x=x+9 end
  if t.bleed then icon('i_bleed',x,y,.6) x=x+9 end
  if t.sunder then icon('i_sunder',x,y,.6) text(t.sunderWord,x+6,y-5,'d8e0f0') end
end
-- The colour of the name of a foe that is too strong for this hero.
local function perilTone(m,normal)
  local n=m and m.side~='calm' and G.peril(m) or 0
  return n==2 and 'dca0ff' or n==1 and 'ffb84a' or normal
end
local function bossBar()
  local c=crown
  local dt=max(0,min(.1,G.time-c.at))
  c.at=G.time
  -- A journey or another realm ends the bar at once.
  if c.hero~=G.hero or c.m and c.m.gone then c.hero,c.m,c.show=G.hero,nil,0 end
  local m=G.boss
  if m and m~=c.m then
    c.show,c.fill,c.trail,c.wait,c.flash=c.m and c.show or 0,c.m and m.hp/m.max or 0,m.hp/m.max,0,0
    c.m,c.phase,c.tone,c.name,c.title=m,m.phase or 1,toneOf(m.def),m.name,U.bossTitle(m)
  end
  local e=c.m
  if not e then return end
  if m then c.show=min(1,c.show+dt*2.4) else c.show=c.show-dt*(e.dead and .55 or 2.4) if c.show<=0 then c.m=nil return end end
  local v=e.dead and 0 or max(0,e.hp/e.max)
  if v>c.fill then c.fill=min(v,c.fill+dt*1.6) c.trail,c.wait=c.fill,0
  elseif v<c.trail then c.fill,c.wait=v,c.wait+dt if c.wait>.45 then c.trail=max(v,c.trail-dt*max(.25,(c.trail-v)*2.6)) end
  else c.fill,c.trail,c.wait=v,v,0 end
  if (e.phase or 1)~=c.phase then c.phase,c.flash=e.phase or 1,1 end
  c.flash=max(0,c.flash-dt*1.8)
  -- A narrow screen has room between the portrait and the map only.
  local w,mid=min(210,U.w-236),U.w/2
  if w<150 then w,mid=U.w-198,U.w/2+20 end
  local open=min(1,c.show*1.5)
  open=1-(1-open)^3
  local a=min(1,c.show*2)
  -- A tall boss or one in the air can have its head below the bar. The bar then moves to the edge of the screen and keeps only the health.
  local over=false
  if m then
    local hx,hy=at(m)
    hy=hy-(m.air or 0)-(m.hop or 0)-30-(m.tall or 0)
    over=abs(hx-mid)<w/2+26 and hy<(c.duck and c.duck>0 and 64 or 52) and hy>-34
  end
  c.duck=max(0,min(1,(c.duck or 0)+(over and dt*4 or -dt*2)))
  local duck=c.duck*c.duck*(3-2*c.duck)
  local half,y=floor(w*open),44-floor(28*duck+.5)
  g.push() g.scale(.5) g.translate(floor(mid)*2,0)
  g.setColor(0,0,0,.42*a) g.rectangle('fill',-half-3,y-4,half*2+10,24)
  color('120a10',a) g.rectangle('fill',-half-6,y-7,half*2+12,24)
  color('8a5a24',a) g.rectangle('fill',-half-4,y-5,half*2+8,20)
  color('e0b45c',a) g.rectangle('fill',-half-4,y-5,half*2+8,2)
  color('c08c40',a) g.rectangle('fill',-half-4,y+13,half*2+8,2)
  color('1c1018',a) g.rectangle('fill',-half,y-2,half*2,14)
  color('34202e',a) g.rectangle('fill',-half,y+8,half*2,4)
  local x,full=-half,half*2
  if c.trail>c.fill then color('ffe2a8',a*.9) g.rectangle('fill',x+floor(full*c.fill),y-2,ceil(full*(c.trail-c.fill)),14) end
  local n=floor(full*c.fill+.5)
  if n>0 then
    local t=c.tone
    color(t[2],a) g.rectangle('fill',x,y-2,n,14)
    color(t[1],a) g.rectangle('fill',x,y-2,n,3)
    color(t[3],a) g.rectangle('fill',x,y+8,n,4)
    -- A light runs along the bar from time to time.
    local s=(G.time*.22%1)*1.6*full-full*.3
    local p,q=max(0,s),min(n,s+26)
    if q>p then g.setColor(1,1,1,.16*a) g.rectangle('fill',x+p,y-2,q-p,14) end
    g.setColor(1,1,1,.5*a) g.rectangle('fill',x+n-2,y-2,2,14)
  end
  if c.flash>0 then g.setColor(1,.95,.75,c.flash*.75) g.rectangle('fill',x,y-2,full,14) end
  for i,limit in ipairs(e.def.phases or none) do
    local px=x+floor(full*limit)
    local passed=c.phase>i
    color('120a10',a) g.rectangle('fill',px-2,y-5,4,20)
    color(passed and '8a6a40' or 'ffe08a',a) g.rectangle('fill',px-1,y-5,2,20)
    if open>.95 then
      color('120a10') g.polygon('fill',px-7,y-8,px,y-15,px+7,y-8,px,y-1)
      color(passed and '6a5038' or 'ffd76e') g.polygon('fill',px-4.5,y-8,px,y-12.5,px+4.5,y-8,px,y-3.5)
    end
  end
  gem(-half-7,y+5,10,c.tone) gem(half+7,y+5,10,c.tone)
  if (a>=1 or not m) and duck<.3 then
    local k=e.def.phases and 21 or 24
    F.label(c.name,2,k+2,'120a10',F.gilt,nil,w*2,1.25) F.label(c.name,0,k,perilTone(m,'ffdb87'),F.gilt,nil,w*2,1.25)
    if c.title then F.label(c.title,1.5,y+31.5,'120a10',nil,nil,w*2,.86) F.label(c.title,0,y+30,'f0dcc0',nil,nil,w*2,.86) end
  end
  g.pop()
  -- A narrow screen has no room beside the bar, so the signs of a boss stand in the middle below its title.
  if m then
    local n=(m.poison and 1 or 0)+(m.bleed and 1 or 0)+(m.sunder and 2 or 0)
    if n>0 then wounds(m,floor(mid)-floor((n-1)*4.5),duck>=.3 and 20 or c.title and 48 or 36) end
  end
end
-- Keep the name of a tall creature out of the panels at the top.
local function under(x,y)
  local least=x<140 and 58 or x>U.w-100 and 84 or crown.m and 54 or 14
  return y<least and y>least-90 and least or y
end
-- Signs below the health of the hero. A pack adds {icon=,c=,of=function(hero)}. of returns the part of the time that is left, from 0 to 1, or
-- nil when the sign is off. A second value makes the sign dim.
U.signs={}
local function sign(sx,id,on) if on then icon(id,sx+8,53) return sx+17 end return sx end
function U.hud()
  local h=G.hero
  -- Words and numbers over the figures. A line of words is at most 120 pixels wide and stays on the screen.
  for _,m in ipairs(G.mobs) do if (m.wordsT or 0)>0 and G.dist(m,h)<11 then local x,y=at(m) local l=wrap(m.words,120) x=max(62,min(U.w-62,x)) y=under(x,y-36-(m.tall or 0)-#l*10)+#l*10-10 for i,s in ipairs(l) do text(s,x,y-(#l-i)*10,(m.npc or m.side=='calm' or m.side=='ally') and 'fff0c0' or 'ffb0a0','c',min(1,m.wordsT*2)) end end end
  if (h.wordsT or 0)>0 then local x,y=at(h) text(h.words,x,y-54,violet,'c',min(1,h.wordsT*2)) end
  for _,f in ipairs(G.floats) do if f.on then f.x,f.y=f.on.x,f.on.y end local x,y=at(f) text(f.s,x+(f.dx or 0),y-f.t*22,f.c,'c',f.t<.7 and 1 or (1-f.t)/.3) end
  local f=G.focus
  if f and (f.mob or f.name) and (not f.mob or f.mob~=G.target) then local x,y=at(f.mob or {x=f.x,y=f.y,z=World.z(f.x,f.y)}) if not (f.mob and (f.mob.wordsT or 0)>0) then text(f.name or f.mob.name,x,under(x,y-44-((f.mob or {}).tall or -18)),f.mob and 'c8f0a0' or 'ffe8a0','c') end end
  -- Health, mana and stamina.
  local hp=ceil(h.hp)
  if U.hpAt~=hp or U.maxAt~=h.max then U.hpAt,U.maxAt,U.hpText=hp,h.max,hp..'/'..h.max end
  F.status(h)
  local sx=6
  sx=sign(sx,'i_s_ward',(h.wardT or 0)>0) sx=sign(sx,'i_s_swift',(h.swift or 0)>0) sx=sign(sx,'i_s_lantern',(h.lamp or 0)>0) sx=sign(sx,'i_poison',h.poison) sx=sign(sx,'i_bleed',h.bleed) sx=sign(sx,'i_sunder',h.sunder) sx=sign(sx,'i_bandage',h.bandage) sx=sign(sx,'i_stew',h.boost) sx=sign(sx,'i_hood',h.sneak) sx=sign(sx,'i_stone',h.load>h.maxLoad)
  -- The signs of the packs. The bar shows the time that is left.
  for i=1,#U.signs do
    local q=U.signs[i]
    local part,dim=q.of(h)
    if part then icon(q.icon,sx+8,53,1,dim and .4 or 1) if part<1 then bar(sx+2,62,12,1,part,dim and '8a7a6a' or q.c) end sx=sx+17 end
  end
  minimap()
  -- The target.
  local t=G.target
  if t and not t.dead and t~=G.boss and (t.wordsT or 0)<=0 then
    local x,y=at(t)
    y=under(x,y-50-(t.tall or 0))+11
    local w=13+floor((t.broad or 0)*8)
    bar(floor(x)-w,floor(y),w*2,2,t.hp/t.max,'c93027')
    wounds(t,floor(x)+w+7,floor(y)+1)
    text(t.name,x,y-11,t.metal and t.metal.hex or perilTone(t,'ff9582'),'c')
  end
  U.beastSigns(at)
  bossBar()
  -- Ready items.
  local by=U.h-30
  local s=X.spell[h.spell]
  local weapon=X.items[G.weapon().id]
  slot(U.w-83,by,weapon.icon,U.key('a'),weapon.ammo and G.count(weapon.shoots and weapon.shoots.ammo or 'arrow') or nil,nil,G.weapon())
  slot(U.w-56.5,by,s and 'i_s_'..s.id,U.key('x'),s and s.mana,h.mana<(s and s.mana or 0))
  slot(U.w-30,by,X.items[h.quick] and X.items[h.quick].icon,U.key('y'),G.count(h.quick))
  if h.casting then bar(U.w/2-30,U.h-44,60,3,1-h.casting.t/h.casting.total,'c89aff') end
  -- The panel of the wheel shows the label itself, so it does not stand here too. A moored ship has no label in its panel.
  if f and not h.casting and not (h.steers and h.ship and not h.ship.moored) then local label=h.shade and f.kind=='altar' and 'Return to life' or f.label local w=width(label)+16 local x,y=at(h) hint('a',label,floor(x-w/2),min(U.h-46,floor(y+14))) end
  if h.fishing then text(h.fishing.wait and 'Wait...' or 'Pull now!',U.w/2,U.h-50,h.fishing.wait and 'd8cce4' or gold,'c') end
  if G.placing then
    local ok,why=M.canBuild(G.placing.plan,M.siteFor(G.placing.plan))
    text(ok and 'The ground is good.' or why,U.w/2,U.h-84,ok and green or red,'c') hint('b','Cancel',hint('a','Build here',U.w/2-60,U.h-72),U.h-72)
  end
  -- The last messages fade away.
  local log=G.log
  local ly=U.h-18
  for i=#log,max(1,#log-3),-1 do
    local age=G.time-log[i][2]
    if age>7 then break end
    local l=wrap(log[i][1],U.w-92)
    for k=#l,1,-1 do text(l[k],8,ly,log[i][3],nil,min(1,(7-age)*1.5)) ly=ly-10 end
  end
  if G.whereT then
    local a=min(1,G.whereT,(3.2-G.whereT)*2)
    -- A long name moves to the left, so that the compass does not cover it. A very long one is smaller.
    local w=width(G.where)
    local k=w*2>U.w-80 and 1 or 2
    local x=min(U.w/2,U.w-74-w*k/2)
    -- A flyer is at the top of the picture, so the name stands below him.
    local low=h.wings and min(1,(h.air or 0)/90)*46 or 0
    g.push() g.scale(k) text(G.where,x/k,((k==2 and 54 or 64)+low)/k,'ffe8a0','c',a) g.pop()
    if G.part then text(G.part,x,76+low,'d8cce4','c',a) end
  end
  if h.shade and #U.stack==0 then text('You are a shade. Seek an altar or a healer.',U.w/2,30,'b8c8e8','c') end
  if Meter.on then Meter.draw(U,font) end
end
U.make=make
Cheats.ui(U)
U.kit={rgb=rgb,color=color,width=width,text=text,dark=dark,fit=fit,wrap=wrap,icon=icon,panel=panel,hint=hint,bar=bar,itemRows=itemRows,itemDetail=itemDetail}
require 'friends'(U,U.kit)
require('more').each('ui',U,U.kit)
return U
