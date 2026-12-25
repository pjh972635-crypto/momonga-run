// ───────── 공용 GLSL ─────────
// 도시는 평면 좌표 (x: 강을 가로지르는 방향, s: 강을 따라가는 방향, h: 높이)로 만들어지고
// 정점 셰이더가 곡선 표(uLut)를 따라 80m 블록 단위로 접는다.
export const COMMON = /* glsl */`
precision highp float; precision highp int; precision highp sampler2D;
uniform float uT;            // 0..15 초
uniform vec3 uCam;           // 시트 좌표계에서의 카메라
uniform float uFog; uniform vec3 uFogC; uniform float uCeil;
#define TAU 6.2831853
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec3 h23(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)); q+=dot(q,q.yxz+33.33); return fract((q.xxy+q.yzz)*q.zyx); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float sat(float x){ return clamp(x,0.,1.); }
`;

export const MAP = /* glsl */`
uniform sampler2D uLut;      // (z, y, theta, kappa)
uniform float uShift, uGear, uTwist, uTail;
uniform vec2 uAxis;          // 비틀림 축 (y,z)
uniform vec4 uOpen;          // x0, s0, 벌어진 거리, 반폭
vec4 lut(float s){ if(s<-2400.) return vec4(s,0.,0.,0.); float f=clamp((s+2400.)/8.,0.,849.99); int i=int(f);
  return mix(texelFetch(uLut,ivec2(i,0),0),texelFetch(uLut,ivec2(i+1,0),0),fract(f)); }
void frame(vec2 b,float rigid,out vec3 o,out mat3 F){
  float row=floor(b.y/80.);
  vec4 L=lut(b.y);
  float hr=h11(row+300.), hb=h21(floor(b/80.)+500.);
  float fold=smoothstep(.05,.42,abs(L.w)*80.)*rigid*uGear;
  float x=b.x, up=0.;
  x+=uShift*smoothstep(1.1,2.1,L.z+(hr-.5)*.6*rigid);
  // 접히는 자리: 서랍처럼 옆으로, 톱니처럼 앞뒤로
  x+=sign(b.x)*fold*(mod(row,2.)*34.+10.*hr);
  up+=fold*(24.*sin(hb*TAU+uT*TAU/15.*5.)-6.);
  // 길 열기: 행마다 다른 폭으로 양옆으로 갈라진다
  float w=1.-smoothstep(.35,1.,abs(b.y-uOpen.y)/(uOpen.w*80.)+(hr-.5)*.3*rigid);
  x+=sign(b.x-uOpen.x)*uOpen.z*w*(1.+.35*(hr-.3)*rigid);
  float c=cos(L.z), s=sin(L.z);
  vec3 N=vec3(0,c,-s), T=vec3(0,s,c), X=vec3(1,0,0);
  o=vec3(x,L.y,L.x);
  float a=uTwist*(x+480.); c=cos(a); s=sin(a);
  mat3 R=mat3(1,0,0, 0,c,s, 0,-s,c);
  vec3 ax=vec3(0,uAxis);
  o=ax+R*(o-ax); F=mat3(X,R*N,R*T); o+=F[1]*up;
}
`;

const FOG = /* glsl */`
vec3 fog(vec3 c,float d,float h){
  float f=1.-exp(-pow(d*uFog,1.35));
  vec3 fc=uFogC+vec3(.095,.045,.014)*exp(-max(h,0.)/75.);
  return mix(c,fc,f*.93);
}`;

const LIGHTS = /* glsl */`
vec3 warmCool(float r){ return r<.58?mix(vec3(1.,.47,.15),vec3(1.,.68,.33),fract(r*7.)):mix(vec3(.62,.80,1.),vec3(1.,.93,.80),fract(r*9.)); }
// 한 단계의 창문 격자
vec4 winCell(vec2 uv,vec2 cell,float seed,float lit,vec2 mar,float det,float office){
  vec2 g=uv/cell, id=floor(g), f=fract(g);
  vec3 r=h23(id+seed*vec2(17.3,41.7));
  float fl=h21(vec2(id.y,seed*91.)), p=mix(lit,fl<.45?.88:.16,office);
  float on=smoothstep(p+.02,p-.02,r.x);
  float a=smoothstep(0.,.05,f.x-mar.x)*smoothstep(0.,.05,1.-mar.x-f.x)*smoothstep(0.,.05,f.y-mar.y)*smoothstep(0.,.05,1.-mar.y*.6-f.y);
  float cov=(1.-2.*mar.x)*(1.-1.6*mar.y);
  float m=mix(a,cov,det*.35);
  float cur=mix(.65+.5*f.y,.9,det)*(det<.4&&r.z>.62&&abs(f.x-.5)<.5*(r.z-.5)?.55:1.);
  float hue=mix(r.y,h11(seed*31.+floor(id.y/3.))*.55+.42*r.y,office);
  return vec4(warmCool(hue)*(on*m*cur*(.12+2.6*r.z*r.z*r.z)),m);
}
vec4 windows(vec2 uv,vec2 cell,float seed,float lit,vec2 mar,float office,vec2 fw){
  float l=max(0.,log2(max(fw.x/cell.x,fw.y/cell.y)*3.0)), k=floor(l);
  vec4 a=winCell(uv,cell*exp2(k),seed+k*.37,lit,mar,sat(l),office);
  vec4 b=winCell(uv,cell*exp2(k+1.),seed+(k+1.)*.37,lit,mar,sat(l+1.),office);
  vec4 c=mix(a,b,l-k);
  vec3 mean=vec3(1.,.64,.34)*lit*.36*(1.-2.*mar.x)*(1.-1.6*mar.y);
  c.rgb=mix(c.rgb,mean,smoothstep(2.,6.,l)*.7);
  return c;
}
// 자동차 불빛: 15초마다 정확히 되풀이된다
float cars(float q,float dir,float id,float dens,float fw){
  q-=dir*uT*28.; float c=floor(q/14.), f=fract(q/14.)-.5;
  float r=h21(vec2(mod(c,30.),id));
  float on=step(r,dens);
  float s=on*smoothstep(.27,.06,abs(f+(r/dens-.5)*.4));
  return mix(s,dens*.34,smoothstep(5.,16.,fw));
}
`;

