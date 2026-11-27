import Foundation

/// Advisory fit check for a growing child. Limits vary by seat, so this stays
/// deliberately approximate and always points back to the seat's label.
struct CarSeatFit {
    let title: String
    let detail: String
    let isOutgrown: Bool
}

extension TrackedItem {
    var carSeatFit: CarSeatFit? {
        guard isExpiryTracked else { return nil }
        guard childHeightCm > 0 || childWeightKg > 0 else { return nil }

        if childHeightCm >= 145 || childWeightKg >= 36.3 {
            return CarSeatFit(
                title: "Probably outgrown",
                detail: "Most harnessed seats and high-back boosters top out near 145 cm / 36 kg. Check the label on the shell or your manual before the next trip.",
                isOutgrown: true
            )
        }
        if childHeightCm >= 110 || childWeightKg >= 18.1 {
            return CarSeatFit(
                title: "Booster range",
                detail: "At this size many seats move to a belt-positioning booster. Keep the harness if your seat still allows it — it is safer for longer.",
                isOutgrown: false
            )
        }
        return CarSeatFit(
            title: "Within seat limits",
            detail: "Keep your child rear-facing for as long as the seat's height and weight limits allow.",
            isOutgrown: false
        )
    }
}
