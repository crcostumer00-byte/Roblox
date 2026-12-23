// node scene3d.cjs scene.json image.png [largeur hauteur] [options json]
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [,,J,S,W=1280,H=720,O='{}']=process.argv;
const srv=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);fs.readFile(u=='/scene.json'?J:path.join(__dirname,u),(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':u.endsWith('.html')?'text/html':u.endsWith('.js')?'text/javascript':'application/octet-stream'});r.end(d)})}).listen(0);
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:+W,height:+H}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',e=>e.type()=='error'&&console.log(e.text()));
await p.goto(`http://localhost:${srv.address().port}/scene3d.html`);await p.waitForFunction('window.pret');await p.evaluate(o=>dessiner('scene.json',o),JSON.parse(O));await p.screenshot({path:S});await b.close();srv.close()})();
