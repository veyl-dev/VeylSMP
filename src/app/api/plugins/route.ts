import {NextResponse} from "next/server";
import {createClient} from "@supabase/supabase-js";
export async function GET(){const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;if(!url||!key)return NextResponse.json({plugins:[]});const db=createClient(url,key);const {data,error}=await db.from("plugins").select("id,slug,name,category,description,version,price,image_url,featured").eq("active",true).order("featured",{ascending:false}).order("created_at",{ascending:false});return NextResponse.json({plugins:error?[]:data||[]})}
