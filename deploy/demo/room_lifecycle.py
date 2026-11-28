"""Configure the room cleanup worker. Can also upgrade an existing private demo directory."""
from pathlib import Path
import json
import os
import secrets
import shutil
import sys

import yaml


def configure(services, livekit):
    livekit.setdefault("room", {})["auto_create"] = False
    services["functions"]["environment"].update(
        LIVEKIT_ADMIN_URL="http://calls:7880", ROOM_SWEEP_KEY="${ROOM_SWEEP_KEY}")
    services["room-sweeper"] = {
        "image": services["api-gw"]["image"],
        "restart": "unless-stopped",
        "depends_on": ["functions", "calls"],
        "mem_limit": "32m",
        "environment": {"ROOM_SWEEP_KEY": "${ROOM_SWEEP_KEY}", "ANON_KEY": "${ANON_KEY}"},
        "entrypoint": ["/bin/sh", "-c"],
        "command": [
            'while :; do if wget -q -T 10 -O /dev/null --post-data="" '
            '--header="Authorization: Bearer $$ANON_KEY" --header="X-Room-Sweep-Key: $$ROOM_SWEEP_KEY" '
            'http://functions:9000/room-sweep; then touch /tmp/last-sweep; fi; sleep 2; done'
        ],
        "healthcheck": {"test": ["CMD-SHELL", "test -n \"$$(find /tmp -name last-sweep -mmin -1)\""],
                        "interval": "15s", "timeout": "3s", "retries": 4},
    }


def upgrade(directory):
    # Preserve identity, data volumes, unrelated service adjustments and all passwords.
    repo = Path(__file__).resolve().parents[2]
    compose_path = directory / "compose.json"
    livekit_path = directory / "livekit.yml"
    env_path = directory / ".env"
    compose = json.loads(compose_path.read_text())
    if compose.get("name") != "madrasa-demo":
        raise ValueError("Expected the dedicated Madrasa demo project")
    livekit = yaml.safe_load(livekit_path.read_text())
    configure(compose["services"], livekit)
    env = env_path.read_text()
    if not any(line.startswith("ROOM_SWEEP_KEY=") for line in env.splitlines()):
        with env_path.open("a") as env_file:
            env_file.write("\nROOM_SWEEP_KEY=" + secrets.token_hex(32) + "\n")
    for name in ["_shared", "room-sweep", "end-session", "livekit-token"]:
        target = directory / "volumes/functions" / name
        shutil.copytree(repo / "supabase/functions" / name, target, dirs_exist_ok=True)
        for file in [target, *target.rglob("*")]:
            file.chmod(0o755 if file.is_dir() else 0o644)
    sql = repo / "supabase/migrations/0012_media_closure.sql"
    shutil.copy2(sql, directory / "migrations" / sql.name)
    for path, contents in [(compose_path, json.dumps(compose, indent=2)), (livekit_path, yaml.safe_dump(livekit))]:
        tmp = path.with_name(path.name + ".madrasa-next")
        with tmp.open("x") as out:
            out.write(contents)
        os.replace(tmp, path)


if __name__ == "__main__":
    os.umask(0o077)
    upgrade(Path(sys.argv[1]).resolve())
