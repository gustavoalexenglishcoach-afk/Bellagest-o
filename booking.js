import { createClient } from "https://esm.sh/@supabase/supabase-js@2.90.1";
const db=createClient("https://yhupblycefkxixmdlgfe.supabase.co","sb_publishable_qGuzdB6IOco2gBllkYxdfg_4dcenllj");
const $=s=>document.querySelector(s);
const esc=v=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const money=v=>Number(v||0).toLocaleString("pt-BR",{style:"currency",currency:"BRL"});
const today=()=>{const d=new Date();return new Date(d.getTime()-d.getTimezoneOffset()*60000).toISOString().slice(0,10)};
const days=["Segunda-feira","Terça-feira","Quarta-feira","Quinta-feira","Sexta-feira","Sábado","Domingo"];
let owner=null,page=null,hours=[];
function bookingUrl(){return location.origin+location.pathname+"?agendar="+encodeURIComponent(page?.slug||("studio-"+owner.id.slice(0,8)))}
function showOwner(){
 const wrap=$("#bookingTools");if(!wrap||!owner)return;
 wrap.classList.remove("hidden");
 $("#bookingLink").value=bookingUrl();if($("#greetingMessage"))$("#greetingMessage").value=page?.greeting_message||"Olá! Seja bem-vinda 💗 Veja meus serviços, valores e solicite seu horário: {link}";
 $("#publishState").textContent=page?.published?"Página publicada e pronta para receber solicitações.":"Sua página ainda não está publicada.";
 $("#businessHours").innerHTML=days.map((name,i)=>{const h=hours.find(x=>x.weekday===i+1)||{is_open:i<6,opens_at:"09:00",closes_at:"18:00"};return '<div class="hours-row"><b>'+name+'</b><label><input type="checkbox" data-open="'+(i+1)+'" '+(h.is_open?"checked":"")+'> Atende</label><input type="time" data-start="'+(i+1)+'" value="'+String(h.opens_at).slice(0,5)+'" '+(!h.is_open?"disabled":"")+'><span>até</span><input type="time" data-end="'+(i+1)+'" value="'+String(h.closes_at).slice(0,5)+'" '+(!h.is_open?"disabled":"")+'></div>'}).join("");
}
async function loadOwner(){
 const {data:{session}}=await db.auth.getSession();if(!session?.user)return;owner=session.user;
 const [p,h]=await Promise.all([db.from("business_pages").select("*").maybeSingle(),db.from("business_hours").select("*").order("weekday")]);
 page=p.data;hours=h.data||[];showOwner();
}
async function saveHours(){
 for(let d=1;d<=7;d++){const active=$('[data-open="'+d+'"]').checked,start=$('[data-start="'+d+'"]').value,end=$('[data-end="'+d+'"]').value;
 if(active&&(!start||!end||end<=start)){alert("Confira os horários de "+days[d-1]);return}
 const {error}=await db.from("business_hours").upsert({user_id:owner.id,weekday:d,is_open:active,opens_at:start||"09:00",closes_at:end||"18:00"},{onConflict:"user_id,weekday"});
 if(error){alert(error.message);return}}
 const {data}=await db.from("business_hours").select("*").order("weekday");hours=data||[];showOwner();alert("Horários salvos!");
}
async function publish(){
 const {data:{session}}=await db.auth.getSession();if(!session?.user)return alert("Entre na sua conta primeiro.");
 owner=session.user;const business=$("#businessName").value.trim();if(!business)return alert("Informe o nome profissional.");
 const {data:services,error:se}=await db.from("services").select("id").eq("active",true);if(se)return alert(se.message);if(!services?.length)return alert("Cadastre pelo menos um serviço ativo antes de publicar.");
 const {error:pe}=await db.from("profiles").update({business_name:business}).eq("id",owner.id);if(pe)return alert(pe.message);
 const {data:existing}=await db.from("business_pages").select("*").maybeSingle();
 const slug=existing?.slug||("studio-"+owner.id.slice(0,8));
 const theme=existing?.theme||{preset:"blush",primary:"#b77e95",bg:"#fbf7f8",soft:"#f7eaf0"};
 const greeting_message=$("#greetingMessage")?.value.trim()||"Olá! Seja bem-vinda 💗 Veja meus serviços, valores e solicite seu horário: {link}";const {data,error}=await db.from("business_pages").upsert({user_id:owner.id,slug,headline:business,bio:$("#businessBio").value.trim(),address:$("#businessAddress").value.trim(),greeting_message,theme,published:true},{onConflict:"user_id"}).select().single();
 if(error)return alert(error.message);page=data;showOwner();alert("Página publicada! Agora copie e compartilhe seu link.");
}
async function publicPage(){
 const slug=new URLSearchParams(location.search).get("agendar");if(!slug)return;
 $("#auth")?.classList.add("hidden");$("#app")?.classList.add("hidden");$("#publicBooking")?.classList.remove("hidden");
 const {data,error}=await db.rpc("public_booking_profile",{p_slug:slug});
 if(error||!data){$("#publicBookingContent").innerHTML="<h2>Página indisponível</h2><p>Este link não está publicado ou não existe.</p>";return}
 const info=data,theme=info.theme||{};
 document.documentElement.style.setProperty("--pink",theme.primary||"#b77e95");document.documentElement.style.setProperty("--bg",theme.bg||"#fbf7f8");document.documentElement.style.setProperty("--soft",theme.soft||"#f7eaf0");
 $("#publicBrand").textContent=info.business_name||info.headline;$("#publicBio").textContent=info.bio||"Escolha seu serviço e solicite seu horário.";$("#publicAddress").textContent=info.address||"";
 $("#publicServices").innerHTML=(info.services||[]).map(s=>'<label class="public-service"><input type="radio" name="publicService" value="'+s.id+'"><span><b>'+esc(s.name)+'</b><small>'+esc(s.description||"")+' · '+s.duration_minutes+' min</small></span><strong>'+money(s.price)+'</strong></label>').join("")||"<p>Nenhum serviço disponível.</p>";
 const date=$("#publicDate");date.min=today();const mx=new Date();mx.setDate(mx.getDate()+60);date.max=new Date(mx.getTime()-mx.getTimezoneOffset()*60000).toISOString().slice(0,10);date.value=today();
 async function slots(){const service=$("#publicServices input:checked")?.value;if(!service)return;$("#publicSlots").textContent="Buscando horários...";const {data,error}=await db.rpc("public_booking_slots",{p_slug:info.slug,p_service_id:service,p_date:date.value});if(error){$("#publicSlots").textContent="Não foi possível consultar os horários.";return}$("#publicSlots").innerHTML=(data||[]).map(x=>{const time=new Date(x.slot_start).toLocaleTimeString("pt-BR",{timeZone:"America/Sao_Paulo",hour:"2-digit",minute:"2-digit",hour12:false});return '<label class="slot"><input type="radio" name="publicTime" value="'+time+'"><span>'+time+'</span></label>'}).join("")||"<p class='muted'>Sem horários disponíveis nesta data. Escolha outro dia.</p>"}
 $("#publicServices").addEventListener("change",slots);date.addEventListener("change",slots);
 $("#publicBookingForm").addEventListener("submit",async e=>{e.preventDefault();const service=$("#publicServices input:checked")?.value,time=$("#publicSlots input:checked")?.value;if(!service||!time)return alert("Escolha um serviço e horário.");const btn=$("#publicSubmit");btn.disabled=true;btn.textContent="Enviando...";const {data:appointmentId,error}=await db.rpc("public_request_appointment",{p_slug:info.slug,p_service_id:service,p_date:date.value,p_time:time,p_client_name:$("#publicClientName").value.trim(),p_customer_phone:$("#publicClientPhone").value.trim()});btn.disabled=false;btn.textContent="Solicitar agendamento";if(error){alert(error.message);await slots();return}try{await db.functions.invoke("send-booking-push",{body:{appointmentId}})}catch(pushError){console.warn("Push notification could not be sent",pushError)}$("#publicBookingForm").classList.add("hidden");$("#publicSuccess").classList.remove("hidden");$("#publicSuccess").innerHTML="<h2>Solicitação enviada! 💗</h2><p>Seu pedido foi enviado. Aguarde a confirmação da profissional pelo WhatsApp.</p>"});
}
document.addEventListener("click",async e=>{
 if(e.target.id==="publishPage")await publish();
 if(e.target.id==="saveHours")await saveHours();
 if(e.target.id==="copyBookingLink"){try{await navigator.clipboard.writeText(bookingUrl());alert("Link copiado!")}catch{alert("Copie o link exibido no campo.")}}
 if(e.target.id==="shareBookingLink"){const url=bookingUrl(),text="Agende seu horário comigo: "+url;if(navigator.share){try{await navigator.share({title:"Agendamento",text,url})}catch{}}else location.href="https://wa.me/?text="+encodeURIComponent(text)}
 if(e.target.id==="copyGreeting"){const template=$("#greetingMessage")?.value.trim()||"Olá! Seja bem-vinda 💗 Veja meus serviços, valores e solicite seu horário: {link}";const msg=template.split("{link}").join(bookingUrl());try{await navigator.clipboard.writeText(msg);alert("Mensagem copiada. No WhatsApp Business, cole em Ferramentas comerciais > Mensagem de saudação.")}catch{alert(msg)}}
});
document.addEventListener("change",e=>{const d=e.target.dataset.open;if(d){$('[data-start="'+d+'"]').disabled=!e.target.checked;$('[data-end="'+d+'"]').disabled=!e.target.checked}});
if(new URLSearchParams(location.search).has("agendar"))publicPage();else{db.auth.onAuthStateChange((event,session)=>{if(event==="SIGNED_IN"&&session?.user){owner=session.user;loadOwner()}});loadOwner()}
