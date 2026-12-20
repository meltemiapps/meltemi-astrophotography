#!/usr/bin/env python3
"""Writes App/Resources/gear_catalog.json and theory.json. Edit the texts here and run the script again.
Specifications come from the makers' published data; retailers round weights differently. No prices, because they change."""
import json, pathlib
R = pathlib.Path(__file__).parent.parent / "App/Resources"
A, E, P = "amateur", "enthusiast", "pro"
gear = []
def g(id, name, cat, levels, headline, specs, targets, why, note, goes=()):
    gear.append(dict(id=id, name=name, category=cat, levels=levels, headline=headline, specs=[dict(label=a, value=b) for a, b in specs],
                     targets=targets, why=why, note=note, goesWith=list(goes)))

# Cameras
g("seestar-s50", "ZWO Seestar S50", "camera", [A], "All-in-one smart telescope you run from a phone",
  [("Aperture", "50 mm"), ("Focal length", "250 mm"), ("Focal ratio", "f/5"), ("Sensor", "Sony IMX462, 1920 × 1080"), ("Weight", "about 2.5 kg")],
  ["Orion Nebula", "Andromeda core", "Moon and Sun with the supplied filter"],
  "It finds, tracks and stacks by itself, so a first nebula takes minutes instead of months of learning.",
  "The field is narrow and the resolution is low, so prints stay small. You cannot change the lens or the sensor.", ["power", "sqm"])
g("dwarf-3", "DWARFLAB Dwarf 3", "camera", [A], "Pocket smart telescope for travel",
  [("Aperture", "35 mm"), ("Focal length", "150 mm"), ("Focal ratio", "f/4.3"), ("Sensor", "Sony IMX678, 8.3 MP"), ("Weight", "about 1.35 kg")],
  ["Large nebulae", "Milky Way star clouds", "Sun and Moon"],
  "Light enough for hand luggage, with a wider field and more pixels than most small smart telescopes.",
  "A tripod is not included. The small aperture needs long stacking times on faint targets.", ["tripod", "power"])
g("used-dslr", "Nikon D5300 (used)", "camera", [A], "The low-cost way into deep-sky work",
  [("Sensor", "APS-C CMOS, 24.2 MP"), ("Pixel pitch", "3.9 µm"), ("Weight", "480 g with battery"), ("Screen", "Tilting")],
  ["Milky Way", "Orion Nebula", "Star trails"],
  "Low read noise, a tilting screen and many used bodies on the market. It teaches every basic skill.",
  "Discontinued, so check the shutter count and the battery door before you buy used.", ["samyang-14", "intervalometer", "star-adventurer"])
g("sony-a7iii", "Sony α7 III", "camera", [A, E], "Full-frame all-rounder that is easy to find used",
  [("Sensor", "Full frame, back-illuminated, 24.2 MP"), ("Pixel pitch", "5.9 µm"), ("Weight", "650 g with battery"), ("Battery life", "about 710 shots")],
  ["Milky Way landscapes", "Aurora", "Time-lapse"],
  "Large pixels, clean files at ISO 3200 to 6400 and a strong battery for long nights.",
  "Focus by hand on a bright star at full magnification.", ["sony-20", "sigma-14", "dew"])
g("canon-r6iii", "Canon EOS R6 Mark III", "camera", [E, P], "Modern full-frame body for night landscapes",
  [("Sensor", "Full frame CMOS, 32.5 MP"), ("Pixel pitch", "about 5.2 µm"), ("Lens mount", "Canon RF"), ("Stabiliser", "In the body")],
  ["Milky Way panoramas", "Aurora", "Meteor showers"],
  "More detail than older 24 MP bodies while low-light noise stays well controlled.",
  "Switch the stabiliser and long-exposure noise reduction off when you shoot frames for stacking.", ["dew", "intervalometer"])
g("nikon-z6iii", "Nikon Z6III", "camera", [E, P], "Bright viewfinder and useful night tools",
  [("Sensor", "Full frame, partially stacked, 24.5 MP"), ("Pixel pitch", "5.9 µm"), ("Lens mount", "Nikon Z"), ("Weight", "760 g with battery")],
  ["Milky Way landscapes", "Nightscape video", "Aurora"],
  "Starlight View makes framing in the dark simple, and the red display mode protects your eyes.",
  "Shadows are slightly noisier at base ISO than in the older Z6 II. At astro ISOs the difference is small.", ["sigma-14", "power"])
