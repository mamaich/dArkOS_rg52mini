"""RG52 Metal Options. One operation per subprocess, private socket on stdin/out."""
import json, os, re, shutil, signal, subprocess, sys, time
from pathlib import Path
from contextlib import contextmanager

C = Path('/home/ark/.config')
TOOLS = Path('/opt/system')
OTA = '/usr/local/sbin/darkos-ota'
def run(*a, limit=15, check=True, data=None):
    p = subprocess.run(a, input=data or '', text=True, timeout=limit, check=check,
                       stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                       env={**os.environ,'LC_ALL':'C.UTF-8','LANGUAGE':'C'})
    return p.stdout.strip()
def sudo(*a, **kw):
    return run('sudo','-n',*a,**kw)
def active(unit):
    return run('systemctl','is-active',unit,check=False)=='active'
def state(b):
    return 'Вкл.' if b else 'Выкл.'
def done(note=''):
    return dict(message='Готово',note=note)
def page(title,rows):
    return dict(title=title,rows=rows or [['Ничего не найдено','','back']])
def error(note):
    return dict(message='Не удалось выполнить',note=note)
def send(obj):
    print(json.dumps(obj,ensure_ascii=False),flush=True)
def reply(**kwargs):
    send(kwargs)
    answer=json.loads(sys.stdin.readline())
    if not isinstance(answer,str) or not answer:
        raise ValueError()
    return answer
def prop(obj,iface,key):
    return obj.Get(iface,key,dbus_interface='org.freedesktop.DBus.Properties',timeout=5)

def wifi(op,arg):
    import dbus
    bus=dbus.SystemBus()
    nm='org.freedesktop.NetworkManager'
    mgr=bus.get_object(nm,'/org/freedesktop/NetworkManager')
    if op=='wifi':
        on=bool(prop(mgr,nm,'WirelessEnabled'))
        rows=[['Wi-Fi',state(on),'wifiOff' if on else 'wifiOn','', 'Отключить Wi-Fi?' if on else 'Включить Wi-Fi?']]
        if on: rows.extend([['Поиск сетей','','wifiScan'],['Сохранённые сети','','wifiKnown'],['Сведения о сети','','network']])
        return page('Wi-Fi',rows)
    if op in ('wifiOn','wifiOff'):
        mgr.Set(nm,'WirelessEnabled',dbus.Boolean(op=='wifiOn'),dbus_interface='org.freedesktop.DBus.Properties')
        return wifi('wifi','')
    w=nm+'.Device.Wireless'
    d=mgr.GetDeviceByIpIface('wlan0',dbus_interface=nm)
    dev=bus.get_object(nm,d)
    settings=nm+'.Settings.Connection'
    known={}
    for path in bus.get_object(nm,'/org/freedesktop/NetworkManager/Settings').ListConnections(dbus_interface=nm+'.Settings'):
        con=bus.get_object(nm,path)
        try: s=con.GetSettings(dbus_interface=settings)
        except dbus.DBusException: continue
        if '802-11-wireless' in s:
            known[str(s['connection']['uuid'])]=(con,bytes(s['802-11-wireless']['ssid']))
    if op=='wifiKnown':
        return page('Сохранённые сети',[[name.decode('utf8','replace'),'','wifiProfile',uid] for uid,(_,name) in known.items()])
    if op in ('wifiProfile','wifiForget','wifiUse','wifiDown'):
        con,ssid=known[arg]
        if op=='wifiProfile':
            return page(ssid.decode('utf8','replace'),[['Подключиться','','wifiUse',arg,'Подключиться?'],
                ['Отключиться','','wifiDown',arg,'Отключиться от сети?'],['Забыть сеть','','wifiForget',arg,'Удалить профиль сети?']])
        if op=='wifiForget': con.Delete(dbus_interface=settings)
        else: run('nmcli','-w','23','connection','up' if op=='wifiUse' else 'down','uuid',arg,limit=27)
        return done()
    if op=='wifiScan':
        last=prop(dev,w,'LastScan')
        try: dev.RequestScan(dbus.Dictionary({},signature='sv'),dbus_interface=w)
        except dbus.DBusException: pass
        for i in range(50):
            if last!=prop(dev,w,'LastScan'):break
            time.sleep(.12)
    apif=nm+'.AccessPoint'
    found={}
    for path in dev.GetAccessPoints(dbus_interface=w):
        try:
            ap=bus.get_object(nm,path).GetAll(apif,dbus_interface='org.freedesktop.DBus.Properties')
            ssid=bytes(ap['Ssid'])
            if not ssid:continue
            strength=int(ap['Strength'])
            flags=int(ap['WpaFlags'])|int(ap['RsnFlags'])
            sec='WPA' if flags&256 else 'SAE' if flags&1024 else '?' if flags or ap['Flags']&1 else ''
            key=ssid.hex()+':'+sec
            if key not in found or found[key][0]<strength:
                found[key]=(strength,path,ssid,sec)
        except dbus.DBusException:continue
    if op=='wifiScan':
        rows=[]
        for key,(strength,_,ssid,sec) in sorted(found.items(),key=lambda x:-x[1][0]):
            uid=next((k for k,(_,s) in known.items() if s==ssid),None)
            rows.append([ssid.decode('utf8','replace'),(sec+'  '+str(strength)+'%').strip(),
                         'wifiProfile' if uid else 'wifiJoin',uid or key,'' if uid else 'Подключиться к сети?'])
        return page('Wi-Fi',rows)
    if op=='wifiJoin':
        _,path,ssid,sec=found[arg]
        if sec=='?':return error('Тип защиты сети не поддерживается')
        config={}
        if sec:
            password=reply(password='Пароль Wi-Fi')
            config['802-11-wireless-security']={'key-mgmt':'sae' if sec=='SAE' else 'wpa-psk','psk':password}
        _,ac=mgr.AddAndActivateConnection(dbus.Dictionary(config,signature='sa{sv}'),d,path,dbus_interface=nm,timeout=12)
        for i in range(90):
            st=prop(bus.get_object(nm,ac),nm+'.Connection.Active','State')
            if st==2:return done(ssid.decode('utf8','replace'))
            if st>2:break
            time.sleep(.25)
        return error('Проверь пароль и сигнал')
    raise ValueError()

