# Assets

Modelos (GLB), materiais, texturas, áudio e fontes. Todo asset de terceiros tem origem, autor, licença e data registrados em assets/licenses/.

## Como registrar um asset baixado

1. Baixe pelo navegador (CC0 de preferência) e salve também o texto da licença da página/pacote.
2. Rode, por exemplo:
   `python3 -I tools/assets/intake.py --file cadeira.glb --id polyhaven_cadeira --kind model --author "Poly Haven" --source-url https://polyhaven.com/a/... --license CC0-1.0 --license-file LICENSE.txt --dest assets/models/office --used-in "escritório aberto"`
3. O comando copia arquivo e licença, calcula o SHA-256 e atualiza `assets/licenses/registry.json` e `registry.csv`.
4. `python3 -I tools/assets/validate_registry.py` confere tudo; o CI reprova se algum arquivo mudar depois do registro.

Originais ficam em `assets/source/` (só se a licença permitir redistribuir) e as versões otimizadas em `assets/production/`.