// ───────── 건물 + 지반 블록 (인스턴싱) ─────────
export const cityVS = COMMON+MAP+/* glsl */`
attribute vec4 iB;  // 블록 중심 x,s / 블록 안 위치 x,s
attribute vec4 iD;  // 폭, 깊이, 높이, 종류
attribute vec4 iS;  // 씨앗, 바닥 높이, 점등률, 색
uniform float uHs;
varying vec3 vP, vV, vN; varying vec2 vUv; varying vec4 vD, vS; varying vec2 vG; varying float vH;
void main(){
  vec3 o; mat3 F; frame(iB.xy,1.,o,F);
  float tail=iB.y<0.?smoothstep(0.,1.,uTail*2.2+iB.y/2000.):1.;
  float ty=iD.w; float hs=ty>8.?1.:uHs*tail;
  vec3 l=vec3(position.x*iD.x+iB.z,position.y*iD.z*hs+iS.y*hs,position.z*iD.y+iB.w);
  if(iD.w>8.) l.y=position.y*iD.z-iD.z;
  if(tail<.001) l*=0.;
  vec3 p=o+F*l;
  vP=l; vN=normal; vD=iD; vD.z*=hs; vS=iS; vG=iB.xy+l.xz; vH=l.y;
  vUv=abs(normal.x)>.5?vec2(position.z*iD.y,position.y*iD.z*hs):abs(normal.z)>.5?vec2(position.x*iD.x,position.y*iD.z*hs):l.xz;
  vV=(uCam-p)*F;
  gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.);
}`;

