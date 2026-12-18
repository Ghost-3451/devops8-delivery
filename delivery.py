import argparse
from pathlib import Path

import yaml


def calculate(zone: str, weight: int) -> int:
    if weight <= 0:
        raise ValueError("Weight must be positive")
    if weight > 30:
        raise ValueError("Maximum weight is 30 kg")

    rates = yaml.safe_load(Path(__file__).with_name("rates.yml").read_text(encoding="utf-8"))
    if zone not in rates:
        raise ValueError("Unknown zone")

    rate = rates[zone]
    return rate["base"] + weight * rate["per_kg"]


def main() -> None:
    parser = argparse.ArgumentParser(description="Delivery price in RUB")
    parser.add_argument("zone", choices=("city", "region"))
    parser.add_argument("weight", type=int, help="Weight in kg (1-30)")
    args = parser.parse_args()
    try:
        price = calculate(args.zone, args.weight)
    except ValueError as exc:
        parser.error(str(exc))
    print(f"{price} RUB")


if __name__ == "__main__":
    main()
