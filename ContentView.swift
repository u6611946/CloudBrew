import SwiftUI
import UniformTypeIdentifiers

/// Root game view. Owns the `CauldronViewModel` and renders whichever image
/// matches the current `SceneState`, plus the ingredient tray, status message,
/// and help/restart controls layered on top.
struct ContentView: View {
    @StateObject private var viewModel = CauldronViewModel()
    @State private var showHelp = false

    /// Maps the view model's abstract `SceneState` to a concrete asset name.
    private var sceneImageName: String {
        switch viewModel.scene {
        case .idle: return "one"
        case .progress1: return "after_ingredient_1"
        case .progress2: return "after_ingredient_2"
        case .win: return "correct"
        case .lose: return "outofingerdients"
        case .wrong: return viewModel.wrongFrameIsAlt ? "wrong_ingredients_2" : "wrong_ingredients_1"
        }
    }

    var body: some View {
        ZStack {
            gameView

            if !viewModel.hasStarted {
                IntroView(onPlay: { viewModel.startGame() })
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.hasStarted)
        .sheet(isPresented: $showHelp) {
            HelpView()
        }
    }

    /// The main gameplay layer: background scene art, the invisible cauldron
    /// drop/tap target, progress badge, help/restart buttons, status message,
    /// and the scrollable ingredient tray.
    private var gameView: some View {
        GeometryReader { geo in
            ZStack {
                Image(sceneImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .accessibilityHidden(true)

                Color.clear
                    .frame(width: geo.size.width * 0.42, height: geo.size.height * 0.15)
                    .position(x: geo.size.width * 0.47, y: geo.size.height * 0.47)
                    .contentShape(Rectangle())
                    .onTapGesture { viewModel.addSelectedToCauldron() }
                    .onDrop(of: [.text], delegate: CauldronDropDelegate(viewModel: viewModel))
                    .accessibilityLabel("Cauldron")
                    .accessibilityHint("Double tap to add the selected ingredient")
                    .accessibilityAddTraits(.isButton)

                Text("\(viewModel.cauldronItems.count)/3")
                    .font(.system(.caption, design: .rounded).bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.purple.opacity(0.85)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1))
                    .position(x: geo.size.width * 0.47, y: geo.size.height * 0.38)
                    .allowsHitTesting(false)
                    .accessibilityLabel("\(viewModel.cauldronItems.count) of 3 ingredients added")

                VStack(spacing: 6) {
                    HStack {
                        Spacer()
                        Button(action: { showHelp = true }) {
                            Text("🪄")
                                .font(.title2)
                                .padding(8)
                                .background(Circle().fill(Color.black.opacity(0.35)))
                        }
                        .accessibilityLabel("How to play")
                    }
                    .padding(.horizontal)

                    Spacer()

                    if viewModel.isGameOver {
                        Button(action: { viewModel.restart() }) {
                            // "Play Again" reads better after a win; "Try Again" fits
                            // the loss state, where the player is retrying, not replaying.
                            Text(viewModel.scene == .win ? "Play Again" : "Try Again")
                                .font(.system(.body, design: .rounded).bold())
                                .padding(.horizontal, 28)
                                .padding(.vertical, 14)
                                .background(Color.white)
                                .foregroundColor(.purple)
                                .cornerRadius(14)
                        }
                        .padding(.bottom, 20)
                        .accessibilityHint("Starts a new round with a fresh set of ingredients")
                    }

                    Text(viewModel.message)
                        .font(.system(.subheadline, design: .rounded).bold())
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(10)
                        .background(Color.black.opacity(0.4))
                        .cornerRadius(10)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 8)
                        .accessibilityLabel(viewModel.message)

                    ingredientTray
                }
                .padding(.top, geo.safeAreaInsets.top + 12)
                .padding(.bottom, geo.safeAreaInsets.bottom)
            }
            .ignoresSafeArea()
        }
    }

