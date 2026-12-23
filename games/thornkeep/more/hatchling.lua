-- The young dragon of the hero: the egg, the hatchling, the youngling and the grown mount.
-- Each size keeps the colours and the sign on the forehead.
local P={}
local kinds={
  fire={c=0xd8502c,belly=0xffd070,wing=0xffa040,arm=0xb83c28,back=0xf8cc70,bone=0xf6e6c4,eye=0xffc53a,fire=0xf2741c,frill=0xf6a23e,sign=0xffe07a,mark='flame',
    shell=0xfab878,shell2=0xe07a42,gap=0x5e1e12,glow=0xffe27a},
  frost={c=0x64a8e6,belly=0xfff4e2,wing=0x94dcff,arm=0x4682c4,back=0xf2faff,bone=0xf8fcff,eye=0x86f6ff,fire=0x7ad4f8,core=0xf2fdff,frill=0xa8e4ff,sign=0xffffff,mark='star',
    shell=0xdcf0fc,shell2=0x92c2ee,gap=0x2c5688,glow=0x5ce8ff},
  storm={c=0x6a5ab0,belly=0xf4dca4,wing=0x9a8ae0,arm=0x54469a,back=0xffe27a,bone=0xffeaa8,eye=0xffe95a,fire=0x9a8af8,core=0xfdf8d0,frill=0xb4a4f0,sign=0xffe95a,mark='bolt',
    shell=0xd6c8fa,shell2=0xa892e2,gap=0x2c2056,glow=0xfff06a},
  bog={c=0x6aa23c,belly=0xeee4a0,wing=0xa8cc50,arm=0x54822e,back=0xe0c060,bone=0xe6d6a0,eye=0xffb84a,fire=0x8ad03a,core=0xeefaa0,frill=0xc0d860,sign=0xf4f0b0,mark='clover',
    shell=0xb8c464,shell2=0x86963e,gap=0x363f18,glow=0xf2ff8a},
}
P.kinds={'fire','frost','storm','bog'}
-- The cloth of the saddle and its trim.
local saddles={fire={0x24545e,0xf0c65a},frost={0x7c2c4a,0xf4e0b0},storm={0x8a3a2c,0xffe9a0},bog={0x6a3a24,0xf0d890}}

function P.models(M,kit)
  local young=require 'more.hatchling_young'(M,kit)
  require 'more.hatchling_egg'(M,kit,young)
  require 'more.hatchling_mount'(M,kit,young)
end
function P.cast(add,C)
  -- The egg that the hero finds has no kind. The way of the warmth decides it.
  add('dragon_egg','dragon_egg',{shell=0xc6bca8,shell2=0x9a8f7c,gap=0x4a4238,glow=0xfff0c0},36,32)
  for _,name in ipairs(P.kinds) do
    local function o(t) for k,v in pairs(kinds[name]) do t[k]=v end return t end
    add('dragon_egg_'..name,'dragon_egg',o{},36,32)
    add('hatchling_'..name,'hatchling',o{age=0},32,30)
    add('youngling_'..name,'hatchling',o{age=1},52,42)
    local grown=o{horns='back',horn=1.12,crest='spikes',ridge=1.05,tailEnd='none',neck=1.05,head=1.04,span=1.05,girth=.97,k=1.24}
    add('dragon_mount_'..name,'dragon_mount',grown,84,72)
    local q=o{model='dragon_mount',saddle=saddles[name][1],trim=saddles[name][2]}
    for k,v in pairs(grown) do q[k]=v end
    C.mounts['dragon_mount_'..name]=q
  end
end
-- Cycles of the slow clock in one second. A small animal breathes fast.
function P.motion(T) T.clocks.hatchling,T.clocks.dragon_egg,T.clocks.dragon_mount=.8,.8,.8 end
return P
