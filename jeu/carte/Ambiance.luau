-- Nuit de fête : ciel, brume violette, lumières qui débordent un peu.
local O = require("./outils")
local creer, hex = O.creer, O.hex

local lumieres = O.jeu:GetService("Lighting")
lumieres.ClockTime = 0
lumieres.Brightness = 1.2
lumieres.Ambient = hex("6A5FA8")
lumieres.OutdoorAmbient = hex("7468B8")
lumieres.GlobalShadows = true
lumieres.ExposureCompensation = 0.25
lumieres.FogEnd = 100000
lumieres.Technology = O.Enum.Technology.ShadowMap
creer("BloomEffect", lumieres, { Intensity = 0.7, Size = 28, Threshold = 1.6 })
creer("ColorCorrectionEffect", lumieres, { Saturation = 0.12, Contrast = 0.06 })
creer("Sky", lumieres, { StarCount = 5000, CelestialBodiesShown = true })
creer("Atmosphere", lumieres, { Density = 0.22, Color = hex("7A4FC0"), Decay = hex("2B1760"), Glare = 0, Haze = 1.2, Offset = 0 })

return nil
