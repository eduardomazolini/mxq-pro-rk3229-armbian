# TV box "MXQ PRO 5G 4K" (RK3229) no Armbian: cartão, Wi-Fi e notas de campo

> **English, in short:** field notes and small tools for a generic Rockchip **RK3229** TV box (silkscreen "MXQ PRO 5G 4K", raw NAND, 1 GB RAM, SSV6006C Wi-Fi).
> The stock Armbian `rk322x-box` image gave **no sign of life** on this NAND-only unit, as the official procedure (Multitool "Jump Start" or "Erase flash") predicts; booting from SD works, without touching the NAND, with the first 32768 sectors taken from the Multitool (a workaround).
> The out-of-tree `ssv6x5x` driver ([cdhigh/armbian_sv6256p](https://github.com/cdhigh/armbian_sv6256p)) works on this 32-bit SoC: see [issue #9](https://github.com/cdhigh/armbian_sv6256p/issues/9). Text below is in Portuguese.

Notas de **uma unidade** testada em dezembro de 2026. Nada aqui é "o caminho oficial": é o que funcionou, com o que está comprovado separado do que é hipótese.

## Estado

| Assunto | Estado |
|---|---|
| Armbian por cartão SD (imagem oficial `rk322x-box`) | **não deu sinal de vida** com a NAND intacta (sem HDMI, LED ou link de rede); esperado, segundo o procedimento oficial (Multitool: Jump Start ou Erase flash) |
| Armbian por cartão SD com o loader do Multitool | **sobe** (contorno sem gravar na NAND, [docs/boot-por-cartao.md](docs/boot-por-cartao.md)) |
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
- [`tools/fazer-cartao-hibrido.py`](tools/fazer-cartao-hibrido.py): transforma as imagens originais (`.img.xz` do Armbian e do Multitool) na imagem híbrida, sem root, e pode gravar no cartão.
- [`tools/compilar-driver-no-cartao.sh`](tools/compilar-driver-no-cartao.sh): compila no PC (compilação cruzada) o driver Wi-Fi para o kernel que já está instalado num cartão pronto e grava o `.ko` no cartão. **Ainda não testado de ponta a ponta** (a sintaxe e as dependências foram conferidas).
- [`tools/dt2txt.py`](tools/dt2txt.py): converte `/proc/device-tree` do Android em texto.
- [`templates/`](templates/): arquivos de exemplo (MAC próprio, SSH por chave, rotas por origem, serviço do Multitool). Todos com valores de exemplo.

## Wi-Fi: manter o driver a cada kernel

O kernel não tem interface estável para módulos: um `.ko` só carrega no kernel exato para o qual foi compilado (o *vermagic* inclui a versão). O `ssv6051` do Armbian é compilado junto com o kernel; o `ssv6x5x` é de fora, então alguém precisa compilá-lo a cada kernel novo.

- No `current`, o `rk322x-config` **não** trata o Wi-Fi (a escolha e o blacklist só valem no kernel legado 4.4); o blacklist do `ssv6051` é manual.
- O pacote de cabeçalhos do Armbian compila ferramentas na própria caixa ao configurar: nesta unidade, instalar `dkms` + cabeçalhos + `build-essential` levou ~13 min 40 s num cartão SD (Cortex-A7 ×4, 1 GB de RAM). O `full-upgrade` para um kernel novo levou ~10 min 48 s.
- O nome da interface do cabo muda entre kernels (`end0` → `eth0`); use `match: name: "e*"` no netplan.

## O que **não** tem aqui, de propósito

Imagens do Armbian e do Multitool, firmware do Android, módulos compilados (`.ko`) e o firmware do Wi-Fi: baixe das fontes originais. Também não há MAC, número de série, endereços de rede nem senhas de nenhuma unidade.

## Contribuições para os projetos de origem

- Driver do Wi-Fi: relato de compatibilidade e notas de compilação cruzada em [cdhigh/armbian_sv6256p#9](https://github.com/cdhigh/armbian_sv6256p/issues/9).
- Armbian e Multitool: **nada a pedir**; o procedimento para NAND já está documentado pelo mantenedor. O que este repositório acrescenta é o contorno que não grava na NAND.

## Licença

MIT, para os scripts e textos deste repositório. Os projetos citados têm as suas próprias licenças.