    /// Horizontally scrolling row of available ingredients, each tappable
    /// (select-then-add) or draggable directly onto the cauldron.
    private var ingredientTray: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            HStack(spacing: 14) {
                ForEach(viewModel.pool) { ingredient in
                    IngredientChip(
                        ingredient: ingredient,
                        isSelected: viewModel.selectedIngredientID == ingredient.id
                    )
                    .onTapGesture { viewModel.selectIngredient(ingredient) }
                    .onDrag {
                        NSItemProvider(object: ingredient.id.uuidString as NSString)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 4)
        }
        .frame(height: 108)
        .background(Color.black.opacity(0.3))
    }
}

/// Full-screen title card shown before the player taps "Play".
struct IntroView: View {
    let onPlay: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                Image("Play")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .accessibilityHidden(true)

                Color.black.opacity(0.35)

                VStack(spacing: 18) {
                    Spacer()

                    Text("Cloudbrew")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: .purple.opacity(0.7), radius: 3, x: 0, y: 3)
                        .accessibilityAddTraits(.isHeader)

                    Text("The sky above is choking on smoke. Help the witch brew a potion from clean ingredients to clear the pollution and bring the bright back.")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.black.opacity(0.4))
                        )
                        .padding(.horizontal, 24)

                    Button(action: onPlay) {
                        Text("Play")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .padding(.horizontal, 50)
                            .padding(.vertical, 16)
                            .background(Color.purple)
                            .foregroundColor(.white)
                            .cornerRadius(16)
                    }
                    .padding(.top, 6)
                    .accessibilityHint("Starts the game")

                    Spacer()
                    Spacer()
                }
                .padding()
            }
        }
        .ignoresSafeArea()
    }
}

/// Sheet explaining the rules, presented when the player taps the 🪄 button.
struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("🧙‍♀️ How to Brew")
                .font(.system(.title2, design: .rounded).bold())
                .accessibilityAddTraits(.isHeader)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("1. Drag an ingredient onto the cauldron, or tap it and then tap the cauldron to add it.")
                    Text("2. Watch the number above the pot. It shows how many ingredients you've added out of 3.")
                    Text("3. You need 3 different clean ingredients. Adding the same one more than once, like three Sunflower Petals, will not work.")
                    Text("4. A wrong mix uses up those 3 ingredients for good, so they won't come back. Choose carefully!")
                    Text("5. Run out of ingredients before finding the right mix, and the cloud stays grumpy. ")
                }
                .font(.system(.body, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            }

            Button("Got it!") { dismiss() }
                .font(.system(.body, design: .rounded).bold())
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple)
                .foregroundColor(.white)
                .cornerRadius(12)
        }
        .padding()
        .presentationDetents([.medium, .large])
    }
}

/// A single tappable/draggable ingredient card in the tray, with a highlighted
/// style when selected.
struct IngredientChip: View {
    let ingredient: Ingredient
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(ingredient.type.symbol)
                .font(.system(size: 24))
            Text(ingredient.type.rawValue)
                .font(.system(.caption2, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .frame(width: 66)
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(isSelected ? 0.5 : 0.2))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.yellow, lineWidth: isSelected ? 3 : 0)
        )
        .scaleEffect(isSelected ? 1.12 : 1.0)
        .offset(y: isSelected ? -6 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ingredient.type.rawValue)
        .accessibilityValue(isSelected ? "Selected" : "")
        .accessibilityAddTraits(.isButton)
    }
}

/// Handles ingredients dropped onto the cauldron drop target: resolves the
/// dragged UUID back to an `Ingredient` and forwards it to the view model.
struct CauldronDropDelegate: DropDelegate {
    let viewModel: CauldronViewModel

    /// Reads the dragged item's UUID string, looks up the matching pool
    /// ingredient on the main thread, and drops it into the cauldron.
    func performDrop(info: DropInfo) -> Bool {
        guard let provider = info.itemProviders(for: [.text]).first else { return false }
        provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let idString = object as? String,
                  let uuid = UUID(uuidString: idString) else { return }
            DispatchQueue.main.async {
                if let ingredient = viewModel.pool.first(where: { $0.id == uuid }) {
                    viewModel.dropIngredient(ingredient)
                }
            }
        }
        return true
    }
}

#Preview {
    ContentView()
}
