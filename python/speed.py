"""Measure how long fastavro needs to write and read a file, and make the files that Pharo then reads.

    python speed.py DIRECTORY --count 1000000
    (AvroBenchmark on: 'DIRECTORY') run            in Pharo, with the package Avro-Comparison
"""

import argparse
import datetime
import pathlib
import random
import time

import fastavro

SCHEMA = {
    "type": "record",
    "name": "Order",
    "namespace": "org.example",
    "fields": [
        {"name": "id", "type": "long"},
        {"name": "customer", "type": "string"},
        {"name": "city", "type": ["null", "string"], "default": None},
        {"name": "paid", "type": "boolean"},
        {"name": "price", "type": "double"},
        {"name": "state", "type": {"type": "enum", "name": "State", "symbols": ["OPEN", "SENT", "CLOSED"]}},
        {"name": "items", "type": {"type": "array", "items": "int"}},
        {"name": "created", "type": {"type": "long", "logicalType": "timestamp-millis"}},
    ],
}


def records(count):
    choose = random.Random(1)
    start = datetime.datetime(2024, 1, 1, tzinfo=datetime.timezone.utc)
    for number in range(count):
        yield {
            "id": number,
            "customer": f"customer {choose.randrange(100000)}",
            "city": choose.choice([None, "Lyon", "Montréal", "København", "Nairobi"]),
            "paid": choose.random() < 0.8,
            "price": choose.randrange(100, 100000) / 100,
            "state": choose.choice(["OPEN", "SENT", "CLOSED"]),
            "items": [choose.randrange(10000) for _ in range(choose.randrange(4))],
            "created": start + datetime.timedelta(seconds=number * 30),
        }


def seconds(action):
    start = time.perf_counter()
    result = action()
    return time.perf_counter() - start, result


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("directory", type=pathlib.Path)
    parser.add_argument("--count", type=int, default=1000000)
    options = parser.parse_args()
    options.directory.mkdir(parents=True, exist_ok=True)
    values = list(records(options.count))
    schema = fastavro.parse_schema(SCHEMA)
    for codec in ("null", "deflate"):
        path = options.directory / f"orders-{codec}.avro"
        with open(path, "wb") as stream:
            taken, _ = seconds(lambda: fastavro.writer(stream, schema, values, codec))
        print(f"fastavro writes {codec}: {taken:.2f} s, {path.stat().st_size} bytes")
        with open(path, "rb") as stream:
            taken, count = seconds(lambda: sum(1 for _ in fastavro.reader(stream)))
        print(f"fastavro reads {codec}: {taken:.2f} s, {count} records")


if __name__ == "__main__":
    main()
