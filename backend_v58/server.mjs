// Optional account service. Deploy behind HTTPS with authenticated Firebase Admin
// and Play Developer API credentials; never ship service-account keys in the APK.
import express from 'express';
import { randomBytes, randomInt, createHash, timingSafeEqual } from 'node:crypto';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { google } from 'googleapis';
const firebase = JSON.parse(process.env.FIREBASE_WEB_CONFIG || '{}');
const origin = new URL(process.env.PUBLIC_ORIGIN || 'https://invalid.invalid');
if(origin.protocol!=='https:' || origin.pathname!=='/' || !firebase.apiKey || !firebase.authDomain || !firebase.projectId || !firebase.appId) throw Error('Configure Firebase and HTTPS origin');
initializeApp({credential:applicationDefault(),projectId:firebase.projectId});
const auth=getAuth(),db=getFirestore();
const app=express();app.disable('x-powered-by');
app.use(express.json({limit:'16kb'}));
app.use((req,res,next)=>{res.set({'Cache-Control':'no-store','Referrer-Policy':'no-referrer','X-Content-Type-Options':'nosniff','X-Frame-Options':'DENY'});next();});
const hash=s=>createHash('sha256').update(s).digest('hex');
const random=()=>randomBytes(32).toString('base64url');
const ids=new Set(['tospik_premium_monthly','tospik_premium_yearly']);
const bad=()=>Object.assign(Error('Invalid request'),{status:400});
const authUser=async req=>{
  const token=req.get('authorization')?.match(/^Bearer (\S+)$/)?.[1];
  if(!token)throw Object.assign(Error('Sign-in required'),{status:401});
  return auth.verifyIdToken(token,true);
};
const validId=s=>typeof s==='string'&&/^[A-Za-z0-9_-]{43}$/.test(s);
const validProvider=p=>p==='google'||p==='facebook';
const devices=db.collection('deviceLoginV58');
const budgets=new Map();
app.use('/v1/device/start',(req,res,next)=>{
  const now=Date.now();
  for(const [key,value] of budgets)if(value.until<now)budgets.delete(key);
  const key=req.ip||'unknown';let value=budgets.get(key);
  if(!value){if(budgets.size>=10000)return res.sendStatus(429);value={until:now+60000,count:0};budgets.set(key,value);}
  if(++value.count>12)return res.sendStatus(429);
  next();
});
app.post('/v1/device/start',async(req,res)=>{
  const provider=req.body.provider;if(!validProvider(provider))throw bad();
  const id=random(),secret=random(),code=String(randomInt(100000,1000000));
  await devices.doc(id).create({secretHash:hash(secret),code,provider,expires:Timestamp.fromMillis(Date.now()+4*60000),status:'pending'});
  res.json({id,secret,code,url:new URL('/device/'+id,origin).href});
});
app.get('/device/:id',async(req,res)=>{
  if(!validId(req.params.id))throw bad();
  const snap=await devices.doc(req.params.id).get(),d=snap.data();
  if(!d||d.status!=='pending'||d.expires.toMillis()<Date.now())return res.status(410).send('This sign-in request has expired.');
  // Never send the device secret to the browser. Confirm matching code before authorizing.
  const safeJson=x=>JSON.stringify(x).replace(/</g,'\\u003c');
  const nonce=randomBytes(16).toString('base64');
  res.set('Content-Security-Policy',`default-src 'none'; script-src 'nonce-${nonce}' https://www.gstatic.com https://apis.google.com; style-src 'nonce-${nonce}'; connect-src 'self' https://*.googleapis.com https://*.firebaseapp.com https://*.google.com; frame-src https://*.firebaseapp.com https://accounts.google.com; base-uri 'none'; form-action 'none'`);
  res.type('html').send(`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>TospikPDF sign-in</title><style nonce="${nonce}">body{font:17px system-ui;background:#f4f7f3;color:#143c37;padding:24px;max-width:460px;margin:12vh auto}button{background:#12695e;color:white;border:0;border-radius:12px;padding:14px;width:100%;font:inherit}code{font-size:30px;letter-spacing:5px}p{line-height:1.55}</style><h1>TospikPDF</h1><p>Only proceed if you started sign-in in your own TospikPDF app and its code is identical.</p><code>${d.code}</code><p><label><input id="match" type="checkbox"> The code matches my app.</label></p><button id="login" disabled>Continue with ${d.provider==='google'?'Google':'Facebook'}</button><p id="status" role="status"></p><script type="module" nonce="${nonce}">
  import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.10.0/firebase-app.js';
  import { getAuth, signInWithPopup, GoogleAuthProvider, FacebookAuthProvider, setPersistence, inMemoryPersistence, signOut } from 'https://www.gstatic.com/firebasejs/11.10.0/firebase-auth.js';
  const account=getAuth(initializeApp(${safeJson(firebase)}));
  await setPersistence(account,inMemoryPersistence);
  const match=document.getElementById('match'),btn=document.getElementById('login'),status=document.getElementById('status');
  match.onchange=()=>btn.disabled=!match.checked;
  btn.onclick=async()=>{if(!match.checked)return;btn.disabled=true;try{
    const result=await signInWithPopup(account,${d.provider==='google'?'new GoogleAuthProvider()':'new FacebookAuthProvider()'});
    const response=await fetch('/v1/device/claim',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+await result.user.getIdToken()},body:JSON.stringify({id:${safeJson(req.params.id)},code:${safeJson(d.code)}})});
    if(!response.ok)throw Error('Not accepted');
    await signOut(account);status.textContent='Connected. Return to TospikPDF.';
  }catch(e){status.textContent='Sign-in failed or expired. Start again in TospikPDF.';btn.disabled=false;}};
  </script></html>`);
});
app.post('/v1/device/claim',async(req,res)=>{
  const {id,code}=req.body;if(!validId(id)||typeof code!=='string')throw bad();
  const user=await authUser(req),ref=devices.doc(id);
  await db.runTransaction(async tx=>{
    const d=(await tx.get(ref)).data();
    if(!d||d.status!=='pending'||d.expires.toMillis()<Date.now()||d.code!==code||user.firebase.sign_in_provider!==d.provider+'.com')throw bad();
    tx.update(ref,{status:'claimed',uid:user.uid});
  });res.json({ok:true});
});
app.post('/v1/device/poll',async(req,res)=>{
  const {id,secret}=req.body;if(!validId(id)||!validId(secret))throw bad();
  const ref=devices.doc(id);
  const result=await db.runTransaction(async tx=>{
    const d=(await tx.get(ref)).data();
    if(!d||d.expires.toMillis()<Date.now()||!timingSafeEqual(Buffer.from(hash(secret)),Buffer.from(d.secretHash)))throw bad();
    if(d.status==='pending')return null;
    if(d.status!=='claimed')throw bad();
    tx.update(ref,{status:'consumed',secretHash:hash(random())});
    return d.uid;
  });
  if(!result)return res.json({status:'pending'});
  res.json({status:'complete',customToken:await auth.createCustomToken(result)});
});
app.post('/v1/play/verify',async(req,res)=>{
  const user=await authUser(req),{productId,purchaseToken}=req.body;
  if(!user.email_verified||!ids.has(productId)||typeof purchaseToken!=='string'||purchaseToken.length>4096||!purchaseToken)throw bad();
  const packageName=process.env.PLAY_PACKAGE_NAME;if(!packageName)throw Object.assign(Error('Play not configured'),{status:503});
  const api=google.androidpublisher({version:'v3',auth:new google.auth.GoogleAuth({scopes:['https://www.googleapis.com/auth/androidpublisher']})});
  const {data}=await api.purchases.subscriptionsv2.get({packageName,token:purchaseToken});
  if(data.externalAccountIdentifiers?.obfuscatedExternalAccountId!==user.uid)throw bad();
  const states=new Set(['SUBSCRIPTION_STATE_ACTIVE','SUBSCRIPTION_STATE_IN_GRACE_PERIOD','SUBSCRIPTION_STATE_CANCELED']);
  const expiry=(data.lineItems||[]).filter(x=>x.productId===productId).map(x=>Date.parse(x.expiryTime)).filter(Number.isFinite).sort((a,b)=>b-a)[0];
  if(!states.has(data.subscriptionState)||!expiry||expiry<=Date.now())throw bad();
  // Bind the token to the first verified user; prevent reuse across accounts.
  const owner=db.collection('playOwnershipV58').doc(hash(purchaseToken));
  await db.runTransaction(async tx=>{const d=(await tx.get(owner)).data();if(d&&d.uid!==user.uid)throw bad();tx.set(owner,{uid:user.uid,productId,updated:Timestamp.now()});});
  res.json({expiresAt:new Date(expiry).toISOString()});
});
app.use((err,req,res,next)=>{if(res.headersSent)return next(err);res.status(err.status||400).json({error:'Request not completed'});});
app.listen(Number(process.env.PORT||8080),'0.0.0.0');
