-- Armour: the forms, their size, their icons, and what a full set does. The items of the test have the names of the forms.
return function(kit)
  local X,check,shapes,sound,rest=kit.X,kit.check,kit.shapes,kit.sound,kit.rest
  local models,cast,motion,hero,rig=require 'models',require 'cast',require 'motion',require 'hero',require 'rig'
  local plates=require 'plates'
  local icons=require('atlas').data
  local names={body='leather studded ringmail chainmail plate fluted warden dusk bale rime bone drakescale leafsteel firstfire wyrmscale frostscale bogscale squallscale',
    head='helm great visored winged horned warden dusk bale rime bone dragon leafsteel firstfire wyrmscale frostscale bogscale squallscale',
    hands='iron fluted warden dusk bale rime bone leafsteel firstfire wyrmscale plain soft',barding='steel warden dusk bale rime bone leafsteel firstfire wyrmscale'}
  names.shins,names.feet=names.hands,names.hands
  local slots={body='body',head='head',hands='hands',shins='legs',feet='feet',barding='steed'}
  -- One rider has 340 shapes at most. A mount has 111, a weapon for one hand and a shield 71, and a cloak 54. The rest is for the hero and his armour.
  -- A back that no cloak hides has 14 shapes more.
  local most,back={body=47,head=18,hands=10,shins=16,feet=16,barding=40},14
  local added={}
  local function trial(part,form)
    local id='trial_'..part..'_'..form
    X.items[id]=X.items[id] or {id=id,name=id,kind='armor',slot=slots[part],form=form,ar=1,value=1,weight=1} added[id]=true
    return {id=id,n=1}
  end
  local function look(h,mount) return models.look('human',hero.options(h,mount)) end
  local function person(gear) return {hero=true,style={skin=1,cut=1,hair=1,shirt=1},gear=gear or {}} end
  local bare=look(person())
  -- One number for a picture. Two figures can have the same number of shapes, but not the same number for their picture.
  local function mark(look) local sum=0 for k=0,models.trace(look,0,rest(),shapes,0)-1 do sum=sum*1.01+shapes[k].ax*3+shapes[k].ay+shapes[k].r end return sum end
  -- An icon for the lists and one for the pack. Each one fills its size.
  local function icon(name)
    for _,size in ipairs{32,48} do
      local w,h=icons:match('@i_'..name..(size>32 and '_big' or '')..' %d+ %d+ (%d+) (%d+) ')
      local side=w and math.max(tonumber(w),tonumber(h))
      check('icon of '..name,side and side<=size and side>=size-4,side)
    end
  end
  for part,list in pairs(names) do
    local n=0
    for form in list:gmatch('%S+') do
      n=n+1
      check('the form '..form..' of the part '..part,plates.forms[part][form])
      local it=trial(part,form)
      local a,b=hero.form(it) check('the form of an item '..form,a==part and b==form)
      -- The piece on the ground has the shapes of the form, and some for the cloth or the hand inside it.
      local thing=hero.lying(it)
      check('the shapes of '..part..' '..form,thing.count>0 and thing.count<=most[part]+(part=='body' and back or 12),thing.count)
      for a=0,7 do
        for fall=0,1 do local pose=rest() pose.fall=fall check('pose of '..part..' '..form..' on the ground',sound(thing,pose,a*math.pi/4)) end
        local x0,y0,x1,y1=rig.bounds()
        check('place of '..part..' '..form..' on the ground',x0>-32 and x1<32 and y0>-52 and y1<16,('%d %d %d %d'):format(x0,y0,x1,y1))
      end
      if part~='barding' then
        for _,cloak in ipairs{true,false} do
          local s=rig.record({build=function(s) local m=s.m m.w,m.arm,m.shin,m.human=.88,6.25,6.3,true plates.wear(s,s.o,{[part]=plates.forms[part][form]}) end},{[plates.option[part]]=form,cloak=cloak or nil})
          check('the number of shapes of '..part..' '..form,s.count>0 and s.count<=most[part]+(part=='body' and not cloak and back or 0),s.count)
        end
        local worn=look(person{[slots[part]]=it})
        check('the piece '..part..' '..form..' shows',mark(worn)~=mark(bare))
        for a=0,7 do check('pose with '..part..' '..form,sound(worn,rest(),a*math.pi/4)) end
      end
      -- Its picture in the pack.
      for _,size in ipairs{32,48} do
        local s,k=plates.picture(part,form,hero.alone(it),plates.scale(part,form,size),size+2,size+2)
        local full=0
        for i=0,s.w*s.h-1 do if s.px[i*4+3]>0 then full=full+1 end end
        check('picture of '..part..' '..form,k>0 and full>size*size*.15 and full<size*size,full)
      end
    end
    check('each form of the part '..part..' is in the test',n==#plates.order[part],n)
  end
  for _,name in ipairs{'leather','studded','mail','chain','plate','scale','fluted_plate','gauntlets','greaves','warboots','helm','great','dragonhelm','visored_helm','winged_helm','horned_helm','barding'} do icon(name) end
  -- A full set of four pieces has one name, a small effect that moves, and its own colours.
  local acts={{'rest'},{'walk',1.7},{'run',4.6},{'blow'},{'roll'}}
  for _,act in ipairs(bare.acts) do acts[#acts+1]={act,0,true} end
  local ran=0
  -- Each new figure starts its steps at another place, so a fixed order gives the same pictures in each run.
  local names={} for name in pairs(plates.sets) do names[#names+1]=name end table.sort(names)
  for _,name in ipairs(names) do local colour=plates.sets[name]
    local function set(n) local g={} for i,part in ipairs{'body','head','hands','shins','feet'} do if i<=n then g[slots[part]]=trial(part,name) end end return g end
    for _,word in ipairs{'plate','helm','gauntlets','greaves'} do icon(name..'_'..word) end
    local full,three=look(person(set(4))),look(person(set(3)))
    check('the effect of the set '..name,full.m.aura and full.fine and not three.m.aura)
    check('the shapes of the set '..name,full.shapes-(full.m.face or 0)<=100+back,full.shapes)
    -- The heaviest gear of the hero beside a set. A mount has 111 shapes at most, and one rider has 340.
    local heavy=person(set(5))
    for slot,id in pairs{weapon='runeblade',shield='kite',cloak='cloak'} do heavy.gear[slot]={id=id,mat='ember',n=1,marks={fire=9,might=1,wit=1}} end
    if not X.items.runeblade then heavy.gear.weapon.id='longsword' end
    check('the hero with all gear and the set '..name,look(heavy).shapes<=229,look(heavy).shapes)
    -- The effect moves with the slow clock, and each of its shapes stays near the body.
    local seen,pictures={},0
    for i=0,15 do
      local pose=rest() pose.time=i/16
      check('the effect of '..name..' stays near',sound(full,pose,0))
      local x0,y0,x1,y1=rig.bounds()
      check('the place of the effect of '..name,x0>-60 and x1<60 and y0>-130 and y1<40,('%d %d %d %d'):format(x0,y0,x1,y1))
      local sum=0
      for k=0,models.trace(full,0,pose,shapes,0)-1 do sum=sum*1.01+shapes[k].ax*3+shapes[k].ay end
      if not seen[sum] then seen[sum]=true pictures=pictures+1 end
    end
    check('the effect of '..name..' moves',pictures>=8,pictures)
    -- Every movement, on foot and on each mount.
    for mount=0,#X.mounts do
      local rider=look(person(set(5)),mount)
      for _,act in ipairs(acts) do if not act[3] or rider.acts[act[1]] then
        local e={x=0,y=0,z=0,fx=1,fy=0,cool=0,hero=true,def={time=1.2}}
        for i=1,24 do
          e.x=e.x+(act[2] or 0)/12
          if act[3] then e.poseId,e.poseT,e.poseAt,e.pose=act[1],1,.5,1-i/24 elseif act[1]=='blow' then e.swingT,e.swingAt=1.1,1.1*motion.contact*(1-i/24) elseif act[1]=='roll' then e.rollT,e.roll,e.rollX,e.rollY=.26,.26*(1-i/24),1,0 end
          local a=motion.update(e,rider,i/12)
          -- A movement can add the shapes that all people share, such as an open mouth. A picture of the hero stays far below the page.
          if i%6==0 then for side=0,7 do
            local n=models.trace(rider,side*math.pi/4,a.pose,shapes,0)
            local x0,y0,x1,y1=rig.bounds()
            ran=ran+1
            check(('%s in the movement %s on mount %d'):format(name,act[1],mount),n>0 and n<=rider.shapes+rider.spare.count and x1-x0>16 and x1-x0<300 and y1-y0>20 and y1-y0<300,('%d shapes, %.0f by %.0f'):format(n,x1-x0,y1-y0))
          end end
        end
      end end
    end
    -- The same forms fit a body of another size, such as the one of a lord.
    local wide=models.look('human',{skin=0xb06a4a,shirt=0x5a4a4e,wide=1.5,arm=1.7,k=1.36,armor=name,helm=name,hands=name,shins=name,feet=name,weapon='hammer',shape='slagheart',metal=0xff8a3a})
    for a=0,7 do check('a wide body with '..name,sound(wide,rest(),a*math.pi/4)) end
    check('colours of the set '..name,colour.c)
  end
  check('many pictures of the sets',ran>10000,ran)
  -- Each worn piece shows. The body draws its own simple hands and legs only without a piece for them.
  local steel=look(person{body=trial('body','plate')})
  local both=look(person{body=trial('body','plate'),hands=trial('hands','bale'),legs=trial('shins','rime')})
  check('gauntlets and greaves over a plate',both.o.hands=='bale' and both.o.shins=='rime' and plates.suit(both.o).hands.name=='bale' and plates.suit(steel.o).hands.name=='plain')
  check('gloves of another file',plates.suit{armor='plate',hands='softgloves'}.hands==nil and plates.suit{armor='plate',shins='kilt'}.shins==nil)
  check('no armour',next(plates.suit{})==nil)
  -- A robe hides the greaves of a person on foot. A rider has no long robe, so they show.
  local robe={id='robe',n=1}
  local under,plain=person{body=robe,legs=trial('shins','bale'),feet=trial('feet','iron')},person{body=robe,feet=trial('feet','iron')}
  check('greaves below a robe',look(under).shapes==look(plain).shapes and plates.suit(look(under).o).feet and look(under,1).shapes>look(plain,1).shapes)
  -- The metal gives the colour of a plain piece. A set has its own colours. A dye changes both, and a guise changes the form.
  local function options(id,o) local it=trial('body',id) for k,v in pairs(o or {}) do it[k]=v end return hero.options(person{body=it}) end
  local old=X.dyes
  X.dyes={trial_red={name='Red',c=0xff0000}}
  check('the metal of a plate',options('plate',{mat='copper'}).armorc~=options('plate',{mat='silver'}).armorc)
  check('the colours of a set',options('warden',{mat='copper'}).armorc==nil)
  check('a dye on armour',options('plate',{dye='trial_red'}).armorc~=options('plate').armorc and options('warden',{dye='trial_red'}).armorc)
  check('a dye that nobody knows',options('plate',{dye='nothing'}).armorc==options('plate').armorc)
  local function field(dye) return hero.options(person{shield={id='kite',n=1,dye=dye}}).shield end
  check('a dye on a shield and on a cloak',field('trial_red')==0xff0000 and field()~=0xff0000 and hero.options(person{cloak={id='cloak',n=1,dye='trial_red'}}).cloak==0xff0000)
  trial('body','bone') trial('head','bone')
  check('a guise',options('plate',{guise='trial_body_bone'}).armor=='bone' and options('plate',{guise='trial_head_bone'}).armor=='plate' and options('plate',{guise='nothing'}).armor=='plate')
  X.dyes=old
  -- An item without an icon and with a form that nobody draws cannot stop the game.
  X.items.trial_odd={id='trial_odd',name='Odd',kind='armor',slot='body',form='nothing',ar=1,value=1,weight=1} added.trial_odd=true
  local odd={id='trial_odd',n=1}
  check('an unknown form',look(person{body=odd}).shapes>0 and not hero.form(odd) and not hero.lying(odd) and sound(look(person{body=odd}),rest(),1))
  -- The armour of a steed fits each beast that carries the hero, has few shapes, and takes the place of the saddle.
  for id,o in pairs(cast.mounts) do if (o.model or 'beast')=='beast' then
    local more={} for k,v in pairs(o) do more[k]=v end more.saddle,more.pack,more.reins,more.fur,more.ridge=nil,nil,nil,nil,nil
    local plain=models.look('beast',more).count
    for _,form in ipairs(plates.order.barding) do
      local it=trial('barding',form)
      local q=hero.barded(o,it)
      local steed=models.look('beast',q)
      check('the armour '..form..' of the '..id,steed.count-plain>20 and steed.count-plain<=40,steed.count-plain)
      check('one table for one armour',hero.barded(o,it)==q and q~=o)
      for a=0,7 do for step=0,3 do local pose=rest() pose.pace,pose.step=1,step/4 check('pose of the '..id..' in armour',sound(steed,pose,a*math.pi/4)) end end
    end
  end end
  check('no armour for a dragon',hero.barded({model='dragon'},trial('barding','steel')).barding==nil)
  local rider=person{steed=trial('barding','rime'),body=trial('body','rime')}
  check('the look of a rider',look(rider,1).mount.o.barding=='rime' and look(person(),1).mount.o.barding==nil)
  local horse={mob='horse'}
  rider.steed='horse'
  check('a steed with its armour',hero.led(rider,horse).o.barding=='rime' and hero.led(rider,horse)==hero.led(rider,horse) and not hero.led(person(),horse).o.barding)
  local coat=rider.gear.steed
  local cold=hero.led(rider,horse)
  rider.gear.steed={id=coat.id,n=1} check('the same armour keeps its look',hero.led(rider,horse)==cold)
  trial('barding','bale') rider.gear.steed={id=coat.id,n=1,guise='trial_barding_bale'} check('a guise on the armour of a steed',hero.led(rider,horse).o.barding=='bale')
  rider.gear.steed=coat check('the first armour again',hero.led(rider,horse).o.barding=='rime')
  rider.steed='white_bear' check('only the chosen steed wears armour',not hero.led(rider,horse).o.barding) rider.steed=nil
  -- The menu shows a rider on foot, and it does not record his look again.
  rider.mount,rider.dirty=1,true
  local up,foot=hero.look(rider),hero.look(rider,0)
  check('a rider on foot',up.mount and not foot.mount and hero.look(rider,0)==foot and hero.look(rider)==up)
  -- A pack adds a form with one call.
  plates.form('body','trial',function(p) p.on(p.CHEST) p.orb(0,0,0,4,4,4) p.pair(function(y) p.bar(0,y*4,0,0,y*7,3,1,.3,p.f) p.leaf(0,y*4,0,0,y*8,6,1,0,0) end) end,{shirt=0x202020})
  check('a form of a pack',look(person{body=trial('body','trial')}).shapes>0 and hero.lying(trial('body','trial')).count>0)
  -- A helm with the option open shows the face.
  local function cap(open) plates.form('head','trial',function(p) p.on(p.HEAD) p.orb(-.5,0,1.6,3.4,3.4,2.4) end,{open=open}) return look(person{head=trial('head','trial')}).shapes end
  check('an open helm',cap(true)>=cap(false)+3)
  for _,part in ipairs{'body','head'} do plates.forms[part].trial=nil plates.order[part][#plates.order[part]]=nil end
  for id in pairs(added) do X.items[id]=nil end
end
