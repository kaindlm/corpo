// A talking hologram made only of points. Nothing is loaded: the face is a formula.
'use strict';
const clamp=(v,a,b)=>v<a?a:v>b?b:v, mix=(a,b,t)=>a+(b-a)*t, ss=(a,b,v)=>{v=clamp((v-a)/(b-a),0,1);return v*v*(3-2*v)};
const G=(x,y,cx,cy,sx,sy)=>{x=(x-cx)/sx;y=(y-cy)/sy;const q=x*x+y*y;return q>9?0:Math.exp(-q*.5)};
let seed=7;const rnd=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
// smooth curve through [y,value] pairs
function curve(k){return y=>{if(y<=k[0][0])return k[0][1];for(let i=1;i<k.length;i++)if(y<=k[i][0]){const a=k[i-1],b=k[i],p=k[i-2]||a,n=k[i+1]||b,h=b[0]-a[0],t=(y-a[0])/h;
 const m0=(b[1]-p[1])/(b[0]-p[0])*h,m1=(n[1]-a[1])/(n[0]-a[0])*h,t2=t*t,t3=t2*t;return (2*t3-3*t2+1)*a[1]+(t3-2*t2+t)*m0+(-2*t3+3*t2)*b[1]+(t3-t2)*m1}return k[k.length-1][1]}}
const W=curve([[-1.03,.03],[-1,.155],[-.93,.275],[-.8,.4],[-.6,.515],[-.35,.6],[-.1,.65],[.12,.665],[.4,.645],[.7,.575],[.95,.41],[1.08,.22],[1.14,.02]]);
// Shortens the forehead and the chin, so that the head comes out round. The eyes stay where they are.
const round=curve([[-2.2,-2.02],[-1.6,-1.42],[-1.15,-.97],[-1.03,-.895],[-.62,-.555],[-.52,-.468],[-.2,-.175],[.1,.1],[.45,.425],[.8,.72],[1.14,.98],[1.4,1.17],[1.7,1.38]]);
const D=curve([[-1.03,.44],[-1,.52],[-.9,.6],[-.7,.61],[-.4,.63],[0,.64],[.3,.68],[.6,.67],[.85,.55],[1.03,.33],[1.14,.02]]);
const BW=curve([[-2.15,1.62],[-1.9,1.5],[-1.72,1.28],[-1.58,.95],[-1.47,.56],[-1.38,.36],[-1.2,.285],[-.7,.29]]);
const BD=curve([[-2.15,.62],[-1.9,.55],[-1.6,.36],[-1.4,.27],[-1.2,.25],[-.7,.25]]);
function relief(x,y){const a=Math.abs(x);
 let z=-.115*G(a,y,.27,.11,.13,.085)+.05*G(a,y,.28,.09,.085,.05)+.045*G(a,y,.25,.27,.17,.05)+.05*G(a,y,.4,-.12,.13,.13)-.03*G(a,y,.36,-.45,.12,.16);
 z+=Math.exp(-x*x/.0052)*(.05*ss(.34,.1,y)+.13*ss(.16,-.2,y))*ss(-.29,-.2,y)+.075*G(x,y,0,-.2,.07,.06)+.05*G(a,y,.082,-.235,.036,.036);
 z+=.055*G(x,y,0,-.468,.13,.032)+.06*G(x,y,0,-.578,.11,.036)-.03*G(x,y,0,-.52,.2,.014)-.03*G(x,y,0,-.68,.14,.04)+.06*G(x,y,0,-.87,.13,.09);
 return z}
function headZ(x,y){const w=W(y),q=clamp(x/w,-1,1);return D(y)*Math.sqrt(1-q*q*.98)+relief(x,y)}
const MY=-.52,MC=.185;
// P: jaw, round, smile, frown, browL, browR (raise), knit, blinkL, blinkR, squint, gx, gy, yaw, pitch
function deform(p,P){let[x,y,z]=p;const a=Math.abs(x),s=x<0?-1:1;
 if(y<MY){const lip=a<MC?Math.pow(1-(a/MC)**2,.6):0,f=mix(lip,1,ss(MY-.05,-.84,y))*ss(1.0,.55,a/(W(y)+.2));y-=P.jaw*.19*f;z-=P.jaw*.05*f}
 const q=a/MC,m=(q<1?q*q*(1.6-.6*q):Math.exp(-(((q-1)/.45)**2)))*G(0,p[1],0,MY,1,.1);x+=s*m*(.045*P.smile-.075*P.round);y+=m*(.06*P.smile-.045*P.frown);
 z+=P.round*.05*G(x,p[1],0,MY,.13,.09);
 y+=.03*P.smile*G(a,p[1],.36,-.16,.13,.12);
 const b=x<0?P.browL:P.browR;y+=b*.075*G(a,p[1],.3,.32,.2,.1);
 y-=P.knit*.05*G(a,p[1],.13,.29,.09,.07);x-=s*P.knit*.03*G(a,p[1],.13,.29,.07,.07);
 return[x,y,z]}
