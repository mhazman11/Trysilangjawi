// Watak cibi 2D dan latar digital, dilukis terus pada kanvas.
const DK='#1B2440';
const CIBI=[
 {n:'Adam',   kulit:'#E8B48A',rambut:'#2A1F1C',gaya:'songkok',baju:'#22A06B',baju2:'#FFD25E',seluar:'#22A06B',kasut:'#2B2F45',latar:'#1F7A5A'},
 {n:'Danial', kulit:'#F2C49B',rambut:'#4A2C1D',gaya:'topi',baju:'#3B82F6',baju2:'#FFFFFF',seluar:'#39456B',kasut:'#EF4444',latar:'#2C5FC4'},
 {n:'Kavin',  kulit:'#9A6240',rambut:'#1D1716',gaya:'kerinting',baju:'#F97316',baju2:'#FFFFFF',seluar:'#23305E',kasut:'#F8FAFC',latar:'#B8541A'},
 {n:'Wei Jie',kulit:'#FAD7B5',rambut:'#20242F',gaya:'cacak',baju:'#FACC15',baju2:'#1B2440',seluar:'#5B6B8C',kasut:'#0EA5B7',latar:'#A5820F'},
 {n:'Irfan',  kulit:'#C98B5E',rambut:'#2B1D18',gaya:'fon',baju:'#8B5CF6',baju2:'#5EF0E0',seluar:'#2A2F4A',kasut:'#5EF0E0',latar:'#6D45C9'},
 {n:'Aisyah', pr:1,kulit:'#F2C49B',gaya:'tudung',tudung:'#14B8A6',tudung2:'#0D8F82',baju:'#FFF4DC',baju2:'#14B8A6',seluar:'#3D6F8E',kasut:'#8B5A3C',latar:'#0F8377'},
 {n:'Hana',   pr:1,kulit:'#DDA277',gaya:'tudung',tudung:'#F472B6',tudung2:'#D14C93',baju:'#4F5FD0',baju2:'#FFD25E',seluar:'#2F3878',kasut:'#F9A8D4',latar:'#B83F80'},
 {n:'Mei Ling',pr:1,kulit:'#FBDDBF',rambut:'#25202B',gaya:'sanggul',baju:'#EF4444',baju2:'#FFD25E',seluar:'#FFF1E0',kasut:'#EF4444',latar:'#B93232'},
 {n:'Priya',  pr:1,kulit:'#A86C46',rambut:'#1E1618',gaya:'tocang',baju:'#D946EF',baju2:'#FFD25E',seluar:'#7E22CE',kasut:'#FFD25E',latar:'#9A2CB0'},
 {n:'Sofia',  pr:1,kulit:'#F6CDA6',rambut:'#7A4426',gaya:'ekor',baju:'#A3E635',baju2:'#1B2440',seluar:'#3B82A8',kasut:'#FFFFFF',latar:'#5F8F17'}];
const P2=s=>new Path2D(s);
function isi(c,p,w,lw=4){if(typeof p=='string')p=P2(p);c.lineJoin='round';if(lw){c.lineWidth=lw*2;c.strokeStyle=DK;c.stroke(p)}c.fillStyle=w;c.fill(p)}
function elips(x,y,a,b,r=0){const p=new Path2D;p.ellipse(x,y,a,b,r,0,7);return p}
// Anggota bersendi: satu siku/lutut, garis luar disambung supaya nampak satu bentuk.
function anggota(c,x,y,a1,a2,l1,l2,tebal,w1,w2){const x1=x+Math.sin(a1)*l1,y1=y+Math.cos(a1)*l1,x2=x1+Math.sin(a2)*l2,y2=y1+Math.cos(a2)*l2;
 c.lineCap=c.lineJoin='round';const g=(q,w,t)=>{c.beginPath();q.forEach((k,i)=>i?c.lineTo(...k):c.moveTo(...k));c.strokeStyle=w;c.lineWidth=t;c.stroke()};
 g([[x,y],[x1,y1],[x2,y2]],DK,tebal+8);g([[x1,y1],[x2,y2]],w2,tebal);g([[x,y],[x1,y1]],w1,tebal);return[x2,y2]}