g("om3-astro", "OM System OM-3 ASTRO", "camera", [E], "Factory-modified for red hydrogen light",
  [("Sensor", "Micro Four Thirds, stacked, 20.4 MP"), ("Pixel pitch", "3.3 µm"), ("Infrared filter", "Tuned to pass H-alpha"), ("Sealing", "Weather-sealed body")],
  ["North America Nebula", "Barnard’s Loop", "Milky Way nebulae"],
  "Records the deep red of emission nebulae that normal cameras block, in a small weatherproof body.",
  "Daylight colours shift, so treat it as a second, dedicated night camera.", ["nomad", "filter"])
g("asi585mc-pro", "ZWO ASI585MC Pro", "camera", [E], "First cooled astronomy camera",
  [("Sensor", "Sony IMX585, 11.2 × 6.3 mm, 8.3 MP"), ("Pixel pitch", "2.9 µm"), ("Read noise", "from about 0.7 e⁻"), ("Full well", "40 ke⁻")],
  ["Small nebulae", "Galaxies", "Planets with long focal lengths"],
  "Sensitive, free of amp glow and able to do both deep-sky and planetary work.",
  "The small sensor suits focal lengths under 400 mm if you want whole nebulae in the frame.", ["evostar-72", "asiair", "filter"])
g("asi533mc-pro", "ZWO ASI533MC Pro", "camera", [E], "Square sensor without amp glow",
  [("Sensor", "Sony IMX533, 11.3 × 11.3 mm, 9 MP"), ("Pixel pitch", "3.76 µm"), ("ADC", "14-bit"), ("Full well", "50 ke⁻")],
  ["Galaxies", "Planetary nebulae", "Star clusters"],
  "Clean calibration, easy processing and a square frame that never needs rotating.",
  "Use it with a short refractor for nebulae or an 8-inch scope for galaxies.", ["redcat-51", "am3", "guide"])
g("asi2600mc-pro", "ZWO ASI2600MC Pro", "camera", [E, P], "The reference cooled colour camera",
  [("Sensor", "Sony IMX571, APS-C, 26 MP"), ("Pixel pitch", "3.76 µm"), ("ADC", "16-bit"), ("Peak quantum efficiency", "about 80%")],
  ["Wide nebula fields", "Galaxy groups", "Mosaics"],
  "A large back-illuminated 16-bit sensor with no amp glow. It matches most modern astrographs.",
  "A monochrome version with filters collects more per hour under city light, but needs more time and planning.", ["esprit-100", "eq6r", "asiair"])

# Lenses
g("samyang-14", "Samyang / Rokinon 14 mm f/2.8", "lens", [A], "Classic low-cost Milky Way lens",
  [("Focal length", "14 mm"), ("Aperture", "f/2.8"), ("Field on full frame", "about 104° × 81°"), ("Focus", "Manual")],
  ["Milky Way arch", "Star trails", "Aurora"],
  "Very wide, sharp enough wide open and well corrected for coma at its price.",
  "Some copies are decentred. Test yours on stars in all four corners and exchange it if one side is soft.", ["used-dslr", "tripod"])
g("viltrox-16", "Viltrox AF 16 mm f/1.8", "lens", [A, E], "Fast wide lens at a moderate price",
  [("Focal length", "16 mm"), ("Aperture", "f/1.8"), ("Filter thread", "77 mm"), ("Mounts", "Sony E, Nikon Z, L")],
  ["Milky Way landscapes", "Aurora", "Meteor showers"],
  "More than twice the light of an f/2.8 lens, and it takes normal screw-in filters.",
  "Stop down to f/2.2 for cleaner corners.", ["sony-a7iii", "filter"])
g("sony-20", "Sony FE 20 mm f/1.8 G", "lens", [E], "Light, sharp and good against coma",
  [("Focal length", "20 mm"), ("Aperture", "f/1.8"), ("Filter thread", "67 mm"), ("Weight", "373 g")],
  ["Milky Way core over land", "Aurora", "Time-lapse"],
  "Small stars into the corners and low weight for a hike or a small tracker.",
  "Sony E mount only. Sigma’s 20 mm f/1.4 DG DN is the L-mount alternative.", ["sony-a7iii", "nomad"])
