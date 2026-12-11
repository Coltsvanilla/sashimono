# 段階6: 実機の重さを直す(GPU のドライバ)

2026-12-12。0.1 を実機(東芝 dynabook B65/J)で使うと、実用にならないほど重かった。原因は、画面の描画に、実機の GPU のドライバがなかったこと。

## 原因

`scripts/blfs/02-3-mesa.sh` が、Mesa を `gallium-drivers=svga,softpipe`、`llvm=disabled` で作っていた。
`svga` は VirtualBox と VMware だけで使えるドライバで、`softpipe` は CPU で描く予備の仕組み(いちばん遅い)。
実機の Intel や AMD の GPU には対応するドライバがなく、X の描画(glamor)、xfwm4、Firefox、VSCodium の全部が softpipe を通っていた。
0.1 は VM で確かめていたので、気づけなかった。

もう 1 つ小さいもの: カーネルの CPU の速さの標準が `userspace` だった(acpi-cpufreq の機械で、起動したときの速さのまま固定される)。

## 直したもの

| 何を | どう |
| --- | --- |
| Mesa(`02-3-mesa.sh`) | `iris,crocus,radeonsi,r600,nouveau,llvmpipe,svga,virgl` に。`llvm=enabled`。作ったあとに、ドライバが入ったことを確かめる |
| LLVM など(`02-3-llvm.sh`) | LLVM 22.1.8(clang つき。compiler-rt なし)、SPIRV-Headers、SPIRV-Tools、SPIRV-LLVM-Translator、libclc。BLFS の本の通り。iris に SPIRV-LLVM-Translator と libclc、radeonsi と llvmpipe に LLVM が要る |
| 作るときだけのものを消す(`02-3-llvm-prune.sh`) | Mesa が実行のときに使うのは、`libLLVM.so.22.1` と `libSPIRV-Tools*.so` だけ。残りは約 460 MB の静的ライブラリを含め、消す。パッケージの記録も、消したあとの状態に合わせる |
| CMake を前に移す(`02-3-cmake.sh`) | LLVM が CMake を使うので、`04-1-base.sh` の中の libxml2、nghttp2、curl、libarchive、libuv、CMake を、Mesa の前に移した |
| GPU のファームウェア(`19-1-gpu-firmware.sh`) | linux-firmware から、i915、xe、amdgpu、radeon、nvidia(GSP を除く)。約 60 MB(zstd のまま) |
| カーネル(`config/config-7.3.8`) | `DRM_AMDGPU`、`DRM_RADEON`、`DRM_NOUVEAU`、`DRM_XE` をモジュールに。`DRM_VGEM` を組み込みに(llvmpipe に要る)。CPU の速さの標準を `schedutil` に |
| initramfs(`config/initramfs/mkinitramfs`) | 組み込みの i915 が、起動のすぐあとに読むファームウェアを、initramfs に入れる(48 ファイル。`modules.builtin.modinfo` の `i915.firmware=` から) |
| パッケージの依存(`tools/sashimono-mkpkg.py`、`config/pacman/depends.txt`) | `mesa: llvm SPIRV-Tools`、`linux: linux-firmware linux-firmware-gpu`。0.1 の人が更新したとき、Mesa だけ新しくなって、ライブラリが足りなくなることを防ぐ |

## 結果

作ったツリー: `/mnt/lfs-gpu`(公開した 0.1 の木 `/mnt/lfs-final3` の複製の上に、足した)。登録は 326 個(0.1 は 323 個。llvm、SPIRV-Tools、linux-firmware-gpu が増えた)。

