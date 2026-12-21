# 화면 밖에서 두 가지 시험 조작을 동시에 재생해 영상으로 남긴다(_demo.mp4, _fight.mp4). 사용: bash art_source/check.sh  (InkShaman 폴더에서)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py; W="$(pwd -W)"
python $H "$G" --timeout 100 -- --headless --path "$W" --import
film() {
	python $H "$G" --timeout 100 -- --path "$W" --write-movie "$W/art_source/_$1.avi" --fixed-fps 60 --log-file "$W/art_source/_$1.log" -- "$1"
	grep -iE "error|warning|처치" "art_source/_$1.log"
	ffmpeg -y -v error -i "art_source/_$1.avi" -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k "art_source/_$1.mp4" && ls -la "art_source/_$1.mp4"
}
film demo & film fight & wait