// o: x,y kaki; s skala; ph fasa langkah; a kekuatan jalan 0..1; t masa; arah -1..1; lambai 0..1; lompat piksel
function lukisCibi(c,i,o){const w=CIBI[i],{x,y,s=1,ph=0,a=0,t=0,arah=1,lambai=0,lompat=0,bayang=1}=o,H=t+i*1.37;
 if(bayang){c.save();c.translate(x,y);c.scale(s,s);c.fillStyle='rgba(5,10,40,.38)';const k=1-Math.min(.4,lompat/120);c.beginPath();c.ellipse(0,0,40*k,10*k,0,0,7);c.fill();c.restore()}
 c.save();c.translate(x,y-lompat*s);let ar=Math.abs(arah)<.08?.08:arah;c.scale(s*ar,s);
 const S=Math.sin(ph),sudut=.62*a,turun=42*(1-Math.cos(sudut*S)),nafas=Math.sin(H*2.4)*1.4*(1-a),dy=turun;
 const kaki=(hx,f)=>{const an=Math.sin(f)*sudut,bk=Math.max(0,Math.cos(f))*.95*a,[fx,fy]=anggota(c,hx,-52+dy,an,an-bk,22,20,17,w.seluar,w.seluar);c.save();c.translate(fx,fy);c.rotate((bk-an)*.7);isi(c,'M-10 -5 L6 -5 C16 -4 19 2 18 8 L-10 8 C-13 4 -13 -1 -10 -5Z',w.kasut);c.restore()};
 const tangan=(sx,f,lm)=>{const an=-Math.sin(f)*.75*a,b=.3+.35*a,a1=an*(1-lm)+lm*1.75,a2=(an+b)*(1-lm)+lm*(2.45+Math.sin(t*10)*.4),[hx,hy]=anggota(c,sx,-103+dy-nafas*.6,a1,a2,18+lm*8,15+lm*7,13,w.baju,w.gaya=='topi'||w.gaya=='fon'||w.gaya=='tudung'||w.gaya=='songkok'?w.baju:w.kulit);isi(c,elips(hx,hy,8.5,8.5),w.kulit)};
 const ayun=Math.sin(ph-.6)*a*5+Math.sin(H*1.8)*1.5;
 // belakang badan: rambut panjang, tocang, hujung tudung
 c.save();c.translate(2,-160+dy-nafas);
 if(w.gaya=='tocang'){isi(c,'M-50 -4 C-56 34 -50 56 -36 60 L36 56 C50 40 54 20 50 0Z',w.rambut);for(let k=0;k<5;k++)isi(c,elips(-44-ayun*k*.55-k*2,34+k*15,10-k*.8,10,0),w.rambut);isi(c,elips(-54-ayun*2.4,107,6,5),w.baju2)}
 if(w.gaya=='ekor'){isi(c,`M-40 -30 C-84 -44 -98 ${-6+ayun} ${-84-ayun} ${34+ayun} C-72 24 -58 8 -42 -4Z`,w.rambut)}
 if(w.gaya=='tudung'){isi(c,`M-30 26 C-52 40 ${-66-ayun*1.5} ${58} ${-72-ayun*2.4} ${76+ayun} C-54 82 -36 80 -20 72Z`,w.tudung2)}
 c.restore();
 if(lambai<.05)tangan(20,ph+Math.PI,0);kaki(9,ph+Math.PI);kaki(-9,ph);
 // badan
 c.save();c.translate(0,dy-nafas*.5);const g=Math.sin(ph)*3*a;
 if(w.pr){isi(c,`M-19 -116 L19 -116 C27 -96 30 -70 ${36+g} -44 C16 -36 -16 -36 ${-36+g} -44 C-30 -70 -27 -96 -19 -116Z`,w.baju);c.strokeStyle=w.baju2;c.lineWidth=5;c.lineCap='butt';c.beginPath();c.moveTo(-33+g,-51);c.quadraticCurveTo(0,-41,33+g,-51);c.stroke()}
 else isi(c,'M-20 -116 L20 -116 C27 -100 28 -76 27 -50 C12 -44 -12 -44 -27 -50 C-28 -76 -27 -100 -20 -116Z',w.baju);
 c.fillStyle=c.strokeStyle=w.baju2;c.lineWidth=4;
 if(w.gaya=='songkok'){isi(c,'M-28 -74 L28 -74 L31 -42 C12 -36 -12 -36 -31 -42Z',w.baju2);c.strokeStyle='#C98A1B';c.lineWidth=2;for(const k of[-16,0,16]){c.beginPath();c.moveTo(k-6,-72);c.lineTo(k+4,-41);c.moveTo(k+6,-72);c.lineTo(k-4,-41);c.stroke()}}
 if(w.gaya=='topi'){c.beginPath();c.moveTo(4,-102);c.lineTo(4,-90);c.moveTo(16,-102);c.lineTo(16,-92);c.stroke();c.globalAlpha=.25;c.fillStyle=DK;c.fill(P2('M-14 -70 L20 -70 L24 -54 L-18 -54Z'));c.globalAlpha=1}
 if(w.gaya=='kerinting'){c.font="800 26px 'Baloo 2'";c.textAlign='center';if(arah<0){c.save();c.translate(6,0);c.scale(-1,1);c.fillText('7',0,-70);c.restore()}else c.fillText('7',6,-70)}
 if(w.gaya=='cacak'){for(const k of[-88,-74]){c.beginPath();c.moveTo(-27,k);c.lineTo(27,k);c.stroke()}}
 if(w.gaya=='fon'){c.shadowColor=w.baju2;c.shadowBlur=8;c.beginPath();c.moveTo(6,-110);c.lineTo(6,-49);c.stroke();c.beginPath();c.moveTo(-26,-72);c.lineTo(27,-72);c.stroke();c.shadowBlur=0}
 if(w.gaya=='sanggul'){c.beginPath();c.moveTo(-6,-104);c.quadraticCurveTo(10,-88,24,-90);c.stroke();c.fill(elips(8,-93,4,4))}
 if(w.gaya=='tocang'){c.beginPath();c.moveTo(-18,-112);c.quadraticCurveTo(14,-86,30,-54);c.lineWidth=8;c.stroke()}
 if(w.gaya=='ekor'){c.lineWidth=3;c.beginPath();c.moveTo(7,-110);c.lineTo(9,-46);c.stroke()}
 c.restore();
 // kepala
 c.save();c.translate(3,-160+dy-nafas);c.rotate(Math.sin(H*1.3)*.025+Math.sin(ph*2)*.018*a);
 const td=w.gaya=='tudung';
 if(td){isi(c,`M-38 28 C-46 58 -30 82 ${-2+g*.5} 86 C26 84 42 62 42 30Z`,w.tudung);isi(c,'M-53 8 C-58 -38 -30 -60 4 -60 C40 -60 60 -36 55 8 C53 34 40 48 22 54 C6 58 -8 57 -20 53 C-42 46 -52 30 -53 8Z',w.tudung);isi(c,elips(10,5,38,36),w.kulit,3)}
 else{isi(c,elips(-44,10,10,12),w.kulit);isi(c,elips(0,0,49,46),w.kulit);if(!w.pr||1){c.fillStyle='rgba(120,50,20,.25)';c.fill(elips(-45,10,4,6))}}
 // muka
 const kelip=(H%3.6)<.13,ex=td?[-2,30]:[-1,32];c.fillStyle='rgba(255,90,90,.32)';c.fill(elips(ex[0]-9,22,8,5));c.fill(elips(ex[1]+7,22,7,5));
 for(const q of ex){if(kelip){c.strokeStyle=DK;c.lineWidth=3.5;c.lineCap='round';c.beginPath();c.arc(q,6,7,.3,2.84);c.stroke()}else{c.fillStyle='#231A2B';c.fill(elips(q,7,7.5,10.5));c.fillStyle='#fff';c.fill(elips(q+2.5,3,3,3.8));c.fill(elips(q-2.5,11.5,1.6,2));}
  c.strokeStyle=w.rambut||'#3A2620';c.lineWidth=3.2;c.lineCap='round';c.beginPath();c.moveTo(q-7,-10);c.quadraticCurveTo(q,-14,q+7,-10);c.stroke();
  if(w.pr&&!kelip){c.lineWidth=2.6;c.strokeStyle='#231A2B';c.beginPath();c.moveTo(q-(q>10?-6:6),1);c.lineTo(q-(q>10?-11:11),-3);c.stroke()}}
 const mx=(ex[0]+ex[1])/2;if(lambai>.4||lompat>3){c.fillStyle='#8C2F39';c.beginPath();c.moveTo(mx-8,20);c.quadraticCurveTo(mx,23,mx+8,20);c.quadraticCurveTo(mx+6,33,mx,33);c.quadraticCurveTo(mx-6,33,mx-8,20);c.fill()}else{c.strokeStyle='#7A2E33';c.lineWidth=3;c.beginPath();c.moveTo(mx-6,22);c.quadraticCurveTo(mx,28,mx+6,22);c.stroke()}
 // rambut & aksesori
 const R=w.rambut,dasar='M-50 12 C-60 -34 -30 -60 4 -58 C40 -58 60 -32 50 2 C46 -12 40 -20 30 -27 C14 -16 -14 -13 -28 -20 C-33 -8 -38 0 -40 12Z';
 if(w.gaya=='songkok'){isi(c,'M-50 10 C-54 -8 -52 -20 -46 -26 L48 -26 C51 -16 51 -8 49 0 L42 -14 L-36 -14 L-40 12Z',R,3);isi(c,'M-50 -18 L-42 -62 C-18 -72 26 -72 46 -62 L52 -18 C24 -28 -22 -28 -50 -18Z','#23263A');c.strokeStyle='#4A5078';c.lineWidth=3;c.beginPath();c.moveTo(-40,-57);c.quadraticCurveTo(2,-66,44,-57);c.stroke()}
 if(w.gaya=='topi'){isi(c,dasar,R);isi(c,'M-52 -16 C-52 -50 -26 -66 2 -66 C32 -66 52 -48 52 -18 C22 -26 -24 -26 -52 -16Z','#EF4444');isi(c,'M18 -25 C42 -30 68 -24 78 -12 C60 -14 38 -12 20 -13Z','#C62F2F');c.fillStyle='#fff';c.fill(elips(6,-44,9,9))}
 if(w.gaya=='kerinting'){const p=new Path2D;[[-46,-4,12],[-46,-22,14],[-34,-38,15],[-16,-49,16],[6,-52,16],[27,-46,15],[42,-31,14],[48,-14,10],[-20,-26,13],[2,-30,13],[24,-28,12]].forEach(([a,b,r])=>{p.moveTo(a+r,b);p.arc(a,b,r,0,7)});isi(c,p,R)}
 if(w.gaya=='cacak'){isi(c,'M-50 12 C-56 -8 -54 -20 -50 -28 L-60 -40 L-42 -42 L-42 -62 L-22 -54 L-12 -74 L4 -58 L22 -74 L28 -55 L46 -60 L44 -42 L60 -34 L50 -22 C52 -12 51 -6 50 0 L42 -18 L30 -12 L20 -24 L6 -12 L-6 -24 L-20 -10 L-30 -20 L-40 12Z',R);c.strokeStyle='#E11D48';c.lineWidth=3.5;c.stroke(elips(-1,7,14,13));c.stroke(elips(32,7,13,13));c.beginPath();c.moveTo(13,6);c.lineTo(19,6);c.moveTo(-15,5);c.lineTo(-42,2);c.stroke()}
 if(w.gaya=='fon'){isi(c,'M-50 12 C-60 -36 -30 -62 6 -60 C44 -58 60 -32 50 2 C48 -14 44 -22 36 -28 C30 -10 4 -8 -10 -26 C-14 -12 -28 -8 -34 -12 C-38 -4 -40 4 -40 12Z',R);c.strokeStyle=DK;c.lineWidth=15;c.beginPath();c.arc(0,-4,57,3.35,5.6);c.stroke();c.strokeStyle='#E8ECFF';c.lineWidth=7;c.stroke();isi(c,elips(-50,10,13,18),'#E8ECFF');c.fillStyle=w.baju2;c.fill(elips(-50,10,7,11))}
 if(w.gaya=='sanggul'){isi(c,elips(-36,-52,18,17),R);isi(c,elips(40,-50,17,16),R);isi(c,'M-52 22 C-62 -34 -30 -60 4 -58 C42 -58 62 -32 52 18 C48 6 46 -4 44 -14 L-34 -14 C-38 0 -40 10 -42 24Z',R);c.strokeStyle='#EF4444';c.lineWidth=6;c.beginPath();c.arc(-27,-41,11,2.2,5.6);c.stroke();c.beginPath();c.arc(32,-41,10,3.8,7);c.stroke()}
 if(w.gaya=='tocang'){isi(c,'M-52 20 C-62 -36 -30 -60 4 -58 C42 -58 60 -34 51 14 C50 -8 38 -28 12 -38 C0 -22 -28 -12 -38 -8 C-42 2 -42 12 -44 22Z',R);c.fillStyle='#EF4444';c.fill(elips(17,-14,3.2,3.2));isi(c,elips(-40,-22,7,7),'#FFD25E',3)}
 if(w.gaya=='ekor'){isi(c,'M-51 16 C-60 -36 -30 -60 4 -58 C42 -58 60 -32 51 8 C49 -8 44 -18 36 -26 C20 -8 -14 -8 -34 -22 C-38 -8 -40 4 -42 16Z',R);isi(c,'M-40 -28 L-58 -42 L-56 -18Z','#F472B6',3);isi(c,'M-40 -28 L-30 -48 L-22 -32Z','#F472B6',3)}
 if(td){c.strokeStyle=w.tudung2;c.lineWidth=3;c.beginPath();c.moveTo(-40,-26);c.quadraticCurveTo(-46,10,-26,38);c.stroke();isi(c,elips(-22,60,6,6),'#FFD25E',2.5)}
 c.restore();
 tangan(-21,ph,0);if(lambai>=.05)tangan(20,ph+Math.PI,lambai);c.restore()}

