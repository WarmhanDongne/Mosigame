const gameNames = {final_call:'파이널콜',liars_poker:'라이어스',russian_roulette:'러시안 룰렛',eleven:'일레븐',holdem:'텍사스 홀덤',mafia:'마피아',yut:'윷놀이',strategy_yut:'전략 윷놀이',strategy_yut_edition:'전략 윷놀이 에디션'};
const count = value => value == null ? '—' : new Intl.NumberFormat('ko-KR',{maximumFractionDigits:1}).format(value);
const percent = value => value == null ? '—' : `${count(value * 100)}%`;
const seconds = value => value == null ? '—' : `${count(value)}초`;
const DAY=86400000;
const SERVER_COUNTS=['starts','completed','abandoned','players','durationSeconds'];
/**
 * 서버가 센 하루 합계(`gameStatsDaily`)를 조회 기간으로 묶습니다. 기간은 Analytics와 같은
 * 완료된 한국 날짜이고, 오늘 값은 따로 보여 줍니다.
 */
export function serverUsage(rows, days, now=Date.now()) {
  const today=new Date(now+9*3600000).toISOString().slice(0,10);
  const before=offset=>new Date(Date.parse(`${today}T00:00:00Z`)-offset*DAY).toISOString().slice(0,10);
  const collect=(from,to)=>{
    const games={}, total={};
    for(const row of rows)if(row.date>=from&&row.date<=to)for(const [id,counts] of Object.entries(row.games??{}))for(const key of SERVER_COUNTS){
      const value=Number(counts?.[key])||0;
      (games[id]??={})[key]=(games[id][key]??0)+value;total[key]=(total[key]??0)+value;
    }
    const derive=item=>{
      const counts=Object.fromEntries(SERVER_COUNTS.map(key=>[key,item?.[key]??0])), ended=counts.completed+counts.abandoned;
      return {...counts,normalEndRate:counts.starts?counts.completed/counts.starts:null,averageDuration:ended?counts.durationSeconds/ended:null,averagePlayers:counts.starts?counts.players/counts.starts:null};
    };
    return {total:derive(total),games:Object.fromEntries(Object.keys(gameNames).map(id=>[id,derive(games[id])]))};
  };
  return {today:collect(today,today),current:collect(before(days),before(1)),previous:collect(before(days*2),before(days+1)),period:{startDate:before(days),endDate:before(1)}};
}
export function change(current, previous, rate = false) {
  if (current == null || previous == null) return '비교 자료 없음';
  if (rate) return `${current >= previous ? '+' : ''}${count((current-previous)*100)}%p`;
  if (previous === 0) return current === 0 ? '변화 없음' : '이전 기간 0 · 증감률 계산 불가';
  return `${current >= previous ? '+' : ''}${count((current-previous)/previous*100)}%`;
}
function el(tag, text, className) {
  const node = document.createElement(tag);
  if (text != null) node.textContent = text;
  if (className) node.className = className;
  return node;
}
function table(headers, rows) {
  const wrap=el('div',null,'usage-table-wrap'), node=el('table');
  const head=el('thead'), tr=el('tr');
  headers.forEach(h=>{const th=el('th',h);th.scope='col';tr.append(th);});head.append(tr);
  const body=el('tbody');
  rows.forEach(row=>{const tr=el('tr');row.forEach((value,index)=>{const td=el(index===0?'th':'td');if(index===0)td.scope='row';if(value instanceof Node)td.append(value);else td.textContent=value;tr.append(td);});body.append(tr);});
  node.append(head,body);wrap.append(node);return wrap;
}
function compared(value, before, format=count, rate=false) {
  const node=el('span',null,'usage-value');
  const delta=change(value,before,rate);
  const comparison=el('small',delta,/^[+-][\d,]+(?:\.\d+)?%p?$/.test(delta)?'usage-delta':'usage-comparison-note');
  comparison.title='이전 동일 기간 대비';
  node.append(el('b',format(value)),comparison);return node;
}
function section(title, note) {
  const node=el('section',null,'usage-section');node.append(el('h3',title));if(note)node.append(el('p',note,'usage-note'));return node;
}
export function createUsagePanel(root, {load}) {
  let authorized=false, environment='test', days=7, generation=0, loaded=false, serverRows=null, serverError=null, consented=null;
  root.classList.add('usage-dashboard');
  const title=el('h2','이용 현황'), toolbar=el('div',null,'usage-toolbar');
  const env=el('strong','TEST 서버'), label=el('label','조회 기간'), select=el('select');
  select.setAttribute('aria-label','이용 현황 조회 기간');
  for(const d of [7,30]){const option=el('option',`최근 ${d}일`);option.value=String(d);select.append(option);}label.append(select);
  const refresh=el('button','새로고침');refresh.type='button';
  toolbar.append(env,label,refresh);
  const status=el('p','운영자 로그인 후 조회할 수 있습니다.','usage-message');status.setAttribute('role','status');status.setAttribute('aria-live','polite');
  const dates=el('p',null,'usage-note'), serverBody=el('div'), body=el('div');
  root.replaceChildren(title,toolbar,serverBody,status,dates,body);
  function reset(nextEnvironment, allowed) {
    generation++;environment=nextEnvironment;authorized=allowed;loaded=false;serverRows=null;serverError=null;consented=null;renderServer();
    env.textContent=environment==='production'?'모시겜 본 서버':'TEST 서버';
    refresh.disabled=!allowed;select.disabled=!allowed;body.replaceChildren();dates.textContent='';
    root.removeAttribute('aria-busy');status.textContent=allowed?'기간을 선택한 뒤 조회하세요.':'운영자 로그인 후 조회할 수 있습니다.';
  }
  function renderServer() {
    serverBody.replaceChildren();
    if(!authorized)return;
    const part=section('전체 게임 수 · 서버 집계','통계 동의와 상관없이 서버가 시작하고 끝낸 모든 판입니다. 진행 중에 방을 닫거나 새로 시작한 판은 중도 종료로 셉니다.');
    serverBody.append(part);
    if(serverError){part.append(el('p',String(serverError?.code??'').includes('permission-denied')?'서버 집계를 읽을 권한이 없습니다. Firestore 규칙 배포와 운영자 권한을 확인해 주세요.':'서버 집계를 읽지 못했습니다. 잠시 후 다시 열어 주세요.','usage-warning'));return;}
    if(!serverRows){part.append(el('p','서버 집계를 불러오는 중입니다…','usage-note'));return;}
    if(serverRows.length===0){part.append(el('p','아직 서버가 센 판이 없습니다. 집계 함수를 배포한 뒤 시작한 판부터 표시합니다.','usage-note'));return;}
    const {today,current,previous,period}=serverUsage(serverRows,days);
    const row=(name,now,value,before,consentedStarts)=>[name,count(now.starts),...[['starts',count],['completed',count],['abandoned',count],['normalEndRate',percent],['averageDuration',seconds],['averagePlayers',count]].map(([key,format])=>compared(value[key],before[key],format,format===percent)),consentedStarts==null||!value.starts?'—':percent(consentedStarts/value.starts)];
    part.append(table(['게임','오늘 시작','시작','정상 종료','중도 종료','정상 종료율','평균 시간','평균 인원','동의한 판 비율'],[
      row('전체',today.total,current.total,previous.total,consented?.summary?.gameStarts),
      ...Object.entries(gameNames).map(([id,name])=>row(name,today.games[id],current.games[id],previous.games[id],consented?.games?.[id]?.starts))]));
    part.append(el('p',`조회 ${period.startDate} ~ ${period.endDate} · 오늘 시작만 지금까지의 값입니다. 동의한 판 비율 = 아래 Analytics 시작 ÷ 서버 시작`,'usage-note'));
  }
  async function fetchData() {
    if(!authorized)return;
    const request=++generation;const selectedEnvironment=environment;
    refresh.disabled=true;root.setAttribute('aria-busy','true');consented=null;renderServer();body.replaceChildren();dates.textContent='';status.textContent='동의한 기기 통계를 불러오는 중입니다…';
    try {
      const data=await load({days,environment:selectedEnvironment});
      if(request!==generation)return;
      loaded=true;
      status.textContent=data.status==='not_configured'?'Analytics 연결 준비 중 · 실제 통계 조회는 아직 연결하지 않았습니다.':data.status==='empty'?'선택한 기간에 수집된 데이터가 없습니다.': '이전 동일 기간과 비교합니다. 비율의 차이는 %p로 표시합니다.';
      dates.textContent='마지막 데이터 갱신 시각: 연결 후 표시';
      if(data.fetchedAt)dates.textContent=`마지막 조회: ${new Date(data.fetchedAt).toLocaleString('ko-KR')} · 마지막 데이터 갱신 시각: ${data.lastEventAt ? new Date(data.lastEventAt).toLocaleString('ko-KR') : 'GA Data API에서 제공하지 않음'} · GA 처리 지연으로 최근 수치는 달라질 수 있습니다.`;
      if(data.period)dates.textContent+=`\n조회 ${data.period.startDate} ~ ${data.period.endDate} / 비교 ${data.previousPeriod.startDate} ~ ${data.previousPeriod.endDate} (${data.timeZone})`;
      for(const warning of data.warnings??[])body.append(el('p',warning,'usage-warning'));
      consented=data.current??null;renderServer();
      render(data.current??{},data.previous??{},data.lastEventAt);
    } catch(error) {
      if(request!==generation)return;
      loaded=false;
      const code=String(error?.code??'');
      status.textContent=code.includes('permission-denied')?'조회 권한이 없습니다. Firebase 운영자 권한과 GA 조회 권한을 확인해 주세요.':code.includes('resource-exhausted')?'Analytics API 할당량을 초과했습니다. 잠시 후 다시 조회해 주세요.':code.includes('failed-precondition')?'Analytics 속성 또는 맞춤 측정기준·측정항목 설정을 확인해 주세요.': '이용 현황을 조회하지 못했습니다. 연결 및 조회 함수 배포 상태를 확인한 뒤 다시 시도해 주세요.';
    } finally {if(request===generation){refresh.disabled=false;root.removeAttribute('aria-busy');}}
  }
  function render(current, previous, lastEventAt) {
    const summary=el('div',null,'usage-cards');
    const metrics=[['activeUsers','동의 활성 사용자',count],['sessions','앱 실행 세션',count],['averageSessionDuration','평균 이용 시간',seconds],['gameStarts','동의한 태블릿 게임 시작',count],['normalEndRate','정상 종료율',percent],['abandonRate','전체 게임 중도 종료율',percent],['replaySelections','결과 화면 다시 하기',count]];
    for(const [key,title,format] of metrics){const card=el('section',null,'usage-card');card.append(el('h3',title),compared(current.summary?.[key],previous.summary?.[key],format,format===percent));summary.append(card);}
    const updated=el('section',null,'usage-card');updated.append(el('h3','마지막 데이터 갱신'),el('b',lastEventAt?new Date(lastEventAt).toLocaleString('ko-KR'):'연결 후 표시'));summary.append(updated);body.append(summary);
    const games=section('게임별 이용 현황 · 동의한 태블릿','개인 강퇴·개인 연결 끊김은 전체 게임이 끝나지 않으면 중도 종료에 포함하지 않습니다.');
    const gameMetrics=[['starts',count],['completed',count],['abandoned',count],['normalEndRate',percent],['abandonRate',percent],['averageDuration',seconds],['averagePlayers',count],['replaySelections',count],['replaySelectionRate',percent],['replaySuccessRate',percent]];
    games.append(table(['게임','시작','정상 종료','중도 종료','정상 종료율','중도 종료율','평균 시간','평균 인원','다시 하기','선택률','성공률'],Object.entries(gameNames).map(([id,name])=>[name,...gameMetrics.map(([key,format])=>compared(current.games?.[id]?.[key],previous.games?.[id]?.[key],format,format===percent))])));
    games.append(el('p','정상 종료율 = 정상 종료 ÷ 시작 · 중도 종료율 = 전체 중도 종료 ÷ 시작 · 다시 하기 선택률 = 선택 ÷ 결과 화면 진입 · 성공률 = 실제 재시작 ÷ 선택. 기간 경계를 걸친 게임으로 비율이 100%를 넘을 수 있습니다.','usage-note'));body.append(games);
    const rooms=section('방 생성·입장 흐름','성공률 = 성공 ÷ 시도');
    rooms.append(table(['작업','시도','성공','실패','성공률'],[['create','방 생성'],['join','방 입장']].map(([key,name])=>[name,...[['attempts',count],['success',count],['failure',count],['successRate',percent]].map(([metric,format])=>compared(current.rooms?.[key]?.[metric],previous.rooms?.[key]?.[metric],format,format===percent))])));
    rooms.append(el('p',`QR 입장 ${percent(current.rooms?.qrRate)} · 코드 입장 ${percent(current.rooms?.codeRate)} (입장 시도 기준)`,'usage-note'));
    rooms.append(table(['실패 작업','실패 사유','횟수'],(current.rooms?.failures??[{action:'—',reason:'연결 후 표시'}]).map(x=>[x.action,x.reason,count(x.count)])));const columns=el('div',null,'usage-columns');columns.append(rooms);body.append(columns);
    const tutorials=section('튜토리얼·룰북','완료율 = 완료 ÷ 시작 · 룰북 비율 = 열람 ÷ 게임 시작. 자동 실행과 직접 다시 보기는 별도 집계합니다.');
    tutorials.append(table(['게임','실행 방식','시작','완료','건너뛰기','완료율'],(current.tutorials??Object.keys(gameNames).flatMap(gameId=>['automatic','manual'].map(source=>({gameId,source})))).map(x=>[gameNames[x.gameId]??x.gameId,x.source==='automatic'?'자동 실행':'직접 다시 보기',count(x.starts),count(x.completed),count(x.skipped),percent(x.completionRate)])));
    tutorials.append(table(['게임','룰북 열람','시작 대비 열람','휴대폰 열람 비중','태블릿 열람 비중'],Object.entries(gameNames).map(([id,name])=>{const game=current.games?.[id];return [name,count(game?.rulebookViews),percent(game?.rulebookRate),percent(game?.phoneRulebookRate),percent(game?.tabletRulebookRate)];})));columns.append(tutorials);
    const devices=section('기기·앱 환경','분포는 항목별 활성 사용자 ÷ 해당 분포 행의 사용자 합계입니다. 기간 중 여러 환경을 쓴 기기는 중복될 수 있습니다.');
    const distributions=el('div',null,'usage-distributions');devices.append(distributions);
    for(const [key,title] of [['deviceCategory','휴대폰·태블릿'],['operatingSystem','iOS·Android'],['operatingSystemVersion','OS 버전'],['appVersion','앱 버전']]){
      const group=el('div');distributions.append(group);group.append(el('h4',title),table(['종류','활성 사용자','비율'],(current.distributions?.[key]??[{label:'연결 후 표시'}]).map(x=>[x.label,count(x.users),percent(x.share)])));
    }
    const detail=el('details');detail.append(el('summary','주요 기기 종류 펼치기'),table(['기기 모델','활성 사용자','비율'],(current.distributions?.mobileDeviceModel??[{label:'연결 후 표시'}]).map(x=>[x.label,count(x.users),percent(x.share)])));devices.append(detail);body.append(devices);
  }
  select.onchange=()=>{days=Number(select.value);loaded=false;fetchData();};refresh.onclick=fetchData;
  reset('test',false);
  return {reset,refresh:fetchData,receiveServer:rows=>{serverRows=rows;serverError=null;renderServer();},failServer:error=>{serverError=error;renderServer();},ensureLoaded:()=>{if(!loaded&&root.getAttribute('aria-busy')!=='true')fetchData();}};
}
