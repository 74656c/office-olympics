-- 9 to 5 Games
import "CoreLibs/graphics"
import "strings"
import "util"
import "sfx"
import "mic"
import "save"
import "online"
import "schedule"
import "scenes/title"
import "scenes/arcade"
import "scenes/reset"
import "scenes/clock"
import "scenes/intro"
import "scenes/score"
import "scenes/results"
import "scenes/today"
import "events/elevator"
import "events/hat"
import "events/coffee"
import "events/pour"
import "events/cooler"
import "events/microwave"
import "events/soup"
import "events/pencil"
import "events/stamp"
import "events/plane"
import "events/ball"
import "events/vending"
import "events/shredder"
import "events/chair"
import "events/printer"
import "events/home"
import "game"
import "gallery" -- temporary: every screen, for checking art and text

playdate.display.setRefreshRate(50)
Game.start()

function playdate.update()
    Game.update()
end