// ---- latar digital ----
const rnd=n=>{const v=Math.sin(n*127.1)*43758.5453;return v-Math.floor(v)};
function lukisLatar(c,t){const g=c.createLinearGradient(0,0,0,310);g.addColorStop(0,'#141B52');g.addColorStop(.55,'#2650A8');g.addColorStop(1,'#5CD3E0');c.fillStyle=g;c.fillRect(0,0,960,312);
 for(let i=0;i<46;i++){const k=.35+.5*Math.abs(Math.sin(t*.8+i));c.fillStyle=`rgba(200,245,255,${k})`;const z=i%5?2:4;c.fillRect(Math.round(rnd(i)*960),Math.round(rnd(i+99)*180),z,z)}
 c.save();c.translate(480,262);c.strokeStyle='rgba(160,245,255,.28)';for(const[r,d,k]of[[150,[26,12],.10],[185,[4,10],-.06],[222,[70,18],.05]]){c.save();c.rotate(t*k);c.setLineDash(d);c.lineWidth=r==222?3:5;c.beginPath();c.arc(0,0,r,0,7);c.stroke();c.restore()}c.restore();
 const bgn=(x,w,h,warna,b,atap)=>{c.fillStyle=warna;c.fillRect(x,304-h,w,h);if(atap)atap(x,w,304-h);if(!b)return;for(let yy=0;yy<Math.floor((h-10)/11);yy++)for(let xx=0;xx<Math.floor((w-6)/9);xx++){const r=rnd(x+yy*7+xx*31);if(r>.52){c.fillStyle=r>.9&&Math.sin(t*1.4+r*90)>.2?'#FFD25E':'rgba(110,235,245,.75)';c.fillRect(x+6+xx*9,304-h+8+yy*11,4,5)}}};
 for(let i=0;i<24;i++)bgn(i*42-10,38,40+rnd(i+7)*88,'rgba(44,100,184,.75)',0);
 const menara=(x,w,y)=>{c.beginPath();c.moveTo(x,y);c.lineTo(x+w/2,y-46);c.lineTo(x+w,y);c.fill();c.fillRect(x+w/2-1.5,y-66,3,26)};
 [[10,46,84],[62,34,120],[102,52,66],[230,40,92],[276,30,62],[650,38,76],[694,50,112],[800,36,88],[842,54,132],[902,60,74]].forEach(q=>bgn(...q,'#1D3A86',1));
 bgn(166,24,138,'#1D3A86',1,menara);bgn(202,24,138,'#1D3A86',1,menara);c.fillStyle='#1D3A86';c.fillRect(188,222,16,6);
 c.fillRect(752,150,8,156);c.beginPath();c.ellipse(756,150,17,12,0,0,7);c.fill();c.fillRect(754.5,104,3,40); // menara
 c.beginPath();c.arc(588,266,28,Math.PI,0);c.fill();c.fillRect(552,264,72,40);c.fillRect(542,216,8,90);c.fillRect(626,216,8,90);for(const q of[546,630]){c.beginPath();c.arc(q,217,7,Math.PI,0);c.fill();c.fillRect(q-1,202,2,10)}c.fillRect(587,226,2,14);c.fillStyle='#7BE9F2';for(const q of[562,581,600]){c.beginPath();c.arc(q+6,284,6,Math.PI,0);c.fill();c.fillRect(q,284,12,12)} // masjid
 const f=c.createLinearGradient(0,304,0,540);f.addColorStop(0,'#2F7FC4');f.addColorStop(.25,'#22509F');f.addColorStop(1,'#16256B');c.fillStyle=f;c.fillRect(0,304,960,236);
 c.strokeStyle='rgba(120,235,250,.34)';c.lineWidth=1.5;for(let i=-16;i<=16;i++){c.beginPath();c.moveTo(480+i*34,304);c.lineTo(480+i*150,540);c.stroke()}for(let k=0;k<9;k++){const yy=304+236*Math.pow(k/9,1.7);c.beginPath();c.moveTo(0,yy);c.lineTo(960,yy);c.stroke()}
 c.fillStyle='#A8F6FF';c.fillRect(0,302,960,3);
 c.save();c.translate(480,420);c.scale(1,.3);for(const[r,k,l]of[[300,.55,5],[270,.25,14],[120,.5,5]]){c.strokeStyle=`rgba(110,245,235,${k*(.8+.2*Math.sin(t*2+r))})`;c.lineWidth=l;c.beginPath();c.arc(0,0,r,0,7);c.stroke()}c.restore();
 // pokok piksel
 const pokok=(x,y,z)=>{c.save();c.translate(x,y);c.scale(z,z);c.fillStyle='rgba(5,10,40,.35)';c.fillRect(-26,-3,52,7);c.fillStyle='#7A4B2A';c.fillRect(-6,-34,12,34);const h=['#19A974','#22C58B','#5BE8B0'];[[-30,-64,60,32,0],[-22,-84,44,24,1],[-12,-98,24,16,2],[-24,-60,12,10,1],[8,-52,14,10,1]].forEach(([a,b,w,q,k])=>{c.fillStyle=h[k];c.fillRect(a,b,w,q)});c.restore()};
 pokok(52,352,.9);pokok(912,356,.95);
 // jubin huruf terapung
 [['ا',70,120,30],['ب',270,122,26],['ج',420,128,34],['ڤ',560,66,28],['ڠ',690,116,30],['ي',900,150,28]].forEach(([h,x,y,z],i)=>{c.save();c.translate(x,y+Math.sin(t*1.1+i*1.7)*7);c.rotate(Math.sin(t*.7+i)*.1);c.shadowColor='#6EF5EB';c.shadowBlur=14;c.fillStyle='rgba(40,120,200,.6)';c.strokeStyle='#8EF6F0';c.lineWidth=2.5;c.beginPath();c.roundRect(-z/2-6,-z/2-6,z+12,z+12,8);c.fill();c.stroke();c.shadowBlur=0;c.fillStyle='#fff';c.font=`700 ${z*.85}px 'Noto Naskh Arabic'`;c.textAlign='center';c.textBaseline='middle';c.fillText(h,0,-1);c.restore()});c.textBaseline='alphabetic'}

