const assert = require('node:assert/strict');

const project = 'demo-reloop-campus';
const bucket = 'demo-reloop-campus.appspot.com';
const documents = `projects/${project}/databases/(default)/documents`;
const firestore = `http://127.0.0.1:8080/v1/${documents}`;
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const storage = `http://127.0.0.1:9199/v0/b/${bucket}/o`;
const image = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jKl0AAAAASUVORK5CYII=',
  'base64',
);

async function request(url, options = {}, expectedStatus = 200) {
  const response = await fetch(url, {
    ...options,
    signal: AbortSignal.timeout(15_000),
  });
  if (response.status !== expectedStatus) {
    assert.equal(
      response.status,
      expectedStatus,
      `${options.method ?? 'GET'} ${new URL(url).pathname}: ${await response.text()}`,
    );
  }
  return response;
}

function postJson(body, headers = {}) {
  return {
    method: 'POST',
    headers: { ...headers, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  };
}

async function createGuest() {
  return authAccount('signUp', {});
}

async function authAccount(action, data, status = 200) {
  const response = await request(
    `${auth}/accounts:${action}?key=demo-reloop-campus-api-key`,
    postJson({ ...data, returnSecureToken: true }),
    status,
  );
  const result = await response.json();
  if (status !== 200) return result;
  const { localId, idToken } = result;
  assert.ok(localId && idToken, 'Auth Emulator returned a UID and ID token');
  return {
    uid: localId,
    token: idToken,
    firestore: { Authorization: `Bearer ${idToken}` },
    storage: { Authorization: `Firebase ${idToken}` },
  };
}

function writeDocument(path, values, serverTimestamps) {
  return {
    update: {
      name: `${documents}/${path}`,
      fields: Object.fromEntries(
        Object.entries(values).map(([key, value]) => [
          key,
          { stringValue: value },
        ]),
      ),
    },
    updateTransforms: serverTimestamps.map((fieldPath) => ({
      fieldPath,
      setToServerValue: 'REQUEST_TIME',
    })),
  };
}

function commit(user, write, status = 200) {
  return request(
    `${firestore}:commit`,
    postJson({ writes: Array.isArray(write) ? write : [write] }, user.firestore),
    status,
  );
}

function readDocument(path, user, status = 200) {
  return request(`${firestore}/${path}`, { headers: user.firestore }, status);
}

function uploadAvatar(user, path, contentType = 'image/png', status = 200) {
  const query = new URLSearchParams({ uploadType: 'media', name: path });
  return request(
    `${storage}?${query}`,
    {
      method: 'POST',
      headers: { ...user.storage, 'Content-Type': contentType },
      body: image,
    },
    status,
  );
}

async function verifyChat(seller,buyer,outsider,listing,track=()=>{}) {
  const members=[buyer.uid,seller.uid],id=[listing,...members].join('_'),room='chats/'+id;
  const prefs='users/'+seller.uid+'/chatPrefs/'+id,block='users/'+seller.uid+'/blocks/'+buyer.uid;
  const assertRead=async(path,user,expected)=> (await readDocument(path,user,expected)).json();
  function send(who,n,expected=200,extra={},files=[],text){
    const messageId='m'+String(n).padStart(19,'0'),msg=room+'/messages/'+messageId;
    const data={sender:who.uid,text:text??'ReLoop V2.5 test '+n};
    const header=writeDocument(room,{listing,messageId,...data},['at']);
    header.update.fields.members={arrayValue:{values:members.map(stringValue=>({stringValue}))}};
    for(const [i,fieldPath] of ['buyerCount','sellerCount'].entries()){
      header.updateTransforms.push({fieldPath,increment:{integerValue:members[i]===who.uid?'1':'0'}});
    }
    header.updateMask={fieldPaths:Object.keys(header.update.fields)};
    track(room);track(msg);
    const message=writeDocument(msg,data,['at']);
    Object.assign(message.update.fields,extra);
    return commit(who,[header,message,...files],expected);
  }
  await send(buyer,1);
  await send(seller,2);
  const first=room+'/messages/m'+String(1).padStart(19,'0');
  await readDocument(first,seller);
  await readDocument(first,outsider,403);
  await readDocument(room,outsider,403);
  await send(outsider,3,403);
  await send(buyer,1,403);
  const inbox=await request(firestore+':runQuery',postJson({structuredQuery:{
    from:[{collectionId:'chats'}],where:{fieldFilter:{field:{fieldPath:'members'},op:'ARRAY_CONTAINS',value:{stringValue:seller.uid}}}
  }},seller.firestore));
  assert.ok((await inbox.json()).some(r=>r.document?.name===documents+'/'+room));
  const pref=writeDocument(prefs,{},[]);
  pref.update.fields={muted:{booleanValue:true},hidden:{integerValue:'2'},seen:{integerValue:'1'}};
  track(prefs);await commit(seller,pref);
  await readDocument(prefs,buyer,403);
  await readDocument(first,buyer);
  await commit(buyer,pref,403);
  track(block);await commit(seller,writeDocument(block,{},['at']));
  await send(buyer,3,403);await send(seller,4,403);
  await commit(buyer,{delete:documents+'/'+block},403);
  await commit(seller,{delete:documents+'/'+block});
  await send(buyer,3);
  const head=(await assertRead(room,seller,200)).fields;
  assert.equal(head.buyerCount.integerValue,'2');assert.equal(head.sellerCount.integerValue,'1');
  const history=await request(firestore+'/'+room+':runQuery',postJson({structuredQuery:{
    from:[{collectionId:'messages'}],orderBy:[{field:{fieldPath:'at'},direction:'DESCENDING'}],limit:2
  }},buyer.firestore));
  const page=(await history.json()).filter(r=>r.document);
  assert.equal(page.length,2);
  assert.equal(page[0].document.fields.text.stringValue,'ReLoop V2.5 test 3');
  console.log('PASS chat A/B, inbox, page order, counters, duplicate rejection, private hide/mute, block/unblock, deny C');
  const mid=n=>'m'+String(n).padStart(19,'0');
  const photo=room+'/photos/'+mid(5),pic=room+'/messages/'+mid(5);
  const file=writeDocument(photo,{},[]);
  file.update.fields.bytes={bytesValue:image.toString('base64')};
  const yes={booleanValue:true},str=stringValue=>({stringValue});
  const picture={photo:yes,reply:str(mid(1))};
  await send(buyer,5,403,picture,[],'Ảnh riêng');
  const large=structuredClone(file);
  large.update.fields.bytes.bytesValue=Buffer.alloc(307201).toString('base64');
  await send(buyer,5,403,picture,[large],'Ảnh riêng');
  await send(buyer,5,200,picture,[file],'Ảnh riêng');
  await send(buyer,5,403,picture,[file],'Ảnh riêng');
  await readDocument(photo,seller);
  await readDocument(photo,outsider,403);
  const edit=(path,fields)=>{
    const w=writeDocument(path,{},[]);w.update.fields=fields;w.updateMask={fieldPaths:Object.keys(fields)};return w;
  };
  const react=edit(pic,{sellerReact:str('❤️'),pinned:yes});
  await commit(seller,react);
  await commit(buyer,edit(pic,{sellerReact:str('👍')}),403);
  await commit(outsider,react,403);
  await commit(seller,edit(pic,{text:str('changed')}),403);
  const presence=room+'/presence/'+seller.uid;
  const typing=writeDocument(presence,{},['typing']);
  typing.update.fields.seen=(await assertRead(pic,seller,200)).fields.at;
  await commit(seller,typing);
  await commit(buyer,typing,403);
  await readDocument(presence,buyer);
  await readDocument(presence,outsider,403);
  await commit(seller,writeDocument(block,{},['at']));
  await readDocument(photo,buyer,403);await readDocument(photo,seller,403);
  await readDocument(presence,buyer,403);
  await commit(seller,react,403);
  await commit(seller,{delete:documents+'/'+block});
  const tomb=writeDocument(pic,{sender:buyer.uid,text:'Tin nhắn đã thu hồi'},[]);
  tomb.update.fields.at=typing.update.fields.seen;tomb.update.fields.recalled=yes;
  const revoke=[tomb,edit(room,{text:str('Tin nhắn đã thu hồi')}),{delete:documents+'/'+photo}];
  await commit(seller,revoke,403);
  await commit(buyer,revoke.slice(0,2),403);
  await commit(buyer,revoke);
  await readDocument(photo,buyer,403);await commit(seller,react,403);
  await send(seller,6,403,{reply:str(mid(5))});
  await send(seller,6,403,{campus:campus(1)},[],'Khu C · VKU');
  await send(seller,6,200,{campus:campus()},[],'Khu C · VKU');
  await send(seller,7,403,{deal:str(mid(1))},[],'Đề nghị giao dịch');
  console.log('PASS private photo, size, retry, presence, block, reactions, pin, recall and campus');
  const appt='users/'+buyer.uid+'/appointments/123',alert='users/'+seller.uid+'/meetingAlerts/'+buyer.uid+'_123';
  track(appt);track(alert);
  for(const status of ['scheduled','cancelled']){
    const values={listing,when:'10:00',location:'ReLoop test',status};
    await commit(buyer,[writeDocument(appt,{...values,id:'123',sellerUid:seller.uid,title:'ReLoop test',price:'0',image:'',seller:'ReLoop',payment:'test',mode:'test'},[]),
      writeDocument(alert,{...values,buyer:buyer.uid,appointment:'123'},['at'])]);
    assert.equal((await assertRead(alert,seller,200)).fields.status.stringValue,status);
  }
  await readDocument(appt,seller,403);await readDocument(alert,outsider,403);
  console.log('PASS appointment alert scheduled/cancelled, private payment');
  const role='moderators/'+outsider.uid;
  await commit(outsider,writeDocument(role,{},[]),403);
  const reports=[];
  for(const [targetType,targetId] of [['listing',listing],['user',seller.uid],['conversation',id]]){
    const path='reports/check-'+buyer.uid+'-'+targetType;
    track(path);
    const values={reporterId:buyer.uid,targetType,targetId,status:'pending',reason:'other',details:'V2.5 automated test'};
    await commit(buyer,writeDocument(path,values,['createdAt']));
    await readDocument(path,seller,403);
    await readDocument(path,outsider,403);
    const review=writeDocument(path,{status:'resolved',reviewedBy:outsider.uid},['reviewedAt']);
    review.updateMask={fieldPaths:['status','reviewedBy']};
    await commit(outsider,review,403);
    reports.push(review);
  }
  if(project==='demo-reloop-campus'){
    const root={firestore:{Authorization:'Bearer owner'}};
    async function grant(...rights){
      const w=writeDocument(role,{},[]);
      for(const key of rights)w.update.fields[key]={booleanValue:true};
      await commit(root,w);
    }
    function audit(kind,target,action,write){
      const key=require('node:crypto').randomBytes(10).toString('hex');
      write.update.fields.adminEvent={stringValue:key};
      if(write.updateMask)write.updateMask.fieldPaths.push('adminEvent');
      return [write,writeDocument('adminLog/'+key,{kind,target,action,actor:outsider.uid,reason:'Xác minh'},['at'])];
    }
    await commit(root,writeDocument('adminStats/overview',{},[]));
    await readDocument('adminStats/overview',buyer,403);
    const query=(collectionId,status=200)=>request(firestore+':runQuery',postJson({structuredQuery:{
      from:[{collectionId,allDescendants:collectionId==='ownedListings'}],limit:3
    }},outsider.firestore),status);
    await grant('stats');
    for(const name of ['users','reports','ownedListings','adminLog','publicProfiles','suspensions'])await query(name,403);
    await commit(outsider,writeDocument('adminStats/overview',{},[]),403);
    await readDocument('adminStats/overview',outsider);
    await readDocument('reports/check-'+buyer.uid+'-listing',outsider,403);
    await grant('reports');
    await query('reports');
    await readDocument('reports/check-'+buyer.uid+'-listing',outsider);
    const reviews=reports.map(w=>audit('reports',w.update.name.split('/').pop(),'resolved',w));
    await commit(outsider,reviews[0],403);
    await grant('reports','review');
    await commit(outsider,reviews[0][0],403);
    for(const pair of reviews)await commit(outsider,pair);
    const log=reviews[0][1].update.name.split('/').slice(-2).join('/');
    await readDocument(log,outsider,403);
    await grant('audit');
    await readDocument(log,outsider);
    await commit(outsider,reviews[0][1],403);
    const item='users/'+seller.uid+'/ownedListings/'+listing;
    function moderate(hide){
      const w=writeDocument(item,{status:hide?'moderated':'active'},['updatedAt']);
      w.update.fields.published={booleanValue:!hide};
      w.updateMask={fieldPaths:['status','published']};
      return audit('listings',item,hide?'hide':'restore',w);
    }
    await commit(outsider,moderate(true),403);
    await grant('listings');
    await query('ownedListings');
    await commit(outsider,moderate(true)[0],403);
    await commit(outsider,moderate(true));
    await readDocument(item,buyer,403);
    const restore=moderate(false);
    await commit(seller,restore,403);
    await commit(outsider,restore);
    function lock(locked){
      const w=writeDocument('suspensions/'+seller.uid,{},[]);
      w.update.fields.locked={booleanValue:locked};
      return audit('accounts',seller.uid,locked?'lock':'unlock',w);
    }
    await commit(outsider,lock(true),403);
    await grant('accounts');
    await query('publicProfiles');
    await query('suspensions');
    await query('users',403);
    await commit(outsider,lock(true)[0],403);
    const bad=lock(true);
    bad[1].update.fields.reason.stringValue='   ';
    await commit(outsider,bad,403);
    await commit(outsider,lock(true));
    await readDocument(item,seller,403);
    await readDocument('suspensions/'+seller.uid,seller);
    const blockedWrite=writeDocument('reports/suspension-check',{reporterId:seller.uid,targetType:'listing',targetId:listing,status:'pending',reason:'other',details:'test'},['createdAt']);
    await commit(seller,blockedWrite,403);
    await commit(seller,lock(false),403);
    await commit(outsider,lock(false));
    await commit(seller,blockedWrite);
    await readDocument(item,seller);
    console.log('PASS V3.9 roles, report decision, audit, moderation, suspension and restoration');
    await readDocument(first,outsider,403);
  }
  console.log('PASS report queue, privacy, privileged review limited to emulator');
}

function landmark(id,lat,lng){
 return {mapValue:{fields:{id:{stringValue:id},latE6:{integerValue:String(lat)},lngE6:{integerValue:String(lng)}}}};
}
function campus(lat = 15974230) {
  return {mapValue:{fields:{id:{stringValue:'vku-c'},latE6:{integerValue:String(lat)},lngE6:{integerValue:'108253040'}}}};
}

async function verifyDeals(seller,b,c,template,track=()=>{}) {
 const random=()=>require('node:crypto').randomBytes(10).toString('hex');
 const str=stringValue=>({stringValue}),num=v=>({integerValue:String(v)}),time=hours=>({timestampValue:new Date(Date.now()+hours*3600000).toISOString()});
 const read=async(path,u)=> (await (await readDocument(path,u)).json()).fields;
 const listing='user-'+require('node:crypto').randomBytes(16).toString('hex');
 const item='users/'+seller.uid+'/ownedListings/'+listing;
 track(item);
 const seed=structuredClone(template);
 seed.update.name=documents+'/'+item;
 const fields=seed.update.fields;
 async function publish(mode){
  fields.exchangeModes.arrayValue.values=[str(mode)];
  fields.price=mode==='sell'?num(100000):{nullValue:null};
  fields.loanPeriod=str('7 ngày');fields.returnTerms=str('Trả nguyên vẹn');fields.swapFor=str('Sách');
  await commit(seller,seed);
 }
 async function start(u,mode){
  const id=random(),d={id,u};
  const data=await read(item,u);
  d.data={listing:str(listing),title:data.title,image:data.coverUrl,version:data.updatedAt,mode:str(mode),
    members:{arrayValue:{values:[str(u.uid),str(seller.uid)]}},payment:str(mode==='sell'?'cash':'none'),
    price:mode==='sell'?num(90000):num(0),note:str('Sách'),due:mode==='borrow'?time(72):{nullValue:null},place:str(''),meeting:{nullValue:null}};
  await act(d,u,'offered');
  return d;
 }
 async function act(d,u,state,extra={},expected=200,omitLock=false){
  const rev=Number(d.data.rev?.integerValue||0)+1;
  const data={...d.data,...extra,state:str(state),actor:str(u.uid),event:str(random()),rev:num(rev)};
  const writes=['deals/'+d.id,'deals/'+d.id+'/events/'+data.event.stringValue].map(path=>{
    track(path);const w=writeDocument(path,{},['at']);w.update.fields=data;return w;
  });
  if(!omitLock&&['accepted','completed','returned','cancelled'].includes(state)){
    const lock=state==='accepted',sold=state==='completed';
    const w=writeDocument(item,{status:lock?'hidden':sold?'sold':'active'},['updatedAt']);
    if(lock)w.update.fields.hold=str(d.id);
    w.update.fields.published={booleanValue:!lock&&!sold};
    w.updateMask={fieldPaths:['hold','published','status']};
    writes.push(w);
  }
  const r=await fetch(firestore+':commit',postJson({writes},u.firestore));
  if(expected!==0)assert.equal(r.status,expected,modeLabel(d)+' '+state+' '+(await r.text()));
  if(r.ok)d.data=data;
  return r.status;
 }
 function modeLabel(d){return d.data.mode.stringValue;}
 const schedule=()=>({place:str('Thư viện'),meeting:time(2)});
 await publish('sell');
 if(firestore.startsWith('http://127.0.0.1:8080/')){
  const id=random(), path='wanted/'+id;
  const w=writeDocument(path,{owner:b.uid,title:'Đèn',details:'',mode:'sell',category:'Nội thất',place:'Khu C · VKU',status:'open'},['createdAt','at']);
  const d=w.update.fields;
  Object.assign(d,{rev:num(1),point:campus(),expires:time(-1),budget:num(90000)});
  await commit(b,w,403);
  d.expires=time(24);
  await commit(c,w,403);
  await commit(b,w);
  const p='wantedSuggestions/'+id+'_'+seller.uid+'_'+listing;
  const suggestion=writeDocument(p,{want:id,recipient:b.uid,seller:seller.uid,listing},['at']);
  const a=suggestion.update.fields;
  a.rev=num(1);
  await commit(seller,suggestion,403);
  w.updateTransforms.shift();
  d.createdAt=(await read(path,b)).createdAt;
  d.rev=num(2);d.budget=num(100000);
  await commit(c,w,403);
  await commit(b,w);
  await commit(seller,suggestion,403);
  a.rev=num(2);
  await commit(c,suggestion,403);
  await commit(seller,suggestion);
  await commit(seller,suggestion,403);
  await readDocument(p,b);
  await readDocument(p,c,403);
  d.rev=num(3);d.status=str('found');
  await commit(b,w);
  a.rev=num(3);
  await commit(seller,suggestion,403);
  d.rev=num(4);d.status=str('open');
  await commit(b,w,403);
  const aged=structuredClone(w);
  aged.update.fields.expires=time(-1);
  await request(firestore+':commit',postJson({writes:[aged]},{Authorization:'Bearer owner'}));
  a.rev=num(4);
  await commit(seller,suggestion,403);
  console.log('PASS V3.8 wanted ownership, budget, revision, privacy, duplicate, found and expired');
 }
 const x=await start(b,'sell'),y=await start(c,'sell');
 // Start a new chat with a photo, then reference a valid deal and reject the other buyer's deal.
 const room='chats/'+[listing,b.uid,seller.uid].join('_');
 const members=x.data.members;
 function postCard(messageId,text,extra,withFile=false){
   const header=writeDocument(room,{listing,messageId,text,sender:b.uid},['at']);
   header.update.fields.members=members;
   header.updateMask={fieldPaths:Object.keys(header.update.fields)};
   header.updateTransforms.push({fieldPath:'buyerCount',increment:num(1)},{fieldPath:'sellerCount',increment:num(0)});
   const msg=writeDocument(room+'/messages/'+messageId,{text,sender:b.uid},['at']);
   Object.assign(msg.update.fields,extra);
   const batch=[header,msg];
   if(withFile){
     const img=writeDocument(room+'/photos/'+messageId,{},[]);
     img.update.fields.bytes={bytesValue:image.toString('base64')};
     batch.push(img);
   }
   return batch;
 }
 const firstId=random(), dealId=random();
 const firstBatch=postCard(firstId,'Ảnh riêng',{photo:{booleanValue:true}},true);
 await commit(b,firstBatch);
 await readDocument(room+'/photos/'+firstId,seller);
 await readDocument(room+'/photos/'+firstId,c,403);
 await commit(b,postCard(dealId,'Đề nghị giao dịch',{deal:str(y.id)}),403);
 await commit(b,postCard(dealId,'Đề nghị giao dịch',{deal:str(x.id),reply:str(firstId)}));
 await commit(b,firstBatch,403);
 const staleMsg=await read(room+'/messages/'+firstId,b);
 const retract=writeDocument(room+'/messages/'+firstId,{sender:b.uid,text:'Tin nhắn đã thu hồi'},[]);
 Object.assign(retract.update.fields,{recalled:{booleanValue:true},at:staleMsg.at});
 await commit(b,[retract,{delete:documents+'/'+room+'/photos/'+firstId}]);
 assert.equal((await read(room,seller)).messageId.stringValue,dealId);
 assert.equal((await read(room+'/messages/'+dealId,seller)).reply.stringValue,firstId);
 for(let i=0;i<31;i++)await commit(b,postCard(random(),'Trang '+i,{}));
 const historyPage=async offset=>(await (await request(firestore+'/'+room+':runQuery',postJson({structuredQuery:{
   from:[{collectionId:'messages'}],orderBy:[{field:{fieldPath:'at'},direction:'DESCENDING'}],limit:30,offset
 }},seller.firestore))).json()).filter(r=>r.document).map(r=>r.document);
 assert.equal((await historyPage(0)).length,30);
 const older=await historyPage(30);
 assert.equal(older.length,3);
 assert.equal(older.at(-1).fields.recalled.booleanValue,true);
 assert.equal(older.at(-2).fields.reply.stringValue,firstId);
 console.log('PASS first photo, replay, deal membership, old recall and quoted message across 30-message page');
 await readDocument('deals/'+x.id,c,403);
 await act(x,b,'accepted',{},403);
 await act(x,seller,'accepted',{},403,true);
 const results=await Promise.all([act(x,seller,'accepted',{},0),act(y,seller,'accepted',{},0)]);
 assert.deepEqual(results.sort(),[200,403]);
 const winner=x.data.state.stringValue==='accepted'?x:y;
 await commit(seller,seed,403);
 const pointMeeting = {...schedule(), place:str('Khu C · VKU'),campusPoint:campus()};
 await act(winner,winner.u,'proposed',{...pointMeeting,campusPoint:campus(1)},403);
 await act(winner,winner.u,'proposed',pointMeeting);
 for(const u of [winner.u,seller]) assert.deepEqual((await read('deals/'+winner.id,u)).campusPoint,campus());
 await act(winner,winner.u,'scheduled',{},403);
 await act(winner,seller,'scheduled');
 const dorm=landmark('vku-dorm-north',15973931,108251904);
 await act(winner,seller,'proposed',{...schedule(),place:str('KTX VKU · Lối phía bắc'),campusPoint:dorm});
 for(const u of [winner.u,seller])assert.deepEqual((await read('deals/'+winner.id,u)).campusPoint,dorm);
 await act(winner,winner.u,'scheduled');
 await act(winner,winner.u,'cancelled');
 assert.equal((await read(item,seller)).published.booleanValue,true);
 await act(winner,seller,'accepted',{},403);
 const z=await start(b,'sell');
 await act(z,seller,'counter',{price:num(95000)});
 await act(z,seller,'accepted',{},403);
 await act(z,b,'accepted');
 await act(z,b,'proposed',schedule());
 await act(z,seller,'scheduled');
 await act(z,b,'completed',{},403);
 await act(z,seller,'handed');
 function feedback(d,author,target,side,stars=5){
  const review='reviews/'+d.id+'_'+side,score='publicProfiles/'+target.uid+'/scores/'+d.id;
  track(review);track(score);
  const pair=[writeDocument(review,{deal:d.id,author:author.uid,target:target.uid,note:'Test'},['at']),writeDocument(score,{},[])];
  for(const w of pair)w.update.fields.stars=num(stars);
  return pair;
 }
 const pair=feedback(z,b,seller,'buyer');
 await commit(b,pair,403);
 const stale=structuredClone(z);
 const code=()=>require('node:crypto').randomBytes(24).toString('hex');
 const proof=value=>({handoffCode:str(value)});
 async function issue(d,user,value=code(),status=200){
   const paths=['deals/'+d.id+'/handoff/current','deals/'+d.id+'/tickets/'+value];
   const writes=paths.map((path,i)=>{
     track(path);
     const w=writeDocument(path,i?{}:{code:value},['at']);
     w.update.fields.rev=d.data.rev;
     return w;
   });
   await commit(user,writes,status);
   return value;
 }
 const path='deals/'+z.id;
 await issue(z,b,code(),403);
 await issue(z,c,code(),403);
 const old=await issue(z,seller);
 await readDocument(path+'/handoff/current',b,403);
 await readDocument(path+'/tickets/'+old,c,403);
 await readDocument(path+'/tickets/'+old,b);
 await request(firestore+'/'+path+'/tickets',{headers:b.firestore},403);
 if(firestore.startsWith('http://127.0.0.1:8080/')){
   const aged=writeDocument(path+'/handoff/current',{code:old},[]);
   aged.update.fields.rev=z.data.rev;aged.update.fields.at=time(-1);
   await request(firestore+':commit',postJson({writes:[aged]},{Authorization:'Bearer owner'}));
   await act(z,b,'completed',proof(old),403);
 }
 const live=await issue(z,seller);
 await issue(z,seller,old,403);
 await readDocument(path+'/tickets/'+old,b,403);
 await act(z,b,'completed',proof(old),403);
 await act(z,b,'completed',proof(code()),403);
 await act(z,c,'completed',proof(live),403);
 await act(z,seller,'completed',proof(live),403);
 await act(z,b,'completed',proof(live),403,true);
 await act(z,b,'completed',proof(live));
 await act(stale,b,'completed',proof(live),403);
 await issue(z,seller,code(),403);
 console.log('PASS QR ownership, exact get, expiry fixture, rotation, one-time receipt');
 await act(stale,b,'completed',{},403);
 await commit(b,pair[0],403);
 await commit(b,pair[1],403);
 await commit(b,feedback(z,b,seller,'buyer',6),403);
 await commit(b,feedback(z,b,b,'buyer'),403);
 await commit(c,feedback(z,c,seller,'buyer'),403);
 await commit(winner.u,feedback(winner,winner.u,seller,'buyer'),403);
 await commit(b,pair);
 await commit(b,pair,403);
 await commit(seller,feedback(z,seller,b,'seller',4));
 await readDocument('reviews/'+z.id+'_buyer',seller);
 await readDocument('reviews/'+z.id+'_buyer',c,403);
 await readDocument('publicProfiles/'+seller.uid+'/scores/'+z.id,c);
 for(const kind of ['support','deal']){
  const path='reports/'+random();track(path);
  const ticket=writeDocument(path,{targetType:kind,targetId:kind==='support'?b.uid:z.id,reason:'other',details:'Test issue',status:'pending',reporterId:b.uid},['createdAt']);
  await commit(b,ticket);
  await readDocument(path,seller,403);
  const invalid='reports/'+random();track(invalid);
  ticket.update.name=documents+'/'+invalid;ticket.update.fields.reporterId=str(c.uid);
  await commit(c,ticket,403);
 }
 console.log('PASS both reviews, unique scores, private notes, support and deal issues');
 assert.equal((await read(item,seller)).status.stringValue,'sold');
 for(const who of [b,seller]){
  const doc=await read('deals/'+z.id,who);
  assert.equal(doc.state.stringValue,'completed');
  const history=await request(firestore+'/deals/'+z.id+':runQuery',postJson({structuredQuery:{from:[{collectionId:'events'}],orderBy:[{field:{fieldPath:'rev'},direction:'ASCENDING'}]}},who.firestore));
  const events=(await history.json()).filter(r=>r.document);
  assert.deepEqual(events.map(r=>r.document.fields.state.stringValue),['offered','counter','accepted','proposed','scheduled','handed','completed']);
 }
 await readDocument('deals/'+z.id+'/events/'+z.data.event.stringValue,c,403);
 await commit(b,{delete:documents+'/deals/'+z.id+'/events/'+z.data.event.stringValue},403);
 console.log('PASS concurrent holds, reschedule/cancel, counter, cash, duplicate confirmation, private immutable history');
 const green=u=>'green/'+u.uid;
 function account(u,total,last='',entry='',label=''){
   const w=writeDocument(green(u),{last,entry,label},[]);
   w.update.fields.points=num(total);return w;
 }
 function claim(u,id,delta){
   const w=writeDocument(green(u)+'/receipts/'+id,{},[]);
   w.update.fields.points=num(delta);return w;
 }
 const board=(key,total,label='')=>{
   const w=writeDocument('greenBoard/'+key,{label},[]);w.update.fields.points=num(total);return w;
 };
 const remove=key=>({delete:documents+'/greenBoard/'+key});
 const one=random(),two=random();
 await commit(b,account(b,10,z.id),403);
 await commit(b,[account(b,25,z.id),claim(b,z.id,25)],403);
 await commit(c,[account(c,10,z.id),claim(c,z.id,10)],403);
 await commit(b,[account(b,10,z.id),claim(b,z.id,10)]);
 await commit(b,[account(b,20,z.id),claim(b,z.id,10)],403);
 await commit(seller,[account(seller,10,z.id),claim(seller,z.id,10)]);
 await readDocument(green(b),c,403);
 await readDocument(green(b)+'/receipts/'+z.id,seller,403);
 await commit(c,board(one,999),403);
 await commit(b,[account(b,10,z.id,one),board(one,10)]);
 assert.deepEqual(await read('greenBoard/'+one,c),{points:num(10),label:str('')});
 await commit(c,remove(one),403);
 await commit(c,[account(c,0,'',one),board(one,0)],403);
 await commit(b,board(one,999),403);
 await commit(b,account(b,10,z.id),403);
 await commit(b,[account(b,10,z.id,two,'Lá'),remove(one),board(two,10,'Lá')]);
 await readDocument('greenBoard/'+one,c,404);
 await commit(b,[account(b,10,z.id),remove(two)]);
 await readDocument('greenBoard/'+two,c,404);
 console.log('PASS green points: historical credit, duplicate, forgery, private receipts, anonymous board, rotate and withdraw');
 const active=random();
 await commit(seller,[account(seller,10,z.id,active),board(active,10)]);
 await readDocument(green(seller)+'/receipts/'+winner.id,seller,404);
 await request(firestore+'/'+green(seller)+'/receipts',{headers:seller.firestore});
 await request(firestore+':runQuery',postJson({structuredQuery:{from:[{collectionId:'greenBoard'}],orderBy:[{field:{fieldPath:'points'},direction:'DESCENDING'}]}},c.firestore));
 await commit(seller,[account(seller,20,winner.id,active),claim(seller,winner.id,10),board(active,20)],403);
 let total=10;
 for(const mode of ['borrow','giveAway','swap']){
  await publish(mode);
  const d=await start(b,mode);
  if(mode==='giveAway')await act(d,seller,'counter',{price:num(10)},403);
  if(mode==='swap')await act(d,seller,'counter',{note:str('Ghế')});
  await act(d,mode==='swap'?b:seller,'accepted');
  if(mode==='borrow')await act(d,b,'proposed',{...schedule(),meeting:time(96)},403);
  await act(d,b,'proposed',schedule());
  await act(d,seller,'scheduled');
  await act(d,seller,'handed');
  if(mode==='borrow'){
    await commit(seller,[account(seller,25,d.id),claim(seller,d.id,15)],403);
    const loan=await issue(d,seller);await act(d,b,'borrowed',proof(loan));await commit(b,feedback(d,b,seller,'buyer'),403);await act(d,b,'returning');await act(d,b,'returned',{},403);await act(d,seller,'returned');
    assert.equal((await read(item,seller)).published.booleanValue,true);
  }else if(mode==='giveAway'){
    const key=await issue(d,seller);
    const contenders=[structuredClone(d),structuredClone(d),structuredClone(d)];
    const race=await Promise.all(contenders.map((copy,i)=>act(copy,b,'completed',i===0?{}:proof(key),0)));
    assert.equal(race.filter(status=>status===200).length,1,JSON.stringify(race));
    assert.ok(race.every(status=>[200,403,409].includes(status)),JSON.stringify(race));
    await act(d,b,'completed',proof(key),403);
    const final=await read('deals/'+d.id,b);
    assert.equal(final.state.stringValue,'completed');
    assert.equal(+final.rev.integerValue,+d.data.rev.integerValue+1);
    console.log('PASS QR vs QR vs manual race');
  }else await act(d,b,'completed');
  const delta=mode==='giveAway'?25:15;
  total+=delta;
  await commit(seller,[account(seller,total,d.id,active),claim(seller,d.id,delta)],403);
  await commit(seller,[account(seller,total,d.id,active),claim(seller,d.id,delta),board(active,total)]);
  assert.deepEqual((await read('greenBoard/'+active,c)).points,num(total));
  await commit(b,[account(b,10+delta,d.id),claim(b,d.id,delta)],mode==='swap'?200:403);
  assert.deepEqual((await read(green(seller),seller)).points,num(total));
 }
 await publish('sell');
 const rejected=await start(b,'sell');
 await act(rejected,seller,'rejected');
 await act(rejected,seller,'accepted',{},403);
 await commit(c,[account(c,0,'',one),board(one,0)]);
 await commit(c,[account(c,0),remove(one)]);
 console.log('PASS synchronized live ranking, zero-point entry, canceled deal excluded');
 console.log('PASS loan due/return, free gift, swap, rejection');
}

async function main() {
  const owner = await createGuest();
  const other = await createGuest();
  assert.notEqual(owner.uid, other.uid);
  console.log(`PASS Anonymous Auth: ${owner.uid} / ${other.uid}`);

  const path = `users/${owner.uid}`;
  const profile = {
    displayName: 'Khách kiểm thử',
    university: 'ReLoop Campus',
    dorm: '',
    bio: '',
    avatarUrl: '',
  };
  const timestamps = ['createdAt', 'updatedAt'];
  await commit(owner, writeDocument(path, profile, timestamps));
  const legacyPath = `users/${other.uid}`;
  const legacy = writeDocument(legacyPath, profile, []);
  legacy.update.fields.createdAt = { nullValue: null };
  await commit({ firestore: { Authorization: 'Bearer owner' } }, legacy);
  await commit(other, writeDocument(legacyPath, profile, timestamps));
  const migrated = (await (await readDocument(legacyPath, other)).json()).fields;
  assert.ok(migrated.createdAt.timestampValue);
  await commit(other, writeDocument(legacyPath, profile, timestamps), 403);
  const missingCreatedAt = writeDocument(legacyPath, profile, []);
  await commit({ firestore: { Authorization: 'Bearer owner' } }, missingCreatedAt);
  await commit(other, writeDocument(legacyPath, profile, timestamps));
  const original = (await (await readDocument(path, owner)).json()).fields;

  const avatarPath = `${path}/avatar/smoke.png`;
  const avatarResponse = await uploadAvatar(owner, avatarPath);
  const { downloadTokens } = await avatarResponse.json();
  assert.ok(downloadTokens, 'Storage Emulator returned a download token');
  const avatarObject = `${storage}/${encodeURIComponent(avatarPath)}`;
  const avatarUrl = `${avatarObject}?alt=media&token=${encodeURIComponent(downloadTokens)}`;

  const updated = { ...profile, displayName: 'Khách đã cập nhật', avatarUrl };
  const update = writeDocument(path, updated, ['updatedAt']);
  update.updateMask = { fieldPaths: Object.keys(updated) };
  const publicPath = `publicProfiles/${owner.uid}`;
  const publicProfile = writeDocument(publicPath, {
    displayName: updated.displayName, avatarUrl, university: '',
  }, []);
  await commit(owner, [update, publicProfile]);

  const saved = (await (await readDocument(path, owner)).json()).fields;
  assert.equal(saved.displayName.stringValue, updated.displayName);
  assert.equal(saved.avatarUrl.stringValue, avatarUrl);
  assert.equal(saved.createdAt.timestampValue, original.createdAt.timestampValue);
  const downloaded = await request(saved.avatarUrl.stringValue);
  assert.deepEqual(Buffer.from(await downloaded.arrayBuffer()), image);
  console.log('PASS Profile and avatar persisted and read back');
  const publicView = (await (await readDocument(publicPath, other)).json()).fields;
  assert.equal(publicView.avatarUrl.stringValue, avatarUrl);
  assert.equal(publicView.university.stringValue, '');
  assert.equal(publicView.bio, undefined);
  await readDocument(publicPath, { firestore: {} }, 403);
  await commit(other, publicProfile, 403);
  const fakeVerification = structuredClone(publicProfile);
  fakeVerification.update.fields.studentVerified = { booleanValue: true };
  await commit(owner, fakeVerification, 403);
  await commit({ firestore: { Authorization: 'Bearer owner' } }, fakeVerification);
  const hiddenAvatar = structuredClone(publicProfile);
  hiddenAvatar.update.fields.avatarUrl = { stringValue: '' };
  hiddenAvatar.updateMask = { fieldPaths: ['avatarUrl'] };
  const hide = structuredClone(update);
  hide.update.fields.showAvatar = { booleanValue: false };
  hide.updateMask.fieldPaths.push('showAvatar');
  await commit(owner, [hide, hiddenAvatar]);
  const afterHide = (await (await readDocument(publicPath, other)).json()).fields;
  assert.equal(afterHide.avatarUrl.stringValue, '');
  assert.ok(afterHide.studentVerified.booleanValue);
  await commit(owner, { ...publicProfile, updateMask: { fieldPaths: ['avatarUrl'] } }, 403);
  const inconsistentPrivate = structuredClone(update);
  inconsistentPrivate.update.fields.showAvatar = { booleanValue: true };
  inconsistentPrivate.updateMask.fieldPaths.push('showAvatar');
  await commit(owner, inconsistentPrivate, 403);
  await request(avatarObject, { headers: other.storage }, 403);

  const email = `reloop-${Date.now()}@example.test`;
  const password = 'Emulator-only-26!';
  const linked = await authAccount('update', { idToken: owner.token, email, password });
  assert.equal(linked.uid, owner.uid);
  const collision = await authAccount('update', {
    idToken: other.token, email, password,
  }, 400);
  assert.equal(collision.error.message, 'EMAIL_EXISTS');
  const freshLogin = await authAccount('signInWithPassword', { email, password });
  assert.equal(freshLogin.uid, owner.uid);
  const reloaded = (await (await readDocument(path, freshLogin)).json()).fields;
  assert.equal(reloaded.displayName.stringValue, updated.displayName);
  assert.deepEqual(Buffer.from(await (await request(reloaded.avatarUrl.stringValue)).arrayBuffer()), image);
  await request(`${auth}/accounts:sendOobCode?key=demo-reloop-campus-api-key`,
    postJson({ requestType: 'PASSWORD_RESET', email }));
  const codes = await (await request(`http://127.0.0.1:9099/emulator/v1/projects/${project}/oobCodes`)).json();
  const reset = codes.oobCodes.find((item) => item.email === email && item.requestType === 'PASSWORD_RESET');
  assert.ok(reset?.oobCode);
  const newPassword = 'Emulator-only-new-26!';
  await request(`${auth}/accounts:resetPassword?key=demo-reloop-campus-api-key`,
    postJson({ oobCode: reset.oobCode, newPassword }));
  const recovered = await authAccount('signInWithPassword', { email, password: newPassword });
  assert.equal(recovered.uid, owner.uid);
  console.log('PASS Guest upgrade, duplicate email, second sign-in and password recovery');

  const favoritePath = `${path}/savedListings/lamp-led`;
  await commit(recovered, writeDocument(favoritePath, {}, ['savedAt']));
  await readDocument(favoritePath, other, 403);
  await commit(other, writeDocument(favoritePath, {}, ['savedAt']), 403);
  const listingPath = `${path}/ownedListings/user-${require("node:crypto").randomBytes(16).toString("hex")}`;
  const ownedListing = writeDocument(listingPath, {
    ownerId: owner.uid, title: 'Tin kiểm thử', status: 'active',
    description: 'Đăng bằng tài khoản kiểm thử', category: 'Nội thất',
    condition: 'good', conditionLabel: 'Còn tốt', location: 'Thư viện',
    swapFor:'', loanPeriod:'',returnTerms:'',coverUrl:'assets/v2/lamp.webp',
  }, ['updatedAt']);
  Object.assign(ownedListing.update.fields, {
    published:{booleanValue:true},
    availability:{arrayValue:{values:[{stringValue:'08:00 – 10:00'}]}},
    imagePaths:{arrayValue:{values:[{stringValue:'assets/v2/lamp.webp'},{stringValue:'assets/v2/chair.webp'}]}},
    imageUrls:{arrayValue:{values:[{stringValue:'assets/v2/lamp.webp'},{stringValue:'assets/v2/chair.webp'}]}},
    price: { integerValue: '100000' },
    exchangeModes: { arrayValue: { values: [{ stringValue: 'sell' }] } },
    distanceKm: { doubleValue: 0.4 },
    createdAt: { integerValue: String(Date.now()) },
    conditionDetail: { mapValue: { fields: {
      functionality: { stringValue: 'Tốt' }, appearance: { stringValue: 'Còn đẹp' },
      accessories: { stringValue: '' }, cleanliness: { stringValue: 'Sạch' },
      score: { integerValue: '4' },
    } } },
  });
  const mapped = structuredClone(ownedListing);
  mapped.update.fields.campusPoint=campus();
  await commit(recovered,mapped,403);
  mapped.update.fields.location.stringValue='Khu C · VKU';
  await commit(recovered,mapped);
  assert.deepEqual((await (await readDocument(listingPath,other)).json()).fields.campusPoint,campus());
  for(const [id,label,lat,lng] of [
    ['vku-ka','Khu K · Tòa A',15974591,108252280],
    ['vku-kb','Khu K · Tòa B',15974569,108253023],
    ['vku-c','Khu K · Tòa C',15974230,108253040],
    ['vku-kd','Khu K · Tòa D',15975568,108253015],
    ['vku-e','Khu K · Tòa E',15975570,108252270],
    ['vku-e','Khu E · VKU',15975570,108252270],
    ['vku-v-gate','Cổng khu V · Tòa A',15972914,108249943],
    ['vku-dorm-north','KTX VKU · Lối phía bắc',15973931,108251904],
    ['vku-bus','Bến xe buýt Việt Hàn',15973930,108254210],
  ]){
    mapped.update.fields.location.stringValue=label;
    mapped.update.fields.campusPoint=landmark(id,lat,lng);
    await commit(recovered,mapped);
    assert.deepEqual((await (await readDocument(listingPath,other)).json()).fields.campusPoint,landmark(id,lat,lng));
    mapped.update.fields.campusPoint=landmark(id,lat+1,lng);
    await commit(recovered,mapped,403);
  }
  mapped.update.fields.campusPoint=campus(1);
  await commit(recovered,mapped,403);
  console.log('PASS shared VKU listing, denied mismatched label and arbitrary coordinates');
  const photoTest = structuredClone(ownedListing);
  for(const [source,expected] of [
    ['file:///sdcard/test.jpg',403],
    ['https://res.cloudinary.com/wcczxccd/image/upload/v1797123332/rqjhwr8qbs9aytycaw6n.jpg',200],
    ['http://10.0.2.2:9199/v0/b/demo-reloop-campus.appspot.com/o/test.jpg',200],
  ]){
    photoTest.update.fields.imageUrls.arrayValue.values[1].stringValue=source;
    await commit(recovered,photoTest,expected);
  }
  await commit(recovered, ownedListing);
  await readDocument(listingPath, recovered);
  const fields=ownedListing.update.fields;
  fields.cardColor={stringValue:'#000000'};
  await commit(recovered,ownedListing,403);
  fields.cardColor.stringValue='#D9F1D8';
  await commit(recovered,ownedListing);
  assert.equal((await feed())[0].document.fields.cardColor.stringValue,'#D9F1D8');
  async function feed(){
    const result=await request(firestore+':runQuery',postJson({structuredQuery:{
      from:[{collectionId:'ownedListings',allDescendants:true}],
      orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit:13,
      where:{fieldFilter:{field:{fieldPath:'published'},op:'EQUAL',value:{booleanValue:true}}}
    }},other.firestore));
    return (await result.json()).filter(r=>r.document?.name===ownedListing.update.name);
  }
  await commit(recovered,ownedListing);
  assert.equal((await feed()).length,1);
  await readDocument(listingPath, other);
  const home = 'users/'+other.uid+'/discovery/home';
  const listing = listingPath.split('/').pop();
  const interest = 'interest/'+listing;
  function resetDiscovery(enabled){
    const w=writeDocument(home,{},['since','at']);
    Object.assign(w.update.fields,{enabled:{booleanValue:enabled},events:{arrayValue:{values:[]}}});
    return w;
  }
  await commit(other,resetDiscovery(true));
  const history=(await (await readDocument(home,other)).json()).fields;
  await readDocument(home,recovered,403);
  await commit(recovered,resetDiscovery(false),403);
  const view=writeDocument(home,{},['at']);
  Object.assign(view.update.fields,{since:history.since,enabled:history.enabled,events:{arrayValue:{values:[
    {mapValue:{fields:{kind:{stringValue:'view'},id:{stringValue:listing}}}}
  ]}}});
  const bump=writeDocument(interest,{seller:owner.uid},['at']);
  bump.update.fields.count={integerValue:'1'};
  await commit(other,bump,403);
  await commit(other,[view,bump]);
  await readDocument(interest,recovered);
  await commit(other,[view,bump],403);
  bump.update.fields.count.integerValue='2';
  await commit(other,[view,bump]);
  await commit(other,resetDiscovery(false));
  await commit(other,view,403);
  await commit(other,resetDiscovery(true));
  await commit(other,view,403);
  console.log('PASS Private discovery, atomic public totals, opt-out and stale writes');
  await verifyChat(recovered,other,await createGuest(),listingPath.split('/').pop());
  await verifyDeals(recovered,other,await createGuest(),ownedListing);
  const buyerEmail = 'buyer-'+other.uid.toLowerCase()+'@example.com';
  const buyer = await authAccount('update',{idToken:other.token,email:buyerEmail,password});
  const favorite = 'users/'+buyer.uid+'/savedListings/'+listingPath.split('/').pop();
  await commit(buyer,writeDocument(favorite,{},['savedAt']));
  const returning = await authAccount('signInWithPassword',{email:buyerEmail,password});
  assert.equal(returning.uid,other.uid);
  await readDocument(favorite,returning);
  await readDocument(favorite,recovered,403);
  console.log('PASS B saves A listing, signs in again, retains private favorite');
  const attack=structuredClone(ownedListing);
  attack.update.fields.ownerId.stringValue=other.uid;
  await commit(other,attack,403);
  await commit(other, ownedListing, 403);
  fields.coverUrl.stringValue='assets/v2/chair.webp';
  await commit(recovered,ownedListing,403);
  fields.cardColor.stringValue='#DCD1F5';
  fields.imageUrls.arrayValue.values.reverse();
  fields.imagePaths.arrayValue.values.reverse();
  await commit(recovered,ownedListing);
  assert.equal((await feed())[0].document.fields.coverUrl.stringValue,'assets/v2/chair.webp');
  assert.equal((await feed())[0].document.fields.cardColor.stringValue,'#DCD1F5');
  for(const status of ['hidden','active','sold']){
    fields.status.stringValue=status;
    fields.published.booleanValue=status==='active';
    await commit(recovered,ownedListing);
    assert.equal((await feed()).length,status==='active'?1:0);
    await readDocument(listingPath,other,status==='active'?200:403);
  }
  const tomb=writeDocument(listingPath,{ownerId:owner.uid,title:'Tin kiểm thử',status:'deleted'},['deletedAt']);
  Object.assign(tomb.update.fields,{price:fields.price,createdAt:fields.createdAt,published:{booleanValue:false}});
  await commit(other,tomb,403);
  await commit(recovered,tomb);
  await commit(recovered,ownedListing,403);
  await readDocument(listingPath,other,403);
  assert.equal((await feed()).length,0);
  console.log('PASS A/B publish, retry, cover, hide, restore, sold, soft delete, deny foreign writes');
  const eventPath = `${path}/appointments/test`;
  const appointment = {
    id: 'test', status: 'scheduled', title: 'Tin kiểm thử', price: '100.000đ',
    image: 'assets/v2/lamp.webp', seller: 'ReLoop', location: 'Thư viện',
    when: '10:00', payment: 'Tiền mặt', mode: 'Mua',
  };
  await commit(recovered, writeDocument(eventPath, appointment, []));
  await readDocument(eventPath, recovered);
  await readDocument(eventPath, other, 403);
  await commit(other, writeDocument(eventPath, { ...appointment, status: 'cancelled' }, []), 403);
  const listingPhoto = `${path}/listingPhotos/test/smoke.png`;
  await uploadAvatar(recovered, listingPhoto);
  await uploadAvatar(other, listingPhoto, 'image/png', 403);
  console.log('PASS Public-profile privacy and per-UID listings, favorites, appointments and listing photos');

  const reportPath = `reports/smoke-${owner.uid}`;
  const report = {
    reporterId: owner.uid,
    targetType: 'listing',
    targetId: 'demo-listing',
    reason: 'other',
    details: 'Kiểm tra Firebase Emulator',
    status: 'pending',
  };
  await commit(recovered, writeDocument(reportPath, report, ['createdAt']));
  const storedReport = await (await readDocument(reportPath, recovered)).json();
  assert.equal(storedReport.fields.reporterId.stringValue, owner.uid);
  await readDocument(path, other, 403);
  await readDocument(reportPath, other, 403);
  await commit(other, update, 403);
  await commit(other, writeDocument(`reports/forged-${other.uid}`, report, ['createdAt']), 403);
  await commit(recovered, writeDocument(`listings/smoke-${owner.uid}`, {}, []), 403);
  const foreignAvatar = `${path}/avatar/foreign.png`;
  await uploadAvatar(other, foreignAvatar, 'image/png', 403);
  await uploadAvatar(recovered, foreignAvatar, 'application/octet-stream', 403);
  console.log('PASS Firestore and Storage Rules reject unauthorized writes and profile/report reads');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
