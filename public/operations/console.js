import {createUsagePanel} from './usage.js';
import {createGamesPanel} from './games.js';
import {createSeasonalPanel} from './seasonal.js';
import {fitBalancedText} from './preview-text.js';
export function startOperationsConsole({initializeApp,GoogleAuthProvider,getAuth,getIdTokenResult,getRedirectResult,onAuthStateChanged,signInWithPopup,signInWithRedirect,signOut,collection,doc,getFirestore,limit,onSnapshot,orderBy,query,getFunctions,httpsCallable},{initialPanel='usage',loadUsage}={}) {
      const environments = {
        test:{label:'TEST 서버',shortLabel:'TEST',projectId:'ban-pick-simulator',config:{apiKey:'AIzaSyDDw0DN-3Hv5rpSccdjeygfh0XYLVD1txo',authDomain:'ban-pick-simulator.firebaseapp.com',projectId:'ban-pick-simulator',storageBucket:'ban-pick-simulator.firebasestorage.app',messagingSenderId:'127477049099',appId:'1:127477049099:web:c11a93f52655e4a0dd640e'}},
        production:{label:'모시겜 본 서버',shortLabel:'본 서버',projectId:'project0000-ec01e',config:{apiKey:'AIzaSyCFlcgnRCa-qS7_CjBvEgoAtiNO2USNoBA',authDomain:'project0000-ec01e.firebaseapp.com',projectId:'project0000-ec01e',storageBucket:'project0000-ec01e.firebasestorage.app',messagingSenderId:'93097008048',appId:'1:93097008048:web:0f1a8474555be068d49475'}},
      };
      const serviceLinks = {
        firebase:{test:'https://console.firebase.google.com/project/ban-pick-simulator/overview',production:'https://console.firebase.google.com/project/project0000-ec01e/overview'},
      };
      const runtimes=Object.fromEntries(Object.entries(environments).map(([key,value])=>{const app=initializeApp(value.config,`operations-${key}`);const auth=getAuth(app);const db=getFirestore(app);const functions=getFunctions(app,'asia-northeast3');return [key,{app,auth,db,functions,callUpdate:httpsCallable(functions,'updatePlatformAnnouncement'),callSendAlert:httpsCallable(functions,'sendOperationsPushNotification'),callSaveGames:httpsCallable(functions,'updateOperationsGameVisibility'),callSaveSeasonal:httpsCallable(functions,'updateSeasonalThemes'),callUsage:httpsCallable(functions,'getOperationsUsage')}];}));
      let activeEnvironmentKey=localStorage.getItem('mosigameOperationsEnvironment')==='production'?'production':'test';
      let runtime=runtimes[activeEnvironmentKey];
      let authorized=false, writeInFlight=false;
      async function write(method,payload) {
        if(!authorized||writeInFlight)throw new Error('운영자 확인 또는 이전 요청 처리를 기다려 주세요.');
        const target=runtime;writeInFlight=true;$('console').setAttribute('inert','');
        try {return await target[method](payload);}
        finally {writeInFlight=false;$('console').toggleAttribute('inert',!authorized);}
      }
      const locales = [['ko','한국어'],['en','English'],['zh-Hans','简体中文'],['zh-Hant','繁體中文']];
      const defaults = {
        notice:{active:false,showStoreButton:true,localized:{ko:{title:'',body:''},en:{title:'',body:''},'zh-Hans':{title:'',body:''},'zh-Hant':{title:'',body:''}}},
        maintenance:{active:false,maintenancePeriod:'',localized:{ko:{title:'서버 점검 안내',body:'더 나은 서비스를 위해 잠시 점검 중입니다.'},en:{title:'Maintenance notice',body:'We are temporarily performing maintenance.'},'zh-Hans':{title:'服务器维护通知',body:'我们正在进行临时维护。'},'zh-Hant':{title:'伺服器維護通知',body:'我們正在進行暫時維護。'}}},
        alert:{localized:{ko:{title:'',body:''},en:{title:'',body:''},'zh-Hans':{title:'',body:''},'zh-Hant':{title:'',body:''}}}
      };
      let state = structuredClone(defaults); const selectedLocale = {notice:'ko',maintenance:'ko',alert:'ko'};
      let dispatches = [];
      const pushKinds = ['gameStarted','yourTurn','gameFinished'];
      const pushStatus = {phase:'locked',data:null};
      let selectedPanel = null; let manualPanelSelection = false; let lastRenderedPanel = null;
      const $ = id => document.getElementById(id);
      const setText = (id,text) => {const node=$(id);if(node)node.textContent=text;};
      const status = text => setText('status',text);
      const environment = () => environments[activeEnvironmentKey];
      const usagePanel = $('usage-editor') ? createUsagePanel($('usage-editor'),{load:loadUsage??(async({days,environment})=>{if(!authorized||environment!==activeEnvironmentKey)throw new Error('운영자 확인이 필요합니다.');const target=runtimes[environment];return (await target.callUsage({days})).data;})}) : {reset(){},ensureLoaded(){},receiveServer(){},failServer(){}};
      const gamesPanel = $('games-editor') ? createGamesPanel($('games-editor'),{save:payload=>write('callSaveGames',payload)}) : {reset(){},dirty:false};
      const seasonalPanel = createSeasonalPanel(document.querySelector('.editor-panel'),{save:payload=>write('callSaveSeasonal',payload)});
      const isProduction = () => activeEnvironmentKey === 'production';
      const edit = kind => ({title:$(`${kind}-title`),body:$(`${kind}-body`),active:$(`${kind}-active`),period:$(`${kind}-period`),store:kind==='notice'?$('notice-store-button'):null});
      const copy = kind => state[kind].localized[selectedLocale[kind]];
      const ensureCopy = (kind, locale) => state[kind].localized[locale] ??= {title:'',body:''};
      const previewLabels = {
        ko:{close:'닫기',store:'상점으로',later:'나중에',period:'점검 시간',noticeTitle:'새 소식',maintenanceTitle:'서버 점검 안내'},
        en:{close:'Close',store:'Go to store',later:'Later',period:'Maintenance window',noticeTitle:'What’s new',maintenanceTitle:'Maintenance notice'},
        'zh-Hans':{close:'关闭',store:'前往商店',later:'稍后',period:'维护时间',noticeTitle:'最新消息',maintenanceTitle:'服务器维护通知'},
        'zh-Hant':{close:'關閉',store:'前往商店',later:'稍後',period:'維護時間',noticeTitle:'最新消息',maintenanceTitle:'伺服器維護通知'},
      };
      function renderEnvironmentUi(){
        const current=environment();
        document.body.classList.toggle('is-production',isProduction());
        document.querySelectorAll('[data-environment]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.environment===activeEnvironmentKey)));
        const firebaseLink=$('firebase-console-link');if(firebaseLink)firebaseLink.href=serviceLinks.firebase[activeEnvironmentKey];
        setText('alert-target-label',`${current.shortLabel} 등록 휴대폰 전체`);
        setText('alert-confirm-label',`${current.shortLabel} 등록 기기 전체에 즉시 발송되는 내용을 확인했습니다.`);
        setText('send-alert',`${current.shortLabel} 알림 발송`);
        setText('automatic-push-environment',`${current.shortLabel} Firebase · 자동 푸시`);
      }
      function renderDevicePreview(kind, current) {
        const labels = previewLabels[selectedLocale[kind]];
        const fallbackTitle=labels[`${kind}Title`];
        document.querySelectorAll(`[data-preview-title="${kind}"]`).forEach(node => {
          const phone=node.closest('.preview-phone');const fit=fitBalancedText(current.title||fallbackTitle,{maxWidth:phone?256:404,maxLines:3,fontSize:23,fontWeight:900,locale:selectedLocale[kind]});
          node.textContent=fit.text;node.style.setProperty('--balanced-scale',fit.scale);
        });
        document.querySelectorAll(`[data-preview-body="${kind}"]`).forEach(node => {
          const phone=node.closest('.preview-phone');const fit=fitBalancedText(current.body,{maxWidth:phone?256:404,maxLines:8,fontSize:15,fontWeight:400,locale:selectedLocale[kind]});
          node.textContent=fit.text;node.hidden=!current.body;node.style.setProperty('--balanced-scale',fit.scale);
        });
        document.querySelectorAll(`[data-preview-kind="${kind}"]`).forEach(node => node.classList.toggle('is-maintenance',kind==='maintenance'));
        document.querySelectorAll(`[data-preview-secondary="${kind}"]`).forEach(node => node.textContent=kind==='maintenance'?labels.later:labels.close);
        document.querySelectorAll(`[data-preview-primary="${kind}"]`).forEach(node => {
          node.textContent=kind==='maintenance'?labels.close:labels.store;
          if(kind==='notice')node.hidden=!state.notice.showStoreButton||Boolean(node.closest('.preview-phone'));
        });
        if(kind==='notice')document.querySelectorAll('[data-preview-actions="notice"]').forEach(node=>node.classList.toggle('is-close-only',!state.notice.showStoreButton||Boolean(node.closest('.preview-phone'))));
        if(kind==='maintenance') {
          document.querySelectorAll('[data-preview-period-label="maintenance"]').forEach(node => node.textContent=labels.period);
          document.querySelectorAll('[data-preview-period="maintenance"]').forEach(node => {
            const phone=node.closest('.preview-phone');const fit=fitBalancedText(state.maintenance.maintenancePeriod||'',{maxWidth:phone?222:370,maxLines:3,fontSize:18,fontWeight:900,locale:selectedLocale.maintenance});
            node.textContent=fit.text;node.style.setProperty('--balanced-scale',fit.scale);const wrap=node.closest('.announcement-period');if(wrap)wrap.hidden=!state.maintenance.maintenancePeriod;
          });
        }
      }
      const preferredPanel = () => location.hash==='#seasonal'?'seasonal':initialPanel;
      const pushCount = (kind, field) => {
        const value = pushStatus.data?.[kind]?.[field];
        return Number.isSafeInteger(value) && value >= 0 ? value : 0;
      };
      const pushTotal = field => pushKinds.reduce((sum, kind) => sum + pushCount(kind, field), 0);
      function renderPushStatus() {
        const phase = pushStatus.phase;
        const totals = phase === 'ready' ? `FCM 수락 ${pushTotal('accepted')}건 · 요청 거절 ${pushTotal('rejected')}건` : null;
        setText('alert-overview',totals ?? ({locked:'로그인 후 확인',loading:'집계 불러오는 중',empty:'발송 기록 없음',error:'집계 조회 실패'}[phase] ?? '집계 확인 중'));
        setText('alert-help',phase === 'ready' ? '게임 이벤트의 FCM API 응답을 실시간으로 집계합니다.' : phase === 'error' ? `운영자 권한과 ${environment().shortLabel} Firestore 연결을 확인해 주세요.` : phase === 'empty' ? '첫 게임 푸시 요청 이후 집계가 표시됩니다.' : '운영자만 집계를 볼 수 있습니다.');
        for (const kind of pushKinds) {
          const current = pushStatus.data?.[kind];
          setText(`${kind}-accepted`,phase === 'ready' || phase === 'empty' ? String(pushCount(kind,'accepted')) : '—');
          setText(`${kind}-rejected`,phase === 'ready' || phase === 'empty' ? String(pushCount(kind,'rejected')) : '—');
          const date = typeof current?.lastAttemptAt?.toDate === 'function' ? current.lastAttemptAt.toDate() : null;
          setText(`${kind}-time`,date && !Number.isNaN(date.getTime()) ? new Intl.DateTimeFormat('ko-KR',{dateStyle:'medium',timeStyle:'short'}).format(date) : '기록 없음');
        }
      }
      function renderCampaignList() {
        const entries = [
          {kind:'usage', title:'이용 현황'},
          {kind:'games', title:'게임'},
          {kind:'seasonal', title:'시즌 테마'},
          {kind:'notice', title:'공지', active:state.notice.active, toggle:true},
          {kind:'maintenance', title:'서버 점검', active:state.maintenance.active, toggle:true},
          {kind:'alert', title:'알림'},
          {kind:'automatic', title:'자동 알림'},
          {kind:'history', title:'발송 기록'},
        ];
        const list = $('campaign-list');
        list.replaceChildren(...entries.map(entry => {
          const row = document.createElement('div'); row.className = `campaign-item ${entry.kind===selectedPanel?'is-selected':''}`;
          const select = document.createElement('a'); select.className = 'campaign-select'; select.dataset.panel = entry.kind; select.href = `./${entry.kind === 'usage' ? 'index' : entry.kind}.html`;if(entry.kind==='seasonal')select.href='./index.html#seasonal';
          select.innerHTML = `<i class="campaign-dot ${entry.active?'is-active':entry.pending?'is-pending':''}"></i><span><strong>${entry.title}</strong><small>${entry.detail??''}</small></span>`;
          select.setAttribute('aria-current',entry.kind===selectedPanel?'page':'false');
          if(entry.kind===selectedPanel)select.setAttribute('aria-current','page');
          row.append(select);
          const control = document.createElement('div'); control.className = 'campaign-control';
          if (entry.toggle) {
            const stateLabel = document.createElement('em'); stateLabel.className = `campaign-state ${entry.active?'':'off'}`; stateLabel.textContent = entry.active?'켜짐':'꺼짐';
            const toggle = document.createElement('input'); toggle.type = 'checkbox'; toggle.className = 'campaign-switch'; toggle.checked = entry.active; toggle.setAttribute('aria-label',`${entry.title} ${entry.active?'끄기':'켜기'}`);
            toggle.addEventListener('change',() => updateActive(entry.kind,toggle.checked));
            control.append(stateLabel,toggle);
          } else {
            const stateLabel = document.createElement('em'); stateLabel.className = `campaign-state ${entry.pending?'pending':''}`; stateLabel.textContent = entry.value??''; control.append(stateLabel);
          }
          row.append(control); return row;
        }));
      }
      function renderEditor() {
        if (!selectedPanel) selectedPanel = preferredPanel();
        const panelChanged = lastRenderedPanel !== selectedPanel;
        ['notice','maintenance','alert','usage','games','seasonal','automatic','history'].forEach(kind => {const editor=$(`${kind}-editor`);if(!editor)return;editor.hidden = kind !== selectedPanel;if(panelChanged&&kind===selectedPanel){editor.classList.remove('panel-enter');void editor.offsetWidth;editor.classList.add('panel-enter');}});
        lastRenderedPanel = selectedPanel;
        if(selectedPanel==='usage')usagePanel.ensureLoaded();
        renderCampaignList();
      }
      const panelPages = {usage:'index.html',games:'games.html',seasonal:'index.html#seasonal',notice:'notice.html',maintenance:'maintenance.html',alert:'alert.html',automatic:'automatic.html',history:'history.html'};
      const panelTitles = {usage:'이용 현황',games:'게임',seasonal:'시즌 테마',notice:'공지',maintenance:'서버 점검',alert:'알림',automatic:'자동 알림',history:'발송 기록'};
      const panelFromLocation = () => {if(location.hash==='#seasonal')return 'seasonal';const page=location.pathname.split('/').pop()||'index.html';return Object.entries(panelPages).find(([,file])=>file===page)?.[0]??preferredPanel();};
      function navigatePanel(kind,{push=true}={}) {
        if(!panelPages[kind])return;
        selectedPanel=kind;manualPanelSelection=true;document.body.dataset.panel=kind;document.title='MOSIGAME';
        if(push){const url=new URL(`./${panelPages[kind]}`,location.href);history.pushState({panel:kind},'',`${url.pathname}${url.search}${url.hash}`);}
        renderAll();
      }
      document.addEventListener('click',event=>{
        const link=event.target.closest('a.campaign-select');
        if(!link||event.defaultPrevented||event.button!==0||event.metaKey||event.ctrlKey||event.shiftKey||event.altKey)return;
        const kind=link.dataset.panel;
        if(!kind||new URL(link.href,location.href).origin!==location.origin)return;
        event.preventDefault();navigatePanel(kind);
      });
      window.addEventListener('popstate',()=>navigatePanel(panelFromLocation(),{push:false}));
      function render(kind) {
        if(!state[kind])return;
        const fields=edit(kind), current=copy(kind);
        if(!fields.title||!fields.body||!fields.active)return;
        fields.title.value=current.title; fields.body.value=current.body; fields.active.checked=state[kind].active;
        if(fields.store)fields.store.checked=state.notice.showStoreButton;
        if(fields.period) fields.period.value=state[kind].maintenancePeriod ?? '';
        const languageBox=document.querySelector(`.languages[data-kind="${kind}"]`);
        if(languageBox)languageBox.replaceChildren(...locales.map(([locale,label])=>{const button=document.createElement('button');button.className=`language ${locale===selectedLocale[kind]?'active':''}`;button.type='button';button.textContent=label;button.onclick=()=>{selectedLocale[kind]=locale;ensureCopy(kind,locale);render(kind)};return button;}));
        renderDevicePreview(kind,current);
      }
      function renderAlert() {
        const current=state.alert.localized[selectedLocale.alert];
        const title=$('alert-title'),body=$('alert-body');
        if(title)title.value=current.title;if(body)body.value=current.body;
        const languageBox=document.querySelector('.languages[data-kind="alert"]');
        if(languageBox)languageBox.replaceChildren(...locales.map(([locale,label])=>{const button=document.createElement('button');button.className=`language ${locale===selectedLocale.alert?'active':''}`;button.type='button';button.textContent=label;button.onclick=()=>{selectedLocale.alert=locale;ensureCopy('alert',locale);renderAlert()};return button;}));
        document.querySelectorAll('[data-alert-preview-title]').forEach(node=>node.textContent=current.title||previewLabels[selectedLocale.alert].emptyTitle);
        document.querySelectorAll('[data-alert-preview-body]').forEach(node=>node.textContent=current.body||previewLabels[selectedLocale.alert].emptyBody);
        renderDispatchHistory();
      }
      function formatDispatchTime(value){try{return value?.toDate?.().toLocaleString('ko-KR',{dateStyle:'short',timeStyle:'short'})??'처리 중';}catch{return '시간 확인 불가';}}
      function renderDispatchHistory(){
        const list=$('dispatch-list');
        if(!list)return;
        if(!dispatches.length){
          const empty=document.createElement('p');
          empty.className='dispatch-empty';
          empty.textContent=`아직 발송한 ${environment().shortLabel} 알림이 없습니다.`;
          list.replaceChildren(empty);
          return;
        }
        list.replaceChildren(...dispatches.map(item=>{
          const row=document.createElement('article');
          row.className='dispatch-item';
          const copy=document.createElement('div');
          const title=document.createElement('strong');
          title.textContent=item.localized?.ko?.title||'제목 없음';
          const time=document.createElement('small');
          time.textContent=formatDispatchTime(item.completedAt??item.createdAt);
          copy.append(title,time);
          const success=Number(item.success??0);
          const total=Number(item.total??0);
          const failure=Number(item.failure??Math.max(0,total-success));
          const result=document.createElement('span');
          result.className='dispatch-result';
          if(item.status==='sending'){
            result.classList.add('pending');
            result.textContent='발송 중';
          }else if(item.status==='failed'){
            result.classList.add('failed');
            result.textContent='발송 실패';
          }else if(total>0&&failure===0&&success===total){
            result.textContent=`전체 성공 · ${success}/${total}`;
          }else if(total>0&&success>0){
            result.classList.add('partial');
            result.textContent=`부분 성공 · ${success}/${total}`;
          }else if(total===0){
            result.classList.add('partial');
            result.textContent='대상 기기 없음';
          }else{
            result.classList.add('failed');
            result.textContent=`전체 실패 · 0/${total}`;
          }
          row.append(copy,result);
          return row;
        }));
      }
      function renderAll(){ renderEnvironmentUi();render('notice');render('maintenance');renderAlert();renderPushStatus();renderEditor(); }
      function syncFromInputs(kind){const fields=edit(kind), current=copy(kind);current.title=fields.title.value;current.body=fields.body.value;state[kind].active=fields.active.checked;if(fields.period)state[kind].maintenancePeriod=fields.period.value;if(fields.store)state.notice.showStoreButton=fields.store.checked;render(kind);renderCampaignList();}
      document.querySelectorAll('#notice-title,#notice-body,#maintenance-period,#maintenance-title,#maintenance-body').forEach(field=>field.addEventListener('input',()=>{const kind=field.id.startsWith('maintenance')?'maintenance':'notice';syncFromInputs(kind)}));
      function syncAlert(){const current=state.alert.localized[selectedLocale.alert];const title=$('alert-title'),body=$('alert-body');if(title)current.title=title.value;if(body)current.body=body.value;renderAlert();}
      if($('alert-title'))$('alert-title').addEventListener('input',syncAlert);if($('alert-body'))$('alert-body').addEventListener('input',syncAlert);
      const updateError = kind => {const value=state[kind];for(const [locale] of locales){const c=value.localized[locale];if(!c?.title.trim()||!c?.body.trim())return `${locale} 제목과 본문을 모두 입력해 주세요.`;}if(kind==='maintenance'&&value.active&&!value.maintenancePeriod.trim())return '점검 모드를 켜려면 점검 시간을 입력해 주세요.';return null;};
      async function persist(kind,button=null,{fromToggle=false}={}){const ticket=authGeneration;const error=updateError(kind);if(error){status(error);return false;}if(isProduction()&&!window.confirm(`모시겜 본 서버의 ${kind==='notice'?'공지':'점검'} 설정을 지금 변경할까요? 실제 사용자 앱에 반영됩니다.`))return false;if(button)button.disabled=true;try{await write('callUpdate',{kind,active:state[kind].active,localized:state[kind].localized,maintenancePeriod:kind==='maintenance'?state[kind].maintenancePeriod.trim()||undefined:null,showStoreButton:kind==='notice'?state.notice.showStoreButton:false});if(ticket!==authGeneration)return false;status(fromToggle?`${environment().label}에서 ${kind==='notice'?'공지':'점검'}를 ${state[kind].active?'켰습니다':'껐습니다'}. 앱에 즉시 반영됩니다.`:`${environment().label}의 ${kind==='notice'?'최근 공지':'서버 점검'} 설정을 저장했습니다. 앱에 실시간 반영됩니다.`);return true;}catch(error){if(ticket!==authGeneration)return false;status(`저장하지 못했습니다: ${error.message ?? error}`);return false;}finally{if(button)button.disabled=false;}}
      async function updateActive(kind,nextActive){const ticket=authGeneration;const previousActive=state[kind].active;state[kind].active=nextActive;renderAll();const saved=await persist(kind,null,{fromToggle:true});if(!saved&&ticket===authGeneration){state[kind].active=previousActive;renderAll();}}
      document.querySelectorAll('#notice-active,#maintenance-active').forEach(field=>field.addEventListener('change',()=>{const kind=field.id.startsWith('maintenance')?'maintenance':'notice';updateActive(kind,field.checked);}));
      if($('notice-store-button'))$('notice-store-button').addEventListener('change',()=>{state.notice.showStoreButton=$('notice-store-button').checked;render('notice');});
      document.querySelectorAll('.save').forEach(button=>button.addEventListener('click',async()=>{const kind=button.dataset.kind;syncFromInputs(kind);await persist(kind,button);}));
      function alertError(){for(const [locale] of locales){const copy=state.alert.localized[locale];if(!copy?.title.trim()||!copy?.body.trim())return `${locale} 알림 제목과 본문을 모두 입력해 주세요.`;}const confirm=$('alert-confirm');if(confirm&&!confirm.checked)return `전체 ${environment().shortLabel} 기기 발송 확인란을 선택해 주세요.`;return null;}
      if($('send-alert'))$('send-alert').addEventListener('click',async()=>{
        syncAlert();
        const error=alertError();
        if(error){status(error);return;}
        const warning=isProduction()?'모시겜 본 서버에 등록된 실제 사용자 휴대폰 전체로 지금 알림을 발송할까요? 이 작업은 취소할 수 없습니다.':`${environment().label}에 등록된 휴대폰 전체로 지금 알림을 발송할까요?`;
        if(!window.confirm(warning))return;
        const ticket=authGeneration;const button=$('send-alert');button.disabled=true;button.textContent='발송 중…';
        try{
          const commandId=`push_${crypto.randomUUID()}`;
          const result=await write('callSendAlert',{commandId,localized:state.alert.localized});
          if(ticket!==authGeneration)return;const {success=0,total=0,failure=0}=result.data??{};
          status(total===0?`${environment().label} 발송 요청은 처리됐지만 등록된 휴대폰이 없습니다. 앱 기기 등록 함수와 최신 앱 설치 상태를 확인해 주세요.`:`${environment().label} 알림 발송 완료: ${success}/${total}대 성공, ${failure}대 실패`);
          if($('alert-confirm'))$('alert-confirm').checked=false;
        }catch(error){if(ticket!==authGeneration)return;status(`알림을 발송하지 못했습니다: ${error.message ?? error}`);}
        finally{button.disabled=false;button.textContent=`${environment().shortLabel} 알림 발송`;}
      });
      function renderLoginState(phase,{user=null,message=null}={}){
        const card=$('login-card');const button=$('sign-in-gate');const account=$('login-account');const logout=$('login-sign-out');
        card.className=`login-card login-state-${phase}`;account.hidden=!user;$('login-account-email').textContent=user?.email??'이메일을 확인할 수 없는 계정';logout.classList.toggle('hidden',!user);
        const values={
          checking:{title:'로그인 확인 중',message:'저장된 로그인과 운영자 권한을 확인하고 있습니다.',button:'로그인 확인 중…',pending:true},
          signedOut:{title:'운영 콘솔에 로그인',message:`${environment().label}의 운영자 Google 계정으로 로그인하세요.`,button:'Google로 로그인',pending:false},
          authenticating:{title:'Google 로그인 진행 중',message:'Google 계정 선택 창에서 로그인을 완료해 주세요.',button:'로그인 대기 중…',pending:true},
          unauthorized:{title:'로그인은 완료되었습니다',message:`이 계정에는 ${environment().label} 운영자 권한이 없습니다. 다른 운영자 계정으로 로그인해 주세요.`,button:'다른 Google 계정으로 로그인',pending:false},
          error:{title:'로그인 확인 실패',message:'로그인 상태를 확인하지 못했습니다. 다시 시도해 주세요.',button:'다시 로그인',pending:false},
        }[phase]??{};
        $('login-title').textContent=values.title;$('login-message').textContent=message??values.message;button.textContent=values.button;button.disabled=values.pending;button.classList.toggle('is-loading',values.pending);button.setAttribute('aria-busy',String(values.pending));
      }
      async function requestSignIn(){
        const previousUser=runtime.auth.currentUser;renderLoginState('authenticating',{user:previousUser});status(`${environment().label} Google 로그인을 진행하고 있습니다.`);
        try{
          if(previousUser)await signOut(runtime.auth);
          const provider=new GoogleAuthProvider();provider.setCustomParameters({prompt:'select_account'});
          await signInWithPopup(runtime.auth,provider);renderLoginState('checking',{user:runtime.auth.currentUser});
        }catch(error){
          const code=typeof error?.code==='string'?error.code:'';
          if(code==='auth/popup-blocked'||code==='auth/operation-not-supported-in-this-environment'){
            status('팝업을 열 수 없어 Google 로그인 페이지로 이동합니다.');await signInWithRedirect(runtime.auth,new GoogleAuthProvider());return;
          }
          const detail=`로그인하지 못했습니다${code?` (${code})`:''}: ${error?.message??error}`;renderLoginState('error',{user:runtime.auth.currentUser,message:detail});status(detail);
        }
      }
      $('sign-in').onclick=requestSignIn; $('sign-in-gate').onclick=requestSignIn;
      $('sign-out').onclick=()=>signOut(runtime.auth);
      $('login-sign-out').onclick=async()=>{await signOut(runtime.auth);renderLoginState('signedOut');};
      function setLocked(locked){authorized=!locked;document.body.classList.toggle('is-locked',locked);document.body.classList.toggle('is-unlocked',!locked);$('console').setAttribute('aria-hidden',String(locked));$('console').toggleAttribute('inert',locked||writeInFlight);}
      let unsubs=[];function clearSubscriptions(){unsubs.forEach(unsub=>unsub());unsubs=[];}
      let authUnsub=null; let authGeneration=0;
      let authCheckTimer=null;
      let redirectFailure = null;
      async function handleAuthState(user,environmentKey){
        if(environmentKey!==activeEnvironmentKey)return;
        const ticket=++authGeneration;
        setLocked(true); gamesPanel.reset(environmentKey,false);seasonalPanel.reset();state=structuredClone(defaults);dispatches=[];if($('alert-confirm'))$('alert-confirm').checked=false;renderAll();
        clearTimeout(authCheckTimer);authCheckTimer=null;
        clearSubscriptions();usagePanel.reset(environmentKey,false);pushStatus.phase='locked';pushStatus.data=null;renderPushStatus();$('sign-out').classList.toggle('hidden',!user);
        if(!user){$('auth-dot').classList.remove('ok');$('auth-status').textContent='로그인 필요';setLocked(true);renderLoginState(redirectFailure?'error':'signedOut',{message:redirectFailure});status(redirectFailure??`${environment().label} 운영 정보를 보려면 로그인해 주세요.`);return;}
        renderLoginState('checking',{user});
        try{
          const token=await getIdTokenResult(user,true);
          if(environmentKey!==activeEnvironmentKey||ticket!==authGeneration)return;
          $('account-email').textContent=user.email??'운영자';
          $('auth-dot').classList.add('ok');$('auth-status').textContent='로그인됨';
          if(token.claims.operationsAdmin!==true){const message=`로그인은 완료됐지만 ${environment().label}의 operationsAdmin 권한이 없습니다.`;setLocked(true);renderLoginState('unauthorized',{user,message});status(message);return;}
          usagePanel.reset(environmentKey,true);gamesPanel.reset(environmentKey,true);manualPanelSelection=false;selectedPanel=null;setLocked(false);pushStatus.phase='loading';renderPushStatus();status(`${environment().label} 운영 정보를 불러오는 중입니다.`);
          const activeRuntime=runtimes[environmentKey];
          const isCurrent=()=>environmentKey===activeEnvironmentKey&&ticket===authGeneration;
          unsubs.push(onSnapshot(collection(activeRuntime.db,'games'),snapshot=>{if(isCurrent())gamesPanel.receive(snapshot.docs.map(item=>({...item.data(),id:item.id})));},error=>{if(isCurrent())gamesPanel.fail(error);}));
          // 이용 현황은 비교 기간까지 60일과 오늘을 봅니다.
          if($('usage-editor'))unsubs.push(onSnapshot(query(collection(activeRuntime.db,'gameStatsDaily'),orderBy('date','desc'),limit(61)),snapshot=>{if(isCurrent())usagePanel.receiveServer(snapshot.docs.map(item=>item.data()));},error=>{if(isCurrent())usagePanel.failServer(error);}));
          unsubs.push(onSnapshot(doc(activeRuntime.db,'appConfig','seasonalThemes'),snapshot=>{if(isCurrent())seasonalPanel.receive(snapshot.exists()?snapshot.data():null);},error=>{if(isCurrent())status(`시즌 테마 설정을 읽지 못했습니다: ${error.message??error}`);}));
          for(const kind of ['notice','maintenance'])unsubs.push(onSnapshot(doc(activeRuntime.db,'platformAnnouncements',kind),snapshot=>{if(!isCurrent())return;if(snapshot.exists())state[kind]={...defaults[kind],...snapshot.data(),localized:{...defaults[kind].localized,...snapshot.data().localized}};if(!manualPanelSelection)selectedPanel=null;renderAll();},error=>{if(isCurrent())status(`공지 데이터를 읽지 못했습니다: ${error.message??error}`);}));
          unsubs.push(onSnapshot(doc(activeRuntime.db,'pushDeliveryStatus','current'),snapshot=>{if(!isCurrent())return;pushStatus.data=snapshot.exists()?snapshot.data():null;pushStatus.phase=snapshot.exists()?'ready':'empty';renderPushStatus();},error=>{if(!isCurrent())return;pushStatus.data=null;pushStatus.phase='error';renderPushStatus();status(`게임 알림 집계를 읽지 못했습니다: ${error.message??error}`);}));
          unsubs.push(onSnapshot(query(collection(activeRuntime.db,'operationsPushDispatches'),orderBy('createdAt','desc'),limit(8)),snapshot=>{if(!isCurrent())return;dispatches=snapshot.docs.map(item=>({id:item.id,...item.data()}));renderAll();},error=>{if(isCurrent()){dispatches=[];renderDispatchHistory();const list=$('dispatch-list');if(list)list.textContent=`알림 이력을 읽지 못했습니다: ${error.message??error}`;}}));
        }catch(error){if(ticket!==authGeneration||environmentKey!==activeEnvironmentKey)return;const message=`운영자 권한을 확인하지 못했습니다: ${error.message??error}`;setLocked(true);renderLoginState('error',{user,message});status(message);}
      }
      function observeActiveEnvironment(){
        const environmentKey=activeEnvironmentKey;
        redirectFailure=null;
        clearTimeout(authCheckTimer);
        authCheckTimer=setTimeout(()=>{
          if(environmentKey!==activeEnvironmentKey)return;
          const message=`${environment().label}의 로그인 상태 응답이 지연되고 있습니다. 네트워크를 확인한 뒤 다시 로그인해 주세요.`;
          setLocked(true);renderLoginState('error',{user:runtime.auth.currentUser,message});status(message);
        },8000);
        authUnsub=onAuthStateChanged(runtime.auth,user=>handleAuthState(user,environmentKey));
        getRedirectResult(runtime.auth).catch(error=>{
          if(environmentKey!==activeEnvironmentKey)return;
          const code=typeof error?.code==='string'?` (${error.code})`:'';redirectFailure=`Google 로그인에 실패했습니다${code}: ${error?.message??error}`;
          if(!runtime.auth.currentUser){setLocked(true);renderLoginState('error',{message:redirectFailure});status(redirectFailure);}
        });
      }
      async function switchEnvironment(nextKey){
        if(writeInFlight||nextKey===activeEnvironmentKey||!environments[nextKey])return;
        if((gamesPanel.dirty||seasonalPanel.dirty)&&!window.confirm('저장하지 않은 설정을 버리고 서버를 전환할까요?'))return;
        if(nextKey==='production'&&!window.confirm('모시겜 본 서버로 전환할까요? 전환만으로 데이터는 변경되지 않지만, 이후 저장과 알림 발송은 실제 사용자에게 반영됩니다.'))return;
        authGeneration++;gamesPanel.reset(nextKey,false);seasonalPanel.reset();usagePanel.reset(nextKey,false);clearSubscriptions();authUnsub?.();authUnsub=null;clearTimeout(authCheckTimer);authCheckTimer=null;activeEnvironmentKey=nextKey;localStorage.setItem('mosigameOperationsEnvironment',nextKey);runtime=runtimes[nextKey];state=structuredClone(defaults);dispatches=[];pushStatus.phase='locked';pushStatus.data=null;selectedPanel=null;manualPanelSelection=false;if($('alert-confirm'))$('alert-confirm').checked=false;setLocked(true);renderLoginState('checking');renderAll();status(`${environment().label} 연결을 확인하는 중입니다.`);observeActiveEnvironment();
      }
      document.querySelectorAll('[data-environment]').forEach(button=>button.addEventListener('click',()=>switchEnvironment(button.dataset.environment)));
      renderLoginState('checking');renderAll();
      if(document.fonts?.ready)document.fonts.ready.then(()=>renderAll());
      observeActiveEnvironment();

}
