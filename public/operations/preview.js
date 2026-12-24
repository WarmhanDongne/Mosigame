// This entrypoint only uses in-memory fixtures. Production never imports it.
import {startOperationsConsole} from './console.js';
import {serverUsageFixture,usageFixture} from './preview-fixtures.js';
const initialPanel=document.body.dataset.previewPanel;
const params=new URLSearchParams(location.search);
const fixtureState=params.get('state')??(initialPanel==='login'?'locked':'ready');
const templatePage=initialPanel==='usage'||initialPanel==='login'||initialPanel==='seasonal'?'index':initialPanel;
const html=await fetch(`./${templatePage}.html`).then(response=>{if(!response.ok)throw new Error('Preview template failed');return response.text();});
const template=new DOMParser().parseFromString(html,'text/html');
document.body.append(document.importNode(template.querySelector('main'),true));
document.body.className='is-locked';
const bar=document.createElement('div');bar.className='fixture-bar';
bar.innerHTML='<strong>독립 Preview · 모든 데이터와 저장·발송은 가상입니다</strong><label>상태<select aria-label="Preview 상태"><option value="ready">정상</option><option value="empty">빈 데이터</option><option value="loading">로딩</option><option value="error">조회 오류</option><option value="save-error">저장 오류</option><option value="conflict">동시 수정 충돌</option><option value="locked">로그인 전</option><option value="unauthorized">권한 없음</option></select></label>';
document.body.prepend(bar);
const selector=bar.querySelector('select');selector.value=fixtureState;
selector.onchange=()=>{const url=new URL(location.href);url.searchParams.set('state',selector.value);location.href=url.href;};
const localized=(title,body)=>Object.fromEntries(['ko','en','zh-Hans','zh-Hant'].map(locale=>[locale,{title,body}]));
const timestamp={toDate:()=>new Date('2026-12-06T01:30:00Z')};
const auths=new Map(), observers=new Set();
const catalog=[['liars_poker','라이어스'],['final_call','파이널 콜'],['holdem','텍사스 홀덤'],['mafia','마피아'],['russian_roulette','러시안 룰렛'],['eleven','일레븐'],['yut','윷놀이'],['strategy_yut','전략 윷놀이'],['strategy_yut_edition','전략 윷놀이 에디션']].map(([id,name],order)=>({id,name,order,enabled:order<6,storeVisible:order>2&&order!==6,accessType:order<3?'free':'paid',minAppVersion:order<3?'':'1.3.0'}));
function seed(){return {
 'appConfig/seasonalThemes':fixtureState==='empty'?null:{revision:4,themes:{christmas:{enabled:true,override:null},halloween:{enabled:false,override:null},'new-year':{enabled:true,override:{year:2026,startDate:'2026-12-29',endDate:'2027-01-03'}}}},
 'games':fixtureState==='empty'?[]:structuredClone(catalog),
 'gameStatsDaily':fixtureState==='empty'?[]:serverUsageFixture(),
 'platformAnnouncements/notice':{active:true,showStoreButton:true,localized:localized('모시겜 새로운 게임 출시','친구들과 함께 새로운 게임을 즐겨 보세요.')},
 'platformAnnouncements/maintenance':{active:false,maintenancePeriod:'12월 7일 02:00–03:00 (KST)',localized:localized('서버 점검 안내','더 나은 서비스를 위해 잠시 점검 중입니다.')},
 'pushDeliveryStatus/current':fixtureState==='empty'?null:Object.fromEntries(['gameStarted','yourTurn','gameFinished'].map((id,index)=>[id,{accepted:1240+index*200,rejected:3,lastAttemptAt:timestamp}])),
 'operationsPushDispatches':fixtureState==='empty'?[]:[{id:'preview_history',localized:localized('새로운 게임을 만나보세요','모시겜에서 친구들과 함께 즐겨요.'),createdAt:timestamp,completedAt:timestamp,status:'completed',success:1240,total:1242,failure:2}],
};}
const data={test:seed(),production:seed()};
const user={uid:'preview-admin',email:'preview@mosigame.app'};
function notify(ref){for(const item of observers)if(item.ref.env===ref.env&&item.ref.path===ref.path)item.emit();}
function sign(auth,value){auth.currentUser=value;for(const callback of auth.callbacks)callback(value);}
const sdk={
 initializeApp:(_config,name)=>({env:name.endsWith('production')?'production':'test'}),
 getAuth:app=>{if(!auths.has(app.env))auths.set(app.env,{env:app.env,currentUser:fixtureState==='locked'?null:user,callbacks:new Set()});return auths.get(app.env);},
 getFirestore:app=>app,getFunctions:app=>app,
 GoogleAuthProvider:class {setCustomParameters(){}},
 getIdTokenResult:async()=>({claims:{operationsAdmin:fixtureState!=='unauthorized'}}),
 getRedirectResult:async()=>null,
 onAuthStateChanged:(auth,callback)=>{auth.callbacks.add(callback);queueMicrotask(()=>{if(auth.callbacks.has(callback))callback(auth.currentUser);});return()=>auth.callbacks.delete(callback);},
 signOut:async auth=>sign(auth,null),signInWithPopup:async auth=>sign(auth,user),signInWithRedirect:async auth=>sign(auth,user),
 collection:(db,path)=>({env:db.env,path}),doc:(db,...parts)=>({env:db.env,path:parts.join('/')}),query:ref=>ref,orderBy:()=>null,limit:()=>null,
 onSnapshot:(ref,next,error)=>{
   const item={ref,emit:()=>{
     if(fixtureState==='loading')return;
     if(fixtureState==='error'){error(new Error('Preview 조회 오류'));return;}
     const value=data[ref.env][ref.path];
     next(Array.isArray(value)?{docs:value.map(row=>({id:row.id,data:()=>row}))}:{exists:()=>value!=null,data:()=>value});
   }};
   observers.add(item);queueMicrotask(()=>{if(observers.has(item))item.emit();});return()=>observers.delete(item);
 },
 httpsCallable:(app,name)=>async payload=>{
   await new Promise(resolve=>setTimeout(resolve,350));
   if(fixtureState==='save-error')throw new Error('Preview 저장 오류 — 변경 사항은 저장되지 않았습니다.');
   if(fixtureState==='conflict'&&(name==='updateOperationsGameVisibility'||name==='updateSeasonalThemes'))throw Object.assign(new Error('다른 운영자가 변경했습니다. 다시 조회해주세요.'),{code:'functions/aborted'});
   if(name==='updateSeasonalThemes'){
     const current=data[app.env]['appConfig/seasonalThemes'];const revision=(current?.revision??0)+1;
     data[app.env]['appConfig/seasonalThemes']={themes:structuredClone(payload.themes),revision};notify({env:app.env,path:'appConfig/seasonalThemes'});return {data:{revision}};
   }
   if(name==='updatePlatformAnnouncement'){
     data[app.env]['platformAnnouncements/'+payload.kind]=structuredClone(payload);notify({env:app.env,path:'platformAnnouncements/'+payload.kind});return {data:{}};
   }
   if(name==='updateOperationsGameVisibility'){
     for(const change of payload.changes)Object.assign(data[app.env].games.find(game=>game.id===change.id),{enabled:change.enabled,storeVisible:change.storeVisible});
     notify({env:app.env,path:'games'});return {data:{updated:payload.changes.length}};
   }
   if(name==='sendOperationsPushNotification'){
     const result={id:payload.commandId,localized:structuredClone(payload.localized),status:'completed',createdAt:timestamp,completedAt:timestamp,success:42,total:42,failure:0};
     data[app.env].operationsPushDispatches.unshift(result);notify({env:app.env,path:'operationsPushDispatches'});return {data:result};
   }
   throw new Error('Unknown preview callable');
 },
};
startOperationsConsole(sdk,{initialPanel:initialPanel==='login'?'usage':initialPanel,loadUsage:async()=>{
 if(fixtureState==='loading')await new Promise(()=>{});
 if(fixtureState==='error')throw new Error('Preview 조회 오류');
 return fixtureState==='empty'?{status:'empty'}:usageFixture();
}});