export const cityFS = COMMON+LIGHTS+FOG+/* glsl */`
varying vec3 vP, vV, vN; varying vec2 vUv; varying vec4 vD, vS; varying vec2 vG; varying float vH;
vec3 ground(vec3 V,float d){
  vec2 l=vP.xz, a=abs(l); vec2 fw=fwidth(vG)+1e-4;
  bool bank=abs(vG.x)<240.&&a.x>a.y-1e3&&(vG.x*l.x<0.);   // 강변 쪽 가장자리
  float rw=8.; float rx=40.-a.x, rs=40.-a.y;
  float wide=bank?17.:rw;
  float road=max(smoothstep(wide+.4,wide-.4,rx),smoothstep(rw+.4,rw-.4,rs));
  float n=vn(vG*.9)*.5+vn(vG*3.1)*.5;
  float park=step(h21(floor(vG/80.)+7.),.10);
  vec3 lot=mix(vec3(.105,.10,.098),vec3(.03,.055,.03),smoothstep(.45,.6,vn(vG*.11)+park*.4))*(.6+.7*n);
  vec3 asp=vec3(.045,.047,.052)*(.75+.5*n);
  vec3 alb=mix(lot,asp,road);
  // 차선, 횡단보도, 보도 경계
  float fd=smoothstep(1.2,.2,max(fw.x,fw.y));
  float mk=smoothstep(.22,.08,abs(rx-.3))+smoothstep(.16,.05,abs(rx-4.))*step(.5,fract(l.y/8.))+smoothstep(.22,.08,abs(rs-.3))+smoothstep(.16,.05,abs(rs-4.))*step(.5,fract(l.x/8.));
  float cw=step(8.5,rx)*step(rx,12.)*step(rs,7.5)*step(.5,fract(l.y/1.2))+step(8.5,rs)*step(rs,12.)*step(rx,7.5)*step(.5,fract(l.x/1.2));
  alb+=fd*road*vec3(.35)*sat(mk+cw);
  // 가로등 웅덩이
  vec2 q=vec2(rx-wide,mod(l.y+10.,20.)-10.), q2=vec2(rs-rw,mod(l.x+10.,20.)-10.);
  float lamp=exp(-dot(q,q)/34.)+exp(-dot(q2,q2)/34.);
  float bulb=exp(-dot(q,q)*3.)+exp(-dot(q2,q2)*3.);
  float lc=h21(floor(vG/320.));
  vec3 lcol=lc<.55?vec3(1.,.58,.22):vec3(1.,.86,.66);
  vec3 c=alb*(vec3(.10,.13,.20)+lcol*(lamp*3.6+.5));
  c+=lcol*bulb*1.6*sat(1.-max(fw.x,fw.y)*.4);
  c+=lcol*vec3(1.,.8,.6)*road*.10*smoothstep(1.,6.,max(fw.x,fw.y))*(1.+1.5*step(h11(floor(vG.x/80.+.5)*1.7),.3));
  // 자동차: 다가오면 흰빛, 멀어지면 붉은빛
  vec3 white=vec3(1.,.93,.80)*3.6, red=vec3(1.,.06,.025)*3.2;
  float dx=l.x>0.?1.:-1., ds=l.y>0.?-1.:1.;
  float e=max(fw.x,fw.y);
  float inS=step(rs,8.), inX=step(rx,8.);
  float w1=smoothstep(1.1,.2,abs(rx-2.6))+smoothstep(1.1,.2,abs(rx-6.))+(bank?smoothstep(1.1,.2,abs(rx-10.))+smoothstep(1.1,.2,abs(rx-13.5)):0.);
  float cs=cars(vG.y,dx,floor(vG.x/80.)+floor(rx/3.6)*7.+dx,bank?.62:.36,fw.y);
  float w2=smoothstep(1.1,.2,abs(rs-2.6))+smoothstep(1.1,.2,abs(rs-6.));
  float cx=cars(vG.x,ds,floor(vG.y/80.)*3.+floor(rs/3.6)*7.+ds,.28,fw.x);
  c+=mix(red,white,smoothstep(-.15,.15,V.z*dx))*w1*cs*mix(1.,1.25,sat(e*.2));
  c+=mix(red,white,smoothstep(-.15,.15,V.x*ds))*w2*cx*step(8.,rx);
  if(vS.w>.5){ // 도시를 가로지르는 대로
    float y=l.y, ay=abs(y), dr=y>0.?-1.:1.; float ln=(ay-4.)/3.7, li=floor(ln), lf=abs(fract(ln)-.5)*3.7;
    float in_=step(4.,ay)*step(ay,30.); float fx=fwidth(vG.x)+1e-4, fy=fwidth(y)+1e-4;
    c=mix(vec3(.03,.05,.03),vec3(.05,.052,.058),in_)*(vec3(.12,.15,.22)+lcol*1.3);
    c+=vec3(.3)*in_*smoothstep(1.6,1.8,lf)*step(.5,fract(vG.x/8.))*sat(1.-fy);
    float tr=cars(vG.x,dr,li*7.+dr*3.+floor(vG.y/80.),.62,fx)*smoothstep(1.3,.3,mix(lf,.6,sat(fy*.3)));
    c+=mix(red,white,smoothstep(-.15,.15,V.x*dr))*in_*(tr*1.15);
    float lx=abs(fract(vG.x/24.)-.5)*24.; float lm=exp(-(lx*lx+pow(ay-32.,2.))*.5)+exp(-(lx*lx+y*y)*.5); c+=vec3(1.,.66,.32)*(lm*5.+.35*exp(-lx*lx/60.)*exp(-pow(ay-30.,2.)/60.));
  }
  return c;
}
void main(){
  float d=length(vV); vec3 V=vV/d, N=normalize(vN); float ty=vD.w; vec3 c;
  if(ty>8.){
    if(N.y>.5) c=ground(V,d);
    else if(N.y<-.5){ // 블록 밑면: 철골 격자와 작업등
      vec2 g=abs(fract(vP.xz/20.)-.5); float b=smoothstep(.42,.47,max(g.x,g.y));
      c=vec3(.05,.056,.07)*(.5+b*1.3)+vec3(1.,.6,.28)*.9*smoothstep(.10,.02,length(g))+vec3(.03,.05,.08);
      vec2 e=40.-abs(vP.xz); c+=vec3(.35,.6,1.)*.5*smoothstep(1.6,.4,min(e.x,e.y));
    } else {        // 잘린 땅의 단면: 아스팔트, 콘크리트, 지하 공간
      float y=-vP.y; float u=vUv.x;
      float st=vn(vec2(u*.35,y*1.7));
      c=mix(vec3(.16,.155,.15),vec3(.12,.09,.07),smoothstep(3.,16.,y))*(.45+.6*st);
      float slab=step(6.5,y)*step(y,14.);
      vec2 g=vec2(fract(u/8.),(y-6.5)/7.5);
      float bay=slab*step(.08,g.x)*step(.12,g.y)*step(g.y,.86);
      c=mix(c,mix(vec3(1.,.72,.42),vec3(.7,.88,1.),step(.6,h11(floor(u/40.)+vS.x*50.)))*(.16+.8*exp(-14.*pow(g.y-.2,2.)))*(.6+.4*step(.03,abs(fract(u/2.)-.5)))*(.4+.8*h11(floor(u/8.)+vS.x*9.)),bay);
      c+=vec3(1.,.55,.25)*1.3*smoothstep(.5,.1,abs(y-.5));
      c+=vec3(.5,.75,1.)*.6*smoothstep(.35,.1,abs(y-20.));
    }
  } else {
    float seed=vS.x; vec2 fw=fwidth(vUv)+1e-4;
    float side=1.-abs(N.y);
    // 어두워도 형태가 읽히도록 면마다 다른 하늘빛과 거리에서 올라오는 빛
    vec3 sky=vec3(.20,.26,.40)*(.55+.45*N.y)+vec3(.20,.24,.34)*sat(dot(N,normalize(vec3(-.55,.5,-.65))));
    vec3 street=vec3(1.,.60,.30)*(.55*exp(-max(vH,0.)/16.)+.16*exp(-max(vH,0.)/90.));
    vec3 ceilL=vec3(.55,.48,.42)*uCeil*(.25+.3*N.y);
    vec3 irr=sky+street*side+ceilL;
    irr*=.52; vec3 alb,em=vec3(0.),refl=vec3(0.);
    if(N.y>.5){
      vec2 l=vP.xz; vec2 half_=vD.xy*.5; vec2 q=half_-abs(vUv-vec2(0.));
      float n=vn(vG*1.3);
      alb=mix(vec3(.16,.165,.17),vec3(.12,.19,.15),step(.7,fract(seed*13.)))*(.6+.6*n);
      vec2 g=fract(vG/6.)-.5; float ac=step(.62,h21(floor(vG/6.)))*step(max(abs(g.x),abs(g.y)),.32);
      alb=mix(alb,vec3(.33,.34,.36),ac);
      em=vec3(0.);
      irr*=1.25;
    } else {
      float W=abs(N.x)>.5?vD.y:vD.x; float top=vD.z-vUv.y;
      if(ty<.5){ // 아파트: 똑같은 발코니 창, 층 띠, 계단실
        bool end=W<20.;
        alb=vec3(.44,.43,.42)*(.86+.14*step(.5,fract(seed*3.)));
        float band=smoothstep(.12,.05,abs(fract(vUv.y/2.9)-.04)); alb*=1.-.35*band*sat(1.-fw.y);
        if(end){ float s=smoothstep(.2,.0,abs(abs(vUv.x)-1.2)-.7); alb=mix(alb,mix(vec3(.18,.32,.46),vec3(.52,.27,.16),step(.5,vS.w)),step(.0,vUv.x)*.8);
          vec4 w=windows(vUv+vec2(1.3,0.),vec2(2.6,2.9),seed,.55,vec2(.2,.25),0.,fw); em=w.rgb*s*1.6; }
        else {
          vec4 w=windows(vUv,vec2(3.6,2.9),seed,vS.z,vec2(.08,.19),0.,fw);
          float core=smoothstep(.5,.3,abs(fract(vUv.x/14.4+.5)-.5)*14.4-1.0);
          em=w.rgb*1.75*(1.-core)+core*vec3(1.,.86,.62)*.55*(.4+.6*step(.4,fract(vUv.y/2.9)));
          alb=mix(alb,vec3(.05,.06,.08),w.a*.8*(1.-core));
          refl=vec3(w.a*.25);
        }
        em+=vec3(1.,.74,.42)*.7*smoothstep(1.,.2,abs(top-.8))*step(.6,vS.w);
      } else if(ty<1.5){ // 유리 고층
        float fl=3.9; vec2 cell=vec2(1.7+fract(seed*5.)*1.6,fl);
        vec4 w=windows(vUv,cell,seed,vS.z,vec2(.045,.09),1.,fw);
        em=w.rgb*1.5; alb=vec3(.10,.12,.15);
        float mull=1.-w.a; alb=mix(vec3(.022,.03,.042),vec3(.25,.27,.30),mull*.75);
        refl=vec3(1.)*mix(.3,1.,w.a);
        // 세로 핀 조명과 옥상 왕관
        float fin=step(.55,fract(seed*7.))*smoothstep(.55,.15,abs(abs(vUv.x)-W*.5+.7));
        vec3 ac=fract(seed*11.)<.5?vec3(.65,.85,1.):vec3(1.,.8,.52);
        em+=ac*fin*(.7+.5*sat(vUv.y/vD.z));
        em+=ac*(step(.68,fract(seed*3.7))*1.5*smoothstep(1.7,.6,abs(top-2.2)));
      } else { // 저층 상가와 주택
        vec3 brick=mix(vec3(.30,.19,.14),vec3(.34,.33,.31),step(.45,vS.w)); alb=brick*(.8+.3*vn(vUv*1.5));
        vec4 w=windows(vUv,vec2(2.7,3.2),seed,vS.z,vec2(.2,.24),0.,fw);
        em=w.rgb*1.7; alb=mix(alb,vec3(.05),w.a*.8); refl=vec3(w.a*.3);
        // 1층 상점 불빛과 글자 없는 간판 띠
        float r=h21(vec2(floor(vUv.x/5.),floor(seed*999.)));
        vec3 sg=r<.3?vec3(1.,.72,.42):r<.5?vec3(.9,.95,1.):r<.62?vec3(1.,.18,.14):r<.74?vec3(.2,.7,1.):r<.82?vec3(.2,1.,.55):vec3(1.,.55,.2);
        if(vS.y<.5){ em=mix(em,vec3(1.,.84,.62)*1.3*(.5+r),smoothstep(3.,2.8,vUv.y)*step(.3,vUv.y)*step(.12,fract(vUv.x/5.)));
        em+=sg*1.5*step(.45,r+.2)*smoothstep(.65,.45,abs(vUv.y-3.8))*step(.06,fract(vUv.x/5.)); }
      }
      alb*=mix(.55,1.,sat(vH/9.));
    }
    c=alb*irr;
    if(refl.x>0.){ // 맞은편 도시가 비치는 유리
      vec3 R=reflect(-V,N); float f=.055+.945*pow(1.-sat(dot(N,V)),5.);
      float t=46.; vec3 hp=vec3(vG.x,vH,vG.y)+R*t/max(.25,abs(dot(R,N)));
      vec2 ruv=abs(N.x)>.5?hp.zy:hp.xy; ruv.x+=.25*sin(vUv.y*.9+seed*20.);
      vec2 rf=fw*2.2+.12;
      vec3 rw=windows(ruv,vec2(3.,3.6),floor(ruv.x/34.)*.13+.7,.42,vec2(.12,.16),.4,rf).rgb*step(.18,fract(ruv.x/34.));
      float hz=sat(R.y*1.6);
      vec3 env=mix(rw*1.5+vec3(.10,.085,.075),mix(vec3(.10,.13,.2),vec3(.34,.27,.21)*(.5+vn(ruv*.12)),uCeil),smoothstep(.05,.7,hz));
      c+=env*refl*(f*1.0+.10);
    }
    float bv=h11(seed*77.7+3.); em*=ty<.5?.55+.75*bv:.22+1.75*bv*bv; if(N.y<.5) em*=mix(1.25,.8,sat(vH/170.));
    em*=.55+.95*smoothstep(.2,.8,vn(vG/210.+9.));
    c+=em;
    if(ty>.5&&ty<1.5&&vD.z>90.){ // 항공 장애등
      float bl=.35+.65*smoothstep(.2,.9,sin(uT*TAU/15.*8.+seed*30.));
      float top=vD.z-vH+vS.y; vec2 cn=vD.xy*.5-abs(vP.xz); 
      c+=vec3(1.,.05,.03)*5.*bl*exp(-dot(cn,cn)*.9)*exp(-top*top*.35);
    }
  }
  c=fog(c,d,vH);
  gl_FragColor=vec4(c,1.);
}`;