def bluetooth(op,arg):
    import dbus, dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
    DBusGMainLoop(set_as_default=True)
    # bttoggle.sh tests is-enabled, not whether BlueZ happens to be running.
    def enabled():
        return run('systemctl','is-enabled','bluetooth',check=False)=='enabled'
    if op=='btToggle':
        current='on' if enabled() else 'off'
        if current!=arg:raise ValueError()
        run('/usr/local/bin/bttoggle.sh',limit=30)
        time.sleep(1)
        if enabled()==(arg=='on'):return error('Bluetooth')
        op='bt'
    if op=='bt':
        on=enabled()
        rows=[['Bluetooth',state(on),'btToggle','on' if on else 'off','Отключить Bluetooth?' if on else 'Включить Bluetooth?']]
        if on:rows.extend([['Поиск устройств','','btScan'],['Мои устройства','','btKnown']])
        return page('Bluetooth',rows)
    bus=dbus.SystemBus()
    blue='org.bluez'
    devif=blue+'.Device1'
    adapt=blue+'.Adapter1'
    obj=lambda p:bus.get_object(blue,p)
    objects=lambda:obj('/').GetManagedObjects(dbus_interface='org.freedesktop.DBus.ObjectManager')
    adapter=next((p for p,v in objects().items() if adapt in v),None)
    if not adapter:return error('Адаптер недоступен')
    radio=dbus.Interface(obj(adapter),adapt)
    if not prop(obj(adapter),adapt,'Powered'):
        obj(adapter).Set(adapt,'Powered',dbus.Boolean(True),dbus_interface='org.freedesktop.DBus.Properties')
    if op=='btScan':
        radio.StartDiscovery(timeout=6)
        try:time.sleep(8)
        finally:radio.StopDiscovery(timeout=6)
    devices={str(v[devif]['Address']):(p,v[devif]) for p,v in objects().items() if devif in v and p.startswith(adapter+'/')}
    if op in ('btKnown','btScan'):
        rows=[]
        for addr,(_,dev) in devices.items():
            paired=bool(dev.get('Paired'))
            if op=='btKnown' and not paired:continue
            name=str(dev.get('Alias',addr))
            rows.append([name,'Подключено' if dev.get('Connected') else 'Сопряжено' if paired else addr[-5:],'btDevice',addr])
        return page('Bluetooth',sorted(rows))
    path,dev=devices[arg]
    name=str(dev.get('Alias',arg))
    if op=='btDevice':
        rows=[]
        if dev.get('Paired'):
            if dev.get('Connected'):rows.append(['Отключить','','btDisconnect',arg,'Отключить устройство?'])
            else:rows.append(['Подключить','','btConnect',arg,'Подключить устройство?'])
            rows.append(['Забыть устройство','','btRemove',arg,'Удалить сопряжение?'])
        else:rows.append(['Создать пару','','btPair',arg,'Создать пару и доверять?'])
        return page(name,rows+[['Адрес',arg]])
    device=dbus.Interface(obj(path),devif)
    if op=='btDisconnect':device.Disconnect(timeout=12)
    elif op=='btRemove':radio.RemoveDevice(path,timeout=12)
    elif op=='btConnect':device.Connect(timeout=20)
    elif op=='btPair':
        # Agent only for our own Pair call, never take over the default agent.
        agent=blue+'.Agent1'
        class Agent(dbus.service.Object):
            def check(self,p):
                if str(p)!=str(path):raise dbus.exceptions.DBusException('Rejected',name='org.bluez.Error.Rejected')
            @dbus.service.method(agent,in_signature='ou',out_signature='')
            def RequestConfirmation(self,p,n):
                self.check(p)
                if reply(confirm='Код совпадает?  %06d'%n,note=name)!='yes':raise ValueError()
            @dbus.service.method(agent,in_signature='o',out_signature='s')
            def RequestPinCode(self,p):
                self.check(p);return reply(password='PIN Bluetooth')
            @dbus.service.method(agent,in_signature='o',out_signature='u')
            def RequestPasskey(self,p):
                self.check(p);return dbus.UInt32(int(reply(password='PIN Bluetooth')))
            @dbus.service.method(agent,in_signature='ouq',out_signature='')
            def DisplayPasskey(self,p,n,entered):
                self.check(p);send(dict(progress='Код Bluetooth  %06d'%n))
            @dbus.service.method(agent,in_signature='os',out_signature='')
            def DisplayPinCode(self,p,n):
                self.check(p);send(dict(progress='PIN  '+n))
            @dbus.service.method(agent,in_signature='o',out_signature='')
            def RequestAuthorization(self,p):self.check(p)
            @dbus.service.method(agent,in_signature='os',out_signature='')
            def AuthorizeService(self,p,uuid):self.check(p)
            @dbus.service.method(agent,in_signature='',out_signature='')
            def Release(self):pass
            @dbus.service.method(agent,in_signature='',out_signature='')
            def Cancel(self):pass
        reg=dbus.Interface(obj('/org/bluez'),blue+'.AgentManager1')
        ap='/metal/pair'
        instance=Agent(bus,ap)
        reg.RegisterAgent(ap,'KeyboardDisplay')
        loop=GLib.MainLoop()
        ok=[]
        def success():ok.append(True);loop.quit()
        try:
            device.Pair(reply_handler=success,error_handler=lambda e:loop.quit(),timeout=60)
            loop.run()
        finally:reg.UnregisterAgent(ap)
        if not ok:return error('Сопряжение не выполнено')
        obj(path).Set(devif,'Trusted',dbus.Boolean(True),dbus_interface='org.freedesktop.DBus.Properties')
        if not prop(obj(path),devif,'Connected'):
            try:device.Connect(timeout=15)
            except dbus.DBusException:return done('Пара создана. Подключи в «Мои устройства»')
    else:raise ValueError()
    return done(name)

