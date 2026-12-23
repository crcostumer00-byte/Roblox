const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [,,mode,...a]=process.argv,S=__dirname;const W=+(process.env.W||960),H=Math.round(W*9/16);
const srv=http.createServer((q,r)=>{const f=path.join(S,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':f.endsWith('.html')?'text/html':f.endsWith('.js')?'text/javascript':'application/octet-stream'});r.end(d)})}).listen(0);
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const p=await b.newPage({viewport:{width:W,height:H}});p.on('console',m=>/warn|error/.test(m.type())&&console.log(m.text().slice(0,200)));p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto(`http://localhost:${srv.address().port}/${process.env.PAGE||'index.html'}`);await p.waitForFunction('window.pret',null,{timeout:90000});
const plan=await p.evaluate('plan');const shot=async(n,t,f)=>{await p.evaluate(([n,t])=>image(n,t),[n,t]);await p.screenshot({path:f,type:'jpeg',quality:92})};
if(mode=='planche'){const n=a[0],N=+(a[1]||24),d=plan.find(x=>x.n==n).d;fs.mkdirSync(S+'/pl',{recursive:true});for(let i=0;i<N;i++)await shot(n,+(a[2]||0)+(+(a[3]||d)-+(a[2]||0))*i/(N-1),`${S}/pl/${n}_${String(i).padStart(3,'0')}.jpg`)}
else{const IPS=+(process.env.IPS||60);fs.mkdirSync(S+'/v',{recursive:true});for(const x of plan.filter(x=>!a.length||a.includes(x.n)))for(let i=0;i<x.d*IPS;i++)await shot(x.n,i/IPS,`${S}/v/${x.n}_${String(i).padStart(4,'0')}.jpg`)}
await b.close();srv.close()})();
