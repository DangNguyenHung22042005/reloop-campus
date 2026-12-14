// Run with the Firebase CLI account. No credentials are bundled in Flutter.
const assert=require('node:assert/strict');
const project='reloop-campus-23it042';
const root='projects/'+project+'/databases/(default)/documents';
function summarize(users,listings,deals){
  const result={accounts:new Set(users.map(d=>d.name)).size,listings:0,active:0,deals:0,reused:0,categories:{},months:{}};
  const unique=docs=>new Map(docs.map(d=>[d.name,d.fields])).values();
  const bump=(obj,key)=>obj[key]=(obj[key]??0)+1;
  for(const f of unique(listings)){
    if(f.status?.stringValue==='deleted')continue;
    result.listings++;
    if(f.published?.booleanValue)result.active++;
    const name=f.category?.stringValue;
    bump(result.categories,['Sách','Điện tử','Nội thất','Thời trang','Di chuyển'].includes(name)?name:'Khác');
  }
  for(const f of unique(deals)){
    result.deals++;
    if(!['completed','returned'].includes(f.state?.stringValue))continue;
    result.reused++;
    const time=Date.parse(f.at?.timestampValue);
    if(Number.isFinite(time))bump(result.months,new Date(time+7*3600000).toISOString().slice(0,7));
  }
  return result;
}
function encode(n){
  if(typeof n==='number')return {integerValue:String(n)};
  return {mapValue:{fields:Object.fromEntries(Object.entries(n).map(([k,v])=>[k,encode(v)]))}};
}
function test(){
  const deal=(name,state)=>({name,fields:{state:{stringValue:state},at:{timestampValue:'2026-11-30T17:00:00Z'}}});
  const item={name:'one',fields:{category:{stringValue:'Sách'},published:{booleanValue:true}}};
  assert.deepEqual(summarize([{name:'A'},{name:'B'}],[item,item,{name:'two',fields:{status:{stringValue:'deleted'}}}],
    [deal('ab','completed'),deal('ab','completed'),deal('ba','returned'),deal('c','borrowed'),deal('d','cancelled')]),
    {accounts:2,listings:1,active:1,deals:4,reused:2,categories:{'Sách':1},months:{'2026-12':2}});
  console.log('PASS unique accounts/listings/deals, Vietnam month, completed and returned only');
}
async function refresh(){
  const {getProjectDefaultAccount}=require('firebase-tools/lib/auth');
  const {requireAuth}=require('firebase-tools/lib/requireAuth');
  const {Client}=require('firebase-tools/lib/apiv2');
  await requireAuth({...getProjectDefaultAccount(process.cwd()),project});
  const client=new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1'});
  const post=async(method,data)=>(await client.post(root+':'+method,data)).body;
  const {transaction}=await post('beginTransaction',{options:{readOnly:{}}});
  async function rows(collectionId,...fields){
    const structuredQuery={select:{fields:fields.map(fieldPath=>({fieldPath}))},
      from:[{collectionId,allDescendants:collectionId==='ownedListings'}]};
    return (await post('runQuery',{structuredQuery,transaction})).flatMap(r=>r.document?[r.document]:[]);
  }
  let totals;
  try{
    totals=summarize(await rows('users','__name__'),await rows('ownedListings','category','status','published'),await rows('deals','state','at'));
  }finally{await post('rollback',{transaction});}
  console.log(totals);
  if(process.argv.includes('--publish')){
    const name=root+'/adminStats/overview';
    await post('commit',{writes:[{update:{name,fields:encode(totals).mapValue.fields},updateTransforms:[{fieldPath:'at',setToServerValue:'REQUEST_TIME'}]}]});
    const {body}=await client.get(name);
    for(const [key,value] of Object.entries(encode(totals).mapValue.fields)){
      if(typeof totals[key]==='object'&&!Object.keys(totals[key]).length)continue;
      assert.deepEqual(body.fields[key],value);
    }
    console.log('Verified adminStats/overview',body.updateTime);
  }
}
test();
if(process.argv.includes('--publish')||process.argv.includes('--preview'))refresh().catch(e=>{console.error(e.message);process.exitCode=1;});
