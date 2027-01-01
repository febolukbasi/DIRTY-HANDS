"""Compiles cases/*.txt into data/. python3 tools/build_cases.py [id...]
One readable file per case (SPOILERS inside). Sections start with '@'. Lists use ';'. Fields use '|'. Tags in {braces} end a line of speech:
{tell x} {lie .5} {jot note} {do eff; eff} {if cond; cond} {narr}"""
import json,re,sys,os,glob
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
def die(m): raise SystemExit(f'{CUR}: {m}')
CUR=''
def cond(s):
    """a; b = all.  a / b = any.  2 of a,b,c = count."""
    s=s.strip()
    if not s: return None
    p=[one(x) for x in s.split(';') if x.strip()]; return p[0] if len(p)==1 else p
def one(x):
    x=x.strip(); m=re.match(r'^(\d+) of (.+)$',x)
    if m: return {"count":int(m[1]),"of":[y.strip() for y in m[2].split(',')]}
    if ' / ' in x: return {"any":[one(y) for y in x.split(' / ')]}
    return x
def effs(s): return [x.strip() for x in s.split(';') if x.strip()]
def flds(s,n=0): p=[x.strip() for x in re.split(r'\s\|(?=\s|$)',' '+s)]; return p+['']*(n-len(p))
def opts(ps):
    """trailing 'key: value' fields"""
    o={}
    for p in ps:
        if not p: continue
        m=re.match(r'^(when|do|ask|repeat|hint|report|confirm|claim|say|tainted|caught|after|next|sound|else|needs|hits|label|seen|clear|epitaph|reach)(?::\s*(.*))?$',p,re.S)
        if not m: die(f'bad option "{p}"')
        k,v=m[1],m[2] or ''
        o[k]=cond(v) if k in('when','tainted','caught') else effs(v) if k in('do','after') else True if k in('repeat','hint','report','reach') else int(v) if k=='hits' else v
    return o
def speech(t):
    o={}
    for m in re.finditer(r'\{(tell|lie|jot|do|if|narr)\s*([^}]*)\}',t):
        k,v=m[1],m[2].strip(); o[k]=float(v) if k=='lie' else effs(v) if k=='do' else cond(v) if k=='if' else True if k=='narr' else v
    t=re.sub(r'\s*\{(tell|lie|jot|do|if|narr)[^}]*\}','',t).strip()
    if not re.match(r'^[a-z_]+: ',t): die(f'line has no speaker: {t[:60]}')
    return {"t":t,**o} if o else t
def vec(s): return [float(x) for x in s.split(',')]
def num(v):
    if re.match(r'^-?[\d.]+$',v): return float(v)
    return {'true':True,'false':False}.get(v,v)
def kv(ws): return {k:vec(v) if k=='head_turn' else num(v) for k,v in (w.split('=',1) for w in ws)}
def detail(rest):
    m=re.match(r'^([-\d.,]+)\s+(.*)$',rest); a=vec(m[1]); d={"at":a[:3],"r":a[3]}; body=m[2]; p=flds(body); o=opts(p[1:]); b=p[0]
    if b.startswith('note '): d['note']=b[5:].strip()
    else: d['say']=b
    d.update({k:o[k] for k in('when','do') if k in o}); return d
def act(rest):
    p=flds(rest); m=re.match(r'^([^:]+): (.*)$',p[0],re.S); d={}
    d['label']=(m[1] if m else p[0]).strip(); 
    if m and m[2].strip(): d['say']=m[2].strip()
    o=opts([x for x in p[1:] if not x.startswith('note ')])
    for x in p[1:]:
        if x.startswith('note '): d['note']=x[5:].strip()
    d.update(o); return d
