# 同梱ソフトのライセンス

`tools/license-scan.sh` が、ビルドに使ったソース(LFS と BLFS の tarball)の中の COPYING や LICENSE の文面から、機械的に調べた一覧。
**目安であって、法的な判断ではない**(「or later」の区別は、SPDX の識別子があるものだけ。複数のライセンスが入っているときは、全部を並べている)。
「(手書き)」は、自動で判定できなかったものを、配布元の説明を元に人が書いたもの。
公開する前に、特に「要確認」と、末尾の「個別の注意」を、人が確かめる。

全 333 件のうち、文面から判定できなかったもの(要確認): 0 件。

## ライセンスごとの件数

| ライセンス | 件数 |
|---|---|
| MIT | 115 |
| GPL-2.0 | 100 |
| HPND | 72 |
| GPL-3.0 | 51 |
| LGPL-2.1 | 44 |
| BSD-3-Clause | 29 |
| BSD-2-Clause | 23 |
| LGPL-2.0 | 17 |
| LGPL-3.0 | 14 |
| ISC | 14 |
| Apache-2.0 | 13 |
| Zlib | 10 |
| LGPL-2.1-or-later | 6 |
| Artistic | 4 |
| Unicode | 3 |
| OFL-1.1 | 3 |
| GPL-2.0-or-later | 3 |
| GFDL | 3 |
| Public-Domain | 2 |
| PSF-2.0 | 2 |
| OpenSSL | 2 |
| MPL-2.0 | 2 |
| MPL-1.1 | 2 |
| MIT-0 | 2 |
| LGPL-2.1-only | 2 |
| LGPL-2.0-or-later | 2 |
| GPL-2.0-only | 2 |
| 再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は Wi-Fi の分だけを入れる。WHENCE と LICENSES/) | 1 |
| 再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は GPU の分(Intel の i915 と xe、AMD の amdgpu と radeon、NVIDIA の小さいもの)だけを入れる。WHENCE と LICENSES/。LICENSE.i915、LICENSE.xe、LICENSE.amdgpu、LICENSE.radeon、LICENCE.nvidia) | 1 |
| ライセンスの文面なし(IANA が公開している、プロトコルとサービスの番号の登録データ) | 1 |
| Vim | 1 |
| Unlicense | 1 |
| TCL(BSD 風) | 1 |
| TCL | 1 |
| Public-Domain(COPYING) | 1 |
| pkgconf | 1 |
| murmurhash2-public-domain | 1 |
| MPL-2.0(Mozilla の公式バイナリ。第三者の部品は別) | 1 |
| MIT(VSCodium の配布元のバイナリ。Electron、Chromium などの部品は LICENSES.chromium.html と ThirdPartyNotices.txt) | 1 |
| MIT-open-group | 1 |
| lookup3-public-domain | 1 |
| Linux-syscall-note | 1 |
| Linux-man-pages-copyleft-var | 1 |
| Linux-man-pages-copyleft-2-para | 1 |
| Linux-man-pages-copyleft | 1 |
| Linux-man-pages-1-para | 1 |
| LGPL-3.0-or-later | 1 |
| LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only(Qt のオープンソース版。同梱の部品は別。LICENSES/) | 1 |
| LGPL-3.0-linking-exception | 1 |
| IBM Courier の許諾(再配布と販売を許す。無保証。COPYING) | 1 |
| GPL-3.0-or-later | 1 |
| GPL-2.0-only WITH Linux-syscall-note | 1 |
| GPL-2.0-only(Git の文書から作ったもの。文面は git の tarball の COPYING) | 1 |
| GPL-1.0-or-later | 1 |
| FTL OR GPL-2.0-or-later | 1 |
| FSFAP | 1 |
| Cronyx(著作権表示と条件を残す) | 1 |
|  CC-BY-SA(音ごとに違う。CREDITS) | 1 |
|  CC-BY-3.0 | 1 |
| CC0-1.0 | 1 |
| BSD-4-Clause-UC | 1 |
| BSD-3-Clause(COPYING と README) | 1 |
| BSD-3-Clause AND Apache-2.0 AND BSD-2-Clause AND MIT AND NAIST-2003(部品と辞書のデータごとに違う。ほかに沖縄の辞書と郵便番号のデータ。data/installer/credits_en.html) | 1 |
| Artistic-1.0-Perl OR GPL-1.0-or-later | 1 |
| Apache-2.0(同梱の TinyCC は LGPL-2.1-or-later) | 1 |
| Apache-2.0 WITH LLVM-exception(Mesa が使う libLLVM だけを入れる。clang、コマンド、ヘッダーは入れない。LICENSE.TXT) | 1 |
| alg-sha1-public-domain | 1 |
| AFL-2.1 | 1 |
| AFL-2.0 | 1 |
| Adobe-Utopia(Adobe の著作権表示と、Utopia が Adobe の登録商標である表示を残す) | 1 |
| 0BSD | 1 |

## 要確認(文面が見つからない、または判定できない)


## 一覧