def network():
    rows=[['Wi-Fi',run('nmcli','-g','WIFI','general',check=False) or '—']]
    for key in ['IP4.ADDRESS','IP4.GATEWAY','IP4.DNS','HWADDR']:
        field=key if key.startswith('IP') else 'GENERAL.'+key
        val=run('nmcli','-e','no','-g',field,'dev','show','wlan0',check=False)
        rows.append([key,val.splitlines()[0] if val else '—'])
    rows.extend([[name,state(active(name))] for name in ['ssh','smbd','nmbd']])
    return page('Сведения о сети',rows)

def sysinfo():
    rows=[['dArkOS',run(OTA,'version').split()[0]],['Консоль',(C/'.DEVICE').read_text().strip()],
          ['Linux',os.uname().release],['USB · MTP',state(active('darkos-mtp'))]]
    for root in ['/roms','/roms2','/mnt/usbdrive','/']:
        if os.path.ismount(root):
            size,used,free=shutil.disk_usage(root)
            rows.append([root+' · свободно','%.1f / %.1f GiB'%(free/2**30,size/2**30)])
    return page('Система',rows)

def updates(op,arg):
    version=run(OTA,'version').split()[0]
    if op=='update':
        rows=[['Проверить обновления','','updateCheck']]
        status=sudo(OTA,'status',check=False)
        if 'snapshots: /' in status and re.search(r'"status":\s*"(applied|booted)"',status):
            rows.append(['Откат обновления','','rollback','','Откатить систему?'])
        return page('dArkOS '+version,rows)
    if op=='rollback':
        sudo(OTA,'rollback',limit=900)
        return done('Перезагрузи консоль')
    local=sudo(OTA,'local',limit=60)
    if local:
        path,ver,*_=local.splitlines()[-1].split('\t')
        choice=['install',path]
        label='Локальный пакет'
    else:
        if sudo(OTA,'local-problems',check=False):return error('Проверь пакет в папке update')
        out=sudo(OTA,'check',limit=60).splitlines()[-1]
        if out=='none':return dict(message='Обновлений нет',note='dArkOS '+version)
        entry=json.loads(out)
        ver=entry['version']
        label='%d MiB'%(int(entry['size'])//1048576)
        choice=['update']
    if op=='updateCheck':
        return page('dArkOS '+version,[['Установить '+ver,label,'install',ver,'Обновить ОС до '+ver+'?']])
    if arg!=ver:return error('Версия изменилась')
    sudo(OTA,*choice,limit=900)
    return done('Перезагрузи консоль')

def browse(arg):
    roots=['/roms','/roms2','/mnt/usbdrive']
    if not arg:return page('Файлы',[[r,'','browse',r] for r in roots if os.path.ismount(r)])
    path=Path(arg).resolve(strict=True)
    if not any(os.path.ismount(r) and (path==Path(r) or Path(r) in path.parents) for r in roots):raise ValueError()
    items=[]
    for f in path.iterdir():
        if f.is_symlink() or f.name.startswith('.'):continue
        if f.is_dir():items.append([f.name,'/','browse',str(f)])
        elif f.is_file():items.append([f.name,'%.1f MiB'%(f.stat().st_size/2**20)])
    items.sort(key=lambda i:(len(i)<3,i[0].lower()))
    return dict(title=path.name,rows=items or [['Пусто','','back']])

def toggle_script(original,reverse):
    folder=(TOOLS/original).parent
    other=Path('/usr/local/bin')/reverse
    if not other.is_file():raise ValueError()
    sudo('cp',str(other),str(folder/reverse))
    sudo('unlink',str(TOOLS/original))
    return dict(message='Готово',refresh=True)

def reset_emu(name):
    targets={'Restore Default BigPEmu Settings.sh':('/opt/bigpemu/defaultconfigs/BigPEmuConfig.bigpcfg.rk3566','/home/ark/.bigpemu_userdata/BigPEmuConfig.bigpcfg'),
             'Restore Default Drastic Settings.sh':('/opt/drastic/config/backup/configs/drastic.cfg.rg52mini','/opt/drastic/config/drastic.cfg'),
             'Restore Default DSperate settings.sh':('/opt/DSperate/config/dsperate.ini',('/roms2' if os.path.ismount('/roms2') else '/roms')+'/nds/dsperate/dsperate.ini')}
    for n in ('GZdoom','LZdoom'):
        f=str(C/n.lower()/(n.lower()+'.ini'))
        targets['Restore Default '+n+' Settings.sh']=(str(Path(f).parent/'backup'/(Path(f).name+'.rg52mini')),f)
    for n in ('Retroarch','Retroarch32'):
        for label,file in [('', 'retroarch.cfg'),(' Core','retroarch-core-options.cfg')]:
            f=str(C/n.lower()/file)
            targets['Reset '+n+label+' Settings.sh']=(f+'.bak',f)
    if name=='Restore Default PPSSPP Controls.sh':
        for root in ['/roms','/roms2']:
            if not os.path.ismount(root):continue
            for file in ('controls.ini','ppsspp.ini','ppsspp.ini.sdl'):
                f=Path(root)/'psp/ppsspp/PSP/SYSTEM'/file
                if f.is_file() and not f.is_symlink():f.rename(backup(f))
        return done('Копии сохранены рядом с файлами')
    if name=='Restore ECWolf Joystick.sh':
        f=C/'ecwolf/ecwolf.cfg'
        text,n=re.subn(r'(?m)^JoystickEnabled\s*=.*$', 'JoystickEnabled = 1;',f.read_text())
        if not n:raise ValueError()
        shutil.copyfile(f,backup(f));f.write_text(text)
    else:
        src,dest=map(Path,targets[name])
        if not src.is_file() or dest.is_symlink():raise ValueError()
        if dest.exists():shutil.copyfile(dest,backup(dest))
        temp=dest.with_name(dest.name+'.metal-new')
        with temp.open('xb') as f:f.write(src.read_bytes())
        temp.replace(dest)
    return done()

def backup(path):
    return path.with_name(path.name+'.metal-'+str(time.time_ns()))

def ps1(generate):
    root=Path('/roms2/psx' if os.path.ismount('/roms2') else '/roms/psx')
    if not root.is_dir():raise ValueError()
    changed=0
    for folder in [root]+[p for p in root.iterdir() if p.is_dir() and not p.is_symlink()]:
        if not generate:
            for f in folder.iterdir():
                if f.suffix.lower()=='.m3u' and f.is_file() and not f.is_symlink():
                    f.rename(backup(f));changed+=1
            continue
        groups={}
        for f in sorted(folder.iterdir()):
            if not f.is_file() or f.suffix.lower() not in ('.chd','.cue','.pbp','.iso'):continue
            match=re.match(r'(.+?)\s*[\[(](?:disc|disk|cd)\s*(\d+)[\])]',f.stem,re.I)
            if match:groups.setdefault(match[1],[]).append((int(match[2]),f.name))
        for name,discs in groups.items():
            dest=folder/(name+'.m3u')
            if len(discs)>1 and not dest.exists():
                with dest.open('x') as out:out.writelines(f+'\n' for _,f in sorted(discs))
                changed+=1
    return done('M3U · '+str(changed))

def advanced(tool):
    name=Path(tool).name
    if name=='Fix Audio.sh':
        run('/usr/local/bin/headphone-path.sh')
        return done('Выход выбран по разъёму')
    if name=='Fix Global Hotkeys.sh':
        svc='/etc/systemd/system/ogage.service'
        sudo('cp',svc+'.bak',svc)
        sudo('systemctl','daemon-reload')
        sudo('systemctl','enable','ogage')
        sudo('systemctl','restart','ogage')
        return done()
    if name in ('Disable BIOS Check.sh','Enable BIOS Check.sh','Swap Start+Select with FN+Back.sh','Restore Start+Select.sh'):
        if 'BIOS' in name:
            enable=name.startswith('Enable')
            mark=C/'.NOBIOSCHECK'
            other=('Disable' if enable else 'Enable')+' BIOS Check.sh'
        else:
            enable=name.startswith('Restore')
            mark=C/'.SWAP_START_HOME'
            other='Swap Start+Select with FN+Back.sh' if enable else 'Restore Start+Select.sh'
            sudo('tee','/sys/devices/platform/play_joystick/swap_start_home',data='0\n' if enable else '1\n')
        if enable:mark.unlink(missing_ok=True)
        else:mark.touch()
        return toggle_script(tool,other)
    if name in ('Enable Fan.sh','Disable Fan.sh'):
        enable=name.startswith('Enable')
        driver=Path('/sys/bus/platform/drivers/pwm-fan')
        if enable:
            if not (driver/'pwm-fan').exists():sudo('tee',str(driver/'bind'),data='pwm-fan\n')
            (C/'.FAN_DISABLED').unlink(missing_ok=True)
        else:
            for f in driver.iterdir():
                if f.is_symlink() and f.name!='module':sudo('tee',str(driver/'unbind'),data=f.name+'\n')
            (C/'.FAN_DISABLED').touch()
        return toggle_script(tool,('Disable' if enable else 'Enable')+' Fan.sh')
    if name.startswith(('Restore Default','Reset Retroarch','Restore ECWolf')):return reset_emu(name)
    return separate()

def separate():
    return dict(message='Требуется штатный режим',note='dArkOS → START → Options')

def tool(name):
    f=TOOLS/name
    if not name.endswith('.sh') or f.resolve()!=f or TOOLS not in f.parents or not f.is_file():raise ValueError()
    if name.startswith('Advanced/'):return advanced(name)
    if name in ('Enable Remote Services.sh','Disable Remote Services.sh'):
        enable=name.startswith('Enable')
        if enable and not run('ip','route','show','default'):return error('Подключись к Wi-Fi')
        # Preserve stock service policy. Do not pipe the filebrowser daemon.
        subprocess.run(['/bin/bash',str(f)],check=False,timeout=38,stdin=subprocess.DEVNULL,
                       stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True)
        if any(active(unit)!=enable for unit in ('ssh','smbd','nmbd')):return error('Проверь службы в «Сведения о сети»')
        return done(run('hostname','-I').split(' ')[0] if enable else '')
    if name in ('Enable USB File Transfer.sh','Disable USB File Transfer.sh'):
        enable=name.startswith('Enable')
        sudo('systemctl','enable' if enable else 'disable','--now','darkos-mtp')
        return toggle_script(name,('Disable' if enable else 'Enable')+' USB File Transfer.sh')
    if name in ('USB Drive Mount.sh','USB Drive Unmount.sh'):
        target='/mnt/usbdrive'
        if name=='USB Drive Mount.sh':
            if os.path.ismount(target):return done(target)
            fs=run('lsblk','-no','FSTYPE','/dev/sda1')
            if fs not in ('ntfs','vfat','exfat'):return error('Нужен USB · FAT, exFAT или NTFS')
            sudo('mkdir','-p',target)
            sudo('mount','-t','ntfs-3g' if fs=='ntfs' else fs,'/dev/sda1',target,'-o','uid=1002')
        else:
            if not os.path.ismount(target):return error('USB не подключён')
            sudo('umount',target)
        return done(target)
    if name=='Change Password.sh':
        old=reply(password='Текущий пароль ark')
        new=reply(password='Новый пароль ark')
        if new!=reply(password='Повтори новый пароль'):return error('Пароли не совпадают')
        if any('\n' in s or '\0' in s for s in (new,old)):raise ValueError()
        run('/usr/bin/passwd','ark',data='\n'.join([old,new,new,'']))
        return done()
    if name in ('PS1 - Delete m3u files.sh','PS1 - Generate m3u files.sh'):return ps1('Generate' in name)
    if name=='Remove ._ Files.sh':
        n=0
        for root in ['/roms','/roms2']:
            if not os.path.ismount(root):continue
            for path,dirs,files in os.walk(root):
                for file in files:
                    if not file.startswith('._'):continue
                    f=Path(path)/file
                    if f.is_symlink() or not f.is_file():continue
                    with f.open('rb') as b:
                        if b.read(4)!=b'\0\5\x16\7':continue
                    f.unlink();n+=1
        return done('AppleDouble · '+str(n))
    return separate()

def dispatch(op,arg):
    if op.startswith('wifi'):
        if not active('NetworkManager'):
            if op=='wifi':return page('Wi-Fi',[['Wi-Fi','Выкл.','wifiOn','','Включить Wi-Fi?']])
            if op!='wifiOn':raise ValueError()
            sudo('systemctl','enable','--now','NetworkManager')
            time.sleep(1)
        return wifi(op,arg)
    if op.startswith('bt'):return bluetooth(op,arg)
    if op=='network':return network()
    if op=='system':return sysinfo()
    if op in ('update','updateCheck','rollback','install'):return updates(op,arg)
    if op=='browse':return browse(arg)
    if op=='tool':return tool(arg)
    raise ValueError()

if __name__=='__main__':
    signal.alarm(1100)
    try:
        op,arg=json.loads(sys.stdin.readline())
        if op not in ('install','rollback'):signal.alarm(180)
        result=dispatch(op,arg)
    except Exception as e:
        result=error({'btPair':'Проверь режим сопряжения','wifiJoin':'Проверь сеть и пароль',
            'btConnect':'Устройство недоступно','updateCheck':'Проверь Wi-Fi и время',
            'tool':'Проверь доступность функции'}.get(op if 'op' in globals() else '','Попробуй ещё раз'))
    send(dict(result=result))
