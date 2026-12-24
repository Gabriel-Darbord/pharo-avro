"""Compare this library with the Python packages avro and fastavro, on random data.

    python random_comparison.py make DIRECTORY --count 20000 --seed 1
    AVRO_COMPARISON=DIRECTORY and the tests of Avro-Comparison in Pharo
    python random_comparison.py check DIRECTORY

The first command writes two files with a JSON object on each line:

- data.jsonl: a schema, values, and what both packages write for them, as single data and as a file
- pairs.jsonl: two schemas, and a value that is written with the first one

Pharo reads them, and writes what it makes of them to data-pharo.jsonl and pairs-pharo.jsonl.
The last command reads the bytes of Pharo with both packages, and compares what the three say
about the pairs. The two packages do not always agree: for each difference between Pharo and one
of them a rule below has to say why, from the specification. A difference without a rule is an error.
"""

import argparse
import collections
import io
import json
import pathlib
import random
import re
import sys
import warnings

import avro.compatibility
import avro.datafile
import avro.errors
import avro.io
import avro.schema
import fastavro
import fastavro.schema

from schemas import Maker, is_valid, to_json
from values import Branch, Special, tag

warnings.simplefilter("ignore")


def convert(value, name, branch):
    """The value in the form that a package takes. The function makes the form of a branch."""
    if isinstance(value, Branch):
        return branch(value, convert(value.value, name, branch))
    if isinstance(value, dict):
        return {key: convert(each, name, branch) for key, each in value.items()}
    if isinstance(value, list):
        return [convert(each, name, branch) for each in value]
    return getattr(value, name) if isinstance(value, Special) else value


class Avro:
    """The package avro."""

    name = "avro"

    class Writer(avro.io.DatumWriter):
        """The package writes a union with the last branch that takes the value. Here the value says which."""

        def write(self, datum, encoder):
            self.write_data(self.writers_schema, datum, encoder)

        def write_union(self, writers_schema, datum, encoder):
            encoder.write_long(datum.index)
            self.write_data(writers_schema.schemas[datum.index], datum.value, encoder)

    def __init__(self, text):
        self.schema = avro.schema.parse(text)

    def write(self, value):
        stream = io.BytesIO()
        self.Writer(self.schema).write(self.convert(value), avro.io.BinaryEncoder(stream))
        return stream.getvalue()

    def convert(self, value):
        return convert(value, self.name, lambda branch, content: Branch(branch.index, branch.name, content))

    def write_file(self, values, codec):
        stream = io.BytesIO()
        writer = avro.datafile.DataFileWriter(stream, self.Writer(), self.schema, codec=codec)
        for value in values:
            writer.append(self.convert(value))
        writer.flush()
        return stream.getvalue()

    def read(self, content, reader=None):
        stream = io.BytesIO(content)
        value = avro.io.DatumReader(self.schema, (reader or self).schema).read(avro.io.BinaryDecoder(stream))
        if stream.read(1):
            raise ValueError("there are bytes left")
        return value

    def read_file(self, content):
        return list(avro.datafile.DataFileReader(io.BytesIO(content), avro.io.DatumReader()))


class Fastavro:
    """The package fastavro."""

    name = "fastavro"

    def __init__(self, text):
        self.schema = fastavro.parse_schema(json.loads(text))

    def convert(self, value):
        return convert(value, self.name, lambda branch, content: (branch.name, content))

    def write(self, value):
        stream = io.BytesIO()
        fastavro.schemaless_writer(stream, self.schema, self.convert(value))
        return stream.getvalue()

    def write_file(self, values, codec):
        stream = io.BytesIO()
        fastavro.writer(stream, self.schema, [self.convert(value) for value in values], codec, sync_interval=100)
        return stream.getvalue()

    def read(self, content, reader=None):
        stream = io.BytesIO(content)
        value = fastavro.schemaless_reader(stream, self.schema, reader.schema if reader else None)
        if stream.read(1):
            raise ValueError("there are bytes left")
        return value

    def read_file(self, content):
        return list(fastavro.reader(io.BytesIO(content)))

    def write_json(self, value):
        stream = io.StringIO()
        fastavro.json_writer(stream, self.schema, [value])
        return stream.getvalue()

    def read_json(self, text):
        (value,) = fastavro.json_reader(io.StringIO(text), self.schema)
        return value