// ───────── 한강 ─────────
export const riverVS = COMMON+MAP+/* glsl */`
varying vec2 vG; varying vec3 vV; varying float vA;
void main(){ vec3 o; mat3 F; frame(vec2(position.x,position.z),0.,o,F);
  vec3 p=o+F[1]*(-5.); vG=position.xz; vV=(uCam-p)*F; vA=position.z<0.&&uTail<.02?0.:1.;
  gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.); }`;
export const riverFS = COMMON+LIGHTS+FOG+/* glsl */`
varying vec2 vG; varying vec3 vV; varying float vA; uniform float uGlow;
vec3 bank(vec3 P,vec3 r){
  float sd=r.x>0.?1.:-1.; float dd=(166.-sd*P.x)/max(abs(r.x),.03);
  float s=P.z+r.z*dd, h=r.y*dd; vec3 c=vec3(0.);
  float far=exp(-dd/900.);
  // 강변도로 가로등과 아파트 불빛
  float id=floor(s/22.), f=abs(fract(s/22.)-.5)*22.; float k=h21(vec2(id,sd));
  c+=mix(vec3(1.,.52,.18),vec3(1.,.82,.6),step(.6,k))*(.7+k)*2.6*smoothstep(4.2,.6,f)*smoothstep(26.,3.,h);
  float i2=floor(s/7.); vec3 q=h23(vec2(i2,sd*3.+floor(h/16.)));
  c+=warmCool(q.y)*q.x*q.x*1.35*smoothstep(.5,.2,abs(fract(s/7.)-.5))*smoothstep(95.,35.,h);
  c+=vec3(.16,.10,.06)*smoothstep(130.,0.,h);
  // 다리 불빛 (550m 간격)
  float b=(P.z+1900.)/550.; float nb=r.z>0.?ceil(b):floor(b); float db=(nb*550.-1900.-P.z)/(abs(r.z)<.02?.02:r.z);
  float bx=P.x+r.x*db, bh=r.y*db;
  if(db>0.&&abs(bx)<166.) c=mix(c,vec3(0.),.35*smoothstep(30.,14.,bh)),
    c+=mix(vec3(1.,.72,.36),mod(nb,2.)<.5?vec3(.35,.65,1.):vec3(1.,.4,.3),.35)*2.3*smoothstep(4.2,.2,abs(fract(bx/16.)-.5)*16.)*smoothstep(64.,4.,bh)*smoothstep(0.,7.,bh+2.)*exp(-db/700.);
  return c*(.27+.53*far);
}
void main(){
  if(vA<.5) discard;
  float d=length(vV); vec3 V=vV/d; bool under=V.y<0.; if(under) V.y=-V.y;
  float t=uT*TAU/15.; float lod=1./(1.+d/170.);
  vec2 p=vG; vec2 g=vec2(0.);
  // 15초 주기 물결
  vec2 fl=vec2(0.,uT*8.);
  float e=.35;
  #define W(q) (vn((q)*.09+vec2(sin(t),cos(t))*.5)*2.2+vn((q)*.31+vec2(cos(t*2.),sin(t*3.))*.6)*1.0+vn((q)*.9+vec2(sin(t*4.),cos(t*3.))*.7)*.4)
  float a0=W(p); g=vec2(W(p+vec2(e,0))-a0,W(p+vec2(0,e))-a0)/e;
  float amp=mix(.02,.15,lod)*smoothstep(3200.,500.,d);
  vec3 N=normalize(vec3(-g.x*amp,1.,-g.y*amp));
  float cs=sat(dot(N,V)); float f=.04+.96*pow(1.-cs,4.);
  vec3 P=vec3(vG.x,0.,vG.y); vec3 c=vec3(0.);
  for(int i=0;i<4;i++){ // 거친 수면이 빛을 세로로 길게 늘인다
    float j=(float(i)-1.5); vec3 n2=normalize(N+vec3(0.,0.,0.)-V*vec3(1.,0.,1.)*j*.045*(1.+cs));
    vec3 r=reflect(-V,n2); r.y=abs(r.y)+.004; c+=bank(P,r)*.25; }
  vec3 rr=reflect(-V,N);
  // 머리 위 도시가 물에 비친다
  vec2 cp=(P.xz+rr.xz/max(rr.y,.2)*260.); vec3 q=h23(floor(cp/9.)); float lf=smoothstep(900.,250.,d);
  vec3 ce=warmCool(q.y)*pow(q.x,5.)*2.2*lf*(.4+vn(cp*.02))+vec3(.10,.085,.075)*(.5+vn(cp*.01));
  vec3 sky=mix(vec3(.055,.075,.12),ce,uCeil);
  c=c*(.30+1.0*f)+sky*(f+.12);
  c+=vec3(.010,.026,.042)*(1.+2.*lod);
  float edge=160.-abs(vG.x); c+=vec3(.55,.28,.09)*exp(-edge/9.)*(1.+uGlow*2.);
  c+=uGlow*(mix(vec3(.03,.12,.25),vec3(.66,.35,.12),exp(-edge/45.))*(.55+.9*vn(vec2(vG.x*.03,vG.y*.012-uT*.8))));
  if(under) c=vec3(.02,.06,.10)+c*.5;
  gl_FragColor=vec4(fog(c,d,0.),1.);
}`;

