//
//  VoiceQuestionView.swift
//  saga
//

import SwiftUI

/// Le panneau du micro : l'écoute, puis la fiche, ou un choix quand le nom est incertain.
struct VoiceQuestionView: View {
    let content: SagaContent
    let position: String
    let onOpen: (KnownCharacter) -> Void

    @State private var listener = SpeechListener()
    @State private var outcome: Outcome?
    /// Change à chaque nouvel essai, ce qui relance l'écoute.
    @State private var attempt = 0
    @Environment(\.dismiss) private var dismiss

    private enum Outcome {
        case choices([KnownCharacter])
        case nobody(heard: String)
        case silence
        case failed(SpeechListener.Failure)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch outcome {
                case nil: listening
                case .choices(let characters): choices(characters)
                case .nobody(let heard): message("Aucun personnage connu à ce nom", detail: "Entendu : « \(heard) »")
                case .silence: message("Je n'ai rien entendu", detail: example)
                case .failed(let failure): failed(failure)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .task(id: attempt) { await listen() }
    }

    // MARK: - Écouter

    private func listen() async {
        do {
            understand(try await listener.listen())
        } catch let failure as SpeechListener.Failure {
            outcome = .failed(failure)
        } catch {
            // Le panneau s'est fermé pendant l'écoute : il n'y a plus rien à montrer.
            if !Task.isCancelled { outcome = .failed(.dictationUnavailable) }
        }
    }

    private func understand(_ question: String) {
        guard !question.isEmpty else {
            outcome = .silence
            return
        }
        switch content.answer(toSpoken: question, at: position) {
        case .character(let character): onOpen(character)
        case .choices(let characters): outcome = .choices(characters)
        case .nobody: outcome = .nobody(heard: question)
        }
    }

    // MARK: - Ce qu'on voit

    private var listening: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
                .symbolEffect(.variableColor.iterative, isActive: listener.phase == .listening)
                .accessibilityHidden(true)
            Text(listeningTitle)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(example)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private var listeningTitle: String {
        if !listener.transcript.isEmpty { return "« \(listener.transcript) »" }
        switch listener.phase {
        case .preparing: return "Un instant…"
        case .downloading: return "Téléchargement de la dictée en français…"
        case .listening: return "Je vous écoute"
        }
    }

    /// Un exemple tiré de ce que le lecteur connait déjà, pour ne rien divulguer.
    private var example: String {
        let known = content.characters(at: position)
        let character = known.first { $0.sheet.roles.contains("narrator") } ?? known.first
        let firstName = character?.sheet.name.split(separator: " ").first.map(String.init) ?? "…"
        return "Dites : « C'est qui, \(firstName) ? »"
    }

    private func choices(_ characters: [KnownCharacter]) -> some View {
        List {
            Section("De qui parlez-vous ?") {
                ForEach(characters) { character in
                    Button {
                        onOpen(character)
                    } label: {
                        HStack(spacing: 12) {
                            CasteSwatch(color: character.sheet.color.flatMap(content.color(named:)))
                            Text(character.sheet.name).foregroundStyle(Color.primary)
                        }
                    }
                }
            }
            Section { retryButton }
        }
    }

    private func message(_ title: String, detail: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "microphone")
        } description: {
            Text(detail)
        } actions: {
            retryButton
        }
    }

    @ViewBuilder private func failed(_ failure: SpeechListener.Failure) -> some View {
        switch failure {
        case .microphoneDenied:
            ContentUnavailableView {
                Label("Saga n'a pas accès au micro", systemImage: "microphone.slash")
            } description: {
                Text("Vous pouvez l'autoriser dans les réglages d'iOS.")
            } actions: {
                if let settings = URL(string: UIApplication.openSettingsURLString) {
                    Link("Ouvrir les réglages", destination: settings)
                }
            }
        case .dictationUnavailable:
            ContentUnavailableView {
                Label("La dictée n'est pas disponible", systemImage: "microphone.slash")
            } description: {
                Text("Vous pouvez toujours chercher un nom au clavier.")
            } actions: {
                retryButton
            }
        }
    }

    private var retryButton: some View {
        Button("Répéter", systemImage: "microphone") {
            outcome = nil
            attempt += 1
        }
    }
}
