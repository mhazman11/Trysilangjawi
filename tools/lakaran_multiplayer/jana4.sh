#!/bin/sh
# Jana gambar v4 daripada lakaran4.html
cd "$(dirname "$0")"; D=$(pwd -W); T=$(cygpath -w "$TEMP"); mkdir -p v4
g(){ "/c/Program Files/Google/Chrome/Application/chrome.exe" --headless=new --user-data-dir="$T\\lakaran-$1" --allow-file-access-from-files --hide-scrollbars --force-device-scale-factor=2 --window-size=960,540 --virtual-time-budget=8000 --screenshot="$D/v4/$2.png" "file:///$D/lakaran4.html#$1" >/dev/null 2>&1; }
g lobi 3_lobi & g hutan 4a_hutan & g salji 4b_salji & g pasir 4c_padang_pasir & wait
g gunung 4d_gunung & g kuiz 5_kuiz & g bos 6_bos & g akhir 7_akhir & wait
cp v3/1_home.png v3/2_bilik.png v4/
