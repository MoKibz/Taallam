"""Prepare a fresh private deployment from the pinned Supabase Docker distribution.

Usage: uv run --with PyYAML python deploy/demo/prepare.py UPSTREAM_DIRECTORY EMPTY_DIRECTORY
The output contains credentials. Use a private directory outside the checkout.
"""
import base64
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import sys
import time

import yaml
from room_lifecycle import configure as configure_room_lifecycle

repo = Path(__file__).resolve().parents[2]
vendor, dest = map(lambda name: Path(name).resolve(), sys.argv[1:])
revision = 'c78476711ef19446886630cfdf6c2a74e3912e02'
if subprocess.check_output(['git', '-C', vendor, 'rev-parse', 'HEAD'], text=True).strip() != revision:
    raise SystemExit('Incorrect Supabase source revision')
upstream = vendor / 'docker'
os.umask(0o077)
dest.mkdir(mode=0o700, exist_ok=False)
hostname = 'madrasa.khubaib.me'
site = f'https://{hostname}'
signing = secrets.token_hex(32)
def token(role):
    def encode(value):
        return base64.urlsafe_b64encode(value).rstrip(b'=').decode()
    now = int(time.time())
    payload = {'iss': 'supabase', 'role': role, 'iat': now, 'exp': now + 366 * 86400}
    plain = '.'.join(encode(json.dumps(part).encode()) for part in [{'alg':'HS256','typ':'JWT'}, payload])
    return plain + '.' + encode(hmac.new(signing.encode(), plain.encode(), hashlib.sha256).digest())

anon = token('anon')
call_secret = secrets.token_hex(32)
env = dict(JWT_SECRET=signing, ANON_KEY=anon, SERVICE_ROLE_KEY=token('service_role'),
           POSTGRES_PASSWORD=secrets.token_hex(32), POSTGRES_HOST='db', POSTGRES_PORT='5432',
           POSTGRES_DB='postgres', JWT_EXPIRY='3600', SECRET_KEY_BASE=secrets.token_hex(48),
           REALTIME_DB_ENC_KEY=secrets.token_hex(8), API_EXTERNAL_URL=site+'/api/auth/v1',
           SITE_URL=site+'/app/', ADDITIONAL_REDIRECT_URLS=site+'/app/**',
           DISABLE_SIGNUP='true', ENABLE_EMAIL_SIGNUP='true', ENABLE_EMAIL_AUTOCONFIRM='false',
           ENABLE_ANONYMOUS_USERS='false', ENABLE_PHONE_SIGNUP='false',
           ENABLE_PHONE_AUTOCONFIRM='false', PGRST_DB_SCHEMAS='public', FUNCTIONS_VERIFY_JWT='true',
           SUPABASE_PUBLIC_URL=site+'/api', LIVEKIT_API_SECRET=call_secret, ROOM_SWEEP_KEY=secrets.token_hex(32))
(dest/'.env').write_text(''.join(f'{k}={v}\n' for k,v in env.items()))
(dest/'client.env').write_text(f'SUPABASE_URL={site}/api\nSUPABASE_ANON_KEY={anon}\n')
source = yaml.safe_load((upstream/'docker-compose.yml').read_text())
services = {name:source['services'][name] for name in ['db','auth','realtime','rest','functions']}
for name, service in services.items():
    service.pop('container_name', None)
    service['logging'] = {'driver':'json-file', 'options':{'max-size':'5m','max-file':'2'}}
    service['mem_limit'] = {'db':'1g','auth':'160m','rest':'160m','realtime':'650m','functions':'650m'}[name]
services['auth']['environment'] = {k:v for k,v in services['auth']['environment'].items()
                                   if 'SMTP' not in k and 'MAILER_URLPATHS' not in k}
services['functions']['environment'].update(LIVEKIT_API_KEY='madrasa', LIVEKIT_API_SECRET='${LIVEKIT_API_SECRET}', LIVEKIT_URL='wss://'+hostname+'/call')
services['functions']['environment'].update({key: '${' + key + ':-}' for key in ('QF_CLIENT_ID', 'QF_CLIENT_SECRET', 'QF_SCOPE')})
services['realtime']['environment']['ERL_FLAGS']='+S 2:2'
services['api-gw'] = dict(image='nginx:1.28-alpine', restart='unless-stopped', mem_limit='96m',
                          ports=['127.0.0.1:18440:8000'], depends_on=['auth','realtime','rest','functions'],
                          volumes=['./gateway.conf:/etc/nginx/conf.d/default.conf:ro'])
services['calls'] = dict(image='livekit/livekit-server:v1.13.11', restart='unless-stopped', mem_limit='384m',
                         ports=['127.0.0.1:18441:7880','18448:18448/udp','18449:18449/tcp'],
                         command=['--config','/etc/livekit.yml'],volumes=['./livekit.yml:/etc/livekit.yml:ro'])
livekit_config = {'port':7880,'rtc':{'node_ip':'198.244.149.250','udp_port':18448,'tcp_port':18449},'keys':{'madrasa':call_secret}}
configure_room_lifecycle(services, livekit_config)
(dest/'compose.json').write_text(json.dumps({'name':'madrasa-demo','services':services,
    'volumes':{'deno-cache':{},'db-config':{}}}, indent=2))
(dest/'livekit.yml').write_text(yaml.safe_dump(livekit_config))
shutil.copy(repo/'deploy/demo/gateway.conf', dest)
(dest/'call-alerts').mkdir()
for name in ('worker.mjs', 'compose.yaml'):
    shutil.copy(repo/'deploy/demo/call-alerts'/name, dest/'call-alerts'/name)
(dest/'call-alerts/worker.mjs').chmod(0o644)
for folder in ['db','realtime','functions/main']:
    shutil.copytree(upstream/'volumes'/folder,dest/'volumes'/folder)
for folder in (repo/'supabase/functions').iterdir():
    if folder.is_dir(): shutil.copytree(folder,dest/'volumes/functions'/folder.name)
# PostgreSQL and edge workers read these under their own container UIDs.
for child in (dest/'volumes').rglob('*'):
    child.chmod(0o755 if child.is_dir() else 0o644)
(dest/'gateway.conf').chmod(0o644)
shutil.copytree(repo/'supabase/migrations',dest/'migrations')
password = secrets.token_urlsafe(24)
seed = (repo/'supabase/seed.sql').read_text()
assert seed.count('Madrasa-Demo-2026!') == 1
(dest/'seed.sql').write_text(seed.replace('Madrasa-Demo-2026!',password))
(dest/'accounts.txt').write_text(f'Madrasa hosted demo\n{site}\n\nTeacher: amina@madrasa.test\nPupil: ahmed@madrasa.test\nParent: ahmed.parent@madrasa.test\n\nPassword: {password}\n\nUse a separate browser profile for each participant.\n')
