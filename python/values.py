"""The values of Python as JSON that keeps their types, for the comparison with Pharo.

A value that JSON has not is an object with one key that names its type:

    {"float": "3ff0000000000000"}   the bits of a number of 64 bits
    {"bytes": "00ff"}               bytes, in hexadecimal
    {"map": [["key", value], ...]}  a map or a record, sorted by key
    {"decimal": "3.14"}             a decimal
    {"date": 1}                     days since 1970-01-01
    {"time": 1}                     microseconds since midnight
    {"timestamp": 1}                microseconds since 1970-01-01T00:00:00Z
    {"local": 1}                    the same for a time without a zone
    {"uuid": "..."}                 a UUID
    {"nulls": 1000}                 a list of more than 100 nulls
    {"nanos": 1}                    nanoseconds since 1970-01-01T00:00:00Z, when they are no whole microseconds
    {"duration": [1, 2, 3]}         months, days and milliseconds
    {"branch": ["int", value]}      a value of a union, with the name of its branch
"""

import datetime
import decimal
import struct
import uuid

EPOCH = datetime.datetime(1970, 1, 1)
UTC_EPOCH = EPOCH.replace(tzinfo=datetime.timezone.utc)
MICROSECOND = datetime.timedelta(microseconds=1)


class Branch:
    """A value of a union, with the branch that it is written as."""

    def __init__(self, index, name, value):
        self.index = index
        self.name = name
        self.value = value


class Special:
    """A value that the Python packages take in different forms, and its tagged form."""

    def __init__(self, avro, fastavro, tagged):
        self.avro = avro
        self.fastavro = fastavro
        self.tagged = tagged


def tag(value):
    if value is None or isinstance(value, (bool, int, str)):
        return value
    if isinstance(value, float):
        bits = struct.pack(">d", value).hex()
        return {"float": "nan" if value != value else bits}
    if isinstance(value, (bytes, bytearray)):
        return {"bytes": bytes(value).hex()}
    if isinstance(value, dict):
        return {"map": [[key, tag(value[key])] for key in sorted(value)]}
    if isinstance(value, list) and len(value) > 100 and set(map(type, value)) == {type(None)}:
        return {"nulls": len(value)}
    if isinstance(value, (list, tuple)):
        return [tag(each) for each in value]
    if isinstance(value, decimal.Decimal):
        return {"decimal": format(value, "f")}
    if isinstance(value, datetime.datetime):
        if value.tzinfo is None:
            return {"local": (value - EPOCH) // MICROSECOND}
        return {"timestamp": (value - UTC_EPOCH) // MICROSECOND}
    if isinstance(value, datetime.date):
        return {"date": value.toordinal() - EPOCH.toordinal()}
    if isinstance(value, datetime.time):
        seconds = (value.hour * 60 + value.minute) * 60 + value.second
        return {"time": seconds * 1000000 + value.microsecond}
    if isinstance(value, uuid.UUID):
        return {"uuid": str(value)}
    if isinstance(value, Branch):
        return {"branch": [value.name, tag(value.value)]}
    if isinstance(value, Special):
        return value.tagged
    raise TypeError(f"no tag for {type(value)}")


def untag(value):
    if isinstance(value, list):
        return [untag(each) for each in value]
    if not isinstance(value, dict):
        return value
    ((kind, content),) = value.items()
    if kind == "float":
        return float("nan") if content == "nan" else struct.unpack(">d", bytes.fromhex(content))[0]
    if kind == "bytes":
        return bytes.fromhex(content)
    if kind == "map":
        return {key: untag(each) for key, each in content}
    if kind == "nulls":
        return [None] * content
    if kind == "decimal":
        return decimal.Decimal(content)
    if kind == "date":
        return datetime.date.fromordinal(content + EPOCH.toordinal())
    if kind == "time":
        return (EPOCH + content * MICROSECOND).time()
    if kind == "timestamp":
        return UTC_EPOCH + content * MICROSECOND
    if kind == "local":
        return EPOCH + content * MICROSECOND
    if kind == "uuid":
        return uuid.UUID(content)
    raise TypeError(f"no value for {kind}")
