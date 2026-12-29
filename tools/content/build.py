"""Genera supabase/content/en_es.sql a partir de tools/content/words/*.txt.

Uso:  python3 tools/content/build.py [--check] [--cmudict RUTA]

  --check          No escribe nada: falla si el SQL no está al día.
  --cmudict RUTA   Actualiza cmudict.txt (solo las palabras usadas) desde un
                   cmudict.dict completo.

El formato de los ficheros se explica en tools/content/README.md.
"""

import argparse
import json
import re
import sys
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

HERE = Path(__file__).resolve().parent
WORDS = HERE / "words"
CMUDICT = HERE / "cmudict.txt"
OVERRIDES = HERE / "ipa_overrides.txt"
OUTPUT = HERE.parent.parent / "supabase" / "content" / "en_es.sql"

# slug: (español, inglés), en el orden del mapa.
TOPICS = {
    "family": ("Familia", "Family"),
    "food": ("Comida", "Food"),
    "clothes": ("Ropa", "Clothes"),
    "home": ("Casa", "Home"),
    "school": ("Escuela", "School"),
    "travel": ("Viajes", "Travel"),
    "basics": ("Palabras básicas", "Basic words"),
    "time": ("Tiempo y números", "Time and numbers"),
    "body": ("Cuerpo y salud", "Body and health"),
    "city": ("Ciudad", "City"),
    "nature": ("Naturaleza", "Nature"),
    "leisure": ("Ocio y deporte", "Leisure and sport"),
    "feelings": ("Emociones y carácter", "Feelings and character"),
    "describing": ("Describir", "Describing"),
    "actions": ("Acciones", "Actions"),
    "work": ("Trabajo y dinero", "Work and money"),
    "communication": ("Comunicación", "Communication"),
    "science": ("Ciencia y tecnología", "Science and technology"),
    "society": ("Sociedad", "Society"),
    "ideas": ("Ideas", "Ideas"),
    "idioms": ("Idioms", "Idioms"),
}
LEVELS = ["A1", "A2", "B1", "B2", "C1"]
PARTS = {
    "noun", "verb", "adjective", "adverb", "preposition", "pronoun",
    "conjunction", "determiner", "interjection", "phrase", "number",
}


REGISTERS = ("formal", "informal", "neutral")


class ContentError(Exception):
    pass


@dataclass
class Word:
    topic: str
    cefr: str
    pos: str
    source: str
    hint: str | None
    target: str
    alts: list[str] = field(default_factory=list)
    # Registro de cada respuesta; solo en las conjunciones.
    registers: list[str] | None = None
    example_source: str | None = None
    example_target: str | None = None
    key: str = ""
    needs_article: bool = False
    where: str = ""
    rank: int = 0


def slugify(text):
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


_HEADER = re.compile(r"\[(\w+) (\w+) (\w+)(\*?)\]")
_ENTRY = re.compile(
    r"(?P<source>.+?)(?: \((?P<hint>[^()]+)\))? = (?P<answers>.+?)(?: #(?P<suffix>[a-z0-9_]+))?"
    r"(?: : (?P<example>.+))?"
)

_REGISTER = re.compile(r"(?P<text>.+?)(?: \[(?P<register>\w+)\])?")


def parse_words(lines, name):
    words = []
    header = None
    for number, raw in enumerate(lines, 1):
        line = raw.strip()
        where = f"{name}:{number}"
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            m = _HEADER.fullmatch(line)
            if not m or m[1] not in TOPICS or m[2] not in LEVELS or m[3] not in PARTS:
                raise ContentError(f"{where}: cabecera no válida: {line}")
            header = m.groups()
            continue
        m = _ENTRY.fullmatch(line)
        if not header or not m:
            raise ContentError(f"{where}: línea no válida: {line}")
        topic, cefr, pos, bare = header
        # «;» separa las respuestas cuando alguna lleva comas.
        answers = m["answers"]
        separator = ";" if ";" in answers else ","
        marked = [_REGISTER.fullmatch(a.strip()) for a in answers.split(separator) if a.strip()]
        if any(a["register"] not in (None, *REGISTERS) for a in marked):
            raise ContentError(f"{where}: registro desconocido: {answers}")
        target, *alts = [a["text"] for a in marked]
        word = Word(topic, cefr, pos, m["source"], m["hint"], target, alts, where=where)
        if pos == "conjunction":
            word.registers = [a["register"] or "neutral" for a in marked]
        word.needs_article = pos == "noun" and not bare
        word.key = f"{slugify(target)}.{pos}" + (f".{m['suffix']}" if m["suffix"] else "")
        if m["example"]:
            parts = m["example"].split(" / ")
            if len(parts) != 2:
                raise ContentError(f"{where}: el ejemplo necesita «español / inglés»")
            word.example_source, word.example_target = parts
        words.append(word)
    return words