| パッケージ | 版 | ライセンス(自動判定) | 見つけた文面 |
|---|---|---|---|
| acl | 2.4.0 | GPL-2.0,LGPL-2.1 | doc/COPYING,doc/COPYING.LGPL |
| alsa-lib | 1.2.16.1 | GPL-2.0,LGPL-2.1 | aserver/COPYING,COPYING |
| alsa-ucm-conf | 1.2.16.1 | BSD-3-Clause | LICENSE |
| alsa-utils | 1.2.16 | GPL-2.0 | COPYING |
| anthy-unicode | 1.0.0.20260213 | GPL-2.0,LGPL-2.1 | COPYING,alt-cannadic/COPYING |
| at-spi2-core | 2.60.6 | GPL-2.0,LGPL-2.1 | COPYING |
| attr | 2.6.0 | GPL-2.0,LGPL-2.1 | doc/COPYING,doc/COPYING.LGPL |
| autoconf | 2.73 | GPL-2.0,GPL-3.0 | COPYING,COPYING.EXCEPTION,COPYINGv3 |
| automake | 1.18.1 | GPL-2.0,GPL-3.0 | lib/COPYING,t/license.sh,t/license2.sh,COPYING |
| bash | 5.3 | GPL-3.0 | COPYING,tests/COPYRIGHT |
| bc | 7.0.3 | BSD-2-Clause,MIT | NOTICE.md,LICENSE.md |
| binutils | 2.47 | GPL-2.0,GPL-3.0,LGPL-2.0,LGPL-2.1,LGPL-3.0,Zlib | COPYING,COPYING.LIB,COPYING3,COPYING3.LIB,bfd/COPYING,gas/COPYING,include/COPYING,include/COPYING3,libiberty/COPYING.LIB,libiberty/copying-lib.texi,zlib/LICENSE |
| bison | 3.8.2 | GPL-3.0 | COPYING |
| blfs-systemd-units | 20251204 | BSD-3-Clause | LICENSE |
| bzip2 | 1.0.8 | BSD-2-Clause,Zlib | LICENSE |
| cairo | 1.18.4 | GPL-2.0,LGPL-2.1,MPL-1.1 | COPYING,COPYING-LGPL-2.1,COPYING-MPL-1.1,perf/COPYING,test/COPYING,util/COPYING |
| Class-Inspector | 1.36 | Artistic | LICENSE |
| cmake | 4.4.2 | BSD-3-Clause | LICENSE.rst |
| coreutils | 9.11 | GPL-3.0 | COPYING |
| cpio | 2.15 | GPL-3.0 | COPYING |
| cups | 2.4.21 | Apache-2.0,Zlib | NOTICE,LICENSE |
| curl | 8.24.0 | ISC | COPYING |
| dbus | 1.16.4 | BSD-2-Clause,GPL-2.0,AFL-2.0,AFL-2.1,Apache-2.0,BSD-3-Clause,GPL-2.0-or-later,LGPL-2.1-or-later,MIT,TCL | COPYING,LICENSES/LicenseRef-CMakeScripts.txt,LICENSES/LicenseRef-GAP.txt,LICENSES/LicenseRef-pycrypto-orig.txt |
| dconf | 0.49.0 | GPL-2.0,LGPL-2.1 | COPYING |
| dejagnu | 1.6.3 | GPL-3.0 | COPYING |
| dejavu-fonts-ttf | 2.37 | MIT | LICENSE |
| desktop-file-utils | 0.28 | GPL-2.0 | COPYING |
| diffutils | 3.12 | GPL-3.0 | COPYING |
| dosfstools | 4.2 | GPL-3.0 | COPYING |
| duktape | 2.7.0 | MIT | LICENSE.txt |
| e2fsprogs | 1.47.4 | BSD-2-Clause,GPL-2.0,HPND,ISC,LGPL-2.0 | NOTICE,debian/copyright,ext2ed/COPYRIGHT |
| efibootmgr | 18 | GPL-2.0 | COPYING,NOTICE |
| efivar | 39 | GPL-2.0,LGPL-2.1 | COPYING |
| elfutils | 0.195 | GFDL,GPL-2.0,GPL-3.0,LGPL-3.0 | doc/COPYING-GFDL,COPYING-LGPLV3,COPYING-GPLV2,COPYING |
| encodings | 1.1.0 | Public-Domain(COPYING) (手書き) | COPYING |
| exo | 4.20.0 | GPL-2.0,LGPL-2.1 | COPYING,COPYING.LIB |
| expat | 2.11.0 | MIT | COPYING |
| expect5.45.4 | - | Public-Domain (手書き) | license.terms |
| fakeroot | 1.37.1.1 | GPL-3.0 | COPYING |
| fast_float | 8.2.10 | Apache-2.0,MIT | LICENSE-APACHE,LICENSE-BOOST,LICENSE-MIT |
| file | 5.48 | BSD-2-Clause | COPYING,python/LICENSE |
| File-ShareDir | 1.118 | Artistic | LICENSE |
| File-ShareDir-Install | 0.14 | Artistic | LICENSE |
| findutils | 4.11.0 | GPL-3.0 | COPYING |
| firefox | 153.9.0esr | MPL-2.0(Mozilla の公式バイナリ。第三者の部品は別) (手書き) | - |
| flex | 2.6.4 | BSD-3-Clause | COPYING |
| flit_core | 4.0.2 | BSD-3-Clause | LICENSE |
| fmt | 12.2.0 | MIT | LICENSE,doc/LICENSE-exception |
| font-adobe-utopia-type1 | 1.0.5 | Adobe-Utopia(Adobe の著作権表示と、Utopia が Adobe の登録商標である表示を残す) (手書き) | COPYING |
| font-alias | 1.0.6 | Cronyx(著作権表示と条件を残す) (手書き) | COPYING |
| font-bh-ttf | 1.0.4 | MIT | COPYRIGHT.BH,COPYING |
| font-bh-type1 | 1.0.4 | MIT | COPYRIGHT.BH,COPYING |
| fontconfig | 2.18.4 | HPND,MIT | COPYING |
| font-ibm-type1 | 1.0.4 | IBM Courier の許諾(再配布と販売を許す。無保証。COPYING) (手書き) | COPYRIGHT.IBM,COPYING |
| font-misc-ethiopic | 1.0.5 | MIT | COPYING,license.txt |
| font-util | 1.4.2 | BSD-2-Clause,HPND,MIT | COPYING |
| font-xfree86-type1 | 1.0.5 | MIT | COPYING |
| freetype | 2.15.0 | FTL OR GPL-2.0-or-later (手書き) | LICENSE.TXT |
| fribidi | 1.0.18 | GPL-2.0,LGPL-2.1 | COPYING |
| garcon | 4.20.0 | GFDL,GPL-2.0,LGPL-2.0 | COPYING |
| gawk | 5.4.1 | GPL-2.0,GPL-3.0,LGPL-2.0 | extension/COPYING,COPYING,missing_d/COPYING.LIB |
| gcc | 16.2.0 | Apache-2.0,BSD-3-Clause,GPL-2.0,GPL-3.0,LGPL-2.1,LGPL-3.0,MIT,Zlib | include/COPYING3,include/COPYING,libffi/LICENSE-BUILDTOOLS,libffi/LICENSE,zlib/LICENSE,libsanitizer/LICENSE.TXT,COPYING.RUNTIME,COPYING3,libgo/LICENSE,gcc/COPYING3,gcc/COPYING.LIB,gcc/COPYING3.LIB,gcc/COPYING,COPYING.LIB,libgcobol/LICENSE,COPYING3.LIB,libiberty/copying-lib.texi,libiberty/COPYING.LIB,libquadmath/COPYING.LIB,libcody/LICENSE,COPYING |
| gcr | 3.41.2 | GPL-2.0,LGPL-2.0 | COPYING,docs/COPYING |
| gdbm | 1.26 | GPL-3.0 | COPYING |
| gdk-pixbuf | 2.44.7 | GPL-2.0,LGPL-2.1 | COPYING |
| gettext | 1.0 | GPL-3.0 | COPYING,gettext-runtime/COPYING,gettext-tools/COPYING,libtextstyle/COPYING |
| git | 2.56.1 | BSD-3-Clause,GPL-2.0,MIT | COPYING,reftable/LICENSE,sha1dc/LICENSE.txt |
| git-manpages | 2.56.1 | GPL-2.0-only(Git の文書から作ったもの。文面は git の tarball の COPYING) (手書き) | - |
| glib | 2.88.4 | LGPL-2.1-or-later (手書き) | COPYING,LICENSES/LicenseRef-old-glib-tests.txt,gmodule/COPYING |
| glibc | 2.44 | BSD-3-Clause,GPL-2.0,GPL-3.0,HPND,ISC,LGPL-2.1,MIT | COPYING.LESSERv2,COPYING.LIB,COPYINGv2,COPYINGv3,LICENSES |
| gmp | 6.3.0 | GPL-2.0,GPL-3.0,LGPL-3.0 | COPYING,COPYING.LESSERv3,COPYINGv3,COPYINGv2 |
| gnupg | 2.5.21 | BSD-3-Clause,GPL-2.0,GPL-3.0,LGPL-2.1,LGPL-3.0,MIT | COPYING.CC0,COPYING.LGPL21,COPYING.other,COPYING,COPYING.GPL2,COPYING.LGPL3 |
| gnutls | 3.8.14 | GPL-2.0,GPL-3.0,LGPL-2.1 | COPYING,COPYING.LESSERv2 |
| gobject-introspection | 1.86.0 | GPL-2.0,LGPL-2.0 | COPYING,COPYING.GPL,COPYING.LGPL |
| goose | 2026.6 | Apache-2.0(同梱の TinyCC は LGPL-2.1-or-later) (手書き) | LICENSE,vscode/LICENSE |
| gperf | 3.3 | GPL-3.0 | COPYING |
| gpgme | 2.3.1 | GPL-2.0,LGPL-2.1 | COPYING,COPYING.LESSER,LICENSES |
| grep | 3.12 | GPL-3.0 | COPYING |
| groff | 1.24.1 | GPL-2.0,GPL-3.0,MIT | LICENSES,COPYING |
| grub | 2.14 | GPL-3.0,MIT | COPYING,unicode/COPYING |
| gsettings-desktop-schemas | 50.1 | GPL-2.0,LGPL-2.1 | COPYING |
| gtk | 3.24.52 | GPL-2.0,LGPL-2.0,LGPL-2.1 | COPYING,gdk/COPYING |
| gzip | 1.14 | GPL-3.0 | COPYING |
| harfbuzz | 14.3.1 | MIT,OFL-1.1 | COPYING,test/COPYING |
| hicolor-icon-theme | 0.18 | GPL-2.0 | COPYING |
| hwdata | 0.410 | GPL-2.0 | COPYING,LICENSE |
| iana-etc | 20260805 | ライセンスの文面なし(IANA が公開している、プロトコルとサービスの番号の登録データ) (手書き) | - |
| ibus | 1.5.34 | GPL-2.0,LGPL-2.1,MIT | COPYING,COPYING.unicode |
| ibus-anthy | 1.5.18 | GPL-2.0 | COPYING |
| iceauth | 1.0.11 | HPND | COPYING |
| inetutils | 2.8 | GPL-3.0 | COPYING |
| intltool | 0.51.0 | GPL-2.0 | COPYING |
| iproute2 | 7.1.0 | GPL-2.0 | COPYING |
| iso-codes | v4.20.1 | FSFAP,LGPL-2.1-or-later | - |
| jinja2 | 3.1.6 | BSD-3-Clause | LICENSE.txt,docs/license.rst |
| kbd | 2.10.0 | GPL-2.0 | COPYING |
| kmod | 34.2 | GPL-2.0,LGPL-2.1 | COPYING,libkmod/COPYING,testsuite/COPYING,tools/COPYING |
| less | 704 | BSD-2-Clause,GPL-3.0 | COPYING,LICENSE |
| libarchive | 3.8.11 | BSD-2-Clause | COPYING |
| libassuan | 3.0.2 | GPL-2.0,GPL-3.0,LGPL-2.1 | COPYING,COPYING.LIB |
| libcanberra | 0.30 | LGPL-2.1-or-later (手書き) | - |
| libcap | 2.78 | BSD-2-Clause,BSD-3-Clause,GPL-2.0,GPL-2.0-only,LGPL-2.0-or-later | cap/License,License,pam_cap/License,psx/License |
| libdisplay-info | 0.4.0 | MIT | LICENSE |
| libdrm | 2.4.134 | MIT (手書き) | - |
| libepoxy | 1.5.10 | MIT | COPYING |
| libevdev | 1.13.6 | GPL-2.0,MIT | COPYING |
| libffi | 3.8.2 | GPL-2.0,MIT | LICENSE-BUILDTOOLS,LICENSE |
| libfontenc | 1.1.9 | MIT | COPYING |
| libFS | 1.0.10 | HPND | COPYING |
| libgcrypt | 1.12.2 | BSD-3-Clause,GPL-2.0,LGPL-2.1,MIT | COPYING,COPYING.LIB,LICENSES |
| libgpg-error | 1.61 | GPL-2.0,LGPL-2.1 | COPYING,COPYING.LIB |
| libgudev | 238 | GPL-2.0,LGPL-2.1 | COPYING |
| libICE | 1.1.2 | HPND | COPYING |
| libidn2 | 2.3.8 | GPL-2.0,GPL-3.0,LGPL-3.0,MIT | COPYING,COPYING.LESSERv3,COPYING.unicode,COPYINGv2 |
| libinput | 1.31.3 | MIT | COPYING |
| libjpeg-turbo | 3.2.1 | BSD-3-Clause,MIT | LICENSE.md,release/License.rtf,testimages/LICENSE.txt |
| libksba | 1.8.0 | GPL-2.0,GPL-3.0,LGPL-3.0 | COPYING,COPYING.GPLv2,COPYING.LGPLv3,COPYING.GPLv3 |
| libndp | 1.9 | GPL-2.0,LGPL-2.1 | COPYING |
| libnl | 3.12.0 | LGPL-2.1-only (手書き) | COPYING |
| libnma | 1.10.6 | GPL-2.0,LGPL-2.1 | COPYING.LGPL,COPYING |
| libnotify | 0.8.8 | GPL-2.0,LGPL-2.1 | COPYING |
| libogg | 1.3.6 | BSD-3-Clause | COPYING |
| libpciaccess | 0.19 | ISC,MIT | COPYING |
| libpipeline | 1.5.8 | GPL-3.0 | COPYING |
| libpng | 1.6.59 | Zlib,MIT,MIT-0 | LICENSE |
| libpsl | 0.23.3 | BSD-3-Clause,MIT | COPYING,src/LICENSE.chromium,LICENSE |
| libsecret | 0.21.7 | Apache-2.0,BSD-2-Clause,GPL-2.0,LGPL-2.1,Zlib | COPYING,COPYING.TESTS |
| libSM | 1.2.6 | HPND,MIT | COPYING |
| libsndfile | 1.2.2 | GPL-2.0,LGPL-2.1 | COPYING |
| libtasn1 | 4.21.0 | GPL-2.0,GPL-3.0,LGPL-2.1 | COPYING,COPYING.LESSERv2 |
| libtirpc | 1.3.7 | BSD-2-Clause | COPYING |
| libtool | 2.6.2 | GPL-2.0,LGPL-2.1 | COPYING,libltdl/COPYING.LIB |
| libunistring | 1.4.2 | GPL-3.0,LGPL-3.0 | COPYING.LIB,COPYING |
| libusb | 1.0.30 | GPL-2.0,LGPL-2.1 | COPYING |
| libuv | v1.52.1 | MIT | LICENSE,LICENSE-docs,LICENSE-extra |
| libvorbis | 1.3.7 | BSD-3-Clause | COPYING |
| libwnck | 43.3 | GPL-2.0,LGPL-2.0 | COPYING |
| libX11 | 1.8.13 | BSD-2-Clause,HPND,ISC,MIT | COPYING |
| libXau | 1.0.12 | HPND | COPYING |
| libXaw | 1.0.16 | HPND,MIT | COPYING |
| libxcb | 1.17.0 | MIT | COPYING |
| libXcomposite | 0.4.7 | HPND,MIT | COPYING |
| libxcrypt | 4.5.2 | GPL-2.0,LGPL-2.1 | COPYING.LIB |
| libXcursor | 1.2.3 | HPND | COPYING |
| libxcvt | 0.1.3 | HPND,MIT | COPYING |
| libXdamage | 1.1.7 | HPND | COPYING |
| libXdmcp | 1.1.5 | HPND | COPYING |
| libXext | 1.3.7 | HPND,ISC,MIT | COPYING |
| libxfce4ui | 4.20.2 | GPL-2.0,LGPL-2.0 | COPYING |
| libxfce4util | 4.20.1 | GPL-2.0,LGPL-2.0 | COPYING |
| libxfce4windowing | 4.20.7 | GPL-2.0,LGPL-2.1 | COPYING |
| libXfixes | 6.0.2 | HPND,MIT | COPYING |
| libXfont2 | 2.0.9 | BSD-3-Clause,HPND,MIT | COPYING |
| libXft | 2.3.9 | HPND | COPYING |
| libXi | 1.8.3 | HPND,MIT | COPYING |
| libXinerama | 1.1.6 | HPND,MIT | COPYING |
| libxkbcommon | 1.13.2 | HPND,MIT | LICENSE,doc/license.md |
| libxkbfile | 1.2.0 | HPND | COPYING |
| libxklavier | 5.4 | GPL-2.0,LGPL-2.0 | COPYING.LIB |
| libxml2 | 2.15.4 | MIT | Copyright |
| libXmu | 1.3.1 | HPND,ISC,MIT | COPYING |
| libXpm | 3.5.19 | MIT | COPYING,COPYRIGHT |
| libXpresent | 1.0.2 | HPND,MIT | COPYING |
| libXrandr | 1.5.5 | HPND | COPYING |
| libXrender | 0.9.12 | HPND | COPYING |
| libXres | 1.2.3 | MIT | COPYING |
| libXScrnSaver | 1.2.5 | MIT | COPYING |
| libxshmfence | 1.3.3 | HPND | COPYING |
| libxslt | 1.1.45 | MIT | Copyright |
| libXt | 1.3.1 | HPND,MIT | COPYING |
| libXtst | 1.2.5 | HPND,MIT | COPYING |
| libXv | 1.0.13 | HPND | COPYING |
| libXvMC | 1.0.15 | MIT | COPYING |
| libXxf86dga | 1.1.7 | MIT | COPYING |
| libXxf86vm | 1.1.7 | MIT | COPYING |
| lightdm | 1.33.1 | GPL-2.0,GPL-3.0,LGPL-2.0,LGPL-3.0 | COPYING.GPL3,COPYING.LGPL2,COPYING.LGPL3 |
| lightdm-gtk-greeter | 2.0.9 | GPL-3.0 | COPYING |
| linux | 7.3.8 | GPL-2.0-only WITH Linux-syscall-note (手書き) | COPYING |
| linux-firmware | 20261124 | 再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は Wi-Fi の分だけを入れる。WHENCE と LICENSES/) (手書き) | LICENSE,LICENSE-CRITERIA.md,LICENSES/LICENCE.Abilis,LICENSES/LICENCE.HP,LICENSES/LICENCE.IntcSST2,LICENSES/LICENCE.Marvell,LICENSES/LICENCE.NXP,LICENSES/LICENCE.Netronome,LICENSES/LICENCE.OLPC,LICENSES/LICENCE.adsp_sst,LICENSES/LICENCE.advansys,LICENSES/LICENCE.agere,LICENSES/LICENCE.alacritech,LICENSES/LICENCE.atheros_firmware,LICENSES/LICENCE.bnx2,LICENSES/LICENCE.bnx2x,LICENSES/LICENCE.broadcom_bcm43xx,LICENSES/LICENCE.ca0132,LICENSES/LICENCE.cadence,LICENSES/LICENCE.cavium,LICENSES/LICENCE.cavium_liquidio,LICENSES/LICENCE.chelsio_firmware,LICENSES/LICENCE.cnm,LICENSES/LICENCE.cw1200,LICENSES/LICENCE.cw1200-sdd,LICENSES/LICENCE.cxgb3,LICENSES/LICENCE.cypress,LICENSES/LICENCE.dabusb,LICENSES/LICENCE.e100,LICENSES/LICENCE.emi26,LICENSES/LICENCE.ene_firmware,LICENSES/LICENCE.fw_sst_0f28,LICENSES/LICENCE.go7007,LICENSES/LICENCE.ibt_firmware,LICENSES/LICENCE.inside-secure,LICENSES/LICENCE.it913x,LICENSES/LICENCE.iwlwifi_firmware,LICENSES/LICENCE.kaweth,LICENSES/LICENCE.keyspan,LICENSES/LICENCE.lenovo |
| linux-firmware-gpu | 20261124 | 再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は GPU の分(Intel の i915 と xe、AMD の amdgpu と radeon、NVIDIA の小さいもの)だけを入れる。WHENCE と LICENSES/。LICENSE.i915、LICENSE.xe、LICENSE.amdgpu、LICENSE.radeon、LICENCE.nvidia) (手書き) | LICENSE,LICENSE-CRITERIA.md,LICENSES/LICENCE.Abilis,LICENSES/LICENCE.HP,LICENSES/LICENCE.IntcSST2,LICENSES/LICENCE.Marvell,LICENSES/LICENCE.NXP,LICENSES/LICENCE.Netronome,LICENSES/LICENCE.OLPC,LICENSES/LICENCE.adsp_sst,LICENSES/LICENCE.advansys,LICENSES/LICENCE.agere,LICENSES/LICENCE.alacritech,LICENSES/LICENCE.atheros_firmware,LICENSES/LICENCE.bnx2,LICENSES/LICENCE.bnx2x,LICENSES/LICENCE.broadcom_bcm43xx,LICENSES/LICENCE.ca0132,LICENSES/LICENCE.cadence,LICENSES/LICENCE.cavium,LICENSES/LICENCE.cavium_liquidio,LICENSES/LICENCE.chelsio_firmware,LICENSES/LICENCE.cnm,LICENSES/LICENCE.cw1200,LICENSES/LICENCE.cw1200-sdd,LICENSES/LICENCE.cxgb3,LICENSES/LICENCE.cypress,LICENSES/LICENCE.dabusb,LICENSES/LICENCE.e100,LICENSES/LICENCE.emi26,LICENSES/LICENCE.ene_firmware,LICENSES/LICENCE.fw_sst_0f28,LICENSES/LICENCE.go7007,LICENSES/LICENCE.ibt_firmware,LICENSES/LICENCE.inside-secure,LICENSES/LICENCE.it913x,LICENSES/LICENCE.iwlwifi_firmware,LICENSES/LICENCE.kaweth,LICENSES/LICENCE.keyspan,LICENSES/LICENCE.lenovo |
| Linux-PAM | 1.7.2 | BSD-2-Clause | COPYING,Copyright,libpamc/License |
| llvm | 22.1.8 | Apache-2.0 WITH LLVM-exception(Mesa が使う libLLVM だけを入れる。clang、コマンド、ヘッダーは入れない。LICENSE.TXT) (手書き) | LICENSE.TXT,bolt/LICENSE.TXT,clang-tools-extra/LICENSE.TXT,clang/LICENSE.TXT,compiler-rt/LICENSE.TXT,flang-rt/LICENSE.TXT,flang/LICENSE.TXT,libc/LICENSE.TXT,libclc/LICENSE.TXT,libcxx/LICENSE.TXT,libcxxabi/LICENSE.TXT,libsycl/LICENSE.txt,libunwind/LICENSE.TXT,lld/LICENSE.TXT,lldb/LICENSE.TXT,llvm/LICENSE.TXT,mlir/LICENSE.TXT,openmp/LICENSE.TXT,orc-rt/LICENSE.TXT,polly/LICENSE.TXT |
| lua | 5.4.8 | MIT (手書き) | - |
| lxde-icon-theme | 0.5.1 | LGPL-3.0 | COPYING |
| lz4 | 1.10.0 | BSD-2-Clause,GPL-2.0 | LICENSE,examples/COPYING,lib/LICENSE,programs/COPYING,tests/COPYING |
| m4 | 1.4.21 | GPL-3.0 | COPYING,examples/COPYING |
| make | 4.4.1 | GPL-3.0 | COPYING |
| make-ca | 1.16.1 | GPL-3.0,MIT | LICENSE,LICENSE.GPLv3,LICENSE.MIT |
| mako | 1.4.1 | MIT | LICENSE |
| man-db | 2.13.1 | GPL-2.0,GPL-3.0,LGPL-2.1 | COPYING,docs/COPYING.GPLv2,docs/COPYING.LIB |
| man-pages | 6.18 | BSD-2-Clause,BSD-3-Clause,BSD-4-Clause-UC,GPL-1.0-or-later,GPL-2.0-only,GPL-2.0-or-later,GPL-3.0-or-later,LGPL-3.0-linking-exception,LGPL-3.0-or-later,Linux-man-pages-1-para,Linux-man-pages-copyleft,Linux-man-pages-copyleft-2-para,Linux-man-pages-copyleft-var,MIT | - |
| markupsafe | 3.0.3 | BSD-3-Clause | LICENSE.txt,docs/license.rst |
| mesa | 26.1.7 | MIT | docs/license.rst |
| meson | 1.12.0 | Apache-2.0 | COPYING,packaging/License.rtf |
| mkfontscale | 1.2.4 | HPND,MIT | COPYING |
| mozc | 3.35.6354 | BSD-3-Clause AND Apache-2.0 AND BSD-2-Clause AND MIT AND NAIST-2003(部品と辞書のデータごとに違う。ほかに沖縄の辞書と郵便番号のデータ。data/installer/credits_en.html) (手書き) | LICENSE |
| mpc | 1.4.1 | LGPL-3.0 | COPYING.LESSER |
| mpdecimal | 4.0.1 | BSD-2-Clause | COPYRIGHT.txt,doc/COPYRIGHT.txt |
| mpfr | 4.2.2 | GPL-3.0,LGPL-3.0 | COPYING.LESSER,COPYING |
| mtdev | 1.1.7 | MIT | COPYING |
| ncurses | 6.6 | MIT | COPYING |
| nettle | 4.0 | GPL-2.0,GPL-3.0,LGPL-3.0 | COPYING.LESSERv3,COPYINGv2,COPYINGv3 |
| NetworkManager | 1.58.1 | GFDL,GPL-2.0,LGPL-2.1 | COPYING,COPYING.GFDL,COPYING.LGPL |
| network-manager-applet | 1.34.0 | GPL-2.0 | COPYING |
| nghttp2 | 1.70.0 | MIT | COPYING |
| ninja | 1.13.2 | Apache-2.0 (手書き) | COPYING |
| NotoCJK-fonts | 2.004 | OFL-1.1 (手書き) | (Noto CJK のフォント。SIL Open Font License) |
| npth | 1.8 | GPL-2.0,LGPL-2.1 | COPYING.LIB |
| nspr | 4.40 | MPL-2.0 (手書き) | nspr/LICENSE |
| nss | 3.135 | MPL-2.0 (手書き) | nss/COPYING |
| openssh | 10.6p2 | BSD-3-Clause | LICENCE |
| openssl | 4.1.0 | Apache-2.0 | LICENSE.txt |
| p11-kit | 0.26.5 | BSD-2-Clause | COPYING |
| packaging | 26.3 | Apache-2.0,BSD-2-Clause | LICENSE,LICENSE.APACHE,LICENSE.BSD,docs/licenses.rst |
| pacman | 7.1.0 | GPL-2.0 | COPYING |
| pango | 1.58.2 | GPL-2.0,LGPL-2.0 | COPYING |
| patch | 2.8.1 | GPL-3.0 | COPYING |
| pcre2 | 10.49 | BSD-3-Clause | COPYING,cmake/COPYING-CMAKE-SCRIPTS,LICENCE.md |
| perl | 5.44.0 | Artistic-1.0-Perl OR GPL-1.0-or-later (手書き) | Copying |
| pipewire | 1.6.8 | MIT | COPYING,LICENSE |
| pixman | 0.46.4 | MIT | COPYING |
| pkgconf | 3.0.11 | ISC,pkgconf | COPYING,libpkgconf/license.c |
| polkit | 128 | GPL-2.0,LGPL-2.0 | COPYING |
| popt | 1.19 | MIT | COPYING |
| procps-ng | 4.0.7 | GPL-2.0,LGPL-2.0 | COPYING.LIB,COPYING |
| psmisc | 23.7 | GPL-2.0 | COPYING |
| pulseaudio | 17.0 | LGPL-2.1-or-later (手書き) | LICENSE |
| pycairo | 1.29.1 | GPL-2.0,LGPL-2.1,LGPL-2.1-only,MPL-1.1 | COPYING,COPYING-LGPL-2.1,COPYING-MPL-1.1 |
| pygobject | 3.56.3 | GPL-2.0,LGPL-2.1 | COPYING |
| Python | 3.14.11 | Apache-2.0,BSD-3-Clause,HPND,ISC,MIT,OpenSSL,PSF-2.0,Unicode,Zlib | Doc/copyright.rst,Doc/license.rst,LICENSE |
| python | 3.14.11-docs-html | Apache-2.0,BSD-3-Clause,HPND,ISC,MIT,OpenSSL,PSF-2.0,Unicode,Zlib | copyright.html,license.html |
| pyyaml | 6.0.3 | MIT | LICENSE |
| qtbase | 6.11.2 | LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only(Qt のオープンソース版。同梱の部品は別。LICENSES/) (手書き) | LICENSES/LicenseRef-BSD-3-Clause-with-PCRE2-Binary-Like-Packages-Exception.txt,LICENSES/LicenseRef-ICC-License.txt,LICENSES/LicenseRef-Lcs-Telegraphics.txt,LICENSES/LicenseRef-Qt-Commercial.txt,LICENSES/LicenseRef-SHA1-Public-Domain.txt,licenseRule.json |
| readline | 8.3 | GPL-3.0 | COPYING |
| rsync | 3.5.2 | GPL-3.0,MIT | popt/COPYING,COPYING |
| sed | 4.10 | GPL-3.0 | COPYING |
| sessreg | 1.1.4 | HPND,MIT | COPYING |
| setuptools | 84.0.0 | MIT | LICENSE |
| setxkbmap | 1.3.5 | HPND | COPYING |
| shadow | 4.20.4 | BSD-2-Clause,BSD-3-Clause | COPYING |
| shared-mime-info | 2.5.1 | GPL-2.0 | COPYING |
| simdutf | 9.0.0 | Apache-2.0,MIT | LICENSE-APACHE,LICENSE-MIT |
| smproxy | 1.0.8 | HPND | COPYING |
| sound-theme-freedesktop | 0.8 | GPL-2.0-or-later, CC-BY-3.0, CC-BY-SA(音ごとに違う。CREDITS) (手書き) | COPYING |
| SPIRV-Tools | 1.4.357.0 | Apache-2.0 | LICENSE |
| sqlite-autoconf | 3530400 | BSD-2-Clause | autosetup/LICENSE,tea/license.terms |
| startup-notification | 0.12 | GPL-2.0,LGPL-2.0 | COPYING |
| sudo | 1.9.17p2 | BSD-3-Clause,ISC,Zlib | LICENSE.md |
| systemd | 261.2 | GPL-2.0,LGPL-2.1,alg-sha1-public-domain,BSD-2-Clause,BSD-3-Clause,CC0-1.0,LGPL-2.0-or-later,Linux-syscall-note,lookup3-public-domain,MIT,MIT-0,murmurhash2-public-domain,OFL-1.1 | LICENSE.GPL2,LICENSE.LGPL2.1 |
| systemd-man-pages | 261.2 | LGPL-2.1-or-later (手書き) | - |
| tar | 1.35 | GPL-3.0 | COPYING |
| tcl8.6.18-html | - | TCL(BSD 風) (手書き) | - |
| tcl8.6.18-src | - | Unlicense | macosx/license.terms,win/license.terms,tests/license.terms,libtommath/LICENSE,compat/license.terms,doc/license.terms,library/license.terms,license.terms |
| texinfo | 7.3 | GPL-3.0 | COPYING |
| thunar | 4.20.9 | GPL-2.0,LGPL-2.0 | COPYING,COPYING.LIB |
| twm | 1.0.13.1 | HPND,MIT | COPYING |
| tzdata2026f | - | Public-Domain (手書き) | LICENSE |
| UCD | - | Unicode (手書き) | (Unicode の文字データ。ibus が使う) |
| upower | v1.91.3 | GPL-2.0 | COPYING |
| util-linux | 2.42.4 | BSD-2-Clause,GPL-2.0 | libblkid/COPYING,libfdisk/COPYING,liblastlog2/COPYING,libmount/COPYING,libsmartcols/COPYING,libuuid/COPYING,pam_lastlog2/COPYING,COPYING |
| util-macros | 1.20.2 | HPND,MIT | COPYING |
| vala | 0.56.19 | GPL-2.0,LGPL-2.1 | COPYING |
| vim | 9.2.1434 | Vim (手書き) | LICENSE,lang/LICENSE.it.txt,lang/LICENSE.ja.txt,lang/LICENSE.pt_br.txt,lang/LICENSE.ru.txt,lang/LICENSE.sr.txt,lang/LICENSE.sv.txt,lang/LICENSE.zh_cn.txt |
| vscode-language-pack-ja | 1.131.0 | MIT (手書き) | (VSCodium の日本語の言語パック。Open VSX の MS-CEINTL.vscode-language-pack-ja) |
| vscodium | 1.143.17232 | MIT(VSCodium の配布元のバイナリ。Electron、Chromium などの部品は LICENSES.chromium.html と ThirdPartyNotices.txt) (手書き) | LICENSES.chromium.html |
| vte | 0.84.1 | GPL-3.0,LGPL-3.0,MIT | COPYING.CC-BY-4-0,COPYING.GPL3,COPYING.LGPL3,COPYING.README,COPYING.XTERM |
| wget | 1.25.0 | GPL-3.0 | COPYING |
| wheel | 0.48.0 | MIT | LICENSE.txt |
| wireless-regdb | 2026.09.03 | ISC | LICENSE,debian-example/copyright |
| wireplumber | 0.5.15 | MIT | LICENSE |
| wpa_supplicant | 2.12.2 | BSD-3-Clause(COPYING と README) (手書き) | COPYING |
| xauth | 1.1.5 | HPND | COPYING |
| xbitmaps | 1.1.4 | HPND,MIT | COPYING |
| xcb-proto | 1.17.0 | MIT | COPYING |
| xcb-util | 0.4.1 | MIT | COPYING |
| xcb-util-cursor | 0.1.6 | MIT | COPYING |
| xcb-util-errors | 1.0.1 | MIT | COPYING |
| xcb-util-image | 0.4.1 | MIT | COPYING |
| xcb-util-keysyms | 0.4.1 | MIT | COPYING |
| xcb-util-renderutil | 0.3.10 | HPND,MIT | COPYING |
| xcb-util-wm | 0.4.2 | MIT | COPYING |
| xclock | 1.2.1 | HPND,MIT | COPYING |
| xcmsdb | 1.0.7 | HPND | COPYING |
| xcursorgen | 1.0.9 | HPND | COPYING |
| xcursor-themes | 1.0.7 | MIT | COPYING |
| xdpyinfo | 1.4.0 | HPND | COPYING |
| xdriinfo | 1.0.8 | MIT | COPYING |
| xev | 1.2.7 | MIT | COPYING |
| xf86-input-libinput | 1.5.0 | MIT | COPYING |
| xfce4-appfinder | 4.20.0 | GPL-2.0 | COPYING |
| xfce4-dev-tools | 4.20.0 | GPL-2.0 | COPYING |
| xfce4-notifyd | 0.9.7 | GPL-2.0 | COPYING |
| xfce4-panel | 4.20.8 | GPL-2.0,LGPL-2.1 | COPYING,COPYING.LIB |
| xfce4-power-manager | 4.20.1 | GPL-2.0 | COPYING |
| xfce4-pulseaudio-plugin | 0.5.1 | GPL-2.0 | COPYING |
| xfce4-session | 4.20.4 | GPL-2.0 | COPYING |
| xfce4-settings | 4.20.5 | GPL-2.0 | COPYING |
| xfce4-terminal | 1.2.0 | GPL-2.0 | COPYING |
| xfconf | 4.20.0 | GPL-2.0 | COPYING |
| xfdesktop | 4.20.2 | GPL-2.0 | COPYING |
| xfwm4 | 4.20.0 | GPL-2.0 | COPYING |
| xgamma | 1.0.8 | HPND,MIT | COPYING |
| xhost | 1.0.10 | MIT | COPYING |
| xinit | 1.4.4 | HPND,MIT | COPYING |
| xinput | 1.6.4 | HPND,MIT | COPYING |
| xkbcomp | 1.5.0 | HPND | COPYING |
| xkbevd | 1.1.6 | HPND | COPYING |
| xkbutils | 1.0.7 | HPND,MIT | COPYING |
| xkeyboard-config | 2.48 | HPND,MIT | COPYING |
| xkill | 1.0.7 | HPND | COPYING |
| xlsatoms | 1.1.5 | HPND | COPYING |
| xlsclients | 1.1.6 | HPND,MIT | COPYING |
| xmessage | 1.0.7 | MIT | COPYING |
| XML-Parser | 2.59 | Artistic | LICENSE |
| xmodmap | 1.0.12 | HPND,MIT | COPYING |
| xorgproto | 2025.1 | BSD-2-Clause,HPND,MIT | COPYING-applewmproto,COPYING-bigreqsproto,COPYING-compositeproto,COPYING-damageproto,COPYING-dmxproto,COPYING-dri2proto,COPYING-dri3proto,COPYING-evieproto,COPYING-fixesproto,COPYING-fontcacheproto,COPYING-fontsproto,COPYING-glproto,COPYING-inputproto,COPYING-kbproto,COPYING-lg3dproto,COPYING-pmproto,COPYING-presentproto,COPYING-printproto,COPYING-randrproto,COPYING-recordproto,COPYING-renderproto,COPYING-resourceproto,COPYING-scrnsaverproto,COPYING-trapproto,COPYING-videoproto,COPYING-windowswmproto,COPYING-x11proto,COPYING-xcmiscproto,COPYING-xextproto,COPYING-xf86bigfontproto,COPYING-xf86dgaproto,COPYING-xf86driproto,COPYING-xf86miscproto,COPYING-xf86rushproto,COPYING-xf86vidmodeproto,COPYING-xineramaproto,COPYING-xwaylandproto |
| xorg-server | 21.1.26 | BSD-3-Clause,HPND,ISC,MIT | COPYING |
| xpr | 1.2.0 | HPND,MIT | COPYING |
| xprop | 1.2.8 | HPND | COPYING |
| xrandr | 1.5.4 | HPND | COPYING |
| xrdb | 1.2.3 | HPND | COPYING |
| xrefresh | 1.1.1 | HPND | COPYING |
| xset | 1.2.6 | HPND,MIT-open-group | COPYING |
| xsetroot | 1.1.4 | HPND | COPYING |
| xterm | 411 | HPND,MIT | COPYING |
| xtrans | 1.6.0 | HPND,MIT | COPYING |
| xvinfo | 1.1.6 | MIT | COPYING |
| xwd | 1.0.10 | HPND | COPYING |
| xwininfo | 1.1.7 | HPND,MIT | COPYING |
| xwud | 1.0.8 | HPND | COPYING |
| xz | 5.8.4 | 0BSD,GPL-2.0,GPL-3.0,ISC,LGPL-2.1 | COPYING,COPYING.0BSD,COPYING.GPLv2,COPYING.GPLv3,COPYING.LGPLv2.1,build-aux/license-check.sh |
| zlib | 1.4 | Zlib | LICENSE |
| zstd | 1.5.7 | BSD-3-Clause,GPL-2.0 | COPYING,LICENSE,build/LICENSE |

