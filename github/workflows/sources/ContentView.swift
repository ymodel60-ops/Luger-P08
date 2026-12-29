import SwiftUI
import UIKit

struct ShellCasing: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: Double
    var vAngle: Double
    var opacity: Double = 1.0
}

struct ContentView: View {
    // トグル開閉量 (0.0 = 閉鎖, 1.0 = 全開)
    @State private var toggleProgress: CGFloat = 0.0
    @State private var isDraggingToggle = false

    // パーツ分解ステート
    @State private var magazineOut = false
    @State private var takedownLeverTurned = false
    @State private var sidePlateRemoved = false
    @State private var upperSeparated = false
    @State private var magCount = 8

    // 薬莢アニメーション用
    @State private var shells: [ShellCasing] = []
    @State private var timer: Timer?

    // 触覚フィードバック
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidHaptic = UIImpactFeedbackGenerator(style: .rigid)

    // 寸法定数 (基準座標)
    private let linkLen: CGFloat = 54
    private let maxPullDistance: CGFloat = 86

    var body: some View {
        ZStack {
            // 背景
            Color(white: 0.08).ignoresSafeArea()

            VStack(spacing: 12) {
                // 上部ステータスバー
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("LUGER P08 — 4\" SIMULATOR")
                            .font(.headline.monospaced())
                            .foregroundStyle(.white)
                        Text(statusMessage)
                            .font(.caption.monospaced())
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                    Text("MAG: \(magCount)/8")
                        .font(.subheadline.bold().monospaced())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(6)
                        .foregroundStyle(magCount > 0 ? .green : .red)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)

                Spacer()

                // 銃本体のインタラクティブ描画領域
                ZStack {
                    // 薬莢エフェクト
                    ForEach(shells) { shell in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(red: 0.85, green: 0.68, blue: 0.25))
                            .frame(width: 22, height: 9)
                            .rotationEffect(.degrees(shell.angle))
                            .position(x: shell.x, y: shell.y)
                            .opacity(shell.opacity)
                    }

                    // 銃本体グループ
                    GeometryReader { geo in
                        let cx = geo.size.width * 0.52
                        let cy = geo.size.height * 0.48
                        let upperOffsetX: CGFloat = upperSeparated ? -110 : 0
                        let upperOffsetY: CGFloat = upperSeparated ? -28 : 0

                        ZStack {
                            // 1. マガジン
                            magazineView
                                .position(
                                    x: cx + 78 + (magazineOut ? 22 : 0),
                                    y: cy + 88 + (magazineOut ? 78 : 0)
                                )
                                .rotationEffect(.degrees(magazineOut ? -21 : -21))
                                .animation(.spring(response: 0.35, dampingFraction: 0.72), value: magazineOut)
                                .onTapGesture { toggleMagazine() }

                            // 2. 下部フレーム & グリップ
                            frameView
                                .position(x: cx + 22, y: cy + 44)

                            // 3. サイドプレート
                            if !sidePlateRemoved {
                                sidePlateView
                                    .position(x: cx - 32, y: cy + 8)
                                    .onTapGesture { toggleSidePlate() }
                            } else {
                                sidePlateView
                                    .opacity(0.35)
                                    .position(x: cx - 32, y: cy + 88)
                                    .onTapGesture { toggleSidePlate() }
                            }

                            // 4. テイクダウンレバー
                            takedownLeverView
                                .rotationEffect(.degrees(takedownLeverTurned ? 90 : 0))
                                .position(x: cx - 64, y: cy + 6)
                                .animation(.spring(response: 0.22, dampingFraction: 0.65), value: takedownLeverTurned)
                                .onTapGesture { toggleTakedownLever() }

                            // 5. アッパーアッセンブリー（バレル＋レシーバー＋トグル機構）
                            ZStack {
                                upperReceiverAndBarrel
                                    .position(x: cx - 42, y: cy - 16)

                                toggleMechanismView(cx: cx, cy: cy - 22)
                            }
                            .offset(x: upperOffsetX, y: upperOffsetY)
                            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: upperSeparated)
                        }
                    }
                }
                .frame(height: 240)

                Spacer()

