// Flutter MosiBalancedText의 Preview용 동일 줄바꿈 계산기입니다.
// 실제 앱과 같은 단어 균형·최대 줄 수·85%까지의 글자 축소를 사용합니다.
const canvas = typeof document === 'undefined' ? null : document.createElement('canvas');
const context = canvas?.getContext('2d');

function fontString({size,weight,family}) {
  return `${weight} ${size}px "${family}"`;
}

function measure(value, style) {
  if (!context) return value.length * style.size * .55;
  context.font=fontString(style);
  return context.measureText(value).width;
}

function unitsFor(text, locale) {
  const spaced=text.trim().split(/\s+/);
  if(spaced.length>=2)return {values:spaced,separator:' '};
  if(locale?.startsWith('zh'))return {values:Array.from(text.trim()),separator:''};
  return {values:[text],separator:' '};
}

function visibleCount(value) {
  return Array.from(value.replace(/[\s\p{P}\p{S}]/gu,'')).length;
}

function invalidCjkBoundary(value) {
  const closing='，。！？、：；）】》”’';
  const opening='（【《“‘';
  return closing.includes(Array.from(value)[0]??'') || opening.includes(Array.from(value).at(-1)??'');
}

function balancedForWidth(text,{maxWidth,maxLines,style,locale}) {
  const units=unitsFor(text,locale);const values=units.values;
  if(values.length<2||measure(text,style)<=maxWidth)return measure(text,style)<=maxWidth?text:null;
  let best=null;
  const join=(start,end)=>values.slice(start,end).join(units.separator);
  const visit=(start,remaining,lines,counts)=>{
    if(remaining===1){
      const last=join(start,values.length);const candidate=[...lines,last];const candidateCounts=[...counts,values.length-start];
      const widths=candidate.map(line=>measure(line,style));
      if(widths.some(width=>width>maxWidth+.5))return;
      if(values.length>=4&&candidateCounts.some(count=>count===1))return;
      if(units.separator===''&&candidate.some(invalidCjkBoundary))return;
      const lengths=candidate.map(visibleCount);if(lengths.some(length=>length<=2))return;
      const averageWords=values.length/candidate.length;
      const wordImbalance=candidateCounts.reduce((score,count)=>score+(count-averageWords)**2,0);
      const average=widths.reduce((sum,width)=>sum+width,0)/widths.length;
      const raggedness=widths.reduce((score,width)=>score+(width-average)**2,0);
      if(!best||wordImbalance<best.wordImbalance||(wordImbalance===best.wordImbalance&&raggedness<best.raggedness))best={text:candidate.join('\n'),wordImbalance,raggedness};
      return;
    }
    const lastCut=values.length-remaining+1;
    for(let cut=start+1;cut<=lastCut;cut++){
      const line=join(start,cut);if(measure(line,style)>maxWidth+.5)break;
      visit(cut,remaining-1,[...lines,line],[...counts,cut-start]);
    }
  };
  for(let lineCount=2;lineCount<=Math.min(maxLines,values.length);lineCount++){best=null;visit(0,lineCount,[],[]);if(best)return best.text;}
  return null;
}

export function fitBalancedText(text,{maxWidth,maxLines,fontSize,fontWeight=400,locale='ko',family='IBM Plex Sans KR'}={}) {
  if(!text)return {text:'',scale:1};
  if(text.includes('\n')||maxLines===1)return {text,scale:1};
  const units=unitsFor(text,locale);if(units.values.length<2)return {text,scale:1};
  for(let percent=100;percent>=85;percent--){
    const scale=percent/100;
    const balanced=balancedForWidth(text,{maxWidth,maxLines,locale,style:{size:fontSize*scale,weight:fontWeight,family}});
    if(balanced)return {text:balanced,scale};
  }
  return {text,scale:.85};
}