// ───────── 다리, 산, 타워 (정적 메시) ─────────
export const lmVS = COMMON+MAP+/* glsl */`
attribute vec3 aC;  // 블록 중심 x,s, 강체 여부
attribute vec4 aM;  // 종류, 발광, u, v
attribute vec3 aK;
uniform float uSink;
varying vec3 vP,vV,vN,vK; varying vec4 vM; varying vec2 vG;
void main(){ vec3 o; mat3 F; vec3 l=position; vec2 b=aC.xy;
  if(aC.z<.5){ b+=l.xz; l.xz=vec2(0.); }
  frame(b,0.,o,F);
  if(aM.x>2.5&&aM.x<3.5) l.y-=uSink;
  if(b.y<0.) l*=smoothstep(0.,1.,uTail*2.2+b.y/2000.);
  vec3 p=o+F*l; vP=position; vN=normal; vK=aK; vM=aM; vG=aC.xy+position.xz; vV=(uCam-p)*F;
  gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.); }`;
export const lmFS = COMMON+LIGHTS+FOG+/* glsl */`
varying vec3 vP,vV,vN,vK; varying vec4 vM; varying vec2 vG;
void main(){
  float d=length(vV); vec3 V=vV/d, N=normalize(vN); if(dot(N,V)<0.&&vM.x>3.5&&vM.x<4.5) N=-N; float ty=vM.x; vec3 c;
  vec3 irr=vec3(.20,.26,.40)*(.6+.4*N.y)+vec3(.22,.26,.36)*sat(dot(N,normalize(vec3(-.55,.5,-.65))))+vec3(1.,.6,.3)*.18+vec3(.3,.26,.22)*uCeil;
  irr*=.55; if(ty<.5){ c=vK*irr+vK*vM.y*(.55+.45*vn(vP.xz*.4+vP.y*.5)); }
  else if(ty<1.5){ c=vK*vM.y; }
  else if(ty<2.5){ // 상판
    if(N.y>.5){ float u=vM.z, v=vM.w, w=vK.x; vec2 fw=fwidth(vec2(u,v))+1e-4;
      c=vec3(.05,.052,.058)*(irr*1.2+vec3(1.,.7,.4)*1.6);
      float ln=0.; for(int i=0;i<3;i++){ float q=2.6+float(i)*3.6; float m=smoothstep(1.4,.2,abs(abs(v)-q)); float dr=v>0.?1.:-1.;
        float a=cars(u,dr,float(i)+dr*5.+vK.y,.55,fw.x); float va=vK.z>.5?V.z:V.x;
        c+=mix(vec3(1.,.06,.025)*3.2,vec3(1.,.93,.8)*3.6,smoothstep(-.15,.15,va*dr))*m*a; }
      c+=vec3(.4)*smoothstep(.25,.1,abs(v))*sat(1.-fw.y);
    } else if(N.y<-.5){ vec2 g=abs(fract(vP.xz/vec2(10.,6.))-.5); c=vec3(.16,.165,.18)*(irr+vec3(1.,.62,.32)*.45)*(.55+.7*smoothstep(.36,.44,max(g.x,g.y))); }
    else c=vec3(.3,.3,.31)*irr+vec3(1.,.66,.3)*.9*smoothstep(.35,.1,abs(vP.y-vM.y));
  } else if(ty<3.5){ // 롯데월드타워
    vec2 uv=vM.zw, fw=fwidth(uv)+1e-4; float H=uv.y/520.;
    vec4 w=windows(uv,vec2(2.6,4.4),.37,.52,vec2(.05,.10),.75,fw);
    c=vec3(.10,.125,.16)*irr*1.3+w.rgb*1.05*smoothstep(.93,.85,H);
    vec3 R=reflect(-V,N); float f=.06+.94*pow(1.-sat(dot(N,V)),4.);
    c+=(vec3(.24,.27,.34)*(.5+.5*R.y)+vec3(.5,.36,.24)*vn(R.xz*14.+uv*.03)*.5)*(f+.15);
    c+=vec3(.85,.93,1.)*1.3*vK.x*(.35+.9*smoothstep(.1,1.,H));          // 세로 이음선
    c+=vec3(.75,.88,1.)*(.75*smoothstep(.86,.97,H)*(.55+.45*step(.35,fract(uv.y/3.))));
    c+=vec3(.6,.8,1.)*.5*smoothstep(.6,.2,abs(fract(uv.y/44.)*44.-2.))*sat(1.5-fw.y*.5);
  } else if(ty<4.5){ // 남산
    float n=vn(vG*.16)*.6+vn(vG*.45)*.4; vec3 al=mix(vec3(.026,.040,.032),vec3(.075,.092,.062),n);
    c=al*irr*2.6; float path=smoothstep(.035,.0,abs(vn(vG*.011+4.)-.5)); 
    vec2 q=mod(vG,14.)-7.; c+=vec3(1.,.62,.28)*(path*.35+path*2.2*exp(-dot(q,q)*.12));
    c+=vec3(1.,.70,.40)*.42*exp(-pow(length(vP.xz)/85.,2.))*(.5+n);
  } else { // N서울타워
    float l=.62+.38*sat(dot(N,normalize(vec3(-.5,.3,-.8)))*.5+.5);
    c=vK*vM.y*l*(.85+.15*step(.2,fract(vP.y/4.)));
  }
  gl_FragColor=vec4(fog(c,d,max(vP.y,0.)),1.);
}`;

