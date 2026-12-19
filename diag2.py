import pathlib
lineas = pathlib.Path("lib/main.dart").read_text(encoding="utf-8").splitlines()
for i in range(315, 352):
    print(f"{i+1}: {lineas[i]}")