## 個別の注意

自動判定では分からないこと。公開する前に、人が確かめる(法律の専門家の判断ではない)。

- **Linux カーネル**: GPL-2.0-only に、システムコールの例外(Linux-syscall-note。ユーザーのプログラムには及ばない)。ファームウェア(`/usr/lib/firmware`)は、Wi-Fi の機器の分だけを同梱する(下の linux-firmware)。
- **glibc、systemd(の大部分)、GTK など**: LGPL。ライブラリを使うだけのプログラムには、ソースの公開は求められないが、LGPL のライブラリ自体のソースと、置き換えられること(動的リンク)は守る。
- **GCC のランタイム(libgcc、libstdc++)**: GPL-3.0 に「GCC Runtime Library Exception」。
- **GRUB、bash、coreutils など**: GPL-3.0(以降)。**バイナリを配るときは、対応するソースも提供する義務がある**(下の「ソースの提供」)。
- **Firefox**: Mozilla の公式バイナリ(MPL-2.0。第三者の部品はそれぞれ別の許諾)。**ISO に入れる**(2026-12-09 に決めた)。「Firefox」の名前とロゴは Mozilla の商標なので、公式バイナリを**改変せずに**配ること。2026-12-10 に Mozilla の配布の方針を確認した(下の「公開の前の確認」)。いまの入れ方には、方針と合わないおそれのある点がある。
- **linux-firmware(Wi-Fi の機器の分)**: 配布してよいが、中身(ソース)は公開されていないバイナリ。自由なソフトウェアではない。多くのノートパソコンで Wi-Fi を使うのに要るので、**ISO に入れる**(2026-12-10 に決めた)。ファイルごとの条件は `/usr/share/licenses/linux-firmware/` の `WHENCE` と `LICENSES/`。配布の条件(多くは「改変しない」「著作権表示を残す」)を守る
- **Noto CJK フォント**: SIL Open Font License 1.1。同梱して配るのは自由だが、フォント単体を売ってはならない。改変するなら、元の名前を使わない。
- **Mesa、X.org のライブラリ・アプリ**: MIT 系(HPND を含む)。著作権表示と許諾文を、配布物のどこかに残す。**各ソースの COPYING や LICENSE を、`/usr/share/licenses/名前/` に入れる**(`scripts/blfs/24-licenses.sh`。2026-12-10)。この一覧は `/usr/share/doc/sashimono/licenses.md`。
- **このリポジトリのスクリプト**: MIT ライセンス(`LICENSE`。2026-12-09 に決めた)。
- **LFS と BLFS の本から取った手順**: 本の命令の部分は MIT、本の文章は CC BY-NC-SA 2.0(営利目的に使えない)。スクリプトと文書のコマンドは、命令の部分を元にしている。MIT の条件(著作権表示と許諾文を残す)のため、`LICENSE` に本の著作権表示(LFS は「1999-2026 Gerard Beekmans」、BLFS は「1999-2026 The BLFS Development Team」。本の付録の「The MIT License」のとおり)を足した(2026-12-10)。文書(`docs/`)の説明の文章は、2026-12-10 に確かめ、どれも自分で書いたもので、本の文章の写しや翻訳ではなかった(各章の文書には、出典として本へのリンクがある)。
- **名前とロゴ**: 名前は `Sashimono`(指物。釘を使わずに木を組み合わせて作る家具や道具)。2026-12-09 に `SOIA` と決めたが、2026-12-10 に調べて、同じ名前の Linux の OS などが見つかったので変えた(下の「公開の前の確認」)。ロゴと壁紙は、このリポジトリで自作したもの(`tools/make-branding.ps1`)。