// ───────── 접히지 않은 먼 서울 ─────────
export const farVS = COMMON+/* glsl */`
varying vec3 vW; void main(){ vW=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`;
export const farFS = COMMON+LIGHTS+FOG+/* glsl */`
varying vec3 vW;
void main(){
  vec3 vv=uCam-vW; float d=length(vv); vec3 V=vv/d; vec2 p=vW.xz; if(p.x>-2395.&&p.x<1435.&&p.y>-2395.&&p.y<0.) discard; vec2 fw=fwidth(p)+1e-3; float e=max(fw.x,fw.y);
  vec2 a=abs(fract(p/160.+.5)-.5)*160.;
  vec3 c=vec3(.035,.04,.055);
  float wd=max(5.,e*.7);
  float rd=smoothstep(wd,0.,a.x)+smoothstep(wd,0.,a.y); c+=vec3(1.,.56,.24)*rd*.55*min(1.,8./wd);
  float l=max(0.,log2(e/7.)); float k=exp2(floor(l)); vec2 id=floor(p/(18.*k)); vec3 q=h23(id); vec2 f=fract(p/(18.*k))-.5;
  c+=warmCool(q.y)*pow(q.x,3.)*1.5*smoothstep(.42,.1,length(f))*(.35+.9*vn(p*.004));
  float hole=step(-2400.,p.x)*step(p.x,1440.)*step(0.,p.y)*step(p.y,4400.); c=mix(c,vec3(.02,.028,.045),hole);
  float riv=step(abs(p.x),160.)*step(p.y,-2400.); c=mix(c,vec3(.03,.045,.07)+vec3(1.,.6,.3)*.12*vn(vec2(p.x*.2,p.y*.004)),riv);
  gl_FragColor=vec4(fog(c,d,0.),1.);
}`;

