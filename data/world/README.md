# data/world

`countries.json` — países, regiões e indicadores da criação de empresa.

**Status: provisório.** Todos os valores são regras de gameplay arredondadas e fictícias (`data_status: provisional_gameplay_rules`).
Não são estatísticas oficiais e não têm fonte externa. Quando houver fonte real, cada indicador deve ganhar `source`, `year`,
`currency`, `unit` e metodologia, e o `data_status` passa a `sourced`. A interface mostra o aviso de `notice` junto dos indicadores.

Esquema (versão 1): `indicators[]` (id, label, icon, kind, min, max, unit?, scale?), `continents[]`, `countries[]` →
`regions[]` → `values{indicator_id: número}`. Níveis (`kind: level`) vão de 1 a 5 e usam `scales`.