def scene(lines):
    s={"env":{},"rooms":[],"lights":[],"props":[],"people":[],"on_enter":[]}; cur=None
    for ln in lines:
        w=ln.split(); k=w[0]; rest=ln.strip()[len(k):].strip()
        if not ln.startswith(' '):
            cur=None
            if k in('name','music','floor_sound'): s[k]=rest
            elif k=='ambience': s[k]=rest.split()
            elif k=='spawn': a=vec(w[1]); s['spawn']={"at":[a[0],0,a[1]],"yaw":a[2]}
            elif k=='from': a=vec(w[2]); s.setdefault('spawns',{})[w[1]]={"at":[a[0],0,a[1]],"yaw":a[2]}
            elif k=='enter': s['on_enter'].append(rest)
            elif k=='env': s['env'].update(kv(w[1:]))
            elif k=='rain': a=vec(w[1]); s['rain']={"at":a[:3],"size":a[3:],**kv(w[2:])}
            elif k=='room':
                a=vec(w[1]);z=vec(w[2].replace('x',',')); r={"at":a,"size":z,**kv(w[3:]),"open":[]}
                if 'skip' in r: r['skip']=r['skip'].split(',')
                s['rooms'].append(r)
            elif k=='open':
                o={"side":w[1],"x":float(w[2]),"w":1.0,"h":2.1,"y":0}; e=kv(w[3:]); f=e.get('fill','')
                if f in('window_tall','window_factory'): o.update({"w":1.3,"h":1.92,"y":.72} if f=='window_tall' else {"w":1.9,"h":1.3,"y":1.1})
                o.update(e); r=s['rooms'][-1]; r['open'].append(o); cur=o; o['_door']=True
                if f.startswith('window') and e.get('light',True):
                    (cx,cz),(W,D)=r['at'],r['size'];sd=w[1];x=o['x'];ry=r.get('y',0); out={"n":(cx+x,cz-D/2-2.5),"s":(cx+x,cz+D/2+2.5),"w":(cx-W/2-2.5,cz+x),"e":(cx+W/2+2.5,cz+x)}[sd]; inn={"n":(cx+x*.6,cz+.6),"s":(cx+x*.6,cz-.6),"w":(cx+.6,cz+x*.6),"e":(cx-.6,cz+x*.6)}[sd]
                    s['lights'].append({"type":"window","at":[out[0],ry+o['y']+o['h']*.62,out[1]],"to":[inn[0],ry+.2,inn[1]],"color":s['env'].get('moon','#9fc0d6'),"energy":e.get('light',9) if not isinstance(e.get('light'),bool) else 9,"angle":27,"range":13,"shadow":True})
                o.pop('light',None)
            elif k in('lamp','fire','neon'):
                l={"type":"omni" if k=='lamp' else k,"at":vec(w[1]),"color":{"lamp":"#ffb46b","fire":"#ff7a33","neon":"#ff2f42"}[k],"energy":2.4,"range":5,"shadow":k=='lamp'}; e=kv(w[2:]); l.update({{"e":"energy","r":"range","c":"color"}.get(a,a):b for a,b in e.items()}); s['lights'].append(l)
            elif k in('spot','window'):
                l={"type":k,"at":vec(w[1]),"to":vec(w[2]),"color":"#ffe0b0","energy":9,"range":9,"angle":32,"shadow":True}; l.update({{"e":"energy","r":"range","c":"color"}.get(a,a):b for a,b in kv(w[3:]).items()}); s['lights'].append(l)
            elif k=='block': s.setdefault('blocks',[]).append({"mat":w[1],"at":vec(w[2]),"size":vec(w[3]),**kv(w[4:])})
            elif k=='city': s['city']=json.loads(rest)
            elif k=='ramp': s.setdefault('ramps',[]).append({"from":vec(w[1]),"to":vec(w[2]),"w":float(w[3])})
            elif k=='water': s['water']=kv(w[1:]); s['water']['size']=vec(s['water']['size']); s['water']['at']=vec(s['water']['at'])
            elif k=='person':
                a=vec(w[3]); cur={"who":w[1],"pose":w[2],"at":[a[0],a[1],a[2]] if len(a)==3 else [a[0],0,a[1]],"look_at_player":True,**kv(w[4:]),"details":{}}; s['people'].append(cur)
            else:
                cur={"m":k,"at":vec(w[1]),**kv(w[2:])}; s['props'].append(cur)
                if k=='pic': cur['pic']=cur['name']; del cur['name']
        else:
            if cur is None: die('indented line without owner: '+ln)
            if k in('when','hide_when'): cur[k]=cond(rest); continue
            if 'who' in cur:
                if k in('head','chest','hand_l','hand_r','feet'):
                    p=flds(rest); o=opts(p[1:]); d={"note":p[0][5:].strip()} if p[0].startswith('note ') else {"say":p[0]}; d.update(o); cur['details'][k]=d
                elif k=='pocket': p=flds(rest); o=opts([x for x in p[1:] if not x.startswith('note ')]); cur['pocket']={"say":p[0],**o,**{'note':x[5:].strip() for x in p[1:] if x.startswith('note ')}}
                elif k=='act': reg,_,r2=rest.partition(' '); a=act(r2); a['region']=reg; a['seen']=a['seen'].split(',') if 'seen' in a else a.pop('seen',None); a={x:y for x,y in a.items() if y is not None}; cur.setdefault('acts',[]).append(a)
                elif k=='gone': n,_,c=rest.partition(' '); cur.setdefault('gone_when',{})[n]=cond(c)
                else: die('person line: '+ln)
                continue
            x=cur.setdefault('x_' if '_door' in cur else 'x',{})
            if k=='name': x['name']=rest
            elif k=='look': x['look']=rest
            elif k=='fixed': x['fixed']=True
            elif k=='d': x.setdefault('details',[]).append(detail(rest))
            elif k in('open','smell'):
                if k=='smell': a=act('Smell it: '+rest if ' | ' not in rest else 'Smell it: '+rest); a.pop('label')
                else: a=act(rest)
                x[k]=a
            elif k=='use':
                a=act(rest)
                if 'when' in a: a['show_when']=a.pop('when')
                if a.get('say') and not re.match(r'^[a-z_]+: ',a['say']): a['say']='silas: '+a['say']
                x['use']=a
            elif k in('drive','travel','hearing','wall','radio','files','obituary'): x['use']={"label":rest or {'drive':'Get in','travel':'Go','hearing':'Begin the hearing','wall':'Stand in front of it','radio':'Turn it on','files':'Look through the files','obituary':'Read it'}[k],k:True}
            elif k=='take': p=flds(rest); x['take']=effs(p[0]); x.update({'take_say':'silas: '+p[1]} if len(p)>1 and p[1] else {})
            elif k=='lock': p=flds(rest); x['lock']={"pins":int(p[0]),"do":effs(p[1])}
            elif k in('break','work'):
                a=act(rest)
                if a.get('say') and not re.match(r'^[a-z_]+: ',a['say']): a['say']='silas: '+a['say']
                (x.__setitem__('break',a) if k=='break' else x.setdefault('work',[]).append(a))
            elif k=='text':
                p=flds(rest); e=kv(p[0].split()); e['at']=vec(e['at']); e['str']=p[1].replace('\\n','\n'); cur.setdefault('text',[]).append(e)
            else: die('prop line: '+ln)
    for r in s['rooms']:
        for o in r['open']: o.pop('_door',None)
    return s
