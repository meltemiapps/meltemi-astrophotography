// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// Estimates how bright the sky is from the size and distance of cities, without any network access.
/// Walker's law: a city of P people at d kilometres adds about 0.01 * P * d^-2.5 of the natural sky's brightness.
/// Only larger cities are listed, so a village next to you is not counted. The app says so and lets you set your own class.
enum LightPollution {
    struct City: Sendable { let name: String; let latitude, longitude, population: Double }

    static func distance(_ la1: Double, _ lo1: Double, _ la2: Double, _ lo2: Double) -> Double {
        let r = Double.pi / 180, a = pow(sin((la2 - la1) * r / 2), 2) + cos(la1 * r) * cos(la2 * r) * pow(sin((lo2 - lo1) * r / 2), 2)
        return 12742 * asin(min(1, sqrt(a)))
    }

    /// Estimated zenith brightness in magnitudes per square arcsecond. 22.0 is a natural sky.
    static func skyBrightness(latitude: Double, longitude: Double) -> Double {
        let glow = cities.reduce(0.0) { sum, c in
            let d = distance(latitude, longitude, c.latitude, c.longitude)
            return d > 400 ? sum : sum + 0.01 * c.population * pow(max(d, 3 + sqrt(c.population) / 250), -2.5)
        }
        return 22 - 2.5 * log10(1 + glow)
    }
    static func bortle(brightness m: Double) -> Int {
        switch m {
        case 21.99...: 1
        case 21.89...: 2
        case 21.69...: 3
        case 20.49...: 4
        case 19.50...: 5
        case 18.94...: 6
        case 18.38...: 7
        case 17.80...: 8
        default: 9
        }
    }
    /// Never better than 2, because small places nearby are not in the list.
    static func bortle(latitude: Double, longitude: Double) -> Int { max(2, bortle(brightness: skyBrightness(latitude: latitude, longitude: longitude))) }

    static func title(_ bortle: Int) -> String {
        switch bortle {
        case 1: String(localized: "Excellent dark site")
        case 2: String(localized: "Truly dark site")
        case 3: String(localized: "Rural sky")
        case 4: String(localized: "Rural to suburban")
        case 5: String(localized: "Suburban sky")
        case 6: String(localized: "Bright suburban")
        case 7: String(localized: "Suburban to urban")
        case 8: String(localized: "City sky")
        default: String(localized: "Inner city sky")
        }
    }
    static func advice(_ bortle: Int) -> String {
        switch bortle {
        case ...2: String(localized: "The Milky Way shows structure to the naked eye. Shoot broadband targets and wide fields without filters.")
        case 3: String(localized: "The Milky Way is clear, with some glow on the horizon. Point away from the glow and shoot above 30°.")
        case 4: String(localized: "The Milky Way is visible but washed out low down. Galaxies and nebulae work well with longer total exposure.")
        case 5...6: String(localized: "Only hints of the Milky Way. Use more and shorter exposures, or a dual-band filter on emission nebulae.")
        default: String(localized: "Stay with the Moon, planets, bright clusters and narrowband nebulae, or travel to darker sky.")
        }
    }

