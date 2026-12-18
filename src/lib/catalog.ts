export type StoreProduct={id:string;name:string;category:string;price:number;duration:string;description:string;features:string[];color:string;image_url:string|null;featured:boolean};
export const fallbackProducts:StoreProduct[]=[
{id:"vip",name:"VIP",category:"rank",price:99,duration:"30 days",description:"Your first step into the VeylSMP elite.",features:["VIP chat prefix","Extra homes","Priority support"],color:"#2583ff",image_url:null,featured:true},
{id:"mvp",name:"MVP",category:"rank",price:179,duration:"30 days",description:"More perks for players who want more.",features:["MVP chat prefix","More homes","Exclusive kits"],color:"#65b7ff",image_url:null,featured:true},
{id:"elite",name:"ELITE",category:"rank",price:299,duration:"30 days",description:"Stand out and unlock premium perks.",features:["ELITE chat prefix","Extra auction slots","Premium kits"],color:"#9b7bff",image_url:null,featured:true},
{id:"legend",name:"LEGEND",category:"rank",price:499,duration:"30 days",description:"The ultimate VeylSMP supporter rank.",features:["LEGEND chat prefix","Maximum homes","All rank perks"],color:"#f2b84b",image_url:null,featured:true},
{id:"crate-key",name:"Crate Key",category:"key",price:49,duration:"One-time",description:"Unlock a surprise reward at spawn.",features:["One crate opening","Instant delivery after approval"],color:"#23b9e8",image_url:null,featured:false},
{id:"starter-kit",name:"Starter Kit",category:"kit",price:79,duration:"One-time",description:"A useful boost for your next adventure.",features:["Starter supplies","One-time claim"],color:"#30c58b",image_url:null,featured:false}
];