## ソースの提供(GPL などの義務)

GPL(や LGPL)のソフトのバイナリを配るときは、対応するソースを、同じ方法で、または 3 年間有効な書面の申し出で、提供する。
配布元の URL を書くだけでは足りない(配布元が消えることがあるため)。そこで、ISO を公開するときは、次を一緒に公開する。

1. ビルドに使った全ソースとパッチ(`tools/make-source-bundle.sh` で、チェックサムつきで集める)
2. このリポジトリの、ISO を作ったときのコミット(スクリプト、カーネルの設定)

ビルドのスクリプトと設定(`config/config-7.1.8` など)も、ライセンス上は「ソースをビルドするためのスクリプト」にあたるので、一緒に出す。

## 公開の前の確認(2026-12-10)

### 名前(前の名前の SOIA)

前の名前の `SOIA` について。ウェブ検索(英語と日本語)で調べた範囲:

- 「SOIA」という名前の Linux ディストリビューション、OS、ソフトウェアの製品は見つからなかった(似た名前は、サーバー向けの小さなディストリビューション「Sowa」と、ソフトウェアの「SOA Software」「SOI」などの商標)
- 「SOIA」の商標の出願が、検索の要約に出た(カナダの会社による 2026 年の国際出願。指定は宝飾品、紙製品、革製品、衣類、広告、建設などで、ソフトウェアの第 9 類と第 42 類は入っていない、とされる)。**この情報のページは、取得できず(名前の解決に失敗)、中身を確かめていない**
- **まだ調べていないこと**: 日本の特許庁の商標の検索(J-PlatPat)、米国(USPTO)と欧州(EUIPO)の検索での、第 9 類(ソフトウェア)と第 42 類の「SOIA」と、似た呼び方(ソイア)。これらは、検索の画面を人が操作して調べる。商標の判断は、ここでは目安で、法的な判断ではない

