import unittest

from delivery import calculate


class DeliveryTest(unittest.TestCase):
    def test_city(self):
        self.assertEqual(calculate("city", 3), 270)

    def test_region(self):
        self.assertEqual(calculate("region", 3), 510)

    def test_minimum_weight(self):
        self.assertEqual(calculate("city", 1), 190)

    def test_maximum_weight(self):
        self.assertEqual(calculate("region", 30), 2400)

    def test_zero_weight(self):
        with self.assertRaises(ValueError):
            calculate("city", 0)

    def test_negative_weight(self):
        with self.assertRaises(ValueError):
            calculate("city", -1)

    def test_overweight(self):
        with self.assertRaises(ValueError):
            calculate("city", 31)

    def test_unknown_zone(self):
        with self.assertRaises(ValueError):
            calculate("unknown", 3)


if __name__ == "__main__":
    unittest.main()
