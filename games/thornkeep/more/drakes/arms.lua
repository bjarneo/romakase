-- The shapes of the First Tooth and the Elder Bow, and the colours of the scales. arms.lua and plates.lua explain the pens.
return function(M,kit)
  local Arms,Plates=kit and kit.Arms or require 'arms',require 'plates'
  local ivory,old,black,ember,bronze=0xf6ecd2,0xb89a6c,0x2a2028,0xff8a2e,0xc89a44
  if Arms and Arms.weapon then
    -- A tooth as long as a forearm. A band of bronze holds it on the shaft, and a drop of old fire sleeps at its root.
    Arms.weapon('first_tooth','spear',25,{15,0,24,0},function(p)
      local s=p.s
      p.rod(-9.4,12,.86,.96,black) for i=0,3 do p.ring(-6.6+i*4.1,1.18,.5,i%2==0 and bronze or 0x6a4a3a) end
      p.rod(-9.4,-12.2,1.1,.12,bronze) p.ring(-9,1.35,.7,bronze)
      p.ring(11.4,1.7,.9,bronze) p.ring(13,1.95,.7,old)
      p.bar(12.4,0,16.4,.5,2.15,2,ivory) p.bar(16.4,.5,20.6,.5,2,1.3,ivory) p.bar(20.6,.5,25.2,-.7,1.3,.1,0xfffcf0)
      p.bar(14.4,-1.5,20.4,-.8,.5,.26,old) p.bar(15.4,1.7,20.6,1.4,.3,.14,0xffffff)
      -- Two broken points of the jaw guard the hand of a foe that runs into it.
      for k=-1,1,2 do p.bar(12.6,k*1.4,14.8,k*4.4,1.15,.1,old) end
      p.ball(s,13.2,1.5,0,1.05,ember,true)
    end,{low=9.6,fat=1.5})
    -- Two halves of one horn meet in a grip of dark hide.
    Arms.weapon('elder_bow','bow',13.4,{2.6,-10,2.6,10},function(p)
      local s=p.s
      local horn,tip,gold=0x4a3a44,0xe8d8b0,0xe0b050
      p.bar(2.4,-2.1,2.4,2.1,1.65,1.65,0x6a2a26) for k=-1,1,2 do
        p.bar(2.5,k*2,4,k*5.4,1.75,1.55,horn) p.bar(4,k*5.4,2.4,k*9.2,1.55,1.05,0x6a5660) p.bar(2.4,k*9.2,-1.6,k*12.4,1.05,.6,tip) p.bar(-1.6,k*12.4,.2,k*14.6,.6,.1,0xfff8e4)
        -- The rings of the horn, one for each hundred years.
        for i=0,3 do p.bar(3+(i==1 and .7 or i==2 and .6 or 0),k*(3+i*1.5),5-(i==3 and .8 or 0),k*(3.2+i*1.5),.42,.3,i%2==0 and gold or old) end
        p.bar(4.4,k*5.4,7.4,k*6.8,.7,.1,tip)
      end
      p.ball(s,3.8,0,0,1.15,ember,true)
    end,{deep=2,string=12.2,glow=true})
  end
  local base,head=Plates.forms.body.drakescale,Plates.forms.head.dragon
  local shield=Arms.shields.drake_shield
  for i,q in ipairs(require('more.drakes.rows').sets) do if i>1 then
    local mix=Arms.mix or function(a,b,k) local r=0 for s=16,0,-8 do local u,v=math.floor(a/2^s)%256,math.floor(b/2^s)%256 r=r+math.floor(u+(v-u)*k)*2^s end return r end
    local cloth=mix(q.c,0x16101c,.52)
    Plates.form('body',q.id,base.draw,{c=q.c,e=q.e,f=base.f,u=mix(q.c,0x16101c,.7),shirt=cloth,sleeve=cloth,legs=mix(q.c,0x16101c,.66),boots=mix(q.c,0x16101c,.66),glove=cloth})
    Plates.form('head',q.id,head.draw,{c=q.c,e=q.e,f=head.f})
    Arms.shield(q.id..'_shield',q.shield,shield.draw,{})
  end end
end
