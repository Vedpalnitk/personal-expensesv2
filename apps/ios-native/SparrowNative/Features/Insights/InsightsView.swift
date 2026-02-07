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
                            variant: .aurora
                        ) {
                            IncomeExpenseChart(points: monthlyPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.expenseTimeline,
                            subtitle: "Expense totals by month",
                            variant: .cobalt
                        ) {
                            ExpenseTimelineChart(points: monthlyPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.cashflowBridge,
                            subtitle: "Net movement by month",
                            variant: .midnight
                        ) {
                            CashflowBridgeChart(points: monthlyPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.investmentMix,
                            subtitle: "Allocation by category",
                            variant: .graphite
                        ) {
                            InvestmentMixDonutChart(points: investmentMixPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.spendingCalendar,
                            subtitle: "Daily intensity for current month",
                            variant: .rose
                        ) {
                            SpendingCalendarGrid(points: calendarPoints)
                        }

                        LGPanel(
                            title: AppCopy.Insights.categoryTreemap,
                            subtitle: "Top spend categories in last 3 months",
                            variant: .aurora
                        ) {
                            CategorySpendBarChart(points: categoryPoints)
                                .frame(height: 220)
                        }

                        LGPanel(
                            title: AppCopy.Insights.weeklySpendRhythm,
                            subtitle: "Spend cadence across week",
                            variant: .cobalt
                        ) {
                            WeeklySpendChart(points: weekdayPoints)
                                .frame(height: 200)
                        }

                        LGPanel(
                            title: AppCopy.Insights.cashRunway,
                            subtitle: "Coverage based on cash and average outflow",
                            variant: .midnight
                        ) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(runwayMonths > 0 ? String(format: "%.1f", runwayMonths) : "-")
                                    .font(.title.weight(.light))
                                    .foregroundStyle(LGColor.textPrimary)
                                Text("months")
                                    .font(.subheadline)
                                    .foregroundStyle(LGColor.textSecondary)
                            }
                            Text("Using current cash position and trailing 3-month average expense.")
                                .font(.caption)
                                .foregroundStyle(LGColor.textMuted)
                        }

                        LGPanel(
                            title: AppCopy.Insights.categorySpike,
                            subtitle: "Largest month-over-month increase",
                            variant: .rose
                        ) {
                            if let categorySpike {
                                Text(categorySpike.category)
                                    .font(.subheadline)
                                    .foregroundStyle(LGColor.textPrimary)
                                Text("+\(String(format: "%.0f", categorySpike.delta)) vs previous month")
                                    .font(.caption)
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
