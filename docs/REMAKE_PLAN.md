# Plano de evolução do remake

## Decisões fixas

- Godot 4.8, renderizador Compatibility e Android como plataforma prioritária.
- A branch main preserva o jogo anterior; o remake tem arquitetura e estado próprios.
- O código legado não é copiado diretamente. Regras e dados úteis são portados para o domínio canônico e documentados em docs/architecture/legacy-to-remake-map.md.
- Cada sistema pertence a uma camada única. Telas não implementam fórmulas; simulações não conhecem cenas nem arquivos.
- Só considerar uma fase concluída depois de CI completo, testes de integração e build executável verificáveis.

## Estado funcional atual

- Fundação de empresa, identidade, país/região e campanha persistente.
- Menu/boot, HUD Liquid Glass, departamentos e sede 3D demonstrativa.
- RH com contratação/demissão, férias, turnos, escalas 4×3/5×2/6×1/7×0 e cargas de 6/8/10/12 horas.
- Livro-caixa, folha, custos operacionais, marketing, fechamento mensal, tributação, reserva, ações e dividendos.
- Mercado por demanda, inventário de produtos acabados, empresas rivais e IA baseada em oportunidade.
- Pesquisa e desenvolvimento tecnológico.
- Studio de smartphones, avaliação de compatibilidade, cronograma, gastos de P&D e publicação automática ao concluir.
- Notícias, feedback de clientes e centro de releases.
- Central analítica em cinco grupos com mais de 35 gráficos renderizados a partir de snapshots reais do livro-caixa e estado diário.

O estado acima descreve implementação em andamento no ramo de integração; não representa aprovação automática nem a versão final de lançamento.

## Fases restantes, em ordem de dependência

### 1. Fechar a fatia de gestão
- Validar importação Godot, testes unitários, integração e APK Android no CI.
- Corrigir os defeitos revelados pela execução; não cancelar ou substituir jobs antes de concluírem.
- Validar cálculos do livro-caixa, folha, impostos, ratios, gráficos e round-trip de saves.
- Testar a central analítica em desktop e telas móveis com grandes séries históricas.

### 2. Portar o ecossistema de hardware
- Completar famílias de produtos: smartphones, tablets, notebooks, smartwatches e acessórios.
- Migrar os dados de componentes e estimativas do jogo anterior para catálogos versionados no remake.
- Conectar P&D, custo dos componentes, qualidade, produção, capacidade e inventário.

### 3. Produção industrial e logística
- Compras e fornecedores de componentes, lead time, contratos, preço e risco de falta.
- Estoque de matéria-prima e produtos acabados, lotes, qualidade, devoluções e desperdício.
- Fábricas, linhas, turnos, máquinas, manutenção, eficiência e consumo de recursos.
- Conectar cada fábrica à força de trabalho e à demanda do mercado.

### 4. Rede comercial
- Lojas com localização, aluguel, equipe, capacidade, estoque, preço, vendas, marketing local e despesas.
- Distribuição e logística entre fábricas, centros de armazenamento e lojas.
- Clientes, atendimento, reputação, concorrência local e sazonalidade.

### 5. Sede e mundo 3D
- Construção com grid, snap, posicionamento, rotação, colisão, orçamento, upgrade e demolição.
- Salas/setores que geram postos de trabalho e alteram produtividade/qualidade de vida.
- Bibliotecas de Blender integradas com registro de licença, LOD, colisões, materiais e orçamento mobile.
- Personagens com rotinas coerentes com turno, escala, ausência e tarefa atribuída.

### 6. Atualizações e proteção
- Manifesto com assinatura assimétrica verificável, versão, canal, notas, hash e compatibilidade.
- Transporte com retomada, validação e staged update; instalação Android só via instalador do sistema com autorização.
- Migração segura de saves, recuperação em falhas e testes de integridade.
- Segurança por camadas, sem prometer proteção absoluta contra engenharia reversa.

### 7. Balanceamento e release
- Simulações de campanhas longas, inflação, falência, crescimento, concorrência e cenários de dificuldade.
- Testes de desempenho em Eco/Equilibrado/Alto e orçamento de memória/GPU em Android.
- Testes de UI/toque, save/load, pause/resume, perda de rede, upgrade e compatibilidade.
- APK assinado de release e validação manual no aparelho do responsável.

## Métricas de qualidade

- Nenhum gráfico com números de exemplo apresentados como dados reais.
- Nenhuma operação financeira fora do EconomyLedger.
- Nenhuma mudança de jornada sem refletir em presença, fadiga, produtividade e folha.
- Nenhum produto vendido sem estoque entregue.
- Nenhuma fábrica/loja aparece como funcional sem custo, equipe, capacidade e efeito no fluxo econômico.
- Sem sistemas duplicados entre arquitetura legada e remake.
- Performance medida no dispositivo-alvo; não inferir FPS a partir de benchmarks de PC.

