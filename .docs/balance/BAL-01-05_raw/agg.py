import re,glob,os,statistics as st,json,csv,sys
S='/tmp/claude-0/s/008298017593/scratchpad/r05'
rows=[]
def num(x):
    m=re.search(r'[-+]?\d+(\.\d+)?',x); return float(m.group()) if m else None
for f in sorted(glob.glob(S+'/out/*.md')):
    name=os.path.basename(f)[:-3]; p,mode,seed=name.split('_')
    t=open(f,encoding='utf-8').read()
    r={'persona':p,'mode':mode,'seed':seed,'clear':None,'runs':None,'rebirths':None,'hours':None,'capped':None,'complete':None,'dash_rate':None}
    m=re.search(r'\| 1 \| (O|X) \| (\d+) \| (\d+) \| ([\d.]+) h',t)
    if m: r.update(clear=m.group(1)=='O',runs=int(m.group(2)),rebirths=int(m.group(3)),hours=float(m.group(4)))
    m=re.search(r'대시: 조건 충족 판정 (\d+)회, 발동 (\d+)회',t)
    if m and int(m.group(1))>0: r['dash_rate']=int(m.group(2))/int(m.group(1))
    r['complete']= '완료 1/1' in t
    r['capped']= '상한 미완료 1' in t
    r['ending_lines']=re.findall(r'엔딩 최초 획득[^\n]*',t)
    for lbl,key in [('최초 D10 클리어','d10'),('히든 H01–H05 전체','hidden'),('진엔딩 T00','true'),('엔딩 8종 전체','endings8'),('영구 스킬 27종 전체','skills27'),('전체 콘텐츠 완료','all')]:
        mm=re.search(r'\| '+re.escape(lbl)+r' \| ([^|]*)\|',t)
        r[key]=mm.group(1).strip() if mm else None
    rows.append(r)
# error/termination from log
for r in rows:
    lg=S+'/log/%s_%s_%s.log'%(r['persona'],r['mode'],r['seed'])
    txt=open(lg,encoding='utf-8',errors='ignore').read() if os.path.exists(lg) else ''
    r['script_error']='SCRIPT ERROR' in txt
    r['objdb']=('ObjectDB' in txt)
    r['engine_sec']=None
with open(S+'/runs.csv','w',newline='',encoding='utf-8') as fh:
    w=csv.DictWriter(fh,fieldnames=[k for k in rows[0] if k!='ending_lines']); w.writeheader()
    for r in rows: w.writerow({k:v for k,v in r.items() if k!='ending_lines'})
print('n=',len(rows))
for p in ['beginner','regular','master']:
  for mode in ['first','continue']:
    g=[r for r in rows if r['persona']==p and r['mode']==mode]
    if not g: continue
    cl=[r for r in g if r['clear']]
    hs=[r['hours'] for r in cl]
    line=f"{p} {mode}: n={len(g)} clear={len(cl)} ({100*len(cl)/len(g):.0f}%) "
    if hs: line+=f"clear_h median={st.median(hs):.2f} min={min(hs):.2f} max={max(hs):.2f} rebirth_med={st.median([r['rebirths'] for r in cl]):.1f} "
    if mode=='continue':
        c=[r for r in g if r['complete']]
        line+=f"complete={len(c)}/{len(g)} capped={sum(1 for r in g if r['capped'])} errors={sum(r['script_error'] for r in g)} "
        for k in ['hidden','true','endings8','skills27']:
            line+=f"{k}={sum(1 for r in g if r[k] and r[k].startswith('1/'))} "
    dr=[r['dash_rate'] for r in g if r['dash_rate'] is not None]
    if dr: line+=f"dash={st.mean(dr)*100:.1f}%"
    print(line)
