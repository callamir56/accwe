Config                      = {}
Config.Locale               = 'en'

Config.Accounts             = { 'bank', 'black_money' }
Config.AccountLabels        = { bank = _U('bank'), black_money = _U('black_money') }
Config.TargetDistance       = 4

Config.EnableSocietyPayouts = false 
Config.ShowDotAbovePlayer   = false
Config.DisableWantedLevel   = true
Config.EnableHud            = true 

Config.PaycheckInterval     = 15 * 60000
Config.MaxPlayers           = GetConvarInt('sv_maxclients', 128)

Config.EnableDebug          = false


Config.Locations = {
    {name = "mc" , title = "Mechanic Area" , coords = vector3(-380.25, -83.77, 45.66)},
    {name = "md" , title = "Medical Area" , coords = vector3(243.48, -566.35, 43.28)},
    {name = "tx" , title = "Taxi Area" , coords = vector3(930.94, -189.99, 74.16)},
    {name = "ss" , title = "Sandy Shore Area" , coords = vector3(1730.72, 3709.05, 34.18)},
    {name = "pb" , title = "Paleto Bay Area" , coords = vector3(109.19, 6600.69, 32.06)},
    {name = "ap" , title = "AirPort Area" , coords = vector3(-1000.56, -2833.46, 13.95)},
    {name = "jc" , title = "Job Center Area" , coords = vector3(-293.58, -966.72, 31.21)},
    {name = "gg" , title = "Random Grage" , coords = vector3(371.04, -753.22, 29.28)},
    {name = "pd" , title = "Police Area" , coords = vector3(381.24, -999.03, 29.44)},
    {name = "ay" , title = "Army Area" , coords = vector3(-1961.28, 3016.41, 32.81)},
    {name = "rj" , title = "Robbery jewelry" , coords = vector3(-638.4, -239.58, 38.04)},
    {name = "gc" , title = "Garage Center" , coords = vector3(214.59, -817.05, 30.66)}
}


