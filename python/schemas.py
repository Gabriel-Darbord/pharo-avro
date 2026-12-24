"""Random schemas with random values, and random changes of a schema.

A schema is a graph of nodes here, because it is easier to change than its JSON form.
"""

import copy
import datetime
import decimal
import itertools
import math
import struct
import uuid

from values import EPOCH, MICROSECOND, UTC_EPOCH, Branch, Special, tag

NUMBERS = ["int", "long", "float", "double"]
PRIMITIVES = ["null", "boolean", *NUMBERS, "bytes", "string"]
NAMED = ["record", "enum", "fixed"]
WORDS = ["a", "b", "name", "size", "value", "next", "x1", "_y", "Zed", "class"]
TEXTS = ["", "a", "Ada", "\0", 'q"\\\n', "\u00e9t\u00e9", "\u6f22\u5b57", "\U0001f600", "x" * 70]


class Node:
    """One type. A named type that is used twice is the same node twice."""

    def __init__(self, kind, **parts):
        self.kind = kind
        self.name = None
        self.namespace = ""
        self.aliases = []
        self.logical = {}
        self.fields = []  # of a record
        self.branches = []  # of a union
        self.items = None  # of an array or a map
        self.symbols = []
        self.default = None  # of an enum
        self.size = 0
        self.__dict__.update(parts)

    @property
    def full_name(self):
        return f"{self.namespace}.{self.name}" if self.namespace else self.name

    @property
    def branch_name(self):
        return self.full_name if self.kind in NAMED else self.kind

    def parts(self):
        if self.kind == "record":
            return [field.type for field in self.fields]
        return self.branches or ([self.items] if self.items else [])

    def all_nodes(self):
        seen, pending = {}, [self]
        while pending:
            node = pending.pop()
            if id(node) not in seen:
                seen[id(node)] = node
                pending.extend(node.parts())
        return list(seen.values())


class Field:
    def __init__(self, name, type):
        self.name = name
        self.type = type
        self.aliases = []
        self.default = None  # a list with the JSON value, or None
        self.attributes = {}

    def has_default(self):
        return self.default is not None


def to_json(node, namespace="", seen=None):
    seen = {} if seen is None else seen
    if node.kind == "union":
        return [to_json(each, namespace, seen) for each in node.branches]
    if node.kind not in NAMED:
        result = {"type": node.kind, **node.logical}
        if node.kind == "array":
            result["items"] = to_json(node.items, namespace, seen)
        if node.kind == "map":
            result["values"] = to_json(node.items, namespace, seen)
        return result if len(result) > 1 else node.kind
    if id(node) in seen:
        return node.name if node.namespace == namespace else node.full_name
    seen[id(node)] = node
    result = {"type": node.kind, "name": node.name}
    if node.namespace != namespace:
        # Both ways to write a namespace, always the same one for a type.
        if len(node.name) % 2:
            result["namespace"] = node.namespace
        else:
            result["name"] = node.full_name
    if node.aliases:
        result["aliases"] = node.aliases
    result.update(node.logical)
    if node.kind == "enum":
        result["symbols"] = node.symbols
        if node.default is not None:
            result["default"] = node.default
    if node.kind == "fixed":
        result["size"] = node.size
    if node.kind == "record":
        result["fields"] = []
        for field in node.fields:
            entry = {"name": field.name, **field.attributes, "type": to_json(field.type, node.namespace, seen)}
            if field.aliases:
                entry["aliases"] = field.aliases
            if field.has_default():
                entry["default"] = field.default[0]
            result["fields"].append(entry)
    return result