const EX=.268,EY=.1,EW=.142;
function lids(t,P,left){const bl=left?P.blinkL:P.blinkR,o=1-bl,n=Math.max(0,1-t*t);
 const low=-.04*Math.pow(n,.8)+P.squint*.014*n+.014*t, up=mix(low,.074*Math.pow(n,.62)*(1-.25*P.squint)+.014*t+.006*(1-t)*n,o);return[low,up]} // t: -1 inner, 1 outer
function insideEye(x,y,P){const a=Math.abs(x),t=(a-EX)/EW;if(t<=-1||t>=1)return false;const[l,u]=lids(t,P,x<0);return y-EY>l&&y-EY<u}
// Still points of the surface: [x,y,z, brightness-kind, extra]
const face=[],bust=[],feature=[],hair=[],dust=[];
const rows=94;for(let r=0;r<rows;r++){const y=mix(-1.02,1.12,(r+.5)/rows),w=W(y);const n=Math.max(4,Math.round(w*150));
 for(let i=0;i<=n;i++){const th=mix(-1.45,1.45,i/n),x=w*Math.sin(th)*1.006;face.push([x,y,headZ(x,y),rnd()])}}
for(let r=0;r<56;r++){const y=mix(-2.12,-.78,r/55),w=BW(y),n=Math.round(w*105);for(let i=0;i<=n;i++){const th=mix(-1.5,1.5,i/n),x=w*Math.sin(th);
 let z=BD(y)*Math.cos(th)-.12;bust.push([x,y,z,rnd()])}}
// Hair: long on one side, cropped close on the other.
const bez=(p,t)=>{const u=1-t;return[0,1,2].map(i=>u*u*u*p[0][i]+3*u*u*t*p[1][i]+3*u*t*t*p[2][i]+t*t*t*p[3][i])};
for(let s=0;s<250;s++){const q=rnd(),d=rnd(),o=rnd()-.5; // q front..back, d inner..outer
 const root=[-.27-.03*q+.03*o,.8+.32*Math.pow(q,.6)+.02*o,.62-.85*q],out=.01+.17*d;
 const A=[root,[.0+.1*o,1.02+.26*q+out*.8,.76-.95*q],[.5+out*.9,.98+.14*q+out*.5,.6-.85*q],[.63+out,.3+.1*o,.38-.72*q]];
 const len=mix(-.78,-1.5,Math.pow(rnd(),.8)),B=[A[3],[.69+out*1.1,-.1,.27-.7*q],[.6+out*1.5+.1*o,-.6,.3-.55*q],[.46+out*1.6+.24*o,len,.36-.5*q]];
 const st=[];for(let i=0;i<34;i++)st.push(bez(A,i/33));for(let i=1;i<44;i++)st.push(bez(B,i/43));
 const br=.35+.65*rnd()*rnd()+(d>.9?.35:0);st.forEach((p,i)=>hair.push([p[0],p[1],p[2],br*ss(0,9,i)*(i<st.length-14?1:(st.length-i)/14),i/st.length,s]))}
// the same hair where it lies on the skull, from the parting to the long side
for(let s=0;s<120;s++){const k=(s+rnd()*.8)/120,br=.35+.6*rnd()*rnd();let on=[];for(let i=0;i<64;i++){const u=i/63,x=mix(-.3+.06*k,.63,u);
 let top=1.13;while(top>.2&&W(top)<Math.abs(x)+.015)top-=.015;const line=mix(.77,.74,u)-.62*ss(.45,1,u)*u*u,y=mix(Math.min(line,top),top,Math.pow(k,.8));
 hair.push([x,y,headZ(x,y)+.035,br*ss(0,.34,u+.1*rnd())*(1-.55*ss(.8,1,u)),u*.45,s])}}
