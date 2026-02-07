#!/usr/bin/env python3
"""
Utility script to sync category templates from apps/web/docs/Home Expenses.xlsx into apps/web/src/data/category-blueprints.json.
"""

from __future__ import annotations

import json
import pathlib
import re
from typing import Any, Iterable

import openpyxl


def slugify(value: str) -> str:
  value = value.strip().lower()
  value = re.sub(r"[^a-z0-9]+", "-", value)
  value = re.sub(r"-+", "-", value)
  return value.strip("-")


def main() -> None:
  workbook = openpyxl.load_workbook("apps/web/docs/Home Expenses.xlsx", data_only=True)
  sheet = workbook.active
  rows: Iterable[tuple[Any, ...]] = sheet.iter_rows(values_only=True)  # type: ignore[assignment]
  months = {"JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"}

  mode: str | None = None
  current_group: str | None = None
  categories: list[dict[str, str]] = []

  for raw_row in rows:
    row = tuple(cell.strip() if isinstance(cell, str) else cell for cell in raw_row)
    label = row[1] if len(row) > 1 else None
    if isinstance(label, str):
      label = label.strip()
    if not label:
      continue

    upper = label.upper()
    if upper in {"HOME BUDGET", "REVENUE"}:
      continue
    if upper == "INCOME":
      mode = "INCOME"
      current_group = "Income"
      continue
    if upper == "EXPENSES":
      mode = "EXPENSE"
      current_group = None
      continue
    if upper == "TOTAL":
      continue

    if any(isinstance(cell, str) and cell.strip().upper() in months for cell in row[2:15]):
      if mode == "EXPENSE":
        current_group = label.strip()
      continue

    if not mode:
      continue

    group = current_group or ("Income" if mode == "INCOME" else "General")
    categories.append(
      {"key": slugify(f"{mode}-{label}"), "name": label, "kind": mode, "group": group}
    )

  output = pathlib.Path("apps/web/src/data/category-blueprints.json")
  output.write_text(json.dumps(categories, indent=2))
  print(f"Wrote {len(categories)} categories to {output}")


if __name__ == "__main__":
  main()
