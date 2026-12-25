-- Two small shaders for the plain shapes of the figures. Nine of ten shapes are a plain limb, ball or flat piece, and the shader in
-- stage.lua for all kinds costs a small graphics chip about ten times more for each pixel. It draws the rest: cloth, waves, streaks,
-- rare finishes and figures in the water. All three shaders give the same picture. sculpt.lua holds the rules for the processor.
local S={}
S.ROUND,S.FLAT,S.OTHER,S.SKIN=1,2,3,4
-- Return the shader for a shape from its byte a. rig.lua tells the meaning of the bits.
S.group=require('ffi').new('uint8_t[256]')
for a=0,255 do
  local kind,low=math.floor(a/32),a%16
  S.group[a]=kind==7 and S.SKIN or kind<2 and low==0 and S.ROUND or (kind==2 and (low==0 or low==2) or kind==3 and low%8<4) and S.FLAT or S.OTHER
end
-- GLSL 3 keeps a value that is equal at all corners without work for each pixel.
local function head(new) return new and '#pragma language glsl3\n#define FLAT flat\n' or '#define FLAT\n' end
local corner=[[
#ifdef VERTEX
attribute highp vec4 ShapeA;
attribute highp vec4 ShapeB;
attribute highp vec4 ShapeC;
attribute highp vec2 ShapeO;
attribute highp vec4 ShapeT;
// The level of blue above red from which a tone counts as steel or silver. See the reflection in stage.lua.
float limit(highp vec4 t) {
  float cold=t.b-t.r;
  if (t.g<120.7) return -9.0;
  return cold>18.95 ? 9.0 : cold>7.53 ? 0.92 : cold>3.9 ? 0.73 : cold>-2.37 ? 0.36 : cold>-8.37 ? 0.06 : cold>-41.35 ? -0.32 : -9.0;
}
// The place in the grain. Each part has a place of its own there.
highp vec2 speck(highp vec2 p, float id) { return (p+vec2(mod(id*7.0,64.0),mod(id*13.0,64.0)))/64.0; }
#endif
]]
function S.round(new) return head(new)..corner..[[
varying highp vec4 P;        // The place from the middle, then the part of the way along a limb, or the slope of a ball.
varying highp vec2 At;       // The place in the grain.
FLAT varying highp vec4 F;   // A limb: its way, its radius and the change of the radius. A ball: the numbers of its normal.
FLAT varying highp vec4 G;   // The depth and its change. A ball: two more numbers of its normal.
FLAT varying highp vec4 K;   // The colour and the number of the part.
FLAT varying highp vec4 Q;   // The kind, the limit of the reflection, the row of the tones and the glow.
#ifdef VERTEX
vec4 position(mat4 m, vec4 v) {
  highp vec2 q=v.xy, p, o=floor(ShapeO);
  highp vec4 a=ShapeA, b=ShapeB, c=ShapeC, t=floor(ShapeT*255.0+0.5);
  float ball=step(31.5,t.a), glow=step(15.5,mod(t.a,32.0));
  if (ball<0.5) {
    // The box of a limb lies along the limb, so that few pixels miss it.
    highp vec2 d=b.xy-a.xy;
    highp float n=dot(d,d), l=sqrt(n);
    highp vec2 e=l>0.01 ? d/l : vec2(1.0,0.0);
    p=q.x<0.0 ? a.xy-e*(max(a.w,b.w-l)+0.7) : b.xy+e*(max(b.w,a.w-l)+0.7);
    p+=vec2(-e.y,e.x)*q.y*(max(a.w,b.w)+0.7);
    highp vec2 r=p-a.xy;
    P=vec4(r,n>0.0001 ? dot(r,d)/n : b.z>a.z ? 1.0 : 0.0,0.0);
    F=vec4(d,a.w,b.w-a.w);
    G=vec4(a.z,b.z-a.z,0.0,0.0);
  } else {
    // Invert the matrix of the turned axes. The result describes the surface. Its square root turns the surface into a ball with the radius 1.
    highp vec3 s=vec3(b.z*c.y-b.w*b.w,b.y*b.w-b.x*c.y,b.x*b.w-b.y*b.z);
    highp float u=1.0/(a.w*s.x+b.x*s.y+b.y*s.z);
    highp float xx=s.x*u, xy=s.y*u, xz=s.z*u, yy=(a.w*c.y-b.y*b.y)*u, yz=(b.x*b.y-a.w*b.w)*u, zz=(a.w*b.z-b.x*b.x)*u;
    highp float w=sqrt(zz), e=sqrt(max(1e-12,xx-xz*xz/zz)), f=(xy-xz*yz/zz)/e, g=sqrt(max(1e-12,yy-yz*yz/zz-f*f));
    p=a.xy+q*(c.zw+0.7);
    highp vec2 r=p-a.xy;
    P=vec4(e*r.x+f*r.y,g*r.y,-(xz*r.x+yz*r.y)/zz,0.0);
    F=vec4(e,f,g,w);
    G=vec4(a.z,1.0/w,xz/w,yz/w);
  }
  At=speck(p-floor(a.xy),c.x);
  K=vec4(t.rgb,c.x)/255.0;
  Q=vec4(ball,glow>0.5 ? -9.0 : limit(t),glow*0.5+0.25,glow);
  return m*vec4(p+o,0.0,1.0);
}
#endif
#ifdef PIXEL
extern Image tones;
extern Image grain;
void effect() {
  highp float q, z;
  highp vec3 n;
  if (Q.x<0.5) {
    highp float t=clamp(P.z,0.0,1.0), r=F.z+F.w*t;
    highp vec2 p=P.xy-F.xy*t;
    q=r*r-dot(p,p);
    if (q<0.0) discard;
    q=sqrt(q);
    z=G.x+G.y*t+q;
    n=vec3(p,q)/r;
  } else {
    q=1.0-dot(P.xy,P.xy);
    if (q<0.0) discard;
    q=sqrt(q);
    z=G.x+P.z+G.y*q;
    n=normalize(vec3(F.x*P.x+G.z*q,F.y*P.x+F.z*P.y+G.w*q,F.w*q));
  }
  z=(z+256.0)/512.0;
  gl_FragDepth=z;
  float d=dot(n,vec3(-0.46,-0.62,0.64)), k=d;
  if (d<Q.y) {
    // A narrow reflection breaks up the broad bands on steel and silver.
    float h=dot(n,vec3(-0.29,-0.31,0.92));
    k=h>0.967 ? 0.96 : h>0.89 ? 0.83 : d>=0.36 && d<0.73 && n.y>-0.2 ? 0.2 : d;
  }
  vec4 c=Texel(tones,vec2(k*0.5+0.5,Q.z));
  // A fine grain sits on the part and moves with it.
  float s=max(Q.w,0.9+0.16*Texel(grain,At).r);
  love_Canvases[0]=vec4((K.rgb*c.a+c.rgb)*s,1.0);
  highp float e=clamp(z,0.0,1.0)*255.0;
  love_Canvases[1]=vec4(floor(e)/255.0,fract(e),K.a,1.0);
}
#endif
]] end
-- A flat piece has one normal, so each corner already knows the colour. Its depth is the depth of the corners, so the chip can leave out
-- a hidden piece before it runs the shader.
function S.flat(new) return head(new)..corner..[[
varying highp vec3 P;        // The place in the grain and the depth.
FLAT varying highp vec4 K;   // The colour without the grain, and the number of the part.
FLAT varying highp vec2 Q;   // The strength of the grain, and 1 for a piece with a place in the relief.
#ifdef VERTEX
vec3 tone(vec3 c, float k) {
  if (k<1.5) return c*0.1064+vec3(9.68,7.04,14.08);
  if (k<2.5) return c*0.3108+vec3(11.44,9.1,14.04);
  if (k<3.5) return c*0.6072+vec3(7.44,6.36,8.88);
  if (k<4.5) return c*0.8928+vec3(6.64,5.24,3.16);
  if (k<5.5) return c*1.0283+vec3(22.95,20.79,15.21);
  return c*0.8832+vec3(79.05,75.64,62.31);
}
vec4 position(mat4 m, vec4 v) {
  highp vec2 q=v.xy, p, o=floor(ShapeO);
  highp vec4 a=ShapeA, b=ShapeB, c=ShapeC, t=floor(ShapeT*255.0+0.5);
  highp float z;
  bool glow=mod(t.a,32.0)>15.5;
  if (t.a<95.5) {
    p=q.y>0.0 ? b.xy : q.x<0.0 ? a.xy : a.zw;
    z=q.y>0.0 ? c.y : q.x<0.0 ? b.z : b.w;
    vec3 n=vec3(c.zw,sqrt(max(0.0,1.0-dot(c.zw,c.zw))));
    float d=dot(n,vec3(-0.46,-0.62,0.64)), h=dot(n,vec3(-0.29,-0.31,0.92));
    float k=glow ? (d>0.55 ? 6.0 : 5.0) : d<-0.32 ? 1.0 : d<0.06 ? 2.0 : d<0.36 ? 3.0 : d<0.73 ? 4.0 : d<0.92 ? 5.0 : 6.0;
    vec3 s=tone(t.rgb,k);
    if (mod(t.a,4.0)>1.5 && k<4.0) s=t.rgb*0.75+vec3(7.04,5.8,6.02);
    if (!glow && s.b>s.r && t.g*0.8928+5.24>113.0) {
      if (h>0.967) s=tone(t.rgb,6.0); else if (h>0.89) s=tone(t.rgb,5.0); else if (k==4.0 && n.y>-0.2) s=tone(t.rgb,3.0);
    }
    K=vec4(s*(glow ? 1.0 : 0.9),c.x)/255.0;
    Q=vec2(glow ? 0.0 : 0.16/0.9,1.0);
  } else {
    p=a.xy+a.zw*(q*0.5+0.5);
    z=b.x;
    K=vec4(t.rgb,0.0)/255.0;
    Q=vec2(0.0);
  }
  P=vec3(speck(p,c.x),(z+256.0)/512.0);
  highp vec4 r=m*vec4(p+o,0.0,1.0);
  r.z=clamp(z/256.0,-1.0,1.0)*r.w;
  return r;
}
#endif
#ifdef PIXEL
extern Image grain;
void effect() {
  love_Canvases[0]=vec4(K.rgb*(1.0+Q.x*Texel(grain,P.xy).r),1.0);
  highp float e=clamp(P.z,0.0,1.0)*255.0;
  love_Canvases[1]=vec4(floor(e)/255.0,fract(e),K.a,1.0)*Q.y;
}
#endif
]] end
-- A mesh that bends with its bones. One draw call has many copies of one mesh, and each copy has its own bones.
S.BONES=72                  -- The most bones of one draw call. Each one takes three rows.
function S.skin(new) return head(new)..'#define ROWS '..S.BONES*3 ..'\n'..(new and '#define COPY float(love_InstanceID)\n' or '#define COPY 0.0\n')..[[
varying highp vec3 P;        // The place in the figure and the depth.
varying highp vec4 V;        // The normal, and how open the place is to the light.
varying mediump vec3 C;      // The colour.
FLAT varying highp vec4 W;   // The side of a ship beside the figure, as in stage.lua.
FLAT varying highp float I;  // The number of the part.
extern highp float wet;
#ifdef VERTEX
attribute highp vec4 SkinNormal;
attribute highp vec4 SkinColor;
attribute highp vec4 SkinBones;
extern highp vec4 bones[ROWS];
extern highp vec4 copies[24];
extern highp float count;    // The bones of one copy.
vec4 position(mat4 m, vec4 v) {
  highp vec4 b=floor(SkinBones*255.0+0.5), n=floor(SkinNormal*255.0+0.5), place=copies[int(COPY)];
  int i=int(COPY*count+b.x+0.5)*3, j=int(COPY*count+b.y+0.5)*3;
  highp float w=SkinBones.z;
  highp vec4 r=mix(bones[i],bones[j],w), s=mix(bones[i+1],bones[j+1],w), t=mix(bones[i+2],bones[j+2],w), q=vec4(v.xyz,1.0);
  P=vec3(dot(r,q),dot(s,q),dot(t,q));
  highp vec3 a=n.xyz/127.5-1.0;
  V=vec4(normalize(vec3(dot(r.xyz,a),dot(s.xyz,a),dot(t.xyz,a))+vec3(0.0,0.0,1e-5)),SkinColor.a);
  C=SkinColor.rgb*255.0;
  I=place.z+n.w;
  highp vec2 o=floor(place.xy), e=place.xy-o;
  highp float k=floor(e.x*64.0), side=k*0.09817477;
  W=vec4(-sin(side),cos(side),e.y*512.0,(e.x*64.0-k)*128.0);
  return m*vec4(P.xy+o,0.0,1.0);
}
#endif
#ifdef PIXEL
extern Image tones;
extern Image grain;
bool behind(highp float z) {
  highp float d=W.z-W.x*P.x-W.y*(z*0.8660254+P.y*0.5), h=z*0.5-P.y*0.8660254;
  return W.w>3.0 && (d>0.0 ? h+d*0.5773503/W.y<W.w : h<W.w*0.62);
}
void effect() {
  highp float z=P.z;
  if (wet>0.5 && (z*0.5<P.y*0.8660254 || behind(z))) discard;
  // A place in a fold gets less light, so it falls to a darker tone.
  float d=dot(normalize(V.xyz),vec3(-0.46,-0.62,0.64))-(1.0-V.w)*0.9;
  vec4 c=Texel(tones,vec2(d*0.5+0.5,0.25));
  highp vec2 g=(floor(P.xy)+vec2(mod(I*7.0,64.0),mod(I*13.0,64.0)))/64.0;
  z=(z+256.0)/512.0;
  gl_FragDepth=z;
  love_Canvases[0]=vec4((C/255.0*c.a+c.rgb)*(0.9+0.16*Texel(grain,g).r),1.0);
  highp float e=clamp(z,0.0,1.0)*255.0;
  love_Canvases[1]=vec4(floor(e)/255.0,fract(e),I/255.0,1.0);
}
#endif
]] end
-- Six shades of one colour, for each angle to the light. The colour goes times the alpha of the table, and then its red, green and blue come
-- on top. Shadows move toward violet and highlights move toward warm yellow. The lower row is for parts that glow.
function S.tones()
  local rows={{.1064,9.68,7.04,14.08},{.3108,11.44,9.1,14.04},{.6072,7.44,6.36,8.88},{.8928,6.64,5.24,3.16},{1.0283,22.95,20.79,15.21},{.8832,79.05,75.64,62.31}}
  local data=love.image.newImageData(256,2,'rgba16f')
  data:mapPixel(function(x,y)
    local d=(x+.5)/128-1
    local k=y==1 and (d>.55 and 6 or 5) or d<-.32 and 1 or d<.06 and 2 or d<.36 and 3 or d<.73 and 4 or d<.92 and 5 or 6
    local r=rows[k]
    return r[2]/255,r[3]/255,r[4]/255,r[1]
  end)
  local image=love.graphics.newImage(data)
  image:setFilter('nearest','nearest') image:setWrap('clamp','clamp')
  return image
end
function S.grain()
  local data=love.image.newImageData(64,64)
  local seed=5
  data:mapPixel(function() seed=(seed*16807)%2147483647 local v=seed/2147483647 return v,v,v,1 end)
  local image=love.graphics.newImage(data)
  image:setFilter('nearest','nearest') image:setWrap('repeat','repeat')
  return image
end
return S
