-- The icons of the clothes and the rules test of the pack Cloth and Dye.
local T={}

-- Each form of clothes.lua has an icon with its name, and the pieces of the first version have theirs. An icon comes in two sizes
-- from the same model as the figure. The slots of the screen show the small one, and the pack shows the big one.
-- folio.lua draws the icon of a piece with a dye while the game runs, so a dye needs no picture here.
function T.art(kit)
  local C=require 'clothes'
  local older={shirt='cloth',brim=false}
  local function both(name,part,o)
    for _,size in ipairs{32,48} do
      local q={} for k,v in pairs(o) do q[k]=v end
      kit.keep('i_'..name..(size>32 and '_big' or ''),(C.picture(part,q,size)))
    end
  end
  -- The parts go by their names, so each run writes the same atlas.lua.
  local parts={} for part in pairs(C.order) do parts[#parts+1]=part end table.sort(parts)
  for _,part in ipairs(parts) do for _,form in ipairs(C.order[part]) do
    local name=older[form]
    if name~=false then both(name or form,part,{[C.option[part]]=form}) end
  end end
  both('robe','body',{robe=0x4a4a9a,trim=0xf0d060,shirt=0x4a4a9a})
  both('cloak','mantle',{cloak=0xc12129})
end

-- The 18 clothes and the 8 hats of the plan, with the slot of each one. The items get these names later.
local wanted={
  {'body','body','tunic doublet longdress finerobe magecoat'},{'shins','legs','kilt skirt trousers'},{'over','over','apron tabard surcoat sash'},
  {'hands','hands','softgloves'},{'feet','feet','highboots sandals'},{'mantle','cloak','furcloak shortcape hoodcloak'},
  {'head','head','featherhat strawhat circlet hood cap tricorn widehat flowercrown'}}

function T.test(kit)
  local G,M,X,P,check=kit.G,kit.M,kit.X,kit.P,kit.check
  local C,W,models,hero,rig,motion,cast,sculpt=require 'clothes',require 'wardrobe',require 'models',require 'hero',require 'rig',require 'motion',require 'cast',require 'sculpt'
  local ffi=require 'ffi'
  local floor,min,max,abs,sqrt,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi
  local N,Z=rig.N,rig.Z
  local HIP,CHEST,FOOT=1,3,10
  local out=ffi.new('tk_shape[?]',1024)
  local raw=ffi.cast('float*',out)
  local function pose(o)
    local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=0,fly=false,u=0,k=0,air=0,glide=0,bank=0,flow=0,swing=0,gust=0,flap=0}
    for k,v in pairs(o or {}) do p[k]=v end
    return p
  end
  local style={skin=1,cut=1,beard=1,hair=3,shirt=2}

  -- The pieces ------------------------------------------------------------------------------
  -- An item with the field form shows the form. The rows stay for this test only.
  local trial,count={},{}
  local function row(id,slot) if not X.items[id] then X.items[id]={id=id,name=id,slot=slot,form=id,kind='armor',icon='i_cloth',value=20,weight=2,ar=1} trial[id]=true end end
  local pieces={}
  for _,q in ipairs(wanted) do for id in q[3]:gmatch'%S+' do
    row(id,q[2]) pieces[#pieces+1]={id,q[1],q[2]} count[q[1]=='head' and 'hats' or 'clothes']=(count[q[1]=='head' and 'hats' or 'clothes'] or 0)+1
    check('the form '..id,C.forms[q[1]][id])
  end end
  check('18 clothes and 8 hats',count.clothes==18 and count.hats==8,count.clothes..' '..count.hats)
  -- The alpha byte of a shape holds the kind, the glow and the finish. The number 2 alone is for polished metal and the bit 4 for water.
  check('the kind of a cloth',rig.CLOTH==6)
  for id,n in pairs(rig.finish) do check('the number of the finish '..id,n>0 and n<16 and n%8<4 and n~=2,n) end
  local function wear(gear,mount,o)
    local h={style=style,gear={}}
    for slot,it in pairs(gear) do h.gear[slot]=type(it)=='table' and it or {id=it,n=1} end
    local q=hero.options(h,mount)
    for k,v in pairs(o or {}) do q[k]=v end
    return models.look('human',q)
  end
  -- Return the picture of a pose, as the bytes of a surface.
  local function paint(look,p,angle)
    local n=models.trace(look,angle,p,out,0)
    local s=sculpt.new(192,220,96,170)
    sculpt.clear(s) sculpt.face(s,0) s.density=2 sculpt.paint(s,out,0,n)
    return s
  end
  local function differ(a,b) local n=0 for i=0,192*220-1 do local k=i*4 if a.px[k+3]~=b.px[k+3] or abs(a.px[k]-b.px[k])+abs(a.px[k+1]-b.px[k+1])+abs(a.px[k+2]-b.px[k+2])>40 then n=n+1 end end return n end
  -- The numbers of a picture are sound, and the picture has a normal size.
  local function sound(look,angle,p)
    ffi.fill(out,(look.shapes+8)*ffi.sizeof 'tk_shape')
    local n=models.trace(look,angle,p,out,0)
    for i=0,n-1 do for j=i*15,i*15+11 do local v=raw[j] if v~=v or abs(v)>1e6 then return false end end end
    local x0,y0,x1,y1=rig.bounds()
    -- A look does not count the 5 shapes of the mouth, the stone and the flask.
    return n>0 and n<=look.shapes+5 and x1-x0<=460 and y1-y0<=460
  end
  -- The lowest point of the cloth above the ground, in units of the model.
  local function lowest(look,p)
    models.trace(look,0,p,out,0)
    local k=N[0]*N[0]+N[4]*N[4]+N[8]*N[8]
    local low=99
    for n=30,(look.m.knots or 30)-1 do if n<110 or n>=128 then local q=N+n*12 low=min(low,(N[2]*(q[3]-N[3])+N[6]*(q[7]-N[7])+N[10]*(q[11]-N[11]))/k) end end
    return low
  end
  local plays={}
  for i=0,4 do plays[#plays+1]={step=i/5,pace=1,flow=.3,swing=.5} plays[#plays+1]={step=i/5,pace=1.1,run=1,flow=1.05,swing=-.6} plays[#plays+1]={roll=.1+i*.2,flow=.8} plays[#plays+1]={fall=i/4,time=2} plays[#plays+1]={wind=1-i/4,hit=i/4,trail=0,time=i} plays[#plays+1]={gust=1.2,flap=i*.31,time=i} end
  for _,id in ipairs(models.human.acts) do plays[#plays+1]={act=id,u=.5,k=1,time=1} end
  jit.off()
  local bare,riding=wear{},wear({},1)
  local still={paint(bare,pose(),.6),paint(bare,pose(),3.7)}
  -- The forms of the plan, and the forms for the people of later lands.
  local all={}
  for part,list in pairs(C.order) do for _,id in ipairs(list) do all[#all+1]={id,part} end end
  for _,q in ipairs(all) do
    local id,part=q[1],q[2]
    for mount=0,1 do
      local o=hero.options({style=style,gear={}},mount>0 and mount or nil)
      o[C.option[part]]=id
      local look=models.look('human',o)
      local where=id..(mount>0 and ' on a horse' or '')
      local good,low=true,99
      for i,change in ipairs(plays) do
        local p=pose(change)
        for a=i%2,7,2 do good=sound(look,a*pi/4,p) and good end
        if look.loose then low=min(low,lowest(look,p)) end
      end
      check('the pictures of '..where,good)
      check('the cloth of '..where..' stays above the ground',mount>0 or low>.3,low)
      if mount==0 then
        local seen=max(differ(paint(look,pose(),.6),still[1]),differ(paint(look,pose(),3.7),still[2]))
        -- The band of a circlet is the smallest piece.
        check('the piece '..id..' shows',seen>=(id=='circlet' and 24 or 60),seen)
        check('the shapes of '..id,look.count-bare.count<=32,look.count-bare.count)
      end
    end
  end
  for _,q in ipairs(pieces) do
    local id,part,slot=q[1],q[2],q[3]
    local name=part=='body' and 'armor' or part=='head' and 'helm' or part
    local o=hero.options{style=style,gear={[slot]={id=id,n=1}}}
    check('an item shows the form '..id,o[C.option[part]]==id and o[name..'c'] and o[name..'f'])
  end
  -- An outfit needs at most 40 shapes: the clothes for the body, the legs and the feet, a hat, and a cloak or an apron.
  for _,set in ipairs{'tunic trousers highboots cap shortcape','tunic trousers highboots featherhat hoodcloak','doublet trousers highboots featherhat','finerobe highboots circlet','longdress apron strawhat',
    'magecoat trousers highboots widehat','tunic tabard trousers highboots hood','finerobe furcloak circlet','tunic kilt sandals strawhat'} do
    local g={} for id in set:gmatch'%S+' do g[X.items[id].slot]=id end
    local n=wear(g).count-bare.count
    check('the shapes of the outfit '..set,n<=40,n)
  end
  -- The heaviest hero stays inside his limit, also on a large mount.
  do
    local g={}
    for _,q in ipairs{'body','legs','over','hands','feet','cloak','head'} do
      local best,most
      for id,d in pairs(X.items) do if d.slot==q then g[q]=id local n=wear(g).count if not most or n>most or n==most and id<best then best,most=id,n end end end
      g[q]=best
    end
    g.weapon,g.shield='longsword','kite'
    for i,m in ipairs(X.mounts) do local n=wear(g,i,{style='braids',whiskers='braided',beard=0x5a3a22}) n=n.shapes-(n.m.face or 0) check('the heaviest outfit on '..m.id,n<=(m.fly and 366 or 340),n) end
  end

  -- Movement -------------------------------------------------------------------------------
  -- The state of the cloth follows the steps, lags behind them and comes back to rest.
  local function walk(look,speed,seconds,e,air)
    e=e or {x=9,y=9,z=0,fx=1,fy=0,cool=0,hero=true,def={time=1}}
    e.clock=e.clock or 0
    motion.air=air or 0
    local a
    for _=1,floor(seconds*60+.5) do e.clock=e.clock+1/60 e.x=e.x+speed/60 a=motion.update(e,look,e.clock,64) end
    return a,e
  end
  local robed=wear{body='finerobe',cloak='furcloak'}
  check('loose cloth',robed.loose and not bare.loose)
  local slow=walk(robed,1.7,2).pose.flow
  local a,e=walk(robed,4.6,2)
  local fast=a.pose.flow
  check('a run lifts the cloth more than a walk',slow>.15 and fast>.8 and fast>slow*2,slow..' '..fast)
  local steps,below={},0
  for i=1,90 do a=walk(robed,0,1/60,e) steps[i]=a.pose.flow below=min(below,a.pose.flow) end
  check('the cloth falls back softly',steps[3]>fast*.6 and steps[12]<fast*.75 and steps[1]>steps[12],('%.2f %.2f %.2f'):format(steps[1],steps[3],steps[12]))
  check('it swings a little past its place',below<-.02 and below>-fast*.5,below)
  walk(robed,0,2,e) check('and then it rests',abs(e.figure.pose.flow)<.03 and e.figure.pose.gust==0)
  -- A figure that rests without wind only breathes. Its cloth needs no new pictures.
  do
    local frames,changes,last=0,0,nil
    for _=1,480 do
      local q=walk(robed,0,1/60,e)
      if q.act then last=nil else
        frames=frames+1
        if last and q.key~=last then changes=changes+1 end
        last=q.key
      end
    end
    check('cloth at rest costs no pictures',frames>90 and changes<=frames/60*4+2,changes..' in '..frames)
  end
  -- A turn pulls the cloth to one side.
  do
    local _,q=walk(robed,1.7,1)
    local left,right=0,0
    for i=1,20 do q.fx,q.fy=math.cos(i*.12),math.sin(i*.12) local s=walk(robed,0,1/60,q).pose.swing left,right=min(left,s),max(right,s) end
    check('a turn swings the cloth',right-left>.15,left..' '..right)
  end
  -- The wind of a storm lifts it to the left side of the picture, and a body without life lies still.
  do
    local storm,s=walk(robed,0,3,nil,2)
    local gust=storm.pose.gust
    check('the wind of a storm',gust>.4,gust)
    local function hem(p) models.trace(robed,.6,p,out,0) local x=0 for n=30,44 do x=x+N[n*12+3] end return x/15 end
    local calm,blown=hem(pose()),hem(pose{gust=1})
    check('the wind blows to the left',blown<calm-1,calm..' '..blown)
    s.body=true check('a dead body has no wind',walk(robed,0,2,s,2).pose.gust<.05)
    motion.air=0
  end
  -- A long robe splits over the back of a mount: each half stays on its side, and the seam behind lies on the back.
  for _,id in ipairs{'finerobe','longdress','magecoat'} do
    local look=wear({body=id},1)
    models.trace(look,0,pose{pace=1,step=.2,flow=.4},out,0)
    local k=N[0]*N[0]+N[4]*N[4]+N[8]*N[8]
    local function side(n) local q=N+n*12 return (N[1]*(q[3]-N[3])+N[5]*(q[7]-N[7])+N[9]*(q[11]-N[11]))/k end
    local good,wide=true,0
    for _,g in ipairs(look.m.rings) do for j=0,g.count do local y=side(g.n+j)*g.side good=good and y>-1.5 wide=max(wide,y) end end
    check('the halves of '..id..' over the saddle',good and wide>4,wide)
  end
  -- A cloak hangs outside of the pieces below it.
  do
    local look=wear{body='tunic',over='surcoat',cloak='furcloak'}
    check('a cloak outside of a surcoat',look.m.cape.out>=.9 and wear{cloak='furcloak'}.m.cape.out==0)
    -- No green cloth comes through a red cloak from behind, at rest, in a run, in a turn and in a storm.
    for _,id in ipairs{'tunic','doublet','finerobe','magecoat'} do for _,cloak in ipairs{'furcloak','hoodcloak'} do
      local seen=0
      local q=wear({body=id,cloak=cloak},nil,{armorc=0x20c040,armorf=0x40ff80,shirt=0x20c040,mantlec=0xe01030,mantlef=0xe01030,belt=0x20c040,hair=0x222222})
      for _,change in ipairs{{},{step=.2,pace=1,run=1,flow=1},{step=.6,pace=1,flow=.3,swing=.8},{gust=1.1,flap=1},{gust=1.1,flap=3.4,swing=-.6}} do
        local s=paint(q,pose(change),math.pi)
        local function red(x,y) local c=s.px+(y*192+x)*4 return c[3]>0 and c[0]>c[1]*1.6 and c[0]>c[2]*1.6 end
        for y=14,213 do for x=14,177 do
          local c=s.px+(y*192+x)*4
          if s.id[y*192+x]>255 and c[3]>0 and c[1]>c[0]*1.4 then
            local up,down,left,right
            for d=1,14 do up,down,left,right=up or red(x,y-d),down or d<6 and red(x,y+d),left or red(x-d,y),right or red(x+d,y) end
            if up and down and left and right then seen=seen+1 end
          end
        end end
      end
      check('the '..id..' below the '..cloak,seen<=1,seen)
    end end
  end
  -- A foot that kicks up behind stays below the back of a long coat, and a knee stays below the front of a robe.
  for _,g in ipairs{{'longcoat','armor',pi,60},{'magecoat','armor',pi,60},{'finerobe','armor',pi,20},{'finerobe','armor',.8,20},{'longdress','armor',.8,20},{'skirt','shins',.8,20}} do
    local q=wear({},nil,{[g[2]]=g[1],feet='highboots',armorc=0xe01030,armorf=0xe01030,shinsc=0xe01030,shinsf=0xe01030,feetc=0x20c040,feetf=0x20c040,legs=0x20c040})
    local seen=0
    for i=0,15 do
      local s=paint(q,pose{step=i/16,pace=1.1,run=1,flow=1},g[3])
      for y=120,205 do for x=14,177 do
        local c=s.px+(y*192+x)*4
        if s.id[y*192+x]<256 and c[3]>0 and c[1]>c[0]*1.4 then
          local up,down,left,right
          for d=1,12 do up,down,left,right=up or s.id[(y-d)*192+x]>255,down or s.id[(y+d)*192+x]>255,left or s.id[y*192+x-d]>255,right or s.id[y*192+x+d]>255 end
          if up and down and left and right then seen=seen+1 end
        end
      end end
    end
    check('the legs below '..g[1],seen<=g[4],seen)
  end
  -- A panel of cloth that shows its edge is as wide as a thread. Without this, single pixels float beside the figure.
  do
    local least=9
    for _,look in ipairs{wear({},nil,{over='scarf'}),wear({},nil,{over='tabard'}),wear({},nil,{armor='longcoat'})} do for a=0,31 do
      local n=models.trace(look,a*pi/16,pose(),out,0)
      for i=0,n-1 do
        local q=out[i]
        if floor(q.a/32)==rig.CLOTH then
          -- The corners are a, then az and aw, then b, then cz and cw. The width is the area divided by the length of the longer side.
          local area=abs((q.bx-q.ax)*(q.cw-q.aw)-(q.by-q.ay)*(q.cz-q.az))
          local far=max(sqrt((q.az-q.ax+q.bx-q.cz)^2+(q.aw-q.ay+q.by-q.cw)^2),sqrt((q.cz-q.ax+q.bx-q.az)^2+(q.cw-q.ay+q.by-q.aw)^2))
          if far>2.5 then least=min(least,area/far) end
        end
      end
    end end
    check('the edge of a panel',least>=1,least)
  end
  -- A picture stays while its key stays, also in the frame after a movement.
  do
    local _,q=walk(robed,4.6,.5)
    q.hero=nil
    local shown,key,wrong={},nil,0
    for i=1,900 do
      if i%150==0 then q.poseId,q.poseT,q.pose='flinch',.4,.4 end
      if q.pose then q.pose=q.pose-1/60 if q.pose<=0 then q.pose,q.poseId=nil,nil end end
      local f=walk(robed,i%300<90 and 4.6 or 0,1/60,q,i%600<300 and 2 or 0)
      local t=f.pose
      if f.key~=key then key=f.key shown.flow,shown.swing,shown.gust=t.flow,t.swing,t.gust
      elseif t.flow~=shown.flow or t.swing~=shown.swing or t.gust~=shown.gust then wrong=wrong+1 end
    end
    motion.air=0
    check('a kept picture fits its pose',wrong==0,wrong)
  end
  -- The way ahead also lifts the cloth of a hero in a boat and of a rider in the air.
  do
    local b={x=9,y=9,z=0,fx=1,fy=0,cool=0,hero=true,boat=true,def={time=1}}
    check('the cloth in a boat',walk(robed,6.4,2,b).pose.flow>.4 and b.figure.pose.pace==0,b.figure.pose.flow)
    check('it hangs in a boat that lies still',abs(walk(robed,0,3,b).pose.flow)<.05,b.figure.pose.flow)
    local g={x=9,y=9,z=0,fx=1,fy=0,cool=0,hero=true,air=60,def={time=1}}
    check('the cloth in the air',walk(wear({body='finerobe',cloak='furcloak'},1),9,2,g).pose.flow>.6,g.figure.pose.flow)
  end

  -- Hair -----------------------------------------------------------------------------------
  check('19 cuts of hair and 9 beards',#hero.cuts==20 and #hero.beards==10 and #C.styles==#hero.cuts and #C.beards==#hero.beards)
  do
    -- Each cut differs from the other cuts with the same beard, and each beard from the other beards with the same cut.
    local heads={}
    for cut=1,#hero.cuts do heads[cut]={} for beard=1,#hero.beards do
      local o=hero.options{style={skin=1,cut=cut,beard=beard,hair=3,shirt=2},gear={}}
      local look=models.look('human',o)
      local good=true
      for a=0,7 do for _,p in ipairs{pose(),pose{step=.3,pace=1,run=1,flow=1}} do good=sound(look,a*pi/4,p) and good end end
      check('the hair '..hero.cuts[cut]..' with the beard '..hero.beards[beard],good)
      -- Keep only the head and the breast.
      local s,small=paint(look,pose(),.6),ffi.new('uint8_t[?]',72*90*4)
      for y=0,89 do ffi.copy(small+y*72*4,s.px+((y+84)*192+60)*4,72*4) end
      heads[cut][beard]=small
    end end
    jit.on()
    local function far(a,b) local n=0 for i=0,72*90-1 do local k=i*4 if a[k+3]~=b[k+3] or abs(a[k]-b[k])+abs(a[k+1]-b[k+1])+abs(a[k+2]-b[k+2])>40 then n=n+1 end end return n end
    for cut=1,#hero.cuts do for beard=1,#hero.beards do
      local least=1e9
      for i=1,cut-1 do least=min(least,far(heads[cut][beard],heads[i][beard])) end
      for i=1,beard-1 do least=min(least,far(heads[cut][beard],heads[cut][i])) end
      check('the hair '..hero.cuts[cut]..' with the beard '..hero.beards[beard]..' has a look of its own',least>=14,least)
    end end
    jit.off()
    -- A hero from before the row for the beard keeps his face.
    for old,want in pairs{{1,1},{2,1},{3,1},{1,3},{2,3}} do local c,b=hero.hair{cut=old} check('the old hair '..old,c==want[1] and b==want[2],c..' '..b) end
  end
  jit.on()

  -- Dyes -----------------------------------------------------------------------------------
  local families,shades,rare,names=0,0,0,{}
  for _,q in ipairs(X.dyeing) do
    local last=-1
    if not q.rare then families=families+1 end
    for i,id in ipairs(q.shades) do
      local d=X.dyes[id]
      check('the dye '..id,d and d.id==id and d.c>=0 and d.c<16777216 and d.name and not names[d.name]) names[d.name]=true
      if q.rare then rare=rare+1 check('the effect of '..id,d.rare and rig.finish[d.finish])
      else shades=shades+1 check('the shades of '..q.id..' go from dark to light',d.family==q.id and d.shade==i and not d.rare and C.bright(d.c)>last+.04,C.bright(d.c)) last=C.bright(d.c) end
    end
  end
  check('8 natural and 11 bright families with 5 shades, and 6 rare dyes',families==19 and shades==95 and rare==6)
  do
    -- The way between two colours, as an eye sees it. light holds the strength of the light in red, green and blue.
    local function lab(c,light)
      local function f(v,l) v=v/255 return (v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4)*l end
      local r,g,b=f(floor(c/65536)%256,light[1]),f(floor(c/256)%256,light[2]),f(c%256,light[3])
      local function h(t) return t>.008856 and t^(1/3) or 7.787*t+16/116 end
      local x,y,z=h((.4124*r+.3576*g+.1805*b)/.95047),h(.2126*r+.7152*g+.0722*b),h((.0193*r+.1192*g+.9505*b)/1.08883)
      return 116*y-16,500*(x-y),200*(y-z)
    end
    local ids={} for id in pairs(X.dyes) do ids[#ids+1]=id end table.sort(ids)
    for place,q in pairs{['by day']={{1,1,1},9},['in a cave']={{.14,.12,.12},2.8}} do
      local least,which=1e9
      for i=1,#ids do for j=1,i-1 do
        local a,b,c=lab(X.dyes[ids[i]].c,q[1]) local d,e,f=lab(X.dyes[ids[j]].c,q[1])
        local w=sqrt((a-d)^2+(b-e)^2+(c-f)^2)
        if w<least then least,which=w,ids[i]..' '..ids[j] end
      end end
      check('each dye stands apart '..place,least>=q[2],least..' '..which)
    end
  end
  -- Cloth takes the whole dye, leather most of it and metal the least. A rare dye brings its effect.
  local function near(a,b) local n=0 for _,k in ipairs{65536,256,1} do n=n+abs(floor(a/k)%256-floor(b/k)%256) end return n end
  do
    local red=X.dyes.madder3.c
    local cloth,leather,metal=hero.dyed({id='tunic',dye='madder3'},0x20a040),hero.dyed({id='leather',dye='madder3'},0x20a040),hero.dyed({id='plate',mat='iron',dye='madder3'},0x20a040)
    check('the strength of a dye',cloth==red and near(leather,red)<near(metal,red) and near(metal,red)<near(0x20a040,red) and near(leather,red)>0)
    local gold=X.dyes.old_gold.c
    local rare,plate=hero.dyed({id='plate',mat='iron',dye='old_gold'},0xb9c4d6)%16777216,select(2,hero.dye{id='tunic',guise='plate',dye='madder3'})
    check('a rare dye on metal',near(rare,gold)<near(0xb9c4d6,gold)*.3,near(rare,gold))
    local steel=hero.dyed({id='plate',mat='iron',dye='madder3'},0xb9c4d6)
    check('red steel is not pink',floor(steel/65536)>1.5*(floor(steel/256)%256),('%06x'):format(steel))
    check('a dye on a tunic that looks like a plate',plate==select(2,hero.dye{id='plate',dye='madder3'}))
    check('no dye, no change',hero.dyed({id='tunic'},0x123456)==0x123456 and hero.dyed({id='tunic',dye='unknown'},0x123456)==0x123456)
    for _,id in ipairs(X.dyeing[#X.dyeing].shades) do check('the effect of '..id..' on cloth',floor(hero.dyed({id='tunic',dye=id},0)/16777216)==rig.finish[X.dyes[id].finish]) end
    for _,q in ipairs(pieces) do for id,d in pairs(X.dyes) do
      local o=hero.options{style=style,gear={[q[3]]={id=q[1],n=1,dye=id}}}
      local name=q[2]=='body' and 'armor' or q[2]=='head' and 'helm' or q[2]
      check('the hem of '..q[1]..' in '..id,o[name..'c']%16777216==d.c and near(o[name..'f'],d.c)>=100,near(o[name..'f'],d.c))
    end end
    local function light(gear) return hero.look{style=style,gear=gear,dirty=true}.light end
    check('an ember dye gives light',light{body={id='tunic',n=1,dye='ember_glow'}} and light{cloak={id='cloak',n=1,dye='ember_glow'}} and not light{body={id='tunic',n=1,dye='madder3'}})
  end
  -- A guise gives an item the form of another one. The item keeps its own values.
  do
    local o=hero.options{style=style,gear={body={id='plate',n=1,mat='iron',guise='finerobe'}}}
    check('a guise on a plate',o.armor=='finerobe' and not o.pauldron and not o.greave)
    o=hero.options{style=style,gear={body={id='tunic',n=1,guise='plate'},cloak={id='cloak',n=1,guise='shortcape'},head={id='cap',n=1,guise='strawhat'}}}
    check('a plate on a tunic',o.armor=='plate' and o.mantle=='shortcape' and not o.cloak and o.helm=='strawhat')
    o=hero.options{style=style,gear={body={id='robe',n=1,dye='madder3'}}}
    check('a dye on a robe',o.robe==X.dyes.madder3.c and o.shirt==o.robe)
    check('the part of an item',hero.cloth{id='tunic'}=='body' and hero.cloth{id='robe'}=='body' and hero.cloth{id='cloak'}=='mantle' and hero.cloth{id='cap'}=='head' and not hero.cloth{id='plate'} and not hero.cloth{id='longsword'} and hero.cloth{id='plate',guise='tunic'}=='body')
  end

  -- Icons ----------------------------------------------------------------------------------
  local names=require('atlas').data
  for _,q in ipairs(pieces) do check('the icons of '..q[1],names:find('@i_'..q[1]..' ',1,true) and names:find('@i_'..q[1]..'_big ',1,true)) end
  for _,id in ipairs{'cloth','robe','cloak','hood','cap','hat'} do check('the icons of '..id,names:find('@i_'..id..' ',1,true) and names:find('@i_'..id..'_big ',1,true)) end
  do
    -- The icon of a dyed piece has the colour of its dye.
    local function mean(s) local n,r,g,b=0,0,0,0 for i=0,s.w*s.h-1 do local p=s.px+i*4 if p[3]>0 then n,r,g,b=n+1,r+p[0],g+p[1],b+p[2] end end return n,r/n,g/n,b/n end
    for _,q in ipairs(pieces) do
      local id,part,slot=q[1],q[2],q[3]
      for _,size in ipairs{32,48} do
        local red=C.picture(part,hero.options({style={},gear={[slot]={id=id,n=1,dye='madder3'}}},nil,true),size)
        local blue=C.picture(part,hero.options({style={},gear={[slot]={id=id,n=1,dye='woad3'}}},nil,true),size)
        local n,r,_,b=mean(red) local m,r2,_,b2=mean(blue)
        check('the icon of '..id..' follows its dye',r-b>r2-b2+14 and n>size*size*.12 and n==m and red.w==size+2,('%d %d %d'):format(n,r-b,r2-b2))
      end
    end
  end
  check('the compiler works after an icon',jit.status())

  -- Saves ----------------------------------------------------------------------------------
  do
    kit.new()
    local h=kit.hero()
    h.style={skin=2,cut=6,beard=5,hair=4,shirt=3}
    h.pack[#h.pack+1]={id='cloak',n=1,dye='woad3',guise='cloak'}
    h.pack[#h.pack+1]={id='robe',n=1,dye='no_such_dye',guise='longsword'}
    local s=M.parse(M.pack()) M.unpack(s) h=G.hero
    local a,b=h.pack[#h.pack-1],h.pack[#h.pack]
    check('a dye in a save',a.id=='cloak' and a.dye=='woad3' and a.guise=='cloak')
    check('an unknown dye and a wrong form go away',b.id=='robe' and not b.dye and not b.guise)
    check('the hair in a save',h.style.cut==6 and h.style.beard==5)
    for _,q in ipairs{{4,nil,1,3},{5,nil,2,3},{2,nil,2,1},{99,99,#hero.cuts,#hero.beards},{'x','y',1,1}} do
      h.style={skin=1,cut=q[1],beard=q[2],hair=1,shirt=1}
      M.unpack(M.parse(M.pack())) h=G.hero
      check('the hair of an old save '..tostring(q[1]),h.style.cut==q[3] and h.style.beard==q[4],tostring(h.style.cut)..' '..tostring(h.style.beard))
    end
  end

  -- The people of the towns ------------------------------------------------------------------
  local function same(a,b) for k,v in pairs(a) do if b[k]~=v then return false end end for k in pairs(b) do if a[k]==nil then return false end end return true end
  package.loaded.wardrobe=nil
  local again=require 'wardrobe'
  package.loaded.wardrobe=W
  -- The new copy has no towns and no lands of the packs yet.
  for _,list in ipairs{'towns','lands'} do for k,v in pairs(W[list]) do again[list][k]=again[list][k] or v end end
  local flags,armed={},0
  -- A pack can bring a town whose people have their own looks. Such a town has no colours, and nobody there changes his clothes.
  for _,p in ipairs(P.people) do if p.town and not W.towns[p.town] then check('the own look of '..p.name,not W.dress(p)) end end
  for _,p in ipairs(P.people) do if p.role=='warden' then check('the Warden keeps her own look',not W.dress(p)) end end
  for town in ipairs(W.towns) do
    local t=W.towns[town]
    check('the colours of '..P.towns[town].name,t and X.dyes[t.main] and X.dyes[t.second] and C.signs[t.sign] and W.lands[t.land])
    local flag=t.main..t.second check('no other town has these colours',not flags[flag] and not flags[t.sign]) flags[flag],flags[t.sign]=true,true
    local list=W.street(town)
    check('a full street in '..P.towns[town].name,#list>=12,#list)
    local least,who=99
    for i=1,#list do for j=1,i-1 do local d=W.far(list[i],list[j]) if d<least then least,who=d,i..' '..j end end end
    check('no two people of '..P.towns[town].name..' look alike',least>=W.wanted,least..' '..tostring(who))
  end
  local worn,added={},{}
  for _,p in ipairs(P.people) do
    local o=W.dress(p)
    if o then
      local who=p.name..', '..p.role
      check('the clothes of '..who..' stay the same',same(o,again.dress(p)))
      local look=models.look('human',o)
      check('the pictures of '..who,sound(look,.6,pose()) and sound(look,2,pose{step=.2,pace=1,flow=.3}))
      local old=cast[p.look].o
      check('the weapon of '..who,(o.weapon~=nil or not old.weapon) and (o.quiver~=nil)==(old.quiver~=nil))
      local t=W.towns[p.town or 0]
      if p.role=='guard' and t then check('a guard wears the colours of the town: '..who,o.over=='tabard' and o.overc==X.dyes[t.main].c and o.sign==t.sign) end
      if p.role=='mage' then check('a mage wears a coat: '..who,o.armor=='magecoat' and o.helm=='widehat') end
      if p.role=='noble' then check('a noble wears a fur: '..who,o.mantle=='furcloak' and o.armor=='finerobe') end
      if p.role=='smith' then check('a smith wears an apron: '..who,o.over=='apron' and o.sleeve==o.skin) end
      if p.role=='folk' and p.look=='keeper' then check('a baker wears an apron: '..who,o.over=='apron' and o.helm=='bakerhat') end
      -- A person without a weapon stays below the limit for a crowd. A weapon and a shield come on top, and so do the plates of a knight.
      check('the shapes of '..who,look.count-(look.m.face or 0)<=(o.greave and 134 or o.weapon and 116 or 85),look.count)
      if not o.weapon then added[#added+1]=look.count-(look.m.face or 0)-bare.count+(bare.m.face or 0) end
      worn[o.armor or o.robe and 'robe' or 'plain']=true
    end
  end
  local kinds=0 for _ in pairs(worn) do kinds=kinds+1 end
  check('the people wear many kinds of clothes',kinds>=8,kinds)
  -- The clothes of nine people in ten need at most 40 shapes. A noble with a fur and a trader with a long coat need more.
  table.sort(added)
  check('the shapes of an outfit',added[floor(#added*.9)]<=40 and added[#added]<=50,added[floor(#added*.9)]..' '..added[#added])
  -- The game asks for the look of a person by the row in places.lua, and a woman has the voice of a woman.
  for _,p in ipairs(P.people) do local o=W.dress(p)
    if o and p.name:match'^%S+'=='Willa' then check('the voice of a woman',o.woman and G.family{look=models.look('human',o),def={}}=='woman') end
    if o and p.name:match'^%S+'=='Cato' then check('the voice of a man',not o.woman and G.family{look=models.look('human',o),def={}}=='man') end
  end
  -- Random outfits from all pieces. No combination breaks a figure.
  for i,o in ipairs(W.chance(300,'test')) do local look=models.look('human',o) check('outfit '..i,sound(look,i,pose{step=i%7/7,pace=1,run=i%2,flow=.6}) and look.count-(look.m.face or 0)<=125,look.count) end
  for id in pairs(trial) do X.items[id]=nil end
end
return T
