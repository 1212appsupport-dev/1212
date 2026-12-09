const test=require('node:test'),assert=require('node:assert/strict');
const {matchesSearch,matchesAccountSearch,noticePayload}=require('../notification_events');
const item={title:'Combi baby stroller',category:'出行用品',tradeType:'sale',ageRange:'6-9 個月',station:'太古站',meetingStations:['太古','沙田'],publishedAt:'2026-12-07T00:00:00Z'};
test('literal matching includes filters, multiple locations and English aliases',()=>{
 assert.equal(matchesSearch({query:'baby stroller',trades:['sale'],station:'沙田'},item),true);
 assert.equal(matchesSearch({query:'travel gear',region:'香港',regionStations:['太古']},item),true);
 for(const search of [{query:'['},{query:'stroller',trades:['swap']},{query:'stroller',ages:['2-3 歲']},{query:'stroller',station:'東涌'},{query:''},{region:'九龍',query:'stroller'}])assert.equal(matchesSearch(search,item),false);
});
test('alerts exclude items posted before opt-in or before the search',()=>{
 const a={searchAlertsSince:'2026-12-06T00:00:00Z',recentSearches:[{query:'stroller',createdAt:'2026-12-06T12:00:00Z'}]};
 assert.equal(matchesAccountSearch(a,item),true);assert.equal(matchesAccountSearch(a,{...item,publishedAt:'2026-12-05'}),false);
 assert.equal(matchesAccountSearch({...a,searchAlertsSince:null},item),false);
 assert.equal(matchesAccountSearch({...a,recentSearches:[{query:'stroller',createdAt:'2026-12-08'}]},item),false);
});
test('push routes safely without product-interest or private-text leakage',()=>{
 const p=noticePayload({id:'search_match:item',kind:'search_match',targetId:'item',text:'Sensitive product'},'buyer','English');
 assert.deepEqual(p.data,{type:'listing',listingId:'item',recipientUserId:'buyer',notificationId:'search_match:item'});
 assert.equal(JSON.stringify(p).includes('Sensitive product'),false);
});
