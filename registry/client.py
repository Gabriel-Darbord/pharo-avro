"""The other side of the checks with a real registry: Confluent's client for Python.

    python client.py write TOPIC    writes the orders below, and registers their schemas
    python client.py read TOPIC     reads the topic, and compares it with the orders below

The environment says where the registry is: REGISTRY_URL, and for one with TLS and a password
REGISTRY_CA and REGISTRY_USER. The broker is at localhost:9092.

The first two orders have the schema order.avsc, and the last one has order-changed.avsc. Both
refer to customer.avsc and money.avsc, which are registered under subjects of their own.
AvroRealRegistryTestCase in Pharo has the same orders.
"""

import datetime
import decimal
import os
import pathlib
import sys
import uuid

from confluent_kafka import Consumer, Producer
from confluent_kafka.schema_registry import Schema, SchemaReference, SchemaRegistryClient
from confluent_kafka.schema_registry.avro import AvroDeserializer, AvroSerializer
from confluent_kafka.serialization import MessageField, SerializationContext

UTC = datetime.timezone.utc


def money(text, currency):
    return {"amount": decimal.Decimal(text), "currency": currency}


def orders(reading):
    """The keys and the orders. A record in a union is written with its name, and read without it."""

    def in_union(name, value):
        return value if reading else (name, value)

    return [
        ("a", {
            "id": uuid.UUID("0f8fad5b-d9cb-469f-a165-70867728950e"),
            "customer": {"name": "Ana", "address": {"street": "Rue de l'\u00c9glise 5", "city": "Li\u00e8ge"}},
            "placed": datetime.datetime(2026, 2, 28, 23, 59, 58, 123000, UTC),
            "delivery": datetime.date(2026, 3, 1),
            "lines": [
                {"item": "book", "count": 2, "price": money("12.50", "EUR")},
                {"item": "\u8336", "count": 1, "price": money("-0.01", "JPY")},
            ],
            "labels": {"gift": "yes", "paper": "blue"},
            "discount": in_union("shop.Money", money("1.00", "EUR")),
            "weight": 1.5,
        }),
        ("b", {
            "id": uuid.UUID("7c9e6679-7425-40de-944b-e07fc1f90ae7"),
            "customer": {"name": "", "address": {"street": "", "city": None}},
            "placed": datetime.datetime(1969, 12, 31, 23, 59, 59, 999000, UTC),
            "delivery": None,
            "lines": [],
            "labels": {},
            "discount": "half price",
            "weight": -0.25,
        }),
        ("a", {
            "id": uuid.UUID("00000000-0000-0000-0000-000000000001"),
            "customer": {"name": "Bo", "address": {"street": "Main Street", "city": "Oslo"}},
            "placed": datetime.datetime(2100, 1, 1, tzinfo=UTC),
            "delivery": datetime.date(1960, 2, 29),
            "lines": [{"item": "sand", "count": 5_000_000_000, "price": money("9999999.99", "EUR")}],
            "labels": {},
            "discount": 0.1,
            "channel": "shop",
        }),
    ]


def as_changed(order):
    """What a reader with the schema order-changed.avsc makes of an order."""
    changed = {"channel": "web", **order}
    changed.pop("weight", None)
    return changed


def schema(name, references=()):
    return Schema((pathlib.Path(__file__).parent / "schemas" / name).read_text(), "AVRO", list(references))


def registry():
    settings = {"url": os.environ["REGISTRY_URL"]}
    if "REGISTRY_CA" in os.environ:
        settings |= {"ssl.ca.location": os.environ["REGISTRY_CA"], "basic.auth.user.info": os.environ["REGISTRY_USER"]}
    return SchemaRegistryClient(settings)


def write(topic):
    client = registry()
    references = []
    for name in ["customer", "money"]:
        subject = f"{topic}-{name}"
        client.register_schema(subject, schema(f"{name}.avsc"))
        references.append(SchemaReference(f"shop.{name.capitalize()}", subject, 1))
    of_key = AvroSerializer(client, '"string"')
    first, changed = (AvroSerializer(client, schema(name, references)) for name in ["order.avsc", "order-changed.avsc"])
    producer = Producer({"bootstrap.servers": "localhost:9092"})
    for (key, order), of_value in zip(orders(False), [first, first, changed], strict=True):
        producer.produce(
            topic,
            of_value(order, SerializationContext(topic, MessageField.VALUE)),
            of_key(key, SerializationContext(topic, MessageField.KEY)),
            partition=0,
        )
    assert producer.flush(30) == 0, "a message was not sent"


def read(topic):
    client = registry()
    references = [SchemaReference(f"shop.{name.capitalize()}", f"{topic}-{name}", 1) for name in ["customer", "money"]]
    of_key, of_value = AvroDeserializer(client), AvroDeserializer(client)
    of_changed = AvroDeserializer(client, schema("order-changed.avsc", references))
    consumer = Consumer({"bootstrap.servers": "localhost:9092", "group.id": topic, "auto.offset.reset": "earliest"})
    consumer.subscribe([topic])
    wrong = 0
    for key, order in orders(True):
        message = consumer.poll(60)
        assert message is not None, "a message is missing"
        assert message.error() is None, message.error()
        context = SerializationContext(topic, MessageField.VALUE)
        for what, actual, expected in [
            ("key", of_key(message.key(), SerializationContext(topic, MessageField.KEY)), key),
            ("order", of_value(message.value(), context), order),
            ("order as changed", of_changed(message.value(), context), as_changed(order)),
        ]:
            if actual != expected:
                print(f"{what}: {actual}\ninstead of {expected}")
                wrong += 1
    consumer.close()
    print(f"{wrong} values of Pharo are wrong")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit({"write": write, "read": read}[sys.argv[1]](sys.argv[2]))
