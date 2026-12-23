# 메인 화면·설정·멈춤을 실제로 눌러 본다. 화면은 art_source/_menu_*.png에 남는다.
# 사용: bash art_source/menu.sh  (InkShaman 폴더에서)
#       bash art_source/menu.sh pack  웹 빌드 뒤에, 묶음 파일로 같은 시험을 한다. 묶는 과정에서 값이 빠지는 일이 있다.
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py; W="$(pwd -W)"
export PYTHONUTF8=1
if [ "$1" = pack ]; then
	python $H "$G" --timeout 160 -- --main-pack "$W/build/web/index.pck" --fixed-fps 60 --disable-vsync --audio-driver Dummy --resolution 1280x720 --log-file "$W/art_source/_menu_pack.log" -- menu pack > /dev/null
	echo "[묶음 $?]"; grep -E "실패|시험|ERROR|WARNING|at:" art_source/_menu_pack.log
	exit
fi
python $H "$G" --timeout 100 -- --headless --path "$W" --import --log-file "$W/art_source/_import.log" > /dev/null
grep -E "ERROR|at:" art_source/_import.log
look() {   # 로그 이름, 창 크기, 시험
	python $H "$G" --timeout 160 -- --path "$W" --fixed-fps 60 --disable-vsync --audio-driver Dummy --resolution $2 --log-file "$W/art_source/_menu$1.log" -- menu $3 > /dev/null
	echo "[menu $3 $2] $?
$(grep -E "실패|시험|ERROR|WARNING|at:" "art_source/_menu$1.log")"
}
look "" 1280x720 "" & look _wide 1680x720 "tabs wide" & look _tall 960x720 "tabs tall" & look _tabs 1280x720 tabs & wait
python art_source/menu_sheet.py