// ---- adegan lobi: laluan licin, kelajuan kaki ikut jarak ----
const TEMPOH=12; // saat, gelung
const LALUAN={5:{seg:[[.6,3.4,440,448,610,428],[4.4,6.6,610,428,470,388],[8,10.6,470,388,440,448]],lambai:[6.9,8.0]},
 1:{seg:[[0,2.6,250,360,390,346],[5,7.2,390,346,300,372],[9,10.8,300,372,250,360]],lambai:[3.1,4.8]},
 2:{seg:[[1.4,4.2,690,432,330,456],[6,9.4,330,456,690,432]],lompat:[4.6,5.8]},
 7:{seg:[[2.4,5,530,346,700,364],[7.4,10,700,364,530,346]],lambai:[10.3,11.7]},
 9:{seg:[[3.8,6.4,200,440,215,476],[8.4,11,215,476,200,440]],lompat:[.6,3.0]}};
const lic=u=>u*u*(3-2*u),had=(v,a=0,b=1)=>Math.min(b,Math.max(a,v)),tetingkap=(t,r)=>r?had((t-r[0])/.25)*had((r[1]-t)/.25):0;
function keadaan(i,t){const L=LALUAN[i];t=((t%TEMPOH)+TEMPOH)%TEMPOH;let[x,y]=[L.seg[0][2],L.seg[0][3]],jar=0,a=0,ar=Math.sign(L.seg.at(-1)[4]-L.seg.at(-1)[2])||1;
 for(const[t0,t1,x0,y0,x1,y1]of L.seg){if(t<t0)break;const u=had((t-t0)/(t1-t0)),D=Math.hypot(x1-x0,(y1-y0)*1.6),e=lic(u),k=Math.sign(x1-x0)||1;x=x0+(x1-x0)*e;y=y0+(y1-y0)*e;jar+=D*e;const v=6*u*(1-u)*D/(t1-t0);a=had(v/70);const p=had((t-t0)/.28);ar=ar+(k-ar)*lic(p)}
 const s=.41+(y-340)/150*.24,lp=L.lompat&&t>L.lompat[0]&&t<L.lompat[1]?Math.abs(Math.sin((t-L.lompat[0])/.6*Math.PI))*34:0;
 return{x,y,s,ph:jar/(98*s)*2*Math.PI,a,t,arah:ar,lambai:tetingkap(t,L.lambai),lompat:lp}}
