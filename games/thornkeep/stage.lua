-- Draw the figures. Each figure keeps its last picture in a cell of one page, and only a new pose draws the cell again.
-- The GPU gets one record for each shape and finds its surface in the pixel shader. The page then feeds the scene.
local ffi=require 'ffi'
local Rig,Models,Shapes=require 'rig',require 'models',require 'shapes'
local T={}
local g=love.graphics
local floor,ceil,max,min,pi=math.floor,math.ceil,math.max,math.min,math.pi
local TAU=2*pi
local PAGE,STEP=1024,16
local CELLS=PAGE/STEP
local TALL=2048             -- The height of the page. It has room for 3 large ships beside a crowd.
local ROWS=TALL/STEP
local MAXS=4096             -- The most shapes in one batch.
local TURNS=3               -- The buffers of each kind that take turns.
local turn=0
local MAXCELLS=255
T.PAGE,T.MAXCELLS=PAGE,MAXCELLS
T.most=1300                 -- The most shapes that show in one frame, apart from the hero and new figures.
T.budget=T.most
local SHARE=.6              -- A shape that the worker traces takes this part of the budget, because the main thread only sends it to the GPU.
T.stats={cells=0,shapes=0,pixels=0}

local solidCode=[[
varying highp vec4 A;
varying highp vec4 B;
varying highp vec4 C; // The place in the figure, the depth or the last matrix entry, and the number of the part.
varying highp vec4 T; // The colour from 0 to 255 and the kind.
varying highp vec4 W; // The side of a ship beside the figure: its way to the right and to the viewer, its distance and the height of its rail.
varying highp vec4 D; // The second colour of a cloth and its weave.
#ifdef VERTEX
attribute highp vec4 ShapeA;
attribute highp vec4 ShapeB;
attribute highp vec4 ShapeC;
attribute highp vec2 ShapeO;
attribute highp vec4 ShapeT;
vec4 position(mat4 m, vec4 v) {
  highp vec2 q=v.xy, p;
  highp vec4 a=ShapeA, b=ShapeB, c=ShapeC;
  T=floor(ShapeT*255.0+0.5);
  float kind=floor(T.a/32.0+0.01);
  // The place in the batch is a whole number. The part after the point holds the ship: the angle and the height in x, and the distance in y.
  highp vec2 o=floor(ShapeO), w=ShapeO-o;
  highp float i=floor(w.x*64.0), side=i*0.09817477;
  W=vec4(-sin(side),cos(side),w.y*512.0,(w.x*64.0-i)*128.0);
  A=a; B=b; C=vec4(0.0,0.0,0.0,c.x); D=vec4(0.0);
  if (kind<0.5) {
    // The box of a limb lies along the limb, so that few pixels miss it.
    highp vec2 d=b.xy-a.xy;
    highp float l=length(d);
    d=l>0.01 ? d/l : vec2(1.0,0.0);
    p=q.x<0.0 ? a.xy-d*(max(a.w,b.w-l)+0.7) : b.xy+d*(max(b.w,a.w-l)+0.7);
    p+=vec2(-d.y,d.x)*q.y*(max(a.w,b.w)+0.7);
  } else if (kind<1.5) {
    // Invert the matrix of the turned axes. The result describes the surface.
    highp vec3 s=vec3(b.z*c.y-b.w*b.w,b.y*b.w-b.x*c.y,b.x*b.w-b.y*b.z);
    highp float u=1.0/(a.w*s.x+b.x*s.y+b.y*s.z);
    A.w=s.x*u;
    B=vec4(s.y,s.z,a.w*c.y-b.y*b.y,b.x*b.y-a.w*b.w)*u;
    C.z=(a.w*b.z-b.x*b.x)*u;
    p=a.xy+q*(c.zw+0.7);
  } else if (kind<2.5) {
    p=q.y>0.0 ? b.xy : q.x<0.0 ? a.xy : a.zw;
    C.z=q.y>0.0 ? c.y : q.x<0.0 ? b.z : b.w;
    A=vec4(c.zw,sqrt(max(0.0,1.0-dot(c.zw,c.zw))),0.0);
  } else if (kind<3.5) {
    p=a.xy+a.zw*(q*0.5+0.5);
    C.z=b.x;
  } else if (kind<4.5) {
    p=q.y>0.0 ? b.xy : q.x<0.0 ? a.xy : a.zw;
    C.z=q.y>0.0 ? c.y : q.x<0.0 ? b.z : b.w;
  } else if (kind<5.5) {
    // A wave. A holds the place in units of the body, its size and the way of the waves. B holds the clock, the power and the place on the screen.
    highp vec2 e=a.zw*q;
    p=a.xy+e;
    A=vec4(dot(b.xy,e),dot(b.zw,e),c.yz);
    B=vec4(c.x,c.w,e);
  } else {
    // A panel of cloth. The upper left corner, the other ones follow the clock, and the depths in eighths of a pixel.
    // See the function deep in rig.lua for the numbers.
    highp vec2 z=floor(b.zw*32.0), w=(b.zw*32.0-z)*512.0;
    highp vec3 k=vec3(a.xy,z.x/8.0-256.0), l=vec3(a.zw,w.x-256.0), m=vec3(b.xy,z.y/8.0-256.0), j=vec3(c.zw,w.y-256.0);
    highp vec3 r=q.y<0.0 ? (q.x<0.0 ? k : l) : (q.x<0.0 ? j : m);
    highp vec3 n=cross(m-k,j-l), s=l-k+m-j;
    n/=max(0.001,length(n));
    highp float wide=length(s);
    s/=max(0.001,wide);
    // The normal of the outer side has a positive z. The panel is round, and its folds turn the light by B.w.
    highp float side=n.z<0.0 ? -1.0 : 1.0, id=floor(c.x), weave=(c.x-id)*131072.0, trim=c.y*131072.0;
    // The width and the length are in pixels of a figure with the normal size.
    highp float size=0.5/(1.0+floor(weave/16384.0));
    weave=mod(weave,16384.0);
    A=vec4(n*side+s*side*q.x*(mod(weave,2048.0)<512.0 ? 0.2 : 0.38),wide*size);
    B=vec4(q*0.5+0.5,length(j-k+m-l)*size,side*dot(s,vec3(-0.46,-0.62,0.64)));
    D=vec4(floor(trim/65536.0),mod(floor(trim/256.0),256.0),mod(trim,256.0),weave+(side<0.0 ? 16384.0 : 0.0));
    C.zw=vec2(r.z,id);
    p=r.xy;
  }
  C.xy=p;
  return m*vec4(p+o,0.0,1.0);
}
#endif
#ifdef PIXEL
// The level of the foam at a place, from 0 to 12. sculpt.lua has the same rule.
float wave(bool soft) {
  highp float l=length(A.xy), size=A.z, power=B.y;
  if (soft) return power*12.0*(1.0-l*l)+mod(floor(C.x)+floor(C.y),2.0)*0.5;
  highp float a=atan(A.y,A.x), d=(l-1.0)*size, t=B.x*1.5707963, n=floor(size*0.14+5.5);
  // One pixel on the screen is up to two pixels on the ground.
  highp float flat_=l*size/sqrt(dot(B.zw,B.zw)+0.01);
  highp float e=sin(a*n+t)*0.5+sin(a*(2.0*n+1.0)-t*2.0)*0.4+sin(a*2.0-t)*0.3;
  highp float w=(power*(3.6+2.8*e)-max(0.0,1.0-power)*2.4)*(0.5+0.5*flat_);
  float level=w<0.0 || d<-w-4.0 ? 0.0 : d<w-1.6*flat_ ? 12.0 : d<w ? 8.0 : d<w+3.0*flat_*power ? 4.0 : 0.0;
  for (int i=0; i<2; i++) {
    highp float j=float(i), f=fract(B.x*0.5+j*0.5);
    highp float q=d-4.0-(A.w-6.0)*f-1.6*sin(a*4.0+j*2.0);
    if (abs(q)<(1.0-0.5*f)*flat_ && sin(a*3.0+j*2.6+1.0)+0.7*sin(a*(n-1.0)-j*1.7+t)>1.5*f-0.7) level=max(level,(1.0-f)*10.0*min(1.0,power));
  }
  return level;
}
// Test if the ship hides a place of the figure. z is the depth of the place. sculpt.lua has the same rule.
bool behind(highp float z) {
  highp float d=W.z-W.x*C.x-W.y*(z*0.8660254+C.y*0.5), h=z*0.5-C.y*0.8660254;
  // The deck is lower than the rail. A rail of 2 hides only the foam.
  return W.w>3.0 && (d>0.0 ? h+d*0.5773503/W.y<W.w : h<W.w*0.62);
}
// Six shades of one colour. Shadows move toward violet and highlights move toward warm yellow.
vec3 tone(vec3 c, float k) {
  if (k<1.5) return c*0.1064+vec3(9.68,7.04,14.08);
  if (k<2.5) return c*0.3108+vec3(11.44,9.1,14.04);
  if (k<3.5) return c*0.6072+vec3(7.44,6.36,8.88);
  if (k<4.5) return c*0.8928+vec3(6.64,5.24,3.16);
  if (k<5.5) return c*1.0283+vec3(22.95,20.79,15.21);
  return c*0.8832+vec3(79.05,75.64,62.31);
}
// A number by chance for a place. A sine gives other places on each graphics chip, so this function has none.
highp float rnd(highp float x) { x=fract(x*0.1031); x*=x+33.33; return fract(x*(x+x)); }
void effect() {
  float kind=floor(T.a/32.0+0.01);
  bool glow=mod(T.a,32.0)>15.5;
  float fin=mod(T.a,4.0)+(mod(T.a,16.0)>7.5 ? 8.0 : 0.0); // The number of the finish. See R.finish in rig.lua.
  highp float z=C.z;
  vec3 n=A.xyz, dye=T.rgb;
  highp float low=99.0; // How far the hem of a cloth is away.
  float fold=0.0, dim=1.0;
  if (kind<0.5) {
    highp vec2 d=B.xy-A.xy, p=C.xy-A.xy;
    highp float l=dot(d,d);
    highp float t=l>0.0001 ? clamp(dot(p,d)/l,0.0,1.0) : (B.z>A.z ? 1.0 : 0.0);
    highp float r=mix(A.w,B.w,t);
    p-=d*t;
    highp float q=r*r-dot(p,p);
    if (q<0.0) discard;
    q=sqrt(q);
    z=mix(A.z,B.z,t)+q;
    n=vec3(p,q)/r;
  } else if (kind<1.5) {
    highp vec2 p=C.xy-A.xy;
    highp float b=B.y*p.x+B.w*p.y;
    highp float k=A.w*p.x*p.x+2.0*B.x*p.x*p.y+B.z*p.y*p.y-1.0;
    highp float q=b*b-C.z*k;
    if (q<0.0) discard;
    highp float t=(sqrt(q)-b)/C.z;
    z=A.z+t;
    n=normalize(vec3(A.w*p.x+B.x*p.y+B.y*t,B.x*p.x+B.z*p.y+B.w*t,B.y*p.x+B.w*p.y+C.z*t));
  } else if (kind>5.5) {
    // A panel of cloth. sculpt.lua has the same rules.
    highp float u=B.x, v=B.y, w=floor(D.w+0.5), id=C.w, y=v*B.z, far=1.0;
    bool inner=w>16383.5; if (inner) w-=16384.0;
    bool bright=w>8191.5; if (bright) w-=8192.0;
    if (w>4095.5) { w-=4096.0; far=0.3+0.7*v; }
    bool lined=w>2047.5; if (lined) w-=2048.0;
    highp float f=floor(w/512.0); w-=f*512.0;
    bool right=w>255.5; if (right) w-=256.0;
    bool left=w>127.5; if (left) w-=128.0;
    highp float edge=floor(w/16.0), t=w-edge*16.0, x, c=0.0, m=0.0;
    low=(1.0-v)*B.z;
    fold=sin(6.2831853*u*f)*far;
    // The lower edge: a hem, a torn end, a fringe, the tips of leaves or fur.
    if (edge>0.5) {
      if (edge<2.5 || edge>6.5) c=f>0.5 ? 0.7-0.7*cos(6.2831853*u*f) : 0.0;
      else if (edge<3.5) { x=u*5.0+id*0.37; c=(1.0+7.0*rnd(floor(x)+id))*abs(fract(x)-0.5)*2.0; }
      else if (edge<4.5) c=low<5.0 && fract(u*4.0)>0.55 ? 9.0 : 0.0;
      else if (edge<5.5) c=28.0*(u-0.5)*(u-0.5);
      else c=2.4*rnd(floor(u*8.0)+id);
      // A panel that shows its edge keeps its whole hem, because single points would remain.
      c*=min(1.0,n.z*2.6);
      if (low<c) discard;
    }
    if (t>0.5) {
      if (t<1.5) m=fract(u*2.0+0.25)<0.5 ? 1.0 : 0.0;
      else if (t<2.5) m=fract(y/8.0)<0.5 ? 1.0 : 0.0;
      else if (t<3.5) {
        m=(fract(u*2.0)<0.5 ? 0.5 : 0.0)+(fract(y/8.0)<0.5 ? 0.5 : 0.0);
        if (fract(u*2.0+0.75)<0.14 || fract(y/8.0+0.75)<0.14) dim=1.3;
      } else if (t<4.5) dim=0.76+0.44*rnd(floor(u*8.0)*3.1+floor(y/3.0)*7.7+id);
      else if (t<5.5) {
        // Rows of leaves. Each leaf ends in a point, and it throws a shadow on the leaf below it.
        y/=7.0; x=u*max(1.0,floor(A.w/6.0+0.5))+0.5*mod(floor(y),2.0);
        highp float q=abs(fract(x)-0.5)*2.0, r=fract(y)+q*0.55;
        dim=r>1.0 ? 0.55 : (r>0.8 ? 1.12 : 0.92)+0.2*rnd(floor(x)+floor(y)*5.7+id);
        m=r<=1.0 && r>0.8 ? 0.3 : 0.0;
      } else if (t<6.5) dim=fract(u*2.0+y/11.0)<0.17 || fract(u*2.0-y/11.0)<0.17 ? 0.7 : 1.0;
      else if (t<7.5) dim=mod(floor(u*A.w/2.0)+floor(y/2.0),2.0)<0.5 ? 0.84 : 1.05;
      else if (t<8.5) m=abs(fract(u*2.0)-0.5)*A.w*0.5+abs(fract(y/9.0)-0.5)*9.0<1.9 ? 1.0 : 0.0;
      else if (t<9.5) {
        // One sign in the middle of each panel, three points wide and four high.
        x=floor((u-0.5)*A.w/1.6+1.5); highp float q=floor((low-5.0)/1.6);
        m=q>-0.5 && q<3.5 && x>-0.5 && x<2.5 && rnd(x*1.7+q*3.3+id)>(x==1.0 ? 0.2 : 0.55) ? 1.0 : 0.0;
      } else m=u<0.5 ? 1.0 : 0.0;
      if (bright && m>0.9 && !inner) glow=true;
    }
    if (edge>0.5 && edge<1.5) { if (low<c+2.4) m=1.0; }
    else if (edge>1.5 && edge<2.5) { if (low<c+3.2 || low>c+4.4 && low<c+5.6) m=1.0; }
    else if (edge>3.5 && edge<4.5) { if (low<6.0) m=1.0; }
    else if (edge>5.5 && edge<6.5) { if (low<6.5) { m=1.0; dim=0.8+0.4*rnd(floor(u*8.0)*3.1+floor(low/3.0)*7.7+id); } }
    x=min(2.4,A.w*0.17);
    if (left && u*A.w<x || right && (1.0-u)*A.w<x) m=1.0;
    if (inner) { dim*=0.72; if (lined) m=1.0; }
    if (edge<0.5) low=99.0;
    dye=mix(dye,D.rgb,m);
    n=normalize(n);
  } else if (kind>3.5) {
    // The faint streak of a blade, or a wave on the water. Every solid shape covers it.
    float level=z;
    if (kind>4.5) {
      level=min(12.0,wave(glow));
      // The foam fades out at the side of a ship. A rail in front of the body hides the water behind it too.
      highp float d=W.z-W.x*C.x;
      if (W.w>3.0) level*=clamp((d*0.5773503/W.y-C.y*1.1547005-W.w)*0.16,0.0,1.0);
      else if (W.w>0.0) level*=clamp((d-W.y*C.y*2.0)*0.3,0.0,1.0);
      if (level<1.0) discard;
    }
    // The denser spot of mist hides the others, so they join.
    highp float dense=level;
    gl_FragDepth=kind>4.5 && glow && A.w>0.0 ? (dense+4.0)/20000.0 : 0.001;
    love_Canvases[0]=vec4(T.rgb/255.0,floor(level+0.5)/255.0);
    love_Canvases[1]=vec4(0.0);
    return;
  }
  // A figure in the water shows only what is above the ground of its root.
  if (mod(T.a,8.0)>3.5 && (z*0.5<C.y*0.8660254 || behind(z))) discard;
  gl_FragDepth=(z+256.0)/512.0;
  if (kind>2.5 && kind<3.5) { love_Canvases[0]=vec4(T.rgb/255.0,1.0); love_Canvases[1]=vec4(0.0); return; }
  float d=dot(n,vec3(-0.46,-0.62,0.64));
  // Cloth spreads the light, so its dark side is not as dark as the one of a solid part.
  if (kind>5.5) d=d*0.84+0.2+0.42*B.w*fold;
  float k=glow ? (d>0.55 ? 6.0 : 5.0) : d<-0.32 ? 1.0 : d<0.06 ? 2.0 : d<0.36 ? 3.0 : d<0.73 ? 4.0 : d<0.92 ? 5.0 : 6.0;
  vec3 c=tone(dye,k);
  // Polished metal and thin cloth keep their colour in the shadow.
  // The number 2 alone is no finish.
  if (fin>1.5 && fin<2.5) { fin=0.0; if (k<4.0) c=dye*0.75+vec3(7.04,5.8,6.02); }
  // A narrow reflection breaks up the broad bands on steel and silver.
  bool cloth=kind>5.5, metal=fin>7.5 && fin<8.5;
  if (!glow && (metal || !cloth && c.b>c.r && T.g*0.8928+5.24>113.0)) {
    float h=n.z*0.92-n.x*0.29-n.y*0.31+(cloth ? 0.1*fold : 0.0);
    if (h>0.967) c=tone(dye,6.0); else if (h>0.89) c=tone(dye,5.0); else if (k==4.0 && n.y>-0.2) c=tone(dye,3.0);
  }
  highp vec2 s=floor(C.xy);
  if (kind<1.5) s-=floor(A.xy);
  if (fin>0.5) {
    // The rare dyes, and the strands of hair and fur. sculpt.lua has the same rules.
    highp float r=rnd(s.x*1.13+s.y*7.31+C.w);
    float sheen=max(0.0,fold)*max(0.0,fold);
    if (fin<1.5) {
      float h=cloth ? 1.0-low/13.0 : (n.y-0.4)*1.3;
      if (h>0.0) { c=mix(c,vec3(255.0,96.0+130.0*h,24.0+70.0*h*h),min(1.0,h*1.5)); glow=glow || h>0.4; }
    } else if (fin<3.5) { c=r>0.984 ? vec3(168.0,176.0,240.0) : tone(dye,min(k,3.0))*0.86; }
    else if (fin<8.5 && dye.r>dye.b) {
      if (k<3.5) c=mix(c,vec3(208.0,138.0,34.0),0.34);
      c=mix(c,vec3(255.0,224.0,120.0),0.62*sheen);
      if (r>0.985) c=vec3(255.0,246.0,196.0);
    }
    else if (fin<8.5) c=mix(mix(c,vec3(206.0,216.0,255.0),k<3.5 ? 0.22 : 0.05),vec3(246.0,250.0,255.0),0.5*sheen);
    else if (fin<9.5) { c=mix(c,vec3(150.0,206.0,255.0),n.z<0.5 ? 0.55 : k<3.5 ? 0.34 : 0.08); if (r>0.98) c=vec3(255.0); }
    else if (fin<10.5) { r=rnd(floor(s.x/2.0)*1.13+floor(s.y/2.0)*7.31+C.w); c=r>0.945 ? vec3(255.0,226.0,190.0) : c*(0.88+0.24*r); }
    else dim*=0.8+0.36*rnd(s.x*2.17+floor(s.y/4.0)*5.3+C.w);
  }
  c*=dim;
  if (!glow) {
    // A fine grain sits on the part and moves with it.
    c*=0.9+0.16*fract(sin(dot(s,vec2(12.9898,78.233))+floor(C.w+0.5))*43758.5453);
  }
  love_Canvases[0]=vec4(min(c,255.0)/255.0,1.0);
  highp float e=clamp((z+256.0)/512.0,0.0,1.0)*255.0;
  // The number of a panel of cloth is above 127, so that the ink knows it. The numbers of other parts end at 120.
  love_Canvases[1]=vec4(floor(e)/255.0,fract(e),(C.w+(cloth ? 128.0 : 0.0))/255.0,1.0);
}
#endif
]]
-- Add the outline and the dark lines between parts.
local inkCode=[[
extern highp vec2 texel;
extern Image info;
extern float faint; // The page keeps the low alpha of a streak for the scene, and a card shows it.
highp float far(vec4 i) { return (i.r*255.0+i.g)*2.007843; }
float part(vec4 i) { return floor(i.b*255.0+0.5); }
// How far the neighbour i lies behind a point at the depth z of the part id. Two panels of one cloth meet at a steep edge
// without a line, so the way between them counts less.
highp float drop(vec4 i, highp float z, float id) {
  float k=part(i);
  return i.a>0.5 && k!=id ? far(i)-z-(k>127.5 && id>127.5 ? 2.0 : 0.0) : 0.0;
}
vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
  highp vec2 u=VaryingTexCoord.xy, X=vec2(texel.x,0.0), Y=vec2(0.0,texel.y);
  vec4 p=Texel(t,u);
  if (p.a>0.05) {
    vec4 i=Texel(info,u), r=Texel(info,u+X), b=Texel(info,u+Y), l=Texel(info,u-X);
    vec3 q=p.rgb;
    highp float z=far(i);
    float id=part(i);
    highp float s=max(drop(r,z,id),max(drop(b,z,id),drop(l,z,id)));
    if (s>2.2) q=q*0.5+vec3(5.2,3.2,11.4)/255.0;
    return vec4(q,1.0);
  }
  // The outline picks up the colour of the material, more so on the lit side.
  vec4 r=Texel(t,u+X), b=Texel(t,u+Y);
  float k=0.43;
  vec4 j=r.a>0.05 ? r : b;
  if (j.a<0.05) { k=0.12; j=Texel(t,u-X); if (j.a<0.05) j=Texel(t,u-Y); }
  if (j.a<0.05) return vec4(p.rgb,p.a*faint);
  return vec4(vec3(14.3,8.8,22.8)/255.0+j.rgb*k,1.0);
}
]]

