//
//  Charts.swift
//  NestGuard
//
//  Hand-built charts (the SwiftUI Charts framework needs iOS 16; we support
//  iOS 14). Bar, line and donut charts drawn with Shape/Path + GeometryReader,
//  each with a spring grow-in animation.
//

import SwiftUI

// MARK: - Bar chart

struct BarChart: View {
    var values: [Double]
    var labels: [String]
    var color: Color
    var height: CGFloat = 140

    @State private var grow = false

    private var maxValue: Double { max(values.max() ?? 1, 1) }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let barCount = max(values.count, 1)
                let spacing: CGFloat = 8
                let barWidth = (geo.size.width - spacing * CGFloat(barCount - 1)) / CGFloat(barCount)
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(Array(values.enumerated()), id: \.offset) { idx, v in
                        let ratio = CGFloat(v / maxValue)
                        let barHeight = grow ? max(geo.size.height * ratio, v > 0 ? 6 : 2) : 2
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Gradients.accent(color))
                            .frame(width: max(barWidth, 4), height: barHeight)
                            .animation(.spring(response: 0.6, dampingFraction: 0.8)
                                .delay(Double(idx) * 0.04), value: grow)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: height)

            HStack(spacing: 8) {
                ForEach(Array(labels.enumerated()), id: \.offset) { _, l in
                    Text(l)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.tertiary)
                        .frame(maxWidth: .infinity)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
            }
        }
        .onAppear { grow = true }
        .onDisappear { grow = false }
    }
}

// MARK: - Line chart

struct LineChart: View {
    var values: [Double]
    var labels: [String]
    var color: Color
    var height: CGFloat = 150

    @State private var progress: CGFloat = 0

    private var maxValue: Double { max(values.max() ?? 1, 1) }

    private func points(in size: CGSize) -> [CGPoint] {
        guard values.count > 1 else {
            return [CGPoint(x: 0, y: size.height / 2)]
        }
        let stepX = size.width / CGFloat(values.count - 1)
        return values.enumerated().map { idx, v in
            let x = CGFloat(idx) * stepX
            let y = size.height - CGFloat(v / maxValue) * size.height
            return CGPoint(x: x, y: y)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let pts = points(in: geo.size)
                ZStack {
                    // Gradient area fill
                    Path { p in
                        guard let first = pts.first else { return }
                        p.move(to: CGPoint(x: first.x, y: geo.size.height))
                        p.addLine(to: first)
                        for pt in pts.dropFirst() { p.addLine(to: pt) }
                        if let last = pts.last {
                            p.addLine(to: CGPoint(x: last.x, y: geo.size.height))
                        }
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [color.opacity(0.28), color.opacity(0.02)],
                                         startPoint: .top, endPoint: .bottom))
                    .opacity(Double(progress))

                    // Line
                    Path { p in
                        guard let first = pts.first else { return }
                        p.move(to: first)
                        for pt in pts.dropFirst() { p.addLine(to: pt) }
                    }
                    .trim(from: 0, to: progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                    // Dots
                    ForEach(Array(pts.enumerated()), id: \.offset) { _, pt in
                        Circle().fill(color)
                            .frame(width: 7, height: 7)
                            .position(pt)
                            .opacity(Double(progress))
                    }
                }
            }
            .frame(height: height)

            HStack(spacing: 4) {
                ForEach(Array(labels.enumerated()), id: \.offset) { _, l in
                    Text(l)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.tertiary)
                        .frame(maxWidth: .infinity)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9)) { progress = 1 }
        }
        .onDisappear { progress = 0 }
    }
}

// MARK: - Donut chart

struct DonutSlice: Identifiable {
    let id = UUID()
    var value: Double
    var color: Color
    var label: String
}

struct DonutChart: View {
    var slices: [DonutSlice]
    var size: CGFloat = 150
    var centerTitle: String = ""
    var centerSubtitle: String = ""

    @State private var grow = false

    private var total: Double { max(slices.reduce(0) { $0 + $1.value }, 0.0001) }

    private func startAngle(at index: Int) -> Angle {
        let prior = slices.prefix(index).reduce(0) { $0 + $1.value }
        return .degrees(prior / total * 360 - 90)
    }
    private func endAngle(at index: Int) -> Angle {
        let upto = slices.prefix(index + 1).reduce(0) { $0 + $1.value }
        return .degrees(upto / total * 360 - 90)
    }

    var body: some View {
        ZStack {
            ForEach(Array(slices.enumerated()), id: \.element.id) { idx, slice in
                Circle()
                    .trim(from: 0, to: grow ? CGFloat(slice.value / total) : 0)
                    .stroke(slice.color, style: StrokeStyle(lineWidth: size * 0.18, lineCap: .butt))
                    .rotationEffect(startAngle(at: idx) + .degrees(90))
                    .animation(.spring(response: 0.7, dampingFraction: 0.85)
                        .delay(Double(idx) * 0.05), value: grow)
            }
            VStack(spacing: 1) {
                Text(centerTitle).font(.system(size: size * 0.16, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label)
                Text(centerSubtitle).font(.system(size: size * 0.085, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.secondary)
            }
        }
        .frame(width: size, height: size)
        .onAppear { grow = true }
        .onDisappear { grow = false }
    }
}