2026-12-10 の 2 回目の調べ(Claude が代わりに調べた。商標のデータベースは、J-PlatPat、USPTO、WIPO のどれも、ブラウザーで動く画面か、機械からの読み取りを断る作りで、**中身を見られなかった**。下は、ウェブ検索と GitHub で分かったこと):

- **昭和産業の「SOIA SOIYA(ソイア ソイヤ)」**: 日本の食品の会社が、2024 年 8 月から使う、業務用の植物性食材(大豆たん白)のブランド。報道発表と業界紙には、商標の登録や出願の記載はなかった。食品の区分(第 29 類など)なら、ソフトウェアとは区分が違う。日本で同じ読み方の名前が使われている、という点は知っておく
- **GitHub の `fa4773/SOIA`**: 「AI のエージェントが操作する、オープンソースの Linux の OS。Debian Trixie がもと」(MIT、2026-11-23 に作られた、星 1)。**同じ名前で、同じ分野(Linux の OS)**。小さな個人のプロジェクトに見えるが、混同のおそれはいちばん大きい
- **GitHub の `FengZeng/soia`**: Linux でも動く動画の再生ソフト「Soia」(GPL-3.0、星 223、2026-03 から)。ソフトウェアの分野で、知られている
- **soia-team**(SoiaDeck、SOIA Runtime): 中国語の、AI のエージェントの道具の集まり。「エージェントの OS」とも名乗る
- 商標の登録としての「SOIA」は、ウェブ検索では見つからなかった(似た綴りでは、米国の「SOVIA」の出願中のもの)。ただし、データベースを見られていないので、**ないとは言えない**

