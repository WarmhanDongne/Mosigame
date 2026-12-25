import assert from 'node:assert/strict';
import test from 'node:test';
import {aggregateUsage, isKoreanTime, readOperationsUsage, upstreamMessage, usageQueries, usageRanges} from '../lib/operations/usage.js';

const admin = {auth:{uid:'operator',token:{operationsAdmin:true}},data:{days:7}};
function report(dimensions, metrics, data) {
 return {dimensionHeaders:dimensions.map(name=>({name})),metricHeaders:metrics.map(name=>({name})),
  metadata:{timeZone:'Asia/Seoul'},rowCount:data.length,
  rows:data.map(([dims,nums])=>({dimensionValues:dims.map(value=>({value})),
   metricValues:nums.map(value=>({value:String(value)}))}))};
}
const blank = () => [report([],['activeUsers'],[[[],[4]]]),
 report(['eventName','customEvent:game_id','customEvent:action','customEvent:source','customEvent:reason','customEvent:device_role'],
 ['eventCount','customEvent:duration_seconds','customEvent:player_count'],[]),
 ...['deviceCategory','operatingSystem','operatingSystemVersion','appVersion','mobileDeviceModel']
  .map(dim=>report([dim],['activeUsers'],[]))];
const fixture = () => {
 const result=blank();
 const add=(event,game,action,source,reason,device,count,duration=0,players=0)=>{
  result[1].rows.push({dimensionValues:[event,game,action,source,reason,device].map(value=>({value})),
   metricValues:[count,duration,players].map(value=>({value:String(value)}))});
  result[1].rowCount++;
 };
 add('session_start_custom','','','','','',3);
 add('session_end_custom','','','','','',2,80);
 add('game_start','final_call','','','','',2,0,8);
 add('game_finish','final_call','','','natural','',1,45);
 add('game_abandon','final_call','','','manual','',1,20);
 add('game_result_view','final_call','','','','',1);
 add('game_replay','final_call','','','','',1);
 add('game_replay_success','final_call','','','','',1);
 add('room_attempt','','join','qr','','',2);
 add('room_join','','','qr','','',1);
 add('room_action_failure','','join','qr','room_full','',1);
 add('tutorial_start','final_call','','automatic','','',1);
 add('tutorial_complete','final_call','','automatic','','',1);
 add('rulebook_open','final_call','','','','phone',2);
 add('rulebook_open','final_call','','','','tablet',1);
 return result;
};
const deps=(query,extra={})=>({projectId:'ban-pick-simulator',propertyId:'1234',
 reader:'usage@ban-pick-simulator.iam.gserviceaccount.com',
 now:()=>new Date('2026-12-16T02:00:00Z'),query,...extra});
