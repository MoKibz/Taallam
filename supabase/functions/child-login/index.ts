import { createClient } from "npm:@supabase/supabase-js@2.95.3";
Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response(null, {status:405});
  const client = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {auth:{persistSession:false}});
  const fail = () => Response.json({error:"Device code unavailable"}, {status:400});
  try {
    const {code} = await req.json();
    if (typeof code !== "string" || !/^[0-9a-f]{12}$/i.test(code)) return fail();
    const {data, error} = await client.rpc("redeem_device_code",{p_code:code}).single();
    if(error || !data) return fail();
    let email:string;
    if(data.profile_id){
      const existing = await client.auth.admin.getUserById(data.profile_id);
      if (!existing.data.user?.email) return fail();
      email = existing.data.user.email;
    } else {
      email = "child-"+crypto.randomUUID()+"@madrasa.invalid";
      const created=await client.auth.admin.createUser({email,email_confirm:true});
      if (!created.data.user) return fail();
      const bind=await client.rpc("bind_child_login",{p_student:data.student_id,p_profile:created.data.user.id});
      if(bind.error){await client.auth.admin.deleteUser(created.data.user.id);return fail();}
    }
    const link=await client.auth.admin.generateLink({type:"magiclink",email});
    if(link.error) return fail();
    return Response.json({token_hash:link.data.properties.hashed_token},{headers:{"Cache-Control":"no-store"}});
  }catch{return fail();}
});
