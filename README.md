# TV box "MXQ PRO 5G 4K" (RK3229) no Armbian: cartão, Wi-Fi e notas de campo

> **English, in short:** field notes and small tools for a generic Rockchip **RK3229** TV box (silkscreen "MXQ PRO 5G 4K", raw NAND, 1 GB RAM, SSV6006C Wi-Fi).
> The stock Armbian `rk322x-box` image gave **no sign of life** on this unit; booting from SD works with the first 32768 sectors taken from the Multitool (a workaround, root cause unknown).
> The out-of-tree `ssv6x5x` driver ([cdhigh/armbian_sv6256p](https://github.com/cdhigh/armbian_sv6256p)) works on this 32-bit SoC: see [issue #9](https://github.com/cdhigh/armbian_sv6256p/issues/9). Text below is in Portuguese.

Notas de **uma unidade** testada em dezembro de 2026. Nada aqui é "o caminho oficial": é o que funcionou, com o que está comprovado separado do que é hipótese.

## Estado

| Assunto | Estado |
|---|---|
| Armbian por cartão SD (imagem oficial `rk322x-box`) | **não deu sinal de vida** nesta unidade (sem HDMI, LED ou Caps Lock); causa **desconhecida** (falta console serial) |
| Armbian por cartão SD com o loader do Multitool | **sobe** (contorno, [docs/boot-por-cartao.md](docs/boot-por-cartao.md)) |
| Cabo (PHY interno, 100 Mbit/s) | funciona, ~94 Mbit/s no iperf3 |
| Wi-Fi SSV6006C (driver `ssv6x5x`, compilado à parte) | funciona: 5 GHz ~62 Mbit/s (envia) e ~69 (recebe), 2,4 GHz ~42 ([docs/wifi-ssv6x5x.md](docs/wifi-ssv6x5x.md)) |
| HDMI, GPU (lima), VPU, RGA, IR, áudio HDMI/SPDIF | módulos carregam; HDMI com imagem; o resto **não foi testado em uso** |
| RTC (HYM8563) | **provavelmente ausente** (barramento vazio, [docs/hardware.md](docs/hardware.md)) |
| NAND de 8 GB | sem driver no mainline: o Armbian fica no cartão; o Android da NAND continua intacto |
| Bluetooth | não identificado |

## O que tem aqui

- [`docs/boot-por-cartao.md`](docs/boot-por-cartao.md): o que se sabe sobre o boot, o contorno e como ajudar a achar a causa.
- [`docs/wifi-ssv6x5x.md`](docs/wifi-ssv6x5x.md): Wi-Fi com compilação cruzada, pegadinhas e medições.
- [`docs/multitool-ssh.md`](docs/multitool-ssh.md): Multitool com rede e SSH por chave (para ler a NAND sem tela).
- [`docs/hardware.md`](docs/hardware.md): levantamento do hardware (dados do modelo).
- [`tools/montar-imagem.py`](tools/montar-imagem.py): monta a imagem híbrida a partir das imagens originais, sem root.
- [`tools/dt2txt.py`](tools/dt2txt.py): converte `/proc/device-tree` do Android em texto.
- [`templates/`](templates/): arquivos de exemplo (MAC próprio, SSH por chave, rotas por origem, serviço do Multitool). Todos com valores de exemplo.

## O que **não** tem aqui, de propósito

Imagens do Armbian e do Multitool, firmware do Android, módulos compilados (`.ko`) e o firmware do Wi-Fi: baixe das fontes originais. Também não há MAC, número de série, endereços de rede nem senhas de nenhuma unidade.

## Contribuições para os projetos de origem

- Driver do Wi-Fi: relato de compatibilidade e notas de compilação cruzada em [cdhigh/armbian_sv6256p#9](https://github.com/cdhigh/armbian_sv6256p/issues/9).
- Armbian (tópico CSC do rk322x) e Multitool: em preparação; só vão depois de validar o que é caminho oficial e o que é atalho.

## Licença

MIT, para os scripts e textos deste repositório. Os projetos citados têm as suas próprias licenças.
