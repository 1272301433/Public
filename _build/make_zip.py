# -*- coding: utf-8 -*-
"""把 iCalc 工程打包成 zip（包含 .github 隐藏目录），用于上传 GitHub。"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(os.path.dirname(ROOT), "iCalc-iOS工程.zip")

EXCLUDE_DIRS = {"build", "out", "__pycache__", ".git"}
EXCLUDE_FILES = {".DS_Store"}

added = []
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zf:
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in EXCLUDE_DIRS]
        for name in filenames:
            if name in EXCLUDE_FILES or name.endswith(".pyc"):
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, ROOT).replace("\\", "/")
            zf.write(full, rel)
            added.append(rel)

print("生成:", OUT)
print("大小: %.1f KB" % (os.path.getsize(OUT) / 1024.0))
for item in sorted(added):
    print("  ", item)