export const skyVS = `varying vec3 vD; void main(){ vD=position; vec4 p=projectionMatrix*vec4(mat3(viewMatrix)*mat3(modelMatrix)*position,1.); gl_Position=p.xyww; }`;
export const skyFS = COMMON+/* glsl */`
varying vec3 vD; void main(){ vec3 r=normalize(vD); float y=r.y;
  vec3 c=mix(uFogC+vec3(.05,.028,.012),vec3(.020,.030,.062),smoothstep(-.05,.65,y));
  float n=vn(r.xz/(abs(y)+.35)*2.2)*.6+vn(r.xz/(abs(y)+.35)*5.5)*.4;
  c+=vec3(.075,.052,.045)*smoothstep(.40,.85,n)*smoothstep(-.1,.3,y);
  c=mix(c,uFogC*.9,smoothstep(0.,-.3,y));
  gl_FragColor=vec4(c,1.); }`;

// ───────── 후처리 ─────────
export const fsVS = `varying vec2 vUv; void main(){ vUv=position.xy*.5+.5; gl_Position=vec4(position.xy,0.,1.); }`;
export const blurFS = /* glsl */`precision highp float; varying vec2 vUv; uniform sampler2D tC,tD; uniform mat4 uInv,uPrev; uniform vec2 uRes; uniform float uAmt;
void main(){ float z=texture2D(tD,vUv).r; vec4 w=uInv*vec4(vec3(vUv,z)*2.-1.,1.); vec4 q=uPrev*vec4(w.xyz/w.w,1.);
  vec2 v=q.w>0.?(vUv-(q.xy/q.w*.5+.5))*uAmt:vec2(0.); float L=length(v); v*=min(1.,.032/max(L,1e-5));
  float j=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))-.5; vec3 c=vec3(0.);
  for(int i=0;i<9;i++){ float t=(float(i)+j)/8.-.5; c+=min(texture2D(tC,clamp(vUv+v*t,vec2(.001),vec2(.999))).rgb,vec3(14.)); }
  gl_FragColor=vec4(c/9.,1.); }`;