def assign_ranks(words):
    """Orden de aparición: por nivel y, dentro, alternando temas."""
    topics = list(TOPICS)
    position = defaultdict(int)
    order = {}
    for word in words:
        position[word.cefr, word.topic] += 1
        order[id(word)] = position[word.cefr, word.topic]
    ordered = sorted(
        words, key=lambda w: (LEVELS.index(w.cefr), order[id(w)], topics.index(w.topic))
    )
    for rank, word in enumerate(ordered, 1):
        word.rank = rank


# --- Fonética -----------------------------------------------------------

_VOWELS = {
    "AA": "ɑː", "AE": "æ", "AO": "ɔː", "AW": "aʊ", "AY": "aɪ", "EH": "ɛ", "EY": "eɪ",
    "IH": "ɪ", "OW": "oʊ", "OY": "ɔɪ", "UH": "ʊ", "UW": "uː",
}
_CONSONANTS = {
    "B": "b", "CH": "tʃ", "D": "d", "DH": "ð", "F": "f", "G": "ɡ", "HH": "h", "JH": "dʒ",
    "K": "k", "L": "l", "M": "m", "N": "n", "NG": "ŋ", "P": "p", "R": "r", "S": "s",
    "SH": "ʃ", "T": "t", "TH": "θ", "V": "v", "W": "w", "Y": "j", "Z": "z", "ZH": "ʒ",
}
_ONSETS = {
    tuple(o.split())
    for o in (
        "P R,P L,P Y,B R,B L,B Y,T R,T W,D R,D W,K R,K L,K W,K Y,G R,G L,G W,F R,F L,F Y,"
        "TH R,SH R,HH Y,M Y,V Y,S P,S T,S K,S M,S N,S L,S W,S F,"
        "S P R,S P L,S P Y,S T R,S K R,S K L,S K W,S K Y"
    ).split(",")
}


def parse_cmudict(lines):
    """Primera pronunciación de cada palabra."""
    result = {}
    for line in lines:
        entry = line.split("#")[0].split()
        if len(entry) > 1 and not line.startswith(";"):
            result.setdefault(entry[0], " ".join(entry[1:]))
    return result


def _vowel(phone):
    base, stress = phone[:-1], phone[-1]
    if base == "AH":
        return "ə" if stress == "0" else "ʌ"
    if base == "ER":
        return "ər" if stress == "0" else "ɜːr"
    if base == "IY":
        return "i" if stress == "0" else "iː"
    return _VOWELS[base]


def arpabet_to_ipa(phones):
    """«.» fuerza un límite de sílaba en palabras compuestas (B AE1 TH . R UW2 M)."""
    # CMUdict marca acentos secundarios que no se oyen ni salen en los diccionarios.
    phones = re.sub(r"(1(?: [A-Z]+)* OW)2$", r"\g<1>0", phones)
    phones = re.sub(r"IY2$", "IY0", phones)
    phones = re.sub(r"ER0(?= [A-Z]{2}\d)", "AH0 R", phones)
    phones = re.sub(r"IH2(?=(?: [A-Z]+)+[12])", "IH0", phones).split()
    breaks = {i - n for n, i in enumerate(i for i, p in enumerate(phones) if p == ".")}
    phones = [p for p in phones if p != "."]
    nuclei = [i for i, p in enumerate(phones) if p[-1].isdigit()]
    starts = {}
    for n, nucleus in enumerate(nuclei):
        start = 0
        if n:
            # Ataque máximo: cuantas más consonantes, mejor, si el grupo existe.
            start = nuclei[n - 1] + 1
            while nucleus - start > 1 and tuple(phones[start:nucleus]) not in _ONSETS:
                start += 1
            if phones[start] == "NG":
                start += 1
            start = next((b for b in breaks if nuclei[n - 1] < b <= nucleus), start)
        starts[start] = phones[nucleus][-1]
    out = []
    for i, phone in enumerate(phones):
        if len(nuclei) > 1 and i in starts:
            out.append({"1": "ˈ", "2": "ˌ", "0": ""}[starts[i]])
        out.append(_vowel(phone) if phone[-1].isdigit() else _CONSONANTS[phone])
    return "".join(out)


def tokens(text):
    return [t.strip("'") for t in re.findall(r"(?:[^\W\d_]|')+", text.lower().replace("’", "'")) if t.strip("'")]


def ipa_for(text, key, cmudict, overrides):
    """Fonética entre barras, o None si falta alguna palabra."""
    if key in overrides:
        parts = overrides[key].split(" | ")
    else:
        parts = [overrides.get(t) or cmudict.get(t) for t in tokens(text)]
    if not parts or None in parts:
        return None
    return "/" + " ".join(arpabet_to_ipa(p) for p in parts) + "/"


def parse_overrides(lines):
    pairs = (line.split(" = ") for line in lines if line.strip() and not line.startswith("#"))
    return {key.strip(): value.strip() for key, value in pairs}


