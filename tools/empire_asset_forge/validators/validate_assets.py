#!/usr/bin/env python3
"""Atalho para o CI: valida o catálogo de assets e sai com código != 0 se algum aprovado falhar."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import eaf  # noqa: E402

if __name__ == "__main__":
    sys.exit(eaf.main(["validate"] + sys.argv[1:]))