def talk(lines,out,hdr):
    who,_,o=hdr.partition(' '); t={"nerve":99,"open":[],"again":[],"topics":[],"fallback":{},"show":{}}; m=re.search(r'nerve=(\d+)',o); 
    if m: t['nerve']=int(m[1])
    m=re.search(r'lawyer="([^"]+)"',o); 
    if m: t['lawyer']=m[1]
    if 'nolawyer' in o: t['no_lawyer']=True
    dst=None
    for ln in lines:
        ln=ln.strip()
        if ln.startswith('>>'):
            p=flds(ln[2:]); q=opts(p[1:]); top=t['topics'][-1]; pr={**q,"lines":[]}; top.setdefault('press',{})[p[0]]=pr; dst=pr['lines']
        elif ln.startswith('> choice '):
            p=flds(ln[9:]); q=opts(p[1:]); top=t['topics'][-1]; top.pop('lines',None); c={"label":p[0],**q,"lines":[]}; top.setdefault('choices',[]).append(c); dst=c['lines']
        elif ln.startswith('>'):
            p=flds(ln[1:]); w=p[0].split()
            if w[0]=='ask': q=opts(p[2:]); top={"id":w[1],"ask":p[1],**q,"lines":[]}; t['topics'].append(top); dst=top['lines']
            elif w[0] in('show','wrong'):
                q=opts(p[1:]); e={**q,"lines":[]}; dst=e['lines']
                for n in w[1:]: t.setdefault(w[0],{})[n]=e
            elif w[0]=='fallback': dst=t['fallback'].setdefault(w[1],[])
            elif w[0] in('open','again'): dst=t[w[0]]
            else: die('talk '+ln)
        else: dst.append(speech(ln))
    out[who]=t