→ 利用者が、2026-12-10 に名前を変えると決めた。

### 名前(Sashimono)

新しい名前の候補の Sashimono と Kinari を、2026-12-10 にウェブ検索と GitHub で調べた(Claude。商標のデータベースは、米国の特許商標庁の 1 件のページのほかは見られなかった)。

- **Kinari**: パナソニック ホールディングスが「KINARI」を、米国(登録 7058241、2023-05-23、第 1 類と第 17 類。植物の繊維を使った樹脂の材料)と日本(第 6509964 号)で登録している(米国の特許商標庁のページで確かめた)。ほかに、米国で第 42 類(医療機器の管理のソフトウェアのサービス)の登録があると検索の要約に出た(確かめていない)。日本でも、アプリやサービスの名前に多く使われている。**避けた**
- **Sashimono**: 商標の登録や出願は、ウェブ検索では見つからなかった。ソフトウェアでは、XRP Ledger の Evernode の部品(サーバーで動くもの)、Python の部品(PyPI)、指物の設計の道具、小さな動画編集ソフトがある。どれも OS やデスクトップではない。言葉には、木工の「指物」のほかに、武士が背中に付けた旗(旗指物)の意味もある
- **まだ調べていないこと**: 日本の特許庁の商標の検索(J-PlatPat)での、第 9 類と第 42 類の「SASHIMONO」と「サシモノ」。利用者が、検索の画面を操作して調べる