- **VM のライブ起動**(VirtualBox、BIOS、3D なし): デスクトップが出る。`glxinfo -B` が `llvmpipe (LLVM 22.1.8, 256 bits)`、OpenGL 4.6(Mesa 26.1.7)。0.1 は softpipe だった。iris と radeonsi は、VM では確かめられない(実機が要る)
- **更新の配り方**(`bash tools/test-gpu-update.sh`。0.1 の公開版の木の複製の中で、新しいリポジトリから `sashimono-update apply`): 変わったパッケージは 7 個(合計約 175 MB)。mesa が llvm と SPIRV-Tools を引き込み、linux が linux-firmware-gpu を引き込む。libgallium に足りないライブラリはなく、`pacman -Qk` で欠けはなく、前のカーネルが `.old` に残る
- 最初の試験で、mesa の依存に SPIRV-Tools を書き漏らしていて、libgallium が `libSPIRV-Tools.so` を見つけられないことが分かった(依存に足した)
- ISO は 1,476,388,864 バイト(0.1 は 1,355,313,152 バイト。2 GiB の上限まで約 670 MB)

- **実機(東芝 dynabook B65/J、USB メモリからのライブ起動、2026-12-12)**: `glxinfo -B` の `OpenGL renderer string` が `Mesa Intel(R) HD Graphics 620 (KBL GT2)`。iris で描いている(0.1 は softpipe のはず)

## 躓いたこと

- LLVM のコンパイルを 20 並列にすると、メモリ 16 GB で OOM になった(clang の Sema などは 1 つで約 1 GB)。コンパイルは 8 並列、リンクは 2 並列にした
- NVIDIA の GSP を入れないと、その先を指していたリンクが行き先を失い、スクリプトの検査で止まった。リンクを消すようにした
- 試験の後片付けで、`pacman-key --init` が起こす gpg-agent が残り、複製を外せなかった(試験の最後で止める)

## まだ確かめていないこと

- 実機の体感の速さ(Firefox、VSCodium)と、CPU の速さの方式(`scaling_driver`、`scaling_governor`)。iris で描いていることは確かめた(上)
- AMD(amdgpu、radeonsi)と NVIDIA(nouveau)は、機械がなく、確かめていない。AMD と NVIDIA のドライバはモジュールなので、起動のとき X が先に始まると、greeter(ログイン画面)が llvmpipe になることがある(ログインしたあとのセッションは、ドライバが読み込まれたあと)。早い時期にドライバを読む(initramfs に入れる)かどうかは、実機で見てから決める
- NVIDIA の Turing 以降の GSP のファームウェア(約 100 MB)は入れていない。その世代では nouveau が動かず、llvmpipe で描く
- 動画の再生を GPU で行う部品(libva、intel-media-driver)は、動画のアプリ(段階 1)と合わせて入れる

## 追記: 音がホワイトノイズになった(2026-12-12)

GPU の直しを入れた ISO を実機(東芝 dynabook B65/J)で試すと、スピーカーから出る音がホワイトノイズだった(YouTube を再生したとき。音量を下げてもノイズは小さくならなかった)。

- **原因の見立て**: カーネルの設定で、HD-audio のコーデックのドライバ(Realtek、HDMI、Conexant、Cirrus、VIA、CMedia)が全部切れていて、汎用のドライバだけで動いていた。dynabook の多くが持つ Realtek のチップでは、汎用のドライバだとミキサーの割り当てがずれる。この設定は 0.1 からの引き継ぎ(GPU の直しで音の部分は変えていない)。HDMI の音も出ない状態だった
- **直し**: `config/config-7.3.8` で、`SND_HDA_CODEC_REALTEK`、`HDMI`、`CONEXANT`、`CIRRUS`、`VIA`、`CMEDIA` をモジュールにした。`09-kernel.sh` の確認に、Realtek、HDMI、Conexant を足した。更新の置き場の linux は 7.3.8-4
- **結果**: 実機で YouTube の音が正しく再生された。VM(Intel HDA の模擬)では、直す前から PipeWire の出力は見えていた(VM には Realtek のチップがないので、VM では確かめられなかった)。`tools/test-gpu-update.sh` に、コーデックのモジュールが入ったことの確認を足し、全部 OK
- ISO は 1,476,546,560 バイト(sha256 `0f2244fa…da3076`)

躓いたこと: VM のキーボードは jp106 で、`&` などが化けるため、診断のコマンドは記号を避けて打った。
