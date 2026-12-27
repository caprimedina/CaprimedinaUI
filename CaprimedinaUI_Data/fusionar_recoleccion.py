#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Fusionador de base de datos de recoleccion para CaprimedinaUI_Data (WoW 3.3.5a).
Vive directamente dentro de la carpeta CaprimedinaUI_Data/ para compartir un solo addon.

Caracteristicas:
  - Separa estrictamente los datos por servidor/reino (NaerZone/Thalassa, Aura, etc.).
  - Separa estrictamente por profesion (MINING, HERB, FISH).
  - Elimina duplicados cercanos con la misma tolerancia que recolectar.lua.
  - Detecta automaticamente WTF\\Account si esta instalado en Interface\\AddOns\\CaprimedinaUI_Data\\.
  - Tambien acepta archivos SavedVariables sueltos arrastrados o pasados por argumento.

Uso rapido:
  python fusionar_recoleccion.py
  python fusionar_recoleccion.py "C:\\WoW\\WTF\\Account"
  python fusionar_recoleccion.py amigo1\\CaprimedinaUI_Data.lua amigo2\\CaprimedinaUI_Data.lua
"""

import argparse
import datetime
import math
import os
import sys

DEFAULT_ZONE_W = 3200.0
ASPECT_Y = 2.0 / 3.0
RESPAWN_MIN_SEC = 60
RESPAWN_MAX_SEC = 7200

DEFAULT_ICONS = {
    "MINING": r"Interface\Icons\INV_Ore_Iron_01",
    "HERB": r"Interface\Icons\INV_Misc_Herb_07",
    "FISH": r"Interface\Icons\INV_Misc_Fish_02",
}

DEFAULT_LABELS = {
    "MINING": "Minería",
    "HERB": "Herboristería",
    "FISH": "Pesca",
}


# ---------------- Parser Lua ligero (sin dependencias externas) ----------------

class LuaParser:
    def __init__(self, text):
        self.text = text
        self.n = len(text)
        self.pos = 0

    def skip_ws_and_comments(self):
        t = self.text
        n = self.n
        while self.pos < n:
            ch = t[self.pos]
            if ch in " \t\r\n\ufeff":
                self.pos += 1
            elif ch == "-" and self.pos + 1 < n and t[self.pos + 1] == "-":
                self.pos += 2
                if self.pos < n and t[self.pos] == "[":
                    eq = self._match_long_bracket()
                    if eq is not None:
                        self._read_long_bracket(eq)
                        continue
                while self.pos < n and t[self.pos] != "\n":
                    self.pos += 1
            else:
                break

    def _match_long_bracket(self):
        t = self.text
        if self.pos >= self.n or t[self.pos] != "[":
            return None
        p = self.pos + 1
        while p < self.n and t[p] == "=":
            p += 1
        if p < self.n and t[p] == "[":
            return p - self.pos - 1
        return None

    def _read_long_bracket(self, eq):
        close = "]" + ("=" * eq) + "]"
        self.pos += eq + 2
        idx = self.text.find(close, self.pos)
        if idx == -1:
            val = self.text[self.pos:]
            self.pos = self.n
            return val
        val = self.text[self.pos:idx]
        self.pos = idx + len(close)
        if val.startswith("\r\n"):
            val = val[2:]
        elif val.startswith("\n"):
            val = val[1:]
        return val

    def parse_string(self):
        t = self.text
        quote = t[self.pos]
        self.pos += 1
        out = []
        while self.pos < self.n:
            ch = t[self.pos]
            self.pos += 1
            if ch == quote:
                return "".join(out)
            if ch == "\\":
                if self.pos >= self.n:
                    break
                nxt = t[self.pos]
                self.pos += 1
                if nxt == "n":
                    out.append("\n")
                elif nxt == "r":
                    out.append("\r")
                elif nxt == "t":
                    out.append("\t")
                elif nxt == "\\":
                    out.append("\\")
                elif nxt == '"':
                    out.append('"')
                elif nxt == "'":
                    out.append("'")
                elif nxt.isdigit():
                    digits = nxt
                    for _ in range(2):
                        if self.pos < self.n and t[self.pos].isdigit():
                            digits += t[self.pos]
                            self.pos += 1
                        else:
                            break
                    out.append(chr(int(digits)))
                elif nxt in "\r\n":
                    if nxt == "\r" and self.pos < self.n and t[self.pos] == "\n":
                        self.pos += 1
                    out.append("\n")
                else:
                    out.append(nxt)
            else:
                out.append(ch)
        return "".join(out)

    def parse_number(self):
        start = self.pos
        t = self.text
        if t[self.pos] in "+-":
            self.pos += 1
        while self.pos < self.n and t[self.pos].isdigit():
            self.pos += 1
        if self.pos < self.n and t[self.pos] == ".":
            self.pos += 1
            while self.pos < self.n and t[self.pos].isdigit():
                self.pos += 1
        if self.pos < self.n and t[self.pos] in "eE":
            self.pos += 1
            if self.pos < self.n and t[self.pos] in "+-":
                self.pos += 1
            while self.pos < self.n and t[self.pos].isdigit():
                self.pos += 1
        raw = t[start:self.pos]
        if "." in raw or "e" in raw or "E" in raw:
            return float(raw)
        return int(raw)

    def parse_ident(self):
        start = self.pos
        t = self.text
        while self.pos < self.n and (t[self.pos].isalnum() or t[self.pos] == "_"):
            self.pos += 1
        return t[start:self.pos]

    def parse_value(self):
        self.skip_ws_and_comments()
        if self.pos >= self.n:
            return None
        ch = self.text[self.pos]
        if ch == "{":
            return self.parse_table()
        if ch in ('"', "'"):
            return self.parse_string()
        if ch == "[":
            eq = self._match_long_bracket()
            if eq is not None:
                return self._read_long_bracket(eq)
        if ch.isdigit() or (ch in "+-" and self.pos + 1 < self.n and (self.text[self.pos + 1].isdigit() or self.text[self.pos + 1] == ".")):
            return self.parse_number()
        ident = self.parse_ident()
        if ident == "true":
            return True
        if ident == "false":
            return False
        if ident == "nil":
            return None
        raise ValueError(f"Token Lua inesperado '{ident or ch}' en pos {self.pos}")

    def parse_table(self):
        self.pos += 1  # consume '{'
        d = {}
        arr_idx = 1
        is_array = True
        while True:
            self.skip_ws_and_comments()
            if self.pos >= self.n:
                raise ValueError("Tabla Lua sin cerrar")
            ch = self.text[self.pos]
            if ch == "}":
                self.pos += 1
                break
            if ch in ",;":
                self.pos += 1
                continue

            saved = self.pos
            key = None
            has_key = False

            if ch == "[":
                eq = self._match_long_bracket()
                if eq is None:
                    self.pos += 1
                    key = self.parse_value()
                    self.skip_ws_and_comments()
                    if self.pos < self.n and self.text[self.pos] == "]":
                        self.pos += 1
                    self.skip_ws_and_comments()
                    if self.pos < self.n and self.text[self.pos] == "=":
                        self.pos += 1
                        has_key = True
                    else:
                        self.pos = saved
            elif ch.isalpha() or ch == "_":
                ident = self.parse_ident()
                self.skip_ws_and_comments()
                if self.pos < self.n and self.text[self.pos] == "=" and (self.pos + 1 >= self.n or self.text[self.pos + 1] != "="):
                    self.pos += 1
                    key = ident
                    has_key = True
                else:
                    self.pos = saved

            val = self.parse_value()
            if has_key:
                is_array = False
                if val is not None:
                    d[key] = val
            else:
                if val is not None:
                    d[arr_idx] = val
                arr_idx += 1

            self.skip_ws_and_comments()
            if self.pos < self.n and self.text[self.pos] in ",;":
                self.pos += 1

        if is_array and len(d) == arr_idx - 1:
            return [d[i] for i in range(1, arr_idx)]
        return d

    def parse_assignments(self):
        result = {}
        while True:
            self.skip_ws_and_comments()
            if self.pos >= self.n:
                break
            ch = self.text[self.pos]
            if ch.isalpha() or ch == "_":
                name = self.parse_ident()
                self.skip_ws_and_comments()
                if self.pos < self.n and self.text[self.pos] == "=":
                    self.pos += 1
                    result[name] = self.parse_value()
                    continue
            self.pos += 1
        return result


def parse_lua_file(path):
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        text = f.read()
    return LuaParser(text).parse_assignments()


# ---------------- Logica de fusion por servidor y profesion ----------------

def normalize_realm_key(name):
    if not name or not isinstance(name, str):
        return "global"
    cleaned = " ".join(name.strip().split()).lower()
    return cleaned if cleaned else "global"


def round_coord(v):
    return math.floor((float(v or 0.0)) * 10000.0 + 0.5) / 10000.0


def is_pool_name(txt):
    if not txt or not isinstance(txt, str):
        return False
    low = txt.lower()
    return any(k in low for k in (
        "banco ", "cardumen", "restos", "manantial",
        "school", "pool", "wreckage", "swarm",
    ))


def is_unwanted_icon(tipo, icon_path):
    if not icon_path or not isinstance(icon_path, str):
        return False
    low = icon_path.lower()
    return tipo == "MINING" and "inv_stone" in low


def normalize_node_key(tipo, name):
    if not tipo or not name or not isinstance(name, str):
        return None
    s = name.lower().strip()
    if tipo == "MINING":
        for old, new in (
            ("filón de ", ""), ("filon de ", ""),
            ("depósito de ", ""), ("deposito de ", ""),
            ("veta de ", ""), ("vete de ", ""),
            ("mena de ", ""),
            (" enriquecido", ""), (" enriquecida", ""),
            (" pequeño", ""), (" pequeña", ""),
            (" rico", ""), (" rica", ""),
            (" puro", ""),
        ):
            s = s.replace(old, new)
        for prefix in ("rich ", "small "):
            if s.startswith(prefix):
                s = s[len(prefix):]
        for suffix in (" vein", " deposit", " ore"):
            if s.endswith(suffix):
                s = s[:-len(suffix)]
        s = s.strip()
    return f"{tipo}:{s}"


def as_items_list(table_or_list):
    if isinstance(table_or_list, list):
        return table_or_list
    if isinstance(table_or_list, dict):
        return [v for _, v in sorted(table_or_list.items(), key=lambda kv: str(kv[0]))]
    return []


class RealmBucket:
    def __init__(self, key, label=None):
        self.key = key
        self.label = label or key
        self.nodes = {}          # zone_key -> list[dict]
        self.zone_scale = {}     # zone_key -> {"w": int, "n": int}
        self.icon_cache = {}     # norm_key -> str
        self.respawn_stats = {}  # norm_key -> {"min": int, "n": int}

    def get_zone_w(self, zone_key):
        sc = self.zone_scale.get(zone_key)
        if isinstance(sc, dict):
            w = sc.get("w")
            if isinstance(w, (int, float)) and 200 < w < 40000:
                return float(w)
        return DEFAULT_ZONE_W

    def get_merge_thresh_sq(self, zone_key):
        w = self.get_zone_w(zone_key)
        thresh = max(0.0012, min(0.010, 6.0 / w))
        return thresh * thresh

    def merge_respawn_stats(self, rs_table):
        if not isinstance(rs_table, dict):
            return
        for k, st in rs_table.items():
            if not isinstance(k, str) or not isinstance(st, dict):
                continue
            rt = st.get("min")
            n = st.get("n", 1)
            if not isinstance(rt, (int, float)) or not (RESPAWN_MIN_SEC <= rt <= RESPAWN_MAX_SEC):
                continue
            n = int(n) if isinstance(n, (int, float)) and n >= 1 else 1
            cur = self.respawn_stats.get(k)
            if cur is None:
                self.respawn_stats[k] = {"min": int(round(rt)), "n": n}
            else:
                if rt < cur["min"]:
                    cur["min"] = int(round(rt))
                if n > cur["n"]:
                    cur["n"] = n

    def _record_respawn_stat(self, norm_key, rt, rn=1):
        if not norm_key or not isinstance(rt, (int, float)):
            return
        if not (RESPAWN_MIN_SEC <= rt <= RESPAWN_MAX_SEC):
            return
        n = int(rn) if isinstance(rn, (int, float)) and rn >= 1 else 1
        cur = self.respawn_stats.get(norm_key)
        if cur is None:
            self.respawn_stats[norm_key] = {"min": int(round(rt)), "n": n}
        else:
            if rt < cur["min"]:
                cur["min"] = int(round(rt))
            if n > cur["n"]:
                cur["n"] = n

    def merge_zone_scale(self, zs_table):
        if not isinstance(zs_table, dict):
            return
        for zk, sc in zs_table.items():
            if not isinstance(sc, dict):
                continue
            w = sc.get("w")
            n = sc.get("n", 1)
            if not isinstance(w, (int, float)) or not (200 < w < 40000):
                continue
            n = int(n) if isinstance(n, (int, float)) else 1
            cur = self.zone_scale.get(zk)
            if cur is None or n > cur.get("n", 0):
                self.zone_scale[zk] = {"w": int(round(w)), "n": n}

    def merge_icon_cache(self, ic_table):
        if not isinstance(ic_table, dict):
            return
        for k, v in ic_table.items():
            if not isinstance(k, str) or not isinstance(v, str) or not v:
                continue
            tipo = k.split(":", 1)[0] if ":" in k else ""
            if is_unwanted_icon(tipo, v):
                continue
            if k not in self.icon_cache:
                self.icon_cache[k] = v

    def merge_node(self, zone_key, node):
        """Retorna ('added' | 'updated' | 'skipped')."""
        if not isinstance(node, dict):
            return "skipped"
        tipo = node.get("t")
        if tipo not in DEFAULT_ICONS:
            return "skipped"
        x = node.get("x")
        y = node.get("y")
        if not isinstance(x, (int, float)) or not isinstance(y, (int, float)):
            return "skipped"
        if x <= 0 or y <= 0 or x > 1 or y > 1:
            return "skipped"

        rx = round_coord(x)
        ry = round_coord(y)
        nombre = node.get("n")
        clean_name = nombre.strip() if isinstance(nombre, str) and nombre.strip() else DEFAULT_LABELS[tipo]
        icono = node.get("i")
        norm_key = normalize_node_key(tipo, clean_name)

        if isinstance(icono, str) and icono and not is_unwanted_icon(tipo, icono) and icono != DEFAULT_ICONS[tipo]:
            if norm_key:
                self.icon_cache[norm_key] = icono
        elif (not icono or is_unwanted_icon(tipo, icono)) and norm_key in self.icon_cache:
            icono = self.icon_cache[norm_key]

        clean_icon = (
            icono if isinstance(icono, str) and icono and not is_unwanted_icon(tipo, icono)
            else DEFAULT_ICONS[tipo]
        )
        raw_c = node.get("c", 1)
        count = int(raw_c) if isinstance(raw_c, (int, float)) and raw_c >= 1 else 1
        raw_rt = node.get("rt")
        rt_val = int(round(raw_rt)) if isinstance(raw_rt, (int, float)) and RESPAWN_MIN_SEC <= raw_rt <= RESPAWN_MAX_SEC else None
        raw_rn = node.get("rn")
        rn_val = int(raw_rn) if isinstance(raw_rn, (int, float)) and raw_rn >= 1 else None

        lista = self.nodes.setdefault(zone_key, [])
        thresh_sq = self.get_merge_thresh_sq(zone_key)

        for ex in lista:
            if ex["t"] != tipo:
                continue
            dx = ex["x"] - rx
            dy = (ex["y"] - ry) * ASPECT_Y
            dist_sq = dx * dx + dy * dy
            if dist_sq <= thresh_sq:
                ex_norm = normalize_node_key(tipo, ex["n"])
                is_gen_ex = (not ex["n"] or ex["n"] == DEFAULT_LABELS[tipo])
                is_gen_new = (not clean_name or clean_name == DEFAULT_LABELS[tipo])
                if tipo == "FISH":
                    same_resource = (ex["n"] == clean_name or is_pool_name(clean_name) or dist_sq <= (thresh_sq * 0.65))
                else:
                    same_resource = (is_gen_ex or is_gen_new or ex_norm == norm_key)

                if same_resource:
                    changed = False
                    if count > ex["c"]:
                        ex["c"] = count
                    if is_pool_name(clean_name) and not is_pool_name(ex["n"]):
                        ex["n"] = clean_name
                        changed = True
                    elif (not ex["n"] or ex["n"] == DEFAULT_LABELS[tipo]) and clean_name:
                        ex["n"] = clean_name
                        changed = True
                    if clean_icon != DEFAULT_ICONS[tipo] and (ex["i"] == DEFAULT_ICONS[tipo] or is_unwanted_icon(tipo, ex["i"])):
                        ex["i"] = clean_icon
                        changed = True
                    elif is_unwanted_icon(tipo, ex["i"]):
                        ex["i"] = clean_icon
                        changed = True
                    if rt_val is not None:
                        if ex.get("rt") is None or rt_val < ex["rt"]:
                            ex["rt"] = rt_val
                            changed = True
                        self._record_respawn_stat(normalize_node_key(tipo, ex["n"]) or norm_key, rt_val, rn_val or 1)
                    if rn_val is not None and rn_val > (ex.get("rn") or 0):
                        ex["rn"] = rn_val
                        changed = True
                    return "updated" if changed else "skipped"

        entry = {
            "x": rx,
            "y": ry,
            "t": tipo,
            "n": clean_name,
            "i": clean_icon,
            "c": count,
        }
        if rt_val is not None:
            entry["rt"] = rt_val
            self._record_respawn_stat(norm_key, rt_val, rn_val or 1)
        if rn_val is not None:
            entry["rn"] = rn_val
        lista.append(entry)
        return "added"

    def total_nodes(self):
        return sum(len(v) for v in self.nodes.values())


class MultiRealmMerger:
    def __init__(self):
        self.realms = {}  # realm_key -> RealmBucket
        self.added = 0
        self.updated = 0

    def get_bucket(self, realm_key, label=None):
        rk = normalize_realm_key(realm_key)
        b = self.realms.get(rk)
        if b is None:
            b = RealmBucket(rk, label or realm_key or rk)
            self.realms[rk] = b
        elif label and b.label == b.key:
            b.label = label
        return b

    def merge_store_into_realm(self, realm_key, store, label=None, track_stats=True):
        if not isinstance(store, dict):
            return 0
        bucket = self.get_bucket(realm_key, label or store.get("label"))
        bucket.merge_zone_scale(store.get("zoneScale"))
        bucket.merge_icon_cache(store.get("iconCache"))
        bucket.merge_respawn_stats(store.get("respawnStats"))
        added_here = 0
        nodes_tbl = store.get("nodes")
        if isinstance(nodes_tbl, dict):
            for zk, raw_list in nodes_tbl.items():
                for node in as_items_list(raw_list):
                    res = bucket.merge_node(zk, node)
                    if res == "added":
                        added_here += 1
                        if track_stats:
                            self.added += 1
                    elif res == "updated" and track_stats:
                        self.updated += 1
        return added_here

    def merge_multi_realm(self, root_tbl, track_stats=True):
        if not isinstance(root_tbl, dict):
            return 0
        total_added = 0
        realms_tbl = root_tbl.get("realms")
        if isinstance(realms_tbl, dict):
            for rk, rstore in realms_tbl.items():
                if isinstance(rstore, dict):
                    total_added += self.merge_store_into_realm(rk, rstore, rstore.get("label") or str(rk), track_stats=track_stats)
        return total_added

    def total_nodes(self):
        return sum(b.total_nodes() for b in self.realms.values())

    def total_nonempty_realms(self):
        return sum(1 for b in self.realms.values() if b.total_nodes() > 0)


# ---------------- Serializacion a Lua limpio ----------------

def lua_str(s):
    return (
        '"'
        + s.replace("\\", "\\\\")
           .replace('"', '\\"')
           .replace("\r", "\\r")
           .replace("\n", "\\n")
        + '"'
    )


def lua_zone_key(k):
    if isinstance(k, int):
        return f"[{k}]"
    return f"[{lua_str(str(k))}]"


def zone_sort_key(k):
    return (0, k) if isinstance(k, int) else (1, str(k))


def write_nodes_lua(path, merger, version):
    today = datetime.date.today().isoformat()
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    lines = [
        "-- Base de datos compartida de recoleccion para CaprimedinaUI (separada por servidor).",
        "-- Generado/actualizado por fusionar_recoleccion.py (dentro de esta misma carpeta).",
        "-- NO editar manualmente mientras WoW esta abierto.",
        "",
        "CaprimedinaUI_Data = {",
        f"    version = {version},",
        f"    updatedAt = {lua_str(today)},",
        "    realms = {",
    ]

    for rk in sorted(merger.realms.keys()):
        b = merger.realms[rk]
        if b.total_nodes() == 0 and not b.zone_scale and not b.icon_cache:
            continue
        lines.append(f"        [{lua_str(rk)}] = {{")
        lines.append(f"            label = {lua_str(b.label)},")
        lines.append("            zoneScale = {")
        for zk in sorted(b.zone_scale.keys(), key=zone_sort_key):
            sc = b.zone_scale[zk]
            lines.append(f"                {lua_zone_key(zk)} = {{ w = {sc['w']}, n = {sc['n']} }},")
        lines.append("            },")
        lines.append("            iconCache = {")
        for k in sorted(b.icon_cache.keys()):
            lines.append(f"                [{lua_str(k)}] = {lua_str(b.icon_cache[k])},")
        lines.append("            },")
        lines.append("            respawnStats = {")
        for k in sorted(b.respawn_stats.keys()):
            st = b.respawn_stats[k]
            lines.append(f"                [{lua_str(k)}] = {{ min = {st['min']}, n = {st['n']} }},")
        lines.append("            },")
        lines.append("            nodes = {")
        for zk in sorted(b.nodes.keys(), key=zone_sort_key):
            lista = b.nodes[zk]
            if not lista:
                continue
            lista_sorted = sorted(lista, key=lambda n: (n["t"], n["x"], n["y"]))
            lines.append(f"                {lua_zone_key(zk)} = {{")
            for n in lista_sorted:
                extra = ""
                if n.get("rt") is not None:
                    extra += f", rt = {n['rt']}"
                if n.get("rn") is not None:
                    extra += f", rn = {n['rn']}"
                lines.append(
                    f"                    {{ x = {n['x']:.4f}, y = {n['y']:.4f}, t = {lua_str(n['t'])}, "
                    f"n = {lua_str(n['n'])}, i = {lua_str(n['i'])}, c = {n['c']}{extra} }},"
                )
            lines.append("                },")
        lines.append("            },")
        lines.append("        },")

    lines.append("    },")
    lines.append("}")
    lines.append("")

    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


# ---------------- Descubrimiento automatico de archivos ----------------

def infer_realm_from_account_dir(sv_file_path):
    """Si un archivo SavedVariables es plano (sin tabla realms), intenta deducir el reino."""
    sv_dir = os.path.dirname(os.path.abspath(sv_file_path))
    if os.path.basename(sv_dir).lower() != "savedvariables":
        return None
    acc_dir = os.path.dirname(sv_dir)
    if not os.path.isdir(acc_dir):
        return None
    skip = {"savedvariables"}
    candidates = [
        name for name in os.listdir(acc_dir)
        if name.lower() not in skip and os.path.isdir(os.path.join(acc_dir, name))
    ]
    if len(candidates) == 1:
        return candidates[0]
    return None


def auto_find_wtf_account(script_dir):
    """Si el addon esta en <WoW>/Interface/AddOns/CaprimedinaUI_Data, localiza <WoW>/WTF/Account."""
    addons_dir = os.path.dirname(script_dir)
    iface_dir = os.path.dirname(addons_dir)
    wow_dir = os.path.dirname(iface_dir)
    candidate = os.path.join(wow_dir, "WTF", "Account")
    if os.path.isdir(candidate):
        return candidate
    return None


def discover_saved_vars(paths):
    found = []
    seen = set()
    for p in paths:
        p = os.path.abspath(p.strip('"'))
        if os.path.isfile(p):
            if p.lower() not in seen:
                seen.add(p.lower())
                found.append(p)
        elif os.path.isdir(p):
            for root, _, files in os.walk(p):
                for fn in files:
                    low = fn.lower()
                    if low in ("caprimedinaui_data.lua", "caprimedinaui.lua"):
                        full = os.path.join(root, fn)
                        if full.lower() not in seen:
                            seen.add(full.lower())
                            found.append(full)
        else:
            print(f"[AVISO] No existe: {p}")
    return found


def has_flat_nodes(tbl):
    return isinstance(tbl, dict) and isinstance(tbl.get("nodes"), dict) and len(tbl["nodes"]) > 0


def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    default_out = os.path.join(script_dir, "nodes.lua")

    ap = argparse.ArgumentParser(
        description="Fusiona SavedVariables de recoleccion por servidor en CaprimedinaUI_Data/nodes.lua"
    )
    ap.add_argument("inputs", nargs="*", help="Archivos CaprimedinaUI_Data.lua / CaprimedinaUI.lua o carpetas WTF\\Account")
    ap.add_argument("--out", default=default_out, help="Ruta de salida para nodes.lua")
    ap.add_argument("--realm", default=None, help="Nombre del servidor para archivos antiguos sin tabla 'realms' (ej. NaerZone, Thalassa, Aura)")
    ap.add_argument("--bump", action="store_true", help="Subir la version aunque no haya cambios")
    ap.add_argument("--no-bump", action="store_true", help="No subir la version automaticamente")
    args = ap.parse_args()

    inputs = list(args.inputs)
    if not inputs:
        auto_wtf = auto_find_wtf_account(script_dir)
        if auto_wtf:
            print(f"[AUTO] Detectada carpeta del juego: {auto_wtf}")
            inputs.append(auto_wtf)
        else:
            print("No se detecto automaticamente WTF\\Account (este addon no parece estar dentro de Interface\\AddOns\\).")
            print("Uso:")
            print("  python fusionar_recoleccion.py <archivo_o_carpeta_WTF> [--realm NombreServidor]")
            sys.exit(1)

    merger = MultiRealmMerger()
    current_version = 0

    if os.path.isfile(args.out):
        try:
            existing = parse_lua_file(args.out)
            seed = existing.get("CaprimedinaUI_Data")
            if isinstance(seed, dict):
                v = seed.get("version", 0)
                if isinstance(v, (int, float)):
                    current_version = int(v)
                if isinstance(seed.get("realms"), dict):
                    merger.merge_multi_realm(seed, track_stats=False)
                elif has_flat_nodes(seed):
                    rk = args.realm or "global"
                    merger.merge_store_into_realm(rk, seed, rk, track_stats=False)
                print(f"[BASE] {args.out} (v{current_version}, {merger.total_nodes()} nodos en {merger.total_nonempty_realms()} servidor(es))")
        except Exception as exc:
            print(f"[AVISO] No se pudo leer base actual {args.out}: {exc}")

    sv_files = discover_saved_vars(inputs)
    if not sv_files:
        print("[ERROR] No se encontraron archivos CaprimedinaUI_Data.lua ni CaprimedinaUI.lua.")
        sys.exit(1)

    for fpath in sv_files:
        # Evitar leer el propio nodes.lua si el usuario paso la carpeta CaprimedinaUI_Data
        if os.path.abspath(fpath).lower() == os.path.abspath(args.out).lower():
            continue
        try:
            data = parse_lua_file(fpath)
            used = False

            # Caso 1: el usuario arrastro el nodes.lua de un amigo (CaprimedinaUI_Data)
            other_seed = data.get("CaprimedinaUI_Data")
            if isinstance(other_seed, dict) and isinstance(other_seed.get("realms"), dict):
                added = merger.merge_multi_realm(other_seed, track_stats=True)
                print(f"[OK] {fpath} (CaprimedinaUI_Data) -> +{added} nuevos")
                used = True

            # Caso 2: CaprimedinaUI_Data.lua de SavedVariables (CaprimedinaGatherDB)
            g_shared = data.get("CaprimedinaGatherDB")
            if isinstance(g_shared, dict):
                added = 0
                if isinstance(g_shared.get("realms"), dict):
                    added += merger.merge_multi_realm(g_shared, track_stats=True)
                if has_flat_nodes(g_shared):
                    rk = args.realm or infer_realm_from_account_dir(fpath)
                    if not rk:
                        print(f"[AVISO] {fpath} tiene datos antiguos sin servidor. Usa --realm \"NombreServidor\" (guardando en 'global').")
                        rk = "global"
                    added += merger.merge_store_into_realm(rk, g_shared, rk, track_stats=True)
                print(f"[OK] {fpath} (CaprimedinaGatherDB) -> +{added} nuevos")
                used = True

            # Caso 3: CaprimedinaUI.lua antiguo (CaprimedinaUIDB.gatherDB)
            ui_db = data.get("CaprimedinaUIDB")
            if isinstance(ui_db, dict) and isinstance(ui_db.get("gatherDB"), dict):
                gdb = ui_db["gatherDB"]
                if has_flat_nodes(gdb):
                    rk = args.realm or infer_realm_from_account_dir(fpath)
                    if not rk:
                        print(f"[AVISO] {fpath} (formato antiguo) sin servidor. Usa --realm \"NombreServidor\" (guardando en 'global').")
                        rk = "global"
                    added = merger.merge_store_into_realm(rk, gdb, rk, track_stats=True)
                    print(f"[OK] {fpath} (CaprimedinaUIDB.gatherDB -> {rk}) -> +{added} nuevos")
                    used = True

            if not used:
                print(f"[OMITIDO] {fpath} (sin datos de recoleccion)")
        except Exception as exc:
            print(f"[ERROR] {fpath}: {exc}")

    changed = (merger.added > 0 or merger.updated > 0)
    if args.no_bump:
        new_version = max(1, current_version)
    elif args.bump or changed or current_version == 0:
        new_version = current_version + 1
    else:
        new_version = current_version

    write_nodes_lua(args.out, merger, new_version)
    print("")
    print(f"Listo: {args.out}")
    print(f"  Version: v{current_version} -> v{new_version}")
    print(f"  Nuevos: {merger.added} | Actualizados: {merger.updated}")
    print("  Resumen por servidor:")
    for rk in sorted(merger.realms.keys()):
        b = merger.realms[rk]
        if b.total_nodes() > 0:
            print(f"    - {b.label} [{rk}]: {b.total_nodes()} nodos en {len(b.nodes)} zonas")


if __name__ == "__main__":
    main()