g("sigma-14", "Sigma 14 mm f/1.4 DG DN Art", "lens", [E, P], "Built for night skies",
  [("Focal length", "14 mm"), ("Aperture", "f/1.4"), ("Mounts", "Sony E and L"), ("Weight", "about 1,170 g")],
  ["Milky Way arch", "Aurora", "Meteor showers"],
  "The fastest 14 mm there is, with a focus lock switch, a heater-strip retainer and a tripod foot.",
  "Heavy and front-bulged, so filters go in the rear holder.", ["dew", "tripod"])
g("samyang-135", "Samyang / Rokinon 135 mm f/2", "lens", [A, E, P], "The wide-field bargain",
  [("Focal length", "135 mm"), ("Aperture", "f/2"), ("Clear aperture", "67 mm"), ("Weight", "about 830 g")],
  ["Rho Ophiuchi", "Andromeda", "North America Nebula", "Orion’s Belt and Sword"],
  "Nearly telescope quality at f/2 to f/2.8. On a small tracker it records nebulae in minutes.",
  "Focus is critical. Use a Bahtinov mask and tape the ring.", ["star-adventurer", "mask", "dew"])

# Telescopes
g("evostar-72", "Sky-Watcher Evostar 72ED DS-Pro", "telescope", [A, E], "Affordable first imaging refractor",
  [("Aperture", "72 mm"), ("Focal length", "420 mm"), ("Focal ratio", "f/5.8"), ("Design", "ED doublet"), ("Weight", "about 2 kg")],
  ["Orion Nebula", "Andromeda", "Rosette Nebula"],
  "Low weight and an ED lens keep the mount and the budget small.",
  "Add a field flattener for round stars in the corners, and check the focuser for slack.", ["star-adventurer", "guide", "mask"])
g("redcat-51", "William Optics RedCat 51", "telescope", [E], "Grab-and-go flat-field astrograph",
  [("Aperture", "51 mm"), ("Focal length", "250 mm"), ("Focal ratio", "f/4.9"), ("Design", "Petzval, 4 elements"), ("Image circle", "45 mm")],
  ["Large nebulae", "Veil Nebula complex", "Comets"],
  "Flat to the corner of full frame without extra correctors or spacing to work out.",
  "Too short for most galaxies.", ["star-adventurer", "asi533mc-pro", "filter"])
g("fra400", "Askar FRA400", "telescope", [E], "Flat field with a little more reach",
  [("Aperture", "72 mm"), ("Focal length", "400 mm"), ("Focal ratio", "f/5.6"), ("Design", "Quintuplet Petzval"), ("Image circle", "44 mm"), ("Weight", "about 3.2 kg with rings")],
  ["Andromeda", "Heart and Soul", "Pleiades"],
  "Covers full frame without a flattener, and an optional reducer makes it faster.",
  "Plan for 5 to 6 kg with camera and guide scope.", ["am3", "asi2600mc-pro", "asiair"])
g("esprit-100", "Sky-Watcher Esprit 100ED", "telescope", [E, P], "Serious triplet for colour-free stars",
  [("Aperture", "100 mm"), ("Focal length", "550 mm"), ("Focal ratio", "f/5.5"), ("Design", "ED triplet with field flattener"), ("Weight", "about 6.3 kg")],
  ["Nebulae in detail", "Galaxy groups", "Mosaics"],
  "Excellent correction and a matched flattener in the box, for much less than premium Japanese glass.",
  "With the camera it needs a mount rated for at least 15 kg.", ["eq6r", "asi2600mc-pro", "guide"])
g("quattro-200", "Sky-Watcher Quattro 200P", "telescope", [E, P], "Fast 8-inch imaging Newtonian",
  [("Aperture", "203 mm"), ("Focal length", "800 mm"), ("Focal ratio", "f/3.9"), ("Design", "Newtonian"), ("Weight", "about 9.5 kg with accessories")],
  ["Galaxies", "Reflection nebulae", "Small emission nebulae"],
  "More light per pound than anything else in this list.",
  "Needs a coma corrector, regular collimation and shelter from wind.", ["eq6r", "collimator", "guide"])
