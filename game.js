{
const $=id=>document.getElementById(id);
const cv=$('cv'),ctx=cv.getContext('2d');
const INK='#3b3f58';
const clamp=(v,a,b)=>v<a?a:v>b?b:v, lerp=(a,b,t)=>a+(b-a)*t;
const R=(a,b)=>a+Math.random()*(b-a);
// ================= data =================
const SKINS=[
 {id:'basic',name:'기본 모몽가',price:0},
 {id:'smug',name:'새침 모몽가',price:300},
 {id:'roll',name:'데굴데굴 모몽가',price:500},
 {id:'baseball',name:'야구 모몽가',price:800},
 {id:'baby',name:'아기 모몽가',price:1000},
 {id:'kinder',name:'소풍 모몽가',price:0,ach:'combo20'},
 {id:'maid',name:'메이드 모몽가',price:1800},
 {id:'devil',name:'마법소녀 모몽가',price:2500},
 {id:'runner',name:'질주 모몽가',price:0,ach:'noshield'},
];
// rig: tail = [centerU, centerV, rootU, rootV, radius] (texture coords), soft = deform strength
const RIG={
 basic:{tail:[.55,.86,.5,.7,.3],soft:1}, smug:{tail:[.84,.62,.68,.62,.28],soft:1},
 roll:{tail:[.76,.16,.62,.36,.28],soft:1}, baseball:{tail:[.88,.46,.74,.5,.24],soft:1},
 baby:{tail:null,soft:1}, kinder:{tail:null,soft:1}, maid:{tail:[.12,.56,.3,.52,.26],soft:1},
 devil:{tail:[.88,.46,.74,.46,.22],soft:1}, runner:{tail:[.88,.66,.74,.6,.26],soft:1},
};
const FR={"baby_hurt":{"w":232,"h":212,"ax":0.4989,"eyes":[],"k":1.2209},"baby_jump":{"w":244,"h":252,"ax":0.4999,"eyes":[[0.41,0.44,0.06,0.04],[0.7,0.44,0.06,0.04]],"k":1.025},"baby_right":{"w":266,"h":240,"ax":0.5246,"eyes":[[0.5019,0.4688,0.0963,0.0816],[0.765,0.45,0.0822,0.0785]],"k":1.0},"baby_run":{"w":244,"h":244,"ax":0.5142,"eyes":[[0.5164,0.4672,0.1025,0.0773],[0.7889,0.4775,0.0845,0.0743]],"k":1.041},"baby_slide":{"w":242,"h":208,"ax":0.5039,"eyes":[[0.4339,0.5601,0.1033,0.0871],[0.7314,0.601,0.0981,0.0837]],"k":1.2081},"baseball_hurt":{"w":268,"h":226,"ax":0.5208,"eyes":[],"k":1.0415},"baseball_jump":{"w":294,"h":284,"ax":0.5172,"eyes":[[0.517,0.456,0.085,0.074],[0.7772,0.419,0.0744,0.0715]],"k":0.9556},"baseball_right":{"w":282,"h":288,"ax":0.5447,"eyes":[[0.83,0.43,0.03,0.05]],"k":1.0},"baseball_run":{"w":284,"h":266,"ax":0.5222,"eyes":[[0.632,0.4624,0.0858,0.0763],[0.8908,0.4699,0.0704,0.0709]],"k":1.06},"baseball_slide":{"w":320,"h":238,"ax":0.5189,"eyes":[[0.43,0.39,0.04,0.04,1],[0.66,0.4,0.04,0.04,1]],"k":0.9614},"basic_hurt":{"w":234,"h":218,"ax":0.553,"eyes":[],"k":1.061},"basic_jump":{"w":234,"h":234,"ax":0.5173,"eyes":[[0.7,0.39,0.05,0.05,1],[0.84,0.4,0.04,0.05,1]],"k":1.085},"basic_run0":{"w":352,"h":224,"ax":0.4728,"eyes":[[0.51,0.54,0.042,0.045],[0.74,0.54,0.042,0.045]],"k":1.011},"basic_run1":{"w":318,"h":270,"ax":0.5321,"eyes":[[0.69,0.46,0.05,0.05,1],[0.8,0.45,0.04,0.05,1]],"k":0.968},"basic_run2":{"w":292,"h":278,"ax":0.5027,"eyes":[[0.4127,0.4371,0.0706,0.0548],[0.649,0.446,0.0792,0.0574]],"k":1.0},"basic_run3":{"w":350,"h":264,"ax":0.4976,"eyes":[[0.62,0.54,0.045,0.045]],"k":0.893},"basic_slide":{"w":314,"h":144,"ax":0.4647,"eyes":[[0.17,0.74,0.045,0.07],[0.345,0.73,0.045,0.07]],"k":1.096},"devil_hurt":{"w":284,"h":214,"ax":0.4849,"eyes":[],"k":1.086},"devil_jump":{"w":324,"h":260,"ax":0.5417,"eyes":[[0.3,0.53,0.08,0.05,1],[0.58,0.53,0.08,0.05,1]],"k":1.051},"devil_right":{"w":368,"h":306,"ax":0.491,"eyes":[[0.3587,0.4902,0.0747,0.0711],[0.5965,0.4493,0.0798,0.0687]],"k":1.0},"devil_run":{"w":356,"h":260,"ax":0.4668,"eyes":[[0.2388,0.5731,0.0667,0.0725],[0.4537,0.5154,0.0755,0.0781]],"k":1.084},"devil_slide":{"w":398,"h":230,"ax":0.5652,"eyes":[[0.6432,0.6804,0.066,0.0662],[0.8392,0.6696,0.0597,0.0693]],"k":1.046},"maid_hurt":{"w":256,"h":176,"ax":0.5277,"eyes":[],"k":1.107},"maid_jump":{"w":336,"h":268,"ax":0.5205,"eyes":[[0.42,0.38,0.06,0.04,1],[0.62,0.38,0.06,0.04,1]],"k":0.987},"maid_right":{"w":274,"h":260,"ax":0.5042,"eyes":[[0.6296,0.4635,0.057,0.0418],[0.8431,0.4577,0.0456,0.039]],"k":1.0},"maid_run":{"w":350,"h":264,"ax":0.5162,"eyes":[[0.5129,0.4545,0.0696,0.0604],[0.73,0.4564,0.0661,0.0577]],"k":0.918},"maid_slide":{"w":326,"h":206,"ax":0.4835,"eyes":[[0.589,0.6432,0.0729,0.0739],[0.8098,0.6578,0.0652,0.0669]],"k":1.004},"runner_dash":{"w":354,"h":206,"ax":0.5239,"eyes":[[0.6963,0.4078,0.0547,0.0704]],"k":1.026},"_basic":{"w":154,"h":220,"ax":0.5,"eyes":[[0.3604,0.3477,0.1096,0.0494],[0.6753,0.3818,0.1055,0.0461]]},"_smug":{"w":220,"h":195,"ax":0.5,"eyes":[[0.33,0.52,0.075,0.05],[0.6,0.52,0.075,0.05]]},"_roll":{"w":207,"h":220,"ax":0.5,"eyes":[[0.4,0.67,0.07,0.05],[0.63,0.7,0.07,0.05]]},"_kinder":{"w":240,"h":239,"ax":0.5,"eyes":[[0.3438,0.4854,0.0964,0.091],[0.6458,0.4958,0.0938,0.094]]},"_runner":{"w":240,"h":239,"ax":0.5,"eyes":[[0.39,0.43,0.075,0.045],[0.59,0.44,0.075,0.045]]},"baseball_r0":{"w":352,"h":224,"ax":0.4728,"eyes":[[0.51,0.54,0.042,0.045],[0.74,0.54,0.042,0.045]],"k":1.011},"baseball_r1":{"w":318,"h":270,"ax":0.5321,"eyes":[[0.69,0.46,0.05,0.05,1],[0.8,0.45,0.04,0.05,1]],"k":0.968},"baseball_r2":{"w":292,"h":278,"ax":0.5027,"eyes":[[0.4127,0.4371,0.0706,0.0548],[0.649,0.446,0.0792,0.0574]],"k":1.0},"baseball_r3":{"w":350,"h":264,"ax":0.4976,"eyes":[[0.62,0.54,0.045,0.045]],"k":0.893},"baby_r0":{"w":352,"h":224,"ax":0.4728,"eyes":[[0.51,0.54,0.042,0.045],[0.74,0.54,0.042,0.045]],"k":1.011},"baby_r1":{"w":318,"h":270,"ax":0.5321,"eyes":[[0.69,0.46,0.05,0.05,1],[0.8,0.45,0.04,0.05,1]],"k":0.968},"baby_r2":{"w":292,"h":278,"ax":0.5027,"eyes":[[0.4127,0.4371,0.0706,0.0548],[0.649,0.446,0.0792,0.0574]],"k":1.0},"baby_r3":{"w":350,"h":264,"ax":0.4976,"eyes":[[0.62,0.54,0.045,0.045]],"k":0.893},"baby_j":{"w":234,"h":234,"ax":0.5173,"eyes":[[0.7,0.39,0.05,0.05,1],[0.84,0.4,0.04,0.05,1]],"k":1.085}};
const ANIM={
 basic:{idle:'basic_run2',run:['basic_run0','basic_run1','basic_run2','basic_run3'],jump:'basic_jump',slide:'basic_slide',hurt:'basic_hurt'},
 runner:{idle:'runner_dash',ref:'basic_run2',run:['runner_dash','basic_run3','runner_dash','basic_run2'],jump:'basic_jump',slide:'basic_slide',hurt:'basic_hurt'},
 // baseball: the master (basic) 4-frame run with the costume baked on; own jump/slide/hurt poses from its board
 baseball:{idle:'baseball_r2',ref:'basic_run2',run:['baseball_r0','baseball_r1','baseball_r2','baseball_r3'],jump:'baseball_jump',slide:'baseball_slide',hurt:'baseball_hurt',slideH:90,slideU:1},
 // baby: master run + jump with onesie/curl/ear stitches baked on (white tail); own blanket slide & crying pose
 baby:{idle:'baby_r2',ref:'basic_run2',run:['baby_r0','baby_r1','baby_r2','baby_r3'],jump:'baby_j',slide:'baby_slide',hurt:'baby_hurt',slideH:90,slideU:1},
 // maid: original outfit art (idle picture's eyes repainted from the run frame)
 maid:{idle:'maid_right',run:['maid_run','maid_right'],jump:'maid_jump',slide:'maid_slide',hurt:'maid_hurt',slideH:90,slideU:1},
 devil:{idle:'devil_right',run:['devil_run','devil_right'],jump:'devil_jump',slide:'devil_slide',hurt:'devil_hurt',slideH:90,slideU:1},
 smug:{idle:'_smug',proc:1},roll:{idle:'_roll',proc:1},kinder:{idle:'_kinder',proc:1},
};
const FIMG={};
for(const k in FR){const i=new Image();i.src=k[0]==='_'?'assets/'+k.slice(1)+'.png':'assets/f/'+k+'.png';FIMG[k]=i}
const FRIG={tail:[.13,.6,.3,.58,.24],soft:1},NOTAIL={tail:null,soft:1};
const rigFor=id=>ANIM[id].proc?(RIG[id]||NOTAIL):(ANIM[id].notail?NOTAIL:FRIG);
const frameSize=(key,sc)=>{const k=sc*(FR[key].k||1);return{w:FR[key].w*k,h:FR[key].h*k}};
function blinkStep(B,dt){B.t-=dt;if(B.t<=0&&B.on<=0){B.on=.15;B.t=R(1.6,4.2);B.dbl=Math.random()<.22}
 if(B.on>0){B.on-=dt;B.v=Math.sin(Math.PI*clamp(1-B.on/.15,0,1));if(B.on<=0){B.v=0;if(B.dbl){B.dbl=false;B.t=.1}}}}
const UPG=[
 {id:'jump',name:'점프력',max:5,desc:l=>`점프 높이 +${Math.round(((1+l*.05)**2-1)*100)}% · 활공 시간 증가`,icon:'spring'},
 {id:'magnet',name:'코인 자석',max:5,desc:l=>`자석 반경 ${230+l*35}px · 지속 ${8+l}초`,icon:'magnet'},
 {id:'shield',name:'보호막',max:5,desc:l=>`보호막 유지 ${12+l*2}초`,icon:'shield'},
 {id:'coinb',name:'코인 보너스',max:5,desc:l=>`게임 후 받는 코인 +${l*10}%`,icon:'coin'},
 {id:'dur',name:'아이템 지속시간',max:5,desc:l=>`모든 아이템 지속 +${l*8}%`,icon:'clock'},
 {id:'hp',name:'최대 체력',max:3,desc:l=>`하트 ${3+l}개로 시작`,icon:'heart'},
];
const cost=(u,l)=>Math.round((u.id==='hp'?220:u.id==='coinb'?110:80)*Math.pow(l+1,1.7)/10)*10;
const THEMES=[{name:'숲속 들판'},{name:'벚꽃 길'},{name:'성 마을'},{name:'노을 섬 축제'},{name:'별밤 캠프'}];
const MAP_EVERY=1000;
// ================= save =================
const KEY='momongaRun.v1';
const freshSave=()=>({coins:0,best:0,upg:{},owned:['basic'],skin:'basic',ranks:[],name:'',mute:false});
let S=freshSave();
try{const s=JSON.parse(localStorage.getItem(KEY)||'null');if(s&&typeof s==='object')S=Object.assign(S,s)}catch(e){}
function ensureSave(){
 if(!S.v2){ // v1 → v2: speed upgrade removed (refunded), level caps lowered (excess refunded)
  const oc=(id,l)=>Math.round((id==='hp'?160:70)*Math.pow(l+1,1.55)/10)*10,cap={speed:0,jump:5,dur:5,magnet:5,hp:3};let ref=0;
  for(const id in cap){const l=S.upg[id]||0;for(let i=cap[id];i<l;i++)ref+=oc(id,i);if(l>cap[id])S.upg[id]=cap[id]}
  delete S.upg.speed;S.coins+=ref;if(ref)S.refund=ref;
  S.bgm=S.sfx=!S.mute;S.vib=true;S.v2=1;
 }
 S.bestBy=Object.assign({classic:S.best||0,coin:0,survival:0,daily:0},S.bestBy||{});
 S.stats=Object.assign({runs:0,dist:0,coins:0,near:0,dbl:0,items:0,itemsBy:{},longest:0,maxCombo:0,time:0,gold:0,towerHint:0},S.stats||{});
 S.ach=S.ach||{};S.daily=S.daily||{key:0,best:0};if(S.bgm==null)S.bgm=true;if(S.sfx==null)S.sfx=true;if(S.vib==null)S.vib=true;
 if(!Array.isArray(S.owned)||!S.owned.includes('basic'))S.owned=['basic',...(Array.isArray(S.owned)?S.owned:[])];
 if(!S.owned.includes(S.skin))S.skin='basic';if(!Array.isArray(S.ranks))S.ranks=[];
}
ensureSave();
const save=()=>{try{localStorage.setItem(KEY,JSON.stringify(S))}catch(e){}};
save();
const lv=id=>S.upg[id]||0;
const tutOn=()=>{if(!S.tut)S.tut={j:0,s:0,done:S.best>=600};return !S.tut.done&&(!G||G.mode==='classic')};
// ================= images =================
const IMG={};
SKINS.forEach(s=>{const i=new Image();i.src='assets/'+s.id+'.png';IMG[s.id]=i});
// ================= audio =================
let AC=null;
function _tone(f,d=.08,type='sine',v=.12,slide=0,delay=0){
 try{AC=AC||new (window.AudioContext||window.webkitAudioContext)();
 const o=AC.createOscillator(),g=AC.createGain(),t=AC.currentTime+delay;
 o.type=type;o.frequency.setValueAtTime(f,t);if(slide)o.frequency.exponentialRampToValueAtTime(f*slide,t+d);
 g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(v,t+.01);g.gain.exponentialRampToValueAtTime(.0005,t+d);
 o.connect(g).connect(AC.destination);o.start(t);o.stop(t+d+.03)}catch(e){}
}
const tone=(...a)=>{if(S.sfx)_tone(...a)};
// ---- background music: a soft looping tune, scheduled ahead on the audio clock ----
const BGM={on:false,next:0,step:0,timer:0,
 mel:[72,0,76,79,81,79,76,0,74,0,77,81,79,0,77,76,72,0,76,79,84,83,81,79,77,76,74,76,72,0,0,0,
      76,0,79,84,83,81,79,0,77,0,81,84,83,0,81,79,76,79,81,79,77,76,74,72,74,0,79,0,72,0,0,0],
 bass:[48,53,55,48,57,53,55,48],
 start(){if(!S.bgm||this.on)return;try{AC=AC||new (window.AudioContext||window.webkitAudioContext)();if(AC.state==='suspended')AC.resume()}catch(e){return}
  this.on=true;this.next=AC.currentTime+.08;this.step=0;this.timer=setInterval(()=>this.tick(),60)},
 stop(){this.on=false;clearInterval(this.timer)},
 tick(){if(!this.on||!AC)return;if(!S.bgm){this.stop();return}
  const bpm=128*(G?Math.min(1.4,.92+(G.f-1)*.22):1),dt=60/bpm/2;
  if(this.next<AC.currentTime)this.next=AC.currentTime+.02;
  while(this.next<AC.currentTime+.2){const i=this.step,d=this.next-AC.currentTime,hz=m=>440*Math.pow(2,(m-69)/12);
   const m=this.mel[i%64];if(m)_tone(hz(m),dt*1.6,'triangle',.032,0,d);
   if(i%4===0){const b=this.bass[Math.floor(i/8)%8];_tone(hz(b),dt*2.6,'sine',.05,0,d);if(i%8===4)_tone(hz(b+7),dt*1.4,'sine',.025,0,d)}
   if(i%2===1)_tone(5200,.025,'square',.006,0,d);
   this.next+=dt;this.step=(i+1)%64}}};
const SFX={
 jump:()=>{tone(480,.13,'sine',.14,2.1)},
 jump2:()=>{tone(620,.1,'sine',.12,1.8);tone(930,.14,'sine',.1,1.6,.07)},
 coin:()=>tone(1320+Math.random()*120,.06,'triangle',.06,1.25),
 hit:()=>{tone(260,.22,'square',.07,.45);tone(180,.25,'sine',.12,.6,.03)},
 item:()=>{tone(660,.1,'triangle',.11,1.5);tone(990,.16,'triangle',.11,1.5,.09)},
 slide:()=>tone(420,.16,'sine',.09,.55),
 land:()=>tone(160,.07,'sine',.1,.7),
 squeak:()=>{tone(1500,.05,'sine',.06,1.4);tone(1800,.06,'sine',.05,1.2,.05)},
 glide:()=>tone(700,.25,'sine',.04,1.3),
 near:()=>{tone(990,.07,'sine',.09,1.5);tone(1480,.1,'sine',.07,1.3,.06)},
 combo:()=>{[660,880,1100].forEach((f,i)=>tone(f,.1,'triangle',.08,1.2,i*.06))},
 shield:()=>{tone(1200,.18,'square',.05,.4);tone(700,.25,'triangle',.08,.5,.04);tone(1800,.12,'sine',.05,.6,.02)},
 ach:()=>{[784,988,1175,1568].forEach((f,i)=>tone(f,.14,'triangle',.09,1,i*.09))},
 record:()=>{[523,659,784,1047,1319].forEach((f,i)=>tone(f,.16,'triangle',.1,1,i*.08))},
 rare:()=>{[1319,1568,2093,2637].forEach((f,i)=>tone(f,.12,'sine',.08,1,i*.06))},
 wings:()=>{tone(600,.3,'sine',.08,2);tone(900,.3,'sine',.06,1.8,.1)},
 over:()=>{tone(523,.18,'triangle',.11,.9);tone(392,.2,'triangle',.11,.9,.18);tone(262,.4,'triangle',.11,.8,.38)}
};
// ================= canvas sizing =================
let W=960,H=540,DPR=1,scale=1,OY=0,K=1;const GY=452,LOOK=740;
const playerX=()=>Math.max(110,Math.min(W*.45,W-LOOK));
function resize(){
 const r=$('stage').getBoundingClientRect();
 DPR=Math.min(2,window.devicePixelRatio||1);
 cv.width=Math.round(r.width*DPR);cv.height=Math.round(r.height*DPR);
 scale=r.height/H;W=r.width/scale;OY=0;
 // every screen shape sees the same distance ahead of the player (LOOK px): narrow screens zoom the world out,
 // wide screens move the player right instead of revealing more of the track
 if(W<LOOK+110){W=LOOK+110;scale=r.width/W;OY=(r.height/scale-H)*.55}
 if(W>1300){W=1300;scale=r.width/W;OY=(r.height/scale-H)*.55}
 const nk=Math.min(1.6,Math.max(.75,scale*DPR));
 if(Math.abs(nk-K)>.05){K=nk;BG.cache={}}
}
// =====================================================================
//  CHARACTER RENDERER — WebGL mesh deformation (morphing sprite rig)
// =====================================================================
const EXN={id:0,a:0,t:0},EXPR_ID={shine:1,happy:2,star:4,tears:5};
const GLR=(()=>{
 const c=document.createElement('canvas');let gl=null;
 try{if(!location.search.includes('nogl'))gl=c.getContext('webgl',{premultipliedAlpha:true,alpha:true,preserveDrawingBuffer:true,antialias:true})}catch(e){}
 if(!gl)return null;
 const VS=`attribute vec2 aUV;varying vec2 vUV;
 uniform vec2 uSize;uniform float uSx,uSy,uLean,uBulge,uLegA,uLegP,uTailA,uTailP,uSoft,uCY,uHalf,uTwist;
 uniform vec2 uDrag,uT,uRot;uniform vec4 uTail;uniform float uTailR;
 void main(){
  vec2 uv=aUV;float h=1.0-uv.y;
  vec2 p=vec2((uv.x-0.5)*uSize.x,-h*uSize.y);
  float M=max(uSize.x,uSize.y);
  if(uTailR>0.0){
   vec2 tc=vec2((uTail.x-0.5)*uSize.x,-(1.0-uTail.y)*uSize.y);
   vec2 tr=vec2((uTail.z-0.5)*uSize.x,-(1.0-uTail.w)*uSize.y);
   float w=smoothstep(1.0,0.15,distance(p,tc)/(uTailR*M));
   float dr=distance(p,tr)/(uTailR*M);
   float a=uTailA*w*sin(uTailP-dr*2.2)*(0.4+dr);
   vec2 q=p-tr;float ca=cos(a),sa=sin(a);
   p=tr+vec2(q.x*ca-q.y*sa,q.x*sa+q.y*ca);
  }
  float band=smoothstep(0.24,0.0,h)*uSoft;
  float side=uv.x<0.5?1.0:-1.0;
  float lp=uLegP+(side>0.0?0.0:3.14159);
  p.x+=band*uLegA*cos(lp);
  p.y-=band*uLegA*0.7*max(0.0,sin(lp));
  float sx=1.0+(uSx-1.0)*uSoft, sy=1.0+(uSy-1.0)*uSoft;
  float bl=1.0+uBulge*uSoft*sin(3.14159*clamp(h,0.0,1.0));
  p.x*=sx*bl;p.y*=sy;
  p.x+=uLean*uSoft*pow(max(h,0.0),1.6)*uSize.y*sy;
  float top=smoothstep(0.42,1.0,h)*uSoft;
  p+=uDrag*top;
  p.x+=uTwist*uSoft*sin(h*3.14159)*uSize.x*0.06;
  vec2 d=p-vec2(0.0,uCY);
  p=vec2(0.0,uCY)+vec2(d.x*uRot.x-d.y*uRot.y,d.x*uRot.y+d.y*uRot.x)+uT;
  gl_Position=vec4(p.x/uHalf,-(p.y+uHalf*1.56-uHalf)/uHalf,0.0,1.0);
  vUV=uv;
 }`;
 const FS=`precision mediump float;varying vec2 vUV;uniform sampler2D uTex;uniform float uA,uFl,uBl,uX,uXa,uXt;uniform vec3 uFc;uniform vec4 uE0,uE1;
 const vec3 INKC=vec3(0.231,0.247,0.345);
 vec4 lid(vec4 c,vec4 e){if(e.z<=0.0||uBl<=0.01)return c;vec2 q=(vUV-e.xy)/e.zw;if(dot(q,q)>1.0)return c;
  float b=uBl,cv=0.55*q.x*q.x*b;float yt=mix(-1.05,0.12,b)-cv,yb=mix(1.05,0.12,b)-cv;float a=c.a;
  if((abs(q.y-yt)<0.17||abs(q.y-yb)<0.17)&&abs(q.x)<0.9&&b>0.2)return vec4(INKC*a,a);
  if(q.y<yt||q.y>yb)return vec4(vec3(0.992)*a,a);return c;}
 // expressions painted over the drawn eyes: 1 sparkle, 2 happy ^^, 4 star eyes, 5 tears
 vec4 expr(vec4 c,vec4 e){if(e.z<=0.0||uXa<=0.01||c.a<0.05)return c;vec2 q=(vUV-e.xy)/e.zw;float r2=dot(q,q),a=c.a;
  if(uX<1.5){if(r2<1.1){vec2 h=q-vec2(-0.3,-0.36);if(dot(h,h)<0.1*uXa)return vec4(vec3(1.0)*a,a);vec2 h2=q-vec2(0.32,0.3);if(dot(h2,h2)<0.03*uXa)return vec4(vec3(1.0)*a,a);}return c;}
  if(uX<2.5){if(r2<1.5){float yc=0.3-0.95*(1.0-q.x*q.x);if(abs(q.y-yc)<0.24&&abs(q.x)<1.0)return vec4(INKC*a,a);return vec4(vec3(0.992)*a,a);}return c;}
  if(uX<4.5){if(r2<1.25){float an=atan(q.y,q.x)+uXt*2.0,rr=sqrt(r2);float sr=0.42+0.38*pow(abs(cos(2.5*an)),3.0);
    if(rr<sr*uXa)return vec4(mix(vec3(1.0,0.82,0.3),vec3(1.0,0.95,0.7),1.0-rr/sr)*a,a);if(rr<sr*uXa+0.12)return vec4(INKC*a,a);}return c;}
  if(q.y>0.55&&q.y<0.55+2.6*uXa){float w=0.3+0.06*sin(q.y*5.0-uXt*9.0);float dx=abs(q.x+0.05*sin(q.y*3.0+uXt*6.0));
   if(dx<w)return vec4(mix(vec3(0.62,0.82,1.0),vec3(0.86,0.94,1.0),dx/w)*a,a);if(dx<w+0.12)return vec4(mix(INKC,vec3(0.5,0.7,0.95),0.5)*a,a);}
  return c;}
 void main(){vec4 c=texture2D(uTex,vUV);c=expr(c,uE0);c=expr(c,uE1);c=lid(c,uE0);c=lid(c,uE1);c.rgb=mix(c.rgb,uFc*c.a,uFl);gl_FragColor=c*uA;}`;
 const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw gl.getShaderInfoLog(o);return o};
 let pr;
 try{pr=gl.createProgram();gl.attachShader(pr,sh(gl.VERTEX_SHADER,VS));gl.attachShader(pr,sh(gl.FRAGMENT_SHADER,FS));gl.linkProgram(pr);
  if(!gl.getProgramParameter(pr,gl.LINK_STATUS))throw 'link'}catch(e){console.warn(e);return null}
 gl.useProgram(pr);
 const N=28,uv=[],ix=[];
 for(let y=0;y<=N;y++)for(let x=0;x<=N;x++)uv.push(x/N,y/N);
 for(let y=0;y<N;y++)for(let x=0;x<N;x++){const a=y*(N+1)+x,b=a+1,c2=a+N+1,d=c2+1;ix.push(a,b,c2,b,d,c2)}
 const vb=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,vb);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(uv),gl.STATIC_DRAW);
 const ib=gl.createBuffer();gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,ib);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(ix),gl.STATIC_DRAW);
 const loc=gl.getAttribLocation(pr,'aUV');gl.enableVertexAttribArray(loc);gl.vertexAttribPointer(loc,2,gl.FLOAT,false,0,0);
 const U={};['uSize','uSx','uSy','uLean','uBulge','uLegA','uLegP','uTailA','uTailP','uSoft','uCY','uHalf','uTwist','uDrag','uT','uRot','uTail','uTailR','uTex','uA','uFl','uFc','uE0','uE1','uBl','uX','uXa','uXt'].forEach(n=>U[n]=gl.getUniformLocation(pr,n));
 gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
 const tex={};
 function texFor(img){
  if(tex[img.src])return tex[img.src];
  const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);
  gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);
  gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
  return tex[img.src]=t;
 }
 const HALF=170; // canvas covers [-170,170] x [-265,75] around feet pivot
 function render(img,rig,pose,size,k,o={}){
  const px=Math.round(HALF*2*k);
  if(c.width!==px){c.width=px;c.height=px}
  gl.viewport(0,0,px,px);if(o.clear!==false){gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT)}
  const e=o.eyes||[],e0=e[0]||[0,0,0,0],e1=e[1]||[0,0,0,0];gl.uniform4f(U.uE0,e0[0],e0[1],e0[2],e0[3]);gl.uniform4f(U.uE1,e1[0],e1[1],e1[2],e1[3]);gl.uniform1f(U.uBl,o.blink||0);const X=o.expr||EXN;gl.uniform1f(U.uX,X.id);gl.uniform1f(U.uXa,X.a);gl.uniform1f(U.uXt,X.t);
  gl.bindTexture(gl.TEXTURE_2D,texFor(img));
  gl.uniform2f(U.uSize,size.w,size.h);
  gl.uniform1f(U.uSx,pose.sx);gl.uniform1f(U.uSy,pose.sy);gl.uniform1f(U.uLean,pose.lean);gl.uniform1f(U.uBulge,pose.bulge);
  gl.uniform1f(U.uLegA,pose.legA);gl.uniform1f(U.uLegP,pose.legP);gl.uniform1f(U.uTailA,pose.tailA);gl.uniform1f(U.uTailP,pose.tailP);
  gl.uniform1f(U.uSoft,rig.soft);gl.uniform1f(U.uCY,pose.cy);gl.uniform1f(U.uHalf,HALF);gl.uniform1f(U.uTwist,pose.twist||0);
  gl.uniform2f(U.uDrag,pose.dragX,pose.dragY);gl.uniform2f(U.uT,pose.tx,pose.ty);gl.uniform2f(U.uRot,Math.cos(pose.rot),Math.sin(pose.rot));
  const t=rig.tail;gl.uniform4f(U.uTail,t?t[0]:0,t?t[1]:0,t?t[2]:0,t?t[3]:0);gl.uniform1f(U.uTailR,t?t[4]:0);
  gl.uniform1f(U.uA,o.alpha==null?1:o.alpha);gl.uniform1f(U.uFl,pose.flash||0);gl.uniform3f(U.uFc,1,.86,.9);
  gl.drawElements(gl.TRIANGLES,ix.length,gl.UNSIGNED_SHORT,0);
  return c;
 }
 return {render,HALF,canvas:c};
})();
// JS mirror of the vertex shader (no tail/legs) → place paws & emotes on the body
function bodyPt(pose,size,soft,u,h){
 const sx=1+(pose.sx-1)*soft,sy=1+(pose.sy-1)*soft;
 let x=(u-.5)*size.w*sx*(1+pose.bulge*soft*Math.sin(Math.PI*clamp(h,0,1))),y=-h*size.h*sy;
 x+=pose.lean*soft*Math.pow(Math.max(h,0),1.6)*size.h*sy;
 const top=soft*clamp((h-.42)/.58,0,1);x+=pose.dragX*top*top*(3-2*top);y+=pose.dragY*top*top*(3-2*top);
 const dx=x,dy=y-pose.cy,c=Math.cos(pose.rot),s=Math.sin(pose.rot);
 return [dx*c-dy*s+pose.tx,pose.cy+dx*s+dy*c+pose.ty];
}
function spriteSize(img,base){
 const ar=img.naturalWidth/img.naturalHeight||1;
 let h=base,w=h*ar;if(w>base*1.12){w=base*1.12;h=w/ar}
 return{w,h};
}
// draw a skin: layers=[{key,a,size}] (crossfaded frames) at world (x,y)=feet pivot
function drawSkin(c,id,x,y,pose,layers,k,alpha=1,blink=0,expr=null){
 c.save();c.globalAlpha*=alpha;const rig=rigFor(id);
 if(GLR){let first=true;
  for(const L of layers){const img=FIMG[L.key];if(!img||!img.complete||!img.naturalWidth||L.a<=0)continue;const f=FR[L.key];
   const p=Object.assign({},pose,{tx:pose.tx+(.5-f.ax)*L.size.w*pose.sx});
   GLR.render(img,rig,p,L.size,k,{eyes:f.eyes.filter(e=>!e[4]),blink,expr,alpha:L.a,clear:first});first=false}
  if(!first){const HF=GLR.HALF;c.drawImage(GLR.canvas,x-HF,y-HF*1.56,HF*2,HF*2)}}
 else for(const L of layers){const img=FIMG[L.key];if(!img||!img.complete||!img.naturalWidth)continue;const f=FR[L.key];
  c.save();c.globalAlpha*=L.a;c.translate(x+pose.tx+(.5-f.ax)*L.size.w,y+pose.ty+pose.cy);c.rotate(pose.rot);c.translate(0,-pose.cy);
  c.transform(1,0,-pose.lean*.8,1,0,0);c.scale(pose.sx,pose.sy);c.drawImage(img,-L.size.w/2,-L.size.h,L.size.w,L.size.h);c.restore()}
 c.restore();
}
// ---- paws (drawn behind the body) ----
function paw(c,x,y,r,ang,col='#fff'){
 c.save();c.translate(x,y);c.rotate(ang);
 c.beginPath();c.ellipse(0,0,r*1.25,r*.9,0,0,7);c.fillStyle=col;c.fill();
 c.lineWidth=Math.max(2,r*.32);c.strokeStyle=INK;c.stroke();
 c.fillStyle='#ffb3c7';c.beginPath();c.ellipse(-r*.15,r*.12,r*.42,r*.3,0,0,7);c.fill();
 c.beginPath();c.moveTo(r*.45,-r*.55);c.lineTo(r*.45,-r*.1);c.moveTo(r*.9,-r*.35);c.lineTo(r*.85,0);c.lineWidth=Math.max(1.4,r*.2);c.stroke();
 c.restore();
}
// ================= SPRING POSE CONTROLLER =================
const POSE_KEYS=['sx','sy','lean','bulge','rot','ty','dragX','dragY','tailA','legA','twist','scale'];
function makeAnim(){
 const a={phase:0,tailP:0,sq:0,sqv:0,flip:-1,flipDir:1,t:0,flash:0,blinkT:0,
  cur:{sx:1,sy:1,lean:0,bulge:0,rot:0,ty:0,dragX:0,dragY:0,tailA:.3,legA:0,twist:0,scale:1},vel:{},gnd:1,gndv:0,
  paws:[[0,0],[0,0],[0,0],[0,0]],mode:'run',key:null,prevKey:null,xf:1,blink:{t:2,on:0,v:0},ex:{k:null,t:0,d:0},landT:0,itemT:0,vicT:0,state:'run'};
 POSE_KEYS.forEach(k=>a.vel[k]=0);return a;
}
const STIFF={sx:520,sy:520,lean:300,bulge:300,rot:260,ty:900,dragX:180,dragY:160,tailA:120,legA:300,twist:200,scale:200};
const DAMP={sx:.55,sy:.55,lean:.7,bulge:.6,rot:.75,ty:1,dragX:.38,dragY:.32,tailA:.8,legA:1,twist:.5,scale:.8};
function springPose(a,T,dt){
 // fixed small substeps: stiff springs stay stable even when a slow frame hits the 33ms cap
 const n=Math.max(1,Math.ceil(dt/.006));for(let i=0;i<n;i++)springStep(a,T,dt/n);
}
function springStep(a,T,dt){
 for(const k of POSE_KEYS){const kk=STIFF[k],c=2*Math.sqrt(kk)*DAMP[k];
  a.vel[k]+=((T[k]-a.cur[k])*kk-a.vel[k]*c)*dt;a.cur[k]+=a.vel[k]*dt}
 // jelly squash spring (underdamped)
 a.sqv+=(-a.sq*420-a.sqv*11)*dt;a.sq+=a.sqv*dt;
}
function poseOut(a,size){
 const c=a.cur,sq=a.sq;
 const p={sx:c.sx*(1-sq*.75)*c.scale,sy:c.sy*(1+sq)*c.scale,lean:c.lean,bulge:c.bulge+Math.max(0,-sq)*.25,dragX:c.dragX,dragY:c.dragY,
  tailA:c.tailA,tailP:a.tailP,legA:c.legA,legP:a.phase,twist:c.twist,tx:0,ty:c.ty,rot:c.rot,flash:a.flash};
 if(a.flip>=0){const t=clamp(a.flip,0,1),e=1-Math.pow(1-t,3);p.rot+=a.flipDir*e*Math.PI*2}
 p.cy=-size.h*.46*p.sy;
 return p;
}
// impulse helpers
const squish=(a,v)=>{a.sqv+=v};
// =====================================================================
//  BACKGROUND — cached seamless parallax tiles, storybook style
// =====================================================================
const TW=1280;
function mul(seed){return()=>{seed|=0;seed=seed+0x6D2B79F5|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
// layers are drawn three times (shifted by ±TW) while building, so wrap() only needs to draw once
const wrap=(x,w,fn)=>fn(x);
function ol(c,a=.55,w=2.6){c.lineWidth=w;c.strokeStyle=`rgba(59,63,88,${a})`;c.lineJoin='round';c.lineCap='round';c.stroke()}
function cloud(c,x,y,s,fill,shade,outline=.18){
 const blobs=[[-48,8,26],[-22,-6,34],[12,-14,40],[44,0,30],[64,12,20],[-62,14,16]];
 const path=()=>{c.beginPath();for(const[bx,by,br]of blobs){c.moveTo(x+(bx+br)*s,y+by*s);c.arc(x+bx*s,y+by*s,br*s,0,7)}};
 c.save();path();c.fillStyle=shade;c.fill();
 c.translate(0,-5*s);path();c.fillStyle=fill;c.fill();c.restore();
 if(outline){c.save();c.globalAlpha=outline;c.beginPath();c.moveTo(x-80*s,y+30*s);c.lineTo(x+86*s,y+30*s);c.restore()}
}
function flower(c,x,y,r,col,center='#ffd25e'){
 c.fillStyle=col;for(let i=0;i<5;i++){const a=i*1.2566;c.beginPath();c.arc(x+Math.cos(a)*r,y+Math.sin(a)*r,r*.75,0,7);c.fill()}
 c.fillStyle=center;c.beginPath();c.arc(x,y,r*.55,0,7);c.fill();
}
function hillTop(c,y0,amps,phs){c.beginPath();for(let x=-8;x<=TW+8;x+=8)c.lineTo(x,hillY(x,y0,amps,phs))}
function hillPath(c,y0,amps,phs,base){
 c.beginPath();c.moveTo(-8,base);
 for(let x=-8;x<=TW+8;x+=8){let y=y0;amps.forEach((a,i)=>y-=a[0]*Math.sin(2*Math.PI*x/TW*a[1]+phs[i]));c.lineTo(x,y)}
 c.lineTo(TW+8,base);c.closePath();
}
const hillY=(x,y0,amps,phs)=>{let y=y0;amps.forEach((a,i)=>y-=a[0]*Math.sin(2*Math.PI*x/TW*a[1]+phs[i]));return y};
function roundTree(c,x,y,s,canopy,hi,trunk='#a98068'){
 c.fillStyle=trunk;c.beginPath();c.roundRect(x-5*s,y-34*s,10*s,34*s,4*s);c.fill();ol(c,.5,2.2);
 c.beginPath();c.arc(x,y-48*s,26*s,0,7);c.arc(x-18*s,y-36*s,18*s,0,7);c.arc(x+18*s,y-36*s,18*s,0,7);c.fillStyle=canopy;c.fill();ol(c,.5,2.4);
 c.fillStyle=hi;c.beginPath();c.arc(x-8*s,y-56*s,9*s,0,7);c.fill();
}
function mountains(c,r,base,peaks,hmin,hmax,col,snow){
 const n=peaks,bp=[];for(let i=0;i<n;i++)bp.push([i*TW/n+(r()-.5)*TW/n*.5,base-hmin-r()*(hmax-hmin)]);
 const pts=[];for(let i=-1;i<=n+1;i++){const j=(i+n)%n,o=Math.floor(i/n)*TW;pts.push([bp[j][0]+o,bp[j][1]])}
 c.save();c.beginPath();c.rect(-2,-1e4,TW+4,2e4);c.clip();c.beginPath();c.moveTo(-200,base+5);
 for(let i=0;i<pts.length-1;i++){const[p,q]=[pts[i],pts[i+1]];const mx=(p[0]+q[0])/2,my=Math.max(p[1],q[1])+ (q[0]-p[0])*.32;
  c.lineTo(p[0],p[1]);c.quadraticCurveTo(mx,my,q[0],q[1])}
 c.lineTo(TW+200,base+5);c.closePath();c.fillStyle=col;c.fill();
 if(snow){c.fillStyle=snow;for(const p of pts.slice(1,n+1)){c.beginPath();c.moveTo(p[0],p[1]);c.lineTo(p[0]-22,p[1]+24);c.quadraticCurveTo(p[0]-8,p[1]+18,p[0],p[1]+28);c.quadraticCurveTo(p[0]+8,p[1]+18,p[0]+22,p[1]+24);c.closePath();c.fill()}}
 c.restore();
}
function fence(c,x,y,n,col){
 for(let i=0;i<n;i++){const fx=x+i*30;c.beginPath();c.moveTo(fx,y);c.lineTo(fx,y-34);c.lineTo(fx+5,y-40);c.lineTo(fx+10,y-34);c.lineTo(fx+10,y);c.closePath();c.fillStyle=col;c.fill();ol(c,.55,2.2)}
 c.beginPath();c.roundRect(x-6,y-26,n*30,6,3);c.fillStyle=col;c.fill();ol(c,.55,2);
}
function tufts(c,x,y,n,col,h=10){c.strokeStyle=col;c.lineWidth=2.6;c.lineCap='round';
 for(let i=0;i<n;i++){const tx=x+i*5;c.beginPath();c.moveTo(tx,y);c.quadraticCurveTo(tx+1,y-h*.6,tx+(i-n/2)*1.6,y-h-(i%2)*3);c.stroke()}}
function house(c,x,y,w,h,wall,roof,r){
 c.fillStyle=wall;c.beginPath();c.roundRect(x,y-h,w,h,3);c.fill();ol(c,.6,2.4);
 c.beginPath();c.moveTo(x-8,y-h+2);c.lineTo(x+w/2,y-h-w*.55);c.lineTo(x+w+8,y-h+2);c.closePath();c.fillStyle=roof;c.fill();ol(c,.6,2.4);
 if(r()<.6){c.fillStyle=wall;c.beginPath();c.rect(x+w*.68,y-h-w*.45,9,w*.3);c.fill();ol(c,.5,2)}
 c.fillStyle='#fff3b0';const cols=Math.max(1,Math.floor(w/28));
 for(let i=0;i<cols;i++){const wx=x+8+i*(w-16)/cols+((w-16)/cols-12)/2;c.beginPath();c.roundRect(wx,y-h+12,12,14,5);c.fill();ol(c,.45,1.6)}
 c.fillStyle='#b48a74';c.beginPath();c.roundRect(x+w/2-7,y-20,14,20,[7,7,0,0]);c.fill();ol(c,.5,1.8);
}
function cherryTree(c,x,y,s,r,cols){
 c.fillStyle='#a77a6a';c.beginPath();c.moveTo(x-9*s,y);c.quadraticCurveTo(x-4*s,y-60*s,x-14*s,y-110*s);c.lineTo(x+2*s,y-112*s);c.quadraticCurveTo(x+8*s,y-60*s,x+10*s,y);c.closePath();c.fill();ol(c,.6,2.4);
 c.beginPath();c.moveTo(x-6*s,y-80*s);c.quadraticCurveTo(x-30*s,y-95*s,x-44*s,y-118*s);c.lineWidth=7*s;c.strokeStyle='#a77a6a';c.stroke();
 const cl=[];for(let i=0;i<13;i++){const a=r()*Math.PI*2,d=r()*46*s;cl.push([x-8*s+Math.cos(a)*d*1.3,y-130*s+Math.sin(a)*d*.8,(20+r()*16)*s])}
 c.beginPath();for(const b of cl){c.moveTo(b[0]+b[2],b[1]);c.arc(b[0],b[1],b[2],0,7)}c.fillStyle=cols[0];c.fill();ol(c,.5,2.4);
 for(const b of cl){c.fillStyle=cols[1];c.beginPath();c.arc(b[0]-b[2]*.25,b[1]-b[2]*.3,b[2]*.55,0,7);c.fill()}
 for(let i=0;i<14;i++){const b=cl[i%cl.length];flower(c,b[0]+(r()-.5)*b[2],b[1]+(r()-.5)*b[2],3*s,cols[2],'#ff7fa6')}
}
function castle(c,x,y,s){
 const wall='#e3defb',roof1='#9f95ea',roof2='#ff9fb8',win='#fff3b0';
 const tower=(tx,tw,th,roof)=>{c.fillStyle=wall;c.beginPath();c.rect(tx-tw/2,y-th,tw,th);c.fill();ol(c,.35,2);
  c.beginPath();c.moveTo(tx-tw/2-6,y-th);c.lineTo(tx,y-th-tw*1.25);c.lineTo(tx+tw/2+6,y-th);c.closePath();c.fillStyle=roof;c.fill();ol(c,.35,2);
  c.strokeStyle='rgba(59,63,88,.4)';c.lineWidth=1.6;c.beginPath();c.moveTo(tx,y-th-tw*1.25);c.lineTo(tx,y-th-tw*1.25-22);c.stroke();
  c.fillStyle='#ff8fae';c.beginPath();c.moveTo(tx,y-th-tw*1.25-22);c.lineTo(tx+16,y-th-tw*1.25-17);c.lineTo(tx,y-th-tw*1.25-12);c.fill();
  c.fillStyle=win;for(let k=0;k<Math.floor(th/46);k++){c.beginPath();c.roundRect(tx-5,y-th+18+k*42,10,16,[5,5,0,0]);c.fill()}};
 c.fillStyle=wall;c.beginPath();c.rect(x-150*s,y-90*s,300*s,90*s);c.fill();ol(c,.35,2);
 for(let i=0;i<10;i++){c.beginPath();c.rect(x-150*s+i*31*s,y-102*s,18*s,12*s);c.fill();ol(c,.3,1.6)}
 tower(x-150*s,46*s,170*s,roof1);tower(x+150*s,46*s,160*s,roof1);tower(x-70*s,40*s,210*s,roof2);tower(x+70*s,40*s,200*s,roof2);tower(x,60*s,270*s,roof1);
 c.fillStyle='#c6bff2';c.beginPath();c.roundRect(x-22*s,y-60*s,44*s,60*s,[22*s,22*s,0,0]);c.fill();ol(c,.35,2);
}
function lamp(c,x,y,glow){
 if(glow){const g=c.createRadialGradient(x,y-78,2,x,y-78,40);g.addColorStop(0,'rgba(255,240,170,.75)');g.addColorStop(1,'rgba(255,240,170,0)');c.fillStyle=g;c.fillRect(x-40,y-118,80,80)}
 c.fillStyle='#5d628a';c.beginPath();c.roundRect(x-3,y-70,6,70,2);c.fill();c.beginPath();c.roundRect(x-9,y-6,18,6,2);c.fill();
 c.fillStyle='#fff3b0';c.beginPath();c.roundRect(x-9,y-90,18,20,6);c.fill();ol(c,.7,2.2);
 c.fillStyle='#5d628a';c.beginPath();c.moveTo(x-12,y-90);c.lineTo(x,y-100);c.lineTo(x+12,y-90);c.closePath();c.fill();
}
function bunting(c,x1,x2,y,r){
 c.strokeStyle='rgba(59,63,88,.55)';c.lineWidth=1.6;c.beginPath();c.moveTo(x1,y);c.quadraticCurveTo((x1+x2)/2,y+26,x2,y);c.stroke();
 const cols=['#ff9fb8','#a9cdf5','#ffd25e','#c8b6ff'];
 for(let i=1;i<8;i++){const t=i/8,px=lerp(x1,x2,t),py=y+26*2*t*(1-t);c.fillStyle=cols[i%4];c.beginPath();c.moveTo(px-7,py);c.lineTo(px+7,py);c.lineTo(px,py+14);c.closePath();c.fill()}
}
function mushroom(c,x,y,s,cap,glow){
 if(glow){const g=c.createRadialGradient(x,y-14*s,1,x,y-14*s,36*s);g.addColorStop(0,glow);g.addColorStop(1,'rgba(0,0,0,0)');c.fillStyle=g;c.fillRect(x-40*s,y-54*s,80*s,80*s)}
 c.fillStyle='#e9e4ff';c.beginPath();c.roundRect(x-5*s,y-16*s,10*s,16*s,4*s);c.fill();ol(c,.6,2);
 c.fillStyle=cap;c.beginPath();c.ellipse(x,y-16*s,16*s,11*s,0,Math.PI,0);c.closePath();c.fill();ol(c,.6,2);
 c.fillStyle='rgba(255,255,255,.85)';c.beginPath();c.arc(x-6*s,y-21*s,2.6*s,0,7);c.arc(x+5*s,y-23*s,2*s,0,7);c.fill();
}
// --- layer specs per theme: f = parallax factor, [y0,y1] band, draw(c,r) ---
// --- extra props for the forest / festival / camp themes (original drawings) ---
function blobs(c,list,fill,a=.55,lw=5){c.beginPath();for(const[x,y,r]of list){c.moveTo(x+r,y);c.arc(x,y,r,0,7)}c.lineWidth=lw;c.strokeStyle=`rgba(59,63,88,${a})`;c.stroke();c.fillStyle=fill;c.fill()}
function lushTree(c,x,y,s,cols,r){const[d,m,l]=cols;
 c.fillStyle='#9c7458';c.beginPath();c.moveTo(x-10*s,y);c.quadraticCurveTo(x-5*s,y-50*s,x-7*s,y-92*s);c.lineTo(x+7*s,y-92*s);c.quadraticCurveTo(x+5*s,y-50*s,x+10*s,y);c.closePath();c.fill();ol(c,.6,2.4);
 c.beginPath();c.moveTo(x-2*s,y-60*s);c.quadraticCurveTo(x-14*s,y-74*s,x-22*s,y-80*s);ol(c,.6,2.4);
 const B=[[0,-132,46],[-40,-106,34],[40,-108,36],[-22,-154,30],[24,-156,32],[0,-94,30],[-56,-128,22],[58,-130,22]].map(([bx,by,br])=>[x+bx*s,y+by*s,br*s]);
 blobs(c,B,d,.55,5*s+1);
 c.fillStyle=m;for(const[bx,by,br]of B){c.beginPath();c.arc(bx-br*.18,by-br*.22,br*.66,0,7);c.fill()}
 c.fillStyle=l;for(const[bx,by,br]of B){c.beginPath();c.ellipse(bx-br*.32,by-br*.42,br*.28,br*.16,-.5,0,7);c.fill()}
 if(r&&r()<.6){c.fillStyle='#ff9fb8';for(let i=0;i<4;i++){const[bx,by,br]=B[Math.floor(r()*B.length)];c.beginPath();c.arc(bx+(r()-.5)*br,by+(r()-.3)*br*.6,3.5*s+1,0,7);c.fill()}}
}
function logProp(c,x,y,s){
 c.fillStyle='#b98a6a';c.beginPath();c.roundRect(x,y-34*s,130*s,34*s,17*s);c.fill();ol(c,.6,2.6);
 c.strokeStyle='rgba(59,63,88,.28)';c.lineWidth=2;for(let k=1;k<5;k++){c.beginPath();c.moveTo(x+k*24*s,y-28*s);c.quadraticCurveTo(x+k*24*s+5,y-17*s,x+k*24*s,y-6*s);c.stroke()}
 c.fillStyle='#ecd0ab';c.beginPath();c.ellipse(x+122*s,y-17*s,10*s,16*s,0,0,7);c.fill();ol(c,.6,2.2);c.beginPath();c.ellipse(x+122*s,y-17*s,4*s,8*s,0,0,7);ol(c,.4,1.6);
 c.fillStyle='#93cf86';c.beginPath();c.ellipse(x+50*s,y-33*s,40*s,8*s,0,Math.PI,0);c.fill();ol(c,.5,2);
 mushroom(c,x+20*s,y-30*s,.8*s,'#ff8fae',null);mushroom(c,x+34*s,y-31*s,.55*s,'#ffd25e',null);
}
function palm(c,x,y,s,trunk,leaf,lw=1,lean=1){
 c.strokeStyle=trunk;c.lineCap='round';c.lineWidth=13*s;const tx=x+40*s*lean,ty=y-175*s;
 c.beginPath();c.moveTo(x,y);c.quadraticCurveTo(x+4*s*lean,y-100*s,tx,ty);c.stroke();
 if(lw){c.strokeStyle='rgba(59,63,88,.35)';c.lineWidth=2;for(let k=1;k<9;k++){const t=k/9,px=(1-t)*(1-t)*x+2*(1-t)*t*(x+4*s*lean)+t*t*tx,py=(1-t)*(1-t)*y+2*(1-t)*t*(y-100*s)+t*t*ty;c.beginPath();c.moveTo(px-6*s,py);c.lineTo(px+6*s,py-2*s);c.stroke()}}
 for(let i=0;i<7;i++){const a=-Math.PI*.95+i*Math.PI*.95/6+(i%2)*.1,L=(58+(i%3)*10)*s;c.save();c.translate(tx,ty);c.rotate(a);
  c.beginPath();c.moveTo(0,0);c.quadraticCurveTo(L*.5,-15*s,L,10*s);c.quadraticCurveTo(L*.5,4*s,0,0);c.fillStyle=leaf;c.fill();if(lw)ol(c,.5,2);c.restore()}
 if(lw){c.fillStyle='#9c6a4a';for(const[dx,dy]of[[-5,6],[5,8]]){c.beginPath();c.arc(tx+dx*s,ty+dy*s,6*s,0,7);c.fill();ol(c,.5,1.6)}}
}
function lanternString(c,x1,x2,y,r){
 c.beginPath();c.moveTo(x1,y);c.quadraticCurveTo((x1+x2)/2,y+40,x2,y);ol(c,.6,1.8);
 const n=Math.max(2,Math.round((x2-x1)/56));for(let i=1;i<n;i++){const t=i/n,px=lerp(x1,x2,t),py=y+40*2*t*(1-t);const col=i%2?'#ff7a6b':'#ffd25e';
  const g=c.createRadialGradient(px,py+12,2,px,py+12,26);g.addColorStop(0,'rgba(255,230,160,.55)');g.addColorStop(1,'rgba(255,230,160,0)');c.fillStyle=g;c.fillRect(px-26,py-14,52,52);
  c.fillStyle=col;c.beginPath();c.ellipse(px,py+12,8,10,0,0,7);c.fill();ol(c,.6,1.8);c.fillStyle='rgba(255,255,255,.5)';c.fillRect(px-5,py+10,10,2)}
}
function stall(c,x,y,w,h,col,r){
 c.fillStyle='#fff6e6';c.fillRect(x+4,y-h,6,h);c.fillRect(x+w-10,y-h,6,h);
 c.fillStyle='#e9b98d';c.beginPath();c.roundRect(x,y-h*.42,w,h*.42,5);c.fill();ol(c,.55,2.2);
 c.fillStyle='#fff8ee';c.fillRect(x+8,y-h*.36,w-16,6);
 for(let i=0;i<3;i++){c.fillStyle=['#ffd25e','#ff9fb8','#a9cdf5'][i];c.beginPath();c.arc(x+w*.25+i*w*.25,y-h*.42-6,6,0,7);c.fill();ol(c,.5,1.6)}
 const n=Math.round(w/16),aw=w+12;c.beginPath();c.moveTo(x-6,y-h);
 for(let i=0;i<n;i++){const sx=x-6+i*aw/n;c.quadraticCurveTo(sx+aw/n/2,y-h+16,sx+aw/n,y-h)}c.lineTo(x+w+6,y-h-22);c.lineTo(x-6,y-h-22);c.closePath();c.fillStyle='#fff';c.fill();
 c.save();c.clip();c.fillStyle=col;for(let i=0;i<n;i+=2)c.fillRect(x-6+i*aw/n,y-h-24,aw/n,44);c.restore();
 c.beginPath();c.moveTo(x-6,y-h);for(let i=0;i<n;i++){const sx=x-6+i*aw/n;c.quadraticCurveTo(sx+aw/n/2,y-h+16,sx+aw/n,y-h)}c.lineTo(x+w+6,y-h-22);c.lineTo(x-6,y-h-22);c.closePath();ol(c,.6,2.2);
}
function festGate(c,x,y,s){
 const col='#ff6b5b',dk='#c94e4e',hw=86*s,ph=150*s;
 for(const sd of[-1,1]){c.fillStyle=col;c.beginPath();c.roundRect(x+sd*hw-8*s,y-ph,16*s,ph,4);c.fill();ol(c,.65,2.6);c.fillStyle=dk;c.beginPath();c.roundRect(x+sd*hw-11*s,y-14*s,22*s,14*s,3);c.fill();ol(c,.6,2)}
 c.fillStyle=col;c.beginPath();c.roundRect(x-hw-14*s,y-ph+26*s,hw*2+28*s,11*s,3);c.fill();ol(c,.65,2.4);
 c.fillStyle=dk;c.beginPath();c.moveTo(x-hw-30*s,y-ph-6*s);c.quadraticCurveTo(x,y-ph+6*s,x+hw+30*s,y-ph-6*s);c.lineTo(x+hw+24*s,y-ph+8*s);c.quadraticCurveTo(x,y-ph+18*s,x-hw-24*s,y-ph+8*s);c.closePath();c.fill();ol(c,.65,2.4);
 c.fillStyle='#fff3d6';c.beginPath();c.roundRect(x-36*s,y-ph+14*s,72*s,30*s,5);c.fill();ol(c,.65,2.2);
 c.fillStyle=INK;c.font=`${15*s}px Jua`;c.textAlign='center';c.textBaseline='middle';c.fillText('모몽가 섬',x,y-ph+30*s);
}
function tent(c,x,y,s,col,r){
 c.fillStyle=col;c.beginPath();c.moveTo(x-48*s,y);c.lineTo(x,y-62*s);c.lineTo(x+48*s,y);c.closePath();c.fill();ol(c,.6,2.4);
 const g=c.createRadialGradient(x,y-12*s,2,x,y-12*s,46*s);g.addColorStop(0,'rgba(255,214,140,.6)');g.addColorStop(1,'rgba(255,214,140,0)');c.fillStyle=g;c.fillRect(x-50*s,y-60*s,100*s,62*s);
 c.fillStyle='#ffd88a';c.beginPath();c.moveTo(x-14*s,y);c.lineTo(x,y-36*s);c.lineTo(x+14*s,y);c.closePath();c.fill();
 c.beginPath();c.moveTo(x,y-62*s);c.lineTo(x,y-72*s);ol(c,.6,2);c.fillStyle='#ff9fb8';c.beginPath();c.moveTo(x,y-72*s);c.lineTo(x+12*s,y-68*s);c.lineTo(x,y-64*s);c.fill();
}
const SPEC_FOREST={ // 0 forest meadow (day)
 sky:['#7cc4ff','#c4e7ff','#f2fbe4'],sun:'#fff8d8',groundFill:'#d9bf8c',
 layers:[
  {f:.035,y0:0,y1:330,draw(c,r){for(let i=0;i<6;i++){const x=r()*TW,y=60+r()*170,s=.7+r()*.8;cloud(c,x,y,s,'#ffffff','#dcebfb')}}},
  {f:.08,y0:170,y1:GY,draw(c,r){mountains(c,r,GY-80,5,70,140,'#c6dcf0','#f4f9ff');
    const row=(y,cnt,col,rad)=>{const L=[];for(let i=0;i<cnt;i++)L.push([i*TW/cnt+r()*14,y-r()*26,rad*(.7+r()*.6)]);blobs(c,L,col,.25,3)};
    row(GY-62,46,'#b9ddb0',26);row(GY-36,52,'#a5d39c',22);c.fillStyle='#a5d39c';c.fillRect(-10,GY-36,TW+20,40)}},
  {f:.2,y0:200,y1:GY,draw(c,r){const A=[[16,2],[12,5],[6,9]],P=[r()*6,r()*6,r()*6];
    hillPath(c,GY-50,A,P,GY+2);c.fillStyle='#9fd68f';c.fill();hillTop(c,GY-50,A,P);ol(c,.35,2.4);
    for(let i=0;i<7;i++){const x=i*TW/7+r()*60,y=hillY(x,GY-50,A,P)+8;lushTree(c,x,y,.42+r()*.12,['#7cc47a','#94d68c','#c4efb4'],r)}}},
  {f:.48,y0:200,y1:GY+4,draw(c,r){
    for(let i=0;i<3;i++){const x=i*TW/3+60+r()*120;lushTree(c,x,GY+2,1+r()*.15,['#6fbf6e','#8ad283','#bfeeb0'],r)}
    const lx=TW*.55+r()*80;logProp(c,lx,GY+2,1);
    for(let i=0;i<6;i++){const x=r()*TW,s=.8+r()*.6;blobs(c,[[x,GY,26*s],[x+28*s,GY,20*s],[x-24*s,GY,16*s]],'#94d48a',.5,2.6);
     for(let k=0;k<4;k++)flower(c,x-20*s+k*14*s,GY-14*s-(k%2)*10*s,4,k%2?'#fff':'#ffb3c7')}}},
  {f:1,y0:GY-16,y1:GY+120,ground:1,draw(c,r){
    c.fillStyle='#efd9a8';c.fillRect(0,GY,TW,120);c.fillStyle='#e3c690';c.fillRect(0,GY+70,TW,60);
    for(let i=0;i<60;i++){const x=r()*TW,y=GY+24+r()*80;c.fillStyle=r()<.5?'#dcbf88':'#f8e6c0';c.beginPath();c.ellipse(x,y,3+r()*5,2+r()*3,0,0,7);c.fill()}
    c.beginPath();c.moveTo(0,GY+14);for(let x=0;x<=TW;x+=20)c.quadraticCurveTo(x+10,GY+26,x+20,GY+14);c.lineTo(TW,GY-2);c.lineTo(0,GY-2);c.closePath();c.fillStyle='#8fd27c';c.fill();ol(c,.5,2.4);
    c.beginPath();c.moveTo(0,GY);c.lineTo(TW,GY);ol(c,.75,3);
    for(let i=0;i<46;i++){const x=r()*TW;tufts(c,x,GY+1,3,'#78c264',8+r()*7)}
    for(let i=0;i<14;i++)flower(c,r()*TW,GY+8+r()*6,3,r()<.5?'#fff':'#ffd25e')}},
  {f:1.45,y0:GY+30,y1:GY+130,fg:1,draw(c,r){for(let i=0;i<9;i++){const x=r()*TW;tufts(c,x,GY+120,7,'#70bd5c',28+r()*16);if(r()<.6)flower(c,x+12,GY+92+r()*10,5,r()<.5?'#fff':'#ffc2d6')}}},
 ]};
const SPEC_FEST={ // 3 island festival at sunset
 sky:['#ff8f8a','#ffbf90','#ffe7b4'],sun:'#fff1c4',groundFill:'#efc994',sunset:1,
 layers:[
  {f:.035,y0:0,y1:330,draw(c,r){for(let i=0;i<9;i++){const x=r()*TW,y=50+r()*190,w=90+r()*160;c.fillStyle=r()<.5?'rgba(255,214,200,.85)':'rgba(255,190,180,.75)';c.beginPath();c.ellipse(x,y,w,9+r()*7,0,0,7);c.fill()}
    for(let i=0;i<3;i++){const x=r()*TW,y=70+r()*120,s=.6+r()*.5;cloud(c,x,y,s,'#ffe1d6','#ffc0b4',.12)}}},
  {f:.08,y0:240,y1:GY,draw(c,r){const hz=GY-118;
    c.fillStyle='#f6a690';c.fillRect(-10,hz,TW+20,GY-hz+4);c.fillStyle='#ee9488';c.fillRect(-10,hz+40,TW+20,GY-hz);
    c.strokeStyle='rgba(255,236,200,.85)';c.lineWidth=3;for(let i=0;i<40;i++){const x=r()*TW,y=hz+6+r()*100,w=10+r()*34;c.beginPath();c.moveTo(x,y);c.lineTo(x+w,y);c.stroke()}
    for(let i=0;i<3;i++){const x=i*TW/3+r()*200,w=120+r()*120;c.fillStyle='#d7849a';c.beginPath();c.ellipse(x,hz+2,w,26+r()*14,0,Math.PI,0);c.fill();
     palm(c,x-w*.2,hz-14,.3,'#c67590','#c67590',0,1);palm(c,x+w*.25,hz-10,.24,'#c67590','#c67590',0,-1)}}},
  {f:.2,y0:180,y1:GY,draw(c,r){c.fillStyle='#e9b07e';c.fillRect(-10,GY-18,TW+20,22);
    festGate(c,TW*.32,GY-6,1);
    const cols=['#ff7a6b','#7fb6ef','#ff9fb8','#ffb84d'];
    for(let i=0;i<5;i++){const x=TW*.48+i*118+r()*14;if(x>TW-40)break;stall(c,x,GY-6,86,74,cols[i%4],r)}
    for(let i=0;i<2;i++){const x=40+i*130+r()*20;stall(c,x,GY-6,86,74,cols[(i+2)%4],r)}
    lanternString(c,TW*.32+100,TW*.48-10,GY-110,r);lanternString(c,-20,TW*.32-100,GY-110,r);lanternString(c,TW*.48+600,TW+20,GY-110,r)}},
  {f:.48,y0:120,y1:GY+4,draw(c,r){
    const xs=[];for(let i=0;i<4;i++)xs.push(i*TW/4+60+r()*60);
    for(let i=0;i<xs.length;i++){palm(c,xs[i],GY+2,1+r()*.15,'#b9825e','#5fb874',1,i%2?-1:1)}
    for(let i=0;i<xs.length;i++){const x1=xs[i]+40,x2=(i<xs.length-1?xs[i+1]:xs[0]+TW)-30;lanternString(c,x1,x2,GY-150,r)}
    for(let i=0;i<5;i++){const x=r()*TW;blobs(c,[[x,GY,16],[x+18,GY,12]],'#8fcf8a',.5,2.4)}}},
  {f:1,y0:GY-16,y1:GY+120,ground:1,draw(c,r){
    c.fillStyle='#f8ddb0';c.fillRect(0,GY,TW,120);c.fillStyle='#efc994';c.fillRect(0,GY+76,TW,50);
    for(let i=0;i<70;i++){c.fillStyle=r()<.5?'#ecc996':'#fff0d2';c.beginPath();c.arc(r()*TW,GY+20+r()*90,1.5+r()*2.5,0,7);c.fill()}
    for(let x=0;x<TW;x+=40){c.fillStyle=(x/40)%2?'#dcab84':'#e6b991';c.fillRect(x,GY-2,40,14);c.beginPath();c.moveTo(x,GY-2);c.lineTo(x,GY+12);ol(c,.35,1.6)}
    c.beginPath();c.moveTo(0,GY-2);c.lineTo(TW,GY-2);ol(c,.75,3);c.beginPath();c.moveTo(0,GY+12);c.lineTo(TW,GY+12);ol(c,.45,2);
    for(let i=0;i<8;i++){const x=r()*TW,y=GY+30+r()*70;if(r()<.5){c.fillStyle='#ff9f8a';starPath2(c,x,y,8,3.5);c.fill();ol(c,.45,1.6)}else{c.fillStyle='#fff3e6';c.beginPath();c.arc(x,y,6,Math.PI,0);c.closePath();c.fill();ol(c,.45,1.6)}}}},
  {f:1.45,y0:GY+30,y1:GY+130,fg:1,draw(c,r){for(let i=0;i<8;i++){const x=r()*TW;tufts(c,x,GY+122,6,'#c2ac62',26+r()*14)}}},
 ]};
const SPEC_CAMP={ // 4 starry night camp with bonfires
 sky:['#0c1238','#262f78','#6a4f96'],sun:null,groundFill:'#2a2f62',night:1,milky:1,
 layers:[
  {f:.02,y0:0,y1:330,draw(c,r){for(let i=0;i<22;i++){const x=r()*TW,y=60+r()*200,g=c.createRadialGradient(x,y,1,x,y,70);g.addColorStop(0,'rgba(200,190,255,.1)');g.addColorStop(1,'rgba(200,190,255,0)');c.fillStyle=g;c.fillRect(x-70,y-70,140,140)}
    for(let i=0;i<3;i++){const x=r()*TW,y=110+r()*140,s=.5+r()*.5;cloud(c,x,y,s,'rgba(120,120,200,.3)','rgba(80,80,160,.22)',0)}}},
  {f:.08,y0:200,y1:GY,draw(c,r){const A=[[26,2],[12,6]],P=[r()*6,r()*6];hillPath(c,GY-66,A,P,GY+2);c.fillStyle='#222a64';c.fill();
    for(let i=0;i<9;i++){const x=r()*TW;palm(c,x,hillY(x,GY-66,A,P)+6,.32+r()*.12,'#1a2152','#1a2152',0,r()<.5?1:-1)}}},
  {f:.2,y0:220,y1:GY,draw(c,r){c.fillStyle='#1e2558';c.fillRect(-10,GY-10,TW+20,14);
    for(let i=0;i<5;i++){const x=i*TW/5+r()*120;tent(c,x,GY-6,.8+r()*.2,['#7c6fd0','#5f86c9','#b07cc9'][i%3],r)}
    for(let i=0;i<6;i++){const x=r()*TW;palm(c,x,GY-6,.55+r()*.15,'#182050','#182050',0,r()<.5?1:-1)}}},
  {f:.48,y0:120,y1:GY+4,draw(c,r){
    for(const bx of[380,1060]){for(const sd of[-1,1]){c.fillStyle='#7a5240';c.beginPath();c.roundRect(bx+sd*86-30,GY-14,60,16,8);c.fill();ol(c,.7,2.2)}}
    for(let i=0;i<4;i++){const x=i*TW/4+170+r()*40;palm(c,x,GY+2,.95+r()*.2,'#2a2f66','#233a6a',1,i%2?-1:1)}
    for(let i=0;i<3;i++){const x=i*TW/3+250+r()*60;lamp(c,x,GY+2,true)}}},
  {f:1,y0:GY-16,y1:GY+120,ground:1,draw(c,r){
    c.fillStyle='#363b7a';c.fillRect(0,GY,TW,120);c.fillStyle='#2d3168';c.fillRect(0,GY+62,TW,60);
    for(let i=0;i<70;i++){c.fillStyle=`rgba(200,210,255,${.2+r()*.5})`;c.beginPath();c.arc(r()*TW,GY+16+r()*90,1+r()*1.8,0,7);c.fill()}
    c.fillStyle='#3d6f88';c.fillRect(0,GY-2,TW,12);c.beginPath();c.moveTo(0,GY);c.lineTo(TW,GY);ol(c,.9,3);
    for(let i=0;i<34;i++)tufts(c,r()*TW,GY+1,3,'#4e8aa0',7+r()*5)}},
  {f:1.45,y0:GY+30,y1:GY+130,fg:1,draw(c,r){for(let i=0;i<8;i++){const x=r()*TW;tufts(c,x,GY+122,7,'#161b47',28+r()*16)}}},
 ]};
function starPath2(c,x,y,r,ri){c.beginPath();for(let i=0;i<10;i++){const a=-Math.PI/2+i*Math.PI/5,q=i%2?ri:r;c.lineTo(x+Math.cos(a)*q,y+Math.sin(a)*q)}c.closePath()}
const SPEC=[SPEC_FOREST,
 { // 1 cherry
  sky:['#ffb3cf','#ffdfec','#fff4e9'],sun:'#fff3f6',groundFill:'#e4c6b5',
  layers:[
   {f:.035,y0:0,y1:330,draw(c,r){for(let i=0;i<6;i++){const x=r()*TW,y=50+r()*180,s=.5+r()*.7;wrap(x,90*s,X=>cloud(c,X,y,s,'#fff8fb','#ffd6e4'))}}},
   {f:.08,y0:170,y1:GY,draw(c,r){mountains(c,r,GY-70,5,80,160,'#efd3ea','#fff6fb');mountains(c,r,GY-40,7,40,100,'#f2c4d9',null);
     for(let i=0;i<40;i++){c.fillStyle=r()<.5?'#ffb7cf':'#ffd0e0';c.beginPath();c.arc(r()*TW,GY-40-r()*40,6+r()*8,0,7);c.fill()}}},
   {f:.2,y0:250,y1:GY,draw(c,r){const A=[[18,2],[12,5]],P=[r()*6,r()*6];hillPath(c,GY-46,A,P,GY+2);c.fillStyle='#f8d3df';c.fill();hillTop(c,GY-46,A,P);ol(c,.3,2.2);
     for(let i=0;i<12;i++){const x=r()*TW,y=hillY(x,GY-46,A,P)+6;wrap(x,40,X=>roundTree(c,X,y,.5+r()*.2,'#ffb6cd','#ffd9e5','#b38a7a'))}}},
   {f:.48,y0:200,y1:GY+4,draw(c,r){
     for(let i=0;i<3;i++){const x=i*TW/3+r()*160;wrap(x,150,X=>cherryTree(c,X,GY+2,1+r()*.25,r,['#ffb3cb','#ffd3e0','#fff']))}
     for(let i=0;i<5;i++){const x=r()*TW;wrap(x,60,X=>{c.beginPath();c.arc(X,GY,22,Math.PI,0);c.arc(X+24,GY,16,Math.PI,0);c.fillStyle='#b9e0a0';c.fill();ol(c,.5,2.2);flower(c,X,GY-12,4,'#ff9fbf');flower(c,X+20,GY-8,4,'#fff')})}}},
   {f:1,y0:GY-16,y1:GY+120,ground:1,draw(c,r){
     c.fillStyle='#f0dccf';c.fillRect(0,GY,TW,120);
     for(let x=-64;x<TW;x+=64){for(let row=0;row<2;row++){const ox=row?32:0;c.beginPath();c.roundRect(x+ox+3,GY+14+row*36,58,32,8);c.fillStyle=row?'#ead0c0':'#f7e6db';c.fill();ol(c,.3,2)}}
     c.fillStyle='#e4c6b5';c.fillRect(0,GY+88,TW,40);
     c.fillStyle='#c6e3a6';c.fillRect(0,GY-2,TW,12);c.beginPath();c.moveTo(0,GY);c.lineTo(TW,GY);ol(c,.75,3);
     c.beginPath();c.moveTo(0,GY+10);c.lineTo(TW,GY+10);ol(c,.4,2);
     for(let i=0;i<70;i++){c.fillStyle=r()<.5?'#ffb3c7':'#ffd6e2';c.beginPath();c.ellipse(r()*TW,GY+14+r()*90,4,2.4,r()*3,0,7);c.fill()}
     for(let i=0;i<30;i++)tufts(c,r()*TW,GY+1,3,'#a8d48c',7+r()*5)}},
   {f:1.45,y0:GY+30,y1:GY+130,fg:1,draw(c,r){for(let i=0;i<7;i++){const x=r()*TW;wrap(x,50,X=>{c.beginPath();c.arc(X,GY+125,30,Math.PI,0);c.arc(X+30,GY+125,22,Math.PI,0);c.fillStyle='#ffc2d6';c.fill();ol(c,.5,2.4);flower(c,X-6,GY+104,5,'#fff','#ff8fae');flower(c,X+26,GY+112,4,'#ff9fbf')})}}},
  ]},
 { // 2 castle town
  sky:['#a5b0ff','#d9d9ff','#ffeef4'],sun:'#fff6fb',groundFill:'#c3bfd9',
  layers:[
   {f:.035,y0:0,y1:330,draw(c,r){for(let i=0;i<5;i++){const x=r()*TW,y=50+r()*180,s=.5+r()*.6;wrap(x,90*s,X=>cloud(c,X,y,s,'#ffffff','#e2e0ff'))}
     for(let i=0;i<2;i++){const x=r()*TW,y=70+r()*120;wrap(x,40,X=>{c.fillStyle=i?'#ffd25e':'#ff9fb8';c.beginPath();c.arc(X,y,24,0,7);c.fill();ol(c,.5,2.2);
      c.strokeStyle='rgba(255,255,255,.7)';c.lineWidth=3;c.beginPath();c.ellipse(X,y,9,24,0,0,7);c.stroke();c.beginPath();c.moveTo(X-14,y+20);c.lineTo(X-6,y+38);c.moveTo(X+14,y+20);c.lineTo(X+6,y+38);ol(c,.55,1.5);
      c.fillStyle='#c9a07f';c.beginPath();c.roundRect(X-8,y+36,16,11,3);c.fill();ol(c,.55,1.8)})}}},
   {f:.08,y0:60,y1:GY,draw(c,r){mountains(c,r,GY-50,6,40,110,'#d4d3f6',null);wrap(TW*.45,240,X=>castle(c,X,GY-30,1.05));wrap(TW*.92,120,X=>castle(c,X,GY-36,.55))}},
   {f:.22,y0:230,y1:GY,draw(c,r){c.fillStyle="#cfd0ef";c.fillRect(-2,GY-26,TW+4,30);
     let x=0;const walls=['#fff4e6','#ffe3ec','#e6f0ff','#fff9d9'],roofs=['#ff9fb2','#8fb8f0','#ffc76e','#b9a4f2'];
     const hs=[];while(x<TW-40){const w=56+r()*40,h=46+r()*50,g=18+r()*30;hs.push([w,h,walls[Math.floor(r()*4)],roofs[Math.floor(r()*4)],g]);x+=w+g}
     const k=TW/x;x=0;for(const[w,h,wl,rf,g]of hs){house(c,x,GY-4,w,h,wl,rf,r);x+=w+g*k+(w*(k-1))}}},
   {f:.5,y0:300,y1:GY+4,draw(c,r){
     const n=5;for(let i=0;i<n;i++){const x=i*TW/n+40;lamp(c,x,GY+2,true);if(i<n-1)bunting(c,x+9,x+TW/n-9+40-40,GY-88,r);else bunting(c,x+9,TW+49,GY-88,r)}
     for(let i=0;i<6;i++){const x=r()*TW;wrap(x,40,X=>{c.fillStyle='#a3d39d';c.beginPath();c.arc(X,GY-26,18,0,7);c.fill();ol(c,.55,2.2);c.fillStyle='#c29077';c.beginPath();c.roundRect(X-12,GY-10,24,12,3);c.fill();ol(c,.55,2);
       for(let k=0;k<3;k++){c.fillStyle='#ff8fae';c.beginPath();c.arc(X-8+k*8,GY-30+(k%2)*8,3.5,0,7);c.fill()}})}}},
   {f:1,y0:GY-16,y1:GY+120,ground:1,draw(c,r){
     c.fillStyle='#d8d5e8';c.fillRect(0,GY,TW,120);
     for(let row=0;row<5;row++)for(let x=-20;x<TW;x+=34){const ox=row%2?17:0,w=28+r()*4,hh=14+row*2;c.beginPath();c.ellipse(x+ox+16,GY+20+row*20+row*row,w/2,hh/2,0,0,7);c.fillStyle=r()<.5?'#e6e3f2':'#cdc9e0';c.fill();ol(c,.22,1.6)}
     c.fillStyle='#bab5d6';c.fillRect(0,GY-4,TW,14);c.beginPath();c.moveTo(0,GY-4);c.lineTo(TW,GY-4);ol(c,.75,3);c.beginPath();c.moveTo(0,GY+10);c.lineTo(TW,GY+10);ol(c,.45,2);
     for(let x=0;x<TW;x+=48){c.beginPath();c.moveTo(x,GY-4);c.lineTo(x,GY+10);ol(c,.35,1.6)}}},
   {f:1.45,y0:GY+30,y1:GY+130,fg:1,draw(c,r){for(let i=0;i<6;i++){const x=r()*TW;wrap(x,50,X=>{c.beginPath();c.arc(X,GY+126,28,Math.PI,0);c.arc(X+28,GY+126,24,Math.PI,0);c.fillStyle='#9fd29a';c.fill();ol(c,.5,2.4);
     for(let k=0;k<4;k++){c.fillStyle=k%2?'#ff8fae':'#fff';c.beginPath();c.arc(X-14+k*14,GY+110+(k%2)*6,4.5,0,7);c.fill()}})}}},
  ]},
 SPEC_FEST,SPEC_CAMP];
const BG={cache:{},
 build(ti){
  const key=ti+'@'+K;if(this.cache[key])return this.cache[key];
  const out=SPEC[ti].layers.map((L,i)=>{
   const h=L.y1-L.y0,cn=document.createElement('canvas');cn.width=Math.ceil(TW*K);cn.height=Math.ceil(h*K);
   const c=cn.getContext('2d');c.scale(K,K);c.translate(0,-L.y0);
   for(const dx of [-TW,0,TW]){c.save();c.translate(dx,0);L.draw(c,mul(ti*100+i*7+3));c.restore()}
   return{cn,L};
  });
  // keep only 2 themes cached
  const keys=Object.keys(this.cache);if(keys.length>=2)delete this.cache[keys[0]];
  return this.cache[key]=out;
 },
 milky:Array.from({length:260},()=>{const t=Math.random(),g=(Math.random()+Math.random()+Math.random()-1.5)*.09;return{x:t,y:.05+t*.42+g,s:.4+Math.random()*1.1,p:Math.random()*6}}),
 stars:Array.from({length:110},(_,i)=>({x:Math.random(),y:Math.random()*.78,s:.6+Math.random()*1.8,p:Math.random()*6}))
};
function drawLayer(c,lay,dist,drift=0){
 const {cn,L}=lay;const off=((dist*L.f+drift)%TW+TW)%TW;const h=L.y1-L.y0;
 for(let x=-off;x<W;x+=TW)c.drawImage(cn,x,L.y0,TW,h);
}
function drawSky(c,ti,t){
 const sp=SPEC[ti];
 const g=c.createLinearGradient(0,0,0,GY);g.addColorStop(0,sp.sky[0]);g.addColorStop(.62,sp.sky[1]);g.addColorStop(1,sp.sky[2]);
 c.fillStyle=g;c.fillRect(0,-1500,W,GY+1500);
 if(sp.milky){c.save();for(let i=0;i<6;i++){const t=i/5,x=t*W,y=(.05+t*.42)*GY,g=c.createRadialGradient(x,y,4,x,y,150);g.addColorStop(0,'rgba(190,170,255,.16)');g.addColorStop(1,'rgba(190,170,255,0)');c.fillStyle=g;c.fillRect(x-150,y-150,300,300)}
  for(const s of BG.milky){c.fillStyle=`rgba(255,250,235,${.35+.35*Math.sin(t*1.5+s.p*4)})`;c.fillRect(s.x*W,s.y*GY,s.s,s.s)}c.restore()}
 if(sp.night){
  for(const s of BG.stars){const tw=.45+.55*Math.sin(t*2+s.p*3);c.fillStyle=`rgba(255,250,220,${.25+.75*tw})`;c.beginPath();c.arc(s.x*W,s.y*GY,s.s,0,7);c.fill()}
  const mx=W*.8,my=92,hg=c.createRadialGradient(mx,my,10,mx,my,130);hg.addColorStop(0,'rgba(255,245,200,.45)');hg.addColorStop(1,'rgba(255,245,200,0)');c.fillStyle=hg;c.fillRect(mx-130,my-130,260,260);
  c.save();c.beginPath();c.rect(mx-60,my-60,120,120);c.arc(mx+22,my-12,37,0,7,true);c.clip();c.beginPath();c.arc(mx,my,42,0,7);c.fillStyle='#fff3c0';c.fill();ol(c,.4,2.5);
  c.fillStyle='rgba(240,220,150,.6)';c.beginPath();c.arc(mx-22,my+10,5,0,7);c.arc(mx-12,my+26,3.5,0,7);c.fill();c.restore();
  // shooting star
  const ph=(t*.23)%1;if(ph<.18){const k=ph/.18,sx=W*(.2+.5*((Math.floor(t*.23)*0.37)%1)),sy=40+k*90;const x=sx+k*260;
   const gr=c.createLinearGradient(x-120,sy-45,x,sy);gr.addColorStop(0,'rgba(255,255,255,0)');gr.addColorStop(1,`rgba(255,255,230,${1-k})`);
   c.strokeStyle=gr;c.lineWidth=3;c.beginPath();c.moveTo(x-120,sy-45);c.lineTo(x,sy);c.stroke()}
 }else if(sp.sunset){
  const sx=W*.72,sy=GY-150,hg=c.createRadialGradient(sx,sy,20,sx,sy,330);hg.addColorStop(0,'rgba(255,245,200,.9)');hg.addColorStop(.3,'rgba(255,200,150,.45)');hg.addColorStop(1,'rgba(255,170,140,0)');
  c.fillStyle=hg;c.fillRect(sx-330,sy-330,660,660);c.fillStyle=sp.sun;c.beginPath();c.arc(sx,sy,58,0,7);c.fill();
  c.fillStyle='rgba(255,180,150,.55)';for(let i=0;i<3;i++)c.fillRect(sx-70,sy+14+i*14,140,4+i);
 }else{
  const sx=W*.8,sy=86,hg=c.createRadialGradient(sx,sy,10,sx,sy,190);hg.addColorStop(0,'rgba(255,255,240,.85)');hg.addColorStop(.25,'rgba(255,250,225,.35)');hg.addColorStop(1,'rgba(255,250,225,0)');
  c.fillStyle=hg;c.fillRect(sx-190,sy-190,380,380);c.fillStyle=sp.sun;c.beginPath();c.arc(sx,sy,34,0,7);c.fill();
  c.save();c.globalAlpha=.12;c.fillStyle='#fff';c.translate(sx,sy);c.rotate(t*.05);
  for(let i=0;i<8;i++){c.rotate(Math.PI/4);c.beginPath();c.moveTo(0,0);c.lineTo(420,-26);c.lineTo(420,26);c.closePath();c.fill()}c.restore();
 }
}
function drawWorld(c,ti,dist,t,alpha,part){
 const L=BG.build(ti);c.save();c.globalAlpha=alpha;
 if(part==='back'){
  drawSky(c,ti,t);
  for(const lay of L){if(lay.L.fg)continue;drawLayer(c,lay,dist,lay.L.f<.05?t*6:0);
   if(lay.L.ground){c.fillStyle=SPEC[ti].groundFill;c.fillRect(0,lay.L.y1-1,W,1600)}}
 }else{for(const lay of L)if(lay.L.fg)drawLayer(c,lay,dist)}
 c.restore();
}
// =====================================================================
//  GAME STATE
// =====================================================================
let mode='menu',G=null,last=0;
const BASE_H=132;
const P={x:0,y:GY,vy:0,ground:true,jumps:0,slide:false,slideT:0,glide:false,onPlat:null,A:makeAnim()};
// ---- modes & daily challenge ----
const MODES={
 classic:{name:'클래식',icon:'🏃',desc:'최대한 멀리! 기본 무한 달리기'},
 coin:{name:'코인 러시',icon:'⭐',desc:'60초 동안 별을 최대한 많이'},
 survival:{name:'생존',icon:'🔥',desc:'하트 1개 · 시간이 갈수록 패턴이 빨라져요'},
 daily:{name:'오늘의 챌린지',icon:'📅',desc:'매일 바뀌는 조건 · 모두 같은 코스'},
};
const DAILY_MODS=[
 {id:'birds',name:'새들의 날',desc:'새가 자주 날아와요'},
 {id:'pillars',name:'기둥 숲',desc:'기둥이 아주 많아요'},
 {id:'moon',name:'달나라 모몽가',desc:'중력이 약해서 높이 붕~'},
 {id:'one',name:'하트 하나',desc:'하트 1개로 버티기'},
 {id:'towers',name:'탑 오르기',desc:'2단 점프 탑이 자주 나와요'},
 {id:'rich',name:'반짝반짝 데이',desc:'별 2배 · 아이템 없음'},
];
const todayKey=()=>{const d=new Date();return d.getFullYear()*10000+(d.getMonth()+1)*100+d.getDate()};
function dailyInfo(){const k=todayKey();const r=mul(k*7919);r();r();return{key:k,seed:k*104729,mod:DAILY_MODS[Math.floor(r()*DAILY_MODS.length)]}}
let curMode=S.lastMode&&MODES[S.lastMode]?S.lastMode:'classic';
const ITEM_INFO={
 magnet:{name:'코인 자석',col:'#ff8fae',desc:'주변 별을 끌어당겨요'},wings:{name:'천사 날개',col:'#bfe2ff',desc:'하늘을 날며 장애물을 부숴요'},
 shield:{name:'보호막',col:'#8fd8ff',desc:'한 번 부딪혀도 괜찮아요'},frenzy:{name:'폭주 모드',col:'#ffb36b',desc:'점수 2배 · 살짝 빨라져요'},
 coinx:{name:'별 보너스',col:'#ffd25e',desc:'별이 2개씩 들어와요'},heal:{name:'하트',col:'#ff8fae',desc:'하트 1개 회복'}};
const itemDur=k=>({magnet:8+lv('magnet'),wings:6,shield:12+lv('shield')*2,frenzy:7,coinx:9}[k]||0)*(1+lv('dur')*.08);
const SEC_INFO={coins:{name:'별 소나기 구간!',col:'#ffd25e'},bonus:{name:'보너스 구름길! 점수 ×2',col:'#c8b6ff'},
 chase:{name:'뭔가 쫓아온다…!',col:'#ff8fae'},gauntlet:{name:'연속 장애물 구간!',col:'#9fd8ff'}};
function newGame(){
 if(window.FB_STATS)window.FB_STATS.bump(['plays']);
 const daily=curMode==='daily'?dailyInfo():null,mod=daily?daily.mod.id:'';
 const hp=curMode==='survival'||mod==='one'?1:3+lv('hp');
 G={mode:curMode,daily,mod,rng:daily?mul(daily.seed):Math.random,
  dist:0,score:0,stars:0,hp,maxhp:hp,obs:[],items:[],coins:[],plats:[],parts:[],drafts:[],fever:0,feverT:0,boost:0,next:700,t:0,
  theme:0,prev:-1,fade:1,hurt:0,shake:0,safe:0,base:360,speed:0,spBase:360,f:1,itemCD:5,gmul:mod==='moon'?.8:1,
  fx:{magnet:0,wings:0,shield:0,frenzy:0,coinx:0},wingGrace:0,
  combo:0,maxCombo:0,lastClear:0,coinRun:0,
  sec:null,nextSec:curMode==='coin'?5000:14000,wx:null,wxI:0,nextWx:26000,chaseA:0,friend:null,
  st:{near:0,dbl:0,items:0,shieldUsed:false,gauntlet:0,gold:0},itemsBy:{},newAch:[],achT:0,
  timeLeft:curMode==='coin'?60:0,recordShown:false,banner:null,deadKind:'',
  skin:SKINS.find(s=>s.id===S.skin)||SKINS[0],petals:[],flies:[],leaves:[],rain:[],emote:null,emoteCD:0,dead:0,dizzy:0,tearT:0};
 Object.assign(P,{y:GY,vy:0,ground:true,onPlat:null,jumps:0,slide:false,slideT:0,glide:false,A:makeAnim(),req:null,windJ:0,windS:0,jumpAt:-9,landAt:-9,slideAt:-9,fastFall:false});
 slideHold=false;jumpHold=false;
 BG.build(0);setTimeout(()=>BG.build(1),300);
 if(curMode==='coin')banner('코인 러시! 60초','#ffd25e');
 else if(curMode==='survival')banner('생존 모드 · 하트 1개','#ff8fae');
 else if(daily)banner('오늘의 챌린지: '+daily.mod.name,'#c8b6ff');
 TALK.cd=0;TALK.prev='';talk('start',1,true,1.4);if(!tutOn()&&G.mode!=='coin'){G.boost=2.4;setTimeout(()=>{if(G&&G.boost>0)banner('출발 대시!','#bfe8ff','부딪혀도 괜찮아요')},150)}
}
function banner(txt,col,sub=''){if(G)G.banner={txt,col,sub,t:2.4,max:2.4}}
// ---- expressions (painted by the sprite shader) ----
const EX_MAP={happy:'shine',star:'shine',smug:'shine'}; // board-only faces: sparkle eyes & tears
const EX_PRI={shine:1,smug:2,star:3,happy:4,tears:5};
function setExpr(A,k,d){k=EX_MAP[k]||k;const e=A.ex;if(e.k&&e.t>.15&&EX_PRI[e.k]>EX_PRI[k])return;if(e.k===k&&e.t>0){e.t=Math.max(e.t,d);e.d=Math.max(e.d,e.t);return}e.k=k;e.t=d;e.d=d}
function exprAlpha(A){const e=A.ex;if(!e.k||e.t<=0)return 0;return clamp(Math.min(e.t/.18,(e.d-e.t)/.1),0,1)}
function exprOut(A,time){const e=A.ex,a=exprAlpha(A);if(!a||e.k==='smug')return null;return{id:EXPR_ID[e.k],a,t:time}}
// ================= input =================
let slideHold=false,jumpHold=false;
// Input is deliberately weighty: every action has a short wind-up and lock-out window,
// and presses are buffered for a moment, so the player must time inputs instead of mashing.
const LAG={windJ:.05,windS:.05,airSlideLock:.28,dblLock:.18,landRec:.05,slideMin:.22,buf:.22};
function jump(){if(mode!=='play'||G.dead)return;jumpHold=true;P.req={k:'j',t:G.t}}
function jumpRelease(){jumpHold=false;P.glide=false}
function slideStart(){if(mode!=='play'||G.dead)return;slideHold=true;P.req={k:'s',t:G.t}}
function slideEnd(){slideHold=false}
const jumpV=()=>880*(1+lv('jump')*.05)*Math.sqrt(G.f);
const grav=()=>2600*G.f*G.gmul;
function liftoff(){
 P.vy=-capV(jumpV(),GY-P.y);P.onPlat=null;P.ground=false;P.jumps=1;P.glide=false;P.jumpAt=G.t;P.slide=false;
 squish(P.A,3.6);SFX.jump();setExpr(P.A,'shine',.55);talk('jump',.12);for(let i=0;i<5;i++)puff(P.x-6+R(-14,14),P.y,1);
}
// apex cap: the sprite (≈165px tall at full stretch) must stay on screen even with the jump upgrade
const MAXH=GY-185;
const capV=(v,h)=>Math.min(v,Math.sqrt(Math.max(0,2*grav()*(MAXH-h))));
function doubleJump(){
 G.st.dbl++; P.vy=-capV(jumpV()*.95,GY-P.y);P.jumps=2;P.glide=false;P.jumpAt=G.t;const A=P.A;A.flip=0;A.flipDir=1;squish(A,2);SFX.jump2();setExpr(A,'happy',.5);ring(P.x,P.y-60);
 talk('jump',.4);
}
function processInput(dt){
 if(G.fx.wings>0){P.req=null;P.windJ=0;P.windS=0;return}
 if(P.req&&G.t-P.req.t>LAG.buf)P.req=null;
 if(P.windJ>0){P.windJ-=dt;if(P.windJ<=0)liftoff()}
 if(P.windS>0){P.windS-=dt;if(P.windS<=0&&P.ground){P.slide=true;P.slideAt=G.t;P.slideT=.45;SFX.slide();squish(P.A,-2.2);talk('slide',.3)}}
 const r=P.req;if(!r||P.windJ>0||P.windS>0)return;
 if(r.k==='j'){
  if(P.ground){
   if(G.t<P.landAt+LAG.landRec)return;
   if(P.slide){if(G.t-P.slideAt<LAG.slideMin)return;P.slide=false;squish(P.A,2)}
   P.windJ=LAG.windJ;squish(P.A,-2.6);P.req=null;
  }else if(P.jumps<2&&G.t-P.jumpAt>=LAG.dblLock/Math.sqrt(G.f)){doubleJump();P.req=null}
 }else{
  if(P.ground){if(P.slide){P.req=null;return}if(G.t<P.landAt+LAG.landRec*.5)return;P.windS=LAG.windS;P.req=null}
  else if(G.t-P.jumpAt>=LAG.airSlideLock/Math.sqrt(G.f)){P.vy=Math.max(P.vy,950*Math.sqrt(G.f*G.gmul));P.glide=false;P.fastFall=true;P.req=null}
 }
}
addEventListener('keydown',e=>{
 if(e.target&&/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName))return; // typing in a form
 if(['Space','ArrowUp','KeyW'].includes(e.code)){e.preventDefault();if(!e.repeat&&mode==='play')jump()}
 else if(['ArrowDown','KeyS'].includes(e.code)){e.preventDefault();if(!slideHold)slideStart()}
 else if(['KeyP','Escape'].includes(e.code)){if(mode==='play')pauseGame();else if(mode==='pause')resume()}
});
addEventListener('keyup',e=>{if(['ArrowDown','KeyS'].includes(e.code))slideEnd();if(['Space','ArrowUp','KeyW'].includes(e.code))jumpRelease()});
function holdBtn(el,down,up){
 el.addEventListener('pointerdown',e=>{e.preventDefault();e.stopPropagation();el.classList.add('on');down()});
 const u=()=>{el.classList.remove('on');up&&up()};
 el.addEventListener('pointerup',u);el.addEventListener('pointercancel',u);el.addEventListener('pointerleave',u);
}
holdBtn($('jumpBtn'),jump,jumpRelease);holdBtn($('slideBtn'),slideStart,slideEnd);
let sw=null;
cv.addEventListener('pointerdown',e=>{if(mode!=='play')return;const s=sw={x:e.clientX,y:e.clientY,dy:0,done:false};
 // press and hold: jump, then keep holding to glide (a swipe that is already moving is left alone)
 s.h=setTimeout(()=>{if(sw===s&&!s.done&&Math.abs(s.dy)<8&&mode==='play'){s.done='h';jump()}},110)});
cv.addEventListener('pointermove',e=>{if(!sw)return;const dy=sw.dy=e.clientY-sw.y;if(sw.done==='h'&&dy>30){jumpRelease();slideStart();sw.done='s'}if(sw.done)return;
 if(dy<-30){jump();sw.done='j'}else if(dy>30){slideStart();sw.done='s'}});
const swEnd=()=>{if(!sw)return;clearTimeout(sw.h);if(!sw.done){jump();jumpRelease()}else if(sw.done==='s')slideEnd();else jumpRelease();sw=null};
addEventListener('blur',()=>{if(sw)clearTimeout(sw.h);sw=null;jumpRelease();slideEnd()});
cv.addEventListener('pointerup',swEnd);cv.addEventListener('pointercancel',swEnd);
// ================= spawning =================
const rnd=()=>G.rng(),R2=(a,b)=>a+rnd()*(b-a),pick=a=>a[Math.floor(rnd()*a.length)];
function addStars(x,y,n,dx=44,arc=0){
 for(let i=0;i<n;i++){const k=n>1?i/(n-1):.5;G.coins.push({x:x+i*dx,y:y-Math.sin(k*Math.PI)*arc,r:15,got:0,ph:Math.random()*6})}
}
// difficulty 0..1.4 — classic/daily by distance, survival ramps with time, coin rush stays gentle
function diff(){if(G.mode==='survival')return Math.min(1.4,.25+G.t/60);if(G.mode==='coin')return Math.min(.55,G.t/80);return Math.min(1,G.dist/72000)}
// height a single jump reaches (gravity and impulse both scale with speed, so it is speed-independent)
const singleApex=()=>Math.min(267,149*Math.pow(1+lv('jump')*.05,2)/G.gmul);
const GAUNTLET=['low','pillar','tower','bird','low','combo','tower','pillar'];
function spawn(){
 const x=W+60,d=diff(),th=G.theme,SP=G.spBase;G.spawnN=(G.spawnN||0)+1;
 // no-obstacle sections: star waves / cloud stairs
 if(G.sec&&G.sec.k==='coins'){
  const n=10,amp=R2(30,70),y0=GY-R2(60,150);
  for(let i=0;i<n;i++)G.coins.push({x:x+i*46,y:y0-Math.sin(i/(n-1)*Math.PI*2)*amp,r:15,got:0,ph:i});
  G.next=G.dist+n*46+SP*.5;return}
 if(G.sec&&G.sec.k==='bonus'){
  const h1=GY-R2(100,120),h2=h1-R2(80,92);
  G.plats.push({x,y:h1,w:240},{x:x+290,y:h2,w:260});addStars(x+20,h1-46,5,44,0);addStars(x+310,h2-46,6,42,0);addStars(x+40,GY-30,8,48,0);
  G.next=G.dist+620+SP*.4;return}
 const pool=['low','low','pillar','pillar','bird','tall','wide'];
 if(d>.2)pool.push('tower','sky');
 if(d>.06)pool.push('bramble');
 if(d>.25)pool.push('bramble','canyon');
 if(d>.55)pool.push('canyon','bramble');
 if(d>.3)pool.push('pillar','bird','combo');
 if(d>.6)pool.push('combo','tall','tower','birdlow');
 if(d>1)pool.push('combo','birdlow','tower');
 if(G.mod==='birds')pool.push('bird','bird','birdlow');
 if(G.mod==='pillars')pool.push('pillar','pillar','pillar','combo');
 if(G.mod==='towers')pool.push('tower','tower','sky');
 let t=pick(pool);
 if(G.sec&&G.sec.k==='gauntlet'){t=GAUNTLET[G.sec.i%GAUNTLET.length];G.sec.i++}
 if(tutOn()&&G.spawnN<=5)t=['low','pillar','low','bird','wide'][G.spawnN-1];
 let gapK=1;
 if(t==='low'){G.obs.push({t:'low',x,y:GY-52,w:56,h:52,th});addStars(x-40,GY-120,4,44,70)}
 else if(t==='wide'){G.obs.push({t:'wide',x,y:GY-46,w:120,h:46,th});addStars(x-30,GY-130,5,46,80)}
 else if(t==='tall'){G.obs.push({t:'tall',x,y:GY-96,w:50,h:96,th});addStars(x-10,GY-200,3,40,30)}
 else if(t==='pillar'){G.obs.push({t:'pillar',x,y:-20,w:78,h:GY-84+20,th});addStars(x-60,GY-26,5,44,0)}
 else if(t==='bird'){G.obs.push({t:'bird',x,y:GY-104,w:60,h:34,th,ph:rnd()*6});addStars(x-20,GY-26,4,44,0)}
 else if(t==='combo'){G.obs.push({t:'low',x,y:GY-52,w:56,h:52,th});G.obs.push({t:'pillar',x:x+SP*.85,y:-20,w:78,h:GY-84+20,th});addStars(x-40,GY-120,3,44,40);gapK=1.7}
 // double-jump designs ----------------------------------------------------
 else if(t==='tower'){ // taller than one jump: jump, then jump again on the way up
  const h=Math.round(clamp(singleApex()+20,150,215));G.obs.push({t:'tower',x,y:GY-h,w:52,h,th});addStars(x-50,GY-h-60,5,40,50);gapK=1.3}
 else if(t==='sky'){ // cloud steps: one jump reaches the low cloud, jump again from it for the star cloud
  const p1={x,y:GY-112,w:230},p2={x:x+300,y:GY-205,w:250};G.plats.push(p1,p2);
  addStars(p2.x+24,p2.y-46,6,40,0);addStars(p1.x+30,p1.y-46,4,44,0);
  if(d>.45)G.obs.push({t:'low',x:x+360,y:GY-52,w:56,h:52,th});
  gapK=1.9}
 else if(t==='birdlow'){ // hedge then a bird right after: jump the hedge, then slide or double-jump the bird
  G.obs.push({t:'low',x,y:GY-52,w:56,h:52,th});G.obs.push({t:'bird',x:x+SP*.95,y:GY-104,w:60,h:34,th,ph:rnd()*6});addStars(x-40,GY-120,3,44,40);gapK=1.8}
 // glide designs (flying squirrel!) ----------------------------------------
 else if(t==='bramble'){ // thorn field: one jump falls short, hold jump to glide across
  const rf=Math.sqrt(G.f),w=Math.round(clamp(265*rf,250,560));G.obs.push({t:'bramble',x,y:GY-30,w,h:30,th});
  for(let i=0;i<7;i++){const k=i/6;G.coins.push({x:x+30+k*(w-40),y:GY-150+k*55-Math.sin(k*Math.PI)*24,r:15,got:0,ph:i})}gapK=1+w/SP*.9}
 else if(t==='canyon'){ // long thorn canyon with an updraft: glide into the wind to soar over the rest
  const rf=Math.sqrt(G.f),w=Math.round(clamp(720*rf,640,1400)),dx0=Math.round(w*.3),dw=Math.round(220*rf);
  G.obs.push({t:'bramble',x,y:GY-30,w,h:30,th,canyon:1});G.drafts.push({x:x+dx0,w:dw,t:0});
  for(let i=0;i<4;i++)G.coins.push({x:x+40+i*(dx0-60)/3,y:GY-150+i*14,r:15,got:0,ph:i});
  for(let i=0;i<5;i++)G.coins.push({x:x+dx0+dw*.5,y:GY-130-i*42,r:15,got:0,ph:i});
  addStars(x+dx0+dw+30,GY-300,Math.max(4,Math.floor((w-dx0-dw-60)/48)),48,-30);gapK=1+w/SP*.9}
 // items -------------------------------------------------------------------
 G.itemCD-=1;
 if(G.mod!=='rich'&&G.itemCD<=0&&rnd()<.5){
  G.itemCD=R2(5,9);
  const w=G.mode==='coin'?{magnet:4,coinx:4,wings:2,frenzy:1}:{magnet:3,wings:2,shield:3,frenzy:2,coinx:2,heal:G.mode==='survival'?0:(G.hp<G.maxhp?3:1)};
  let tot=0;for(const k in w)tot+=w[k];let r=rnd()*tot,k='magnet';for(const kk in w){r-=w[kk];if(r<=0){k=kk;break}}
  G.items.push({k,x:x+SP*.55,y:GY-170,ph:0});
 }
 // rare cute events
 const ev=rnd();
 if(ev<.022&&!G.sec)G.coins.push({x:x+SP*.5,y:GY-215,r:22,got:0,ph:0,gold:1});
 else if(ev>.982&&!G.friend)G.friend={t:7,x:-60,y:GY-200};
 G.next=G.dist+SP*R2(1.0,1.6)*gapK*(1.12-Math.min(d,1)*.18)*(G.mode==='coin'?1.35:1)*(G.sec&&G.sec.k==='gauntlet'?.92:1);
 if(G.mode==='coin'&&rnd()<.6)addStars(x+SP*.45,GY-R2(40,150),6,42,R2(0,50));
}
// ================= particles & emotes =================
function puff(x,y,big){G.parts.push({x,y,vx:R(-160,-40)-(big?0:G.speed*.15),vy:R(-70,-10),life:R(.35,.6),max:.6,r:big?R(9,14):R(4,8),k:big?'cloud':'puff'})}
function spark(x,y,c,n=8){for(let i=0;i<n;i++){const a=Math.random()*6.28,s=R(80,260);G.parts.push({x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,life:.55,max:.55,r:R(3,6),c,k:'star'})}}
function ring(x,y,c='#fff',r=20){G.parts.push({x,y,vx:-G.speed*.3,vy:0,life:.35,max:.35,r,c,k:'ring'})}
function floatText(x,y,txt,c,sz=26){G.parts.push({x,y,vx:0,vy:-70,life:.9,max:.9,txt,c,sz,k:'txt'})}
function heartPop(x,y){for(let i=0;i<4;i++)G.parts.push({x:x+R(-20,20),y,vx:R(-40,40),vy:R(-160,-90),life:.9,max:.9,r:R(8,12),k:'heart'})}
function confetti(x,y,n=40){const cols=['#ff8fae','#ffd25e','#a9cdf5','#c8b6ff','#9be3b0'];for(let i=0;i<n;i++){const a=R(-Math.PI*.92,-Math.PI*.08),s=R(240,620);G.parts.push({x:x+R(-30,30),y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,life:R(1.3,2.2),max:2.2,r:R(5,8),c:cols[i%5],k:'conf',rot:R(0,6)})}}
function shards(x,y){for(let i=0;i<16;i++){const a=i/16*6.28,s=R(200,380);G.parts.push({x:x+Math.cos(a)*44,y:y+Math.sin(a)*50,vx:Math.cos(a)*s,vy:Math.sin(a)*s-60,life:.75,max:.75,r:R(7,13),k:'shard',rot:a})}}
function say(txt,dur=1){if(!G)return;G.emote={txt,t:dur,max:dur}}
const LINES={
 basic:['똑바로 하란 말이야!','싫어 싫어~!','흥! 마음에 안 들어!','나 귀엽지?','칭찬해 줘!','당연히 내가 먼저야!','뭐 하는 거야~!','이 정도는 당연하지!','더 잘하란 말이야!','나한테 맡기라고!','어라? 왜 이러는 거야!','내가 제일 귀여워!','빨리빨리!','으으~ 마음에 안 들어!','나만 봐!'],
 start:['자, 출발하는 거야!','내가 보여줄게!','잘 보고 있으라고!'],
 run:['더 빨리!','비켜비켜~!','당연히 내가 제일 빠르지!','따라올 수 있겠어?','빨리빨리!'],
 jump:['이 정도쯤이야!','에잇!','높이 뛰는 거야!'],
 slide:['슝~!','비켜!','이것도 못 하겠어?'],
 item:['내 거야!','당연히 가져야지!','헤헤, 득템!','더 가져올 거야!'],
 hit:['아야! 뭐야!','누가 방해한 거야!','흥! 다시 할 거야!'],
 over:['아직 안 끝났거든!','다시 할 거야!','이번엔 제대로 하란 말이야!','으으~ 싫어!'],
 record:['봤지? 내가 최고야!','당연한 결과지!','더 칭찬해 줘!'],
 brag:['이 정도는 당연하지!','이 정도쯤이야!','당연히 내가 먼저야!','나 귀엽지?','칭찬해 줘!','봤지? 내가 최고야!'],
 grumpy:['흥! 마음에 안 들어!','으으~ 마음에 안 들어!','싫어 싫어~!','뭐 하는 거야~!'],
 surprise:['어라? 왜 이러는 거야!','뭐 하는 거야~!','누가 방해한 거야!'],
 cute:['나 귀엽지?','내가 제일 귀여워!','나만 봐!','칭찬해 줘!'],
};
const TALK={cd:0,last:{},prev:''};
// sit: situation; ch: chance; force: ignore the shared cooldown (start, hit, game over, record)
function talk(sit,ch=1,force=false,dur){
 if(!G||(!force&&(TALK.cd>0||Math.random()>ch)))return;const L=LINES[sit];
 const pool=L.filter(t=>t!==TALK.last[sit]&&t!==TALK.prev);const t=(pool.length?pool:L)[Math.floor(Math.random()*(pool.length||L.length))];
 TALK.last[sit]=t;TALK.prev=t;TALK.cd=force?2.2:3.2+Math.random()*1.5;say(t,dur||Math.min(1.9,.9+t.length*.05));G.chatT=R(9,14);
}
function toast(t){const el=$('toast');el.textContent=t;el.style.opacity=1;clearTimeout(toast.t);toast.t=setTimeout(()=>el.style.opacity=0,1600)}
const pickS=a=>a[Math.floor(Math.random()*a.length)];
// ================= collision =================
// collision boxes are fixed per state and independent of the drawn animation (squash/stretch never changes them)
function hitbox(){return P.slide?{x:P.x-34,y:P.y-56,w:68,h:56}:{x:P.x-25,y:P.y-98,w:50,h:98}}
const ov=(a,b)=>a.x<b.x+b.w&&a.x+a.w>b.x&&a.y<b.y+b.h&&a.y+a.h>b.y;
function obBox(o){
 if(o.t==='pillar')return{x:o.x+8,y:o.y,w:o.w-16,h:o.h};
 if(o.t==='bird')return{x:o.x+8,y:o.y+6,w:o.w-16,h:o.h-12};
 return{x:o.x+8,y:o.y+8,w:o.w-16,h:o.h-8};
}
// ================= achievements =================
const ACH=[
 {id:'d1000',name:'1,000m 달리기',desc:'한 판에 1,000m 달리기',rw:{coins:200},t:r=>r.m>=1000},
 {id:'d5000',name:'5,000m 달리기',desc:'한 판에 5,000m 달리기',rw:{coins:800},t:r=>r.m>=5000},
 {id:'d10000',name:'10,000m 마라톤',desc:'한 판에 10,000m 달리기',rw:{coins:2000},t:r=>r.m>=10000},
 {id:'c100',name:'별 부자',desc:'한 판에 별 100개 모으기',rw:{coins:300},t:r=>r.stars>=100},
 {id:'near10',name:'아슬아슬 장인',desc:'한 판에 아슬아슬 회피 10번',rw:{coins:300},t:r=>r.near>=10},
 {id:'dbl50',name:'뿅뿅 점프',desc:'2단 점프 누적 50번',rw:{coins:300},t:(r,s)=>s.dbl+r.dbl>=50,p:(r,s)=>[s.dbl+r.dbl,50]},
 {id:'item20',name:'아이템 수집가',desc:'아이템 누적 20개 사용',rw:{coins:300},t:(r,s)=>s.items+r.items>=20,p:(r,s)=>[s.items+r.items,20]},
 {id:'noshield',name:'맨몸의 용기',desc:'보호막 없이 5,000m 달리기',rw:{skin:'runner'},t:r=>r.m>=5000&&!r.shieldUsed},
 {id:'combo20',name:'콤보 마스터',desc:'콤보 20 달성',rw:{skin:'kinder'},t:r=>r.maxCombo>=20},
 {id:'gauntlet',name:'연속 장애물 돌파',desc:'연속 장애물 구간을 안 부딪히고 통과',rw:{coins:400},t:r=>r.gauntlet>=1},
 {id:'gold',name:'황금별 발견',desc:'아주 가끔 나오는 황금별 줍기',rw:{coins:300},t:r=>r.gold>=1},
 {id:'rush150',name:'코인 러시 달인',desc:'코인 러시에서 별 150개',rw:{coins:500},t:r=>r.mode==='coin'&&r.stars>=150},
 {id:'surv2000',name:'생존왕',desc:'생존 모드에서 2,000m',rw:{coins:500},t:r=>r.mode==='survival'&&r.m>=2000},
 {id:'daily',name:'오늘도 출석',desc:'오늘의 챌린지에서 300m 달리기',rw:{coins:200},t:r=>r.mode==='daily'&&r.m>=300},
 {id:'runs10',name:'꾸준한 모몽가',desc:'10판 플레이',rw:{coins:200},t:(r,s)=>s.runs>=10,p:(r,s)=>[s.runs,10]},
];
const meters=()=>Math.floor(G.dist/18);
function runStats(){return{m:meters(),stars:G.stars,near:G.st.near,dbl:G.st.dbl,items:G.st.items,shieldUsed:G.st.shieldUsed,maxCombo:G.maxCombo,gauntlet:G.st.gauntlet,gold:G.st.gold,mode:G.mode}}
const rwText=rw=>rw.skin?'스킨: '+skinName(rw.skin):'⭐ '+rw.coins.toLocaleString();
function checkAch(){
 if(!G)return;const r=runStats();
 for(const a of ACH){if(S.ach[a.id]||!a.t(r,S.stats))continue;
  S.ach[a.id]=Date.now();G.newAch.push(a.id);
  if(a.rw.coins)S.coins+=a.rw.coins;if(a.rw.skin&&!S.owned.includes(a.rw.skin))S.owned.push(a.rw.skin);
  save();if(mode==='play'){banner('🏆 업적: '+a.name,'#ffd25e',rwText(a.rw));SFX.ach()}}
}
// ================= combo & near miss =================
const mult=()=>1+Math.min(1,Math.floor(G.combo/5)*.1);
function feverAdd(v){if(!G||G.feverT>0||G.dead||G.mode==='coin'&&false)return;G.fever=Math.min(1,G.fever+v);
 if(G.fever>=1){G.fever=0;G.feverT=6;G.fx.frenzy=Math.max(G.fx.frenzy,6);banner('피버 타임!','#ffb36b','무적 · 점수 2배');SFX.combo();SFX.wings();confetti(P.x,P.y-90,30);setExpr(P.A,'shine',1.2);talk('brag',1,true)}}
function cleared(o){
 G.combo++;G.lastClear=G.t;G.maxCombo=Math.max(G.maxCombo,G.combo);
 if(G.combo%10===0){banner('콤보 '+G.combo+'!','#ffd25e','점수 ×'+mult().toFixed(1));SFX.combo();spark(P.x,P.y-80,'#ffd25e',14);
  if(G.combo>=20){setExpr(P.A,'star',1.3);confetti(P.x,P.y-90,24);talk('brag',1,true)}}
 const nearGap=o.minGap!=null&&o.minGap>=0&&o.minGap<=20;
 if(nearGap||o.lateSlide){
  G.st.near++;feverAdd(.06);const b=Math.round(50*mult());G.score+=b;floatText(P.x+20,P.y-150,'아슬아슬! +'+b,'#9fe3ff',24);SFX.near();ring(P.x,P.y-50,'#9fe3ff',30);
  setExpr(P.A,'smug',.9);talk('brag',.5)}
}
// ================= character animation (state → target pose) =================
function animatePlayer(dt){
 const A=P.A,T={sx:1,sy:1,lean:.1,bulge:0,rot:0,ty:0,dragX:-3,dragY:0,tailA:.3,legA:0,twist:0,scale:1};
 A.t+=dt;const sp=G?G.speed:380;
 const LEG=9;let gT=0,st='run';
 A.landT=Math.max(0,A.landT-dt);A.itemT=Math.max(0,A.itemT-dt);A.vicT=Math.max(0,A.vicT-dt);if(A.ex.t>0)A.ex.t-=dt;
 const timeUp=G&&G.deadKind==='time';
 if(G&&G.dead&&!timeUp){ // game over: sits down and cries (gentle sob bob, not a squash)
  st='gameover';const sob=Math.sin(A.t*7);
  T.sy=.93+.025*sob;T.sx=1.04-.015*sob;T.lean=-.03;T.rot=.03*Math.sin(A.t*3.5);T.dragY=2*sob;T.tailA=.12;A.tailP+=dt*2;T.bulge=.05;
  if(!P.ground){st='hit';T.rot=-.3;T.sx=.96;T.sy=1.04}
 }else if(timeUp){ // coin rush finished: happy little bounce
  st='victory';const b=Math.abs(Math.sin(A.t*6));T.ty=-14*b;T.sy=1+.06*b;T.sx=1-.04*b;T.tailA=.6;A.tailP+=dt*10;
 }else if(G&&G.fx.wings>0){ // flying with angel wings
  st='fly';T.sx=1.04;T.sy=.98;T.lean=.12;T.rot=.05*Math.sin(A.t*4);T.dragX=-8;T.dragY=3*Math.sin(A.t*14);T.tailA=.6;A.tailP+=dt*14;T.ty=-3;
 }else if(P.slide){
  st='slide';T.sy=.97;T.sx=1.03;T.lean=.06;T.bulge=.03;T.dragX=-10;T.dragY=3;T.tailA=.55;T.scale=.68;T.rot=.34;T.ty=0;
  T.sy+=.018*Math.sin(A.t*42);A.tailP+=dt*24;A.phase+=dt*9;T.legA=0;
 }else if(P.ground){
  gT=1;A.phase+=dt*(7.5+sp/48);
  const psi=2*A.phase,contact=Math.pow((1+Math.cos(psi))/2,3),flight=(1-Math.cos(psi))/2;
  T.ty=-(LEG+14*flight);
  T.sy=1-.12*contact+.08*flight;T.sx=1+.1*contact-.05*flight;
  T.lean=.15+.06*Math.sin(psi+.6)+(G&&G.fx.frenzy>0?.1:0);
  T.rot=.055*Math.sin(A.phase);T.twist=.5*Math.sin(A.phase);
  T.dragX=-5-sp/110;T.dragY=7*Math.sin(psi-1.5);
  T.tailA=.32;A.tailP+=dt*(8+sp/120);T.legA=7;A.flight=flight;
  if(A.landT>0){st='land';const k=A.landT/.16;T.sy*=1-.14*k;T.sx*=1+.1*k;T.ty*=1-k}
 }else{
  const vy=P.vy;
  if(P.glide){ // flying-squirrel glide: spread & flutter
   st='glide';T.sx=1.24;T.sy=.84;T.bulge=.14;T.lean=.16;T.rot=.12+.04*Math.sin(A.t*9);T.dragX=-12;T.dragY=-4+3*Math.sin(A.t*18);
   T.tailA=.7;A.tailP+=dt*26;T.ty=-4;
  }else if(vy<0){
   st=P.jumps>=2?'double':'rise';const s=clamp(-vy/900,0,1);T.sy=1+.24*s;T.sx=1-.15*s;T.dragY=12*s;T.lean=.06;T.rot=-.08*s;T.ty=-LEG*.6;T.tailA=.5;A.tailP+=dt*12;
  }else{
   st='fall';const f=clamp(vy/1000,0,1);T.sy=1+.12*f;T.sx=1-.07*f;T.dragY=-14*f;T.lean=.03;T.rot=.1*f;T.ty=-LEG*.4;T.tailA=.45;A.tailP+=dt*10;
  }
  if(A.flip>=0){T.sx=.86;T.sy=.86;T.bulge=.1;T.dragY=0}
 }
 if(P.windJ>0||P.windS>0){st='jumpPrep';T.sy=.86;T.sx=1.1;T.ty=0}
 const an=ANIM[G?G.skin.id:S.skin];
 if(!an.proc){T.lean*=.3;T.legA=0;T.twist*=.35;T.bulge*=.4;T.tailA*=.55;T.dragX*=.6;
  if(P.ground&&!P.slide&&!(G&&G.dead))T.ty=-9*(A.flight||0); // drawn feet touch the ground at contact
  if(P.slide&&!(G&&G.dead)){T.sx=1.03;T.sy=1+.022*Math.sin(A.t*42);T.lean=.04;T.bulge=.04;T.scale=1;T.rot=0;T.ty=0}}
 // overlays that mix into any state
 if(A.itemT>0){const k=Math.sin(Math.PI*A.itemT/.45);T.scale*=1+.07*k;T.dragY-=8*k}
 if(A.vicT>0&&!(G&&G.dead)){const k=Math.sin(Math.PI*A.vicT/.7);T.ty-=22*k;T.sy*=1+.06*k}
 if(G&&G.hurt>.9&&!G.dead){st='hit';T.rot-=.38;T.lean=-.2;T.dragX=10}
 A.state=st;
 if(A.flip>=0){A.flip+=dt/.46;if(A.flip>=1)A.flip=-1}
 A.flash=G&&G.hurt>0&&!G.dead?(Math.sin(G.hurt*30)>0?.55:0):0;
 springPose(A,T,dt);
 // ---- frame selection (sprite-sheet poses) ----
 if(G){let key;
  if(an.proc)key=an.idle;
  else if(timeUp)key=an.idle;
  else if(G.dead||G.hurt>.95)key=an.hurt;
  else if(P.slide)key=an.slide;
  else if(!P.ground)key=an.jump;
  else key=an.run[Math.floor(A.phase/Math.PI)%an.run.length];
  if(key!==A.key){const rr=an.run&&an.run.includes(key)&&an.run.includes(A.key);A.prevKey=A.key;A.key=key;A.xf=1;
   if(!rr&&A.prevKey&&!an.proc)squish(A,key===an.slide?-1.6:key===an.jump?1.4:-1.2)}
  A.xf=Math.min(1,A.xf+dt/.08);blinkStep(A.blink,dt)}
 A.gndv+=((gT-A.gnd)*260-A.gndv*26)*dt;A.gnd+=A.gndv*dt;
}
// paws in world space
function playerPaws(pose,size){
 const A=P.A,ph=A.phase,r=size.h*.068,out=[];
 for(let i=0;i<2;i++){const a=ph+i*Math.PI;out.push({gx:P.x+(-15*Math.cos(a))+(i?-6:8),gy:P.y-Math.max(0,Math.sin(a))*13,ga:-.25*Math.cos(a)})}
 let loc;
 if(P.slide)loc=[[.12,.1,-.5],[.22,.04,-.3]];
 else if(P.glide)loc=[[.16,.42,-1.1],[.84,.42,1.1],[.24,.06,-.5],[.76,.06,.5]];
 else if(G&&G.dead&&G.deadKind!=='time')loc=[[.3,.0,-.1],[.66,.0,.1],[.3,.42,-.6],[.7,.42,.6]];
 else if(!P.ground&&P.vy<0)loc=[[.35,.12,-.4],[.62,.1,.4]];
 else loc=[[.32,-.04,-.2],[.66,-.05,.2]];
 const res=[];
 loc.forEach((l,i)=>{const[bx,by]=bodyPt(pose,size,1,l[0],l[1]);const w={x:P.x+bx,y:P.y+by,a:l[2]+pose.rot};
  const gp=out[i%2];const g=clamp(A.gnd,0,1);
  if(i<2&&!P.slide&&!P.glide&&!(G&&G.dead))res.push({x:lerp(w.x,gp.gx,g),y:lerp(w.y,gp.gy,g),a:lerp(w.a,gp.ga,g)});else res.push(w)});
 return{list:res,r};
}
// ================= update =================
function land(fy,pl){
 const imp=clamp(P.vy/(1100*Math.sqrt(G.f)),.35,1.1);P.y=fy;P.vy=0;P.ground=true;P.onPlat=pl;P.jumps=0;P.glide=false;P.A.flip=-1;P.landAt=G.t;P.A.landT=.16;
 squish(P.A,-4.6*imp);SFX.land();for(let i=0;i<6;i++)puff(P.x+R(-26,26),fy,i<3);
 if(P.fastFall&&slideHold){P.slide=true;P.slideAt=G.t;P.slideT=.35;P.landAt=-9}P.fastFall=false;
}
function endSec(){
 const s=G.sec;G.sec=null;G.nextSec=G.dist+(G.mode==='coin'?R2(9000,12000):R2(20000,30000));
 if(s.k==='gauntlet'){if(!s.hit){G.st.gauntlet++;const b=Math.round(300*mult());G.score+=b;banner('완벽 돌파! +'+b,'#9fd8ff');confetti(P.x,P.y-80,30);SFX.record();setExpr(P.A,'happy',1.2)}else banner('돌파 성공!','#9fd8ff')}
 else if(s.k==='chase'){talk('brag',1,true);setExpr(P.A,'happy',1)}
}
function shieldBreak(o){
 G.fx.shield=0;G.safe=1;shards(P.x,P.y-60);ring(P.x,P.y-60,'#bfeaff',50);SFX.shield();squish(P.A,-2.4);G.shake=.2;
 if(o){o.dead=1;o.vy=-600;o.vx=480;o.rot=0;o.hit=1}
 talk('surprise',1,true);setExpr(P.A,'smug',1);
}
function update(dt){
 G.t+=dt;G.banner&&(G.banner.t-=dt)<=0&&(G.banner=null);
 if(G.dead){G.dead+=dt;P.vy+=2200*dt;P.y+=P.vy*dt;if(P.y>=GY){if(!P.ground){squish(P.A,-3);puff(P.x,GY,1);puff(P.x+10,GY,1)}P.y=GY;P.vy=0;P.ground=true}
  G.speed*=Math.pow(.15,dt);const dx=G.speed*dt;G.dist+=dx;for(const o of G.obs)o.x-=dx;for(const c of G.coins)c.x-=dx;for(const i of G.items)i.x-=dx;for(const p of G.plats)p.x-=dx;
  if(G.deadKind!=='time'){G.tearT-=dt;if(G.tearT<=0&&P.ground){G.tearT=.14;const[hx,hy]=headPt();G.parts.push({x:hx+R(-16,16),y:hy+40,vx:R(-70,70),vy:R(-160,-80),life:.7,max:.7,r:R(3,5),c:'#9fd0ff',k:'dot'})}}
  G.dizzy+=dt;stepParts(dt);animatePlayer(dt);if(G.dead>2.1&&mode==='play')finishGame();return}
 if(G.mode==='coin'){const pv=Math.ceil(G.timeLeft);G.timeLeft-=dt;if(Math.ceil(G.timeLeft)!==pv&&G.timeLeft<=5&&G.timeLeft>0)tone(880,.08,'square',.05);
  if(G.timeLeft<=0){G.timeLeft=0;G.dead=.001;G.deadKind='time';banner('타임 업!','#ffd25e');SFX.record();setExpr(P.A,'happy',3);confetti(P.x,P.y-80,40);BGM.stop();return}}
 // speed ramps toward ×2.3; gravity and jump impulse scale with it so arcs stay the same height but get shorter
 G.f=G.mode==='survival'?1+2.4*(1-Math.exp(-G.t/80)):G.mode==='coin'?1+.6*(1-Math.exp(-G.t/30)):1+2.7*(1-Math.exp(-G.dist/18/6000));
 const fstep=Math.floor((G.f-1)/.25+1e-6);if(fstep>(G.fStep||0)){G.fStep=fstep;toast('속도 UP! ×'+G.f.toFixed(2));tone(520,.09,'triangle',.09,1.6);setTimeout(()=>tone(780,.12,'triangle',.09,1.4),90)}
 if(G.f>1.3&&Math.random()<dt*(G.f-1.3)*22)G.parts.push({x:W+40,y:R(70,GY-30),vx:-G.base*G.f*2.6,vy:0,life:.6,max:.6,r:R(30,90+G.f*20),c:G.f>2.6?'rgba(255,236,200,.95)':'#fff',k:'line'});
 const chase=G.sec&&G.sec.k==='chase';
 if(G.boost>0){G.boost=Math.max(0,G.boost-dt);if(Math.random()<dt*50)G.parts.push({x:P.x-30,y:P.y-R(10,90),vx:-900,vy:0,life:.25,max:.25,r:R(24,56),c:'#bfe8ff',k:'line'})}
 G.spBase=G.base*G.f;G.speed=G.spBase*(G.fx.frenzy>0?1.1:1)*(chase?1.06:1)*(1+.9*Math.min(1,G.boost/.6));
 processInput(dt);
 const dx=G.speed*dt;G.dist+=dx;
 const sm=(G.fx.frenzy>0?2:1)*(G.sec&&G.sec.k==='bonus'?2:1)*(chase?1.5:1);
 G.score+=dx/18*mult()*sm;
 // map / time of day follows distance
 const pr=G.dist/18,th=Math.floor(pr/MAP_EVERY)%SPEC.length;
 if(th!==G.theme){G.prev=G.theme;G.theme=th;G.fade=0;toast(THEMES[th].name+' 도착!');SFX.item();talk('run',1,true)}
 if(G.fade<1)G.fade=Math.min(1,G.fade+dt/2);
 if(Math.floor(pr)%MAP_EVERY>MAP_EVERY-260)BG.build((G.theme+1)%SPEC.length);
 // special sections
 if(!G.sec&&G.dist>=G.nextSec&&!tutOn()&&!G.dead){
  const opts=G.mode==='coin'?['coins','bonus']:G.mode==='survival'?['gauntlet','chase','gauntlet','coins']:['coins','bonus','chase','gauntlet'];
  const k=pick(opts);G.sec={k,t:k==='gauntlet'?60:k==='chase'?13:8,i:0,hit:false};banner(SEC_INFO[k].name,SEC_INFO[k].col);SFX.item();
  if(k==='chase'){talk('surprise',1,true);setExpr(P.A,'tears',.8)}else if(k!=='gauntlet')setExpr(P.A,'happy',1);
  if(k==='coins'||k==='bonus')G.next=Math.min(G.next,G.dist+G.spBase*.8)}
 if(G.sec){const s=G.sec;s.t-=dt;if(s.k==='coins'||s.k==='bonus')G.lastClear=G.t;
  if(s.k==='gauntlet'?(s.i>=GAUNTLET.length&&!G.obs.some(o=>!o.passed&&!o.dead))||s.t<=0:s.t<=0)endSec()}
 G.chaseA=clamp(G.chaseA+(chase?dt:-dt)*.9,0,1);
 // weather (decoration only: no effect on physics or spawns)
 if(!G.wx&&G.dist>=G.nextWx){G.wx={k:rnd()<.5?'rain':'wind',t:0,d:24};
  if(G.wx.k==='rain'){talk('grumpy',1,true);setExpr(P.A,'tears',.6)}else talk('grumpy',1,true)}
 if(G.wx){G.wx.t+=dt;G.wxI=clamp(Math.min(G.wx.t/3,(G.wx.d-G.wx.t)/3),0,1);if(G.wx.t>=G.wx.d){G.wx=null;G.wxI=0;G.nextWx=G.dist+R2(30000,50000)}}
 // physics
 P.x=playerX();
 for(const p of G.plats)p.x-=dx;
 for(const d of G.drafts){d.x-=dx;d.t+=dt}G.drafts=G.drafts.filter(d=>d.x+d.w>-80);
 const inDraft=G.drafts.some(d=>P.x>d.x&&P.x<d.x+d.w);
 const wasW=G.fx.wings>0;
 for(const k in G.fx)G.fx[k]=Math.max(0,G.fx[k]-dt);
 if(wasW&&G.fx.wings<=0){G.wingGrace=1.2;P.vy=0;P.jumps=1;P.jumpAt=G.t-1;talk('brag',.5)}
 if(G.fx.wings>0){
  const ty=GY-140+Math.sin(G.t*3)*10;P.ground=false;P.onPlat=null;P.slide=false;P.glide=false;P.jumps=1;P.fastFall=false;
  P.vy+=((ty-P.y)*30-P.vy*9)*dt;P.y+=P.vy*dt;
  if(Math.random()<dt*14)G.parts.push({x:P.x-30,y:P.y-R(30,80),vx:-300,vy:R(-20,20),life:.5,max:.5,r:R(3,5),c:'#fff',k:'feather'});
 }else if(!P.ground){
  const falling=P.vy>0;
  P.glide=falling&&jumpHold&&!slideHold&&!P.fastFall&&G.t-P.jumpAt>.25;
  P.vy+=grav()*(P.vy<0?1:1.15)*dt;
  if(inDraft&&jumpHold&&!slideHold&&!P.fastFall&&G.t-P.jumpAt>.12){ // updraft: hold to ride the wind upward
   P.glide=true;const top=GY-300;P.vy=Math.max(P.vy-(grav()*1.2+2400*Math.sqrt(G.f))*dt,-430*Math.sqrt(G.f));if(P.y<top+40)P.vy=Math.max(P.vy,(P.y-top-40)*4);
   if(!G.draftSaid){G.draftSaid=1;talk('jump',1,true);S.stats.glideHint=(S.stats.glideHint||0)+1}}
  if(P.glide){P.vy=Math.min(P.vy,(150-lv('jump')*8)*Math.sqrt(G.f));if(Math.random()<dt*20)G.parts.push({x:P.x-40,y:P.y-R(20,70),vx:-500,vy:0,life:.2,max:.2,r:R(14,26),c:'rgba(255,255,255,.9)',k:'line'})}
  if(G.wingGrace>0)P.vy=Math.min(P.vy,260);
  const py=P.y;P.y+=P.vy*dt;
  let fy=GY,pl=null;
  if(P.vy>0)for(const p of G.plats)if(P.x+20>p.x&&P.x-20<p.x+p.w&&py<=p.y+1&&P.y>=p.y){fy=p.y;pl=p;break}
  if(P.y>=fy)land(fy,pl);
 }else if(P.onPlat){const p=P.onPlat;P.y=p.y;if(P.x-20>p.x+p.w){P.onPlat=null;P.ground=false;P.jumps=1;P.vy=0;P.jumpAt=G.t-1;P.slide=false}}
 if(P.slide){P.slideT-=dt;if(P.slideT<=0&&!slideHold){P.slide=false;squish(P.A,2.6)}
  if(Math.random()<dt*30)G.parts.push({x:P.x+30,y:P.y-2,vx:R(-260,-120),vy:R(-160,-60),life:.4,max:.4,r:R(3,5),c:'#fff',k:'dot'})}
 if(P.ground&&!P.slide){const ps=Math.sin(2*P.A.phase);if(ps>.97&&Math.random()<.5)puff(P.x-14,P.y-2,0)}
 G.wingGrace=Math.max(0,G.wingGrace-dt);G.safe=Math.max(0,G.safe-dt);G.hurt=Math.max(0,G.hurt-dt);G.shake=Math.max(0,G.shake-dt);G.emoteCD-=dt;TALK.cd-=dt;if(!G.dead&&P.ground&&!G.emote){G.chatT=(G.chatT==null?R(6,9):G.chatT)-dt;if(G.chatT<=0)talk(Math.random()<.6?'run':'basic',1)}
 if(G.fx.frenzy>0&&Math.random()<dt*40)G.parts.push({x:P.x-30,y:P.y-R(10,90),vx:-700,vy:0,life:.25,max:.25,r:R(20,46),c:'#ffd9a8',k:'line'});
 if(G.dist>=G.next)spawn();
 // obstacles: collision, near miss (separate from collision), combo
 G.feverT=Math.max(0,G.feverT-dt);
 const hb=hitbox(),smash=G.fx.wings>0||G.wingGrace>0||G.feverT>0||G.boost>0;
 for(const o of G.obs){
  o.x-=dx;if(o.t==='bird'){o.ph+=dt*12;o.x-=dt*60}
  if(o.dead){o.vy+=1800*dt;o.y+=o.vy*dt;o.x+=o.vx*dt;o.rot+=dt*9;continue}
  const bb=obBox(o);
  if(hb.x<bb.x+bb.w&&hb.x+hb.w>bb.x&&!o.hit){
   const gap=o.t==='pillar'?hb.y-(bb.y+bb.h):o.t==='bird'?(hb.y+hb.h<=bb.y?bb.y-(hb.y+hb.h):hb.y-(bb.y+bb.h)):bb.y-(hb.y+hb.h);
   o.minGap=Math.min(o.minGap==null?1e9:o.minGap,gap);
   if(o.firstOv==null){o.firstOv=G.t;o.lateSlide=P.slide&&G.t-P.slideAt<.16&&(o.t==='pillar'||o.t==='bird')}}
  if(ov(hb,bb)){
   if(smash&&o.t==='bramble'){o.hit=1}
   else if(smash){o.dead=1;o.vy=-700;o.vx=520;o.rot=0;G.score+=20;floatText(o.x,o.y,'+20','#ff8fae');spark(o.x+o.w/2,o.y+o.h/2,'#ffd25e');tone(820,.08,'square',.05,.5)}
   else if(G.safe>0||G.hurt>0){o.hit=1}
   else if(G.fx.shield>0)shieldBreak(o);
   else{
    if(window.__hitlog&&!o.hl){o.hl=1;__hitlog.push(o.t+'@'+Math.floor(G.dist/18))}
    o.hit=1;G.hp--;if(G.sec)G.sec.hit=true;if(S.vib&&navigator.vibrate)try{navigator.vibrate(45)}catch(e){}
    G.hurt=1.3;G.shake=.3;G.dizzy=0;SFX.hit();spark(P.x,P.y-60,'#ff8fae');squish(P.A,-3.5);setExpr(P.A,'tears',1.3);
    if(G.combo>=5)floatText(P.x,P.y-150,'콤보 끝…','#c9cde0',20);G.combo=0;
    talk('hit',1,true);if(G.hp<=0){die();return}}
  }else if(!o.passed&&o.x+o.w<P.x-25){o.passed=1;
   if(!o.hit&&!o.dead)cleared(o);
   if(o.t==='tower'&&!o.hit)S.stats.towerHint=(S.stats.towerHint||0)+1;
   if(o.t==='bramble'&&!o.hit){S.stats.glideHint=(S.stats.glideHint||0)+1;if(o.canyon){const b=Math.round(150*mult());G.score+=b;floatText(P.x+20,P.y-150,'바람 타기 성공! +'+b,'#9fe3ff',24)}}
   if(!o.hit&&tutOn()){const duck=o.t==='pillar'||o.t==='bird';S.tut[duck?'s':'j']++;if(S.tut.j>=3&&S.tut.s>=2){S.tut.done=true;toast('준비 완료! 이제 진짜 달려봐요');SFX.item()}save()}}
 }
 G.obs=G.obs.filter(o=>o.x+o.w>-200&&o.y<H+200);
 if(G.combo>0&&G.t-G.lastClear>7){if(G.combo>=5)floatText(P.x,P.y-150,'콤보 시간 초과','#c9cde0',20);G.combo=0}
 // stars
 const mag=G.fx.magnet>0?230+lv('magnet')*35:G.fx.wings>0?120:0,cx=P.x,cy=P.y-(P.slide?24:50),val=(G.fx.coinx>0?2:1)*(G.mod==='rich'?2:1);
 for(const c of G.coins){
  c.x-=dx;c.ph+=dt*4;const ddx=cx-c.x,ddy=cy-c.y,dd=Math.hypot(ddx,ddy)||1;
  if(mag&&dd<mag+20){c.x+=ddx/dd*900*dt;c.y+=ddy/dd*900*dt}
  if(dd<(c.gold?52:42)){c.got=1;
   if(c.gold){G.stars+=25;G.st.gold++;G.score+=250*mult();banner('황금별 발견! +25','#ffd25e','럭키~!');SFX.rare();confetti(c.x,c.y,36);setExpr(P.A,'star',1.5);talk('item',1,true)}
   else{G.stars+=val;G.score+=10*val*mult();G.coinRun++;SFX.coin();feverAdd(.011);if(!P.A.ex.k||P.A.ex.t<=0||P.A.ex.k==='happy')setExpr(P.A,'happy',.3)}
   G.parts.push({x:c.x,y:c.y,vx:0,vy:-120,life:.35,max:.35,r:12,c:'#ffd25e',k:'star'});
   if(val>1)floatText(c.x,c.y-10,'×2','#ffd25e',18);
   if(G.coinRun%25===0){talk('item',.6);heartPop(P.x,P.y-120)}}
 }
 G.coins=G.coins.filter(c=>!c.got&&c.x>-40);
 G.plats=G.plats.filter(p=>p.x+p.w>-60);
 for(const it of G.items){
  it.x-=dx;it.ph+=dt*3;
  if(Math.hypot(cx-it.x,cy-it.y)<54){it.got=1;spark(it.x,it.y,'#fff',12);squish(P.A,2.4);P.A.itemT=.45;
   G.st.items++;G.itemsBy[it.k]=(G.itemsBy[it.k]||0)+1;const inf=ITEM_INFO[it.k];floatText(it.x,it.y-40,inf.name+'!',inf.col,24);
   if(it.k==='heal'){G.hp=Math.min(G.maxhp,G.hp+1);heartPop(P.x,P.y-110);talk('item',1,true);SFX.squeak();setExpr(P.A,'happy',.9)}
   else{G.fx[it.k]=itemDur(it.k);
    if(it.k==='wings'){SFX.wings();P.vy=-320;P.slide=false;talk('item',1,true);setExpr(P.A,'star',1)}
    else{SFX.item();setExpr(P.A,it.k==='frenzy'?'star':'shine',1);talk('item',1,true)}
    if(it.k==='shield')G.st.shieldUsed=true}}
 }
 G.items=G.items.filter(i=>!i.got&&i.x>-60);
 // new record moment
 const best=S.bestBy[G.mode]||0,metric=G.mode==='coin'?G.stars:Math.floor(G.score);
 if(!G.recordShown&&best>0&&metric>best){G.recordShown=true;banner('신기록 돌파!','#ff8fae','최고 기록 '+best.toLocaleString()+' 넘었다!');confetti(P.x,P.y-80,50);SFX.record();setExpr(P.A,'happy',1.6);P.A.vicT=.7;talk('record',1,true,1.6)}
 G.achT-=dt;if(G.achT<=0){G.achT=.5;checkAch()}
 if(G.friend){const f=G.friend;f.t-=dt;f.x=lerp(f.x,f.t>0?P.x+70:-120,dt*2);f.y=lerp(f.y,P.y-170+Math.sin(G.t*5)*12,dt*3);if(f.t<=0&&f.x<-100)G.friend=null;
  if(!f.said){f.said=1;talk('cute',1,true);setExpr(P.A,'happy',1)}}
 stepParts(dt);
 animatePlayer(dt);
}
function stepParts(dt){
 for(const p of G.parts){p.life-=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;
  if(p.k==='star'||p.k==='dot')p.vy+=420*dt;else if(p.k==='heart')p.vy+=120*dt;else if(p.k==='ring')p.r+=160*dt;
  else if(p.k==='conf'){p.vy+=520*dt;p.vx*=Math.pow(.4,dt);p.rot+=dt*8}else if(p.k==='shard'){p.vy+=700*dt;p.rot+=dt*10}else if(p.k==='feather'){p.vy+=40*dt;p.rot=(p.rot||0)+dt*4}}
 G.parts=G.parts.filter(p=>p.life>0);
 if(G.parts.length>500)G.parts.splice(0,G.parts.length-500);
 if(G.emote){G.emote.t-=dt;if(G.emote.t<=0)G.emote=null}
 const sp=G.speed;
 if(G.theme===1&&Math.random()<dt*10)G.petals.push({x:R(0,W+300),y:-10,vx:R(-80,-20),vy:R(40,90),r:R(4,7),a:Math.random()*6,s:Math.random()*6});
 for(const p of G.petals){p.x+=(p.vx-sp*.25)*dt+Math.sin(G.t*2+p.s)*30*dt;p.y+=p.vy*dt;p.a+=dt*3}
 G.petals=G.petals.filter(p=>p.y<GY+60&&p.x>-20);
 if(G.theme===4&&G.flies.length<18&&Math.random()<dt*6)G.flies.push({x:R(W*.3,W+100),y:R(GY-180,GY-20),p:Math.random()*6,life:R(4,8)});
 for(const f of G.flies){f.life-=dt;f.x-=sp*.5*dt;f.x+=Math.cos(G.t*1.3+f.p)*20*dt;f.y+=Math.sin(G.t*1.7+f.p)*18*dt}
 G.flies=G.flies.filter(f=>f.life>0&&f.x>-20);
 const I=G.wxI||0,wk=G.wx&&G.wx.k;
 if(wk==='rain')for(let i=0;i<Math.round(dt*260*I);i++)G.rain.push({x:R(-40,W+200),y:R(-60,-10),v:R(900,1200)});
 for(const r of G.rain){r.y+=r.v*dt;r.x-=(sp*.4+120)*dt}
 G.rain=G.rain.filter(r=>{if(r.y>=GY+R(0,40)){if(Math.random()<.3)G.parts.push({x:r.x,y:GY+4,vx:R(-40,40),vy:R(-90,-40),life:.25,max:.25,r:2,c:'rgba(220,235,255,.9)',k:'dot'});return false}return true});
 if(wk==='wind'&&Math.random()<dt*14*I)G.leaves.push({x:W+30,y:R(40,GY-20),vx:R(-700,-420),vy:R(-30,40),a:Math.random()*6,s:Math.random()*6,c:pickS(['#9ad78c','#ffc2d6','#ffd25e','#b9e8aa'])});
 for(const l of G.leaves){l.x+=l.vx*dt;l.y+=l.vy*dt+Math.sin(G.t*6+l.s)*60*dt;l.a+=dt*7}
 G.leaves=G.leaves.filter(l=>l.x>-30);
 if(wk==='wind'&&Math.random()<dt*10*I)G.parts.push({x:W+40,y:R(60,GY-20),vx:-900,vy:0,life:.6,max:.6,r:R(40,90),c:'rgba(255,255,255,.75)',k:'line'});
}
function die(){BGM.stop();G.dead=.001;G.deadKind='ko';P.vy=-420;P.ground=false;P.onPlat=null;P.slide=false;P.glide=false;P.A.flip=-1;G.shake=.4;SFX.over();TALK.prev='';talk('over',1,true,2);setExpr(P.A,'tears',4)}
// ================= drawing =================
function rr(x,y,w,h,r){ctx.beginPath();ctx.roundRect(x,y,w,h,r)}
function stroke(lw=4){ctx.lineWidth=lw;ctx.strokeStyle=INK;ctx.lineJoin='round';ctx.lineCap='round';ctx.stroke()}
function starPath(x,y,r,ri=r*.5){ctx.beginPath();for(let i=0;i<10;i++){const a=-Math.PI/2+i*Math.PI/5,q=i%2?ri:r;ctx.lineTo(x+Math.cos(a)*q,y+Math.sin(a)*q)}ctx.closePath()}
function heart(x,y,s,fill,lw=3){ctx.beginPath();ctx.moveTo(x,y+s*.35);ctx.bezierCurveTo(x,y,x-s*.5,y-s*.05,x-s*.5,y+s*.3);ctx.bezierCurveTo(x-s*.5,y+s*.6,x-s*.1,y+s*.75,x,y+s*.95);
 ctx.bezierCurveTo(x+s*.1,y+s*.75,x+s*.5,y+s*.6,x+s*.5,y+s*.3);ctx.bezierCurveTo(x+s*.5,y-s*.05,x,y,x,y+s*.35);ctx.fillStyle=fill;ctx.fill();stroke(lw)}
function drawTower(o){
 const {x,y,w,h}=o,th=o.th,n=3,bh=h/n;
 const cols=[['#c99f86','#e6c3a5'],['#ffc2d6','#ffe0ea'],['#c8b6ff','#e6ddff'],['#ff9b7a','#ffd2a8'],['#6c74c9','#9aa2ff']][th]||['#c99f86','#e6c3a5'];
 ctx.fillStyle='rgba(59,63,88,.16)';ctx.beginPath();ctx.ellipse(x+w/2,GY+3,w*.7,7,0,0,7);ctx.fill();
 for(let i=0;i<n;i++){const by=y+h-(i+1)*bh,ww=w-(i===n-1?6:0),bx=x+(w-ww)/2;
  ctx.fillStyle=cols[i%2];rr(bx,by+2,ww,bh-2,9);ctx.fill();stroke(3.5);
  ctx.fillStyle='rgba(255,255,255,.45)';rr(bx+6,by+8,7,bh-16,3);ctx.fill();
  ctx.strokeStyle='rgba(59,63,88,.3)';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(bx+8,by+bh*.5);ctx.lineTo(bx+ww-8,by+bh*.5);ctx.stroke()}
 // sleepy face on the top block + flag
 const fx=x+w/2,fy=y+bh*.55;ctx.strokeStyle=INK;ctx.lineWidth=2.4;
 ctx.beginPath();ctx.arc(fx-9,fy,3.2,Math.PI*1.1,Math.PI*1.9);ctx.stroke();ctx.beginPath();ctx.arc(fx+9,fy,3.2,Math.PI*1.1,Math.PI*1.9);ctx.stroke();
 ctx.fillStyle='rgba(255,143,174,.65)';ctx.beginPath();ctx.ellipse(fx-15,fy+6,4.5,2.8,0,0,7);ctx.ellipse(fx+15,fy+6,4.5,2.8,0,0,7);ctx.fill();
 ctx.beginPath();ctx.moveTo(fx,y+2);ctx.lineTo(fx,y-26);stroke(3);const wv=Math.sin(G.t*6)*3;
 ctx.fillStyle='#ffd25e';ctx.beginPath();ctx.moveTo(fx,y-26);ctx.quadraticCurveTo(fx+12,y-24+wv,fx+22,y-20);ctx.lineTo(fx,y-13);ctx.closePath();ctx.fill();stroke(2.5);
}
// thorn field: tangled vines with thorns and little berries, warning flag at the start
function drawBramble(o){
 const x0=Math.max(o.x,-40),x1=Math.min(o.x+o.w,W+60);if(x1<=x0)return;
 const vine=['#5f9a5a','#6f8f5a','#6c7f9a','#8a6a4a','#4d5a8a'][o.th],dark=['#3f6e3d','#4f6a3c','#4b5a72','#5f4630','#323c66'][o.th],berry=['#ff8fae','#ff9fbf','#c8b6ff','#ffb36b','#c9b8ff'][o.th];
 ctx.fillStyle='rgba(59,63,88,.16)';ctx.beginPath();ctx.ellipse((x0+x1)/2,GY+3,(x1-x0)/2+10,7,0,0,7);ctx.fill();
 const seg=26,start=Math.floor((x0-o.x)/seg)*seg;
 // back row mounds
 ctx.beginPath();ctx.moveTo(o.x+start,GY);
 for(let k=start;k<=Math.min(o.w,x1-o.x+seg);k+=seg){const xx=o.x+k,hh=22+7*Math.sin(k*.37);ctx.quadraticCurveTo(xx+seg/2,GY-hh-8,xx+seg,GY)}
 ctx.lineTo(o.x+Math.min(o.w,x1-o.x+seg),GY);ctx.closePath();ctx.fillStyle=dark;ctx.fill();ctx.lineWidth=3;ctx.strokeStyle=INK;ctx.lineJoin='round';ctx.stroke();
 // thorns + curly vines
 ctx.lineWidth=2.6;
 for(let k=start;k<=Math.min(o.w,x1-o.x);k+=seg){const xx=o.x+k+seg/2,hh=24+7*Math.sin(k*.37);
  ctx.fillStyle=vine;ctx.beginPath();ctx.moveTo(xx-7,GY-hh+6);ctx.lineTo(xx,GY-hh-10);ctx.lineTo(xx+7,GY-hh+6);ctx.closePath();ctx.fill();ctx.stroke();
  ctx.beginPath();ctx.arc(xx+9,GY-hh+14,6,Math.PI*.9,Math.PI*2.3);ctx.strokeStyle=vine;ctx.lineWidth=3.2;ctx.stroke();ctx.strokeStyle=INK;ctx.lineWidth=2.6;
  if((k/seg)%3===1){ctx.fillStyle=berry;ctx.beginPath();ctx.arc(xx-6,GY-hh+16,4.5,0,7);ctx.fill();ctx.stroke()}}
 // warning flag at the near edge
 if(o.x>-30&&o.x<W+40){const fx=o.x-4;ctx.beginPath();ctx.moveTo(fx,GY);ctx.lineTo(fx,GY-70);ctx.lineWidth=4;ctx.strokeStyle=INK;ctx.stroke();
  ctx.beginPath();ctx.moveTo(fx,GY-70);ctx.lineTo(fx+30,GY-61);ctx.lineTo(fx,GY-52);ctx.closePath();ctx.fillStyle='#ffd25e';ctx.fill();ctx.lineWidth=3;ctx.stroke();
  ctx.fillStyle=INK;ctx.font='13px Jua';ctx.textAlign='center';ctx.fillText('!',fx+10,GY-57)}
}
// updraft: soft rising column with swirls and leaves
function drawDrafts(){
 for(const d of G.drafts){if(d.x>W+40||d.x+d.w<-40)continue;ctx.save();
  const g=ctx.createLinearGradient(0,GY,0,GY-340);g.addColorStop(0,'rgba(160,230,255,.62)');g.addColorStop(.7,'rgba(200,245,255,.3)');g.addColorStop(1,'rgba(200,245,255,0)');ctx.fillStyle=g;
  ctx.beginPath();ctx.moveTo(d.x,GY);ctx.quadraticCurveTo(d.x-14,GY-170,d.x+8,GY-340);ctx.lineTo(d.x+d.w-8,GY-340);ctx.quadraticCurveTo(d.x+d.w+14,GY-170,d.x+d.w,GY);ctx.closePath();ctx.fill();
  ctx.strokeStyle='rgba(120,190,230,.5)';ctx.lineWidth=2.5;ctx.setLineDash([10,12]);ctx.lineDashOffset=-d.t*80;ctx.beginPath();ctx.moveTo(d.x+4,GY);ctx.quadraticCurveTo(d.x-10,GY-170,d.x+10,GY-330);ctx.moveTo(d.x+d.w-4,GY);ctx.quadraticCurveTo(d.x+d.w+10,GY-170,d.x+d.w-10,GY-330);ctx.stroke();ctx.setLineDash([]);
  ctx.strokeStyle='rgba(255,255,255,.95)';ctx.lineWidth=4;ctx.lineCap='round';
  for(let i=0;i<8;i++){const ph=((d.t*.9+i/8)%1),yy=GY-20-ph*300,xx=d.x+d.w*(.2+.6*((i*.37)%1))+Math.sin(d.t*3+i)*10;ctx.globalAlpha=Math.sin(ph*Math.PI);
   ctx.beginPath();ctx.moveTo(xx-12,yy+10);ctx.lineTo(xx,yy);ctx.lineTo(xx+12,yy+10);ctx.stroke()}
  ctx.globalAlpha=1;ctx.restore()}
}
function drawOb(o){
 ctx.save();
 if(o.dead){ctx.translate(o.x+o.w/2,o.y+o.h/2);ctx.rotate(o.rot);ctx.translate(-o.x-o.w/2,-o.y-o.h/2)}
 if(o.t==='tower'){drawTower(o);ctx.restore();return}
 if(o.t==='bramble'){drawBramble(o);ctx.restore();return}
 if(!o.dead&&o.t!=='pillar'&&o.t!=='bird'){ctx.fillStyle='rgba(59,63,88,.16)';ctx.beginPath();ctx.ellipse(o.x+o.w/2,GY+3,o.w*.6,7,0,0,7);ctx.fill()}
 if(o.t==='pillar'){
  const body=['#fffaf0','#f6dccd','#f3f0ff','#fff1e0','#6c74c9'][o.th],strp=['#9ad78c','#ff9fbf','#c8b6ff','#ff9b7a','#9fa8ff'][o.th],cap=['#ffd25e','#ff9fbf','#ffd25e','#ff7a6b','#c9b8ff'][o.th];
  if(o.th===4){const g=ctx.createRadialGradient(o.x+o.w/2,o.y+o.h,4,o.x+o.w/2,o.y+o.h,80);g.addColorStop(0,'rgba(201,184,255,.45)');g.addColorStop(1,'rgba(201,184,255,0)');ctx.fillStyle=g;ctx.fillRect(o.x-60,o.y+o.h-80,o.w+120,160)}
  ctx.fillStyle=body;rr(o.x,o.y,o.w,o.h,12);ctx.fill();
  ctx.save();rr(o.x,o.y,o.w,o.h,12);ctx.clip();ctx.strokeStyle=strp;ctx.lineWidth=13;
  for(let k=-o.w;k<o.h;k+=40){ctx.beginPath();ctx.moveTo(o.x,o.y+k);ctx.lineTo(o.x+o.w,o.y+k+o.w*.6);ctx.stroke()}
  ctx.fillStyle='rgba(255,255,255,.45)';ctx.fillRect(o.x+8,o.y,10,o.h);ctx.fillStyle='rgba(59,63,88,.1)';ctx.fillRect(o.x+o.w-14,o.y,14,o.h);ctx.restore();
  rr(o.x,o.y,o.w,o.h,12);stroke(4);
  rr(o.x-9,o.y+o.h-24,o.w+18,24,10);ctx.fillStyle=cap;ctx.fill();stroke(4);
  ctx.fillStyle='rgba(255,255,255,.6)';rr(o.x-3,o.y+o.h-20,o.w*.5,6,3);ctx.fill();
  if(o.th===3){ // festival paper lantern hanging below
   const lx=o.x+o.w/2,ly=o.y+o.h+2,sw=Math.sin(G.t*3+o.x*.01)*.12;ctx.save();ctx.translate(lx,ly);ctx.rotate(sw);ctx.beginPath();ctx.moveTo(0,0);ctx.lineTo(0,8);stroke(2);
   ctx.fillStyle='#ff7a6b';ctx.beginPath();ctx.ellipse(0,18,9,11,0,0,7);ctx.fill();stroke(2.2);ctx.fillStyle='rgba(255,240,180,.7)';ctx.fillRect(-6,14,12,3);ctx.restore()}
 }else if(o.t==='bird'){
  const f=Math.sin(o.ph)*12,cx=o.x+o.w/2,cy=o.y+o.h/2+Math.sin(o.ph*.5)*3;
  ctx.fillStyle=o.th===4?'#c9b8ff':o.th===3?'#ffb3a0':'#ffe08a';ctx.beginPath();ctx.ellipse(cx,cy,30,18,0,0,7);ctx.fill();stroke(3.5);
  ctx.fillStyle='rgba(255,255,255,.6)';ctx.beginPath();ctx.ellipse(cx-6,cy+6,14,7,0,0,7);ctx.fill();
  ctx.fillStyle='#fff';ctx.beginPath();ctx.ellipse(cx+4,cy-6-f,17,9,-.4-f*.03,0,7);ctx.fill();stroke(3);
  ctx.fillStyle='#ff9b6b';ctx.beginPath();ctx.moveTo(cx-29,cy-3);ctx.lineTo(cx-42,cy+2);ctx.lineTo(cx-28,cy+7);ctx.closePath();ctx.fill();stroke(2.5);
  ctx.fillStyle=INK;ctx.beginPath();ctx.arc(cx-16,cy-4,3.2,0,7);ctx.fill();ctx.fillStyle='rgba(255,143,174,.7)';ctx.beginPath();ctx.ellipse(cx-12,cy+4,5,3,0,0,7);ctx.fill();
 }else{
  const {x,y,w,h}=o;const bob=Math.sin(G.t*3+x*.01)*1.5;
  const face=(fx,fy,s=1,mood=0)=>{ctx.fillStyle=INK;
   if(mood===1){ctx.lineWidth=2.4*s;ctx.strokeStyle=INK;ctx.beginPath();ctx.arc(fx-8*s,fy,3.2*s,Math.PI*1.1,Math.PI*1.9);ctx.stroke();ctx.beginPath();ctx.arc(fx+8*s,fy,3.2*s,Math.PI*1.1,Math.PI*1.9);ctx.stroke()}
   else{ctx.beginPath();ctx.arc(fx-8*s,fy,2.8*s,0,7);ctx.arc(fx+8*s,fy,2.8*s,0,7);ctx.fill()}
   ctx.lineWidth=2*s;ctx.strokeStyle=INK;ctx.beginPath();ctx.moveTo(fx-3*s,fy+5*s);ctx.quadraticCurveTo(fx-1.5*s,fy+7.5*s,fx,fy+5*s);ctx.quadraticCurveTo(fx+1.5*s,fy+7.5*s,fx+3*s,fy+5*s);ctx.stroke();
   ctx.fillStyle='rgba(255,143,174,.65)';ctx.beginPath();ctx.ellipse(fx-14*s,fy+5*s,4.5*s,2.8*s,0,0,7);ctx.ellipse(fx+14*s,fy+5*s,4.5*s,2.8*s,0,0,7);ctx.fill()};
  if(o.th===0){ // mossy log buddy
   ctx.fillStyle='#b98a6a';rr(x,y+10,w,h-10,(h-10)/2.4);ctx.fill();stroke(4);
   ctx.strokeStyle='rgba(59,63,88,.3)';ctx.lineWidth=2;for(let k=1;k<4;k++){ctx.beginPath();ctx.moveTo(x+w*k/4,y+16);ctx.quadraticCurveTo(x+w*k/4+4,y+h/2+4,x+w*k/4,y+h-6);ctx.stroke()}
   ctx.fillStyle='#e8c9a2';ctx.beginPath();ctx.ellipse(x+w-6,y+h/2+5,9,(h-10)/2-2,0,0,7);ctx.fill();stroke(3);ctx.beginPath();ctx.ellipse(x+w-6,y+h/2+5,4,(h-10)/4,0,0,7);stroke(1.8);
   ctx.fillStyle='#9ad78c';ctx.beginPath();ctx.ellipse(x+w*.4,y+12+bob*.3,w*.36,7,0,Math.PI,0);ctx.fill();stroke(2.6);
   ctx.fillStyle='#ff8fae';ctx.beginPath();ctx.ellipse(x+12,y+8,8,6,0,Math.PI,0);ctx.closePath();ctx.fill();stroke(2.2);ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(x+10,y+4,1.8,0,7);ctx.fill();
   face(x+w*.42,y+h*.62,.85,1)}
  else if(o.th===1){ // tree stump with sprout
   ctx.fillStyle='#c99f86';rr(x,y+8,w,h-8,12);ctx.fill();stroke(4);
   ctx.strokeStyle='rgba(59,63,88,.35)';ctx.lineWidth=2;for(let k=1;k<3;k++){ctx.beginPath();ctx.moveTo(x+w*k/3,y+18);ctx.lineTo(x+w*k/3,y+h-6);ctx.stroke()}
   ctx.fillStyle='#f6e0d0';ctx.beginPath();ctx.ellipse(x+w/2,y+9,w/2,9,0,0,7);ctx.fill();stroke(3);
   ctx.beginPath();ctx.ellipse(x+w/2,y+9,w/5,3.5,0,0,7);stroke(2);
   ctx.save();ctx.translate(x+w*.7,y+4);ctx.rotate(Math.sin(G.t*3)*.15);ctx.beginPath();ctx.moveTo(0,0);ctx.lineTo(0,-12);stroke(2.5);ctx.fillStyle='#a6dc92';ctx.beginPath();ctx.ellipse(-6,-13,6,3.5,-.5,0,7);ctx.fill();stroke(2);ctx.beginPath();ctx.ellipse(6,-14,6,3.5,.5,0,7);ctx.fill();stroke(2);ctx.restore();
   face(x+w/2,y+h*.6,.9,1)}
  else if(o.th===2){ // pastel gift box
   const cols=o.t==='wide'?['#c8b6ff','#ffe08a']:['#ffb3c7','#a9cdf5'];
   ctx.fillStyle=cols[0];rr(x,y+12,w,h-12,8);ctx.fill();stroke(4);
   ctx.fillStyle=cols[0];rr(x-5,y+4,w+10,14,6);ctx.fill();stroke(3.5);
   ctx.fillStyle=cols[1];ctx.fillRect(x+w/2-6,y+4,12,h-4);ctx.strokeStyle=INK;ctx.lineWidth=2.5;ctx.strokeRect(x+w/2-6,y+4,12,h-4);
   ctx.save();ctx.translate(x+w/2,y+4+bob*.6);ctx.fillStyle=cols[1];
   ctx.beginPath();ctx.ellipse(-10,-6,10,7,-.5,0,7);ctx.fill();stroke(3);ctx.beginPath();ctx.ellipse(10,-6,10,7,.5,0,7);ctx.fill();stroke(3);ctx.beginPath();ctx.arc(0,-3,5,0,7);ctx.fill();stroke(3);ctx.restore();
   ctx.fillStyle='rgba(255,255,255,.55)';rr(x+6,y+18,8,h-30,4);ctx.fill();
   face(x+w*.26,y+h*.62,.8,0)}
  else if(o.th===3){ // festival drum
   ctx.fillStyle='#ff8a7a';rr(x,y+6,w,h-6,14);ctx.fill();stroke(4);
   ctx.fillStyle='#fff3dc';ctx.beginPath();ctx.ellipse(x+w/2,y+8,w/2,7,0,0,7);ctx.fill();stroke(3);
   ctx.strokeStyle='#ffd25e';ctx.lineWidth=4;ctx.beginPath();ctx.moveTo(x+3,y+h*.32);ctx.lineTo(x+w-3,y+h*.32);ctx.moveTo(x+3,y+h-10);ctx.lineTo(x+w-3,y+h-10);ctx.stroke();
   ctx.fillStyle=INK;for(let k=0;k<Math.round(w/14);k++){ctx.beginPath();ctx.arc(x+8+k*14,y+h*.32,1.8,0,7);ctx.fill()}
   ctx.fillStyle='rgba(255,255,255,.4)';rr(x+6,y+h*.4,7,h*.4,3);ctx.fill();
   face(x+w/2,y+h*.62,.85,0)}
  else{ // pumpkin lantern
   ctx.fillStyle='#ffb36b';ctx.beginPath();ctx.ellipse(x+w/2,y+h*.58,w/2,h*.44,0,0,7);ctx.fill();stroke(4);
   ctx.strokeStyle='rgba(59,63,88,.6)';ctx.lineWidth=2.5;ctx.beginPath();ctx.ellipse(x+w/2,y+h*.58,w*.2,h*.44,0,0,7);ctx.stroke();
   ctx.fillStyle='#7fc27a';rr(x+w/2-4,y,8,h*.2,3);ctx.fill();stroke(3);
   const g=ctx.createRadialGradient(x+w/2,y+h*.58,2,x+w/2,y+h*.58,w*.7);g.addColorStop(0,'rgba(255,240,160,.55)');g.addColorStop(1,'rgba(255,240,160,0)');ctx.fillStyle=g;ctx.fillRect(x-w*.3,y-h*.2,w*1.6,h*1.5);
   face(x+w/2,y+h*.55,.9,0)}
  if(o.t==='tall'){ctx.fillStyle=INK;ctx.font='18px Jua';ctx.textAlign='center';ctx.fillText('↑↑',x+w/2,y-10)}
 }
 ctx.restore();
}
function drawPlat(p){
 const night=G.theme===4,top=p.y,bob=0;
 ctx.save();ctx.fillStyle='rgba(59,63,88,.1)';ctx.beginPath();ctx.ellipse(p.x+p.w/2,GY+3,p.w*.4,6,0,0,7);ctx.fill();
 ctx.beginPath();const n=Math.round(p.w/40);
 ctx.moveTo(p.x+10,top+bob+18);
 for(let i=0;i<n;i++){const x0=p.x+i*p.w/n,x1=x0+p.w/n;ctx.bezierCurveTo(x0,top-14+(i%2)*5,x1,top-14+(i%2)*5,x1,top+2)}
 ctx.bezierCurveTo(p.x+p.w+14,top+6,p.x+p.w+6,top+26,p.x+p.w-14,top+26);ctx.lineTo(p.x+14,top+26);ctx.bezierCurveTo(p.x-8,top+26,p.x-12,top+6,p.x+10,top+2);ctx.closePath();
 ctx.fillStyle=night?'#cfc8ff':'#ffffff';ctx.fill();stroke(3.5);
 ctx.fillStyle=night?'rgba(150,140,230,.5)':'rgba(169,205,245,.55)';rr(p.x+12,top+14,p.w-24,8,4);ctx.fill();
 ctx.fillStyle='rgba(255,255,255,.9)';ctx.beginPath();ctx.ellipse(p.x+30,top-4,12,4,-.2,0,7);ctx.fill();
 ctx.restore();
}
// item icons (shared by pickups, HUD and the collection screen)
function itemIcon(c,k,x,y,s,t=0){
 c.save();c.translate(x,y);c.scale(s,s);const ol2=(lw=3.5)=>{c.lineWidth=lw;c.strokeStyle=INK;c.lineJoin='round';c.lineCap='round';c.stroke()};
 if(k==='magnet'){c.rotate(-.5);c.beginPath();c.moveTo(-16,-14);c.lineTo(-16,4);c.arc(0,4,16,Math.PI,0,true);c.lineTo(16,-14);c.lineTo(6,-14);c.lineTo(6,4);c.arc(0,4,6,0,Math.PI);c.lineTo(-6,-14);c.closePath();c.fillStyle='#ff8fae';c.fill();ol2();
  c.fillStyle='#e8ecf7';c.fillRect(-16,-14,10,7);c.fillRect(6,-14,10,7);c.strokeRect(-16,-14,10,7);c.strokeRect(6,-14,10,7)}
 else if(k==='wings'){const f=Math.sin(t*10)*.15;for(const sd of[-1,1]){c.save();c.scale(sd,1);c.rotate(f);c.beginPath();c.moveTo(2,6);c.quadraticCurveTo(10,-22,30,-18);c.quadraticCurveTo(26,-10,30,-6);c.quadraticCurveTo(22,0,26,6);c.quadraticCurveTo(14,12,2,6);c.fillStyle='#fff';c.fill();ol2(3);c.restore()}
  c.beginPath();c.ellipse(0,-20,11,4,0,0,7);c.strokeStyle='#ffd25e';c.lineWidth=4;c.stroke();c.beginPath();c.ellipse(0,-20,11,4,0,0,7);c.lineWidth=1.4;c.strokeStyle=INK;c.stroke()}
 else if(k==='shield'){c.beginPath();c.arc(0,0,22,0,7);c.fillStyle='rgba(169,229,255,.75)';c.fill();ol2(3);
  c.beginPath();c.moveTo(0,-12);c.lineTo(10,-8);c.quadraticCurveTo(10,6,0,12);c.quadraticCurveTo(-10,6,-10,-8);c.closePath();c.fillStyle='#fff';c.fill();ol2(2.6);
  c.fillStyle='rgba(255,255,255,.9)';c.beginPath();c.ellipse(-9,-11,5,3,-.6,0,7);c.fill()}
 else if(k==='frenzy'){c.beginPath();c.moveTo(4,-24);c.lineTo(-12,4);c.lineTo(0,4);c.lineTo(-6,24);c.lineTo(14,-4);c.lineTo(2,-4);c.closePath();c.fillStyle='#ffb36b';c.fill();ol2(3.2);c.fillStyle='rgba(255,255,255,.7)';c.beginPath();c.moveTo(2,-16);c.lineTo(-5,-2);c.lineTo(-2,-2);c.closePath();c.fill()}
 else if(k==='coinx'){c.fillStyle='#ffd25e';c.beginPath();for(let i=0;i<10;i++){const a=-Math.PI/2+i*Math.PI/5,q=i%2?10:21;c.lineTo(Math.cos(a)*q,Math.sin(a)*q)}c.closePath();c.fill();ol2(3);
  c.font='17px Jua';c.textAlign='center';c.textBaseline='middle';c.lineWidth=4;c.strokeStyle=INK;c.strokeText('×2',13,14);c.fillStyle='#fff';c.fillText('×2',13,14)}
 else{c.beginPath();c.moveTo(0,-6);c.bezierCurveTo(0,-14,-17,-16,-17,-4);c.bezierCurveTo(-17,6,-4,12,0,18);c.bezierCurveTo(4,12,17,6,17,-4);c.bezierCurveTo(17,-16,0,-14,0,-6);c.fillStyle='#ff8fae';c.fill();ol2(3)}
 c.restore();
}
function drawItem(it){
 const y=it.y+Math.sin(it.ph)*8,x=it.x,t=performance.now()/1000,col=ITEM_INFO[it.k].col;
 ctx.save();const g=ctx.createRadialGradient(x,y,4,x,y,46);g.addColorStop(0,'rgba(255,255,255,.95)');g.addColorStop(.6,col+'66');g.addColorStop(1,'rgba(255,255,255,0)');ctx.fillStyle=g;ctx.beginPath();ctx.arc(x,y,46,0,7);ctx.fill();
 for(let i=0;i<3;i++){const a=t*2+i*2.1;ctx.fillStyle='#fff';starPath(x+Math.cos(a)*34,y+Math.sin(a)*20,4);ctx.fill()}
 itemIcon(ctx,it.k,x,y,1.05+.05*Math.sin(t*6),t);ctx.restore();
}
function bubble(x,y,txt,a){
 ctx.save();ctx.globalAlpha=a;ctx.font='20px Jua';const w=ctx.measureText(txt).width+26,h=36;
 const bx=x-w/2+18,by=y-h;
 rr(bx,by,w,h,18);ctx.fillStyle='#eef6ff';ctx.fill();stroke(3);
 ctx.beginPath();ctx.moveTo(bx+16,by+h-1);ctx.lineTo(bx+6,by+h+12);ctx.lineTo(bx+30,by+h-1);ctx.fillStyle='#eef6ff';ctx.fill();
 ctx.beginPath();ctx.moveTo(bx+16,by+h);ctx.lineTo(bx+6,by+h+12);ctx.lineTo(bx+30,by+h);stroke(3);
 ctx.fillStyle=INK;ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(txt,bx+w/2,by+h/2+1);ctx.restore();
}
// slide frames are fitted under the pillar height; skins flagged slideU keep their proportions (no flattening)
function slideFit(an,z,lim){const f=Math.min(1,(an.slideH?an.slideH*lim/74:lim)/z.h);return an.slideU?{w:z.w*f,h:z.h*f}:{w:z.w*(1+(1-f)*.25),h:z.h*f}}
function skinLayer(id,key,a){const an=ANIM[id];let size;
 if(an.proc)size=spriteSize(FIMG[key],BASE_H);
 else{size=frameSize(key,BASE_H/FR[an.ref||an.idle].h);if(key===an.slide)size=slideFit(an,size,74)}
 return{key,a,size}}
const headPt=()=>G&&G.head?G.head:[P.x,P.y-120];
// code-drawn flying-squirrel membrane (arms spread) behind the body while gliding
function drawMembrane(cx,cy,size,rot,t){
 ctx.save();ctx.translate(cx,cy);ctx.rotate(rot);const w=size.w*.62,fl=Math.sin(t*18)*5;
 for(const sd of[-1,1]){ctx.save();ctx.scale(sd,1);ctx.beginPath();ctx.moveTo(4,-size.h*.2);
  ctx.quadraticCurveTo(w*.7,-size.h*.3+fl,w,-size.h*.12+fl);ctx.quadraticCurveTo(w*.8,size.h*.05,w*.9,size.h*.22+fl*.6);
  ctx.quadraticCurveTo(w*.5,size.h*.14,6,size.h*.24);ctx.closePath();ctx.fillStyle='rgba(250,252,255,.95)';ctx.fill();ctx.lineWidth=3;ctx.strokeStyle=INK;ctx.stroke();
  ctx.strokeStyle='rgba(59,63,88,.25)';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(w*.3,-size.h*.14);ctx.quadraticCurveTo(w*.45,0,w*.4,size.h*.16);ctx.stroke();
  paw(ctx,w,-size.h*.12+fl,size.h*.055,.6,'#f7f9ff');paw(ctx,w*.9,size.h*.22+fl*.6,size.h*.05,.3,'#f7f9ff');ctx.restore()}
 ctx.restore();
}
function drawAngelWings(cx,cy,size,t,a){
 ctx.save();ctx.globalAlpha*=a;ctx.translate(cx-size.w*.12,cy-size.h*.12);const f=Math.sin(t*14)*.35;
 for(const sd of[-1,1]){ctx.save();ctx.scale(sd,1);ctx.rotate(-.2+f*sd*.5+(sd<0?.25:0));
  for(let i=0;i<3;i++){ctx.beginPath();ctx.ellipse(26+i*10,-14+i*12,32-i*6,11,-.5+i*.25,0,7);ctx.fillStyle=i?'#f4f8ff':'#fff';ctx.fill();ctx.lineWidth=2.6;ctx.strokeStyle=INK;ctx.stroke()}ctx.restore()}
 ctx.restore();
}
function drawChaser(){
 if(G.chaseA<=0)return;const a=G.chaseA,x=-120+a*170+Math.sin(G.t*3)*14,y=GY-60-Math.abs(Math.sin(G.t*7))*26,r=80;
 ctx.save();ctx.globalAlpha=a;ctx.fillStyle='rgba(59,63,88,.15)';ctx.beginPath();ctx.ellipse(x,GY+4,r*.9,10,0,0,7);ctx.fill();
 ctx.translate(x,y);ctx.rotate(Math.sin(G.t*7)*.08);
 ctx.beginPath();for(let i=0;i<14;i++){const an=i/14*6.28,q=r*(1+.08*Math.sin(i*3+G.t*10));ctx.lineTo(Math.cos(an)*q,Math.sin(an)*q*.9)}ctx.closePath();ctx.fillStyle='#ffc2d6';ctx.fill();stroke(4);
 ctx.fillStyle='rgba(255,255,255,.5)';ctx.beginPath();ctx.ellipse(-24,-34,22,10,-.5,0,7);ctx.fill();
 ctx.fillStyle=INK;ctx.beginPath();ctx.arc(26,-12,7,0,7);ctx.arc(52,-10,6,0,7);ctx.fill();ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(28,-14,2.4,0,7);ctx.arc(54,-12,2,0,7);ctx.fill();
 ctx.beginPath();ctx.ellipse(40,12,10,8+3*Math.sin(G.t*12),0,0,7);ctx.fillStyle='#ff7a8f';ctx.fill();stroke(3);
 ctx.restore();
}
function drawFriend(){const f=G.friend;if(!f)return;const fl=Math.sin(G.t*20)*6;
 ctx.save();ctx.translate(f.x,f.y);ctx.fillStyle='#a9d8ff';ctx.beginPath();ctx.ellipse(0,0,16,12,0,0,7);ctx.fill();stroke(3);
 ctx.fillStyle='#fff';ctx.beginPath();ctx.ellipse(-2,-4-fl,10,6,-.4,0,7);ctx.fill();stroke(2.4);
 ctx.fillStyle='#ffb36b';ctx.beginPath();ctx.moveTo(14,-2);ctx.lineTo(22,1);ctx.lineTo(14,4);ctx.closePath();ctx.fill();stroke(2);
 ctx.fillStyle=INK;ctx.beginPath();ctx.arc(8,-3,2.2,0,7);ctx.fill();ctx.restore();
 if(Math.random()<.02)heartPop(f.x,f.y-10);
}
function drawPlayer(){
 const id=G.skin.id,an=ANIM[id],A=P.A,key=A.key||an.idle;const img=FIMG[key];if(!img.complete||!img.naturalWidth)return;
 const cur=skinLayer(id,key,1),layers=[];
 if(A.xf<1&&A.prevKey&&A.prevKey!==key){layers.push(skinLayer(id,A.prevKey,1-A.xf));cur.a=A.xf}
 layers.push(cur);const size=cur.size;A.wide=size.w/size.h;const pose=poseOut(A,size);
 const floorY=P.onPlat?P.onPlat.y:GY,air=clamp((floorY-P.y)/260,0,1);
 ctx.fillStyle=`rgba(59,63,88,${.2-air*.1})`;ctx.beginPath();ctx.ellipse(P.x+4,floorY+4,(P.slide?62:44)*(1-air*.5),9*(1-air*.5),0,0,7);ctx.fill();
 const bcx=P.x+pose.tx,bcy=P.y+pose.cy+pose.ty,ko=G.dead&&G.deadKind!=='time';
 // trails: frenzy afterimages, rainbow ribbon at high combo
 if(G.fx.frenzy>0)for(let i=3;i>=1;i--)drawSkin(ctx,id,P.x-i*24,P.y,pose,[cur],K*.6,.12*(4-i)/3);
 if(G.combo>=20&&!G.dead){ctx.save();for(let i=0;i<5;i++){ctx.strokeStyle=`hsla(${(i*60+G.t*200)%360},90%,72%,.55)`;ctx.lineWidth=6;ctx.beginPath();
   for(let k=0;k<8;k++){const xx=P.x-30-k*22,yy=bcy+10+(i-2)*7+Math.sin(G.t*10-k*.8)*5;k?ctx.lineTo(xx,yy):ctx.moveTo(xx,yy)}ctx.stroke()}ctx.restore()}
 if(P.glide&&!G.dead)drawMembrane(bcx,bcy,size,pose.rot,G.t);
 if(G.fx.wings>0||G.wingGrace>0)drawAngelWings(bcx,bcy,size,G.t,G.fx.wings>0?1:G.wingGrace/1.2);
 if(an.proc){const pw=playerPaws(pose,size);for(const p of pw.list)paw(ctx,p.x,p.y,pw.r,p.a,'#f7f9ff')}
 let bl=(ko||G.hurt>0)?0:A.blink.v;
 const ex=exprOut(A,G.t);
 if(G.fx.frenzy>0){ctx.save();ctx.shadowColor='#ffb36b';ctx.shadowBlur=22;drawSkin(ctx,id,P.x,P.y,pose,layers,K,1,bl,ex);ctx.restore()}
 else drawSkin(ctx,id,P.x,P.y,pose,layers,K,G.safe>0&&Math.sin(G.t*30)>0?.6:1,bl,ex);
 const [hx,hy]=bodyPt(pose,size,1,.5,1.02);const HX=P.x+hx,HY=P.y+hy;G.head=[HX,HY];
 if(G.fx.wings>0){ctx.save();ctx.beginPath();ctx.ellipse(HX,HY-12+Math.sin(G.t*4)*2,22,7,0,0,7);ctx.strokeStyle='#ffd25e';ctx.lineWidth=5;ctx.stroke();ctx.lineWidth=1.5;ctx.strokeStyle=INK;ctx.stroke();ctx.restore()}
 // shield bubble
 if(G.fx.shield>0){const blink=G.fx.shield<2&&Math.sin(G.t*20)<0;if(!blink){ctx.save();const rx=P.slide?84:68,ry=P.slide?46:76;
  const g=ctx.createRadialGradient(bcx-rx*.3,bcy-ry*.4,4,bcx,bcy,rx);g.addColorStop(0,'rgba(255,255,255,.35)');g.addColorStop(.75,'rgba(169,229,255,.18)');g.addColorStop(1,'rgba(120,200,255,.45)');
  ctx.fillStyle=g;ctx.beginPath();ctx.ellipse(bcx,bcy,rx,ry,0,0,7);ctx.fill();ctx.strokeStyle='rgba(110,190,240,.9)';ctx.lineWidth=3.5;ctx.stroke();
  ctx.fillStyle='rgba(255,255,255,.8)';ctx.beginPath();ctx.ellipse(bcx-rx*.45,bcy-ry*.55,12,6,-.6,0,7);ctx.fill();ctx.restore()}}
 // magnet aura
 if(G.fx.magnet>0){ctx.save();ctx.strokeStyle='rgba(255,143,174,.55)';ctx.lineWidth=3;for(let i=0;i<3;i++){const ph=(G.t*1.5+i/3)%1,r=40+ph*90;ctx.globalAlpha=1-ph;ctx.beginPath();ctx.arc(bcx,bcy,r,-.6,.6);ctx.stroke();ctx.beginPath();ctx.arc(bcx,bcy,r,Math.PI-.6,Math.PI+.6);ctx.stroke()}ctx.restore();
  itemIcon(ctx,'magnet',HX+34,HY-18,.55)}
 // dizzy swirl after a hit
 if(G.hurt>0&&!G.dead){ctx.save();ctx.translate(HX,HY-8);const t=G.t*6;
  for(let i=0;i<3;i++){const a=t+i*2.09;ctx.fillStyle='#ffd25e';starPath(Math.cos(a)*30,Math.sin(a)*9,7);ctx.fill();stroke(2)}ctx.restore()}
 // sweat drop: hit or being chased
 if((G.hurt>0&&!G.dead)||G.chaseA>.3){ctx.save();ctx.translate(HX+34,HY+26+Math.sin(G.t*8)*2);ctx.fillStyle='#bfe2ff';ctx.beginPath();ctx.moveTo(0,-10);ctx.quadraticCurveTo(8,2,0,6);ctx.quadraticCurveTo(-8,2,0,-10);ctx.fill();stroke(2.2);ctx.restore()}
 // game over gag: a tiny personal rain cloud
 if(ko&&G.dead>.5){const a=clamp((G.dead-.5)*3,0,1),cxx=HX+4,cyy=HY-46+Math.sin(G.t*2)*3;ctx.save();ctx.globalAlpha=a;
  ctx.fillStyle='#cfd6ea';ctx.beginPath();ctx.arc(cxx-18,cyy,14,0,7);ctx.arc(cxx,cyy-8,18,0,7);ctx.arc(cxx+20,cyy,13,0,7);ctx.fill();ctx.lineWidth=3;ctx.strokeStyle=INK;ctx.stroke();
  ctx.fillStyle='#cfd6ea';ctx.fillRect(cxx-26,cyy-2,52,12);
  ctx.strokeStyle='#8fc4ff';ctx.lineWidth=2.5;for(let i=0;i<4;i++){const ph=(G.t*2.4+i*.27)%1,xx=cxx-18+i*12;ctx.globalAlpha=a*(1-ph);ctx.beginPath();ctx.moveTo(xx,cyy+14+ph*30);ctx.lineTo(xx-2,cyy+22+ph*30);ctx.stroke()}ctx.restore()}
 // item reaction "!"
 if(A.itemT>0){const k=A.itemT/.45;ctx.save();ctx.globalAlpha=Math.min(1,k*3);ctx.font='34px Jua';ctx.textAlign='center';ctx.lineWidth=6;ctx.strokeStyle=INK;ctx.fillStyle='#ffd25e';const yy=HY-22-(1-k)*16;ctx.strokeText('!',HX-30,yy);ctx.fillText('!',HX-30,yy);ctx.restore()}
 drawFriend();
 if(G.emote){const e=G.emote,a=Math.min(1,e.t*5,(e.max-e.t)*8);const pop=1+Math.max(0,.25-(e.max-e.t))*1.6;
  ctx.save();ctx.translate(HX+30,HY-6);ctx.scale(pop,pop);bubble(0,0,e.txt,a);ctx.restore()}
}
function hintBubble(x,y,label,sub,now){
 const b=now?1+.08*Math.sin(G.t*22):1;
 ctx.save();ctx.translate(x,y);ctx.scale(b,b);ctx.font='22px Jua';ctx.textAlign='center';ctx.textBaseline='middle';
 const w=Math.max(ctx.measureText(label).width,ctx.measureText(sub).width*.72)+30;
 ctx.fillStyle=now?'#ffd25e':'#fff';rr(-w/2,-26,w,50,16);ctx.fill();ctx.lineWidth=3;ctx.strokeStyle=INK;ctx.stroke();
 ctx.beginPath();ctx.moveTo(-9,24);ctx.lineTo(0,36);ctx.lineTo(9,24);ctx.fill();ctx.stroke();
 ctx.fillRect(-10,21,20,5);
 ctx.fillStyle=INK;ctx.fillText(label,0,-7);ctx.font='14px Jua';ctx.globalAlpha=.7;ctx.fillText(sub,0,13);ctx.restore();
}
function drawTutorial(){
 if(G.dead)return;
 const o=G.obs.filter(o=>!o.dead&&!o.passed&&o.x+o.w>P.x).sort((a,b)=>a.x-b.x)[0];if(!o)return;
 const tt=(o.x-P.x-25)/G.speed;if(tt>1.3||tt<-.2)return;
 if(o.t==='bramble'){if((S.stats.glideHint||0)>=3)return;const now=tt<.5/Math.sqrt(G.f)&&tt>.12/Math.sqrt(G.f);
  if(o.x<P.x-10)return;hintBubble(Math.min(Math.max(o.x+60,P.x+170),W-170),GY-215,(o.canyon?'점프 → 꾹! 바람 타고 쭉~':'점프 → 꾹 누르면 활공!')+(now?' 지금!':''),TOUCH?'점프 버튼을 누른 채로':'스페이스를 누른 채로',now);return}
 if(o.t==='tower'){if((S.stats.towerHint||0)>=3)return;const now=tt<.5/Math.sqrt(G.f)&&tt>.3/Math.sqrt(G.f);
  hintBubble(o.x+o.w/2,o.y-70,'↑ 점프 → ↑ 한 번 더!'+(now?' 지금!':''),TOUCH?'점프 버튼 두 번':'스페이스 두 번',now);return}
 if(!tutOn())return;
 const duck=o.t==='pillar'||o.t==='bird',now=tt<.42&&tt>-.05;
 const label=(duck?'↓ 슬라이드':'↑ 점프')+(now?'!':''),sub=TOUCH?(duck?'오른쪽 버튼':'왼쪽 버튼'):(duck?'↓ 키':'스페이스 / ↑');
 hintBubble(o.x+o.w/2,duck?GY-150:o.y-58,label,sub,now);
}
function txtOut(t,x,y,sz,fill,lw=6,al='center'){ctx.font=sz+'px Jua';ctx.textAlign=al;ctx.lineWidth=lw;ctx.strokeStyle=INK;ctx.lineJoin='round';ctx.strokeText(t,x,y);ctx.fillStyle=fill;ctx.fillText(t,x,y)}
function drawHUD(){
 for(let i=0;i<G.maxhp;i++){const bump=i===G.hp-1?1+.08*Math.sin(G.t*6):1;heart(30+i*38,18,30*bump,i<G.hp?'#ff8fae':'#fff')}
 const sc=Math.floor(G.score).toLocaleString();txtOut(sc,W/2,52,38,'#fff',7);
 if(G.mode==='coin'){const tl=Math.ceil(G.timeLeft),low=tl<=10;rr(W/2-70,62,140,34,17);ctx.fillStyle=low?'#ffd0dc':'#fff';ctx.fill();stroke(3);
  ctx.fillStyle=INK;ctx.font='22px Jua';ctx.textAlign='center';ctx.fillText('⏱ '+tl+'초',W/2,87)}
 else{const pr=G.dist/18,nx=MAP_EVERY-(Math.floor(pr)%MAP_EVERY),prog=1-nx/MAP_EVERY;
  rr(W/2-90,62,180,14,7);ctx.fillStyle='rgba(255,255,255,.85)';ctx.fill();stroke(3);rr(W/2-88,64,176*prog,10,5);ctx.fillStyle='#a9cdf5';ctx.fill();
  const lb=THEMES[G.theme].name+' → '+THEMES[(G.theme+1)%THEMES.length].name;txtOut(lb,W/2,96,15,'#fff',4)}
 const md=G.mode==='daily'?'📅 '+G.daily.mod.name:G.mode==='survival'?'🔥 생존':'';
 txtOut((md?md+' · ':'')+'속도 ×'+G.f.toFixed(2),W/2,118,15,G.f>1.8?'#ff8fae':'#fff',4);
 // stars & distance chips
 ctx.textAlign='left';rr(16,56,118,34,17);ctx.fillStyle='#fff';ctx.fill();stroke(3);ctx.fillStyle='#ffd25e';starPath(35,73,11);ctx.fill();stroke(2.5);
 ctx.fillStyle=INK;ctx.font='21px Jua';ctx.textAlign='left';ctx.fillText(G.stars,52,81);
 rr(16,96,118,30,15);ctx.fillStyle='#fff';ctx.fill();stroke(3);ctx.fillStyle=INK;ctx.font='18px Jua';ctx.fillText('🏃 '+meters().toLocaleString()+'m',26,118);
 // fever gauge
 {const fv=G.feverT>0?G.feverT/6:G.fever,on=G.feverT>0;rr(16,132,150,20,10);ctx.fillStyle='#fff';ctx.fill();stroke(3);
  if(fv>0){rr(19,135,144*fv,14,7);if(on){const g=ctx.createLinearGradient(19,0,163,0);for(let i=0;i<=5;i++)g.addColorStop(i/5,`hsl(${(i*60+G.t*300)%360},90%,70%)`);ctx.fillStyle=g}else ctx.fillStyle=fv>.85?`hsl(${30+20*Math.sin(G.t*12)},95%,66%)`:'#ffb36b';ctx.fill()}
  ctx.fillStyle=INK;ctx.font='13px Jua';ctx.textAlign='left';ctx.fillText(on?'피버 타임!':'피버',24,147)}
 // active item effects
 let by=160;
 for(const k of['magnet','wings','shield','frenzy','coinx']){const t=G.fx[k];if(t<=0)continue;const m=itemDur(k);
  rr(16,by,150,26,13);ctx.fillStyle='#fff';ctx.fill();stroke(3);rr(40,by+4,122*Math.min(1,t/m),18,9);ctx.fillStyle=ITEM_INFO[k].col;ctx.fill();
  itemIcon(ctx,k,28,by+13,.42,G.t);ctx.fillStyle=INK;ctx.font='14px Jua';ctx.textAlign='left';ctx.fillText(ITEM_INFO[k].name,46,by+18);by+=32}
 // combo meter (top right, under the pause buttons)
 if(G.combo>=2){const left=clamp(1-(G.t-G.lastClear)/7,0,1),hot=G.combo>=20,x=W-170,y=74,pop=1+Math.max(0,.15-(G.t-G.lastClear))*2;
  ctx.save();ctx.translate(x+77,y+20);ctx.scale(pop,pop);ctx.translate(-x-77,-y-20);
  rr(x,y,154,44,16);ctx.fillStyle=hot?`hsl(${(G.t*120)%360},90%,86%)`:'#fff';ctx.fill();stroke(3);
  ctx.fillStyle=INK;ctx.font='22px Jua';ctx.textAlign='left';ctx.fillText('콤보 '+G.combo,x+12,y+26);ctx.font='16px Jua';ctx.textAlign='right';ctx.fillStyle='#ff6f96';ctx.fillText('×'+mult().toFixed(1),x+144,y+26);
  rr(x+10,y+33,134*left,6,3);ctx.fillStyle=left<.3?'#ff8fae':'#a9cdf5';ctx.fill();ctx.restore()}
 // banner (sections, combos, achievements, records)
 if(G.banner){const b=G.banner,a=Math.min(1,b.t*3,(b.max-b.t)*6),pop=1+Math.max(0,.2-(b.max-b.t))*2;ctx.save();ctx.globalAlpha=a;ctx.translate(W/2,170);ctx.scale(pop,pop);
  ctx.font='30px Jua';const w=Math.max(ctx.measureText(b.txt).width,b.sub?ctx.measureText(b.sub).width*.6:0)+48;rr(-w/2,-30,w,b.sub?64:50,22);ctx.fillStyle=b.col;ctx.fill();stroke(4);
  ctx.fillStyle=INK;ctx.textAlign='center';ctx.fillText(b.txt,0,4);if(b.sub){ctx.font='17px Jua';ctx.fillText(b.sub,0,26)}ctx.restore()}
}
function drawParts(){
 for(const p of G.parts){const a=Math.max(0,p.life/p.max);ctx.globalAlpha=a;
  if(p.k==='puff'){ctx.fillStyle='rgba(255,255,255,.95)';ctx.beginPath();ctx.arc(p.x,p.y,p.r*(1.5-a*.5),0,7);ctx.fill()}
  else if(p.k==='cloud'){const s=p.r*(1.4-a*.4);ctx.beginPath();ctx.arc(p.x,p.y,s,0,7);ctx.arc(p.x+s*.9,p.y+s*.2,s*.7,0,7);ctx.arc(p.x-s*.8,p.y+s*.25,s*.6,0,7);ctx.fillStyle='#fff';ctx.fill();ctx.lineWidth=2.2;ctx.strokeStyle='rgba(59,63,88,.55)';ctx.stroke()}
  else if(p.k==='star'){ctx.fillStyle=p.c;starPath(p.x,p.y,p.r);ctx.fill()}
  else if(p.k==='dot'){ctx.fillStyle=p.c;ctx.beginPath();ctx.arc(p.x,p.y,p.r,0,7);ctx.fill()}
  else if(p.k==='ring'){ctx.strokeStyle=p.c||'#fff';ctx.lineWidth=4*a;ctx.beginPath();ctx.ellipse(p.x,p.y,p.r,p.r*.45,0,0,7);ctx.stroke()}
  else if(p.k==='line'){ctx.strokeStyle=p.c;ctx.lineWidth=3;ctx.lineCap='round';ctx.beginPath();ctx.moveTo(p.x,p.y);ctx.lineTo(p.x+p.r*2,p.y);ctx.stroke()}
  else if(p.k==='heart'){heart(p.x,p.y,p.r*2,'#ff8fae',2)}
  else if(p.k==='conf'){ctx.save();ctx.translate(p.x,p.y);ctx.rotate(p.rot);ctx.scale(1,Math.abs(Math.cos(p.rot*1.3))+.2);ctx.fillStyle=p.c;ctx.fillRect(-p.r,-p.r*.5,p.r*2,p.r);ctx.restore()}
  else if(p.k==='shard'){ctx.save();ctx.translate(p.x,p.y);ctx.rotate(p.rot);ctx.beginPath();ctx.moveTo(0,-p.r);ctx.lineTo(p.r*.6,p.r*.5);ctx.lineTo(-p.r*.6,p.r*.5);ctx.closePath();ctx.fillStyle='rgba(190,235,255,.9)';ctx.fill();ctx.lineWidth=1.6;ctx.strokeStyle='rgba(80,150,210,.9)';ctx.stroke();ctx.restore()}
  else if(p.k==='feather'){ctx.save();ctx.translate(p.x,p.y);ctx.rotate(p.rot||0);ctx.fillStyle='#fff';ctx.beginPath();ctx.ellipse(0,0,p.r*1.8,p.r*.7,0,0,7);ctx.fill();ctx.lineWidth=1.2;ctx.strokeStyle='rgba(59,63,88,.5)';ctx.stroke();ctx.restore()}
  else{txtOut(p.txt,p.x,p.y,p.sz||26,p.c,5)}
  ctx.globalAlpha=1}
}
// animated bonfire for the starry-night camp (cached layers cannot flicker)
function drawBonfires(dist,t,alpha){
 const f=.48;ctx.save();ctx.globalAlpha=alpha;
 for(const base of[380,1060]){let x=base-((dist*f)%TW);if(x<-200)x+=TW;for(const X of[x,x+TW]){if(X<-150||X>W+150)continue;const y=GY+2;
  const g=ctx.createRadialGradient(X,y-30,6,X,y-30,150+8*Math.sin(t*9));g.addColorStop(0,'rgba(255,190,110,.5)');g.addColorStop(1,'rgba(255,170,90,0)');ctx.fillStyle=g;ctx.fillRect(X-160,y-190,320,240);
  ctx.fillStyle='#8a5a44';for(const s of[-1,1]){ctx.save();ctx.translate(X,y-4);ctx.rotate(s*.35);rr(-26,-5,52,10,5);ctx.fill();stroke(2.5);ctx.restore()}
  for(const[sc,col]of[[1,'#ff8a5c'],[.68,'#ffc35e'],[.38,'#fff3b0']]){const h=46*sc*(1+.12*Math.sin(t*13+sc*5)),w=20*sc;ctx.beginPath();ctx.moveTo(X-w,y-6);
   ctx.quadraticCurveTo(X-w*1.1,y-h*.5,X+Math.sin(t*8+sc)*5,y-h);ctx.quadraticCurveTo(X+w*1.1,y-h*.5,X+w,y-6);ctx.closePath();ctx.fillStyle=col;ctx.fill()}
  for(let i=0;i<4;i++){const ph=(t*.8+i*.25)%1;ctx.fillStyle=`rgba(255,220,140,${1-ph})`;ctx.beginPath();ctx.arc(X+Math.sin(t*3+i*2)*14,y-40-ph*80,2,0,7);ctx.fill()}}}
 ctx.restore();
}
function draw(){
 ctx.setTransform(DPR*scale,0,0,DPR*scale,0,0);
 const ox=(cv.width/DPR/scale-W)/2;ctx.translate(ox,OY);
 if(G&&G.shake>0)ctx.translate(R(-6,6),R(-6,6));
 if(!G){const t=performance.now()/1000;drawWorld(ctx,0,t*60,t,1,'back');drawWorld(ctx,0,t*60,t,1,'fg');return}
 const fading=G.prev>=0&&G.fade<1;
 if(fading)drawWorld(ctx,G.prev,G.dist,G.t,1,'back');
 drawWorld(ctx,G.theme,G.dist,G.t,fading?G.fade:1,'back');
 if(G.theme===4||(fading&&G.prev===4))drawBonfires(G.dist,G.t,G.theme===4?(fading?G.fade:1):1-G.fade);
 if(G.wxI>0&&G.wx&&G.wx.k==='rain'){ctx.fillStyle=`rgba(70,90,140,${.2*G.wxI})`;ctx.fillRect(-50,-1500,W+100,GY+1700)}
 if(G.theme===4||G.prev===4){for(const f of G.flies){const a=Math.max(0,Math.min(1,f.life))*(.5+.5*Math.sin(G.t*5+f.p));ctx.fillStyle=`rgba(255,250,170,${a})`;ctx.shadowColor='#fff6a0';ctx.shadowBlur=10;ctx.beginPath();ctx.arc(f.x,f.y,2.6,0,7);ctx.fill()}ctx.shadowBlur=0}
 for(const p of G.petals){ctx.fillStyle='#ffc2d6';ctx.beginPath();ctx.ellipse(p.x,p.y,p.r,p.r*.55,p.a,0,7);ctx.fill()}
 if(G.sec&&G.sec.k==='bonus'){ctx.save();ctx.globalAlpha=.18;for(let i=0;i<6;i++){ctx.strokeStyle=`hsl(${i*55},90%,70%)`;ctx.lineWidth=14;ctx.beginPath();ctx.arc(W*.6,GY+80,360-i*14,Math.PI,0);ctx.stroke()}ctx.restore()}
 drawChaser();
 for(const p of G.plats)drawPlat(p);
 const cx2=G.fx.coinx>0;
 for(const c of G.coins){const s=1+Math.sin(c.ph)*.08,w=Math.abs(Math.cos(c.ph*.6))*.35+.65;ctx.save();ctx.translate(c.x,c.y);
  if(c.gold){const g=ctx.createRadialGradient(0,0,4,0,0,50);g.addColorStop(0,'rgba(255,240,160,.9)');g.addColorStop(1,'rgba(255,240,160,0)');ctx.fillStyle=g;ctx.beginPath();ctx.arc(0,0,50,0,7);ctx.fill();ctx.rotate(G.t*2)}
  ctx.scale(c.gold?1:w,1);ctx.fillStyle=c.gold?`hsl(${45+Math.sin(G.t*6)*10},100%,62%)`:cx2?'#ffe27a':'#ffd25e';starPath(0,0,c.r*s);ctx.fill();stroke(c.gold?4:3);ctx.fillStyle='rgba(255,255,255,.85)';ctx.beginPath();ctx.arc(-4,-4,3,0,7);ctx.fill();
  if(cx2&&!c.gold){ctx.strokeStyle='rgba(255,255,255,.9)';ctx.lineWidth=2;ctx.beginPath();ctx.arc(0,0,c.r+5,G.t*4,G.t*4+1.2);ctx.stroke()}ctx.restore()}
 drawDrafts();for(const o of G.obs)drawOb(o);
 for(const it of G.items)drawItem(it);
 drawPlayer();
 drawParts();
 drawWorld(ctx,G.theme,G.dist,G.t,1,'fg');
 if(G.wxI>0){const I=G.wxI;
  if(G.rain.length){ctx.strokeStyle=`rgba(225,238,255,${.7*I})`;ctx.lineWidth=2;ctx.beginPath();for(const r of G.rain){ctx.moveTo(r.x,r.y);ctx.lineTo(r.x-6,r.y+18)}ctx.stroke()}
  for(const l of G.leaves){ctx.save();ctx.translate(l.x,l.y);ctx.rotate(l.a);ctx.fillStyle=l.c;ctx.beginPath();ctx.ellipse(0,0,7,3.5,0,0,7);ctx.fill();ctx.restore()}}
 // frantic speed: anime speed lines streaming in from the screen edges
 if(!G.dead&&(G.f>2.2||G.boost>0)){const a=G.boost>0?.5:Math.min(.55,(G.f-2.2)*.4);ctx.save();ctx.strokeStyle=`rgba(255,255,255,${a})`;ctx.lineCap='round';
  const n=14,cx=P.x+120,cy=GY-120;for(let i=0;i<n;i++){const an=(i/n)*Math.PI*2+Math.floor(G.t*14)*.37,len=60+((i*53+Math.floor(G.t*20)*17)%90);
   const r0=Math.max(W,H)*.62;ctx.lineWidth=2+(i%3);ctx.beginPath();ctx.moveTo(cx+Math.cos(an)*r0,cy+Math.sin(an)*r0*.7);ctx.lineTo(cx+Math.cos(an)*(r0-len),cy+Math.sin(an)*(r0-len)*.7);ctx.stroke()}ctx.restore()}
 if(G.fx.frenzy>0){const g=ctx.createRadialGradient(W/2,H/2,H*.35,W/2,H/2,H*.9);g.addColorStop(0,'rgba(255,180,100,0)');g.addColorStop(1,`rgba(255,150,80,${.22+.06*Math.sin(G.t*10)})`);ctx.fillStyle=g;ctx.fillRect(-50,-200,W+100,H+400)}
 drawTutorial();
 // HUD in screen space so it stays readable on portrait phones (the world is zoomed out there)
 const r=cv.getBoundingClientRect(),hs=Math.min(r.height/H,r.width/560),Wsave=W;
 ctx.setTransform(DPR*hs,0,0,DPR*hs,0,0);W=r.width/hs;drawHUD();W=Wsave;
}
// ================= menu hero (idle animation: breathe, blink, tail, yawn, look around) =================
const hero=$('heroCv'),hctx=hero.getContext('2d');
const HA=makeAnim(),HB={t:1.5,on:0,v:0};let heroHop=0,heroHopV=0,heroY=0,heroEmote=null,heroT=0,nextHop=2,heroAct=null,nextAct=4;
hero.addEventListener('click',()=>{if(heroY===0){heroHopV=-560;squish(HA,3);SFX.squeak();heroAct=null;heroEmote={t:1.2,txt:['♥','뀨!','♪','헤헤'][Math.floor(Math.random()*4)]}}});
function heroFrame(dt){
 heroT+=dt;nextHop-=dt;nextAct-=dt;HA.ex.t>0&&(HA.ex.t-=dt);
 if(nextAct<=0&&!heroAct&&heroY===0){const k=Math.random()<.5?'yawn':'look';heroAct={k,t:0,d:k==='yawn'?1.6:2.2};nextAct=R(5,9);nextHop=Math.max(nextHop,heroAct.d+1);
  if(k==='yawn')heroEmote={t:1.4,txt:'하암~'}}
 if(nextHop<=0&&heroY===0&&!heroAct){heroHopV=-420;squish(HA,2.6);nextHop=R(2.5,4.5)}
 if(heroY<0||heroHopV<0){heroHopV+=1900*dt;heroY+=heroHopV*dt;if(heroY>=0){heroY=0;heroHopV=0;squish(HA,-3.6)}}
 const T={sx:1-.025*Math.sin(heroT*2.6),sy:1+.03*Math.sin(heroT*2.6),lean:.03*Math.sin(heroT*.9),bulge:0,rot:.04*Math.sin(heroT*1.3),ty:0,dragX:3*Math.sin(heroT*1.7),dragY:2*Math.sin(heroT*2.6-1),tailA:.45,legA:0,twist:.3*Math.sin(heroT*1.3),scale:1};
 let closed=0;
 if(heroAct){const a=heroAct;a.t+=dt;const k=a.t/a.d,e=Math.sin(Math.PI*clamp(k,0,1));
  if(a.k==='yawn'){T.sy=1+.1*e;T.sx=1-.05*e;T.dragY=-10*e;T.rot=-.06*e;closed=clamp(e*1.6,0,1)}
  else{const side=Math.sin(k*Math.PI*2);T.lean=.12*side;T.dragX=14*side;T.rot=.08*side;T.twist=.8*side}
  if(a.t>=a.d)heroAct=null}
 if(heroY<0){T.sy=1+.12*clamp(-heroHopV/500,0,1);T.sx=1-.08*clamp(-heroHopV/500,0,1);T.dragY=heroHopV/50}
 HA.tailP+=dt*3.2;springPose(HA,T,dt);
 const rct=hero.getBoundingClientRect(),px=Math.round(rct.width*DPR);if(!px)return;
 if(hero.width!==px){hero.width=px;hero.height=px}
 const s=px/360;hctx.setTransform(s,0,0,s,0,0);hctx.clearRect(0,0,360,360);
 const an=ANIM[S.skin]||ANIM.basic,key=an.idle,img=FIMG[key];if(!img.complete||!img.naturalWidth)return;
 const size=an.proc?spriteSize(img,230):frameSize(key,230/FR[an.ref||key].h),pose=poseOut(HA,size);blinkStep(HB,dt);
 const air=clamp(-heroY/120,0,1);hctx.fillStyle=`rgba(59,63,88,${.14-air*.06})`;hctx.beginPath();hctx.ellipse(180,336,80*(1-air*.3),13*(1-air*.3),0,0,7);hctx.fill();
 if(an.proc){const pr=size.h*.048,lift=clamp(-heroY/40,0,1)*8;paw(hctx,162,327+heroY-lift,pr,-.2,'#f7f9ff');paw(hctx,198,327+heroY-lift,pr,.2,'#f7f9ff')}
 drawSkin(hctx,S.skin,180,(an.proc?326:334)+heroY,pose,[{key,a:1,size}],s*DPR*1.4,1,Math.max(HB.v,closed),heroEmote&&heroEmote.txt!=='하암~'?{id:1,a:Math.min(1,heroEmote.t*3),t:heroT}:null);
 if(heroEmote){heroEmote.t-=dt;const a=Math.min(1,heroEmote.t*4);hctx.save();hctx.globalAlpha=a;hctx.font='34px Jua';hctx.textAlign='center';hctx.lineWidth=6;hctx.strokeStyle=INK;hctx.fillStyle='#ff8fae';
  const yy=70+heroY-(1.4-heroEmote.t)*30;hctx.strokeText(heroEmote.txt,270,yy);hctx.fillText(heroEmote.txt,270,yy);hctx.restore();if(heroEmote.t<=0)heroEmote=null}
}
// ================= loop =================
function loop(t){
 const dt=Math.max(0,Math.min(.033,(t-last)/1000||0));last=t;
 if(mode==='play')update(dt);
 else if(mode==='over'&&G){G.t+=dt;stepParts(dt);animatePlayer(dt)}
 if(mode==='menu'&&isOn('menu')&&!OVER_MENU.some(isOn))heroFrame(dt);
 if(isOn('shop'))previewFrame(dt);
 if(G||mode==='menu')draw();
 requestAnimationFrame(loop);
}
// ================= screens =================
const TOUCH=matchMedia('(pointer:coarse)').matches||'ontouchstart' in window;
const screens=['menu','upgrade','shop','rank','ach','book','settings','pause','gameover'];
const OVER_MENU=['upgrade','shop','rank','ach','book','settings'];
function show(id){screens.forEach(s=>$(s).classList.toggle('on',s===id||(s==='menu'&&OVER_MENU.includes(id))));
 const playing=id==='play';$('pad').style.display=playing&&TOUCH?'flex':'none';$('hudBtns').style.display=playing||id==='pause'?'flex':'none';refresh()}
const isOn=id=>$(id).classList.contains('on');
function refresh(){
 $('coinTxt').textContent=S.coins.toLocaleString();$('bestTxt').textContent=(S.bestBy[curMode]||0).toLocaleString()+(curMode==='coin'?'별':'');
 document.querySelectorAll('.coinLive').forEach(e=>e.textContent=S.coins.toLocaleString());$('muteBtn').textContent=S.bgm||S.sfx?'♪':'×';
 document.querySelectorAll('#modes [data-m]').forEach(b=>b.classList.toggle('on',b.dataset.m===curMode));
 const m=MODES[curMode];$('modeDesc').textContent=curMode==='daily'?`${m.desc} · 오늘: ${dailyInfo().mod.name} (${dailyInfo().mod.desc})`:m.desc;
 $('startBtn').textContent=m.icon+' '+m.name+' 시작';
 const n=ACH.filter(a=>S.ach[a.id]).length;$('achBtn').textContent=`🏆 업적 ${n}/${ACH.length}`;
}
document.querySelectorAll('#modes [data-m]').forEach(b=>b.onclick=()=>{curMode=b.dataset.m;S.lastMode=curMode;save();refresh();tone(700,.06,'triangle',.08,1.3)});
const ICON={
 spring:'<path d="M14 46h28M18 40l20-6-20-6 20-6-20-6" fill="none"/><circle cx="28" cy="10" r="6" fill="#ffb3c7"/>',
 heart:'<path d="M28 46C10 34 8 24 14 18s12-2 14 4c2-6 8-10 14-4s4 16-14 28z" fill="#ff8fae"/>',
 clock:'<circle cx="28" cy="30" r="18" fill="#ffd25e"/><path d="M28 18v12l8 6M22 8h12"/>',
 magnet:'<path d="M14 12v16a14 14 0 0028 0V12h-9v16a5 5 0 01-10 0V12z" fill="#ff8fae"/><path d="M14 18h9M33 18h9"/>',
 shield:'<circle cx="28" cy="28" r="20" fill="#bfeaff"/><path d="M28 14l11 4c0 14-5 20-11 24-6-4-11-10-11-24z" fill="#fff"/>',
 coin:'<path d="M28 8l6 13 14 1-11 9 4 14-13-8-13 8 4-14-11-9 14-1z" fill="#ffd25e"/><path d="M40 40h10M45 35v10"/>'
};
function renderUpg(){
 $('upgList').innerHTML=UPG.map(u=>{const l=lv(u.id),max=l>=u.max,c=cost(u,l);
  return `<div class="upg"><svg class="ic" viewBox="0 0 56 56" fill="none" stroke="${INK}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">${ICON[u.icon]}</svg>
  <div><b>${u.name}</b> <span style="opacity:.6">Lv.${l}/${u.max}</span><p>${u.desc(l)}${max?'':` → <span class="nx">${u.desc(l+1)}</span>`}</p><div class="pips">${Array.from({length:u.max},(_,i)=>`<i class="${i<l?'f':''}"></i>`).join('')}</div></div>
  <button class="btn ${max?'':'gold'}" data-u="${u.id}" ${max||S.coins<c?'disabled':''}>${max?'MAX':'⭐ '+c.toLocaleString()}</button></div>`}).join('');
}
$('upgList').addEventListener('click',e=>{const b=e.target.closest('[data-u]');if(!b)return;const u=UPG.find(x=>x.id===b.dataset.u),l=lv(u.id),c=cost(u,l);
 if(l<u.max&&S.coins>=c){S.coins-=c;S.upg[u.id]=l+1;save();tone(880,.12,'triangle',.12,1.5);renderUpg();refresh()}});
// ---- skin shop: appearance only (stats live in upgrades) ----
let prevSkin=null;
function skinState(s){const own=S.owned.includes(s.id);const a=s.ach&&ACH.find(x=>x.id===s.ach);
 return{own,eq:S.skin===s.id,lockAch:!own&&!!a,ach:a}}
function renderShop(){
 if(!prevSkin)prevSkin=S.skin;
 $('skinList').innerHTML=SKINS.map(s=>{const st=skinState(s);
  const how=st.own?'':st.lockAch?`🏆 업적 「${st.ach.name}」 달성 시 해금`:`⭐ ${s.price.toLocaleString()}으로 구매`;
  const btn=st.eq?'<button class="btn" disabled>장착 중</button>':st.own?`<button class="btn blue" data-s="${s.id}">장착하기</button>`:st.lockAch?'<button class="btn" disabled>🔒 잠김</button>':`<button class="btn gold" data-s="${s.id}" ${S.coins<s.price?'disabled':''}>⭐ ${s.price.toLocaleString()}</button>`;
  return `<div class="skin ${st.eq?'eq':''} ${prevSkin===s.id?'pvsel':''}" data-p="${s.id}"><div class="pic"><img src="${FIMG[ANIM[s.id].idle].src}" alt="${s.name}" class="${st.own?'':'locked'}">${st.own?'':'<span class="lock">🔒</span>'}</div><b>${s.name}</b><small>${st.own?'보유 중':how}</small>${btn}</div>`}).join('');
 $('pvName').textContent=(SKINS.find(s=>s.id===prevSkin)||SKINS[0]).name;
}
$('skinList').addEventListener('click',e=>{const b=e.target.closest('[data-s]');const card=e.target.closest('[data-p]');if(card&&card.dataset.p!==prevSkin){prevSkin=card.dataset.p;PV.t=0;tone(760,.05,'triangle',.06,1.3)}
 if(!b){renderShop();return}const s=SKINS.find(x=>x.id===b.dataset.s);const st=skinState(s);
 if(!st.own){if(st.lockAch||S.coins<s.price)return;S.coins-=s.price;S.owned.push(s.id);SFX.item()}
 S.skin=s.id;prevSkin=s.id;save();renderShop();refresh()});
// live preview: the chosen skin runs, jumps and slides in a loop
const PV={A:makeAnim(),t:0,B:{t:1,on:0,v:0}};
function previewFrame(dt){
 const cvp=$('pvCv'),r=cvp.getBoundingClientRect(),px=Math.round(r.width*DPR);if(!px)return;
 if(cvp.width!==px){cvp.width=px;cvp.height=Math.round(px*.62)}
 const c=cvp.getContext('2d'),s=px/320;c.setTransform(s,0,0,s,0,0);c.clearRect(0,0,320,200);
 const id=prevSkin||S.skin,an=ANIM[id];PV.t+=dt;const A=PV.A,cyc=PV.t%4;let key,T={sx:1,sy:1,lean:.1,bulge:0,rot:0,ty:0,dragX:-3,dragY:0,tailA:.35,legA:0,twist:0,scale:1},y=0;
 A.tailP+=dt*9;
 if(cyc<2.2){A.phase+=dt*13;const psi=2*A.phase,fl=(1-Math.cos(psi))/2;T.ty=-9*fl;T.sy=1-.08*Math.pow((1+Math.cos(psi))/2,3)+.06*fl;T.rot=.05*Math.sin(A.phase);key=an.proc?an.idle:an.run[Math.floor(A.phase/Math.PI)%an.run.length]}
 else if(cyc<3.1){const k=(cyc-2.2)/.9;y=-Math.sin(k*Math.PI)*70;T.sy=1+.15*Math.cos(k*Math.PI);T.sx=1-.08*Math.cos(k*Math.PI);key=an.proc?an.idle:an.jump}
 else{key=an.proc?an.idle:an.slide;T.sy=an.proc?.6:1;T.sx=an.proc?1.15:1.02}
 springPose(A,T,dt);blinkStep(PV.B,dt);
 const size=an.proc?spriteSize(FIMG[key],100):(()=>{let z=frameSize(key,100/FR[an.ref||an.idle].h);if(key===an.slide)z=slideFit(an,z,56);return z})();
 const img=FIMG[key];if(!img.complete||!img.naturalWidth)return;
 c.fillStyle='rgba(59,63,88,.15)';c.beginPath();c.ellipse(160,182,50*(1+y/140),8,0,0,7);c.fill();
 drawSkin(c,id,160,180+y,poseOut(A,size),[{key,a:1,size}],s*DPR*1.2,1,PV.B.v,cyc>=2.2&&cyc<3.1?{id:1,a:1,t:PV.t}:null);
}
// ---- achievements & collection ----
function renderAch(){
 const r={m:0,stars:0,near:0,dbl:0,items:0,shieldUsed:true,maxCombo:0,gauntlet:0,gold:0,mode:''};
 $('achList').innerHTML=ACH.map(a=>{const done=!!S.ach[a.id],p=a.p&&!done?a.p(r,S.stats):null;
  return `<div class="ach ${done?'done':''}"><span class="medal2">${done?'🏆':'🔒'}</span><div><b>${a.name}</b><p>${a.desc}${p?` <span class="nx">(${Math.min(p[0],p[1])}/${p[1]})</span>`:''}</p></div><span class="rw">${a.rw.skin?'👕 '+skinName(a.rw.skin):'⭐ '+a.rw.coins}</span></div>`}).join('');
 $('achSum').textContent=`${ACH.filter(a=>S.ach[a.id]).length} / ${ACH.length} 달성`;
}
let ITEM_IMG={};
function itemImg(k){if(ITEM_IMG[k])return ITEM_IMG[k];const c=document.createElement('canvas');c.width=c.height=96;const x=c.getContext('2d');x.scale(2,2);itemIcon(x,k,24,24,.85);return ITEM_IMG[k]=c.toDataURL()}
function renderBook(){
 const st=S.stats,fmt=v=>Math.round(v).toLocaleString(),tm=s=>Math.floor(s/60)+'분 '+Math.floor(s%60)+'초';
 $('bookStats').innerHTML=[['총 달린 거리',fmt(st.dist)+'m'],['가장 멀리',fmt(st.longest)+'m'],['모은 별 (누적)',fmt(st.coins)],['플레이 횟수',fmt(st.runs)+'판'],['최대 콤보',fmt(st.maxCombo)],['아슬아슬 회피',fmt(st.near)],['2단 점프',fmt(st.dbl)],['플레이 시간',tm(st.time)],
  ...Object.keys(MODES).map(k=>[MODES[k].name+' 최고',(S.bestBy[k]||0).toLocaleString()+(k==='coin'?'별':'점')])].map(([a,b])=>`<div><span>${a}</span><b>${b}</b></div>`).join('');
 $('bookItems').innerHTML=Object.keys(ITEM_INFO).map(k=>{const n=st.itemsBy[k]||0;return `<div class="bi ${n?'':'unk'}"><img src="${itemImg(k)}" alt=""><b>${n?ITEM_INFO[k].name:'???'}</b><small>${n?ITEM_INFO[k].desc+' · '+n+'회':'아직 못 만났어요'}</small></div>`}).join('');
 $('bookSkins').innerHTML=SKINS.map(s=>{const own=S.owned.includes(s.id);return `<div class="bs ${own?'':'unk'}"><img src="${FIMG[ANIM[s.id].idle].src}" alt=""><small>${own?s.name.replace(' 모몽가',''):'???'}</small></div>`}).join('');
 $('bookSum').textContent=`스킨 ${S.owned.length}/${SKINS.length} · 업적 ${ACH.filter(a=>S.ach[a.id]).length}/${ACH.length} · 아이템 ${Object.keys(ITEM_INFO).filter(k=>st.itemsBy[k]).length}/${Object.keys(ITEM_INFO).length}`;
}
// ---- settings ----
function renderSettings(){
 for(const k of['bgm','sfx','vib']){const b=$('set_'+k);b.textContent=S[k]?'켜짐':'꺼짐';b.classList.toggle('blue',!!S[k])}
 $('resetAsk').style.display='none';$('resetBtn').style.display='';
}
for(const k of['bgm','sfx','vib'])$('set_'+k).onclick=()=>{S[k]=!S[k];save();renderSettings();refresh();if(k==='bgm'&&!S.bgm)BGM.stop();if(k==='sfx'&&S.sfx)SFX.coin();if(k==='vib'&&S.vib&&navigator.vibrate)try{navigator.vibrate(30)}catch(e){}};
$('resetBtn').onclick=()=>{$('resetAsk').style.display='grid';$('resetBtn').style.display='none'};
$('resetNo').onclick=renderSettings;
$('resetYes').onclick=()=>{try{localStorage.removeItem(KEY)}catch(e){}S=freshSave();ensureSave();save();curMode='classic';prevSkin=null;renderSettings();refresh();toast('모든 기록을 지웠어요')};
// ================= ranking (local + shared) =================
const esc=v=>String(v).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const skinName=id=>(SKINS.find(s=>s.id===id)||SKINS[0]).name.replace(' 모몽가','');
const NET={db:null,uid:null,list:[],daily:[],state:'loading',canWrite:null,mine:null,dmine:null,ro:false,dl:null};
let rankTab='g',rankHL=-1;
function cleanRow(id,d){if(!d)return null;const sc=Number(d.score);if(!isFinite(sc)||sc<0||sc>1e8)return null;
 return{id,name:String(d.name||'모몽가').slice(0,10),score:Math.floor(sc),skin:typeof d.skin==='string'?d.skin:'basic',t:Number(d.t)||0,key:Number(d.key)||0}}
(async()=>{
 let c=window.claude;
 for(let i=0;i<20&&!(c&&typeof c.use==='function');i++){await new Promise(r=>setTimeout(r,200));c=window.claude}
 if(!c||typeof c.use!=='function'){NET.state='off';renderNet();loadSnap();return}
 c.use('downloads').then(d=>{NET.dl=d||null}).catch(()=>{});
 const timer=setTimeout(()=>{if(NET.state==='loading'){NET.state='slow';renderNet()}},10000);
 try{
  const [db,user]=await Promise.all([c.use('db'),c.use('user')]);
  if(!db){clearTimeout(timer);NET.state='off';renderNet();loadSnap();return}
  NET.db=db;
  if(user){try{NET.uid=await user.id()}catch(e){}try{NET.canWrite=await user.can('data.write')}catch(e){}}
  // can('data.write') speaks for shared docs only: our rules let every signed-in visitor write their own row, so let the write decide
  if(!NET.uid)NET.ro=true;
  if(user)try{NET.owner=!!(await user.isOwner());if(NET.owner)$('ownerBox').hidden=false}catch(e){}
  if(window.FB_STATS){const st=async()=>{NET.stats=await window.FB_STATS.get();renderNet()};setTimeout(st,2500);setInterval(()=>{if(!document.hidden)st()},60000)}
  db.collection('scores').orderBy('score','desc').limit(50).onSnapshot(snap=>{
   NET.list=snap.docs.map(d=>cleanRow(d.id,d.data())).filter(Boolean);
   if(!snap.metadata.fromCache){clearTimeout(timer);NET.state='ok'}else if(NET.state!=='ok')NET.state='cache';
   renderNet()},()=>{clearTimeout(timer);NET.state='err';renderNet()});
  db.collection('daily').orderBy('score','desc').limit(100).onSnapshot(snap=>{const k=todayKey();
   NET.daily=snap.docs.map(d=>cleanRow(d.id,d.data())).filter(r=>r&&r.key===k).slice(0,50);renderNet()},()=>{});
  if(NET.uid){db.doc('scores/'+NET.uid).onSnapshot(snap=>{NET.mine=snap.exists?cleanRow(snap.id,snap.data()):null;renderNet()},()=>{});
   db.doc('daily/'+NET.uid).onSnapshot(snap=>{const r=snap.exists?cleanRow(snap.id,snap.data()):null;NET.dmine=r&&r.key===todayKey()?r:null;renderNet()},()=>{})}
 }catch(e){clearTimeout(timer);NET.state='err';renderNet()}
})();
// visitors whose view has no live database still see the ranking: a snapshot file published with the game
function loadSnap(){fetch('ranking.json',{cache:'no-store'}).then(r=>r.ok?r.json():null).then(j=>{if(!j||NET.state!=='off')return;
 NET.list=(j.scores||[]).map(d=>cleanRow(d.id,d)).filter(Boolean).sort((a,b)=>b.score-a.score).slice(0,50);
 NET.daily=(j.daily||[]).map(d=>cleanRow(d.id,d)).filter(r=>r&&r.key===todayKey()).sort((a,b)=>b.score-a.score);NET.snapAt=j.updated||'';NET.state='snap';renderNet()}).catch(()=>{})}
function netNote(){
 const web=!!window.FIREBASE_CONFIG;
 return {off:web?'모두의 랭킹을 준비하고 있어요. 지금은 이 기기 기록만 보여요.':'모두의 랭킹은 claude.ai 링크로 열고 로그인하면 볼 수 있어요. 지금은 이 기기 기록만 보여요.',
  loading:'모두의 랭킹을 불러오는 중…',slow:'랭킹 서버에 아직 연결되지 않았어요. 잠시 후 다시 확인해 주세요.',
  snap:'모두의 랭킹 사본이에요'+(NET.snapAt?' ('+NET.snapAt+' 기준)':'')+(web?'':' · claude.ai에 로그인하면 실시간으로 보여요'),cache:'저장된 랭킹을 보여주는 중이에요 (최신이 아닐 수 있어요)',err:'랭킹을 불러오지 못했어요.',ok:statLine()}[NET.state]||'';
}
function statLine(){const t=NET.stats;if(!t||!(t.visits||t.plays))return '';const f=n=>(+n||0).toLocaleString();
 return '누적 방문자 '+f(t.visitors)+'명 · 방문 '+f(t.visits)+'회 · 플레이 '+f(t.plays)+'판';
}
function renderNet(){
 const ml=$('miniList'),st=$('miniState');
 if(ml){
  const top=NET.list.slice(0,5);
  $('miniTitle').textContent=NET.state==='off'?'🏆 내 기록 TOP 5':'🏆 모두의 랭킹 (클래식)';
  st.textContent=NET.state==='snap'?'사본':NET.state==='ok'?'실시간':NET.state==='off'?'내 기록':NET.state==='cache'||NET.state==='loading'?'불러오는 중':'연결 안 됨';
  const rows=NET.state==='off'?S.ranks.slice(0,5).map(r=>({...r,id:null})):top;
  ml.innerHTML=rows.length?rows.map((r,i)=>`<li class="${r.id&&r.id===NET.uid?'you':''}"><span class="r">${i+1}</span><span class="n"></span><span>${esc(r.score.toLocaleString())}</span></li>`).join('')
   :`<li class="empty">${NET.state==='ok'||NET.state==='off'||NET.state==='snap'?'아직 기록이 없어요. 1등의 주인공이 되어보세요!':'잠시만요…'}</li>`;
  [...ml.querySelectorAll('li .n')].forEach((el,i)=>el.textContent=rows[i].name);
 }
 if(isOn('rank'))renderRank();
}
function rankTable(r,isMe){
 return `<table><thead><tr><th>순위</th><th>이름</th><th>스킨</th><th>점수</th></tr></thead><tbody>${r.map((x,i)=>`<tr class="${isMe(x,i)}"><td><span class="medal ${i<3?'m'+(i+1):''}">${i+1}</span></td><td class="nm"></td><td class="sk"></td><td>${esc(x.score.toLocaleString())}</td></tr>`).join('')}</tbody></table>`;
}
function fillNames(r,you){[...$('rankList').querySelectorAll('tbody tr')].forEach((tr,i)=>{const nm=tr.querySelector('.nm');nm.textContent=r[i].name;
 if(you&&you(r[i])){const sm=document.createElement('small');sm.textContent='(나)';nm.appendChild(sm)}tr.querySelector('.sk').textContent=skinName(r[i].skin)})}
function renderRank(hl){
 if(hl!==undefined)rankHL=hl;
 document.querySelectorAll('#rank .tab').forEach(b=>b.classList.toggle('on',b.dataset.t===rankTab));
 const note=$('rankNote');
 if((rankTab==='g'||rankTab==='d')&&NET.state!=='off'){
  const daily=rankTab==='d',r=daily?NET.daily:NET.list,mine=daily?NET.dmine:NET.mine;let n=netNote();
  if(!n){const me=NET.uid?r.findIndex(x=>x.id===NET.uid):-1;const di=dailyInfo();
   n=(daily?`📅 ${String(di.key).replace(/(\d{4})(\d\d)(\d\d)/,'$1.$2.$3')} 「${di.mod.name}」 · `:'')+(NET.ro?'결과 화면의 기록 코드를 제작자에게 보내면 랭킹에 올라가요!':
   me>=0?`내 순위: ${me+1}위 · 전체 ${r.length}명 중`:mine?`내 최고 ${mine.score.toLocaleString()}점 · TOP 50 밖이에요`:'결과 화면에서 이름을 입력하면 랭킹에 올라가요!')}
  note.textContent=n;
  $('rankList').innerHTML=r.length?rankTable(r,x=>x.id===NET.uid?'me':''):(NET.state==='ok'?`<p class="emptyP">${daily?'오늘은 아직 아무도 도전하지 않았어요!':'아직 아무도 등록하지 않았어요. 첫 번째 주인공이 되어보세요!'}</p>`:'');
  fillNames(r,x=>x.id===NET.uid);
 }else{
  const r=S.ranks;note.textContent=rankTab!=='l'?netNote():'이 기기에서 세운 클래식 TOP 10 · '+Object.keys(MODES).map(k=>MODES[k].name+' '+(S.bestBy[k]||0).toLocaleString()).join(' · ');
  $('rankList').innerHTML=r.length?rankTable(r,(x,i)=>i===rankHL?'me':''):'<p class="emptyP">아직 기록이 없어요. 첫 기록을 세워보세요!</p>';
  fillNames(r);
 }
}
document.querySelectorAll('#rank .tab').forEach(b=>b.onclick=()=>{rankTab=b.dataset.t;renderRank()});
async function submitGlobal(name,score,skin,coll='scores'){
 if(!NET.db||!NET.uid||NET.ro)return 'ro';
 const ref=NET.db.doc(coll+'/'+NET.uid),daily=coll==='daily',key=todayKey();
 const prev=daily?NET.dmine:NET.mine;
 const keep=prev&&prev.score>=score;
 const body=keep?{name,score:prev.score,skin:prev.skin,t:prev.t||Date.now()}:{name,score,skin,t:Date.now()};if(daily)body.key=key;
 if(keep&&prev.name===name)return 'kept';
 for(let a=0;a<2;a++){
  try{await ref.set(body);return keep?'kept':'ok'}
  catch(e){const code=e&&e.code;
   if(['invalid_argument','not_granted','permission_denied','forbidden','unauthenticated','not_found'].includes(code)){NET.ro=true;renderNet();return 'ro'}
   if(code==='quota_exceeded')return 'full';
   if(code==='unavailable'&&a===0){await new Promise(r=>setTimeout(r,600+Math.random()*900));continue}
   return 'err'}
 }
 return 'err';
}
$('miniRank').onclick=()=>{rankTab=NET.state==='off'?'l':'g';renderRank(-1);show('rank')};
// ================= flow =================
function start(){
 closeCard();newGame();mode='play';show('play');last=performance.now();BGM.stop();BGM.start();tone(660,.1,'triangle',.1,1.5);if(innerHeight>innerWidth)toast('가로 화면이 더 넓어요!')}
function pauseGame(){mode='pause';show('pause');BGM.stop()}
function resume(){mode='play';show('play');last=performance.now();BGM.start()}
let lastRun=null;
function finishGame(){
 mode='over';
 const r=runStats(),sc=Math.floor(G.score),metric=G.mode==='coin'?G.stars:sc,st=S.stats;
 const prevBest=S.bestBy[G.mode]||0,rec=metric>prevBest&&metric>0;
 S.bestBy[G.mode]=Math.max(prevBest,metric);if(G.mode==='classic')S.best=S.bestBy.classic;
 st.runs++;checkAch();
 st.dist+=r.m;st.longest=Math.max(st.longest,r.m);st.near+=r.near;st.dbl+=r.dbl;st.items+=r.items;st.maxCombo=Math.max(st.maxCombo,r.maxCombo);st.time+=G.t;st.coins+=G.stars;st.gold=(st.gold||0)+r.gold;
 for(const k in G.itemsBy)st.itemsBy[k]=(st.itemsBy[k]||0)+G.itemsBy[k];
 const earn=Math.round((G.stars+Math.floor(r.m/40))*(1+lv('coinb')*.1));S.coins+=earn;
 if(G.mode==='daily'){if(S.daily.key!==G.daily.key)S.daily={key:G.daily.key,best:0};S.daily.best=Math.max(S.daily.best,sc)}
 save();
 lastRun={mode:G.mode,score:sc,metric,skin:G.skin.id,saved:false,rec,r,earn,time:G.t,ach:[...G.newAch],at:performance.now(),theme:G.theme,best:S.bestBy[G.mode],dailyKey:G.daily?G.daily.key:0,modName:G.daily?G.daily.mod.name:''};
 const timeUp=G.deadKind==='time';
 $('goTitle').textContent=rec?'🎉 신기록 달성!':timeUp?'타임 업!':'게임 오버';
 $('goMode').textContent=MODES[G.mode].icon+' '+MODES[G.mode].name+(G.daily?' · '+G.daily.mod.name:'');
 $('goLabel').textContent=G.mode==='coin'?'모은 별':'점수';
 $('goScore').textContent=metric.toLocaleString();$('goScore').classList.toggle('rec',rec);
 const tm=G.t,stats=[['거리',r.m.toLocaleString()+'m'],['최고 기록',S.bestBy[G.mode].toLocaleString()],[G.mode==='coin'?'점수':'모은 별',(G.mode==='coin'?sc:G.stars).toLocaleString()],
  ['획득 코인','+'+earn.toLocaleString()],['아슬아슬',r.near+'번'],['최대 콤보',r.maxCombo],['플레이 시간',Math.floor(tm/60)+':'+String(Math.floor(tm%60)).padStart(2,'0')],['아이템',r.items+'개'],['2단 점프',r.dbl+'번']];
 $('goStats').innerHTML=stats.map(([a,b])=>`<div><span>${a}</span><b>${esc(b)}</b></div>`).join('');
 $('goAch').innerHTML=lastRun.ach.map(id=>{const a=ACH.find(x=>x.id===id);return `<span class="achChip">🏆 ${a.name} <small>${a.rw.skin?'👕 '+skinName(a.rw.skin):'+⭐'+a.rw.coins}</small></span>`}).join('');
 // global ranking (classic + daily)
 const global=G.mode==='classic'||G.mode==='daily',daily=G.mode==='daily';
 const list=daily?NET.daily:NET.list,mine=daily?NET.dmine:NET.mine;
 const pos=S.ranks.filter(x=>x.score>=sc).length;
 const gpos=NET.state==='ok'||NET.state==='cache'||NET.state==='snap'?list.filter(x=>x.score>=sc&&x.id!==NET.uid).length:-1;
 const beatsMine=!mine||sc>mine.score;
 $('goRank').textContent=!global?'':gpos>=0&&gpos<50&&beatsMine&&!NET.ro?`${daily?'오늘의 챌린지':'모두의'} 랭킹 ${gpos+1}위에 오를 수 있어요!`:G.mode==='classic'?(pos<10?`내 기록 ${pos+1}위!`:'아쉽게 TOP 10 밖이에요'):'';
 $('goNet').textContent=!global?'':!NET.db?'내 기록에는 저장됐어요. 아래 기록 코드로 모두의 랭킹에 도전하세요!':NET.ro?'내 기록에는 저장됐어요. 아래 기록 코드를 제작자에게 보내면 모두의 랭킹에 올라가요!':(!beatsMine?`랭킹 내 최고: ${mine.score.toLocaleString()}점`:'');
 const canSave=global&&((G.mode==='classic'&&pos<10)||(sc>0&&beatsMine&&NET.db&&!NET.ro));
 $('nameIn').value=S.name||'';$('nameForm').style.display=canSave?'grid':'none';
 const needCode=global&&sc>0&&!NET.owner&&!window.FIREBASE_CONFIG&&(!NET.db||NET.ro);$('goCode').hidden=!needCode;CODE.run=needCode?{m:daily?'D':'C',score:Math.floor(sc),key:daily?todayKey():todayKey()}:null;codeRefresh();$('saveRank').disabled=false;$('saveRank').textContent='랭킹 등록';
 if(rec){confetti(W/2,H*.6,70);setTimeout(()=>{if(G)confetti(W*.3,H*.7,40)},400);SFX.record()}
 show('gameover');
}
$('nameForm').addEventListener('submit',async e=>{e.preventDefault();if(!lastRun||lastRun.saved)return;
 const name=($('nameIn').value.trim().replace(/\s+/g,' ')||'모몽가').slice(0,10);S.name=name;lastRun.saved=true;
 let idx=-1;const daily=lastRun.mode==='daily';
 if(!daily&&S.ranks.filter(r=>r.score>=lastRun.score).length<10){const ent={name,score:lastRun.score,skin:lastRun.skin,d:Date.now()};S.ranks.push(ent);S.ranks.sort((a,b)=>b.score-a.score);S.ranks=S.ranks.slice(0,10);idx=S.ranks.indexOf(ent)}
 save();
 $('saveRank').disabled=true;$('saveRank').textContent='등록 중…';
 const res=NET.db&&!NET.ro?await submitGlobal(name,lastRun.score,lastRun.skin,daily?'daily':'scores'):'ro';
 $('saveRank').textContent='등록 완료';
 if(res==='ok'||res==='kept'){rankTab=daily?'d':'g';if(res==='kept')toast('기존 최고 기록이 더 높아요!')}
 else{rankTab='l';if(res==='full')toast('랭킹 저장 공간이 가득 찼어요');else if(res==='err')toast('모두의 랭킹 등록 실패 - 내 기록에 저장했어요')}
 renderRank(idx);if(mode==='over'){G=null;mode='menu';show('rank')}
});
// ================= share card (Instagram 4:5) =================
let cardBlob=null,cardURL='';
function makeCard(){
 const L=lastRun,CW=1080,CH=1350,cn=document.createElement('canvas');cn.width=CW;cn.height=CH;const c=cn.getContext('2d');
 const ti=L.theme,sp=SPEC[ti],s=CH/(GY+130)*.84,sceneW=CW/s;
 // scene: the map where the run ended
 c.save();c.scale(s,s);c.translate(0,40);
 const g=c.createLinearGradient(0,-60,0,GY);g.addColorStop(0,sp.sky[0]);g.addColorStop(.62,sp.sky[1]);g.addColorStop(1,sp.sky[2]);c.fillStyle=g;c.fillRect(0,-200,sceneW,GY+400);
 if(sp.night){for(const st of BG.stars){c.fillStyle='rgba(255,250,220,.8)';c.beginPath();c.arc(st.x*sceneW,st.y*GY,st.s,0,7);c.fill()}}
 else{c.fillStyle=sp.sun||'#fff';c.beginPath();c.arc(sceneW*.78,sp.sunset?GY-150:110,sp.sunset?56:36,0,7);c.fill()}
 const lay=BG.build(ti);for(const l of lay){const h=l.L.y1-l.L.y0;for(let x=-((l.L.f*900)%TW);x<sceneW;x+=TW)c.drawImage(l.cn,x,l.L.y0,TW,h);if(l.L.ground){c.fillStyle=sp.groundFill;c.fillRect(0,l.L.y1-1,sceneW,400)}}
 c.restore();
 // soft frame + header
 c.fillStyle='rgba(255,255,255,.0)';
 c.save();c.font='120px Jua';c.textAlign='center';c.lineJoin='round';c.lineWidth=16;c.strokeStyle=INK;c.strokeText('RUN!',CW/2,170);c.fillStyle='#fff';c.fillText('RUN!',CW/2,170);
 c.font='54px Jua';c.lineWidth=10;c.strokeText('달려라 모몽가',CW/2,240);c.fillStyle='#ff8fae';c.fillText('달려라 모몽가',CW/2,240);c.restore();
 // momonga, big and happy
 const id=L.skin,an=ANIM[id],key=an.idle,A=makeAnim();A.cur.sy=1.03;A.cur.lean=.02;
 const size=an.proc?spriteSize(FIMG[key],BASE_H):frameSize(key,BASE_H/FR[an.ref||an.idle].h);const pose=poseOut(A,size);
 const mx=CW*.5,my=GY*s+40*s-10,sc2=3.3;
 c.save();c.fillStyle='rgba(59,63,88,.18)';c.beginPath();c.ellipse(mx,my+6,110,20,0,0,7);c.fill();c.translate(mx,my);c.scale(sc2,sc2);
 drawSkin(c,id,0,0,pose,[{key,a:1,size}],sc2,1,0,{id:1,a:1,t:.4});c.restore();
 if(L.rec){c.save();c.translate(CW/2,330);c.rotate(-.05);c.fillStyle='#ffd25e';c.beginPath();c.roundRect(-230,-50,460,92,30);c.fill();c.lineWidth=8;c.strokeStyle=INK;c.stroke();
  c.font='62px Jua';c.textAlign='center';c.fillStyle=INK;c.fillText('NEW RECORD!',0,30);c.restore()}
 // record panel
 const py=CH-330;c.save();c.fillStyle='rgba(253,248,239,.96)';c.beginPath();c.roundRect(60,py,CW-120,280,40);c.fill();c.lineWidth=8;c.strokeStyle=INK;c.stroke();
 c.textAlign='center';c.fillStyle=INK;c.font='40px Jua';c.fillText(MODES[L.mode].icon+' '+MODES[L.mode].name+(L.modName?' · '+L.modName:''),CW/2,py+62);
 c.font='120px Jua';c.lineWidth=12;c.strokeText(L.metric.toLocaleString(),CW/2,py+180);c.fillStyle='#ff8fae';c.fillText(L.metric.toLocaleString(),CW/2,py+180);
 c.font='38px Jua';c.fillStyle=INK;const unit=L.mode==='coin'?'별':'점';
 c.fillText(`🏃 ${L.r.m.toLocaleString()}m   ·   최고 ${L.best.toLocaleString()}${unit}   ·   ${skinName(L.skin)} 모몽가`,CW/2,py+246);c.restore();
 c.save();c.font='28px Jua';c.textAlign='right';c.fillStyle='rgba(255,255,255,.9)';c.lineWidth=6;c.strokeStyle='rgba(59,63,88,.6)';const d=new Date();const ds=`${d.getFullYear()}.${d.getMonth()+1}.${d.getDate()}`;c.strokeText(ds,CW-70,CH-14);c.fillText(ds,CW-70,CH-14);c.textAlign='left';const ch='이 기록, 깰 수 있어? 🏃';c.strokeText(ch,70,CH-14);c.fillText(ch,70,CH-14);c.restore();
 return cn;
}
function openCard(){
 if(!lastRun)return;
 let cn;try{cn=makeCard()}catch(e){toast('이미지를 만들지 못했어요');return}
 cardURL=cn.toDataURL('image/png');$('cardImg').src=cardURL;cardBlob=null;cn.toBlob(b=>{cardBlob=b},'image/png');
 $('cardSave').style.display=NET.dl?'':'none';$('cardNote').textContent=NET.dl?'저장 버튼을 누르거나, 이미지를 길게 눌러(우클릭) 저장할 수 있어요':'이미지를 길게 눌러(또는 우클릭) 저장한 뒤 인스타그램에 올려보세요!';
 $('card').classList.add('on');
}
function closeCard(){$('card').classList.remove('on')}
$('cardBtn').onclick=openCard;$('cardClose').onclick=closeCard;
$('cardSave').onclick=async()=>{if(!NET.dl)return;const d=new Date();const fn=`momonga-run-${d.getFullYear()}${String(d.getMonth()+1).padStart(2,'0')}${String(d.getDate()).padStart(2,'0')}.png`;
 try{const data=cardBlob||await (await fetch(cardURL)).blob();await NET.dl.save({filename:fn,data});toast('저장했어요!')}
 catch(e){const code=e&&e.code;if(code==='declined')toast('저장을 취소했어요');else if(code==='rate_limited')toast('잠시 후 다시 눌러 주세요');else{NET.dl=null;$('cardSave').style.display='none';$('cardNote').textContent='이 화면에서는 버튼 저장이 안 돼요. 이미지를 길게 눌러(우클릭) 저장해 주세요'}}};
const toMenu=()=>{closeCard();G=null;mode='menu';show('menu');BGM.stop()};
$('startBtn').onclick=()=>{start();if(matchMedia('(orientation:portrait) and (pointer:coarse)').matches&&!start.rotTold){start.rotTold=1;toast('📱 가로로 돌리면 더 크게 보여요!')}};$('againBtn').onclick=start;
$('upgBtn').onclick=()=>{renderUpg();show('upgrade')};
$('skinBtn').onclick=()=>{prevSkin=S.skin;renderShop();show('shop')};
$('rankBtn').onclick=()=>{rankTab=NET.state==='off'?'l':'g';renderRank(-1);show('rank')};
$('achBtn').onclick=()=>{renderAch();show('ach')};
$('bookBtn').onclick=()=>{renderBook();show('book')};
$('setBtn').onclick=()=>{renderSettings();show('settings')};
document.querySelectorAll('.back').forEach(b=>b.onclick=toMenu);
$('homeBtn').onclick=$('quitBtn').onclick=toMenu;
$('pauseBtn').onclick=()=>mode==='play'?pauseGame():resume();
$('resumeBtn').onclick=resume;
$('muteBtn').onclick=()=>{const on=!(S.bgm||S.sfx);S.bgm=S.sfx=on;save();refresh();if(!on)BGM.stop();else if(mode==='play')BGM.start()};
addEventListener('keydown',e=>{if(e.target&&/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName))return;if(mode==='over'&&lastRun&&performance.now()-lastRun.at>900&&!isOn('card')&&['Space','Enter','KeyR'].includes(e.code)&&document.activeElement!==$('nameIn')){e.preventDefault();start()}
 else if(e.code==='Escape'&&isOn('card'))closeCard()});
