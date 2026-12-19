import pathlib, re
t = pathlib.Path("lib/main.dart").read_text(encoding="utf-8")
lineas = t.splitlines()
for i, l in enumerate(lineas):
    if "mostrarTemasUvida" in l or "temaUvidaNotifier" in l or "class " in l or "navKey" in l:
        print(f"{i+1}: {l[:140]}")
print("TOTAL LINEAS:", len(lineas))