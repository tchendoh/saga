//
//  PositionLabView.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Deux façons de passer de l'ile au choix du chapitre. La position d'essai est à part : la vraie ne change pas.
struct PositionLabView: View {
    let content: SagaContent
    @State var position: String

    @State private var version = Version.bubble
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Version: String, CaseIterable {
        case bubble = "Bulle"
        case popover = "Popover"
    }

    var body: some View {
        CardList {
            Section {
                Picker("Essai", selection: $version) {
                    ForEach(Version.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .cardRow()
            }
            ForEach(content.characters(at: position).sortedByName()) {
                CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
            }
        }
        .contentMargins(.bottom, version == .bubble ? 80 : 0, for: .scrollContent)
        .accessibilityHidden(version == .bubble && isOpen)
        .overlay {
            if version == .bubble { bubble }
        }
        .toolbar {
            if version == .popover {
                ToolbarItem(placement: .bottomBar) {
                    island().popover(isPresented: $isOpen) {
                        panel()
                            .frame(width: 340)
                            // Sans ceci, un iPhone en ferait un sheet.
                            .presentationCompactAdaptation(.popover)
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: position)
        .onChange(of: version) { isOpen = false }
        .navigationTitle("Position")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - La bulle

    private var bubble: some View {
        MorphingBubble(
            progress: isOpen ? 1 : 0,
            label: content.sectionLabel(ofPosition: position),
            onClose: { setOpen(false) },
            island: { island(labelOpacity: $0) },
            panel: { panel(labelOpacity: $0) }
        )
    }

    // MARK: - Commun aux deux

    private func island(labelOpacity: Double = 1) -> some View {
        HStack(spacing: 4) {
            Button { setOpen(true) } label: {
                Text(content.sectionLabel(ofPosition: position))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .bubbleLabel(opacity: labelOpacity)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel(content.label(ofPosition: position))
            .accessibilityHint("Changer de position")

            if let next = content.section(after: position) {
                Button {
                    withAnimation { position = next }
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Passer à : \(content.label(ofPosition: next))")
            }
        }
        .buttonStyle(.plain)
        .padding(.leading, 18)
        .padding(.trailing, 2)
    }

    private func panel(labelOpacity: Double = 1) -> some View {
        PositionPanel(content: content, current: position, isOpen: isOpen, labelOpacity: labelOpacity) { newPosition in
            position = newPosition
            setOpen(false)
        } onCancel: {
            setOpen(false)
        }
    }

    private func setOpen(_ open: Bool) {
        // Un léger rebond en s'ouvrant, presque aucun en se refermant.
        let spring = Animation.spring(duration: open ? 0.5 : 0.4, bounce: open ? 0.22 : 0.1)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : spring) {
            isOpen = open
        }
    }
}

/// Une petite bulle qui devient grande. Tout dépend de `progress`, de 0 à 1 : la taille du verre, le contenu qui grandit avec lui,
/// et le chapitre, qui voyage de sa place dans la petite à sa place dans la grande.
private struct MorphingBubble<Island: View, Panel: View>: View, Animatable {
    var progress: Double
    let label: String
    let onClose: () -> Void
    @ViewBuilder let island: (_ labelOpacity: Double) -> Island
    @ViewBuilder let panel: (_ labelOpacity: Double) -> Panel

    @State private var small = Measure()
    @State private var large = Measure()
    @State private var panelWidth: CGFloat = 340

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let width = mix(small.size.width, large.size.width)
        let height = mix(small.size.height, large.size.height)
        let shape = RoundedRectangle(cornerRadius: mix(24, 34), style: .continuous)
        let isTravelling = progress > 0.001 && progress < 0.999

        ZStack(alignment: .bottom) {
            Color.black.opacity(0.2 * phase(0, 1))
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .allowsHitTesting(progress > 0.5)
                .accessibilityHidden(true)

            decoys

            Color.clear
                .frame(width: max(width, 0), height: max(height, 0))
                .overlay(alignment: .bottom) {
                    panel(isTravelling ? 0 : 1)
                        .frame(width: panelWidth)
                        .fixedSize()
                        .measured { large = $0 }
                        // Aussi large que le verre, à tout moment : le contenu grandit avec la bulle au lieu d'être coupé.
                        .scaleEffect(large.size.width > 0 ? min(width / large.size.width, 1) : 1, anchor: .bottom)
                        .opacity(phase(0.3, 0.8))
                        .allowsHitTesting(progress > 0.9)
                        .accessibilityHidden(progress < 0.5)
                }
                .overlay(alignment: .bottom) {
                    island(isTravelling ? 0 : 1)
                        .frame(height: 48)
                        .fixedSize()
                        .measured { small = $0 }
                        .opacity(1 - phase(0, 0.3))
                        .allowsHitTesting(progress < 0.1)
                        .accessibilityHidden(progress > 0.5)
                }
                .overlay {
                    if isTravelling { traveller(width: width, height: height) }
                }
                .clipShape(shape)
                .glassEffect(.regular, in: shape)
                .accessibilityAction(.escape, onClose)
        }
        // La largeur de la grande bulle, connue même quand elle est cachée.
        .background(alignment: .bottom) {
            Color.clear
                .frame(maxWidth: 420)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { panelWidth = $0 }
                .padding(.horizontal, 12)
        }
    }

    /// Le chapitre en route. Dessiné à sa grande taille, puis réduit : il reste net en arrivant.
    /// Il rejoint sa ligne à mi-chemin, avant que le reste soit visible, puis grandit avec elle.
    private func traveller(width: CGFloat, height: CGFloat) -> some View {
        let panelScale = large.size.width > 0 ? min(width / large.size.width, 1) : 1
        let linear = phase(0, 0.5)
        let arrival = linear * linear * (3 - 2 * linear)
        return Text(label)
            .font(.title2.weight(.semibold))
            .monospacedDigit()
            .fixedSize()
            .scaleEffect(large.label.height > 0 ? mix(small.label.height / large.label.height, 1) : 1)
            .position(
                x: width / 2 + small.fromCenter + (large.fromCenter * panelScale - small.fromCenter) * arrival,
                y: height - small.fromBottom - (large.fromBottom * panelScale - small.fromBottom) * arrival
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Seulement pour juger la place : ils ne font rien.
    private var decoys: some View {
        HStack {
            ForEach(["magnifyingglass", "microphone"], id: \.self) { systemImage in
                if systemImage == "microphone" { Spacer() }
                Image(systemName: systemImage)
                    .font(.title3)
                    .frame(width: 48, height: 48)
                    .glassEffect(.regular, in: .circle)
            }
        }
        .padding(.horizontal, 28)
        .opacity(1 - phase(0, 0.4))
        .scaleEffect(1 - 0.2 * phase(0, 0.4))
        .accessibilityHidden(true)
    }

    private func mix(_ start: CGFloat, _ end: CGFloat) -> CGFloat { start + (end - start) * progress }

    /// De 0 à 1 pendant une partie de la métamorphose. Le rebond n'y passe pas.
    private func phase(_ start: Double, _ end: Double) -> Double {
        min(max((progress - start) / (end - start), 0), 1)
    }
}

/// La taille d'une bulle, et la place du chapitre dedans.
private struct Measure: Equatable {
    var size = CGSize.zero
    var label = CGRect.zero

    var fromCenter: CGFloat { label.midX - size.width / 2 }
    var fromBottom: CGFloat { size.height - label.midY }
}

private struct LabelFrameKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

private extension View {
    /// Le texte que les deux bulles ont en commun.
    func bubbleLabel(opacity: Double) -> some View {
        self.opacity(opacity).anchorPreference(key: LabelFrameKey.self, value: .bounds) { $0 }
    }

    func measured(_ action: @escaping (Measure) -> Void) -> some View {
        backgroundPreferenceValue(LabelFrameKey.self) { anchor in
            GeometryReader { geometry in
                let measure = Measure(size: geometry.size, label: anchor.map { geometry[$0] } ?? .zero)
                Color.clear.onChange(of: measure, initial: true) { action(measure) }
            }
        }
    }
}

/// Les commandes de `PositionPickerView`, sans sa liste ni sa barre, pour tenir dans une bulle.
/// Une copie, le temps de l'essai : à réunir avec l'original si une version est retenue.
private struct PositionPanel: View {
    let content: SagaContent
    let current: String
    let isOpen: Bool
    /// Pendant la métamorphose, la bulle dessine elle-même le chapitre.
    let labelOpacity: Double
    let onChoose: (String) -> Void
    let onCancel: () -> Void

    @State private var selection: String

    private static let largeJump = 5

    init(
        content: SagaContent, current: String, isOpen: Bool, labelOpacity: Double,
        onChoose: @escaping (String) -> Void, onCancel: @escaping () -> Void
    ) {
        self.content = content
        self.current = current
        self.isOpen = isOpen
        self.labelOpacity = labelOpacity
        self.onChoose = onChoose
        self.onCancel = onCancel
        _selection = State(initialValue: current)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Où êtes-vous rendu ?").font(.headline)
                Spacer()
                Button("Annuler", systemImage: "xmark", role: .cancel, action: onCancel)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }

            HStack {
                Text("Tome")
                Spacer()
                Picker("Tome", selection: book) {
                    ForEach(content.books) { Text($0.title).tag($0.id) }
                }
                .pickerStyle(.menu)
            }

            HStack {
                stepButton("Section précédente", systemImage: "minus", to: content.section(before: selection))
                Text(content.sectionLabel(ofPosition: selection))
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                    .bubbleLabel(opacity: labelOpacity)
                    .frame(maxWidth: .infinity)
                stepButton("Section suivante", systemImage: "plus", to: content.section(after: selection))
            }

            if sections.count > 1 {
                Slider(value: sliderIndex, in: 0...Double(sections.count - 1)) { Text("Section") }
                    .accessibilityValue(content.sectionLabel(ofPosition: selection))
            }

            // Toujours la place de deux lignes, pour que la bulle ne change pas de taille pendant qu'on glisse.
            Text(message)
                .font(.subheadline)
                .foregroundStyle(isLargeJump ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button { onChoose(selection) } label: {
                Text(buttonTitle).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 20)
        // La grande bulle reste en place, cachée : elle repart de la vraie position à chaque ouverture.
        .onChange(of: isOpen) { if isOpen { selection = current } }
    }

    private func stepButton(_ title: String, systemImage: String, to position: String?) -> some View {
        Button {
            if let position { selection = position }
        } label: {
            Image(systemName: systemImage).frame(width: 24, height: 24)
        }
        .accessibilityLabel(title)
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .disabled(position == nil)
    }

    private var bookID: String { content.book(ofPosition: selection)?.id ?? "" }
    private var sections: [String] { content.sections(ofBook: bookID) }

    private var book: Binding<String> {
        Binding {
            bookID
        } set: { newBook in
            guard newBook != bookID, let first = content.sections(ofBook: newBook).first else { return }
            selection = first
        }
    }

    private var sliderIndex: Binding<Double> {
        Binding {
            Double(sections.firstIndex(of: selection) ?? 0)
        } set: { value in
            selection = sections[Int(value.rounded())]
        }
    }

    private var distance: Int { content.distance(from: current, to: selection) ?? 0 }
    private var isLargeJump: Bool { distance > Self.largeJump }

    private var message: String {
        if isLargeJump {
            return "Vous avancez de \(distance) chapitres. Saga montrera tout ce qui s'y passe."
        }
        if distance < 0 {
            let chapters = distance == -1 ? "1 chapitre" : "\(-distance) chapitres"
            return "Vous reculez de \(chapters). Ce qui vient après sera caché de nouveau."
        }
        return "Ce qui arrive dans ce chapitre restera caché jusqu'au suivant."
    }

    private var buttonTitle: String {
        if isLargeJump { return "Oui, je suis rendu là" }
        if distance > 0 { return "Continuer ici" }
        return distance < 0 ? "Revenir ici" : "Garder cette position"
    }
}
#endif