g("edgehd-8", "Celestron EdgeHD 8", "telescope", [P], "Long focal length for small targets",
  [("Aperture", "203 mm"), ("Focal length", "2,032 mm"), ("Focal ratio", "f/10"), ("Design", "Aplanatic Schmidt-Cassegrain"), ("Weight", "6.35 kg")],
  ["Planets", "Small galaxies", "Planetary nebulae"],
  "Planets at full length, galaxies with the 0.7× reducer and very fast work with a HyperStar lens.",
  "At this focal length guiding through an off-axis guider is the reliable choice.", ["eq6r", "guide", "dew"])
g("rasa-8", "Celestron RASA 8", "telescope", [P], "f/2 astrograph for short nights",
  [("Aperture", "203 mm"), ("Focal length", "400 mm"), ("Focal ratio", "f/2"), ("Design", "Rowe-Ackermann Schmidt"), ("Weight", "7.7 kg")],
  ["Faint nebulae", "Dust clouds", "Comets"],
  "Collects in one hour what an f/5.6 refractor needs about eight hours for.",
  "The camera sits in front of the lens, so it needs a small round body. Focus and tilt must be exact.", ["asi533mc-pro", "am5n", "filter"])

# Mounts
g("nomad", "Move Shoot Move Nomad", "mount", [A], "Star tracker for a jacket pocket",
  [("Payload", "about 3.2 kg"), ("Weight", "under 0.5 kg"), ("Alignment", "Laser or polar scope"), ("Best focal length", "up to about 85 mm")],
  ["Tracked Milky Way", "Wide nebula fields"],
  "Small enough to take on every trip, and it lets you expose for minutes instead of seconds.",
  "Laser pointers are restricted in many countries and near airports. The polar scope is the safe choice.", ["sony-20", "tripod"])
g("skyguider", "iOptron SkyGuider Pro", "mount", [A, E], "Compact tracker with guiding port",
  [("Payload", "5 kg with counterweight"), ("Weight", "1.45 kg with base"), ("Guiding", "Right ascension"), ("Battery", "Built in")],
  ["Milky Way nebulae", "Andromeda", "Orion"],
  "Carries a telephoto lens or a small refractor and runs all night from its own battery.",
  "It has no go-to, so you find targets by eye or with plate solving on a computer.", ["samyang-135", "redcat-51"])
g("star-adventurer", "Sky-Watcher Star Adventurer GTi", "mount", [A, E], "Small go-to mount that grows with you",
  [("Payload", "5 kg"), ("Head weight", "2.6 kg"), ("Go-to", "Both axes, Wi-Fi control"), ("Guiding", "Both axes")],
  ["Large nebulae", "Andromeda", "Comets"],
  "Finds targets itself and accepts full guiding, at close to star-tracker size.",
  "Keep the load under about 3.5 kg for exposures longer than two minutes.", ["samyang-135", "redcat-51", "asiair"])
g("am3", "ZWO AM3", "mount", [E], "Light strain-wave mount",
  [("Payload", "8 kg, or 13 kg with counterweight"), ("Head weight", "about 3.9 kg"), ("Drive", "Strain wave, both axes"), ("Balancing", "Not needed")],
  ["Nebulae with small refractors", "Travel to dark sites"],
  "No counterweight to carry and quick to set up in the dark.",
  "Strain-wave mounts must be guided with short guide exposures of about one second.", ["fra400", "asiair", "guide"])
g("eq6r", "Sky-Watcher EQ6-R Pro", "mount", [E, P], "The dependable heavy mount",
  [("Payload", "20 kg"), ("Head weight", "17.3 kg"), ("Drive", "Belt"), ("Tripod weight", "7.5 kg")],
  ["Galaxies", "Long exposures with large telescopes"],
  "Carries an 8-inch telescope steadily, with a large community and good software support.",
  "Heavy. It is happiest in a garden or a permanent pier.", ["esprit-100", "quattro-200", "edgehd-8"])
g("am5n", "ZWO AM5N", "mount", [P], "High payload that still travels",
  [("Payload", "15 kg, or 20 kg with counterweight"), ("Head weight", "about 5.5 kg"), ("Drive", "Strain wave, both axes"), ("Balancing", "Not needed")],
  ["Remote dark sites", "Fast astrographs"],
  "One-hand weight with the payload of a mount three times heavier.",
  "Use the counterweight or a wide pier base with heavy loads, because the tripod can tip.", ["rasa-8", "asiair", "guide"])

