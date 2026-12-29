// 原型交互检查；需要本地 Chrome 调试实例和静态预览服务。
import {writeFile} from 'node:fs/promises';
const pages=await(await fetch('http://127.0.0.1:9333/json/list')).json();
const ws=new WebSocket(pages.find(p=>p.type==='page').webSocketDebuggerUrl);
await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject});
let id=0;const pending=new Map(),errors=[],passed=[];
ws.onmessage=e=>{const data=JSON.parse(e.data);if(data.method==='Runtime.exceptionThrown')errors.push(data.params.exceptionDetails.text);if(data.id){const p=pending.get(data.id);if(p){pending.delete(data.id);data.error?p.reject(data.error):p.resolve(data.result)}}};
function cdp(method,params={}){return new Promise((resolve,reject)=>{const n=++id;pending.set(n,{resolve,reject});ws.send(JSON.stringify({id:n,method,params}))})}
async function evaluate(expression){const r=await cdp('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.text);return r.result.value}
function check(name,value){if(!value)throw Error('FAIL: '+name);passed.push(name);console.log('PASS:',name)}
async function screenshot(path){const r=await cdp('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});await writeFile(new URL(path,import.meta.url),Buffer.from(r.data,'base64'))}
try{
 await cdp('Runtime.enable');await cdp('Page.enable');
 await cdp('Emulation.setDeviceMetricsOverride',{width:1440,height:1100,deviceScaleFactor:1,mobile:false});
 await cdp('Page.navigate',{url:'http://127.0.0.1:8765/index.html'});
 for(let n=0;n<30;n++){if(await evaluate("document.readyState==='complete'&&!!document.querySelector('#pause')"))break;await new Promise(r=>setTimeout(r,100))}
 check('初始布局已就绪',await evaluate("document.querySelector('#status-title').textContent.includes('就绪')"));
 await screenshot('prototype/preview.png');
 check('方向按钮移动设备',await evaluate("(()=>{let before=document.querySelector('#remote').offsetLeft;document.querySelector('[data-dir=left]').click();return document.querySelector('#remote').offsetLeft<before})()"));
 await evaluate("document.querySelector('#remote').focus()");
 const leftBefore=await evaluate("document.querySelector('#remote').offsetLeft");
 await cdp('Input.dispatchKeyEvent',{type:'keyDown',key:'ArrowRight',code:'ArrowRight',windowsVirtualKeyCode:39});
 await cdp('Input.dispatchKeyEvent',{type:'keyUp',key:'ArrowRight',code:'ArrowRight',windowsVirtualKeyCode:39});
 check('键盘移动替代可用',await evaluate("document.querySelector('#remote').offsetLeft")>leftBefore);
 const rect=await evaluate("(()=>{let r=document.querySelector('#remote').getBoundingClientRect();return{x:r.x+40,y:r.y+40}})()");
 await cdp('Input.dispatchMouseEvent',{type:'mousePressed',x:rect.x,y:rect.y,button:'left',clickCount:1});
 await cdp('Input.dispatchMouseEvent',{type:'mouseMoved',x:rect.x+35,y:rect.y+15,button:'left',buttons:1});
 await cdp('Input.dispatchMouseEvent',{type:'mouseReleased',x:rect.x+35,y:rect.y+15,button:'left'});
 check('指针拖动可用',await evaluate("document.querySelector('#remote').offsetLeft")>leftBefore);
 check('暂停共享回到本机',await evaluate("document.querySelector('#target').click();document.querySelector('#pause').click();document.querySelector('#target').disabled&&document.querySelector('#status-title').textContent.includes('暂停')"));
 await evaluate("document.querySelector('#pause').click();document.querySelector('#local').click()");
 check('本地优先状态与禁止反控说明',await evaluate("document.querySelector('#status-title').textContent.includes('本地键鼠')&&document.querySelector('#status-desc').textContent.includes('主控角色不变')"));
 await screenshot('prototype/local-priority.png');
 await evaluate("document.querySelector('#idle').click()");
 check('静默等待状态',await evaluate("document.querySelector('#status-desc').textContent.includes('等待')"));
 await new Promise(r=>setTimeout(r,1150));
 check('一秒后恢复远程',await evaluate("document.querySelector('#status-title').textContent==='正在操作笔记本'"));
 await evaluate("document.querySelector('#add').click();document.querySelector('details').open=true;document.querySelector('#ip').value='999.1.1.1';document.querySelector('#manual-connect').click()");
 check('无效 IP 显示错误',await evaluate("document.querySelector('#ip').getAttribute('aria-invalid')==='true'&&document.querySelector('#ip-error').textContent.length>0"));
 await evaluate("document.querySelector('#ip').value='192.168.1.112';document.querySelector('#manual-connect').click()");
 check('配对码与双端确认说明',await evaluate("document.querySelector('.code').textContent==='482196'&&!!document.querySelector('#pair-confirm')"));
 await screenshot('prototype/pairing.png');
 await evaluate("document.querySelector('#pair-confirm').click();document.querySelector('#pair-done').click()");
 check('配对后列表更新',await evaluate("document.querySelectorAll('#devices tr').length===3"));
 await evaluate("document.querySelector('#add').click();document.querySelector('#pair-done').click()");
 check('重复查看不重复添加设备',await evaluate("document.querySelectorAll('#devices tr').length===3"));
 await evaluate("document.querySelector('[data-page=switching]').click();document.querySelector('#delay').value='250';document.querySelector('#delay').dispatchEvent(new Event('input'))");
 check('导航及滑块反馈',await evaluate("!document.querySelector('#page-switching').hidden&&document.querySelector('#delay-value').textContent==='250 ms'"));
 await evaluate("document.querySelector('[data-page=diagnostics]').click();document.querySelector('#diagnose').click()");
 await new Promise(r=>setTimeout(r,900));
 check('诊断完成且 UAC 保持未启用',await evaluate("[...document.querySelectorAll('#checks .diagnostic')].slice(0,3).every(e=>e.textContent==='模拟通过')&&document.querySelectorAll('#checks .diagnostic')[3].textContent==='未启用'"));
 await evaluate("document.querySelector('[data-page=layout]').click()");
 await cdp('Emulation.setDeviceMetricsOverride',{width:390,height:1000,deviceScaleFactor:1,mobile:false});
 check('窄窗口页面不横向溢出',await evaluate("document.documentElement.scrollWidth<=innerWidth"));
 check('未捕获脚本异常为零',errors.length===0);
 console.log(JSON.stringify({passed:passed.length,errors},null,2));
}finally{
 await cdp('Browser.close').catch(()=>{});
 ws.close();
}
