# 난이도 재기: 화면 없이 빠르게 여러 판을 통째로 돌려, 언제 쓰러지고 레벨이 얼마나 오르는지 본다.
# 사용: bash art_source/nights.sh 8  (InkShaman 폴더에서. 숫자는 판 수)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py; W="$(pwd -W)"
night() {
	python $H "$G" --timeout 280 -- --headless --fixed-fps 60 --path "$W" --log-file "$W/art_source/_night_$1.log" -- night "seed=$1" $2 > /dev/null
	echo "[$1 $2] $(grep -E '끝' "art_source/_night_$1.log") | 맞은 때: $(grep -oE '맞음 [0-9.]+' "art_source/_night_$1.log" | grep -oE '[0-9.]+' | tr '\n' ' ')| 레벨 5·10·15·20: $(grep -E '레벨 (5|10|15|20):' "art_source/_night_$1.log" | grep -oE '[0-9.]+초' | tr '\n' ' ') $(grep -ciE 'error' "art_source/_night_$1.log")건 오류"
}
for i in $(seq 1 "${1:-8}"); do night "$i" & done; night 100 idle & wait