def compile(path):
    global CUR; CUR=os.path.basename(path); cid=CUR[:-4]; raw=[l.rstrip() for l in open(path,encoding='utf8') if l.strip() and not l.startswith('#')]
    secs=[]
    for l in raw:
        if l.startswith('@'): secs.append((l[1:],[]))
        else: secs[-1][1].append(l)
    c={"notes":{},"conclusions":[],"hints":{},"report":{},"outcomes":{},"travel":[],"events":[],"contradictions":[],"talk_cost":2,"rate":{"slow":40,"fast":40}}; tk={}; sc={}; pp={}
    for h,ls in secs:
        k,_,a=h.partition(' ')
        if k=='case':
            for l in ls:
                x,_,v=l.partition(': '); c[x]=effs(v) if x=='begin' else [y.strip().split(',') for y in v.split(';')] if x=='contradictions' else num(v) if x=='hub' else {'slow':num(v),'fast':num(v)} if x=='rate' else v
            c['start_scene']=c.pop('start')
        elif k=='notes': c['notes'].update({l.split(': ',1)[0]:l.split(': ',1)[1] for l in ls})
        elif k=='concl':
            for l in ls:
                p=flds(l,6); d={"id":p[0],"question":p[1],"statement":p[4],"from":p[3].split()}
                if '*' in p[2]: d['true']=True
                if '!' in p[2]: d['essential']=True
                if '3' in p[2]: d['min']=3
                if p[5]: d['effects']=effs(p[5])
                c['conclusions'].append(d)
        elif k=='hints':
            for l in ls: q,_,v=l.partition(': '); c['hints'][q]=['inez: '+x.strip() for x in v.split(';;')]
        elif k=='report': c['report'].update({l.split(': ',1)[0]:'inez: '+l.split(': ',1)[1] for l in ls})
        elif k=='talk': talk(ls,tk,a)
        elif k=='scene': sc[a.strip()]=scene(ls)
        elif k=='person': p=flds(a); pid,nm=p[0].split(' ',1); pp[pid]={"name":nm,"voice":p[1],"poses":p[2].split(),"look":json.loads(ls[0]),"noticed":[x.strip() for x in ls[1].split(';;')] if len(ls)>1 else ["Yes?","Still me.","..."]}
        elif k=='travel':
            for l in ls: p=flds(l); c['travel'].append({"id":p[0],"label":p[1],**opts(p[2:])})
        elif k=='events':
            for l in ls: p=flds(l); q=opts(p[1:]); q.setdefault('do',[]); c['events'].append({"at":p[0],**q})
        elif k=='outcomes':
            for l in ls: p=flds(l); q=opts(p[4:]); c['outcomes'][p[0]]={"title":p[1],"press":p[2],"line":p[3],**q}
        elif k=='deadline':
            p=flds(ls[0]); dl={"time":p[0],"do":effs(p[1])}; o=opts(p[2:])
            # "when:" on a deadline means: only if it's still true when the clock gets there.
            if 'when' in o: dl['do']=[{"if":o['when'],"do":dl['do']}]
            c['deadline']=dl
        elif k=='hearing':
            H={"scene":a.strip() or 'court',"accusable":[],"charge":{},"exhibits":[],"no_charge":"open"}
            for l in ls:
                w,_,r=l.partition(' '); p=flds(r)
                if w=='accuse': H['accusable'].append([p[0],p[1]])
                elif w=='charge': H['charge'][p[0]]={"elements":p[1].split(),"held":p[2],"dismissed":p[3]}
                elif w=='words': H.setdefault('words',{})[p[0]]=p[1]
                elif w=='guilty': H['guilty']=r.strip()
                elif w=='nocharge': H['no_charge']=r.strip()
                elif w=='x': q=opts([y for y in p[4:] if not y.startswith('q ')]); H['exhibits'].append({"id":p[0],"name":p[1],"against":p[2].split(),"proves":p[3].split(),**{('tainted_when' if z=='tainted' else z):v for z,v in q.items() if z!='caught'}}); 
                elif w=='q': H['exhibits'][-1]['challenge']=dict(zip(('q','truth','lie','caught'),p)); 
                elif w=='caught': H['exhibits'][-1]['challenge']['caught_when']=cond(r)
            if 'words' in H: H['in_place']=True
            c['hearing']=H
        elif k=='seeds': c['seeds']=[effs(l) for l in ls]
        elif k=='chess': c['chess']=json.loads('\n'.join(ls))
        elif k=='recon':
            c['recon']=json.loads('\n'.join(ls))
            if 'when' in c['recon']: c['recon']['when']=cond(c['recon']['when'])
        else: die('unknown section '+k)
    for w,t in tk.items():
        if t['nerve']<50: c.setdefault('begin',[]).insert(0,f"add nerve_{w} {t['nerve']}")
    # Whoever has hints and answers written for her can be asked for them. Write `> ask hint` or `> ask report` in the case only to gate them.
    if 'inez' in tk and not c.get('hub'):
        ts=tk['inez']['topics']; at=next((i for i,t in enumerate(ts) if t['id']=='end'),len(ts))
        for i,f,q,on in (('report','report','This is what I think.',{'any':['believe:'+x for x in c['report']]}),('hint','hints','What would you do?',None)):
            if c[f] and not any(t.get(i) for t in ts): ts.insert(at,{'id':i,'ask':q,i:True,'lines':[],**({'when':on} if on else {})})
    def dump(d,p):
        os.makedirs(os.path.dirname(p),exist_ok=True); s=json.dumps(d,indent=1,ensure_ascii=False)
        if not os.path.exists(p) or open(p).read()!=s: open(p,'w').write(s)
    D=R+'/data'; dump(c,f'{D}/cases/{cid}.json'); dump(tk,f'{D}/talk/{cid}.json')
    for n,s in sc.items(): dump(s,f'{D}/scenes/{n}.json')
    for n,s in pp.items(): dump(s,f'{D}/people/{n}.json')
    # cheap checks here, the thorough ones in tests/logic.gd
    allj=json.dumps([c,tk,sc]); 
    for n in c['notes']:
        if f'"note": "{n}"' not in allj and f'"jot": "{n}"' not in allj and f'"note {n}"' not in allj: print(f'  {cid}: nothing gives note {n}')
    for m in set(re.findall(r'"(?:note|jot)": "([^"]+)"',allj))-set(c['notes']): print(f'  {cid}: unknown note {m}')
    print(f"{cid}: {len(c['notes'])} notes, {len(c['conclusions'])} conclusions, {len(tk)} talkers, {len(sc)} scenes, {len(pp)} people")
