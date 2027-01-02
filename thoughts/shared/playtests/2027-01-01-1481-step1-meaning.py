import json,re,numpy as np,onnxruntime as ort
S='scratch/'
vo={w:i for i,w in enumerate(open(S+'bge/vocab.txt',encoding='utf8').read().split('\n')) if w}
o=ort.SessionOptions(); o.intra_op_num_threads=4; se=ort.InferenceSession(S+'bge/model.onnx',o)
import unicodedata
def ids(t):
    t=''.join(c for c in unicodedata.normalize('NFD',t.lower()) if unicodedata.category(c)!='Mn'); r=[]
    for w in re.findall(r'[^\W_]+|[^\w\s]|_',t):
        i,sub=0,[]
        while i<len(w):
            for j in range(len(w),i,-1):
                k=('##' if i else '')+w[i:j]
                if k in vo: sub.append(vo[k]); i=j; break
            else: sub=[vo['[UNK]']]; break
        r+=sub
    return r
def emb(T):
    R=[]; idx=sorted(range(len(T)),key=lambda i:len(T[i])); 
    for k in range(0,len(T),32):
        e=[[vo['[CLS]']]+ids(T[i])[:510]+[vo['[SEP]']] for i in idx[k:k+32]]; L=max(map(len,e)); a=np.array([x+[0]*(L-len(x)) for x in e],dtype=np.int64); m=np.array([[1]*len(x)+[0]*(L-len(x)) for x in e],dtype=np.int64)
        f={'input_ids':a,'attention_mask':m,'token_type_ids':a*0}; v=se.run(None,{i.name:f[i.name] for i in se.get_inputs()})[0][:,0]; R+=list(v/np.linalg.norm(v,axis=1,keepdims=True))
    out=np.zeros((len(T),768)); out[idx]=np.array(R); return out
P='Represent this sentence for searching relevant passages: '
q=[dict(x,set=f) for f in('questions','reserve') for x in json.load(open(S+f'blindq/{f}.json'))]
from collections import Counter; C=Counter(); O=[]; top=[]
for a in(1,2):
    d=json.load(open(S+f'n/cand{a}.json')); V=emb(d['c']); print(a,len(d['c']))
    for x in [x for x in q if x['adventure']==a]:
        s=V@emb([P+x['action']])[0]; r=np.argsort(-s)
        hit=lambda l:any(re.search(r'\b'+w,l.lower()) for w in x['answer'])
        rank=next((i+1 for i,j in enumerate(r) if hit(d['c'][j])),0)
        k=(x['set'],x['wording']); C[k+('asked',)]+=1; C[k+('first',)]+=rank==1; C[k+('top3',)]+=0<rank<4; C[k+('top10',)]+=0<rank<11
        top.append((s[r[0]],rank==1)); print(f"{x['set'][0]} {x['wording']:5} rank {rank:3} top {s[r[0]]:.2f} | {x['action'][:70]} => {d['c'][r[0]][:90]}")
    T=[t for t in d['ordinary'] if t]; w=emb([P+t for t in T])@V.T; n=lambda z:re.sub(r'\W+',' ',z).lower()
    for i,t in enumerate(T):
        for j,c in enumerate(d['c']):
            if n(c)[:40] in n(t) or n(t)[:40] in n(c): w[i,j]=-1
    O+=list(w.max(1))
print(*C.items(),sep='\n'); O=np.array(O)
for c in(.47,.55,.6,.65,.7,.75): print(c,'right',sum(h and t>=c for t,h in top),'wrong',sum((not h) and t>=c for t,h in top),'ordinary over',(O>=c).sum(),'of',len(O))