# Companion kit
g("tripod", "Solid tripod with a hook", "kit", [A, E, P], "The base of every sharp frame",
  [("Load rating", "at least 3 times your kit"), ("Leg diameter", "28 mm or more"), ("Feet", "Spikes for soft ground")],
  ["Everything"], "Vibration ruins more frames than noise does.", "Keep the centre column down and hang your bag low from the hook.")
g("dew", "Dew heater strip", "kit", [A, E, P], "Keeps the front glass clear",
  [("Power", "5 V USB or 12 V"), ("Use", "From sunset, low setting"), ("Placement", "Next to the front element")],
  ["Humid nights", "Coast and valley sites"], "Fogged glass ends a session without warning.", "Low power early works better than full power late. Too much heat blurs stars.", ["power"])
g("intervalometer", "Intervalometer", "kit", [A, E], "Repeats exposures without touching the camera",
  [("Gap between frames", "1 to 2 s"), ("Connection", "Matches your camera’s remote port"), ("Spare", "Second battery")],
  ["Star trails", "Stacking", "Time-lapse"], "Dozens of equal frames are the raw material for a clean stack.", "Many recent cameras have one built in. Look in the shooting menu first.")
g("headlamp", "Red headlamp", "kit", [A, E, P], "Light that keeps your night vision",
  [("Colour", "Deep red, 620 nm or longer"), ("Brightness", "Dimmable to almost nothing")],
  ["Every field trip"], "Eyes need 20 to 30 minutes to adapt and lose it in a second of white light.", "Choose one that starts in red, not one that passes through white.")
g("mask", "Bahtinov mask", "kit", [A, E, P], "Exact focus in one minute",
  [("Fit", "Lens hood or dew shield diameter"), ("Use on", "A bright star, 2 to 5 s exposures")],
  ["Lenses from 50 mm", "Every telescope"], "The middle spike sits exactly between the other two when focus is right.", "Take it off before the first real frame, and check focus again when the temperature drops by 3 °C.")
g("filter", "Dual-band filter", "kit", [E, P], "Nebulae from a town",
  [("Passes", "H-alpha 656 nm and O III 501 nm"), ("Bandwidth", "3 to 7 nm for bright skies"), ("Use with", "Colour cameras")],
  ["Emission nebulae", "Supernova remnants"], "Cuts most street light and moonlight while the nebula stays.", "It does not help on galaxies, clusters or the Milky Way, which shine in all colours.")
g("guide", "Guide scope and camera", "kit", [E, P], "Round stars in long exposures",
  [("Guide scope", "30 to 50 mm aperture"), ("Guide camera", "Mono, small pixels"), ("Software", "PHD2 or a mount controller")],
  ["Exposures over 2 minutes", "Focal lengths over 200 mm"], "Corrects the mount many times a minute and allows dithering between frames.", "Fix it firmly to the telescope. A guide scope that bends gives trails even with good numbers.")
g("asiair", "ZWO ASIAIR controller", "kit", [E, P], "Runs the whole session from a tablet",
  [("Controls", "Camera, mount, focuser, guiding"), ("Finds targets", "Plate solving"), ("Power outputs", "Four, 12 V")],
  ["Deep-sky sessions"], "Polar alignment, focus, guiding and sequences in one place, without a laptop in the dew.", "Works only with ZWO cameras and supported DSLRs. N.I.N.A. is a free, open-source choice on Windows.", ["power"])
g("power", "Portable power station", "kit", [A, E, P], "A full night away from mains power",
  [("Capacity", "300 Wh or more for a cooled rig"), ("Chemistry", "LiFePO₄ lasts longest"), ("Outputs", "Regulated 12 V and USB-C")],
  ["Remote sites"], "Cooling, dew heaters and a mount together use about 30 to 50 W.", "Cold cuts the capacity. Keep it off the ground and insulated.")
g("collimator", "Laser or Cheshire collimator", "kit", [E, P], "Lines up the mirrors",
  [("For", "Newtonian telescopes"), ("When", "After every car trip"), ("Final check", "A slightly defocused star")],
  ["Fast Newtonians"], "At f/4 even a small error gives comet-shaped stars on one side.", "Collimate the laser itself first by turning it in the focuser.")
