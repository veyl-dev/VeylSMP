import {NextResponse} from "next/server";
import {createClient} from "@supabase/supabase-js";
import {fallbackProducts} from "@/lib/catalog";
export async function GET(){const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;if(!url||!key)return NextResponse.json({products:fallbackProducts});try{const db=createClient(url,key);const {data,error}=await db.from("ranks").select("id,name,category,price,duration,description,features,color,image_url,featured").eq("active",true).order("sort_order");if(error||!data?.length)return NextResponse.json({products:fallbackProducts});return NextResponse.json({products:data});}catch{return NextResponse.json({products:fallbackProducts})}}
