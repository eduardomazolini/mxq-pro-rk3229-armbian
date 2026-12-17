# Boot por cartão SD na MXQ PRO (RK3229, só NAND)

## O que está comprovado

1. A caixa tem **NAND bruta** (`rknand`, FTL proprietário da Rockchip) com o Android e o loader do fabricante. Não há eMMC (o controlador existe, o chip não: `Failed to initialize a non-removable card` no `dmesg`). O mainline não tem driver para essa NAND, então o Linux vive no **cartão SD**.
2. A imagem oficial `rk322x-box` do Armbian (26.11.0-trunk.137, kernel 6.18.64) **tem** U-Boot mainline: `U-Boot SPL 2026.04` no idbloader (setor 64) e o `u-boot.itb` no setor 512, como o `write_uboot_platform` da família rockchip do `armbian/build` grava. Mesmo assim, **nesta unidade**, com o Android intacto na NAND e o cartão inserido, ela **não deu nenhum sinal de vida** (sem imagem, sem LED, sem Caps Lock num teclado USB).
3. Com o cartão montado como abaixo, a **mesma raiz do Armbian sobe** (HDMI, cabo, SSH). O idbloader do Multitool é maior que o do Armbian e traz a verificação RSA do miniloader da Rockchip; os dois têm a mesma string de DDR (`DDR Version V1.11 20200910`).

## O que a documentação oficial já diz

O post do mantenedor da família rk322x no fórum do Armbian (tópico "CSC Armbian for RK322x TV box boards", cópia pública do Internet Archive de 06/10/2026) trata este caso:

- Caixas com **NAND** são as mais difíceis: o mainline não acessa a NAND, e o loader de fábrica fica na NAND.
- Para rodar o Armbian por cartão numa caixa de fábrica, o procedimento oficial é usar o **Multitool**: **"Erase flash"** (apaga a flash interna) ou **"Install Jump Start for Armbian"** (grava na NAND um bootloader que sobe pelo SD ou pelo USB). Ambos **ainda dependem do cartão** e **gravam na NAND**.
- Foi isso que se viu aqui: com o Android intacto na NAND, a imagem oficial sozinha não deu sinal de vida. A parada fica no início da cadeia (o idbloader é aceito, pois a caixa não volta ao Android, mas nada mais acontece). Sem console serial, o ponto exato não foi medido.

Os dois idbloaders (Armbian e Multitool) trazem o mesmo blob de DDR (`v1.11_2t`) e o mesmo *command rate* (1); a diferença está no resto da cadeia: SPL mainline com `u-boot.itb` (FIT) no Armbian; miniloader da Rockchip com `LOADER` e TEE separados (formato `loaderimage`) no Multitool.

## O contorno, sem gravar na NAND (alternativa ao procedimento oficial)

Layout do cartão (setores de 512 bytes):

| Setores | Conteúdo | Origem |
|---|---|---|
| 0 | MBR do Armbian, com a partição ativa e deslocada | Armbian |
| 64 | idbloader | **Multitool** |
| 16384 | `LOADER` (U-Boot legado) | **Multitool** |
| 24576 | `TOS` (TEE) | **Multitool** |
| 32768 | partição ext4 do Armbian (mesmo UUID, então `rootdev=UUID` continua valendo) | Armbian |

```bash
# imagens originais, como baixadas (.img.xz); não precisa de root
tools/fazer-cartao-hibrido.py multitool.img.xz Armbian_community_..._rk322x-box_....img.xz saida.img
tools/fazer-cartao-hibrido.py multitool.img.xz Armbian_....img.xz saida.img --gravar /dev/sdX   # pede confirmação
```

Depois, **com root**, montar a partição (`losetup -fP --show -o $((32768*512)) saida.img`) e aplicar o que quiser de [`templates/`](../templates/) (preset do primeiro login, SSH por chave, MAC próprio). Grave no cartão conferindo o dispositivo antes.

A NAND **não é tocada**: sem o cartão, a caixa volta ao Android. É a diferença para o Jump Start e o Erase flash oficiais, que a alteram. Em compensação, o cartão tem setores do Multitool e não é a imagem oficial intacta.

## Pegadinhas

- O MAC de fábrica do cabo é o mesmo que o Android usa; dê ao Linux um MAC próprio (`templates/10-eth-mac.link`) se tiver regras de roteador por MAC. O Multitool, por sua vez, sobe com **MAC aleatório** a cada boot.
- O pacote `linux-u-boot-rk322x-box-current` só regrava o bootloader no disco se `FORCE_UBOOT_UPDATE=yes` (padrão: não). Um `armbian-upgrade` normal **não** desfaz o cartão híbrido; não defina essa variável.
- **O nome da interface do cabo muda com o kernel:** `end0` no 6.18.64 (imagem original) e `eth0` no 6.18.68 (depois do `full-upgrade`). O primeiro boot grava o netplan com `end0`; depois da atualização a rede cai (`networkctl` mostra `eth0 unmanaged`). Use `match: name: "e*"` no netplan (ver `templates/`).

## O idbloader do Multitool conhece a NAND; o do Armbian não

O post do mantenedor diz que "o bootloader da NAND é um `idbloader` comum, com alguns bits para acessar a flash". Conferido nas *strings* dos dois idbloaders (setores 64 a 511) desta unidade:

| | Armbian oficial | Multitool |
|---|---|---|
| Strings de NAND, FTL ou flash | só `Trying to boot from %s` e `supports-emmc` | 33, entre elas `FTL version: 5.0.56 20190508`, `FtlBbmTblFlush`, `FtlSysBlkInit error, format device!` |

O do Multitool carrega o **FTL da Rockchip**, a camada que gerencia a NAND; o do Armbian é só SPL mainline. Isso é coerente com o contorno funcionar (idbloader "NAND-aware"), mas **não** prova a causa: sem console serial não se sabe se a caixa só dá partida com um idbloader que reconheça a NAND ou se a diferença está noutro ponto da cadeia. Também não dá ao Linux 6.18 um driver para usar a NAND como disco.
