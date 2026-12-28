//
//  ChapterWheelLab.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Un essai : toucher l'ile l'ouvre en carte, ou fait entrer une roue par le bord droit. Un appui long offre les tomes. La position est à part : la vraie ne change pas.
struct ChapterWheelLab: View {
    let content: SagaContent
    @State var position: String

    /// La section sous le repère. Nil quand la carte ou la roue est rangée.
    @State private var picked: String?
    /// Nil : la carte qui sort de l'ile, plutôt qu'une roue.
    @State private var style: ChapterWheel.Style?
    @Environment(\.screenWidth) private var screenWidth
    @State private var isClear = false

    var body: some View {
        CardList {
            ForEach(content.characters(at: position).sortedByName()) {
                CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
            }
        }
        .overlay {
            if picked != nil, style != nil {
                // Toucher à côté range la roue, comme pour un menu.
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture(perform: toggle)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if picked != nil, let style {
                ChapterWheel(
                    labels: sections.map(content.sectionLabel(ofPosition:)),
                    numbers: sections.map(content.chapterNumber(ofPosition:)),
                    style: style, glass: isClear ? .clear : .regular, index: index
                )
                    // Un autre dessin ou un autre tome n'a pas les mêmes crans : on repart d'une roue neuve.
                    .id("\(style) \(bookID)")
                    .padding(.bottom, 24)
                    .transition(.move(edge: .trailing))
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Réglages de l'essai", systemImage: "slider.horizontal.3") {
                    Picker("Crans", selection: $style) {
                        Text("Carte qui sort de l'ile").tag(ChapterWheel.Style?.none)
                        Text("Règle verticale").tag(ChapterWheel.Style?.some(.ruler))
                        Text("Roue, chiffres aux gros crans").tag(ChapterWheel.Style?.some(.numberedNotches))
                        Text("Roue, chiffres seulement").tag(ChapterWheel.Style?.some(.numbers))
                    }
                    Toggle("Verre plus transparent", isOn: $isClear)
                }
            }
            ToolbarItem(placement: .bottomBar) {
                Menu {
                    Picker("Tome", selection: book) {
                        ForEach(content.books) { Text($0.title).tag($0.id) }
                    }
                } label: {
                    ChapterLabel(content: content, position: picked ?? position)
                } primaryAction: {
                    toggle()
                }
                // Sans cela, iOS inverse la liste quand le menu s'ouvre vers le haut.
                .menuOrder(.fixed)
                .buttonStyle(.plain)
                // La transition est celle d'iOS : l'ile de verre devient la carte.
                .popover(isPresented: isCardOpen) {
                    ChapterDial(content: content, position: pickedInCard)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 18)
                        .frame(width: min(screenWidth - 48, 360))
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: picked ?? position)
        .navigationTitle("Roue des chapitres")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// La liste change seulement quand on range la roue : un geste trop long ne dévoile rien.
    private func toggle() {
        withAnimation {
            if let picked {
                position = picked
                self.picked = nil
            } else {
                picked = position
            }
        }
    }

    private var isCardOpen: Binding<Bool> {
        Binding {
            picked != nil && style == nil
        } set: { isOpen in
            if !isOpen, picked != nil { toggle() }
        }
    }

    private var pickedInCard: Binding<String> {
        Binding {
            picked ?? position
        } set: { newPosition in
            // L'élan peut durer pendant que la carte se ferme : elle ne doit pas se rouvrir.
            if picked != nil { picked = newPosition }
        }
    }

    private var bookID: String { content.book(ofPosition: picked ?? position)?.id ?? "" }
    private var sections: [String] { content.sections(ofBook: bookID) }

    /// Changer de tome amène la roue à son début. Revenir au tome de la liste ramène au chapitre du lecteur.
    private var book: Binding<String> {
        Binding {
            bookID
        } set: { newBook in
            let isCurrent = newBook == content.book(ofPosition: position)?.id
            guard newBook != bookID, let start = isCurrent ? position : content.sections(ofBook: newBook).first else { return }
            withAnimation { picked = start }
        }
    }

    private var index: Binding<Int> {
        Binding {
            sections.firstIndex(of: picked ?? position) ?? 0
        } set: { newIndex in
            // La roue peut encore tourner pendant qu'elle se range : elle ne doit pas revenir.
            guard picked != nil, sections.indices.contains(newIndex) else { return }
            picked = sections[newIndex]
        }
    }
}

/// Une roue qui dépasse du bord droit, ou une règle droite le long de ce bord : un cran par section. L'élan et le défilement sont ceux d'iOS, seul le dessin est à nous.
private struct ChapterWheel: View {
    enum Style {
        /// Une règle droite, comme le minuteur d'Apple mis à la verticale.
        case ruler
        /// Une ligne par section, et le numéro tous les cinq chapitres.
        case numberedNotches
        /// Le numéro de chaque chapitre, sans lignes.
        case numbers

        /// La distance entre deux crans, le long du bord : la roue suit exactement le doigt.
        var spacing: CGFloat { self == .numbers ? 28 : 15 }
        var height: CGFloat { self == .ruler ? 320 : ChapterWheel.radius * 2 }
    }

    let labels: [String]
    /// Nil pour un prologue, un épilogue ou une ouverture.
    let numbers: [Int?]
    let style: Style
    let glass: Glass
    @Binding var index: Int

    @State private var scroll: ScrollPosition
    @State private var offset: CGFloat

    fileprivate static let radius: CGFloat = 120
    private static let visibleWidth: CGFloat = 72

    init(labels: [String], numbers: [Int?], style: Style, glass: Glass, index: Binding<Int>) {
        self.labels = labels
        self.numbers = numbers
        self.style = style
        self.glass = glass
        _index = index
        let start = CGFloat(index.wrappedValue) * style.spacing
        _scroll = State(initialValue: ScrollPosition(y: start))
        _offset = State(initialValue: start)
    }

    var body: some View {
        Canvas(renderer: drawNotches)
            .frame(width: style == .ruler ? Self.visibleWidth : Self.radius * 2, height: style.height)
            .overlay(alignment: .leading) { scroller.frame(width: Self.visibleWidth) }
            // « interactive » : le verre d'iOS réagit sous le doigt.
            .glassEffect(glass.interactive(), in: style == .ruler ? AnyShape(.rect(cornerRadius: 28)) : AnyShape(.circle))
            // Le reste du cercle est hors de l'écran.
            .frame(width: Self.visibleWidth, alignment: .leading)
            .padding(.trailing, style == .ruler ? 8 : 0)
        .accessibilityElement()
        .accessibilityLabel("Chapitre")
        .accessibilityValue(labels[index])
        .accessibilityAdjustableAction { direction in
            let next = direction == .increment ? index + 1 : index - 1
            if labels.indices.contains(next) { scroll.scrollTo(y: CGFloat(next) * style.spacing) }
        }
    }

    /// Rien à voir ici : le contenu ne sert qu'à défiler.
    private var scroller: some View {
        ScrollView {
            Color.clear.frame(height: CGFloat(labels.count - 1) * style.spacing + style.height)
        }
        .scrollIndicators(.hidden)
        .scrollPosition($scroll)
        .scrollTargetBehavior(SnapToNotch(spacing: style.spacing))
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, newOffset in
            offset = newOffset
            // Le rebond dépasse les bouts de la roue.
            index = min(max(Int((newOffset / style.spacing).rounded()), 0), labels.count - 1)
        }
    }

    private func drawNotches(in context: inout GraphicsContext, size: CGSize) {
        for notch in labels.indices {
            let distance = CGFloat(notch) * style.spacing - offset
            let reach = style == .ruler ? style.height / 2 : Self.radius * 1.2
            guard abs(distance) < reach else { continue }
            var context = context
            // Les crans de la règle s'effacent vers ses bouts.
            if style == .ruler { context.opacity = min(1, (reach - abs(distance)) / 50) }
            let number = numbers[notch]

            switch style {
            case .ruler, .numberedNotches:
                let isLong = number?.isMultiple(of: 5) ?? false
                drawLine(at: distance, from: 8, length: isLong ? 16 : 10, width: 2, shading: .style(isLong ? .secondary : .tertiary), in: context)
                if isLong, let number { draw(number, at: distance, depth: 40, size: 14, isPicked: notch == index, in: context) }
            case .numbers:
                // Le numéro grossit en approchant du repère.
                let closeness = max(0, 1 - abs(distance) / style.spacing)
                if let number {
                    draw(number, at: distance, depth: 36, size: 15 + 8 * closeness, isPicked: notch == index, in: context)
                } else {
                    drawLine(at: distance, from: 28, length: 16, width: 2, shading: .style(.secondary), in: context)
                }
            }
        }
        // Le repère, qui ne bouge pas.
        drawLine(at: 0, from: 5, length: style == .numbers ? 10 : 21, width: 3.5, shading: .style(.primary), in: context)
    }

    /// Un point à une certaine distance du repère, le long du bord, et à une certaine profondeur sous ce bord.
    private func point(at distance: CGFloat, depth: CGFloat) -> CGPoint {
        if style == .ruler { return CGPoint(x: depth, y: style.height / 2 + distance) }
        let angle = distance / Self.radius
        let arm = Self.radius - depth
        return CGPoint(x: Self.radius - arm * cos(angle), y: Self.radius + arm * sin(angle))
    }

    private func drawLine(
        at distance: CGFloat, from depth: CGFloat, length: CGFloat, width: CGFloat,
        shading: GraphicsContext.Shading, in context: GraphicsContext
    ) {
        let line = Path { path in
            path.move(to: point(at: distance, depth: depth))
            path.addLine(to: point(at: distance, depth: depth + length))
        }
        context.stroke(line, with: shading, style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    private func draw(_ number: Int, at distance: CGFloat, depth: CGFloat, size: CGFloat, isPicked: Bool, in context: GraphicsContext) {
        var context = context
        let center = point(at: distance, depth: depth)
        context.translateBy(x: center.x, y: center.y)
        // Le numéro tourne avec la roue.
        if style != .ruler { context.rotate(by: .radians(-distance / Self.radius)) }
        let text = Text(String(number))
            .font(.system(size: size, weight: isPicked ? .bold : .medium))
            .foregroundStyle(isPicked ? .primary : .secondary)
        context.draw(text, at: .zero)
    }
}

/// S'arrête toujours sur un cran.
private struct SnapToNotch: ScrollTargetBehavior {
    let spacing: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.y = (target.rect.origin.y / spacing).rounded() * spacing
    }
}
#endif
