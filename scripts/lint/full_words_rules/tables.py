"""The word tables and name patterns for the full-words check."""

import re
from pathlib import Path

FULL_WORDS = {
    "arr": "array",
    "attr": "attribute",
    "btn": "button",
    "buf": "buffer",
    "cfg": "configuration",
    "cnt": "count",
    "cmd": "command",
    "ctrl": "control",
    "ctx": "context",
    "cur": "current",
    "curr": "current",
    "cwd": "working_directory",
    "dict": "dictionary",
    "dst": "destination",
    "elem": "element",
    "err": "error",
    "hdr": "header",
    "idx": "index",
    "init": "initial",
    "len": "length",
    "msg": "message",
    "num": "number",
    "obj": "object",
    "param": "parameter",
    "pdl": "paddle",
    "pid": "process_id",
    "pos": "position",
    "prev": "previous",
    "ptr": "pointer",
    "ref": "reference",
    "src": "source",
    "str": "string",
    "tmp": "temporary",
    "val": "value",
    "vel": "velocity",
}
BRITISH_DICTIONARY = Path(__file__).resolve().parents[1] / "dictionary_en_gb.txt"
AMERICAN_WORDS = dict(line.split("->") for line in BRITISH_DICTIONARY.read_text().splitlines() if "->" in line)
ABBREVIATIONS = {word: full for short, full in FULL_WORDS.items() for word in (short, short + "s")}

# Names a file must declare as the engine spells them.
ENGINE_NAMES = {
    "_init",
    "_initialize",
}

# Game names that predate this check, kept until a gdscript-implementer pass spells them out.
LEGACY_GDSCRIPT_NAMES = {
    "_assemble_save_dict",
    "_dispatch_save_dict",
    "_init_position_buffer",
    "_shape_idx",
    "_to_typed_int_dict",
    "_to_typed_string_name_dict",
    "apply_save_dict",
    "ARC_COLOR",
    "arc_idx",
    "btn",
    "curr_sz",
    "dict",
    "err",
    "name_str",
    "params",
    "pos_delta",
    "read_dict",
    "screen_pos",
    "slice_dict",
    "test_partners_cleared_dict_round_trip_keeps_fields_empty",
    "to_save_dict",
    "world_pos",
}

UNUSED_NAME = "_"

ALLOWLIST = {
    ".gd": ENGINE_NAMES | LEGACY_GDSCRIPT_NAMES,
    ".js": set(),
    ".py": set(),
    ".sh": set(),
}

WORD_PARTS = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+")
NAMED_NODES = {"ExceptHandler", "MatchAs", "MatchStar", "TypeVar", "ParamSpec", "TypeVarTuple"}
DUNDER = re.compile(r"__\w+__")
NAME = r"[A-Za-z_]\w*"
GD_VALUE = re.compile(rf"\b(?:var|const)\s+({NAME})")
GD_LOOP = re.compile(rf"\bfor\s+({NAME})")
GD_TYPE = re.compile(rf"\b(?:class_name|class)\s+({NAME})")
GD_ENUM = re.compile(rf"\benum\s*({NAME})?\s*\{{([^}}]*)\}}")
GD_ACCESSOR = re.compile(r"(?:^|[:,])[ \t]*set\s*\(", re.MULTILINE)
GD_CALLABLE = re.compile(rf"\b(func|signal)\s*({NAME})?\s*\(")
SH_ASSIGNMENT = re.compile(rf"({NAME})(?:\[[^\]]*\])?\+?=")
SH_REDIRECT = re.compile(r"[<>&]+")
SH_OPERATOR = re.compile(r"[;&|()]+")
SH_KEYWORDS = {"if", "elif", "then", "else", "do", "while", "until", "!", "{", "time"}
SH_DECLARERS = {"local", "declare", "typeset", "readonly", "export"}
SH_FLAG_ARGUMENTS = {
    "read": {"-p", "-d", "-n", "-N", "-t", "-u", "-i"},
    "mapfile": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
    "readarray": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
}
SH_FUNCTION = re.compile(rf"(?:^|[;&|(]\s*)(?:function\s+)?({NAME})\s*\(\s*\)|\bfunction\s+({NAME})")
SH_LOOP = re.compile(rf"\bfor\s+({NAME})\s+in\b")
JS_DECLARATION = re.compile(r"\b(?:const|let|var)(?:\s+|(?=[\[{]))")
JS_TYPE = re.compile(rf"\b(?:class|function)\s*\*?\s*({NAME})")
JS_PARAMETERS = re.compile(r"(?:\bfunction\b\s*\*?\s*\w*\s*|\bcatch\s*)\(([^()]*)\)\s*\{|\(([^()]*)\)\s*=>")
JS_BARE_ARROW = re.compile(rf"(?<![\w.)\]])({NAME})\s*=>")
JS_METHOD = re.compile(rf"^[ \t]*(?:(?:async|static|get|set)\s+)*\*?({NAME})\s*\(([^()]*)\)\s*\{{", re.MULTILINE)
JS_NOT_METHODS = {"if", "for", "while", "switch", "catch", "function", "return"}
JS_REGEX_PRECEDERS = "(,=:[!&|?{};+-*%<>~^"
JS_REGEX_AFTER_WORD = re.compile(r"\b(?:return|typeof|case)$")
JS_TAIL_LENGTH = 16
