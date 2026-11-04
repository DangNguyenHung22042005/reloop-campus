const c=require('../android/app/google-services.json');
(async()=>{
const key=c.client[0].api_key[0].current_key;
const a=await fetch('https://identitytoolkit.googleapis.com/v1/accounts:signUp?key='+key,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({returnSecureToken:true})});
const u=await a.json();if(!a.ok)throw Error(JSON.stringify(u.error));
const base='https://firestore.googleapis.com/v1/projects/reloop-campus-23it042/databases/(default)/documents';
const call=async(path,method,body)=>{const r=await fetch(base+path,{method,headers:{Authorization:'Bearer '+u.idToken,'Content-Type':'application/json'},body:body&&JSON.stringify(body)});if(!r.ok)throw Error(r.status+' '+await r.text());return r.json()};
const doc=base.split('/v1/')[1]+'/users/'+u.localId;
await call(':commit','POST',{writes:[{update:{name:doc,fields:{displayName:{stringValue:'Kiểm tra kết nối'},university:{stringValue:''}}},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}]}]});
await call('/users/'+u.localId,'GET');
await call(':commit','POST',{writes:[{update:{name:base.split('/v1/')[1]+'/reports/connection-check-'+Date.now(),fields:{reporterId:{stringValue:u.localId},targetType:{stringValue:'listing'},targetId:{stringValue:'demo-connection-check'},reason:{stringValue:'other'},details:{stringValue:'Dữ liệu kiểm tra kết nối Firebase, không phải báo cáo thực tế.'},status:{stringValue:'pending'}}},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}]}]});
const denied=await fetch(base+'/users/someone-else',{headers:{Authorization:'Bearer '+u.idToken}});if(denied.status!==403)throw Error('Expected permission denied');
console.log('PASS: Anonymous Auth, user write/read, report write, cross-user access denied.');
})().catch(e=>{console.error(e.message);process.exitCode=1});