function adegan(c,t,kamu=5){lukisLatar(c,t);const q=Object.keys(LALUAN).map(i=>[+i,keadaan(+i,t)]).sort((a,b)=>a[1].y-b[1].y);
 const [,ku]=q.find(v=>v[0]==kamu);c.save();c.translate(ku.x,ku.y);c.scale(1,.3);c.strokeStyle='#FFD25E';c.lineWidth=5;c.beginPath();c.arc(0,0,34*ku.s*2,0,7);c.stroke();c.restore();
 for(const[i,k]of q){lukisCibi(c,i,k);
 c.font="700 13px 'Baloo 2'";c.textAlign='center';const n=CIBI[i].n,w=c.measureText(n).width+18;c.fillStyle=i==kamu?'#C2410C':'rgba(12,20,60,.85)';c.beginPath();c.roundRect(k.x-w/2,k.y+8,w,19,10);c.fill();c.fillStyle='#fff';c.fillText(n,k.x,k.y+22)}
 const cakap={1:'Assalamualaikum!',5:'Waalaikumussalam!',7:'👋 Hai semua!'};for(const[i,k]of q){if(!cakap[i]||k.lambai<=0)continue;c.save();c.globalAlpha=k.lambai;c.translate(k.x,k.y-232*k.s-14);c.scale(.8+.2*k.lambai,.8+.2*k.lambai);c.font="700 14px 'Baloo 2'";const w=c.measureText(cakap[i]).width+24;const p=new Path2D;p.roundRect(-w/2,-28,w,28,12);p.moveTo(-7,-1);p.lineTo(0,9);p.lineTo(7,-1);c.lineWidth=5;c.strokeStyle=DK;c.stroke(p);c.fillStyle='#fff';c.fill(p);c.fillStyle=DK;c.textAlign='center';c.fillText(cakap[i],0,-9);c.restore()}}
// barisan 10 watak berjalan di tempat
function barisan(c,t){lukisLatar(c,t);c.fillStyle='rgba(10,18,60,.45)';c.fillRect(0,0,960,540);c.fillStyle='#fff';c.textAlign='center';c.font="800 28px 'Baloo 2'";c.fillText('10 watak untuk dipilih',480,42);
 for(let i=0;i<10;i++){const x=112+(i%5)*184,y=i<5?270:500;c.fillStyle='rgba(20,40,120,.75)';c.strokeStyle='#5CE1EE';c.lineWidth=2;c.beginPath();c.roundRect(x-80,y-206,160,222,18);c.fill();c.stroke();const m=had((t-.4)/.5)*(1-had((t-4.2)/.5));lukisCibi(c,i,{x,y:y-24,s:.72,ph:t*7.2+i*.8,a:m,t,lambai:had((t-4.6)/.3)});c.font="700 16px 'Baloo 2'";c.fillStyle='#fff';c.textAlign='center';c.fillText(CIBI[i].n,x,y+8)}}
