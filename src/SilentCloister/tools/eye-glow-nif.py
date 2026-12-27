# eye-glow-nif.py : writes Meshes/MasterTomes/TSC_MadEyesFemale.nif and TSC_MadEyesMale.nif, a red light in each eye (20-mad-eyes.ps1 plays it).
# Our own mesh, four small quads; it uses only the game's round glow texture. SureAI's possessed eyes glow by their mesh,
# which SetEyeTexture does not bring along, and a vision tints the picture blue: the texture alone could not be seen (2026-12-26).
# Format: Skyrim SE NIF 20.2.0.7, user 12, stream 100, laid out as in Bethesda's FXDraugrFemaleEyes.nif.
import struct,math,pathlib
# The irises relative to NPC Head [Head]: x, z, and the distance in front at which the halo and the core stand, about 0.55 off
# the eye. Measured on SureAI's PosessedEyes meshes; the cook's own face (0450AC) is within 0.1 of the male one.
HEADS={'Female':(2.31,3.17,9.0,9.05),'Male':(2.22,3.71,9.3,9.35)}
LAYERS=[(1.9,(1.0,.03,.02,.55),1.6),(.62,(1.0,.22,.12,1.0),3.0)]     # half size, colour, strength
f=lambda *v:struct.pack('<%df'%len(v),*v); u=lambda *v:struct.pack('<%dI'%len(v),*[x&0xffffffff for x in v])
XF=f(0,0,0, 1,0,0, 0,1,0, 0,0,1, 1)
def av(name,extra=()): return u(name,len(extra),*extra)+u(-1)+u(0xE)+XF+u(-1)
def node(name,extra,kids): return av(name,extra)+u(len(kids),*kids)+u(0)
def half(x): return struct.pack('<e',x)
def quads(name,r,y,shader,alpha):
    v=b''; t=b''
    for i,s in enumerate((-1,1)):
        for dx,dz,a,b in((-1,-1,0,1),(1,-1,1,1),(1,1,1,0),(-1,1,0,0)):
            v+=f(s*X+dx*r,y,Z+dz*r,1.0)+half(a)+half(b)+bytes((127,255,127,127))+bytes((255,127,127,127))+bytes((255,)*4)
        t+=struct.pack('<6H',*[4*i+k for k in(0,1,2,0,2,3)])
    data=v+t
    return av(name)+f(0,y,Z,math.hypot(X+r,r))+u(-1,shader,alpha)+struct.pack('<Q',DESC)+struct.pack('<HHI',4,8,len(data))+data+u(0)
DESC=struct.unpack('<Q',bytes.fromhex('08046507 00b00300'.replace(' ','')))[0]     # position, uv, normal, tangent, colour; 32 bytes a vertex
def ss(s): return u(len(s))+s.encode()
def effect(colour,k): return u(-1,0,-1)+u(0x80000008,0x30)+f(0,0,1,1)+ss('textures\\effects\\FXGlowSpotLinearAlpha.dds')+bytes((3,255,0,0))+f(1,0,1,0)+f(*colour)+f(k,100)+u(0)
alpha=u(-1,0,-1)+struct.pack('<HB',0x100D,128)           # additive
for sex,(X,Z,*ys) in HEADS.items():
    S=['TSC_MadEyes%s.nif'%sex,'BSX','AttachT','MadEyes','MadEyesHalo','MadEyesCore']
    B=[('BSFadeNode',node(0,(1,2),(3,))),('BSXFlags',u(1,1)),('NiStringsExtraData',u(2,1)+ss('NamedNode&NPC Head [Head]')),('NiNode',node(3,(),(4,7)))]
    for i,((r,c,k),y) in enumerate(zip(LAYERS,ys)):
        n=4+3*i; B+=[('BSTriShape',quads(4+i,r,y,n+1,n+2)),('BSEffectShaderProperty',effect(c,k)),('NiAlphaProperty',alpha)]
    T=list(dict.fromkeys(t for t,_ in B)); es=lambda s:bytes((len(s)+1,))+s+b'\0'
    h=b'Gamebryo File Format, Version 20.2.0.7\n'+struct.pack('<IBII',0x14020007,1,12,len(B))+u(100)+es(b'Master Tomes')+es(b'')+es(b'')
    h+=struct.pack('<H',len(T))+b''.join(ss(t) for t in T)+struct.pack('<%dH'%len(B),*[T.index(t) for t,_ in B])+u(*[len(d) for _,d in B])
    h+=u(len(S),max(map(len,S)))+b''.join(ss(s) for s in S)+u(0)
    out=pathlib.Path(__file__).resolve().parents[1]/('Meshes/MasterTomes/TSC_MadEyes%s.nif'%sex); out.parent.mkdir(parents=True,exist_ok=True)
    out.write_bytes(h+b''.join(d for _,d in B)+u(1,0)); print(out,out.stat().st_size,'bytes')