// ---- customer centre: fans leave bug reports / requests; only the owner can read the feedback collection ----
const FB={cat:'bug',items:[],busy:false,last:0};
const FB_CAT={bug:'🐞 버그',fix:'🔧 수정',idea:'💡 아이디어',etc:'💬 기타'};
function fbRender(){
 $('fbCount').textContent=$('fbText').value.length+' / 500';
 const ul=$('fbMine');ul.textContent='';
 FB.items.slice(-5).reverse().forEach(it=>{const li=document.createElement('li');const d=new Date(it.ts);li.textContent=`${FB_CAT[it.cat]||''} · ${d.getMonth()+1}/${d.getDate()} — ${it.msg}`;ul.appendChild(li)});
 if(FB.items.length){const h=document.createElement('li');h.textContent='보낸 의견 '+FB.items.length+'개 (최근 5개 표시)';h.style.background='none';ul.prepend(h)}
}
function fbState(t){$('fbState').textContent=t}
function fbLoad(){if(!NET.db||!NET.uid)return;NET.db.doc('feedback/'+NET.uid).get().then(sn=>{if(sn.exists&&!sn.metadata?.fromCache){const d=sn.data();FB.items=Array.isArray(d.items)?d.items.slice(-30):[];fbRender()}else if(sn.exists){const d=sn.data();FB.items=Array.isArray(d.items)?d.items.slice(-30):[];fbRender()}}).catch(()=>{})}
$('fbCats').addEventListener('click',e=>{const b=e.target.closest('[data-c]');if(!b)return;FB.cat=b.dataset.c;$('fbCats').querySelectorAll('.btn').forEach(x=>x.classList.toggle('sel',x===b))});
$('fbText').addEventListener('input',fbRender);
$('fbSend').addEventListener('click',async()=>{
 const msg=$('fbText').value.trim().slice(0,500);
 if(msg.length<2){fbState('내용을 조금만 더 적어 주세요!');return}
 if(FB.busy)return;if(Date.now()-FB.last<20000){fbState('잠시 후에 다시 보내 주세요 (20초).');return}
 if(!NET.db||!NET.uid||NET.ro){fbState('지금은 보낼 수 없어요. Claude에 로그인한 상태에서 링크로 열어 주세요.');return}
 FB.busy=true;$('fbSend').disabled=true;fbState('보내는 중…');
 const it={cat:FB.cat,msg,ts:Date.now(),skin:S.skin,best:S.best||0,ua:(navigator.userAgent||'').slice(0,120)};
 try{const ref=NET.db.doc('feedback/'+NET.uid);let prev=[];
  try{const sn=await ref.get();if(sn.exists){const d=sn.data();if(Array.isArray(d.items))prev=d.items}}catch(e){prev=FB.items}
  const items=prev.concat([it]).slice(-30);
  await ref.set({name:(S.name||'').slice(0,12),items,updated:Date.now()});
  FB.items=items;FB.last=Date.now();$('fbText').value='';fbState('고마워요! 의견이 전달됐어요 💌');fbRender();
 }catch(e){fbState('보내지 못했어요. 잠시 후 다시 시도해 주세요.')}
 FB.busy=false;$('fbSend').disabled=false;
});
$('setBtn').addEventListener('click',()=>{fbLoad();fbRender()});
// ---- record codes: visitors who cannot write the shared ranking send a checked code; the owner registers it ----
const CODE={run:null,salt:'mmg-run-2026-♡-chii'};
function h32(str){let h=0x811c9dc5;for(const ch of str){h^=ch.codePointAt(0);h=Math.imul(h,0x01000193)>>>0}return h>>>0}
const B32='23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
function chk(str){let h=h32(CODE.salt+'|'+str),h2=h32(str+'|'+CODE.salt),o='';for(let i=0;i<5;i++){o+=B32[(i<3?h:h2)%32];if(i<3)h=Math.floor(h/32);else h2=Math.floor(h2/32)}return o}
const codeName=n=>String(n||'모몽가').replace(/[\s\-|]+/g,'_').replace(/[<>&"']/g,'').slice(0,10)||'모몽가';
function makeCode(m,score,key,name){const body=`${m}${String(key).slice(2)}-${score}-${codeName(name)}`;return `MOMO-${body}-${chk(body)}`}
function parseCode(line){const t=line.trim().replace(/\s+/g,'');const mm=/^MOMO-([CD])(\d{6})-(\d{1,8})-(.{1,10})-([2-9A-HJ-NP-Z]{5})$/i.exec(t);if(!mm)return null;
 const body=`${mm[1].toUpperCase()}${mm[2]}-${mm[3]}-${mm[4]}`;if(chk(body)!==mm[5].toUpperCase())return {bad:1};
 return {m:mm[1].toUpperCase(),key:Number('20'+mm[2]),score:Number(mm[3]),name:mm[4].replace(/_/g,' ').slice(0,10)}}
function codeRefresh(){if(!CODE.run)return;const r=CODE.run;$('codeOut').value=makeCode(r.m,r.score,r.key,$('nameIn').value.trim()||S.name||'모몽가')}
$('nameIn').addEventListener('input',codeRefresh);
$('codeCopy').addEventListener('click',async()=>{const el=$('codeOut');el.select();let ok=false;try{await navigator.clipboard.writeText(el.value);ok=true}catch(e){try{ok=document.execCommand('copy')}catch(e2){}}
 $('codeCopy').textContent=ok?'복사됨!':'길게 눌러 복사';setTimeout(()=>$('codeCopy').textContent='복사',1600)});
$('codeReg').addEventListener('click',async()=>{
 if(!NET.db||!NET.owner){$('codeState').textContent='제작자 계정에서만 등록할 수 있어요.';return}
 // pick every code out of whatever was pasted (whole DM threads, comment lists…)
 const lines=[...new Set($('codeIn').value.match(/MOMO-[CD]\d{6}-\d{1,8}-[^\s\-]{1,10}-[2-9A-HJ-NP-Z]{5}/gi)||[])];let ok=0,bad=0,kept=0;const out=[];
 if(!lines.length){$('codeState').textContent='붙여넣은 내용에서 기록 코드를 찾지 못했어요.';return}
 $('codeReg').disabled=true;
 for(const l of lines){const c=parseCode(l);if(!c||c.bad||c.score>5e6){bad++;out.push(l);continue}
  const coll=c.m==='D'?'daily':'scores',ref=NET.db.doc(coll+'/c_'+h32(c.name).toString(36));
  try{const sn=await ref.get();const prev=sn.exists?sn.data():null;
   if(prev&&Number(prev.score)>=c.score&&(c.m!=='D'||Number(prev.key)===c.key)){kept++;continue}
   const body={name:c.name,score:c.score,skin:'basic',t:Date.now(),via:'code'};if(c.m==='D')body.key=c.key;
   await ref.set(body);ok++}catch(e){bad++;out.push(l)}}
 $('codeReg').disabled=false;$('codeIn').value=out.join('\n');
 $('codeState').textContent=`코드 ${lines.length}개 발견 · 등록 ${ok}개`+(kept?` · 이미 더 높은 기록 ${kept}개`:'')+(bad?` · 확인 실패 ${bad}개 (남겨둠)`:'');
});
document.addEventListener('visibilitychange',()=>{if(document.hidden&&mode==='play')pauseGame()});
addEventListener('resize',resize);
if(location.search.includes("debug"))window.__dbg={get G(){return G},get W(){return W},get S(){return S},GLR,FR,FIMG,P,jump,slideStart,slideEnd,jumpRelease,BG,setMode:m=>{curMode=m},finishGame,checkAch,openCard,makeCard,get lastRun(){return lastRun},get NET(){return NET},netNote};
resize();refresh();renderNet();requestAnimationFrame(loop);
if(S.refund){setTimeout(()=>toast('업그레이드 개편! ⭐'+S.refund.toLocaleString()+' 환불했어요'),600);delete S.refund;save()}
}
