# Fase 4 — Engenharia de hardware, vista técnica e SO (plano em partes)

Cada parte termina com testes passando, captura conferida e APK publicado antes da seguinte.

| Parte | Entrega | Mexe na economia? |
|---|---|---|
| 4A | **Vista técnica v2 do smartphone**: parafusos, conectores flex, antenas, USB-C, alto-falante, motor tátil, bobina de carga e legendas 2D ligadas às peças por linhas | Não |
| 4B | **Notebook modular** na vista técnica (tampa/base, tela e dobradiças, teclado e touchpad, placa-mãe, CPU/GPU, RAM/SSD, bateria, ventoinha e dissipador) reaproveitando as legendas da 4A | Não |
| 4C | **Estatísticas visíveis** no Estúdio: peso, autonomia, temperatura sustentada, prévia de custo por componente (BOM) e aviso de validação térmica/energética | Só exibe (sem mudar o balanceamento) |
| 4D | **Sistema operacional**: kernel, interface, segurança, loja de apps, ciclo de atualizações (OTA) e fidelidade da marca | Sim: save com migração e rodada do `bot_balance` |
| 4E | **Telas 3D acesas com o SO**: celulares, relógios e consoles das prateleiras com o papel de parede e a cor de destaque do SO do jogador | Não |

Regra de ouro (de `HARDWARE_MODULAR.md`): o 3D lê o mesmo design que a simulação usa; nunca carrega regra de preço ou mercado.
