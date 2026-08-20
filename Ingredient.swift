import Foundation

/// A kind of ingredient the player can add to the cauldron. Three of these
/// ("clean" ones) make up the winning combo; the rest are decoys/distractions.
enum IngredientType: String, CaseIterable, Identifiable {
    case dewDrop = "Dew Drop"
    case sunflowerPetal = "Sunflower Petal"
    case seedling = "Seedling"
    case oilDrop = "Oil Drop"
    case plasticShard = "Plastic Shard"
    case ember = "Warm Ember"

    var id: String { rawValue }

    /// The emoji shown for this ingredient in the tray.
    var symbol: String {
        switch self {
        case .dewDrop: return "💧"
        case .sunflowerPetal: return "🌻"
        case .seedling: return "🌱"
        case .oilDrop: return "🛢️"
        case .plasticShard: return "🥤"
        case .ember: return "🔥"
        }
    }

    /// Whether this ingredient belongs to the pollution-free trio that wins the
    /// game. Not used directly by the view model's win check (which compares
    /// against `correctCombo`), but documents intent for anyone reading the enum.
    var isClean: Bool {
        switch self {
        case .dewDrop, .sunflowerPetal, .seedling: return true
        case .oilDrop, .plasticShard, .ember: return false
        }
    }
}

/// A single ingredient instance sitting in the pool or cauldron. Each copy gets
/// its own `id` even when two ingredients share the same `type`, so duplicates
/// (e.g. three Sunflower Petals) can be told apart and selected individually.
struct Ingredient: Identifiable, Equatable {
    let id = UUID()
    let type: IngredientType
}