                // 下部操作パネル
                HStack(spacing: 12) {
                    Button(action: fire) {
                        Label("FIRE", systemImage: "flame.fill")
                            .font(.subheadline.bold())
                            .frame(minWidth: 90)
                            .padding(.vertical, 10)
                            .background(canFire ? Color.red : Color.gray.opacity(0.3))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }
                    .disabled(!canFire)

                    Button(action: toggleMagazine) {
                        Text(magazineOut ? "INSERT MAG" : "EJECT MAG")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }

                    Button(action: toggleTakedownLever) {
                        Text("LEVER")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(takedownLeverTurned ? Color.orange : Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }

                    Button(action: toggleSidePlate) {
                        Text("PLATE")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(sidePlateRemoved ? Color.orange : Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }

                    Button(action: toggleUpperSeparation) {
                        Text(upperSeparated ? "ATTACH" : "SEPARATE")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(upperSeparated ? Color.blue : Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }

                    Button(action: reloadOrReset) {
                        Text("RESET")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.1))
                            .foregroundStyle(.yellow)
                            .cornerRadius(8)
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .onAppear {
            startShellTimer()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    // MARK: - 計算プロパティ
    private var canFire: Bool {
        !upperSeparated && !sidePlateRemoved && !takedownLeverTurned && !magazineOut && magCount > 0
    }

    private var statusMessage: String {
        if upperSeparated { return "分解完了：アッパー分離状態" }
        if sidePlateRemoved { return "サイドプレート取り外し済（SEPARATE可能）" }
        if takedownLeverTurned { return "レバー回転済（PLATEをタップして外す）" }
        if magazineOut { return "マガジン抜去済（LEVERを回して分解へ）" }
        return "トグルノブを右にドラッグして手動装填 / 分解はマガジンから"
    }

    // MARK: - 各パーツ描画
    private var upperReceiverAndBarrel: some View {
        ZStack(alignment: .leading) {
            // バレル (4インチ)
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [Color(white: 0.42), Color(white: 0.18)], startPoint: .top, endPoint: .bottom))
                .frame(width: 155, height: 15)
                .offset(x: -115, y: 0)

            // フロントサイト
            Path { p in
                p.move(to: CGPoint(x: 0, y: 0))
                p.addLine(to: CGPoint(x: 10, y: 0))
                p.addLine(to: CGPoint(x: 10, y: -12))
                p.closeSubpath()
            }
            .fill(Color(white: 0.15))
            .frame(width: 12, height: 12)
            .offset(x: -108, y: -8)

            // レシーバー本体
            RoundedRectangle(cornerRadius: 3)
                .fill(LinearGradient(colors: [Color(white: 0.36), Color(white: 0.16)], startPoint: .top, endPoint: .bottom))
                .frame(width: 165, height: 24)
                .offset(x: 25, y: 0)
        }
    }

    private func toggleMechanismView(cx: CGFloat, cy: CGFloat) -> some View {
        // 逆運動学: ブリーチブロックの移動距離 x と、折れ曲がり高さ h
        let pull = toggleProgress * maxPullDistance
        let baseFrontX = cx + 10
        let baseRearX = cx + 118

        // 前側ヒンジ(ブリーチ側)は後ろへ移動
        let frontX = baseFrontX + pull * 0.65
        let rearX = baseRearX
        let span = max(8, rearX - frontX)
        let halfSpan = span / 2.0
        let jointLift = sqrt(max(0, linkLen * linkLen - halfSpan * halfSpan))

        let frontPoint = CGPoint(x: frontX, y: cy)
        let midPoint = CGPoint(x: (frontX + rearX) / 2.0, y: cy - jointLift)
        let rearPoint = CGPoint(x: rearX, y: cy)

        return ZStack {
            // リンク線（前リンク & 後リンク）
            Path { p in
                p.move(to: frontPoint)
                p.addLine(to: midPoint)
                p.addLine(to: rearPoint)
            }
            .stroke(Color(white: 0.55), style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))

            // 輪郭ハイライト
            Path { p in
                p.move(to: frontPoint)
                p.addLine(to: midPoint)
                p.addLine(to: rearPoint)
            }
            .stroke(Color(white: 0.22), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))

            // 関節ピン
            ForEach([frontPoint, midPoint, rearPoint], id: \.x) { pt in
                Circle()
                    .fill(Color(white: 0.78))
                    .frame(width: 8, height: 8)
                    .position(pt)
            }

            // トグルノブ（ここをドラッグして引く）
            Circle()
                .fill(
                    RadialGradient(colors: [Color(white: 0.7), Color(white: 0.25)], center: .center, startRadius: 2, endRadius: 16)
                )
                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                .frame(width: 28, height: 28)
                .position(midPoint)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            guard !upperSeparated else { return }
                            isDraggingToggle = true
                            let raw = value.translation.width / 110.0
                            toggleProgress = min(max(raw, 0.0), 1.0)
                        }
                        .onEnded { _ in
                            isDraggingToggle = false
                            if toggleProgress > 0.7 {
                                ejectShell(at: CGPoint(x: cx + 25, y: cy - 10))
                            }
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.58)) {
                                toggleProgress = 0.0
                            }
                            heavyHaptic.impactOccurred()
                        }
                )
        }
    }

    private var frameView: some View {
        ZStack {
            // フレーム上部
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.2))
                .frame(width: 170, height: 28)
                .offset(x: -18, y: -36)

            // トリガーガード
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color(white: 0.24), lineWidth: 5)
                .frame(width: 48, height: 34)
                .offset(x: -22, y: -12)

            // トリガー
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.85, green: 0.72, blue: 0.35)) // ストロー仕上げ風
                .frame(width: 8, height: 22)
                .rotationEffect(.degrees(18))
                .offset(x: -22, y: -14)

            // グリップ（特徴的な傾斜角）
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(colors: [Color(red: 0.36, green: 0.22, blue: 0.12), Color(red: 0.22, green: 0.12, blue: 0.06)], startPoint: .leading, endPoint: .trailing)
                )
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.6), lineWidth: 2))
                .frame(width: 56, height: 112)
                .rotationEffect(.degrees(-21))
                .offset(x: 42, y: 24)
        }
    }

    private var sidePlateView: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color(white: 0.28))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.25), lineWidth: 1))
            .frame(width: 38, height: 24)
    }

    private var takedownLeverView: some View {
        Capsule()
            .fill(Color(red: 0.85, green: 0.72, blue: 0.35)) // ストロー仕上げ風
            .frame(width: 24, height: 9)
    }

    private var magazineView: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color(white: 0.45))
                .frame(width: 32, height: 84)
            Capsule()
                .fill(Color(white: 0.15))
                .frame(width: 36, height: 14)
        }
    }

    // MARK: - アクション処理
    private func fire() {
        guard canFire else { return }
        magCount -= 1
        heavyHaptic.impactOccurred()

        withAnimation(.easeOut(duration: 0.07)) {
            toggleProgress = 1.0
        }
        ejectShell(at: CGPoint(x: UIScreen.main.bounds.width * 0.52, y: 95))

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.16, dampingFraction: 0.62)) {
                toggleProgress = 0.0
            }
        }
    }

    private func ejectShell(at origin: CGPoint) {
        let shell = ShellCasing(
            x: origin.x,
            y: origin.y,
            vx: CGFloat.random(in: 2.0...4.5),
            vy: CGFloat.random(in: -11.5 ... -8.5),
            angle: 0,
            vAngle: Double.random(in: 14...24)
        )
        shells.append(shell)
    }

    private func startShellTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { _ in
            guard !shells.isEmpty else { return }
            for i in shells.indices.reversed() {
                shells[i].x += shells[i].vx
                shells[i].y += shells[i].vy
                shells[i].vy += 0.45 // 重力
                shells[i].angle += shells[i].vAngle
                shells[i].opacity -= 0.015
                if shells[i].opacity <= 0 {
                    shells.remove(at: i)
                }
            }
        }
    }

    private func toggleMagazine() {
        rigidHaptic.impactOccurred()
        magazineOut.toggle()
    }

    private func toggleTakedownLever() {
        guard magazineOut || takedownLeverTurned else { return }
        rigidHaptic.impactOccurred()
        takedownLeverTurned.toggle()
    }

    private func toggleSidePlate() {
        guard takedownLeverTurned || sidePlateRemoved else { return }
        rigidHaptic.impactOccurred()
        sidePlateRemoved.toggle()
    }

    private func toggleUpperSeparation() {
        guard sidePlateRemoved || upperSeparated else { return }
        heavyHaptic.impactOccurred()
        upperSeparated.toggle()
    }

    private func reloadOrReset() {
        upperSeparated = false
        sidePlateRemoved = false
        takedownLeverTurned = false
        magazineOut = false
        magCount = 8
        toggleProgress = 0.0
        rigidHaptic.impactOccurred()
    }
}
