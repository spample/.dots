"""Local queries for the Apps tab. No shell or network access here."""

import ast
import operator
import re
from decimal import Decimal, localcontext
from urllib.parse import quote_plus

ENGINES = {
    "g": "https://www.google.com/search?q=",
    "yt": "https://www.youtube.com/results?search_query=",
    "gh": "https://github.com/search?q=",
}
OPERATORS = {
    ast.Add: operator.add,
    ast.Sub: operator.sub,
    ast.Mult: operator.mul,
    ast.Div: operator.truediv,
    ast.Mod: operator.mod,
}
# Factors relative to the first unit in each group.
UNITS = [
    {
        "m": "1",
        "km": "1000",
        "cm": ".01",
        "mm": ".001",
        "mi": "1609.344",
        "ft": ".3048",
        "in": ".0254",
        "yd": ".9144",
    },
    {"kg": "1", "g": ".001", "lb": ".45359237", "oz": ".028349523125"},
    {"s": "1", "min": "60", "h": "3600", "day": "86400"},
]


def calculate(expression):
    def visit(node):
        if isinstance(node, ast.Constant) and type(node.value) in (int, float):
            return Decimal(ast.get_source_segment(expression, node))
        if isinstance(node, ast.UnaryOp) and isinstance(node.op, (ast.UAdd, ast.USub)):
            return (-1 if isinstance(node.op, ast.USub) else 1) * visit(node.operand)
        if isinstance(node, ast.BinOp) and type(node.op) in OPERATORS:
            return OPERATORS[type(node.op)](visit(node.left), visit(node.right))
        raise ValueError

    return visit(ast.parse(expression, mode="eval").body)


def convert(value, source, target):
    if (source, target) == ("c", "f"):
        return value * 9 / 5 + 32
    if (source, target) == ("f", "c"):
        return (value - 32) * 5 / 9
    for units in UNITS:
        if source in units and target in units:
            return value * Decimal(units[source]) / Decimal(units[target])
    raise ValueError


def query(text):
    """Return (action, value) for a recognized query, or None for app search."""
    prefix, _, terms = text.partition(" ")
    if prefix in ENGINES and terms.strip():
        return "url", ENGINES[prefix] + quote_plus(terms.strip())
    if re.fullmatch(r"#[0-9a-fA-F]{6}", text):
        return "color", text
    units = re.fullmatch(
        r"([+-]?(?:\d+\.?\d*|\.\d+))\s*([a-z]+)\s+to\s+([a-z]+)", text.lower()
    )
    if not units and not text.startswith("="):
        return None
    if len(text) > 160:
        return "error", "Expression too long"
    try:
        with localcontext() as ctx:
            ctx.prec = 16
            if units:
                value, source, target = units.groups()
                result = convert(Decimal(value), source, target)
            else:
                expression = text[1:].strip()
                if not re.fullmatch(r"[0-9.+*/%() \-]+", expression):
                    raise ValueError
                result = calculate(expression)
            return "copy", format(result.normalize(), "f")
    except (ArithmeticError, SyntaxError, ValueError):
        return "error", "Check the calculation or units"
