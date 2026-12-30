import assert from 'node:assert/strict';
import test from 'node:test';
import {parseGameVisibilityChanges,saveOperationsGameVisibility} from '../lib/operations/game-visibility.js';
const change={id:'eleven',enabled:false,storeVisible:true,expected:{enabled:true,storeVisible:false}};
const request=(changes=[change])=>({auth:{uid:'admin',token:{operationsAdmin:true}},data:{changes}});
function database(records={eleven:{name:'일레븐',accessType:'paid',enabled:true,storeVisible:false,price:100}}){
 const writes=[];
 return {writes,records,collection:name=>({doc:id=>({name,id})}),runTransaction:async callback=>{
  const pending=[];
  await callback({getAll:async(...refs)=>refs.map(ref=>({exists:!!records[ref.id],data:()=>records[ref.id]})),update:(ref,patch)=>pending.push({ref,patch})});
  for(const write of pending){assert.equal(write.ref.name,'games');Object.assign(records[write.ref.id],write.patch);writes.push(write);}
 }};
}
test('requires authenticated operationsAdmin before database access',async()=>{
 for(const auth of [undefined,{uid:'user',token:{}},{uid:'user',token:{operationsAdmin:'true'}}]){
  const db=database();await assert.rejects(saveOperationsGameVisibility({...request(),auth},db,'ban-pick-simulator'),{code:auth?'permission-denied':'unauthenticated'});assert.equal(db.writes.length,0);
 }
});
test('rejects wrong project, malformed flags, duplicate and unsafe game IDs',async()=>{
 await assert.rejects(saveOperationsGameVisibility(request(),database(),'other-project'),{code:'failed-precondition'});
 for(const changes of [[],Array(51).fill(change),[change,change],[{...change,id:'../eleven'}],[{...change,enabled:'false'}],[{...change,expected:{enabled:true}}]])assert.throws(()=>parseGameVisibilityChanges({changes}),{code:'invalid-argument'});
});
test('saves only allowed visibility fields and preserves price, rule and access data',async()=>{
 const db=database();const result=await saveOperationsGameVisibility(request([{...change,price:0,accessType:'free'}]),db,'ban-pick-simulator');
 assert.deepEqual(result,{updated:1});assert.deepEqual(db.writes[0].patch,{enabled:false,storeVisible:true});assert.equal(db.records.eleven.price,100);assert.equal(db.records.eleven.accessType,'paid');
});
test('stale or deleted game aborts all changes without partial writes',async()=>{
 for(const records of [{eleven:{enabled:false,storeVisible:false}},{eleven:{enabled:true,storeVisible:false}}]){
  const db=database(records);const changes=[change,{...change,id:'missing'}];
  await assert.rejects(saveOperationsGameVisibility(request(changes),db,'project0000-ec01e'),{code:records.eleven.enabled?'not-found':'aborted'});assert.equal(db.writes.length,0);
 }
});
test('legacy missing flags match app defaults',async()=>{
 const db=database({eleven:{name:'legacy'}});await saveOperationsGameVisibility(request(),db,'ban-pick-simulator');assert.equal(db.records.eleven.enabled,false);assert.equal(db.records.eleven.storeVisible,true);
});
