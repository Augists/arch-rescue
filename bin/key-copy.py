import os,pty,select,secrets,time,pathlib
os.umask(0o077)
base=pathlib.Path.home()
pw=base/'.config/cachyos/rescue/rescue-passphrase.txt'
os.chdir(pw.parent)
if not pw.exists():
    with pw.open('x') as f: f.write(secrets.token_hex(16)+'\n')
assert pw.stat().st_mode&0o077==0
def interact(cmd,count):
    pid,fd=pty.fork()
    if not pid:
        os.execl('/bin/bash','bash','-o','pipefail','-c',cmd)
    buf=b''
    try:
        while True:
            if not select.select([fd],[],[],30)[0]: raise TimeoutError()
            try: data=os.read(fd,4096)
            except OSError: break
            if not data:break
            buf+=data
            if count and b'passphrase' in buf.lower() and b':' in buf:
                time.sleep(0.2)
                os.write(fd,pw.read_bytes())
                count-=1
                buf=b''
    finally: os.close(fd)
    if os.waitpid(pid,0)[1]!=0 or count: raise SystemExit('Key operation failed')
if not pathlib.Path('recovery-key.age').exists():
    interact('~/.local/bin/age -p -o recovery-key.age ~/.config/cachyos/rescue/age.key',2)
interact('~/.local/bin/age -d recovery-key.age | cmp - ~/.config/cachyos/rescue/age.key',1)
print('Decrypted key matches source')
