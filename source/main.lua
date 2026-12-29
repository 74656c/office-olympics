-- 9 to 5 Games
import "CoreLibs/graphics"
import "strings"
import "util"
import "sfx"
import "save"
import "schedule"
import "scenes/title"
import "scenes/clock"
import "scenes/intro"
import "scenes/score"
import "scenes/results"
import "events/elevator"
import "events/badge"
import "events/coffee"
import "events/pour"
import "events/microwave"
import "events/pencil"
import "events/plane"
import "events/chair"
import "game"

playdate.display.setRefreshRate(50)
Game.start()

function playdate.update()
    Game.update()
end
