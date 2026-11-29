import os, sys, glob
from lupa import LuaRuntime
lua = LuaRuntime()
chk = lua.eval("function(s, n) local f, e = load(s, '=' .. n); return e or 'OK' end")
# (Modules\: its theme folders too; the core folder: its own files only)
deep = os.path.basename(os.path.normpath(sys.argv[1])) == "Modules"
for p in sorted(glob.glob(sys.argv[1] + ("/**/*.lua" if deep else "/*.lua"), recursive=deep)):
    print(os.path.basename(p), chk(open(p, encoding="utf-8").read(), p))
