"""Produce overrides, never start services. Run on decrypted runtime or meta directory."""
from pathlib import Path
import json,sys,os,re
os.umask(0o077)
root = Path(sys.argv[1])
account=sys.argv[2] if len(sys.argv)>2 else "augists"
if not re.fullmatch("[a-z_][a-z0-9_-]*",account): raise ValueError("Invalid account")
images = {i['Id']:i for i in json.loads((root/'images.json').read_text())}
groups={}
for c in json.loads((root/'containers.json').read_text()):
    cfg=c['Config']
    labels=cfg.get('Labels') or {}
    project=labels.get('com.docker.compose.project')
    service=labels.get('com.docker.compose.service')
    digests=images[c['Image']].get('RepoDigests') or []
    override={'image':digests[0] if digests else c['Image']}
    if not project:
        if c['Name']!='/openlist': raise ValueError('Unknown standalone container')
        project=service='openlist'
        if c['HostConfig']['NetworkMode']!='host' or c['HostConfig']['Binds']!=[f'/home/{account}/docker/openlist/data:/opt/openlist/data']:
            raise ValueError('OpenList configuration changed')
        override.update(container_name='openlist',network_mode='host',restart='unless-stopped',
            user=cfg['User'],volumes=c['HostConfig']['Binds'],environment=[v.replace('$','$$') for v in cfg['Env']])
    if not re.fullmatch('[a-zA-Z0-9_-]+',project): raise ValueError('Unsafe project')
    groups.setdefault(project,{'services':{}})['services'][service]=override
for project,data in groups.items():
    with (root/(project+'.json')).open('x') as f: json.dump(data,f,indent=2)
    print(project,len(data['services']))
