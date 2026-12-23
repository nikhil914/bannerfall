#!/usr/bin/env python3
"""Prints package, version and SDK levels from an Android App Bundle.

Usage: tools/bundle_info.py app.aab [name=expected ...]
Exits with 1 when a value differs from the expected one. The manifest in a
bundle is a protobuf (XmlNode in aapt2's Resources.proto), read here directly
so that bundletool is not needed.
"""
import sys
import zipfile

WANTED = {
    "manifest": ("package", "versionCode", "versionName"),
    "uses-sdk": ("minSdkVersion", "targetSdkVersion"),
}


def varint(data, pos):
    value = shift = 0
    while True:
        byte = data[pos]
        pos += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if byte < 0x80:
            return value, pos


def fields(data):
    pos = 0
    while pos < len(data):
        key, pos = varint(data, pos)
        kind = key & 7
        if kind == 0:
            value, pos = varint(data, pos)
        else:
            size = {1: 8, 5: 4}.get(kind)
            if size is None:
                size, pos = varint(data, pos)
            value = data[pos:pos + size]
            pos += size
        yield key >> 3, value


def attribute_text(attribute):
    if attribute.get(3):
        return attribute[3].decode()
    # No text form: Item.prim (7) holds the number in int_decimal_value (6).
    primitive = dict(fields(dict(fields(attribute[6]))[7]))
    return str(primitive[6])


def collect(node, found):
    element = dict(fields(node)).get(1)
    if element is None:
        return
    parts = list(fields(element))
    wanted = WANTED.get(next(v for k, v in parts if k == 3).decode(), ())
    for number, value in parts:
        if number == 4:
            attribute = dict(fields(value))
            name = attribute[2].decode()
            if name in wanted:
                found[name] = attribute_text(attribute)
        elif number == 5:
            collect(value, found)


def main():
    with zipfile.ZipFile(sys.argv[1]) as bundle:
        manifest = bundle.read("base/manifest/AndroidManifest.xml")
    found = {}
    collect(manifest, found)
    for name, value in found.items():
        print(f"{name}: {value}")
    failed = False
    for pair in sys.argv[2:]:
        name, expected = pair.split("=", 1)
        if found.get(name) != expected:
            print(f"{name} is {found.get(name)}, expected {expected}", file=sys.stderr)
            failed = True
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