class Maker:
    """Makes schemas and values from a random.Random."""

    def __init__(self, random, logical=0.25):
        self.random = random
        self.logical = logical
        self.count = 0
        self.open = []
        self.closed = []
        self.namespaces = [""] if random.random() < 0.4 else ["org.example", "org.example.sub", "other"]

    def chance(self, probability):
        return self.random.random() < probability

    # Schemas

    def schema(self, depth=None):
        depth = self.random.randint(0, 4) if depth is None else depth
        kinds = PRIMITIVES + ["enum", "fixed"]
        if depth > 0:
            kinds = kinds + ["record"] * 8 + ["array", "map", "union"] * 3
        if self.closed and self.chance(0.15):
            return self.random.choice(self.closed)
        return self.node(self.random.choice(kinds), depth)

    def node(self, kind, depth):
        if kind in NAMED:
            return self.named(kind, depth)
        if kind == "union":
            return self.union(depth)
        if kind in ("array", "map"):
            if self.open and self.chance(0.2):
                return Node(kind, items=self.random.choice(self.open))
            return Node(kind, items=self.schema(depth - 1))
        node = Node(kind)
        if self.chance(self.logical):
            node.logical = self.logical_type(kind)
        return node

    def named(self, kind, depth):
        self.count += 1
        node = Node(kind, name=f"{kind[0].upper()}{'x' * self.random.randint(0, 1)}{self.count}")
        node.namespace = self.random.choice(self.namespaces)
        if kind == "enum":
            node.symbols = [f"S{each}" for each in range(self.random.randint(1, 6))]
            if self.chance(0.3):
                node.default = self.random.choice(node.symbols)
        if kind == "fixed":
            node.size = self.random.choice([1, 2, 4, 9, 12, 16])
            if self.chance(self.logical):
                node.logical = self.logical_type_of_fixed(node)
        if kind == "record":
            self.open.append(node)
            names = self.random.sample(WORDS, self.random.choice([0, 1, 2, 3, 3, 4, 6]))
            node.fields = [self.field(name, self.schema(depth - 1)) for name in names]
            self.open.remove(node)
        self.closed.append(node)
        return node

    def field(self, name, type):
        field = Field(name, type)
        if self.chance(0.1):
            field.attributes["doc"] = self.random.choice(TEXTS)
        if self.chance(0.1):
            field.attributes["order"] = self.random.choice(["ascending", "descending", "ignore"])
        if self.chance(0.3):
            self.give_default(field)
        return field

    def give_default(self, field):
        value = self.default(field.type, 3)
        field.default = None if value is NO_DEFAULT else [value]

    def union(self, depth):
        node = Node("union")
        if self.chance(0.5):
            node.branches.append(Node("null"))
        for _ in range(self.random.randint(1, 4)):
            branch = self.random.choice(self.open) if self.open and self.chance(0.2) else self.schema(depth - 1)
            if can_add(node, branch):
                node.branches.append(branch)
        return node if node.branches else Node("union", branches=[Node("null")])

    def logical_type(self, kind):
        names = {
            "int": ["date", "time-millis"],
            "long": ["time-micros"]
            + [f"{zone}timestamp-{unit}" for zone in ("", "local-") for unit in ("millis", "micros", "nanos")],
            "bytes": ["decimal", "big-decimal"],
            "string": ["uuid", "no-such-type"],
        }
        if kind not in names:
            return {}
        name = self.random.choice(names[kind])
        return self.decimal(28) if name == "decimal" else {"logicalType": name}

    def logical_type_of_fixed(self, node):
        if node.size == 12:
            return {"logicalType": "duration"}
        if node.size == 16:
            return {"logicalType": "uuid"}
        return self.decimal(int(math.log10(2 ** (8 * node.size - 1) - 1)))

    def decimal(self, maximum):
        precision = self.random.randint(1, maximum)
        return {"logicalType": "decimal", "precision": precision, "scale": self.random.randint(0, precision)}

    def default(self, node, depth):
        """A JSON value for a default. The Python packages read no logical type from it."""
        if depth == 0 or node.logical:
            return NO_DEFAULT
        kind = node.kind
        if kind == "union":
            return self.default(node.branches[0], depth)
        if kind == "record":
            result = {field.name: self.default(field.type, depth - 1) for field in node.fields}
            return NO_DEFAULT if NO_DEFAULT in result.values() else result
        if kind in ("array", "map"):
            item = self.default(node.items, depth - 1)
            if item is NO_DEFAULT or self.chance(0.5):
                return [] if kind == "array" else {}
            return [item, item] if kind == "array" else {"key": item}
        if kind == "enum":
            return self.random.choice(node.symbols)
        if kind in ("bytes", "fixed"):
            return "z" * (node.size if kind == "fixed" else self.random.randint(0, 3))
        return {
            "null": None,
            "boolean": self.chance(0.5),
            "int": self.random.randint(-1000, 1000),
            "long": self.random.randint(-(2**40), 2**40),
            "float": self.random.randint(-1000, 1000) / 8,
            "double": self.random.randint(-1000, 1000) / 8,
            "string": self.random.choice(TEXTS),
        }[kind]

    # Values

    def value(self, node, depth=6):
        kind = node.kind
        if kind == "union":
            possible = range(len(node.branches))
            if depth <= 0:
                possible = [each for each in possible if is_flat(node.branches[each])] or self.shortest(node)
            index = self.random.choice(possible)
            branch = node.branches[index]
            return Branch(index, branch.branch_name, self.value(branch, depth - 1))
        if kind == "record":
            return {field.name: self.value(field.type, depth - 1) for field in node.fields}
        if kind in ("array", "map"):
            size = 0 if depth <= 0 else self.random.choice([0, 1, 2, 3, 3])
            if kind == "map":
                return {key: self.value(node.items, depth - 1) for key in self.random.sample(TEXTS, size)}
            return [self.value(node.items, depth - 1) for _ in range(size)]
        if node.logical and node.logical["logicalType"] != "no-such-type":
            return self.logical_value(node, node.logical["logicalType"])
        if kind == "enum":
            return self.random.choice(node.symbols)
        if kind == "fixed":
            return self.random.randbytes(node.size)
        if kind == "bytes":
            return self.random.randbytes(self.random.choice([0, 1, 5, 70]))
        if kind == "string":
            return self.random.choice(TEXTS)
        if kind == "boolean":
            return self.chance(0.5)
        if kind in ("int", "long"):
            return self.integer(32 if kind == "int" else 64)
        if kind in ("float", "double"):
            return self.floating(kind)
        return None

    def shortest(self, union):
        """The branches whose values can end first, for a union that has only records and the like."""
        found = heights(union)
        least = min(found[id(each)] for each in union.branches if id(each) in found)
        return [index for index, each in enumerate(union.branches) if found.get(id(each)) == least]

    def integer(self, bits):
        limit = 1 << (bits - 1)
        if self.chance(0.2):
            return self.random.choice([0, 1, -1, 63, 64, -64, -65, limit - 1, -limit])
        size = self.random.randint(1, bits - 1)
        return self.random.randint(-(1 << size), (1 << size) - 1)

    def floating(self, kind):
        if self.chance(0.2):
            return self.random.choice([0.0, -0.0, 1.0, math.inf, -math.inf, math.nan])
        form, size = (">f", 4) if kind == "float" else (">d", 8)
        return struct.unpack(form, self.random.randbytes(size))[0]

    def logical_value(self, node, name):
        if name == "date":
            return datetime.date.fromordinal(self.random.randint(1, 3652059))
        if name.startswith("time-"):
            step = 1000 if name == "time-millis" else 1
            return (EPOCH + self.random.randrange(86400000000 // step) * step * MICROSECOND).time()
        if "timestamp" in name:
            if name.endswith("nanos"):
                count = self.integer(64)
                tagged = {"nanos": count} if count % 1000 else {"timestamp": count // 1000}
                return Special(count, count, tagged)
            step = 1000 if name.endswith("millis") else 1
            count = self.random.randint(-(10**16) // step, 10**17 // step)
            if name.startswith("timestamp"):
                return UTC_EPOCH + count * step * MICROSECOND
            return Special(count, EPOCH + count * step * MICROSECOND, {"timestamp": count * step})
        if name == "decimal":
            digits = self.random.randint(1, node.logical["precision"])
            number = self.random.randint(-(10**digits) + 1, 10**digits - 1)
            return decimal.Decimal((int(number < 0), tuple(map(int, str(abs(number)))), -node.logical["scale"]))
        if name == "big-decimal":
            number, scale = self.random.randint(-(10**20), 10**20), self.random.randint(0, 30)
            size = (number.bit_length() + 8) // 8
            content = bytes([2 * size]) + number.to_bytes(size, "big", signed=True) + bytes([2 * scale])
            meaning = decimal.Decimal((int(number < 0), tuple(map(int, str(abs(number)))), -scale))
            return Special(content, content, tag(meaning))
        if name == "uuid":
            value = uuid.UUID(bytes=self.random.randbytes(16))
            forms = (str(value), value) if node.kind == "string" else (value.bytes, value.bytes)
            return Special(*forms, tag(value))
        parts = [self.random.randrange(2**32) for _ in range(3)]
        content = struct.pack("<III", *parts)
        return Special(content, content, {"duration": parts})

    # Changes

    def changed(self, root):
        """A copy with one to three changes, as a schema has after some time."""
        for _ in range(100):
            holder = Node("array", items=copy.deepcopy(root))
            self.closed = []  # the types of the schema itself are not to be changed
            for _ in range(self.random.randint(1, 3)):
                self.change(holder)
            if is_valid(holder):
                return holder.items
        return root

    def change(self, holder):
        node = self.random.choice(holder.all_nodes())
        if node.kind == "record" and self.chance(0.8):
            return self.change_record(node)
        if node.kind == "enum":
            return self.change_enum(node)
        if node.kind == "union" and self.chance(0.7):
            return self.change_union(node)
        if node.kind in ("record", "fixed") and self.chance(0.7):
            return self.rename(node)
        if node.kind == "fixed":
            node.size += 1
            node.logical = {}
            return None
        # What is left is a change of the type in one place that has it.
        places = [each for each in holder.all_nodes() if each.parts()]
        parent = self.random.choice(places)
        return self.replace_part(parent)

    def replace_part(self, parent):
        if parent.kind == "record":
            field = self.random.choice(parent.fields)
            field.type = self.replacement(field.type)
            if field.has_default():
                self.give_default(field)
        elif parent.kind == "union":
            index = self.random.randrange(len(parent.branches))
            branch = self.replacement(parent.branches[index])
            if branch.kind != "union":
                parent.branches[index] = branch
        else:
            parent.items = self.replacement(parent.items)

    def replacement(self, node):
        choice = self.random.random()
        if node.kind in NUMBERS and choice < 0.6:
            return Node(self.random.choice(NUMBERS))
        if node.kind in ("bytes", "string") and choice < 0.6:
            return Node("string" if node.kind == "bytes" else "bytes")
        if node.kind == "union" and choice < 0.5:
            return self.random.choice(node.branches)
        if node.kind != "union" and choice < 0.85:
            return Node("union", branches=self.random.sample([Node("null"), node], 2) if node.kind != "null" else [node])
        return self.schema(1)

    def change_record(self, node):
        choice = self.random.randrange(6)
        if choice == 0:
            return self.rename(node)
        if choice == 1 or not node.fields:
            free = [each for each in WORDS if each not in [field.name for field in node.fields]]
            field = Field(self.random.choice(free), self.schema(1))
            if self.chance(0.7):
                self.give_default(field)
            return node.fields.insert(self.random.randint(0, len(node.fields)), field)
        if choice == 2:
            return node.fields.remove(self.random.choice(node.fields))
        if choice == 3:
            return self.random.shuffle(node.fields)
        field = self.random.choice(node.fields)
        old = field.name
        field.name = f"{old}2"
        if self.chance(0.7):
            field.aliases = [old]
        return None

    def rename(self, node):
        old = node.full_name
        node.name = f"{node.name}n"
        if self.chance(0.7):
            node.aliases = [old]

    def change_enum(self, node):
        choice = self.random.randrange(4)
        if choice == 0:
            return self.rename(node)
        if choice == 1:
            place = self.random.randint(0, len(node.symbols))
            names = (f"T{number}" for number in itertools.count(len(node.symbols)))
            node.symbols.insert(place, next(each for each in names if each not in node.symbols))
        elif choice == 2 and len(node.symbols) > 1:
            node.symbols.remove(self.random.choice(node.symbols))
        else:
            self.random.shuffle(node.symbols)
        node.default = self.random.choice(node.symbols) if self.chance(0.5) else None
        return None

    def change_union(self, node):
        choice = self.random.randrange(3)
        if choice == 0:
            self.random.shuffle(node.branches)
        elif choice == 1 and len(node.branches) > 1:
            node.branches.remove(self.random.choice(node.branches))
        else:
            branch = self.schema(1)
            if can_add(node, branch):
                node.branches.append(branch)


NO_DEFAULT = object()


def is_flat(node):
    return node.kind not in ("record", "union", "array", "map")


def can_add(union, branch):
    return branch.kind != "union" and branch.branch_name not in [each.branch_name for each in union.branches]


def is_valid(root):
    """Unions with a type twice, defaults that fit no more, and records that never end."""
    nodes = root.all_nodes()
    names = [node.full_name for node in nodes if node.kind in NAMED]
    if len(set(names)) != len(names):
        return False
    for node in nodes:
        if node.kind == "union":
            branches = [each.branch_name for each in node.branches]
            if len(set(branches)) != len(branches) or "union" in branches:
                return False
        if node.kind == "record":
            fields = [field.name for field in node.fields]
            aliases = [alias for field in node.fields for alias in field.aliases]
            if len(set(fields + aliases)) != len(fields + aliases):
                return False
            if any(field.has_default() and not fits(field.default[0], field.type) for field in node.fields):
                return False
    return len(heights(root)) == len(nodes)


def fits(value, node):
    """Whether a JSON value is a default for the type. A change can be anywhere inside."""
    kind = node.kind
    if kind == "union":
        return fits(value, node.branches[0])
    if kind == "record":
        return isinstance(value, dict) and set(value) == {field.name for field in node.fields} and all(
            fits(value[field.name], field.type) for field in node.fields
        )
    if kind == "map":
        return isinstance(value, dict) and all(fits(each, node.items) for each in value.values())
    if kind == "array":
        return isinstance(value, list) and all(fits(each, node.items) for each in value)
    if kind == "enum":
        return value in node.symbols if isinstance(value, str) else False
    if kind == "fixed":
        return isinstance(value, str) and len(value) == node.size and value == "z" * node.size
    if kind == "bytes":
        return isinstance(value, str) and set(value) <= {"z"}
    if kind == "string":
        return isinstance(value, str)
    if kind == "null":
        return value is None
    if kind == "boolean":
        return isinstance(value, bool)
    if kind in ("float", "double"):
        return isinstance(value, float)
    return isinstance(value, int) and not isinstance(value, bool) and (kind == "long" or -(2**31) <= value < 2**31)


def heights(root):
    """How deep the smallest value of each type is, by the id of its node. A type whose values never end is missing."""
    found, pending = {}, root.all_nodes()
    for height in itertools.count():
        ready = [node for node in pending if can_end(node, found)]
        if not ready:
            return found
        found.update((id(node), height) for node in ready)
        pending = [node for node in pending if id(node) not in found]


def can_end(node, found):
    """Whether a value can end, when those of the found types can. An array and a map can be empty."""
    if node.kind == "record":
        return all(id(field.type) in found for field in node.fields)
    return node.kind != "union" or any(id(each) in found for each in node.branches)
