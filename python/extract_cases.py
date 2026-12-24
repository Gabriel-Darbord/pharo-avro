"""Take the cases out of the tests of the Python package avro, for the tests in Pharo.

    python extract_cases.py ../data/python/cases.json

The tests run as they are, and I watch what they ask of the package: each schema that is
parsed, each value that is written or read, each pair of schemas that is compared, with what
came back. All the tests have to pass, so that what came back is what they expect. A test that
asks for nothing I watch is listed too.
"""

import importlib.metadata
import io
import json
import os
import sys
import unittest
import uuid
import warnings

# One example is a random UUID. It has to be the same each time.
uuid.uuid4 = lambda: uuid.UUID("0f8fad5b-d9cb-469f-a165-70867728950e")

import avro.compatibility
import avro.io
import avro.schema

from values import tag

VERSION = "1.12.2"
cases = []
current = None
depth = 0


def text_of(schema):
    return None if schema is None else schema if isinstance(schema, str) else json.dumps(schema.to_json())


def watch(owner, name, describe):
    """Record each call that does not come from another call that I watch."""
    original = getattr(owner, name)

    def replacement(*arguments, **options):
        global depth
        if depth or current is None:
            return original(*arguments, **options)
        depth += 1
        try:
            return describe(original, *arguments, **options)
        finally:
            depth -= 1

    setattr(owner, name, replacement)


def record(kind, call, result, **details):
    case = {"test": current, "kind": kind, **details}
    limit = os.environ.get("AVRO_MAX_COLLECTION_ITEMS")
    if limit is not None:
        case["limit"] = int(limit)
    try:
        answer = call()
    except Exception as error:
        case["error"] = type(error).__name__
        cases.append(case)
        raise
    case.update(result(answer))
    cases.append(case)
    return answer


def parse(original, text, *arguments, **options):
    lenient = options.get("validate_enum_symbols") is False
    return record("parse", lambda: original(text, *arguments, **options), lambda schema: {}, schema=text, lenient=lenient)


def write(original, writer, value, encoder):
    start = encoder.writer.tell()

    def result(_):
        return {"bytes": encoder.writer.getvalue()[start:].hex()}

    return record("write", lambda: original(writer, value, encoder), result, schema=text_of(writer.writers_schema), value=tag(value))


def reading(kind, original, schemas, call, decoder):
    start = decoder.reader.tell()
    data = decoder.reader.getvalue()[start:]
    return record(
        kind,
        call,
        lambda value: {"value": tag(value), "size": decoder.reader.tell() - start},
        bytes=data.hex(),
        **schemas,
    )


def read(original, reader, decoder):
    if not isinstance(getattr(decoder, "reader", None), io.BytesIO) or len(decoder.reader.getvalue()) > 100000:
        return original(reader, decoder)
    schemas = {"schema": text_of(reader.writers_schema), "reader": text_of(reader.readers_schema)}
    return reading("read", original, schemas, lambda: original(reader, decoder), decoder)


def skip(original, reader, schema, decoder):
    return reading("skip", original, {"schema": text_of(schema)}, lambda: original(reader, schema, decoder), decoder)


def primitive(kind, schema):
    def describe(original, decoder):
        if not isinstance(decoder.reader, io.BytesIO) or len(decoder.reader.getvalue()) > 100000:
            return original(decoder)
        return reading(kind, original, {"schema": json.dumps(schema)}, lambda: original(decoder), decoder)

    return describe


def compare(original, checker, reader, writer, *arguments):
    def result(answer):
        compatible = answer.compatibility is avro.compatibility.SchemaCompatibilityType.compatible
        return {"compatible": compatible, "locations": sorted(answer.locations)}

    return record(
        "compatibility",
        lambda: original(checker, reader, writer, *arguments),
        result,
        reader=text_of(reader),
        schema=text_of(writer),
    )


def canonical(original, schema):
    return record("canonical", lambda: original(schema), lambda text: {"canonical": text}, schema=text_of(schema))


def fingerprint(original, schema, algorithm="CRC-64-AVRO"):
    return record(
        "fingerprint",
        lambda: original(schema, algorithm),
        lambda answer: {"fingerprint": bytes(answer).hex()},
        schema=text_of(schema),
        algorithm=algorithm,
    )


class Result(unittest.TestResult):
    silent = []

    def startTest(self, test):
        global current
        super().startTest(test)
        current = f"{type(test).__module__.split('.')[-1]}.{type(test).__name__}.{test._testMethodName}"
        self.before = len(cases)

    def stopTest(self, test):
        global current
        if len(cases) == self.before and current not in self.silent:
            self.silent.append(current)
        current = None
        super().stopTest(test)


def main(path):
    warnings.simplefilter("ignore")
    # The modules are imported first, because they parse their schemas without a test.
    from avro.test import test_compatibility, test_io, test_schema

    watch(avro.schema, "parse", parse)
    watch(avro.schema, "from_path", lambda original, *arguments: original(*arguments))
    test_compatibility.parse = avro.schema.parse
    watch(avro.io.DatumWriter, "write", write)
    watch(avro.io.DatumReader, "read", read)
    watch(avro.io.DatumReader, "skip_data", skip)
    watch(avro.io.BinaryDecoder, "read_long", primitive("read", "long"))
    watch(avro.io.BinaryDecoder, "read_bytes", primitive("read", "bytes"))
    watch(avro.io.BinaryDecoder, "skip_bytes", primitive("skip", "bytes"))
    watch(avro.io.BinaryDecoder, "skip_long", primitive("skip", "long"))
    watch(avro.compatibility.ReaderWriterCompatibilityChecker, "get_compatibility", compare)
    watch(avro.schema.Schema, "fingerprint", fingerprint)
    for owner in (avro.schema.CanonicalPropertiesMixin, avro.schema.Schema):
        if "canonical_form" in vars(owner):
            original = vars(owner)["canonical_form"].fget
            holder = type("Holder", (), {"get": staticmethod(original)})
            watch(holder, "get", canonical)
            owner.canonical_form = property(lambda schema, holder=holder: holder.get(schema))

    result = Result()
    unittest.defaultTestLoader.loadTestsFromModule(test_schema).run(result)
    unittest.defaultTestLoader.loadTestsFromModule(test_io).run(result)
    unittest.defaultTestLoader.loadTestsFromModule(test_compatibility).run(result)
    for test, trace in result.errors + result.failures:
        print(test, trace, file=sys.stderr)
    if not result.wasSuccessful():
        sys.exit("the tests of the package do not pass")

    unique = list({json.dumps(case, sort_keys=True): case for case in cases}.values())
    for number, case in enumerate(unique, 1):
        case["number"] = number
    with open(path, "w") as file:
        file.write(f'{{"package": "avro {VERSION}",\n"tests": {result.testsRun},\n"silent": {json.dumps(sorted(result.silent))},\n"cases": [\n')
        file.write(",\n".join(json.dumps(case, sort_keys=True) for case in unique))
        file.write("\n]}\n")
    print(f"{result.testsRun} tests, {len(unique)} cases, {len(result.silent)} tests without a case")


if __name__ == "__main__":
    if importlib.metadata.version("avro") != VERSION:
        sys.exit(f"the cases come from avro {VERSION}")
    main(sys.argv[1])
