# The options' module list (Options.lua MODULES) against the modules themselves: every module in the .toc has a
# row (until 2.9.0 seven had none: the list was a fixed one, not kept up), with the same needs its
# MasterOptions_Module line declares (its row is greyed while one isn't loaded), and an explanation (PATCH_TIP).
import os, re, sys

options = sys.argv[1]
root = os.path.dirname(options)
src = open(options, encoding="utf-8").read()
toc = open(os.path.join(root, "MasterOptions.toc"), encoding="utf-8").read()

def names(text):
    return re.findall(r'"([^"]+)"', text)

listed, tips = {}, set()
block = src[src.index("local MODULES = {"):src.index("local NICE = {")]
for m in re.finditer(r'\{\s*"([A-Za-z_]+)",\s*"[^"]*",\s*\{([^}]*)\}(,\s*since = \d+,\s*tip = ")?', block):
    listed[m.group(1)] = names(m.group(2))
    if m.group(3): tips.add(m.group(1))

# (Modules\<theme>\<module>.lua)
in_toc_paths = re.findall(r'^Modules\\((?:[A-Za-z]+\\)?[A-Za-z_]+)\.lua\s*$', toc, re.M)
in_toc = [p.split("\\")[-1] for p in in_toc_paths]
declared = {}
for path in in_toc_paths:
    text = open(os.path.join(root, "Modules", *path.split("\\")) + ".lua", encoding="utf-8").read()
    m = re.search(r'MasterOptions_Module\("([^"]+)",\s*\{([^}]*)\}', text)
    declared[m.group(1)] = names(m.group(2))

files = sorted(f[:-4] for _, _, fs in os.walk(os.path.join(root, "Modules")) for f in fs if f.endswith(".lua"))
# every addon a module needs loads before Master Options (an optional dependency): its modules start at Master
# Options' own load, and an addon that loads after it is "not loaded" then - the module never runs (Spoken_Bosses,
# 2.12-2.14: its story module never started)
optional = set(a.strip() for a in re.search(r'^## OptionalDeps:(.*)$', toc, re.M).group(1).split(","))
not_first = sorted(set(a for needs in declared.values() for a in needs) - optional)
res = {
    "every module file is in the .toc": sorted(in_toc) == files,
    "every module has a row in the options": set(declared) <= set(listed),
    "no row for a module that doesn't exist": set(listed) <= set(declared),
    "each row's needs are the ones its module declares": all(listed.get(k) == v for k, v in declared.items()),
    "each module has its since and an explanation (tip)": set(declared) <= tips,
    "every addon a module needs is an optional dependency (loads first)": not not_first,
}
if not_first: print("  not in OptionalDeps:", ", ".join(not_first))
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
missing = sorted(set(declared) - set(listed))
if missing: print("  without a row:", ", ".join(missing))
wrong = sorted(k for k, v in declared.items() if k in listed and listed[k] != v)
if wrong: print("  needs differ:", ", ".join(wrong))
untipped = sorted(set(declared) - tips)
if untipped: print("  no explanation:", ", ".join(untipped))
print("ERRORS:", sum(1 for v in res.values() if not v))
