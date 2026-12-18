# Hardware modular — mapa da proposta para o código atual

Proposta (conversa de planejamento): um produto = estrutura-base + componentes intercambiáveis, com consequências reais
(custo, consumo, temperatura, peso, autonomia). **Boa parte já existe**; este documento mapeia o que há e o que falta.

| Módulo proposto | Já existe | Lacuna |
|---|---|---|
| HardwareCatalog | `data/components.json` + `Components.gd` (eixos battery, display, camera, GPU... com `q`, `cost`, `power`, `cap`, `lvl`, exigências de chip/formato) | RAM e armazenamento como peças próprias; conectividade (Wi-Fi/5G/NFC) |
| CompatibilitySystem | `Components.part_blocker()` (pesquisa, formato, capacidades do chip) | mostrar o motivo no catálogo de forma comparável |
| HardwareStats | `Components.analysis()` + `Chips.thermal_cap()` | peso e temperatura estimados no painel; autonomia relativa preservada para categorias com bateria |
| DeviceAssembler | `DeviceModel` (aparência parametrizada por design) e **`DeviceExploded`** (visão técnica, v0.20) | notebook/relógio/console explodidos; peças 3D por componente (GLB) |
| MaterialSystem | `designs.json` (acabamentos, cores, cor livre) | materiais PBR nomeados vindos do Asset Forge |
| ProductDesigner | `ProductsPage` + Estúdio imersivo | comparar configurações lado a lado, salvar linhas de produto |
| ProductEconomy | `Economy.gd`, custo por peça (`cost`) | prévia de custo de fabricação por componente |
| ProductValidation | testes/lab (`Lab.gd`) | checagem antes da fabricação |

## Painel de engenharia (implementação inicial)
O estúdio apresenta peso estimado, temperatura sob carga sustentada e autonomia relativa quando aplicável. Peso e temperatura são indicadores comparativos derivados do formato, dimensões, acabamento, tiers das peças, consumo/TDP e capacidade térmica. São explicitamente estimativas e não alteram preço, qualidade, demanda ou simulação. A eficácia da refrigeração amplia a capacidade efetiva de dissipação separadamente do consumo elétrico do cooler, evitando tratar toda a energia auxiliar como calor líquido retido no aparelho.

## Regra de ouro
Nada de um modelo 3D por combinação: o 3D lê o **mesmo design** (`parts`, `specs`, `shape`...) que a simulação usa.
A visão técnica já segue isso (bateria mais grossa, nº de lentes e nomes de peças vêm do design). O modelo 3D nunca
carrega regra de preço, mercado ou economia.

## Fases sugeridas a partir daqui
1. **Estatísticas visíveis**: peso, autonomia e temperatura derivados de `parts`/`specs`, mostrados no Estúdio (sem mudar o balanceamento já testado).
2. **Peças como assets**: bateria, placa e módulos de câmera do `DeviceExploded` trocados por GLB aprovados no Asset Forge (`AssetCatalog`).
3. **Comparador** de duas configurações e **linhas de produto** salvas (campo novo no save com migração).
4. **Notebook** e demais categorias reaproveitando catálogo/compatibilidade; visão técnica para cada uma.
5. Compatibilidade e custo de fabricação por peça (mexe na economia: exige rodada do `bot_balance`).