    /// Name, latitude, longitude, thousands of people in the built-up area (rounded).
    /// The two towns on La Palma count for a quarter, because the island's Sky Law limits their street lighting.
    static let cities: [City] = table.split(separator: "\n").compactMap { row in
        let f = row.split(separator: ",")
        guard f.count == 4, let la = Double(f[1]), let lo = Double(f[2]), let p = Double(f[3]) else { return nil }
        return City(name: String(f[0]), latitude: la, longitude: lo, population: p * 1000)
    }
    private static let table = """
    London,51.51,-0.13,9800
    Birmingham,52.48,-1.89,2600
    Manchester,53.48,-2.24,2700
    Leeds,53.80,-1.55,1900
    Glasgow,55.86,-4.25,1000
    Liverpool,53.41,-2.98,900
    Newcastle,54.97,-1.61,800
    Sheffield,53.38,-1.47,700
    Nottingham,52.95,-1.15,750
    Bristol,51.45,-2.59,650
    Edinburgh,55.95,-3.19,520
    Cardiff,51.48,-3.18,480
    Leicester,52.64,-1.13,520
    Belfast,54.60,-5.93,600
    Southampton,50.90,-1.40,850
    Brighton,50.83,-0.14,480
    Bournemouth,50.72,-1.88,470
    Middlesbrough,54.57,-1.23,380
    Stoke,53.00,-2.18,370
    Hull,53.74,-0.33,310
    Plymouth,50.38,-4.14,260
    Swansea,51.62,-3.94,300
    Norwich,52.63,1.30,210
    Aberdeen,57.15,-2.09,210
    Dundee,56.46,-2.97,150
    Exeter,50.72,-3.53,130
    Carlisle,54.89,-2.93,75
    Ayr,55.46,-4.63,60
    Dumfries,55.07,-3.61,33
    Bangor,53.23,-4.13,18
    Inverness,57.48,-4.22,50
    Dublin,53.35,-6.26,1300
    Cork,51.90,-8.47,210
    Paris,48.86,2.35,10900
    Lyon,45.76,4.84,1700
    Marseille,43.30,5.37,1600
    Lille,50.63,3.07,1050
    Toulouse,43.60,1.44,1000
    Bordeaux,44.84,-0.58,950
    Nice,43.70,7.27,950
    Nantes,47.22,-1.55,650
    Strasbourg,48.57,7.75,480
    Madrid,40.42,-3.70,6200
    Barcelona,41.39,2.17,4800
    Valencia,39.47,-0.38,1600
    Seville,37.39,-5.98,1100
    Malaga,36.72,-4.42,900
    Bilbao,43.26,-2.93,900
    Zaragoza,41.65,-0.89,680
    Granada,37.18,-3.60,400
    Murcia,37.99,-1.13,650
    Palma,39.57,2.65,450
    Las Palmas,28.12,-15.43,600
    Santa Cruz de Tenerife,28.47,-16.25,450
    Santa Cruz de La Palma,28.68,-17.76,4
    Los Llanos,28.66,-17.91,5
    Lisbon,38.72,-9.14,2700
    Porto,41.15,-8.61,1300
    Rome,41.90,12.50,3900
    Milan,45.46,9.19,4900
    Naples,40.85,14.27,3600
    Turin,45.07,7.69,1500
    Palermo,38.12,13.36,850
    Genoa,44.41,8.93,680
    Bologna,44.49,11.34,650
    Florence,43.77,11.26,800
    Bari,41.12,16.87,700
    Catania,37.50,15.09,650
    Venice,45.44,12.32,500
    Cagliari,39.22,9.12,360
    Athens,37.98,23.73,3500
    Thessaloniki,40.64,22.94,1000
    Patras,38.25,21.73,200
    Heraklion,35.34,25.13,180
    Larissa,39.64,22.42,150
    Volos,39.36,22.94,125
    Ioannina,39.66,20.85,100
    Chania,35.51,24.02,90
    Rhodes,36.43,28.22,90
    Kalamata,37.04,22.11,60
    Corfu,39.62,19.92,40
    Mytilene,39.11,26.55,35
    Argostoli,38.18,20.49,11
    Ermoupoli,37.44,24.94,13
    Naxos Town,37.10,25.38,9
    Mykonos Town,37.45,25.33,9
    Fira,36.42,25.43,8
    Nicosia,35.17,33.36,330
    Limassol,34.68,33.04,240
    Berlin,52.52,13.40,4300
    Hamburg,53.55,9.99,2100
    Munich,48.14,11.58,2000
    Cologne,50.94,6.96,2100
    Essen,51.46,7.01,5000
    Frankfurt,50.11,8.68,2300
    Stuttgart,48.78,9.18,1900
    Amsterdam,52.37,4.90,1900
    Rotterdam,51.92,4.48,2200
    Brussels,50.85,4.35,2100
    Antwerp,51.22,4.40,1000
    Zurich,47.38,8.54,1300
    Geneva,46.20,6.14,600
    Vienna,48.21,16.37,2000
    Prague,50.08,14.44,1400
    Budapest,47.50,19.04,2300
    Warsaw,52.23,21.01,2300
    Krakow,50.06,19.94,900
    Katowice,50.26,19.02,2300
    Copenhagen,55.68,12.57,1400
    Stockholm,59.33,18.07,1650
    Gothenburg,57.71,11.97,650
    Oslo,59.91,10.75,1050
    Bergen,60.39,5.32,270
    Tromso,69.65,18.96,45
    Helsinki,60.17,24.94,1350
    Reykjavik,64.15,-21.94,220
    Bucharest,44.43,26.10,1900
    Sofia,42.70,23.32,1250
    Belgrade,44.79,20.45,1400
    Zagreb,45.81,15.98,800
    Tirana,41.33,19.82,800
    Istanbul,41.01,28.98,15500
    Izmir,38.42,27.14,3000
    Ankara,39.93,32.86,5300
    Antalya,36.90,30.70,1300
    Kyiv,50.45,30.52,3000
    Moscow,55.76,37.62,17000
    Saint Petersburg,59.93,30.34,5400
    Cairo,30.04,31.24,21000
    Casablanca,33.57,-7.59,3700
    Marrakesh,31.63,-8.00,1000
    Tel Aviv,32.08,34.78,3500
    Dubai,25.20,55.27,3600
    Riyadh,24.71,46.68,7500
    Nairobi,-1.29,36.82,5500
    Cape Town,-33.92,18.42,4600
    Johannesburg,-26.20,28.05,9500
    Windhoek,-22.56,17.08,430
    New York,40.71,-74.01,19500
    Los Angeles,34.05,-118.24,14500
    Chicago,41.88,-87.63,8900
    Houston,29.76,-95.37,6700
    Dallas,32.78,-96.80,7100
    Philadelphia,39.95,-75.17,5700
    Washington,38.91,-77.04,5200
    Miami,25.76,-80.19,6100
    Atlanta,33.75,-84.39,5500
    Boston,42.36,-71.06,4500
    Phoenix,33.45,-112.07,4500
    San Francisco,37.77,-122.42,6300
    Seattle,47.61,-122.33,3700
    San Diego,32.72,-117.16,3100
    Denver,39.74,-104.99,2900
    Las Vegas,36.17,-115.14,2300
    Salt Lake City,40.76,-111.89,1200
    Tucson,32.22,-110.97,900
    Flagstaff,35.20,-111.65,77
    Albuquerque,35.08,-106.65,780
    El Paso,31.76,-106.49,850
    Minneapolis,44.98,-93.27,2900
    Detroit,42.33,-83.05,3800
    St Louis,38.63,-90.20,2200
    Kansas City,39.10,-94.58,1700
    Portland,45.52,-122.68,2100
    Sacramento,38.58,-121.49,2000
    San Antonio,29.42,-98.49,2100
    Austin,30.27,-97.74,1900
    Orlando,28.54,-81.38,2000
    Tampa,27.95,-82.46,2800
    Charlotte,35.23,-80.84,1500
    Pittsburgh,40.44,-80.00,1700
    Honolulu,21.31,-157.86,850
    Hilo,19.71,-155.08,45
    Anchorage,61.22,-149.90,280
    Toronto,43.65,-79.38,6300
    Montreal,45.50,-73.57,4100
    Vancouver,49.28,-123.12,2500
    Calgary,51.05,-114.07,1400
    Mexico City,19.43,-99.13,21800
    Guadalajara,20.66,-103.35,5200
    Monterrey,25.69,-100.32,5000
    Puebla,19.04,-98.21,3100
    Tijuana,32.51,-117.04,2100
    Leon,21.12,-101.68,1700
    Queretaro,20.59,-100.39,1400
    Merida,20.97,-89.62,1200
    Cancun,21.16,-86.85,950
    Oaxaca,17.07,-96.73,600
    Hermosillo,29.07,-110.96,900
    La Paz,24.14,-110.31,250
    Bogota,4.71,-74.07,10700
    Lima,-12.05,-77.04,10700
    Santiago,-33.45,-70.67,6800
    La Serena,-29.90,-71.25,480
    Antofagasta,-23.65,-70.40,390
    Calama,-22.46,-68.93,170
    Buenos Aires,-34.60,-58.38,15300
    Sao Paulo,-23.55,-46.63,22000
    Rio de Janeiro,-22.91,-43.17,13500
    Tokyo,35.68,139.69,37000
    Osaka,34.69,135.50,19000
    Nagoya,35.18,136.91,9500
    Fukuoka,33.59,130.40,2600
    Sapporo,43.06,141.35,2600
    Sendai,38.27,140.87,1500
    Hiroshima,34.39,132.46,1400
    Naha,26.21,127.68,820
    Taipei,25.03,121.57,7000
    Taichung,24.15,120.67,2700
    Kaohsiung,22.63,120.30,2700
    Tainan,22.99,120.21,1300
    Hsinchu,24.80,120.97,700
    Hualien,23.99,121.60,170
    Hong Kong,22.32,114.17,7500
    Seoul,37.57,126.98,24500
    Busan,35.18,129.08,3400
    Singapore,1.35,103.82,5900
    Bangkok,13.76,100.50,17000
    Delhi,28.61,77.21,32000
    Mumbai,19.08,72.88,23500
    Bengaluru,12.97,77.59,13500
    Sydney,-33.87,151.21,4900
    Melbourne,-37.81,144.96,5000
    Brisbane,-27.47,153.03,2500
    Perth,-31.95,115.86,2100
    Adelaide,-34.93,138.60,1350
    Canberra,-35.28,149.13,460
    Auckland,-36.85,174.76,1500
    Wellington,-41.29,174.78,400
    Christchurch,-43.53,172.64,390
    Queenstown,-45.03,168.66,30
    """
}