PACKAGES = [Avro, Fastavro]


def lines(path):
    with open(path, encoding="utf-8") as stream:
        for line in stream:
            yield json.loads(line)


def write_lines(path, entries):
    with open(path, "w", encoding="utf-8") as stream:
        for entry in entries:
            stream.write(json.dumps(entry) + "\n")


def random_schema(maker):
    while True:
        node = maker.schema()
        if is_valid(node):
            return node
        maker.closed.clear()


def make_data(count, seed):
    refused = collections.Counter()
    for number in range(1, count + 1):
        maker = Maker(random.Random(f"{seed} data {number}"))
        node = random_schema(maker)
        text = json.dumps(to_json(node))
        values = [maker.value(node) for _ in range(maker.random.randint(1, 4))]
        entry = {"number": number, "schema": text, "values": [tag(each) for each in values]}
        for package in PACKAGES:
            try:
                writer = package(text)
                entry[package.name] = {
                    "data": [writer.write(each).hex() for each in values],
                    "file": writer.write_file(values, maker.random.choice(["null", "deflate"])).hex(),
                }
            except Exception as error:
                refused[f"{package.name}: {type(error).__name__}: {str(error)[:90]}"] += 1
                entry[package.name] = {"data": [], "file": None}
        yield entry
    report("What a package did not write", refused)


def make_pairs(count, seed):
    for number in range(1, count + 1):
        maker = Maker(random.Random(f"{seed} pair {number}"), logical=0)
        writer = random_schema(maker)
        reader = maker.changed(writer) if maker.chance(0.95) else random_schema(Maker(maker.random, logical=0))
        text = json.dumps(to_json(writer))
        values = [maker.value(writer) for _ in range(3)]
        yield {
            "number": number,
            "writer": text,
            "reader": json.dumps(to_json(reader)),
            "data": [Fastavro(text).write(each).hex() for each in values],
        }


def report(title, counter):
    print(f"{title}: {sum(counter.values())}")
    for text, count in counter.most_common(40):
        print(f"  {count:6} {text}")


def outcome(action):
    try:
        return "value", tag(action())
    except RecursionError:
        return "error", "RecursionError"
    except Exception as error:
        return "error", f"{type(error).__name__}: {error}"


def check_data(directory):
    """The packages have to read from Pharo what they read from themselves."""
    wrong, counts = [], collections.Counter()
    for entry, pharo in zip(lines(directory / "data.jsonl"), lines(directory / "data-pharo.jsonl"), strict=True):
        text = entry["schema"]
        for package in PACKAGES:
            own, reader = entry[package.name], package(text)
            for expected, written in zip(own["data"], pharo["data"], strict=True):
                first, second = (outcome(lambda each=each: reader.read(bytes.fromhex(each))) for each in (expected, written))
                counts[f"{package.name} reads a value of Pharo"] += 1
                # Two errors can differ, because the entries of a map have no order.
                if first != second and (first[0], second[0]) != ("error", "error"):
                    wrong.append((entry["number"], f"{package.name}: {second} instead of {first}", text))
            first, second = (outcome(lambda each=each: reader.read_file(bytes.fromhex(each))) for each in (own["file"], pharo["file"]))
            if first[0] == "error":
                # avro writes the definition of a fixed twice when it is a decimal, and refuses that schema.
                counts[f"{package.name} cannot read its own file"] += 1
                pharo["problems"] = [each for each in pharo["problems"] if f"{package.name} file" not in each]
            else:
                counts[f"{package.name} reads a file of Pharo"] += 1
                if first != second:
                    wrong.append((entry["number"], f"{package.name} file: {second} instead of {first}", text))
        for problem in pharo["problems"]:
            wrong.append((entry["number"], problem, text))
        # avro writes {"type":"int"} for a type with a logical type, where the specification asks for "int".
        canonical = fastavro.schema.to_parsing_canonical_form(json.loads(text))
        fingerprint = fastavro.schema.fingerprint(canonical, "CRC-64-AVRO")
        if (canonical, fingerprint) == (pharo["canonical"], pharo["fingerprint"]):
            counts["fastavro has the same canonical form and fingerprint as Pharo"] += 1
        else:
            wrong.append((entry["number"], f"canonical form: {pharo['canonical']} instead of {canonical}", text))
        reader = Fastavro(text)
        if contains_itself(reader.schema):
            # fastavro does not end for some of these when it looks for the type of a value, and that stops the process.
            counts["The JSON form of a schema that contains itself is not given to fastavro"] += len(pharo["json"])
            continue
        for expected, written in zip(entry["fastavro"]["data"], pharo["json"], strict=True):
            kind, value = outcome(lambda: reader.read(bytes.fromhex(expected)))
            own = outcome(lambda: json.loads(reader.write_json(reader.read(bytes.fromhex(expected)))))
            if own == outcome(lambda: json.loads(written)):
                counts["fastavro writes the same JSON form as Pharo"] += 1
            elif own[0] == "error" or outcome(lambda: reader.read_json(json.dumps(own[1])))[0] == "error":
                counts["fastavro cannot read its own JSON form"] += 1
            elif outcome(lambda: reader.read_json(written)) == (kind, value):
                counts["fastavro reads the JSON form of Pharo"] += 1
            else:
                wrong.append((entry["number"], f"fastavro JSON: {written} instead of {own[1]}", text))
    report("Values and files", counts)
    return wrong


