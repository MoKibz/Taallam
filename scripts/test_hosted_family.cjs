#!/usr/bin/env node
// Uses a fresh fictional teacher invitation and creates its isolated verified QA guardian.
// Intentionally restrict all account and pupil cleanup to a newly created test fixture.
const fs = require('node:fs');
const {createHash, randomUUID, randomBytes} = require('node:crypto');
const {execFileSync} = require('node:child_process');
const {createRequire} = require('node:module');
const path = require('node:path');
const required = name => {
  if (!process.env[name]) throw Error('Missing ' + name);
  return process.env[name];
};
const origin = 'https://madrasa.khubaib.me';
const link = new URL(fs.readFileSync(required('MADRASA_FAMILY_LINK_FILE'), 'utf8').trim());
const match = /^#\/invite\/([0-9a-f]{32})$/.exec(link.hash);
if (link.origin !== origin || link.pathname !== '/family/' || !match) throw Error('Expected a showcase family link');
const digest = createHash('sha256').update(match[1]).digest('hex');
const email = required('MADRASA_FAMILY_FIXTURE_EMAIL');
if (!/^qa\.[a-z0-9.]+@madrasa\.test$/.test(email)) throw Error('A fictional QA guardian address is required');
const account = randomUUID(), password = randomBytes(24).toString('hex');
const sql = (statement) => execFileSync('ssh', ['-S',required('MADRASA_SSH_SOCKET'),'-o','BatchMode=yes','synthetiq-ovh',
  'docker exec -i madrasa-demo-db-1 psql -XAtq -v ON_ERROR_STOP=1 -U postgres postgres'],
  {input:statement,encoding:'utf8',stdio:['pipe','pipe','pipe']}).trim();
const deps = createRequire(path.join(required('MADRASA_NODE_MODULES'),'placeholder.js'));
const assert = (ok, what) => {if (!ok) throw Error(what)};
let browser, pupil, provisioned = false, stage;
(async () => {
  try {
    stage = 'verify the unused, fictional teacher invitation';
    pupil = sql("select s.id from public.students s join private.invites i on i.student_id=s.id where i.digest='"+digest+"' and i.kind='family' and i.used_at is null and i.recipient='"+email+"' and s.full_name like 'Demo %' and not exists(select from public.assignments a where a.student_id=s.id) and not exists(select from public.guardians g where g.student_id=s.id);");
    assert(/^[0-9a-f-]{36}$/.test(pupil),'Missing isolated fixture');
    stage = 'create an isolated confirmed guardian with no enrolment or profile';
    sql(`begin;
      insert into auth.users(instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,confirmation_token,recovery_token,email_change_token_new,email_change,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
      values ('00000000-0000-0000-0000-000000000000','${account}','authenticated','authenticated','${email}',extensions.crypt('${password}',extensions.gen_salt('bf')),now(),'','','','','{"provider":"email","providers":["email"]}','{}',now(),now());
      insert into auth.identities(id,provider_id,user_id,identity_data,provider,created_at,updated_at) values
      ('${account}','${account}','${account}',jsonb_build_object('sub','${account}','email','${email}','email_verified',true),'email',now(),now()); commit;`);
    provisioned = true;
    browser = await deps('playwright').chromium.launch({channel:'chrome',headless:true});
    async function fresh(useLegacy = false) {
      const context = await browser.newContext({viewport:{width:390,height:844}});
      const page = await context.newPage();
      page.setDefaultTimeout(16000);
      await page.goto(useLegacy ? origin+'/app/?view=family'+link.hash : link.toString());
      await page.getByLabel('Email address').fill(email);
      await page.getByLabel('Password').fill(password);
      await page.getByRole('button',{name:'Open invitation'}).click();
      return {context,page};
    }
    stage = 'open a fresh browser and save an incomplete draft';
    let {context,page} = await fresh();
    await page.getByLabel('Pupil name').waitFor();
    assert((await page.getByLabel('Pupil name').inputValue()).startsWith('Demo '),'Missing teacher prefill');
    await page.getByLabel('Guardian’s name').fill('Fictional Zafir Guardian');
    await page.getByRole('button',{name:'Save progress'}).click();
    await page.getByText('Progress saved.',{exact:false}).waitFor();
    await context.close();
    stage = 'resume through the previous app link in a second fresh browser';
    ({context,page} = await fresh(true));
    await page.getByLabel('Guardian’s name').waitFor();
    assert(await page.getByLabel('Guardian’s name').inputValue()==='Fictional Zafir Guardian','Partial fields not restored');
    const finish = page.getByRole('button',{name:'Complete signup'});
    assert(!await finish.isEnabled(),'Guardian consent missing');
    await page.getByRole('checkbox').check();
    await finish.click();
    await page.getByRole('heading',{name:'Signup complete'}).waitFor();
    stage = 'reopen receipt and confirm unique enrolment';
    await page.reload();
    await page.getByRole('heading',{name:'Signup complete'}).waitFor();
    assert(!await page.getByLabel('Pupil name').isVisible(),'Receipt disclosed the draft');
    assert(sql(`select (select count(*) from public.guardians where student_id='${pupil}' and parent_id='${account}')=1 and (select count(*) from public.assignments where student_id='${pupil}')=1 and not exists(select from private.family_signup_drafts where invite_digest='${digest}');`)==='t','Enrolment or draft cleanup mismatch');
    await context.close();
    console.log('PASS fresh family link, teacher prefill, partial save, new browser resume via old link, consent, completion, receipt and exactly one assignment.');
  } catch {
    console.error('FAIL during '+stage);process.exitCode=1;
  } finally {
    if (browser) await browser.close();
    if (provisioned) {
      sql(`begin;
      delete from public.assignments where student_id='${pupil}' and exists(select from private.invites where digest='${digest}' and student_id='${pupil}' and recipient='${email}');
      delete from public.enrolments where student_id='${pupil}';
      delete from public.guardians where student_id='${pupil}' and parent_id='${account}';
      delete from private.invites where digest='${digest}' and student_id='${pupil}';
      delete from public.students where id='${pupil}';
      delete from private.guardian_contacts where parent_id='${account}';
      delete from public.profiles where id='${account}';
      delete from auth.users where id='${account}' and email='${email}';
      commit;`);
    }
  }
})().catch(()=>{console.error('QA fixture cleanup requires operator review');process.exitCode=1;});
