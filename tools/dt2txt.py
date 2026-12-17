import os,sys,struct
root=sys.argv[1]
def val(b):
    if not b: return ""
    if b.endswith(b"\0") and all(32<=c<127 or c==0 for c in b) and b[0]!=0:
        return '"'+b[:-1].decode().replace("\0",'","')+'"'
    if len(b)%4==0: return "<"+" ".join("0x%x"%x for x in struct.unpack(">%dI"%(len(b)//4),b))+">"
    return "[%s]"%b.hex()
def walk(p,ind=0):
    for f in sorted(os.listdir(p)):
        q=os.path.join(p,f)
        if os.path.isdir(q):
            print("  "*ind+f+" {"); walk(q,ind+1); print("  "*ind+"};")
        else:
            print("  "*ind+f+" = "+val(open(q,"rb").read())+";")
walk(root)
