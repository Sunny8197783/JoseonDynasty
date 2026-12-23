# 난이도 재기: 화면 없이 빠르게 여러 판을 통째로 돌려, 언제 쓰러지고 레벨이 얼마나 오르는지 본다.
# 사용: bash art_source/nights.sh 8 [job=shaman] [old]  (InkShaman 폴더에서. 숫자는 판 수, old는 새 공격 네 가지를 뺀 것)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py; W="$(pwd -W)"; many="${1:-8}"; shift
night() {
	n="$1"; shift; log="art_source/_night_$n${*//[ =]/_}.log"
	python $H "$G" --timeout 280 -- --headless --fixed-fps 60 --path "$W" --log-file "$W/$log" -- night "seed=$n" "$@" > /dev/null
	echo "[$n $*] $(grep -E '끝' "$log") | 맞은 때: $(grep -oE '맞음 [0-9.]+' "$log" | grep -oE '[0-9.]+' | tr '\n' ' ')| 레벨 5·10·15·20: $(grep -E '레벨 (5|10|15|20):' "$log" | grep -oE '[0-9.]+초' | tr '\n' ' ') 보스: $(grep -oE '보스 (나타남|쓰러짐) [0-9.]+' "$log" | grep -oE '[0-9.]+' | tr '\n' ' ') $(grep -ciE 'error' "$log")건 오류"
}
{ for i in $(seq 1 "$many"); do night "$i" "$@" & [ $((i % 14)) = 0 ] && wait; done; night 100 idle "$@" & wait; } | tee "art_source/_nights.txt"
PYTHONUTF8=1 python - <<'P'
import re
t = [(end, int(x)) for end, x in re.findall(r"^\[\d+\b(?! idle).*?끝: (\S+), 버틴 시간 (\d+)", open("art_source/_nights.txt", encoding="utf-8").read(), re.M)]
print(f"판 {len(t)}, 평균 {sum(x for _, x in t) / len(t):.0f}초, 새벽까지 {sum(end == '새벽' for end, _ in t)}판")
P
