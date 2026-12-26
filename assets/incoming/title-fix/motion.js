// Title motion: the painting itself moves (nearest neighbour, whole dots). Same numbers can go to TitleStage.swift.
const W=1344,H=618,TOP=84;
const LAMPS=[[224,152,1],[601,187,1],[161,287,.8],[520,290,.8],[1211,102,.9],[1095,137,.5],[1311,296,.8],[960,442,.8]];      // the last one is the innkeeper's
const CANDLES=[[710,268],[728,270],[744,277],[853,262],[932,414],[118,527],[1207,558]];
// guests: left, right, top, chest row, speed, phase. Everything above the chest row rises one dot
const BREATH=[[469,604,400,512,2.6,0],[646,754,394,494,1.7,1.6],[850,926,418,508,1.8,3.1],[947,1041,316,402,1.6,4.4],[996,1086,415,507,1.7,.8],[980,1046,108,162,1.4,2.2],[172,281,504,602,1.65,5.2]];
const f=v=>Number(v).toFixed(3);
const frag=()=>`precision highp float; uniform sampler2D room,folk; uniform float t,flick; varying vec2 v;
float h1(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n1(float x,float s){float i=floor(x),k=fract(x);k=k*k*(3.-2.*k);return mix(h1(vec2(i,s)),h1(vec2(i+1.,s)),k);}
vec3 at(vec2 q){return texture2D(room,(floor(q)+.5)/vec2(1344.,756.)).rgb;}
void main(){ vec2 p=floor(vec2(v.x*1344.,(1.-v.y)*618.+${f(TOP)}))+.5,q=p; float tk=floor(t*12.)/12.;
 // the hearth fire
 if(p.x>772.&&p.x<852.&&p.y>436.&&p.y<484.){float y=p.y-436.;float h=clamp(y/6.,0.,1.)*clamp((48.-y)/14.,0.,1.)*clamp((p.x-772.)/6.,0.,1.)*clamp((852.-p.x)/6.,0.,1.);
  q=vec2(p.x-(sin(y*.32+tk*9.)*2.8+sin(y*.17+tk*5.3)*2.2)*h,p.y+(sin(p.x*.21+tk*8.)*2.4+sin(y*.25+tk*11.)*1.6)*h);}
${CANDLES.map((c,i)=>` if(abs(p.x-${f(c[0])})<8.&&p.y>${f(c[1]-14)}&&p.y<${f(c[1]+4)}){float r=p.y-${f(c[1]-14)};q.x=p.x-(sin(tk*5.+${f(i*3)})+.6*sin(tk*8.3+${f(i)}))*1.5*clamp((16.-r)/12.,0.,1.);}`).join('\n')}
 vec3 c=at(q);
 // painted stars twinkle one by one
 if(p.x>343.&&p.x<419.&&p.y>204.&&p.y<350.){float l=dot(c,vec3(.3,.5,.2));if(l>.52&&c.b>c.r*.95){float id=h1(floor(p/9.));float k=.5+.5*sin(t*(1.1+id*2.2)+id*40.);c=mix(c*.42,min(c*1.25,1.),k);}
  else if(c.b>c.r){c*=1.+.10*sin(t*.55+p.x*.05+p.y*.035);} }
 // guests breathe in front of a wall that stays still
 vec2 g=p; ${BREATH.map(b=>`if(p.x>${f(b[0])}&&p.x<${f(b[1])}&&p.y>${f(b[2]-2)}&&p.y<${f(b[3])}&&sin(t*${f(b[4])}+${f(b[5])})>.15)g.y=p.y+1.;`).join('\n ')}
 vec4 m=texture2D(folk,(floor(g)+.5)/vec2(1344.,756.)); if(m.a>.5)c=m.rgb;
 // light: every flame brightens what the painter already lit around it
 float a=0.; vec2 d;
${LAMPS.map((l,i)=>` d=(p-vec2(${f(l[0])},${f(l[1])}))/${f(90*l[2])};a+=(n1(t*2.3+${f(i*9)},${f(i)})-.35)*.34*max(0.,1.-dot(d,d));`).join('\n')}
${CANDLES.map((l,i)=>` d=(p-vec2(${f(l[0])},${f(l[1])}))/46.;a+=(n1(t*5.+${f(i*7)},${f(i+20)})-.4)*.4*max(0.,1.-dot(d,d));`).join('\n')}
 d=(p-vec2(811.,480.))/vec2(300.,170.); float w=max(0.,1.-dot(d,d)); a+=(flick-.5)*.42*w*w;
 a=floor(a*48.+.5)/48.; c*=vec3(1.+a*1.05,1.+a*.85,1.+a*.5);
 gl_FragColor=vec4(c,1.);}`;
