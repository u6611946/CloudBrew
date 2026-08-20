import SwiftUI
import Combine

/// The illustration/state the cauldron scene should currently display.
enum SceneState: Equatable {
    /// No ingredients added yet.
    case idle
    /// One ingredient added.
    case progress1
    /// Two ingredients added.
    case progress2
    /// The last combo was incorrect; flashing animation in progress.
    case wrong
    /// The correct combo was brewed.
    case win
    /// The pool ran out of ingredients before a correct combo was found.
    case lose
}

/// Drives the core game loop: tracks the ingredient pool, what's currently in the
/// cauldron, and the resulting scene/message shown to the player. `ContentView`
/// observes this object and stays free of game logic (MVVM split).
final class CauldronViewModel: ObservableObject {

    /// Ingredients still available in the tray, waiting to be picked.
    @Published var pool: [Ingredient] = []

    /// Ingredients the player has added to the cauldron so far this round.
    @Published var cauldronItems: [Ingredient] = []

    /// The ingredient currently tapped/highlighted in the tray, if any.
    @Published var selectedIngredientID: UUID?

    /// Current illustration/state the view should render.
    @Published var scene: SceneState = .idle

    /// Toggled during the "wrong combo" flash to alternate between two frames.
    @Published var wrongFrameIsAlt = false

    /// Whether the player has dismissed the intro screen and started playing.
    @Published var hasStarted = false

    /// User-facing status text shown above the ingredient tray.
    @Published var message: String = "Drag or tap an ingredient, then add it to the cauldron. Need more help? Tap 🪄!"

    /// True once the round has ended in a win or a loss.
    @Published var isGameOver = false

    /// The only combination of ingredient types that clears the sky.
    private let correctCombo: Set<IngredientType> = [.dewDrop, .sunflowerPetal, .seedling]

    /// Number of ingredients required to attempt a brew.
    private let comboSize = 3

    /// How many copies of each ingredient type are seeded into the pool.
    private let copiesPerType = 3

    /// Drives the alternating "wrong" animation; invalidated on restart/deinit.
    private var wrongFlashTimer: Timer?

    init() {
        setupPool()
    }

    /// Resets the whole round: reshuffles a fresh ingredient pool, clears the
    /// cauldron, and returns the scene/message to their starting state.
    func setupPool() {
        wrongFlashTimer?.invalidate()
        pool = IngredientType.allCases.flatMap { type in
            (0..<copiesPerType).map { _ in Ingredient(type: type) }
        }.shuffled()

        cauldronItems = []
        selectedIngredientID = nil
        scene = .idle
        message = "Drag or tap an ingredient, then add it to the cauldron. Need more help? Tap 🪄!"
        isGameOver = false
    }

    /// Moves an ingredient from the pool into the cauldron (via drag-and-drop or
    /// tap-to-add), then either updates progress or evaluates the combo once
    /// three ingredients have been added.
    func dropIngredient(_ ingredient: Ingredient) {
        guard !isGameOver else { return }
        guard let index = pool.firstIndex(where: { $0.id == ingredient.id }) else { return }

        let item = pool.remove(at: index)
        cauldronItems.append(item)
        selectedIngredientID = nil

        if cauldronItems.count == comboSize {
            evaluateCombo()
        } else {
            SoundManager.shared.play("pop")
            let remaining = comboSize - cauldronItems.count
            message = remaining == 1
                ? "One more ingredient to go!"
                : "\(remaining) more ingredients to go!"
            scene = cauldronItems.count == 1 ? .progress1 : .progress2
        }
    }

    /// Toggles selection on a tray ingredient. Tapping the already-selected
    /// ingredient deselects it, supporting the tap-to-select-then-tap-cauldron flow.
    func selectIngredient(_ ingredient: Ingredient) {
        guard !isGameOver else { return }
        selectedIngredientID = (selectedIngredientID == ingredient.id) ? nil : ingredient.id
    }

    /// Adds whichever ingredient is currently selected to the cauldron.
    /// Called when the player taps the cauldron after selecting from the tray.
    func addSelectedToCauldron() {
        guard let selectedID = selectedIngredientID,
              let ingredient = pool.first(where: { $0.id == selectedID }) else { return }
        dropIngredient(ingredient)
    }

    /// Checks the 3 ingredients currently in the cauldron against `correctCombo`.
    /// A win clears the cauldron and ends the game; a wrong mix consumes those
    /// ingredients permanently (they are not returned to the pool) and may end
    /// the game if too few ingredients remain to try again.
    private func evaluateCombo() {
        let types = Set(cauldronItems.map { $0.type })

        if types == correctCombo {
            cauldronItems.removeAll()
            scene = .win
            message = "The sky clears! The sun breaks through and the cloud smiles again."
            isGameOver = true
            SoundManager.shared.play("win")
        } else {
            cauldronItems.removeAll()
            message = "That combination isn't quite right. Try again."
            flashWrong()
            checkForGameOver()
        }
    }

    /// Plays the "wrong combo" sound and alternates `wrongFrameIsAlt` every
    /// 0.16s for 5 ticks to create a simple two-frame flash animation, then
    /// returns to `.idle` (unless the game has already ended).
    private func flashWrong() {
        scene = .wrong
        wrongFrameIsAlt = false
        SoundManager.shared.play("wrong")

        var ticks = 0
        wrongFlashTimer?.invalidate()
        wrongFlashTimer = Timer.scheduledTimer(withTimeInterval: 0.16, repeats: true) { [weak self] timer in
            guard let self else { return }
            DispatchQueue.main.async {
                self.wrongFrameIsAlt.toggle()
                ticks += 1
                if ticks >= 5 {
                    timer.invalidate()
                    if !self.isGameOver {
                        self.scene = .idle
                    }
                }
            }
        }
    }

    /// Ends the round as a loss if fewer ingredients remain in the pool than
    /// are needed for another attempt.
    private func checkForGameOver() {
        guard pool.count < comboSize, !isGameOver else { return }
        scene = .lose
        isGameOver = true
        message = "Out of ingredients. The cloud stays grey, but don't worry, you can always try again."
        SoundManager.shared.play("lose")
    }

    /// Starts a brand new round from scratch.
    func restart() {
        setupPool()
    }

    /// Dismisses the intro screen and reveals the game view.
    func startGame() {
        hasStarted = true
    }
}
