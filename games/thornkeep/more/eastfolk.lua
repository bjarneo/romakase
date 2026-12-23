-- The creatures of the old tales from the bamboo land and the lantern isles. Each body plan has a file in the folder eastfolk.
local P={}

function P.models(M,kit)
  local help=require('more.eastfolk.kit')(kit)
  for _,name in ipairs{'jiangshi','oni','kappa','karakasa','ushi'} do require('more.eastfolk.'..name)(M,kit,help) end
end

function P.cast(add)
  add('jiangshi','jiangshi',{c=0x34466e,trim=0xb09a5c,skin=0x625f48,hand=0x7c795e,eye=0xe8ffa0,hat=0x2d2a3e,band=0x9a3a36})
  add('jiangshi_old','jiangshi',{c=0x5c2a36,trim=0xc9a24a,skin=0x6e5a40,hand=0x86745a,eye=0xffb84a,hair=0xc9c6bc,beard=0xd8d5ca,cuff=0xd8c89a,badge={0xc9a24a,0x2f5a5a},plume=0x3f8f7a,hat=0x3a2028,band=0xc9a24a,seed=11,k=1.12})
  add('oni_red','oni',{c=0xc83a2e,front=0xdc5a40,hair=0x3a2430,hair2=0x553242,horns=1,eye=0xffd83a,k=1.7},84,90)
  add('oni_blue','oni',{c=0x3a6ab0,front=0x5688c8,hair=0xb2481f,hair2=0xd06a30,horns=2,eye=0xffd83a,beard=true,strap=0x6a3f2c,gourd=0xd98a3a,k=1.7},84,90)
  add('kappa','kappa',{c=0x5f9a4a,k=.8})
  add('karakasa','karakasa',{c=0xb8452e,hem=0xe8dcc0,k=1.1})
  add('karakasa_friend','karakasa',{c=0x2f7f9c,hem=0xf4e4b8,cap=0x24506e,iris=0x4fa84a,strap=0xf0b030,knob=0xf2c84a,patch={0xf2b632,0xe8607a,0x7cc05a},seed=9,bend=.5,k=1.1})
  add('ushi_oni','ushi_oni',{c=0x4b3a5c,fur=0x7c4c46,muzzle=0xb08480,k=1.6},84,68)
end

function P.motion(T) T.clocks.jiangshi,T.clocks.oni,T.clocks.kappa,T.clocks.karakasa,T.clocks.ushi_oni=1,1.6,1.6,1.6,1.2 end
return P
