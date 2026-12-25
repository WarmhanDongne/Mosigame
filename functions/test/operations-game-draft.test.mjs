import assert from 'node:assert/strict';
import test from 'node:test';
import {readFileSync} from 'node:fs';
const source=readFileSync('../public/operations/games.js','utf8');
const {GameDraft,flags}=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
test('draft keeps unsaved switches across snapshots and detects remote conflicts',()=>{
 const draft=new GameDraft();draft.receive([{id:'eleven',enabled:true,storeVisible:false}]);draft.set('eleven','enabled',false);
 draft.receive([{id:'eleven',enabled:true,storeVisible:false,name:'new title'}]);assert.equal(draft.changes[0].enabled,false);assert.equal(draft.conflicted,false);
 draft.receive([{id:'eleven',enabled:true,storeVisible:true}]);assert.equal(draft.conflicted,true);
 draft.receive([]);assert.equal(draft.conflicted,true);
});
test('returning switches to original value removes changes and snapshot objects stay unchanged',()=>{
 const row={id:'eleven'};const draft=new GameDraft();draft.receive([row]);draft.set('eleven','enabled',false);assert.deepEqual(row,{id:'eleven'});assert.deepEqual(draft.changes[0].expected,{enabled:true,storeVisible:false});draft.set('eleven','enabled',true);assert.equal(draft.changes.length,0);assert.deepEqual(flags(row),{enabled:true,storeVisible:false});
});
