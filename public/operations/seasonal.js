const THEMES = [
  {id:'christmas', name:'크리스마스', date:'12월 25일', className:'christmas',preview:'seasonal-christmas.png'},
  {id:'halloween', name:'할로윈', date:'10월 31일', className:'halloween',preview:'seasonal-halloween.png'},
  {id:'new-year', name:'새해', date:'1월 1일', className:'new-year',preview:'seasonal-new-year.png'},
  {id:'seollal', name:'설날', date:'음력 1월 1일', className:'seollal',preview:'seasonal-seollal.png'},
  {id:'spring', name:'벚꽃 봄', date:'4월 5일', className:'spring',preview:'seasonal-spring.png'},
  {id:'chuseok', name:'추석', date:'음력 8월 15일', className:'chuseok',preview:'seasonal-chuseok.png'},
];

// 지정 연도 기간을 처음 켤 때 채우는 날짜입니다. functions의 표와 같습니다.
const FIXED={christmas:[12,25],halloween:[10,31],'new-year':[1,1],spring:[4,5]};
const LUNAR={seollal:{2026:[2,17],2027:[2,7],2028:[1,27],2029:[2,13],2030:[2,3],2031:[1,23],2032:[2,11],2033:[1,31],2034:[2,19],2035:[2,8]},chuseok:{2026:[9,25],2027:[9,15],2028:[10,3],2029:[9,22],2030:[9,12],2031:[10,1],2032:[9,19],2033:[9,8],2034:[9,27],2035:[9,16]}};
const centerOf=(id,year)=>FIXED[id]??LUNAR[id]?.[year]??null;

const empty = () => Object.fromEntries(THEMES.map(({id}) => [id,{enabled:false,override:null}]));
const copy = value => structuredClone(value);
const kstYear=()=>Number(new Intl.DateTimeFormat('en-US',{timeZone:'Asia/Seoul',year:'numeric'}).format(new Date()));

export function createSeasonalPanel(host,{save}) {
  if(!document.querySelector('link[href="./seasonal.css"]')){const stylesheet=document.createElement('link');stylesheet.rel='stylesheet';stylesheet.href='./seasonal.css';document.head.append(stylesheet);}
  const article=document.createElement('article');
  article.id='seasonal-editor';article.className='card editor-card seasonal-editor';article.hidden=true;
  article.innerHTML=`<h2>시즌 테마</h2><p class="seasonal-intro">서버 기준 한국시간으로 행사 전후 3일에 적용합니다. 설정을 읽지 못하면 기본 디자인을 표시합니다.</p><div class="seasonal-cards"></div><div class="seasonal-actions"><span class="seasonal-status" role="status" aria-live="polite"></span><button class="danger seasonal-save" type="button">시즌 테마 저장</button></div>`;
  host.append(article);
  const cards=article.querySelector('.seasonal-cards');
  const status=article.querySelector('.seasonal-status');
  const button=article.querySelector('.seasonal-save');
  let revision=0, current=empty(), draft=empty(), dirty=false, saving=false;
  function render(){
    cards.replaceChildren(...THEMES.map(({id,name,date,className,preview})=>{
      const data=draft[id];const section=document.createElement('section');section.className=`seasonal-card ${className}`;
      section.innerHTML=`<div class="seasonal-card-heading"><div><span class="seasonal-swatch" aria-hidden="true"></span><h3>${name}</h3><small>${date} 전후 3일 · 매년 반복</small></div><label class="seasonal-toggle-label"><span>${data.enabled?'켜짐':'꺼짐'}</span><input class="seasonal-toggle" type="checkbox" aria-label="${name} 테마" ${data.enabled?'checked':''}></label></div><label class="seasonal-override-label"><input class="seasonal-override-toggle" type="checkbox" ${data.override?'checked':''}> 지정 연도 기간 수정</label><div class="seasonal-dates"><label>연도<input type="number" class="seasonal-year" min="2000" max="2100" value="${data.override?.year??kstYear()}"></label><label>시작일<input type="date" class="seasonal-start" value="${data.override?.startDate??''}"></label><label>종료일<input type="date" class="seasonal-end" value="${data.override?.endDate??''}"></label></div><p class="seasonal-help">기간은 한국시간 00:00부터 마지막 날 23:59까지입니다.</p>`;
      const image=document.createElement('img');image.className='seasonal-preview-image';image.src=`./assets/${preview}`;image.alt=`${name} 태블릿 로비 시안`;section.querySelector('.seasonal-card-heading').after(image);
      const toggle=section.querySelector('.seasonal-toggle');
      toggle.addEventListener('change',()=>{draft[id].enabled=toggle.checked;dirty=true;render();});
      const override=section.querySelector('.seasonal-override-toggle');
      const year=section.querySelector('.seasonal-year');const start=section.querySelector('.seasonal-start');const end=section.querySelector('.seasonal-end');
      const setOverride=()=>{draft[id].override=override.checked?{year:Number(year.value),startDate:start.value,endDate:end.value}:null;dirty=true;button.disabled=false;status.textContent='저장되지 않은 변경이 있습니다.';};
      override.addEventListener('change',()=>{if(override.checked&&!start.value){const y=Number(year.value);const [month,day]=centerOf(id,y)??[1,1];const center=new Date(Date.UTC(y,month-1,day));const fmt=d=>d.toISOString().slice(0,10);start.value=fmt(new Date(center.getTime()-3*86400000));end.value=fmt(new Date(center.getTime()+3*86400000));}setOverride();render();});
      [year,start,end].forEach(input=>input.addEventListener('change',setOverride));
      section.querySelector('.seasonal-dates').hidden=!data.override;
      return section;
    }));
    button.disabled=saving||!dirty;
  }
  function receive(document){
    if(dirty){status.textContent='다른 곳에서 설정이 변경됐습니다. 편집 내용을 저장하거나 서버를 다시 선택해 주세요.';return;}
    revision=Number.isSafeInteger(document?.revision)?document.revision:0;
    current=empty();for(const {id} of THEMES){const value=document?.themes?.[id];if(value&&typeof value.enabled==='boolean')current[id]={enabled:value.enabled,override:value.override??null};}
    draft=copy(current);status.textContent=document?'서버 설정을 불러왔습니다.':'아직 저장된 설정이 없습니다. 모든 테마가 꺼져 있습니다.';render();
  }
  function reset(){revision=0;current=empty();draft=empty();dirty=false;saving=false;status.textContent='서버 연결을 기다리는 중입니다.';render();}
  button.addEventListener('click',async()=>{
    if(saving||!dirty)return;
    for(const {id,name} of THEMES){const o=draft[id].override;if(o&&(!Number.isInteger(o.year)||!o.startDate||!o.endDate||o.endDate<o.startDate)){status.textContent=`${name} 날짜를 확인해 주세요.`;return;}}
    saving=true;render();status.textContent='저장 중입니다.';
    try{const response=await save({themes:copy(draft),expectedRevision:revision});revision=response.data.revision;current=copy(draft);dirty=false;status.textContent='저장했습니다. 적용 시각에 앱 화면이 자동으로 갱신됩니다.';}
    catch(error){status.textContent=`저장 실패: ${error.message??error}`;}
    finally{saving=false;render();}
  });
  reset();return {article,receive,reset,get dirty(){return dirty;}};
}