// loose strands across the forehead
for(let s=0;s<9;s++){const o=s/9,A=[[-.28+.02*s,1.0,.5],[.02+.03*s,1.08,.72],[.42+.02*s,.92,.72],[.5+.022*s,.42,.62-.02*s]],B=[A[3],[.54+.024*s,.1,.56],[.5+.03*s,-.2,.55],[.42+.05*s,-.5-.05*s,.56]];
 for(let i=6;i<60;i++){const p=i<30?bez(A,i/30):bez(B,(i-30)/29);hair.push([...p,.75*(1-Math.max(0,i-46)/14),i/60,200+s])}}
for(let i=0;i<260;i++)dust.push([rnd(),rnd(),rnd(),rnd()]);
const rest=()=>({jaw:0,round:0,smile:.3,frown:0,browL:0,browR:0,knit:0,blinkL:0,blinkR:0,squint:0,gx:0,gy:0,yaw:0,pitch:0});
const MOODS={calm:{},idea:{browR:1,browL:.15,smile:.4,yaw:.13,gy:.15},warn:{knit:.6,browL:.05,browR:.05,frown:.35,smile:.05,squint:.1,pitch:.03},pleased:{smile:1.1,browL:.35,browR:.35,squint:.65}};
function mouthFor(ch){ch=ch.toLowerCase();if('mbp'.includes(ch))return[0,.1];if('a'.includes(ch))return[.85,0];if('ei'.includes(ch))return[.5,-.35];if('o'.includes(ch))return[.65,.85];if('uw'.includes(ch))return[.3,1];if('fv'.includes(ch))return[.1,0];if('.,!?'.includes(ch))return[0,0];if(ch===' ')return[.12,.1];return[.28,.1]}
const RATE=15; // letters a second
class Holo{
 constructor(canvas,color){this.c=canvas;const g=this.g=canvas.getContext('webgl',{antialias:false,alpha:false,preserveDrawingBuffer:true});this.color=color;this.P=rest();this.mood='calm';this.line='';this.t0=0;this.t=0;this.lastBlink=0;this.nextBlink=2.2;this.mix=1;this.zoom=1;
  const sh=(t,s)=>{const o=g.createShader(t);g.shaderSource(o,s);g.compileShader(o);if(!g.getShaderParameter(o,g.COMPILE_STATUS))throw g.getShaderInfoLog(o);return o};
  const p=this.p=g.createProgram();g.attachShader(p,sh(g.VERTEX_SHADER,'attribute vec4 a;uniform float k,big;varying float b;void main(){gl_Position=vec4(a.xy,0.,1.);b=a.z;gl_PointSize=max(1.,a.w*k*big);}'));
  g.attachShader(p,sh(g.FRAGMENT_SHADER,'precision mediump float;varying float b;uniform vec3 c;uniform float halo,gain;void main(){float d=length(gl_PointCoord-.5)*2.;float f=halo>.5?exp(-d*d*4.)*.085*smoothstep(1.,.6,d):smoothstep(1.,.35,d);vec3 h=mix(c,vec3(1.),clamp((b-.62)*.8,0.,.8));gl_FragColor=vec4(h*b*f*gain,1.);}'));
  g.linkProgram(p);g.useProgram(p);this.buf=g.createBuffer();g.bindBuffer(g.ARRAY_BUFFER,this.buf);const l=g.getAttribLocation(p,'a');g.enableVertexAttribArray(l);g.vertexAttribPointer(l,4,g.FLOAT,false,0,0);
  this.u={};for(const n of['k','big','c','halo','gain'])this.u[n]=g.getUniformLocation(p,n);this.out=new Float32Array(4*60000)}
 say(text,mood){this.line=text;this.t0=this.t;if(mood)this.mood=mood}
 said(){return clamp(Math.floor((this.t-this.t0-.25)*RATE),0,this.line.length)}
 pose(dt){const P=this.P,t=this.t,T=Object.assign(rest(),MOODS[this.mood]);
  const at=(t-this.t0-.25)*RATE,talking=at>=0&&at<this.line.length;let j=0,r=0;
  if(talking){const m=mouthFor(this.line[Math.floor(at)]);j=m[0];r=m[1]}
  T.jaw=j*.8;T.round=Math.max(0,r);T.smile+=Math.max(0,-r)*.5;if(talking)T.smile*=.75;
  T.yaw+=.1*Math.sin(t*.55)+(talking?.03*Math.sin(t*2.7):0);T.pitch+=.025*Math.sin(t*.8+1)+(talking?.03*Math.sin(t*3.9):0);
  if(talking){T.browL+=.18*Math.max(0,Math.sin(t*2.1));T.browR+=.18*Math.max(0,Math.sin(t*2.1))}
  const g=Math.floor(t/1.7);T.gx+=(Math.abs(Math.sin(g*12.9))>.72?.6*Math.sin(g*78.2):0)-T.yaw*1.2;
  for(const k in T){const sp=k==='jaw'||k==='round'?20:k==='gx'||k==='gy'?26:k.startsWith('blink')?60:7;P[k]+=(T[k]-P[k])*(1-Math.exp(-sp*dt))}
  if(t>this.nextBlink){this.lastBlink=t;this.nextBlink=t+2.1+2.6*Math.abs(Math.sin(t*9.1))}
  const b=t-this.lastBlink,bl=this.lastBlink&&b<.2?Math.sin(b/.2*Math.PI):0;P.blinkL=P.blinkR=clamp(bl*1.15,0,1)}
 draw(){const o=this.out,P=this.P,t=this.t,c=this.c,asp=c.width/c.height;let n=0;
  const cy=Math.cos(P.yaw),sy=Math.sin(P.yaw),cp=Math.cos(P.pitch),sp=Math.sin(P.pitch);const F=this.zoom*(this.fit||.6),OY=this.oy===undefined?.44:this.oy;
  const gl=Math.floor(t*11),glitch=Math.sin(gl*91.7)>.93,gy0=-1+2*Math.abs(Math.sin(gl*3.3)),self=this;
  const put=(x,y,z,b,s)=>{if(b<.015||n>=59990)return;const k=6/(6-z);let X=x*k*F,Y=(round(y)*k+OY)*F;
   if(glitch&&Math.abs(y-gy0)<.07)X+=.05*Math.sin(gl*17);
   const sweep=((y*.5-t*.22)%1+1)%1;b*=.86+.14*Math.sin(y*46-t*5)+.35*Math.exp(-sweep*sweep*180);
   if(y<-1.35){const q=ss(-1.35,-2.1,y);b*=1-q}
   const i=n++*4;o[i]=X/asp;o[i+1]=Y;o[i+2]=b;o[i+3]=s*k};
  const turn=(x,y,z,k)=>{const Z=z+.1;let X=x*cy*1+Z*sy,Q=Z*cy-x*sy;X=mix(x,X,k);Q=mix(Z,Q,k);const Y0=y+.5;let Y=Y0*cp-Q*sp*1,Z2=Q*cp+Y0*sp;return[X,mix(y,Y-.5,k),mix(z,Z2-.1,k)]};
  // face
  const e=.012;for(const f of face){const[x,y,z,r]=f;if(insideEye(x,y,P))continue;
   const zx=(headZ(x+e,y)-headZ(x-e,y))/(2*e),zy=(headZ(x,y+e)-headZ(x,y-e))/(2*e),il=1/Math.hypot(zx,zy,1);let nx=-zx*il,ny=-zy*il,nz=il;
   const vx=nx*cy+nz*sy,vz=nz*cy-nx*sy;if(vz<.04)continue;
   const rim=Math.pow(1-vz,2.2),key=Math.max(0,nx*-.45+ny*.42+nz*.62);
   let b=.085+1.2*Math.pow(key,2.9)+1.0*rim*(1-.6*ss(.5,1.0,y));
   const a=Math.abs(x);
   const lip=y<MY?ss(-.625,-.6,y)*(a<MC*Math.sqrt(clamp((y+.63)/.11,0,1))?1:0):(a<MC*(1-Math.pow(clamp((y-MY)/.072,0,1),1.4))&&y<-.45?1:0);if(lip)b+=.26;
   b-=.12*G(a,y,.07,-.262,.03,.018);
   const line=.72+.022*Math.cos(x*20)-.55*Math.pow(clamp((a-.4)/.25,0,1),1.5); // hairline
   if(y>line){if(x<-.12-.25*ss(.9,1.1,y))b=(.2+.55*rim)*(((r*7|0)%2)?1:.25);else b*=.15}
   if(x>.5&&y>-.4)b*=.45;
   const p=deform([x,y,z],P),q=turn(p[0],p[1],p[2],1);put(q[0],q[1],q[2],Math.max(0,b)*(.8+.3*r),2.5)}
  const jaw=x=>{let lo=-1.02;for(let y=-1.02;y<0;y+=.02)if(W(y)>=Math.abs(x)){lo=y;break}return lo};
  // neck and jacket
  const jx=P.yaw*.5;for(const f of bust){const[x,y,z,r]=f;const a=Math.abs(x),nk=BW(y);if(a<.62&&y>-1.2&&y>jaw(clamp(x-jx,-.62,.62))-P.jaw*.19-.03)continue;
   const q=x/nk,rim=Math.pow(Math.abs(q),5);let b=y>-1.36?.07+.4*rim+.1*ss(-1.0,-1.35,y):.07+.33*rim+.12*Math.max(0,-q);
   const v=-1.36-.95*a;if(y<-1.36&&y<v+.0&&a<.5)b*=.45;
   const p=turn(x,y,z,ss(-1.6,-.9,y)*.7);put(p[0],p[1],p[2],b*(.75+.4*r)*1.5,2.3)}
  const L=(pts,b,s,k=1)=>{for(const p of pts){const q=turn(p[0],p[1],p[2]+.012,k);put(q[0],q[1],q[2],p[3]===undefined?b:b*p[3],s)}};
  const surf=(x,y,w)=>{const d=deform([x,y,headZ(x,y)],P);if(w!==undefined)d.push(w);return d};
  // raised collar and the jacket's edge
  for(const s of[-1,1])for(let i=0;i<=70;i++){const u=i/70,x=s*mix(.335,.02,Math.pow(u,.9)),y=mix(-1.13,-1.4,u*u*.6+u*.4);put(...turn(x,y,.28,.2),.8,2.3);const x2=s*mix(.35,.5,Math.sin(u*Math.PI*.5));put(...turn(s*mix(.335,.62,u*u),mix(-1.13,-1.5,u),mix(.28,.12,u),.2),.4,1.9)}
  for(let i=0;i<60;i++){const u=i/59;put(...turn(.02+.12*ss(0,.35,u),mix(-1.4,-2.05,u),.4,.1),.6*(1-u),2.1)}
  // jaw line, so the face always has an outline
  for(let i=0;i<=190;i++){const y=mix(-1.025,.35,Math.abs(i/95-1)**1.35),s=i<95?-1:1,w=W(y)*(y<-1.02?i/95-1:1);const x=s*Math.abs(W(y))*.985;L([deform([x,y,headZ(x,y)*1],P)],s>0&&y>-.45?.2:.62*(1-.5*ss(-.2,.35,y)),2.1)}
  // eyes
  for(const s of[-1,1]){const left=s<0,cx=s*EX;const up=[],lo=[],cr=[];
   const zed=(x,y)=>headZ(x,EY+(y-EY)*.6)+.012;
   for(let i=0;i<=64;i++){const k=i/32-1,[l,u]=lids(k,P,left),x=cx+s*k*EW;up.push([x,EY+u,zed(x,EY+u),.65+.45*ss(-1,.7,k)]);lo.push([x,EY+l,zed(x,EY+l),.5+.3*ss(-.4,1,k)]);
    if(i>4)cr.push([x+s*.01,EY+mix(u,.08*Math.pow(Math.max(0,1-k*k*.9),.6)+.02*k,.75)+.024,zed(x,EY+.09)-.01,.6])}
   L(up,1.05,3.3);L(up.map(p=>[p[0],p[1]+.007,p[2],p[3]]),.75,2.6);L(lo,.6,2);L(cr,.42,1.8);
   for(let i=0;i<12;i++){const u=i/11,[,y]=lids(1,P,left);L([[cx+s*(EW+u*.038),EY+y+u*.024*(1-P.blinkL),zed(cx+s*EW,EY)-u*.01]],.9*(1-u*.6),2.8)}
   const R=.07,ix=cx+P.gx*.034,iy=EY+.02+P.gy*.03,iris=(x,y,b,z)=>{const k=(x-cx)*s/EW;if(Math.abs(k)>=1)return;const[l,u]=lids(k,P,left);if(y-EY>l+.002&&y-EY<u-.002)L([[x,y,zed(cx,EY)+.01]],b,z)};
   for(let i=0;i<88;i++){const a=i/88*6.283;iris(ix+R*Math.cos(a),iy+R*Math.sin(a),.95,2.4);if(i%2)iris(ix+R*.42*Math.cos(a),iy+R*.42*Math.sin(a),1.05,2.2);
    if(i%4===0)for(let q=0;q<4;q++)iris(ix+R*(.55+.1*q)*Math.cos(a+t*.25*s),iy+R*(.55+.1*q)*Math.sin(a+t*.25*s),.55,1.8)}
   for(let i=0;i<10;i++)iris(ix-.018+.004*(i%4),iy+.022+.004*(i/4|0),1.5,2.6);
   for(let i=0;i<120;i++){const k=(i*.618%1)*2-1,v=(i*.383)%1,[l,u]=lids(k,P,left);iris(cx+s*k*EW,EY+mix(l,u,v),.16,1.8)}
   // brow
   for(let h=0;h<5;h++)for(let i=0;i<54;i++){const u=i/53,x=s*mix(.115,.445,u),y=.258+.07*Math.sin(Math.pow(u,.8)*2.5)-.045*u*u+(h-2)*.0085*(1-u*.8);L([surf(x,y)],(.95-.35*u)*(h===2?1:.7),2.2)}}
  // nose
  for(const s of[-1,1]){for(let i=0;i<26;i++){const a=mix(-.5,2.5,i/25);L([surf(s*(.082+.034*Math.cos(a)),-.238+.036*Math.sin(a))],.2*Math.sin(i/25*3.14)+.03,1.8)}
   for(let i=0;i<18;i++){const u=i/17;L([surf(s*mix(.022,.078,u),-.268+.012*Math.sin(u*3.14))],.55*Math.sin(u*3.14)+.1,2.1)}}
  for(let i=0;i<70;i++){const u=i/69;L([surf(mix(.075,.045,Math.sin(u*2.6))+.03*ss(.8,1,u),mix(.2,-.2,u))],.42*Math.sin(u*3.14)**.7,1.9)}
  // lips
  const up=[],mu=[],ml=[],lo=[];for(let i=0;i<=110;i++){const k=i/55-1,x=k*MC*1.05,n=Math.max(0,1-k*k);
   up.push(surf(x,MY+.002+.07*Math.pow(n,.85)-.016*Math.exp(-k*k*70),.9));mu.push(surf(x,MY+.003,1));ml.push(surf(x,MY-.003,1));lo.push(surf(x,MY-.004-.1*Math.pow(n,.72),.55+.4*n))}
  L(up,.85,2.5);L(mu,1,2.5);L(ml,.95,2.5);L(lo,.8,2.4);
  if(P.jaw>.12)for(let i=0;i<=60;i++){const k=i/30-1,x=k*MC*.72;const op=P.jaw*.19*Math.pow(Math.max(0,1-k*k),.6);if(op>.035){L([[x,MY-.02,headZ(x,MY)-.05]],.5*(1-k*k)*(i%6?1:.3),2.2);L([[x,MY-.012,headZ(x,MY)-.05]],.4*(1-k*k)*(i%6?1:.3),2.2)}}
  // hair
  for(const h of hair){const[x,y,z,b,u,s]=h;const w=u*u*.03*Math.sin(t*1.1+s*.37+y*2);const p=turn(x+w,y,z,mix(1,.55,ss(-.3,-1.2,y)));const q=.5+.5*Math.sin(u*9+s*.9);put(p[0],p[1],p[2],b*(.3+.5*q)*1.15,2.1)}
  // light falling past and dots breaking away from the shoulders
  dust.forEach((d,i)=>{if(i<70){const x=(d[0]*2-1)*1.5,y=1.3-((d[1]+t*(.05+.1*d[2]))%1)*3.4;for(let k=0;k<7;k++)put(x,y+k*.035,-.4,.34*d[3]*(1-k/7),1.8)}
   else{const u=(d[1]+t*(.03+.08*d[2]))%1,x=(d[0]*2-1)*1.45;const i2=n;put(x+.25*u*Math.sign(x)*d[3],-1.34-.65*d[2]*Math.min(1,1.2-Math.abs(x)*.2)+u*.35,.1,.7*(1-u)*d[3],2.3)}});
  const g=this.g;g.viewport(0,0,c.width,c.height);g.clearColor(.027,.022,.032,1);g.clear(g.COLOR_BUFFER_BIT);g.enable(g.BLEND);g.blendFunc(g.ONE,g.ONE);
  g.bufferData(g.ARRAY_BUFFER,o.subarray(0,n*4),g.DYNAMIC_DRAW);g.uniform3fv(this.u.c,this.color);const K=c.height*F/.6/1000;g.uniform1f(this.u.k,K);g.uniform1f(this.u.gain,(this.boost||1)*Math.min(1.25,Math.pow(K,.75)));
  g.uniform1f(this.u.halo,1);g.uniform1f(this.u.big,7);g.drawArrays(g.POINTS,0,n);g.uniform1f(this.u.halo,0);g.uniform1f(this.u.big,1);g.drawArrays(g.POINTS,0,n);this.count=n}
 step(dt){this.t+=dt;this.pose(dt);this.draw()}
}
