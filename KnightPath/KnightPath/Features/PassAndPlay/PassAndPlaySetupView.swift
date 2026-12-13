import SwiftUI

struct PassAndPlaySetupView: View {
    @State private var player1Name = "White"
    @State private var player2Name = "Black"
    @State private var selectedTimerIndex = 0
    @State private var flipBoard = true
    @State private var showGame = false
    
    private let timerOptions = ["None", "5 min", "10 min"]
    
    private var timerSeconds: Int? {
        switch selectedTimerIndex {
        case 1: return 5 * 60
        case 2: return 10 * 60
        default: return nil
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.xl) {
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    Text("Player Names")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    
                    KPCard(background: .white) {
                        VStack(spacing: KPSpacing.sm) {
                            HStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 24, height: 24)
                                    .overlay(Circle().stroke(Color.black, lineWidth: 2))
                                
                                TextField("White", text: $player1Name)
                                    .font(KPFont.body())
                                    .textFieldStyle(.plain)
                            }
                            .frame(minHeight: 44)
                            
                            Divider()
                            
                            HStack {
                                Circle()
                                    .fill(Color.black)
                                    .frame(width: 24, height: 24)
                                
                                TextField("Black", text: $player2Name)
                                    .font(KPFont.body())
                                    .textFieldStyle(.plain)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    Text("Timer")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    
                    KPChip(options: timerOptions, selectedIndex: $selectedTimerIndex)
                }
                
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    Text("Board Flip")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    
                    KPCard(background: .white) {
                        HStack {
                            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                                Text("Flip board after each move")
                                    .font(KPFont.body())
                                    .foregroundColor(KPColor.Text.primary)
                                
                                Text(flipBoard ? "Privacy interstitial between turns" : "Top HUD mirrors upside down")
                                    .font(KPFont.captionLarge())
                                    .foregroundColor(KPColor.Text.secondary)
                            }
                            
                            Spacer()
                            
                            Toggle("", isOn: $flipBoard)
                                .labelsHidden()
                                .tint(KPColor.Brand.primary)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                }
                
                KPButton("Start Game", style: .primary) {
                    showGame = true
                }
                .padding(.top, KPSpacing.lg)
            }
            .padding()
        }
        .background(KPColor.Background.soft)
        .navigationTitle("Pass & Play")
        .navigationDestination(isPresented: $showGame) {
            PassAndPlayGameView(
                player1Name: player1Name.isEmpty ? "White" : player1Name,
                player2Name: player2Name.isEmpty ? "Black" : player2Name,
                flipBoard: flipBoard,
                timerSeconds: timerSeconds
            )
        }
    }
}

#Preview {
    NavigationStack {
        PassAndPlaySetupView()
    }
}
