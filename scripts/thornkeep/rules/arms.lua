-- Weapons and shields: their size, their options and their icons.
return function(kit)
  local G,X,check,shapes,sound,rest,strong=kit.G,kit.X,kit.check,kit.shapes,kit.sound,kit.rest,kit.strong
  local models,cast,motion,hero,rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  -- h is the hero of the test. new starts a new game with another one.
  local h
  local function new(calling) h=kit.new(calling) return h end
  new() strong()
  local arms=require 'arms'
  local icons=require('atlas').data
  local function count(build,o) return rig.record({build=build},o).count end
  local function gear(id,o) h.gear={weapon=G.item(id,1,o)} h.venom=nil return hero.options(h) end
  -- The rules hold the reach of an item in tiles, and one tile has 22.6 pixels. These are the reach and the length that fit together
  -- for each style. An item with a longer reach needs a longer shape, and each shape stays within 4 pixels.
  local fits={sword={1.75,17.3},knife={1.5,8.6},mace={1.65,14.9},axe={1.65,15},double={1.85,15},hammer={1.8,15.5},spear={2.5,20.4},staff={1.9,15.7}}
  -- Lay a weapon along the picture and measure it without its flames and its mist.
  local function length(name)
    local look=rig.record({build=arms.arm},{weapon=arms.weapons[name].style,shape=name})
    rig.view(0,1)
    local n=rig.N+arms.TOOL*12
    for i=0,11 do n[i]=(i==0 or i==6) and 1 or i==9 and -1 or 0 end
    look.m.roll,look.m.flame,look.m.mist=nil
    for n=168,190 do rig.Z[n]=0 end
    local pose=rest() pose.hit=1
    arms.move(look,pose)
    rig.trace(look,shapes,0)
    local _,_,x=rig.bounds()
    return x
  end
  -- Each shape has an icon for the lists and one for the pack, and each fills its size.
  local function icon(name,size)
    local w,h=icons:match('@i_'..name..(size>32 and '_big' or '')..' %d+ %d+ (%d+) (%d+) ')
    local side=w and math.max(tonumber(w),tonumber(h))
    check('icon of '..name,side and side<=size and side>=size-4,side)
  end
  -- A pose that hides the weapon also hides its chain, its flames, its mist and its drops.
  for _,name in ipairs(arms.order) do
    local look=rig.record({build=arms.arm},{weapon=arms.weapons[name].style,shape=name,flame=true,mist=true,venom=true})
    rig.view(0,1)
    rig.Z[arms.TOOL],look.m.roll=0,nil
    arms.move(look,rest())
    check('no part of a hidden '..name,rig.trace(look,shapes,0)==0)
  end
  check('many shapes',#arms.order>=38 and #arms.shieldOrder>=13)
  local light={sword=true,knife=true,mace=true,axe=true}
  for _,name in ipairs(arms.order) do
    local row=arms.weapons[name]
    local style=row.style
    check('usual shape of '..name,arms.weapons[arms.usual[style]].style==style)
    local fit=fits[style]
    if fit then
      local far,item=length(name),X.items[name]
      check('length of '..name,math.abs(far-row.tip)<=1.7,far)
      if item and item.reach then check('reach of '..name,math.abs(far-fit[2]-(item.reach-fit[1])*22.6)<=4,far) end
    end
    local plain=count(arms.arm,{weapon=style,shape=name})
    check('shapes of '..name,plain>0 and plain<=28,plain)
    for _,o in ipairs{{flame=true},{mist=true},{venom=true},{flame=true,mist=true,venom=true}} do
      o.weapon,o.shape,o.runes=style,name,3
      local more=count(arms.arm,o)-plain
      check('effects of '..name,more>=0 and more<=9,more)
      -- A weapon for one hand and a shield have at most 55 shapes together. Then the hero on a horse stays below his limit in each gear.
      check('the weight of '..name,plain+more<=(light[style] and 32 or 37),plain+more)
    end
    icon(name,32) icon(name,48)
    for mount=0,1 do
      local look=models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon=style,shape=name,flame=true,mist=true,tip=fit and row.tip,mount=mount>0 and cast.horse.o or nil})
      for a=0,7 do
        check('pose with '..name,sound(look,rest(),a*math.pi/4))
        -- The turn between the flat side and the viewer. 0 shows only the edge.
        local n=rig.N+arms.TOOL*12
        local turn=math.deg(math.atan2(n[9],n[10]))%180
        check('flat side of '..name,style=='cross' or math.min(turn,180-turn)>=36,turn)
      end
      local pose=rest() pose.trail,pose.hit=1,1 check('blow with '..name,sound(look,pose,1))
      -- The point of a long weapon stays above the ground.
      if fit then
        for _,change in ipairs{{},{pace=1},{pace=1,run=1,step=.5},{low=1},{low=1,pace=.6,step=.25},{hit=1},{hit=.5,follow=.5},{follow=1}} do
          pose=rest() for k,v in pairs(change) do pose[k]=v end
          models.trace(look,0,pose,shapes,0)
          local n=rig.N+arms.TOOL*12
          local up=(n[8]*row.tip+n[11])*.5-(n[4]*row.tip+n[7])*math.cos(math.pi/6)
          check('the height of '..name,up>=0,up)
        end
      end
    end
  end
  for _,name in ipairs(arms.shieldOrder) do
    local n=count(arms.board,{board=name})
    check('shapes of '..name,n>0 and n<=20,n)
    icon(name,32) icon(name,48)
    check('pose with '..name,sound(models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,shield=0x24508a,board=name}),rest(),1))
    -- A torch has a flame in the place of the marks.
    if arms.shields[name].torch then check('a cold '..name,count(arms.board,{board=name,out=true})==n-3)
    else check('the marks of '..name,count(arms.board,{board=name,wards=2})==n+2 and count(arms.board,{board=name,wards=7})==n+3) end
  end
  -- The slow clock starts again at 4 and the stride at 1. A shape that moves by itself must not jump then.
  do
    local nodes={168,190}
    local function places(look,time,step)
      rig.view(0,1)
      for _,n in ipairs{arms.TOOL,arms.GUARD} do for i=0,11 do rig.N[n*12+i]=(i==0 or i==6) and 1 or i==9 and -1 or 0 end end
      local pose=rest() pose.time,pose.step,pose.pace=time,step,1
      arms.move(look,pose)
      local l={}
      for n=nodes[1],nodes[2] do l[#l+1]={rig.N[n*12+3],rig.N[n*12+7],rig.Z[n]} end
      return l
    end
    local function steady(name,look)
      look.m.roll=nil
      for n=nodes[1],nodes[2] do for i=0,11 do rig.N[n*12+i]=0 end rig.Z[n]=1 end
      local a=places(look,.31,.22)
      for _,q in ipairs{{4.31,.22},{.31,1.22}} do
        for _,p in ipairs(places(look,q[1],q[2])) do
          local near=99
          for _,o in ipairs(a) do near=math.min(near,math.abs(p[1]-o[1])+math.abs(p[2]-o[2])+math.abs(p[3]-o[3])) end
          check('no jump of '..name,near<.01,near)
        end
      end
    end
    for _,name in ipairs{'longsword','war_flail','widowkiss','greataxe','bow'} do
      for _,o in ipairs{{flame=true},{mist=true},{venom=true}} do o.weapon,o.shape=arms.weapons[name].style,name steady('the effects of '..name,rig.record({build=arms.arm},o)) end
    end
    for n=1,3 do steady(n..' lights on a shield',rig.record({build=arms.board},{board='kite',wards=n})) end
  end
  -- A polished face that turns away from the light keeps its colour. A plain face there is almost black.
  do
    local sculpt=require 'sculpt'
    local function tone(glow)
      -- The light comes from the upper left. This face looks to the lower right.
      local look=rig.record({build=function(s) rig.quad(s,{-13,7,13},{5,-14,13},{13,-7,-13},{-5,14,-13},0xc0783c,0,glow) end},{})
      rig.view(0,1)
      for i=0,11 do rig.N[i]=(i==0 or i==5 or i==10) and 1 or 0 end
      local n=rig.trace(look,shapes,0)
      local c=sculpt.new(64,64,32,32) sculpt.clear(c) sculpt.face(c,0) sculpt.paint(c,shapes,0,n)
      local most=0
      for i=0,64*64-1 do if c.px[i*4+3]>250 then most=math.max(most,c.px[i*4]) end end
      return most
    end
    local dark,sheen,bright=tone(),tone(rig.SHEEN),tone(true)
    check('the shades of polished metal',dark>0 and sheen>dark and bright>sheen,('%d %d %d'):format(dark,sheen,bright))
  end
  -- Each item names a shape of its own style. A strong creature can hold a great sword in one hand.
  for id,d in pairs(X.items) do
    if d.slot=='weapon' then local row=arms.weapons[d.shape or id] check('shape of '..id,row and row.style==d.style)
    elseif d.slot=='shield' then check('shape of '..id,arms.shields[d.shape or id]) end
  end
  -- The icon of a burning or a cold item has room for its flames and flakes.
  for id,d in pairs(X.items) do
    if d.slot=='weapon' or d.slot=='shield' then
      for _,mat in ipairs{'ember','frost'} do
        local o=hero.options({style={},gear={[d.slot]={id=id,n=1,mat=mat}}},nil,true)
        local name=d.slot=='shield' and arms.guard(o.board).name or arms.find(o.weapon,o.shape).name
        local s=arms.picture(d.slot,name,o,arms.scale(d.slot,name,32),52,52)
        local edge,full=0,0
        for i=0,51 do edge=math.max(edge,s.px[i*4+3],s.px[(i+51*52)*4+3],s.px[i*52*4+3],s.px[(i*52+51)*4+3]) end
        for i=0,52*52-1 do if s.px[i*4+3]>0 then full=full+1 end end
        check('icon of '..mat..' '..id,edge==0 and full>90,full)
      end
    end
  end
  for _,c in ipairs(cast) do
    local o=c.o
    if c.model=='human' and o.shape then check('weapon of '..c.name,o.weapon and arms.weapons[o.shape]) end
    if o.board then check('shield of '..c.name,arms.shields[o.board] and o.shield) end
    -- The streak of a creature has the length of its weapon.
    if c.model=='human' and o.tip then check('streak of '..c.name,models.look('human',o).o.tip==arms.find(o.weapon,o.shape).tip) end
    for _,as in ipairs(c.others or {}) do check('other look of '..c.name,cast[as] and cast[as].model==c.model and cast[as].w==c.w) end
  end
  -- The tools of people who work. A new kind of a pack shows a sword until the pack draws it.
  for _,name in ipairs{'pick','rod','torch'} do
    local look=models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon=name})
    check('the tool '..name,arms.find(name)==arms.weapons[name] and arms.find(name).name==name and count(arms.arm,{weapon=name})<=28 and sound(look,rest(),1))
    if name~='torch' then icon(name,32) icon(name,48) end
  end
  check('a new kind of weapon',arms.find('flail')==arms.weapons[arms.usual.sword] and models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon='flail'}).count>0)
  check('an unknown shape',arms.find('axe','nothing')==arms.weapons.axe and arms.guard('nothing')==arms.shields.round_shield and models.look('human',{weapon='sword',shape='nothing',shield=0x24508a,board='nothing',skin=0xf0c8a4,shirt=0x9a6a3c}).count>0)
  -- The metal, the marks and the venom change the look.
  new()
  local o=gear('longsword',{mat='iron'}) local plain=o.streak
  check('a plain blade',o.weapon=='sword' and o.shape=='longsword' and o.tip==arms.weapons.longsword.tip and o.runes==0 and not o.flame and not o.mist and not o.glow)
  o=gear('longsword',{mat='ember'}) check('ember burns',o.flame and o.glow and not o.mist and o.streak~=plain)
  o=gear('longsword',{mat='frost'}) check('frost is cold',o.mist and o.glow and not o.flame and o.streak~=plain)
  o=gear('longsword',{mat='iron',marks={fire=5,might=3}}) check('marks on a blade',o.flame and o.runes==2)
  o=gear('longsword',{mat='iron',marks={cold=1,might=1,wit=1,speed=1}}) check('at most three marks show',o.mist and o.runes==3)
  -- The streak of a thrust reaches ahead of the point at the contact. It has no size when the arm rests or pulls back.
  for _,id in ipairs{'spear','dagger'} do
    o=gear(id,{mat='iron'}) check('the streak of a thrust with '..id,o.tip==arms.weapons[id].tip and o.streak==plain)
    local look=models.look('human',o)
    local function reach(new,old,trail)
      local pose=rest()
      pose.trail,pose[new]=trail,1
      for j=0,8 do for k,name in ipairs{'wind','hit','follow'} do pose.past[j*3+k-1]=(name==new and 1-j/8 or 0)+(name==old and j/8 or 0) end end
      -- The thrust goes to the right of the picture, so the light changes the right side.
      check('pose of a thrust with '..id,sound(look,pose,math.pi*1.5))
      return select(3,rig.bounds())
    end
    local far=reach('hit','wind',1)-reach('hit','wind',0)
    check('a thrust with '..id..' shows',far>=5 and far<=18,far)
    check('a thrust with '..id..' ends',reach('hit','hit',1)==reach('hit','hit',0) and reach('follow','hit',1)==reach('follow','hit',0))
  end
  o=gear('bow',{mat='iron'}) check('a bow leaves no streak',not o.tip and not o.streak)
  -- The arrow lies on the string from the draw to the contact. Then the shot flies, and the bow is empty.
  for _,id in ipairs{'bow','crossbow'} do
    local look=models.look('human',gear(id,{mat='iron'}))
    local function parts(wind,hit,follow) local pose=rest() pose.wind,pose.hit,pose.follow=wind,hit,follow return models.trace(look,0,pose,shapes,0) end
    local empty=parts(0,1,0)
    check('the arrow of a '..id,parts(.6,0,0)==empty+2 and parts(.5,.5,0)==empty+2 and parts(.02,.98,0)==empty+2 and parts(0,.4,.6)==empty and parts(.1,0,0)==empty and parts(.05,.1,.2)==empty,empty)
  end
  X.items.trial={id='trial',name='Trial',slot='weapon',style='sword',shape='emberfang'}
  h.gear={weapon={id='trial',n=1,mat='iron'}} check('a blade with its own streak',hero.options(h).streak==arms.weapons.emberfang.streak)
  X.items.trial=nil
  o=gear('bow',{mat='iron'}) check('a bow is of wood',o.metal==arms.weapons.bow.stuff and o.quiver)
  h.gear={weapon=G.item('axe',1,{mat='iron'}),shield=G.item('kite',1,{mat='copper'})} h.venom=nil
  o=hero.options(h) check('the shield follows its metal',o.board=='kite' and o.shield and o.rim~=o.metal and o.wards==0)
  h.gear.shield.marks={might=2,wit=1} check('marks on a shield',hero.options(h).wards==2)
  h.dirty=true
  local dry=hero.look(h) check('the look stays',hero.look(h)==dry)
  h.venom=5 local wet=hero.look(h) check('venom shows',wet~=dry and wet.count>dry.count and hero.look(h)==wet)
  h.venom=0 check('venom ends',hero.look(h)==dry)
  h.venom=5 check('the look of a mount with venom',hero.ready(h,1) and not hero.ready(h,1)) h.venom=0
  -- A burning weapon and a cold one give light by night.
  local function light(mat) h.gear={weapon=G.item('axe',1,{mat=mat})} h.dirty=true return hero.look(h).light end
  check('light of a weapon',light('ember').fire and light('frost') and not light('frost').fire and not light('iron'))
  -- A dropped weapon or shield lies flat around its place and still burns. Armour and cloth have their own models, and other items show their icon.
  for id,d in pairs(X.items) do
    local arm=d.slot=='weapon' or d.slot=='shield'
    local look=hero.lying{id=id,n=1,mat='ember'}
    check('the model of '..id..' on the ground',(look~=nil)==(arm or hero.form{id=id}~=nil or hero.cloth{id=id}~=nil))
    if look and arm then
      check('the light of '..id..' on the ground',d.slot=='shield' or look.light.fire)
      for a=0,7 do
        local pose=rest() pose.fall=1
        check('pose of '..id..' on the ground',sound(look,pose,a*math.pi/4))
        local x0,y0,x1,y1=rig.bounds()
        check('place of '..id..' on the ground',math.abs(x0+x1)<=24 and math.abs(y0+y1)<=24 and y1-y0<=50,('%d %d %d %d'):format(x0,y0,x1,y1))
      end
    end
  end
  -- An arrow has a shaft and a head, and both show only while the hand draws the string.
  for _,id in ipairs{'bow','crossbow'} do
    local look=models.look('human',gear(id,{mat='iron'}))
    local pose=rest()
    local n=models.trace(look,1,pose,shapes,0)
    pose.wind=1
    check('the arrow of a '..id,models.trace(look,1,pose,shapes,0)==n+2)
  end
  -- An arrow in flight burns, freezes or drips like the bow of its source.
  local function arrow(id,o) h.gear={weapon=G.item(id,1,o)} h.dirty=true return hero.arrow{source=h} end
  h.venom=nil
  local shaft=arrow('bow',{mat='iron'})
  check('a plain arrow',not shaft.light and arrow('longbow',{mat='iron'})==shaft and arrow('crossbow',{mat='iron'})~=shaft)
  check('an arrow of fire and one of frost',arrow('bow',{mat='ember'}).light.fire and arrow('bow',{mat='iron',marks={fire=2}}).light.fire and arrow('bow',{mat='frost'}).m.mist)
  h.venom=3 check('an arrow with venom',arrow('bow',{mat='iron'}).m.drip) h.venom=nil
  check('the arrow of an orc',hero.arrow{source={look=G.look'orc_archer'}}==shaft and hero.arrow{source={look=G.look'orc_archer'},o={fire=2}}.light.fire)
  for _,name in ipairs{'wolf','horse'} do check('an arrow of a '..name,hero.arrow{source={look=G.look(name)}}==shaft) end
  for _,look in ipairs{shaft,hero.arrow(),arrow('crossbow',{mat='frost'})} do
    for a=0,7 do local pose=rest() pose.fall=1 check('pose of an arrow',sound(look,pose,a*math.pi/4)) end
  end
  h.dirty=true
  for _,name in ipairs{'ranger','orc_archer','skeleton_archer','brigand'} do
    local bare={} for k,v in pairs(cast[name].o) do bare[k]=v end bare.quiver=nil
    check('the quiver of '..name,G.look(name).count>=models.look('human',bare).count+10)
  end
  -- Flames need more pictures of the slow clock than a plain blade.
  local function pictures(mat)
    local e={x=9,y=9,fx=1,fy=0}
    h.gear={weapon=G.item('axe',1,{mat=mat})}
    local look=models.look('human',hero.options(h))
    local n,last=0
    for i=0,240 do local a=motion.update(e,look,i/60) if a.pose.time~=last then n,last=n+1,a.pose.time end end
    return n
  end
  check('the clock of a flame',pictures('ember')>=1.8*pictures('iron'))
  -- A strong creature leaves a streak in its blow, and an orc leaves none. Each picture of a streak has a key of its own.
  local function streaks(name)
    local e={x=9,y=9,fx=1,fy=0,def={time=1.4}}
    local look,keys,n,same=G.look(name),{},0,0
    motion.update(e,look,0)
    e.wind=e.def.time*motion.wind
    for i=1,90 do
      e.wind=e.wind and e.wind>1/60 and e.wind-1/60 or nil
      local a=motion.update(e,look,i/60)
      if a.pose.trail>0 then n=n+1 if keys[a.key] then same=same+1 end keys[a.key]=true check('streak of '..name,sound(look,a.pose,a.angle)) end
    end
    return n,same
  end
  for _,name in ipairs{'hollow_king','cinder_maul','white_pike','the_stag','daemon'} do local n,same=streaks(name) check('streak of '..name,n>=8 and same==0,n) end
  check('no streak of an orc',streaks('orc')==0)
  -- A pack adds a shape with one call. The table for its models holds the module.
  check('the arms in the kit of the packs',models.kit.Arms==arms)
  arms.weapon('trial_blade','sword',18,{3,0,14,0},function(p) p.leaf(.6,{2,1.5,14,1.2,18}) p.grip(-3,1,.8) p.ball(p.s,-3.6,0,0,1,p.f) end)
  arms.shield('trial_board',0x24508a,function(p) p.egg(p.s,0,0,0,1,6,6,p.p) end)
  check('a shape of a pack',models.look('human',{weapon='sword',shape='trial_blade',shield=0x24508a,board='trial_board',skin=0xf0c8a4,shirt=0x9a6a3c}).count>0)
  arms.weapons.trial_blade,arms.shields.trial_board=nil,nil
  arms.order[#arms.order]=nil arms.shieldOrder[#arms.shieldOrder]=nil
  local s,n=arms.picture('weapon','greataxe',{},1.5,64,64) local full=0
  for i=0,64*64-1 do if s.px[i*4+3]>0 then full=full+1 end end
  check('the picture of a weapon',n>0 and full>200 and full<2400,full)
end