g("sqm", "Sky quality meter", "kit", [E, P], "Measures how dark your sky is",
  [("Reading", "Magnitudes per square arcsecond"), ("Natural sky", "about 22.0"), ("City centre", "18 or less")],
  ["Comparing sites"], "A number tells you whether another hour of driving is worth it.", "Measure at the zenith without Moon, and enter the class on the Tonight tab.")
ids = {x["id"] for x in gear}; assert len(ids) == len(gear)
for x in gear: assert set(x["goesWith"]) <= ids, (x["id"], set(x["goesWith"]) - ids)

theory = []
def t(id, title, symbol, minutes, summary, sections, remember):
    theory.append(dict(id=id, title=title, symbol=symbol, minutes=minutes, summary=summary, remember=remember,
                       sections=[dict(heading=h, body=b, points=p) for h, b, p in sections]))
t("exposure", "Exposure triangle for the night sky", "triangle", 5, "Aperture, shutter and ISO when the light is almost gone.", [
  ("Aperture collects the light", "Open the lens as far as the corners allow. Going from f/2.8 to f/2 doubles the light on each pixel. Many lenses draw better stars one third to one stop down, so test yours on a star field and find the widest setting that keeps corner stars small.", ["Wide landscapes: f/1.4 to f/2.8", "Telephoto on a tracker: f/2 to f/4"]),
  ("Shutter time is limited by the Earth", "The sky turns 15 arcseconds every second. On a fixed tripod stars become lines after a few seconds, sooner with longer lenses and smaller pixels. The 500 rule is a quick guess. The NPF rule also counts aperture and pixel size, and fits modern sensors better. A tracker removes the limit.", ["Use the calculator in the Field Guide for your lens", "Stars near the pole move more slowly than stars near the celestial equator"]),
  ("ISO does not add light", "ISO only amplifies what the sensor has already recorded. Raise it until the camera’s read noise no longer matters, often ISO 1600 to 6400, and stop there. Higher values clip star colours and bring no extra detail.", ["Shoot raw files", "Judge the exposure by the histogram: its peak should stand clear of the left edge, at about a quarter to a third of the width"]),
  ("Total time is what counts", "Noise falls with the square root of the total exposure. Four times as many frames give half the noise. Sixty frames of ten seconds beat one frame of thirty seconds.", ["Start: 14 to 24 mm, f/2.8, ISO 3200, time from the NPF rule", "Then add frames, not ISO"])],
  "Open the lens, use the longest time that keeps stars round, set ISO once, and collect many frames.")
t("calibration", "Calibration frames", "square.stack.3d.up", 6, "Darks, flats and biases remove what the camera adds.", [
  ("Darks remove heat and hot pixels", "Put the cap on and shoot with the same exposure time, ISO or gain and temperature as your pictures. Every bright dot in these frames comes from the sensor. Software averages them and takes the pattern away.", ["20 to 30 frames", "With a cooled camera you can build a library at home", "With a normal camera take them at the end of the session, while it is still cold"]),
  ("Flats remove dust and dark corners", "Photograph an evenly lit surface without moving focus or turning the camera. Flats record vignetting and dust shadows, so that software can divide them out.", ["20 to 30 frames", "Same focus, aperture, filter and camera angle as the pictures", "Histogram peak near the middle", "Dawn sky through a white T-shirt works, and so does a tablet showing white"]),
  ("Biases record the read-out pattern", "Use the shortest shutter time with the cap on. Biases describe the electronics alone and are mostly used to calibrate the flats.", ["50 or more frames, they take a minute", "Some modern CMOS cameras behave badly at very short times. Take dark flats instead: the flat’s exposure time with the cap on"]),
  ("Order of work", "Software does it for you: subtract the master dark from the pictures, subtract the bias or dark flat from the flats, then divide the pictures by the master flat.", ["Free, open-source choice: Siril"])],
  "Flats give the biggest improvement. Take them every time, before you take the camera off.")
