#!/bin/bash
# 段階3: 一般ユーザーを作る。root で実行する(LFS の中の chroot でも、起動した LFS でもよい)。
#   DISTRO_USER=名前 sudo bash 00-user.sh     (既定の名前は user)
# wheel グループに入れる(sudo が使える。sudo は 01-tools.sh で入る)。
# パスワードはここでは決めない。12-image.sh の最後で、対話で設定する。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

NAME=${DISTRO_USER:-user}
if id "$NAME" > /dev/null 2>&1; then
  echo "--- skip: user $NAME exists"
else
  useradd -m -s /bin/bash -G wheel "$NAME"
fi
echo "=== ALL OK: user $NAME ==="
