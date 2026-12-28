"""Exchange files with Pharo that are packed with snappy, bzip2 and xz.

    python exchange_files.py make DIRECTORY
    AVRO_FILES=DIRECTORY and the tests of Avro-Compression-Tests in Pharo
    python exchange_files.py check DIRECTORY

The first command writes files with fastavro. Beside each file CODEC-COUNT.avro there is a file
null-COUNT.avro with the same records, not packed. Pharo compares the two, and writes the records
to pharo-CODEC-COUNT.avro. The last command reads these files with fastavro.
"""

import argparse
import pathlib
import random
import sys

import fastavro

CODECS = ["snappy", "bzip2", "xz"]
COUNTS = [0, 1, 1000, 50000]
SCHEMA = {
    "type": "record",
    "name": "Reading",
    "fields": [
        {"name": "station", "type": "string"},
        {"name": "time", "type": "long"},
        {"name": "value", "type": "double"},
        {"name": "note", "type": ["null", "string"]},
        {"name": "raw", "type": "bytes"},
    ],
}


def readings(count):
    """The same records each time. Some bytes of them can be packed well, and others not at all."""
    maker = random.Random(count)
    return [
        {
            "station": f"station {maker.randrange(50)}",
            "time": 1_700_000_000_000 + number * 60_000,
            "value": maker.random() * 100,
            "note": maker.choice([None, "dry", "Gr\u00fc\u00dfe \u96e8"]),
            "raw": maker.randbytes(maker.randrange(20)),
        }
        for number in range(count)
    ]


def make(directory):
    directory.mkdir(parents=True, exist_ok=True)
    for count in COUNTS:
        for codec in ["null", *CODECS]:
            with open(directory / f"{codec}-{count}.avro", "wb") as file:
                fastavro.writer(file, SCHEMA, readings(count), codec=codec)


def check(directory):
    wrong = 0
    for codec in CODECS:
        for count in COUNTS:
            name = f"pharo-{codec}-{count}.avro"
            with open(directory / name, "rb") as file:
                reader = fastavro.reader(file)
                right = reader.codec == codec and list(reader) == readings(count)
            print(f"{name}: {'right' if right else 'WRONG'}")
            wrong += not right
    print(f"{wrong} files of Pharo are wrong")
    return 1 if wrong else 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["make", "check"])
    parser.add_argument("directory", type=pathlib.Path)
    options = parser.parse_args()
    return make(options.directory) if options.command == "make" else check(options.directory)


if __name__ == "__main__":
    sys.exit(main())
