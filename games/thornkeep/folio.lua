-- Interface art uses two pixels per world pixel. The last two fields place a layer on the paper doll.
local X,H,G=require 'data',require 'hero',require 'game'
local g=love.graphics
local floor,max,min=math.floor,math.max,math.min
local F={}
local art={
  panel={1,1,366,391}, satchel={369,1,460,342},
  spear={831,1,69,227,23,24}, staff={902,1,57,224,34,27},
  cloak={1,394,154,187,0,40}, plate={157,394,116,187,43,44},
  leather={275,394,116,187,43,44}, studded={393,394,116,187,43,44},
  chainmail={511,394,116,187,43,44}, ringmail={629,394,116,187,43,44},
  drakescale={747,394,116,187,43,44}, shirt={865,394,116,187,43,44},
  bow={1,583,42,165,20,67}, compass={45,583,132,148}, skirt={179,583,104,116,48,119},
  mace={285,583,48,114,47,64}, hammer={335,583,56,113,47,65},
  axe={393,583,38,112,45,66}, double={433,583,63,112,45,66}, cross={498,583,103,104,23,83},
  stone={603,583,160,100}, kite={765,583,54,97,135,79}, sword={821,583,119,96,36,135},
  scroll={1,750,405,78}, status={408,750,204,78}, knife={614,750,65,67,41,132},
  hood={681,750,64,63,72,0}, i_heal={747,750,41,60}, i_sword={790,750,58,60},
  i_s_spark={850,750,37,60}, i_mana={889,750,41,60}, i_cure={932,750,41,60},
  i_vigor={975,750,41,60}, i_swift={1,830,41,60}, i_night={44,830,41,60},
  i_poison={87,830,41,60}, buckler={130,830,50,59,122,98}, i_tome={182,830,60,57},
  i_gold={244,830,60,53}, helm={306,830,46,52,83,0}, greathelm={354,830,45,52,85,1},
  drakehelm={401,830,46,52,83,0}, i_bandage={449,830,60,51}, slot={511,830,50,50},
  face={563,830,39,49,88,3}, boots={604,830,88,48,65,216}, long={694,830,42,47,75,12},
  i_bread={738,830,60,46}, well={1,892,386,39}, belt={389,892,62,36,74,103},
  active={453,892,104,35}, tab={559,892,104,35}, hair={665,892,44,33,82,0},
  beard={711,892,26,28,96,27}, hat={739,892,74,25,69,2}, cap={815,892,43,24,83,3},
  glove={860,892,26,22,47,142}, hem={888,892,103,17,49,214},
  ring={583,949,9,9,55,149}, charm={597,949,45,35,87,56},
  bar1={1,933,120,9}, bar2={123,933,120,9}, bar3={245,933,120,9}, bar4={367,933,120,9},
  title={0,944,580,114},
}
local image,U
local gold,cream='ffdb87','fff3ce'
-- Trim the body layers to show the coat or cuirass in small slots.
local coats={i_leather='leather',i_studded='studded',i_mail='ringmail',i_chain='chainmail',i_plate='plate',i_scale='drakescale'}
function F.load(ui)
  U=ui
  image=g.newImage('folio.png')
  image:setFilter('linear','linear')
  for id,name in pairs(coats) do
    local s=art[name]
    art[id]={s[1],s[2],s[3],100}
  end
  for _,s in pairs(art) do s.quad=g.newQuad(s[1],s[2],s[3],s[4],image:getDimensions()) end
  local chars={}
  for i=32,126 do chars[#chars+1]=string.char(i) end
  local glyphs=table.concat(chars)..'×'
  for _,name in ipairs{'font','gilt','vellum'} do
    local f=g.newImageFont(name..'.png',glyphs,-2)
    f:setFilter('linear','linear')
    F[name]=f
  end
end

local function draw(name,x,y,w,h,a)
  local s=art[name]
  g.setColor(1,1,1,a or 1)
  g.draw(image,s.quad,x,y,0,w and w/s[3] or 1,h and h/s[4] or 1)
end
F.draw=draw

-- Keep the corners and the rolled ends of parchment at their original size.
local function frame(name,x,y,w,h)
  local s=art[name]
  if not s.slices then
    local b=name=='scroll' and 22 or 8
    local grid={{0,b,s[3]-b,s[3]},{0,8,s[4]-8,s[4]}}
    s.slices={}
    for j=1,3 do for i=1,3 do
      local u,v=grid[1][i],grid[2][j]
      local a,c=grid[1][i+1]-u,grid[2][j+1]-v
      local q=g.newQuad(s[1]+u,s[2]+v,a,c,image:getDimensions())
      s.slices[#s.slices+1]={q,i,j,a,c}
    end end
    s.edge=b
  end
  local b=s.edge
  local xs,ys={x,x+b,x+w-b,x+w},{y,y+8,y+h-8,y+h}
  g.setColor(1,1,1,1)
  for _,p in ipairs(s.slices) do
    local i,j=p[2],p[3]
    local dw,dh=xs[i+1]-xs[i],ys[j+1]-ys[j]
    -- Repeat the centre so that the stone grain stays sharp on the largest panels.
    local nx=name=='stone' and i==2 and max(1,floor(dw/p[4]+.5)) or 1
    local ny=name=='stone' and j==2 and max(1,floor(dh/p[5]+.5)) or 1
    for row=0,ny-1 do for col=0,nx-1 do
      g.draw(image,p[1],xs[i]+col*dw/nx,ys[j]+row*dh/ny,0,dw/nx/p[4],dh/ny/p[5])
    end end
  end
end
F.frame=frame

local function label(s,x,y,c,f,align,limit,k)
  s=tostring(s)
  f=f or F.font
  k=k or 1
  local w=f:getWidth(s)
  local sx=limit and min(k,limit/max(1,w)) or k
  if align~='l' then x=x-w*sx*(align=='r' and 1 or .5) end
  U.color(c or cream)
  g.print(s,f,floor(x+.5),floor(y-k*f:getHeight()/2+.5),0,sx,k)
end
F.label=label

local function tint(item)
  local m=item and X.metal[item.mat]
  return m and m.tint
end
-- The portrait and the equipment screen use the same set of layers.
function F.doll(h,x,y,k,portrait)
  local st,e=h.style,h.gear
  local function layer(name,c)
    local s=art[name]
    if type(c)=='number' then g.setColor(floor(c/65536)/255,floor(c/256)%256/255,c%256/255)
    elseif c then g.setColor(c[1]/255,c[2]/255,c[3]/255)
    else g.setColor(1,1,1) end
    g.draw(image,s.quad,s[5],s[6])
  end
  g.push() g.translate(x,y) g.scale(k)
  if portrait then
    local l,t=g.transformPoint(0,0)
    local r,b=g.transformPoint(52,57)
    g.setScissor(l,t,r-l,b-t)
    g.scale(.55) g.translate(-56,1)
  end
  local head=e.head and e.head.id
  local body=e.body and e.body.id
  local hair,shirt,cut=H.hairs[st.hair or 1],H.shirts[st.shirt or 1],st.cut or 1
  if e.cloak then layer('cloak') end
  if not portrait then layer('boots') end
  if body and body~='robe' and body~='cloth' then layer(body,tint(e.body))
  else
    layer('shirt',shirt)
    if body=='robe' then layer('skirt',shirt) layer('hem') end
    layer('belt')
  end
  if head=='helm' or head=='greathelm' or head=='drakehelm' then layer(head,tint(e.head))
  else
    if cut==2 or cut==5 then layer('long',hair) end
    layer('face',H.skins[st.skin or 1])
    if cut~=3 then layer('hair',hair) end
    if cut>=4 then layer('beard',hair) end
    if head then layer(head,head~='cap' and shirt) end
  end
  if e.charm then layer('charm') end
  if e.shield then layer(e.shield.id,tint(e.shield)) end
  if e.weapon then layer(X.items[e.weapon.id].style,tint(e.weapon)) end
  if portrait then g.setScissor()
  else
    layer('glove')
    if e.ring then layer('ring') end
  end
  g.pop()
end

local equipment={i_kite='kite',i_shield='buckler',i_helm='helm',i_dragonhelm='drakehelm',i_great='greathelm',i_cap='cap',i_knife='knife',i_cloak='cloak'}
local weapons={i_hammer='hammer',i_mace='mace',i_double='double',i_axe='axe',i_cross='cross',i_bow='bow'}
function F.icon(id,x,y,size,alpha)
  -- The small atlas icons keep a wider handle and bowstring at handheld sizes.
  local name=equipment[id] or size>=40 and weapons[id] or id
  local s=art[name]
  if not s then return false end
  local k=size/max(s[3],s[4])
  draw(name,floor(x-s[3]*k/2),floor(y-s[4]*k/2),s[3]*k,s[4]*k,alpha)
  return true
end

function F.status(h)
  g.push() g.scale(.5) g.translate(10,10)
  draw('status',0,0)
  F.doll(h,11,10,1,true)
  label(h.name,72,19,gold,F.gilt,'l',60)
  label(U.hpText,192,19,cream,nil,'r',58)
  draw(h.poison and 'bar4' or 'bar1',72,32,floor(120*max(0,min(1,h.hp/h.max))))
  draw('bar2',72,45,floor(120*max(0,min(1,h.mana/h.maxMana))))
  draw('bar3',72,58,floor(120*max(0,min(1,h.stam/h.maxStam))))
  g.pop()
end

local function bracket(x,y,r)
  U.color('ffedab')
  for i=-1,1,2 do for j=-1,1,2 do
    g.rectangle('fill',x+i*r,y+j*r,-i*11,-j*2)
    g.rectangle('fill',x+i*r,y+j*r,-i*2,-j*11)
  end end
end

-- Up and down cycle through sorted items. Left and right still change tabs.
local function pack(w,list,h,x,y,width,height)
  local scale=min(width/460,height/342)
  local pw,ph=460*scale,342*scale
  x,y=floor(x+(width-pw)/2),floor(y+(height-ph)/2)
  draw('satchel',x,y,pw,ph)
  local cols,rows=3,2
  -- Descriptions change the available height. Keep the same items on each page.
  if #list>5 and width>=390 then cols,rows=4,3 end
  local per=cols*rows-1
  local page=floor((w.sel-1)/per)
  local cw,ch=290*scale/cols,196*scale/rows
  local size=min(cw,ch)*.59
  for k=1,per+1 do
    local coins=k==per+1
    local i=page*per+k
    local r=list[i]
    if coins or r then
      local id=coins and 'i_gold' or r.icon
      local n=coins and h.gold or r.item.n
      local cx=floor(x+pw*.5+((k-1)%cols-(cols-1)/2)*cw)
      local cy=floor(y+ph*.53+(floor((k-1)/cols)-(rows-1)/2)*ch)
      if not coins and i==w.sel then bracket(cx,cy,floor(size*.67)) end
      U.icon(id,cx,cy,size/15)
      if coins or n>1 then label(n,cx+size*.52,cy+size*.38,cream,nil,'r',cw-4) end
    end
  end
  if #list>per then label((page+1)..' / '..math.ceil(#list/per),x+pw/2,y+ph*.895,gold) end
end

local function rows(w,list,x,y,width,height)
  frame('stone',x,y,width,height)
  local line=29
  local shown=max(1,floor((height-18)/line))
  w.scroll=max(0,min(max(0,#list-shown),max(w.sel-shown,min(w.sel-1,w.scroll))))
  for j=1,shown do
    local i=j+w.scroll
    local r=list[i]
    if not r then break end
    local cy=y+9+(j-.5)*line
    if i==w.sel then
      U.color('78502a') g.rectangle('fill',x+8,cy-14,width-16,28)
      U.color(gold) g.rectangle('fill',x+8,cy-14,3,28)
    end
    local tx=x+20
    if r.icon then
      U.icon(r.icon,tx+9,cy,1.6)
      tx=tx+32
    end
    local rw=r.right and F.font:getWidth(r.right)+10 or 0
    label(r.text,tx,cy,r.head and gold or r.c,nil,'l',x+width-tx-18-rw)
    if r.right then label(r.right,x+width-18,cy,r.rc,nil,'r') end
    if r.bar then U.color('98bc6e') g.rectangle('fill',x+width-101,cy+10,83*r.bar,2) end
  end
  if #list>shown then U.color(gold) g.rectangle('fill',x+width-10,y+8+(height-16)*w.scroll/#list,3,(height-16)*shown/#list) end
end

-- Parchment grows with the item's properties. Keep the pack and every action visible.
local function description(w,r,width)
  local result={}
  local lines=r and w.detail(r,w) or {{w.empty or 'Nothing here.'}}
  for i,v in ipairs(lines) do
    local text=v[1]
    if i==1 and r and r.item then text=text:gsub(' x(%d+)$',' ×%1') end
    local _,wrapped=F.vellum:getWrap(text,width-56)
    for _,s in ipairs(wrapped) do
      local c=v[2]
      result[#result+1]={s,c=='ff9582' and '821c13' or c=='aade78' and '255120' or c=='8beafd' and '154960' or '392418'}
    end
  end
  return result
end
function F.menu(w,list)
  local h=G.hero
  local width,height=U.w*2,U.h*2
  local scale=min(1,(width-28)/856,(height-20)/470)
  local left=floor((width-856*scale)/2)
  local x=left+floor(396*scale)
  local rw=floor(460*scale)
  local rh=min(470,height-40)
  local top=floor((height-rh)/2)+6
  local selected=list[w.sel]
  g.push() g.scale(.5)
  g.setColor(.03,.02,.01,.29) g.rectangle('fill',0,0,width,height)
  local py=floor((height-391*scale)/2)-4
  g.push() g.translate(left,py) g.scale(scale)
  draw('panel',0,0)
  F.doll(h,30,93,1)
  for i=1,#w.tabs do draw(i==w.tab and 'active' or 'tab',248,78+(i-1)*44) end
  g.pop()
  local function title(s,tx,ty,c,f,limit,k) label(s,left+tx*scale,py+ty*scale,c,f,nil,limit*scale,k) end
  title(h.name,183,28,gold,F.gilt,135,1.24)
  title(G.title():gsub('^Unknown ',''),183,52,cream,F.font,322)
  for i,t in ipairs(w.tabs) do
    local active=i==w.tab
    title(t,active and 306 or 300,96+(i-1)*44,active and gold or cream,F.gilt,active and 73 or 85)
  end
  local sw=min(rw,405)
  local lines=description(w,selected,sw)
  local lineHeight=#lines<=2 and 26 or 20
  local sh=max(78,min(rh-223,18+#lines*lineHeight))
  local sy=top+rh-sh-44
  if w.tab==1 then pack(w,list,h,x,top,rw,sy-top-4)
  else rows(w,list,x,top,rw,sy-top-8) end
  local cx=x+floor(rw/2)
  frame('scroll',cx-floor(sw/2),sy,sw,sh)
  lineHeight=min(lineHeight,(sh-14)/max(1,#lines))
  for i,v in ipairs(lines) do
    local k=min(lineHeight/20,1.15)
    label(v[1],cx,sy+sh/2+(i-(#lines+1)/2)*lineHeight,v[2],F.vellum,nil,sw-50,k*(i==1 and 1.12 or 1))
  end
  local hints=w.hints(selected or {})
  local hw=min(rw,386)
  draw('well',cx-hw/2,top+rh-39,hw,39)
  local tx=cx-hw/2+14
  local space=hw-28
  for _,v in ipairs(hints) do space=space-18-F.font:getWidth(v[2]) end
  local gap=min(58,space/max(1,#hints-1))
  tx=tx+(space-gap*(#hints-1))/2
  for _,v in ipairs(hints) do
    label(U.key(v[1]),tx,top+rh-20,gold,nil,'l')
    label(v[2],tx+18,top+rh-20,cream,nil,'l')
    tx=tx+18+F.font:getWidth(v[2])+gap
  end
  g.pop()
end
return F
