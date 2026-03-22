//
//  MoneyFlowComponents.swift
//  SparrowExpenses
//

import SwiftUI

struct MoneyflowRootView<Content: View>: View {
    let isDarkMode: Bool
    let accentCyan: Color
    @Binding var showingProfile: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationStack {
            ZStack {
                V6Background(isDarkMode: isDarkMode)
                content()
            }
            .navigationTitle("Moneyflow")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(DesignTokensV6.Typography.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
            }
        }
    }
}

struct MoneyflowPanelView: View {
    let displayCurrencies: [Currency]
    @Binding var selectedCurrency: Currency?
    let monthOptions: [(value: String, label: String)]
    @Binding var selectedMonth: String
    @Binding var includeTransfers: Bool
    @Binding var includeInvestments: Bool
    let inflowGroups: [FlowCategory]
    let outflowGroups: [FlowCategory]
    let totalInflow: Double
    let totalOutflow: Double
    let currencySymbol: String
    let isDarkMode: Bool
    let accentRose: Color

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    var body: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MONEYFLOW")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                        Text("Sankey view of monthly cash flow")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            currencySwitcher(options: displayCurrencies)
                            monthMenu
                            pillToggle(title: "Transfers", isOn: $includeTransfers)
                            pillToggle(title: "Investments", isOn: $includeInvestments)
                        }
                    }
                }

                HStack(spacing: 12) {
                    metricCard(
                        title: "Total inflow",
                        value: formatCurrency(totalInflow),
                        color: DesignTokensV6.Status.positive
                    )
                    metricCard(
                        title: "Total outflow",
                        value: formatCurrency(totalOutflow),
                        color: accentRose
                    )
                    metricCard(
                        title: "Net",
                        value: formatCurrency(totalInflow - totalOutflow),
                        color: DesignTokensV6.Colors.foreground(isDarkMode)
                    )
                }

                if inflowGroups.isEmpty && outflowGroups.isEmpty {
                    Text("No cash flow data for this month.")
                        .font(DesignTokensV6.Typography.label)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), style: StrokeStyle(lineWidth: 1, dash: [6]))
                        )
                } else {
                    FlowMapView(
                        inflows: inflowGroups,
                        outflows: outflowGroups,
                        currencySymbol: currencySymbol,
                        isDarkMode: isDarkMode,
                        accentIn: DesignTokensV6.Status.positive,
                        accentOut: accentRose
                    )
                    .frame(height: 260)
                }
            }
        }
    }

    private var monthMenu: some View {
        Menu {
            ForEach(monthOptions, id: \.value) { option in
                Button(option.label) {
                    selectedMonth = option.value
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text("Month")
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                Text(monthOptions.first(where: { $0.value == selectedMonth })?.label ?? "Select")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                Image(systemName: "chevron.down")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func metricCard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV6.Typography.h2)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func pillToggle(title: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 8) {
                ZStack(alignment: isOn.wrappedValue ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn.wrappedValue ? DesignTokensV6.Status.positive.opacity(0.35) : Color.white.opacity(0.1))
                        .overlay(
                            Capsule()
                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )
                        .frame(width: 44, height: 22)

                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 18, height: 18)
                        .padding(.horizontal, 2)
                }

                Text(title)
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(isDarkMode ? 0.08 : 0.5), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func currencySwitcher(options: [Currency]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { currency in
                let isSelected = currency == (selectedCurrency ?? options.first)
                Button {
                    selectedCurrency = currency
                } label: {
                    Text(currency.rawValue)
                        .font(DesignTokensV6.Typography.label)
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(isSelected ? DesignTokensV6.Status.positive : DesignTokensV6.Colors.muted(isDarkMode))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            isSelected ? DesignTokensV6.Status.positive.opacity(0.2) : Color.clear,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? DesignTokensV6.Status.positive.opacity(0.7) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currencySymbol
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currencySymbol)\(Int(amount))"
    }
}

struct FlowCategory: Identifiable {
    let id = UUID()
    let name: String
    let value: Double
}

struct FlowMapView: View {
    let inflows: [FlowCategory]
    let outflows: [FlowCategory]
    let currencySymbol: String
    let isDarkMode: Bool
    let accentIn: Color
    let accentOut: Color

    var body: some View {
        GeometryReader { geo in
            let rows = max(inflows.count, outflows.count, 1)
            let rowHeight = max(34, (geo.size.height - 24) / CGFloat(rows))
            let topPadding: CGFloat = 12
            let leftX = geo.size.width * 0.28
            let centerX = geo.size.width * 0.5
            let rightX = geo.size.width * 0.72

            ZStack {
                Canvas { context, _ in
                    for index in 0..<rows {
                        let y = topPadding + rowHeight * CGFloat(index) + rowHeight / 2
                        if index < inflows.count {
                            var path = Path()
                            path.move(to: CGPoint(x: leftX, y: y))
                            path.addCurve(
                                to: CGPoint(x: centerX - 24, y: y),
                                control1: CGPoint(x: leftX + 40, y: y - 10),
                                control2: CGPoint(x: centerX - 60, y: y + 10)
                            )
                            context.stroke(path, with: .color(accentIn.opacity(0.5)), lineWidth: 2)
                        }
                        if index < outflows.count {
                            var path = Path()
                            path.move(to: CGPoint(x: centerX + 24, y: y))
                            path.addCurve(
                                to: CGPoint(x: rightX, y: y),
                                control1: CGPoint(x: centerX + 60, y: y - 10),
                                control2: CGPoint(x: rightX - 40, y: y + 10)
                            )
                            context.stroke(path, with: .color(accentOut.opacity(0.5)), lineWidth: 2)
                        }
                    }
                }

                HStack(spacing: 16) {
                    VStack(alignment: .trailing, spacing: 12) {
                        ForEach(inflows) { item in
                            flowRow(title: item.name, value: item.value, color: accentIn, alignTrailing: true)
                                .frame(height: rowHeight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    Text("Cash")
                        .font(DesignTokensV6.Typography.label)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                        .overlay(
                            Capsule()
                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(outflows) { item in
                            flowRow(title: item.name, value: item.value, color: accentOut, alignTrailing: false)
                                .frame(height: rowHeight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, topPadding)
            }
        }
    }

    private func flowRow(title: String, value: Double, color: Color, alignTrailing: Bool) -> some View {
        VStack(alignment: alignTrailing ? .trailing : .leading, spacing: 4) {
            Text(title)
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                .lineLimit(1)

            Text(formatCurrency(value))
                .font(DesignTokensV6.Typography.micro)
                .tracking(1.5)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: alignTrailing ? .trailing : .leading)
    }

    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currencySymbol
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currencySymbol)\(Int(amount))"
    }
}
