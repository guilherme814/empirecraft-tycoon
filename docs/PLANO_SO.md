# Estúdio de Sistema Operacional — plano em partes (plano v3, Ferramenta 4 + Fase 5)

Objetivo: o SO deixa de ser uma página de botões soltos e vira uma mecânica central: 4 camadas
(Kernel, Interface, Segurança, Loja de apps), versões com atualizações OTA, fidelidade da marca e
o visual do SO nas telas dos aparelhos das lojas. Cada parte termina com testes, captura, versão e CI.

| Parte | Entrega | Economia / save |
|---|---|---|
| **1 (feita, 0.27.0)** | Página Sistema em abas (Arquitetura / Aparência); 4 camadas com nível nomeado, foco e módulos; painel "Efeito nos aparelhos" | Não muda: reusa foco e recursos |
| 2 | Central de SO e OTA: versões lançadas, patches de segurança, suporte a gerações antigas, fidelidade (clientes que voltam) | Sim: novo estado no save, migração, bot_balance |
| 3 | Laboratório de falhas do SO: bugs/patch, ligação com recall e reputação | Sim |
| 4 | Visual do SO nas telas 3D das lojas (celular, relógio, console) e prévia por categoria no Estúdio | Não |
| **5 (feita, 0.28.0)** | Licenciar o SO para outras marcas (royalties) e versões do SO sem teto | Sim: sem migração (campos opcionais) |

Regras: texto em português; nada de cópia de marcas; saves antigos abrem sem mudança (Parte 1 não altera o save).