def unique():
    # People and scenes are shared by the whole game: a second one with the same id silently replaces the first.
    seen={}; bad=0
    for p in sorted(glob.glob(R+'/cases/*.txt')):
        for k,i in re.findall(r'(?m)^@(person|scene) (\S+)',open(p).read()):
            if (k,i) in seen: print(f'{k} {i} is in both {seen[k,i]} and {os.path.basename(p)}'); bad=1
            seen[k,i]=os.path.basename(p)
    if bad: sys.exit('Every person and scene needs an id of its own.')
def tells():
    # A tell the body doesn't know is silently nothing.
    src=open(R+'/scripts/world/person.gd').read(); src=src[src.index('func tell('):src.index('func _pose_face(')]
    known=set(re.findall(r'"([a-z_]+)"(?=[^\n{]*:)',src))|{''}
    bad={(t,os.path.basename(p)) for p in glob.glob(R+'/data/talk/*.json') for t in re.findall(r'"tell": "([^"]*)"',open(p).read())}
    bad={x for x in bad if x[0] not in known}
    if bad: sys.exit(f'Nobody can do these tells: {sorted(bad)}')
if __name__=='__main__':
    ids=sys.argv[1:]; unique()
    for p in sorted(glob.glob(R+'/cases/*.txt')):
        if not ids or os.path.basename(p)[:-4] in ids: compile(p)
    tells()
