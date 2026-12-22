# 화면 밖에서 시험 조작을 재생해 영상으로 남긴다(_demo.mp4, _fight.mp4, _edges.mp4, _death.mp4, _grow.mp4, _full.mp4, _swarm.mp4, _late.mp4, _dawn.mp4, _guests.mp4, _boss.mp4). 귀신 200마리의 속도는 방해가 없게 따로 잰다.
# 사용: bash art_source/check.sh  (InkShaman 폴더에서)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py; W="$(pwd -W)"
SAY="error|warning|목숨|다시|처치|레벨|발 위치|마리|끝|보스"
python $H "$G" --timeout 100 -- --headless --path "$W" --import
film() {
	python $H "$G" --timeout 170 -- --path "$W" --write-movie "$W/art_source/_$1.avi" --fixed-fps 60 --log-file "$W/art_source/_$1.log" -- "$1"
	grep -iE "$SAY" "art_source/_$1.log"
	ffmpeg -y -v error -i "art_source/_$1.avi" -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k "art_source/_$1.mp4" && ls -la "art_source/_$1.mp4"
}
film demo & film guests & film boss & film fight & film edges & film crowd & film death & film grow & film full & film swarm & film late & film dawn & wait
for how in "crowd" "crowd mortal" "full"; do
	python $H "$G" --timeout 100 -- --path "$W" --disable-vsync --log-file "$W/art_source/_speed.log" -- $how
	echo "[$how]"; grep -iE "error|warning|처치|마리" art_source/_speed.log
done