const src=document.createElement('canvas');src.width=W;src.height=H;const x2=src.getContext('2d');
const glc=document.createElement('canvas');glc.width=W;glc.height=H;const gl=glc.getContext('webgl',{preserveDrawingBuffer:true,antialias:false});
let U,ready=false,fxOn=true,moveOn=true;
function sh(ty,s){const o=gl.createShader(ty);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(o));return o;}
const load=u=>new Promise(k=>{const i=new Image();i.onload=()=>k(i);i.src=u;});
async function start(){const im=await Promise.all([load(ROOM),load(CAST)]);const p=gl.createProgram();gl.attachShader(p,sh(gl.VERTEX_SHADER,'attribute vec2 a;varying vec2 v;void main(){v=a*.5+.5;gl_Position=vec4(a,0.,1.);}'));gl.attachShader(p,sh(gl.FRAGMENT_SHADER,frag()));gl.linkProgram(p);gl.useProgram(p);
 gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.bindAttribLocation(p,0,'a');gl.vertexAttribPointer(gl.getAttribLocation(p,'a'),2,gl.FLOAT,false,0,0);
 im.forEach((m,i)=>{gl.activeTexture(gl.TEXTURE0+i);gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,m);for(const [a,b] of [['WRAP_S','CLAMP_TO_EDGE'],['WRAP_T','CLAMP_TO_EDGE'],['MIN_FILTER','NEAREST'],['MAG_FILTER','NEAREST']])gl.texParameteri(gl.TEXTURE_2D,gl['TEXTURE_'+a],gl[b]);});
 U=n=>gl.getUniformLocation(p,n);gl.uniform1i(U('room'),0);gl.uniform1i(U("folk"),1);ready=true;}
const rnd=(a,b=0)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s);};
const dot=(x,y,s,c,a)=>{if(a<=.02)return;x2.globalAlpha=Math.min(1,a);x2.fillStyle=c;x2.fillRect(Math.round(x/2)*2,Math.round((y-TOP)/2)*2,s,s);};
const NOTE=['..##.','..#.#','..#..','..#..','###..','###..'],NOTE2=['.####','.#..#','.#..#','.#..#','##.##','##.##'];
function particles(t){
 for(let i=0;i<14;i++){const L=2.2+rnd(i)*1.6,k=(t/L+rnd(i,3))%1,n=Math.floor(t/L+rnd(i,3));const x=790+rnd(i,n)*44+Math.sin(t*2+i)*5*k,y=474-k*(46+rnd(i,n+9)*44);dot(x,y,k<.5?3:2,k<.35?'#ffe08a':k<.7?'#ff9a38':'#d8541c',(1-k)*1.1);}
 for(let i=0;i<4;i++){const L=4.4,q=t/L+i/4,k=q%1,n=Math.floor(q);const x=584+k*46+Math.sin(k*9+i*2)*9,y=462-k*104,a=Math.min(1,k*7)*(1-k)*1.3,g=(i+n)%2?NOTE:NOTE2;for(const [o,c] of [[2,'#2a120e'],[0,'#ffe08a']])g.forEach((r,j)=>[...r].forEach((ch,m)=>{if(ch==='#')dot(x+m*2+o,y+j*2+o,2,c,a);}));}
 const steam=(cx,cy,n,h,a0)=>{for(let i=0;i<n;i++){const L=3+rnd(i,7),k=(t/L+i/n)%1;dot(cx+Math.sin(k*6+i*1.7+t*.4)*4+(rnd(i,2)-.5)*8,cy-k*h,2,'#f0e2cc',Math.sin(k*3.14)*a0);}};
 steam(874,503,9,34,.5);steam(243,598,5,22,.42);steam(1020,503,5,20,.42);
 for(let i=0;i<16;i++){const k=(t*(.02+rnd(i)*.02)+rnd(i,5))%1;dot(372+rnd(i,1)*150+k*40,520+rnd(i,2)*130-k*46,2,'#a8c8ff',Math.sin(k*3.14)*(.18+.22*Math.max(0,Math.sin(t*1.3+i))));}
 const fall=(t%9)/.8;if(fall<1){x2.save();x2.beginPath();[[349,204],[374,216],[395,233],[411,259],[418,287],[419,330],[349,330]].forEach((p,i)=>x2[i?'lineTo':'moveTo'](p[0],p[1]-TOP));x2.clip();for(let j=0;j<9;j++)dot(420-fall*70+j*3,214+fall*56-j*2.4,2,'#eaf4ff',Math.sin(fall*3.14)*(1-j/9));x2.restore();}
 x2.globalAlpha=1;}
let clock=20,last=0;
function draw(now){requestAnimationFrame(draw);if(!ready||now-last<32)return;const dt=Math.min(.1,(now-last)/1000);last=now;if(moveOn)clock+=dt;const t=clock,nz=(x,s)=>{const i=Math.floor(x),k=x-i,u=k*k*(3-2*k);return rnd(i,s)*(1-u)+rnd(i+1,s)*u;};
 gl.uniform1f(U('t'),t);gl.uniform1f(U('flick'),nz(t*6,1)*.7+nz(t*2.2,2)*.3);gl.viewport(0,0,W,H);gl.drawArrays(gl.TRIANGLES,0,3);x2.drawImage(glc,0,0);if(fxOn)particles(t);
 document.querySelectorAll('canvas.pic').forEach(c=>{const r=c.getBoundingClientRect();if(r.bottom<0||r.top>innerHeight)return;c.getContext('2d').drawImage(src,0,0);});}
