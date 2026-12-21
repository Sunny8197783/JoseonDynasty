# 화면 밖에서 정해진 조작을 재생해 영상으로 남긴다. 사용: bash art_source/check.sh  (InkShaman 폴더에서)
G="C:/Users/$USERNAME/Desktop/Godot_v4.7.2-stable_win64.exe"; H=../NightDrum/Tools/run_hidden.py
python $H "$G" --timeout 100 -- --headless --path "$(pwd -W)" --import
python $H "$G" --timeout 100 -- --path "$(pwd -W)" --write-movie "$(pwd -W)/art_source/_demo.avi" --fixed-fps 60 --log-file "$(pwd -W)/art_source/_demo.log" -- demo
grep -iE "error|warning" art_source/_demo.log
ffmpeg -y -v error -i art_source/_demo.avi -c:v libx264 -crf 18 -pix_fmt yuv420p -an art_source/_demo.mp4 && ls -la art_source/_demo.mp4
