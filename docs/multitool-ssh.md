# Multitool com rede e SSH por chave

Útil para ler a NAND (backup, conferência de md5) sem tela nem teclado. O Multitool é de [paolosabatino/multitool](https://github.com/paolosabatino/multitool).

No cartão do Multitool, a 3ª partição é um **squashfs** (o Debian do Multitool) com o `dropbear` já instalado. Procedimento:

1. Extrair como root (para manter os donos): `unsquashfs -d rootfs /dev/loopNp3`.
2. Copiar [`templates/multitool-ssh.service`](../templates/multitool-ssh.service) para `rootfs/etc/systemd/system/`, ajustar o MAC, e ligar: `ln -s ../multitool-ssh.service rootfs/etc/systemd/system/multi-user.target.wants/`.
3. Pôr a sua chave pública em `rootfs/root/.ssh/authorized_keys` (`chmod 700` na pasta, `600` no arquivo).
4. Refazer o squashfs **com os mesmos parâmetros**: `mksquashfs rootfs novo.sqsh -comp gzip -b 131072 -Xcompression-level 9`. A partição tem só ~4 KB de folga; confira que `novo.sqsh` cabe.
5. Gravar na partição: `dd if=novo.sqsh of=/dev/loopNp3 conv=notrunc`.

O serviço fixa o MAC (o Multitool sobe com um aleatório), desliga o IPv6, sobe o `dropbear` só por chave e pede DHCP no cabo. Para ler uma partição da NAND por SSH, o nó útil é `/dev/rknand0`, a NAND inteira. Os deslocamentos (em setores de 512 bytes) vêm do `mtdparts` do `cmdline` do Android; por exemplo, `uboot` está em `0x2000` com tamanho `0x2000`.