t("scale", "Field of view and image scale", "viewfinder", 5, "Match the focal length, the sensor and the sky.", [
  ("Field of view", "A shorter focal length or a larger sensor shows more sky. The field in degrees is 2 × arctan(sensor size ÷ (2 × focal length)). The full Moon is half a degree wide and the Andromeda Galaxy about three degrees, six Moons side by side.", ["Milky Way arch: 14 to 24 mm", "Andromeda and large nebulae: 135 to 400 mm", "Most galaxies: 800 mm and more"]),
  ("Image scale", "Image scale tells you how much sky falls on one pixel: 206.265 × pixel pitch in µm ÷ focal length in mm. The result is in arcseconds per pixel.", ["3.76 µm pixels at 400 mm: 1.9 arcseconds per pixel", "3.76 µm pixels at 2,032 mm: 0.38 arcseconds per pixel"]),
  ("Sampling and seeing", "Air blurs stars to about 2 to 4 arcseconds on a normal night. A scale of one third to one half of that blur records all the detail there is. Finer sampling only spreads the light over more pixels, and coarser sampling makes stars blocky.", ["Good range for most sites: 1 to 2 arcseconds per pixel", "Wide-field lenses are always coarser, and that is fine", "Drizzle and dithering can recover detail from coarse sampling"])],
  "Choose the target first, then the focal length that frames it, then check that the scale fits your seeing.")
t("alignment", "Polar alignment and autoguiding", "scope", 7, "Let the mount follow the sky exactly.", [
  ("Why align", "An equatorial mount cancels the Earth’s rotation when its axis points at the celestial pole. An error makes stars drift and the picture rotate around the guide star.", ["Wide lenses on a tracker: within 5 to 10 arcminutes", "Telescopes: within 1 to 2 arcminutes"]),
  ("How to align", "Level the tripod and set the altitude to your latitude. In the north, Polaris lies about 0.6 degrees from the true pole, so place it on the correct spot of the reticle and not in the centre. In the south, use the faint trapezium in Octans around Sigma Octantis.", ["Start in nautical twilight, as soon as Polaris shows", "Plate-solving tools such as SharpCap, N.I.N.A. and ASIAIR measure the error for you", "Check again after you load the telescope"]),
  ("What guiding does", "A second camera watches one or more stars and sends small corrections to the mount. It removes the gear’s periodic error and slow drift, but it cannot fix wind, loose cables or a mount that carries too much.", ["Guide exposures: 2 to 3 s for geared mounts, 0.5 to 1 s for strain-wave mounts", "Total error below your image scale gives round stars", "Balance slightly heavy to the east on geared mounts"]),
  ("Dither", "Move the mount by a few pixels between frames. Hot pixels and pattern noise then land in a different place each time and disappear in the stack.", ["Every frame for long exposures, every 3 to 5 frames for short ones"])],
  "Most trailing comes from loose parts, cable drag and balance. Check those before you change guiding settings.")
t("stacking", "Stacking and noise reduction", "square.3.layers.3d.down.right", 6, "Turn many noisy frames into one clean picture.", [
  ("Why stacking works", "The signal from the sky is the same in every frame, while noise is random. The average of N frames keeps the signal and lowers the noise by the square root of N.", ["4 frames: half the noise", "16 frames: a quarter", "100 frames: a tenth"]),
  ("The steps", "Sort out bad frames first. Then calibrate, find the stars, align all frames to the best one, and combine them with rejection so that satellites and aircraft vanish.", ["Throw away frames with clouds, trails or poor focus", "Sigma clipping needs at least 10 to 15 frames", "Landscapes: stack sky and foreground separately and blend them"]),
  ("Stretch", "A stacked file is linear and looks black. Remove gradients and set the colour while it is still linear, then brighten it in several small steps. Protect the star cores so that they keep their colour.", ["Order: crop, gradient, colour, noise, stretch, detail", "Keep the background dark grey and never pure black"]),
  ("Noise reduction", "Reduce noise gently and early, before the strong stretch. Smooth colour noise more than brightness noise. If dust lanes look like plastic, it was too much.", ["More exposure time always beats stronger noise reduction", "Open-source tools: Siril, GraXpert, GIMP", "On the Mac, Siril runs natively"])],
  "Good data needs little processing. One more clear night helps more than any filter.")
R.mkdir(parents=True, exist_ok=True)
for name, data in (("gear_catalog", gear), ("theory", theory)):
    (R / f"{name}.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n")
print(len(gear), "gear items,", len(theory), "theory modules")
