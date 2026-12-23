import lupa.lua51 as L, zlib, base64, re, time, sys
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","PixelHub_Terrain","")
lua=L.LuaRuntime(unpack_returned_tuples=True,encoding=None)
g=lua.globals()
g[b'pyb64']=lambda s: base64.b64decode(s)
g[b'pyz']=lambda s: zlib.decompress(s)
g[b'pyclock']=lambda: time.perf_counter()*1000
lua.execute(b'''NS={} Enum={CompressionMethod={Zlib=0}} C_EncodingUtil={DecodeBase64=function(s) return pyb64(s) end,DecompressString=function(s) return pyz(s) end}
debugprofilestop=pyclock T={} C_Timer={After=function(d,f) if d==0 then T[#T+1]=f end end} function geterrorhandler() return function(e) print("ERR",e) end end
function InCombatLockdown() return false end wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
strsplit=nil''')
load=lua.eval(b'function(s,n) return assert(loadstring(s,n)) end'); ns=g[b'NS']
def run(p): load(open(R+p,'rb').read(),b'@'+p.encode())(b'PixelHub_Terrain',ns)
lua.execute(b"PixelHub=true C_AddOns={LoadAddOn=function(n) return pyload(n) end}")
def memory(): lua.execute(b"collectgarbage() collectgarbage()"); return lua.eval(b'collectgarbage("count")')/1024
def addon(name):
    global R
    name=name.decode(); R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..",name,""); t=time.time()
    for l in open(R+name+".toc"):
        l=l.strip().replace("\\","/")
        if l.endswith(".lua"): run(l)
    print("%s : charge en %.2f s, memoire %.0f Mo"%(name,time.time()-t,memory()))
g[b'pyload']=addon
addon(b"PixelHub_Terrain")
lua.execute(b'''function try(name,c,ax,ay,bx,by,roads)
 local n,done,maxf=0,false,0 local t0=pyclock()
 PixelHubTerrain.Walk(c,ax,ay,bx,by,roads,function(p,y) done=true if not p then print(name,"ECHEC",y) return end
  local len=0 for i=2,#p do len=len+math.sqrt((p[i].x-p[i-1].x)^2+(p[i].y-p[i-1].y)^2) end
  print(string.format("%-34s %4d points  %5.0f yd de chemin  (ligne droite %5.0f)",name,#p,len,math.sqrt((ax-bx)^2+(ay-by)^2))) end)
 while not done and n<20000 do n=n+1 local q=T T={} for _,f in ipairs(q) do local a=pyclock() f() maxf=math.max(maxf,pyclock()-a) end end
 print(string.format("   %d images, %.0f ms au total, pire image %.1f ms",n,pyclock()-t0,maxf)) end
try("Glas -> Brill, routes",0,1870,1580,2260,280,true)
try("Glas -> Brill, sans routes",0,1870,1580,2260,280,false)
try("Brill -> Hautebrande (Moulin)",0,2260,280,-20,-900,true)
try("Orgrimmar -> Croisee",1,1550,-4420,-440,-2650,true)
print(string.format("memoire %.0f Mo",(function() collectgarbage() collectgarbage() return collectgarbage("count")/1024 end)()))''')