def contains_itself(schema, around=()):
    """Whether a record is used inside its own fields. fastavro gives each name with its namespace."""
    if isinstance(schema, str):
        return schema in around
    if isinstance(schema, list):
        return any(contains_itself(each, around) for each in schema)
    if schema["type"] == "record":
        return any(contains_itself(field["type"], (*around, schema["name"])) for field in schema["fields"])
    return any(contains_itself(schema[key], around) for key in ("items", "values") if key in schema)


def check_pairs(directory):
    """Pharo has to say what at least one package says, and there has to be a reason why the other one differs."""
    wrong, counts = [], collections.Counter()
    for entry, pharo in zip(lines(directory / "pairs.jsonl"), lines(directory / "pairs-pharo.jsonl"), strict=True):
        texts = entry["writer"], entry["reader"]
        writer, reader = (Avro(text) for text in texts)
        can_read = False
        try:
            checker = avro.compatibility.ReaderWriterCompatibilityChecker()
            answer = checker.get_compatibility(reader.schema, writer.schema).compatibility
            can_read = answer is avro.compatibility.SchemaCompatibilityType.compatible
            if can_read == pharo["canRead"]:
                counts[f"avro and Pharo say {'yes' if can_read else 'no'}"] += 1
            else:
                wrong.append((entry["number"], f"avro says {can_read}, Pharo {pharo['reasons']}", *texts))
        except RecursionError:
            counts["avro finds no end"] += 1
        for content, result in zip(entry["data"], pharo["results"], strict=True):
            reasons = []
            for package in PACKAGES:
                writer, reader = (package(text) for text in texts)
                kind, theirs = outcome(lambda: writer.read(bytes.fromhex(content), reader))
                if same(kind, theirs, result, package is Avro):
                    counts[f"{package.name} and Pharo {'read the same value' if kind == 'value' else 'refuse the value'}"] += 1
                else:
                    reasons.append(reason_of(package, kind, theirs, texts[1], can_read, result) or f"{package.name}: {kind} {theirs}")
            if all(each in REASONS for each in reasons):
                counts.update(reasons)
            else:
                wrong.append((entry["number"], f"{reasons}, Pharo: {result}", *texts))
    report("Pairs of schemas", counts)
    return wrong


REASONS = {
    "avro knows no aliases when it reads",
    "avro knows no default of an enum when it reads",
    "avro refuses a value although it says that it can read every value",
    "avro reads no string as bytes, and no bytes as a string",
    "avro takes the string or the bytes of a union although the other one comes first",
    "avro does not look into a union when it compares types",
    "avro converts no number and no string in an array or map",
    "avro does not compare the types of the items of an empty array or map",
    "fastavro fails with a TypeError of its own",
    "fastavro does not compare the sizes of a fixed that is used a second time",
}


