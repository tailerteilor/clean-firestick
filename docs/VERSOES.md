# Versões e modelos

O que vale é a versão do **sistema** (Fire OS / Android SDK), não o nome comercial: o mesmo modelo recebe
atualizações ao longo dos anos. O `01-diagnostico.sh` mostra a sua.

| Fire OS | Base Android (SDK) | Limpeza | Tailscale | DNS privado | Observações |
|---|---|---|---|---|---|
| 5.x | 5.1 (22) | ✅ | ❌ | ❌ | Aparelhos de 2014–2017. "Opções do desenvolvedor" ficam direto no menu. Sem `cmd package`: o script assume `com.amazon.tv.launcher`. |
| 6.x | 7.1 (25) | ✅ | ❌ | ❌ | O app atual do Tailscale exige Android 8. Para filtrar DNS, configure o NextDNS **no roteador**. |
| 7.x | 9 (28) | ✅ | ✅ | ✅ | **Versão testada** (Fire TV Stick 3ª geração, Fire OS 7.7.1.8). Opções do desenvolvedor ocultas: 7 cliques no nome do aparelho em "Sobre". |
| 8.x | 11 (30) | ✅ | ✅ | ✅ | Mesma lógica. Alguns nomes de pacotes mudam: use a descoberta (AGENTS.md §3). |
| Vega OS | — (Linux) | ❌ | ❌ | ❌ | Aparelhos novos da Amazon sem apps Android nem ADB tradicional. Fora do escopo. |

## Diferenças que importam

- **Opções do desenvolvedor**: nas versões novas ficam escondidas (Configurações → Minha Fire TV → Sobre → 7 cliques no nome do aparelho).
- **Pacotes "protegidos"**: a Amazon impede desativar alguns (ex.: o serviço principal de atualização). O script mostra "protegido" e segue. É normal.
- **Resolução da tela**: a maioria é 1920x1080 na interface. Para `tela.sh toque`, confira com `tela.sh tamanho`.
- **Memória**: modelos de 1 GB (Stick 3ª ger., Lite) são os que mais se beneficiam da limpeza; os de 2 GB (4K/4K Max) travam menos.

## Contribuindo com o catálogo

Testou num modelo diferente? Abra um PR com as linhas novas em `catalogo/categorias.tsv` e diga o modelo e a versão
do Fire OS em que testou. Nunca inclua dados pessoais (IP, IDs, nomes de aparelhos).
