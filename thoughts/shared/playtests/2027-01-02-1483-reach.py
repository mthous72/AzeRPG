import json,re
from collections import Counter,defaultdict
S='scratch/'
A=json.load(open(S+'n/plan-w-s.json')); O=json.load(open(S+'n/planold-w.json')); P=json.load(open(S+'n/plan-p.json'))
Q={f:json.load(open(S+f'blindq/{f}.json')) for f in('questions','reserve','new-questions')}
tok=lambda s:(len(s)+3)//4
def take(l,n,cap,used):
    out=[];t=0
    for c in l:
        if len(out)>=n: break
        if c in used: continue
        k=tok('- '+c)
        if t+k>cap and out: break
        out.append(c);used.add(c);t+=k
    return out
T=defaultdict(Counter); tk=Counter(); H='Found by searching the story so far'
for a,o,p in zip(A,O,P):
    q=Q[a['set']][a['k']]; g='new' if a['set']=='new-questions' else 'old'; hit=lambda s:any(re.search(r'\b'+w,s.lower()) for w in q['answer'])
    t=p['prompt']; i=t.find(H); blk=t[i:].split('\n') if i>=0 else []; n=1
    while n<len(blk) and blk[n].startswith('- '): n+=1
    now='\n'.join(blk[1:n]); rest=t.replace(now,'') if now else t
    rest=rest.replace(a['action'],''); base=hit(rest); L=a['lines']; ph=a['real']
    def v(name,lists):
        u=set(); g2=[c for l,n,cap in lists for c in take(l,n,cap,u)]
        T[g,q['wording']][name]+= base or any(map(hit,g2)); tk[name]+=sum(tok('- '+c) for c in g2)
    T[g,q['wording']]['n']+=1; T[g,q['wording']]['0 without search']+=base; T[g,q['wording']]['1 now, real prompt']+=base or hit(now)
    wp=L['wp'] if ph else []; mp=L['mp'] if ph else []
    v('2 now',[(o['wa'],3,100)]); v('3 short words',[(L['wa'],3,100)]); v('4 short, double lines',[(L['wa'],6,200)]); v('5 short, phrase',[(L['wa'],3,100),(wp,3,100)])
    v('6 dl: now',[(o['wa'],3,100),(L['ma'],2,100)]); v('7 dl: short, double',[(L['wa'],6,200),(L['ma'],4,200)]); v('8 dl: short, phrase',[(L['wa'],3,100),(L['ma'],2,100),(wp,3,100),(mp,2,100)]); v('9 dl: meaning x3',[(L['wa'],3,100),(L['ma'],8,300)])
K=sorted(k for k in next(iter(T.values())) if k!='n'); G=[('new','own'),('new','other'),('old','own'),('old','other')]
print('',*[f'{a}-{b}({T[a,b]["n"]})' for a,b in G],'new total','all','tokens/turn',sep='\t')
for k in K: r=[T[g][k] for g in G]; print(f'{k:24}',*r,sum(r[:2]),sum(r),round(tk[k]/60),sep='\t')

# curve.py
    for n,c in((2,100),(3,150),(4,200),(5,250),(6,300),(8,400),(10,500)): v(f'{n:02} meaning lines',[(L['wa'],3,100),(L['ma'],n,c)])
    for n,c in((2,100),(4,200),(6,300)): v(f'{n:02} + phrase',[(L['wa'],3,100),(L['ma'],n,c),(wp,3,100),(mp,2,100)])