def reason_of(package, kind, theirs, reader, can_read, result):
    """What a package does not do when it reads, although the specification asks for it, or nothing."""
    if package is Fastavro:
        if str(theirs).startswith("TypeError: "):
            return "fastavro fails with a TypeError of its own"
        if kind == "value" and "for the writer, and" in str(result.get("error")) and "[]" in json.dumps(theirs):
            return "fastavro does not compare the sizes of a fixed that is used a second time"
        return None
    if '"aliases"' in reader:
        return "avro knows no aliases when it reads"
    if kind == "error" and "not present in Reader's Schema" in theirs:
        return "avro knows no default of an enum when it reads"
    if kind == "error" and can_read:
        return "avro refuses a value although it says that it can read every value"
    if kind == "error" and re.search('Writer\'s Schema: "(string|bytes)"\nReader\'s Schema: "(string|bytes)"', theirs):
        return "avro reads no string as bytes, and no bytes as a string"
    if kind == "error" and "Schemas do not match" in theirs and "[\n" in theirs:
        return "avro does not look into a union when it compares types"
    if kind == "error" and "Schemas do not match" in theirs and re.search('"type": "(array|map)",\n +"(items|values)": "(int|long|float|string|bytes)"', theirs):
        return "avro converts no number and no string in an array or map"
    if kind == "value" and takes_other_branch(theirs, result, json.loads(reader)):
        return "avro takes the string or the bytes of a union although the other one comes first"
    if kind == "value" and "error" in result and "[]" in json.dumps(theirs):
        return "avro does not compare the types of the items of an empty array or map"
    return None


def takes_other_branch(theirs, result, reader):
    """Whether the package kept a string or bytes, where Pharo took the first branch: that is bytes, or a string, which has to be UTF-8."""
    bytes_first, string_first = has_union(reader, "bytes", "string"), has_union(reader, "string", "bytes")
    if "error" in result:
        return string_first and "UTF-8" in result["error"]
    kept = {"int"} | ({"string"} if bytes_first else set()) | ({"bytes"} if string_first else set())
    return is_same(theirs, result["value"], kept)


def same(kind, theirs, result, is_avro):
    """avro reads an int as an int when the reader has a float, and fastavro makes a float of it."""
    if kind == "error" or "error" in result:
        return kind == "error" and "error" in result
    return is_same(theirs, result["value"], {"int"} if is_avro else set())


def is_same(theirs, ours, kept):
    """Whether the values are equal, or differ only because the package keeps a value of a type in kept as it was written."""
    if theirs == ours:
        return True
    if isinstance(theirs, list) and isinstance(ours, list):
        return len(theirs) == len(ours) and all(is_same(*each, kept) for each in zip(theirs, ours))
    if isinstance(theirs, dict) and isinstance(ours, dict):
        return theirs.keys() == ours.keys() and all(is_same(theirs[key], ours[key], kept) for key in ours)
    if isinstance(theirs, int) and not isinstance(theirs, bool) and isinstance(ours, dict):
        return "int" in kept and tag(float(theirs)) == ours
    if isinstance(theirs, dict) and isinstance(ours, str):
        return "bytes" in kept and theirs == {"bytes": ours.encode().hex()}
    if isinstance(theirs, str) and isinstance(ours, dict):
        return "string" in kept and ours == {"bytes": theirs.encode().hex()}
    return False


def has_union(schema, first, second):
    """Whether a union in the schema has the one type, and the other one after it."""
    if isinstance(schema, dict):
        return any(has_union(each, first, second) for each in schema.values())
    if not isinstance(schema, list):
        return False
    if first in schema and second in schema[schema.index(first) :]:
        return True
    return any(has_union(each, first, second) for each in schema)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["make", "check"])
    parser.add_argument("directory", type=pathlib.Path)
    parser.add_argument("--count", type=int, default=20000)
    parser.add_argument("--seed", type=int, default=1)
    options = parser.parse_args()
    if options.command == "make":
        options.directory.mkdir(parents=True, exist_ok=True)
        write_lines(options.directory / "data.jsonl", make_data(options.count, options.seed))
        write_lines(options.directory / "pairs.jsonl", make_pairs(options.count, options.seed))
        return None
    wrong = check_data(options.directory) + check_pairs(options.directory)
    for parts in wrong[:20]:
        print("\n".join(str(part)[:1500] for part in parts), end="\n\n")
    print(f"{len(wrong)} differences without a reason")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
