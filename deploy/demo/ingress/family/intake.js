'use strict';
const el = id => document.getElementById(id);
const code = /^#\/invite\/([0-9a-f]{32})$/.exec(location.hash)?.[1];
const messages = {
  signin: 'Sign in to open your saved enrolment.',
  unavailable: 'Check that this invitation is current and that you used the confirmed guardian account your teacher invited.',
  stale: 'Your saved details changed in another window. Reopen the form before making more changes.',
  temporary: 'Couldn’t reach the enrolment service. Try again.',
  invalid: 'Check the details and try again.',
};
const consent = {
  "en": {
    "body": "Your child uses audio only. Only the teacher is on camera. You can watch and listen silently, see every mark and note, and stop lessons at any time. This pilot does not record lessons. Any future recording will expire after 48 hours.",
    "agree": "I am the guardian and agree to these lesson arrangements."
  },
  "ur": {
    "body": "سبق میں آپ کے بچے کی صرف آواز سنائی دیتی ہے۔ کیمرے پر صرف استاد نظر آتے ہیں۔ آپ خاموشی سے کسی بھی سبق کو دیکھ اور سن سکتے ہیں، ہر نشان اور نوٹ دیکھ سکتے ہیں اور کسی بھی وقت اسباق بند کر سکتے ہیں۔ اس آزمائشی پروگرام میں اسباق ریکارڈ نہیں ہوتے۔ مستقبل میں کوئی ریکارڈنگ ہوئی تو اسے 48 گھنٹے بعد حذف کر دیا جائے گا۔",
    "agree": "میں بچے کا سرپرست ہوں اور اسباق کے ان انتظامات سے متفق ہوں۔"
  },
  "ar": {
    "body": "يشارك طفلك بالصوت فقط. يظهر المعلم وحده على الكاميرا. يمكنك مشاهدة أي درس والاستماع إليه بصمت، والاطلاع على كل علامة وملاحظة، وإيقاف الدروس في أي وقت. لا تُسجّل الدروس في هذه النسخة التجريبية. سيُحذف أي تسجيل مستقبلي بعد 48 ساعة.",
    "agree": "أنا ولي الأمر وأوافق على هذه الترتيبات للدروس."
  }
};
let draft, busy = false, stale = false;

async function request(path, data) {
  const response = await fetch('/family/' + path, {
    method: 'POST', credentials: 'same-origin', cache: 'no-store',
    headers: {'Content-Type': 'application/json'}, body: JSON.stringify(data),
  });
  if (!response.ok) {
    const detail = await response.json().catch(() => ({}));
    throw new Error(detail.error || 'temporary');
  }
  return await response.json();
}

function fields() {
  return {p_student_name: el('pupil').value.trim(), p_guardian_name: el('guardian').value.trim(),
    p_guardian_phone: el('phone').value.trim(), p_language: el('language').value};
}

function syncControls() {
  el('draft').querySelector('fieldset').disabled = busy || stale;
  el('login').querySelector('fieldset').disabled = busy;
  el('finish').disabled = busy || !el('consent').checked || !el('pupil').value.trim() || !el('guardian').value.trim();
  el('reopen').disabled = busy;
}

function showConsent() {
  const language = el('language').value;
  el('consentBox').lang = language;
  el('consentBox').dir = language === 'en' ? 'ltr' : 'rtl';
  el('terms').textContent = consent[language].body;
  el('agree').textContent = consent[language].agree;
}

function render(result) {
  el('login').hidden = true;
  el('reopen').hidden = true;
  el('status').textContent = '';
  stale = false;
  if (result.status === 'completed') {
    draft = null;
    el('draft').reset();
    el('draft').hidden = true;
    el('title').textContent = 'Signup complete';
    return;
  }
  if (result.status !== 'draft') throw new Error('unavailable');
  draft = result;
  el('draft').hidden = false;
  el('pupil').value = draft.student_name || '';
  el('guardian').value = draft.guardian_name || '';
  el('phone').value = draft.guardian_phone || '';
  el('language').value = draft.language || 'en';
  el('consent').checked = false;
  showConsent();
}

async function run(task) {
  if (busy) return;
  busy = true;
  syncControls();
  try {
    await task();
  } catch (error) {
    el('status').textContent = messages[error.message] || messages.temporary;
    if (error.message === 'signin' || error.message === 'unavailable') {
      draft = null;
      el('draft').reset();
      el('draft').hidden = true;
      el('login').hidden = false;
    } else if (error.message === 'stale') {
      stale = true;
      el('reopen').hidden = false;
    } else if (!draft && el('login').hidden) {
      el('reopen').hidden = false;
    }
  } finally {
    busy = false;
    syncControls();
  }
}

const openInvite = () => run(async () => render(await request('open', {p_code: code})));

el('login').onsubmit = event => {
  event.preventDefault();
  run(async () => {
    const password = el('password').value;
    el('password').value = '';
    render(await request('login', {code, email: el('email').value.trim(), password}));
  });
};

async function save(finish) {
  await run(async () => {
    const saved = await request('save', {p_draft: draft.draft_id, p_version: draft.version, ...fields()});
    if (saved.status === 'completed') return render(saved);
    draft = saved;
    if (finish) {
      render(await request('finish', {p_draft: draft.draft_id, p_version: draft.version, p_consent: el('consent').checked}));
    } else {
      el('status').textContent = 'Progress saved. You can close this page and return using the same link.';
    }
  });
}

el('reopen').onclick = openInvite;
el('draft').onsubmit = event => { event.preventDefault(); save(false); };
el('finish').onclick = () => save(true);
el('draft').oninput = syncControls;
el('language').onchange = () => { el('consent').checked = false; showConsent(); syncControls(); };
if (code) openInvite();
else if (!location.hash) location.replace('/invite');
else { el('status').textContent = ''; el('missing').hidden = false; }
window.addEventListener('hashchange', () => location.reload());
