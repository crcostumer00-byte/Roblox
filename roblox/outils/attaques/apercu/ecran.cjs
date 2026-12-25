// node ecran.cjs dossier-des-json dossier-de-sortie nom… : une image par écran (données de tests/tests.luau)
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [,,J,S,...noms]=process.argv;
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
for(const n of noms){const srv=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);fs.readFile(u=='/scene.json'?`${J}/apercu-${n}.json`:u=='/maillages.json'?`${J}/apercu-maillages.json`:path.join(__dirname,u),(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':u.endsWith('.html')?'text/html':u.endsWith('.js')?'text/javascript':'application/octet-stream'});r.end(d)})}).listen(0);
const p=await b.newPage({viewport:{width:+(process.env.LARGEUR||1280),height:+(process.env.HAUTEUR||720)+ +(process.env.HAUT||0)},deviceScaleFactor:+(process.env.ECHELLE||1)});p.on('pageerror',e=>console.log(n,'ERR',e.message));
await p.goto(`http://localhost:${srv.address().port}/ecran.html?haut=${process.env.HAUT||0}`);await p.waitForFunction('window.pret');await p.evaluate(()=>dessiner());await p.screenshot({path:`${S}/${n}.png`});await p.close();srv.close()}
await b.close()})();