test('complete KST days and telemetry filter are server selected',()=>{
 assert.deepEqual(usageRanges(7,new Date('2026-12-16T02:00:00Z')),
  [{startDate:'2026-12-09',endDate:'2026-12-15'},
   {startDate:'2026-12-02',endDate:'2026-12-08'}]);
 assert.equal(usageQueries({startDate:'2026-12-09',endDate:'2026-12-15'}).length,7);
 assert.equal(usageQueries({startDate:'x',endDate:'y'})[0].dimensionFilter.filter.stringFilter.value,'v1');
});
test('aggregate uses actual start, result, replay and duration events',()=>{
 const result=aggregateUsage(fixture());
 assert.equal(result.summary.activeUsers,4);
 assert.equal(result.summary.averageSessionDuration,40);
 assert.equal(result.games.final_call.averageDuration,32.5);
 assert.equal(result.games.final_call.averagePlayers,4);
 assert.equal(result.games.final_call.replaySelectionRate,1);
 assert.equal(result.rooms.join.successRate,.5);
 assert.equal(result.rooms.qrRate,1);
 assert.equal(result.tutorials[0].completionRate,1);
 assert.equal(result.games.final_call.phoneRulebookRate,2/3);
});
test('games added after launch are counted and unknown games are not',()=>{
 const reports=fixture();
 const add=(event,game,reason,count,duration=0,players=0)=>{
  reports[1].rows.push({dimensionValues:[event,game,'','',reason,''].map(value=>({value})),
   metricValues:[count,duration,players].map(value=>({value:String(value)}))});
  reports[1].rowCount++;
 };
 for(const game of ['eleven','yut']){
  add('game_start',game,'',4,0,24);
  add('game_finish',game,'natural',3,900);
 }
 add('game_start','not_a_game','',9,0,9);
 const {games}=aggregateUsage(reports);
 for(const game of ['eleven','yut']){
  assert.equal(games[game].completed,3);
  assert.equal(games[game].averagePlayers,6);
  assert.equal(games[game].averageDuration,300);
 }
 assert.equal(games.not_a_game,undefined);
 assert.equal(games.final_call.completed,1);
});
test('admin, project and input gates precede any query',async()=>{
 let called=0;
 const query=async()=>{called++;return [...fixture(),...blank()];};
 await assert.rejects(readOperationsUsage({data:{days:7}},deps(query)),{code:'unauthenticated'});
 await assert.rejects(readOperationsUsage({auth:{uid:'x',token:{}},data:{days:7}},deps(query)),{code:'permission-denied'});
 await assert.rejects(readOperationsUsage(admin,deps(query,{projectId:'unexpected'})),{code:'failed-precondition'});
 await assert.rejects(readOperationsUsage({...admin,data:{days:365}},deps(query)),{code:'invalid-argument'});
 assert.equal(called,0);
 const output=await readOperationsUsage(admin,deps(query));
 assert.equal(output.status,'ok');
 assert.equal(output.current.games.final_call.completed,1);
 assert.equal(called,1);
});
test('configured property and timezone are required',async()=>{
 const query=async()=>[...fixture(),...blank()];
 assert.equal((await readOperationsUsage(admin,deps(query,{propertyId:undefined}))).status,'not_configured');
 await assert.rejects(readOperationsUsage(admin,deps(query,{reader:'wrong@other.iam.gserviceaccount.com'})),{code:'failed-precondition'});
 const reports=await query();reports[0].metadata.timeZone='UTC';
 await assert.rejects(readOperationsUsage(admin,deps(async()=>reports)),{code:'failed-precondition'});
});
test('accepts the fixed-offset KST metadata returned by GA',async()=>{
 const reports=[...fixture(),...blank()];
 reports.forEach(report=>{report.metadata.timeZone='GMT+09:00';});
 const output=await readOperationsUsage(admin,deps(async()=>reports));
 assert.equal(output.timeZone,'Asia/Seoul');
});
test('names an unregistered custom definition without exposing other upstream text',()=>{
 const body=JSON.stringify({error:{message:'Did you mean cm360CreativeVersion? Field customEvent:telemetry_version is not a valid dimension.'}});
 assert.equal(upstreamMessage(body),'Analytics 속성에 맞춤 정의 telemetry_version 등록이 필요합니다.');
 assert.match(upstreamMessage('Field customEvent:duration_seconds is not a valid metric.'),/duration_seconds/);
 assert.equal(upstreamMessage('{"error":"secret detail"}'),'GA 설정·권한 또는 조회 제한을 확인해주세요.');
});
test('accepts every name GA uses for Korean time and reports any other zone',async()=>{
 const at=new Date('2026-12-25T00:00:00Z');
 for(const zone of ['Asia/Seoul','GMT+09:00','UTC+09:00','+09:00','Etc/GMT-9'])assert.equal(isKoreanTime(zone,at),true,zone);
 for(const zone of ['Etc/GMT+9','GMT-09:00','UTC','Europe/London','nowhere','',undefined])assert.equal(isKoreanTime(zone,at),false,String(zone));
 const reports=[...fixture(),...blank()];reports[3].metadata.timeZone='Europe/London';
 await assert.rejects(readOperationsUsage(admin,deps(async()=>reports)),/지금 값: Europe\/London/);
});
