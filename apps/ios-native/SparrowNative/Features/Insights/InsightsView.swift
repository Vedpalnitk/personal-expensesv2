import SwiftUI

struct InsightsView: View {
    @Environment(AppState.self) private var appState

    private var monthlyPoints: [MonthlyTrendPoint] {
        InsightAnalytics.monthlySeries(entries: appState.ledgerEntries, months: 6)
    }

    private var categoryPoints: [CategorySpendPoint] {
        InsightAnalytics.categoryTotals(entries: appState.ledgerEntries, months: 3, limit: 6)
    }

    private var investmentMixPoints: [InvestmentMixPoint] {
        InsightAnalytics.investmentMix(entries: appState.ledgerEntries)
    }

    private var weekdayPoints: [WeekdaySpendPoint] {
        InsightAnalytics.weekdaySeries(entries: appState.ledgerEntries)
    }

    private var calendarPoints: [CalendarSpendPoint] {
        InsightAnalytics.spendingCalendar(entries: appState.ledgerEntries)
    }

    private var sankeyLinks: [SankeyFlowLink] {
        InsightAnalytics.spendingSankeyLinks(entries: appState.ledgerEntries, months: 3, limit: 6)
    }

    private var runwayMonths: Double {
        let avgExpense = InsightAnalytics.monthlyExpenseAverage(entries: appState.ledgerEntries, months: 3)
        return InsightAnalytics.cashRunwayMonths(
            cashPosition: appState.dashboardSnapshot.cashPosition,
            averageMonthlyExpense: avgExpense
        )
    }

    private var categorySpike: CategorySpike? {
        InsightAnalytics.categorySpike(entries: appState.ledgerEntries)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        LGPanel(
                            title: AppCopy.Insights.incomeVsExpense,
                            subtitle: "Monthly comparison for last 6 months",
                            variant: .aurora,
                            titleWeight: .semibold
                        ) {
                            IncomeExpenseChart(points: monthlyPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.expenseTimeline,
                            subtitle: "Expense totals by month",
                            variant: .cobalt,
                            titleWeight: .semibold
                        ) {
                            ExpenseTimelineChart(points: monthlyPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.cashflowBridge,
                            subtitle: "Net movement by month",
                            variant: .midnight,
                            titleWeight: .semibold
                        ) {
                            CashflowBridgeChart(points: monthlyPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.investmentMix,
                            subtitle: "Allocation by category",
                            variant: .graphite,
                            titleWeight: .semibold
                        ) {
                            InvestmentMixDonutChart(points: investmentMixPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.spendingSankey,
                            subtitle: "Outflow allocation by category",
                            variant: .graphite,
                            titleWeight: .semibold
                        ) {
                            SpendingSankeyChart(links: sankeyLinks)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.spendingCalendar,
                            subtitle: "Daily intensity for current month",
                            variant: .rose,
                            titleWeight: .semibold
                        ) {
                            SpendingCalendarHeatmapChart(points: calendarPoints)
                                .frame(height: 210)
                        }

                        LGPanel(
                            title: AppCopy.Insights.categoryTreemap,
                            subtitle: "Top spend categories in last 3 months",
                            variant: .aurora,
                            titleWeight: .semibold
                        ) {
                            CategorySpendBarChart(points: categoryPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.weeklySpendRhythm,
                            subtitle: "Spend cadence across week",
                            variant: .cobalt,
                            titleWeight: .semibold
                        ) {
                            WeeklySpendChart(points: weekdayPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.cashRunway,
                            subtitle: "Coverage based on cash and average outflow",
                            variant: .midnight,
                            titleWeight: .semibold
                        ) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(runwayMonths > 0 ? String(format: "%.1f", runwayMonths) : "-")
                                    .font(LGTypography.amount)
                                    .monospacedDigit()
                                    .foregroundStyle(LGColor.textPrimary)
                                Text("months")
                                    .font(LGTypography.control)
                                    .foregroundStyle(LGColor.textSecondary)
                            }
                            Text("Using current cash position and trailing 3-month average expense.")
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textMuted)
                        }

                        LGPanel(
                            title: AppCopy.Insights.categorySpike,
                            subtitle: "Largest month-over-month increase",
                            variant: .rose,
                            titleWeight: .semibold
                        ) {
                            if let categorySpike {
                                Text(categorySpike.category)
                                    .font(LGTypography.body)
                                    .foregroundStyle(LGColor.textPrimary)
                                Text("+\(String(format: "%.0f", categorySpike.delta)) vs previous month")
                                    .font(LGTypography.meta)
                                    .foregroundStyle(LGColor.warning)
                            } else {
                                EmptyChartState(message: "Category spike will appear after 2+ months of spend history.")
                            }
                        }
                    }
                    .padding(16)
                }
                .refreshable {
                    await appState.refreshDashboardData()
                }
            }
            .navigationTitle("Insights")
            .task {
                if appState.ledgerEntries.isEmpty {
                    await appState.refreshDashboardData()
                }
            }
        }
    }
}

#Preview("Insights") {
    InsightsView()
        .environment(AppState.makePreviewState())
}
