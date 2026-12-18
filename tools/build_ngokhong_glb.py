"""Tối ưu GLB Tôn Ngộ Không (Tripo + rig Mixamo) cho mobile (Pillow thuần, không cần Blender).

- Giữ nguyên mesh, skin (50 joint `mixamorig:*`) và tên bone -> retarget animation Mixamo được.
- Thu nhỏ 3 texture 4096 -> TEX_SIZE, đổi tên node/material/texture theo chuẩn CHAR_NgoKhong_*.

Dùng: python3 -I tools/build_ngokhong_glb.py "<nguồn.glb>"
Đầu ra: assets/characters/ngo_khong/CHAR_NgoKhong_Model_v01.glb
"""
import io
import json
import os
import struct
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "characters", "ngo_khong")
OUT = os.path.join(OUT_DIR, "CHAR_NgoKhong_Model_v01.glb")
TEX_SIZE = 2048

IMAGE_NAMES = {
    "basecolor": "CHAR_NgoKhong_BaseColor_v01",
    "rm": "CHAR_NgoKhong_RoughMetal_v01",
    "normal": "CHAR_NgoKhong_Normal_v01",
}


def read_glb(path):
    d = open(path, "rb").read()
    magic, ver, _ = struct.unpack("<4sII", d[:12])
    assert magic == b"glTF" and ver == 2, "không phải GLB 2.0"
    off, js, binc = 12, None, None
    while off < len(d):
        clen, ctype = struct.unpack("<I4s", d[off:off + 8])
        body = d[off + 8:off + 8 + clen]
        if ctype == b"JSON":
            js = json.loads(body)
        elif ctype == b"BIN\x00":
            binc = body
        off += 8 + clen
    return js, binc


def pad4(b, fill=b"\x00"):
    return b + fill * (-len(b) % 4)


def resize_image(raw, mime):
    im = Image.open(io.BytesIO(raw))
    im = im.resize((TEX_SIZE, TEX_SIZE), Image.LANCZOS)
    out = io.BytesIO()
    if "jpeg" in mime:
        im.convert("RGB").save(out, "JPEG", quality=90, optimize=True)
    else:
        im.save(out, "PNG", optimize=True)
    return out.getvalue()


def main(src):
    j, binc = read_glb(src)
    views = j["bufferViews"]
    data = [binc[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in views]

    # 1) texture: thu nhỏ + đặt tên
    for im in j["images"]:
        key = next(k for k in IMAGE_NAMES if im["name"].endswith("_" + k + ".jpg") or im["name"].endswith("_" + k + ".png"))
        data[im["bufferView"]] = resize_image(data[im["bufferView"]], im["mimeType"])
        im["name"] = IMAGE_NAMES[key]

    # 2) đặt tên node/material/mesh (KHÔNG đổi tên bone)
    for n in j["nodes"]:
        if n.get("name", "").startswith("tripo_node_"):
            n["name"] = "NgoKhong_Body"
        elif n.get("name") == "node_0":
            n["name"] = "NgoKhong"
    for m in j["materials"]:
        m["name"] = "MAT_NgoKhong_v01"
    for m in j["meshes"]:
        m["name"] = "MESH_NgoKhong_Body"

    # 3) ghép lại BIN (căn 4 byte), cập nhật bufferView
    out_bin, cur = bytearray(), 0
    for v, b in zip(views, data):
        v["byteOffset"] = cur
        v["byteLength"] = len(b)
        out_bin += pad4(b)
        cur = len(out_bin)
    j["buffers"][0]["byteLength"] = len(out_bin)
    j["asset"]["generator"] = "Tripo -> build_ngokhong_glb.py"

    jb = pad4(json.dumps(j, separators=(",", ":")).encode(), b" ")
    total = 12 + 8 + len(jb) + 8 + len(out_bin)
    os.makedirs(OUT_DIR, exist_ok=True)
    with open(OUT, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(jb), b"JSON") + jb)
        f.write(struct.pack("<I4s", len(out_bin), b"BIN\x00") + bytes(out_bin))
    print(f"OK {OUT} ({total / 1e6:.2f} MB, texture {TEX_SIZE}px)")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
