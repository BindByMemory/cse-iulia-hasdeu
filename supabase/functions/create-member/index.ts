import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status=200) => new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type":"application/json" } });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers:cors });
  if (req.method !== "POST") return json({error:"Metodă neacceptată."},405);
  try {
    const authHeader=req.headers.get("Authorization");
    if(!authHeader?.startsWith("Bearer ")) return json({error:"Autentificare necesară."},401);
    const url=Deno.env.get("SUPABASE_URL")!;
    const publishable=JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS")!);
    const secret=JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")!);
    const caller=createClient(url,publishable.default,{global:{headers:{Authorization:authHeader}}});
    const result=await caller.auth.getUser();
    if(result.error||!result.data.user) return json({error:"Sesiune invalidă."},401);
    const admin=createClient(url,secret.default,{auth:{autoRefreshToken:false,persistSession:false}});
    const actorResult=await admin.from("profiles").select("id,role,active").eq("id",result.data.user.id).maybeSingle();
    const actor=actorResult.data;
    if(actorResult.error||!actor||actor.role!=="bex"||!actor.active) return json({error:"Doar membrii activi ai Biroului executiv pot crea conturi."},403);

    const body=await req.json();
    const email=String(body.email||"").trim().toLowerCase();
    const full_name=String(body.full_name||"").trim();
    const role=body.role;
    const class_id=String(body.class_id||"");
    const department=String(body.department||"").trim();
    if(!/^\S+@\S+\.\S+$/.test(email)||full_name.length<3||!["representative","delegate","department_director","cmeb_mandated"].includes(role)||(role==="department_director"?!department:role==="cmeb_mandated"?Boolean(class_id):!class_id))
      return json({error:"Verifică numele, e-mailul, rolul și clasa sau departamentul."},400);
    if(role!=="department_director"&&role!=="cmeb_mandated"){
      const classResult=await admin.from("classes").select("id").eq("id",class_id).maybeSingle();
      if(classResult.error)return json({error:"Eroare la verificarea clasei: "+classResult.error.message},500);
      if(!classResult.data)return json({error:"Clasa selectată nu există în baza de date (ID: "+class_id+"). Reîncarcă lista claselor și încearcă din nou."},400);
    }

    // Supabase sends a one-time invitation link. No temporary password is exposed or emailed.
    const invited=await admin.auth.admin.inviteUserByEmail(email,{
      data:{full_name,role},
    });
    if(invited.error||!invited.data.user) return json({error:invited.error?.message||"Invitația nu a putut fi trimisă."},400);

    const profileResult=await admin.from("profiles").insert({
      id:invited.data.user.id,
      full_name,
      class_id:role==="department_director"||role==="cmeb_mandated"?null:class_id,
      role,
      department:role==="department_director"?department:null,
      active:true
    });
    if(profileResult.error){
      await admin.auth.admin.deleteUser(invited.data.user.id);
      const message=profileResult.error.message;
      return json({error:message.includes("profiles_one_active_representative")?"Clasa are deja un reprezentant activ.":message.includes("maximum")?"Clasa are deja trei delegați activi.":"Profilul nu a putut fi creat: "+message},400);
    }
    return json({ok:true,user_id:invited.data.user.id,invitation_sent:true});
  } catch (e) {
    return json({error:e instanceof Error?e.message:"Eroare internă."},500);
  }
});