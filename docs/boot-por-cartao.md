# Boot por cartão SD na MXQ PRO (RK3229, só NAND)

## O que está comprovado

1. A caixa tem **NAND bruta** (`rknand`, FTL proprietário da Rockchip) com o Android e o loader do fabricante. Não há eMMC (o controlador existe, o chip não: `Failed to initialize a non-removable card` no `dmesg`). O mainline não tem driver para essa NAND, então o Linux vive no **cartão SD**.
2. A imagem oficial `rk322x-box` do Armbian (26.11.0-trunk.137, kernel 6.18.64) **tem** U-Boot mainline: `U-Boot SPL 2026.04` no idbloader (setor 64) e o `u-boot.itb` no setor 512, como o `write_uboot_platform` da família rockchip do `armbian/build` grava. Mesmo assim, **nesta unidade**, com o Android intacto na NAND e o cartão inserido, ela **não deu nenhum sinal de vida** (sem imagem, sem LED, sem Caps Lock num teclado USB).
3. Com o cartão montado como abaixo, a **mesma raiz do Armbian sobe** (HDMI, cabo, SSH). O idbloader do Multitool é maior que o do Armbian e traz a verificação RSA do miniloader da Rockchip; os dois têm a mesma string de DDR (`DDR Version V1.11 20200910`).

## O que **não** se sabe

Qual peça da cadeia faz a diferença: o idbloader (miniloader da Rockchip contra o TPL/SPL do mainline), o U-Boot legado contra o 2026.04, ou o TEE. **Sem console serial isso não se resolve**; a caixa não foi aberta.

> Correção: numa primeira análise afirmou-se que a imagem "não traz U-Boot". Estava errado: só se tinha procurado o `LOADER` legado no setor 16384. A imagem tem U-Boot no setor 512.

## O contorno (não oficial)

Layout do cartão (setores de 512 bytes):

| Setores | Conteúdo | Origem |
|---|---|---|
| 0 | MBR do Armbian, com a partição ativa e deslocada | Armbian |
| 64 | idbloader | **Multitool** |
| 16384 | `LOADER` (U-Boot legado) | **Multitool** |
| 24576 | `TOS` (TEE) | **Multitool** |
| 32768 | partição ext4 do Armbian (mesmo UUID, então `rootdev=UUID` continua valendo) | Armbian |

```bash
xz -dk multitool.img.xz Armbian_community_..._rk322x-box_...img.xz
python3 tools/montar-imagem.py multitool.img Armbian_community_...img saida.img   # sem root
```

Depois, **com root**, montar a partição (`losetup -fP --show -o $((32768*512)) saida.img`) e aplicar o que quiser de [`templates/`](../templates/) (preset do primeiro login, SSH por chave, MAC próprio). Grave no cartão conferindo o dispositivo antes.

A NAND **não é tocada**: sem o cartão, a caixa volta ao Android.

## Pegadinhas

- O MAC de fábrica do cabo é o mesmo que o Android usa; dê ao Linux um MAC próprio (`templates/10-eth-mac.link`) se tiver regras de roteador por MAC. O Multitool, por sua vez, sobe com **MAC aleatório** a cada boot.
- O pacote `linux-u-boot-rk322x-box-current` só regrava o bootloader no disco se `FORCE_UBOOT_UPDATE=yes` (padrão: não). Um `armbian-upgrade` normal **não** desfaz o cartão híbrido; não defina essa variável.
- Interface do cabo: aqui é `eth0` (o nome `end0` vem de outra caixa/kernel). O `netplan` só configura o nome que ele cita; confira com `networkctl`.

## Como ajudar a achar a causa

Quem tiver **console serial** (UART2, 115200 8N1) pode capturar o boot da imagem oficial e dizer onde para. Quem tiver outra RK322x só com NAND pode repetir o teste. Variantes úteis: só o idbloader do Multitool + o resto do Armbian, ou o contrário.
