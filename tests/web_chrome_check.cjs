
const {spawn}=require('child_process');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{
 const srv=spawn('python3',['-m','http.server','43553','--bind','127.0.0.1'],{cwd:'/workspace/drzone-godot/web-export',stdio:'ignore'});
 const ch=spawn('google-chrome',['--headless=new','--no-sandbox','--remote-debugging-port=9333','--user-data-dir=/tmp/drz-chrome-v2','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--window-size=1280,720','about:blank'],{stdio:'ignore'});
 await sleep(2500);
 const list=await (await fetch('http://127.0.0.1:9333/json')).json();
 const ws=new WebSocket(list.find(t=>t.type==='page').webSocketDebuggerUrl);
 await new Promise(r=>ws.onopen=r);
 let id=0; const pend={}; const errors=[]; const logs=[];
 ws.onmessage=e=>{const m=JSON.parse(e.data); if(m.id&&pend[m.id]){pend[m.id](m.result);delete pend[m.id];}
  if(m.method==='Runtime.exceptionThrown') errors.push(m.params.exceptionDetails.text+' '+(m.params.exceptionDetails.exception||{}).description);
  if(m.method==='Runtime.consoleAPICalled'){const t=m.params.args.map(a=>a.value).join(' '); logs.push(m.params.type+': '+t); if(m.params.type==='error') errors.push(t);}
  if(m.method==='Log.entryAdded'&&m.params.entry.level==='error') errors.push('log: '+m.params.entry.text+' '+m.params.entry.url);};
 const send=(method,params={})=>new Promise(r=>{const i=++id;pend[i]=r;ws.send(JSON.stringify({id:i,method,params}));});
 await send('Runtime.enable'); await send('Log.enable'); await send('Page.enable');
 await send('Page.navigate',{url:'http://127.0.0.1:43553/index.html'});
 await sleep(1500);
 const early=await send('Runtime.evaluate',{expression:"JSON.stringify({wave:!!document.getElementById('wave-progress-svg'),clip:!!document.getElementById('wave-clip-rect'),status:getComputedStyle(document.getElementById('status')).display})",returnByValue:true});
 const shot1=await send('Page.captureScreenshot',{format:'png'});
 require('fs').writeFileSync('/workspace/drzone-godot/verify/10_v2_web_wave_loader.png',Buffer.from(shot1.data,'base64'));
 await sleep(16000);
 const res=await send('Runtime.evaluate',{expression:"JSON.stringify({webgl2:!!document.createElement('canvas').getContext('webgl2'),statusDisplay:(document.getElementById('status')?getComputedStyle(document.getElementById('status')).display:'removed'), title:document.title, canvas:[document.getElementById('canvas').width,document.getElementById('canvas').height]})",returnByValue:true});
 const shot=await send('Page.captureScreenshot',{format:'png'});
 require('fs').writeFileSync('/workspace/drzone-godot/verify/11_v2_web_ingame.png',Buffer.from(shot.data,'base64'));
 console.log('LOADER', early.result.value); console.log('STATE', res.result.value);
 console.log('LOGS', JSON.stringify(logs.filter(l=>/WebGL|OpenGL|Godot|error/i.test(l)).slice(0,6)));
 console.log('ERRORS:', JSON.stringify(errors));
 ws.close(); ch.kill(); srv.kill(); process.exit(0);
})().catch(e=>{console.log('FAIL',e);process.exit(1)});