### Firefox(Mozilla の配布の方針)

Mozilla の「Distribution Policy for Mozilla Software」(https://www.mozilla.org/en-US/about/partnerships/distribution/)と、商標の指針(https://www.mozilla.org/en-US/foundation/trademarks/policy/)を読んだ。要点:

- Mozilla.org の**改変していない** Firefox は、許可なしで配ってよい。条件: 料金を取らない、製品やサービスの購入と結びつけない、配るときに個人の情報を集めない、**どの部分も足さない・消さない・変えない**(例として「拡張機能を足す、既定の設定を変える、検索のコードを変える」を挙げる)、インストールの手順を変えない、**最新の版を配る**(「the most recent version」「the latest stable version」)
- 少しでも変えたものは、Mozilla の書面の許可なしに「Firefox」の名前(商標)で配ってはいけない。許可を求める先は trademark-permissions@mozilla.com
- Linux のディストリビューション、OS への同梱、ISO については、どちらのページにも書かれていない。ESR(延長サポート版)についても書かれていない

Sashimono のいまの入れ方(`scripts/blfs/08-firefox.sh`)と照らすと:

| 点 | いま | 方針との関係 |
|---|---|---|
| 本体のファイル | Mozilla の公式のバイナリ(日本語版)を、SHA-256 を確かめて、そのまま展開 | 合う |
| 料金、個人の情報 | 取らない、集めない | 合う |
| `distribution/policies.json`(`DisableAppUpdate`) | 前は、自動更新を止める設定のファイルを足していた。**2026-12-10 にやめた**(Firefox のフォルダーは公式のまま) | 合う |
| 版 | ESR(153.9.0esr) | 「最新の版」が、ESR を含むのかが書かれていない |
| 更新 | 新しい版は、Sashimono のリポジトリのパッケージで届ける(Firefox は root の場所にあるので、自分では書き換えられず、知らせるだけ) | 更新が遅れると「最新の版」を満たさなくなる |
| 名前とアイコン | メニューに「Firefox ESR」と公式のアイコン | 改変していない版なら、名前で呼んでよいと読める |

**決めたこと**(2026-12-10、利用者): `policies.json` をやめて、完全に改変なしで入れる。Mozilla から返事が来たら見直す。ほかの案は、`policies.json` をやめて完全に改変なしにする、Mozilla に許可を求める、Firefox を ISO に入れない(初回に公式から入れてもらう)、Mozilla の商標を使わない版(ソースから、公式のブランドを外してビルドする)にする、だった。