# --- Comprobaciones -----------------------------------------------------


def validate(words, cmudict, overrides):
    problems = []
    keys = {}
    prompts = defaultdict(list)
    for w in words:

        def report(message, where=w.where):
            problems.append(f"{where}: {message}")

        if w.key in keys:
            report(f"clave repetida «{w.key}» (también en {keys[w.key]}); añade #sufijo")
        keys.setdefault(w.key, w.where)
        prompts[w.source.casefold()].append(w)
        if w.needs_article and not re.match(r"(el|la|los|las) ", w.source):
            report(f"sustantivo sin artículo: {w.source}")
        answers = [w.target, *w.alts]
        if len({a.casefold() for a in answers}) < len(answers):
            report(f"respuesta repetida: {', '.join(answers)}")
        for answer in answers:
            # Solo se admiten donde son parte de la expresión («a lot of», «to date»).
            leading = {"noun": "(a|an|the|to) ", "adjective": "(a|an|the|to) ", "verb": "to "}.get(w.pos)
            if leading and re.match(leading, answer, re.I):
                report(f"«{answer}» empieza por artículo o «to»; el corrector los quita")
            if w.hint and re.search(rf"\b{re.escape(answer)}\b", w.hint, re.I):
                report(f"la pista «{w.hint}» contiene la respuesta")
        if ipa_for(w.target, w.key, cmudict, overrides) is None:
            report(f"falta la fonética de «{w.target}»")
    for group in prompts.values():
        hints = {(w.hint or "").casefold() for w in group}
        if len(group) > 1 and ("" in hints or len(hints) < len(group)):
            where = ", ".join(w.where for w in group)
            problems.append(f"{where}: «{group[0].source}» se repite sin una pista distinta en cada una")
    return problems


# --- SQL ----------------------------------------------------------------


def to_sql(words, cmudict, overrides):
    topics = [
        {"slug": slug, "sort": n, "source": es, "target": en}
        for n, (slug, (es, en)) in enumerate(TOPICS.items(), 1)
        if any(w.topic == slug for w in words)
    ]
    rows = []
    for w in words:
        row = {
            "key": w.key, "topic": w.topic, "cefr": w.cefr, "pos": w.pos, "rank": w.rank,
            "source": w.source, "hint": w.hint, "target": w.target,
            "ipa": ipa_for(w.target, w.key, cmudict, overrides), "alts": w.alts, "registers": w.registers,
            "example_source": w.example_source, "example_target": w.example_target,
        }
        rows.append({k: v for k, v in row.items() if v not in (None, [])})
    dump = lambda items: ",\n".join(json.dumps(i, ensure_ascii=False) for i in items)  # noqa: E731
    data = f'{{"topics": [\n{dump(topics)}\n],\n"words": [\n{dump(rows)}\n]}}'
    if "$json$" in data:
        raise ContentError("el contenido no puede llevar «$json$»")
    return (
        "-- Generado por tools/content/build.py: no lo edites a mano.\n"
        f"select public.import_content('es', 'en', $json$\n{data}\n$json$);\n"
    )


def load_words():
    words = []
    for path in sorted(WORDS.glob("*.txt")):
        words += parse_words(path.read_text(encoding="utf-8").splitlines(), path.name)
    return words


def refresh_cmudict(source, words):
    used = {t for w in words for t in tokens(w.target)}
    full = parse_cmudict(Path(source).read_text(encoding="utf-8").splitlines())
    notice = [line for line in CMUDICT.read_text(encoding="utf-8").splitlines() if line.startswith(";")]
    lines = [f"{t} {full[t]}" for t in sorted(used) if t in full]
    CMUDICT.write_text("\n".join(notice + lines) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--cmudict")
    args = parser.parse_args()
    try:
        words = load_words()
        if args.cmudict:
            refresh_cmudict(args.cmudict, words)
        cmudict = parse_cmudict(CMUDICT.read_text(encoding="utf-8").splitlines())
        overrides = parse_overrides(OVERRIDES.read_text(encoding="utf-8").splitlines())
        problems = validate(words, cmudict, overrides)
        if problems:
            sys.exit("\n".join(problems) + f"\n{len(problems)} problemas")
        assign_ranks(words)
        sql = to_sql(words, cmudict, overrides)
    except ContentError as error:
        sys.exit(str(error))
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text(encoding="utf-8") != sql:
            sys.exit("supabase/content/en_es.sql no está al día: ejecuta tools/content/build.py")
    else:
        OUTPUT.parent.mkdir(exist_ok=True)
        OUTPUT.write_text(sql, encoding="utf-8")
    levels = ", ".join(f"{lv}: {n}" for lv in LEVELS if (n := sum(w.cefr == lv for w in words)))
    examples = sum(w.example_source is not None for w in words)
    print(f"{len(words)} palabras ({levels}); {examples} con ejemplo")


if __name__ == "__main__":
    main()
