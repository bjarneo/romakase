-- Interface art uses two pixels per world pixel.
local X,H,G,Arms,Plates,Clothes,Stage,Motion=require 'data',require 'hero',require 'game',require 'arms',require 'plates',require 'clothes',require 'stage',require 'motion'
local ffi=require 'ffi'
local g=love.graphics
local floor,max,min,abs,sin,cos,pi=math.floor,math.max,math.min,math.abs,math.sin,math.cos,math.pi
local F={}
-- The place and the size of each picture in folio.png.
local art={
  panel={1,1,366,391}, satchel={369,1,460,342},
  compass={45,583,132,148}, stone={603,583,160,100},
  scroll={1,750,405,78}, status={408,750,204,78},
  i_heal={747,750,41,60},
  i_s_spark={850,750,37,60}, i_mana={889,750,41,60}, i_cure={932,750,41,60},
  i_vigor={975,750,41,60}, i_swift={1,830,41,60}, i_night={44,830,41,60},
  i_poison={87,830,41,60}, i_tome={182,830,60,57},
  i_gold={244,830,60,53},
  i_bandage={449,830,60,51}, slot={511,830,50,50},
  i_bread={738,830,60,46}, well={1,892,386,39},
  active={453,892,104,35}, tab={559,892,104,35},
  bar1={1,933,120,9}, bar2={123,933,120,9}, bar3={245,933,120,9}, bar4={367,933,120,9},
}
-- The layers of the painted portrait. The last two numbers are the place of a layer. The plain pieces of armour have a layer, and the sets have none.
local layers={
  cloak={1,394,154,187,0,40}, plate={157,394,116,187,43,44},
  leather={275,394,116,187,43,44}, studded={393,394,116,187,43,44},
  chainmail={511,394,116,187,43,44}, ringmail={629,394,116,187,43,44},
  drakescale={747,394,116,187,43,44}, shirt={865,394,116,187,43,44},
  hood={681,750,64,63,72,0}, helm={306,830,46,52,83,0}, greathelm={354,830,45,52,85,1}, drakehelm={401,830,46,52,83,0},
  face={563,830,39,49,88,3}, long={694,830,42,47,75,12}, hair={665,892,44,33,82,0},
  beard={711,892,26,28,96,27}, hat={739,892,74,25,69,2}, cap={815,892,43,24,83,3},
  charm={597,949,45,35,87,56},
}
local heads={cap=1,hood=1,hat=1,helm=2,greathelm=2,drakehelm=2}
local image,logo,U,sprites
local gold,cream='ffdb87','fff3ce'
function F.load(ui)
  U,sprites=ui,require'render'.sprites
  image=g.newImage('folio.png')
  image:setFilter('linear','linear')
  logo=g.newImage('logo.png')
  logo:setFilter('linear','linear')
  for _,list in ipairs{art,layers} do for _,s in pairs(list) do s.quad=g.newQuad(s[1],s[2],s[3],s[4],image:getDimensions()) end end
  local chars={}
  for i=32,126 do chars[#chars+1]=string.char(i) end
  local glyphs=table.concat(chars)..'×'
  for _,name in ipairs{'font','gilt','vellum'} do
    local f=g.newImageFont(name..'.png',glyphs,-2)
    f:setFilter('linear','linear')
    F[name]=f
  end
end

-- Draw the logo of the title screen. x is its middle, y its lower edge and h its largest height.
function F.logo(x,y,h) local k=min(1,h/logo:getHeight()) g.setColor(1,1,1) g.draw(logo,floor(x-logo:getWidth()*k/2),floor(y-logo:getHeight()*k),0,k,k) end

-- The colour of an item comes from its metal, or from the field tint of its row.
local function tint(item)
  if not item then return end
  local m,d=X.metal[item.mat],X.items[item.id]
  return m and m.tint or d and d.tint
end
-- Set the colour for a picture of an item. A dye on metal or leather changes it.
function F.paint(item,a)
  local t=tint(item)
  local r,j,b=1,1,1
  if t then r,j,b=t[1]/255,t[2]/255,t[3]/255 end
  local q,k
  if item and item.dye then q,k=H.dye(item) end
  if q then
    -- The picture has light and shade already, so a dark dye must not make it black.
    local x,y,z=floor(q.c/65536)/255,floor(q.c/256)%256/255,q.c%256/255
    local top=max(x,y,z,.01)
    local s=(.5+.5*top)/top*k
    r,j,b=r*(1-k+x*s),j*(1-k+y*s),b*(1-k+z*s)
  end
  g.setColor(r,j,b,a or 1)
end
local function draw(name,x,y,w,h,a,item)
  local s=art[name]
  F.paint(item,a)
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
  return w*sx
end
F.label=label
-- One pip for each magic mark, so that the colour of a name is not the only sign. x,y is the middle of the first pip, and the next ones follow
-- to the right, or to the left when dir is -1.
local function pips(n,x,y,c,r,dir)
  r=r or 4
  for i=0,min(n,4)-1 do
    local px=x+i*(r*2+1)*(dir or 1)
    local o=r+r*.4
    U.color('1c1018') g.polygon('fill',px-o,y,px,y-o,px+o,y,px,y+o)
    U.color(c) g.polygon('fill',px-r,y,px,y-r,px+r,y,px,y+r)
  end
end
F.pips=pips

-- A number for the marks that change the look: how many, fire and cold.
local function sign(item)
  local n,m=0,item.marks
  if m then for _ in pairs(m) do n=n+1 end n=min(3,n)+(m.fire and 4 or 0)+(m.cold and 8 or 0) end
  return n
end
-- Make a texture of a surface.
local function texture(s,filter)
  local q=g.newImage(love.image.newImageData(s.w,s.h,'rgba8',ffi.string(s.px,s.w*s.h*4)))
  q:setFilter(filter,filter)
  return q
end
-- A weapon or a shield of a special metal or with marks gets an icon of its own from its model, so that it burns or freezes in the pack.
-- A piece of armour gets one for a special metal. A piece of armour or cloth gets one when the atlas has no icon for it.
-- A dye and a guise change the icon of each piece.
-- seen finds the icon of an item, and own finds it by its name, because a list makes its items again and again.
local weak={__mode='k'}
local seen,own,made=setmetatable({},weak),{},0
-- One frame makes new icons for 4 ms at most, so a full pack opens at once. The other items show their plain icon until a later frame.
local spent,late=0,false
-- End the frame. Return true when icons are still absent.
function F.waits() local l=late spent,late=0,false return l end
function F.own(item,large)
  local d=X.items[item.id]
  local slot=d and d.slot
  if not slot then return end
  local arm=slot=='weapon' or slot=='shield'
  local plate,form
  if not arm then plate,form=H.form(item) end
  local part=not arm and not plate and H.cloth(item) or nil
  if not (arm or plate or part) then return end
  local mat,marks=not part and item.mat or 'iron',arm and sign(item) or 0
  if marks==0 and mat=='iron' and not (item.dye or item.guise) and sprites[d.icon] then return end
  local p=seen[item]
  if not p or p.mat~=mat or p.marks~=marks or p.large~=large or p.dye~=item.dye or p.guise~=item.guise then
    local id=item.id..' '..mat..' '..marks..(large and ' big ' or ' ')..(item.dye or '')..' '..(item.guise or '')
    p=own[id]
    if not p then
      if spent>.004 then late=true return end
      local start=love.timer.getTime()
      -- Forget all icons at once. The memory of a picture that is still on the screen stays until the next frames.
      if made>=120 then seen,own,made=setmetatable({},weak),{},0 end
      local o,size=H.alone(item),large and 48 or 32
      local s,x,y
      if part then s=Clothes.picture(part,o,size) x,y=s.w/2-s.ox,s.h/2-s.oy
      elseif plate then s=Plates.picture(plate,form,o,Plates.scale(plate,form,size),size+2,size+2) x,y=floor(s.w/2)-s.ox,floor(s.h/2)-s.oy
      else
        local name=slot=='shield' and Arms.guard(o.board).name or Arms.find(o.weapon,o.shape).name
        local k
        k,x,y=Arms.scale(slot,name,size)
        s=Arms.picture(slot,name,o,k,size+20,size+20)
      end
      p={mat=mat,marks=marks,large=large,dye=item.dye,guise=item.guise,size=size,x=s.ox+x,y=s.oy+y,image=texture(s,'nearest')}
      own[id],made=p,made+1
      spent=spent+love.timer.getTime()-start
    end
    seen[item]=p
  end
  return p
end
-- The figure of the hero comes from the same model as in the world, and it is larger here. The table of a figure holds its state for motion.lua and
-- its card. side is its direction in steps of 45 degrees. 0 looks at the viewer, and 1 is a turn to the left hand of the viewer.
-- worn stands in the menu and on the screen for a new hero, and badge is the portrait of a hero in a set beside the bars.
local function person() return {x=0,y=0,side=7,card={camera=12}} end
local worn,badge=person(),person()
badge.side=7.5
F.worn=worn
-- Draw the figure e with a look in the window x,y,w,h. The ground lies h*foot below the upper edge.
-- k is the size, and 1 shows a pixel of the world as one unit of the window. now is the time, and a figure without a time stands still.
-- Return true while the figure turns.
local function figure(e,look,x,y,w,h,foot,k,now)
  -- One pixel of the card covers the same whole number of pixels on every display.
  local dot=U.dot
  local l,t=g.transformPoint(x,y)
  local r,b=g.transformPoint(x+w,y+h)
  l,t=floor(l+.5),floor(t+.5)
  local cw,ch=max(1,floor((r-l)/dot+.5)),max(1,floor((b-t)/dot+.5))
  local a=e.side*pi/4
  local q=e.figure
  if now or e.look~=look then
    e.fx,e.fy,e.look=cos(a+pi/4),sin(a+pi/4),look
    if not now then e.figure=nil end
    q=Motion.update(e,look,now or 0,32)
    if not now then q.pose.time=0 end
  end
  local card=Stage.card(e.card,q,k*ch/h,cw,ch,floor(cw/2),floor(ch*foot))
  g.push() g.origin()
  g.draw(card,l,t,0,dot,dot)
  g.pop()
  return abs((a-q.heading+pi)%(2*pi)-pi)>.01
end
F.figure=figure

function F.icon(id,x,y,size,alpha,item)
  local s=art[id]
  if not s then return false end
  local k=size/max(s[3],s[4])
  draw(id,floor(x-s[3]*k/2),floor(y-s[4]*k/2),s[3]*k,s[4]*k,alpha,item)
  return true
end

-- A plain dye colours the painted layers. A rare dye moves and shines, and a guise has another form, so the live figure shows these.
local function simple(it) return not it.guise and not (it.dye and X.dyes[it.dye].rare) end
-- Each painted body wears plates, also the ones for leather and for a shirt. So only a hero in metal has a painted portrait. A hero in
-- cloth or leather, or without a body piece, sees the live figure.
local mail={plate=true,chainmail=true,ringmail=true,drakescale=true}
-- Return true when the painted portrait shows the true head and the true body of the hero.
local function painted(h)
  local e=h.gear
  local head,body,cloak=e.head,e.body,e.cloak
  local cut,chin=H.hair(h.style)
  -- The layers hold short and long hair and one beard.
  if h.shade or e.over or cut>3 or chin>3 or (h.style.face or 1)>1 or h.style.hue and X.dyes[h.style.hue].rare or cloak and (cloak.id~='cloak' or not simple(cloak)) then return false end
  if head and (not heads[head.id] or not simple(head)) or body and not simple(body) then return false end
  return body and mail[body.id] or false
end
F.painted=painted
local function layer(name,c)
  local s=layers[name]
  if type(c)=='number' then g.setColor(floor(c/65536)/255,floor(c/256)%256/255,c%256/255)
  elseif c then g.setColor(c[1]/255,c[2]/255,c[3]/255)
  else g.setColor(1,1,1) end
  g.draw(image,s.quad,s[5],s[6])
end
-- Draw a layer with the dye of the item it. The paint of the layer gives the light and the shade, and the dye gives the colour. The shader
-- gets the strength of the dye in the place of the alpha.
local dyer
local function dyed(name,it,c)
  local q,k
  if it.dye then q,k=H.dye(it) end
  if not q then return layer(name,c) end
  dyer=dyer or g.newShader('vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { vec4 q=Texel(t,uv); float l=dot(q.rgb,vec3(.34,.5,.16)); return vec4(mix(q.rgb,c.rgb*l*1.7+vec3(l*l*.22),c.a),q.a); }')
  local x=q.c%16777216
  g.setShader(dyer) g.setColor(floor(x/65536)/255,floor(x/256)%256/255,x%256/255,k)
  g.draw(image,layers[name].quad,layers[name][5],layers[name][6])
  g.setShader()
end
local function portrait(h,x,y)
  local st,e=h.style,h.gear
  local head,body=e.head and e.head.id,e.body and e.body.id
  local hair,shirt=H.hairOf(st),H.shirtOf(st)
  local cut,chin=H.hair(st)
  g.push() g.translate(x,y)
  local l,t=g.transformPoint(0,0)
  local r,b=g.transformPoint(52,57)
  g.setScissor(l,t,r-l,b-t)
  g.scale(.55) g.translate(-56,1)
  if e.cloak then dyed('cloak',e.cloak) end
  dyed(body,e.body,tint(e.body))
  if heads[head]==2 then dyed(head,e.head,tint(e.head))
  else
    if cut==2 then layer('long',hair) end
    layer('face',H.skins[st.skin or 1])
    if cut~=3 then layer('hair',hair) end
    -- Stubble is a thin beard that lets the skin show.
    if chin==2 then layer('beard',Clothes.mix(H.skins[st.skin or 1],hair,.3)) elseif chin>2 then layer('beard',hair) end
    if head=='cap' then dyed(head,e.head) elseif head then layer(head,e.head.dye and X.dyes[e.head.dye].c%16777216 or shirt) end
  end
  if e.charm then layer('charm') end
  g.setScissor() g.pop()
end
function F.status(h)
  g.push() g.scale(.5) g.translate(10,10)
  draw('status',0,0)
  -- The head and the shoulders. A piece of a set has no painted layer, so the live figure shows it. A shade is pale.
  if painted(h) then portrait(h,11,10)
  else
    if h.shade then g.setColor(.6,.72,.86) else g.setColor(1,1,1) end
    figure(badge,H.look(h,0),12,11,50,54,3.05,2.3)
  end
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
      if not coins and i==w.sel then bracket(cx,cy,floor(min(cw,ch)*.44)) end
      U.icon(id,cx,cy,size/15,1,not coins and r.item or nil)
      if coins or n>1 then label(n,cx+size*.52,cy+size*.38,cream,nil,'r',cw-4)
      elseif r.pips then pips(r.pips,cx+size*.5,cy+size*.42,r.c,max(3.5,size*.075),-1) end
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
      U.icon(r.icon,tx+9,cy,2,1,r.item)
      tx=tx+32
    end
    local rw=r.right and F.font:getWidth(r.right)+10 or 0
    local n=r.pips or 0
    local long=label(r.text,tx,cy,r.head and gold or r.c,nil,'l',x+width-tx-18-rw-n*10)
    if n>0 then pips(n,tx+long+9,cy+1,r.c) end
    if r.right then label(r.right,x+width-18,cy,r.rc,nil,'r') end
    if r.bar then U.color('98bc6e') g.rectangle('fill',x+width-101,cy+10,83*r.bar,2) end
  end
  if #list>shown then U.color(gold) g.rectangle('fill',x+width-10,y+8+(height-16)*w.scroll/#list,3,(height-16)*shown/#list) end
end

-- The slots for gear in two columns: the pieces on the body, then the weapons and the rest. The list has the same order, so up and down walk
-- through the first column and then through the second one. Left and right step between the columns.
-- An empty slot shows a pale picture of what belongs there.
local cells={0,0}
local function slots(list) cells[1],cells[2]=0,0 for _,r in ipairs(list) do cells[r.side]=cells[r.side]+1 end return max(cells[1],cells[2]) end
local function gear(w,list,x,y,width,height)
  frame('stone',x,y,width,height)
  local line=(height-14)/slots(list)
  local cw,s=floor((width-16)/2),floor(min(36,line-2))
  U.color('8a6a40',.5) g.rectangle('fill',x+8+cw,y+12,1,height-24)
  cells[1],cells[2]=0,0
  for i,r in ipairs(list) do
    local left,cy=x+8+(r.side-1)*cw,floor(y+7+(cells[r.side]+.5)*line)
    cells[r.side]=cells[r.side]+1
    if i==w.sel then
      U.color('78502a') g.rectangle('fill',left+1,cy-floor(line/2),cw-2,floor(line))
      U.color(gold) g.rectangle('fill',left+1,cy-floor(line/2),3,floor(line))
    end
    draw('slot',left+7,cy-s/2,s,s)
    local it=r.item
    U.icon(it and r.icon or r.like,left+7+s/2,cy,(s-6)/15,it and 1 or .3,it)
    local tx,room=left+s+14,cw-s-20
    local n,wear=r.pips or 0,it and it.wear or 0
    -- The pips and the condition stand on a line of their own below the name.
    local below=n>0 or wear>0
    label(r.short,tx,below and cy-5 or cy,r.c,nil,'l',room)
    if n>0 then pips(n,tx+5,cy+10,r.c) end
    if wear>0 then
      local bx=tx+(n>0 and n*9+8 or 0)
      local long=tx+room-bx-4
      U.color('1c1018') g.rectangle('fill',bx-1,cy+7,long+2,5)
      U.color(wear>70 and 'e0503c' or wear>40 and 'e8b04a' or '98bc6e') g.rectangle('fill',bx,cy+8,max(1,long*(1-wear/100)),3)
    end
  end
end
-- The sums of the worn gear, on a plate of their own below the panel of the hero. U.sums gives pairs of texts.
-- The list of the slots keeps them, because each change makes a new list.
local function sums(list,x,y,width,height)
  local l=list.sums or U.sums()
  list.sums=l
  local n=min(#l,floor((height-14)/20))
  if n<1 then return end
  frame('stone',x,y,width,14+n*20)
  for i=1,n do
    local r=l[i]
    local cy=y+7+(i-.5)*20
    label(r[1],x+14,cy,r[3],nil,'l',width-28)
    if r[2] then label(r[2],x+width-14,cy,r[4],nil,'r',width/2) end
  end
end

-- The colours of the dark windows as dark ink: red, green, ice, gold, orange and violet.
local inks={ff9582='821c13',aade78='255120',['8beafd']='154960',ffdb87='7a3f08',ffa040='9a3a06',d1a4ff='572a80'}
-- Parchment grows with the item's properties. Keep the pack and every action visible.
local function description(w,r,width)
  local result={}
  local lines=r and w.detail(r,w) or {{w.empty or 'Nothing here.'}}
  for i,v in ipairs(lines) do
    local text=v[1]
    if i==1 and r and r.item then text=text:gsub(' x(%d+)$',' ×%1') end
    local _,wrapped=F.vellum:getWrap(text,width-56)
    for k,s in ipairs(wrapped) do
      local c=v[2]
      result[#result+1]={s,inks[c] or '392418',pips=k==#wrapped and v.pips or nil}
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
  if h.shade then g.setColor(.6,.72,.86) else g.setColor(1,1,1) end
  w.lively=figure(worn,H.look(h,0),17,81,217,290,.93,3,U.clock) and 0 or .1
  -- The panel has room for eight tabs.
  local step=min(44,264/(#w.tabs-1))
  for i=1,#w.tabs do draw(i==w.tab and 'active' or 'tab',248,78+(i-1)*step) end
  g.pop()
  local function title(s,tx,ty,c,f,limit,k) label(s,left+tx*scale,py+ty*scale,c,f,nil,limit*scale,k) end
  title(h.name,183,28,gold,F.gilt,135,1.24)
  title(G.title():gsub('^Unknown ',''),183,52,cream,F.font,322)
  for i,t in ipairs(w.tabs) do
    local active=i==w.tab
    title(t,active and 306 or 300,96+(i-1)*step,active and gold or cream,F.gilt,active and 73 or 85)
  end
  local sw=min(rw,405)
  local lines=description(w,selected,sw)
  local lineHeight=#lines<=2 and 26 or 20
  local sh=max(w.tab==U.book and 98 or 78,min(rh-223,18+#lines*lineHeight))
  local worn=list[1] and list[1].side
  local n=worn and slots(list)
  -- The slots keep their size, and the parchment takes the rest.
  if worn then sh=rh-52-14-n*(n>5 and 29 or 33) end
  local sy=top+rh-sh-44
  if w.tab==1 then pack(w,list,h,x,top,rw,sy-top-4)
  elseif worn then
    gear(w,list,x,top,rw,sy-top-8)
    local low=py+floor(391*scale)+6
    sums(list,left,low,floor(366*scale),height-low-8)
  elseif w.tab==U.book then require'book'.draw(w,list,x,top,rw,sy-top-8) w.lively=1/30
  else rows(w,list,x,top,rw,sy-top-8) end
  local cx=x+floor(rw/2)
  frame('scroll',cx-floor(sw/2),sy,sw,sh)
  lineHeight=min(lineHeight,(sh-14)/max(1,#lines))
  for i,v in ipairs(lines) do
    local k=min(lineHeight/20,1.15)
    local n,ly=v.pips or 0,sy+sh/2+(i-(#lines+1)/2)*lineHeight
    local long=label(v[1],cx-n*5,ly,v[2],F.vellum,nil,sw-50-n*11,k*(i==1 and 1.12 or 1))
    if n>0 then pips(n,cx-n*5+long/2+10,ly+1,v[2]) end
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
