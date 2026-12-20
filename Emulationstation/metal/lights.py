"""dArkOS owns the controller and saves explicit choices only."""
import subprocess,sys
from pathlib import Path
def call(*args):
    result=subprocess.run(['/usr/bin/sudo','-n','/usr/local/bin/ledctl',*map(str,args)],timeout=4)
    if result.returncode==1 and args[0]=='mode':
        # dArkOS 1.13 ends these actions with [ "$ENABLED" = 1 ] && light_on.
        # With power off, verify the requested write before continuing to 'on'.
        lines=Path('/home/ark/.config/led.cfg').read_text().splitlines()
        if 'ENABLED=0' in lines and f'{args[0].upper()}={args[1]}' in lines:
            return
    result.check_returncode()
def apply(op,level,mode,restore=False):
    if level not in range(6) or mode not in (*range(1,9),*range(17,25)):
        raise ValueError('invalid LED option')
    cfg=Path('/home/ark/.config/led.cfg')
    values=dict(line.split('=',1) for line in cfg.read_text().splitlines() if '=' in line) if cfg.exists() else {}
    enabled=values.get('ENABLED')=='1'
    if op!='set':
        raise ValueError('invalid action')
    if not level:
        if enabled:call('off')
        elif restore:call('suspend')
        return
    # Preserve the OS brightness preference on this board.
    if str(mode)!=values.get('MODE'):call('mode',mode)
    if not enabled:call('on')
    elif restore and str(mode)==values.get('MODE'):
        call('apply')
if __name__=='__main__':apply(sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4:]==['restore'])