export const downFS = `precision highp float; varying vec2 vUv; uniform sampler2D tC; uniform vec2 uPx; uniform float uTh;
void main(){ vec3 s=texture2D(tC,vUv).rgb*4.; for(int i=0;i<4;i++){ vec2 o=vec2(i<2?-1.:1.,(i==0||i==2)?-1.:1.); s+=texture2D(tC,vUv+o*uPx).rgb; } s/=8.;
  if(uTh>0.){ float l=max(s.r,max(s.g,s.b)); s*=max(0.,l-uTh)/max(l,1e-4); s=min(s,vec3(6.)); } gl_FragColor=vec4(s,1.); }`;
export const upFS = `precision highp float; varying vec2 vUv; uniform sampler2D tC,tB; uniform vec2 uPx; uniform float uK;
void main(){ vec3 s=vec3(0.); for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++) s+=texture2D(tC,vUv+vec2(x,y)*uPx).rgb*float((2-x*x)*(2-y*y)); gl_FragColor=vec4(texture2D(tB,vUv).rgb+s/16.*uK,1.); }`;
export const outFS = /* glsl */`precision highp float; varying vec2 vUv; uniform sampler2D tC,tB; uniform float uT,uAsp,uExp;
vec3 aces(vec3 v){ v=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777)*v; vec3 a=v*(v+.0245786)-.000090537,b=v*(.983729*v+.432951)+.238081;
  return clamp(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*(a/b),0.,1.); }
void main(){ vec2 q=(vUv-.5)*vec2(uAsp,1.); float r=dot(q,q); vec2 ca=(vUv-.5)*r*.0022;
  vec3 c=vec3(texture2D(tC,vUv+ca).r,texture2D(tC,vUv).g,texture2D(tC,vUv-ca).b)+texture2D(tB,vUv).rgb*.10;
  c*=uExp*(1.-.22*smoothstep(.2,1.1,r)); c=aces(c); c=pow(c,vec3(1./2.2)); c=mix(c,c*c*(3.-2.*c),.38);
  float l=dot(c,vec3(.3,.6,.1)); c=mix(vec3(l),c,1.2); c+=vec3(-.004,.002,.014)*(1.-l);
  float n=fract(sin(dot(gl_FragCoord.xy+fract(uT)*91.,vec2(12.9898,78.233)))*43758.5453)-.5; c+=n*.018;
  gl_FragColor=vec4(c,1.); }`;
