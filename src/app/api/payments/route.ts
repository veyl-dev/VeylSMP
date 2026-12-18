import {NextResponse} from "next/server";
import {createHash} from "node:crypto";
import {createSupabaseServerClient} from "@/lib/supabase/server";
import {createSupabaseAdminClient} from "@/lib/supabase/admin";
export const runtime="nodejs";
const MAX_BYTES=5*1024*1024;
const ALLOWED=new Set(["image/jpeg","image/png","image/webp","application/pdf"]);
export async function POST(request:Request){
 const auth=await createSupabaseServerClient();const {data:{user}}=await auth.auth.getUser();
 if(!user)return NextResponse.json({error:"Sign in before submitting payment."},{status:401});
 try{
  const form=await request.formData();const rankId=String(form.get("rank_id")||"");const method=String(form.get("method")||"");const reference=String(form.get("reference_number")||"").trim();const minecraft=String(form.get("minecraft_username")||"").trim();const file=form.get("receipt");
  if(!rankId||!["gcash","maya"].includes(method)||!reference||!minecraft||!(file instanceof File))return NextResponse.json({error:"Complete all required fields."},{status:400});
  if(!/^[a-zA-Z0-9 _-]{3,16}$/.test(minecraft)||! /^[a-zA-Z0-9-]{5,80}$/.test(reference))return NextResponse.json({error:"Check your Minecraft username or reference number."},{status:400});
  if(file.size<1||file.size>MAX_BYTES||!ALLOWED.has(file.type))return NextResponse.json({error:"Receipt must be JPG, PNG, WEBP, or PDF under 5 MB."},{status:400});
  const admin=createSupabaseAdminClient();
  await admin.from("payment_submission_attempts").insert({user_id:user.id});
  const since=new Date(Date.now()-10*60*1000).toISOString();
  const {count:attempts}=await admin.from("payment_submission_attempts").select("*",{count:"exact",head:true}).eq("user_id",user.id).gte("created_at",since);
  if((attempts||0)>5)return NextResponse.json({error:"Too many payment attempts. Please wait 10 minutes and try again."},{status:429});
  const suspicious=(attempts||0)>=3;
  const [{data:rank},{data:payMethod}]=await Promise.all([admin.from("ranks").select("id,price,active").eq("id",rankId).single(),admin.from("payment_methods").select("id,enabled").eq("id",method).single()]);
  if(!rank||!rank.active||!payMethod?.enabled)return NextResponse.json({error:"This item or payment method is unavailable."},{status:400});
  const bytes=Buffer.from(await file.arrayBuffer());
  const validMagic=file.type==="image/jpeg"?bytes[0]===0xff&&bytes[1]===0xd8&&bytes[2]===0xff:file.type==="image/png"?bytes.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])):file.type==="image/webp"?bytes.toString("ascii",0,4)==="RIFF"&&bytes.toString("ascii",8,12)==="WEBP":bytes.toString("ascii",0,5)==="%PDF-";
  if(!validMagic)return NextResponse.json({error:"The uploaded file does not match its file type."},{status:400});
  const hash=createHash("sha256").update(bytes).digest("hex");
  const {data:duplicateRef}=await admin.from("payment_transactions").select("id").eq("method",method).eq("reference_number",reference).maybeSingle();
  const {data:duplicateHash}=await admin.from("payment_transactions").select("id").eq("receipt_sha256",hash).maybeSingle();
  if(duplicateRef||duplicateHash)return NextResponse.json({error:"This reference number or receipt has already been submitted."},{status:409});
  const ext=file.type==="application/pdf"?"pdf":file.type==="image/png"?"png":file.type==="image/webp"?"webp":"jpg";
  const path=user.id+"/"+crypto.randomUUID()+"."+ext;
  const {error:uploadError}=await admin.storage.from("payment-receipts").upload(path,bytes,{contentType:file.type,upsert:false});
  if(uploadError)return NextResponse.json({error:"Receipt upload failed. Check the private payment-receipts bucket setup."},{status:500});
  const {data:tx,error}=await admin.from("payment_transactions").insert({user_id:user.id,rank_id:rank.id,minecraft_username:minecraft,amount:rank.price,method,reference_number:reference,receipt_path:path,receipt_sha256:hash,status:"pending",suspicious}).select("id,status,amount").single();
  if(error){await admin.storage.from("payment-receipts").remove([path]);if(error.code==="23505")return NextResponse.json({error:"Duplicate payment reference or receipt."},{status:409});return NextResponse.json({error:"Could not submit payment request."},{status:500});}
  await admin.from("notifications").insert({user_id:user.id,title:"Payment submitted",body:"Your payment request is pending manual verification."});
  return NextResponse.json({transaction:tx},{status:201});
 }catch{return NextResponse.json({error:"Payment submission failed."},{status:500})}
}