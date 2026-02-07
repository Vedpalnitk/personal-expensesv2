import SwiftUI

struct PlanView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        LGPanel(
                            title: AppCopy.Plan.budgetVsSpendTitle,
                            subtitle: AppCopy.Plan.budgetVsSpendSubtitle,
                            variant: .sunset
                        ) {
                            LGStatTile(label: "Budget cashflow", value: "$5,400 / $4,960", delta: "$440 remaining")
                            LGStatTile(label: "Over-budget categories", value: "2", delta: "Dining, Travel")
                        }

                        LGPanel(
                            title: AppCopy.Plan.goalsProgressTitle,
                            subtitle: AppCopy.Plan.goalsProgressSubtitle,
                            variant: .rose
                        ) {
                            LGStatTile(label: "Emergency Fund", value: "67%", delta: "$6,700 of $10,000")
                            LGStatTile(label: "Vacation", value: "42%", delta: "$2,100 of $5,000")
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Plan")
        }
    }
}