local records,base          -- The sprite records of the renderer.
local page,solid,ink,shapes
local tiles,tileData,corners -- One rectangle on the page for each cell of a batch.
local raws
local jobs,jobCount,shapeCount={},0,0
local wants,wantCount={},0
local list={}               -- Every cell that holds a picture.
local free={}               -- Unused record numbers.
local used=ffi.new('uint8_t[?]',CELLS*ROWS)
local tick=0

-- One group for each shader: its shapes in this batch, how many they are, and its meshes.
local groups={}
-- The skins of this batch: the mesh of each one, its first shape and its place. hide holds the shader and the meshes.
local coats,coatCount,hide={},0,nil
local kinds=Shapes.group
local function build()
  assert(g.getSupported().instancing and g.getSystemLimits().multicanvas>1)
  local new=g.getSupported().glsl3
  solid,ink=g.newShader((new and '#pragma language glsl3\n' or '')..solidCode),g.newShader(inkCode)
  local round,flat,grain=g.newShader(Shapes.round(new)),g.newShader(Shapes.flat(new)),Shapes.grain()
  round:send('tones',Shapes.tones()) round:send('grain',grain) flat:send('grain',grain)
  raws={}
  for i,s in ipairs{{256,192},{512,256},{1024,512}} do
    local a,b=g.newCanvas(s[1],s[2]),g.newCanvas(s[1],s[2])
    a:setFilter('nearest','nearest') b:setFilter('nearest','nearest')
    raws[i]={w=s[1],h=s[2],color=a,info=b,target={a,b,depth=true},texel={1/s[1],1/s[2]}}
  end
  for k,shader in ipairs{round,flat,solid} do
    local q={shader=shader,count=0,meshes={}}
    q.data=love.data.newByteData(ffi.sizeof('tk_shape')*MAXS)
    q.shapes=ffi.cast('tk_shape*',q.data:getFFIPointer())
    -- LÖVE sends a whole stream buffer at each change, but only the changed part of a static one. The graphics chip can still read the
    -- buffers of the last two frames, so three of them take turns.
    for i=1,TURNS do
      local corner=g.newMesh({{'VertexPosition','float',2}},{{-1,-1},{1,-1},{1,1},{-1,1}},'fan','static')
      local shape=g.newMesh({{'ShapeA','float',4},{'ShapeB','float',4},{'ShapeC','float',4},{'ShapeO','float',2},{'ShapeT','byte',4}},MAXS,'points','static')
      for _,a in ipairs{'ShapeA','ShapeB','ShapeC','ShapeO','ShapeT'} do corner:attachAttribute(a,shape,'perinstance') end
      q.meshes[i]={corner=corner,shape=shape}
    end
    groups[k]=q
  end
  shapes=ffi.new('tk_shape[?]',MAXS)
  hide={shader=g.newShader(Shapes.skin(new)),meshes={},copies=new and 24 or 1}
  hide.shader:send('tones',Shapes.tones()) hide.shader:send('grain',grain)
  hide.data=love.data.newByteData(Shapes.BONES*48) hide.rows=ffi.cast('float*',hide.data:getFFIPointer())
  hide.placeData=love.data.newByteData(24*16) hide.places=ffi.cast('float*',hide.placeData:getFFIPointer())
  for i,q in ipairs(require 'skins'.all()) do
    local size=ffi.sizeof 'tk_corner'
    local data=love.data.newByteData(q.corners*size)
    ffi.copy(data:getFFIPointer(),q.corner,q.corners*size)
    local m=g.newMesh({{'VertexPosition','float',3},{'SkinNormal','byte',4},{'SkinColor','byte',4},{'SkinBones','byte',4}},q.corners,'triangles','static')
    m:setVertices(data)
    local map={} for k=0,q.faces*3-1 do map[k+1]=q.index[k]+1 end
    m:setVertexMap(map)
    hide.meshes[i]={mesh=m,bones=q.bones,most=min(hide.copies,floor(Shapes.BONES/q.bones))}
  end
  tiles={}
  for i=1,TURNS do tiles[i]=g.newMesh({{'VertexPosition','float',2},{'VertexTexCoord','float',2}},MAXCELLS*4,'triangles','static') end
  local map={}
  for i=0,MAXCELLS*4-4,4 do for _,k in ipairs{1,2,3,1,3,4} do map[#map+1]=i+k end end
  for i=1,TURNS do tiles[i]:setVertexMap(map) end
  tileData=love.data.newByteData(MAXCELLS*4*16)
  corners=ffi.cast('float*',tileData:getFFIPointer())
  page=g.newCanvas(PAGE,TALL)
end
-- Set up the page. The renderer supplies room for MAXCELLS sprite records from the number first.
function T.load(sprites,first)
  records,base=sprites,first
  for i=MAXCELLS-1,0,-1 do free[#free+1]=first+i end
  local ok,why=pcall(build)
  T.gpu=ok
  if not ok then
    -- An old GPU cannot draw the shapes, so the processor draws them.
    T.why,T.most,T.budget=why,340,340
    shapes=ffi.new('tk_shape[?]',MAXS)
    page=g.newImage(love.image.newImageData(PAGE,TALL))
  end
  page:setFilter('nearest','nearest')
  return page
end

-- Page ---------------------------------------------------------------------------
local function mark(c,v) for y=c.y,c.y+c.h-1 do for x=c.x,c.x+c.w-1 do used[y*CELLS+x]=v end end end
local function place(w,h)
  for y=0,ROWS-h do
    local x=0
    while x<=CELLS-w do
      local hit
      for j=y,y+h-1 do for i=x+w-1,x,-1 do if used[j*CELLS+i]~=0 then hit=i break end end if hit then break end end
      if not hit then return x,y end
      x=hit+1
    end
  end
end
local function release(c)
  if c.w>0 then mark(c,0) end
  free[#free+1]=c.id
  for i,q in ipairs(list) do if q==c then list[i]=list[#list] list[#list]=nil break end end
  c.id,c.key,c.w,c.h=nil,nil,0,0
end
-- Free the cells of figures that left the view. The oldest go first.
local function sweep(age)
  for i=#list,1,-1 do local c=list[i] if c and tick-c.seen>age then release(c) end end
end
local function reserve(c,w,h)
  w,h=ceil(w/STEP),ceil(h/STEP)
  local fits=c.id and c.w>=w and c.h>=h
  -- A wide blow leaves a large cell. A cell that is much too large goes back, because other figures need the room.
  if fits and c.w*c.h<=4*w*h+12 then return true end
  if not c.id then
    if #free==0 then sweep(0) end
    if #free==0 then return false end
    c.id,c.w,c.h=table.remove(free),0,0
    list[#list+1]=c
  end
  if c.w>0 then mark(c,0) end
  if not fits then w,h=max(w,c.w),max(h,c.h) end
  local x,y=place(w,h)
  if not x then sweep(0) x,y=place(w,h) end
  if not x then
    -- On a full page, a figure keeps its last picture until there is room.
    if c.key then mark(c,1) return false end
    c.w,c.h=0,0 release(c) return false
  end
  c.x,c.y,c.w,c.h=x,y,w,h
  mark(c,1)
  return true
end
-- Forget every picture, for example after a new window mode clears the page.
-- Each figure in view then gets its picture at once, because its cell is empty.
local cards={}
function T.reset() for _,c in ipairs(list) do c.key,c.blank=nil,true end for _,c in ipairs(cards) do c.key=nil end end

-- Batches -------------------------------------------------------------------------
-- Place the cells of a batch in rows. Return the number of cells that fit.
local function pack(from,w,h)
  local x,y,row=0,0,0
  for i=from,jobCount do
    local j=jobs[i]
    if x+j.w>w then x,y,row=0,y+row,0 end
    if y+j.h>h or j.w>w then return i-from end
    j.x,j.y=x,y
    x,row=x+j.w,max(row,j.h)
  end
  return jobCount-from+1
end
-- Copy the shapes of a batch to the groups of their shaders, with the place of their cells.
local function sort(from,count)
  local a,b,c=groups[1],groups[2],groups[3]
  local as,bs,cs,an,bn,cn=a.shapes,b.shapes,c.shapes,0,0,0
  coatCount=0
  for i=from,from+count-1 do
    local j=jobs[i]
    local ox,oy=j.x-j.left+j.ex,j.y-j.top+j.ey
    for k=j.from,j.to-1 do
      local s=shapes[k]
      s.ox,s.oy=ox,oy
      local q=kinds[s.a]
      if q==1 then as[an]=s an=an+1 elseif q==2 then bs[bn]=s bn=bn+1 elseif q==3 then cs[cn]=s cn=cn+1
      elseif s.g==0 then
        coatCount=coatCount+1
        local t=coats[coatCount]
        if not t then t={} coats[coatCount]=t end
        t.skin,t.at,t.wet=s.r,k,s.a%8>=4
      end
    end
  end
  a.count,b.count,c.count=an,bn,cn
end
-- Draw the skins of a batch. Equal meshes that follow each other share one draw call.
local function dress()
  local shader=hide.shader
  g.setShader(shader)
  local i=1
  while i<=coatCount do
    local t=coats[i]
    local q=hide.meshes[t.skin]
    local n=0
    while n<q.most and i+n<=coatCount and coats[i+n].skin==t.skin and coats[i+n].wet==t.wet do
      local at=coats[i+n].at
      for k=0,q.bones-1 do ffi.copy(hide.rows+(n*q.bones+k)*12,shapes+at+k,48) end
      local s,p=shapes[at],hide.places+n*4
      p[0],p[1],p[2],p[3]=s.ox,s.oy,s.b,0
      n=n+1
    end
    shader:send('bones',hide.data,0,n*q.bones*48) shader:send('copies',hide.placeData,0,n*16)
    shader:send('count',q.bones) shader:send('wet',t.wet and 1 or 0)
    g.drawInstanced(q.mesh,n)
    i=i+n
  end
end
local function batch(from,count,raw,card)
  sort(from,count)
  turn=turn%TURNS+1
  g.setCanvas(raw.target)
  g.clear(T.none,T.none,false,0)
  g.setDepthMode('greater',true)
  g.setBlendMode('alpha','premultiplied')
  for k=1,3 do
    local q=groups[k]
    local n=q.count
    if n>0 then
      local m=q.meshes[turn]
      m.shape:setVertices(q.data,1,n)
      g.setShader(q.shader)
      g.drawInstanced(m.corner,n)
    end
  end
  if coatCount>0 then dress() end
  g.setDepthMode()
  g.setCanvas(card or page)
  g.setBlendMode('replace','premultiplied')
  g.setShader(ink)
  ink:send('texel',raw.texel) ink:send('info',raw.info) ink:send('faint',card and 21.25 or 1)
  -- The GPU loads and stores only the part of the page that changes.
  local l,t,r,b=PAGE,TALL,0,0
  local k,u,v=0,1/raw.w,1/raw.h
  for i=from,from+count-1 do
    local j=jobs[i]
    local c=j.cell
    if c.job==j then
      local x0,y0=c.x*STEP,c.y*STEP
      local x1,y1=x0+j.w,y0+j.h
      l,t,r,b=min(l,x0),min(t,y0),max(r,x0+c.w*STEP),max(b,y0+c.h*STEP)
      local u0,v0,u1,v1=j.x*u,j.y*v,(j.x+j.w)*u,(j.y+j.h)*v
      local q=corners+k*16
      q[0],q[1],q[2],q[3]=x0,y0,u0,v0
      q[4],q[5],q[6],q[7]=x1,y0,u1,v0
      q[8],q[9],q[10],q[11]=x1,y1,u1,v1
      q[12],q[13],q[14],q[15]=x0,y1,u0,v1
      k=k+1
    end
  end
  if k==0 then return end
  g.setScissor(l,t,r-l,b-t)
  local mesh=tiles[turn]
  mesh:setVertices(tileData,1,k*4)
  mesh:setTexture(raw.color)
  mesh:setDrawRange(1,k*6)
  g.draw(mesh)
  g.setScissor()
end
T.none={0,0,0,0}
local surface
local function sketch(j,card)
  local S=require 'sculpt'
  local room=max(65536,j.w*j.h)
  if not surface or room>surface.room then
    surface=S.new(room,1,0,0)
    surface.density,surface.room,surface.mask=2,room,ffi.new('uint8_t[?]',room)
  end
  local s=surface
  s.w,s.h,s.ox,s.oy,s.angle,s.side,s.top=j.w,j.h,-j.left,-j.top,j.angle,j.side,j.rail
  S.clear(s) S.paint(s,shapes,j.from,j.to) S.outline(s)
  if card then for i=3,j.w*j.h*4-1,4 do if s.px[i]<13 then s.px[i]=s.px[i]*21.25 end end end
  local pixels=love.image.newImageData(j.w,j.h)
  ffi.copy(pixels:getFFIPointer(),s.px,j.w*j.h*4);
  (card or page):replacePixels(pixels,1,1,j.cell.x*STEP,j.cell.y*STEP)
  pixels:release()
end
local function finish(card)
  if jobCount==0 then return end
  if T.gpu then
    g.push('all') g.reset()
    local from=1
    while from<=jobCount do
      local raw,n
      for i=1,#raws do raw=raws[i] n=pack(from,raw.w,raw.h) if n==jobCount-from+1 then break end end
      if n==0 then break end
      batch(from,n,raw,card)
      from=from+n
    end
    g.pop()
  else for i=1,jobCount do if jobs[i].cell.job==jobs[i] then sketch(jobs[i],card) end end end
  T.stats.cells,T.stats.shapes=T.stats.cells+jobCount,T.stats.shapes+shapeCount
  for i=1,jobCount do T.stats.pixels=T.stats.pixels+jobs[i].w*jobs[i].h end
  jobCount,shapeCount=0,0
end
-- Queue the cell of a figure. Its shapes are in the list from the place from to the place before to.
local function queue(c,key,angle,from,to,x0,y0,x1,y1,turn,side,top)
  x0,y0,x1,y1=floor(x0)-2,floor(y0)-2,ceil(x1)+2,ceil(y1)+2
  local w,h=min(x1-x0,1024),min(y1-y0,512)
  if not reserve(c,w,h) then return end
  jobCount=jobCount+1
  local j=jobs[jobCount]
  if not j then j={} jobs[jobCount]=j end
  j.cell,j.from,j.to,j.left,j.top,j.w,j.h=c,from,to,x0,y0,w,h
  -- A cell can get two pictures in one frame. Only the last one goes to the page.
  c.job=j
  -- The side of a ship travels to the shader in the part after the point of each place.
  j.angle,j.side,j.rail,j.ex,j.ey=angle+turn,side,top,0,0
  if top>0 then j.ex,j.ey=(floor(j.angle*64/TAU+.5)%64+min(63,floor(top/2+.5))/64)/64,min(4095,floor(side*8+.5))/4096 end
  shapeCount=to
  c.key,c.drawn,c.blank=key,tick,nil
  local s=records[c.id]
  local x,y=c.x*STEP,c.y*STEP
  s.u0,s.v0,s.u1,s.v1=1+x/PAGE,y/TALL,1+(x+w)/PAGE,(y+h)/TALL
  s.w,s.h,s.ox,s.oy=w/2,h/2,-x0/2,-y0/2
end
-- Trace one figure and queue its cell. Return the number of shapes that show.
local function draw(q)
  local c=q.cell
  -- A picture that the worker still has is older than this one.
  local wait=c.wait
  if wait then wait.cell,c.wait=nil,nil end
  -- A person can show up to 5 shapes more than the look counts, such as a stone.
  if shapeCount+q.look.shapes+5>MAXS then finish() end
  local from=shapeCount
  local to=Models.trace(q.look,q.angle,q.pose,shapes,from)
  c.shown=to-from
  if to==from then return 0 end
  local x0,y0,x1,y1=Rig.bounds()
  queue(c,q.key,q.angle,from,to,x0,y0,x1,y1,Rig.turn,Rig.side,Rig.top)
  return to-from
end

-- The second core --------------------------------------------------------------------
-- worker.lua traces most figures in a thread. The stage sends the jobs at the end of a frame and draws the pictures in the next one.
-- Until then a figure keeps its last picture. The hero and the parts of a long body get their pictures in the same frame.
local worker                -- The module, while its thread works.
local sent,away={},0        -- The jobs by their number, and how many the thread has.
local near=0                -- The jobs that this frame needs.
local silent=0              -- The frames since the last answer of the thread, while it had work.
local LATE,LOST=2,180       -- After so many frames without an answer, the stage takes a job back, and it goes on without the thread.
-- Start the thread. Only the game calls this. The tests and the tools trace each figure at once.
function T.start()
  local w=require 'worker'
  if w.start() then worker,silent=w,0 end
  return worker~=nil
end
-- Work without the thread from now on. No figure waits for a picture that never comes.
local function alone()
  for _,j in pairs(sent) do if j.cell then j.cell.wait,j.cell=nil,nil end end
  worker,away,near=nil,0,0
end
function T.stop() if worker then worker.stop() alone() end end
-- Ask the thread for a picture. Return false when it cannot trace this figure now.
local function send(q,now)
  local n=worker.post(q.look,q.angle,q.pose)
  if not n then return false end
  local j=sent[n]
  if not j then j={} sent[n]=j end
  local c=q.cell
  j.q,j.cell,j.look,j.key,j.angle,j.at,j.now=q,c,q.look,q.key,q.angle,tick,now
  c.wait,away=j,away+1
  if now then near=near+1 end
  return true
end
-- Take a finished job from the thread and queue its cell.
local function adopt(n)
  local j=sent[n]
  local c,q=j.cell,j.q
  away,silent=away-1,0
  if c then
    j.cell,c.wait=nil,nil
    if j.now then near=near-1 end
    -- The figure can have another look now.
    if c.look==j.look then
      local count,x0,y0,x1,y1,turn,side,top=worker.result(n,q.pose)
      if count>=0 then c.shown=count end
      -- A figure that left the view needs no picture.
      if tick-c.seen>1 then count=0 end
      if count>0 then
        c.seen=tick
        if shapeCount+count>MAXS then finish() end
        worker.copy(n,shapes,shapeCount,count)
        queue(c,j.key,j.angle,shapeCount,shapeCount+count,x0,y0,x1,y1,turn,side,top)
      elseif count<0 and j.now then draw(q) end
    end
  end
  worker.free(n)
end
-- Take back the jobs that the thread did not begin, and draw their pictures. A job of an older frame gets the pose of this frame.
-- Return the shapes of these figures.
local function recall()
  local spent=0
  local n=worker.take()
  while n do
    local j=sent[n]
    local c,q=j.cell,j.q
    away=away-1
    if c then
      j.cell,c.wait=nil,nil
      if j.now then near=near-1 draw(q)
      elseif c.seen==tick and c.key~=q.key and spent<T.budget then spent=spent+draw(q) end
    end
    worker.free(n)
    n=worker.take()
  end
  return spent
end
-- Queue all pictures that the thread finished. Return the part of the budget that is in use.
local function collect()
  local spent=0
  if away>0 then silent=silent+1 end
  local n=worker.next()
  while n do adopt(n) n=worker.next() end
  if near>0 then
    spent=recall()
    -- The thread works on the last one now, and that takes less time than a new start.
    n=near>0 and worker.next(.001)
    while n do adopt(n) n=near>0 and worker.next(.001) end
    if near>0 then for _,j in pairs(sent) do if j.now and j.cell then near=near-1 draw(j.q) end end end
  end
  local old,more=tick,0
  if away>0 then
    for _,j in pairs(sent) do if j.cell then more,old=more+(j.cell.shown or j.look.shapes)*SHARE,min(old,j.at) end end
    if tick-old>=LATE then more=recall() end
  end
  if silent>LOST then worker.stop 'no answer' end
  if not worker.on then alone() return 0 end
  if tick%60==0 then worker.clean() end
  return spent+more
end

-- Start a frame. live is true for the frames of the game.
-- New pictures need two passes of the graphics chip, and each pass takes 0.5 ms of a small processor. So when a frame has little free time,
-- the figures get their new pictures in one frame of two, and there they have the budget of both. T.off is true in the other frames.
function T.begin(live)
  tick,wantCount=tick+1,0
  T.off=live and T.tight and not T.off or false
end
-- Take back the last T.begin. A scene that nobody sees then does not count as a frame for the pictures of the title.
function T.back() tick=tick-1 end
-- part is the share of a frame that the work of the last frame took. load is above this share in 9 of 10 frames, so one long frame
-- does not count much. A frame with free time draws more new pictures, and near the limit a crowd gets fewer of them.
local load=0
function T.share(part)
  load=max(0,load+(part>load and .045 or -.005))
  -- With little time left, the poses of a crowd take turns. main.lua reads this.
  T.tight=load>.55 or T.tight and load>.4
  local k=load<.7 and .73+.27*min(1,(.7-load)*8) or .73-.44*min(1,(load-.7)*4)
  T.short=k<1
  T.budget=T.most*k*(T.tight and 2 or 1)
end
-- Ask for the picture of a figure. q holds the look, the angle, the pose, its key and the cell.
-- With now, the picture is ready at once. The word soon asks for it before the end of T.finish. A new figure always gets its picture
-- at once. Other figures can wait for a short time.
function T.show(q,now)
  local c=q.cell
  if not c then c={w=0,h=0,drawn=0} q.cell=c end
  c.seen=tick
  if c.key==q.key and c.look==q.look then return end
  if c.look~=q.look then c.key,c.look,c.shown=nil,q.look,nil end
  -- In a frame without new pictures, a figure keeps its last one.
  if T.off and c.id and not c.blank and c.key then return end
  -- A figure without a picture cannot wait, also when the worker has its pose.
  if not c.id or c.blank then draw(q) return end
  local wait=c.wait
  if wait and wait.key==q.key and wait.look==q.look and (wait.now or not now) then return end
  if now and now~='soon' then draw(q)
  elseif now then
    if wait or not worker or not send(q,true) then draw(q) end
  else wantCount=wantCount+1 wants[wantCount]=q end
end
-- Return true when a new pose of the figure q can rest: the worker still has the last one, and a frame has little free time.
function T.rests(q) local c=q.cell return T.off or T.short and c~=nil and c.wait~=nil end
function T.finish()
  if T.off then finish() return end
  local spent=worker and collect() or 0
  -- The figure that waited longest goes first.
  for i=2,wantCount do
    local q=wants[i]
    local j=i-1
    while j>0 and wants[j].cell.drawn>q.cell.drawn do wants[j+1]=wants[j] j=j-1 end
    wants[j+1]=q
  end
  for i=1,wantCount do
    local q=wants[i]
    local c=q.cell
    if not c.wait and c.key~=q.key then
      -- A look counts all its parts, and a pose shows only some of them. The last picture of the figure tells how many.
      local n=c.shown or q.look.shapes
      if spent>0 and spent+n*SHARE>T.budget then break end
      if worker and send(q) then spent=spent+n*SHARE
      elseif spent>0 and spent+n>T.budget then break
      else spent=spent+draw(q) end
    end
  end
  finish()
  if tick%240==0 then sweep(600) end
end

-- Cards -----------------------------------------------------------------------------
-- A card shows one figure to the interface. It is a picture of its own, so a crowd on the page cannot push it out.
-- c is a table that keeps the card, and c.camera is the angle of its camera. The world has 30 degrees, and a lower camera shows a taller figure.
-- q holds the look, the angle, the pose and its key, as in T.show. A rider needs his look on foot.
-- The card is w by h pixels, and x,y is the place in it of the ground below the figure. k is the size, and 1 is the size in the world.
-- Return the image. The figure is drawn again only when its look, its pose or its size changes.
function T.card(c,q,k,w,h,x,y)
  if c.key==q.key and c.look==q.look and c.size==k and c.wide==w and c.high==h then return c.image end
  finish()
  if not c.image or c.wide~=w or c.high~=h then
    if c.image then c.image:release() else cards[#cards+1]=c end
    c.image=T.gpu and g.newCanvas(w,h) or g.newImage(love.image.newImageData(w,h))
    c.image:setFilter('nearest','nearest')
  end
  c.key,c.look,c.size,c.wide,c.high=q.key,q.look,k,w,h
  c.x,c.y,c.w,c.h=0,0,ceil(w/STEP),ceil(h/STEP)
  local size=q.look.size
  q.look.size=size*k
  Rig.camera(c.camera or 30)
  local n=Models.trace(q.look,q.angle,q.pose,shapes,0)
  Rig.grow(shapes,n,k*.8)
  Rig.camera(30)
  q.look.size=size
  local j=jobs[1] or {}
  jobs[1]=j
  j.cell,j.from,j.to,j.left,j.top,j.w,j.h=c,0,n,-x,-y,w,h
  c.job=j
  jobCount,shapeCount=1,n
  finish(c.image)
  return c.image
end
-- The width and the height of the last picture of the figure q, in pixels of the page.
function T.box(q)
  local s=q.cell and q.cell.id and records[q.cell.id]
  if s then return s.w*2,s.h*2 end
end
-- Draw the last picture of the figure q into a window. x,y is the place of its feet, and k is the size of one pixel of the page.
local window
function T.stamp(q,x,y,k)
  local c=q.cell
  local s=c and c.id and records[c.id]
  if not s then return false end
  window=window or g.newQuad(0,0,1,1,page:getDimensions())
  window:setViewport(c.x*STEP,c.y*STEP,s.w*2,s.h*2)
  g.draw(page,window,x,y,0,k,k,s.ox*2,s.oy*2)
  return true
end
return T
