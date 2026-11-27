import Foundation

struct ItemPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let category: ItemCategory
    let symbol: String
    let intervalDays: Int
    let expiryMonths: Int?
    let detail: String

    init(
        _ id: String,
        _ name: String,
        category: ItemCategory,
        symbol: String,
        intervalDays: Int,
        expiryMonths: Int? = nil,
        detail: String
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.symbol = symbol
        self.intervalDays = intervalDays
        self.expiryMonths = expiryMonths
        self.detail = detail
    }

    /// What to show on the row: "Every 3 months" or "Expires 10 years after manufacture".
    var scheduleText: String {
        if let expiryMonths {
            return "Expires \(expiryMonths / 12) years after manufacture"
        }
        return Fmt.interval(intervalDays)
    }
}

extension ItemPreset {
    static let all: [ItemPreset] = [
        // Filters & air
        ItemPreset("hvac-filter", "HVAC / furnace filter", category: .filters, symbol: "wind",
                   intervalDays: 90,
                   detail: "Dust, pollen and pet hair load it up. Check monthly, replace quarterly."),
        ItemPreset("air-purifier-filter", "Air purifier filter", category: .filters, symbol: "aqi.medium",
                   intervalDays: 180,
                   detail: "A clogged HEPA filter moves less air and costs more energy."),
        ItemPreset("vacuum-filter", "Vacuum filter", category: .filters, symbol: "wind",
                   intervalDays: 90,
                   detail: "Wash or swap it before suction drops off."),
        ItemPreset("humidifier-filter", "Humidifier filter", category: .filters, symbol: "humidity.fill",
                   intervalDays: 180,
                   detail: "Mineral build-up turns into mist you breathe."),
        ItemPreset("range-hood-filter", "Range hood filter", category: .filters, symbol: "fan.fill",
                   intervalDays: 90,
                   detail: "Grease-soaked mesh is a fire risk."),
        ItemPreset("fridge-water-filter", "Refrigerator water filter", category: .filters, symbol: "refrigerator.fill",
                   intervalDays: 180,
                   detail: "Most fridges ask for a change every six months."),
        ItemPreset("pitcher-filter", "Water pitcher filter", category: .filters, symbol: "drop.fill",
                   intervalDays: 60,
                   detail: "Two months or 150 litres, whichever comes first."),
        ItemPreset("coffee-descale", "Coffee machine descale", category: .filters, symbol: "cup.and.saucer.fill",
                   intervalDays: 90,
                   detail: "Scale kills the boiler and the taste."),
        ItemPreset("washer-clean", "Washing machine clean cycle", category: .filters, symbol: "washer.fill",
                   intervalDays: 30,
                   detail: "Stops detergent film and mildew in the drum."),
        ItemPreset("dryer-vent", "Dryer vent clean", category: .filters, symbol: "wind",
                   intervalDays: 365,
                   detail: "Lint-clogged vents are a leading cause of house fires."),

        // Bath & personal
        ItemPreset("toothbrush-head", "Toothbrush head", category: .personal, symbol: "sparkles",
                   intervalDays: 90,
                   detail: "Frayed bristles stop cleaning and start harbouring bacteria."),
        ItemPreset("razor-blade", "Razor blade", category: .personal, symbol: "scissors",
                   intervalDays: 30,
                   detail: "A dull blade drags and causes razor burn."),
        ItemPreset("contact-lens-case", "Contact lens case", category: .personal, symbol: "eye.fill",
                   intervalDays: 30,
                   detail: "Cases are a common source of eye infections. Replace monthly."),
        ItemPreset("mascara", "Mascara", category: .personal, symbol: "paintbrush.pointed.fill",
                   intervalDays: 90,
                   detail: "Eye makeup is the usual culprit in repeat eye infections."),
        ItemPreset("sunscreen", "Sunscreen bottle", category: .personal, symbol: "sun.max.fill",
                   intervalDays: 365,
                   detail: "Most sunscreens lose potency a year after opening."),
        ItemPreset("loofah", "Loofah / bath sponge", category: .personal, symbol: "bubbles.and.sparkles.fill",
                   intervalDays: 30,
                   detail: "Warm and wet is exactly what bacteria want."),

        // Home safety
        ItemPreset("smoke-alarm-unit", "Smoke alarm unit", category: .safety, symbol: "smoke.fill",
                   intervalDays: 3650,
                   detail: "Sensors degrade. Replace the whole alarm after 10 years."),
        ItemPreset("smoke-alarm-battery", "Smoke alarm battery", category: .safety, symbol: "battery.100",
                   intervalDays: 365,
                   detail: "A year is the standard for 9V alarms."),
        ItemPreset("co-alarm-unit", "Carbon monoxide alarm", category: .safety, symbol: "carbon.monoxide.cloud.fill",
                   intervalDays: 2555,
                   detail: "CO sensors have a fixed 5–7 year life."),
        ItemPreset("extinguisher-service", "Fire extinguisher service", category: .safety, symbol: "wrench.and.screwdriver.fill",
                   intervalDays: 2190,
                   detail: "Six years between services for most dry-chemical units."),
        ItemPreset("extinguisher-replace", "Fire extinguisher replace", category: .safety, symbol: "flame.fill",
                   intervalDays: 4380,
                   detail: "Twelve years is the usual end of life."),
        ItemPreset("first-aid-restock", "First-aid kit restock", category: .safety, symbol: "cross.case.fill",
                   intervalDays: 365,
                   detail: "Check for expired antiseptic, gloves and missing supplies."),
        ItemPreset("medicine-check", "Medicine cabinet check", category: .safety, symbol: "pills.fill",
                   intervalDays: 180,
                   detail: "Clear out anything past its expiry — twice a year is enough."),
        ItemPreset("emergency-water", "Emergency water", category: .safety, symbol: "drop.fill",
                   intervalDays: 180,
                   detail: "Stored water goes stale. Rotate it every six months."),
        ItemPreset("emergency-food", "Emergency food supply", category: .safety, symbol: "carrot.fill",
                   intervalDays: 365,
                   detail: "Rotate the pantry so nothing expires in the box."),

        // Kitchen
        ItemPreset("dish-sponge", "Dish sponge", category: .kitchen, symbol: "sparkles",
                   intervalDays: 14,
                   detail: "Sponges are the germiest thing in most kitchens. Two weeks."),
        ItemPreset("cutting-board", "Cutting board", category: .kitchen, symbol: "fork.knife",
                   intervalDays: 365,
                   detail: "Deep knife grooves trap bacteria and can't be cleaned out."),
        ItemPreset("dish-brush", "Dish brush", category: .kitchen, symbol: "paintbrush.fill",
                   intervalDays: 60,
                   detail: "Splayed bristles stop scrubbing properly."),
        ItemPreset("nonstick-pan", "Non-stick pan", category: .kitchen, symbol: "frying.pan.fill",
                   intervalDays: 730,
                   detail: "Flaking coating means it's done — usually after two years of daily use."),
        ItemPreset("food-containers", "Plastic food containers", category: .kitchen, symbol: "shippingbox.fill",
                   intervalDays: 365,
                   detail: "Stained, scratched plastic holds onto smells and bacteria."),

        // Kids & baby
        ItemPreset("car-seat", "Car seat", category: .kids, symbol: "car.side.fill",
                   intervalDays: 0, expiryMonths: 120,
                   detail: "Seats expire 6–10 years from the manufacture date stamped on the shell."),
        ItemPreset("bottle-nipples", "Bottle nipples", category: .kids, symbol: "waterbottle.fill",
                   intervalDays: 60,
                   detail: "Silicone breaks down with heat and repeated washing."),
        ItemPreset("pacifier", "Pacifier", category: .kids, symbol: "teddybear.fill",
                   intervalDays: 60,
                   detail: "Check for tears every few weeks and replace at two months."),
        ItemPreset("pump-parts", "Breast pump parts", category: .kids, symbol: "gearshape.2.fill",
                   intervalDays: 60,
                   detail: "Valves and membranes stretch and lose suction."),
        ItemPreset("kids-toothbrush", "Kids toothbrush", category: .kids, symbol: "sparkles",
                   intervalDays: 90,
                   detail: "Same three-month rule, but they chew the bristles."),

        // Car
        ItemPreset("wiper-blades", "Wiper blades", category: .car, symbol: "windshield.front.and.wiper",
                   intervalDays: 365,
                   detail: "Sun and grit shred the rubber in about a year."),
        ItemPreset("engine-oil", "Engine oil & filter", category: .car, symbol: "drop.fill",
                   intervalDays: 180,
                   detail: "Six months even on low mileage — oil degrades with time."),
        ItemPreset("tire-rotation", "Tire rotation", category: .car, symbol: "tire",
                   intervalDays: 180,
                   detail: "Rotating evens out wear and protects the warranty."),
        ItemPreset("cabin-air-filter", "Cabin air filter", category: .car, symbol: "wind",
                   intervalDays: 365,
                   detail: "It's what stands between you and traffic exhaust."),
        ItemPreset("brake-fluid", "Brake fluid", category: .car, symbol: "drop.fill",
                   intervalDays: 730,
                   detail: "It absorbs water over time, which lowers the boiling point."),
        ItemPreset("car-battery", "Car battery", category: .car, symbol: "bolt.car.fill",
                   intervalDays: 1460,
                   detail: "Four years is typical before a battery starts letting you down."),

        // Pets
        ItemPreset("flea-tick", "Flea & tick treatment", category: .pets, symbol: "pawprint.fill",
                   intervalDays: 30,
                   detail: "Monthly, all year round in most climates."),
        ItemPreset("heartworm", "Heartworm preventive", category: .pets, symbol: "pills.fill",
                   intervalDays: 30,
                   detail: "Missing a dose leaves a gap in protection."),
        ItemPreset("pet-toothbrush", "Pet toothbrush", category: .pets, symbol: "sparkles",
                   intervalDays: 90,
                   detail: "Swap it before the bristles splay."),
        ItemPreset("pet-water-filter", "Pet fountain filter", category: .pets, symbol: "drop.fill",
                   intervalDays: 30,
                   detail: "Fountains clog fast — cat hair and food debris."),

        // Tech
        ItemPreset("airtag-battery", "AirTag battery", category: .tech, symbol: "battery.100",
                   intervalDays: 365,
                   detail: "About a year of normal use."),
        ItemPreset("smart-lock-battery", "Smart lock batteries", category: .tech, symbol: "lock.fill",
                   intervalDays: 180,
                   detail: "Don't wait for the low-battery chirp at the door."),
        ItemPreset("robot-vacuum-filter", "Robot vacuum filter", category: .tech, symbol: "robotic.vacuum.fill",
                   intervalDays: 60,
                   detail: "Clogged filters cost suction and spread dust."),
        ItemPreset("robot-vacuum-brush", "Robot vacuum brush", category: .tech, symbol: "paintbrush.fill",
                   intervalDays: 180,
                   detail: "Bristles wear flat and stop agitating carpet."),

        // Outdoor
        ItemPreset("running-shoes", "Running shoes", category: .outdoor, symbol: "figure.run",
                   intervalDays: 180,
                   detail: "Cushioning dies around 500–800 km, long before the sole looks worn."),
        ItemPreset("bike-helmet", "Bike helmet", category: .outdoor, symbol: "helmet.fill",
                   intervalDays: 1825,
                   detail: "Foam degrades in five years even with no impact."),
        ItemPreset("chain-lube", "Bike chain lube", category: .outdoor, symbol: "bicycle",
                   intervalDays: 30,
                   detail: "Monthly keeps the drivetrain quiet and cheap to own."),
        ItemPreset("camping-water-filter", "Camping water filter", category: .outdoor, symbol: "drop.fill",
                   intervalDays: 365,
                   detail: "Filters dry out and crack between seasons.")
    ]
}
