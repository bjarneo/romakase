-- Marks on the ground and deeds.
return function(kit)
  local G,M,X,D,P,World,check,strong,clean,ffi=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.strong,kit.clean,kit.ffi
  local cast=require 'cast'
  -- h is the hero of the test. new starts a new game with another one.
  local h
  local function new(calling) h=kit.new(calling) return h end
  new() strong()
  local Marks=require 'marks'
  local pi,rnd,floor=math.pi,math.random,math.floor
  local FX,FY=372.5,360.5         -- An open field at Gull Shore.
  for y=-11,11 do for x=-11,11 do assert(World.clear(FX+x,FY+y,.27),'the open field of the test is not free') end end
  local step=1/60
  local hurt,hits=G.hurt,0
  G.hurt=function(e,...) if e==h then hits=hits+1 end return hurt(e,...) end
  local function field(x,y) clean() h.shade=nil h.x,h.y=x or FX,y or FY h.z=World.z(h.x,h.y) h.hp,h.root,h.stun,h.slow,h.shove,h.rollX,h.roll,h.poison,h.mount=h.max,0,0,0,nil,nil,0,nil,nil h.burnT,h.gloom,h.bleed,h.bleedT=nil,nil,nil,nil hits=0 end
  -- A creature that does only what the test starts.
  local function calm(id,x,y,o) local m=G.spawn(id,x,y,o) m.ability,m.cool,m.target,m.alert=1e9,1e9,h,1e9 m.straight=true if m.side=='prey' or m.side=='calm' or m.side=='ally' then m.angry=h end return m end
  local function wait(seconds,fn) for _=1,floor(seconds/step+.5) do G.update(step,0,0) if fn and fn() then return true end end end
  new() strong() h.stat.grace=0

  -- A creature that hunts or that is large needs deeds. A small animal and an engine without life can stand without them.
  local fighters={}
  for id,c in pairs(X.creatures) do
    check('deeds of '..id,type(c.deeds)=='table' and #c.deeds>0 or c.deeds==nil and (c.peace or c.lifeless or (c.size or 2)<3 and c.side~='foe' and c.side~='hunter'))
    if c.deeds then fighters[id]=c end
  end
  -- The glow around the hero gives way to a mark near him, but not to one that is far away or old.
  do
    local q=Marks.new('circle',FX,FY,{r=2,time=1})
    check('a mark that is not there yet',Marks.strength({q},{},FX,FY)==0 and Marks.strength({},{},FX,FY)==0)
    q.strength=1
    check('a mark under the hero',Marks.strength({q},{},FX,FY)==1 and Marks.strength({q},{},FX+2.4,FY)==1)
    check('a mark beside the hero',Marks.strength({q},{},FX+3,FY)>.3 and Marks.strength({q},{},FX+3,FY)<.9 and Marks.strength({q},{},FX+3.6,FY)==0)
    q.age=.5 check('a new trace',Marks.strength({},{q},FX,FY)>.5 and Marks.strength({},{q},FX,FY)<.8)
    q.age=1.9 check('an old trace',Marks.strength({},{q},FX,FY)==0 and Marks.strength({},{q},FX+9,FY)==0)
  end
  -- The crown of a tree becomes thin in front of a mark of a foe, and only there.
  do
    local x,y=math.floor(FX),math.floor(FY)
    local function seen() return true end
    -- The tree stands o tiles in front of the mark. With side, it stands beside it.
    local function veil(o,mine,age,side)
      local q=Marks.new('circle',x+.5,y+.5,{r=1.2,time=1},mine)
      q.strength,q.age=1,age or -1
      Marks.lay(age and {} or {q},age and {q} or {},seen)
      return Marks.veil(x+o,y+(side or o),90)
    end
    check('a crown in front of a mark',veil(3)<80 and veil(5)<80,veil(3)..' '..veil(5))
    check('low branches beside a mark',veil(2,nil,nil,-1)<80 and veil(4,nil,nil,-3)==255,veil(2,nil,nil,-1)..' '..veil(4,nil,nil,-3))
    check('a crown that hides no mark',veil(-3)==255 and veil(8)==255,veil(-3)..' '..veil(8))
    check('a crown in front of the mark of a friend',veil(3,true)==255)
    check('the crown comes back with the blow',veil(3,nil,.1)>120 and veil(3,nil,.1)<220 and veil(3,nil,.3)==255,veil(3,nil,.1))
    Marks.lay({},{},seen) check('no crown is thin without a mark',Marks.veil(x+3,y+3,90)==255 and not Marks.on)
  end
  -- The picture shows a point when its tile is in the list and the shader finds it inside. The rule must say the same.
  local vertex=ffi.new('tk_mark')
  local home=P.buildings[1]
  for name in pairs(Marks.forms) do
    local wrong,walls,far,empty=0,0,0,0
    for trial=1,40 do
      local x,y=FX+rnd()*4,FY+rnd()*4
      if trial%2==0 then x,y=home.x0+rnd()*(home.x1-home.x0+3)-1,home.y0+rnd()*(home.y1-home.y0+3)-1 end
      local r=.5+rnd()*7
      local a=rnd()*2*pi
      local q=Marks.new(name,x,y,{r=r,r0=r*rnd()*.9,half=.15+rnd()*1.3,dx=math.cos(a),dy=math.sin(a),time=1},trial%3==0)
      Marks.write(q,vertex)
      if q.walled then walls=walls+1 end
      local tiles={} for i=0,q.count-1 do tiles[q.tiles[i]]=true end
      local inside=0
      for _=1,2000 do
        local u,v=q.x+(rnd()*2-1)*(q.r+1),q.y+(rnd()*2-1)*(q.r+1)
        -- The shader has 32 bits for a number, so the last ten thousandth of a tile can differ.
        if math.abs(Marks.edge(q,u,v))>1e-4 then
          local a,b=Marks.corner(vertex,u,v)
          local shown=tiles[World.at(u,v)] and Marks.pixel(a,b,vertex.g,vertex.b)<0 or false
          local struck=G.inMark(q,u,v)
          if shown~=struck then wrong=wrong+1 end
          if struck then inside=inside+1 end
          -- A pad widens the mark, and the way out ends at its edge.
          if struck and not G.inMark(q,u,v,.5) then wrong=wrong+1 end
          if struck then
            local dx,dy,l=Marks.out(q,u,v)
            far=math.max(far,math.abs(Marks.edge(q,u+dx*l,v+dy*l)))
          end
        end
      end
      -- 2000 points can all miss one very narrow mark.
      if inside==0 then empty=empty+1 end
    end
    check('the picture of a '..name..' shows the ground that hurts',wrong==0,wrong)
    check('a wall stops a '..name,walls>5 and empty<=2,walls..' '..empty)
    check('the way out of a '..name,far<.021,far)
  end
  -- The way out of a cone wider than a half circle can go around its point.
  do
    local far=0
    for _=1,40 do
      local q=Marks.new('cone',FX,FY,{r=2+rnd()*4,half=1.6+rnd()*1.3,dx=rnd()-.5,dy=rnd()-.5})
      for _=1,100 do
        local u,v=q.x+(rnd()*2-1)*q.r,q.y+(rnd()*2-1)*q.r
        if G.inMark(q,u,v) then local dx,dy,l=Marks.out(q,u,v) far=math.max(far,-Marks.edge(q,u+dx*l,v+dy*l)) end
      end
    end
    check('the way out of a wide cone',far<.021,far)
  end
  -- A swing starts at the right hand of its source, or at the left hand with a negative cut. The picture has the same way.
  for cut=-2,2,4 do
    local q=Marks.new('cone',FX,FY,{r=3,half=1,dx=1,dy=0,cut=cut})
    Marks.write(q,vertex)
    local right,left=Marks.part(q,FX+2,FY+1.5),Marks.part(q,FX+2,FY-1.5)
    local u,v=Marks.corner(vertex,FX+2,FY+1.5)
    check('the way of a swing',cut>0 and right<.2 and left>.8 or cut<0 and right>.8 and left<.2)
    check('the picture of a swing',math.abs(math.atan2(v%Marks.SPAN-Marks.SPAN/2,u%Marks.SPAN-Marks.SPAN/2)/(2*q.half)+.5-right)<.01)
  end
  -- The points for shapes and particles lie in their mark, and a mark never covers a tile twice.
  for name in pairs(Marks.forms) do for trial=1,20 do
    local q=Marks.new(name,FX,FY,{r=1+trial*.3,half=.2+trial*.05,dx=rnd()-.5,dy=rnd()-.5})
    for i=1,24 do local x,y=Marks.point(q,i,24) check('a point of a '..name,G.inMark(q,x,y)) local u=Marks.part(q,x,y) check('its time in a '..name,u>=0 and u<=1) end
    local seen={} for i=0,q.count-1 do check('one entry for each tile',not seen[q.tiles[i]]) seen[q.tiles[i]]=true end
  end end
  check('the shortest time',math.abs(Marks.new('circle',FX,FY,{r=1.5}).time-.6)<1e-9 and math.abs(Marks.new('circle',FX,FY,{r=3.5}).time-math.max(.9,3.5/4.7+.25))<1e-9)
  check('a friend needs less time',Marks.new('circle',FX,FY,{r=3,time=.2},true).time==.2)
  check('no unknown form or kind',not pcall(G.mark,'star',FX,FY,{}) and not pcall(G.mark,'circle',FX,FY,{kind='toad'}))
  -- Each kind has a pattern in the sheet, a shape that rises and a sound.
  do
    local Art,sounds=require 'markart',require 'synth'.specs
    local png=assert(io.open('games/thornkeep/marks.png','rb')) local head=assert(png:read(24)) png:close()
    local function number(o) local a,b,c,d=head:byte(o,o+3) return ((a*256+b)*256+c)*256+d end
    check('the size of the sheet of marks',number(17)==Art.W and number(21)==Art.H and #Art.kinds==#Marks.kinds)
    for i,k in ipairs(Marks.kinds) do
      check('the kind '..k.name,k.n==i-1 and Art.kinds[i]==k.name and k.life>Marks.FLASH and #k.color==3 and #k.hot==3 and #k.lamp==3 and #k.move==4 and k.hit)
      check('the shape and the sound of '..k.name,sounds[k.sound] and (not k.shape or k.shape=='blaze' or Art.shapes[k.shape]))
    end
    for id,c in pairs(fighters) do for _,row in ipairs(c.deeds) do check('the sound of '..row.id..' of '..id,not row.sound or sounds[row.sound]) check('the shape of '..row.id..' of '..id,not row.shape or Art.shapes[row.shape]) check('the shot of '..row.id..' of '..id,row.cast==nil or row.cast=='rock' or row.cast=='arrows' or row.cast:find'^bolt_') end end
  end

  -- The effects of a mark on a creature and on the hero.
  field() h.warned=nil G.log={}
  local wolf=calm('wolf',FX+3,FY) wolf.hp,wolf.max=5000,5000
  local ended
  local q=G.kit.zone(FX+2,FY,1.6,1,10,nil,'frost') q.fn=function(mark) ended=mark end
  check('the short form for a circle',q.form=='circle' and math.abs(q.r-1.6)<=1/32 and q.kind=='frost' and G.zones[1]==q and q.time==1)
  check('the first mark gives one hint',h.warned and #G.log==1) G.mark('circle',FX,FY-5,{time=.7}) check('only one hint',#G.log==1)
  wait(.95) check('no blow before the end',wolf.hp==5000 and h.hp==h.max and not ended)
  wait(.1) check('the blow of a mark',wolf.hp<5000 and wolf.slow>0 and h.hp==h.max and ended==q and #G.zones==0 and G.traces[#G.traces]==q)
  wait(3) check('a trace fades',#G.traces==0)
  local function effect(hit,kind) field() local m=calm('wolf',FX-2,FY) m.hp,m.max,m.root=5000,5000,9 h.stam=h.maxStam G.mark('circle',FX+.5,FY,{r=1.2,time=.6,dmg=4,source=m,kind=kind or 'slam',hit=hit}) wait(.7) local after=h.x-FX wait(.2) return h.x-FX,m,after end
  check('a push',effect{push=1.5}<-.8) check('a pull goes to the source',effect{push=0,pull=1.5}<-.6,h.x-FX)
  effect{root=1} check('a root holds the hero',h.root>.5) local x0=h.x for _=1,20 do G.update(step,1,0) end check('no step with a root',math.abs(h.x-x0)<1e-9) G.dodge() check('a roll breaks free',h.root==0 and h.rollX)
  effect{root=1} h.mount=1 G.dodge() check('a gallop breaks free',h.mount==1 and h.root==0 and h.dash)
  effect{root=1} h.mount=1 G.ride() check('a rider leaves the saddle and is free',not h.mount and h.root==0)
  effect{root=1} check('each root shows what holds the feet',h.bind==1) effect({root=1},'silk') check('silk holds the feet',h.bind==2)
  effect{stun=3} check('a stun of the hero is short',h.stun>0 and h.stun<=.8) x0=h.x G.attack() for _=1,10 do G.update(step,1,0) end check('no step and no blow with a stun',h.x==x0 and not h.swingT) wait(.8) check('the stun ends',h.stun==0)
  effect{slow=2} check('a slow step',h.slow>1) effect({}, 'venom') check('poison',(h.poison or 0)>0 and h.poisonT>0)
  local _,thirsty=effect({},'blood') thirsty.hp=100 G.mark('circle',h.x,h.y,{r=1,time=.6,dmg=20,source=thirsty,kind='blood'}) wait(.7) check('blood heals its master',thirsty.hp>100)
  field() local foe=calm('orc',FX+1,FY) foe.hp,foe.max=5000,5000 local friend=calm('wolf',FX-1,FY) friend.pet,friend.side=true,'ally'
  G.mark('circle',FX,FY,{r=2,time=.1,dmg=9,source=h,kind='holy'}) wait(.2) check('a mark of the hero hurts only foes',foe.hp<5000 and friend.hp==friend.max and hits==0)
  field() local far=calm('orc',FX+1.3,FY) far.hp,far.max=5000,5000 G.mark('circle',FX,FY,{r=2,time=.1,dmg=9,source=h,hit={push=1,stun=1}}) wait(.12) check('a mark of the hero stuns a foe',far.stun>.5) wait(.3) check('and pushes it',far.x>FX+1.9)
  field() h.roll,h.rollT,h.rollX,h.rollY=0,.26,nil,0 G.mark('circle',FX,FY,{r=3,time=.7,dmg=20,source=calm('orc',FX-2,FY)}) wait(.6) h.fx,h.fy=1,0 G.dodge() wait(.2) check('a roll escapes the blow',h.hp==h.max)
  -- A blow with throw ends the ride.
  field() h.mount=1 G.mark('circle',FX,FY,{r=1,time=.6,dmg=5,source=calm('ogre',FX-2,FY),hit={push=1,throw=true}}) wait(.9) check('a heavy blow throws the rider',not h.mount and h.x>FX+.5) field()

  -- A push and a pull never move a body into a wall, water or lava.
  do
    local kinds={wall={},water={},lava={}}
    local T,F=D.t,D.f
    -- A float of The First Fire moves away below the hero, so it is no firm ground for this check.
    for y=20,D.H-20 do for x=20,D.W-20 do
      local i=y*D.W+x
      local kind=World.thing[i]>0 and D.things[World.thing[i]].solid and 'wall' or (World.terrain[i]==T.lava or World.floor[i]==F.lavapool) and 'lava' or (World.terrain[i]==T.water or World.terrain[i]==T.murk or World.floor[i]==F.waterpool) and 'water'
      if kind and #kinds[kind]<4000 and World.block[i]>0 then
        for a=0,3 do local u,v=x+.5+(a==0 and 1.4 or a==1 and -1.4 or 0),y+.5+(a==2 and 1.4 or a==3 and -1.4 or 0) if World.clear(u,v,.3) and World.floor[floor(v)*D.W+floor(u)]~=F.ff_float then local list=kinds[kind] list[#list+1]={u,v,x+.5-u,y+.5-v} break end end
      end
    end end
    for kind,list in pairs(kinds) do
      check('ground beside '..kind,#list>0)
      for n=1,60 do
        local s=list[rnd(#list)]
        field(s[1],s[2])
        local m=calm('wolf',s[1],s[2]) m.x,m.y,m.max,m.hp=s[1],s[2],1e6,1e6
        local source=calm('orc',s[1]+s[3]*4,s[2]+s[4]*4) source.x,source.y=s[1]+s[3]*4,s[2]+s[4]*4
        local pull=n%2==0
        local b=n%4<2 and rnd()*2*pi or math.atan2(s[4],s[3])
        G.mark(n%3==0 and 'ring' or 'circle',s[1]-math.cos(b)*.3,s[2]-math.sin(b)*.3,{r=2.4,r0=.1,time=.6,dmg=1,source=not pull and calm('orc',s[1]-math.cos(b)*2,s[2]-math.sin(b)*2) or source,hit={push=not pull and 4 or 0,pull=pull and 4 or nil}})
        G.kit.zone(s[1],s[2],1,.6,1,nil,'slam',{push=3})
        local ok=true
        wait(1.4,function() ok=ok and World.clear(h.x,h.y,.26) and (m.dead or World.free(m.x,m.y)) end)
        check('a push beside '..kind,ok,s[1]..' '..s[2])
      end
    end
  end

  -- The rows of all creatures.
  local forms=Marks.forms
  local rowKeys={} for k in ('id act form r r0 half kind hit from track turn back n spread step each time rest wait near far below share dmg push throw leap fade charge bolts call most crowd away raise mend reach cut cast streak mouth shape life ahead sound words start land can phase till opens fly aloft burn after laps wide pace strafe'):gmatch'%S+' do rowKeys[k]=true end
  -- A blow to the side needs its target there.
  local function side(m,row) if row.turn then local a=math.atan2(h.y-m.y,h.x-m.x)-row.turn m.fx,m.fy=math.cos(a),math.sin(a) end end
  local function start(id,row,l,live)
    field()
    local a=rnd()*2*pi
    local m=calm(id,FX+math.cos(a)*l,FY+math.sin(a)*l)
    m.max,m.hp,m.phase=1e6,1e6,row.phase or m.phase
    side(m,row)
    G.startDeed(m,row,h,l)
    -- The mark of a flight comes at its end.
    while not live and m.deed and m.deed.sky do G.update(step,0,0) end
    return m
  end
  -- This hero sees a mark after .25 seconds. Then he walks to the closest free ground. Return true when nothing hits him.
  local function free(x,y) for _,q in ipairs(G.zones) do if q.time-q.t>=.25-1e-9 and G.inMark(q,x,y,.1) then return false end end return true end
  local function flee(id,row,l)
    local m=start(id,row,l,true)
    -- The heat of a great daemon is no mark. Frost keeps it cold here.
    m.coolT=9
    local t,gx,gy=0,nil,nil
    -- Two circles in the air take their time.
    local most=row.laps and 20 or 8
    -- The ice of a breath stays, and it does not hurt.
    local function marks() for _,q in ipairs(G.zones) do if q.what~='ice' then return true end end return false end
    while (marks() or #G.shots>0 or m.deed and m.deed.sky) and t<most do
      local ix,iy=0,0
      if t>=.25 then
        if gx and not free(gx,gy) then gx=nil end
        if not gx and not free(h.x,h.y) then
          for r=.2,9,.2 do for k=0,31 do local x,y=h.x+math.cos(k*pi/16)*r,h.y+math.sin(k*pi/16)*r if free(x,y) then gx,gy=x,y break end end if gx then break end end
        end
        if gx then
          local dx,dy=gx-h.x,gy-h.y
          if dx*dx+dy*dy>.004 then ix,iy=(dx-dy)*16,(dx+dy)*8 else gx=nil end
        end
      end
      G.update(step,ix,iy) t=t+step
      if hits>0 then return false,('%.2f'):format(t) end
    end
    return t<most,t
  end
  local kinds,rows=0,0
  local Cast,Plans=require 'cast',require 'models'
  for id,c in pairs(fighters) do
    -- The movements that the body of this creature knows.
    local plan=Cast[c.look or id]
    local moves=plan and Plans[plan.model].acts
    -- A rider can also use the movements of his mount. A mount without a list takes each name.
    local below=plan and plan.o.mount
    if moves and below then
      local more=Plans[below.model or 'beast'].acts
      if more then local all={} for _,l in ipairs{moves,more} do for _,name in ipairs(l) do all[#all+1]=name end end moves=all else moves=nil end
    end
    local knows={blow=true} for _,name in ipairs(moves or {}) do knows[name]=true end
    for flag in ('breath slam call raise mend shot2 web'):gmatch'%S+' do check('the old flag '..flag..' of '..id,c[flag]==nil) end
    if c.lord then check('deeds of the lord '..id,#c.deeds>=3 and #c.deeds<=(c.dragon and 9 or 4)) end
    local heavy,seen=false,{}
    for _,row in ipairs(c.deeds) do
      local name=row.id..' of '..id
      rows=rows+1
      for k in pairs(row) do check('field '..tostring(k)..' of '..name,rowKeys[k]) end
      check('the name of '..name,row.id and not seen[row.id] and type(row.act)=='string') seen[row.id]=true
      check('the movement of '..name,knows[row.act] or not moves,row.act)
      check('the mouth of '..name,(row.act~='breath' or row.mouth) and (not row.mouth or #row.mouth==2 and row.form))
      check('the times of '..name,row.time>=.4 and row.rest>=.2 and row.wait>=4 and (row.near or 0)<(row.far or 99))
      check('what '..name..' does',row.form or row.bolts or row.call or row.raise or row.mend or row.land)
      if row.call then check('who comes for '..name,X.creatures[row.call]) end if row.raise then check('who rises for '..name,X.creatures[row.raise]) end
      if row.form then
        if (row.rest or 0)>=.5 and (row.dmg or 1)>=1 then heavy=true end
        local near,far=row.near or .6,math.min(row.far or 6,9)
        local m=start(id,row,(near+far)/2)
        local first=m.deed.marks[1]
        check('the time of '..name,math.abs(first.time-row.time)<1e-9,first.time)
        for i,q in ipairs(m.deed.marks) do check('a fair time for '..name,q.time>=Marks.least(q)-1e-9) check('the size of '..name,q.r<=12) end
        check('the damage of '..name,math.abs(first.dmg-(c.lo+c.hi)/2*(row.dmg or 1))<1e-6)
        -- A hero who stands still gets the blow, and the others can leave in time from each distance.
        local landed=false
        for i=0,14 do start(id,row,near+(far-near)*(i%5)/4) wait(row.time+(row.n or 1)*(row.each or 0)+((row.charge or row.strafe) and row.r/(row.charge or row.strafe) or 0)+.1) if hits>0 then landed=true break end end
        check('the blow of '..name..' lands',landed)
        for i=0,4 do local ok,t=flee(id,row,near+(far-near)*i/4) check('the hero can leave '..name,ok,('distance %.1f, after %s s'):format(near+(far-near)*i/4,tostring(t))) end
      end
    end
    if (c.size or 2)>=3 then check('a heavy deed of '..id,heavy) end
  end
  -- The body of a creature swings to the side to which the cut of its mark goes.
  do
    local Motion,out,last=require 'motion',ffi.new('tk_shape[?]',4096),ffi.new('float[?]',8192)
    for id,c in pairs(fighters) do for _,row in ipairs(c.deeds) do
      local plan=row.cut and row.act=='sweep' and Cast[c.look or id]
      local look=plan and Plans.look(plan.model,plan.o)
      if look and look.acts.sweep then
        -- The figure faces the bottom of the screen, so its left hand is at the right side of the picture.
        local e={def=c,x=0,y=0,z=0,cool=0,fx=1,fy=1,poseId='sweep',poseT=row.time+row.rest,poseAt=row.time}
        local sum,count=0,nil
        -- The first moment after the blow counts too, because a body with two heavy arms turns through the whole blow.
        for k=0,floor((row.time+.12)/step) do
          e.pose=e.poseT-k*step
          local figure=Motion.update(e,look,k*step,64)
          if k*step>row.time-.15 then
            local n=Plans.trace(look,0,figure.pose,out,0)
            for i=0,n-1 do
              local q=out[i]
              local side,front=(q.ax+q.bx)/2,(q.ay+q.by)*.25+(q.az+q.bz)*.433
              if n==count and q.a<96 then
                local s,f=side-last[i*2],front-last[i*2+1]
                sum=sum+(last[i*2+1]*s-last[i*2]*f)*(s*s+f*f)
              end
              last[i*2],last[i*2+1]=side,front
            end
            count=n
          end
        end
        check('the body follows the cut in '..row.id..' of '..id,sum*row.cut>0,sum)
      end
    end end
  end
  local function rowOf(id,name) for _,r in ipairs(X.creatures[id].deeds) do if r.id==name then return r end end error('no deed '..name..' of '..id) end

  -- Each deed can come, and the same deed does not come twice when another one is ready.
  -- Sunlight turns a troll to stone, so a check has night, unless the creature needs the sun.
  local function hour(c) G.clock=floor(G.clock/G.DAY)*G.DAY+(c.sunlit and 12 or 22)*60 end
  for id,c in pairs(fighters) do
    for _,row in ipairs(c.deeds) do
      local near,far=row.near or .8,math.min(row.far or 6,9)
      field() hour(c)
      local l=(near+far)/2
      local m=calm(id,FX+l,FY)
      if row.below then m.hp=m.max*row.below*.9 end
      m.phase=row.phase or m.phase side(m,row)
      if row.raise then G.bodies[1]={x=m.x+1,y=m.y,z=0,look=m.look,t=99,items={}} end
      if row.mend then calm(c.clan and id or 'orc',m.x+1,m.y+1).hp=1 end
      -- The song of an ally needs a friend who hears it.
      if row.land and not row.form then calm(id,m.x+1,m.y+1) end
      m.waits={} for _,q in ipairs(c.deeds) do if q~=row then m.waits[q.id]=1e9 end end
      m.ability=0
      check('the deed '..row.id..' of '..id..' can come',G.wantDeed(m,h,l) and m.deed.row==row and m.lastDeed==row.id)
      m.deed=nil m.ability=0
      check('it waits',not G.wantDeed(m,h,l))
      if not row.below and not row.raise and not row.mend then
        -- A creature uses a deed only from the right distance.
        m.waits,m.ability={},0 for _,q in ipairs(c.deeds) do if q~=row then m.waits[q.id]=1e9 end end
        check('the deed '..row.id..' of '..id..' needs its distance',not row.far or not G.wantDeed(m,h,row.far+.2))
        -- A creature that is too close for a charge or a leap runs back first.
        if (row.near or 0)>1.4 then
          m.ability,m.back=0,nil
          local ran=G.wantDeed(m,h,.9)
          check('room for '..row.id..' of '..id,not m.deed and (ran and m.back==row)==((row.charge or row.leap) and true or false))
        end
      end
    end
    if #c.deeds>1 then
      field()
      local m=calm(id,FX+2.1,FY) m.hp=m.max*.4 m.phase=c.phases and 2 or nil
      local last,again,most=nil,0,0
      for _=1,60 do
        m.waits,m.ability,m.calls,m.back,G.zones={},0,0,nil,{}
        G.wantDeed(m,h,2.1)
        if m.deed then
          if m.lastDeed==last then again=again+1 end
          last=m.lastDeed m.deed=nil most=most+1
        end
      end
      local ready=0 for _,row in ipairs(c.deeds) do if 2.1>=(row.near or 0) and 2.1<=(row.far or 99) and not row.raise and not row.mend and not row.turn and (row.phase or 1)<=2 and (row.till or 9)>=2 then ready=ready+1 end end
      check('no deed of '..id..' twice in a row',ready<2 or again==0 and most>20,again..' '..most)
    end
  end

  -- A creature turns to its target only in the first half of the time. Its mark turns with it, and the rest gives the hero his chance.
  do
    local m=start('dragon',rowOf('dragon','breath'),5)
    m.waits={tail=1e9,wings=1e9}
    local mark=m.deed.marks[1]
    m.x,m.y=FX,FY h.x,h.y=FX+5,FY
    wait(mark.time*.2) h.x,h.y=FX,FY+5 wait(mark.time*.25)
    local function same(a,b) return math.abs(a-b)<1e-6 end
    check('the mark turns first',same(mark.dx,m.fx) and same(mark.dy,m.fy) and G.inMark(mark,h.x,h.y))
    wait(mark.time*.1) local dx,dy=mark.dx,mark.dy h.x,h.y=FX-5,FY
    wait(mark.time*.45-step) check('and stands still after the half',mark.dx==dx and mark.dy==dy and same(m.fx,dx) and same(m.fy,dy) and hits==0)
    h.x,h.y=FX,FY+5 wait(.05) check('the blow lands on the marked ground',hits==1 and m.deed and m.deed.done)
    local x,y=m.x,m.y
    m.cool=0 h.x,h.y=FX+1,FY hits=0
    wait(m.deed.rest-.1) check('a creature rests after a heavy deed',m.deed and m.x==x and m.y==y and hits==0 and h.hp>0)
    wait(.2) check('the rest ends',not m.deed and m.ability>0)
  end
  -- A hero who stays behind or beside a dragon until the end of its rest gets a blow to that side at once.
  for _,q in ipairs{{pi,'tail'},{pi/2,'wings'},{-pi/2,'wings'}} do
    local row=rowOf('dragon','claw')
    local m=start('dragon',row,2) wait(row.time+row.rest-.1)
    check('the rest of a claw',m.deed and m.deed.row==row and m.deed.done)
    local a=math.atan2(m.fy,m.fx)+q[1] h.x,h.y=m.x+math.cos(a)*1.6,m.y+math.sin(a)*1.6 h.hp=h.max
    wait(.15) check('a blow to the side: '..q[2],m.deed and m.deed.row.id==q[2] and G.inMark(m.deed.marks[1],h.x,h.y)~=(m.deed.marks[2] and G.inMark(m.deed.marks[2],h.x,h.y) or false))
  end
  -- A blow behind a creature needs a target there, and the creature does not turn.
  do
    local row={id='tail',act='sweep',form='cone',r=3,half=1,turn=pi,time=.9,rest=.6,wait=5,far=3,dmg=1}
    field() local m=calm('drake',FX,FY) m.deeds={row} m.fx,m.fy=1,0
    h.x,h.y=FX+2,FY m.ability=0 check('no blow behind for a target in front',not G.wantDeed(m,h,2))
    h.x,h.y=FX-2,FY m.ability=0 check('a blow behind',G.wantDeed(m,h,2) and m.fx==1 and G.inMark(G.zones[1],h.x,h.y) and not G.inMark(G.zones[1],FX+2,FY))
    wait(G.zones[1].time+.05) check('it hits behind',hits==1 and m.fx==1)
    row={id='wings',act='wing',form='cone',r=3,half=.7,turn=pi/2,n=2,time=.9,rest=.6,wait=5,far=3,dmg=1}
    field() m=calm('drake',FX,FY) m.deeds={row} m.fx,m.fy=1,0 h.x,h.y=FX,FY-2 m.ability=0
    check('a blow at both sides',G.wantDeed(m,h,2) and #G.zones==2 and G.inMark(G.zones[2],FX,FY-2) and G.inMark(G.zones[1],FX,FY+2))
  end
  -- A kick goes to the back. The creature turns its back to the target in the first half of the time.
  do
    local m=start('horse',rowOf('horse','kick'),1.3)
    local function behind() return (h.x-m.x)*m.fx+(h.y-m.y)*m.fy<-.95*G.dist(m,h) end
    check('a kick turns the back',behind() and G.inMark(G.zones[1],h.x,h.y))
    h.x,h.y=m.x-(h.y-m.y),m.y+(h.x-m.x) wait(.4) check('and it follows the target',behind() and G.inMark(G.zones[1],h.x,h.y)) wait(.6) check('and it hits',hits==1)
  end
  -- A creature that runs back for a charge forgets it when it gets another target.
  do
    field() local m,orc=calm('boar',FX+1,FY),calm('orc',FX,FY+3)
    m.ability=0 check('a run back',G.wantDeed(m,h,1) and m.back and m.backTo==h)
    m.waits={charge=1e9} check('not for another target',not G.wantDeed(m,orc,3) and not m.back)
  end
  -- A leap goes through the air and lands in its mark. Nothing stops it in the air.
  for _,q in ipairs{{'dragon','crash'},{'wolf','pounce'},{'slime','hop'},{'wraith','drift'},{'gargoyle','leap'}} do
    local row=rowOf(q[1],q[2])
    local m=start(q[1],row,row.near+.6)
    local mark,high,alpha=m.deed.marks[1],0,m.alpha
    wait(row.time*.8,function() high=math.max(high,m.hop or 0) end) m.stun=.5
    wait(row.time*.2+.05) check('a leap of '..q[1],m.deed==nil or m.deed.done) check('it lands in its mark',G.inMark(mark,m.x,m.y) and World.clear(m.x,m.y,m.r) and not m.hop and (row.leap==0 or high>row.leap*.6)) check('it is visible again',m.alpha==alpha)
  end
  -- A large body in the air does not push the hero below it.
  do
    local row=rowOf('dragon','crash')
    local m=start('dragon',row,5) wait(row.time*.6)
    local x,y=m.x+m.fx*.8,m.y+m.fy*.8 h.x,h.y=x,y
    wait(.2) check('no push from the air',m.hop and h.x==x and h.y==y,G.dist(h,{x=x,y=y}))
  end
  -- A dragon in flight: no blade and no blow on the ground reaches it, but arrows do. It lands in its mark on free ground.
  for _,id in ipairs{'stoop','firefall'} do
    local row=rowOf('dragon',id)
    local m=start('dragon',row,3,true) h.max,h.hp=1e6,1e6
    check('a take-off',m.deed.sky and #G.zones==0 and not G.aloft(m) and m.poseId=='takeoff')
    local high,free=0,true
    local function watch() high=math.max(high,m.air or 0) free=free and World.clear(m.x,m.y,m.r) end
    wait(1.3,watch) check('a dragon in the air',G.aloft(m) and m.air==row.fly)
    local full=m.hp
    h.x,h.y,h.fx,h.fy=m.x-1,m.y,1,0 h.gear.weapon=G.item('longsword',1,{mat='iron'}) G.recalc() h.max,h.hp=1e6,1e6 h.stam=h.maxStam h.cool,h.swingT=0,nil
    for _=1,40 do h.x,h.y,h.fx,h.fy=m.x-1,m.y,1,0 h.stam=h.maxStam G.attack() G.update(step,0,0) watch() end
    check('no blade reaches '..id,m.hp==full and G.aloft(m),m.hp)
    G.mark('circle',m.x,m.y,{r=2,time=.1,dmg=50,source=h,kind='slam'}) wait(.15,watch) check('no blow on the ground reaches it',m.hp==full)
    G.mark('circle',m.x,m.y,{r=2.6,time=.05,dmg=50,source=h,kind='storm'}) wait(.1,watch) check('a spell does',m.hp<full) full=m.hp
    G.shots[#G.shots+1]={x=m.x-3,y=m.y,z=0,dx=1,dy=0,speed=15,life=2,friend=true,source=h,dmg=30,sprite='arrow',target=m}
    local shot=G.shots[#G.shots]
    wait(.3,watch) check('an arrow reaches it',m.hp<full and (shot.up or 0)>row.fly*.5,shot.up)
    local fires=#m.deed.marks check('fire below its way',row.burn and fires>0 or not row.burn and fires==0,fires)
    h.x,h.y=FX,FY
    while m.deed.sky do G.update(step,0,0) watch() end
    local mark=m.deed.marks[1] check('the mark of a fall',mark.track==h and G.inMark(mark,h.x,h.y) and mark.time>=Marks.least(mark)-1e-9)
    wait(row.time+.05,watch)
    check('it lands in its mark',m.deed.done and G.inMark(mark,m.x,m.y) and free and not m.air and not m.hop and not m.bank and not G.aloft(m) and high==row.fly)
    wait(.6) check('it rests with its head low',m.deed.done and m.poseId=='pant' and m.pose>0)
    wait(row.rest) check('and goes on',m.deed==nil or m.deed.row~=row)
  end
  -- A dragon that dies in the air falls on free ground. A flight ends when its deed ends.
  do
    local m=start('dragon',rowOf('dragon','stoop'),3,true) wait(1.6)
    G.kill(m,h) local b=G.bodies[#G.bodies] check('a dragon falls from the sky',not m.air and not m.deed and World.clear(b.x,b.y,.3) and b.look==G.look('dragon'))
    m=start('dragon',rowOf('dragon','firefall'),3,true) wait(2) G.stopDeed(m) check('a flight that ends',not m.air and not m.hop and not m.deed and World.clear(m.x,m.y,m.r))
    m=start('dragon',rowOf('dragon','stoop'),3,true) wait(1.4) h.hp=.5 G.hurt(h,99,nil,{pure=true}) check('the hero falls below it',h.shade) wait(12) check('and it lands',not m.air and not m.hop and not m.deed) G.revive(1) h=G.hero
  end
  -- The phases of a dragon: each one begins once, with a roar and its own deeds, and the deeds of the last one stay away.
  do
    field() h.max,h.hp=1e6,1e6
    local m=G.spawn('dragon',FX+3,FY,{spawner={k='dragon',lord=true,alive=1,t=1}}) m.target,m.alert,m.met,m.cool,m.ability=h,1e9,true,1e9,1e9
    local n,order,last={0,0,0},{},nil G.on('phase',function(q,k) if q==m then n[k]=n[k]+1 end end)
    local function fight(seconds) wait(seconds,function() h.hp=h.max if m.deed and m.deed~=last then last=m.deed order[#order+1]=last.row.id end end) end
    fight(1) check('the first phase',m.phase==1 and #order==0 and m.boss)
    G.startDeed(m,rowOf('dragon','breath'),h,3) last=m.deed wait(.3)
    m.hp=m.max*.6 G.log={} wait(.05) check('the second phase breaks off a deed',m.phase==2 and not m.deed and m.poseId=='roar' and (#G.zones==0 or G.zones[1].out))
    do local said for _,l in ipairs(G.log) do said=said or l[1]:find('wings',1,true) end check('a line for the second phase',said) end
    fight(12) check('the deeds that open it',order[1]=='gale' and order[2]=='stoop',table.concat(order,' ')) check('the same look',m.look==G.look('dragon'))
    order={} m.waits,m.ability,m.cool={},1e9,1e9 wait(8) order={} last=m.deed
    m.hp=m.max*.3 wait(.05) check('the last phase',m.phase==3 and m.look==G.look('dragon_hot'))
    fight(16) check('the deeds that open it',order[1]=='fireline' and order[2]=='rain',table.concat(order,' '))
    m.hp=m.max wait(.1) check('a phase begins once',m.phase==3 and n[1]==0 and n[2]==1 and n[3]==1)
    local seen={}
    for _=1,200 do for _,l in ipairs{1.2,3,6,9} do m.waits,m.ability,m.lastDeed,m.deed,m.turns,G.zones={},0,nil,nil,nil,{} G.wantDeed(m,h,l) if m.deed then seen[m.deed.row.id]=true G.stopDeed(m) end end end
    check('the deeds of the last phase',seen.inferno and seen.fireline and seen.rain and seen.firefall and seen.claw and seen.gale and not seen.breath and not seen.crash and not seen.stoop)
    m.hp=0 G.kill(m,h) check('the fire goes out',G.bodies[#G.bodies].look==G.look('dragon'))
    -- A phase that begins in the air waits for the ground.
    m=start('dragon',rowOf('dragon','stoop'),3,true) m.ability,m.cool=0,0 wait(1.5) m.phase,m.hp=2,m.max*.3 wait(.1) check('a new phase in the air',m.phase==3 and G.aloft(m) and m.deed.row.id=='stoop' and #m.turns==2)
    h.max,h.hp=1e6,1e6 last=m.deed order={} fight(12) check('its deeds come after the landing',order[1]=='fireline',table.concat(order,' '))
  end
  -- Each lord has phases. Each one begins with a line and with deeds of its own, in the order of the list.
  for id,c in pairs(fighters) do
    local most=c.phases and #c.phases+1 or 1
    if c.lord then check('phases of the lord '..id,most>1) end
    for i,v in ipairs(c.phases or {}) do check('the limit of a phase of '..id,v>0 and v<(c.phases[i-1] or 1)) end
    for n in pairs(c.phases and c.phases.words or {}) do check('a line for a phase of '..id,n>1 and n<=most) end
    for n,name in pairs(c.phases and c.phases.looks or {}) do check('a look for a phase of '..id,n>1 and n<=most and cast[name] and cast[name].model==cast[c.look].model) end
    for _,row in ipairs(c.deeds) do check('the phases of '..row.id..' of '..id,(row.phase or 1)<=most and (row.till or 1)<=most and (row.opens or 99)>=(row.phase or 1) and (row.opens or 1)<=most and (row.opens or 0)<=(row.till or 99)) end
    for n=2,most do
      local want={} for _,row in ipairs(c.deeds) do if row.opens==n then want[#want+1]=row.id end end
      check('phase '..n..' of '..id..' begins with a deed',#want>0)
      field() hour(c) h.max,h.hp=1e6,1e6
      local m=G.spawn(id,FX+2.4,FY) m.target,m.alert,m.met,m.phase,m.cool,m.ability,m.max=h,1e9,true,n-1,1e9,1e9,1e6
      m.hp,m.waits,G.log=m.max*(c.phases[n-1]-.01),{},{}
      for _,row in ipairs(c.deeds) do m.waits[row.id]=1e9 end
      local got,last={},nil
      wait(c.dragon and 26 or 14,function() h.hp,h.x,h.y=h.max,FX,FY m.hp=m.max*(c.phases[n-1]-.01) if m.deed and m.deed~=last then last=m.deed got[#got+1]=last.row.id end return #got>=#want end)
      check('the deeds that open phase '..n..' of '..id,table.concat(got,' ')==table.concat(want,' '),table.concat(got,' '))
      if c.lord then check('its line',c.phases.words[n] and G.log[1] and G.log[1][1]==c.phases.words[n]) end
    end
  end
  field()
  -- A creature that dies in the air over a wall falls beside it, so the hero can reach the body.
  do
    local m=start('gargoyle',rowOf('gargoyle','leap'),5) wait(1)
    check('a gargoyle in the air',m.deed.from and m.hop)
    m.x,m.y=home.x0+.5,home.y0+.5 G.kill(m,h)
    local b=G.bodies[#G.bodies]
    check('its body falls on free ground',World.clear(b.x,b.y,.3) and (b.x-m.x)^2+(b.y-m.y)^2<2)
  end
  -- Water rises at a blow on the sea, but stones do not. Cracks do not stay in water.
  do
    local x,y
    for v=30,D.LAND-30,5 do for u=30,D.W-30,5 do local ok=not x for b=-3,3 do for a=-3,3 do ok=ok and World.free(u+a,v+b,true) end end if ok then x,y=u+.5,v+.5 end end end
    field(x,y) h.boat=true
    local function blow(kind) local q=G.mark('circle',x,y,{r=2,time=.6,kind=kind}) local all=q.count wait(.7) local rose=#q.shapes wait(.2) return rose,all,q.count end
    local rose,all,left=blow('water') check('a splash on the sea',rose>3 and left==all)
    rose,all,left=blow('slam') check('no stones on the sea',rose==0 and all>9 and left==0)
    h.boat=nil
  end
  -- A charge stops at a wall, and the creature is stunned. It never ends in a wall.
  do
    local found=0
    for _,b in ipairs(P.buildings) do
      local y=floor((b.y0+b.y1)/2)+.5
      local ok=b.x0>30
      for k=1,8 do ok=ok and World.clear(b.x0-k+.5,y,.4) end
      if ok and World.def(World.at(b.x0+.5,y)) and World.def(World.at(b.x0+.5,y)).solid then
        found=found+1
        for _,id in ipairs{'war_boar','ram','the_stag','ox'} do
          field(b.x0-1.6,y) local m=calm(id,b.x0-5,y) G.startDeed(m,rowOf(id,'charge'),h,3.4)
          local mark=m.deed.marks[1]
          wait(.5) h.x,h.y=b.x0-4,y+3 World.move(h,0,0,.26)
          local most,trace=0,false wait(1.6,function() most=math.max(most,m.stun or 0) trace=trace or G.traces[#G.traces]==mark end)
          check('a wall stops the charge of '..id,most>1.45 and most<=1.5 and not m.deed and m.x>b.x0-2.5 and World.clear(m.x,m.y,m.r) and #G.zones==0 and mark.r<8,('%.2f %.2f'):format(most,m.x-b.x0))
          check('its line leaves a trace',trace)
        end
        if found>=3 then break end
      end
    end
    check('walls for a charge',found>0)
    -- A mark that follows its target stops at the corner of a house, so a leap never goes through a wall.
    found=0
    for _,b in ipairs(P.buildings) do
      local x,y,v=b.x0-1.5,b.y0+1,b.y1+1.7
      local ok=World.clear(x,y,.4) and World.sight(x,y,b.x0-1,v) and not World.sight(x,y,b.x0+2.5,v)
      for k=-2,5 do ok=ok and World.clear(b.x0+k/2,v,.3) end
      if ok and found<3 then
        found=found+1
        field(b.x0-1,v) local m=calm('wolf',x,y) m.x,m.y=x,y G.startDeed(m,rowOf('wolf','pounce'),h,3)
        h.x=b.x0+2.5 wait(.45) check('no leap through a wall',G.zones[1].x>b.x0-.9 and World.sight(x,y,G.zones[1].x,G.zones[1].y))
      end
    end
    check('corners for a leap',found>0)
    field() local m=calm('war_boar',FX-5,FY) G.startDeed(m,rowOf('war_boar','charge'),h,5) wait(2) check('no stun on free ground',(m.stun or 0)==0 and m.x>FX+1 and hits==1)
  end
  -- The marks of a dead creature go out, but a rock in the air still lands. A stun breaks off a deed.
  do
    local m=start('ogre',rowOf('ogre','slam'),1.5) wait(.5) G.kill(m,h) wait(1.2) check('no blow after the death',hits==0 and #G.zones==0)
    m=start('ogre',rowOf('ogre','rock'),5) wait(.9) m.max,m.hp=100,1 G.kill(m,h) wait(.4) check('a rock in the air lands',hits==1)
    m=start('ogre',rowOf('ogre','rock'),5) wait(.2) G.kill(m,h) wait(1.4) check('no rock without a throw',hits==0)
    m=start('ogre',rowOf('ogre','slam'),1.5) wait(.4) m.stun=.3 wait(1.2) check('a stun breaks off a deed',hits==0 and #G.zones==0 and not m.deed)
    m=start('widow_wind',rowOf('widow_wind','drift'),5) local alpha=m.alpha wait(1.2) check('a shade fades',m.alpha~=alpha) m.stun=.3 wait(.6) check('it comes back after a stun',m.alpha==alpha)
    m=start('widow_wind',rowOf('widow_wind','drift'),5) alpha=m.alpha wait(1.1) G.kill(m,h) check('the body of a shade is visible',m.alpha==alpha and G.bodies[#G.bodies].alpha==alpha)
    m=start('dragon',rowOf('dragon','breath'),4) wait(.6) h.hp=.5 G.hurt(h,99,nil,{pure=true}) wait(2) check('the death of the hero ends a deed',h.shade) G.revive(1) h=G.hero
  end
  -- Shots, calls and help.
  do
    local m=start('daemon',rowOf('daemon','fan'),5) wait(.62) check('a fan of bolts',#G.shots==3 and G.shots[1].dx~=G.shots[2].dx) wait(1) check('its middle bolt hits',hits>=1)
    m=start('dire_wolf',rowOf('dire_wolf','howl'),5) wait(1) local near=99 for _,q in ipairs(G.mobs) do if q.caller==m then near=math.min(near,G.dist(q,m)) end end check('a pack comes from a distance',#G.mobs==3 and near>4)
    m=start('lich',rowOf('lich','raise'),5) G.bodies[1]={x=m.x+1,y=m.y,z=0,look=m.look,t=99,items={}} wait(1) check('a body rises',#G.bodies==0 and G.mobs[2].mob=='skeleton')
    m=start('orc_shaman',rowOf('orc_shaman','mend'),5) local q=calm('orc',m.x+1,m.y) q.hp=5 wait(.8) check('a shaman heals',q.hp>15)
  end
  -- A creature that a lord calls in a small house appears on the same side of the wall.
  do
    local house,seen,all=P.buildings[2],0,0
    local x,y=G.place((house.x0+house.x1)/2,(house.y0+house.y1)/2)
    for _=1,20 do
      field(x,y) local m=calm('widow_wind',x,y) G.startDeed(m,rowOf('widow_wind','call'),h,1) wait(.95)
      for _,q in ipairs(G.mobs) do if q.caller==m then all=all+1 if World.sight(m.x,m.y,q.x,q.y) then seen=seen+1 end end end
    end
    check('a call stays on the same side of a wall',all==40 and seen==40,seen..' of '..all)
  end
  -- Friends leave the mark of a foe with a chance of 70 percent, and they do not leave the mark of a friend.
  do
    local left,all=0,0
    for _=1,25 do
      field()
      local foe=calm('ogre',FX,FY) foe.target=nil
      for i=1,12 do local m=calm('wolf',FX+math.cos(i)*1.4,FY+math.sin(i)*1.4) m.side,m.def=i%2==0 and 'ally' or m.side,m.def m.pet=i%2==1 or nil if m.pet then m.side='ally' end m.target,m.ai,m.angry=nil,1e9,nil m.max,m.hp=9999,9999 end
      G.startDeed(foe,rowOf('ogre','slam'),{x=FX+1,y=FY,r=.26},1)
      local mark=G.zones[1] wait(mark.time-.02)
      for _,m in ipairs(G.mobs) do if m~=foe then all=all+1 if not G.inMark(mark,m.x,m.y) then left=left+1 end end end
    end
    check('friends heed a mark',all==300 and left/all>.57 and left/all<.83,left/all)
    field() local m=calm('wolf',FX+1,FY) m.pet,m.side,m.target=true,'ally',nil G.mark('circle',FX,FY,{r=2,time=1,dmg=9,source=h}) wait(.9) check('no fear of a friend',G.inMark(G.zones[1],m.x,m.y) and m.hp==m.max)
    -- A pet uses its deeds too, and they do not hurt the hero.
    field() local bear,orc=calm('bear',FX+1,FY),calm('orc',FX+2,FY) bear.pet,bear.fighter,bear.side,bear.angry=true,true,'ally',nil orc.max,orc.hp=5000,5000 G.startDeed(bear,rowOf('bear','maul'),orc,1) check('the mark of a pet is a friendly one',G.zones[1].mine) wait(1.4) check('the deed of a pet',hits==0 and orc.hp<5000)
  end
  -- A journey ends the deed of a pet, and the mark of a runner that is gone goes out.
  do
    local m=start('wolf',rowOf('wolf','pounce'),2.5) m.pet,m.fighter,m.side={},true,'ally' wait(.6)
    check('a pet in the air',m.deed and m.deed.from) G.travel(P.towns[1].x,P.towns[1].y+4,true) clean() G.mobs[1]=m wait(1) check('the deed of a pet ends with a journey',not m.deed and not m.hop and G.dist(m,h)<4)
    start('boar',rowOf('boar','charge'),3) wait(.5) G.mobs={} wait(7) check('no mark without its runner',#G.zones==0)
  end
  -- A shopkeeper who leaves a mark goes back to the counter.
  do
    field()
    local m=calm('orc',FX+5,FY) m.npc,m.side,m.hx,m.hy,m.ai,m.target={role='smith',look='smith'},'ally',FX+5,FY,0,nil m.think=1e9
    G.shove(m,1,0,1.5) wait(.5) local far=G.dist(m,{x=m.hx,y=m.hy}) for _=1,12 do m.target=nil wait(1) end
    check('a person goes back to a post',far>1 and G.dist(m,{x=m.hx,y=m.hy})<.8,far)
  end
  -- The hint about marks stays in the save.
  do field() h.warned=true local s=M.parse(M.pack()) check('the hint in the save',s.hero.warned) h.warned=nil end
  -- A fight of 30 seconds with each creature, in steps of 1/30 second. Small prey does not fight the hero, so it fights an orc as a pet.
  -- The deeds come by chance, so a fight goes on for up to 160 seconds when a creature has used fewer of them.
  -- A creature with dark in its row does not fight in the sun, so its fight is at night.
  for id,c in pairs(fighters) do
    field() if c.dark then G.clock=floor(G.clock/G.DAY)*G.DAY+22*60 end
    local m=G.spawn(id,FX+4,FY,{target=h,alert=1e9})
    if m.side=='prey' or m.side=='calm' or m.side=='ally' then m.angry=h end m.max,m.hp=1e6,1e6
    local foe
    if m.side=='prey' and (c.size or 2)<3 then m.pet,m.fighter,m.side,m.angry={},true,'ally',nil foe=calm('orc',FX+2,FY) foe.max,foe.hp=1e6,1e6 end
    local least=foe and 1 or 3
    local n,first,last,sound,go=0,0,nil,true,true
    for i=1,30*160 do
      -- The hero walks and stops by chance. In a fixed rhythm, a slow cow can arrive at a wrong moment each time and use no deed.
      if math.random()<1/90 then go=not go end
      h.hp,h.poison=h.max,nil
      local t=i/30
      local dx,dy=math.cos(t*.7),math.sin(t*.7)
      G.update(1/30,go and (dx-dy)*16 or 0,go and (dx+dy)*8 or 0)
      if (h.x-FX)^2+(h.y-FY)^2>64 then h.x,h.y=FX,FY end
      -- A creature of the dark runs from the daylight and can lose the hero. Then it comes back to the field.
      if not foe and not m.target and G.dist(m,h)>14 then m.x,m.y,m.target=FX+4,FY,h end
      if m.deed and m.deed~=last then last,n=m.deed,n+1 end
      if #G.mobs>4 then table.remove(G.mobs) end
      sound=sound and m.x==m.x and World.free(m.x,m.y) and #G.zones<40
      if i<=30*30 then first=n elseif n>=least then break end
    end
    check('a sound fight with '..id,sound)
    check('the deeds of '..id..' in a fight',n>=least and first<=17,n)
  end
  G.hurt=hurt
  new() strong() clean()
end
