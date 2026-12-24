"""Tests of the random schemas, for what a comparison with one seed may not meet."""

import random
import unittest

from schemas import Field, Maker, Node, heights, is_valid
from values import Branch


def record(name, *types):
    return Node("record", name=name, fields=[Field(f"f{index}", each) for index, each in enumerate(types)])


def union(*branches):
    return Node("union", branches=list(branches))


class SchemasTest(unittest.TestCase):
    def test_changed_enum_has_each_symbol_once(self):
        maker = Maker(random.Random(1))
        node = Node("enum", name="E", symbols=["S0", "S1"])
        for _ in range(1000):
            maker.change_enum(node)
            self.assertEqual(len(set(node.symbols)), len(node.symbols))

    def test_records_that_need_each_other_have_no_end(self):
        first, second = record("A"), record("B")
        choice = union(first, second)
        first.fields.append(Field("next", choice))
        second.fields.append(Field("next", choice))
        self.assertFalse(is_valid(choice))
        self.assertEqual(heights(choice), {})
        choice.branches.append(Node("null"))
        self.assertTrue(is_valid(choice))

    def test_a_value_ends_when_all_branches_are_records(self):
        end = record("End", Node("int"))
        long = record("Long")
        choice = union(long, end)
        long.fields.extend(Field(name, choice) for name in ("a", "b", "c"))
        self.assertTrue(is_valid(choice))
        maker = Maker(random.Random(1))
        for _ in range(100):
            maker.value(choice)
        value = maker.value(choice, 0)
        self.assertIsInstance(value, Branch)
        self.assertEqual(value.name, "End")


if __name__ == "__main__":
    unittest.main()
