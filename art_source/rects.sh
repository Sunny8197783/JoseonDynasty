# 웹 묶음에서 화면 배치가 풀리지 않았는지 원본과 견준다. 웹 빌드 뒤에 돌린다.
# 사용: bash art_source/rects.sh  (InkShaman 폴더에서)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; W="$(pwd -W)"; S="$W/art_source/rects.gd"
"$G" --headless --path "$W" --script "$S" 2>&1 | grep "^자리" > art_source/_rects_source.txt &
"$G" --headless --main-pack "$W/build/web/index.pck" --script "$S" 2>&1 | grep "^자리" > art_source/_rects_pack.txt & wait
wc -l < art_source/_rects_source.txt
diff art_source/_rects_source.txt art_source/_rects_pack.txt && echo "모두 같음"
