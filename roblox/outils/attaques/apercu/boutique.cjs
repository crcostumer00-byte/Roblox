// node boutique.cjs sortie/ : une image par onglet de la boutique
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const srv=http.createServer((q,r)=>fs.readFile(path.join(__dirname,decodeURIComponent(q.url.split('?')[0])),(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':q.url.endsWith('.html')?'text/html':q.url.endsWith('.js')?'text/javascript':'application/octet-stream'});r.end(d)})).listen(0);
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:1280,height:720},deviceScaleFactor:2});p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto(`http://localhost:${srv.address().port}/boutique.html`);await p.waitForFunction('window.pret');
for(const n of['Attaques','Gants','Force']){await p.evaluate(n=>image(n),n);await p.screenshot({path:`${process.argv[2]}/boutique-${n.toLowerCase()}.png`})}
await b.close();srv.close()})();
